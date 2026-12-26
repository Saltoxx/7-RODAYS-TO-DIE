"""Paints the world map from the same numbers the ground was built with (a port of TerrainGen.luau) plus what really stands there.
usage: python tools/bake_map.py check | bake <out folder>   (WorldMap.glb goes there, the pictures to map_pictures beside it, the stand-in to UI/MapData.luau)
map_data/plants.txt and towns.txt were read out of the place in Studio: every plant, and heights of the towns seen from above."""
import re, sys, os, math
import numpy as np
from multiprocessing import Pool
F = np.float32
HERE = os.path.dirname(os.path.abspath(__file__))
SRC = open(os.path.join(HERE, "../src/ReplicatedStorage/World/TerrainGen.luau"), encoding="utf8").read()
HALF, SEED, WATER = 5120, 41.7, 0
PERM = np.array([151,160,137,91,90,15,131,13,201,95,96,53,194,233,7,225,140,36,103,30,69,142,8,99,37,240,21,10,23,190,6,148,247,120,234,75,0,26,197,62,94,252,219,203,117,35,11,32,57,177,33,88,237,149,56,87,174,20,125,136,171,168,68,175,74,165,71,134,139,48,27,166,77,146,158,231,83,111,229,122,60,211,133,230,220,105,92,41,55,46,245,40,244,102,143,54,65,25,63,161,1,216,80,73,209,76,132,187,208,89,18,169,200,196,135,130,116,188,159,86,164,100,109,198,173,186,3,64,52,217,226,250,124,123,5,202,38,147,118,126,255,82,85,212,207,206,59,227,47,16,58,17,182,189,28,42,223,183,170,213,119,248,152,2,44,154,163,70,221,153,101,155,167,43,172,9,129,22,39,253,19,98,108,110,79,113,224,232,178,185,112,104,218,246,97,228,251,34,242,193,238,210,144,12,191,179,162,241,81,51,145,235,249,14,239,107,49,192,214,31,181,199,106,157,184,84,204,176,115,121,50,45,127,4,150,254,138,236,205,93,222,114,67,29,24,72,243,141,128,195,78,66,215,61,156,180])
PERM = np.concatenate([PERM, PERM])
GRAD = np.array([[1,1,0],[-1,1,0],[1,-1,0],[-1,-1,0],[1,0,1],[-1,0,1],[1,0,-1],[-1,0,-1],[0,1,1],[0,-1,1],[0,1,-1],[0,-1,-1],[1,1,0],[0,-1,1],[-1,1,0],[0,-1,-1]], F)

def perlin(x, y, z):  # Luau's math.noise
    x, y, z = np.broadcast_arrays(np.asarray(x, F), np.asarray(y, F), np.asarray(z, F))
    fx, fy, fz = np.floor(x), np.floor(y), np.floor(z)
    xi, yi, zi = fx.astype(int) & 255, fy.astype(int) & 255, fz.astype(int) & 255
    x, y, z = x - fx, y - fy, z - fz
    fade = lambda t: t * t * t * (t * (t * 6 - 15) + 10)
    u, v, w = fade(x), fade(y), fade(z)
    def g(h, x, y, z):
        k = GRAD[h & 15]
        return k[..., 0] * x + k[..., 1] * y + k[..., 2] * z
    lerp = lambda t, a, b: a + t * (b - a)
    a = PERM[xi] + yi; b = PERM[xi + 1] + yi
    aa, ab, ba, bb = PERM[a & 255] + zi, PERM[(a + 1) & 255] + zi, PERM[b & 255] + zi, PERM[(b + 1) & 255] + zi
    p = lambda i: PERM[i & 255]
    la = lerp(v, lerp(u, g(p(aa), x, y, z), g(p(ba), x - 1, y, z)), lerp(u, g(p(ab), x, y - 1, z), g(p(bb), x - 1, y - 1, z)))
    lb = lerp(v, lerp(u, g(p(aa + 1), x, y, z - 1), g(p(ba + 1), x - 1, y, z - 1)), lerp(u, g(p(ab + 1), x, y - 1, z - 1), g(p(bb + 1), x - 1, y - 1, z - 1)))
    return lerp(w, la, lb)
def noise(x, z, size, layer): return perlin(x / size + SEED, z / size - SEED, layer * 7.3)
def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)
def mix(a, b, t): return a + (b - a) * t

def block(name): return re.search(r"local %s = \{(.*?)\n\}" % name, SRC, re.S).group(1)
TOWNS = [(n, float(x), float(z), float(h), int(b)) for n, x, z, h, b in re.findall(r'name = "(\w+)", x = (-?\d+), z = (-?\d+), half = (\d+), blocks = (\d)', block("TOWNS"))]
HIGHWAYS = [(int(a), int(b)) for a, b in re.findall(r"\{ (\d+), (\d+) \}", block("HIGHWAYS"))]
SITES = [(float(x), float(z), int(t), float(y) if y else None) for x, z, t, y in re.findall(r"x = (-?\d+), z = (-?\d+), town = (\d+)(?:, yard = (\d+))?", block("SITES"))]
REGIONS = [(n, float(x), float(z)) for n, x, z in re.findall(r'"(\w+)", (-?\d+), (-?\d+)', block("REGIONS"))]
assert len(TOWNS) == 10 and len(SITES) == 20 and len(HIGHWAYS) == 14 and len(REGIONS) == 15

def wild(x, z):
    x, z = np.asarray(x, float), np.asarray(z, float)
    h = 34 + 78 * noise(x, z, 1500, 1) + 46 * noise(x, z, 520, 2) + 24 * noise(x, z, 170, 3) + 9 * noise(x, z, 62, 4) + 2.5 * noise(x, z, 21, 5)
    rng = smooth(0.02, 0.42, noise(x, z, 1700, 6))
    ridge = 1 - np.sqrt((2 * noise(x, z, 620, 7)) ** 2 + 0.03)
    h = h + rng * (230 * ridge * ridge + 85 * noise(x, z, 210, 8) + 26 * noise(x, z, 75, 18))
    edge = np.maximum(np.abs(x), np.abs(z))
    e2 = edge + 120 * noise(x, z, 420, 9)
    return h + np.where(edge > 4300, smooth(4560, 5080, e2) * (210 + 110 * noise(x, z, 260, 10) + 30 * noise(x, z, 60, 11)), 0)

flats, segs, roads = [], [], []
def flatten(h, x, z, only=None):
    for f in flats if only is None else only:
        fx, fz, half, fade, y, rnd, _ = f
        dx, dz = np.abs(x - fx), np.abs(z - fz)
        d = np.sqrt(dx * dx + dz * dz) - half if rnd else np.sqrt(np.maximum(dx - half, 0) ** 2 + np.maximum(dz - half, 0) ** 2)
        near = d < fade
        if np.any(near): h = np.where(near, mix(h, y + 0.3 * noise(x, z, 26, 12), 1 - smooth(0, fade, d)), h)
    return h
def add_road(ax, az, ad, bx, bz, bd, wide, i):
    gap = math.hypot(bx - ax, bz - az); steps = max(4, math.ceil(gap / 24)); pull = gap * .36
    t = np.arange(steps + 1) / steps; u = 1 - t
    c0, c1, c2, c3 = u ** 3, 3 * u * u * t, 3 * u * t * t, t ** 3
    sway = np.sin(np.pi * t) ** 2 * min(gap * .16, 170) * 2 * perlin(t * gap / 520, i * 3.7, SEED)
    xs = c0 * ax + c1 * (ax + ad[0] * pull) + c2 * (bx + bd[0] * pull) + c3 * bx - (bz - az) / gap * sway
    zs = c0 * az + c1 * (az + ad[1] * pull) + c2 * (bz + bd[1] * pull) + c3 * bz + (bx - ax) / gap * sway
    ys = np.maximum(flatten(wild(xs, zs), xs, zs), WATER + 5).astype(float)
    for _ in range(60):
        for k in range(1, steps): ys[k] = (ys[k - 1] + 2 * ys[k] + ys[k + 1]) / 4
    for k in range(1, steps + 1): segs.append((xs[k - 1], zs[k - 1], ys[k - 1], xs[k], zs[k], ys[k], wide))
    roads.append((wide, [(float(a), float(b)) for a, b in zip(xs, zs)]))
def gate(t, x, z):
    d = max([(1, 0), (-1, 0), (0, 1), (0, -1)], key=lambda d: d[0] * (x - t[1]) + d[1] * (z - t[2]))
    return t[1] + d[0] * t[3], t[2] + d[1] * t[3], d
def plan():
    rnd = lambda v: math.floor(v + .5)
    for n, x, z, half, b in TOWNS: flats.append((x, z, half, 300, max(rnd(float(wild(x, z))), WATER + 10), False, None))
    for x, z, t, yard in SITES: flats.append((x, z, 62, 110, max(float(wild(x, z)), WATER + 8), True, yard))
    for i, (n, x, z, half, blocks) in enumerate(TOWNS):
        y = flats[i][4]
        for b in range(-blocks, blocks + 1):
            r = half if b == 0 else 200
            for s in ((x + b * 160, z - r, y, x + b * 160, z + r, y, 12), (x - r, z + b * 160, y, x + r, z + b * 160, y, 12)):
                segs.append(s); roads.append((12, [(s[0], s[1]), (s[3], s[4])]))
    for i, (a, b) in enumerate(HIGHWAYS):
        a, b = TOWNS[a - 1], TOWNS[b - 1]
        add_road(*gate(a, b[1], b[2]), *gate(b, a[1], a[2]), 12, i + 1)
    for i, (x, z, t, _) in enumerate(SITES):
        ax, az, ad = gate(TOWNS[t - 1], x, z)
        g = math.hypot(ax - x, az - z)
        add_road(ax, az, ad, x, z, ((ax - x) / g * .5, (az - z) / g * .5), 6, 101 + i)
plan()

def survey(x, z):  # arrays inside one 256-stud bucket
    x, z = np.asarray(x, float), np.asarray(z, float)
    bx, bz = math.floor(x.flat[0] / 256), math.floor(z.flat[0] / 256)
    near_b = lambda x0, z0, x1, z1, r: (math.floor((min(x0, x1) - r) / 256) <= bx <= math.floor((max(x0, x1) + r) / 256)) and (math.floor((min(z0, z1) - r) / 256) <= bz <= math.floor((max(z0, z1) + r) / 256))
    fl = [f for f in flats if near_b(f[0] - f[2], f[1] - f[2], f[0] + f[2], f[1] + f[2], f[3])]
    h = flatten(wild(x, z), x, z, fl)
    near, wide = np.full(x.shape, 1e9), np.zeros(x.shape); weight = np.zeros(x.shape); bed = np.zeros(x.shape); high = np.full(x.shape, 1e9)
    for ax, az, ay, cx, cz, cy, w in segs:
        if not near_b(ax, az, cx, cz, 230): continue
        dx, dz = cx - ax, cz - az
        px, pz = x - ax, z - az
        t = np.clip((px * dx + pz * dz) / (dx * dx + dz * dz), 0, 1)
        d = np.sqrt((px - t * dx) ** 2 + (pz - t * dz) ** 2) - w
        k = 1 / (np.maximum(d, 0) + 1) ** 4
        weight += k; bed += k * (ay + t * (cy - ay))
        wide = np.where(d < near, w, wide); near = np.minimum(near, d)
        if w > 6: high = np.minimum(high, d)
    pave = np.zeros(x.shape, bool); on = near < 225
    if on.any():
        b = np.where(on, bed / np.where(weight > 0, weight, 1), 0)
        h = np.where(on, mix(h, b, 1 - smooth(4, 4 + np.clip(np.abs(h - b) * 1.8, 26, 215), near)), h)
        h = h - np.where((near < -1) & (wide > 6), .7 * smooth(.36, .55, noise(x, z, 9, 13)), 0)
        for i, t in enumerate(TOWNS):
            m = on & (near > 0) & (near < 8) & ~((near < -1) & (wide > 6)) & (np.maximum(np.abs(x - t[1]), np.abs(z - t[2])) < t[3] - 20)
            h = np.where(m, flats[i][4] + .5, h); pave |= m
    for f in fl:
        if f[6]:
            d = np.sqrt((x - f[0]) ** 2 + (z - f[1]) ** 2) - f[6]
            h = np.where(d < 30, mix(h, f[4], (1 - smooth(0, 30, d)) * smooth(0, 12, high)), h)
    return h, near, wide, pave
KINDS = ["forest", "snow", "burnt", "desert", "waste"]
def region(x, z, soft=70):  # how much of each region is here; the ground itself has hard edges, the map fades them
    wx = x + 420 * noise(x, z, 700, 14) + 60 * noise(x, z, 70, 15); wz = z + 420 * noise(x, z, 700, 16) + 60 * noise(x, z, 70, 17)
    d = {k: np.full(np.shape(x), 1e9) for k in KINDS}
    for n, rx, rz in REGIONS: d[n] = np.minimum(d[n], np.sqrt((wx - rx) ** 2 + (wz - rz) ** 2))
    d = np.stack([d[k] for k in KINDS]); w = np.exp(-(d - d.min(0)) / soft)
    return w / w.sum(0)

def check():
    bad = 0
    for l in open(os.path.join(HERE, "map_data/samples.txt")):
        x, z, h, near, wide, pave, reg = l.strip().split(",")
        H, N, W, P = survey([float(x)], [float(z)]); r = KINDS[int(region(np.array([float(x)]), np.array([float(z)]))[:, 0].argmax())]
        if abs(H[0] - float(h)) > .05 or abs(min(N[0], 999) - float(near)) > .05 or r != reg: bad += 1; print("differs", l.strip(), H[0], N[0], r)
    print("samples that differ from Studio:", bad); assert bad == 0

SLOT = {n: np.array([int(a), int(b), int(c)], F) for n, a, b, c in re.findall(r"(\w+) = \{ \d+, M\.\w+, Color3\.fromRGB\((\d+), (\d+), (\d+)\)", SRC)}
LOOK = {"forest": ("grass", "dry", "leaves", "dirt", "rock"), "snow": ("snow", "slush", "snow", "frost", "coldrock"), "burnt": ("ash", "singed", "char", "char", "rock"), "desert": ("sand", "scrub", "redsoil", "redsoil", "redrock"), "waste": ("rubble", "sick", "mud", "dirt", "rock")}
def tile(a):  # colour and height of one 256-stud bucket
    bx, bz, n = a
    s = (np.arange(n) + .5) * 256 / n
    x, z = np.meshgrid(bx * 256 + s, bz * 256 + s)
    h, near, wide, pave = survey(x, z); reg = region(x, z)
    fine, n38, n60 = noise(x, z, 14, 21), noise(x, z, 38, 20), noise(x, z, 60, 22)
    patch = smooth(.02, .34, .6 * n38 + .8 * fine)[..., None]; third = smooth(-.12, .2, n60 + .5 * fine)[..., None]; dirt = smooth(.3, .5, fine + .5 * n38)[..., None]
    col = 0
    for i, k in enumerate(KINDS):
        m, p, t, d, r = (SLOT[c] for c in LOOK[k])
        c = mix(mix(mix(m, t, third * .75), p, patch * .6), d, dirt * .55)
        col = col + reg[i][..., None] * c
    return bx, bz, h.astype(F), near.astype(F), wide.astype(F), pave, col.astype(F), reg.astype(F)

def blur(a, r):  # box blur, twice
    r = int(r)
    if r < 1: return a
    for _ in range(2):
        for ax in (0, 1):
            p = np.pad(a, [(r + 1, r) if i == ax else (0, 0) for i in range(a.ndim)], mode="edge").cumsum(ax, dtype=np.float64)
            hi, lo = [slice(None)] * a.ndim, [slice(None)] * a.ndim
            hi[ax], lo[ax] = slice(2 * r + 1, None), slice(None, -2 * r - 1)
            a = ((p[tuple(hi)] - p[tuple(lo)]) / (2 * r + 1)).astype(F)
    return a

TREE = {"PineSnowA": (120, 134, 134), "PineSnowB": (128, 142, 142), "DeadTree": (84, 74, 62), "BurntTreeA": (40, 35, 32), "BurntPine": (38, 34, 31), "OakBig": (62, 72, 40), "PineYoung": (52, 72, 46), "PineTallB": (40, 58, 38), "PineTallA": (38, 55, 37), "OakAutumn": (122, 82, 40), "FallenLog": (70, 58, 44), "BushGreen": (66, 80, 44), "BushDead": (92, 82, 60), "BushBurnt": (44, 38, 34), "Stump": (62, 52, 42), "BoulderA": (128, 124, 116), "BoulderB": (124, 120, 112), "BoulderRedA": (160, 112, 82), "BoulderRedB": (156, 110, 80), "Saguaro": (76, 98, 58), "Yucca": (98, 110, 66)}
def bake(n, wider=0):  # wider: studs added to each side of a road, for the picture of the whole map
    from PIL import Image
    q = n // 40; assert q * 40 == n, "pixels must be a multiple of 40"
    px = 10240 / n
    H, N, W, P = np.zeros((n, n), F), np.zeros((n, n), F), np.zeros((n, n), F), np.zeros((n, n), bool)
    C, R = np.zeros((n, n, 3), F), np.zeros((5, n, n), F)
    with Pool() as pool:
        for bx, bz, h, near, wide, pave, col, reg in pool.imap_unordered(tile, [(x, z, q) for x in range(-20, 20) for z in range(-20, 20)], 8):
            s = np.s_[(bz + 20) * q:(bz + 21) * q, (bx + 20) * q:(bx + 21) * q]
            H[s], N[s], W[s], P[s], C[s] = h, near, wide, pave, col; R[(slice(None),) + s] = reg
    # hills: light from the north west, on the shape at two sizes, so both ranges and small banks read
    def shade(h, k):
        gz, gx = np.gradient(h, px); nx, nz = -gx * k, -gz * k
        return (nx * -.55 + nz * -.55 + .63) / np.sqrt(nx * nx + nz * nz + 1) / .63
    hs = np.maximum(H, WATER - 1)
    light = .55 * shade(blur(hs, 14 / px), 1.5) + .45 * shade(blur(hs, 3 / px), .8)
    gz, gx = np.gradient(hs, px); steep = np.hypot(gx, gz)
    rock = sum(R[i][..., None] * SLOT[LOOK[k][4]] for i, k in enumerate(KINDS))
    C = mix(C, rock, (smooth(.55, 1.05, blur(steep, 2 / px)) * .85)[..., None])
    C *= np.array([.95, 1, .92], F)
    C *= (.9 + .22 * smooth(20, 330, H))[..., None]      # high ground a little paler
    C *= np.clip(light, .6, 1.45)[..., None]
    # height lines every 50 studs, thin
    f = np.abs((hs / 50 + .5) % 1 - .5) * 50 / np.maximum(steep, .05) / px
    C *= (1 - .16 * np.clip(1.2 - f, 0, 1) * (H > 2))[..., None]
    # water: deeper is darker, a pale edge at the shore and a dark line around it
    wet = np.clip(.5 - H / np.maximum(steep, .12) / px, 0, 1)[..., None]
    shore = np.exp(-np.maximum(-H, 0) / 2.2)[..., None]
    ripple = noise(*np.meshgrid((np.arange(n) + .5) * px - HALF, (np.arange(n) + .5) * px - HALF), 24, 33)[..., None]
    sea = mix(np.array([28, 50, 62], F), np.array([84, 118, 122], F), shore * .8) * (1 + .1 * ripple)
    frozen = R[1][..., None]; sea = mix(sea, sea * .7 + np.array([42, 50, 56], F), frozen)
    C *= (1 - .45 * np.exp(-np.clip(H, 0, 99) / 2.0) * (H < 9))[..., None]
    C = mix(C, sea, wet)
    # roads: dark rim, paler middle, so they stand out in every region
    aa = lambda d: np.clip(.5 - d / px, 0, 1)
    main = W > 6; N = N - np.where(main, wider, wider * .6) if wider is not None else N + 1e6; P &= wider == 0
    rim = np.where(main, aa(N - 5), aa(N - 2.5)) ; fill = np.where(main, aa(N), aa(N + 1.2))
    worn = .92 + .16 * C.mean(-1) / 100
    C = mix(C, np.array([30, 28, 25], F), (rim * np.where(main, .72, .42))[..., None])
    paveC = np.array([112, 107, 97], F); C = np.where(P[..., None], paveC, C)
    C = mix(C, np.where(main[..., None], np.array([146, 141, 130], F), np.array([150, 122, 84], F)) * np.clip(worn, .9, 1.15)[..., None], (fill * np.where(main, .95, .88))[..., None])
    dash = (main & (N < -11.2) & (wider == 0)); C = np.where(dash[..., None], mix(C, np.array([206, 176, 92], F), .55), C)
    # plants: a soft shadow to the south east, then a crown lit from the north west; low things first
    lines = open(os.path.join(HERE, "map_data/plants.txt"), encoding="utf8").read().split("\n")
    kinds = [(k, *map(float, s.split("x"))) for k, s in (e.split(":") for e in lines[0].split(","))]
    b = np.frombuffer(lines[1].encode("latin1"), np.uint8).reshape(-1, 5).astype(int) - 35
    plants = sorted([(kinds[k - 1][2], kinds[k - 1], (a * 72 + c) * 2 - HALF + 1, (d * 72 + e) * 2 - HALF + 1) for k, a, c, d, e in b], key=lambda t: t[0])
    rs = np.random.RandomState(3)
    def stamp(cx, cz, r, colour, alpha, lit, rough=0):
        R2 = int(r / px + 2); ix, iz = int(cx // px), int(cz // px)
        x0, x1, z0, z1 = max(ix - R2, 0), min(ix + R2 + 1, n), max(iz - R2, 0), min(iz + R2 + 1, n)
        if x0 >= x1 or z0 >= z1: return
        X, Z = np.meshgrid((np.arange(x0, x1) + .5) * px - cx, (np.arange(z0, z1) + .5) * px - cz)
        d = np.sqrt(X * X + Z * Z)
        rr = r * (1 + rough * np.sin(np.arctan2(Z, X) * 7 + cx) ) if rough else r
        a = np.clip((rr - d) / px + .5, 0, 1)[..., None] * alpha
        c = np.asarray(colour, F) * (np.clip(1 + lit * -(X + Z) / (1.41 * max(r, px)), .5, 1.6)[..., None] if lit else 1)
        C[z0:z1, x0:x1] = mix(C[z0:z1, x0:x1], c, a)
    for tall, (k, across, _), x, z in plants:
        x += HALF; z += HALF; r = across / 2 * (.62 if tall > 15 else .9) * rs.uniform(.85, 1.12)
        bare = k in ("DeadTree", "BurntTreeA"); r *= .6 if bare else 1
        if tall > 15: stamp(x + tall * .1 + 1, z + tall * .1 + 1, r, (12, 14, 12), .34, 0)
        stamp(x, z, r, np.array(TREE[k], F) * rs.uniform(.86, 1.2), .62 if bare else .88, .42, .06 if tall > 15 else 0)
    # towns: roofs with a dark edge and a shadow as long as they are high
    for l in open(os.path.join(HERE, "map_data/towns.txt")):
        name, cx, cz, half, m, runs = l.strip().split(","); cx, cz, half, m = float(cx), float(cz), float(half), int(m)
        cells = "".join(c * int(k or 1) for c, k in re.findall(r"([A-Za-z.])(\d*)", runs)); assert len(cells) == m * m
        g = np.frombuffer(cells.encode(), np.uint8).reshape(m, m)
        roof = (g >= 65) & (g <= 90); prop = g >= 97; tall = np.where(roof, (g.astype(int) - 65) * 2 + 2, 0)
        big = lambda a: np.asarray(Image.fromarray(a.astype(F)).resize((int(half * 2 / px), int(half * 2 / px)), Image.BILINEAR))
        near_ = lambda a: np.asarray(Image.fromarray(a.astype(F)).resize((int(half * 2 / px), int(half * 2 / px)), Image.NEAREST))
        pad = np.pad(roof, 1); core = pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:] & roof
        sh = np.zeros((m, m), bool)
        for s in range(1, 9): sh[s:, s:] |= (tall[:-s, :-s] > s * 3)
        x0, z0 = int(round((cx - half + HALF) / px)), int(round((cz - half + HALF) / px)); k = int(half * 2 / px)
        v = C[z0:z0 + k, x0:x0 + k]
        v[:] = mix(v, np.array([16, 16, 15], F), (np.clip(big(sh & ~roof), 0, 1) * .5)[..., None])
        v[:] = mix(v, np.array([84, 78, 68], F), (np.clip(big(prop), 0, 1) * .6)[..., None])
        tint = np.array({"Wasteland": (150, 142, 128), "Burnt": (140, 126, 116), "BurntSouth": (140, 126, 116), "Snow": (190, 194, 198), "SnowWest": (190, 194, 198), "Desert": (206, 172, 134), "DesertSouth": (206, 172, 134)}.get(name, (188, 142, 78) if name.startswith("Trader") else (178, 162, 138)), F)
        gz2, gx2 = np.gradient(tall.astype(F)); lit = np.clip(1 - (gx2 + gz2) * .035, .72, 1.28) * (.86 + .012 * np.minimum(tall, 26))
        v[:] = mix(v, np.array([26, 23, 20], F), np.clip(big(roof) * 1.6, 0, 1)[..., None])
        v[:] = mix(v, tint * near_(lit)[..., None], np.clip(big(core) * 1.35, 0, 1)[..., None])
    # nobody gets past the edge hills: fade them out
    e = np.abs((np.arange(n) + .5) * px - HALF); e = np.maximum(e[None], e[:, None])
    C *= (1 - .6 * smooth(4850, 5115, e))[..., None]
    C = np.clip(C * 1.06, 0, 255)
    return Image.fromarray(C.astype(np.uint8))

def write_glb(path, pics):  # one flat square for each picture, lying where it belongs, so one import brings them all in
    import json, struct
    blob, views, acc, meshes, nodes, mats, tex, imgs = b"", [], [], [], [], [], [], []
    def view(data, target=None):
        nonlocal blob
        blob += b"\0" * (-len(blob) % 4); views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data), **({"target": target} if target else {})}); blob += data
        return len(views) - 1
    for i, (name, jpg, x, z, size) in enumerate(pics):
        s = size / 2
        def add(rows, kind, ct=5126, fmt="f", target=34962):
            flat = [v for r in rows for v in r]
            acc.append({"bufferView": view(struct.pack("<%d%s" % (len(flat), fmt), *flat), target), "componentType": ct, "count": len(rows), "type": kind, **({"min": [min(c) for c in zip(*rows)], "max": [max(c) for c in zip(*rows)]} if kind == "VEC3" else {})})
            return len(acc) - 1
        at = {"POSITION": add([(-s, 0, -s), (s, 0, -s), (s, 0, s), (-s, 0, s)], "VEC3"), "NORMAL": add([(0, 1, 0)] * 4, "VEC3"), "TEXCOORD_0": add([(0, 0), (1, 0), (1, 1), (0, 1)], "VEC2")}
        idx = add([(v,) for v in (0, 2, 1, 0, 3, 2)], "SCALAR", 5123, "H", 34963)
        imgs.append({"bufferView": view(jpg), "mimeType": "image/jpeg", "name": name}); tex.append({"source": i})
        mats.append({"name": name, "pbrMetallicRoughness": {"baseColorTexture": {"index": i}, "metallicFactor": 0}})
        meshes.append({"name": name, "primitives": [{"attributes": at, "indices": idx, "material": i}]}); nodes.append({"name": name, "mesh": i, "translation": [x, 0, z]})
    js = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes, "materials": mats, "textures": tex, "images": imgs, "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    js += b" " * (-len(js) % 4); blob += b"\0" * (-len(blob) % 4)
    open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(blob)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(blob), 0x004E4942) + blob)

def simple(points, slack):  # leaves out the points a road does not need
    if len(points) < 3: return points
    (ax, az), (bx, bz) = points[0], points[-1]; g = math.hypot(bx - ax, bz - az) or 1
    far = [abs((bx - ax) * (z - az) - (bz - az) * (x - ax)) / g for x, z in points]; k = int(np.argmax(far))
    return [points[0], points[-1]] if far[k] < slack else simple(points[:k + 1], slack)[:-1] + simple(points[k:], slack)

LETTERS = "".join(chr(c) for c in range(35, 127) if chr(c) not in "\\")
def main(out, module):
    pictures = os.path.join(os.path.dirname(out.rstrip("/\\")), "map_pictures"); os.makedirs(pictures, exist_ok=True)
    import io
    from PIL import Image
    os.makedirs(out, exist_ok=True)
    def jpg(im):
        f = io.BytesIO(); im.save(f, "JPEG", quality=93, subsampling=0); return f.getvalue()
    world = bake(4080); world.save(os.path.join(pictures, "world.png"))
    whole = bake(4080, 13).resize((1020, 1020), Image.LANCZOS)
    def framed(im, box):  # two pixels of the neighbour all round, so no seam shows where two pictures meet
        x0, z0, x1, z1 = box; a = np.asarray(im)
        ix, iz = np.clip(np.arange(x0 - 2, x1 + 2), 0, im.width - 1), np.clip(np.arange(z0 - 2, z1 + 2), 0, im.height - 1)
        return Image.fromarray(a[np.ix_(iz, ix)])
    pics = []
    for z in range(4):
        for x in range(4):
            t = framed(world, (x * 1020, z * 1020, (x + 1) * 1020, (z + 1) * 1020)); pics.append((f"Map{x}{z}", jpg(t), x * 10 - 15, z * 10 - 15, 10))
    pics.append(("MapWhole", jpg(framed(whole, (0, 0, 1020, 1020))), 0, 30, 10))
    write_glb(os.path.join(out, "WorldMap.glb"), pics)
    for n, j, *_ in pics: open(os.path.join(pictures, n + ".jpg"), "wb").write(j)
    print("WorldMap.glb", os.path.getsize(os.path.join(out, "WorldMap.glb")) // 1024, "KB")
    # the stand-in until the pictures are in the game: 200 rows, 20 colours to a tenth of each, and the roads as lines
    bare = np.asarray(bake(1040, None).resize((400, 400), Image.LANCZOS)).astype(float)
    at = np.clip(np.concatenate([(c + np.arange(20) / 19) * 40 for c in range(10)]), .5, 399.5) - .5
    lo = np.floor(at).astype(int); hi = np.minimum(lo + 1, 399); f = (at - lo)[None, :, None]
    row = (bare[0::2] + bare[1::2]) / 2; grid = row[:, lo] * (1 - f) + row[:, hi] * f
    p = Image.fromarray(grid.astype(np.uint8)).quantize(len(LETTERS), method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE); ids = np.asarray(p); pal = np.array(p.getpalette())[:len(LETTERS) * 3].reshape(-1, 3)
    lines = ["--!strict", "-- Written by tools/bake_map.py. A rough map in colours and lines, drawn while MapView has no pictures.", "return {",
        "\tLETTERS = " + '"%s",' % LETTERS.replace('"', '\\"'), "\tPALETTE = \"" + "".join("%02x%02x%02x" % tuple(c) for c in pal) + "\",", "\tROWS = {"]
    lines += ["\t\t\"" + "".join(LETTERS[i] for i in r).replace('"', '\\"') + "\"," for r in ids] + ["\t},", "\t-- half width, then x and z of each bend", "\tROADS = {"]
    lines += ["\t\t{ %d, %s }," % (w, ", ".join("%d, %d" % (round(x), round(z)) for x, z in simple(pts, 5))) for w, pts in roads] + ["\t},", "}", ""]
    open(module, "w", encoding="utf8", newline="\n").write("\n".join(lines)); print("stand-in", os.path.getsize(module) // 1024, "KB")

if __name__ == "__main__":
    if sys.argv[1] == "check": check()
    else: main(sys.argv[2], os.path.join(HERE, "../src/ReplicatedStorage/UI/MapData.luau"))
