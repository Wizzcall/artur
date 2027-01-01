# Ce qui se pose sur l'herbe : quatre ombres de projecteurs, ombre de contact, trace de glissade, brins. python3 terrain.py <dossier>
import sys
import numpy as np
from PIL import Image
rng = np.random.default_rng(4)
def grille(n):
    return np.mgrid[0:n, 0:n] / (n - 1) * 2 - 1
def sauver(nom, rgb, a):
    a = (np.clip(a, 0, 1) * 255).astype("uint8")
    o = np.zeros(a.shape + (4,), "uint8"); o[..., :3] = rgb; o[..., 3] = a
    Image.fromarray(o, "RGBA").save(f"{sys.argv[1]}/{nom}.png")
y, x = grille(256)
v = np.zeros_like(x)
for ang, force in ((38, .92), (142, .74), (218, .92), (322, .74)):
    t = np.radians(ang)
    u, w = x * np.cos(t) + y * np.sin(t), -x * np.sin(t) + y * np.cos(t)
    large = 0.035 + 0.05 * np.clip(u, 0, 1) + 0.045 * np.exp(-((u - .42) / .16) ** 2)
    v = v + (1 - v) * force * np.exp(-(w / large) ** 2) * np.clip(u * 12, 0, 1) * np.clip(1 - u / .95, 0, 1) ** .6
r = np.hypot(x, y)
sauver("ombre4b", (4, 10, 6), np.maximum(v, .6 * np.exp(-(r / .1) ** 2)))
sauver("contact", (4, 10, 6), .75 * np.exp(-(r / .42) ** 2) * np.clip((1 - r) * 4, 0, 1))
# trace : herbe couchée et terre, bords effilochés
h, l = 256, 128
yy, xx = np.mgrid[0:h, 0:l]; yy = yy / (h - 1); xx = xx / (l - 1) * 2 - 1
bruit = np.repeat(rng.random((1, l)), h, 0) * .55 + np.repeat(np.repeat(rng.random((h // 8, l // 4)), 8, 0), 4, 1) * .45
a = np.clip(1 - (abs(xx) / (.5 + .35 * yy)) ** 3, 0, 1) * np.clip(yy * 6, 0, 1) * np.clip((1 - yy) * 2.5, 0, 1) * (.35 + .65 * bruit)
c = np.zeros((h, l, 3)); c[:] = (58, 52, 30); c[bruit > .55] = (44, 74, 30)
sauver("trace", c.astype("uint8"), a * .85)
y, x = grille(64)
m = np.zeros_like(x)
for k in range(7):
    t = rng.uniform(-.7, .7); px = rng.uniform(-.3, .3)
    m = np.maximum(m, ((abs(x - px - t * (.7 - y) * .5) < .07 * (y + 1.1)) & (y < .75) & (y > -.8 + abs(t) * .4)))
m = np.maximum(m, np.hypot(x / 1.3, (y - .7) * 1.8) < .33)
sauver("brin", (255, 255, 255), m)
