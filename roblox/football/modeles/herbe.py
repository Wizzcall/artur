# Gazon réaliste : des milliers de brins dessinés du plus profond au plus haut, raccord sur les bords
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
r=np.random.default_rng(4);N=1024;K=2;W=N*K
C=Image.new('RGB',(W,W),(20,34,14));H=Image.new('L',(W,W),0);dc,dh=ImageDraw.Draw(C),ImageDraw.Draw(H)
n=64000
for i in range(n):
    z=i/n;x,y=r.uniform(0,W,2);a=r.normal(-np.pi/2,.75);l=r.uniform(20,52)*(.7+.5*z);b=r.normal(0,.5);g=.30+.70*z**1.25;t=r.uniform();c=np.array([74,122,46])*(1-t)+np.array([104,142,58])*t
    if r.uniform()<.035:c=np.array([150,146,88])
    p=[(x,y),(x+l*.5*np.cos(a),y+l*.5*np.sin(a)),(x+l*np.cos(a+b),y+l*np.sin(a+b))];w=int(r.integers(3,7))
    for s,(u,v) in enumerate(zip(p,p[1:])):
        col=tuple(int(q) for q in np.clip(c*g*(.82+.34*s)*r.uniform(.9,1.1),0,255));hh=int(np.clip(255*(.12+.75*z+.1*s),0,255))
        for ox in(0,-W,W):
            for oy in(0,-W,W):
                if min(u[0],v[0])+ox<W+8 and max(u[0],v[0])+ox>-8 and min(u[1],v[1])+oy<W+8 and max(u[1],v[1])+oy>-8:
                    q=[(u[0]+ox,u[1]+oy),(v[0]+ox,v[1]+oy)];dc.line(q,col,w-s);dh.line(q,hh,w-s)
C=np.asarray(C.resize((N,N),1),float)/255;h=np.asarray(H.resize((N,N),1),float)/255;P=lambda x:np.pad(x,16,'wrap')
h=np.asarray(Image.fromarray((P(h)*255).astype('uint8')).filter(ImageFilter.GaussianBlur(1)),float)[16:-16,16:-16]/255
gx,gy=(np.roll(h,-1,1)-np.roll(h,1,1))*1.7,(np.roll(h,-1,0)-np.roll(h,1,0))*1.7;nn=np.stack([-gx,gy,np.ones_like(h)],-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True)
E='../env/';Image.fromarray(((nn*.5+.5)*255).astype('uint8')).save(E+'HerbeN.png');Image.fromarray((np.clip(.80-.18*h,0,1)*255).astype('uint8')).convert('RGB').save(E+'HerbeR.png')
m=C.mean((0,1));C=m+(C-m)*.85
for n_,k in(('HerbeClair',(1.42,1.40,1.25)),('HerbeSombre',(1.02,1.08,.95))):Image.fromarray((np.clip(C*k,0,1)*255).astype('uint8')).save(E+n_+'.png')
print((m*255).round())
