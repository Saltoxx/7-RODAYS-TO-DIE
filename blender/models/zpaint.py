"""Stage 3: paint, low mesh, bake, rig, export. out/<name>/<name>.glb + maps + renders. Metres until the export (x3.2 studs)."""
import sys,os; sys.path[:0]=[os.getcwd(),os.path.join(os.getcwd(),'models')]
from zbody import *
import bmesh
STUD=3.2
def gpu():
    p=bpy.context.preferences.addons["cycles"].preferences; p.compute_device_type="OPTIX"; p.get_devices(); [setattr(d,"use",d.type=="OPTIX") for d in p.devices]; bpy.context.scene.cycles.device="GPU"
def T_(c,k): return tuple(min(255,a*k) for a in c)
class Mat:
    def __init__(s,name,vscale=STUD):
        s.mt=bpy.data.materials.new(name); s.mt.use_nodes=True; s.nt=s.mt.node_tree; s.nt.nodes.clear(); s.g=g.N(s.nt); geo=s.nt.nodes.new("ShaderNodeNewGeometry"); s.pos=geo.outputs["Position"]; s.v=s.g.scale(s.pos,(vscale,)*3); s.ao=s.g.attr("ao","Fac")
    def f(s,n): return s.g.attr(n,"Fac")
    def end(s,col,rough,height,dist,aok=.75):
        gg=s.g; nt=s.nt; col=gg.mix(gg.m("MULTIPLY",gg.rng(s.ao,.25,.95,1,0),aok),col,(24,18,14))
        bs=nt.nodes.new("ShaderNodeBsdfPrincipled"); out=nt.nodes.new("ShaderNodeOutputMaterial"); em=nt.nodes.new("ShaderNodeEmission")
        nt.links.new(gg.n("ShaderNodeBump",{"Height":height,"Distance":dist,"Strength":1.0}),bs.inputs["Normal"]); nt.links.new(col,bs.inputs["Base Color"])
        if not isinstance(rough,bpy.types.NodeSocket): rough=gg.m("ADD",rough,0.0)
        nt.links.new(rough,bs.inputs["Roughness"]); nt.links.new(bs.outputs[0],out.inputs[0]); s.ch={"color":col,"roughness":rough}; s.bs,s.em,s.out=bs,em,out; return s
    def to(s,ch):
        if ch=="normal": s.nt.links.new(s.bs.outputs[0],s.out.inputs[0])
        else: s.nt.links.new(s.ch[ch],s.em.inputs[0]); s.nt.links.new(s.em.outputs[0],s.out.inputs[0])
def blood(M,col,rough,th=0.0,k=.92):
    """old blood: a brown soak, dark dried crust with a hard edge, thin runs below it, specks around it"""
    g_=M.g; b=M.f("blood"); run=g_.noise(g_.scale(M.v,(13,13,.7)),1,5,.6); spl=g_.noise(M.v,4.2,9,.76); fine=g_.noise(M.v,19,6,.75)
    f=g_.m("ADD",b,g_.m("ADD",g_.m("MULTIPLY",g_.m("SUBTRACT",run,.5),.95),g_.m("ADD",g_.m("MULTIPLY",g_.m("SUBTRACT",spl,.5),1.5),g_.m("MULTIPLY",g_.m("SUBTRACT",fine,.5),.55))))
    m=g_.rng(f,.56+th,.63+th); core=g_.rng(f,.62,1.05); c=g_.mix(core,(52,22,16),(23,10,8)); c=g_.mix(g_.rng(fine,.48,.66,0,.8),c,(37,22,16)); c=g_.mix(g_.rng(spl,.54,.66,0,.5),c,(66,19,14))
    col=g_.mix(g_.rng(f,.38+th,.6+th,0,.5),col,(78,52,38)); col=g_.mix(g_.m("MULTIPLY",m,k),col,c); return col,g_.n("ShaderNodeMix",{0:g_.m("MULTIPLY",m,.8),2:rough,3:g_.rng(core,0,1,.7,.42)}),m
def mud(M,col,lvl=.55,c=(66,54,40)):
    g_=M.g; f=g_.m("ADD",M.f("low"),g_.m("MULTIPLY",g_.m("SUBTRACT",g_.noise(M.v,1.9,8,.7),.5),1.5)); return g_.mix(g_.rng(f,.42,.85,0,lvl+.2),col,c)
def skin(sp):
    M=Mat("skin"); g_=M.g; v=M.v; c=sp.get("skin",((122,121,105),(78,84,70),(120,104,74),(70,50,58))); F=M.f
    col=g_.mix(g_.rng(g_.noise(v,1.7,7,.66,.4),.38,.62),c[0],c[1]); col=g_.mix(g_.rng(g_.noise(v,1.1,6,.6,.8),.5,.66,0,.6),col,c[2]); liv=g_.rng(g_.noise(v,2.3,9,.72,.6),.49,.63,0,.75); col=g_.mix(liv,col,c[3])
    col=g_.mix(g_.rng(g_.noise(v,6,9,.78),.52,.64,0,.8),col,(56,46,36)); col=g_.mix(g_.rng(g_.noise(v,3.1,9,.78,.5),.57,.63,0,.7),col,(70,40,36)); col=g_.mix(g_.rng(g_.noise(v,26,5,.75),.42,.6,0,.35),col,(78,66,54))
    wv=g_.n("ShaderNodeVectorMath",{0:v,1:g_.scale(g_.n("ShaderNodeTexNoise",{"Vector":v,"Scale":2.2,"Detail":4.0},out="Color"),(.55,)*3)},operation="ADD")
    vn=g_.m("MAXIMUM",g_.rng(g_.vor(wv,2.1),.0,.035,1,0),g_.m("MULTIPLY",g_.rng(g_.vor(wv,5.2),0,.05,1,0),.6)); vn=g_.m("MULTIPLY",vn,g_.rng(g_.noise(v,1.4,3),.44,.58)); col=g_.mix(g_.m("MULTIPLY",vn,.78),col,(46,44,54))
    col=g_.mix(g_.m("MULTIPLY",F("bony"),.38),col,(168,152,122)); col=g_.mix(g_.m("MULTIPLY",F("socket"),.92),col,(38,22,25)); col=g_.mix(g_.m("MULTIPLY",F("lips"),.88),col,(44,24,23)); col=g_.mix(F("bag"),col,(44,12,12))
    pat=g_.m("MULTIPLY",F("scalp"),g_.rng(g_.noise(v,2.0,6,.7),.4,.52)); stub=g_.rng(g_.noise(g_.scale(v,(1,1,.6)),120,2,.5),.4,.6,.35,1); col=g_.mix(g_.m("MULTIPLY",g_.m("MULTIPLY",stub,pat),sp.get("stubble",.8)),col,(44,37,31))
    h=F("handm"); col=g_.mix(g_.m("MULTIPLY",h,g_.rng(g_.noise(v,4,7,.7),.35,.6,.2,.8)),col,(52,40,33)); col=mud(M,col)
    w=F("wound"); r=F("rim"); fib=g_.noise(g_.scale(v,(16,16,4)),1,6,.7); fl=g_.mix(g_.rng(fib,.38,.62),(34,9,9),(86,27,21)); fl=g_.mix(g_.rng(g_.noise(v,14,4),.58,.68,0,.7),fl,(112,84,56))
    col=g_.mix(g_.m("MULTIPLY",g_.m("MAXIMUM",r,g_.m("MULTIPLY",w,.0)),.8),col,(78,30,34)); col=g_.mix(w,col,fl)
    rough=g_.rng(g_.noise(v,9,6),.3,.7,.5,.78); rough=g_.n("ShaderNodeMix",{0:g_.m("MAXIMUM",w,g_.m("MULTIPLY",F("bag"),.9)),2:rough,3:.3}); col,rough,m=blood(M,col,rough)
    ht=g_.m("ADD",g_.m("MULTIPLY",g_.noise(v,46,4,.6),.35),g_.m("ADD",g_.m("MULTIPLY",g_.noise(v,14,6,.7),.7),g_.m("ADD",g_.m("MULTIPLY",vn,.45),g_.m("MULTIPLY",g_.m("MULTIPLY",w,fib),2.2)))); ht=g_.m("ADD",ht,g_.m("MULTIPLY",m,.2)); return M.end(col,rough,ht,.0022,g_.m('SUBTRACT',.75,g_.m('MULTIPLY',w,.4)))
def cloth(kind,sp):
    M=Mat(kind); g_=M.g; v=M.v; F=M.f; e=F("edge")
    big=g_.noise(v,1.5,7,.7); med=g_.noise(v,5,7,.7); wr=g_.noise(g_.scale(v,(1.6,1.6,.7)),2.2,5,.6,1.2)
    if kind=="jeans":
        c1,c2,cw=sp.get("c",((58,68,84),(32,39,52),(112,116,118))); d=g_.n("ShaderNodeTexWave",{"Vector":v,"Scale":26.0,"Distortion":.4},bands_direction="DIAGONAL"); weave=d
        col=g_.mix(g_.rng(big,.36,.64),c1,c2); col=g_.mix(g_.m("MULTIPLY",F("worn"),g_.rng(med,.3,.62,.25,.8)),col,cw); col=g_.mix(g_.m("MULTIPLY",g_.rng(wr,.52,.66),.35),col,cw); col=g_.mix(g_.m("MULTIPLY",F("seam"),.55),col,T_(c2,.55)); fr=(150,150,142)
    elif kind=="flannel":
        c1,c2,cw=sp["c"]; P=M.nt.nodes.new("ShaderNodeSeparateXYZ"); M.nt.links.new(g_.attr("plaid"),P.inputs[0])
        def band(s,f,w): return g_.rng(g_.m("ABSOLUTE",g_.m("SUBTRACT",g_.m("FRACT",g_.m("MULTIPLY",s,f)),.5)),w,w+.03,1,0)
        a=band(P.outputs[0],1.9,.2); b=band(P.outputs[1],1.9,.2); a2=band(P.outputs[0],3.8,.05); b2=band(P.outputs[1],3.8,.05); col=g_.mix(g_.m("MULTIPLY",g_.m("ADD",a,b),.46),c1,c2); col=g_.mix(g_.m("MULTIPLY",g_.m("MAXIMUM",a2,b2),.32),col,cw); weave=g_.n("ShaderNodeTexWave",{"Vector":v,"Scale":24.0,"Distortion":.4},bands_direction="DIAGONAL"); col=g_.mix(g_.rng(big,.4,.68,0,.5),col,T_(c2,.8)); col=g_.mix(g_.m("MULTIPLY",F("seam"),.5),col,T_(c2,.5)); fr=T_(c1,1.35)
    else:
        c1,c2,cw=sp.get("c",((138,129,110),(100,90,72),(84,68,46))); weave=g_.m("MULTIPLY",g_.m("ADD",g_.n("ShaderNodeTexWave",{"Vector":v,"Scale":22.0,"Distortion":.5}),g_.n("ShaderNodeTexWave",{"Vector":v,"Scale":22.0,"Distortion":.5},bands_direction="Z")),.5)
        col=g_.mix(g_.rng(big,.36,.62),c1,c2); col=g_.mix(g_.rng(g_.noise(v,2.4,8,.72,.8),.52,.64,0,.75),col,cw); col=g_.mix(g_.m("MULTIPLY",F("seam"),.45),col,T_(c2,.55)); fr=T_(c1,1.1)
    col=g_.mix(g_.m("MULTIPLY",weave,.09),col,T_(c2,.5)); col=g_.mix(g_.rng(med,.52,.72,0,.55),col,(58,50,39)); col=g_.mix(g_.m("MULTIPLY",g_.rng(wr,.3,.44,1,0),.4),col,T_(c2,.55))
    fz=g_.m("ADD",e,g_.m("MULTIPLY",g_.m("SUBTRACT",g_.noise(g_.scale(v,(9,9,3)),1,5,.7),.5),.03)); col=g_.mix(g_.rng(fz,.002,.02,.75,0),col,(48,40,31)); col=g_.mix(g_.m("MULTIPLY",g_.rng(fz,.0,.006,1,0),g_.rng(g_.noise(v,30,3),.45,.55,0,.8)),col,fr)
    col=mud(M,col,.6); rough=g_.rng(med,.3,.7,.82,.95); col,rough,m=blood(M,col,rough,sp.get("clean",0),.88)
    ht=g_.m("ADD",g_.m("MULTIPLY",weave,.06),g_.m("ADD",g_.m("MULTIPLY",wr,2.2),g_.m("ADD",g_.m("MULTIPLY",g_.noise(v,12,5,.65),.5),g_.m("MULTIPLY",F("seam"),.8)))); return M.end(col,rough,ht,.0032,.85)
def plain(name,c1,c2,ro,sole=False):
    M=Mat(name); g_=M.g; v=M.v; med=g_.noise(v,6,7,.7); wv=g_.n('ShaderNodeVectorMath',{0:v,1:g_.scale(g_.n('ShaderNodeTexNoise',{'Vector':v,'Scale':5.0,'Detail':5.0},out='Color'),(.6,)*3)},operation='ADD'); cr=g_.vor(g_.scale(wv,(1,1,2.2)),5); col=g_.mix(g_.rng(med,.35,.65),c1,c2); col=g_.mix(g_.rng(g_.noise(v,16,6,.75),.52,.66,0,.6),col,T_(c1,1.7)); col=g_.mix(g_.rng(cr,0,.03,.22,0),col,T_(c2,.5))
    if sole: col=g_.mix(M.f("sole"),col,(34,31,28))
    col=mud(M,col,.2,(72,60,45)); return M.end(col,g_.rng(med,.3,.7,ro-.1,ro+.18),g_.m("ADD",med,g_.m("MULTIPLY",g_.rng(cr,0,.05),.13)),.002,.85)
def teethm():
    M=Mat("teeth"); g_=M.g; v=M.v; col=g_.mix(g_.rng(g_.noise(v,14,5,.7),.36,.62),(168,146,98),(110,84,50)); col=g_.mix(g_.rng(g_.noise(v,34,4),.55,.66,0,.85),col,(52,34,22)); col=g_.mix(M.f("gum"),col,g_.mix(g_.noise(v,18,3),(96,34,34),(46,16,18))); col=g_.mix(g_.rng(g_.noise(v,9,5,.7),.5,.6,0,.7),col,(66,14,12)); return M.end(col,.34,g_.noise(v,30,4),.0008,.95)
def eyem():
    M=Mat("eye"); g_=M.g; v=M.v; a=M.f("gaze"); col=g_.mix(g_.rng(g_.noise(v,18,5),.35,.65),(186,174,148),(150,124,98)); col=g_.mix(g_.rng(g_.vor(v,22),0,.05,.55,0),col,(124,44,36)); ir=g_.mix(g_.rng(a,.12,.5),(166,170,162),(112,124,122)); ir=g_.mix(g_.rng(a,.4,.52),ir,(56,60,58)); ir=g_.mix(g_.rng(a,.12,.17,1,0),ir,(84,88,86)); col=g_.mix(g_.rng(a,.5,.56,1,0),col,ir); return M.end(col,.16,g_.noise(v,8,2),.0001,.8)
def bonem():
    M=Mat("bone"); g_=M.g; v=M.v; col=g_.mix(g_.rng(g_.noise(v,8,6,.7),.35,.65),(186,166,126),(138,104,72)); col=g_.mix(g_.rng(g_.noise(v,5,7,.72),.55,.68,0,.8),col,(74,22,17)); return M.end(col,.42,g_.noise(v,30,5),.0012,.9)

def hairm(sp):
    M=Mat("hair"); g_=M.g; v=M.v; c=sp["hair"].get("c",((46,37,30),(17,14,12))); st=g_.noise(g_.n("ShaderNodeCombineXYZ",{0:g_.m("MULTIPLY",M.f("hu"),7.0),1:g_.m("MULTIPLY",M.f("hs"),1.2),2:g_.m("MULTIPLY",M.f("hid"),60.0)}),1.6,5,.7); col=g_.mix(g_.rng(st,.36,.64),c[1],c[0]); col=g_.mix(g_.rng(M.f("hs"),0,.35,.6,0),col,T_(c[1],.6)); col=g_.mix(g_.rng(g_.noise(v,3,5),.5,.66,0,.5),col,(70,60,46)); return M.end(col,.52,st,.0014,.5)
def fields(o,sp,J):
    """blood, mud, worn, seam, edge: placed by position so stains run across skin and clothes alike"""
    me=o.data; P=get(me); N=get(me,"normal"); T=tget(me); x,y,z=T.T; ax=abs(x); fr=ss(-N[:,1],-.25,.35); b=np.zeros(len(P))
    dn=1.5-z; b=np.maximum(b,.55*np.exp(-(x/(.022+.16*np.clip(dn,0,1)))**2)*ss(z,1.02,1.4)*ss(-z,-1.53,-1.5)*fr*sp.get("bib",1)); md=np.sqrt((x/.042)**2+((y+.14)/.05)**2+((z-1.487)/.04)**2); b=np.maximum(b,.72*(1-ss(md,.55,1.5)))
    for s in ("Left","Right"): d=np.linalg.norm(P-J[s+"Hand"]-np.array([.03 if s=="Left" else -.03,-.05,-.08]),axis=1); b=np.maximum(b,.56*(1-ss(d,.06,.17)))
    for w in sp["wounds"]:
        q=T-np.array(w["at"]); r=min(max(w["r"]),.05); q[:,2]=np.where(q[:,2]<0,q[:,2]*.38,q[:,2]); b=np.maximum(b,.66*(1-ss(np.linalg.norm(q,axis=1),r*.7,r*2.0)))
    attr(me,"blood",b); attr(me,"low",1-ss(z,.02,.42)*1.0+.16*np.exp(-(((z-.47)/.07)**2)))
    wn=np.exp(-((ax-.115)/.05)**2)*ss(-N[:,1],.2,.8)*np.maximum(np.exp(-((z-.66)/.12)**2),np.exp(-((z-.46)/.06)**2)); wn=np.maximum(wn,.8*np.exp(-((z-.84)/.05)**2)*ss(N[:,1],.4,.9)); attr(me,"worn",wn)
    se=np.zeros(len(P))
    if o.name.startswith("legs"):
        for s in ("Left","Right"):
            for A,B in (("UpperLeg","LowerLeg"),("LowerLeg","Foot")): c,t=axis(P,J[s+A],J[s+B]); m=(x>0)==(s=="Left"); q=P-c; se=np.where(m&(q[:,0]*(1 if s=="Left" else -1)>0)&(z<.9),np.maximum(se,np.exp(-(q[:,1]/.0032)**2)*(t>0)*(t<1)),se)
        se=np.maximum(se,np.exp(-(x/.003)**2)*(z>.76)); se=np.maximum(se,np.exp(-((z-.875)/.003)**2))
    if o.name.startswith("top"):
        for s in ("Left","Right"): sx=1 if s=="Left" else -1; se=np.maximum(se,np.exp(-((x*sx-(.168+(1.3-z)*-.12))/.0035)**2)*(z>1.2)); se=np.maximum(se,np.exp(-((y-.01)/.0035)**2)*(ax<.2)*(z<1.22))
    attr(me,"seam",se)
    pl=np.stack([np.arctan2(x,-(y-.01))*.2*STUD*1.2,z*STUD,x*0],1); arms=ax>.19; pl[arms,0]=y[arms]*STUD*1.6; pl[arms,1]=(z[arms]*.8-ax[arms]*.6)*STUD; a=me.attributes.new("plaid","FLOAT_VECTOR","POINT"); a.data.foreach_set("vector",pl.astype("f").ravel())
def bdist(o):
    bm=bmesh.new(); bm.from_mesh(o.data); B=[v.co.copy() for v in bm.verts if v.is_boundary]; bm.free(); k=KDTree(max(1,len(B))); [k.insert(p,i) for i,p in enumerate(B)]; k.balance(); return k,B
def newmesh(name,src):
    o=bpy.data.objects.new(name,src.data.copy()); bpy.context.scene.collection.objects.link(o); return o
def only(*obs):
    bpy.ops.object.select_all(action="DESELECT"); [o.select_set(True) for o in obs]; bpy.context.view_layer.objects.active=obs[-1]
def dec(o,n,vg=None):
    n0=g._tris(o.data)
    if n0<=n: return
    m=o.modifiers.new("d","DECIMATE"); m.ratio=n/n0; m.use_collapse_triangulate=True
    if vg: m.vertex_group=vg; m.vertex_group_factor=1; m.invert_vertex_group=True
    only(o); bpy.ops.object.modifier_apply(modifier="d")
def lowpoly(sp,J):
    B=sp["budget"]; out=[]; O=bpy.data.objects; low=O["low"]; low.hide_render=False; P=get(low.data); N=get(low.data,"normal")
    # the plain mesh bridges a rib wound, so the bones bake onto it whole instead of poking through
    for w in sp["wounds"]:
        if w.get("ribs"): P+=N*(rattr(low.data,"wound")*(np.linalg.norm(P-np.array(w["at"]),axis=1)<.1)*.014)[:,None]; put(low.data,P)
    # body skin that no one can ever see goes
    drop=np.zeros(len(P),bool)
    for nm in ("top","legs"):
        if nm in O:
            t=bvh([O[nm]]); k,_=bdist(O[nm])
            for i in np.where(~drop)[0]:
                h=t.ray_cast(Vector(P[i]-N[i]*.004),Vector(N[i]),.075)
                if h[0] and k.find(h[0])[2]>.05: drop[i]=True
    for s in sp.get("boots",[]): drop|=((P[:,0]>0)==(s=="Left"))&(P[:,2]<.165)
    head=rattr(low.data,"head"); hand=rattr(low.data,"handm")
    bm=bmesh.new(); bm.from_mesh(low.data); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm,geom=[f for f in bm.faces if all(drop[v.index] for v in f.verts)],context="FACES"); bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context="VERTS"); bm.to_mesh(low.data); bm.free()
    # head, hands and the rest get their own budgets; borders stay welded because only selected faces collapse
    def part(sel,n):
        me=low.data; me.polygons.foreach_set("select",[False]*len(me.polygons)); me.edges.foreach_set("select",[False]*len(me.edges)); me.vertices.foreach_set("select",[False]*len(me.vertices)); c=0
        a=sel()
        for p in me.polygons:
            if all(a[i] for i in p.vertices): p.select=True; c+=len(p.vertices)-2
        if c<=n: return
        only(low); bpy.context.tool_settings.mesh_select_mode=(False,False,True); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.decimate(ratio=n/c); bpy.ops.object.mode_set(mode="OBJECT")
    H=lambda: rattr(low.data,"head")>.5; Z=lambda: tget(low.data)[:,2]
    part(lambda: H()&(Z()>1.43),B["head"]); part(lambda: rattr(low.data,"handm")>.35,B["hands"]); part(lambda: ~(H()&(Z()>1.43))&~(rattr(low.data,"handm")>.35),B["skin"])
    out.append((low,["body"]+(["bone_ripcage"] if len(O["bone_ripcage"].data.polygons) else []),.006,1.0))
    for nm in ("top","legs"):
        if nm in O:
            o=newmesh(nm+"_lo",O[nm]); dec(o,B[nm]); out.append((o,[nm+"_hi"],.008,.72))
    for s in sp.get("boots",[]):
        o=newmesh(f"boot{s}_lo",O["boot"+s]); 
        f=J[s+"Foot"]; bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm,geom=[x for x in bm.faces if x.calc_center_median().z>.19 and x.normal.z>.8],context="FACES"); bm.to_mesh(o.data); bm.free(); dec(o,B["boot"]); only(o)
        while o.data.uv_layers: o.data.uv_layers.remove(o.data.uv_layers[0])
        o.data.uv_layers.new(name="UVMap"); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=1.1,island_margin=.003); bpy.ops.object.mode_set(mode="OBJECT"); out.append((o,["boot"+s,f"lace{s}_hi"],.008,.8))
    o=newmesh("teeth_lo",O["teeth"]); dec(o,B["teeth"]); out.append((o,["teeth"],.002,1.1))
    for s in "LR":
        o=newmesh(f"eye{s}_lo",O["eye"+s]); c=get(o.data).mean(0); bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.calc_center_median().y>c[1]-.001],context="FACES"); bm.to_mesh(o.data); bm.free(); dec(o,70); out.append((o,["eye"+s],.001,1.5))
    if "hair" in O: out.append((newmesh("hair_lo",O["hair"]),["hair"],.0004,.55))
    for o,*_ in out:
        me=o.data
        while len(me.uv_layers)>1: me.uv_layers.remove(me.uv_layers[1])
        me.uv_layers[0].name="UVMap"; me.polygons.foreach_set("use_smooth",[True]*len(me.polygons))
        if o.name!="low" : continue
    return out
def pack(out):
    only(*[o for o,*_ in out]); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode="OBJECT")
    for o,_,_,k in out:   # faces and hands get more texels
        me=o.data; bm=bmesh.new(); bm.from_mesh(me); uv=bm.loops.layers.uv[0]; seen=set(); P=None; hd=bm.verts.layers.float.get("head"); hn=bm.verts.layers.float.get("handm"); bm.faces.ensure_lookup_table()
        for f in bm.faces:
            if f in seen: continue
            st=[f]; seen.add(f); isl=[]
            while st:
                a=st.pop(); isl.append(a)
                for l in a.loops:
                    r=l.link_loop_radial_next
                    if r is not l and r.face not in seen and (r[uv].uv-l.link_loop_next[uv].uv).length<1e-5 and (r.link_loop_next[uv].uv-l[uv].uv).length<1e-5: seen.add(r.face); st.append(r.face)
            q=k
            if hd is not None and o.name=="low":
                h=np.mean([v[hd] for a in isl for v in a.verts]); w=np.mean([v[hn] for a in isl for v in a.verts]); q=1.75 if h>.5 else 1.15 if w>.4 else .85
            for a in isl:
                for l in a.loops: l[uv].uv*=q
        bm.to_mesh(me); bm.free()
    only(*[o for o,*_ in out]); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.pack_islands(margin=.004,margin_method="FRACTION",rotate=True,shape_method="CONCAVE",udim_source="CLOSEST_UDIM"); bpy.ops.object.mode_set(mode="OBJECT")
    a=np.concatenate([np.array([c for l in o.data.uv_layers[0].data for c in l.uv]).reshape(-1,2) for o,*_ in out]); m=np.floor(a.min(0)+1e-4); 
    for o,*_ in out:
        for l in o.data.uv_layers[0].data: l.uv=(l.uv[0]-m[0],l.uv[1]-m[1])
    print("UV",a.min(0)-m,a.max(0)-m)
def bake(name,d,out,mats,tex):
    s=bpy.context.scene; s.render.bake.use_selected_to_active=True; s.render.bake.use_clear=False; s.render.bake.margin=12; s.render.bake.max_ray_distance=0; s.cycles.use_denoising=False; imgs={}
    for ch in ("color","normal","roughness"):
        im=bpy.data.images.new(f"{name}_{ch}",tex,tex,alpha=False); im.colorspace_settings.name="sRGB" if ch=="color" else "Non-Color"; im.generated_color=(.5,.5,1,1) if ch=="normal" else (.16,.13,.11,1) if ch=="color" else (.8,.8,.8,1); imgs[ch]=im
    fm=bpy.data.materials.new(name); fm.use_nodes=True; nt=fm.node_tree; tx={c:nt.nodes.new("ShaderNodeTexImage") for c in imgs}
    for c,i in imgs.items(): tx[c].image=i
    for o,*_ in out: o.data.materials.clear(); o.data.materials.append(fm)
    for ch in imgs:
        for m in mats: m.to(ch)
        nt.nodes.active=tx[ch]; s.cycles.samples=12 if ch!="normal" else 16
        for o,hi,ext,_ in out:
            for q in bpy.data.objects: q.hide_render=not(q.name in hi or q is o)
            only(*[bpy.data.objects[h] for h in hi],o); s.render.bake.cage_extrusion=ext; bpy.ops.object.bake(type="NORMAL" if ch=="normal" else "EMIT")
        im=imgs[ch]; im.filepath_raw=os.path.join(d,f"{name}_{ch}.png"); im.file_format="PNG"; im.save()
    bs=nt.nodes["Principled BSDF"]; nt.links.new(tx["color"].outputs[0],bs.inputs["Base Color"]); nt.links.new(tx["roughness"].outputs[0],bs.inputs["Roughness"]); nm=nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(tx["normal"].outputs[0],nm.inputs["Color"]); nt.links.new(nm.outputs[0],bs.inputs["Normal"]); bs.inputs["Metallic"].default_value=0; return fm
def paint(name,sp,tex=2048):
    t0=time.time(); d=os.path.abspath(f"out/{name}"); os.makedirs(d,exist_ok=True); O=bpy.data.objects; s=bpy.context.scene; J={k:np.array(v) for k,v in json.loads(s["J"]).items()}
    hi=[o for o in O if o.type=="MESH" and len(o.data.polygons) and (o.name in("hair","body","teeth","eyeL","eyeR","bone_ripcage") or o.name.endswith("_hi") or o.name in("bootLeft","bootRight"))]; mats=[]
    mk={"body":skin(sp),"teeth":teethm(),"eye":eyem(),"bone":bonem(),"boot":plain("boot",(58,42,30),(27,21,17),.55,True),"lace":plain("lace",(96,86,66),(60,52,40),.9)}
    if "top" in sp: mk["top"]=cloth(sp["top"]["kind"],sp["top"])
    if "legs" in sp: mk["legs"]=cloth(sp["legs"]["kind"],sp["legs"])
    if "hair" in sp: mk["hair"]=hairm(sp)
    mats=list(mk.values())
    for o in hi:
        fields(o,sp,J); me=o.data; me.materials.clear(); me.materials.append(next(m for k,m in mk.items() if o.name.startswith(k)).mt)
        if o.name.startswith("eye"): P=get(me); c=P.mean(0); q=P-c; q/=np.linalg.norm(q,axis=1)[:,None]; attr(me,"gaze",np.arccos(np.clip(-q[:,1]*1.0,-1,1)))
        if o.name.startswith(("top","legs")): k,_=bdist(o); attr(me,"edge",[k.find(p)[2] for p in get(me)])
    for o in O: o.hide_render=o not in hi
    if not s.world: s.world=bpy.data.worlds.new("w")
    s.world.light_settings.distance=.09; s.cycles.samples=48; s.render.bake.target="VERTEX_COLORS"; s.render.bake.use_selected_to_active=False
    for o in hi: a=o.data.color_attributes.new("ao","FLOAT_COLOR","POINT"); o.data.color_attributes.active_color=a; only(o); bpy.ops.object.bake(type="AO")
    s.render.bake.target="IMAGE_TEXTURES"; print("AO",round(time.time()-t0,1)); bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(f"out/_z/{name}_3.blend"),compress=False)
    if "--look" in sys.argv: return hi
    ws=newmesh('wsrc',O['low']); out=lowpoly(sp,J); tr={o.name:g._tris(o.data) for o,*_ in out}; print("TRIS",sum(tr.values()),tr,round(time.time()-t0,1)); pack(out); bake(name,d,out,mats,tex); print("BAKE",round(time.time()-t0,1))
    for o in list(O):
        if o.type=="MESH" and o is not ws and o not in [q[0] for q in out]: bpy.data.objects.remove(o)
    for o,*_ in out: o.hide_render=False
    ws.hide_render=True
    s.render.bake.use_selected_to_active=False; bpy.ops.wm.save_as_mainfile(filepath=os.path.join(d,name+"_bake.blend"),compress=True); return [q[0] for q in out]
if __name__=="__main__":
    a=sys.argv[sys.argv.index("--")+1:]; name=a[0]; bpy.ops.wm.open_mainfile(filepath=os.path.abspath(f"out/_z/{name}_2.blend")); gpu(); paint(name,SPECS[name]); studio(3.6); t=name+"_l"
    if "--look" not in a: sys.exit(0)
    shot(t+"_front",(0,0,.85),(.35,-1,.05),4.4,640,1000); shot(t+"_back",(0,0,.85),(-.5,1,.05),4.4,640,1000); shot(t+"_face",(0,-.05,1.53),(.5,-1,.0),1.15,800,1000); shot(t+"_side",(.05,-.03,1.38),(1,-.45,.05),1.9,640,1000)
