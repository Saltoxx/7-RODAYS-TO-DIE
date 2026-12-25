"""Parts shared by the three two-wheelers. Every bike is <Name>Body, <Name>Fork (turns with the bars) and <Name>Wheel (used twice)."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from drive_kit import *

def spoked(R, w, rim, spokes=20, lugs=26, hub=.17, tread=True, brake=None, segs=32):
    """tyre on a wire wheel; hub at 0, axle along X"""
    tyre(R, w, rim, lugs, spokes=True, tread=tread, segs=segs, rimr=.72); h = w / 2; k = (R - (.05 * R if tread else 0)) * .72
    revolve([(-h * .74, k * 1.05), (-h * .74, k * .97), (-h * .3, k * .9), (h * .3, k * .9), (h * .74, k * .97), (h * .74, k * 1.05)], 24, rim)
    f = max(h * .75, .16); g.lathe((0, 0, 0), [(hub * .5, -f - .06), (hub, -f), (hub, -f + .05), (hub * .55, -f + .08), (hub * .55, f - .08), (hub, f - .05), (hub, f), (hub * .5, f + .06)], "steel_dark", 10, (0, 90, 0))
    for i in range(spokes):
        s = 1 if i % 2 else -1; a = 2 * math.pi * i / spokes; b = a + (.5 if i % 4 < 2 else -.5)
        g.tube([(s * f * .95, hub * .9 * math.cos(b), hub * .9 * math.sin(b)), (s * h * .15, k * .92 * math.cos(a), k * .92 * math.sin(a))], .014 + R * .006, "chrome", 3)
    if brake: g.lathe((-f - .05, 0, 0), [(brake * .55, -.02), (brake, -.02), (brake, .02), (brake * .55, .02)], "steel", 20, (0, 90, 0), bevel=0)
def fender(yc, zc, R, w, a0, a1, mat, n=9, t=.05):
    """curved mudguard over a wheel; angles in degrees from straight back (+Y), over the top"""
    sec = []
    for i in range(n + 1):
        a = math.radians(a0 + (a1 - a0) * i / n); c, s = math.cos(a), math.sin(a)
        sec.append([(x, yc + (R + q) * c, zc + (R + q) * s) for x, q in ((-w / 2, -.12), (-w * .36, .02), (0, .06), (w * .36, .02), (w / 2, -.12), (w / 2 - t, -.13), (w * .33, -.03), (0, .01), (-w * .33, -.03), (-w / 2 + t, -.13))])
    return W(g.loft(sec, mat, smooth=50))
def ovals(secs, mat, n=14, p=2.6, grain="Y", **k):
    """body of (y, middle z, half width, half height) stations with rounded-square rings"""
    f = lambda v: math.copysign(abs(v) ** (2 / p), v); an = [2 * math.pi * i / n for i in range(n)]
    return W(g.loft([[(w * f(math.cos(a)), y, z + h * f(math.sin(a))) for a in an] for y, z, w, h in secs], mat, smooth=60, grain=grain, **k))
def coil(a, b, r, turns=7, mat="steel", body="steel_dark"):
    a, b = Vector(a), Vector(b); q = (b - a).to_track_quat("Z", "Y").to_matrix(); L = (b - a).length; g.tube([a, b], r * .5, body, 6); n = turns * 7
    g.tube([a + q @ Vector((r * math.cos(2 * math.pi * i / 7), r * math.sin(2 * math.pi * i / 7), L * (.14 + .72 * i / n))) for i in range(n + 1)], r * .2, mat, 4)
def chain(y0, z0, r0, y1, z1, r1, x):
    d = Vector((y1 - y0, z1 - z0)); u = d.normalized(); v = Vector((-u.y, u.x)); q = lambda y, z, r, s: (x, y + v.x * r * s, z + v.y * r * s)
    for s in (1, -1): bar(q(y0, z0, r0, s), q(y1, z1, r1, s), .07, .06, "steel_dark", bevel=0)
    for y, z, r in ((y0, z0, r0), (y1, z1, r1)): revolve_at((x, y, z), [(-.025, r), (.025, r), (.025, r * .55), (-.025, r * .55)], 18, "steel"); [g.box((x, y + r * .6 * math.cos(a) * .5, z + r * .6 * math.sin(a) * .5), (.03, r * .75, .06), "steel", (math.degrees(a), 0, 0), bevel=0) for a in (0, 2.1, 4.2)]
def revolve_at(c, prof, segs, mat): o = revolve(prof, segs, mat); o.matrix_world = Matrix.Translation(c) @ o.matrix_world; return o
def finned(c, axis, r, L, fins, mat="steel", head="steel_dark"):
    """air-cooled cylinder from c along axis"""
    n = len(g.pieces); pr = [(r * .8, 0)]
    for i in range(fins): z = L * (.12 + .72 * i / fins); pr += [(r * .8, z), (r, z + .015), (r, z + L * .035), (r * .8, z + L * .035 + .015)]
    g.lathe((0, 0, 0), pr + [(r * .8, L * .85)], mat, 14); g.lathe((0, 0, L * .85), [(r * .95, 0), (r * .98, L * .12), (r * .7, L * .24), (r * .2, L * .27)], head, 14); g.cyl((0, r * .8, L * .95), .05, .3, "cream", 6, (-60, 0, 0), bevel=0)
    M = Matrix.Translation(c) @ Vector(axis).to_track_quat("Z", "Y").to_matrix().to_4x4()
    for o in g.pieces[n:]: o.matrix_world = M @ o.matrix_world
def bars(pts, grip, r=.05, mat="steel_dark"):
    """handlebar through half its points (x >= 0), mirrored; grip = length of the rubber at the end"""
    p = [Vector(q) for q in pts]; g.tube([Vector((-q.x, q.y, q.z)) for q in p[:0:-1]] + p, r, mat, 7); d = (p[-1] - p[-2]).normalized()
    for s in (1, -1):
        m = lambda q: (s * q.x, q.y, q.z)
        g.tube([m(p[-1] - d * grip), m(p[-1] + d * .03)], r * 1.55, "rubber", 8); g.tube([m(p[-1] - d * (grip + .1) + Vector((0, -.05, -.02))), m(p[-1] - d * grip + Vector((.02, -.24, -.05))), m(p[-1] - d * .1 + Vector((0, -.26, -.07)))], .025, "steel", 4)
def bike(name, hubs, tex=1024, zoom=1.0, eye=(0, .5, 5.2)):
    V = [("front", (.0, -1, .16), zoom, None), ("rear", (.0, 1, .2), zoom, None), ("side", (1, 0, .1), zoom, None), ("threequarter", (.8, -1, .42), zoom, None), ("rear_threequarter", (-.85, 1, .5), zoom, None), ("driver", eye, None, (0, -3.4, 2.4))]
    done({"name": name, name + "Wheel": [((0, y, z), (0, 0, 0)) for y, z in hubs]}, V, {name + "Body": 2048, name + "Fork": 1024, name + "Wheel": 1024})
