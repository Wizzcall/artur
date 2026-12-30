# Fabrique les textures peintes : public, gazon, filet, ciel. Tout est dessiné ici, rien n'est repris d'ailleurs.
import sys, random, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
D = sys.argv[1] + '/'
PEAUX = [(240,200,168),(214,164,124),(160,110,78),(108,72,52),(228,184,146)]
CHEV = [(30,24,22),(66,44,30),(120,84,48),(20,18,20),(190,150,90),(90,90,94)]
def foule(nom, graine, tons):
    r = random.Random(graine); k = 3; W, H = 1024, 128
    im = Image.new('RGBA', (W*k, H*k), (0,0,0,0)); d = ImageDraw.Draw(im)
    n = 27; pas = W*k/n
    for i in range(n):
        if r.random() < .03: continue
        cx = (i+.5)*pas + r.uniform(-4,4)*k; h = r.uniform(-6,5)*k
        peau = r.choice(PEAUX); hab = r.choice(tons); omb = tuple(int(c*.62) for c in hab); cl = tuple(min(255,int(c*1.18)+8) for c in hab)
        y0 = 58*k + h; l = 13.5*k
        leve = r.random()
        def bras(s, haut):
            ex, ey = cx + s*l*.95, y0 + 9*k
            if haut: mx, my = cx + s*(l*1.25), y0 - r.uniform(26,38)*k
            else: mx, my = cx + s*l*.55, y0 + 34*k
            d.line((ex,ey,(ex+mx)/2+s*3*k,(ey+my)/2,mx,my), fill=omb if s>0 else hab, width=int(6.2*k), joint='curve'); d.ellipse((mx-3.6*k,my-3.6*k,mx+3.6*k,my+3.6*k), fill=peau)
            return mx, my
        a = leve < .42; b = leve < .3 or .42 < leve < .5
        m1 = bras(-1, a); m2 = bras(1, b)
        d.rounded_rectangle((cx-l, y0, cx+l, H*k+20), radius=8*k, fill=hab)
        d.rectangle((cx+l*.35, y0+7*k, cx+l, H*k), fill=omb); d.line((cx-l*.8, y0+4*k, cx-l*.8, H*k), fill=cl, width=2*k)
        d.rectangle((cx-3*k, y0-6*k, cx+3*k, y0+3*k), fill=tuple(int(c*.8) for c in peau))
        if r.random() < .3:
            e = r.choice(tons); d.rounded_rectangle((cx-7.5*k, y0-2*k, cx+7.5*k, y0+5*k), radius=3*k, fill=e); d.rectangle((cx+1*k, y0+3*k, cx+6*k, y0+26*k), fill=e)
        ty = y0 - 13*k; R = 8.2*k
        d.ellipse((cx-R*.88, ty-R, cx+R*.88, ty+R*1.12), fill=peau)
        c = r.choice(CHEV)
        d.pieslice((cx-R, ty-R*1.18, cx+R, ty+R*.9), 180, 360, fill=c)
        if r.random() < .3: d.rectangle((cx-R, ty-R*.2, cx-R*.7, ty+R*.9), fill=c); d.rectangle((cx+R*.7, ty-R*.2, cx+R, ty+R*.9), fill=c)
        for s in (-1,1): d.ellipse((cx+s*3*k-1.1*k, ty+.5*k, cx+s*3*k+1.1*k, ty+2.8*k), fill=(30,24,24))
        if r.random() < .5: d.ellipse((cx-2.6*k, ty+4*k, cx+2.6*k, ty+7*k), fill=(90,24,28))
        if a and b and r.random() < .5:
            e, f = r.choice(tons), r.choice(tons); y = min(m1[1],m2[1]); d.rectangle((m1[0], y-5*k, m2[0], y+5*k), fill=e)
            for q in range(4): x = m1[0]+(m2[0]-m1[0])*(q+.25)/4; d.rectangle((x, y-5*k, x+3*k, y+5*k), fill=f)
        elif a and r.random() < .16: d.rounded_rectangle((m1[0]-3*k,m1[1]-9*k,m1[0]+3*k,m1[1]+2*k), radius=k, fill=(20,22,30)); d.rectangle((m1[0]-2*k,m1[1]-8*k,m1[0]+2*k,m1[1]+k), fill=(210,235,255))
    p = np.asarray(im.resize((W,H), Image.LANCZOS)).astype(float)
    g = np.linspace(1.04, .55, H)[:,None,None]; p[:,:,:3] *= g # l'ombre monte d'entre les rangs
    Image.fromarray(p.clip(0,255).astype('uint8')).save(D+nom+'.png')
VIFS = [(222,40,48),(236,238,244),(34,92,214),(26,30,42),(248,206,40),(20,140,86),(120,130,150),(236,120,40),(70,50,120),(236,238,244),(26,30,42)]
foule('foule1', 4, VIFS); foule('foule2', 9, VIFS)
rng = np.random.default_rng(2); n = 512
def bruit(s):
    f = np.fft.fft2(rng.standard_normal((n,n))); y,x = np.meshgrid(np.fft.fftfreq(n),np.fft.fftfreq(n)); g = np.fft.ifft2(f*np.exp(-((x*s[0])**2+(y*s[1])**2)*20)).real; return (g-g.min())/(g.max()-g.min())
g = .5*bruit((.35,1.6)) + .3*bruit((.5,.5)) + .2*bruit((14,14)); g = (g-g.mean())/g.std()
c = np.stack([78+17*g, 142+24*g, 52+13*g], -1); Image.fromarray(c.clip(0,255).astype('uint8')).resize((1024,1024), Image.BICUBIC).save(D+'gazon.png')
im = Image.new('RGBA', (512,512), (255,255,255,0)); d = ImageDraw.Draw(im)
for i in range(9):
    for a,b in (((i*64,0),(i*64,512)),((0,i*64),(512,i*64))): d.line((*a,*b), fill=(255,255,255,235), width=7)
im.save(D+'filet.png')
y = np.linspace(0,1,1024)[:,None]; s = np.zeros((1024,1024,3)); s[:] = (9,13,30); s += (np.random.default_rng(1).random((1024,1024,1))>.9996)*np.array([150,160,190]); im = Image.fromarray(s.clip(0,255).astype('uint8')).filter(ImageFilter.GaussianBlur(.8)); im.save(D+'ciel.png')
