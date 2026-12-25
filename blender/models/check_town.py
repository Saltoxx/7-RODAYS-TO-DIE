"""Finds things standing inside each other, or in doorways, in out/harlow_plan.csv (Town.plan's output)."""
import json, struct, glob, os, math, sys, collections
O = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "out")
def bounds(f):
    b = open(f, "rb").read(20); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(open(f, "rb").read(20 + n)[20:]); lo = [1e9] * 3; hi = [-1e9] * 3
    for nd in j["nodes"]:
        if "mesh" in nd:
            t = nd.get("translation", [0, 0, 0])
            for p in j["meshes"][nd["mesh"]]["primitives"]: a = j["accessors"][p["attributes"]["POSITION"]]; lo = [min(l, v + q) for l, v, q in zip(lo, a["min"], t)]; hi = [max(l, v + q) for l, v, q in zip(hi, a["max"], t)]
    return (lo[0], hi[0], -hi[2], -lo[2], lo[1], hi[1])
B = {os.path.basename(f)[:-4]: bounds(f) for f in glob.glob(O + "/*/*.glb")}
PLANTS = ("Pine", "Oak", "DeadTree", "Bush")
for n in ("PineTallA", "PineTallB", "PineYoung", "OakAutumn", "OakBig", "DeadTree"): B[n] = (-2, 2, -2, 2, 0, 20)   # trunk only
for n in ("BushDead", "BushGreen"): B[n] = (-1.8, 1.8, -1.8, 1.8, 0, 4)
B.setdefault("WaterTower", (-11.7, 11.7, -11.7, 11.7, 0, 58)); B.setdefault("GrainSilo", (-8.8, 13.4, -9, 8.8, 0, 43))
for n in ("ShopSignHardware", "ShopSignGrocery", "ShopSignGarage", "ShopSignDrugs"): B.setdefault(n, B["ShopSign"])
SHELL = ("House", "Shop", "Porch", "Chimney", "FrontDoor"); FLAT = {"Rug", "Curtains"}
def rect(m, x, y, z, t, tilt=0, shrink=.12, b=None):
    a = b or B[m]; c, s = math.cos(math.radians(t)), math.sin(math.radians(t)); q = [(a[0] + shrink, a[2] + shrink), (a[1] - shrink, a[2] + shrink), (a[1] - shrink, a[3] - shrink), (a[0] + shrink, a[3] - shrink)]
    return [(x + u * c - v * s, y + u * s + v * c) for u, v in q], z + a[4], z + a[5]
def hit(p, q):
    if p[1] + .15 >= q[2] or q[1] + .15 >= p[2]: return False
    for r in (p[0], q[0]):
        for i in range(2):
            ax = (r[i + 1][0] - r[i][0], r[i + 1][1] - r[i][1]); f = lambda s: [ax[0] * u + ax[1] * v for u, v in s]
            a, b = f(p[0]), f(q[0])
            if max(a) <= min(b) or max(b) <= min(a): return False
    return True
I = []
for l in open(O + "/harlow_plan.csv"):
    m, x, y, z, t, ti, tn, sc, g = l.strip().split(","); I.append((m, float(x), float(y), float(z), float(t), float(ti), g))
miss = {i[0] for i in I} - set(B); print("models used", len({i[0] for i in I}), "missing", miss)
R = [(i, rect(*i[:5])) for i in I if i[5] == 0 and i[0] not in FLAT and not i[0].endswith(("Door", "Drawer", "Lid"))]
sh = lambda m: m.startswith(SHELL)
# whole-building footprints so nothing outside pokes in
doors = [(i, rect(i[0], *i[1:5], b=(-1.6, 1.6, -4.5 if i[0][0] == "S" else -.5, 5, 1.6 if i[0][0] == "H" else .5, 7))) for i in I if i[0] in ("ShopWallDoor", "HouseWallDoor")] + [(i, rect(i[0], *i[1:5], b=(-1.5, 1.5, -4, 4, .2, 7))) for i in I if i[0] == "HouseInnerWall"]
out = collections.Counter(); show = []
for n, (a, ra) in enumerate(R):
    for b, rb in R[n + 1:]:
        if abs(a[1] - b[1]) + abs(a[2] - b[2]) > 40 or sh(a[0]) and sh(b[0]) and a[6] == b[6]: continue
        if {a[0], b[0]} in ({"TableWood", "ChairWood"}, {"WaterTower", "FuelCan"}): continue   # tucked in; between the legs
        if {a[0], b[0]} & {"WaterJar", "CashRegister", "FoodCan", "PillBottle"} or "Fence" in a[0] and "Fence" in b[0]: continue
        if a[6] == b[6] and any(m in ("HouseFloor", "ShopFloor", "ShopBeam") for m in (a[0], b[0])): continue   # loose boards; a pipe column is thinner than its box
        if hit(ra, rb): out[a[0], b[0]] += 1; show.append(f"{a[6]}:{a[0]}({a[1]:.0f},{a[2]:.0f}) x {b[6]}:{b[0]}({b[1]:.0f},{b[2]:.0f})")
for d, rd in doors:
    for a, ra in R:
        if abs(a[1] - d[1]) + abs(a[2] - d[2]) < 20 and not sh(a[0]) and a[0] != "FoodCan" and hit(ra, rd): show.append(f"DOORWAY {d[6]}:{d[0]} blocked by {a[0]}({a[1]:.0f},{a[2]:.0f})")
print(len(show), "problems"); print(*[f"{n} {k}" for k, n in out.most_common()], sep="\n"); print("\n".join(show[:int(sys.argv[1]) if len(sys.argv) > 1 else 90]))
