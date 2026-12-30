// ZIP : corps décharné, piquants, yeux humains, mâchoire trop grande.
// Animation par points d'appui : pieds et mains se posent vraiment au sol.
class Zip {
  constructor(scene) {
    const dec = (s, A) => new A(Uint8Array.from(atob(s), c => c.charCodeAt(0)).buffer);
    if (!Zip.geo) {
      const g = Zip.geo = new T.BufferGeometry(), p = Float32Array.from(dec(CORPS.p, Int16Array), v => v / 10000);
      g.setAttribute('position', new T.BufferAttribute(p, 3)); g.setAttribute('normal', new T.BufferAttribute(dec(CORPS.n, Int8Array), 3, true));
      const c = Float32Array.from(dec(CORPS.c, Uint8Array), v => Math.pow(v / 255, 2.2)); g.setAttribute('color', new T.BufferAttribute(c, 3));
      g.setAttribute('skinIndex', new T.BufferAttribute(dec(CORPS.i, Uint8Array), 4)); g.setAttribute('skinWeight', new T.BufferAttribute(dec(CORPS.w, Uint8Array), 4, true));
      g.setIndex(new T.BufferAttribute(dec(CORPS.t, Uint16Array), 1));
    }
    this.root = new T.Group(); scene.add(this.root); this.o = {}; const l = [];
    for (const [n, p, x] of CORPS.os) { const b = new T.Bone(), q = p < 0 ? [0, 0, 0] : CORPS.os[p][2]; b.position.set(x[0] - q[0], x[1] - q[1], x[2] - q[2]); b.rest = b.position.clone(); this.o[n] = b; l.push(b); (p < 0 ? this.root : l[p]).add(b); }
    this.peau = new T.SkinnedMesh(Zip.geo, Zip.matPeau()); this.root.add(this.peau); this.root.updateMatrixWorld(true); this.peau.bind(new T.Skeleton(l));
    this.peau.castShadow = this.peau.receiveShadow = true; this.peau.frustumCulled = false;
    this.habille();
    this.ph = 0; this.t = Math.random() * 9; this.mode = 'marche'; this.k = 0; this.herisse = 0; this.gueule = 0; this.regard = [0, 0]; this.ouvert = 0; this.cri = 0; this.q = null; this.vite = 7; this.oeil = [0, 0];
  }
  static matPeau() {
    const m = new T.MeshPhongMaterial({ vertexColors: true, color: 0xb4a8a0, shininess: 30, specular: 0x3a3230 });
    m.onBeforeCompile = s => {
      s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vR;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvR=position;');
      s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>
        varying vec3 vR;float hh(vec3 p){p=fract(p*.3183099+.1);p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
        float vn(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.-2.*f);return mix(mix(mix(hh(i),hh(i+vec3(1,0,0)),f.x),mix(hh(i+vec3(0,1,0)),hh(i+vec3(1,1,0)),f.x),f.y),mix(mix(hh(i+vec3(0,0,1)),hh(i+vec3(1,0,1)),f.x),mix(hh(i+vec3(0,1,1)),hh(i+vec3(1,1,1)),f.x),f.y),f.z);}
        float veine;`)
        .replace('#include <color_fragment>', `#include <color_fragment>
        vec3 w=vR*vec3(1.,.55,1.)+.03*vec3(vn(vR*21.),vn(vR*19.+5.),vn(vR*23.+9.));veine=smoothstep(.085,.0,abs(vn(w*24.)-.5))*smoothstep(.35,.7,vn(vR*7.+3.));
        float tache=vn(vR*11.)*.6+vn(vR*37.)*.4;diffuseColor.rgb*=mix(.4,1.15,tache);float gr=dot(diffuseColor.rgb,vec3(.3,.5,.2));diffuseColor.rgb=mix(vec3(gr)*vec3(1.05,1.,.95),diffuseColor.rgb,.5);float sang=smoothstep(.56,.74,vn(vR*5.3+2.));diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.032,.004,.003),sang*.75);diffuseColor.rgb=mix(diffuseColor.rgb,diffuseColor.rgb*vec3(.42,.32,.5),veine*.75);`)
        .replace('#include <normal_fragment_maps>', `#include <normal_fragment_maps>
        {float h=veine*.0016+vn(vR*vec3(120.,50.,120.))*.0008+vn(vR*vec3(46.,95.,46.))*.0030;vec3 X=dFdx(-vViewPosition),Y=dFdy(-vViewPosition);vec3 a=cross(Y,normal),b=cross(normal,X);float D=dot(X,a);
        normal=normalize(abs(D)*normal-sign(D)*(dFdx(h)*a+dFdy(h)*b));}`)
        .replace('#include <opaque_fragment>', `float bord=pow(1.-saturate(dot(normal,normalize(vViewPosition))),3.);outgoingLight+=bord*.05*diffuseColor.rgb+bord*specularStrength*.004;
        #include <opaque_fragment>`);
    };
    return m;
  }
  habille() {
    const o = this.o, tete = o.tete, g0 = Zip.geo, P = g0.attributes.position, N = g0.attributes.normal, SI = g0.attributes.skinIndex, SW = g0.attributes.skinWeight;
    // Piquants plantés dans la peau : couchés au repos, dressés quand il attaque
    if (!Zip.piq) {
      const p1 = [], p2 = [], c = [], si = [], sw = [], id = [], nm = [], pts = []; let essais = 0;
      while (pts.length < 850 && essais++ < 60000) {
        const i = rnd() * P.count | 0, x = P.getX(i), y = P.getY(i), z = P.getZ(i), nz = N.getZ(i), ny = N.getY(i), tete = y > 2.36, haut = y > 1.35 && Math.abs(x) < .2, epaule = y > 1.6 && Math.abs(x) >= .2;
        if ((y > 2.08 && y < 2.4 && z > .05) || (tete ? z > .15 || ny < -.15 || nz > .35 || (Math.abs(x) > .11 && y > 2.5) : !(haut || epaule) || nz > -.15)) continue; if (!tete && epaule && rnd() < .5) continue; pts.push([i, tete ? .1 + rnd() * .13 : haut ? .1 + rnd() * .16 * Math.min(1, (y - 1.2) / .5) : .07 + rnd() * .1]);
      }
      for (const [i, L] of pts) {
        const b = new T.Vector3().fromBufferAttribute(P, i), n = new T.Vector3().fromBufferAttribute(N, i).normalize(), bas = new T.Vector3((rnd() - .5) * .5, -.62 + (rnd() - .5) * .3, -.75), base = p1.length / 3;
        for (const [arr, k, l] of [[p1, .5, 1], [p2, .12, 1.18]]) {
          const d = n.clone().multiplyScalar(1 - k).addScaledVector(bas, k).normalize(), u = new T.Vector3(1, .1, 0).cross(d).normalize(), w = u.clone().cross(d), r = .0062;
          for (const [h, e] of [[-.01, 1], [L * l * .55, .72]]) for (let a = 0; a < 3; a++) { const A = a * 2.0944, v = b.clone().addScaledVector(d, h).addScaledVector(u, Math.cos(A) * r * e).addScaledVector(w, Math.sin(A) * r * e); arr.push(v.x, v.y, v.z); }
          const v = b.clone().addScaledVector(d, L * l); arr.push(v.x, v.y, v.z);
        }
        for (let q = 0; q < 7; q++) { const e = q < 3 ? [.008, .026, .13] : q < 6 ? [.016, .06, .3] : [.5, .42, .3]; c.push(...e); for (let a = 0; a < 4; a++) { si.push(SI.array[i * 4 + a]); sw.push(SW.getComponent(i, a)); } }
        for (let a = 0; a < 3; a++) { const e = (a + 1) % 3; id.push(base + a, base + e, base + 3 + a, base + e, base + 3 + e, base + 3 + a, base + 3 + a, base + 3 + e, base + 6); }
      }
      const f = p => { const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(p, 3)); g.setIndex(id); g.computeVertexNormals(); return g; }, g = f(p1), h = f(p2);
      g.setAttribute('color', new T.Float32BufferAttribute(c, 3)); g.setAttribute('skinIndex', new T.Uint8BufferAttribute(si, 4)); g.setAttribute('skinWeight', new T.Float32BufferAttribute(sw, 4)); g.morphAttributes.position = [h.attributes.position]; g.morphAttributes.normal = [h.attributes.normal]; Zip.piq = g;
      // La boule d'attaque
      const q = [], cone = new T.ConeGeometry(.012, 1, 4); cone.translate(0, .5, 0); const e = new T.Euler(), Q = new T.Quaternion(), up = new T.Vector3(0, 1, 0);
      for (let i = 0; i < 420; i++) { const y = 1 - 2 * (i + .5) / 420, a = i * 2.39996, r = Math.sqrt(1 - y * y), d = new T.Vector3(Math.cos(a) * r, y, Math.sin(a) * r), v = d.clone().multiplyScalar(.33); Q.setFromUnitVectors(up, d.add(new T.Vector3(-d.z, 0, d.x).multiplyScalar(.0)).add(new T.Vector3(0, -.5 * d.z, .5 * d.y)).normalize()); e.setFromQuaternion(Q); q.push([cone, i % 4 ? '#1c3a96' : '#b9ad90', v.toArray(), [e.x, e.y, e.z], [1, .2 + rnd() * .2, 1]]); }
      q.push([ball(.38, 26, 20), '#12245e']); Zip.bouleG = fuse(q);
    }
    // Les grandes pointes de héros, recourbées vers l'arrière ; deux sont cassées
    const pt = []; for (const [x, y, z, rx, rz, L, R, casse] of [[0, .2, .0, -1.05, 0, .5, .085], [.055, .17, -.04, -1.35, -.4, .56, .08], [-.055, .17, -.04, -1.35, .4, .34, .08, 1], [.07, .1, -.05, -1.62, -.55, .52, .075], [-.07, .1, -.05, -1.62, .55, .54, .075], [.07, .04, -.06, -1.95, -.35, .42, .065], [-.07, .04, -.06, -1.95, .35, .24, .065, 1], [0, .13, -.1, -1.6, 0, .6, .085]]) {
      const c = new T.CylinderGeometry(casse ? R * .5 : .003, R, L, 12, 10); c.translate(0, L / 2, 0); const p = c.attributes.position, col = []; for (let i = 0; i < p.count; i++) { const h = p.getY(i) / L; const f = casse ? 1 : Math.min(1, .55 + h * 3); p.setX(i, p.getX(i) * f); p.setZ(i, p.getZ(i) * f - h * h * .16 * L / .5); p.setX(i, p.getX(i) + Math.sin(h * 9 + x * 30) * .006); const b = casse && h > .97 ? [.3, .02, .02] : [.012 + h * .02, .035 + h * .05, .22 + h * .2]; col.push(...b); } c.setAttribute('color', new T.Float32BufferAttribute(col, 3)); c.computeVertexNormals(); pt.push([c, null, [x, y, z], [rx, 0, rz]]); }
    const gp = new T.Mesh(fuse(pt), Zip.matPeau()); gp.castShadow = true; tete.add(gp); tete.scale.setScalar(1.42);
    const mp = new T.MeshPhongMaterial({ vertexColors: true, color: 0x8a8078, shininess: 40, specular: 0x2a2a2e }); this.piquants = new T.SkinnedMesh(Zip.piq, mp); this.piquants.morphTargetInfluences = [0]; this.piquants.frustumCulled = false; this.piquants.castShadow = false; this.root.add(this.piquants); this.piquants.bind(this.peau.skeleton, new T.Matrix4());
    this.boule = new T.Mesh(Zip.bouleG, mp); this.boule.position.y = .5; this.boule.castShadow = true; this.boule.visible = false; this.root.add(this.boule);
    // De vrais yeux humains, grands ouverts
    const mo = new T.MeshPhongMaterial({ map: Zip.texOeil(), emissive: 0xffffff, emissiveMap: Zip.to, emissiveIntensity: .32, shininess: 160, specular: 0xffffff });
    this.yeux = [-1, 1].map(s => { const m = new T.Mesh(ball(.042, 26, 20), mo); m.position.set(s * .064, .114, .088); tete.add(m); const p = new T.Mesh(new T.TorusGeometry(.0415, .007, 8, 24), new T.MeshPhongMaterial({ color: 0x4a1216, shininess: 90, specular: 0x664444 })); p.position.set(s * .064, .114, .106); p.rotation.y = s * .2; tete.add(p); return m; });
    // Dents humaines devant, crocs derrière, langue
    const h = [], b = [], cap = new T.CapsuleGeometry(1, 1.3, 4, 9), croc = new T.ConeGeometry(1, 1, 8), iv = ['#d6c69c', '#c2ae7e', '#b59a68'];
    for (let i = 0; i < 26; i++) for (const [t, y0, sens] of [[h, 0, -1], [b, 0, 1]]) { const u = i / 25 * 2 - 1, z = .235 * (1 - Math.pow(Math.abs(u), 1.5)), x = .062 * Math.sin(u * 1.5) * (1 - z * 1.7), long = Math.abs(u) > .25 && i % 4 === 1; t.push([long ? croc : cap, iv[i % 3], [x, sens < 0 ? -.002 - z * .02 : -.048 - z * .03, z + (sens < 0 ? .02 : .005)], [sens < 0 ? Math.PI : 0, 0, (rnd() - .5) * .35], long ? [.0065, .05 + rnd() * .02, .0065] : [.0056, .0085 + rnd() * .003, .004]]); }
    const md = new T.MeshPhongMaterial({ vertexColors: true, shininess: 110, specular: 0x88806a }); const dh = new T.Mesh(fuse(h), md), db = new T.Mesh(fuse(b), md); tete.add(dh); o.machoire.add(db);
    const lg = new T.Mesh(ball(1, 16, 12), new T.MeshPhongMaterial({ color: 0x7a1420, shininess: 120, specular: 0x886060 })); lg.scale.set(.032, .011, .11); lg.position.set(0, -.052, .11); o.machoire.add(lg);
    this.gorge = new T.PointLight(0xff3018, 0, .9, 1.3); this.gorge.position.set(0, -.02, .2); tete.add(this.gorge);
    // Son écharpe de héros, en lambeaux
    const e = [], jaune = ['#b88a1c', '#9c7212']; for (let i = 0; i < 20; i++) { const a = i / 20 * Math.PI * 2; e.push([ball(.045, 9, 7), jaune[i & 1], [Math.cos(a) * .085, -.02 + Math.sin(a * 3) * .012, Math.sin(a) * .085], [0, -a, 0], [.7, 1, 1.1]]); }
    o.cou1.add(new T.Mesh(fuse(e), matVC)); this.pans = [-1, 1].map(s => { const g = new T.PlaneGeometry(.12, .75, 4, 14), p = g.attributes.position; for (let i = 0; i < p.count; i++) { const y = p.getY(i) - .375; p.setXYZ(i, p.getX(i) * (1 + y * .35) + Math.sin(y * 14) * .012, y - (y < -.7 ? Math.abs(Math.sin(p.getX(i) * 70)) * .09 : 0), Math.sin(p.getX(i) * 50) * .012); } g.computeVertexNormals(); const m = new T.Mesh(g, new T.MeshPhongMaterial({ color: 0x9a7010, side: T.DoubleSide, shininess: 5 })); m.position.set(s * .05, 0, -.1); m.castShadow = true; o.cou1.add(m); return m; });
  }
  static texOeil() {
    return Zip.to ||= canvasTex(512, 256, (x, w, h) => {
      x.fillStyle = '#e2d8c8'; x.fillRect(0, 0, w, h); for (let i = 0; i < 70; i++) { let a = rnd() * w, b = rnd() < .5 ? 0 : h; const s = b ? -1 : 1; x.strokeStyle = `rgba(${150 + rnd() * 50},20,20,${.3 + rnd() * .5})`; x.lineWidth = .7 + rnd() * 1.3; x.beginPath(); x.moveTo(a, b); for (let k = 0; k < 9; k++) x.lineTo(a += rnd() * 14 - 7, b += s * (6 + rnd() * 9)); x.stroke(); }
      const g = x.createRadialGradient(128, 128, 3, 128, 128, 25); g.addColorStop(0, '#0b1a10'); g.addColorStop(.5, '#4f8f5a'); g.addColorStop(.9, '#254a30'); g.addColorStop(1, '#0a140c'); x.fillStyle = g; x.beginPath(); x.arc(128, 128, 25, 0, 7); x.fill(); x.fillStyle = '#000'; x.beginPath(); x.arc(128, 128, 7, 0, 7); x.fill();
    });
  }
  // Position voulue pour chaque attitude, dans le repère de la créature
  voulu() {
    const { ph, t, k } = this, s = Math.sin, V = (x, y, z) => new T.Vector3(x, y, z), souffle = s(t * 1.7) * .012;
    const q = { hy: 1.2, hz: 0, pit: .1, dos: .07 + souffle, cou: .16, tx: 0, ty: 0, tz: 0, gx: 0, main: .1, doigts: .25, m: [], p: [], pole: 0 };
    const pas = (dec, S) => { const f = ((ph + dec) % 1 + 1) % 1; return f < .6 ? [S * (1 - f / .3), 0] : [S * ((f - .6) / .2 - 1), s((f - .6) / .4 * Math.PI)]; };
    const debout = S => { for (const [i, c] of [[0, 1], [1, -1]]) { const [z, y] = pas(i * .5, S); q.p[i] = V(c * .12, .1 + y * .13, z - .02); q.m[i] = V(c * (.47 + .03 * s(t + i)), .8 + souffle, .1 - z * .5); } q.hy = 1.17 - Math.abs(s(ph * Math.PI * 2)) * .03; q.gx = s(ph * Math.PI * 2) * .05; };
    const quatre = (S, H) => { q.hy = H; q.hz = -.42; q.pit = 1.12; q.dos = .1 + s(ph * Math.PI * 2) * .05 * k; q.cou = -.52; q.main = .2; q.doigts = -.5; q.pole = 1; q.gx = s(ph * Math.PI * 2) * .06;
      for (const [i, c] of [[0, 1], [1, -1]]) { const [z, y] = pas(i * .5, S), [z2, y2] = pas(i * .5 + .5 + k * .1, S); q.p[i] = V(c * .26, .1 + y * .16, -.42 + z); q.m[i] = V(c * .5, .1 + y2 * .22, .72 + z2); } };
    switch (this.mode) {
      case 'marche': debout(.36); q.tz = s(t * .7) * .12; q.ty = s(t * .43) * .3; break;
      case 'ecoute': debout(0); q.p[0].z = .14; q.p[1].z = -.16; q.pit = .2; q.ty = s(t * .9) * .75; q.tz = .5 * s(t * .6 + 1); q.cou = .26; q.m.forEach((m, i) => { m.set((i ? -1 : 1) * .5, 1.12 + s(t * 3 + i) * .02, .42); }); q.doigts = .5 + s(t * 7) * .15; break;
      case 'ouvre': debout(0); q.p[0].z = .2; q.p[1].z = -.2; q.hy = 1.1; q.pit = .3; q.dos = -.06; q.cou = -.06; q.tx = -.12 + s(t * 38) * .03; q.tz = s(t * 31) * .05; q.m.forEach((m, i) => m.set((i ? -1 : 1) * .95, 1.35, .3)); q.doigts = -.35; break;
      case 'galop': quatre(.62, .9); break;
      case 'rampe': quatre(.3, .8); q.ty = s(t * .8) * .5; q.tz = s(t * .5) * .35; break;
      case 'renifle': debout(0); q.hy = .98; q.hz = -.15; q.pit = .42; q.dos = .16; q.cou = -.02; q.ty = s(t * 1.3) * .28; q.tz = s(t * .8) * .45; q.m.forEach((m, i) => m.set((i ? -1 : 1) * .52, 1.55 + s(t * 2 + i * 2) * .07, .5)); q.doigts = -.2 + s(t * 5) * .2; q.main = -1.4; break;
      case 'attaque': debout(0); q.hy = 1.0; q.pit = .5; q.dos = .1; q.cou = -.16; q.tx = s(t * 40) * .07; q.tz = s(t * 27) * .16; q.m.forEach((m, i) => m.set((i ? -1 : 1) * .34, 1.55, .95)); q.main = -1.3; q.doigts = .4; break;
      case 'ticket': debout(0); q.pit = .35; q.dos = .14; q.cou = .05; q.tz = .25; q.m[0].set(.4, .85, .2); q.m[1].set(-.12, 1.38 + Math.max(0, s(t * 5)) * .03, .72); q.main = -1; q.doigts = .7; break;
      case 'guette': debout(0); q.hy = 1.1; q.pit = .34; q.dos = .14; q.cou = -.12; q.tz = s(t * .5) * .1; q.m.forEach((m, i) => m.set((i ? -1 : 1) * .42, .62 + s(t * 11 + i) * .006, .22)); q.doigts = .15 + s(t * 13) * .08; break;
      case 'elan': quatre(0, .7); q.hz = -.6; q.pit = 1.3; q.hy = .72 + s(t * 60) * .012; q.p.forEach((p, i) => { p.z = -.55 + (i ? .25 : 0) + s(t * 45 + i * 3) * .12; p.y = .1 + Math.max(0, s(t * 45 + i * 3)) * .1; }); break;
      case 'sort': quatre(.26, 1.02); q.hz = -.75; q.pit = 1.28 - k * .2; q.m.forEach((m, i) => { const a = s(t * 2.1 + i * Math.PI); m.set((i ? -1 : 1) * .62, .14 + Math.max(0, a) * .3, .72 + a * .3); }); q.cou = -.5; break;
      case 'assise': case 'applaud': { q.hy = .56; q.hz = .02; q.pit = .02; q.dos = .13; q.cou = .1; q.tz = .16; q.pole = .4; for (const [i, c] of [[0, 1], [1, -1]]) { q.p[i] = V(c * .2, .1, .52); const e = this.mode === 'applaud' ? .035 + .17 * Math.abs(s(ph * Math.PI)) : .06; q.m[i] = V(c * e, .98, .56); } q.main = -1.2; q.doigts = .05; } break;
    }
    return q;
  }
  anime(dt) {
    this.t += dt; const v = this.voulu(), a = 1 - Math.exp(-dt * this.vite), o = this.o;
    if (!this.q) this.q = v; const q = this.q, T1 = this.t, enBoule = this.mode === 'boule'; this.boule.visible = enBoule; this.peau.visible = this.piquants.visible = !enBoule; o.bassin.visible = !enBoule;
    if (enBoule) { this.boule.rotation.x += dt * 24; return; }
    for (const n in v) if (typeof v[n] === 'number') q[n] += (v[n] - q[n]) * a; else v[n].forEach((x, i) => q[n][i].lerp(x, Math.min(1, a * (n === 'p' ? 2.2 : 1.6))));
    const [rx, ry] = this.regard;
    o.bassin.position.set(0, q.hy, q.hz); o.bassin.rotation.set(q.pit * .45, q.gx, 0); o.dos1.rotation.set(q.pit * .25 + q.dos, -q.gx * .5, 0); o.dos2.rotation.set(q.pit * .2 + q.dos, -q.gx, 0); o.torse.rotation.set(q.pit * .1 + q.dos, 0, 0);
    const tic = Math.sin(T1 * 1.3) > .97 ? Math.sin(T1 * 90) * .12 : 0; // tics nerveux : tout chez lui va trop vite
    o.cou1.rotation.set(q.cou, ry * .3, 0); o.cou2.rotation.set(q.cou, ry * .3, q.tz * .3); o.tete.rotation.set(q.cou * .3 + q.tx + rx + this.cri * Math.sin(T1 * 55) * .05, q.ty + ry * .4 + tic, q.tz + tic);
    const g = Math.max(0, this.gueule + this.cri * .06 * Math.sin(T1 * 47)); o.machoire.rotation.set(g * .95, 0, this.cri * Math.sin(T1 * 33) * .04); this.gorge.intensity = .14 * g; this.piquants.morphTargetInfluences[0] = this.herisse;
    this.yeux.forEach((y, i) => y.rotation.set(-this.oeil[1] + Math.sin(T1 * 23) * .012, this.oeil[0] + Math.sin(T1 * 31 + i) * .015, 0)); this.pans.forEach((p, i) => p.rotation.set((q.pit * 1.05 + q.cou + q.dos * 3) * -1 + .12 + Math.sin(T1 * 2.3 + i) * .06 + (this.mode === 'galop' ? 1.0 + Math.sin(T1 * 17 + i * 2) * .15 : 0), 0, (i ? 1 : -1) * .12));
    this.root.updateMatrixWorld(true);
    ['G', 'D'].forEach((c, i) => {
      const s = i ? -1 : 1;
      this.appui('cuisse' + c, 'tibia' + c, 'pied' + c, q.p[i], [s * (.1 + q.pole * .75), q.pole * .5, 1], [0, 0, 0]);
      this.appui('bras' + c, 'avant' + c, 'main' + c, q.m[i], [s * (.7 + q.pole * .4), -.1 + q.pole * .9, -1 + q.pole * .8], [q.main, 0, 0]);
      for (let f = 0; f < 4; f++) { const e = q.doigts + Math.sin(T1 * 1.6 + f * .9 + i) * .05; o[`d${f}a` + c].rotation.set(-e * .7, 0, s * (f - 1.5) * .02); o[`d${f}b` + c].rotation.set(-e, 0, 0); o[`d${f}c` + c].rotation.set(-e * .9, 0, 0); }
    });
  }
  // Plie un membre pour que son extrémité touche le point voulu
  appui(A, B, C, but, pole, rot) {
    const a = this.o[A], b = this.o[B], c = this.o[C], R = this.root, qr = R.getWorldQuaternion(new T.Quaternion()), k = R.scale.x, W = (o => o.getWorldPosition(new T.Vector3()));
    const p = W(a), t = but.clone().applyMatrix4(R.matrixWorld), l1 = b.rest.length() * k, l2 = c.rest.length() * k, d = t.clone().sub(p); let D = Math.min(d.length(), (l1 + l2) * .998); D = Math.max(D, Math.abs(l1 - l2) + .01); d.normalize();
    const n = new T.Vector3(...pole).applyQuaternion(qr); n.addScaledVector(d, -n.dot(d)).normalize(); const x = (l1 * l1 - l2 * l2 + D * D) / (2 * D), y = Math.sqrt(Math.max(0, l1 * l1 - x * x));
    const m = p.clone().addScaledVector(d, x).addScaledVector(n, y), e = p.clone().addScaledVector(d, D), inv = qr.clone().invert();
    const mond = (rest, dir) => qr.clone().multiply(new T.Quaternion().setFromUnitVectors(rest.clone().normalize(), dir.applyQuaternion(inv).normalize()));
    const q1 = mond(b.rest, m.clone().sub(p)), q2 = mond(c.rest, e.sub(m)), par = a.parent.getWorldQuaternion(new T.Quaternion());
    a.quaternion.copy(par.invert().multiply(q1)); b.quaternion.copy(q1.clone().invert().multiply(q2)); c.quaternion.copy(q2.clone().invert().multiply(qr.clone().multiply(new T.Quaternion().setFromEuler(new T.Euler(...rot)))));
  }
}
