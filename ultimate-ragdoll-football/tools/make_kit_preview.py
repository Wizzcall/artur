#!/usr/bin/env python3
"""Planche d'aperçu des maillots et drapeaux, dessinée depuis NationData (via Lune).
Usage : python3 tools/make_kit_preview.py   -> publication/apercu_nations_1.png et _2.png, publication/apercu_collections.png
Aperçu de conception à plat : ce n'est PAS une capture du jeu."""
import json, math, random, shutil, subprocess, tempfile
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SS = 3  # suréchantillonnage
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def font(size):
    return ImageFont.truetype(FONT, size) if Path(FONT).exists() else ImageFont.load_default(size)


def c(v):
    return tuple(v)


def star(d, x, y, r, fill):
    d.polygon([(x + (r if i % 2 == 0 else r * 0.382) * math.sin(i * math.pi / 5),
                y - (r if i % 2 == 0 else r * 0.382) * math.cos(i * math.pi / 5)) for i in range(10)], fill=fill)


def disc(d, x, y, r, fill):
    d.ellipse([x - r, y - r, x + r, y + r], fill=fill)


def flag(spec, w, h):
    im = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(im)
    b = spec["base"]
    k = b["kind"]
    if k in "VH":
        weights = b.get("weights") or [1] * len(b["colors"])
        pos, total = 0, sum(weights)
        for col, wt in zip(b["colors"], weights):
            a, z = pos / total, (pos + wt) / total
            d.rectangle([a * w, 0, z * w, h] if k == "V" else [0, a * h, w, z * h], fill=c(col))
            pos += wt
    elif k == "Solid":
        d.rectangle([0, 0, w, h], fill=c(b["color"]))
    else:
        d.rectangle([0, 0, w, h], fill=c(b["bg"]))
        t = h * 0.1
        cx = w * (0.36 if k == "Nordic" else 0.5)
        mx, my = (w / 2 - h * 0.32, h * 0.18) if b.get("short") else (0, 0)
        d.rectangle([mx, h / 2 - t, w - mx, h / 2 + t], fill=c(b["cross"]))
        d.rectangle([cx - t, my, cx + t, h - my], fill=c(b["cross"]))
    for e in spec.get("extras", []):
        s = e["shape"]
        x, y, r = e.get("x", 0) * w, e.get("y", 0) * h, e.get("r", 0) * h
        if s == "circle":
            disc(d, x, y, r, c(e["color"]))
        elif s == "star":
            star(d, x, y, r, c(e["color"]))
        elif s == "diamond":
            a, z = e["w"] * w / 2, e["h"] * h / 2
            d.polygon([(x - a, y), (x, y - z), (x + a, y), (x, y + z)], fill=c(e["color"]))
        elif s == "canton":
            d.rectangle([0, 0, e["w"] * w, e["h"] * h], fill=c(e["color"]))
        elif s == "crescent":
            m = Image.new("L", (w, h))
            md = ImageDraw.Draw(m)
            disc(md, x, y, r, 255)
            disc(md, x + r * 0.28, y, r * 0.8, 0)
            im.paste(c(e["color"]), mask=m)
        elif s == "checker":
            n, size = e["cells"], e["size"] * h
            for i in range(n):
                for j in range(n):
                    q = size / n
                    x0, y0 = x - size / 2 + i * q, y - size / 2 + j * q
                    d.rectangle([x0, y0, x0 + q, y0 + q], fill=c(e["colors"][(i + j) % 2]))
        elif s == "dots":
            for i in range(e["columns"]):
                for j in range(e["rows"]):
                    disc(d, (i + .5) * e["w"] * w / e["columns"], (j + .5) * e["h"] * h / e["rows"], h * 0.022, c(e["color"]))
    d.rectangle([0, 0, w - 1, h - 1], outline=(90, 96, 112), width=SS)
    return im


def lum(v):
    return 0.299 * v[0] + 0.587 * v[1] + 0.114 * v[2]


def mix(a, b, t):
    return tuple(int(x + (y - x) * t) for x, y in zip(a, b))


def motif_mask(name, w, h):
    """Dessin original de chaque nation, en masque : 255 = encre, 0 = tissu."""
    im = Image.new("L", (w, h))
    d = ImageDraw.Draw(im)
    T = max(2, int(.011 * w))
    H = int(1.02 * w)  # bas du maillot

    def L(pts, t=T, v=255):
        d.line([(x * w, y * w) for x, y in pts], fill=v, width=int(t), joint="curve")

    def G(pts, v=255):
        d.polygon([(x * w, y * w) for x, y in pts], fill=v)

    def O(x, y, r, t=T, v=255):
        d.ellipse([(x - r) * w, (y - r) * w, (x + r) * w, (y + r) * w], outline=v, width=int(t))

    def D(x, y, r, v=255):
        d.ellipse([(x - r) * w, (y - r) * w, (x + r) * w, (y + r) * w], fill=v)

    def grid(q, qy=None, stagger=False):
        qy = qy or q
        for j in range(int(1.1 / qy) + 2):
            for i in range(-1, int(1 / q) + 2):
                yield i * q + (q / 2 if stagger and j % 2 else 0), j * qy, i, j

    def pix(rows, x0, y0, q):
        for j, r in enumerate(rows):
            for i, ch in enumerate(r):
                if ch == "#":
                    G([(x0 + i * q, y0 + j * q), (x0 + (i + 1) * q, y0 + j * q), (x0 + (i + 1) * q, y0 + (j + 1) * q), (x0 + i * q, y0 + (j + 1) * q)])

    def petal(x, y, a, ln, wd, v=255):
        dx, dy = math.cos(a), math.sin(a)
        pts = []
        for s in (1, -1):
            r = [(t / 10, s * wd * math.sin(math.pi * t / 10)) for t in range(11)]
            pts += [(x + dx * u * ln - dy * o, y + dy * u * ln + dx * o) for u, o in (r if s == 1 else r[::-1])]
        G(pts, v)

    if name == "Lattice":
        for x, y, i, j in grid(.14):
            L([(x, y), (x + .14, y + .14)]); L([(x + .14, y), (x, y + .14)])
            L([(x, y), (x + .14, y)], T * .8); O(x, y, .02)
    elif name == "Leaves":
        for x, y, i, j in grid(.21, .17, True):
            a = -.9 if (i + j) % 2 else -2.2
            for k in range(-3, 4):
                petal(x, y + .1, a + k * .38, .15 - abs(k) * .018, .017)
    elif name == "Rays":
        for k in range(32):
            a = k * math.pi / 16
            G([(.5, .3), (.5 + 1.5 * math.cos(a), .3 + 1.5 * math.sin(a)), (.5 + 1.5 * math.cos(a + .09), .3 + 1.5 * math.sin(a + .09))])
    elif name == "Horizon":
        for k in range(23):
            a = math.pi + k * math.pi / 22
            G([(.5, .98), (.5 + 1.4 * math.cos(a - .035), .98 + 1.4 * math.sin(a - .035)), (.5 + 1.4 * math.cos(a + .035), .98 + 1.4 * math.sin(a + .035))])
        D(.5, .98, .2, 0); D(.5, .98, .17)
    elif name == "Shards":
        r = random.Random(7)
        for x, y, i, j in grid(.13):
            p = [(x + r.uniform(-.03, .03), y), (x + .13, y + r.uniform(-.04, .04)), (x + r.uniform(0, .13), y + .13)]
            G(p, r.choice((90, 160, 255)))
    elif name in ("Fans", "Seigaiha"):
        q = .2 if name == "Fans" else .15
        rows = list(grid(q, q / 2 if name == "Fans" else q / 4, True))
        for x, y, i, j in rows:
            D(x, y, q / 2, 0)
            if name == "Fans":
                for k in range(9):
                    a = math.pi + k * math.pi / 8
                    L([(x, y), (x + q * .47 * math.cos(a), y + q * .47 * math.sin(a))], T * .7)
                O(x, y, q / 2); O(x, y, q * .32, T * .7)
            else:
                for f in (.5, .34, .18):
                    O(x, y, q * f)
    elif name == "Laurel":
        for x in (-.04, .1, .24, .38, .5, .62, .76, .9, 1.04):
            L([(x, 0), (x, 1.1)], T * .7)
            for k in range(16):
                petal(x, k * .075, -.9, .075, .014); petal(x, k * .075, -2.24, .075, .014)
    elif name == "Roses":
        for x, y, i, j in grid(.2, .17, True):
            for k in range(5):
                a = k * 2 * math.pi / 5 - math.pi / 2
                D(x + .042 * math.cos(a), y + .042 * math.sin(a), .034)
            for k in range(5):
                a = k * 2 * math.pi / 5 - math.pi / 2 + .63
                L([(x, y), (x + .06 * math.cos(a), y + .06 * math.sin(a))], T * .6, 0)
            D(x, y, .02, 0); D(x, y, .011)
    elif name == "Azulejo":
        for x, y, i, j in grid(.17):
            for a in range(4):
                petal(x, y, a * math.pi / 2 + math.pi / 4, .11, .024)
                petal(x + .085, y + .085, a * math.pi / 2, .05, .012)
            O(x + .085, y, .035); O(x, y + .085, .035)
    elif name == "Tulips":
        for x, y, i, j in grid(.16, .18, True):
            G([(x - .042, y - .045), (x - .02, y - .015), (x, y - .055), (x + .02, y - .015), (x + .042, y - .045), (x + .036, y + .015), (x, y + .035), (x - .036, y + .015)])
            L([(x, y + .03), (x, y + .11)], T * .8)
            petal(x, y + .11, -.9, .07, .011); petal(x, y + .11, -2.24, .07, .011)
    elif name == "Facets":
        for x, y, i, j in grid(.2, .16, True):
            a, b, c1, e = (x - .09, y), (x, y - .07), (x + .09, y), (x, y + .07)
            G([a, b, (x, y)], 255); G([b, c1, (x, y)], 120); G([c1, e, (x, y)], 200); G([e, a, (x, y)], 60)
    elif name in ("Ripples", "Aurora", "Dunes"):
        amp, step, n = {"Ripples": (.014, .05, 7), "Aurora": (.06, .075, 1.5), "Dunes": (.035, .06, 1.2)}[name]
        for k in range(-3, 26):
            y = k * step
            L([(t / 60, y + amp * math.sin(t / 60 * 2 * math.pi * n + (k * .35 if name != "Ripples" else 0)) + (.05 * t / 60 if name == "Dunes" else 0)) for t in range(61)],
              T * (1 if name == "Ripples" else 1 + 1.6 * (k % 3)), 255 if k % 2 else 170)
    elif name == "Zellige":
        q = .17
        for x, y, i, j in grid(q):
            pts = [(x + (.075 if k % 2 == 0 else .056) * math.cos(k * math.pi / 8), y + (.075 if k % 2 == 0 else .056) * math.sin(k * math.pi / 8)) for k in range(16)]
            G(pts); D(x, y, .04, 0); star8 = [(x + (.034 if k % 2 == 0 else .018) * math.cos(k * math.pi / 8), y + (.034 if k % 2 == 0 else .018) * math.sin(k * math.pi / 8)) for k in range(16)]
            G(star8)
            u, v = x + q / 2, y + q / 2
            G([(u - .04, v), (u, v - .04), (u + .04, v), (u, v + .04)])
            G([(u - .02, v), (u, v - .02), (u + .02, v), (u, v + .02)], 0)
    elif name in ("Berber", "Mochila", "Carpet", "Kilim"):
        q, qy = {"Berber": (.125, .16), "Mochila": (.25, .25), "Carpet": (.17, .22), "Kilim": (.125, .125)}[name]
        for x, y, i, j in grid(q, qy, name == "Carpet"):
            for f, v in ((.5, 255), (.38, 0), (.26, 255), (.12, 0)):
                G([(x - q * f, y), (x, y - qy * f), (x + q * f, y), (x, y + qy * f)], v)
            if name == "Berber":
                L([(x - q / 2, y + qy / 2), (x + q / 2, y + qy / 2)]); D(x + q / 2, y, .01)
            elif name == "Carpet":
                petal(x, y, -math.pi / 2, .05, .014); petal(x, y, math.pi / 2, .05, .014)
            elif name == "Kilim":
                G([(x, y + qy * .1), (x + q / 2, y + qy * .5), (x - q / 2, y + qy * .5)], 150)
            else:
                L([(x + q / 2, y - .05), (x + q / 2, y + .05)]); L([(x + q / 2 - .05, y), (x + q / 2 + .05, y)])
    elif name == "Rings":
        for x, y, i, j in grid(.21, .18, True):
            O(x, y, .09); O(x, y, .066, T * 1.6); D(x, y, .036)
            for k in range(12):
                D(x + .105 * math.cos(k * math.pi / 6), y + .105 * math.sin(k * math.pi / 6), .007)
    elif name == "Claws":
        for x, y in ((.1, .02), (.42, .3), (.02, .5), (.62, -.05)):
            for k in range(4):
                petal(x + k * .06, y + k * .02, 1.15, .52, .017)
    elif name == "Weave":
        for x, y, i, j in grid(.11):
            for k in range(4):
                o = .014 + k * .027
                L([(x, y + o), (x + .11, y + o)] if (i + j) % 2 else [(x + o, y), (x + o, y + .11)])
    elif name == "Kente":
        q = .125
        for x, y, i, j in grid(q):
            if (i + j) % 2:
                for k in range(3):
                    G([(x, y + k * q / 3), (x + q, y + k * q / 3), (x + q, y + (k + .55) * q / 3), (x, y + (k + .55) * q / 3)])
            else:
                for k in range(3):
                    f = q * (3 - k) / 6
                    G([(x + q / 2 - f, y + k * q / 3), (x + q / 2 + f, y + k * q / 3), (x + q / 2 + f, y + (k + 1) * q / 3), (x + q / 2 - f, y + (k + 1) * q / 3)], 200)
    elif name == "Pyramids":
        for x, y, i, j in grid(.18, .14, True):
            G([(x, y), (x + .085, y + .12), (x + .02, y + .12)], 255); G([(x, y), (x + .02, y + .12), (x - .085, y + .12)], 110)
    elif name == "Fret":
        for x, y, i, j in grid(.2, .2):
            pix(["#.........", "##........", "###..####.", "####.#..#.", "#####.#.#.", "......#.#.", "#######.#.", "........#.", "#########."], x, y, .02)
    elif name == "Stars":
        for x, y, i, j in grid(.13, .11, True):
            star(d, x * w, y * w, (.02 + .02 * ((i * 7 + j * 3) % 3)) * w, 255)
    elif name == "Mountains":
        for k, (y, v) in enumerate(((.42, 90), (.58, 160), (.74, 255))):
            pk = [(-.1, .2), (.08, 0), (.2, .13), (.34, -.05), (.5, .12), (.63, -.02), (.78, .14), (.92, .02), (1.1, .2)]
            pk = [(x + (k % 2) * .09, y + o) for x, o in pk]
            G(pk + [(1.2, 1.1), (-.2, 1.1)], v)
            for x, py in pk[1::2]:
                G([(x, py), (x + .035, py + .05), (x + .01, py + .035), (x - .012, py + .055), (x - .035, py + .045)], 0)
    elif name in ("Knit", "Stitch"):
        rows = ["#...........#", ".#.........#.", "..#...#...#..", "...#.###.#...", "....#####....", "...###.###...", "..###...###..", "...###.###...", "....#####....", "...#.###.#...", "..#...#...#..", ".#.........#.", "#...........#"]
        if name == "Stitch":
            rows = ["......#......", ".....###.....", "..#..###..#..", ".###..#..###.", "..###.#.###..", "....#####....", "############.", "....#####....", "..###.#.###..", ".###..#..###.", "..#..###..#..", ".....###.....", "......#......"]
        q = .25 / 13
        for x, y, i, j in grid(.25):
            pix(rows, x, y, q)
        if name == "Knit":
            for k in range(60):
                L([(0, k * q), (1, k * q)], max(1, T * .3), 0)
        else:
            for k in range(60):
                L([(0, k * q), (1, k * q)], max(1, T * .4), 0); L([(k * q, 0), (k * q, 1.1)], max(1, T * .4), 0)
    elif name == "Feathers":
        for x, y, i, j in reversed(list(grid(.11, .1, True))):
            petal(x, y - .05, math.pi / 2, .19, .052, 0); petal(x, y - .05, math.pi / 2, .18, .044, 220)
            L([(x, y - .04), (x, y + .12)], T * .7, 0)
    elif name == "Knots":
        q = .125
        for y0 in range(0, 9):
            for x in (.0, .125, .25, .375, .5, .625, .75, .875, 1):
                y = y0 * q
                for s in (0, math.pi):
                    pts = [(x + .045 * math.sin(t / 12 * 2 * math.pi + s), y + t / 12 * q) for t in range(13)]
                    L(pts, T * 2.6); L(pts, T * .8, 0)
                D(x, y, .013)
    else:
        raise ValueError(name)
    return im


def layout_mask(layout, w, h):
    """Placement du motif : plein, dégradé vers le bas, bande de poitrine ou flancs."""
    if layout == "fade":
        g = Image.linear_gradient("L").resize((w, int(.95 * w)))
        im = Image.new("L", (w, h), 255)
        im.paste(g, (0, int(.03 * w)))
        return im
    im = Image.new("L", (w, h), 255 if layout == "full" else 60)
    d = ImageDraw.Draw(im)
    if layout == "band":
        d.rectangle([0, .33 * w, w, .56 * w], fill=255)
    elif layout == "sides":
        d.rectangle([0, 0, .4 * w, h], fill=255)
        d.rectangle([.6 * w, 0, w, h], fill=255)
    return im


def gradient(w, h, stops):
    im = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(im)
    for y in range(h):
        t = y / h
        for (a, ca), (b, cb) in zip(stops, stops[1:]):
            if a <= t <= b:
                d.line([(0, y), (w, y)], fill=mix(ca, cb, (t - a) / (b - a)))
                break
    return im


def art(name, w, h):
    """Illustration couleur originale couvrant toute la tenue (maillot 0-0.98, short 1.01-1.36, chaussettes 1.43-1.73)."""
    r = random.Random(name)
    U = lambda pts: [(x * w, y * w) for x, y in pts]

    def glow(im, paint, color, radius=.025, core=(255, 255, 255)):
        m = Image.new("L", (w, h))
        paint(ImageDraw.Draw(m))
        halo = m.filter(ImageFilter.GaussianBlur(radius * w)).point(lambda v: min(255, int(v * 1.9)))
        im.paste(color, mask=halo)
        im.paste(core, mask=m)

    def blob(im, x, y, rad, color, a):
        m = Image.new("L", (w, h))
        disc(ImageDraw.Draw(m), x * w, y * w, rad * w, a)
        im.paste(color, mask=m.filter(ImageFilter.GaussianBlur(rad * .5 * w)))

    if name == "Flames":
        im = gradient(w, h, [(0, (30, 6, 14)), (.35, (90, 10, 18)), (.56, (190, 30, 16)), (1, (40, 8, 12))])
        d = ImageDraw.Draw(im)
        for col, base, amp, n in (((150, 18, 16), .30, .22, 7), ((222, 52, 14), .44, .24, 8), ((255, 128, 22), .60, .22, 9), ((255, 208, 70), .78, .18, 10)):
            pts = [(0, 1.0)]
            for i in range(n + 1):
                x = i / n
                tip = base - amp * r.uniform(.3, 1)
                pts += [(x - .5 / n, base + .12), (x - .28 / n, base + .02), (x - .22 / n, tip + .07), (x + .06 / n, tip), (x + .02 / n, tip + .1), (x + .3 / n, base + .04)]
            d.polygon(U(pts + [(1.1, base + .12), (1.1, 1.0)]), fill=col)
        for i in range(9):  # flammes du bas du short et des chaussettes
            x = .16 + i * .085
            for col, q in (((222, 52, 14), 1), ((255, 190, 50), .55)):
                d.polygon(U([(x - .045 * q, 1.37), (x - .01, 1.37 - .2 * q * r.uniform(.6, 1)), (x + .045 * q, 1.37)]), fill=col)
                d.polygon(U([(x - .045 * q, 1.74), (x + .01, 1.74 - .26 * q * r.uniform(.7, 1)), (x + .045 * q, 1.74)]), fill=col)
        for _ in range(45):
            disc(d, r.random() * w, r.uniform(.05, .5) * w, r.uniform(.003, .008) * w, (255, 200, 90))
    elif name == "Sea":
        im = gradient(w, h, [(0, (10, 16, 44)), (.3, (18, 60, 100)), (.57, (10, 50, 80)), (1, (6, 22, 44))])
        d = ImageDraw.Draw(im)
        disc(d, .4 * w, .27 * w, .1 * w, (244, 238, 206))
        disc(d, .435 * w, .25 * w, .085 * w, (18, 44, 82))
        for k, col in enumerate(((22, 92, 130), (18, 124, 150), (30, 164, 172), (120, 226, 214), (16, 100, 134))):
            y0 = .42 + k * .12
            q = .25
            for i in range(-1, 6):
                x = i * q + (k % 2) * q / 2
                d.polygon(U([(x - .02, y0 + .16)] + [(x + q * t / 12, y0 + .1 - .1 * math.sin(math.pi * (t / 12) ** 1.7)) for t in range(13)] + [(x + q + .02, y0 + .16)]), fill=col)
                O = [(x + q * .66 + .045 * (1 - t / 26) * math.cos(-1.6 + t * .42), y0 + .055 + .045 * (1 - t / 26) * math.sin(-1.6 + t * .42)) for t in range(22)]
                d.line(U(O), fill=(236, 252, 248), width=max(2, int(.009 * w)), joint="curve")
            d.rectangle([0, (y0 + .1) * w, w, (y0 + .3) * w], fill=col)
        for y in (1.22, 1.3, 1.55, 1.63, 1.7):
            d.line(U([(t / 50, y + .015 * math.sin(t / 50 * 40)) for t in range(51)]), fill=(120, 226, 214), width=int(.012 * w))
        d.rectangle([0, .99 * w, w, 1.17 * w], fill=(8, 26, 50))
    elif name == "Glass":
        im = Image.new("RGB", (w, h), (16, 12, 30))
        d = ImageDraw.Draw(im)
        pal = [(226, 48, 70), (250, 150, 40), (255, 214, 80), (40, 180, 130), (40, 130, 220), (110, 70, 210), (220, 80, 190), (90, 210, 230)]
        lead = int(.011 * w)
        rings = [0, .09, .19, .31, .45, .61, .8, 1.05, 1.4]
        for a in range(len(rings) - 1):
            n = 8 if a < 2 else 16 if a < 5 else 24
            for i in range(n):
                t0, t1 = [(i + k + (a % 2) * .5) * 2 * math.pi / n for k in (0, 1)]
                tm = (t0 + t1) / 2
                P1 = lambda rad, t: (.5 + rad * math.cos(t), .5 + rad * math.sin(t))
                poly = U([P1(rings[a], t0), P1(rings[a + 1] * .97, t0), P1(rings[a + 1] * 1.06, tm), P1(rings[a + 1] * .97, t1), P1(rings[a], t1)])
                col = pal[(a * 3 + i * (1 + a % 3)) % 8]
                d.polygon(poly, fill=mix(col, (255, 255, 255), r.uniform(0, .25)))
                d.line(poly + poly[:1], fill=(16, 12, 30), width=lead)
    elif name == "Storm":
        im = gradient(w, h, [(0, (18, 18, 44)), (.3, (52, 48, 104)), (.56, (28, 34, 78)), (1, (14, 16, 38))])
        for _ in range(46):
            blob(im, r.random(), r.uniform(0, .5), r.uniform(.05, .13), r.choice(((94, 92, 156), (60, 58, 118), (30, 30, 70))), 130)

        def bolts(d):
            for x, y, n in ((.62, .0, 9), (.33, .1, 8), (.1, .1, 4), (.9, .08, 4), (.36, 1.0, 4), (.66, 1.02, 4), (.36, 1.42, 4), (.64, 1.42, 4)):
                pts = [(x, y)]
                for _ in range(n):
                    x += r.uniform(-.075, .06); y += .1 if n > 4 else .085
                    pts.append((x, y))
                    if r.random() < .55 and n > 4:
                        s1 = r.choice((-1, 1))
                        d.line(U([(x, y), (x + s1 * .07, y + .05), (x + s1 * .09, y + .12)]), fill=220, width=max(1, int(.007 * w)))
                d.line(U(pts), fill=255, width=int(.014 * w), joint="curve")
        glow(im, bolts, (70, 170, 255), .03)
    elif name == "Lion":
        im = gradient(w, h, [(0, (40, 10, 70)), (.4, (92, 28, 140)), (.57, (56, 14, 92)), (1, (34, 8, 58))])
        d = ImageDraw.Draw(im)
        cx, cy = .5, .5
        for rad, n, col in ((.62, 30, (112, 44, 160)), (.47, 26, (170, 86, 40)), (.37, 22, (226, 142, 40)), (.28, 20, (255, 200, 70))):
            for i in range(n):
                a = i * 2 * math.pi / n + rad
                d.polygon(U([(cx + rad * .5 * math.cos(a - .2), cy + rad * .5 * math.sin(a - .2)), (cx + rad * math.cos(a + .08), cy + rad * math.sin(a + .08)), (cx + rad * .5 * math.cos(a + .24), cy + rad * .5 * math.sin(a + .24))]), fill=col)
            disc(d, cx * w, cy * w, rad * .56 * w, col)

        def both(pts, col):
            d.polygon(U([(cx + x, cy + y) for x, y in pts]), fill=col)
            d.polygon(U([(cx - x, cy + y) for x, y in pts]), fill=mix(col, (0, 0, 0), .12))
        both([(.07, -.15), (.15, -.17), (.14, -.07)], (190, 100, 34))
        both([(0, -.14), (.09, -.12), (.13, -.02), (.09, .09), (.04, .15), (0, .15)], (255, 222, 130))
        both([(0, -.14), (.05, -.1), (.02, .02), (0, .02)], (240, 170, 60))
        both([(.03, -.03), (.1, -.055), (.085, -.015), (.045, -.005)], (30, 10, 40))
        both([(0, .03), (.04, .03), (.012, .065), (0, .065)], (70, 24, 40))
        both([(0, .085), (.05, .075), (.035, .125), (0, .135)], (70, 24, 40))
        both([(.03, .08), (.042, .078), (.034, .105)], (255, 255, 255))
        for x in (.2, .8):
            d.polygon(U([(x - .05, 1.37), (x + (.09 if x < .5 else -.09), 1.02), (x + .05, 1.37)]), fill=(255, 200, 70))
        for y in (1.55, 1.63):
            d.rectangle([0, y * w, w, (y + .035) * w], fill=(255, 200, 70))
    elif name == "Synth":
        im = gradient(w, h, [(0, (12, 6, 40)), (.2, (70, 14, 110)), (.33, (220, 40, 150)), (.345, (12, 6, 36)), (1, (12, 6, 36))])
        d = ImageDraw.Draw(im)
        hy = .345 * h / w
        sun = gradient(w, h, [(0, (255, 230, 90)), (.13, (255, 226, 90)), (.34, (255, 60, 150)), (1, (255, 60, 150))])
        m = Image.new("L", (w, h))
        md = ImageDraw.Draw(m)
        disc(md, .5 * w, .43 * w, .2 * w, 255)
        for k in range(6):
            y = .4 + k * .042
            md.rectangle([0, y * w, w, (y + .006 + k * .003) * w], fill=0)
        md.rectangle([0, hy * w, w, h], fill=0)
        im.paste(sun, mask=m)

        def lines(d):
            t = max(1, int(.006 * w))
            for k in range(-14, 15):
                d.line(U([(.5 + k * .03, hy), (.5 + k * .3, 1.8)]), fill=255, width=t)
            y = 0
            for k in range(16):
                y += .012 + k * .009
                d.line(U([(0, hy + y), (1, hy + y)]), fill=255, width=t)
            d.line(U([(0, hy), (1, hy)]), fill=255, width=t * 2)
        glow(im, lines, (20, 170, 255), .012, (130, 245, 255))
        for _ in range(40):
            disc(d, r.random() * w, r.uniform(0, .3) * w, r.uniform(.002, .005) * w, (255, 255, 255))
    elif name == "Galaxy":
        im = gradient(w, h, [(0, (10, 6, 34)), (.5, (30, 14, 76)), (1, (8, 6, 28))])
        for i in range(60):
            t = i / 60
            blob(im, .05 + t * .95 + r.uniform(-.08, .08), .85 - t * .75 + r.uniform(-.1, .1), r.uniform(.04, .12),
                 r.choice(((220, 60, 190), (110, 70, 240), (40, 150, 255), (255, 130, 160))), 105)
        for _ in range(10):
            blob(im, r.random(), r.uniform(1, 1.75), .08, r.choice(((160, 60, 200), (50, 110, 240))), 120)
        d = ImageDraw.Draw(im)
        for _ in range(230):
            disc(d, r.random() * w, r.random() * h, r.choice((.002, .002, .003, .005)) * w, r.choice(((255, 255, 255), (200, 220, 255), (255, 230, 200))))
        disc(d, .4 * w, .33 * w, .065 * w, (255, 176, 96))
        d.chord([.335 * w, .265 * w, .465 * w, .395 * w], 20, 160, fill=(222, 110, 90))
        d.arc([.29 * w, .3 * w, .51 * w, .36 * w], -20, 200, fill=(255, 236, 200), width=int(.012 * w))

        def comets(d):
            for x, y, ln in ((.7, .5, .3), (.86, .24, .16), (.42, 1.25, .16), (.7, 1.1, .12)):
                d.polygon(U([(x - .012, y - .008), (x + ln, y - ln * .75), (x + .008, y + .012)]), fill=230)
                disc(d, x * w, y * w, .016 * w, 255)
        glow(im, comets, (90, 190, 255), .02)
    elif name == "Ice":
        im = gradient(w, h, [(0, (232, 248, 255)), (.3, (130, 206, 242)), (.57, (36, 110, 190)), (1, (20, 60, 124))])
        d = ImageDraw.Draw(im)
        pal = [(240, 252, 255), (176, 228, 250), (104, 184, 232), (54, 132, 206), (28, 88, 166)]
        for k in range(34):
            x, y = r.uniform(0, 1), .5 + .5 * (k / 34)
            ln, wd, ln2 = r.uniform(.18, .42), r.uniform(.03, .07), r.uniform(-.1, .1)
            tip = (x + ln2, y - ln)
            i = r.randrange(0, 4)
            d.polygon(U([(x - wd, 1.0), (x - wd * .8, y - ln * .6), tip, (x, 1.0)]), fill=pal[i])
            d.polygon(U([(x, 1.0), tip, (x + wd * .8, y - ln * .5), (x + wd, 1.0)]), fill=pal[i + 1])
        for y0, y1 in ((1.0, 1.4), (1.42, 1.75)):
            for i in range(14):
                x = i / 13
                d.polygon(U([(x - .05, y1), (x + r.uniform(-.02, .02), y1 - r.uniform(.12, .26)), (x + .05, y1)]), fill=r.choice(pal[:3]))
        for x, y, q in ((.38, .2, .06), (.13, .28, .04), (.87, .28, .04), (.62, .14, .035)):
            for k in range(6):
                a = k * math.pi / 3
                e = (x + q * math.cos(a), y + q * math.sin(a))
                d.line(U([(x, y), e]), fill=(36, 110, 190), width=int(.008 * w))
                for s1 in (-.6, .6):
                    b = (x + q * .55 * math.cos(a), y + q * .55 * math.sin(a))
                    d.line(U([b, (b[0] + q * .35 * math.cos(a + s1), b[1] + q * .35 * math.sin(a + s1))]), fill=(36, 110, 190), width=int(.006 * w))
    else:
        raise ValueError(name)
    return im


def kit(k, w, number, flag_im=None, motif=None, layout="full", style="home", art_name=None):
    """Tenue à plat : maillot, short, chaussettes. Hauteur = 1.75 x w."""
    h = int(w * 1.75)
    im = Image.new("RGBA", (w, h))
    P = lambda pts: [(x * w, y * w) for x, y in pts]
    shirt, trim = c(k["shirt"]), c(k["trim"])
    accent = c(k.get("accent", k["trim"]))
    body = P([(.27, .04), (.73, .04), (.76, .1), (.75, .98), (.25, .98), (.24, .1)])
    sl = P([(.27, .04), (.02, .3), (.16, .45), (.29, .32)])
    sr = [(w - x, y) for x, y in sl]
    mask = Image.new("L", (w, h))
    md = ImageDraw.Draw(mask)
    for p in (body, sl, sr):
        md.polygon(p, fill=255)
    tex = Image.new("RGB", (w, h), shirt)
    d = ImageDraw.Draw(tex)
    pat = k["pattern"]
    X, Y = .25 * w, .04 * w
    if pat == "Stripes":
        q = .5 * w / 7
        for i in range(-5, 12):
            if i % 2:
                d.rectangle([X + i * q, 0, X + (i + 1) * q, h], fill=accent)
    elif pat == "Pinstripes":
        for i in range(-10, 30, 1):
            d.rectangle([X + i * .05 * w, 0, X + i * .05 * w + .008 * w, h], fill=accent)
    elif pat == "Hoops":
        for i in range(1, 8, 2):
            d.rectangle([0, Y + i * .13 * w, w, Y + (i + 1) * .13 * w], fill=accent)
    elif pat == "Sash":
        d.polygon(P([(.25, .12), (.25, .32), (.75, .9), (.75, .7)]), fill=accent)
    elif pat == "Halves":
        d.rectangle([w / 2, 0, w, h], fill=accent)
    elif pat == "Checks":
        q = .125 * w
        for i in range(-2, 7):
            for j in range(9):
                if (i + j) % 2:
                    d.rectangle([X + i * q, Y + j * q, X + (i + 1) * q, Y + (j + 1) * q], fill=accent)
    elif pat == "Chevron":
        for o in (0, .13):
            d.polygon(P([(.2, .3 + o), (.5, .5 + o), (.8, .3 + o), (.8, .37 + o), (.5, .57 + o), (.2, .37 + o)]), fill=accent)
    picture = art(art_name, w, h) if art_name else None
    if picture:
        tex = picture.copy()
        d = ImageDraw.Draw(tex)
    if motif:
        m = ImageChops.multiply(motif_mask(motif, w, h), layout_mask(layout, w, h))
        if style == "legend":
            ink, power = trim, .8
        elif style == "away":
            ink, power = (trim if abs(lum(trim) - lum(shirt)) > 35 else (250, 250, 250)), .5
        elif lum(shirt) > 215:
            ink, power = trim, .42
        elif lum(shirt) < 60:
            ink, power = mix(shirt, (150, 180, 255), .5), .8
        else:
            ink, power = mix(shirt, (0, 0, 0), .42), .85
        tex.paste(ink, mask=m.point(lambda v: int(v * power)))
        d = ImageDraw.Draw(tex)
    # poignets, col, ombrage
    cuff = P([(.02, .3), (.16, .45), (.185, .423), (.045, .273)])
    d.polygon(cuff, fill=trim)
    d.polygon([(w - x, y) for x, y in cuff], fill=trim)
    d.ellipse([.37 * w, -.08 * w, .63 * w, .16 * w], fill=trim)
    d.ellipse([.4 * w, -.08 * w, .6 * w, .125 * w], fill=(34, 38, 50))
    sh = Image.new("L", (w, h), 255)
    sd = ImageDraw.Draw(sh)
    sd.polygon(P([(.68, .1), (.76, .1), (.75, .98), (.7, .98)]), fill=222)
    sd.polygon(sl[1:] + sl[:1], fill=236)
    sd.polygon(sr[1:] + sr[:1], fill=222)
    tex = ImageChops.multiply(tex, Image.merge("RGB", [sh] * 3))
    d = ImageDraw.Draw(tex)
    # numéro : contraste avec la couleur dominante, contour opposé
    busy = pat in ("Stripes", "Checks", "Halves", "Hoops")
    dark = lum(shirt) > 140
    fill = trim if abs(lum(trim) - lum(shirt)) > 70 and not busy else ((18, 20, 28) if dark else (250, 250, 250))
    edge = (250, 250, 250) if lum(fill) < 128 else (18, 20, 28)
    # illustration : petit numéro en bas devant (le grand est prévu dans le dos) pour ne pas cacher le dessin
    pos, size = ((.65, .89), .13) if picture else ((.5, .66), .27)
    d.text((pos[0] * w, pos[1] * w), str(number), font=font(int(size * w)), anchor="mm", fill=fill,
           stroke_width=int(.02 * w) if busy or pat != "Plain" or motif or picture else 0, stroke_fill=edge)
    if flag_im:
        f = flag_im.resize((int(.1 * w), int(.067 * w)), Image.LANCZOS)
        tex.paste(f, (int(.6 * w), int(.25 * w)))
    im.paste(tex, mask=mask)
    d = ImageDraw.Draw(im)
    line = (12, 14, 22, 255)
    lw = max(2, int(.008 * w))
    # short
    s = P([(.26, 1.01), (.74, 1.01), (.79, 1.36), (.53, 1.36), (.5, 1.2), (.47, 1.36), (.21, 1.36)])
    d.polygon(s, fill=c(k["shorts"]))
    if picture:
        m = Image.new("L", (w, h))
        md = ImageDraw.Draw(m)
        md.polygon(s, fill=255)
        for x in (.29, .57):
            md.rounded_rectangle([x * w, 1.43 * w, (x + .14) * w, 1.73 * w], int(.03 * w), fill=255)
        im.paste(picture, mask=m)
    d.line(s + s[:1], fill=line, width=lw)
    # chaussettes
    for x in (.29, .57):
        d.rounded_rectangle([x * w, 1.43 * w, (x + .14) * w, 1.73 * w], int(.03 * w), fill=None if picture else c(k["socks"]), outline=line, width=lw)
        d.rectangle([x * w + lw, 1.46 * w, (x + .14) * w - lw, 1.49 * w], fill=trim)
    for p in (sl, sr, body):
        d.line(p + p[:1], fill=line, width=lw)
    return im


def board(title, sub, cells, cols, cw, ch, draw, out):
    rows = math.ceil(len(cells) / cols)
    m, top = 40, 130
    W, H = m * 2 + cols * cw, top + rows * ch + m
    im = Image.new("RGB", (W * SS, H * SS), (17, 20, 31))
    d = ImageDraw.Draw(im)
    d.text((m * SS, 28 * SS), title, font=font(38 * SS), fill=(255, 205, 70))
    d.text((m * SS, 82 * SS), sub, font=font(17 * SS), fill=(176, 184, 204))
    for i, cell in enumerate(cells):
        x, y = m + (i % cols) * cw, top + (i // cols) * ch
        d.rounded_rectangle([(x + 6) * SS, (y + 6) * SS, (x + cw - 6) * SS, (y + ch - 6) * SS], 14 * SS, fill=(38, 43, 60))
        draw(im, d, cell, x, y, cw)
    im.resize((W, H), Image.LANCZOS).save(out)
    print(out, (W, H))


def main():
    lune = shutil.which("lune") or str(Path.home() / ".cargo/bin/lune")
    with tempfile.TemporaryDirectory() as t:
        subprocess.run([lune, "run", "tools/export_kits.luau", t + "/k.json"], cwd=ROOT, check=True)
        data = json.loads(Path(t + "/k.json").read_text())

    def nation(im, d, n, x, y, cw):
        f = flag(n["flag"], 48 * SS, 32 * SS)
        im.paste(f, ((x + 20) * SS, (y + 18) * SS))
        d.text(((x + 78) * SS, (y + 34) * SS), n["name"], font=font(17 * SS), anchor="lm", fill="white")
        d.text(((x + cw - 20) * SS, (y + 34) * SS), n["motifName"], font=font(12 * SS), anchor="rm", fill=(255, 205, 70))
        for j, (key, label) in enumerate((("home", "Domicile"), ("away", "Extérieur"), ("legend", "Légendaire"))):
            k = kit(n[key], 160 * SS, 10, f, n["motif"], n["layout"] if key == "home" else "full", key)
            im.paste(k, ((x + 18 + j * 166) * SS, (y + 64) * SS), k)
            d.text(((x + 98 + j * 166) * SS, (y + 358) * SS), label, font=font(13 * SS), anchor="mm",
                   fill=(255, 205, 70) if key == "legend" else (176, 184, 204))

    def club(im, d, n, x, y, cw):
        tint = (255, 205, 70) if n["rarity"] == "Légendaire" else (196, 130, 255)
        d.text(((x + 24) * SS, (y + 36) * SS), n["name"], font=font(24 * SS), anchor="lm", fill="white")
        d.text(((x + cw - 24) * SS, (y + 36) * SS), n["rarity"], font=font(14 * SS), anchor="rm", fill=tint)
        k = kit(n["kit"], 330 * SS, 9, art_name=n["art"])
        im.paste(k, (int((x + cw / 2 - 165) * SS), (y + 62) * SS), k)
        d.text(((x + cw / 2) * SS, (y + 662) * SS), n["effect"], font=font(15 * SS), anchor="mm", fill="white")
        d.text(((x + cw / 2) * SS, (y + 692) * SS), f"{n['price']} crédits", font=font(17 * SS), anchor="mm", fill=tint)

    pub = ROOT / "publication"
    for part in (0, 1):
        board(f"COUPE DU MONDE RAGDOLL  {part + 1}/2", "Un motif original par pays, trois tenues · aperçu à plat (pas une capture du jeu)",
              data["Nations"][part * 16:part * 16 + 16], 4, 528, 382, nation, pub / f"apercu_nations_{part + 1}.png")
    board("COLLECTIONS EXCLUSIVES", "Tenues illustrées de la tête aux pieds, effets prévus · aperçu à plat (pas une capture du jeu)",
          data["Clubs"], 4, 390, 722, club, pub / "apercu_collections.png")


if __name__ == "__main__":
    main()
