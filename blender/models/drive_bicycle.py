"""The driveable bicycle: an old work bike kept running, wire basket in front, crate on the rack."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bike_kit import *
g.start(63); std_mats(); M = g.MATS
M["sage"] = ("paint", (84, 104, 78), (60, 76, 57), {"rust": .4}); M["lens"] = ("plain", (212, 208, 190), (160, 158, 146), {"rough": .2}); M["saddle"] = ("plain", (92, 60, 38), (56, 36, 24), {"rough": .55}); M["cream"] = ("paint", (170, 160, 136), (132, 122, 102), {"rust": .3})
FY, RY, HZ, R, w = -2.05, 1.85, 1.2, 1.2, .24
HD, SEAT, BB = (0, -1.32, 2.95), (0, .62, 3.0), (0, .12, 1.12)            # head, top of the seat tube, crank
g.cyl((0, -1.36, 2.78), .11, .72, "sage", 10, (21, 0, 0)); g.tube([(0, -1.28, 2.95), SEAT], .07, "sage", 8); g.tube([(0, -1.42, 2.55), BB], .08, "sage", 8); g.tube([BB, (0, .7, 3.25)], .07, "sage", 8); g.tube([(0, .68, 3.2), (0, .76, 3.52)], .045, "chrome", 8); g.cyl(BB, .13, .34, "steel_dark", 10, (0, 90, 0))
for s in (1, -1): g.tube([(s * .06, .16, 1.12), (s * .2, .7, 1.15), (s * .22, RY, HZ)], .045, "sage", 6); g.tube([(s * .05, .62, 2.92), (s * .2, 1.0, 2.35), (s * .22, RY, HZ)], .04, "sage", 6); g.cyl((s * .25, RY, HZ), .07, .1, "steel", 6, (0, 90, 0), bevel=0)
for y in (-.9, .2): g.tube([(.085 * math.cos(a), y, 2.965 + .085 * math.sin(a)) for a in [i * math.pi / 4 for i in range(8)]], .02, "tape", 3, True)
# cranks, pedals, chain with a guard
chain(BB[1], BB[2], .34, RY, HZ, .16, .2); g.cyl(BB, .05, .62, "steel", 8, (0, 90, 0), bevel=0)
for s, d in ((1, 1), (-1, -1)): bar((s * .3, .12, 1.12), (s * .32, .12 - d * .5, 1.12 + d * .18), .06, .09, "chrome", bevel=.01); g.box((s * .5, .12 - d * .5, 1.12 + d * .18), (.34, .26, .07), "rubber", (d * 6, 0, 0), bevel=.02)
W(g.prism((.27, .95, 1.36), [(-1.0, -.06), (.85, .02), (.8, .14), (-.95, .22)], .04, "sage", (0, 0, 90), .01)); g.tube([(-.24, RY - .05, HZ), (-.34, RY + .1, .62), (-.42, RY + .22, .16)], .035, "steel", 5)
# saddle on springs
g.loft([[(x * a, y, 3.62 + z) for x, z in ((-1, -.04), (-.8, .06), (-.3, .1), (.3, .1), (.8, .06), (1, -.04), (.6, -.08), (-.6, -.08))] for y, a in ((.18, .06), (.24, .12), (.55, .16), (.85, .3), (1.08, .38), (1.22, .34), (1.28, .2))], "saddle", smooth=60); both(lambda s: coil((s * .24, 1.08, 3.32), (s * .24, 1.1, 3.56), .08, 3)); g.tube([(-.24, 1.08, 3.33), (0, .76, 3.42), (.24, 1.08, 3.33)], .03, "steel", 5); g.tube([(0, .76, 3.45), (0, .35, 3.55)], .03, "steel", 5)
g.box((0, 1.28, 3.42), (.42, .2, .22), "leather", bevel=.04)
# rear guard, rack, crate with a bag and a bottle
fender(RY, HZ, 1.29, .34, -8, 135, "sage", 9, .03)
for s in (1, -1): g.tube([(s * .36, .95, 2.68), (s * .36, 2.75, 2.72)], .035, "steel_dark", 5); g.tube([(s * .36, 2.4, 2.7), (s * .24, RY + .05, HZ)], .03, "steel_dark", 5); g.tube([(s * .2, RY, HZ), (s * .16, RY + .9, 2.12)], .018, "steel", 3)
for y in (1.0, 1.55, 2.1, 2.7): g.tube([(-.36, y, 2.7), (.36, y, 2.7)], .03, "steel_dark", 4)
g.box((0, 1.95, 2.79), (.96, 1.2, .06), "wood_old", bevel=0)
for z in (2.9, 3.14):
    for y in (1.36, 2.54): g.box((0, y, z), (.98, .05, .19), "wood", bevel=.01)
    for s in (1, -1): g.box((s * .47, 1.95, z), (.05, 1.18, .19), "wood", bevel=.01)
W(g.box((-.12, 1.85, 3.12), (.58, .74, .56), "tarp", (0, 0, -9), bevel=.13, jitter=.07)); g.lathe((.3, 2.25, 2.82), [(.13, 0), (.14, .04), (.14, .5), (.05, .64), (.05, .74), (0, .75)], "glass", 10); g.tube([(-.5, 1.6, 3.2), (-.1, 1.7, 3.44), (.5, 1.55, 3.2)], .03, "rubber", 4)
g.box((0, RY + 1.36, 1.62), (.2, .1, .16), "steel_dark", bevel=.02); g.box((0, RY + 1.42, 1.62), (.16, .04, .12), "lens_red", bevel=.01); g.lathe((-.12, -.75, 1.98), [(.13, -.36), (.14, -.3), (.14, .3), (.07, .4), (.07, .46), (0, .47)], "paint_blue", 10, (38, 0, 0))
take("BicycleBody")
# ---- fork, bars, basket. Axis through (0, -1.36, 2.78), leaning 21 degrees
F = Vector((0, FY, HZ)); U = Vector((0, math.sin(math.radians(21)), math.cos(math.radians(21))))
for s in (1, -1): g.tube([(s * .2, FY, HZ), (s * .2, -1.86, 1.75), (s * .17, -1.56, 2.36), (s * .06, -1.5, 2.44)], .045, "sage", 7); g.cyl((s * .24, FY, HZ), .07, .1, "steel", 6, (0, 90, 0), bevel=0); g.tube([(s * .2, FY, HZ), (s * .15, FY - .95, 2.0)], .018, "steel", 3)
g.tube([(0, -1.5, 2.42), (0, -1.12, 3.42)], .055, "chrome", 8); fender(FY, HZ, 1.29, .32, 58, 165, "sage", 8, .03); g.tube([(0, -1.14, 3.36), (0, -1.36, 3.42)], .06, "chrome", 7)
bars([(0, -1.36, 3.42), (.3, -1.34, 3.44), (.62, -1.16, 3.66), (.95, -.75, 3.7), (1.05, -.4, 3.66)], .36, .038, "chrome"); g.lathe((.42, -1.28, 3.56), [(.11, 0), (.11, .04), (.07, .1), (0, .11)], "chrome", 12)
lamp((0, -1.95, 2.62), .16, (0, -1, -.08), guard=False); bar((0, -1.5, 2.6), (0, -1.9, 2.62), .06, .05, "steel_dark", bevel=0)
BX, BA, BB2, Z0, Z1 = .5, -2.42, -1.62, 2.86, 3.44                        # wire basket
for z, k in ((Z0, .86), (3.05, .91), (3.24, .95), (Z1, 1.0)): g.tube([(BX * k * a, (BA + BB2) / 2 + (BB2 - BA) / 2 * k * b, z) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], .028 if z == Z1 else .015, "steel", 4, True)
for i in range(7):
    t = -1 + i / 3; m = (BA + BB2) / 2; h = (BB2 - BA) / 2
    for b in (-1, 1): g.tube([(BX * t * .86, m + h * b * .86, Z0), (BX * t, m + h * b, Z1)], .014, "steel", 3); g.tube([(b * BX * .86, m + h * t * .86, Z0), (b * BX, m + h * t, Z1)], .014, "steel", 3)
    g.tube([(BX * t * .86, m - h * .86, Z0), (BX * t * .86, m + h * .86, Z0)], .014, "steel", 3)
both(lambda s: g.tube([(s * .3, -2.0, Z0), (s * .22, FY, HZ + .05)], .025, "steel_dark", 4)); W(g.box((-.08, -2.02, 3.1), (.62, .5, .36), "cloth", (0, 0, 12), bevel=.09, jitter=.05)); g.lathe((.28, -2.12, 2.9), [(.11, 0), (.12, .02), (.12, .36), (.1, .38), (0, .38)], "cream", 10)
g.tube([(.55, -1.2, 3.6), (.3, -1.75, 3.5), (.1, -1.62, 2.7), (.05, -1.45, 2.45)], .016, "rubber", 4); g.tube([(-.55, -1.2, 3.6), (-.42, -1.6, 3.2), (-.12, -1.62, 2.55)], .016, "rubber", 4)
take("BicycleFork")
spoked(R, w, "steel", 28, 40, hub=.08, segs=36); take("BicycleWheel")
if __name__ == "__main__": bike("Bicycle", [(FY, HZ), (RY, HZ)], eye=(0, .5, 5.7))
