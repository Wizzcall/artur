import os,sys,numpy as np,subprocess,functools,json
from scipy.signal import butter,sosfilt,fftconvolve,resample_poly
from edl import *
SR=48000; W=os.environ.get('SONS','../aud/w')+'/'; rng=np.random.default_rng(7); USED=set()
mt=lambda n:440*2**((n-69)/12)
def f(kind,fc,x,o=2): return sosfilt(butter(o,fc,kind,fs=SR,output='sos'),x,axis=0)
@functools.lru_cache(None)
def raw(k):
    USED.add(str(k)); c=f'{W}{k}.npy'
    if not os.path.exists(c):
        b=subprocess.run(['ffmpeg','-v','error','-i',f'{W}{k}.wav','-ac','2','-ar','48000','-f','f32le','-'],capture_output=True).stdout; q=f'{c}.{os.getpid()}.npy'; np.save(q,np.frombuffer(b,'f4').reshape(-1,2)); os.replace(q,c)
    return np.load(c).astype('f8')
def rms(x): m=x.mean(1)**2; n=min(4800,len(m)); return np.sqrt(np.convolve(m,np.ones(n)/n,'valid').max())+1e-9
def fade(x,a=.004,b=.03):
    x=x.copy();n=len(x);p=min(int(a*SR),n);q=min(int(b*SR),n)
    if p:x[:p]*=np.linspace(0,1,p)[:,None]
    if q:x[-q:]*=np.cos(np.linspace(0,np.pi/2,q))[:,None]
    return x
def speed(x,r): # r>1 : plus aigu et plus court
    n=int(len(x)/r); i=np.arange(n)*r; return np.stack([np.interp(i,np.arange(len(x)),x[:,c]) for c in(0,1)],1)
def cut(k,a=0,d=None,r=1,fi=.004,fo=.03):
    x=raw(k)[int(a*SR):None if d is None else int((a+d*r)*SR)]; x=speed(x,r) if r!=1 else x
    return fade(x/rms(x),fi,fo)
class Bus:
    def __init__(s,T): s.b=np.zeros((int((T+8)*SR),2))
    def put(s,t,x,db=0,pan=0):
        i=int(t*SR); 
        if i<0: x=x[-i:]; i=0
        n=min(len(x),len(s.b)-i); g=.1*10**(db/20)
        if n>0: s.b[i:i+n]+=x[:n]*g*np.array([min(1,1-pan),min(1,1+pan)])
def ir(T,lo,hi,seed):
    r=np.random.default_rng(seed); n=int(T*SR); t=np.arange(n)/SR; x=r.standard_normal((n,2))*(np.exp(-6.9*t/T)*(1-np.exp(-t/.012)))[:,None]
    x=f('low',hi,f('high',lo,x)); return x/np.sqrt((x**2).sum()/2)
HALL,ROOM=ir(3.6,180,5200,1),ir(1.1,220,6500,2)
def wet(x,h,k): return x+fftconvolve(x,h,axes=0)[:len(x)]*k
# ---- instruments : (fichier, note réelle)
Q={'trem':[(372860,40),(372854,47),(372858,50),(372862,53),(372853,57),(372857,60),(372855,71),(374614,72),(374485,76),(374613,83),(374484,52),(373803,79),(373796,84)],
'spic':[(372808,40),(372782,40),(372802,47),(372776,47),(372806,50),(372801,57),(372775,57),(372805,60),(372783,64),(372777,71),(374548,72),(374576,79),(374409,86),(374550,86)],
'sus':[(372822,40),(372833,50),(372824,53),(374457,50),(374462,65),(374454,83)],
'brass':[(374953,34),(375002,39),(374969,33),(375042,41),(374962,46),(374994,48),(375026,50)],
'tuba':[(374265,34),(374270,41),(374266,46),(374269,50)],'horn':[(373269,50),(373261,57),(373184,53)],
'org':[(373695,36),(373697,42),(373698,45),(373699,48),(373701,54)],'vln':[(373769,84),(373760,67),(373752,60)]}
cnt=[0]
@functools.lru_cache(None)
def tuned(k,semi,a,n): 
    x=raw(k)[int(a*SR):]; return speed(x,2**(semi/12))
def note(fam,m,d,fi=.01,fo=.15,short=False):
    c=sorted(Q[fam],key=lambda q:abs(q[1]-m)); c=[q for q in c if abs(q[1]-m)==abs(c[0][1]-m)]; cnt[0]+=1; k,r=c[cnt[0]%len(c)]
    x=tuned(k,m-r,0 if short else .12,0)
    if len(x)<d*SR and not short: # tenue prolongée par raccord croisé
        L=len(x); o=int(.6*SR); y=x[:L-o].copy() if False else x.copy(); seg=x[int(.5*SR):]; 
        while len(y)<d*SR:
            w=np.sin(np.linspace(0,np.pi/2,o))[:,None]; y=np.concatenate([y[:-o],y[-o:]*w[::-1]+seg[:o]*w,seg[o:]])
        x=y
    x=x[:int(d*SR)]; return fade(x/rms(x),fi,fo)*{'sus':1.5,'trem':1.25}.get(fam,1)
# ---- synthèse
def sub(d=2.2,a=68,b=30,drive=1.6,dec=2.2):
    t=np.arange(int(d*SR))/SR; fr=b+(a-b)*np.exp(-t*7); x=np.tanh(np.sin(2*np.pi*np.cumsum(fr)/SR)*drive)*np.exp(-t*dec); return fade(np.stack([x,x],1)/.7,.002,.2)
def riser(d,lo=200,hi=7000,p=2.2):
    n=int(d*SR);t=np.linspace(0,1,n); z=rng.standard_normal((n,2)); y=np.zeros_like(z); m=8; e=np.linspace(0,n,33).astype(int)
    bands=[f('band',[max(60,lo*(hi/lo)**(i/12)*.8),lo*(hi/lo)**(i/12)*1.25],z) for i in range(13)]
    for i,b in enumerate(bands): c=i/12; y+=b*np.exp(-((t-c)/.16)**2)[:,None]
    s=np.zeros(n)
    for q in(1,1.007,1.5,2.003): s+=np.sin(2*np.pi*np.cumsum(110*q*2**(t*1.5))/SR)
    y=y/rms(y)+(np.tanh(s*.6)*.35)[:,None]; return fade(y*(t**p)[:,None],.01,.012)
def drone(d,m,seed=3):
    t=np.arange(int(d*SR))/SR; r=np.random.default_rng(seed); o=[]
    for c in(0,1):
        x=0
        for h in range(1,9):
            for q in range(3): x=x+np.sin(2*np.pi*mt(m)*h*(1+r.normal(0,.0016))*t+r.uniform(0,6))/h**1.35*(1+.35*np.sin(2*np.pi*r.uniform(.05,.16)*t+r.uniform(0,6)))
        o.append(x)
    x=np.stack(o,1); return fade(f('low',900,x)/rms(x),1.2,1.2)
def bpf(x,a,b): return f('low',b,f('high',a,x))
def onsets(k,thr=.35,gap=.16):
    m=np.abs(raw(k)).max(1); e=np.convolve(m,np.ones(480)/480,'same'); e/=e.max(); o=[];i=0
    while i<len(e):
        if e[i]>thr: o.append(max(0,i-900)); i+=int(gap*SR)
        else: i+=1
    return o
def hits(k,d,**o): x=raw(k); return [fade(x[i:i+int(d*SR)]/rms(x[i:i+int(d*SR)]),.003,.08) for i in onsets(k,**o)]
FOOT,RUNF,LINO=hits(119132,.36),hits(273399,.26,gap=.2),hits(272556,.26,gap=.2)
TICK=hits(403001,.22,gap=.3)
def scream(kind):
    """Cri : une ou deux voix humaines, une bête en dessous, et une chute de grave ; chacun est différent."""
    P={'crawl':[(104035,1.55,2.2,.92,0),(326743,3.1,3,1.0,-1),(340940,2.0,1.1,.8,-6)],
    'double':[(241591,.42,2.4,.86,0),(410343,1.1,3,.9,-2),(202095,3.4,1,.7,-14)],
    'door':[(340940,1.4,1.8,.72,0),(276577,1.2,3,.95,-2),(104029,.25,2,1.12,-5)],
    'ceil':[(433735,7.6,2.2,.94,0),(320345,3.0,2.4,.85,-1),(104030,2.3,2,1.2,-6)],
    'stand':[(241592,1.35,2.6,.8,0),(326743,3.1,3.2,.78,0),(104030,2.2,2.4,.7,-3),(340940,2.0,1.1,.62,-4)],
    'o3':[(104029,.3,1.2,.62,-3),(340940,2.1,.9,.55,0)],'roar':[(185069,12.9,2.6,1.15,0),(276577,1.6,2.4,.8,-2)]}[kind]
    n=int(4*SR); y=np.zeros((n,2))
    for i,(k,a,d,r,db) in enumerate(P):
        x=cut(k,a,d,r,.004,.5); x=f('high',90,x); x=np.tanh(x*1.5)/1.1; m=min(n,len(x)); y[:m]+=x[:m]*10**(db/20)
        h=speed(x,.5); m=min(n,len(h)); y[:m]+=f('low',420,h)[:m]*.9*10**(db/20)   # la même voix, une octave plus bas : le corps du cri
    s=sub(2.6,96,32,2.6,1.5); y[:len(s)]+=s[:n]*1.15
    return fade(np.tanh(y*.75)*1.35,.002,1.2)
def impact(big=1):
    y=np.zeros((int(5*SR),2))
    for x,g in((cut(430977,0,4,.8,.001,1.5),.7),(cut(373934,0,5,.75,.001,2),.6),(sub(3,82,31,1.8,1.6),1),(cut(171505,0,1,.8,.001,.2),.6),(cut(375532,.1,5,.6,.001,2.5),.28*big)): m=min(len(y),len(x)); y[:m]+=x[:m]*g
    return y
IMP,SOFT=impact(),impact(.4)
def build(E,T,name):
    M,H,S,D,C=Bus(T),Bus(T),Bus(T),Bus(T),Bus(T)  # musique sèche, musique à réverbération, bruitages, ambiance, cris
    st=starts(E); at=lambda s,n=0:[q for q in st if q[1]==s][n]
    def hit(t,db=0): H.put(t,IMP,db)
    def boom(t,db=-4): H.put(t,SOFT,db)
    def stab(t,ms,d=1.2,db=-2):
        for m in ms: H.put(t,note('brass',m,d,.004,.5),db-4,rng.uniform(-.3,.3))
    def cluster(t0,t1,ms,a,b):
        n=int((t1-t0)*SR); g=10**(np.linspace(a,b,n)/20)[:,None]
        for m in ms: H.put(t0,note('trem',m,t1-t0,.25,.03)[:n]*g,0,rng.uniform(-.6,.6))
    def ost(t0,t1,pat,step,db,acc=4,end=0):
        i=0
        while t0+i*step<t1-1e-6:
            m=pat[i%len(pat)]; g=db+4+(end*(i*step)/(t1-t0))+(0 if i%acc==0 else -4.5)
            if m: M.put(t0+i*step+rng.uniform(0,.006),note('spic',m,.7,.001,.2,True),g,-.25 if m<55 else .3)
            i+=1
    def timp(t0,t1,step,db,ks=(373934,373919)):
        i=0
        while t0+i*step<t1-1e-6: H.put(t0+i*step,cut(ks[(i//4)%2],0,1.6,.84,.001,.6),db+(0 if i%4==0 else -5)); i+=1
    def tick(t0,t1,db=-13,step=.5):
        for i in range(int((t1-t0)/step+.01)): S.put(t0+i*step,TICK[i%len(TICK)],db-(i%2)*2,.25 if i%2 else -.25)
    def steps(t0,t1,iv,db,F=FOOT,pan=0):
        i=0
        while t0+i*iv<t1: S.put(t0+i*iv,F[(i*3+1)%len(F)],db+rng.uniform(-1.5,1.5),pan+(-.15 if i%2 else .15)); i+=1
    def cry(t,k,db=9): C.put(t,scream(k),db); H.put(t,cut(375497,.03,4,.8,.001,2),-7); H.put(t,IMP,-1)
    def whoosh(t,db=-9,k=402196,r=.8): x=cut(k,0,.5,r); S.put(t-np.abs(x).max(1).argmax()/SR,x,db)
    def rise(t0,t1,db): S.put(t0,riser(t1-t0),db)
    def rev(t,d,db): x=cut(375497,.04,d,.9,.3,.002)[::-1]; H.put(t-len(x)/SR,x*(np.linspace(0,1,len(x))**1.5)[:,None],db) # cymbale à l'envers, qui aspire vers le choc
    if name=='long':
        # ouverture
        D.put(0,cut(256862,2,16,1,.6,1.5),-19); D.put(0,drone(9.2,26),-13); S.put(.44,cut(249931,.62,.4),-8); S.put(.7,cut(434549,0,4),-7); S.put(4.6,cut(434549,.2,3.6),-6)
        steps(1.1,5.6,.52,-15); S.put(2.3,cut(273466,2.6,3,.8,.3,.8),-19,-.5)
        cluster(3,9,(74,75),-34,-15); cluster(6,9,(81,82,86),-30,-9); rise(6.4,9,-13)
        for i,x in enumerate((6.75,7.05,7.35,7.65,7.95)): S.put(x,cut(160828,.4+i*2.1,.35,.8),-6+i*.8); S.put(x,cut(395423,.02,.4,.75),-8)
        cry(9.5,'o3',5); stab(9.5,(38,39,45,50),1.3,2); cluster(9.5,10.6,(86,87,92),-6,-16)
        boom(10.5,-1); D.put(10.5,drone(4.2,26),-15); H.put(10.6,note('org',38,2.2,.3,.6),-14)
        rev(12.5,1.4,-9); hit(12.5,2); stab(12.5,(26,33,38,45),2.2,1); H.put(12.5,note('org',38,2.2,.02,.8),-9)
        # les trois lieux : l'horloge, puis l'orchestre s'épaissit d'un lieu à l'autre
        D.put(14.5,cut(256862,8,17,1,.3,1),-17); tick(14.5,40)
        a=[38,0,38,0,41,0,38,39]; ost(14.5,25,a,.25,-12,4,2)
        ost(25,32.5,[38,50,38,51,41,50,38,51],.25,-9.5,4,1); ost(32.5,40,[38,50,62,51,41,50,63,51],.25,-8.5,4,3)
        for t0,d,ms in((14.5,5.5,(38,50,57)),(20,5,(34,50,53)),(25,4,(31,50,55)),(29,3.5,(33,52,57)),(32.5,4,(38,53,57)),(36.5,3.5,(39,55,58))):
            for m in ms: H.put(t0,note('sus',m,d+.3,.6,.6),-13 if t0<25 else -11,(m-48)/30)
        for t,ms in((14.5,(26,38)),(25,(31,43)),(32.5,(26,38,45))): hit(t,-2); stab(t,ms,2,-3)
        for t in(17.5,20,23,27.5,30.5,35,38): boom(t,-8)
        S.put(17.6,cut(337163,.9,2.4,.7,.01,.8),-17,.4); S.put(23.1,cut(273466,1.5,2.2,.7,.05,.5),-13,-.3); S.put(25.4,cut(341612,.0,1.4),-20,.5); S.put(30.6,cut(125956,5.2,2,.8,.1,.5),-15,.3); S.put(33,cut(394731,3,7,1,.4,1),-25); S.put(38.1,cut(340606,.3,1.6,.6,.05,.6),-19,-.4)
        timp(32.5,40,.5,-9); cluster(35,40,(69,70,74),-24,-10); rise(36.5,40,-11)
        # l'éclair
        hit(40,-3); D.put(40,drone(3.4,26),-12); D.put(40,cut(242013,3,3,1,.2,.8),-16); S.put(41.25,cut(186907,5.33,3.4,1,.001,1.6),3); stab(41.25,(38,39,44,51),1.6,2); cluster(41.25,43,(86,87,93),-8,-26); H.put(41.25,sub(2.2,80,30,2,1.8),0)
        # le groupe, la coupure
        D.put(43.5,drone(8,26,5),-17); tick(43.5,49.5,-14); 
        for m in(50,57,62): H.put(43.5,note('sus' if m<60 else 'vln',m,3.2,.5,.5),-17)
        for m in(50,56,62): H.put(46.5,note('sus' if m<60 else 'vln',m,3.2,.5,.3),-15)
        S.put(48.4,cut(395423,.02,.4,.6),-10,.3); cluster(46.5,51.2,(74,75,80),-32,-11); D.put(49.5,cut(394731,6,1.75,1,.05,.01),-12)
        for x in(50.2,50.5,51.0,51.22): S.put(x-.09,cut(249931,.62,.25),-9); S.put(x,cut(341612,0,.3),-14)
        S.put(51.22,sub(1.6,150,24,1.2,1.8),2); S.put(51.22,cut(406197,.28,2.4,.7,.002,1),-7); H.put(51.6,cut(344407,.12,.55),-16); H.put(52,SOFT,-1); rev(54,1.2,-8)
        # la chasse
        hit(54,0); stab(54,(26,38),2,0); D.put(54,drone(15.5,26,8),-15); ost(54,59.5,[38,38,41,38,39,38,44,38],.25,-7,4,2); ost(59.5,69.5,[38,50,41,50,39,50,44,51,38,50,41,50,46,50,45,51],.125,-8,4,4)
        timp(54,59.5,.5,-8); timp(59.5,69.5,.25,-7); 
        for t,ms in((57,(34,41)),(59.5,(39,45)),(62.5,(32,44)),(65,(38,45,50)),(67.5,(39,46,51))): hit(t,-4); stab(t,ms,1.6,0)
        cluster(59.5,64,(74,75,80),-22,-10); cluster(64,69.5,(77,78,83,86),-18,-5); rise(65,69.5,-8)
        steps(54.1,57,.45,-12,LINO); steps(57.1,59.4,.38,-12); S.put(59.6,cut(426229,.5,2.6,.8,.1,.4),-8,-.5); steps(59.7,61.4,.62,-6,FOOT,-.4); S.put(61.4,cut(202095,3.4,.8,.7),-6,-.2)
        steps(62.6,64,.6,-12); C.put(64.1,scream('roar'),4); steps(65,67.4,.21,-7,RUNF); S.put(65.1,cut(434549,.2,2.3,1.15),-9); steps(67.5,69.5,.13,-5,RUNF,-.1); S.put(67.6,cut(326743,3.3,1.9,1.1,.3,.05),-5)
        # premier cri : tout s'arrête, on ne l'entend plus qu'arriver
        H.put(69.5,sub(1.5,60,28,1.3,2),-2); steps(69.7,71.3,.31,-9,FOOT,-.3); S.put(69.6,cut(202095,2.2,2,.75,.1,.02),-9); cluster(69.6,71.58,(81,82),-32,-10)
        for i,x in enumerate((69.9,70.35,70.75,71.05,71.3)): S.put(x,cut(160828,1+i*2,.3,.75),-7+i)
        cry(71.6,'crawl'); H.put(72.5,cut(375530,.1,3,.5,.001,1.5),-13)
        # les rôles : un temps fort par rôle, une couleur par rôle
        boom(73.5,-1); rev(75.5,1.3,-9); tick(75.5,98,-15)
        for t,ms in((75.5,(26,38)),(79.5,(27,39)),(83.5,(34,46)),(87,(31,43)),(90.5,(34,41)),(94.5,(33,45))): hit(t,-3); stab(t,ms,1.8,-3)
        for t0,d,ms in((75.5,2.9,(38,50,56)),(79.5,4,(39,51,54)),(83.5,3.5,(34,50,53)),(87,3.5,(31,50,58)),(90.5,4,(34,53,58)),(94.5,3.5,(33,52,57))):
            for m in ms: H.put(t0,note('sus',m,d+.2,.3,.5),-11,(m-48)/30)
        ost(79.5,98,[50,0,53,0,51,0,50,0,57,0,56,0,53,0,51,0],.125,-12,4,3); timp(83.5,98,.5,-11)
        cluster(76.5,78.81,(80,81),-28,-9); D.put(75.5,cut(394731,8,3,1,.1,.02),-20); S.put(76.3,cut(202095,1,2.1,.7,.2,.05),-11)
        cry(78.83,'double',7)
        steps(79.8,82.8,.52,-10); S.put(82.7,cut(336586,.0,1.1,.7,.01,.5),-6); S.put(83.1,cut(344407,.12,.5),-7)
        for i in range(8): H.put(84.2+i*.17,note('vln',74+[0,3,5,8,10,12,15,17][i],.5,.05,.4),-15+i*.4,i/12)
        H.put(87.6,cut(375550,.05,4,.6,.2,1),-13); S.put(87.3,cut(316797,12,3,.9,.4,.8),-14); steps(88,90.4,.6,-13,FOOT,.3)
        rise(90.9,91.9,-12); H.put(91.9,cut(375533,.05,3,1.6,.001,1.5),-9); S.put(92.4,cut(276577,1.2,1.8,.9,.05,.6),-9,-.4); 
        for m in(86,89,93): H.put(94.6,note('trem',m,3.3,.8,.6),-21,rng.uniform(-.6,.6))
        S.put(95,cut(316797,4,3,.8,.5,.8),-15,.4)
        # l'armoire : presque plus de musique
        S.put(97.95,cut(216872,0,.5,.9),-4); D.put(98,drone(10,26,11),-19); S.put(98.5,cut(434549,0,4.2),-10); steps(99,102.4,.78,-10,FOOT,-.2)
        for i in range(5): S.put(99.02+i*.78,cut(171505,0,.6,.7),-13)
        S.put(102.4,cut(426229,6.5,3.4,.75,.3,.3),-6); S.put(102.9,cut(434549,1.3,.45),-16)
        for m in(86,87): H.put(100.5,note('vln',m,7.6,2.5,.02),-22)
        S.put(103.5,cut(202095,2.6,2.4,.62,.1,.1),-5); S.put(105.9,cut(125956,5,2.2,.75,.2,.01),-6); steps(106.3,107.9,.55,-8)
        rise(107,108.2,-13); cry(108.2,'door')
        # le procès
        H.put(110,cut(375530,.05,8,.62,.001,3),-3); boom(110,-1); tick(110,121,-10); D.put(110,drone(11,26,4),-17); D.put(110,cut(402316,2,10.8,.9,.8,.1),-24)
        ost(110,118,[38,0,0,38,41,0,39,0],.25,-10,8,2); ost(118,121,[38,50,41,50,39,50,44,51],.125,-9,4,4)
        for t0,d,ms in((110,3.5,(38,50,57)),(113.5,2,(34,50,58)),(115.5,2.5,(33,49,57)),(118,3,(39,51,58))):
            for m in ms: H.put(t0,note('sus',m,d+.2,.3,.4),-11,(m-48)/30)
        for t in(113.5,115.5,118): hit(t,-6)
        S.put(116.65,cut(160828,2.5,.45,.7),-5,.4); timp(118,121,.25,-10); cluster(115.5,120.95,(74,75,81),-26,-9); rise(118.5,120.98,-11)
        boom(121,0); D.put(121,drone(2.2,26),-15); rev(123,1.5,-7)
        # l'emballement
        hit(123,2); stab(123,(26,38,45),2,2); ost(123,130,[50,62,53,62,51,62,56,63],.125,-7,4,4); ost(123,130,[38,38,39,38],.25,-6,2,3); timp(123,128,.25,-5); timp(128,130,.125,-6)
        for i in range(10): t=123+i*.5; stab(t,(38+i//2,45+i//2),.45,-2+i*.2); boom(t,-8)
        for i in range(8): H.put(128+i*.25,cut(406197,.3,.3,.8+i*.05,.001,.05),-8+i*.7)
        cluster(123,130,(74,75,80,86),-20,-3); cluster(126.5,130,(89,90,95),-18,-5); rise(125.5,130,-4)
        steps(124,124.5,.2,-7,RUNF); S.put(125.4,cut(336586,0,.6,.8),-8); S.put(127.4,cut(434549,.9,.6),-9)
        # silence, puis les deux cris
        S.put(130.7,cut(434549,.6,1.2,.95,.1,.2),-15); S.put(131.4,cut(160828,4.2,.5,.7),-12,.4); S.put(131.9,cut(160828,8,.6,.65),-9,-.2); S.put(132.1,cut(202095,3.2,.68,.7,.1,.005),-9)
        cry(132.8,'ceil',9); cry(133.63,'stand',12)
        # titre
        rev(136,1.2,-10); hit(136,3); stab(136,(26,33,38),4,0); D.put(136,drone(18.6,26,2),-13)
        for m in(38,45,50,53): H.put(136,note('org' if m<53 else 'sus',m,7,.05,2.5),-12)
        for i,m in enumerate((74,77,81,80,74,77,75,73)): H.put(138+i*1.0,note('vln' if m<74 else 'trem',m,1.1,.08,.6),-19)
        D.put(140,cut(256862,3,15,1,1.5,3),-19); boom(142.5,-6); S.put(139.4,cut(160828,2.5,.45,.7),-10,.4); tick(142.5,148.5,-17); rev(149,1,-12); boom(149,-2); stab(149,(26,38),3,-8); H.put(149,note('org',38,4.5,.05,2),-15); S.put(150.2,cut(160828,2.5,.45,.7),-13,.4)
        gate=[(9,9.45),(51.35,51.95),(129.98,130.45),(134.45,135.95)]
    else:
        D.put(0,drone(2.1,26),-10); cluster(0,1.98,(81,82,86),-14,-5); rise(.3,2,-9); H.put(0,SOFT,0)
        for i,x in enumerate((.1,.35,.65,.95,1.25)): S.put(x,cut(160828,.4+i*2.1,.35,.8),-4+i*.6); S.put(x,cut(395423,.02,.4,.75),-7)
        cry(2,'o3',7); stab(2,(38,39,45,50),1.1,2)
        hit(3,-1); tick(3,6.2,-10,.25); D.put(3,drone(3.4,26,5),-15); ost(3,6.2,[38,0,41,0,39,0,38,44],.125,-9); S.put(3.4,cut(395423,.02,.4,.6),-9,.3); cluster(3.5,6.2,(74,75,80),-24,-10)
        for x in(5.2,5.55,6.0,6.22): S.put(x-.09,cut(249931,.62,.25),-8); S.put(x,cut(341612,0,.3),-13)
        S.put(6.22,sub(1.2,150,24,1.2,2.4),0)
        hit(6.5,1); stab(6.5,(26,38),1.4,1); ost(6.5,13,[50,38,53,38,51,38,56,39],.125,-6,4,3); timp(6.5,13,.25,-6); D.put(6.5,drone(6.6,26,8),-15); cluster(8,13,(77,78,83,86),-20,-4); rise(9.5,13,-7)
        for t,ms in((8,(39,45)),(10,(38,45,50)),(11.5,(39,46,51))): hit(t,-2); stab(t,ms,1.2,1)
        steps(6.6,8,.36,-9,LINO); S.put(8.1,cut(426229,.5,1.6,.8,.1,.3),-7,-.4); S.put(9.1,cut(202095,3.4,.8,.7),-4); steps(10,11.5,.2,-6,RUNF); S.put(10,cut(434549,.2,1.5,1.15),-8); steps(11.5,13,.13,-4,RUNF); S.put(11.5,cut(326743,3.3,1.5,1.1,.2,.05),-4)
        cluster(13,13.98,(81,82),-14,-4); S.put(13,cut(202095,2.9,.98,.75,.05,.01),-5); 
        for i,x in enumerate((13.1,13.35,13.6,13.8)): S.put(x,cut(160828,1+i*2,.3,.75),-5+i)
        cry(14,'crawl')
        S.put(14.75,cut(216872,0,.5,.9),-5); S.put(15,cut(434549,0,2,1.05),-6); D.put(14.8,drone(2.6,26,11),-14); steps(15,16.3,.6,-6); S.put(16.1,cut(426229,6.8,1.1,.75,.1,.1),-4)
        for m in(86,87): H.put(15.2,note('vln',m,2.78,.8,.01),-15)
        S.put(17,cut(125956,5.4,1,.75,.05,.01),-5); rise(17.1,18,-9); cry(18,'door')
        for i,(t,ms) in enumerate(((18.5,(38,45)),(19.5,(41,48)),(20.5,(44,51)))): hit(t,0); stab(t,ms,.95,2); 
        ost(18.5,23.7,[50,38,53,38,51,38,56,39],.125,-6,4,3); timp(18.5,23.7,.25,-6); S.put(18.5,cut(336586,0,1,.8),-6); cluster(19.5,23.68,(77,78,83,86),-20,-3); rise(20.5,23.68,-5)
        hit(21.5,1); tick(21.5,23.6,-6,.25); S.put(22.8,cut(160828,2.5,.45,.7),-4,.4)
        S.put(24.75,cut(434549,.6,.8,1,.05,.05),-9); S.put(25.15,cut(160828,8,.5,.65),-7)
        cry(25.7,'stand',12)
        rev(26.5,.5,-12); hit(26.5,2); stab(26.5,(26,33,38),2.6,0); D.put(26.5,drone(4,26,2),-13); H.put(26.5,note('org',38,3.2,.02,1),-10); S.put(28.3,cut(160828,2.5,.45,.7),-9,.4); boom(28,-8)
        gate=[(23.72,24.6)]
    gc=134.42 if name=='long' else 999
    N=int(T*SR); mus=wet(M.b,HALL,.18)+wet(H.b,HALL,.3); fx=wet(S.b,ROOM,.22)+D.b; cr=wet(C.b,HALL,.26)
    e=np.abs(cr).max(1); k=int(.05*SR); e=np.convolve(e,np.ones(k)/k,'same'); duck=1/(1+e*5); rel=np.ones(int(.12*SR))/int(.12*SR); duck=np.convolve(duck,rel,'same')[:,None]
    g=np.ones(len(mus))
    for a,b in gate: i,j=int(a*SR),int(b*SR); r=int(.03*SR); g[i:j]=np.minimum(g[i:j],.06); g[i-r:i]=np.linspace(1,.06,r); g[j:j+r]=np.linspace(.06,1,r)
    g=g[:,None]; x=(mus*duck*g*.9+fx*(.35+.65*duck)*(.3+.7*g)+cr*np.where((np.arange(len(g))[:,None]>gc*SR)&(np.arange(len(g))[:,None]<(gc+1.5)*SR),(g-.06)/.94,1))[:N]
    x=f('high',24,x); lo=f('low',120,x); x=x-lo+lo.mean(1,keepdims=True) # grave au centre
    # niveau : limiteur doux à anticipation
    def lufs(p): 
        r=subprocess.run(['ffmpeg','-hide_banner','-nostats','-i',p,'-af','ebur128=peak=true','-f','null','-'],capture_output=True,text=True).stderr.split('Summary:')[1]
        import re; return float(re.search(r'I:\s+(-?[\d.]+)',r)[1]),float(re.search(r'LRA:\s+(-?[\d.]+)',r)[1]),float(re.search(r'Peak:\s+(-?[\d.]+)',r)[1])
    from scipy.ndimage import minimum_filter1d,uniform_filter1d
    gain=1.;out=f'{name}.wav'
    for it in range(5):
        y=x*gain; pk=np.abs(y).max(1); lim=np.minimum(1,.78/np.maximum(pk,1e-9)); lim=uniform_filter1d(minimum_filter1d(lim,961),961); z=np.tanh(y*lim[:,None])*1.24
        z[-int(.4*SR):]*=np.linspace(1,0,int(.4*SR))[:,None]
        subprocess.run(['ffmpeg','-y','-v','error','-f','f32le','-ar','48000','-ac','2','-i','-','-c:a','pcm_s24le',out],input=z.astype('f4').tobytes()); I,L,P=lufs(out); print(name,it,'I',I,'LRA',L,'crête',P)
        if abs(I+14)<.25: break
        gain*=10**((-14-I)/20)
    for n,b in(('mus',mus[:N]*gain),('fx',fx[:N]*gain),('cris',cr[:N]*gain)): print('  ',n,round(20*np.log10(np.sqrt((b**2).mean())+1e-9),1),'dB')
    json.dump(sorted(USED),open(f'used_{name}.json','w'))
if __name__=='__main__':
    n=sys.argv[1]; E=LONG if n=='long' else SHORT; q=starts(E)[-1]; build(E,q[0]+q[3],n)
