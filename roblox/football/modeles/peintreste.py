exec(open('/tmp/claude-0/s/319029423334/scratchpad/corps/peintbase.py').read())
# relief : plis + trame
nr=Z['NRM'][...,:3]*2-1;ok=np.linalg.norm(nr,axis=2)>.5;nr[~ok|(nr[...,2]<.35)|~(M1|M2)]=(0,0,1);nr=np.dstack([ndimage.gaussian_filter(nr[...,i],.8) for i in range(3)]);nr[...,:2]*=1.25
gy,gx=np.gradient(bruit((N,N),60,9,2));nr[...,0]-=gx*.10;nr[...,1]+=gy*.10
r=np.cos(xx*.9)*M3;nr[...,0]+=.22*r;nr/=np.linalg.norm(nr,axis=2,keepdims=True);Image.fromarray(((nr*.5+.5)*255).round().astype('uint8')).save('kitn.png')
# peau des membres
x,y,z=C4[...,0],C4[...,1],C4[...,2];ao=np.clip(Z['AOP'][...,0],0,1);n1,n2=bruit3(C4,3,3),bruit3(C4,16,1);jo=np.zeros_like(x)
for K in('Left','Right'):
    for q,k in((J[K+'Elbow']-[0,0,.3],.35),(J[K+'Knee']+[0,0,.5],.5)):jo+=np.exp(-((C4-q)**2).sum(-1)/k**2)
for q,p in enumerate([(222,172,142),(94,60,44),(216,170,134),(152,102,74),(234,192,168)]):
    o=np.ones((512,512,3))*g(p)*(1+.02*n1+.01*n2)[...,None];o*=1-jo[...,None]*np.array([.02,.10,.10]);Image.fromarray((etendre(np.clip(o,0,1),M4,12)*255).astype('uint8')).save(f'peau{q}.png')
# chaussure : alpha = laisse voir la couleur choisie
W,H=512,256;o=np.zeros((H,W,4));u,v=np.meshgrid((np.arange(W)+.5)/W,1-(np.arange(H)+.5)/H);o[...,:3]=.06
haut=v>.5;hv=(v-.52)/.46;o[...,3]=np.where(haut,0,.9)
o[haut&(hv<.13)]=(.93,.93,.95,1);lac=haut&(np.abs(hv-(.86-.75*(u-.45)))<.10)&(u>.42)&(u<.72);o[lac&(np.sin(u*190)>0)]=(.95,.95,.97,1)
for i in(0,1,2):
    k=haut&(np.abs(u-.38-.055*i-(hv-.4)*.28)<.012)&(hv>.18)&(hv<.62);o[k]=(.95,.95,.97,1)
o[haut&(u<.10)&(hv>.13)]=(.05,.05,.07,.55);o[haut&(hv>.90)]=(.05,.05,.07,.8);Image.fromarray((o*255).astype('uint8')).save('chaussure.png')
# numéros
for k in(1,2,3,8,7,11,9,4,5,6,10):
    for nom,c in(('b',(255,255,255)),('n',(20,28,58)),('v',(226,190,255))):
        t=texte(str(k),c,330);im=Image.new('RGBA',(256,256),(*c,0));t=t.resize((int(t.width*200/t.height),200),1);im.alpha_composite(t,((256-t.width)//2,28));im.save(f'num{k}{nom}.png')
