# Tenues d'avant-match : le tissu est transparent, la couleur du club (Color de la pièce) passe dessous.
import re
src=open('/tmp/claude-0/s/319029423334/scratchpad/corps/kits.py').read()
sys_argv=None
exec(src.split("def kit(")[0])
BL=np.ones(3);NO=np.array([.035,.04,.055])
def sortir(k,d,aof,MT,nom,taille=1024):
    aof=aof[...,0] if aof.ndim==3 else aof
    a=np.clip(aof,0,1)*(1-k);al=1-a;rgb=(np.clip(aof,0,1)*k)[...,None]*d/np.maximum(al,1e-3)[...,None]
    o=np.dstack([np.clip(rgb,0,1),al]);h=etendre(np.dstack([o]),MT,14)
    Image.fromarray((np.clip(h,0,1)*255).astype('uint8'),'RGBA').resize((taille,taille),1).save(S+f'env/{nom}.png')
def fabriquer(nom,veste):
    k=np.zeros((N,N));d=np.zeros((N,N,3))
    def met(m,c,f=1.):
        m=np.clip(m*f,0,1);d[:]=d*(1-m[...,None])+c*m[...,None] if False else np.where((m>0)[...,None],(d*k[...,None]*(1-m[...,None])+c*m[...,None])/np.maximum(k*(1-m)+m,1e-6)[...,None],d);k[:]=k*(1-m)+m
    e=ep
    if veste:
        met(((y>e-1.55+np.abs(x)*.25)&corpsm|manche&(long<1.0))*1.,NO,.86)        # empiècement sombre
        for s in(0,):met(ss(.05,.03,np.abs(y-(e-1.60+np.abs(x)*.25)))*corpsm,BL,.95) # liseré réfléchissant
        met(ss(.10,.07,np.abs(x))*avant,NO,.9);met(ss(.028,.016,np.abs(x))*avant,BL*.85,.95) # fermeture éclair
        for sg in(-1,1):met((ss(.045,.025,np.abs(np.abs(x)-1.02-(y-(e-4.6))*.22)))*avant*((y>e-5.2)&(y<e-3.9)),NO,.9) # poches
        met(COL*1.,NO,.95);met((corpsm&(hy<.05))*1.,NO,.8)
        met((ss(.10,.06,np.abs(np.abs(x)-1.5))*corpsm*(y<e-1.6)),NO,.55)
        k_=ss(-.2,.2,np.sin(y*3.2))*.07*corpsm;met(k_,np.zeros(3))
    else:
        t=(x*.9+(y-e)*1.0);zz=ss(-.1,.1,np.sin(t*4.2))*ss(e-1.6,e-4.8,y)*.32*corpsm;met(zz,NO)
        met(ss(-.1,.1,np.sin((x*.9-(y-e))*4.2))*ss(e-1.8,e-5.2,y)*.20*corpsm,BL)
        met(((np.abs(np.abs(x)-1.72)<.05)&corpsm)*1.,BL,.9);met(COL*1.,NO,.92);met(BM*1.,NO,.9)
    T=np.dstack([d]);
    def pose_(im,cx,cy,l):
        o=np.zeros((N,N,3));w=np.zeros((N,N,3));poser_img(o,im,cx,cy,l,avant)
        a=im.copy();r=Image.new('RGBA',im.size,(255,255,255,0));r.putalpha(im.getchannel('A'));poser_img(w,r,cx,cy,l,avant);met(w[...,0],BL,.97)
    F=ImageFont.truetype(FO,150)
    def mot(t):
        bb=F.getbbox(t);im=Image.new('RGBA',(bb[2]-bb[0]+8,bb[3]-bb[1]+8),(255,255,255,0));ImageDraw.Draw(im).text((4-bb[0],4-bb[1]),t,font=F,fill=(255,255,255,255));return im
    if veste:pose_(mot('NOVA'),.82,e-2.35,.62);pose_(marque((255,255,255)),-.82,e-2.35,.42)
    else:pose_(mot('NOVA'),0,e-3.1,1.55);pose_(marque((255,255,255)),-.74,e-2.05,.40)
    # short et chaussettes : un simple liseré
    met((M2&(hb>.12)&(hb<.26))*1.,BL,.9);met((M3&(h1-t3>.16)&(h1-t3<.34))*1.,BL,.9)
    sortir(k,np.where(np.isfinite(d),d,0),aof,MT,nom)
fabriquer('Echauf',False);fabriquer('Veste',True)
# Manches longues : la main garde sa peau, le reste prend la couleur de la veste
Q=np.load(S+'corps/pieces.npz')
from PIL import ImageDraw as ID
n=512;lo=np.full((n,n),np.nan);mk=np.zeros((n,n),bool);bb=np.zeros((n,n),bool)
def raster(piece,val,cible,m):
    v,u,f=Q[piece+'_v'],Q[piece+'_u'],Q[piece+'_f']
    for i,t in enumerate(f):
        p=np.stack([u[i][:,0]*n,(1-u[i][:,1])*n],1);a,b=np.floor(p.min(0)).astype(int),np.ceil(p.max(0)).astype(int)
        X,Y=np.meshgrid(np.arange(a[0],b[0]+1),np.arange(a[1],b[1]+1));P=np.stack([X+.5,Y+.5],-1).reshape(-1,2);T_=np.array([p[0]-p[2],p[1]-p[2]]).T
        if abs(np.linalg.det(T_))<1e-9:continue
        w=np.linalg.solve(T_,(P-p[2]).T).T;w=np.c_[w,1-w.sum(1)];k=(w>-.02).all(1);xs,ys=P[k].astype(int).T%n
        cible[ys,xs]=(w[k]@val[t]);m[ys,xs]=True
for c in('Left','Right'):
    v=Q['Avant'+c+'_v'];raster('Avant'+c,v[:,1],lo,mk);raster('Bras'+c,Q['Bras'+c+'_v'][:,1]+50,lo,mk)
L=np.where(mk,lo,-9);idx=ndimage.distance_transform_edt(~mk,return_indices=True)[1];L=L[idx[0],idx[1]]
gau=lambda q,s:ndimage.gaussian_filter(q,s)
Y,X=np.mgrid[0:n,0:n];pli=.90+.10*np.sin(Y*.35+np.sin(X*.06)*2)*gau(np.random.default_rng(3).normal(size=(n,n)),6)*18
pli=np.clip(pli,.78,1)
P0=.98
for t in range(5):
    pe=np.array(Image.open(S+f'corps/peau{t}.png').convert('RGB').resize((n,n)))/255.
    ma=gau((L>P0).astype(float),.7);po=((L>P0)&(L<P0+.34))[...,None]
    tis_rgb=np.where(po,NO,np.zeros(3));tis_a=np.where(po[...,0],.95,1-pli);near=(np.abs(L-P0)<20)|(L>40);zone=np.zeros((n,n),bool)
    a=(1-ma)+ma*tis_a;rgb=(pe*(1-ma)[...,None]+tis_rgb*(ma*tis_a)[...,None])/np.maximum(a,1e-3)[...,None]
    Image.fromarray((np.clip(np.dstack([rgb,a]),0,1)*255).astype('uint8'),'RGBA').save(S+f'env/Manche{t}.png')
# Goutte de pluie : un trait qui s'efface aux deux bouts
g_=np.zeros((128,128,4));g_[...,:3]=1;yy_,xx_=np.mgrid[0:128,0:128];g_[...,3]=np.exp(-((xx_-63.5)/1.7)**2)*np.sin(np.pi*(yy_+.5)/128)**.7
Image.fromarray((g_*255).astype('uint8'),'RGBA').save(S+'env/Goutte.png')
# Aperçus teintés
os.makedirs(S+'clubs/kits/av',exist_ok=True)
def teinter(nom,c,zones,sortie):
    im=np.array(Image.open(S+f'env/{nom}.png'))/255.;b=np.broadcast_to(np.array(c)/255.,im.shape[:2]+(3,)).copy()
    for m,q in zones:b[m]=np.array(q)/255.
    r=b*(1-im[...,3:])+im[...,:3]*im[...,3:];Image.fromarray((r*255).astype('uint8')).save(sortie,quality=93)
SO=(24,27,36)
teinter('Echauf',(247,205,25),[(M2|M3,SO)],S+'clubs/kits/AVE.jpg');teinter('Veste',(247,205,25),[(M2|M3,SO)],S+'clubs/kits/AVV.jpg')
teinter('Echauf',(196,34,48),[(M2|M3,SO)],S+'clubs/kits/AVR.jpg')
for t in range(5):teinter(f'Manche{t}',(247,205,25),[],S+f'corps/mj{t}.png')
print('ok')
