"""« Dernière minute » (tension) : morceau original, joué par de vrais instruments échantillonnés (MuseScore General, licence MIT)
et des effets CC0 (SFX Kit). Usage : python3 chanson.py h|v"""
import sys,json,subprocess,os,numpy as np,mido
from scipy.signal import butter,sosfilt,fftconvolve
from scipy.io import wavfile
F=sys.argv[1];SR=48000;BPM=120;B=.5;BAR=2.0
SF='/usr/share/sounds/sf3/MuseScore_General_Full.sf3';SFX='../snd/sfx/package/'
TL=json.loads(subprocess.check_output(['node','-e',"console.log(JSON.stringify(require('./timeline.js')))"]))[F]
C=[];t=0
for c in TL:C.append((c['n'],t,c['d'],c.get('o',0),c));t+=c['d']
DUR=t;st=lambda n:next(a for m,a,*_ in C if m==n)
bar=lambda s:int(round(s/BAR*1e6))/1e6

LIM=[1e9]
D1=st('crochet')/BAR;SU=st('minute' if F=='h' else 'souffle')/BAR;D2=st('filetD')/BAR;EN=st('affiche')/BAR;TOT=DUR/BAR;LK=st('looks')/BAR
P={}
def n(p,at,d,m,v=90):
    if at<LIM[0]-.01:P.setdefault(p,[]).append((at,min(d,LIM[0]-at),m,v))
Dm,Bb,Gm,A7,Eb,Fm_=(38,[57,62,65]),(34,[58,62,65]),(31,[58,62,67]),(33,[57,61,64]),(39,[58,63,67]),(41,[57,60,65])
PROG=[Dm,Bb,Gm,A7];PROG2=[Dm,Fm_,Bb,A7]
# thème : quatre notes qui montent et refusent de se poser (ré, fa, mi, do dièse)
TH=[[(0,1.5,62),(1.5,.5,65),(2,2,64)],[(0,1.5,62),(1.5,.5,65),(2,1,70),(3,1,69)],[(0,1.5,67),(1.5,.5,70),(2,1,69),(3,1,65)],[(0,2,64),(2,1,61),(3,1,69)]]
def theme(at,k,tr=0,v=100,haut=False,choeur=False):
    for b,d,m in TH[k%4]:
        x=at+b/4;d=d/4*.97;n('cuivres',x,d,m-12+tr,v);n('trombones',x,d,m-12+tr,v-6);n('cordes',x,d,m+tr,v)
        if haut:n('cordes',x,d,m+12+tr,v);n('trompette',x,d,m+tr,v-6)
        if choeur:n('choeur',x,d,m+tr,v+4);n('choeur',x,d,m+12+tr,v-8)
def ost(at,ch,tr=0,v=84,dbl=False):
    r,c=ch;R=r+12 if r<38 else r;pat=[R,R,R+12,R,R,c[0]-12,R,R+12] if R<50 else [R]*8
    for i in range(16):n('celli',at+i/16,.05,pat[i%8]+tr,v+(20 if i%4==0 else 0))
    if dbl:
        q=[c[2],c[1],c[0],c[1]]
        for i in range(16):n('ostinato',at+i/16,.045,q[i%4]+12+tr,v-4+(16 if i%4==0 else 0))
def low(at,ch,tr=0,v=104,plein=True):
    r=ch[0]+tr;n('basse',at,.34,r,v);n('basse',at+.375,.1,r,v-6);n('basse',at+.625,.3,r,v-4)
    if plein:
        for g in('guitareG','guitareD'):
            for i,d in((0,.3),(.375,.1),(.625,.1),(.75,.2)):
                for z in(0,7,12):n(g,at+i,d,r+z+(12 if r<33 else 0),v)
def pad(at,ch,tr=0,v=70,L=1,ch_=True):
    for m in ch[1]:n('nappe',at,L*1.02,m+tr,v);ch_ and n('choeur',at,L,m+tr,v-12)
K,SN,HH,OH,CR=36,38,42,46,49
def drums(at,lv=2,fill=False,crash=False):
    for i in([0,.375,.6875] if lv>1 else [0,.625]):n('batterie',at+i,.05,K,122)
    if lv>1:n('batterie',at+.25,.05,SN,108);n('batterie',at+.75,.05,SN,112)
    else:n('batterie',at+.5,.05,SN,122)
    if lv>1:n('batterie',at+.25,.05,39,104);n('batterie',at+.75,.05,39,108)
    h=16 if lv>1 else 8
    for i in range(h):n('batterie',at+i/h,.03,HH,[92,56,72,56][i%4])
    if lv>1:
        for i in range(4):n('batterie',at+.9375+i/64,.02,HH,60+i*8)
    if crash:n('batterie',at,.5,CR,122);n('batterie',at,.5,57,108)
    if fill:
        for i in range(8):n('batterie',at+.75+i/32,.03,SN,66+i*8)
    for i,q in((0,45),(.1875,50),(.375,47),(.5,45),(.6875,50),(.875,47)):n('taiko',at+i,.1,q,118 if i in(0,.5) else 90)
def braam(at,L=.9,tr=0,v=122):
    for m in(26,38,45,50):n('braam',at,L,m+tr,v)
    n('timbales',at,.5,38+tr,122);n('batterie',at,.5,CR,118)
def coeur_(at):n('taiko',at,.06,43,84);n('taiko',at+.11,.06,41,62)
def tension(s,e,v0,v1,tr=0,ch=None):
    """montée : trémolo qui grimpe par demi-tons, contrebasse tenue, coups de plus en plus serrés"""
    a=s;k=0;N=e-s
    while a<e-.01:
        LIM[0]=e;u=(a-s)/N;c=(ch or [Dm,Dm,Eb,A7])[k%4];v=int(v0+(v1-v0)*u);n('contrebasses',a,1,c[0]+tr,v+14);pad(a,c,tr,v-6,1,u>.4)
        for i in range(16):n('tremolo',a+i/16,.065,c[1][i%3]+(12 if u>.5 else 0)+tr,int(v+8*(i/16)))
        for i in range(16):
            w=(a+i/16-s)/N;st_=8 if w<.4 else 4 if w<.75 else 2
            if i%st_==0:n('taiko',a+i/16,.08,45 if i%8==0 else 50,int(56+62*w))
        a+=1;k+=1
def section(s,e,niv,tr=0,prog=PROG,crash=True):
    a=s;k=0
    while a<e-.01:
        LIM[0]=e;c=prog[k%4];la=a+1>=e-.01;low(a,c,tr,104,niv>1);ost(a,c,tr,86,niv>1);pad(a,c,tr,66+niv*4,1,niv>1);drums(a,2 if niv>1 else 1,la,crash and k%4==0)
        if niv>1:theme(a,k,tr,100+niv*3,niv>2,niv>2)
        elif k%2==0:n('cuivres',a,.2,c[1][0]+tr,104);n('trombones',a,.2,c[1][0]-12+tr,104);n('cuivres',a+.375,.12,c[1][1]+tr,98);n('trombones',a+.375,.12,c[1][1]-12+tr,98)
        a+=1;k+=1
    LIM[0]=1e9
# ouverture : horloge, cœur, une note de piano
NO=st('noir')/BAR
if F=='h':
    a=0;k=0
    while a<NO-.01:
        LIM[0]=NO;c=[Dm,Dm,Bb,Gm,A7][min(4,k)];n('contrebasses',a,1,c[0],60+k*7);pad(a,c,0,34+k*8,1,k>2)
        for b,d,m in TH[k%4]:n('piano',a+b/4,d/4*1.5,m+12,58+k*6);k>1 and n('piano',a+b/4,d/4*1.5,m,50+k*5)
        coeur_(a);coeur_(a+.5)
        if k>1:
            for i in range(16):n('tremolo',a+i/16,.065,c[1][i%3],30+k*9)
        if k>2:
            for i in range(8):n('celli',a+i/8,.05,c[0]+(12 if c[0]<38 else 0),56+k*8)
        a+=1;k+=1
    LIM[0]=1e9;braam(NO+.17,.5)
else:tension(0,NO,60,100);LIM[0]=1e9;braam(NO+.05,.3)
# chapitres : à chaque titre, un coup énorme puis la tension repart d'un cran plus haut
CH=[(st('cNova'),2),(st('cCareer'),2),(st('cClub'),3),(st('cTrain'),2)];TL_={n_:d for n_,a,d,o,c in C}
section(D1,st('cNova')/BAR,1)
if F=='h':
    x=st('cNova')/BAR;P['cuivres']=[q for q in P['cuivres']];LIM[0]=1e9
    for k in range(4,8):theme(D1+k,k,0,98)if D1+k<x-.01 else None
fins=[st('dix7' if F=='h' else 'cCareer')/BAR,st('cClub')/BAR,st('cTrain')/BAR,LK]
if F=='h':# le vestiaire : presque rien
    a=st('dix7')/BAR;LIM[0]=a+1.5
    for k in(0,1):n('contrebasses',a+k,1,38,66);pad(a+k,[Dm,A7][k],0,40,1,False);coeur_(a+k);coeur_(a+k+.5)
    for b,d,m in TH[0]+[(b+4,d,m) for b,d,m in TH[3]]:n('piano',a+b/4,d/4*1.5,m+12,70)
    LIM[0]=1e9
for(s_,niv),e in zip(CH,fins):
    s0=s_/BAR;d=TL_[[k for k in('cNova','cCareer','cClub','cTrain') if st(k)==s_][0]]/BAR;braam(s0,min(.9,d*.8));tension(s0,s0+d,64,104);LIM[0]=1e9
    section(s0+d,e,niv,0,PROG if niv<3 else PROG2)
# les tenues : un coup par tenue, puis plein régime
LIM[0]=LK+2
for i in range(8):
    c=[Dm,Dm,Bb,Bb,Gm,Gm,A7,A7][i];at=LK+i/4
    for m in(c[0],c[0]+12):n('basse',at,.16,c[0],116);n('trombones',at,.13,m+12,116);n('cuivres',at,.13,c[1][i%3],116);n('cuivres',at,.13,c[1][(i+1)%3],112)
    for m in c[1]:n('cordes',at,.13,m+12,112);n('choeur',at,.15,m,106)
    n('batterie',at,.05,K,124);n('batterie',at,.05,SN,112);n('taiko',at,.1,45,120);n('taiko',at+.125,.1,50,96)
    for j in range(4):n('batterie',at+j/16,.03,HH,[90,56,72,56][j]);n('celli',at+j/16,.05,c[0]+(12 if c[0]<38 else 0),96)
LIM[0]=1e9;section(LK+2,SU,3,0,PROG2)
# dernière minute
tension(SU,D2,46,116,0,[Dm,Dm,Bb,Gm] if F=='h' else [Dm,Eb,A7]);LIM[0]=D2-.1
a=SU
while a<D2-.2:coeur_(a);coeur_(a+.5);a+=1
LIM[0]=1e9
# délivrance : le thème, un ton plus haut, tout l'orchestre
section(D2,EN,3,2,PROG2);braam(D2,.7,2)
tr=2;braam(EN,1.3,tr);pad(EN,Dm,tr,96,1.5);n('timbales',EN,.9,38+tr,120);theme(EN,0,tr,92,True,True)
E1=EN+(1.75 if F=='h' else 1.05)
for b,d,m in TH[0]:n('piano',EN+1+b/4,d/4*1.6,m+12+tr,72)
if F=='h':
    pad(EN+1,Bb,tr,66);n('contrebasses',EN+1,1,34+tr,80)
    for b,d,m in TH[3]:n('piano',EN+2+b/4,d/4*1.6,m+12+tr,66)
    pad(EN+2,Dm,tr,56,1.6,False);n('contrebasses',EN+2,1.6,38+tr,72);coeur_(EN+2.5);coeur_(EN+3)
# ---------- instruments : (banque, programme, volume, panoramique, réverbération, coupe-bas)
I=dict(braam=(0,58,1.25,0,.45,28),piano=(0,0,.75,0,.3,60),cordes=(0,48,.62,-.15,.35,180),ostinato=(0,48,.42,-.4,.22,250),celli=(0,48,.5,.35,.22,90),nappe=(0,48,.36,.1,.45,160),tremolo=(0,44,.5,-.2,.4,150),contrebasses=(0,43,.6,0,.25,35),
 cuivres=(0,61,.62,.2,.32,110),trompette=(0,56,.34,.3,.35,250),trombones=(0,57,.46,-.1,.28,70),choeur=(0,52,.62,0,.5,160),cloches=(0,9,.2,.25,.5,400),guitareG=(0,30,.24,-.85,.1,110),guitareD=(0,29,.26,.85,.1,110),basse=(0,34,.72,0,.03,35),
 batterie=(128,16,1.0,0,.12,30),taiko=(0,116,.75,0,.35,35),timbales=(0,47,.8,0,.35,35))
os.makedirs('st_'+F,exist_ok=True)
def rendu(p):
    bk,pr,*_=I[p];mid=mido.MidiFile(ticks_per_beat=960);tk=mido.MidiTrack();mid.tracks.append(tk);tk.append(mido.MetaMessage('set_tempo',tempo=mido.bpm2tempo(BPM)))
    ch=9 if bk==128 else 0;tk.append(mido.Message('program_change',program=pr,channel=ch));rg=np.random.default_rng(len(p)*7);ev=[]
    for at,d,m,v in P[p]:
        j=0 if p in('batterie','basse')else rg.normal(0,.0025);x=max(0,at+j);v=int(np.clip(v+rg.normal(0,4),20,127));ev+= [(int(x*3840),1,m,v),(int((x+max(d,.02))*3840),0,m,0)]
    ev.sort(key=lambda e:(e[0],e[1]));l=0
    for x,on,m,v in ev:tk.append(mido.Message('note_on',note=int(m),velocity=v,channel=ch,time=x-l));l=x
    mid.save(f'st_{F}/{p}.mid');subprocess.run(['fluidsynth','-ni','-q','-g','.5','-r',str(SR),'-R','0','-C','0','-o','synth.polyphony=512','-F',f'st_{F}/{p}.wav',SF,f'st_{F}/{p}.mid'],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
from concurrent.futures import ThreadPoolExecutor
list(ThreadPoolExecutor(4).map(rendu,P))
N=int(DUR*SR);NN=N+SR*4
def hp(x,f,o=2):return sosfilt(butter(o,f,'hp',fs=SR,output='sos'),x,axis=0)
def lp(x,f,o=2):return sosfilt(butter(o,f,'lp',fs=SR,output='sos'),x,axis=0)
def fit(x):
    o=np.zeros((NN,2));x=x[:NN];o[:len(x)]=x;return o
rg=np.random.default_rng(3);L=int(2.8*SR);ir=rg.standard_normal((L,2))*np.exp(-np.arange(L)/SR*2.6)[:,None];ir[:int(.018*SR)]=0;ir=lp(hp(ir,220),5200);ir/=np.sqrt((ir**2).sum(0))
mus=np.zeros((NN,2));wet=np.zeros((NN,2));st0={}
for p in P:
    sr,x=wavfile.read(f'st_{F}/{p}.wav');x=x.astype(float)/32768;bk,pr,g,pa,rv,hpf=I[p];x=hp(fit(x),hpf)
    x/=np.sqrt((x[np.abs(x).max(1)>.004]**2).mean())+1e-9;x*=.11*g
    m=x.mean(1,keepdims=True);w=.55;x=m+(x-m)*(1+w) if abs(pa)<.6 else np.repeat(m,2,1);x*=np.array([np.cos((pa+1)*np.pi/4),np.sin((pa+1)*np.pi/4)])*1.414
    if p in('guitareG','guitareD'):x=lp(np.tanh(x*9)*.1,5200)*g*3.2
    if p=='braam':x=lp(np.tanh(x*7)*.2,1500)*1.5
    st0[p]=x;mus+=x;wet+=x*rv
# basse électronique sous la basse jouée, et pompage de la grosse caisse
sub=np.zeros(NN);
for at,d,m,v in P.get('basse',[]):
    i=int(at*BAR*SR);q=np.arange(int(min(d*BAR+.05,.7)*SR))/SR;f=440*2**((m-69)/12);f=f if f>38 else f*2;y=np.sin(2*np.pi*np.cumsum(f*(1+.9*np.exp(-q/.018)))/SR)*np.exp(-q*1.6)*np.minimum(q/.004,1)*np.minimum((q[-1]-q)/.04,1);j=min(NN,i+len(y));sub[i:j]+=y[:j-i]
mus+=np.tanh(sub*1.4)[:,None]*.15
duck=np.ones(NN);q=np.arange(int(.2*SR))/SR;e=1-.5*np.exp(-q/.06)
for at,d,m,v in P.get('batterie',[]):
    if m==K:
        i=int(at*BAR*SR);j=min(NN,i+len(e));duck[i:j]=np.minimum(duck[i:j],e[:j-i])
dr=st0['batterie']+st0['taiko'];mus=(mus-dr)*duck[:,None]+dr*1.12
for k in range(2):wet[:,k]=fftconvolve(wet[:,k],ir[:,k])[:NN]
mus+=wet*.9
# ---------- effets
cat={x['id']:x for x in json.load(open(SFX+'sounds.json'))['sounds']}
fx=np.zeros((NN,2));amb=np.zeros((NN,2));cache={}
def snd(i):
    if i not in cache:
        r=subprocess.run(['ffmpeg','-v','error','-i',SFX+cat[i]['file'],'-f','f32le','-ac','2','-ar',str(SR),'-'],capture_output=True).stdout;x=np.frombuffer(r,'<f4').reshape(-1,2).astype(float);cache[i]=x/np.abs(x).max()
    return cache[i]
def put(b,x,at,g=1):
    i=int(at*SR)
    if i<0:x=x[-i:];i=0
    x=x[:max(0,NN-i)];b[i:i+len(x)]+=x*g
def s(i,at,g=.5,sync=True):put(fx,snd(i),at-(cat[i].get('sync',{}).get('at',0) if sync else 0),g)
FO='../snd/foule/'
def reel(k,a=0,b=None):
    sr,x=wavfile.read(FO+k+'.wav');x=x.astype(float)/32768;x=x.mean(1) if x.ndim>1 else x
    x=np.interp(np.arange(int(len(x)*SR/sr))*sr/SR,np.arange(len(x)),x);x=hp(x,110)[int(a*SR):None if b is None else int(b*SR)];return x/np.sqrt((x**2).mean())*.1
MAR,AFL=reel('369419'),reel('410866');RUGIT=reel('130568',.2,14);BOUCLE=reel('113698');FAUTE=reel('189822',.15,3.4)
def boucle(x,n0,o):
    f=int(.25*SR);y=x.copy();r=np.linspace(0,1,f);y[:f]=y[:f]*np.sqrt(r)+y[-f:]*np.sqrt(1-r);y=y[:-f];return np.resize(np.roll(y,-int(o)%len(y)),n0)
def crowd(at,d,g,fi=.15,fo=.4):
    """vraies tribunes : Maracana (Rio) + Adelaide Oval, et une foule qui rugit quand l'action explose"""
    n0=int(d*SR)
    if n0<=0:return
    o=int(at*SR);A=boucle(MAR,n0,o);Bb=boucle(MAR,n0,o+11*SR);D=boucle(AFL,n0,o);y=np.stack([A+.45*D,Bb+.45*np.roll(D,1500)],1)
    if g>=.9:
        R1,R2=boucle(RUGIT,n0,0),boucle(RUGIT,n0,6*SR);G1=boucle(BOUCLE,n0,0);y+=np.stack([R1+.8*G1,R2+.8*np.roll(G1,2100)],1)*1.1
    q=np.arange(n0)/SR;y*=(np.minimum(q/fi,1)*np.clip((q[-1]-q)/fo,0,1))[:,None];put(amb,y,at,g*.8)
def faute(at,g=1):put(amb,np.stack([FAUTE,np.roll(FAUTE,500)],1)*np.clip((len(FAUTE)-np.arange(len(FAUTE)))/SR/.8,0,1)[:,None],at,g)
def coup(at,g=1):s('impact-heavy-hard',at,.55*g);s('cinematic-drum-massive',at,.55*g);s('boom-hit-strong',at,.5*g)
def but(at,g=1):s('impact-deep-hard',at,.5*g);s('boom-drop-strong',at,.42*g);s('cinematic-slam-big',at,.4*g);s('foley-fabric-slide',at+.02,.4*g)

def reel2(k,a=0,b=None,hpf=40):
    sr,x=wavfile.read(FO+k+'.wav');x=x.astype(float)/32768;x=x.mean(1) if x.ndim>1 else x;x=np.interp(np.arange(int(len(x)*SR/sr))*sr/SR,np.arange(len(x)),x);x=hp(x,hpf)[int(a*SR):None if b is None else int(b*SR)];return x/np.abs(x).max()
def st2(x,dl=600):return np.stack([x,np.roll(x,dl)],1)
def fo(x,a=.05,b=.4):
    N_=len(x);q=np.arange(N_)/SR;return x*(np.minimum(q/a,1)*np.clip((N_/SR-q)/b,0,1))[:,None]
PLUIE=reel2('380153',2,24,200);TONN=[reel2('17057',0,6),reel2('427417',0,9)]
def debut(x,s=.25):
    i=int(np.argmax(np.abs(x)>s));return x[max(0,i-int(.03*SR)):]
TONN=[debut(x) for x in TONN]
SIF=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i','/home/user/artur/ultimate-ragdoll-football/tools/sons/sources/WhistleShort.ogg','-f','f32le','-ac','1','-ar',str(SR),'-'],capture_output=True).stdout,'<f4').astype(float);SIF=st2(SIF/np.abs(SIF).max(),300)
def pluie(at,d,g):x=boucle(PLUIE,int(d*SR),0);y=boucle(PLUIE,int(d*SR),5*SR);put(amb,fo(np.stack([x,y],1)/max(1e-6,np.sqrt((x**2).mean()))*.1,.3,.4),at,g)
def tonnerre(at,k,g,L=4):x=TONN[k][:int(L*SR)];put(amb,fo(st2(x,900),.002,1.5),at,g)
def coeurfx(at,g=.42):
    q=np.arange(int(.4*SR))/SR;h=np.sin(2*np.pi*np.cumsum(46+36*np.exp(-q*30))/SR)*np.exp(-q*13);h=np.stack([h,h],1);put(fx,h,at,g);put(fx,h,at+.22,g*.7)
def fin(i,at,g):x=snd(i);put(fx,x,at-len(x)/SR,g)
for n_,a,d,o,c in C:
    T=lambda x:a+x-o;e=a+d;x=c.get('tr');k=c.get('k')
    if x=='zoom':s('whoosh-fast-hard',a,.4)
    if x=='flash' and k!='t':s('cinematic-drum-big',a,.45);s('bass-sub-drop-short',a,.4)
    if x=='fondu' and d>1.5:s('whoosh-slow-soft',a+.1,.2)
    if k=='t':# titre de mode : aspiration, choc, métal qui résonne
        s('reverse-whoosh-medium-strong',a,.5);s('cinematic-metal-massive',a,.34);s('cinematic-slam-massive',a,.5);s('boom-drop-strong',a+.02,.5);s('shimmer-short-bright',a+.5,.12);crowd(a,d,.4,.3,.3)
    elif k=='p':s('cinematic-drum-massive',a+c.get('at',0),.4);s('impact-deep-soft',a+c.get('at',0),.35)
    elif k=='t0':s('cinematic-slam-massive',a+c['at'],.75);s('cinematic-drum-massive',a+c['at'],.6);s('bass-sub-drop-long',a+c['at'],.5);fin('riser-1s-strong',e,.5);put(fx,SIF,e-.02,.3)
    elif c.get('x'):s('impact-medium-firm',a+c.get('at',.1),.24);s('digital-glitch-clear',a+c.get('at',.1),.1)
    if n_ in('rond','face','duel'):pluie(a,d+.4,.42);crowd(a,d+.3,.1,.8,.4)
    if n_=='rond':tonnerre(.1,1,.32,5)
    if n_=='face':tonnerre(a+1.6,0,.22,3)
    if n_=='crochet':s('swish-hard',T(.85),.4);s('move-spin',T(1.0),.2);crowd(a,d,.5)
    if n_=='petitpont':s('impact-light-hard',T(.35),.4);s('zip-in-hard',T(.66),.35);crowd(a,d,.6)
    if n_=='roulette':s('whoosh-medium-hard',T(.75),.4);s('swish-hard',T(1.15),.35);crowd(a,d,.6)
    if n_ in('tacle','tacleR','neige') and d>=1:q=T(1.08) if n_!='neige' else T(.53);s('swish-hard',q-.25,.35);coup(q,.95);s('whoosh-slow-hard',q+.6,.3);faute(q,1.3);crowd(a,d,.4)
    if n_ in('frappe','orage') and d>=1:q=T(.5) if n_=='frappe' else T(.4);coup(q,.95);s('whoosh-fast-hard',q+.12,.45);crowd(a,d,.4)
    if n_=='orage':tonnerre(a+.1,0,.9,2.6);pluie(a,d,.75)
    if n_=='pluie':pluie(a,d+.1,.8);[s('impact-light-soft',a+z*.2,.2) for z in range(int(d*5))]
    if n_=='neige' and d>=1:s('shimmer-short-soft',a+.05,.2)
    if n_=='plongeon' and d>=1:s('whoosh-slow-medium',a+.6,.35);s('impact-medium-hard',a+.95,.5);crowd(a,d,.6)
    if n_=='retourne' and d>=1:s('reverse-whoosh-medium-strong',T(1.45),.4);coup(T(1.45),1);s('whoosh-fast-hard',T(1.55),.45);crowd(T(.7),1.6,.95)
    if n_=='eclair' and d>=1:s('digital-power-up',T(.0),.25);coup(T(.55),.7);s('whoosh-slow-hard',T(.8),.55);s('bass-808-medium',T(.55),.4);crowd(a,d,.5)
    if n_=='rempart' and d>=1:s('reverse-whoosh-short-strong',T(.62),.45);coup(T(.62),1.1);s('cinematic-metal-big',T(.62),.35);s('whoosh-slow-medium',T(1.1),.3);crowd(a,d,.6)
    if n_ in('retourne','neige','eclair','plongeon','rempart') and d<1:coup(a+.02,.7);s('whoosh-fast-hard',a+.2,.35);crowd(a,d+.1,1)
    if n_=='nations':crowd(a,d+.3,1.0,.5,.5);[s('impact-deep-firm',a+z,.2) for z in(1,2,3) if z<d]
    if n_=='passe':s('impact-medium-hard',T(.42),.5);s('whoosh-medium-medium',T(.7),.35);crowd(a,d,.6)
    if n_=='filetB':but(a+.22,.9);crowd(a+.2,d+.6,1.1,.08,.8)
    if n_=='dix7':s('bass-rumble-long',a,.25);s('mechanical-switch-heavy',a+.2,.3)
    if n_[:6]=='marche':s('mechanical-shutter-heavy',a,.4);s('impact-heavy-firm',a,.45);crowd(a,d,.3+.25*(int(n_[-1])-1),.05,.1)
    if n_=='vol':s('impact-heavy-firm',a,.45);s('whoosh-slow-hard',a+.8,.4);crowd(a,d,.6)
    if n_ in('club','vingt'):crowd(a,d+.1,.7);[s('impact-deep-soft',a+z*.5,.2) for z in range(int(d*2))]
    if n_=='vingt':s('mechanical-shutter-heavy',a+.9,.4)
    if n_ in('coupe','groupe','joie'):crowd(a,d+.3,1.15,.15,.5);s('celebration-confetti',a+.3,.3)
    if n_=='coupe':coup(T(.72),.8);s('shimmer-long-bright',T(.75),.28)
    if n_=='faceaubut':[s('impact-heavy-soft',T(.35+z*.42+.18),.42) for z in range(4)];coup(T(2.35),.8);s('impact-medium-hard',T(2.87),.4);crowd(T(2.4),.8,.6)
    if n_=='construit':[s('impact-medium-firm' if z%2 else 'foley-wood-touch',T(.1+z*.16+.2),.36) for z in range(15) if T(.3+z*.16)>a]
    if n_=='anneau':coup(T(.32),.6);s('whoosh-medium-hard',T(.6),.4);s('tone-ding-high',T(.85),.4);s('notification-success-sparkle',T(.86),.25);s('impact-heavy-hard',T(1.32),.5)
    if n_=='looks':[(s('swipe-fast-firm',a+z*.5,.35),s('impact-heavy-firm',a+z*.5,.34),s('mechanical-shutter-light',a+z*.5,.3)) for z in range(8)];crowd(a,d,.8)
    if n_=='carton':q=T(.5);put(fx,SIF,a+.05,.42);s('foley-card-slide',q-.1,.4);coup(q,.75);faute(a+.5,1.5);crowd(a,d,.5)
    if n_=='rang':[(s('tone-step-%d'%(z+1),a+z*.5,.3),s('impact-deep-firm',a+z*.5,.35)) for z in range(4)];s('riser-2s-soft',a+2,.3);crowd(a,d,.8)
    if n_=='minute':s('bass-sub-drop-long',a,.5);crowd(a,d,.16,.6)
    if n_ in('minute','souffle'):
        for z in np.arange(a+.0,e-.05,1.0):coeurfx(z)
        put(fx,fo(snd('time-clock-fast')[:int(min(d,2.5)*SR)],.05,.1),a,.8)
        if n_=='souffle':crowd(a,d,.1,.3,.3)
    if n_=='derniere':coeurfx(a);coup(T(1.55),1);s('reverse-whoosh-medium-strong',T(1.55),.35);crowd(a,d,.15)
    if n_=='suivi':fin('riser-2s-strong',D2*BAR,.55);crowd(a,d-.15,.7,1.2,.06)
    if n_=='filetD':but(a+.3,1.2);s('cinematic-thunder-massive',a+.3,.35);crowd(a+.05,d+1.0,1.5,.05,.8)
    if n_=='affiche':
        sl=.6 if d<6 else 1;crowd(a,3,.55,.1,2.2);s('cinematic-slam-massive',a+.02,.5);s('reverse-whoosh-long-strong',a+1.7*sl,.35);s('cinematic-metal-massive',a+1.7*sl,.3);s('cinematic-drum-massive',a+1.7*sl,.6);s('shimmer-medium-bright',a+2.3*sl,.25);s('cinematic-drum-massive',a+3.6*sl,.5);s('boom-drop-strong',a+3.6*sl,.35);tonnerre(a+3.6*sl,1,.25,3.5)
if F=='h':
    z=snd('time-clock');q=0
    while q<10-.1:put(fx,z[:int(min(3,10-q)*SR)],q,.95);q+=3
# silence net juste avant les deux refrains, musique abaissée sous les impacts
g=np.ones(NN);
for z in [e_ for n_,a_,d_,o_,c_ in C if c_.get('k')=='t' for e_ in[a_]]+[D1*BAR]:
    j=int(z*SR);i=j-int(.14*SR);r=int(.03*SR);g[i:i+r]*=np.linspace(1,0,r);g[i+r:j]=0
i,j=int((D2*BAR-.16)*SR),int(D2*BAR*SR);r=int(.03*SR);g[i:i+r]*=np.linspace(1,0,r);g[i+r:j]=0;amb[i:j]*=.1
w=fftconvolve(fx.mean(1),ir[:,0])[:NN]*.16;fx+=np.stack([w,np.roll(w,400)],1)
def rms(x):return np.sqrt((x**2).mean())
print('niveaux mus/fx/amb %.3f %.3f %.3f'%(rms(mus[:N]),rms(fx[:N]),rms(amb[:N])))
env=np.sqrt(np.maximum(sosfilt(butter(1,6,'lp',fs=SR,output='sos'),(fx**2).sum(1)),0));mus*=(1/(1+env*1.6))[:,None]
m=mus*g[:,None]*1.15+fx*.62+amb*.62
# matriçage : fréquences graves au centre, compression douce, limiteur
lo=lp(m,120);m=m-lo+lo.mean(1,keepdims=True)
pk=np.sqrt(np.maximum(sosfilt(butter(1,9,'lp',fs=SR,output='sos'),(m**2).mean(1)),1e-9));m*=(np.minimum(1,(.17/pk)**.4))[:,None];m=np.tanh(m*.85)/.85
# dynamique de bande-annonce : les passages de tension respirent, les refrains explosent
W_={'rond':.5,'face':.6,'duel':.72,'noir':1,'dix7':.42,'minute':.42,'souffle':.52,'derniere':.72,'suivi':.9,'filetD':1.12,'joie':1.05,'groupe':1.05,'affiche':1}
au=np.ones(NN)
for n_,a_,d_,o_,c_ in C:au[int(a_*SR):int((a_+d_)*SR)]=.78 if c_.get('k')=='t' else W_.get(n_,.9 if a_<LK*BAR else 1.0)
au[int(DUR*SR):]=1;w_=int(.05*SR);au=np.convolve(np.pad(au,(w_,w_),'edge'),np.ones(w_)/w_,'same')[w_:-w_];m*=au[:,None]
m=m[:N];r=int(1.1*SR);m[-r:]*=np.linspace(1,0,r)[:,None]**1.5
wavfile.write('mix.wav' if F=='h' else 'mixv.wav',SR,(np.clip(m,-1,1)*32767).astype('<i2'))
src='mix.wav' if F=='h' else 'mixv.wav'
def lufs(f):
    r=subprocess.run(['ffmpeg','-nostats','-i',f,'-af','ebur128=peak=true','-f','null','-'],capture_output=True,text=True).stderr.split('Summary')[-1].split();return float(r[r.index('I:')+1]),float(r[r.index('Peak:')+1]),float(r[r.index('LRA:')+1])
G=-13.5-lufs(src)[0]
subprocess.run(['ffmpeg','-y','-v','error','-i',src,'-af',f'bass=g=-1.5:f=80,equalizer=f=3200:t=q:w=.8:g=2,volume={G}dB,alimiter=limit=0.86:attack=3:release=60:level=0','-ar','48000',f'son_{F}.wav'],check=True)
print(F,DUR,'LUFS/crête/LRA',lufs(f'son_{F}.wav'),'mesures',D1,LK,SU,D2,EN)
print(' '.join('%.2f'%rms(m[int(x*SR):int((x+1.6)*SR)]) for x in np.arange(0,DUR-.1,1.6)))
for p in P:print(p,'%.3f'%rms(st0[p][:N]),end=' ')
