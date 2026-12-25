"""Trees, bushes, ground plants, logs, rocks. Run after foliage_sheets.py.
   blender -b --factory-startup --python models/foliage_trees.py -- [--draft] Name ...
Leafy models = <Name>.glb holding "<Name>" (wood, own baked maps) + "<Name>Leaves" (cards on a shared sheet; alpha, double-sided)."""
import bpy, sys, os, math, random, json, zlib, types
from mathutils import Vector, Matrix, noise
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import gritkit as g
g.OUT = os.path.join(g.OUT, "foliage"); SH = os.path.join(g.OUT, "_sheets"); os.makedirs(g.OUT, exist_ok=True)
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []; DRAFT = "--draft" in args
g.MATS.update({
    "pinebark": ("bark", (104, 88, 74), (52, 42, 35), {}), "oakbark": ("bark", (98, 91, 80), (50, 45, 39), {}), "snag": ("bark", (128, 121, 110), (74, 68, 60), {}),
    "burnt": ("bark", (40, 37, 35), (20, 18, 17), {}), "cutwood": ("wood", (150, 128, 96), (104, 82, 58), {}), "rock": ("stone", (118, 114, 106), (78, 74, 68), {"cracks": .35}),
    "redrock": ("stone", (142, 106, 80), (98, 70, 52), {"cracks": .35}), "cactus": ("plain", (84, 96, 62), (58, 70, 46), {"rough": .8}), "yucca": ("plain", (104, 110, 72), (74, 82, 54), {"rough": .8}), "yucca_dead": ("plain", (128, 104, 72), (88, 70, 50), {"rough": .9})})
R = random.Random(); UP = Vector((0, 0, 1)); V = lambda *a: Vector(a)
SHEET = {"pine": (2, 1), "pine_snow": (2, 1), "oak": (2, 2), "twigs": (2, 2), "ground": (4, 2)}

def limb(pts, r0, r1, mat, segs=6, rough=.0, flare=0):
    """tapered branch through points, as one closed skin"""
    n = len(pts); secs = []; up = None
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized(); up = t.orthogonal().normalized() if up is None else (up - t * up.dot(t)).normalized(); s = t.cross(up)
        r = r0 + (r1 - r0) * i / (n - 1); r += flare * r0 * max(0, 1 - i / 1.6) ** 2
        ring = []
        for k in range(segs):
            a = 2 * math.pi * k / segs; q = r * (1 + rough * noise.noise(V(math.cos(a) * 1.3, math.sin(a) * 1.3, p.z * .35 + r0 * 9)) * (1 + 2.2 * flare * max(0, 1 - i / 1.6))); ring.append(p + (up * math.cos(a) + s * math.sin(a)) * max(q, .01))
        secs.append(ring)
    # grain must follow the limb: build it along local X
    d = (pts[-1] - pts[0]).normalized(); m = d.to_track_quat("X", "Z").to_matrix().to_4x4(); m.translation = pts[0]; inv = m.inverted()
    ob = g.loft([[inv @ q for q in ring] for ring in secs], mat, bevel=0, smooth=70); ob.matrix_world = m; return ob

def walk(p, d, L, n, wob, pull=0.0):
    out = [p.copy()]; d = d.normalized()
    for _ in range(n):
        d = (d + V(R.gauss(0, wob), R.gauss(0, wob), R.gauss(0, wob * .7) + pull / n)).normalized(); p = p + d * L / n; out.append(p.copy())
    return out

class Cards:
    def __init__(s, sheet): s.sheet = sheet; s.v, s.f, s.uv, s.n = [], [], [], []; s.cols, s.rows = SHEET[sheet]
    def add(s, base, d, up, W, L, cell, bend=.15, fold=.16, centre=None, rows=2, wide=1.0, roll=0.0):
        """a folded, drooping card. centre = point the shading should swell away from."""
        d = d.normalized(); up = Matrix.Rotation(R.uniform(-roll, roll), 3, d) @ up; a = d.cross(up); a = a.normalized() if a.length > .01 else d.orthogonal().normalized(); n = a.cross(d).normalized(); k = len(s.v)
        cx, cy = cell % s.cols, cell // s.cols; flip = R.random() < .5
        for i in range(rows + 1):
            t = i / rows
            for q in (-1, 0, 1):
                p = base + d * L * t + a * q * W / 2 + n * (fold * W * abs(q) - bend * L * t * t); s.v.append(p)
                u = .5 + (q if not flip else -q) * .5 * wide * .985; s.uv.append(((cx + u) / s.cols, (cy + .004 + t * .99) / s.rows))
                s.n.append(((p - centre).normalized() + UP * .55 + n * .35).normalized() if centre else (UP * .9 + n * .3).normalized())
        for i in range(rows):
            for q in range(2): b = k + i * 3 + q; s.f.append((b, b + 1, b + 4, b + 3))
    def build(s, name):
        me = bpy.data.meshes.new(name); me.from_pydata(s.v, [], s.f); uv = me.uv_layers.new(name="UVMap").data
        for l in me.loops: uv[l.index].uv = s.uv[l.vertex_index]
        for p in me.polygons: p.use_smooth = True
        me.normals_split_custom_set_from_vertices(s.n); ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
        mt = bpy.data.materials.new(s.sheet); mt.use_nodes = True; nt = mt.node_tree; bs = nt.nodes["Principled BSDF"]; bs.inputs["Roughness"].default_value = .88; bs.inputs["Specular IOR Level"].default_value = .25
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(os.path.join(SH, s.sheet + "_color.png"), check_existing=True); nt.links.new(t.outputs[0], bs.inputs["Base Color"])
        cut = nt.nodes.new("ShaderNodeMath"); cut.operation = "GREATER_THAN"; cut.inputs[1].default_value = .4; nt.links.new(t.outputs[1], cut.inputs[0]); nt.links.new(cut.outputs[0], bs.inputs["Alpha"])
        im = bpy.data.images.load(os.path.join(SH, s.sheet + "_normal.png"), check_existing=True); im.colorspace_settings.name = "Non-Color"; t2 = nt.nodes.new("ShaderNodeTexImage"); t2.image = im; nm = nt.nodes.new("ShaderNodeNormalMap"); nm.inputs[0].default_value = .5
        nt.links.new(t2.outputs[0], nm.inputs[1]); nt.links.new(nm.outputs[0], bs.inputs["Normal"]); me.materials.append(mt); return ob

# ------------------------------------------------------------------ growth
def pine(H, r, start, spread, whorls, sheet="pine", lean=.03, dead=.0, seed_top=1.0, thin=0.0):
    mat = "pinebark"; tr = walk(V(0, 0, -.6), V(lean, lean * .4, 1), H, 9, .016); limb(tr, r, .07, mat, 9, .22, .55); C = Cards(sheet)
    def at(t): k = t * 9; i = min(int(k), 8); return tr[i].lerp(tr[i + 1], k - i)
    for i in range(int(7 * start * 2)):          # broken dead stubs on the bare trunk
        t = R.uniform(.12, start + .08); a = R.uniform(0, 6.28); d = V(math.cos(a), math.sin(a), R.uniform(-.25, .3)); limb(walk(at(t) , d, R.uniform(1.2, 4.2), 2, .12), .13, .03, mat, 4)
    ang = R.uniform(0, 6)
    for w in range(whorls):
        t = start + (1 - start) * (w / whorls) ** .92 * .985; k = (t - start) / (1 - start); reach = spread * (1 - k) ** .72 * (.55 + .45 * min(1, k * 5)) + .9
        for j in range(R.choice((3, 4, 4, 5)) if k < .85 else 3):
            ang += 2.4 + R.uniform(-.35, .35)
            if R.random() < thin: continue
            L = reach * R.uniform(.62, 1.12); up = -.22 + k * .85 + R.uniform(-.1, .1); d = V(math.cos(ang), math.sin(ang), up); p = at(min(.985, t + R.uniform(-.012, .012))); pts = walk(p, d, L, 3, .07, .18); ctr = V(p.x, p.y, p.z - L * .5)
            if L > 2.6: limb(pts, .05 + L * .013, .025, mat, 4)
            tip = pts[-1]; dd = (pts[-1] - pts[-2]).normalized(); S = min(9.5, 3.2 + L * .66)
            C.add(pts[2] if L > 3 else p, dd, UP, S * .62, S, R.randrange(2), .14, .13, ctr, roll=.5)
            for q, m in ((-1, pts[1]), (1, pts[1].lerp(pts[2], .5))) if L > 2.6 else ():
                side = (dd.cross(UP).normalized() * q * .9 + dd * .75 + UP * R.uniform(-.12, .12)); C.add(m, side, UP, S * .55, S * .9, R.randrange(2), .2, .13, ctr, roll=1.0)
            if L > 6: C.add(pts[2].lerp(tip, .3), dd + UP * .45, dd.cross(UP).cross(dd), S * .42, S * .75, R.randrange(2), .1, .1, ctr)
    for j in range(3): a = j * 2.1; C.add(tr[-1] - V(0, 0, 1.8), V(math.cos(a) * .22, math.sin(a) * .22, 1), V(math.cos(a), math.sin(a), 0), 1.9, 3.8, 0, .02, .1, tr[-2])
    return C

def broad(H, r, sheet, mat, cells, card=5.2, depth=3, first=.3, spread=.62, per=5, lean=.05, leaves=True, limbs=5):
    C = Cards(sheet); ends = []; top = V(0, 0, H * .62)
    def grow(p, d, L, r, k):
        pts = walk(p, d, L, 4 if k > 1 else 3, .09 if k < depth else .05, .12); limb(pts, r, r * .62 if k else .03, mat, {0: 4, 1: 4, 2: 6}.get(k, 9), .16, .5 if k == depth else 0)
        if k == 0: ends.append((pts[-1], (pts[-1] - pts[-2]).normalized())); ends.append((pts[1], (pts[1] - pts[0]).normalized())); return
        n = limbs if k == depth else R.choice((2, 3, 3)); a0 = R.uniform(0, 6.28); dd = (pts[-1] - pts[-2]).normalized(); s = dd.orthogonal().normalized(); t = dd.cross(s)
        for i in range(n):
            a = a0 + i * 6.28 / n + R.uniform(-.4, .4); q = .16 if i == 0 else spread * R.uniform(.7, 1.3) * (1.15 if k == depth else 1); nd = (dd * math.cos(q) + (s * math.cos(a) + t * math.sin(a)) * math.sin(q)); nd.z = max(nd.z, .05); grow(pts[-1] if i < 2 else pts[-1 - i % 3].lerp(pts[-2], R.random()), nd, L * R.uniform(.56, .8) * (1.15 if k == depth else 1), r * .6, k - 1)
    grow(V(0, 0, -.5), V(lean, -lean * .6, 1), H * first, r, depth)
    if leaves:
        for p, d in ends:
            for i in range(per): v = V(R.gauss(0, 1), R.gauss(0, 1), R.gauss(.25, .7)).normalized(); C.add(p - v * card * .12, (v + d * .6), UP if abs(v.z) < .85 else d, card * R.uniform(.8, 1.05), card * R.uniform(.8, 1.1), R.choice(cells), .16, .16, top)
    else:
        for p, d in ends:
            for i in range(per): v = (d + V(R.gauss(0, .5), R.gauss(0, .5), R.gauss(.1, .4))).normalized(); C.add(p - d * .2, v, v.orthogonal(), card * R.uniform(.7, 1), card * R.uniform(.7, 1.05), R.choice(cells), .05, .1, None)
    return C

def shrub(sheet, cells, n, W, H, spread=.8, sink=.15):
    C = Cards(sheet)
    for i in range(n):
        q = (i + .5) / n; a = i * 2.4 + R.uniform(-.4, .4); k = q * spread * 1.25; o = V(math.cos(a), math.sin(a), 0); s = R.uniform(.85, 1.1) * (1 - .25 * q); f = a + R.uniform(-1.2, 1.2)
        C.add(o * W * .16 * q - UP * sink, o * k + UP, V(math.cos(f), math.sin(f), 0), W * s, H * s, R.choice(cells), .16, .12, V(0, 0, -.4))
    return C
def tuft(cell, n, W, H, spread=.22, off=.12):
    C = Cards("ground")
    for i in range(n): a = i * math.pi / n * (1 if n < 4 else 2) + R.uniform(-.25, .25); C.add(V(math.cos(a) * W * off, math.sin(a) * W * off, -.08), V(math.cos(a) * spread, math.sin(a) * spread, 1), V(math.cos(a), math.sin(a), 0), W * R.uniform(.85, 1.1), H * R.uniform(.8, 1.05), cell, .1, .08, None)
    return C
def boulder(size, mat, seed, cuts=5, sink=.22):
    """a ball chopped by random planes, then weathered: flat broken faces, not a blob"""
    import bmesh; bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=4, radius=1); r = random.Random(seed); pl = [(V(r.gauss(0, 1), r.gauss(0, 1), r.gauss(.15, .8)).normalized(), r.uniform(.5, .8)) for _ in range(cuts + 7)]
    for v in bm.verts:
        for n, d in pl: k = v.co.dot(n) - d; v.co -= n * max(0, k) * .96
        v.co += v.co.normalized() * (.07 * noise.noise(v.co * 2.1 + V(seed, 0, 0)) + .03 * noise.noise(v.co * 6 + V(0, seed, 0)))
        v.co = V(v.co.x * size[0] / 2, v.co.y * size[1] / 2, v.co.z * size[2] / 2)
    for v in bm.verts: v.co.z = max(v.co.z, -size[2] * (.5 - sink))
    me = bpy.data.meshes.new("t"); bm.to_mesh(me); ob = bpy.data.objects.new("t", me); bpy.context.scene.collection.objects.link(ob); m = ob.modifiers.new("d", "DECIMATE"); m.ratio = .16; dg = bpy.context.evaluated_depsgraph_get(); e = ob.evaluated_get(dg).to_mesh(); vs = [v.co.copy() for v in e.vertices]; fs = [tuple(p.vertices) for p in e.polygons]; bpy.data.objects.remove(ob); lo = min(v.z for v in vs)
    return g.mesh([v - V(0, 0, lo + size[2] * .08) for v in vs], fs, mat, bevel=0, smooth=38)

def stump():
    limb([V(0, 0, -.5), V(0, 0, .4), V(.03, 0, 1.1), V(.05, .02, 2.0)], 1.25, 1.0, "oakbark", 14, .2, .6); g.lathe((.05, .02, 2.0), [(1.0, -.12), (.93, .05), (.4, .08), (0, .06)], "cutwood", 14, (3, -4, 0), jitter=.05)
    for i in range(5): a = i * 1.25 + R.uniform(-.2, .2); limb(walk(V(math.cos(a) * .9, math.sin(a) * .9, .55), V(math.cos(a), math.sin(a), -.35), R.uniform(1.4, 2.4), 3, .08), .34, .08, "oakbark", 6)
def log():
    pts = [V(-9, 0, 1.0), V(-5, .15, 1.05), V(-1, .05, .98), V(4, -.2, .9), V(9, -.1, .8)]; limb(pts, 1.1, .72, "pinebark", 12, .2); g.lathe((-9.02, 0, 1.0), [(1.02, -.05), (.5, .1), (0, .02)], "cutwood", 12, (0, -90, 0), jitter=.12)
    for x, a, L in ((-6, .5, 2.2), (-2.5, -.7, 3.0), (1.2, .9, 1.6), (4.5, -.4, 2.6), (6.8, .8, 1.7)): limb(walk(V(x, 0, 1.2), V(.35, a, .9), L, 3, .12), .2, .05, "pinebark", 5)
def saguaro(H, arms):
    def rib(ctrl, r):
        pts = [];
        for a, b in zip(ctrl, ctrl[1:]): pts += [a.lerp(b, k / 3) for k in range(3)]
        pts = [p + V(noise.noise(p * .21 + V(r, 0, 0)), noise.noise(p * .21 + V(0, 9, r)), 0) * .42 for p in pts + [ctrl[-1]]]; n = len(pts); secs = []; up = V(0, 1, 0)
        for i, p in enumerate(pts):
            t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized(); up = (up - t * up.dot(t)).normalized(); b = t.cross(up); q = r * (1 + .16 * noise.noise(V(i * .55, r * 7, 0))) * {n - 1: .22, n - 2: .72, n - 3: .93}.get(i, .84 + .16 * min(1, i / 3))
            secs.append([p + (up * math.cos(k * math.pi / 11) + b * math.sin(k * math.pi / 11)) * q * (1 if k % 2 else .77) for k in range(22)])
        g.loft(secs, "cactus", bevel=0, grain="Z", smooth=25)
    rib([V(0, 0, -.5), V(.1, 0, H * .3), V(-.1, .1, H * .62), V(.1, .1, H * .93), V(.12, .1, H)], .95)
    for z, a, l, h in arms: c, s = math.cos(a), math.sin(a) * .9; o = V(0, 0, z); rib([o, o + V(c * l * .6, s * l * .6, .05), o + V(c * l, s * l, .9), o + V(c * l * 1.08, s * l * 1.05, h * .6), o + V(c * l, s * l, h)], .58)
def yucca():
    limb([V(0, 0, -.3), V(.05, 0, .7), V(.1, .05, 1.3)], .42, .36, "snag", 8, .2)
    for i in range(74):
        k = i / 74; a = i * 2.4; el = -.75 + k * 2.2; L = R.uniform(2.2, 3.0); d = V(math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el)); s = d.cross(UP).normalized(); n = s.cross(d); b = V(.1, .05, .9 + k * .55); w = .085; sag = V(0, 0, -.22 * (1 - k))
        v = []; [v.extend([b + d * L * t + sag * t * t * L - s * w * q, b + d * L * t + sag * t * t * L - n * w * .55 * q, b + d * L * t + sag * t * t * L + s * w * q]) for t, q in ((.05, .8), (.45, 1), (1, .06))]
        g.mesh(v, [(0, 1, 4, 3), (1, 2, 5, 4), (3, 4, 7, 6), (4, 5, 8, 7), (2, 0, 3, 5), (5, 3, 6, 8), (0, 2, 1), (6, 7, 8)], "yucca" if k > .22 else "yucca_dead", bevel=0, smooth=60)

N = None
MODELS = {  # name: (builder, triangle budget, wood texture size, height the camera should aim at)
    "PineTallA": (lambda: pine(62, 1.25, .34, 11, 19), 3600, 1024), "PineTallB": (lambda: pine(52, 1.05, .22, 12.5, 18, lean=-.05, thin=.12), 3600, 1024), "PineYoung": (lambda: pine(21, .5, .07, 6.2, 12), 2000, 512),
    "PineSnowA": (lambda: pine(56, 1.2, .2, 11.5, 19, "pine_snow"), 3600, 1024), "PineSnowB": (lambda: pine(30, .7, .1, 8, 14, "pine_snow", lean=.05), 2600, 1024),
    "OakBig": (lambda: broad(46, 1.7, "oak", "oakbark", (0, 1, 2), 7.4, 3, .3, .74, 3), 4200, 1024), "OakAutumn": (lambda: broad(34, 1.0, "oak", "oakbark", (2, 3, 3), 6.0, 3, .32, .62, 2, limbs=4), 4000, 1024),
    "DeadTree": (lambda: broad(38, .95, "twigs", "snag", (0, 1), 6, 3, .34, .6, 1, .1, False, 4), 2600, 1024), "BurntTreeA": (lambda: broad(40, .95, "twigs", "burnt", (2, 3), 5, 3, .38, .5, 1, .07, False, 4), 2600, 1024),
    "BurntPine": (lambda: burntpine(), 1400, 1024), "Stump": (stump, 900, 1024), "FallenLog": (log, 900, 1024),
    "BushGreen": (lambda: shrub("oak", (0, 1, 2), 13, 4.6, 4.4), 300, 0), "BushDead": (lambda: shrub("twigs", (0, 1), 9, 4.2, 4.0, .8), 200, 0), "BushBurnt": (lambda: shrub("twigs", (2, 3), 8, 4.2, 3.8, .8), 200, 0),
    "GrassTall": (lambda: tuft(0, 6, 1.9, 2.1, .42, .2), 60, 0), "GrassDry": (lambda: tuft(1, 6, 1.7, 2.3, .36, .2), 60, 0), "WeedFlower": (lambda: tuft(2, 5, 1.7, 2.4, .32, .2), 60, 0), "Fern": (lambda: tuft(3, 6, 2.2, 2.7, .75), 80, 0), "WeedDead": (lambda: tuft(4, 4, 1.5, 2.8, .22), 60, 0),
    "GrassBurnt": (lambda: tuft(5, 5, 2.1, 2.1, .45, .2), 60, 0), "GrassSick": (lambda: tuft(6, 5, 1.9, 2.0, .42, .2), 60, 0), "DesertScrub": (lambda: tuft(7, 6, 1.9, 2.5, .5), 80, 0),
    "BoulderA": (lambda: boulder((9, 7, 6.5), "rock", 4), 900, 1024), "BoulderB": (lambda: boulder((5, 6.5, 3.6), "rock", 11), 900, 1024), "BoulderRedA": (lambda: boulder((10, 8, 7), "redrock", 23), 900, 1024), "BoulderRedB": (lambda: boulder((5.5, 4.5, 3.4), "redrock", 31), 900, 1024),
    "Saguaro": (lambda: saguaro(17, ((6, .3, 2.6, 6.5), (8.2, 3.5, 2.3, 4.6))), 1700, 1024), "Yucca": (yucca, 1000, 512),
}
def burntpine():
    tr = walk(V(0, 0, -.6), V(.04, .02, 1), 46, 8, .02); limb(tr, 1.05, .16, "burnt", 9, .22, .5); g.mesh([tr[-1] + v for v in (V(-.16, -.1, -.3), V(.16, -.1, -.3), V(0, .17, -.3), V(.05, 0, 1.6))], [(0, 1, 3), (1, 2, 3), (2, 0, 3), (0, 2, 1)], "burnt", bevel=0)
    for i in range(46): t = R.uniform(.2, .97); k = t * 8; j = min(int(k), 7); a = i * 2.4; limb(walk(tr[j].lerp(tr[j + 1], k - j), V(math.cos(a), math.sin(a), R.uniform(-.1, .5)), R.uniform(1.5, 11) * (1.12 - t), 3, .14, -.2), .17, .03, "burnt", 4)

def glow(ob):
    """review only (after export): light passes through leaves, as double-sided foliage reads in game"""
    nt = ob.data.materials[0].node_tree; bs = nt.nodes["Principled BSDF"]; out = nt.nodes["Material Output"]; col = bs.inputs["Base Color"].links[0].from_socket; al = bs.inputs["Alpha"].links[0].from_socket
    tr, ad, cl, mx = (nt.nodes.new("ShaderNode" + k) for k in ("BsdfTranslucent", "MixShader", "BsdfTransparent", "MixShader")); nt.links.remove(bs.inputs["Alpha"].links[0]); bs.inputs["Alpha"].default_value = 1
    ad.inputs[0].default_value = .5; nt.links.new(col, tr.inputs[0]); nt.links.new(bs.outputs[0], ad.inputs[1]); nt.links.new(tr.outputs[0], ad.inputs[2]); nt.links.new(al, mx.inputs[0]); nt.links.new(cl.outputs[0], mx.inputs[1]); nt.links.new(ad.outputs[0], mx.inputs[2]); nt.links.new(mx.outputs[0], out.inputs[0])

PICK = {"OakBig": 4}   # growth variation chosen by eye
shot = g.render; g.render = lambda *a, **k: None        # one picture of the whole tree instead of bare trunks
for name in [a for a in args if a != "--draft"] or MODELS:
    fn, budget, tex = MODELS[name]; g.start(zlib.crc32(name.encode()) % 9999); R.seed(zlib.crc32(name.encode()) + int(os.environ.get("PICK", PICK.get(name, 0)))); bpy.context.scene.cycles.transparent_max_bounces = 32; C = fn(); C = C if isinstance(C, Cards) else None; d = os.path.join(g.OUT, name); os.makedirs(d, exist_ok=True); wood = None
    if g.pieces: wood = g.finish(name, budget, tex or 512, origin=(0, 0, 0), mud=.35, preview=DRAFT)
    leaves = C.build(name + "Leaves") if C and C.f else None; obs = [o for o in (wood, leaves) if o]; n = sum(g._tris(o.data) for o in obs)
    assert n <= 20000
    if not DRAFT:
        bpy.ops.object.select_all(action="DESELECT"); [o.select_set(True) for o in obs]; bpy.context.view_layer.objects.active = obs[0]
        bpy.ops.export_scene.gltf(filepath=os.path.join(d, name + ".glb"), export_format="GLB", use_selection=True, export_apply=True, export_yup=True, export_image_format="AUTO")
        c = [o.matrix_world @ v.co for o in obs for v in o.data.vertices]; json.dump({"name": name, "tris": n, "budget": budget, "over_budget": n > budget, "size_studs": [round(max(p[i] for p in c) - min(p[i] for p in c), 2) for i in range(3)], "sheet": C.sheet if C else None, "parts": [o.name for o in obs]}, open(os.path.join(d, "stats.json"), "w"), indent=1)
    bb = [o.matrix_world @ v.co for o in obs for v in o.data.vertices]; lo, hi = [Vector(f(p[i] for p in bb) for i in range(3)) for f in (min, max)]; lo.z = max(lo.z, 0)
    if leaves: glow(leaves)
    ob = types.SimpleNamespace(bound_box=[(x, y, z) for x in (lo.x, hi.x) for y in (lo.y, hi.y) for z in (lo.z, hi.z)]); shot(ob, d, name, [("full", (.55, -1, .1), 1.32, None)], True, 40, "draft" if DRAFT else "baked"); print("MODEL", name, n, "tris, budget", budget)
