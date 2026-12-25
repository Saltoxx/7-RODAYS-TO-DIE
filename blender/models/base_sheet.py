"""python models/base_sheet.py out.jpg tag suffixes(comma) Name...  -> contact sheet of review renders"""
import sys, os; from PIL import Image
o, tag, suf, names = sys.argv[1], sys.argv[2], sys.argv[3].split(","), sys.argv[4:]; H = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "out")
f = [os.path.join(H, n, f"{n}_{tag}_{s}.png") for n in names for s in suf]; c = min(3 if len(f) != 4 else 2, len(f)); W, h = 740, 538
im = Image.new("RGB", (c * W, -(-len(f) // c) * h))
for i, p in enumerate(f): im.paste(Image.open(p).convert("RGB").resize((W, h), Image.LANCZOS), (i % c * W, i // c * h))
im.save(o, quality=90)
