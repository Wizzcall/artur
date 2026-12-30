// LE CHAPERON : corps de loup décharné, cape rouge, visage de poupée fendu qui s'ouvre sur la gueule.
// Animation par points d'appui : pieds et mains se posent vraiment au sol.
const lerpA = (a, b, t) => a + (b - a) * t;
class Chaperon {
  constructor(scene) {
    const dec = (s, A) => new A(Uint8Array.from(atob(s), c => c.charCodeAt(0)).buffer);
    if (!Chaperon.geo) {
      const g = Chaperon.geo = new T.BufferGeometry(), p = Float32Array.from(dec(CORPS.p, Int16Array), v => v / 10000);
      g.setAttribute('position', new T.BufferAttribute(p, 3)); g.setAttribute('normal', new T.BufferAttribute(dec(CORPS.n, Int8Array), 3, true));
      const c = Float32Array.from(dec(CORPS.c, Uint8Array), v => Math.pow(v / 255, 2.2)); g.setAttribute('color', new T.BufferAttribute(c, 3));
      g.setAttribute('skinIndex', new T.BufferAttribute(dec(CORPS.i, Uint8Array), 4)); g.setAttribute('skinWeight', new T.BufferAttribute(dec(CORPS.w, Uint8Array), 4, true));
      g.setIndex(new T.BufferAttribute(dec(CORPS.t, Uint16Array), 1));
    }
    this.root = new T.Group(); scene.add(this.root); this.o = {}; const l = [];
    for (const [n, p, x] of CORPS.os) { const b = new T.Bone(), q = p < 0 ? [0, 0, 0] : CORPS.os[p][2]; b.position.set(x[0] - q[0], x[1] - q[1], x[2] - q[2]); b.rest = b.position.clone(); this.o[n] = b; l.push(b); (p < 0 ? this.root : l[p]).add(b); }
    this.peau = new T.SkinnedMesh(Chaperon.geo, Chaperon.matPeau()); this.root.add(this.peau); this.root.updateMatrixWorld(true); this.peau.bind(new T.Skeleton(l));
    this.peau.castShadow = this.peau.receiveShadow = true; this.peau.frustumCulled = false;
    this.fairetete();
    this.ph = 0; this.t = Math.random() * 9; this.mode = 'marche'; this.k = 0; this.regard = [0, 0]; this.ouvert = 0; this.cri = 0; this.q = null; this.vite = 7; this.oeil = [0, 0];
  }
  static matPeau() {
    const m = new T.MeshPhongMaterial({ vertexColors: true, shininess: 46, specular: 0x5a5250 });
    m.onBeforeCompile = s => {
      s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vR;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvR=position;');
      s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>
        varying vec3 vR;float hh(vec3 p){p=fract(p*.3183099+.1);p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
        float vn(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.-2.*f);return mix(mix(mix(hh(i),hh(i+vec3(1,0,0)),f.x),mix(hh(i+vec3(0,1,0)),hh(i+vec3(1,1,0)),f.x),f.y),mix(mix(hh(i+vec3(0,0,1)),hh(i+vec3(1,0,1)),f.x),mix(hh(i+vec3(0,1,1)),hh(i+vec3(1,1,1)),f.x),f.y),f.z);}
        float veine;`)
        .replace('#include <color_fragment>', `#include <color_fragment>
        vec3 w=vR*vec3(1.,.55,1.)+.03*vec3(vn(vR*21.),vn(vR*19.+5.),vn(vR*23.+9.));veine=smoothstep(.085,.0,abs(vn(w*24.)-.5))*smoothstep(.35,.7,vn(vR*7.+3.));
        float tache=vn(vR*11.)*.6+vn(vR*37.)*.4;diffuseColor.rgb*=mix(.62,1.22,tache);diffuseColor.rgb=mix(diffuseColor.rgb,diffuseColor.rgb*vec3(.42,.32,.5),veine*.75);`)
        .replace('#include <normal_fragment_maps>', `#include <normal_fragment_maps>
        {float h=veine*.0016+vn(vR*vec3(120.,50.,120.))*.0008+vn(vR*vec3(46.,95.,46.))*.0030;vec3 X=dFdx(-vViewPosition),Y=dFdy(-vViewPosition);vec3 a=cross(Y,normal),b=cross(normal,X);float D=dot(X,a);
        normal=normalize(abs(D)*normal-sign(D)*(dFdx(h)*a+dFdy(h)*b));}`)
        .replace('#include <opaque_fragment>', `float bord=pow(1.-saturate(dot(normal,normalize(vViewPosition))),3.);outgoingLight+=bord*.05*diffuseColor.rgb+bord*specularStrength*.004;
        #include <opaque_fragment>`);
    };
    return m;
  }
  static tissu(double = true) {
    const m = new T.MeshPhongMaterial({ vertexColors: true, side: double ? T.DoubleSide : T.FrontSide, shininess: 12, specular: 0x2a0c0a });
    m.onBeforeCompile = s => {
      s.uniforms.temps = Chaperon.temps; s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vR;uniform float temps;').replace('#include <begin_vertex>', `#include <begin_vertex>
        vR=position;float bas=clamp((1.9-position.y)*.8,0.,1.)*step(.5,position.y);transformed+=normal*bas*.035*sin(position.x*9.+position.y*5.-temps*3.1);`);
      s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nvarying vec3 vR;float hh(vec3 p){p=fract(p*.3183099+.1);p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}float vn(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.-2.*f);return mix(mix(mix(hh(i),hh(i+vec3(1,0,0)),f.x),mix(hh(i+vec3(0,1,0)),hh(i+vec3(1,1,0)),f.x),f.y),mix(mix(hh(i+vec3(0,0,1)),hh(i+vec3(1,0,1)),f.x),mix(hh(i+vec3(0,1,1)),hh(i+vec3(1,1,1)),f.x),f.y),f.z);}')
        .replace('#include <color_fragment>', '#include <color_fragment>\ndiffuseColor.rgb*=mix(.45,1.2,vn(vR*9.)*.6+vn(vR*31.)*.4)*(.82+.18*sin(vR.y*900.)*sin(vR.x*900.));');
    };
    return m;
  }
  static grille(nu, nv, f) {
    const P = [], C = [], U = [], I = []; for (let j = 0; j <= nv; j++) for (let i = 0; i <= nu; i++) { const [p, c] = f(i / nu, j / nv); P.push(...p); C.push(...c); U.push(i / nu, 1 - j / nv); if (i && j) { const a = j * (nu + 1) + i, d = a - nu - 1; I.push(d - 1, a - 1, a, d - 1, a, d); } }
    const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(P, 3)); g.setAttribute('color', new T.Float32BufferAttribute(C, 3)); g.setAttribute('uv', new T.Float32BufferAttribute(U, 2)); g.setIndex(I); g.computeVertexNormals(); return g;
  }
  static texVisage() {
    return Chaperon.tv ||= canvasTex(1024, 1024, (x, w) => {
      x.fillStyle = '#e6d9cb'; x.fillRect(0, 0, w, w);
      for (let i = 0; i < 900; i++) { x.fillStyle = `rgba(90,60,45,${rnd() * .07})`; x.beginPath(); x.arc(rnd() * w, rnd() * w, 2 + rnd() * 26, 0, 7); x.fill(); }
      for (const s of [-1, 1]) {
        let g = x.createRadialGradient(512 + s * 235, 600, 5, 512 + s * 235, 600, 130); g.addColorStop(0, 'rgba(190,40,40,.75)'); g.addColorStop(1, 'rgba(190,40,40,0)'); x.fillStyle = g; x.fillRect(0, 440, w, 330);
        g = x.createRadialGradient(512 + s * 200, 425, 60, 512 + s * 200, 425, 165); g.addColorStop(0, '#120506'); g.addColorStop(.45, 'rgba(50,14,16,.85)'); g.addColorStop(1, 'rgba(60,20,20,0)'); x.fillStyle = g; x.fillRect(0, 240, w, 380);
        x.strokeStyle = '#4a3022'; x.lineWidth = 13; x.lineCap = 'round'; x.beginPath(); x.moveTo(512 + s * 95, 262); x.quadraticCurveTo(512 + s * 215, 205, 512 + s * 330, 285); x.stroke();
        x.strokeStyle = '#1a0a08'; x.lineWidth = 6; for (let k = 0; k < 7; k++) { const a = -.5 - k * .33; x.beginPath(); x.moveTo(512 + s * 200 + Math.cos(a) * 118 * s, 425 + Math.sin(a) * 108); x.lineTo(512 + s * 200 + Math.cos(a) * 160 * s, 425 + Math.sin(a) * 150); x.stroke(); }
        x.strokeStyle = 'rgba(12,2,3,.9)'; x.lineWidth = 9; x.beginPath(); x.moveTo(512 + s * 185, 520); x.bezierCurveTo(512 + s * 170, 620, 512 + s * 205, 700, 512 + s * 180, 850); x.stroke();
      }
      x.fillStyle = '#9c0f18'; x.beginPath(); x.moveTo(400, 770); x.quadraticCurveTo(470, 728, 512, 752); x.quadraticCurveTo(554, 728, 624, 770); x.quadraticCurveTo(512, 850, 400, 770); x.fill();
      x.strokeStyle = '#2a0508'; x.lineWidth = 6; x.beginPath(); x.moveTo(340, 735); x.quadraticCurveTo(512, 830, 684, 735); x.stroke();
      x.lineWidth = 3; for (let i = 0; i < 17; i++) { let a = 512 + (rnd() - .5) * 260, b = rnd() * w; x.strokeStyle = `rgba(30,12,10,${.4 + rnd() * .5})`; x.beginPath(); x.moveTo(512, b); for (let k = 0; k < 6; k++) { x.lineTo(a, b); a += (a > 512 ? 1 : -1) * rnd() * 60; b += (rnd() - .5) * 90; } x.stroke(); }
      const g = x.createLinearGradient(440, 0, 584, 0); g.addColorStop(0, 'rgba(60,8,10,0)'); g.addColorStop(.5, 'rgba(40,2,4,.95)'); g.addColorStop(1, 'rgba(60,8,10,0)'); x.fillStyle = g; x.fillRect(440, 0, 144, w);
      x.strokeStyle = '#150a08'; x.lineWidth = 7; for (let y = 60; y < 1000; y += 74) { x.beginPath(); x.moveTo(462, y - 8 + rnd() * 16); x.lineTo(562, y - 8 + rnd() * 16); x.stroke(); }
    });
  }
  static texOeil() {
    return Chaperon.to ||= canvasTex(256, 256, (x, w) => {
      x.fillStyle = '#d9cbb0'; x.fillRect(0, 0, w, w); x.strokeStyle = 'rgba(150,20,20,.6)'; for (let i = 0; i < 40; i++) { let a = i / 40 * 256, b = 20 + rnd() * 30; x.lineWidth = 1 + rnd(); x.beginPath(); x.moveTo(a, b); for (let k = 0; k < 5; k++) x.lineTo(a += rnd() * 12 - 6, b += 12); x.stroke(); }
      const g = x.createRadialGradient(64, 128, 4, 64, 128, 34); g.addColorStop(0, '#fff2a0'); g.addColorStop(.6, '#e09a10'); g.addColorStop(1, '#5a2a00'); x.fillStyle = g; x.beginPath(); x.ellipse(64, 128, 30, 48, 0, 0, 7); x.fill();
      x.fillStyle = '#000'; x.beginPath(); x.ellipse(64, 128, 6, 34, 0, 0, 7); x.fill();
    });
  }
  fairetete() {
    const tete = this.o.tete, G = Chaperon.grille, rouge = (k, r = 1) => [.46 * k * r, .012 * k, .016 * k];
    // Capuche pointue
    const cap = G(64, 26, (u, v) => {
      const a = lerpA(-1.12, Math.PI + 1.12, u), pli = Math.cos(u * 46 + v * 5) * .007 * (.3 + v) + Math.sin(u * 17 + v * 9) * .006, r = Math.pow(Math.max(0, 1 - Math.pow(v, 2.4)), .62), ev = 1 + .13 * Math.sin(v * 2.6), bas = Math.sin(a) < 0 ? 1 + .25 * -Math.sin(a) : 1;
      const bord = v < .06 ? .014 : 0; return [[Math.cos(a) * (.182 * ev * r + pli + bord), .09 + v * v * .2 + Math.sin(a) * ((.262 * ev * r + pli) * bas + bord), .205 - v * .56 + Math.sin(a) * .035 * (1 - v)], v < .05 ? rouge(1.35) : rouge(.7 + .35 * Math.cos(u * 46 + v * 5) + .1)];
    }); this.capuche = new T.Mesh(cap, Chaperon.tissu()); this.capuche.castShadow = true; this.capuche.frustumCulled = false; tete.add(this.capuche);
    // Nœud sous le menton
    tete.add(new T.Mesh(fuse([[ball(.03), '#a30d14', [0, -.19, .22]], ...[-1, 1].flatMap(s => [[ball(.045), '#8c0b12', [s * .06, -.18, .22], [0, 0, s * .35], [1.2, .6, .35]], [cyl(.012, .022, .2, 8), '#8c0b12', [s * .035, -.3, .225], [0, 0, s * .16], [1, 1, .4]]])]), matVC));
    // Tresses
    this.tresses = [-1, 1].map(s => { const g = new T.Group(), p = []; g.position.set(s * .125, -.05, .2); for (let i = 0; i < 15; i++) { const y = -i * .032, r = .023 * (1 - i * .025); for (const k of [-1, 1]) p.push([ball(r, 9, 7), i % 3 ? '#a8843c' : '#8d6c2c', [k * .012, y + k * .007, 0], [0, 0, k * .6], [.95, 1.35, .9]]); } p.push([cyl(.02, .016, .03, 10), '#a30d14', [0, -.49, 0]], [new T.ConeGeometry(.02, .09, 9), '#a8843c', [0, -.54, 0], [Math.PI, 0, 0]]); const m = new T.Mesh(fuse(p), matVC); m.castShadow = true; g.add(m); tete.add(g); return g; });
    // Visage de poupée, deux moitiés sur charnières
    const mv = new T.MeshPhongMaterial({ map: Chaperon.texVisage(), side: T.DoubleSide, shininess: 95, specular: 0x55504a }), bo = (x, y, w) => Math.exp(-(x * x + y * y) / w);
    this.volets = [-1, 1].map(s => {
      const piv = new T.Group(); piv.position.set(s * .142, .09, .1); const g = G(30, 56, (u, v) => {
        const X = s * u, Y = 1 - 2 * v, e = Math.sqrt(Math.max(0, 1 - Y * Y * .94)), larg = .146 * Math.pow(e, .72) * (Y < 0 ? 1 + Y * .22 : 1), x = X * larg, xx = x / .146;
        let z = .085 + .115 * Math.sqrt(Math.max(0, 1 - xx * xx * .92)) * Math.sqrt(Math.max(0, 1 - Y * Y * .8)); z += .03 * bo(xx, Y + .2, .012) + .016 * bo(xx, Y, .02) + .014 * bo(Math.abs(xx) - .5, Y + .28, .05) + .014 * bo(xx, Y + .55, .02) + .012 * bo(xx, Y + .82, .03) - .034 * bo(Math.abs(xx) - .4, Y - .14, .035) - .008 * bo(xx, Y + .46, .004);
        z -= u < .03 ? .008 : 0; return [[x - piv.position.x, Y * .205, z - .1], [1, 1, 1]];
      }); const uv = g.attributes.uv, p = g.attributes.position; for (let i = 0; i < uv.count; i++) uv.setXY(i, .5 + (p.getX(i) + piv.position.x) / .3, .5 + p.getY(i) / .42);
      if (s < 0) { const I = g.index.array; for (let i = 0; i < I.length; i += 3) [I[i], I[i + 1]] = [I[i + 1], I[i]]; g.computeVertexNormals(); }
      const m = new T.Mesh(g, mv); m.castShadow = true; m.frustumCulled = false; piv.add(m);
      const o = new T.Mesh(ball(.039, 24, 18), new T.MeshPhongMaterial({ map: Chaperon.texOeil(), emissive: 0xffffff, emissiveMap: Chaperon.texOeil(), emissiveIntensity: .55, shininess: 140, specular: 0xffffff })); o.position.set(s * .06 - piv.position.x, .033, .062); piv.add(o); piv.oeil = o; tete.add(piv); return piv;
    });
    // La gueule : couronnes de crocs, langue
    const d = [], cr = new T.ConeGeometry(1, 1, 9);
    for (let r = 0; r < 5; r++) { const n = 17 + r * 2 - (r > 2 ? 6 : 0); for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2 + r * .3, R = 1 - r * .16, grand = r === 0 && Math.abs(Math.sin(a)) > .55 ? 1.9 : 1, L = (.05 - r * .006) * grand * (.75 + rnd() * .5), px = Math.cos(a) * .098 * R, py = .09 + Math.sin(a) * .172 * R; d.push([cr, ['#d8caa2', '#c4b184', '#b19c6e'][r % 3], [px * (1 - L * 2.2), py + (.09 - py) * L * 2.2, .15 - r * .036], [-.5 * Math.sin(a), .5 * Math.cos(a), a + Math.PI / 2 + (rnd() - .5) * .3], [.0085 * (grand > 1 ? 1.35 : 1), L, .0085 * (grand > 1 ? 1.35 : 1)]]); } }
    this.dents = new T.Mesh(fuse(d), new T.MeshPhongMaterial({ vertexColors: true, shininess: 110, specular: 0x887f6a })); tete.add(this.dents);
    this.langue = new T.Group(); this.langue.position.set(0, .0, .06); let par = this.langue; this.anneaux = []; for (let i = 0; i < 8; i++) { const g = new T.Group(); g.position.z = i ? .042 : 0; g.add(new T.Mesh(ball(.036 - i * .0032, 14, 10), Chaperon.ml ||= new T.MeshPhongMaterial({ color: 0x8c1420, shininess: 130, specular: 0x996666 }))); g.children[0].scale.set(1, .42, 1); par.add(g); par = g; this.anneaux.push(g); } tete.add(this.langue);
    this.gorge = new T.PointLight(0xff5030, 0, 1.1, 1.3); this.gorge.position.set(0, .1, .13); tete.add(this.gorge);
    const L = this.light = new T.SpotLight(0xffdc8a, 0, 17, .5, .7, 1.4); L.position.set(0, .12, .36); L.target.position.set(0, -.25, 6); L.castShadow = true; L.shadow.mapSize.set(512, 512); L.shadow.bias = -.004; L.shadow.camera.near = .25; tete.add(L, L.target);
    // Cape accrochée au dos
    const ng = G(60, 44, (u, v) => { const a = lerpA(-.5, Math.PI + .5, u), y = 2.13 - v * 1.5 - (v > .9 ? Math.abs(Math.sin(u * 40) * Math.sin(u * 17)) * .13 * (v - .9) * 10 : 0), l = v < .14 ? lerpA(.1, .275, Math.sqrt(v / .14)) : .275 + (v - .14) * .17, pr = v < .14 ? lerpA(.1, .16, v / .14) : .16 + (v - .14) * .17, pli = Math.cos(u * 40 + Math.sin(v * 4)) * .024 * Math.min(1, v * 3); return [[Math.cos(a) * (l + pli), y, .03 - Math.sin(a) * (pr + pli) - (v > .1 ? .02 : 0)], rouge(.62 + .4 * Math.cos(u * 40 + Math.sin(v * 4)) * Math.min(1, v * 3) - v * .15)]; });
    const n = ng.attributes.position.count, si = new Uint8Array(n * 4), sw = new Float32Array(n * 4), et = [['torse', 1.92], ['dos2', 1.68], ['dos1', 1.46], ['bassin', 1.2]], idx = et.map(e => CORPS.os.findIndex(o => o[0] === e[0]));
    for (let i = 0; i < n; i++) { const y = ng.attributes.position.getY(i); let k = 0; while (k < 3 && y < et[k + 1][1]) k++; const k2 = Math.min(3, k + 1), t = k === k2 ? 0 : Math.min(1, Math.max(0, (et[k][1] - y) / (et[k][1] - et[k2][1]))); si[i * 4] = idx[k]; si[i * 4 + 1] = idx[k2]; sw[i * 4] = 1 - t; sw[i * 4 + 1] = t; }
    ng.setAttribute('skinIndex', new T.BufferAttribute(si, 4)); ng.setAttribute('skinWeight', new T.BufferAttribute(sw, 4)); this.cape = new T.SkinnedMesh(ng, Chaperon.tissu()); this.cape.castShadow = true; this.cape.frustumCulled = false; this.root.add(this.cape); this.cape.bind(this.peau.skeleton, new T.Matrix4());
    // Panier de mère-grand
    const pp = [], osier = ['#6b4a26', '#7d5a30']; for (let j = 0; j < 7; j++) pp.push([new T.TorusGeometry(.1 + j * .008, .012, 6, 26), osier[j & 1], [0, -.34 + j * .022, 0], [Math.PI / 2, 0, 0], [1.25, 1, 1]]); pp.push([new T.TorusGeometry(.17, .01, 7, 24, Math.PI), '#5a3c1e', [0, -.2, 0]], [cyl(.12, .1, .02, 20), '#3a2814', [0, -.34, 0], [0, 0, 0], [1.25, 1, 1]], [ball(.13, 16, 8), '#c8c0b0', [0, -.2, 0], [0, 0, 0], [1.15, .35, .9]]);
    this.panier = new T.Mesh(fuse(pp), matVC); this.panier.castShadow = true; this.o.mainG.add(this.panier);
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
      case 'galop': quatre(.55, .92); break;
      case 'rampe': quatre(.3, .8); q.ty = s(t * .8) * .5; q.tz = s(t * .5) * .35; break;
      case 'renifle': debout(0); q.hy = .98; q.hz = -.15; q.pit = .42; q.dos = .16; q.cou = -.02; q.ty = s(t * 1.3) * .28; q.tz = s(t * .8) * .45; q.m.forEach((m, i) => m.set((i ? -1 : 1) * .52, 1.55 + s(t * 2 + i * 2) * .07, .5)); q.doigts = -.2 + s(t * 5) * .2; q.main = -1.4; break;
      case 'attaque': debout(0); q.hy = 1.0; q.pit = .5; q.dos = .1; q.cou = -.16; q.tx = s(t * 40) * .07; q.tz = s(t * 27) * .16; q.m.forEach((m, i) => m.set((i ? -1 : 1) * .34, 1.55, .95)); q.main = -1.3; q.doigts = .4; break;
      case 'ticket': debout(0); q.pit = .35; q.dos = .14; q.cou = .05; q.tz = .25; q.m[0].set(.4, .85, .2); q.m[1].set(-.12, 1.38 + Math.max(0, s(t * 5)) * .03, .72); q.main = -1; q.doigts = .7; break;
      case 'sort': quatre(.26, 1.02); q.hz = -.75; q.pit = 1.28 - k * .2; q.m.forEach((m, i) => { const a = s(t * 2.1 + i * Math.PI); m.set((i ? -1 : 1) * .62, .14 + Math.max(0, a) * .3, .72 + a * .3); }); q.cou = -.5; break;
      case 'assise': case 'applaud': { q.hy = .56; q.hz = .02; q.pit = .02; q.dos = .13; q.cou = .1; q.tz = .16; q.pole = .4; for (const [i, c] of [[0, 1], [1, -1]]) { q.p[i] = V(c * .2, .1, .52); const e = this.mode === 'applaud' ? .035 + .17 * Math.abs(s(ph * Math.PI)) : .06; q.m[i] = V(c * e, .98, .56); } q.main = -1.2; q.doigts = .05; } break;
    }
    return q;
  }
  anime(dt) {
    this.t += dt; const v = this.voulu(), a = 1 - Math.exp(-dt * this.vite), o = this.o;
    if (!this.q) this.q = v; const q = this.q;
    for (const n in v) if (typeof v[n] === 'number') q[n] += (v[n] - q[n]) * a; else v[n].forEach((x, i) => q[n][i].lerp(x, Math.min(1, a * (n === 'p' ? 2.2 : 1.6))));
    const [rx, ry] = this.regard;
    o.bassin.position.set(0, q.hy, q.hz); o.bassin.rotation.set(q.pit * .45, q.gx, 0); o.dos1.rotation.set(q.pit * .25 + q.dos, -q.gx * .5, 0); o.dos2.rotation.set(q.pit * .2 + q.dos, -q.gx, 0); o.torse.rotation.set(q.pit * .1 + q.dos, 0, 0);
    o.cou1.rotation.set(q.cou, ry * .3, 0); o.cou2.rotation.set(q.cou, ry * .3, q.tz * .3); o.tete.rotation.set(q.cou * .3 + q.tx + rx + this.cri * Math.sin(this.t * 55) * .04, q.ty + ry * .4, q.tz);
    const op = Math.max(0, this.ouvert + this.cri * .06 * Math.sin(this.t * 47)), T1 = this.t; Chaperon.temps.value = T1;
    this.volets.forEach((p, i) => { const s = i ? 1 : -1; p.rotation.set(0, s * op * 1.75, s * op * -.12); p.oeil.rotation.set(-this.oeil[1], this.oeil[0] - s * op * 1.2, 0); }); this.dents.visible = this.langue.visible = op > .03;
    this.anneaux.forEach((g, i) => { g.rotation.set(op * (.16 + i * .035) * (i ? 1 : -.6) + Math.sin(T1 * 6 - i * .7) * .07 * op, Math.sin(T1 * 4.3 - i * .6) * .1 * op, 0); g.position.z = i ? .012 + .036 * op : 0; });
    this.tresses.forEach((g, i) => g.rotation.set(-(q.pit * .9 + q.cou * 2.3 + q.dos * 3 + q.tx) + Math.sin(T1 * 2 + i) * .06, 0, -q.tz * .8 + Math.sin(T1 * 1.6 + i * 2) * .05));
    this.panier.visible = !['galop', 'rampe', 'sort', 'attaque', 'applaud', 'renifle'].includes(this.mode);
    for (const [c, s] of [['G', 1], ['D', -1]]) { o['petitA' + c].rotation.set(0, s * (-.12 + op * .75), s * op * .12 + Math.sin(this.t * 9 + s) * .02); o['petitB' + c].rotation.set(0, s * (-.1 + op * .3), 0); }
    this.root.updateMatrixWorld(true);
    ['G', 'D'].forEach((c, i) => {
      const s = i ? -1 : 1;
      this.appui('cuisse' + c, 'tibia' + c, 'pied' + c, q.p[i], [s * (.1 + q.pole * .75), q.pole * .5, 1], [0, 0, 0]);
      this.appui('bras' + c, 'avant' + c, 'main' + c, q.m[i], [s * (.7 + q.pole * .4), -.1 + q.pole * .9, -1 + q.pole * .8], [q.main, 0, 0]);
      for (let f = 0; f < 4; f++) { const e = q.doigts + Math.sin(this.t * 1.6 + f * .9 + i) * .05; o[`d${f}a` + c].rotation.set(-e * .7, 0, s * (f - 1.5) * .02); o[`d${f}b` + c].rotation.set(-e, 0, 0); o[`d${f}c` + c].rotation.set(-e * .9, 0, 0); }
    });
    this.gorge.intensity = .22 * op; this.light.intensity = this.eteint ? 0 : 34 * (1 - op * .45); this.panier.quaternion.copy(o.mainG.getWorldQuaternion(new T.Quaternion()).invert()).multiply(this.root.getWorldQuaternion(new T.Quaternion()));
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
Chaperon.temps = { value: 0 };
