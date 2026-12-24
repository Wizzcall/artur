"""Ralenti "il apporte le trophee" : 9:16, 60 i/s, 4 s d'intro + 20 s de ralenti (x0.24 puis x0.15), sujet suivi au centre.

La capture d'ecran (30 i/s) repete ~25 % des images d'une source a 25 i/s : les doublons sont retires et chaque
image est replacee a son vrai instant, sinon le ralenti saccade.
  python3 ronaldo_trophee_ralenti.py prep|interp|render --src DIR --ai DIR --work DIR [--out X.mp4]
"""
import argparse, glob, os, shutil, subprocess
from multiprocessing import Pool
import cv2, numpy as np

CW, CH, FPS, SIZE = 1440, 2560, 60, {"C": (2378, 1602), "D": (2384, 1622)}
# nom, debut, fin (s), images creees par image source, cles (instant, x centre / 400), zoom debut/fin, ancrage vertical
SHOTS = [
    ("apporte", 49.60, 52.90, 3, [(49.5, 190), (50, 207), (50.5, 223), (51, 241), (51.5, 255), (52, 262), (52.5, 262), (53, 258)], (1.0, 1.04), .5),
    ("souleve", 57.00, 58.86, 10, [(57, 266), (57.25, 276), (57.5, 283), (57.75, 285), (58, 286), (58.5, 280), (59, 279)], (1.0, 1.22), .55),
    ("sourit", 135.72, 137.36, 10, [(135.7, 240), (135.97, 242), (136.13, 247), (136.47, 258), (136.8, 263), (137.1, 267), (137.4, 272)], (1.0, 1.28), .78, "D"),
    ("heros", 41.47, 42.44, 21, [(41.4, 291), (41.53, 288), (41.87, 274), (42.03, 267), (42.2, 252), (42.45, 229)], (1.0, 1.10), .25),
]


def read(src, t0, t1, f="C"):
    SW, SH = SIZE[f]
    n = round((t1 - t0) * 30)
    p = subprocess.Popen(["ffmpeg", "-v", "error", "-ss", f"{t0:.4f}", "-i", f"{src}/{f}.mp4", "-an", "-frames:v", str(n), "-pix_fmt", "bgr24",
                          "-f", "rawvideo", "-"], stdout=subprocess.PIPE)
    for i in range(n):
        b = p.stdout.read(SW * SH * 3)
        if len(b) < SW * SH * 3: break
        yield t0 + i / 30, np.frombuffer(b, np.uint8).reshape(SH, SW, 3)
    p.stdout.close(); p.wait()


def retime(ts):
    """Indices 25 i/s strictement croissants les plus proches des instants de capture."""
    best = None
    for ph in np.arange(0, 1, .05):
        x = np.array(ts) * 25 - ts[0] * 25 + ph; K = int(x[-1]) + 4; c = np.full((len(x), K), np.inf); b = np.zeros((len(x), K), int)
        c[0] = np.where(np.arange(K) == 0, (x[0]) ** 2, np.inf)
        for i in range(1, len(x)):
            m, a = np.inf, 0
            for k in range(1, K):
                if c[i - 1, k - 1] < m: m, a = c[i - 1, k - 1], k - 1
                c[i, k] = m + (x[i] - k) ** 2; b[i, k] = a
        k = int(np.argmin(c[-1])); v = c[-1, k]
        if best is None or v < best[0]:
            ks = [k]
            for i in range(len(x) - 1, 0, -1): ks.append(b[i, ks[-1]])
            best = v, ks[::-1]
    return best[1]


def prep(a):
    from ronaldo_golden_brown import build_sr
    net = build_sr(1080, 608, a.ai)
    for name, t0, t1, _, keys, zoom, ya, *v in SHOTS:
        if os.path.exists(f"{a.work}/{name}/o"): continue                                 # deja calcule
        v = v[0] if v else "C"; SW, SH = SIZE[v]
        d = f"{a.work}/{name}/i"; shutil.rmtree(f"{a.work}/{name}", ignore_errors=True); os.makedirs(d); last = None; fr = []
        for t, f in read(a.src, t0, t1, v):
            s = cv2.resize(cv2.cvtColor(f, cv2.COLOR_BGR2GRAY), (594, 400), interpolation=cv2.INTER_AREA).astype(np.float32)
            if last is not None and np.abs(s - last).mean() < 1.2: continue
            last = s; fr.append((t, f.copy()))
        ks = retime([t for t, _ in fr]); gaps = np.diff(ks); print(name, len(fr), "images uniques sur", ks[-1] + 1, "trous", gaps[gaps > 1] - 1, flush=True)
        kt, kx = np.array(keys, float).T; g = np.linspace(kt[0], kt[-1], 400); sm = np.interp(g, kt, kx); r = 40
        sm = np.convolve(np.pad(sm, r, "edge"), np.hanning(2 * r + 1) / np.hanning(2 * r + 1).sum(), "valid")
        for (t, f), k in zip(fr, ks):
            tt = fr[0][0] + k / 25; u = min(1, k / ks[-1]); z = zoom[0] + (zoom[1] - zoom[0]) * u * u * (3 - 2 * u)
            ch = SH / z; cw = ch * CW / CH; cx = np.clip(np.interp(tt, g, sm) * SW / 400, cw / 2, SW - cw / 2); cy = ch / 2 + (SH - ch) * ya
            crop = lambda W, H, fl: cv2.warpAffine(f, np.float32([[W / cw, 0, W / 2 - cx * W / cw], [0, H / ch, H / 2 - cy * H / ch]]), (W, H), flags=fl, borderMode=cv2.BORDER_REPLICATE)
            big = crop(CW, CH, cv2.INTER_LANCZOS4); small = cv2.resize(crop(1216, 2160, cv2.INTER_LANCZOS4), (608, 1080), interpolation=cv2.INTER_AREA)
            up = cv2.resize(net(small), (CW, CH), interpolation=cv2.INTER_AREA)
            cv2.imwrite(f"{d}/{k:04d}.png", cv2.addWeighted(up, .72, big, .28, 0), [cv2.IMWRITE_PNG_COMPRESSION, 1])


def rife(a, *arg):
    b = os.path.abspath([r for r in glob.glob(f"{a.ai}/**/rife-ncnn-vulkan", recursive=True) if os.path.isfile(r)][0]); d = os.path.dirname(b)
    r = subprocess.run([b, *arg, "-m", d + "/rife-v4.6", "-g", "-1", "-j", "1:4:2"], capture_output=True, text=True, cwd=d); assert r.returncode == 0, r.stderr[-400:]


def interp(a):
    for name, *_, in SHOTS:
        if os.path.exists(f"{a.work}/{name}/ok"): continue
        mul = next(s[3] for s in SHOTS if s[0] == name); w = os.path.abspath(f"{a.work}/{name}"); have = sorted(int(f[:4]) for f in os.listdir(w + "/i") if f[4:] == ".png")
        for p, q in zip(have, have[1:]):                                                 # images manquees par la capture
            for k in range(p + 1, q): rife(a, "-0", f"{w}/i/{p:04d}.png", "-1", f"{w}/i/{q:04d}.png", "-o", f"{w}/i/{k:04d}.png", "-s", f"{(k - p) / (q - p):.4f}")
        n = have[-1] + 1; assert len(os.listdir(w + "/i")) == n; shutil.rmtree(w + "/o", ignore_errors=True); os.makedirs(w + "/o")
        print(name, n, "->", n * mul, flush=True)
        rife(a, "-i", w + "/i", "-o", w + "/o", "-n", str(n * mul), "-f", "%08d.jpg")
        assert sum(e.stat().st_size > 0 for e in os.scandir(w + "/o")) == n * mul; open(w + "/ok", "w").close()
    print("INTERP_OK", flush=True)


# ------------------------------------------------------------------ rendu
def plan(work):
    """(plan, premiere image, duree, fondu d'entree) ; intro 240 images + ralenti 1200 images."""
    n = {s[0]: len(os.listdir(f"{work}/{s[0]}/o")) - s[3] + 1 for s in SHOTS}
    return [("apporte", n["apporte"] - 240, 240, 0), ("souleve", 0, 396, 0), ("sourit", 0, 300, 0), ("heros", 0, 504, 0)], n


def gold(i, fade, force):
    """Poussiere d'or en suspension : grains flous qui derivent, plus rares devant le visage (centre de l'image)."""
    r = np.random.default_rng(7); N = 130; w, h = CW // 4, CH // 4; t = i / FPS; c = np.zeros((h, w), np.float32)
    x0, y0, vx, vy, R, ph, sp, B = (r.random(N) for _ in range(8)); R = .8 + 5.5 * R ** 5
    for k in range(N):
        x = ((x0[k] + (vx[k] - .5) * .05 * t) % 1.1 - .05) * w; y = ((y0[k] - (.015 + .04 * vy[k]) * t) % 1.1 - .05) * h
        d = min(1, ((x / w - .5) / .36) ** 2 + ((y / h - .40) / .28) ** 2)
        g = (.25 + .75 * B[k]) * (.55 + .45 * np.sin(ph[k] * 6.28 + t * (1 + 2 * sp[k]))) * d ** 2 / (1 + .10 * R[k] ** 2)
        cv2.circle(c, (int(x * 16), int(y * 16)), int(R[k] * 16), float(g), -1, cv2.LINE_8, 4)
    c = cv2.GaussianBlur(c, (0, 0), .9) + 1.6 * cv2.GaussianBlur(c, (0, 0), 5)
    return cv2.resize(c, (CW, CH), interpolation=cv2.INTER_CUBIC)[..., None] * np.float32([70, 170, 245]) * fade * force * .9


def look(im, i, total, noise, vig):
    im = im.astype(np.float32) / 255
    lo = cv2.resize(cv2.GaussianBlur(cv2.resize(im, (CW // 4, CH // 4), interpolation=cv2.INTER_AREA), (0, 0), 7), (CW, CH))
    im = im + .16 * (im - lo) + .30 * (im - cv2.GaussianBlur(im, (0, 0), 1.4))              # relief, puis nettete fine
    Y = (np.clip(im, 0, 1) @ np.float32([.114, .587, .299]))[..., None]
    im = Y + (im - Y) * .93 + np.float32([-.018, .002, .020]) * Y + np.float32([.010, .001, -.004]) * (1 - Y)
    im = im + .030 * np.sin((np.clip(im, 0, 1) - .5) * 2 * np.pi)
    q = cv2.resize(im, (CW // 8, CH // 8), interpolation=cv2.INTER_AREA)
    im = (im + cv2.resize(cv2.GaussianBlur(np.clip(q - .82, 0, 1), (0, 0), 8), (CW, CH)) * np.float32([.22, .30, .38])) * vig
    r = np.random.default_rng(i); y, x = r.integers(0, 128, 2)
    im = im + noise[y:y + CH, x:x + CW, None] * .010 * (.4 + 2.4 * np.clip(Y * (1 - Y), 0, .25))
    return im * min(1, i / 20, (total - 1 - i) / 50)


def chunk(j):
    work, a0, a1, seg = j; cv2.setNumThreads(1); pl, n = plan(work); total = sum(p[2] for p in pl)
    noise = np.random.default_rng(1).normal(0, 1, (CH + 128, CW + 128)).astype(np.float32); noise = noise + cv2.GaussianBlur(noise, (0, 0), 1.) * 2; noise /= noise.std()
    yy, xx = np.mgrid[-1:1:CH * 1j, -1:1:CW * 1j].astype(np.float32); vig = np.clip(1.04 - .17 * (xx ** 2 * .8 + yy ** 2), 0, 1)[..., None]
    enc = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", f"{CW}x{CH}", "-r", str(FPS), "-i", "-", "-vf",
                            "scale=out_color_matrix=bt709:out_range=tv", "-c:v", "libx264", "-preset", "fast", "-crf", "15", "-threads", "1", "-pix_fmt", "yuv420p",
                            "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-video_track_timescale", "15360", seg], stdin=subprocess.PIPE)
    get = lambda name, k: cv2.imread(f"{work}/{name}/o/{k + 1:08d}.jpg").astype(np.float32)
    starts = np.cumsum([0] + [p[2] for p in pl])
    for i in range(a0, a1):
        s = int(np.searchsorted(starts, i, "right") - 1); name, f0, _, fade = pl[s]; k = i - starts[s]; im = get(name, f0 + k)
        if k < fade:
            u = (k + 1) / (fade + 1); u = u * u * (3 - 2 * u); im = im * u + get(pl[s - 1][0], pl[s - 1][1] + pl[s - 1][2] + k) * (1 - u)
        if s >= 2: im = np.clip(im + gold(i, min(1, k / 40 + .35 * (s - 2)), 1.25 if s == 3 else 1), 0, 255)
        if s >= 1 and k < 24: im = im + (np.float32([215, 235, 255]) - im) * .75 * (1 - k / 24) ** 2          # flash sur le changement de vitesse
        enc.stdin.write((np.clip(look(im, i, total, noise, vig), 0, 1) * 255 + .5).astype(np.uint8).tobytes())
    enc.stdin.close(); assert enc.wait() == 0; return seg


def render(a):
    pl, n = plan(a.work); total = sum(p[2] for p in pl); print(pl, n, total / FPS, "s", flush=True)
    js = [(a.work, i, min(i + 60, total), f"{a.work}/r{i:05d}.mp4") for i in range(0, total, 60)]
    with Pool(os.cpu_count()) as p: segs = p.map(chunk, js, chunksize=1)
    open(f"{a.work}/l.txt", "w").write("".join(f"file '{os.path.abspath(s)}'\n" for s in segs))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", f"{a.work}/l.txt", "-c", "copy", "-movflags", "+faststart", a.out], check=True)
    for s in segs: os.remove(s)
    print("RENDER_OK", flush=True)


if __name__ == "__main__":
    p = argparse.ArgumentParser(); p.add_argument("cmd")
    for k in ("src", "ai", "work", "out"): p.add_argument("--" + k)
    a = p.parse_args(); globals()[a.cmd](a)
