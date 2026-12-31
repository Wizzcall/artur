"""Compose l'intro : passes 3D + interface animée + feux d'artifice + caméra portée.
  python intro.py <passes> <captures_ecran> <sortie.mp4> [apercu s1 s2 ...]"""
import sys, json, subprocess, math, numpy as np, cv2, OpenEXR
from multiprocessing import Pool
P, UI, OUT = sys.argv[1:4]; FPS, S0, S1 = 30, -9.0, 5.0; W, H = 1920, 1080
cv2.setNumThreads(1)
def exr(n):
    c = OpenEXR.File(f'{P}/{n}.exr').channels(); a = (c.get('RGB') or c.get('RGBA')).pixels
    return np.nan_to_num(a[..., 2::-1].astype('f4'))
# plan : (début, fin, vue, zoom début, zoom fin) ; s = secondes autour de minuit
CUTS = [(-9, -4, 'large', 1.02, 1.17), (-4, .95, 'close', 1.0, 1.10), (.95, 2.5, 'large', 1.10, 1.16), (2.5, 5, 'close', 1.06, 1.12)]
V = {}
def init():
    for v in ('large', 'close'):
        d = {k: exr(f'{v}_{k}') for k in ('amb', 'ecran', 'feu', 'm_ecran', 'm_fen')}
        d['m_ecran'] = d['m_ecran'][..., :1].clip(0, 1); d['m_fen'] = d['m_fen'][..., :1].clip(0, 1)
        d['ecran'] = d['ecran']*(1-d['m_ecran'])           # lumière indirecte seulement
        h, w = d['amb'].shape[:2]; d['wh'] = (w, h)
        d['q'] = np.float32(json.load(open(f'{P}/{v}_quad.json')))*[w, h]
        f = exr(f'{v}_fond'); f = cv2.resize(f, (w, h)) if f.shape[:2] != (h, w) else f; d['fond'] = f
        d['amb'] = np.where(d['m_fen'] > .97, 0, np.maximum(d['amb']-f*d['m_fen'], 0)).astype('f4')      # premier plan détaché de la ville
        d['pack'] = np.dstack([d.pop('amb'), d.pop('ecran')]), np.dstack([d.pop('feu'), d.pop('m_ecran'), d.pop('m_fen')]); V[v] = d
ease = lambda x: (lambda x: x*x*(3-2*x))(min(1, max(0, x)))
def shake(s, a):
    f = lambda k, p: math.sin(s*k+p)*.6+math.sin(s*k*2.3+p*2)*.3+math.sin(s*k*4.9+p*3)*.1
    return a*f(1.1, .3), a*.8*f(1.35, 2), .0016*f(.9, 4)
# traces de doigts et poussière sur la dalle (visibles seulement là où elle reflète)
_r = np.random.default_rng(5); SMU = np.zeros((625, 1000), 'f4')
for _ in range(26):
    _x, _y = _r.uniform(0, 1000), _r.uniform(150, 625); cv2.ellipse(SMU, (int(_x), int(_y)), (int(_r.uniform(12, 20)), int(_r.uniform(18, 70))), _r.uniform(-50, 50), 0, 360, float(_r.uniform(.2, .6)), -1, cv2.LINE_AA)
SMU = cv2.GaussianBlur(SMU, (0, 0), 6)*(.6+.4*cv2.GaussianBlur(_r.normal(0, 1, SMU.shape).astype('f4'), (0, 0), 1.2)*2)
for _ in range(240): cv2.circle(SMU, (int(_r.uniform(0, 1000)), int(_r.uniform(0, 625))), 1, float(_r.uniform(.4, 1.3)), -1, cv2.LINE_AA)
SMU = np.clip(SMU, 0, 1.4)
_n = [cv2.GaussianBlur(_r.normal(0, 1, (2200, 300)).astype('f4'), (0, 0), k) for k in (9, 22)]; _n = [x/x.std() for x in _n]
def vapeur(s):
    """Volutes au-dessus de la tasse (300x360), qui montent et se tordent."""
    h, w = 360, 300; y, x = np.mgrid[0:h, 0:w].astype('f4'); up = 1-y/h
    dx = 26*up*np.sin(y*.021+s*1.1)+15*up*np.sin(y*.043+s*1.9+1)
    a = cv2.remap(_n[0], (x+dx) % 299, (y*1.0+s*62+200) % 2199, cv2.INTER_LINEAR); b = cv2.remap(_n[1], (x+dx*.6) % 299, (y+s*40+500) % 2199, cv2.INTER_LINEAR)
    lar = 24+58*up; return cv2.GaussianBlur((np.clip(.35+.5*a+.45*b, 0, 2)*np.exp(-((x-w/2-dx*.5)/lar)**2)*np.clip(up*9, 0, 1)*np.clip((1-up)*1.5, 0, 1)**1.4).astype('f4'), (0, 0), 2.5)
rng = np.random.default_rng(11); BUR = []
COL = np.float32([[.35, .45, 1], [.25, .3, 1], [1, .75, .3], [.45, .6, 1], [1, .95, .9], [1, .4, .25]])[:, ::1]  # RVB
for i in range(26):
    t0 = .04+i*.2+rng.uniform(0, .16); n = int(rng.integers(50, 90)); a = rng.uniform(0, 6.28, n); z = rng.uniform(-1, 1, n); r = np.sqrt(1-z*z)
    BUR.append((t0, rng.uniform(.12, .98), rng.uniform(.04, .27), np.stack([np.cos(a)*r, z], 1)*rng.uniform(.8, 1.05, (n, 1)), COL[rng.integers(6)], rng.uniform(.6, 1.2), rng.uniform(0, 6, n)))
def fw(s, v):
    """Feux d'artifice défocalisés (bokeh) + niveau de lumière projeté dans la pièce."""
    im = np.zeros((270*2, 480*2, 3), 'f4'); lum = np.zeros(3, 'f4'); R = 5 if v == 'large' else 12; sc = 150 if v == 'large' else 235
    for t0, x, y, d, c, g, ph in BUR:
        t = s-t0
        if t < 0 or t > 2.1: continue
        k = (1-math.exp(-3.2*t)); al = math.exp(-1.9*t)*g; lum += c*al*(1 if t > .03 else .4)
        p = np.stack([x*960+d[:, 0]*sc*k, y*540+d[:, 1]*sc*k+26*t*t], 1); tw = .65+.35*np.sin(ph+t*22); lay = np.zeros((540, 960), 'f4')
        for (a, b), w in zip(p, tw):
            if -30 < a < 990 and -30 < b < 570: 
                q = np.zeros_like(lay[:1]); cv2.circle(lay, (int(a*8), int(b*8)), R*8, float(w), -1, cv2.LINE_AA, 3)
        im += lay[..., None]*c*al*(1.5 if v == 'large' else .8)
    return cv2.resize(cv2.GaussianBlur(im, (0, 0), 1.0), (W, H)), lum
def frame(i, small=False):
    s = S0+i/FPS; a, b, v, z0, z1 = [c for c in CUTS if c[0] <= s+1e-6 < c[1]][0]; d = V[v]; w, h = d['wh']
    k = (s-a)/(b-a); z = z0+(z1-z0)*(k if v == 'large' else ease(k*.9+.05)); sx, sy, ro = shake(s+(3 if v == 'close' else 0), 5 if v == 'large' else 7)
    q = d['q']; f = W/w; c = q.mean(0); foc = np.array([w/2, h/2])*.45+c*.55
    A = np.float32([[math.cos(ro)*z*f, -math.sin(ro)*z*f, 0], [math.sin(ro)*z*f, math.cos(ro)*z*f, 0], [0, 0, 1]])
    tgt = foc*f*(z*0+1); A[:2, 2] = tgt-(A[:2, :2] @ foc)+[sx, sy]
    # plongée finale : l'écran vient remplir l'image
    e = max(0, (s-4.3)/.62); e = min(1, e)**2.4 if e < 1 else 1
    if e > 0:
        Q = cv2.perspectiveTransform(q[None].astype('f4'), A)[0]; F = np.float32([[0, -60], [W, -60], [W, H+60], [0, H+60]])
        A = cv2.getPerspectiveTransform(q.astype('f4'), (Q*(1-e)+F*e).astype('f4'))
    wp = lambda x: cv2.warpPerspective(x, A, (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    A3 = wp(d['pack'][0][..., :3].copy()); E3 = wp(d['pack'][0][..., 3:].copy()); F3 = wp(d['pack'][1][..., :3].copy()); M = wp(d['pack'][1][..., 3:].copy())
    me, mf = M[..., :1].copy(), M[..., 1:2].copy()
    ui = cv2.imread(f'{UI}/{min(i, 419):04d}.jpg')
    if v == 'large': ui = cv2.resize(ui, None, fx=.42, fy=.42, interpolation=cv2.INTER_AREA)
    elif e < .5: ui = cv2.resize(ui, None, fx=.72, fy=.72, interpolation=cv2.INTER_AREA)
    uh, uw = ui.shape[:2]; ui = (ui.astype('f4')/255)**2.2; avg = ui.reshape(-1, 3).mean(0)+.004
    Hq = A @ cv2.getPerspectiveTransform(np.float32([[0, 0], [uw, 0], [uw, uh], [0, uh]]), q.astype('f4'))
    scr = cv2.warpPerspective(ui, Hq.astype('f8'), (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)+.0035
    # parallaxe : la ville, loin derrière, glisse moins vite que le bureau
    par = A.copy() if e == 0 else A; 
    if e == 0: par[0, 2] -= 1.9*sx-(k-.5)*(16 if v == 'large' else 24); par[1, 2] -= 1.9*sy
    vil = cv2.warpPerspective(d['fond'], par, (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    img = (A3+vil*mf)*.92*(1+.012*math.sin(s*31)*math.sin(s*7.3))+E3*avg*3.4
    if s > 0:
        b_, l_ = fw(s, v); img += b_[..., ::-1]*mf*(1-me)*1.1+F3*np.minimum(l_[::-1], 3)*.42
    sm = cv2.warpPerspective(SMU, (A @ cv2.getPerspectiveTransform(np.float32([[0, 0], [1000, 0], [1000, 625], [0, 625]]), q.astype('f4'))).astype('f8'), (W, H))[..., None]
    img = img*(1+sm*me*(1.5 if v == 'close' else .8)*(1-ease(e)))+sm*me*.0022*(1-ease(e))
    if v == 'large':
        X, Y = cv2.perspectiveTransform(np.float32([[[.853*w, .675*h]]]), A)[0, 0]; vs = 1.05*z; st = vapeur(s+20); st = cv2.resize(st, None, fx=vs, fy=vs); hh, ww = st.shape
        x0, y0 = int(X-ww/2), int(Y-hh); xa, ya, xb, yb = max(0, x0), max(0, y0), min(W, x0+ww), min(H, y0+hh)
        if xb > xa and yb > ya: img[ya:yb, xa:xb] += st[ya-y0:yb-y0, xa-x0:xb-x0, None]*np.float32([.028, .036, .052])*(1+.6*float(ease(s*2)))
    img = img*(1-me*.35*ease(e))+scr*me*1.05
    fo = {(-4,): 7.5}.get((a,), 5 if a == 2.5 else 0)*max(0, 1-(s-a)/.42)**2+(1.3*math.sin((s-a-.42)*14)*math.exp(-(s-a-.42)*9) if v == 'close' and s-a > .42 else 0)
    if abs(fo) > .35: img = cv2.GaussianBlur(img, (0, 0), abs(fo))            # l'autofocus cherche puis accroche
    g = cv2.resize(cv2.GaussianBlur(cv2.resize(np.minimum(img, 4), (480, 270), interpolation=cv2.INTER_AREA), (0, 0), 9), (W, H))
    img = img*.93+g*.10
    if e < 1:
        yy, xx = np.mgrid[-1:1:H*1j, -1:1:W*1j].astype('f4'); img *= (1-.30*(1-ease(e))*np.clip((xx**2+yy**2*.8)-.25, 0, 2)/1.5)[..., None]
    x = img*1.55; x = (x*(2.51*x+.03))/(x*(2.43*x+.59)+.14)      # courbe filmique
    x = np.clip(x, 0, 1)**(1/2.2)
    if e < .3:                                                                  # légère aberration chromatique sur les bords
        for ch, kz in ((0, 1.0009), (2, .9991)): x[..., ch] = cv2.warpAffine(x[..., ch].copy(), np.float32([[kz, 0, W/2*(1-kz)], [0, kz, H/2*(1-kz)]]), (W, H), borderMode=cv2.BORDER_REPLICATE)
    r = np.random.default_rng(i); n = cv2.GaussianBlur(r.normal(0, 1, (H, W, 1)).astype('f4'), (0, 0), .7)[..., None]
    x = x+n*.017*(1-x*.6)*(1-.8*ease(e))
    if s < -8.2: x = x*ease((s+9)/.8)
    return (np.clip(x, 0, 1)*255).astype('u1')
if __name__ == '__main__':
    if len(sys.argv) > 4:
        init(); fs = [frame(round((float(s)-S0)*FPS)) for s in sys.argv[4:]]; fs = [cv2.resize(x, (960, 540), interpolation=cv2.INTER_AREA) for x in fs]
        cv2.imwrite(OUT, np.vstack([np.hstack(fs[j:j+2]) for j in range(0, len(fs), 2)])); sys.exit()
    ff = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'bgr24', '-s', f'{W}x{H}', '-r', '30', '-i', '-', '-c:v', 'libx264', '-crf', '17', '-preset', 'veryfast', '-pix_fmt', 'yuv420p', OUT], stdin=subprocess.PIPE)
    with Pool(4, init) as p:
        for x in p.imap(frame, range(round((S1-S0)*FPS)), 4): ff.stdin.write(x.tobytes())
    ff.stdin.close(); ff.wait()
