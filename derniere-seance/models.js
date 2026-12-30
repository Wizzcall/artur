// Personnages, textures et accessoires, tous fabriqués par le code.
const T = THREE;
const rnd = (seed => () => ((seed = (seed * 16807) % 2147483647) - 1) / 2147483646)(1931);

// Fusionne plusieurs formes colorées en un seul objet (moins de travail pour le téléphone)
function fuse(parts) {
  const P = [], N = [], C = [], U = [], I = [], m = new T.Matrix4(), q = new T.Quaternion(), e = new T.Euler(), col = new T.Color();
  for (const [g, color, p = [0, 0, 0], r = [0, 0, 0], s = [1, 1, 1]] of parts) {
    const geo = g.clone();
    m.compose(new T.Vector3(...p), q.setFromEuler(e.set(...r)), new T.Vector3(...s));
    geo.applyMatrix4(m); if (color) col.set(color); const gc = geo.attributes.color; // sans couleur : garde celles de la forme
    const base = P.length / 3, a = geo.attributes, n = a.position.count;
    for (const [to, from] of [[P, a.position], [N, a.normal], [U, a.uv]]) for (const x of from.array) to.push(x);
    if (color || !gc) for (let i = 0; i < n; i++) C.push(col.r, col.g, col.b); else C.push(...gc.array);
    const idx = geo.index ? geo.index.array : [...Array(n).keys()];
    for (const i of idx) I.push(i + base);
  }
  const g = new T.BufferGeometry();
  g.setAttribute('position', new T.Float32BufferAttribute(P, 3));
  g.setAttribute('normal', new T.Float32BufferAttribute(N, 3));
  g.setAttribute('color', new T.Float32BufferAttribute(C, 3));
  g.setAttribute('uv', new T.Float32BufferAttribute(U, 2));
  g.setIndex(I);
  return g;
}
const box = (x, y, z) => new T.BoxGeometry(x, y, z);
const cyl = (a, b, h, n = 14) => new T.CylinderGeometry(a, b, h, n);
const ball = (r, w = 18, h = 12) => new T.SphereGeometry(r, w, h);

function canvasTex(w, h, draw, repeat) {
  const c = document.createElement('canvas'); c.width = w; c.height = h;
  draw(c.getContext('2d'), w, h);
  const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace; t.anisotropy = 4;
  if (repeat) { t.wrapS = t.wrapT = T.RepeatWrapping; t.repeat.set(...repeat); }
  return t;
}
function stains(x, w, h, n, a) {
  for (let i = 0; i < n; i++) {
    const px = rnd() * w, py = rnd() * h, r = 20 + rnd() * 90, g = x.createRadialGradient(px, py, 0, px, py, r);
    g.addColorStop(0, `rgba(8,4,2,${a * rnd()})`); g.addColorStop(1, 'rgba(8,4,2,0)');
    x.fillStyle = g; x.fillRect(0, 0, w, h);
  }
}
// Le héros mignon des affiches
function petitZip2D(x, cx, cy, r) {
  x.fillStyle = '#2b3f86'; for (let i = 0; i < 9; i++) { const a = -2.9 + i * .33; x.beginPath(); x.moveTo(cx + Math.cos(a - .22) * r * .8, cy + Math.sin(a - .22) * r * .8); x.lineTo(cx + Math.cos(a) * r * 1.5, cy + Math.sin(a) * r * 1.5); x.lineTo(cx + Math.cos(a + .22) * r * .8, cy + Math.sin(a + .22) * r * .8); x.fill(); }
  x.beginPath(); x.arc(cx, cy, r, 0, 7); x.fill(); x.fillStyle = '#e8c9a4'; x.beginPath(); x.ellipse(cx, cy + r * .28, r * .72, r * .62, 0, 0, 7); x.fill();
  for (const s of [-1, 1]) { x.fillStyle = '#fff'; x.beginPath(); x.ellipse(cx + s * r * .34, cy - r * .12, r * .24, r * .32, 0, 0, 7); x.fill(); x.fillStyle = '#20321f'; x.beginPath(); x.arc(cx + s * r * .3, cy - r * .06, r * .11, 0, 7); x.fill(); }
  x.fillStyle = '#1a1414'; x.beginPath(); x.ellipse(cx, cy + r * .24, r * .13, r * .1, 0, 0, 7); x.fill(); x.strokeStyle = '#5a2320'; x.lineWidth = r * .05; x.beginPath(); x.arc(cx, cy + r * .3, r * .36, .4, 2.74); x.stroke(); x.fillStyle = '#e0a020'; x.fillRect(cx - r * .7, cy + r * .82, r * 1.4, r * .24);
}
const Tex = {
  drap: () => canvasTex(256, 512, (x, w, h) => {
    x.fillStyle = '#3b0b10'; x.fillRect(0, 0, w, h);
    for (let i = 0; i < 8; i++) { const g = x.createLinearGradient(i * 32, 0, i * 32 + 32, 0); g.addColorStop(0, '#22060a'); g.addColorStop(.5, '#6a1720'); g.addColorStop(1, '#22060a'); x.fillStyle = g; x.fillRect(i * 32, 0, 32, 380); }
    x.fillStyle = '#8a6a2e'; x.fillRect(0, 376, w, 10); x.fillStyle = '#24130b'; x.fillRect(0, 386, w, 126); stains(x, w, h, 5, .6);
  }, [1, 1]),
  hall: () => canvasTex(512, 512, (x, w, h) => {
    x.fillStyle = '#7b6a55'; x.fillRect(0, 0, w, h); x.fillStyle = '#6b1a1c'; x.fillRect(0, 60, w, 230);
    for (let i = 0; i < 4; i++) { x.strokeStyle = '#b98f42'; x.lineWidth = 5; for (let k = 0; k < 4; k++) { x.beginPath(); x.arc(64 + i * 128, 290, 56 - k * 14, Math.PI, 0); x.stroke(); } x.beginPath(); x.moveTo(i * 128, 60); x.lineTo(i * 128, 290); x.stroke(); }
    x.fillStyle = '#b98f42'; x.fillRect(0, 54, w, 8); x.fillRect(0, 288, w, 10); x.fillStyle = '#2b2420'; x.fillRect(0, 298, w, 214); x.fillStyle = '#3d332c'; for (let i = 0; i < 4; i++) x.fillRect(i * 128 + 10, 316, 108, 170); stains(x, w, h, 10, .7);
  }, [1, 1]),
  carreau: () => canvasTex(512, 512, (x, w, h) => { x.fillStyle = '#5b5a52'; x.fillRect(0, 0, w, h); for (let j = 0; j < 8; j++) for (let i = 0; i < 8; i++) { const v = 165 + rnd() * 35; x.fillStyle = j === 4 ? '#5a2a26' : `rgb(${v},${v - 2},${v - 16})`; x.fillRect(i * 64 + 2, j * 64 + 2, 60, 60); } stains(x, w, h, 16, .75); x.fillStyle = 'rgba(70,30,14,.35)'; for (let i = 0; i < 6; i++) x.fillRect(rnd() * w, rnd() * 200, 5, 90 + rnd() * 200); }, [1, 1]),
  beton: () => canvasTex(512, 512, (x, w, h) => { x.fillStyle = '#5d5a55'; x.fillRect(0, 0, w, h); for (let i = 0; i < 5000; i++) { const v = 60 + rnd() * 70; x.fillStyle = `rgba(${v},${v},${v - 6},.25)`; x.fillRect(rnd() * w, rnd() * h, 3, 3); } x.strokeStyle = 'rgba(15,14,12,.7)'; x.lineWidth = 2; for (let i = 0; i < 6; i++) { let a = rnd() * w, b = rnd() * h; x.beginPath(); x.moveTo(a, b); for (let k = 0; k < 9; k++) x.lineTo(a += rnd() * 50 - 25, b += rnd() * 40); x.stroke(); } stains(x, w, h, 14, .7); }, [1, 1]),
  damier: () => canvasTex(512, 512, (x, w, h) => { for (let j = 0; j < 4; j++) for (let i = 0; i < 4; i++) { x.fillStyle = (i + j) & 1 ? '#1d1a1a' : '#a59c8a'; x.fillRect(i * 128, j * 128, 128, 128); x.strokeStyle = 'rgba(120,110,95,.25)'; for (let k = 0; k < 5; k++) { let a = i * 128 + rnd() * 128, b = j * 128 + rnd() * 128; x.beginPath(); x.moveTo(a, b); x.bezierCurveTo(a + 30, b + 10, a + 10, b + 40, a + 50, b + 30); x.stroke(); } } stains(x, w, h, 14, .6); }, [1, 1]),
  affiche: n => canvasTex(384, 540, (x, w, h) => {
    const d = [['ZIP !', 'Plus vite que la peur', '#e7a93c', '#234a7a'], ['L’HORLOGE', 'Il te reste une minute', '#b8c4c0', '#26302e'], ['MARÉE', 'Rien ne remonte', '#7fb0bf', '#0c2230'], ['DEMAIN', 'La suite arrive', '#d9583c', '#2a0f12']][n % 4]; const g = x.createLinearGradient(0, 0, 0, h); g.addColorStop(0, d[2]); g.addColorStop(1, d[3]); x.fillStyle = g; x.fillRect(0, 0, w, h);
    x.fillStyle = d[3]; if (n % 4 === 0) { petitZip2D(x, w / 2, 300, 105); } else if (n % 4 === 1) { x.beginPath(); x.arc(w / 2, 250, 120, 0, 7); x.fill(); x.strokeStyle = d[2]; x.lineWidth = 9; x.beginPath(); x.moveTo(w / 2, 250); x.lineTo(w / 2 - 8, 150); x.moveTo(w / 2, 250); x.lineTo(w / 2 - 34, 170); x.stroke(); } else if (n % 4 === 2) { for (let i = 0; i < 6; i++) { x.fillStyle = `rgba(6,20,30,${.25 + i * .12})`; x.beginPath(); x.moveTo(0, 220 + i * 40); x.bezierCurveTo(120, 180 + i * 40, 250, 270 + i * 40, w, 220 + i * 40); x.lineTo(w, h); x.lineTo(0, h); x.fill(); } } else { x.beginPath(); x.moveTo(60, 400); x.lineTo(150, 130); x.lineTo(234, 130); x.lineTo(324, 400); x.fill(); x.fillStyle = d[2]; x.fillRect(172, 190, 40, 210); }
    x.fillStyle = '#f5ead2'; x.textAlign = 'center'; x.font = '400 66px Limelight, Georgia, serif'; x.fillText(d[0], w / 2, 462); x.font = '600 22px system-ui, sans-serif'; x.fillText(d[1], w / 2, 502); stains(x, w, h, 4, .5);
  }),
  carpet: (rep, gris) => canvasTex(256, 256, (x, w, h) => {
    const [fond, a, b, d] = gris ? ['#3b3936', '#191817', '#77716a', '#2a2826'] : ['#5a0f14', '#2a0709', '#8a5a22', '#470b10'];
    x.fillStyle = fond; x.fillRect(0, 0, w, h);
    for (let j = -1; j < 5; j++) for (let i = -1; i < 5; i++) {
      const cx = i * 64 + (j & 1 ? 32 : 0), cy = j * 64 + 64;
      [a, b, d, b, a].forEach((c, k) => { x.beginPath(); x.arc(cx, cy, 32 - k * 6, Math.PI, 0); x.fillStyle = c; x.fill(); });
    }
    for (let i = 0; i < 5000; i++) { x.fillStyle = `rgba(0,0,0,${rnd() * .3})`; x.fillRect(rnd() * w, rnd() * h, 2, 1); }
    stains(x, w, h, 5, .6);
  }, rep),
  wall: kind => canvasTex(512, 512, (x, w, h) => {
    x.fillStyle = '#6b5a45'; x.fillRect(0, 0, w, h);
    for (let i = 0; i < 16; i++) { x.fillStyle = i & 1 ? '#75624a' : '#5f4f3c'; x.fillRect(i * 32, 0, 32, h); }
    x.fillStyle = '#8d7650';
    for (let j = 0; j < 6; j++) for (let i = 0; i < 8; i++) {
      const cx = i * 64 + 32, cy = j * 76 + (i & 1 ? 38 : 0);
      x.beginPath(); x.moveTo(cx, cy - 18); x.quadraticCurveTo(cx + 13, cy, cx, cy + 18); x.quadraticCurveTo(cx - 13, cy, cx, cy - 18); x.fill();
    }
    x.fillStyle = '#2c1a10'; x.fillRect(0, 340, w, 172); x.fillStyle = '#4b2d1a'; x.fillRect(0, 336, w, 12); x.fillRect(0, 488, w, 24);
    for (let i = 0; i < 4; i++) { x.fillStyle = '#1b0f08'; x.fillRect(i * 128 + 14, 364, 100, 110); x.fillStyle = '#3a2214'; x.fillRect(i * 128 + 20, 370, 90, 100); }
    if (kind === 'door') {
      x.fillStyle = '#170c06'; x.fillRect(146, 90, 220, 422); x.fillStyle = '#42210f'; x.fillRect(162, 106, 188, 406);
      x.fillStyle = '#2b1409'; x.fillRect(184, 130, 144, 150); x.fillRect(184, 310, 144, 160);
      x.fillStyle = '#b98f42'; x.beginPath(); x.arc(330, 318, 9, 0, 7); x.fill();
      x.font = '700 44px Georgia'; x.textAlign = 'center'; x.fillText('E7', 256, 220);
    }
    if (kind === 'portrait') {
      x.fillStyle = '#8a6a30'; x.fillRect(166, 60, 180, 230); x.fillStyle = '#0d0a08'; x.fillRect(182, 76, 148, 198);
      x.fillStyle = '#4c4035'; x.beginPath(); x.ellipse(256, 262, 62, 60, 0, Math.PI, 0); x.fill();
      x.fillStyle = '#a5937c'; x.beginPath(); x.ellipse(256, 160, 32, 44, 0, 0, 7); x.fill();
      x.fillStyle = '#0d0a08'; for (let i = 0; i < 60; i++) x.fillRect(222 + rnd() * 68, 128 + rnd() * 50, 14, 5);
    }
    stains(x, w, h, 12, .8);
    const g = x.createLinearGradient(0, 0, 0, h); g.addColorStop(0, 'rgba(0,0,0,.65)'); g.addColorStop(.3, 'rgba(0,0,0,0)'); g.addColorStop(1, 'rgba(0,0,0,.4)');
    x.fillStyle = g; x.fillRect(0, 0, w, h);
  }),
  face: () => canvasTex(1024, 512, (x, w, h) => {
    x.fillStyle = '#c99f86'; x.fillRect(0, 0, w, h); const c = 256;
    for (const s of [-1, 1]) {
      const g = x.createRadialGradient(c + s * 38, 240, 4, c + s * 38, 240, 44); g.addColorStop(0, 'rgba(70,40,34,.8)'); g.addColorStop(1, 'rgba(70,40,34,0)'); x.fillStyle = g; x.fillRect(c - 90, 190, 180, 100);
      x.fillStyle = '#efe9e0'; x.beginPath(); x.ellipse(c + s * 38, 240, 18, 11, 0, 0, 7); x.fill(); x.fillStyle = '#2a1a12'; x.beginPath(); x.arc(c + s * 38, 240, 8, 0, 7); x.fill();
      x.strokeStyle = '#2a1c14'; x.lineWidth = 7; x.beginPath(); x.moveTo(c + s * 16, 216); x.quadraticCurveTo(c + s * 38, 203, c + s * 62, 214); x.stroke();
    }
    x.fillStyle = '#5a2320'; x.beginPath(); x.ellipse(c, 338, 24, 11, 0, 0, 7); x.fill(); x.strokeStyle = '#8d5a4c'; x.lineWidth = 5; x.beginPath(); x.ellipse(c, 338, 30, 15, 0, 0, 7); x.stroke();
  }),
};

function headGeo() {
  const g = ball(1, 44, 32), p = g.attributes.position, v = new T.Vector3(), b = (dx, dy, w) => Math.exp(-(dx * dx + dy * dy) / w);
  for (let i = 0; i < p.count; i++) {
    v.fromBufferAttribute(p, i);
    let { x, y, z } = v; const front = Math.max(0, z);
    let k = 1 - .2 * Math.max(0, -y) * (1 - .3 * front);
    k -= front * .2 * (b(x - .23, y - .12, .02) + b(x + .23, y - .12, .02));
    k += front * .07 * b(x, y + .08, .012) + front * .06 * (b(x - .5, y + .22, .03) + b(x + .5, y + .22, .03)) + front * .07 * b(x, y + .85, .05);
    p.setXYZ(i, x * k * .128, y * k * .185, z * k * .152);
  }
  g.computeVertexNormals(); return g;
}
const lam0 = o => new T.MeshLambertMaterial(o);
const matVC = new T.MeshPhongMaterial({ vertexColors: true, shininess: 14, specular: 0x221a14 });

// Faisceau de lumière : s'efface au loin et sur les bords
const faisceauMat = (c, o, h) => new T.ShaderMaterial({ uniforms: { c: { value: new T.Color(c) }, o: { value: o } }, transparent: true, depthWrite: false, side: T.DoubleSide, blending: T.AdditiveBlending,
  vertexShader: `varying float k,f;void main(){k=clamp(position.y/${h.toFixed(1)}+.5,0.,1.);vec4 p=modelViewMatrix*vec4(position,1.);f=abs(dot(normalize(normalMatrix*normal),normalize(-p.xyz)));gl_Position=projectionMatrix*p;}`,
  fragmentShader: 'varying float k,f;uniform vec3 c;uniform float o;void main(){gl_FragColor=vec4(c*o*k*k*smoothstep(0.,.7,f),1.);}' });

// Un joueur : blouson de couleur, lampe à la main
const COULEURS = ['#c43a2c', '#2f78c4', '#3f9a56', '#c79a2a'];
function makeJoueur(slot) {
  const root = new T.Group(), body = new T.Group(); root.add(body); const veste = COULEURS[slot % 4], noir = '#1d212b', peau = '#c99f86', L = .29;
  const node = (parent, x, y, z, parts) => { const g = new T.Group(); g.position.set(x, y, z); parent.add(g); const m = new T.Mesh(fuse(parts), matVC); m.castShadow = true; g.add(m); return g; };
  const prof = [[.001, -.12], [.18, -.12], [.185, .06], [.18, .3], [.2, .48], [.2, .57], [.13, .66], [.07, .69]].map(a => new T.Vector2(...a));
  const torso = node(body, 0, .92, 0, [[new T.LatheGeometry(prof, 24), veste, [0, 0, 0], [0, 0, 0], [1, 1, .68]], [cyl(.186, .186, .05, 24), noir, [0, -.09, 0], [0, 0, 0], [1, 1, .68]], [new T.TorusGeometry(.085, .035, 8, 20), veste, [0, .66, -.01], [Math.PI / 2, 0, 0]], [cyl(.05, .055, .14), peau, [0, .7, 0]], [box(.012, .5, .02), '#d8d8d8', [0, .28, .125]]]);
  const head = new T.Mesh(headGeo(), lam0({ map: Tex.face() })); head.position.set(0, .87, .01); torso.add(head); head.castShadow = true;
  const hair = new T.Mesh(ball(.148, 20, 14), lam0({ color: ['#17110d', '#5a3a1c', '#2a1a12', '#8a6a3a'][slot % 4] })); hair.scale.set(.96, .98, 1); hair.position.set(0, .065, -.035); head.add(hair);
  const arms = [], legs = [];
  for (const s of [-1, 1]) {
    const up = node(torso, s * .215, .54, 0, [[cyl(.058, .05, L), veste, [0, -L / 2, 0]], [ball(.064), veste]]), lo = node(up, 0, -L, 0, [[ball(.05), veste], [cyl(.05, .042, L), veste, [0, -L / 2, 0]], [ball(.042), peau, [0, -L - .03, 0], [0, 0, 0], [.8, 1.3, .6]]]); arms.push({ up, lo });
    const th = node(body, s * .09, .84, 0, [[cyl(.082, .062, .42), noir, [0, -.21, 0]]]), sh = node(th, 0, -.42, 0, [[ball(.062), noir], [cyl(.062, .05, .38), noir, [0, -.19, 0]], [box(.09, .075, .25), '#d8d4cc', [0, -.38, .05]]]); legs.push({ th, sh });
  }
  const lampe = new T.Mesh(fuse([[cyl(.022, .022, .16), '#222', [0, 0, 0], [Math.PI / 2, 0, 0]], [cyl(.036, .024, .05), '#555', [0, 0, .09], [Math.PI / 2, 0, 0]]]), matVC); lampe.position.set(0, -L - .05, .04); lampe.rotation.x = Math.PI / 2 - .1; arms[0].lo.add(lampe);
  const cone = new T.Mesh(new T.ConeGeometry(1.1, 5, 24, 1, true), faisceauMat(0xfff0d6, .16, 5)); cone.rotation.x = -Math.PI / 2; cone.position.z = 2.6; lampe.add(cone);
  return { root, body, torso, head, arms, legs, cone, ph: 0 };
}
function marcheJoueur(f, d, dt, tangage) { // d : distance parcourue
  f.ph += d * 3.4; const k = f.k = (f.k || 0) + (Math.min(1, d / dt / 2) - (f.k || 0)) * Math.min(1, dt * 9), s = Math.sin(f.ph), [R, L] = f.arms;
  f.legs.forEach((l, i) => { const a = Math.sin(f.ph + i * Math.PI); l.th.rotation.x = -a * .55 * k; l.sh.rotation.x = Math.max(0, Math.cos(f.ph + i * Math.PI)) * .8 * k; }); f.body.position.y = -Math.abs(s) * .03 * k;
  R.up.rotation.x = -.75; R.lo.rotation.x = -.75; L.up.rotation.x = s * .5 * k; L.lo.rotation.x = -.25 - k * .4; f.head.rotation.x = -(tangage || 0) * .6; f.body.rotation.x = k * .06;
}
// Il frappe contre la toile
function frappe(f, ph) { const s = Math.sin(ph), b = Math.max(0, s), [R, L] = f.arms; R.up.rotation.x = -2.1 - b * .3; R.lo.rotation.x = -.7 + b * .5; L.up.rotation.x = -2.1 - (.9 - b) * .3; L.lo.rotation.x = -.7 + (1 - b) * .5; f.cone.visible = false; }

const seatGeo = (r = '#7d1218', r2 = '#8c161c') => fuse([
  [box(.6, .62, .11), r, [0, .78, .24], [.16, 0, 0]], [cyl(.3, .3, .11, 20), r, [0, 1.06, .285], [Math.PI / 2 + .16, 0, 0], [1, 1, .55]],
  [box(.56, .13, .5), r2, [0, .43, -.03]], [box(.07, .5, .5), '#2a1710', [-.35, .4, .02]], [box(.07, .5, .5), '#2a1710', [.35, .4, .02]],
  [box(.09, .04, .5), '#63381d', [-.35, .66, 0]], [box(.09, .04, .5), '#63381d', [.35, .66, 0]], [box(.6, .3, .05), '#1a0c08', [0, .25, .2]],
]);
const wardrobeGeo = () => fuse([
  [box(1.15, 2.2, .62), '#3a1d0e', [0, 1.1, 0]], [box(1.25, .1, .72), '#5a3018', [0, 2.23, 0]], [box(1.25, .1, .72), '#22100a', [0, .05, 0]],
  ...[-1, 1].flatMap(s => [[box(.5, 1.95, .03), '#6b3a1c', [s * .27, 1.13, .32]], ...[...Array(9).keys()].map(i => [box(.38, .035, .03), '#1a0b06', [s * .27, 1.35 + i * .075, .34]]), [ball(.025, 8, 6), '#c89a3e', [s * .06, 1.05, .35]]]),
]);
const reelGeo = () => {
  const sh = new T.Shape(); sh.absarc(0, 0, .24, 0, Math.PI * 2 - .001);
  for (let i = 0; i < 5; i++) { const a = i * Math.PI * .4, h = new T.Path(); h.absarc(Math.cos(a) * .14, Math.sin(a) * .14, .053, 0, Math.PI * 2 - .001, false); sh.holes.push(h); }
  const g = new T.ExtrudeGeometry(sh, { depth: .012, bevelEnabled: false, curveSegments: 20 });
  return fuse([[g, '#8f8b82', [0, 0, .035]], [g, '#8f8b82', [0, 0, -.047]], [cyl(.085, .085, .09, 24), '#a30d14', [0, 0, 0], [Math.PI / 2, 0, 0]]]);
};
const projectorGeo = () => fuse([
  [box(.34, .5, .62), '#2f3136', [0, 1.35, 0]], [cyl(.075, .095, .26, 20), '#b98f42', [0, 1.4, -.42], [Math.PI / 2, 0, 0]],
  [cyl(.27, .27, .045, 26), '#77777a', [0, 1.88, -.17], [0, 0, Math.PI / 2]], [cyl(.27, .27, .045, 26), '#77777a', [0, 1.78, .35], [0, 0, Math.PI / 2]],
  [box(.5, .05, .7), '#4b2d1a', [0, 1.08, 0]], ...[-1, 1].flatMap(a => [-1, 1].map(b => [cyl(.022, .03, 1.1, 8), '#1c1c1f', [a * .24, .53, b * .28], [b * .1, 0, a * -.1]])),
]);
const fusibleGeo = () => fuse([[cyl(.045, .045, .2, 16), '#c9a37a', [0, 0, 0]], [cyl(.05, .05, .05, 16), '#b9bcc4', [0, .11, 0]], [cyl(.05, .05, .05, 16), '#b9bcc4', [0, -.11, 0]], [cyl(.047, .047, .03, 16), '#a30d14', [0, 0, 0]]]);
const briquetGeo = () => fuse([[box(.13, .19, .05), '#c9a85a', [0, 0, 0]], [box(.13, .07, .05), '#a08440', [-.09, .14, 0], [0, 0, 1.1]], [box(.07, .07, .035), '#8c8c90', [.01, .13, 0]], [cyl(.022, .022, .03, 14), '#444', [.045, .15, 0], [Math.PI / 2, 0, 0]]]);
const cleGeo = () => fuse([[new T.TorusGeometry(.07, .017, 10, 24), '#c9a85a', [0, .13, 0]], [cyl(.015, .015, .26, 10), '#c9a85a', [0, -.06, 0]], [box(.07, .026, .018), '#c9a85a', [.035, -.17, 0]], [box(.05, .026, .018), '#c9a85a', [.027, -.12, 0]]]);
