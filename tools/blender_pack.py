"""Build a packed, editable collection and individually export the 40 CTT pets.
Run with Blender 5.3 --background --factory-startup --python tools/blender_pack.py.
"""
from pathlib import Path
import sys, math, json, struct, re
sys.path.insert(0, str(Path(__file__).resolve().parent))
import bpy
from mathutils import Matrix, Vector
from recipes import catalog, ROOT

OUT=ROOT/'Art'
GLB=OUT/'Creatures'
GLB.mkdir(parents=True,exist_ok=True)
MODELS=catalog()
PALETTE=sorted({p[1] for name,parts in MODELS for p in parts})
assert len(PALETTE)<=256
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.name="Claw Through Time"
scene.unit_settings.system='METRIC'
scene.render.engine='CYCLES'
scene.cycles.device='CPU'
scene.cycles.samples=6
scene.cycles.use_denoising=True
scene.render.resolution_x=1920
scene.render.resolution_y=1240
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.render.film_transparent=False
scene.view_settings.view_transform='Standard'
scene.render.filepath=str(OUT/'Collection.png')
scene.world=bpy.data.worlds.new("Museum evening")
scene.world.use_nodes=True
scene.world.node_tree.nodes['Background'].inputs['Color'].default_value=(.54,.64,.87,1)
scene.world.node_tree.nodes['Background'].inputs['Strength'].default_value=.81
scene.render.use_persistent_data=False

# Texture uses a single color tile per disconnected mesh component.
image=bpy.data.images.new("CTT • enamel palette",width=256,height=256,alpha=False)
image.colorspace_settings.name="sRGB"
palette=[tuple(int(hexcolor[i:i+2],16)/255 for i in (0,2,4))+(1,) for hexcolor in PALETTE]
palette += [(.06,.05,.14,1)]*(256-len(palette))
pixels=[]
for y in range(256):
    for x in range(256):
        pixels.extend(palette[(y//16)*16+x//16])
image.pixels.foreach_set(pixels)
image.update()
image.filepath_raw=str(OUT/'Palette.png')
image.file_format='PNG'
image.save()
image.pack()
material=bpy.data.materials.new('CTT • enamel')
material.use_nodes=True
nodes=material.node_tree.nodes
tex=nodes.new('ShaderNodeTexImage')
tex.image=image
tex.interpolation='Closest'
tex.location=(-420,160)
bsdf=nodes.get('Principled BSDF')
bsdf.inputs['Roughness'].default_value=.42
material.node_tree.links.new(tex.outputs['Color'],bsdf.inputs['Base Color'])

def pose(commands):
    T=Matrix.Identity(4)
    for kind,vec in commands:
        if kind=='f': T @= Matrix.Translation(vec)
        if kind=='a':
            for axis,angle in zip('XYZ',vec):
                T @= Matrix.Rotation(angle,4,axis)
        if kind=='dir': T @= Vector(vec).to_track_quat('Z','Y').to_matrix().to_4x4()
    return T

def resolutions(parts):
    # Choose the largest useful tessellation given the remaining budget.
    options={'block':[(1,1,12)],
        'sphere':[(6,4,36),(7,4,42),(8,5,64),(10,6,100),(12,8,168),(16,9,256),(18,12,396)],
        'cylinder':[(8,1,28),(10,1,36),(12,1,44),(16,1,60),(20,1,76),(24,1,92)]}
    ranks=[0]*len(parts)
    triangles=sum(options[p[0]][0][2] for p in parts)
    assert triangles<=2000
    while True:
        candidates=[]
        for j,(kind,_,size,_,_) in enumerate(parts):
            levels=options[kind]
            k=ranks[j]
            if k+1>=len(levels): continue
            cost=levels[k+1][2]-levels[k][2]
            if triangles+cost>2000: continue
            priority=(sum(size)+max(size))**1.42/levels[k][2]
            candidates.append((priority,j,cost))
        if not candidates: break
        _,index,cost=max(candidates)
        ranks[index]+=1
        triangles+=cost
    return [options[p[0]][k][:2] for p,k in zip(parts,ranks)]


def primitive(kind,n,rows):
    if kind=='block':
        V=[(sx,sy,sz) for sz in (-1,1) for sx,sy in [(-1,-1),(1,-1),(1,1),(-1,1)]]
        return V,[(q,False) for q in [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]]
    sphere=kind=='sphere'
    V=[]; F=[]
    for j in (range(1,rows) if sphere else range(2)):
        phi=math.pi*j/rows
        r=math.sin(phi) if sphere else 1
        z=-math.cos(phi)
        for i in range(n):
            theta=2*math.pi*(i+.5)/n
            V.append((r*math.cos(theta),r*math.sin(theta),z))
    rings=len(V)//n
    for row in range(rings-1):
        for i in range(n):
            a=row*n+i;b=row*n+(i+1)%n
            F.append(((a,b,b+n,a+n),True))
    if sphere:
        low,high=len(V),len(V)+1
        V.extend([(0,0,-1),(0,0,1)])
        last=(rings-1)*n
        for i in range(n):
            ne=(i+1)%n
            F.append(((ne,i,low),True))
            F.append(((last+i,last+ne,high),True))
    else:
        F.append((tuple(reversed(range(n))),False))
        F.append((tuple(range(n,n*2)),False))
    return V,F

def build(index,name,parts,collection):
    points=[];faces=[];tiles=[];smooth=[]
    for (kind,color,size,cmds,lum),detail in zip(parts,resolutions(parts)):
        Q=pose(cmds)
        V,F=primitive(kind,*detail)
        base=len(points)
        for vert in V:
            x,y,z=Q @ Vector([val*s*.5 for val,s in zip(vert,size)])
            points.append(Vector((x,-z,y))*.28)
        tile=PALETTE.index(color)
        for face,shade in F:
            faces.append(tuple(n+base for n in face))
            smooth.append(shade);tiles.append(tile)
    center=Vector([(max(p[q] for p in points)+min(p[q] for p in points))*.5 for q in (0,1)]+[min(p.z for p in points)])
    points=[tuple(p-center) for p in points]
    mesh=bpy.data.meshes.new(name+' • low poly')
    mesh.from_pydata(points,[],faces)
    mesh.materials.append(material)
    mesh.update()
    assert not mesh.validate()
    uv=mesh.uv_layers.new(name='UVMap')
    for face,tile,shade in zip(mesh.polygons,tiles,smooth):
        face.use_smooth=shade
        for i,loop in enumerate(face.loop_indices):
            angle=i*2*math.pi/face.loop_total
            uv.data[loop].uv=((tile%16+.5+.165*math.cos(angle))/16, (tile//16+.5+.165*math.sin(angle))/16)
    mesh.calc_loop_triangles()
    assert len(mesh.loop_triangles)<=2000
    obj=bpy.data.objects.new(name,mesh)
    collection.objects.link(obj)
    obj['SpeciesId']=index+1
    obj['Triangles']=len(mesh.loop_triangles)
    obj['OriginalPieces']=len(parts)
    obj['FaceDirection']='-Y'
    return obj

def check(path):
    import json
    data=path.read_bytes()
    magic,version,size,n,kind=struct.unpack_from('<4sIIII',data)
    assert (magic,version,size,kind)==(b'glTF',2,len(data),0x4E4F534A)
    doc=json.loads(data[20:20+n])
    assert len(doc['meshes'])==1 and len(doc['nodes'])==1
    assert len(doc['materials'])==1 and 'bufferView' in doc['images'][0]
    assert not doc.get('cameras')
    return sum(doc['accessors'][p['indices']]['count']//3 for p in doc['meshes'][0]['primitives'])

eras=['Arcade','Castle','Pyramid','Ice','Dino']
groups=[]
for i,label in enumerate(eras):
    collection=bpy.data.collections.new(str(i+1)+' • '+label)
    scene.collection.children.link(collection)
    groups.append(collection)
manifest=[]; objects=[]
for i,(name,parts) in enumerate(MODELS):
    obj=build(i,name,parts,groups[i//8])
    objects.append(obj)
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.context.view_layer.update()
    dims=list(obj.dimensions)
    file=GLB/(f'{i+1:02d}-'+name.replace(' ','-')+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(file),export_format='GLB',use_selection=True,export_cameras=False,export_lights=False,export_animations=False,export_yup=True,export_materials='EXPORT',export_texcoords=True,export_normals=True)
    obj.select_set(False)
    triangles=check(file)
    assert triangles==obj['Triangles']
    manifest.append(dict(id=i+1,name=name,era=eras[i//8],triangles=triangles,meshCount=1,dimensions_meters=[round(x,4) for x in dims],file=file.name))
    obj.location=((i%8-3.5)*1.71,0,(2-i//8)*1.78-dims[2]/2)
    obj.rotation_euler[2]=math.radians(13)
(OUT/'Manifest.json').write_text(json.dumps(manifest,indent=2)+'\n','utf8')
print('MODELS VERIFIED',len(objects),'max triangles:',max(m['triangles'] for m in manifest))

def point(o,target=(0,0,0)):
    o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()

rig=bpy.data.collections.new('Studio • not exported')
scene.collection.children.link(rig)
camdata=bpy.data.cameras.new('Lineup camera')
cam=bpy.data.objects.new('Lineup camera',camdata)
rig.objects.link(cam); cam.location=(0,-32,3.2)
point(cam); camdata.type='ORTHO'; camdata.ortho_scale=14.1
scene.camera=cam
for name,xyz,color,energy,size in [
        ('Key',(-4,-7,8),(1,.84,.7),730,6),
        ('Fill',(6,-5,4),(.7,.85,1),490,6),
        ('Edge',(-1,4,5),(.57,.74,1),690,5)]:
    data=bpy.data.lights.new(name,'AREA')
    data.energy=energy;data.color=color;data.shape='DISK';data.size=size
    ob=bpy.data.objects.new(name,data);rig.objects.link(ob);ob.location=xyz;point(ob)
back=bpy.data.meshes.new('Backdrop')
back.from_pydata([(-15,3,-12),(15,3,-12),(15,3,12),(-15,3,12)],[],[(0,1,2,3)])
obj=bpy.data.objects.new('Backdrop',back)
rig.objects.link(obj)
bg=bpy.data.materials.new('Midnight indigo')
bg.use_nodes=True
node=bg.node_tree.nodes['Principled BSDF']
node.inputs['Base Color'].default_value=(.027,.019,.094,1)
node.inputs['Roughness'].default_value=1
node.inputs['Specular IOR Level'].default_value=0
back.materials.append(bg)
for area in bpy.context.screen.areas if bpy.context.screen else []:
    if area.type=='VIEW_3D':
        area.spaces.active.region_3d.view_perspective='CAMERA'
        area.spaces.active.overlay.show_overlays=False
        area.spaces.active.shading.color_type='TEXTURE'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Claw Through Time.blend'),compress=True)
if '--no-render' not in sys.argv:
    bpy.ops.render.render(write_still=True)
