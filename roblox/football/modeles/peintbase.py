# Peint les tenues des clubs (position 3D de chaque point du tissu), la peau des membres, les chaussures, les numéros
import sys;sys.path.insert(0,'/tmp/claude-0/s/319029423334/scratchpad/corps')
from outils import *
from PIL import Image,ImageDraw,ImageFont,ImageFilter
import json
S='/tmp/claude-0/s/319029423334/scratchpad/';Z=np.load(S+'corps/cartes.npz');J={k:np.array(v) for k,v in json.load(open(S+'corps/pieces.json'))['joints'].items()};N=1024
import glob
FO=S+'polices/anton.ttf'
AO=ndimage.gaussian_filter(np.clip(Z['AO'][...,0],0,1),(3,3));C1,M1,C2,M2,C3,M3,C4,M4=[Z[k] for k in('C1','M1','C2','M2','C3','M3','C4','M4')]
g=lambda c:np.array(c,float)/255
ss=lambda a,b,x:np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
bl=Image.open(S+'fimg/blasons.png').convert('RGBA');CR=[bl.crop((38+340*(i%3)-20,12+340*(i//3)-6,38+340*(i%3)+282,12+340*(i//3)+322)) for i in range(6)]
yy,xx=np.mgrid[0:N,0:N];ha=(1-(yy+.5)/N)
x,y,z=C1[...,0],C1[...,1],C1[...,2];y0,y1=y[M1].min(),y[M1].max();hy=(y-y0)/(y1-y0)
manche=(yy>N*.51)&M1;corpsm=(yy<=N*.51)&M1;avant=corpsm&(xx<N*.5);sx=np.sign(x)
long=np.zeros((N,N));  # distance le long de la manche
for K in('Left','Right'):
    a,b=J[K+'Shoulder'],J[K+'Elbow'];d=(b-a)/np.linalg.norm(b-a);k=manche&(sx==np.sign(a[0]));long[k]=(C1[k]-a)@d
bord_m=long[manche].max();col=np.sqrt((x/.95)**2+((z-.18)/1.)**2)
nap=bruit((N,N),6,3);nap2=bruit((N,N),40,4,2)
def poser_img(o,im,cx,cy,l,masque):
    """im posé sur le tissu, centré en (cx,cy) dm, largeur l"""
    a=np.array(im).astype(float)/255;h=l*a.shape[0]/a.shape[1];u=((x-(cx-l/2))/l)*a.shape[1];w=((cy+h/2-y)/h)*a.shape[0];k=masque&(u>=0)&(u<a.shape[1]-1)&(w>=0)&(w<a.shape[0]-1)
    p=np.stack([ndimage.map_coordinates(ndimage.gaussian_filter(a[...,i],a.shape[1]/l/190),[w[k],u[k]],order=1) for i in range(4)],-1);o[k]=o[k]*(1-p[:,3:])+p[:,:3]*p[:,3:]
def texte(t,c,taille=160,f=FO):
    F=ImageFont.truetype(f,taille);b=F.getbbox(t);im=Image.new('RGBA',(b[2]-b[0]+8,b[3]-b[1]+8),(*c,0));ImageDraw.Draw(im).text((4-b[0],4-b[1]),t,font=F,fill=(*c,255));return im
def marque(c):  # petit logo d'équipementier inventé : deux chevrons
    im=Image.new('RGBA',(200,120),(*c,0));d=ImageDraw.Draw(im)
    for i in(0,1):d.polygon([(10+70*i,110),(60+70*i,10),(110+70*i,10),(60+70*i,110)],fill=(*c,255))
    return im
