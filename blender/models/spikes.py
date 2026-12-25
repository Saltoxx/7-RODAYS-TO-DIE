import sys, os, math; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import gritkit as g
g.start(3); r = g.rng
# 4x4-stud floor trap: two ground rails, three cross logs, sharpened stakes leaning every way
for y in (-1.45, 1.45): g.cyl((0, y, .2), .19, 3.9, "wood_dark", 9, (0, 90, r.uniform(-2, 2)), bevel=.02, jitter=.05)
for x in (-1.3, 0, 1.3): g.cyl((x, 0, .5), .17, 3.8, "wood", 9, (90, 0, r.uniform(-3, 3)), bevel=.02, jitter=.05)
for ix in range(4):
    for iy in range(4):
        x, y = -1.5 + ix + r.uniform(-.16, .16), -1.5 + iy + r.uniform(-.16, .16)
        h = r.uniform(2.1, 3.2); rad = r.uniform(.15, .21)
        g.lathe((x, y, 0), [(rad, 0), (rad * 1.02, h * .35), (rad * .92, h - .85), (0, h)], "wood_blood" if r.random() < .75 else "wood",
                8, (r.uniform(-15, 15), r.uniform(-15, 15), r.uniform(0, 90)), bevel=0, smooth=30, jitter=.05)
for x in (-1.3, 0, 1.3):                                   # rope lashings: loops round both logs, crossed
    for y in (-1.45, 1.45):
        for k in range(5):
            a0, w = (k - 2) * .075, .27
            pts = [(x + (.23 if (k % 2) else -.23) * math.sin(a) * .5 + a0, y + w * math.cos(a), .36 + .37 * math.sin(a)) for a in [i * math.pi / 4 for i in range(8)]]
            g.tube(pts, .045, "cloth", 5, True)
g.finish("SpikeTrap", tris=2500, tex=1024, preview="--preview" in sys.argv)
