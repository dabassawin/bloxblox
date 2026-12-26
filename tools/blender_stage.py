"""Build a Blender playtest preview directly from the authored Luau geometry.
Run in Blender 5.3 with --background --factory-startup --python tools/blender_stage.py
Append -- --draft to render a smaller preview without writing the Blender file.
"""
import bpy, sys, numpy as np
from pathlib import Path
from mathutils import Vector, Matrix
from functools import lru_cache
from math import pi, sin, cos
sys.path.insert(0, str(Path(__file__).resolve().parent))
from stage_sim import Scene
from check_source import ROOT

draft="--draft" in sys.argv
out=ROOT/'Art'
scale=.28
axis=np.array([[1,0,0],[0,0,-1],[0,1,0]],dtype=float)
def point(x,y,z):return Vector((x,-z,y))*scale
def color(rgb):
    return tuple(i/12.92 if i<=.04045 else ((i+.055)/1.055)**2.4 for i in rgb)+(1,)
@lru_cache(None)
def enamel(rgb,neon):
    name=("Light " if neon else "Enamel ")+''.join('%02x'%round(i*255) for i in rgb)
    m=bpy.data.materials.new(name)
    m.diffuse_color=color(rgb)
    m.use_nodes=True
    surface=m.node_tree.nodes['Principled BSDF']
    surface.inputs['Base Color'].default_value=color(rgb)
    surface.inputs['Roughness'].default_value=.4
    surface.inputs['Specular IOR Level'].default_value=.21
    if neon:
        surface.inputs['Emission Color'].default_value=color(rgb)
        surface.inputs['Emission Strength'].default_value=1.65
    return m

@lru_cache(None)
def base(shape,detail):
    if shape in ('Block','Wedge'):
        v=[(x,y,z) for z in (-1,1) for x,y in [(-1,-1),(1,-1),(1,1),(-1,1)]]
        faces=[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
        if shape=='Wedge':
            v=v[:2]+v[4:]
            faces=[(0,1,3,2),(2,3,4,5),(0,2,5),(1,4,3),(0,5,4,1)]
        return np.array(v,dtype=float),[(q,False) for q in faces]
    sphere=shape=='Ball'
    n=detail;rows=n//2 if sphere else 1
    verts=[];faces=[]
    for j in range(1 if sphere else 0,rows if sphere else 2):
        radius=sin(j*pi/rows) if sphere else 1
        for k in range(n):
            az=k*2*pi/n
            verts.append((-cos(j*pi/rows),radius*cos(az),radius*sin(az)))
    rings=len(verts)//n
    for j in range(rings-1):
        for k in range(n):
            a=j*n+k; b=j*n+(k+1)%n
            faces.append(((a,b,b+n,a+n),True))
    if sphere:
        low=len(verts);high=low+1;last=(rings-1)*n
        verts.extend([(-1,0,0),(1,0,0)])
        for k in range(n):
            b=(k+1)%n
            faces.append(((b,k,low),True))
            faces.append(((last+k,last+b,high),True))
    else:
        faces.extend([(tuple(reversed(range(n))),False),(tuple(range(n,n*2)),False)])
    return np.array(verts,dtype=float),faces

def sign(part,collection):
    text=next(o for o in part.GetDescendants().values() if o.kind=='TextLabel')
    curve=bpy.data.curves.new(text.Text,type='FONT')
    curve.body=text.Text
    curve.align_x='CENTER';curve.align_y='CENTER'
    curve.extrude=.01;curve.offset=.018;curve.bevel_depth=.004
    curve.materials.append(enamel(text.TextColor3.rgb,False))
    obj=bpy.data.objects.new(text.Text,curve)
    collection.objects.link(obj)
    cf=part.CFrame.mat
    obj.location=point(*cf[:3,3])
    obj.rotation_euler=Matrix(axis@cf[:3,:3]).to_euler()
    obj.scale=(scale*min(part.Size.Y*1.1,part.Size.X/(.71*len(text.Text))),)*3

def group(m,collection):
    verts=[];faces=[];colors=[];mats=[];indices={}
    origin=point(*m.WorldPivot.Position.a)
    for p in m.nodes:
        if p.kind=='Model':
            group(p,collection)
            continue
        if not p.IsA('BasePart'):continue
        if p.Name=='Sign':sign(p,collection)
        if p.Transparency>=1:continue
        assert p.Shape in ('Block','Cylinder','Wedge','Ball'),(p.Name,p.Shape)
        shape='Ball' if p.Name=='Oval' else p.Shape
        detail=(16 if max(p.Size.a)<.6 else 24) if shape=='Ball' else (96 if max(p.Size.a)>=7 else 32)
        points,polys=base(shape,detail)
        mat=enamel(p.Color.rgb,p.Material=='Neon')
        if mat.name not in indices:
            indices[mat.name]=len(mats);mats.append(mat)
        idx=indices[mat.name]
        cf=p.CFrame.mat
        coord=((points*(p.Size.a*.5))@cf[:3,:3].T+cf[:3,3])@axis.T*scale-np.array(origin)
        start=len(verts)
        verts.extend(coord.tolist())
        for poly,smooth in polys:
            faces.append(tuple(start+v for v in poly))
            colors.append((idx,smooth))
    if not verts:return
    mesh=bpy.data.meshes.new(m.Name)
    mesh.from_pydata(verts,[],faces)
    for mat in mats:mesh.materials.append(mat)
    for face,(idx,smooth) in zip(mesh.polygons,colors):
        face.use_smooth=smooth
        face.material_index=idx
    mesh.update()
    assert not mesh.validate(),m.Name
    obj=bpy.data.objects.new(m.Name,mesh)
    obj.location=origin
    collection.objects.link(obj)

def light(name,kind,pos,energy,tint,radius=10):
    data=bpy.data.lights.new(name,kind)
    data.energy=energy
    data.color=tint
    if kind=='AREA':data.shape='DISK';data.size=radius
    if kind=='SUN':data.angle=.23
    if kind=='POINT':data.shadow_soft_size=radius
    obj=bpy.data.objects.new(name,data)
    studio.objects.link(obj)
    obj.location=point(*pos)
    obj.rotation_euler=(point(0,6,0)-obj.location).to_track_quat('-Z','Y').to_euler()
    return obj

def camera(name,xyz,at,lens):
    data=bpy.data.cameras.new(name)
    data.lens=lens
    data.clip_end=300
    cam=bpy.data.objects.new(name,data)
    studio.objects.link(cam)
    cam.location=point(*xyz)
    cam.rotation_euler=(point(*at)-cam.location).to_track_quat('-Z','Y').to_euler()
    return cam

bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.name="Time Harbor"
scene.unit_settings.system='METRIC'
scene.render.engine='CYCLES'
scene.cycles.device='CPU'
scene.cycles.samples=4 if draft else 14
scene.cycles.use_denoising=True
scene.cycles.max_bounces=3
scene.cycles.diffuse_bounces=2
scene.cycles.glossy_bounces=1
scene.render.resolution_x=1920
scene.render.resolution_y=1080
scene.render.resolution_percentage=50 if draft else 100
scene.render.image_settings.file_format='PNG'
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast'
scene.world=bpy.data.worlds.new('Cloud blue')
scene.world.use_nodes=True
bg=scene.world.node_tree.nodes['Background']
bg.inputs['Color'].default_value=(.45,.64,1,1)
bg.inputs['Strength'].default_value=.98
nt=scene.world.node_tree
sky=nt.nodes.new('ShaderNodeBackground')
sky.inputs['Color'].default_value=(.095,.45,.99,1)
sky.inputs['Strength'].default_value=1.25
ray=nt.nodes.new('ShaderNodeLightPath')
mix=nt.nodes.new('ShaderNodeMixShader')
nt.links.new(ray.outputs['Is Camera Ray'],mix.inputs[0])
nt.links.new(bg.outputs[0],mix.inputs[1])
nt.links.new(sky.outputs[0],mix.inputs[2])
nt.links.new(mix.outputs[0],nt.nodes.get('World Output').inputs[0])
scene.render.filepath=str(out/("HarborDraft.png" if draft else "Time Harbor.png"))

s=Scene()
island=s.modules['Plaza']['build']()
for m in island.nodes:
    if m.kind!='Model':continue
    col=bpy.data.collections.new(m.Name)
    scene.collection.children.link(col)
    group(m,col)
studio=bpy.data.collections.new('Lighting and cameras')
scene.collection.children.link(studio)
scene.camera=camera('Claw',(-20,23.5,53.85),(0,13.45,0),25.1)
camera('Map',(47,124,114),(0,0,0),18.4)
camera('Welcome',(0,7,33.8),(0,12,0),18.5)
light('Sun','SUN',(-36,60,30),3.2,(1,.88,.74))
light('Fill','AREA',(24,23,25),710,(.68,.88,1),8)
light('Rim','AREA',(-18,39,-15),1250,(1,.77,.61),6)
light('Portal','POINT',(0,5,0),165,(.38,.25,1),2)
for area in bpy.context.screen.areas if bpy.context.screen else []:
    if area.type=='VIEW_3D':
        area.spaces.active.region_3d.view_perspective='CAMERA'
        area.spaces.active.overlay.show_overlays=False
        area.spaces.active.shading.color_type='MATERIAL'
bpy.context.preferences.filepaths.save_version=0
print("Harbor created from",len(s.physical(island)),"parts in",len(scene.objects),"Blender objects",flush=True)
if not draft:
    bpy.ops.wm.save_as_mainfile(filepath=str(out/'Time Harbor.blend'),compress=True)
bpy.ops.render.render(write_still=True)
