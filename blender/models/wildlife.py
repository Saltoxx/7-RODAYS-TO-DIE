"""Blocky animals, in the zombies' voxel style. One body, one front leg and one back leg each (the game uses a leg on both sides); the vulture has two wings.
Nose at -Y, ground at z 0. A leg or wing is modelled round its own joint; JOINTS says where that is. The vulture is modelled round its middle.
  -- [Name ...] [--preview]"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from drive_kit import *
R_ = g.rng

def pix(name, c1, c2, cell=5.0, amt=.5):
    """Flat hide broken into small square patches of two close tones, like the zombies' skin"""
    def fn(G, c, r, m, h):
        v = G.n("ShaderNodeVectorMath", {0: G.scale(G.attr("gco"), (cell,) * 3)}, operation="FLOOR")
        w = G.n("ShaderNodeTexWhiteNoise", {"Vector": v}, out="Value")
        return G.mix(G.m("MULTIPLY", G.rng(w, .35, .9), amt), c, c2), r, m, G.m("MULTIPLY_ADD", w, .5, h)
    extend(name, ("plain", c1, c2, {"rough": .9}), fn)

HIDES = {
    "deer": ((150, 106, 68), (112, 76, 48)), "deer_dk": ((104, 70, 46), (76, 50, 34)), "cream": ((214, 196, 166), (176, 156, 126)), "antler": ((176, 152, 116), (124, 102, 74)),
    "boar": ((92, 70, 56), (62, 46, 38)), "boar_dk": ((52, 41, 35), (34, 27, 24)), "snout": ((146, 104, 92), (112, 76, 68)), "ivory": ((214, 204, 176), (166, 150, 116)),
    "hare": ((164, 146, 120), (128, 110, 88)), "hare_lt": ((222, 212, 194), (184, 172, 150)), "earpink": ((176, 122, 110), (142, 92, 82)),
    "dog": ((92, 82, 74), (64, 56, 51)), "dog_dk": ((56, 49, 45), (36, 31, 29)), "rot": ((112, 124, 92), (78, 88, 66)), "flesh": ((142, 46, 40), (92, 28, 26)),
    "bear": ((74, 62, 54), (50, 41, 36)), "bear_dk": ((44, 37, 34), (29, 24, 22)), "slime": ((124, 196, 78), (82, 142, 52)),
    "feather": ((66, 57, 52), (42, 36, 33)), "feather_lt": ((112, 98, 84), (82, 70, 60)), "ruff": ((196, 184, 162), (150, 138, 118)), "bald": ((182, 92, 80), (138, 62, 56)), "beak": ((206, 164, 84), (150, 112, 52)),
    "hoof": ((40, 34, 31), (26, 22, 20)), "eye": ((18, 16, 15), (10, 9, 9)), "eyehot": ((255, 170, 60), (236, 92, 30)), "eyegreen": ((186, 255, 110), (120, 214, 60)),
}
def b(x, y, z, sx, sy, sz, m, rx=0, ry=0, rz=0): return g.box((x, y, z), (sx, sy, sz), m, (rx, ry, rz), bevel=min(.06, min(sx, sy, sz) * .22))
def two(x, *a, ry=0, rz=0, **k): return [b(s * x, *a, ry=s * ry, rz=s * rz, **k) for s in (1, -1)]
def tufts(x0, x1, y0, y1, z, n, m, h=.22, w=.3, step=None):
    """a ragged row of small blocks along the back"""
    for i in range(n):
        t = i / max(1, n - 1); z -= step[1] if step and y0 + (y1 - y0) * t > step[0] else 0; step = None if step and y0 + (y1 - y0) * t > step[0] else step
        b(R_.uniform(x0, x1), y0 + (y1 - y0) * t, z + R_.uniform(-.04, .06), w * R_.uniform(.8, 1.2), (y1 - y0) / n * R_.uniform(.8, 1.15), h * R_.uniform(.8, 1.3), m, R_.uniform(-14, 4))
def ribs(x, y0, n, z, h, gap=.3):
    """a hole in the flank: raw flesh with bare ribs over it"""
    b(x, y0 + gap * (n - 1) / 2, z, .1, gap * n + .1, h, "flesh")
    s = 1 if x > 0 else -1
    for i in range(n): b(x + s * .06, y0 + gap * i, z + .02, .09, .11, h * R_.uniform(.78, .95), "ivory", 6)

def deer():
    b(0, -1.05, 3.1, 1.5, 1.6, 1.75, "deer"); b(0, .3, 3.12, 1.32, 1.5, 1.5, "deer"); b(0, 1.4, 3.16, 1.5, 1.2, 1.7, "deer")
    b(0, .1, 3.92, .8, 3.3, .24, "deer_dk"); b(0, .1, 2.28, .98, 2.7, .16, "cream"); b(0, -1.88, 2.75, .8, .14, .8, "cream")
    for s in (1, -1):
        for y, z in ((-1.2, 3.5), (-.7, 3.7), (.1, 3.55), (.6, 3.68), (1.2, 3.6), (1.6, 3.3)): b(s * (.76 if y < -.5 or y > .9 else .67), y, z, .05, .17, .17, "cream")
    b(0, 2.02, 3.15, .92, .12, 1.0, "cream"); b(0, 2.12, 3.65, .4, .3, .72, "deer_dk", 14); b(0, 2.24, 3.55, .3, .16, .56, "cream", 14)
    b(0, -1.95, 3.95, 1.0, 1.0, 1.35, "deer", 32); b(0, -2.4, 4.7, .82, .84, 1.2, "deer", 20); b(0, -2.72, 4.35, .5, .2, 1.2, "cream", 24)
    b(0, -2.72, 5.45, .94, 1.05, .9, "deer"); b(0, -3.4, 5.28, .62, .66, .56, "deer"); b(0, -3.42, 5.04, .5, .6, .16, "cream"); b(0, -3.75, 5.42, .42, .12, .24, "hoof"); b(0, -3.0, 5.93, .5, .5, .1, "deer_dk")
    two(.48, -2.98, 5.56, .06, .22, .24, "eye"); two(.52, -3.06, 5.64, .03, .07, .08, "cream")
    two(.78, -2.4, 5.8, .62, .16, .34, "deer", ry=-22, rz=18); two(.8, -2.47, 5.8, .44, .1, .2, "earpink", ry=-22, rz=18)
    for s in (1, -1):                                                       # antlers: two beams, four points
        P = [(s * .24, -2.62, 5.85), (s * .52, -2.5, 6.4), (s * .92, -2.32, 6.95), (s * 1.02, -2.5, 7.5)]
        for p, q in zip(P, P[1:]): bar(p, q, .17, .17, "antler")
        for p, q in (((s * .5, -2.5, 6.35), (s * .52, -3.05, 6.75)), ((s * .9, -2.34, 6.9), (s * .86, -2.95, 7.3)), ((s * .9, -2.3, 6.9), (s * 1.28, -2.1, 7.35)), ((s * .96, -2.4, 7.2), (s * .8, -2.15, 7.62))): bar(p, q, .12, .12, "ivory")
    take("DeerBody")
    leg("Deer", 2.4, (.5, .72, 1.15), (.32, .36, 1.1), "deer", "deer_dk", "hoof", .32)
def leg(name, top, thigh, shin, m, m2, foot, fh, claws=None, fy=1.15, back=.16):
    """front and back leg hanging from the joint at 0; the foot's sole is `top` below it"""
    for w, bk in (("Front", 0), ("Back", 1)):
        tw, td, th = thigh; sw, sd, sh = shin; kz = -th * .82; y = back if bk else -.04
        if bk: b(0, .02, -th * .42, tw * 1.16, td * 1.22, th, m, -6); b(0, y, kz - .12, sw * 1.12, sd * 1.15, .3, m)
        else: b(0, 0, -th * .42, tw, td, th, m, 3); b(0, y, kz - .1, sw * 1.18, sd * 1.12, .28, m2)
        z0, z1 = -top + fh, kz; b(0, y, (z0 + z1) / 2, sw, sd, z1 - z0 + .06, m2 if not bk else m, 3 if bk else 0); b(0, y, z0 + .16, sw * 1.12, sd * 1.12, .22, m2)
        b(0, y - .06, -top + fh / 2, sw * 1.3, sd * fy * 1.2, fh, foot)
        if claws:
            for k in (-1, 0, 1): b(k * sw * .42, y - .06 - sd * fy * .66, -top + fh * .32, sw * .24, sd * .34, fh * .5, claws, 8)
        take(name + "Leg" + w)

def boar():
    b(0, -.8, 2.0, 2.0, 1.7, 1.8, "boar"); b(0, .6, 1.9, 1.8, 1.7, 1.55, "boar"); b(0, 1.5, 1.85, 1.45, .4, 1.2, "boar_dk"); b(0, -.1, 1.15, 1.3, 2.7, .16, "boar_dk")
    tufts(-.1, .1, -1.6, 1.3, 2.95, 11, "boar_dk", .36, .42, (.05, .23)); tufts(-.36, -.24, -1.4, .9, 2.92, 7, "boar_dk", .22, .28, (.05, .23)); tufts(.24, .36, -1.4, .9, 2.92, 7, "boar_dk", .22, .28, (.05, .23))
    two(1.0, -.9, 2.25, .1, 1.1, .9, "boar_dk"); two(.91, .7, 1.6, .08, .8, .5, "boar_dk")
    b(0, -1.85, 1.95, 1.45, .9, 1.35, "boar", 8); b(0, -2.35, 1.72, 1.02, .5, .92, "boar", 6); b(0, -2.75, 1.55, .78, .5, .66, "boar_dk"); b(0, -3.04, 1.55, .84, .14, .62, "snout")
    two(.2, -3.12, 1.6, .14, .04, .2, "eye"); two(.52, -2.4, 2.02, .06, .2, .2, "eye"); two(.545, -2.46, 2.08, .04, .07, .07, "ivory"); two(.52, -2.2, 2.38, .34, .32, .12, "boar_dk", ry=14)
    two(.62, -1.75, 2.72, .4, .16, .52, "boar_dk", ry=22); two(.63, -1.84, 2.7, .24, .06, .34, "snout", ry=22)
    for s in (1, -1): bar((s * .42, -2.78, 1.36), (s * .62, -3.0, 1.62), .16, .16, "ivory"); bar((s * .61, -2.98, 1.58), (s * .6, -3.02, 1.98), .11, .11, "ivory")
    b(0, -2.7, 1.2, .56, .7, .14, "snout"); bar((0, 1.68, 2.2), (.12, 2.05, 1.95), .12, .12, "boar"); bar((.12, 2.05, 1.95), (.06, 2.12, 1.6), .1, .1, "boar"); b(.06, 2.14, 1.5, .2, .18, .26, "boar_dk")
    take("BoarBody"); leg("Boar", 1.45, (.62, .74, .85), (.36, .42, .6), "boar", "boar_dk", "hoof", .26, back=.1)

def rabbit():
    b(0, .32, .78, .88, 1.0, .9, "hare", -6); b(0, -.36, .74, .7, .6, .72, "hare"); b(0, .1, .36, .56, 1.1, .12, "hare_lt"); b(0, .9, .82, .36, .3, .36, "hare_lt"); b(0, .3, 1.2, .42, .8, .14, "deer_dk", -6)
    b(0, -.84, 1.12, .6, .6, .56, "hare"); b(0, -1.18, 1.03, .4, .16, .32, "hare_lt"); b(0, -1.27, 1.12, .12, .05, .09, "earpink"); two(.31, -.96, 1.2, .04, .15, .16, "eye"); two(.33, -1.0, 1.25, .02, .05, .05, "hare_lt")
    two(.17, -.68, 1.82, .2, .14, .95, "hare", rx=-10, ry=6); two(.17, -.76, 1.8, .11, .06, .74, "earpink", rx=-10, ry=6); two(.215, -.6, 2.28, .19, .13, .12, "deer_dk", rx=-10, ry=6)
    two(.44, .5, .62, .14, .62, .6, "hare")
    take("RabbitBody"); b(0, 0, -.16, .2, .22, .42, "hare"); b(0, -.05, -.44, .22, .32, .12, "hare_lt"); take("RabbitLegFront")
    b(0, .02, -.1, .26, .46, .4, "hare", 10); b(0, -.12, -.43, .26, .78, .14, "hare_lt"); take("RabbitLegBack")

def dog():
    b(0, -.8, 2.3, 1.25, 1.3, 1.45, "dog"); b(0, .3, 2.36, 1.0, 1.2, 1.05, "dog"); b(0, 1.2, 2.36, 1.12, .9, 1.2, "dog"); b(0, .2, 1.84, .66, 1.6, .1, "flesh")
    tufts(-.06, .06, -1.35, 1.5, 3.0, 12, "dog_dk", .26, .34)
    ribs(.6, -.95, 4, 2.3, .85, .27); ribs(-.52, .1, 3, 2.35, .62, .26); b(-.63, -.9, 2.62, .06, .5, .4, "rot"); b(.57, 1.3, 2.6, .06, .5, .45, "rot"); b(.3, .5, 2.9, .4, .5, .06, "flesh")
    for i in range(5): b(0, -.1 + i * .27, 2.93, .17, .15, .13, "ivory")
    b(0, -1.5, 2.72, .82, .8, .95, "dog", 34); b(0, -2.0, 3.12, .92, .85, .84, "dog"); b(0, -2.68, 3.04, .56, .7, .36, "dog"); b(0, -3.0, 3.2, .3, .12, .18, "eye"); b(0, -2.5, 2.68, .5, .92, .16, "dog_dk", 12)
    b(0, -2.5, 2.8, .38, .8, .14, "flesh", 8); b(.44, -2.1, 2.92, .08, .5, .34, "flesh"); b(-.2, -2.2, 3.55, .34, .34, .06, "rot")
    for s in (1, -1):
        for i in range(4): b(s * .23, -2.94 + i * .17, 2.83, .07, .08, .17, "ivory"); b(s * .19, -2.86 + i * .17, 2.78 - i * -.02, .06, .07, .13, "ivory")
        b(s * .3, -2.43, 3.3, .22, .06, .15, "eyehot"); b(s * .3, -2.45, 3.42, .3, .1, .09, "dog_dk", ry=s * -14)
    b(.32, -1.78, 3.74, .28, .16, .5, "dog_dk", -8, 8); b(-.32, -1.78, 3.62, .28, .16, .26, "dog_dk", -8, -8); b(.32, -1.87, 3.7, .15, .06, .32, "flesh", -8, 8)
    P = [(0, 1.6, 2.75), (0, 2.1, 2.62), (.06, 2.5, 2.3), (.04, 2.8, 2.2)]
    for p, q, m in zip(P, P[1:], ("dog", "dog_dk", "ivory")): bar(p, q, .2 if m != "ivory" else .1, .2 if m != "ivory" else .1, m)
    take("ZombieDogBody"); leg("ZombieDog", 1.95, (.42, .62, 1.0), (.27, .3, .8), "dog", "dog_dk", "dog_dk", .2, "ivory", 1.5)

def vulture():
    b(0, .1, 0, 1.3, 1.7, 1.05, "feather", 8); b(0, -.72, -.02, 1.02, .5, .86, "feather_lt", 14); b(0, .2, .55, .9, 1.4, .1, "feather_lt", 8)
    for i, w in enumerate((-.42, -.14, .14, .42)): b(w, 1.42 + .1 * (i in (1, 2)), -.2, .3, 1.1, .1, "feather" if i % 2 else "feather_lt", 6, 0, w * -22)
    b(0, 1.0, -.1, .9, .5, .4, "feather")
    for i in range(9): a = i * 2 * math.pi / 9; b(.42 * math.cos(a), -1.02, .3 + .36 * math.sin(a), .28, .34, .28, "ruff", R_.uniform(-12, 12), R_.uniform(0, 40))
    b(0, -1.22, .34, .36, .5, .38, "bald", 0); b(0, -1.52, .52, .34, .36, .46, "bald", 24); b(0, -1.82, .7, .5, .56, .46, "bald"); b(0, -2.18, .66, .26, .34, .24, "beak"); b(0, -2.36, .54, .2, .14, .32, "beak", 10); b(0, -2.12, .5, .2, .3, .08, "bald")
    two(.255, -1.92, .78, .03, .14, .13, "eyehot"); two(.24, -1.9, .88, .1, .24, .06, "bald", ry=-10); b(0, -1.66, .95, .2, .3, .06, "flesh"); b(.5, .3, .12, .3, .5, .5, "rot", 8)
    for s in (1, -1):
        b(s * .34, .45, -.6, .3, .36, .36, "feather"); b(s * .34, .6, -.86, .13, .13, .36, "beak", -30)
        for k in (-1, 0, 1): b(s * .34 + k * .1, .52, -1.08, .07, .3, .08, "hoof", 24, 0, k * 14)
    take("VultureBody")
    for s, n in ((1, "Left"), (-1, "Right")):                               # origin at the shoulder; +X is the animal's left in the game
        b(s * .7, -.28, .02, 1.5, .4, .24, "feather", 0, s * -4); b(s * 2.05, -.34, .06, 1.4, .34, .2, "feather", 0, s * 3); b(s * 1.3, .1, .03, 2.4, .5, .14, "feather_lt")
        for i in range(8):
            t = i / 7; L = 1.0 + .5 * math.sin(t * 2.4); b(s * (.3 + t * 2.35), .42 + .1 * t, 0 - .015 * (i % 2), .36, L, .09, "feather" if i % 2 else "feather_lt", 0, 0, s * -t * 16)
        for i in range(4): b(s * (2.85 + i * .12), -.12 + i * .3, .02, 1.15 - i * .12, .2, .08, "feather", 0, s * -5, s * (12 + i * 15))
        take("VultureWing" + n)

def bear():
    b(0, -1.55, 4.0, 3.3, 2.6, 3.0, "bear"); b(0, .7, 3.75, 2.9, 2.4, 2.6, "bear"); b(0, 2.4, 3.7, 3.0, 1.6, 2.55, "bear"); b(0, .4, 2.4, 2.1, 4.4, .24, "bear_dk"); b(0, -1.4, 5.62, 2.2, 1.9, .5, "bear"); b(0, 3.28, 4.2, .6, .4, .5, "bear_dk")
    for x in (-.8, 0, .8): tufts(x - .15, x + .15, -2.3, 2.7, 5.2, 7, "bear_dk", .4, .6)
    tufts(-.6, -.4, -2.3, -.5, 5.95, 5, "bear_dk", .4, .6); tufts(.4, .6, -2.3, -.5, 5.95, 5, "bear_dk", .4, .6)
    ribs(1.62, -.1 - .5, 5, 3.9, 1.6, .42); ribs(-1.47, .4, 4, 3.8, 1.3, .42); b(-1.68, -1.9, 4.5, .08, 1.1, .9, "rot"); b(1.53, 2.5, 4.2, .08, 1.0, .9, "rot"); b(1.68, -2.2, 4.9, .08, .7, .6, "flesh")
    for x, y, z, k in ((1.1, -.9, 5.5, .5), (.7, -.5, 5.6, .4), (1.35, -1.6, 5.4, .36), (-1.2, .9, 5.05, .46), (-.8, 1.3, 5.1, .34), (-1.7, 1.9, 4.2, .4), (1.55, .0, 5.0, .3)): b(x, y, z, k, k, k, "slime", R_.uniform(-20, 20), R_.uniform(-20, 20))
    b(0, -3.1, 4.3, 2.3, 1.1, 2.1, "bear", 14); b(0, -3.95, 4.45, 2.0, 1.3, 1.75, "bear"); b(0, -4.05, 5.36, 1.4, .8, .16, "bear_dk"); b(0, -4.95, 4.2, 1.1, .9, .74, "bear"); b(0, -5.42, 4.44, .5, .14, .3, "eye"); b(0, -4.75, 3.5, 1.0, 1.2, .3, "bear_dk", 12); b(0, -4.75, 3.72, .76, 1.05, .2, "flesh", 8)
    b(.0, -4.1, 3.55, 1.2, .5, .5, "bear"); b(-.72, -4.55, 4.1, .5, .3, .6, "flesh"); b(.5, -5.0, 3.42, .16, .16, .5, "slime")
    for s in (1, -1):
        b(s * .46, -5.24, 3.78, .16, .16, .42, "ivory"); b(s * .42, -5.16, 3.74, .14, .14, .34, "ivory")
        for i in range(4): b(s * .48, -4.96 + i * .2, 3.8, .11, .12, .2, "ivory"); b(s * .42, -5.0 + i * .2, 3.68, .1, .11, .16, "ivory")
        b(s * .56, -4.62, 4.8, .34, .08, .22, "eyegreen"); b(s * .58, -4.64, 5.0, .52, .2, .16, "bear_dk", ry=s * -16); b(s * .86, -3.75, 5.45, .6, .3, .6, "bear", ry=s * 12)
    b(.86, -3.92, 5.45, .34, .06, .34, "flesh", ry=12); take("ZombieBearBody"); leg("ZombieBear", 2.9, (1.15, 1.35, 1.5), (.86, .95, 1.2), "bear", "bear_dk", "bear_dk", .42, "ivory", 1.25, .1)

# where each leg or wing joins, as (x, y, z) in the body's frame: front, back. The same numbers are in RIGS in Wildlife.luau
JOINTS = {"Deer": ((.48, -1.25, 2.4), (.48, 1.4, 2.4)), "Boar": ((.66, -1.0, 1.45), (.62, 1.0, 1.45)), "Rabbit": ((.22, -.45, .5), (.36, .5, .5)), "ZombieDog": ((.42, -.95, 1.95), (.4, 1.2, 1.95)), "ZombieBear": ((1.1, -1.75, 2.9), (1.05, 2.3, 2.9))}
ALL = {"Deer": deer, "Boar": boar, "Rabbit": rabbit, "ZombieDog": dog, "ZombieBear": bear, "Vulture": vulture}
if __name__ == "__main__":
    import drive_kit
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []; names = [a for a in args if a[0] != "-"] or list(ALL)
    for n in names:
        parts.clear(); g.start(sum(map(ord, n)))
        for k, (c1, c2) in HIDES.items(): pix(k, c1, c2)
        ALL[n](); drive_kit.MUD = .2; drive_kit.FLOOR = -1.6 if n == "Vulture" else 0
        place = {"name": n}
        if n == "Vulture": place.update({"VultureWingLeft": [((.6, -.1, .35), (0, -8, 0))], "VultureWingRight": [((-.6, -.1, .35), (0, 8, 0))]})
        else:
            for w, (x, y, z) in zip(("Front", "Back"), JOINTS[n]): place[f"{n}Leg{w}"] = [((x, y, z), (0, 0, 0)), ((-x, y, z), (0, 0, 0))]
        big = n == "ZombieBear"; tex = {f"{n}Body": 1024}
        done(place, [("three", (.8, -1, .35), .8, None), ("side", (1, -.05, .1), .8, None), ("back", (-.7, 1, .5), .8, None)], tex)
