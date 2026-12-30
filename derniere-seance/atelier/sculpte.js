// Sculpte le corps du Chaperon et l'enregistre dans monstre-data.js
// Lancer : node atelier/sculpte.js
const fs = require('fs'), path = require('path');
const RES = +process.env.RES || .0122;
// ---------- Squelette : nom, parent, position ----------
const B = [], id = {}; const os = (n, p, x, y, z) => { id[n] = B.length; B.push({ n, p: p ? id[p] : -1, x: [x, y, z] }); };
os('bassin', null, 0, 1.25, 0); os('dos1', 'bassin', 0, 1.42, -.015); os('dos2', 'dos1', 0, 1.64, -.035); os('torse', 'dos2', 0, 1.86, -.035);
os('cou1', 'torse', 0, 2.08, .02); os('cou2', 'cou1', 0, 2.2, .075); os('tete', 'cou2', 0, 2.32, .13);
for (const [c, s] of [['G', 1], ['D', -1]]) {
  os('cuisse' + c, 'bassin', s * .105, 1.2, .0); os('tibia' + c, 'cuisse' + c, s * .125, .66, .05); os('pied' + c, 'tibia' + c, s * .125, .1, -.03); os('orteil' + c, 'pied' + c, s * .13, .03, .1);
  os('clav' + c, 'torse', s * .06, 1.99, .02); os('bras' + c, 'clav' + c, s * .205, 1.98, -.03); os('avant' + c, 'bras' + c, s * .4, 1.45, -.06); os('main' + c, 'avant' + c, s * .56, .92, .02);
  for (let f = 0; f < 4; f++) { const z = .062 - f * .037, x = s * (.585 + (f === 1 || f === 2 ? .012 : 0)), l = [.115, .15, .145, .11][f]; os(`d${f}a` + c, 'main' + c, x, .8, z); os(`d${f}b` + c, `d${f}a` + c, x + s * .018, .8 - l, z + .004); os(`d${f}c` + c, `d${f}b` + c, x + s * .012, .8 - l * 1.95, z + .02); }
  os('pouceA' + c, 'main' + c, s * .54, .875, .07); os('pouceB' + c, 'pouceA' + c, s * .535, .79, .125);
  os('petitA' + c, 'cou2', s * .075, 2.05, .075); os('petitB' + c, 'petitA' + c, s * .25, 2.06, .2); os('petitM' + c, 'petitB' + c, s * .15, 2.29, .345);
}
const P = n => B[id[n]].x, V = (a, b, k = 1) => a.map((v, i) => v + (b[i] - v) * k), add = (a, x, y, z) => [a[0] + x, a[1] + y, a[2] + z];
// ---------- Formes ----------
const prims = []; // {a,b,ra,rb,k,bone,tag}
const cap = (bone, a, b, ra, rb = ra, k = .03, tag = 0) => prims.push({ a, b, ra, rb, k, bone: id[bone], tag });
const boule = (bone, a, r, k = .03, tag = 0) => cap(bone, a, a, r, r, k, tag);
// tronc
cap('bassin', [-.07, 1.24, 0], [.07, 1.24, 0], .075, .075, .06); cap('dos1', [0, 1.3, 0], [0, 1.5, -.02], .07, .058, .06); cap('dos2', [0, 1.5, -.02], [0, 1.7, -.03], .058, .085, .06);
cap('torse', [-.05, 1.76, -.02], [-.07, 1.93, -.03], .098, .085, .07); cap('torse', [.05, 1.76, -.02], [.07, 1.93, -.03], .098, .085, .07);
cap('torse', [0, 1.7, .035], [0, 1.97, .035], .045, .035, .04);
for (const s of [-1, 1]) { cap('bassin', [s * .1, 1.33, .035], [s * .135, 1.27, -.04], .022, .026, .02); cap('bassin', [s * .1, 1.33, .035], [s * .03, 1.2, .06], .02, .014, .025); boule('bassin', [s * .07, 1.2, -.07], .06, .05); }
// colonne vertébrale saillante
for (let i = 0; i < 22; i++) { const y = 1.2 + i * .042, bn = y < 1.4 ? 'bassin' : y < 1.62 ? 'dos1' : y < 1.84 ? 'dos2' : 'torse', z = y < 1.5 ? -.075 : y < 1.75 ? -.075 - (y - 1.5) * .15 : -.118 + Math.max(0, y - 1.92) * .5; cap(bn, [0, y, z], [0, y - .008, z - .024], .0165, .009, .012, 1); }
// côtes : arcs autour du thorax
for (let r = 0; r < 8; r++) for (const s of [-1, 1]) { const y0 = 1.97 - r * .043, w = .125 + Math.sin((r + 1) / 9 * Math.PI) * .042, n = 9; let pr = null; for (let i = 0; i <= n; i++) { const t = i / n, a = Math.PI * (.93 - t * (.84 - r * .035)), q = [s * Math.sin(a) * w, y0 - t * (.075 + r * .008) + (t > .8 ? (t - .8) * .1 : 0), Math.cos(a) * .108 - .012]; if (pr) cap(r < 6 ? 'torse' : 'dos2', pr, q, .0125, .0125, .011, 1); pr = q; } }
// cou long et tendons
cap('cou1', [0, 1.98, -.015], P('cou2'), .06, .043, .05); cap('cou2', P('cou2'), P('tete'), .043, .055, .04);
for (const s of [-1, 1]) { cap('cou1', [s * .03, 1.99, .045], [s * .036, 2.2, .1], .011, .011, .014, 1); cap('cou1', [s * .05, 1.99, -.01], [s * .045, 2.22, .05], .013, .011, .014, 1); }
for (let i = 0; i < 6; i++) cap(i < 3 ? 'cou1' : 'cou2', [0, 2.02 + i * .042, -.05 + i * .022], [0, 2.02 + i * .042, -.075 + i * .02], .014, .009, .012, 1);
// crâne : longue coque creuse, le visage est le rideau
const T0 = P('tete');
cap('tete', [0, 2.36, .1], [0, 2.53, .09], .11, .135, .06, 2); cap('tete', [0, 2.52, .05], [0, 2.56, -.07], .13, .095, .08, 2); cap('tete', [0, 2.42, .03], [0, 2.56, -.1], .1, .06, .06, 2);
for (const s of [-1, 1]) { let pr = null; for (let i = 0; i <= 10; i++) { const a = -1.35 + i / 10 * 2.8, q = [s * (.118 + Math.cos(a) * .022), 2.44 + Math.sin(a) * .2, .165 + Math.cos(a) * .02]; if (pr) cap('tete', pr, q, .017, .017, .016, 2); pr = q; } }
cap('tete', [-.09, 2.635, .16], [.09, 2.635, .16], .02, .02, .02, 2);
const creux = [{ c: [0, 2.43, .23], r: [.112, .185, .155] }]; // la cavité
// membres
for (const [c, s] of [['G', 1], ['D', -1]]) {
  const h = P('cuisse' + c), kn = P('tibia' + c), an = P('pied' + c), to = P('orteil' + c), sh = P('bras' + c), el = P('avant' + c), wr = P('main' + c);
  cap('cuisse' + c, h, V(h, kn, .45), .072, .058, .04); cap('cuisse' + c, V(h, kn, .4), kn, .055, .036, .04); cap('cuisse' + c, add(V(h, kn, .12), 0, 0, .035), add(V(h, kn, .8), 0, 0, .018), .034, .02, .02, 1);
  boule('tibia' + c, add(kn, 0, 0, .012), .043, .02, 1); cap('tibia' + c, kn, an, .036, .024, .03); cap('tibia' + c, add(V(kn, an, .1), 0, 0, -.03), add(V(kn, an, .5), 0, 0, -.022), .036, .016, .03); cap('tibia' + c, add(kn, 0, 0, .028), add(an, 0, .04, .026), .012, .011, .014, 1);
  cap('pied' + c, an, add(an, 0, -.05, -.03), .032, .03, .02); cap('pied' + c, an, to, .03, .024, .025);
  for (let f = -2; f <= 2; f++) { const a = add(to, f * .017, 0, .0), b = add(a, f * .009, -.004, .075 - Math.abs(f) * .008); cap('orteil' + c, a, b, .0145, .0115, .009, 3); cap('orteil' + c, b, add(b, 0, -.012, .035), .0095, .004, .004, 4); }
  // épaule, bras interminables
  cap('clav' + c, [s * .02, 1.985, .055], add(sh, 0, .015, .02), .015, .017, .014, 1); cap('clav' + c, [s * .05, 1.96, -.085], [s * .13, 1.8, -.1], .03, .016, .02, 1); cap('clav' + c, [s * .08, 1.95, -.02], sh, .05, .044, .05);
  boule('bras' + c, sh, .055, .035); cap('bras' + c, sh, el, .042, .029, .035); cap('bras' + c, V(sh, el, .2), V(sh, el, .65), .046, .032, .03); cap('bras' + c, add(V(sh, el, .15), 0, 0, .03), add(V(sh, el, .95), 0, 0, .012), .014, .012, .014, 1);
  boule('avant' + c, add(el, 0, 0, -.01), .037, .02, 1); cap('avant' + c, el, V(el, wr, .4), .033, .035, .03); cap('avant' + c, V(el, wr, .4), wr, .033, .021, .03); for (const q of [-.014, .014]) cap('avant' + c, add(V(el, wr, .3), 0, 0, q), add(wr, 0, 0, q), .011, .009, .01, 1);
  // mains
  boule('main' + c, wr, .027, .02);
  for (let f = 0; f < 4; f++) { const a = P(`d${f}a` + c), b = P(`d${f}b` + c), e = P(`d${f}c` + c); cap('main' + c, wr, a, .02, .0155, .013, 3); boule(`d${f}a` + c, a, .0185, .008, 3); cap(`d${f}a` + c, a, b, .0135, .0125, .008, 3); boule(`d${f}b` + c, b, .0165, .007, 3); cap(`d${f}b` + c, b, e, .0125, .0105, .008, 3); cap(`d${f}c` + c, e, add(e, 0, -.085, .03), .011, .003, .005, 4); }
  { const a = P('pouceA' + c), b = P('pouceB' + c); cap('main' + c, wr, a, .02, .017, .012, 3); cap('pouceA' + c, a, b, .0145, .0125, .01, 3); cap('pouceB' + c, b, add(b, 0, -.075, .045), .0115, .003, .005, 4); }
  // les deux petits bras du cou qui tiennent le rideau
  const pa = P('petitA' + c), pb = P('petitB' + c), pm = P('petitM' + c);
  cap('petitA' + c, pa, pb, .026, .017, .02); boule('petitB' + c, pb, .02, .012, 1); cap('petitB' + c, pb, pm, .018, .012, .014); boule('petitM' + c, pm, .018, .012, 3);
  for (let f = 0; f < 4; f++) { const a = add(pm, 0, .012 + f * .014 - .012, .004), b = add(a, -s * .05, .018 + f * .01, .008); cap('petitM' + c, pm, a, .012, .01, .008, 3); cap('petitM' + c, a, b, .0095, .0085, .005, 3); cap('petitM' + c, b, add(b, -s * .035, .004, -.022), .0085, .004, .004, 4); }
}
// ---------- Champ de distance ----------
for (const p of prims) { p.d = [p.b[0] - p.a[0], p.b[1] - p.a[1], p.b[2] - p.a[2]]; p.l2 = p.d[0] ** 2 + p.d[1] ** 2 + p.d[2] ** 2; p.c = V(p.a, p.b, .5); p.R = Math.sqrt(p.l2) / 2 + Math.max(p.ra, p.rb); }
function dp(p, x, y, z) { const X = x - p.a[0], Y = y - p.a[1], Z = z - p.a[2]; const t = p.l2 ? Math.min(1, Math.max(0, (X * p.d[0] + Y * p.d[1] + Z * p.d[2]) / p.l2)) : 0; return Math.hypot(X - p.d[0] * t, Y - p.d[1] * t, Z - p.d[2] * t) - (p.ra + (p.rb - p.ra) * t); }
let actifs = prims;
function sdf(x, y, z) {
  let d = 1; for (const p of actifs) { const e = dp(p, x, y, z), k = p.k, h = Math.max(k - Math.abs(d - e), 0) / k; d = Math.min(d, e) - h * h * k * .25; }
  for (const c of creux) { const X = (x - c.c[0]) / c.r[0], Y = (y - c.c[1]) / c.r[1], Z = (z - c.c[2]) / c.r[2], q = Math.hypot(X, Y, Z), e = (q - 1) * Math.min(...c.r), k = .012, h = Math.max(k - Math.abs(d + e), 0) / k; d = Math.max(d, -e) + h * h * k * .25; }
  return d;
}
// ---------- Surface nets ----------
const mn = [-.72, -.02, -.24], mx = [.72, 2.74, .5], N = mn.map((a, i) => Math.ceil((mx[i] - a) / RES) + 1), F = new Float32Array(N[0] * N[1] * N[2]).fill(1), I = (i, j, k) => i + N[0] * (j + N[1] * k), BL = 10;
for (let kk = 0; kk < N[2]; kk += BL) for (let jj = 0; jj < N[1]; jj += BL) for (let ii = 0; ii < N[0]; ii += BL) {
  const c = [ii, jj, kk].map((v, a) => mn[a] + (v + BL / 2) * RES), rad = BL * RES * .87;
  actifs = prims.filter(p => Math.hypot(c[0] - p.c[0], c[1] - p.c[1], c[2] - p.c[2]) - p.R - rad - .07 < 0 && dp(p, ...c) < rad + .07); if (!actifs.length) continue;
  for (let k = kk; k < Math.min(N[2], kk + BL); k++) for (let j = jj; j < Math.min(N[1], jj + BL); j++) for (let i = ii; i < Math.min(N[0], ii + BL); i++) F[I(i, j, k)] = sdf(mn[0] + i * RES, mn[1] + j * RES, mn[2] + k * RES);
}
const vid = new Int32Array(F.length).fill(-1), pos = [], tri = [];
for (let k = 0; k < N[2] - 1; k++) for (let j = 0; j < N[1] - 1; j++) for (let i = 0; i < N[0] - 1; i++) {
  const v = []; let s = 0; for (let q = 0; q < 8; q++) { const f = F[I(i + (q & 1), j + (q >> 1 & 1), k + (q >> 2))]; v.push(f); if (f < 0) s++; } if (!s || s === 8) continue;
  let x = 0, y = 0, z = 0, n = 0; for (let a = 0; a < 8; a++) for (const b of [1, 2, 4]) if (!(a & b)) { const f = v[a], g = v[a | b]; if ((f < 0) !== (g < 0)) { const t = f / (f - g); x += (a & 1) + (b === 1 ? t : 0); y += (a >> 1 & 1) + (b === 2 ? t : 0); z += (a >> 2) + (b === 4 ? t : 0); n++; } }
  vid[I(i, j, k)] = pos.length; pos.push([mn[0] + (i + x / n) * RES, mn[1] + (j + y / n) * RES, mn[2] + (k + z / n) * RES]);
}
for (let k = 1; k < N[2] - 1; k++) for (let j = 1; j < N[1] - 1; j++) for (let i = 1; i < N[0] - 1; i++) {
  const f = F[I(i, j, k)] < 0; for (const [a, u, w] of [[[1, 0, 0], [0, 1, 0], [0, 0, 1]], [[0, 1, 0], [0, 0, 1], [1, 0, 0]], [[0, 0, 1], [1, 0, 0], [0, 1, 0]]]) {
    if ((F[I(i + a[0], j + a[1], k + a[2])] < 0) === f) continue;
    const g = (p, q) => vid[I(i - p * u[0] - q * w[0], j - p * u[1] - q * w[1], k - p * u[2] - q * w[2])], A = g(0, 0), C = g(1, 0), D = g(1, 1), E = g(0, 1);
    f ? tri.push(A, C, D, A, D, E) : tri.push(A, D, C, A, E, D);
  }
}
// ---------- Normales, peau, couleurs ----------
const nV = pos.length, oP = new Int16Array(nV * 3), oN = new Int8Array(nV * 3), oC = new Uint8Array(nV * 3), oI = new Uint8Array(nV * 4), oW = new Uint8Array(nV * 4), S = 10000;
const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * Math.min(1, Math.max(0, t)));
pos.forEach((p, i) => {
  actifs = prims.filter(q => Math.hypot(p[0] - q.c[0], p[1] - q.c[1], p[2] - q.c[2]) - q.R < .2); const e = .004, [x, y, z] = p;
  let n = [sdf(x + e, y, z) - sdf(x - e, y, z), sdf(x, y + e, z) - sdf(x, y - e, z), sdf(x, y, z + e) - sdf(x, y, z - e)]; const l = Math.hypot(...n) || 1; n = n.map(v => v / l);
  let ao = 0; for (const [h, w] of [[.012, 1], [.03, .8], [.07, .5], [.13, .3]]) ao += w * Math.max(0, h - sdf(x + n[0] * h, y + n[1] * h, z + n[2] * h)) / h; ao = Math.max(.08, 1 - ao * .75);
  const w = new Map(); let main = null, md = 9; for (const q of actifs) { const d = dp(q, x, y, z); if (d < md) { md = d; main = q; } const v = Math.exp(-Math.max(0, d) / .02); if (v > .01) w.set(q.bone, Math.max(w.get(q.bone) || 0, v)); }
  const t = [...w].sort((a, b) => b[1] - a[1]).slice(0, 4), sum = t.reduce((a, b) => a + b[1], 0); let rest = 255; t.forEach(([b, v], k) => { const q = k === t.length - 1 ? rest : Math.min(rest, Math.round(v / sum * 255)); rest -= q; oI[i * 4 + k] = b; oW[i * 4 + k] = q; });
  let c = [168, 158, 152]; if (main.tag === 1) c = mix(c, [205, 194, 178], .55);
  const loin = y < 1.4 && Math.abs(x) > .3 ? (1.45 - y) / .55 : y < .5 && Math.abs(x) < .3 ? (.5 - y) / .5 : 0; c = mix(c, [44, 34, 38], loin * .85); if (main.tag === 4) c = [16, 12, 13];
  const visage = Math.hypot(x, (y - 2.42) * .7, z - .2); if (y > 2.2) c = mix(c, [112, 26, 28], (.19 - visage) / .07); if (y > 2 && y <= 2.25 && Math.abs(x) < .09) c = mix(c, [120, 48, 46], (y - 2.02) * 2.2);
  const cc = ((x / .112) ** 2 + ((y - 2.43) / .185) ** 2 + ((z - .23) / .155) ** 2); if (y > 2.2 && Math.abs(x) < .125 && cc < 1.12) c = [96, 12, 16];
  for (let a = 0; a < 3; a++) { oP[i * 3 + a] = Math.round(p[a] * S); oN[i * 3 + a] = Math.round(n[a] * 127); oC[i * 3 + a] = Math.round(c[a] * ao); }
});
if (nV > 65535) throw Error('trop de points ' + nV);
const b64 = a => Buffer.from(a.buffer, a.byteOffset, a.byteLength).toString('base64');
fs.writeFileSync(path.join(__dirname, 'monstre-data.js'), `// Fichier produit par outils/sculpte.js, ne pas modifier à la main\nconst CORPS = ${JSON.stringify({ os: B.map(b => [b.n, b.p, b.x]), p: b64(oP), n: b64(oN), c: b64(oC), i: b64(oI), w: b64(oW), t: b64(new Uint16Array(tri)) })};\n`);
console.log('points', nV, 'triangles', tri.length / 3, 'os', B.length);
