"""Exercise the menu and HUD functions against minimal layout objects.
Does not simulate Roblox font shaping, asset loading or physics.
"""
from offline_luau import GameLogic, arr, first
from itertools import combinations
import math

class Prop(dict):
    def __init__(self,**props):
        super().__init__(**props)
        self['Connect']=lambda f:None

class Instances:
    def __init__(self,kind):
        self.kind=kind
        self.Parent=None
        self.Visible=True
        self.Name=kind
        self.nodes=[]
        self.callback=None
        self.Position=udim(0,0)
        self.Size=udim(0,0)
        self.AnchorPoint=(0,0)
        self.Activated={'Connect':self.activated}
    def activated(self,f):self.callback=f
    def __setattr__(self,key,val):
        if key=='Parent' and val: val.nodes.append(self)
        super().__setattr__(key,val)
    def __getattr__(self,k):
        if k in ('MouseEnter','MouseLeave','MouseButton1Down','MouseButton1Up','InputBegan'):return Prop()
        return self.FindFirstChild(k)
    def FindFirstChild(self,k):return next((v for v in self.nodes if v.Name==k),None)
    def FindFirstChildOfClass(self,k):return next((v for v in self.nodes if v.kind==k),None)
    def ClearAllChildren(self):self.nodes=[]
    def IsA(self,k):return self.kind==k
    def GetChildren(self):return arr(self.nodes)
    def box(self):
        if self.Parent is None:return (0,0,self.Size['X']['Offset'],self.Size['Y']['Offset'])
        x,y,w,h=self.Parent.box()
        get=lambda obj,d,s:obj[d]['Offset']+obj[d]['Scale']*s
        a,b=get(self.Size,'X',w),get(self.Size,'Y',h)
        return (x+get(self.Position,'X',w)-self.AnchorPoint[0]*a,y+get(self.Position,'Y',h)-self.AnchorPoint[1]*b,a,b)
    def descendants(self):
        if self.Visible:
            yield self
            for child in self.nodes:yield from child.descendants()

class Paint:
    def Lerp(self,*_):return self

def udim(x,y,sx=0,sy=0):return {'X':{'Offset':x,'Scale':sx},'Y':{'Offset':y,'Scale':sy}}
def dummy(*args):return Instances('Model')
def noop(*args):pass
def one():return {'model':dummy()}

def test():
    game=GameLogic()
    shared=game.modules
    shared['Shape']={'color':lambda v:Paint()}
    shared['Species']={'build':dummy}
    shared['Machines']={'clock':dummy,'claw':lambda n:one()}
    game.env.update(Instance={'new':Instances},
        UDim2={'fromScale':lambda a,b:udim(0,0,a,b),'fromOffset':udim,'new':lambda a,b,c,d:udim(b,d,a,c)},
        Vector2={'new':lambda a,b:[a,b]},UDim={'new':noop},ColorSequence={'new':noop},
        Enum={key:{} for key in ['ApplyStrokeMode','Font','TextXAlignment','ScrollingDirection','TextTruncate','Material','EasingStyle']},
        workspace={'GetServerTimeNow':lambda:game.now})
    game.service['GetService']=lambda svc:{'WaitForChild':lambda k:shared}
    ui=game.load('client/UI')
    ui['preview']=noop
    M=game.load('client/Menus')
    H=game.load('client/Hud')
    p=game.B['new'](game.now)
    for i in range(1,23):
        game.B['add'](p,{'id':i,'species':i,'size':1,'mutation':1,'caughtAt':game.now},10,False,False)
    p['cash']=7680
    count,issue=0,set()
    for sw,sh in [(812,663),(1536,864),(1280,720),(568,320),(667,375),(844,390),(932,430),(390,844),(720,540),(1024,600),(320,568),(375,667),(412,892),(1024,768),(600,360),(960,460)]:
        scale=max(.8,min(1.45,sw/1010,sh/705))
        w,h=round(sw/scale),round(sh/scale)
        for th in (False,True):
            ops=[]
            modal=Instances('Frame');hud=Instances('Frame');modal.Size=udim(w,h);hud.Size=udim(w,h)
            def translated(k):
                value=game.T['get'](k,th)
                assert value and value!=k,('missing language key',k,th)
                return value
            x=dict(p=p,modal=modal,d={},hud=hud,w=w,h=h,th=th,scale=scale,compact=h<586,phase='plaza',era=1,
                   tr=translated,label=lambda row:game.T['label'](row,th),
                   fire=lambda *args:ops.append(args),redraw=lambda:ops.append(('redraw',)),action=lambda:ops.append(('drop',)),
                   income=game.L['income'](p),winding=False,gear=0,gearUntil=0,boost=0)
            x['open']=lambda *args:ops.append(('open',)+args)
            x['visitEra']=lambda n:ops.append(('drop',n))
            ui['thai']=th
            def verify(root,menu):
                buttons={}
                for q in root.descendants():
                    if q.kind!='TextButton' or q.Name in ('Dismiss','PanelSurface'):continue
                    xx,yy,ww,hh=q.box()
                    if min(ww,hh)*scale<43.99:issue.add((sw,sh,menu,q.Name,'under 44px',int(min(ww,hh)*scale)))
                    if xx<-.1 or xx+ww>w+.1 or yy<-.1 or (root==hud and yy+hh>h):
                        issue.add((sw,sh,menu,q.Name,'offscreen',q.box()))
                    if root==modal and menu=='museum' and h<586 and q.Name.startswith("Creature"):
                        assert yy+hh<h,(q.Name,sw,sh,yy,hh,h)
                    buttons[q.Name]=q
                for a,b in combinations(buttons.values(),2):
                    if 'Close' in (a.Name,b.Name):continue
                    ax,ay,aw,ah=a.box();bx,by,bw,bh=b.box()
                    if min(ax+aw,bx+bw)-max(ax,bx)>1 and min(ay+ah,by+bh)-max(ay,by)>1:
                        issue.add((sw,sh,menu,a.Name,b.Name,'overlap'))
                return buttons
            cases=[('shop',k,{}) for k in ['clock','claw','slots']]
            cases += [('index','',{'era':i}) for i in range(1,6)]
            cases += [('index','',{'era':1,'detail':3}),('index','',{'era':5,'detail':40}),('museum','show',{}),('museum','storage',{}),
                ('museum','show',{'selected':1}),('museum','storage',{'selected':7}),('museum','storage',{'selected':7,'confirm':True}),
                ('museum','storage',{'selected':7,'swapping':True}),('odds','',{}),('settings','',{}),('quests','',{})]
            for menu,tab,details in cases:
                modal.ClearAllChildren()
                x.update(menu=menu,tab=tab,page=1,detail=None,selected=None,swapping=False,confirm=False)
                x.update(details)
                M['draw'](x)
                surface=modal.Shade.PanelSurface
                assert surface.box()==modal.Panel.box()
                assert not surface.Selectable and surface.ZIndex>modal.Shade.Dismiss.ZIndex
                assert modal.Panel.ZIndex>modal.Shade.ZIndex and surface.callback is None
                buttons=verify(modal,menu)
                assert 'Close' in buttons
                if menu=='index':
                    assert ('DropHere' in buttons)==game.L['unlocked'](p['level'],x['era'])
                for key,button in buttons.items():
                    assert button.callback is not None
                    ops.clear()
                    button.callback()
                    assert ops,(menu,key,'no action')
                    if key.startswith('Buy'):assert ops[0][0]=='buy'
                    if key=='DropHere':assert ops==[('drop',x['era'])]
                    if key=='Sell':assert all(o[0]!='sell' for o in ops)
                    if key=='SellNow':assert ops[0]==('sell',7)
                    if key.startswith('Quest'):assert ops[0][0]=='claim'
                count+=1
            for drops,level,cash,wind in [(0,0,0,False),(1,0,90,False),(1,0,55,True),(1,6,100,True),(20,36,6e7,False)]:
                p.update(drops=drops,level=level,cash=cash)
                x.update(menu=None,winding=wind,gearUntil=game.now+5)
                H['draw'](x)
                buttons=verify(hud,'plaza')
                for key,button in buttons.items():
                    if key=='Auto' and drops<20:continue
                    assert button.callback is not None,key
                    ops.clear()
                    button.callback()
                    assert ops,(key,'no action')
                count+=1
    print(count,'HUD and menu states checked (16 viewport sizes, EN and TH).')
    print(len(issue),'layout issues')
    for item in sorted(issue,key=str)[:15]:print(item)
    assert not issue
if __name__=='__main__':test()
