import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base_kit import *
from mathutils import Euler
from base_defence import lash, courses_, V
pi = math.pi; W = lambda: R.choice(WOODS)
g.MATS.update({"handle": ("wood", (140, 104, 64), (84, 58, 36), {}), "lens": ("plain", (206, 198, 164), (150, 142, 114), {"rough": .2}), "paint_orange": ("paint", (104, 58, 33), (70, 42, 27), {"rust": .6}), "gen_red": ("paint", (92, 38, 32), (62, 27, 24), {"rust": .56}),
               "cement": ("stone", (142, 138, 130), (108, 104, 97), {"cracks": 0}), "ash": ("stone", (92, 88, 82), (44, 41, 38), {"cracks": 0})})
def loop(c, r, ax="Y", n=14, sq=1.0):
    c = Vector(c); f = {"X": lambda a: (0, math.cos(a), sq * math.sin(a)), "Y": lambda a: (math.cos(a), 0, sq * math.sin(a)), "Z": lambda a: (math.cos(a), sq * math.sin(a), 0)}[ax]
    return [c + Vector(f(2 * pi * i / n)) * r for i in range(n)]

def hammer(p, yaw):
    M = Matrix.Translation(p) @ Matrix.Rotation(math.radians(yaw), 4, "Z"); at = lambda *q: M @ Vector(q)
    g.cyl(at(0, 0, 0), .055, 1.15, "handle", 7, (0, 90, yaw), r2=.045, bevel=0); g.box(at(.55, 0, .02), (.17, .5, .17), "steel_dark", (0, 0, yaw), bevel=.03)

def workbench():
    for x in (-3.0, 3.0):
        for y in (-.95, .95): g.box((x, y, 1.35), (.42, .42, 2.7), W(), (R.uniform(-.6, .6), R.uniform(-.6, .6), 0), bevel=.035)
        g.box((x, 0, 2.5), (.3, 2.2, .4), "plank_c", bevel=.03); g.box((x, 0, .62), (.28, 2.1, .34), "plank_b", bevel=.03)
    for y in (-.98, .98): g.box((0, y, 2.46), (6.3, .2, .44), "plank_b", (0, R.uniform(-.3, .3), 0), bevel=.03)
    for i, y in enumerate((-.62, -.02, .6)): g.plank((R.uniform(-.1, .1), y, .85), (6.3, .56, .12), W(), warp=.02)                         # shelf
    for i, (y, w) in enumerate(((-.98, .72), (-.24, .7), (.5, .7), (1.14, .5))): g.plank((R.uniform(-.06, .06), y, 2.82 + R.uniform(-.015, .015)), (7.0, w, .28), W(), warp=.012, chip=.06)
    for x in (-2.9, 2.9): g.box((x, 1.36, 3.8), (.3, .2, 2.4), "plank_b", bevel=.03)
    for z, w in ((3.28, .6), (3.94, .62), (4.62, .64)): g.plank((R.uniform(-.05, .05), 1.22, z), (6.7, .12, w), W(), (0, R.uniform(-.5, .5), 0), warp=.02)     # tool board
    g.plank((.2, 1.05, 5.12), (6.3, .55, .1), "plank_a", (0, .6, 0), warp=.02)
    # vice, bolted at the front right corner
    v = Vector((2.35, -1.0, 2.96)); q = lambda *p: v + Vector(p)
    g.box(q(0, .1, .06), (.75, .8, .12), "steel_dark", bevel=.02); g.box(q(0, .1, .28), (.4, .6, .4), "paint_blue", bevel=.05)
    g.box(q(0, .0, .6), (.78, .28, .36), "paint_blue", bevel=.04); g.box(q(0, -.38, .6), (.78, .26, .36), "paint_blue", bevel=.04); g.box(q(0, -.3, .36), (.26, 1.0, .2), "steel", bevel=.02)
    for y in (-.155, -.235): g.box(q(0, y, .7), (.7, .05, .18), "steel", bevel=.01)
    g.cyl(q(0, -.72, .42), .07, .5, "steel", 8, (90, 0, 0), bevel=0); g.cyl(q(.06, -.9, .42), .04, .9, "steel", 6, (0, 62, 0), bevel=0)
    for s in (-1, 1): g.cyl(q(.06 + s * .4, -.9, .42 + s * .21), .07, .1, "steel", 7, (0, 62, 0))
    # hand saw on the board
    g.prism((-1.75, 1.12, 4.1), [(-.85, .1), (.75, .26), (.75, -.28), (-.85, -.1)], .035, "steel", (0, -8, 0), 0)
    g.prism((-.78, 1.1, 4.25), [(-.2, .28), (.2, .34), (.3, .1), (.2, -.32), (-.02, -.34), (-.16, -.05)], .11, "handle", (0, -8, 0), .025)
    g.tube([(.3, 1.1, 4.75), (.28, 1.08, 4.2), (.3, 1.08, 3.75)], .055, "rust", 6); g.lathe((.3, 1.08, 3.68), [(.07, -.13), (.15, -.04), (.15, .1), (.06, .16)], "rust", 7, (90, 0, 0))   # spanner
    g.lathe((.3, 1.08, 4.8), [(.1, -.05), (.15, -.03), (.15, .03), (.1, .05)], "rust", 8, (90, 0, 0))
    g.tube(loop((1.35, 1.06, 4.15), .4, "Y", 10), .05, "rope", 5, True); g.tube(loop((1.37, 1.0, 4.12), .34, "Y", 10, 1.15), .05, "rope", 5, True); nail((1.35, 1.14, 4.52), (0, -1, 0), .06, .2)
    g.box((2.4, 1.1, 4.3), (.09, .06, 1.0), "steel", (0, 3, 0), bevel=.01); g.cyl((2.43, 1.08, 3.62), .1, .5, "paint_red", 8, (0, 3, 0), r2=.075)                               # screwdriver/chisel
    # on the top
    hammer((-.9, -.55, 3.02), 28)
    g.lathe((-2.55, .35, 2.96), [(.26, 0), (.27, .05), (.26, .62), (.24, .62), (.23, .3), (0, .3)], "rust", 11, smooth=50); 
    for k in range(4): g.cyl((-2.55 + R.uniform(-.1, .1), .35 + R.uniform(-.1, .1), 3.45), .03, .75, ("steel", "handle", "paint_red", "steel_dark")[k], 5, (R.uniform(-14, 14), R.uniform(-14, 14), 0), bevel=0)
    g.box((-2.15, -.75, 3.06), (1.0, .32, .2), "splinter", (0, 0, -14), bevel=.02); g.box((-1.95, -.9, 3.03), (.7, .3, .14), "plank_a", (0, 0, 22), bevel=.02)
    g.box((.55, .55, 3.3), (1.25, .62, .66), "paint_red", (0, 0, 6), bevel=.04); g.box((.55, .55, 3.68), (1.29, .66, .12), "paint_red", (0, 1, 6), bevel=.04)                 # toolbox
    g.tube([(.25, .5, 3.72), (.27, .5, 3.92), (.83, .57, 3.92), (.85, .57, 3.72)], .045, "steel_dark", 6); g.box((.6, .22, 3.6), (.16, .06, .2), "steel", (0, 0, 6), bevel=.01)
    for x, r, h, m in ((-2.0, .2, .5, "paint_green"), (-1.45, .16, .38, "rust"), (2.0, .22, .42, "paint_yellow")): g.lathe((x, 1.02, 5.17), [(r, 0), (r * 1.05, .03), (r * .97, .07), (r * .97, h - .07), (r * 1.05, h - .03), (r, h), (r * .9, h - .03)], m, 10, smooth=50)
    # on the shelf
    g.box((-1.7, 0, 1.25), (1.5, 1.15, .7), "plank_a", (0, 0, 4), bevel=.03); g.box((-1.7, -.58, 1.25), (1.56, .05, .22), "plank_c", (0, 0, 4), bevel=.01)
    g.lathe((.6, .1, .9), [(.42, 0), (.46, .04), (.44, .1), (.46, .9), (.5, .94), (.44, .96), (.4, .7), (0, .7)], "steel", 12, smooth=50); g.tube([(.13, .1, 1.8), (.2, -.2, 1.65), (.6, -.42, 1.6), (1.0, -.2, 1.65), (1.07, .1, 1.8)], .025, "steel_dark", 4)
    for k in range(3): g.cyl((2.1, -.35 + k * .26, 1.02 + .0 * k), .11, 1.9, "rust", 7, (0, 90, R.uniform(-3, 3)), bevel=0, smooth=50)

def forge():
    g.box((0, 0, 1.2), (4.6, 3.4, 2.4), "firebrick", bevel=.03); g.box((0, 0, .1), (4.85, 3.65, .3), "concrete", bevel=.05)
    # rim: stones round the fire pot, uneven
    for (x0, x1, y, ax) in ((-2.4, 2.4, -1.55, 0), (-2.4, 2.4, 1.55, 0)):
        for c, w in courses_(4.8, 4): g.box((x0 + c, y + R.uniform(-.03, .03), 2.55 + R.uniform(-.02, .02)), (w - .03, .62, .38), R.choice(("cobble_a", "cobble_b")), (0, 0, R.uniform(-1, 1)), bevel=.05, jitter=.04)
    for x in (-2.1, 2.1):
        for c, w in courses_(2.5, 2): g.box((x + R.uniform(-.03, .03), -1.25 + c, 2.54), (.62, w - .03, .36), R.choice(("cobble_a", "cobble_c")), (0, 0, R.uniform(-1, 1)), bevel=.05, jitter=.04)
    g.box((0, 0, 2.42), (3.7, 2.6, .12), "ash", bevel=0, jitter=0)
    for k in range(34):                                                                                                                 # coal bed heaped in the middle
        a, r = R.uniform(0, 2 * pi), 1.35 * math.sqrt(R.random()); lump((r * math.cos(a) * 1.05, r * math.sin(a) * .8, 2.5 + .3 * (1 - r / 1.4)), R.uniform(.15, .25), "coal" if r < .85 and R.random() < .75 else "soot", sub=1, rough=.35)
    # back wall and hood
    g.box((0, 1.38, 3.9), (4.3, .6, 2.6), "firebrick", bevel=.03)
    H = lambda x0, x1, y0, y1, z: [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)]
    g.loft([H(-2.15, 2.15, -1.25, 1.7, 4.75), H(-2.15, 2.15, -1.25, 1.7, 5.05), H(-.62, .66, .15, 1.45, 6.75), H(-.6, .64, .17, 1.43, 6.95), H(-.5, .55, .28, 1.33, 6.9), H(-1.95, 1.95, -1.05, 1.5, 4.9), H(-2.05, 2.05, -1.15, 1.6, 4.74)][:6], "plate", smooth=30)
    g.box((0, -1.27, 4.9), (4.42, .1, .34), "steel_dark", (0, .8, 0), bevel=.02)
    for s in (-1, 1): g.box((s * 2.17, .2, 4.9), (.1, 2.95, .32), "steel_dark", bevel=.02); g.cyl((s * 1.95, -1.1, 3.72), .09, 2.3, "rust", 7, (0, s * -1.5, 0), bevel=0, smooth=50)
    for i in range(6): nail((-1.9 + i * .76, -1.32, 4.9), (0, -1, 0), .07, .04, "rust", 5)
    g.lathe((.02, .8, 6.85), [(.52, 0), (.52, 1.05), (.57, 1.08), (.57, 1.18), (.51, 1.2), (.5, 2.1), (.44, 2.1), (.43, 1.6), (0, 1.6)], "rust", 13, (0, 1.5, 0), smooth=50)
    for a in range(3): g.box((.05 + .42 * math.cos(a * 2.1), .8 + .42 * math.sin(a * 2.1), 9.08), (.07, .07, .4), "steel_dark", bevel=0)
    g.lathe((.07, .8, 9.2), [(.8, 0), (.8, .05), (0, .38)], "plate", 12, (3, -4, 0), smooth=25)
    # bellows on a stand at the left
    c = Vector((-3.75, -.1, 2.35)); o = [(-1.25, 0), (-1.05, .42), (-.5, .66), (.2, .6), (.9, .26), (1.15, .13)]; o += [(x, -y) for x, y in reversed(o[1:])]
    for z, tilt, m in ((.62, -13, "plank_a"), (-.1, 0, "plank_c")): g.prism(c + Vector((0, 0, z)), o, .12, m, (90, 0, 0), .025).matrix_world = Matrix.Translation(c + Vector((0, 0, z))) @ Matrix.Rotation(math.radians(-tilt), 4, "Y") @ Matrix.Rotation(math.radians(90), 4, "X")
    L = []
    for t, k in ((0, .93), (.22, .8), (.4, .95), (.62, .8), (.82, .95), (1, .92)):
        L.append([(c.x + x * k, c.y + y * k, c.z - .06 + t * (.66 - x * .24 * 1)) for x, y in o])
    g.loft(L, "leather", smooth=60)
    g.lathe(c + Vector((1.05, 0, .05)), [(.2, 0), (.13, .35), (.09, .8)], "rust", 9, (0, 90, 0), smooth=50); g.cyl(c + Vector((-1.6, 0, 1.0)), .06, 1.1, "handle", 7, (0, -77, 0), bevel=0)
    for x in (-.85, .7):
        for s in (-1, 1): g.box(c + Vector((x, s * .36, -1.2)), (.2, .2, 2.35), "plank_b", (s * 6, 0, 0), bevel=.025)
        g.box(c + Vector((x, 0, -.24)), (.26, 1.0, .18), "plank_c", bevel=.02)
    # tongs and poker leaning on the front, slack tub
    for d, z in ((0, 0), (.13, .05)): g.tube([(1.15 + d, -2.25, .05), (1.1 + d * .2, -2.0, 1.6), (1.16 - d, -1.85, 2.5 + z), (1.2 - d * .6, -1.86, 2.95)], .045, "steel_dark", 5)
    g.tube([(.55, -2.35, .05), (.5, -1.9, 2.6), (.5, -1.86, 3.1), (.62, -1.9, 3.2)], .045, "rust", 5)
    g.lathe((-1.35, -2.55, 0), [(.62, 0), (.7, .3), (.72, 1.0), (.7, 1.35), (.62, 1.35), (.62, 1.1), (0, 1.1)], "plank_c", 13, smooth=30)
    for z, r in ((.25, .7), (1.05, .73)): g.lathe((-1.35, -2.55, z), [(r, 0), (r + .025, .01), (r + .025, .13), (r, .14)], "rust", 13, smooth=50)

def mixer():
    T = lambda P, r=.085, m="steel_dark": g.tube(P, r, m, 7)
    for y in (-.95, .95):                                                                                                               # A frames
        T([(-1.25, y, .5), (-.75, y, 1.6), (0, y * 1.02, 2.95)]); T([(1.55, y * 1.05, .07), (1.0, y, 1.3), (0, y * 1.02, 2.95)])
        g.box((-.08, y * 1.06, 2.95), (.42, .16, .42), "plate", (0, 10, 0), bevel=.03)
    T([(-1.25, -1.45, .55), (-1.25, 1.45, .55)], .08, "rust"); T([(1.35, -.98, .55), (1.35, .98, .55)]); T([(-1.0, 0, .95), (1.2, 0, .95)]); T([(-.98, -.95, 1.1), (-.98, .95, 1.1)]); T([(1.1, -.97, 1.1), (1.1, .97, 1.1)])
    g.box((1.55, 0, .06), (.5, 2.4, .1), "rust", (0, 3, 0), bevel=.02)
    for y in (-1.45, 1.45):
        g.lathe((-1.25, y, .55), [(.36, -.13), (.5, -.13), (.55, -.07), (.55, .07), (.5, .13), (.36, .13)], "rubber", 14, (90, 0, 0), smooth=40); g.lathe((-1.25, y, .55), [(.37, -.06), (.12, -.1), (.12, -.18), (.12, .18), (.12, .1), (.37, .06)], "paint_orange", 12, (90, 0, 0), smooth=40)
    q = Vector((-.05, 0, 2.95)); t = -38; M = Matrix.Translation(q) @ Matrix.Rotation(math.radians(t), 4, "Y"); at = lambda *p: M @ Vector(p)
    p = [(.35, -1.15), (.62, -1.1), (.82, -.85), (.9, -.35), (.93, .05), (.93, .28), (.72, .85), (.56, 1.22), (.6, 1.27), (.55, 1.3), (.5, 1.22), (.66, .85), (.86, .25), (.8, -.1), (.55, -.25), (0, -.2)]
    g.lathe(q, [(r * 1.0, z) for r, z in p][:-3] + [(.84, .0), (.5, .1), (0, .02)], "paint_orange", 20, (0, t, 0), smooth=40, jitter=.03)
    g.lathe(q, [(.86, .12), (.76, .19), (.4, .24), (0, .2)], "cement", 14, (0, t, 0), smooth=60, jitter=.12)
    n = 26; ring = [[(r * math.cos(2 * pi * i / (2 * n)), r * math.sin(2 * pi * i / (2 * n)), z) for i in range(2 * n) for r in ((1.08 if i % 2 else 1.0),)] for z in (-.06, .06)]; g.loft(ring, "rust", q, (0, t, 0), smooth=30)    # ring gear
    for a in (20, 140, 260): c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); g.box(at(.62 * c, .62 * s, .5), (.06, .3, .9), "rust", (0, 0, a), bevel=0).matrix_world = M @ Matrix.Rotation(math.radians(a), 4, "Z") @ Matrix.Translation((.72, 0, .5)) @ Matrix.Rotation(math.radians(-18), 4, "Y")
    for y in (-1.05, 1.05): g.cyl((0, y, 2.95), .13, .5, "steel", 9, (90, 0, 0), bevel=.02)
    T([(-.02, 0, 1.0), (.35, 0, 1.6), (.62, 0, 2.05)], .11, "steel_dark"); g.box((.62, 0, 2.0), (.5, .4, .34), "steel_dark", (0, t, 0), bevel=.04)
    g.box((.98, .98, 1.75), (.95, .8, 1.05), "paint_orange", (0, 26, 0), bevel=.07); g.box((.98, 1.4, 1.75), (.6, .08, .7), "steel_dark", (0, 26, 0), bevel=.02)                          # motor housing
    for k in range(4): g.box((.98 + (k - 1.5) * .0, 1.45, 1.55 + k * .13), (.5, .04, .05), "steel", (0, 26, 0), bevel=0)
    g.tube([(1.3, 1.1, 1.4), (1.7, 1.2, .9), (1.75, 1.35, .3), (1.6, 1.6, .06), (1.2, 2.0, .06), (1.3, 2.35, .06)], .045, "rubber", 5)
    g.tube(loop((0, -1.42, 2.95), .72, "Y", 16), .055, "steel_dark", 6, True)                                                                                                             # tilt wheel
    for a in range(3): c, s = math.cos(a * pi / 3 + .3) * .72, math.sin(a * pi / 3 + .3) * .72; g.tube([(-c, -1.42, 2.95 - s), (c, -1.42, 2.95 + s)], .04, "steel_dark", 5)
    g.cyl((0, -1.32, 2.95), .13, .3, "steel", 8, (90, 0, 0)); 
    for k in range(5): lump((-1.7 + R.uniform(-.3, .3), R.uniform(-.5, .5), .05), R.uniform(.15, .3), "cement", (1.4, 1.3, .4), 1, .3, (0, 0, R.uniform(0, 90)))

def campfire():
    lump((0, 0, .03), 1.35, "ash", (1, 1, .11), 2, .12, (0, 0, 0)); n = 12
    for i in range(n):
        a = 2 * pi * i / n + R.uniform(-.08, .08); r = 1.55 + R.uniform(-.08, .1); s = R.uniform(.36, .52); lump((r * math.cos(a), r * math.sin(a), s * .42), s, R.choice(("cobble_a", "cobble_b", "cobble_c")), (1, .85, .74), 2, .2, (0, 0, R.uniform(0, 360)), 80)
    for i in range(7):
        a = 2 * pi * i / 7 + .3; l = R.uniform(1.05, 1.4); g.lathe((.95 * math.cos(a), .95 * math.sin(a), .12), [(.17, 0), (.18, l * .5), (.13, l), (.05, l + .05)], "charlog" if i % 3 else "bark", 7, (0, -58 + R.uniform(-5, 5), math.degrees(a)), smooth=45, jitter=.07)
    g.cyl((.2, .45, .24), .2, 2.0, "charlog", 8, (0, 88, 24), bevel=0, jitter=.08, smooth=45); g.cyl((-.15, -.5, .2), .17, 1.7, "bark", 8, (0, 90, -12), bevel=0, jitter=.07, smooth=45)
    for k in range(16): a, r = R.uniform(0, 6.3), R.uniform(0, .8); lump((r * math.cos(a), r * math.sin(a), .17), R.uniform(.1, .18), "coal" if k % 3 else "soot", sub=1)
    for s in (-1, 1):                                                                                                                 # forked uprights
        x = s * 2.15; g.tube([(x + s * .06, 0, 0), (x, .02, 1.3), (x - s * .03, .0, 2.75)], .12, "bark", 7); g.tube([(x - s * .03, 0, 2.65), (x, -.18, 2.95), (x + s * .02, -.3, 3.3)], .085, "bark", 6); g.tube([(x - s * .03, 0, 2.65), (x, .17, 2.9), (x, .24, 3.2)], .075, "bark", 6)
    g.tube([(-2.7, 0, 2.97), (-1, .01, 2.93), (.9, -.02, 2.9), (2.75, .02, 2.98)], .085, "plank_c", 7)
    lash((-2.15, 0, 2.85), (1, 0, 0), .16, 2, .09); lash((2.13, 0, 2.86), (1, 0, 0), .16, 2, .09)
    c = (.1, 0, 1.25); g.lathe(c, [(.34, 0), (.6, .14), (.7, .42), (.66, .74), (.6, .84), (.67, .9), (.65, .95), (.56, .88), (.58, .66), (0, .62)], "soot", 15, (3, 0, 0), smooth=50)        # pot, stew inside
    g.lathe((.1, 0, 1.86), [(.57, 0), (0, .03)], "stew", 12, smooth=80)
    g.tube([(-.57, 0, 2.1), (-.5, 0, 2.42), (-.2, 0, 2.65), (.1, 0, 2.7), (.4, 0, 2.65), (.7, 0, 2.42), (.77, 0, 2.1)], .035, "steel_dark", 5); g.tube([(.1, 0, 2.68), (.17, 0, 2.8), (.1, .11, 3.0), (.08, 0, 3.06), (.1, -.1, 2.98), (.08, -.04, 2.8)], .035, "rust", 5)
    g.tube([(.35, .1, 1.8), (.62, .25, 2.4), (.72, .3, 2.65)], .04, "handle", 5)
g.MATS["stew"] = ("plain", (88, 52, 30), (58, 34, 22), {"rough": .4})

def generator():
    X, Y, Z = 1.65, 1.02, 2.45
    for y in (-Y, Y):                                                                                                                 # tube cradle: two bent hoops and cross bars
        c = .28; P = [(-X + c, y, .22), (X - c, y, .22), (X - .06, y, .3), (X, y, .22 + c), (X, y, Z - c), (X - .06, y, Z - .07), (X - c, y, Z), (-X + c, y, Z), (-X + .06, y, Z - .07), (-X, y, Z - c), (-X, y, .22 + c), (-X + .06, y, .3)]
        g.tube(P, .085, "gen_red", 7, True)
    for x in (-X, X):
        for z in (.62, Z - .42): g.tube([(x, -Y, z), (x, Y, z)], .075, "gen_red", 7)
    for x in (-1.1, 1.1): g.box((x, 0, .26), (.28, 2.1, .12), "steel_dark", bevel=.02); g.cyl((x, -.95, .08), .15, .18, "rubber", 8); g.cyl((x, .95, .08), .15, .18, "rubber", 8)
    g.box((-.72, .05, .72), (1.25, 1.2, .85), "steel", bevel=.07); g.box((-.72, .12, 1.35), (.95, .8, .55), "steel_dark", bevel=.03)                    # crankcase, cylinder
    for k in range(6): g.box((-.72, .12, 1.12 + k * .1), (1.12, .98, .035), "steel", bevel=0)
    g.box((-.72, .12, 1.68), (.85, .7, .14), "steel", bevel=.03)
    g.lathe((-.72, -.55, .92), [(.56, 0), (.56, .16), (.48, .26), (.16, .28), (.14, .34), (0, .34)], "gen_red", 16, (90, 0, 0), smooth=35)                                              # recoil starter
    for k in range(8): a = 2 * pi * k / 8; g.box((-.72 + .34 * math.cos(a), -.815, .92 + .34 * math.sin(a)), (.2, .03, .05), "soot", (0, -math.degrees(a), 0), bevel=0)
    g.box((-.3, -.78, 1.36), (.3, .1, .1), "rubber", (0, 15, 0), bevel=.03); g.tube([(-.55, -.78, 1.12), (-.36, -.78, 1.33)], .025, "rubber", 4)
    g.lathe((-.1, .05, .95), [(.52, 0), (.6, .06), (.6, .85), (.55, .95), (.55, 1.25), (.42, 1.36), (.12, 1.38)], "steel", 16, (0, 90, 0), smooth=35)                                    # alternator
    for k in range(7): a = 2 * pi * k / 7; g.box((1.22, .05 + .3 * math.cos(a), .95 + .3 * math.sin(a)), (.08, .24, .06), "soot", (math.degrees(a), 0, 0), bevel=0)
    H = lambda sx, sy, z, c=.16: [(sx - c, -sy, z), (sx, -sy + c, z), (sx, sy - c, z), (sx - c, sy, z), (-sx + c, sy, z), (-sx, sy - c, z), (-sx, -sy + c, z), (-sx + c, -sy, z)]
    g.loft([H(1.2, .72, 1.78), H(1.34, .86, 1.88), H(1.36, .88, 2.1), H(1.38, .9, 2.13), H(1.36, .88, 2.16), H(1.3, .82, 2.42), H(1.1, .64, 2.54)], "gen_red", (-.05, .05, 0), smooth=35, jitter=.02)                # tank
    g.lathe((-.75, .05, 2.52), [(.22, 0), (.22, .1), (.17, .14), (0, .14)], "steel_dark", 10, smooth=40); g.box((.55, .05, 2.55), (.42, .26, .06), "glass", bevel=.02)
    g.box((.72, -.86, 1.12), (1.45, .3, 1.12), "steel_dark", (-3, 0, 0), bevel=.04); g.box((.72, -1.02, 1.12), (1.34, .04, 1.0), "paint_grey", (-3, 0, 0), bevel=.015)                    # control panel
    for x in (.35, .85): g.cyl((x, -1.05, .9), .17, .06, "plastic", 12, (87, 0, 0), bevel=.015); 
    for x in (.35, .85):
        for d, z in ((-.06, .04), (.06, .04), (0, -.06)): g.box((x + d, -1.085, .9 + z), (.035, .02, .07), "soot", bevel=0)
    g.cyl((.32, -1.03, 1.4), .15, .07, "ceramic", 12, (87, 0, 0), bevel=.015); g.box((.35, -1.075, 1.42), (.02, .02, .14), "gen_red", (0, 30, 0), bevel=0); g.box((.72, -1.04, 1.4), (.2, .08, .26), "gen_red", (-3, 0, 0), bevel=.02); g.box((.72, -1.09, 1.45), (.12, .06, .1), "soot", (18, 0, 0), bevel=.01)
    g.cyl((1.1, -1.05, 1.42), .08, .1, "steel", 8, (87, 0, 0)); g.cyl((1.22, -1.05, .95), .07, .12, "brass", 7, (87, 0, 0))
    g.lathe((-.95, .82, 1.32), [(.05, -.62), (.3, -.58), (.34, -.5), (.34, .5), (.3, .58), (.05, .62)], "rust", 12, (0, 90, 0), smooth=40); g.tube([(-.95, .3, 1.5), (-1.05, .55, 1.45), (-1.05, .7, 1.35)], .08, "rust", 7); g.tube([(-1.5, .82, 1.32), (-1.72, .84, 1.34), (-1.8, .95, 1.36)], .07, "rust", 7)
    g.box((-1.38, -.2, 1.35), (.22, .7, .6), "plastic", bevel=.05); g.tube([(-1.3, -.2, 1.15), (-1.2, .0, 1.05), (-1.0, .1, 1.1)], .06, "rubber", 6)                                  # air cleaner
    g.tube([(.2, -.05, 1.8), (.0, -.35, 1.6), (-.2, -.35, 1.3)], .035, "rubber", 5); g.tube([(1.45, .4, 1.8), (1.62, .1, 1.3), (1.5, -.4, .7), (1.2, -.8, .6)], .035, "paint_yellow", 5)

def crate(lid=False):
    X, Y, H = 1.8, 1.2, 2.1
    if lid:
        for i, (y, w) in enumerate(courses_(2 * Y + .1, 4)): g.plank((R.uniform(-.02, .02), y - Y - .05, .1), (2 * X + .12, w - .025, .14), W(), warp=.012, chip=.03)
        for x in (-1.25, 1.3): g.plank((x, 0, .23), (.42, 2 * Y - .04, .13), "plank_c", (0, 0, R.uniform(-1, 1)), warp=.01, chip=.03)
        g.plank((0, 0, .225), (2.35, .34, .12), "plank_b", (0, 0, 30), warp=.01, chip=.03)
        for x in (-1.25, 1.3):
            for y in (-1.0, -.4, .35, .95): nail((x + R.uniform(-.08, .08), y, .295), (0, 0, 1), .045, .02)
        for x in (-.9, .9): g.box((x, Y + .06, .1), (.34, .06, .2), "rust", bevel=.012); g.cyl((x, Y + .1, .03), .055, .4, "rust", 7, (0, 90, 0), bevel=0)
        g.box((0, -Y - .08, .04), (.28, .05, .36), "steel_dark", bevel=.012); return
    for s in (-1, 1):
        for i, (z, h) in enumerate(courses_(H - .1, 4)):
            g.plank((0, s * (Y - .07), z + .1), (2 * X - .02, .13, h - .03), W(), (0, R.uniform(-.4, .4), 0), warp=.012, chip=.03); 
        for i, (z, h) in enumerate(courses_(H - .1, 4)): g.plank((s * (X - .09), 0, z + .1), (.13, 2 * Y - .3, h - .03), W(), (R.uniform(-.4, .4), 0, 0), warp=.012, chip=0)
        for x in (-1, 1): g.box((x * (X - .16), s * (Y + .03), H / 2 + .03), (.4, .12, H + .04), "plank_c", (0, R.uniform(-.6, .6), 0), bevel=.02); g.box((x * (X + .02), s * (Y - .2), H / 2 + .03), (.12, .4, H), "plank_b", bevel=.02)
        for x in (-1, 1):
            for z in (.3, .85, 1.35, 1.9): nail((x * (X - .16) + R.uniform(-.08, .08), s * (Y + .09), z), (0, s, 0), .045, .02)
        g.plank((0, s * (Y + .02), 1.05), (3.5, .1, .36), "plank_a", (0, 26 * s, 0), warp=.01, chip=.03)
        g.tube([(s * (X + .06), -.42, 1.5), (s * (X + .15), -.36, 1.3), (s * (X + .18), 0, 1.18), (s * (X + .15), .36, 1.3), (s * (X + .06), .42, 1.5)], .055, "rope", 6)
        for y in (-.42, .42): g.box((s * (X + .02), y, 1.52), (.12, .2, .16), "rust", bevel=.02)
        for x in (-1, 1): g.box((x * (X + .02), s * (Y + .02), .14), (.22, .22, .3), "rust", bevel=.02)
    for i, (y, w) in enumerate(courses_(2 * Y - .2, 3)): g.plank((0, y - Y + .1, .17), (2 * X - .2, w - .02, .12), W(), warp=.01, chip=0)
    g.box((0, 0, .06), (3.3, 1.9, .12), "plank_c", bevel=.02)
    g.box((0, -Y - .1, 1.82), (.34, .06, .44), "steel_dark", bevel=.015); g.tube([(-.09, -Y - .13, 1.8), (-.08, -Y - .22, 1.76), (.08, -Y - .22, 1.76), (.09, -Y - .13, 1.8)], .03, "steel", 5)

def floodlight():
    for i, a in enumerate((-90, 38, 152)):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); r = (1.75, 1.6, 1.85)[i]
        g.tube([(.16 * c, .16 * s, 3.1), (r * c, r * s, .12)], .075, "steel_dark", 7); g.tube([(.13 * c, .13 * s, 1.35), (r * .57 * c, r * .57 * s, 1.35)], .05, "steel", 6)
        g.lathe((r * c, r * s, 0), [(.15, 0), (.14, .1), (.09, .2)], "rubber", 8); g.box((.17 * c, .17 * s, 3.1), (.2, .16, .28), "plate", (0, 0, a), bevel=.02)
    g.cyl((0, 0, 2.55), .12, 2.7, "steel_dark", 10, bevel=.02); g.cyl((0, 0, 4.6), .085, 2.4, "steel", 9, bevel=0, smooth=50); g.cyl((0, 0, 1.35), .17, .22, "plate", 10); g.cyl((0, 0, 3.12), .18, .34, "plate", 10); g.cyl((0, 0, 3.95), .15, .22, "steel_dark", 10)
    g.cyl((.2, 0, 3.95), .05, .3, "steel_dark", 6, (0, 90, 0)); g.cyl((.38, 0, 3.95), .12, .08, "plastic", 7, (0, 90, 0))
    g.tube([(-1.35, 0, 5.72), (0, 0, 5.8), (1.35, 0, 5.77)], .085, "steel_dark", 7); g.box((0, 0, 5.78), (.34, .3, .3), "plate", (0, 2, 0), bevel=.03)
    for s, tilt, yaw in ((-1, 14, -9), (1, 24, 12)):
        M = Matrix.Translation((s * .92, -.12, 6.55)) @ Matrix.Rotation(math.radians(yaw), 4, "Z") @ Matrix.Rotation(math.radians(tilt), 4, "X")
        def put(fn, p, *a, r=(0, 0, 0), **k):
            ob = fn((0, 0, 0), *a, **k); ob.matrix_world = M @ Matrix.LocRotScale(Vector(p), Euler([math.radians(x) for x in r]), None); return ob
        q = lambda x, z, c=.09: [(-x + c, -z), (x - c, -z), (x, -z + c), (x, z - c), (x - c, z), (-x + c, z), (-x, z - c), (-x, -z + c)]
        ob = g.loft([[(x, y, z) for x, z in q(w, h)] for y, w, h in ((-.36, .84, .64), (-.3, .84, .64), (.02, .72, .52), (.26, .5, .4), (.34, .42, .34))], "paint_yellow", smooth=30); ob.matrix_world = M
        for a, b, c, d in (((0, -.38, .6), 1.7, .1, .1), ((0, -.38, -.6), 1.7, .1, .1)): put(g.box, a, (b, c, d), "steel_dark", bevel=.015)
        for x in (-.8, .8): put(g.box, (x, -.38, 0), (.1, .1, 1.2), "steel_dark", bevel=.015)
        put(g.box, (0, -.37, 0), (1.56, .05, 1.14), "lens", bevel=0); put(g.cyl, (0, -.4, 0), .045, 1.2, "ceramic", 6, r=(0, 90, 0), bevel=0)
        for x in (-.45, 0, .45): put(g.box, (x, -.44, 0), (.035, .035, 1.26), "steel", bevel=0)
        for z in (-.3, 0, .3): put(g.box, (0, -.45, z), (1.66, .035, .035), "steel", bevel=0)
        for k in range(5): put(g.box, (-.4 + k * .2, .32, 0), (.04, .24, .74), "steel_dark", bevel=0)
        put(g.box, (0, .32, .46), (.4, .22, .2), "plastic", bevel=.03)
        b = [M @ Vector(p) for p in ((-.92, .0, 0), (-.92, .03, -.5), (-.7, .08, -.8), (.7, .08, -.8), (.92, .03, -.5), (.92, 0, 0))]; g.tube(b, .05, "steel_dark", 6)
        for x in (-.9, .9): put(g.cyl, (x, 0, 0), .11, .16, "plastic", 8, r=(0, 90, 0))
        g.tube([M @ Vector((0, .42, .46)), Vector((s * .75, .55, 6.1)), Vector((s * .35, .35, 5.5)), Vector((s * .1, .13, 4.9)), Vector((-s * .1, .12, 4.3)), Vector((s * .12, .15, 3.6))], .04, "rubber", 5)
    g.tube([(.12, .15, 3.6), (-.16, .1, 2.9), (.15, .1, 2.2), (.1, .2, 1.3), (.3, .5, .4), (.7, .9, .05), (1.2, .9, .05), (1.3, 1.3, .05), (.8, 1.5, .05), (.5, 1.2, .05), (1.0, .95, .1), (1.9, 1.5, .05)], .045, "rubber", 5)
    lash((0, 0, 4.95), (0, 0, 1), .11, 2, .07, "tape", .03)

K = lambda t, **k: dict(dict(tris=t, tex=1024, mud=.5, views=V), **k)
MODELS = {"Workbench": (workbench, K(3500)), "Forge": (forge, K(3500)), "CementMixer": (mixer, K(3500)), "Campfire": (campfire, K(3500)), "Generator": (generator, K(3500)),
          "StorageCrate": (crate, K(3500)), "StorageCrateLid": (lambda: crate(True), K(900, mud=0)), "Floodlight": (floodlight, K(3000))}
if __name__ == "__main__": main(MODELS)
