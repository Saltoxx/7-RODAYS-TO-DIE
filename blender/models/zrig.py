"""Stage 4: R15 skeleton, skin weights, 15 parts, GLB in studs, pose test."""
import sys,os; sys.path[:0]=[os.getcwd(),os.path.join(os.getcwd(),'models')]
from zpaint import *
from mathutils import Quaternion
SIDES=("Left","Right"); PARTS=["Head","UpperTorso","LowerTorso"]+[s+p for s in SIDES for p in ("UpperArm","LowerArm","Hand","UpperLeg","LowerLeg","Foot")]
def rig(name):
    s=bpy.context.scene; J={k:Vector(v) for k,v in json.loads(s["J"]).items()}; O=bpy.data.objects; ws=O["wsrc"]
    for i,sd in enumerate(SIDES): x=1 if i==0 else -1; J[sd+"UpperArm"]=Vector((x*.163,.012,1.352)); J[sd+"UpperLeg"]=Vector((x*.09,.0,.868))
    J.update(Root=Vector((0,0,0)),HumanoidRootNode=Vector((0,0,.93)),LowerTorso=Vector((0,0,.93)),UpperTorso=Vector((0,.005,1.06)),Head=Vector((0,.012,1.425)))
    WP=get(ws.data); WT=tget(ws.data); k0=KDTree(len(WT)); [k0.insert(p,i) for i,p in enumerate(WT)]; k0.balance()
    for b in ["Head","UpperTorso","LowerTorso","HumanoidRootNode"]+[sd+q for sd in SIDES for q in ("UpperArm","UpperLeg")]: i=[a[1] for a in k0.find_n(J[b],160)]; q=(WP-WT)[i].mean(0); q[1]*=.4; J[b]=J[b]+Vector(q)   # other builds: joints move with the flesh around them
    par={"HumanoidRootNode":"Root","LowerTorso":"HumanoidRootNode","UpperTorso":"LowerTorso","Head":"UpperTorso"}
    for sd in SIDES: par.update({sd+"UpperArm":"UpperTorso",sd+"LowerArm":sd+"UpperArm",sd+"Hand":sd+"LowerArm",sd+"UpperLeg":"LowerTorso",sd+"LowerLeg":sd+"UpperLeg",sd+"Foot":sd+"LowerLeg"})
    ends={sd+a:sd+b for sd in SIDES for a,b in (("UpperArm","LowerArm"),("LowerArm","Hand"),("UpperLeg","LowerLeg"),("LowerLeg","Foot"))}; ends.update(LowerTorso="UpperTorso",UpperTorso="Head")
    def arm(nm,true):
        a=bpy.data.objects.new(nm,bpy.data.armatures.new(nm)); s.collection.objects.link(a); only(a); bpy.ops.object.mode_set(mode="EDIT")
        for b in ["Root","HumanoidRootNode"]+[p for p in ("LowerTorso","UpperTorso","Head")]+[sd+p for sd in SIDES for p in ("UpperArm","LowerArm","Hand","UpperLeg","LowerLeg","Foot")]:
            e=a.data.edit_bones.new(b); h=J[b]; e.head=h
            if true:   # bones that follow the limbs, only used to work out the skinning
                e.tail=J[ends[b]] if b in ends else h+(Vector((0,-.01,.22)) if b=="Head" else (h-J[b.replace("Hand","LowerArm")])*.75 if "Hand" in b else Vector((.05 if h.x>0 else -.05,-.12,-.045)) if "Foot" in b else Vector((0,0,.05))); e.use_deform=b not in("Root","HumanoidRootNode")
            else:      # Roblox joint frames: upright, arms carry the A-pose angle
                q=Quaternion()
                if "Arm" in b or "Hand" in b: sd="Left" if b[0]=="L" else "Right"; q=Vector((0,0,1)).rotation_difference(J[sd+"UpperArm"]-J[sd+"LowerArm"])
                e.tail=h+q@Vector((0,0,.06)); m=(q@Quaternion((1,0,0),math.pi/2)).to_matrix().to_4x4(); m.translation=h; e.matrix=m
            if b in par: e.parent=a.data.edit_bones[par[b]]
        bpy.ops.object.mode_set(mode="OBJECT"); return a
    ta=arm("tmp",True); only(ws,ta); bpy.ops.object.parent_set(type="ARMATURE_AUTO"); names=[v.name for v in ws.vertex_groups]; W=np.zeros((len(ws.data.vertices),len(PARTS)))
    for v in ws.data.vertices:
        for e in v.groups:
            if names[e.group] in PARTS: W[v.index,PARTS.index(names[e.group])]=e.weight
    print("unweighted",int((W.sum(1)<1e-4).sum()),"of",len(W)); ok=np.where(W.sum(1)>1e-4)[0]; kd=KDTree(len(ok)); [kd.insert(WP[i],int(i)) for i in ok]; kd.balance()
    S=Smooth(ws.data); W=S(W,3); lows=[o for o in O if o.type=="MESH" and o is not ws]; a=arm("Armature",False)
    for o in lows:
        P=get(o.data); Q=tget(o.data); o.vertex_groups.clear(); vg=[o.vertex_groups.new(name=p) for p in PARTS]
        for i,p in enumerate(P):
            if o.name.startswith(("teeth","eye")): w=np.eye(len(PARTS))[0]
            else:
                nb=kd.find_n(p,5); k=np.array([1/(d+.003) for _,_,d in nb]); w=(W[[j for _,j,_ in nb]]*k[:,None]).sum(0)
                if Q[i][2]>1.47 and abs(p[0])<.12: w=np.eye(len(PARTS))[0]
            t=np.argsort(w)[-4:]; w2=np.zeros_like(w); w2[t]=w[t]; w2[w2<.02]=0; w2/=w2.sum()
            for j in np.nonzero(w2)[0]: vg[j].add([i],float(w2[j]),"REPLACE")
    only(*[o for o in lows if o.name!="low"],O["low"]); bpy.ops.object.join(); ob=O["low"]; ob.name=ob.data.name=name; bpy.data.objects.remove(ws); bpy.data.objects.remove(ta)
    for at in list(ob.data.attributes):
        if at.name in("wound","rim","jawW","bag","head","handm","orig_z","blood","low","worn","seam","edge","plaid","ao","gaze","sole","gum","lowt","T","socket","lips","mouthd","scalp","bony","hs","hid","hu",".sculpt_mask"): ob.data.attributes.remove(at)
    k=STUD; ob.data.transform(Matrix.Scale(k,4)); only(a); bpy.ops.object.mode_set(mode="EDIT")
    for e in a.data.edit_bones: h,t=e.head*k,e.tail*k; r=e.roll; e.head=h; e.tail=t; e.roll=r
    bpy.ops.object.mode_set(mode="OBJECT"); ob.parent=a; m=ob.modifiers.new("Armature","ARMATURE"); m.object=a; return a,ob
def split(a,ob):
    me=ob.data; me.normals_split_custom_set([tuple(n.vector) for n in me.corner_normals]); W=np.zeros((len(me.vertices),len(PARTS)))
    for v in me.vertices:
        for e in v.groups: W[v.index,PARTS.index(ob.vertex_groups[e.group].name)]=e.weight
    own=np.array([W[list(p.vertices)].sum(0).argmax() for p in me.polygons]); out=[]
    for i,p in enumerate(PARTS):
        o=ob.copy(); o.data=me.copy(); o.name=o.data.name=p+"_Geo"; bpy.context.scene.collection.objects.link(o); only(o); d=o.data; d.vertices.foreach_set("select",[False]*len(d.vertices)); d.edges.foreach_set("select",[False]*len(d.edges)); d.polygons.foreach_set("select",(own!=i).tolist())
        bpy.context.tool_settings.mesh_select_mode=(False,False,True); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.delete(type="FACE"); bpy.ops.object.mode_set(mode="OBJECT"); assert len(d.polygons),p; out.append(o)
    return out
def pose(a,rots):
    for b in a.pose.bones: b.rotation_mode="QUATERNION"; b.rotation_quaternion=(1,0,0,0)
    for n,(ax,deg) in rots.items():
        b=a.pose.bones[n]; q=Quaternion(Vector(ax),math.radians(deg)); r=b.bone.matrix_local.to_quaternion(); b.rotation_quaternion=r.inverted()@q@r
    bpy.context.view_layer.update()
LURCH={"UpperTorso":((1,0,0),14),"LowerTorso":((1,0,0),6),"Head":((.8,.3,.5),-14),"LeftUpperArm":((1,.25,0),-68),"LeftLowerArm":((1,0,0),-24),"LeftHand":((1,0,0),20),"RightUpperArm":((1,-.2,0),-38),"RightLowerArm":((1,0,0),-48),"LeftUpperLeg":((1,0,0),-30),"LeftLowerLeg":((1,0,0),26),"RightUpperLeg":((1,0,0),20),"RightLowerLeg":((1,0,0),24),"RightFoot":((1,0,0),18)}
def lit():
    s=bpy.context.scene; s.world=bpy.data.worlds.new("w"); s.world.use_nodes=True; b=s.world.node_tree.nodes["Background"]; b.inputs[0].default_value=(.36,.40,.44,1); b.inputs[1].default_value=.75
    for o in list(bpy.data.objects):
        if o.type in("LIGHT","CAMERA"): bpy.data.objects.remove(o)
    for rot,en,c in (((55,0,38),4.6,(1,.87,.70)),((68,0,-125),1.6,(.62,.76,1))): l=bpy.data.lights.new("l","SUN"); l.energy=en; l.color=c; l.angle=.04; o=bpy.data.objects.new("l",l); o.rotation_euler=[math.radians(v) for v in rot]; s.collection.objects.link(o)
    bpy.ops.mesh.primitive_plane_add(size=300); f=bpy.context.object; f.name="FLOOR"; m=bpy.data.materials.new("floor"); m.use_nodes=True; f.data.materials.append(m); n=g.N(m.node_tree); p=m.node_tree.nodes.new("ShaderNodeNewGeometry").outputs["Position"]; bs=m.node_tree.nodes["Principled BSDF"]; m.node_tree.links.new(n.mix(n.rng(n.noise(p,.6,9,.7),.35,.65),(52,46,36),(84,76,60)),bs.inputs["Base Color"]); bs.inputs["Roughness"].default_value=1
    c=bpy.data.objects.new("cam",bpy.data.cameras.new("cam")); s.collection.objects.link(c); s.camera=c; s.cycles.samples=40; s.cycles.use_denoising=True
if __name__=="__main__":
    name=sys.argv[sys.argv.index("--")+1]; d=os.path.abspath(f"out/{name}"); bpy.ops.wm.open_mainfile(filepath=f"{d}/{name}_bake.blend"); gpu(); a,ob=rig(name); parts=split(a,ob); tot=sum(g._tris(o.data) for o in parts); assert tot==g._tris(ob.data)
    only(*parts,a); bpy.ops.export_scene.gltf(filepath=f"{d}/{name}.glb",export_format="GLB",use_selection=True,export_yup=True,export_skins=True,export_animations=False,export_all_influences=False,export_image_format="AUTO")
    P=get(ob.data); st={"name":name,"tris":tot,"parts":{o.name:g._tris(o.data) for o in parts},"height_studs":round(float(P[:,2].max()-P[:,2].min()),2),"glb_mb":round(os.path.getsize(f"{d}/{name}.glb")/1e6,1)}; json.dump(st,open(f"{d}/stats.json","w"),indent=1); print("RIG",json.dumps(st))
    for o in parts: bpy.data.objects.remove(o)
    lit(); ob.data["zname"]=name; bpy.ops.wm.save_as_mainfile(filepath=f"{d}/{name}.blend",compress=True)
    shot(name+"_stand",(0,0,2.75),(.4,-1,.06),15,640,1000); pose(a,LURCH); shot(name+"_lurch",(0,-.4,2.6),(.75,-1,.08),15,800,1000); shot(name+"_lurchb",(0,-.4,2.6),(-1,.35,.12),15,800,1000); shot(name+"_face",(0,-.75,4.7),(.35,-1,-.02),4.2,900,1000)
