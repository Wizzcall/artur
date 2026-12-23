// Personnage original en 3D, articulé : formes arrondies, visage, coiffure, mains et crampons.
// makePlayer({skin, kit (couleur ou texture), trim, shorts, socks, boots, hair, hairStyle, number, face})
// → groupe avec .chest .head .arms[2] .elbows[2] .legs[2] .knees[2] ([0] = droite du personnage, x négatif)
window.makePlayer = (THREE, o) => {
  const std = (c, r = 0.6, extra) => new THREE.MeshStandardMaterial(Object.assign({ color: new THREE.Color(c).convertSRGBToLinear(), roughness: r, metalness: 0 }, extra));
  const skin = std(o.skin, 0.55), trim = std(o.trim), hairMat = std(o.hair, 0.8), dark = std('#1a1020', 0.5), white = std('#ffffff', 0.35);
  const kit = o.kit && o.kit.isTexture ? std('#ffffff', 0.7, { map: o.kit }) : std(o.kit, 0.7);
  const shorts = std(o.shorts, 0.75), socks = std(o.socks, 0.8), boots = std(o.boots, 0.28);
  const add = (parent, geo, mat, x = 0, y = 0, z = 0, sx = 1, sy = sx, sz = sx) => {
    const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z); m.scale.set(sx, sy, sz); m.castShadow = m.receiveShadow = true; parent.add(m); return m;
  };
  const group = (parent, x, y, z) => { const g = new THREE.Group(); g.position.set(x, y, z); parent.add(g); return g; };
  const ballGeo = new THREE.SphereGeometry(1, 40, 28);
  // Volume de révolution lissé : liste de [rayon, hauteur] de bas en haut
  const turn = pts => new THREE.LatheGeometry(new THREE.SplineCurve(pts.map(p => new THREE.Vector2(p[0], p[1]))).getPoints(36).map(p => new THREE.Vector2(Math.max(0.0005, p.x), p.y)), 40);

  const g = new THREE.Group();
  const hips = g.hips = group(g, 0, 0.98, 0);
  const chest = g.chest = group(hips, 0, 0.06, 0);
  // Buste : épaules larges, taille fine
  add(chest, turn([[0.001, -0.06], [0.2, -0.055], [0.232, 0.0], [0.232, 0.12], [0.272, 0.32], [0.318, 0.5], [0.286, 0.625], [0.15, 0.7], [0.1, 0.715]]), kit, 0, 0, 0, 1.12, 1, 0.76).rotation.y = Math.PI;
  const collar = add(chest, new THREE.TorusGeometry(0.115, 0.026, 14, 36), trim, 0, 0.7, 0.012, 1.1, 1, 1); collar.rotation.x = Math.PI / 2 + 0.16;
  add(chest, turn([[0.105, 0.62], [0.093, 0.72], [0.1, 0.84]]), skin);
  if (o.number != null) {
    const c = document.createElement('canvas'); c.width = c.height = 256; const x = c.getContext('2d');
    x.font = '190px "Lilita One",Impact,sans-serif'; x.textAlign = 'center'; x.textBaseline = 'middle'; x.lineWidth = 26; x.strokeStyle = '#120c26'; x.lineJoin = 'round'; x.strokeText(o.number, 128, 138); x.fillStyle = o.trim; x.fillText(o.number, 128, 138);
    const t = new THREE.CanvasTexture(c); t.encoding = THREE.sRGBEncoding; const back = add(chest, new THREE.PlaneGeometry(0.34, 0.34), new THREE.MeshStandardMaterial({ map: t, transparent: true, roughness: 0.7 }), 0, 0.36, -0.232); back.rotation.y = Math.PI; back.castShadow = false;
  }

  // Tête
  const head = g.head = group(chest, 0, 0.8, 0.01);
  add(head, ballGeo, skin, 0, 0.262, 0, 0.286, 0.318, 0.285);
  for (const s of [-1, 1]) {
    add(head, ballGeo, skin, s * 0.285, 0.24, 0, 0.05, 0.078, 0.06);
    const eye = add(head, ballGeo, white, s * 0.108, 0.285, 0.235, 0.066, 0.082, 0.042); eye.rotation.y = s * 0.35;
    const iris = add(head, ballGeo, std(o.eyes || '#5a3218', 0.2), s * 0.104, 0.283, 0.264, 0.038, 0.05, 0.02); iris.rotation.y = s * 0.3;
    add(head, ballGeo, dark, s * 0.102, 0.283, 0.279, 0.021, 0.029, 0.01);
    add(head, ballGeo, new THREE.MeshBasicMaterial({ color: '#fff' }), s * 0.102 + 0.012, 0.3, 0.287, 0.01);
    const brow = add(head, ballGeo, hairMat, s * 0.112, 0.39 + (o.face === 'shock' ? 0.03 : 0), 0.246, 0.075, 0.019, 0.026); brow.rotation.set(-0.2, s * 0.35, (o.face === 'shock' ? -1 : 1) * s * 0.3);
  }
  if (o.face !== 'shock') for (const s of [-1, 1]) { const lid = add(head, new THREE.SphereGeometry(1, 28, 14, 0, Math.PI * 2, 0, 1.12), skin, s * 0.108, 0.287, 0.237, 0.071, 0.088, 0.049); lid.rotation.set(0.25, s * 0.35, s * 0.22); }
  add(head, ballGeo, skin, 0, 0.205, 0.282, 0.036, 0.034, 0.036);
  // Bouche ouverte, dents et langue
  const shock = o.face === 'shock';
  const mouth = group(head, 0, 0.108, 0.24); mouth.rotation.x = 0.28;
  add(mouth, ballGeo, std('#5a1220', 0.7), 0, 0, 0, shock ? 0.058 : 0.088, shock ? 0.066 : 0.052, 0.03);
  add(mouth, ballGeo, white, 0, shock ? 0.036 : 0.026, 0.012, shock ? 0.04 : 0.068, 0.017, 0.022);
  add(mouth, ballGeo, std('#e2606c', 0.5), 0, -0.03, 0.01, 0.045, 0.018, 0.02);
  // Coiffures
  const shell = (cut, k = 1.05) => { const m = add(head, new THREE.SphereGeometry(1, 40, 24, 0, Math.PI * 2, 0, cut), hairMat, 0, 0.275, -0.012, 0.29 * k, 0.312 * k, 0.29 * k); m.rotation.x = -0.36; return m; };
  if (o.hairStyle === 'curls') {
    shell(1.35, 1.03);
    let seed = 5; const r = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
    for (let i = 0; i < 95; i++) { const a = i * 2.39996, y = 1 - (i / 95) * 0.72, q = Math.sqrt(1 - y * y); const px = q * Math.cos(a), pz = q * Math.sin(a) - 0.2; if (pz > 0.42 && y < 0.7) continue; add(head, ballGeo, hairMat, px * 0.29, 0.3 + y * 0.31, pz * 0.29, 0.056 + r() * 0.022); }
  } else if (o.hairStyle === 'spikes') {
    shell(1.42, 1.045);
    for (let i = 0; i < 34; i++) { const a = i * 2.39996, y = 1 - (i / 34) * 0.55, q = Math.sqrt(1 - y * y); const n = new THREE.Vector3(q * Math.cos(a), y, q * Math.sin(a) - 0.16); if (n.z > 0.5 && n.y < 0.72) continue; const s = add(head, turn([[0.001, -0.02], [0.085, 0.0], [0.07, 0.08], [0.03, 0.17], [0.001, 0.22]]), hairMat, n.x * 0.255, 0.27 + n.y * 0.275, n.z * 0.255); s.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), new THREE.Vector3(n.x * 0.7, 1, n.z * 0.7 + 0.35).normalize()); }
  } else if (!o.bald) { shell(1.4, 1.05); }
  if (o.band) { const b = add(head, new THREE.TorusGeometry(0.292, 0.022, 12, 48), trim, 0, 0.42, -0.02, 0.93, 0.9, 1.4); b.rotation.x = Math.PI / 2 - 0.2; }

  // Bras : manche, avant-bras, main à doigts
  g.arms = []; g.elbows = []; g.legs = []; g.knees = []; g.feet = [];
  for (const s of [-1, 1]) {
    const arm = group(chest, s * 0.328, 0.565, 0); g.arms.push(arm);
    add(arm, turn([[0.001, -0.35], [0.066, -0.33], [0.08, -0.18], [0.085, 0]]), skin);
    add(arm, turn([[0.001, -0.16], [0.08, -0.165], [0.112, -0.2], [0.122, -0.205], [0.12, -0.1], [0.112, 0.02], [0.07, 0.095], [0.001, 0.115]]), kit);
    const cuff = add(arm, new THREE.TorusGeometry(0.113, 0.016, 10, 32), trim, 0, -0.2, 0); cuff.rotation.x = Math.PI / 2;
    const elbow = group(arm, 0, -0.32, 0); g.elbows.push(elbow);
    add(elbow, turn([[0.001, -0.3], [0.045, -0.285], [0.056, -0.2], [0.073, -0.08], [0.066, 0.02], [0.001, 0.066]]), skin);
    const hand = group(elbow, 0, -0.33, 0);
    add(hand, ballGeo, skin, 0, 0, 0, 0.04, 0.068, 0.064);
    for (let i = 0; i < 4; i++) { const f = add(hand, turn([[0.001, -0.1], [0.018, -0.086], [0.021, 0]]), skin, 0, -0.045, -0.045 + i * 0.03); f.rotation.x = (1.5 - i) * -0.12; f.rotation.z = s * 0.25; }
    const thumb = add(hand, turn([[0.001, -0.085], [0.021, -0.07], [0.024, 0]]), skin, 0, 0.0, 0.05); thumb.rotation.x = -0.85;

    // Jambes : short évasé, cuisse, chaussette, crampons
    const leg = group(hips, s * 0.135, -0.03, 0); g.legs.push(leg);
    add(leg, turn([[0.001, -0.47], [0.085, -0.44], [0.115, -0.25], [0.125, 0]]), skin);
    add(leg, turn([[0.001, -0.235], [0.12, -0.24], [0.16, -0.295], [0.172, -0.305], [0.166, -0.15], [0.15, 0.02], [0.1, 0.1], [0.001, 0.12]]), shorts);
    const hem = add(leg, new THREE.TorusGeometry(0.162, 0.012, 10, 36), trim, 0, -0.298, 0); hem.rotation.x = Math.PI / 2;
    const knee = group(leg, 0, -0.44, 0); g.knees.push(knee);
    add(knee, ballGeo, skin, 0, 0, 0.008, 0.088);
    add(knee, turn([[0.001, -0.46], [0.062, -0.44], [0.066, -0.33], [0.1, -0.17], [0.096, -0.06], [0.08, -0.045]]), socks, 0, 0, -0.006);
    for (const y of [-0.085, -0.125]) { const b = add(knee, new THREE.TorusGeometry(0.094, 0.013, 10, 32), trim, 0, y, -0.006); b.rotation.x = Math.PI / 2; }
    const foot = group(knee, 0, -0.42, 0); g.feet.push(foot);
    add(foot, ballGeo, boots, 0, -0.03, -0.02, 0.08, 0.075, 0.095);
    add(foot, ballGeo, boots, 0, -0.045, 0.09, 0.078, 0.058, 0.16);
    add(foot, ballGeo, trim, 0, -0.078, 0.05, 0.076, 0.024, 0.19);
    for (let i = 0; i < 4; i++) { const l = add(foot, ballGeo, white, 0, 0.01 - i * 0.008, 0.055 + i * 0.03, 0.036, 0.008, 0.008); }
    for (const [x, z] of [[-0.04, -0.07], [0.04, -0.07], [-0.045, 0.1], [0.045, 0.1], [0, 0.17], [-0.045, 0.03], [0.045, 0.03]]) add(foot, new THREE.CylinderGeometry(0.013, 0.01, 0.04, 10), white, x, -0.105, z);
  }
  add(hips, ballGeo, shorts, 0, 0.02, 0, 0.262, 0.13, 0.19);
  g.mats = { kit, socks, shorts };
  return g;
};

// Fusionne les pièces d'une même articulation et d'une même matière (beaucoup moins d'appels de dessin)
window.mergePlayer = (THREE, root) => {
  const groups = []; root.traverse(o => o.isGroup && groups.push(o));
  for (const g of groups) {
    const byMat = new Map();
    for (const m of g.children.filter(c => c.isMesh && !c.material.transparent)) { if (!byMat.has(m.material)) byMat.set(m.material, []); byMat.get(m.material).push(m); }
    for (const [mat, list] of byMat) {
      const pos = [], nor = [], uv = [], idx = [];
      for (const m of list) {
        m.updateMatrix(); const q = m.geometry.clone().applyMatrix4(m.matrix), base = pos.length / 3, a = q.attributes;
        for (const v of a.position.array) pos.push(v); for (const v of a.normal.array) nor.push(v); for (const v of a.uv.array) uv.push(v);
        for (const i of q.index.array) idx.push(i + base); g.remove(m);
      }
      const geo = new THREE.BufferGeometry(); geo.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); geo.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3)); geo.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); geo.setIndex(idx);
      const m = new THREE.Mesh(geo, mat); m.castShadow = m.receiveShadow = true; g.add(m);
    }
  }
  return root;
};
