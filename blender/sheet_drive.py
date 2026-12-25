"""python sheet_drive.py <vehicle> <draft_|> <out.png>: every preview of one vehicle on a sheet"""
import sys, glob, os
from PIL import Image
n, k, out = sys.argv[1:]; d = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "upload_vehicles", "previews")
f = sorted(p for p in glob.glob(f"{d}/{n}_{k}*.png") if (k or "draft_" not in p) and "_sheet" not in p); W, H = 960, 600; s = Image.new("RGB", (W * 2, H * ((len(f) + 1) // 2)))
for i, p in enumerate(f): s.paste(Image.open(p).convert("RGB").resize((W, H)), (i % 2 * W, i // 2 * H))
s.save(out)
