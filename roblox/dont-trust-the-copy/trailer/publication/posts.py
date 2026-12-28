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
S=(1080,1080)
for l,x in(('A',.335),('B',.665)):
    g=pop(crop(T+'g2_1.jpg',x,.40,.30,S),1.08,1.06,1.15,.8); text(g,(140,140),l,230,WH).save(f'sondage-{l}.png')
n=pop(crop(T+'n4_1.jpg',.50,.52,.5625,S),1.0,1.1,1.25,.68)
n=text(n,(540,110),"C'ÉTAIT B.".replace("'",'’'),165,RED); text(n,(540,985),'METS UN CASQUE',104,WH).save('post-monstre.png')
