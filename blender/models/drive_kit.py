"""Shared by the driveable vehicles: one vehicle is several meshes (body, wheel, bars...), baked one by one and then rendered together.
Nose at -Y, ground at z 0. A wheel is modelled round its own hub, axle along X; a steering wheel lies flat round its own centre.
  python <vehicle>.py -- --preview      quick look with the raw materials, no baking"""
import sys, os, math; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from veh_lib import *
UP = os.path.join(os.path.dirname(g.HERE), "upload_vehicles")
FLOOR, MUD = 0, .45                                      # height of the ground in the renders, and how muddy the body is
parts, RAW = {}, "--preview" in sys.argv
bake_render, g.render = g.render, lambda *a: None        # finish() must not render each mesh alone

def take(name): parts[name] = list(g.pieces); g.pieces.clear()
def W(o):                                                # painted masks read the place on the vehicle, not in the piece
    a = o.data.attributes.get("rest") or o.data.attributes.new("rest", "FLOAT_VECTOR", "POINT")
    for d, v in zip(a.data, o.data.vertices): d.vector = o.matrix_world @ v.co
    return o
def both(fn): return [fn(s) for s in (1, -1)]
def bar(a, b, w, h, mat, **k):
    """square bar between two points"""
    a, b = Vector(a), Vector(b); o = g.box((0, 0, 0), (w, (b - a).length, h), mat, grain="Y", **k)
    o.matrix_world = Matrix.Translation((a + b) / 2) @ (b - a).to_track_quat("Y", "Z").to_matrix().to_4x4(); return o
def bolts(pts, axis="X", r=.05, mat="steel"):
    rot = {"X": (0, 90, 0), "Y": (90, 0, 0), "Z": (0, 0, 0)}[axis]
    for p in pts: g.cyl(p, r, .07, mat, 6, rot, bevel=0)
def lamp(c, r, d=(0, -1, 0), mat="lens", guard=True, body="steel_dark"):
    """round lamp looking along d"""
    q = Vector(d).to_track_quat("Z", "Y").to_matrix().to_4x4(); M = Matrix.Translation(c) @ q; n = len(g.pieces)
    g.lathe((0, 0, 0), [(r * .45, -r * .8), (r * .95, -r * .3), (r * 1.08, 0), (r * 1.08, .07), (r * .93, .07), (r * .9, .02)], body, 12)
    g.lathe((0, 0, 0), [(r * .92, .0), (r * .9, .04), (r * .55, .1), (0, .12)], mat, 12, smooth=70)
    if guard: g.tube([(-r, 0, .08), (-r * .5, 0, .2), (r * .5, 0, .2), (r, 0, .08)], .03, "steel_dark", 4); g.tube([(0, -r, .08), (0, -r * .5, .2), (0, r * .5, .2), (0, r, .08)], .03, "steel_dark", 4)
    for o in g.pieces[n:]: o.matrix_world = M @ o.matrix_world
def jerry(loc, rot=(0, 0, 0), mat="paint_red"):
    n = len(g.pieces)
    g.prism((0, 0, 0), rpoly([(-.42, 0), (.42, 0), (.42, 1.02), (.2, 1.18), (-.42, 1.18)], .08, 1), .36, mat, bevel=.03)
    for s in (1, -1): bar((-.27, s * .19, .25), (.27, s * .19, .9), .06, .03, mat, bevel=0); bar((.27, s * .19, .25), (-.27, s * .19, .9), .06, .03, mat, bevel=0)
    g.tube([(-.32, 0, 1.17), (-.3, 0, 1.3), (.02, 0, 1.3), (.06, 0, 1.17)], .035, mat, 5); g.cyl((.3, 0, 1.18), .08, .14, "steel_dark", 8, (0, 25, 0), bevel=0)
    M = Matrix.Translation(loc) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4()
    for o in g.pieces[n:]: o.matrix_world = M @ o.matrix_world
def tyre(R, w, rim, lugs=22, spokes=None, tread=True, segs=28, rimr=.56, hub=.16):
    """chunky tyre with real lugs on a rim; hub at 0, axle along X"""
    r = R - (.05 * R if tread else 0); h = w / 2
    revolve([(-h * .72, r * rimr), (-h, r * .74), (-h * .97, r * .9), (-h * .74, r * .985), (-h * .3, r), (h * .3, r), (h * .74, r * .985), (h * .97, r * .9), (h, r * .74), (h * .72, r * rimr)], segs, "rubber")
    for i in range(lugs if tread else 0):
        for s in (1, -1):
            a = 2 * math.pi * (i + (.5 if s > 0 else 0)) / lugs; M = Euler((a, 0, 0)).to_matrix().to_4x4()
            o = g.box((s * h * .5, 0, r + R * .015), (h * .92, 2 * math.pi * R / lugs * .6, R * .055), "rubber", (0, s * 5, s * 14), bevel=0); o.matrix_world = M @ o.matrix_world
            o = g.box((s * h * .97, 0, r * .915), (h * .12, 2 * math.pi * R / lugs * .55, R * .1), "rubber", (0, s * 24, 0), bevel=0); o.matrix_world = M @ o.matrix_world
    k = r * rimr
    if spokes is None:                                   # pressed steel wheel, the same from both sides
        revolve([(-h * .78, k * 1.03), (-h * .7, k * .93), (h * .25, k * .8), (h * .42, k * .6), (h * .3, k * .3), (h * .34, .001), (h * .1, .001), (h * .06, k * .3), (h * .18, k * .6), (h * .0, k * .8), (h * .7, k * .93), (h * .82, k * 1.03)], 20, rim)
        g.lathe((h * .3, 0, 0), [(hub, 0), (hub, .16), (hub * .7, .24), (0, .25)], "steel_dark", 10, (0, 90, 0))
        for i in range(6): a = math.pi * i / 3; g.cyl((h * .36, k * .42 * math.cos(a), k * .42 * math.sin(a)), .055, .12, "steel", 6, (0, 90, 0), bevel=0)
        for i in range(8): a = math.pi * (i + .5) / 4; g.cyl((h * .36, k * .7 * math.cos(a), k * .7 * math.sin(a)), k * .1, .03, "liner", 8, (0, 90, 0), bevel=0)

def done(place, views, tex, skip=()):
    """place: {mesh name: [(loc, rot degrees)]} for the renders. Bakes each mesh, writes the GLBs and renders the whole vehicle."""
    name = place.pop("name"); d = os.path.join(UP, "previews"); os.makedirs(d, exist_ok=True); allo = {k: list(v) for k, v in parts.items()}; tot = 0
    for k, obs in parts.items():
        g.pieces[:] = obs; outward(); n = sum(g._tris(o.data) for o in obs); tot += n; print("TRIS", k, n); assert n <= 20000, k
    if not RAW:
        for k, obs in parts.items():
            alone = place.get(k, [((0, 0, 0), (0, 0, 0))]) != [((0, 0, 0), (0, 0, 0))]
            for j, q in allo.items():
                for o in q: o.hide_render = j != k and (alone or place.get(j, [((0, 0, 0), (0, 0, 0))]) != [((0, 0, 0), (0, 0, 0))] or "Glass" in j)
            g.pieces[:] = obs; ob = g.finish(k, tris=20000, tex=tex.get(k, 512), origin=(0, 0, 0), mud=0 if alone else MUD); allo[k] = [ob]
            import shutil; shutil.copy(os.path.join(g.OUT, k, k + ".glb"), os.path.join(UP, k + ".glb"))
    s = bpy.context.scene; made = []
    for k, obs in allo.items():
        for o in obs: o.hide_render = True
        for loc, rot in place.get(k, [((0, 0, 0), (0, 0, 0))]):
            M = Matrix.Translation(loc) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4()
            for o in obs: c = o.copy(); s.collection.objects.link(c); c.matrix_world = M @ o.matrix_world; c.hide_render = False; made.append((k, c))
    gm = bpy.data.materials.new("clear"); gm.use_nodes = True; b = gm.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (.35, .42, .42, 1); b.inputs["Roughness"].default_value = .08; b.inputs["Alpha"].default_value = .22
    for k, c in made:
        if "Glass" in k:
            c.data = c.data.copy(); c.data.materials.clear(); c.data.materials.append(gm)
    bpy.context.view_layer.update(); render(name, d, views, [c for _, c in made])
    print("VEHICLE", name, "total", tot)

def render(name, d, views, obs):
    s = bpy.context.scene; pts = [o.matrix_world @ Vector(b) for o in obs for b in o.bound_box]; lo = Vector(map(min, zip(*pts))); hi = Vector(map(max, zip(*pts))); ctr = (lo + hi) / 2; rad = (hi - ctr).length; print("SIZE", [round(x, 2) for x in hi - lo], [round(x, 2) for x in lo])
    w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = g.rgb((150, 160, 168)); w.node_tree.nodes["Background"].inputs[1].default_value = 1.05
    l = bpy.data.lights.new("l", "SUN"); l.energy = 5.2; l.color = (1, .87, .7); l.angle = .03; o = bpy.data.objects.new("l", l); o.rotation_euler = (math.radians(50), 0, math.radians(40)); s.collection.objects.link(o)
    bpy.ops.mesh.primitive_plane_add(size=rad * 60, location=(0, 0, FLOOR)); f = bpy.context.object; m = bpy.data.materials.new("floor"); m.use_nodes = True; f.data.materials.append(m)
    G = g.N(m.node_tree); p = m.node_tree.nodes.new("ShaderNodeNewGeometry").outputs["Position"]; b = m.node_tree.nodes["Principled BSDF"]
    m.node_tree.links.new(G.mix(G.rng(G.noise(p, .6, 9, .7), .35, .65), (62, 54, 42), (98, 88, 70)), b.inputs["Base Color"]); b.inputs["Roughness"].default_value = 1
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(cam); s.camera = cam; cam.data.clip_start = .05; cam.data.clip_end = 5000
    s.render.resolution_x, s.render.resolution_y = 1280, 800; s.cycles.samples = 32 if RAW else 64; s.cycles.use_denoising = True
    for suf, a, zoom, tgt in views:
        if suf in ("driver", "cab"):                         # the game's ambient light, which a path-traced cab does not get
            q = bpy.data.lights.new("q", "POINT"); q.energy = 160; q.shadow_soft_size = .6; q = bpy.data.objects.new("q", q); q.location = (0, 1.3, 6.5); s.collection.objects.link(q)
        if zoom is None: cam.data.lens_unit = "FOV"; cam.data.angle = math.radians(95); cam.location = Vector(a); cam.rotation_euler = (Vector(tgt) - cam.location).to_track_quat("-Z", "Y").to_euler()
        else:
            cam.data.lens_unit = "MILLIMETERS"; cam.data.lens = 50; t = Vector(tgt) if tgt else ctr; cam.location = t + Vector(a).normalized() * rad * 3 * zoom; cam.rotation_euler = (t - cam.location).to_track_quat("-Z", "Y").to_euler()
        s.render.filepath = os.path.join(d, f"{name}_{'draft_' if RAW else ''}{suf}.png"); bpy.ops.render.render(write_still=True)
