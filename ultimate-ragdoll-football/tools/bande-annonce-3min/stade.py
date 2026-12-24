"""« Le Kop » (stade électro) : morceau original, joué par de vrais instruments échantillonnés (MuseScore General, licence MIT)
et des effets CC0 (SFX Kit). Usage : python3 chanson.py h|v"""
import sys,json,subprocess,os,numpy as np,mido
from scipy.signal import butter,sosfilt,fftconvolve
from scipy.io import wavfile
F=sys.argv[1];SR=48000;BPM=128;B=60/128;BAR=1.875
SF='/usr/share/sounds/sf3/MuseScore_General_Full.sf3';SFX='../snd/sfx/package/'
TL=json.loads(subprocess.check_output(['node','-e',"console.log(JSON.stringify(require('./timeline.js')))"]))[F]
C=[];t=0
for c in TL:C.append((c['n'],t,c['d'],c.get('o',0),c));t+=c['d']
DUR=t;st=lambda n:next(a for m,a,*_ in C if m==n)
bar=lambda s:int(round(s/BAR*1e6))/1e6


LIM=[1e9];P={};S_={'lead':[],'sync':[],'chant':[],'pluck':[]};KICK=[];CLAP=[]
def n(p,at,d,m,v=90):
    if at<LIM[0]-.01:P.setdefault(p,[]).append((at,min(d,LIM[0]-at),m,v))
def syn(p,at,d,m,v=1.):
    if at<LIM[0]-.01:S_[p].append((at,min(d,LIM[0]-at),m,v))
D1=st('sortie')/BAR;D2=st('affiche')/BAR;EN=D2;TOT=DUR/BAR
b_=lambda q:round(st(q)/BAR*4)/4
# mi mineur : la suite d'accords des grands refrains de tribune
CHD=[(28,[59,64,67]),(24,[60,64,67]),(31,[59,62,67]),(26,[57,62,66])]
HOOK=[[(0,.7,71),(.75,.7,71),(1.5,.45,74),(2,.95,76),(3,.45,74),(3.5,.45,71)],[(0,.7,72),(.75,.7,72),(1.5,.45,71),(2,1.4,67),(3.5,.45,69)],[(0,.7,71),(.75,.7,71),(1.5,.45,74),(2,.95,79),(3,.45,78),(3.5,.45,74)],[(0,1.4,76),(1.5,.45,74),(2,1.4,69),(3.5,.45,71)]]
KOP=[[(0,.9,64),(1,.9,67),(2,1.9,71)],[(0,.9,67),(1,.9,64),(2,1.9,64)],[(0,.9,67),(1,.9,71),(2,1.9,74)],[(0,.9,74),(1,.9,71),(2,1.9,69)]]
K,SN,CR=36,38,49
def kick(at,v=1.):
    if at<LIM[0]-.01:KICK.append((at,v))
def clap(at,v=1.):
    if at<LIM[0]-.01:CLAP.append((at,v))
def rythme(a,niv,fill=False,crash=False):
    for q in range(4):kick(a+q/4)
    for q in(1,3):clap(a+q/4,1 if niv>1 else .8)
    if niv>1:
        for i in range(8):n('batterie',a+i/8+.0,.03,42 if i%2==0 else 46,[62,100][i%2])
        for i in range(16):n('batterie',a+i/16,.02,70,[60,34,48,40][i%4])
    else:
        for i in range(4):n('batterie',a+i/4+.125,.05,46,92)
    if niv>2:
        for q in(.1875,.6875,.9375):clap(a+q,.5);n('batterie',a+q,.03,39,70)
    if crash:n('batterie',a,.8,49,124);n('batterie',a,.8,57,110)
    if fill:
        for i in range(8):n('batterie',a+.75+i/32,.03,SN,64+i*8)
        for i in range(4):n('batterie',a+.75+i/16,.05,[50,48,45,41][i],112)
def basse(a,k,niv):
    r=CHD[k%4][0]
    for i in range(4):
        n('basse',a+i/4+.125,.1,r+12 if r<28 else r,112)
        if niv>1:n('basse',a+i/4+.1875,.05,r+12,96)
    if niv>1:n('basse',a+.0,.05,r+12 if r<28 else r,90)
def accords(a,k,niv,gate=True):
    ch=CHD[k%4][1]
    if gate:
        for x in(0,.1875,.375,.5625,.75,.875) if niv>1 else (0,.375,.75):
            for m in ch:syn('pluck' if niv<2 else 'lead',a+x,.09 if niv>1 else .12,m+12,.5)
    else:
        for m in ch:syn('lead',a,1,m,.5);n('nappe',a,1,m,70)
def hook(a,k,kind='sync',tr=0,v=1.):
    for b,d,m in HOOK[k%4]:
        if kind=='sync':syn('sync',a+b/4,d/4,m+tr,v)
        elif kind=='cuivres':n('cuivres',a+b/4,d/4,m-12+tr,112);n('trombones',a+b/4,d/4,m-24+tr,104);n('trompette',a+b/4,d/4,m+tr,100)
        elif kind=='pluck':syn('pluck',a+b/4,d/4,m+tr,v)
        else:n('piano',a+b/4,d/4*1.6,m+tr,70)
def kop(a,k,v=1.,tr=0):
    for b,d,m in KOP[k%4]:
        for o in(-12,0):syn('chant',a+b/4,d/4*.96,m+o+tr,v)
def refrain(s,e,niv=3,lead='sync',chant=True,k0=0):
    a=s;k=k0
    while a<e-.01:
        LIM[0]=e;la=a+1>=e-.01;rythme(a,niv,la,(k-k0)%4==0);basse(a,k,niv);accords(a,k,niv);hook(a,k,lead)
        if niv>2:hook(a,k,'cuivres')
        if chant:kop(a,k,1.)
        a+=1;k+=1
    LIM[0]=1e9
def couplet(s,e,niv=2,lead='pluck',k0=0,chant=False):
    a=s;k=k0
    while a<e-.01:
        LIM[0]=e;rythme(a,niv,a+1>=e-.01,(k-k0)%4==0);basse(a,k,niv);accords(a,k,niv);hook(a,k,lead,0,.8)
        if chant:kop(a,k,.8)
        a+=1;k+=1
    LIM[0]=1e9
def titre(a,d,chant=True):
    """titre de mode : tout s'arrête, le Kop chante et tape dans ses mains, puis la montée"""
    LIM[0]=a+d-.0;n('batterie',a,1,49,126);n('batterie',a,1,57,120);n('timbales',a,.5,40,122);kick(a,1.2)
    for m in(28,40,47,52):n('cuivres' if m>45 else 'trombones',a,.45,m,122)
    x=a;k=0
    while x<a+d-.01:
        chant and kop(x,k,1.25);accords(x,k,1,False)
        for q in range(4):clap(x+q/4,1.1)
        x+=1;k+=1
    for i in range(16):n('batterie',a+d-1+i/16,.03,SN,int(40+i*5))
    for i in range(8):n('batterie',a+d-.25+i/32,.03,SN,96+i*3)
    LIM[0]=1e9
# ---- tunnel : cœur, pas, une nappe qui s'ouvre
LIM[0]=D1-.12
for a in range(8):
    k=a//2;n('contrebasses',a,1,[28,28,24,26][k%4]+(12 if k==2 else 0),70+a*4)
    for m in CHD[[0,0,1,3][k%4]][1]:n('nappe',a,1.02,m,44+a*5);a>3 and n('choeur',a,1,m,40+a*7)
    if a<6:
        for b,d,m in HOOK[a%4]:
            if b in(0,1.5,2):n('piano',a+b/4,d/4*2,m,48+a*4)
    for q in range(2 if a<4 else 4):
        x=a+q/(2 if a<4 else 4);n('taiko',x,.1,41,70+a*6)
    if a>=2:
        for q in range(4):clap(a+q/4,.12+.12*(a-2))
    if a>=4:kop(a,a,.35+.2*(a-4))
    if a>=5:
        for i in range(16):syn('pluck',a+i/16,.05,CHD[[0,0,1,3][k%4]][1][i%3]+12,.25+.15*(a-5))
for i in range(16):n('batterie',7+i/16*.88,.03,SN,int(44+i*5))
LIM[0]=1e9
NV,DX,CC_,CL,CT,LO,PN=[b_(q) for q in('cNova','dix7','cCareer','cClub','cTrain','looks','pen1')];DU=b_('duelA');DC=b_('duelC');NO=b_('noir');TB=b_('filetC')
refrain(D1,D1+4,3);couplet(D1+4,D1+8,2,'sync');refrain(D1+8,NV,3)
titre(NV,2);refrain(NV+2,NV+6.5,3);couplet(NV+6.5,DX-3,2,'sync',2,True);refrain(DX-3,DX,3,k0=1)
# vestiaire : piano seul
LIM[0]=DX+2
for a in(0,1):
    for m in CHD[a][1]:n('nappe',DX+a,1,m,54)
    n('contrebasses',DX+a,1,CHD[a][0]+12,64);hook(DX+a,a,'piano')
LIM[0]=1e9
titre(CC_,2);couplet(CC_+2,CC_+5,1,'pluck');couplet(CC_+5,CC_+7.25,2,'pluck',3);refrain(CC_+7.25,DU,3)
# duel : la basse prend toute la place, tempo coupé en deux
LIM[0]=DC+.225
for q in range(5):
    x=DU+q*.5;kick(x,1.25);n('batterie',x,.4,41,120)
    if q%2:clap(x,1.3);n('batterie',x,.1,SN,124)
for q in range(20):
    x=DU+q/8
    if q%8 not in(3,7):n('basse',x,.11,28 if q%8<6 else 31,124);n('guitareG',x,.1,40 if q%8<6 else 43,116);n('guitareD',x,.1,47 if q%8<6 else 50,116)
for a in range(3):
    for m in(40,47,52,55):n('choeur',DU+a,.98,m+12,112)
    n('trombones',DU+a,.9,40+a,118);n('cuivres',DU+a,.9,52+a,118)
for i in range(16):n('batterie',DU+1.5+i/16,.03,SN,50+i*4)
LIM[0]=1e9
for m in(64,71,76,79):n('tremolo',DC+.25,.62,m,96)
titre(CL,2);refrain(CL+2,CL+7.25,3);couplet(CL+7.25,CL+9.5,2,'sync',1);refrain(CL+9.5,CT,3)
titre(CT,2,False);couplet(CT+2,CT+6,1,'pluck');couplet(CT+6,CT+9,2,'pluck');refrain(CT+9,LO,3,chant=False)
refrain(LO,TB,3);couplet(TB,PN,2,'sync',0,True)
# tirs au but : presque rien, le cœur, une note tenue qui monte
LIM[0]=NO
a=PN;k=0
while a<NO-.01:
    u=(a-PN)/(NO-PN);n('contrebasses',a,1,28 if k<4 else 29,56+int(40*u));
    for i in range(16):n('tremolo',a+i/16,.065,[64,65,67,68,70,71,72][min(6,k)]+(12 if u>.55 else 0),int(26+62*u))
    if k<4:
        for b,d,m in HOOK[k][:3]:n('piano',a+b/4,d/4*2.2,m,46)
    a+=1;k+=1
LIM[0]=1e9
# final : tout le stade, un ton plus haut
a=EN;f0=len(P['batterie'])
SV={q:{**{}} for q in()}
def monte(f,tr):
    p0={q:len(v) for q,v in P.items()};s0={q:len(v) for q,v in S_.items()};f()
    for q,v in P.items():
        if q not in('batterie','taiko'):P[q]=v[:p0.get(q,0)]+[(x,d,m+tr,w) for x,d,m,w in v[p0.get(q,0):]]
    for q,v in S_.items():S_[q]=v[:s0[q]]+[(x,d,m+tr,w) for x,d,m,w in v[s0[q]:]]
def final():
    refrain(EN,EN+3.5,3);n('timbales',EN,.6,40,124)
    n('batterie',EN+3.5,1,49,120);n('timbales',EN+3.5,.6,40,116)
    for m in CHD[0][1]:n('nappe',EN+3.5,2.2,m,84);n('choeur',EN+3.5,1.6,m,84);syn('lead',EN+3.5,1.2,m,.5)
    n('contrebasses',EN+3.5,2.2,40,90)
    for b,d,m in HOOK[0]:n('piano',EN+4+b/4,d/4*2.2,m,76)
    for b,d,m in KOP[0]:n('piano',EN+5+b/4,d/4*2.4,m,60)
monte(final,2)
# ---------- instruments : (banque, programme, volume, panoramique, réverbération, coupe-bas)
I=dict(piano=(0,0,.8,0,.35,60),nappe=(0,48,.4,.1,.45,160),tremolo=(0,44,.5,-.2,.4,150),contrebasses=(0,43,.55,0,.25,35),cuivres=(0,61,.56,.2,.3,110),trompette=(0,56,.3,.3,.35,250),trombones=(0,57,.42,-.1,.28,70),choeur=(0,52,.6,0,.5,160),guitareG=(0,30,.4,-.85,.1,80),guitareD=(0,29,.42,.85,.1,80),basse=(0,38,.62,0,.02,35),batterie=(128,25,.62,0,.1,120),taiko=(0,116,.6,0,.35,35),timbales=(0,47,.7,0,.35,35))
CATD={x['id']:x['file'].split('/')[1] for x in json.load(open(SFX+'sounds.json'))['sounds']}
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

# ---------- synthétiseurs et tribune
ETA=lambda m:440*2**((m-69)/12)
def joue(L,voix,det,coupe,at_,re_,seed,sin=False):
    """voix = dents de scie désaccordées, à gauche et à droite"""
    o=np.zeros((NN,2),np.float32);rg=np.random.default_rng(seed);memo={}
    for at,d,m,v in L:
        key=(m,round(d,3))
        if key not in memo:
            N_=int((d*BAR+re_)*SR);q=np.arange(N_)/SR;y=np.zeros((N_,2),np.float32)
            for z in range(voix):
                f=ETA(m)*2**(rg.uniform(-det,det)/1200);ph=(f*q+rg.random())%1;w=(2*ph-1).astype(np.float32);pa=z/(max(1,voix-1));y[:,0]+=w*np.sqrt(1-pa*.85);y[:,1]+=w*np.sqrt(.15+pa*.85)
            e=np.minimum(q/at_,1)*np.clip((N_/SR-q)/re_,0,1);y*=e[:,None]/np.sqrt(voix)
            if coupe:y=(lp(y,min(coupe,18000))*.35+lp(y,min(coupe*3,18000))*np.exp(-q/.09)[:,None]*.65)
            memo[key]=y.astype(np.float32)
        y=memo[key];i=int(at*BAR*SR);j=min(NN,i+len(y));o[i:j]+=y[:j-i]*v
    return o
def nor(x,g):return x/(np.sqrt((x[np.abs(x).max(1)>.01]**2).mean())+1e-9)*.11*g
le=nor(hp(joue(S_['lead'],7,16,3800,.004,.09,1),220),.5);sy=nor(hp(joue(S_['sync'],7,13,5200,.004,.07,2)+.5*joue([(a,d,m+12,v) for a,d,m,v in S_['sync']],5,13,6500,.004,.07,3),260),.62);pl=nor(hp(joue(S_['pluck'],3,8,1500,.002,.16,4),250),.5)
# Kop : 26 voix d'hommes qui montent vers la note, filtrées par la bouche « oh », mêlées à la vraie foule
def kopv(L,seed):
    o=np.zeros((NN,2));rg=np.random.default_rng(seed);memo={}
    for at,d,m,v in L:
        key=(m,round(d,3))
        if key not in memo:
            N_=int((d*BAR+.16)*SR);q=np.arange(N_)/SR;y=np.zeros((N_,2))
            for z in range(26):
                de=rg.uniform(0,.05);c=rg.normal(0,22);sc=1-.09*np.exp(-np.maximum(q-de,0)/.05);vib=1+.006*np.sin(2*np.pi*rg.uniform(4.5,6.2)*q+rg.random()*6);f=ETA(m)*2**(c/1200)*sc*vib;ph=(np.cumsum(f)/SR+rg.random())%1;w=(2*ph-1)*np.clip((q-de)/.05,0,1);pa=rg.random();y[:,0]+=w*np.sqrt(1-pa);y[:,1]+=w*np.sqrt(pa)
            y*=np.clip((N_/SR-q)/.16,0,1)[:,None]/5.;memo[key]=y
        y=memo[key];i=int(at*BAR*SR);j=min(NN,i+len(y));o[i:j]+=y[:j-i]*v
    bp=lambda x,a,b:sosfilt(butter(2,[a,b],'bp',fs=SR,output='sos'),x,axis=0)
    return bp(o,300,620)*1.0+bp(o,680,1050)*.8+bp(o,2200,3000)*.22+bp(o,120,300)*.35
ko=nor(kopv(S_['chant'],5),.95)
from scipy.ndimage import uniform_filter1d
sr_,fo_=wavfile.read('../snd/foule/130568.wav');fo_=fo_.astype(float)/32768;fo_=fo_.mean(1) if fo_.ndim>1 else fo_;fo_=np.interp(np.arange(int(len(fo_)*SR/sr_))*sr_/SR,np.arange(len(fo_)),fo_);fo_=np.resize(hp(fo_[int(.5*SR):int(13*SR)],250),NN)
ek=np.sqrt(uniform_filter1d((ko**2).mean(1),int(.03*SR))+1e-12);ko+=np.stack([fo_,np.roll(fo_,2300)],1)/np.sqrt((fo_**2).mean())*ek[:,None]*.55
# mains : prises réelles, quarante personnes légèrement décalées
CP=np.zeros((int(.5*SR),2));rg=np.random.default_rng(8);SM=[subprocess.run(['ffmpeg','-v','error','-i',SFX+'sounds/%s/%s.flac'%(CATD[i],i),'-f','f32le','-ac','1','-ar',str(SR),'-'],capture_output=True).stdout for i in('click-clap-firm','click-clap-medium','click-clap-soft')];SM=[np.frombuffer(x,'<f4').astype(float) for x in SM]
for z in range(40):
    x=SM[z%3];x=x/np.abs(x).max();r=rg.uniform(.82,1.2);x=np.interp(np.arange(0,len(x)-1,r),np.arange(len(x)),x);i=int(abs(rg.normal(0,.011))*SR);pa=rg.random();x=x[:len(CP)-i];g_=rg.uniform(.5,1);CP[i:i+len(x),0]+=x*g_*np.sqrt(1-pa);CP[i:i+len(x),1]+=x*g_*np.sqrt(pa)
CP=hp(CP,350);CP/=np.abs(CP).max();cl_=np.zeros((NN,2))
for at,v in CLAP:i=int(at*BAR*SR);j=min(NN,i+len(CP));cl_[i:j]+=CP[:j-i]*v*.5
# grosse caisse
q=np.arange(int(.42*SR))/SR;kk=np.sin(2*np.pi*np.cumsum(47+150*np.exp(-q*42)+55*np.exp(-q*12))/SR)*np.exp(-q*7.5);kk+=hp(np.random.default_rng(1).standard_normal(len(q))[:,None],2500)[:,0]*np.exp(-q*420)*.35;kk=np.tanh(kk*2.0)*.62*np.clip((q[-1]-q)/.05,0,1);ki=np.zeros(NN);duck=np.ones(NN);e=1-.78*np.exp(-np.arange(int(.42*SR))/SR/.085)
for at,v in KICK:i=int(at*BAR*SR);j=min(NN,i+len(kk));ki[i:j]+=kk[:j-i]*v;duck[i:j]=np.minimum(duck[i:j],e[:j-i])
# basse grave
sub=np.zeros(NN)
for at,d,m,v in P.get('basse',[]):
    i=int(at*BAR*SR);q=np.arange(int(min(d*BAR+.04,.7)*SR))/SR;f=ETA(m);f=f if f>38 else f*2;y=(np.sin(2*np.pi*f*q)+.35*np.tanh(3*np.sin(2*np.pi*f*q+.4)))*np.minimum(q/.004,1)*np.minimum((q[-1]-q)/.03,1);j=min(NN,i+len(y));sub[i:j]+=y[:j-i]*v/127
ro=st0['basse'];ro=lp(np.tanh(ro*9)*.16,2600)
tons=mus-st0['batterie']-st0['taiko']-st0['basse']+le+sy+pl+ro*1.1+np.tanh(sub*1.3)[:,None]*.17
wet+=sy*.28+le*.2+pl*.3+ko*.45+cl_*.3
# écho croche pointée sur le thème
ec=np.zeros((NN,2));dl=int(.75*B*SR)
for z in range(1,4):ec[dl*z:]+=(sy+pl)[:-dl*z][:,::(-1 if z%2 else 1)]*.3**z*1.4
tons+=ec
for k in range(2):wet[:,k]=fftconvolve(wet[:,k],ir[:,k])[:NN]
mus=tons*duck[:,None]+wet*.75*(.35+.65*duck)[:,None]+st0['batterie']*1.0+st0['taiko']+ko*(.5+.5*duck)[:,None]*1.1+cl_*.62+ki[:,None]*.42
for p,x in(('lead',le),('hook',sy),('kop',ko),('mains',cl_)):st0[p]=x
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
SIF=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i','/home/user/artur/ultimate-ragdoll-football/audio/WhistleShort.ogg','-f','f32le','-ac','1','-ar',str(SR),'-'],capture_output=True).stdout,'<f4').astype(float);SIF=st2(SIF/np.abs(SIF).max(),300)
def pluie(at,d,g):x=boucle(PLUIE,int(d*SR),0);y=boucle(PLUIE,int(d*SR),5*SR);put(amb,fo(np.stack([x,y],1)/max(1e-6,np.sqrt((x**2).mean()))*.1,.3,.4),at,g)
def tonnerre(at,k,g,L=4):x=TONN[k][:int(L*SR)];put(amb,fo(st2(x,900),.002,1.5),at,g)
def coeurfx(at,g=.42):
    q=np.arange(int(.4*SR))/SR;h=np.sin(2*np.pi*np.cumsum(46+36*np.exp(-q*30))/SR)*np.exp(-q*13);h=np.stack([h,h],1);put(fx,h,at,g);put(fx,h,at+.22,g*.7)
def fin(i,at,g):x=snd(i);put(fx,x,at-len(x)/SR,g)

def bris(a):
    """verre brisé : vrais tintements, joués de plus en plus aigus et dispersés"""
    s('impact-heavy-hard',a,.55);s('cinematic-metal-big',a,.16);r=np.random.default_rng(int(a*100));x=snd('foley-glass-touch')
    for z in range(26):
        f=r.uniform(.9,3.2);y=np.stack([np.interp(np.arange(0,len(x)-1,f),np.arange(len(x)),x[:,k]) for k in(0,1)],1);p=r.random();put(fx,y*np.array([1-p*.8,.2+p*.8]),a+(0 if z<6 else .1+r.exponential(.16)),r.uniform(.1,.3)*(1.3 if z<6 else 1))
for n_,a,d,o,c in C:
    T=lambda x:a+x-o;e=a+d;x=c.get('tr');k=c.get('k')
    if x=='zoom':s('whoosh-fast-hard',a,.34)
    if x=='spin':s('whoosh-medium-hard',a,.45);s('swipe-medium-firm',a-.12,.3)
    if x=='ballon':s('whoosh-slow-hard',a,.5);s('impact-deep-firm',a,.4);s('bass-sub-drop-short',a,.3)
    if x=='verre':bris(a)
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
    if n_ in('club','vingt'):crowd(a,d+.1,.7);[s('impact-deep-soft',a+z*B,.2) for z in range(int(d*2))]
    if n_=='vingt':s('mechanical-shutter-heavy',a+.9,.4)
    if n_ in('coupe','groupe','joie'):crowd(a,d+.3,1.15,.15,.5);s('celebration-confetti',a+.3,.3)
    if n_=='coupe':coup(T(.72),.8);s('shimmer-long-bright',T(.75),.28)
    if n_=='faceaubut':[s('impact-heavy-soft',T(.35+z*.42+.18),.42) for z in range(4)];coup(T(2.35),.8);s('impact-medium-hard',T(2.87),.4);crowd(T(2.4),.8,.6)
    if n_=='construit':[s('impact-medium-firm' if z%2 else 'foley-wood-touch',T(.1+z*.16+.2),.36) for z in range(15) if T(.3+z*.16)>a]
    if n_=='anneau':coup(T(.32),.6);s('whoosh-medium-hard',T(.6),.4);s('tone-ding-high',T(.85),.4);s('notification-success-sparkle',T(.86),.25);s('impact-heavy-hard',T(1.32),.5)
    if n_=='looks':[(s('swipe-fast-firm',a+z*B,.35),s('impact-heavy-firm',a+z*B,.34),s('mechanical-shutter-light',a+z*B,.3)) for z in range(8)];crowd(a,d,.8)
    if n_=='carton':q=T(.5);put(fx,SIF,a+.05,.42);s('foley-card-slide',q-.1,.4);coup(q,.75);faute(a+.5,1.5);crowd(a,d,.5)
    if n_=='rang':[(s('tone-step-%d'%(z+1),a+z*B,.3),s('impact-deep-firm',a+z*B,.35)) for z in range(4)];s('riser-2s-soft',a+2,.3);crowd(a,d,.8)
    if n_=='minute':s('bass-sub-drop-long',a,.5);crowd(a,d,.16,.6)
    if n_ in('minute','souffle','pen1','penGk','penPied','penCourse'):
        for z in np.arange(a+.0,e-.05,1.0):coeurfx(z)
        if n_=='souffle':crowd(a,d,.1,.3,.3)
    if n_=='derniere':coeurfx(a);coup(T(1.55),1);s('reverse-whoosh-medium-strong',T(1.55),.35);crowd(a,d,.15)
    if n_=='suivi':fin('riser-2s-strong',D2*BAR,.55);crowd(a,d-.15,.7,1.2,.06)
    if n_=='filetD':but(a+.3,1.2);s('cinematic-thunder-massive',a+.3,.35);crowd(a+.05,d+1.0,1.5,.05,.8)
    if n_=='tun1':s('bass-rumble-long',a+.1,.35);[s('mechanical-switch-heavy',a+z,.35) for z in(.15,.6,1.0,1.45)];crowd(a,3*BAR+d,.1,2,.3)
    if n_[:3]=='tun':
        for z in np.arange(a,e-.05,B*(1 if n_!='tun4' else .5)):s('impact-heavy-soft',z,.32);s('foley-wood-touch',z+.02,.12)
    if n_=='tun3':crowd(a,d+.2,.3,1.5,.2);coeurfx(a+1.9)
    if n_=='tun4':crowd(a,d,.75,2.2,.05);fin('riser-3s-strong' if 'riser-3s-strong' in cat else 'riser-2s-strong',e-.03,.75)
    if n_=='sortie':s('cinematic-slam-massive',a,.7);s('cinematic-drum-massive',a,.7);s('boom-drop-strong',a,.6);s('bass-sub-drop-long',a,.5);crowd(a,d+3.9,1.6,.03,.8);s('celebration-fireworks',a+.3,.5);s('celebration-fireworks',a+2.6,.5)
    if n_=='engage':s('faller-2s-strong',a,.25);put(fx,SIF,a+1.45,.45);coup(a+1.7,.6);crowd(a,d,.9)
    if n_=='course':crowd(a,d,.6);[s('impact-light-soft',a+z*.19,.22) for z in range(7)]
    if n_=='controle':s('impact-light-hard',a+.3,.4);s('impact-light-soft',a+.6,.3)
    if n_=='choix':s('foley-card-slide',a+.15,.4);s('foley-card-slide',a+.35,.4);s('impact-medium-firm',a+1.9,.5);s('notification-success-sparkle',a+1.92,.25)
    if n_=='coupeC':coup(T(.72),.8);crowd(a,d+.2,1.3,.1,.4);s('celebration-fireworks',a+.4,.4)
    if n_=='duelA':
        for z in(0,2*B):coup(a+z,1.);s('cinematic-metal-massive',a+z,.35)
        tonnerre(a,0,.9,2.4);s('digital-power-up',a+.05,.35);s('whoosh-slow-hard',a+2*B+.1,.6);s('bass-rumble-long',a,.4);crowd(a,d+2,.6,.1,.4)
    if n_=='duelB':[s('impact-heavy-soft',a+z*.17,.3+.03*z) for z in range(10)];fin('riser-2s-strong',e+.42,.6)
    if n_=='duelC':
        coup(a+.42,1.4);s('cinematic-metal-massive',a+.42,.5);tonnerre(a+.42,1,.6,3);fin('riser-1s-strong',a+1.75,.6)
        s('cinematic-thunder-massive',a+1.75,.7);s('cinematic-slam-massive',a+1.75,.8);s('boom-drop-strong',a+1.75,.7);crowd(a+1.7,1.6,1.4,.03,.4)
    if n_=='couleurs':[(s('swipe-fast-firm',a+z*B,.32),s('impact-heavy-firm',a+z*B,.3),s('mechanical-shutter-light',a+z*B,.28)) for z in range(8)];crowd(a,d,.7)
    if n_=='clPasse':s('impact-medium-hard',T(.42),.5);s('whoosh-medium-medium',T(.7),.35);crowd(a,d,.7)
    if n_=='clCroch':s('swish-hard',T(.85),.4);crowd(a,d,.7)
    if n_ in('filetA','filetC'):but(a+.22,.9);crowd(a+.15,d+.5,1.2,.08,.6)
    if n_=='clGroupe':crowd(a,d+.2,1.3,.1,.5);s('celebration-fireworks',a+.1,.4)
    if n_=='slalom':[s('whoosh-fast-medium' if 'whoosh-fast-medium' in cat else 'whoosh-fast-hard',a+.2+z*.43,.25) for z in range(4)]
    if n_=='saut':[(s('whoosh-medium-medium',a+z,.35),s('impact-medium-firm',a+z+.36,.4)) for z in(.42,1.28)]
    if n_ in('volcan','colisee','palais','toit'):s('cinematic-drum-big',a,.5);crowd(a,d,.8,.05,.1)
    if n_=='penGk':[s('impact-light-firm' if 'impact-light-firm' in cat else 'impact-light-hard',a+.37+z*.748,.35) for z in range(2)]
    if n_=='penPied':s('foley-fabric-slide',a+.3,.3)
    if n_=='pen1':s('cinematic-drum-massive',a,.6);put(fx,SIF,a+1.7,.4)
    if n_=='penCourse':[s('impact-medium-soft' if 'impact-medium-soft' in cat else 'impact-heavy-soft',a+z,.4) for z in(.35,.8,1.2)];coup(a+1.87,1.2);s('whoosh-slow-hard',a+2.0,.4)
    if n_=='penVol':s('reverse-whoosh-long-strong',e,.6);fin('riser-2s-strong',e,.6);crowd(a,d,.45,1.6,.02)
    if n_=='noir':s('bass-sub-drop-long',a,.55);coeurfx(a+.45,.6);coeurfx(a+1.15,.6)
    if n_=='affiche':
        s('cinematic-slam-massive',a,.9);s('cinematic-drum-massive',a,.8);s('cinematic-metal-massive',a,.4);s('boom-drop-strong',a,.7);tonnerre(a,1,.4,3.5);crowd(a,6.9,1.6,.02,1.4);[s('celebration-fireworks',a+z,.45) for z in(.5,2.9,4.9)]
        s('cinematic-drum-massive',a+1.95,.5);s('shimmer-medium-bright',a+2.0,.25);s('reverse-whoosh-long-strong',a+7.6,.35);s('cinematic-drum-massive',a+7.7,.55);s('cinematic-metal-massive',a+7.7,.25);s('shimmer-long-bright',a+7.8,.25);crowd(a+6,5,.18,1,2)
# silences nets avant les gros départs
g=np.ones(NN)
for z,l_ in[(a_,.11) for n_,a_,d_,o_,c_ in C if c_.get('k')=='t']+[(D1*BAR,.2),(DU*BAR,.12)]:
    j=int(z*SR);i=j-int(l_*SR);r=int(.02*SR);g[i:i+r]*=np.linspace(1,0,r);g[i+r:j]=0
i,j=int(NO*BAR*SR),int(D2*BAR*SR);g[i:j]=0;amb[i:j]*=.02
w=fftconvolve(fx.mean(1),ir[:,0])[:NN]*.16;fx+=np.stack([w,np.roll(w,400)],1)
def rms(x):return np.sqrt((x**2).mean())
print('niveaux mus/fx/amb %.3f %.3f %.3f'%(rms(mus[:N]),rms(fx[:N]),rms(amb[:N])))
env=np.sqrt(np.maximum(sosfilt(butter(1,6,'lp',fs=SR,output='sos'),(fx**2).sum(1)),0));mus*=(1/(1+env*.9))[:,None]
m=mus*g[:,None]*1.15+fx*.5+amb*.5
# matriçage : fréquences graves au centre, compression douce, limiteur
lo=lp(m,120);m=m-lo+lo.mean(1,keepdims=True)
pk=np.sqrt(np.maximum(sosfilt(butter(1,9,'lp',fs=SR,output='sos'),(m**2).mean(1)),1e-9));m*=(np.minimum(1,(.17/pk)**.4))[:,None];m=np.tanh(m*.85)/.85
# dynamique de bande-annonce : les passages de tension respirent, les refrains explosent
W_={'tun1':.55,'tun2':.6,'tun3':.7,'tun4':.9,'sortie':1.1,'dix7':.5,'duelC':1.05,'pen1':.42,'penGk':.42,'souffle':.42,'penPied':.45,'penCourse':.62,'penVol':.75,'noir':.8,'affiche':1.12}
au=np.ones(NN)
for n_,a_,d_,o_,c_ in C:au[int(a_*SR):int((a_+d_)*SR)]=.9 if c_.get('k')=='t' else W_.get(n_,1.0)
au[int(DUR*SR):]=1;w_=int(.05*SR);au=np.convolve(np.pad(au,(w_,w_),'edge'),np.ones(w_)/w_,'same')[w_:-w_];m*=au[:,None]
m=m[:N];r=int(1.1*SR);m[-r:]*=np.linspace(1,0,r)[:,None]**1.5
wavfile.write('mix.wav' if F=='h' else 'mixv.wav',SR,(np.clip(m,-1,1)*32767).astype('<i2'))
src='mix.wav' if F=='h' else 'mixv.wav'
def lufs(f):
    r=subprocess.run(['ffmpeg','-nostats','-i',f,'-af','ebur128=peak=true','-f','null','-'],capture_output=True,text=True).stderr.split('Summary')[-1].split();return float(r[r.index('I:')+1]),float(r[r.index('Peak:')+1]),float(r[r.index('LRA:')+1])
G=-13.5-lufs(src)[0]
subprocess.run(['ffmpeg','-y','-v','error','-i',src,'-af',f'bass=g=-1.5:f=80,equalizer=f=3200:t=q:w=.8:g=2,volume={G}dB,alimiter=limit=0.86:attack=3:release=60:level=0','-ar','48000',f'son_{F}.wav'],check=True)
print(F,DUR,'LUFS/crête/LRA',lufs(f'son_{F}.wav'),'mesures',D1,D2)
print(' '.join('%.2f'%rms(m[int(x*SR):int((x+1.6)*SR)]) for x in np.arange(0,DUR-.1,1.6)))
for p in P:print(p,'%.3f'%rms(st0[p][:N]),end=' ')
