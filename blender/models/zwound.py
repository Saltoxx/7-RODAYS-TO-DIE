import sys,os; sys.path[:0]=[os.getcwd(),os.path.join(os.getcwd(),'models')]
from zpaint import *
bpy.ops.wm.open_mainfile(filepath=os.path.abspath("out/_z/ZombieDrifter_3.blend")); gpu(); O=bpy.data.objects
b=O["body"].data; P=get(b); w=rattr(b,"wound"); print("WOUND",P[(w>.5)&(P[:,2]<1.3)&(P[:,2]>1.05)].mean(0).round(3)); r=get(O["bone_ripcage"].data); print("RIBS",r.min(0).round(3),r.max(0).round(3))
for n in ("top_hi","legs_hi"): O[n].hide_render=True
studio(3.6); shot("h_wound",(-.105,-.08,1.17),(-.6,-1,.1),1.1,700,700)
O["bone_ripcage"].hide_render=True; shot("h_wound2",(-.105,-.08,1.17),(-.6,-1,.1),1.1,700,700)
