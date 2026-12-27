"""Sculpte le monstre (champs de distance -> maillage) et écrit src/client/Flesh/*.luau
Lancer : pip install numpy scikit-image fast-simplification && python3 tools/sculpt.py
Repère de chaque membre : x à droite, y en haut, avant vers -z, centre du membre à l'origine."""
import base64, json, os, sys
import numpy as np
from skimage.measure import marching_cubes
import fast_simplification

V = lambda *a: np.array(a, float)

def noise(p, freq, seed):
    """Bruit de valeur 3D lissé"""
    q = p * freq + seed * 17.3
    i = np.floor(q).astype(np.int64); f = q - i; f = f * f * (3 - 2 * f)
    def h(o):
        n = (i[..., 0] + o[0]) * 374761393 + (i[..., 1] + o[1]) * 668265263 + (i[..., 2] + o[2]) * 1274126177 + seed * 974711
        n = (n ^ (n >> 13)) * 1274126177
        return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0
    r = 0
    for x in (0, 1):
        for y in (0, 1):
            for z in (0, 1):
                w = (f[..., 0] if x else 1 - f[..., 0]) * (f[..., 1] if y else 1 - f[..., 1]) * (f[..., 2] if z else 1 - f[..., 2])
                r = r + w * h((x, y, z))
    return r

def fbm(p, freq, seed):
    return sum(noise(p, freq * 2 ** o, seed + o) * 0.5 ** o for o in range(3)) / 1.75

def ell(p, c, r):
    k0 = np.linalg.norm((p - c) / r, axis=-1); k1 = np.linalg.norm((p - c) / (r * r), axis=-1)
    return k0 * (k0 - 1) / np.maximum(k1, 1e-6)

def cap(p, a, b, ra, rb=None):
    rb = ra if rb is None else rb
    ab = b - a; t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    return np.linalg.norm(p - a - t[..., None] * ab, axis=-1) - (ra + (rb - ra) * t)

def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)

def carve(a, b, k):
    return -smin(-a, b, k)

def join(k, *fields):
    d = fields[0]
    for f in fields[1:]:
        d = smin(d, f, k)
    return d

def path(p, points, r0, r1, k=0.03):
    n = len(points) - 1
    return join(k, *[cap(p, points[i], points[i + 1], r0 + (r1 - r0) * i / n, r0 + (r1 - r0) * (i + 1) / n) for i in range(n)])

S = (-1, 1)

def row(p, y, sign, count, width, depth, front, seed):
    """Une rangée de dents en arc : fines, inégales, de travers"""
    rng = np.random.default_rng(seed); d = np.full(p.shape[:-1], 9.0)
    for i in range(count):
        a = (i / (count - 1) - 0.5) * 2.5
        base = V(np.sin(a) * width, y, front - np.cos(a) * depth)
        long = rng.uniform(0.13, 0.23) * (1.35 if i % 4 == 1 else 1)
        tip = base + V(rng.uniform(-0.05, 0.05), sign * long, rng.uniform(-0.05, 0.03))
        d = np.minimum(d, cap(p, base, tip, 0.042, 0.012))
    return d

def head(p):
    d = join(0.12, ell(p, V(0, 0.32, 0.1), V(0.66, 0.72, 0.8)), ell(p, V(0, -0.12, -0.28), V(0.47, 0.5, 0.46)))
    d = smin(d, ell(p, V(0, -0.4, -0.5), V(0.31, 0.17, 0.3)), 0.1)
    for s in S:
        d = smin(d, cap(p, V(s * 0.08, 0.2, -0.76), V(s * 0.48, 0.42, -0.5), 0.085, 0.06), 0.07)
        d = smin(d, path(p, [V(s * 0.24, -0.14, -0.7), V(s * 0.5, -0.06, -0.42), V(s * 0.62, 0.04, 0.05)], 0.065, 0.05), 0.05)
        d = smin(d, ell(p, V(s * 0.68, 0, 0.12), V(0.06, 0.2, 0.13)), 0.05)
    d = smin(d, cap(p, V(0, 0.22, -0.74), V(0, 0.02, -0.82), 0.055, 0.035), 0.05)
    for s in S:
        d = carve(d, ell(p, V(s * 0.265, 0.12, -0.72), V(0.185 + 0.015 * s, 0.165, 0.26)), 0.05)
        d = carve(d, ell(p, V(s * 0.055, -0.13, -0.82), V(0.05, 0.11, 0.14)), 0.03)
        d = carve(d, ell(p, V(s * 0.6, -0.32, -0.3), V(0.17, 0.24, 0.32)), 0.1)
        d = carve(d, ell(p, V(s * 0.78, 0.3, -0.3), V(0.14, 0.26, 0.3)), 0.12)
    d = carve(d, ell(p, V(0, -0.66, -0.38), V(0.27, 0.22, 0.4)), 0.05)
    # Rides : front, coins des yeux, lèvre retroussée
    wrinkle = np.sin(p[..., 1] * 62 + 3.5 * np.abs(p[..., 0]) + 5 * noise(p, 3, 4)) * np.exp(-((p[..., 1] - 0.5) / 0.16) ** 2)
    lips = np.sin(p[..., 0] * 70 + 2 * noise(p, 5, 8)) * np.exp(-((p[..., 1] + 0.42) / 0.08) ** 2)
    d = d + (wrinkle * 0.008 + lips * 0.012) * (p[..., 2] < -0.3) + (fbm(p, 6, 1) - 0.5) * 0.035
    return d, row(p, -0.47, -1, 13, 0.27, 0.3, -0.42, 3)

def jaw(p):
    d = None
    for s in S:
        f = path(p, [V(s * 0.52, -0.02, 0.02), V(s * 0.5, -0.5, -0.02), V(s * 0.36, -0.74, -0.38), V(0, -0.84, -0.74)], 0.095, 0.115, 0.08)
        d = f if d is None else smin(d, f, 0.08)
    d = smin(d, ell(p, V(0, -0.86, -0.34), V(0.3, 0.075, 0.36)), 0.1)
    d = smin(d, ell(p, V(0, -0.73, -0.34), V(0.13, 0.07, 0.33)), 0.03)
    for s in S:
        d = smin(d, cap(p, V(s * 0.3, -0.9, -0.3), V(s * 0.16, -1.25, 0.15), 0.05, 0.04), 0.06)
    d = d + (fbm(p, 6, 2) - 0.5) * 0.04
    return d, row(p, -0.74, 1, 11, 0.24, 0.29, -0.4, 9)

def chest(p):
    d = join(0.2, ell(p, V(0, 0.3, 0.04), V(0.83, 0.9, 0.475)), ell(p, V(0, -0.8, 0.14), V(0.36, 0.7, 0.26)))
    d = carve(d, ell(p, V(0, -0.72, -0.42), V(0.5, 0.52, 0.34)), 0.12)
    for s in S:
        for i in range(8):
            y = 0.78 - i * 0.185; w = 0.82 - max(0, i - 4) * 0.075; reach = 0.1 if i < 6 else 0.34
            pts = []
            for a in np.linspace(-1.25, 1.45 - (reach - 0.1) * 2.2, 8):
                pts.append(V(s * np.cos(a) * w, y - 0.13 * np.sin(a) - 0.05, 0.04 - np.sin(a) * 0.47))
            d = smin(d, path(p, pts, 0.05, 0.045), 0.035)
        d = smin(d, path(p, [V(s * 0.06, 0.92, -0.38), V(s * 0.45, 1.0, -0.34), V(s * 0.95, 0.88, -0.05)], 0.055, 0.075), 0.05)
        d = smin(d, ell(p, V(s * 0.98, 0.76, 0), V(0.27, 0.32, 0.28)), 0.12)
        d = smin(d, cap(p, V(s * 0.75, 0.95, 0.1), V(s * 0.12, 1.3, 0.05), 0.13, 0.1), 0.12)
        d = smin(d, cap(p, V(s * 0.1, 0.95, -0.36), V(s * 0.24, 1.75, -0.12), 0.035, 0.045), 0.04)
        d = smin(d, path(p, [V(s * 0.72, 0.8, 0.36), V(s * 0.28, 0.75, 0.5), V(s * 0.4, 0.1, 0.46), V(s * 0.72, 0.8, 0.36)], 0.06, 0.05), 0.07)
    d = smin(d, cap(p, V(0, 0.85, 0.05), V(0, 1.8, -0.1), 0.2, 0.17), 0.12)
    d = smin(d, cap(p, V(0, 0.85, -0.4), V(0, -0.05, -0.47), 0.06, 0.04), 0.05)
    for i in range(12):
        d = smin(d, ell(p, V(0, 1.4 - i * 0.24, 0.5 - 0.02 * abs(i - 5) - (0.3 if i < 2 else 0.1 * (i > 8))), V(0.075, 0.09, 0.14)), 0.05)
    d = d + (fbm(p, 5, 5) - 0.5) * 0.045
    return d, None

def pelvis(p):
    d = join(0.15, ell(p, V(0, -0.2, 0.05), V(0.5, 0.32, 0.36)), cap(p, V(0, 0, 0.14), V(0, 0.75, 0.12), 0.26, 0.24))
    for s in S:
        d = smin(d, path(p, [V(s * 0.1, 0.02, 0.36), V(s * 0.55, 0.24, 0.16), V(s * 0.6, 0.12, -0.2), V(s * 0.18, -0.34, -0.3)], 0.09, 0.07), 0.08)
        d = smin(d, ell(p, V(s * 0.46, -0.32, 0), V(0.27, 0.3, 0.29)), 0.1)
    d = carve(d, ell(p, V(0, 0.12, -0.36), V(0.34, 0.3, 0.2)), 0.1)
    # Pagne déchiré : bandes de tissu
    cloth = join(0.05, ell(p, V(0, -0.42, 0), V(0.62, 0.3, 0.42)), ell(p, V(0, -0.72, -0.05), V(0.4, 0.36, 0.3)))
    cloth = cloth + np.sin(p[..., 0] * 26 + 4 * noise(p, 3, 2)) * 0.025 + (fbm(p, 5, 6) - 0.5) * 0.07
    return d + (fbm(p, 5, 7) - 0.5) * 0.045, None, cloth

def limb(length, thick, twin, seed):
    h = length / 2
    def f(p):
        d = cap(p, V(0, h, 0), V(0, -h, 0), thick * 0.8, thick * 0.62)
        if twin:  # radius et cubitus visibles sous la peau
            d = join(0.05, cap(p, V(-0.07, h, 0), V(-0.09, -h, 0), 0.095, 0.075), cap(p, V(0.08, h, 0.03), V(0.07, -h, -0.02), 0.08, 0.085))
            d = smin(d, ell(p, V(0, h * 0.45, 0.02), V(thick * 0.8, h * 0.45, thick * 0.9)), 0.08)
        else:
            d = smin(d, ell(p, V(0, h * 0.25, -0.03), V(thick * 0.98, h * 0.5, thick * 1.05)), 0.1)
        d = join(0.09, d, ell(p, V(0, h, 0), V(thick * 1.12, thick * 1.05, thick * 1.12)), ell(p, V(0, -h, 0), V(thick * 0.98, thick * 0.95, thick)))
        for a, r in ((0.6, 0.028), (2.4, 0.024), (4.1, 0.026)):  # tendons
            c = V(np.cos(a), 0, np.sin(a)) * thick * 0.82
            d = smin(d, path(p, [c + V(0, h * 0.85, 0), c * 1.12 + V(0, 0, 0), c * 0.8 + V(0, -h * 0.9, 0)], r, r), 0.035)
        d = d + np.sin(p[..., 1] * 48 + 6 * noise(p, 3, seed)) * 0.006 * np.exp(-((np.abs(p[..., 1]) - h) / 0.22) ** 2)
        return d + (fbm(p, 5, seed) - 0.5) * 0.045, None
    return f

def hand(p):
    d = join(0.08, cap(p, V(0, 0.4, 0), V(0, 0.1, 0), 0.14, 0.16), ell(p, V(0, -0.08, 0), V(0.3, 0.32, 0.13)))
    claw = np.full(p.shape[:-1], 9.0)
    fingers = [(-0.23, -0.3, 1.0), (-0.08, -0.36, 1.18), (0.08, -0.36, 1.1), (0.23, -0.3, 0.9), (0.3, 0.05, 0.75)]
    for i, (x, y, k) in enumerate(fingers):
        spread = x * 0.55 if i < 4 else 0.42
        pts = [V(x, y, 0), V(x + spread * 0.35 * k, y - 0.42 * k, 0.04), V(x + spread * 0.6 * k, y - 0.78 * k, -0.06), V(x + spread * 0.72 * k, y - 1.04 * k, -0.2)]
        d = smin(d, path(p, pts, 0.062, 0.042, 0.02), 0.045)
        d = smin(d, cap(p, V(x * 0.5, 0.2, -0.08), pts[0] + V(0, 0, -0.06), 0.028), 0.04)
        for q in pts[:3]:
            d = smin(d, ell(p, q, V(0.078, 0.075, 0.082)), 0.03)
        claw = np.minimum(claw, cap(p, pts[3], pts[3] + V(spread * 0.05, -0.3 * k, -0.17), 0.045, 0.008))
    return d + (fbm(p, 8, 11) - 0.5) * 0.022, claw

def foot(p):
    d = join(0.1, ell(p, V(0, 0.08, 0.28), V(0.19, 0.2, 0.26)), cap(p, V(0, 0.1, 0.15), V(0, -0.05, -0.4), 0.17, 0.12))
    claw = np.full(p.shape[:-1], 9.0)
    for x, k in ((-0.2, 0.9), (-0.07, 1.05), (0.07, 1), (0.2, 0.85)):
        a, b = V(x * 0.7, -0.02, -0.3), V(x * 1.25, -0.1, -0.42 - 0.34 * k)
        d = smin(d, cap(p, a, b, 0.075, 0.055), 0.05)
        claw = np.minimum(claw, cap(p, b, b + V(0, -0.06, -0.24), 0.048, 0.01))
    return d + (fbm(p, 7, 12) - 0.5) * 0.03, claw

def hair(p):
    """Mèches filasses, clairsemées, dont quelques-unes devant le visage"""
    rng = np.random.default_rng(6); d = np.full(p.shape[:-1], 9.0)
    for i in range(46):
        a = rng.uniform(-0.35, np.pi + 0.35) if i < 38 else -np.pi / 2 + rng.uniform(-0.75, 0.75)
        top = rng.uniform(0.55, 0.95); side = V(np.cos(a), 0, np.sin(a))
        r = V(0.62, 0, 0.76) if i < 38 else V(0.6, 0, 0.72)
        long = rng.uniform(1.1, 2.5) if i < 38 else rng.uniform(0.55, 1.35)
        x = side * r; pts = [V(x[0] * 0.35, 1.02, x[2] * 0.35 + 0.1), V(x[0] * 0.85, top, x[2] * 0.85 + 0.06)]
        drift = rng.uniform(-0.1, 0.1)
        for k in range(1, 9):
            t = k / 8; wave = 0.035 * np.sin(k * 0.9 + i)
            pts.append(V(x[0] * 1.1 + drift * t + wave, top - long * t, x[2] * 1.1 + 0.05 + wave))
        d = smin(d, path(p, pts, 0.034, 0.014, 0.01), 0.012)
    return d, None

# nom : (fonction, boîte min, boîte max, pas, triangles, (zones très sombres))
MOUTH = lambda p: np.maximum.reduce([
    1 - np.linalg.norm((p - V(s * 0.265, 0.12, -0.58)) / V(0.27, 0.25, 0.4), axis=-1) for s in S
] + [1 - np.linalg.norm((p - V(0, -0.13, -0.78)) / V(0.13, 0.13, 0.12), axis=-1), 1 - np.linalg.norm((p - V(0, -0.66, -0.34)) / V(0.28, 0.24, 0.42), axis=-1)])
TONGUE = lambda p: 1 - np.linalg.norm((p - V(0, -0.72, -0.34)) / V(0.29, 0.13, 0.4), axis=-1)
PARTS = {
    "Head": (head, (-0.9, -0.95, -1.05), (0.9, 1.15, 1.05), 0.022, 11500, MOUTH),
    "Jaw": (jaw, (-0.75, -1.4, -1.0), (0.75, 0.2, 0.4), 0.022, 5000, TONGUE),
    "Hair": (hair, (-1.05, -2.1, -1.1), (1.05, 1.2, 1.2), 0.026, 9000, None),
    "UpperTorso": (chest, (-1.4, -1.65, -0.75), (1.4, 1.95, 0.85), 0.032, 9000, None),
    "LowerTorso": (pelvis, (-0.95, -1.25, -0.7), (0.95, 0.95, 0.7), 0.032, 3000, None),
    "UpperArm": (limb(2.5, 0.23, False, 21), (-0.5, -1.65, -0.5), (0.5, 1.65, 0.5), 0.03, 2000, None),
    "LowerArm": (limb(2.7, 0.2, True, 22), (-0.45, -1.75, -0.45), (0.45, 1.75, 0.45), 0.028, 2200, None),
    "Hand": (hand, (-0.75, -2.0, -0.7), (0.95, 0.65, 0.35), 0.02, 5000, None),
    "UpperLeg": (limb(2.5, 0.31, False, 23), (-0.6, -1.75, -0.6), (0.6, 1.75, 0.6), 0.034, 2000, None),
    "LowerLeg": (limb(2.6, 0.25, False, 24), (-0.5, -1.75, -0.5), (0.5, 1.75, 0.5), 0.03, 2000, None),
    "Foot": (foot, (-0.5, -0.35, -1.2), (0.5, 0.45, 0.7), 0.022, 2200, None),
}
SKIN, PALE, DARK, BONE, GUM, CLOTH = (np.array(c, float) for c in ((112, 98, 82), (150, 136, 114), (44, 28, 27), (206, 190, 146), (74, 22, 24), (44, 38, 34)))

def fields_of(name):
    fn = PARTS[name][0]
    def fields(p):
        out = fn(p); skin, bone = out[0], out[1]; cloth = out[2] if len(out) > 2 else None
        d = skin if bone is None else np.minimum(skin, bone)
        return (d if cloth is None else np.minimum(d, cloth)), skin, bone, cloth
    return fields

def paint(name, verts, n):
    """Couleur de peau en chaque point de la surface"""
    fields, cavity = fields_of(name), PARTS[name][5]
    # Ombre des creux, calculée sur le relief lui-même
    ao = np.zeros(len(verts))
    for h, w in ((0.05, 1.0), (0.11, 0.75), (0.22, 0.45)):
        ao += w * np.clip(h - fields(verts + n * h)[0], 0, None) / h
    ao = np.clip(1 - 0.72 * ao, 0.06, 1)
    _, skin, bone, cloth = fields(verts)
    blotch = fbm(verts, 2.6, 31)[:, None]; fine = fbm(verts, 14, 33)[:, None]
    color = SKIN + (PALE - SKIN) * np.clip(blotch * 2.4 - 0.7, 0, 1)
    vein = np.abs(noise(verts, 4.5, 41) - 0.5) < 0.022
    color = np.where(vein[:, None], color * V(0.62, 0.56, 0.66), color)
    rot = np.clip(fbm(verts, 1.9, 51) * 3.6 - 1.75, 0, 1)[:, None]
    color = color + (DARK - color) * rot * 0.85
    pore = noise(verts, 34, 61)[:, None]
    color = color * (0.86 + 0.28 * pore)
    color = color * (0.82 + 0.36 * fine)
    if cavity:
        dark = np.clip(cavity(verts) * 3.2, 0, 1)[:, None]
        color = color + ((GUM if name == "Jaw" else V(16, 5, 6)) - color) * dark
    if bone is not None:
        root = np.clip(fine * 1.1, 0.55, 1.05)
        color = np.where((bone < skin)[:, None], BONE * root, color)
    if cloth is not None:
        color = np.where((cloth < skin)[:, None], CLOTH * (0.7 + 0.6 * fine), color)
    if name == "Hair":
        color = V(30, 25, 23) * (0.6 + 0.8 * fine)
    color = np.clip(color * ao[:, None] ** 0.9, 0, 255)
    return color

def build(name):
    fn, lo, hi, step, target, cavity = PARTS[name]
    fields = fields_of(name)
    axes = [np.arange(lo[i], hi[i] + step, step) for i in range(3)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
    volume = fields(grid)[0].astype(np.float32)
    verts, faces, _, _ = marching_cubes(volume, 0, spacing=(step,) * 3)
    verts = verts + np.array(lo)
    verts, faces = fast_simplification.simplify(verts.astype(np.float32), faces.astype(np.int32), target_count=target)
    verts = verts.astype(float)
    e = step * 0.6
    n = np.stack([fields(verts + V(*(e * (i == a) for i in range(3))))[0] - fields(verts - V(*(e * (i == a) for i in range(3))))[0] for a in range(3)], -1)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    # Triangles orientés vers l'extérieur
    t = verts[faces]; fn_ = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
    if (np.einsum("ij,ij->i", fn_, n[faces[:, 0]])).mean() < 0:
        faces = faces[:, ::-1]
    return verts, faces, n, paint(name, verts, n)

def encode(verts, faces, n, color):
    lo, hi = verts.min(0), verts.max(0)
    q = np.round((verts - lo) / (hi - lo) * 65535).astype("<u2")
    c = (np.round(color / 255 * 21) * 255 / 21).astype(np.uint8)  # palette réduite
    record = np.zeros(len(verts), dtype=[("p", "<u2", 3), ("n", "i1", 3), ("c", "u1", 3)])
    record["p"], record["n"], record["c"] = q, np.round(n * 127).astype(np.int8), c
    raw = record.tobytes() + faces.astype("<u2").tobytes()
    return lo, hi, base64.b64encode(raw).decode()

if __name__ == "__main__":
    from multiprocessing import Pool
    here = os.path.dirname(os.path.abspath(__file__)); preview = {}
    names = sys.argv[2:] or list(PARTS)
    with Pool(4) as pool:
        built = dict(zip(names, pool.map(build, names)))
    for name, (v, f, n, c) in built.items():
        lo, hi, data = encode(v, f, n, c)
        source = f'-- Généré par tools/sculpt.py\nreturn {{\n\tvertices = {len(v)},\n\ttriangles = {len(f)},\n\tlow = Vector3.new({lo[0]:.4f}, {lo[1]:.4f}, {lo[2]:.4f}),\n\thigh = Vector3.new({hi[0]:.4f}, {hi[1]:.4f}, {hi[2]:.4f}),\n\tdata = "{data}",\n}}\n'
        open(os.path.join(here, "../src/client/Flesh", name + ".luau"), "w").write(source)
        print(name, len(v), "sommets", len(f), "triangles", len(source) // 1024, "Ko")
        preview[name] = dict(v=v.round(4).tolist(), f=f.tolist(), n=n.round(3).tolist(), c=(c / 255).round(3).tolist())
    if len(sys.argv) > 1:
        json.dump(preview, open(sys.argv[1], "w"))
