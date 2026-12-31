"""PSG 2026 — assemble l'intro + tes vidéos du PSG + fondus + textes + musique.

  python montage.py                          -> version avec bruitages seuls
  python montage.py --musique ma_musique.mp3 [--debut-musique 12.5]

Mets tes vidéos dans clips/ : le nom commence par le numéro de l'emplacement
(09.mp4, 09_marquinhos.mp4...). Plusieurs vidéos pour un même numéro = coupées à la suite.
Pour partir d'un instant précis : 09_marquinhos@42.5.mp4 démarre à 42,5 s.
Chaque partie est un mini-edit « smooth reverse » en 3 temps, dans l'ordre des noms :
  10_1_but.mp4 (il marque), 10_2_trophee.mp4 (ils le lèvent), 10_3_ensemble.mp4 (tous ensemble).
Emplacement sans vidéo = fond animé provisoire."""
import argparse, json, re, subprocess, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ICI = Path(__file__).resolve().parent; FPS, W, H, XF = 30, 1920, 1080, .6
# numéro, durée en mesures de 4 temps, jour de l'année 2026, date affichée, titre, sous-titre, étoile gagnée (0 = aucune)
PLANS = [
    ("01",  3,   8, "8 JANVIER",         "PSG – OM",                "Ramos égalise à la 90e+4", 0),
    ("02",  6,   8, "TROPHÉE N°1",       "TROPHÉE DES CHAMPIONS",   "2-2 · 4-1 aux tirs au but", 1),
    ("03",  5,  39, "8 FÉVRIER",         "PSG 5-0 OM",              "Le Classique à sens unique", 0),
    ("04",  4,  72, "MARS",              "CHELSEA BALAYÉ",          "5-2 · 3-0", 0),
    ("05",  4, 104, "14 AVRIL",          "ANFIELD SE TAIT",         "Liverpool 0-2 PSG · doublé de Dembélé", 0),
    ("06",  6, 118, "28 AVRIL",          "PSG 5-4 BAYERN",          "Demi-finale de folie", 0),
    ("07",  3, 126, "6 MAI · MUNICH",    "EN FINALE",               "Bayern 1-1 PSG", 0),
    ("08",  7, 133, "TROPHÉE N°2",       "CHAMPIONS DE FRANCE",     "13 mai · 14e titre", 2),
    ("09",  6, 150, "30 MAI · BUDAPEST", "PSG – ARSENAL",           "1-1 · 4-3 aux tirs au but", 0),
    ("10", 11, 150, "TROPHÉE N°3",       "CHAMPIONS D’EUROPE",      "Deux fois de suite", 3),
    ("11",  7, 151, "",                  "PARIS EN FÊTE",           "", 0),
    ("12",  6, 224, "TROPHÉE N°4",       "SUPERCOUPE D’EUROPE",     "12 août · PSG 2-1 Aston Villa", 4),
    ("13",  4, 287, "OCTOBRE",           "MAN CITY 2-4 PSG",        "", 0),
    ("14",  4, 293, "20 OCTOBRE",        "PSG 4-2 BARÇA",           "", 0),
    ("15",  7, 350, "TROPHÉE N°5",       "COUPE INTERCONTINENTALE", "16 décembre · PSG 2-0 Sundowns", 5),
    ("16",  8, 358, "",                  "TOUS ENSEMBLE",           "", 0),
    ("17",  6, 365, "",                  "5 TROPHÉES. UNE ANNÉE.",  "2027, à nous.", 0),
]
BPM = 140; MESURE = 240/BPM                              # toutes les coupes tombent sur la musique
REVERSE = {p[0] for p in PLANS}      # toutes les parties sont montées en « smooth reverse »
def sh(*a): subprocess.run(['ffmpeg', '-v', 'error', '-y', *map(str, a)], check=True)
def probe(f, e, *a): return subprocess.run(['ffprobe', '-v', 'error', *a, '-show_entries', e, '-of', 'csv=p=0', str(f)], capture_output=True, text=True).stdout.strip()
def police(t, poids):
    n = subprocess.run(['fc-match', '-f', '%{file}|%{index}', f'Inter Display:style={poids}'], capture_output=True, text=True).stdout.split('|')
    f = ImageFont.truetype(n[0], t)
    try: f.set_variation_by_name(poids)
    except Exception: pass
    return f
OR, BLANC = (246, 200, 96), (255, 255, 255)
def xj(j): return round(60+1800*(j-1)/364)       # jour de l'année -> position sur la frise
def ecrire(d, x, y, t, f, c, esp=0):
    for k in t: d.text((x, y), k, font=f, fill=c); x += f.getlength(k)+esp
    return x
def ombre(im, r, k):
    o = im.split()[3].filter(ImageFilter.GaussianBlur(r)).point(lambda v: min(255, int(v*k)))
    b = Image.merge('RGBA', [Image.new('L', im.size)]*3+[o]); b.alpha_composite(im); return b
def titre(p, T, final):
    """Trois calques animés séparément : date, titre, sous-titre."""
    n, _, _, date, tit, sous, tr = p; out = []
    for s, t, w, c, sp, y in ((date, 32, 'Bold', OR if tr else (214, 224, 246), 8, 742), (tit, 150 if final else 132, 'Black', BLANC, -4, 430 if final else 782), (sous, 40, 'Medium', (228, 234, 247), 0, 620 if final else 934)):
        im = Image.new('RGBA', (W, H)); d = ImageDraw.Draw(im)
        if s:
            f = police(t, w)
            while sum(f.getlength(k)+sp for k in s) > W-150: t -= 4; f = police(t, w)
            x = (W-sum(f.getlength(k)+sp for k in s))/2 if final else 60
            if s == date and not final:
                d.rounded_rectangle((60, y+3, 66, y+35), 3, fill=OR if tr else (218, 24, 48)); x = 86
            ecrire(d, x, y, s, f, c, sp)
        q = T/f'{n}_t{len(out)}.png'; ombre(im, 14, 1.0).save(q); out.append(q)
    return out
def frise(T):
    """Frise de l'année : ligne + mois (fixe), traînée lumineuse (glisse), étoiles (une image par total)."""
    im = Image.new('RGBA', (W, H)); g = np.zeros((H, W, 4), 'u1'); y = np.linspace(0, 1, H); g[..., 3] = (np.clip((y-.55)/.45, 0, 1)**1.3*190+np.clip((.12-y)/.12, 0, 1)*70)[:, None]; im = Image.fromarray(g)
    c = Image.new('RGBA', (W, H)); d = ImageDraw.Draw(c); d.line((60, 1020, 1860, 1020), fill=(255, 255, 255, 80), width=3); f = police(19, 'SemiBold'); deb = [1, 32, 60, 91, 121, 152, 182, 213, 244, 274, 305, 335]
    for m, j in zip(('JAN', 'FÉV', 'MAR', 'AVR', 'MAI', 'JUIN', 'JUIL', 'AOÛT', 'SEPT', 'OCT', 'NOV', 'DÉC'), deb):
        x = xj(j); d.line((x, 1013, x, 1027), fill=(255, 255, 255, 130), width=2); ecrire(d, x+8, 1033, m, f, (235, 240, 250, 165), 2)
    im.alpha_composite(c); im.save(T/'frise.png')
    t = Image.new('RGBA', (W+80, 80)); d = ImageDraw.Draw(t); d.line((0, 40, W, 40), fill=(226, 28, 52, 255), width=5); d.ellipse((W-9, 31, W+9, 49), fill=BLANC)
    h = t.filter(ImageFilter.GaussianBlur(9)); h.alpha_composite(t); h.save(T/'trait.png')
    for k in range(6):
        e = Image.new('RGBA', (W*2, H*2)); d = ImageDraw.Draw(e)
        for i in range(5):
            cx, cy = (1660+i*46)*2, 72*2; P = [(cx+r*np.sin(a), cy-r*np.cos(a)) for q in range(10) for r, a in [((36, 15)[q % 2], q*np.pi/5)]]
            d.polygon(P, fill=OR+(255,)) if i < k else d.line(P+P[:2], fill=(255, 255, 255, 120), width=3)
        e = e.resize((W, H), Image.LANCZOS); h = e.filter(ImageFilter.GaussianBlur(12)) if k else e; h.alpha_composite(e); h.save(T/f'et{k}.png')
def fond(out, dur, tr, graine):
    """Fond provisoire : lumières de stade floues, confettis dorés sur les trophées."""
    import cv2
    w, h = 960, 540; r = np.random.default_rng(graine); n = 46
    x, y, v, ra, ph = r.uniform(0, w, n), r.uniform(0, h*.7, n), r.uniform(-9, 9, n), r.uniform(12, 44, n), r.uniform(0, 6, n)
    C = np.float32([[.9, .28, .10], [.55, .16, .05], [.20, .10, .85], [1, .9, .8]])[r.choice(4, n, p=[.4, .25, .22, .13])]
    m = 150 if tr else 0; cx, cy, cv, cp = r.uniform(0, w, m), r.uniform(-h, h, m), r.uniform(60, 150, m), r.uniform(0, 6, m)
    ff = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'bgr24', '-s', f'{w}x{h}', '-r', str(FPS), '-i', '-', '-vf', f'scale={W}:{H}:flags=bicubic', '-c:v', 'libx264', '-crf', '15', '-preset', 'veryfast', '-pix_fmt', 'yuv420p', str(out)], stdin=subprocess.PIPE)
    base = np.linspace(.03, .10, h)[:, None, None]*np.float32([1, .35, .15])
    for i in range(int(dur*FPS)+3):
        t = i/FPS; im = np.zeros((h, w, 3), 'f4')+base
        for k in range(n):
            l = np.zeros((h, w), 'f4') if False else None
            a = .16*(.6+.4*np.sin(ph[k]+t*1.3)); X, Y, R = int(x[k]+v[k]*t), int(y[k]), int(ra[k])
            x0, x1, y0, y1 = max(0, X-R-2), min(w, X+R+2), max(0, Y-R-2), min(h, Y+R+2)
            if x1 <= x0: continue
            q = np.zeros((y1-y0, x1-x0), 'f4'); cv2.circle(q, (X-x0, Y-y0), R, 1., -1, cv2.LINE_AA); im[y0:y1, x0:x1] += q[..., None]*C[k]*a
        im = cv2.GaussianBlur(im, (0, 0), 1.4)
        for k in range(m):
            Y = (cy[k]+cv[k]*t) % (h+40)-20; X = cx[k]+14*np.sin(cp[k]+t*2); s = 2+cv[k]/50
            cv2.ellipse(im, (int(X), int(Y)), (int(s+1), max(1, int(s*abs(np.sin(cp[k]+t*5))))), float(cp[k]*57+t*140), 0, 360, (.30, .68, .95) if k % 3 else (.9, .9, .9), -1, cv2.LINE_AA)
        ff.stdin.write((np.clip(im, 0, 1)*255).astype('u1').tobytes())
    ff.stdin.close(); ff.wait()
def clip(f, dur, out, deb=None):
    """Met une vidéo au format 16:9 (verticale : fond flouté), étalonnée, à la durée voulue."""
    m = re.search(r'@([\d.]+?)$', f.stem); deb = deb if deb is not None else float(m[1]) if m else 0
    w, h = map(int, probe(f, 'stream=width,height', '-select_streams', 'v:0').split('\n')[0].split(',')[:2])
    g = ('eq=contrast=1.12:saturation=.98:brightness=-.02,colorbalance=rs=-.03:bs=.09:bm=.03:rh=.04:bh=-.02,' if 'bibliotheque' in str(f) else 'eq=contrast=1.06:saturation=1.10,')+'unsharp=5:5:.35,vignette=PI/6'
    if w/h > 1.5: v = f'[0:v]scale={W}:{H}:force_original_aspect_ratio=increase:flags=lanczos,crop={W}:{H},{g}'
    else: v = f'[0:v]split[a][b];[a]scale={W}:{H}:force_original_aspect_ratio=increase,crop={W}:{H},gblur=40,eq=brightness=-.18[a];[b]scale={W}:{H}:force_original_aspect_ratio=decrease:flags=lanczos[b];[a][b]overlay=(W-w)/2:(H-h)/2,{g}'
    son = bool(probe(f, 'stream=index', '-select_streams', 'a:0')); e = [] if son else ['-f', 'lavfi', '-i', 'anullsrc=r=48000:cl=stereo']
    v += f',fps={FPS},setsar=1,tpad=stop_mode=clone:stop_duration={dur},trim=0:{dur},setpts=PTS-STARTPTS,format=yuv420p[v];[{0 if son else 1}:a]aresample=48000,aformat=channel_layouts=stereo,apad,atrim=0:{dur},asetpts=PTS-STARTPTS[a]'
    sh('-ss', deb, '-i', f, *e, '-filter_complex', v, '-map', '[v]', '-map', '[a]', '-c:v', 'libx264', '-crf', 15, '-preset', 'veryfast', '-c:a', 'pcm_s16le', '-t', dur, out)
def ease(x): return x*x*(3-2*x)
def reverse(f, dur, out, deb=None):
    """« Smooth reverse » : avance puis retour arrière en continu, zoom et flou de mouvement, sans image figée."""
    import cv2
    n = max(1, round(dur/MESURE)); cyc = dur/n; P, G = 1.3, .45; plat = T_(out, '_plat.mov'); clip(f, round((n-1)*G+P+.2, 3), plat, deb)
    cap = cv2.VideoCapture(str(plat)); fr = []
    while True:
        ok, x = cap.read()
        if not ok: break
        fr.append(x)
    def lire(p):
        p = min(max(p*FPS, 0), len(fr)-1.001); i = int(p); a = p-i
        return cv2.addWeighted(fr[i], 1-a, fr[i+1], a, 0) if a > .02 else fr[i]
    def etat(t):                                  # temps de sortie -> (instant source, zoom)
        # jamais d'arrêt : avance, demi-tour net, retour arrière complet ; la relance tombe sur le temps fort
        t = min(max(t, 0), dur-1e-4); k = int(t/cyc); u = (t-k*cyc)/cyc; A = .52; fin = G if k < n-1 else 0
        if u < A: e = 1-(1-u/A)**1.35; return k*G+P*e, 1+.14*e
        e = ((u-A)/(1-A))**1.35; return k*G+P-(P-fin)*e, 1.14-.14*e
    ff = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'bgr24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-', '-i', str(plat), '-map', '0:v', '-map', '1:a', '-af', f'apad,atrim=0:{dur}', '-c:v', 'libx264', '-crf', '15', '-preset', 'veryfast', '-pix_fmt', 'yuv420p', '-c:a', 'pcm_s16le', '-t', str(dur), str(out)], stdin=subprocess.PIPE)
    for i in range(round(dur*FPS)):
        t = i/FPS; (p0, z0), (p1, z1) = etat(t), etat(t+.6/FPS); K = min(8, 1+int(abs(p1-p0)*FPS*1.5+abs(z1-z0)*60)); acc = np.zeros((H, W, 3), 'f4')
        for j in range(K):
            p, z = etat(t+.6*j/K/FPS); acc += cv2.warpAffine(lire(p), np.float32([[z, 0, W/2*(1-z)], [0, z, H*.45*(1-z)]]), (W, H), borderMode=cv2.BORDER_REPLICATE)
        ff.stdin.write((acc/K).clip(0, 255).astype('u1').tobytes())
    ff.stdin.close(); ff.wait()
def T_(p, s): return p.with_name(p.stem+s)
def main():
    a = argparse.ArgumentParser(); a.add_argument('--musique'); a.add_argument('--debut-musique', type=float, default=0)
    a.add_argument('--ambiance', type=float, default=.35, help='volume du son des vidéos (0 à 1)'); a.add_argument('--plans', help='ne monter que ces numéros, ex. 10,12 (essai rapide)'); a.add_argument('--sans-reverse', action='store_true', help='désactive l\'effet smooth reverse sur les trophées'); a.add_argument('--sortie', default=str(ICI/'PSG_2026_LE_FILM.mp4')); a.add_argument('--sans-stock', action='store_true'); a.add_argument('--cache', help='dossier où garder les parties déjà rendues'); a = a.parse_args(); sel = json.loads((ICI/'selection.json').read_text())
    T = Path(a.cache or tempfile.mkdtemp()); T.mkdir(parents=True, exist_ok=True); segs = []; manque = []; frise(T)
    fichiers = sorted(f for f in (ICI/'clips').glob('*') if f.suffix.lower() in ('.mp4', '.mov', '.mkv', '.webm', '.m4v'))
    def plan(ip):
        i, p = ip
        n, tr = p[0], p[6]; _j = sum(q[1] for q in PLANS[:i]); dur = round((round((_j+p[1])*MESURE*FPS)-round(_j*MESURE*FPS))/FPS+XF, 4); fs = [f for f in fichiers if re.match(n+r'(?!\d)', f.stem)]; brut = T/f'{n}_b.mov'
        if a.cache and (T/f'{n}.mov').exists(): return T/f'{n}.mov', dur
        j0 = sum(q[1] for q in PLANS[:i]); fr = lambda m: round(m*MESURE*FPS)/FPS
        if not fs and n in sel and not a.sans_stock and all(any((ICI/'bibliotheque').glob(f'*/{x.split("@")[0]}_*.mp4')) for x in sel[n].split()):
            m = j0
            for j, x in enumerate(sel[n].split()):
                f, d = re.match(r'(\w+)@([\d.]+)', x).groups(); k = int(x.split('*')[1]); dd = fr(m+k)-fr(m)+(XF if m+k == j0+p[1] else 0); m += k
                (clip if a.sans_reverse else reverse)(next((ICI/'bibliotheque').glob(f'*/{f}_*.mp4')), round(dd, 4), T/f'{n}_{j}.mov', float(d))
            (T/f'{n}.txt').write_text(''.join(f"file '{T}/{n}_{y}.mov'\n" for y in range(j+1))); sh('-f', 'concat', '-safe', 0, '-i', T/f'{n}.txt', '-c', 'copy', brut); fs = [Path('bibliothèque')]
        elif fs:
            for j, f in enumerate(fs): (reverse if n in REVERSE and not a.sans_reverse else clip)(f, round(dur/len(fs), 3), T/f'{n}_{j}.mov')
            (T/f'{n}.txt').write_text(''.join(f"file '{T}/{n}_{j}.mov'\n" for j in range(len(fs)))); sh('-f', 'concat', '-safe', 0, '-i', T/f'{n}.txt', '-c', 'copy', brut)
        else:
            # maquette : 3 temps par partie (il marque / le trophée / tous ensemble), chacun en reverse
            manque.append(n); k = max(2, min(3, round(dur/3))); d3 = round(dur/k, 3)
            for j in range(k):
                fond(T/f'{n}_f{j}.mp4', d3+.3, tr or i > 14, i*7+j); (clip if a.sans_reverse else reverse)(T/f'{n}_f{j}.mp4', d3, T/f'{n}_{j}.mov')
            (T/f'{n}.txt').write_text(''.join(f"file '{T}/{n}_{j}.mov'\n" for j in range(k))); sh('-f', 'concat', '-safe', 0, '-i', T/f'{n}.txt', '-c', 'copy', brut)
        o = T/f'{n}.mov'; final = n == PLANS[-1][0]; c = titre(p, T, final); x0 = xj(PLANS[i-1][2]) if i else 60; x1 = xj(p[2])
        k0 = max([q[6] for q in PLANS[:i]]+[0]); k1 = max(k0, tr); fin = dur-1.3 if final else min(dur-1.2, 6.2)
        E = lambda t0, d: f'pow(1-min(1,max(0,(t-{t0})/{d})),4)'          # décélération
        im = lambda q: ['-loop', 1, '-framerate', FPS, '-t', dur, '-i', q]
        fl = lambda k, t0: f"[{k}:v]format=rgba,fade=in:st={t0}:d=0.35:alpha=1,fade=out:st={fin:.3f}:d=0.6:alpha=1[l{k}]"
        g = ';'.join([fl(2, .45), fl(3, .55), fl(4, .8), f'[6:v]format=rgba,fade=out:st=1.1:d=0.25:alpha=1[e0]', '[7:v]format=rgba,fade=in:st=1.0:d=0.3:alpha=1[e1]',
            f"[0:v][1:v]overlay=0:0[a0]", f"[a0][5:v]overlay=x='{x1-W}-{x1-x0}*{E(.3, 1.6)}':y=980:eval=frame[a1]", '[a1][e0]overlay=0:0[a2]', '[a2][e1]overlay=0:0[a3]',
            f"[a3][l2]overlay=x='-70*{E(.45, .8)}':y=0:eval=frame[a4]", f"[a4][l3]overlay=x='-160*{E(.55, .9)}':y=0:eval=frame[a5]", f"[a5][l4]overlay=x='-90*{E(.8, .9)}':y=0:eval=frame,fps={FPS},settb=1/{FPS},format=yuv420p[v]"])
        sh('-i', brut, *im(T/'frise.png'), *im(c[0]), *im(c[1]), *im(c[2]), *im(T/'trait.png'), *im(T/f'et{k0}.png'), *im(T/f'et{k1}.png'), '-i', ICI/'sons/whoosh.mp3', '-i', ICI/('sons/stade_joie.mp3' if tr or final else 'sons/foule_victoire.mp3'), '-filter_complex', g+f";[0:a]volume={a.ambiance}[s0];[8:a]aresample=48000,aformat=channel_layouts=stereo,volume=0.42,apad=whole_len={round(2*MESURE*48000)},aloop=loop=-1:size={round(2*MESURE*48000)},adelay={int(MESURE*350)}:all=1,atrim=0:{dur}[s1];[9:a]aresample=48000,aformat=channel_layouts=stereo,volume={0.55 if tr or final else 0.22},afade=in:d=0.5,afade=out:st={min(dur, 9)-1.5:.3f}:d=1.5[s2];[s0][s1][s2]amix=inputs=3:duration=first:normalize=0[a]", '-map', '[v]', '-map', '[a]', '-c:v', 'libx264', '-crf', 15, '-preset', 'veryfast', '-c:a', 'pcm_s16le', '-ar', 48000, '-t', dur, o)
        print(n, p[4], '->', ', '.join(f.name for f in fs) or 'fond provisoire', flush=True); return o, dur
    with ThreadPoolExecutor(3) as ex: segs = list(ex.map(plan, [(i, p) for i, p in enumerate(PLANS) if not a.plans or p[0] in a.plans.split(',')]))
    manque.sort()
    intro = ICI/'intro.mp4'; di = float(probe(intro, 'format=duration')); L = [(intro, di)]+segs
    cmd, g = [], []; 
    for f, _ in L: cmd += ['-i', f]
    v, s, t = '[0:v]', '[0:a]', di
    g.append(f'[0:a]aresample=48000,aformat=channel_layouts=stereo[s0]'); s = '[s0]'
    for i, (_, d) in enumerate(L[1:], 1):
        q = [p for p in PLANS if not a.plans or p[0] in a.plans.split(',')][i-1]
        # transitions variées ; fondu par le blanc quand un trophée est soulevé
        tr = 'fadewhite' if q[6] else ('smoothdown', 'smoothleft', 'fade', 'smoothup', 'circleopen', 'smoothright')[i % 6] if i > 1 else 'fade'
        g.append(f'[{i}:a]anull[b{i}]'); g.append(f'{v}[{i}:v]xfade=transition={tr}:duration={XF}:offset={t-XF:.3f}[v{i}]'); g.append(f'{s}[b{i}]acrossfade=d={XF}[s{i}]'); v, s = f'[v{i}]', f'[s{i}]'; t += d-XF
    g.append(f'{v}fade=out:st={t-1.6:.3f}:d=1.5,format=yuv420p[V]')
    if a.musique:
        cmd += ['-ss', a.debut_musique, '-i', a.musique]
        g.append(f'[{len(L)}:a]aresample=48000,aformat=channel_layouts=stereo,loudnorm=I=-15:TP=-1.5,aresample=48000,adelay={int((di-.6)*1000)}:all=1,afade=in:st={di-.6:.3f}:d=0.5,afade=out:st={t-3:.3f}:d=2.9[m];{s}[m]amix=inputs=2:duration=first:normalize=0,alimiter=limit=.95[A]')
    else: g.append(f'{s}afade=out:st={t-2:.3f}:d=1.9[A]')
    sh(*cmd, '-filter_complex', ';'.join(g), '-map', '[V]', '-map', '[A]', '-c:v', 'libx264', '-crf', 21, '-preset', 'veryfast', '-c:a', 'aac', '-b:a', '256k', '-movflags', '+faststart', '-t', f'{t:.3f}', a.sortie)
    print(f'{a.sortie} — {t:.1f} s — emplacements sans vidéo : {", ".join(manque) or "aucun"}')
if __name__ == '__main__': main()
