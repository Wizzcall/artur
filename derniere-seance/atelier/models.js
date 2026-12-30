// Personnages, textures et accessoires, tous fabriqués par le code.
const T = THREE;
const rnd = (seed => () => ((seed = (seed * 16807) % 2147483647) - 1) / 2147483646)(1931);

// Fusionne plusieurs formes colorées en un seul objet (moins de travail pour le téléphone)
function fuse(parts) {
  const P = [], N = [], C = [], U = [], I = [], m = new T.Matrix4(), q = new T.Quaternion(), e = new T.Euler(), col = new T.Color();
  for (const [g, color, p = [0, 0, 0], r = [0, 0, 0], s = [1, 1, 1]] of parts) {
    const geo = g.clone();
    m.compose(new T.Vector3(...p), q.setFromEuler(e.set(...r)), new T.Vector3(...s));
    geo.applyMatrix4(m); col.set(color);
    const base = P.length / 3, a = geo.attributes, n = a.position.count;
    P.push(...a.position.array); N.push(...a.normal.array); U.push(...a.uv.array);
    for (let i = 0; i < n; i++) C.push(col.r, col.g, col.b);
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
const Tex = {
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
  face: () => canvasTex(1024, 512, (x, w, h) => { // visage sans bouche
    x.fillStyle = '#8f8478'; x.fillRect(0, 0, w, h); x.strokeStyle = 'rgba(70,55,45,.35)';
    for (let i = 0; i < 70; i++) { let a = rnd() * w, b = rnd() * h; x.lineWidth = .5 + rnd(); x.beginPath(); x.moveTo(a, b); for (let k = 0; k < 5; k++) x.lineTo(a += rnd() * 26 - 13, b += rnd() * 26 - 6); x.stroke(); }
    for (const s of [-1, 1]) { const g = x.createRadialGradient(256 + s * 36, 236, 4, 256 + s * 36, 236, 42); g.addColorStop(0, '#000'); g.addColorStop(.52, '#050202'); g.addColorStop(1, 'rgba(40,14,12,0)'); x.fillStyle = g; x.fillRect(156, 180, 200, 110); }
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

// Silhouette humaine : toi, coincé derrière la toile
function makeFigure() {
  const root = new T.Group(), body = new T.Group(); root.add(body); const veste = '#3d4a5c', noir = '#20242c', peau = '#b98f78', L = .32;
  const node = (parent, x, y, z, parts) => { const g = new T.Group(); g.position.set(x, y, z); parent.add(g); const m = new T.Mesh(fuse(parts), matVC); m.frustumCulled = false; g.add(m); return g; };
  const prof = [[.001, -.12], [.19, -.12], [.165, .06], [.135, .22], [.17, .45], [.205, .6], [.15, .7], [.06, .74]].map(a => new T.Vector2(...a));
  const torso = node(body, 0, 1.15, 0, [[new T.LatheGeometry(prof, 22), veste, [0, 0, 0], [0, 0, 0], [1, 1, .66]], [cyl(.045, .05, .24), peau, [0, .78, 0]]]);
  const head = new T.Mesh(headGeo(), lam0({ map: Tex.face() })); head.position.set(0, .98, .01); torso.add(head);
  const hair = new T.Mesh(ball(.15, 20, 14), lam0({ color: '#17110d' })); hair.scale.set(.95, 1, 1); hair.position.set(0, .06, -.035); head.add(hair);
  const arms = [], legs = [];
  for (const s of [-1, 1]) {
    const up = node(torso, s * .21, .63, 0, [[cyl(.05, .042, L), veste, [0, -L / 2, 0]], [ball(.058), veste]]), lo = node(up, 0, -L, 0, [[ball(.043), veste], [cyl(.042, .034, L), veste, [0, -L / 2, 0]]]);
    const f = [[box(.072, .1, .03), peau, [0, -.05, 0]]]; for (let i = 0; i < 4; i++) f.push([cyl(.0095, .006, .085, 7), peau, [-.027 + i * .018, -.14, .006], [-.18, 0, (i - 1.5) * .09]]);
    node(lo, 0, -L, 0, f); arms.push({ up, lo });
    legs.push(node(body, s * .085, 1.08, 0, [[cyl(.075, .045, 1.05), noir, [0, -.52, 0]], [box(.085, .06, .24), '#050505', [0, -1.05, .05]]]));
  }
  return { root, arms };
}
// Il frappe contre la toile
function frappe(f, ph) { const s = Math.sin(ph), b = Math.max(0, s), [R, L] = f.arms; R.up.rotation.x = -2.1 - b * .3; R.lo.rotation.x = -.7 + b * .5; L.up.rotation.x = -2.1 - (.9 - b) * .3; L.lo.rotation.x = -.7 + (1 - b) * .5; }

const seatGeo = (r = '#7d1218', r2 = '#8c161c') => fuse([
  [box(.6, .62, .11), r, [0, .78, .24], [.16, 0, 0]], [cyl(.3, .3, .11, 20), r, [0, 1.06, .285], [Math.PI / 2 + .16, 0, 0], [1, 1, .55]],
  [box(.56, .13, .5), r2, [0, .43, -.03]], [box(.07, .5, .5), '#2a1710', [-.35, .4, .02]], [box(.07, .5, .5), '#2a1710', [.35, .4, .02]],
  [box(.09, .04, .5), '#63381d', [-.35, .66, 0]], [box(.09, .04, .5), '#63381d', [.35, .66, 0]], [box(.6, .3, .05), '#1a0c08', [0, .25, .2]],
]);
const spectatorGeo = () => fuse([
  [cyl(.13, .2, .62), '#26231f', [0, .82, .05]], [ball(.17), '#26231f', [0, 1.06, .05], [0, 0, 0], [1.25, .5, .8]], [cyl(.045, .05, .16), '#8f8478', [0, 1.18, .04]],
  [cyl(.075, .06, .5), '#171512', [-.1, .56, -.2], [1.5, 0, 0]], [cyl(.075, .06, .5), '#171512', [.1, .56, -.2], [1.5, 0, 0]],
  [cyl(.055, .045, .5), '#171512', [-.1, .28, -.44]], [cyl(.055, .045, .5), '#171512', [.1, .28, -.44]],
  [cyl(.045, .035, .48), '#26231f', [-.2, .8, -.1], [.75, 0, .1]], [cyl(.045, .035, .48), '#26231f', [.2, .8, -.1], [.75, 0, -.1]],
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
const briquetGeo = () => fuse([[box(.13, .19, .05), '#c9a85a', [0, 0, 0]], [box(.13, .07, .05), '#a08440', [-.09, .14, 0], [0, 0, 1.1]], [box(.07, .07, .035), '#8c8c90', [.01, .13, 0]], [cyl(.022, .022, .03, 14), '#444', [.045, .15, 0], [Math.PI / 2, 0, 0]]]);
const cleGeo = () => fuse([[new T.TorusGeometry(.07, .017, 10, 24), '#c9a85a', [0, .13, 0]], [cyl(.015, .015, .26, 10), '#c9a85a', [0, -.06, 0]], [box(.07, .026, .018), '#c9a85a', [.035, -.17, 0]], [box(.05, .026, .018), '#c9a85a', [.027, -.12, 0]]]);
