import numpy as np
from scipy import ndimage
def raster(tuv,attr,N):
    """tuv (T,3,2) dans [0,1], attr (T,3,K) -> carte (N,N,K) + masque ; ligne 0 = haut de l'image"""
    K=attr.shape[2];o=np.zeros((N,N,K),np.float32);m=np.zeros((N,N),bool);q=tuv*[N,-N]+[0,N]
    for t,a in zip(q,attr):
        x0,y0=np.floor(t.min(0)-1).astype(int);x1,y1=np.ceil(t.max(0)+1).astype(int);x0,y0=max(x0,0),max(y0,0);x1,y1=min(x1,N),min(y1,N)
        if x1<=x0 or y1<=y0:continue
        d=(t[1,1]-t[2,1])*(t[0,0]-t[2,0])+(t[2,0]-t[1,0])*(t[0,1]-t[2,1])
        if abs(d)<1e-9:continue
        X,Y=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5)
        a0=((t[1,1]-t[2,1])*(X-t[2,0])+(t[2,0]-t[1,0])*(Y-t[2,1]))/d;b0=((t[2,1]-t[0,1])*(X-t[2,0])+(t[0,0]-t[2,0])*(Y-t[2,1]))/d;c0=1-a0-b0
        k=(a0>-.02)&(b0>-.02)&(c0>-.02)
        if k.any():
            v=a0[...,None]*a[0]+b0[...,None]*a[1]+c0[...,None]*a[2];o[y0:y1,x0:x1][k]=v[k];m[y0:y1,x0:x1]|=k
    return o,m
def etendre(im,m,n=24):
    d,i=ndimage.distance_transform_edt(~m,return_indices=True);r=im[i[0],i[1]];r[d>n]=im[m].mean(0) if m.any() else 0;return r
def bruit(shape,ech,seed=0,oct=4):
    r=np.random.default_rng(seed);o=np.zeros(shape);a=1
    for k in range(oct):
        g=max(2,int(shape[0]/ech*2**k));z=r.standard_normal((g+3,int(g*shape[1]/shape[0])+3));o+=a*ndimage.zoom(z,(shape[0]/g,shape[1]/g),order=3)[:shape[0],:shape[1]][:shape[0],:shape[1]];a*=.5
    return o/o.std()
def bruit3(p,f,seed=0,oct=3):
    r=np.random.default_rng(seed);T=r.standard_normal((32,32,32));o=np.zeros(p.shape[:-1]);a=1
    for k in range(oct):
        o+=a*ndimage.map_coordinates(T,[(p[...,i]*f*2**k)%32 for i in range(3)],order=1,mode='grid-wrap');a*=.5
    return o
