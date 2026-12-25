"""Fails if a trader sells anything for less than a trader pays for it. Run from the repo root."""
import math, re
items = open("src/ReplicatedStorage/Game/Items.luau", encoding="utf8").read()
stock = open("src/ServerScriptService/Game/Traders.luau", encoding="utf8").read()
MULT = [1.0, 1.12, 1.24, 1.36, 1.48, 1.64]  # Progression.damageMult
value = {}
for name, rest in re.findall(r"^\t(\w+) = \{ name = (.*)", items, re.M):
    v = re.search(r"\bvalue = (\d+)", rest)
    value[name] = int(v[1]) if v else 45 if re.search(r"\buses = ", rest) else 8
rows = re.findall(r'\{ id = "(\w+)", n = (\d+), price = (\d+)(?:, grade = (\d))? \}', stock)
assert len(rows) > 50, "stock list not read"
bad = [r for r in rows if math.floor(value[r[0]] * 0.55 * int(r[1]) * MULT[int(r[3] or 1) - 1]) >= int(r[2])]
assert not bad, f"sells back at a profit: {bad}"
print(len(rows), "stock entries, none sells back at a profit")
