"""2x2 of every block from the baked GLBs: bounds assert, coplanar-overlap count, two renders on a magenta sky (gaps glow)."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base_kit import *
g.start(2); sc = bpy.context.scene; B = ["PlankBlock", "CobbleBlock", "ConcreteBlock", "SteelBlock"]; N = B + ["PlankPanel", "ConcretePanel"]; lib = {}
for n in N + [b + "Damaged" for b in B] + ["WoodFrame", "PlankStairs", "ConcreteStairs"]:
    bpy.ops.object.select_all(action="DESELECT"); bpy.ops.import_scene.gltf(filepath=os.path.join(g.OUT, n, n + ".glb")); ob = [o for o in bpy.context.selected_objects if o.type == "MESH"][0]
    me = ob.data; me.transform(ob.matrix_world); bpy.data.objects.remove(ob); lib[n] = me; y = .5 if "Panel" in n else 2
    err = max(abs(f(v.co[i] for v in me.vertices) - w) for i, lo, hi in ((0, -2, 2), (1, -y, y), (2, 0, 4)) for f, w in ((min, lo), (max, hi)))
    # flicker: same-facing triangles in one plane, centre of one inside the other
    me.calc_loop_triangles(); T = [([Vector(me.vertices[i].co) for i in t.vertices], t.normal.copy()) for t in me.loop_triangles if t.area > .01]; bins = {}; hit = 0
    for i, (t, m) in enumerate(T): bins.setdefault((round(m.x, 2), round(m.y, 2), round(m.z, 2)), []).append(i)
    for b in bins.values():
        for i in b:
            c = sum(T[i][0], Vector()) / 3; m = T[i][1]
            for j in b:
                q = T[j][0]
                if i != j and abs((c - q[0]).dot(m)) < .002 and all((q[(k + 1) % 3] - q[k]).cross(c - q[k]).dot(m) > 1e-4 for k in range(3)): hit += 1
    print("LINE", n, "bounds error", round(err, 4), "coplanar overlaps", hit); assert err < .002, n
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (1, 0, 1, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .5
for r, e in (((50, 0, 40), 4), ((40, 0, -50), 1.5)): l = bpy.data.lights.new("s", "SUN"); l.energy = e; o = bpy.data.objects.new("s", l); o.rotation_euler = [math.radians(v) for v in r]; sc.collection.objects.link(o)
c = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(c); sc.camera = c; sc.render.resolution_x, sc.render.resolution_y = 1500, 520; sc.cycles.samples = 40; c.data.lens = 38
c.location = (13, -30, 5.5); c.rotation_euler = (Vector((13, 0, 4)) - c.location).to_track_quat("-Z", "Y").to_euler(); os.makedirs(os.path.join(g.OUT, "_base"), exist_ok=True)
for k in (0, 1):
    obs = []
    for i, n in enumerate(N[k * 3:k * 3 + 3]):
        for a in (0, 1):
            for b in (0, 1):
                o = bpy.data.objects.new(n, lib[n]); sc.collection.objects.link(o); obs.append(o); o.location = (i * 11 + a * 4, 0, b * 4); o.rotation_euler.z = 0 if "Panel" in n else (a + 2 * b) * math.pi / 2
    sc.render.filepath = os.path.join(g.OUT, "_base", f"tile{k}.png"); bpy.ops.render.render(write_still=True)
    for o in obs: bpy.data.objects.remove(o)
print("DONE tilecheck")
