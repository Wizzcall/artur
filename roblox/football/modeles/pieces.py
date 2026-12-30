# Pièces du corps (repos R15), atlas de la tenue, relief et ombres cuits
import sys;sys.path.insert(0,'/tmp/claude-0/s/319029423334/scratchpad/corps')
from base import *
from tenue import pose_de,aligner,U
from outils import *
import bpy,bmesh,time
from PIL import Image
t0=time.time();Z=np.load('tenue.npz');v=Z['v'];ix={n:i for i,n in enumerate(NB)}
sim,Ms=poser(v,pose_de(v,38,9));repos,Mr=poser(v,pose_de(v,11,3))
def ramener(a,p):
    o=np.zeros_like(a)
    for i,n in enumerate(NB):
        if p[:,i].max()<1e-4:continue
        Rs,ts=Ms[n];Rr,tr=Mr[n];o+=p[:,i:i+1]*((a-ts)@Rs@Rr.T+tr)
    return o
def art(n):
    h=RIG[n]['head'];R,t=Mr[n];return R@joint(v,h['cube_name'][6:])+t
J={'Neck':art('neck_01'),'Waist':art('spine_01'),'Root':art('pelvis')}
for c,k in(('l','Left'),('r','Right')):
    J[k+'Shoulder'],J[k+'Elbow'],J[k+'Hip'],J[k+'Knee'],J[k+'Ankle']=art('upperarm_'+c),art('lowerarm_'+c),art('thigh_'+c),art('calf_'+c),art('foot_'+c)
    a,b=art('hand_'+c),0;J[k+'Wrist']=a
J['sol']=np.array([0,repos[:13380,1].min(),0])
bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene
B=lambda a:np.stack([a[:,0],-a[:,2],a[:,1]],1);IB=lambda a:np.stack([a[:,0],a[:,2],-a[:,1]],1)
def objet(n,vv,ff,lisse=True):
    me=bpy.data.meshes.new(n);me.from_pydata(B(np.asarray(vv)).tolist(),[],[list(map(int,f)) for f in ff]);me.polygons.foreach_set('use_smooth',[lisse]*len(me.polygons));o=bpy.data.objects.new(n,me);sc.collection.objects.link(o);return o
def actif(o):
    for q in bpy.context.selected_objects:q.select_set(False)
    o.select_set(True);bpy.context.view_layer.objects.active=o
def modif(o,t,**k):
    m=o.modifiers.new('m',t)
    for a,b in k.items():setattr(m,a,b)
    actif(o);bpy.ops.object.modifier_apply(modifier='m')
def decimer(o,tris):
    actif(o);modif(o,'TRIANGULATE');n=len(o.data.polygons)
    if n>tris:modif(o,'DECIMATE',ratio=tris/n,use_collapse_triangulate=True)
def lire(o):
    me=o.data;a=np.empty(len(me.vertices)*3);me.vertices.foreach_get('co',a);return IB(a.reshape(-1,3)),np.array([list(p.vertices) for p in me.polygons])
arbre=None
from scipy.spatial import cKDTree
def trancher(o,y,haut=True,x=None):
    bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=(x or 0,0,y) if x is None else (x,0,0),plane_no=(0,0,1) if x is None else (1,0,0),clear_inner=haut,clear_outer=not haut);bmesh.ops.triangulate(bm,faces=bm.faces[:]);bm.to_mesh(o.data);bm.free()
AR=cKDTree(repos[:13380])
def poids(a):
    d,i=AR.query(a,k=6);k=1/(d+.04)**2;k/=k.sum(1,keepdims=True);return (P[i]*k[...,None]).sum(1)
PT=lambda p,*n:sum(p[:,ix[k]] for k in n)
def uvs(o,f):
    """f(centre tri (3,3), normale) -> uv (3,2)"""
    va,fa=lire(o);l=o.data.uv_layers.new(name='UVMap') if not o.data.uv_layers else o.data.uv_layers[0];n=np.cross(va[fa[:,1]]-va[fa[:,0]],va[fa[:,2]]-va[fa[:,0]])
    n/=np.linalg.norm(n,axis=1)[:,None]+1e-12;out=np.zeros((len(fa),3,2))
    for i,t in enumerate(fa):out[i]=f(va[t],n[i])
    l.data.foreach_set('uv',out.ravel());return out
def boite(u,vv,r):return np.stack([r[0]+np.clip(u,0,1)*(r[2]-r[0]),r[1]+np.clip(vv,0,1)*(r[3]-r[1])],-1)
# ------ tenue haute définition au repos
hm,hs=objet('hmaillot',ramener(Z['maillot_v'],Z['maillot_p']),Z['maillot_f']),objet('hshort',ramener(Z['short_v'],Z['short_p']),Z['short_f'])
mv,_=lire(hm);sv,_=lire(hs)
def copie(o,n):
    c=o.copy();c.data=o.data.copy();c.name=n;sc.collection.objects.link(c);return c
bm_,bs_=copie(hm,'maillot'),copie(hs,'short');
decimer(bm_,3000);decimer(bs_,1500)
trancher(bm_,mv[:,1].min()+.55);trancher(bs_,sv[:,1].min()+.22);mv,_=lire(bm_);sv,_=lire(bs_)
y0,y1=mv[:,1].min()-.05,mv[:,1].max()+.05;AX=2.35;LS=J['LeftShoulder']
def plan(p,n,y0,y1,A,rf,rb):
    u=.5+np.arcsin(np.clip(p[:,0]/A,-1,1))/np.pi;w=(p[:,1]-y0)/(y1-y0);return boite(u,w,rf) if n[2]>0 else boite(1-u,w,rb)
def tube(p,a,b,r,long,avant=np.array([0,0,1.]),dedans=0):
    d=U(b-a);e1=U(avant-d*(avant@d));e2=np.cross(d,e1);q=p-a;t=q@d;an=np.arctan2(q@e2,q@e1)+dedans
    an=(an+np.pi)%(2*np.pi)-np.pi
    if np.ptp(an)>np.pi:an[an<0]+=2*np.pi
    u=(an+np.pi)/(2*np.pi);return np.stack([r[0]+u*(r[2]-r[0]),r[3]-np.clip(t/long,0,1)*(r[3]-r[1])],-1)
R_AV,R_AR=(.01,.50,.49,.99),(.51,.50,.99,.99);R_M={'l':(.02,.30,.23,.48),'r':(.27,.30,.48,.48)};R_SA,R_SB=(.51,.27,.74,.48),(.76,.27,.99,.48);R_C=(.02,.02,.44,.27)
def uvm(p,n):
    c=p.mean(0);w=poids(p);k='l' if c[0]>0 else 'r'
    if PT(w,'upperarm_'+k).mean()>.5:
        a,b=(J['LeftShoulder'],J['LeftElbow']) if k=='l' else (J['RightShoulder'],J['RightElbow']);return tube(p,a-U(b-a)*.9,b,R_M[k],3.1)
    return plan(p,n,y0,y1,AX,R_AV,R_AR)
UM=uvs(bm_,uvm);sy0,sy1=sv[:,1].min()-.05,sv[:,1].max()+.05;US=uvs(bs_,lambda p,n:plan(p,n,sy0,sy1,2.35,R_SA,R_SB))
# ------ chaussettes, chaussures, peau : tirées du corps
def region(mask,n,gonfle=0,tris=None,garde=None,src=None):
    s=repos if src is None else src;fs=[f for f in CORPS if all(mask[i] for i in f)];us=sorted({i for f in fs for i in f});r={a:i for i,a in enumerate(us)}
    o=objet(n,s[us],[[r[i] for i in f] for f in fs])
    if gonfle:
        me=o.data;q=np.empty(len(me.vertices)*3);me.vertices.foreach_get('co',q);nn=np.empty_like(q);me.vertices.foreach_get('normal',nn);me.vertices.foreach_set('co',q+nn*gonfle)
    if tris:decimer(o,tris)
    return o
PI={} # nom -> (objet, atlas, partie R15)
y=repos[:,1];W_=lambda *n:sum(P[:,ix[k]] for k in n)
for c,K in(('l','Left'),('r','Right')):
    kn,an=J[K+'Knee'],J[K+'Ankle'];g=np.sign(repos[:,0])==(1 if c=='l' else -1)
    cu,mo,pi=W_('thigh_'+c),W_('calf_'+c),W_('foot_'+c,'ball_'+c)
    ht=kn[1]-.75
    ch=region((mo+pi>.6)&(y<ht+.12)&(y>an[1]-.25)&g,'chaussette'+c,.07,420);trancher(ch,ht-.02,False);uvs(ch,lambda p,n:tube(p,np.array([kn[0],ht+.1,kn[2]]),an,R_C,4.0))
    PI['Chaussette'+K]=(ch,'tenue',K+'LowerLeg')
    PI['Mollet'+K]=(region((mo>.1)&(y>ht-.35)&g,'mollet'+c,0,260),'peau',K+'LowerLeg')
    PI['Cuisse'+K]=(region((cu>.1)&(y<sv[:,1].min()+1.3)&g,'cuisse'+c,0,340),'peau',K+'UpperLeg')
    # chaussure : pied remodelé en volume lisse
    b=region((mo+pi>.8)&(y<an[1]+.32)&g,'boot'+c,.05);actif(b);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.edge_face_add() if False else None;bpy.ops.object.mode_set(mode='OBJECT')
    bm=bmesh.new();bm.from_mesh(b.data);bmesh.ops.holes_fill(bm,edges=[e for e in bm.edges if e.is_boundary],sides=0);bm.to_mesh(b.data);bm.free()
    modif(b,'REMESH',mode='VOXEL',voxel_size=.07,use_smooth_shade=True);modif(b,'SMOOTH',factor=.6,iterations=9)
    a,f=lire(b);bas=J['sol'][1];a[:,1]=np.where(a[:,1]<bas+.1,bas+.1-(bas+.1-a[:,1])*.25,a[:,1]);cx=an[0]
    b.data.vertices.foreach_set('co',(B(a)).ravel());modif(b,'DISPLACE',strength=.09,mid_level=0);hb=copie(b,'hboot'+c);HB=lire(hb) if c=='l' else HB;decimer(b,620)
    cr=[]
    for dx,dz in((-.26,1.45),(.26,1.35),(-.33,.85),(.33,.75),(-.2,-.45),(.2,-.45)):cr.append((dx,dz))
    va,fa=lire(b);va=va.tolist();fa=fa.tolist();zc=an[2]
    for dx,dz in cr:
        n0=len(va)
        for yy,r in((bas+.12,.11),(bas-.12,.07)):
            for q in range(6):va.append([cx+dx+(.12 if c=='l' else -.12)*(dz>0)+r*np.cos(q*np.pi/3),yy,zc+dz+r*np.sin(q*np.pi/3)])
        for q in range(6):e=(q+1)%6;fa+= [[n0+q,n0+e,n0+6+q],[n0+e,n0+6+e,n0+6+q]]
        fa+=[[n0+6,n0+6+q+1,n0+6+q] for q in range(1,5)]
    bpy.data.objects.remove(b);b=objet('chaussure'+c,va,fa);bz0,bz1=zc-1.1,zc+2.4
    uvs(b,lambda p,n:np.stack([.02+.96*np.clip((p[:,2]-bz0)/(bz1-bz0),0,1),(.52 if abs(n[1])<.8 or n[1]>0 else .02)+.46*(np.clip((p[:,1]-bas+.15)/1.6,0,1) if abs(n[1])<.8 or n[1]>0 else np.clip((p[:,0]-cx+.8)/1.6,0,1))],-1))
    PI['Chaussure'+K]=(b,'chaussure',K+'Foot')
    s,e,h=J[K+'Shoulder'],J[K+'Elbow'],J[K+'Wrist'];av=(repos-s)@U(e-s)/np.linalg.norm(e-s)
    ub=W_('upperarm_'+c);PI['Bras'+K]=(region((ub>.1)&(av>.22),'bras'+c,0,380),'peau',K+'UpperArm')
    main=[n for n in NB if n.endswith('_'+c) and n.split('_')[0] in('hand','index','middle','ring','pinky','thumb')]
    PI['Avant'+K]=(region(W_('lowerarm_'+c,*main)>.12,'avant'+c,0,1250),'peau',K+'LowerArm')
# UV peau membres : cylindres (bras, avant-bras, cuisses, mollets)
for i,(K,s) in enumerate((('Left',0),('Right',.5))):
    J_=J
    uvs(PI['Bras'+K][0],lambda p,n:tube(p,J[K+'Shoulder'],J[K+'Elbow'],(s+.01,.76,s+.24,.99),3.2));uvs(PI['Avant'+K][0],lambda p,n:tube(p,J[K+'Elbow']-U(J[K+'Wrist']-J[K+'Elbow'])*.4,J[K+'Wrist'],(s+.26,.51,s+.49,.99),4.9))
    uvs(PI['Cuisse'+K][0],lambda p,n:tube(p,J[K+'Knee']+[0,2.2,0],J[K+'Knee'],(s+.01,.26,s+.24,.74),3.2));uvs(PI['Mollet'+K][0],lambda p,n:tube(p,J[K+'Knee']+[0,.8,0],J[K+'Knee'],(s+.26,.26,s+.49,.49),2.2))
# ------ cuisson relief + ombres de la tenue
corps_o=objet('corps',repos[:13380],CORPS)
def cuire(bas,haut,typ,N,nom,ecart=.12):
    im=bpy.data.images.new(nom,N,N,float_buffer=False);im.colorspace_settings.name='Non-Color' if typ=='NORMAL' else 'sRGB'
    m=bpy.data.materials.new(nom);m.use_nodes=True;t=m.node_tree.nodes.new('ShaderNodeTexImage');t.image=im;m.node_tree.nodes.active=t
    for o in bas:
        o.data.materials.clear();o.data.materials.append(m)
    sc.render.engine='CYCLES';sc.cycles.samples=1 if typ=='NORMAL' else 24;sc.render.bake.margin=0;sc.render.bake.use_clear=False
    for o,h in zip(bas,haut):
        actif(o)
        if h:h.select_set(True)
        bpy.ops.object.bake(type=typ,use_selected_to_active=bool(h),cage_extrusion=ecart if h else 0,max_ray_distance=ecart*2.5 if h else 0,margin=0,use_clear=False)
    a=np.array(im.pixels[:]).reshape(N,N,4)[::-1,:,:3];return a
for o in(hm,hs):o.hide_render=False
NRM=cuire([bm_,bs_],[hm,hs],'NORMAL',1024,'relief');hm.hide_render=hs.hide_render=True
ch_=[PI['ChaussetteLeft'][0],PI['ChaussetteRight'][0]]
AO=cuire([bm_,bs_,ch_[0]],[None]*3,'AO',1024,'ombre');bm_.hide_render=bs_.hide_render=False
pe=[o for n,(o,a,_) in PI.items() if a=='peau'];AOP=cuire(pe,[None]*len(pe),'AO',512,'ombrepeau')
# positions 3D des texels
def carte(objs,N):
    T,Q=[],[]
    for o in objs:
        va,fa=lire(o);u=np.empty(len(fa)*6);o.data.uv_layers[0].data.foreach_get('uv',u);T.append(u.reshape(-1,3,2));Q.append(va[fa])
    return raster(np.concatenate(T),np.concatenate(Q),N)
C1,M1=carte([bm_],1024);C2,M2=carte([bs_],1024);C3,M3=carte([ch_[0]],1024);C4,M4=carte(pe,512)
np.savez('cartes.npz',NRM=NRM,AO=AO,AOP=AOP,C1=C1,M1=M1,C2=C2,M2=M2,C3=C3,M3=M3,C4=C4,M4=M4)
# ------ découpe rigide : chaque bout se termine en dôme centré sur l'articulation, donc rien ne s'ouvre en bougeant
import mathutils
def couper(o,n,f):
    va,fa=lire(o);w=poids(va);k=f(w,va)[fa].max(1);c=copie(o,n);bm=bmesh.new();bm.from_mesh(c.data);bm.faces.ensure_lookup_table();bmesh.ops.delete(bm,geom=[bm.faces[i] for i in np.where(~k)[0]],context='FACES')
    vu=set();il=[]
    for q in bm.faces:
        if q in vu:continue
        pile=[q];vu.add(q);c_=[]
        while pile:
            a=pile.pop();c_.append(a)
            for e in a.edges:
                for b in e.link_faces:
                    if b not in vu:vu.add(b);pile.append(b)
        il.append(c_)
    il.sort(key=len);bmesh.ops.delete(bm,geom=[q for c_ in il[:-1] if len(c_)<60 for q in c_],context='FACES')
    bm.to_mesh(c.data);bm.free();return c
def boucher(o,cond,enf=0):
    bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=1e-4);uv=bm.loops.layers.uv[0];B_={e for e in bm.edges if e.is_boundary}
    while B_:
        e=B_.pop();L=[e];pile=[e]
        while pile:
            a=pile.pop()
            for q in a.verts:
                for f in q.link_edges:
                    if f in B_:B_.discard(f);pile.append(f);L.append(f)
        c=sum((q.co for e in L for q in e.verts),mathutils.Vector())/(2*len(L))
        if not cond(IB(np.array([c]))[0]):continue
        c.z-=enf;m=bm.verts.new(c)
        for e in L:
            l=e.link_loops[0];a,b=l.vert,l.link_loop_next.vert;ua,ub=l[uv].uv.copy(),l.link_loop_next[uv].uv.copy();f=bm.faces.new((b,a,m));f.smooth=True
            for lo,u in zip(f.loops,(ub,ua,ua)):lo[uv].uv=u
    bm.to_mesh(o.data);bm.free()
def dome(o,c,axe,R,marge=0):
    """axe : du joint vers l'extérieur du morceau ; tout ce qui dépasse le joint est ramené sur une demi-sphère de rayon R"""
    va,fa=lire(o);axe=U(axe);q=va-c;h=q@axe;rho=q-h[:,None]*axe;r=np.linalg.norm(rho,axis=1);k=h>-marge
    ph=np.clip((h+marge)/R,0,np.pi/2*.97);rm=np.minimum(r,R*1.12);r2=np.where(k,rm*np.cos(ph),r);h2=np.where(k,-marge+R*np.sin(ph),h)
    va=c+rho*(r2/np.maximum(r,1e-6))[:,None]+h2[:,None]*axe;o.data.vertices.foreach_set('co',B(va).ravel())
def rayon(o,c,axe):
    va,_=lire(o);q=va-c;h=q@U(axe);k=np.abs(h)<.35;q=q-h[:,None]*U(axe);return float(np.median(np.linalg.norm(q[k],axis=1)))
def manche(o,sh,el,s_,k):
    # manche refaite en tube propre : rayon mesuré sur le tissu simulé, dôme fermé à l'épaule
    va,fa=lire(o);d=U(el-sh);e1=U(np.array([0,0,1.])-d*d[2]);e2=np.cross(d,e1);q=va-sh;h=q@d;x,y=q@e1,q@e2;n=np.hypot(x,y);ext=(q-h[:,None]*d)[:,0]*s_>.2*n;an=np.arctan2(y,x);bas=np.percentile(h[ext],98.5);NA=22
    hs=np.concatenate([np.linspace(.0,bas,10)]);med=np.array([np.median(n[ext&(np.abs(h-t)<.4)]) for t in hs]);med=np.convolve(np.pad(med,1,'edge'),[.25,.5,.25],'valid');R=np.zeros((len(hs),NA))
    for a_,t in enumerate(hs):
        for b_ in range(NA):
            w=np.exp(-((h-t)/.28)**2-(((an-2*np.pi*b_/NA+np.pi)%(2*np.pi)-np.pi)/.35)**2)*ext;R[a_,b_]=(w@n+.05*med[a_])/(w.sum()+.05)
        R[a_]=np.clip(R[a_],.86*med[a_],1.12*med[a_])
    D=5;V=[];top=med[0]*1.0
    for j_ in range(1,D+1):ph=np.pi/2*(1-j_/(D+1));V+=[sh-d*top*np.sin(ph)*.92+R[0,b_]*np.cos(ph)*(np.cos(2*np.pi*b_/NA)*e1+np.sin(2*np.pi*b_/NA)*e2) for b_ in range(NA)]
    for a_,t in enumerate(hs):V+=[sh+d*t+R[a_,b_]*(np.cos(2*np.pi*b_/NA)*e1+np.sin(2*np.pi*b_/NA)*e2) for b_ in range(NA)]
    m_=len(hs)-1;V+=[sh+d*(bas-.10)+R[m_,b_]*.90*(np.cos(2*np.pi*b_/NA)*e1+np.sin(2*np.pi*b_/NA)*e2) for b_ in range(NA)] # ourlet rentré
    nr=len(V)//NA;V.append(sh-d*top*.92);F=[]
    for a_ in range(nr-1):
        for b_ in range(NA):p,q_=a_*NA+b_,a_*NA+(b_+1)%NA;F+=[(p,p+NA,q_),(q_,p+NA,q_+NA)]
    F+=[(len(V)-1,b_,(b_+1)%NA) for b_ in range(NA)];V=np.array(V);F=np.array(F);f=V[F[60]];n_=np.cross(f[1]-f[0],f[2]-f[0]);c_=f.mean(0)-sh
    if n_@(c_-(c_@d)*d)<0:F=F[:,::-1]
    r=objet('manche'+k,V,F.tolist());uvs(r,lambda p,n:tube(p,sh-d*.9,el,R_M[k],3.1));return r
PI['Maillot']=(couper(bm_,'Maillot',lambda w,a:PT(w,'upperarm_l','upperarm_r')<.62),'tenue','UpperTorso');hyp=J['LeftHip'][1]
o=PI['Maillot'][0];va,fa=lire(o);sy_=J['LeftShoulder'][1];lm=np.interp(va[:,1],[sy_-2.2,sy_-1.4,sy_-.5,sy_-.1,sy_+.3],[1.95,1.62,1.62,1.85,2.3]);k=(va[:,1]>sy_-2.2)&(np.abs(va[:,0])>lm);va[k,0]=np.sign(va[k,0])*lm[k];o.data.vertices.foreach_set('co',B(va).ravel())
boucher(PI['Maillot'][0],lambda c:abs(c[0])>1 and c[1]>hyp+1.5);boucher(PI['Maillot'][0],lambda c:abs(c[0])<.5 and c[1]>J['Neck'][1]-1.6,.55)
o=PI['Maillot'][0];va,fa=lire(o);k=np.clip((hyp+2.0-va[:,1])/2.0,0,1);va[:,0]*=1+.07*k;va[:,2]=(va[:,2]+.1)*(1+.20*k)-.1;o.data.vertices.foreach_set('co',B(va).ravel())
ba_=copie(bs_,'Bassin');trancher(ba_,hyp-.25);va,fa=lire(ba_);k=np.clip((hyp+.7-va[:,1])/.95,0,1);va[:,0]*=1-.05*k;va[:,2]=va[:,2]*(1-.07*k);ba_.data.vertices.foreach_set('co',B(va).ravel());boucher(ba_,lambda c:c[1]<hyp+.4,.45);PI['Bassin']=(ba_,'tenue','LowerTorso')
for c,K,s_ in(('l','Left',1),('r','Right',-1)):
    sh,el,hp,kn=J[K+'Shoulder'],J[K+'Elbow'],J[K+'Hip'],J[K+'Knee']
    m_=couper(bm_,'Manche'+K,lambda w,a:(PT(w,'upperarm_'+c)>.34)&(a[:,0]*s_>1.05));c0=sh+[s_*.02,-.12,-.05];dome(m_,c0,sh-el,.93,.05);m_=manche(m_,sh,el,s_,c);trancher(PI['Bras'+K][0],sh[1]-1.0,False);
    vm,_=lire(m_);o=PI['Bras'+K][0];va,fa=lire(o);d=U(el-sh);hm=(vm-sh)@d;rm=np.linalg.norm(vm-sh-hm[:,None]*d,axis=1);H_=hm.max();q=va-sh;h=q@d;r=q-h[:,None]*d;n=np.linalg.norm(r,axis=1);lim=np.interp(h,[H_-.25,H_+.05],[rm[hm>H_-.6].min()*.86,9]);f=np.minimum(1,lim/np.maximum(n,1e-6));va=sh+h[:,None]*d+r*f[:,None];o.data.vertices.foreach_set('co',B(va).ravel())
    PI['Manche'+K]=(m_,'tenue',K+'UpperArm')
    ja_=copie(bs_,'Jambe'+K);trancher(ja_,hyp+1.1,False);trancher(ja_,0,s_>0,-.02*s_);c0=np.array([s_*1.17,hyp-.1,-.05]);dome(ja_,c0,(0,1,0),1.12,.25);boucher(ja_,lambda q:q[1]>hyp-1.6);PI['Jambe'+K]=(ja_,'tenue',K+'UpperLeg')
    for n,j,ax,mar in(('Bras',el,el-sh,.1),('Avant',el,sh-el,.1),('Cuisse',kn,kn-hp,.12),('Mollet',kn,hp-kn,.12)):
        o=PI[n+K][0];R_=rayon(o,j,ax);dome(o,j,ax,R_*(.98 if n in('Bras','Cuisse') else 1.0),mar);ax_=U(ax);boucher(o,lambda q,j=j,ax_=ax_:(q-j)@ax_>-.3)
    rentrer_=PI['Mollet'+K][0];va,fa=lire(rentrer_);me=rentrer_.data;nn=np.empty(len(va)*3);me.vertices.foreach_get('normal',nn);k=np.clip((kn[1]-.62-va[:,1])*6,0,1);me.vertices.foreach_set('co',(B(va)-nn.reshape(-1,3)*(.09*k)[:,None]).ravel())
# numéro : morceau du dos, un cheveu au-dessus
nb=couper(bm_,'Numero',lambda w,a:(np.abs(a[:,0])<1.25)&(a[:,2]<J['Waist'][2]-.2)&(a[:,1]<y1-1.0)&(a[:,1]>y1-4.0)&(PT(w,'upperarm_l','upperarm_r')<.3))
trancher(nb,y1-3.70);trancher(nb,y1-1.50,False);trancher(nb,0,True,-1.1);trancher(nb,0,False,1.1);actif(nb);modif(nb,'DISPLACE',strength=.018,mid_level=0);nb.data.uv_layers.remove(nb.data.uv_layers[0])
uvs(nb,lambda p,n:np.clip(np.stack([.5-p[:,0]/2.3,(p[:,1]-(y1-3.75))/2.3],-1),0,1));PI['Numero']=(nb,'numero','UpperTorso')
OUT={}
for n,(o,a,r) in PI.items():
    va,fa=lire(o);u=np.empty(len(fa)*6);o.data.uv_layers[0].data.foreach_get('uv',u);OUT[n+'_v'],OUT[n+'_f'],OUT[n+'_u']=va,fa,u.reshape(-1,3,2);print(n,a,r,len(fa))
np.savez('pieces.npz',**OUT);np.savez('hboot.npz',v=HB[0],an=J['LeftAnkle'],bas=J['sol'][1]);json.dump({'pieces':{n:[a,r] for n,(o,a,r) in PI.items()},'joints':{k:list(map(float,q)) for k,q in J.items()}},open('pieces.json','w'))
print('total',sum(len(OUT[n+'_f']) for n in PI),{k:np.round(q,2).tolist() for k,q in J.items()},time.time()-t0)
