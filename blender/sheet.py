"""Contact sheet of the remade models.  python sheet.py out.png Name..."""
import sys, os
from PIL import Image, ImageDraw
d = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out", "remade"); n = sys.argv[2:]; c = 5
S = Image.new("RGB", (c * 330, -(-len(n) // c) * 240))
for i, x in enumerate(n):
    im = Image.open(f"{d}/{x}/{x}_baked_front.png").convert("RGB").resize((330, 240)); ImageDraw.Draw(im).text((6, 4), x, fill="white"); S.paste(im, (i % c * 330, i // c * 240))
S.save(sys.argv[1])
