# Pose les athlètes, fabrique maillot + short par simulation de tissu, enregistre tout en npz
import sys;sys.path.insert(0,'/tmp/claude-0/s/319029423334/scratchpad/corps')
from base import *
import bpy,bmesh,time
from scipy.spatial import cKDTree
U=lambda d:np.array(d,float)/np.linalg.norm(d)
def aligner(a,b):
    a,b=U(a),U(b);x=np.cross(a,b);s=np.linalg.norm(x);return np.eye(3) if s<1e-6 else rot(x,np.degrees(np.arctan2(s,a@b)))
def pose_de(v,bras,jambe,coude=14):
    p={}
    for c,s in(('l',1),('r',-1)):
        J=lambda n:joint(v,c+'-'+n)
        G1=aligner(J('elbow')-J('shoulder'),(s*np.sin(np.radians(bras)),-np.cos(np.radians(bras)),0))
        G2=aligner(J('hand')-J('elbow'),(s*np.sin(np.radians(bras*.7)),-np.cos(np.radians(bras*.7)),np.sin(np.radians(coude))))
        G2=G2@rot(J('hand')-J('elbow'),-s*38)   # paume vers la cuisse
        p['upperarm_'+c]=G1;p['lowerarm_'+c]=G1.T@G2
        H1=aligner(J('knee')-J('upper-leg'),(s*np.sin(np.radians(jambe)),-1,0));H2=aligner(J('ankle')-J('knee'),(s*np.sin(np.radians(jambe*.5)),-1,-.02))
        p['thigh_'+c]=H1;p['calf_'+c]=H1.T@H2;p['foot_'+c]=H2.T
        for f in('index','middle','ring','pinky'):
            for k in(1,2,3):
                n=f'{f}_0{k}_{c}';h,t=RIG[n]['head']['cube_name'][6:],RIG[n]['tail']['cube_name'][6:];d=U(joint(v,t)-joint(v,h));a=U(np.cross(d,U(J('hand')-J('elbow'))+[0,0,1e-3]))
                # plier vers la paume : axe = travers de la main
                tr=U(joint(v,c+'-finger-2-1')-joint(v,c+'-finger-5-1'));p[n]=rot(tr,-s*(16+6*k))
    return p
if __name__=='__main__':
    v=corps({'african':.4,'caucasian':.6});t0=time.time()
    sim,_=poser(v,pose_de(v,38,9));repos,_=poser(v,pose_de(v,11,3))
    bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;sc.gravity=(0,0,-9.8)
    B=lambda a:np.stack([a[:,0],-a[:,2],a[:,1]],1);IB=lambda a:np.stack([a[:,0],a[:,2],-a[:,1]],1)
    e=.1 # dm -> m
    def objet(n,vv,ff):
        me=bpy.data.meshes.new(n);me.from_pydata(vv.tolist(),[],[list(map(int,f)) for f in ff]);o=bpy.data.objects.new(n,me);sc.collection.objects.link(o);return o
    co=objet('corps',B(sim)*e,CORPS);co.modifiers.new('c','COLLISION');co.collision.thickness_outer=.004;co.collision.cloth_friction=12
    idx={n:i for i,n in enumerate(NB)}
    w=lambda *n:sum(P[:,idx[k]] for k in n)
    torse=w('spine_01','spine_02','spine_03','clavicle_l','clavicle_r','neck_01','pelvis');bras=w('upperarm_l','upperarm_r');cuisse=w('thigh_l','thigh_r')
    y=sim[:,1];jp=joint(sim,'pelvis')[1]
    # avancement le long du bras (0 épaule, 1 coude)
    av=np.zeros(len(v))
    for c in 'lr':
        a,b=joint(sim,c+'-shoulder'),joint(sim,c+'-elbow');d=b-a;m=w('upperarm_'+c,'lowerarm_'+c,'hand_'+c)>.3;av[m]=((sim[m]-a)@d/(d@d))
    cou=joint(sim,'neck')if 'joint-neck' in G else (joint(sim,'l-clavicle')+joint(sim,'r-clavicle'))/2
    tete=w('head')
    jambe_haut=joint(sim,'l-upper-leg')[1];genou=joint(sim,'l-knee')[1]
    dcou=np.linalg.norm((sim-(cou+[0,.55,-.1]))*[1,1.35,1],axis=1)
    maillot=(torse+bras+cuisse>.6)&(av<.62)&(tete<.05)&(dcou>.92)&(y>jambe_haut-1.0)
    short=((torse+cuisse)>.6)&(y<jambe_haut+1.05)&(y>genou+.95)&(bras<.1)&(np.abs(sim[:,0])<2.6)
    def vetement(n,mask,gonfle,iters,frames,pince):
        fs=[f for f in CORPS if all(mask[i] for i in f)];us=sorted({i for f in fs for i in f});r={a:i for i,a in enumerate(us)}
        me=bpy.data.meshes.new(n);me.from_pydata((B(sim[us])*e).tolist(),[],[[r[i] for i in f] for f in fs]);o=bpy.data.objects.new(n,me);sc.collection.objects.link(o);bpy.context.view_layer.objects.active=o;o.select_set(True)
        bm=bmesh.new();bm.from_mesh(me)
        # garder la plus grande pièce
        il=[];vu=set()
        for q in bm.verts:
            if q in vu:continue
            pile=[q];c=[]
            vu.add(q)
            while pile:
                a=pile.pop();c.append(a)
                for ed in a.link_edges:
                    b=ed.other_vert(a)
                    if b not in vu:vu.add(b);pile.append(b)
            il.append(c)
        il.sort(key=len);[bm.verts.remove(q) for c in il[:-1] for q in c]
        for _ in range(iters):bmesh.ops.smooth_vert(bm,verts=[q for q in bm.verts if not q.is_boundary],factor=.5,use_axis_x=True,use_axis_y=True,use_axis_z=True)
        bm.normal_update()
        for q in bm.verts:q.co+=q.normal*gonfle(IB(np.array([q.co])/e)[0],q.normal)*e
        bm.to_mesh(me);bm.free()
        s=o.modifiers.new('s','SUBSURF');s.levels=2;s.render_levels=2;bpy.ops.object.modifier_apply(modifier='s')
        g=o.vertex_groups.new(name='pin')
        for q in me.vertices:
            k=pince(IB(np.array([q.co])/e)[0])
            if k>0:g.add([q.index],k,'REPLACE')
        c=o.modifiers.new('t','CLOTH');st=c.settings;st.quality=6;st.mass=.18;st.tension_stiffness=st.compression_stiffness=14;st.shear_stiffness=6;st.bending_stiffness=.25;st.air_damping=2;st.vertex_group_mass='pin';st.use_dynamic_mesh=False
        c.collision_settings.distance_min=.004;c.collision_settings.collision_quality=3;c.point_cache.frame_end=frames;return o
    cy=cou[1]
    ceinture=jambe_haut+.75
    s=vetement('short',short,lambda p,n:.09+.46*np.clip((ceinture-p[1])/2.6,0,1)**.8,4,40,lambda p:1. if p[1]>ceinture-.1 else 0)
    for f in range(1,41):sc.frame_set(f)
    bpy.context.view_layer.objects.active=s;bpy.ops.object.modifier_apply(modifier='t');s.modifiers.new('c','COLLISION');s.collision.thickness_outer=.005;s.collision.cloth_friction=8
    sc.frame_set(1)
    m=vetement('maillot',maillot,lambda p,n:.10+.38*np.clip((cy-.9-p[1])/2.6,0,1)+(.20 if abs(p[0])>2.15 and p[1]>2 else 0),6,46,lambda p:1. if np.linalg.norm((p-(cou+[0,.55,-.1]))*[1,1.35,1])<1.16 else 0)
    for f in range(1,47):sc.frame_set(f)
    dg=bpy.context.evaluated_depsgraph_get();out={}
    arbre=cKDTree(sim[:13380])
    for o in(m,s):
        ev=o.evaluated_get(dg).data;a=np.empty(len(ev.vertices)*3);ev.vertices.foreach_get('co',a);a=IB(a.reshape(-1,3)/e);f=np.array([list(q.vertices) for q in ev.polygons])
        d,i=arbre.query(a,k=8);k=1/(d+.05)**2;k/=k.sum(1,keepdims=True);poids=(P[i]*k[...,None]).sum(1)
        out[o.name+'_v'],out[o.name+'_f'],out[o.name+'_p']=a,f,poids;print(o.name,len(a),len(f),'z',np.ptp(a,0))
    np.savez('tenue.npz',sim=sim,repos=repos,v=v,**out);print('temps',time.time()-t0)
