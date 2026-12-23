#!/usr/bin/env python3
"""Edit ralenti facon "Golden Brown" : version longue 16:9 (1 min 58) + Short 9:16 (45 s).
Etapes : ai (Real-ESRGAN + RIFE x2, reprise possible) puis long / short.
  python3 ronaldo_golden_brown.py ai|long|short --src DIR --ai DIR --cache DIR [--out X.mp4] [--song X.mp3 --song-start 0] [--no-music]
DIR src : A,B (penalty, faute) C,D (trophee, pelouse) E,F (supporters, coup de sifflet), en .mp4
DIR ai  : g.pth, gw.pth (realesr-general[-wdn]-x4v3) et le dossier rife-ncnn-vulkan"""
import argparse, atexit, glob, os, pickle, shutil, subprocess, tempfile, time, zipfile
from collections import OrderedDict
from multiprocessing import Pool
import cv2
import numpy as np

FPS, SR = 30, 48000
SLOWED = 206 / 248                # version officielle "Slowed Down" : 4:08 au lieu de 3:26
Q = 60 / (188 * SLOWED)           # noire a ~156 BPM ; phrases de 13 temps (3+3+3+4) puis de 12
CRY = (78.55, 82.45)
CH = 1200                         # hauteur des images en cache
# source, debut, noires, options : v vitesse, x/y centre (debut, fin) ou cles, z zoom (debut, fin), g eclaircissement, t fondu d'entree (s), f flash dore
LONG = [
    ("C", 112.2, 13, dict(x=(.60, .62), y=.35, z=(1.0, 1.10), t=0)), ("F", 65.0, 13, dict(z=(1.0, 1.08), y=.6, g=1.5)),
    ("A", 19.6, 13, dict(z=(1.0, 1.08), y=.9)), ("B", 42.6, 6, dict(v=1, y=.8, f=1)), ("B", 9.2, 7, dict(y=.66, t=.25)),
    ("A", 67.0, 6, dict(y=.8, t=.25)), ("A", 21.7, 7, dict(z=(1.45, 1.6), x=(.58, .60), y=.25, t=.25)),
    ("A", 77.4, 13, dict(z=(1.0, 1.12), x=(.5, .62), y=1, t=.5)), ("A", 80.75, 12, dict(y=1, f=1)),
    ("A", 133.3, 6, dict(y=.6, t=.2)), ("A", 143.3, 6, dict(y=.6, t=.2)), ("A", 148.0, 12, dict(y=.2, z=(1, 1.05), f=1)),
    ("A", 150.3, 12, dict(v=1, y=.1, z=(1, 1.03), t=.15)), ("A", 140.6, 9, dict(y=.8, t=.3)),
    ("F", 13.13, 9, dict(y=.2, f=1)), ("F", 17.6, 6, dict(y=.6, t=.3)),
    ("F", 28.6, 12, dict(y=.2, z=(1.15, 1.0), t=.4)), ("F", 140.1, 12, dict(y=.3, g=1.35, z=(1, 1.08), t=.4)),
    ("F", 128.75, 12, dict(y=.4, g=1.15, t=.4)), ("F", 83.5, 12, dict(y=.5, g=1.6, z=(1.05, 1.12), x=(.6, .6), t=.5)),
    ("C", 40.3, 12, dict(y=.4, t=.5)), ("C", 56.9, 12, dict(y=.4, z=(1.0, 1.15), x=(.55, .62), t=.4)),
    ("C", 63.0, 12, dict(y=.3, f=1)), ("C", 71.0, 12, dict(y=.7, t=.5)), ("D", 125.75, 12, dict(y=.7, g=1.2, t=.5)),
    ("D", 135.7, 12, dict(y=.3, z=(1, 1.08), x=(.55, .58), t=.4)),     ("E", 24.6, 12, dict(y=.6, z=(1.05, 1.15), x=(.6, .68), t=.5)), ("C", 109.0, 12, dict(y=.3, z=(1.05, 1.18), x=(.6, .66), t=.5)),
    ("E", 12.3, 18, dict(y=.4, z=(1.0, 1.10), x=(.5, .52), t=.8)),
]
SHORT = [
    ("C", 112.6, 6, dict(x=(.62, .64), t=0)), ("A", 20.5, 7, dict(x=(.58, .60), z=(1, 1.08), t=.25)),
    ("B", 43.0, 6, dict(v=1, x=(.45, .47), f=1)), ("F", 65.4, 7, dict(x=(.63, .68), g=1.5, t=.3)),
    ("A", 77.4, 13, dict(x=[(0, .36), (.30, .36), (.55, .70), (.8, .76)], z=(1.24, 1.28), y=1, t=.4)),
    ("A", 80.8, 7, dict(x=[(0, .34), (.22, .39), (.35, .46), (.52, .60), (.71, .64), (.9, .58), (1, .55)], z=(1.13, 1.15), y=1, f=1)),
    ("A", 133.3, 6, dict(x=(.54, .53), t=.15)),
    ("A", 148.4, 6, dict(x=(.52, .57), f=1)), ("A", 150.4, 7, dict(v=1, x=(.57, .68), t=.15)),
    ("F", 140.4, 6, dict(x=(.52, .52), g=1.35, t=.25)), ("F", 129.8, 7, dict(x=(.62, .60), g=1.15, t=.25)),
    ("C", 63.3, 6, dict(x=(.58, .52), f=1)), ("D", 136.2, 7, dict(x=(.62, .66), t=.3)),
    ("F", 84.0, 6, dict(x=(.68, .60), g=1.6, t=.3)), ("C", 57.5, 7, dict(x=(.70, .68), z=(1, 1.08), t=.3)),
    ("C", 109.0, 13, dict(x=(.64, .68), z=(1, 1.1), t=.4)),
]


def timeline(edl):
    out, b = [], 0
    for i, (s, st, n, o) in enumerate(edl):
        f0, f1 = round(b * Q * FPS), round((b + n) * Q * FPS); b += n
        tail = round(edl[i + 1][3].get("t", 0) * FPS) if i + 1 < len(edl) else 0     # matiere pour le fondu suivant
        out.append(dict(src=s, a=round(st * FPS), f0=f0, n=f1 - f0, tail=tail, v=o.get("v", .5), o=o))
    return out


def covered(cache):
    """Segments deja agrandis : dossiers SOURCE_debut_fin complets (images i/ ou resultat ok)."""
    out = []
    for d in glob.glob(f"{cache}/[A-F]_*_*"):
        s, a, e = os.path.basename(d).split("_"); a, e = int(a), int(e)
        if os.path.exists(d + "/ok") or (os.path.isdir(d + "/i") and len(os.listdir(d + "/i")) == e - a): out.append((s, a, e))
    return out


def missing(cache, clips):
    """Plages d'images source (30 i/s) encore a traiter ; une image de recouvrement pour l'interpolation."""
    need, have, out = {}, covered(cache), []
    for c in clips:
        need.setdefault(c["src"], []).append((c["a"], c["a"] + int((c["n"] + c["tail"]) * c["v"]) + 2))
    for s, rs in need.items():
        merged = []
        for a, e in sorted(rs):
            if merged and a <= merged[-1][1]: merged[-1][1] = max(merged[-1][1], e)
            else: merged.append([a, e])
        for cur, e in merged:
            while cur < e - 1:
                h = [x for x in have if x[0] == s and x[1] <= cur < x[2] - 1]
                if h: cur = max(x[2] for x in h) - 1; continue
                nx = min([x[1] for x in have if x[0] == s and x[1] > cur] + [e - 1]); end = min(nx + 1, e)
                out.append((s, cur, end)); cur = end - 1
    return out


# ------------------------------------------------------------------ IA
def load_pth(p):
    z = zipfile.ZipFile(p); root = z.namelist()[0].split("/")[0]
    class U(pickle.Unpickler):                       # liste blanche : aucun code du fichier n'est execute
        def find_class(self, m, n):
            ok = {"OrderedDict": OrderedDict, "FloatStorage": np.float32,
                  "_rebuild_tensor_v2": lambda st, off, size, stride, *a: st[off:off + int(np.prod(size))].reshape(size)}
            if n in ok: return ok[n]
            raise pickle.UnpicklingError(m + "." + n)
        def persistent_load(self, pid): return np.frombuffer(z.read(f"{root}/data/{pid[2]}"), pid[1])
    d = U(z.open(f"{root}/data.pkl")).load(); return d.get("params", d)


def build_sr(h, w, d, dn=.5):
    import openvino as ov
    from openvino import opset13 as op
    a, b = load_pth(f"{d}/g.pth"), load_pth(f"{d}/gw.pth"); P = {k: (dn * a[k] + (1 - dn) * b[k]).astype(np.float32) for k in a}
    x = inp = op.parameter([1, 3, h, w], np.float32)
    for i in sorted({int(k.split(".")[1]) for k in P}):
        W = P[f"body.{i}.weight"]
        if W.ndim == 4: x = op.add(op.convolution(x, op.constant(W), [1, 1], [1, 1], [1, 1], [1, 1]), op.constant(P[f"body.{i}.bias"].reshape(1, -1, 1, 1)))
        else: x = op.prelu(x, op.constant(W))
    r = op.interpolate(inp, op.constant(np.array([h * 4, w * 4], np.int64)), mode="nearest", shape_calculation_mode="sizes",
                       axes=op.constant(np.array([2, 3], np.int64)), coordinate_transformation_mode="asymmetric", nearest_mode="floor")
    c = ov.Core().compile_model(ov.Model([op.add(op.depth_to_space(x, "depth_first", 4), r)], [inp]), "CPU",
                                {"INFERENCE_PRECISION_HINT": "bf16", "PERFORMANCE_HINT": "LATENCY"})
    def run(bgr):
        t = bgr[..., ::-1].astype(np.float32).transpose(2, 0, 1)[None] / 255
        return (np.clip(c([t])[0][0].transpose(1, 2, 0)[..., ::-1], 0, 1) * 255 + .5).astype(np.uint8)
    return run


def ai(a):
    from concurrent.futures import ThreadPoolExecutor
    clips = (timeline(SHORT) if a.only != "long" else []) + (timeline(LONG) if a.only != "short" else [])
    slow = [(c["src"], c["a"], c["a"] + int((c["n"] + c["tail"]) * c["v"])) for c in clips if c["v"] != 1]
    pool, jobs = ThreadPoolExecutor(1), []; atexit.register(pool.shutdown, cancel_futures=True)
    segs, nets = missing(a.cache, clips), {}; total = sum(e - s for _, s, e in segs); done = 0; t0 = time.time(); print("images :", total, flush=True)
    rife = glob.glob(f"{a.ai}/**/rife-ncnn-vulkan", recursive=True); rife = os.path.abspath([r for r in rife if os.path.isfile(r)][0])
    needs = lambda s, st, en: any(q[0] == s and q[1] < en and q[2] > st for q in slow)
    for s, st, en in covered(a.cache):
        d = os.path.abspath(f"{a.cache}/{s}_{st}_{en}")
        if not os.path.exists(d + "/ok") and any(c["src"] == s and c["a"] < en and c["a"] + (c["n"] + c["tail"]) * c["v"] + 2 > st for c in clips): jobs.append(pool.submit(interp, rife, d, en - st, needs(s, st, en)))
    for s, st, en in segs:
        d = os.path.abspath(f"{a.cache}/{s}_{st}_{en}"); done += en - st
        shutil.rmtree(d, ignore_errors=True); os.makedirs(d + "/i"); os.makedirs(d + "/o"); p = f"{a.src}/{s}.mp4"
        w, h = map(int, subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "v", "-show_entries", "stream=width,height",
                                                 "-of", "csv=p=0", p], text=True).strip().split(",")[:2])
        W = round(CH * w / h / 2) * 2; sw = round(540 * w / h / 2) * 2
        if sw not in nets: nets[sw] = build_sr(540, sw, a.ai)
        dec = subprocess.Popen(["ffmpeg", "-v", "error", "-ss", f"{st / FPS:.5f}", "-i", p, "-an", "-vf", f"fps={FPS}", "-frames:v",
                                str(en - st), "-pix_fmt", "bgr24", "-f", "rawvideo", "-"], stdout=subprocess.PIPE)
        for i in range(en - st):
            f = np.frombuffer(dec.stdout.read(w * h * 3), np.uint8).reshape(h, w, 3)
            up = cv2.resize(nets[sw](cv2.resize(f, (sw, 540), interpolation=cv2.INTER_AREA)), (W, CH), interpolation=cv2.INTER_AREA)
            up = cv2.addWeighted(up, .72, cv2.resize(f, (W, CH), interpolation=cv2.INTER_LANCZOS4), .28, 0)   # fidelite a l'original
            cv2.imwrite(f"{d}/i/{i + 1:08d}.jpg", up, [cv2.IMWRITE_JPEG_QUALITY, 96])
        dec.stdout.close(); dec.wait()
        print(f"agrandi {done}/{total} {s}{st} {time.time() - t0:.0f}s", flush=True)
        jobs.append(pool.submit(interp, rife, d, en - st, needs(s, st, en)))
    for j in jobs: j.result()
    print(f"termine {time.time() - t0:.0f}s", flush=True)


def stripes(im):
    """Rapport contours horizontaux / verticaux : explose si l'image est decalee ligne par ligne."""
    g = cv2.cvtColor(im, cv2.COLOR_BGR2GRAY).astype(np.float32); return np.abs(np.diff(g, axis=0)).mean() / (np.abs(np.diff(g, axis=1)).mean() + 1e-3)


def interp(rife, d, n, needed):
    """Double la cadence (RIFE v4.6) ; simple copie si tous les plans du segment sont a vitesse 1."""
    if needed:
        # le mode CPU decale les lignes si la taille n'est pas multiple de 32 : bords ajoutes puis recoupes
        for q in ("/p", "/r"): shutil.rmtree(d + q, ignore_errors=True); os.makedirs(d + q)
        for i in range(1, n + 1):
            im = cv2.imread(f"{d}/i/{i:08d}.jpg"); h, w = im.shape[:2]
            cv2.imwrite(f"{d}/p/{i:08d}.jpg", cv2.copyMakeBorder(im, 0, -h % 32, 0, -w % 32, cv2.BORDER_REPLICATE), [cv2.IMWRITE_JPEG_QUALITY, 97])
        r = subprocess.run([rife, "-i", d + "/p", "-o", d + "/r", "-m", os.path.dirname(rife) + "/rife-v4.6", "-g", "-1", "-j", "1:4:2", "-f", "%08d.jpg"],
                           capture_output=True, text=True, cwd=os.path.dirname(rife))
        assert r.returncode == 0 and len(os.listdir(d + "/r")) == 2 * n, r.stderr[-500:]
        for i in range(1, n + 1):
            src = f"{d}/i/{i:08d}.jpg"; im = cv2.imread(f"{d}/r/{2 * i:08d}.jpg"); assert im is not None, (d, i)
            im = im[:h, :w]; assert stripes(im) < 1.6 * stripes(cv2.imread(src)) + .3, f"image rayee {d} {i}"
            shutil.copy(src, f"{d}/o/{2 * i - 1:08d}.jpg"); assert cv2.imwrite(f"{d}/o/{2 * i:08d}.jpg", im, [cv2.IMWRITE_JPEG_QUALITY, 96])
        shutil.rmtree(d + "/p"); shutil.rmtree(d + "/r")
    else:
        for i in range(1, n + 1):
            shutil.copy(f"{d}/i/{i:08d}.jpg", f"{d}/o/{2 * i - 1:08d}.jpg"); shutil.copy(f"{d}/i/{i:08d}.jpg", f"{d}/o/{2 * i:08d}.jpg")
    shutil.rmtree(d + "/i"); open(d + "/ok", "w").close()


# ------------------------------------------------------------------ image
def source(cache, c, j):
    x2 = round((c["a"] + j * c["v"]) * 2)
    for s, a, e in covered(cache):
        if s == c["src"] and 2 * a <= x2 <= 2 * (e - 1): return cv2.imread(f"{cache}/{s}_{a}_{e}/o/{x2 - 2 * a + 1:08d}.jpg")
    raise KeyError((c, j))


def frame(cache, c, j, W, H):
    im = source(cache, c, j); h, w = im.shape[:2]; o = c["o"]; p = min(1, j / max(1, c["n"] - 1)); e = p * p * (3 - 2 * p)
    z0, z1 = o.get("z", (1.0, 1.05)); z = z0 + (z1 - z0) * p
    k = o.get("x", (.5, .5)); x = np.interp(p, *zip(*k)) if isinstance(k, list) else k[0] + (k[1] - k[0]) * e
    cw = min(w, h * W / H) / z; ch = cw * H / W
    cx = np.clip(x * w, cw / 2, w - cw / 2); cy = ch / 2 + (h - ch) * o.get("y", .5); s = W / cw
    im = cv2.warpAffine(im, np.float32([[s, 0, W / 2 - s * cx], [0, s, H / 2 - s * cy]]), (W, H), flags=cv2.INTER_LANCZOS4, borderMode=cv2.BORDER_REPLICATE)
    # matiere : contours fins, modele de la peau et du tissu (contraste local)
    im = cv2.addWeighted(im, 1.32, cv2.GaussianBlur(im, (0, 0), 1.5), -.32, 0)
    q = cv2.resize(im, (W // 4, H // 4), interpolation=cv2.INTER_AREA)
    lo = cv2.resize(cv2.GaussianBlur(q, (0, 0), 4), (W, H)); im = cv2.addWeighted(im, 1.16, lo, -.16, 0).astype(np.float32) / 255
    im = 1 - (1 - np.clip(im, 0, 1)) ** o["g"] if "g" in o else im
    # etalonnage ambre : ombres froides legeres, hautes lumieres dorees, noirs adoucis
    Y = im @ np.float32([.114, .587, .299]); Y = Y[..., None]; im = Y + (im - Y) * .80
    im = im + (np.float32([-.120, .008, .075]) * Y + np.float32([.018, .002, -.008]) * (1 - Y)) * np.minimum(1, 4 * Y + .3)
    im = im + .025 * np.sin((im - .5) * 2 * np.pi); im = .018 + im * .93
    glow = cv2.resize(cv2.GaussianBlur(np.clip(cv2.resize(im, (W // 8, H // 8), interpolation=cv2.INTER_AREA) - .80, 0, 1), (0, 0), 9), (W, H))
    return im + glow * np.float32([.15, .32, .50])


def render(job):
    cache, tl, i, W, H, seg, last = job; cv2.setNumThreads(1); c = tl[i]; prev = tl[i - 1] if i else None
    enc = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                            "-vf", "scale=out_color_matrix=bt709:out_range=tv", "-c:v", "libx264", "-preset", "fast", "-crf", "17", "-maxrate", "30M",
                            "-bufsize", "45M", "-threads", "1", "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709",
                            "-color_trc", "bt709", "-video_track_timescale", "15360", seg], stdin=subprocess.PIPE)
    rng = np.random.default_rng(i); g = rng.normal(0, 1, (H + 128, W + 128)).astype(np.float32)
    g = .55 * g + .9 * cv2.GaussianBlur(g, (0, 0), 1.0) * 2.2; g /= g.std()          # grain argentique fin
    yy, xx = np.mgrid[-1:1:H * 1j, -1:1:W * 1j].astype(np.float32); vig = np.clip(1.06 - .20 * (xx ** 2 + yy ** 2), 0, 1)[..., None]
    nt = round(c["o"].get("t", 0) * FPS)
    for j in range(c["n"]):
        im = frame(cache, c, j, W, H)
        if j < nt:
            a = (j + 1) / (nt + 1); a = a * a * (3 - 2 * a); im = im * a + frame(cache, prev, prev["n"] + j, W, H) * (1 - a)
        im = im * vig
        if c["o"].get("f") and j < 14: a = .80 * (1 - j / 14) ** 2; im = im * (1 - a) + np.float32([.72, .90, 1.]) * a
        T = c["f0"] + j
        if T < 24: im = im * (T / 24)
        if last - T < 60: im = im * ((last - 1 - T) / 60)
        gx, gy = rng.integers(0, 128, 2); Y = im[..., 1:2]
        im = im + g[gy:gy + H, gx:gx + W, None] * .016 * (.35 + 2.6 * np.clip(Y * (1 - Y), 0, .25)) * min(1, T / 24, (last - T) / 60)
        enc.stdin.write((np.clip(im, 0, 1) * 255 + .5).astype(np.uint8).tobytes())
    enc.stdin.close(); assert enc.wait() == 0
    return seg


# ------------------------------------------------------------------ son
def pcm(p, st, d):
    return np.frombuffer(subprocess.check_output(["ffmpeg", "-v", "error", "-ss", f"{st:.4f}", "-t", f"{d:.4f}", "-i", p, "-vn", "-ac", "2", "-ar",
                                                  str(SR), "-f", "f32le", "-"]), np.float32).reshape(-1, 2).copy()


def waltz(total):
    """Valse originale provisoire au clavecin (ce n'est PAS Golden Brown)."""
    from ronaldo_imitadora_edit import add, pluck
    buf = np.zeros((int((total + 3) * SR), 2)); f = lambda m: 440 * 2 ** ((m - 69) / 12)
    ch = [(50, 57, 62, 65), (46, 58, 62, 65), (53, 57, 60, 65), (48, 55, 60, 64)]; pat = [1, 3, 2]; mel = [77, 74, 72, 69, 70, 72, 74, 72]
    for b in range(int(total / Q) + 1):
        c = ch[(b // 6) % 4]; T = b * Q
        for k in range(2):
            p = pluck(f(c[pat[b % 3]] + 12 * k), 1.4, .95, b * 2 + k); add(buf, np.stack([p * (.7 - .3 * k), p * (.4 + .3 * k)], 1), T + .004 * k, .22)
        if b % 3 == 0:
            p = pluck(f(c[0] - 12), 1.6, .35, b); add(buf, np.stack([p, p], 1), T, .45)
        if b % 6 == 0 and b >= 24:
            p = pluck(f(mel[(b // 6) % 8]), 2.0, .8, b); add(buf, np.stack([p * .5, p * .8], 1), T, .3)
    return buf[:int(total * SR)]


def mixdown(tl, a, total, out):
    from ronaldo_imitadora_edit import add, db, rms
    N = int(total * SR); ax = np.arange(N) / SR; cry = np.zeros((N, 2)); mus = np.zeros((N, 2))
    c = next(c for c in tl if c["src"] == "A" and c["a"] == round(77.4 * FPS))
    goal = c["f0"] / FPS + (78.8 - 77.4) * 2; T = goal - (78.8 - CRY[0])                # cri a vitesse reelle sur l'image ralentie
    x = pcm(f"{a.src}/A.mp4", CRY[0], CRY[1] - CRY[0]); x = np.tanh(x * db(-15) / rms(x)); L = len(x)
    x *= np.interp(np.arange(L), [0, 2000, L - .8 * SR, L], [0, 1, 1, 0])[:, None]
    ir = np.random.default_rng(0).normal(0, 1, (int(1.8 * SR), 2)) * np.exp(-np.arange(int(1.8 * SR)) / (.42 * SR))[:, None]; n = L + len(ir)
    wet = np.fft.irfft(np.fft.rfft(x, n, axis=0) * np.fft.rfft(ir, n, axis=0), n, axis=0); wet *= .35 * rms(x) / rms(wet)
    add(cry, x, T); add(cry, wet, T)                                                      # reverberation de stade
    if not a.no_music:
        m = pcm(a.song, a.song_start, total) if a.song else waltz(total); add(mus, m * db(-15) / rms(m), 0)
    duck = np.interp(ax, [0, .3, T - .6, T, T + 3.0, T + 4.6, total - 3, total], [0, 1, 1, .32, .32, 1, 1, 0])
    mix = np.tanh((cry + mus * duck[:, None]) * 1.05) * .78
    p = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", out], stdin=subprocess.PIPE)
    p.communicate(mix.astype(np.float32).tobytes()); assert p.returncode == 0; print(f"but {goal:.2f}s cri {T:.2f}-{T + 3.9:.2f}s total {total:.2f}s")


def main():
    p = argparse.ArgumentParser(); p.add_argument("cmd", choices=["ai", "long", "short"])
    for k in ("src", "ai", "cache", "out", "song", "video"): p.add_argument("--" + k)
    p.add_argument("--only", choices=["long", "short"]); p.add_argument("--song-start", type=float, default=0.); p.add_argument("--no-music", action="store_true"); a = p.parse_args()
    if a.cmd == "ai": return ai(a)
    tl = timeline(LONG if a.cmd == "long" else SHORT); W, H = (2560, 1440) if a.cmd == "long" else (1440, 2560); last = tl[-1]["f0"] + tl[-1]["n"]
    with tempfile.TemporaryDirectory(dir=a.cache) as d:
        mixdown(tl, a, last / FPS, f"{d}/m.wav"); vin = ["-i", a.video]
        if not a.video:
            with Pool(os.cpu_count()) as pool:
                segs = pool.map(render, [(a.cache, tl, i, W, H, f"{d}/{i:02d}.mp4", last) for i in range(len(tl))], chunksize=1)
            open(f"{d}/l.txt", "w").write("".join(f"file '{os.path.abspath(s)}'\n" for s in segs)); vin = ["-f", "concat", "-safe", "0", "-i", f"{d}/l.txt"]
        subprocess.run(["ffmpeg", "-v", "error", "-y", *vin, "-i", f"{d}/m.wav", "-map", "0:v", "-map", "1:a", "-c:v", "copy", "-c:a", "aac",
                        "-b:a", "320k", "-t", f"{last / FPS:.4f}", "-movflags", "+faststart", a.out], check=True)


if __name__ == "__main__":
    main()
