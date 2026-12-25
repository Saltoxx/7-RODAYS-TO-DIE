"""Every item id named in loot, recipes, trader stock, menus and drops must exist; ids that saves may still hold must map to one that does."""
import os, re, sys
R = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "src")
def rd(p): return open(os.path.join(R, p), encoding="utf8").read()
items = rd("ReplicatedStorage/Game/Items.luau")
have = set(re.findall(r"^\t(\w+) = \{ name = ", items, re.M)) | set(re.findall(r"Items\.ALL\.(\w+) =", items))
have |= {f"armor_{s}_{p}" for s in ("rogue", "scav", "miner", "cmd") for p in ("head", "chest", "gloves", "boots")}
used = {}
def use(where, ids):
    for i in ids: used.setdefault(i, where)
use("recipe", re.findall(r'\{ id = "(\w+)", makes', items)); use("needs", [i for n in re.findall(r"needs = \{(.*?)\} \}", items) for i in re.findall(r'\{ "(\w+)", \d+ ', n + " }")])
use("take", re.findall(r'^take\("\w+", "(\w+)"', items, re.M)); use("ready", [i for n in re.findall(r"ids = \{([^}]*)\}", items) for i in re.findall(r'"(\w+)"', n)])
use("renamed", re.findall(r'= "(\w+)"', re.search(r"Items\.RENAMED = \{(.*?)\}", items)[1]))
use("loot", re.findall(r'\{ "(\w+)", \d+, \d+, \d+ \}', rd("ServerScriptService/Game/Loot.luau"))); use("trader", re.findall(r'\{ id = "(\w+)", n = ', rd("ServerScriptService/Game/Traders.luau")))
use("drop", re.findall(r'^\t\{ "(\w+)", \d+, \d+ \},', rd("ServerScriptService/Game/Zombies.luau"), re.M)); use("new", re.findall(r'Items\.new\("(\w+)"', rd("ServerScriptService/Game/Main.server.luau")))
use("admin", [i for n in re.findall(r"title = [^\n]*ids = \{([^}]*)\}", rd("ReplicatedStorage/UI/Admin.luau")) for i in re.findall(r'"(\w+)"', n)])
gone = {i: w for i, w in used.items() if i not in have}
back = [i for i in re.findall(r"(\w+) = ", re.search(r"Items\.RENAMED = \{(.*?)\}", items)[1]) if i in have]
print(len(have), "items,", len(used), "ids used, missing:", gone, "still both old and new:", back)
sys.exit(bool(gone or back))
