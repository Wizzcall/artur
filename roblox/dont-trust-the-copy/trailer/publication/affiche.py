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
im=Image.open('../film/k/affiche_0.jpg'); W,H=im.size
a=np.asarray(im,'f4')/255
hi=Image.fromarray((np.clip((a-.55)/.45,0,1)*255).astype('u1')).filter(ImageFilter.GaussianBlur(40)); a=1-(1-a)*(1-np.asarray(hi,'f4')/255*.35)
y=np.linspace(0,1,H)[:,None,None];x=np.linspace(-1,1,W)[None,:,None]
a*=np.clip(1.12-.55*np.abs(x)**2.6-.5*np.abs(y*2-.95)**3,0,1.1); a*=1-.86*np.clip((y-.70)/.16,0,1)**1.2; a*=1-.75*np.clip((.13-y)/.13,0,1)
im=Image.fromarray((np.clip((a-.015)*1.1,0,1)*255).astype('u1')); im=ImageEnhance.Color(im).enhance(1.12).filter(ImageFilter.UnsharpMask(4,60,2))
import sys; ex,ey,dx=[float(v) for v in sys.argv[1:4]] # les yeux, dans l'ombre
g=Image.new('RGB',im.size)
for s in(-1,1): d=ImageDraw.Draw(g); d.ellipse((ex+s*dx-17,ey-13+s*7,ex+s*dx+17,ey+13+s*7),fill=(255,60,40))
G=np.asarray(g,'f4')*.9+np.asarray(g.filter(ImageFilter.GaussianBlur(14)),'f4')*1.6+np.asarray(g.filter(ImageFilter.GaussianBlur(50)),'f4')*2.4
im=Image.fromarray(np.clip(np.asarray(im,'f4')+G,0,255).astype('u1')); d=ImageDraw.Draw(im)
def sp(t,s,w,tr,col,y):
    global im
    f=fnt(s,w);q=[f.getlength(c) for c in t];L=sum(q)+tr*s*(len(t)-1);l=Image.new('RGBA',im.size);d=ImageDraw.Draw(l);x=(W-L)/2
    for c,k in zip(t,q): d.text((x,y),c,font=f,fill=col+(255,),anchor='lm');x+=k+tr*s
    sh=Image.new('RGBA',im.size);sh.putalpha(l.getchannel('A').filter(ImageFilter.GaussianBlur(s*.12)));im=Image.alpha_composite(Image.alpha_composite(im.convert('RGBA'),sh),l).convert('RGB')
sp('REGARDE SON OMBRE.',84,'Medium',.22,WH,170)
sp('DON’T TRUST',150,'Light',.22,WH,2095)
b=im; sp('THE COPY',330,'Black',0,(110,14,18),2330); im=Image.composite(im,im,Image.new('L',im.size,255))
from PIL import ImageChops
sp('THE COPY',322,'Black',0,RED,2318)
sp('BIENTÔT SUR ROBLOX',70,'Bold',.16,WH,2545)
im.save('affiche.jpg',quality=94); im.resize((1080,1350),Image.LANCZOS).save('affiche-p.png')
