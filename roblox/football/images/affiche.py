import re
src=open('/tmp/claude-0/s/319029423334/scratchpad/cle/scene.py').read()
a=src.index("pieces(lire('Village'))"); b=src.index("# La caméra est devant les coureurs")
src=src.replace("'Fabric': 6","'Fabric': 22").replace(".default_value = .35; bu",".default_value = .16; bu")
src=src.replace('(-.35 if','(.38 if');exec(src[:src.index("pieces(lire('Village'))")]+src[src.index('# ---------- personnages articulés'):src.index('# La caméra est devant les coureurs')])
I='/tmp/claude-0/s/319029423334/scratchpad/fimg/'
ids=json.load(open('/tmp/claude-0/s/319029423334/scratchpad/fv/ids.json'))
def matimg(nom,c=(1,1,1),emis=0,alpha=True):
    m=bpy.data.materials.new(nom);m.use_nodes=True;n=m.node_tree;p=n.nodes['Principled BSDF'];t=n.nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(I+nom+'.png',check_existing=True)
    x=n.nodes.new('ShaderNodeMix');x.data_type='RGBA';x.blend_type='MULTIPLY';x.inputs[0].default_value=1;x.inputs[7].default_value=(*lin(c),1);n.links.new(t.outputs[0],x.inputs[6]);n.links.new(x.outputs[2],p.inputs['Base Color']);p.inputs['Roughness'].default_value=.85
    if alpha:n.links.new(t.outputs[1],p.inputs['Alpha'])
    if emis:n.links.new(x.outputs[2],p.inputs['Emission Color']);p.inputs['Emission Strength'].default_value=emis
    return m
CM={}
F={'Front':(0,0,-1),'Back':(0,0,1),'Left':(-1,0,0),'Right':(1,0,0),'Top':(0,1,0),'Bottom':(0,-1,0)}
def plan(M,w,h,uv,m):
    me=bpy.data.meshes.new('pl');me.from_pydata([(-w/2,-h/2,0),(w/2,-h/2,0),(w/2,h/2,0),(-w/2,h/2,0)],[],[(0,1,2,3)]);u=me.uv_layers.new();
    for i,q in enumerate(uv):u.data[i].uv=q
    me.materials.append(m);o=bpy.data.objects.new('pl',me);sc.collection.objects.link(o);o.matrix_world=R@M;return o
for q in json.load(open('/tmp/claude-0/s/319029423334/scratchpad/fv/stade.json')):
    M=cf(q['cf'])
    if q['t']<.9: poser(cyl if q.get('sh')=='Cylinder' else cube,M,q['s'],mat(q['c'],q['m'],q['t']))
    for x in (q['x'] if isinstance(q['x'],list) else []):
        if x['f'] not in F: continue
        n=F[x['f']];s=q['s'];w,h=(s[2],s[1]) if n[0] else (s[0],s[2]) if n[1] else (s[0],s[1])
        O=A(math.pi if n[2]<0 else 0,'Y') if n[2] else A(n[0]*math.pi/2,'Y') if n[0] else A(-n[1]*math.pi/2,'X')
        O=T(*(n[i]*s[i]*.505 for i in range(3)))@O
        if 'pub' in x: k=('pub',);nom,c,e=('pub',(1,1,1),1.4);v0=1-(x['pub']+1)/8;uv=[(0,v0),(1,v0),(1,v0+.125),(0,v0+.125)]
        else:
            nom=ids[re.sub(r'\D','',x['i'])];c=tuple(x['c']);k=(nom,tuple(round(v,1) for v in c));e=.25 if 'foule' in nom else 0;a0=(x.get('ou') or 0)/x['u'];uw,vh=w/x['u'],h/x['v'];uv=[(a0,1-vh),(a0+uw,1-vh),(a0+uw,1),(a0,1)]
        if k not in CM: CM[k]=matimg(nom,c,e)
        plan(M@O,w,h,uv,CM[k])
# ballon : vraies coutures (20 hexagones, 12 pentagones)
def ballon(p,r,rot):
    P.primitive_ico_sphere_add(subdivisions=8,radius=1);o=bpy.context.object;me=o.data;import numpy as np
    g=(1+5**.5)/2;V5=np.array([v for a in(-1,1) for b in(-g,g) for v in((0,a,b),(a,b,0),(b,0,a))],float);V5/=np.linalg.norm(V5[0])
    H=[]
    for i in range(12):
        for j in range(i):
            for k in range(j):
                if min(V5[i]@V5[j],V5[j]@V5[k],V5[i]@V5[k])>.4:H.append((V5[i]+V5[j]+V5[k]))
    H=np.array(H);H/=np.linalg.norm(H,axis=1)[:,None]
    v=np.empty(len(me.vertices)*3);me.vertices.foreach_get('co',v);v=v.reshape(-1,3)
    d=np.concatenate([v@V5.T/.9393,v@H.T/.9149],1);so=np.sort(d,1);e=so[:,-1]-so[:,-2];k=1-.028*np.clip(1-e/.045,0,1)**1.5
    me.vertices.foreach_set('co',(v*k[:,None]).ravel());f=np.empty(len(me.polygons)*3,int);me.polygons.foreach_get('vertices',f);f=f.reshape(-1,3)
    c=v[f].mean(1);dc=np.concatenate([c@V5.T/.9393,c@H.T/.9149],1);so=np.sort(dc,1);i=np.where(so[:,-1]-so[:,-2]<.007,2,np.where(dc.argmax(1)<12,1,0))
    for m in(mat((.97,.97,.98),'SmoothPlastic',0),mat((.05,.06,.1),'SmoothPlastic',0),mat((.32,.33,.38),'Fabric',0)):me.materials.append(m)
    me.polygons.foreach_set('material_index',i);me.polygons.foreach_set('use_smooth',[True]*len(i));o.matrix_world=R@T(*p)@A(rot[0],'X')@A(rot[1],'Z')@Matrix.Scale(r,4)
def joueur(x,z,cap,c,short,bas,peau,chev,pose,num,ecu,hum='mechant',roulis=0,e=1,y=0):
    global membre,visage
    M=T(x,y,z)@A(cap,'Y')@Matrix.Scale(e,4)@T(0,2.25,0)@A(roulis,'Z')@A(pose['pique'],'X');bloc(M,(1.95,.5,1),short,'Fabric',.1);B=M@A(pose.get('vrille',0),'Y')
    bloc(B@T(0,.98,0),(2,1.55,1.02),c,'Fabric',.14);bloc(B@T(0,1.72,0),(1,.16,1.06),(.95,.95,.97),'Fabric',.05)
    for s in(-1,1):bloc(B@T(.8*s,.98,-.5),(.12,1.45,.06),(.95,.95,.97),'Fabric',.02)
    if ecu:plan(B@T(.42,1.2,-.53)@A(math.pi,'Y'),.72,.78,[(0,0),(1,0),(1,1),(0,1)],matimg(ecu))
    t=B@T(0,2.38,0)@A(-pose['pique']*.8,'X')@A(pose.get('tete',0),'Y');bloc(t,(1.2,1.2,1.2),peau,b=.24);visage(t,peau,hum)
    for cc,s in(('jg',-1),('jd',1)):
        q=pose[cc];m=M@T(.5*s,-.2,0)@A((q[2] if len(q)>2 else 0)*s,'Z')@A(q[0],'X');bloc(m@T(0,-.3,0),(1.0,.75,1.02),short,'Fabric',.12);bloc(m@T(0,-.7,0),(.9,.5,.9),peau,'SmoothPlastic',.1)
        m=m@T(0,-.92,0)@A(q[1],'X');bloc(m@T(0,-.4,0),(.93,.95,.93),bas,'Fabric',.12);bloc(m@T(0,-.12,0),(.96,.14,.96),(.95,.95,.97),'Fabric',.05);bloc(m@T(0,-.93,-.12),(.98,.34,1.3),(.72,1,.12) if ecu else (.95,.95,.95),'SmoothPlastic',.12)
        for i in(-.3,.3):
            for k in(-.5,.25):bloc(m@T(i,-1.14,k),(.14,.14,.14),(.1,.1,.12),b=.03)
    for cc,s in(('bg',-1),('bd',1)):
        q=pose[cc];m=B@T(1.42*s,1.6,0)@A(q[2]*s,'Z')@A(q[0],'X');bloc(m@T(0,-.36,0),(.95,.85,.95),c,'Fabric',.13);bloc(m@T(0,-.74,0),(.97,.12,.97),(.95,.95,.97),'Fabric',.04);m=m@T(0,-.9,0)@A(q[1],'X');bloc(m@T(0,-.42,0),(.84,1.05,.84),peau,'SmoothPlastic',.16)
    random.seed(chev[1]);bloc(t@T(0,.45,.1),(1.32,.45,1.24),chev[0],'Fabric',.18);bloc(t@T(0,.1,.5),(1.3,.9,.4),chev[0],'Fabric',.15)
    for i in range(18):bloc(t@T(random.uniform(-.55,.55),.66,random.uniform(-.6,.5))@A(random.uniform(-.6,.6),'Z')@A(random.uniform(-.2,1.1),'X'),(.28,.5,.26),chev[0],'Fabric',.1)
FRAPPE=dict(pique=.16,vrille=-.38,tete=.25,jg=(-.3,-.35,.05),jd=(1.35,-.18,.1),bg=(.25,.35,1.15),bd=(-.6,.3,1.0))
GLISSE=dict(pique=1.0,vrille=.2,tete=0,jg=(.75,-1.5,.25),jd=(.6,-.05,.1),bg=(-.9,.5,-.5),bd=(-.5,.5,.6))
src2=None;C=COURSE(1);C2=COURSE(-1)
carre=mode=='icone';z0=52
joueur(1.2 if not carre else .9,z0,.12,(.06,.3,.95),(.96,.96,.98),(.06,.3,.95),(.62,.41,.28),((.05,.04,.05),4),FRAPPE,10,'ecu1',roulis=-.16)
if not carre:
    joueur(-6.6,z0+4.5,-.35,(.9,.08,.12),(.08,.08,.1),(.9,.08,.12),(.93,.76,.6),((.5,.28,.1),7),C,4,None)
    joueur(9.5,z0+6,.3,(.9,.08,.12),(.08,.08,.1),(.9,.08,.12),(.42,.28,.2),((.05,.04,.05),2),C2,5,None)
    joueur(-13,z0+17,0,(.06,.3,.95),(.96,.96,.98),(.06,.3,.95),(.86,.66,.48),((.75,.55,.25),12),C2,7,None)
    joueur(17,z0+22,0,(.06,.3,.95),(.96,.96,.98),(.06,.3,.95),(.94,.78,.62),((.3,.16,.08),5),C,9,None)
else: joueur(-3.6,z0+5,-.3,(.9,.08,.12),(.08,.08,.1),(.9,.08,.12),(.93,.76,.6),((.5,.28,.1),7),C,4,None)
bx=(2.35,2.75,z0-7.4) if not carre else (1.75,1.75,z0-4.4)
ballon(bx,1.0 if not carre else .95,(.5,.4))
random.seed(5);he=mat((.2,.55,.12),'Fabric',0);te=mat((.25,.16,.09),'Fabric',0)
for i in range(150):
    d=random.uniform(.03,.11);k=random.random();poser(cube,T(1.6+(bx[0]-1.6)*k+random.gauss(0,.7),abs(random.gauss(.3+k*1.6,.7)),z0-2-5*k+random.gauss(0,.6))@A(random.random()*3,'X')@A(random.random()*3,'Z'),(d*.5,d*2.2,d*.4),he if i%4 else te)
w=bpy.data.worlds.new('w');sc.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.05,.09,.24,1);w.node_tree.nodes['Background'].inputs[1].default_value=.9
def lampe(t,p,e,c,vers=None,taille=1):
    l=bpy.data.lights.new('l',t);l.energy=e;l.color=c;o=bpy.data.objects.new('l',l);sc.collection.objects.link(o);o.location=R@Vector(p)
    if t=='AREA':l.size=taille
    if t=='SPOT':l.spot_size=1.6;l.shadow_soft_size=1.5
    if vers:o.rotation_euler=(R@Vector(vers)-o.location).to_track_quat('-Z','Y').to_euler()
lampe('AREA',(-9,12,z0-16),2300,(1,.95,.88),(0,3,z0),7)
lampe('AREA',(13,11,z0+9),15000,(.55,.78,1),(0,3,z0),6);lampe('AREA',(-14,12,z0+12),12000,(.9,.95,1),(0,3,z0),6)
for x in(-70,70):
    for z in(20,110):lampe('SPOT',(x,75,z),900000,(.92,.96,1),(0,0,70))
lampe('AREA',(0,60,100),170000,(.85,.92,1),(0,20,175),60)
c=bpy.data.cameras.new('c');cam=bpy.data.objects.new('c',c);sc.collection.objects.link(cam);sc.camera=cam
de,vers,c.lens=((-1.2,1.15,z0-13.4),(-.6,5.0,z0),25) if not carre else ((-.6,1.1,z0-9.2),(.45,3.7,z0),33)
cam.location=R@Vector(de);cam.rotation_euler=(R@Vector(vers)-cam.location).to_track_quat('-Z','Y').to_euler()
c.dof.use_dof=True;c.dof.focus_distance=14.2 if not carre else 10.5;c.dof.aperture_fstop=.4;c.clip_end=3000
sc.render.engine='CYCLES';sc.cycles.samples=ech;sc.cycles.use_denoising=True;sc.cycles.max_bounces=4;sc.render.resolution_x,sc.render.resolution_y=W,H;sc.view_settings.view_transform='AgX'
try:sc.view_settings.look='AgX - Punchy'
except Exception as x:print(x)
sc.view_settings.exposure=.3;sc.render.filepath=sortie;bpy.ops.render.render(write_still=True);print('fini')
