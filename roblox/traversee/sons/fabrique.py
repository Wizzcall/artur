import numpy as np, os
from scipy.signal import butter,sosfilt,fftconvolve
from scipy.io import wavfile
SR=44100;D=os.path.dirname(os.path.abspath(__file__));R=np.random.default_rng(5);N=int(1.9*SR);t=np.arange(N)/SR
bruit=lambda:R.standard_normal(N)
def bp(x,a,b,o=2):return sosfilt(butter(o,[a,b],'band',fs=SR,output='sos'),x)
def lp(x,f,o=2):return sosfilt(butter(o,f,'low',fs=SR,output='sos'),x)
def hp(x,f,o=2):return sosfilt(butter(o,f,'high',fs=SR,output='sos'),x)
def env(d,a,r,k=1):# attaque puis chute exponentielle
    u=np.clip(t-d,0,None);return np.where(t<d,0,np.minimum(1,u/a)*np.exp(-np.clip(u-a,0,None)/r))**k
def cloche(d,w,p=2):return np.exp(-np.abs((t-d)/w)**p)
def balai(f0,f1,du,x=None,q=.35):# bruit dont la bande glisse
    x=bruit() if x is None else x;o=np.zeros(N);n=24
    for i in range(n):
        c=f0*(f1/f0)**(i/(n-1));w=np.clip(1-np.abs(np.clip(t/du,0,1)*(n-1)-i),0,1);o+=bp(x,c*(1-q),min(c*(1+q),20000))*w
    return o/np.max(np.abs(o))
def ton(f,ph=0):return np.sin(2*np.pi*np.cumsum(np.broadcast_to(f,(N,)))/SR+ph)
def metal(f,rs,d,a,r):return sum(k*ton(f*q)*env(d,a,r/(1+.35*i)) for i,(q,k) in enumerate(rs))
LAME=[(1,1),(1.52,.6),(2.31,.7),(3.17,.5),(4.23,.4),(5.61,.3),(7.02,.2)];GONG=[(1,1),(1.19,.6),(1.56,.8),(2.0,.7),(2.51,.5),(2.66,.4),(3.01,.4),(4.1,.25)]
def salle(x,du=.7,m=.22,f=5200):
    n=int(du*SR);h=lp(R.standard_normal(n),f)*np.exp(-np.arange(n)/SR/(du/4));h/=np.sqrt((h**2).sum());return x+m*fftconvolve(x,h)[:N]
def fouet(d,w,g=1,f=(500,3800)):return g*balai(*f,.45)*cloche(d,w)
def grains(d,du,n,f,r=.006):# petits éclats au hasard
    o=np.zeros(N)
    for q in np.sort(R.random(n)**1.4*du+d):o+=R.uniform(.3,1)*ton(R.uniform(*f),R.random()*6)*env(q,.0004,R.uniform(r*.5,r*2))
    return o/np.max(np.abs(o))
A={}
A['Nocturne']=salle(fouet(.13,.075,1,(700,5200))+.42*metal(2350,LAME,.1,.004,.32)+.2*hp(bruit(),6000)*cloche(.09,.03),.5,.18)
z=np.sign(ton(57+R.standard_normal(N).cumsum()*.02))*bp(bruit(),900,9000);h=np.repeat(R.random(N//260+1)>.42,260)[:N]
A['Voltage']=salle(.8*z/np.max(np.abs(z))*h*env(0,.003,.26)*1.6+.55*ton(120+1900*np.exp(-t/.035))*env(0,.001,.07)+.3*np.tanh(4*ton(100))*env(0,.01,.3)+.5*grains(.1,.7,40,(3000,9000),.004),.5,.15)
A['Comete']=salle(1.1*balai(260,1500,.5,q=.6)*env(0,.05,.34)+.9*lp(bruit(),190)*env(.03,.05,.45)*5+.7*ton(95*np.exp(-t/.5)+34)*env(.04,.01,.3)+.25*grains(.15,.9,60,(700,2600),.008),.8,.25,3500)
A['Glaciale']=salle(.6*fouet(.1,.06,1,(1500,8000))+.75*sum(metal(f,[(1,1),(2.76,.5),(5.4,.25)],d,.001,.42)for f,d in((2093,.07),(2637,.12),(3136,.16),(4186,.21)))*.45+.75*grains(.09,.6,85,(3500,11000),.009)+.4*hp(bruit(),4500)*env(.08,.001,.05),1.1,.4,9000)
A['Faucheuse']=salle(1.1*balai(170,1100,.55,q=.55)*cloche(.17,.1)+.55*metal(392,GONG,.18,.006,.75)+.8*ton(70-22*np.clip(t,0,1))*env(.14,.02,.4)+.35*metal(1480,LAME,.16,.004,.35),1.4,.42,2600)
f=62*(1+.01*ton(6.5));x=np.tanh(3*(ton(f)+.7*ton(f*1.503)+.5*ton(f*3.01)));g=bp(x,120,2400)
A['Eclipse']=salle(.75*g/np.max(np.abs(g))*(.65+.35*ton(27))*env(.05,.04,.5)+.8*ton(1300*np.exp(-t/.09)+80)*env(0,.002,.16)+.9*ton(48*np.ones(N))*env(.08,.01,.45)+.25*balai(5000,500,.6)*env(.04,.02,.3),1.2,.35,3500)
bu=np.zeros(N)
for q in np.sort(R.random(26)*.95+.12):
    u=np.clip(t-q,0,None);f0=R.uniform(260,900);bu+=R.uniform(.3,1)*np.sin(2*np.pi*(f0*u+f0*2.2*u*u))*env(q,.004,R.uniform(.018,.05))
A['Abysse']=salle(.9*lp(balai(1600,240,.45,q=.7),1500)*env(.02,.03,.24)*1.4+.6*bu/np.max(np.abs(bu))+.7*ton(88*np.exp(-t/.8)+30)*env(.05,.02,.4)+.3*ton(620*np.ones(N))*env(.16,.01,.4),1.6,.5,1900)
A['Solaris']=salle(.4*sum((ton(f*(1+.0025*ton(5.2)),i)+.35*ton(2*f*1.002,i))*env(.0,.13,.55)for i,f in enumerate((293.7,440,587.3,740,880)))*.5+.55*metal(587.3,GONG,.09,.003,.6)+.5*fouet(.12,.08,1,(1200,7000))+.3*grains(.15,.8,40,(4000,9500),.014),1.5,.4,8000)
cr=hp(bruit(),1500)*env(.17,.0004,.013)
A['Ronce']=salle(.55*balai(400,2600,.17)*cloche(.12,.05)+1.5*cr/np.max(np.abs(cr))+.6*ton(900*np.exp(-np.clip(t-.17,0,None)/.03)+90)*env(.17,.001,.05)+.5*bp(bruit(),1800,6500)*(np.repeat(R.random(N//420+1),420)[:N]**3)*env(.21,.02,.22)+.2*metal(1244,[(1,1),(1.5,.5),(2,.4)],.2,.004,.4),.6,.22)
A['Infini']=salle(.42*sum(metal(f,[(1,1),(2,.4),(3.01,.3),(4.2,.15)],.02+i*.055,.002,.5)for i,f in enumerate((523.3,659.3,784,987.8,1174.7,1568,1975.5,2349.3)))+.35*grains(.1,1.1,120,(4000,12000),.012)+.75*ton(110*np.exp(-t/.4)+38)*env(.0,.004,.32)+.45*fouet(.12,.09,1,(800,9000)),1.7,.5,9500)
A['Impact']=salle(.9*metal(1650,LAME,.004,.0006,.2)*.6+1.0*ton(190*np.exp(-t/.05)+70)*env(.002,.0008,.09)+.7*bp(bruit(),1500,8000)*env(.002,.0004,.018),.4,.18)
A['Piece']=salle(.8*metal(1318.5,[(1,1),(2.01,.45),(3.02,.25)],0,.001,.07)+1.0*metal(1975.5,[(1,1),(2.01,.45),(3.02,.25),(5.1,.12)],.07,.001,.24),.4,.12)
A['Fragment']=salle(.5*sum(metal(f,[(1,1),(2.76,.4),(5.4,.2)],i*.09,.001,.5)for i,f in enumerate((880,1108.7,1318.5,1760,2217.5)))+.4*grains(.2,.9,70,(5000,12000),.01)+.35*sum(ton(f*(1+.003*ton(5)))*env(.1,.2,.5)for f in(440,554.4,659.3)),1.6,.45,9500)
A['Portail']=salle(.9*balai(300,7000,.34,q=.5)*env(0,.24,.05)+.8*ton(140*np.exp(np.clip(t,0,.34)*7.5))*env(0,.26,.03)+1.0*ton(700*np.exp(-np.clip(t-.34,0,None)/.09)+60)*env(.34,.001,.2)+.4*grains(.34,.6,50,(3000,9000),.01),1.0,.35,6000)
piste=[np.zeros(int(.1*SR))];T={};p=.1
for n,x in A.items():
    b=lp(x,200,4);x=(x-b)*1.5+.4*b+.5*bp(np.tanh(5*b/np.max(np.abs(b))),240,2400)*np.max(np.abs(b));x=hp(x,60);x=np.tanh(1.5*x/np.percentile(np.abs(x),99.9));f=np.ones(N);k=int(.25*SR);f[-k:]=np.linspace(1,0,k)**2;x=x*f;e=np.sqrt(np.mean(np.sort(x**2)[-SR//3:]));x*=min(.33/e,.92/np.max(np.abs(x)))
    wavfile.write(f'{D}/{n}.wav',SR,(x*32767).astype('int16'));T[n]=p;piste+=[x,np.zeros(int(.1*SR))];p+=2.0
    s=np.abs(np.fft.rfft(x))**2;q=np.fft.rfftfreq(N,1/SR);print(f"{n:10} debut {T[n]:.1f}  pic {np.max(np.abs(x)):.2f}  force {np.sqrt(np.mean(np.sort(x**2)[-SR//3:])):.2f}  centre {int((s*q).sum()/s.sum())} Hz  attaque {np.argmax(np.abs(x)>.3)/SR*1000:.0f} ms")
wavfile.write(D+'/armes.wav',SR,(np.concatenate(piste)*32767).astype('int16'))
