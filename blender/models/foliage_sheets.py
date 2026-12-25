"""Branch and plant sheets: real twig geometry photographed flat onto transparent textures (colour+alpha, normal).
   blender -b --factory-startup --python models/foliage_sheets.py -- [sheet ...]
Each sheet is 1024 x 1024 split in equal cells; every plant grows up from the bottom centre of its cell."""
import bpy, sys, os, math, random
import numpy as np
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import gritkit as g
OUT = os.path.join(g.OUT, "foliage", "_sheets"); os.makedirs(OUT, exist_ok=True)
R = random.Random(3); TEX = 1024

class Plant:
    """Collects thin faces with a colour each. Drawn in X (across), Y (up the cell), Z (towards the camera)."""
    def __init__(s): s.v, s.f, s.c = [], [], []
    def strip(s, pts, widths, col, side=None):
        """ribbon through pts; side = across direction"""
        n0 = len(s.v)
        for i, p in enumerate(pts):
            t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            a = (side or t.cross(Vector((0, 0, 1)))).normalized() if (side or abs(t.z) < .98) else Vector((1, 0, 0))
            s.v += [p - a * widths[i], p + a * widths[i]]; s.c += [col, col]
        for i in range(len(pts) - 1): k = n0 + i * 2; s.f.append((k, k + 1, k + 3, k + 2))
    def leaf(s, base, d, n, L, W, col, dry=0):
        """pointed oval leaf with a folded midrib"""
        a = d.cross(n).normalized(); k = len(s.v); up = n * W * .28
        pr = [(0, .06), (.28, .42), (.55, .5), (.8, .3), (1, .0)]
        for t, w in pr:
            m = base + d * L * t - n * L * .22 * t * t
            for q, sh in ((-1, 1), (0, .82), (1, 1.05)):
                s.v.append(m + a * W * w * q + (up * w if q else Vector())); s.c.append(tuple(min(1, x * sh) for x in col))
        for i in range(4):
            for j in range(2): b = k + i * 3 + j; s.f.append((b, b + 1, b + 4, b + 3))
def vary(c, amt=.18, warm=.08):
    v = 1 + R.uniform(-amt, amt); w = R.uniform(-warm, warm)
    return tuple(max(0, min(1, x / 255 * v * k)) for x, k in zip(c, (1 + w, 1, 1 - w)))
def lerp(a, b, t): return tuple(x + (y - x) * t for x, y in zip(a, b))
def V(*a): return Vector(a)
def rot(d, ang): c, s = math.cos(ang), math.sin(ang); return V(d.x * c - d.y * s, d.x * s + d.y * c, d.z)
def path(p, d, L, n, bend=.0, wob=.12, z=.0):
    out = [p.copy()]
    for i in range(n):
        d = rot(d, bend / n + R.uniform(-wob, wob)); d.z += z / n; d.normalize(); p = p + d * L / n; out.append(p.copy())
    return out

TWIG = (74, 60, 46)
def needles(P, pts, r0, green, ln, per, bare=0, snow=0):
    P.strip(pts, [r0 * (1 - .75 * i / (len(pts) - 1)) for i in range(len(pts))], vary(TWIG))
    for a, b in zip(pts, pts[1:]):
        t = (b - a).normalized()
        for _ in range(int((b - a).length * per)):
            q = a.lerp(b, R.random())
            if R.random() < bare: continue
            ang = R.uniform(.45, 1.15) * R.choice((-1, 1)); d = rot(t, ang * R.uniform(.5, 1)); d.z = R.uniform(-.55, .8); d.normalize()
            L = ln * R.uniform(.65, 1.15); c = vary(R.choice(green), .22, .07)
            if snow and d.z + R.uniform(-.3, .3) > .12: c = vary((206, 212, 218), .06, .01)
            P.strip([q, q + d * L * .6, q + d * L + V(0, 0, -.05 * L)], [.0095, .0085, .002], c)

def bough(P, W, H, green, bare=0, dead=0, snow=0, dens=1.0):
    """conifer branch: a stem with side twigs that shorten to the tip"""
    stem = path(V(0, 0, 0), V(0, 1, 0), H * .84, 9, R.uniform(-.12, .12), .05, -.1)
    needles(P, stem[3:], .02, green, .34, 70 * dens, bare, snow); P.strip(stem, [.05 - .004 * i for i in range(10)], vary(TWIG))
    n = 17
    for i in range(n):
        t = .12 + .82 * i / n + R.uniform(-.02, .02); k = t * 9; a = stem[int(k)].lerp(stem[min(int(k) + 1, 9)], k % 1)
        if R.random() < dead: continue
        L = W * .5 * (1.0 - .62 * abs(t - .32) - .35 * t * t) * R.uniform(.72, 1.05); sd = -1 if i % 2 else 1
        tw = path(a, rot(V(0, 1, 0), sd * R.uniform(.85, 1.15)), L, 5, -sd * R.uniform(.25, .6), .09, R.uniform(-.25, .15))
        needles(P, tw, .016, green, .33, 105 * dens, bare, snow)
        for j in (2, 3, 4):
            if R.random() < .85:
                s2 = R.choice((-1, 1)); sub = path(tw[j], rot((tw[j] - tw[j - 1]).normalized(), s2 * R.uniform(.6, .95)), L * R.uniform(.25, .42), 3, -s2 * .2, .1)
                needles(P, sub, .01, green, .3, 115 * dens, bare, snow)

def leafy(P, W, H, greens, leaf=.23, n=150, fill=4.2):
    stem = path(V(0, 0, 0), V(0, 1, 0), H * .8, 7, R.uniform(-.2, .2), .1); P.strip(stem, [.045 - .005 * i for i in range(8)], vary(TWIG)); tips = stem[3:]
    for i in range(9):
        a = stem[1 + i % 6]; sd = -1 if i % 2 else 1; tw = path(a, rot(V(0, 1, 0), sd * R.uniform(.55, 1.25)), W * .46 * R.uniform(.6, 1), 5, -sd * R.uniform(0, .5), .16)
        P.strip(tw, [.022 - .003 * k for k in range(6)], vary(TWIG)); tips += tw[2:]
        for k in (2, 4):
            s = path(tw[k], rot((tw[k] - tw[k - 1]).normalized(), R.choice((-1, 1)) * R.uniform(.4, .9)), W * .16, 3, 0, .15); P.strip(s, [.012, .01, .008, .005], vary(TWIG)); tips += s[1:]
    for _ in range(int(n * fill)):
        b = R.choice(tips) + V(R.gauss(0, .13), R.gauss(0, .13), R.uniform(-.2, .35)); d = rot(V(0, 1, 0), R.uniform(-1.9, 1.9)); d.z = R.uniform(-.5, .25); d.normalize()
        nn = V(R.uniform(-.55, .55), R.uniform(-.55, .55), 1).normalized(); nn = (nn - d * nn.dot(d)).normalized(); L = leaf * R.uniform(.65, 1.15)
        P.leaf(b, d, nn, L, L * R.uniform(.42, .6), vary(R.choice(greens), .24, .07))

def twigs(P, W, H, col=(92, 80, 66), depth=4, spread=.62):
    def grow(p, d, L, r, k):
        pts = path(p, d, L, 4, R.uniform(-.3, .3), .13); P.strip(pts, [r * (1 - .11 * i) for i in range(5)], vary(col, .15, .04))
        if k:
            for i in range(R.choice((2, 3, 3))): grow(pts[R.choice((2, 3, 4))], rot((pts[-1] - pts[-2]).normalized(), R.uniform(.25, spread + .25) * R.choice((-1, 1))), L * R.uniform(.55, .8), r * .55, k - 1)
    for i in range(3): grow(V(R.uniform(-.05, .05), 0, 0), rot(V(0, 1, 0), (i - 1) * .42 + R.uniform(-.12, .12)), H * .34, .034, depth)

def blades(P, W, H, cols, n, lean=.9, w=.026, tip=None, base=.17):
    for _ in range(n):
        x = R.gauss(0, base) * W; a = max(-.34, min(.34, R.gauss(0, .17) * lean)); L = H * R.uniform(.4, .93) * (1 - .25 * abs(a)); c = vary(R.choice(cols), .2, .06); p = V(x, 0, R.uniform(-.3, .3)); d = rot(V(0, 1, 0), -a); pts = [p]; bend = -a * R.uniform(.6, 2.0) + R.uniform(-.25, .25)
        for i in range(6): d = rot(d, bend / 6 * (i / 2.2)); p = p + d * L / 6; pts.append(p)
        k = len(P.v); P.strip(pts, [w * q * R.uniform(.8, 1.1) for q in (.8, 1, 1, .9, .7, .45, .06)], c)
        for i in range(7):          # darker at the root, dry at the tip
            m = .42 + .58 * min(1, i / 2.5)
            for j in (0, 1): q = tuple(x_ * m for x_ in c); P.c[k + i * 2 + j] = lerp(q, tuple(t / 255 for t in tip), max(0, (i - 3.5) / 2.5) * .8) if tip else q
def seedheads(P, W, H, n, stem, head, r=.05, petals=False):
    for _ in range(n):
        x = R.gauss(0, .15) * W; pts = path(V(x, 0, .1), rot(V(0, 1, 0), -x / W * .9 + R.uniform(-.12, .12)), H * R.uniform(.62, .95), 6, R.uniform(-.25, .25), .05); P.strip(pts, [.014] * 5 + [.01, .006], vary(stem)); e = pts[-1]
        if petals:
            for k in range(3):
                q = pts[-1 - k] + V(R.uniform(-.08, .08), R.uniform(-.06, .06), .1)
                for j in range(6): d = rot(V(0, 1, 0), j * 1.047 + k); P.leaf(q, V(d.x, d.y, .25).normalized(), V(0, 0, 1), r * 1.5, r, vary(head, .08, .02))
        else:
            for j in range(26):
                q = pts[-2].lerp(e, R.random() * 1.15); d = rot((e - pts[-2]).normalized(), R.uniform(-.9, .9)); P.strip([q, q + d * r * 1.7], [.014, .003], vary(head, .2, .05))
def weed_leaves(P, W, H, cols, n):
    for _ in range(n):
        x = R.gauss(0, .14) * W; pts = path(V(x, 0, 0), rot(V(0, 1, 0), -x / W * 1.8 + R.uniform(-.2, .2)), H * R.uniform(.45, .85), 7, 0, .06); P.strip(pts, [.02 - .002 * i for i in range(8)], vary((96, 92, 60)))
        for i in range(1, 8):
            for sd in (-1, 1): d = rot((pts[i] - pts[i - 1]).normalized(), sd * R.uniform(.8, 1.3)); L = .42 * (1.1 - i / 9) * R.uniform(.7, 1.2); P.leaf(pts[i], V(d.x, d.y, R.uniform(-.2, .4)).normalized(), V(0, 0, 1), L, L * .42, vary(R.choice(cols)))
def fern(P, W, H, cols, n=6):
    for k in range(n):
        a = (k - (n - 1) / 2) / n * 1.5 + R.uniform(-.1, .1); pts = path(V(0, 0, .3 * R.random()), rot(V(0, 1, 0), -a * .55), H * (.92 - .16 * abs(a)), 28, -a * .85, .012); P.strip(pts, [.018 - .0005 * i for i in range(29)], vary((84, 74, 44)))
        for i in range(3, 29):
            for sd in (-1, 1): t = i / 28; d = rot((pts[i] - pts[i - 1]).normalized(), sd * R.uniform(1.0, 1.25)); L = H * .095 * math.sin(math.pi * min(1, .18 + t * .82)) + .04; P.leaf(pts[i], V(d.x, d.y, R.uniform(-.1, .25)).normalized(), V(0, 0, 1), L, L * .27, vary(cols[k % len(cols)], .14))

PINE = [(86, 104, 60), (72, 92, 56), (100, 112, 66), (64, 82, 52)]
OAK = [(102, 118, 62), (88, 106, 56), (114, 122, 68), (78, 96, 52)]
# sheet: (columns, rows, cell width, cell height in studs, [draw functions left to right, bottom row first])
SHEETS = {
    "pine": (2, 1, 4, 8, [lambda P: bough(P, 4, 8, PINE), lambda P: bough(P, 4, 8, PINE + [(104, 90, 56)], .12, .12)]),
    "pine_snow": (2, 1, 4, 8, [lambda P: bough(P, 4, 8, PINE, snow=1), lambda P: bough(P, 4, 8, PINE, .08, .1, snow=1)]),
    "oak": (2, 2, 4, 4, [lambda P: leafy(P, 4, 4, OAK, n=190), lambda P: leafy(P, 4, 4, OAK, n=150), lambda P: leafy(P, 4, 4, OAK + [(120, 114, 62)], n=170), lambda P: leafy(P, 4, 4, [(112, 90, 54), (96, 78, 50), (124, 102, 60)], n=100)]),
    "twigs": (2, 2, 4, 4, [lambda P: twigs(P, 4, 4), lambda P: twigs(P, 4, 4), lambda P: twigs(P, 4, 4, (44, 40, 37)), lambda P: twigs(P, 4, 4, (44, 40, 37), 4, .8)]),
    "ground": (4, 2, 2, 4, [
        lambda P: blades(P, 2, 3.7, [(98, 116, 58), (84, 104, 54), (114, 122, 66)], 95, tip=(132, 120, 72)),
        lambda P: (blades(P, 2, 3.6, [(138, 130, 98), (118, 114, 80), (150, 142, 112), (104, 112, 68)], 80), seedheads(P, 2, 3.9, 6, (138, 128, 98), (124, 112, 84), .055)),
        lambda P: (blades(P, 2, 2.4, [(80, 92, 50), (92, 100, 54)], 40), weed_leaves(P, 2, 3.2, [(78, 92, 50), (90, 100, 56)], 4), seedheads(P, 2, 3.9, 6, (92, 98, 58), (186, 182, 164), .055, True)),
        lambda P: fern(P, 2, 3.6, [(78, 94, 46), (92, 102, 52), (108, 100, 54)]),
        lambda P: (weed_leaves(P, 2, 3.4, [(104, 94, 72), (88, 80, 62)], 5), seedheads(P, 2, 3.9, 8, (100, 90, 70), (80, 68, 54), .07)),
        lambda P: blades(P, 2, 3.0, [(66, 58, 48), (54, 48, 42), (84, 70, 52)], 60, 1.2),
        lambda P: (blades(P, 2, 3.0, [(110, 108, 62), (128, 118, 70)], 46, 1.1), weed_leaves(P, 2, 3.4, [(112, 112, 60), (96, 96, 52)], 4)),
        lambda P: (blades(P, 2, 3.2, [(142, 130, 96), (126, 116, 84), (116, 118, 80)], 60, 1.3), twigs(P, 2, 2.4, (118, 98, 74), 3))]),
}

def shoot(name):
    cols, rows, cw, ch, draws = SHEETS[name]; g.start(); s = bpy.context.scene
    for i, fn in enumerate(draws):
        P = Plant(); fn(P); ox, oy = (i % cols + .5) * cw, (i // cols) * ch
        # squeeze anything that would cross into the next cell
        mx = max(abs(v.x) for v in P.v); my = max(v.y for v in P.v); sx = min(1, cw * .485 / mx); sy = min(1, ch * .985 / my); print(name, i, len(P.f), "faces, squeeze", round(sx, 2), round(sy, 2))
        me = bpy.data.meshes.new("m"); me.from_pydata([(v.x * sx + ox, max(v.y, .0) * sy + oy, v.z) for v in P.v], [], P.f)
        a = me.color_attributes.new("c", "FLOAT_COLOR", "POINT")
        for k, c in enumerate(P.c): a.data[k].color = g.rgb(tuple(x * 255 for x in c))
        ob = bpy.data.objects.new("m", me); s.collection.objects.link(ob)
    mt = bpy.data.materials.new("m"); mt.use_nodes = True; nt = mt.node_tree; nt.nodes.clear(); n = g.N(nt)
    em = nt.nodes.new("ShaderNodeEmission"); o = nt.nodes.new("ShaderNodeOutputMaterial"); nt.links.new(em.outputs[0], o.inputs[0])
    ao = n.n("ShaderNodeAmbientOcclusion", {"Distance": .5}, out="AO", samples=12); col = n.mix(n.rng(ao, .15, .85, .62, 0), n.attr("c", "Color"), (16, 15, 10))
    nr = nt.nodes.new("ShaderNodeNewGeometry").outputs["Normal"]       # two-sided: always facing the camera
    sep = nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(nr, sep.inputs[0]); sg = n.m("SIGN", sep.outputs[2])
    nrm = n.n("ShaderNodeVectorMath", {0: n.n("ShaderNodeVectorMath", {0: nr, "Scale": sg}, operation="SCALE"), 1: (.5, .5, .5), 2: (.5, .5, .5)}, operation="MULTIPLY_ADD")
    for ob in s.collection.objects: ob.data.materials.append(mt)
    W, H = cols * cw, rows * ch; cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(cam); s.camera = cam
    cam.data.type = "ORTHO"; cam.data.ortho_scale = max(W, H); cam.location = (W / 2, H / 2, 30); cam.data.clip_end = 100
    assert W == H, "sheets are square"
    s.render.resolution_x = s.render.resolution_y = TEX; s.render.film_transparent = True; s.cycles.samples = 48; s.cycles.use_denoising = False; s.cycles.filter_width = 1.0
    s.render.image_settings.file_format = "PNG"; s.render.image_settings.color_mode = "RGBA"
    for tag, src, vt in (("color", col, "Standard"), ("normal", nrm, "Raw")):
        nt.links.new(src, em.inputs[0]); s.view_settings.view_transform = vt; f = os.path.join(OUT, f"{name}_{tag}.png"); s.render.filepath = f; bpy.ops.render.render(write_still=True)
        im = bpy.data.images.load(f); px = np.empty(TEX * TEX * 4, np.float32); im.pixels.foreach_get(px); px = px.reshape(TEX, TEX, 4); al = px[..., 3].copy(); rgb = px[..., :3] * 1.0; known = al > .35
        # grow leaf colour into the empty pixels so edges never show a dark or white fringe
        for _ in range(40):
            if known.all(): break
            acc = np.zeros_like(rgb); cnt = np.zeros(al.shape, np.float32)
            for dx, dy in ((0, 1), (0, -1), (1, 0), (-1, 0)):
                k = np.roll(known, (dy, dx), (0, 1)); acc += np.roll(rgb, (dy, dx), (0, 1)) * k[..., None]; cnt += k
            new = ~known & (cnt > 0); rgb[new] = acc[new] / cnt[new][:, None]; known |= new
        rgb[~known] = rgb[al > .35].mean(0)
        px[..., :3] = rgb
        # thicker coverage: thin needles must survive being seen from far away
        px[..., 3] = np.clip(al * 1.7, 0, 1) if tag == "color" else 1
        im.pixels.foreach_set(px.ravel()); im.save(); print("SHEET", name, tag, "coverage", round(float((al > .35).mean()), 2))

for nm in ([a for a in sys.argv[sys.argv.index("--") + 1:]] if "--" in sys.argv else []) or SHEETS: shoot(nm)
