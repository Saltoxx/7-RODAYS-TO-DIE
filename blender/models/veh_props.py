"""Street props.  -- [--preview] Name Name ...  (no names = all)"""
import sys, os, math; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from veh_lib import *
r = g.rng; ARGS = sys.argv[sys.argv.index("--") + 1:]; PRE = "--preview" in ARGS; WANT = [a for a in ARGS if a[0] != "-"]
W3 = [("front", (.75, -1, .42), 1.05, None), ("back", (-.8, 1, .5), 1.05, None), ("close", (.4, -1, .3), .5, None)]
PROPS = {}
def prop(tris=2000, tex=1024, seed=5, views=None, mud=.6):
    def d(f): PROPS[f.__name__] = (f, tris, tex, seed, views or W3, mud); return f
    return d
def rock(loc, rad, mat="concrete", seed=1, sub=2, sq=(1, 1, 1)):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
    for v in bm.verts: v.co = Vector(loc) + Vector([c * s * rad * (1 + .32 * noise.noise(v.co * 1.7 + Vector((seed * 7.1, 0, 0)))) for c, s in zip(v.co, sq)])
    return bm
def bag(loc, rad, rot=0, seed=0, mat="binbag", sq=.8):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=3 if rad > 2 else 2, radius=1); sd = Vector((seed * 3.3, 1.7, 0))
    for v in bm.verts:
        p = v.co.copy(); a = math.atan2(p.y, p.x); t = max(0, p.z)
        k = 1 + .22 * noise.noise(p * 1.4 + sd) + .07 * math.sin(a * 7 + seed) * t - .16 * t ** 3
        p *= k; p.z = p.z * sq + (.35 * max(0, p.z - .75) if p.z > .75 else 0); p.z = max(p.z, -.55 * sq); v.co = p * rad
    z = max(v.co.z for v in bm.verts); o = g._add(bm, mat, (loc[0], loc[1], loc[2] + .55 * sq * rad), (0, 0, rot), "Z", 0, 70)
    n = g.lathe((loc[0], loc[1], loc[2] + .55 * sq * rad + z - .05), [(.13, 0), (.07, .1), (.13, .24), (.2, .36), (.09, .33)], mat, 7, (14, -18, rot), smooth=70, jitter=.05); return [o, n]
def binbag_mat():
    def fn(G, c, rg, m, h):
        v = G.attr("gco"); w = G.n("ShaderNodeTexNoise", {"Vector": G.scale(v, (.3, 1.5, 1.5)), "Scale": 1.7, "Detail": 2.5, "Roughness": .5, "Distortion": .7}); w = G.m("ABSOLUTE", G.m("SUBTRACT", w, .5))
        c = G.mix(G.rng(G.noise(v, 1.4, 7, .7), .54, .8, 0, .6), c, (74, 66, 54)); return G.mix(G.rng(w, 0, .02, .3, 0), c, (62, 62, 62)), rg, m, G.m("MULTIPLY", G.rng(w, 0, .14), -4.0)
    extend("binbag", ("plain", (36, 36, 37), (22, 22, 23), {"rough": .42}), fn)
def cardboard(): g.MATS["card"] = ("plain", (112, 92, 70), (80, 64, 48), {"rough": .95}); g.MATS["paper"] = ("plain", (150, 144, 128), (112, 104, 90), {"rough": .95})
def carton(loc, size, rot, sq=0):
    o = g.box(loc, size, "card", rot, bevel=.02, cuts=2, jitter=.09); x, y, z = size
    M = o.matrix_world
    for s, a in ((1, 38), (-1, 12)): f = g.box((0, 0, 0), (x * .96, y * .5, .03), "card", bevel=0); f.matrix_world = M @ Matrix.Translation((0, s * y * .5, z * .5)) @ Euler((math.radians(s * a), 0, 0)).to_matrix().to_4x4() @ Matrix.Translation((0, s * y * .24, 0))
def tyre(loc, rot=(0, 0, 0), k=1.0, segs=16):
    pr = [(-.27, .6), (-.38, .8), (-.35, .98), (-.25, 1.065), (.25, 1.065), (.35, .98), (.38, .8), (.27, .6), (.22, .62), (.27, .9), (-.27, .9), (-.22, .62)]
    o = revolve(pr, segs, "tyre"); o.matrix_world = Matrix.Translation(loc) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4() @ Euler((0, math.pi / 2, 0)).to_matrix().to_4x4() @ Matrix.Scale(k, 4); return o

@prop(1900, seed=3)
def RoadBarrier():
    half = [(1.0, 0), (1.0, .28), (.8, .52), (.46, .98), (.38, 1.6), (.31, 2.2), (.27, 2.62), (.2, 2.7)]; prof = half + [(-y, z) for y, z in half[::-1]]
    b = loftbm([[(x, y, z) for y, z in prof] for x in [-5 + i * 10 / 13 for i in range(14)]])
    for x in (-2.6, 2.6): b = boo(b, ext(rect(x - .45, x + .45, -.5, .3), -3, 3, "Y"), m=0)               # lifting slots
    for l, q, s, sq in (((4.95, -.35, 2.75), .62, 1, (1.2, .8, .9)), ((-4.9, .9, .1), .55, 2, (.9, .8, .8)), ((-1.2, -.35, 2.78), .4, 3, (1.9, .7, .62)), ((.9, -1.05, .22), .36, 4, (2.1, .6, .7)), ((1.9, .4, 2.75), .3, 6, (1.5, .9, .8)), ((-4.95, -.3, 2.7), .34, 7, (1, 1, 1)), ((3.6, -1.0, .3), .24, 9, (1.6, .8, .9))): b = boo(b, rock(l, q, seed=s, sq=sq), m=1)
    for x in (-5, 5): b = boo(b, ext(rect(x - .14, x + .14, .3, 2.0), -.16, .16, "Y"), m=0)                    # joint key
    emit(b, "concrete", "concrete_core", smooth=30, grain="X")
    for y, z0 in ((-.1, 2.35), (.12, 2.2)): g.tube([(4.0, y, z0), (4.6, y, z0), (4.95, y * 1.4, z0 + .08), (5.18, y * 2.4, z0 + .26)], .045, "rust", 6)
    g.tube([(4.75, -.1, 1.9), (4.74, -.12, 2.3), (4.8, -.2, 2.62)], .04, "rust", 6)
    for l, q, s in (((5.35, -.75, .1), .2, 11), ((4.7, -1.35, .08), .15, 12), ((5.6, .1, .06), .11, 13), ((1.3, -1.5, .07), .14, 14)): emit(rock(l, q, seed=s, sub=1), "concrete_core", smooth=20)
g.MATS["concrete_core"] = ("stone", (118, 110, 98), (78, 72, 64), {"cracks": .2})

def stripes(name, a, b, k=.62):
    def fn(G, c, rg, m, h):
        p = sep(G, G.attr("rest")); v = G.attr("gco"); t = G.rng(G.m("ABSOLUTE", G.m("SUBTRACT", G.m("FRACT", G.m("ADD", G.m("MULTIPLY", G.m("ADD", p[0], p[2]), k), 20.0)), .5)), .242, .258)
        wear = G.rng(G.m("MULTIPLY_ADD", G.noise(v, 2.6, 9, .7), .6, G.m("MULTIPLY", G.noise(G.scale(v, (.8, 14, 14)), 1.0, 5, .7), .4)), .52, .56)
        pc = G.mix(G.rng(G.noise(v, 1.2, 6), .4, .65), G.mix(t, a, b), (124, 108, 88)); pc = G.mix(G.m("MULTIPLY", G.m("SUBTRACT", 1.0, t), 0.0), pc, a)
        return G.mix(G.m("SUBTRACT", 1.0, wear), c, pc), G.m("SUBTRACT", rg, G.m("MULTIPLY", G.m("SUBTRACT", 1.0, wear), .15)), m, G.m("MULTIPLY_ADD", G.m("SUBTRACT", 1.0, wear), .5, h)
    extend(name, ("wood", (118, 106, 88), (68, 58, 47), {}), fn)
@prop(1500, seed=8)
def SawhorseBlock():
    stripes("stripe", (178, 170, 152), (134, 66, 40))
    bo = [rest(g.plank((.1, -.43, 3.25), (8.2, .17, .95), "stripe", (-20, 1.5, 0))), rest(g.plank((-1.55, -.9, 1.95), (4.9, .17, .85), "stripe", (-20, -2.5, 0), chip=.3)), rest(g.plank((3.1, -1.05, 1.55), (2.3, .16, .8), "stripe", (-20, 17, 0), chip=.45))]
    for x in (-3.3, 3.2):                                                                          # A-frames
        for s in (1, -1): g.plank((x + r.uniform(-.05, .05), s * .72, 1.85), (.42, .19, 3.95), "wood_old", (s * 20, r.uniform(-3, 3), 0), chip=.08)
        g.plank((x + .2, 0, 1.0), (.17, 2.3, .4), "wood_old", (r.uniform(-4, 4), 0, 0)); g.plank((x - .16, 0, 3.2), (.17, .9, .5), "wood_old")
    g.plank((0, .28, 3.1), (7.0, .2, .42), "wood_old", (0, -1, 0))
    for x, z in ((-3.35, 3.45), (-3.2, 3.15), (3.15, 3.5), (3.3, 3.2), (-3.4, 2.1), (-3.2, 1.8)): g.cyl((x, -.53 + (z - 3.25) * .36 if z > 3 else -1.0 + (z - 1.95) * .36, z), .07, .12, "rust", 6, (70, 0, 0), bevel=0)
    # battery flasher, lens cracked and tipped over
    q = [g.box((-2.35, -.1, 4.05), (.62, .34, .55), "paint_yellow", bevel=.05), g.cyl((-2.35, -.1, 4.68), .36, .3, "black_trim", 14, (90, 0, 0), bevel=.03), g.lathe((-2.35, -.24, 4.68), [(.3, 0), (.29, .06), (.18, .12), (0, .14)], "lens_amber", 14, (90, 0, 0), smooth=60)]
    pose(q, (0, -.22, 0), (4, 13, -6), (-2.35, 0, 3.8))
    ground(g.pieces, .01)

@prop(2500, seed=9, mud=.4)
def ChainLinkFence():
    H = 6.9; hole = lambda x, z: ((x - 2.7) / 1.35) ** 2 + ((z - 1.5) / 1.75) ** 2 < 1
    def Y(x, z):                                                                                   # pushed-in belly, sag from the rail
        return .85 * math.exp(-((x + 2.6) / 1.7) ** 2 - ((z - 3.0) / 2.0) ** 2) + .1 * math.sin(x * 1.3 + z) + .5 * math.exp(-((x - 2.7) / 1.8) ** 2 - ((z - .9) / 1.7) ** 2)
    top_ = lambda x: H - .12 - .55 * math.exp(-((x + 2.6) / 1.6) ** 2)
    A = 11.76 / 22                                                                                 # real weave: every wire zigzags up and hooks its neighbour
    for w in range(22):
        run = []
        for i in range(14):
            x = -5.88 + A * (w + i % 2 if w % 2 == 0 else w + 1 - i % 2); z = min(.1 + i * A, top_(x) + .02); ok = not hole(x, z)
            if ok and (not run or z - run[-1][2] > .05): run.append((x, Y(x, z) + (.03 if x > -5.88 + A * (w + .5) else -.03), z))
            if (not ok or i == 13) and run:
                if not ok: run.append((run[-1][0] + r.uniform(-.2, .2), run[-1][1] - r.uniform(.1, .3), run[-1][2] + r.uniform(.05, .25)))
                if len(run) > 1: g.tube(run, .034, "galv", 3)
                run = []
    for x, h, a in ((-5.9, 7.2, 1.0), (0, 7.05, -2.5), (5.9, 7.2, .6)):
        g.cyl((x, .1, h / 2), .15 if x else .12, h, "galv", 9, (a, -a * .6, 0), bevel=0); g.lathe((x + math.sin(math.radians(-a * .6)) * h * .5, .1 - math.sin(math.radians(a)) * h / 2, h - .06), [(.18, 0), (.18, .1), (.1, .2), (0, .24)], "galv", 9)
        g.lathe((x, .12, 0), [(.5, 0), (.42, .12), (.22, .2)], "concrete", 9, jitter=.06)
    g.tube([(-5.9, .05, H), (-4.2, .1, H - .14), (-2.6, .22, H - .6), (-1.2, .15, H - .2), (0, .1, H), (3, .05, H + .02), (5.9, .1, H)], .085, "galv", 6)
    for x in (-5.72, 5.72): g.box((x, .04, 3.45), (.09, .04, 6.6), "galv", bevel=0)                  # tension bars
    for x in (-5.9, 5.9):
        for z in (.8, 2.6, 4.4, 6.2): g.lathe((x, .1, z), [(.17, -.05), (.17, .05)], "steel", 7)
    g.tube([(-5.9, 0, .15), (-2.5, .12, .1), (0, 0, .16), (1.3, .2, .1)], .03, "galv", 3)
g.MATS["galv"] = ("metal", (128, 130, 130), (88, 90, 92), {"rust": .5, "rough": .6})

@prop(2000, seed=12, views=[("front", (.75, -1, .1), 1.25, None), ("back", (-.8, 1, .25), 1.25, None), ("close", (.5, -1, .1), .3, (0, 0, 24)), ("base", (.6, -1, .3), .25, (0, 0, 3))])
def UtilityPole():
    H = 27; n = 14
    up = [g.lathe((0, 0, 0), [(.52 - .2 * i / n + .02 * math.sin(i * 2.2), H * i / n) for i in range(n + 1)] + [(.18, H + .12)], "pole", 11, smooth=50, jitter=.1)]
    for z, L, a in ((25.4, 8.4, 5), (22.9, 5.6, -3)):
        up.append(g.plank((0, -.42, z), (L, .36, .46), "wood_old", (0, a, 0), warp=.1, chip=.1)); m = Matrix.Rotation(math.radians(a), 3, "Y")
        for s in (1, -1):
            if z < 24 and s > 0: continue
            up.append(g.tube([Vector((0, -.64, z)) + m @ Vector((s * L * .27, 0, -.1)), (0, -.45, z - 1.7)], .06, "steel", 4))
        up.append(g.cyl((0, -.35, z), .08, 1.1, "rust", 6, (90, 0, 0), bevel=0))
        for x in ([-3.8, -2.3, 2.3, 3.8] if z > 24 else [-2.4, 2.4]):
            if x == 2.3: continue
            p = Vector((0, -.42, z)) + m @ Vector((x, 0, .2)); up.append(g.cyl(p + Vector((0, 0, .12)), .05, .4, "rust", 5, bevel=0))
            up.append(g.lathe(p + Vector((0, 0, .2)), [(.12, 0), (.24, .05), (.2, .16), (.12, .2), (.2, .24), (.17, .36), (.06, .52)], "ceramic", 7, (0, a, 0), smooth=50))
    # transformer can on brackets
    up += [g.lathe((.98, .1, 18.6), [(.5, -.1), (.68, 0), (.7, 1.0), (.68, 2.3), (.76, 2.36), (.74, 2.5), (.4, 2.66), (0, 2.7)], "paint_grey", 14, jitter=.03, smooth=40), g.box((.36, .05, 19.1), (.5, .5, .16), "steel"), g.box((.36, .05, 20.4), (.5, .5, .16), "steel")]
    for y in (-.25, .3): up.append(g.lathe((1.0, y, 21.1), [(.07, 0), (.15, .1), (.08, .17), (.15, .25), (.08, .32), (.05, .5)], "ceramic", 7))
    for i in range(6): z = 7 + i * 1.6; s = -1 if i % 2 else 1; up.append(g.tube([(s * .3, 0, z), (s * .8, 0, z), (s * .82, 0, z + .16)], .045, "rust", 4))
    # dead lines: one hanging to the ground and coiled there, one stub, one drooped drop wire
    up.append(g.tube([(-3.75, -.42, 26.25), (-3.95, -.6, 24), (-3.6, -.9, 18), (-3.1, -1.2, 10), (-2.7, -1.5, 4), (-2.4, -1.9, .9), (-1.7, -2.6, .1), (-.5, -3.0, .08), (.7, -2.5, .1), (.9, -1.7, .12), (.1, -1.4, .1), (-.9, -1.9, .16), (-.4, -2.6, .22), (.8, -3.1, .1), (1.6, -3.7, .06)], .055, "cable", 4))
    up.append(g.tube([(-2.25, -.42, 26.1), (-2.6, -.7, 25.6), (-2.7, -1.0, 24.2), (-2.5, -1.1, 23)], .05, "cable", 4)); up.append(g.tube([(3.75, -.42, 25.5), (2.9, -.2, 23.2), (1.8, -.1, 21.9), (1.0, -.25, 21.6)], .05, "cable", 4)); up.append(g.tube([(-2.4, -.42, 23.5), (-1.5, .1, 21.5), (0, .55, 20.6), (1.0, .3, 21.6)], .05, "cable", 4))
    g.box((.02, -.5, 5.4), (.4, .06, .55), "steel", (2, 0, 3), bevel=0)
    body = list(g.pieces); pose(body, (0, 0, 0), (3.2, -4.2, 0)); ground(body, .02)
    g.lathe((0, 0, 0), [(1.3, 0), (1.05, .2), (.6, .34)], "soil", 11, jitter=.22, smooth=60)
g.MATS["pole"] = ("bark", (92, 78, 62), (52, 43, 35), {}); g.MATS["ceramic"] = ("plain", (78, 46, 32), (52, 30, 22), {"rough": .3}); g.MATS["cable"] = ("plain", (36, 35, 34), (24, 23, 23), {"rough": .7}); g.MATS["soil"] = ("stone", (86, 72, 54), (58, 48, 36), {"cracks": 0})

@prop(900, seed=4, views=[("front", (.4, -1, .12), 1.15, None), ("back", (-.6, 1, .25), 1.15, None), ("close", (.25, -1, .05), .36, (0, 0, 6.6))])
def StopSign():
    m = Mask("stop", -1.6, 1.6, -1.6, 1.6, 320); R8 = lambda q: [(q * math.cos(math.pi / 8 + i * math.pi / 4), q * math.sin(math.pi / 8 + i * math.pi / 4)) for i in range(8)]
    m.line(R8(1.36), .05, 1, 1, True); w = .068; h = .42; a = lambda cx, cy, rx, ry, d0, d1: [(cx + rx * math.cos(math.radians(d0 + (d1 - d0) * i / 10)), cy + ry * math.sin(math.radians(d0 + (d1 - d0) * i / 10))) for i in range(11)]
    m.line(a(-.76, .2, .17, .22, 20, 250) + a(-.76, -.2, .17, .22, 70, -160), w, 1); m.line([(-.5, h), (-.08, h)], w, 1); m.line([(-.29, h), (-.29, -.6)], w, 1)
    m.line(a(.2, 0, .19, h, 0, 360), w, 1); m.line([(.6, -.6), (.6, h), (.78, h)] + a(.8, .2, .17, .22, 85, -85) + [(.6, -.02)], w, 1)
    m.d[..., 1][(np.abs(m.v) > .455) & (np.abs(m.u) < 1.0) & (np.abs(m.v) < .69)] = 0
    for x, y, q in ((.5, .75, .055), (-.95, -.62, .05), (-.15, -.82, .06), (.98, .18, .05)): m.line([(x, y), (x + .001, y)], q, 0); m.blob(x, y, .16, .16, .8, 2)
    m.line([(0, .98), (.001, .98)], .06, 2); m.line([(0, -.98), (.001, -.98)], .06, 2)
    def fn(G, c, rg, me, h_):
        n = sep(G, G.nt.nodes.new("ShaderNodeNewGeometry").outputs["Normal"]); p = sep(G, G.attr("rest")); s = m.node(G, p[0], p[2]); v = G.attr("gco"); fr = G.rng(p[1], -.005, .0, 1, 0)
        wear = G.rng(G.noise(v, 2.2, 9, .72), .56, .6); c2 = G.mix(s[1], c, (168, 162, 146)); c2 = G.mix(G.rng(G.noise(v, 1.3, 7, .7), .42, .7, 0, .5), c2, (150, 118, 100)); rm = G.rng(G.m("ADD", G.noise(v, 2.8, 9, .72), G.m("MULTIPLY", s[2], .22)), .6, .64)
        c2 = G.mix(rm, c2, rustcol(G)); bk = G.mix(rm, (112, 112, 110), rustcol(G)); c2 = G.mix(fr, bk, c2)
        return G.mix(s[0], c2, (10, 10, 10)), G.n("ShaderNodeMix", {0: rm, 2: .55, 3: .92}), G.m("MULTIPLY", me, 0.0), G.m("SUBTRACT", G.m("MULTIPLY", rm, G.noise(v, 20, 4)), G.m("MULTIPLY", G.m("MAXIMUM", s[0], G.m("MULTIPLY", s[2], .4)), 2.0))
    extend("sign", ("paint", (122, 34, 28), (92, 28, 24), {}), fn)
    bm = ext(R8(1.43), -.028, .028, "Y")
    for i in range(1, 9):
        q = -1.4 + i * .311
        for no, co in (((1, 0, 0), (q, 0, 0)), ((0, 0, 1), (0, 0, q))): bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=no)
    s = emit(bm, "sign", grain="X", smooth=50); o = [s, g.cyl((0, -.05, .98), .07, .1, "steel", 6, (90, 0, 0), bevel=0), g.cyl((0, -.05, -.98), .07, .1, "steel", 6, (90, 0, 0), bevel=0)]
    crumple(o, [((1.3, 0, 1.0), 1.25, (-.12, .55, -.06), .04), ((-1.2, 0, -1.1), 1.0, (.05, -.28, .02), .03), ((-.3, 0, .1), .6, (0, .1, 0), .02)], .03)
    path = [Vector((0, 0, 0))]; an = lambda t: math.radians(13 * ss(.5, 3.4, t))                      # knocked over by a bumper: one smooth bend above the ground
    for i in range(40): path.append(path[-1] + Vector((math.sin(an(i * .2)), 0, math.cos(an(i * .2)))) * .2)
    at = path[33]; U = Vector((math.sin(an(7)), 0, math.cos(an(7)))); path = [path[i] for i in (0, 3, 5, 7, 9, 11, 13, 15, 17, 20, 40)]; pr = [(-.24, .0), (-.24, -.05), (-.11, -.05), (-.07, .13), (.07, .13), (.11, -.05), (.24, -.05), (.24, 0), (.14, 0), (.1, .19), (-.1, .19), (-.14, 0)]
    g.loft([[p + Vector((x, y, 0)) for x, y in pr] for p in path], "galv", grain="Z", smooth=30)
    pose(o, at + Vector((0, -.2, 0)), (-2, 13, 0)); 
    
    for k in (-.98, .98): c = at + U * k; g.tube([c + Vector((0, -.2, 0)), c + Vector((0, .26, 0))], .04, "steel", 5)
    pose(g.pieces, (0, 0, 0), (0, -4, 9)); ground(g.pieces, 0); g.lathe((0, 0, 0), [(.6, 0), (.45, .16), (.2, .22)], "soil", 9, jitter=.14, smooth=60)

@prop(2000, seed=14, views=[("front", (.75, -1, .5), .92, None), ("back", (-.8, 1, .5), .92, None), ("close", (.3, -1, .75), .55, (0, 0, 3.4))])
def Dumpster():
    P = "dump"; dm = Mask("dm", -4, 4, 0, 6); dm.blob(0, .5, 4, .8); dm.blob(-1.8, 3.6, 1, .9); body_paint(P, (62, 76, 56), dm, Mask("dt", -4, 4, -4, 4, 20), False, .5, (104, 108, 92))
    prof = [(-1.75, .5), (1.95, .5), (2.05, 4.75), (-2.35, 3.95), (-2.35, 2.6)]                       # (y,z): sloped front, higher back
    yz = lambda pts, a, b, k=8: loftbm([[(a + (b - a) * i / k, y, z) for y, z in pts] for i in range(k + 1)]); b = yz(prof, -3, 3); b = boo(b, ext([(-1.65, .6), (1.86, .6), (1.95, 5.5), (-2.25, 5.5), (-2.25, 2.63)], -2.9, 2.9), m=1)
    bmesh.ops.subdivide_edges(b, edges=[e for e in b.edges if e.calc_length() > 2.2], cuts=2, use_grid_fill=True); o = [emit(b, P, "liner", grain="X")]
    for x in (-3.04, 3.04): o += [g.box((x * 1.02, .05, 2.75), (.42, 2.7, .6), P, bevel=.03), g.box((x * 1.02, -1.27, 2.75), (.28, .12, .42), "liner", bevel=0), g.box((x * 1.02, 1.37, 2.75), (.28, .12, .42), "liner", bevel=0)]   # fork pockets
    for a, c in (((-2.42, 3.98), (2.1, 4.8)),):
        for x in (-3.02, 3.02): o.append(g.loft([[(x - .1, y, z - .16), (x + .1, y, z - .16), (x + .1, y, z + .06), (x - .1, y, z + .06)] for y, z in (a, c)], P, grain="Y"))
    o += [g.box((0, -2.42, 3.9), (6.24, .2, .24), P, cuts=6, bevel=.02), g.box((0, 2.1, 4.72), (6.24, .2, .24), P, bevel=.02)]
    for x in (-1.5, 0, 1.5): o.append(g.loft([[(x - .13, y, z), (x - .08, y - .13, z), (x + .08, y - .13, z), (x + .13, y, z)] for y, z in ((-2.33, 3.8), (-2.33, 2.6), (-1.73, .5))], P, grain="Z"))
    for x in (-3.05, 3.05): o.append(g.loft([[(x * 1.0, y - .12, z), (x + .11 * (x / 3), y - .08, z), (x + .11 * (x / 3), y + .08, z), (x, y + .12, z)] for y, z in ((-.8, .5), (-1.0, 2.45))], P, grain="Z"))
    o += [g.box((0, y, .44), (5.7, .3, .24), P, bevel=.02) for y in (-1.4, 1.5)]
    crumple(o, [((1.0, -2.35, 2.9), 1.5, (.05, .4, 0), .07), ((-3.0, -2.0, 3.6), 1.2, (.25, .2, -.1), .08), ((3.0, 1.0, 1.5), 1.2, (-.2, 0, 0), .04), ((.5, -2.4, 4.0), 1.1, (0, .2, -.12), .03)], .02)
    def lid(x, a, w=2.94):                                                                          # ribbed plastic lid hinged on the back edge
        n = 12; L = 4.65; top_ = lambda i, j: .1 * (1 - (2 * i / n - 1) ** 2) + (.13 if i % 4 in (1, 2) else 0) * (0 < j < 4); v = []; f = []; m_ = n + 1
        for z0 in (0, -.07): v += [(x - w / 2 + w * i / n, -L * j / 4, top_(i, j) + z0) for j in range(5) for i in range(m_)]
        q = lambda i, j, k: k * m_ * 5 + j * m_ + i
        for j in range(4):
            for i in range(n): f += [(q(i, j, 0), q(i + 1, j, 0), q(i + 1, j + 1, 0), q(i, j + 1, 0)), (q(i, j + 1, 1), q(i + 1, j + 1, 1), q(i + 1, j, 1), q(i, j, 1))]
        ed = [(i, 0) for i in range(n)] + [(n, j) for j in range(4)] + [(i, 4) for i in range(n, 0, -1)] + [(0, j) for j in range(4, 0, -1)]
        f += [(q(*ed[k], 0), q(*ed[(k + 1) % len(ed)], 0), q(*ed[(k + 1) % len(ed)], 1), q(*ed[k], 1)) for k in range(len(ed))]
        l = g.mesh(v, f, "lidplastic", bevel=0, grain="Y", smooth=50); l.matrix_world = Matrix.Translation((0, 2.16, 4.9)) @ Euler((math.radians(a), 0, 0)).to_matrix().to_4x4(); return l
    l1 = lid(-1.5, 10.3); crumple([l1], [((-1.0, -2.4, 4.1), 1.8, (0, 0, -.35), .1), ((-2.9, -2.4, 4.1), 1.2, (0, .1, .35), .05)]); l2 = lid(1.52, 97); l2.matrix_world = Matrix.Translation((0, .14, .02)) @ l2.matrix_world; crumple([l2], [((2.4, 2.6, .8), 1.8, (0, .5, 0), .1)])
    g.tube([(-3.0, 2.2, 4.88), (3.0, 2.2, 4.88)], .06, "rust", 5)
    bag((1.6, .2, 2.7), 1.15, 20, 1); bag((.4, -.9, 2.5), 1.0, 80, 3); carton((2.1, -1.2, 3.35), (1.1, .9, .8), (15, 25, 30)); g.plank((.1, .9, 3.6), (.5, 4.0, .12), "wood_old", (28, 14, 20), bevel=0); g.box((0, 0, 2.4), (5.6, 3.6, .3), "liner", bevel=0, cuts=3, jitter=.2)
    for x in (-2.4, 2.4):
        for y in (-1.35, 1.45): g.cyl((x, y + .05, .21), .21, .17, "rubber", 9, (0, 90, 12), bevel=0); g.box((x, y, .34), (.3, .22, .22), "steel", bevel=0)
g.MATS["lidplastic"] = ("plain", (52, 53, 50), (36, 37, 35), {"rough": .6})

@prop(1900, seed=6, views=[("front", (.75, -1, .42), .92, None), ("back", (-.8, 1, .5), .92, None), ("close", (.6, -1, .3), .6, (0, 0, 1.7))])
def FireHydrant():
    P = "hyd"; g.MATS[P] = ("paint", (114, 44, 34), (82, 33, 27), {"rust": .5}); Q = "hydcap"; g.MATS[Q] = ("paint", (150, 144, 126), (112, 106, 92), {"rust": .55})
    g.lathe((0, 0, 0), [(.62, .06), (.62, .2), (.42, .24), (.36, .34), (.34, .8), (.36, .86), (.36, 1.5), (.42, 1.58), (.52, 1.6), (.52, 1.72), (.42, 1.76)], P, 20, smooth=32, jitter=.012)
    g.lathe((0, 0, 0), [(.52, 1.75), (.52, 1.85), (.44, 1.9), (.41, 2.05), (.32, 2.22), (.17, 2.33), (.15, 2.4), (.08, 2.42)], Q, 18, smooth=40, jitter=.01)
    g.cyl((0, 0, 2.48), .1, .22, "steel_dark", 5, r2=.075, bevel=.015)
    for i in range(8):
        a = i * math.pi / 4 + .2
        if i != 3: g.cyl((.54 * math.cos(a), .54 * math.sin(a), .23), .06, .12, "rust", 5, bevel=0)
        g.cyl((.465 * math.cos(a), .465 * math.sin(a), 1.72), .045, .46, "rust", 5, bevel=0)
    nz = [(.24, .2), (.24, .46), (.3, .47), (.3, .56), (.26, .57)]; cap = [(.28, .55), (.28, .74), (.22, .8), (.09, .82), (.09, .94), (.06, .96)]
    g.lathe((0, 0, 1.18), [(a * 1.35, z) for a, z in nz], P, 16, (90, 0, 0)); g.lathe((0, 0, 1.18), [(a * 1.35, z) for a, z in cap], Q, 14, (90, 0, 0), jitter=.01)
    for s, open_ in ((1, 0), (-1, 1)):
        g.lathe((0, 0, 1.3), nz, P, 14, (0, 90 * s, 0))
        if not open_: g.lathe((0, 0, 1.3), cap, Q, 12, (0, 90 * s, 0), jitter=.01)
        else: g.cyl((-.55, 0, 1.3), .2, .06, "liner", 12, (0, 90, 0), bevel=0); g.lathe((-.95, -.5, .06), [(q, z - .55) for q, z in cap], Q, 12, (0, 0, 0))
    ch = [(-.36, -.2, 1.1), (-.5, -.3, .8), (-.6, -.42, .5), (-.75, -.5, .25), (-.9, -.52, .2)]
    g.tube(ch, .026, "rust", 4); g.tube([(.5, -.1, 1.12), (.56, -.2, .95), (.42, -.42, .92), (.25, -.5, 1.0)], .026, "rust", 4)
    pose(g.pieces, (0, 0, .02), (2, 3.5, 12)); ground(g.pieces, .01); g.lathe((0, 0, 0), [(1.1, 0), (.95, .14), (.5, .16)], "concrete", 9, jitter=.08, smooth=25)

@prop(1300, seed=17, views=[("front", (.9, -1, .3), 1.1, None), ("back", (-.8, 1, .5), 1.1, None), ("close", (.8, -1, .35), .45, (0, -.1, 3.9))])
def Mailbox():
    a = [(.46 * math.cos(math.pi * i / 10), .52 + .46 * math.sin(math.pi * i / 10)) for i in range(11)]; ol = [(.46, 0)] + a + [(-.46, 0)]
    b = loftbm([[(x, y, z) for x, z in ol] for y in (-1.0, -.93, -.5, 0, .5, 1.0)]); b = boo(b, loftbm([[(x * .9, y, .05 + z * .9) for x, z in ol] for y in (-1.3, .92)]), m=1)
    P = "mbox"; g.MATS[P] = ("paint", (104, 108, 104), (72, 76, 76), {"rust": .52}); o = [emit(b, P, "liner")]
    o.append(g.loft([[(x * k, yy, (z - .45) * k + .45) for x, z in ol] for yy, k in ((.82, 1.0), (.845, 1.045), (.915, 1.045), (.94, 1.0))], P))
    d = g.loft([[(x * k, yy, z * k) for x, z in ol] for yy, k in ((.0, 1.05), (.1, 1.05), (.12, .95))], P); d2 = g.box((0, -.02, .82), (.22, .12, .1), "steel", bevel=.02); pose([d, d2], (0, -1.03, .0), (97, 0, 4)); o += [d, d2]
    o += [g.box((0, 0, -.06), (.8, 1.9, .12), "wood_old"), g.cyl((.5, -.1, .55), .07, .1, "steel", 7, (0, 90, 0), bevel=0)]
    fl = [g.box((.52, .28, .56), (.035, .8, .1), "paint_red", bevel=0), g.box((.52, .62, .73), (.035, .3, .3), "paint_red", bevel=0)]; pose(fl, (0, 0, 0), (-28, 0, 0), (.5, -.1, .55)); o += fl
    crumple(o, [((-.5, -.3, .95), 1.0, (.11, 0, -.1), .015), ((.5, .7, .4), .6, (-.1, 0, 0), .04)], .012); pose(o, (0, -.15, 3.62), (5, 7, 5))
    p = [g.plank((0, .1, 1.75), (.42, .42, 3.6), "wood", warp=.05, chip=.05), g.plank((0, -.18, 3.36), (.4, 1.75, .36), "wood", (4, 0, 0)), g.plank((0, -.5, 2.75), (.26, 1.35, .28), "wood", (-46, 0, 0))]
    pose(g.pieces, (0, 0, 0), (-4, 6, 0)); ground(g.pieces, 0); g.lathe((0, .05, 0), [(.62, 0), (.45, .18), (.2, .26)], "soil", 9, jitter=.14, smooth=60)
    for x, y, a_, z in ((.75, -1.0, 20, .02), (-.7, -1.35, -35, .025)): g.box((x, y, z + .02), (.62, .4, .03), "paper", (0, 0, a_), bevel=0)

@prop(2000, seed=19, views=[("front", (.75, -1, .35), 1.1, None), ("back", (-.8, 1, .5), 1.1, None), ("close", (.45, -1, .2), .5, (0, 0, 4.4))])
def FuelPump():
    g.MATS["pump"] = ("paint", (108, 46, 37), (78, 35, 29), {"rust": .5}); g.MATS["pumpw"] = ("paint", (164, 156, 136), (126, 118, 102), {"rust": .5}); g.MATS["hose"] = ("plain", (40, 39, 38), (26, 25, 25), {"rough": .75}); 
    g.box((0, 0, .18), (3.3, 2.6, .36), "concrete", bevel=.06, cuts=3, jitter=.05)
    W, Dp = 1.12, .72; ring = lambda w, d, q=.16: rpoly([(-w, -d), (w, -d), (w, d), (-w, d)], q, 2)
    bod = loftbm([[(x, y, z) for x, y in ring(W * k, Dp * k)] for z, k in ((.34, 1.04), (.62, 1.04), (.66, 1), (1.5, 1), (2.4, 1), (3.2, 1), (3.3, 1.04), (3.42, 1.04))]); bod = boo(bod, ext(rect(-.86, .86, .85, 3.02, .06, 1), -2, -.66, "Y"), m=1); o = [emit(bod, "pump", "liner", grain="Z")]
    head = loftbm([[(x, y, z) for x, y in ring(W * k, Dp * k, .2)] for z, k in ((3.4, .98), (3.5, 1.0), (5.0, .97), (5.3, .93), (5.48, .8), (5.54, .5))])
    for s in (-1, 1): head = boo(head, ext(rpoly([(-.86, 3.72), (.86, 3.72), (.86, 5.02), (-.86, 5.02)], .12, 2), s * .52, s * 2, "Y"), m=1)
    o.append(emit(head, "pumpw", "liner", grain="Z"))
    dr = [g.box((0, -.68, 1.93), (1.66, .07, 2.1), "pump", bevel=.02, cuts=3), g.cyl((.62, -.74, 2.0), .07, .08, "chrome", 8, (90, 0, 0), bevel=0)] + [g.box((-.02, -.73, 1.0 + i * .13), (1.0, .05, .05), "pump", bevel=0) for i in range(4)]
    crumple(dr, [((-.4, -.7, 1.3), .9, (0, .1, 0), .03)]); pose(dr, (0, 0, 0), (0, 0, -9), (-.85, -.68, 2)); o += dr                                    # service door ajar
    o.append(g.box((0, -.5, 4.37), (1.76, .06, 1.34), "dial", bevel=0)); o.append(g.box((0, .5, 4.37), (1.76, .06, 1.34), "dial", bevel=0))
    for z, n in ((4.72, 5), (4.3, 5), (3.96, 4)):                                                        # reel counters, blank drums
        o.append(g.box((.08, -.54, z), (n * .22 + .14, .06, .3), "chrome", bevel=.015)); o += [g.cyl((.08 + (i - (n - 1) / 2) * .22, -.52, z), .11, .19, "reel" if (i * 7 + n) % 4 else "black_trim", 7, (0, 90, 0), bevel=0) for i in range(n)]
    sh = shards(rpoly([(-.85, 3.73), (.85, 3.73), (.85, 5.01), (-.85, 5.01)], .1), lambda x, z: (x, -.65, z), "glass_crazed", .06, .55, n=18, seed=3); o.append(sh)
    for s in (-1, 1): o.append(g.tube([(-.9, s * .7, 3.68), (.9, s * .7, 3.68), (.9, s * .7, 5.05), (-.9, s * .7, 5.05)], .04, "chrome", 4, True))
    # broken milk-glass lamp on the crown
    o += [g.lathe((0, 0, 5.5), [(.42, 0), (.42, .12), (.3, .16)], "chrome", 14), shardcup((0, 0, 5.62))]
    # nozzle boot, nozzle and split hose on the +X side
    o += [g.box((1.2, 0, 3.0), (.26, .5, .9), "steel_dark", bevel=.03), g.box((1.22, -.02, 3.5), (.3, .4, .1), "chrome", bevel=0)]
    nz = [g.tube([(1.45, 0, 3.12), (1.4, 0, 3.5), (1.46, 0, 3.72), (1.6, 0, 3.86)], .075, "chrome", 7), g.box((1.66, 0, 3.9), (.44, .2, .24), "steel", (0, -32, 0), bevel=.04), g.tube([(1.52, 0, 3.74), (1.82, 0, 3.6), (2.0, 0, 3.86), (1.88, 0, 4.02)], .035, "steel", 5)]; o += nz
    o.append(g.tube([(1.0, .25, 4.75), (1.3, .25, 4.82), (1.62, .22, 4.55), (1.78, .16, 3.6), (1.82, .0, 2.2), (1.78, -.15, 1.0), (1.72, -.4, .5), (1.5, -.9, .44), (1.0, -1.2, .43), (.4, -1.15, .43)], .085, "hose", 6)); o.append(g.tube([(1.88, 0, 4.02), (2.15, .02, 3.9), (2.25, .05, 3.2), (2.2, .1, 2.6)], .085, "hose", 6))
    crumple(o, [((1.1, -.7, 1.6), .9, (-.14, .14, 0), .04), ((-1.1, -.6, 4.9), .7, (.1, .06, -.04), .03)], .01); pose(o, (0, 0, -.02), (1.5, -3.5, 0))
def shardcup(loc):
    g.MATS["milk"] = ("plain", (172, 168, 154), (138, 132, 116), {"rough": .3}); n = 12; r2 = g.random.Random(4); v = []; q = [.35 + .5 * r2.random() ** 1.5 for _ in range(n)]
    for t in (0, .05):
        for k in (0, .5, 1): v += [((.36 + .16 * k * q[i] - t) * math.cos(2 * math.pi * i / n), (.36 + .16 * k * q[i] - t) * math.sin(2 * math.pi * i / n), k * q[i]) for i in range(n)]
    f = []
    for i in range(n):
        j = (i + 1) % n
        for a in (0, 1): f += [(a * n + i, a * n + j, (a + 1) * n + j, (a + 1) * n + i), ((a + 3) * n + j, (a + 3) * n + i, (a + 4) * n + i, (a + 4) * n + j)]
        f += [(2 * n + i, 2 * n + j, 5 * n + j, 5 * n + i), (j, i, 3 * n + i, 3 * n + j)]
    return g.mesh(v, f, "milk", loc, bevel=0, smooth=50)
g.MATS["dial"] = ("paint", (138, 130, 108), (100, 94, 78), {"rust": .4}); g.MATS["reel"] = ("plain", (150, 146, 130), (118, 112, 98), {"rough": .7})

@prop(2000, seed=23)
def TyreStack():
    z = .37
    for i, (x, y, a, t) in enumerate(((0, 0, 0, 0), (.14, -.06, 40, 2), (-.12, .1, 95, -3), (.1, .12, 10, 4))):
        tyre((x, y, z), (t, r.uniform(-3, 3), a), 1.0 + r.uniform(-.05, .05)); z += .7
    tyre((1.62, -.62, 1.0), (0, 66, -20), 1.02)

@prop(2000, seed=27)
def TrashPile():
    bag((0, .3, 0), 1.35, 10, 1); bag((-1.7, -.2, 0), 1.05, 70, 2, "binbag"); bag((1.55, .1, 0), .95, 130, 4); bag((.45, -.9, 0), .8, 200, 6, sq=.65)
    carton((-1.35, -1.75, .42), (1.4, 1.1, .8), (4, -5, 24)); carton((2.25, 1.35, .5), (1.3, 1.0, .9), (-10, 14, -30))
    for x, y, a, b, m in ((1.5, -1.35, 90, 30, "steel"), (.0, -1.75, 90, 100, "paint_red"), (-2.2, -1.3, 90, -40, "steel"), (2.3, -.7, 0, 0, "paint_blue"), (-1.9, -1.6, 90, 70, "rust")): g.lathe((x, y, .14 if a else .2), [(.12, -.2), (.14, -.17), (.14, .17), (.12, .2)], m, 9, (a, 0, b), jitter=.03)
    for x, y, b in ((.9, -1.7, 60), (-.3, -2.1, -20)): g.lathe((x, y, .13), [(.12, -.34), (.13, -.3), (.13, .1), (.05, .24), (.05, .4), (.065, .42)], "bottle", 9, (90, 0, b), smooth=50)
    for x, y, a in ((1.1, -2.1, 15), (-1.4, -2.2, 50), (2.5, -1.4, -30), (-2.6, -.8, 80)):
        g.box((x, y, .06), (.8, .56, .035), "paper", (2, -2, a), bevel=0, cuts=2, jitter=.09)
    g.plank((.7, .5, 1.2), (.45, 3.8, .12), "wood_old", (33, 12, -38), chip=.3); g.plank((-.9, .9, .9), (.35, 3.0, .12), "wood", (-20, 0, 55), chip=.3); tyre((-.2, 1.55, .55), (18, 62, 80), .95, 14)
    ground(g.pieces, .0)
g.MATS["bottle"] = ("plain", (58, 66, 40), (38, 44, 28), {"rough": .2})

g.MATS["void"] = ("plain", (16, 13, 12), (9, 8, 8), {"rough": .95})
def drum(mats, dents, hole):
    zs = [0, .03, .1, .13, .55, .93, .98, 1.03, 1.4, 1.75, 1.82, 1.87, 1.92, 2.35, 2.72, 2.75, 2.82, 2.85]; rs = [.9, .97, .97, .93, .92, .92, .98, .92, .915, .92, .98, .98, .92, .915, .93, .97, .97, .9]
    bm = loftbm([[(a * math.cos(2 * math.pi * i / 24), a * math.sin(2 * math.pi * i / 24), z) for i in range(24)] for a, z in zip(rs, zs)] + [[(a * math.cos(2 * math.pi * i / 24), a * math.sin(2 * math.pi * i / 24), z) for i in range(24)] for a, z in ((.88, 2.77), (.5, 2.765))])
    if hole: bm = boo(bm, rock((.35, -.95, .42), .3, seed=8, sub=2, sq=(1.1, .8, .9)), m=1)
    o = [emit(bm, mats, "void", grain="Z"), g.cyl((.55, .3, 2.8), .13, .1, "steel_dark", 10, bevel=.015), g.cyl((-.6, -.2, 2.79), .07, .08, "steel_dark", 8, bevel=0)]; crumple(o, dents, .015); return o
@prop(1200, seed=33, views=W3)
def OilDrum(): drum("bare_rust2", [((.5, -.9, 1.9), 1.1, (-.12, .34, 0), .06), ((-.9, -.1, .7), .8, (.2, 0, 0), .04), ((.2, .2, 2.85), .7, (0, 0, -.08), .02)], True); pose(g.pieces, (0, 0, 0), (0, 1.2, 0))
g.MATS["bare_rust2"] = ("metal", (104, 70, 50), (66, 46, 36), {"rust": .82, "rough": .9})
@prop(1200, seed=35, views=W3)
def OilDrumPaint(): g.MATS["drump"] = ("paint", (66, 78, 84), (46, 56, 62), {"rust": .56}); drum("drump", [((-.3, -.95, .8), 1.0, (.05, .28, 0), .05), ((.95, 0, 2.3), .9, (-.25, 0, -.03), .05)], False)

@prop(1300, seed=37, views=W3)
def Pallet():
    for x in (-1.82, 0, 1.82): g.plank((x, 0, .29), (.28, 3.3, .4), "wood", (0, r.uniform(-2, 2), r.uniform(-1, 1)), warp=.02, chip=.06)
    for i in range(7):
        y = -1.45 + i * .485; k = r.uniform(-1.6, 1.6)
        if i == 4: continue
        if i == 2: g.plank((-1.1, y, .54), (1.9, .36, .085), "wood", (0, 0, k), chip=.35); g.plank((1.35, y + .08, .6), (1.3, .34, .085), "wood_old", (0, 7, 9), chip=.35); continue
        g.plank((r.uniform(-.05, .05), y, .54), (4.0, r.uniform(.33, .42), .085), r.choice(["wood", "wood", "wood_old"]), (0, r.uniform(-.6, .6), k), warp=.035, chip=.09)
    for y in (-1.4, 0, 1.38): g.plank((0, y, .05), (4.0, .4, .085), "wood_old", (0, 0, r.uniform(-1, 1)), warp=.01, chip=.1)

for nm in WANT or PROPS:
    f, tr, tx, sd, vw, mud = PROPS[nm]; g.start(sd); std_mats(); binbag_mat(); cardboard(); f(); outward(); ground(g.pieces, 0); report(8)
    g.finish(nm, tris=tr, tex=tx, preview=PRE, views=vw, samples=32, mud=mud)
