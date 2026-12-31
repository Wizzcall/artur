# Planche de huit dessins blancs pour l'arbitre : images/sifflet.py <sortie.png> (4 x 2 cases de 256)
import sys, math
from PIL import Image, ImageDraw
Q = 4; T = 256 * Q
B, V = 255, 0
def case(f):
    i = Image.new('L', (T, T), 0); d = ImageDraw.Draw(i); f(d, lambda *p: [round(x * T) for x in p], i); return i.resize((256, 256), Image.LANCZOS)
def ligne(d, u, pts, e, c=B):
    p = [tuple(u(x, y)) for x, y in pts]; w = round(e * T); d.line(p, fill=c, width=w, joint='curve')
    for x, y in p: d.ellipse([x - w / 2, y - w / 2, x + w / 2, y + w / 2], fill=c)
def sifflet(d, u, i):
    d.polygon([tuple(u(*p)) for p in ((.40, .34), (.93, .34), (.93, .50), (.62, .56), (.40, .56))], fill=B)
    d.ellipse(u(.12, .34, .62, .84), fill=B); d.ellipse(u(.26, .48, .48, .70), fill=V); d.ellipse(u(.33, .55, .45, .67), fill=B)
    d.rectangle(u(.66, .34, .73, .45), fill=V)
    for a, b, c, e in ((.30, .25, .24, .10), (.42, .22, .44, .06), (.54, .25, .62, .12)): ligne(d, u, ((a, b), (c, e)), .05)
def avantage(d, u, i):
    ligne(d, u, ((.12, .36), (.60, .36)), .10); d.polygon([tuple(u(*p)) for p in ((.56, .16), (.90, .36), (.56, .56))], fill=B)
    ligne(d, u, ((.12, .72), (.60, .72)), .10); d.polygon([tuple(u(*p)) for p in ((.56, .54), (.86, .72), (.56, .90))], fill=B)
def cartons(d, u, i):
    a = Image.new('L', i.size, 0); e = ImageDraw.Draw(a); e.rounded_rectangle(u(.34, .16, .70, .74), round(.05 * T), fill=B)
    r1 = a.rotate(16, center=(T // 2, T // 2), resample=Image.BICUBIC); r2 = a.rotate(-12, center=(T // 2, T // 2), resample=Image.BICUBIC, translate=(round(.10 * T), round(.08 * T)))
    i.paste(150, (0, 0), r1); e2 = Image.new('L', i.size, 0); f = ImageDraw.Draw(e2); f.rounded_rectangle(u(.31, .13, .73, .77), round(.07 * T), fill=B)
    i.paste(0, (0, 0), e2.rotate(-12, center=(T // 2, T // 2), resample=Image.BICUBIC, translate=(round(.10 * T), round(.08 * T)))); i.paste(B, (0, 0), r2)
def calmer(d, u, i): # deux paumes vers le bas
    for x in (.10, .54):
        d.rounded_rectangle(u(x, .30, x + .36, .46), round(.06 * T), fill=B)
        for k in range(4): d.rounded_rectangle(u(x + .02 + k * .085, .40, x + .085 + k * .085, .62 - abs(k - 1.5) * .02), round(.03 * T), fill=B)
        d.polygon([tuple(u(*p)) for p in ((x + .08, .74), (x + .28, .74), (x + .18, .88))], fill=B)
def video(d, u, i):
    d.rounded_rectangle(u(.08, .16, .92, .70), round(.06 * T), fill=B); d.rounded_rectangle(u(.15, .23, .85, .63), round(.03 * T), fill=V)
    d.polygon([tuple(u(*p)) for p in ((.42, .31), (.62, .43), (.42, .55))], fill=B); d.rectangle(u(.45, .70, .55, .80), fill=B); d.rounded_rectangle(u(.28, .79, .72, .87), round(.03 * T), fill=B)
def drapeau(d, u, i):
    ligne(d, u, ((.24, .12), (.24, .90)), .075); d.polygon([tuple(u(*p)) for p in ((.30, .12), (.88, .20), (.88, .56), (.30, .50))], fill=B)
    d.polygon([tuple(u(*p)) for p in ((.59, .16), (.88, .20), (.88, .38), (.59, .345))], fill=110); d.polygon([tuple(u(*p)) for p in ((.30, .31), (.59, .345), (.59, .53), (.30, .50))], fill=110)
def oeil(d, u, i):
    p = [(.06 + .88 * k / 60, .5 - .30 * math.sin(math.pi * k / 60)) for k in range(61)] + [(.94 - .88 * k / 60, .5 + .30 * math.sin(math.pi * k / 60)) for k in range(61)]
    d.polygon([tuple(u(*q)) for q in p], fill=B); d.ellipse(u(.33, .33, .67, .67), fill=V); d.ellipse(u(.41, .41, .59, .59), fill=B)
def chrono(d, u, i):
    d.ellipse(u(.14, .20, .86, .92), fill=B); d.ellipse(u(.22, .28, .78, .84), fill=V); d.rounded_rectangle(u(.41, .04, .59, .13), round(.03 * T), fill=B); d.rectangle(u(.46, .10, .54, .22), fill=B)
    ligne(d, u, ((.50, .56), (.50, .38)), .07); ligne(d, u, ((.50, .56), (.63, .63)), .07)
r = Image.new('RGBA', (1024, 512), (255, 255, 255, 0))
for k, f in enumerate((sifflet, avantage, cartons, calmer, video, drapeau, oeil, chrono)):
    a = case(f); c = Image.new('RGBA', (256, 256), (255, 255, 255, 0)); c.putalpha(a); r.paste(c, (k % 4 * 256, k // 4 * 256))
r.save(sys.argv[1])
