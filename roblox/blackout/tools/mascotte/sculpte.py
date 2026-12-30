import numpy as np, trimesh, xatlas, json, sys, os
from concurrent.futures import ProcessPoolExecutor
from skimage.measure import marching_cubes
from scipy.ndimage import map_coordinates, distance_transform_edt, gaussian_filter
import fast_simplification as fs
from PIL import Image
A=np.array
LAT=np.random.default_rng(5).random((32,32,32))
def bruit(p,f,g=0):
    q=(p*A(f)+g*7.31)
    return map_coordinates(LAT,q.T%32,order=1,mode='grid-wrap')
def fbm(p,f,g=0,n=4):
    s=0;a=.5
    for i in range(n): s=s+a*bruit(p,A(f)*2**i,g+i);a*=.5
    return s/(1-.5**n)
def ell(p,c,r):
    q=(p-A(c))/A(r);k=np.linalg.norm(q,axis=1);k2=np.linalg.norm(q/A(r),axis=1)+1e-9
    return k*(k-1)/k2
def cap(p,a,b,ra,rb=None):
    rb=ra if rb is None else rb;a,b=A(a,float),A(b,float);d=b-a
    h=np.clip(((p-a)@d)/(d@d),0,1);return np.linalg.norm(p-a-h[:,None]*d,axis=1)-(ra+(rb-ra)*h)
def boite(p,c,r,e=.02):
    q=np.abs(p-A(c))-A(r)+e;return np.linalg.norm(np.maximum(q,0),axis=1)+np.minimum(q.max(1),0)-e
def su(a,b,k=.12):
    h=np.clip(.5+.5*(b-a)/k,0,1);return b*(1-h)+a*h-k*h*(1-h)
def sm(a,b,k=.05): return -su(-a,b,k)     # a moins b
def rot(p,c,ax,deg):
    t=np.radians(deg);c=A(c,float);q=p-c;i,j=[(1,2),(2,0),(0,1)][ax];o=q.copy()
    o[:,i]=q[:,i]*np.cos(t)+q[:,j]*np.sin(t);o[:,j]=-q[:,i]*np.sin(t)+q[:,j]*np.cos(t);return o+c
def rampe(x,a,b): t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def couture(p,pts,pas=.13,l=.1,r=.021):
    """fil principal enfoncé + points croisés"""
    d=np.full(len(p),9.);pts=[A(q,float) for q in pts]
    for a,b in zip(pts,pts[1:]):
        v=b-a;L=np.linalg.norm(v);v/=L
        n=np.cross(v,(a+b)/2-A([0,(a[1]+b[1])/2,.0]));n/=np.linalg.norm(n)+1e-9
        d=np.minimum(d,cap(p,a,b,r*.7))
        for i in range(int(L/pas)+1):
            c=a+v*min(L,i*pas);w=v*(.03 if i%2 else -.02);d=np.minimum(d,cap(p,c-n*l-w,c+n*l+w,r))
    return d
def peluche(p,g=0): return .05*(fbm(p,2.3,g)-.5)+.022*(bruit(p,[13,4,13],g)-.5)
# ---------------------------------------------------------------- pièces : dict matière -> sdf
def tete(p):
    d=ell(p,(0,1.0,0),(.7,.83,.72));d=su(d,ell(p,(0,.62,-.6),(.4,.34,.62)),.3)
    for s in(-1,1):
        d=su(d,ell(p,(.2*s,.5,-.98),(.27,.24,.27)),.14)           # babines
        d=su(d,ell(p,(.47*s,.62,-.25),(.24,.3,.36)),.2)           # joues
        d=su(d,ell(rot(p,(.3*s,1.47,-.55),2,-16*s),(.3*s,1.47,-.55),(.27,.09,.14)),.1) # arcades tristes
        d=su(d,cap(p,(.3*s,1.62,.05),(.42*s,1.86,.12),.2,.17),.12) # base des oreilles
    d=su(d,cap(p,(0,.35,.1),(0,-.1,.12),.4,.36),.25)
    d=d+peluche(p)
    for s in(-1,1):
        q=rot(p,(.29*s,1.13,-.68),2,10*s);d=sm(d,ell(q,(.29*s,1.13,-.66),(.19+.02*s,.3,.42)),.05)
    d=sm(d,ell(p,(0,.27,-.72),(.33,.24,.66)),.06)                  # palais
    d=sm(d,ell(rot(p,(.52,.75,-.35),2,25),(.55,.72,-.42),(.16,.055,.3)),.03) # déchirure joue
    nez=su(ell(p,(0,.82,-1.17),(.105,.065,.09)),cap(p,(0,.8,-1.2),(0,.62,-1.21),.018),.04)
    d=sm(d,cap(p,(0,.75,-1.22),(0,.3,-1.22),.03,.055),.05)
    for s in(-1,1):
        for i in range(3): d=sm(d,ell(p,(.27*s+.05*i*s,.6-.08*i,-1.21+.05*i),(.022,.022,.05)),.015)
    d=d+.022*np.sin(p[:,1]*42+4*bruit(p,3,4))*np.exp(-((p-A([0,.8,-.85]))**2/A([.12,.03,.06])).sum(1))
    dents=np.full(len(p),9.)
    r=np.random.default_rng(3)
    for i in range(-5,6):
        a=i*.27;x=.27*np.sin(a*1.05);z=-.62-.5*np.cos(a*1.0);L=(.27 if i==0 else .24) if i in(0,1) else .11+.07*r.random()
        w=.036 if abs(i)<=1 else .029
        if i==3: continue
        q=rot(p,(x,.42,z),1,np.degrees(a)*.9);q=rot(q,(x,.42,z),2,r.uniform(-9,9));dents=np.minimum(dents,boite(q,(x,.42-L/2,z),(w,L/2+.05,.03),.022))
    fil=couture(p,[(0,1.55,-.55),(0,1.8,-.2),(0,1.85,.15),(0,1.7,.5),(0,1.2,.72)])
    fil=np.minimum(fil,couture(p,[(-.62,1.25,-.28),(-.62,.8,-.38),(-.42,.5,-.72)],.12,.075))
    fil=np.minimum(fil,couture(p,[(.36,1.62,-.42),(.6,1.3,-.33)],.1,.07))
    return dict(peluche=d,nez=nez,dent=dents,fil=fil)
def machoire(p): # pivot (0,.25,-.2) dans la tête
    d=ell(p,(0,-.14,-.5),(.34,.2,.58));d=su(d,cap(p,(-.3,0,0),(-.2,-.08,-.5),.09),.1);d=su(d,cap(p,(.3,0,0),(.2,-.08,-.5),.09),.1)
    d=d+peluche(p,3);d=sm(d,ell(p,(0,.06,-.5),(.25,.16,.48)),.04)
    t=np.full(len(p),9.);r=np.random.default_rng(8)
    for i in range(-4,5):
        a=i*.32;x=.245*np.sin(a*1.05);z=-.46-.48*np.cos(a);L=.11+.07*r.random()
        q=rot(rot(p,(x,.0,z),1,np.degrees(a)*.9),(x,.0,z),2,r.uniform(-11,11));t=np.minimum(t,boite(q,(x,.0+L/2-.03,z),(.03,L/2+.03,.026),.018))
    return dict(peluche=d,dent=t,langue=su(ell(p,(.02,-.02,-.5),(.13,.06,.42)),ell(p,(.06,.0,-.85),(.1,.05,.14)),.08))
def oreille(L,coupe):
    def f(p):
        q=p.copy();q[:,2]-=.10*np.sin(p[:,1]*2.2);q[:,0]-=.05*np.sin(p[:,1]*3)
        y=np.clip(-q[:,1]/L,0,1);w=.13+.24*np.sin(np.clip(y*1.05+.12,0,1)*np.pi)**.8
        d=np.maximum(np.abs(q[:,1]+L/2)-L/2,0);r=np.sqrt((q[:,0]/w)**2+(q[:,2]/.085)**2);d=np.maximum((r-1)*.085,d-.02)+peluche(p,9)*.8
        d=sm(d,ell(q,(0,-L*.55,-.1),(.2,L*.36,.06)),.03)           # creux intérieur
        d=sm(d,ell(q,(.33,-L*.62,0),(.14,.1,.4)),.02);d=sm(d,ell(q,(-.36,-L*.35,0),(.14,.07,.4)),.02)
        if coupe: d=np.maximum(d,-(q[:,1]+L-.25+.25*fbm(p,5,2)+q[:,0]*.7))
        return dict(peluche=d)
    return f
def corps(p):
    d=ell(p,(0,1.45,-.12),(.78,.95,.5));d=su(d,ell(p,(0,.35,-.02),(.62,.85,.45)),.35);d=su(d,ell(p,(0,-.35,.02),(.68,.5,.48)),.25)
    d=su(d,cap(p,(0,2.0,-.2),(0,2.75,-.38),.33,.27),.25)
    for s in(-1,1): d=su(d,ell(p,(.82*s,1.98,-.13),(.32,.32,.32)),.22)
    base=d+peluche(p,20)
    # gilet en loques, bord bas déchiré, ouvert devant
    an=np.arctan2(p[:,0],-p[:,2]);bas=.25+.5*(fbm(np.c_[an*2,an*0,an*0],1.6,4,3)-.5)*2+.12*np.sin(an*11)
    pli=.05*np.sin(an*9+p[:,1]*1.3+3*bruit(p,1.1,2))*rampe(-p[:,1],-1.9,.3)
    g=np.abs(d-.055-pli)-.04+.02*(fbm(p,5,31)-.5)
    ouv=.1+.16*rampe(-p[:,1],-2.3,.4)+.05*(bruit(p,4,8)-.5)
    g=np.maximum(g,-(p[:,1]-bas));g=np.maximum(g,p[:,1]-2.42-.1*np.abs(p[:,0]))
    g=np.maximum(g,np.where(p[:,2]<0,ouv-np.abs(p[:,0]),-1))
    for c,r in(((.45,1.2,-.45),(.13,.2,.3)),((-.5,.75,-.4),(.18,.1,.3)),((.2,1.6,.4),(.2,.13,.3)),((-.62,1.75,-.25),(.1,.14,.3))): g=sm(g,ell(p,c,A(r)*(1+0)) +.05*(bruit(p,7,3)-.5),.02)
    b=np.minimum(ell(p,(-.3,1.45,-.72),(.13,.13,.05)),ell(p,(-.33,.85,-.62),(.13,.13,.05)))
    ventre=[(.0,2.05,-.57),(.03,1.5,-.63),(-.03,.95,-.56),(.02,.4,-.49),(0,-.1,-.47)]
    base=sm(base,np.minimum.reduce([cap(p,a,c,.022) for a,c in zip(ventre,ventre[1:])]),.05)
    return dict(peluche=base,gilet=g,bouton=b,fil=couture(p,ventre,.16,.13,.024))
def bras(s):
    def f(p):
        d=cap(p,(0,0,0),(.02*s,-1.0,0),.25,.19);d=su(d,cap(p,(.02*s,-1,0),(0,-1.95,0),.19,.2),.1)+peluche(p,40+s)
        g=np.abs(cap(p,(0,.05,0),(0,-1.2,0),.3,.3)+.04*np.sin(p[:,1]*8+2*bruit(p,2,1)))-.035
        an=np.arctan2(p[:,0],-p[:,2]);g=np.maximum(g,-(p[:,1]+1.0+.3*np.sin(an*3+s)+.18*np.sin(an*8)));
        return dict(peluche=d,gilet=g,fil=couture(p,[(.0,-1.3,-.21),(.0,-1.9,-.2)],.13,.08))
    return f
def avant(s):
    def f(p):
        d=cap(p,(0,0,0),(0,-1.7,-.05),.2,.15)+peluche(p,50+s)
        # gant : grosse main de mascotte, doigts trop longs
        m=ell(p,(0,-2.05,-.07),(.3,.36,.2));m=su(m,ell(p,(0,-1.75,-.05),(.235,.11,.22)),.05)
        for i,(x,a) in enumerate(((-.2,-9),(0,0),(.2,9))):
            x*=1;t=np.sin(np.radians(a));k=(x,-2.25,-.08);j=(x+t*.42,-2.68,-.13);e=(x+t*.6,-3.12+.06*abs(x)*5,-.34)
            m=su(m,cap(p,k,j,.115,.1),.05);m=su(m,cap(p,j,e,.108,.06),.04)
        m=su(m,cap(p,(-.24*s,-1.95,-.12),(-.42*s,-2.25,-.27),.11,.1),.06);m=su(m,cap(p,(-.42*s,-2.25,-.27),(-.38*s,-2.55,-.42),.1,.05),.04)
        m=m+.03*(fbm(p,5,60)-.5)
        gr=np.full(len(p),9.)
        for x,a in((-.2,-9),(0,0),(.2,9)):
            t=np.sin(np.radians(a));gr=np.minimum(gr,cap(p,(x+t*.6,-3.08+.06*abs(x)*5,-.33),(x+t*.66,-3.36,-.52),.045,.006))
        gr=np.minimum(gr,cap(p,(-.38*s,-2.53,-.41),(-.33*s,-2.74,-.58),.04,.006))
        fil=np.minimum.reduce([cap(p,(x,-1.85,.13),(x,-2.2,.15),.024) for x in(-.1,0,.1)])
        return dict(peluche=d,gant=m,griffe=gr,fil=fil)
    return f
def cuisse(s):
    def f(p):
        d=su(cap(p,(0,.1,0),(0,-1.0,0),.33,.25),cap(p,(0,-1,0),(0,-2.05,-.03),.24,.22),.12)+peluche(p,70+s)
        pa=boite(p,(.05*s,-1.25,-.24),(.17,.24,.05),.04)+.02*(fbm(p,6,1)-.5)
        c=[(.05*s-.17,-1.0,-.27),(.05*s+.17,-1.0,-.27),(.05*s+.17,-1.5,-.27),(.05*s-.17,-1.5,-.27),(.05*s-.17,-1.0,-.27)]
        fi=np.full(len(p),9.)
        for a,b in zip(c,c[1:]):
            a,b=A(a),A(b);v=(b-a)/np.linalg.norm(b-a);n=A([v[1],-v[0],0])
            for t in np.arange(.05,1,.24): q=a+(b-a)*t;fi=np.minimum(fi,cap(p,q-n*.05,q+n*.05,.018))
        return dict(peluche=d,piece=pa,fil=fi)
    return f
def tibia(s):
    def f(p):
        d=cap(p,(0,0,0),(0,-1.75,.05),.22,.17)+peluche(p,80+s)
        m=su(ell(p,(0,-1.98,-.32),(.36,.22,.66)),ell(p,(0,-1.85,.05),(.25,.26,.27)),.15)
        for x in(-.2,0,.2): m=su(m,ell(p,(x*1.05,-2.0,-.83),(.14,.17,.2)),.05)
        m=np.maximum(m+peluche(p,90+s),-(p[:,1]+2.14))
        gr=np.minimum.reduce([cap(p,(x*1.05,-1.99,-.98),(x*1.1,-2.1,-1.2),.05,.008) for x in(-.2,0,.2)])
        return dict(peluche=su(d,m,.1),griffe=gr)
    return f
# boîte, pas de grille, triangles, taille texture, touffes (n, longueur)
P={'Tete':(tete,(-1,-.45,-1.5),(1,2.2,1),.0165,11000,1024,(1000,.15)),
'Machoire':(machoire,(-.6,-.5,-1.3),(.6,.35,.3),.015,3200,512,(120,.1)),
'OreilleG':(oreille(2.5,False),(-.6,-2.7,-.4),(.6,.15,.4),.015,2200,512,(380,.17)),
'OreilleD':(oreille(2.3,True),(-.6,-2.5,-.4),(.6,.15,.4),.015,2000,512,(340,.19)),
'Corps':(corps,(-1.4,-1.1,-.95),(1.4,3.1,.8),.024,9000,1024,(900,.2))}
for n,s in(('G',-1),('D',1)):
    P['Bras'+n]=(bras(s),(-.6,-2.3,-.55),(.6,.5,.55),.018,3000,512,(330,.17))
    P['AvantBras'+n]=(avant(s),(-.75,-3.5,-.75),(.75,.35,.45),.018,4500,512,(260,.15))
    P['Cuisse'+n]=(cuisse(s),(-.5,-2.35,-.5),(.5,.5,.5),.018,2800,512,(420,.18))
    P['Tibia'+n]=(tibia(s),(-.55,-2.25,-1.3),(.55,.3,.5),.018,3200,512,(420,.17))
C=lambda *c:A(c)/255
def couleur(nom,F,p,n):
    S=F(p);K=list(S);M=np.argmin(np.stack([S[k] for k in K]),0);col=np.zeros((len(p),3));ru=np.full(len(p),.95)
    f1,f2,f3=fbm(p,1.4,11),fbm(p,5,12),bruit(p,[34,34,34],3)
    poil=bruit(p,[26,6,26],5)
    for i,k in enumerate(K):
        m=M==i
        if not m.any(): continue
        if k=='peluche':
            c=C(150,136,112)*(1-rampe(f1,.35,.7)[:,None])+C(92,78,62)*rampe(f1,.35,.7)[:,None]
            c=c*(.62+.62*poil[:,None])*(.8+.4*f3[:,None]);c=c*(1-.75*rampe(f2,.56,.74)[:,None])+C(38,27,20)*.75*rampe(f2,.56,.74)[:,None]
            if nom.startswith('Oreille'):
                inn=((n[:,2]<-.3)&(np.abs(p[:,0])<.2)).astype(float)[:,None]*.7;c=c*(1-inn)+C(82,48,42)*(.35+.9*f2[:,None])*inn
            if nom in('Tete','Machoire'):
                blanc=np.exp(-(((p-A([0,.62,-.85] if nom=='Tete' else [0,-.2,-.5]))/A([.55,.5,.55]))**2).sum(1))[:,None]*.55;c=c*(1-blanc)+C(150,136,112)*(.45+.55*poil[:,None])*(.75+.5*f3[:,None])*blanc;c=c*(1-.5*blanc*rampe(f2,.42,.62)[:,None])
                sale=np.exp(-np.abs(ell(p,(0,.27,-.72),(.36,.27,.69)) if nom=='Tete' else ell(p,(0,.06,-.5),(.28,.19,.51)))*7)*rampe(f2,.3,.6);c=c*(1-.8*sale[:,None])+C(48,10,8)*.8*sale[:,None]
                if nom=='Tete':
                    for s in(-1,1):
                        q=rot(p,(.29*s,1.13,-.68),2,10*s);e=np.linalg.norm((q[:,:2]-A([.29*s,1.13]))/A([.19+.02*s,.3]),axis=1);av=p[:,2]<-.1
                        c=c*(1-(.85*np.exp(-np.maximum(e-1,0)*3.2)*av)[:,None]);c[(e<1.0)&(ell(q,(.29*s,1.13,-.66),(.2+.02*s,.31,.43))<.02)&av]*=.03
                        co=np.exp(-((p[:,0]-.29*s-.05*np.sin(p[:,1]*9))/.06)**2)*rampe(-p[:,1],-1.0,-.8)*rampe(p[:,1],.35,.6)*(p[:,2]<-.3)*(.4+.6*f2);c=c*(1-.8*co[:,None])
                b=ell(p,(0,.27,-.72),(.36,.27,.69)) if nom=='Tete' else ell(p,(0,.06,-.5),(.28,.19,.51))
                g=rampe(-b,-.09,.02)[:,None];c=c*(1-g)+C(46,9,8)*(.4+.7*f2[:,None])*g;ru=np.where(m&(b<.03),.45,ru)
            if nom=='Corps':
                h=np.exp(-(p[:,0]/.11)**2)*(p[:,2]<-.2)*(p[:,1]<2.2);c=c*(1-.7*h[:,None])+C(52,10,8)*.6*h[:,None]
            if nom.startswith('Tibia'): c=c*(1-.6*rampe(-p[:,1],1.3,2.1)[:,None])
        elif k=='gilet':
            tr=.72+.28*np.sin(p[:,1]*95)*np.sin((p[:,0]+p[:,2])*95);c=C(74,24,24)*tr[:,None]*(.55+.8*f1[:,None]);c=c*(1-.6*rampe(f2,.55,.7)[:,None])
        elif k=='gant':
            c=C(178,168,146)*(.68+.35*f2[:,None])*(.85+.25*f3[:,None]);d=rampe(-p[:,1],2.3,3.1)[:,None]*.75;c=c*(1-d)+C(58,14,10)*(.5+.8*f2[:,None])*d;c=c*(1-.55*rampe(f1,.5,.7)[:,None])
        elif k=='dent': c=C(172,150,100)*(.35+.8*f2[:,None])*(1-(.8*rampe(p[:,1],.2,.4) if nom=='Tete' else .8*rampe(-p[:,1],-.1,.03))[:,None]);ru=np.where(m,.35,ru)
        elif k=='nez': c=C(26,18,18)*np.ones((len(p),1));ru=np.where(m,.3,ru)
        elif k=='langue': c=C(92,28,30)*(.5+.7*f2[:,None]);ru=np.where(m,.25,ru)
        elif k=='griffe': c=C(34,28,24)*(.6+.7*f2[:,None]);ru=np.where(m,.4,ru)
        elif k=='bouton': c=C(120,96,58)*(.5+.7*f2[:,None]);ru=np.where(m,.4,ru)
        elif k=='piece': c=C(82,92,98)*(.7+.4*np.sign(np.sin(p[:,0]*50)*np.sin(p[:,1]*50))[:,None]*.4+.1)*(.6+.5*f1[:,None])
        else: c=C(24,18,15)*np.ones((len(p),1))
        col[m]=c[m]
    # occlusion ambiante lue dans le volume
    ao=1.
    for d,w in((.05,.9),(.12,.75),(.28,.55)):
        v=np.min(np.stack(list(F(p+n*d).values())),0);ao=ao*(1-w*np.clip(1-v/d,0,1)*.62)
    return np.clip(col*np.asarray(ao)[:,None]*1.0,0,1),ru
def detail(nom,F,p):
    return .008*bruit(p,60,8)+.010*bruit(p,[26,6,26],5)+.006*bruit(p,34,3)+.012*fbm(p,5,12)
def fabrique(nom):
    F,lo,hi,h,tri,T,(nt,lt)=P[nom];lo,hi=A(lo,float),A(hi,float)
    ax=[np.arange(l,u,h) for l,u in zip(lo,hi)];sh=[len(a) for a in ax]
    G=np.stack(np.meshgrid(*ax,indexing='ij'),-1).reshape(-1,3);D=np.concatenate([np.min(np.stack(list(F(g).values())),0) for g in np.array_split(G,max(1,len(G)//400000))]).reshape(sh)
    v,f,_,_=marching_cubes(np.pad(D,1,constant_values=1),0,spacing=(h,)*3);v=v+lo-h
    m=trimesh.Trimesh(v,f);c=m.split(only_watertight=False);m=trimesh.util.concatenate([x for x in c if len(x.faces)>60])
    if m.volume<0:m.invert()
    v,f=fs.simplify(m.vertices.astype(np.float32),m.faces.astype(np.int32),target_count=tri);m=trimesh.Trimesh(v,f,process=True);m.fix_normals()
    # touffes et lambeaux
    r=np.random.default_rng(abs(hash(nom))%999 if 0 else len(nom)*17+ord(nom[-1]))
    pt,fi=trimesh.sample.sample_surface(m,nt*3,seed=4);n=m.face_normals[fi];S=F(pt);k=list(S);M=np.argmin(np.stack([S[x] for x in k]),0)
    ok=np.isin(M,[k.index(x) for x in('peluche','gilet') if x in k])
    if nom=='Tete':
        for s in(-1,1): ok&=~((np.linalg.norm((pt[:,:2]-A([.29*s,1.13]))/A([.27,.38]),axis=1)<1)&(pt[:,2]<0))
        ok&=~((pt[:,2]<-.75)&(r.random(len(pt))<.75));ok&=ell(pt,(0,.27,-.72),(.4,.3,.72))>.03
    if nom=='Machoire': ok&=n[:,1]<0
    pt,n=pt[ok][:nt],n[ok][:nt]
    bas=A([0,-1,0.])+r.normal(0,.35,(len(pt),3))
    if nom=='Tete': bas+=np.c_[pt[:,0]*.3,np.zeros(len(pt)),np.full(len(pt),.9)]
    t=bas-(bas*n).sum(1)[:,None]*n;t/=np.linalg.norm(t,axis=1)[:,None]+1e-9;b=np.cross(n,t);L=lt*r.uniform(.5,1.35,len(pt))[:,None];w=L*r.uniform(.16,.3,len(pt))[:,None]
    a0,a1=pt-b*w-n*.01,pt+b*w-n*.01;mi=pt+t*L*.55+n*L*.24;m0,m1=mi-b*w*.75,mi+b*w*.75;e=pt+t*L+n*L*.2
    TV=np.stack([a0,a1,m0,m1,e],1).reshape(-1,3);N=len(pt);bi=np.arange(N)[:,None]*5;q=np.concatenate([bi+A([x]) for x in((0,1,3),(0,3,2),(2,3,4))])
    g=np.cross(TV[q[:,1]]-TV[q[:,0]],TV[q[:,2]]-TV[q[:,0]]);inv=(g*n[q[:,0]//5]).sum(1)<0;q[inv]=q[inv][:,::-1]
    V=np.concatenate([m.vertices,TV]);Fa=np.concatenate([m.faces,q+len(m.vertices)]);nb=len(m.faces)
    NV=np.concatenate([m.vertex_normals,np.repeat(n*.8+t*.2,5,0)]);NV/=np.linalg.norm(NV,axis=1)[:,None]+1e-9
    # dépliage UV et cuisson
    at=xatlas.Atlas();at.add_mesh(V.astype(np.float32),Fa.astype(np.uint32),NV.astype(np.float32));po=xatlas.PackOptions();po.resolution=T;po.padding=3;po.bilinear=True
    at.generate(pack_options=po);vm,ind,uv=at[0];V2,N2=V[vm],NV[vm]
    pos=np.zeros((T,T,3));nor=np.zeros((T,T,3));tan=np.zeros((T,T,3));bit=np.zeros((T,T,3));oc=np.zeros((T,T),bool);tf=np.zeros((T,T),bool);U=uv*T
    for j,(x,y,z) in enumerate(ind):
        A0,B0,C0=U[x],U[y],U[z];l=np.floor(np.minimum(np.minimum(A0,B0),C0)-1).astype(int);u=np.ceil(np.maximum(np.maximum(A0,B0),C0)+1).astype(int);l=np.maximum(l,0);u=np.minimum(u,T)
        X,Y=np.meshgrid(np.arange(l[0],u[0])+.5,np.arange(l[1],u[1])+.5);de=(B0[0]-A0[0])*(C0[1]-A0[1])-(C0[0]-A0[0])*(B0[1]-A0[1])
        if abs(de)<1e-9: continue
        w1=((X-A0[0])*(C0[1]-A0[1])-(C0[0]-A0[0])*(Y-A0[1]))/de;w2=((B0[0]-A0[0])*(Y-A0[1])-(X-A0[0])*(B0[1]-A0[1]))/de;w0=1-w1-w2;k=(w0>-.02)&(w1>-.02)&(w2>-.02)
        if not k.any(): continue
        yy,xx=(Y[k]-.5).astype(int),(X[k]-.5).astype(int);W=np.stack([w0[k],w1[k],w2[k]],1)
        pos[yy,xx]=W@V2[[x,y,z]];nor[yy,xx]=W@N2[[x,y,z]];oc[yy,xx]=1;tf[yy,xx]=V2[[x,y,z]].size>0 and vm[x]>=len(m.vertices)
        e1,e2=V2[y]-V2[x],V2[z]-V2[x];d1,d2=uv[y]-uv[x],uv[z]-uv[x];de=d1[0]*d2[1]-d2[0]*d1[1]
        tan[yy,xx]=(e1*d2[1]-e2*d1[1])/de;bit[yy,xx]=(e2*d1[0]-e1*d2[0])/de
    p,n=pos[oc],nor[oc];n/=np.linalg.norm(n,axis=1)[:,None]+1e-9;tu=tf[oc]
    c,ro=couleur(nom,F,p,n)
    if tu.any(): # les poils gardent la teinte de la peluche, sans occlusion interne
        cr,_=couleur(nom,F,p[tu]-0*n[tu],n[tu]);c[tu]=cr*.9+.01
    e=.004;g=np.stack([detail(nom,F,p+e*np.eye(3)[i])-detail(nom,F,p-e*np.eye(3)[i]) for i in range(3)],1)/(2*e)
    nn=n-1.0*(g-(g*n).sum(1)[:,None]*n);nn/=np.linalg.norm(nn,axis=1)[:,None]
    t=tan[oc];t=t-(t*n).sum(1)[:,None]*n;t/=np.linalg.norm(t,axis=1)[:,None]+1e-9;b=bit[oc];b=np.cross(n,t)*np.sign((np.cross(n,t)*b).sum(1))[:,None]
    nt_=np.stack([(nn*t).sum(1),(nn*b).sum(1),(nn*n).sum(1)],1);nt_/=np.linalg.norm(nt_,axis=1)[:,None]
    ii=distance_transform_edt(~oc,return_distances=False,return_indices=True)
    def img(val,ch):
        I=np.zeros((T,T,ch));I[oc]=val;I=I[ii[0],ii[1]];return Image.fromarray((np.clip(I,0,1)*255+.5).astype(np.uint8)[::-1])
    mat=trimesh.visual.material.PBRMaterial(name=nom,baseColorTexture=img(c*.95,3),normalTexture=img(nt_*.5+.5,3),metallicRoughnessTexture=img(np.stack([ro*0,ro,ro*0],1),3),metallicFactor=1.,roughnessFactor=1.)
    lo2,hi2=V2.min(0),V2.max(0);o=trimesh.Trimesh(V2,ind,vertex_normals=N2,process=False);o.visual=trimesh.visual.TextureVisuals(uv=uv,material=mat)
    s=trimesh.Scene();s.add_geometry(o,node_name=nom,geom_name=nom);s.export(nom+'.glb')
    return nom,len(ind),((lo2+hi2)/2).tolist(),(hi2-lo2).tolist()
if __name__=='__main__':
    L=sys.argv[1:] or list(P);J=json.load(open('pieces.json')) if os.path.exists('pieces.json') else {}
    with ProcessPoolExecutor(4) as ex:
        for n,t,c,s in ex.map(fabrique,L): J[n]=dict(tri=t,c=c,s=s);print(n,t,np.round(s,2),flush=True)
    json.dump(J,open('pieces.json','w'))
