import bpy,sys,os,math
sys.path.insert(0,os.getcwd()); import gritkit as g
from mathutils import Vector
H=os.path.abspath("base_human/h.blend")
def append(cols):
    with bpy.data.libraries.load(H) as (a,b): b.collections=[c for c in a.collections if c in cols]
    for c in b.collections: bpy.context.scene.collection.children.link(c)
if __name__=="__main__":
    g.start(); append(["Body Male - Realistic","Skeleton - Realistic","Realistic","Head (Sculpting) - Realistic"])
    bpy.context.view_layer.update()
    for n in ("GEO-body_male_realistic","GEO-body_male_realistic.eye.L","GEO-skeletion.skull","GEO-skeletion.ripcage","GEO-skeletion.leg_femur.L","GEO-skeletion.leg_tibula.L","GEO-skeletion.arm_humerus.L","GEO-skeletion.arm_radius.L","GEO-skeletion.hip","Jaw - Realistic","GEO-head_sculpting_realistic"):
        o=bpy.data.objects[n]; b=[o.matrix_world@Vector(c) for c in o.bound_box]
        print("BB",n,[round(min(p[i] for p in b),3) for i in range(3)],[round(max(p[i] for p in b),3) for i in range(3)],"scale",tuple(round(s,3) for s in o.scale))
    bo=bpy.data.objects["GEO-body_male_realistic"]; print("FS",[a.name+":"+a.domain for a in bo.data.attributes],"poly head",sum(1 for p in bo.data.polygons if (bo.matrix_world@p.center).z>1.45))
    for o in bpy.data.objects: o.hide_render = not(o.name.startswith("GEO-body_male_realistic"))
    for m in bo.modifiers: m.render_levels=3
    s=bpy.context.scene; w=bpy.data.worlds.new("w"); s.world=w; w.use_nodes=True; w.node_tree.nodes["Background"].inputs[1].default_value=.35
    l=bpy.data.lights.new("l","SUN"); l.energy=3.5; lo=bpy.data.objects.new("l",l); lo.rotation_euler=(math.radians(55),0,math.radians(40)); s.collection.objects.link(lo)
    cam=bpy.data.objects.new("c",bpy.data.cameras.new("c")); s.collection.objects.link(cam); s.camera=cam; cam.data.lens=85
    ctr=bo.matrix_world@(sum((Vector(c) for c in bo.bound_box),Vector())/8); s.cycles.samples=24; s.cycles.use_denoising=True
    def shot(n,t,d,dist,rx=700,ry=900):
        s.render.resolution_x,s.render.resolution_y=rx,ry; cam.location=t+Vector(d).normalized()*dist; cam.rotation_euler=(t-cam.location).to_track_quat("-Z","Y").to_euler(); s.render.filepath=os.path.abspath(f"out/_z/{n}.png"); bpy.ops.render.render(write_still=True)
    top=ctr+Vector((0,0,.72))
    shot("b_front",ctr,(.4,-1,.05),5); shot("b_face",top,(.45,-1,.05),1.3)
    sk=bpy.data.objects["GEO-skeletion.skull"]
    for o in bpy.data.objects:
        if o.name.startswith("GEO-skeletion"): o.hide_render=False
        if o.name.startswith("GEO-body"): o.hide_render=True
    c2=sum((bpy.data.objects["GEO-skeletion.hip"].matrix_world@Vector(c) for c in bpy.data.objects["GEO-skeletion.hip"].bound_box),Vector())/8
    shot("b_skel",Vector((c2.x,c2.y,.85)),(.4,-1,.05),5)
