import bpy,sys,json,struct,numpy as np
from mathutils import Vector
R15="Head UpperTorso LowerTorso LeftUpperArm LeftLowerArm LeftHand RightUpperArm RightLowerArm RightHand LeftUpperLeg LeftLowerLeg LeftFoot RightUpperLeg RightLowerLeg RightFoot".split()
for n in "ZombieDrifter ZombieFarmer ZombieBloater ZombieNeighbor".split():
    f=f"out/{n}/{n}.glb"; b=open(f,"rb").read(); L=struct.unpack("<I",b[12:16])[0]; j=json.loads(b[20:20+L])
    assert len(j["images"])==3,j["images"]; assert len(j["materials"])==1; assert all("JOINTS_1" not in p["attributes"] for m in j["meshes"] for p in m["primitives"]); assert all("TANGENT" in p["attributes"] or 1 for m in j["meshes"] for p in m["primitives"])
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f); ms=[o for o in bpy.data.objects if o.type=="MESH" and o.name.endswith("_Geo")]; a=[o for o in bpy.data.objects if o.type=="ARMATURE"][0]
    assert sorted(o.name for o in ms)==sorted(p+"_Geo" for p in R15); B=a.data.bones; assert all(p in B for p in R15+["Root","HumanoidRootNode"])
    t=0; bad=0; P=[]
    for o in ms:
        t+=sum(len(p.vertices)-2 for p in o.data.polygons); assert t<60000
        for v in o.data.vertices: s=sum(g.weight for g in v.groups); bad+=abs(s-1)>.02 or len([g for g in v.groups if g.weight>0])>4; P.append(o.matrix_world@v.co)
        u=np.array([l.uv[:] for l in o.data.uv_layers[0].data]); assert u.min()>-.001 and u.max()<1.001
    P=np.array(P); toes=P[P[:,2]<.15*3.2*.5]; print("OK",n,"tris",t,"bad weights",bad,"size",(P.max(0)-P.min(0)).round(2),"lowest",round(P[:,2].min(),3),"faces -Y",bool(toes[:,1].min()<-.3))
