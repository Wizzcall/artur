# Tous les bruitages, synthétisés ici. python fabrique.py <dossier>
import numpy as np, wave, sys
sr=44100; r=np.random.default_rng(5)
def filt(x,f0,f1,p=2):
    X=np.fft.rfft(x); q=np.fft.rfftfreq(len(x),1/sr); return np.fft.irfft(X/(1+(f0/np.maximum(q,1))**(2*p))**.5/(1+(q/f1)**(2*p))**.5,len(x))
def ecrire(n,x,g=.9):
    x=x/np.abs(x).max()*g; w=wave.open(sys.argv[1]+'/'+n+'.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
def T(s): return np.arange(int(sr*s))/sr
def choc(s,f0,f1,dec,br):
    t=T(s); f=f1+(f0-f1)*np.exp(-t*38); return np.sin(2*np.pi*np.cumsum(f)/sr)*np.exp(-t*dec)+br*filt(r.standard_normal(len(t)),900,5200)*np.exp(-t*95)
ecrire('Frappe',np.tanh(choc(.42,230,72,15,2.6)*2.2)); ecrire('Passe',choc(.25,260,120,28,1.3),.7); ecrire('Rebond',choc(.22,190,95,30,.5),.6)
t=T(1.6); ecrire('Poteau',sum(a*np.sin(2*np.pi*f*t+k)*np.exp(-t*d) for k,(f,a,d) in enumerate([(412,1,3),(1108,.7,5),(2140,.5,8),(3420,.3,12),(618,.4,4)]))+.8*filt(r.standard_normal(len(t)),700,6000)*np.exp(-t*80))
t=T(.7); ecrire('Filet',filt(r.standard_normal(len(t)),1400,7000)*(np.exp(-((t-.05)/.05)**2)+.6*np.exp(-((t-.16)/.09)**2)+.25*np.exp(-((t-.36)/.12)**2)))
def voix(dur,n,f,v,larg=.5):
    # beaucoup de voix désaccordées à travers des formants : un « ooooh » de stade
    t=T(dur); s=np.zeros(len(t))
    for _ in range(n):
        f0=r.choice([1,1,1.5,2])*r.uniform(105,185)*np.interp(t,*f)*(1+.012*np.sin(2*np.pi*r.uniform(3.5,6.5)*t+r.uniform(0,6))); ph=2*np.pi*np.cumsum(f0)/sr+r.uniform(0,6)
        s+=(np.sin(ph)+.6*np.sin(2*ph)+.45*np.sin(3*ph)+.3*np.sin(4*ph)+.2*np.sin(6*ph))*r.uniform(.4,1)
    X=np.fft.rfft(s); q=np.fft.rfftfreq(len(s),1/sr); s=np.fft.irfft(X*sum(a*np.exp(-((q-c)/w)**2) for c,w,a in v),len(s))
    return s/np.abs(s).max()
A=[(620,260,1),(1150,350,.7),(2500,700,.25)]; O=[(430,170,1),(850,240,.6),(2400,600,.1)]
t=T(7); e=np.interp(t,[0,.12,.6,3.5,7],[0,.7,1,.75,0]); b=filt(r.standard_normal(len(t)),500,3200); b/=np.abs(b).max()
siff=sum(np.sin(2*np.pi*np.cumsum(np.where((t>a)&(t<a+.5),r.uniform(2300,3100)+500*np.sin((t-a)*6.3),0))/sr)*((t>a)&(t<a+.5))*np.minimum(1,np.minimum((t-a)*20,(a+.5-t)*20)).clip(0) for a in r.uniform(.4,5.6,7))
ecrire('Clameur',np.tanh((voix(7,46,([0,.5,3,7],[.85,1.25,1.12,1]),A)*1.1+b*1.0*(1+.25*filt(r.standard_normal(len(t)),2,14)*4).clip(.5,1.6)+siff*.05)*1.6)*e)
t=T(2.6); ecrire('Oh',(voix(2.6,40,([0,.35,2.6],[1.15,1.05,.72]),O)+.25*filt(r.standard_normal(len(t)),300,1800)/2)*np.interp(t,[0,.12,.8,2.6],[0,1,.8,0]),.8)
d=14; t=T(d+2); x=voix(d+2,34,([0,8,16],[1,1.04,1]),O)*.35*(1+.4*np.sin(2*np.pi*t/7))+filt(r.standard_normal(len(t)),220,1500)*.55*(1+.2*np.sin(2*np.pi*t/3.5))
for k in range(int((d+2)*1.0)): # tambour lointain
    i=int((k+.5)*sr); u=T(.35); m=min(len(u),len(x)-i); x[i:i+m]+=(np.sin(2*np.pi*62*u)*np.exp(-u*11))[:m]*(.5 if k%4<3 else .25)
n=2*sr; f=np.linspace(0,1,n); x[:n]=x[:n]*f+x[-n:]*(1-f); ecrire('Ambiance',x[:-n],.7)
