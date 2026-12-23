// Personnage façon Roblox R15 : blocs biseautés articulés, une seule texture par joueur (10 pièces dessinées)
{
const T = 512, REG = { front: [0, 0, 168, 168], back: [172, 0, 168, 168], side: [344, 0, 60, 168], sleeve: [408, 0, 60, 90], shorts: [0, 172, 90, 90], sock: [94, 172, 60, 90], skin: [160, 176, 24, 24], hair: [192, 176, 24, 24], boot: [160, 208, 24, 24], sole: [192, 208, 24, 24], glove: [160, 238, 24, 24], face: [224, 172, 160, 160] };
function shirt(x, k, [X, Y, W, H], back, num, name) {
  x.save(); x.beginPath(); x.rect(X, Y, W, H); x.clip(); x.fillStyle = k.c; x.fillRect(X, Y, W, H);
  if (k.p == 'rayures') { const n = k.w || 7, w = W / n; x.fillStyle = k.a; for (let i = back ? 0 : 1; i < n; i += 2) x.fillRect(X + i * w, Y, w + .5, H); }
  if (k.p == 'centre' && !back) { x.fillStyle = k.b; x.fillRect(X + W * .31, Y, W * .38, H); x.fillStyle = k.a; x.fillRect(X + W * .36, Y, W * .28, H); }
  // plis du tissu et col
  for (const [a, b, o] of [[.08, .3, .10], [.92, .66, .10], [.2, .42, .05]]) { x.strokeStyle = `rgba(0,0,0,${o})`; x.lineWidth = 7; x.beginPath(); x.moveTo(X + W * a, Y + H * .45); x.quadraticCurveTo(X + W * (a + b) / 2, Y + H * .7, X + W * b, Y + H); x.stroke(); }
  x.fillStyle = k.p == 'rayures' ? k.n : k.a; if (!back) { x.beginPath(); x.moveTo(X + W * .32, Y); x.lineTo(X + W * .5, Y + H * .17); x.lineTo(X + W * .68, Y); x.fill(); x.fillStyle = REG.skinColor; x.beginPath(); x.moveTo(X + W * .37, Y); x.lineTo(X + W * .5, Y + H * .12); x.lineTo(X + W * .63, Y); x.fill(); } else x.fillRect(X + W * .3, Y, W * .4, 7);
  x.textAlign = 'center'; x.fillStyle = k.n; x.lineJoin = 'round'; x.strokeStyle = k.p == 'rayures' ? 'rgba(0,0,0,.55)' : 'transparent';
  const put = (t, f, y) => { x.font = `700 ${f}px "Barlow Condensed","Arial Narrow",Arial,sans-serif`; while (x.measureText(t).width > W * .82) { f--; x.font = `700 ${f}px "Barlow Condensed","Arial Narrow",Arial,sans-serif`; } x.lineWidth = f * .1; x.strokeText(t, X + W / 2, y); x.fillText(t, X + W / 2, y); };
  if (back) { if (name) put(name.toUpperCase(), 25, Y + 34); put(String(num), 104, Y + 126); } else if (num) { x.font = '700 30px "Barlow Condensed","Arial Narrow",Arial,sans-serif'; x.lineWidth = 4; const cx = X + W * .77; x.strokeText(num, cx, Y + 58); x.fillText(num, cx, Y + 58); }
  x.restore();
}
function paint(c, k, look, num, name, gk) {
  const x = c.getContext('2d'); x.clearRect(0, 0, T, T); REG.skinColor = look.skin;
  const fill = (r, col) => { x.fillStyle = col; x.fillRect(...REG[r]); };
  shirt(x, k, REG.front, false, num, name); shirt(x, k, REG.back, true, num, name);
  fill('side', k.p == 'rayures' ? k.c : k.sl || k.c); fill('sleeve', k.sl || k.c); x.fillStyle = k.a; x.fillRect(408, 80, 60, 10);
  fill('shorts', k.sh); x.fillStyle = k.sh == k.a ? k.c : k.a; x.fillRect(0, 254, 90, 8); fill('sock', k.so); x.fillStyle = k.so == k.a ? k.c : k.a; x.fillRect(94, 178, 60, 9);
  fill('skin', look.skin); fill('hair', look.hair); fill('boot', look.boot || '#f2f2f0'); fill('sole', '#22252b'); fill('glove', gk ? '#e9ecef' : look.skin); fill('face', look.skin);
  // visage simple dans l'esprit des avatars classiques
  const [X, Y] = REG.face; x.fillStyle = '#17181c'; for (const s of [-1, 1]) { x.beginPath(); x.ellipse(X + 80 + s * 27, Y + 74, 7.5, 12, 0, 0, 7); x.fill(); }
  x.fillStyle = '#fff'; for (const s of [-1, 1]) { x.beginPath(); x.arc(X + 83 + s * 27, Y + 69, 2.8, 0, 7); x.fill(); }
  x.strokeStyle = look.hair; x.lineWidth = 6; x.lineCap = 'round'; for (const s of [-1, 1]) { x.beginPath(); x.moveTo(X + 80 + s * 17, Y + 53); x.lineTo(X + 80 + s * 38, Y + 50 + (look.mood || 0)); x.stroke(); }
  x.strokeStyle = '#17181c'; x.lineWidth = 4.5; x.beginPath(); x.arc(X + 80, Y + 88, 24, .55, Math.PI - .55); x.stroke();
  if (look.beard) { x.globalAlpha = .75; x.fillStyle = look.hair; x.beginPath(); x.moveTo(X + 14, Y + 96); x.quadraticCurveTo(X + 80, Y + 128, X + 146, Y + 96); x.lineTo(X + 146, Y + 160); x.lineTo(X + 14, Y + 160); x.fill(); x.globalAlpha = 1; }
}
function rbox(THREE, w, h, d, r, reg, at = [0, 0, 0]) {
  const g = new THREE.BoxGeometry(1, 1, 1, 3, 3, 3), P = g.attributes.position, N = g.attributes.normal, U = g.attributes.uv, D = [w, h, d];
  const names = typeof reg == 'string' ? Array(6).fill(reg) : [reg.side, reg.side, reg.top || reg.side, reg.bot || reg.side, reg.front || reg.side, reg.back || reg.side], fd = [[d, h], [d, h], [w, d], [w, d], [w, h], [w, h]];
  const m = (v, s) => Math.abs(v) > .4 ? Math.sign(v) * s / 2 : Math.sign(v) * (s / 2 - r), q = (t, s) => t < .1 ? 0 : t > .9 ? 1 : t < .5 ? r / s : 1 - r / s;
  for (let i = 0; i < P.count; i++) {
    const p = [P.getX(i), P.getY(i), P.getZ(i)].map((v, k) => m(v, D[k])), n = p.map((v, k) => v - Math.max(-D[k] / 2 + r, Math.min(D[k] / 2 - r, v))), l = Math.hypot(...n) || 1;
    P.setXYZ(i, ...p.map((v, k) => v - n[k] + n[k] / l * r + at[k])); N.setXYZ(i, n[0] / l, n[1] / l, n[2] / l);
    const f = i / 16 | 0, R = REG[names[f]], u = q(U.getX(i), fd[f][0]), v = q(U.getY(i), fd[f][1]); U.setXY(i, (R[0] + 1.5 + u * (R[2] - 3)) / T, 1 - (R[1] + 1.5 + (1 - v) * (R[3] - 3)) / T);
  }
  return g;
}
function join(THREE, list) {
  const pos = [], nor = [], uv = [], idx = [];
  for (const g of list) { const b = pos.length / 3; pos.push(...g.attributes.position.array); nor.push(...g.attributes.normal.array); uv.push(...g.attributes.uv.array); for (const i of g.index.array) idx.push(i + b); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); return g;
}
const HAIR = { // [largeur, hauteur, profondeur, arrondi, x, y, z]
  court: [[.40, .12, .40, .05, 0, .37, -.01], [.41, .2, .12, .05, 0, .28, -.16]],
  degrade: [[.36, .15, .36, .05, 0, .41, .01]],
  afro: [[.54, .34, .5, .13, 0, .42, -.04], [.5, .24, .2, .08, 0, .25, -.18]],
  crete: [[.1, .2, .42, .04, 0, .43, -.02]],
  long: [[.42, .13, .42, .05, 0, .37, -.01], [.44, .46, .13, .05, 0, .14, -.18], [.07, .26, .24, .03, -.21, .2, -.06], [.07, .26, .24, .03, .21, .2, -.06]],
  meche: [[.41, .13, .4, .05, 0, .38, -.02], [.3, .12, .12, .04, .05, .36, .17]],
  rase: [] };
let shared = null;
window.makeBloc = (THREE, kit, look, num, name, gk) => {
  if (!shared) shared = {
    torso: rbox(THREE, .56, .62, .30, .05, { side: 'side', front: 'front', back: 'back' }, [0, .32, 0]),
    armU: join(THREE, [rbox(THREE, .21, .24, .23, .045, { side: 'sleeve' }, [0, -.08, 0]), rbox(THREE, .17, .16, .18, .04, 'skin', [0, -.23, 0])]),
    armL: join(THREE, [rbox(THREE, .165, .27, .17, .04, 'skin', [0, -.11, 0]), rbox(THREE, .175, .13, .19, .045, 'glove', [0, -.27, .01])]),
    legU: join(THREE, [rbox(THREE, .265, .32, .29, .045, 'shorts', [0, -.1, 0]), rbox(THREE, .2, .2, .22, .04, 'skin', [0, -.3, 0])]),
    legL: join(THREE, [rbox(THREE, .205, .36, .22, .04, { side: 'sock' }, [0, -.17, 0]), rbox(THREE, .215, .11, .36, .04, { side: 'boot', bot: 'sole' }, [0, -.355, .06])]) };
  const c = document.createElement('canvas'); c.width = c.height = T; const tex = new THREE.CanvasTexture(c); tex.encoding = THREE.sRGBEncoding; tex.anisotropy = 4;
  const mat = new THREE.MeshLambertMaterial({ map: tex }), root = new THREE.Group(), hip = new THREE.Group(); hip.position.y = .8; root.add(hip);
  const mesh = (g, p, x, y, z) => { const m = new THREE.Mesh(g, mat); m.castShadow = true; m.position.set(x, y, z); p.add(m); return m; };
  const torso = mesh(shared.torso, hip, 0, 0, 0), head = mesh(rbox(THREE, .38, .38, .36, .09, 'skin'), hip, 0, .64, 0);
  const setHead = l => head.geometry = join(THREE, [rbox(THREE, .38, .38, .36, .09, { side: 'skin', front: 'face' }, [0, .2, 0]), ...(HAIR[l.style] || HAIR.court).map(h => rbox(THREE, h[0], h[1], h[2], h[3], 'hair', h.slice(4)))]);
  const arms = [-1, 1].map(s => mesh(shared.armU, hip, s * .385, .53, 0)), fore = arms.map(a => mesh(shared.armL, a, 0, -.29, 0)), legs = [-1, 1].map(s => mesh(shared.legU, hip, s * .142, 0, 0)), shin = legs.map(a => mesh(shared.legL, a, 0, -.39, 0));
  const o = { root, hip, torso, head, arms, fore, legs, shin, dress(k, l, n, nm, g) { paint(c, k, l, n, nm, g); setHead(l); tex.needsUpdate = true; } }; o.dress(kit, look, num, name, gk); return o;
};
window.kitImage = k => { const c = document.createElement('canvas'); c.width = 132; c.height = 120; const x = c.getContext('2d'); REG.skinColor = 'rgba(0,0,0,.35)'; x.fillStyle = k.sl || (k.p == 'rayures' ? k.a : k.c); for (const s of [0, 1]) { x.save(); if (s) { x.translate(132, 0); x.scale(-1, 1); } x.beginPath(); x.moveTo(28, 6); x.lineTo(2, 38); x.lineTo(20, 54); x.lineTo(32, 42); x.fill(); x.strokeStyle = k.a; x.lineWidth = 4; x.beginPath(); x.moveTo(3, 40); x.lineTo(20, 54); x.stroke(); x.restore(); } shirt(x, k, [26, 4, 80, 112], false, ''); return c.toDataURL(); };
}
