import sys,os; sys.path[:0]=[os.getcwd(),os.path.join(os.getcwd(),'models')]
from zrig import *
name=sys.argv[sys.argv.index("--")+1]; bpy.ops.wm.open_mainfile(filepath=os.path.abspath(f"out/{name}/{name}.blend")); gpu(); bpy.context.scene.cycles.samples=24
H=(0,-.15,4.85)
bpy.data.objects["FLOOR"].hide_render=True
shot("k0",H,(-.7,-1,0),4,600,600); shot("k1",(0,-.2,4.7),(.35,-1,-.75),4,600,600); shot("k2",(0,-.2,4.7),(-.8,-.6,-.6),4,600,600); shot("k3",(-.3,-.1,3.7),(-.8,-1,.1),5,600,600)
shot("k4",(1.2,-.2,2.6),(1,-.6,.3),4,600,600); shot("k5",(.55,-.1,.35),(.8,-1,.35),4.4,600,600); shot("k6",(0,0,4.6),(-.3,1,.2),5,600,600); shot("k7",(-.6,-.1,.3),(-.8,-1,.4),4,600,600)
