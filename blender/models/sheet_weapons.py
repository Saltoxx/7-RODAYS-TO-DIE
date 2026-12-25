"""All held weapons laid out on a dark workbench in one picture: out/_weapons_sheet.png. Reads the finished .blend of each model."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from weapons_kit import *
start(1, 5, .012)
FLAT = Matrix(((0, 1, 0), (0, 0, 1), (1, 0, 0)))          # upright tool lying down: handle towards the viewer, head away
GUN_ = Matrix(((0, -1, 0), (0, 0, 1), (-1, 0, 0)))        # gun on its left side, muzzle to the right
TOP = Matrix(((0, -1, 0), (1, 0, 0), (0, 0, 1)))          # standing as held, seen from above, muzzle to the right
# name: (x, y of the middle in studs, orientation, turn in degrees)
LAY = {"HuntingRifle": (2.6, 9.1, GUN_, 2), "Shotgun": (2.5, 7.75, GUN_, -2), "AssaultRifle": (2.0, 6.0, GUN_, 1), "Pistol": (4.55, 6.3, GUN_, 9), "PistolMag": (5.0, 5.4, GUN_, 60), "AssaultRifleMag": (4.2, 5.25, GUN_, -20),
       "Crossbow": (2.2, 3.55, TOP, 3), "Spear": (4.0, 1.35, FLAT, -91.5), "FireAxe": (6.4, 7.9, FLAT, 2), "Sledgehammer": (7.75, 8.0, FLAT, -3), "NailBat": (8.95, 7.95, FLAT, 3), "Crowbar": (9.95, 8.2, FLAT, -2), "WoodenClub": (10.95, 8.2, FLAT, 4), "StoneAxe": (12.1, 8.3, FLAT, -3),
       "Machete": (6.1, 4.2, FLAT, 6), "Torch": (7.2, 4.35, FLAT, -5), "HuntingKnife": (8.2, 4.6, FLAT, 8), "ClawHammer": (9.1, 4.5, FLAT, -6), "Wrench": (10.1, 4.5, FLAT, 7), "OilLantern": (11.55, 4.3, Matrix(((1, 0, 0), (0, 0, 1), (0, -1, 0))), -4), "Bow": (13.4, 6.0, FLAT, -3)}
for i in range(9): g.box((7, .2 + i * 1.32, -.15), (17.5, 1.29, .3), "wood_dark", bevel=.02, jitter=.01)
g.box((7, 5.5, -.45), (17.5, 13, .2), "wood_dark", bevel=0)      # underside: no sky through the gaps
for k in list(g._mats): g._mats[k].node_tree.nodes["MUD"].outputs[0].default_value = 0
def load(n, M, off=None):
    with bpy.data.libraries.load(os.path.join(g.OUT, n, n + ".blend")) as (a, b): b.objects = [n]
    o = b.objects[0]; bpy.context.scene.collection.objects.link(o); q = [M @ v.co for v in o.data.vertices]
    if off is None: lo, hi = [V(f(p[i] for p in q) for i in range(3)) for f in (min, max)]; off = V((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -lo.z))
    return o, off
for n, (x, y, M, a) in LAY.items():
    if not os.path.exists(os.path.join(g.OUT, n, "stats.json")): print("MISSING", n); continue
    o, off = load(n, M); turn = Matrix.Translation((x, y, .005)) @ Matrix.Rotation(R(a), 4, "Z"); o.matrix_world = turn @ Matrix.Translation(off) @ M.to_4x4()
    if n == "AssaultRifle": m, _ = load("AssaultRifleMag", M, off); m.matrix_world = o.matrix_world                       # one magazine in the gun, one beside it
    if n == "OilLantern":
        m, _ = load("OilLanternGlass", M, off); m.matrix_world = o.matrix_world; t = bpy.data.materials.new("glass"); t.use_nodes = True; b = t.node_tree.nodes["Principled BSDF"]; b.inputs["Alpha"].default_value = .22; b.inputs["Base Color"].default_value = g.rgb((150, 150, 140)); b.inputs["Roughness"].default_value = .1; m.data.materials[0] = t
s = bpy.context.scene; W = bpy.data.worlds.new("w"); s.world = W; W.use_nodes = True; W.node_tree.nodes["Background"].inputs[0].default_value = g.rgb((150, 160, 168)); W.node_tree.nodes["Background"].inputs[1].default_value = .55
l = bpy.data.lights.new("l", "AREA"); l.energy = 6500; l.size = 5; l.color = (1, .87, .7); o = bpy.data.objects.new("l", l); o.location = (-3, 13, 10); o.rotation_euler = (V((7, 5, 0)) - o.location).to_track_quat("-Z", "Y").to_euler(); s.collection.objects.link(o)
c = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(c); s.camera = c; c.data.lens = 55; c.location = (7.1, 1.6, 23.0); c.rotation_euler = (V((7.1, 5.35, 0)) - c.location).to_track_quat("-Z", "Y").to_euler()
s.render.resolution_x, s.render.resolution_y = 3200, 2200; s.cycles.samples = 96; s.cycles.use_denoising = True; s.render.filepath = os.path.join(g.OUT, "_weapons_sheet.png"); bpy.ops.render.render(write_still=True); print("DONE sheet")
