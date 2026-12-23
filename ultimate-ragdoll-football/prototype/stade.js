// Stade, terrain aux cotes réglementaires (surfaces, arc, rond central), buts, filets qui bougent, public
window.HW = 30; window.L = 90; window.GW = 3.66; window.GH = 2.44;
window.makeStade = (THREE, scene) => {
  const lin = c => new THREE.Color(c).convertSRGBToLinear(), mat = (c, o) => new THREE.MeshLambertMaterial({ color: lin(c), ...o }), R = Math.random;
  const box = (w, h, d, m, x, y, z) => { const o = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), m); o.position.set(x, y, z); scene.add(o); return o; };
  const canvas = (w, h, f) => { const c = document.createElement('canvas'); c.width = w; c.height = h; f(c.getContext('2d')); const t = new THREE.CanvasTexture(c); t.encoding = THREE.sRGBEncoding; t.anisotropy = 8; return t; };
  // Ciel de fin d'après-midi
  scene.background = canvas(16, 512, x => { const g = x.createLinearGradient(0, 0, 0, 512); g.addColorStop(0, '#3f7fbd'); g.addColorStop(.55, '#a9cce3'); g.addColorStop(1, '#e6e4d6'); x.fillStyle = g; x.fillRect(0, 0, 16, 512); });
  scene.fog = new THREE.Fog(lin('#c3d5dc'), 90, 260);
  // Pelouse : brins + bandes de tonte + usure
  const grass = canvas(512, 512, x => { x.fillStyle = '#5b8a42'; x.fillRect(0, 0, 512, 512); for (let i = 0; i < 26000; i++) { const l = 28 + R() * 20; x.strokeStyle = `hsla(${92 + R() * 18},${30 + R() * 16}%,${l}%,.5)`; const a = R() * 512, b = R() * 512; x.beginPath(); x.moveTo(a, b); x.lineTo(a + (R() - .5) * 4, b - 3 - R() * 6); x.stroke(); } });
  grass.wrapS = grass.wrapT = THREE.RepeatWrapping;
  const ground = (w, d, x, z, tint, y = 0) => { const g = new THREE.PlaneGeometry(w, d), u = g.attributes.uv; for (let i = 0; i < u.count; i++) u.setXY(i, u.getX(i) * w / 5, u.getY(i) * d / 5); const m = new THREE.Mesh(g, new THREE.MeshLambertMaterial({ map: grass, color: lin(tint) })); m.rotation.x = -Math.PI / 2; m.position.set(x, y, z); m.receiveShadow = true; scene.add(m); };
  for (let i = 0; i < 18; i++) ground(70, 5, 0, i * 5 + 2.5, i % 2 ? '#ffffff' : '#dcead0'); ground(70, 5, 0, -2.5, '#dcead0'); ground(70, 5, 0, 92.5, '#ffffff');
  const track = new THREE.Mesh(new THREE.PlaneGeometry(170, 200), mat('#8d9086')); track.rotation.x = -Math.PI / 2; track.position.set(0, -.04, 45); scene.add(track);
  // Lignes peintes, 12 cm
  const pos = [], quad = (a, b, c, d) => pos.push(...a, ...b, ...c, ...a, ...c, ...d), W = .06, Y = .012;
  const seg = (x1, z1, x2, z2) => { const l = Math.hypot(x2 - x1, z2 - z1), nx = -(z2 - z1) / l * W, nz = (x2 - x1) / l * W, ex = (x2 - x1) / l * W, ez = (z2 - z1) / l * W; quad([x1 - ex + nx, Y, z1 - ez + nz], [x2 + ex + nx, Y, z2 + ez + nz], [x2 + ex - nx, Y, z2 + ez - nz], [x1 - ex - nx, Y, z1 - ez - nz]); };
  const arc = (cx, cz, r, a, b) => { const n = Math.ceil(Math.abs(b - a) * r / .5); for (let i = 0; i < n; i++) { const p = a + (b - a) * i / n, q = a + (b - a) * (i + 1) / n; seg(cx + Math.cos(p) * r, cz + Math.sin(p) * r, cx + Math.cos(q) * r, cz + Math.sin(q) * r); } };
  const dot = (cx, cz) => { for (let i = 0; i < 16; i++) { const a = i / 8 * Math.PI, b = (i + 1) / 8 * Math.PI; pos.push(cx, Y, cz, cx + Math.cos(b) * .15, Y, cz + Math.sin(b) * .15, cx + Math.cos(a) * .15, Y, cz + Math.sin(a) * .15); } };
  seg(-HW, 0, HW, 0); seg(-HW, L, HW, L); seg(-HW, 0, -HW, L); seg(HW, 0, HW, L); seg(-HW, L / 2, HW, L / 2); arc(0, L / 2, 9.15, 0, Math.PI * 2); dot(0, L / 2);
  for (const [g, s] of [[0, 1], [L, -1]]) { const z = d => g + s * d, A = Math.acos(5.5 / 9.15); seg(-20.16, g, -20.16, z(16.5)); seg(20.16, g, 20.16, z(16.5)); seg(-20.16, z(16.5), 20.16, z(16.5)); seg(-9.16, g, -9.16, z(5.5)); seg(9.16, g, 9.16, z(5.5)); seg(-9.16, z(5.5), 9.16, z(5.5)); dot(0, z(11)); arc(0, z(11), 9.15, s * (Math.PI / 2 - A), s * (Math.PI / 2 + A)); arc(-HW, g, 1, 0, s * Math.PI / 2); arc(HW, g, 1, Math.PI, Math.PI - s * Math.PI / 2); }
  { const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(pos.map((_, i) => i % 3 == 1 ? 1 : 0), 3)); const m = new THREE.Mesh(g, mat('#f3f5ee', { side: THREE.DoubleSide, transparent: true, opacity: .9, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -3, polygonOffsetUnits: -3 })); m.receiveShadow = true; scene.add(m); }
  for (const x of [-HW, HW]) for (const z of [0, L]) { const p = new THREE.Mesh(new THREE.CylinderGeometry(.025, .025, 1.5, 6), mat('#f1e9c8')); p.position.set(x, .75, z); p.castShadow = true; scene.add(p); box(.42, .28, .02, mat('#d5342c'), x + .22, 1.36, z); }
  // Buts et filets
  const white = mat('#f7f7f5'), cyl = (l, x, y, z, rot) => { const m = new THREE.Mesh(new THREE.CylinderGeometry(.06, .06, l, 12), white); m.position.set(x, y, z); if (rot) m.rotation.z = Math.PI / 2; m.castShadow = true; scene.add(m); };
  const nets = [[0, -1], [L, 1]].map(([g, s]) => {
    cyl(GH, -GW - .06, GH / 2, g); cyl(GH, GW + .06, GH / 2, g); cyl(GW * 2 + .24, 0, GH + .06, g, 1);
    const nx = 34, ny = 12, P = [], I = [], add = f => { const b = P.length / 3; for (let j = 0; j <= ny; j++) for (let i = 0; i <= nx; i++) P.push(...f(i / nx, j / ny)); for (let j = 0; j <= ny; j++) for (let i = 0; i <= nx; i++) { const k = b + j * (nx + 1) + i; if (i < nx) I.push(k, k + 1); if (j < ny) I.push(k, k + nx + 1); } };
    add((u, v) => [(u * 2 - 1) * GW, v * GH, g + s * (2 - .7 * v)]); add((u, v) => [(u * 2 - 1) * GW, GH, g + s * 1.3 * v]); for (const q of [-1, 1]) add((u, v) => [q * GW, v * GH, g + s * u * (2 - .7 * v)]);
    const geo = new THREE.BufferGeometry(); geo.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); geo.setIndex(I); const m = new THREE.LineSegments(geo, new THREE.LineBasicMaterial({ color: '#ffffff', transparent: true, opacity: .55 })); m.frustumCulled = false; scene.add(m);
    return { geo, base: P.slice(), s, amp: 0, x: 0, y: 1, t: 0, hit(x, y, f) { this.x = x; this.y = y; this.amp = Math.min(.9, f * .045); this.t = 0; }, step(dt) { if (this.amp < .004) return; this.t += dt; this.amp *= Math.exp(-2.4 * dt); const a = geo.attributes.position, k = this.amp * Math.cos(this.t * 11); for (let i = 0; i < a.count; i++) { const X = this.base[i * 3], Y = this.base[i * 3 + 1]; a.setZ(i, this.base[i * 3 + 2] + s * k * Math.exp(-((X - this.x) ** 2 + (Y - this.y) ** 2) * .5)); } a.needsUpdate = true; } };
  });
  // Panneaux au bord du terrain
  const ads = canvas(2048, 64, x => { const t = ['FOOTBALL ULTIMATE', 'JOUE POUR TA VILLE', 'FOOTBALL ULTIMATE', 'LE STADE EST À TOI'], c = ['#12161a', '#b81f2d', '#f3f3ef', '#17427a']; for (let i = 0; i < 4; i++) { x.fillStyle = c[i]; x.fillRect(i * 512, 0, 512, 64); x.fillStyle = i == 2 ? '#12161a' : '#fff'; x.font = '700 40px "Barlow Condensed","Arial Narrow",Arial'; x.textAlign = 'center'; x.fillText(t[i], i * 512 + 256, 47); } }); ads.wrapS = THREE.RepeatWrapping;
  const ad = (w, x, z, ry) => { const g = new THREE.PlaneGeometry(w, .9), u = g.attributes.uv; for (let i = 0; i < 4; i++) u.setX(i, u.getX(i) * w / 32); const m = new THREE.Mesh(g, new THREE.MeshLambertMaterial({ map: ads, side: THREE.DoubleSide })); m.position.set(x, .45, z); m.rotation.y = ry; scene.add(m); };
  ad(64, 0, -4.6, 0); ad(64, 0, L + 4.6, Math.PI); ad(96, -34, L / 2, Math.PI / 2); ad(96, 34, L / 2, -Math.PI / 2);
  // Tribunes en gradins, public en petits avatars, toits et projecteurs
  const seats = [], conc = mat('#a7a9a4'), dark = mat('#3c4247'), ROWS = 13, spec = [[], [], [], []];
  const stand = (w, cx, cz, ry) => { const o = new THREE.Group(); o.position.set(cx, 0, cz); o.rotation.y = ry; scene.add(o); const q = (W, H, D, m, x, y, z) => { const b = new THREE.Mesh(new THREE.BoxGeometry(W, H, D), m); b.position.set(x, y, z); o.add(b); };
    for (let r = 0; r < ROWS; r++) { q(w, 1.1 + r * .55, .95, conc, 0, (1.1 + r * .55) / 2, -r * .95); for (let i = 0; i < w / .8 - 1; i++) { const aisle = i % 18 == 0; if (aisle) continue; const v = new THREE.Vector3(-w / 2 + .8 + i * .8, 1.1 + r * .55, -r * .95).applyEuler(o.rotation).add(o.position); seats.push([v, ry]); if (R() < .82) spec[R() * 4 | 0].push([v, ry]); } }
    q(w, 12, .5, dark, 0, 6, -ROWS * .95 - .3); q(w + 1, .35, 11, mat('#dfe1dc'), 0, 12.6, -ROWS * .95 + 4.6); for (let i = 0; i <= w / 14; i++) q(.35, 12.5, .35, dark, -w / 2 + i * 14, 6.2, -ROWS * .95 + .6); };
  stand(72, 0, -8, 0); stand(72, 0, L + 8, Math.PI); stand(92, -38, L / 2, Math.PI / 2); stand(92, 38, L / 2, -Math.PI / 2);
  const D = new THREE.Object3D(), inst = (geo, m, list, dy, f) => { const o = new THREE.InstancedMesh(geo, m, list.length); list.forEach(([v, ry], i) => { D.position.set(v.x, v.y + dy, v.z); D.rotation.y = ry; D.updateMatrix(); o.setMatrixAt(i, D.matrix); if (f) o.setColorAt(i, f(i)); }); o.frustumCulled = false; scene.add(o); return o; };
  const seat = inst(new THREE.BoxGeometry(.62, .5, .12), mat('#ffffff'), seats, .3, () => lin('#2b4c86'));
  const SK = ['#f0c6a0', '#d9a06e', '#9a6540', '#5f3c26'].map(lin), WC = ['#e9e9e6', '#2b2f36', '#6b7178', '#a43a35', '#31557f'].map(lin);
  const crowd = spec.map(l => ({ bodies: inst(new THREE.BoxGeometry(.5, .6, .3), mat('#ffffff'), l, .62, () => WC[R() * 5 | 0]), heads: inst(new THREE.BoxGeometry(.28, .28, .28), mat('#ffffff'), l, 1.08, () => SK[R() * 4 | 0]) }));
  for (const x of [-46, 46]) for (const z of [-14, L + 14]) { box(.7, 26, .7, dark, x, 13, z); const m = box(5, 3, .5, new THREE.MeshBasicMaterial({ color: '#fdfbea' }), x, 26, z); m.lookAt(0, 0, L / 2); }
  scene.add(new THREE.HemisphereLight('#dcebf5', '#7c8a5e', .62)); const sun = new THREE.DirectionalLight('#fff0d6', .95); sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -.0012; Object.assign(sun.shadow.camera, { left: -24, right: 24, top: 24, bottom: -24, near: 1, far: 110 }); scene.add(sun, sun.target);
  let joy = 0;
  return { nets, joy(v) { joy = v; }, colors(a, b) { const A = lin(a), B = lin(b); for (const g of crowd) { for (let i = 0; i < g.bodies.count; i++) { const q = R(); g.bodies.setColorAt(i, q < .45 ? A : q < .58 ? B : WC[R() * 5 | 0]); } g.bodies.instanceColor.needsUpdate = true; } for (let i = 0; i < seat.count; i++) seat.setColorAt(i, A); seat.instanceColor.needsUpdate = true; },
    step(dt, t, x, z) { nets.forEach(n => n.step(dt)); joy = Math.max(0, joy - dt); crowd.forEach((g, i) => g.bodies.position.y = g.heads.position.y = joy > 0 ? Math.abs(Math.sin(t * 7 + i * 1.3)) * .38 * Math.min(1, joy) : Math.max(0, Math.sin(t * 1.6 + i * 1.7)) * .03); sun.position.set(x + 26, 44, z + 22); sun.target.position.set(x, 0, z); } };
};
