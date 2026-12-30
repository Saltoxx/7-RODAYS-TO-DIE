"""The gyrocopter: a home-built two-seater on skids. Yellow nose tub, two bucket seats one behind the other, an open engine with a pusher propeller and a four-blade rotor."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bike_kit import *
g.start(57); std_mats(); M = g.MATS
M["yellow"] = ("paint", (188, 140, 36), (140, 100, 28), {"rust": .34}); M["stripe"] = ("paint", (44, 44, 46), (30, 30, 32), {"rust": .3}); M["alloy"] = ("metal", (132, 132, 128), (90, 90, 88), {"rust": .1, "rough": .5})
M["cream"] = ("paint", (170, 160, 136), (132, 122, 102), {"rust": .3}); M["oxide"] = M["yellow"]; M["saddle"] = ("plain", (78, 51, 34), (44, 29, 20), {"rough": .6}); M["wrap"] = ("cloth", (150, 134, 104), (106, 92, 70), {}); M["lens"] = ("plain", (212, 208, 190), (160, 158, 146), {"rough": .2}); M["blade"] = ("paint", (112, 114, 112), (76, 78, 78), {"rust": .16}); M["propwood"] = ("wood", (124, 84, 50), (84, 55, 34), {})
HUB, PROP = (0, 1.0, 8.6), (0, 3.8, 4.1)                                      # the same places as in RIGS in Vehicles.luau
# keel, mast, tail boom
bar((0, -5.4, 1.9), (0, 2.6, 1.9), .42, .42, "steel_dark"); bar((0, 2.4, 1.75), (0, 7.9, 1.75), .36, .36, "yellow")
for s in (1, -1): bar((s * .16, 1.0, 1.9), (s * .16, 1.0, 8.1), .1, .5, "alloy")
bar((0, 1.0, 1.9), (0, 1.0, 8.2), .22, .3, "steel_dark"); both(lambda s: g.tube([(s * .2, 1.0, 6.2), (s * .55, 2.0, 4.9), (s * .75, 2.9, 3.0), (s * .4, 2.6, 1.95)], .09, "steel_dark", 7)); g.box((0, 1.0, 8.2), (.62, .7, .34), "steel_dark", bevel=.05)
both(lambda s: g.tube([(s * .2, 1.0, 7.4), (s * .9, .3, 5.6), (s * 1.2, -.2, 3.5)], .07, "steel_dark", 6)); bolts([(.24, 1.0 + d, z) for z in (2.6, 4.4, 6.2, 7.6) for d in (-.14, .14)], "X", .05); bolts([(-.24, 1.0 + d, z) for z in (2.6, 4.4, 6.2, 7.6) for d in (-.14, .14)], "X", .05)
for s in (1, -1): g.tube([(s * .3, .82, 8.1), (s * .34, .1, 6.4), (s * .5, -.9, 3.0)], .04, "steel", 5)          # rotor control rods
# skids
for s in (1, -1):
    g.tube([(s * 2.4, 4.4, .24), (s * 2.4, 3.9, .16), (s * 2.4, -3.9, .16), (s * 2.4, -4.8, .34), (s * 2.38, -5.4, .86)], .16, "steel_dark", 9); [g.box((s * 2.4, y, .05), (.42, .9, .08), "rubber", bevel=.02) for y in (-3.2, -.2, 2.8)]
    for y in (-2.6, 2.4): g.tube([(s * 2.4, y, .22), (s * 1.9, y * .97, 1.0), (s * .9, y * .95, 1.75), (0, y * .95, 1.86)], .12, "yellow", 8); g.lathe((s * 2.4, y, .2), [(.24, -.18), (.24, .18)], "steel", 10, (90, 0, 0))
    g.tube([(s * 2.2, -2.55, .55), (s * 2.2, 2.35, .55)], .05, "steel_dark", 5)
# nose tub: a closed snout, then an open tub with a floor and rolled edges
W(ovals([(-6.75, 2.95, .2, .2), (-6.6, 2.95, .55, .52), (-6.1, 3.0, .98, .85), (-5.2, 3.1, 1.36, 1.12), (-4.2, 3.2, 1.58, 1.26), (-3.75, 3.22, 1.62, 1.28)], "yellow", 24, 2.8))
W(ovals([(-5.1, 3.12, 1.4, 1.16), (-4.8, 3.15, 1.47, 1.2)], "stripe", 24, 2.8)); g.tube([(1.6 * math.copysign(abs(math.cos(a)) ** .72, math.cos(a)), -3.72, 3.22 + 1.27 * math.copysign(abs(math.sin(a)) ** .72, math.sin(a))) for a in [2 * math.pi * i / 24 for i in range(24)]], .07, "black_trim", 6, True)
g.box((0, -1.4, 2.05), (2.7, 4.8, .14), "stripe", bevel=.03)
for s in (1, -1):
    W(g.prism((s * 1.5, 0, 0), [(-3.8, 2.0), (.9, 2.0), (1.1, 2.5), (.6, 3.3), (-1.4, 3.35), (-2.6, 3.7), (-3.8, 4.1)], .14, "yellow", (0, 0, 90), .03)); g.tube([(s * 1.5, .64, 3.32), (s * 1.5, -1.4, 3.38), (s * 1.5, -2.6, 3.73), (s * 1.5, -3.8, 4.14)], .08, "black_trim", 6)
    g.prism((s * 1.585, 0, 0), [(-3.5, 2.55), (.7, 2.55), (.6, 2.85), (-3.5, 2.95)], .03, "stripe", (0, 0, 90), 0); bolts([(s * 1.58, y, 2.2) for y in (-3.4, -2.4, -1.4, -.4, .6)], "X", .05); g.box((s * 1.6, -1.55, 3.1), (.05, .5, .34), "tape", (s * 12, 0, 0), bevel=0)
    g.box((s * 1.72, .1, 2.35), (.4, .9, .1), "steel_dark", bevel=.02)                                              # step
lamp((0, -6.86, 2.95), .36); lamp((.95, -6.25, 2.5), .17, (.2, -1, -.1), guard=False); lamp((-.95, -6.25, 2.5), .17, (-.2, -1, -.1), guard=False)
g.box((0, -3.95, 4.5), (1.7, .5, .3), "stripe", (-14, 0, 0), bevel=.06)                                            # dash
for x in (-.5, 0, .5): g.lathe((x, -3.68, 4.52), [(.19, 0), (.19, .08), (.15, .08), (.15, .05), (0, .05)], "chrome", 12, (-104, 0, 0)); g.lathe((x, -3.68, 4.52), [(.15, .06), (0, .065)], "lens", 10, (-104, 0, 0))
# windscreen frame; the pane is a mesh of its own
WS = [(1.3, -3.85, 4.4), (1.34, -3.5, 5.3), (1.0, -3.25, 5.95), (0, -3.18, 6.1), (-1.0, -3.25, 5.95), (-1.34, -3.5, 5.3), (-1.3, -3.85, 4.4)]
g.tube(WS, .055, "steel_dark", 6)
# seats: cushion tops .42 above the seat places in RIGS
for y, z in ((-2.6, 3.32), (-.3, 3.72)):
    n = len(g.pieces); g.box((0, 0, -.17), (1.7, 1.5, .34), "saddle", bevel=.12, jitter=.02); g.box((0, .82, .95), (1.6, .28, 2.0), "saddle", (-10, 0, 0), bevel=.12, jitter=.02); [g.box((x, .66, .95), (.04, .05, 1.7), "leather", (-10, 0, 0), bevel=0) for x in (-.4, 0, .4)]
    g.box((0, .02, -.42), (1.8, 1.6, .18), "steel_dark", bevel=.03); g.box((0, .02, -.8), (1.1, 1.0, .7), "steel_dark", bevel=.03); g.box((0, 1.0, .95), (1.72, .1, 2.1), "stripe", (-10, 0, 0), bevel=.02)
    for s in (1, -1): g.box((s * .5, .62, 1.0), (.18, .06, 1.75), "wrap", (-10, 0, s * 3), bevel=0); g.box((s * .55, -.1, .02), (.18, 1.2, .05), "wrap", (0, 0, s * 8), bevel=0)
    for o in g.pieces[n:]: o.matrix_world = Matrix.Translation((0, y, z)) @ o.matrix_world
g.tube([(.95, -3.0, 2.1), (.95, -3.3, 3.3), (.95, -3.35, 4.1)], .06, "steel_dark", 6); g.cyl((.95, -3.36, 4.25), .11, .5, "rubber", 8, (4, 0, 0))                                  # stick
g.tube([(-1.2, -2.3, 2.1), (-1.2, -2.7, 3.2)], .05, "steel_dark", 6); g.lathe((-1.2, -2.7, 3.2), [(0, -.12), (.14, 0), (0, .14)], "lens_red", 8)
# engine: flat four on the back of the mast, fuel tank under the rear seat
g.box((0, 2.35, 4.1), (1.0, 1.7, 1.0), "alloy", bevel=.1); g.lathe((0, 3.0, 4.1), [(.5, 0), (.5, .3), (.3, .45), (.22, .72)], "steel_dark", 14, (-90, 0, 0))
for s in (1, -1):
    for y in (1.95, 2.75): finned((s * .48, y, 4.1), (s, 0, 0), .33, .95, 6, "alloy"); g.box((s * 1.56, y, 4.1), (.16, .56, .56), "steel_dark", bevel=.04)
    g.tube([(s * 1.0, 1.95, 3.78), (s * 1.0, 2.1, 3.2), (s * .95, 2.8, 2.9), (s * .95, 3.3, 2.88)], .1, "wrap", 8); g.tube([(s * 1.0, 2.75, 3.78), (s * .98, 2.85, 3.3), (s * .95, 3.0, 2.95)], .1, "wrap", 8); g.lathe((s * .95, 3.0, 2.88), [(.12, 0), (.19, .1), (.19, .95), (.11, 1.05), (.09, 1.0), (0, .9)], "bare_rust", 10, (-78, 0, 0))
g.lathe((0, 2.2, 4.6), [(.34, 0), (.42, .06), (.42, .3), (.36, .36), (0, .38)], "stripe", 14); g.box((0, 1.5, 4.95), (.5, .3, .6), "steel_dark", bevel=.04); g.tube([(.2, 1.5, 4.7), (.6, 1.8, 4.75), (.6, 2.1, 4.45)], .04, "rubber", 5); g.tube([(-.2, 1.5, 4.7), (-.6, 1.8, 4.85), (-.6, 2.6, 4.45)], .04, "rubber", 5)
bar((0, 1.0, 3.6), (0, 2.6, 3.6), .7, .16, "steel_dark"); g.lathe((0, 1.55, 2.55), [(.2, -.85), (.42, -.8), (.46, -.6), (.46, .6), (.42, .8), (.2, .85)], "paint_red", 14, (0, 90, 0)); g.cyl((.45, 1.55, 3.02), .1, .14, "steel", 8); both(lambda s: g.tube([(s * .5, 1.55 + .48 * math.cos(a), 2.55 + .48 * math.sin(a)) for a in [i * math.pi / 5 for i in range(10)]], .035, "steel_dark", 4, True))
# tail
W(g.prism((0, 0, 0), [(6.5, 1.8), (8.1, 1.7), (8.35, 2.2), (8.2, 5.0), (7.95, 5.35), (7.45, 5.3), (7.0, 4.2)], .16, "yellow", (0, 0, 90), .05)); g.prism((0, 0, 0), [(7.72, 2.1), (7.77, 2.1), (7.72, 5.05), (7.67, 5.05)], .19, "stripe", (0, 0, 90), 0)
W(g.box((0, 7.35, 2.05), (4.6, 1.2, .12), "yellow", bevel=.04)); g.box((0, 7.78, 2.05), (4.4, .05, .15), "stripe", bevel=0)
for s in (1, -1): W(g.prism((s * 2.3, 0, 0), [(6.7, 1.3), (7.95, 1.3), (8.15, 2.0), (8.05, 3.2), (7.4, 3.2), (6.8, 2.2)], .12, "yellow", (0, 0, 90), .04)); g.tube([(s * 1.5, 7.3, 2.1), (s * .1, 7.55, 3.6)], .045, "steel_dark", 5); g.prism((s * 2.375, 0, 0), [(7.0, 2.3), (7.98, 2.3), (8.0, 2.7), (7.2, 2.7)], .02, "stripe", (0, 0, 90), 0)
g.tube([(0, 8.0, 1.6), (0, 8.2, 1.0), (0, 8.5, .7)], .06, "steel_dark", 5); g.lathe((0, 8.5, .6), [(.2, -.08), (.24, 0), (.2, .08)], "rubber", 10, (0, 90, 0))
g.lathe((0, 5.6, 1.98), [(.02, -.55), (.26, -.52), (.28, 0), (.26, .52), (.02, .55)], "tarp", 10, (90, 0, 0), jitter=.03) if "tarp" in M else None; g.box((0, 5.3, 2.0), (.62, .06, .62), "leather", bevel=0) if "tarp" in M else None
take("GyrocopterBody")
g.mesh([(x * .98, y + .01, z) for x, y, z in WS] + [(x * .96, y - .04, z) for x, y, z in WS], [(0, 1, 2, 3, 4, 5, 6), (13, 12, 11, 10, 9, 8, 7)] + [(i, i + 7, (i + 1) % 7 + 7, (i + 1) % 7) for i in range(7)], "lens", bevel=0); take("GyrocopterGlass")
# rotor round its hub, turning about Z
g.lathe((0, 0, 0), [(.0, -.34), (.2, -.34), (.2, -.1), (.42, -.08), (.42, .1), (.24, .14), (.2, .34), (0, .36)], "steel_dark", 14)
for i in range(4):
    n = len(g.pieces); bar((0, .2, 0), (0, 1.5, 0), .34, .12, "alloy"); bolts([(x, y, .08) for x in (-.09, .09) for y in (.7, 1.25)], "Z", .05)
    g.loft([[(x * w - .05, y, z * h + .0) for x, z in ((-.5, .0), (-.3, .5), (.1, .42), (.5, .05), (.1, -.36), (-.3, -.42))] for y, w, h in ((1.0, .5, .1), (1.5, .82, .13), (7.4, .82, .11), (7.9, .74, .09), (8.0, .5, .05))], "blade", smooth=50); g.box((-.05, 7.5, 0), (.84, .5, .13), "yellow", bevel=0); g.box((-.05, 4.4, 0), (.86, .34, .14), "tape", bevel=0) if i == 1 else None
    for o in g.pieces[n:]: o.matrix_world = Matrix.Rotation(i * math.pi / 2, 4, "Z") @ o.matrix_world
take("GyrocopterRotor")
# propeller round its hub, turning about Y
g.lathe((0, 0, 0), [(.0, .3), (.12, .26), (.2, .12), (.24, -.1), (.24, -.16), (0, -.16)], "chrome", 14, (-90, 0, 0)); bolts([(.17 * math.cos(a), .16, .17 * math.sin(a)) for a in [i * math.pi / 3 for i in range(6)]], "Y", .03)
for s in (0, 180):
    o = g.loft([[(r, .5 * w * c * math.sin(t) + th * d * math.cos(t), .5 * w * c * math.cos(t) - th * d * math.sin(t)) for c, d in ((-1, 0), (-.4, .9), (.5, .7), (1, 0), (.5, -.5), (-.4, -.5))] for r, w, th, t in ((0, .3, .13, .9), (.4, .34, .12, .85), (1.0, .5, .08, .55), (1.6, .46, .05, .38), (2.0, .3, .035, .3), (2.1, .14, .02, .28))], "propwood", smooth=50); o.matrix_world = Matrix.Rotation(math.radians(s), 4, "Y") @ o.matrix_world
    q = g.box((1.98, 0, 0), (.2, .16, .36), "yellow", (18, 0, 0), bevel=.01); q.matrix_world = Matrix.Rotation(math.radians(s), 4, "Y") @ q.matrix_world
take("GyrocopterProp")
done({"name": "Gyrocopter", "GyrocopterRotor": [(HUB, (0, 0, 30))], "GyrocopterProp": [(PROP, (0, 55, 0))]}, [("three", (.8, -1, .35), .7, None), ("side", (1, -.05, .1), .7, None), ("back", (-.7, 1, .4), .7, None), ("cockpit", (.9, -.9, .7), .35, (0, -2.6, 3.6))], {"GyrocopterBody": 2048, "GyrocopterRotor": 1024, "GyrocopterGlass": 256})
