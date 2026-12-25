import sys,os; sys.path[:0]=[os.getcwd(),os.path.join(os.getcwd(),'models')]
from zrig import *
g.start(); s=bpy.context.scene
def put_(name,x,y,yaw,ps):
    with bpy.data.libraries.load(os.path.abspath(f"out/{name}/{name}.blend")) as (a,b): b.objects=[name,"Armature"]
    arm=next(o for o in b.objects if o.type=="ARMATURE")
    for o in b.objects: s.collection.objects.link(o)
    bpy.context.view_layer.update(); pose(arm,ps); arm.location=(x,y,ps.get("dz",(0,0))[0] if False else 0); arm.rotation_euler=(0,0,math.radians(yaw))
A=dict(LURCH); B={"UpperTorso":((1,0,.2),10),"Head":((.4,1,.2),16),"LeftUpperArm":((1,.4,0),-14),"LeftLowerArm":((1,0,0),-22),"RightUpperArm":((1,-.2,0),-55),"RightLowerArm":((1,0,0),-30),"LeftUpperLeg":((1,0,0),14),"LeftLowerLeg":((1,0,0),10),"RightUpperLeg":((1,0,0),-14),"RightLowerLeg":((1,0,0),12)}
C={"UpperTorso":((1,0,-.2),6),"Head":((.2,-1,.1),12),"LeftUpperArm":((1,.2,0),-30),"LeftLowerArm":((1,0,0),-35),"RightUpperArm":((1,-.3,0),-12),"RightLowerArm":((1,0,0),-18),"LeftUpperLeg":((1,0,0),-12),"LeftLowerLeg":((1,0,0),10),"RightUpperLeg":((1,0,0),10),"RightLowerLeg":((1,0,0),8)}
D={"UpperTorso":((1,.1,0),18),"Head":((-1,.4,.3),18),"LeftUpperArm":((1,.3,0),-45),"LeftLowerArm":((1,0,0),-50),"RightUpperArm":((1,-.2,0),-72),"RightLowerArm":((1,0,0),-20),"LeftUpperLeg":((1,0,0),16),"LeftLowerLeg":((1,0,0),16),"RightUpperLeg":((1,0,0),-22),"RightLowerLeg":((1,0,0),20)}
put_("ZombieDrifter",-1.2,-.6,6,A); put_("ZombieNeighbor",2.2,.2,-10,D); put_("ZombieFarmer",-4.6,2.6,16,B); put_("ZombieBloater",5.4,3.4,-14,C)
lit(); w=s.world.node_tree.nodes["Background"]; w.inputs[0].default_value=(.30,.33,.36,1); w.inputs[1].default_value=.9
for o in bpy.data.objects:
    if o.type=="LIGHT": o.data.energy*=.62 if o.data.energy>3 else 1.3
s.cycles.samples=64; shot("group",(.2,.6,2.9),(-.05,-1,.03),17,1600,900,58)
