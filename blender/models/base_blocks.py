import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base_kit import *
S = (4, 4, 4); SIDES = [(0, -1), (1, 0), (0, 1), (-1, 0)]      # outward normals of the four walls

def on(side, u, d, z):
    """Point on wall `side`: u along the wall (left to right seen from outside), d = distance from centre."""
    nx, ny = SIDES[side]; return (nx * d - ny * u, ny * d + nx * u, z)
def yaw(side): return side * 90

def frame():
    for sx in (-1, 1):
        for sy in (-1, 1): g.box((sx * 1.81, sy * 1.81, 2), (.38, .38, 4), R.choice(WOODS), bevel=.025)
    for s in range(4):
        for z in (.19, 3.8): g.box(on(s, 0, 1.8, z), (3.4, .3, .36), R.choice(WOODS), (0, R.uniform(-.4, .4), yaw(s)), bevel=.025)
        t = 45 if s % 2 else -45
        g.box(on(s, 0, 1.8 - .02 * s, 2), (4.72, .22, .36), R.choice(WOODS), (0, t + R.uniform(-1, 1), yaw(s)), bevel=.025)
        for u, z in ((-1.8, .2), (1.8, .2), (-1.8, 3.8), (1.8, 3.8)):
            nail(on(s, u + .07, 2.0, z + .07), on(s, 0, 1, 0)); nail(on(s, u - .07, 2.0, z - .08), on(s, 0, 1, 0))
    g.box((0, 0, 3.78), (.3, 3.4, .34), "plank_b", bevel=.025); g.box((0, 0, .2), (3.4, .3, .34), "plank_a", bevel=.025)
    fit(S)

def courses(total, n, spread=.3):
    w = [R.uniform(1 - spread, 1 + spread) for _ in range(n)]; k = total / sum(w); o = []; z = 0
    for x in w: o.append((z + x * k / 2, x * k)); z += x * k
    return o

def plank_wall(s, half, dist, broken=0, patch=True, z0=.1, z1=3.9, n=6):
    for i, (z, h) in enumerate(courses(z1 - z0, n)):
        z += z0; d = dist - .07 + R.uniform(-.025, .012); L = half * 2; m = R.choice(WOODS); th = .13; r = R.random()
        if r < broken:                                           # snapped: a stub on one or both sides
            for sg in (-1, 1):
                l = R.uniform(.5, 1.7)
                if R.random() < .8: jag(on(s, sg * (half - l / 2), d, z), l, h - .04, th, m, (0, R.uniform(-1, 1) + (0 if sg < 0 else 180), yaw(s)), right=min(.5, l * .6))
        elif i % 3 == 1:                                         # butt joint somewhere along the course
            c = R.uniform(-.8, .8); board(on(s, (-half + c) / 2, d, z), (half + c - .03, th, h - .04), m, (0, 0, yaw(s)), warp=.01)
            board(on(s, (half + c) / 2, d - .02, z), (half - c - .03, th, h - .05), R.choice(WOODS), (0, R.uniform(-.6, .6), yaw(s)), warp=.01)
        else: board(on(s, 0, d, z), (L, th, h - R.uniform(.03, .08)), m, (0, R.uniform(-.7, .7), yaw(s)), warp=.01)
        if broken < .3 or r > broken:
            for u in (-half + .2, half - .2): nail(on(s, u + R.uniform(-.04, .04), d + .075, z + R.uniform(-.1, .1)), on(s, 0, 1, 0), seg=4)
    if patch:                                                    # scrap nailed over the top
        u, z, L, t = R.uniform(-.5, .5), R.uniform(1.2, 2.8), R.uniform(1.8, 2.6), R.uniform(-28, 28)
        jag(on(s, u, dist - .015, z), L, R.uniform(.42, .6), .1, R.choice(WOODS), (0, t, yaw(s)), left=.12, right=.3)
        for k in (-1, 1): nail(on(s, u + k * L * .33 * math.cos(math.radians(t)), dist + .034, z - k * L * .33 * math.sin(math.radians(t))), on(s, 0, 1, 0), h=.012)

def lid(z, hx, hy, n=5, drop=()):
    for i, (x, w) in enumerate(courses(hx * 2, n)):
        if i not in drop: board((x - hx, 0, z + R.uniform(-.012, .012)), (w - .04, hy * 2, .13), None, (0, R.uniform(-.5, .5), 0), warp=.01)

def plank():
    core = g.box((0, 0, 2), (3.62, 3.62, 3.7), "wood_dark", bevel=0)
    for x in (-1.93, 1.93):                                       # corner posts reach the bounds and close the seam to the next block
        for y in (-1.93, 1.93): g.box((x, y, 2), (.14, .14, 3.9), "plank_b", bevel=0)
    for s in range(4): plank_wall(s, 1.9, 1.955, patch=s == 1)
    lid(3.93, 1.99, 1.99); lid(.07, 1.99, 1.99); cull((-1.8, -1.8, .16), (1.8, 1.8, 3.84), (core,)); fit(S)

def plank_dmg():
    for sx in (-1, 1):
        for sy in (-1, 1): g.box((sx * 1.7, sy * 1.7, 2), (.3, .3, 3.86), "plank_b", (R.uniform(-1, 1), 0, 0), bevel=0)
    for s in range(4):
        for z in (.25, 3.75): g.box(on(s, 0, 1.7, z), (3.3, .22, .3), "wood_dark", (0, 0, yaw(s)), bevel=0)
    jag((-.35, .1, 1.5), 3.2, .34, .24, "plank_c", (0, -52, 20), 0, .7); g.box((.5, 1.5, 2), (.3, .22, 3.6), "wood_dark", (0, 4, 0), bevel=0)
    for s in range(4): plank_wall(s, 1.98 if s % 2 == 0 else 1.84, 1.955, broken=.62, patch=False)
    lid(3.93, 1.99, 1.99, drop=(1, 3)); lid(.07, 1.99, 1.99, drop=(2,))
    for k in range(3): jag((R.uniform(-.9, .9), R.uniform(-.9, .9), .2 + k * .1), R.uniform(1.4, 2.2), .45, .1, None, (90, 0, R.uniform(0, 180)), .2, .5)
    fit(S)

def cell_stones(half, z1, nx, ny, nz, gap=.05, bev=.15, drop=lambda c: False, zsq=1.25):
    """Rubble masonry: a jittered 3D Voronoi split of the block, so stones wrap round corners and pack tightly."""
    hx, hy = half; seeds = []
    for k in range(nz):
        for i in range(nx):
            for j in range(ny):
                f = lambda a, n, h: (-h + (a + .5) * 2 * h / n) + R.uniform(-.2, .2) * 2 * h / n
                sx = (.17 if k % 2 else -.17) * 2 * hx / nx
                seeds.append(((i, j, k), Vector((f(i, nx, hx) + sx, f(j, ny, hy) - sx * hy / hx, (k + .5 + R.uniform(-.18, .18)) * z1 / nz))))
    for (i, j, k), c in seeds:
        if 0 < i < nx - 1 and 0 < j < ny - 1 and 0 < k < nz - 1 or drop(c): continue
        e = [R.uniform(0, .025) for _ in range(6)]; bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            v.co = Vector((hx - e[0] if v.co.x > 0 else -hx + e[1], hy - e[2] if v.co.y > 0 else -hy + e[3], z1 - e[4] if v.co.z > 0 else e[5]))
        for _, q in seeds:
            if q is c or (q - c).length > 3.2: continue
            n = q - c; n = Vector((n.x, n.y, n.z * zsq * zsq)); m = (q + c) / 2; n.normalize()
            r = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=m - n * gap, plane_no=n, clear_outer=True)
            es = [x for x in r["geom_cut"] if isinstance(x, bmesh.types.BMEdge)]
            if len(es) > 2: bmesh.ops.edgeloop_fill(bm, edges=es)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.12)
        bmesh.ops.dissolve_limit(bm, angle_limit=.09, verts=bm.verts, edges=bm.edges)
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bev, segments=1, affect="EDGES", clamp_overlap=True)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.085); ctr = sum((v.co for v in bm.verts), Vector()) / len(bm.verts)
        sd = Vector((R.random() * 90, 3, 5))
        for v in bm.verts: v.co += noise.noise_vector(v.co * 1.7 + sd) * .035 - ctr
        if R.random() < .7:                                      # most stones sit exactly on the bounds, so seams between blocks are shut
            for v in bm.verts:
                for i, (lo, hi) in enumerate(((-hx, hx), (-hy, hy), (0, z1))):
                    for b in (lo, hi):
                        if abs(v.co[i] + ctr[i] - b) < .07: v.co[i] = b - ctr[i]
        pts = [v.co.copy() for v in bm.verts]; bm.free(); bm = bmesh.new()      # hull: always closed, no folded faces
        for q in pts: bm.verts.new(q)
        bmesh.ops.convex_hull(bm, input=bm.verts); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        bmesh.ops.dissolve_limit(bm, angle_limit=.03, verts=bm.verts, edges=bm.edges)
        g._add(bm, R.choice(("cobble_a", "cobble_a", "cobble_b", "cobble_c")), ctr, (0, 0, 0), R.choice("XYZ"), 0, 85)

def cobble():
    core = g.box((0, 0, 2), (3.84, 3.84, 3.84), "mortar", bevel=0)
    cell_stones((2, 2), 4, 3, 3, 4); cull((-1.91, -1.91, .09), (1.91, 1.91, 3.91), (core,)); fit(S)

def cobble_dmg():
    """Joints washed out, a ragged hole knocked in the front, stones missing round the corners; the rubble core shows."""
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=3.24); bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=3, use_grid_fill=True)
    core = g._add(bm, "mortar", (0, 0, 2), (0, 0, 0), "X", 0, 40, jitter=.3)
    B = [((.55, -1.75, 2.5), 1.05), ((-1.9, 1.7, 3.3), .8), ((1.9, 1.7, 1.7), .75)]
    for p, r in B: bite(core, p, r * 1.15, "break", rough=.3, sub=2 if r > 1 else 1)
    cell_stones((2, 2), 4, 3, 3, 4, gap=.04, drop=lambda c: any((c - Vector(p)).length < r for p, r in B))
    cull((-1.45, -1.45, .55), (1.45, 1.45, 3.45), (core,), [(p, r * 1.4) for p, r in B])
    for p, r in (((.35, -1.35, 1.62), .36), ((1.05, -1.2, 1.6), .28), ((1.45, 1.3, 1.1), .3)): lump(p, r, "cobble_b", sub=1, rough=.25, smooth=80)
    fit(S)

def lifts(hx, hy, z1, n, mat="conc"):
    """Board-formed concrete: stacked pours with slightly stepped boards and V joints."""
    L = []; z = 0
    def ring(ix, iy, z): L.append([(hx - ix, hy - iy, z), (-hx + ix, hy - iy, z), (-hx + ix, -hy + iy, z), (hx - ix, -hy + iy, z)])
    ring(.05, .05, 0)
    for i, (c, h) in enumerate(courses(z1, n, .22)):
        a, b = R.uniform(0, .022), R.uniform(0, .022); lo, hi = c - h / 2 + .025, c + h / 2 - .025
        ring(a, b, lo + (.015 if i == 0 else 0)); ring(a, b, hi - (.015 if i == n - 1 else 0))
        ring(.05 if i == n - 1 else .05, .05 if i == n - 1 else .05, z1 if i == n - 1 else c + h / 2)
    return g.loft(L, mat, grain="X", smooth=25)

def tie(ob, p, ax):                                             # form-tie holes
    return cut(ob, g.cyl(p, .1, .26, "soot", 7, (90, 0, 0) if ax == 1 else (0, 90, 0), r2=.1, bevel=0))

def rebar(pts, r=.058): return g.tube(pts, r, "rust", 5)

def concrete():
    b = lifts(2, 2, 4, 5)
    for x, z in ((-1.05, 1.15), (1.1, 1.2), (-1.0, 2.95), (1.05, 2.9)): tie(b, (x, -2, z), 1); tie(b, (x, 2, z), 1)
    for y, z in ((-1.0, 1.15), (1.05, 2.9)): tie(b, (2, y, z), 0); tie(b, (-2, y, z), 0)
    bite(b, (1.95, -2.0, 3.72), .62, sub=2, rough=.5); bite(b, (-2.05, -1.98, .5), .34, sub=1, rough=.6); bite(b, (-2.0, 2.05, 2.6), .4, sub=1, rough=.6); bite(b, (.3, 2.1, 3.95), .36, sub=1)
    rebar([(1.62, -1.72, 3.05), (1.63, -1.74, 3.6), (1.68, -1.8, 3.85), (1.78, -1.84, 3.96)]); rebar([(1.0, -1.76, 3.52), (1.6, -1.72, 3.5), (1.96, -1.6, 3.46)])
    fit(S)

def concrete_dmg():
    b = lifts(2, 2, 4, 5, "conc_bad")
    for p, r in (((.7, -1.9, 2.9), 1.25), ((.5, -.5, 2.5), 1.1), ((.2, 1.2, 2.2), .95), ((.1, 2.2, 2.0), .85), ((-2.1, -1.9, 3.7), .95), ((2.0, 1.9, 3.6), .85), ((-1.9, -2.0, .3), .55), ((2.1, -.6, .5), .5)):
        bite(b, p, r, rough=.5)
    for x, w in ((-.35, .1), (.5, -.3), (1.3, .2)):
        rebar([(x, -1.6, .9), (x + .02, -1.62, 2.0), (x + w * .5, -1.66 - abs(w) * .3, 2.8), (x + w * .2, -1.62, 3.4), (x, -1.6, 3.95)] if x != .5 else [(x, -1.6, .9), (x, -1.62, 1.9), (x + .1, -1.75, 2.35), (x + .35, -1.95, 2.62)])
    for z, k in ((1.95, .05), (2.95, -.12)): rebar([(-.9, -1.52, z), (0, -1.54, z + k), (.9, -1.58, z + k * .6), (1.9, -1.5, z)])
    rebar([(.1, 1.62, .9), (.12, 1.64, 1.7), (.3, 1.8, 2.2), (.2, 1.62, 3.4)]); rebar([(-1.0, 1.6, 2.1), (.1, 1.68, 2.0), (1.3, 1.6, 2.1)])
    rebar([(-1.62, -1.62, 2.4), (-1.64, -1.64, 3.3), (-1.8, -1.72, 3.7), (-1.95, -1.6, 3.92)]); rebar([(1.62, 1.62, 2.4), (1.6, 1.62, 3.4), (1.5, 1.8, 3.9)])
    for p, r in (((.45, -1.3, 1.62), .3), ((1.05, -1.0, 1.5), .22), ((.1, .9, 1.35), .26)): lump(p, r, "break", sub=1, rough=.4)
    fit(S)

def angle_iron(sx, sy, w=.42, t=.09, z0=0, z1=4, o=2.0):
    p = [(o, o), (o - w, o), (o - w, o - t), (o - t, o - t), (o - t, o - w), (o, o - w)]
    return g.loft([[(sx * x, sy * y, z) for x, y in p] for z in (z0, z1)], "plate", grain="Z")

def bead(pts, r=.045):
    q = []
    for a, b in zip(pts, pts[1:]):
        a, b = Vector(a), Vector(b); n = max(2, int((b - a).length / .55))
        q += [a.lerp(b, i / n) + Vector([R.uniform(-.018, .018) for _ in range(3)]) for i in range(n)]
    g.tube(q + [Vector(pts[-1])], r, "steel_dark", 4)

def steel_shell(popped=0.0):
    for sx in (-1, 1):
        for sy in (-1, 1): angle_iron(sx, sy)
    for s in range(4):
        for z in (.21, 3.79): g.box(on(s, 0, 1.93, z), (3.3, .1, .4), "plate", (0, 0, yaw(s)), bevel=0)
        n = on(s, 0, 1, 0)
        for u in (-1.79, 1.79):
            for z in (.45, 1.5, 2.5, 3.55):
                if R.random() >= popped: nail(on(s, u, 2 - .012, z), n, .075, .012, "plate", 5)
        for u in (-1, 0, 1):
            for z in (.2, 3.8):
                if R.random() >= popped: nail(on(s, u, 1.98, z), n, .075, .02, "plate", 5)
    for z, k in ((3.955, 1), (.045, -1)):
        for y in (-1, 1): g.box((0, y * 1.74, z), (3.8, .4, .08), "plate", bevel=0)
        for x in (-1, 1): g.box((x * 1.74, 0, z - k * .01), (.4, 3.3, .08), "plate", bevel=0)

def steel():
    core = g.box((0, 0, 2), (3.72, 3.72, 3.86), "steel_dark", bevel=0); steel_shell()
    for s in range(4):
        c = (-.35, .5, 0, -.7)[s]
        g.box(on(s, (-1.7 + c) / 2, 1.87, 2), (1.7 + c - .02, .06, 3.3), "steel", (0, 0, yaw(s)), "Z", 0); g.box(on(s, (1.7 + c) / 2, 1.885, 2), (1.7 - c, .06, 3.3), "plate", (0, 0, yaw(s)), "X", 0)
        bead([on(s, c, 1.905, .4), on(s, c, 1.905, 3.6)])
    cull((-1.855, -1.855, .08), (1.855, 1.855, 3.92), (core,))
    g.box(on(0, .75, 1.93, 1.35), (1.15, .07, .95), "rust", (0, 5, 0), bevel=.03)       # welded patch
    c, q = math.cos(math.radians(5)), math.sin(math.radians(5)); P = [(.75 + x * c + z * q, 1.35 - x * q + z * c) for x, z in ((-.58, -.48), (.58, -.48), (.58, .48), (-.58, .48), (-.58, -.48))]
    bead([on(0, u, 1.945, z) for u, z in P], .04); g.box((.2, .1, 3.94), (1.6, 1.3, .06), "rust", (0, 0, 8), bevel=.02)
    fit(S)

def dent_plate(s, c, w, z, h, mat, amp, d=1.88, holes=()):
    bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=4, y_segments=5, size=.5); sd = Vector((R.random() * 90, 0, 0))
    r = bmesh.ops.extrude_face_region(bm, geom=bm.faces[:]); up = [v for v in r["geom"] if isinstance(v, bmesh.types.BMVert)]
    for v in up: v.co.z += .06
    for v in bm.verts:
        x, y, t = v.co; edge = min(1, 5 * min(.5 - abs(x), .5 - abs(y)) + .1); k = noise.noise(Vector((x * 2.2, y * 3, 0)) + sd) - .55
        for (hu, hz, hr) in holes: k -= 1.6 * max(0, 1 - math.hypot(c + x * w - hu, z + y * h - hz) / (hr * 1.9))
        v.co = Vector((x * w, -t - k * amp * edge, y * h))
    ob = g._add(bm, mat, on(s, c, d - .06, z), (0, 0, yaw(s)), "Z", 0, 30)
    for hu, hz, hr in holes:
        n = 9; t = R.uniform(0, 3); pts = []                       # long ragged tear, not a star
        for i in range(n):
            a = 2 * math.pi * (i + R.uniform(-.3, .3)) / n; q = hr * R.uniform(.62, 1.12); x, y = q * math.cos(a) * 1.25, q * math.sin(a) * .62
            pts.append((x * math.cos(t) - y * math.sin(t), x * math.sin(t) + y * math.cos(t)))
        cut(ob, g.prism(on(s, hu, 1.6, hz), pts, 2, "steel", (0, 0, yaw(s)), 0))
    return ob

def steel_dmg():
    steel_shell(.45)
    H = [[(-.5, 2.5, .85), (.75, 1.1, .5)], [(.3, 1.8, .7)], [(.5, 2.7, .75)], [(-.2, 2.2, .5)]]
    for s in range(4): dent_plate(s, 0, 3.7, 2, 3.7, "rust" if s % 2 else "plate", .22, holes=H[s])
    for x in (-.65, .75): g.box((x, 0, 2), (.24, 2.6, 3.8), "rust", (0, R.uniform(-2, 2), 0), bevel=0)
    g.box((0, 0, 2.05), (3.5, .3, .24), "rust", (0, 6, 0), bevel=0)
    for z in (3.86, .1): g.box((0, 0, z), (3.6, 3.6, .07), "steel_dark", bevel=0)
    for s, u, z, a in ((0, -1.05, 2.2, 200), (0, -.4, 3.15, 80), (0, .05, 2.2, -30), (1, .75, 2.1, 30), (1, -.1, 1.5, 230), (2, .1, 3.0, 140), (2, 1.0, 2.6, -20)):    # peeled petals
        ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a)); g.prism(on(s, u, 1.8, z), [(-.26, .05), (.22, -.08), (.12, .34), (-.02, .55)], .05, "steel", (-38, 90 - a, yaw(s)), 0)
    fit(S)

def plank_panel():
    core = g.box((0, 0, 2), (3.7, .56, 3.8), "wood_dark", bevel=0)
    for x in (-1.91, 1.91): g.box((x, 0, 2), (.18, .7, 3.94), "plank_b", bevel=0)
    for z in (.08, 3.92): g.box((0, 0, z), (3.96, .72, .14), "plank_c", bevel=0)
    for s in (0, 2): plank_wall(s, 1.985, .455, patch=s == 2, z0=.03, z1=3.97)
    fit((4, 1, 4))

def concrete_panel():
    b = lifts(2, .5, 4, 5)
    for x, z in ((-1.05, 1.15), (1.1, 1.2), (-1.0, 2.95), (1.05, 2.9)): tie(b, (x, -.5, z), 1); tie(b, (x, .5, z), 1)
    bite(b, (-1.95, -.5, 3.8), .6, rough=.5); bite(b, (.9, -.72, .1), .42, sub=1, rough=.6); bite(b, (2.05, .6, 2.2), .45, sub=1, rough=.6)
    rebar([(-1.72, -.2, 3.0), (-1.72, -.22, 3.7), (-1.8, -.3, 3.95)]); fit((4, 1, 4))

def plank_stairs(n=6):
    r = 4 / n
    for x in (-1.8, 0, 1.8):                                      # cut stringers
        o = [(-2, 0)]
        for i in range(n): o += [(-2 + i * r + .04, (i + 1) * r - .12), (-2 + (i + 1) * r + .04 if i < n - 1 else 1.98, (i + 1) * r - .12)]
        o += [(1.98, 2.6), (-1.2, 0)] if x == 0 else [(1.98, 0)]
        g.prism((x, 0, 0), o, .2, R.choice(WOODS), (0, 0, 90), 0)
    for i in range(n):
        z = (i + 1) * r; y = -2 + i * r; w = r + .1 if i < n - 1 else r
        if i == 2: jag((.35, y + w / 2 - .06, z - .06), 3.3, w - .03, .12, "plank_a", (90, 0, 180), 0, .35); jag((-1.7, y + w / 2 - .08, z - .065), .6, w - .03, .12, "plank_a", (90, 0, 0), 0, .3)
        else: board((0, y + w / 2 - .06, z - .06), (4 if i in (0, 3) else 3.94, w - .02, .12), None, (0, R.uniform(-.3, .3), 0), warp=.012)
        if i != 4: board((0, y + .06, z - r / 2 - .06), (3.88, .07, r - .14), None, warp=.01)
        for x in (-1.8, 0, 1.8): nail((x + R.uniform(-.05, .05), y + r * .5, z), (0, 0, 1), .045, .012)
    for i, (z, h) in enumerate(courses(3.7, 5)): board((0, 1.93, z), (3.9, .1, h - .04), None, (0, R.uniform(-.4, .4), 0))
    for sx in (-1, 1): board((sx * 1.94, .5, 1.3), (.1, 3.3, .34), None, (38 if sx < 0 else 41, 0, 0)); 
    fit(S)

def concrete_stairs(n=5):
    r = 4 / n; o = [(-2, 0)]
    for i in range(n): o += [(-2 + i * r, (i + 1) * r - .05), (-2 + i * r + .05, (i + 1) * r), (-2 + (i + 1) * r, (i + 1) * r + (0 if i == n - 1 else .012))]
    o += [(2, 0)]; b = g.prism((0, 0, 0), o, 4, "conc", (0, 0, 90), 0)
    for p, q in (((-1.2, -1.95, .82), .36), ((1.95, -.45, 2.4), .5), ((.5, .4, 3.2), .3), ((-2.0, 1.3, 3.9), .55), ((-.4, -1.15, 1.6), .26)): bite(b, p, q, sub=1 if q < .4 else 2, rough=.5)
    rebar([(1.78, -.75, 2.0), (1.8, -.45, 2.12), (1.84, -.1, 2.1)]); rebar([(-1.75, .9, 3.6), (-1.75, 1.4, 3.62), (-1.7, 2, 3.6)]); fit(S)

K = dict(tris=1500, tex=1024, mud=0.0)
MODELS = {"WoodFrame": (frame, K), "PlankBlock": (plank, K), "PlankBlockDamaged": (plank_dmg, K), "CobbleBlock": (cobble, K), "CobbleBlockDamaged": (cobble_dmg, K),
          "ConcreteBlock": (concrete, K), "ConcreteBlockDamaged": (concrete_dmg, K), "SteelBlock": (steel, K), "SteelBlockDamaged": (steel_dmg, K),
          "PlankPanel": (plank_panel, K), "ConcretePanel": (concrete_panel, K), "PlankStairs": (plank_stairs, K), "ConcreteStairs": (concrete_stairs, K)}
if __name__ == "__main__": main(MODELS)
