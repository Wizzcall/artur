"""Moteur musical : vrais instruments échantillonnés (MuseScore General, licence MIT), synthétiseurs, tribune et mains
(enregistrements CC0). Les temps sont en mesures ; une mélodie est une liste (temps, durée, note) en noires."""
import json, os, subprocess, tempfile
from pathlib import Path
import mido
import numpy as np
from scipy.io import wavfile
from scipy.ndimage import uniform_filter1d
from scipy.signal import butter, fftconvolve, sosfilt

SR = 48000
ICI = Path(__file__).resolve().parent
SF = "/usr/share/sounds/sf3/MuseScore_General_Full.sf3"
# Paquet npm @fastmotion/sfx (SFX Kit by Wyzowl, CC0)
SFX = Path(os.environ.get("SFX_KIT", ICI / "sfx" / "package"))
ETA = lambda m: 440 * 2 ** ((m - 69) / 12)

# nom : (banque, programme, volume, panoramique, réverbération, coupe-bas)
I = dict(piano=(0,0,.85,0,.35,60),nappe=(0,48,.42,.1,.45,160),cordesS=(0,48,.5,-.15,.2,120),tremolo=(0,44,.5,-.2,.4,150),
 contrebasses=(0,43,.55,0,.25,35),cuivres=(0,61,.52,.2,.3,110),trompette=(0,56,.46,.25,.35,250),cors=(0,60,.5,-.3,.45,110),
 trombones=(0,57,.45,-.1,.28,70),tuba=(0,58,.6,0,.2,40),choeur=(0,52,.55,0,.5,160),guitareG=(0,30,.38,-.85,.1,80),
 guitareD=(0,29,.4,.85,.1,80),guitareS=(0,29,.4,.1,.35,250),guitareN=(0,27,.42,.5,.15,180),guitareA=(0,25,.6,-.3,.2,90),
 basse=(0,38,.6,0,.02,35),bassE=(0,33,.62,0,.02,35),slap=(0,36,.72,0,.05,38),clavinet=(0,7,.4,-.5,.1,200),sax=(0,65,.44,-.2,.25,180),
 siffl=(0,78,.36,.2,.4,400),marimba=(0,12,.55,.35,.25,120),steel=(0,114,.4,-.35,.3,200),orgue=(0,18,.36,-.25,.2,120),
 eglise=(0,19,.6,0,.5,40),accord=(0,21,.5,.3,.2,150),clavecin=(0,6,.6,.15,.25,150),celesta=(0,8,.45,-.3,.4,250),
 flute=(0,73,.55,.1,.4,220),pizz=(0,45,.5,.3,.3,90),cloches=(0,14,.6,-.1,.5,120),clarinette=(0,71,.5,-.2,.3,150),
 rhodes=(0,4,.6,-.2,.3,90),violon=(0,40,.5,.15,.4,200),batterie=(128,25,.6,0,.1,40),kit=(128,0,.72,0,.12,38),
 rock=(128,16,.72,0,.18,38),perc=(128,0,.45,.2,.15,150),taiko=(0,116,.6,0,.35,35),timbales=(0,47,.7,0,.35,35))

def hp(x, f, o=2): return sosfilt(butter(o, f, "hp", fs=SR, output="sos"), x, axis=0)
def lp(x, f, o=2): return sosfilt(butter(o, f, "lp", fs=SR, output="sos"), x, axis=0)
def bp(x, a, b): return sosfilt(butter(2, [a, b], "bp", fs=SR, output="sos"), x, axis=0)

def lire(fichier, voies=1):
    r = subprocess.run(["ffmpeg","-v","error","-i",str(fichier),"-f","f32le","-ac",str(voies),"-ar",str(SR),"-"],capture_output=True,check=True).stdout
    x = np.frombuffer(r, "<f4").astype(float)
    return x if voies == 1 else x.reshape(-1, voies)

_CAT = None
def effet(nom):
    global _CAT
    if _CAT is None:
        _CAT = {x["id"]: x["file"] for x in json.load(open(SFX / "sounds.json"))["sounds"]}
    x = lire(SFX / _CAT[nom], 2)
    return x / np.abs(x).max()

def reel(numero): return lire(ICI / "sources" / f"{numero}.ogg")

def lufs(f):
    r = subprocess.run(["ffmpeg","-nostats","-i",str(f),"-af","ebur128=peak=true","-f","null","-"],capture_output=True,text=True).stderr.split("Summary")[-1].split()
    return float(r[r.index("I:")+1]), float(r[r.index("Peak:")+1])


class Morceau:
    def __init__(s, bpm):
        s.B = 60 / bpm; s.BAR = 4 * s.B
        s.P = {}; s.S = dict(lead=[], sync=[], chant=[], pluck=[]); s.K = []; s.C = []; s.fin = 0

    # ---- écriture
    def n(s, p, at, d, m, v=90): s.P.setdefault(p, []).append((at, d, m, v))
    def kick(s, at, v=1.): s.K.append((at, v))
    def clap(s, at, v=1.): s.C.append((at, v))
    def bat(s, a, kit, pat, g=1.):
        """X fort, x normal, o léger ; une case = une double croche"""
        for m, t in pat.items():
            for i, ch in enumerate(t):
                if ch in "Xxo":
                    v = {"X":122,"x":96,"o":62}[ch] * g
                    if m == "K": s.kick(a+i/16, v/110)
                    elif m == "C": s.clap(a+i/16, v/110)
                    else: s.n(kit, a+i/16, .05, m, int(v))
    def mel(s, p, a, L, tr=0, v=96, leg=.92):
        for b, d, m in L:
            for q in (m if isinstance(m, (list, tuple)) else (m,)):
                if p in s.S: s.S[p].append((a+b/4, d/4*leg, q+tr, v/100))
                else: s.n(p, a+b/4, d/4*leg, q+tr, v)
    def acc(s, p, a, ch, d=1, v=70, tr=0):
        for m in ch:
            if p in s.S: s.S[p].append((a, d*.98, m+tr, v/100))
            else: s.n(p, a, d*.98, m+tr, v)
    def coupe(s, a, kit="rock"): s.n(kit, a, 1, 49, 118); s.n(kit, a, 1, 57, 104)
    def roul(s, a, d, kit="rock", v0=48, v1=118):
        N = int(round(d*16))
        for i in range(N): s.n(kit, a+i/16, .04, 38, int(v0+(v1-v0)*i/max(1, N-1)))
    def toms(s, a, kit="rock"):
        for i, m in enumerate([50,50,48,48,45,45,41,41]): s.n(kit, a+i/32, .05, m, 92+i*3)

    # ---- rendu
    def _instrument(s, p, rep):
        bk, pr, *_ = I[p]
        mid = mido.MidiFile(ticks_per_beat=960); tk = mido.MidiTrack(); mid.tracks.append(tk)
        tk.append(mido.MetaMessage("set_tempo", tempo=int(round(s.B*1e6))))
        ch = 9 if bk == 128 else 0; tk.append(mido.Message("program_change", program=pr, channel=ch))
        rg = np.random.default_rng(len(p)*7); ev = []
        for at, d, m, v in s.P[p]:
            x = max(0, at + (0 if p in ("batterie","basse") else rg.normal(0, .0025))); v = int(np.clip(v+rg.normal(0, 4), 20, 127))
            ev += [(int(x*3840), 1, m, v), (int((x+max(d, .02))*3840), 0, m, 0)]
        ev.sort(key=lambda e: (e[0], e[1])); l = 0
        for x, on, m, v in ev: tk.append(mido.Message("note_on", note=int(m), velocity=v, channel=ch, time=x-l)); l = x
        mid.save(f"{rep}/{p}.mid")
        subprocess.run(["fluidsynth","-ni","-q","-g",".5","-r",str(SR),"-R","0","-C","0","-o","synth.polyphony=512","-F",f"{rep}/{p}.wav",SF,f"{rep}/{p}.mid"],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
        return wavfile.read(f"{rep}/{p}.wav")[1].astype(float)/32768

    def _synthe(s, L, voix, det, coupe, at_, re_, seed):
        o = np.zeros((s.NN, 2), np.float32); rg = np.random.default_rng(seed); memo = {}
        for at, d, m, v in L:
            key = (m, round(d, 3))
            if key not in memo:
                N = int((d*s.BAR+re_)*SR); q = np.arange(N)/SR; y = np.zeros((N, 2), np.float32)
                for z in range(voix):
                    w = (2*((ETA(m)*2**(rg.uniform(-det, det)/1200)*q+rg.random()) % 1)-1).astype(np.float32); pa = z/max(1, voix-1)
                    y[:, 0] += w*np.sqrt(1-pa*.85); y[:, 1] += w*np.sqrt(.15+pa*.85)
                y *= (np.minimum(q/at_, 1)*np.clip((N/SR-q)/re_, 0, 1))[:, None]/np.sqrt(voix)
                y = lp(y, min(coupe, 18000))*.35+lp(y, min(coupe*3, 18000))*np.exp(-q/.09)[:, None]*.65
                memo[key] = y.astype(np.float32)
            s._poser(o, memo[key], at, v)
        return o

    def _poser(s, o, y, at, v):
        i = int(at*s.BAR*SR); j = min(s.NN, i+len(y)); o[i:j] += y[:j-i]*v

    def _tribune(s, L):
        """26 voix d'hommes qui montent vers la note, mêlées à une vraie foule"""
        o = np.zeros((s.NN, 2)); rg = np.random.default_rng(5); memo = {}
        for at, d, m, v in L:
            key = (m, round(d, 3))
            if key not in memo:
                N = int((d*s.BAR+.16)*SR); q = np.arange(N)/SR; y = np.zeros((N, 2))
                for z in range(26):
                    de = rg.uniform(0, .05); f = ETA(m)*2**(rg.normal(0, 22)/1200)*(1-.09*np.exp(-np.maximum(q-de, 0)/.05))*(1+.006*np.sin(2*np.pi*rg.uniform(4.5, 6.2)*q+rg.random()*6))
                    w = (2*((np.cumsum(f)/SR+rg.random()) % 1)-1)*np.clip((q-de)/.05, 0, 1); pa = rg.random(); y[:, 0] += w*np.sqrt(1-pa); y[:, 1] += w*np.sqrt(pa)
                memo[key] = y*np.clip((N/SR-q)/.16, 0, 1)[:, None]/5.
            s._poser(o, memo[key], at, v)
        o = nor(bp(o, 300, 620)+bp(o, 680, 1050)*.8+bp(o, 2200, 3000)*.22+bp(o, 120, 300)*.35, .95)
        fo = np.resize(hp(reel(130568)[int(.5*SR):int(13*SR)], 250), s.NN)
        e = np.sqrt(uniform_filter1d((o**2).mean(1), int(.03*SR))+1e-12)
        return o+np.stack([fo, np.roll(fo, 2300)], 1)/np.sqrt((fo**2).mean())*e[:, None]*.55

    def rendre(s, mesures, sortie, niveau=-15.5, queue=2.6):
        s.NN = int((mesures*s.BAR+queue)*SR); NN = s.NN
        st = {}; mus = np.zeros((NN, 2)); wet = np.zeros((NN, 2)); z0 = np.zeros((NN, 2))
        with tempfile.TemporaryDirectory() as rep:
            for p in s.P:
                y = s._instrument(p, rep)[:NN]; x = np.zeros((NN, 2)); x[:len(y)] = y
                _, _, g, pa, rv, hpf = I[p]; x = hp(x, hpf); a = np.abs(x).max(1) > .004
                x *= .11*g/(np.sqrt((x[a]**2).mean())+1e-9)
                m = x.mean(1, keepdims=True); x = m+(x-m)*1.55 if abs(pa) < .6 else np.repeat(m, 2, 1)
                x *= np.array([np.cos((pa+1)*np.pi/4), np.sin((pa+1)*np.pi/4)])*1.414
                if p in ("guitareG", "guitareD"): x = lp(np.tanh(x*9)*.1, 5200)*g*3.2
                st[p] = x; mus += x; wet += x*rv
        S = s.S
        le = nor(hp(s._synthe(S["lead"],7,16,3800,.004,.09,1),220),.5) if S["lead"] else z0
        sy = nor(hp(s._synthe(S["sync"],7,13,5200,.004,.07,2)+.5*s._synthe([(a,d,m+12,v) for a,d,m,v in S["sync"]],5,13,6500,.004,.07,3),260),.62) if S["sync"] else z0
        pl = nor(hp(s._synthe(S["pluck"],3,8,1500,.002,.16,4),250),.5) if S["pluck"] else z0
        ko = s._tribune(S["chant"]) if S["chant"] else z0
        cl = np.zeros((NN, 2))
        if s.C:
            CP = mains()
            for at, v in s.C: s._poser(cl, CP, at, v*.5)
        q = np.arange(int(.42*SR))/SR
        kk = np.sin(2*np.pi*np.cumsum(47+150*np.exp(-q*42)+55*np.exp(-q*12))/SR)*np.exp(-q*7.5)
        kk += hp(np.random.default_rng(1).standard_normal(len(q)), 2500)*np.exp(-q*420)*.35
        kk = np.tanh(kk*2.)*.62*np.clip((q[-1]-q)/.05, 0, 1); e = 1-.78*np.exp(-q/.085)
        ki = np.zeros(NN); duck = np.ones(NN)
        for at, v in s.K:
            i = int(at*s.BAR*SR); j = min(NN, i+len(kk)); ki[i:j] += kk[:j-i]*v; duck[i:j] = np.minimum(duck[i:j], e[:j-i])
        sub = np.zeros(NN)
        for at, d, m, v in s.P.get("basse", []):
            i = int(at*s.BAR*SR); q = np.arange(int(min(d*s.BAR+.04, .7)*SR))/SR; f = ETA(m); f = f if f > 38 else f*2
            y = (np.sin(2*np.pi*f*q)+.35*np.tanh(3*np.sin(2*np.pi*f*q+.4)))*np.minimum(q/.004, 1)*np.minimum((q[-1]-q)/.03, 1); j = min(NN, i+len(y)); sub[i:j] += y[:j-i]*v/127
        g = lambda k: st.get(k, z0)
        ro = lp(np.tanh(g("basse")*9)*.16, 2600) if "basse" in st else z0
        KT = (g("kit")+g("rock")+g("perc"))
        tons = mus-g("batterie")-g("taiko")-g("basse")-KT+le+sy+pl+ro*1.1+np.tanh(sub*1.3)[:, None]*.17
        wet += sy*.28+le*.2+pl*.3+ko*.45+cl*.3
        dl = int(.75*s.B*SR)
        if S["sync"] or S["pluck"]:
            for z in range(1, 4): tons[dl*z:] += (sy+pl)[:-dl*z][:, ::(-1 if z % 2 else 1)]*.3**z*1.4
        rg = np.random.default_rng(3); L = int(2.4*SR); ir = rg.standard_normal((L, 2))*np.exp(-np.arange(L)/SR*2.8)[:, None]; ir[:int(.018*SR)] = 0; ir = lp(hp(ir, 220), 5200); ir /= np.sqrt((ir**2).sum(0))
        for k in range(2): wet[:, k] = fftconvolve(wet[:, k], ir[:, k])[:NN]
        d = duck[:, None]
        m = KT*.95+tons*d+wet*.7*(.35+.65*d)+g("batterie")+g("taiko")+ko*(.5+.5*d)*1.1+cl*.62+ki[:, None]*.42
        lo = lp(m, 120); m = m-lo+lo.mean(1, keepdims=True)
        m *= .15/(np.sqrt((m**2).mean())+1e-9)
        pk = np.sqrt(np.maximum(sosfilt(butter(1, 9, "lp", fs=SR, output="sos"), (m**2).mean(1)), 1e-9)); m *= (np.minimum(1, (.17/pk)**.4))[:, None]
        m = np.tanh(m*.85)/.85
        r = int(1.2*SR); m[-r:] *= np.linspace(1, 0, r)[:, None]**1.5
        tmp = str(sortie)+".brut.wav"; wavfile.write(tmp, SR, (np.clip(m, -1, 1)*32767).astype("<i2"))
        G = niveau-lufs(tmp)[0]
        subprocess.run(["ffmpeg","-y","-v","error","-i",tmp,"-af",f"bass=g=-1.5:f=80,equalizer=f=3200:t=q:w=.8:g=2,volume={G}dB,alimiter=limit=0.86:attack=3:release=60:level=0","-ar",str(SR),str(sortie)],check=True)
        os.remove(tmp)
        return NN/SR


def nor(x, g): return x/(np.sqrt((x[np.abs(x).max(1) > .01]**2).mean())+1e-9)*.11*g

_MAINS = None
def mains():
    """quarante vraies paires de mains, légèrement décalées"""
    global _MAINS
    if _MAINS is None:
        CP = np.zeros((int(.5*SR), 2)); rg = np.random.default_rng(8); SM = [effet(i).mean(1) for i in ("click-clap-firm","click-clap-medium","click-clap-soft")]
        for z in range(40):
            x = SM[z % 3]; x = x/np.abs(x).max(); x = np.interp(np.arange(0, len(x)-1, rg.uniform(.82, 1.2)), np.arange(len(x)), x)
            i = int(abs(rg.normal(0, .011))*SR); pa = rg.random(); x = x[:len(CP)-i]; g = rg.uniform(.5, 1)
            CP[i:i+len(x), 0] += x*g*np.sqrt(1-pa); CP[i:i+len(x), 1] += x*g*np.sqrt(pa)
        CP = hp(CP, 350); _MAINS = CP/np.abs(CP).max()
    return _MAINS
