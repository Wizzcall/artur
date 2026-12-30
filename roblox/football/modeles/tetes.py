import sys;sys.path.insert(0,'/tmp/claude-0/s/319029423334/scratchpad/corps')
exec(open('/tmp/claude-0/s/319029423334/scratchpad/corps/pieces.py').read().split("# ------ tenue haute")[0])
q=int(sys.argv[1]);k_=lambda n:('nose/nose-'+n)
VAR=[({'caucasian':1},{'chin/chin-width-incr':.4,'chin/chin-prominent-incr':.3,'cheek/l-cheek-bones-incr':.4,'cheek/r-cheek-bones-incr':.4,'eyebrows/eyebrows-trans-down':.3}),
({'african':1},{'head/head-oval':.3,'chin/chin-prominent-incr':.3,'cheek/l-cheek-bones-incr':.3,'cheek/r-cheek-bones-incr':.3}),
({'asian':1},{'chin/chin-width-incr':.5,'head/head-rectangular':.3,'nose/nose-scale-depth-incr':.3}),
({'african':.5,'caucasian':.5},{'chin/chin-width-incr':.6,'head/head-square':.35,'nose/nose-hump-incr':.3}),
({'caucasian':.85,'asian':.15},{'head/head-triangular':.25,'nose/nose-point-up':.3,'chin/chin-height-incr':.2})][q]
PEAU=[(226,178,148),(98,62,45),(220,176,140),(158,106,76),(238,198,174)][q];LEVRE=[(190,112,100),(108,60,52),(196,122,106),(142,82,68),(206,128,118)][q]
CHV=[(46,30,20),(14,11,10),(16,14,15),(18,13,11),(150,104,56)][q];IRIS=[(92,70,44),(42,26,16),(40,26,18),(66,44,26),(86,120,138)][q];BARBE=[.42,.3,.08,.9,.22][q];STYLE=q
can=corps({'caucasian':1});VAR[1].update({f'eyes/{c}-eye-height2-decr':.75 for c in 'lr'});vv=corps(*VAR);pos,Mv=poser(vv,pose_de(vv,11,3));h=RIG['neck_01']['head'];R,t=Mv['neck_01'];dec=J['Neck']-(R@joint(vv,h['cube_name'][6:])+t);pos=pos+dec
w=P[:,ix['head']]+P[:,ix['neck_01']]
cc_=(joint(vv,'l-clavicle')+joint(vv,'r-clavicle'))/2+dec+[0,.55,-.1];dc_=np.linalg.norm((pos-cc_)*[1,1.35,1],axis=1);kk=np.clip((dc_-.86)/.12,0,1)*(P[:,ix['head']]<.5);pos=pos-np.stack([pos[:,0]*.06,0*kk+.10,(pos[:,2]-.1)*.06],1)*kk[:,None];w=np.where((P[:,ix['head']]>.5)|(dc_<1.13),np.maximum(w,.2),0)
fs=[(f,u) for (g,f),u in zip(F,FU) if g=='body' and (min(w[i] for i in f)>.12) and not(UV[u].mean(0)[0]>.75 and UV[u].mean(0)[1]<.13)]
yeux=[(f,u) for (g,f),u in zip(F,FU) if g in('helper-l-eye','helper-r-eye')]
# îlots UV
par={}
def rac(a):
    while par.setdefault(a,a)!=a:a=par[a]
    return a
for f,u in fs:
    for a in u[1:]:par[rac(a)]=rac(u[0])
il={}
for i,(f,u) in enumerate(fs):il.setdefault(rac(u[0]),[]).append(i)
il=sorted(il.values(),key=len,reverse=True);NUV={}
gx,gy=.02,.62;hl=0;ech=None
for k,l in enumerate(il):
    a=np.array(sorted({x for i in l for x in fs[i][1]}));c=UV[a]
    c=np.stack([c[:,1],c[:,0]],1) if k==0 else c;m=c.min(0);d=np.ptp(c,0)
    if k==0:ech=min(.96/d[0],.58/d[1]);n=(c-m)*ech+[.02,.02]
    else:
        e=min(ech*.9,.3/max(d.max(),1e-6));n=(c-m)*e
        if gx+d[0]*e>.98:gx=.02;gy+=hl+.02;hl=0
        n+= [gx,gy];gx+=d[0]*e+.02;hl=max(hl,d[1]*e)
    for x,z in zip(a,n):NUV[x]=z
print('ilots',[len(l) for l in il][:8])
RY=(.80,.80,.98,.98)
def batir(n,faces,p,uvf):
    us=sorted({i for f,_ in faces for i in f});r={a:i for i,a in enumerate(us)};o=objet(n,p[us],[[r[i] for i in f] for f,_ in faces]);l=o.data.uv_layers.new(name='UVMap');l.data.foreach_set('uv',np.array([uvf(i,x) for f,u in faces for i,x in zip(f,u)]).ravel());
    at=o.data.attributes.new('can','FLOAT_VECTOR','POINT');at.data.foreach_set('vector',can[us].ravel());return o
o=batir('tete',fs,pos,lambda i,x:NUV[x]);full=copie(o,'plein')if 'copie' in dir() else None
def can_de(o):
    a=np.empty(len(o.data.vertices)*3);o.data.attributes['can'].data.foreach_get('vector',a);return a.reshape(-1,3)
def tri(o):
    va,fa=lire(o);u=np.empty(len(fa)*6);o.data.uv_layers['UVMap'].data.foreach_get('uv',u);return va,fa,u.reshape(-1,3,2)
o2=o.copy();o2.data=o.data.copy();sc.collection.objects.link(o2);modif(o2,'TRIANGULATE');va,fa,u=tri(o2);cc=can_de(o2)
N=1024;C,M=raster(u,cc[fa],N)
# occlusion
im=bpy.data.images.new('ao',N,N);m=bpy.data.materials.new('ao');m.use_nodes=True;tx=m.node_tree.nodes.new('ShaderNodeTexImage');tx.image=im;m.node_tree.nodes.active=tx;o2.data.materials.append(m);o.hide_render=True;actif(o2);sc.render.engine='CYCLES';sc.cycles.samples=32;sc.world=bpy.data.worlds.new('w');sc.world.light_settings.distance=.6
bpy.ops.object.bake(type='AO',margin=0);AOt=np.array(im.pixels[:]).reshape(N,N,4)[::-1,:,0];AOt=ndimage.gaussian_filter(AOt,1.2)
X,Y_,Z_=np.abs(C[...,0]),C[...,1],C[...,2];ss=lambda a,b,x:np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
lin=lambda c:np.array(c,float)/255
def ligne(z):return np.interp(z,[-1.2,-.5,-.2,.05,.25,.42,.58,.72,.86,1.05,1.3,1.5],[7.5,7.42,7.5,7.72,7.98,8.25,8.05,8.08,8.42,8.72,8.80,8.84])
nz=bruit3(C,14,1);nf=bruit3(C,60,2,2);nn_=bruit3(C,3.5,3)
H=(Y_-ligne(Z_)+.05*nz)
im_=np.ones((N,N,3))*lin(PEAU);im_*=(1+.028*nn_[...,None]+.018*nz[...,None]+.014*nf[...,None])
rouge=np.exp(-((X-.42)**2/.03+(Y_-7.95)**2/.03))*(Z_>1)+1.0*np.exp(-(X**2/.02+(Y_-7.82)**2/.012))*(Z_>1.5)+.7*(X>.80)*(np.abs(Y_-8.1)<.35)
im_*=1-rouge[...,None]*np.array([.0,.075,.075])*(1.2 if q in(0,2,4) else .6)
ombre=np.exp(-((X-.3)**2/.05+(Y_-8.08)**2/.006))*(Z_>1);im_*=1-.10*ombre[...,None]
# barbe
bb=ss(0,.12,7.80-.9*np.clip(X-.35,0,1)*0+np.interp(X,[0,.28,.45,.6,.78],[-.09,-.10,-.10,.05,.32])-Y_)*ss(-.15,.1,Z_-.62)*ss(-.1,.12,Y_-7.02);lm=((X/.25)**2+((Y_-7.54)/.095)**2<1.)
bb=bb*~lm;grain=.55+.45*np.clip(nf*1.1+.3,0,1.4)
im_=im_*(1-(bb*BARBE*grain*.8)[...,None])+lin(CHV)*(bb*BARBE*grain*.8)[...,None]
# lèvres
hu=.075*np.sqrt(np.clip(1-(X/.235)**2,0,1))*(1-.18*np.exp(-(X/.045)**2));hd=.09*np.sqrt(np.clip(1-(X/.215)**2,0,1));dl=np.where(Y_>7.545,(Y_-7.545)/np.maximum(hu,1e-3),(7.545-Y_)/np.maximum(hd,1e-3));l=ss(1.25,.55,dl)*(Z_>1.38)*(X<.24)
im_=im_*(1-((.35 if q==2 else .62)*l)[...,None])+lin(LEVRE)*(((.35 if q==2 else .62)*l)*(1+.05*nz))[...,None];tr=np.exp(-((Y_-7.545)/.010)**2)*(X<.20)*(Z_>1.3);im_*=1-.45*tr[...,None]
# sourcils + cils
xb=(X-.10)/.42;ys=8.375+.085*np.sin(np.clip(xb,0,1)*2.1)-.035*np.clip(xb,0,1);e=.040*np.clip(1.15-xb*.75,.2,1);s=ss(1.5,.35,np.abs(Y_-ys)/e)*(xb>-.04)*(xb<1.03)*(Z_>.9);str_=np.clip(.78+.22*bruit3(C*[1,.35,1],70,11,2),.35,1);im_=im_*(1-(.86*s*str_)[...,None])+lin(CHV)*.8*(.86*s*str_)[...,None]
d=np.sqrt(((X-.30)/.175)**2+((Y_-8.215)/.092)**2);cil=np.exp(-((d-1)/.13)**2)*(Z_>1.2)*(.35+.65*(Y_>8.21));im_*=1-.62*cil[...,None]
# cuir chevelu
r=ss(-.09,.10,H);im_=im_*(1-(r*.93)[...,None])+lin(CHV)*(r*.93*(1+.1*nf))[...,None]
ao=np.clip(AOt,0,1);im_*=(.42+.58*ao**.9)[...,None]
# yeux
ex,ey,ez=J['Neck']*0,0,0
ov=batir('yeux',yeux,pos,lambda i,x:(0,0));modif(ov,'TRIANGULATE');va2,fa2=lire(ov);U2=[]
cl,cr=pos[groupe('helper-l-eye')].mean(0),pos[groupe('helper-r-eye')].mean(0);ray=np.ptp(pos[groupe('helper-l-eye')],0)[0]/2;garder=[]
for f in fa2:
    p=va2[f];c=cl if p[:,0].mean()>0 else cr
    if p[:,2].mean()>c[2]-.01:garder.append(f);U2.append([[RY[0]+.09+.085*(a[0]-c[0])/ray,RY[1]+.09+.085*(a[1]-c[1]-.0)/ray] for a in p])
fa2=np.array(garder);U2=np.array(U2);yy,xx=np.mgrid[0:N,0:N]+.5;rx,ry=(xx/N-RY[0]-.09)/.085,((1-yy/N)-RY[1]-.09)/.085;rr=np.hypot(rx,ry);zone=(xx/N>.79)&(1-yy/N>.79)
oe=np.ones((N,N,3))*lin((226,220,214))*(1-.18*np.clip(rr-.4,0,1))[...,None];an=np.arctan2(ry,rx);oe=np.where((rr<.54)[...,None],lin(IRIS)*(.75+.5*np.clip(rr/.54,0,1)+.12*np.sin(an*23)*(rr>.2))[...,None]*(1-.6*ss(.44,.54,rr))[...,None],oe);oe=np.where((rr<.2)[...,None],.02,oe);oe=np.where((np.hypot(rx-.13,ry-.17)<.075)[...,None],1.,oe);oe*=(1-.35*ss(-.1,.75,ry))[...,None]
im_=etendre(np.clip(im_,0,1),M,30);im_=np.where(zone[...,None],oe,im_);Image.fromarray((np.clip(im_,0,1)*255).astype('uint8')).save(f'tete{q}.png')
decimer(o,5000);va,fa,u=tri(o)
n=len(va);TV=np.r_[va,va2];TF=np.r_[fa,fa2+n];TU=np.r_[u,U2]
# ------ cheveux
if True:
    h=batir('chev',[(f,x) for f,x in fs if min(can[i][1]-ligne(can[i][2]) for i in f)>-.10 and np.abs(can[f][:,0]).mean()<.86],pos,lambda i,x:NUV[x]);modif(h,'SUBSURF',levels=2);cn=can_de(h);a,_f=lire(h) if False else (None,None)
    me=h.data;a=np.empty(len(me.vertices)*3);me.vertices.foreach_get('co',a);a=IB(a.reshape(-1,3));no=np.empty_like(a).ravel();me.vertices.foreach_get('normal',no);no=IB(no.reshape(-1,3))
    hh=cn[:,1]-ligne(cn[:,2]);top=ss(8.55,9.05,cn[:,1]);av=ss(.4,1.35,cn[:,2]);b=bruit3(cn*[1,1,.28],9,5,2);b2=bruit3(cn,7,6,1)
    T,co,am,dirr=[(.05,.19,.22,[0,.3,.3]),(.05,.17,.55,[0,.1,0]),(.06,.22,.24,[0,.1,.5]),(.035,.075,.25,[0,0,0]),(.06,.22,.24,[0,.6,.35])][STYLE]
    ep=(T+(co-T)*top+(.10*av*top if STYLE in(0,4) else 0))*(1+am*np.clip(b2 if STYLE==1 else b,-1.6,1.6));ep*=ss(-.03,.26,hh);ep-=.02*(1-ss(-.02,.10,hh))
    a=a+no*ep[:,None]+np.array(dirr)*(ep*top)[:,None]*.8
    me.vertices.foreach_set('co',B(a).ravel());h.data.update();h2=h.copy();h2.data=h.data.copy();sc.collection.objects.link(h2);modif(h2,'TRIANGULATE');va3,fa3,u3=tri(h2);Ch,Mh=raster(u3,can_de(h2)[fa3],512)
    decimer(h,2000 if STYLE!=3 else 700);va3,fa3,u3=tri(h)
    st=bruit3(Ch*[1,1,.12],26,8,2) if STYLE not in(1,3) else bruit3(Ch,20,8,2);Hh=Ch[...,1]-ligne(Ch[...,2]);col=np.clip(lin(CHV)*(1+.34*st)[...,None]+.02*np.clip(st,0,2)[...,None],0,1);al=np.clip(ss(-.03,.16,Hh+.022*bruit3(Ch*[1,1,.3],30,9,2)),0,1)
    col=etendre(col,Mh,20);al=np.where(Mh,al,0);Image.fromarray((np.dstack([col,al])*255).astype('uint8')).save(f'chev{q}.png')
    gx_,gy_=np.gradient(ndimage.gaussian_filter(etendre(st[...,None],Mh,20)[...,0],.7));nr=np.dstack([-gy_*.9,gx_*.9,np.ones_like(gx_)]);nr/=np.linalg.norm(nr,axis=2,keepdims=True);Image.fromarray(((nr*.5+.5)*255).astype('uint8')).save(f'chevn{q}.png')
np.savez(f'tete{q}.npz',v=TV,f=TF,u=TU,cv=va3,cf=fa3,cu=u3);print('tete',q,len(TF),len(fa3),time.time()-t0)
