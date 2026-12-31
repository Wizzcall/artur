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
function stains(x, w, h, n, a) { a *= .25;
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
  affiche: (n, mal) => canvasTex(384, 540, (x, w, h) => {
    const d = [['ZIP !', 'Plus vite que la peur', '#e7a93c', '#234a7a'], ['L’HORLOGE', 'Il te reste une minute', '#b8c4c0', '#26302e'], ['MARÉE', 'Rien ne remonte', '#7fb0bf', '#0c2230'], ['DEMAIN', 'La suite arrive', '#d9583c', '#2a0f12']][n % 4]; const g = x.createLinearGradient(0, 0, 0, h); g.addColorStop(0, d[2]); g.addColorStop(1, d[3]); x.fillStyle = g; x.fillRect(0, 0, w, h);
    x.fillStyle = d[3]; if (n % 4 === 0) { petitZip2D(x, w / 2, 300, 105); } else if (n % 4 === 1) { x.beginPath(); x.arc(w / 2, 250, 120, 0, 7); x.fill(); x.strokeStyle = d[2]; x.lineWidth = 9; x.beginPath(); x.moveTo(w / 2, 250); x.lineTo(w / 2 - 8, 150); x.moveTo(w / 2, 250); x.lineTo(w / 2 - 34, 170); x.stroke(); } else if (n % 4 === 2) { for (let i = 0; i < 6; i++) { x.fillStyle = `rgba(6,20,30,${.25 + i * .12})`; x.beginPath(); x.moveTo(0, 220 + i * 40); x.bezierCurveTo(120, 180 + i * 40, 250, 270 + i * 40, w, 220 + i * 40); x.lineTo(w, h); x.lineTo(0, h); x.fill(); } } else { x.beginPath(); x.moveTo(60, 400); x.lineTo(150, 130); x.lineTo(234, 130); x.lineTo(324, 400); x.fill(); x.fillStyle = d[2]; x.fillRect(172, 190, 40, 210); }
    x.fillStyle = '#f5ead2'; x.textAlign = 'center'; x.font = '400 66px Limelight, Georgia, serif'; x.fillText(d[0], w / 2, 462); x.font = '600 22px system-ui, sans-serif'; x.fillText(mal ? 'Il est déjà dans la salle' : d[1], w / 2, 502); if (mal) { x.globalCompositeOperation = 'multiply'; x.fillStyle = '#7a2a24'; x.fillRect(0, 0, w, h); x.globalCompositeOperation = 'source-over'; for (const s of [-1, 1]) { const X = w / 2 + s * 36, Y = 288; x.strokeStyle = '#050202'; for (let k = 0; k < 26; k++) { x.lineWidth = 2 + rnd() * 4; x.beginPath(); x.moveTo(X + rnd() * 60 - 30, Y + rnd() * 60 - 30); x.lineTo(X + rnd() * 60 - 30, Y + rnd() * 60 - 30); x.stroke(); } for (let k = 0; k < 4; k++) { x.lineWidth = 2 + rnd() * 3; x.beginPath(); const a = X + rnd() * 30 - 15; x.moveTo(a, Y); x.lineTo(a + rnd() * 6, Y + 60 + rnd() * 130); x.stroke(); } } x.fillStyle = '#050202'; x.beginPath(); x.ellipse(w / 2, 362, 58, 30, 0, 0, 7); x.fill(); x.fillStyle = '#b9a988'; for (let k = 0; k < 9; k++) { x.beginPath(); x.moveTo(w / 2 - 50 + k * 12, 340 + Math.abs(k - 4) * 3); x.lineTo(w / 2 - 44 + k * 12, 362); x.lineTo(w / 2 - 38 + k * 12, 340 + Math.abs(k - 3) * 3); x.fill(); } }
    x.globalCompositeOperation = 'multiply'; x.fillStyle = '#a08e72'; x.fillRect(0, 0, w, h); x.drawImage(Mat.n1, 0, 0, w, h); x.globalAlpha = .5; x.drawImage(Mat.n2, 0, 0, w, h); x.globalAlpha = 1; x.globalCompositeOperation = 'source-over'; x.strokeStyle = 'rgba(220,205,170,.25)'; for (let k = 0; k < 7; k++) { x.lineWidth = 1 + rnd() * 2; const Y = rnd() * h; x.beginPath(); x.moveTo(0, Y); x.lineTo(w, Y + rnd() * 60 - 30); x.stroke(); }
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
const matVC = new T.MeshPhongMaterial({ vertexColors: true, shininess: 34, specular: 0x322b26 }), matNet = new T.MeshPhongMaterial({ vertexColors: true, shininess: 14, specular: 0x221a14 }); matVC.onBeforeCompile = s => Mat.use(s, true); matVC.customProgramCacheKey = () => 'vieilli';
// Coussin rembourré : une boîte aux bords bien ronds
const coussin = (w, h, d, e = 4, n = 8) => { const g = new T.BoxGeometry(2, 2, 2, n, n, 4), p = g.attributes.position; for (let i = 0; i < p.count; i++) { const x = p.getX(i), y = p.getY(i), z = p.getZ(i), k = (Math.abs(x) ** e + Math.abs(y) ** e + Math.abs(z) ** e) ** (-1 / e); p.setXYZ(i, x * k * w / 2, y * k * h / 2, z * k * d / 2); } g.computeVertexNormals(); return g; };

// Faisceau de lumière : s'efface au loin et sur les bords
const faisceauMat = (c, o, h) => new T.ShaderMaterial({ uniforms: { c: { value: new T.Color(c) }, o: { value: o } }, transparent: true, depthWrite: false, side: T.DoubleSide, blending: T.AdditiveBlending,
  vertexShader: `varying float k,f;void main(){k=clamp(position.y/${h.toFixed(1)}+.5,0.,1.);vec4 p=modelViewMatrix*vec4(position,1.);f=abs(dot(normalize(normalMatrix*normal),normalize(-p.xyz)));gl_Position=projectionMatrix*p;}`,
  fragmentShader: 'varying float k,f;uniform vec3 c;uniform float o;void main(){gl_FragColor=vec4(c*o*k*k*smoothstep(0.,.7,f),1.);}' });

// Un joueur : silhouette humaine en sweat à capuche et jean, lampe à la main
const COULEURS = ['#e2453c', '#2f86e0', '#3fb35c', '#f0a92e'], SWEATS = ['#9a332d', '#2d5f96', '#386f45', '#a87428'], PEAUX = ['#c98f6e', '#8a5a3c', '#d9a585', '#a87350'], CHEVEUX = ['#2a1a10', '#0e0b0a', '#6a4322', '#1c1512'];
// Volume lisse passant par des sections ovales [y, rayon x, rayon z, décalage z], de bas en haut
function tube(S, n = 22, k = 4) {
  const R = [], P = [], U = [], I = [], at = i => S[Math.max(0, Math.min(S.length - 1, i))];
  for (let i = 0; i < S.length - 1; i++) for (let q = 0; q < k + (i === S.length - 2 ? 1 : 0); q++) { const t = q / k; R.push([0, 1, 2, 3].map(c => { const [a, b, d, e] = [at(i - 1), at(i), at(i + 1), at(i + 2)].map(v => v[c] || 0); return .5 * (2 * b + (d - a) * t + (2 * a - 5 * b + 4 * d - e) * t * t + (3 * b - a - 3 * d + e) * t * t * t); })); }
  R.forEach(([y, rx, rz, z], j) => { for (let i = 0; i <= n; i++) { const a = i / n * Math.PI * 2; P.push(Math.cos(a) * rx, y, Math.sin(a) * rz + z); U.push(i / n * 2, y * 4); if (j < R.length - 1 && i < n) { const b = j * (n + 1) + i, h = b + n + 1; I.push(b, h, h + 1, b, h + 1, b + 1); } } });
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(P, 3)); g.setAttribute('uv', new T.Float32BufferAttribute(U, 2)); g.setIndex(I); g.computeVertexNormals();
  const N = g.attributes.normal, v = new T.Vector3(), w = new T.Vector3(); for (let j = 0; j < R.length; j++) { const a = j * (n + 1), b = a + n; v.fromBufferAttribute(N, a).add(w.fromBufferAttribute(N, b)).normalize(); N.setXYZ(a, v.x, v.y, v.z); N.setXYZ(b, v.x, v.y, v.z); }
  return g;
}
// Tête : orbites, arcades, nez, lèvres, menton. cheveux : même crâne, gonflé là où ils poussent
function teteGeo(cheveux) {
  const g = ball(1, 72, 54), p = g.attributes.position, b = (dx, dy, wx, wy) => Math.exp(-(dx * dx / wx + dy * dy / wy)), pas = (a, c, v) => { const t = Math.min(1, Math.max(0, (v - a) / (c - a))); return t * t * (3 - 2 * t); };
  for (let i = 0; i < p.count; i++) {
    const x = p.getX(i), y = p.getY(i), z = p.getZ(i), f = Math.max(0, z); let X = x * (1 - .27 * pas(0, 1, -y)), Z = z * (z < 0 ? 1.07 - .22 * pas(.1, .9, -y) : 1);
    if (cheveux) { const l = z > 0 ? -.12 + .66 * pas(.05, .75, z) : -.12 - .42 * pas(0, .7, -z), m = pas(l - .04, l + .12, y), k = .93 + m * (.15 + .012 * Math.sin(x * 31 + y * 9) + .01 * Math.sin(z * 37 + x * 13)); p.setXYZ(i, X * k * .082, y * k * .118, Z * k * .1); continue; }
    Z += f * (.2 * b(x, y + .26, .009, .008) + .1 * b(x, y + .08, .005, .03) + .05 * b(x, y - .2, .14, .006) + .045 * b(x, y + .52, .03, .005) + .07 * b(x, y + .82, .04, .02)); for (const s of [-1, 1]) Z += f * (.035 * b(x - s * .42, y + .2, .03, .03) - .085 * b(x - s * .33, y - .05, .016, .009) + .06 * b(x - s * .1, y + .3, .003, .003));
    p.setXYZ(i, X * .082, y * .118, Z * .1);
  }
  g.computeVertexNormals(); return g;
}
const visageHumain = (peau, poil) => canvasTex(1024, 512, (x, w, h) => {
  const c = 256, ombre = (X, Y, rx, ry, col) => { x.save(); x.translate(X, Y); x.scale(rx, ry); const g = x.createRadialGradient(0, 0, 0, 0, 0, 1); g.addColorStop(0, `rgba(${col})`); g.addColorStop(1, `rgba(${col.replace(/[^,]+$/, '0')})`); x.fillStyle = g; x.fillRect(-1, -1, 2, 2); x.restore(); };
  x.fillStyle = peau; x.fillRect(0, 0, w, h); ombre(c, 372, 120, 60, '30,18,14,.22');
  for (const s of [-1, 1]) {
    const X = c + s * 57; ombre(X, 250, 40, 24, '50,22,16,.5'); ombre(c + s * 80, 300, 46, 34, '170,60,44,.2');
    x.save(); x.beginPath(); x.moveTo(X - 20, 251); x.quadraticCurveTo(X, 236, X + 20, 250); x.quadraticCurveTo(X, 260, X - 20, 251); x.clip(); x.fillStyle = '#ddd5cb'; x.fillRect(X - 22, 234, 44, 30); x.fillStyle = '#4a2f1c'; x.beginPath(); x.arc(X, 248, 7.5, 0, 7); x.fill(); x.fillStyle = '#080605'; x.beginPath(); x.arc(X, 248, 3.4, 0, 7); x.fill(); x.fillStyle = 'rgba(0,0,0,.35)'; x.fillRect(X - 22, 234, 44, 8); x.fillStyle = '#fff'; x.fillRect(X + 2, 244, 2, 2); x.restore();
    x.strokeStyle = 'rgba(24,12,8,.9)'; x.lineWidth = 2.4; x.beginPath(); x.moveTo(X - 20, 251); x.quadraticCurveTo(X, 236, X + 20, 250); x.stroke();
    x.strokeStyle = poil; x.lineWidth = 1.5; for (let i = 0; i < 26; i++) { const t = i / 25, a = c + s * (32 + t * 54), y = 228 - Math.sin(t * 2.4) * 8; x.beginPath(); x.moveTo(a, y + 3); x.lineTo(a + s * 6, y - 3 + t * 3); x.stroke(); }
    ombre(c + s * 13, 310, 8, 5, '40,14,10,.75');
  }
  x.fillStyle = 'rgba(140,58,50,.6)'; x.beginPath(); x.moveTo(c - 40, 346); x.quadraticCurveTo(c - 12, 334, c, 339); x.quadraticCurveTo(c + 12, 334, c + 40, 346); x.quadraticCurveTo(c, 363, c - 40, 346); x.fill(); x.strokeStyle = 'rgba(50,18,14,.85)'; x.lineWidth = 2; x.beginPath(); x.moveTo(c - 40, 346); x.quadraticCurveTo(c, 350, c + 40, 346); x.stroke();
  x.globalCompositeOperation = 'overlay'; x.globalAlpha = .22; x.drawImage(Mat.n2, 0, 0); x.drawImage(Mat.n2, 512, 0); x.globalAlpha = 1; x.globalCompositeOperation = 'source-over';
});
let texTissu;
const tissu = () => texTissu ||= canvasTex(512, 512, (x, w, h) => { x.fillStyle = '#e6e6e6'; x.fillRect(0, 0, w, h); x.globalCompositeOperation = 'multiply'; x.globalAlpha = .45; x.drawImage(Mat.n1, 0, 0); x.globalCompositeOperation = 'overlay'; x.globalAlpha = .6; x.drawImage(Mat.n2, 0, 0); x.globalAlpha = 1; x.globalCompositeOperation = 'source-over'; x.fillStyle = 'rgba(0,0,0,.07)'; for (let i = 0; i < 128; i++) x.fillRect(i * 4, 0, 1, h); }, [1, 1]);
function makeJoueur(slot) {
  const root = new T.Group(), body = new T.Group(); root.add(body); const n = slot % 4, c = SWEATS[n], fonce = '#' + new T.Color(c).multiplyScalar(.55).getHexString(), jean = '#2c3850', peau = PEAUX[n];
  const mT = new T.MeshPhongMaterial({ vertexColors: true, map: tissu(), bumpMap: tissu(), bumpScale: 1.5, shininess: 6, specular: 0x101010, emissive: 0x08080a, side: T.DoubleSide }), mP = new T.MeshPhongMaterial({ vertexColors: true, shininess: 24, specular: 0x2a201c, emissive: 0x0c0806 }), tex = visageHumain(peau, CHEVEUX[n]);
  const pivot = (p, x, y, z = 0) => { const g = new T.Group(); g.position.set(x, y, z); p.add(g); return g; }, pose = (p, geo, m) => { const o = new T.Mesh(geo, m); o.castShadow = o.receiveShadow = true; p.add(o); return o; };
  // Buste, articulé aux hanches
  const torso = pivot(body, 0, .94); pose(torso, fuse([
    [tube([[-.14, .08, .08], [-.09, .15, .11], [0, .168, .122], [.06, .15, .11]]), jean],
    [tube([[-.05, .166, .124], [-.02, .172, .13], [.02, .176, .134], [.14, .166, .126], [.28, .182, .13, .004], [.39, .188, .124], [.46, .168, .106], [.51, .112, .086, -.004], [.55, .07, .07, -.006]], 32), c],
    [tube([[-.075, .162, .12], [-.065, .17, .128], [-.03, .172, .13], [-.02, .166, .124]], 32), fonce],
    [ball(1, 20, 14), c, [0, .05, .098], [0, 0, 0], [.115, .075, .042]],
    [new T.TorusGeometry(.082, .032, 12, 28), c, [0, .54, -.012], [Math.PI / 2 - .3, 0, 0], [1.1, 1, 1.2]], [ball(1, 22, 16), c, [0, .45, -.105], [.15, 0, 0], [.12, .115, .055]],
    ...[-1, 1].map(s => [cyl(.0035, .0035, .15, 6), '#d8d2c6', [s * .035, .42, .125], [-.08, 0, s * .04]]),
  ]), mT); pose(torso, fuse([[tube([[.46, .066, .066], [.54, .054, .056], [.6, .052, .056, .002], [.68, .056, .062, .006]]), peau]]), mP);
  // Tête
  const head = pivot(torso, 0, .6, .012), crane = pose(head, teteGeo(), new T.MeshPhongMaterial({ map: tex, shininess: 26, specular: 0x2a201c, emissive: 0xffffff, emissiveMap: tex, emissiveIntensity: .04 })); crane.position.y = .118;
  const chev = pose(head, teteGeo(true), new T.MeshPhongMaterial({ color: CHEVEUX[n], shininess: 38, specular: 0x2c241e })); chev.position.y = .12; pose(head, fuse([-1, 1].map(s => [ball(1, 14, 12), peau, [s * .081, .112, -.006], [.15, s * .35, 0], [.011, .031, .019]])), mP);
  const arms = [], legs = []; for (const s of [-1, 1]) {
    const up = pivot(torso, s * .178, .435), lo = pivot(up, 0, -.29); up.rotation.z = s * .1; arms.push({ up, lo });
    pose(up, fuse([[tube([[-.32, .043, .045], [-.27, .049, .051], [-.12, .056, .06], [-.02, .062, .068], [.035, .048, .054], [.06, .002, .002]]), c]]), mT);
    pose(lo, fuse([[tube([[-.215, .04, .041], [-.17, .047, .048], [-.08, .048, .05], [0, .046, .048], [.035, .03, .032]]), c], [tube([[-.245, .032, .033], [-.235, .037, .038], [-.21, .038, .039], [-.2, .034, .035]]), fonce]]), mT);
    const doigt = new T.CapsuleGeometry(.0088, .042, 4, 8); pose(lo, fuse([[ball(1, 16, 12), peau, [0, -.28, 0], [0, 0, 0], [.02, .048, .038]], ...[0, 1, 2, 3].flatMap(i => s < 0 ? [[doigt, peau, [.014, -.262 - i * .019, .034], [0, .5, Math.PI / 2]]] : [[doigt, peau, [-.003, -.335 + Math.abs(i - 1.4) * .006, -.026 + i * .0175], [0, 0, -.12]], [doigt, peau, [-.014, -.372 + Math.abs(i - 1.4) * .008, -.026 + i * .0175], [0, 0, -.42], [.92, .7, .92]]]), [doigt, peau, [-s * .014, -.285, .04], [-.55, 0, 0], [1.15, 1, 1.15]]]), mP);
    const th = pivot(body, s * .09, .94), sh = pivot(th, 0, -.44), pied = pivot(sh, 0, -.42); legs.push({ th, sh, pied });
    pose(th, fuse([[tube([[-.47, .052, .056], [-.42, .062, .067, .003], [-.3, .068, .074, .003], [-.12, .082, .092], [0, .088, .102], [.07, .06, .07]]), jean]]), mT);
    pose(sh, fuse([[tube([[-.41, .058, .068], [-.37, .056, .064], [-.22, .056, .064, -.01], [-.1, .06, .067, -.008], [0, .06, .064], [.045, .04, .044]]), jean]]), mT);
    pose(pied, fuse([[ball(1, 20, 14), '#24242a', [0, -.035, .07], [.1, 0, 0], [.047, .042, .115]], [ball(1, 18, 14), '#24242a', [0, -.015, -.012], [0, 0, 0], [.044, .06, .056]], [cyl(1, 1, .022, 28), '#d8d4ca', [0, -.069, .045], [0, 0, 0], [.05, 1, .138]], ...[0, 1, 2].map(i => [box(.042, .005, .007), '#d8d4ca', [0, .012 - i * .009, .062 + i * .023], [.3, 0, 0]])]), mP);
  }
  const lampe = new T.Mesh(fuse([[cyl(.035, .035, .26), '#222', [0, 0, .06], [Math.PI / 2, 0, 0]], [cyl(.06, .04, .08), '#666', [0, 0, .22], [Math.PI / 2, 0, 0]]]), matVC); lampe.rotation.x = Math.PI / 2; lampe.position.set(.012, -.3, .012); lampe.scale.setScalar(.75); arms[0].lo.add(lampe);
  const cone = new T.Mesh(new T.ConeGeometry(1.1, 5, 24, 1, true), faisceauMat(0xfff0d6, .12, 5)); cone.rotation.x = -Math.PI / 2; cone.position.z = 2.7; lampe.add(cone);
  return { root, body, torso, head, arms, legs, cone, ph: 0 };
}
function marcheJoueur(f, d, dt, acc) { // d : distance parcourue, acc : accroupi
  const doux = (n, but, v) => f[n] = (f[n] || 0) + (but - (f[n] || 0)) * Math.min(1, dt * v), k = doux('k', Math.min(1, d / dt / 2), 9), c = doux('c', Math.min(1, Math.max(0, (d / dt - 2.8) / 1.3)), 6), a = doux('a', acc ? 1 : 0, 12); f.ph += d * (3.8 - 1.35 * c); f.t = (f.t || 0) + dt;
  const s = Math.sin(f.ph), [R, L] = f.arms, souffle = Math.sin(f.t * 1.8) * .012; let hanche = 0;
  // Course : genou haut devant, talon vers la fesse derrière, appui bref genou fléchi
  const mix = (u, v) => u + (v - u) * c; f.legs.forEach((l, i) => { const m = i ? -1 : 1, t = mix(-a * 1.35 - m * s * .44 * k * (1 - a * .45), -.22 - .74 * m * s), g = mix(.05 + a * 2.05 + Math.max(0, m * Math.cos(f.ph)) * .75 * k * (1 - a * .6), .3 + 1.75 * Math.max(0, m * Math.cos(f.ph - .25)) + .35 * Math.max(0, -m * Math.cos(f.ph))); l.th.rotation.x = t; l.sh.rotation.x = g; l.pied.rotation.x = -(t + g) * (.85 - .5 * c); hanche = Math.max(hanche, .44 * Math.cos(t) + .42 * Math.cos(t + g) + .08); });
  hanche = mix(hanche, .885 + .05 * s * s); f.legs.forEach(l => l.th.position.y = hanche); f.torso.position.y = hanche; const p = a * .5 + c * .23 + k * .04 + souffle, vr = s * (.09 + c * .16) * k; f.torso.rotation.set(p, -vr, Math.cos(f.ph) * .035 * k); f.head.rotation.set(-p * .85, vr, 0);
  // Chaque bras part avec la jambe opposée ; en courant, coudes à angle droit
  R.up.rotation.x = mix(-.4 - p * .5 + s * .05 * k, .05 + s * .8); R.lo.rotation.x = mix(-1.17 - p * .5, -1.6 + s * .25); L.up.rotation.x = mix(-s * .5 * k - a * .5, .05 - s * .9); L.lo.rotation.x = mix(-.18 - k * .15 - a * .5, -1.6 - s * .25);
}
// Il frappe contre la toile
function frappe(f, ph) { const s = Math.sin(ph), b = Math.max(0, s), [R, L] = f.arms; R.up.rotation.x = -2.1 - b * .3; R.lo.rotation.x = -.7 + b * .5; L.up.rotation.x = -2.1 - (.9 - b) * .3; L.lo.rotation.x = -.7 + (1 - b) * .5; f.cone.visible = false; }

const seatGeo = (r = '#7d1218', r2 = '#8c161c') => fuse([
  [coussin(.63, .78, .08, 8), '#2a1710', [0, .82, .3], [.16, 0, 0]], [coussin(.6, .5, .13), r, [0, .69, .2], [.16, 0, 0]], [coussin(.58, .27, .14), r, [0, 1.05, .25], [.16, 0, 0]],
  [coussin(.57, .19, .56), r2, [0, .43, -.03]], [box(.07, .5, .5), '#2a1710', [-.35, .4, .02]], [box(.07, .5, .5), '#2a1710', [.35, .4, .02]],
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
