"""Bruitages synthétisés de l'intro (libres de droits) : tic-tac, feux d'artifice, notification, clic."""
import numpy as np, sys
from scipy.signal import butter, sosfilt, fftconvolve
from scipy.io import wavfile
R = 48000; D = 14.0; N = int(R*D); T0 = 9.0; r = np.random.default_rng(3); o = np.zeros((N, 2))
f = lambda x, a, t='low': sosfilt(butter(2, a, t, fs=R, output='sos'), x)
def put(x, s, g=1, pan=0):
    i = int((s+T0)*R); n = min(len(x), N-i)
    if n > 0: o[i:i+n, 0] += x[:n]*g*(1-max(0, pan)); o[i:i+n, 1] += x[:n]*g*(1+min(0, pan))
for c in (0, 1): o[:, c] += f(r.normal(0, 1, N), 180)*.045+f(r.normal(0, 1, N), [300, 1400], 'band')*.0035
t = np.arange(int(.09*R))/R
for s in range(-9, 0):
    k = np.sin(2*np.pi*(2100 if s % 2 else 1750)*t)*np.exp(-t*110)+f(r.normal(0, 1, len(t)), 2500, 'high')*np.exp(-t*260)*.5; put(k, s, .11+.02*(9+s), .15)
t = np.arange(int(1.6*R))/R; ir = r.normal(0, 1, int(1.4*R))*np.exp(-np.arange(int(1.4*R))/R*4.2); ir = f(ir, 900); ir /= np.sqrt((ir**2).sum())
put((np.sin(2*np.pi*(48*t+9*(1-np.exp(-t*9))))*np.exp(-t*3.2)), 0, .55)      # impact de minuit
for i in range(24):                                                           # feux d'artifice, étouffés par la vitre
    x = f(r.normal(0, 1, len(t)), r.uniform(150, 420))*np.exp(-t*r.uniform(6, 11)); x = x/abs(x).max(); put(fftconvolve(x, ir)[:len(t)*2], .1+i*.2+r.uniform(0, .16), r.uniform(.10, .26), r.uniform(-.6, .6))
    if i % 3 == 0: c = f(r.normal(0, 1, len(t)), [900, 3200], 'band')*(r.random(len(t)) > .985)*np.exp(-t*2.6); put(c, .3+i*.2, .5, r.uniform(-.6, .6))
t = np.arange(int(.7*R))/R
for q, (h, w) in enumerate(((880, 0), (1318.5, .11))): put((np.sin(2*np.pi*h*t)+.25*np.sin(4*np.pi*h*t))*np.exp(-t*8)*np.minimum(1, t*300), 1.75+w, .16)
t = np.arange(int(.03*R))/R
for s, g in ((4.25, .5), (4.34, .3)): put(f(r.normal(0, 1, len(t)), [1200, 6000], 'band')*np.exp(-t*380), s, g)
t = np.arange(int(1.0*R))/R; b = r.normal(0, 1, len(t)); w = sum(f(b, [a, a*1.7], 'band')*np.exp(-((t-.25-.1*k)/.13)**2) for k, a in enumerate((200, 420, 900, 1500))); put(w/abs(w).max(), 4.25, .33)
o[:int(.6*R)] *= np.linspace(0, 1, int(.6*R))[:, None]; o = np.tanh(o*1.25)*.85
wavfile.write(sys.argv[1], R, (o*32767).astype('<i2'))
