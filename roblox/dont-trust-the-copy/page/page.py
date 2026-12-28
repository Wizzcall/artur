import numpy as np,subprocess
from PIL import Image,ImageDraw,ImageFont,ImageFilter,ImageEnhance
T='../film/th/';V='../film/thv/';WH=(255,252,245);RED=(235,24,30)
def font(s):
    p,i=subprocess.run(['fc-match','-f','%{file}|%{index}','Inter Display:style=Black'],capture_output=True,text=True).stdout.split('|');return ImageFont.truetype(p,int(s),index=int(i)&0xffff)
def pop(im,b=1.3,c=1.12,s=1.25,g=.82):
    a=np.asarray(im.convert('RGB'),'f4')/255; im=Image.fromarray((np.clip(a**g*b,0,1)*255).astype('u1')); return ImageEnhance.Color(ImageEnhance.Contrast(im).enhance(c)).enhance(s).filter(ImageFilter.UnsharpMask(3,70,2))
def crop(f,cx,cy,w,size): # centre et largeur en fraction de l'image
    im=Image.open(f); W,H=im.size; w*=W; h=w*size[1]/size[0]; x=cx*W-w/2;y=cy*H-h/2; return im.crop((int(x),int(y),int(x+w),int(y+h))).resize(size,Image.LANCZOS)
def text(im,xy,t,s,col,anchor='mm',rot=0,st=.075):
    L=Image.new('RGBA',im.size);d=ImageDraw.Draw(L);f=font(s);d.text(xy,t,font=f,fill=col+(255,),anchor=anchor,stroke_width=int(s*st),stroke_fill=(0,0,0,255))
    L=L.rotate(rot,Image.BICUBIC,center=xy); sh=Image.new('RGBA',im.size,(0,0,0,0)); sh.putalpha(L.getchannel('A').filter(ImageFilter.GaussianBlur(s*.12))); b=im.convert('RGBA'); b=Image.alpha_composite(Image.alpha_composite(b,sh),L); return b.convert('RGB')
def split(a,b,poly,line,w):
    S=a.size;m=Image.new('L',S);ImageDraw.Draw(m).polygon(poly,fill=255);o=Image.composite(b,a,m)
    g=Image.new('RGB',S);ImageDraw.Draw(g).line(line,fill=RED,width=w*3);g=g.filter(ImageFilter.GaussianBlur(w*2)); o=Image.fromarray(np.clip(np.asarray(o,'i4')+np.asarray(g,'i4'),0,255).astype('u1')); ImageDraw.Draw(o).line(line,fill=WH,width=w); return o
def duo(im,xy,parts,s,rot=0,sp=.24):
    f=font(s);w=[f.getlength(t) for t,_ in parts];x=xy[0]-(sum(w)+sp*s*(len(w)-1))/2
    for (t,c),q in zip(parts,w): im=text(im,(x+q/2,xy[1]),t,s,c);x+=q+sp*s
    return im
def fnt(s,w):
    p,i=subprocess.run(['fc-match','-f','%{file}|%{index}','Inter Display:style='+w],capture_output=True,text=True).stdout.split('|');return ImageFont.truetype(p,int(s),index=int(i)&0xffff)
def duo(im,xy,parts,s,rot=0,sp=.24):
    f=font(s);w=[f.getlength(t) for t,_ in parts];x=xy[0]-(sum(w)+sp*s*(len(w)-1))/2
    for (t,c),q in zip(parts,w): im=text(im,(x+q/2,xy[1]),t,s,c);x+=q+sp*s
    return im
K='../film/k/'
def yeux(im,ex,ey,dx,r):
    g=Image.new('RGB',im.size);d=ImageDraw.Draw(g)
    for s in(-1,1): d.ellipse((ex+s*dx-r*1.3,ey-r+s*r*.5,ex+s*dx+r*1.3,ey+r+s*r*.5),fill=(255,244,225))
    G=np.asarray(g,'f4')*.9+np.asarray(g.filter(ImageFilter.GaussianBlur(r)),'f4')*1.6+np.asarray(g.filter(ImageFilter.GaussianBlur(r*4)),'f4')*1.2
    return Image.fromarray(np.clip(np.asarray(im,'f4')+G,0,255).astype('u1'))
def grade(im,k=1.35,g=.9):
    a=np.clip(np.asarray(im,'f4')/255*k-.015,0,None)**g; a=np.where(a>.7,.7+.3*(1-np.exp(-(a-.7)/.3)),a)
    return ImageEnhance.Color(Image.fromarray((np.clip(a,0,1)*255).astype('u1'))).enhance(1.15)

def op(n,k,g=.9): return grade(Image.open(K+n).convert('RGB'),k,g)
im=op('icone_0.jpg',1.3); W,H=im.size
im=yeux(im,W*.529,H*.232,W*.0215,17); c=H*.80; x=W*.522-c/2
im.crop((int(x),int(H*.12),int(x+c),int(H*.92))).resize((1024,1024),Image.LANCZOS).save('roblox/icon.png')
L=(1920,1080)
im=op('pano_0.jpg',1.35); W,H=im.size; yeux(im,W*.519,H*.232,W*.0165,12).crop((int(W*.06),int(H*.0),int(W*.98),int(H*.92))).resize(L,Image.LANCZOS).save('roblox/1-shadow.png')
g=pop(crop(T+'g2_1.jpg',.5,.47,.78,L),1.08,1.06,1.15,.8); g=duo(g,(960,800),[('WHO IS',WH),('FAKE?',RED)],190); g=text(g,(150,150),'A',240,WH); text(g,(1770,150),'B',240,WH).save('roblox/2-who-is-fake.png')
im=op('n4_n_2.jpg',1.9,.8); W,H=im.size; im=yeux(im,W*.496,H*.458,W*.0085,8)
im=im.crop((int(W*.13),int(H*.12),int(W*.87),int(H*.86))).resize(L,Image.LANCZOS); duo(im,(960,125),[('DON’T',WH),('MOVE.',RED)],190).save('roblox/3-dont-move.png')
im=op('r_guard_n_1.jpg',1.5,.85); W,H=im.size; im=yeux(im,W*.392,H*.115,W*.004,6) if 0 else im
im=im.resize(L,Image.LANCZOS); text(im,(1370,130),'6 ROLES',200,WH).save('roblox/4-roles.png')
