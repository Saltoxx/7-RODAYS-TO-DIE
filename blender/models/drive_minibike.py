"""The driveable minibike: a small home-welded loop frame, a pull-start engine, a long flat seat and a crate on the back."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bike_kit import *
g.start(52); std_mats(); M = g.MATS
M["cream"] = ("paint", (170, 160, 136), (132, 122, 102), {"rust": .3}); M["orange"] = ("paint", (150, 82, 34), (112, 58, 26), {"rust": .42}); M["lens"] = ("plain", (212, 208, 190), (160, 158, 146), {"rough": .2}); M["saddle"] = ("plain", (58, 56, 54), (36, 35, 34), {"rough": .65}); M["alloy"] = ("metal", (126, 126, 122), (84, 84, 82), {"rust": .15, "rough": .5})
FY, RY, HZ, R, w = -2.15, 1.95, .86, .86, .62
# frame: two loops side by side
for s in (1, -1):
    g.tube([(s * .1, -1.38, 2.62), (s * .3, -1.05, 1.85), (s * .4, -.8, .85), (s * .42, -.55, .66), (s * .42, .75, .66), (s * .42, 1.3, .8), (s * .42, RY + .1, HZ)], .085, "orange", 7)
    g.tube([(s * .1, -1.38, 2.72), (s * .28, -.8, 2.3), (s * .36, -.2, 2.08), (s * .4, 1.2, 2.12), (s * .42, 2.5, 2.3)], .085, "orange", 7); g.tube([(s * .42, RY, HZ), (s * .42, 1.75, 2.18)], .07, "orange", 6); g.tube([(s * .42, .75, .66), (s * .4, .95, 2.1)], .07, "orange", 6)
    g.tube([(s * .4, .1, .66), (s * .92, .1, .62)], .06, "steel_dark", 6); g.cyl((s * .8, .1, .63), .08, .34, "rubber", 8, (0, 90, 0), bevel=0); g.cyl((s * .5, RY, HZ), .09, .14, "steel", 6, (0, 90, 0), bevel=0); g.box((s * .42, RY, HZ), (.07, .36, .22), "steel_dark", bevel=.02)
    W(g.prism((s * .3, -1.0, 2.28), [(-.3, .3), (.36, -.12), (.2, -.42), (-.12, -.2)], .05, "steel", (0, 0, 90), .01))                                              # gusset
g.cyl((0, -1.44, 2.62), .15, .72, "orange", 10, (22, 0, 0)); g.cyl((0, RY, HZ), .055, 1.0, "steel", 8, (0, 90, 0)); W(g.box((0, .1, .64), (.86, 1.5, .07), "alloy", bevel=.01)); g.tube([(-.42, .75, .66), (.42, .75, .66)], .06, "orange", 5)
# engine: flat-top single with a recoil starter
W(g.box((0, .05, .98), (.74, .9, .62), "steel_dark", bevel=.07)); finned((0, -.12, 1.25), (0, -.34, 1), .33, .72, 5, "alloy")
g.lathe((.38, .08, 1.12), [(.44, 0), (.46, .12), (.4, .22), (.16, .26), (0, .26)], "paint_red", 18, (0, 90, 0)); [g.box((.61, .08 + .27 * math.cos(a), 1.12 + .27 * math.sin(a)), (.03, .16, .05), "liner", (math.degrees(a), 0, 0), bevel=0) for a in [i * math.pi / 3 for i in range(6)]]; g.tube([(.6, .3, 1.42), (.66, .5, 1.5)], .025, "cloth", 4); g.cyl((.68, .54, 1.52), .05, .26, "rubber", 6, (0, 0, 0), bevel=0)
g.lathe((-.36, .18, 1.62), [(.12, 0), (.26, .05), (.28, .24), (.2, .32), (0, .33)], "steel", 14, (0, -90, 0)); g.box((-.18, .12, 1.6), (.3, .24, .24), "steel_dark", bevel=.03)
W(ovals([(.2, 1.72, .3, .12), (.3, 1.74, .4, .2), (.62, 1.74, .42, .22), (.85, 1.74, .32, .14)], "paint_red", 12)); g.cyl((.1, .5, 1.99), .1, .08, "chrome", 10, bevel=0)      # fuel tank under the seat
g.tube([(-.08, -.42, 1.62), (-.3, -.62, 1.35), (-.5, -.4, 1.0), (-.56, .3, .92), (-.58, .7, .98)], .08, "rust", 7); g.lathe((-.58, .65, .97), [(.08, 0), (.17, .08), (.17, .95), (.1, 1.05), (.06, 1.05), (0, .95)], "steel_dark", 10, (-83, 0, 0)); [g.box((-.76, .95 + i * .17, 1.05), (.03, .07, .2), "liner", bevel=0) for i in range(5)]
chain(.42, 1.0, .15, RY, HZ, .4, .52); W(g.prism((.6, 1.2, 1.32), [(-.95, -.1), (.95, -.06), (.85, .08), (-.8, .1)], .16, "orange", (0, 0, 90), .02))
# seat, rear guard, rack, crate
ovals([(-.42, 2.18, .22, .08), (-.32, 2.2, .36, .15), (.3, 2.22, .46, .16), (1.05, 2.27, .5, .17), (1.55, 2.35, .46, .15), (1.66, 2.36, .3, .08)], "saddle", 14, jitter=.02); g.box((0, 1.0, 2.43), (.62, .34, .03), "tape", (3, 0, 9), bevel=0); g.box((.05, -.05, 2.375), (.4, .22, .025), "tape", (0, 0, -20), bevel=0)
fender(RY, HZ, 1.0, .74, 12, 120, "orange", 8)
for s in (1, -1): g.tube([(s * .5, 1.75, 2.55), (s * .5, 2.95, 2.62)], .04, "steel_dark", 5); g.tube([(s * .5, 2.8, 2.6), (s * .42, 2.0, 1.1)], .04, "steel_dark", 5)
for y in (1.85, 2.4, 2.92): g.tube([(-.5, y, 2.56 + (y - 1.75) * .055), (.5, y, 2.56 + (y - 1.75) * .055)], .035, "steel_dark", 4)
for z in (2.78, 3.02, 3.26):
    for y in (1.86, 2.94): g.box((0, y, z), (1.26, .06, .19), "wood", bevel=.01)
    for s in (1, -1): g.box((s * .62, 2.4, z), (.06, 1.06, .19), "wood", bevel=.01)
for s in (1, -1): [g.box((s * .55, y, 3.0), (.09, .09, .7), "wood_dark", bevel=.01) for y in (1.93, 2.87)]
g.box((0, 2.4, 2.68), (1.18, 1.04, .06), "wood_old", bevel=0); W(g.box((-.2, 2.4, 3.05), (.72, .8, .66), "cloth", (0, 0, 8), bevel=.14, jitter=.08)); jerry((.36, 2.4, 2.7), (0, 0, 90), "paint_green")
fy = RY + 1.0 * math.cos(math.radians(16)); g.box((0, fy + .1, 1.3), (.3, .16, .18), "steel_dark", bevel=.02); g.box((0, fy + .19, 1.3), (.25, .05, .13), "lens_red", bevel=.02)
take("MinibikeBody")
# ---- fork: straight tubes, tall bars. Axis through (0, -1.44, 2.62), leaning 22 degrees
F = Vector((0, FY, HZ)); U = (Vector((0, -1.44, 2.62)) - F).normalized(); at = lambda t, x, f=0: tuple(F + U * t + Vector((x, 0, 0)) + Vector((0, -U.z, U.y)) * f)
for s in (1, -1): g.tube([at(-.05, s * .46), at(2.25, s * .46)], .09, "steel_dark", 8); g.cyl(at(0, s * .46), .09, .2, "steel", 6, (0, 90, 0), bevel=0); g.tube([at(1.05, s * .44), (s * .28, FY + .02, HZ + .98)], .03, "steel_dark", 4); coil(at(.35, s * .46), at(1.0, s * .46), .13, 5)
for t in (1.45, 2.2): g.box(at(t, 0), (1.1, .24, .09), "steel_dark", (22, 0, 0), bevel=.02)
g.cyl(tuple(F), .055, 1.05, "steel", 8, (0, 90, 0)); fender(FY, HZ, .98, .7, 52, 140, "orange", 7)
lamp(at(1.85, 0, .42), .27, (0, -1, -.06)); W(g.prism(at(2.05, 0, .28), [(-.34, .0), (.34, .0), (.34, .52), (-.34, .52)], .05, "cream", (22, 0, 0), .02))
bars([(0, -1.28, 3.0), (.26, -1.28, 3.02), (.42, -1.22, 3.55), (.62, -1.12, 3.72), (1.12, -.78, 3.66)], .4, .045); g.tube([(-.4, -1.225, 3.45), (.4, -1.225, 3.45)], .035, "steel_dark", 5); both(lambda s: g.box((s * .16, -1.28, 2.93), (.12, .16, .2), "steel_dark", bevel=.02))
g.lathe((.0, -1.3, 3.6), [(.08, -.12), (.15, 0), (.15, .08), (.12, .08)], "steel_dark", 12, (-35, 0, 0)); g.cyl((0, -1.255, 3.665), .12, .02, "lens", 12, (-35, 0, 0), bevel=0); bar((0, -1.24, 3.68), (-.06, -1.27, 3.73), .018, .018, "paint_red", bevel=0)
g.tube([(.6, -1.15, 3.68), (.5, -1.7, 3.1), (.32, -1.5, 2.3), (.15, -1.25, 2.0)], .02, "rubber", 4); g.tube([(-.6, -1.15, 3.68), (-.58, -1.8, 2.7), (-.5, -2.05, 1.6), (-.4, -2.1, 1.05)], .02, "rubber", 4)
take("MinibikeFork")
# ---- small fat tyre on a pressed wheel
tyre(R, w, "alloy", 18, rimr=.52, hub=.12, segs=24); take("MinibikeWheel")
if __name__ == "__main__": bike("Minibike", [(FY, HZ), (RY, HZ)], eye=(0, .55, 4.9))
