# Fabrique les bruitages de sons/ en superposant de vrais enregistrements du domaine public (CC0).
# Sources (npm) : game-sound-effects, @storytype/sounds-earshot. Lancer : python3 atelier/sons.py <dossier des paquets>
import sys, os, subprocess, numpy as np
from scipy.signal import butter, sosfilt, resample_poly
from concurrent.futures import ThreadPoolExecutor
R = 44100; SRC = sys.argv[1]; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../sons')
IDX = {}
for d, _, fs in os.walk(SRC):
    for f in fs:
        if f.endswith('.mp3') and 'community' not in d: IDX.setdefault(f[:-4], os.path.join(d, f))
def lit(n):
    b = subprocess.run(['ffmpeg', '-v', 'error', '-i', IDX[n], '-ac', '1', '-ar', str(R), '-f', 'f32le', '-'], capture_output=True).stdout
    x = np.frombuffer(b, np.float32).copy(); a = np.abs(x); i = np.argmax(a > a.max() * .02); x = x[i:]; return x / (np.abs(x).max() + 1e-9)
def ton(x, dt):  # lecture plus lente et plus grave, comme une bande
    k = 2 ** (dt / 12); n = int(len(x) / k); return np.interp(np.arange(n) * k, np.arange(len(x)), x)
def bande(x, lo=None, hi=None):
    if lo: x = sosfilt(butter(2, lo, 'high', fs=R, output='sos'), x)
    if hi: x = sosfilt(butter(3, hi, 'low', fs=R, output='sos'), x)
    return x
def sature(x, g): return np.tanh(x * g) / np.tanh(g)
def rauque(x, f, p):  # voix qui se déchire
    t = np.arange(len(x)) / R; return x * (1 - p + p * np.sign(np.sin(2 * np.pi * f * t + 3 * np.sin(t * 17))) * .5 + p * .5)
def bruit(*c, dur=None, g=1, fin=.12, crete=.95):  # couches : (nom, demi-tons, volume, départ, options)
    L = []
    for q in c:
        n, dt, v, t0 = q[:4]; o = q[4] if len(q) > 4 else {}; x = ton(lit(n), dt)
        if o.get('env'): x = x[::-1]
        x = bande(x, o.get('lo'), o.get('hi')); x = x / (np.abs(x).max() + 1e-9)
        if o.get('sat'): x = sature(x, o['sat'])
        if o.get('rau'): x = rauque(x, *o['rau'])
        L.append((int(t0 * R), x * v))
    n = max(a + len(x) for a, x in L); n = min(n, int(dur * R)) if dur else n; y = np.zeros(n)
    for a, x in L: x = x[:max(0, n - a)]; y[a:a + len(x)] += x
    y /= np.abs(y).max() + 1e-9; y = sature(y, g) if g > 1 else y; k = min(n, int(fin * R)); y[-k:] *= np.linspace(1, 0, k) ** 1.5; return y / (np.abs(y).max() + 1e-9) * crete
def boucle(y, f=.5):  # boucle sans raccord audible
    k = int(f * R); w = np.linspace(0, 1, k); z = y[k:].copy(); z[-k:] = z[-k:] * np.sqrt(1 - w) + y[:k] * np.sqrt(w); return z
B = {}
D = lambda **k: k
B['cri0'] = lambda: bruit(('scream-person', -3, 1, 0, D(sat=4, lo=250)), ('scream-1', -8, .9, .02, D(sat=5)), ('roar-2', -5, .8, 0, D(sat=3)), ('impact-deep', -3, .9, 0), dur=1.9, g=2.6)
B['cri1'] = lambda: bruit(('monkey-screech', -7, 1, 0, D(sat=5)), ('scream-person', 2, .75, .03, D(sat=4, lo=400)), ('lion-roar', -4, .8, 0, D(sat=3)), ('boom-heavy', 0, .8, 0), dur=1.7, g=2.6)
B['cri2'] = lambda: bruit(('lion-roar', -8, 1, 0, D(sat=4)), ('elephant-trumpet', -9, .75, .04, D(sat=4)), ('zombie-2', -5, .8, 0, D(sat=4)), ('impact-slam', -4, .8, 0), dur=2.1, g=2.8)
B['cri3'] = lambda: bruit(('scream-1', 1, 1, 0, D(sat=5, rau=(38, .5))), ('pig-2', -4, .8, .02, D(sat=4)), ('horse-neigh', -7, .7, .05, D(sat=3)), ('impact-deep', 0, .8, 0), dur=1.8, g=2.6)
B['cri4'] = lambda: bruit(('roar-3', -7, 1, 0, D(sat=4)), ('bear-growl', -5, .8, 0, D(sat=3)), ('crow-caw', -9, .7, .05, D(sat=4)), ('scream-person', -9, .7, .12, D(sat=5)), ('boom-deep', 0, .9, 0), dur=2.2, g=2.8)
B['cri5'] = lambda: bruit(('scream-person', 0, 1, 0, D(sat=6, rau=(52, .45), lo=300)), ('glass-break', -3, .6, 0), ('cat-hiss', -5, .6, 0, D(sat=3)), ('roar-4', -4, .9, 0, D(sat=3)), ('impact-slam', 0, .8, 0), dur=1.7, g=2.8)
B['hurle0'] = lambda: bruit(('wolf_howl-1', -7, 1, 0, D(sat=2)), ('scream-1', -11, .6, .3, D(sat=4)), ('roar-1', -8, .6, .1, D(sat=3)), dur=3.4, g=1.6, fin=.9)
B['hurle1'] = lambda: bruit(('elephant-trumpet', -11, .9, 0, D(sat=3)), ('monkey-screech', -10, .7, .2, D(sat=4)), ('lion-roar', -9, .8, .1, D(sat=2)), dur=3, g=1.6, fin=.8)
B['cri6'] = lambda: bruit(('scream-person', -1, 1, 0, D(sat=6, lo=300, rau=(44, .4))), ('scream-1', -5, 1, 0, D(sat=6)), ('monkey-screech', -4, .8, .02, D(sat=5)), ('lion-roar', -6, .9, 0, D(sat=4)), ('elephant-trumpet', -5, .6, .15, D(sat=4)), ('impact-slam', -5, 1, 0), ('boom-heavy', -3, 1, 0), dur=2.4, g=3.4, fin=.5)
B['hurle2'] = lambda: bruit(('scream-person', -7, 1, 0, D(sat=4)), ('horse-neigh', -9, .7, .1, D(sat=3)), ('roar-3', -9, .7, 0, D(sat=2)), dur=2.8, g=1.8, fin=.7)
B['hurle3'] = lambda: bruit(('scream-1', -6, 1, 0, D(sat=5, rau=(29, .4))), ('wolf_howl-2', -5, .7, .1, D(sat=3)), ('pig-2', -9, .6, .3, D(sat=3)), dur=2.8, g=1.8, fin=.7)
B['chute'] = lambda: bruit(('heavy_drop-floor', -4, 1, 0), ('impact-car', -5, .8, 0, D(hi=5000)), ('knuckles-crack', -6, .7, .12), ('ground_slam-1', -4, .8, .02), dur=2, g=1.8, fin=.6)
for i in range(3): B[f'tole{i}'] = lambda i=i: bruit((f'impactMetal_heavy_00{i}', -7, 1, 0, D(hi=3500)), ('bin-lid', -8 - i, .6, 0, D(hi=2600)), dur=.7, fin=.35)
B['grogne'] = lambda: bruit(('bear-growl', -6, 1, 0, D(sat=2)), ('zombie-1', -8, .5, .8, D(sat=2)), ('snore-person', -6, .4, 0), dur=5, g=1.4, fin=.6)
B['souffle'] = lambda: bruit(('breath-3', -5, 1, 0), ('zombie-5', -7, .25, .4), dur=3.6, fin=.5)
B['renifle'] = lambda: bruit(('pig-4', -5, .8, 0, D(hi=2600)), ('breath-1', -3, .8, .35), ('breath-2', -4, .8, 1.0), dur=2, fin=.3)
B['rire'] = lambda: bruit(('laugh-person', -6, 1, 0, D(sat=2)), ('laugh-2', -9, .5, .06), dur=3.2, g=1.3, fin=.5)
B['pleurs'] = lambda: bruit(('baby-cry', -4, 1, 0, D(hi=3500)), dur=3.5, fin=.8)
B['dents'] = lambda: bruit(('teeth-chatter', -3, 1, 0), ('knuckles-crack', -2, .6, .1), dur=1.6)
B['os'] = lambda: bruit(('knuckles-crack', -5, 1, 0), ('twig_snap-1', -6, .8, .05), ('ice-crack', -6, .5, .1), dur=1.2)
B['coeur'] = lambda: bruit(('heartbeat-1', -3, 1, 0, D(hi=220)), dur=.95, fin=.1)
B['porte'] = lambda: bruit(('door-creak', -5, 1, 0), ('creak2', -7, .6, .4), ('floor-creak', -4, .5, 1), dur=3, fin=.4)
B['armoire'] = lambda: bruit(('creak1', -3, .7, 0), ('cupboard-shut', -4, 1, .45), ('cloth-rustle', -2, .4, .1), dur=1.3)
B['claque'] = lambda: bruit(('slam-door', -5, 1, 0), ('boom-door', -4, .8, 0), dur=1.4, g=1.5, fin=.4)
B['coups'] = lambda: bruit(*[('knock-door', -6, .8, 0), ('thump-door', -4, 1, .0), ('thump-door', -5, 1, .42), ('thump-door', -6, 1, .86)], dur=1.7, g=1.4, fin=.3)
B['verrou'] = lambda: bruit(('switch-industrial', -4, 1, 0), ('electric-1', 0, .5, .05), dur=1.1, fin=.3)
B['prend'] = lambda: bruit(('glass-clink', -5, .7, 0), ('metalLatch', -2, .8, .05), ('switch-heater', 0, .5, .12), dur=.8)
B['grille'] = lambda: bruit(('garage_door-open', -4, 1, 0), ('gate-metal', -6, .8, 0), ('chain-rattle', -5, .6, .5), dur=4, g=1.4, fin=.8)
B['verre'] = lambda: bruit(('break-glass', -2, 1, 0), ('glass-break', 0, .8, .06), ('plate-break', -3, .6, .1), ('impact-slam', -3, .6, 0), dur=1.9, fin=.5)
B['impact'] = lambda: bruit(('impact-deep', -3, 1, 0), ('ground_slam-1', -3, .8, 0), dur=1.9, g=1.5, fin=.6)
B['elan'] = lambda: bruit(('chainsaw-cut', -7, .8, 0, D(sat=2, hi=3000)), ('bear-growl', -2, .7, 0, D(sat=3)), dur=1, g=1.5)
B['fonce'] = lambda: bruit(('pass-jet', -2, 1, 0, D(sat=2)), ('roar-5', -5, .8, 0, D(sat=3)), ('wing_flap-1', -7, .5, 0), dur=1.7, g=1.5, fin=.4)
B['air'] = lambda: bruit(('pro_whoosh_big-windy', -4, 1, 0), dur=1.8, fin=.4)
B['tissu'] = lambda: bruit(('cloth-rustle', -3, 1, 0), dur=.8)
B['siege'] = lambda: bruit(('swing-creak', -7, 1, 0), ('floor-creak', -6, .7, .3), dur=2, fin=.4)
B['metal'] = lambda: bruit(('metal-drop', -7, 1, 0), ('pot-clang', -9, .6, .04), dur=2.2, fin=.6)
B['chaine'] = lambda: bruit(('chain-rattle', -5, 1, 0), ('chain-2', -6, .7, .5), dur=2.4, fin=.5)
B['goutte'] = lambda: bruit(('drip-plink', -4, 1, 0), dur=.8)
B['plat'] = lambda: bruit(('drip-drop', -6, 1, 0), dur=.8)
B['gresil'] = lambda: bruit(('electric-1', -3, 1, 0, D(lo=300)), dur=.9)
B['feu'] = lambda: bruit(('fire-whoosh', -3, .8, 0), ('fire-large', 0, 1, .3), dur=4, fin=.8)
B['gong'] = lambda: bruit(('tock-wood', -8, 1, 0), dur=.5)
B['ambiance'] = lambda: boucle(bruit(('wind-2', -8, 1, 0, D(hi=700)), ('fridge-hum', -5, .5, 0, D(hi=500)), ('wind-1', -10, .8, 2, D(hi=600)), ('fridge-hum', -6, .5, 2.2, D(hi=500)), fin=.01), .8)
for i in range(5):
    B[f'dur{i}'] = lambda i=i: bruit((f'footstep_concrete_00{i}', -2, 1, 0), ('step-tile', -3 + i * .4, .45, .0, D(lo=300)), dur=.42)
    B[f'moq{i}'] = lambda i=i: bruit((f'footstep_carpet_00{i}', -2, 1, 0), (f'footstep_wood_00{i}', -5, .35, 0, D(hi=500)), dur=.42)
    B[f'patte{i}'] = lambda i=i: bruit((f'footstep_concrete_00{i}', -8, 1, 0), ('land-heavy', -5 + i * .5, .8, 0), (f'footstep{i:02d}' if i else 'footstep05', -6, .5, .03, D(lo=900)), dur=.5, g=1.4)
def fait(n):
    try: y = B[n]()
    except KeyError as e: return n, 'ABSENT ' + str(e)
    p = os.path.join(OUT, n + '.mp3'); subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(R), '-ac', '1', '-i', '-', '-b:a', '112k' if n[:3] in ('cri', 'hur') else '80k', p], input=y.astype(np.float32).tobytes())
    return n, f'{len(y)/R:.2f}s rms {20*np.log10(np.sqrt(np.mean(y**2))):.0f} dB attaque {np.argmax(np.abs(y) > .5)/R*1000:.0f} ms'
with ThreadPoolExecutor(4) as p:
    for n, r in p.map(fait, B): print(n, r)
