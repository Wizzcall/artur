#!/usr/bin/env python3
"""Edit vertical 40 s (1080x1920, 30 i/s) : faute -> penalty -> but -> 10 clips sur la musique.

  python3 ronaldo_imitadora_edit.py --a PENALTY.mp4 --b FAUTE.mp4 --out edit.mp4 \
          [--song imitadora.mp3 --song-drop 45.2] [--no-music]

--song-drop : seconde du morceau (refrain) qui doit tomber pile sur le 1er clip apres le but.
Sans --song, une bachata originale provisoire est generee.
"""
import argparse, os, subprocess, tempfile
from multiprocessing import Pool
import cv2
import numpy as np

W, H, FPS, SR, TOTAL = 1080, 1920, 30, 48000, 40.0
BPM = 128.0
BEAT = 60 / BPM
# (source, debut, duree, [(temps relatif, centre x du sujet 0-1), ...], transition d'entree)
INTRO = [
    ("B", 30.4, 2.2, [(0, .70), (.6, .66), (1.1, .78), (1.6, .82)], "none"),
    ("B", 36.2, 2.0, [(0, .59), (.3, .55), (.8, .60), (1.3, .60), (2, .52)], "flash"),
    ("B", 42.5, 2.9, [(0, .45), (1, .46), (2, .49), (2.9, .50)], "whip"),
    ("B", 9.2, 1.6, [(0, .62), (1.6, .64)], "flash"),
    ("A", 19.6, 2.5, [(0, .64), (.5, .57), (2.5, .61)], "flash"),
    ("A", 67.0, 1.6, [(0, .66), (1.6, .69)], "whip"),
    ("A", 76.0, 4.7, [(0, .34), (2.1, .36), (2.75, .72), (3.3, .76), (4.7, .76)], "flash"),
]
GOAL = 12.8 + 2.85          # le ballon est au fond
DROP = 17.5
MONTAGE = [                 # duree en temps musicaux
    ("A", 80.7, 8, [(0, .32), (.3, .37), (.55, .45), (.8, .60), (1.3, .60), (1.55, .52), (1.8, .46),
                    (2.3, .50), (2.8, .60), (3.05, .70), (3.3, .75), (3.55, .65), (3.75, .60)], "drop"),
    ("A", 133.3, 4, [(0, .54), (.7, .55), (1.2, .46), (1.9, .48)], "whip"),
    ("A", 140.6, 4, [(0, .66), (1.9, .70)], "flash"),
    ("A", 148.0, 4, [(0, .50), (.5, .53), (1, .57), (1.9, .58)], "whip"),
    ("A", 149.9, 8, [(0, .58), (1.1, .60), (2.1, .65), (2.6, .69), (3.1, .72), (3.75, .70)], "flash"),
    ("A", 143.2, 4, [(0, .55), (1.9, .56)], "whip"),
    ("A", 84.6, 4, [(0, .54), (.4, .54), (.9, .55), (1.4, .66), (1.9, .68)], "flash"),
    ("A", 112.2, 4, [(0, .62), (1.9, .62)], "whip"),
    ("A", 105.3, 4, [(0, .54), (1.9, .54)], "flash"),
    ("A", 154.0, 4, [(0, .57), (1, .56), (1.875, .54)], "drop"),
]


# zoom de base + cadrage cale en bas : sort le bandeau de score du cadre
BASE_ZOOM = {76.0: 1.24, 80.7: 1.13}


def timeline():
    out, t = [], 0.0
    for s, st, d, k, tr in INTRO + [(s, st, b * BEAT, k, tr) for s, st, b, k, tr in MONTAGE]:
        f0, f1 = round(t * FPS), round((t + d) * FPS)
        out.append(dict(src=s, st=st, f0=f0, n=f1 - f0, keys=k, tr=tr))
        t += d
    assert out[-1]["f0"] + out[-1]["n"] == int(TOTAL * FPS), out[-1]
    for c, nx in zip(out, out[1:]):
        c["next"] = nx["tr"]
    return out


def grade_lut():
    x = np.arange(256) / 255.0
    y = x + 0.065 * np.sin((x - .5) * 2 * np.pi) * .9      # courbe en S douce
    return np.clip(y * 255, 0, 255).astype(np.uint8)


def render(job):
    c, path, seg = job
    cv2.setNumThreads(1)
    pr = subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "v", "-show_entries",
                                  "stream=width,height", "-of", "csv=p=0", path], text=True).strip().split(",")
    w, h = int(pr[0]), int(pr[1])
    dec = subprocess.Popen(["ffmpeg", "-v", "error", "-threads", "1", "-ss", str(c["st"]), "-i", path, "-an",
                            "-vf", f"fps={FPS}", "-frames:v", str(c["n"]), "-pix_fmt", "bgr24", "-f", "rawvideo", "-"],
                           stdout=subprocess.PIPE)
    enc = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", f"{W}x{H}",
                            "-r", str(FPS), "-i", "-", "-c:v", "libx264", "-preset", "veryfast", "-crf", "18",
                            "-threads", "1", "-pix_fmt", "yuv420p", "-video_track_timescale", "15360", seg],
                           stdin=subprocess.PIPE)
    kt, kx = zip(*c["keys"])
    lut, rng = grade_lut(), np.random.default_rng(c["f0"])
    yy, xx = np.mgrid[-1:1:H * 1j, -1:1:W * 1j].astype(np.float32)
    vig = np.clip(1.08 - .30 * (xx ** 2 * .5 + yy ** 2 * .7), 0, 1)[..., None]
    last = None
    for i in range(c["n"]):
        buf = dec.stdout.read(w * h * 3)
        if len(buf) == w * h * 3:
            last = np.frombuffer(buf, np.uint8).reshape(h, w, 3)
        assert last is not None, f"aucune image pour {c}"
        T, left = (c["f0"] + i) / FPS, c["n"] - 1 - i
        tr, nxt, mont = c["tr"], c.get("next"), T >= DROP - 1e-6
        # --- zoom : lente poussee + punch a l'entree + pulsation sur le temps
        base = BASE_ZOOM.get(c["st"]); z = (base or 1.02) + .05 * i / c["n"]
        if tr in ("flash", "drop"):
            z += (.22 if tr == "drop" else .13) * np.exp(-i / 3.5)
        if mont:
            z += .025 * np.exp(-(((T - DROP) % (2 * BEAT)) / .09))
        shake = 0.
        if tr == "drop":
            shake = 26 * np.exp(-i / 5)
        if 0 <= T - GOAL < .6:
            shake = 20 * np.exp(-(T - GOAL) / .15); z += .08 * np.exp(-(T - GOAL) / .15)
        # --- whip : glissement horizontal flou reparti sur la coupe
        off, blur = 0., 0
        if tr == "whip" and i < 5:
            off, blur = .30 * (1 - i / 5) ** 2, int(150 * (1 - i / 5))
        if nxt == "whip" and left < 4:
            off, blur = -.30 * ((4 - left) / 4) ** 2, int(150 * (4 - left) / 4)
        ch = h / z; cw = ch * W / H
        jx, jy = rng.normal(0, 1, 2) * shake * h / H
        cx = np.clip((np.interp(i / FPS, kt, kx) + off) * w + jx, cw / 2, w - cw / 2)
        cy = np.clip((h - ch / 2 - (12 if base == 1.24 else 0) if base else h / 2) + jy, ch / 2, h - ch / 2)
        s = W / cw
        M = np.float32([[s, 0, W / 2 - s * cx], [0, s, H / 2 - s * cy]])
        fr = cv2.warpAffine(last, M, (W, H), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)
        fr = cv2.addWeighted(fr, 1.35, cv2.GaussianBlur(fr, (0, 0), 2.2), -.35, 0)
        if blur > 2:
            fr = cv2.blur(fr, (blur | 1, 1))
        rgb = int((26 if tr == "drop" else 12) * np.exp(-i / 3)) if tr in ("drop", "whip") else 0
        if rgb:
            fr = np.dstack([np.roll(fr[..., 0], -rgb, 1), fr[..., 1], np.roll(fr[..., 2], rgb, 1)])
        hsv = cv2.cvtColor(cv2.LUT(fr, lut), cv2.COLOR_BGR2HSV)
        hsv[..., 1] = cv2.multiply(hsv[..., 1], 0.98)
        fr = cv2.cvtColor(hsv, cv2.COLOR_HSV2BGR).astype(np.float32) * vig
        a = 0.
        if tr in ("flash", "drop"):
            a = (1. if tr == "drop" else .75) * max(0, 1 - i / (8 if tr == "drop" else 5)) ** 1.5
        if 0 <= T - GOAL < .25:
            a = max(a, .6 * (1 - (T - GOAL) / .25))
        fr = fr * (1 - a) + 255 * a
        if TOTAL - T < .5:
            fr *= max(0, (TOTAL - T - 1 / FPS) / .5)
        enc.stdin.write(np.clip(fr, 0, 255).astype(np.uint8).tobytes())
    dec.stdout.close(); dec.wait(); enc.stdin.close()
    assert enc.wait() == 0
    return seg


# ------------------------------------------------------------------ audio
def load(path, st=0., d=None):
    cmd = ["ffmpeg", "-v", "error", "-ss", f"{st:.4f}"] + (["-t", f"{d:.4f}"] if d else []) + \
          ["-i", path, "-vn", "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"]
    return np.frombuffer(subprocess.check_output(cmd), np.float32).reshape(-1, 2).copy()


def db(x): return 10 ** (x / 20)
def rms(x): return np.sqrt((x ** 2).mean() + 1e-14)
def add(buf, x, t, g=1.):
    i = int(t * SR); x = x if x.ndim == 2 else x[:, None]; m = min(len(x), len(buf) - i)
    if m > 0: buf[i:i + m] += x[:m] * g


def pluck(f, d, bright=.5, seed=0):
    """Corde pincee (Karplus-Strong)."""
    n, p = int(d * SR), max(2, int(SR / f))
    out = np.zeros(n + p); e = np.random.default_rng(seed).uniform(-1, 1, p)
    out[:p] = bright * e + (1 - bright) * np.convolve(e, np.ones(8) / 8, "same")
    for i in range(p, n, p):
        prev = out[i - p:i]; seg = .996 * .5 * (prev + np.roll(prev, 1)); m = min(p, n + p - i); out[i:i + m] = seg[:m]
    return out[:n] * np.minimum(1, (n - np.arange(n)) / 600)


def bachata(total):
    """Bachata originale provisoire (la mineur) : guitare arpegee, basse, bongos, guira."""
    buf = np.zeros((int((total + 2) * SR), 2)); rng = np.random.default_rng(3)
    note = lambda m: 440 * 2 ** ((m - 69) / 12)
    chords = [(57, 60, 64, 69), (53, 57, 60, 65), (48, 55, 60, 64), (55, 59, 62, 67)]
    pat = [0, 2, 3, 2, 1, 2, 3, 1]
    t = lambda d: np.arange(int(d * SR)) / SR
    for b in range(int(total / BEAT) + 1):
        T, ch, q = b * BEAT, chords[(b // 4) % 4], b % 4
        for e in range(2):
            m = ch[pat[(q * 2 + e)]] + 12
            p = pluck(note(m), .8, .6, b * 2 + e)
            add(buf, np.stack([p * .8, p * .5], 1), T + e * BEAT / 2, .30)
            if q == 3 or (b // 4) % 2: add(buf, np.stack([p * .3, p * .6], 1), T + e * BEAT / 2 + .012, .2)
        if q in (0, 2, 3):
            f = note(ch[0] - 12 + (7 if q == 2 else 0)); x = t(.42)
            add(buf, (np.sin(2 * np.pi * f * x) + .35 * np.sin(4 * np.pi * f * x)) * np.exp(-x * 5), T, .34)
        f0, dd = (300, .22) if q == 3 else (520, .08); x = t(dd)
        add(buf, np.sin(2 * np.pi * f0 * x * (1 - .3 * x)) * np.exp(-x * (14 if q == 3 else 45)), T, .5 if q == 3 else .25)
        for s, g in ((0, .16), (.5, .08), (.75, .08)):
            x = t(.06); nz = np.diff(rng.normal(0, 1, len(x) + 1)); add(buf, nz * np.exp(-x * 60), T + s * BEAT, g * .5)
    return buf[:int(total * SR)].astype(np.float32)


def audio(tl, src, song, song_drop, no_music, out):
    N = int(TOTAL * SR); orig = np.zeros((N, 2)); sfx = np.zeros((N, 2)); mus = np.zeros((N, 2))
    ax = np.arange(N) / SR
    pen = tl[len(INTRO) - 1]; pen_t = pen["f0"] / FPS
    clips = [(c["src"], c["st"], c["f0"] / FPS, c["n"] / FPS) for c in tl[:len(INTRO) - 1]]
    clips.append(("A", pen["st"], pen_t, TOTAL - pen_t))   # commentaire du but laisse en continu
    for s, st, t, d in clips:
        x = load(src[s], st, d)
        # niveau du son source trop bas : remontee par clip, plafonnee pour ne pas amplifier le souffle
        ref = x[int(2 * SR):int(7 * SR)] if t == pen_t else x
        x *= min(db(-17) / rms(ref), db(42))
        x = np.tanh(x * .9)
        f = int(.03 * SR); r = np.linspace(0, 1, f)[:, None]; x[:f] *= r; x[-f:] *= r[::-1]
        add(orig, x, t)
    if not no_music:
        start = GOAL
        if song:
            lead = DROP - start
            assert song_drop >= lead, f"--song-drop doit valoir au moins {lead:.2f}"
            m = load(song, song_drop - lead, TOTAL - start)
        else:
            lead = 4 * BEAT; start = DROP - lead; m = bachata(TOTAL - start)
        m = m * db(-13.5) / rms(m[int(2 * SR):]); add(mus, m, start)
    ev = np.interp(ax, [GOAL + .7, DROP, TOTAL - .8, TOTAL], [1, db(-13), db(-13), 0])
    em = np.interp(ax, [GOAL, DROP - .05, DROP, TOTAL - .9, TOTAL], [0, .55, 1, 1, 0])
    # effets : souffle sur les whips, impact au drop/but, battement de coeur avant le tir
    rng = np.random.default_rng(1)
    def whoosh(d):
        n = int(d * SR); x = rng.normal(0, 1, n); F = np.fft.rfft(x); fr = np.fft.rfftfreq(n, 1 / SR)
        return np.fft.irfft(F * np.exp(-((np.log(fr + 1) - np.log(1400)) / .7) ** 2), n) * np.hanning(n) ** 1.5
    def boom(d, f0=95, f1=42):
        x = np.arange(int(d * SR)) / SR; return np.sin(2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-x * 18)) / SR) * np.exp(-x * 5)
    for c in tl[1:]:
        t = c["f0"] / FPS; w = whoosh(.36); add(sfx, w / abs(w).max(), t - .18, .16 if c["tr"] == "whip" else .08)
        if c["tr"] == "drop": add(sfx, boom(.8), t, .5)
    add(sfx, boom(.6), GOAL, .4)
    face = tl[4]["f0"] / FPS
    for k in range(5):
        t = face + .15 + k * .82
        add(sfx, boom(.25, 70, 48), t, .42); add(sfx, boom(.25, 65, 45), t + .2, .28)
    mix = orig * ev[:, None] + mus * em[:, None] + sfx
    mix = np.tanh(mix * 1.05) * .89
    p = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", out],
                         stdin=subprocess.PIPE)
    p.communicate(mix.astype(np.float32).tobytes()); assert p.returncode == 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--a", required=True); ap.add_argument("--b", required=True); ap.add_argument("--out", required=True)
    ap.add_argument("--song"); ap.add_argument("--song-drop", type=float, default=30.)
    ap.add_argument("--no-music", action="store_true"); ap.add_argument("--video", help="reutiliser l'image d'un rendu")
    a = ap.parse_args(); src = {"A": a.a, "B": a.b}; tl = timeline()
    with tempfile.TemporaryDirectory() as d:
        wav = f"{d}/mix.wav"; audio(tl, src, a.song, a.song_drop, a.no_music, wav)
        if a.video:
            vin = ["-i", a.video]
        else:
            jobs = [(c, src[c["src"]], f"{d}/{i:02d}.mp4") for i, c in enumerate(tl)]
            with Pool(max(1, (os.cpu_count() or 2) - 1)) as p:
                segs = p.map(render, jobs, chunksize=1)
            open(f"{d}/l.txt", "w").write("".join(f"file '{s}'\n" for s in segs))
            vin = ["-f", "concat", "-safe", "0", "-i", f"{d}/l.txt"]
        subprocess.run(["ffmpeg", "-v", "error", "-y", *vin, "-i", wav, "-map", "0:v", "-map", "1:a", "-c:v", "copy",
                        "-c:a", "aac", "-b:a", "256k", "-t", str(TOTAL), "-movflags", "+faststart", a.out], check=True)


if __name__ == "__main__":
    main()
