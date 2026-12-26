"""Run with Blender in background. Exercises the saved files without saving changes."""
from pathlib import Path
import json
import math
import bpy

ART = Path(__file__).resolve().parents[1] / "Art"
models = json.loads((ART / "Manifest.json").read_text(encoding="utf-8"))
assert len(models) == 40 and [m["id"] for m in models] == list(range(1, 41))
assert {p.name for p in (ART / "Creatures").glob("*.glb")} == {m["file"] for m in models}

def check_mesh(obj, model):
    mesh = obj.data
    mesh.calc_loop_triangles()
    assert 0 < len(mesh.loop_triangles) == model["triangles"] <= 2000, model["name"]
    assert len(mesh.materials) == 1 and len(mesh.uv_layers) == 1
    assert all(math.isfinite(c) for vertex in mesh.vertices for c in vertex.co)
    assert min(vertex.co.z for vertex in mesh.vertices) > -0.0001
    images = [node.image for node in mesh.materials[0].node_tree.nodes if node.type == "TEX_IMAGE"]
    assert images and tuple(images[0].size) == (256, 256), model["name"]
    assert all(abs(d - e) < .0001 for d, e in zip(obj.dimensions, model["dimensions_meters"])), (model, obj.dimensions)
    return images[0]

bpy.ops.wm.open_mainfile(filepath=str(ART / "Claw Through Time.blend"), use_scripts=False)
scene = bpy.context.scene
assert scene.name == "Claw Through Time" and scene.camera
objects = [o for o in scene.objects if "SpeciesId" in o]
assert len(objects) == 40
for obj in objects:
    model = models[obj["SpeciesId"] - 1]
    assert obj.name == model["name"] and obj.type == "MESH"
    assert check_mesh(obj, model).packed_file
assert len({obj["SpeciesId"] for obj in objects}) == 40
print("Saved Blender file verified with 40 editable pets and a packed palette.")

bpy.ops.wm.read_factory_settings(use_empty=True)
for model in models:
    path = str(ART / "Creatures" / model["file"])
    old = set(bpy.data.objects)
    assert bpy.ops.import_scene.gltf(filepath=path) == {"FINISHED"}, path
    new = set(bpy.data.objects) - old
    assert len(new) == 1, path
    obj = new.pop()
    assert obj.type == "MESH" and obj.name == model["name"]
    check_mesh(obj, model)
print("Verified all 40 imported GLBs with material, dimensions, ground level, UVs and triangle counts.")

bpy.ops.wm.open_mainfile(filepath=str(ART / "Time Harbor.blend"), use_scripts=False)
scene=bpy.context.scene
assert {obj.name for obj in scene.objects if obj.type=="CAMERA"}=={"Map","Welcome","Claw"}
assert scene.camera.name=="Claw"
assert scene.objects["GrandClaw"].type=="MESH" and scene.objects["TimeVortex"].type=="MESH"
for i in range(1,7):
    assert scene.objects.get(f"Gallery{i}")
assert len([obj for obj in scene.objects if obj.type=="FONT" and obj.data.body=="MUSEUM"])==6
for fn,size in (("Time Harbor.png",(1920,1080)),("Collection.png",(1920,1240))):
    image=bpy.data.images.load(str(ART/fn))
    assert tuple(image.size)==size,fn
print("Time Harbor re-opened with six galleries and three cameras. Both preview renders have the expected resolution.")
