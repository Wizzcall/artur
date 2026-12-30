// Sculpte le corps de Zip et l'enregistre dans monstre-data.js
// Lancer : node atelier/sculpte.js
const fs = require('fs'), path = require('path');
const RES = +process.env.RES || .0122;
// ---------- Squelette : nom, parent, position ----------
const B = [], id = {}; const os = (n, p, x, y, z) => { id[n] = B.length; B.push({ n, p: p ? id[p] : -1, x: [x, y, z] }); };
os('bassin', null, 0, 1.25, 0); os('dos1', 'bassin', 0, 1.42, -.015); os('dos2', 'dos1', 0, 1.64, -.035); os('torse', 'dos2', 0, 1.86, -.035);
os('cou1', 'torse', 0, 2.08, .02); os('cou2', 'cou1', 0, 2.2, .075); os('tete', 'cou2', 0, 2.32, .13); os('machoire', 'tete', 0, 2.345, .13);
for (const [c, s] of [['G', 1], ['D', -1]]) {
  os('cuisse' + c, 'bassin', s * .105, 1.2, .0); os('tibia' + c, 'cuisse' + c, s * .125, .66, .05); os('pied' + c, 'tibia' + c, s * .125, .1, -.03); os('orteil' + c, 'pied' + c, s * .13, .03, .1);
  os('clav' + c, 'torse', s * .06, 1.99, .02); os('bras' + c, 'clav' + c, s * .205, 1.98, -.03); os('avant' + c, 'bras' + c, s * .4, 1.45, -.06); os('main' + c, 'avant' + c, s * .56, .92, .02);
  for (let f = 0; f < 4; f++) { const z = .062 - f * .037, x = s * (.585 + (f === 1 || f === 2 ? .012 : 0)), l = [.115, .15, .145, .11][f]; os(`d${f}a` + c, 'main' + c, x, .8, z); os(`d${f}b` + c, `d${f}a` + c, x + s * .018, .8 - l, z + .004); os(`d${f}c` + c, `d${f}b` + c, x + s * .012, .8 - l * 1.95, z + .02); }
  os('pouceA' + c, 'main' + c, s * .54, .875, .07); os('pouceB' + c, 'pouceA' + c, s * .535, .79, .125);
  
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
cap('dos1', [0, 1.36, .045], [0, 1.56, .05], .15, .165, .08); cap('dos2', [0, 1.6, .03], [0, 1.82, .01], .165, .15, .08); cap('bassin', [-.05, 1.26, 0], [.05, 1.26, 0], .125, .125, .08); cap('torse', [-.07, 1.88, -.01], [.07, 1.88, -.01], .115, .115, .07);
// colonne vertébrale saillante
for (let i = 0; i < 22; i++) { const y = 1.2 + i * .042, bn = y < 1.4 ? 'bassin' : y < 1.62 ? 'dos1' : y < 1.84 ? 'dos2' : 'torse', z = y < 1.5 ? -.075 : y < 1.75 ? -.075 - (y - 1.5) * .15 : -.118 + Math.max(0, y - 1.92) * .5; cap(bn, [0, y, z], [0, y - .008, z - .024], .0165, .009, .012, 1); }
// côtes : arcs autour du thorax
for (let r = 1; r < 7; r++) for (const s of [1]) { const y0 = 1.97 - r * .043, w = .158 + Math.sin((r + 1) / 9 * Math.PI) * .02, n = 9; let pr = null; for (let i = 0; i <= n; i++) { const t = i / n, a = Math.PI * (.93 - t * (.84 - r * .035)), q = [s * Math.sin(a) * w, y0 - t * (.075 + r * .008) + (t > .8 ? (t - .8) * .1 : 0), Math.cos(a) * .15 + .02]; if (pr) cap(r < 6 ? 'torse' : 'dos2', pr, q, .0125, .0125, .011, 1); pr = q; } }
// cou long et tendons
cap('cou1', [0, 1.98, -.015], P('cou2'), .06, .043, .05); cap('cou2', P('cou2'), P('tete'), .043, .055, .04);
for (const s of [-1, 1]) { cap('cou1', [s * .03, 1.99, .045], [s * .036, 2.2, .1], .011, .011, .014, 1); cap('cou1', [s * .05, 1.99, -.01], [s * .045, 2.22, .05], .013, .011, .014, 1); }
for (let i = 0; i < 6; i++) cap(i < 3 ? 'cou1' : 'cou2', [0, 2.02 + i * .042, -.05 + i * .022], [0, 2.02 + i * .042, -.075 + i * .02], .014, .009, .012, 1);
// Tête de mascotte : grosse, ronde, museau court, longues pointes vers l'arrière
cap('tete', [-.035, 2.475, .05], [.035, 2.475, .05], .158, .158, .06, 2); cap('tete', [0, 2.4, .15], [0, 2.392, .245], .088, .07, .05, 2); boule('tete', [0, 2.428, .322], .021, .008, 5);
for (const s of [-1, 1]) {
  cap('tete', [s * .06, 2.385, .19], [s * .12, 2.41, .08], .052, .05, .045, 2); cap('tete', [s * .02, 2.545, .2], [s * .125, 2.555, .135], .024, .026, .03, 2);
  cap('tete', [s * .1, 2.59, .06], [s * .15, 2.715, .035], .05, .012, .03, 2);
  cap('machoire', [s * .118, 2.34, .09], [s * .078, 2.29, .21], .026, .024, .03, 2); cap('machoire', [s * .078, 2.29, .21], [s * .012, 2.278, .285], .025, .022, .03, 2);
}
cap('machoire', [0, 2.292, .12], [0, 2.276, .25], .045, .026, .05, 2);
const pointe = (bn, a, m, b, r0, r1, k = .05) => { let q = null, n = 7; for (let i = 0; i <= n; i++) { const t = i / n, c = a.map((v, x) => (1 - t) ** 2 * v + 2 * t * (1 - t) * m[x] + t * t * b[x]), R = r0 * (1 - t) ** .8 + .004; if (q) cap(bn, q[0], c, q[1], R, i < 3 ? k : .02, 8); q = [c, R]; } };
pointe('tete', [0, 2.55, -.03], [0, 2.68, -.26], [0, 2.52, -.5], .115); pointe('tete', [0, 2.4, -.04], [0, 2.36, -.27], [0, 2.17, -.39], .1);
for (const s of [-1, 1]) { pointe('tete', [s * .08, 2.5, -.03], [s * .19, 2.56, -.26], [s * .24, 2.36, -.46], .1); pointe('tete', [s * .09, 2.41, 0], [s * .2, 2.36, -.18], [s * .23, 2.17, -.29], .078); }
pointe('torse', [0, 1.95, -.08], [0, 1.99, -.26], [0, 1.84, -.4], .062); pointe('dos2', [0, 1.72, -.07], [0, 1.74, -.24], [0, 1.6, -.34], .055);
const creux = [-1, 1].map(s => ({ c: [s * .071, 2.468, .2], r: [.064, .066, .07] })).concat([-1, 1].map(s => ({ c: [s * .13, 2.65, .085], r: [.024, .05, .034] })), [{ c: [0, 2.325, .2], r: [.115, .02, .14] }]);
// membres
for (const [c, s] of [['G', 1], ['D', -1]]) {
  const h = P('cuisse' + c), kn = P('tibia' + c), an = P('pied' + c), to = P('orteil' + c), sh = P('bras' + c), el = P('avant' + c), wr = P('main' + c);
  cap('cuisse' + c, h, V(h, kn, .45), .095, .078, .04); cap('cuisse' + c, V(h, kn, .4), kn, .076, .056, .04); cap('cuisse' + c, add(V(h, kn, .12), 0, 0, .035), add(V(h, kn, .8), 0, 0, .018), .034, .02, .02, 1);
  boule('tibia' + c, add(kn, 0, 0, .012), .043, .02, 1); cap('tibia' + c, kn, an, .054, .04, .03); cap('tibia' + c, add(V(kn, an, .1), 0, 0, -.03), add(V(kn, an, .5), 0, 0, -.022), .036, .016, .03); cap('tibia' + c, add(kn, 0, 0, .028), add(an, 0, .04, .026), .012, .011, .014, 1);
  cap('pied' + c, an, add(an, 0, -.05, -.03), .032, .03, .02); cap('pied' + c, an, to, .03, .024, .025);
  for (let f = -2; f <= 2; f++) { const a = add(to, f * .017, 0, .0), b = add(a, f * .009, -.004, .075 - Math.abs(f) * .008); cap('orteil' + c, a, b, .0145, .0115, .009, 3); cap('orteil' + c, b, add(b, 0, -.012, .035), .0095, .004, .004, 4); }
  cap('pied' + c, add(an, 0, .0, -.01), add(an, 0, -.04, -.03), .072, .07, .02, 7); cap('pied' + c, add(an, 0, -.045, -.03), add(to, 0, .02, -.02), .068, .07, .03, 7); cap('orteil' + c, add(to, 0, .02, -.02), add(to, 0, .022, .07), .07, .068, .03, 7);
  // épaule, bras interminables
  cap('clav' + c, [s * .02, 1.985, .055], add(sh, 0, .015, .02), .015, .017, .014, 1); cap('clav' + c, [s * .05, 1.96, -.085], [s * .13, 1.8, -.1], .03, .016, .02, 1); cap('clav' + c, [s * .08, 1.95, -.02], sh, .05, .044, .05);
  boule('bras' + c, sh, .055, .035); cap('bras' + c, sh, el, .056, .042, .035); cap('bras' + c, V(sh, el, .2), V(sh, el, .65), .046, .032, .03); cap('bras' + c, add(V(sh, el, .15), 0, 0, .03), add(V(sh, el, .95), 0, 0, .012), .014, .012, .014, 1);
  boule('avant' + c, add(el, 0, 0, -.01), .037, .02, 1); cap('avant' + c, el, V(el, wr, .4), .042, .042, .03); cap('avant' + c, V(el, wr, .4), wr, .04, .031, .03); for (const q of [-.014, .014]) cap('avant' + c, add(V(el, wr, .3), 0, 0, q), add(wr, 0, 0, q), .011, .009, .01, 1);
  // mains
  for (let q = 0; q < 9; q++) { const a = q / 9 * Math.PI * 2; boule('main' + c, add(wr, Math.cos(a) * .04, .035, Math.sin(a) * .04), .022, .008, 6); } cap('main' + c, wr, add(wr, s * .02, -.09, .01), .042, .046, .02, 6);
  for (let f = 0; f < 4; f++) { const a = P(`d${f}a` + c), b = P(`d${f}b` + c), e = P(`d${f}c` + c); cap('main' + c, wr, a, .02, .0155, .013, 3); boule(`d${f}a` + c, a, .022, .008, 6); cap(`d${f}a` + c, a, b, .021, .019, .008, 6); boule(`d${f}b` + c, b, .02, .007, 6); cap(`d${f}b` + c, b, e, .0185, .0165, .008, 6); cap(`d${f}c` + c, e, add(e, 0, -.085, .03), .011, .003, .005, 4); }
  { const a = P('pouceA' + c), b = P('pouceB' + c); cap('main' + c, wr, a, .02, .017, .012, 3); cap('pouceA' + c, a, b, .0145, .0125, .01, 3); cap('pouceB' + c, b, add(b, 0, -.075, .045), .0115, .003, .005, 4); }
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
const mn = [-.72, -.02, -.54], mx = [.72, 2.74, .5], N = mn.map((a, i) => Math.ceil((mx[i] - a) / RES) + 1), F = new Float32Array(N[0] * N[1] * N[2]).fill(1), I = (i, j, k) => i + N[0] * (j + N[1] * k), BL = 10;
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
  // pelage nuit, museau pelé, ventre à vif, pieds usés jusqu'à la chair
  const plaie = Math.hypot((x - .16) * .9, (y - 1.77) * .75, (z - .06) * .7);
  const dos = Math.min(1, Math.max(0, .5 - n[2] * .8)), bleu = [16, 48, 146], chair = [148, 122, 102]; let c = mix(chair, bleu, y > 1.2 ? Math.max(dos * 2 - .3, (Math.abs(x) - .1) * 14) : 1); if (main.tag === 1) c = mix(c, [186, 164, 142], .5);
  if (Math.abs(x) > .2 && y < 2.05 && main.tag !== 8) c = y > 1.5 ? bleu : mix(bleu, chair, (1.5 - y) / .05);
  if (y > 2.08 && main.tag !== 8) { const mu = Math.hypot(x * .82, (y - 2.375) * 1.15) < .108 && z > .1; c = mu || (y < 2.33 && z > .02) ? chair : bleu; const o = Math.hypot((Math.abs(x) - .13) * 1.4, (y - 2.65) * .8); if (y > 2.58 && n[2] > .45 && o < .045) c = [150, 92, 84];
    const L = 2.327 + (Math.abs(x) / .12) ** 2 * .035, f = Math.abs(y - L); if (z > .03 && f < .016) c = mix(c, [74, 6, 9], (.016 - f) / .008); if (z > .02) { const ax = Math.abs(x), N = Math.sin(x * 95) * .5 + Math.sin(x * 211 + y * 9) * .3; if (ax > .025 && ax < .125 && y < 2.44 && y > 2.27 + N * .05) c = mix(c, [12, 4, 5], Math.max(0, .55 + N * .9)); if (y < 2.4) c = mix(c, [70, 8, 9], Math.max(0, .75 - Math.abs(y - L) / .055 + N * .25)); }
    if (y < 2.345 && Math.abs(n[1]) > .45 && z > .06 && Math.abs(x) < .12) c = [92, 12, 18]; }
  if (main.tag === 8) c = bleu;
  if (y > 1.4 && y < 2.05 && plaie < .16) c = main.tag === 1 ? [208, 190, 158] : mix(c, [104, 12, 16], (.16 - plaie) / .03); if (main.tag === 6) c = mix([222, 214, 198], [84, 16, 14], Math.max(0, (.8 - y) * 3)); if (main.tag === 7) c = y < .034 ? [188, 182, 168] : Math.abs(z - .04) < .024 ? [200, 194, 180] : [158, 16, 18]; if (main.tag === 4) c = [22, 17, 16]; if (main.tag === 5) c = [14, 9, 10];
  for (const q of creux.slice(0, 2)) { const D = Math.hypot(x - q.c[0], y - q.c[1], (z - q.c[2]) * .8); if (D < .09) c = mix(c, [44, 8, 14], (.09 - D) / .022); }
  for (let a = 0; a < 3; a++) { oP[i * 3 + a] = Math.round(p[a] * S); oN[i * 3 + a] = Math.round(n[a] * 127); oC[i * 3 + a] = Math.round(c[a] * ao); }
});
if (nV > 65535) throw Error('trop de points ' + nV);
const b64 = a => Buffer.from(a.buffer, a.byteOffset, a.byteLength).toString('base64');
fs.writeFileSync(path.join(__dirname, '../monstre-data.js'), `// Fichier produit par atelier/sculpte.js, ne pas modifier à la main\nconst CORPS = ${JSON.stringify({ os: B.map(b => [b.n, b.p, b.x]), p: b64(oP), n: b64(oN), c: b64(oC), i: b64(oI), w: b64(oW), t: b64(new Uint16Array(tri)) })};\n`);
console.log('points', nV, 'triangles', tri.length / 3, 'os', B.length);
