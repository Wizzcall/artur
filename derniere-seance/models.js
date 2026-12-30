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
  face: hollow => canvasTex(1024, 512, (x, w, h) => {
    x.fillStyle = hollow ? '#8f8478' : '#a89f90'; x.fillRect(0, 0, w, h);
    if (!hollow) { const g = x.createRadialGradient(256, 250, 60, 256, 260, 190); g.addColorStop(0, 'rgba(40,26,22,0)'); g.addColorStop(1, 'rgba(24,12,10,.85)'); x.fillStyle = g; x.fillRect(0, 0, w, h); }
    x.strokeStyle = 'rgba(70,55,45,.35)';
    for (let i = 0; i < 70; i++) { let a = rnd() * w, b = rnd() * h; x.lineWidth = .5 + rnd(); x.beginPath(); x.moveTo(a, b); for (let k = 0; k < 5; k++) x.lineTo(a += rnd() * 26 - 13, b += rnd() * 26 - 6); x.stroke(); }
    const c = 256;
    for (const s of [-1, 1]) {
      const g = x.createRadialGradient(c + s * 36, 236, 4, c + s * 36, 236, 42);
      g.addColorStop(0, '#000'); g.addColorStop(.52, '#050202'); g.addColorStop(1, 'rgba(40,14,12,0)');
      x.fillStyle = g; x.fillRect(c - 100, 180, 200, 110);
      if (!hollow) { x.strokeStyle = 'rgba(10,3,3,.8)'; x.lineWidth = 3; x.beginPath(); x.moveTo(c + s * 34, 262); x.quadraticCurveTo(c + s * 40, 300, c + s * 33, 334); x.stroke(); }
    }
    if (hollow) return; // les spectateurs n'ont pas de bouche
    x.fillStyle = '#0d0202'; x.beginPath(); x.moveTo(c - 92, 272); x.quadraticCurveTo(c, 350, c + 92, 272); x.quadraticCurveTo(c, 440, c - 92, 272); x.fill();
    x.fillStyle = '#cbbd95';
    for (let i = -7; i <= 7; i++) { const u = i / 8, y = 309 - u * u * 34; x.fillRect(c + i * 9.4 - 3.7, y, 7.4, 17 - u * u * 6); x.fillRect(c + i * 9.4 - 3.7, y + 22 + 12 * (1 - u * u), 7.4, 12 * (1 - u * u)); }
    x.strokeStyle = '#3a0b0b'; x.lineWidth = 3; x.beginPath(); x.moveTo(c - 108, 254); x.quadraticCurveTo(c - 90, 275, c - 70, 292); x.moveTo(c + 108, 254); x.quadraticCurveTo(c + 90, 275, c + 70, 292); x.stroke();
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
const matVC = new T.MeshPhongMaterial({ vertexColors: true, shininess: 14, specular: 0x221a14 });

// Faisceau de lumière : s'efface au loin et sur les bords
const faisceauMat = (c, o, h) => new T.ShaderMaterial({ uniforms: { c: { value: new T.Color(c) }, o: { value: o } }, transparent: true, depthWrite: false, side: T.DoubleSide, blending: T.AdditiveBlending,
  vertexShader: `varying float k,f;void main(){k=clamp(position.y/${h.toFixed(1)}+.5,0.,1.);vec4 p=modelViewMatrix*vec4(position,1.);f=abs(dot(normalize(normalMatrix*normal),normalize(-p.xyz)));gl_Position=projectionMatrix*p;}`,
  fragmentShader: 'varying float k,f;uniform vec3 c;uniform float o;void main(){gl_FragColor=vec4(c*o*k*k*smoothstep(0.,.7,f),1.);}' });

// Personnage articulé. style : 'placeur' ou 'toi'
function makeFigure(style) {
  const P = style === 'placeur', coat = P ? '#a30d14' : '#3d4a5c', dark = P ? '#0c0b0f' : '#20242c', gold = '#c89a3e', glove = P ? '#e2ddd2' : '#b98f78';
  const root = new T.Group(), body = new T.Group(); root.add(body);
  const node = (parent, x, y, z, parts) => {
    const g = new T.Group(); g.position.set(x, y, z); parent.add(g);
    if (parts) { const m = new T.Mesh(fuse(parts), matVC); m.castShadow = true; m.frustumCulled = false; g.add(m); }
    return g;
  };
  const prof = [[.001, -.12], [.19, -.12], [.165, .06], [.135, .22], [.17, .45], [.205, .6], [.15, .7], [.06, .74]].map(a => new T.Vector2(...a));
  const torsoParts = [[new T.LatheGeometry(prof, 22), coat, [0, 0, 0], [0, 0, 0], [1, 1, .66]], [cyl(.045, .05, .24), P ? '#cfc7b6' : glove, [0, .78, 0]]];
  if (P) {
    for (const s of [-1, 1]) {
      for (let i = 0; i < 5; i++) torsoParts.push([ball(.016, 8, 6), gold, [s * (.055 + i * .009), .1 + i * .11, .1 + i * .009]]);
      torsoParts.push([box(.15, .025, .15), gold, [s * .185, .665, 0], [0, 0, s * -.35]]);
    }
    torsoParts.push([cyl(.075, .08, .06), coat, [0, .73, 0]], [cyl(.078, .078, .012), gold, [0, .765, 0]], [cyl(.168, .172, .04, 22), dark, [0, .05, 0], [0, 0, 0], [1, 1, .68]]);
  }
  const torso = node(body, 0, 1.15, 0, torsoParts);
  const head = new T.Group(); head.position.set(0, .98, .01); torso.add(head);
  const hm = new T.Mesh(headGeo(), new T.MeshPhongMaterial({ map: Tex.face(!P), shininess: 18, specular: 0x1c1c1c })); hm.castShadow = true; hm.frustumCulled = false; head.add(hm);
  if (P) {
    const cap = new T.Mesh(fuse([[cyl(.118, .108, .1, 22), coat, [0, .17, -.02], [-.12, 0, .1]], [cyl(.111, .111, .022, 22), gold, [0, .13, -.016], [-.12, 0, .1]], [ball(.014, 8, 6), gold, [-.012, .23, -.026]]]), matVC);
    cap.castShadow = true; head.add(cap);
    for (const s of [-1, 1]) { const e = new T.Mesh(ball(.0045, 8, 6), new T.MeshBasicMaterial({ color: 0xffffff })); e.position.set(s * .029, .02, .139); head.add(e); }
  } else {
    const hair = new T.Mesh(ball(.15, 20, 14), new T.MeshLambertMaterial({ color: '#17110d' })); hair.scale.set(.95, 1, 1); hair.position.set(0, .06, -.035); head.add(hair);
  }
  const arms = [], legs = [], L = P ? .43 : .32;
  for (const s of [-1, 1]) {
    const up = node(torso, s * .21, .63, 0, [[cyl(.05, .042, L), coat, [0, -L / 2, 0]], [ball(.058), coat]]);
    const lo = node(up, 0, -L, 0, [[ball(.043), coat], [cyl(.042, .034, L), coat, [0, -L / 2, 0]], [cyl(.041, .041, .035), P ? gold : coat, [0, -L + .03, 0]]]);
    const f = [[box(.072, .1, .03), glove, [0, -.05, 0]]], len = P ? .15 : .085;
    for (let i = 0; i < 4; i++) f.push([cyl(.0095, .006, len, 7), glove, [-.027 + i * .018, -.1 - len / 2, .006], [-.18, 0, (i - 1.5) * .09]]);
    f.push([cyl(.01, .007, .09, 7), glove, [s * -.05, -.07, .01], [0, 0, s * -.7]]);
    const hand = node(lo, 0, -L, 0, f);
    arms.push({ up, lo, hand });
    const th = node(body, s * .085, 1.08, 0, [[cyl(.075, .056, .54), dark, [0, -.27, 0]]]);
    const sh = node(th, 0, -.54, 0, [[ball(.056), dark], [cyl(.055, .04, .52), dark, [0, -.26, 0]], [box(.085, .06, .24), '#050505', [0, -.51, .05]]]);
    legs.push({ th, sh });
  }
  const fig = { root, body, torso, head, arms, legs };
  if (P) {
    const lampe = new T.Mesh(fuse([[cyl(.024, .024, .2), '#2b2b2e', [0, 0, -.02], [Math.PI / 2, 0, 0]], [cyl(.042, .028, .06), gold, [0, 0, .1], [Math.PI / 2, 0, 0]]]), matVC);
    const verre = new T.Mesh(new T.CircleGeometry(.038, 18), new T.MeshBasicMaterial({ color: 0xfff2cc })); verre.position.z = .132; lampe.add(verre);
    lampe.position.set(.2, 1.42, .32); body.add(lampe);
    const light = new T.SpotLight(0xffdf9e, 60, 17, .5, .55, 1.6);
    light.position.set(.2, 1.46, .5); light.target.position.set(.05, .9, 6); body.add(light, light.target);
    light.castShadow = true; light.shadow.mapSize.set(512, 512); light.shadow.bias = -.004; light.shadow.camera.near = .2;
    const visage = new T.PointLight(0xffd9a8, .55, 1.6, 1.4); visage.position.set(.03, 1.78, .42); body.add(visage); fig.visage = visage;
    fig.light = light; fig.lampe = lampe;
    const cone = new T.Mesh(new T.ConeGeometry(1.5, 4.6, 32, 1, true), faisceauMat(0xffdf9e, .16, 4.6));
    cone.rotation.x = -Math.PI / 2 + .09; cone.position.set(.2, 1.25, 2.75); body.add(cone); fig.cone = cone;
  }
  return fig;
}
// Poses. ph = avancée du pas, k = intensité de la course
function pose(f, mode, ph = 0, k = 0) {
  const [R, L] = f.arms, s = Math.sin(ph), set = (o, x, y = 0, z = 0) => o.rotation.set(x, y, z);
  f.body.position.set(0, 0, 0); set(f.body, 0); set(f.torso, .05 + k * .2, s * .07);
  f.legs.forEach((l, i) => { const a = Math.sin(ph + i * Math.PI); set(l.th, -a * (.42 + k * .25)); set(l.sh, Math.max(0, Math.cos(ph + i * Math.PI)) * (.6 + k * .5)); });
  set(L.up, -.75, 0, -.05); set(L.lo, -1.05); set(L.hand, .2);
  set(R.up, s * .35, 0, -.09); set(R.lo, -.12); set(R.hand, 0);
  if (mode === 'walk') f.body.position.y = -Math.abs(s) * .035;
  if (mode === 'idle') { f.legs.forEach(l => { set(l.th, 0); set(l.sh, 0); }); set(R.up, 0, 0, -.06); set(f.torso, .03); }
  if (mode === 'chase') { set(R.up, -1.45 + s * .12, 0, -.05); set(R.lo, -.2); set(R.hand, -.4); }
  if (mode === 'grab') { set(R.up, -1.6, 0, .28); set(R.lo, -.35); set(L.up, -1.6, 0, -.28); set(L.lo, -.35); set(f.torso, .18); }
  if (mode === 'crawl') {
    set(f.torso, 1.0 - k * .95); f.head.rotation.x = -.75 * (1 - k);
    set(R.up, -1.9 + k * 1.8 + s * .2, 0, -.15); set(R.lo, -.4 * (1 - k)); set(L.up, -1.9 + k * 1.15 - s * .2, 0, .15); set(L.lo, -.4 - k * .65);
  }
  if (mode === 'sit' || mode === 'clap') {
    f.body.position.y = -.58; f.legs.forEach((l, i) => { set(l.th, -1.5, 0, i ? .08 : -.08); set(l.sh, 1.5); });
    const c = mode === 'clap' ? .13 + .2 * Math.abs(s) : .1; set(f.torso, .04);
    set(R.up, -.95, 0, c * .4); set(R.lo, -.85, 0, .62 - c * 1.4); set(L.up, -.95, 0, -c * .4); set(L.lo, -.85, 0, -.62 + c * 1.4);
  }
  if (mode === 'bang') { f.legs.forEach(l => { set(l.th, 0); set(l.sh, 0); }); const b = Math.max(0, s); set(R.up, -2.1 - b * .3); set(R.lo, -.7 + b * .5); set(L.up, -2.1 - (.9 - b) * .3); set(L.lo, -.7 + (1 - b) * .5); }
}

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
