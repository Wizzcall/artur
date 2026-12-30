# Chaussures : tige, semelle, lacets, languette, crampons ; un dessin par modèle
import sys;sys.path.insert(0,'/tmp/claude-0/s/319029423334/scratchpad/corps')
from outils import *
import bpy,bmesh,math,json,os
from PIL import Image
from mathutils import Matrix,Vector
bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;Z=np.load('hboot.npz');an,bas=Z['an'],float(Z['bas'])
# repère chaussure : x travers, y haut (0 = sol), z avant, origine cheville
v=Z['v']-[an[0],bas,an[2]];z0,z1=v[:,2].min(),v[:,2].max();L=z1-z0
B=lambda a:np.stack([a[:,0],-a[:,2],a[:,1]],1);IB=lambda a:np.stack([a[:,0],a[:,2],-a[:,1]],1)
# profil lisse : anneaux de sections le long du pied
nz_,na=30,28;ts=np.linspace(.0,1,nz_);zs=z0+.05+(L-.1)*(.5-.5*np.cos(np.pi*ts))
haut=np.interp((zs-z0)/L,[0,.05,.12,.24,.34,.42,.55,.70,.85,.95,1],[.62,1.02,1.16,1.12,1.10,1.02,.84,.68,.57,.46,.27]);larg=np.interp((zs-z0)/L,[0,.05,.15,.30,.45,.62,.75,.88,.96,1],[.10,.34,.44,.43,.42,.52,.55,.46,.30,.08]);cx=np.interp((zs-z0)/L,[0,.3,.6,.8,1],[0,0,.07,.10,.03]);sb=.17
V=[];F=[]
for i,z in enumerate(zs):
    for k in range(na):
        a=2*np.pi*k/na;c,s=np.cos(a),np.sin(a);e=.72 if s>0 else .5;x=larg[i]*np.sign(c)*abs(c)**e;y=sb+(haut[i]-sb)*(.42+.58*np.sign(s)*abs(s)**.85 if s>0 else .42*(1-abs(s)**.45));V.append([cx[i]+x*(1-.20*max(s,0)),y,z])
for i in range(nz_-1):
    for k in range(na):a,b=i*na+k,i*na+(k+1)%na;F.append((a,b,b+na,a+na))
V+= [[cx[0],.9,z0-.01],[cx[-1],.30,z1+.0]];n=nz_*na
for k in range(na):F.append((n,(k+1)%na,k));q=(nz_-1)*na;F.append((n+1,q+k,q+(k+1)%na))
def obj(nm,v,f):
    me=bpy.data.meshes.new(nm);me.from_pydata(B(np.array(v,float)).tolist(),[],f);me.polygons.foreach_set('use_smooth',[True]*len(f));o=bpy.data.objects.new(nm,me);sc.collection.objects.link(o);return o
MD=[];
def ajoute(v,f,zone):MD.append((np.array(v,float),f,zone))
ajoute(V,F,0)
# semelle : contour extrudé, un peu plus large que la tige
ct=[(cx[i]+larg[i]*1.07,z) for i,z in enumerate(zs)]+[(cx[i]-larg[i]*1.07,z) for i,z in reversed(list(enumerate(zs)))]
m=len(ct);sv=[];relev=lambda z:.10*np.clip(((z-z0)/L-.8)/.2,0,1)**2+.05*np.clip((.1-(z-z0)/L)/.1,0,1)
for y,k in((.10,.90),(.13,1.0),(.27,1.0),(.31,.93)):
    for x,z in ct:c=np.interp(z,zs,cx);sv.append([c+(x-c)*k,y+relev(z),z])
sf=[(r*m+i,r*m+(i+1)%m,(r+1)*m+(i+1)%m,(r+1)*m+i) for r in range(3) for i in range(m)]
for i in range(m//2-1):sf.append((m-1-i,m-2-i,i+1,i)[::-1])
ajoute(sv,[f[::-1] for f in sf],1)
def cyl(p,q,r0,r1,n=8,cap=True):
    p,q=np.array(p,float),np.array(q,float);d=(q-p)/np.linalg.norm(q-p);a=np.cross(d,[0,0,1.] if abs(d[2])<.9 else [1.,0,0]);a/=np.linalg.norm(a);b=np.cross(d,a);v=[];f=[]
    for c,r in((p,r0),(q,r1)):
        for i in range(n):t=2*np.pi*i/n;v.append(c+r*(np.cos(t)*a+np.sin(t)*b))
    for i in range(n):j=(i+1)%n;f.append((i,j,n+j,n+i))
    if cap:f.append(tuple(range(n,2*n)))
    return v,f
for fx,fz in((-.72,.90),(.72,.90),(-.85,.72),(.85,.72),(-.62,.58),(.62,.58),(-.62,.20),(.62,.20),(-.5,.06),(.5,.06)):
    z=z0+L*fz;i=np.interp(z,zs,np.arange(nz_));x=np.interp(z,zs,cx)+fx*np.interp(z,zs,larg)*.82;y=.13+relev(z);vv,ff=cyl((x,y,z),(x,y-.13,z),.105,.075,8);ajoute(vv,ff,2)
# lacets : barrettes en travers du cou-de-pied
def surf(z,x):
    i=np.interp(z,zs,np.arange(nz_));h=np.interp(z,zs,haut);l=np.interp(z,zs,larg)*.8;c=np.interp(z,zs,cx);return h-(h-.6)*.55*np.clip(abs(x)/l,0,1)**2.4
for k in range(6):
    z=z0+L*(.40+.052*k);w=.20-.008*k;c=np.interp(z,zs,cx);pts=[(c+w*t,surf(z+(.03 if t<0 else -.03),w*t)+.03,z+.05*t) for t in np.linspace(-1,1,6)]
    for a,b in zip(pts,pts[1:]):vv,ff=cyl(a,b,.032,.032,5,False);ajoute(vv,ff,3)
def construire(reduc=None):
    objs=[]
    for i,(vv,ff,zn) in enumerate(MD):
        o=obj(f'z{i}',vv,ff);a=o.data.attributes.new('zone','INT','FACE');a.data.foreach_set('value',[zn]*len(ff));objs.append(o)
        if zn==0:
            bpy.context.view_layer.objects.active=o
            for q in bpy.context.selected_objects:q.select_set(False)
            o.select_set(True)
            if not reduc:mo=o.modifiers.new('s','SUBSURF');mo.levels=2;mo.render_levels=2;bpy.ops.object.modifier_apply(modifier='s')
    for q in objs:q.select_set(True)
    bpy.context.view_layer.objects.active=objs[0];bpy.ops.object.join();o=objs[0];bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=bm.faces[:]);bm.to_mesh(o.data);bm.free()
    if reduc:
        mo=o.modifiers.new('d','DECIMATE');mo.ratio=reduc/len(o.data.polygons);bpy.ops.object.modifier_apply(modifier='d')
    me=o.data;va=np.empty(len(me.vertices)*3);me.vertices.foreach_get('co',va);va=IB(va.reshape(-1,3));fa=np.array([list(p.vertices) for p in me.polygons]);zo=np.empty(len(fa),int);me.attributes['zone'].data.foreach_get('value',zo)
    zo_=zo;u=np.zeros((len(fa),3,2))
    for t,(f,zn) in enumerate(zip(fa,zo_)):
        p=va[f];uu=(p[:,2]-z0+.1)/(L+.2)
        if zn==0:u[t]=np.stack([.01+.98*uu,.52+.46*np.clip((p[:,1])/1.25,0,1)],-1) if p[:,0].mean()>np.interp(p[:,2].mean(),zs,cx) else np.stack([.01+.98*uu,.04+.46*np.clip((p[:,1])/1.25,0,1)],-1)
        else:x0={1:.02,2:.36,3:.70}[zn];u[t]=np.stack([x0+.26*uu,np.full(3,.005+.02*np.clip(p[:,1].mean(),0,1))],-1)
    return va,fa,u
hv,hf,hu=construire();lv,lf,lu=construire(1150);np.savez('crampon.npz',v=lv,f=lf,u=lu,hv=hv,hf=hf,hu=hu);print('tris',len(hf),len(lf))
# ---- dessins
M=json.load(open('modeles.json'));hx=lambda h:np.array([int(h[i:i+2],16) for i in(0,2,4)])/255;W,H=1024,1024
C,K=raster(hu,hv[hf],1024);x,y,z=C[...,0],C[...,1],C[...,2];t=(z-z0)/L;yy=np.mgrid[0:H,0:W][0];ha=1-(yy+.5)/H;tige=ha>.035;ss=lambda a,b,q:np.clip((q-a)/(b-a),0,1)**2*(3-2*np.clip((q-a)/(b-a),0,1))
n1=bruit3(C,2.2,3);n2=bruit3(C,11,5);ver=bruit3(C*[1,1,.3],5,7);os.makedirs('crampons',exist_ok=True)
for m in M:
    a,b,c=hx(m['a']),hx(m['b']),hx(m['c']);T=np.broadcast_to(a,(H,W,3)).copy();mix=lambda k,q:T*(1-k[...,None])+q*k[...,None];mo=m['motif']
    if mo=='degrade':T=mix(ss(.15,.95,t+.05*n1),b)
    if mo=='eclair':T=mix(ss(.05,.03,np.abs(((t*3.2+np.abs(((y*3.4)%1)-.5)*.9)%1)-.5)-.10),b)
    if mo=='flammes':T=mix(ss(.02,-.06,t-.62+.18*np.abs(np.sin(y*7+n1*.7))-.05*n2*.4),b);T=mix(ss(.02,-.06,t-.42+.15*np.abs(np.sin(y*8+1+n1*.7))),c)
    if mo=='ecailles':r=np.hypot(((t*16+(np.floor(y*9)%2)*.5)%1)-.5,(y*9)%1);T=mix(ss(.42,.55,r)*.85,b);T=mix(ss(.3,1,t)*.45,c)
    if mo=='marbre':T=mix(ss(.16,.02,np.abs(n1+.5*n2)*.5),b);T=mix(ss(.035,.0,np.abs(n1*.5+.2)),c)
    if mo=='galaxie':T=mix(ss(-.4,1.2,n1),b);T=mix(ss(.7,1.7,ver)*.75,c);T=mix((bruit3(C,42,9,1)>2.35).astype(float),np.ones(3))
    if mo=='carbone':q=((np.floor(t*70)+np.floor(y*30))%2);T=mix(q*.55,b);T=mix(ss(.02,.0,np.abs(y-.55-.25*np.sin(t*4)))*1.,c)
    if mo=='bandes':T=mix(ss(.02,.0,np.abs(((t-y*.25)*11)%1-.5)-.20)*(t>.25)*(t<.66)*(y>.35),b)
    if mo=='metal':T=mix(ss(-1.2,1.4,ver+1.2*np.sin(y*5+t*3)),b);T=mix(ss(.94,1,np.sin(t*9+y*4)),c)
    if mo=='camo':T=mix((n1>.35).astype(float),b);T=mix((bruit3(C,3,13)>.75).astype(float),c)
    # logo : deux chevrons obliques + talon + col tricoté + trame
    for i in(0,1):T=mix(ss(.016,.008,np.abs(t-.30-.075*i-(y-.6)*.24))*(y>.36)*(y<.84),c)
    T=mix(ss(.13,.10,t)*(y>.3)*(y<.95),c*.9);T=mix(ss(.97,1.02,y)*(t<.36),a*.35);T*=(1+.05*np.sin(z*95)*np.sin(y*95))[...,None]*(1-.35*ss(.40,.26,y))[...,None]
    T=mix(ss(.055,.045,np.abs(x-np.interp(z,zs,cx))/1.0*(t>.38)*(t<.74)+(1-(t>.38)*(t<.74)*1.))*(y>.52),a*.45)
    xx=np.mgrid[0:H,0:W][1]/W;S_=np.where((xx<.33)[...,None],hx(m['s']),np.where((xx<.68)[...,None],c,hx(m['l'])));T=np.where(tige[...,None],etendre(np.clip(T,0,1),K&tige,20),S_);Image.fromarray((np.clip(T,0,1)*255).astype('uint8')).resize((512,512),1).save(f"crampons/{m['id']}.png")
