#!/usr/bin/env python3
"""
Fabrique les 10 fichiers audio du jeu et le module qui dit au jeu où se trouve chaque son.
Sortie : audio/*.ogg et src/ReplicatedStorage/Modules/SoundMap.luau
Usage : python3 tools/sons/fabriquer.py [dossier des musiques déjà rendues]
Il faut : ffmpeg, fluidsynth, MuseScore_General_Full.sf3, numpy, scipy, mido et SFX_KIT=<paquet @fastmotion/sfx décompressé>.
"""
import subprocess, sys, tempfile
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
from scipy.io import wavfile
import moteur as m
from morceaux import ALBUM
SR = m.SR; RACINE = m.ICI.parent.parent; AUDIO = RACINE/"audio"; SRC = m.ICI/"sources"
VIDE = .25  # silence entre deux sons, pour qu'aucun ne déborde sur le suivant

def st(x, dl=600): return np.stack([x, np.roll(x, dl)], 1) if x.ndim == 1 else x
def pic(x, v=.85): return x/np.abs(x).max()*v
def fondu(x, a=.004, b=.15):
    n = len(x); q = np.arange(n)/SR; return x*(np.minimum(q/a, 1)*np.clip((n/SR-q)/b, 0, 1))[:, None]
def poser(d, *couches):
    """couches : (son, départ, volume, vitesse)"""
    o = np.zeros((int(d*SR), 2))
    for x, at, g, *v in couches:
        x = pic(st(x), 1)
        if v: q = np.arange(0, len(x)-1, v[0]); x = np.stack([np.interp(q, np.arange(len(x)), x[:, k]) for k in (0, 1)], 1)
        i = int(at*SR); x = x[:max(0, len(o)-i)]; o[i:i+len(x)] += x*g
    return fondu(o, .001, .08)
def source(n): return m.lire(SRC/f"{n}.ogg")
def boucle(x, d):
    """raccord fondu : la fin rejoint le début sans qu'on l'entende"""
    n = int(d*SR); f = int(1.5*SR); x = np.resize(st(x), (n+f, 2)) if len(x) < n+f else st(x)[:n+f]
    r = np.linspace(0, 1, f)[:, None]; y = x[:n].copy(); y[:f] = y[:f]*np.sqrt(r)+x[n:n+f]*np.sqrt(1-r); return y
def debut(x):
    i = int(np.argmax(np.abs(x) > .25*np.abs(x).max())); return x[max(0, i-int(.03*SR)):]
def coeur():
    q = np.arange(int(.4*SR))/SR; h = np.sin(2*np.pi*np.cumsum(50+40*np.exp(-q*30))/SR)*np.exp(-q*12); h = np.tanh(h*2.2); return poser(1, (h, 0, 1), (h, .24, .7))
def chant():
    """La tribune chante le thème du Colisée, avec les mains"""
    M = m.Morceau(112); T = [[(0,1,69),(1,.5,69),(1.5,.5,71),(2,2,73)],[(0,1,74),(1,.5,73),(1.5,.5,71),(2,2,69)],[(0,1,73),(1,.5,73),(1.5,.5,71),(2,1,69),(3,1,66)],[(0,1,68),(1,1,69),(2,2,69)]]
    for k, L in enumerate(T): M.mel("chant", k, L, -12, 100)
    M.NN = int(4*M.BAR*SR+SR); o = M._tribune(M.S["chant"]); c = np.zeros_like(o); cp = m.mains()
    for k in range(4):
        for a, v in ((.25, 1), (.75, 1)): M._poser(c, cp, k+a, v*.35)
    return fondu(m.lp(o, 4200)+c, .1, 1)

E = m.effet; R = lambda n, a=0, b=None: m.hp(m.reel(n), 110)[int(a*SR):None if b is None else int(b*SR)]
# nom : (son, volume dans le jeu)
def effets():
    return {
        "Kick": (poser(.7, (source("Kick"),0,.7), (E("impact-medium-hard"),0,.55), (E("foley-wood-touch"),0,.2)), .8),
        "KickHard": (poser(1.6, (source("Kick"),0,.6), (E("impact-heavy-hard"),0,.7), (E("boom-hit-strong"),0,.4), (E("whoosh-fast-hard"),.06,.35)), .9),
        "Pass": (poser(.5, (source("Kick"),0,.6,1.12), (E("impact-light-hard"),0,.5)), .55),
        "Bounce": (poser(.5, (source("Bounce"),0,.8), (E("impact-light-soft"),0,.35)), .8),
        "Tackle": (poser(1.2, (E("swish-hard"),0,.4), (E("impact-heavy-firm"),.12,.8), (E("foley-fabric-slide"),.14,.5)), .7),
        "Net": (poser(1.4, (E("foley-fabric-slide"),0,.8), (E("impact-deep-firm"),0,.45), (E("swish-medium"),.02,.4)), .8),
        "Save": (poser(1, (E("impact-medium-hard"),0,.8,.9), (E("click-clap-firm"),0,.5,.8)), .8),
        "Goal": (poser(6, (source("Goal"),0,.55), (E("cinematic-slam-massive"),0,.6), (E("boom-drop-strong"),0,.5)), .7),
        "Special": (poser(2.6, (E("digital-power-up"),0,.35), (E("cinematic-thunder-big"),.1,.6), (E("whoosh-slow-hard"),.15,.5)), .8),
        "Energy": (poser(1.6, (E("props-box-open"),0,.3), (E("digital-power-up"),.1,.6), (E("shimmer-short-bright"),.4,.35)), .8),
        "WhistleShort": (source("WhistleShort"), .7), "WhistleFoul": (source("WhistleFoul"), .7),
        "WhistleGoal": (source("WhistleGoal"), .7), "WhistleEnd": (source("WhistleEnd"), .7),
        "CrowdCheer": (poser(9, (fondu(st(R(130568,.2,9.2),2300),.02,3),0,.8), (fondu(st(R(113698)),.02,1),0,.5), (fondu(st(R(369419,2,11),900),.05,3),0,.4)), .9),
        "CrowdOoh": (poser(3, (source("CrowdOoh"),0,.6), (fondu(st(R(410866,1,4)),.3,1.4),0,.5)), .7),
        "CrowdBoo": (poser(4.2, (fondu(st(R(189822,.15,4.3),500),.05,1.2),0,1)), .6),
        "CrowdChant": (chant(), .5),
        "Thunder": (poser(6, (fondu(st(debut(m.reel(17057))[:6*SR],900),.002,2),0,.9), (fondu(st(debut(m.reel(427417))[:6*SR],500),.002,2),0,.4)), .9),
        "Firework": (poser(3, (E("celebration-fireworks"),0,1)), .5),
        "Confetti": (poser(2, (E("celebration-confetti"),0,1)), .6),
        "Tension": (poser(4, (E("riser-4s-soft"),0,1)), .5),
        "Click": (poser(.25, (E("click-tap-medium"),0,1)), .35),
        "Open": (poser(.6, (E("swipe-fast-soft"),0,1)), .35),
        "Coins": (poser(1.2, (E("money-coin-stack"),0,1)), .6),
        "LevelUp": (poser(2.6, (E("notification-success-fanfare"),0,1)), .7),
    }
def ambiances():
    n = 26*SR; sans = lambda x: np.resize(boucle(x, len(x)/SR-1.6), (n, 2))[:, 0]*1.  # chaque prise boucle déjà proprement
    A = sans(R(369419)); B = sans(R(410866))
    foule = np.stack([A+.45*B, sans(R(369419, 6))+.45*B], 1)
    P = boucle(m.hp(m.reel(380153), 200)[2*SR:], 20)[:, 0]
    return {"CrowdAmbience": (boucle(foule, 24), .5), "Rain": (boucle(np.stack([P, np.roll(P, 5*SR)], 1), 20), .5), "Heartbeat": (np.concatenate([coeur()]*8), .9)}

def ecrire(nom, x, q):
    AUDIO.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory() as d:
        wavfile.write(f"{d}/x.wav", SR, (np.clip(x, -1, 1)*32767).astype("<i2"))
        subprocess.run(["ffmpeg","-y","-v","error","-i",f"{d}/x.wav","-c:a","libvorbis","-q:a",str(q),"-map_metadata","-1",str(AUDIO/f"{nom}.ogg")], check=True)
    t = AUDIO/f"{nom}.ogg"; print(f"{t.name:22} {len(x)/SR:6.1f} s {t.stat().st_size//1024:6} Ko")

def assembler(sons):
    out, places, t = [], [], 0
    v = np.zeros((int(VIDE*SR), 2)); out.append(v); t = len(v)
    for x in sons:
        out += [x, v]; places.append((t/SR, (t+len(x))/SR)); t += len(x)+len(v)
    return np.concatenate(out), places

def rendre(a): stade, i, d = a; f = Path(d)/f"{stade}_{i}.wav"; M, n = ALBUM[stade][i][1](); M.rendre(n, f)

def main():
    tmp = tempfile.TemporaryDirectory(); d = Path(sys.argv[1] if len(sys.argv) > 1 else tmp.name)
    manque = [(s, i, str(d)) for s, L in ALBUM.items() for i in range(len(L)) if not (d/f"{s}_{i}.wav").exists()]
    if manque: list(ProcessPoolExecutor(4).map(rendre, manque))
    lignes = ["-- SoundMap (ModuleScript) — ReplicatedStorage/Modules/SoundMap", "-- Écrit par tools/sons/fabriquer.py : où se trouve chaque son dans les 10 fichiers audio (secondes). Ne pas modifier.", "", "return {", "\tEffects = {"]
    for nom, sons, q in (("Effets", effets(), 5), ("Ambiances", ambiances(), 4)):
        x, pl = assembler([pic(st(s)) if nom == "Effets" else pic(st(s), .7) for s, _ in sons.values()]); ecrire(nom, x, q)
        for (k, (_, v)), (a, b) in zip(sons.items(), pl): lignes.append(f'\t\t{k} = {{ file = "{nom}", from = {a:.3f}, to = {b:.3f}, volume = {v}{", looped = true" if nom == "Ambiances" else ""} }},')
    lignes += ["\t},", "\tMusic = {"]
    for stade, L in ALBUM.items():
        sons = [m.lire(d/f"{stade}_{i}.wav", 2) for i in range(len(L))]; titres = [t for t, _ in L]
        if stade == "Menu":  # la première musique du menu reste, en deuxième
            y = m.lire(SRC/"MenuMusic.ogg", 2); sons.append(fondu(y/np.sqrt((y**2).mean())*np.sqrt((sons[0]**2).mean()), .01, 2.5)); titres.append("Le coup d'envoi")
        x, pl = assembler(sons); ecrire(f"Musique{stade}", x, 4)
        lignes += [f"\t\t{stade} = {{"]+[f'\t\t\t{{ title = "{t}", file = "Musique{stade}", from = {a:.3f}, to = {b:.3f} }},' for t, (a, b) in zip(titres, pl)]+["\t\t},"]
    (RACINE/"src/ReplicatedStorage/Modules/SoundMap.luau").write_text("\n".join(lignes+["\t},", "}", ""]), encoding="utf-8")

if __name__ == "__main__": main()
