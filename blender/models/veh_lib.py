"""Car-building helpers on top of gritkit: spline loft bodies, booleans, painted seam/rust masks, wheels, glass.
Space: nose at -Y, X lateral, Z up. Bodies are built straight, then crumple() + pose() wreck them."""
import sys, os, math; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import bpy, bmesh, numpy as np, gritkit as g
from mathutils import Vector, Matrix, Euler, noise

def curve(pts, sm=.25):
    """smoothed polyline y -> value"""
    xs = np.linspace(-10, 10, 2001); v = np.interp(xs, [p[0] for p in pts], [p[1] for p in pts])
    if sm:
        k = np.exp(-.5 * (np.arange(-150, 151) * .01 / sm) ** 2); k /= k.sum(); v = np.convolve(np.pad(v, 150, "edge"), k, "valid")
    return lambda y: float(np.interp(y, xs, v))
def ss(a, b, x): t = min(1, max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t)

class Body:
    """Lower body: half width hw(y), shoulder height zt(y), sill zb(y), crown across the top."""
    def __init__(s, y0, y1, hw, zt, zb, crown, bulge=None, crease=2.34, rf=.5, rr=.4, mid=1.9):
        s.y0, s.y1, s._hw, s._zt, s.zb, s.crown, s.bulge, s.crease, s.rf, s.rr, s.mid = y0, y1, hw, zt, zb, crown, bulge or (lambda y: 0), crease, rf, rr, mid
    def rnd(s, y, k):
        o = 0
        for d, R in ((y - s.y0, s.rf * k), (s.y1 - y, s.rr * k)):
            if d < R: d = max(d, 0); o += R - math.sqrt(max(0, R * R - (R - d) ** 2))
        return o
    def hw(s, y): return s._hw(y) - s.rnd(y, 1)
    def zt(s, y): return s._zt(y) - s.rnd(y, .4)
    def knots(s, y):
        b, t, m, c = s.zb(y), s.zt(y), s.mid, s.crease
        k = [(b, .34), (b + .05, .15), (b + .2, .05), (b + .55, .015), (m, 0), (c, 0), (c + .045, .05), (t - .27, .085), (t - .13, .125), (t - .045, .19), (t, .31)]
        z = [k[0][0]]
        for q in k[1:]: z.append(max(q[0], z[-1] + .004))
        return z, [q[1] for q in k]
    def S(s, y, z): zz, i = s.knots(y); return s.hw(y) - float(np.interp(z, zz, i))
    def T(s, x, y):
        w = s.hw(y) - .31; f = min(1, abs(x) / w); top = s.knots(y)[0][-1]
        return top + s.crown(y) * (1 - f * f) + s.bulge(y) * ss(.74, .62, f)
    def section(s, y):
        zz, ii = s.knots(y); w = s.hw(y); h = [(0, zz[0]), (w * .55, zz[0])] + [(w - i, z) for z, i in zip(zz, ii)]
        h += [(x, s.T(x, y)) for x in ((w - .31) * f for f in (.9, .74, .62, .4, .2, 0))]
        return [(x, y, z) for x, z in h] + [(-x, y, z) for x, z in h[-2:0:-1]]
    def stations(s, a, b, step=.45, extra=()):
        ys = {round(v, 3) for v in extra if a < v < b} | {a, b}; n = max(1, round((b - a) / step))
        ys |= {a + (b - a) * i / n for i in range(n + 1)}
        for d in (.03, .1, .22, .42):
            if a == s.y0: ys.add(a + d)
            if b == s.y1: ys.add(b - d)
        out = []
        for y in sorted(ys):
            if not out or y - out[-1] > .025: out.append(y)
        return out
    def loft(s, a=None, b=None, step=.45, extra=()):
        return loftbm([s.section(y) for y in s.stations(s.y0 if a is None else a, s.y1 if b is None else b, step, extra)])

def loftbm(secs):
    bm = bmesh.new(); r = [[bm.verts.new(p) for p in q] for q in secs]; n = len(r[0])
    for a, b in zip(r, r[1:]):
        for k in range(n): bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
    bm.faces.new(r[0]); bm.faces.new(r[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); return bm

class Cabin:
    """Greenhouse: windscreen/rear lines yf(z), yr(z), half width w(z); roof crowned above z1."""
    def __init__(s, z0, z1, yf, yr, w, bow=.22, rbow=.14, peak=.2):
        s.z0, s.z1, s.yf, s.yr, s.w, s.bow, s.rbow, s.peak = z0, z1, curve(yf, 0), curve(yr, 0), curve(w, 0), bow, rbow, peak
    def Y(s, x, z, rear=False):
        f = (x / s.w(z)) ** 2; return s.yr(z) - s.rbow * f if rear else s.yf(z) + s.bow * f
    def X(s, y, z):
        m, h = (s.yf(z) + s.yr(z)) / 2, (s.yr(z) - s.yf(z)) / 2; return s.w(z) - .09 * ((y - m) / h) ** 2
    def ring(s, z, zz, k=1.0, t=0.0):
        w = s.w(z); a, b = s.yf(z), s.yr(z); m = (a + b) / 2; p = []
        fx = [-.96, -.86, -.55, -.2, .2, .55, .86, .96]
        p += [(x * w, s.Y(x * w, z)) for x in fx]
        c, d = s.Y(w, z), s.Y(w, z, True); side = [c + (d - c) * u for u in (.03, .1, .24, .38, .52, .66, .8, .9, .97)]
        p += [(s.X(y, z) - .02, y) for y in side]; p += [(-x * w, s.Y(x * w, z, True)) for x in [-q for q in fx[::-1]][::1]] if 0 else [(x * w, s.Y(x * w, z, True)) for x in fx[::-1]]
        p += [(-(s.X(y, z) - .02), y) for y in side[::-1]]
        def sh(x, y): kx = k - t / w; ky = k - t / ((b - a) / 2); return (x * kx, m + (y - m) * ky, zz)
        return [sh(x, y) for x, y in p]
    def solid(s, t=0.0, z0=None):
        z0 = s.z0 if z0 is None else z0; zs = [z0] + [s.z0 + (s.z1 - s.z0) * f for f in (.12, .37, .62, .85, 1)]
        r = [s.ring(z, z - (.0 if not t else 0), 1, t) for z in zs]; top = s.z1 - t * .7
        r[-1] = s.ring(s.z1, top, 1, t)
        for k, h in ((.985, .3), (.95, .52), (.86, .72), (.66, .88), (.4, .97), (.15, 1)): r.append(s.ring(s.z1, top + s.peak * h, k, t))
        return loftbm(r)

# ---- booleans on bmeshes; cut faces take material slot m
_D = []
def boo(a, b, op="DIFFERENCE", m=1, keep=False):
    global _D
    try: _D[0].name
    except Exception: _D = [bpy.data.materials.new(f"slot{i}") for i in range(4)]
    for f in b.faces: f.material_index = m if op == "DIFFERENCE" else f.material_index
    if op != "DIFFERENCE":
        for f in b.faces: f.material_index = m
    obs = []
    for bm in (a, b):
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); me = bpy.data.meshes.new("t"); bm.to_mesh(me)
        if not (keep and bm is a): bm.free()
        for d in _D: me.materials.append(d)
        o = bpy.data.objects.new("t", me); bpy.context.scene.collection.objects.link(o); obs.append(o)
    md = obs[0].modifiers.new("b", "BOOLEAN"); md.object = obs[1]; md.solver = "EXACT"; md.operation = op
    me = bpy.data.meshes.new_from_object(obs[0].evaluated_get(bpy.context.evaluated_depsgraph_get()))
    out = bmesh.new(); out.from_mesh(me)
    for o in obs: bpy.data.objects.remove(o)
    bmesh.ops.remove_doubles(out, verts=out.verts, dist=.004); bmesh.ops.dissolve_degenerate(out, edges=out.edges, dist=.002)
    return out

def ext(outline, a, b, axis="X"):
    """extrude outline from a to b along axis: X outline is (y,z); Y outline is (x,z); Z outline is (x,y)"""
    P = {"X": lambda p, d: (d, p[0], p[1]), "Y": lambda p, d: (p[0], d, p[1]), "Z": lambda p, d: (p[0], p[1], d)}[axis]
    return loftbm([[P(p, a) for p in outline], [P(p, b) for p in outline]])
def rect(a, b, c, d, r=0, n=3):
    if not r: return [(a, c), (b, c), (b, d), (a, d)]
    return rpoly([(a, c), (b, c), (b, d), (a, d)], r, n)
def rpoly(pts, r, n=3):
    """polygon with rounded corners"""
    out = []; m = len(pts)
    for i in range(m):
        p, a, b = (Vector(pts[(i + k) % m]) for k in (0, -1, 1)); u, v = (a - p), (b - p); q = min(r, u.length * .45, v.length * .45)
        s, e = p + u.normalized() * q, p + v.normalized() * q
        for k in range(n + 1): t = k / n; out.append(tuple(s * (1 - t) ** 2 + p * 2 * t * (1 - t) + e * t * t))
    return out

def emit(bm, *mats, smooth=38, grain="Y"):
    """bmesh with slots -> gritkit piece; remembers unbent coordinates in attribute 'rest' for the painted masks."""
    ng = [f for f in bm.faces if len(f.verts) > 4]
    if ng: bmesh.ops.triangulate(bm, faces=ng, quad_method="BEAUTY", ngon_method="BEAUTY")
    o = g._add(bm, mats[0], (0, 0, 0), (0, 0, 0), grain, 0, smooth)
    for m in mats[1:]: o.data.materials.append(g.material(m))
    return rest(o)
def rest(o):
    a = o.data.attributes.new("rest", "FLOAT_VECTOR", "POINT")
    for d, v in zip(a.data, o.data.vertices): d.vector = v.co
    return o

# ---- painted masks: R groove, G rust, B black trim
class Mask:
    def __init__(s, name, u0, u1, v0, v1, px=120):
        s.name, s.b, s.w, s.h = name, (u0, u1, v0, v1), int((u1 - u0) * px), int((v1 - v0) * px)
        s.u, s.v = np.meshgrid(np.linspace(u0, u1, s.w), np.linspace(v0, v1, s.h)); s.d = np.zeros((s.h, s.w, 3), np.float32)
    def line(s, pts, w=.032, ch=0, val=1, closed=False, soft=.02):
        pts = list(pts) + ([pts[0]] if closed else []); d = np.full(s.u.shape, 9., np.float32)
        for (a, b), (c, e) in zip(pts, pts[1:]):
            dx, dy = c - a, e - b; L = dx * dx + dy * dy + 1e-9; t = np.clip(((s.u - a) * dx + (s.v - b) * dy) / L, 0, 1)
            d = np.minimum(d, np.hypot(s.u - a - t * dx, s.v - b - t * dy))
        s.d[..., ch] = np.maximum(s.d[..., ch], val * np.clip((w - d) / soft + .5, 0, 1))
    def blob(s, y, z, ry, rz=None, val=1, ch=1):
        q = np.hypot((s.u - y) / ry, (s.v - z) / (rz or ry)); s.d[..., ch] = np.maximum(s.d[..., ch], val * np.clip(1.25 - q, 0, 1))
    def node(s, G, vec_u, vec_v):
        im = bpy.data.images.get(s.name) or bpy.data.images.new(s.name, s.w, s.h, float_buffer=True); im.colorspace_settings.name = "Non-Color"
        im.pixels.foreach_set(np.dstack([s.d, np.ones((s.h, s.w), np.float32)]).astype(np.float32).ravel()); im.update()
        a, b, c, d = s.b; uv = G.n("ShaderNodeCombineXYZ", {0: G.rng(vec_u, a, b), 1: G.rng(vec_v, c, d)})
        t = G.nt.nodes.new("ShaderNodeTexImage"); t.image = im; t.extension = "EXTEND"; G.nt.links.new(uv, t.inputs[0])
        sp = G.nt.nodes.new("ShaderNodeSeparateColor"); G.nt.links.new(t.outputs[0], sp.inputs[0]); return sp.outputs[0], sp.outputs[1], sp.outputs[2]

def extend(name, spec, fn):
    """new gritkit material whose graph is post-processed by fn(G, col, rough, metal, height) -> same four"""
    g.MATS[name] = spec; mt = g.material(name); nt = mt.node_tree; G = g.N(nt); ch, bs, em, out = g._chan[name]
    bump = bs.inputs["Normal"].links[0].from_node; h = bump.inputs["Height"].links[0].from_socket
    c, r, m, h = fn(G, ch["color"], ch["roughness"], ch["metallic"], h); ch["color"], ch["roughness"], ch["metallic"] = c, r, m
    for k, v in (("Base Color", c), ("Roughness", r), ("Metallic", m)): nt.links.new(v, bs.inputs[k])
    nt.links.new(h, bump.inputs["Height"])
def sep(G, v): s = G.nt.nodes.new("ShaderNodeSeparateXYZ"); G.nt.links.new(v, s.inputs[0]); return s.outputs
def rustcol(G, dark=(44, 31, 26), light=(92, 60, 42)):
    v = G.attr("gco"); c = G.mix(G.rng(G.noise(v, 4, 8, .72), .35, .65), dark, light); return G.mix(G.rng(G.noise(v, 14, 5), .5, .72), c, (62, 42, 33))

def body_paint(name, colour, side, top, burnt=False, rust=.42, fade=(150, 150, 142)):
    def fn(G, c, r, m, h):
        geo = G.nt.nodes.new("ShaderNodeNewGeometry"); n = sep(G, geo.outputs["Normal"]); p = sep(G, G.attr("rest")); v = G.attr("gco"); pos = geo.outputs["Position"]
        S = side.node(G, p[1], p[2]); T = top.node(G, p[0], p[1])
        up = G.rng(n[2], .55, .7); end = G.rng(G.m("ABSOLUTE", n[1]), .72, .8, 1, 0)
        ch = [G.m("MULTIPLY", G.m("ADD", G.m("MULTIPLY", a, G.m("SUBTRACT", 1.0, up)), G.m("MULTIPLY", b, up)), end) for a, b in zip(S, T)]
        nz = G.noise(v, 1.7, 9, .68); fine = G.noise(v, 9, 6, .7); rc = rustcol(G)
        if burnt:   # bare scorched steel: orange bloom, white ash, black soot
            mic = G.noise(v, 5, 9, .75); rm = G.m("MULTIPLY_ADD", nz, .55, G.m("MULTIPLY", mic, .45))
            c = G.mix(G.rng(rm, .4, .6), (54, 41, 35), (92, 66, 51)); c = G.mix(G.rng(mic, .52, .66), c, (106, 72, 50)); c = G.mix(G.rng(G.noise(v, 12, 6, .7), .55, .68), c, (46, 36, 32))
            ash = G.m("MULTIPLY_ADD", G.noise(pos, 1.3, 9, .74), .6, G.m("MULTIPLY", mic, .4)); c = G.mix(G.m("MULTIPLY", G.rng(ash, .505, .56), .8), c, G.mix(G.rng(fine, .4, .6), (98, 92, 86), (134, 127, 118)))  # ash and burnt-off primer
            soot = G.rng(G.m("ADD", G.m("MULTIPLY_ADD", G.noise(pos, .8, 9, .7), .7, G.m("MULTIPLY", mic, .3)), G.m("MULTIPLY", ch[1], .3)), .56, .68)
            c = G.mix(G.m("MULTIPLY", soot, .85), c, (30, 27, 25)); r = G.rng(fine, .2, .8, .85, .97); m = G.m("ADD", 0.0, .05); h = G.m("MULTIPLY_ADD", fine, .7, G.m("MULTIPLY", mic, 1.4))
        else:
            c = G.mix(G.m("MULTIPLY", up, G.rng(G.noise(pos, .9, 8, .66), .36, .62, .12, .72)), c, fade)            # sun-killed clear coat on top panels
            r = G.n("ShaderNodeMix", {0: up, 2: r, 3: .8})
            rm = G.rng(G.m("ADD", G.m("MULTIPLY_ADD", nz, .75, G.m("MULTIPLY", fine, .25)), G.m("MULTIPLY", ch[1], .2)), .595, .63)
            c = G.mix(G.m("MULTIPLY", G.rng(G.m("ADD", nz, G.m("MULTIPLY", ch[1], .22)), .52, .62), .45), c, (106, 80, 62))  # stain halo round the rust
            c = G.mix(rm, c, rc); r = G.m("MAXIMUM", r, G.m("MULTIPLY", rm, .92)); m = G.m("MULTIPLY", m, G.m("SUBTRACT", 1.0, rm)); h = G.m("MULTIPLY_ADD", rm, G.m("MULTIPLY", fine, 1.2), h)
        c = G.mix(G.m("MULTIPLY", ch[2], .93), c, (30, 29, 28)); r = G.n("ShaderNodeMix", {0: ch[2], 2: r, 3: .75})
        c = G.mix(G.m("MULTIPLY", ch[0], .94), c, (12, 11, 10)); h = G.m("MULTIPLY_ADD", ch[0], -1.8, h)
        return c, r, m, h
    extend(name, ("paint", colour, tuple(q * .72 for q in colour), {"rust": rust}), fn)

def std_mats():
    """shared vehicle materials. Call after g.start()."""
    def crazed(G, c, r, m, h):
        v = G.attr("gco"); k = G.m("MULTIPLY", G.rng(G.vor(v, 14), .03, .1, 1, 0), G.rng(G.noise(v, 1.3, 4), .3, .6, .35, 1))
        c = G.mix(G.rng(G.noise(v, 1.1, 6), .35, .65), (66, 74, 72), (104, 112, 108)); c = G.mix(G.rng(G.noise(v, 2.2, 7, .7), .48, .7), c, (84, 74, 58))
        return G.mix(G.m("MULTIPLY", k, .42), c, (158, 168, 162)), G.m("ADD", G.m("MULTIPLY", k, .4), .3), m, k
    extend("glass_crazed", ("plain", (90, 100, 98), (60, 68, 68), {"rough": .25}), crazed)
    def web(G, c, r, m, h):
        v = G.attr("gco"); q = G.n("ShaderNodeVectorMath", {0: G.attr("rest"), 1: G.scale(G.n("ShaderNodeTexNoise", {"Vector": v, "Scale": 1.8, "Detail": 3}, out="Color"), (.5, .5, 0))}, operation="ADD"); p = sep(G, q)
        px, py = G.m("SUBTRACT", p[0], .25), G.m("SUBTRACT", p[1], .25)
        rad = G.m("SQRT", G.m("ADD", G.m("MULTIPLY", px, px), G.m("MULTIPLY", py, py))); an = G.m("MULTIPLY", G.m("ARCTAN2", py, px), 17 / (2 * math.pi))
        tri = lambda a: G.m("ABSOLUTE", G.m("SUBTRACT", G.m("FRACT", G.m("ADD", a, 50.5)), .5))
        spokes = G.rng(G.m("DIVIDE", G.m("MULTIPLY", tri(an), rad), 2.7), .004, .016, 1, 0); rings = G.m("MULTIPLY", G.rng(tri(G.m("MULTIPLY", G.m("POWER", rad, .6), 5.5)), .008, .035, 1, 0), G.rng(G.noise(v, 1.6, 3), .42, .56))
        fine = G.m("MULTIPLY", G.rng(G.vor(v, 10), .02, .06, 1, 0), G.rng(rad, .7, 1.5, 1, 0)); k = G.m("MAXIMUM", G.m("MAXIMUM", spokes, rings), fine)
        c = G.mix(G.rng(G.noise(v, 1.1, 6), .35, .65), (46, 54, 55), (78, 86, 84)); c = G.mix(G.rng(G.noise(v, 1.6, 8, .7), .46, .68), c, (92, 80, 62))
        return G.mix(G.m("MULTIPLY", k, .75), c, (164, 172, 166)), G.m("ADD", G.m("MULTIPLY", k, .4), .24), m, k
    extend("glass_web", ("plain", (90, 100, 98), (60, 68, 68), {"rough": .25}), web)
    def tyre(G, c, r, m, h):
        p = sep(G, G.attr("rest")); rad = G.n("ShaderNodeVectorMath", {0: G.n("ShaderNodeCombineXYZ", {1: p[1], 2: p[2]})}, out="Value", operation="LENGTH")
        an = G.m("MULTIPLY", G.m("ARCTAN2", p[2], p[1]), 44 / (2 * math.pi)); an = G.m("ADD", an, G.m("MULTIPLY", G.m("ABSOLUTE", p[0]), 3.2))
        gr = G.rng(G.m("ABSOLUTE", G.m("SUBTRACT", G.m("FRACT", G.m("ADD", an, 100.0)), .5)), .30, .36); tr = G.m("MULTIPLY", gr, G.rng(rad, 1.0, 1.02))
        side = G.m("MULTIPLY", G.rng(G.m("ABSOLUTE", G.m("SUBTRACT", G.m("FRACT", G.m("MULTIPLY", rad, 9.0)), .5)), .38, .44), G.rng(rad, 1.0, 1.02, .5, 0))
        c = G.mix(G.rng(G.noise(G.attr("gco"), 1.6, 8, .7), .42, .66, 0, .6), c, (92, 80, 64))
        return G.mix(G.m("MULTIPLY", tr, .8), c, (12, 12, 12)), r, m, G.m("SUBTRACT", h, G.m("MULTIPLY", G.m("ADD", tr, side), 4.0))
    extend("tyre", ("plain", (52, 50, 48), (34, 33, 32), {"rough": .92}), tyre)
    M = g.MATS
    M["liner"] = ("metal", (40, 38, 36), (26, 25, 24), {"rust": .62, "rough": .8}); M["black_trim"] = ("plain", (38, 37, 36), (25, 24, 24), {"rough": .7})
    M["chrome"] = ("metal", (150, 150, 148), (104, 104, 102), {"rust": .46, "rough": .38}); M["lens_red"] = ("plain", (104, 26, 22), (66, 18, 16), {"rough": .3})
    M["lens_amber"] = ("plain", (150, 82, 28), (104, 54, 20), {"rough": .3}); M["lens"] = ("plain", (150, 152, 146), (104, 106, 100), {"rough": .22})
    M["seat"] = ("cloth", (112, 98, 80), (70, 60, 50), {}); M["foam"] = ("cloth", (150, 128, 82), (108, 88, 54), {}); M["rim"] = ("metal", (112, 112, 110), (72, 72, 72), {"rust": .56, "rough": .6})
    M["char"] = ("metal", (38, 35, 33), (24, 22, 21), {"rust": .5, "rough": .95}); M["bare_rust"] = ("metal", (104, 74, 56), (70, 50, 40), {"rust": .62, "rough": .9})

# ---- parts
def sweep(path, prof, mat, grain="X", smooth=40, bevel=0):
    """closed profile [(out, z)] along a plan path [(x, y)]; 'out' points left of travel"""
    P = [Vector(p) for p in path]; secs = []
    for i, p in enumerate(P):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized(); n = Vector((-t.y, t.x)) * -1
        secs.append([(p.x + n.x * o, p.y + n.y * o, z) for o, z in prof])
    return g.loft(secs, mat, smooth=smooth, grain=grain, bevel=bevel)

def strip(fn, u0, u1, n, h, t, mat, z):
    """trim strip on the body side: fn(y,z)->x (signed)"""
    secs = []
    for i in range(n + 1):
        y = u0 + (u1 - u0) * i / n; x = [fn(y, z + a) for a in (-h / 2, h / 2)]; s = 1 if x[0] > 0 else -1
        secs.append([(x[0] - s * .04, y, z - h / 2), (x[0] + s * t, y, z - h * .3), (x[1] + s * t, y, z + h * .3), (x[1] - s * .04, y, z + h / 2)])
    return g.loft(secs, mat, grain="Y")

def arch_pts(yc, zc, R, zbot, n=13, squash=1.0): 
    a = [(yc + R * math.cos(math.pi * i / (n - 1)), zc + R * squash * math.sin(math.pi * i / (n - 1))) for i in range(n)]
    return [(yc + R, zbot)] + a + [(yc - R, zbot)]
def arch_lip(B, sgn, yc, zc, R, mat, squash=1.0, w=.17, t=.05):
    ins, outs = (arch_pts(yc, zc, r, B.zb(yc) + .03, 13, (R * squash + (r - R)) / r) for r in (R - .03, R + w)); secs = []
    for a, b in zip(ins, outs):
        xa, xb = B.S(*a), B.S(*b); m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        secs.append([(sgn * (xa - .16), *a), (sgn * (xa + t), *a), (sgn * (B.S(*m) + t * 1.1), *m), (sgn * (xb - .015), *b), (sgn * (xb - .1), *b)])
    return rest(g.loft(secs, mat, grain="Y", smooth=50))

def revolve(prof, segs, mat, deform=None, smooth=40):
    """closed profile [(x, r)] about the X axis"""
    bm = bmesh.new(); R = [[bm.verts.new((x, r * math.cos(2 * math.pi * i / segs), r * math.sin(2 * math.pi * i / segs))) for x, r in prof] for i in range(segs)]; n = len(prof)
    for i in range(segs):
        for k in range(n): bm.faces.new((R[i][k], R[i][(k + 1) % n], R[(i + 1) % segs][(k + 1) % n], R[(i + 1) % segs][k]))
    o = rest(g._add(bm, mat, (0, 0, 0), (0, 0, 0), "Y", 0, smooth))
    if deform:
        for v in o.data.vertices: v.co = deform(v.co)
    return o
def wheel(loc, sgn, flat=.0, yaw=0, camber=0, cap=True, tyre=True, rim="rim", segs=20, spin=0, k=1.0):
    """loc = hub centre; sgn = which side faces out. flat = sag in studs. Tyre R 1.07 rim r .62"""
    ps = []
    if tyre:
        def d(c):
            z0 = -1.07 + flat; k = ss(-.35, -1.0, c.z) * flat
            c = Vector((c.x * (1 + 1.1 * k), c.y * (1 + .16 * k), c.z))
            if c.z < z0: c.z = z0 + (c.z - z0) * .06
            return c
        pr = [(-.26, .6), (-.38, .8), (-.35, .98), (-.25, 1.065), (.25, 1.065), (.35, .98), (.38, .8), (.26, .6)]
        ps.append(revolve(pr, segs, "tyre", d if flat else None))
    rp = [(-.3, .62), (.27, .66), (.3, .62), (.14, .54), (.02, .46), (.14, .3), (.17, .001), (-.05, .001)]
    ps.append(revolve(rp, 13, rim))
    if cap: ps.append(revolve([(.05, .42), (.2, .4), (.28, .24), (.3, .001), (.05, .001)], 11, "chrome"))
    else:
        for i in range(5): a = 2 * math.pi * i / 5 + spin; ps.append(g.cyl((.19, .15 * math.cos(a), .15 * math.sin(a)), .035, .09, "steel", 6, (0, 90, 0), bevel=0))
        ps.append(g.cyl((.2, 0, 0), .085, .14, "steel", 8, (0, 90, 0), r2=.06, bevel=0))
    M = Matrix.Translation(loc) @ Euler((0, math.radians(camber), math.radians(yaw) + (0 if sgn > 0 else math.pi))).to_matrix().to_4x4() @ Matrix.Scale(k, 4)
    for p in ps: p.matrix_world = M @ p.matrix_world
    return ps

def shards(outline, P, mat, lo, hi, t=.035, n=26, seed=0, at=None):
    """broken pane: jagged rim left in the frame. outline 2D, P(u,v)->3D point on the glass plane, lo/hi inset fraction to centre"""
    r = g.random.Random(seed); o = []; m = len(outline); per = [0]
    for i in range(m): per.append(per[-1] + (Vector(outline[(i + 1) % m]) - Vector(outline[i])).length)
    for k in range(n):
        d = per[-1] * k / n; i = max(j for j in range(m) if per[j] <= d); f = (d - per[i]) / max(1e-6, per[i + 1] - per[i]); o.append(Vector(outline[i]).lerp(Vector(outline[(i + 1) % m]), f))
    c = Vector(at) if at else sum(o, Vector((0, 0))) / n; inn = [p.lerp(c, min(.97, lo + (hi - lo) * r.random() ** (.6 if k % 2 else 2))) for k, p in enumerate(o)]
    nr = (Vector(P(*(c + Vector((.1, 0))))) - Vector(P(*c))).cross(Vector(P(*(c + Vector((0, .1))))) - Vector(P(*c))).normalized() * t / 2
    bm = bmesh.new(); L = [[bm.verts.new(Vector(P(*p)) + nr * s) for p in q] for q in (o, inn) for s in (-1, 1)]; a, b, e, f = L; loc = [p - c for q in (o, o, inn, inn) for p in q]
    for k in range(n):
        j = (k + 1) % n
        for q in ((a[k], a[j], e[j], e[k]), (b[j], b[k], f[k], f[j]), (e[k], e[j], f[j], f[k]), (a[j], a[k], b[k], b[j])): bm.faces.new(q)
    ob = g._add(bm, mat, (0, 0, 0), (0, 0, 0), "Y", 0, 30); at = ob.data.attributes.new("rest", "FLOAT_VECTOR", "POINT")
    for d, q in zip(at.data, loc): d.vector = (q.x, q.y, 0)
    return ob

def tubes(paths, r, mat, segs=6): return [g.tube(p, r, mat, segs) for p in paths]
def seat(x, y, z, w, mat="seat", back=1.75, lean=.32, head=True, tear=False):
    """cushion + backrest as soft lofts; faces -Y"""
    def pad(secs): return g.loft(secs, mat, smooth=60, grain="Z", jitter=.05)
    def loop(cx, w, pts): return [(cx, p[0], p[1]) for p in pts]
    c = [(-.8, .12), (-.86, .38), (-.7, .56), (0, .5), (.7, .46), (.8, .1)]; b = [(.55, .3), (.72 + lean * back, .3 + back), (.95 + lean * back, .3 + back), (.98, .3)]
    pad([[(x + w * f, y + p[0] * k, z + (p[1] if k == 1 else p[1] * .88)) for p in c] for f, k in ((-.5, .9), (-.44, 1), (-.25, 1), (.25, 1), (.44, 1), (.5, .9))])
    bk = [(.5, .35), (.56, .9), (.62 + lean * back * .75, .3 + back * .8), (.75 + lean * back, .3 + back), (.95 + lean * back, .28 + back), (1.0 + lean * back * .5, .9), (.9, .3)]
    pad([[(x + w * f, y + p[0] + e, z + .3 + (p[1] - .3) * k) for p in bk] for f, k, e in ((-.48, .93, .03), (-.4, 1, 0), (-.2, 1, .06), (.2, 1, .06), (.4, 1, 0), (.48, .93, .03))])
    if head: g.box((x, y + .92 + lean * back, z + back + .52), (w * .5, .26, .42), mat, (-14, 0, 0), bevel=.07)
def steering(x, y, z, mat="black_trim", tilt=65):
    M = Matrix.Translation((x, y, z)) @ Euler((math.radians(tilt), 0, 0)).to_matrix().to_4x4()
    g.tube([M @ Vector((.62 * math.cos(a), .62 * math.sin(a), 0)) for a in [i * math.pi / 8 for i in range(16)][::1]], .055, mat, 4, True)
    for a in (.3, math.pi - .3, 1.5 * math.pi): g.tube([M @ Vector((0, 0, -.05)), M @ Vector((.6 * math.cos(a), .6 * math.sin(a), 0))], .05, mat, 3)
    g.tube([M @ Vector((0, 0, .04)), M @ Vector((0, 0, -1.2))], .12, mat, 5)

# ---- wrecking
def crumple(objs, dents, rough=.012):
    """dents: (centre, radius, push vector, crease amplitude). Moves every vertex of every object in world space."""
    for o in objs:
        M = o.matrix_world.copy(); I = M.inverted()
        for v in o.data.vertices:
            p = M @ v.co; q = p.copy()
            for c, R, push, amp in dents:
                d = (p - Vector(c)); f = 1 - ss(0, 1, d.length / R)
                if f > 0:
                    q += Vector(push) * f
                    if amp: n = noise.noise_vector(p * 1.7 + Vector(c)); q += Vector((math.copysign(abs(n.x) ** .7, n.x), n.y, math.copysign(abs(n.z) ** .7, n.z))) * amp * f ** .5
            q += noise.noise_vector(p * .8) * rough; v.co = I @ q
def pose(objs, loc=(0, 0, 0), rot=(0, 0, 0), about=(0, 0, 0)):
    A = Vector(about); M = Matrix.Translation(Vector(loc) + A) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4() @ Matrix.Translation(-A)
    for o in objs: o.matrix_world = M @ o.matrix_world
def report(n=22):
    import collections; c = collections.Counter(); k = collections.Counter()
    for o in g.pieces: key = f"{o.data.materials[0].name}/{len(o.data.polygons)}"; c[key] += g._tris(o.data); k[key] += 1
    print("TRI", sum(c.values()), [f"{a}x{k[a]}={b}" for a, b in c.most_common(n)])
def slim(target, skip=("tyre", "rim"), mid=.6):
    """collapse-decimate (after crumpling) to the budget: mid-size parts by `mid`, body shells take the rest"""
    def holes(me): bm = bmesh.new(); bm.from_mesh(me); n = sum(e.is_boundary for e in bm.edges); bm.free(); return n
    def dec(o, q):
        old = o.data.copy(); m = o.modifiers.new("d", "DECIMATE"); m.ratio = q; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="d")
        if holes(o.data) > holes(old): o.data = old                 # collapse tore it open: keep the full version
    T = lambda: {o: g._tris(o.data) for o in g.pieces}; t = T()
    for o in g.pieces:
        if 70 < t[o] <= 700 and o.data.materials[0].name not in skip: dec(o, mid)
    t = T(); big = [o for o in g.pieces if t[o] > 700]; q = (target - sum(t.values()) + sum(t[o] for o in big)) / max(1, sum(t[o] for o in big))
    print("TRI slim: rest", sum(t.values()) - sum(t[o] for o in big), "ratio", round(q, 2)); assert q > .3, "too many small parts"
    if q < 1:
        for o in big: dec(o, q)
def outward():
    """recalc_face_normals guesses wrong on some thin concave sweeps: flip pieces whose signed volume is negative"""
    for o in g.pieces:
        bm = bmesh.new(); bm.from_mesh(o.data)
        if bm.calc_volume(signed=True) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces); bm.to_mesh(o.data)
        bm.free()
def ground(objs, z=.015):
    """nothing goes below the dirt: metal that would is pressed flat against it"""
    for o in objs:
        M = o.matrix_world.copy(); I = M.inverted()
        for v in o.data.vertices:
            p = M @ v.co
            if p.z < z: p.z = z + (p.z - z) * .03; v.co = I @ p

# gritkit.finish with a tighter UV pack: hidden faces (liner, underside) get less texture, smaller margins. Same outputs.
import inspect
LOW = {"liner", "char"}
def uvs(ob):
    me = ob.data; names = [m.name for m in me.materials]; low = {p.index for p in me.polygons if names[p.material_index] in LOW or (p.normal.z < -.85 and p.center.z < 1.3)}
    for grp in (0, 1):
        bpy.ops.object.mode_set(mode="OBJECT"); hit = [(p.index in low) == bool(grp) for p in me.polygons]
        if not any(hit): bpy.ops.object.mode_set(mode="EDIT"); continue
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="DESELECT"); bpy.ops.object.mode_set(mode="OBJECT")
        me.polygons.foreach_set("select", hit); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=.001, area_weight=0)
    bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode="OBJECT")
    uv = me.uv_layers.active.data
    for i in low:
        for l in me.polygons[i].loop_indices: uv[l].uv = uv[l].uv * .4
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.select_all(action="SELECT")
g.uvs = uvs; _s = inspect.getsource(g.finish)
for a_, b_ in (("bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=.003, area_weight=0)", "uvs(ob)"), ("bpy.ops.uv.average_islands_scale();", ""), ("margin=.004,", "margin=.0016,"), ("bake.margin = 8", "bake.margin = 4")):
    assert a_ in _s, a_; _s = _s.replace(a_, b_)
exec(_s, g.__dict__)
