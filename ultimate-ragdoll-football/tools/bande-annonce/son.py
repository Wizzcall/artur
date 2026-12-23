"""Bande-son originale de la bande-annonce : tout est calculé (aucune banque de sons)."""
import sys,json,subprocess,importlib.util as iu,numpy as np
sys.dont_write_bytecode=True
sp=iu.spec_from_file_location('ms',sys.argv[2]);ms=iu.module_from_spec(sp);sp.loader.exec_module(ms)
F=sys.argv[1];SR=44100;rng=np.random.default_rng(5)
TL=json.loads(subprocess.check_output(['node','-e',"console.log(JSON.stringify(require('./timeline.js')))"]))[F]
T={};t=0;C=[]
for c in TL: C.append((c['n'],t,c['d'],c.get('o',0),c));T[c['n']]=(t,c['d'],c.get('o',0));t+=c['d']
DUR=t;N=int(DUR*SR);bus={k:np.zeros((N+SR*6,2)) for k in('mus','fx','amb')}
def put(b,s,at,g=1,pan=0):
    s=np.asarray(s,float);i=int(at*SR)
    if i<0: s=s[-i:];i=0
    s=s[:max(0,len(bus[b])-i)]
    if s.ndim==1: s=np.stack([s*np.cos((pan+1)*np.pi/4),s*np.sin((pan+1)*np.pi/4)],1)*1.2
    bus[b][i:i+len(s)]+=s*g
tm=lambda d:np.arange(int(SR*d))/SR
def filt(x,lo=0,hi=2e4,k=4):
    n=len(x);f=np.fft.rfftfreq(n,1/SR);h=1/np.sqrt(1+(f/hi)**(2*k))
    if lo: h*=1/np.sqrt(1+(lo/np.maximum(f,1e-3))**(2*k))
    return np.fft.irfft(np.fft.rfft(x)*h,n)
noise=lambda d:rng.standard_normal(int(SR*d))
nm=lambda x:x/np.abs(x).max()
hz=lambda m:440*2**((m-69)/12)
def boom(d=2.6,f=46,a=1):
    q=tm(d);ph=2*np.pi*np.cumsum(f*(1+2.4*np.exp(-q*24)))/SR
    return nm(np.tanh(2.2*np.sin(ph)*np.exp(-q*2.1))+.5*filt(noise(d),0,900)*np.exp(-q*9)+.25*filt(noise(d),1500,7000)*np.exp(-q*30))*a
def taiko(f=70):
    q=tm(.9);ph=2*np.pi*np.cumsum(f*(1+1.1*np.exp(-q*34)))/SR
    return nm(np.sin(ph)*np.exp(-q*6.5)+.35*filt(noise(.9),200,2600)*np.exp(-q*38))
def saw(f,d,det=(0,.004,-.004)): 
    q=tm(d);o=0
    for e in det:
        p=q*f*(1+e)+rng.random();o=o+2*(p%1)-1
    return o/len(det)
def stac(m,g=1): 
    d=.2;q=tm(d);return filt(saw(hz(m),d)*np.minimum(q/.006,1)*np.exp(-q*13),60,2600,2)*g
def brass(ms_,d,br=1500,at=.08):
    q=tm(d);e=np.minimum(q/at,1)*np.minimum((d-q)/.25,1);s=sum(saw(hz(m),d,(0,.003,-.005,.006)) for m in ms_)/len(ms_);lo,hi=filt(s,0,br*.45,2),filt(s,0,br,2);k=np.clip(q/d*1.5,0,1)
    return (lo*(1-k)+hi*k)*e
def pad(ms_,d,hi=700):
    q=tm(d);e=np.minimum(q/1.2,1)*np.minimum((d-q)/1.0,1);return filt(sum(saw(hz(m),d,(0,.006,-.006)) for m in ms_)/len(ms_),0,hi,2)*e
def piano(m,d=3.6):
    q=tm(d);f=hz(m);return nm(sum(np.sin(2*np.pi*f*k*(1+.0004*k*k)*q)*np.exp(-q*(1.1+.55*k))/k**1.3 for k in range(1,9))*np.minimum(q/.003,1))
def riser(d):
    q=tm(d);x=noise(d);o=np.zeros(len(q));B=8
    for i in range(B): o+=filt(x,200*2**(i*.7),420*2**(i*.7),2)*np.exp(-((q/d*B-i)/1.3)**2)
    return nm(o)*(q/d)**2+.3*np.sin(2*np.pi*np.cumsum(110*2**(q/d*2.2))/SR)*(q/d)**3
def whoosh(d=.6,c=.5,lo=300,hi=3200):
    q=tm(d);return nm(filt(noise(d),lo,hi,2)*np.exp(-((q/d-c)/.2)**2))
def heart(): 
    q=tm(.5);b=np.sin(2*np.pi*np.cumsum(44+34*np.exp(-q*30))/SR)*np.exp(-q*13);o=np.zeros(int(SR*.9));o[:len(b)]+=b;i=int(.24*SR);o[i:i+len(b)]+=.7*b;return o
def rev(x):return np.concatenate([x,np.zeros(1)])[::-1]
def crowd(at,d,g,hi=5000):
    x=ms.crowd_noise(max(2,d+.3))[:int(SR*(d+.3))];q=tm(len(x)/SR)[:len(x)];put('amb',filt(nm(x),120,hi)*np.minimum(q/.12,1)*np.minimum((len(x)/SR-q)/.15,1),at,g)
# ---- repères
A=T['controle'][0] if 'controle' in T else T['course'][0]
B=T['volcan'][0];Q=T['minute'][0] if 'minute' in T else T['souffle'][0];NO=T['noir'][0];TI=T['titre'][0]
CH=[[38,45,50,53,57],[34,41,50,53,58],[41,48,53,57,60],[36,43,52,55,60]]
i0=T['regard'][0] if F=='v' else 0
# intro : nappe grave, piano, coeur
if A>0:
    put('mus',pad([26,38,45],A-i0+.6,420),i0,.34)
    for k,m in enumerate([62,65,69,64,62,60,57,58] ): 
        at=i0+(.9+k*1.2 if F=='h' else .1+k*.9)
        if at<A-.3: put('mus',piano(m),at,.2,(-1)**k*.3)
    for k in np.arange(i0+(.6 if F=='h' else 0),A-.4,1.2): put('fx',heart(),k,.42)
    r=min(4.2,A-i0-.4);put('mus',riser(r),A-r,.3)
# action
def groove(a,b,lv):
    n=int(round((b-a)/.15))
    for k in range(n):
        at=a+k*.15;c=CH[int((at-A+1e-6)//2.4)%4];pat=[0,0,2,0,3,0,2,0,0,0,4,0,3,0,2,3][k%16]
        put('mus',stac(c[pat]+12,1),at,.26 if k%4==0 else .17,.45*np.sin(k*1.9))
        if lv>1 and k%2==0: put('mus',stac(c[pat]+24),at,.1,-.5)
        pt='x..x..x.x..x.xx.' if lv>1 else 'x.....x.x.......'
        if pt[k%16]=='x': put('mus',taiko([62,62,74,88][k%4]),at,.6 if k%16==0 else .4,.2*np.sin(k))
        if lv>1 and k%8==4: put('mus',nm(filt(noise(.35),900,7000)*np.exp(-tm(.35)*14)),at,.2)
    for at in np.arange(a,b-.01,2.4):
        c=CH[int((at-A+1e-6)//2.4)%4];d=min(2.4,b-at)+.15;put('mus',brass([c[0],c[1],c[2]]+([c[3],c[4]] if lv>1 else []),d,1900 if lv>1 else 1000),at,.42 if lv>1 else .32);q=tm(d);put('mus',np.sin(2*np.pi*hz(c[0]-(12 if c[0]>36 else 0))*q)*np.minimum(q/.02,1)*np.minimum((d-q)/.1,1),at,.24)
    if lv>1:
        for k,at in enumerate(np.arange(a,b-.3,1.2)):put('mus',brass([[74,69,77,76,74,72,76,81,82,81][k%10]],1.3,3000,.04),at,.17,.15)
groove(A,B,1);groove(B,Q,2)
put('mus',riser(1.5),B-1.5,.3)
for a in(A,B): put('fx',boom(),a,.75)
# suspense, noir, titre
k0=Q
put('mus',pad([26,38],NO-Q+.1,260),Q,.3)
for k in np.arange(Q+.3,NO-.9,1.2 if F=='h' else .9): put('fx',heart(),k,.75)
put('fx',boom(2.8,40),Q,.6)
put('fx',boom(5,38),TI,1.0);put('mus',brass([26,38,45,50,57,62],min(4.6,DUR-TI-.3),2400,.02),TI,.55);put('mus',pad([50,57,62,65,69],DUR-TI,1500),TI,.22)
for k,m in enumerate([74,77,81]): put('mus',piano(m,3),TI+(.9 if F=='h' else .5)+k*.3,.26,(k-1)*.4);put('fx',taiko(60),TI+(.9 if F=='h' else .5)+k*.3,.34)
put('fx',rev(boom(1.0,50))*.5,TI-1.0 if F=='h' else TI-.55,.4)
# ---- bruitages par plan
LV={'entree':.05,'controle':.05,'course':.2,'crochet':.24,'tacle':.24,'volcan':.24,'frappe':.24,'colisee':.26,'plongeon':.26,'toit':.16,'envol':.28,'palais':.24,'vol':.22,'filet':.4,'minute':.07,'souffle':.03,'derniere':.05}
kick,bounce=nm(ms.kick()),nm(ms.bounce());roar=nm(ms.goal_roar());ooh=nm(ms.ooh())
cut=lambda x,d:x[:int(d*SR)]*np.minimum((d-tm(d)[:len(x[:int(d*SR)])])/.12,1)
for n,a,d,o,c in C:
    e=a+d;at=lambda x:a+x-o
    if n in LV: crowd(a,d,LV[n],900 if n=='souffle' else 5000)
    if n in('minute','souffle','derniere'):
        x=nm(ms.rain());x=np.tile(x,int(np.ceil((d+.2)*SR/len(x))))[:int((d+.02)*SR)];put('amb',x,a,.09 if n!='souffle' else .05)
    if n=='vestiaire':
        for q in(.25,.42):put('fx',nm(filt(noise(.2),1200,8000)*np.exp(-tm(.2)*60)),at(q),.18)
        q=tm(d);put('amb',filt(np.sign(np.sin(2*np.pi*100*q))*.5+noise(d)*.1,90,900)*np.minimum((d-q)/.3,1)*(q>.42),a,.035)
    if n=='entree':
        for i in range(6):
            x=at(1.2+i*.3)
            if a<=x<e:put('fx',boom(1.1,62),x,.4,(-1)**i*.5);put('fx',nm(filt(noise(.3),900,5000)*np.exp(-tm(.3)*26)),x,.16,(-1)**i*.5)
    if n=='controle':put('fx',bounce,at(.17),.4);put('fx',bounce,at(.5),.6)
    if n in('course','crochet'):
        for x in np.arange(a+.05,e-.05,.2):put('fx',filt(bounce,60,1500),x,.24)
    if n=='crochet':put('fx',whoosh(.5),at(.62),.45,.4);put('fx',boom(1.4,58),at(.95),.5)
    if n=='tacle':
        put('fx',rev(boom(.7,60)),at(1.08)-.7,.3);put('fx',boom(2.6,44),at(1.08),1.0);put('fx',kick,at(1.08),.8);put('fx',nm(filt(noise(1.0),500,3800)*np.exp(-tm(1.0)*5)),at(1.08),.22);put('fx',whoosh(1.4,.45,150,1500),at(1.2),.5)
        if e-at(1.3)>.8:put('amb',cut(ooh,min(2.2,e-at(1.3))),at(1.3),.5)
    if n in('volcan','colisee','toit','palais'):put('fx',whoosh(.7,.5,200,2400),a-.35,.5);put('fx',boom(1.5,48),a,.55)
    if n=='volcan':put('amb',cut(filt(nm(ms.thunder()),30,600),min(d,2)),a,.4)
    if n=='frappe':put('fx',kick,at(.5),1);put('fx',boom(1.8,50),at(.5),.85);put('fx',whoosh(.7,.3,400,5000),at(.52),.5)
    if n=='plongeon':put('fx',whoosh(1.0,.6),a,.45);put('amb',cut(ooh,min(d,1.2)),a+.1,.4)
    if n=='envol':put('fx',boom(2.2,42),a,1);put('fx',whoosh(1.1,.4,150,1800),a,.5)
    if n=='vol':put('fx',kick,a,.6);put('fx',whoosh(d+.2,.55,250,2600),a,.55)
    if n=='filet':put('fx',nm(filt(noise(.5),1500,7000)*np.exp(-tm(.5)*9)),at(.22),.4);put('fx',boom(2.2,46),at(.22),.8);put('amb',cut(roar,d),at(.15),.75)
    if n=='minute':put('fx',nm(ms.whistle(.55)),at(1.5),.16)
    if n=='derniere':
        for x in(.12,.55,.95,1.3):put('fx',filt(bounce,60,1400),at(x),.3)
        put('fx',rev(filt(noise(.8),300,5000)*np.exp(-tm(.8)*5))*.3,at(1.55)-.8,.5);put('fx',kick,at(1.55),1);put('fx',boom(1.6,40),at(1.55),1);put('fx',whoosh(1.5,.6,250,3000),at(1.6),.6)
# baisse de la musique sous les gros impacts, réverbération, silence total sur le noir
du=np.ones(len(bus['mus']))
for n,x in(('tacle',1.08),('frappe',.5),('envol',0),('filet',.22)):
    if n in T:
        i=int((T[n][0]+x-T[n][2])*SR);L=int(.7*SR);du[i:i+L]*=.35+.65*np.linspace(0,1,L)**1.5
bus['mus']*=du[:,None]
ir=rng.standard_normal((int(2.4*SR),2))*np.exp(-tm(2.4)*3.0)[:,None];ir=np.stack([filt(ir[:,0],150,4500),filt(ir[:,1],150,4500)],1);ir/=np.sqrt((ir**2).sum(0))
def reverb(x,k):
    n=len(x)+len(ir);return x+k*np.fft.irfft(np.fft.rfft(x,n,axis=0)*np.fft.rfft(ir,n,axis=0),n,axis=0)[:len(x)]
m=reverb(bus['mus'],.32)*1.0+reverb(bus['fx'],.26)+reverb(bus['amb'],.1)
g=np.ones(len(m));a,b=int(NO*SR),int(TI*SR);f=int(.05*SR);g[a:a+f]=np.linspace(1,.12,f);g[a+f:b]=.12;m*=g[:,None]
m=m[:N];m[-int(.8*SR):]*=np.linspace(1,0,int(.8*SR))[:,None];m=np.tanh(m*1.1)*.9
(m*32767).astype('<i2').tofile('m.raw')
subprocess.run(['ffmpeg','-y','-v','error','-f','s16le','-ar','44100','-ac','2','-i','m.raw','-af','loudnorm=I=-14:TP=-1.2:LRA=14','-ar','48000',f'son_{F}.wav'],check=True)
r=subprocess.run(['ffmpeg','-i',f'son_{F}.wav','-af','ebur128=peak=true','-f','null','-'],capture_output=True,text=True).stderr[-560:]
print(F,DUR,[l.strip() for l in r.splitlines() if 'I:' in l or 'Peak:' in l or 'LRA:' in l])
w=[np.sqrt((m[int(x*SR):int((x+.6)*SR)]**2).mean()) for x in np.arange(0,DUR,.6)];print(' '.join('%.2f'%v for v in w))
