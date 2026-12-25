"""Materials and builders for the building kit. y=0 is the wall's centre line, -Y outside, z=0 wall base. Used by buildings.py."""
import sys, os, math, bpy, bmesh; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import gritkit as g
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree
r = g.rng
ROOT = os.path.dirname(os.path.abspath(__file__))
CO = .5                       # clapboard exposure
BW, BH = .8, .3               # brick pitch: 15 bricks and 40 courses per 12x12 wall, so walls tile
TAN = 7 / 12; PITCH = math.atan(TAN); COS, SIN = math.cos(PITCH), math.sin(PITCH); SLOPE = 12 / COS; TSHIN = .55

# ---------------------------------------------------------------- layered materials
def _hooks(name):
    mt = g.material(name); nt = mt.node_tree; k = g.N(nt)
    hs = next(n for n in nt.nodes if n.bl_idname == "ShaderNodeHueSaturation").inputs["Color"]
    bump = next(n for n in nt.nodes if n.bl_idname == "ShaderNodeBump")
    pos = next(n for n in nt.nodes if n.bl_idname == "ShaderNodeNewGeometry").outputs["Position"]
    return nt, k, hs, bump, pos
def _over(name, nt, k, hs, bump, mask, col, rough, lift, dist=None):
    """Lay a coat (paint, plaster) over a finished kit material wherever mask is 1."""
    nt.links.new(k.mix(mask, hs.links[0].from_socket, col), hs)
    ch, bs = g._chan[name][:2]; old = bs.inputs["Roughness"].links[0].from_socket
    new = k.m("ADD", k.m("MULTIPLY", old, k.m("SUBTRACT", 1.0, mask)), k.m("MULTIPLY", mask, rough))
    nt.links.new(new, bs.inputs["Roughness"]); ch["roughness"] = new
    h = bump.inputs["Height"]; o = h.links[0].from_socket
    nt.links.new(k.m("MULTIPLY_ADD", mask, lift, k.m("MULTIPLY", o, k.m("SUBTRACT", 1.0, k.m("MULTIPLY", mask, .75)))), h)
    if dist: bump.inputs["Distance"].default_value = dist

def painted(name, c1, c2, keep=.5, wood=((112, 106, 96), (60, 55, 48))):
    """Old paint flaking off grey wood. keep: 0 bare .. 1 sound."""
    g.MATS[name] = ("wood", *wood, {}); nt, k, hs, bump, pos = _hooks(name); v = k.attr("gco")
    cell = nt.nodes.new("ShaderNodeTexVoronoi"); cell.feature = "F1"; nt.links.new(k.scale(v, (3.2, 9, 9)), cell.inputs["Vector"]); cell.inputs["Scale"].default_value = 1.0
    cv = k.n("ShaderNodeSeparateXYZ", {0: cell.outputs["Color"]})
    n1 = k.noise(k.scale(v, (.55, 1.7, 1.7)), 1.5, 9, .7); n2 = k.noise(pos, .33, 3)
    bev = next(n for n in nt.nodes if n.bl_idname == "ShaderNodeBevel").outputs[0]
    geo = next(n for n in nt.nodes if n.bl_idname == "ShaderNodeNewGeometry")
    edge = k.rng(k.m("SUBTRACT", 1.0, k.n("ShaderNodeVectorMath", {0: bev, 1: geo.outputs["Normal"]}, out="Value", operation="DOT_PRODUCT")), .01, .15)
    f = k.m("ADD", k.m("ADD", k.m("MULTIPLY", n1, .5), k.m("MULTIPLY", n2, .42)), k.m("MULTIPLY", cv, .1))
    f = k.m("ADD", f, k.m("MULTIPLY", k.m("SUBTRACT", k.attr("pid", "Fac"), .5), .1))                  # some boards held their paint better
    f = k.m("SUBTRACT", f, k.m("MULTIPLY", edge, .09)); th = .62 - .24 * keep
    mask = k.rng(f, th - .006, th + .006); rim = k.rng(f, th, th + .03)
    crk = k.rng(k.vor(k.scale(v, (2.2, 11, 11)), 1.0), .02, .06, 1, 0); crk = k.m("MULTIPLY", crk, k.rng(n1, .45, .6, .7, .1))
    p = k.mix(k.rng(k.noise(v, 1.1, 6), .35, .65), c2, c1); p = k.mix(k.m("MULTIPLY", crk, .55), p, tuple(c * .45 for c in c2))
    p = k.mix(k.m("MULTIPLY", k.rng(k.noise(k.scale(pos, (3.5, 3.5, .3)), 1.0, 6), .5, .72), .45), p, (82, 74, 60))   # run-off streaks
    p = k.mix(rim, tuple(min(255, c * 1.06) for c in c1), p)
    _over(name, nt, k, hs, bump, mask, p, .66, .55)

def bricks(name, c1, c2, w=BW, h=BH, mortar=(112, 104, 92), mo=.022):
    g.MATS[name] = ("brick", c1, c2, {}); nt, k, hs, bump, pos = _hooks(name)
    b = next(n for n in nt.nodes if n.bl_idname == "ShaderNodeTexBrick")
    for key, val in {"Brick Width": w, "Row Height": h, "Mortar Size": mo, "Mortar": g.rgb(mortar)}.items(): b.inputs[key].default_value = val
    v = k.attr("gco"); b2 = nt.nodes.new("ShaderNodeTexBrick"); off = nt.nodes.new("ShaderNodeVectorMath")             # second draw per brick: burnt and pale ones
    nt.links.new(b.inputs["Vector"].links[0].from_socket, off.inputs[0]); off.inputs[1].default_value = (w * 40, h * 20, 0); nt.links.new(off.outputs[0], b2.inputs["Vector"])
    for key, val in {"Scale": 1, "Brick Width": w, "Row Height": h, "Mortar Size": mo, "Bias": 0, "Color1": (0, 0, 0, 1), "Color2": (1, 1, 1, 1), "Mortar": (.45, .45, .45, 1)}.items(): b2.inputs[key].default_value = val
    q = b2.outputs[0]; col = k.mix(k.rng(q, .72, .95, 0, .8), hs.links[0].from_socket, tuple(c * .62 for c in c2)); col = k.mix(k.rng(q, .16, .03, 0, .5), col, tuple(min(255, c * 1.25 + 16) for c in c1))
    spall = k.m("MULTIPLY", k.rng(k.m("ADD", k.noise(v, 2.6, 8, .7), k.m("MULTIPLY", q, .06)), .6, .625), k.m("SUBTRACT", 1.0, b.outputs[1]))
    nt.links.new(k.mix(k.m("MULTIPLY", spall, .6), col, tuple(c * 1.12 + 14 for c in c1)), hs); hh = bump.inputs["Height"]; nt.links.new(k.m("SUBTRACT", hh.links[0].from_socket, k.m("MULTIPLY", spall, .45)), hh)
    soot = k.rng(k.noise(k.scale(pos, (1.6, 1.6, .22)), 1.0, 7, .65), .5, .72)
    nt.links.new(k.mix(k.m("MULTIPLY", soot, .72), hs.links[0].from_socket, (38, 32, 28)), hs)
    grime = k.rng(k.noise(v, 5, 7, .72), .5, .7); nt.links.new(k.mix(k.m("MULTIPLY", grime, .45), hs.links[0].from_socket, (52, 42, 36)), hs)
    eff = k.rng(k.noise(pos, .8, 8, .72), .56, .72); nt.links.new(k.mix(k.m("MULTIPLY", eff, .3), hs.links[0].from_socket, (164, 152, 136)), hs)
    bump.inputs["Distance"].default_value = .1
    return nt, k, hs, bump, pos

def plastered(name, wallcol, dado, base_c=((104, 76, 64), (70, 52, 45)), keep=.6, band=4.5):
    """Shop interior: two-tone painted plaster fallen off the brick."""
    nt, k, hs, bump, pos = bricks(name, *base_c); v = k.attr("gco")
    f = k.m("ADD", k.m("MULTIPLY", k.noise(pos, .24, 9, .5), .85), k.m("MULTIPLY", k.noise(v, 3, 6), .15)); th = .56 - .16 * keep
    mask = k.rng(f, th - .006, th + .006); z = k.n("ShaderNodeSeparateXYZ", {0: pos}, out=2)
    z = k.m("ADD", z, k.m("MULTIPLY", k.noise(pos, 3, 3), .06)); med = k.rng(k.noise(v, 1.4, 7, .65), .35, .65)
    c = k.mix(k.rng(z, band, band + .03), k.mix(med, tuple(x * .75 for x in dado), dado), k.mix(med, tuple(x * .78 for x in wallcol), wallcol))
    c = k.mix(k.rng(f, th + .012, th + .035, .8, 0), c, (150, 142, 124))                # raw plaster edge where the paint has gone
    c = k.mix(k.m("MULTIPLY", k.rng(k.noise(k.scale(pos, (2.6, 2.6, .25)), 1.0, 6), .5, .75), .55), c, (70, 58, 42))
    _over(name, nt, k, hs, bump, mask, c, .8, 1.3, .09)

def wallpaint(name, col, bare=(150, 142, 124), keep=.62):
    g.MATS[name] = ("stone", bare, tuple(c * .8 for c in bare), {"cracks": .9}); nt, k, hs, bump, pos = _hooks(name); v = k.attr("gco")
    f = k.m("ADD", k.m("MULTIPLY", k.noise(pos, .6, 9, .65), .7), k.m("MULTIPLY", k.noise(v, 4, 6), .3)); th = .6 - .2 * keep
    c = k.mix(k.rng(k.noise(v, .9, 7), .35, .65), tuple(x * .8 for x in col), col)
    c = k.mix(k.m("MULTIPLY", k.rng(k.noise(k.scale(pos, (1.8, 1.8, .2)), 1.0, 7), .48, .72), .6), c, (84, 66, 42))   # leaks down the wall
    _over(name, nt, k, hs, bump, k.rng(f, th - .006, th + .006), c, .82, .22)

def tabs(name, c1, c2):
    """Asphalt tabs: gco is set by shingle_strip() to (x, row), slots one stud apart."""
    g.MATS[name] = ("plain", c1, c2, {"rough": .92}); nt, k, hs, bump, pos = _hooks(name)
    b = nt.nodes.new("ShaderNodeTexBrick"); nt.links.new(k.attr("tab"), b.inputs["Vector"])
    for key, val in {"Scale": 1, "Brick Width": 1.0, "Row Height": 1.0, "Mortar Size": .022, "Mortar Smooth": .1, "Bias": 0, "Color1": (1, 1, 1, 1), "Color2": (.5, .5, .5, 1), "Mortar": (.1, .1, .1, 1)}.items(): b.inputs[key].default_value = val
    nt.links.new(k.mix(1.0, hs.links[0].from_socket, b.outputs[0], "MULTIPLY"), hs)
    grit = k.rng(k.noise(k.attr("gco"), 9, 6, .75), .52, .66); nt.links.new(k.mix(k.m("MULTIPLY", grit, .5), hs.links[0].from_socket, tuple(c * .45 for c in c2)), hs)   # granules worn off to the asphalt
    run = k.rng(k.noise(k.scale(pos, (2.2, .25, .25)), 1.0, 7, .66), .5, .7); nt.links.new(k.mix(k.m("MULTIPLY", run, .55), hs.links[0].from_socket, (34, 31, 28)), hs)
    moss = k.rng(k.noise(pos, .7, 9, .72), .55, .68); nt.links.new(k.mix(k.m("MULTIPLY", moss, .55), hs.links[0].from_socket, (62, 64, 42)), hs)
    h = bump.inputs["Height"]; nt.links.new(k.m("SUBTRACT", k.noise(k.attr("gco"), 14, 5, .75), k.m("MULTIPLY", b.outputs[1], .8)), h); bump.inputs["Distance"].default_value = .05

def lino(name):
    """Bare slab with what is left of a checkered tile floor."""
    g.MATS[name] = ("stone", (106, 102, 95), (76, 73, 68), {"cracks": 1}); nt, k, hs, bump, pos = _hooks(name); v = k.attr("gco")
    ck = k.n("ShaderNodeTexChecker", {"Vector": k.n("ShaderNodeVectorMath", {0: pos, 1: (100.0001, 100.0001, 50.5)}, operation="ADD"), "Scale": 1.0}, out=1)
    b = nt.nodes.new("ShaderNodeTexBrick"); b.offset = 0; nt.links.new(pos, b.inputs["Vector"])
    for key, val in {"Scale": 1, "Brick Width": 1.0, "Row Height": 1.0, "Mortar Size": .014, "Mortar Smooth": .1, "Bias": 0, "Color1": (0, 0, 0, 1), "Color2": (1, 1, 1, 1), "Mortar": (.5, .5, .5, 1)}.items(): b.inputs[key].default_value = val
    f = k.m("ADD", k.m("MULTIPLY", k.noise(pos, .4, 7, .6), .8), k.m("MULTIPLY", b.outputs[0], .13))
    f = k.m("ADD", f, k.m("MULTIPLY", k.noise(v, 5, 5), .06)); mask = k.m("MULTIPLY", k.rng(f, .5, .505), k.m("SUBTRACT", 1.0, b.outputs[1]))
    med = k.rng(k.noise(v, 1.6, 7, .65), .35, .65)
    c = k.mix(ck, k.mix(med, (120, 114, 96), (152, 146, 126)), k.mix(med, (46, 56, 50), (62, 74, 64)))
    c = k.mix(k.m("MULTIPLY", k.rng(k.noise(pos, 1.3, 8, .7), .45, .7), .6), c, (66, 57, 44))
    _over(name, nt, k, hs, bump, mask, c, .6, 1.0, .05)

def sign(name, png, w, h, c1, c2, ink):
    """Painted board; png is a white-on-black lettering mask covering w x h centred on x=0, z=h/2."""
    painted(name, c1, c2, .62); nt, k, hs, bump, pos = _hooks(name)
    im = nt.nodes.new("ShaderNodeTexImage"); im.image = bpy.data.images.load(png); im.image.colorspace_settings.name = "Non-Color"; im.extension = "CLIP"
    s = k.n("ShaderNodeSeparateXYZ", {0: pos}); nd = s.node
    nt.links.new(k.n("ShaderNodeCombineXYZ", {0: k.m("ADD", k.m("DIVIDE", nd.outputs[0], w), .5), 1: k.m("DIVIDE", nd.outputs[2], h)}), im.inputs["Vector"])
    v = k.attr("gco"); wear = k.rng(k.m("ADD", k.m("MULTIPLY", k.noise(k.scale(v, (.6, 2, 2)), 1.6, 9, .72), .7), k.m("MULTIPLY", k.noise(pos, .5, 3), .3)), .43, .46)
    nt.links.new(k.mix(k.m("MULTIPLY", k.m("MULTIPLY", im.outputs[0], wear), .88), hs.links[0].from_socket, ink), hs)

def materials():
    painted("siding", (164, 159, 142), (132, 127, 111), .55); painted("trim", (88, 97, 84), (64, 72, 62), .55)
    painted("trim_in", (150, 140, 118), (118, 108, 90), .62); painted("door", (92, 46, 38), (64, 34, 29), .6)
    painted("shopframe", (56, 78, 70), (40, 56, 51), .55); painted("porchpaint", (128, 128, 118), (100, 100, 92), .3)
    bricks("brickx", (104, 76, 64), (70, 52, 45)); bricks("cblock", (124, 121, 114), (96, 93, 87), 1.5, .75, (92, 88, 81), .03)
    plastered("plbrick", (146, 140, 120), (88, 94, 80)); wallpaint("plaster_in", (142, 142, 120)); tabs("tabs", (80, 75, 69), (56, 52, 49)); lino("lino")
    g.MATS.update({"lath": ("wood", (142, 122, 92), (84, 68, 50), {}), "sheath": ("wood", (92, 76, 58), (48, 39, 31), {}), "floorb": ("wood", (100, 80, 60), (56, 44, 34), {}), "knob": ("metal", (92, 78, 52), (58, 50, 38), {"rust": .45}),
        "felt": ("stone", (44, 42, 40), (30, 29, 28), {"cracks": .4}), "tar": ("stone", (62, 60, 57), (42, 41, 39), {"cracks": .8}),
        "dglass": ("plain", (74, 82, 80), (46, 52, 51), {"rough": .5}), "metaldoor": ("paint", (84, 96, 98), (62, 72, 74), {"rust": .62}), "conc": ("stone", (116, 112, 104), (82, 79, 73), {"cracks": .8})})

# ---------------------------------------------------------------- geometry helpers
def outline_box(outline, y0, y1, mat, grain="X"):
    """Extrude an (x, z) outline from y0 to y1."""
    return g.prism((0, (y0 + y1) / 2, 0), outline, y1 - y0, mat, bevel=0, grain=grain)
def rect(x0, x1, z0, z1): return [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
def bx(x0, x1, y0, y1, z0, z1, mat, bevel=0, **k): return g.box(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0), mat, bevel=bevel, **k)
def blob(cx, cz, rx, rz, n=22, j=.13):
    """Where plaster let go: a lumpy patch with a brittle, angular edge."""
    sd = r.random() * 50; out = []
    for i in range(n):
        a = (i + r.uniform(-.35, .35)) * 2 * math.pi / n; q = .95 + .4 * noise.noise((math.cos(a) * 1.3 + sd, math.sin(a) * 1.3, sd)) + r.uniform(-j, j)
        out.append((max(-5.8, min(5.8, cx + rx * q * math.cos(a))), max(.75, min(11.8, cz + rz * q * math.sin(a)))))
    return out
def punch(ob, outline, y0=-2, y1=2):
    """Cut a hole, then rebuild the texture space: the boolean leaves the cutter's own on the new corners."""
    g.cut(ob, outline_box(outline, y0, y1, ob.data.materials[0].name)); a = ob.data.attributes; o = r.uniform(-50, 50); p = .5                     # same tint on every wall, bays meet edge to edge
    for i, v in enumerate(ob.data.vertices): a["gco"].data[i].vector = v.co + Vector((o, o, o)); a["pid"].data[i].value = p
    return ob

def board(x0, x1, z0, h=CO, mat="siding", y=-.35, slope=.07, dz=(0, 0), out=(0, 0), jag=(0, 0), top=None):
    """One lapped board: bottom edge at y, leaning back by slope. jag: broken-end depth left/right. top: x limits of the top edge."""
    zt = z0 + h + .09; t0, t1 = top or (x0, x1); n = 3
    def end(xb, xt, j, sgn):                                                                   # splinters: uneven heights, long and short by turns
        if not j: return [(xb, z0), (xt, zt)]
        hs = sorted([0, 1] + [r.uniform(.08, .92) for _ in range(n - 1)]); lean = r.uniform(-.5, .5) * j
        return [(xb + sgn * (r.uniform(.45, 1.1) if i % 2 else r.uniform(-.1, .35)) * j + lean * h, z0 + (zt - z0) * h) for i, h in enumerate(hs)]
    pts = end(x1, t1, jag[1], 1) + end(x0, t0, jag[0], -1)[::-1]
    if x1 - x0 > 4: m = (x0 + x1) / 2 + r.uniform(-1, 1); pts.append((m, z0 - r.uniform(0, .025)))
    vs = []; L = max(x1 - x0, .01)
    for back in (0, .085):
        for x, z in pts:
            t = min(1, max(0, (x - x0) / L)); vs.append((x, y - out[0] * (1 - t) - out[1] * t + (z - z0) / h * slope + back, z + dz[0] * (1 - t) + dz[1] * t))
    k = len(pts); return g.mesh(vs, [tuple(range(k)), tuple(range(k, 2 * k))] + [(i, (i + 1) % k, (i + 1) % k + k, i + k) for i in range(k)], mat, bevel=0)

def siding(spans, mat="siding", rows=24, missing=(), pop=()):
    """spans(k) -> [(x0, x1, jagL, jagR)] for course k. missing: {(k, i)} courses with a gap; pop: boards hanging loose."""
    for k in range(rows):
        for x0, x1, jl, jr in spans(k):
            cuts = [x0]
            if x1 - x0 > 5.5: cuts.append(r.uniform(x0 + 1.6, x1 - 1.6))
            cuts.append(x1)
            for i, (a, b) in enumerate(zip(cuts, cuts[1:])):
                if (k, i) in missing: continue
                d = lambda x: 0 if abs(x) > 5.99 else -r.uniform(0, .035)
                dz, out = (d(a), d(b)), (r.uniform(0, .02), r.uniform(0, .02))
                if (k, i) in pop: dz, out = ((-.3, 0), (.16, 0)) if r.random() < .5 else ((0, -.34), (0, .16))
                near = [(k, i + 1) in missing, (k, i - 1) in missing]
                board(a, b, k * CO, mat=mat, dz=dz, out=out, jag=(jl or .22 * near[1], jr or .22 * near[0]))

def frame(studs, nogs=(), z1=12):
    """2x4 skeleton between sheathing and lath: plates and studs."""
    bx(-6, 6, -.15, .2, 0, .14, "wood"); bx(-6, 6, -.15, .2, z1 - .28, z1, "wood")
    for x in studs: bx(x - .07, x + .07, -.15, .2, .14, z1 - .28, "wood")
    for x0, x1, z in nogs: bx(x0, x1, -.15, .2, z - .07, z + .07, "wood")

def lath(cx, cz, rx, rz, gone=.2):
    z = cz - rz
    while z < cz + rz:
        a, b = cx - rx * r.uniform(.98, 1.1), cx + rx * r.uniform(.98, 1.1)
        if r.random() < gone: b = a + (b - a) * r.uniform(.15, .5)
        z += .24; g.box(((a + b) / 2, .225, z), (b - a, .05, .17), "lath", (0, r.uniform(-.7, .7) , 0), bevel=0)

def plaster(op=None, holes=(), y0=.25, y1=.35, mat="plaster_in"):
    p = outline_box(rect(-6, 6, 0, 12), y0, y1, mat)
    if op: punch(p, rect(op[0], op[1], op[2] - (1 if op[2] == 0 else 0), op[3]))
    for h in holes: punch(p, blob(*h))
    return p

def base_board(op=None):
    for a, b in ([(-6, op[0] - .45), (op[1] + .45, 6)] if op and op[2] == 0 else [(-6, 6)]): bx(a, b, .33, .43, 0, .55, "trim_in")

def nails(x, y, z, s=.045): g.box((x, y, z), (s * 1.6, .05, s * 1.6), "rust", (0, 45, 0), bevel=0)
def boards(items, y=-.5, mat="wood_old", nail=1.75):
    """Planks nailed across an opening: (centre x, z, length, width, tilt)."""
    for i, (x, z, L, w, a) in enumerate(items):
        yy = y - (i % 2) * .02 - .005 * i; g.plank((x, yy, z), (L, .12, w), mat, (r.uniform(-1.5, 1.5), a, r.uniform(-1, 1)), warp=.03, chip=.2, bevel=.018)
        for s in (-1, 1):
            for dz in (-.13, .13):
                d = s * (L / 2 - .3); nails(x + d * math.cos(math.radians(a)) + dz * w * .1, yy - .07, z - d * math.sin(math.radians(a)) + dz * w / .5)

def shard(pts, y, mat="dglass"): outline_box(pts, y - .02, y + .02, mat)

def casing(op, mat_o="trim", w=.5, sill=True, yo=-.35, yi=.35):
    """Outside and inside boards round an opening, plus the jamb lining."""
    x0, x1, z0, z1 = op; e = .06
    for x, s in ((x0, -1), (x1, 1)):
        g.box((x + s * (w / 2 - .02), yo - .03, (z0 + z1) / 2), (w, .17, z1 - z0 + .02), mat_o, (0, r.uniform(-.3, .3), 0), bevel=.02)
        g.box((x + s * .02, 0, (z0 + z1) / 2), (.16, yi - yo + .1, z1 - z0 + .1), "trim_in", bevel=0)
        g.box((x + s * (w / 2 - .06), yi + .03, (z0 + z1) / 2), (w - .1, .12, z1 - z0 + .02), "trim_in", bevel=.015)
    c = (x0 + x1) / 2; W = x1 - x0
    g.box((c, yo - .04, z1 + w / 2 - .04), (W + 2 * w + .1, .2, w), mat_o, (0, r.uniform(-.4, .4), 0), bevel=.02)
    g.box((c, yo - .08, z1 + w - .02), (W + 2 * w + .3, .34, .09), mat_o, (8, 0, 0), bevel=0)
    g.box((c, 0, z1 + .02), (W + .2, yi - yo + .1, .16), "trim_in", bevel=0); g.box((c, yi + .03, z1 + w / 2 - .08), (W + 2 * w - .1, .13, w - .08), "trim_in", bevel=.015)
    if sill:
        g.box((c, yo - .08, z0 - .04), (W + 2 * w + .2, .5, .16), mat_o, (7, 0, 0), bevel=.02); g.box((c, 0, z0 - .02), (W + .2, yi - yo + .1, .14), "trim_in", bevel=0)
        g.box((c, yi + .1, z0 - .02), (W + 2 * w, .34, .12), "trim_in", bevel=.02); g.box((c, yi + .03, z0 - .25), (W + 2 * w - .3, .1, .36), "trim_in", bevel=0)

def sash(x0, x1, z0, z1, y, tilt=0, glass=()):
    """Window sash with one upright bar and jagged glass left in the corners."""
    c = ((x0 + x1) / 2, (z0 + z1) / 2); w = .2
    for x in (x0 + w / 2, x1 - w / 2): g.box((x, y, c[1]), (w, .13, z1 - z0), "trim", (0, tilt, 0), bevel=0)
    for z, h in ((z0 + .13, .26), (z1 - .1, .2)): g.box((c[0], y, z), (x1 - x0, .14, h), "trim", (0, tilt, 0), bevel=0)
    g.box((c[0], y, c[1]), (.1, .11, z1 - z0), "trim", (0, tilt, 0), bevel=0)
    for pts in glass: shard([(x0 + .1 + px * (x1 - x0 - .2), z0 + .15 + pz * (z1 - z0 - .3)) for px, pz in pts], y)

GL1 = [[(0, 0), (.42, 0), (.3, .2), (.17, .16), (.1, .55), (0, .7)], [(1, 1), (.7, 1), (.82, .72), (.9, .6), (.93, .3), (1, .22)], [(.52, 1), (.66, 1), (.6, .7)]]
GL2 = [[(0, 1), (0, .35), (.12, .5), (.2, .78), (.44, .84), (.48, 1)], [(.52, 0), (1, 0), (1, .5), (.86, .3), (.76, .34), (.68, .12)], [(0, 0), (.2, 0), (.06, .22), (0, .3)]]

def window(op=(-2, 2, 3.5, 8.5), drop=.6):
    x0, x1, z0, z1 = op; m = (z0 + z1) / 2; casing(op)
    sash(x0 + .05, x1 - .05, m - .05, z1, -.12, 0, GL2); sash(x0 + .05, x1 - .05, z0 + drop, m + .1 + drop, .04, 0, GL1)

# ---------------------------------------------------------------- brick
def joint(x, row):
    """nearest vertical mortar joint of that course"""
    o = BW / 2 if row % 2 == 0 else 0; return round((x - o) / BW) * BW + o
def stepped(f, z0, z1):
    """One side of a break that follows the bond: f(z) -> rough x. Bottom to top."""
    pts = []
    for row in range(round(z0 / BH), round(z1 / BH)):
        x = joint(f((row + .5) * BH), row); x = max(-6, min(6, x))
        if pts and abs(pts[-1][0] - x) < 1e-4: pts[-1] = (x, (row + 1) * BH)
        else: pts += [(x, row * BH), (x, (row + 1) * BH)]
    return pts
def brickwall(op=None, breach=None, out_=None, in_=None, h=12):
    """Two leaves of brick. breach(inner?) -> outline cut out; out_/in_ replace the outlines."""
    a = outline_box(out_ or rect(-6, 6, 0, h), -.35, 0, "brickx"); b = outline_box(in_ or rect(-6, 6, 0, h), -.01, .35, "plbrick")
    for ob, inner in ((a, 0), (b, 1)):
        if op: punch(ob, rect(*op[:2], op[2] - (1 if op[2] == 0 else 0), op[3]))
        if breach: punch(ob, breach(inner))
    b.data.materials.append(g.material("brickx"))                                              # broken ends and leaf backs are bare brick, only the room face is plastered
    for f in b.data.polygons: f.material_index = 0 if f.normal.y > .5 else 1
def proud(n, avoid=None, y=-.35):
    """Bricks that have worked out of line, sat exactly on the bond."""
    for _ in range(n):
        row = r.randrange(3, 38); x = joint(r.uniform(-5, 4.4), row) + BW / 2; z = (row + .5) * BH
        if avoid and avoid[0] - .5 < x < avoid[1] + .5 and avoid[2] - .5 < z < avoid[3] + .9: continue
        g.box((x, y + .05, z), (BW - .06, .22, BH - .05), "brickone", (r.uniform(-3, 3), r.uniform(-2, 2), r.uniform(-5, 5)), bevel=0)
def loose(x, y, z, rot=None, half=False): g.box((x, y, z), (.42 if half else .76, .36, .26), "brickone", rot or (r.uniform(-25, 25), r.uniform(-25, 25), r.uniform(0, 180)), bevel=0, jitter=.05)
g.MATS["brickone"] = ("stone", (100, 74, 63), (68, 51, 45), {"cracks": .2})
def rubble(cx, cy, rx, ry, h, n):
    """Heap: a low mound of dust and mortar with bricks half buried in it."""
    m = 12; vs = [(cx, cy, h)]
    for k, f in ((1, .55), (2, 1.0)):
        for i in range(m): a = 2 * math.pi * i / m; q = f * r.uniform(.85, 1.1); vs.append((cx + rx * q * math.cos(a), cy + ry * q * math.sin(a), h * (.55 if k == 1 else 0) * r.uniform(.7, 1.2)))
    fs = [(0, 1 + i, 1 + (i + 1) % m) for i in range(m)] + [(1 + i, 1 + m + i, 1 + m + (i + 1) % m, 1 + (i + 1) % m) for i in range(m)] + [tuple(range(1 + m, 1 + 2 * m))]
    g.mesh(vs, fs, "conc", bevel=0, smooth=60)
    for _ in range(n):
        a, q = r.uniform(0, 6.28), r.random() ** .6; loose(cx + rx * q * math.cos(a), cy + ry * q * math.sin(a), max(.12, h * (1 - q) * .95 + .05), half=r.random() < .4)

# ---------------------------------------------------------------- roofs
def sag(x, s):
    """Swayback: rafters carry the ends of each 12-stud bay, the middle has dropped. Zero at x = +-6 so bays always meet."""
    k = max(0, s) / SLOPE; return -math.cos(math.pi * min(1, abs(x) / 12)) ** 2 * (.34 * k + .16 * math.sin(math.pi * min(1, k))) if abs(x) < 6 else 0
def on_slope(ob, y0=-6, z0=TSHIN, sg=True):
    """(x, s up the slope, t out of it) -> world"""
    for v in ob.data.vertices:
        x, s, t = ob.matrix_world @ v.co; v.co = (x, y0 + s * COS - t * SIN, z0 + s * SIN + t * COS + (sag(x, s) if sg else 0))
    ob.matrix_world.identity(); return ob
def strip(x0, x1, s0, s1, t0, t1, mat, segs=1, tb=None, sg=True, place=True):
    """Slab in slope space, split along x so it can sag. tb: thickness-top at the upper end."""
    xs = [x0 + (x1 - x0) * i / segs for i in range(segs + 1)]; vs = []; tb = t1 if tb is None else tb
    for x in xs: vs += [(x, s0, t0), (x, s0, t1), (x, s1, tb), (x, s1, t0)]
    f = [(0, 1, 2, 3), tuple(range(4 * segs, 4 * segs + 4))] + [(i * 4 + a, i * 4 + (a + 1) % 4, i * 4 + 4 + (a + 1) % 4, i * 4 + 4 + a) for i in range(segs) for a in range(4)]
    ob = g.mesh(vs, f, mat, bevel=0, smooth=25, grain="Y" if s1 - s0 > x1 - x0 else "X"); return on_slope(ob, sg=sg) if place else ob
EXPO = .56
def shingles(x0, x1, s_lo, s_hi, there, t=.1, sg=True, rows=None, place=True, seg=2.0):
    """Courses of tabs from the eave up. there(row, x) -> False where a tab is gone. Strips are cut on the tab slots."""
    n = rows or math.ceil((s_hi - s_lo) / EXPO)
    for k in range(n):
        off = .5 if k % 2 == 0 else 0; e = [x0] + [x for x in [math.ceil(x0) - 1 + off + i for i in range(int(x1 - x0) + 3)] if x0 + .01 < x < x1 - .01] + [x1]
        i = 0
        while i < len(e) - 1:
            if not there(k, (e[i] + e[i + 1]) / 2): i += 1; continue
            j = i
            while j < len(e) - 1 and there(k, (e[j] + e[j + 1]) / 2): j += 1
            s = s_lo + k * EXPO; cut0, cut1 = e[i] > x0, e[j] < x1; lift = r.uniform(0, .015)
            ob = strip(e[i], e[j], s - (r.uniform(0, .05) if cut0 or cut1 else 0), min(s + EXPO + .12, s_hi), t - .06, t + .12 + lift, "tabs", max(1, round((e[j] - e[i]) / seg)), tb=t + .02, place=False)
            a = ob.data.attributes.new("tab", "FLOAT_VECTOR", "POINT")
            for q, v in enumerate(ob.data.vertices): a.data[q].vector = (v.co.x, k + .5, 0)
            if place: on_slope(ob, sg=sg)
            i = j

# ---------------------------------------------------------------- finish
def cull(wall=False):
    """Join, then delete every face no outside viewer can see (buried in the wall): saves triangles and texture."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in g.pieces:
        if not o.data.attributes.get("tab"): o.data.attributes.new("tab", "FLOAT_VECTOR", "POINT")
        o.select_set(True)
    ob = g.pieces[0]; bpy.context.view_layer.objects.active = ob
    if len(g.pieces) > 1: bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); g.pieces[:] = [ob]
    bm = bmesh.new(); bm.from_mesh(ob.data); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); bmesh.ops.dissolve_degenerate(bm, dist=1e-4, edges=bm.edges)
    bm.faces.ensure_lookup_table(); bm.verts.index_update(); dirs = []
    for i in range(220): z = 1 - (2 * i + 1) / 220; a = i * 2.39996; q = math.sqrt(1 - z * z); dirs.append(Vector((q * math.cos(a), q * math.sin(a), z)))
    vs = [v.co[:] for v in bm.verts]; fs = [[v.index for v in f.verts] for f in bm.faces]
    if wall:                                                                                     # neighbours close the cavity at the ends, floor and roof
        X, A, B, T = 6.003, -.26, .36, 12.003
        for q in ([(X, A, 0), (X, B, 0), (X, B, T), (X, A, T)], [(-X, A, 0), (-X, B, 0), (-X, B, T), (-X, A, T)], [(-X, A, T), (X, A, T), (X, B, T), (-X, B, T)], [(-X, A, -.003), (X, A, -.003), (X, B, -.003), (-X, B, -.003)]):
            fs.append(list(range(len(vs), len(vs) + 4))); vs += q
    tree = BVHTree.FromPolygons(vs, fs)
    def seen(f, stop=False):
        n, c = f.normal, f.calc_center_median()
        if wall and (abs(c.x) > 5.98 and abs(n.x) > .7 or c.z > 11.97 and n.z > .7): return 1
        vs = [v.co for v in f.verts]
        pts = [c] + [v.lerp(c, .06) for v in vs] + [((a + b) / 2).lerp(c, .06) for a, b in zip(vs, vs[1:] + vs[:1])] + [v.lerp(c, .5) for v in vs]
        for _ in range(int(min(120 if not stop else 400, f.calc_area() * 14)) if len(vs) < 5 else 0):   # big faces may show only through a small gap
            u, w = sorted((r.random(), r.random())); t = vs[:3] if len(vs) == 3 or r.random() < .5 else [vs[0], vs[2], vs[3]]; pts.append(t[0] * u + t[1] * (w - u) + t[2] * (1 - w))
        ds = [d for d in dirs if d.dot(n) > .03]; need = .006 * len(pts) * len(ds); k = out = 0      # hairline sight lines through board joints do not count
        for p in pts:
            q = sum(tree.ray_cast(p + n * .002, d)[0] is None for d in ds); k += q > .02 * len(ds); out += q
            if stop and out > need: return 1
        return 0 if stop else k / len(pts)
    # large faces that are mostly buried (sheathing, plaster backs): dice them so the hidden part can go
    big = [f for f in bm.faces if f.calc_area() > 3 and seen(f) < .5]; ids = set(big)
    for ax in range(3):
        for q in range(-12, 13, 2):
            no = Vector([float(i == ax) for i in range(3)]); fs = [f for f in ids if f.is_valid and abs(f.normal[ax]) < .5 and min(v.co[ax] for v in f.verts) < q - .05 and max(v.co[ax] for v in f.verts) > q + .05]
            if not fs: continue
            geom = list({e for f in fs for e in f.edges}) + list({v for f in fs for v in f.verts}) + fs
            res = bmesh.ops.bisect_plane(bm, geom=geom, plane_co=no * q, plane_no=no); ids |= {f for f in res["geom"] if isinstance(f, bmesh.types.BMFace)}
            ids = {f for f in ids if f.is_valid}
    dead = [f for f in bm.faces if not seen(f, True)]
    print("culled", len(dead), "of", len(bm.faces)); bmesh.ops.delete(bm, geom=dead, context="FACES"); bm.to_mesh(ob.data); bm.free()
