# Musique du menu (64 s, en boucle, 120 à la minute, la mineur) et sons d'interface : tout est synthétisé ici, donc libre de droits.
import numpy as np, wave, sys
sr=44100;r=np.random.default_rng(11);B=.5;N=int(64*sr);L=np.zeros((N,2))
def filt(x,f0,f1,p=2):
    X=np.fft.rfft(x);q=np.fft.rfftfreq(len(x),1/sr);return np.fft.irfft(X/(1+(f0/np.maximum(q,1))**(2*p))**.5/(1+(q/f1)**(2*p))**.5,len(x))
def pose(b,t,x,g=1,pan=0):
    i=int(t*sr);x=np.stack([x*(1-max(pan,0)),x*(1+min(pan,0))],1)*g if x.ndim==1 else x*g;k=np.arange(i,i+len(x))%N;np.add.at(b,k,x) # la fin déborde sur le début : boucle parfaite
f=lambda n:440*2**((n-69)/12);T=lambda s:np.arange(int(s*sr))/sr
def scie(n,s,nb=7,des=.11):
    t=T(s);o=np.zeros((len(t),2))
    for k in range(nb):
        d=(k/(nb-1)-.5)*2*des;h=f(n+d);p=(h*t+r.uniform())%1;w=2*p-1;dt=h/sr;w-=np.where(p<dt,(p/dt-1)**2*-1,0)+np.where(p>1-dt,((p-1)/dt+1)**2,0);pn=(k%2*2-1)*.55*(k/(nb-1));o+=np.stack([w*(1-pn),w*(1+pn)],1)
    return o/nb
AC=[(45,[57,60,64,67]),(41,[57,60,65,67]),(48,[55,60,64,67]),(43,[55,59,62,69])]
pad,bas,pluck,lead,bat=(np.zeros((N,2)) for _ in range(5))
for m in range(32):
    ba,no=AC[m%4];t0=m*4*B;sec=m//8
    for n in no:
        x=scie(n,4*B+.25);e=np.minimum(1,np.arange(len(x))/sr/.08)*np.minimum(1,(len(x)-np.arange(len(x)))/sr/.25);pose(pad,t0,x*e[:,None],.5)
    if sec!=0 or m>=4:
        for k in range(8):
            t=T(.23);h=f(ba-12 if ba>42 else ba);x=np.tanh((np.sin(2*np.pi*h*t)+.5*np.sin(4*np.pi*h*t)+.25*np.sin(6*np.pi*h*t))*1.4)*np.exp(-t*4)*np.minimum(1,t/.004)*np.minimum(1,(.23-t)/.02);pose(bas,t0+k*B/1,x,.5 if k%2 else .62) if k<4 else pose(bas,t0+(k-4)*B+B/2,x,.5)
    motif=[0,2,1,3,2,1,3,0,2,3,1,2,0,3,2,1]
    if sec in(0,1,3) or m%8>3:
        for k in range(16):
            n=no[motif[k]]+12;t=T(.5);x=(np.sin(2*np.pi*f(n)*t)+.4*np.sin(4*np.pi*f(n)*t)*np.exp(-t*9)+.2*np.sin(6*np.pi*f(n)*t)*np.exp(-t*16))*np.exp(-t*8)*np.minimum(1,t/.003);pose(pluck,t0+k*B/2,x,.24*(1 if k%4==0 else .7),.5*np.sin(k*1.7))
HOOK=[(0,76,1.5),(1.5,74,.5),(2,72,1),(3,69,1),(4,72,1.5),(5.5,74,.5),(6,72,2),(8,76,1.5),(9.5,79,.5),(10,76,1),(11,72,1),(12,74,2),(14,71,2)]
for rep,oct in((1,0),(2,0),(3,0),(4,0),(6,12),(7,12)):
    if rep in(1,2,3) or rep>=6:
        for t,n,d in HOOK:
            x=scie(n+oct-12*(oct>0)*0,d*B+.12,5,.07);k=np.arange(len(x))/sr;e=np.minimum(1,k/.012)*np.exp(-k*1.1)*np.minimum(1,(k[-1]-k)/.1);pose(lead,rep*8+t*B,x*e[:,None],.34 if oct==0 else .20)
t=T(.42);kick=np.sin(2*np.pi*np.cumsum(47+130*np.exp(-t*34))/sr)*np.exp(-t*8.5)*np.minimum(1,(.42-t)/.03);kick+=.25*filt(r.standard_normal(len(t)),1500,6000)*np.exp(-t*220)
t=T(.3);clap=filt(r.standard_normal(len(t)),900,6500)*(np.exp(-t*20)+.8*(np.exp(-((t-.012)/.004)**2)+np.exp(-((t-.024)/.004)**2)));t=T(.07);hat=filt(r.standard_normal(len(t)),7500,15000)*np.exp(-t*65);t=T(.25);ouv=filt(r.standard_normal(len(t)),6500,14000)*np.exp(-t*14)
gain=np.ones(N)
for b in range(128):
    m=b//4;plein=m>=4 and not(16<=m<20)
    if plein:
        pose(bat,b*B,kick,.95);i=int(b*B*sr);k=np.arange(int(.32*sr));gain[(i+k)%N]=np.minimum(gain[(i+k)%N],.32+.68*(k/len(k))**1.2)
        if b%2:pose(bat,b*B,clap,.32)
        pose(bat,b*B+B/2,ouv,.13,.2)
    if m>=2:
        for k in range(4):pose(bat,b*B+k*B/4,hat,.10 if k%2==0 else .06,-.25)
for m in(3,19):   # montée avant le refrain
    t=T(2);pose(bat,m*2,filt(r.standard_normal(len(t)),1500,9000)*(t/2)**2.2,.22)
    for k in range(8):pose(bat,m*2+1+k*.125,clap,.08+.025*k)
def boucle_filt(x,a,b):return np.stack([filt(x[:,c],a,b) for c in(0,1)],1)
def echo(x,d,g,n=4):
    o=x.copy()
    for k in range(1,n+1):o+=np.roll(x,int(d*k*sr),0)[:,::-1 if k%2 else 1]*g**k
    return o
ri=np.stack([r.standard_normal(int(2.2*sr))*np.exp(-T(2.2)*2.6) for _ in(0,1)],1);ri/=np.sqrt((ri**2).sum(0))
def salle(x,g):return np.stack([np.fft.irfft(np.fft.rfft(x[:,c])*np.fft.rfft(ri[:,c],N),N) for c in(0,1)],1)*g
env=np.interp(np.arange(N)/sr,[0,8,8.01,32,32.01,40,40.01,64],[.45,1,1,1,.5,1,1,1])
pb=boucle_filt(pad,180,1500);ph=boucle_filt(pad,180,5200);P=pb*(1-env[:,None])+ph*env[:,None]
A=boucle_filt(lead,350,6500);A=echo(A,.375,.35);K=echo(boucle_filt(pluck,300,7500),.375,.42)
mix=(P*.62+salle(P*.3+A*.35+K*.5,.55)+A*.85+K*.95+boucle_filt(bas,32,900)*.85)*gain[:,None]+bat
mix=boucle_filt(mix,30,16500);mix=np.tanh(mix/np.percentile(np.abs(mix),99.7)*.95);mix*=.86/np.abs(mix).max()
def ecrire(n,x):
    x=np.atleast_2d(x.T).T;w=wave.open(sys.argv[1]+'/'+n+'.wav','wb');w.setnchannels(x.shape[1]);w.setsampwidth(2);w.setframerate(sr);w.writeframes((np.clip(x,-1,1)*32767).astype('<i2').tobytes());w.close()
ecrire('Lobby',mix)
def ton(l,s,dec,g=.6):
    t=T(s);o=np.zeros(len(t))
    for d,n,a in l:
        k=t>=d;u=t[k]-d;o[k]+=a*(np.sin(2*np.pi*f(n)*u)+.3*np.sin(4*np.pi*f(n)*u)*np.exp(-u*20))*np.exp(-u*dec)*np.minimum(1,u/.003)
    return o/np.abs(o).max()*g*np.minimum(1,(s-t)/.02)
t=T(.12);ecrire('Onglet',(filt(r.standard_normal(len(t)),1800,7000)*np.exp(-t*70)*.5/2+np.sin(2*np.pi*880*t)*np.exp(-t*60))*.5)
ecrire('Valider',ton([(0,69,1),(.07,76,1),(.07,81,.6)],.5,9));ecrire('Achat',ton([(0,76,.8),(.08,81,.8),(.16,85,.9),(.24,88,1)],.9,6));ecrire('Refus',ton([(0,52,1),(.11,49,1)],.35,14))
m=mix.mean(1);X=np.abs(np.fft.rfft(m))**2;q=np.fft.rfftfreq(N,1/sr);print('graves/médiums/aigus %',[round(100*X[(q>=a)&(q<b)].sum()/X.sum(),1) for a,b in((20,150),(150,2000),(2000,16000))],'raccord',float(np.abs(mix[0]-mix[-1]).max()),'efficace par section',[round(float(np.sqrt((mix[i*8*sr:(i+1)*8*sr]**2).mean())),3) for i in range(8)])
