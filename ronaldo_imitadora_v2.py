#!/usr/bin/env python3
"""V2 : edit rapide cale sur les temps, musique du debut a la fin, seul le cri du but est garde.
  python3 ronaldo_imitadora_v2.py --a PENALTY.mp4 --b FAUTE.mp4 --out v2.mp4 [--song X.mp3 --song-drop 45.2] [--no-music] [--video rendu.mp4]
--song-drop : seconde du morceau (refrain) placee sur le drop, a 18,75 s."""
import argparse, os, subprocess, tempfile
from multiprocessing import Pool
import cv2
import numpy as np
from ronaldo_imitadora_edit import BEAT, FPS, SR, TOTAL, add, bachata, db, load, rms

W, H = 1440, 2560
DROP_BEAT = 40
GOAL = 28 * BEAT + (78.8 - 76.75)
CRY = (78.55, 82.45)                         # cri du commentateur dans le rush A
CRY_T = 28 * BEAT + (CRY[0] - 76.75)
# source, debut, temps musicaux, centre x debut->fin (ou cles), transition, options (z zoom de base cale en bas, v vitesse)
C = [
    ("A", 151.0, 2, (.61, .65), "flash"), ("B", 30.4, 2, (.70, .66), "whipR"), ("B", 34.4, 2, (.59, .64), "flash"),
    ("B", 36.3, 2, (.56, .60), "zoom"), ("B", 40.6, 1, (.45, .45), "whipL"), ("B", 43.2, 1, (.44, .45), "flash"),
    ("B", 44.0, 2, (.45, .48), "zoom"), ("B", 46.3, 2, (.47, .50), "whipD"), ("B", 9.2, 2, (.62, .63), "flash"),
    ("B", 62.6, 1, (.65, .65), "whipR"), ("A", 12.2, 2, (.57, .57), "zoom"), ("A", 67.0, 2, (.66, .68), "whipL"),
    ("A", 70.2, 2, (.84, .84), "flash"), ("A", 124.6, 1, (.65, .65), "whipD"), ("A", 20.0, 4, (.57, .60), "zoom"),
    ("A", 76.75, 8, [(0, .34), (1.35, .36), (2.0, .72), (2.55, .76)], "flash", dict(z=1.24)),
    ("A", 80.7, 4, [(0, .32), (.3, .37), (.55, .45), (.8, .60), (1.3, .60), (1.55, .52), (1.8, .47)], "flash", dict(z=1.13)),
    # ---- DROP ----
    ("A", 148.0, 2, (.50, .56), "drop"), ("A", 133.6, 2, (.55, .48), "whipR"), ("A", 150.3, 4, (.57, .65), "flash"),
    ("A", 143.3, 1, (.55, .55), "zoom"), ("A", 140.9, 1, (.67, .67), "whipD"), ("A", 84.7, 2, (.54, .54), "flash"),
    ("A", 152.6, 2, (.69, .71), "zoom"), ("A", 105.4, 1, (.54, .54), "whipL"), ("A", 96.0, 1, (.56, .56), "flash"),
    ("A", 97.45, 1, (.64, .62), "whipR"), ("A", 107.9, 1, (.56, .56), "zoom"), ("A", 82.75, 2, (.44, .54), "flash", dict(z=1.13)),
    ("A", 112.2, 2, (.62, .62), "whipD"), ("B", 37.2, 1, (.60, .60), "flash"), ("A", 68.0, 1, (.69, .69), "whipL"),
    ("A", 20.6, 1, (.58, .59), "zoom"), ("A", 134.2, 1, (.50, .47), "whipR"), ("A", 86.5, 2, (.70, .68), "flash"),
    ("A", 144.4, 1, (.55, .55), "zoom"), ("A", 141.9, 1, (.74, .74), "whipL"), ("A", 83.5, 2, (.60, .74), "flash"),
    ("A", 0.4, 1, (.62, .62), "whipD"), ("A", 110.35, 1, (.58, .58), "zoom"), ("B", 63.5, 1, (.62, .62), "whipR"),
    ("A", 14.6, 1, (.60, .60), "flash"), ("A", 151.4, 4, (.62, .64), "zoom", dict(v=.5)),
    ("A", 153.38, None, (.66, .54), "drop", dict(v=.95)),
]


def timeline():
    out, b = [], 0.
    for s, st, n, k, tr, *o in C:
        if b == 0: assert not out
        end = TOTAL if n is None else (b + n) * BEAT
        f0, f1 = round(b * BEAT * FPS), round(end * FPS); d = (f1 - f0) / FPS
        out.append(dict(src=s, st=st, f0=f0, n=f1 - f0, tr=tr, o=o[0] if o else {},
                        keys=k if isinstance(k, list) else [(0, k[0]), (d, k[1])], drop=tr == "drop"))
        if tr == "drop" and n: assert b == DROP_BEAT, b
        b += n or 0
    assert out[-1]["f0"] + out[-1]["n"] == TOTAL * FPS
    for c, x in zip(out, out[1:]): c["next"] = x["tr"]
    return out


def zoomblur(fr, k):
    sm = cv2.resize(fr, (W // 2, H // 2), interpolation=cv2.INTER_AREA); acc = np.zeros(sm.shape, np.float32)
    for j in range(8):
        acc += cv2.warpAffine(sm, cv2.getRotationMatrix2D((W / 4, H / 4), 0, 1 + k * j / 7), (W // 2, H // 2))
    return cv2.resize((acc / 8).astype(np.uint8), (W, H))


def render(job):
    c, path, seg = job; cv2.setNumThreads(1); v = c["o"].get("v", 1.); n = c["n"]
    w, h = map(int, subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "v", "-show_entries",
               "stream=width,height", "-of", "csv=p=0", path], text=True).strip().split(",")[:2])
    # nettoyage de la compression avant agrandissement
    dec = subprocess.Popen(["ffmpeg", "-v", "error", "-threads", "1", "-ss", str(c["st"]), "-i", path, "-an", "-vf",
                            f"setpts=PTS/{v},fps={FPS},hqdn3d=1.5:1.2:2.5:2.5", "-frames:v", str(n),
                            "-pix_fmt", "bgr24", "-f", "rawvideo", "-"], stdout=subprocess.PIPE)
    enc = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", f"{W}x{H}", "-r",
                            str(FPS), "-i", "-", "-vf", "scale=out_color_matrix=bt709:out_range=tv", "-c:v", "libx264",
                            "-preset", "fast", "-crf", "16", "-threads", "1", "-pix_fmt", "yuv420p", "-colorspace", "bt709",
                            "-color_primaries", "bt709", "-color_trc", "bt709", "-video_track_timescale", "15360", seg],
                           stdin=subprocess.PIPE)
    x = np.arange(256) / 255.; lut = np.clip(255 * (x ** .90 + .05 * np.sin((x - .5) * 2 * np.pi)), 0, 255).astype(np.uint8); lut[0] = 0
    rng = np.random.default_rng(c["f0"]); grain = rng.integers(0, 5, (H + 64, W + 64, 1), np.uint8)
    kt, kx = zip(*c["keys"]); tr, nx = c["tr"], c.get("next", ""); base = c["o"].get("z"); last = None
    for i in range(n):
        buf = dec.stdout.read(w * h * 3)
        if len(buf) == w * h * 3: last = np.frombuffer(buf, np.uint8).reshape(h, w, 3)
        T, left = (c["f0"] + i) / FPS, n - 1 - i
        z = (base or 1.02) + .06 * i / n + .02 * np.exp(-((T % BEAT) / .08))
        if tr in ("flash", "drop"): z += (.22 if c["drop"] else .12) * np.exp(-i / 3)
        g = T - GOAL; shake = 34 * np.exp(-i / 4) if c["drop"] else 0
        if 0 <= g < .6: shake = 26 * np.exp(-g / .15); z += .10 * np.exp(-g / .15)
        ox = oy = 0.; bx = by = zb = 0.
        def whip(kind, a, sgn):
            """a : intensite 0-1 ; sgn : +1 en entree, -1 en sortie"""
            nonlocal ox, oy, bx, by
            if kind == "whipD": oy = -sgn * .10 * a; by = 210 * a
            else: ox = sgn * (1 if kind == "whipR" else -1) * .24 * a; bx = 210 * a
        if tr.startswith("whip") and i < 4: whip(tr, (1 - i / 4) ** 1.3, 1)
        if nx.startswith("whip") and left < 3: whip(nx, ((3 - left) / 3) ** 1.3, -1)
        if tr == "zoom" and i < 4: zb = .40 * (1 - i / 4); z += .30 * (1 - i / 4) ** 2
        if nx == "zoom" and left < 3: a = (3 - left) / 3; zb = .40 * a; z += .30 * a * a
        if by: z = max(z, 1.12)
        ch = h / z; cw = ch * W / H; jx, jy = rng.normal(0, 1, 2) * shake * h / H
        cx = np.clip((np.interp(i / FPS, kt, kx) + ox) * w + jx, cw / 2, w - cw / 2)
        cy = np.clip((h - ch / 2 if base else h / 2) + oy * h + jy, ch / 2, h - ch / 2); s = W / cw
        fr = cv2.warpAffine(last, np.float32([[s, 0, W / 2 - s * cx], [0, s, H / 2 - s * cy]]), (W, H),
                            flags=cv2.INTER_LANCZOS4, borderMode=cv2.BORDER_REPLICATE)
        if bx > 2 or by > 2: fr = cv2.blur(fr, (int(bx) | 1, int(by) | 1))
        elif zb > .02: fr = zoomblur(fr, zb)
        else:                                   # nettete : contours fins + contraste local
            fr = cv2.addWeighted(fr, 1.55, cv2.GaussianBlur(fr, (0, 0), 2.6), -.55, 0)
            lo = cv2.resize(cv2.GaussianBlur(cv2.resize(fr, (W // 8, H // 8), interpolation=cv2.INTER_AREA), (0, 0), 5), (W, H))
            fr = cv2.addWeighted(fr, 1.16, lo, -.16, 0)
        sp = int((34 if c["drop"] else 14) * np.exp(-i / 2.2))
        if sp > 1: fr = np.dstack([np.roll(fr[..., 0], -sp, 1), fr[..., 1], np.roll(fr[..., 2], sp, 1)])
        fr = cv2.LUT(fr, lut)
        gx, gy = rng.integers(0, 64, 2); fr = cv2.add(fr, cv2.merge([grain[gy:gy + H, gx:gx + W]] * 3))
        a = 0.
        if tr in ("flash", "drop"): L = 8 if c["drop"] else 4; a = (1 if c["drop"] else .7) * max(0, 1 - i / L) ** 1.4
        if 0 <= g < .25: a = max(a, .7 * (1 - g / .25))
        if a: fr = cv2.addWeighted(fr, 1 - a, np.full_like(fr, 255), a, 0)
        if TOTAL - T < .5: fr = (fr * max(0., (TOTAL - T - 1 / FPS) / .5)).astype(np.uint8)
        enc.stdin.write(fr.tobytes())
    dec.stdout.close(); dec.wait(); enc.stdin.close(); assert enc.wait() == 0
    return seg


def audio(tl, A, a, out):
    N = int(TOTAL * SR); ax = np.arange(N) / SR; DROP = DROP_BEAT * BEAT
    cry = np.zeros((N, 2)); sfx = np.zeros((N, 2)); mus = np.zeros((N, 2)); rng = np.random.default_rng(1)
    x = load(A, CRY[0], CRY[1] - CRY[0]); x = np.tanh(x * db(-12) / rms(x))
    e = np.interp(np.arange(len(x)) / SR, [0, .04, CRY[1] - CRY[0] - .35, CRY[1] - CRY[0]], [0, 1, 1, 0]); add(cry, x * e[:, None], CRY_T)
    if not a.no_music:
        if a.song:
            assert a.song_drop >= DROP, f"--song-drop doit valoir au moins {DROP}"
            m = load(a.song, a.song_drop - DROP, TOTAL)
        else: m = bachata(TOTAL)
        add(mus, m * db(-13.5) / rms(m), 0)
    em = np.interp(ax, [0, .05, CRY_T - .5, CRY_T, DROP - .5, DROP, TOTAL - .9, TOTAL], [0, .85, .85, .16, .22, 1, 1, 0])
    def whoosh(d):
        n = int(d * SR); F = np.fft.rfft(rng.normal(0, 1, n)); fr = np.fft.rfftfreq(n, 1 / SR)
        y = np.fft.irfft(F * np.exp(-((np.log(fr + 1) - np.log(1600)) / .7) ** 2), n) * np.hanning(n) ** 1.5; return y / abs(y).max()
    def boom(d, f0=95, f1=42):
        t = np.arange(int(d * SR)) / SR; return np.sin(2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-t * 18)) / SR) * np.exp(-t * 5)
    for c in tl[1:]:
        t = c["f0"] / FPS
        if CRY_T <= t < DROP - .1: continue
        add(sfx, whoosh(.3), t - .15, .05 if c["tr"] == "flash" else .10)
        if c["drop"]: add(sfx, boom(.8), t, .5)
    add(sfx, boom(.6), GOAL, .45)
    n = int(1.2 * SR); r = whoosh(2.4)[:n]; add(sfx, r, CRY_T - 1.2, .18)        # montee avant le tir
    mix = np.tanh((cry + mus * em[:, None] + sfx) * 1.05) * .89
    p = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", out], stdin=subprocess.PIPE)
    p.communicate(mix.astype(np.float32).tobytes()); assert p.returncode == 0


def main():
    p = argparse.ArgumentParser()
    for k in ("--a", "--b", "--out"): p.add_argument(k, required=True)
    p.add_argument("--song"); p.add_argument("--song-drop", type=float, default=30.); p.add_argument("--video")
    p.add_argument("--no-music", action="store_true"); a = p.parse_args(); tl = timeline(); src = {"A": a.a, "B": a.b}
    with tempfile.TemporaryDirectory() as d:
        audio(tl, a.a, a, f"{d}/m.wav"); vin = ["-i", a.video] if a.video else None
        if not vin:
            with Pool(max(1, (os.cpu_count() or 2) - 1)) as pool:
                segs = pool.map(render, [(c, src[c["src"]], f"{d}/{i:02d}.mp4") for i, c in enumerate(tl)], chunksize=1)
            open(f"{d}/l.txt", "w").write("".join(f"file '{s}'\n" for s in segs)); vin = ["-f", "concat", "-safe", "0", "-i", f"{d}/l.txt"]
        subprocess.run(["ffmpeg", "-v", "error", "-y", *vin, "-i", f"{d}/m.wav", "-map", "0:v", "-map", "1:a", "-c:v", "copy", "-c:a",
                        "aac", "-b:a", "320k", "-t", str(TOTAL), "-movflags", "+faststart", a.out], check=True)


if __name__ == "__main__":
    main()
