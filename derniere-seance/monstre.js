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
        float veine,humide,pli;`)
        .replace('#include <color_fragment>', `#include <color_fragment>
        vec3 w=vR*vec3(1.,.55,1.)+.03*vec3(vn(vR*21.),vn(vR*19.+5.),vn(vR*23.+9.));veine=smoothstep(.085,.0,abs(vn(w*24.)-.5))*smoothstep(.35,.7,vn(vR*7.+3.));
        float bl=smoothstep(.0,.05,diffuseColor.b-diffuseColor.r*1.4);diffuseColor.rgb=mix(diffuseColor.rgb,mix(vec3(.045,.03,.045),vec3(.014,.02,.05),vn(vR*17.)),bl);diffuseColor.rgb*=1.-(1.-bl)*.5*smoothstep(.35,.75,vn(vR*vec3(9.,3.5,9.)+11.));float tache=vn(vR*11.)*.6+vn(vR*37.)*.4;diffuseColor.rgb*=mix(.4,1.15,tache);float gr=dot(diffuseColor.rgb,vec3(.3,.5,.2));diffuseColor.rgb=mix(vec3(gr)*vec3(1.05,1.,.95),diffuseColor.rgb,.8);float sang=smoothstep(.56,.74,vn(vR*5.3+2.));diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.032,.004,.003),sang*.75);diffuseColor.rgb=mix(diffuseColor.rgb,diffuseColor.rgb*vec3(.34,.26,.42),veine*.55);
        float vis=smoothstep(2.1,2.17,vR.y),ax=abs(vR.x),n1=vn(vR*34.),n2=vn(vR*90.);pli=vis*pow(1.-abs(vn(vec3(ax*46.+vR.z*18.,vR.y*30.+ax*34.,vR.z*46.))*2.-1.),5.);
        float bouche=vis*smoothstep(.115,.0,abs(vR.y-2.335+.03*(n1-.5)))*smoothstep(.02,.12,vR.z),larme=vis*smoothstep(.017,.0,abs(ax-.074-.016*(vn(vec3(3.,vR.y*30.,vR.x>0.?1.:7.))-.5)))*smoothstep(2.29,2.42,vR.y+.05*n1)*smoothstep(2.50,2.46,vR.y)*smoothstep(.08,.16,vR.z);
        vec2 oc=vec2(ax-.071,vR.y-2.468);float orb=vis*smoothstep(.108,.055,length(oc))*smoothstep(.04,.12,vR.z);
        diffuseColor.rgb*=1.-pli*.6;diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.075,.006,.006)*(.5+n2),bouche*smoothstep(.3,.62,n1*.7+n2*.3+bouche*.25)*.95);diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.03,.012,.016),orb*.85);diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.008,.003,.003),larme*.96);
        humide=max(max(sang,larme),bouche*.9)+.35*smoothstep(.5,.8,n1);diffuseColor.rgb*=.8;`)
        .replace('#include <specularmap_fragment>','#include <specularmap_fragment>\nspecularStrength=mix(.35,3.2,clamp(humide,0.,1.));')
        .replace('#include <normal_fragment_maps>', `#include <normal_fragment_maps>
        {float h=veine*.0009-pli*.0030+vn(vR*vec3(210.,90.,210.))*.0005+vn(vR*vec3(38.,70.,38.))*.0010;vec3 X=dFdx(-vViewPosition),Y=dFdy(-vViewPosition);vec3 a=cross(Y,normal),b=cross(normal,X);float D=dot(X,a);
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
    const mp = new T.MeshPhongMaterial({ vertexColors: true, color: 0x4a4644, shininess: 60, specular: 0x2a2a2e }); this.piquants = new T.SkinnedMesh(Zip.piq, mp); this.piquants.morphTargetInfluences = [0]; this.piquants.frustumCulled = false; this.piquants.castShadow = false; this.root.add(this.piquants); this.piquants.bind(this.peau.skeleton, new T.Matrix4());
    this.boule = new T.Mesh(Zip.bouleG, mp); this.boule.position.y = .5; this.boule.castShadow = true; this.boule.visible = false; this.root.add(this.boule);
    // De vrais yeux humains, trop grands, entre des paupières abîmées
    const mo = [0, 1].map(m => new T.MeshPhongMaterial({ map: Zip.texOeil(m), emissive: 0xffffff, emissiveMap: Zip[m ? 'tml' : 'tel'], emissiveIntensity: .9, color: 0xb8b0a8, shininess: 260, specular: 0x9a948c })), pm = new T.MeshPhongMaterial({ color: 0x12060a, shininess: 90, specular: 0x3a2424, side: T.DoubleSide });
    this.yeux = [-1, 1].map(s => { const m = new T.Mesh(ball(.053, 34, 26), mo[s > 0 ? 1 : 0]); m.position.set(s * .07, .148, .062); tete.add(m); for (const [h, a] of [[1, .8], [-1, .62]]) { const g = new T.SphereGeometry(.0575, 34, 12, 0, Math.PI * 2, 0, a * 1.35), v = g.attributes.position; for (let i = 0; i < v.count; i++) { const k = 1 + .05 * Math.sin(v.getX(i) * 260 + v.getZ(i) * 90) * (v.getY(i) < .045 ? 1 : .3) + (v.getY(i) < .03 ? .05 : 0); v.setXYZ(i, v.getX(i) * k, v.getY(i), v.getZ(i) * k); } g.computeVertexNormals(); const p = new T.Mesh(g, pm); p.position.copy(m.position); p.rotation.set(h > 0 ? -.04 : Math.PI + .1, 0, h > 0 ? s * .3 : -s * .1); tete.add(p); } return m; });
    // Un sourire d'une oreille à l'autre : dents humaines, crocs, langue
    const h = [], b = [], croc = new T.ConeGeometry(1, 1, 8), teinteD = (geo, bas, mil, bout) => { const g = fuse([[geo, '#ffffff']]), p = g.attributes.position, c = g.attributes.color, A = [bas, mil, bout].map(v => new T.Color(v)), k = new T.Color(); g.computeBoundingBox(); const y0 = g.boundingBox.min.y, dy = g.boundingBox.max.y - y0; for (let i = 0; i < p.count; i++) { const t = (p.getY(i) - y0) / dy + Math.sin(p.getX(i) * 9 + p.getY(i) * 5) * .05; t < .45 ? k.lerpColors(A[0], A[1], Math.max(0, t / .45)) : k.lerpColors(A[1], A[2], Math.min(1, (t - .45) / .55)); c.setXYZ(i, k.r, k.g, k.b); } return g; };
    // Une dent : large au bord, étroite à la racine, un peu creuse, tachée près de la gencive
    const dentG = (() => { const g = new T.BoxGeometry(2, 2, 1, 6, 8, 4), p = g.attributes.position; for (let i = 0; i < p.count; i++) { let x = p.getX(i), y = p.getY(i), z = p.getZ(i); const t = (y + 1) / 2, l = .62 + .42 * Math.sin(Math.min(1, t * 1.15) * Math.PI / 2), r = 1 - .3 * Math.abs(x) ** 4 * (Math.abs(z) * 2) ** 2, c = t > .85 ? 1 - (t - .85) * .8 : 1; p.setXYZ(i, x * l * r * c, y - .12 * x * x * (t > .8 ? 1 : 0) + .05 * Math.sin(x * 7) * t, z * (1.25 - .6 * t) * r - .16 * x * x); } g.computeVertexNormals(); return g; })();
    const dents = [['#2a0c08', '#6d5836', '#8d7c5c'], ['#30100a', '#5a4526', '#7d6a48'], ['#1e0806', '#3c2a16', '#5c4a30'], ['#2a0c08', '#74644a', '#938669']].map(c => teinteD(dentG, ...c)), crocs = [['#2a0c08', '#5e4a2c', '#a29478'], ['#1c0705', '#43311c', '#8c7c60']].map(c => teinteD(croc, ...c));
    for (const [rang, n, dz] of [[0, 26, 0], [1, 24, -.03], [2, 18, -.055]]) for (let i = 0; i < n; i++) for (const [t, y0, sens] of [[h, 0, -1], [b, 0, 1]]) { const u = i / (n - 1) * 2 - 1, A = u * 1.62, m = Math.abs(u), x = (.118 - rang * .02) * Math.sin(A), z = .045 + (.15 + dz) * Math.cos(A), haut = m ** 2 * .03, long = rang || (i * 7 + (sens > 0 ? 3 : 0)) % 7 === 1 || Math.abs(m - .36) < .05; if (rnd() < (rang ? .25 : .07)) continue; const L = rang ? .03 + rnd() * .03 : long ? .044 + rnd() * .022 : 0, w = (.0098 - m * .003) * (.85 + rnd() * .3), H = (.0165 - m * .005) * (.75 + rnd() * .5); t.push([long ? crocs[rnd() * 2 | 0] : dents[rnd() * 4 | 0], null, [x, sens < 0 ? .004 + haut - (long ? L * .32 : H * .55) + .004 : -.056 + haut * .6 + (long ? L * .32 : H * .55), z], [(sens < 0 ? Math.PI : 0) + (rnd() - .5) * (long ? .5 : .22), (sens < 0 ? -1 : 1) * A, (rnd() - .5) * (long ? .4 : .24)], long ? [.0048 + rnd() * .002, L, .0048 + rnd() * .002] : [w, H, .0062]]); }
    // Gencives et plancher de la gueule
    const arc = (y, dy, R) => { const p = []; for (let i = 0; i <= 24; i++) { const A = (i / 12 - 1) * 1.68; p.push(new T.Vector3(R * .118 / .15 * Math.sin(A), y + (i / 12 - 1) ** 2 * dy, .045 + R * Math.cos(A))); } const g = new T.TubeGeometry(new T.CatmullRomCurve3(p), 150, .0095, 10), q = g.attributes.position, m = g.attributes.normal; for (let i = 0; i < q.count; i++) { const k = .0032 * Math.sin(q.getX(i) * 330) + .002 * Math.sin(q.getX(i) * 610 + q.getZ(i) * 420) + .0015 * Math.sin(q.getY(i) * 900); q.setXYZ(i, q.getX(i) + m.getX(i) * k, q.getY(i) + m.getY(i) * k, q.getZ(i) + m.getZ(i) * k); } g.computeVertexNormals(); return g; }, mg = new T.MeshPhongMaterial({ color: 0x1e0506, shininess: 130, specular: 0x6a4040 });
    tete.add(new T.Mesh(arc(.012, .03, .143), mg)); o.machoire.add(new T.Mesh(arc(-.062, .018, .143), mg)); { const f = new T.Mesh(ball(1, 22, 14), new T.MeshPhongMaterial({ color: 0x3a090d, shininess: 110, specular: 0x664040 })); f.scale.set(.112, .022, .15); f.position.set(0, -.078, .045); o.machoire.add(f); }
    const md = new T.MeshPhongMaterial({ vertexColors: true, color: 0xb0a898, shininess: 70, specular: 0x4c463c }); const dh = new T.Mesh(fuse(h), md), db = new T.Mesh(fuse(b), md); tete.add(dh); o.machoire.add(db);
    const lg = new T.Mesh(ball(1, 16, 12), new T.MeshPhongMaterial({ color: 0x7a1420, shininess: 120, specular: 0x886060 })); lg.scale.set(.05, .013, .12); lg.position.set(0, -.05, .07); o.machoire.add(lg);
    { const g = new T.CylinderGeometry(1, 1, 1, 7, 10, true), p = g.attributes.position; for (let i = 0; i < p.count; i++) { const t = p.getY(i) * 2, k = .22 + .78 * t ** 4; p.setX(i, p.getX(i) * k); p.setZ(i, p.getZ(i) * k); } g.computeVertexNormals(); const chairM = new T.MeshPhongMaterial({ color: 0x32080a, shininess: 140, specular: 0x7a4848 }), bave = new T.MeshPhongMaterial({ color: 0x8a7f70, transparent: true, opacity: .42, shininess: 220, specular: 0xffffff, depthWrite: false });
      this.fils = [-1.52, -1.38, -1.25, 1.2, 1.33, 1.5, -.75, -.3, .12, .5, .85].map((A, i) => { const c = Math.abs(A) > 1, m = new T.Mesh(g, c ? chairM : bave), R = .15 - (c ? .004 : .012); m.a = new T.Vector3(.118 / .15 * R * Math.sin(A), .004 + (A / 1.62) ** 2 * .03, .045 + R * Math.cos(A)); const B = A + (i % 3 - 1) * .09; m.b = new T.Vector3(.118 / .15 * R * Math.sin(B), -.05 + (B / 1.62) ** 2 * .018, .045 + R * Math.cos(B)); m.r = c ? .0085 - (i % 3) * .002 : .0016; m.max = c ? .3 : .09 + (i % 4) * .035; m.repos = m.a.distanceTo(m.b); tete.add(m); return m; }); }
    this.gorge = new T.PointLight(0xff3018, 0, .9, 1.3); this.gorge.position.set(0, -.02, .2); tete.add(this.gorge);
    this.pans = []; this.fourrure();
  }
  // Vraie fourrure : des coques superposées où seuls les poils sont gardés, avec des plaques arrachées
  fourrure() {
    if (!Zip.gf) { const g = Zip.geo, c = g.attributes.color, ix = g.index.array, k = []; const bleu = i => c.getZ(i) > c.getX(i) * 1.5; for (let i = 0; i < ix.length; i += 3) if (bleu(ix[i]) && bleu(ix[i + 1]) && bleu(ix[i + 2])) k.push(ix[i], ix[i + 1], ix[i + 2]); const f = Zip.gf = new T.BufferGeometry(); for (const n in g.attributes) f.setAttribute(n, g.attributes[n]); f.setIndex(k); }
    const tel = matchMedia('(pointer:coarse)').matches, N = tel ? 6 : 14; this.poils = [];
    for (let n = 1; n <= N; n++) { const h = n / N, m = new T.MeshPhongMaterial({ vertexColors: true, shininess: 26, specular: 0x20242e }); m.customProgramCacheKey = () => 'poil'; m.onBeforeCompile = s => { s.uniforms.pH = { value: h };
      s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nuniform float pH;varying vec3 vR,vK;').replace('#include <begin_vertex>', `#include <begin_vertex>
        vR=position;vK=normal;float lg=position.y>2.05?.034:.026;vec3 sens=normalize(vec3(sin(position.y*31.+position.x*17.)*.35,-1.,-.75));sens-=normal*dot(sens,normal);transformed+=(normal*pH*(1.-.35*pH)+sens*pH*pH*.95)*lg;`);
      s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>
        uniform float pH;varying vec3 vR,vK;float hh(vec3 p){p=fract(p*.3183099+.1);p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
        float vn(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.-2.*f);return mix(mix(mix(hh(i),hh(i+vec3(1,0,0)),f.x),mix(hh(i+vec3(0,1,0)),hh(i+vec3(1,1,0)),f.x),f.y),mix(mix(hh(i+vec3(0,0,1)),hh(i+vec3(1,0,1)),f.x),mix(hh(i+vec3(0,1,1)),hh(i+vec3(1,1,1)),f.x),f.y),f.z);}`)
        .replace('#include <color_fragment>', `#include <color_fragment>
        vec3 q=vR*230.,ce=floor(q),lo=fract(q)-.5,nn=normalize(vK);float al=hh(ce),pel=smoothstep(.24,.34,vn(vR*6.+4.)),touffe=smoothstep(.2,.75,vn(vR*vec3(46.,20.,46.))),len=(.35+.65*al)*(.45+.75*touffe)*pel;
        lo-=nn*dot(lo,nn);if(pH>len||length(lo)>.62*(1.-pH/len*.75))discard;
        float sg=smoothstep(.56,.72,vn(vR*5.3+2.));diffuseColor.rgb=mix(vec3(dot(diffuseColor.rgb,vec3(.3,.5,.4)))*vec3(.8,.95,1.25),diffuseColor.rgb,.5)*mix(.05,.78,pH*pH)*(.5+.7*al)*(.35+.95*vn(vR*13.));diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.036,.004,.003)*(1.+pH),sg*.92);`); };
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
  // Œil humain, trop ouvert : blanc jauni gorgé de sang, iris délavé, pupille minuscule. L'autre est mort, laiteux
  static texOeil(mort) {
    const cle = mort ? 'tm' : 'te'; if (Zip[cle]) return Zip[cle]; const fait = lueur => { const c = document.createElement('canvas'); c.width = 1024; c.height = 512; const x = c.getContext('2d'), cx = 256, cy = 256, R = 78; x.fillStyle = lueur ? '#000' : '#240608'; x.fillRect(0, 0, 1024, 512);
      const g = x.createRadialGradient(cx, cy, 60, cx, cy, 250), k = lueur ? .16 : 1, C = (r, v, b, a = 1) => `rgba(${r * k | 0},${v * k | 0},${b * k | 0},${a})`; g.addColorStop(0, C(176, 150, 122)); g.addColorStop(.38, C(158, 116, 92)); g.addColorStop(.66, C(116, 40, 32)); g.addColorStop(1, C(40, 6, 8)); x.fillStyle = g; x.fillRect(0, 0, 512, 512); x.lineCap = 'round';
      for (let i = 0; i < 170; i++) { let a = rnd() * 7, r = 250, px = cx + Math.cos(a) * r, py = cy + Math.sin(a) * r, w = 1 + rnd() * 3.6; const fin = 84 + rnd() * 110; x.strokeStyle = C(110 + rnd() * 70, 6 + rnd() * 16, 10, .3 + rnd() * .55); while (r > fin) { r -= 9; a += (rnd() - .5) * .16; const qx = cx + Math.cos(a) * r, qy = cy + Math.sin(a) * r; x.lineWidth = Math.max(.5, w *= .94); x.beginPath(); x.moveTo(px, py); x.lineTo(qx, qy); x.stroke(); px = qx; py = qy; } }
      const q = lueur ? .75 : 1, I = (r, v, b, a = 1) => `rgba(${r * q | 0},${v * q | 0},${b * q | 0},${a})`, i2 = x.createRadialGradient(cx, cy, 8, cx, cy, R); if (mort) { i2.addColorStop(0, I(150, 146, 134)); i2.addColorStop(.6, I(118, 120, 116)); i2.addColorStop(.92, I(70, 60, 56)); i2.addColorStop(1, I(60, 20, 18, 0)); } else { i2.addColorStop(0, I(196, 168, 92)); i2.addColorStop(.35, I(150, 158, 140)); i2.addColorStop(.8, I(74, 92, 98)); i2.addColorStop(.93, I(10, 10, 14)); i2.addColorStop(1, I(40, 8, 8, 0)); } x.fillStyle = i2; x.beginPath(); x.arc(cx, cy, R, 0, 7); x.fill();
      for (let i = 0; i < 150; i++) { const a = i / 150 * 6.283 + rnd() * .03, r1 = 16 + rnd() * 14, r2 = 44 + rnd() * 28; x.lineWidth = .6 + rnd() * 1.5; x.strokeStyle = rnd() < .5 ? I(12, 14, 16, mort ? .1 : .5) : I(210, 206, 176, mort ? .12 : .35); x.beginPath(); x.moveTo(cx + Math.cos(a) * r1, cy + Math.sin(a) * r1); x.lineTo(cx + Math.cos(a + .05) * r2, cy + Math.sin(a + .05) * r2); x.stroke(); }
      if (mort) { x.fillStyle = I(60, 58, 54, .5); x.beginPath(); x.arc(cx, cy, 20, 0, 7); x.fill(); } else { x.fillStyle = '#000'; x.beginPath(); x.arc(cx, cy, 13, 0, 7); x.fill(); }
      const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace; t.anisotropy = 4; return t; }; Zip[cle + 'l'] = fait(true); return Zip[cle] = fait(false);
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
      case 'aveugle': debout(0); q.hy = 1.02; q.hz = -.12; q.pit = -.12; q.dos = -.08; q.cou = -.1; q.tx = -.2 + s(t * 33) * .06; q.tz = s(t * 21) * .3; q.p[0].z = .24; q.p[1].z = -.26; q.m.forEach((m, i) => m.set((i ? -1 : 1) * .16, 2.12 + s(t * 29 + i) * .03, .34)); q.main = -1.6; q.doigts = .5; break;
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
    const tic = Math.sin(T1 * 1.3) > .95 || Math.sin(T1 * .71 + 2) > .985 ? Math.sin(T1 * 90) * .2 : 0; // tics nerveux : tout chez lui va trop vite
    o.cou1.rotation.set(q.cou, ry * .3, 0); o.cou2.rotation.set(q.cou, ry * .3, q.tz * .3); o.tete.rotation.set(q.cou * .3 + q.tx + rx + this.cri * Math.sin(T1 * 55) * .05, q.ty + ry * .4 + tic, q.tz + tic);
    const g = Math.max(0, this.gueule + this.cri * .06 * Math.sin(T1 * 47)); o.machoire.rotation.set(g * .95, 0, this.cri * Math.sin(T1 * 33) * .04); this.gorge.intensity = .14 * g; this.piquants.morphTargetInfluences[0] = this.herisse;
    this.yeux.forEach((y, i) => y.rotation.set(-this.oeil[1] + Math.sin(T1 * 23) * .012, this.oeil[0] + Math.sin(T1 * 31 + i) * .015, 0)); this.pans.forEach((p, i) => p.rotation.set((q.pit * 1.05 + q.cou + q.dos * 3) * -1 + .12 + Math.sin(T1 * 2.3 + i) * .06 + (this.mode === 'galop' ? 1.0 + Math.sin(T1 * 17 + i * 2) * .15 : 0), 0, (i ? 1 : -1) * .12));
    { const mp = o.machoire, a2 = new T.Vector3(), d2 = new T.Vector3(), hautV = Zip.hautV ||= new T.Vector3(0, 1, 0); for (const m of this.fils) { a2.copy(m.b).applyEuler(mp.rotation).add(mp.position); d2.subVectors(m.a, a2); const l = d2.length(); m.visible = l < m.max; if (!m.visible) continue; m.position.copy(a2).addScaledVector(d2, .5); m.quaternion.setFromUnitVectors(hautV, d2.divideScalar(l)); const e = m.r * Math.min(1, Math.sqrt(m.repos / l)); m.scale.set(e, l, e); } }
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
