"""« Remontada » : morceau original, joué par de vrais instruments échantillonnés (MuseScore General, licence MIT)
et des effets CC0 (SFX Kit). Usage : python3 chanson.py h|v"""
import sys,json,subprocess,os,numpy as np,mido
from scipy.signal import butter,sosfilt,fftconvolve
from scipy.io import wavfile
F=sys.argv[1];SR=48000;BPM=150;B=.4;BAR=1.6
SF='/usr/share/sounds/sf3/MuseScore_General_Full.sf3';SFX='../snd/sfx/package/'
TL=json.loads(subprocess.check_output(['node','-e',"console.log(JSON.stringify(require('./timeline.js')))"]))[F]
C=[];t=0
for c in TL:C.append((c['n'],t,c['d'],c.get('o',0),c));t+=c['d']
DUR=t;st=lambda n:next(a for m,a,*_ in C if m==n)
bar=lambda s:int(round(s/BAR*1e6))/1e6
D1=st('course' if F=='h' else 'crochet')/BAR;BR=st('minute' if F=='h' else 'souffle')/BAR;D2=st('filetD')/BAR;EN=st('affiche')/BAR;TOT=DUR/BAR
# ---------- partition : notes = piste -> [(temps en mesures, durée en mesures, note, force)]
P={}
def n(p,at,d,m,v=90):P.setdefault(p,[]).append((at,d,m,v))
AM,Fm,CM,GM,DM,EM=(45,[57,60,64]),(41,[57,60,65]),(48,[55,60,64]),(43,[55,59,62]),(50,[57,62,65]),(40,[56,59,64])
HOOK=[[(0,1.5,76),(1.5,.5,74),(2,1,72),(3,1,76)],[(0,1.5,81),(1.5,.5,79),(2,1,77),(3,1,72)],[(0,1.5,79),(1.5,.5,76),(2,1,79),(3,1,84)],[(0,1.5,83),(1.5,.5,81),(2,1,79),(3,1,74)]]
HOOK2=[HOOK[0],HOOK[1],HOOK[2],[(0,1.5,83),(1.5,.5,84),(2,2,86)]]
PROG=[AM,Fm,CM,GM]
def lead(at,k,tr=0,full=True,last=False):
    for b,d,m in (HOOK2 if last else HOOK)[k%4]:
        x=at+b/4;d=d/4*.96
        n('cordes',x,d,m+tr,104);n('cordes',x,d,m-12+tr,96)
        if full:n('cuivres',x,d,m-12+tr,108);n('trompette',x,d,m+tr,92);n('choeur',x,d,m-12+tr,104);n('choeur',x,d,m+tr,92);n('cloches',x,d,m+12+tr,58)
def ost(at,ch,tr=0,v=84):
    r,c=ch;pat=[0,2,1,2,0,2,1,2,0,2,1,2,0,1,2,1]
    for i in range(16):n('ostinato',at+i/16,.045,c[pat[i]]+tr,v+(14 if i%4==0 else 0));(i%2==0) and n('celli',at+i/16,.06,(r if r>42 else r+12)+tr,v+(16 if i%4==0 else 2))
def low(at,ch,tr=0,v=100,L=1):
    r,c=ch;r=r-12 if r>=45 else r
    for i in(0,.375,.5,.875) :n('basse',at+i,.12 if i else .34,r+tr,v)
    n('trombones',at,L*.95,(r+12)+tr,v-8);n('trombones',at,L*.95,r+19+tr,v-16)
    for g in('guitareG','guitareD'):
        for i in(0,.375,.5,.75):n(g,at+i,.11 if i else .33,r+12+tr,v);n(g,at+i,.11 if i else .33,r+19+tr,v)
def pad(at,ch,tr=0,v=70,L=1):
    for m in ch[1]:n('nappe',at,L*1.02,m+tr,v);n('choeur',at,L*1.0,m+tr,v-14)
K,SN,HH,OH,CR,TM=36,38,42,46,49,[50,47,45,43]
def drums(at,full=True,fill=False,crash=False):
    for i in([0,.375,.625,.75] if full else [0,.5]):n('batterie',at+i,.05,K,118)
    n('batterie',at+.5,.05,SN,122);n('batterie',at+.5,.05,40,112);full and n('batterie',at+.5,.05,39,104)
    for i in range(16 if full else 8):n('batterie',at+i/(16 if full else 8),.03,HH,[84,48,64,48][i%4])
    if full:n('batterie',at+.875,.05,OH,80)
    if crash:n('batterie',at,.5,CR,120);n('batterie',at,.5,57,104)
    if fill:
        for i in range(6):n('batterie',at+.625+i/16,.05,TM[min(3,i//2+0)],96+i*5);n('batterie',at+.625+i/16,.05,SN,70+i*9)
    for i in(0,.1875,.375,.75):n('taiko',at+i,.1,[45,50,50,47][int(i*5)%4],116 if i==0 else 92)
# intro : piano seul, puis cordes, puis montée
a=0;k=0
while a<D1-.01:
    ch=PROG[k%4];L=min(1,D1-a);h=a>=D1*.42
    for b,d,m in HOOK[k%4]:
        if b/4<L-(.55 if a+1>=D1 and F=='h' else 0):n('piano',a+b/4,d/4*1.4,m-12,70+int(20*a/D1));h and n('cordes',a+b/4,d/4,m-12,52+int(34*a/D1))
    if L==1 or F=='v':
        n('piano',a,1,ch[0],70);n('piano',a+.5 if L>.6 else a,.5,ch[0]+7,54);pad(a,ch,0,42+int(34*a/D1),L)
        if h:
            for i in range(int(8*L)):n('taiko',a+i/8,.1,45 if i%4==0 else 50,50+int(50*(a+i/8)/D1))
    a+=1;k+=1
def section(s,e,kind,tr=0):
    a=s;k=0
    while a<e-.01:
        L=min(1,e-a);la=a+1>=e-.01
        if kind=='B':ch=PROG[k%4]
        else:ch=[Fm,GM,AM,AM,Fm,GM,CM,EM][k%8]
        low(a,ch,tr);ost(a,ch,tr);pad(a,ch,tr,74);drums(a,True,la or k%4==3,k%4==0)
        if kind=='B':lead(a,k,tr,True,la)
        else:
            for b,d,m in([(0,.75,0),(1,.75,1),(2,.5,2),(3,.5,1)] if k%2 else [(0,1.5,2),(2,1.5,1)]):x=ch[1][m]+12;n('cuivres',a+b/4,d/4,x-12+tr,106);n('trompette',a+b/4,d/4,x+tr,88);n('cordes',a+b/4,d/4,x+12+tr,96)
        a+=1;k+=1
S1=st('volcan')/BAR
section(D1,S1,'B');section(S1,BR,'C')
# suspense
a=BR;k=0;seq=[AM,AM,Fm,Fm,DM,EM,EM] if F=='h' else [AM,Fm,EM]
while a<D2-.01:
    ch=seq[min(k,len(seq)-1)];u=(a-BR)/(D2-BR);pad(a,ch,0,44+int(46*u));n('contrebasses',a,1,ch[0]-12 if ch[0]>=45 else ch[0],70+int(30*u))
    if k<5:
        for i,m in enumerate([ch[1][2]+12,ch[1][1]+12]):n('piano',a+i/2,.7,m,66)
    if u>.3:
        for i in range(16):
            if a+i/16<D2-.3:n('tremolo',a+i/16,.07,ch[1][i%3]+12,44+int(60*u));(i%(4 if u<.7 else 2)==0) and n('taiko',a+i/16,.1,45,56+int(60*u))
    a+=1;k+=1
section(D2,EN,'B',2)
# fin : accord tenu, le thème revient au piano, accord final majeur
tr=2;pad(EN,AM,tr,96,1.6);low(EN,AM,tr);n('batterie',EN,1,CR,124);n('batterie',EN,1,57,120);n('timbales',EN,.9,45,120);n('cuivres',EN,1.4,57+tr,104);n('cuivres',EN,1.4,64+tr,100)
for j,ch in enumerate([Fm,CM,GM] if F=='h' else [Fm]):
    pad(EN+1+j,ch,tr,72-6*j);n('contrebasses',EN+1+j,1,ch[0],72)
E0=EN+(4 if F=='h' else 2)
for j in range(4 if F=='h' else 2):
    for b,d,m in HOOK[j%4] if j or 1 else []:
        n('piano',EN+j+b/4,d/4*1.6,m+tr,74-j*3);n('cloches',EN+j+b/4,d/4,m+12+tr,40)
for m in(45,57,61,64,69,73):n('piano',E0,2,m+tr,66);n('nappe',E0,1.7,m+tr,60)
# ---------- instruments : (banque, programme, volume, panoramique, réverbération, coupe-bas)
I=dict(piano=(0,0,.75,0,.3,60),cordes=(0,48,.62,-.15,.35,180),ostinato=(0,48,.42,-.4,.22,250),celli=(0,48,.5,.35,.22,90),nappe=(0,48,.36,.1,.45,160),tremolo=(0,44,.5,-.2,.4,150),contrebasses=(0,43,.6,0,.25,35),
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
    st0[p]=x;mus+=x;wet+=x*rv
# basse électronique sous la basse jouée, et pompage de la grosse caisse
sub=np.zeros(NN);
for at,d,m,v in P.get('basse',[]):
    i=int(at*BAR*SR);q=np.arange(int(min(d*BAR+.05,.7)*SR))/SR;f=440*2**((m-69)/12);f=f if f>38 else f*2;y=np.sin(2*np.pi*f*q)*np.minimum(q/.004,1)*np.minimum((q[-1]-q)/.04,1);j=min(NN,i+len(y));sub[i:j]+=y[:j-i]
mus+=np.tanh(sub*1.4)[:,None]*.11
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
for n_,a,d,o,c in C:
    T=lambda x:a+x-o;e=a+d;x=c.get('tr')
    if x=='zoom':s('whoosh-fast-hard',a,.4)
    if x=='flash':s('cinematic-drum-big',a,.42);s('bass-sub-drop-short',a,.4);s('whoosh-medium-hard',a,.3)
    if x=='fondu' and d>1.5:s('whoosh-slow-soft',a+.1,.2)
    if n_=='survol':s('cinematic-thunder-big',.15,.3);crowd(a,d+.2,.35,1.5)
    if n_ in('tacleR','tacle'):s('swish-hard',T(.8),.35);coup(T(1.08),1);s('whoosh-slow-hard',T(1.7),.35)
    if n_ in('tacleR','tacle'):faute(T(1.12),1.5);crowd(a,d,.3)
    if n_ in('filetA','filetB','filetC'):but(a+.22,1);n_!='filetA' and crowd(a+.2,d+1.2,1.0,.1,1)
    if n_=='sol':crowd(a,d,.12,.5)
    if n_=='equipe':
        s('riser-2s-strong' if d>2 else 'riser-1s-strong',a+d+(.8 if F=='h' else 0)-.02,.0);z=snd('riser-2s-strong' if d>2 else 'riser-1s-strong');put(fx,z,D1*BAR-len(z)/SR-.02 if F=='v' else a+d-len(z)/SR+.1,.42)
        crowd(a,d,.35,.5)
    if n_=='noir':s('bass-sub-drop-long',a,.35)
    if n_=='course':[s('impact-light-medium',a+k*.2,.16) for k in range(8)] if 'impact-light-medium' in cat else [s('impact-light-soft',a+k*.2,.18) for k in range(8)]
    if n_=='crochet':s('swish-hard',T(.85),.4);s('move-spin',T(1.0),.22)
    if n_=='petitpont':s('impact-light-hard',T(.35),.4);s('zip-in-hard',T(.66),.35)
    if n_=='passe':s('impact-medium-hard',T(.42),.5);s('whoosh-medium-medium',T(.7),.35)
    if n_=='retourne':s('reverse-whoosh-medium-strong',T(1.45),.35);coup(T(1.45),1.05);s('whoosh-fast-hard',T(1.55),.45);crowd(T(.7),1.4,.5)
    if n_=='frappe':coup(T(.5),1);s('whoosh-fast-hard',T(.62),.45)
    if n_ in('volcan','colisee','toit','palais'):s('whoosh-medium-medium',a+.15,.25);crowd(a,d+.15,.5)
    if n_=='plongeon':s('whoosh-slow-medium',a+.6,.35);s('impact-medium-hard',a+.95,.45)
    if n_=='slalom':[s('swish-medium',a+.2+k*.44,.28) for k in range(3)]
    if n_=='vol':s('impact-heavy-firm',a,.45);s('whoosh-slow-hard',a+.8,.35)
    if n_=='envol':s('cinematic-slam-massive',a,.6);s('whoosh-slow-medium',a+.5,.3)
    if n_ in('fete','joie','groupe'):crowd(a,d+.4,1.0,.15,.5)
    if n_=='minute':s('bass-sub-drop-long',a,.45);crowd(a,d,.14,.6)
    if n_ in('minute','souffle','derniere'):
        for k in np.arange(a+.2,min(e,T(1.3)) if n_=='derniere' else e-.1,.8):
            q=np.arange(int(.4*SR))/SR;h=np.sin(2*np.pi*np.cumsum(46+36*np.exp(-q*30))/SR)*np.exp(-q*13);put(fx,np.stack([h,h],1),k,.42);put(fx,np.stack([h,h],1),k+.22,.3)
    if n_=='derniere':coup(T(1.55),1);s('reverse-whoosh-medium-strong',T(1.55),.3)
    if n_=='suivi':
        z=snd('riser-2s-strong');put(fx,z,D2*BAR-len(z)/SR,.5);crowd(a,d-.12,.6,1.4,.08);s('cinematic-metal-big',a+.2,.2)
    if n_=='filetD':but(a+.3,1.25);s('cinematic-thunder-massive',a+.3,.4);crowd(a+.25,d+1.4,1.5,.06,1)
    if n_=='joie':s('celebration-confetti',a+.2,.35)
    if n_=='trophee':coup(T(.72),1);s('shimmer-long-bright',T(.75),.3);s('celebration-fireworks',T(1.0),.35);crowd(a,d+.5,1.0,.2,.6)
    if n_=='affiche':sl=.6 if d<6 else 1;crowd(a,2.5,.5,.1,2);s('reverse-whoosh-long-strong',a+1.7*sl,.3);s('cinematic-drum-massive',a+1.7*sl,.5);s('shimmer-medium-bright',a+2.3*sl,.26);s('impact-deep-soft',a+3.6*sl,.35)
# silence net juste avant les deux refrains, musique abaissée sous les impacts
g=np.ones(NN);
for z in([st('noir')+.05] if F=='h' else []):i,j=int(z*SR),int(D1*BAR*SR);g[i:j]=np.linspace(1,0,j-i)**2
i,j=int((D2*BAR-.16)*SR),int(D2*BAR*SR);r=int(.03*SR);g[i:i+r]*=np.linspace(1,0,r);g[i+r:j]=0;amb[i:j]*=.1
w=fftconvolve(fx.mean(1),ir[:,0])[:NN]*.16;fx+=np.stack([w,np.roll(w,400)],1)
def rms(x):return np.sqrt((x**2).mean())
print('niveaux mus/fx/amb %.3f %.3f %.3f'%(rms(mus[:N]),rms(fx[:N]),rms(amb[:N])))
env=np.sqrt(np.maximum(sosfilt(butter(1,6,'lp',fs=SR,output='sos'),(fx**2).sum(1)),0));mus*=(1/(1+env*1.6))[:,None]
m=mus*g[:,None]*1.15+fx*.62+amb*.62
# matriçage : fréquences graves au centre, compression douce, limiteur
lo=lp(m,120);m=m-lo+lo.mean(1,keepdims=True)
pk=np.sqrt(np.maximum(sosfilt(butter(1,9,'lp',fs=SR,output='sos'),(m**2).mean(1)),1e-9));m*=(np.minimum(1,(.17/pk)**.4))[:,None];m=np.tanh(m*.85)/.85
m=m[:N];r=int(1.1*SR);m[-r:]*=np.linspace(1,0,r)[:,None]**1.5
wavfile.write('mix.wav' if F=='h' else 'mixv.wav',SR,(np.clip(m,-1,1)*32767).astype('<i2'))
src='mix.wav' if F=='h' else 'mixv.wav'
def lufs(f):
    r=subprocess.run(['ffmpeg','-nostats','-i',f,'-af','ebur128=peak=true','-f','null','-'],capture_output=True,text=True).stderr.split('Summary')[-1].split();return float(r[r.index('I:')+1]),float(r[r.index('Peak:')+1]),float(r[r.index('LRA:')+1])
G=-13.5-lufs(src)[0]
subprocess.run(['ffmpeg','-y','-v','error','-i',src,'-af',f'volume={G}dB,alimiter=limit=0.84:attack=3:release=60:level=0','-ar','48000',f'son_{F}.wav'],check=True)
print(F,DUR,'LUFS/crête/LRA',lufs(f'son_{F}.wav'),'mesures',D1,S1,BR,D2,EN)
print(' '.join('%.2f'%rms(m[int(x*SR):int((x+1.6)*SR)]) for x in np.arange(0,DUR-.1,1.6)))
for p in P:print(p,'%.3f'%rms(st0[p][:N]),end=' ')
