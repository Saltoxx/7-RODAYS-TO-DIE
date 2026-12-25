"""Interior additions on top of gritkit: cloth-simulated soft pieces, dented sheet metal, painted masks, printed labels, scaled finish."""
import sys, os, math, json; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import gritkit as g, bpy, bmesh
from mathutils import Vector, Matrix, Euler, noise
R = g.rng
PREVIEW = "--preview" in sys.argv
HOOKS = {}
PLAINBUMP = {"card": .6, "card2": .6, "paper": .3, "sludge": .4}
g.MATS.update({
    "enamel": ("paint", (186, 182, 166), (158, 152, 134), {"rust": .4, "rough": .4}),
    "porcelain": ("plain", (178, 173, 160), (150, 143, 126), {"rough": .28}),
    "liner": ("plain", (172, 168, 152), (142, 136, 116), {"rough": .5}),
    "chrome": ("metal", (150, 150, 148), (108, 108, 106), {"rust": .3, "rough": .3}),
    "metal_army": ("paint", (70, 74, 50), (52, 56, 38), {"rust": .32}),
    "metal_locker": ("paint", (92, 106, 108), (70, 82, 84), {"rust": .4}),
    "metal_beige": ("paint", (142, 134, 112), (116, 108, 88), {"rust": .32}),
    "metal_red": ("paint", (108, 38, 30), (78, 28, 24), {"rust": .38}),
    "metal_shop": ("paint", (158, 154, 142), (128, 124, 112), {"rust": .38}),
    "safe": ("paint", (62, 68, 66), (44, 49, 48), {"rust": .46}),
    "galv": ("metal", (128, 130, 130), (96, 99, 100), {"rust": .42, "rough": .5}),
    "tin": ("metal", (150, 148, 142), (112, 110, 105), {"rust": .3, "rough": .36}),
    "wood_green": ("paint", (76, 82, 56), (56, 62, 42), {"rust": .1}),
    "cupboard": ("paint", (150, 154, 134), (124, 128, 108), {"rust": .1}),
    "cup_in": ("wood", (132, 116, 90), (98, 82, 60), {}),
    "varnish": ("wood", (98, 77, 55), (74, 57, 41), {}),
    "varnish_dk": ("wood", (72, 57, 42), (52, 41, 31), {}),
    "laminate": ("plain", (112, 104, 88), (88, 80, 66), {"rough": .5}),
    "card": ("plain", (150, 118, 80), (122, 94, 62), {"rough": .92}),
    "card2": ("plain", (136, 110, 80), (108, 84, 58), {"rough": .92}),
    "paper": ("plain", (176, 168, 146), (146, 134, 108), {"rough": .95}),
    "foam": ("cloth", (178, 158, 112), (138, 114, 72), {}),
    "sofa": ("cloth", (108, 92, 66), (80, 66, 46), {}),
    "chairfab": ("cloth", (74, 84, 72), (52, 60, 52), {}),
    "ticking": ("cloth", (164, 156, 138), (138, 128, 108), {}),
    "canvas": ("cloth", (82, 82, 58), (58, 58, 40), {}),
    "canvas_tan": ("cloth", (122, 104, 74), (92, 76, 52), {}),
    "webbing": ("cloth", (58, 54, 42), (40, 37, 29), {}),
    "blanket": ("cloth", (92, 74, 66), (64, 50, 46), {}),
    "denim": ("cloth", (68, 80, 96), (46, 56, 70), {}),
    "gauze": ("cloth", (188, 180, 162), (160, 150, 128), {}),
    "shade": ("cloth", (164, 146, 108), (134, 114, 78), {}),
    "bake": ("plain", (40, 36, 33), (26, 24, 22), {"rough": .5}),
    "copper": ("metal", (150, 88, 58), (104, 58, 38), {"rust": 0}),
    "stone": ("stone", (124, 120, 111), (84, 81, 75), {"cracks": .2}),
})

# ---------------------------------------------------------------- material hooks
_mat = g.material
def material(name):
    new = name not in g._mats; mt = _mat(name)
    if new:
        kind = g.MATS[name][0]
        for x in mt.node_tree.nodes:
            if kind == "plain" and x.type == "BUMP": x.inputs["Strength"].default_value = PLAINBUMP.get(name, .12)       # smooth ceramics, plastics and card, not stucco
            if x.type == "TEX_WAVE": x.inputs["Scale"].default_value = 54
            if kind == "cloth" and x.type == "MATH" and x.operation == "MULTIPLY" and x.inputs[0].links and x.inputs[0].links[0].from_node.type == "MATH" and x.inputs[0].links[0].from_node.operation == "ADD" and x.inputs[0].links[0].from_node.inputs[0].links and x.inputs[0].links[0].from_node.inputs[0].links[0].from_node.type == "TEX_WAVE": x.inputs[1].default_value = .09   # softer weave
    if new and name in HOOKS:
        n = g.N(mt.node_tree); ch, bs, em, out = g._chan[name]
        HOOKS[name](n, ch, mt.node_tree)
        for key, inp in (("color", "Base Color"), ("roughness", "Roughness"), ("metallic", "Metallic")):
            if not isinstance(ch[key], bpy.types.NodeSocket): ch[key] = n.m("ADD", ch[key], 0.0)
            mt.node_tree.links.new(ch[key], bs.inputs[inp])
    return mt
g.material = material

def bump_add(n, nt, h, amt):
    """h: 0..1 socket added to the height that feeds the bump node"""
    b = next(x for x in nt.nodes if x.type == "BUMP"); i = b.inputs["Height"]; old = i.links[0].from_socket
    nt.links.new(n.m("MULTIPLY_ADD", h, amt, old), i)

def fabric(pattern=None):
    def f(n, ch, nt):
        v = n.attr("gco"); pos = n.attr("lco"); c = ch["color"]
        if pattern: c = pattern(n, pos, c)
        # creases: thin ridged noise, two scales
        zone = n.rng(n.noise(v, .8, 3), .42, .62)
        for sc, am in ((.8, .8), (1.9, .35)):
            r = n.m("ABSOLUTE", n.m("SUBTRACT", n.noise(n.scale(v, (1, 1.8, 1.4)), sc, 1.5, .4, .6), .5))
            bump_add(n, nt, n.m("MULTIPLY", n.rng(r, 0, .11, 0, 1), zone), am)
        st = n.noise(v, .75, 7, .62); ring = n.m("MULTIPLY", n.rng(st, .53, .56), n.rng(st, .56, .60, 1, .45))
        c = n.mix(n.m("MULTIPLY", ring, .55), c, (62, 45, 28))                              # water / old blood stains with darker rim
        t = n.m("MULTIPLY_ADD", n.noise(v, 4.5, 6, .65), .7, n.attr("tear", "Fac"))          # torn through to the foam
        hole = n.rng(t, .86, .88); rim = n.rng(t, .78, .86)
        c = n.mix(n.m("MULTIPLY", rim, .7), c, (40, 32, 24))
        c = n.mix(hole, c, n.mix(n.rng(n.noise(v, 9, 5), .35, .65), (112, 88, 50), (190, 168, 118)))
        bump_add(n, nt, hole, -2.0); ch["color"] = c
    return f
def creased(n, ch, nt):
    v = n.attr("gco")
    for sc, am in ((2.2, 2.5), (5, 1.2)): r = n.m("ABSOLUTE", n.m("SUBTRACT", n.noise(v, sc, 2, .5, 1.2), .5)); bump_add(n, nt, n.rng(r, 0, .09, 0, 1), am)
PLAINBUMP["binbag"] = .8
def stripes(axis, freq, col, w=.55, mixf=.75, second=None):
    def p(n, pos, c):
        s = n.nt.nodes.new("ShaderNodeSeparateXYZ"); n.nt.links.new(pos, s.inputs[0])
        def band(a, fr, ww): return n.rng(n.m("SINE", n.m("MULTIPLY", s.outputs[a], fr)), ww, ww + .06)
        c = n.mix(n.m("MULTIPLY", band(axis, freq, w), mixf), c, col)
        if second: c = n.mix(n.m("MULTIPLY", band(second[0], second[1], second[3]), mixf), c, second[2])
        return c
    return p
HOOKS.update({"sofa": fabric(stripes(0, 9, (66, 44, 32), .8, .7, (0, 27, (134, 112, 74), .86))), "chairfab": fabric(),
    "ticking": fabric(stripes(0, 16, (74, 86, 104), .72, .6)), "foam": fabric(), "canvas": fabric(), "canvas_tan": fabric(), "blanket": fabric(stripes(1, 5, (112, 98, 78), .9, .6)),
    "denim": fabric(), "gauze": fabric(), "shade": fabric(), "cloth": fabric(), "cloth_red": fabric(), "tarp": fabric()})

def grime(chip=None, amt=1.0):
    """Runs of dirt, hand grease and splashes on painted things; chip = colour of what shows under flaked paint (wood)"""
    def f(n, ch, nt):
        v = n.attr("gco"); pos = nt.nodes["Geometry"].outputs["Position"]; c = ch["color"]
        run = n.noise(n.scale(pos, (5, 5, .5)), 1.0, 6, .65); film = n.noise(pos, .8, 7, .68)
        c = n.mix(n.rng(film, .44, .66, 0, .62 * amt), c, (84, 72, 52)); c = n.mix(n.m("MULTIPLY", n.rng(run, .54, .68, 0, .7 * amt), n.rng(film, .36, .56)), c, (60, 42, 28))
        spl = n.rng(n.noise(v, 6, 5, .65), .68, .70, 0, .6 * amt); c = n.mix(spl, c, (52, 38, 26)); ch["roughness"] = n.m("MAXIMUM", ch["roughness"], n.rng(film, .44, .6, 0, .75))
        if chip:
            geo = nt.nodes["Geometry"]; bev = next(x for x in nt.nodes if x.type == "BEVEL").outputs[0]
            e = n.rng(n.m("SUBTRACT", 1.0, n.n("ShaderNodeVectorMath", {0: bev, 1: geo.outputs["Normal"]}, out="Value", operation="DOT_PRODUCT")), .01, .14)
            k = n.m("MULTIPLY_ADD", e, .17, n.noise(n.scale(v, (.8, 2.6, 2.6)), 1.5, 8, .7)); m = n.rng(k, .615, .63); rim = n.rng(k, .59, .615)
            c = n.mix(n.m("MULTIPLY", rim, .35), c, (58, 48, 36)); w = n.noise(n.scale(v, (1.2, 26, 26)), 1.0, 4)
            c = n.mix(m, c, n.mix(n.rng(w, .35, .65), tuple(x * .55 for x in chip), chip)); bump_add(n, nt, m, -.8); ch["roughness"] = n.m("MAXIMUM", ch["roughness"], n.m("MULTIPLY", m, .9)); ch["metallic"] = 0.0
        ch["color"] = c
    return f
for k in ("enamel", "liner", "metal_beige", "metal_shop", "metal_locker", "metal_red", "metal_army"): HOOKS[k] = grime(amt=1.35 if k in ("enamel", "liner") else 1.0)
HOOKS["laminate"] = grime(amt=.7); HOOKS["safe"] = grime(amt=1.1); HOOKS["cupboard"] = HOOKS["wood_green"] = grime((124, 102, 72), 1.2)

def varnish(n, ch, nt):
    """Old brown varnish: quiet grain, rubbed through to grey wood in patches, scratched, ringed"""
    v = n.attr("gco"); c1, c2 = g.MATS["varnish"][1:3]; pos = nt.nodes["Geometry"].outputs["Position"]
    c = n.mix(.4, ch["color"], tuple((a + b) * .42 for a, b in zip(c1, c2)))
    w = n.m("MULTIPLY_ADD", n.noise(n.scale(v, (.6, 1.5, 1.5)), 1.3, 8, .7), .75, n.m("MULTIPLY", n.noise(pos, .7, 4), .25)); worn = n.rng(w, .525, .60)
    c = n.mix(n.m("MULTIPLY", worn, .6), c, n.mix(n.rng(n.noise(n.scale(v, (1.1, 24, 24)), 1.0, 4), .35, .65), (94, 82, 66), (130, 116, 95)))
    for sc, r in (((1, .5, 9), .9), ((9, .7, 1), 1.3)):
        l = n.m("ABSOLUTE", n.m("SUBTRACT", n.noise(n.scale(v, sc), r, 1, .3, .2), .5)); k = n.m("MULTIPLY", n.rng(l, .0015, .005, 1, 0), n.rng(n.noise(v, 1.1, 3), .52, .6)); c = n.mix(n.m("MULTIPLY", k, .5), c, (142, 126, 102))
    ch["color"] = c; ch["roughness"] = n.m("ADD", n.m("MULTIPLY", worn, .3), .55)
HOOKS["varnish"] = HOOKS["varnish_dk"] = varnish

def label(bands, spot=None, torn=.5, zmin=-1e3, zmax=1e3, paperh=.6, ns=None):
    """Printed paper label round a can/box: bands [(z0, z1, colour)...] in piece-local z; torn: how much has gone."""
    def f(n, ch, nt):
        s = n.nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(n.attr("lco"), s.inputs[0]); z = s.outputs[2]; v = n.attr("gco")
        c = bands[0][2]
        for a, b, col in bands[1:]:
            zz = n.m("MULTIPLY_ADD", n.noise(v, 14, 2), .02, z)
            c = n.mix(n.m("MULTIPLY", n.rng(zz, a, a + .012), n.rng(zz, b, b + .012, 1, 0)), c, col)
        if spot:                                                                   # plain printed oval on the front (local -Y) where the picture would be
            (sx, sz, a, b, col) = spot; q = n.m("ADD", n.m("POWER", n.m("DIVIDE", n.m("SUBTRACT", s.outputs[0], sx), a), 2.0), n.m("POWER", n.m("DIVIDE", n.m("SUBTRACT", z, sz), b), 2.0))
            c = n.mix(n.m("MULTIPLY", n.rng(q, .97, 1.03, 1, 0), n.m("LESS_THAN", s.outputs[1], 0.0)), c, (188, 176, 142))
            c = n.mix(n.m("MULTIPLY", n.rng(n.m("MULTIPLY_ADD", n.noise(v, 9 * .3 / a, 3), .7, q), .85, .95, 1, 0), n.m("LESS_THAN", s.outputs[1], 0.0)), c, n.mix(n.rng(n.noise(v, 9 * .3 / a, 3), .4, .6), tuple(x * .55 for x in col), col))
        d = n.noise(v, ns or (1.9 if zmax > 1e2 else 2.6), 6, .62); fade = n.rng(n.noise(v, 9, 6, .7), .3, .7, .62, 1.0)
        c = n.mix(1.0, c, n.n("ShaderNodeCombineColor", {0: fade, 1: n.m("MULTIPLY", fade, .97), 2: n.m("MULTIPLY", fade, .88)}), "MULTIPLY")
        c = n.mix(n.rng(n.noise(v, 1.7, 6), .52, .7, 0, .65), c, (72, 54, 34))
        t0 = .30 + .3 * torn; m = n.rng(d, t0, t0 + .012, 0, 1); edge = n.rng(d, t0 + .012, t0 + .05, 1, 0)
        c = n.mix(n.m("MULTIPLY", edge, .7), c, (188, 178, 152))
        m = n.m("MULTIPLY", m, n.m("MULTIPLY", n.rng(z, zmin, zmin + .01), n.rng(z, zmax - .01, zmax, 1, 0)))
        ch["color"] = n.mix(m, ch["color"], c); inv = n.m("SUBTRACT", 1.0, m)
        if isinstance(ch["metallic"], bpy.types.NodeSocket): ch["metallic"] = n.m("MULTIPLY", ch["metallic"], inv)
        ch["roughness"] = n.n("ShaderNodeMix", {0: m, 2: ch["roughness"], 3: .82}); bump_add(n, nt, m, paperh)
    return f
def labelled(name, bands, base="tin", **k):
    g.MATS[name] = g.MATS[base]; HOOKS[name] = label(bands, **k); return name

# ---------------------------------------------------------------- pieces
_add0 = g._add
def _add(bm, *a, **k):
    ob = _add0(bm, *a, **k); me = ob.data; at = me.attributes.new("lco", "FLOAT_VECTOR", "POINT")
    for i, v in enumerate(me.vertices): at.data[i].vector = v.co
    return ob
g._add = _add
_tube0 = g.tube
def tube(points, *a, **k):
    """gritkit.tube with the grain running along the bar's main direction instead of always world X"""
    ob = _tube0(points, *a, **k); vs = ob.data.vertices; ax = max(range(3), key=lambda i: max(v.co[i] for v in vs) - min(v.co[i] for v in vs))
    if ax:
        at = ob.data.attributes["gco"].data; pm = {1: (1, 0, 2), 2: (2, 1, 0)}[ax]
        for d in at: c = d.vector.copy(); d.vector = (c[pm[0]], c[pm[1]], c[pm[2]])
    return ob
g.tube = tube
def paint(ob, spots, attr="tear"):
    """spots: [(world point, radius)] -> per-vertex mask, 1 at the centre"""
    a = ob.data.attributes.get(attr) or ob.data.attributes.new(attr, "FLOAT", "POINT"); bpy.context.view_layer.update(); M = ob.matrix_world; I = M.inverted()
    spots = [(M @ ob.closest_point_on_mesh(I @ Vector(c))[1], r) for c, r in spots]
    for i, v in enumerate(ob.data.vertices):
        p = ob.matrix_world @ v.co; a.data[i].value = max([0] + [1 - (p - Vector(c)).length / r for c, r in spots])
    return ob

def panel(loc, size, mat, rot=(0, 0, 0), n=(6, 8), dents=(), warp=.03, bevel=.02, grain="X", fn=None):
    """Sheet metal: size (w, thickness, h), wide face on -Y. dents [(x, z, radius, depth)] push towards +Y."""
    w, t, h = size; bm = bmesh.new(); nx, nz = n; V = {}; s = Vector([R.random() * 50 for _ in range(3)])
    for sd in (0, 1):
        for i in range(nx + 1):
            for j in range(nz + 1):
                x, z = (i / nx - .5) * w, (j / nz - .5) * h; y = noise.noise(Vector((x * .6, 0, z * .6)) + s) * warp
                for dx, dz, r, dep in dents:
                    q = math.hypot(x - dx, z - dz) / r
                    if q < 1 and (t < .1 or not sd): y += dep * (1 - q * q) ** 1.5 * (1 + .5 * noise.noise(Vector((x, 3, z)) * (2.2 / r) + s))
                if fn: y += fn(x, z)
                V[sd, i, j] = bm.verts.new((x, y + (t / 2 if sd else -t / 2), z))
    for sd in (0, 1):
        for i in range(nx):
            for j in range(nz): bm.faces.new([V[sd, a, b] for a, b in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))])
    ring = [(i, 0) for i in range(nx)] + [(nx, j) for j in range(nz)] + [(i, nz) for i in range(nx, 0, -1)] + [(0, j) for j in range(nz, 0, -1)]
    for a, b in zip(ring, ring[1:] + ring[:1]): bm.faces.new((V[(0,) + a], V[(0,) + b], V[(1,) + b], V[(1,) + a]))
    return g._add(bm, mat, loc, rot, grain, bevel, 55)

def frame(loc, size, w, mat, rot=(0, 0, 0), depth=None, bevel=.02):
    """Rectangular ring in XZ (size W, H; member width w, depth along Y)"""
    W, H = size; d = depth or w; o = [(-W/2, -H/2), (W/2, -H/2), (W/2, H/2), (-W/2, H/2)]; q = [(x - math.copysign(w, x), z - math.copysign(w, z)) for x, z in o]
    v = [(x, y, z) for y in (-d / 2, d / 2) for x, z in o + q]; f = []
    for i in range(4):
        j = (i + 1) % 4; f += [(i, j, 4 + j, 4 + i), (8 + i, 8 + j, 12 + j, 12 + i), (i, j, 8 + j, 8 + i), (4 + i, 4 + j, 12 + j, 12 + i)]
    return g.mesh(v, f, mat, loc, rot, bevel)

def handle(a, b, out, r, mat, segs=6):
    a, b, o = Vector(a), Vector(b), Vector(out); u = (b - a).normalized() * o.length * .5
    return g.tube([a, a + o * .7, a + o + u, b + o - u, b + o * .7, b], r, mat, segs)

def _bm_sheet(nx, ny, sx, sy):
    bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=nx, y_segments=ny, size=.5); bmesh.ops.scale(bm, verts=bm.verts, vec=(sx, sy, 1)); return bm

def sim(bm, colliders=(), frames=50, pressure=0, shrink=0.0, bend=.5, mass=.3, stiff=15, floor=True, pins=None, tris=600, thick=0, mat="cloth", smooth=70, self_col=False, gravity=1.0, grain="X", gap=.03, shake=0.0):
    """Runs Blender cloth on world-space bm, bakes the last frame, decimates to `tris` and adds it as a piece."""
    s = bpy.context.scene; me = bpy.data.meshes.new("sim"); q = Vector([R.random() * 60 for _ in range(3)])
    for v in bm.verts: v.co += noise.noise_vector(v.co * 1.7 + q) * shake
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new("sim", me); s.collection.objects.link(ob); tmp = []
    def coll(o):
        m = o.modifiers.new("Collision", "COLLISION"); o.collision.thickness_outer = gap; o.collision.cloth_friction = 25; return m
    if floor:
        bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, -.5)); f = bpy.context.object; f.scale = (60, 60, 1); coll(f); tmp.append(f)
    cm = [(c, coll(c)) for c in colliders]
    m = ob.modifiers.new("c", "CLOTH"); c = m.settings
    c.quality = 8; c.mass = mass; c.tension_stiffness = c.compression_stiffness = stiff; c.shear_stiffness = stiff * .4; c.bending_stiffness = bend; c.air_damping = 2
    c.tension_damping = c.compression_damping = 8; c.shrink_min = c.shrink_max = shrink; c.effector_weights.gravity = gravity
    if pressure: c.use_pressure = True; c.uniform_pressure_force = pressure
    m.collision_settings.distance_min = gap; m.collision_settings.use_self_collision = self_col; m.collision_settings.self_distance_min = .03
    if pins:
        vg = ob.vertex_groups.new(name="pin")
        for v in me.vertices:
            w = pins(v.co)
            if w: vg.add([v.index], w, "REPLACE")
        c.vertex_group_mass = "pin"
    m.point_cache.frame_start = 1; m.point_cache.frame_end = frames
    for fr in range(1, frames + 1): s.frame_set(fr)
    dg = bpy.context.evaluated_depsgraph_get(); r = bpy.data.meshes.new_from_object(ob.evaluated_get(dg), depsgraph=dg)
    for o, mm in cm: o.modifiers.remove(mm)
    for o in tmp + [ob]: bpy.data.objects.remove(o)
    s.frame_set(1); return bake_down(r, tris, thick, mat, smooth, grain)

def bake_down(r, tris, thick, mat, smooth=70, grain="X"):
    o = bpy.data.objects.new("r", r); bpy.context.scene.collection.objects.link(o); n = g._tris(r)
    want = tris / (2.1 if thick else 1)
    if n > want: d = o.modifiers.new("d", "DECIMATE"); d.ratio = want / n
    if thick: d = o.modifiers.new("s", "SOLIDIFY"); d.thickness = thick; d.offset = 0
    dg = bpy.context.evaluated_depsgraph_get(); m2 = bpy.data.meshes.new_from_object(o.evaluated_get(dg), depsgraph=dg)
    bm = bmesh.new(); bm.from_mesh(m2); bpy.data.objects.remove(o)
    return g._add(bm, mat, (0, 0, 0), (0, 0, 0), grain, 0, smooth)

def pillow_bm(loc, size, rot=(0, 0, 0), seg=.16, rnd=.25, taper=None):
    """World-space rounded box, evenly subdivided: start shape for sim()"""
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=2); c = [max(2, round(s / seg)) for s in size]
    for ax in range(3):
        es = [e for e in bm.edges if abs((e.verts[0].co - e.verts[1].co)[ax]) > 1.9]; bmesh.ops.subdivide_edges(bm, edges=es, cuts=c[ax] - 1, use_grid_fill=True)
    M = Matrix.LocRotScale(Vector(loc), Euler([math.radians(a) for a in rot]), None)
    for v in bm.verts:
        x, y, z = v.co; sp = Vector((x * math.sqrt(max(0, 1 - y*y/2 - z*z/2 + y*y*z*z/3)), y * math.sqrt(max(0, 1 - x*x/2 - z*z/2 + x*x*z*z/3)), z * math.sqrt(max(0, 1 - x*x/2 - y*y/2 + x*x*y*y/3))))
        p = v.co.lerp(sp, rnd)
        if taper: p = Vector(taper(*p))
        v.co = M @ Vector((p.x * size[0] / 2, p.y * size[1] / 2, p.z * size[2] / 2))
    return bm

def cushion(loc, size, mat, rot=(0, 0, 0), tris=350, pressure=2.5, shrink=-.10, frames=24, colliders=(), floor=False, gravity=.3, seg=.2, rnd=.25, taper=None, bend=.3, **k):
    if not colliders and not floor: gravity = 0        # nothing to land on: only inflate, never fall
    return sim(pillow_bm(loc, size, rot, seg, rnd, taper), colliders, frames, pressure, shrink, bend, tris=tris, mat=mat, floor=floor, gravity=gravity, shake=.03, **k)

def tuft(loc, r, mat="foam", n=2, flat=.6, on=None):
    """Foam pushing out of a tear in `on`"""
    if on: bpy.context.view_layer.update(); M = on.matrix_world; loc = M @ on.closest_point_on_mesh(M.inverted() @ Vector(loc))[1]
    for _ in range(n):
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=2, radius=r * R.uniform(.7, 1.1)); s = Vector([R.random() * 50 for _ in range(3)])
        for v in bm.verts: v.co *= 1 + .75 * noise.noise(v.co * (1.7 / r) + s); v.co.z *= flat
        g._add(bm, mat, Vector(loc) + Vector((R.uniform(-1, 1), R.uniform(-1, 1), R.uniform(-.3, .3))) * r * .8, (R.uniform(-30, 30), R.uniform(-30, 30), R.uniform(0, 360)), "X", 0, 60)

def rock(loc, r, mat="stone", rot=None, sub=2, flat=.7, rough=.5):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r); s = Vector([R.random() * 50 for _ in range(3)])
    for v in bm.verts:
        d = v.co.normalized(); v.co *= 1 + rough * noise.noise(d * 1.1 + s) + .12 * noise.noise(d * 3 + s); v.co.z *= flat
    # planar chips make it broken stone, not a potato
    for _ in range(7):
        d = Vector((R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 1))).normalized(); k = r * R.uniform(.55, .8)
        for v in bm.verts:
            e = v.co.dot(d)
            if e > k * (1 if abs(d.z) < .7 else flat): v.co -= d * (e - k * (1 if abs(d.z) < .7 else flat)) * .92
    return g._add(bm, mat, loc, rot or (R.uniform(-15, 15), R.uniform(-15, 15), R.uniform(0, 360)), "X", 0, 28)

def can(loc, r, h, mat, rot=(0, 0, 0), segs=12, crush=0, simple=False):
    p = [(r * .93, 0), (r, .02 * h), (r, .06 * h), (r * .97, .08 * h), (r * .97, .92 * h), (r, .94 * h), (r, .98 * h), (r * .93, h)] if not simple else [(r, 0), (r, h)]
    if not simple: p = p + [(r * .91, h * .975)]
    ob = g.lathe(loc, p, mat, segs, rot, smooth=50 if not simple else 35)
    if crush:
        for v in ob.data.vertices:
            t = v.co.z / h; v.co.x -= crush * r * math.exp(-((t - .5) / .22) ** 2) * (1 if v.co.x > 0 else 0) * abs(v.co.x) / r
    return ob

def carton(loc, size, mat, rot=(0, 0, 0)): return g.box(loc, size, mat, rot, "X", bevel=.012)

# ---------------------------------------------------------------- finish
def fin(name, tris=2000, tex=1024, origin=(0, 0, 0), scale=1.0, views=None, mud=.35, attach=None, **k):
    """gritkit.finish with explicit origin; scale<1 shrinks the baked result (small items are built big so material detail fits)."""
    views = [(a, b, z * (1.28 if z > .75 and t is None else 1), t) for a, b, z, t in (views or [("front", (.6, -1, .5), .8, None), ("back", (-.8, 1, .55), .8, None), ("close", (.35, -1, .4), .5, None)])]
    k["samples"] = 14 if PREVIEW else 20
    ob = g.finish(name, tris, tex, origin, mud, views=views, preview=PREVIEW, **k); d = os.path.join(g.OUT, name)
    if PREVIEW: return ob
    if scale != 1:
        ob.data.transform(Matrix.Scale(scale, 4)); bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); bpy.context.view_layer.objects.active = ob
        bpy.ops.export_scene.gltf(filepath=os.path.join(d, name + ".glb"), export_format="GLB", use_selection=True, export_apply=True, export_yup=True)
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(d, name + ".blend"), compress=True)
    p = os.path.join(d, "stats.json"); st = json.load(open(p)); c = [Vector(b) for b in ob.bound_box] if scale == 1 else [v.co for v in ob.data.vertices]
    lo = [min(v[i] for v in c) for i in range(3)]; hi = [max(v[i] for v in c) for i in range(3)]
    st["size_studs"] = [round(b - a, 3) for a, b in zip(lo, hi)]; st["texel_px_per_stud"] = round(st["texel_px_per_stud"] / scale, 1)
    st["bbox_centre_from_origin"] = [round((a + b) / 2, 3) for a, b in zip(lo, hi)]
    if attach: st["attach"] = attach      # where this moving part's origin sits in its parent, and how it opens
    json.dump(st, open(p, "w"), indent=1); return ob

def run(models):
    """-- [names...] [--preview]; no names = all"""
    a = [x for x in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) if not x.startswith("--")]
    bad = set(a) - set(models)
    assert not bad, f"unknown models {bad}"
    for i, (n, fn) in enumerate(models.items()):
        if a and n not in a: continue
        g.start(sum(map(ord, n))); fn()

B = g.box
def run_main(ns): run({k: v for k, v in list(ns.items()) if k[0].isupper() and callable(v) and getattr(v, "__module__", "") == "__main__"})

def strap(pts, w, mat, normal=None, t=.03, on=None, lift=.02, closed=False):
    """Flat ribbon through points; `on`: object whose surface it hugs"""
    pts = [Vector(p) for p in pts]; nrm = [Vector(normal or (0, 0, 1))] * len(pts)
    if on:
        bpy.context.view_layer.update(); M = on.matrix_world; I = M.inverted(); nrm = []
        for i, p in enumerate(pts):
            ok, c, nn, _ = on.closest_point_on_mesh(I @ p); nn = (M.to_3x3() @ nn).normalized(); pts[i] = M @ c + nn * lift; nrm.append(nn)
        nrm = [(nrm[max(0, i - 1)] + n * 2 + nrm[min(len(nrm) - 1, i + 1)]).normalized() for i, n in enumerate(nrm)]
    sec = []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); n = (nrm[i] - d * nrm[i].dot(d)).normalized(); s = d.cross(n) * w / 2; h = n * t / 2
        sec.append([p - s - h, p + s - h, p + s + h, p - s + h])
    return g.loft(sec, mat, smooth=50)

def move(obs, M):
    """Re-place finished pieces as a group"""
    bpy.context.view_layer.update()
    for o in obs: o.matrix_world = M @ o.matrix_world
    bpy.context.view_layer.update()
def TR(loc=(0, 0, 0), rot=(0, 0, 0)): return Matrix.LocRotScale(Vector(loc), Euler([math.radians(a) for a in rot]), None)
def low(obs):
    bpy.context.view_layer.update(); return min((o.matrix_world @ v.co).z for o in obs for v in o.data.vertices)
def group(fn, *a, **k):
    n = len(g.pieces); fn(*a, **k); return g.pieces[n:]

def book(loc, size, mat, rot=(0, 0, 0)):
    """size: (spine thickness, depth, height), spine on -Y"""
    t, d, h = size; M = TR(loc, rot)
    ob = [B((0, .02, 0), (t * .8, d - .05, h - .05), "paper", bevel=0), B((-t / 2, 0, 0), (.025, d, h), mat, bevel=0), B((t / 2, 0, 0), (.025, d, h), mat, bevel=0), B((0, -d / 2, 0), (t + .02, .03, h), mat, bevel=0)]
    move(ob, M); return ob
BOOKS = ["bk_red", "bk_green", "bk_blue", "bk_tan", "bk_black", "bk_brown"]
for k, c in zip(BOOKS, [(96, 38, 32), (52, 66, 48), (50, 62, 80), (142, 118, 82), (42, 40, 38), (86, 58, 38)]): g.MATS[k] = ("cloth", c, tuple(x * .68 for x in c), {})

# generic goods: plain colour bands, no text, no brands
g.MATS["brass"] = ("metal", (138, 112, 66), (84, 64, 38), {"rust": .42, "rough": .45})
_z = dict(zmin=.03, zmax=.39)
GOODS = [labelled("can_red", [(0, 0, (118, 40, 32)), (.05, .08, (178, 164, 128))], torn=.12, spot=(0, .23, .1, .11, (150, 86, 44)), **_z),
         labelled("can_yel", [(0, 0, (156, 128, 66)), (.05, .13, (70, 84, 48))], torn=.22, spot=(0, .26, .09, .09, (172, 134, 46)), **_z),
         labelled("can_grn", [(0, 0, (66, 84, 54)), (.3, .34, (172, 160, 124))], torn=.3, spot=(0, .18, .1, .09, (92, 110, 52)), **_z),
         labelled("can_blu", [(0, 0, (58, 76, 94)), (.18, .27, (172, 166, 146))], torn=.1, **_z),
         labelled("can_brn", [(0, 0, (150, 136, 104)), (.05, .1, (92, 58, 36))], torn=.2, spot=(0, .24, .1, .09, (96, 50, 30)), **_z)]
CARTONS = [labelled("box_red", [(0, 0, (126, 52, 40)), (-1, -.2, (168, 150, 108))], "card", torn=.02, spot=(0, .05, .15, .14, (160, 120, 60))),
           labelled("box_yel", [(0, 0, (164, 134, 72)), (.16, .25, (112, 50, 36))], "card", torn=.05, spot=(0, -.08, .16, .13, (120, 74, 40))),
           labelled("box_blu", [(0, 0, (78, 94, 106)), (-.3, -.12, (168, 160, 138))], "card", torn=.03, spot=(0, .08, .14, .12, (146, 100, 58)))]

def goods_row(x0, x1, y, z, kind=None, fall=.12, rz=0, depth=1):
    """A looted run of stock standing on a shelf: gaps, knocked-over items, uneven spacing"""
    x = x0
    while x < x1 - .3:
        k = kind or R.choice(["can", "can", "box", "gap"])
        if k == "gap": x += R.uniform(.3, .8); continue
        for _ in range(R.randint(2, 4)):
            if x > x1 - .3: break
            yy = y + R.uniform(-.12, .12)
            if k == "can":
                r = .15; m = GOODS[int(x * 1.3 + z * 7) % 5]
                if R.random() < fall: can((x + .1, yy, z + r), r, .42, m, (90, 0, R.uniform(0, 180)), 9, simple=True)
                else: can((x + .15, yy, z), r, .42, m, (0, 0, R.uniform(0, 360)), 9, simple=True)
                x += .33
            else:
                h = R.choice([.62, .75]); w = .42; m = CARTONS[int(x * 1.7 + z * 5) % 3]
                carton((x + .24, yy, z + h / 2), (w, .2, h), m, (0, 0, R.uniform(-14, 14))); x += .5
