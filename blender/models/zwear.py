"""Stage 2: clothes. Cut from the body, draped by cloth simulation, torn. Saves out/_z/<name>_2.blend"""
import sys,os; sys.path[:0]=[os.getcwd(),os.path.join(os.getcwd(),'models')]
from zbody import *
import bmesh
def region(src,name,keep,off,P=None):
    """copy of the body faces in keep(vertex mask), pushed out; anatomy smoothed away so cloth bridges it"""
    o=bpy.data.objects.new(name,src.data.copy()); bpy.context.scene.collection.objects.link(o); bm=bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm,geom=[f for f in bm.faces if not all(keep[v.index] for v in f.verts)],context="FACES"); bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context="VERTS"); bm.to_mesh(o.data); bm.free()
    me=o.data; S=Smooth(me); P=get(me); N=S(get(me,"normal"),6); N/=np.linalg.norm(N,axis=1)[:,None]; put(me,S(P+N*off,10,.6)+N*off*.35); return o
def drape(o,body,pin=None,shrink=-.05,frames=38,mass=.35,bend=.08,tens=9):
    me=o.data; s=bpy.context.scene
    if pin is not None: vg=o.vertex_groups.new(name="pin"); [vg.add([int(i)],float(w),"REPLACE") for i,w in enumerate(pin) if w>0]
    c=o.modifiers.new("c","CLOTH"); t=c.settings; t.quality=6; t.mass=mass; t.tension_stiffness=t.compression_stiffness=tens; t.shear_stiffness=5; t.bending_stiffness=bend; t.air_damping=2; t.shrink_min=shrink
    if pin is not None: t.vertex_group_mass="pin"
    c.collision_settings.collision_quality=3; c.collision_settings.distance_min=.004; c.collision_settings.use_self_collision=False
    c.point_cache.frame_start=1; c.point_cache.frame_end=frames; s.frame_start=1; s.frame_end=frames
    for f in range(1,frames+1): s.frame_set(f)
    dg=bpy.context.evaluated_depsgraph_get(); n=bpy.data.meshes.new_from_object(o.evaluated_get(dg),preserve_all_data_layers=True,depsgraph=dg); o.modifiers.clear(); o.data=n; s.frame_set(1); return o
def tear(o,field):
    """field(P)->value, cloth stays where <0. Vertices near the line are slid onto it, so rips have clean ragged lips."""
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.triangulate(bm,faces=bm.faces); bm.verts.ensure_lookup_table(); P=np.array([v.co for v in bm.verts]); tl=bm.verts.layers.float_vector.get('T'); f=field(np.array([v[tl] for v in bm.verts]) if tl else P); done=set()
    for e in bm.edges:
        a,b=e.verts
        if (f[a.index]<0)!=(f[b.index]<0):
            t=f[a.index]/(f[a.index]-f[b.index]); v,w=(a,t) if t<.5 else (b,1-t)
            if v.index in done: continue
            done.add(v.index); q=Vector(P[a.index]).lerp(Vector(P[b.index]),t); v.co=q; f[v.index]=0
    bmesh.ops.delete(bm,geom=[x for x in bm.faces if sum(f[v.index] for v in x.verts)>1e-9],context="FACES"); bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context="VERTS")
    # drop crumbs
    seen=set(); crumbs=[]
    for v in bm.verts:
        if v in seen: continue
        st=[v]; isl=[]; seen.add(v)
        while st:
            a=st.pop(); isl.append(a)
            for e in a.link_edges:
                b=e.other_vert(a)
                if b not in seen: seen.add(b); st.append(b)
        if len(isl)<250: crumbs+=isl
    bmesh.ops.delete(bm,geom=crumbs,context="VERTS"); bm.to_mesh(o.data); bm.free()
def finer(o,amp,f,seed):
    m=o.modifiers.new("s","SUBSURF"); m.levels=1; m.boundary_smooth="PRESERVE_CORNERS"; dg=bpy.context.evaluated_depsgraph_get(); dg.update(); h=bpy.data.objects.new(o.name+"_hi",bpy.data.meshes.new_from_object(o.evaluated_get(dg),preserve_all_data_layers=True,depsgraph=dg)); bpy.context.scene.collection.objects.link(h); o.modifiers.clear()
    P=get(h.data); N=get(h.data,"normal"); a=fbm(P*np.array([1,1,.7]),f,3,seed); P+=N*(amp*(1-2*abs(a)))[:,None]; put(h.data,P); return h
def boot(body,on,J,side,P):
    k=on(14,15,25,*range(46,64)) if side=="Left" else on(13,16,26,*range(27,46)); k&=P[:,2]<.235; o=region(body,f"boot{side}",k,.0045); me=o.data; bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.holes_fill(bm,edges=[e for e in bm.edges if e.is_boundary],sides=0); bm.to_mesh(me); bm.free()
    r=o.modifiers.new("r","REMESH"); r.mode="VOXEL"; r.voxel_size=.0042; dg=bpy.context.evaluated_depsgraph_get(); dg.update(); n=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); o.data=n; me=n
    Q=get(me); S=Smooth(me); toe=ss(-Q[:,1],.02,.06); Q=np.where((toe>.02)[:,None],S(Q,38),S(Q,8)); put(me,Q); N=get(me,"normal"); Q+=N*(.004+.007*toe)[:,None]
    t=Q[:,2].copy(); sole=.03; lowm=ss(-t,-sole-.004,-sole+.004); d=N.copy(); d[:,2]=0; Q+=d*(lowm*.008)[:,None]; Q[:,2]=np.where(t<sole,np.clip(t*1.0,-.004,None),t); Q[:,2]-=lowm*.002
    f=J[side+"Foot"]; top=.2+.012*np.sin(9*np.arctan2(Q[:,0]-f[0],Q[:,1]-f[1])); w=fbm(Q,30,4,3); crease=np.exp(-((Q[:,2]-.115)/.045)**2); Q+=N*(w*.0022*(1+2*crease))[:,None]; Q[:,2]=np.where(Q[:,2]>top,top+(Q[:,2]-top)*.05,Q[:,2]); put(me,Q)
    attr(me,"sole",ss(-Q[:,2],-sole-.001,-sole+.001)); 
    # laces: cords laid over the front of the shaft
    tr=bvh([o]); V=[];F=[]
    pts=[]
    for i in range(6):
        h=.078+i*.019
        for sg in ((-1,1) if i%2 else (1,-1)): pts.append((sg*.02,h+(.01 if sg==(1 if i%2 else -1) else 0)))
    path=[]
    for (a,b),(c,d_) in zip(pts,pts[1:]):
        for t_ in np.linspace(0,1,7)[:-1]:
            x=a+(c-a)*t_; z=b+(d_-b)*t_; toe_dir=np.array([.32 if side=="Left" else -.32,-1.0]); toe_dir/=np.linalg.norm(toe_dir); perp=np.array([-toe_dir[1],toe_dir[0]]); base=np.array([f[0],f[1]])+perp*x*(1); org=Vector((*(base+toe_dir*.3),z)); r=tr.ray_cast(org,Vector((*(-toe_dir),0)))
            if r[0]: path.append(np.array(r[0])+np.array(r[1])*.0012)
    cu=bpy.data.curves.new("lace","CURVE"); cu.dimensions="3D"; cu.bevel_depth=.0028; cu.bevel_resolution=1; sp=cu.splines.new("POLY"); sp.points.add(len(path)-1); [setattr(sp.points[i],"co",(*p,1)) for i,p in enumerate(path)]
    l=bpy.data.objects.new(f"lace{side}",cu); bpy.context.scene.collection.objects.link(l); dg=bpy.context.evaluated_depsgraph_get(); dg.update(); m=bpy.data.meshes.new_from_object(l.evaluated_get(dg)); lo=bpy.data.objects.new(f"lace{side}_hi",m); bpy.context.scene.collection.objects.link(lo); bpy.data.objects.remove(l); return o
def hair(sp):
    """matted strands: thin tapered ribbons that hang from the scalp and slide over skin and shirt"""
    h=sp["hair"]; body=bpy.data.objects["mid"]; me=body.data; P=get(me); N=get(me,"normal"); T=tget(me); r=np.random.default_rng(h.get("seed",1)); obs=[body]+[bpy.data.objects[n] for n in ("top",) if n in bpy.data.objects]; tr=bvh(obs)
    x,y,z=T.T; sc=ss(z+.42*(y+.06),1.60,1.622)*(rattr(me,"head")>.5)*(abs(x)<.085); pat=fbm(P,h.get("patchf",22),3,h.get("seed",1)); w=sc*(pat>h.get("bald",-.1)); w/=w.sum(); roots=r.choice(len(P),h["n"],p=w,replace=False); V=[];F=[];U=[]; seg=h.get("seg",6); L=[]
    for i in roots:
        ln=h["len"]*r.uniform(.45,1.1)*(.55+.45*ss(np.array([y[i]]),-.12,0)[0]); st=ln/seg; p=P[i]-N[i]*.002; d=N[i]*.5+np.array([np.sign(P[i][0]+1e-6)*.35,.25,-.2])+r.normal(0,.2,3); wd=r.uniform(.006,.013)*h.get("w",1); c=len(V)
        for k in range(seg+1):
            q=tr.find_nearest(Vector(p)); n=np.array(q[1]); d/=np.linalg.norm(d); sd=np.cross(d,n); sd/=np.linalg.norm(sd)+1e-9; t=wd*(1-(k/seg)**2*.85); V+=[p-sd*t/2,p+sd*t/2+n*.0015]; U+=[(0,k/seg),(1,k/seg)]
            if k<seg: F.append((c+2*k,c+2*k+1,c+2*k+3,c+2*k+2))
            d=d*.55+np.array([0,.03,-1.0])*.62+r.normal(0,.09,3); p=p+d/np.linalg.norm(d)*st; q=tr.find_nearest(Vector(p)); n=np.array(q[1]); gap=(p-np.array(q[0]))@n; off=.0035+.004*r.random()
            if gap<off: p=p+n*(off-gap)
    m=bpy.data.meshes.new("hair"); m.from_pydata([tuple(v) for v in V],[],F); u=m.uv_layers.new(name="UVMap"); [setattr(u.data[l.index],"uv",U[l.vertex_index]) for l in m.loops]; o=bpy.data.objects.new("hair",m); bpy.context.scene.collection.objects.link(o); attr(m,"hs",[a[1] for a in U]); a=m.attributes.new("hid","FLOAT","POINT"); a.data.foreach_set("value",np.repeat(r.random(h["n"]),2*(seg+1)).astype("f")); attr(m,"hu",[a[0] for a in U])
def dress(sp):
    t0=time.time(); mid=bpy.data.objects["mid"]; me=mid.data; P=get(me); J,on=joints(me,P); x,y,z=tget(me).T; ax=abs(x)
    col=mid.modifiers.new("col","COLLISION"); mid.collision.thickness_outer=.003; mid.collision.cloth_friction=12
    if "legs" in sp:
        w=sp["legs"]; k=on(24,23,15,16)|(on(18)&(z<.925)); k&=z>w["cuff"]; o=region(mid,"legs",k,w["off"]); L=tget(o.data); pin=ss(L[:,2],.893,.912); drape(o,mid,pin,w.get("shrink",-.06)); print("legs",round(time.time()-t0,1))
        lc=o.modifiers.new("col","COLLISION"); o.collision.thickness_outer=.004
    if "top" in sp:
        w=sp["top"]; arm=np.zeros(len(P),bool)
        for s,k in (("Left",21),("Right",20),): c,t=axis(P,J[s+"UpperArm"],J[s+"LowerArm"]); arm|=on(k)&(t<w["sleeve"])
        if w["sleeve"]>1:
            for s,k in (("Left",12),("Right",11)): c,t=axis(P,J[s+"LowerArm"],J[s+"Hand"]); arm|=on(k)&(t<w["sleeve"]-1)
        neck=(x/w["neck"])**2+((y-.012)/(w["neck"]+.012))**2<1
        o=region(mid,"top",(on(1,19)|(on(18)&(z>w["hem"]))|arm)&~(neck&(z>1.3))&~on(17),w["off"]); Q=get(o.data); Nq=get(o.data,"normal"); Nq[:,2]=0; put(o.data,Q+Nq*(.02*ss(-tget(o.data)[:,2],-1.02,-.93))[:,None]); drape(o,mid,None,w.get("shrink",-.05)); print("top",round(time.time()-t0,1))
    mid.modifiers.clear()
    if 'legs' in bpy.data.objects: bpy.data.objects['legs'].modifiers.clear()
    for nm in ("top","legs"):
        if nm not in sp: continue
        o=bpy.data.objects[nm]; w=sp[nm]
        def field(Q):
            f=fbm(Q*np.array([.55,.55,1.5]),w["ragf"]*1.6,5,w["seed"],.7)*w["rag"]-w["whole"]
            edge=fbm(Q*np.array([1,1,.35]),34,3,w["seed"]+2)*.02
            for h in w["rips"]: f=np.maximum(f,(1-np.linalg.norm((Q-h[0])/h[1],axis=1))*(h[2] if len(h)>2 else .6)+fbm(Q*np.array([.5,.5,1.3]),48,4,8)*.42)
            if w.get("open"): f=np.maximum(f,np.where(Q[:,1]<-.02,(w["open"]*(.6+1.2*ss(-Q[:,2],-1.3,-.9))+edge*.5-abs(Q[:,0]+.008))*25,-1))
            if nm=="top": f=np.maximum(f,(w["hem"]+.012+edge*1.6-Q[:,2])*20)
            else: f=np.maximum(f,(w["cuff"]+.02+edge*1.8+np.where(Q[:,0]<0,w.get("short",0),0)-Q[:,2])*20)
            return f
        tear(o,field); finer(o,.0009,70,w["seed"])
    for s in sp.get("boots",[]): boot(mid,on,J,s,P)
    if "hair" in sp: hair(sp)
    print("DRESS",round(time.time()-t0,1),{o.name:len(o.data.polygons) for o in bpy.data.objects if o.type=="MESH"})
if __name__=="__main__":
    name=sys.argv[-1]; bpy.ops.wm.open_mainfile(filepath=os.path.abspath(f"out/_z/{name}_1.blend"))
    # GPU prefs survive opening a file only if set again
    p=bpy.context.preferences.addons["cycles"].preferences; p.compute_device_type="OPTIX"; p.get_devices(); [setattr(d,"use",d.type=="OPTIX") for d in p.devices]
    dress(SPECS[name])
    for o in bpy.data.objects:
        if o.type=="MESH": o.data.polygons.foreach_set("use_smooth",[True]*len(o.data.polygons))
        if o.name in("top","legs","mid","low"): o.hide_render=True
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(f"out/_z/{name}_2.blend"),compress=False)
