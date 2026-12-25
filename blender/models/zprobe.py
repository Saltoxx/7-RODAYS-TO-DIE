import bpy,sys,os,math,numpy as np
sys.path[:0]=[os.getcwd(),os.path.join(os.getcwd(),"models")]; import gritkit as g
from zlook import append
from mathutils import Vector
g.start(); append(["Body Male - Realistic","Skeleton - Realistic","Realistic"]); bpy.context.view_layer.update()
bo=bpy.data.objects["GEO-body_male_realistic"]; me=bo.data
co=np.empty(len(me.vertices)*3,"f"); me.vertices.foreach_get("co",co); M=np.array(bo.matrix_world); co=co.reshape(-1,3)@M[:3,:3].T+M[:3,3]; co[:,0]+=2.2645
fs=np.empty(len(me.polygons),"i"); me.attributes[".sculpt_face_set"].data.foreach_get("value",fs)
pc=np.array([co[list(p.vertices)].mean(0) for p in me.polygons])
for k in np.unique(fs):
    q=pc[fs==k]; print("SET",k,len(q),"min",q.min(0).round(3),"max",q.max(0).round(3))
# mouth: vertices close to the midline, front of head
q=co[(abs(co[:,0])<.004)&(co[:,2]>1.40)&(co[:,1]<-.03)]; q=q[np.argsort(q[:,2])]; print("MID",[(round(float(a[1]),4),round(float(a[2]),4)) for a in q])
uv=me.uv_layers[0].data; u=np.empty(len(uv)*2,"f"); uv.foreach_get("uv",u); print("UV",u.reshape(-1,2).min(0),u.reshape(-1,2).max(0))
j=bpy.data.objects["Jaw - Realistic"]; f=np.empty(len(j.data.polygons),"i"); j.data.attributes[".sculpt_face_set"].data.foreach_get("value",f); print("JAW sets",dict(zip(*np.unique(f,return_counts=True))))
# overlay
sk=[o for o in bpy.data.objects if o.name.startswith("GEO-skeletion")]
e=bpy.data.objects.new("E",None); bpy.context.scene.collection.objects.link(e)
S=.953; e.matrix_world.identity()
for o in sk: 
    mw=o.matrix_world.copy(); o.parent=None
    from mathutils import Matrix
    o.matrix_world=Matrix.Translation((-2.2645,0,0))@Matrix.Scale(S,4)@Matrix.Translation((7.4105,0,0))@mw
for o in bpy.data.objects: o.hide_render=not(o in sk or o is bo or ".eye" in o.name and "male_realistic" in o.name and "fe" not in o.name)
m=bpy.data.materials.new("x"); m.use_nodes=True; nt=m.node_tree; b=nt.nodes["Principled BSDF"]; b.inputs["Alpha"].default_value=.25; b.inputs["Base Color"].default_value=(.1,.4,1,1); me.materials.clear(); me.materials.append(m)
for x in bo.modifiers: x.render_levels=1
s=bpy.context.scene; w=bpy.data.worlds.new("w"); s.world=w; w.use_nodes=True; w.node_tree.nodes["Background"].inputs[1].default_value=1.2
cam=bpy.data.objects.new("c",bpy.data.cameras.new("c")); s.collection.objects.link(cam); s.camera=cam; cam.data.type="ORTHO"; s.cycles.samples=16; s.cycles.use_denoising=True; s.cycles.transparent_max_bounces=16
for n,t,d,sc,rx,ry in (("o_f",(0,0,.85),(0,-1,0),1.8,800,1200),("o_s",(0,0,.85),(1,0,0),1.8,500,1200),("o_h",(0,0,1.57),(1,0,0),.33,700,1200)):
    t=Vector(t)+Vector((-2.2645,0,0)); cam.data.ortho_scale=sc; s.render.resolution_x,s.render.resolution_y=rx,ry; cam.location=t+Vector(d)*4; cam.rotation_euler=(-Vector(d)).to_track_quat("-Z","Y").to_euler(); s.render.filepath=os.path.abspath(f"out/_z/{n}.png"); bpy.ops.render.render(write_still=True)
