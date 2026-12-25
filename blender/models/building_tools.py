"""Digging tools (origin at the grip, shaft up +Z, blade towards -Y) and the wall torch, window frames and shutters.
-- [--preview] [Name ...]"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import weapons_kit as w
from weapons_kit import *

CLEAN = {"haft_t": ("wood", (118, 97, 72), (70, 54, 40), {}), "steel_t": ("metal", (84, 85, 86), (54, 55, 57), {"rust": -.1, "rough": .5}), "edge_t": ("metal", (150, 150, 147), (104, 104, 102), {"rust": 0, "rough": .36}),
    "case_t": ("paint", (156, 104, 38), (112, 74, 30), {"rust": .2}), "black_t": ("plain", (44, 44, 45), (30, 30, 31), {"rough": .65})}
g.MATS.update(CLEAN)

def shaft(z0, z1, rad=1.55, mat="haft_t"):
    p = Path([(0, 0, z0, rad, rad * 1.12, 2.3), (0, .1, z0 * .4 + z1 * .6 - 20, rad * .92, rad, 2.3), (0, 0, z1, rad * 1.05, rad * 1.15, 2.3)])
    sweep(p, mat, 18, 12, dome=(.5, .3), jitter=.05, bump=lambda d, a: .1 * noise.noise((math.cos(a), math.sin(a), d * .12)))
    return p

def shovel():
    start(.28, 301, .12)
    p = shaft(-34, 38)
    sweep([(-6.5, 0, -37, 1.5, 1.6, 2.3), (0, 0, -36.4, 1.75, 1.8, 2.3), (6.5, 0, -37, 1.5, 1.6, 2.3)], "haft_t", 9, 12, side=(0, 1, 0), dome=(.5, .5), jitter=.04)     # T handle
    lat((0, 0, -35.5), [(2.3, 0), (2.3, 4), (1.95, 4.6), (1.95, 8)], "steel_t", "Z", 12)
    lat((0, 0, 24), [(1.95, 0), (2.0, 1), (2.15, 9), (2.6, 15), (1.6, 18)], "steel_t", "Z", 12)                                                     # socket
    for z in (27, 32): rod((0, 0, z), .42, 5.0, "steel_t", "X", 8)
    S = []                                                                                                                                           # dished blade, flat shoulders, rounded point
    for z, hw, dish in ((37, 8.6, .5), (38.2, 10.2, .9), (43, 10.6, 1.5), (50, 10.4, 1.7), (56, 9.4, 1.5), (61, 7.2, 1.0), (64.4, 4.2, .5), (66.2, 1.2, .1)):
        us = [i / 6 * 2 - 1 for i in range(7)]; f = lambda u: dish * u * u * -1.5 + dish * .6
        S.append([V((u * hw, f(u) - .28, z)) * U[0] for u in us] + [V((u * hw, f(u) + .28, z)) * U[0] for u in us[::-1]])
    b = g.loft(S, "steel_t", grain="Z", smooth=30); recolor(b, "edge_t", lambda c, n: c.z > 57.5)
    for s in (-1, 1): box((s * 6.4, .2, 37.3), (6.6, 2.6, .8), "steel_t", bev=.12)                                                                   # foot rests
    sweep([(0, -.9, 38, 1.5, .9), (0, -.4, 46, 1.0, .7), (0, .3, 54, .3, .3)], "steel_t", 7, 10)                                                     # rib
    wrap(p, 27, 40, 2.6, .12, "friction", 12, lap=.3)
    done("Shovel", MELEE + [("close", (-.5, -1, .3), 18, (0, 0, 48))], 3000)

def pickaxe():
    start(.28, 311, .14)
    p = shaft(-33, 41, 1.7)
    lat((0, 0, 33.4), [(3.2, 0), (3.5, .8), (3.5, 7), (3.1, 7.8)], "steel_t", "Z", 12)
    arc = lambda y: 37.3 - .0085 * y * y
    def arm(s):
        st = [(0, s * y, arc(y), a, b, 3.2) for y, a, b in ((0, 2.5, 3.0), (6, 2.1, 2.5), (14, 1.7, 1.9), (22, 1.25, 1.35))]
        return st + ([(0, s * 29, arc(29), .6, .7, 2.4), (0, s * 32.5, arc(32.5), .12, .14, 2)] if s < 0 else [(0, s * 27, arc(27), 2.4, .8, 3.5), (0, s * 31, arc(31), 3.1, .22, 3.5)])
    for s in (-1, 1): k = sweep(arm(s), "steel_t", 16, 12, dome=(0, .1)); recolor(k, "edge_t", lambda c, n: abs(c.y) > 25.5)
    box((0, 0, 41.3), (.5, 3.2, .9), "wood_fresh", bev=.05)
    wrap(p, 6, 24, 2.6, .12, "friction", 12, lap=.3)
    done("Pickaxe", MELEE + [("close", (-1, -.8, .4), 20, (0, 0, 36))], 3000)

def auger():
    """Held like a gun: bit towards -Y, handles across X."""
    start(.28, 321, .16)
    zb = -7
    slab([(-7, -12, 1.5), (7, -12, 1.5), (7.6, 4, 1.5), (5.5, 8, 1.5), (-5.5, 8, 1.5), (-7.6, 4, 1.5)], zb - 6, zb + 5, "case_t", .5)                  # engine housing
    slab([(-5, -10, 1), (5, -10, 1), (5, 3, 1), (-5, 3, 1)], zb + 4.6, zb + 9, "black_t", .3)
    for i in range(6): box((0, -8.6 + i * 2.1, zb + 9.2), (8.4, .9, 1.0), "steel_t", bev=.12)                                                       # cooling fins
    lat((-7.2, -3, zb), [(3.8, 0), (3.8, 1.1), (3.2, 1.6), (0, 1.6)], "black_t", (0, -90, 0), 14); rod((-9.2, -3, zb), .8, 1, "steel_t", "X", 10)     # pull starter
    lat((4.4, 4.4, zb + 4.4), [(1.8, 0), (1.8, 1.5), (1.4, 1.9), (0, 1.9)], "black_t", "Z", 12)                                                     # filler cap
    lat((7.2, -5, zb + 1), [(1.7, 0), (1.7, 3.4), (1.3, 3.8), (.9, 3.8), (.9, 1.5)], "steel_t", (0, 90, 0), 12)                                     # exhaust
    g.tube([V(q) * U[0] for q in [(0, 6, zb + 7), (0, 9, zb + 10.4), (0, 14, zb + 10.8), (0, 19, zb + 9.4), (0, 20, zb + 4), (0, 13, zb - 2), (0, 7, zb - 2)]], 1.15 * U[0], "steel_t", 9)     # rear handle
    sweep([(0, 9.4, zb + 10.5, 1.75, 1.75), (0, 14, zb + 10.9, 1.9, 1.9), (0, 18, zb + 10, 1.75, 1.75)], "friction", 8, 12)
    box((0, 12.4, zb + 8.2), (1.1, 2.4, 1.8), "black_t", bev=.2)
    g.tube([V(q) * U[0] for q in [(-5.5, -10, zb + 2), (-10.5, -14, zb + 6), (-11.5, -16.4, zb + 10), (11.5, -16.4, zb + 10), (10.5, -14, zb + 6), (5.5, -10, zb + 2)]], 1.0 * U[0], "steel_t", 9)   # front bar
    for s in (-1, 1): rod((s * 7.6, -16.4, zb + 10), 1.6, 7, "friction", "X", 12)
    lat((0, -11, zb), [(4.6, 0), (4.6, 2), (3.2, 5), (2.4, 5.6), (2.4, 10)], "steel_t", "F", 14)                                                    # gearbox and chuck
    rod((0, -42, zb), 1.35, 46, "steel_t", (90, 0, 0), 10)
    n, turns, y0, y1 = 88, 5.5, -24, -64                                                                                                            # one screw blade
    bm = bmesh.new(); old = None
    for i in range(n + 1):
        t = i / n; a = 2 * P * turns * t; y = y0 + (y1 - y0) * t; rad = 6.6 * min(1, .35 + t * 8) * (1 if t < .9 else 1 - (t - .9) * 4); q = []
        for rr, dy in ((1.1, -.45), (rad, -.16), (rad, .16), (1.1, .45)): q.append(bm.verts.new(V((math.cos(a) * rr, y + dy, zb + math.sin(a) * rr)) * U[0]))
        if old: [bm.faces.new((old[k], old[(k + 1) % 4], q[(k + 1) % 4], q[k])) for k in range(4)]
        else: bm.faces.new(q)
        old = q
    bm.faces.new(old[::-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); sc = g._add(bm, "steel_t", (0, 0, 0), (0, 0, 0), "Y", 0, 35)
    recolor(sc, "edge_t", lambda c, nn: math.hypot(c.x, c.z - zb) > 6.0)
    lat((0, -64, zb), [(1.35, 0), (2.4, 1.2), (1.1, 4), (.1, 7)], "edge_t", "F", 8)
    done("Auger", [("front", (-1, 0, .12)), ("three", (-.8, -.7, .5)), ("fp", (-20, 60, 32), (2, -40, -8), 24)], 5000)

def wall_torch():  # shortcut: the plate is on the wrong side and the copy in the game was turned half round by hand; turn it here before importing it again
    """Stands on its bottom centre, leans out from the wall that is at +Y."""
    start(.35, 331, .1); k = 1 / CM
    c = lambda x, y, z: (x * k, y * k, z * k)
    a = R(18); f = lambda t, o=0: c(0, .16 - math.sin(a) * t + math.cos(a) * o, .1 + math.cos(a) * t)
    pts = [(*f(t), rr, rr) for t, rr in ((0, 1.5), (.5, 1.75), (1.0, 1.9), (1.25, 1.9))]; p = Path(pts)
    h = sweep(p, "branch", 18, 12, dome=(.4, 0), jitter=.05, bump=lambda d, b: .2 * noise.noise((math.cos(b), math.sin(b), d * .14)))
    q = Path([(*f(t), rr, rr) for t, rr in ((1.02, 2.4), (1.12, 3.7), (1.3, 4.5), (1.5, 4.4), (1.64, 3.0), (1.68, 1.6))])
    sweep(q, "rag_burnt", 14, 16, bump=lambda d, b: .5 * noise.noise((math.cos(b) * 1.5, math.sin(b) * 1.5, d * .3)), dome=(0, .5), jitter=.1, smooth=70); wrap(q, 1, 15, 3.4, .3, "rag_burnt", 16, lap=.4, wob=.5)
    box(c(0, .425, .62), (.36 * k, .07 * k, .86 * k), "steel_t", bev=.12)                                                                           # back plate
    for z in (.3, .94): lat(c(0, .4, z), [(1.0, -.6), (1.0, .4), (.6, .8), (0, .8)], "steel_t", "F", 8)
    for t in (.3, .72):
        e = f(t); lat(e, [(2.6, -1.1), (2.6, 1.1), (1.7, 1.1), (1.7, -1.1), (2.6, -1.1)], "steel_t", (18, 0, 0), 14)                                   # rings
        y1 = .4 * k; box((0, (e[1] + 2.1 + y1) / 2, e[2]), (1.1, max(1, y1 - e[1] - 2.1), 1.5), "steel_t", bev=.1)
    done("WallTorch", [("front", (-.4, -1, .3)), ("side", (-1, 0, .1)), ("three", (-.8, -.7, .4))], 2600, origin=c(0, 0, 0))

def run(name, fn, tris):
    """The big pieces are authored in studs with the base kit."""
    import base_kit as b
    g.start(sum(map(ord, name))); g._weapon_bevel = .03; U[0] = 1; fn(b, g)
    g.finish(name, views=[("front", (.7, -1, .45)), ("back", (-.8, 1, .55))], preview="--preview" in sys.argv, tris=tris, tex=1024, mud=0.0)

def plank_frame(b, g):
    """A 4-stud wall block with a 2.8 x 2.4 opening whose bottom is 0.9 up."""
    Rr = b.R; W = b.WOODS
    g.box((0, 0, .44), (3.7, 3.7, .8), "wood_dark", bevel=0); g.box((0, 0, 3.66), (3.7, 3.7, .58), "wood_dark", bevel=0)
    for s in (-1, 1): g.box((s * 1.7, 0, 2.1), (.46, 3.7, 2.6), "wood_dark", bevel=0)
    for sy in (-1, 1):                                                                                                                              # faces: courses round the opening
        for z, h in ((.23, .44), (.665, .41)): b.board((0, sy * 1.92, z), (3.98, .14, h - .02), Rr.choice(W), (0, Rr.uniform(-.3, .3), 0), warp=.01)
        for z, h in ((3.47, .32), (3.81, .34)): b.board((0, sy * 1.92, z), (3.98, .14, h - .02), Rr.choice(W), (0, Rr.uniform(-.3, .3), 0), warp=.01)
        for s in (-1, 1):
            b.board((s * 1.71, sy * 1.92, 2.09), (.56, .14, 2.42), Rr.choice(W), warp=.0)
            for z in (.23, .66, 3.47, 3.8): b.nail((s * 1.72, sy * 1.99, z), (0, sy, 0), seg=4, h=.012)
    for s in (-1, 1):                                                                                                                               # outer sides
        for i in range(5): b.board((s * 1.93, 0, .4 + i * .8), (.13, 3.9, .76), Rr.choice(W), (Rr.uniform(-.3, .3), 0, 0), warp=.01)
        for i in range(4): b.board((s * 1.44, -1.44 + i * .96, 2.1), (.08, .93, 2.4), Rr.choice(W), warp=0)                                       # lining
    for i in range(4):
        x = -1.455 + i * .97
        b.board((x, 0, 3.95), (.95, 3.96, .09), Rr.choice(W), warp=0); b.board((x, 0, .05), (.95, 3.96, .09), Rr.choice(W), warp=0)
        b.board((0, x, .86), (2.84, .95, .08), Rr.choice(W), warp=0); b.board((0, x, 3.34), (2.84, .95, .08), Rr.choice(W), warp=0)
    b.fit((4, 4, 4))

def concrete_frame(b, g):
    import base_blocks as bb
    blk = bb.lifts(2, 2, 4, 5); b.cut(blk, g.box((0, 0, 2.1), (2.8, 6, 2.4), "conc", bevel=0))
    for x, z in ((-1.7, .5), (1.7, .5), (-1.7, 3.6), (1.7, 3.6)): bb.tie(blk, (x, -2, z), 1); bb.tie(blk, (x, 2, z), 1)
    b.bite(blk, (1.95, -2.0, 3.72), .45, sub=1, rough=.5); b.bite(blk, (-2.05, -1.98, .4), .3, sub=1, rough=.6)
    b.fit((4, 4, 4))

def leaf(side):
    def make(b, g):
        """One leaf 2 x 4 x 0.3; the hinge edge is on `side` (the import turns +X into the game's left), the outside faces -Y."""
        for i in range(4): g.plank((-.745 + i * .497, 0, 2), (.485, .16, 3.96), b.R.choice(b.WOODS), (0, b.R.uniform(-.15, .15), 0), warp=.01, chip=.03, bevel=.02)
        for z in (.55, 3.45): g.plank((0, .11, z), (1.86, .1, .42), "plank_c", warp=.01, chip=.02, bevel=.02)
        g.plank((0, .105, 2), (3.0, .09, .36), "plank_b", (0, side * 58, 0), warp=.01, chip=.02, bevel=.02)
        for z in (.55, 3.45):
            g.box((side * .3, -.1, z), (1.3, .05, .2), "steel_t", bevel=.015)
            for x in (.85, .4, -.1): b.nail((side * x, -.124, z), (0, -1, 0), .045, .02, "steel_t")
        g.tube([(side * -.8, -.1, 1.8), (side * -.8, -.145, 1.85), (side * -.8, -.145, 2.15), (side * -.8, -.1, 2.2)], .03, "steel_t", 6)
        b.fit((1.98, .3, 4))
    return make

T = {"Shovel": shovel, "Pickaxe": pickaxe, "Auger": auger, "WallTorch": wall_torch, "WindowFrame": lambda: run("WindowFrame", plank_frame, 2500), "ConcreteWindowFrame": lambda: run("ConcreteWindowFrame", concrete_frame, 1500),
    "ShutterLeft": lambda: run("ShutterLeft", leaf(1), 1500), "ShutterRight": lambda: run("ShutterRight", leaf(-1), 1500)}
if __name__ == "__main__": main(T)
