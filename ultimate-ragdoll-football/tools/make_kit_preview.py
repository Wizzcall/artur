#!/usr/bin/env python3
"""Planche d'aperçu des maillots et drapeaux, dessinée depuis NationData (via Lune).
Usage : python3 tools/make_kit_preview.py   -> publication/apercu_nations.png, publication/apercu_clubs.png
Aperçu de conception à plat : ce n'est PAS une capture du jeu."""
import json, math, shutil, subprocess, tempfile
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFont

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


def kit(k, w, number, flag_im=None):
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
    d.text((.5 * w, .66 * w), str(number), font=font(int(.27 * w)), anchor="mm", fill=fill,
           stroke_width=int(.018 * w) if busy or pat != "Plain" else 0, stroke_fill=edge)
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
    d.line(s + s[:1], fill=line, width=lw)
    # chaussettes
    for x in (.29, .57):
        d.rounded_rectangle([x * w, 1.43 * w, (x + .14) * w, 1.73 * w], int(.03 * w), fill=c(k["socks"]), outline=line, width=lw)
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
        for j, (key, label) in enumerate((("home", "Domicile"), ("away", "Extérieur"))):
            k = kit(n[key], 112 * SS, 10, f)
            im.paste(k, ((x + 16 + j * 118) * SS, (y + 62) * SS), k)
            d.text(((x + 72 + j * 118) * SS, (y + 274) * SS), label, font=font(12 * SS), anchor="mm", fill=(176, 184, 204))

    def club(im, d, n, x, y, cw):
        d.text(((x + cw / 2) * SS, (y + 34) * SS), n["name"], font=font(17 * SS), anchor="mm", fill="white")
        k = kit(n["kit"], 170 * SS, 9)
        im.paste(k, (int((x + cw / 2 - 85) * SS), (y + 60) * SS), k)
        d.text(((x + cw / 2) * SS, (y + 378) * SS), f"{n['price']} crédits", font=font(15 * SS), anchor="mm", fill=(255, 205, 70))

    pub = ROOT / "publication"
    board("COUPE DU MONDE RAGDOLL", f"{len(data['Nations'])} nations · aperçu à plat des tenues (pas une capture du jeu)",
          data["Nations"], 8, 262, 296, nation, pub / "apercu_nations.png")
    board("CLUBS INVENTÉS", "Noms et tenues originaux · aperçu à plat (pas une capture du jeu)",
          data["Clubs"], 4, 270, 404, club, pub / "apercu_clubs.png")


if __name__ == "__main__":
    main()
