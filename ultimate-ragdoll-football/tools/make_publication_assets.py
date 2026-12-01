#!/usr/bin/env python3
"""
Génère les visuels de départ pour la page Roblox (identité du jeu : AZUR bleu vs VOLCAN rouge).
  publication/icone_512.png        → icône du jeu (Roblox : 512 × 512)
  publication/vignette_1920x1080.png → vignette d'accueil (Roblox : 16:9, 1920 × 1080)
Ce sont des visuels "logo" utilisables immédiatement. Les vignettes définitives doivent être
des captures du jeu (voir PUBLICATION.md, section Visuels).
Usage : python3 tools/make_publication_assets.py <dossier de sortie>
"""

import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
BLUE = (40, 125, 255)
RED = (255, 72, 48)
NAVY = (14, 17, 27)
WHITE = (255, 255, 255)
GOLD = (255, 200, 70)


def font(size):
    return ImageFont.truetype(BOLD, size)


def split_background(w, h):
    """Moitié bleue / moitié rouge en diagonale, assombrie vers le bas."""
    img = Image.new("RGB", (w, h), NAVY)
    draw = ImageDraw.Draw(img)
    draw.polygon([(0, 0), (int(w * 0.62), 0), (int(w * 0.38), h), (0, h)], fill=BLUE)
    draw.polygon([(int(w * 0.62), 0), (w, 0), (w, h), (int(w * 0.38), h)], fill=RED)
    # Bande blanche de séparation
    draw.line([(int(w * 0.62), 0), (int(w * 0.38), h)], fill=WHITE, width=max(6, w // 90))
    # Vignettage
    shade = Image.new("L", (w, h), 0)
    sd = ImageDraw.Draw(shade)
    for i in range(0, h, 4):
        sd.rectangle([0, i, w, i + 4], fill=int(150 * (i / h) ** 1.6))
    img.paste(Image.new("RGB", (w, h), NAVY), (0, 0), shade)
    return img


def ball(draw, cx, cy, r):
    """Ballon blanc avec motif de pentagones noirs."""
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=WHITE, outline=NAVY, width=max(3, r // 18))

    def pentagon(px, py, pr, rot):
        pts = [
            (px + pr * math.cos(rot + k * 2 * math.pi / 5), py + pr * math.sin(rot + k * 2 * math.pi / 5))
            for k in range(5)
        ]
        draw.polygon(pts, fill=NAVY)

    pentagon(cx, cy, r * 0.28, -math.pi / 2)
    for k in range(5):
        angle = -math.pi / 2 + k * 2 * math.pi / 5
        px, py = cx + r * 0.72 * math.cos(angle), cy + r * 0.72 * math.sin(angle)
        pentagon(px, py, r * 0.2, angle + math.pi)


def shadowed_text(img, xy, text, size, fill, anchor="mm", stroke=None):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).text(
        (xy[0] + size // 14, xy[1] + size // 14), text, font=font(size), fill=(0, 0, 0, 170), anchor=anchor
    )
    layer = layer.filter(ImageFilter.GaussianBlur(size // 18))
    img.paste(layer, (0, 0), layer)
    d = ImageDraw.Draw(img)
    d.text(xy, text, font=font(size), fill=fill, anchor=anchor,
           stroke_width=stroke or max(2, size // 22), stroke_fill=NAVY)


def make_icon(path):
    w = h = 512
    img = split_background(w, h)
    d = ImageDraw.Draw(img)
    ball(d, 256, 210, 118)
    shadowed_text(img, (256, 392), "URF", 118, WHITE)
    shadowed_text(img, (256, 470), "RAGDOLL FOOTBALL", 34, GOLD)
    img.save(path)


def make_thumbnail(path):
    w, h = 1920, 1080
    img = split_background(w, h)
    d = ImageDraw.Draw(img)
    ball(d, 1600, 300, 210)  # en haut à droite : zone libre, ne touche aucun texte
    shadowed_text(img, (110, 190), "ULTIMATE", 150, WHITE, anchor="lm")
    shadowed_text(img, (110, 360), "RAGDOLL", 190, WHITE, anchor="lm")
    shadowed_text(img, (110, 540), "FOOTBALL", 190, GOLD, anchor="lm")
    shadowed_text(img, (110, 760), "TACLES · PLONGEONS · MATCHS CLASSÉS", 62, WHITE, anchor="lm")
    # Bandeau équipes : trois zones centrées
    d.rounded_rectangle([110, 860, 1130, 980], radius=24, fill=NAVY)
    d.text((340, 920), "AZUR", font=font(72), fill=BLUE, anchor="mm")
    d.text((620, 920), "VS", font=font(60), fill=WHITE, anchor="mm")
    d.text((900, 920), "VOLCAN", font=font(72), fill=RED, anchor="mm")
    img.save(path)


if __name__ == "__main__":
    out = Path(sys.argv[1] if len(sys.argv) > 1 else "publication")
    out.mkdir(parents=True, exist_ok=True)
    make_icon(out / "icone_512.png")
    make_thumbnail(out / "vignette_1920x1080.png")
    print(f"OK : {out}/icone_512.png, {out}/vignette_1920x1080.png")
