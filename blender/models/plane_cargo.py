"""The airdrop plane: an old twin-propeller freighter, high wing, blunt nose, back ramp hanging open. Two meshes and a propeller used twice.
Nose at -Y, the middle of the fuselage at 0.   RODAYS_UP = folder for the finished GLBs"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import drive_kit
from drive_kit import *
drive_kit.UP = os.environ.get("RODAYS_UP", drive_kit.UP)
drive_kit.FLOOR, drive_kit.MUD = -160, 0
g.start(61); std_mats(); M = g.MATS

def weather(G, c, r, m, h):
    """two-tone war paint gone chalky: green over a pale belly, plate seams, soot behind the engines"""
    p = sep(G, G.attr("rest")); v = G.attr("gco"); geo = G.nt.nodes.new("ShaderNodeNewGeometry"); n = sep(G, geo.outputs["Normal"])
    big = G.noise(G.attr("rest"), .13, 6, .6); wav = G.m("ADD", n[2], G.m("MULTIPLY", G.m("SUBTRACT", big, .5), .7))
    belly = G.rng(wav, -.42, -.34, 1, 0)
    patch = G.rng(G.noise(G.attr("rest"), .11, 2, .4), .5, .515)
    c = G.mix(G.m("MULTIPLY", patch, .8), c, (92, 84, 62)); c = G.mix(belly, c, G.mix(G.rng(G.noise(v, .8, 7), .35, .65), (124, 126, 120), (146, 146, 138)))
    c = G.mix(G.m("MULTIPLY", G.rng(G.noise(G.attr("rest"), .35, 8, .7), .45, .68), .4), c, (160, 158, 146))
    line = lambda a, d: G.rng(G.m("ABSOLUTE", G.m("SUBTRACT", G.m("FRACT", G.m("ADD", G.m("DIVIDE", a, d), 50.5)), .5)), .06 / d, .12 / d, 1, 0)
    k = G.m("MAXIMUM", line(p[1], 4.0), G.m("MULTIPLY", line(p[0], 3.5), G.rng(G.m("ABSOLUTE", p[0]), 5.5, 5.6)))
    c = G.mix(G.m("MULTIPLY", k, .62), c, (34, 34, 30)); streak = G.noise(G.scale(G.attr("rest"), (1.4, .1, 1.4)), 1.0, 6, .65)
    c = G.mix(G.m("MULTIPLY", G.rng(streak, .52, .74), .55), c, (66, 58, 46))
    s = G.m("MULTIPLY", G.rng(G.m("ABSOLUTE", G.m("SUBTRACT", G.m("ABSOLUTE", p[0]), 15.0)), .7, 2.3, 1, 0), G.rng(p[1], -7, -3))
    c = G.mix(G.m("MULTIPLY", s, G.rng(streak, .3, .6, .4, .9)), c, (30, 28, 26)); return c, r, m, G.m("SUBTRACT", h, G.m("MULTIPLY", k, 1.5))
extend("hull", ("paint", (88, 96, 74), (66, 74, 56), {"rust": .3}), weather)
M["band"] = ("paint", (158, 84, 44), (126, 64, 36), {"rust": .3}); M["pane"] = ("plain", (34, 44, 50), (20, 26, 30), {"rough": .16}); M["dark"] = ("plain", (20, 20, 19), (12, 12, 12), {"rough": .95}); M["ramp"] = ("metal", (92, 92, 86), (62, 62, 58), {"rust": .4, "rough": .7}); M["blade"] = ("metal", (52, 52, 52), (34, 34, 35), {"rust": .2, "rough": .5}); M["alloy"] = ("metal", (126, 126, 122), (84, 84, 82), {"rust": .2, "rough": .5})

# fuselage as stations (y, middle z, half width, half height); everything on its skin is placed with the same numbers
S = [(-31, -1.3, .5, .5), (-30.4, -1.25, 1.5, 1.4), (-29, -1.0, 2.7, 2.5), (-27, -.6, 3.7, 3.5), (-24.5, -.1, 4.5, 4.6), (-21.5, .05, 4.9, 5.1), (-18, .1, 5, 5.2), (-6, .1, 5, 5.2), (7, .1, 5, 5.2), (12, .6, 4.85, 4.75), (17, 1.55, 4.4, 3.95), (22, 2.65, 3.6, 3.0), (27, 3.65, 2.5, 2.1), (31, 4.3, 1.4, 1.35), (33, 4.6, .45, .6)]
P = 2.25; pw = lambda v: math.copysign(abs(v) ** (2 / P), v)
def skin(y, a, off=0):
    """point on the fuselage; a in degrees from the left side (+X) over the top"""
    z, w, h = (float(np.interp(y, [s[0] for s in S], [s[i] for s in S])) for i in (1, 2, 3)); a = math.radians(a); return (( w + off) * pw(math.cos(a)), y, z + (h + off) * pw(math.sin(a)))
def patch(y0, y1, a0, a1, mat, off=.07, ny=3, na=4, sink=.12, skew=0):
    """plate lying on the skin, with its edges sunk into it so nothing shares a surface"""
    v, f = [], []
    for i in range(ny + 1):
        for j in range(na + 1): rim = i in (0, ny) or j in (0, na); v.append(skin(y0 + (y1 - y0) * i / ny + skew * j / na, a0 + (a1 - a0) * j / na, off))
    n = len(v)
    for i in range(ny + 1):
        for j in range(na + 1): v.append(skin(y0 + (y1 - y0) * i / ny + skew * j / na, a0 + (a1 - a0) * j / na, -sink))
    q = lambda i, j, k=0: k * n + i * (na + 1) + j
    for i in range(ny):
        for j in range(na): f += [(q(i, j), q(i + 1, j), q(i + 1, j + 1), q(i, j + 1)), (q(i, j, 1), q(i, j + 1, 1), q(i + 1, j + 1, 1), q(i + 1, j, 1))]
    for i in range(ny): f += [(q(i, 0), q(i, 0, 1), q(i + 1, 0, 1), q(i + 1, 0)), (q(i, na), q(i + 1, na), q(i + 1, na, 1), q(i, na, 1))]
    for j in range(na): f += [(q(0, j), q(0, j + 1), q(0, j + 1, 1), q(0, j, 1)), (q(ny, j), q(ny, j, 1), q(ny, j + 1, 1), q(ny, j + 1))]
    return W(g.mesh(v, f, mat, bevel=0, smooth=50, grain="Y"))
W(g.loft([[skin(y, 360 * i / 32) for i in range(32)] for y in sorted(set([s[0] for s in S] + [-26, -23, -14, -10, -2, 2.5, 9.5, 14.5, 19.5, 24.5]))], "hull", smooth=60, grain="Y"))
# cockpit: frame, then panes
patch(-28.0, -23.4, 28, 152, "steel_dark", .06, 5, 14)
for a0, a1 in ((93, 121), (59, 87), (124, 149), (31, 56)): patch(-27.6, -25.0 if 58 < a0 < 122 and a1 > 58 else -23.9, a0, a1, "pane", .13, 3, 5)
patch(-24.6, -23.8, 62, 118, "steel_dark", .12, 1, 6)
g.lathe((0, -30.4, -1.25), [(1.45, 0), (1.2, .5), (.7, .9), (0, 1.05)], "dark", 16, (90, 0, 0), smooth=60)
for s in (0, 1):
    m = lambda a: 180 - a if s else a
    for y in (-19, -15, -11, 1.5, 5): patch(y - .72, y + .72, min(m(8), m(24)), max(m(8), m(24)), "steel_dark", .06, 2, 3); patch(y - .52, y + .52, min(m(10.5), m(21.5)), max(m(10.5), m(21.5)), "pane", .12, 2, 3)
    patch(-22.4, -19.9, min(m(-34), m(22)), max(m(-34), m(22)), "ramp" if s else "hull", .09, 2, 6)                          # crew door, one from another plane
    patch(9.2, 11.6, min(m(-30), m(24)), max(m(-30), m(24)), "hull", .09, 2, 6)
patch(24.6, 26.6, 0, 360, "band", .06, 2, 30); patch(-8.6, -6.2, -150, -30, "ramp", .07, 2, 10)
for y, a, l in ((-17, 90, 1.5), (-13.5, 92, .9), (-16, -90, 1.0), (3, -88, 1.3)):                                             # aerials
    p = Vector(skin(y, a)); d = 1 if a > 0 else -1; W(g.loft([[(p.x + x, y + f + q, p.z + d * z) for x, q in ((-.07, 0), (0, -.35 * k), (.07, 0), (0, .35 * k))] for z, k, f in ((-.2, 1.5, 0), (l, .8, .5))], "hull", bevel=0))
# landing gear pods with shut doors
for s in (1, -1):
    W(g.loft([[(s * 4.55 + w * pw(math.cos(t)), y, -3.3 + h * pw(math.sin(t))) for t in [2 * math.pi * i / 16 for i in range(16)]] for y, w, h in ((-9.4, .3, .3), (-8.4, 1.1, 1.0), (-6, 1.75, 1.6), (0, 1.8, 1.7), (4, 1.6, 1.5), (7.5, .9, .8), (9, .25, .25))], "hull", smooth=60, grain="Y"))
    for y in (-3.9, .3): W(g.box((s * 5.2, y, -4.93), (1.7, 3.6, .16), "ramp", bevel=.03))
# back ramp: the hole, its lip and the slab hanging from it
patch(8.2, 20.5, -122, -58, "dark", .08, 8, 8); 
for a in (-125, -58): patch(8.0, 20.8, a, a + 3, "ramp", .2, 8, 1)
patch(20.4, 21.2, -125, -55, "ramp", .2, 1, 8); patch(7.7, 8.5, -125, -55, "ramp", .2, 1, 8)
R = g.box((0, 11.7, -7.3), (5.2, 8.4, .36), "ramp", (-29, 0, 0), bevel=.05); W(R)
for i in range(6): W(g.box((0, 8.9 + i * 1.12, -5.66 - i * .622), (4.6, .16, .16), "steel_dark", (-29, 0, 0), bevel=0))
for s in (1, -1): g.tube([(s * 2.5, 14.4, -8.6), (s * 2.75, 15.4, -1.9)], .1, "steel", 6)
# fin and tailplane: airfoil slabs
def foil(c, t, n=7):
    """(along chord, out) closed outline, nose at 0"""
    xs = [(1 - math.cos(math.pi * i / n)) / 2 for i in range(n + 1)]; th = lambda x: 5 * t * (.2969 * x ** .5 - .126 * x - .3516 * x * x + .2843 * x ** 3 - .1 * x ** 4)
    return [(x * c, th(x) + .02) for x in xs] + [(x * c, -th(x) - .02) for x in reversed(xs[1:])]
W(g.loft([[(o, y + q, z) for q, o in foil(c, t)] for z, y, c, t in ((3.6, 17.5, 15.5, 1.3), (6.0, 21.2, 11.8, 1.3), (11, 24.2, 9.2, 1.0), (16.6, 27.4, 6.4, .7), (17.2, 28.4, 4.8, .3))], "hull", smooth=50, grain="Y"))
W(g.loft([[(o * 1.0, y + q, z) for q, o in foil(c, t)] for z, y, c, t in ((13.1, 25.35, 8.35, 1.02), (15.3, 26.6, 7.2, .93))], "band", smooth=50, grain="Y"))
for s in (1, -1): W(g.loft([[(s * x, y + q, z + o) for q, o in foil(c, t)] for x, y, c, t, z in ((.6, 24, 8.8, 1.0, 5.0), (8, 25.6, 6.8, .8, 5.25), (15, 27.2, 4.8, .5, 5.5), (15.8, 28, 3.4, .2, 5.55))], "hull", smooth=50, grain="Y"))
take("CargoPlaneBody")

# wing: one piece through the top of the fuselage, engines hanging from it
z = lambda x: 5.0 + abs(x) * .035
W(g.loft([[(x, y + q, z(x) + o) for q, o in foil(c, t, 9)] for x, y, c, t in [(s * x, y, c, t) for s, st in ((-1, ((43, -4.4, 4.2, .25), (42, -5.6, 6.6, .75), (28, -6.9, 9.4, 1.3), (15, -8.1, 12, 1.75), (6, -8.3, 12.4, 1.85))), (1, ((6, -8.3, 12.4, 1.85), (15, -8.1, 12, 1.75), (28, -6.9, 9.4, 1.3), (42, -5.6, 6.6, .75), (43, -4.4, 4.2, .25)))) for x, y, c, t in st]], "hull", smooth=50, grain="Y"))
for s in (1, -1):
    W(g.loft([[(s * x, y + q, z(x) + o * k) for q, o in foil(c, t, 9)] for x, y, c, t, k in ((35.5, -6.33, 8.15, 1.1, 1.0), (38.5, -6.06, 7.55, .98, 1.0))], "band", smooth=50, grain="Y"))
    for x in (9.5, 21, 27): W(g.loft([[(s * x + w * math.cos(t), y, z(x) - .85 + dz + h * math.sin(t)) for t in [i * math.pi / 4 for i in range(8)]] for y, w, h, dz in ((-1.5, .06, .1, .2), (.5, .26, .4, 0), (3.6, .22, .34, .15), (5.4, .05, .08, .35))], "hull", smooth=60))   # flap tracks
    e = lambda a: [(s * 15 + w * pw(math.cos(t)), y, zc + h * pw(math.sin(t))) for t in [2 * math.pi * i / 20 for i in range(20)] for y, zc, w, h in (a,)]
    W(g.loft([e(a) for a in ((-15.4, 4.3, 1.25, 1.3), (-15.1, 4.3, 1.55, 1.6), (-13.5, 4.25, 1.85, 1.95), (-10, 4.2, 1.95, 2.1), (-5, 4.3, 1.85, 1.9), (0, 4.6, 1.5, 1.35), (4, 5.0, .9, .7), (6.4, 5.3, .25, .2))], "hull", smooth=60, grain="Y"))
    g.lathe((s * 15, -15.35, 4.3), [(1.28, -.1), (1.28, .16), (1.1, .2), (.95, .1)], "alloy", 20, (90, 0, 0)); g.cyl((s * 15, -15.42, 4.3), 1.0, .1, "dark", 16, (90, 0, 0), bevel=0)
    W(g.prism((s * 15, -14.6, 2.55), rpoly([(-.95, -.45), (.95, -.45), (.7, .5), (-.7, .5)], .25, 2), 2.6, "alloy", bevel=.06)); g.box((s * 15, -15.92, 2.55), (1.35, .05, .55), "dark", bevel=0)
    for q in (1, -1): g.tube([(s * 15 + q * 1.7, -8.2, 3.7), (s * 15 + q * 2.15, -7.2, 3.6), (s * 15 + q * 2.25, -5.6, 3.65)], .36, "rust", 10); g.cyl((s * 15 + q * 2.255, -5.56, 3.65), .27, .05, "dark", 10, (90, 0, 0), bevel=0)
    for y in (-12.6, -9): W(g.loft([e((y + d, 4.24, w, h)) for d, w, h in ((-.08, 1.7, 1.8), (-.07, 2.02, 2.16), (.07, 2.02, 2.16), (.08, 1.7, 1.8))], "ramp", smooth=30, grain="Y"))
    lamp((s * 11.6, -8.0, 4.9), .34, (0, -1, -.15), guard=False); g.lathe((s * 43, -3.4, z(43)), [(.2, -.45), (.27, 0), (.16, .4), (0, .5)], "lens_red" if s > 0 else "lens", 8, (90, 0, 0), smooth=60)
take("CargoPlaneWings")

# propeller round its own hub, turning about Y
g.lathe((0, .5, 0), [(.95, 0), (1.0, .5), (.85, 1.2), (.5, 1.85), (0, 2.15)], "band", 18, (90, 0, 0), smooth=60)
for i in range(4):
    a = math.pi / 2 * i; Q = Euler((0, a, 0)).to_matrix(); n = len(g.pieces); secs = []; tip = []
    for r, c, t, tw in ((.6, .5, .34, 70), (1.4, .62, .24, 62), (2.6, 1.15, .16, 50), (4.4, 1.2, .1, 36), (5.6, 1.05, .07, 28), (6.1, .55, .04, 25)):
        w = math.radians(tw); secs.append([Q @ Vector((c * (u * math.cos(w)) - t * o * math.sin(w), -.15 + c * u * math.sin(w) + t * o * math.cos(w), r)) for u, o in ((-.5, 0), (-.2, .5), (.25, .4), (.5, 0), (.25, -.4), (-.2, -.5))])
    g.loft(secs[:5], "blade", smooth=50); g.loft([[Q @ (Q.inverted() @ p * 1.0) for p in secs[4]], secs[5]], "paint_yellow", smooth=50)
take("CargoPlaneProp")
HUB = [((s * 15, -15.75, 4.3), (0, 20, 0)) for s in (1, -1)]
if __name__ == "__main__":
    done({"name": "CargoPlane", "CargoPlaneProp": HUB}, [("front", (.8, -1, .35), .8, None), ("under", (.5, -.75, -1.0), .8, None), ("back", (-.75, 1, -.25), .8, None), ("nose", (.7, -1, .1), .36, (0, -22, 0))], {"CargoPlaneBody": 1024, "CargoPlaneWings": 1024, "CargoPlaneProp": 512})
