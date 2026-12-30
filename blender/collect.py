"""Copies every finished remade model into upload_remade and adds its box, and those of upload_vehicles, to the game's ModelBounds, which the import step checks."""
import glob, json, os, re, shutil, struct
P = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); out = os.path.join(P, "upload_remade"); os.makedirs(out, exist_ok=True)
R = os.path.join(P, "repo") if os.path.isdir(os.path.join(P, "repo")) else P
lua = os.path.join(R, "src", "ReplicatedStorage", "World", "ModelBounds.luau"); lines = open(lua, encoding="utf8", newline="").read().replace("\r", "").split("\n")
END = lambda ls: next(i for i, l in enumerate(ls) if l.startswith("}"))
n = 0; OLD = {"Motorcycle", "Minibike", "Bicycle",                        # first tries, replaced by the drive_*.py vehicles
    "Antibiotics", "HerbalAntibiotics", "Vitamins", "Steroids", "MagMedicalJournal", "MolotovCocktail", "PillBottle", "MedicineCabinet", "MedicineCabinetDoor", "ShopSignDrugs"} # not allowed on Roblox
files = [os.path.join(os.path.dirname(st), json.load(open(st))["name"] + ".glb") for d in ("remade", "") for st in glob.glob(os.path.join(P, "blender", "out", d, "*", "stats.json"))]
files = [f for f in files if not os.path.exists(os.path.join(P, "upload_vehicles", os.path.basename(f)))]
lines = [l for l in lines if not re.match(r"\t(%s) = " % "|".join(OLD), l)]
for src in files + glob.glob(os.path.join(P, "upload_vehicles", "*.glb")):
    name = os.path.basename(src)[:-4]
    if name in OLD: continue
    b = open(src, "rb").read(); j = json.loads(b[20:20 + struct.unpack("<I", b[12:16])[0]])
    a = [j["accessors"][p["attributes"]["POSITION"]] for m in j["meshes"] for p in m["primitives"]]
    lo = [min(x["min"][i] for x in a) for i in range(3)]; hi = [max(x["max"][i] for x in a) for i in range(3)]
    v = lambda c: "Vector3.new(%.3f, %.3f, %.3f)" % tuple(c)
    row = "\t%s = { %s, %s }," % (name, v([(x + y) / 2 for x, y in zip(lo, hi)]), v([y - x for x, y in zip(lo, hi)]))
    lines = [l for l in lines if not re.match(r"\t%s = " % name, l)]; lines.insert(END(lines), row)
    if src in files: shutil.copy2(src, out)
    n += 1
top = lines.index("return {"); end = END(lines); lines[top + 1:end] = sorted(lines[top + 1:end])
open(lua, "w", encoding="utf8", newline="\n").write("\n".join(lines)); print(n, "models collected")
