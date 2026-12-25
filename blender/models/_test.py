import sys, os, math; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import gritkit as g
g.start(5)
def drum(x, m):
    p=[(.98,0),(1.0,.05),(1,.1),(.95,.14),(.95,1.0),(1.01,1.05),(1.01,1.12),(.95,1.17),(.95,2.03),(1.01,2.08),(1.01,2.15),(.95,2.2),(.95,3.06),(1,3.1),(1,3.18),(.93,3.18),(.93,3.1)]
    g.lathe((x,0,0),p,m,20,smooth=50)
drum(-4,"paint_red"); drum(-1.6,"rust"); drum(.8,"steel"); drum(-9,"paint_blue"); drum(-6.4,"paint_yellow"); drum(3.2,"gunmetal")
g.box((6.4,0,1.5),(3,1,3),"concrete",bevel=.05); g.box((9.8,0,1.5),(3,1,3),"brick",bevel=.02); g.box((13.2,0,1.5),(3,1,3),"cinder"); g.box((16.4,0,1.5),(3,1,3),"shingle",bevel=.02); g.box((19.6,0,1.5),(3,1,3),"tarp"); g.box((22.8,0,1.5),(3,1,3),"leather")
g.finish("_test",tex=2048,preview=True,views=[("a",(0,-1,.2),.33,(-5,0,1.6)),("b",(0,-1,.2),.33,(4,0,1.6)),("c",(0,-1,.2),.35,(16,0,1.5))])
