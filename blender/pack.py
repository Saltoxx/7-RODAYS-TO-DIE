"""Joins the finished models into a few GLB files under 19 MB (Roblox takes 20), so that they go up in a handful of uploads: python blender/pack.py OUT_DIR FILE.glb ..."""
import json, os, struct, sys
LIMIT = 19_000_000

def read(path):
    b = open(path, "rb").read(); n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n]), b[28 + n:28 + n + struct.unpack("<I", b[20 + n:24 + n])[0]]

def join(paths):
    out = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": []}], "nodes": [], "buffers": [{}]}; blob = b""
    for path in paths:
        j, data = read(path); at = {k: len(out.setdefault(k, [])) for k in ("bufferViews", "accessors", "images", "samplers", "textures", "materials", "meshes")}
        for v in j["bufferViews"]: v["byteOffset"] = v.get("byteOffset", 0) + len(blob)
        for a in j["accessors"]: a["bufferView"] += at["bufferViews"]
        for i in j.get("images", []): i["bufferView"] += at["bufferViews"]
        for t in j.get("textures", []):
            t["source"] += at["images"]
            if "sampler" in t: t["sampler"] += at["samplers"]
        def textures(d):
            for k, v in d.items():
                if isinstance(v, dict):
                    if k.endswith("Texture"): v["index"] += at["textures"]
                    textures(v)
        for m in j.get("materials", []): textures(m)
        for m in j["meshes"]:
            for p in m["primitives"]:
                p["indices"] += at["accessors"]; p["attributes"] = {k: v + at["accessors"] for k, v in p["attributes"].items()}
                if "material" in p: p["material"] += at["materials"]
        for n in j["nodes"]:
            assert "children" not in n, path
            n["mesh"] += at["meshes"]; out["scenes"][0]["nodes"].append(len(out["nodes"])); out["nodes"].append(n)
        for k in at: out[k] += j.get(k, [])
        for k in ("extensionsUsed", "extensionsRequired"):
            if k in j: out[k] = sorted(set(out.get(k, [])) | set(j[k]))
        blob += data + b"\0" * (-len(data) % 4)
    out = {k: v for k, v in out.items() if v}; out["buffers"] = [{"byteLength": len(blob)}]
    text = json.dumps(out, separators=(",", ":")).encode(); text += b" " * (-len(text) % 4)
    return struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob

os.makedirs(sys.argv[1], exist_ok=True); packs, size = [[]], 0
for path in sorted(sys.argv[2:], key=os.path.getsize, reverse=True):
    if size + os.path.getsize(path) > LIMIT and packs[-1]: packs.append([]); size = 0
    packs[-1].append(path); size += os.path.getsize(path)
for i, paths in enumerate(packs, 1):
    data = join(paths); assert len(data) < 20_000_000, paths
    open(os.path.join(sys.argv[1], f"NewModels{i}.glb"), "wb").write(data); print(f"NewModels{i}.glb", len(data) // 1024, "KB", *[os.path.basename(p)[:-4] for p in paths])
