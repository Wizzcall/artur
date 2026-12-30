import sys,os
exec(open('/tmp/claude-0/s/319029423334/scratchpad/corps/peintbase.py').read())
sys.path.insert(0,S+'clubs');import clubs
C=[c for l in clubs.L for c in l['clubs']];hx=lambda h:np.array([int(h[i:i+2],16) for i in(0,2,4)])/255;lum=lambda c:.3*c[0]+.59*c[1]+.11*c[2]
SP=['ONDA','KROK','PIXEL','TURBO','ZIKO','ASTREK','NOVA','MIRA','VELTO','KANDO'];EC=[Image.open(S+f'clubs/ecus{i}.png') for i in range(5)];os.makedirs(S+'clubs/kits',exist_ok=True)
ep=J['Neck'][1];COL=corpsm&(np.sqrt((x/.98)**2+((y-ep-.30)/1.12)**2+((z-.1)/1.25)**2)<1.0)&(y>ep-1.35);BM=manche&(long>bord_m-.24)
SL=(corpsm&(np.abs(x)>1.80)&(y>ep-2.75))|(manche&((long>.9)|(np.abs(x)>1.80)));nerv=(1-.10*(np.sin(xx*.9)>.3))[...,None];xs,ys,zs=C2[...,0],C2[...,1],C2[...,2];hb=ys-ys[M2].min();t3=C3[...,1];h1=t3[M3].max();MT=M1|M2|M3;aof=(.72+.28*np.where(MT,AO,1))[...,None]*(1+.016*nap)[...,None]
band=lambda f,w:ss(-w,w,f)
def kit(nom,a,b,mo,sh,sp,ecu,e=None):
    T=np.broadcast_to(a,(N,N,3)).copy();P=lambda k,q:T*(1-k[...,None])+q*k[...,None]
    if mo=='rayures':T=P(band(np.cos(x*2*np.pi/1.16+np.pi),.12)*~manche+band(np.cos(long*2*np.pi/1.2),.12)*0,b);T[SL]=a
    if mo=='cerceaux':T=P(band(np.sin((y-ep)*2*np.pi/1.7),.10),b)
    if mo=='centre':T=P(ss(.72,.64,np.abs(x))*corpsm,b)
    if mo=='moitie':T=P((x<0).astype(float),b)
    if mo=='diagonale':T=P(ss(.62,.54,np.abs((x*.8+(y-ep+3.0)*.75)))*corpsm,b)
    if mo=='poitrine':T=P(ss(.62,.55,np.abs(y-ep+3.3))*corpsm,b)
    if mo=='manches':T[SL]=b
    if mo=='epaules':T=P(band(y-(ep-1.35),.03)*1.,b)
    if mo=='chevron':T=P(ss(.40,.33,np.abs(y-ep+3.6-np.abs(x)*.8))*corpsm,b)
    if mo=='uni':k=ss(-.15,.15,np.sin((y*1.1+np.abs(x)*.8)*4.0))*.10;T=P(k,np.zeros(3) if lum(a)>.25 else np.ones(3)*.5)
    acc=b if np.abs(a-b).sum()>.35 else (np.ones(3) if lum(a)<.6 else np.ones(3)*.08)
    if mo in('manches','moitie','epaules'):acc=a if lum(a)<.6 or mo!='moitie' else b
    T[COL]=acc;T[BM]=acc;T[corpsm&(hy<.022)]*=.75
    zone=b if mo in('poitrine','centre') else a;enc=np.ones(3) if lum(zone)<.55 else (b if lum(b)<.4 else np.ones(3)*.07);ci=tuple(int(v*255) for v in enc)
    F=ImageFont.truetype(FO,170);bb=F.getbbox(sp,stroke_width=9);im=Image.new('RGBA',(bb[2]-bb[0]+8,bb[3]-bb[1]+8),(0,0,0,0));opp=tuple(int(v*255) for v in zone);ImageDraw.Draw(im).text((4-bb[0],4-bb[1]),sp,font=F,fill=(*ci,255),stroke_width=9 if mo not in('uni','manches','epaules') else 0,stroke_fill=(*opp,255))
    poser_img(T,im,0,ep-3.35,2.0,avant);poser_img(T,marque(ci),-.72,ep-2.15,.42,avant)
    if ecu:poser_img(T,ecu,.74,ep-2.1,.80,avant)
    o=np.ones((N,N,3))*.5;o[M1]=T[M1];q=np.broadcast_to(sh,(N,N,3)).copy();l=a if np.abs(a-sh).sum()>.35 else acc;q[(hb>.12)&(hb<.34)]=l;o[M2]=q[M2]
    so=np.broadcast_to(a,(N,N,3)).copy();so[(h1-t3>.16)&(h1-t3<.36)|(h1-t3>.50)&(h1-t3<.62)]=acc;so*=nerv;o[M3]=so[M3]
    Image.fromarray((etendre(np.clip(o*aof,0,1),MT,14)*255).astype('uint8')).save(S+f'clubs/kits/{nom}.jpg',quality=93)
i0,n=int(sys.argv[1]),int(sys.argv[2])
G=[('ARB1',(222,232,64),(22,24,30)),('ARB2',(28,30,38),(222,232,64)),('GAR1',(232,96,30),(60,20,8)),('GAR2',(24,160,120),(8,50,40)),('GAR3',(70,74,86),(20,22,30)),('EXT1',(240,241,245),(24,34,66)),('EXT2',(22,24,32),(230,190,80)),('EXT3',(232,200,40),(24,34,66))]
for i in range(i0,len(C)+len(G),n):
    if i<len(C):
        c=C[i];a,b=hx(c['c1']),hx(c['c2']);s=c['short'];sh=hx(s[2:]) if 'x' in s else {'1':a,'2':b,'b':hx('f1f2f5'),'n':hx('17181d')}[s];k=i%36;e=EC[i//36].crop((k%6*170+5,k//6*170+5,k%6*170+165,k//6*170+165))
        kit(c['id'],a,b,c['motif'],sh,SP[(i*7)%10],e)
    else:q=G[i-len(C)];kit(q[0],g(q[1]),g(q[2]),'uni',g(q[2]),SP[i%10],None)
