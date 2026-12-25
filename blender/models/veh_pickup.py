"""Wrecked pickup: pole strike in the nose, tailgate down, rear wheel gone.  -- [--preview]"""
import sys, os, math; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from veh_lib import *
g.start(31); r = g.rng; std_mats(); FA, RA, AZ, AR = -5.3, 5.0, 1.22, 1.5
hw = curve([(-8.1, 2.9), (-6, 3.02), (8.3, 3.05)]); flat = lambda y: 0
zb = curve([(-8.1, 1.3), (-6.8, 1.15), (0, 1.1), (6.5, 1.15), (8.3, 1.25)])
B = Body(-8.1, 1.0, hw, curve([(-8.1, 3.42), (-5, 3.58), (-3.2, 3.7), (1, 3.72)]), zb, curve([(-8.1, .08), (-3, .1)]), curve([(-7.9, 0), (-7.2, .09), (-3.6, .09), (-3.3, 0)], .1), 2.92, .32, .1, 2.2)
D = Body(1.16, 8.3, hw, lambda y: 3.66, zb, flat, None, 2.92, .1, .1, 2.2)
C = Cabin(3.7, 5.42, [(3.2, -3.85), (3.7, -3.35), (5.42, -1.7)], [(3.2, .86), (3.7, .86), (5.42, .7)], [(3.2, 2.8), (3.7, 2.7), (5.42, 2.28)], .22, .03, .2)
WS = rpoly([(-2.62, 3.98), (.42, 3.98), (.42, 5.22), (-1.52, 5.22)], .13)
side = Mask("side", -9, 9, 0, 6); top = Mask("top", -4, 4, -9, 9, 100)
side.line([(-1.72, 5.32), (-2.95, 3.9), (-2.95, 1.42), (-2.8, 1.28), (.55, 1.28), (.68, 1.42), (.66, 5.32), (-1.72, 5.32)], .032); side.line(WS, .08, 2, 1, True)
side.line([(-9, 2.94), (9, 2.94)], .012, 0, .35)
for z in (1.72, 1.8): side.line([(-9, z), (9, z)], .014, 2, .8)                 # double pinstripe
side.line(rpoly([(3.0, 3.05), (3.5, 3.05), (3.5, 3.45), (3.0, 3.45)], .06), .02, 0, 1, True)
for y, z, a, b, v in ((FA, 1.9, 1.9, 1.35, 1), (RA, 1.9, 1.9, 1.35, 1), (-1, 1.2, 3, .6, 1), (.9, 1.4, .8, 1.4, .9), (2, 1.3, 1.6, .5, .9), (7.4, 1.4, 1.2, .8, 1), (-7.6, 2.2, .8, 1.6, .7), (-2.8, 3.8, .6, .35, .9)): side.blob(y, z, a, b, v)
top.line([(-2.55, -3.5), (-2.5, -7.75), (2.5, -7.75), (2.55, -3.5)], .032, 0, 1, True)
for x, y, a, b, v in ((0, -7.2, 1.6, .9, 1), (-1.6, -4.6, 1.0, 1.3, .8), (.8, -1.2, 1.5, .5, .9), (-1.4, .4, 1.2, .5, .9), (2.8, 6, .5, 2, .9), (-2.8, 3, .5, 1.6, .9)): top.blob(x, y, a, b, v)
P = "truck_paint"; body_paint(P, (132, 116, 84), side, top, False, .42, (158, 150, 130)); bod = [P, "liner", "liner"]
well = lambda yc, s, R=AR, i=1.8, o=4: ext(arch_pts(yc, AZ, R, -1, 15), s * i, s * o)
b = B.loft(step=.42)
for s in (1, -1): b = boo(b, well(FA, s))
b = boo(b, ext([(-2.95, 1.35), (.78, 1.35), (.78, 5), (-2.95, 5)], -2.62, 2.62), m=2)
xs = [-1.6 + .32 * i for i in range(11)]; b = boo(b, ext([(x, 2.25) for x in xs] + [(x, 3.12) for x in xs[::-1]], -8.6, -7.7, "Y"))
for s in (1, -1): b = boo(b, ext(rect(s * 1.7, s * 2.62, 2.35, 3.12, .08), -8.6, -7.84, "Y"))
emit(b, *bod)
# bed: open box with wheelhouses and a flat rail
d = D.loft(step=.6); cav = ext([(1.36, 1.95), (9, 1.95), (9, 5), (1.36, 5)], -2.68, 2.68)
for s in (1, -1): cav = boo(cav, well(RA, s, AR + .1, 1.66), m=2)
d = boo(d, cav, m=1)
for s in (1, -1): d = boo(d, well(RA, s)); d = boo(d, ext(rect(s * 2.74, s * 3.3, 2.05, 3.2), 8.12, 9, "Y"))
bed = [emit(d, P, P, "liner")]
for i in range(8): x = -2.2 + i * .63; bed.append(g.box((x, 4.95 if abs(x) < 1.65 else 2.4, 1.97), (.3, 7.0 if abs(x) < 1.65 else 2.0, .08), P, bevel=0))
c = C.solid(); c = boo(c, C.solid(.13, 3.2), m=3); c = boo(c, ext(WS, -4, 4), m=2)
FS = rpoly([(-2.4, 3.94), (2.4, 3.94), (2.08, 5.26), (-2.08, 5.26)], .16); RS = rpoly([(-1.9, 4.05), (1.9, 4.05), (1.75, 5.15), (-1.75, 5.15)], .18)
c = boo(c, ext(FS, -6, -.9, "Y"), m=2); c = boo(c, ext(RS, .3, 3, "Y"), m=2); emit(c, P, P, "black_trim", "liner")
GS = lambda sg: (lambda y, z: (sg * (C.X(y, z) - .07), y, z))
for sg in (1, -1):
    arch_lip(B, sg, FA, AZ, AR, P); bed.append(arch_lip(D, sg, RA, AZ, AR, P))
    g.box((sg * (B.S(.25, 3.3) + .02), .25, 3.3), (.07, .52, .18), "chrome", bevel=.025); g.box((sg * (B.S(.25, 3.3) + .05), .27, 3.31), (.05, .34, .08), "black_trim", bevel=0)
    g.tube([GS(sg)(-1.75, 3.95), GS(sg)(-1.35, 5.25)], .045, "black_trim", 4)                          # vent window post
    g.tube([(sg * (C.X(y, z) + .02), y, z) for y, z in ((-3.0, 4.0), (-1.7, 5.36), (-.6, 5.42), (.62, 5.4))], .04, P, 4)
    for y, z in ((-2.75, 1.75), (-2.75, 3.2)): g.box((sg * 2.98, -2.97, z), (.08, .12, .22), P, bevel=0)      # door hinges
# west-coast mirrors: one hangs
for sg in (1, -1):
    m = [g.box((sg * 3.42, -2.25, 4.35), (.4, .13, .82), "chrome", (0, 0, sg * -10), bevel=.05), g.tube([(sg * 2.78, -2.35, 3.72), (sg * 3.2, -2.3, 3.8), (sg * 3.42, -2.25, 4.0)], .035, "chrome", 4), g.tube([(sg * 2.62, -2.1, 4.75), (sg * 3.42, -2.25, 4.7)], .03, "chrome", 4)]
    if sg < 0: pose(m[:1], (.05, .0, -.55), (0, -38, 12), (-3.3, -2.25, 4.1)); g.pieces.remove(m[2]); bpy.data.objects.remove(m[2])
# ---- nose
g.box((0, -7.68, 2.7), (3.3, .06, .9), "liner", bevel=0, cuts=9)
for i in range(5):
    z = 2.36 + i * .165
    if i != 3: g.tube([(-1.58, -8.02, z), (-1.0, -8.03, z), (-.4, -8.04, z), (.1, -8.04, z), (.5, -8.04, z), (1.0, -8.03, z), (1.58, -8.02, z)], .035, "chrome", 4)
    else: g.tube([(-1.58, -8.02, z), (-.5, -8.04, z), (-.1, -8.12, z - .1)], .035, "chrome", 4)
for x in (-1.0, -.35, .35, 1.0): g.box((x, -7.95, 2.68), (.04, .1, .84), "black_trim", bevel=0)
for sg in (1, -1):
    g.box((sg * 2.16, -7.86, 2.73), (.9, .06, .78), "liner", bevel=0); cx = sg * 2.16
    fr, ih = rect(cx - .42, cx + .42, 2.38, 3.08, .06, 1), rect(cx - .33, cx + .33, 2.47, 2.99, .05, 1); n = len(fr)
    v = [(x, y, z) for q, y in ((fr, -7.94), (fr, -8.1), (ih, -8.1), (ih, -7.94)) for x, z in q]
    g.mesh(v, [(a * n + k, a * n + (k + 1) % n, ((a + 1) % 4) * n + (k + 1) % n, ((a + 1) % 4) * n + k) for a in range(4) for k in range(n)], "chrome", bevel=0)
    if sg > 0: g.loft([[(cx + (x - cx) * k, y, 2.73 + (z - 2.73) * k) for x, z in ih] for y, k in ((-7.9, 1), (-8.04, 1), (-8.1, .6))], "lens", smooth=60)
    else: g.lathe((cx, -7.86, 2.73), [(.26, 0), (.17, .12), (.06, .15), (.06, .22)], "chrome", 8, (90, 0, 0))
    g.box((cx, -8.06, 2.14), (.84, .12, .2), "lens_amber", bevel=.02)
fb = [sweep([(-3.12, -6.95), (-3.1, -7.75), (-2.95, -8.2), (-2.5, -8.38), (-1.2, -8.46), (0, -8.48), (1.2, -8.46), (2.5, -8.38), (2.95, -8.2), (3.1, -7.75), (3.12, -6.95)], [(-.06, 1.36), (.08, 1.33), (.11, 1.5), (.02, 1.62), (.11, 1.74), (.08, 1.92), (-.06, 1.9)], "chrome")]
fb += [g.box((x, -7.9, 1.55), (.26, .7, .3), "liner", bevel=0) for x in (-1.4, 1.4)]; pose(fb, (0, 0, 0), (0, -2.5, 0), (2, -8, 1.5))
sweep([(-2.6, -3.45), (-1.3, -3.58), (0, -3.62), (1.3, -3.58), (2.6, -3.45)], [(-.26, 3.74), (.1, 3.72), (.1, 3.8), (-.26, 3.98)], "black_trim")
g.tube([(-1.3, -3.55, 3.92), (-.4, -3.3, 4.02), (.5, -3.2, 4.1)], .028, "black_trim", 3); g.tube([(.4, -3.55, 3.92), (1.3, -3.35, 3.98), (2.1, -3.15, 4.0)], .028, "black_trim", 3)
# ---- cab interior: bench, dash, wheel, gun rack in the rear window
seat(0, -.65, 1.55, 4.7, back=1.75, lean=.18, head=False); g.box((1.1, -.8, 2.12), (1.5, .7, .1), "foam", (5, 2, 14), jitter=.07, bevel=.02, cuts=2)
g.loft([[(x, -2.15, 2.75), (x, -2.0, 3.35), (x, -2.2, 3.76), (x, -3.4, 3.84), (x, -3.4, 2.7)] for x in (-2.56, -1.3, 0, 1.3, 2.56)], "black_trim", jitter=.03)
steering(-1.25, -1.6, 3.4, tilt=55); g.box((0, -1.0, 1.42), (5.1, 3.4, .1), "liner", bevel=0); g.tube([(.1, -1.9, 1.5), (.15, -1.75, 2.5), (.2, -1.45, 2.95)], .045, "steel_dark", 4)
for z in (4.3, 4.8): g.tube([(-1.95, .62, z), (-1.7, .35, z - .1), (-1.6, .5, z + .1)], .04, "black_trim", 4)
# ---- tail: lamps, dropped gate on one strap, step bumper
for sg in (1, -1):
    bed.append(g.box((sg * 2.9, 8.16, 2.62), (.3, .1, 1.12), "liner", bevel=0))
    if sg > 0: bed.append(g.box((2.89, 8.24, 2.85), (.28, .2, .64), "lens_red", bevel=.03)); bed.append(g.box((2.89, 8.24, 2.28), (.28, .2, .4), "lens", bevel=.03))
    else: bed.append(g.box((-2.89, 8.24, 2.25), (.28, .2, .36), "lens", bevel=.03)); bed.append(g.box((-2.89, 8.22, 2.66), (.28, .14, .3), "lens_red", (0, 12, 0), bevel=.03))
gt = boo(ext(rect(-2.66, 2.66, 0, 1.62, .05, 1), -.13, .13, "Y"), ext(rect(-2.2, 2.2, .3, 1.32, .12, 2), .07, 1, "Y"), m=0); gate = [emit(gt, P, P, grain="X"), g.box((0, -.15, 1.2), (.5, .06, .2), "chrome", bevel=.02)]
gate += [g.box((x, -.14, .75), (.1, .05, 1.3), P, bevel=0) for x in (-1.9, -.95, .95, 1.9)]
crumple(gate, [((-.9, .1, 1.5), 1.3, (0, -.24, -.12), .07)], .02); pose(gate, (0, 8.3, 1.98), (-97, 0, 0)); pose(gate, (0, 0, 0), (0, 3.5, 0), (2.6, 8.3, 2)); bed += gate
bed.append(g.tube([(2.7, 8.2, 3.3), (2.72, 8.8, 2.75), (2.7, 9.55, 2.0)], .035, "steel_dark", 4)); bed.append(g.tube([(-2.7, 8.2, 3.3), (-2.73, 8.3, 2.9), (-2.69, 8.27, 2.4), (-2.75, 8.32, 2.2)], .035, "steel_dark", 4))
rb = [sweep([(2.95, 7.9), (2.85, 8.45), (1.6, 8.5), (0, 8.5), (-1.6, 8.5), (-2.85, 8.45), (-2.95, 7.9)], [(-.05, 1.2), (.24, 1.2), (.28, 1.35), (.28, 1.62), (-.05, 1.66)], "chrome")]; bed += rb
bed += [g.box((0, 8.62, 1.2), (.22, .5, .12), "steel_dark"), g.box((.9, 8.83, 1.43), (.98, .04, .3), "paint_white", (0, 4, 0), bevel=0)]
# load: spare, timber, a crate lid of planks
sp = wheel((-.4, 3.3, 2.38), 1, cap=False, k=1.08, segs=16); pose(sp, (0, 0, 0), (0, -84, 20), (-.4, 3.3, 2.38)); bed += sp
for i, (x, y, z, a, L) in enumerate(((.9, 5.4, 2.1, 6, 6.2), (1.25, 5.7, 2.1, 3, 5.4), (.7, 5.9, 2.28, -9, 5.0))): bed.append(g.plank((x, y, z), (.34, L, .14), "wood_old", (1 if i > 1 else 0, 0, a), bevel=0))
# ---- chassis
for x in (-1.3, 1.3): g.box((x, .3, 1.12), (.26, 15.6, .34), "liner", bevel=0)
g.tube([(-2.2, RA, AZ), (2.2, RA, AZ)], .17, "liner", 6); g.lathe((0, RA, AZ), [(.2, -.3), (.42, -.15), (.42, .15), (.2, .3)], "liner", 8, (90, 0, 0)); g.tube([(-2.2, FA, AZ), (2.2, FA, AZ)], .14, "liner", 5)
g.tube([(1.9, 8.2, 1.0), (1.8, 6.6, 1.05), (1.5, 3, 1.1)], .1, "rust", 5)
# ---- glass
FG = lambda x, z: (x, C.Y(x, z) + .07, z)
o = shards(FS, FG, "glass_web", .72, .97, n=26, seed=5, at=(-1.15, 4.75)); crumple([o], [((-1.15, -2.4, 4.75), 1.2, (0, .2, -.06), .03)])
shards(WS, GS(1), "glass_crazed", .03, .3, n=20, seed=12); shards(WS, GS(-1), "glass_crazed", .5, .97, n=16, seed=13); shards(RS, lambda x, z: (x, C.Y(x, z, True) - .07, z), "glass_crazed", .04, .45, n=20, seed=14)
# ---- wreck it
crumple([o for o in g.pieces if o not in bed], [((.25, -8.3, 2.6), 1.9, (0, 1.0, .05), .1), ((.25, -8.4, 1.5), 1.7, (0, .85, 0), .05), ((.2, -6.5, 3.8), 1.7, (0, -.1, .42), .12), ((-2.9, -1.4, 2.2), 1.7, (.34, 0, 0), .05), ((2.9, -7.4, 3.2), 1.3, (-.15, .15, -.12), .1), ((-.8, -.4, 5.5), 1.4, (0, 0, -.14), .04)])
crumple(bed, [((3.0, 7.4, 2.9), 1.7, (-.32, -.1, -.05), .1), ((-3.0, 2.4, 3.2), 1.5, (.28, 0, -.08), .08)])
pose(bed, (0, .03, 0), (0, -1.0, .4), (0, 4, 1))
body = list(g.pieces); PO = (0, 0, -.3), (-2.2, -2.5, 0); pose(body, *PO)
at = lambda sg, y: (Matrix.Translation(PO[0]) @ Euler([math.radians(a) for a in PO[1]]).to_matrix().to_4x4()) @ Vector((sg * 2.45, y, AZ))
K = 1.15; hz = max(.56, at(-1, RA).z); print("HUB z", at(-1, RA).z)
hub = [g.cyl((-2.35, RA, 0), .56, .36, "rust", 16, (0, 90, 0), bevel=.03), g.cyl((-2.58, RA, 0), .27, .2, "steel_dark", 10, (0, 90, 0), bevel=0)] + [g.cyl((-2.6, RA + .38 * math.cos(a), .38 * math.sin(a)), .035, .2, "steel", 5, (0, 90, 0), bevel=0) for a in [2 * math.pi * i / 6 for i in range(6)]]
pose(hub, (0, 0, hz)); R_ = 1.07 * K
wheel((2.45, FA, R_ - .14 * K), 1, .14, -17, 4, cap=False, k=K); wheel((-2.45, FA, R_ - .2 * K), -1, .2, -15, 3, cap=False, k=K); wheel((2.45, RA, R_ - .3 * K), 1, .3, 0, 3, cap=False, k=K)
V = [("front", (.75, -1, .42), .78, None), ("back", (-.8, 1, .5), .8, None), ("side", (1, -.05, .12), .75, None), ("close", (.5, -1, .4), .42, (.5, -7, 2.8)), ("cabin", (1, -.45, .4), .36, (.8, -1, 3.8)), ("bed", (.5, 1, .75), .5, (0, 6, 2.5))]
outward(); ground(g.pieces); report(); slim(8990)
if "--count" in sys.argv: sys.exit()
g.finish("WreckedPickup", tris=9000, tex=2048, preview="--preview" in sys.argv, views=V, samples=32)
