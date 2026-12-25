"""The Field Care magazine: the shared magazine mesh with a cover of its own (MagFieldCare_color.png, drawn beforehand)."""
import bpy, os, sys, json
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); import gritkit as g
g.OUT = os.path.join(g.HERE, "out", "remade"); d = os.path.join(g.OUT, "MagFieldCare"); old = os.path.join(g.OUT, "MagMedicalJournal", "MagMedicalJournal.blend")
bpy.ops.wm.open_mainfile(filepath=old); ob = next(o for o in bpy.data.objects if o.name == "MagMedicalJournal"); ob.name = ob.data.name = ob.data.materials[0].name = "MagFieldCare"
for im in bpy.data.images:
    if im.name.startswith("MagMedicalJournal"):
        if im.name.endswith("_color"): im.unpack(method="REMOVE") if im.packed_file else None; im.filepath = os.path.join(d, "MagFieldCare_color.png"); im.reload()
        im.name = im.name.replace("MagMedicalJournal", "MagFieldCare")
bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); bpy.context.view_layer.objects.active = ob
bpy.ops.export_scene.gltf(filepath=os.path.join(d, "MagFieldCare.glb"), export_format="GLB", use_selection=True, export_apply=True, export_yup=True)
json.dump({"name": "MagFieldCare", "tris": g._tris(ob.data)}, open(os.path.join(d, "stats.json"), "w"))
g.render(ob, d, "MagFieldCare", [("front", (.5, -1, .35), 1, None)], True, 20, "baked"); print("DONE MagFieldCare")
