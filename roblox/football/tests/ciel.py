import json,sys
from PIL import Image,ImageDraw
f=json.load(open(sys.argv[1]));deb,pas,n=int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4])
w,h=300,200;c=6;o=Image.new('RGB',(w*c,h*((n+c-1)//c)));d=ImageDraw.Draw(o)
for k in range(n):
    i=deb+k*pas
    if i>=len(f):break
    e=f[i];ox,oy=(k%c)*w,(k//c)*h
    X=lambda z:ox+w/2+z*1.08
    Y=lambda x:oy+h/2+x*1.08
    d.rectangle((ox,oy,ox+w-2,oy+h-2),fill=(30,90,40));d.rectangle((X(-130),Y(-82),X(130),Y(82)),outline=(230,230,230));d.line((X(0),Y(-82),X(0),Y(82)),fill=(230,230,230))
    for s in(-1,1): d.rectangle(sorted((X(130*s),X(90*s)))[0:1]+[Y(-42)]+sorted((X(130*s),X(90*s)))[1:]+[Y(42)],outline=(200,200,200));d.line((X(130*s),Y(-13),X(130*s),Y(13)),fill=(255,60,60),width=4)
    for j in range(14):
        if 4+j<len(e) and e[4+j]:
            x,z=e[4+j];co=(60,130,255) if j<7 else (255,80,60)
            if j%7==0: co=(20,40,160) if j<7 else (140,20,20)
            r=5;d.ellipse((X(z)-r,Y(x)-r,X(z)+r,Y(x)+r),fill=co,outline=(255,255,0) if e[2]==j+1 else None,width=2)
    d.ellipse((X(e[1])-3,Y(e[0])-3,X(e[1])+3,Y(e[0])+3),fill=(255,255,255));d.text((ox+5,oy+3),f"{i} {e[3]}",fill=(255,255,255))
o.save(sys.argv[5])
