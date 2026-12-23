// Moteur du match : ballon physique, 7 contre 7, gardiens, caméras. L'équipe 0 attaque vers z = 0, l'équipe 1 vers z = L.
window.makeMatch = (THREE, scene, cam, stade, ui) => {
  const R = Math.random, clamp = (v, a, b) => Math.min(b, Math.max(a, v)), hyp = Math.hypot, G9 = 9.8, BR = .19, lerp = (a, b, t) => a + (b - a) * t;
  const SK = ['#f0c6a0', '#dba876', '#a56b45', '#6b452d', '#f3d0b0', '#8a5636'], HC = ['#1b1512', '#3a2417', '#6d4425', '#c79a52', '#1b1512', '#8c3f1e'], ST = ['court', 'degrade', 'afro', 'meche', 'long', 'rase', 'crete', 'court'];
  const NAMES = [['Moreau', 'Diallo', 'Ferrand', 'Costa', 'Benali', 'Leroy', ''], ['Vidal', 'Keller', 'Marsh', 'Okoye', 'Rossi', 'Santos', 'Novak']], NUM = [1, 4, 5, 6, 8, 9, 10];
  // Avancée depuis son propre but (0 à 1) et couloir
  const HOME = [[.02, 0], [.2, -9], [.2, 9], [.42, -15], [.42, 13], [.68, 7], [.62, -4]];
  const P = [], B = { x: 0, y: BR, z: 45, vx: 0, vy: 0, vz: 0, ax: 0, az: 0, owner: null, last: null, prev: null, free: 0, sq: 0, mesh: null };
  let M = null, look0 = { skin: SK[2], hair: HC[0], style: 'degrade', boot: '#f2f2f0' };
  for (let t = 0; t < 2; t++) for (let i = 0; i < 7; i++) { const l = { skin: SK[(i * 5 + t * 3) % 6], hair: HC[(i * 5 + t * 2) % 6], style: ST[(i * 3 + t * 5) % 8], boot: ['#f2f2f0', '#22252b', '#e4572e', '#3fae6a'][(i + t) % 4], beard: (i + t) % 3 == 0, mood: t ? 5 : 0 }; P.push({ t, i, gk: i == 0, look: l, x: 0, z: 0, vx: 0, vz: 0, yaw: 0, ph: R() * 6, down: 0, kick: 0, slide: 0, no: 0, think: 0, lunge: 0, dive: 0, side: 0, react: 0, joy: 0, m: null }); }
  const me = P[6], foes = P.filter(p => p.t), mates = P.filter(p => !p.t && p != me);
  const GKKIT = [{ p: 'uni', c: '#e08a1e', a: '#1b1c22', sh: '#1b1c22', so: '#e08a1e', n: '#1b1c22' }, { p: 'uni', c: '#3aa66a', a: '#12241a', sh: '#12241a', so: '#3aa66a', n: '#ffffff' }];
  function dress(A, K, myName) { P.forEach(p => { const k = p.gk ? GKKIT[p.t] : p.t ? K : A, l = p == me ? look0 : p.look, n = p == me ? myName : NAMES[p.t][p.i]; if (p.m) p.m.dress(k, l, NUM[p.i], n, p.gk); else { p.m = makeBloc(THREE, k, l, NUM[p.i], n, p.gk); scene.add(p.m.root); } }); }
  // Ballon : panneaux noirs et blancs, ombre, poussière d'herbe
  { const c = document.createElement('canvas'); c.width = 512; c.height = 256; const x = c.getContext('2d'); x.fillStyle = '#f7f7f4'; x.fillRect(0, 0, 512, 256); const ico = new THREE.IcosahedronGeometry(1, 0).attributes.position, V = []; for (let i = 0; i < ico.count; i++) { const v = new THREE.Vector3().fromBufferAttribute(ico, i); if (!V.some(q => q.distanceTo(v) < .01)) V.push(v); }
    const im = x.getImageData(0, 0, 512, 256); for (let j = 0; j < 256; j++) for (let i = 0; i < 512; i++) { const a = i / 512 * Math.PI * 2, b = j / 256 * Math.PI, v = new THREE.Vector3(-Math.cos(a) * Math.sin(b), Math.cos(b), Math.sin(a) * Math.sin(b)); let d = V.map(q => q.dot(v)).sort((a, b) => b - a), k = d[0] > .935 ? 28 : d[0] - d[1] < .022 ? 176 : 247; const o = (j * 512 + i) * 4; im.data[o] = im.data[o + 1] = im.data[o + 2] = k; } x.putImageData(im, 0, 0);
    const t = new THREE.CanvasTexture(c); t.encoding = THREE.sRGBEncoding; B.mesh = new THREE.Mesh(new THREE.SphereGeometry(BR, 28, 20), new THREE.MeshLambertMaterial({ map: t })); B.mesh.castShadow = true; B.holder = new THREE.Group(); B.holder.add(B.mesh); scene.add(B.holder); }
  const flat = (geo, o) => { const m = new THREE.Mesh(geo, new THREE.MeshBasicMaterial({ transparent: true, depthWrite: false, ...o })); m.rotation.x = -Math.PI / 2; m.renderOrder = 2; scene.add(m); return m; };
  const blob = flat(new THREE.CircleGeometry(.22, 20), { color: '#000', opacity: .3 }), land = flat(new THREE.RingGeometry(.5, .62, 32), { color: '#fff', opacity: .8 }), mark = flat(new THREE.RingGeometry(.52, .6, 32), { color: '#fff', opacity: .55 });
  const bits = new THREE.BufferGeometry(), BN = 60, bp = new Float32Array(BN * 3).fill(-9), bv = []; for (let i = 0; i < BN; i++) bv.push([0, 0, 0]); bits.setAttribute('position', new THREE.BufferAttribute(bp, 3)); const bm = new THREE.Points(bits, new THREE.PointsMaterial({ color: '#6f9c45', size: .07 })); bm.frustumCulled = false; scene.add(bm); let bi = 0;
  const puff = (x, z, n, f) => { for (let i = 0; i < n; i++) { bp.set([x, .05, z], bi * 3); bv[bi] = [(R() - .5) * f, 1 + R() * f * .5, (R() - .5) * f]; bi = (bi + 1) % BN; } };
  // Sons synthétisés
  let ac = null, mute = false, hum = null; const snd = (f, d, v, type) => { if (!ac || mute) return; const t = ac.currentTime, g = ac.createGain(); g.gain.setValueAtTime(Math.min(.6, v), t); g.gain.exponentialRampToValueAtTime(.001, t + d); g.connect(ac.destination); const o = ac.createOscillator(); o.type = type || 'sine'; o.frequency.setValueAtTime(f, t); if (!type) o.frequency.exponentialRampToValueAtTime(f * .45, t + d); o.connect(g); o.start(); o.stop(t + d); };
  function audio() { if (ac) return; try { ac = new AudioContext(); const b = ac.createBuffer(1, ac.sampleRate * 3, ac.sampleRate), d = b.getChannelData(0); let l = 0; for (let i = 0; i < d.length; i++) { l = l * .97 + (R() - .5) * .16; d[i] = l; } const s = ac.createBufferSource(); s.buffer = b; s.loop = true; const f = ac.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = 620; f.Q.value = .5; hum = ac.createGain(); hum.gain.value = 0; s.connect(f); f.connect(hum); hum.connect(ac.destination); s.start(); } catch (e) { ac = null; } }
  const cheer = v => { if (hum && !mute) { const t = ac.currentTime; hum.gain.cancelScheduledValues(t); hum.gain.setValueAtTime(hum.gain.value, t); hum.gain.linearRampToValueAtTime(v, t + .25); hum.gain.linearRampToValueAtTime(.12, t + 3.5); } }, whistle = () => { snd(2350, .22, .06, 'triangle'); setTimeout(() => snd(2350, .4, .06, 'triangle'), 260); };

  // ---------------------------------------------------------------- Outils
  const dst = (a, b) => hyp(a.x - b.x, a.z - b.z), att = p => p.t ? L : 0, own = p => p.t ? 0 : L, out = p => p.t ? -1 : 1; // out : sens « vers son propre but » en z
  const face = (p, x, z) => p.yaw = Math.atan2(x - p.x, z - p.z), put = (p, x, z, tx = 0, tz = att(p)) => { Object.assign(p, { x, z, vx: 0, vz: 0, down: 0, slide: 0, kick: 0, lunge: 0, dive: 0, react: 0, no: 0, joy: 0, beat: 0, think: R() * .4 }); face(p, tx, tz); };
  const near = (o, l) => l.reduce((a, b) => dst(o, a) < dst(o, b) ? a : b);
  const give = p => { if (B.owner == p) return; touch(p); B.owner = p; B.ax = B.az = 0; p.think = .25 + R() * .3; if (p == me) ui.got && ui.got(); };
  const touch = p => { if (B.last != p) { B.prev = B.last; B.last = p; } };
  function kick(p, vx, vy, vz, curve = 0) { touch(p); B.owner = null; Object.assign(B, { vx, vy, vz, free: 0 }); const v = hyp(vx, vz) || 1; B.ax = -vz / v * curve; B.az = vx / v * curve; p.no = .4; p.kick = .32; B.y = Math.max(B.y, BR + .02); snd(150, .09, .12 + v * .012); puff(B.x, B.z, 5, 1.5); }
  function passTo(p, q, loft) { let t = .6, x, z; const u = q == me ? .55 : .9; for (let i = 0; i < 8; i++) { x = clamp(q.x + q.vx * t * u, -HW + 1, HW - 1); z = clamp(q.z + q.vz * t * u, 1, L - 1); const d = hyp(x - B.x, z - B.z); t = loft ? clamp(d / 17, .7, 1.7) : d / clamp(6 + d * .75, 9, 21); }
    const d = hyp(x - B.x, z - B.z), k = loft ? 1.04 : 1 + .3 * t; kick(p, (x - B.x) / t * k, loft ? G9 * t / 2 : .5, (z - B.z) / t * k); B.to = q; if (!p.t) ui.passed && ui.passed(p, q); return d; }
  // Couloir libre entre le ballon et q ?
  const lane = (q, l) => { let m = 9; const dx = q.x - B.x, dz = q.z - B.z, d = hyp(dx, dz) || 1; for (const o of l) { const s = ((o.x - B.x) * dx + (o.z - B.z) * dz) / d; if (s > .5 && s < d) m = Math.min(m, Math.abs((o.x - B.x) * dz - (o.z - B.z) * dx) / d); } return m; };
  function shootAt(p, x, y, v) { const g = att(p), d = hyp(x - B.x, g - B.z), t = d / v; kick(p, (x - B.x) / t * 1.02, (y - B.y + G9 / 2 * t * t) / t, (g - B.z) / t * 1.02); B.shot = p; if (!p.t) ui.shot && ui.shot(p); }
  function fall(p, x, z, t = 1.7) { if (p.down > 0) return; p.down = p.dt = t; p.spin = [R() * 2 - 1, R() * 2 - 1, R() < .5 ? -1 : 1]; p.vx = x; p.vz = z; snd(90, .16, .3); puff(p.x, p.z, 10, 2.5); if (B.owner == p) { B.owner = null; B.free = 0; } }

  // ---------------------------------------------------------------- Mise en place
  function formation(bz) { P.forEach(p => { const [u, x] = HOME[p.i], b = p.t ? bz / L : 1 - bz / L, g = p.gk ? .012 : clamp(b + (u - .45) * .62, .05, .93); put(p, x, p.t ? g * L : L - g * L, 0, bz); }); }
  function ballAt(x, z) { Object.assign(B, { x, z, y: BR, vx: 0, vy: 0, vz: 0, ax: 0, az: 0, owner: null, last: null, prev: null, free: 0, shot: null, to: null, inn: 0 }); if (M) M.gone = null; }
  function moment(def) { // une situation décisive
    const s = def.side ? (R() < .5 ? -1 : 1) : 1; formation(def.me[1] - (def.back ? 0 : 6)); const D = def.d || [], F = foes.filter(p => !p.gk), A = mates.filter(p => !p.gk);
    F.forEach((p, i) => D[i] ? put(p, D[i][0] * s, D[i][1], def.me[0] * s, def.me[1]) : put(p, HOME[p.i][1] * s, Math.min(L - 8, def.me[1] + 9 + i * 3), 0, def.me[1]));
    A.forEach((p, i) => (def.m || [])[i] ? put(p, def.m[i][0] * s, def.m[i][1]) : put(p, HOME[p.i][1] * s, Math.min(L - 6, def.me[1] + 8 + i * 3)));
    put(me, def.me[0] * s, def.me[1]); Object.assign(M, { def, s, t: 0, done: 0, hold: null, still: !!def.still, lost: 0, won: 0, crossed: 0, call: 0, live: def.still ? 0 : 1 });
    M.yaw = Math.atan2(me.x - (def.face ? def.face[0] * s : 0), me.z - (def.face ? def.face[1] : 0)); M.pitch = -.12; me.yaw = M.yaw + Math.PI; M.charge = -1; M.swing = 0; M.dodge = M.cool = M.slow = M.buf = 0; M.guess = R() < .5 ? -1 : 1;
    if (def.start == 'foe') { const p = F[0]; ballAt(p.x, p.z + 1); give(p); } else if (def.start == 'mate' || def.start == 'cross') { const p = A[0]; ballAt(p.x, p.z - .6); give(p); M.hold = def.start == 'cross' ? p : null; } else { ballAt(me.x - Math.sin(M.yaw) * .8, me.z - Math.cos(M.yaw) * .8); give(me); }
    if (def.wall) { const dx = -me.x, dz = -me.z, l = hyp(dx, dz); F.slice(0, 4).forEach((p, i) => { put(p, me.x + dx / l * 9.15 + (i - 1.5) * .62, me.z + dz / l * 9.15, me.x, me.z); p.wall = 1; }); } else F.forEach(p => p.wall = 0); camSnap = 1;
  }
  function restart(team, x, z, why) { formation(clamp(z, 14, L - 14)); foes.forEach(p => p.wall = 0); ballAt(x, z); const l = P.filter(p => p.t == team && (why == 'goal' ? p.gk : !p.gk)), k = why == 'kick' ? P[team * 7 + 5] : near(B, l); put(k, x - (x > 25 ? -.6 : x < -25 ? .6 : 0), z + out(k) * .7); give(k); k.no = 0; P.forEach(p => { if (p.t != team && dst(p, B) < 7 && !p.gk) { const d = dst(p, B) || 1; p.x += (p.x - B.x) / d * (7 - d); p.z = clamp(p.z + (p.t ? -1 : 1) * 5, 3, L - 3); } }); M.wait = .9; M.yaw = k == me ? me.yaw - Math.PI : M.yaw; if (why == 'kick') M.yaw = 0; if (k != me) me.yaw = M.yaw + Math.PI; camSnap = 1; }

  // ---------------------------------------------------------------- Intelligence des joueurs
  function go(p, tx, tz, sp, dt) { const dx = tx - p.x, dz = tz - p.z, d = hyp(dx, dz), s = Math.min(sp, d * 3), k = Math.min(1, dt * 7); p.vx += ((d ? dx / d * s : 0) - p.vx) * k; p.vz += ((d ? dz / d * s : 0) - p.vz) * k; }
  function keeper(p, dt) {
    const s = -out(p) * -1, gz = own(p), sign = p.t ? 1 : -1, h = p.t ? .5 + M.lvl * .12 : .75; // sign : vers le terrain
    if (B.owner == p) { p.vx = p.vz = 0; face(p, 0, att(p)); if ((p.think -= dt) < 0 && M.mode == 'full') { const q = near(p, P.filter(o => o.t == p.t && !o.gk && o != p)); passTo(p, q, 1); } return; }
    const toward = -sign * B.vz; if (!B.owner && toward > 6) {
      const kz = p.z, t = (kz - B.z) / B.vz; if (t > 0 && t < 1.5) { const x = B.x + B.vx * t + B.ax * t * t / 2; if (Math.abs(x) < GW + .7) { p.react += dt; if (p.react > (M.def && M.def.pen ? .1 : .36 - h * .1)) { let g = x - p.x; if (M.def && M.def.pen && p.t && Math.sign(g) != M.guess && Math.abs(g) > .6) g = M.guess * 1.5; p.vx = clamp(g / Math.max(t, .08), -3.8 - h, 3.8 + h); p.vz = 0; if (!p.dive && Math.abs(g) > .75 && t < .5) { p.dive = .001; p.side = Math.sign(g); } } else p.vx *= .8; face(p, B.x, B.z); return; } }
    } else p.react = 0;
    if (p.dive) { p.vx *= .92; return; }
    const o = B.owner, d = dst(p, B); if (o && o.t != p.t && d < 9 && Math.abs(B.x) < 14) { go(p, lerp(0, B.x, .75), gz + sign * clamp(Math.abs(B.z - gz) - 2.6, .8, 4.2), 4.2, dt); if (d < 1.15 && p.no <= 0) { p.no = 1.2; if (!(o == me && M.dodge > 0) && R() < .75) { if (o == me) fall(o, o.vx, o.vz); B.owner = null; save(p); } else p.dive = .001, p.side = Math.sign(B.x - p.x) || 1; } }
    else if (!o && d < 6 && hyp(B.vx, B.vz) < 9 && Math.abs(B.z - gz) < 8) { go(p, B.x, B.z, 5.6, dt); if (d < .9 && B.y < 2) { give(p); M.keeperHas && M.keeperHas(p); } }
    else { const a = Math.atan2(B.x, Math.max(2, Math.abs(B.z - gz))); go(p, clamp(Math.sin(a) * 2.2, -2.6, 2.6), gz + sign * (Math.abs(B.z - gz) > 30 ? 4 : 1), 3.4, dt); }
    face(p, B.x, B.z);
  }
  function save(p) { touch(p); const v = hyp(B.vx, B.vz); snd(120, .12, .35); if (v < 15 && R() < .6 || v < 3) { give(p); ui.saved && ui.saved(p, true); } else { const s = p.t ? 1 : -1; Object.assign(B, { owner: null, vx: (p.side || (R() < .5 ? -1 : 1)) * (2 + R() * 5), vy: 2.5 + R() * 2.5, vz: s * (3 + R() * 6), ax: 0, az: 0, shot: null }); p.no = .5; ui.saved && ui.saved(p, false); } }
  function carrier(p, dt) { // porteur du ballon
    const g = att(p), foe = P.filter(o => o.t != p.t && !o.gk && o.down <= 0), n = near(p, foe), dn = dst(p, n), dg = hyp(p.x, p.z - g), team = P.filter(o => o.t == p.t && o != p && !o.gk && o.down <= 0);
    if (M.hold == p) { p.vx = p.vz = 0; face(p, me.x, me.z); if (M.t > 1) { const def = M.def, t = def.air || 1.5, x = me.x - Math.sin(M.yaw) * .7, z = me.z - Math.cos(M.yaw) * .7, y = 1.05; kick(p, (x - B.x) / t, (y - B.y + G9 / 2 * t * t) / t, (z - B.z) / t); B.to = me; M.hold = null; M.live = 1; } return; }
    let ax = -p.x * .02, az = Math.sign(g - p.z); if (dg < 24) { ax = -p.x / dg; az = (g - p.z) / dg; } for (const o of foe) { const d = dst(p, o); if (d < 5) { const f = (5 - d) * .3; ax += (p.x - o.x) / d * f; az += (p.z - o.z) / d * f * .35; } } if (Math.abs(p.x) > HW - 3) ax -= Math.sign(p.x); const l = hyp(ax, az) || 1; go(p, p.x + ax / l * 5, p.z + az / l * 5, p.t ? 4.7 + M.lvl * .16 : 4.9, dt); if (hyp(p.vx, p.vz) > .5) p.yaw = Math.atan2(p.vx, p.vz);
    if ((p.think -= dt) > 0) return; p.think = .3 + R() * .3; B.x = p.x + Math.sin(p.yaw) * .8; B.z = p.z + Math.cos(p.yaw) * .8;
    if (!p.t && M.call > 0 && lane(me, foe) > .7) { M.call = 0; return passTo(p, me, dst(p, me) > 22); }
    if (dg < 19 && Math.abs(p.x) < 13 && R() < (dg < 13 ? .8 : M.mode == 'full' ? .15 : .35)) { const e = dg * (M.mode == 'full' ? .15 : p.t ? .08 : .07); return shootAt(p, (R() < .5 ? -1 : 1) * 2.9 + (R() - .5) * e * 2, .3 + R() * 1.5 + (R() - .3) * e, 19 + R() * 6); }
    if (dn < 3.2 && R() < .65 || R() < .1) { const c = team.map(q => [q, lane(q, foe) + (p.t ? 1 : -1) * (q.z - p.z) * .12 + (q == me ? .8 : 0) - Math.max(0, dst(p, q) - 20) * .2]).filter(c => dst(p, c[0]) > 4).sort((a, b) => b[1] - a[1])[0]; if (c && c[1] > .5) passTo(p, c[0], lane(c[0], foe) < 1.1 && dst(p, c[0]) > 12); }
  }
  function player(p, dt, rank) {
    if (p.wall && !M.live) { p.vx = p.vz = 0; return; } const o = B.owner, bx = B.x + B.vx * .35, bz = B.z + B.vz * .35, sp = 5.1 + (p.t ? M.lvl * .15 : .1);
    if (M.still && !M.live) { p.vx = p.vz = 0; face(p, B.x, B.z); return; }
    if (B.to == p && !o) { go(p, B.x + B.vx * .3, B.z + B.vz * .3, 6, dt); }
    else if (!o && rank == 0) go(p, bx, bz, 6, dt);
    else if (o && o.t != p.t && rank == 0) { const lead = .25, ox = o.x + o.vx * lead, oz = o.z + o.vz * lead, d = dst(p, o); if (d > 1) go(p, ox, oz + (own(p) - o.z) * .02, o == me ? sp - .25 : sp, dt); else go(p, p.x, p.z, 1, dt);
      if (d < 1.35 && (p.lunge -= dt) < 0 && !(M.wait > 0)) { p.lunge = .75 + R() * .5; p.kick = .3; if (o == me && M.dodge > 0) { p.beat = 1; fall(p, p.vx * .6, p.vz * .6, 1.5); ui.beat && ui.beat(p); } else if (R() < (o == me ? .36 + M.lvl * .06 : .33)) { p.slide = .5; const v = [p.vx, p.vz]; if (o == me) ui.tackled && ui.tackled(p); fall(o, v[0] * .7 + o.vx * .5, v[1] * .7 + o.vz * .5); B.owner = null; touch(p); Object.assign(B, { vx: (R() - .5) * 6, vy: 1.8, vz: (R() - .5) * 6 }); } } }
    else if (o && o.t != p.t && rank == 1) go(p, lerp(B.x, 0, .3), lerp(B.z, own(p), .28), sp - .5, dt);
    else { const [u, hx] = HOME[p.i], b = p.t ? B.z / L : 1 - B.z / L, mine = (o || B.last || p).t == p.t, g = clamp(b + (u - .45) * .6 + (mine ? .09 : -.07), .06, .95); let x = hx * (mine ? 1.05 : .75) + B.x * .3 + Math.sin(M.time * .5 + p.i * 2) * 2.5, z = p.t ? g * L : L - g * L; if (!p.t && M.def && M.def.m && M.def.run) { const r = M.def.run[mates.indexOf(p) - 1]; if (r) { x = r[0] * M.s; z = r[1]; } }
      if (!mine) { const q = near({ x, z }, P.filter(q => q.t != p.t && !q.gk)); if (dst({ x, z }, q) < 9) { x = lerp(x, q.x, .6); z = lerp(z, q.z + (p.t ? -1.4 : 1.4), .6); } } go(p, clamp(x, -HW + 1, HW - 1), z, dst(p, { x, z }) > 6 ? 5.3 : 3.2, dt); }
    if (hyp(p.vx, p.vz) > .6) p.yaw = Math.atan2(p.vx, p.vz); else face(p, B.x, B.z);
  }

  // ---------------------------------------------------------------- Mon joueur
  const inp = { mx: 0, mz: 0, run: 0 }, can = () => M && !M.done && me.down <= 0 && !(M.wait > 0);
  const aim = () => new THREE.Vector3(0, 0, -1).applyEuler(new THREE.Euler(M.pitch, M.yaw, 0, 'YXZ'));
  function shoot(p, volley) { const S = M.st, v = (13 + p * 17) * (.92 + S.tir / 900), d = aim(), h = hyp(d.x, d.z) || 1, e = (.1 - S.tir / 1300) * (1.3 - S.nrj / 250) * (volley ? 1.4 : 1), a = -clamp(M.swing / .45, -1, 1) * .19 + (R() - .5) * e, c = Math.cos(a), s = Math.sin(a), x = (d.x * c - d.z * s) / h, z = (d.x * s + d.z * c) / h, curve = clamp(M.swing / .45, -1, 1) * 2 * v * .19 / .85; M.live = 1; M.still = false;
    kick(me, x * v, clamp(((d.y + .19) * v * .66 + 1 + p) * (volley ? .6 : 1), .3, 13), z * v, 0); B.ax = -d.z / h * curve; B.az = d.x / h * curve; B.shot = me; M.charge = -1; M.buf = 0; if (Math.abs(curve) > 4) ui.say('Effet !'); ui.shot && ui.shot(me, volley); }
  const act = {
    press() { if (can() && M.charge < 0) { M.charge = 0; M.swing = 0; } }, release() { if (!M || M.charge < 0) return; const p = clamp(M.charge, .22, 1); M.charge = -1; if (!can()) return; if (B.owner == me) shoot(p); else { M.buf = .4; M.bufP = Math.max(p, .55); } },
    pass() { if (!can()) return; if (B.owner != me) { M.call = 1.6; ui.say('Ici !'); return; } const d = aim(), foe = foes.filter(o => !o.gk && o.down <= 0), q = mates.filter(o => !o.gk && o.down <= 0).map(o => { const dd = dst(me, o), c = ((o.x - me.x) * d.x + (o.z - me.z) * d.z) / dd; return [o, c * 2 - dd * .02 + Math.min(1, lane(o, foe)) * .4, c]; }).sort((a, b) => b[1] - a[1])[0]; if (!q) return; M.live = 1; M.still = false; const dd = dst(me, q[0]); passTo(me, q[0], M.def && M.def.lob || dd > 24 || lane(q[0], foe) < .9 && dd > 11); },
    dribble() { if (!can() || B.owner != me || M.cool > 0 || M.still) return; M.dodge = .5 + M.st.dri / 500; M.cool = 1.3; M.dir = Math.abs(inp.mx) > .3 ? Math.sign(inp.mx) : (() => { const o = near(me, foes), r = (o.x - me.x) * Math.cos(M.yaw) - (o.z - me.z) * Math.sin(M.yaw); return r > 0 ? -1 : 1; })(); },
    tackle() { if (!can() || B.owner == me || M.cool > 0) return; M.cool = .95; const o = B.owner, sl = hyp(me.vx, me.vz) > 6; me.slide = sl ? .6 : 0; me.kick = .3; if (sl) puff(me.x, me.z, 12, 2); const d = o ? dst(me, o) : 9; if (o && o.t && !o.gk && d < (sl ? 2.9 : 2.1)) { if (R() < .55 + M.st.def / 260) { fall(o, me.vx * .6, me.vz * .6); B.owner = null; B.vx = B.vz = 0; give(me); ui.won && ui.won(); return; } } if (!o && dst(me, B) < 2) { give(me); return; } M.slow = .7; },
    view() { M.view = M.view == 'tps' ? 'fps' : 'tps'; camSnap = 1; return M.view; }, look(dx, dy) { if (!M || me.down > 0) return; M.yaw -= dx; M.pitch = clamp(M.pitch - dy, -.75, .5); if (M.charge >= 0) M.swing += dx; } };
  function human(dt) {
    M.cool -= dt; M.dodge -= dt; M.slow -= dt; M.call -= dt; const f = [-Math.sin(M.yaw), -Math.cos(M.yaw)], r = [Math.cos(M.yaw), -Math.sin(M.yaw)], mv = hyp(inp.mx, inp.mz);
    const sprint = inp.run && mv > .3 && M.stam > 0; M.stam = clamp(M.stam + (sprint ? -.12 / (.5 + M.st.nrj / 160) : .09) * dt, 0, 1); let sp = (4.1 + M.st.vit / 70) * (sprint ? 1.36 : 1) * (M.charge >= 0 ? .7 : 1) * (M.slow > 0 ? .4 : 1) * (B.owner == me ? .95 : 1); if (M.still || M.wait > 0) sp = 0;
    let wx = (r[0] * inp.mx + f[0] * inp.mz) * sp, wz = (r[1] * inp.mx + f[1] * inp.mz) * sp; if (M.dodge > 0) { const k = 5.2 * Math.min(1, M.dodge * 3); wx += r[0] * M.dir * k; wz += r[1] * M.dir * k; } const k = Math.min(1, dt * 11); me.vx += (wx - me.vx) * k; me.vz += (wz - me.vz) * k;
    if (M.charge >= 0) { M.charge = Math.min(1, M.charge + dt * 1.2); M.swing *= Math.exp(-2.4 * dt); }
    if (M.view == 'fps' || M.still || M.charge >= 0) me.yaw = M.yaw + Math.PI; else if (hyp(me.vx, me.vz) > .7) { let d = Math.atan2(me.vx, me.vz) - me.yaw; d = Math.atan2(Math.sin(d), Math.cos(d)); me.yaw += d * Math.min(1, dt * 12); }
    if (M.buf > 0) { M.buf -= dt; if (!B.owner && hyp(B.x - me.x, B.z - me.z) < 1.75 && B.y < 2.5) { me.high = B.y > 1.5; shoot(M.bufP, true); } }
  }

  // ---------------------------------------------------------------- Ballon
  function bounce() { if (B.y <= BR && B.vy < 0) { B.y = BR; const v = -B.vy; if (v > .7) { B.vy = v * .64; B.vx *= .86; B.vz *= .86; B.sq = Math.min(.35, v * .035); snd(105 + v * 6, .1, v * .035); if (v > 3) puff(B.x, B.z, 6, 1.6); M && (M.bounces = (M.bounces || 0) + 1); } else B.vy = 0; } }
  function post(cx, cz) { const dx = B.x - cx, dz = B.z - cz, d = hyp(dx, dz); if (d < BR + .06 && B.y < GH + .1) { const nx = dx / d, nz = dz / d, v = B.vx * nx + B.vz * nz; if (v < 0) { B.vx -= 1.65 * v * nx; B.vz -= 1.65 * v * nz; B.ax = B.az = 0; snd(520, .5, .35, 'triangle'); ui.say('Poteau !'); } B.x = cx + nx * (BR + .061); B.z = cz + nz * (BR + .061); } }
  function ball(dt) {
    B.sq *= Math.exp(-14 * dt); const o = B.owner;
    if (o) { const k = Math.abs(Math.sin(o.ph * .5)), v = hyp(o.vx, o.vz), side = o == me && M.dodge > 0 ? M.dir * -.3 : o.gk ? 0 : -.16, held = o.gk && o.t != undefined, a = o == me && (M.view == 'fps' || M.still) ? M.yaw + Math.PI : o.yaw, fx = Math.sin(a), fz = Math.cos(a), fp = o == me && M.view == 'fps', d = held ? .42 : (fp ? 1.45 : .66) + (v > 1 ? k * (.3 + v * .055) : 0), tx = o.x + fx * d - fz * side, tz = o.z + fz * d + fx * side, q = Math.min(1, dt * 16), px = B.x, pz = B.z; B.x += (tx - B.x) * q; B.z += (tz - B.z) * q; B.y += ((held ? 1.15 : BR + (v > 3 ? Math.max(0, Math.sin(o.ph * 1)) * .07 : 0)) - B.y) * q; B.vx = o.vx; B.vz = o.vz; B.vy = 0; spin(B.x - px, B.z - pz);
      if (!held && !M.done && !M.gone && !(M.wait > 0) && !M.still) { const z1 = B.z > L + BR; if (z1 || B.z < -BR) { B.owner = null; if (Math.abs(B.x) < GW) { B.shot = o; B.inn = 1; scored(z1 ? L : 0); } else M.gone = z1 ? 'z1' : 'z0'; } else if (Math.abs(B.x) > HW + BR) { B.owner = null; M.gone = 'x'; } } return; }
    B.free += dt; const n = Math.ceil(hyp(B.vx, B.vy, B.vz) * dt / .12) || 1, h = dt / n;
    for (let i = 0; i < n; i++) {
      if (B.free < 1) { B.vx += B.ax * h; B.vz += B.az * h; } B.vy -= G9 * h; const sky = B.y > BR + .02, g = hyp(B.vx, B.vz); if (g > 0) { const k = Math.max(0, 1 - (sky ? .06 : .32 + 1.3 / Math.max(g, .5)) * h); B.vx *= k; B.vz *= k; }
      B.x += B.vx * h; B.y += B.vy * h; B.z += B.vz * h; bounce(); spin(B.vx * h, B.vz * h);
      for (const z of [0, L]) { const s = z ? 1 : -1, d = (B.z - z) * s; post(-GW - .06, z); post(GW + .06, z);
        { const dy = B.y - GH - .06, dz = B.z - z, r = hyp(dy, dz); if (r < BR + .06 && Math.abs(B.x) < GW + .1) { const v = B.vy * dy / r + B.vz * dz / r; if (v < 0) { B.vy -= 1.65 * v * dy / r; B.vz -= 1.65 * v * dz / r; snd(480, .5, .35, 'triangle'); ui.say('Barre !'); } } }
        if (d > 0) { const inn = Math.abs(B.x) < GW && B.y < GH; if (d > BR && !M.done && !M.gone) inn ? scored(z) : M.gone = z ? 'z1' : 'z0'; if (inn || B.inn) { B.inn = 1; const back = 2 - .7 * B.y / GH; if (d > back - BR) { if (B.vz * s > 2) { stade.nets[z ? 1 : 0].hit(B.x, B.y, B.vz * s); snd(300, .12, .08); } B.z = z + s * (back - BR); B.vz *= -.12; B.vx *= .4; } if (Math.abs(B.x) > GW - BR) { B.x = Math.sign(B.x) * (GW - BR); B.vx *= -.2; } } else if (d > 4.4 && B.y < 1) { B.z = z + s * 4.4; B.vz *= -.4; } } }
      if (Math.abs(B.x) > HW + .1 && !M.done) M.gone = 'x'; if (Math.abs(B.x) > 33.8 && B.y < 1) { B.x = Math.sign(B.x) * 33.8; B.vx *= -.4; }
      if (B.inn || M.gone) continue;
      for (const p of P) { if (p.down > 0 || p.no > 0) continue; const d = hyp(B.x - p.x, B.z - p.z), v = hyp(B.vx, B.vz);
        if (p.gk) { const e = clamp(p.dive / .3, 0, 1), ddx = B.x - p.x, reach = ddx * p.side > 0 ? .5 + .95 * e : .45; if (Math.abs(B.z - p.z) < .4 && Math.abs(ddx) < reach && B.y < (e > .3 ? 1.75 : 2.35) && v > 2) { save(p); return; } continue; }
        if (d < .55 && B.y < 1.95 + (p.wall ? .3 : 0) && v > 13 && B.to != p && B.last != p && (p.t != (B.last || {}).t || p.wall)) { p.no = .5; if (R() < (p.wall ? 1 : .6)) { const nx = (B.x - p.x) / (d || 1), nz = (B.z - p.z) / (d || 1), w = B.vx * nx + B.vz * nz; if (w < 0) { B.vx -= 1.4 * w * nx; B.vz -= 1.4 * w * nz; } B.vx *= .45; B.vz *= .45; B.vy = 2 + R() * 2.5; B.ax = B.az = 0; B.shot = null; touch(p); snd(110, .1, .3); if (p.wall) ui.say('Dans le mur !'); } }
        else if (d < (p == me ? 1 : .85) && B.y < 1.25 && (v < 14 || B.to == p) && !(p == me && (M.buf > 0 || M.charge >= 0 && B.y > .5))) { B.to = null; give(p); if (p == me) M.buf > 0 && shoot(M.bufP); return; } }
    }
  }
  const ax = new THREE.Vector3(), sq = new THREE.Quaternion(); function spin(dx, dz) { const l = hyp(dx, dz); if (l > 1e-5) { ax.set(dz / l, 0, -dx / l); sq.setFromAxisAngle(ax, l / BR * (B.y > .5 ? .5 : 1)); B.mesh.quaternion.premultiply(sq); } }
  function scored(z) { const t = z ? 1 : 0, by = B.last, p = B.shot || by; M.done = 1; M.joy = 1; cheer(.9); if (!t) stade.joy(3.2); whistle(); P.forEach(q => { if (q.t == t && !q.gk) q.joy = 3; }); ui.goal(t, B.shot && B.shot.t == t ? B.shot : by, B.shot == me ? null : B.prev, p); }

  // ---------------------------------------------------------------- Animations (course R15, ragdoll, tacle, plongeon, joie)
  function animate(p, dt) {
    const m = p.m, v = hyp(p.vx, p.vz), run = clamp((v - .4) / 6, 0, 1); p.ph += dt * (v > .4 ? 3.2 + v * 1.55 : 1.4); const s = Math.sin(p.ph), c = Math.cos(p.ph), A = .3 + run * .75, on = v > .4 ? 1 : 0;
    m.root.position.set(p.x, 0, p.z); m.root.rotation.set(0, p.yaw, 0); m.hip.position.set(0, .8 + on * Math.abs(c) * .07 * run, 0); m.hip.rotation.set(on * run * (p == me && M.view == 'fps' ? .04 : .2), on * s * .1, 0); m.head.rotation.set(on * -run * .12, on * -s * .1, 0);
    for (const k of [0, 1]) { const q = k ? -s : s, g = k ? -c : c; m.legs[k].rotation.set(on * -q * A - on * .1, 0, 0); m.shin[k].rotation.set(on * (.25 + Math.max(0, g) * (.6 + run * .95)), 0, 0); m.arms[k].rotation.set(on * q * A * 1.05 + (on ? 0 : Math.sin(p.ph) * .04), 0, (k ? 1 : -1) * (.09 + run * .08)); m.fore[k].rotation.set(on ? -.55 - run * 1 : -.12, 0, 0); }
    if (p.kick > 0) { p.kick -= dt; const k = 1 - p.kick / .32, a = k < .35 ? k / .35 * .9 : .9 - (k - .35) / .65 * 2.3; m.legs[1].rotation.x = a; m.shin[1].rotation.x = k < .35 ? 1.3 * k / .35 : Math.max(.05, 1.3 - (k - .35) * 5); m.arms[0].rotation.z = -.9; m.arms[1].rotation.z = .7; m.hip.rotation.x = -.12; if (p.high) m.hip.position.y += Math.sin(k * Math.PI) * .45; } else p.high = 0;
    if (p.slide > 0) { p.slide -= dt; m.hip.position.y = .32; m.hip.rotation.x = -.95; m.legs[0].rotation.x = -.6; m.legs[1].rotation.x = .1; m.shin[0].rotation.x = .1; m.shin[1].rotation.x = 1.3; m.arms[0].rotation.set(.9, 0, -.7); }
    if (p.wall && !M.live) { m.arms.forEach((a, k) => a.rotation.set(-.35, 0, (k ? -1 : 1) * .25)); }
    if (p.gk && !p.dive && B.owner != p) { m.hip.position.y = .72; m.hip.rotation.x = .25; m.legs.forEach((l, k) => { l.rotation.x -= .4; l.rotation.z = (k ? 1 : -1) * .16; m.shin[k].rotation.x += .55; }); m.arms.forEach((a, k) => a.rotation.set(-.5, 0, (k ? 1 : -1) * .5)); } else if (p.gk) m.legs.forEach(l => l.rotation.z = 0);
    if (p.gk && B.owner == p) { m.arms.forEach((a, k) => a.rotation.set(-1, 0, (k ? -1 : 1) * .2)); m.fore.forEach(a => a.rotation.x = -.7); }
    if (p.dive) { p.dive += dt; const k = clamp(p.dive / .32, 0, 1), w = p.side * (p.t ? 1 : -1), up = Math.sin(clamp(p.dive / .6, 0, 1) * Math.PI) * .55, back = clamp((p.dive - 1.2) / .4, 0, 1); m.hip.position.y = lerp(lerp(.8, .3, k) + up, .8, back); m.hip.rotation.set(0, 0, -w * 1.4 * k * (1 - back)); m.arms.forEach((a, i) => a.rotation.set(-.3, 0, (i ? 1 : -1) * lerp(2.7 * k, .2, back))); m.fore.forEach(a => a.rotation.x = -.1); if (p.dive > 1.6) p.dive = 0; }
    if (p.down > 0) { p.down -= dt; const e = p.dt - p.down, k = clamp(e / .5, 0, 1), up = clamp(1 - p.down / .45, 0, 1), f = 1 - (1 - k) * (1 - k), w = Math.exp(-e * 2.2), sp = p.spin; m.hip.position.y = lerp(lerp(.8, .2, f) + Math.sin(k * Math.PI) * .55, .8, up); m.hip.rotation.set((1.5 * sp[2]) * f * (1 - up), sp[0] * 1.6 * f * (1 - up), sp[1] * .9 * f * (1 - up)); const wob = (i) => Math.sin(e * 13 + i * 2) * 1.5 * w; for (const i of [0, 1]) { m.arms[i].rotation.set(wob(i) - .5 * (1 - up), 0, (i ? 1 : -1) * (.9 + wob(i + 3)) * (1 - up)); m.fore[i].rotation.x = -.5 - Math.abs(wob(i + 1)); m.legs[i].rotation.set(wob(i + 4) * .7, 0, (i ? 1 : -1) * .25 * (1 - up)); m.shin[i].rotation.x = .3 + Math.abs(wob(i + 5)); } m.head.rotation.x = wob(2) * .4; }
    if (p.joy > 0) { p.joy -= dt; m.arms.forEach((a, i) => a.rotation.set(-.2, 0, (i ? 1 : -1) * (2.5 + Math.sin(p.ph * 2) * .2))); m.fore.forEach(a => a.rotation.x = -.1); m.hip.position.y += Math.abs(Math.sin(p.ph)) * .2; }
  }

  // ---------------------------------------------------------------- Boucle
  let camSnap = 1; const cp = new THREE.Vector3();
  function step(dt) {
    M.t += dt; M.time += dt; if (M.wait > 0) M.wait -= dt; if (me.down <= 0) human(dt); else { M.charge = -1; me.vx *= Math.exp(-2.5 * dt); me.vz *= Math.exp(-2.5 * dt); }
    const rk = [0, 1].map(t => P.filter(p => p.t == t && !p.gk && p != me && p.down <= 0).sort((a, b) => dst(a, B) - dst(b, B)));
    for (const p of P) { p.no -= dt; if (p != me) { if (p.down > 0) { p.vx *= Math.exp(-2.5 * dt); p.vz *= Math.exp(-2.5 * dt); } else if (M.done && p.joy > 0) { const by = M.scorer || me; dst(p, by) > 1.6 && p != by ? go(p, by.x, by.z, 5.5, dt) : (p.vx = p.vz = 0); if (hyp(p.vx, p.vz) > .5) p.yaw = Math.atan2(p.vx, p.vz); } else if (M.done && !p.gk) { p.vx *= .9; p.vz *= .9; } else if (M.wait > 0) p.vx = p.vz = 0; else if (p.gk) keeper(p, dt); else if (B.owner == p) carrier(p, dt); else player(p, dt, rk[p.t].indexOf(p)); }
      p.x = clamp(p.x + p.vx * dt, -HW - 2, HW + 2); p.z = clamp(p.z + p.vz * dt, -1.5, L + 1.5); }
    for (let i = 0; i < P.length; i++) for (let j = i + 1; j < P.length; j++) { const a = P[i], b = P[j]; if (a.wall && b.wall || a.down > 0 || b.down > 0) continue; const dx = b.x - a.x, dz = b.z - a.z, d = hyp(dx, dz); if (d > 0 && d < .62) { const k = (.62 - d) / 2 / d; a.x -= dx * k; a.z -= dz * k; b.x += dx * k; b.z += dz * k; } }
    ball(dt); if (M.rules) M.rules(dt); for (const p of P) animate(p, dt); view(dt);
  }
  function view(dt) {
    B.holder.position.set(B.x, B.y - B.sq * BR * .8, B.z); B.holder.scale.set(1 + B.sq * .5, 1 - B.sq, 1 + B.sq * .5); const h = B.y - BR; blob.position.set(B.x, .02, B.z); blob.scale.setScalar(1 + h * .22); blob.material.opacity = .42 / (1 + h * .7);
    land.visible = false; if (!B.owner && B.y > .7 && !M.done && !M.gone) { const t = (B.vy + Math.sqrt(B.vy * B.vy + 2 * G9 * (B.y - BR))) / G9; land.visible = true; land.position.set(B.x + B.vx * t, .03, B.z + B.vz * t); land.scale.setScalar(1 + t * .8); }
    mark.visible = M.view == 'tps' && me.down <= 0; mark.position.set(me.x, .025, me.z);
    for (let i = 0; i < BN; i++) if (bp[i * 3 + 1] > 0) { bv[i][1] -= 9 * dt; for (const k of [0, 1, 2]) bp[i * 3 + k] += bv[i][k] * dt; } bits.attributes.position.needsUpdate = true;
    const f = [-Math.sin(M.yaw), -Math.cos(M.yaw)], fps = M.view == 'fps' && me.down <= 0 && !M.joy; me.m.head.visible = !fps; const q = camSnap ? 1 : Math.min(1, dt * 14); camSnap = 0;
    const fv = (innerWidth < innerHeight ? 78 : 62) + (fps ? 14 : 0); if (cam.fov != fv) { cam.fov = fv; cam.updateProjectionMatrix(); } if (fps) { cam.position.set(me.x + f[0] * .2, 1.66 + me.m.hip.position.y - .8, me.z + f[1] * .2); cam.rotation.set(M.pitch - .17, M.yaw, M.dodge > 0 ? -M.dir * .08 : 0); cp.copy(cam.position); }
    else { const up = 2.55 - M.pitch * 2.2, d = M.joy ? 6 : 5.1; cp.x += (me.x - f[0] * d + Math.cos(M.yaw) * .75 - cp.x) * q; cp.y += (up - cp.y) * q; cp.z += (me.z - f[1] * d - Math.sin(M.yaw) * .75 - cp.z) * q; cam.position.copy(cp); cam.rotation.set(M.pitch - .1, M.yaw, 0); }
    stade.step(dt, M.time, me.x, me.z);
  }
  function begin(o) { M = { time: 0, t: 0, view: 'tps', stam: 1, charge: -1, swing: 0, yaw: 0, pitch: -.12, dodge: 0, cool: 0, slow: 0, buf: 0, call: 0, wait: 0, live: 1, lvl: 1, s: 1, ...o }; cheer(.2); return M; }
  // Vitrine : mon joueur et ses coéquipiers dans la tenue choisie, derrière les menus
  let show = 0; function idle(dt) { show += dt; const fv = innerWidth < innerHeight ? 78 : 62; if (cam.fov != fv) { cam.fov = fv; cam.updateProjectionMatrix(); } if (!M || M.mode != 'menu') { M = { mode: 'menu', time: 0, view: 'tps', live: 1 }; formation(45); ballAt(.55, 21.1); } M.time += dt; P.forEach(p => { p.down = p.kick = p.slide = p.dive = p.joy = 0; p.wall = 0; p.vx = p.vz = 0; }); const w = innerWidth > innerHeight * 1.15; put(me, 0, 21, 0, 40); me.yaw = Math.sin(show * .5) * .7; put(P[5], 1.5, 19.6, 0, 40); put(P[3], -1.6, 19.4, 0, 40); put(P[4], 3.2, 18.2, 0, 40); put(P[12], -4, 16, 0, 40); put(P[11], 5.6, 14.6, 0, 40); P.forEach(p => animate(p, dt)); me.m.head.visible = true; B.holder.position.set(.5, BR, 21.35); blob.position.set(.5, .02, 21.35); land.visible = mark.visible = false; if (w) { cam.position.set(-1.35, 1.35, 24.6); cam.rotation.set(-.05, 0, 0); } else { cam.position.set(0, .35, 25.4); cam.rotation.set(-.02, 0, 0); } stade.step(dt, M.time, 0, 20); }
  return { P, B, me, foes, mates, inp, act, dress, begin, moment, restart, step, idle, audio, whistle, cheer, dst, near, aim, setLook(l) { look0 = l; }, toggleMute() { mute = !mute; if (hum) hum.gain.value = mute ? 0 : .12; return mute; }, get M() { return M; }, skins: SK, hairs: HC, styles: ST };
};
