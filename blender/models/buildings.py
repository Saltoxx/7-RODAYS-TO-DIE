"""House and shop kit. blender ... --python models/buildings.py -- Name [Name...] | all [--preview]"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from buildings_lib import *
STUDS = [-5.93, -4.5, -3, -1.5, 0, 1.5, 3, 4.5, 5.93]
WALL = [("front", (.45, -1, .12), .95, None), ("back", (-.45, 1, .12), .95, None), ("close", (.5, -1, .1), .36, (0, -.3, 5)), ("closeback", (-.5, 1, .1), .36, (0, .3, 5))]
MODELS = {}
def model(tris, tex=1024, seed=1, views=None, **k):
    def d(f): MODELS[f.__name__] = (f, tris, tex, seed, views, k); return f
    return d
full = lambda k: [(-6, 6, 0, 0)]
def around(op): return lambda k: [(-6, op[0], 0, 0), (op[1], 6, 0, 0)] if op[2] - .01 <= k * CO < op[3] - .01 else [(-6, 6, 0, 0)]

# ================================================================ house walls
@model(1800, 2048, 11, WALL)
def HouseWallSolid():
    siding(full, missing={(13, 1), (14, 1), (4, 0)}, pop={(15, 1), (9, 0)})
    bx(-6, 6, -.245, -.15, 0, 12, "sheath"); frame(STUDS)
    h = (-2.3, 6.6, 2.3, 2.6); plaster(holes=[h, (3.9, 1.7, 1.2, 1.1)]); lath(*h, .3); lath(3.9, 1.7, 1.2, 1.1, .1); base_board()

def window_wall(planks, hole, miss, pop):
    op = (-2, 2, 3.5, 8.5); siding(around(op), missing=miss, pop=pop)
    punch(bx(-6, 6, -.245, -.15, 0, 12, "sheath"), rect(*op)); frame([-5.93, -4.5, -3, 3, 4.5, 5.93])
    plaster(op, [hole]); lath(*hole[:4]); base_board(); window(op); boards(planks, -.56)
@model(1800, 2048, 12, WALL)
def HouseWallWindow(): window_wall([(.1, 4.5, 5.3, .75, 4), (-.1, 5.75, 5.0, .85, -5), (.2, 7.1, 5.4, .7, 2.5), (0, 8.1, 4.9, .65, -9)], (-4.2, 8.8, 1.2, 1.6), {(20, 0)}, {(4, 0)})
@model(1800, 2048, 13, WALL)
def HouseWallWindowB(): window_wall([(-.2, 4.35, 5.1, .8, -3), (.3, 6.2, 5.6, .7, 13)], (4.3, 3.2, 1.1, 1.7), {(2, 1), (3, 1)}, {(18, 1)})

DOOR = (-2, 2, 0, 8)
@model(1800, 2048, 14, WALL)
def HouseWallDoor():
    siding(around(DOOR), missing={(17, 0), (18, 0)}, pop={(6, 1)})
    punch(bx(-6, 6, -.245, -.15, 0, 12, "sheath"), rect(-2, 2, -1, 8)); frame([-5.93, -4.5, -3, 3, 4.5, 5.93])
    h = (3.9, 9.3, 1.6, 1.5); plaster(DOOR, [h]); lath(*h[:4]); base_board(DOOR); casing(DOOR, sill=False)
    g.box((0, -.05, .05), (4, 1, .12), "wood_old", bevel=.02)                                # worn threshold
    g.box((1.86, .1, 4), (.12, .16, 7.9), "trim_in", bevel=0); g.box((-1.86, .1, 4), (.12, .16, 7.9), "trim_in", bevel=0)
    g.plank((1.7, .2, 4.1), (.1, .12, 1.7), "lath", (0, 11, 0), chip=.3)                      # stop split off by the kick

@model(1800, 2048, 15, WALL)
def HouseWallDamaged():
    lo, hi = 1.5, 8.0; e = {k: (-2.9 + 1.1 * abs(k * CO - 4.6) / 3 + r.uniform(-.6, .5), 2.6 - .9 * abs(k * CO - 5.2) / 3 + r.uniform(-.5, .6)) for k in range(24)}
    siding(lambda k: [(-6, e[k][0], 0, .45), (e[k][1], 6, .45, 0)] if lo <= k * CO < hi else [(-6, 6, 0, 0)], pop={(3, 1), (16, 0)})
    for i in range(12):                                                                         # sheathing boards, snapped off further in
        z = i; o = lo - .4 < z < hi - .6
        for a, b, j in (((-6, e[2 * i][0] + r.uniform(.1, .6), 1), (e[2 * i][1] - r.uniform(.1, .6), 6, 0)) if o else ((-6, 6, 2),)):
            board(a, b, z, 1, "sheath", -.245, 0, jag=((0, .35), (.35, 0), (0, 0))[1 - j if j < 2 else 2])
    frame([-5.93, -4.5, -3, 3, 4.5, 5.93])
    for x, a, b in ((-1.5, 0, 12), (1.5, 0, 12)): bx(x - .07, x + .07, -.15, .2, a, b, "wood")
    g.plank((0, .02, 1.45), (.15, .34, 2.9), "wood", (0, 2, 0), chip=.5); g.plank((.12, .05, 10.2), (.15, .34, 3.6), "wood", (3, -3, 0), chip=.6)
    h = (-.1, 5.2, 3.6, 4.0, 30, .1); plaster(holes=[h]); base_board()
    z = 1.5
    while z < 9:                                                                                # lath torn back to the edges of the hole
        z += .24; q = 3.5 * math.sqrt(max(0, 1 - ((z - 5.2) / 4.1) ** 2)); a = -q + r.uniform(.3, 1.5); b = q - r.uniform(.3, 1.5)
        for x0, x1 in ((-q - .5, a), (b, q + .5)):
            if r.random() > .5: g.box(((x0 + x1) / 2, .225, z), (x1 - x0, .05, .17), "lath", (0, r.uniform(-2, 2), 0), bevel=0)
    boards([(.1, 3.3, 7.6, .8, -7), (-.3, 6.9, 7.2, .75, 9)], -.45)
    for x, z, a, L in ((-2.2, 5.6, 20, 1.6), (2.2, 4.3, -28, 1.5), (1.9, 7.2, 35, 1.2)): g.plank((x, -.36, z), (L, .08, .34), "siding", (0, a, r.uniform(-14, 14)), chip=.4)

@model(1200, 2048, 16, WALL)
def HouseInnerWall():
    """Partition with a doorway, plaster on both faces."""
    frame([-5.93, -4.5, -3, 3, 4.5, 5.93]); punch(bx(-6, 6, -.17, -.15, 0, 12, "felt"), rect(-2, 2, -1, 8))
    h1, h2 = (-4, 5.6, 1.5, 2.1), (3.9, 7.4, 1.4, 2.2)
    plaster(DOOR, [h1]); plaster(DOOR, [h2], -.35, -.25); lath(*h1[:4]); base_board(DOOR); casing(DOOR, "trim_in", sill=False)
    for i in range(18): g.box((3.9, -.225, 5.4 + i * .24), (3.0 * (1 if i % 5 else .5), .05, .17), "lath", (0, r.uniform(-1, 1), 0), bevel=0)
    for a, b in ((-6, -2.45), (2.45, 6)): bx(a, b, -.43, -.33, 0, .55, "trim_in")

@model(700, 2048, 20, WALL)
def HouseInnerWallSolid():
    frame([-5.93, -4.5, -3, -1.5, 0, 1.5, 3, 4.5, 5.93]); bx(-6, 6, -.17, -.15, 0, 12, "felt")
    h1, h2 = (2.6, 3.4, 1.8, 1.5), (-1.5, 8.3, 2.1, 1.7); plaster(holes=[h1]); plaster(None, [h2], -.35, -.25); lath(*h1[:4]); base_board(); bx(-6, 6, -.43, -.33, 0, .55, "trim_in")
    for i in range(16): g.box((-1.5, -.225, 6.5 + i * .24), (4.4 * (1 if i % 4 else .4), .05, .17), "lath", (0, r.uniform(-1, 1), 0), bevel=0)

@model(700, 1024, 17, None, mud=.9)
def HouseCorner():
    """Corner boards, sat on a block pier that runs 1.5 below the wall base."""
    for sx, sy in ((0, -1), (1, 0), (0, 1), (-1, 0)):
        n = (sx * .43, sy * .43); w = .9
        g.box((n[0], n[1], 6), ((w if sy else .1), (w if sx else .1), 12), "trim", (r.uniform(-.1, .1), r.uniform(-.1, .1), 0), bevel=.02, cuts=2)
    bx(-.4, .4, -.4, .4, 0, 11.98, "wood_dark"); g.box((0, 0, -.76), (1.16, 1.16, 1.5), "cblock", bevel=.03, jitter=.04); g.box((0, 0, .03), (1.14, 1.14, .14), "trim", bevel=.02)

@model(900, 1024, 18, None, mud=1.0)
def HouseFoundation():
    """Block skirt, 1.5 high, under one wall."""
    a = outline_box(rect(-6, 6, 0, 1.44), -.45, .35, "cblock"); punch(a, rect(2.3, 3.7, .45, 1.05), -2, .1)
    bx(-6, 6, -.68, .35, -.02, .24, "conc", .05, cuts=5, jitter=.05)                                  # footing
    bx(2.2, 3.8, -.02, .05, .4, 1.1, "felt")
    for x in (2.32, 3.68): g.box((x, -.44, .75), (.17, .2, .78), "steel_dark", bevel=.02)               # cast vent: frame and heavy slats
    for z in (.42, 1.08): g.box((3, -.44, z), (1.53, .22, .16), "steel_dark", bevel=.02)
    for i, z in enumerate((.6, .76, .92)): g.box((3, -.38, z), (1.3, .22, .05), "rust", (-35, 9 if i == 1 else 0, 0), bevel=0)
    bx(-6, 6, -.48, .35, 1.38, 1.5, "wood_dark")
    for x, z, o in ((-5.25, .375, .05), (-2.25, 1.05, .04), (.75, .375, .06)): g.box((x, -.4, z), (1.42, .2 + o, .68), "cinder", (r.uniform(-2, 2), 0, r.uniform(-2, 2)), jitter=.03)
    for x in (-3.4, 4.6, 5.1): g.box((x, -.75, .12), (.6, .45, .35), "cinder", (r.uniform(-15, 15), r.uniform(-15, 15), r.uniform(0, 90)), jitter=.08)

@model(1500, 2048, 19, [("front", (.5, -1, .9), .8, None), ("close", (.4, -1, .6), .35, (1.6, .5, .3))], mud=0)
def HouseFloor():
    """Board floor, 0.5 thick. A few boards are gone, with joists and dirt below."""
    gaps = {(9, 1), (10, 1), (11, 2), (17, 0)}
    for k in range(20):
        y = -6 + .6 * k + .3; c = sorted(r.uniform(-4.5, 4.5) for _ in range(2)); c[1] = max(c[1], c[0] + 1.6); e = [-6, *c, 6]
        for i in range(3):
            if (k, i) in gaps: continue
            a, b = e[i] + .01 * (i > 0), e[i + 1] - .01 * (i < 2); d = r.uniform(-.018, 0); br = .0
            if (k, i + 1) in gaps: b -= r.uniform(0, .3)
            g.box(((a + b) / 2, y, .44 + d), (b - a, .585, .12), "floorb", (r.uniform(-.5, .5), r.uniform(-.06, .06), 0), bevel=0)
    for x in [-5.9 + 1.31 * i for i in range(10)]: bx(x - .08, x + .08, -6, 6, .06, .4, "wood_dark")
    bx(-6, 6, -6, 6, 0, .06, "felt")
    g.plank((1.8, .8, .56), (2.6, .5, .1), "floorb", (2, -3, 24), chip=.4)

# ================================================================ house roof
def slope(gone, hole=None):
    SLO = -1.75; there = lambda k, x: not gone(x, SLO + (k + .5) * EXPO); w = (SLOPE - SLO) / 14
    for x in (-5.0, -3.0, -1.0, 1.0, 3.0, 5.0):                                                 # rafters, 0.55 deep
        ob = strip(x - .08, x + .08, SLO + .1, SLOPE - .1, -.55, 0, "wood", 1, place=False); bm = bmesh.new(); bm.from_mesh(ob.data)
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 7, 0), plane_no=(0, 1, 0)); bm.to_mesh(ob.data); bm.free(); on_slope(ob)
    for i in range(14):
        a, b = SLO + i * w, SLO + (i + 1) * w; m = (a + b) / 2; t = r.uniform(-.03, .03); parts = [(-6, 6)]
        if hole:
            q = 1 - ((m - hole[1]) / hole[3]) ** 2
            if q > 0: q = hole[2] * math.sqrt(q); parts = [(-6, hole[0] - q + r.uniform(-.4, .4)), (hole[0] + q + r.uniform(-.4, .4), 6)]
        for p in parts: strip(*p, a, b, t, .1 + t, "sheath", 4 if len(parts) == 1 else 2)
    shingles(-6, 6, SLO, SLOPE + .08, there)
    for k in range(12): strip(-6 + k, -5 + k + .03, SLOPE - .62 - r.uniform(0, .05), SLOPE + .12, .1, .29 + .02 * (k % 2), "tabs", 1)   # ridge caps
    bx(-6, 6, -6.3, -6.18, -.02, .43, "sheath"); bx(-6, 6, -6.52, -6.33, -.55, .26, "trim"); strip(-6, 6, SLO - .1, SLO + .02, -.62, .12, "trim", 4)
    strip(-6, 6, SLOPE - .14, SLOPE - .02, -.75, -.02, "wood_dark", 4)                                # ridge board
ROOF = [("front", (.5, -1, .75), .8, None), ("under", (.5, -.5, -.9), .7, None), ("close", (.35, -1, .7), .32, (1.5, 0, 4.5)), ("eave", (.6, -1, .05), .3, (3, -7, 0))]
bump_out = lambda x, s, cx, cs, rx, rs: ((x - cx) / rx) ** 2 + ((s - cs) / rs) ** 2 + .55 * noise.noise((x * .9, s * .9, cx)) < 1
@model(1800, 2048, 21, ROOF, floor=False, mud=0)
def HouseRoof(): slope(lambda x, s: bump_out(x, s, -3.2, 8.2, 1.7, 1.5) or bump_out(x, s, 3.6, 1.2, 1.3, .9) or (abs(x - 1) < .4 and abs(s - 5) < .5) or noise.noise((x * 3.1, s * 2.7, 4)) > .52)
@model(1800, 2048, 22, ROOF, floor=False, mud=0)
def HouseRoofDamaged(): slope(lambda x, s: bump_out(x, s, .8, 6.2, 3.3, 3.7) or bump_out(x, s, -4.2, 1.6, 1.0, .8) or noise.noise((x * 3.1, s * 2.7, 9)) > .52, (.9, 6.0, 1.9, 2.4))

@model(1800, 2048, 23, [("front", (.35, -1, .1), .75, None), ("back", (-.4, 1, .0), .8, None), ("close", (.5, -1, .1), .33, (0, 0, 4))], floor=False, mud=0)
def HouseGableEnd():
    """24 wide triangle that closes the end of two roof slopes, with 1.1 of overhang and barge boards."""
    lim = lambda z: max(.05, 12 - max(0, z - TSHIN) / TAN)
    for k in range(15):
        z = k * CO; a, b = min(12, lim(z)), min(12, lim(z + CO + .09)); V = 1.3 if 3 <= z < 5.5 else 0
        if a < .3: continue
        for x0, x1, t0, t1 in (((-a, -V, -b, -V), (V, a, V, b)) if V else ((-a, a, -b, b),)):
            c = [x0, r.uniform(x0 + 2, x1 - 2), x1] if x1 - x0 > 6 else [x0, x1]
            for i in range(len(c) - 1):
                if (k, i) in {(2, 1), (7, 0)}: continue
                board(c[i], c[i + 1], z, dz=(0, 0) if i == 0 else (-.03, 0), top=(t0 if i == 0 else c[i], t1 if i == len(c) - 2 else c[i + 1]))
    s = outline_box([(-12, 0), (12, 0), (12, .52), (0, 7.5), (-12, .52)], -.245, -.15, "sheath"); punch(s, rect(-1.2, 1.2, 3.1, 5.4))
    bx(-12, 12, -.15, .2, 0, .14, "wood")
    for x in range(-10, 11, 2): bx(x - .07, x + .07, -.15, .2, .1, .5 + (12 - abs(x)) * TAN, "wood")
    for x in (-1.35, 1.35): g.box((x, -.38, 4.25), (.35, .2, 2.9), "trim")                         # louvred vent
    for z in (2.9, 5.6): g.box((0, -.39, z), (3.05, .22, .34), "trim")
    for i in range(6): g.box((0, -.27, 3.25 + i * .4), (2.5, .34, .06), "trim", (-38 + r.uniform(-4, 4), r.uniform(-1, 1) - 7 * (i == 3), 0), bevel=0)
    SLO = -1.75
    for yaw in (1, -1):
        n0 = len(g.pieces); a0, a1 = (-1.15, .02) if yaw == 1 else (-.02, 1.15); e = a0 if yaw == 1 else a1
        shingles(a0, a1, SLO, SLOPE + .08, lambda k, x: not (yaw == 1 and k in (9, 10, 17) and x < -.5), place=False, seg=9)
        strip(a0, a1, SLO, SLOPE, 0, .1, "sheath", place=False); strip(a0, a1, SLO - .1, SLO + .02, -.62, .12, "trim", place=False)
        strip(a0, a1, SLOPE - .62, SLOPE + .12, .1, .3, "tabs", place=False)
        strip(min(e, e - yaw * -.1), max(e, e - yaw * -.1), SLO - .1, SLOPE + .06, -.65, .13, "trim", place=False)   # barge board
        w0 = -.36 if yaw == 1 else .26; strip(w0 - .08, w0 + .18, .1, SLOPE, -.4, .0, "trim", place=False)          # frieze under the soffit
        for s_ in (1.5, 5.5, 9.5): strip(a0, a1, s_, s_ + .15, -.4, 0, "trim", place=False)
        for ob in g.pieces[n0:]:
            for v in ob.data.vertices:
                x, s, t = v.co; y = -12 + s * COS - t * SIN; z = TSHIN + s * SIN + t * COS; v.co = (-y, x, z) if yaw == 1 else (y, -x, z)

@model(900, 1024, 24, [("front", (.6, -1, .15), .8, None), ("top", (.6, -1, .7), .3, (0, -1, 22)), ("close", (.6, -1, .2), .3, (0, -1, 8))], mud=.9)
def Chimney():
    """Outside chimney, 24.5 high. Its back is let into the wall it stands against (y=0 is that wall's centre line)."""
    B, S = (-2.4, 2.4, -2.4, -.25), (-1.4, 1.4, -2.2, -.25); ring = lambda b, z: [(b[0], b[2], z), (b[1], b[2], z), (b[1], b[3], z), (b[0], b[3], z)]
    g.loft([ring(B, 0), ring(B, 8.4), ring(S, 10.8), ring(S, 23.1)], "brickx")
    for z, o in ((23.1, .12), (23.4, .24)): bx(S[0] - o, S[1] + o, S[2] - o, S[3] + o, z, z + .3 + .001 * o, "brickx")
    cap = bx(-1.75, 1.75, -2.5, .05, 23.69, 23.95, "conc", .04, jitter=.04, cuts=2)
    for x in (-.65, .65): g.lathe((x, -1.2, 23.9), [(.44, 0), (.42, .15), (.36, .9), (.43, .95), (.43, 1.08), (.3, 1.08), (.28, .5), (0, .5)], "brickone", 10, (r.uniform(-3, 3), 4 if x > 0 else 0, 0))
    bx(-2.55, 2.55, -2.55, -.25, 0, .5, "conc", .05)
    for s in (-1, 1): g.box((s * 1.95, -1.32, 9.68), (.12, 2.25, 2.7), "conc", (0, s * -22.6, 0), bevel=.02)
    for x, y, z, a in ((1.0, -2.14, 22.7, 9), (-1.2, -2.14, 21.5, 0), (.4, -2.17, 16.35, 4)): g.box((x, y, z), (.72, .2, .25), "brickone", (0, a * .4, a), bevel=0)
    for i in range(5): loose(r.uniform(-2.4, 2.8), -2.95 - r.random() * .5, .15)

# ================================================================ porch, door
@model(2200, 2048, 25, [("front", (.6, -1, .3), .75, None), ("side", (-1, -.5, .15), .75, None), ("close", (.4, -1, .25), .35, (3, -6, 3)), ("roof", (-.4, -1, .9), .6, (0, -4, 10))], mud=1.0)
def Porch():
    """12 wide, y=0 is the house wall's centre line. Deck top 1.42, steps in the middle, lean-to roof sagging at one corner."""
    Y0, Y1 = -.32, -6.4; gone = {5, 17}
    for i in range(24):
        x = -5.75 + .5 * i
        if i in gone: g.plank((x, -1.7, 1.34), (.46, 2.7, .13), "porchpaint", chip=.6); continue
        g.box((x, (Y0 + Y1) / 2 - .05 + r.uniform(-.06, .06), 1.35 + r.uniform(-.015, .015)), (.475, Y0 - Y1 + .1, .14), "porchpaint", (r.uniform(-.2, .2), r.uniform(-1.5, 1.5), r.uniform(-.15, .15)), bevel=0)
    for y in (-6.3, -3.3, -.5): bx(-5.95, 5.95, y - .09, y + .09, .78, 1.28, "porchpaint" if y < -6 else "wood_dark")
    for s in (-1, 1): bx(s * 5.86 - .09, s * 5.86 + .09, -6.35, -.4, .78, 1.28, "porchpaint")
    for x in (-5.6, -2.1, 2.1, 5.6): g.box((x, -6.1, .4), (.8, .7, .9), "cinder", (0, 0, r.uniform(-6, 6)), bevel=0, jitter=.04)
    for x in [-5.4 + .55 * i for i in range(7)] + [2.6 + .55 * i for i in range(6)]:                    # broken skirt boards
        if r.random() > .2: g.box((x, -6.3, .42 + r.uniform(-.05, .1)), (.34, .07, .95), "wood_old", (0, r.uniform(-5, 5), 0), bevel=0)
    for x in (-1.9, 0, 1.9): g.prism((x, 0, 0), [(-6.3, 0), (-8.35, 0), (-8.35, .4), (-7.45, .4), (-7.45, .85), (-6.55, .85), (-6.55, 1.2), (-6.3, 1.2)], .16, "wood_dark", (0, 0, 90), bevel=0)
    for z, y, a in ((.46, -7.95, .6), (.91, -7.0, -1.4)): g.plank((0, y - .22, z), (4.3, .47, .13), "porchpaint", (0, a, 0)); g.plank((.05, y + .25, z), (4.25, .46, .13), "wood_old", (0, a * .6, .5))
    drop = lambda x, y: -.55 * max(0, (x + 1) / 7) ** 1.6 * max(0, min(1.1, (-y - .3) / 6.1))         # the far corner has given way
    n0 = len(g.pieces); PT = [(-5.6, 0), (-2.35, 0), (2.35, 0), (5.6, 0)]
    for x, _ in PT:
        lean = 0 if x < 5 else 3.2
        g.box((x + (.25 if lean else 0), -6.05, 5.72 + drop(x, -6) / 2), (.42, .42, 8.75 + drop(x, -6)), "porchpaint", (0, lean, 0), bevel=.03)
        g.box((x, -6.05, 1.75), (.6, .6, .7), "porchpaint", bevel=0); g.box((x + lean * .15, -6.05, 9.75 + drop(x, -6)), (.62, .6, .5), "porchpaint", bevel=0)
    def rail(x0, y0, x1, y1, miss):
        L = math.hypot(x1 - x0, y1 - y0); a = math.degrees(math.atan2(y1 - y0, x1 - x0)); c = ((x0 + x1) / 2, (y0 + y1) / 2); n = int(L / .52)
        for z, h in ((4.05, .16), (1.95, .16)): g.box((*c, z), (L + .1, .26, h), "porchpaint", (0, r.uniform(-.6, .6), a), bevel=0)
        for i in range(n):
            if i in miss: continue
            f = (i + .7) / n * .97; g.box((x0 + (x1 - x0) * f, y0 + (y1 - y0) * f, 3), (.15, .15, 2.1), "porchpaint", (0, r.uniform(-1.5, 1.5), a), bevel=0)
    rail(-5.6, -6.05, -2.35, -6.05, (3,)); rail(-5.6, -.4, -5.6, -6.05, (2, 3, 7)); rail(5.6, -.4, 5.6, -6.05, (5,))
    g.plank((3.7, -5.6, 1.9), (3.1, .24, .16), "porchpaint", (4, 14, 11), chip=.3)                     # the other front rail is on the deck
    for x, a in ((3.1, 30), (4.3, 75), (3.6, -20)): g.box((x, -4.6 + a * .004, 1.5), (1.9, .15, .15), "porchpaint", (0, 0, a), bevel=0)
    n1 = len(g.pieces); bx(-6, 6, -6.25, -5.85, 9.95, 10.45, "porchpaint", cuts=3)
    zt = lambda y: 11.75 + (y + .3) * .2                                                            # lean-to, 11 degrees
    def lean(x0, x1, y0, y1, t0, t1, mat, segs=4, tb=None):
        ob = strip(x0, x1, y0, y1, t0, t1, mat, segs, tb, place=False); 
        for v in ob.data.vertices: v.co = (v.co.x, v.co.y, zt(v.co.y) + v.co.z)
        return ob
    for x in (-5.85, -3.9, -1.95, 0, 1.95, 3.9, 5.85): lean(x - .08, x + .08, -6.9, -.3, -.42, 0, "wood", 1)
    for i in range(7): lean(-6.15, 6.15, -7.0 + i * .96, -7.0 + (i + 1) * .96 + .0, 0, .09, "sheath")
    lean(-6.2, 6.2, -7.08, -6.98, -.48, .1, "porchpaint"); 
    for s in (-1, 1): lean(s * 6.17 - .05, s * 6.17 + .05, -7.05, -.3, -.46, .1, "porchpaint", 1)
    lean(-6.0, 6.0, -.42, -.28, -.55, .16, "trim", 1)
    n2 = len(g.pieces); shingles(-6.25, 6.25, -7.1, -.3, lambda k, x: not (bump_out(x, k * .56, 3.9, 1.2, 1.5, 1.1) or bump_out(x, k * .56, -2.6, 4.2, .9, .6)), place=False, seg=6)
    for ob in g.pieces[n2:]:
        for v in ob.data.vertices: v.co.z += zt(v.co.y)
    for ob in g.pieces[n1:]:
        for v in ob.data.vertices: w = ob.matrix_world @ v.co; v.co.z += drop(w.x, w.y)

HINGE = dict(views=[("front", (.5, -1, .15), .8, None), ("back", (-.5, 1, .15), .8, None), ("close", (.4, -1, .1), .4, (3, 0, 3.8))], mud=.8)
@model(900, 1024, 26, **HINGE)
def FrontDoor():
    """Four-panel door, 3.7 x 7.8. Origin on the hinge line, leaf along +X. One lower panel is kicked through."""
    W, H = 3.7, 7.8; P = [(.55, 1.72, .95, 3.3), (1.98, 3.15, .95, 3.3), (.55, 1.72, 4.1, 7.2), (1.98, 3.15, 4.1, 7.2)]
    for x0, x1, z0, z1 in ((0, .55, 0, H), (3.15, W, 0, 3.4), (3.17, W, 4.05, H), (.55, 3.15, 0, .95), (.55, 3.15, 3.3, 4.1), (.55, 3.17, 7.2, H), (1.72, 1.98, .95, 3.3), (1.72, 1.98, 4.1, 7.2)):
        bx(x0, x1, -.13, .13, z0, z1, "door", .02, grain="Z" if z1 - z0 > 1 else "X")
    g.mesh([(3.16, y, z) for y in (-.1, .1) for z in (3.35, 4.1)] + [(x, y, z) for x, z in ((3.42, 3.36), (3.33, 3.6), (3.52, 3.78), (3.4, 4.1)) for y in (-.1, .1)],
        [(0, 4, 6, 8, 10, 1), (2, 5, 7, 9, 11, 3), (0, 4, 5, 2), (4, 6, 7, 5), (6, 8, 9, 7), (8, 10, 11, 9), (10, 1, 3, 11), (0, 1, 3, 2)], "wood", bevel=0, grain="Z")   # lock block torn out
    for i, (x0, x1, z0, z1) in enumerate(P):
        for y in (-.115, .115):
            for a in ((x0, x1, z0, z0 + .09), (x0, x1, z1 - .09, z1), (x0, x0 + .09, z0, z1), (x1 - .09, x1, z0, z1)): bx(a[0], a[1], y - .025, y + .025, a[2], a[3], "door", 0) if i != 1 else None
        if i == 1: outline_box([(x0, z0), (x0 + .5, z0), (x0 + .32, z0 + .5), (x0 + .4, z0 + .8), (x0 + .16, z0 + 1.0), (x0 + .22, z0 + 1.6), (x0, z0 + 2.0)], -.04, .04, "door", "Z"); outline_box([(x1, z1), (x1 - .8, z1), (x1 - .6, z1 - .35), (x1 - .35, z1 - .3), (x1 - .2, z1 - 1.1), (x1, z1 - 1.5)], -.04, .04, "door", "Z")
        else: bx(x0, x1, -.04, .04, z0, z1, "door", 0, grain="Z"); bx(x0 + .25, x1 - .25, -.075, .075, z0 + .25, z1 - .25, "door", .03, grain="Z")
    for s in (-1, 1): g.lathe((3.42, s * .13, 4.3), [(.14, 0), (.13, .04), (.05, .06), (.05, .16), (.13, .22), (.14, .3), (.08, .37), (0, .38)], "knob", 9, (-90 * s, 0, 0))
    for z in (.9, 3.9, 6.9): g.cyl((-.02, .13, z), .05, .5, "rust", 6)
    g.plank((1.7, -.2, 5.9), (3.0, .1, .6), "wood_old", (0, 7, 0), chip=.3)

@model(500, 1024, 27, **HINGE)
def ShopMetalDoor():
    """Steel service door, 3.7 x 7.8, hinge line at the origin. Dented and pried at the lock."""
    bm = bmesh.new(); nx, nz = 8, 12; rows = []
    for s in (-1, 1):
        for j in range(nz + 1):
            row = []
            for i in range(nx + 1):
                x, z = 3.7 * i / nx, 7.8 * j / nz; d = .1 * math.exp(-((x - 1.9) ** 2 + (z - 3) ** 2) / .5) + .07 * math.exp(-((x - 2.6) ** 2 + (z - 4.9) ** 2) / .25); e = .14 * max(0, 1 - abs(z - 3.9) / 1.0) * max(0, x - 3.0) / .7
                row.append(bm.verts.new((x, s * .1 + d - e, z)))
            rows.append(row)
    for b in (0, nz + 1):
        for j in range(nz):
            for i in range(nx): bm.faces.new((rows[b + j][i], rows[b + j][i + 1], rows[b + j + 1][i + 1], rows[b + j + 1][i]))
    F, B = rows[:nz + 1], rows[nz + 1:]
    for j in range(nz):
        for i in (0, nx): bm.faces.new((F[j][i], F[j + 1][i], B[j + 1][i], B[j][i]))
    for i in range(nx):
        for j in (0, nz): bm.faces.new((F[j][i], F[j][i + 1], B[j][i + 1], B[j][i]))
    g._add(bm, "metaldoor", (0, 0, 0), (0, 0, 0), "Z", 0, 50)
    bx(.5, 3.2, -.125, -.06, .35, 1.6, "steel", .015); bx(.75, 1.45, -.125, .13, 5.4, 6.9, "steel_dark", .02); bx(.85, 1.35, -.14, .145, 5.5, 6.8, "dglass", 0)
    for x in (1.0, 1.2): bx(x - .02, x + .02, -.17, -.13, 5.45, 6.85, "rust")
    bx(3.2, 3.5, -.2, -.04, 3.6, 4.6, "steel", .02); g.tube([(3.35, -.15, 4.35), (3.35, -.36, 4.35), (2.95, -.37, 4.33)], .055, "steel", 6); g.tube([(.5, .15, 3.7), (.5, .33, 3.7), (3.3, .33, 3.65), (3.3, .1, 3.65)], .06, "steel", 6)
    for z in (.8, 3.9, 7): g.cyl((-.03, .08, z), .06, .55, "steel_dark", 6)

# ================================================================ shop
def plinth(op=None):
    for a, b in ([(-6, op[0]), (op[1], 6)] if op and op[2] == 0 else [(-6, 6)]): bx(a, b, -.45, -.3, 0, .9, "conc", 0); g.box(((a + b) / 2, -.38, .93), (b - a, .16, .12), "conc", (22, 0, 0), bevel=0)
@model(700, 2048, 31, WALL)
def ShopWallSolid():
    brickwall(); proud(3); plinth()
    for x, z in ((-3.2, 10.1), (3.1, 10.1)): g.box((x, -.4, z), (.5, .1, .5), "rust", (0, 45, 0), bevel=0)    # tie-rod plates
    for z0, z1 in ((2.2, 11.6),): g.tube([(4.9, -.52, z0), (4.9, -.52, z1)], .15, "rust", 7); g.tube([(4.9, -.52, z0), (4.75, -.7, z0 - .3)], .15, "rust", 7)   # snapped downpipe
    for z in (3, 6.5, 10.5): g.box((4.9, -.45, z), (.5, .28, .12), "steel_dark", bevel=0)
    bx(-6, 6, .33, .42, 0, .5, "trim_in")

SWIN = (-4.8, 4.8, 1.8, 9.0)
@model(1500, 2048, 32, WALL)
def ShopWallWindow():
    x0, x1, z0, z1 = SWIN; brickwall(SWIN); proud(3, SWIN); plinth()
    bx(-5.3, 5.3, -.42, .36, z1, z1 + .75, "conc", .03, jitter=.02); bx(-5.05, 5.05, -.55, .42, z0 - .3, z0 + .03, "conc", .04, jitter=.03)
    F = "shopframe"; tz = 7.1; bars = (-1.6, 1.6)
    for x in (x0 + .13, x1 - .13): bx(x - .16, x + .16, -.22, .12, z0, z1, F)
    for x in bars: bx(x - .12, x + .12, -.24, .14, z0, z1, F, .02)
    for z, h in ((z0 + .15, .34), (tz, .26), (z1 - .1, .26)): bx(x0, x1, -.21, .11, z - h / 2, z + h / 2, F)
    y = -.05; a, b = x0 + .28, bars[0] - .1
    shard([(a, z0 + .3), (b, z0 + .3), (b, 3.1), (b - .5, 2.5), (b - 1.1, 2.7), (a + .9, 3.6), (a + .5, 5.2), (a, 5.9)], y); shard([(b, 7), (b - 1.4, 7), (b - .8, 6.3), (b - .4, 6.1), (b, 5.1)], y)
    a, b = bars[0] + .1, bars[1] - .1
    shard([(a, 2.1), (a + .9, 2.1), (a + .3, 2.6), (a, 3.6)], y); shard([(b, 2.1), (b, 4.4), (b - .35, 3.2), (b - .9, 2.7), (b - 1.6, 2.1)], y); shard([(a, 7), (a, 5.6), (a + .4, 6.4), (a + 1.2, 6.6), (a + 1.5, 7)], y)
    a, b = bars[1] + .1, x1 - .28; shard([(a, 2.1), (b, 2.1), (b, 3.6), (b - 1, 2.6), (a, 3)], y)
    for a, b, k in ((x0 + .28, -1.7, 0), (-1.5, 1.5, 1), (1.7, x1 - .28, 2)):                         # transom lights
        shard([(a, 7.2), (b, 7.2), (b, 8.8), (a, 8.8)] if k == 0 else [(a, 7.2), (a + .8, 7.2), (a + .5, 7.8), (a + .7, 8.8), (a, 8.8)], y)
    g.box((3.2, -.33, 4.0), (3.6, .12, 4.3), "ply", (0, 1.5, 0), grain="X", bevel=.02)               # plywood sheet over the right light
    boards([(-.2, 3.4, 10.4, .8, 2.5), (-1.7, 5.2, 7.0, .75, -4), (-.9, 6.55, 8.8, .7, 3)], -.46)
    bx(-6, 6, .33, .42, 0, .5, "trim_in"); bx(-5.05, 5.05, .3, .95, z0 - .15, z0 + .01, "trim_in", .02)
g.MATS["ply"] = ("wood", (122, 108, 86), (100, 86, 67), {})

SDOOR = (-2, 2, 0, 8.4)
@model(900, 2048, 33, WALL)
def ShopWallDoor():
    brickwall(SDOOR); proud(3, SDOOR); plinth(SDOOR)
    bx(-2.7, 2.7, -.42, .36, 8.4, 9.15, "conc", .03, jitter=.02); bx(-2, 2, -.7, .35, 0, .25, "conc", .04, jitter=.02)
    for s in (-1, 1): bx(s * 1.9 - .1, s * 1.9 + .1, -.2, .2, .2, 8.25, "metaldoor", .015); bx(s * 1.78 - .04, s * 1.78 + .04, .02, .18, .2, 8.22, "metaldoor")
    bx(-2.02, 2.02, -.24, .24, 8.15, 8.42, "metaldoor", .015)
    g.box((3.6, -.38, 7.7), (.4, .1, .5), "rust", bevel=0); g.tube([(3.6, -.35, 7.8), (3.6, -.75, 8.05), (3.6, -1.2, 7.9)], .05, "rust", 6)    # dead lamp beside the door
    g.lathe((3.6, -1.2, 7.5), [(.55, 0), (.5, .08), (.18, .32), (.12, .42), (0, .42)], "steel_dark", 10, (6, 5, 0))
    for a, b in ((-6, -2), (2, 6)): bx(a, b, .33, .42, 0, .5, "trim_in")

@model(1800, 2048, 34, WALL)
def ShopWallBreach():
    L = [(0, -3.5), (1.2, -2.5), (2.6, -2.9), (4.2, -1.9), (5.4, -2.6), (6.6, -2.3), (7.5, -1.3), (8.7, -1.0)]; R = [(0, 3.6), (1.5, 2.7), (3.2, 3.1), (4.2, 1.9), (5.6, 1.5), (6.3, 1.9), (7.2, .6), (8.7, .3)]
    def at(P, z):
        for (a, x), (b, y) in zip(P, P[1:]):
            if z <= b: return x + (y - x) * (z - a) / (b - a)
    def hole(inner):
        w, top = (.5, 7.8) if inner else (0, 8.4); e = lambda P, s: stepped(lambda z: at(P, z) + s * w + r.choice((-.35, 0, 0, .45)), 0, top)
        return e(R, -1) + e(L, 1)[::-1]
    brickwall(breach=lambda i: [(x, z if z > .01 else -.5) for x, z in hole(i)]); proud(3, (-3, 3.5, 0, 8.5))
    for a, b in ((-6, -2.9), (3.5, 6)): plinth_part(a, b)
    rubble(.4, -1.1, 3.4, 2.1, .8, 22); rubble(.2, 1.1, 2.6, 1.6, .5, 10)
    for x, z, a in ((-1.3, 5.5, 12), (1.5, 6.4, -16), (2.6, 3.4, 10), (-2.3, 5.0, -9)): loose(x, r.uniform(-.2, .05), z, (4, a, r.uniform(-15, 15)))
    for a, b in ((-6, -2.7), (3.1, 6)): bx(a, b, .33, .42, 0, .5, "trim_in")
def plinth_part(a, b): bx(a, b, -.45, -.3, 0, .9, "conc"); g.box(((a + b) / 2, -.38, .93), (b - a, .16, .12), "conc", (22, 0, 0), bevel=0)

@model(1500, 2048, 35, WALL)
def ShopWallCrumbled():
    """Ruined end: full height at -X, broken down to knee height at +X."""
    f = lambda x, o: 13 if x < -3 else 12 - max(0, x + 2.8 + o) * 1.15 + 3.4 * noise.noise((x * .42, 3 + o * .3, 1))
    def ol(o):
        def edge(z):
            x = -6
            while x < 6 and f(x, o) > z: x += .1
            return x
        return [(-6, 0)] + stepped(edge, 0, 12) + [(-6, 12)]
    brickwall(out_=ol(0), in_=ol(.5)); proud(3, (-1, 6, 3, 12)); plinth_part(-6, 5.6); bx(-6, 5, .33, .42, 0, .5, "trim_in")
    for x in (-1.6, .3, 1.9, 3.6, 4.6): loose(x, r.uniform(-.1, .1), max(1.2, f(x, .25)) + .02, (r.uniform(-8, 8), r.uniform(-12, 12), r.uniform(-25, 25)))
    rubble(3.6, -1.1, 2.5, 1.3, .7, 20); rubble(3.4, 1.0, 2.1, 1.0, .4, 6)

@model(500, 1024, 36, [("front", (.6, -1, .15), .8, None), ("top", (.6, -1, .5), .3, (0, 0, 13.5))], mud=.8)
def ShopCorner():
    """Brick pier for wall ends, corners and mid-joints. Runs up past the roof to the parapet's height."""
    P = .55; bx(-P, P, -P, P, 0, 14.4, "brickx"); bx(-.66, .66, -.66, .66, 0, .95, "conc", .05, jitter=.02)
    bx(-.63, .63, -.63, .63, 11.7, 12.0, "brickx"); bx(-.7, .7, -.7, .7, 12.0, 12.3, "brickx"); g.box((0, 0, 14.55), (1.46, 1.46, .34), "conc", (0, 0, 1), bevel=.06, jitter=.05)
    g.box((0, 0, 14.8), (1.0, 1.0, .25), "conc", (0, 0, 1), bevel=.06, jitter=.04)

def parapet(broken):
    top = lambda x: 2.4 if not broken else 2.4 - 1.9 * max(0, 1 - abs(x - 1.2) / 2.3) ** .6 + .25 * noise.noise((x, 2, 2))
    pts = [(-6, 2.4)] if not broken else []
    if broken:
        n = 8; H = [max(.6, min(2.4, round(top(c) / BH) * BH)) for c in [-6 + (i + .5) * BW for i in range(15)]]
        for i, h in enumerate(H): pts += [(-6 + i * BW, h), (-6 + (i + 1) * BW, h)] if not pts or pts[-1][1] != h else []; pts[-1] = (-6 + (i + 1) * BW, h)
    else: pts.append((6, 2.4))
    outline_box([(-6, 0)] + pts + [(6, 0)], -.35, .35, "brickx")
    bx(-6, 6, -.43, -.3, -.3, 0, "brickx"); bx(-6, 6, -.52, -.3, 0, .3, "brickx")
    for i in range(15):
        if r.random() > .12: bx(-6 + BW * i + .1, -6 + BW * i + .5, -.5, -.3, -.6, -.3, "brickx")           # dentils
    for a, b in (((-6, -1.95), (-1.92, 1.9), (1.94, 6)) if not broken else ((-6, -2.7), (-2.66, -1.05), (3.55, 6))):
        g.box(((a + b) / 2, 0, 2.53), (b - a, 1.02, .28), "conc", (r.uniform(-.6, .6), 2.0 if broken and b == -1.05 else r.uniform(-.2, .2), 0), bevel=.05, jitter=.03)
    bx(-6, 6, .3, .42, .2, 1.1, "felt")                                                               # roofing felt turned up the back
    if broken:
        for x in (-.7, .3, 1.5, 2.6): loose(x, r.uniform(-.1, .1), max(.6, round(top(x) / BH) * BH) + .15, (r.uniform(-8, 8), r.uniform(-8, 8), r.uniform(-30, 30)))
        g.box((1.4, 1.15, .75), (2.3, 1.0, .27), "conc", (28, 12, 24), bevel=.05, jitter=.06)
PV = [("front", (.4, -1, .3), .7, None), ("back", (-.4, 1, .4), .7, None), ("close", (.4, -1, .3), .3, (1, 0, 1.5))]
@model(700, 1024, 37, PV, mud=0)
def ShopParapet(): parapet(False)
@model(800, 1024, 38, PV, mud=0)
def ShopParapetBroken(): parapet(True)

@model(1200, 2048, 39, [("front", (.5, -1, .8), .8, None), ("under", (.5, -.8, -.7), .8, None), ("close", (.4, -1, .5), .35, (2, -1, .5))], floor=False, mud=0)
def ShopRoof():
    """Flat roof bay: tarred felt on boards, joists hanging 0.9 below the wall top. z=0 is the wall top."""
    n = 6; vs = [(-6 + 2 * i, -6 + 2 * j, .33 - (0 if i in (0, n) or j in (0, n) else r.uniform(.02, .12))) for j in range(n + 1) for i in range(n + 1)]; m = len(vs)
    b = [i for i in range(n + 1)] + [n + (n + 1) * j for j in range(1, n + 1)] + [n * (n + 1) + i for i in range(n - 1, -1, -1)] + [(n + 1) * j for j in range(n - 1, 0, -1)]
    f = [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(n) for i in range(n)]
    g.mesh(vs + [(vs[i][0], vs[i][1], .1) for i in b], f + [(b[i], b[(i + 1) % len(b)], m + (i + 1) % len(b), m + i) for i in range(len(b))] + [tuple(range(m, m + len(b)))], "tar", bevel=0, smooth=50)
    for i in range(12): bx(-6 + i, -5.0 + i, -6, 6, r.uniform(-.012, .0), .12, "sheath")
    for y in range(-5, 6, 2): g.box((0, y, -.45), (12, .26, .9), "wood", (r.uniform(-1, 1), 0, 0), bevel=0)
    for a, b_, c, d, t in ((-6, 6, -3.1, -2.4, 0), (-6, 6, 1.6, 2.3, 0), (-3, 1.2, -1.6, .9, 8)): g.box(((a + b_) / 2, (c + d) / 2, .3), (b_ - a, d - c, .1), "felt", (0, 0, t), bevel=.02, cuts=4, jitter=.03 if t else 0)
    g.cyl((3.4, 3.6, .9), .3, 1.5, "rust", 9, (3, 4, 0)); g.lathe((3.4, 3.6, 1.6), [(.5, 0), (.5, .1), (.12, .4), (0, .4)], "rust", 9, (6, 9, 0)); g.box((3.4, 3.6, .36), (1.2, 1.2, .12), "steel_dark", (0, 0, 7), bevel=.02)

@model(200, 1024, 42, None, mud=.5)
def ShopBeam():
    """12-stud timber beam on a pipe column, carries the roof joists where two bays meet. z=0 is the ground."""
    g.box((0, 0, 10.66), (12, .6, .9), "wood", bevel=.03, cuts=2, jitter=.02); g.cyl((0, 0, 5.2), .24, 9.9, "rust", 10); g.box((0, 0, 10.16), (1.3, .56, .12), "steel_dark", bevel=.02); g.box((0, 0, .29), (.9, .9, .14), "steel_dark", bevel=.02)

@model(400, 1024, 40, [("front", (.5, -1, .9), .8, None), ("close", (.4, -1, .6), .35, (1, .5, .3))], mud=.3)
def ShopFloor():
    """Concrete slab, 0.25 thick, with the last of a tile floor."""
    bx(-6, 6, -6, 6, 0, .25, "lino")
    for _ in range(9): g.box((r.uniform(-5, 5), r.uniform(-5, 5), .27), (r.uniform(.4, .95), r.uniform(.4, .9), .05), r.choice(["plaster", "tar"]), (r.uniform(-3, 3), r.uniform(-3, 3), r.uniform(0, 90)), bevel=0)
    for _ in range(12): g.box((r.uniform(-5.4, 5.4), r.uniform(-5.4, 5.4), .3), (r.uniform(.15, .4), r.uniform(.15, .35), .15), "conc", (0, 0, r.uniform(0, 90)), bevel=0, jitter=.08)

@model(600, 2048, 41, [("front", (.25, -1, .1), .7, None), ("close", (.4, -1, .1), .3, (-4, 0, 1.3))], mud=0, floor=False)
def ShopSign():
    """HARLOW FEED, 17 x 2.6 painted boards on iron brackets. y=0 is the back of the board."""
    sign("signpaint", os.path.join(ROOT, "harlow_mask.png"), 17, 2.6, (148, 132, 98), (116, 102, 76), (72, 30, 24))
    for i in range(4):
        z = .1 + .6 * i + .3; L = 16.6; a, b = -8.3, 8.3
        if i == 3: b = 5.9
        g.plank(((a + b) / 2, -.12, z), (b - a, .12, .585), "signpaint", (r.uniform(-1, 1), r.uniform(-.08, .08), 0), warp=.03, chip=.12 if i != 3 else .5, bevel=.012)
    for z in (.08, 2.52): bx(-8.45, 8.45 if z < 1 else 5.6, -.24, 0, z - .1, z + .1, "trim", .02)
    for x in (-8.38, 8.38): bx(x - .1, x + .1, -.23, 0, -.02, 2.6 if x < 0 else 1.95, "trim", .02)
    for x in (-6.5, -2, 2.5, 6.8): bx(x - .1, x + .1, -.07, .5, .0, 2.5 if x < 5 else 1.9, "rust")

# ================================================================
if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]; pv = "--preview" in a; names = [x for x in a if x[0] != "-"]
    for n in list(MODELS) if names == ["all"] else names:
        f, tris, tex, seed, views, k = MODELS[n]; g.start(seed); materials(); f(); cull(views is WALL and "Crumbled" not in n)
        g.finish(n, tris=tris, tex=tex, origin=(0, 0, 0), views=views, preview=pv, samples=10 if pv else 24, **k)
