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
    const m = new T.MeshPhongMaterial({ vertexColors: true, color: 0xffffff, shininess: 22, specular: 0x2a2220 });
    m.onBeforeCompile = s => {
      s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vR;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvR=position;');
      s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>
        varying vec3 vR;float hh(vec3 p){p=fract(p*.3183099+.1);p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
        float vn(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.-2.*f);return mix(mix(mix(hh(i),hh(i+vec3(1,0,0)),f.x),mix(hh(i+vec3(0,1,0)),hh(i+vec3(1,1,0)),f.x),f.y),mix(mix(hh(i+vec3(0,0,1)),hh(i+vec3(1,0,1)),f.x),mix(hh(i+vec3(0,1,1)),hh(i+vec3(1,1,1)),f.x),f.y),f.z);}
        float veine;`)
        .replace('#include <color_fragment>', `#include <color_fragment>
        vec3 w=vR*vec3(1.,.55,1.)+.03*vec3(vn(vR*21.),vn(vR*19.+5.),vn(vR*23.+9.));veine=smoothstep(.085,.0,abs(vn(w*24.)-.5))*smoothstep(.35,.7,vn(vR*7.+3.));
        float tache=vn(vR*11.)*.6+vn(vR*37.)*.4;diffuseColor.rgb*=mix(.4,1.15,tache);float gr=dot(diffuseColor.rgb,vec3(.3,.5,.2));diffuseColor.rgb=mix(vec3(gr)*vec3(1.05,1.,.95),diffuseColor.rgb,.8);float sang=smoothstep(.56,.74,vn(vR*5.3+2.));diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.032,.004,.003),sang*.75);diffuseColor.rgb=mix(diffuseColor.rgb,diffuseColor.rgb*vec3(.42,.32,.5),veine*.3);`)
        .replace('#include <normal_fragment_maps>', `#include <normal_fragment_maps>
        {float h=veine*.0005+vn(vR*vec3(210.,90.,210.))*.0005+vn(vR*vec3(38.,70.,38.))*.0010;vec3 X=dFdx(-vViewPosition),Y=dFdy(-vViewPosition);vec3 a=cross(Y,normal),b=cross(normal,X);float D=dot(X,a);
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
      while (pts.length < 260 && essais++ < 60000) {
        const i = rnd() * P.count | 0, x = P.getX(i), y = P.getY(i), z = P.getZ(i), nz = N.getZ(i), ny = N.getY(i), tete = y > 2.36, haut = y > 1.35 && Math.abs(x) < .2, epaule = y > 1.6 && Math.abs(x) >= .2;
        if (y > 2.02 || !(haut || epaule) || nz > -.15) continue; if (!tete && epaule && rnd() < .5) continue; pts.push([i, tete ? .1 + rnd() * .13 : haut ? .1 + rnd() * .16 * Math.min(1, (y - 1.2) / .5) : .07 + rnd() * .1]);
      }
      for (const [i, L] of pts) {
        const b = new T.Vector3().fromBufferAttribute(P, i), n = new T.Vector3().fromBufferAttribute(N, i).normalize(), bas = new T.Vector3((rnd() - .5) * .5, -.62 + (rnd() - .5) * .3, -.75), base = p1.length / 3;
        for (const [arr, k, l] of [[p1, .5, 1], [p2, .12, 1.18]]) {
          const d = n.clone().multiplyScalar(1 - k).addScaledVector(bas, k).normalize(), u = new T.Vector3(1, .1, 0).cross(d).normalize(), w = u.clone().cross(d), r = .0095;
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
    tete.scale.setScalar(1.42);
    const mp = new T.MeshPhongMaterial({ vertexColors: true, color: 0x8a8078, shininess: 40, specular: 0x2a2a2e }); this.piquants = new T.SkinnedMesh(Zip.piq, mp); this.piquants.morphTargetInfluences = [0]; this.piquants.frustumCulled = false; this.piquants.castShadow = false; this.root.add(this.piquants); this.piquants.bind(this.peau.skeleton, new T.Matrix4());
    this.boule = new T.Mesh(Zip.bouleG, mp); this.boule.position.y = .5; this.boule.castShadow = true; this.boule.visible = false; this.root.add(this.boule);
    // De vrais yeux humains, trop grands, entre des paupières abîmées
    const mo = new T.MeshPhongMaterial({ map: Zip.texOeil(), emissive: 0xffffff, emissiveMap: Zip.to, emissiveIntensity: 1.1, shininess: 160, specular: 0x3c3430 }), pm = new T.MeshPhongMaterial({ color: 0x1d090c, shininess: 50, specular: 0x3a2424, side: T.DoubleSide });
    this.yeux = [-1, 1].map(s => { const m = new T.Mesh(ball(.056, 30, 24), mo); m.position.set(s * .07, .148, .066); tete.add(m); for (const [h, a] of [[1, .62], [-1, .5]]) { const g = new T.SphereGeometry(.0605, 26, 10, 0, Math.PI * 2, 0, a * 1.35), p = new T.Mesh(g, pm); p.position.copy(m.position); p.rotation.set(h > 0 ? -.12 : Math.PI + .1, 0, h > 0 ? -s * .3 : 0); tete.add(p); } return m; });
    // Un sourire d'une oreille à l'autre : dents humaines, crocs, langue
    const h = [], b = [], cap = new T.CapsuleGeometry(1, 1.3, 4, 9), croc = new T.ConeGeometry(1, 1, 8), iv = ['#a8966a', '#93804f', '#775c34', '#9c8858'];
    for (const [rang, n, dz] of [[0, 30, 0], [1, 22, -.035]]) for (let i = 0; i < n; i++) for (const [t, y0, sens] of [[h, 0, -1], [b, 0, 1]]) { const u = i / (n - 1) * 2 - 1, A = u * 1.62, x = (.118 - rang * .022) * Math.sin(A), z = .045 + (.15 + dz) * Math.cos(A), haut = Math.abs(u) ** 2 * .03, long = rang || (i * 7 + (sens > 0 ? 3 : 0)) % 6 === 1; if (rnd() < .06) continue; t.push([long ? croc : cap, iv[rnd() * 4 | 0], [x, sens < 0 ? .002 + haut : -.05 + haut * .6, z], [(sens < 0 ? Math.PI : 0) + (rnd() - .5) * .25, A, (rnd() - .5) * .3], long ? [.0062, .034 + rnd() * .022, .0062] : [.0068 + rnd() * .0015, .0098 + rnd() * .004, .0045]]); }
    // Gencives et plancher de la gueule
    const arc = (y, dy, R) => { const p = []; for (let i = 0; i <= 24; i++) { const A = (i / 12 - 1) * 1.68; p.push(new T.Vector3(R * .118 / .15 * Math.sin(A), y + (i / 12 - 1) ** 2 * dy, .045 + R * Math.cos(A))); } return new T.TubeGeometry(new T.CatmullRomCurve3(p), 40, .0075, 9); }, mg = new T.MeshPhongMaterial({ color: 0x2c0709, shininess: 90, specular: 0x4a3030 });
    tete.add(new T.Mesh(arc(.012, .03, .143), mg)); o.machoire.add(new T.Mesh(arc(-.062, .018, .143), mg)); { const f = new T.Mesh(ball(1, 22, 14), new T.MeshPhongMaterial({ color: 0x3a090d, shininess: 110, specular: 0x664040 })); f.scale.set(.112, .022, .15); f.position.set(0, -.078, .045); o.machoire.add(f); }
    const md = new T.MeshPhongMaterial({ vertexColors: true, shininess: 110, specular: 0x88806a }); const dh = new T.Mesh(fuse(h), md), db = new T.Mesh(fuse(b), md); tete.add(dh); o.machoire.add(db);
    const lg = new T.Mesh(ball(1, 16, 12), new T.MeshPhongMaterial({ color: 0x7a1420, shininess: 120, specular: 0x886060 })); lg.scale.set(.05, .013, .12); lg.position.set(0, -.05, .07); o.machoire.add(lg);
    this.gorge = new T.PointLight(0xff3018, 0, .9, 1.3); this.gorge.position.set(0, -.02, .2); tete.add(this.gorge);
    this.pans = []; this.fourrure();
  }
  // Vraie fourrure : des coques superposées où seuls les poils sont gardés, avec des plaques arrachées
  fourrure() {
    if (!Zip.gf) { const g = Zip.geo, c = g.attributes.color, ix = g.index.array, k = []; const bleu = i => c.getZ(i) > c.getX(i) * 1.5; for (let i = 0; i < ix.length; i += 3) if (bleu(ix[i]) && bleu(ix[i + 1]) && bleu(ix[i + 2])) k.push(ix[i], ix[i + 1], ix[i + 2]); const f = Zip.gf = new T.BufferGeometry(); for (const n in g.attributes) f.setAttribute(n, g.attributes[n]); f.setIndex(k); }
    const tel = matchMedia('(pointer:coarse)').matches, N = tel ? 6 : 14; this.poils = [];
    for (let n = 1; n <= N; n++) { const h = n / N, m = new T.MeshPhongMaterial({ vertexColors: true, shininess: 12, specular: 0x1c2030 }); m.customProgramCacheKey = () => 'poil'; m.onBeforeCompile = s => { s.uniforms.pH = { value: h };
      s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nuniform float pH;varying vec3 vR,vK;').replace('#include <begin_vertex>', `#include <begin_vertex>
        vR=position;vK=normal;float lg=position.y>2.05?.034:.026;vec3 sens=normalize(vec3(sin(position.y*31.+position.x*17.)*.35,-1.,-.75));sens-=normal*dot(sens,normal);transformed+=(normal*pH*(1.-.35*pH)+sens*pH*pH*.95)*lg;`);
      s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>
        uniform float pH;varying vec3 vR,vK;float hh(vec3 p){p=fract(p*.3183099+.1);p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
        float vn(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.-2.*f);return mix(mix(mix(hh(i),hh(i+vec3(1,0,0)),f.x),mix(hh(i+vec3(0,1,0)),hh(i+vec3(1,1,0)),f.x),f.y),mix(mix(hh(i+vec3(0,0,1)),hh(i+vec3(1,0,1)),f.x),mix(hh(i+vec3(0,1,1)),hh(i+vec3(1,1,1)),f.x),f.y),f.z);}`)
        .replace('#include <color_fragment>', `#include <color_fragment>
        vec3 q=vR*230.,ce=floor(q),lo=fract(q)-.5,nn=normalize(vK);float al=hh(ce),pel=smoothstep(.17,.28,vn(vR*6.+4.)),touffe=vn(vR*58.),len=(.35+.65*al)*(.45+.75*touffe)*pel;
        lo-=nn*dot(lo,nn);if(pH>len||length(lo)>.62*(1.-pH/len*.75))discard;
        float sg=smoothstep(.56,.72,vn(vR*5.3+2.));diffuseColor.rgb=mix(vec3(dot(diffuseColor.rgb,vec3(.3,.5,.4)))*vec3(.8,.95,1.25),diffuseColor.rgb,.62)*mix(.12,1.15,pH)*(.65+.7*al)*(.6+.7*vn(vR*13.));diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.05,.005,.004)*(1.+pH),sg*.85);`); };
      const o = new T.SkinnedMesh(Zip.gf, m); o.frustumCulled = false; o.receiveShadow = true; o.castShadow = false; this.root.add(o); o.bind(this.peau.skeleton, new T.Matrix4()); o.k = n; this.poils.push(o); }
    // Versions allégées : de loin, on regroupe les sommets voisins et on garde moins de coques
    Zip.l1 ||= [Zip.simple(Zip.geo, .016), Zip.simple(Zip.gf, .016)]; Zip.l2 ||= [Zip.simple(Zip.geo, .034), Zip.simple(Zip.gf, .034)]; this.niv = 0; this.tel = tel; this.N = N;
    this.ombre = new T.SkinnedMesh(Zip.l2[0], new T.MeshBasicMaterial({ colorWrite: false, depthWrite: false })); this.ombre.castShadow = true; this.ombre.frustumCulled = false; this.root.add(this.ombre); this.ombre.bind(this.peau.skeleton, new T.Matrix4()); this.peau.castShadow = false;
  }
  static simple(g, pas) {
    const p = g.attributes.position, sk = g.attributes.skinIndex, c = g.attributes.color, m = new Map(), r = new Int32Array(p.count).fill(-1), ix = g.index.array, k = [];
    const rep = i => { if (r[i] < 0) { const e = [Math.floor(p.getX(i) / pas), Math.floor(p.getY(i) / pas), Math.floor(p.getZ(i) / pas), sk.getX(i), c.getZ(i) > c.getX(i) * 1.5 ? 1 : 0].join(); let v = m.get(e); if (v === undefined) m.set(e, v = i); r[i] = v; } return r[i]; };
    for (let i = 0; i < ix.length; i += 3) { const a = rep(ix[i]), b = rep(ix[i + 1]), d = rep(ix[i + 2]); if (a !== b && b !== d && a !== d) k.push(a, b, d); }
    const o = new T.BufferGeometry(); for (const n in g.attributes) o.setAttribute(n, g.attributes[n]); o.setIndex(k); return o;
  }
  // Détail selon la distance à la caméra (fin : gros plans des scènes)
  detail(d, fin) {
    const n = fin || d < (this.tel ? 1.3 : 2.6) ? 0 : d < (this.tel ? 5 : 8) ? 1 : 2; const G = n ? Zip['l' + n] : [Zip.geo, Zip.gf]; if (n !== this.niv) { this.niv = n; this.peau.geometry = G[0]; for (const o of this.poils) o.geometry = G[1]; }
    const N = this.N; for (const o of this.poils) o.visible = this.mode !== 'boule' && (n === 0 || (n === 1 ? this.tel || o.k % 2 === 0 : o.k === N || o.k === Math.round(N / 3) || o.k === Math.round(N * 2 / 3))); this.ombre.visible = this.mode !== 'boule';
  }
  // Œil noir et mouillé, veines rouges, un seul point pâle qui te fixe
  static texOeil() {
    if (Zip.te) return Zip.te; const fait = lueur => { const c = document.createElement('canvas'); c.width = 1024; c.height = 512; const x = c.getContext('2d'); x.fillStyle = lueur ? '#000' : '#0a0304'; x.fillRect(0, 0, 1024, 512); const cx = 256, cy = 256;
      if (!lueur) { const g = x.createRadialGradient(cx, cy, 30, cx, cy, 250); g.addColorStop(0, '#160506'); g.addColorStop(.5, '#2a0609'); g.addColorStop(1, '#5a0d10'); x.fillStyle = g; x.fillRect(0, 0, 512, 512); x.lineCap = 'round'; for (let i = 0; i < 110; i++) { let a = Math.random() * 7, r = 250, px = cx + Math.cos(a) * r, py = cy + Math.sin(a) * r; x.strokeStyle = `rgba(${120 + Math.random() * 90},${10 + Math.random() * 20},14,${.25 + Math.random() * .5})`; x.lineWidth = .8 + Math.random() * 2.4; x.beginPath(); x.moveTo(px, py); while (r > 60 + Math.random() * 90) { r -= 14; a += (Math.random() - .5) * .2; x.lineTo(cx + Math.cos(a) * r, cy + Math.sin(a) * r); } x.stroke(); } }
      const k = lueur ? .9 : 1, g = x.createRadialGradient(cx, cy, 5, cx, cy, 30); g.addColorStop(0, `rgba(255,226,190,${k})`); g.addColorStop(.5, `rgba(232,150,84,${k})`); g.addColorStop(.85, `rgba(120,26,12,${k})`); g.addColorStop(1, 'rgba(60,4,4,0)'); x.fillStyle = g; x.beginPath(); x.arc(cx, cy, 30, 0, 7); x.fill();
      x.strokeStyle = lueur ? 'rgba(0,0,0,.5)' : 'rgba(40,6,4,.7)'; for (let i = 0; i < 46; i++) { const a = i / 46 * 6.283; x.lineWidth = 1; x.beginPath(); x.moveTo(cx + Math.cos(a) * 9, cy + Math.sin(a) * 9); x.lineTo(cx + Math.cos(a) * 27, cy + Math.sin(a) * 27); x.stroke(); } x.fillStyle = '#000'; x.beginPath(); x.arc(cx, cy, 6.5, 0, 7); x.fill();
      const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace; t.anisotropy = 4; return t; }; Zip.to = fait(true); return Zip.te = fait(false);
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
      case 'dos': debout(0); q.hy = 1.16; q.pit = .02; q.dos = -.03 + s(t * 9) * .015; q.cou = .02; q.tz = .5 + (s(t * 2.3) > .8 ? s(t * 70) * .2 : 0); q.p[0].set(.34, .1, .05); q.p[1].set(-.2, .42, .3 + s(t * 31) * .02); q.m[0].set(.95, 1.5, .1 + s(t * 23) * .04); q.m[1].set(-.75, .75, .12); q.doigts = .6 + s(t * 14) * .25; break;
      case 'sol': q.hy = .24; q.hz = -.35; q.pit = 1.52; q.dos = .02 + s(t * 5) * .015; q.cou = -.12; q.tz = .75 + (s(t * 2.3) > .9 ? s(t * 70) * .15 : 0); q.pole = .2; for (const [i, c] of [[0, 1], [1, -1]]) { q.p[i] = V(c * .3, .1, -1.25 - i * .12); q.m[i] = V(c * (.72 - i * .25), .06, .75 + i * .3 + s(t * 9 + i) * .02); } q.main = -.2; q.doigts = .5 + s(t * 14) * .2; break;
      case 'conduit': q.hy = .3; q.hz = -.55; q.pit = 1.5; q.dos = -.02; q.cou = -.42; q.pole = .25; q.gx = s(ph * 6.283) * .12; q.tz = s(t * 1.7) * .25; for (const [i, c] of [[0, 1], [1, -1]]) { const a = s(ph * 6.283 + i * Math.PI); q.p[i] = V(c * .22, .1, -1.35 + a * .16); q.m[i] = V(c * .32, .1 + Math.max(0, a) * .1, .95 + a * .3); } q.main = -.1; q.doigts = -.2; break;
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
    if (!this.q) this.q = v; const q = this.q, T1 = this.t, enBoule = this.mode === 'boule'; this.boule.visible = enBoule; this.peau.visible = this.piquants.visible = !enBoule; this.poils.forEach(p => p.visible = !enBoule); o.bassin.visible = !enBoule;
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
