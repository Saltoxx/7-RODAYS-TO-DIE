"""Shared kit for gritty, realistic Roblox props. 1 Blender unit = 1 stud, Z up, front faces -Y.

    import gritkit as g
    g.start()
    g.plank((0,0,1), (6,1,.25), mat="wood")      # pieces: box plank cyl tube lathe prism wedge mesh
    g.finish("Name", tris=1500, tex=1024)        # join, UV, bake 4 maps, GLB, stats, review renders
Every piece carries its own texture space (attribute gco: grain runs along local X) and random tint (attribute pid),
so pieces never share a pattern and there are no texture seams. Materials are procedural and baked.
"""
import bpy, bmesh, math, os, random, json, sys
from mathutils import Vector, Matrix, Euler, noise

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
rng = random.Random(7)
pieces = []

def start(seed=7):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rng.seed(seed); pieces.clear(); _mats.clear()
    s = bpy.context.scene
    s.unit_settings.system = "NONE"
    s.render.engine = "CYCLES"
    p = bpy.context.preferences.addons["cycles"].preferences
    try:
        p.compute_device_type = "OPTIX"; p.get_devices()
        for d in p.devices: d.use = d.type == "OPTIX"
        s.cycles.device = "GPU"
    except Exception as e: print("CPU render:", e)
    s.view_settings.view_transform = "AgX"

# ------------------------------------------------------------------ pieces
def _add(bm, mat, loc, rot, grain="X", bevel=0.03, smooth=35, jitter=0.0):
    """bm in local space -> object. grain: local axis the wood grain / scratches follow."""
    if jitter:
        sd = Vector((rng.random() * 99, rng.random() * 99, rng.random() * 99))
        for v in bm.verts: v.co += noise.noise_vector(v.co * 0.9 + sd) * jitter
    me = bpy.data.meshes.new("p"); 
    if bevel:
        es = [e for e in bm.edges if e.is_manifold and e.calc_face_angle(0) > math.radians(smooth)]
        if es: bmesh.ops.bevel(bm, geom=es, offset=bevel, segments=1, affect="EDGES", clamp_overlap=True)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    off = Vector((rng.uniform(-50, 50), rng.uniform(-50, 50), rng.uniform(-50, 50)))
    perm = {"X": (0, 1, 2), "Y": (1, 0, 2), "Z": (2, 1, 0)}[grain]
    co = [Vector((v.co[perm[0]], v.co[perm[1]], v.co[perm[2]])) + off for v in bm.verts]
    bm.to_mesh(me); bm.free()
    a = me.attributes.new("gco", "FLOAT_VECTOR", "POINT")
    for i, c in enumerate(co): a.data[i].vector = c
    r = rng.random(); a = me.attributes.new("pid", "FLOAT", "POINT")
    for d in a.data: d.value = r
    ob = bpy.data.objects.new("p", me); bpy.context.scene.collection.objects.link(ob)
    ob.matrix_world = Matrix.LocRotScale(Vector(loc), Euler([math.radians(x) for x in rot]), None)
    me.materials.append(material(mat))
    for f in me.polygons: f.use_smooth = True
    me.set_sharp_from_angle(angle=math.radians(smooth))
    pieces.append(ob); return ob

def box(loc, size, mat="wood", rot=(0, 0, 0), grain=None, bevel=0.03, cuts=0, jitter=0.0):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, verts=bm.verts, vec=size)
    if cuts:
        ax = max(range(3), key=lambda i: size[i])
        es = [e for e in bm.edges if abs((e.verts[0].co - e.verts[1].co)[ax]) > size[ax] * .9]
        bmesh.ops.subdivide_edges(bm, edges=es, cuts=cuts, use_grid_fill=True)
    g = grain or "XYZ"[max(range(3), key=lambda i: size[i])]
    return _add(bm, mat, loc, rot, g, bevel, jitter=jitter)

def plank(loc, size, mat="wood", rot=(0, 0, 0), warp=0.04, chip=0.12, bevel=0.025):
    """Old board: long axis is the biggest size, slightly bowed, with uneven broken ends."""
    ax = max(range(3), key=lambda i: size[i]); L = size[ax]
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, verts=bm.verts, vec=size)
    es = [e for e in bm.edges if abs((e.verts[0].co - e.verts[1].co)[ax]) > L * .9]
    bmesh.ops.subdivide_edges(bm, edges=es, cuts=2, use_grid_fill=True)
    b1, b2 = rng.uniform(-warp, warp), rng.uniform(-warp, warp); thin = min(range(3), key=lambda i: size[i])
    for v in bm.verts:
        t = v.co[ax] / (L / 2)
        v.co[thin] += b1 * (1 - t * t) + b2 * t * 0.5
        if abs(t) > .99: v.co[ax] -= math.copysign(rng.uniform(0, chip), t)
    return _add(bm, mat, loc, rot, "XYZ"[ax], bevel)

def lathe(loc, profile, mat, segs=12, rot=(0, 0, 0), bevel=0, smooth=35, grain="Z", jitter=0.0, squash=1.0):
    """profile: [(radius, z)...] bottom to top, local Z axis. Radius 0 closes to a point; ends are capped."""
    bm = bmesh.new(); rings = []
    for r, z in profile:
        if r <= 1e-5: rings.append([bm.verts.new((0, 0, z))])
        else: rings.append([bm.verts.new((r * math.cos(2 * math.pi * i / segs), squash * r * math.sin(2 * math.pi * i / segs), z)) for i in range(segs)])
    for a, b in zip(rings, rings[1:]):
        for i in range(segs):
            j = (i + 1) % segs
            q = [a[i % len(a)], a[j % len(a)], b[j % len(b)], b[i % len(b)]]
            q = list(dict.fromkeys(q))
            if len(q) > 2: bm.faces.new(q)
    for ring in (rings[0], rings[-1]):
        if len(ring) > 1: bm.faces.new(ring)
    return _add(bm, mat, loc, rot, grain, bevel, smooth, jitter)

def cyl(loc, r, h, mat, segs=12, rot=(0, 0, 0), r2=None, bevel=0.02, **k):
    return lathe(loc, [(r, -h / 2), (r if r2 is None else r2, h / 2)], mat, segs, rot, bevel, **k)

def tube(points, r, mat, segs=8, closed=False):
    """Bent pipe, bar, wire or rope through world points."""
    pts = [Vector(p) for p in points]; n = len(pts); bm = bmesh.new(); rings = []; up = None
    for i, p in enumerate(pts):
        a = pts[i - 1] if (i or closed) else p; b = pts[(i + 1) % n] if (i < n - 1 or closed) else p
        t = (b - a).normalized()
        if up is None: up = t.orthogonal().normalized()
        up = (up - t * up.dot(t)).normalized(); s = t.cross(up)
        rings.append([bm.verts.new(p + (up * math.cos(2 * math.pi * k / segs) + s * math.sin(2 * math.pi * k / segs)) * r) for k in range(segs)])
    for i in range(n if closed else n - 1):
        a, b = rings[i], rings[(i + 1) % n]
        for k in range(segs): bm.faces.new((a[k], a[(k + 1) % segs], b[(k + 1) % segs], b[k]))
    if not closed: bm.faces.new(rings[0]); bm.faces.new(rings[-1])
    return _add(bm, mat, (0, 0, 0), (0, 0, 0), "X", 0, 50)

def prism(loc, outline, depth, mat, rot=(0, 0, 0), bevel=0.03, grain="X", smooth=35, taper=None):
    """Extrude a 2D outline [(x, z)...] by depth along Y. taper=(sx, sz) scales the back face."""
    bm = bmesh.new(); f = [bm.verts.new((x, -depth / 2, z)) for x, z in outline]
    sx, sz = taper or (1, 1); k = [bm.verts.new((x * sx, depth / 2, z * sz)) for x, z in outline]
    bm.faces.new(f); bm.faces.new(k); n = len(f)
    for i in range(n): bm.faces.new((f[i], f[(i + 1) % n], k[(i + 1) % n], k[i]))
    return _add(bm, mat, loc, rot, grain, bevel, smooth)

def mesh(verts, faces, mat, loc=(0, 0, 0), rot=(0, 0, 0), bevel=0.03, grain="X", smooth=35, jitter=0.0):
    bm = bmesh.new(); vs = [bm.verts.new(v) for v in verts]
    for f in faces: bm.faces.new([vs[i] for i in f])
    return _add(bm, mat, loc, rot, grain, bevel, smooth, jitter)

def loft(sections, mat, loc=(0, 0, 0), rot=(0, 0, 0), bevel=0, grain="X", smooth=40, jitter=0.0):
    """Skin through same-length closed 3D point loops (car bodies, handles, blades). Ends are capped."""
    n = len(sections[0]); v = [p for s in sections for p in s]
    f = [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for i in range(len(sections) - 1) for k in range(n)]
    return mesh(v, f + [tuple(range(n)), tuple(range((len(sections) - 1) * n, len(sections) * n))], mat, loc, rot, bevel, grain, smooth, jitter)

def cut(ob, cutter):
    """Boolean difference; the cutter piece is removed. Cut faces keep the cutter's material slot."""
    pieces.remove(cutter); m = ob.modifiers.new("b", "BOOLEAN"); m.object = cutter; m.solver = "EXACT"
    bpy.context.view_layer.objects.active = ob; bpy.ops.object.modifier_apply(modifier="b")
    bpy.data.objects.remove(cutter); return ob

# ------------------------------------------------------------------ materials
_mats = {}
class N:
    """Tiny node-graph helper: every method returns an output socket."""
    def __init__(s, nt): s.nt = nt
    def n(s, t, ins=None, out=0, **props):
        nd = s.nt.nodes.new(t)
        for k, v in props.items(): setattr(nd, k, v)
        for k, v in (ins or {}).items():
            if isinstance(v, bpy.types.NodeSocket): s.nt.links.new(v, nd.inputs[k])
            else: nd.inputs[k].default_value = v
        return nd.outputs[out]
    def attr(s, name, out="Vector"): return s.n("ShaderNodeAttribute", out=out, attribute_name=name)
    def m(s, op, a, b=0.0, c=0.0): return s.n("ShaderNodeMath", {0: a, 1: b, 2: c}, operation=op)
    def scale(s, v, xyz): return s.n("ShaderNodeVectorMath", {0: v, 1: xyz}, operation="MULTIPLY")
    def noise(s, v, sc, detail=5, rough=.6, dist=0): return s.n("ShaderNodeTexNoise", {"Vector": v, "Scale": sc, "Detail": detail, "Roughness": rough, "Distortion": dist})
    def vor(s, v, sc, feature="DISTANCE_TO_EDGE"): return s.n("ShaderNodeTexVoronoi", {"Vector": v, "Scale": sc}, feature=feature)
    def rng(s, v, a, b, c=0.0, d=1.0): return s.n("ShaderNodeMapRange", {"Value": v, "From Min": a, "From Max": b, "To Min": c, "To Max": d}, clamp=True)
    def mix(s, f, a, b, mode="MIX"):
        nd = s.nt.nodes.new("ShaderNodeMix"); nd.data_type = "RGBA"; nd.blend_type = mode
        for i, v in ((0, f), (6, a), (7, b)):
            if isinstance(v, bpy.types.NodeSocket): s.nt.links.new(v, nd.inputs[i])
            else: nd.inputs[i].default_value = v if i == 0 else rgb(v)
        return nd.outputs[2]

def rgb(h):
    """sRGB 0-255 tuple -> linear RGBA"""
    if len(h) == 4: return h
    f = lambda c: c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4
    return tuple(f(c / 255) for c in h) + (1,)

# name: (kind, main colour, second colour, options)
MATS = {
    "wood":       ("wood", (128, 113, 92), (68, 57, 46), {}),                 # weathered brown-grey board
    "wood_old":   ("wood", (112, 106, 96), (66, 61, 54), {}),                 # silvered barn wood
    "wood_fresh": ("wood", (158, 132, 96), (100, 78, 52), {}),                # sawn / sharpened
    "wood_dark":  ("wood", (82, 62, 45), (44, 33, 25), {}),
    "wood_blood": ("wood", (132, 115, 92), (70, 57, 45), {"blood": .4, "tip": (1.5, 3.0)}),
    "wood_tip":   ("wood", (146, 122, 92), (90, 70, 50), {"blood": 1.0}),
    "bark":       ("bark", (86, 70, 54), (42, 34, 27), {}),
    "steel":      ("metal", (96, 97, 98), (58, 59, 61), {"rust": .48, "rough": .58}),
    "steel_dark": ("metal", (56, 57, 59), (33, 34, 36), {"rust": .4, "rough": .6}),
    "gunmetal":   ("metal", (44, 46, 50), (28, 29, 32), {"rust": .03, "rough": .42}),
    "rust":       ("metal", (94, 72, 58), (60, 46, 38), {"rust": .95}),
    "brass":      ("metal", (168, 128, 64), (112, 80, 40), {"rust": 0}),
    "paint_red":  ("paint", (112, 42, 34), (76, 30, 26), {}),
    "paint_blue": ("paint", (62, 84, 104), (42, 58, 74), {}),
    "paint_green":("paint", (74, 86, 62), (52, 62, 44), {}),
    "paint_white":("paint", (176, 170, 156), (138, 132, 118), {}),
    "paint_yellow":("paint", (170, 128, 44), (126, 92, 32), {}),
    "paint_grey": ("paint", (112, 114, 112), (82, 84, 84), {}),
    "concrete":   ("stone", (136, 132, 124), (98, 95, 89), {"cracks": 1}),
    "cinder":     ("stone", (124, 121, 115), (92, 89, 84), {"cracks": .3}),
    "plaster":    ("stone", (168, 158, 138), (128, 118, 100), {"cracks": .7}),
    "brick":      ("brick", (112, 68, 54), (76, 48, 40), {}),
    "rubber":     ("plain", (34, 33, 32), (22, 21, 21), {"rough": .85}),
    "plastic":    ("plain", (48, 48, 48), (34, 34, 34), {"rough": .55}),
    "cloth":      ("cloth", (128, 118, 98), (88, 80, 64), {}),
    "cloth_red":  ("cloth", (112, 40, 34), (72, 26, 24), {}),
    "tarp":       ("cloth", (66, 82, 88), (44, 54, 58), {}),
    "leather":    ("cloth", (78, 52, 34), (46, 30, 20), {"rough": .6}),
    "glass":      ("plain", (40, 48, 50), (26, 32, 34), {"rough": .15}),
    "shingle":    ("shingle", (78, 72, 66), (48, 44, 41), {}),
    "tape":       ("plain", (116, 118, 118), (88, 90, 90), {"rough": .45}),
}

def material(name):
    if name in _mats: return _mats[name]
    kind, c1, c2, o = MATS[name]
    mt = bpy.data.materials.new(name); _mats[name] = mt; mt.use_nodes = True
    nt = mt.node_tree; nt.nodes.clear(); g = N(nt)
    v, pid = g.attr("gco"), g.attr("pid", "Fac")
    geo = nt.nodes.new("ShaderNodeNewGeometry"); pos, nrm = geo.outputs["Position"], geo.outputs["Normal"]
    big = g.noise(pos, .55, 4); med = g.noise(v, 2.2, 6); fine = g.noise(v, 26, 4, .7)
    metal, rough = 0.0, o.get("rough", .85)
    # edges that catch wear: rounded normal differs from the real one
    bev = g.n("ShaderNodeBevel", {"Radius": .07}, samples=6)
    edge = g.m("SUBTRACT", 1.0, g.n("ShaderNodeVectorMath", {0: bev, 1: nrm}, out="Value", operation="DOT_PRODUCT"))
    edge = g.rng(g.m("MULTIPLY", edge, g.rng(g.noise(v, 5, 5), .3, .62, .25, 2.2)), .015, .12)
    height, hs = fine, .012
    if kind in ("wood", "bark"):
        wv = g.scale(v, (.32, 3.2, 3.2)); warp = g.noise(g.scale(v, (.5, 1.4, 1.4)), 1.0, 3)
        rings = g.n("ShaderNodeTexNoise", {"Vector": wv, "Scale": 2.4, "Detail": 7, "Roughness": .62, "Distortion": .9})
        fib = g.noise(g.scale(v, (1.1, 30, 30)), 1.0, 5, .7)
        grain = g.m("MULTIPLY_ADD", rings, .62, g.m("MULTIPLY", fib, .38))
        col = g.mix(g.rng(grain, .42, .58), c2, c1)
        crack = g.rng(g.noise(g.scale(v, (.42, 9, 9)), 1.0, 4, .55, .3), .35, .41, 1, 0)
        col = g.mix(g.m("MULTIPLY", crack, .85), col, tuple(c * .28 for c in c2))
        knot = g.rng(g.vor(g.scale(v, (.45, 1.15, 1.15)), .9, "F1"), .05, .16, 1, 0)
        col = g.mix(g.m("MULTIPLY", knot, .75), col, tuple(c * .45 for c in c2))
        col = g.mix(g.m("MULTIPLY", g.rng(warp, .5, .72), .35), col, (122, 119, 112))   # sun-bleached patches
        col = g.mix(g.m("MULTIPLY", edge, .5), col, tuple(min(255, c * 1.3) for c in c1))
        height = g.m("SUBTRACT", grain, g.m("MULTIPLY", crack, .9)); hs = .085 if kind == "wood" else .14
        rough = g.rng(grain, .3, .7, .92, .74)
    elif kind in ("metal", "paint"):
        scr = g.noise(g.scale(v, (1.2, 24, 24)), 1.0, 3)
        col = g.mix(g.rng(g.m("MULTIPLY_ADD", med, .7, g.m("MULTIPLY", scr, .3)), .35, .65), c2, c1)
        rcol = g.mix(g.rng(g.noise(v, 7, 7, .7), .35, .65), (48, 33, 26), (104, 68, 46))
        rcol = g.mix(g.rng(g.noise(v, 18, 4), .5, .75), rcol, (78, 52, 39))
        r = o.get("rust", .52)
        blot = g.m("MULTIPLY_ADD", big, .45, g.m("MULTIPLY", g.noise(v, 3.4, 8, .68), .55))
        drip = g.noise(g.scale(pos, (3.2, 3.2, .35)), 1.0, 5)                          # vertical run-off streaks
        blot = g.m("MULTIPLY_ADD", drip, .22, g.m("MULTIPLY", blot, .78))
        th = .74 - .34 * r
        rm = g.rng(g.m("MULTIPLY_ADD", edge, .16 if kind == "paint" else .07, blot), th - .025, th + .045)
        if r == 0: rm = 0.0
        if kind == "paint":
            bare = g.rng(g.m("MULTIPLY_ADD", edge, .22, blot), th - .045, th - .03)
            col = g.mix(g.m("MULTIPLY", g.rng(big, .4, .7), .3), col, tuple(min(255, c * 1.25 + 18) for c in c1))  # sun fade
            col = g.mix(bare, col, (96, 90, 84)); metal = g.m("MULTIPLY", bare, .6); rough = g.rng(med, .3, .7, .5, .68)
        else:
            col = g.mix(g.m("MULTIPLY", edge, .55), col, tuple(min(255, c * 1.7 + 14) for c in c1)); metal = .7
            rough = g.rng(med, .3, .7, o.get("rough", .5) - .1, o.get("rough", .5) + .12)
        if r:
            col = g.mix(rm, col, rcol)
            metal = g.m("MULTIPLY", metal, g.m("SUBTRACT", 1.0, rm)); rough = g.m("MAXIMUM", rough, g.m("MULTIPLY", rm, .9))
            height = g.m("MULTIPLY_ADD", rm, g.noise(v, 22, 5, .7), g.m("MULTIPLY", scr, .06)); hs = .03
        else: height, hs = scr, .006
    elif kind == "stone":
        col = g.mix(g.rng(g.m("MULTIPLY_ADD", med, .6, g.m("MULTIPLY", big, .4)), .36, .64), c2, c1)
        pits = g.rng(g.vor(v, 9, "F1"), .1, .2, 1, 0); pits = g.m("MULTIPLY", pits, g.rng(g.noise(v, 3, 2), .5, .6))
        cv = g.n("ShaderNodeVectorMath", {0: v, 1: g.n("ShaderNodeTexNoise", {"Vector": v, "Scale": 1.6, "Detail": 6}, out="Color")}, operation="ADD")
        ck = g.rng(g.vor(cv, .55), .004, .02, 1, 0); ck = g.m("MULTIPLY", ck, g.rng(g.noise(v, .7, 2), .46, .56, 0, o.get("cracks", 1)))
        col = g.mix(g.m("MULTIPLY", pits, .55), col, tuple(c * .5 for c in c2)); col = g.mix(ck, col, (34, 32, 29))
        col = g.mix(g.m("MULTIPLY", edge, .45), col, tuple(min(255, c * 1.25) for c in c1))
        height = g.m("SUBTRACT", g.m("MULTIPLY_ADD", fine, .35, g.m("MULTIPLY", med, .5)), g.m("ADD", pits, ck)); hs = .05
        rough = .92
    elif kind in ("brick", "shingle"):
        # courses follow world height, bonded along the longer horizontal axis of the face
        sx, sy, sz = (nt.nodes.new("ShaderNodeSeparateXYZ") for _ in range(3))
        nt.links.new(pos, sx.inputs[0]); nt.links.new(nrm, sy.inputs[0])
        side = g.m("GREATER_THAN", g.m("ABSOLUTE", sy.outputs[0]), .7)
        u = g.m("ADD", g.m("MULTIPLY", sx.outputs[0], g.m("SUBTRACT", 1.0, side)), g.m("MULTIPLY", sx.outputs[1], side))
        uv = g.n("ShaderNodeCombineXYZ", {0: u, 1: sx.outputs[2]})
        uv = g.n("ShaderNodeVectorMath", {0: uv, 1: g.scale(g.n("ShaderNodeTexNoise", {"Vector": v, "Scale": 6.0}, out="Color"), (.05, .05, 0))}, operation="ADD")
        bk = nt.nodes.new("ShaderNodeTexBrick"); nt.links.new(uv, bk.inputs["Vector"])
        w, h, mo = (.86, .3, .022) if kind == "brick" else (1.0, .62, .02)
        for k, val in {"Scale": 1, "Brick Width": w, "Row Height": h, "Mortar Size": mo, "Mortar Smooth": .25, "Bias": -.1, "Color1": rgb(c1), "Color2": rgb(c2), "Mortar": rgb((118, 110, 98) if kind == "brick" else (22, 20, 19))}.items(): bk.inputs[k].default_value = val
        col = g.mix(g.rng(med, .35, .68, 0, .5), bk.outputs[0], tuple(c * .55 for c in c2))
        height = g.m("SUBTRACT", g.m("MULTIPLY", g.m("ADD", med, fine), .3), bk.outputs[1]); hs = .07; rough = .92
    elif kind == "cloth":
        wv = g.n("ShaderNodeTexWave", {"Vector": v, "Scale": 9.0, "Distortion": .6}); w2 = g.n("ShaderNodeTexWave", {"Vector": v, "Scale": 9.0, "Distortion": .6}, bands_direction="Y")
        weave = g.m("MULTIPLY", g.m("ADD", wv, w2), .5)
        col = g.mix(g.rng(med, .32, .66), c2, c1); col = g.mix(g.m("MULTIPLY", weave, .25), col, tuple(c * .6 for c in c2))
        height, hs = g.m("MULTIPLY_ADD", weave, .4, med), .03
    else:
        col = g.mix(g.rng(med, .3, .7), c2, c1); col = g.mix(g.m("MULTIPLY", edge, .4), col, tuple(min(255, c * 1.6 + 12) for c in c1))
        rough = g.rng(g.noise(v, 6, 6), .3, .7, rough - .08, min(1, rough + .15))
    # shared by all: per-piece tint, dirt in corners, mud near the ground, blood, broad stains
    tint = g.rng(pid, 0, 1, .8, 1.16); hsv = nt.nodes.new("ShaderNodeHueSaturation"); nt.links.new(tint, hsv.inputs["Value"]); nt.links.new(col, hsv.inputs["Color"]); col = hsv.outputs[0]
    ao = g.n("ShaderNodeAmbientOcclusion", {"Distance": .9}, out="AO", samples=16)
    cav = g.m("MULTIPLY", g.rng(ao, .35, .95, 1, 0), g.rng(g.noise(pos, 2.6, 6), .3, .65, .45, 1))
    col = g.mix(g.m("MULTIPLY", cav, .8), col, (30, 26, 21))
    z = nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(pos, z.inputs[0])
    mud = g.m("MULTIPLY", g.rng(z.outputs[2], 0, 1.3, 1, 0), g.rng(g.noise(pos, 1.8, 7, .65), .36, .6))
    mud = g.m("MULTIPLY", mud, g.n("ShaderNodeValue")); mud.node.inputs[1].links[0].from_node.name = "MUD"; nt.nodes["MUD"].outputs[0].default_value = .6
    col = g.mix(mud, col, (74, 60, 43))
    col = g.mix(g.rng(big, .5, .78, 0, .32), col, (48, 42, 34))
    if o.get("blood"):
        b = o["blood"]; bl = g.m("MULTIPLY_ADD", g.noise(g.scale(pos, (2.2, 2.2, .7)), 1.0, 7, .66), 1.0, g.m("MULTIPLY", g.noise(pos, 6, 4), .12))
        if "tip" in o: bl = g.m("MULTIPLY_ADD", g.rng(z.outputs[2], *o["tip"]), .26, bl)   # soaked towards the points
        bm_ = g.rng(bl, .70 - .17 * b, .74 - .15 * b)
        col = g.mix(g.m("MULTIPLY", bm_, .9), col, g.mix(g.rng(med, .4, .6), (34, 11, 9), (70, 21, 15)))
        rough = g.n("ShaderNodeMix", {0: g.m("MULTIPLY", bm_, .8), 2: rough, 3: .5})
    metal = g.m("MULTIPLY", metal, g.m("SUBTRACT", 1.0, g.m("MAXIMUM", mud, g.m("MULTIPLY", cav, .5)))) if not isinstance(metal, float) or metal else 0.0
    bs = nt.nodes.new("ShaderNodeBsdfPrincipled"); out = nt.nodes.new("ShaderNodeOutputMaterial"); em = nt.nodes.new("ShaderNodeEmission")
    bump = g.n("ShaderNodeBump", {"Height": height, "Distance": hs * 1.6, "Strength": .9, "Normal": bev})
    nt.links.new(bump, bs.inputs["Normal"]); nt.links.new(col, bs.inputs["Base Color"])
    ch = {"color": col}
    for key, val in (("Metallic", metal), ("Roughness", rough)):
        if not isinstance(val, bpy.types.NodeSocket): val = g.m("ADD", val, 0.0)
        nt.links.new(val, bs.inputs[key]); ch[key.lower()] = val
    nt.links.new(bs.outputs[0], out.inputs[0])
    mt["ready"] = 1; _chan[name] = (ch, bs, em, out); return mt
_chan = {}

# ------------------------------------------------------------------ join, bake, export, render
def _tris(me): return sum(len(p.vertices) - 2 for p in me.polygons)

def finish(name, tris=2000, tex=1024, origin="bottom", mud=.6, floor=True, views=None, samples=48, preview=False):
    """Joins every piece and writes out/<name>/: <name>.glb, 4 PNG maps, stats.json, review renders of the BAKED model."""
    d = os.path.join(OUT, name); os.makedirs(d, exist_ok=True); s = bpy.context.scene
    bpy.ops.object.select_all(action="DESELECT")
    for o in pieces: o.select_set(True)
    ob = pieces[0]; bpy.context.view_layer.objects.active = ob
    if len(pieces) > 1: bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    ob.name = ob.data.name = name; pieces[:] = [ob]
    tr = ob.modifiers.new("t", "TRIANGULATE"); tr.min_vertices = 4; bpy.ops.object.modifier_apply(modifier="t")
    c = [Vector(b) for b in ob.bound_box]; lo = Vector(map(min, zip(*c))); hi = Vector(map(max, zip(*c)))
    at = {"bottom": Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z)), "center": (lo + hi) / 2}.get(origin) or (Vector(origin) if not isinstance(origin, str) else None)
    ob.data.transform(Matrix.Translation(-at)); size = hi - lo
    n = _tris(ob.data); assert n <= 20000, f"{n} tris is over the Roblox limit"
    for k in _mats: _mats[k].node_tree.nodes["MUD"].outputs[0].default_value = mud
    if preview: render(ob, d, name, views, floor, samples, "raw"); print("PREVIEW", name, n, "tris"); return ob
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=.003, area_weight=0)
    bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(margin=.004, margin_method="FRACTION", rotate=True, shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")
    s.render.bake.margin = 8; s.render.bake.use_selected_to_active = False; imgs = {}
    for ch in ("color", "normal", "roughness", "metallic"):
        im = bpy.data.images.new(f"{name}_{ch}", tex, tex, alpha=False); imgs[ch] = im
        im.colorspace_settings.name = "sRGB" if ch == "color" else "Non-Color"
        for k, mt in _mats.items():
            nt = mt.node_tree; sock, bs, em, out = _chan[k]
            t = nt.nodes.get("BAKE") or nt.nodes.new("ShaderNodeTexImage"); t.name = "BAKE"; t.image = im; nt.nodes.active = t
            if ch == "normal": nt.links.new(bs.outputs[0], out.inputs[0])
            else: nt.links.new(sock[ch], em.inputs[0]); nt.links.new(em.outputs[0], out.inputs[0])
        s.cycles.samples = 24 if ch != "normal" else 32; s.cycles.use_denoising = False
        bpy.ops.object.bake(type="NORMAL" if ch == "normal" else "EMIT")
        im.filepath_raw = os.path.join(d, f"{name}_{ch}.png"); im.file_format = "PNG"; im.save()
    # the shipped material: one, textured
    mt = bpy.data.materials.new(name); mt.use_nodes = True; nt = mt.node_tree; bs = nt.nodes["Principled BSDF"]
    def tx(ch): t = nt.nodes.new("ShaderNodeTexImage"); t.image = imgs[ch]; return t.outputs[0]
    nt.links.new(tx("color"), bs.inputs["Base Color"]); nt.links.new(tx("roughness"), bs.inputs["Roughness"]); nt.links.new(tx("metallic"), bs.inputs["Metallic"])
    nm = nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(tx("normal"), nm.inputs["Color"]); nt.links.new(nm.outputs[0], bs.inputs["Normal"])
    ob.data.materials.clear(); ob.data.materials.append(mt)
    for a in ("gco", "pid"): ob.data.attributes.remove(ob.data.attributes[a])
    bpy.ops.export_scene.gltf(filepath=os.path.join(d, name + ".glb"), export_format="GLB", use_selection=True, export_apply=True, export_yup=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(d, name + ".blend"), compress=True)
    render(ob, d, name, views, floor, samples, "baked")
    uv = ob.data.uv_layers[0].data; cov = sum(abs((uv[p.loop_start + 1].uv - uv[p.loop_start].uv).cross(uv[p.loop_start + 2].uv - uv[p.loop_start].uv)) / 2 for p in ob.data.polygons)
    st = {"name": name, "tris": n, "budget": tris, "over_budget": n > tris, "size_studs": [round(x, 2) for x in size], "texture": tex, "texel_px_per_stud": round(tex * math.sqrt(cov / sum(p.area for p in ob.data.polygons)), 1), "uv_used": round(cov, 2)}
    json.dump(st, open(os.path.join(d, "stats.json"), "w"), indent=1); print("DONE", json.dumps(st)); return ob

def render(ob, d, name, views, floor, samples, tag):
    """views: [(suffix, direction, zoom, target or None)]. Overcast evening light close to the game's."""
    s = bpy.context.scene; ctr = sum((Vector(b) for b in ob.bound_box), Vector()) / 8; rad = max((Vector(b) - ctr).length for b in ob.bound_box)
    w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = rgb((150, 160, 168)); w.node_tree.nodes["Background"].inputs[1].default_value = 1.05
    def light(rot, e, c, a): l = bpy.data.lights.new("l", "SUN"); l.energy = e; l.color = c; l.angle = a; o = bpy.data.objects.new("l", l); o.rotation_euler = [math.radians(x) for x in rot]; s.collection.objects.link(o)
    light((50, 0, 40), 5.2, (1, .87, .70), .03)
    if floor:
        bpy.ops.mesh.primitive_plane_add(size=rad * 60, location=(0, 0, min(b[2] for b in ob.bound_box))); f = bpy.context.object; m = bpy.data.materials.new("floor"); m.use_nodes = True; f.data.materials.append(m)
        g = N(m.node_tree); b = m.node_tree.nodes["Principled BSDF"]; p = m.node_tree.nodes.new("ShaderNodeNewGeometry").outputs["Position"]
        m.node_tree.links.new(g.mix(g.rng(g.noise(p, .6, 9, .7), .35, .65), (62, 54, 42), (98, 88, 70)), b.inputs["Base Color"]); b.inputs["Roughness"].default_value = 1
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(cam); s.camera = cam; cam.data.lens = 50; cam.data.clip_end = 5000
    s.render.resolution_x, s.render.resolution_y = 1100, 800; s.cycles.samples = samples; s.cycles.use_denoising = True
    for suf, dr, zoom, tgt in (views or [("front", (.75, -1, .5), 1, None), ("back", (-.8, 1, .55), 1, None), ("close", (.35, -1, .3), .42, None)]):
        t = Vector(tgt) if tgt else ctr; cam.location = t + Vector(dr).normalized() * rad * 3.0 * zoom
        cam.rotation_euler = (t - cam.location).to_track_quat("-Z", "Y").to_euler(); s.render.filepath = os.path.join(d, f"{name}_{tag}_{suf}.png"); bpy.ops.render.render(write_still=True)
