"""The driveable 4x4: a survivor-built flatbed. Lifted, matched wheels, barred glass, armour on the doors. Driver on the left (+X)."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from drive_kit import *
g.start(77); std_mats(); r = g.rng
FA, RA, HZ, R, TX = -5.2, 4.9, 1.55, 1.55, 2.72
M = g.MATS; M["trim"] = ("plain", (112, 101, 86), (82, 74, 64), {"rough": .75}); M["mustard"] = ("paint", (150, 112, 48), (112, 82, 36), {"rust": .36}); M["seat"] = ("cloth", (92, 66, 46), (58, 42, 31), {"rough": .7}); M["rebar"] = ("metal", (74, 66, 60), (46, 41, 38), {"rust": .5, "rough": .7})
M["lens"] = ("plain", (212, 208, 190), (160, 158, 146), {"rough": .2}); M["cream"] = ("paint", (164, 156, 134), (128, 120, 102), {"rust": .4}); M["gauge"] = ("plain", (190, 176, 140), (150, 138, 108), {"rough": .4})
side = Mask("side", -9, 9, 0, 8.4, 90); top = Mask("top", -4, 4, -9, 9, 90)
side.line(rpoly([(-2.2, 2.3), (1.2, 2.3), (1.2, 6.98), (-1.72, 6.98), (-2.2, 5.0)], .12), .03, 0, 1, True)
for y, z, a, b, v in ((-2.6, 2.1, 1.2, .5, .9), (1.6, 2.2, 1, .7, .8), (-7.7, 2.5, .7, .6, .7), (-3.2, 2.2, .8, .7, .8), (7.8, 3.2, .7, .6, .8)): side.blob(y, z, a, b, v)
top.line([(-1.7, -2.75), (-1.62, -7.2), (1.62, -7.2), (1.7, -2.75)], .03, 0, 1, True)
for x, y, a, b, v in ((-1.1, -6.7, .8, .6, .8), (1.3, -3.4, .7, .8, .6), (2.6, -4.0, .6, .9, .6)): top.blob(x, y, a, b, v)
P = "truck_teal"; body_paint(P, (54, 82, 87), side, top, False, .3, (98, 118, 116))

# ================= body: frame, nose, guards, bed
for s in (1, -1):
    g.box((s * 1.25, -.1, 2.0), (.32, 15.9, .46), "steel_dark")
    for y in (FA, RA):
        for i in range(3): g.tube([(s * 1.75, y - 1.45 + i * .3, 2.12 - i * .05), (s * 1.75, y, 1.78 - i * .09), (s * 1.75, y + 1.45 - i * .3, 2.12 - i * .05)], .06, "steel_dark", 4)
        g.tube([(s * 1.95, y + .35, 1.5), (s * 1.5, y + .75, 2.9)], .1, "mustard", 6)
for y in (FA, RA):
    g.cyl((0, y, HZ), .17, 5.0, "steel_dark", 8, (0, 90, 0)); g.lathe((.35, y, HZ), [(.17, -.55), (.45, -.3), (.52, 0), (.45, .3), (.17, .55)], "steel_dark", 10, (0, 90, 0))
g.tube([(.35, FA + .4, 1.6), (.1, -1, 2.0), (.35, RA - .4, 1.6)], .1, "steel", 6); g.box((0, -1.2, 2.0), (1.5, 2.2, .7), "steel_dark"); g.box((0, 1.4, 1.85), (2.2, .3, .3), "steel_dark")
def nose(y, h, w): return [(x, y, z) for x, z in ((-w, 2.3), (-w, h - .26), (-w + .24, h), (-.62, h + .05), (-.5, h + .13), (.5, h + .13), (.62, h + .05), (w - .24, h), (w, h - .26), (w, 2.3))]
b = loftbm([nose(-7.82, 4.08, 1.78), nose(-7.62, 4.27, 1.84), nose(-5.4, 4.47, 1.98), nose(-2.55, 4.74, 2.14)])
b = boo(b, ext(rpoly([(-1.4, 2.62), (1.4, 2.62), (1.4, 3.86), (-1.4, 3.86)], .1), -8.2, -7.45, "Y")); emit(b, P, "liner")
for i in range(11): x = -1.25 + i * .25; g.tube([(x, -7.84, 2.56), (x, -7.84, 3.92)], .045, "rebar", 5)
for z in (2.55, 3.93): bar((-1.5, -7.86, z), (1.5, -7.86, z), .1, .12, "steel", bevel=.02)
for s in (1, -1):
    for i in range(5): g.box((s * (1.98 + .022 * i), -5.3 + i * .42, 4.02 + .035 * i), (.07, .11, .5), "liner", (18, 0, 0), bevel=0); g.box((s * (2.01 + .022 * i), -5.22 + i * .42, 4.02 + .035 * i), (.05, .05, .52), P, (18, 0, 0), bevel=0)
    g.box((s * 1.86, -7.0, 4.24), (.14, .3, .1), "steel", bevel=.02); g.box((s * 1.98, -3.3, 4.56), (.12, .36, .1), "steel", bevel=.02)
W(g.prism((0, -4.9, 4.5), [(-.62, 0), (.62, 0), (.5, .36), (-.5, .36)], 1.5, "steel", (4, 0, 0), .03)); g.box((0, -5.68, 4.78), (.9, .1, .22), "liner", bevel=0); bolts([(x, y, 4.62 + (y + 4.9) * .07) for x in (-.72, .72) for y in (-5.5, -4.9, -4.3)], "Z", .05)
# angular front guards: flat top, straight-cut arch with a rolled bar round it
arch = lambda yc, k=0.0: [(yc + 1.95 + k, 1.9), (yc + 1.62 + k, 2.72 + k * .4), (yc + 1.0 + k * .4, 3.32 + k), (yc - 1.0 - k * .4, 3.32 + k), (yc - 1.62 - k, 2.72 + k * .4), (yc - 1.95 - k, 2.2)]
for s in (1, -1):
    a, c = sorted((s * 1.8, s * 3.36)); emit(ext([(-7.95, 2.2), (-7.95, 3.42), (-7.6, 3.82), (-2.62, 3.86), (-2.62, 1.9)] + arch(FA), a, c), P)
    g.tube([(s * 3.36, y, z) for y, z in arch(FA)], .085, "steel_dark", 6)
    g.box((s * 2.95, -6.9, 3.88), (.16, .34, .14), "lens_amber", bevel=.03)
    lamp((s * 2.6, -8.02, 2.88), .46); bolts([(s * 3.38, y, 3.62) for y in (-7.3, -6.2, -5.2, -4.2, -3.1)], "X")
# bumper, bull bar, winch
bp = [(-3.4, -7.9), (-3.4, -8.3), (-2.3, -8.85), (2.3, -8.85), (3.4, -8.3), (3.4, -7.9)]; W(emit(ext(bp, 1.72, 2.36, "Z"), "steel")); emit(ext([(p[0] * .985, p[1] * .998 - .03) for p in bp], 1.94, 2.12, "Z"), "mustard")
T = .115
g.tube([(-1.65, -8.6, 2.3), (-1.65, -8.86, 3.5), (-1.62, -8.84, 3.95), (-1.35, -8.8, 4.2), (1.35, -8.8, 4.2), (1.62, -8.84, 3.95), (1.65, -8.86, 3.5), (1.65, -8.6, 2.3)], T, "steel_dark", 8)
g.tube([(-1.64, -8.84, 3.42), (1.64, -8.84, 3.42)], T * .8, "steel_dark", 6)
for s in (1, -1): g.tube([(s * 1.64, -8.84, 3.42), (s * 2.6, -8.68, 3.5), (s * 3.12, -8.44, 3.34), (s * 3.22, -8.3, 2.95), (s * 3.2, -8.25, 2.3)], T * .85, "steel_dark", 7); g.tube([(s * 1.6, -8.7, 3.0), (s * 1.5, -7.9, 2.5)], .08, "steel_dark", 5)
for s in (1, -1):
    g.box((s * .82, -8.62, 2.62), (.2, .6, .6), "mustard", bevel=.04); g.tube([(s * 2.0 + .17 * math.cos(a), -8.95, 1.95 + .2 * math.sin(a)) for a in [i * math.pi / 5 for i in range(10)]], .055, "paint_red", 5, True)
g.lathe((0, -8.62, 2.62), [(.27, -.72), (.27, -.62), (.17, -.6), (.21, -.3), (.21, .3), (.17, .6), (.27, .62), (.27, .72)], "steel", 12, (0, 90, 0)); g.tube([(.3, -8.8, 2.7), (.2, -8.98, 2.4), (.12, -9.0, 2.2)], .03, "steel", 4); g.tube([(.12, -9.0, 2.2), (.2, -9.02, 2.05), (.1, -9.02, 1.95), (.0, -9.02, 2.05)], .045, "paint_red", 5)
# flatbed
B0, B1 = 2.6, 8.3
for y in (3.0, 4.6, 6.2, 7.9): g.box((0, y, 3.16), (6.5, .22, .24), "steel_dark", bevel=.02)
for s in (1, -1): g.box((s * 1.25, 5.4, 2.62), (.26, 5.6, .8), "steel_dark"); g.box((s * 3.3, 5.45, 3.28), (.14, 5.75, .36), P)
for i in range(9): g.plank((-2.84 + i * .71, 5.45, 3.34), (.66, 5.6, .12), "wood_old" if i % 4 else "wood", warp=.015, chip=.03)
RM = [(1, 1), (0, 0)]
for s in (1, -1):
    for y in (2.75, 4.5, 6.3, 8.1): g.box((s * 3.24, y, 4.2), (.17, .17, 1.95), "steel_dark", bevel=.02)
    g.tube([(s * 3.24, 2.7, 5.2), (s * 3.24, 8.15, 5.2)], .1, "steel_dark", 6)
    pan = lambda y, m, w=1.62: g.box((s * 3.25, y, 4.28), (.07, w, 1.5), m, (s * .6, 0, 0), bevel=.015)
    W(pan(3.62, P)); W(pan(7.2, P))                                                     # end panels: sheet; the middle one: boards
    for j in range(3): g.plank((s * 3.25, 5.4, 3.76 + j * .52), (.1, 1.66, .47), "wood", warp=.02, chip=.03)
    bolts([(s * 3.31, y + dy, z) for y in (3.62, 7.2) for dy in (-.68, .68) for z in (3.68, 4.88)], "X")
    for y in (3.62, 7.2): bar((s * 3.3, y - .6, 3.7), (s * 3.3, y + .6, 4.86), .08, .05, P, bevel=0)
    # rear guard hugging the tyre, mud flap
    a, c = sorted((s * 2.1, s * 3.36)); ou, inn = arch(RA, .12), arch(RA, .02); emit(ext(ou + inn[::-1], a, c), P); g.tube([(s * 3.36, y, z) for y, z in arch(RA, .07)], .07, "steel_dark", 6)
    g.box((s * 2.75, RA + 2.08, 1.62), (1.1, .06, 1.2), "rubber", (-4, 0, 0), bevel=0)
# headboard: ladder frame with bars, protects the cab
for s in (1, -1): g.box((s * 2.7, 2.68, 5.0), (.18, .18, 3.5), "steel_dark", bevel=.02)
for z in (5.3, 6.7): g.tube([(-2.75, 2.68, z), (2.75, 2.68, z)], .09, "steel_dark", 6)
for i in range(9): x = -2.2 + i * .55; g.tube([(x, 2.68, 5.3), (x, 2.68, 6.7)], .04, "rebar", 5)
# tailgate, rear bumper and lamps
W(g.box((0, 8.26, 4.05), (6.2, .12, 1.3), "mustard", bevel=.03)); [W(g.box((x, 8.34, 4.05), (.14, .08, 1.2), "mustard", bevel=.02)) for x in (-2.6, -1.3, 0, 1.3, 2.6)]
both(lambda s: g.tube([(s * 3.2, 8.22, 5.05), (s * 3.05, 8.4, 4.75), (s * 2.95, 8.36, 4.5)], .035, "steel", 4)); g.box((0, 8.36, 4.55), (.5, .08, .16), "steel_dark", bevel=.02)
W(g.box((0, 8.3, 2.2), (6.3, .36, .5), "steel", bevel=.05)); g.box((0, 8.62, 2.02), (.32, .5, .24), "steel_dark"); g.lathe((0, 8.78, 2.14), [(.07, 0), (.07, .1), (.13, .2), (.09, .32), (0, .34)], "steel", 8)
for s in (1, -1):
    g.box((s * 2.72, 8.3, 2.82), (.8, .16, .5), "steel_dark", bevel=.03); g.box((s * 2.86, 8.4, 2.82), (.42, .08, .36), "lens_red", bevel=.03); g.box((s * 2.5, 8.4, 2.82), (.22, .08, .36), "lens_amber", bevel=.03)
    for z in (2.72, 2.94): g.tube([(s * 2.34, 8.5, z), (s * 3.1, 8.5, z)], .025, "steel_dark", 4)
g.box((0, 8.4, 2.78), (1.1, .04, .46), "cream", bevel=.02)
# cargo: the trunk locker, spare wheel, rope, cans
W(g.box((0, 3.6, 4.02), (5.3, 1.35, 1.2), "steel", bevel=.05)); g.box((0, 3.6, 4.68), (5.4, 1.44, .14), "steel_dark", bevel=.03); both(lambda s: g.box((s * 1.6, 4.32, 4.5), (.26, .1, .36), "brass", bevel=.02)); g.box((0, 4.33, 4.46), (.2, .12, .26), "gunmetal", bevel=.03)
n = len(g.pieces); wheel((0, 0, 0), 1, cap=False, rim="mustard", segs=20, k=1.36)
for o in g.pieces[n:]: o.matrix_world = Matrix.Translation((-1.2, 6.6, 3.92)) @ Euler((0, math.radians(-90), .4)).to_matrix().to_4x4() @ o.matrix_world
for i in range(3): g.tube([(1.5 + (.62 - .05 * i) * math.cos(a), 5.4 + (.62 - .05 * i) * math.sin(a), 3.48 + i * .13) for a in [k * math.pi / 6 for k in range(12)]], .075, "cloth", 5, True)
jerry((1.1, 7.6, 3.42), (0, 0, 6)); jerry((1.1, 7.15, 3.42), (0, 0, 3), "paint_green"); g.box((2.35, 7.3, 3.72), (.95, 1.4, .62), "paint_green", (0, 0, 2), bevel=.04)
# between cab and bed: exhaust stack on the right, air tank on the left, tool boxes under the bed
g.tube([(-1.2, -1.5, 1.7), (-2.0, .8, 1.7), (-2.62, 2.0, 1.95), (-2.72, 2.32, 2.5), (-2.72, 2.32, 7.75), (-2.72, 2.44, 8.05), (-2.72, 2.72, 8.25)], .15, "rust", 9); g.lathe((-2.72, 2.32, 4.9), [(.23, -1.5), (.25, -1.45), (.25, 1.45), (.23, 1.5)], "steel", 10)
for i in range(6): g.box((-2.9, 2.18, 3.75 + i * .46), (.12, .12, .24), "liner", (0, 0, 45), bevel=0)
for z in (3.3, 6.5): bar((-2.72, 2.32, z), (-2.7, 2.68, z), .4, .07, "steel_dark", bevel=0)
g.lathe((2.6, 2.32, 3.9), [(.1, -1.0), (.24, -.92), (.27, -.75), (.27, .75), (.24, .92), (.1, 1.0)], "paint_red", 12); both(lambda s: g.cyl((2.6, 2.32, 3.9 + s * .5), .285, .08, "steel_dark", 12, bevel=0))
for s in (1, -1): W(g.box((s * 2.75, 2.35, 2.35), (.95, .95, .95), "steel", bevel=.04)); g.box((s * 3.25, 2.35, 2.5), (.05, .3, .14), "steel_dark", bevel=.01)
# side steps
for s in (1, -1): g.box((s * 3.05, -.45, 1.62), (.75, 3.6, .1), "steel", bevel=.02); [g.tube([(s * 2.75, y, 1.62), (s * 1.4, y, 2.0)], .07, "steel_dark", 5) for y in (-1.8, .9)]; [g.box((s * 3.05, -1.9 + i * .48, 1.69), (.6, .07, .05), "steel_dark", bevel=0) for i in range(7)]
take("TruckBody")

# ================= cab: shell, doors, roof rack, everything inside
def ring(w, a, b, z, c=.2): return [(x, y, z) for x, y in ((-w + c, a), (w - c, a), (w, a + c), (w, b - c), (w - c, b), (-w + c, b), (-w, b - c), (-w, a + c))]
def shell(t):
    z0, z1 = (1.95, 7.36) if not t else (2.16, 7.2)
    return loftbm([ring(3.0 - t, -2.6 + t, 1.98 - t, z0), ring(3.1 - t, -2.6 + t, 1.98 - t, 4.72), ring(2.84 - t, -2.02 + t, 1.9 - t, 7.06 - t * .5), ring(2.62 - t, -1.76 + t, 1.7 - t, z1 - .07), ring(2.1 - t, -1.3 + t, 1.2 - t, z1)])
SW = rpoly([(-1.98, 4.98), (.98, 4.98), (.98, 6.78), (-1.52, 6.78)], .12); WS = lambda s: rpoly([(s * .09, 4.98), (s * 2.6, 4.98), (s * 2.42, 6.78), (s * .09, 6.78)], .1); RW = rpoly([(-2.1, 5.2), (2.1, 5.2), (2.0, 6.6), (-2.0, 6.6)], .12)
c = boo(shell(0), ext(SW, -4, 4)); c = boo(c, ext(RW, 1, 3, "Y"))
for s in (1, -1): c = boo(c, ext(WS(s), -4, -1, "Y"))
c = boo(c, shell(.15), m=2)            # last: hollowed first, the inside would be an island and its faces get turned round
emit(c, P, "black_trim", "trim")
xs = lambda z: 3.1 - .26 * (z - 4.72) / 2.34; yf = lambda z: -2.6 + .58 * (z - 4.72) / 2.34
W(emit(loftbm([ring(2.72, -1.86, 1.76, 7.3), ring(2.6, -1.72, 1.64, 7.42), ring(2.1, -1.3, 1.2, 7.46)]), "cream"))
for s in (1, -1):
    W(g.box((s * 3.13, -.52, 3.5), (.09, 2.9, 1.62), "steel", (s * .8, 0, 0), bevel=.02)); bolts([(s * 3.19, y, z) for y in (-1.78, -.52, .74) for z in (2.86, 4.14)], "X", .06)
    W(g.box((s * 3.18, -.52, 3.86), (.03, 2.86, .2), "mustard", (s * .8, 0, 0), bevel=0))
    g.box((s * 3.18, .86, 4.52), (.1, .5, .13), "steel_dark", bevel=.03)
    for z in (2.8, 4.45): g.cyl((s * 3.1, -2.24, z), .07, .34, "steel_dark", 6, bevel=0)
    for z in (5.55, 6.2): g.tube([(s * (xs(z) + .06), -2.0 + (z - 5) * .26, z), (s * (xs(z) + .06), 1.06, z)], .05, "rebar", 5)
    for z, e in ((4.9, 0), (6.86, 0)): bar((s * (xs(z) + .03), -2.06 if z < 5 else -1.54, z), (s * (xs(z) + .03), 1.04, z), .07, .1, "steel_dark", bevel=0)
    # mirror
    g.tube([(s * 3.02, -2.3, 4.95), (s * 3.5, -2.5, 5.1), (s * 3.52, -2.5, 5.9), (s * 2.92, -2.02, 6.35)], .04, "steel_dark", 5); g.box((s * 3.55, -2.48, 5.55), (.5, .1, .82), "steel_dark", (0, 0, s * -8), bevel=.05); g.box((s * 3.55, -2.42, 5.55), (.42, .03, .74), "chrome", (0, 0, s * -8), bevel=0)
    # wiper
    g.tube([(s * .5, -2.66, 4.84), (s * 1.3, -2.56, 5.2), (s * 1.9, -2.5, 5.38)], .025, "black_trim", 4)
g.box((0, -2.33, 5.88), (.2, .1, 2.0), "steel_dark", (-14, 0, 0), bevel=.02)
# raised armour visor over the windscreen, on struts
W(g.box((0, -2.62, 7.24), (5.1, 1.25, .09), "steel", (-14, 0, 0), bevel=.02)); g.box((0, -2.6, 7.3), (5.12, .24, .03), "mustard", (-14, 0, 0), bevel=0); both(lambda s: g.tube([(s * 2.4, -2.98, 7.1), (s * 2.72, -2.12, 6.55)], .05, "steel_dark", 5)); bolts([(x, -2.24, 7.4) for x in (-2.2, -1.1, 0, 1.1, 2.2)], "Z", .06)
# rack
for s in (1, -1):
    g.tube([(s * 2.45, -1.75, 7.95), (s * 2.45, 1.72, 7.95)], .08, "steel_dark", 6); g.tube([(s * 2.45, -1.7, 8.3), (s * 2.45, 1.7, 8.3)], .06, "steel_dark", 6)
    for y in (-1.7, 0, 1.68): g.tube([(s * 2.45, y, 7.3), (s * 2.45, y, 8.3)], .06, "steel_dark", 5)
for y in (-1.75, -.9, 0, .85, 1.7): g.tube([(-2.45, y, 7.95), (2.45, y, 7.95)], .055, "steel_dark", 5)
for y in (-1.72, 1.7): g.tube([(-2.45, y, 8.3), (2.45, y, 8.3)], .06, "steel_dark", 6)
for x in (-1.8, -.6, .6, 1.8): lamp((x, -1.92, 8.18), .27, guard=False)
g.lathe((0, .95, 8.32), [(.1, -2.0), (.32, -1.95), (.36, -.8), (.33, 0), (.37, .9), (.32, 1.95), (.1, 2.0)], "tarp", 12, (0, 90, 0), jitter=.05); both(lambda s: g.tube([(s * 1.1, .95 + .4 * math.cos(a), 8.32 + .4 * math.sin(a)) for a in [i * math.pi / 5 for i in range(10)]], .04, "leather", 4, True))
W(g.box((-1.3, -.5, 8.28), (1.6, 1.2, .56), "wood", (0, 0, 3), bevel=.03)); [g.box((-1.3 + x, -.5, 8.28), (.12, 1.26, .62), "wood_dark", (0, 0, 3), bevel=.02) for x in (-.6, .6)]; jerry((1.0, .02, 8.2), (90, 0, 3)); jerry((2.0, .0, 8.2), (90, 0, -2))
# snorkel up the right pillar
g.tube([(-1.95, -3.7, 4.05), (-2.5, -3.2, 4.15), (-3.02, -2.72, 4.5), (-3.12, -2.5, 5.0), (-2.95, -2.1, 6.9), (-2.92, -2.02, 7.5)], .14, "plastic", 8); g.box((-2.92, -2.1, 7.72), (.36, .5, .46), "plastic", bevel=.08)
# ---- inside
g.box((0, -.3, 2.22), (5.7, 4.3, .08), "rubber", bevel=0)
g.loft([[(x, -1.62, 3.55), (x, -1.38, 3.7), (x, -1.36, 4.3), (x, -1.55, 4.5), (x, -2.46, 4.62), (x, -2.46, 3.5)] for x in (-2.86, -1.4, 0, 1.4, 2.86)], "trim", bevel=0, jitter=.015)
W(g.box((-1.45, -1.35, 4.0), (2.1, .06, .5), "steel", bevel=.02)); g.box((-1.45, -1.3, 4.14), (.4, .06, .07), "steel_dark", bevel=.01)
D = 1.45                                                 # driver's middle
g.prism((D, -1.58, 4.42), [(-.88, 0), (.88, 0), (.84, .56), (.55, .72), (-.55, .72), (-.84, .56)], .5, "trim", (0, 0, 0), .04)
for x, q in ((-.46, .24), (.46, .24), (0, .17)):
    z = 4.82 if x else 4.86
    g.cyl((D + x, -1.31, z), q, .06, "chrome", 14, (90, 0, 0), bevel=0); g.cyl((D + x, -1.275, z), q * .86, .02, "gauge", 14, (90, 0, 0), bevel=0)
    a = 2.2 if x < 0 else (.9 if x else 1.6); bar((D + x, -1.255, z), (D + x + q * .7 * math.cos(a), -1.255, z + q * .7 * math.sin(a)), .02, .035, "paint_red", bevel=0)
    for i in range(7): a = math.radians(-30 + i * 40); g.box((D + x + q * .7 * math.cos(a), -1.262, z + q * .7 * math.sin(a)), (.05, .008, .018), "black_trim", (0, -math.degrees(a), 0), bevel=0)
g.box((0, -1.34, 4.05), (.86, .12, .42), "black_trim", bevel=.02); both(lambda s: g.cyl((s * .32, -1.25, 3.98), .06, .08, "chrome", 8, (90, 0, 0), bevel=0)); g.box((0, -1.27, 4.12), (.4, .02, .13), "lens_amber", bevel=0)
for i in range(4): g.tube([(.62 + i * .1, -1.34, 4.02), (.62 + i * .1, -1.24, 4.07)], .018, "chrome", 4)
for x, w in ((-2.45, .3), (.0, .3)): g.box((x, -1.38, 4.32), (w, .05, .13), "liner", bevel=0)
g.box((-1.2, -2.0, 4.6), (1.15, .75, .02), "cream", (-6, 0, 12), bevel=0); g.box((.3, -1.9, 4.62), (.42, .3, .14), "leather", (-6, 0, -20), bevel=.02)     # folded map and a wallet on the dash
g.tube([(D, -1.5, 4.32), (D, -.9, 4.62)], .09, "black_trim", 8); g.tube([(D - .1, -1.1, 4.42), (D - .5, -1.02, 4.52)], .025, "chrome", 4)
for x in (-.42, 0, .42): g.tube([(D + x, -2.2, 3.1), (D + x, -1.95, 2.75)], .03, "steel_dark", 4); g.box((D + x, -1.92, 2.72), (.26, .07, .3), "rubber", (-35, 0, 0), bevel=.02)
for x in (D, -D): seat(x, .42, 2.5, 1.95, back=1.75, lean=.13); g.box((x, .45, 2.42), (1.7, 1.3, .42), "steel_dark", bevel=.03)
g.box((0, .1, 2.62), (.72, 2.1, .7), "steel_dark", bevel=.05); g.tube([(0, -.65, 2.95), (.03, -.75, 3.45), (.08, -.72, 3.75)], .035, "chrome", 5); g.lathe((.08, -.72, 3.8), [(0, -.09), (.08, -.05), (.1, .02), (.06, .09), (0, .1)], "wood_dark", 8); g.tube([(.18, .2, 2.95), (.18, -.25, 3.15)], .04, "black_trim", 5); g.box((-.05, .55, 3.06), (.42, .36, .18), "paint_red", bevel=.03)
for s in (1, -1):
    W(g.box((s * 2.86, -.5, 3.7), (.08, 2.7, 1.7), "trim", bevel=.02)); g.box((s * 2.78, -.3, 3.95), (.14, 1.1, .16), "leather", bevel=.04); g.tube([(s * 2.78, -1.15, 4.4), (s * 2.7, -1.15, 4.4), (s * 2.7, -.85, 4.45)], .03, "chrome", 5)
    g.box((s * 1.4, -1.66, 6.86), (1.7, .5, .07), "trim", (20, 0, 0), bevel=.03)
g.box((0, -1.95, 6.55), (.9, .06, .3), "black_trim", bevel=.04); g.box((0, -1.915, 6.55), (.8, .01, .22), "chrome", bevel=0)
take("TruckCab")

# ================= glass: one sheet per window
def pane(pts, n, t=.03):
    n = Vector(n).normalized() * t; k = len(pts); v = [Vector(p) for p in pts]; g.mesh(v + [p + n for p in v], [tuple(range(k)), tuple(range(k, 2 * k))] + [(i, (i + 1) % k, (i + 1) % k + k, i + k) for i in range(k)], "glass", bevel=0)
for s in (1, -1):
    pane([(x, yf(z) + .07, z) for x, z in WS(s)[::4] + []], (0, 1, 0)); pane([(s * (xs(z) - .08), y, z) for y, z in SW[::4]], (1, 0, 0))
pane([(x, 1.88, z) for x, z in RW[::4]], (0, 1, 0)); take("TruckGlass")

tyre(R, 1.12, "mustard"); take("TruckWheel")
# steering wheel flat round its own centre: +Z is towards the driver, -Y is the top of the rim
g.tube([(.6 * math.cos(a), .6 * math.sin(a), 0) for a in [i * math.pi / 12 for i in range(24)]], .055, "leather", 7, True)
for a in (.25, math.pi - .25, 1.5 * math.pi - math.pi): g.tube([(.08 * math.cos(a), .08 * math.sin(a), -.05), (.58 * math.cos(a), .58 * math.sin(a), 0)], .04, "steel_dark", 5)
g.lathe((0, 0, -.08), [(.08, -.1), (.15, 0), (.15, .08), (.08, .13), (0, .13)], "black_trim", 10); g.tube([(-.4, .47, .03), (-.18, .6, .04), (.05, .62, .04)], .065, "tape", 6); take("TruckSteering")

V = [("front", (.0, -1, .16), .98, None), ("rear", (.0, 1, .2), .98, None), ("side", (1, 0, .1), .98, None), ("threequarter", (.8, -1, .42), .95, None), ("rear_threequarter", (-.85, 1, .5), .97, None), ("driver", (D, .62, 6.0), None, (D - .1, -4, 4.7)), ("cab", (.12, 1.0, 6.35), None, (.3, -3, 3.2)), ("wheel", (1, -.35, .1), .3, (2.7, -5.2, 1.7))]
done({"name": "Truck", "TruckWheel": [((s * TX, y, HZ), (0, 0, 0 if s > 0 else 180)) for s in (1, -1) for y in (FA, RA)], "TruckSteering": [((D, -.84, 4.7), (-64, 0, 0))]}, V, {"TruckBody": 2048, "TruckCab": 2048, "TruckWheel": 1024, "TruckSteering": 256, "TruckGlass": 64})
