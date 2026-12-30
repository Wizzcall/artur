// DERNIÈRE SÉANCE : lieux, poursuite, mise en scène et commandes.
{
const $ = id => document.getElementById(id), V = (x = 0, y = 0, z = 0) => new T.Vector3(x, y, z);
const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v)), lerp = (a, b, t) => a + (b - a) * t, ease = t => t * t * (3 - 2 * t);
const wrap = a => Math.atan2(Math.sin(a), Math.cos(a));
const touch = matchMedia('(pointer:coarse)').matches, calm = matchMedia('(prefers-reduced-motion:reduce)').matches;
const store = { get(k) { try { return localStorage.getItem('ds.' + k); } catch { return null; } }, set(k, v) { try { localStorage.setItem('ds.' + k, v); } catch {} } };

// ---------- Rendu ----------
const R3 = new T.WebGLRenderer({ canvas: $('c'), antialias: false, powerPreference: 'high-performance' });
R3.shadowMap.enabled = true; R3.shadowMap.type = T.PCFShadowMap; R3.outputColorSpace = T.LinearSRGBColorSpace;
const cam = new T.PerspectiveCamera(75, 1, .06, 70), filmCam = new T.PerspectiveCamera(52, 2, .06, 60);
const mk = (w, h) => new T.WebGLRenderTarget(w, h, { type: T.HalfFloatType, samples: 0 });
const rt = mk(4, 4), filmRT = mk(576, 288);
let quality = 1;
const oldFilm = `
float h1(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
vec3 mono(vec3 c){float l=dot(c,vec3(.35,.5,.15));float red=smoothstep(.42,.6,(c.r-max(c.g,c.b)*1.9)/(c.r+.0008));return mix(vec3(l)*vec3(1.06,1.,.9),vec3(c.r*1.5,c.g*.3,c.b*.3),red);}
float scratch(vec2 u,float t){float f=floor(t*12.);float a=h1(vec2(f,1.)),b=h1(vec2(floor(t*5.),2.));return smoothstep(.0015,.0,abs(u.x-a))*.35*step(.45,b)+smoothstep(.012,.0,length((u-vec2(h1(vec2(f,3.)),h1(vec2(f,4.))))*vec2(1.6,1.)))*step(.7,a)*.7;}`;
const post = new T.ShaderMaterial({
  uniforms: { map: { value: rt.texture }, t: { value: 0 }, old: { value: 0 }, black: { value: 1 }, flash: { value: 0 }, warp: { value: 0 }, fear: { value: 0 }, iris: { value: 2 }, asp: { value: 1 }, expo: { value: 1.25 } },
  vertexShader: 'varying vec2 u;void main(){u=uv;gl_Position=vec4(position.xy,0.,1.);}',
  fragmentShader: `varying vec2 u;uniform sampler2D map;uniform float t,old,black,flash,warp,fear,iris,asp,expo;${oldFilm}
  void main(){vec2 p=u,c=u-.5;float r=length(c);
    p+=c*warp*.35*sin(r*26.-t*9.)*(1.-r);p.y+=old*(h1(vec2(floor(t*12.),9.))-.5)*.0025;
    float ab=.0012+warp*.02+fear*.006*r;
    vec3 k=vec3(texture2D(map,p+c*ab).r,texture2D(map,p).g,texture2D(map,p-c*ab).b);
    k=mix(k,mono(k),old);
    k*=expo*(1.-old*.1*h1(vec2(floor(t*12.),5.)));
    k=clamp((k*(2.51*k+.03))/(k*(2.43*k+.59)+.14),0.,1.);
    k=pow(k,vec3(1./2.2));
    k*=1.-smoothstep(.3,.95,r)*(.62+fear*.5);
    k=mix(k,k*vec3(1.1,.72,.7),fear*.55);
    k+=(h1(u*917.+fract(t)*31.)-.5)*(.045+old*.075);
    k-=old*scratch(u,t)*.5;
    k=mix(k,vec3(1.,.96,.88),flash);
    k*=1.-black;k*=smoothstep(iris,iris-.015,length(c*vec2(asp,1.)));
    gl_FragColor=vec4(k,1.);}`, depthTest: false, depthWrite: false });
const quad = new T.Mesh(new T.PlaneGeometry(2, 2), post); quad.frustumCulled = false; const postScene = new T.Scene(); postScene.add(quad);
const U = post.uniforms;
function resize() {
  const w = innerWidth || 1, h = innerHeight || 1, d = Math.min(devicePixelRatio || 1, touch ? 1.6 : 1.5) * quality;
  R3.setPixelRatio(d); R3.setSize(w, h, false); rt.setSize(Math.max(2, w * d | 0), Math.max(2, h * d | 0));
  cam.aspect = w / h; cam.fov = w < h ? 84 : 66; cam.updateProjectionMatrix(); U.asp.value = w / h;
}
addEventListener('resize', resize);

// ---------- Monde sur grille : collisions, vue, chemins ----------
class Monde {
  constructor(rows, cell) {
    this.g = rows; this.c = cell; this.h = rows.length; this.w = rows[0].length; this.boxes = []; this.scene = new T.Scene(); this.floor = () => 0;
  }
  at(i, j) { return this.g[j]?.[i] ?? '#'; }
  open(i, j) { return this.at(i, j) !== '#'; }
  pos(i, j) { return V((i + .5 - this.w / 2) * this.c, 0, (j + .5 - this.h / 2) * this.c); }
  cell(p) { return [Math.floor(p.x / this.c + this.w / 2), Math.floor(p.z / this.c + this.h / 2)]; }
  collide(p, r) {
    const [ci, cj] = this.cell(p), push = (x0, z0, x1, z1) => {
      const nx = clamp(p.x, x0, x1), nz = clamp(p.z, z0, z1), dx = p.x - nx, dz = p.z - nz, d = Math.hypot(dx, dz);
      if (d < r && d > 1e-5) { p.x = nx + dx / d * r; p.z = nz + dz / d * r; }
    };
    for (let j = cj - 1; j <= cj + 1; j++) for (let i = ci - 1; i <= ci + 1; i++) if (!this.open(i, j)) {
      const x = (i - this.w / 2) * this.c, z = (j - this.h / 2) * this.c; push(x, z, x + this.c, z + this.c);
    }
    for (const b of this.boxes) push(...b);
  }
  sees(a, b) {
    const n = Math.ceil(a.distanceTo(b) / .25);
    for (let k = 1; k < n; k++) { const t = k / n; if (!this.open(...this.cell({ x: lerp(a.x, b.x, t), z: lerp(a.z, b.z, t) }))) return false; }
    return true;
  }
  path(a, b) {
    const s = this.cell(a), e = this.cell(b), key = (i, j) => j * this.w + i, from = new Map([[key(...s), null]]), q = [s];
    for (let n = 0; n < q.length; n++) {
      const [i, j] = q[n];
      if (i === e[0] && j === e[1]) { const out = []; let k = key(i, j); while (from.get(k) !== null) { out.unshift([k % this.w, k / this.w | 0]); k = from.get(k); } return out; }
      for (const [x, y] of [[i + 1, j], [i - 1, j], [i, j + 1], [i, j - 1]]) if (this.open(x, y) && !from.has(key(x, y))) { from.set(key(x, y), key(i, j)); q.push([x, y]); }
    }
    return [];
  }
}
const add = (sc, geo, mat, p, ry = 0) => { const m = new T.Mesh(geo, mat); m.position.copy(p); m.rotation.y = ry; sc.add(m); return m; };
const lam = o => new T.MeshLambertMaterial(o);

// ---------- La salle ----------
const salleRows = [...Array(30).keys()].map(j => {
  if (j === 0 || j === 29) return '#'.repeat(23);
  const seat = j >= 8 && j <= 24 && j % 2 === 0;
  return '#' + [...Array(21).keys()].map(k => seat && ((k >= 2 && k <= 8) || (k >= 12 && k <= 18)) ? '#' : '.').join('') + '#';
});
const salle = new Monde(salleRows, .8);
salle.floor = z => z < -8.8 ? .6 : z < -8 ? .6 * (-8 - z) / .8 : z < -6 ? 0 : clamp((z + 6) / 14.5) * 1.9;
const ecran = new T.ShaderMaterial({
  uniforms: { map: { value: filmRT.texture }, card: { value: null }, showCard: { value: 0 }, t: U.t, lum: { value: 1 }, rip: { value: 0 }, bulge: { value: 0 }, c: { value: new T.Vector2(.5, .4) } },
  vertexShader: `varying vec2 u;uniform float bulge,rip,t;uniform vec2 c;void main(){u=uv;vec3 p=position;float d=length((uv-c)*vec2(2.,1.));
    p.z+=bulge*exp(-d*d*14.)+rip*.22*sin(d*34.-t*11.)*exp(-d*3.);gl_Position=projectionMatrix*modelViewMatrix*vec4(p,1.);}`,
  fragmentShader: `varying vec2 u;uniform sampler2D map,card;uniform float t,lum,rip,showCard;uniform vec2 c;${oldFilm}
  void main(){vec2 q=(u-c)*vec2(2.,1.);float d=length(q);vec2 p=u+normalize(q+.0001)*rip*.03*sin(d*34.-t*11.)*exp(-d*2.);
    p.y+=(h1(vec2(floor(t*12.),7.))-.5)*.004;
    vec3 k=mix(mono(texture2D(map,p).rgb)*2.2,texture2D(card,p).rgb*.8,showCard);k=k/(1.+k*.45);
    k+=vec3(.022,.02,.017)+(h1(floor(u*vec2(420.,210.))+fract(t)*9.)-.5)*.05;k+=scratch(u,t)*.12;
    vec2 e=smoothstep(vec2(0.),vec2(.02,.035),u)*smoothstep(vec2(0.),vec2(.02,.035),1.-u);
    gl_FragColor=vec4(max(k,0.)*lum*e.x*e.y,1.);}` });
const carton = canvasTex(1024, 512, () => {});
ecran.uniforms.card.value = carton;
function ecrire(lignes) {
  const x = carton.image.getContext('2d'); x.fillStyle = '#070606'; x.fillRect(0, 0, 1024, 512);
  x.strokeStyle = '#e9e0cc'; x.lineWidth = 4; x.strokeRect(36, 36, 952, 440); x.lineWidth = 1.5; x.strokeRect(50, 50, 924, 412);
  x.fillStyle = '#f3ead6'; x.textAlign = 'center'; x.textBaseline = 'middle';
  let s = 82; do x.font = `400 ${--s}px Limelight, Georgia, serif`; while (Math.max(...lignes.map(l => x.measureText(l).width)) > 850);
  lignes.forEach((l, i) => x.fillText(l, 512, 256 + (i - (lignes.length - 1) / 2) * 92)); carton.needsUpdate = true;
}
const S = {};
{
  const sc = salle.scene, W = 16.8, D = 22.4; sc.background = new T.Color(0x010101); sc.fog = new T.Fog(0x020101, 12, 34);
  const fg = new T.PlaneGeometry(W, D, 1, 90); fg.rotateX(-Math.PI / 2);
  const fp = fg.attributes.position; for (let i = 0; i < fp.count; i++) fp.setY(i, salle.floor(fp.getZ(i))); fg.computeVertexNormals();
  const sol = add(sc, fg, lam({ map: Tex.carpet([12, 16]) }), V()); sol.receiveShadow = true;
  const mur = lam({ map: canvasTex(256, 512, (x, w, h) => {
    x.fillStyle = '#3b0b10'; x.fillRect(0, 0, w, h);
    for (let i = 0; i < 8; i++) { const g = x.createLinearGradient(i * 32, 0, i * 32 + 32, 0); g.addColorStop(0, '#22060a'); g.addColorStop(.5, '#5c141b'); g.addColorStop(1, '#22060a'); x.fillStyle = g; x.fillRect(i * 32, 0, 32, 380); }
    x.fillStyle = '#8a6a2e'; x.fillRect(0, 376, w, 10); x.fillStyle = '#24130b'; x.fillRect(0, 386, w, 126); stains(x, w, h, 5, .6);
  }, [6, 1]) });
  for (const s of [-1, 1]) add(sc, new T.PlaneGeometry(D, 8), mur, V(s * W / 2, 4, 0), -s * Math.PI / 2).receiveShadow = true;
  add(sc, new T.PlaneGeometry(W, 8), mur, V(0, 4, D / 2), Math.PI); add(sc, new T.PlaneGeometry(W, 8), lam({ color: 0x0a0506 }), V(0, 4, -D / 2));
  const pl = add(sc, new T.PlaneGeometry(W, D), lam({ color: 0x1b1112 }), V(0, 8, 0)); pl.rotation.x = Math.PI / 2;
  add(sc, box(W, .06, .1), lam({ color: 0xc89a3e }), V(0, .62, -8.8));
  S.ecran = add(sc, new T.PlaneGeometry(11, 5.5, 90, 45), ecran, V(0, 3.5, -10.9));
  // Rideaux et cadre doré
  const rid = new T.PlaneGeometry(2.9, 7.4, 60, 1), rp = rid.attributes.position; for (let i = 0; i < rp.count; i++) rp.setZ(i, Math.sin(rp.getX(i) * 13) * .13); rid.computeVertexNormals();
  const rouge = lam({ color: 0x9a0f16, side: T.DoubleSide });
  for (const s of [-1, 1]) add(sc, rid, rouge, V(s * 6.95, 4.3, -10.45));
  const haut = new T.PlaneGeometry(W, 1.5, 150, 1), hp = haut.attributes.position; for (let i = 0; i < hp.count; i++) { const x = hp.getX(i); hp.setZ(i, Math.sin(x * 11) * .12); if (hp.getY(i) < 0) hp.setY(i, -.45 - Math.abs(Math.sin(x * .94)) * .4); } haut.computeVertexNormals();
  add(sc, haut, rouge, V(0, 7.2, -10.2));
  // Fauteuils
  const places = []; for (let j = 8; j <= 24; j += 2) for (let i = 1; i < 22; i++) if (salleRows[j][i] === '#') places.push([i, j]);
  const f = new T.InstancedMesh(seatGeo(), new T.MeshLambertMaterial({ vertexColors: true }), places.length), m = new T.Matrix4();
  places.forEach(([i, j], n) => { const p = salle.pos(i, j); m.makeTranslation(p.x, salle.floor(p.z), p.z); f.setMatrixAt(n, m); }); f.receiveShadow = f.castShadow = true; f.frustumCulled = false; sc.add(f);
  // Portes et enseigne
  S.porte = V(0, 1.9, 11.05);
  add(sc, box(2.5, 2.7, .1), lam({ color: 0x3b1a0d }), V(0, 3.2, 11.12)); add(sc, box(.04, 2.6, .12), lam({ color: 0x080403 }), V(0, 3.2, 11.08));
  for (const s of [-1, 1]) add(sc, box(.05, .6, .1), lam({ color: 0xc89a3e }), V(s * .17, 3.1, 11.03));
  const sortie = canvasTex(256, 96, (x, w, h) => { x.fillStyle = '#04150b'; x.fillRect(0, 0, w, h); x.fillStyle = '#5dffa0'; x.font = '700 58px system-ui,sans-serif'; x.textAlign = 'center'; x.fillText('SORTIE', w / 2, 68); });
  S.enseigne = add(sc, new T.PlaneGeometry(1.1, .4), new T.MeshBasicMaterial({ map: sortie, fog: false }), V(0, 4.85, 11.04), Math.PI);
  // Appliques
  const glob = new T.MeshBasicMaterial({ color: 0x3a1a08 }); for (const s of [-1, 1]) for (const z of [-6, 0, 6]) add(sc, ball(.13), glob, V(s * 8.25, 4 + salle.floor(z) * .6, z));
  // Faisceau du projecteur
  const src = V(0, 6.4, 10.9), c = [[-5.5, 6.25], [5.5, 6.25], [5.5, .75], [-5.5, .75]], bp = [];
  c.forEach((a, i) => { const b = c[(i + 1) % 4]; bp.push(...src.toArray(), a[0], a[1], -10.8, b[0], b[1], -10.8); });
  const bg = new T.BufferGeometry(); bg.setAttribute('position', new T.Float32BufferAttribute(bp, 3));
  S.faisceau = new T.Mesh(bg, new T.MeshBasicMaterial({ color: 0xcfd6e6, transparent: true, opacity: .02, blending: T.AdditiveBlending, depthWrite: false, side: T.DoubleSide, fog: false })); sc.add(S.faisceau);
  const poc = []; for (let i = 0; i < 420; i++) { const k = rnd(), w = 1 - k; poc.push((rnd() * 2 - 1) * 5.5 * w, lerp(3.5, 6.4, k) + (rnd() * 2 - 1) * 2.7 * w, lerp(-10, 10.9, k)); }
  const pg = new T.BufferGeometry(); pg.setAttribute('position', new T.Float32BufferAttribute(poc, 3));
  S.poussiere = new T.Points(pg, new T.PointsMaterial({ color: 0xaeb4c4, size: .022, transparent: true, opacity: .5, depthWrite: false })); sc.add(S.poussiere);
  sc.add(S.amb = new T.HemisphereLight(0x5a4a55, 0x1a0c0c, .5));
  sc.add(S.lueur = new T.PointLight(0xdfe3f0, 60, 30, 1.5)); S.lueur.position.set(0, 3.6, -8.4);
  sc.add(S.vert = new T.PointLight(0x37ff8a, 4, 9, 1.6)); S.vert.position.set(0, 4.5, 10);
}

// ---------- Le film ----------
const film = new Monde([
  '###############', '#1..#.....#..2#', '#.#.#.###.#.#.#', '#.#...#.....#.#', '#.###.#.###.#.#', '#.....#.#.....#', '###.###.#.###.#',
  '#.....P...#...#', '#.###.#.###.#.#', '#.#...#.....#.#', '#.#.###.#.###.#', '#.....#.#.....#', '#.###.###.###.#', '#3..........#S#', '###############'], 2.6);
const H = 3.1, F = { bobines: [], armoires: [], ampoules: [], gens: [] };
{
  const sc = film.scene; sc.background = new T.Color(0x000000); sc.fog = new T.FogExp2(0x020202, .082);
  const c = film.c, murs = { wall: [], door: [], portrait: [] }, dirs = [[0, -1, 0], [1, 0, -Math.PI / 2], [0, 1, Math.PI], [-1, 0, Math.PI / 2]];
  const props = { '13,8': 'A', '5,3': 'A', '1,6': 'A', '9,7': 'A', '5,11': 'A', '11,1': 'A', '3,9': 'A', '11,9': 'A', '6,13': 'A', '1,3': 'G', '9,3': 'G', '3,7': 'G', '7,5': 'G', '10,13': 'G', '13,3': 'G', '1,10': 'G', '7,11': 'G', '8,1': 'G', '9,11': 'G' };
  const gGens = spectatorGeo(), gSiege = seatGeo('#4a4744', '#55514d'), gArm = wardrobeGeo(), vc = new T.MeshLambertMaterial({ vertexColors: true }), gTete = headGeo(), mTete = lam({ map: Tex.face(true) });
  for (let j = 0; j < film.h; j++) for (let i = 0; i < film.w; i++) if (film.open(i, j)) {
    const p = film.pos(i, j), prop = props[i + ',' + j]; let placed = false;
    for (const [dx, dz, ry] of dirs) if (!film.open(i + dx, j + dz)) {
      const face = V(p.x + dx * c / 2, H / 2, p.z + dz * c / 2), k = rnd();
      if (prop && !placed) {
        placed = true; const d = prop === 'A' ? .33 : .42, q = V(p.x + dx * (c / 2 - d), 0, p.z + dz * (c / 2 - d));
        const hw = prop === 'A' ? .6 : .4, hd = .33; film.boxes.push(dx ? [q.x - hd, q.z - hw, q.x + hd, q.z + hw] : [q.x - hw, q.z - hd, q.x + hw, q.z + hd]);
        if (prop === 'A') { add(sc, gArm, vc, q, ry).castShadow = true; F.armoires.push({ p: q, front: V(p.x, 0, p.z), yaw: ry + Math.PI }); }
        else { add(sc, gSiege, vc, q, ry + Math.PI); add(sc, gGens, vc, q, ry + Math.PI); const t = add(sc, gTete, mTete, V(q.x - dx * .04, 1.42, q.z - dz * .04), ry); F.gens.push({ t, ry }); }
        murs.wall.push([new T.PlaneGeometry(c, H), 0xffffff, face.toArray(), [0, ry, 0]]);
      } else murs[k < .2 ? 'door' : k < .42 ? 'portrait' : 'wall'].push([new T.PlaneGeometry(c, H), 0xffffff, face.toArray(), [0, ry, 0]]);
    }
    if ((i + j * 2) % 4 === 1 || '13,13 13,10 13,7 13,4 13,1'.includes(i + ',' + j)) F.ampoules.push(V(p.x, H - .3, p.z));
  }
  for (const k in murs) add(sc, fuse(murs[k]), lam({ map: Tex.wall(k) }), V()).receiveShadow = true;
  const sol = add(sc, new T.PlaneGeometry(39, 39), lam({ map: Tex.carpet([26, 26], true) }), V()); sol.rotation.x = -Math.PI / 2; sol.receiveShadow = true;
  const pl = add(sc, new T.PlaneGeometry(39, 39), lam({ color: 0x3a332c }), V(0, H, 0)); pl.rotation.x = Math.PI / 2;
  F.verre = new T.MeshBasicMaterial({ color: 0xffe9c0 });
  const im = new T.InstancedMesh(ball(.075, 10, 8), F.verre, F.ampoules.length), m4 = new T.Matrix4(); F.ampoules.forEach((p, n) => im.setMatrixAt(n, m4.makeTranslation(p.x, p.y, p.z))); im.frustumCulled = false; sc.add(im);
  const rg = reelGeo(), rm = new T.MeshPhongMaterial({ vertexColors: true, shininess: 60, emissive: 0x15120f });
  for (let j = 0; j < film.h; j++) for (let i = 0; i < film.w; i++) if ('123'.includes(film.at(i, j))) {
    const p = film.pos(i, j); add(sc, cyl(.17, .24, .95, 20), lam({ color: 0x4b2d1a }), p.clone().setY(.475)); const o = add(sc, rg, rm, p.clone().setY(1.3)); F.bobines.push({ o, p, pris: false });
    film.boxes.push([p.x - .2, p.z - .2, p.x + .2, p.z + .2]);
  }
  F.projP = film.pos(6, 7); F.proj = add(sc, projectorGeo(), new T.MeshPhongMaterial({ vertexColors: true, shininess: 40 }), F.projP, -Math.PI / 2); film.boxes.push([F.projP.x - .3, F.projP.z - .3, F.projP.x + .3, F.projP.z + .3]);
  F.cone = new T.Mesh(new T.ConeGeometry(1.1, 6, 28, 1, true), faisceauMat(0xffffff, 0, 6)); F.cone.rotation.z = Math.PI / 2; F.cone.position.set(F.projP.x + 3.6, 1.4, F.projP.z); sc.add(F.cone);
  sc.add(F.amb = new T.HemisphereLight(0x9a948a, 0x3a3028, .5));
  F.lum = [0, 1, 2, 3].map(() => { const l = new T.PointLight(0xffdfae, 0, 9, 1.4); sc.add(l); return l; });
}
F.depart = film.pos(13, 13);

// ---------- Acteurs ----------
class Placeur {
  constructor(m) {
    this.m = m; this.f = makeFigure('placeur'); m.scene.add(this.f.root); this.p = V(); this.yaw = 0; this.mode = 'idle'; this.ph = 0; this.k = 0; this.lastStep = 0; this.acc = 1; this.tete = 0; this.pen = 0; this.y = null; this.echelle = 1; this.chemin = []; this.repath = 0; this.vis(false);
  }
  vis(v) { this.on = v; this.f.root.visible = v; }
  put(p, yaw = this.yaw) { this.p.set(p.x, 0, p.z); this.yaw = yaw; this.chemin = []; this.acc = 1; }
  // Il bouge en 12 images par seconde, comme un vieux film
  draw(dt) {
    if ((this.acc += dt) < 1 / 12) return; this.acc = 0;
    const r = this.f.root; r.position.set(this.p.x, this.y ?? this.m.floor(this.p.z), this.p.z); r.rotation.y = this.yaw; r.scale.setScalar(this.echelle);
    this.f.head.rotation.set(0, this.tete, this.pen); pose(this.f, this.mode, this.ph, this.k);
  }
  avance(dt, v) { // marche tout droit
    this.p.x += Math.sin(this.yaw) * v * dt; this.p.z += Math.cos(this.yaw) * v * dt; this.pas(v * dt);
  }
  pas(d) { this.ph += d * 2.7; const s = Math.floor(this.ph / Math.PI); if (s !== this.lastStep) { this.lastStep = s; if (this.m === J.m || cine) { const [v, pan] = ecoute(this.p, 17); if (v > .01) Son.hisStep(v, pan); } } }
  va(but, dt, v) {
    if ((this.repath -= dt) <= 0) { this.chemin = this.m.path(this.p, but); this.repath = .35; }
    let q = but; if (this.chemin.length > 1) q = this.m.pos(...this.chemin[0]);
    let dx = q.x - this.p.x, dz = q.z - this.p.z, d = Math.hypot(dx, dz);
    if (d < .16 && this.chemin.length > 1) { this.chemin.shift(); return false; }
    if (d < .12) return true;
    this.yaw += wrap(Math.atan2(dx, dz) - this.yaw) * Math.min(1, dt * 9);
    const s = Math.min(d, v * dt); this.p.x += dx / d * s; this.p.z += dz / d * s; this.pas(s); return false;
  }
}
const J = { m: salle, p: V(), yaw: 0, pitch: 0, eye: 1.62, h: 0, libre: false, regard: false, cache: null, souffle: 1, vide: false, bob: 0, pasN: 0, secousse: 0, bobines: 0, prises: 0, t: 0 };
const placeurS = new Placeur(salle), placeurF = new Placeur(film);
const toi = makeFigure('toi'); toi.root.visible = false; film.scene.add(toi.root);
const torche = new T.SpotLight(0xfff0d6, 26, 19, .55, .7, 1.3), torcheF = torche.clone(); torcheF.intensity = 0;
for (const [t, m] of [[torche, salle], [torcheF, film]]) m.scene.add(t, t.target);
function ecoute(p, portee) { const dx = p.x - J.p.x, dz = p.z - J.p.z, d = Math.hypot(dx, dz), v = Math.max(0, 1 - d / portee); return [v * v, d < .5 ? 0 : clamp((dx * Math.cos(J.yaw) - dz * Math.sin(J.yaw)) / d, -1, 1) * .8]; }

// ---------- Interface ----------
const txt = (id, s) => { if ($(id).textContent !== s) $(id).textContent = s; };
let subT = 0; const dire = (s, d = 3) => { txt('sub', s); subT = d; };
const objectif = s => txt('goal', s);
const icone = '<svg viewBox="0 0 32 32" fill="currentColor"><path fill-rule="evenodd" d="M16 1a15 15 0 1 0 0 30 15 15 0 0 0 0-30Zm0 4a4 4 0 1 1 0 8 4 4 0 0 1 0-8Zm0 14a4 4 0 1 1 0 8 4 4 0 0 1 0-8ZM9 12a4 4 0 1 1 0 8 4 4 0 0 1 0-8Zm14 0a4 4 0 1 1 0 8 4 4 0 0 1 0-8Z"/></svg>';
$('reels').innerHTML = icone.repeat(3);
const compteur = () => [...$('reels').children].forEach((e, i) => e.classList.toggle('on', i < J.bobines));

// ---------- Mise en scène (générateurs : chaque étape dure un temps donné) ----------
let zoom = 1, zoomV = 1, cine = null, phase = 'titre', filmOn = true, cible = null, filmTick = 0;
const joue = g => { cine = g; };
function* attends(s) { for (let t = 0; t < s;) t += yield; }
function* anime(s, fn) { for (let t = 0; t < s;) { t += yield; fn(clamp(t / s)); } }
const plan = (x, y, z, tx, ty, tz) => { filmCam.position.set(x, y, z); filmCam.lookAt(tx, ty, tz); };
const X = F.depart.x, Z0 = F.depart.z;
function carte(...l) { if (l.length) ecrire(l); ecran.uniforms.showCard.value = l.length ? 1 : 0; }
const fondu = (v, s) => { const a = U.black.value; return anime(s, t => U.black.value = lerp(a, v, t)); };

function assis() {
  const p = salle.pos(13, 16); J.m = salle; J.p.set(p.x, 0, p.z + .1); J.eye = 1.3; J.yaw = .11; J.pitch = .13; zoom = .74; J.libre = false; J.cache = null; J.bobines = 0; J.prises = 0; J.t = 0; J.souffle = 1;
  F.bobines.forEach(b => { b.pris = false; b.o.visible = true; }); compteur(); placeurS.vis(false); placeurS.echelle = 1; placeurS.y = null; placeurF.vis(true); placeurF.tete = placeurF.pen = 0; toi.root.visible = false;
  Object.assign(U.old, { value: 0 }); U.fear.value = U.warp.value = U.flash.value = 0; U.iris.value = 2; ecran.uniforms.lum.value = 1; ecran.uniforms.rip.value = ecran.uniforms.bulge.value = 0; carte(); S.lueur.intensity = 60; S.amb.intensity = .5; torche.intensity = 0; torcheF.intensity = 0; F.cone.material.uniforms.o.value = 0; F.amb.intensity = .5;
  $('nav').hidden = $('reels').hidden = $('slats').hidden = true; cible = null; objectif('');
  plan(X, 1.5, Z0 + .6, X, 1.25, 0);
}
function* intro() {
  phase = 'intro'; assis(); J.regard = true; Son.drone(.16, 200); Son.rattle(.12);
  carte('LE PLACEUR'); yield* fondu(0, 2.5); dire('Minuit. Je suis seul dans la salle.', 3.2); yield* attends(2.6);
  carte(); placeurF.put(V(X, 0, Z0 - 4), Math.PI); placeurF.mode = 'walk'; Son.musicBox(.05, 1.3);
  yield* anime(5, () => { placeurF.avance(DT, 1.25); });
  placeurF.mode = 'idle'; Son.rattle(.06, .6); Son.drone(.05); yield* attends(1.6);
  Son.creak(); zoom = .5; yield* anime(1.4, t => { placeurF.tete = ease(t) * Math.PI; }); dire('… Il me regarde ?', 2.6); yield* attends(2);
  Son.impact(.6); carte('IL MANQUE', 'UN SPECTATEUR.'); yield* attends(2.4); carte(); placeurF.tete = 0; placeurF.yaw = 0; yield* attends(.9);
  Son.impact(.7); zoom = .66; carte('RANG E,', 'PLACE 7.'); yield* attends(1.6); dire('C’est ma place.', 2.4); yield* attends(1.6); carte(); cible = S.ecran.position;
  Son.drone(.3, 420);
  for (const d of [6.5, 4, 2.1]) { placeurF.put(V(X, 0, Z0 - d), 0); placeurF.mode = 'walk'; Son.impact(.45); yield* anime(.85, () => placeurF.avance(DT, .8)); }
  placeurF.put(V(X, 0, Z0 - .28), 0); placeurF.mode = 'idle'; placeurF.pen = .25; plan(X, 2.08, Z0 + .6, X, 2.1, 0); Son.rattle(0); Son.drone(.02); yield* attends(1.5);
  const e = ecran.uniforms; e.c.value.set(.5, .36);
  for (const [k, a] of [[1, .35], [1, .6], [1, 1]]) { Son.glass(); J.secousse = .25 * a; yield* anime(.55, t => { e.rip.value = a * (1 - t); e.bulge.value = a * .9 * Math.sin(t * Math.PI); }); yield* attends(.25); }
  // Il traverse la toile
  Son.creak(); Son.whoosh(.7); placeurF.vis(false); placeurS.vis(true); placeurS.mode = 'crawl'; placeurS.f.light.intensity = 0; placeurS.f.cone.visible = false; placeurS.echelle = 2.7; placeurS.k = 0; placeurS.y = -.35; zoom = .62; cible = V(0, 3.4, -10); plan(X, 1.5, Z0 + .6, X, 1.25, 0);
  yield* anime(4.2, t => { placeurS.put(V(0, 0, lerp(-14.2, -10.6, t < .3 ? t * 1.6 : lerp(.48, 1, ease((t - .3) / .7)))), 0); placeurS.ph += DT * 5; e.rip.value = .75; e.bulge.value = .5 * (1 - t); U.warp.value = calm ? 0 : .12 * t; S.lueur.intensity = 60 + 25 * Math.sin(t * 24); J.secousse = .05; });
  yield* anime(1.5, t => { placeurS.put(V(0, 0, lerp(-10.6, -8.9, t)), 0); placeurS.echelle = lerp(2.7, 1.12, ease(t)); placeurS.y = lerp(-.35, .55, ease(t)); placeurS.k = ease(t); placeurS.ph += DT * 4; e.rip.value = .75 * (1 - t); U.warp.value *= 1 - t; });
  placeurS.y = null; placeurS.mode = 'idle'; placeurS.f.light.intensity = 60; placeurS.f.cone.visible = true; Son.impact(1); J.secousse = .4; U.flash.value = .7; ecran.uniforms.lum.value = .25; S.lueur.intensity = 14;
  yield* anime(.5, t => U.flash.value = .7 * (1 - t)); placeurS.pen = .35; cible = V(0, 2, -9); zoom = .5; Son.creak(); yield* attends(1.4); zoom = 1;
  yield* debout();
}
function* debout() {
  cible = null; const a = J.p.clone(), b = salle.pos(13, 17); yield* anime(.5, t => { J.p.lerpVectors(a, b, t); J.eye = lerp(1.3, 1.62, ease(t)); });
  torche.intensity = 26; Son.heart(.7); salleJeu();
}
function salleJeu() {
  phase = 'salle'; J.libre = J.regard = true; J.eye = 1.62; J.h = 0; J.porte = false; placeurS.pen = 0; placeurS.mode = 'walk'; Son.drone(.24, 340); Son.rattle(.05); objectif('Sors de la salle, la porte est derrière toi'); dire('Cours !', 1.6); $('hud').hidden = false; cine = null;
}
function* entrer() {
  phase = 'entree'; J.libre = false; Son.whoosh(1); const e = ecran.uniforms; e.c.value.set((J.p.x + 5.5) / 11, .25); const z = J.p.z;
  yield* anime(.9, t => { J.p.z = lerp(z, -10.6, t); e.rip.value = t; U.warp.value = calm ? 0 : t * .5; U.flash.value = t * t; });
  store.set('film', '1'); dansLeFilm(); yield* anime(1.2, t => { U.flash.value = 1 - t; U.warp.value = calm ? 0 : .5 * (1 - t); });
  dire('Je suis… dans le film.', 3); cine = null;
}
function dansLeFilm() {
  phase = 'film'; zoom = 1; J.m = film; J.p.copy(F.depart); J.yaw = 0; J.pitch = 0; J.eye = 1.62; J.libre = J.regard = true; J.cache = null; J.souffle = 1; $('slats').hidden = true; torche.intensity = 0; torcheF.intensity = 24; U.old.value = 1; U.black.value = 0; U.warp.value = 0; cible = null;
  placeurS.vis(false); placeurF.vis(true); placeurF.put(film.pos(5, 3), 0); placeurF.tete = placeurF.pen = 0; placeurF.mode = 'walk'; ia = { etat: 'ronde', t: 0, but: null, repit: 5 };
  $('nav').hidden = $('reels').hidden = false; $('hud').hidden = false; butFilm(); compteur(); Son.drone(.2, 300);
}
const butFilm = () => objectif(J.bobines < 3 ? `Retrouve les bobines du film : ${J.bobines} sur 3` : 'Cours au projecteur !');

// ---------- Intelligence du placeur dans le film ----------
let ia = { etat: 'ronde', t: 0 };
const libres = []; for (let j = 1; j < 14; j++) for (let i = 1; i < 14; i++) if (film.open(i, j)) libres.push(film.pos(i, j));
function chasse(dt) {
  const E = placeurF, d = E.p.distanceTo(J.p), final = J.bobines >= 3; ia.repit = Math.max(0, (ia.repit || 0) - dt);
  const vers = Math.abs(wrap(Math.atan2(J.p.x - E.p.x, J.p.z - E.p.z) - E.yaw));
  const vu = !J.cache && !ia.repit && d < 13 && (vers < .85 || d < 2.4) && film.sees(E.p, J.p);
  if (vu && ia.etat !== 'chasse') { if (!final) { Son.spotted(); dire('Il m’a vu !', 1.5); J.secousse = .12; } ia.etat = 'chasse'; }
  if (vu) { ia.vu = 0; ia.but = J.p.clone(); }
  let v = 1.45 + J.bobines * .2; E.mode = 'walk'; E.k = 0; E.tete = 0;
  if (final && !J.cache) { ia.but = J.p.clone(); v = 3.3; E.mode = 'chase'; E.k = 1; E.va(ia.but, dt, v); }
  else if (ia.etat === 'chasse') {
    E.mode = 'chase'; E.k = 1; v = 3 + J.bobines * .15; ia.vu += dt; if (!J.cache && ia.vu < 1.2) ia.but = J.p.clone();
    if (E.va(ia.but, dt, v) || ia.vu > 7) { ia.etat = 'cherche'; ia.t = 3.5; ia.yaw = E.yaw; }
  } else if (ia.etat === 'cherche') { E.mode = 'idle'; E.yaw = ia.yaw + Math.sin(ia.t * 1.9) * 1.3; E.tete = Math.sin(ia.t * 3.1) * .5; if ((ia.t -= dt) <= 0) { ia.etat = 'ronde'; ia.but = null; if (J.cache) { ia.repit = 4; } } }
  else {
    if (!ia.but || E.va(ia.but, dt, v)) { const pres = libres.filter(p => { const k = p.distanceTo(J.p); return k > 2 && k < 13; }), l = Math.random() < .6 && !J.cache ? pres : libres; ia.but = l[Math.random() * l.length | 0].clone(); }
  }
  if (d < 1.05 && !J.cache && !ia.repit && film.sees(E.p, J.p)) joue(attrape(E));
}
function* attrape(E) {
  phase = 'attrape'; J.libre = J.regard = false; J.prises++; txt('sub', ''); Son.scream(); Son.drone(0); $('act').hidden = true;
  const s = Math.sin(J.yaw), c = Math.cos(J.yaw), y = J.h + 1.62 - 2.1; J.pitch = 0; E.mode = 'grab'; E.y = y; U.fear.value = 1;
  yield* anime(1.05, t => { const d = lerp(.78, .36, ease(clamp(t * 2.4))); E.p.set(J.p.x - s * d, 0, J.p.z - c * d); E.yaw = J.yaw; E.pen = calm ? .2 : Math.sin(t * 60) * .22; E.acc = 1; J.secousse = .16; U.flash.value = t < .06 ? .8 : 0; });
  U.black.value = 1; E.y = null; E.pen = 0; Son.impact(1); dire('« Restez assis, je vous prie. »', 2.6); yield* attends(2.6); U.fear.value = 0;
  if (J.m === salle) { J.p.copy(salle.pos(11, 26)); J.yaw = 0; placeurS.put(salle.pos(11, 2), 0); yield* fondu(0, .8); const vuPorte = J.porte; salleJeu(); if (vuPorte) porteVue(); }
  else { dansLeFilm(); U.black.value = 1; let loin = libres[0]; for (const p of libres) if (p.distanceTo(J.p) > loin.distanceTo(J.p)) loin = p; placeurF.put(loin, 0); ia.repit = 6; yield* fondu(0, .8); cine = null; }
}
function porteVue() { J.porte = true; objectif('La seule issue, c’est l’écran. Contourne-le !'); ecran.uniforms.lum.value = 1; S.lueur.intensity = 55; }
function* bobine(b) {
  b.pris = true; b.o.visible = false; J.bobines++; compteur(); butFilm(); Son.pick(); store.set('film', '1');
  dire(['', 'Une bobine. Il en manque deux.', 'Encore une. Il accélère.', 'Il sait où je suis. COURS !'][J.bobines], 3);
  if (J.bobines === 3) { ia.repit = 1.5; if (placeurF.p.distanceTo(J.p) < 12) { let loin = libres[0]; for (const p of libres) if (p.distanceTo(J.p) + p.distanceTo(F.projP) * .4 > loin.distanceTo(J.p) + loin.distanceTo(F.projP) * .4) loin = p; placeurF.put(loin); } }
  Son.glitch(); noir = 2.4 + J.bobines * .5; cine = null; yield;
}
let noir = 0;
function* fin() {
  phase = 'fin'; J.libre = false; store.set('film', ''); $('nav').hidden = $('act').hidden = true; objectif(''); placeurF.vis(false); Son.pick(); Son.rattle(.3, 1); Son.drone(.05); dire('Voilà. Le film est fini.', 2.6);
  F.cone.material.uniforms.o.value = .5; yield* attends(1.4); Son.whoosh(1); yield* anime(1.8, t => U.flash.value = t * t);
  // On croit être rentré : on regarde la salle… depuis l'intérieur de l'écran
  $('hud').hidden = false; $('reels').hidden = true; J.m = salle; zoom = zoomV = 1; J.bobines = 0; J.p.set(.9, 0, -9.7); J.h = .5; J.eye = 4.1; J.yaw = Math.PI; J.pitch = -.14; J.regard = true; torcheF.intensity = 0; torche.intensity = 0; U.old.value = 0; S.lueur.intensity = 42; S.amb.intensity = .9; ecran.uniforms.lum.value = 1;
  placeurS.vis(true); placeurS.put(salle.pos(13, 16), Math.PI); placeurS.y = salle.floor(1.2); placeurS.mode = 'sit'; placeurS.f.light.intensity = 0; placeurS.tete = 0;
  yield* anime(1.6, t => U.flash.value = 1 - t); dire('La salle. Je suis sorti ?', 3); yield* attends(3);
  Son.glass(); U.warp.value = calm ? 0 : .25; yield* anime(.8, t => { U.warp.value *= .9; U.old.value = t; }); dire('Une vitre… Non. Une toile.', 3); yield* attends(2.4);
  cible = V(1.6, 2.65, 1.2); J.regard = false; const fov = cam.fov; yield* anime(3, t => { cam.fov = lerp(fov, fov * .27, ease(t)); cam.updateProjectionMatrix(); }); 
  placeurS.mode = 'clap'; for (let i = 0; i < 5; i++) { yield* anime(.75, t => placeurS.ph = (i + t) * Math.PI); Son.clap(); } dire('« Bravo. »', 2); yield* attends(1.6);
  // Contrechamp : la place E7, et toi sur l'écran
  U.black.value = 1; Son.impact(.8); yield* attends(.6); placeurS.f.light.intensity = 60; placeurS.vis(false); cam.fov = fov; cam.updateProjectionMatrix(); cible = null; const p = salle.pos(13, 18); J.p.set(p.x - 1.6, 0, p.z); J.h = salle.floor(p.z); J.eye = 1.9; J.yaw = 0; J.pitch = .02; U.old.value = 0;
  toi.root.visible = true; toi.root.position.set(X, 0, Z0 - .75); toi.root.rotation.y = 0; plan(X, 1.75, Z0 + .75, X, 1.7, 0); filmCam.updateMatrixWorld();
  yield* fondu(0, 1.2); let n = -1; Son.musicBox(.06, 1.5);
  yield* anime(6, t => { const ph = t * 24; pose(toi, 'bang', ph); const k = Math.floor(ph / Math.PI); if (k !== n) { n = k; Son.glass(); } ecran.uniforms.c.value.set(.5, .6); ecran.uniforms.rip.value = .12 * Math.abs(Math.sin(ph)); });
  yield* anime(2.2, t => U.iris.value = lerp(1, 0, t)); Son.rattle(0); Son.drone(.08); U.black.value = 1; U.iris.value = 2;
  phase = 'credits'; $('hud').hidden = true; $('end').hidden = false; const s = Math.round(J.t); $('score').textContent = `Durée : ${s / 60 | 0} min ${String(s % 60).padStart(2, '0')}. ${J.prises ? `Attrapé ${J.prises} fois.` : 'Jamais attrapé.'}`; cine = null;
}

// ---------- Commandes ----------
const cmd = { x: 0, y: 0, run: false, act: false }, touches = {}; let sens = +(store.get('sens') || 1), stickId = null, lookId = null, lx = 0, ly = 0, sx = 0, sy = 0;
const jeuActif = () => !['titre', 'credits', 'pause'].includes(phase) && !pause;
const cv = $('c');
cv.addEventListener('pointerdown', e => {
  if (!jeuActif()) return; try { cv.setPointerCapture(e.pointerId); } catch {}
  if (e.pointerType === 'mouse') { if (J.libre && cv.requestPointerLock) try { cv.requestPointerLock()?.catch?.(() => {}); } catch {} lookId = e.pointerId; lx = e.clientX; ly = e.clientY; return; }
  if (e.clientX < innerWidth * .45 && stickId === null && J.libre) { stickId = e.pointerId; sx = e.clientX; sy = e.clientY; Object.assign($('stick').style, { left: sx + 'px', top: sy + 'px' }); $('stick').hidden = false; $('stick').firstChild.style.transform = ''; }
  else if (lookId === null) { lookId = e.pointerId; lx = e.clientX; ly = e.clientY; }
});
const tourne = (dx, dy, k) => { if (!J.regard) return; J.yaw -= dx * k * sens; J.pitch = clamp(J.pitch - dy * k * sens, -1.2, 1.2); };
cv.addEventListener('pointermove', e => {
  if (document.pointerLockElement === cv) return tourne(e.movementX, e.movementY, .0024);
  if (e.pointerId === stickId) {
    const dx = e.clientX - sx, dy = e.clientY - sy, d = Math.hypot(dx, dy), m = Math.min(d, 56), a = d || 1; $('stick').firstChild.style.transform = `translate(${dx / a * m}px,${dy / a * m}px)`;
    const f = d < 8 ? 0 : Math.min(1, d / 40); cmd.x = dx / a * f; cmd.y = dy / a * f; cmd.run = d > 58;
  } else if (e.pointerId === lookId) { tourne(e.clientX - lx, e.clientY - ly, .0062); lx = e.clientX; ly = e.clientY; }
});
const lache = e => { if (e.pointerId === stickId) { stickId = null; cmd.x = cmd.y = 0; cmd.run = false; $('stick').hidden = true; } if (e.pointerId === lookId) lookId = null; };
['pointerup', 'pointercancel', 'lostpointercapture'].forEach(n => cv.addEventListener(n, lache));
addEventListener('contextmenu', e => e.preventDefault());
addEventListener('keydown', e => { touches[e.code] = true; if (e.repeat) return; if (e.code === 'KeyE' || e.code === 'Space' && jeuActif()) cmd.act = true; if (e.code === 'KeyP' || e.code === 'Escape') mettrePause(!pause); });
addEventListener('keyup', e => { touches[e.code] = false; });
$('act').addEventListener('pointerdown', e => { e.preventDefault(); cmd.act = true; });
$('act').addEventListener('click', e => { if (!e.detail) cmd.act = true; });
let pause = false;
function mettrePause(v) {
  if (v && ['titre', 'credits'].includes(phase)) return; pause = v; $('menu').hidden = !v; $('hud').style.visibility = v ? 'hidden' : ''; Son.pause(v); for (const k in touches) touches[k] = false; if (v) document.exitPointerLock?.();
}
$('pause').onclick = () => mettrePause(true); $('back').onclick = () => mettrePause(false);
$('restart').onclick = () => { mettrePause(false); lance(intro); };
document.addEventListener('visibilitychange', () => { if (document.hidden) { if (phase === 'titre' || phase === 'credits') Son.pause(true); else mettrePause(true); } else if (!pause) Son.pause(false); });
$('sens').value = sens; $('sens').oninput = e => { sens = +e.target.value; store.set('sens', sens); }; $('vol').oninput = e => Son.volume(+e.target.value);
function lance(g) { Son.start(); $('title').hidden = $('end').hidden = true; $('hud').hidden = false; U.black.value = 1; txt('sub', ''); phase = 'intro'; joue(g()); }
function* reprise() { assis(); dansLeFilm(); U.black.value = 1; yield* fondu(0, 1.2); cine = null; }
$('go').onclick = $('again').onclick = () => lance(intro); $('resume').onclick = () => lance(reprise);
if (!touch) $('how').textContent = 'ZQSD ou flèches pour marcher, Maj pour courir, E pour agir. La souris pour regarder.';

// ---------- Boucle ----------
let DT = 0, coeur = 0, action = null, tours = 0;
function trouveAction() {
  if (!J.libre) return null; const pres = (p, r) => Math.hypot(p.x - J.p.x, p.z - J.p.z) < r;
  if (phase === 'salle') return !J.porte && pres(S.porte, 1.5) ? { n: 'Ouvrir', f() { Son.locked(); dire('Fermé. De l’extérieur.', 2.5); porteVue(); } } : null;
  if (phase !== 'film') return null;
  if (J.cache) return { n: 'Sortir', f() { J.p.copy(J.cache.front); J.cache = null; $('slats').hidden = true; Son.creak(); } };
  for (const b of F.bobines) if (!b.pris && pres(b.p, 1.5)) return { n: 'Prendre', f() { joue(bobine(b)); } };
  if (J.bobines >= 3 && pres(F.projP, 1.6)) return { n: 'Projeter', f() { joue(fin()); } };
  for (const a of F.armoires) if (pres(a.p, 1.45)) return { n: 'Se cacher', f() {
    const vu = ia.etat === 'chasse' && film.sees(placeurF.p, J.p) && placeurF.p.distanceTo(J.p) < 4.5; if (vu || J.bobines >= 3) { dire(vu ? 'Trop près, il me voit !' : 'Plus le temps de se cacher !', 1.6); return; }
    J.cache = a; J.p.lerpVectors(a.p, a.front, .5); J.yaw = a.yaw; J.pitch = 0; $('slats').hidden = false; Son.creak(); } };
  return null;
}
function bouge(dt) {
  let x = cmd.x, y = cmd.y; const k = touches;
  x += (k.KeyD || k.ArrowRight ? 1 : 0) - (k.KeyA || k.ArrowLeft ? 1 : 0); y += (k.KeyS || k.ArrowDown ? 1 : 0) - (k.KeyW || k.ArrowUp ? 1 : 0);
  const n = Math.hypot(x, y); if (n > 1) { x /= n; y /= n; }
  if (J.souffle <= 0) J.vide = true; if (J.souffle > .35) J.vide = false;
  const court = (cmd.run || k.ShiftLeft || k.ShiftRight) && n > .5 && !J.vide, v = J.cache ? 0 : court ? 4.3 : 2.5;
  J.souffle = clamp(J.souffle + dt * (court ? -.17 : n > .1 ? .13 : .22));
  const s = Math.sin(J.yaw), c = Math.cos(J.yaw), dx = (x * c + y * s) * v * dt, dz = (-x * s + y * c) * v * dt, a = J.p.clone();
  J.p.x += dx; J.p.z += dz; if (!J.cache) { J.m.collide(J.p, .3); J.m.collide(J.p, .3); }
  const fait = Math.hypot(J.p.x - a.x, J.p.z - a.z); J.bob += fait * (court ? 2.1 : 2.5); const pn = Math.floor(J.bob / Math.PI); if (pn !== J.pasN) { J.pasN = pn; Son.step(court, true); }
}
function maj(dt) {
  DT = dt; U.t.value = (U.t.value + dt) % 1000; if (subT > 0 && (subT -= dt) <= 0) txt('sub', '');
  if (jeuActif()) J.t += phase === 'credits' ? 0 : dt;
  if (J.libre) bouge(dt);
  if (cine) cine.next(dt); else if (phase === 'salle') {
    const E = placeurS; E.va(J.p, dt, J.porte ? Math.max(1.3, 1.75 - J.prises * .15) : 1.1);
    if (E.p.distanceTo(J.p) < .95) joue(attrape(E)); else if (J.porte && J.p.z < -9.1 && Math.abs(J.p.x) < 5.3) joue(entrer());
  } else if (phase === 'film') chasse(dt);
  else if (phase === 'titre') { J.yaw = Math.sin(U.t.value * .13) * .1; }
  action = trouveAction(); $('act').hidden = !action; if (action) txt('act', action.n); if (cmd.act && action) action.f(); cmd.act = false;
  // Tension
  const E = J.m === salle ? placeurS : placeurF, d = E.on ? E.p.distanceTo(J.p) : 99, peur = J.libre ? clamp(1 - (d - 1.5) / 8) * (ia.etat === 'chasse' || phase === 'salle' || J.bobines > 2 ? 1 : .55) : 0;
  if (phase !== 'attrape') U.fear.value = lerp(U.fear.value, peur * .8, 1 - Math.exp(-dt * 3));
  if (J.libre && peur > .1 && (coeur -= dt) <= 0) { coeur = lerp(1.15, .45, peur); Son.heart(.25 + peur * .7); }
  if (phase === 'film') { const b = J.bobines < 3 ? proche() : F.projP, [v, pan] = ecoute(b, 15); Son.rattle(.02 + v * .3, 1, pan); }
  // Lumières du film
  noir = Math.max(0, noir - dt); const vac = noir > 0 ? .03 : 1, ref = J.m === film ? J.p : filmCam.position;
  if (tours++ % 6 === 0) { const l = F.ampoules.slice().sort((a, b) => a.distanceToSquared(ref) - b.distanceToSquared(ref)); F.lum.forEach((o, i) => o.position.copy(l[i])); }
  F.lum.forEach((o, i) => { const f = Math.sin(U.t.value * 1.7 + o.position.x * 3) > .94 ? .35 : 1, portee = clamp((8.5 - o.position.distanceTo(ref)) / 2.5); o.intensity = (J.m === film ? 5.5 * portee : 13) * f * vac; o.color.setHex(J.bobines >= 3 ? 0xff2a1c : 0xffdfae); });
  F.verre.color.setHex(noir > 0 ? 0x0a0806 : J.bobines >= 3 ? 0xff2a1c : 0xffe9c0); if (J.m === film) F.amb.intensity = (J.bobines >= 3 ? .3 : .42) * (noir > 0 ? .3 : 1);
  F.bobines.forEach(b => { b.o.rotation.y += dt * 1.4; });
  if (J.m === film && !J.cache) for (const g of F.gens) { // les spectateurs tournent la tête quand on ne les regarde pas
    const dx = J.p.x - g.t.position.x, dz = J.p.z - g.t.position.z, vue = Math.abs(wrap(Math.atan2(dx, dz) - J.yaw)); if (vue > 1.1) g.t.rotation.y = g.ry + clamp(wrap(Math.atan2(dx, dz) - g.ry), -1.7, 1.7);
  }
  if (phase === 'film') boussole();
  $('stam').firstChild.style.width = J.souffle * 100 + '%'; $('stam').style.opacity = J.souffle < .98 && J.libre ? 1 : 0;
  for (const e of [placeurS, placeurF]) if (e.on) e.draw(dt);
  // Caméra
  if (phase !== 'fin') { zoomV = lerp(zoomV, zoom, 1 - Math.exp(-dt * 2.2)); const f = (innerWidth < innerHeight ? 84 : 66) * zoomV; if (Math.abs(f - cam.fov) > .02) { cam.fov = f; cam.updateProjectionMatrix(); } }
  if (cible) { const dx = cible.x - J.p.x, dz = cible.z - J.p.z, k = 1 - Math.exp(-dt * 3.2); J.yaw += wrap(Math.atan2(-dx, -dz) - J.yaw) * k; J.pitch += (Math.atan2(cible.y - .3 - J.h - J.eye, Math.hypot(dx, dz)) - J.pitch) * k; }
  if (phase !== 'fin') J.h = lerp(J.h, J.m.floor(J.p.z), J.libre ? 1 - Math.exp(-dt * 12) : 1);
  J.secousse *= Math.exp(-dt * 4); const q = calm ? 0 : J.secousse * .3, al = () => (Math.random() - .5) * q;
  cam.position.set(J.p.x + al(), J.h + J.eye + Math.sin(J.bob * 2) * .025 + al(), J.p.z + al()); cam.rotation.set(J.pitch + al(), J.yaw + al(), Math.sin(J.bob) * .004, 'YXZ'); cam.updateMatrixWorld();
  const tl = J.m === salle ? torche : torcheF; tl.position.set(.16, -.2, 1).applyMatrix4(cam.matrixWorld); tl.target.position.set(0, -.12, -6).applyMatrix4(cam.matrixWorld); tl.target.updateMatrixWorld();
  if (phase === 'film') torcheF.intensity = J.cache ? 0 : 24;
  if (J.m === salle) { S.poussiere.position.x = Math.sin(U.t.value * .2) * .15; S.faisceau.material.opacity = (.018 + Math.random() * .004) * ecran.uniforms.lum.value; }
}
const proche = () => F.bobines.filter(b => !b.pris).map(b => b.p).sort((a, b) => a.distanceTo(J.p) - b.distanceTo(J.p))[0] || F.projP;
let route = null, routeT = 0;
function boussole() { // la flèche suit le vrai chemin dans les couloirs
  const b = J.bobines < 3 ? proche() : F.projP; if ((routeT -= DT) <= 0 || !route) { route = film.path(J.p, b); routeT = .25; }
  const n = route.length > 2 ? film.pos(...route[1]) : b, a = wrap(Math.atan2(n.x - J.p.x, n.z - J.p.z) - Math.atan2(-Math.sin(J.yaw), -Math.cos(J.yaw)));
  $('arrow').style.transform = `rotate(${-a}rad)`; txt('dist', Math.max(1, Math.round(route.length * film.c)) + ' m');
}
function rendu() {
  if (J.m === salle && ecran.uniforms.showCard.value < 1 && filmTick++ % 2 === 0) { R3.setRenderTarget(filmRT); R3.render(film.scene, filmCam); }
  R3.setRenderTarget(rt); R3.render(J.m.scene, cam); R3.setRenderTarget(null); R3.render(postScene, cam);
}
let avant = 0, lent = 0, vite = 0, manuel = false;
function boucle(ts) {
  requestAnimationFrame(boucle); if (manuel) return; const brut = (ts - avant) / 1000; avant = ts; if (pause || brut <= 0) return;
  if (brut > .027 && brut < .2) lent += brut; else lent = Math.max(0, lent - brut * .7); if (lent > 1.6 && quality > .55) { quality -= .15; lent = 0; resize(); }
  maj(Math.min(brut, .05)); rendu();
}
resize(); assis(); placeurF.put(V(X, 0, Z0 - 3.2), 0); placeurF.mode = 'idle'; U.black.value = 0; J.regard = false;
R3.compile(salle.scene, cam); R3.compile(film.scene, cam); $('go').disabled = false; $('go').textContent = 'Entrer dans la salle'; $('resume').hidden = !store.get('film');
document.fonts?.load('80px Limelight').catch(() => {});
requestAnimationFrame(boucle);
// Accès de test : fait avancer le jeu sans attendre l'affichage
window.DS = { J, F, U, S, cmd, film, salle, placeurF, placeurS, lance, intro, fin, reprise, joue, rendu, manuel: v => manuel = v, avance(s, cb) { for (let t = 0; t < s; t += 1 / 30) { cb?.(); maj(1 / 30); } }, get phase() { return phase; }, get ia() { return ia; }, get action() { return action; }, get cine() { return !!cine; } };
}
