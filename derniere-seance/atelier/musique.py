# Compose la musique du jeu : entièrement calculée ici, aucun enregistrement ni air existant. Libre d'usage.
# Lancer : python3 atelier/musique.py  ->  sons/mus_calme.mp3 et sons/mus_chasse.mp3
# Chaque morceau est circulaire ; le fichier porte M secondes de recouvrement de chaque côté pour boucler sans raccord.
import os, subprocess, sys, numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
R = 44100; M = .5; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../sons'); G = np.random.default_rng(13)
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
def filtre(x, lo=None, hi=None, n=2):
    if lo: x = sosfilt(butter(n, lo, 'high', fs=R, output='sos'), x)
    if hi: x = sosfilt(butter(n, hi, 'low', fs=R, output='sos'), x)
    return x
def pose(y, x, t, v=1, pan=0):  # ajoute un son dans la boucle ; ce qui dépasse revient au début
    i = (int(t * R) + np.arange(len(x))) % y.shape[1]; a = (pan + 1) * np.pi / 4
    np.add.at(y[0], i, x * v * np.cos(a)); np.add.at(y[1], i, x * v * np.sin(a))
def env(n, a, r):
    e = np.ones(n); a = max(1, int(a * R)); r = max(1, int(r * R)); e[:a] = np.sin(np.linspace(0, np.pi / 2, a)) ** 2; e[-r:] *= np.cos(np.linspace(0, np.pi / 2, r)) ** 2; return e
def corde(m, d, a=2, r=2.5, hi=1500, voix=5, glisse=0, trem=0):  # pupitre de cordes : plusieurs archets légèrement faux
    n = int(d * R); t = np.arange(n) / R; o = np.zeros(n)
    for _ in range(voix):
        f = hz(m + G.normal(0, .09) + glisse * (t / d) ** 2) * (1 + .0035 * np.sin(2 * np.pi * (4.6 + G.random()) * t + G.random() * 6)); p = np.cumsum(f) / R + G.random(); s = 2 * (p % 1) - 1; o += s * (1 - trem * .5 + trem * .5 * np.sin(2 * np.pi * (9 + 3 * G.random()) * t))
    b = filtre(G.normal(0, 1, n), 900, 3800) * .10; o = filtre(o / voix + b * np.abs(np.sin(2 * np.pi * .4 * t)), 70, hi); return o * env(n, a, r)
def boite(m, d=5):  # boîte à musique rouillée
    n = int(d * R); t = np.arange(n) / R; f = hz(m + G.normal(0, .13)); w = 1 + .0025 * np.sin(2 * np.pi * 3.1 * t); return sum(k * np.sin(2 * np.pi * f * q * t * w) * np.exp(-t * z) for k, q, z in [(1, 1, 1.4), (.45, 2.76, 3), (.22, 5.4, 6), (.12, 8.9, 11)]) * np.minimum(1, t / .002)
def piano(m, d=9):
    n = int(d * R); t = np.arange(n) / R; f = hz(m); return sum(np.sin(2 * np.pi * f * k * np.sqrt(1 + 4e-4 * k * k) * t + G.random() * 6) * np.exp(-t * (.35 + .16 * k)) / k ** 1.1 for k in range(1, 15)) * np.minimum(1, t / .003)
def tambour(f=46, d=1.4, dur=1):
    n = int(d * R); t = np.arange(n) / R; return np.tanh(2 * np.sin(2 * np.pi * (f * t + 34 * (1 - np.exp(-t * 26)) / 26)) * np.exp(-t * 4.2)) + filtre(G.normal(0, 1, n), 120, 2400) * np.exp(-t * 32) * .8 * dur
def salle(y, s=4.5, k=.35):  # réverbération, elle aussi circulaire
    n = int(s * R); t = np.arange(n) / R; o = y.copy()
    for c in range(2):
        ir = filtre(G.normal(0, 1, n) * np.exp(-t * 6.9 / s), 90, 3200); ir /= np.sqrt((ir ** 2).sum()); z = fftconvolve(y[c], ir); L = y.shape[1]; r = np.zeros(L); np.add.at(r, np.arange(len(z)) % L, z); o[c] += r * k
    return o
def calme(P=72):
    y = np.zeros((2, P * R)); t = np.arange(P * R) / R
    for f, v in [(36.7, .2), (55, .12), (73.4, .08)]:
        f = round(f * P) / P; y += v * np.sin(2 * np.pi * f * t) * (.75 + .25 * np.sin(2 * np.pi * 5 * t / P + f))
    for i, acc in enumerate([[50, 51, 57], [49, 50, 56], [46, 53, 54], [45, 51, 52]]):  # demi-tons qui frottent
        for q, m in enumerate(acc): pose(y, corde(m, 23, 7, 8, 850), i * 18 + q * 1.1, .42, (q - 1) * .6)
        pose(y, corde(acc[-1] + 24.5, 11, 5, 5, 2600, 3, trem=.5), i * 18 + 9, .055, .5 if i % 2 else -.5)
    # la berceuse de Zip : elle hésite, elle se trompe, elle ne finit jamais
    for x, m, v in [(4, 74, 1), (4.9, 77, .8), (5.8, 76, .9), (8.1, 69, .8), (22, 74, 1), (22.9, 77, .8), (23.8, 81, .9), (24.9, 80, .9), (27.2, 73, .6), (43, 74, .9), (43.9, 77, .8), (45.4, 76, .8), (48.6, 75, .7), (61, 81, .7), (62.1, 80, .7), (63.6, 77, .7), (67, 68, .6)]: pose(y, boite(m), x, .115 * v, .45 * np.sin(x))
    for x, m in [(0, 26), (18, 25), (36, 22), (54, 21), (13.4, 38), (49.7, 39)]: pose(y, piano(m), x, .2)
    for x in (16, 52):  # souffle inversé qui se coupe net
        n = 5 * R; s = filtre(G.normal(0, 1, n), 300, 1500) * np.linspace(0, 1, n) ** 4; pose(y, s, x - 5, .16, .3)
    return salle(y, 5, .5)
def chasse(P=25.6):
    n = int(P * R); y = np.zeros((2, n)); b = .4; motif = [38, 38, 39, 38, 38, 41, 38, 39]
    for i in range(128):  # archets graves, courts et serrés
        m = motif[i % 8] + [0, 0, 1, -2][i // 32]; pose(y, corde(m, .26, .012, .16, 1500, 4), i * b / 2, .62 if i % 4 == 0 else .4, .35 * (-1) ** i); 
        if i % 8 in (2, 5): pose(y, corde(m + 12.5, .2, .01, .14, 2600, 3), i * b / 2, .22, -.4)
    for i in range(16):
        for d, v in [(0, 1), (1.5, .7), (2.5, .85), (3.5, .5)] + ([(3.25, .4), (3.75, .7)] if i % 4 == 3 else []): pose(y, tambour(44 if d in (0, 2.5) else 60), (i * 4 + d) * b, .55 * v, .15 * np.sin(i + d))
    for i, m in enumerate([74, 75, 77, 80]):  # violons qui montent en se déchirant
        for q in (0, .55, 1.1): pose(y, corde(m + q, 6.2, 2.5, .5, 4200, 4, glisse=1.6, trem=.8), i * 6.4, .12, q - .55)
    for i in (0, 32): 
        for m in (26, 38, 39, 45): pose(y, corde(m, 2.6, .02, 2.2, 1300, 6), i * b, .4)
    for i in (15, 31, 47, 63): pose(y, sum(corde(m, .9, .004, .5, 5200, 3) for m in (86, 87, 92, 93)), i * b, .085, .3)
    return salle(y, 2.2, .28)
for nom, f in {'calme': calme, 'chasse': chasse}.items():
    y = f(); y = np.tanh(y / np.quantile(np.abs(y), .998) * .85) * .8; k = int(M * R); y = np.concatenate([y[:, -k:], y, y[:, :k]], 1)
    p = subprocess.run(['ffmpeg', '-y', '-v', 'error', '-f', 'f32le', '-ar', str(R), '-ac', '2', '-i', '-', '-b:a', '96k', os.path.join(OUT, f'mus_{nom}.mp3')], input=y.T.astype(np.float32).tobytes()); print(nom, y.shape[1] / R, p.returncode)
