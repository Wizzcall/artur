"""
SHORT GTA 6 — « J'AI ESSAYÉ DE VIVRE NORMALEMENT À VICE CITY »
9:16 · 1080×1920 · 30 i/s · ~37,7 s

Uniquement des clips GTA 6 déjà existants du créateur :
  --long : GTA6_VIDEO_FINALE_SANS_VOIX.mp4 (vue aérienne, clips officiels Jason / Lucia / Raul…)
  --dyn  : short_dynamique.mp4           (gameplay : Jason chez lui, évier, porte)
Voix off : Kokoro (voix ff_siwis, voix de travail) — remplaçable par la voix du créateur
(mêmes noms de fichiers l1.wav … l6.wav dans --tts). Musique et bruitages : 100 % synthétisés
ici (aucun droit d'auteur).

USAGE
  python short.py --long … --dyn … --tts dossier_voix [--out fichier.mp4]
"""

import argparse, os, subprocess, tempfile, wave
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H, FPS, SR = 1080, 1920, 30, 44100
OUT = "WIZZCALL_GTA6_JOURNEE_NORMALE.mp4"
END = 37.0
FONT_BLACK = "/usr/share/fonts/opentype/inter/Inter-Black.otf"
FONT_XB = "/usr/share/fonts/opentype/inter/Inter-ExtraBold.otf"
YELLOW = (255, 212, 0)
CARD = (530, 110, 860, 860)

# ══════════════════════════════════════════════════════════════════════════════
#  MONTAGE : (début, fin, source, début source, vitesse, cadrage, effet)
#  cadrage : ("full", cx) recadrage 9:16 d'une image 16:9 · ("card", cx) carte vidéo centrale
#            ("wide", y0) panneau central propre de la version 16:9 · ("dyn", zoom, cx, cy)
# ══════════════════════════════════════════════════════════════════════════════
SHOTS = [
    # SCÈNE 1 — LE CALME
    (0.00,  2.30, "long", 174.40, 1.0, ("full", 0.70), "push"),     # Leonida vue du ciel
    (2.30,  4.80, "dyn",  20.80,  1.0, ("dyn", 1.0, .5, .5), None),   # Jason se retourne, prêt à sortir
    # SCÈNE 2 — TOUT VA BIEN
    (4.80,  6.10, "long", 87.00,  1.0, ("full", 0.45), "push"),      # Jason & Lucia, palmiers au couchant
    (6.10,  7.30, "long", 363.00, 1.0, ("full", 0.62), "push"),      # la voiture, les palmiers
    (7.30,  8.80, "long", 182.40, 1.0, ("full", 0.50), "push"),      # balade en bateau, Vice City
    (8.80, 10.20, "long", 184.70, 1.0, ("full", 0.50), "push"),      # la Cheetah, tranquille
    # SCÈNE 3 — PREMIÈRE ERREUR
    (10.20, 10.50, "freeze", 0,   0,   None, "scratch"),              # arrêt sur image (scratch)
    (10.50, 13.40, "long", 306.40, 1.0, ("full", 0.58), "oops"),      # Jason braque la supérette
    (13.40, 15.00, "long", 225.00, 1.0, ("full", 0.62), None),        # Lucia, arme à la portière
    (15.00, 16.00, "long", 279.40, 1.0, ("full", 0.50), "push"),      # Vice City de nuit, Lucia au cocktail
    (16.00, 17.00, "long", 186.30, 1.0, ("full", 0.50), "push"),      # la boîte de nuit
    # SCÈNE 4 — ÇA DÉGÉNÈRE (coupes de plus en plus rapides)
    (17.00, 18.30, "long", 231.10, 1.0, ("full", 0.55), "shake"),     # braquage de la station-service
    (18.30, 19.30, "long", 311.40, 1.0, ("card", 0.50), "shake"),     # Raul ouvre le feu
    (19.30, 20.20, "long", 102.30, 1.0, ("full", 0.50), "push"),      # le regard de Jason
    (20.20, 21.10, "long", 286.40, 1.0, ("full", 0.50), "push"),      # les bikers débarquent
    (21.10, 21.90, "long", 328.00, 1.0, ("card", 0.55), "shake"),     # la boîte de nuit dégénère
    (21.90, 22.70, "long", 161.80, 1.0, ("full", 0.66), "push"),      # Jason sort l'arme
    (22.70, 23.50, "long", 408.00, 1.0, ("card", 0.50), None),        # Dre'Quan
    (23.50, 24.40, "long", 451.70, 1.0, ("full", 0.50), "shake"),     # le duo, armes au poing
    (24.40, 25.60, "long", 205.80, 1.0, ("full", 0.50), "shake"),     # Lucia & Jason, ça chauffe
    # SCÈNE 5 — LE CHAOS FINAL
    (25.60, 26.70, "long", 312.40, 1.0, ("card", 0.50), "shake"),     # fusillade dans la rue
    (26.70, 28.60, "long", 309.30, 0.7, ("full", 0.78), "push"),      # « JE NE SORS PLUS… »
    (28.60, 29.40, "long", 313.50, 0.6, ("card", 0.50), "shake"),     # Raul épaule
    (29.40, 33.60, "long", 314.00, 0.25, ("card", 0.50), "boom"),     # rafale dans la fumée, ralenti
    # SCÈNE 6 — LA CHUTE
    (33.60, END,   "dyn",  1.00,  1.0, ("dyn", 1.25, .42, .40), "push"),  # retour à la maison : l'évier
]

# ── Voix off : (fichier, départ dans le Short, morceaux de sous-titres) — *mot* = surligné ──
VO = [
    ("l1", 0.25,  ["Aujourd'hui,", "j'ai décidé de vivre", "une journée", "parfaitement *NORMALE*", "dans *GTA 6.*"]),
    ("l2", 5.00,  ["Pas d'embrouilles,", "pas de *POLICE,*", "pas de *PROBLÈMES…*", "juste *PROFITER*", "de la ville."]),
    ("l3", 10.55, ["Bon…", "je crois que", "j'ai fait une", "*PETITE ERREUR.*"]),
    ("l4", 17.10, ["Et *ÉVIDEMMENT,*", "ça ne pouvait pas", "s'arrêter là…"]),
    ("l5", 20.40, ["*VICE CITY,*", "vous êtes vraiment", "*INCAPABLES*", "de me laisser", "*TRANQUILLE.*"]),
    ("l6", 26.75, ["BON.", "C'EST *TERMINÉ.*", "JE NE SORS PLUS", "DE *CHEZ MOI.*"]),
]
TOP_TEXT = (0.30, 4.60, "UNE JOURNÉE NORMALE À VICE CITY")
FINAL_TEXT_AT = 34.40
BOOM_AT = 29.40


# ══════════════════════════════════════════════════════════════════════════════
#  SOURCES
# ══════════════════════════════════════════════════════════════════════════════

def extract(path, start, n, crop, tmp, tag):
    kind = crop[0] if crop else None
    if kind == "full":
        cw = 606; x = int(np.clip(crop[1] * 1920 - cw / 2, 0, 1920 - cw))
        vf = f"crop={cw}:1080:{x}:0,scale={W}:{H}:flags=lanczos,unsharp=5:5:0.5"
    elif kind == "card":
        x0, y0, cw0, ch = CARD; cw = 484
        x = int(np.clip(x0 + crop[1] * cw0 - cw / 2, x0, x0 + cw0 - cw))
        vf = f"crop={cw}:{ch}:{x}:{y0},scale={W}:{H}:flags=lanczos,unsharp=5:5:0.7"
    elif kind == "wide":     # panneau central de la version 16:9, à droite des incrustations
        vf = f"crop=454:807:810:{crop[1]},scale={W}:{H}:flags=lanczos,unsharp=7:7:0.9"
    else:                    # ("dyn", zoom, cx, cy) — vidéo déjà verticale
        z, cx, cy = crop[1], crop[2], crop[3]
        cw, ch = int(W / z) // 2 * 2, int(H / z) // 2 * 2
        x, y = int(np.clip(cx * W - cw / 2, 0, W - cw)), int(np.clip(cy * H - ch / 2, 0, H - ch))
        vf = f"crop={cw}:{ch}:{x}:{y},scale={W}:{H}:flags=lanczos"
    out = f"{tmp}/{tag}.rgb"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", f"{start}", "-i", path, "-frames:v", str(n),
                    "-vf", f"fps={FPS},{vf}", "-f", "rawvideo", "-pix_fmt", "rgb24", out], check=True)
    got = os.path.getsize(out) // (W * H * 3)
    return np.memmap(out, np.uint8, "r", shape=(got, H, W, 3))

def at(mm, pos):
    a = int(np.clip(int(pos), 0, len(mm) - 1)); b = min(a + 1, len(mm) - 1); w = pos - int(pos)
    return mm[a].astype(np.float32) * (1 - w) + mm[b].astype(np.float32) * w


# ══════════════════════════════════════════════════════════════════════════════
#  IMAGE
# ══════════════════════════════════════════════════════════════════════════════

def grade(f):
    lum = f.mean(axis=2, keepdims=True)
    f = lum + (f - lum) * 1.06
    x = np.clip(f / 255.0, 0, 1)
    return 255.0 * (x + 0.10 * x * (1 - x) * (2 * x - 1) * 2)

def zoom(f, s, cx=0.5, cy=0.5):
    if abs(s - 1) < 1e-3:
        return f
    img = Image.fromarray(np.clip(f, 0, 255).astype(np.uint8))
    w, h = int(W * s), int(H * s)
    z = img.resize((w, h), Image.BICUBIC)
    x0 = int(np.clip(cx * w - W / 2, 0, w - W)); y0 = int(np.clip(cy * h - H / 2, 0, h - H))
    return np.asarray(z.crop((x0, y0, x0 + W, y0 + H)), np.float32)

def shake(f, k, amp):
    if amp < 1:
        return f
    r = np.random.default_rng(k); dx, dy = r.integers(-amp, amp + 1, 2)
    return np.roll(np.roll(f, int(dy), 0), int(dx), 1)

def font(p, s):
    return ImageFont.truetype(p, s)

def draw_words(draw, x, y, tokens, fnt, stroke):
    """tokens = [(texte, surligné)] dessinés sur une ligne à partir de x."""
    for t, hl in tokens:
        draw.text((x, y), t, font=fnt, fill=YELLOW if hl else (255, 255, 255),
                  stroke_width=stroke, stroke_fill=(0, 0, 0), anchor="ls")
        x += fnt.getlength(t + " ")

def subtitle_layer(text, scale):
    """Sous-titre : majuscules, contour noir épais, mots-clés en jaune, apparition « pop »."""
    fnt = font(FONT_BLACK, int(76 * scale))
    toks = []
    for w in text.split():
        hl = w.startswith("*") or w.endswith("*") or w.endswith("*,") or w.endswith("*.")
        toks.append((w.replace("*", "").upper(), hl))
    # surlignage : un mot entre *…* sur plusieurs mots
    inside = False; fixed = []
    for (t, _), raw in zip(toks, text.split()):
        if raw.startswith("*"):
            inside = True
        fixed.append((t, inside))
        if raw.rstrip(".,…").endswith("*"):
            inside = False
    lines, cur = [], []
    for t in fixed:
        trial = " ".join(x[0] for x in cur + [t])
        if cur and fnt.getlength(trial) > 900:
            lines.append(cur); cur = [t]
        else:
            cur.append(t)
    lines.append(cur)
    img = Image.new("RGBA", (W, 420), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
    lh = int(92 * scale)
    y = 210 - (len(lines) - 1) * lh / 2 + int(28 * scale)
    for ln in lines:
        wl = fnt.getlength(" ".join(t for t, _ in ln))
        draw_words(d, (W - wl) / 2, y, ln, fnt, max(6, int(9 * scale)))
        y += lh
    return img

def paste_layer(f, layer, y0, alpha=1.0):
    a = np.asarray(layer, np.float32) / 255.0
    h = layer.size[1]; y1 = min(H, y0 + h)
    reg = f[y0:y1]; la = a[: y1 - y0, :, 3:4] * alpha
    f[y0:y1] = reg * (1 - la) + a[: y1 - y0, :, :3] * 255 * la
    return f

def top_text_layer():
    fnt = font(FONT_XB, 44); t = TOP_TEXT[2]
    tw = fnt.getlength(t)
    img = Image.new("RGBA", (W, 120), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
    d.rounded_rectangle([(W - tw) / 2 - 28, 22, (W + tw) / 2 + 28, 98], radius=38, fill=(0, 0, 0, 120))
    d.text((W / 2, 60), t, font=fnt, fill=(255, 255, 255, 235), anchor="mm")
    return img

def final_text_layer(scale):
    """« JOURNÉE NORMALE ❌ » — la croix rouge est dessinée (pas besoin de police emoji)."""
    t = "JOURNÉE NORMALE"
    size = 104
    while font(FONT_BLACK, size).getlength(t) + size * 1.3 > 960:
        size -= 2
    fnt = font(FONT_BLACK, int(size * scale))
    tw = fnt.getlength(t); xs = int(size * 1.0 * scale)
    img = Image.new("RGBA", (W, 300), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
    x0 = (W - tw - xs - 24) / 2
    d.text((x0, 150), t, font=fnt, fill=(255, 255, 255), stroke_width=int(11 * scale),
           stroke_fill=(0, 0, 0), anchor="lm")
    cx, cy, r = x0 + tw + 24 + xs / 2, 150, xs / 2 * 0.82
    for wdt, col in ((int(34 * scale), (0, 0, 0)), (int(22 * scale), (235, 30, 45))):
        d.line([(cx - r, cy - r), (cx + r, cy + r)], fill=col, width=wdt)
        d.line([(cx - r, cy + r), (cx + r, cy - r)], fill=col, width=wdt)
    return img


# ══════════════════════════════════════════════════════════════════════════════
#  SON (synthèse)
# ══════════════════════════════════════════════════════════════════════════════

N = int(END * SR) + SR
T = np.arange(N) / SR
rng = np.random.default_rng(5)

def lp(x, fc):
    a = np.exp(-2 * np.pi * np.asarray(fc) / SR); y = np.empty_like(x); s = 0.0
    if np.ndim(a) == 0:
        for i in range(len(x)):
            s = (1 - a) * x[i] + a * s; y[i] = s
    else:
        for i in range(len(x)):
            s = (1 - a[i]) * x[i] + a[i] * s; y[i] = s
    return y

def lp_fast(x, fc, order=1):
    from scipy.signal import butter, lfilter
    b, a = butter(order, fc / (SR / 2), "low"); return lfilter(b, a, x)

def hp_fast(x, fc, order=1):
    from scipy.signal import butter, lfilter
    b, a = butter(order, fc / (SR / 2), "high"); return lfilter(b, a, x)

def bp_fast(x, f1, f2, order=2):
    from scipy.signal import butter, lfilter
    b, a = butter(order, [f1 / (SR / 2), f2 / (SR / 2)], "band"); return lfilter(b, a, x)

def add(buf, t0, sig, gain=1.0):
    i = int(t0 * SR); j = min(len(buf), i + len(sig))
    if i < len(buf) and j > i:
        buf[i:j] += sig[: j - i] * gain

def env(n, a=0.005, d=0.2):
    t = np.arange(n) / SR
    return np.minimum(1, t / max(a, 1e-4)) * np.exp(-t / d)

def nf(m):  # note midi → Hz
    return 440.0 * 2 ** ((m - 69) / 12)

def saw(f, n, ph=0.0):
    t = np.arange(n) / SR; return 2 * ((t * f + ph) % 1) - 1

def kick(soft=1.0):
    n = int(0.35 * SR); t = np.arange(n) / SR
    f = 45 + 90 * np.exp(-t / 0.04)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (0.18 * soft)) * 0.9

def snare(rim=False):
    n = int(0.22 * SR); t = np.arange(n) / SR
    nz = bp_fast(rng.normal(0, 1, n), 1500, 7000) * np.exp(-t / (0.05 if rim else 0.09))
    tone = np.sin(2 * np.pi * 190 * t) * np.exp(-t / 0.05)
    return (nz * 0.7 + tone * 0.4) * (0.5 if rim else 0.8)

def hat(open_=False):
    n = int((0.18 if open_ else 0.05) * SR); t = np.arange(n) / SR
    return hp_fast(rng.normal(0, 1, n), 7000) * np.exp(-t / (0.06 if open_ else 0.015)) * 0.35

def pluck(m, dur=0.5):
    n = int(dur * SR); t = np.arange(n) / SR; f = nf(m)
    s = sum(np.sin(2 * np.pi * f * k * t) / k ** 1.6 for k in range(1, 6))
    return s * np.exp(-t / 0.22) * np.minimum(1, t / 0.004)

def pad(ms, dur):
    n = int(dur * SR); s = np.zeros(n)
    for m in ms:
        for det in (-0.08, 0.08):
            s += saw(nf(m) * 2 ** (det / 12), n, rng.random())
    s = lp_fast(s, 1400, 2)
    e = np.minimum(1, np.arange(n) / (0.4 * SR)) * np.minimum(1, (n - np.arange(n)) / (0.3 * SR))
    return s * e / len(ms) * 0.35

def music():
    m = np.zeros(N)
    # A — détente (90 BPM) : accords doux, pluck, petite batterie feutrée
    bpm = 90; b = 60 / bpm; t_end = 10.2
    chords = [[53, 57, 60, 64], [52, 55, 59, 62], [50, 53, 57, 60], [48, 52, 55, 59]]
    mel = [72, 69, 67, 64, 67, 69, 72, 74, 76, 74, 72, 69, 67, 69, 64, 67]
    for bar in range(4):
        t0 = bar * 4 * b
        if t0 < t_end:
            add(m, t0, pad(chords[bar % 4], min(4 * b, t_end - t0) + 0.05), 0.9)
    for i in range(int(t_end / (b / 2))):
        t0 = i * b / 2
        if t0 >= t_end - 0.05: break
        if t0 >= 0.6:
            if i % 4 == 0: add(m, t0, kick(0.7), 0.55)
            if i % 4 == 2: add(m, t0, snare(rim=True), 0.35)
            add(m, t0, hat(), 0.35)
        if i % 2 == 0 or i % 8 == 7:
            add(m, t0, pluck(mel[i % len(mel)], 0.45), 0.22)
    # B — tension (100 BPM) : basse en ostinato, tic-tac, nappe qui s'ouvre
    b = 0.6; t0, t1 = 10.5, 17.0
    n = int((t1 - t0) * SR)
    tn = np.arange(n) / SR
    drone = (saw(nf(38), n) + saw(nf(38) * 1.003, n)) * 0.5
    drone = lp_fast(drone, 300) * np.minimum(1, tn / 1.0) * 0.25
    add(m, t0, drone)
    for i in range(int((t1 - t0) / (b / 2))):
        tt = t0 + i * b / 2
        add(m, tt, lp_fast(saw(nf(38 + (0, 0, 3, 0, 5, 0, 3, 1)[i % 8]), int(0.18 * SR)), 900) *
            env(int(0.18 * SR), 0.003, 0.08), 0.35)
        add(m, tt, hat(), 0.25 if i % 2 else 0.12)
        if tt > 14.6 and i % 2 == 0:
            add(m, tt, kick(), 0.6)
    # C — poursuite (140 BPM) : 4 temps, caisse claire, basse saturée, stabs, montée
    b = 60 / 140; t0, t1 = 17.0, BOOM_AT
    k = 0; tt = t0
    bassline = [38, 38, 50, 38, 41, 38, 43, 41]
    while tt < t1 - 1e-3:
        step = k % 16
        if step % 4 == 0: add(m, tt, kick(), 0.85)
        if step in (4, 12): add(m, tt, snare(), 0.6)
        add(m, tt, hat(open_=(step % 4 == 2)), 0.3)
        if step % 2 == 0:
            nb = int(b / 2 * SR)
            s = np.tanh(3 * lp_fast(saw(nf(bassline[(k // 2) % 8]), nb), 1200)) * env(nb, 0.003, 0.2)
            add(m, tt, s, 0.3)
        if step in (0, 6, 10) and tt > 21:
            add(m, tt, lp_fast(pad([62, 65, 69], 0.25), 3000), 0.8)
        if tt > 28.55 and step % 1 == 0:            # roulement final
            add(m, tt + b / 8, snare(rim=True), 0.4)
        tt += b / 4; k += 1
    # montée de bruit 25 → 29.4
    n = int((BOOM_AT - 25.0) * SR); tn = np.arange(n) / SR
    rs = bp_fast(rng.normal(0, 1, n), 800, 9000) * (tn / tn[-1]) ** 2.5 * 0.25
    add(m, 25.0, rs)
    m[int(BOOM_AT * SR):] = 0                        # la musique s'arrête net sur l'explosion
    return m

def sfx():
    s = np.zeros(N)
    # vagues douces sous la vue aérienne
    n = int(4.8 * SR); tn = np.arange(n) / SR
    s[:n] += lp_fast(rng.normal(0, 1, n), 700) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.25 * tn)) * 0.05 * \
        np.minimum(1, (n - np.arange(n)) / (0.5 * SR))
    # whoosh vers la scène 2
    n = int(0.5 * SR); tn = np.arange(n) / SR
    add(s, 4.55, bp_fast(rng.normal(0, 1, n), 400, 4000) * np.sin(np.pi * tn / tn[-1]) ** 2, 0.22)
    # scratch de vinyle (arrêt sur image)
    n = int(0.35 * SR); tn = np.arange(n) / SR
    f = 300 + 1400 * np.abs(np.sin(2 * np.pi * 4.5 * tn))
    sc = np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.5 + bp_fast(rng.normal(0, 1, n), 1000, 5000) * 0.5
    add(s, 10.2, sc * np.exp(-tn / 0.25), 0.45)
    # sifflet comique qui descend sur « petite erreur »
    n = int(0.65 * SR); tn = np.arange(n) / SR
    f = 1700 * np.exp(-tn * 2.2) + 380
    add(s, 12.45, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.minimum(1, tn / 0.02) * np.exp(-tn / 0.6), 0.22)
    # crissements de pneus
    for t0, dur in ((17.0, 0.9), (25.6, 1.0)):
        n = int(dur * SR); tn = np.arange(n) / SR
        f = 1150 + 60 * np.sin(2 * np.pi * 13 * tn)
        sq = np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.4 + bp_fast(rng.normal(0, 1, n), 1800, 4200) * 0.6
        add(s, t0, sq * np.sin(np.pi * tn / tn[-1]) ** 0.5, 0.18)
    # coups de feu de Raul
    for t0 in (18.35, 18.62, 21.15, 24.35, 24.55):
        n = int(0.3 * SR); tn = np.arange(n) / SR
        g = hp_fast(rng.normal(0, 1, n), 900) * np.exp(-tn / 0.03) + np.sin(2 * np.pi * 70 * tn) * np.exp(-tn / 0.08)
        add(s, t0, g, 0.35)
    # sirène de police, lointaine
    n = int(8.0 * SR); tn = np.arange(n) / SR
    f = 850 + 250 * np.sign(np.sin(2 * np.pi * 0.9 * tn))
    sir = lp_fast(np.sin(2 * np.pi * np.cumsum(f) / SR), 2500) * np.minimum(1, tn / 1.5) * 0.05
    add(s, 17.2, sir)
    # aspiration avant l'explosion
    n = int(0.8 * SR); tn = np.arange(n) / SR
    add(s, BOOM_AT - 0.8, hp_fast(rng.normal(0, 1, n), 1500) * (tn / tn[-1]) ** 3, 0.3)
    # rafale de Raul au ralenti (coups graves espacés)
    for kk in range(7):
        n = int(0.6 * SR); tn = np.arange(n) / SR
        g = lp_fast(rng.normal(0, 1, n), 2500) * np.exp(-tn / 0.08) + np.sin(2 * np.pi * 55 * tn) * np.exp(-tn / 0.25)
        add(s, BOOM_AT + 0.25 + kk * 0.55, g, 0.45)
    # IMPACT : coup de sub + grondement + débris + acouphène
    n = int(4.0 * SR); tn = np.arange(n) / SR
    sub = np.sin(2 * np.pi * np.cumsum(38 + 60 * np.exp(-tn / 0.15)) / SR) * np.exp(-tn / 0.9)
    rum = lp_fast(rng.normal(0, 1, n), 600, 2) * np.exp(-tn / 1.2) * 3
    crk = hp_fast(rng.normal(0, 1, n) * (rng.random(n) > 0.997), 2000) * np.exp(-tn / 1.5) * 3
    add(s, BOOM_AT, np.tanh(1.5 * (sub * 1.0 + rum * 0.8 + crk * 0.5)), 0.9)
    tin = np.sin(2 * np.pi * 3600 * tn) * np.minimum(1, tn / 0.3) * np.exp(-tn / 1.2) * 0.04
    add(s, BOOM_AT + 0.4, tin)
    # ambiance de cuisine (frigo) pendant la chute
    n = int((END - 33.6) * SR); tn = np.arange(n) / SR
    add(s, 33.6, (np.sin(2 * np.pi * 60 * tn) * 0.5 + lp_fast(rng.normal(0, 1, n), 300)) * 0.015)
    # trombone triste sur « Journée normale ❌ »
    t0 = FINAL_TEXT_AT + 0.15
    for i, (mm, d) in enumerate(((55, 0.38), (54, 0.38), (53, 0.38), (52, 1.3))):
        n = int(d * SR); tn = np.arange(n) / SR
        vib = 1 + (0.012 * np.sin(2 * np.pi * 6 * tn) if i == 3 else 0)
        tone = lp_fast(saw(nf(mm), n) * 0.6 + np.sin(2 * np.pi * nf(mm) * vib * tn) * 0.4, 1400)
        wah = 0.5 + 0.5 * np.sin(np.pi * np.minimum(1, tn / d))
        add(s, t0, tone * wah * np.minimum(1, (n - np.arange(n)) / (0.05 * SR)), 0.28)
        t0 += d
    return s

def load_vo(path):
    with wave.open(path) as w:
        sr = w.getframerate(); ch = w.getnchannels()
        a = np.frombuffer(w.readframes(w.getnframes()), np.int16 if w.getsampwidth() == 2 else np.int32)
    a = a.astype(np.float64) / (32768 if a.dtype == np.int16 else 2 ** 31)
    if ch > 1: a = a.reshape(-1, ch).mean(1)
    if sr != SR:
        x = np.linspace(0, len(a) - 1, int(len(a) * SR / sr)); a = np.interp(x, np.arange(len(a)), a)
    nz = np.where(np.abs(a) > 0.01)[0]                     # coupe les silences au début / à la fin
    a = a[max(0, nz[0] - 400): nz[-1] + 1200]
    return a / max(1e-6, np.abs(a).max()) * 0.9

def vo_timing(a, chunks):
    """Temps des morceaux de sous-titres : répartis selon les syllabes, sur les zones parlées."""
    hop = int(0.01 * SR); e = np.array([np.abs(a[i:i + hop]).mean() for i in range(0, len(a), hop)])
    speech = e > e.max() * 0.06
    tt = np.cumsum(speech) * 0.01                             # temps « parlé » cumulé
    total = tt[-1]
    syl = [max(1, sum(1 for c in ch.lower() if c in "aeiouyéèêàâîôûù")) for ch in chunks]
    cum = np.concatenate([[0], np.cumsum(syl)]) / sum(syl) * total
    out = []
    for c in cum[:-1]:
        idx = int(np.searchsorted(tt, c + 1e-6)); out.append(idx * 0.01)
    return out, len(a) / SR


# ══════════════════════════════════════════════════════════════════════════════
#  RENDU
# ══════════════════════════════════════════════════════════════════════════════

def build(args):
    tmp = tempfile.mkdtemp(prefix="short_journee_")
    srcs = {"long": args.long, "dyn": args.dyn, "wide": args.wide}

    # voix off + sous-titres
    vo_buf = np.zeros(N); subs = []
    for name, t0, chunks in VO:
        a = load_vo(os.path.join(args.tts, name + ".wav"))
        add(vo_buf, t0, a)
        starts, dur = vo_timing(a, chunks)
        for j in range(1, len(starts)):          # chaque morceau reste lisible ≥ 0,35 s
            starts[j] = min(max(starts[j], starts[j - 1] + 0.35), dur - 0.3 * (len(starts) - j))
        ends = starts[1:] + [dur + 0.15]
        for c, s, e in zip(chunks, starts, ends):
            subs.append((t0 + s, t0 + e, c))
        print(f"   voix {name}: {t0:5.2f} → {t0 + dur:5.2f} s")

    # plans
    mms = []
    for i, (a, b, src, ss, sp, crop, fx) in enumerate(SHOTS):
        if src == "freeze":
            mms.append(None); continue
        n = int(np.ceil((b - a) * FPS * sp)) + 3
        mms.append(extract(srcs[src], ss, n, crop, tmp, f"s{i:02d}"))
        print(f"   plan {i:02d} {a:5.2f}-{b:5.2f}  {src} @ {ss}")

    top = top_text_layer()
    nfr = int(round(END * FPS))
    silent = f"{tmp}/v.mp4"
    ff = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}",
                           "-r", str(FPS), "-i", "-", "-c:v", "libx264", "-preset", "slow", "-crf", "18",
                           "-maxrate", "16M", "-bufsize", "32M", "-pix_fmt", "yuv420p", silent], stdin=subprocess.PIPE)
    vr = np.random.default_rng(1)
    last = None
    sub_cache = {}
    for k in range(nfr):
        t = k / FPS
        i = next(j for j, s in enumerate(SHOTS) if s[0] <= t < s[1] or j == len(SHOTS) - 1)
        a, b, src, ss, sp, crop, fx = SHOTS[i]
        p = (t - a) / (b - a)
        if src == "freeze":
            f = last.copy()
            f = zoom(f, 1.0 + 0.15 * min(1, p * 2.5))
            lum = f.mean(2, keepdims=True); f = lum + (f - lum) * (1 - 0.7 * p)   # se désature
        else:
            f = grade(at(mms[i], (t - a) * FPS * sp))
            if fx == "push":
                f = zoom(f, 1.0 + 0.06 * p, *( (0.42, 0.40) if src == "dyn" and crop[1] > 1 else (0.5, 0.5)))
            elif fx == "oops":                                   # petit zoom comique sur l'erreur
                q = np.clip((t - 12.45) / 0.15, 0, 1)
                f = zoom(f, 1.0 + 0.03 * p + 0.10 * q, 0.55, 0.38)
            elif fx == "shake":
                f = shake(f, k, int(10 * (1 - p) + 3))
            elif fx == "boom":
                tb = t - BOOM_AT
                f = shake(zoom(f, 1.04 + 0.05 * p), k, int(28 * np.exp(-tb / 0.7)))
                if tb < 0.12: f = f + (255 - f) * (1 - tb / 0.12)
            last = f
        # textes
        if TOP_TEXT[0] <= t < TOP_TEXT[1]:
            al = min(1, (t - TOP_TEXT[0]) / 0.3, (TOP_TEXT[1] - t) / 0.3)
            f = paste_layer(f, top, 200, al)
        for s0, s1, c in subs:
            if s0 <= t < s1:
                age = t - s0
                sc = 1.0 + 0.14 * max(0, 1 - age / 0.12)
                key = (c, round(sc, 2))
                if key not in sub_cache:
                    sub_cache[key] = subtitle_layer(c, sc)
                f = paste_layer(f, sub_cache[key], int(H * 0.66) - 210)
        if t >= FINAL_TEXT_AT:
            age = t - FINAL_TEXT_AT
            sc = 1.0 + 0.3 * max(0, 1 - age / 0.15)
            lay = final_text_layer(sc)
            f = paste_layer(f, lay, int(H * 0.40) - 150)
        f = f + vr.normal(0, 2.5, (H, W, 1))
        ff.stdin.write(np.clip(f, 0, 255).astype(np.uint8).tobytes())
    ff.stdin.close(); ff.wait()

    # mixage : musique (baissée sous la voix) + bruitages + voix
    mus = music(); fx = sfx()
    speaking = np.convolve((np.abs(vo_buf) > 0.02).astype(float), np.ones(int(0.25 * SR)), "same") > 0
    duck = lp_fast(np.where(speaking, 0.30, 1.0), 6)
    mix = mus * 0.55 * duck + fx + vo_buf * 0.95
    mix = mix[: int(END * SR)]
    mix[-int(0.01 * SR):] *= np.linspace(1, 0, int(0.01 * SR))    # coupe nette, sans clic
    mix = mix / max(1e-6, np.abs(mix).max()) * 0.95
    pcm = (np.clip(mix, -1, 1) * 32767).astype(np.int16)
    wav = f"{tmp}/a.wav"
    with wave.open(wav, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", silent, "-i", wav, "-map", "0:v", "-map", "1:a",
                    "-c:v", "copy", "-c:a", "aac", "-b:a", "256k", "-ac", "2",
                    "-af", "loudnorm=I=-14:TP=-1.0:LRA=9", "-ar", str(SR), "-t", f"{END:.3f}",
                    "-movflags", "+faststart", args.out], check=True)
    print(f"✅  {args.out} ({END:.1f} s)")
    return subs


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--long", required=True); ap.add_argument("--dyn", required=True)
    ap.add_argument("--wide", default=None); ap.add_argument("--tts", required=True)
    ap.add_argument("--out", default=OUT)
    a = ap.parse_args()
    for s in build(a):
        print(f"   sous-titre {s[0]:5.2f}-{s[1]:5.2f}  {s[2]}")
