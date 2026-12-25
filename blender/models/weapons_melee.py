import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from weapons_kit import *

def nail(p, d, L, bend=0, rad=.2, mat="nail", inn=2.5):
    """Nail driven through: starts `inn` cm inside the wood, bends partway, ends in a point."""
    p, d = V(p), V(d).normalized(); s = d.orthogonal().normalized(); s.rotate(Matrix.Rotation(r.random() * 6.3, 3, d)); pts, q, dd = [p - d * inn, p + d * L * .35], p + d * L * .35, d.copy()
    for k in (.5, 1, .55, .15):                                                    # the kink sits in one place, the rest stays straight
        dd = (dd + s * bend * k).normalized(); q = q + dd * L * (.1 if k > .5 else .2); pts.append(q)
    rope(pts, rad, mat, 6); e = dd.to_track_quat("Z", "Y").to_euler()
    return lat(pts[-1] - dd * .02, [(rad, 0), (.02, L * .12)], mat, [math.degrees(a) for a in e], 6)
def nailhead(p, d, L=.5, rad=.2, mat="nail"):
    d = V(d).normalized(); e = [math.degrees(a) for a in d.to_track_quat("Z", "Y").to_euler()]
    return lat(p, [(rad, -1), (rad, L - .12), (rad * 2.5, L - .06), (rad * 2.6, L + .06), (rad * 2.2, L + .13)], mat, e, 8)

def bat():
    start(.3, 11, .1)
    g.MATS["bat"] = ("wood", (128, 105, 76), (80, 61, 43), {})
    p = Path([(0, 0, -11, 2.35, 2.35), (0, 0, -10.2, 2.5, 2.5), (0, 0, -9.3, 2.2, 2.2), (0, 0, -8, 1.5, 1.5), (0, 0, -5, 1.28, 1.26), (0, 0, 8, 1.3, 1.28), (0, 0, 22, 1.55, 1.52), (0, 0, 36, 2.25, 2.2),
              (0, 0, 48, 3.05, 3.0), (0, 0, 58, 3.3, 3.28), (0, 0, 69, 3.28, 3.25), (0, 0, 71.6, 2.95, 2.95), (0, 0, 73.2, 2.2, 2.2), (0, 0, 73.9, 1.1, 1.1)])
    b = sweep(p, "bat", segs=16, at=[0, .8, 1.7, 3, 4.5, 6, 12, 19, 26, 33, 40, 47, 52, 56, 60, 64, 68, 72, 76, 80, 82, 83.4, 84.6, p.L],
              bump=lambda d, a: .16 * noise.noise((math.cos(a) * 1.3, math.sin(a) * 1.3, d * .16)) if d > 40 else 0, jitter=.03)
    # a split running down from the end, opened by the nails, with torn slivers in and beside it
    cut(b, g.mesh([V(q) * .3 for q in [(-.42, -5, 76), (.42, -5, 76), (.05, -5, 51), (-.05, -5, 53), (-.3, -.2, 76), (.3, -.2, 76), (.03, -2, 51), (-.03, -2, 53)]],
                  [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], "wood_dark", bevel=0))
    cut(b, g.mesh([V(q) * .3 for q in [(3.8, -1, 76), (1.6, -3.2, 76), (3.9, -2, 63), (4.6, .5, 76)]], [(0, 1, 2), (0, 1, 3), (1, 2, 3), (0, 2, 3)], "wood_fresh", bevel=0))
    for x, z, l, t in ((.34, 57, 9, -4), (-.36, 62, 7, 5), (1.9, 66, 6.5, 14)):
        sweep([(x, -3.0, z - l / 2, .22, .12), (x * 1.05, -3.2, z, .3, .16), (x * 1.2 + t * .02, -3.75, z + l / 2, .06, .04)], "wood_fresh", segs=5)
    for z, a, L, bd in ((67, 200, 5.4, .25), (62.5, 285, 4.8, .75), (69.5, 325, 4.2, .1), (57, 160, 5.2, .5), (52.5, 250, 4.6, .15), (64, 95, 5, .9), (55, 20, 4.4, .3), (60, 40, 5.6, .12), (49, 330, 3.8, 1.1), (71, 60, 3.6, .4), (46.5, 205, 4.2, .2)):
        a = R(a); d = (math.cos(a), math.sin(a), r.uniform(-.25, .35)); q = p.surf(z + 11, a)[0]
        nail(q, d, L, bd, mat="nail"); a2 = a + P + r.uniform(-.3, .3); nailhead(p.surf(z + 11 - 1, a2)[0], (math.cos(a2), math.sin(a2), .1), r.choice((.12, .3, 1.0)))
    wrap(p, 4.6, 25, 2.3, .1, "friction", 12); wrap(p, 23.4, 27, 1.7, .12, "duct", 14, lap=.75)
    for s0 in (51.5,): coil(p, s0, s0 + 1.7, 4, .13, "nail", 5, 12, wob=.8)          # wire holding the split shut
    done("NailBat", MELEE + [("close", (-.45, -1, .4), 15, (0, 0, 62)), ("grip", (-1, -.4, .3), 16, (0, 0, 2)), MFP], 4000)

def knap(size, seed, scars=80, tris=640):
    """Flaked stone, bifacial: a lens-shaped blank with scoops struck off from the rim on both faces, ridges left between them."""
    r2 = __import__("random").Random(seed); bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=5, radius=1); a, b, c = size   # half length Y, height Z, thickness X
    for v in bm.verts:
        x, y, z = v.co; w = 1 - .28 * (y * .5 + .5); k = max(0, 1 - y * y - z * z) ** .5
        v.co = V((c * math.copysign(k ** 1.15, x) * (.72 + .38 * y if y < 0 else .72 + .1 * y), a * y, b * z * w * 1.06)) + noise.noise_vector(v.co * 1.6 + V((seed, 0, 0))) * c * .16
    for i in range(scars):
        t = r2.uniform(0, 2 * P); sd = r2.choice((-1, 1)); inn = r2.uniform(.45, .98) if i < scars * .4 else r2.uniform(.84, 1.02)
        q = V((sd * c * max(0, 1 - inn * inn) ** .5 * .62, a * math.sin(t) * inn, b * math.cos(t) * inn)); rad = r2.uniform(.8, 1.5) * b * (1 if inn < .8 else .55)
        n = V((sd * 1.0, .2 * math.sin(t), .2 * math.cos(t))).normalized(); dep = r2.uniform(.09, .22) * c; ctr = q + n * (rad - dep)
        for v in bm.verts:
            e = v.co - ctr; h = e.dot(n); w2 = rad * rad - (e - n * h).length_squared
            if w2 > 0 and h > -w2 ** .5 and h < 0 and v.co.x * sd > 0:                   # inside the scoop: down to its floor, never through to the other face
                v.co -= n * min(h + w2 ** .5, max(0, abs(v.co.x) - .045 * c))
    for v in bm.verts: v.co *= U[0]
    me = bpy.data.meshes.new("t"); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("t", me); bpy.context.scene.collection.objects.link(o)
    m = o.modifiers.new("d", "DECIMATE"); m.ratio = tris / len(me.polygons); dg = bpy.context.evaluated_depsgraph_get(); bm = bmesh.new(); bm.from_object(o, dg); bpy.data.objects.remove(o)
    return g._add(bm, "knap", (0, 0, 0), (0, 0, 0), "Y", 0, 22)

def stoneaxe():
    start(.3, 21, .1)
    p = Path([(0, 3.2, -14, 1.75, 1.9), (.1, 2.2, -11, 1.95, 2.1), (.2, .6, -5, 1.6, 1.8), (0, 0, 2, 1.55, 1.75), (-.3, .3, 12, 1.5, 1.6), (-.2, 1.4, 22, 1.65, 1.7), (.1, 1.2, 31, 2.0, 2.1), (0, .3, 37, 2.45, 2.6), (0, 0, 42, 2.5, 2.6), (.1, .1, 46.2, 2.15, 2.25)])
    kn = [(16, 2.2, .75), (33, 5.2, .9), (6, 4, .5), (44, 1.2, .5)]
    def bump(d, a): return .28 * noise.noise((math.cos(a) * 1.1, math.sin(a) * 1.1, d * .13)) + sum(h * math.exp(-((d - s) / 1.5) ** 2 - (((a - q + P) % (2 * P) - P) / .5) ** 2) for s, q, h in kn)
    h = sweep(p, "branch", 24, 12, bump=bump, dome=(.5, .6), jitter=.05)
    recolor(h, "wood_fresh", lambda c, n: c.z > 46.3 or c.z < -14)
    s = knap((9.2, 4.6, 2.5), 5); shape(s, lambda v: (v.x, v.y - 2.2, v.z + 40.5)); s.rotation_euler = (0, 0, 0)
    for t in (47, 54, 61, -46, -54, -62):
        k = t / 7 % 1 * .5 - .25; lasso([h, s], (0, -.2 + k, 40.5 - k), (1, .02, 0), (0, math.cos(R(t)), math.sin(R(t))), .26, "cord", 20, 5)
    coil(p, 49.8, 52.2, 4, .27, "cord", 6, 13); coil(p, 60.2 - 1.9, 60.2, 3, .27, "cord", 6, 13)
    q = p.surf(50.2, 2.4, .3)[0]; rope([q, q + V((-1, .3, -.6)), q + V((-1.5, .5, -2)), q + V((-1.3, .8, -3.6))], .22, "cord", 5)
    wrap(p, 6.5, 22, 2.4, .13, "leather", 13, lap=.25)
    done("StoneAxe", MELEE + [("close", (-1, -.55, .35), 11, (0, -1.5, 40)), ("top", (.7, -.5, .8), 11, (0, -1.5, 40)), MFP], 4000)

def club():
    start(.3, 31, .1)
    g.MATS["club"] = ("wood", (116, 92, 66), (62, 46, 33), {})
    p = Path([(.3, 1.2, -12, 1.7, 1.8), (.2, .8, -10, 1.95, 2.0), (0, .2, -5, 1.6, 1.65), (0, 0, 3, 1.55, 1.6), (.3, .2, 14, 1.75, 1.8), (.7, .5, 25, 2.2, 2.3), (.5, .2, 34, 2.9, 3.1), (0, -.8, 41, 3.9, 4.3), (-.2, -1.7, 47, 4.5, 4.9), (.1, -1.8, 51.5, 4.4, 4.7),
              (.4, -1.4, 54.5, 3.7, 3.9), (.5, -1.2, 56.3, 2.6, 2.7), (.5, -1.1, 57, 1.3, 1.4)])
    kn = [(54.5, 4.9, 1.5, 1.5), (59, .9, 1.4, 1.35), (50, 2.6, 1.3, 1.5), (62, 5.9, 1.3, 1.3), (56, 3.6, .9, 1.1), (47.5, .2, 1.0, 1.2), (33, .4, .6, 1.2), (26, 3.6, .6, 1.2), (63.5, 2.7, 1.3, 1.4), (65.5, 4.4, .9, 1.1), (52, 1.6, .9, 1.0)]
    def bump(d, a):
        k = min(1, max(0, (d - 16) / 25)); X, Y = math.cos(a), math.sin(a)
        f = k * (.55 * noise.noise((X * 1.4, Y * 1.4, d * .1)) + .4 * noise.noise((X * 3 + 7, Y * 3, d * .22)) - .3 * abs(math.sin(a * 2.5 + d * .05 + noise.noise((X, Y, d * .1)))) ** 6)
        for s, q, h, w in kn:
            e = (((a - q + P) % (2 * P) - P) * 4.3 / w) ** 2 + ((d - s) / w) ** 2; f += h * (math.exp(-e * .8) - .55 * math.exp(-e * 6))     # burr with a sunken eye
        return f
    c = sweep(p, "club", at=[p.L * i / 11 * .42 for i in range(11)] + [p.L * (.42 + .58 * i / 32) for i in range(33)], segs=26, bump=bump, dome=(.6, 0), jitter=.04); recolor(c, "wood_fresh", lambda c, n: c.z < -12.1)
    for d, a, L in ((40, 2.2, 2.2), (44, 5.2, 1.6)):                                 # sawn-off side branches
        q, n = p.surf(d, a); sweep([tuple(q - n * 1.5) + (1.35, 1.25), tuple(q + n * .3) + (1.0, .95), tuple(q + n * L) + (.85, .8)], "wood_dark", segs=9, side=(0, 0, 1))
    wrap(p, 4.5, 22, 2.5, .13, "leather", 13, lap=.3); coil(p, 21.4, 23.2, 3, .2, "cord", 5, 12); coil(p, 3.6, 5, 3, .2, "cord", 5, 12)
    done("WoodenClub", MELEE + [("close", (-.7, -1, .4), 14, (0, -1, 44)), ("grip", (-1, -.4, .3), 14, (0, 0, 2)), MFP], 4000)

def forged_head(secs, mat, m=6):
    """Axe head: loft along Y. secs: (y, half thickness, z low, z high, sweep) - sweep bows the edge outwards."""
    S = []
    for y, t, lo, hi, sw in secs:
        ring = []; h = (hi - lo) / 2; c = (hi + lo) / 2; e = min(.28, t * .6)
        zs = [-1 + 2 * i / (m - 1) for i in range(m)]
        for sd, seq in ((1, zs), (-1, zs[::-1])):
            for i, z in enumerate(seq):
                end = abs(z) > .99; ring.append(V((sd * (t - (e if end else 0)), y - sw * (1 - z * z), c + z * h)) * U[0])
        S.append(ring)
    return g.loft(S, mat, grain="Z", smooth=28)

def fireaxe():
    start(.28, 41, .12)
    g.MATS["axe_red"] = ("paint", (88, 28, 24), (58, 21, 19), {"rust": .52})
    p = Path([(0, 2.6, -21, 1.5, 2.5, 2.3), (0, 1.9, -18.8, 1.55, 2.75, 2.3), (0, .7, -15, 1.4, 2.25, 2.4), (0, -.3, -9, 1.3, 1.8, 2.5), (0, -.2, 0, 1.35, 1.8, 2.5), (0, .7, 12, 1.4, 1.95, 2.5), (0, 1.3, 26, 1.45, 2.1, 2.5), (0, 1.0, 40, 1.45, 2.2, 2.5), (0, .3, 52, 1.45, 2.3, 2.5), (0, 0, 60, 1.35, 2.4, 2.6), (0, 0, 68.6, 1.25, 2.35, 2.6)])
    h = sweep(p, "haft", 30, 14, dome=(.7, 0), jitter=.04, bump=lambda d, a: .1 * noise.noise((math.cos(a), math.sin(a), d * .1)))
    recolor(h, "haft_old", lambda c, n: c.z < -19 or c.z > 58)
    for w, y0 in (("wood_fresh", 0),): box((0, .1, 68.2), (.35, 3.6, 1), w, bev=.04)              # wedge in the eye
    rod((0, -.6, 68.5), .42, .5, "forged", "Z", 10)
    k = forged_head([(7.2, 1.75, 60.6, 67.0, 0), (6.7, 1.95, 60.3, 67.3, 0), (4.6, 1.8, 60.5, 67.2, 0), (3.2, 2.2, 60.0, 67.6, 0), (0, 2.5, 59.6, 67.9, 0), (-3.0, 2.15, 60.0, 67.8, 0), (-5.6, 1.45, 60.0, 68.1, .1), (-9, 1.0, 58.9, 68.8, .5), (-12, .72, 57.4, 69.6, 1.1), (-13.6, .56, 56.7, 70.0, 1.5), (-15.6, .04, 56.1, 70.3, 1.9)], "axe_red", 7)
    recolor(k, "ground", lambda c, n: c.y < -13.8 - 1.3 * (1 - ((c.z - 63.3) / 7) ** 2)); recolor(k, "forged", lambda c, n: c.y > 6.6)
    wrap(p, 58, 72, 4.6, .13, "duct", 14, lap=.6)
    wrap(p, 10.5, 27, 2.4, .11, "friction", 14)
    done("FireAxe", MELEE + [("close", (-1, -.75, .4), 13, (0, -3, 63)), ("poll", (-.6, 1, .5), 12, (0, 0, 63)), MFP], 4000)

def hammer():
    start(.45, 51, .09)
    p = Path([(0, .2, -10.5, 1.35, 1.75, 2.4), (0, .2, -8.8, 1.5, 1.95, 2.4), (0, 0, -4, 1.35, 1.75, 2.4), (0, 0, 2, 1.25, 1.6, 2.4), (0, 0, 8, 1.0, 1.3, 2.4), (0, 0, 14, .95, 1.2, 2.4), (0, 0, 17.5, 1.05, 1.35, 2.6), (0, 0, 21.95, 1.0, 1.3, 2.6)])
    h = sweep(p, "haft", 20, 14, dome=(.35, 0), jitter=.03); recolor(h, "haft_old", lambda c, n: c.z < -9.6)
    # head: round face, octagonal neck, cheeks round the eye, then two claws sweeping back and down
    st = lambda y, a, b, z=20, p=2: (0, y, z, a, b, p)
    sweep([st(-6.6, 1.2, 1.2), st(-6.5, 1.32, 1.32), st(-6.35, 1.42, 1.42), st(-5.3, 1.45, 1.45), st(-5.1, 1.35, 1.35), st(-4.85, 1.02, 1.02)], "ground", segs=20, smooth=30, grain="X")
    q = sweep([(0, y, z, a, b, -c) for y, a, b, c, z in ((-4.95, .98, .98, .56, 20), (-3.0, .92, .95, .54, 20), (-2.3, 1.0, 1.1, .5, 20.02), (-1.9, 1.32, 1.42, .35, 20.0), (-1.5, 1.42, 1.62, .3, 19.95), (1.4, 1.42, 1.66, .3, 19.95), (2.0, 1.4, 1.5, .3, 20.1), (2.7, 1.42, 1.15, .3, 20.35), (3.2, 1.45, .92, .25, 20.45))], "forged", smooth=30, grain="Y")
    for sd in (1, -1):
        c = [(3.0, 20.44, .72, .72, .92), (3.7, 20.4, .78, .66, .82), (4.8, 20.1, .92, .6, .68), (6.0, 19.45, 1.05, .55, .53), (7.1, 18.45, 1.16, .5, .38), (7.95, 17.2, 1.24, .46, .22), (8.4, 16.2, 1.28, .43, .07)]
        sweep([(sd * x, y, z, w, h2, -min(.14, h2 * .6)) for y, z, x, w, h2 in c], "forged", smooth=34, grain="Y")
    box((0, 0, 21.55), (.26, 1.9, .9), "wood_fresh", bev=.03); box((.05, .1, 21.56), (1.3, .2, .9), "forged", (0, 0, 9), .03)
    wrap(p, 1.2, 13, 1.9, .09, "friction", 13)
    done("ClawHammer", MELEE + [("close", (-1, -.8, .5), 8.5, (0, .8, 19.5)), ("claw", (-.6, 1, .65), 8.5, (0, .8, 19.5)), ("fp", (13, 42, 24), (4, -10, 12), 26)], 3500)

def sledge():
    start(.28, 61, .15)
    p = Path([(0, 0, -24, 1.6, 1.9, 2.3), (0, 0, -22, 1.75, 2.1, 2.3), (0, .1, -14, 1.5, 1.8, 2.3), (.1, .1, 0, 1.45, 1.75, 2.3), (.1, -.1, 18, 1.5, 1.85, 2.3), (0, 0, 36, 1.65, 2.1, 2.3), (0, 0, 48, 1.75, 2.3, 2.4), (0, 0, 56.6, 1.7, 2.25, 2.5)])
    h = sweep(p, "haft_old", 26, 14, dome=(.6, 0), jitter=.05, bump=lambda d, a: .13 * noise.noise((math.cos(a), math.sin(a), d * .12)))
    k = sweep([(0, y, 53, a, a * 1.02, -c) for y, a, c in ((-9.4, 2.55, .95), (-9.1, 3.05, 1.1), (-8.3, 3.42, 1.25), (-7.4, 3.3, 1.2), (-6.6, 3.0, 1.1), (-6.0, 2.95, 1.0), (-3, 3.0, .85), (0, 3.15, .8), (3, 3.0, .85), (6.0, 2.95, 1.0), (6.6, 3.0, 1.1), (7.5, 3.25, 1.2), (8.4, 3.36, 1.25), (9.0, 3.0, 1.1), (9.3, 2.5, .95))], "forged", smooth=26, grain="Y")
    def beat(v):                                                                  # mushroomed, chipped striking faces
        f = max(0, abs(v.y) - 6.8) / 2.6; q = noise.noise_vector(v * .55); return V((v.x * (1 + .11 * f * q.x), v.y - math.copysign(max(0, q.z) * .6 * f, v.y), 53 + (v.z - 53) * (1 + .11 * f * q.y)))
    shape(k, beat); recolor(k, "ground", lambda c, n: abs(n.y) > .8)
    g.MATS["sl_paint"] = ("paint", (142, 104, 38), (104, 76, 30), {"rust": .58}); recolor(k, "sl_paint", lambda c, n: abs(c.y) < 5.9)
    box((0, 0, 56.2), (.4, 3.4, 1), "wood_fresh", bev=.04); box((.1, -.5, 56.21), (2.0, .3, 1), "forged", (0, 0, 14), .04)
    wrap(p, 66, 74.2, 3.6, .14, "duct", 14, lap=.55)
    wrap(p, 13, 33, 2.6, .12, "leather", 14, lap=.3); coil(p, 32.6, 34, 3, .16, "cord", 5, 13); coil(p, 12, 13.2, 3, .16, "cord", 5, 13)
    done("Sledgehammer", MELEE + [("close", (-1, -.8, .5), 14, (0, 0, 52)), MFP], 4000)

def blade(st, mat, edge_mat, bev=.55, grind=None):
    """Knife blade up +Z. st: (z, spine y, edge y, spine half-thickness). Flat grind line at `bev` of the width, honed edge in edge_mat."""
    S = []
    for z, s, e, t in st:
        w = s - e; ring = [(t * .7, s), (t, s - w * .06), (t, s - w * (1 - bev) * .8), (t * .3, e + w * .09), (.0, e), (-t * .3, e + w * .09), (-t, s - w * (1 - bev) * .8), (-t, s - w * .06), (-t * .7, s)]
        S.append([V((x + 1e-4 * i, y, z)) * U[0] for i, (x, y) in enumerate(ring)])
    b = g.loft(S, mat, grain="Z", smooth=2.5); near = lambda c: min(st, key=lambda q: abs(q[0] - c.z))
    if grind: recolor(b, grind, lambda c, n: c.y < near(c)[1] - (near(c)[1] - near(c)[2]) * ((1 - bev) * .8 + .08))
    def edge(c, n):
        s0 = near(c); return c.y < s0[2] + (s0[1] - s0[2]) * .1 and abs(n.z) < .9
    return recolor(b, edge_mat, edge)

def clean_steel():
    """The knife and the machete carry no rust or stains at all."""
    g.MATS["forged_clean"] = ("metal", (82, 82, 82), (52, 52, 53), {"rust": 0, "rough": .55})
    g.MATS["nail_clean"] = ("metal", (112, 110, 106), (76, 75, 73), {"rust": 0, "rough": .5})
    g.MATS["ground"] = ("metal", (158, 157, 153), (108, 107, 104), {"rust": 0, "rough": .36})

def knife():
    start(.5, 71, .07)
    g.MATS["kblade"] = ("metal", (104, 104, 102), (66, 66, 66), {"rust": 0, "rough": .42})
    g.MATS["kgrind"] = ("metal", (138, 137, 134), (98, 98, 96), {"rust": 0, "rough": .36})
    clean_steel(); b = blade([(5.6, 1.5, -1.5, .27), (6.4, 1.5, -1.72, .27), (9, 1.52, -1.85, .27), (13, 1.55, -2.0, .26), (15.8, 1.55, -2.0, .25), (16.6, 1.38, -1.96, .24), (18.2, .85, -1.8, .21), (20, .38, -1.42, .17), (21.4, .1, -.85, .12), (22.5, -.1, -.2, .04)], "kblade", "ground", grind="kgrind")
    for sd in (1, -1): cut(b, plate([(1.1, 7.6, .2), (.6, 7.6, .2), (.6, 15.2, .2), (1.1, 15.2, .2)], .16, "kblade", sd * .27, 0), smooth=2.5)       # fuller
    cut(b, *[box((0, 1.62, z), (1, .5, .28), "kblade", (25, 0, 0), 0) for z in (6.2, 6.75, 7.3, 7.85)], smooth=2.5)                                     # thumb serrations
    # guard: bent and scarred bar
    gd = slab([(-.55, -2.6, .3), (.55, -2.6, .3), (.7, -1.2, .3), (.7, 1.4, .3), (.5, 2.3, .3), (-.5, 2.3, .3), (-.7, 1.4, .3), (-.7, -1.2, .3)], 5.0, 5.65, "forged_clean", .12); shape(gd, lambda v: (v.x, v.y, v.z + .035 * v.y * v.y * (1 if v.y < 0 else .3)))
    hp = Path([(0, .25, -6.2, .95, 1.45, 2.3), (0, .2, -5.2, 1.15, 1.6, 2.3), (0, .05, -3.2, 1.2, 1.42, 2.2), (0, -.05, -1, 1.32, 1.55, 2.2), (0, .05, 1.2, 1.28, 1.6, 2.2), (0, .1, 3.2, 1.08, 1.32, 2.3), (0, 0, 5.1, 1.1, 1.5, 2.4)]); sweep([(a, b, c, .27, d + .04, -.06) for a, b, c, _, d, _ in hp.st], "forged_clean", 16)      # full tang between the scales
    for sd in (1, -1):
        o = sweep(hp, "haft", 16, 18, jitter=.02); cut(o, box((-sd * 1.5, 0, 0), (3.5, 6, 20), "haft", bev=0))
    for z, y in ((-4.7, .2), (.1, 0), (3.9, .05)): rod((0, y, z), .3, {-4.7: 2.34, .1: 2.68, 3.9: 2.2}[z], "nail_clean", "X", 12, .05)
    pm = slab([(-1.0, -1.35, .5), (1.0, -1.35, .5), (1.05, 1.85, .5), (-1.05, 1.85, .5)], -7.3, -6.1, "forged_clean", .16)
    cut(pm, rod((0, .9, -6.75), .28, 6, "hole", "X", 10, .01))
    rope([(1.05, .9, -6.75), (.3, .9, -6.75), (-1.0, .95, -6.75), (-1.5, 1.2, -7.6), (-1.2, 1.5, -9), (-.6, 1.5, -10.6), (-.8, 1.3, -11.6)], .17, "cord", 6); rope([(.6, .9, -6.75), (1.35, 1.0, -6.9), (1.3, 1.3, -8.2), (.3, 1.55, -9.4), (-.3, 1.7, -10.4), (.1, 1.9, -12)], .17, "cord", 6)
    wrap(Path([(0, 0, 3.2, 1.12, 1.36, 2.3), (0, 0, 4.9, 1.1, 1.46, 2.4)]), .0, 1.6, .9, .06, "duct", 14, lap=.7)
    done("HuntingKnife", MELEE + [("close", (-1, -.6, .3), 7, (0, 0, 7)), ("grip", (-1, .5, .3), 7, (0, 0, -2)), ("fp", (10, 32, 18), (3, -8, 7), 28)], 3000)

def machete():
    start(.35, 81, .08)
    g.MATS["mblade"] = ("metal", (84, 83, 81), (52, 52, 52), {"rust": 0, "rough": .5})
    g.MATS["mgrind"] = ("metal", (112, 110, 106), (76, 75, 73), {"rust": 0, "rough": .45})
    clean_steel(); b = blade([(6.2, 1.6, -1.5, .17), (8, 1.65, -1.75, .17), (16, 1.75, -2.2, .16), (26, 1.8, -2.75, .15), (34, 1.7, -3.35, .15), (39, 1.2, -3.6, .14), (42, .35, -3.45, .12), (44.3, -.75, -2.9, .1), (45.4, -1.7, -2.4, .05)], "mblade", "ground", .35, grind="mgrind")
    # nicks in the edge, notches in the spine
    cut(b, *[lat((0, y, z), [(q, -1), (q, 1)], "ground", "X", 7) for y, z, q in ((-2.62, 21.5, .34), (-2.78, 23.4, .22), (-3.5, 33, .3), (-2.25, 14, .2), (-3.62, 36.4, .24))], smooth=2.5)
    cut(b, *[plate([(1.35, z), (2.6, z - .75), (2.6, z + .15)], 1, "ground", bev=0) for z in (28, 29.4, 30.8, 32.2, 33.6)], smooth=2.5)
    shape(b, lambda v: (v.x + .25 * math.sin(v.z * .09), v.y, v.z))
    hp = Path([(0, 1.0, -6.8, 1.3, 1.9, 2.8), (0, .6, -5.6, 1.4, 1.95, 2.8), (0, .1, -3, 1.3, 1.6, 2.8), (0, 0, 1, 1.4, 1.75, 2.8), (0, .1, 4.6, 1.25, 1.65, 2.8), (0, 0, 6.6, 1.3, 1.9, 2.8)])
    o = sweep(hp, "haft_old", 16, 16, jitter=.03); cut(o, box((.0, 0, -6), (.42, 12, 5), "hole", bev=0))
    sweep([(0, 1.0, -6.7, .19, 1.7, -.05), (0, .5, -4, .19, 1.6, -.05), (0, .1, -3, .19, 1.5, -.05)], "forged_clean")
    wrap(hp, 3.4, 12.6, 1.9, .1, "friction", 13); coil(hp, 12, 13, 3, .13, "nail_clean", 5, 13)
    for z, y in ((-5.0, .5), (5.6, .05)): rod((0, y, z), .38, 2.9, "nail_clean", "X", 11, .07)
    done("Machete", MELEE + [("close", (-1, -.6, .3), 9, (0, 0, 7)), ("tip", (-1, -.6, .3), 9, (0, -1, 36)), ("fp", (13, 42, 24), (5, -20, 16), 25)], 3000)

def crowbar():
    start(.3, 91, .12)
    g.MATS["cb_paint"] = ("paint", (50, 60, 70), (34, 41, 49), {"rust": .54})
    b = 1.05; pts = [(0, -1.9, -27.2, 1.75, .14), (0, -1.5, -25.4, 1.68, .42), (0, -.95, -22.6, 1.4, .8), (0, -.35, -19.6, 1.12, 1.0), (0, 0, -16, b, b), (0, .05, -6, b, b), (.1, 0, 8, b, b), (.05, -.1, 24, b, b), (0, 0, 35, b, b)]
    for i in range(1, 17): a = R(i * 11); pts.append((0, -4.6 + 4.6 * math.cos(a), 35 + 4.9 * math.sin(a), b + max(0, i - 10) * .06, b - max(0, i - 10) * .06))
    y, z = pts[-1][1:3]; pts += [(0, y - .15, z - 1.6, 1.62, .52), (0, y - .75, z - 3.4, 1.8, .3), (0, y - 1.7, z - 5.2, 1.88, .09)]
    p = Path(pts); at = [d for i, d in enumerate(p.d)]
    c = sweep(p, "cb_paint", at=at, segs=6, ph=P / 6, smooth=25)
    recolor(c, "ground", lambda c, n: c.z < -25.4 or (c.y < y - .7))
    cut(c, g.mesh([V(q) * U[0] for q in [(-.12, y + 1.5, z - 1.6), (.12, y + 1.5, z - 1.6), (.75, y + 1, z - 7), (-.75, y + 1, z - 7), (-.12, y - 4, z - 1.6), (.12, y - 4, z - 1.6), (.75, y - 4.6, z - 7), (-.75, y - 4.6, z - 7)]],
        [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], "ground", bevel=0), smooth=25)
    wrap(p, 21, 38, 2.4, .11, "friction", 12); wrap(p, 37, 40, 2, .1, "duct", 12, lap=.7)
    done("Crowbar", MELEE + [("close", (-1, -.8, .35), 9, (0, -5, 36)), ("tip", (-.4, -1, .3), 8, (0, -1, -22)), MFP], 2500)

if __name__ == "__main__": main({"NailBat": bat, "StoneAxe": stoneaxe, "WoodenClub": club, "FireAxe": fireaxe, "ClawHammer": hammer, "Sledgehammer": sledge, "HuntingKnife": knife, "Machete": machete, "Crowbar": crowbar})
