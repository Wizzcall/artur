// Footballeur articulé aux proportions humaines (1,80 m) : surfaces lisses, une seule texture par joueur, 10 pièces dessinées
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
  fill('sleeve', k.sl || (k.p == 'rayures' ? k.a : k.c)); x.fillStyle = k.sl == k.a ? k.c : k.a; x.fillRect(408, 80, 60, 10);
  fill('shorts', k.sh); x.fillStyle = k.sh == k.a ? k.c : k.a; x.fillRect(0, 256, 90, 6); x.fillStyle = 'rgba(0,0,0,.07)'; for (const q of [12, 40, 66]) x.fillRect(q, 176, 5, 80);
  fill('sock', k.so); x.fillStyle = k.so == k.a ? k.c : k.a; x.fillRect(94, 178, 60, 5); x.fillRect(94, 187, 60, 3);
  fill('skin', look.skin); fill('hair', look.hair); fill('boot', look.boot || '#f2f2f0'); fill('sole', '#22252b'); fill('glove', gk ? '#e9ecef' : look.skin); fill('face', look.skin);
  // visage : le centre de la zone est le nez, les bords rejoignent les tempes
  const [X, Y, W] = REG.face, cx = X + W / 2, dark = o => `rgba(40,18,10,${o})`, el = (a, b, w, h, f, r = 0) => { x.fillStyle = f; x.beginPath(); x.ellipse(a, b, w, h, r, 0, 7); x.fill(); }, Q = (f, w, p) => { x.strokeStyle = f; x.lineWidth = w; x.lineCap = 'round'; x.beginPath(); x.moveTo(p[0], p[1]); x.quadraticCurveTo(...p.slice(2)); x.stroke(); };
  for (const s of [-1, 1]) { el(cx + s * 26, Y + 74, 17, 10, dark(.13)); el(cx + s * 40, Y + 104, 12, 20, dark(.07), s * .3); el(cx + s * 26, Y + 77, 10.5, 5.2, '#f3efe9'); el(cx + s * 25.5, Y + 77, 4.7, 4.9, '#3b2415'); el(cx + s * 25.5, Y + 77, 2.3, 2.5, '#0d0a09'); el(cx + s * 25.5 + 1.5, Y + 75.4, 1.1, 1.1, '#fff'); Q('#1a100c', 2.4, [cx + s * 15, Y + 77, cx + s * 26, Y + 69, cx + s * 38, Y + 76]); Q(dark(.28), 1.4, [cx + s * 17, Y + 83, cx + s * 27, Y + 86, cx + s * 36, Y + 82]); Q(look.hair == '#c79a52' ? '#8a6532' : look.hair, 5, [cx + s * 13, Y + 63 + (look.mood || 0) * .5, cx + s * 27, Y + 56, cx + s * 41, Y + 63]); el(cx + s * 6, Y + 103, 3, 1.8, dark(.5)); }
  Q(dark(.2), 2, [cx - 10, Y + 101, cx - 12, Y + 106, cx - 5, Y + 107]); Q(dark(.2), 2, [cx + 10, Y + 101, cx + 12, Y + 106, cx + 5, Y + 107]);
  if (look.beard) { x.globalAlpha = .62; x.fillStyle = look.hair; x.beginPath(); x.moveTo(X, Y + 84); x.lineTo(X + 14, Y + 88); x.quadraticCurveTo(cx - 34, Y + 114, cx - 20, Y + 111); x.quadraticCurveTo(cx, Y + 106, cx + 20, Y + 111); x.quadraticCurveTo(cx + 34, Y + 114, X + W - 14, Y + 88); x.lineTo(X + W, Y + 84); x.lineTo(X + W, Y + 160); x.lineTo(X, Y + 160); x.fill(); x.globalAlpha = 1; }
  el(cx, Y + 121, 15, 5.2, 'rgba(150,62,54,.62)'); Q(dark(.65), 1.8, [cx - 15, Y + 120, cx, Y + 122.5, cx + 15, Y + 120]); Q('rgba(255,255,255,.13)', 2.5, [cx - 7, Y + 125, cx, Y + 126, cx + 7, Y + 125]); el(cx, Y + 134, 11, 3, dark(.12));
}
// Surface lisse passant par des sections [y, demi-largeur, demi-profondeur, décalage z]
const mix = (a, b, t) => a + (b - a) * t;
function at(R, v) { const n = R.length - 1, k = Math.min(n - 1, Math.floor(v * n)), t = v * n - k, p = R[Math.max(0, k - 1)], a = R[k], b = R[k + 1], q = R[Math.min(n, k + 2)]; return a.map((_, i) => { const m0 = (b[i] - (p[i] || 0)) / 2, m1 = ((q[i] || 0) - a[i]) / 2; return (2 * t ** 3 - 3 * t * t + 1) * a[i] + (t ** 3 - 2 * t * t + t) * m0 + (-2 * t ** 3 + 3 * t * t) * b[i] + (t ** 3 - t * t) * m1; }); }
function surf(THREE, f, a0, a1, nu, nv, reg, uv) { // f(angle, v) -> [x, y, z] ; angle 0 = devant
  const P = [], N = [], U = [], I = [], R = REG[reg], e = 1e-3; for (let j = 0; j <= nv; j++) for (let i = 0; i <= nu; i++) { const u = i / nu, v = j / nv, a = mix(a0, a1, u), p = f(a, v), A = f(a + e, v), Z = f(a - e, v), B = f(a, Math.min(1, v + e)), C = f(a, Math.max(0, v - e)), d1 = A.map((q, k) => q - Z[k]), d2 = B.map((q, k) => q - C[k]); let n = [d2[1] * d1[2] - d2[2] * d1[1], d2[2] * d1[0] - d2[0] * d1[2], d2[0] * d1[1] - d2[1] * d1[0]]; let l = Math.hypot(...n); if (l < 1e-12) { n = [0, v < .5 ? -1 : 1, 0]; const g = f(a, .5); n[1] = Math.sign(p[1] - g[1]) || 1; l = 1; } else if (n[0] * Math.sin(a) + n[2] * Math.cos(a) < 0 && Math.abs(n[0] * Math.sin(a) + n[2] * Math.cos(a)) > .3 * l) n = n.map(q => -q); P.push(...p); N.push(n[0] / l, n[1] / l, n[2] / l); const w = uv ? uv(a, v, p, u) : [u, v]; U.push((R[0] + 1.5 + Math.max(0, Math.min(1, w[0])) * (R[2] - 3)) / T, 1 - (R[1] + 1.5 + Math.max(0, Math.min(1, w[1])) * (R[3] - 3)) / T); }
  for (let j = 0; j < nv; j++) for (let i = 0; i < nu; i++) { const k = j * (nu + 1) + i, m = k + nu + 1; I.push(k, m, k + 1, k + 1, m, m + 1); } const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(N, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(U, 2)); g.setIndex(I); return g;
}
const ring = (R, sq = 1) => (a, v) => { const [y, w, d, z] = at(R, v), s = Math.sin(a), c = Math.cos(a), p = q => Math.sign(q) * Math.abs(q) ** sq; return [p(s) * w, y, p(c) * d + z]; };
const tube = (THREE, R, reg, nu = 14, nv = 10, sq) => surf(THREE, ring(R, sq), -Math.PI, Math.PI, nu, nv, reg);
function join(THREE, list) {
  const pos = [], nor = [], uv = [], idx = [];
  for (const g of list) { const b = pos.length / 3; for (const q of g.attributes.position.array) pos.push(q); for (const q of g.attributes.normal.array) nor.push(q); for (const q of g.attributes.uv.array) uv.push(q); for (const i of g.index.array) idx.push(i + b); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); return g;
}
const HEAD = [[.285, .001, .001, -.008], [.277, .037, .047, -.008], [.25, .064, .082, -.006], [.205, .077, .098, -.002], [.16, .077, .099, .001], [.115, .071, .091, .005], [.075, .06, .078, .013], [.043, .043, .055, .024], [.027, .02, .026, .032], [.024, .001, .001, .034]];
const wide = a => .5 + .5 * (.55 * Math.sin(a) + .45 * a / (Math.PI / 2));
function headGeo(THREE, style) {
  const H = Math.PI / 2, f = ring(HEAD), face = (a, v, p) => [wide(a), 1 - (p[1] - .015) / .262]; const L = [surf(THREE, f, -H, H, 20, 22, 'face', face), surf(THREE, f, H, H * 3, 12, 16, 'skin')];
  const nose = new THREE.Matrix4().makeRotationX(-.22); const n = tube(THREE, [[.055, .001, .001, -.004], [.05, .007, .008, 0], [.02, .009, .013, .003], [.004, .0145, .018, .006], [-.004, .008, .01, .003], [-.006, .001, .001, 0]], 'skin', 10, 10); n.applyMatrix4(nose); n.translate(0, .118, .097); L.push(n);
  for (const s of [-1, 1]) { const e = tube(THREE, [[.032, .001, .001, 0], [.022, .009, .018, 0], [-.004, .008, .015, .002], [-.026, .005, .008, .004], [-.032, .001, .001, .004]], 'skin', 8, 6); e.rotateY(s * .35); e.translate(s * .079, .148, -.008); L.push(e); }
  // chevelure : coque posée sur le crâne, bord libre selon l'angle
  const st = { court: [.014, .2, .115, .05], degrade: [.02, .205, .16, .1], afro: [.052, .2, .12, .05], crete: [.004, .205, .15, .08], long: [.02, .205, .07, -.05], meche: [.02, .195, .12, .055], rase: [.0035, .207, .135, .07] }[style] || [.014, .2, .115, .05], [th, ef, es, eb] = st;
  const edge = a => { const c = Math.cos(a); return c > 0 ? mix(es, ef, Math.min(1, c * 1.9) ** .8) : mix(es, eb, Math.min(1, -c * 1.4)); };
  const skull = y => { let lo = 0, hi = 1; for (let i = 0; i < 18; i++) { const m = (lo + hi) / 2; at(HEAD, m)[0] > y ? lo = m : hi = m; } return at(HEAD, lo); };
  const hair = (a, v) => { const y = mix(.2845, edge(a), v ** .8), [, w, d, z] = skull(Math.max(.1, y)), s = Math.sin(a), c = Math.cos(a); let t = th * Math.min(1, (1 - v) * 5 + .12); const top = Math.max(0, Math.min(1, (y - .19) / .09)), X = s * w;
    if (style == 'degrade') t = mix(.004, .026, top) * Math.min(1, (1 - v) * 5 + .15); if (style == 'crete') t += .034 * Math.exp(-((X / .026) ** 2)) * top * Math.min(1, (1 - v) * 3); if (style == 'meche') t += .022 * Math.max(0, c) * top; if (style == 'afro' || style == 'long') t *= 1 + .16 * Math.sin(a * 9 + v * 5) * Math.sin(v * 19); else t *= 1 + .1 * Math.sin(a * 21) * Math.sin(v * 9 + a * 3);
    return [s * (w + t), y + t * Math.max(0, 1 - v * 1.5) * 1.05, c * (d + t) + z]; }; L.push(surf(THREE, hair, -Math.PI, Math.PI, 40, 14, 'hair')); return join(THREE, L);
}
let shared = null; const heads = {};
window.HIP = .93; // hauteur du bassin
window.makeBloc = (THREE, kit, look, num, name, gk) => {
  if (!shared) {
    const H = Math.PI / 2, B = [[.548, .056, .05, -.012], [.535, .078, .062, -.012], [.505, .158, .082, -.01], [.455, .19, .104, -.004], [.36, .183, .118, .004], [.24, .164, .108, .006], [.1, .155, .102, .004], [0, .166, .112, 0], [-.09, .172, .118, 0], [-.095, .13, .08, 0]], bf = ring(B, .88), sh = (a, v, p) => [wide(a), 1 - (p[1] + .09) / .63], bk = (a, v, p) => [wide(a - Math.PI), 1 - (p[1] + .09) / .63];
    const boot = tube(THREE, [[-.075, .001, .001, 0], [-.07, .026, .024, -.004], [-.03, .037, .036, 0], [.04, .035, .038, 0], [.11, .042, .027, .012], [.17, .036, .02, .018], [.198, .016, .012, .02], [.202, .001, .001, .02]], 'boot', 14, 14, .85); boot.rotateX(H); boot.translate(0, -.43, 0);
    const sole = tube(THREE, [[-.072, .001, .001, 0], [-.068, .024, .007, 0], [.04, .034, .008, 0], [.11, .042, .008, 0], [.19, .02, .007, 0], [.2, .001, .001, 0]], 'sole', 10, 8, .8); sole.rotateX(H); sole.translate(0, -.467, 0);
    const hand = s => { const p = tube(THREE, [[-.215, .02, .024, 0], [-.255, .017, .039, .002], [-.3, .015, .041, .006], [-.345, .013, .034, .012], [-.385, .009, .022, .02], [-.392, .001, .001, .02]], 'glove', 12, 10, .85), t = tube(THREE, [[0, .011, .012, 0], [-.03, .011, .011, 0], [-.06, .008, .008, 0], [-.066, .001, .001, 0]], 'glove', 8, 6); t.rotateX(-.55); t.translate(0, -.25, .034); return join(THREE, [p, t]); };
    shared = {
      torso: join(THREE, [surf(THREE, bf, -H, H, 18, 20, 'front', sh), surf(THREE, bf, H, H * 3, 18, 20, 'back', bk), tube(THREE, [[.625, .05, .054, .004], [.58, .05, .053, -.004], [.53, .064, .058, -.01], [.5, .07, .05, -.01]], 'skin', 14, 6), tube(THREE, [[.02, .15, .1, 0], [-.05, .164, .112, 0], [-.1, .155, .114, 0], [-.115, .12, .09, 0], [-.118, .001, .001, 0]], 'shorts', 18, 6)]),
      armU: join(THREE, [tube(THREE, [[.044, .001, .001, 0], [.038, .026, .032, 0], [.012, .046, .054, 0], [-.05, .049, .057, 0], [-.13, .051, .058, 0], [-.185, .055, .062, 0], [-.187, .04, .045, 0]], 'sleeve', 14, 12), tube(THREE, [[-.1, .042, .046, 0], [-.19, .041, .045, .004], [-.26, .035, .038, 0], [-.3, .033, .035, 0], [-.325, .001, .001, 0]], 'skin', 12, 8)]),
      armL: join(THREE, [tube(THREE, [[.03, .001, .001, 0], [.012, .031, .034, 0], [-.06, .037, .041, 0], [-.14, .031, .033, 0], [-.21, .022, .026, 0], [-.235, .02, .025, 0]], 'skin', 12, 10), hand()]),
      legU: join(THREE, [tube(THREE, [[.06, .05, .06, 0], [.02, .084, .098, 0], [-.08, .092, .108, 0], [-.18, .094, .108, 0], [-.27, .098, .11, 0], [-.274, .07, .08, 0]], 'shorts', 16, 10), tube(THREE, [[-.12, .075, .086, .004], [-.24, .07, .08, .008], [-.34, .058, .066, .006], [-.42, .05, .056, .004], [-.46, .047, .053, .004], [-.49, .001, .001, 0]], 'skin', 14, 10)]),
      legL: join(THREE, [tube(THREE, [[.045, .001, .001, .004], [.02, .044, .05, .006], [-.04, .046, .05, .002], [-.08, .048, .053, -.004]], 'skin', 14, 6), tube(THREE, [[-.055, .049, .053, -.002], [-.062, .052, .057, -.004], [-.13, .055, .064, -.014], [-.22, .046, .053, -.012], [-.32, .034, .039, -.004], [-.4, .034, .04, 0], [-.43, .03, .036, 0]], 'sock', 14, 12), boot, sole]) };
  }
  const c = document.createElement('canvas'); c.width = c.height = T; const tex = new THREE.CanvasTexture(c); tex.encoding = THREE.sRGBEncoding; tex.anisotropy = 4;
  const mat = new THREE.MeshLambertMaterial({ map: tex, side: THREE.DoubleSide }), root = new THREE.Group(), hip = new THREE.Group(); hip.position.y = HIP; root.add(hip);
  const mesh = (g, p, x, y, z) => { const m = new THREE.Mesh(g, mat); m.castShadow = true; m.position.set(x, y, z); p.add(m); return m; };
  const torso = mesh(shared.torso, hip, 0, 0, 0), head = mesh(shared.armL, hip, 0, .562, .004);
  const arms = [-1, 1].map(s => mesh(shared.armU, hip, s * .183, .462, -.005)), fore = arms.map(a => mesh(shared.armL, a, 0, -.295, 0)), legs = [-1, 1].map(s => mesh(shared.legU, hip, s * .09, -.03, 0)), shin = legs.map(a => mesh(shared.legL, a, 0, -.44, 0));
  const o = { root, hip, torso, head, arms, fore, legs, shin, dress(k, l, n, nm, g) { paint(c, k, l, n, nm, g); head.geometry = heads[l.style] = heads[l.style] || headGeo(THREE, l.style); tex.needsUpdate = true; } }; o.dress(kit, look, num, name, gk); return o;
};
window.kitImage = k => { const c = document.createElement('canvas'); c.width = 132; c.height = 120; const x = c.getContext('2d'); REG.skinColor = 'rgba(0,0,0,.35)'; x.fillStyle = k.sl || (k.p == 'rayures' ? k.a : k.c); for (const s of [0, 1]) { x.save(); if (s) { x.translate(132, 0); x.scale(-1, 1); } x.beginPath(); x.moveTo(28, 6); x.lineTo(2, 38); x.lineTo(20, 54); x.lineTo(32, 42); x.fill(); x.strokeStyle = k.a; x.lineWidth = 4; x.beginPath(); x.moveTo(3, 40); x.lineTo(20, 54); x.stroke(); x.restore(); } shirt(x, k, [26, 4, 80, 112], false, ''); return c.toDataURL(); };
}
