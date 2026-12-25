"""Zombie stage 1: starve, open the jaw, cut the wounds. Metres, x centred, faces -Y. Saves out/_z/<name>_1.blend"""
import bpy,sys,os,math,json,time,numpy as np
sys.path[:0]=[os.getcwd(),os.path.join(os.getcwd(),"models")]; import gritkit as g
from zlook import append
from mathutils import Vector,Matrix,noise
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree
SK=.953
def ss(x,a,b): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def get(me,what="co"):
    a=np.empty(len(me.vertices)*3,"f"); me.vertices.foreach_get(what,a); return a.reshape(-1,3).astype("d")
def put(me,P): me.vertices.foreach_set("co",P.astype("f").ravel()); me.update()
def attr(me,n,v):
    a=me.attributes.get(n) or me.attributes.new(n,"FLOAT","POINT"); a.data.foreach_set("value",np.asarray(v,"f"))
def rattr(me,n): a=np.empty(len(me.vertices),"f"); me.attributes[n].data.foreach_get("value",a); return a.astype("d")
class Smooth:
    def __init__(s,me):
        e=np.empty(len(me.edges)*2,"i"); me.edges.foreach_get("vertices",e); e=e.reshape(-1,2); s.a=np.r_[e[:,0],e[:,1]]; s.b=np.r_[e[:,1],e[:,0]]; s.n=len(me.vertices); s.d=np.maximum(np.bincount(s.a,minlength=s.n),1)
    def __call__(s,v,it,k=1.0,keep=None):
        v=np.array(v,"d"); one=v.ndim==1; v=v.reshape(s.n,-1); v0=v.copy()
        for _ in range(it):
            m=np.stack([np.bincount(s.a,v[s.b,c],s.n) for c in range(v.shape[1])],1)/s.d[:,None]; v+=(m-v)*k
            if keep is not None: v=np.where(keep[:,None],v0,v)
        return v[:,0] if one else v
def fbm(P,f,oct=4,seed=0,rough=.55):
    o=np.array([seed*13.7,seed*7.1,seed*3.3]); return np.array([noise.fractal(p,1.0-rough+.45,2.0,oct,noise_basis="PERLIN_ORIGINAL") for p in P*f+o])
def dup(name,name2,xf):
    o=bpy.data.objects[name]; dg=bpy.context.evaluated_depsgraph_get(); ev=o.evaluated_get(dg); me=bpy.data.meshes.new_from_object(ev,preserve_all_data_layers=True,depsgraph=dg)
    me.transform(xf@o.matrix_world); n=bpy.data.objects.new(name2,me); bpy.context.scene.collection.objects.link(n); return n
def vsets(me):
    fs=np.empty(len(me.polygons),"i"); me.attributes[".sculpt_face_set"].data.foreach_get("value",fs)
    ls=np.empty(len(me.loops),"i"); me.loops.foreach_get("vertex_index",ls); tot=np.empty(len(me.polygons),"i"); me.polygons.foreach_get("loop_total",tot); return fs,ls,np.repeat(fs,tot)
def tget(me):
    """where each point sat on the plain male body: every mask is written in those coordinates, so one recipe fits all builds"""
    if "T" not in me.attributes: return get(me)
    a=np.empty(len(me.vertices)*3,"f"); me.attributes["T"].data.foreach_get("vector",a); return a.reshape(-1,3).astype("d")
def tput(me,T): a=me.attributes.get("T") or me.attributes.new("T","FLOAT_VECTOR","POINT"); a.data.foreach_set("vector",T.astype("f").ravel())
def load(level=2,sex="m"):
    g.start(); append(["Body Male - Realistic","Body Female - Realistic","Skeleton - Realistic","Realistic"]); b=bpy.data.objects["GEO-body_male_realistic"]; fb=bpy.data.objects["GEO-body_female_realistic"]
    for m in [*b.modifiers,*fb.modifiers]: m.levels=m.render_levels=level
    for o in bpy.data.objects:
        if o.name.startswith("GEO-skel"):
            for m in o.modifiers:
                if m.type=="SUBSURF": m.levels=1
    bpy.context.view_layer.update(); X=Matrix.Translation((2.2645,0,0)); XS=Matrix.Scale(SK,4)@Matrix.Translation((7.4105,0,0))
    body=dup(b.name,"body",X)
    for lv,nm in ((1,"mid"),(0,"low")):
        for m in b.modifiers: m.levels=lv
        bpy.context.view_layer.update(); dup(b.name,nm,X)
    global EC,FP; eyes=[dup(f"{b.name}.eye.{s}",f"eye{s}",X) for s in "LR"]; EC={s:get(e.data).mean(0) for s,e in zip("LR",eyes)}; FP=None
    if sex=="f":
        [bpy.data.objects.remove(e) for e in eyes]; c=get(fb.data); fx=float(fb.matrix_world.translation.x+(c[:,0].min()+c[:,0].max())/2); XF=Matrix.Translation((-fx,0,0)); ml=get(bpy.data.objects["low"].data)
        for nm in ("body","mid","low"): bpy.data.objects.remove(bpy.data.objects[nm])
        for lv,nm in ((1,"mid"),(0,"low"),(level,"body")):
            for m in fb.modifiers: m.levels=lv
            bpy.context.view_layer.update(); body=dup(fb.name,nm,XF)
        # the male shape laid on her own mesh: shared masks, her own point order
        t=bpy.data.objects.new("t",bpy.data.objects["low"].data.copy()); bpy.context.scene.collection.objects.link(t); assert len(ml)==len(t.data.vertices); put(t.data,ml); m=t.modifiers.new("s","SUBSURF"); m.levels=level; bpy.context.view_layer.update(); q=dup("t","t2",Matrix()); FP=get(q.data); assert len(FP)==len(body.data.vertices); [bpy.data.objects.remove(o) for o in (t,q)]
        eyes=[dup(f"{fb.name}.eye.{s}",f"eye{s}",XF) for s in "LR"]
    want=("ripcage","clavicle","scapula","spine","hip","sacral","skull"); bones={}
    for o in list(bpy.data.objects):
        if o.name.startswith("GEO-skeletion") and any(w in o.name for w in want): bones[o.name.split(".",1)[1]]=dup(o.name,"bone_"+o.name.split(".",1)[1],XS)
    limb={n:dup("GEO-skeletion."+n,"bone_"+n,XS) for n in ("arm_radius.L","arm_ulna.L","arm_radius.R","arm_ulna.R","leg_tibula.L","leg_tibula.R")}
    jaw=dup("Jaw - Realistic","teeth",Matrix()); keep={body,bpy.data.objects['mid'],bpy.data.objects['low'],*eyes,*bones.values(),*limb.values(),jaw}
    for o in list(bpy.data.objects):
        if o not in keep: bpy.data.objects.remove(o)
    return body,eyes,bones,limb,jaw
def joints(me,P):
    fs,ls,lf=vsets(me); on=lambda *k: np.bincount(ls[np.isin(lf,k)],minlength=len(P))>0; J={}
    def j(a,b): m=on(*a)&on(*b); return P[m].mean(0)
    for s,ua,la,h,th,sh,ft in (("Left",21,12,9,24,15,14),("Right",20,11,10,23,16,13)):
        J[s+"UpperArm"]=j([1],[ua]); J[s+"LowerArm"]=j([ua],[la]); J[s+"Hand"]=j([la],[h]); J[s+"UpperLeg"]=j([18],[th]); J[s+"LowerLeg"]=j([th],[sh]); J[s+"Foot"]=j([sh],[ft])
    return J,on
def bvh(obs):
    V=[];F=[]
    for o in obs: n=len(V); V+=[v.co.copy() for v in o.data.vertices]; F+=[[i+n for i in p.vertices] for p in o.data.polygons]
    return BVHTree.FromPolygons(V,F)
def near(t,P,idx,mx=.2):
    q=P.copy(); d=np.full(len(P),mx)
    for i in idx:
        r=t.find_nearest(P[i],mx)
        if r[0] is not None: q[i]=r[0]; d[i]=r[3]
    return q,d
def axis(P,A,B):
    ab=B-A; t=np.clip(((P-A)@ab)/(ab@ab),0,1); return A+t[:,None]*ab,t
def rotx(P,c,a): q=P-c; co,si=math.cos(a),math.sin(a); return np.stack([q[:,0],q[:,1]*co-q[:,2]*si,q[:,1]*si+q[:,2]*co],1)+c

def shape(sp):
    global FP
    t0=time.time(); body,eyes,bones,limb,jaw=load(2,sp.get("sex","m")); me=body.data; P=get(me); T0=P.copy() if FP is None else FP; FP=None if FP is None else P.copy(); assert np.linalg.norm(P-T0,axis=1).max()<.2
    N=get(me,"normal"); S=Smooth(me); J,on=joints(me,P); x,y,z=T0.copy().T; ax=abs(x); n=len(P)
    head=on(17,22,7,8,4,5,2,3); ear=on(4,5); bag=on(7,8); torso=on(1,18,19); g_=sp["gaunt"]
    eyeC=EC
    # --- skin sinks towards the bone underneath
    tr=bvh([o for k,o in bones.items()]); idx=np.where((head&~bag&~ear)|torso)[0]; Q,d=near(tr,T0,idx)
    de=np.minimum(*[np.linalg.norm(T0-c,axis=1) for c in eyeC.values()])
    front=ss(-y,.05,.085)*head; mouth=np.exp(-((x/.03)**2+((z-1.502)/.017)**2))*ss(-y,.1,.125)*head; nose=np.exp(-((x/.017)**2+((z-1.545)/.02)**2))*ss(-y,.12,.14)*head
    k=np.zeros(n); k[head]=.86; k[torso]=.62*(1-np.exp(-(ax[torso]/.03)**4)); k*=1-ss(-z,-1.44,-1.38)*ss(z,1.36,1.42)*.35
    k*=ss(de,.0145,.026); k*=1-np.clip(mouth*1.2,0,1); k*=1-np.clip(nose*1.1,0,1)*.8; k[ear|bag]=0
    limbm=ss(ax,.15,.19)*(z<1.45)*(z>.7)*torso; k*=1-limbm
    k*=1-ss(-z,-1.0,-.93)*torso     # hips stay; trousers cover them
    amt=np.clip(d-.0055,0,.034)*k*g_; D=(Q-T0)/np.maximum(d,1e-6)[:,None]*amt[:,None]; D=S(D,7)
    if sp.get('fat'): D*=(1-.9*ss(-z,-1.40,-1.34))[:,None]
    P+=D
    m=sp.get("morph",{}); hd=S(head*1.0,6); P[:,0]*=1+hd*(m.get("headw",0)*ss(z,1.53,1.6)+m.get("jaww",0)*ss(-z,-1.54,-1.48)*ss(z,1.42,1.46)); P[:,1]-=m.get("nose",0)*np.exp(-((x/.014)**2+((z-1.545)/.016)**2))*ss(-y,.12,.14)*head; P[:,2]-=m.get("nosez",0)*np.exp(-((x/.014)**2+((z-1.54)/.012)**2))*ss(-y,.12,.14)*head; P[:,1]-=m.get("chin",0)*np.exp(-((x/.02)**2+((z-1.465)/.014)**2))*ss(-y,.1,.13)*head; P[:,1]-=m.get("brow",0)*np.exp(-(((ax-.02)/.022)**2+((z-1.592)/.009)**2))*front
    ft=sp.get("fat",0)
    if ft:   # bloat: a heavy hanging belly, thick arms and thighs, swollen neck
        be=np.exp(-((x/.15)**2+((z-1.06)/.125)**2))*ss(-y,-.03,.07)*torso; P[:,1]-=.17*ft*be; P[:,2]-=.045*ft*be; si=np.exp(-((z-1.05)/.13)**2)*ss(ax,.05,.13)*torso*(1-limbm); P[:,0]+=np.sign(x)*.075*ft*si; ch=np.exp(-(((ax-.075)/.055)**2+((z-1.235)/.045)**2))*ss(-y,.03,.08)*torso; P[:,1]-=.04*ft*ch; P[:,2]-=.02*ft*ch
        P+=N*(ft*(.018*S(on(20,21,24,23)*1.0,16)+.010*S(on(11,12,15,16)*1.0,14)+.017*np.exp(-((z-1.43)/.04)**2)*(head|torso)+.011*np.exp(-((z-1.475)/.03)**2)*head*ss(ax,.02,.05)+.03*np.exp(-((z-.9)/.12)**2)*on(18,19,24,23)))[:,None]; P=S(P,6,.6)
    # hollow belly under the ribs, eye sockets, temples, neck cords
    bel=np.exp(-((x/.085)**2+((z-1.085)/.062)**2))*ss(-y,-.01,.04)*torso; P[:,1]+=.036*g_*bel
    P[:,1]+=.0135*g_*np.exp(-(((ax-.031)/.02)**2+((z-1.5725)/.0165)**2)**2)*front
    P[:,2]-=sp.get('frown',1)*front*(.0062*np.exp(-((ax-.015)/.013)**2-((z-1.588)/.009)**2)+.0034*np.exp(-((ax-.031)/.015)**2-((z-1.5795)/.0042)**2)); P[:,1]-=.0025*front*np.exp(-((ax-.02)/.016)**2-((z-1.588)/.007)**2)
    for s,A,B,r in (("Left","UpperArm","LowerArm",.74),("Left","LowerArm","Hand",.76),("Left","UpperLeg","LowerLeg",.85),("Left","LowerLeg","Foot",.8)):
        for s in ("Left","Right"):
            m=on({"UpperArm":21 if s=="Left" else 20,"LowerArm":12 if s=="Left" else 11,"UpperLeg":24 if s=="Left" else 23,"LowerLeg":15 if s=="Left" else 16}[A])
            c,t=axis(P,J[s+A],J[s+B]); w=S(m*1.0,14)*(1-.45*(ss(t,.86,1)+ss(-t,-.12,0)))*g_; P=c*0+P-(P-c)*(w*(1-r))[:,None]*(m|(w>.001))[:,None]
    hand=on(9,10,*range(64,104)); Nn=N; P-=Nn*(S(hand*1.0,4)*.0012*g_)[:,None]
    # --- jaw: weight spreads over the skin only, so the lips part cleanly
    low=on(22,8)&~on(7,17); wj=S(low*1.0,34); wj=np.clip(wj*1.12,0,1); wj*=ss(z,1.425,1.462); wj*=ss(-y,.03,.075); wj=S(wj,3)
    mo=np.exp(-((x/.03)**2+((z-1.5015)/.012)**2+((y+.15)/.012)**2))*head; OFF=(((P-T0)*mo[:,None]).sum(0)/mo.sum()) if FP is not None else np.zeros(3); OFF[0]=0; piv=np.array([0,-.047,1.545])+OFF; a=math.radians(sp["jaw"]); R=rotx(P,piv,a); P+=(R-P)*wj[:,None]; P[:,0]+=wj*sp["jaw_side"]
    lipu=np.exp(-((x/.027)**2+((z-1.508)/.0065)**2))*ss(-y,.128,.143)*head*(1-wj); P[:,2]+=.0085*sp["snarl"]*lipu*(1+.5*np.sign(sp["jaw_side"])*x/.03); P[:,1]+=.003*lipu
    lipl=np.exp(-((x/.026)**2+((z-1.494)/.008)**2))*ss(-y,.125,.142)*wj; P[:,2]-=.004*sp["snarl"]*lipl; P[:,1]+=.003*lipl
    # --- uneven flesh
    vis=np.where(head|torso|on(20,21,11,12,9,10))[0]; f=np.zeros(n); f[vis]=fbm(P[vis],16,3,sp["seed"]); f2=np.zeros(n); f2[vis]=fbm(P[vis],55,4,sp["seed"]+3)
    P+=N*(f*.0022+f2*.0011)[:,None]*(~bag&~ear)[:,None]
    sq=bag*ss(abs(P[:,0]),.024,.034); P[:,0]-=np.sign(P[:,0])*S(sq,2)*.0065*(bag*1.0)
    # --- wounds: ragged craters. w = 1 inside, rim = torn swollen edge
    wound=np.zeros(n); rim=np.zeros(n); depth=np.zeros(n)
    for w in sp["wounds"]:
        c=np.array(w["at"]); r=np.array(w["r"]); q=np.linalg.norm((T0-c)/r,axis=1); near_=np.where(q<1.9)[0]; rg=np.zeros(n); rg[near_]=fbm(P[near_],w.get("rag",60),4,w.get("s",1))
        if w.get("face"): fa=np.array(w["face"]); q=np.where(N@(fa/np.linalg.norm(fa))<.1,9,q)
        q=q+rg*.42; i=1-ss(q,.86,1.0); wound=np.maximum(wound,i); rim=np.maximum(rim,np.exp(-((q-1.06)/.13)**2)); depth=np.maximum(depth,i*w["deep"]*(.75+.25*(1-np.clip(q,0,1)**2)))
    P+=-N*depth[:,None]+N*(rim*.0016)[:,None]; P=np.where((wound>.02)[:,None]&(wound<.98)[:,None],S(P,1,.5),P)
    if len(sp["wounds"]): fl=np.zeros(n); ii=np.where(wound>.05)[0]; fl[ii]=fbm(P[ii]*np.array([1,1,.28]),260,3,5); P+=N*(fl*.0012*wound)[:,None]
    put(me,P); tput(me,T0); PT=P-(FP-T0) if FP is not None else P
    for nme,v in (("wound",wound),("rim",rim),("jawW",wj),("bag",bag*1.0),("head",head*1.0),("handm",S(hand*1.0,6)),("orig_z",z),("socket",np.exp(-((ax-.032)/.017)**2-((z-1.572)/.016)**2)*front),("lips",np.clip(np.exp(-((x/.03)**2+((z-1.5015)/.0105)**2))*ss(-y,.125,.142),0,1)*head),("mouthd",np.linalg.norm((np.stack([x,y,z],1)-[0,-.15,1.5]),axis=1)),("scalp",ss(z+.35*(y+.06),1.612,1.63)*head*(~ear)),("bony",S(np.exp(-(np.linalg.norm(near(tr,PT,idx,.05)[0]-PT,axis=1)/.007)**2)*(k>0),8))): attr(me,nme,v)
    P0=T0 if FP is None else FP; kd=KDTree(n); [kd.insert(p,i) for i,p in enumerate(P0)]; kd.balance()
    for nm in ("mid","low"):
        o=bpy.data.objects[nm].data; q=get(o); r=[kd.find(p) for p in q]; ii=np.array([a[1] for a in r]); assert max(a[2] for a in r)<1e-4; put(o,P[ii]); tput(o,T0[ii])
        for at in ("wound","rim","jawW","bag","head","handm"): attr(o,at,rattr(me,at)[ii])
    # teeth: fitted to the bite, lower half swings with the jaw
    tm=jaw.data; T=get(tm); lo,hi=T.min(0),T.max(0); T-=[(lo[0]+hi[0])/2,lo[1],(lo[2]+hi[2])/2]; T*=np.array([.84,.84,.9]); T+=[0,-.1428,1.5155]; lift=0
    fs,ls,lf=vsets(tm); import bmesh
    par=list(range(len(T)))
    def fi(i):
        while par[i]!=i: par[i]=par[par[i]]; i=par[i]
        return i
    for e in tm.edges: par[fi(e.vertices[0])]=fi(e.vertices[1])
    comp=np.array([fi(i) for i in range(len(T))]); lowt=np.zeros(len(T),bool); cs=np.unique(comp); big=[c for c in cs if (comp==c).sum()>400]; print("gums",[(int((comp==c).sum()),T[comp==c].mean(0).round(4)) for c in big])
    zm=np.array([T[comp==c,2].mean() for c in cs]); th=np.array([(comp==c).sum()<=400 for c in cs]); o=np.sort(zm[th]); gp=np.argmax(np.diff(o)); cut=(o[gp]+o[gp+1])/2; print("bite",cut)
    for c in cs: m=comp==c; lowt[m]=T[m,2].mean()<cut
    T[:,2]+=1.5015-cut
    lowt=lowt*1.0
    for c in big: m=comp==c; lowt[m]=1-ss(T[m,2],1.5015-.0025,1.5015+.0025)
    T+=OFF; R=rotx(T,piv,a); T=T+(R-T)*lowt[:,None]; T[:,0]+=lowt*sp["jaw_side"]; put(tm,T); attr(tm,"lowt",lowt*1.0)
    gum=np.bincount(ls[np.isin(lf,[31,93,155,157,158] if False else [31,93,155,157])],minlength=len(T))>0; attr(tm,"gum",gum*1.0)
    print("teeth comps",len(np.unique(comp)),"low",lowt.mean())
    bm=bmesh.new(); bm.from_mesh(tm); bmesh.ops.delete(bm,geom=[f for f in bm.faces if max(lowt[v.index] for v in f.verts)-min(lowt[v.index] for v in f.verts)>.05],context="FACES"); bm.to_mesh(tm); bm.free()
    for e in eyes: e.data.transform(Matrix.Translation((0,.0122*g_,-.0004)))
    keepb={"ripcage"} ; 
    for o in list(bones.values())+list(limb.values()):
        if o.name[5:] not in keepb: bpy.data.objects.remove(o)
    rb=bones["ripcage"].data
    if FP is not None:
        for w in sp['wounds']:
            if w.get('ribs'): mm=np.linalg.norm(T0-np.array(w['at']),axis=1)<.06; rb.transform(Matrix.Translation(Vector((FP-T0)[mm].mean(0)))); w['at']=tuple(np.array(w['at'])+(FP-T0)[mm].mean(0))
    bm=bmesh.new(); bm.from_mesh(rb); rw=[np.array(w["at"]) for w in sp["wounds"] if w.get("ribs")]
    bmesh.ops.delete(bm,geom=[f for f in bm.faces if not any(np.linalg.norm(np.array(f.calc_center_median())-c)<.085 for c in rw)],context="FACES"); bm.to_mesh(rb); bm.free()
    bpy.context.scene["J"]=json.dumps({k:list(map(float,v)) for k,v in J.items()}); print("SHAPE",round(time.time()-t0,1),"s",n,{k:[round(float(c),3) for c in v] for k,v in J.items() if k[0]=="L"}); return body
def studio(e=3.2):
    s=bpy.context.scene; w=bpy.data.worlds.new("w"); s.world=w; w.use_nodes=True; b=w.node_tree.nodes["Background"]; b.inputs[0].default_value=(.32,.36,.42,1); b.inputs[1].default_value=.55
    for rot,en,c in (((58,0,42),e,(1,.88,.72)),((70,0,-120),1.3,(.6,.75,1))):
        l=bpy.data.lights.new("l","SUN"); l.energy=en; l.color=c; l.angle=.03; o=bpy.data.objects.new("l",l); o.rotation_euler=[math.radians(a) for a in rot]; s.collection.objects.link(o)
    c=bpy.data.objects.new("cam",bpy.data.cameras.new("cam")); s.collection.objects.link(c); s.camera=c; c.data.clip_start=.01; s.cycles.samples=32; s.cycles.use_denoising=True
def shot(n,t,d,dist,rx=700,ry=900,lens=85):
    s=bpy.context.scene; c=s.camera; c.data.lens=lens; t=Vector(t); s.render.resolution_x,s.render.resolution_y=rx,ry; c.location=t+Vector(d).normalized()*dist; c.rotation_euler=(t-c.location).to_track_quat("-Z","Y").to_euler(); s.render.filepath=os.path.abspath(f"out/_z/{n}.png"); bpy.ops.render.render(write_still=True)
from zspecs import SPECS
if __name__=="__main__":
    name=sys.argv[-1]; shape(SPECS[name])
    for nm in ("mid","low"): bpy.data.objects[nm].hide_render=True
    for o in bpy.data.objects:
        if o.type=="MESH":
            for p in o.data.polygons: p.use_smooth=True
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(f"out/_z/{name}_1.blend"),compress=False)
