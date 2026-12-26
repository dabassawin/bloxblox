"""Limited offline geometry adapter for CTT's authored scenes.
Uses NumPy, included in Blender 5.3. Not a Roblox renderer, network or physics simulator.
"""
from offline_luau import GameLogic, arr
from test_panels import Instances, Prop, udim, noop
from math import cos, sin, tan, radians
import colorsys
import numpy as np

class Vec:
    def __init__(self,*xyz):
        self.a=np.array(xyz if len(xyz)>1 else xyz[0],dtype=float)
    def __getitem__(self,i):return float(self.a[i])
    @property
    def X(self):return float(self.a[0])
    @property
    def Y(self):return float(self.a[1])
    @property
    def Z(self):return float(self.a[2])
    @property
    def Magnitude(self):return float(np.linalg.norm(self.a))
    @property
    def Unit(self):return self / self.Magnitude
    def __add__(self,x):return Vec(self.a+x.a)
    def __sub__(self,x):return Vec(self.a-x.a)
    def __neg__(self):return Vec(-self.a)
    def __mul__(self,k):return Vec(self.a*k)
    __rmul__=__mul__
    def __truediv__(self,k):return Vec(self.a/k)

class Frame:
    def __init__(self,*xyz,mat=None):
        if mat is not None:self.mat=mat;return
        self.mat=np.eye(4)
        if xyz:self.mat[:3,3]=xyz[0].a if len(xyz)==1 else xyz
    @staticmethod
    def angles(x,y,z):
        cx,cy,cz=cos(x),cos(y),cos(z);sx,sy,sz=sin(x),sin(y),sin(z)
        m=np.array([[cy*cz,-cy*sz,sy,0],[sx*sy*cz+cx*sz,-sx*sy*sz+cx*cz,-sx*cy,0],
                    [-cx*sy*cz+sx*sz,cx*sy*sz+sx*cz,cx*cy,0],[0,0,0,1]])
        return Frame(mat=m)
    @staticmethod
    def lookAt(cam,target,up=Vec(0,1,0)):
        z=(cam-target).Unit.a
        x=np.cross(up.a,z)
        if np.linalg.norm(x)<1e-8:x=np.cross([1,0,0],z)
        x=x/np.linalg.norm(x)
        f=Frame(cam)
        f.mat[:3,:3]=np.column_stack((x,np.cross(z,x),z))
        return f
    @property
    def Position(self):return Vec(self.mat[:3,3])
    @property
    def ZVector(self):return Vec(self.mat[:3,2])
    def PointToWorldSpace(self,x):return self.Position+Vec(self.mat[:3,:3]@x.a)
    def PointToObjectSpace(self,x):return Vec(self.mat[:3,:3].T@(x-self.Position).a)
    def ToObjectSpace(self,cf):return Frame(mat=np.linalg.inv(self.mat)@cf.mat)
    def __mul__(self,cf):return Frame(mat=self.mat@cf.mat)

class Paint:
    def __init__(self,*rgb):self.rgb=rgb
    def ToHSV(self):return colorsys.rgb_to_hsv(*self.rgb)
    def Lerp(self,b,t):return Paint(*(x+(y-x)*t for x,y in zip(self.rgb,b.rgb)))
    @staticmethod
    def hex(value):return Paint(*(int(value[i:i+2],16)/255 for i in (0,2,4)))
    @staticmethod
    def bytes(*rgb):return Paint(*(v/255 for v in rgb))

class Node(Instances):
    def __init__(self,kind):
        super().__init__(kind)
        self.attributes={}
        self.CFrame=Frame()
        self.WorldPivot=Frame()
        self.scale=1
        self.destroyed=False
        self.Transparency=0
        self.AbsolutePosition=Vec(0,0)
    def __setattr__(self,key,val):
        if key=='Parent':
            old=vars(self).get('Parent')
            if old is val and 'Parent' in vars(self):return
            if old is not None:old.nodes.remove(self)
            if val is not None:
                assert not self.destroyed
                val.nodes.append(self)
        object.__setattr__(self,key,val)
    def __getattr__(self,k):
        if k=='Triggered':return Prop()
        return super().__getattr__(k)
    def IsA(self,k):return self.kind==k or k=='BasePart' and self.kind in ('Part','SpawnLocation')
    def GetDescendants(self):
        def walk(o):
            for child in o.nodes:
                yield child
                yield from walk(child)
        return arr(walk(self))
    def WaitForChild(self,k,*args):return self.FindFirstChild(k)
    def GetAttribute(self,key):return self.attributes.get(key)
    def SetAttribute(self,key,val):self.attributes[key]=val
    def Destroy(self):
        self.Parent=None
        self.ClearAllChildren()
        self.destroyed=True
    def ClearAllChildren(self):
        for q in list(self.nodes):q.Destroy()
    def GetPivot(self):return self.WorldPivot
    def PivotTo(self,pose):
        assert not self.destroyed
        delta=pose.mat@np.linalg.inv(self.WorldPivot.mat)
        self.WorldPivot=pose
        for q in self.GetDescendants().values():
            if q.IsA('BasePart'):q.CFrame=Frame(mat=delta@q.CFrame.mat)
            if q.kind=='Model':q.WorldPivot=Frame(mat=delta@q.WorldPivot.mat)
    def ScaleTo(self,scale):
        assert scale>0
        k=scale/self.scale
        self.scale=scale
        pivot=self.WorldPivot.mat[:3,3]
        for q in self.GetDescendants().values():
            if q.IsA('BasePart'):q.Size=q.Size*k; key='CFrame'
            elif q.kind=='Model':key='WorldPivot'
            else:continue
            m=getattr(q,key).mat.copy()
            m[:3,3]=pivot+(m[:3,3]-pivot)*k
            setattr(q,key,Frame(mat=m))
    def GetBoundingBox(self):
        parts=[q for q in self.GetDescendants().values() if q.IsA('BasePart')]
        centers=np.array([p.CFrame.mat[:3,3] for p in parts])
        radii=np.array([abs(p.CFrame.mat[:3,:3])@p.Size.a for p in parts])/2
        lo,hi=np.min(centers-radii,axis=0),np.max(centers+radii,axis=0)
        return Frame(Vec((hi+lo)/2)),Vec(hi-lo)
    def WorldToViewportPoint(self,position):
        p=self.WorldToScreenPoint(position)
        return p,p.Z>0 and 0<p.X<self.ViewportSize.X and 0<p.Y<self.ViewportSize.Y
    def WorldToScreenPoint(self,position):
        point=self.CFrame.PointToObjectSpace(position)
        w,h=self.ViewportSize.X,self.ViewportSize.Y
        k=h/(2*tan(radians(self.FieldOfView)/2)*(-point.Z if abs(point.Z)>1e-7 else 1e-7))
        return Vec(w*.5+point.X*k,h*.5-point.Y*k,-point.Z)

class Scene(GameLogic):
    def __init__(self):
        super().__init__()
        self.clock=1000.
        self.space=Node('Workspace')
        self.space.GetServerTimeNow=lambda:self.clock
        self.camera=Node('Camera')
        self.camera.CameraType='Custom'
        self.camera.Focus=Frame(0,0,0)
        self.camera.FieldOfView=70.
        self.space.CurrentCamera=self.camera
        self.gui=dict(TouchControlsEnabled=True)
        self.service['ReplicatedStorage']['WaitForChild']=lambda key:self.modules
        self.service['ServerStorage']=Node('ServerStorage')
        self.service['GetService']=lambda key: self.gui if key=='GuiService' else self.service['ReplicatedStorage']
        enums=['Material','SurfaceType','PartType','MeshType','NormalId','SurfaceGuiSizingMode','ModelStreamingMode','KeyCode',
               'ApplyStrokeMode','TextXAlignment','ScrollingDirection','TextTruncate','EasingStyle','Font','UserInputType','CameraType']
        codes='Block Ball Wedge Cylinder Sphere Neon SmoothPlastic Sandstone Metal Persistent Back FixedSize Scriptable ButtonX F'
        self.env['math'].update(cos=cos,tan=tan,rad=radians)
        self.env.update(Instance={'new':Node},workspace=self.space,
            UDim2={'fromScale':lambda a,b:udim(0,0,a,b),'fromOffset':udim,'new':lambda a,b,c,d:udim(b,d,a,c)},
            Vector2={'new':Vec},Vector3={'new':Vec,'xAxis':Vec(1,0,0),'yAxis':Vec(0,1,0)},
            CFrame={'new':Frame,'Angles':Frame.angles,'identity':Frame(),'lookAt':Frame.lookAt,
                    'fromEulerAnglesYXZ':lambda x,y,z:Frame.angles(0,y,0)*Frame.angles(x,0,z)},
            Color3={'fromHex':Paint.hex,'fromRGB':Paint.bytes,'fromHSV':lambda h,s,v:Paint(*colorsys.hsv_to_rgb(h,s,v))},
            UDim={'new':noop},ColorSequence={'new':noop},NumberSequenceKeypoint={'new':noop},NumberSequence={'new':noop},
            Enum={key:{c:c for c in codes.split()} for key in enums},
            task={'wait':noop,'spawn':lambda fn,*args:fn(*args)})
        for mod in ('shared/Shape','shared/Layout','shared/Machines','shared/Species','server/Plaza',
                    'client/UI','client/Set','client/Drop','client/Museum'):
            self.load(mod)
        self.modules['UI']['tween']=lambda *args:{'Completed':{'Once':lambda fn:fn()}}
    def player(self,sw=1280,sh=720,thai=False):
        self.camera.ViewportSize=Vec(sw,sh)
        k=max(.8,min(1.45,sw/1010,sh/705))
        w,h=round(sw/k),round(sh/k)
        root=Node('Frame')
        root.Size=udim(w,h)
        ops=[]
        p=self.B['new'](self.now)
        x=dict(root=root,w=w,h=h,scale=k,compact=h<586,phase='plaza',plots={},p=p,info={'seat':1},
               th=thai,tr=lambda key:self.T['get'](key,thai),label=lambda row:self.T['label'](row,thai),
               fire=lambda *args:ops.append(args),sound=noop)
        x['open']=lambda menu:x.update(menu=menu)
        return x,ops
    def physical(self,root):
        parts=[q for q in root.GetDescendants().values() if q.IsA('BasePart')]
        assert parts
        assert all(q.Anchored and min(q.Size.a)>0 and np.isfinite(q.CFrame.mat).all() for q in parts)
        return parts

if __name__=='__main__':
    s=Scene()
    world=s.modules['Plaza']['build']()
    print('Plaza',len(s.physical(world)),'pieces')
    print('Shaft',len(s.physical(s.modules['Set']['tunnel']())),'pieces')
