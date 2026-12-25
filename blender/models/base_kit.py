"""Helpers shared by base_blocks / base_defence / base_camp. CLI: -- [--preview] [Name ...]   (no names = all)"""
import sys, os, math; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import bpy, bmesh
import gritkit as g
from mathutils import Vector, Matrix, noise
R = g.rng

g.MATS.update({
    "mortar":    ("stone", (112, 106, 95), (80, 75, 66), {"cracks": 0}),
    "cobble_a":  ("stone", (108, 105, 100), (72, 71, 69), {"cracks": .15}),
    "cobble_b":  ("stone", (122, 111, 95), (82, 74, 64), {"cracks": .15}),
    "cobble_c":  ("stone", (86, 86, 87), (58, 59, 61), {"cracks": .15}),
    "conc":      ("stone", (110, 107, 101), (70, 68, 65), {"cracks": .5}),
    "conc_bad":  ("stone", (112, 108, 101), (70, 68, 64), {"cracks": 1}),
    "break":     ("stone", (128, 121, 110), (74, 70, 63), {"cracks": .2}),
    "plank_a":   ("wood", (114, 103, 87), (60, 52, 43), {}),
    "plank_b":   ("wood", (106, 98, 86), (56, 50, 44), {}),
    "plank_c":   ("wood", (97, 86, 72), (50, 43, 35), {}),
    "splinter":  ("wood", (164, 134, 94), (104, 78, 50), {}),
    "plate":     ("metal", (92, 92, 92), (58, 59, 60), {"rust": .62, "rough": .6}),
    "burlap":    ("plain", (118, 102, 76), (80, 68, 50), {"rough": .92}),
    "burlap_b":  ("plain", (100, 92, 74), (66, 59, 46), {"rough": .92}),
    "rope":      ("cloth", (128, 110, 80), (78, 65, 46), {}),
    "ceramic":   ("plain", (166, 158, 142), (118, 110, 96), {"rough": .35}),
    "soot":      ("plain", (30, 28, 26), (17, 16, 15), {"rough": .95}),
    "charlog":   ("bark", (44, 40, 36), (18, 17, 16), {}),
    "coal":      ("plain", (196, 74, 20), (52, 20, 12), {"rough": .9}),
    "firebrick": ("brick", (104, 68, 54), (74, 52, 44), {}),
})
WOODS = ("plank_a", "plank_b", "plank_c")

def board(loc, size, mat=None, rot=(0, 0, 0), warp=.03, chip=.0, cuts=1):
    """Cheap old board, no bevel geometry (the baked normal rounds the edges)."""
    ax = max(range(3), key=lambda i: size[i]); thin = min(range(3), key=lambda i: size[i]); L = size[ax]
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, verts=bm.verts, vec=size)
    if cuts: bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if abs((e.verts[0].co - e.verts[1].co)[ax]) > L * .9], cuts=cuts, use_grid_fill=True)
    a, b = R.uniform(-warp, warp), R.uniform(-warp, warp)
    for v in bm.verts:
        t = v.co[ax] / (L / 2); v.co[thin] += a * (1 - t * t) + b * t * .4
        if abs(t) > .99 and chip: v.co[ax] -= math.copysign(R.uniform(0, chip), t)
    return g._add(bm, mat or R.choice(WOODS), loc, rot, "XYZ"[ax], 0)

def jag(loc, L, w, t, mat=None, rot=(0, 0, 0), left=0, right=.5, n=3):
    """Snapped board along local X, thickness along Y; left/right = depth of the splintered ends."""
    def end(d, s):
        if not d: return [(s * L / 2, s * -w / 2), (s * L / 2, s * w / 2)]
        k = 2 * n; ys = [0] + sorted((i + R.uniform(-.38, .38)) / k for i in range(1, k)) + [1]; sl = R.uniform(-.45, .45)   # uneven teeth on a slanted break
        return [(s * (L / 2 - d * min(1, max(0, .45 + sl * (2 * y - 1) + (R.uniform(.05, .5) if i % 2 else -R.uniform(.05, .4))))), s * (-w / 2 + w * y)) for i, y in enumerate(ys)]
    return g.prism(loc, end(right, 1) + end(left, -1), t, mat or R.choice(WOODS), rot, 0, "X")

def nail(p, n, r=.042, h=.025, mat="steel_dark", seg=5):
    """Proud nail / rivet head on a surface point p with outward normal n (open base, sunk in)."""
    q = Vector(n).normalized().to_track_quat("Z", "Y"); bm = bmesh.new()
    a = [bm.verts.new((r * math.cos(2 * math.pi * i / seg), r * math.sin(2 * math.pi * i / seg), -.02)) for i in range(seg)]
    b = [bm.verts.new((v.co.x * .72, v.co.y * .72, h)) for v in a]; bm.faces.new(b)
    for i in range(seg): bm.faces.new((a[i], a[(i + 1) % seg], b[(i + 1) % seg], b[i]))
    return g._add(bm, mat, p, [math.degrees(x) for x in q.to_euler()], "X", 0, 60)

def lump(loc, r, mat, squash=(1, 1, 1), sub=2, rough=.35, rot=None, smooth=28):
    """Broken-rock shaped solid: used as a boolean bite or as rubble."""
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1); sd = Vector((R.random() * 90, R.random() * 90, R.random() * 90))
    for v in bm.verts:
        v.co *= 1 + noise.noise(v.co * 1.6 + sd) * rough * 1.6 + R.uniform(-.5, .5) * rough * .5
        v.co = Vector((v.co.x * squash[0], v.co.y * squash[1], v.co.z * squash[2])) * r
    return g._add(bm, mat, loc, rot or [R.uniform(0, 360) for _ in range(3)] if squash == (1, 1, 1) else rot or (0, 0, 0), "X", 0, smooth)

def heal(ob):
    """After a boolean: rebuild the texture space and the hard edges, which the cutter would otherwise smear."""
    off = Vector([R.uniform(-50, 50) for _ in range(3)]); me = ob.data
    for v, a in zip(me.vertices, me.attributes["gco"].data): a.vector = v.co + off
    r = R.random()
    for a in me.attributes["pid"].data: a.value = r
    for f in me.polygons: f.use_smooth = True
    me.set_sharp_from_angle(angle=math.radians(28)); return ob

def cut(ob, cutter): return heal(g.cut(ob, cutter))
def bite(ob, loc, r, mat="break", **k): return cut(ob, lump(loc, r, mat, **k))

def wverts(ob): return [ob.matrix_world @ v.co for v in ob.data.vertices]

def fit(size, z0=0.0):
    """Linear remap so the joined bounds are exactly `size`, centred, bottom at z0."""
    ws = [(o, wverts(o)) for o in g.pieces]; al = [w for _, l in ws for w in l]
    lo = [min(v[i] for v in al) for i in range(3)]; hi = [max(v[i] for v in al) for i in range(3)]
    print("FIT from", [round(hi[i] - lo[i], 3) for i in range(3)]); t0 = (-size[0] / 2, -size[1] / 2, z0)
    for o, l in ws:
        inv = o.matrix_world.inverted()
        for v, w in zip(o.data.vertices, l): v.co = inv @ Vector([t0[i] + (w[i] - lo[i]) / (hi[i] - lo[i]) * size[i] for i in range(3)])

def cull(lo, hi, skip=(), holes=()):
    """Delete faces buried inside a solid core box, except near `holes` [(centre, radius)] where one can look in."""
    for o in g.pieces:
        if o in skip: continue
        w = wverts(o); ins = [all(lo[i] < p[i] < hi[i] for i in range(3)) and all((p - Vector(c)).length > r for c, r in holes) for p in w]
        bm = bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table()
        dead = [f for f in bm.faces if all(ins[v.index] for v in f.verts)]
        if dead: bmesh.ops.delete(bm, geom=dead, context="FACES"); bm.to_mesh(o.data)
        bm.free()

def main(models):
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []; pv = "--preview" in a; names = [x for x in a if x[0] != "-"] or list(models)
    for i, n in enumerate(names):
        fn, kw = models[n]; g.start(list(models).index(n) + 11); fn(); g.finish(n, preview=pv, **kw)
