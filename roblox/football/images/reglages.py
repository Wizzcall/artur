# L'engrenage des réglages et le halo des projecteurs. python3 reglages.py <dossier>
import sys
import numpy as np
from PIL import Image
n = 1024
y, x = np.mgrid[0:n, 0:n] / n * 2 - 1
r, a = np.hypot(x, y), np.arctan2(y, x)
dent = np.clip((np.cos(a * 8) + 0.1) * 4, 0, 1)
ext = 0.66 + 0.22 * dent
m = ((r < ext) & (r > 0.3)).astype(float)
im = Image.fromarray((m * 255).astype("uint8")).resize((256, 256), Image.LANCZOS)
o = Image.new("RGBA", (256, 256), (255, 255, 255, 0)); o.putalpha(im); o.save(sys.argv[1] + "/engrenage.png")
n = 256
y, x = np.mgrid[0:n, 0:n] / (n - 1) * 2 - 1
r = np.hypot(x, y)
v = np.clip(1 - r, 0, 1) ** 2.4 * 0.75 + np.clip(1 - r * 3.2, 0, 1) ** 1.5 * 0.6
v += 0.35 * np.exp(-(y * 34) ** 2) * np.clip(1 - abs(x), 0, 1) ** 2
c = (np.clip(v, 0, 1) * 255).astype("uint8")
Image.fromarray(np.dstack([c * 0 + 255] * 3 + [c]), "RGBA").save(sys.argv[1] + "/halo.png")
