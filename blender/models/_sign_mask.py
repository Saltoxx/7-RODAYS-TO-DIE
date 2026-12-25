"""Lettering mask for ShopSign (run with plain Python, needs Pillow)."""
import os; from PIL import Image, ImageDraw, ImageFont
W, H = 2040, 312; im = Image.new("L", (W, H)); d = ImageDraw.Draw(im); T = "HARLOW FEED"
f = ImageFont.truetype("C:/Windows/Fonts/georgiab.ttf", 250); b = d.textbbox((0, 0), T, font=f)
t = Image.new("L", (b[2] - b[0], b[3] - b[1])); ImageDraw.Draw(t).text((-b[0], -b[1]), T, font=f, fill=255)
im.paste(t.resize((1780, 200)), (130, 56)); im.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "harlow_mask.png"))
