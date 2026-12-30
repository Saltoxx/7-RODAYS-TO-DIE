"""Helpers for held weapons. Everything is authored in CENTIMETRES; U = build units per cm, so the kit's material detail
lands at hand-held scale. done() bakes at build scale, then shrinks the mesh to studs (3.3 studs/m x 1.1) and re-exports.
Melee: haft along +Z, strikes towards -Y. Guns: muzzle -Y, up +Z, so the shooter's right-hand side is -X."""
import sys, os, math, json; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import gritkit as g, bpy, bmesh
from mathutils import Vector as V, Matrix, noise
CM = .0363                      # studs per cm
U = [.3]
r = g.rng
R, P = math.radians, math.pi

g.MATS.update({
    "haft":      ("wood", (118, 97, 72), (70, 54, 40), {}),
    "haft_old":  ("wood", (100, 85, 66), (56, 45, 35), {}),
    "ash":       ("wood", (134, 115, 88), (86, 69, 49), {}),
    "walnut":    ("wood", (84, 59, 41), (50, 36, 26), {}),
    "branch":    ("wood", (108, 88, 66), (60, 46, 34), {}),
    "char":      ("wood", (34, 30, 27), (14, 13, 12), {}),
    "blued":     ("metal", (50, 52, 56), (39, 40, 43), {"rust": -.1, "rough": .4}),
    "park":      ("metal", (66, 66, 64), (52, 53, 52), {"rust": -.1, "rough": .55}),
    "forged":    ("metal", (74, 72, 70), (44, 43, 42), {"rust": 0.3, "rough": .6}),
    "ground":    ("metal", (158, 157, 153), (108, 107, 104), {"rust": -.07, "rough": .36}),
    "nail":      ("metal", (92, 84, 78), (58, 50, 45), {"rust": 0.5, "rough": .6}),
    "brass":     ("metal", (122, 96, 58), (78, 60, 36), {"rust": 0.05, "rough": .48}),
    "poly":      ("plain", (44, 44, 45), (32, 32, 33), {"rough": .62}),
    "poly_tan":  ("plain", (108, 94, 70), (84, 72, 54), {"rough": .66}),
    "leather":   ("plain", (84, 56, 37), (46, 31, 21), {"rough": .68}),
    "hole":      ("plain", (9, 9, 9), (6, 6, 6), {"rough": .95}),
    "duct":      ("plain", (92, 94, 92), (62, 64, 63), {"rough": .45}),
    "friction":  ("plain", (44, 42, 40), (29, 28, 27), {"rough": .88}),
    "cord":      ("cloth", (132, 112, 80), (84, 68, 47), {}),
    "rag":       ("cloth", (124, 110, 88), (76, 64, 50), {}),
    "rag_burnt": ("cloth", (40, 33, 28), (14, 12, 11), {}),
    "knap":      ("plain", (92, 93, 92), (46, 48, 51), {"rough": .6}),
    "shell_red": ("plain", (118, 34, 28), (88, 24, 20), {"rough": .5}),
    "lens":      ("plain", (26, 34, 46), (14, 18, 26), {"rough": .08}),
    "reddot":    ("plain", (190, 24, 16), (170, 20, 14), {"rough": .3}),
})

# how deep the kit's grain is cut: finished wood is smoother than a barn board
RELIEF = {"walnut": .3, "haft": .45, "haft_old": .6, "ash": .5, "bat": .5, "globe": 0, "poly": .5, "leather": .6}
def start(u, seed, bevel=.12):
    """u: build units per cm. bevel: rounding of hard edges in the normal map, cm."""
    g.start(seed); U[0] = u; g._weapon_bevel = bevel
_mat = g.material
def _material(name):
    new = name not in g._mats; m = _mat(name)
    if new:
        metal = g.MATS[name][0] == "metal"
        old, new_ = g.rgb((104, 68, 46)), g.rgb((82, 56, 41))
        for n in m.node_tree.nodes:
            if n.bl_idname == "ShaderNodeMix" and all(abs(a - b) < 1e-4 for a, b in zip(n.inputs[7].default_value, old)): n.inputs[7].default_value = new_     # older, browner rust
            if n.bl_idname == "ShaderNodeTexWave": n.inputs["Scale"].default_value = 4.2                                                                     # weave wide enough for the texture to hold
            if metal and n.bl_idname == "ShaderNodeMapRange" and round(n.inputs["From Min"].default_value, 3) == .015: n.inputs["From Min"].default_value, n.inputs["From Max"].default_value = .015, .1    # bright worn edges
            if metal and n.bl_idname == "ShaderNodeMath" and n.operation == "MULTIPLY" and round(n.inputs[1].default_value, 3) == .55: n.inputs[1].default_value = .95
            if n.bl_idname == "ShaderNodeBevel": n.inputs["Radius"].default_value = g._weapon_bevel * U[0]
            if name in RELIEF and n.bl_idname == "ShaderNodeMath" and n.operation == "MULTIPLY" and round(n.inputs[1].default_value, 2) in (.85, .9): n.inputs[1].default_value *= RELIEF[name]   # drying cracks
            if n.bl_idname == "ShaderNodeBump": n.inputs["Distance"].default_value *= RELIEF.get(name, 1)
        if metal and g.MATS[name][3].get("rust", 1) < .1: _scratch(m)
    return m
def _scratch(m):
    """Looked-after steel: fine bare-metal scratches in patches, on top of the worn edges."""
    nt = m.node_tree; n = g.N(nt); wear = next(x for x in nt.nodes if x.bl_idname == "ShaderNodeMath" and x.operation == "MULTIPLY" and round(x.inputs[1].default_value, 3) == .95)
    to = [l.to_socket for l in wear.outputs[0].links]; v = n.attr("gco"); sc = 0.0
    for ang, w in ((.5, 26), (-.9, 34), (.05, 40)):
        q = n.scale(n.n("ShaderNodeVectorRotate", {"Vector": v, "Axis": (.6, .6, .53), "Angle": ang}), (.5, w, w)); sc = n.m("MAXIMUM", n.rng(n.noise(q, 1.0, 1), .70, .75), sc)
    top = n.m("MAXIMUM", wear.outputs[0], n.m("MULTIPLY", sc, n.rng(n.noise(v, 1.3, 3), .47, .62, 0, .75)))
    for t in to: nt.links.new(top, t)
g.material = _material

# ---------------------------------------------------------------- curves
class Path:
    """Smooth curve through stations (x, y, z, half-width, half-depth, exponent), read by distance along it in cm."""
    def __init__(s, st):
        s.st = [tuple(p) + (2,) * (6 - len(p)) for p in st]; s.d = [0]
        for a, b in zip(s.st, s.st[1:]): s.d.append(s.d[-1] + (V(b[:3]) - V(a[:3])).length)
        s.L = s.d[-1]; n = len(s.st); s.m = []
        for i in range(n):
            row = []
            for k in range(6):
                sl = lambda j: (s.st[j + 1][k] - s.st[j][k]) / (s.d[j + 1] - s.d[j])
                if i == 0: row.append(sl(0))
                elif i == n - 1: row.append(sl(n - 2))
                else:
                    a, b = sl(i - 1), sl(i)
                    row.append((a + b) / 2 if k < 3 else (0 if a * b <= 0 else 2 * a * b / (a + b)))
            s.m.append(row)
    def at(s, d):
        i = 0
        while i < len(s.d) - 2 and d > s.d[i + 1]: i += 1
        h = s.d[i + 1] - s.d[i]; t = (d - s.d[i]) / h; a, b = s.st[i], s.st[i + 1]
        if not 0 <= t <= 1:                                                       # straight on past the ends
            t2 = min(max(t, 0), 1); e = a if t < .5 else b; m = s.m[i if t < .5 else i + 1]
            return [e[k] + (m[k] * (t - t2) * h if k < 3 else 0) for k in range(6)]
        return [(2*t**3 - 3*t*t + 1) * a[k] + (t**3 - 2*t*t + t) * h * s.m[i][k] + (3*t*t - 2*t**3) * b[k] + (t**3 - t*t) * h * s.m[i + 1][k] for k in range(6)]
    def frame(s, d, side=(1, 0, 0)):
        e = .01; t = (V(s.at(d + e)[:3]) - V(s.at(d - e)[:3])).normalized(); x = V(side); x = (x - t * x.dot(t)).normalized()
        return V(s.at(d)[:3]), x, t.cross(x), t
    def surf(s, d, a, out=0, side=(1, 0, 0)):
        """Point on the skin at distance d, angle a; and its outward normal."""
        c, x, y, t = s.frame(d, side); q = s.at(d); n = (x * (math.cos(a) / q[3]) + y * (math.sin(a) / q[4])).normalized()
        w = 2 / (q[5] if q[5] > 0 else 6); ca, sa = math.cos(a), math.sin(a)
        return c + x * q[3] * math.copysign(abs(ca) ** w, ca) + y * q[4] * math.copysign(abs(sa) ** w, sa) + n * out, n

def sec(rx, ry, p, segs, ph=0):
    if p < 0:                                                                     # rectangle with a chamfer of -p cm
        c = min(-p, rx * .9, ry * .9); return [(rx, ry - c), (rx - c, ry), (c - rx, ry), (-rx, ry - c), (-rx, c - ry), (c - rx, -ry), (rx - c, -ry), (rx, c - ry)]
    o = []
    for k in range(segs):
        a = 2 * P * k / segs + ph; ca, sa = math.cos(a), math.sin(a)
        o.append((rx * math.copysign(abs(ca) ** (2 / p), ca), ry * math.copysign(abs(sa) ** (2 / p), sa)))
    return o

def sweep(path, mat, n=0, segs=12, side=(1, 0, 0), dome=(0, 0), bump=None, jitter=0, smooth=48, ph=0, grain=None, at=None):
    """Handle, stock, bar: cross-sections along a Path. n=0 uses the stations as they are. bump(d, angle) -> extra radius."""
    if not isinstance(path, Path): path = Path(path)
    ds = at or ([path.L * i / (n - 1) for i in range(n)] if n else path.d); rows = [(d, 1, 0) for d in ds]
    if dome[0]: rows = [(ds[0], .5, -dome[0]), (ds[0], .84, -dome[0] * .6)] + rows
    if dome[1]: rows += [(ds[-1], .84, dome[1] * .6), (ds[-1], .5, dome[1])]
    S = []
    for d, k, off in rows:
        c, x, y, t = path.frame(d, side); q = path.at(d); ring = []
        for u, v in sec(q[3] * k, q[4] * k, q[5], segs, ph):
            b = 1 + (bump(d, math.atan2(v, u)) / max(q[3], q[4]) if bump else 0)
            ring.append((c + t * off + x * u * b + y * v * b) * U[0])
        S.append(ring)
    ax = [abs(c) for c in path.frame(path.L / 2, side)[3]]
    return g.loft(S, mat, grain=grain or "XYZ"[ax.index(max(ax))], smooth=smooth, jitter=jitter * U[0])

def stock(st, mat, n=0, segs=14, smooth=45, jitter=0, grain="Y"):
    """Gun furniture: vertical sections along Y. st: (y, top z, bottom z, half-width, exponent)."""
    pth = Path([(0, y, (a + b) / 2, w, (a - b) / 2, p) for y, a, b, w, p in st]); ds = [pth.L * i / (n - 1) for i in range(n)] if n else pth.d
    S = []
    for d in ds:
        q = pth.at(d); S.append([V((u, q[1], q[2] + v)) * U[0] for u, v in sec(q[3], q[4], q[5], segs)])
    return g.loft(S, mat, grain=grain, smooth=smooth, jitter=jitter * U[0])

def wrap(path, s0, s1, w, t, mat, segs=12, lap=.35, side=(1, 0, 0), wob=.12):
    """Tape or cloth strip wound round a Path, every turn lapping the last."""
    bm = bmesh.new(); pitch = w * (1 - lap); n = max(2, int((s1 - s0 - w) / pitch * segs)); prev = None; ph = r.random() * 9
    for i in range(n + 1):
        a = 2 * P * i / segs + ph; s = s0 + pitch * i / segs + wob * w * noise.noise((i * .13, ph, 0)); wd = w * (1 + .1 * noise.noise((i * .3, 3, ph)))
        lo, nn = path.surf(s, a, 0, side); hi, n2 = path.surf(s + wd, a, 0, side); q = t * (1 + .5 * noise.noise((i * .7, ph, 5)))
        ring = [bm.verts.new(p * U[0]) for p in (lo - nn * .02, lo + nn * q * 1.9, hi + n2 * q)]
        if prev: [bm.faces.new((prev[k], prev[k + 1], ring[k + 1], ring[k])) for k in (0, 1)]
        else: bm.faces.new(ring)
        prev = ring
    bm.faces.new(prev); ob = g._add(bm, mat, (0, 0, 0), (0, 0, 0), "X", 0, 50)
    # the strip has no underside, so recalc_face_normals may have guessed wrong: test one face against the haft
    f = ob.data.polygons[max(range(len(ob.data.polygons)), key=lambda i: ob.data.polygons[i].area)]; c = f.center / U[0]
    d = min((path.L * i / 200 for i in range(201)), key=lambda d: (V(path.at(d)[:3]) - c).length)
    if f.normal.dot(c - V(path.at(d)[:3])) < 0: ob.data.flip_normals()
    return ob

def coil(path, s0, s1, turns, rad, mat, segs=5, per=11, side=(1, 0, 0), wob=.25):
    """Round cord wound on a Path."""
    if rad < .2: segs = 4
    n = int(turns * per); ph = r.random() * 9
    return rope([path.surf(s0 + (s1 - s0) * i / n + wob * rad * noise.noise((i * .37, ph, 1)), 2 * P * i / per + ph, rad * .72, side)[0] for i in range(n + 1)], rad, mat, segs)

def rope(pts, rad, mat, segs=6, closed=False): return g.tube([V(p) * U[0] for p in pts], rad * U[0], mat, segs, closed)

def lasso(obs, c, d1, d2, rad, mat, n=22, segs=5, far=40, sag=0):
    """Cord pulled tight round whatever is there: the convex outline of `obs` in the plane through c spanned by d1, d2."""
    from mathutils.bvhtree import BVHTree
    from mathutils.geometry import convex_hull_2d
    c, d1, d2 = V(c), V(d1).normalized(), V(d2).normalized(); hits = []
    for o in obs:
        M = o.matrix_world; t = BVHTree.FromPolygons([M @ v.co / U[0] for v in o.data.vertices], [tuple(p.vertices) for p in o.data.polygons])
        for i in range(120):
            a = 2 * P * i / 120; u = d1 * math.cos(a) + d2 * math.sin(a)
            for off in (-rad * .5, rad * .5):
                h = t.ray_cast(c + u * far + d1.cross(d2) * off, -u, far)[0]
                if h: hits.append(((h - c).dot(d1), (h - c).dot(d2)))
    q = [V(hits[i]) for i in convex_hull_2d(hits)]; per = [(q[(i + 1) % len(q)] - q[i]).length for i in range(len(q))]; tot = sum(per); o = []
    for k in range(n):
        s = tot * k / n; i = 0
        while s > per[i] and i < len(q) - 1: s -= per[i]; i += 1
        o.append(q[i].lerp(q[(i + 1) % len(q)], s / max(per[i], 1e-6)))
    e = [(b - a).orthogonal().normalized() for a, b in zip([o[-1]] + o[:-1], o[1:] + [o[0]])]; m = sum(o, V((0, 0))) / n
    o = [a + (x if x.dot(a - m) > 0 else -x) * rad * .85 for a, x in zip(o, e)]
    return rope([c + d1 * a.x + d2 * a.y for a in o], rad, mat, segs, True)

# ---------------------------------------------------------------- hard shapes
def rnd(pts):
    """Outline with rounded corners: (a, b) or (a, b, radius[, steps])."""
    o = []
    for i, p in enumerate(pts):
        if len(p) == 2: o.append(p); continue
        c = V(p[:2]); a = V(pts[i - 1][:2]) - c; b = V(pts[(i + 1) % len(pts)][:2]) - c; an = a.angle(b); n = p[3] if len(p) > 3 else 3
        d = min(p[2] / math.tan(an / 2), a.length * .49, b.length * .49); A = c + a.normalized() * d; B = c + b.normalized() * d
        for k in range(n + 1): t = k / n; o.append(tuple(A * (1 - t) ** 2 + c * 2 * t * (1 - t) + B * t * t))
    return o

def plate(out, w, mat, x=0, bev=.1, smooth=32, taper=None):
    """Side outline [(y, z[, radius])] with thickness w along X."""
    return g.prism((x * U[0], 0, 0), [(a * U[0], b * U[0]) for a, b in rnd(out)], w * U[0], mat, (0, 0, 90), bev * U[0], "X", smooth, taper)
def bar(out, y0, y1, mat, bev=.1, smooth=32):
    """Front outline [(x, z[, radius])] run along Y."""
    return g.prism((0, (y0 + y1) / 2 * U[0], 0), [(a * U[0], b * U[0]) for a, b in rnd(out)], abs(y1 - y0) * U[0], mat, (0, 0, 0), bev * U[0], "Y", smooth)
def slab(out, z0, z1, mat, bev=.1, smooth=32):
    """Plan outline [(x, y[, radius])] from z0 to z1."""
    return g.prism((0, 0, (z0 + z1) / 2 * U[0]), [(a * U[0], b * U[0]) for a, b in rnd(out)], abs(z1 - z0) * U[0], mat, (-90, 0, 0), bev * U[0], "X", smooth)
def box(loc, size, mat, rot=(0, 0, 0), bev=.08, **k): return g.box([c * U[0] for c in loc], [c * U[0] for c in size], mat, rot, bevel=bev * U[0], **k)
AX = {"Z": (0, 0, 0), "F": (90, 0, 0), "B": (-90, 0, 0), "X": (0, 90, 0), "D": (180, 0, 0)}
def lat(loc, prof, mat, axis="Z", segs=14, smooth=40, **k):
    """Turned part. prof [(radius, distance along the axis)]. Axis: Z up, D down, F forward (-Y), B back, X, or a rotation."""
    return g.lathe([c * U[0] for c in loc], [(a * U[0], b * U[0]) for a, b in prof], mat, segs, AX[axis] if isinstance(axis, str) else axis, smooth=smooth, **k)
def rod(loc, rad, h, mat, axis="X", segs=12, bev=.06): return lat(loc, [(rad - bev, -h / 2), (rad, -h / 2 + bev), (rad, h / 2 - bev), (rad - bev, h / 2)], mat, axis, segs)
def screw(loc, rad, mat="blued", axis="X", flip=False):
    """Slotted screw head standing a little proud."""
    s = -1 if flip else 1; o = lat(loc, [(rad, -.25), (rad, .06), (rad * .8, .12)], mat, "X" if not flip else (0, -90, 0), 10) if axis == "X" else lat(loc, [(rad, -.25), (rad, .06), (rad * .8, .12)], mat, axis, 10)
    return o

def cut(ob, *cutters, smooth=32):
    # the boolean mixes the cutter's texture space into the vertices of the cut, which smears the grain: put ours back after
    me = ob.data; ga = me.attributes["gco"].data; pid = me.attributes["pid"].data[0].value; best = None; step = max(1, len(me.vertices) // 40)
    for pm in ((0, 1, 2), (1, 0, 2), (2, 1, 0)):
        d = [V(ga[i].vector) - V([me.vertices[i].co[k] for k in pm]) for i in range(0, len(me.vertices), step)]; m = sum(d, V()) / len(d); e = sum((x - m).length for x in d)
        if best is None or e < best[0]: best = (e, pm, m)
    for c in cutters: g.cut(ob, c)
    me = ob.data; ga, pa = me.attributes["gco"].data, me.attributes["pid"].data
    for i, v in enumerate(me.vertices): ga[i].vector = V([v.co[k] for k in best[1]]) + best[2]; pa[i].value = pid
    ob.data.set_sharp_from_angle(angle=R(smooth)); return ob

def recolor(ob, mat, test):
    """Faces whose centre (cm) and normal pass test() get another material."""
    m = g.material(mat); ob.data.materials.append(m); i = len(ob.data.materials) - 1; M = ob.matrix_world
    for f in ob.data.polygons:
        if test(M @ f.center / U[0], (M.to_3x3() @ f.normal).normalized()): f.material_index = i
    return ob

def shape(ob, fn):
    """Move every vertex: fn(position in cm) -> position in cm."""
    M = ob.matrix_world.copy(); I = M.inverted()
    for v in ob.data.vertices: v.co = I @ (V(fn(M @ v.co / U[0])) * U[0])
    ob.data.update(); return ob

# ---------------------------------------------------------------- review renders + export
def _fit(cam, pts, dr, tgt, zoom, asp):
    cam.rotation_euler = (-dr).to_track_quat("-Z", "Y").to_euler(); m = cam.rotation_euler.to_matrix().transposed()
    q = [m @ (p - tgt) for p in pts]
    if max(p.y for p in q) - min(p.y for p in q) > 2.4 * (max(p.x for p in q) - min(p.x for p in q)):   # long upright tool: lie it down
        cam.rotation_euler = (cam.rotation_euler.to_matrix() @ Matrix.Rotation(R(90), 3, "Z")).to_euler(); m = cam.rotation_euler.to_matrix().transposed(); q = [m @ (p - tgt) for p in pts]
    f = cam.data.lens / 18                                                        # distance at which every corner is inside the frame
    dist = max(max(abs(p.x) * f, abs(p.y) * f * asp) + p.z for p in q) * 1.06
    cam.location = tgt + dr * dist * zoom

def render(ob, d, name, views, floor, samples, tag):
    s = bpy.context.scene; W = bpy.data.worlds.new("w"); s.world = W; W.use_nodes = True; nt = W.node_tree; n = g.N(nt)
    lp = nt.nodes.new("ShaderNodeLightPath"); tc = nt.nodes.new("ShaderNodeTexCoord"); sp = nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(tc.outputs["Generated"], sp.inputs[0])
    sky = n.mix(n.rng(sp.outputs[2], -.25, .5), (70, 62, 54), (176, 186, 194)); nt.links.new(n.mix(lp.outputs["Is Camera Ray"], sky, (50, 50, 49)), nt.nodes["Background"].inputs[0]); nt.nodes["Background"].inputs[1].default_value = 1.5
    def sun(rot, e, c, a):
        l = bpy.data.lights.new("l", "SUN"); l.energy = e; l.color = c; l.angle = a; o = bpy.data.objects.new("l", l); o.rotation_euler = [R(x) for x in rot]; s.collection.objects.link(o)
    sun((48, 0, -50), 6.5, (1, .89, .74), .06); sun((62, 0, 150), 3, (.75, .86, 1), .1)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(cam); s.camera = cam; cam.data.clip_end = 5000; cam.data.clip_start = .02
    s.render.resolution_x, s.render.resolution_y = 1100, 800; s.cycles.samples = samples; s.cycles.use_denoising = True
    pts = [v.co.copy() for v in ob.data.vertices]; ctr = (V(map(min, zip(*pts))) + V(map(max, zip(*pts)))) / 2
    only = [a[7:].split(",") for a in sys.argv if a.startswith("--view=")]
    for v in views:
        if only and v[0] not in only[0]: continue
        if v[0] in ("fp", "fp2", "ads"):
            cam.data.lens = v[3] if len(v) > 3 else 26; cam.location = V(v[1]) * U[0]; cam.rotation_euler = (V(v[2]) * U[0] - cam.location).to_track_quat("-Z", "Y").to_euler()
        else:
            cam.data.lens = 60; dr = V(v[1]).normalized(); zoom = v[2] if len(v) > 2 else 1
            if len(v) > 3: t = V(v[3]) * U[0]; q = [p for p in pts if (p - t).length < zoom * U[0]] or pts; _fit(cam, q, dr, t, 1, 1.375)     # zoom = radius in cm round the target
            else: _fit(cam, pts, dr, ctr, zoom, 1.375)
        s.render.filepath = os.path.join(d, f"{name}_{tag}_{v[0]}.png"); bpy.ops.render.render(write_still=True)
g.render = render
MELEE = [("front", (-1, 0, .06)), ("three", (-.75, -.8, .35))]
GUN = [("front", (-1, 0, .04)), ("three", (-.8, -.62, .42)), ("left", (.8, .5, .35)), ("fp", (13, 34, 21), (3.5, -40, 3), 24)]
MFP = ("fp", (26, 66, 34), (12, -20, 30), 22)

def _flatten_shading():
    """Join and weight the normals by face area, so flat faces beside chamfers shade flat."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in g.pieces: o.select_set(True)
    ob = g.pieces[0]; bpy.context.view_layer.objects.active = ob; bpy.ops.object.join(); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); g.pieces[:] = [ob]
    m = ob.modifiers.new("t", "TRIANGULATE"); bpy.ops.object.modifier_apply(modifier="t")
    m = ob.modifiers.new("w", "WEIGHTED_NORMAL"); m.mode = "FACE_AREA"; m.weight = 90; m.keep_sharp = True; bpy.ops.object.modifier_apply(modifier="w")

def done(name, views, tris=4000, tex=1024, origin=(0, 0, 0)):
    _flatten_shading()
    ob = g.finish(name, tris=tris, tex=tex, origin=tuple(c * U[0] for c in origin), mud=0, floor=False, views=views, preview="--preview" in sys.argv)
    if "--preview" in sys.argv: return
    k = CM / U[0]; ob.data.transform(Matrix.Scale(k, 4)); ob.data.update(); d = os.path.join(g.OUT, name)
    for o in list(bpy.data.objects):
        if o != ob: bpy.data.objects.remove(o)
    ob.select_set(True); bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=os.path.join(d, name + ".glb"), export_format="GLB", use_selection=True, export_apply=True, export_yup=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(d, name + ".blend"), compress=True)
    f = os.path.join(d, "stats.json"); st = json.load(open(f)); st["size_studs"] = [round(c, 2) for c in ob.dimensions]; st["texel_px_per_stud"] = round(st["texel_px_per_stud"] / k, 1)
    json.dump(st, open(f, "w"), indent=1); print("STUDS", json.dumps(st))

class Moving:
    """What is built inside `with` belongs to a part that moves in the game. only() leaves that part or, with no name, the weapon without its parts."""
    def __init__(s): s.obs = []
    def __enter__(s): s.was = list(g.pieces)
    def __exit__(s, *e): s.obs += [o for o in g.pieces if o not in s.was]
def only(which, **parts):
    gone = [o for o in g.pieces if (o not in parts[which].obs if which else any(o in p.obs for p in parts.values()))]
    for o in gone: g.pieces.remove(o); bpy.data.objects.remove(o)
SMALL = [("front", (-1, 0, .05)), ("three", (-.8, -.7, .5)), ("back", (.7, .8, .4))]

def main(table):
    """Script arguments after --: model names (none = all), --preview, --view=side,close."""
    names = [a for a in sys.argv[sys.argv.index("--") + 1:] if a[0] != "-"] if "--" in sys.argv else []
    for n in names or table: table[n]()
