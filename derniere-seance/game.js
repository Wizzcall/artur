// DERNIÈRE SÉANCE : rendu, joueurs, poursuite, mise en scène.
{
const $ = id => document.getElementById(id), V = V3, L = Lieu, E = Extrait;
const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v)), lerp = (a, b, t) => a + (b - a) * t, ease = t => t * t * (3 - 2 * t), wrap = a => Math.atan2(Math.sin(a), Math.cos(a)), plat = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);
const touch = matchMedia('(pointer:coarse)').matches, calme = matchMedia('(prefers-reduced-motion:reduce)').matches;
const store = { get(k) { try { return localStorage.getItem('ds.' + k); } catch { return null; } }, set(k, v) { try { localStorage.setItem('ds.' + k, v); } catch {} } };
const hasard = s => () => { s = s + 0x6D2B79F5 | 0; let t = Math.imul(s ^ s >>> 15, 1 | s); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };

// ---------- Rendu ----------
const R3 = new T.WebGLRenderer({ canvas: $('c'), antialias: false, powerPreference: 'high-performance' }); R3.shadowMap.enabled = true; R3.shadowMap.type = T.PCFShadowMap; R3.outputColorSpace = T.LinearSRGBColorSpace;
const cam = new T.PerspectiveCamera(75, 1, .06, 60); cam.rotation.order = 'YXZ'; const mk = (w, h, o) => new T.WebGLRenderTarget(w, h, { type: T.HalfFloatType, ...o }), rt = mk(4, 4, { samples: 4 }), b1 = mk(4, 4), b2 = mk(4, 4), filmRT = mk(640, 320); let qualite = 1;
const VS = 'varying vec2 u;void main(){u=uv;gl_Position=vec4(position.xy,0.,1.);}', passe = (f, un) => new T.ShaderMaterial({ uniforms: un, vertexShader: VS, fragmentShader: 'varying vec2 u;' + f, depthTest: false, depthWrite: false });
const H1 = 'float h1(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}';
const flou = passe('uniform sampler2D map;uniform vec2 d;uniform float seuil;void main(){vec3 k=vec3(0.);float w=0.;for(int i=-5;i<=5;i++){float g=exp(-float(i*i)/10.);vec3 c=texture2D(map,u+d*float(i)).rgb;c=max(c-seuil,0.);k+=min(c,4.)*g;w+=g;}gl_FragColor=vec4(k/w,1.);}', { map: { value: null }, d: { value: new T.Vector2() }, seuil: { value: 0 } });
const post = passe(`uniform sampler2D map,lueur;uniform float t,noir,flash,warp,peur,asp,expo,grain,rouge;${H1}
  void main(){vec2 c=u-.5,p=u;float r=length(c);p+=c*warp*.35*sin(r*26.-t*9.)*(1.-r);p.x+=warp*.05*(h1(vec2(floor(u.y*46.),floor(t*17.)))-.5);float ab=.0002+warp*.02+peur*.006*r;
  vec3 k=vec3(texture2D(map,p+c*ab).r,texture2D(map,p).g,texture2D(map,p-c*ab).b)+texture2D(lueur,p).rgb*.45;k*=expo;k=clamp((k*(2.51*k+.03))/(k*(2.43*k+.59)+.14),0.,1.);k=pow(k,vec3(1./2.2));
  float l=dot(k,vec3(.3,.59,.11));k=mix(vec3(l),k,.7-peur*.2);k*=mix(vec3(.93,.99,1.05),vec3(1.05,1.,.93),l);k=mix(k,k*k*(3.-2.*k),.35);k*=1.-smoothstep(.3,.98,r)*(.42+peur*.5);k=mix(k,k*vec3(1.2,.5,.45),rouge*smoothstep(.1,.7,r));
  k+=(h1(u*917.+fract(t)*31.)-.5)*(.022+grain);k=mix(k,vec3(1.,.96,.88),flash);k*=1.-noir;gl_FragColor=vec4(k,1.);}`, { map: { value: rt.texture }, lueur: { value: b1.texture }, t: { value: 0 }, noir: { value: 1 }, flash: { value: 0 }, warp: { value: 0 }, peur: { value: 0 }, rouge: { value: 0 }, asp: { value: 1 }, expo: { value: 1.5 }, grain: { value: 0 } });
const quad = new T.Mesh(new T.PlaneGeometry(2, 2), post); quad.frustumCulled = false; const pScene = new T.Scene(); pScene.add(quad); const pc = new T.Camera(), U = post.uniforms;
function taille() { const w = innerWidth || 1, h = innerHeight || 1, d = Math.min(devicePixelRatio || 1, 2) * qualite, W = Math.max(8, w * d | 0), H = Math.max(8, h * d | 0); R3.setPixelRatio(1); R3.setSize(W, H, false); rt.setSize(W, H); b1.setSize(W >> 2, H >> 2); b2.setSize(W >> 2, H >> 2); cam.aspect = w / h; cam.fov = w < h ? 84 : 66; cam.updateProjectionMatrix(); U.asp.value = w / h; }
addEventListener('resize', taille);

// ---------- Écran de la salle ----------
const carte = canvasTex(1024, 512, () => {}), ecran = new T.ShaderMaterial({
  uniforms: { map: { value: filmRT.texture }, carte: { value: carte }, voir: { value: 0 }, t: U.t, lum: { value: 0 }, bosse: { value: 0 }, casse: { value: 0 }, bug: { value: 0 }, c: { value: new T.Vector2(.5, .4) } },
  vertexShader: 'varying vec2 u;uniform float bosse,t;uniform vec2 c;void main(){u=uv;vec3 p=position;float d=length((uv-c)*vec2(2.,1.));p.z+=bosse*exp(-d*d*16.);gl_Position=projectionMatrix*modelViewMatrix*vec4(p,1.);}',
  fragmentShader: `varying vec2 u;uniform sampler2D map,carte;uniform float t,lum,voir,casse,bug;uniform vec2 c;${H1}
  void main(){vec2 p=u;float b=step(1.-bug*.6,h1(vec2(floor(u.y*24.),floor(t*13.))));p.x+=b*(h1(vec2(floor(u.y*24.),floor(t*13.)+3.))-.5)*.3;vec3 k=min(vec3(texture2D(map,p+vec2(bug*.012,0.)).r,texture2D(map,p).gb),1.6)*.95;vec4 a=texture2D(carte,u);k=mix(k,a.rgb,a.a*voir);
  k=mix(k,vec3(dot(k,vec3(.4,.4,.2)))*vec3(1.25,.55,.5),bug*.5);k*=.93+.07*h1(vec2(floor(t*24.),1.));
  vec2 q=(u-c)*vec2(2.,1.);float d=length(q),g=atan(q.y,q.x),n=9.,s=abs(fract(g/6.2832*n+h1(vec2(floor(d*9.),2.))*.07)-.5),ray=smoothstep(.014,.0,s*d)*smoothstep(1.1*casse,.0,d)*casse;float trou=smoothstep(.27,.25,d+.05*sin(g*7.)+.03*sin(g*13.))*casse;k=mix(k,vec3(.55,.6,.65),ray*.6);k*=1.-trou;
  vec2 e=smoothstep(vec2(0.),vec2(.008,.016),u)*smoothstep(vec2(0.),vec2(.008,.016),1.-u);k+=.012;gl_FragColor=vec4(k*lum*e.x*e.y+(h1(u*300.+fract(t))-.5)*.02,1.);}` });
const toile = new T.Mesh(new T.PlaneGeometry(11, 5.5, 80, 40), ecran); toile.position.set(0, 3.5, -10.95); L.scene.add(toile);
function ecrit(l, s = 110) { const x = carte.image.getContext('2d'); x.clearRect(0, 0, 1024, 512); x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillStyle = '#fff3d6'; x.strokeStyle = '#1c2c5a'; x.lineJoin = 'round'; x.lineWidth = s * .2; l.forEach((m, i) => { x.font = `400 ${i ? 46 : s}px Limelight, Georgia, serif`; const y = 256 + (i - (l.length - 1) / 2) * 116; x.strokeText(m, 512, y, 960); x.fillText(m, 512, y, 960); }); carte.needsUpdate = true; ecran.uniforms.voir.value = l.length ? 1 : 0; }

// ---------- Lumières ----------
const sc = L.scene; sc.background = new T.Color(0x010101); sc.fog = new T.Fog(0x050504, 9, 36); const amb = new T.HemisphereLight(0x8f8a78, 0x2a201a, .3); sc.add(amb);
const torche = new T.SpotLight(0xfff0d8, 0, 26, .55, .65, 1.15); torche.castShadow = true; torche.shadow.mapSize.set(touch ? 512 : 1024, touch ? 512 : 1024); torche.shadow.camera.near = .25; torche.shadow.bias = -.002; torche.shadow.normalBias = .03; sc.add(torche, torche.target);
const torche2 = new T.SpotLight(0xfff0d8, 0, 16, .5, .7, 1.2); sc.add(torche2, torche2.target); const feux = [0].map(() => { const l = new T.PointLight(0xffc070, 0, 9, 1.3); sc.add(l); return l; }), lueurE = new T.PointLight(0x9fc4ff, 0, 24, 1); lueurE.position.set(0, 3.6, -7.5); sc.add(lueurE);
const pTorche = new T.SpotLight(0xfff0d8, 5, 16, .5, .8, 1.2); Parvis.scene.add(pTorche, pTorche.target);
const noirSc = new T.Scene(); noirSc.background = new T.Color(0); const nl = new T.PointLight(0xfff0dc, 5, 12, 1.2), nl2 = new T.PointLight(0x5a7aff, 3, 12, 1.2), nl3 = new T.PointLight(0xff4a30, 0, 8, 1.2); noirSc.add(nl, nl2, nl3);
const bras = new T.Mesh(fuse([[box(.09, .09, .4), '#5b4f22', [0, 0, 0]], [box(.09, .005, .4), '#6e6029', [0, .046, 0]], [cyl(.024, .024, .2), '#26262a', [0, .02, -.32], [Math.PI / 2, 0, 0]], [cyl(.027, .04, .06), '#55555c', [0, .02, -.44], [Math.PI / 2, 0, 0]]]), new T.MeshBasicMaterial({ vertexColors: true, color: 0x9a9a9a, fog: false })); bras.frustumCulled = false; bras.visible = false; sc.add(bras);

// ---------- État ----------
const zip = new Zip(sc); zip.root.visible = false; const auScene = s => { if (zip.root.parent !== s) s.add(zip.root); };
const moi = { p: V(0, 0, 4), yaw: 0, pit: 0, y: 1.62, bob: 0, souffle: 1, cache: null, k: 0, vies: 3, slot: 0, bruit: 0, acc: false, court: false, inv: 0, esq: 0, dash: 0, dx: 0, dz: 0 }, cmd = { x: 0, y: 0, act: false, touches: {} };
let phase = 'titre', gen = null, lieu = Parvis, vueCam = cam, vueSc = Parvis.scene, filmOn = false, temps = 0, pause = false, sens = +(store.get('sens') || 1), manuel = false, partie = null, faits = new Set(), objets = [], chrono = 0, courant = false, tr = 0, secousse = 0, finVue = null, enLigne = null;
// ---------- Rôles, tickets et options ----------
// Contre un joueur qui incarne Zip, la troisième capture est définitive
const perduZ = k => partie?.zip >= 0 && k >= 3;
const jeSuisZip = () => !!partie?.ids && partie.zip === moi.slot && (phase === 'jeu'), seulHumain = () => !partie?.ids || (partie.zip >= 0 && partie.ids.length === 2);
let tickets = +(store.get('tickets') ?? 200), obj = { esq: 0, peur: 0, zip: 0 }, veutZip = store.get('veutzip') !== '0'; try { const o = JSON.parse(store.get('objets')); for (const k in obj) obj[k] = Math.max(0, o[k] | 0); } catch {}
const OPTIONS = [['esq', 'Esquive', 'Un bond qui te rend intouchable une seconde. 3 utilisations dans une partie.', 40], ['peur', 'Effrayer tout le monde', 'Un sursaut sur l’écran de tous les autres joueurs. À 2, 3 ou 4 joueurs.', 60], ['zip', 'Devenir Zip', 'C’est toi le monstre pendant toute la partie. Attrape chacun trois fois. À 2, 3 ou 4 joueurs.', 100]];
const garde = () => { store.set('tickets', tickets); store.set('objets', JSON.stringify(obj)); }, gagne = n => { tickets += n; garde(); };
function boutique() {
  $('solde').textContent = tickets + ' tickets'; $('cartes').replaceChildren(...OPTIONS.map(([k, n, d, prix]) => { const c = document.createElement('div'), h = document.createElement('b'), p = document.createElement('span'), b = document.createElement('button'); c.className = 'carte ' + k; h.textContent = n + (obj[k] ? ` (${obj[k]})` : ''); p.textContent = d; b.textContent = prix + ' tickets'; b.disabled = tickets < prix; b.setAttribute('aria-label', `Prendre ${n} pour ${prix} tickets`); b.onclick = () => { tickets -= prix; obj[k]++; garde(); Son.pick(); boutique(); }; c.append(h, p, b);
    if (k === 'zip' && obj.zip) { const t = document.createElement('button'); t.className = 'alt'; t.textContent = veutZip ? 'Prêt pour la prochaine partie' : 'Gardé pour plus tard'; t.onclick = () => { veutZip = !veutZip; store.set('veutzip', veutZip ? 1 : 0); boutique(); }; c.append(t); } return c; }));
}
const amis = new Map(); // id -> { slot, nom, p, but, yaw, fig, k, b, cache }
const Z = { etat: 'absent', p: V(0, 0, -9), yaw: 0, t: 12, cible: 0, seq: 0, dir: V(), vu: V(), perdu: 0, ch: [], tch: 0, dist: 0 }; let seqVue = 0, etatVu = 'absent';
const ZONES = { S: 'dans la salle', C: 'dans un couloir', R: 'dans la réserve', T: 'aux toilettes', E: 'au local électrique', A: 'dans la salle d’arcade', P: 'dans la cabine de projection', B: 'dans le bureau', L: 'dans le hall', V: 'à l’entrée', D: 'près d’une porte' };

// ---------- Interface ----------
let subT = 0; const dit = (t, s = 3.4) => { $('sub').textContent = t; $('sub').style.opacity = t ? 1 : 0; subT = s; }; let butT = ''; const but = t => { if (t !== butT) { butT = t; $('goalT').textContent = t; $('goal').hidden = !t; } };
const NB = 5, casesF = n => [...$('fus').children].forEach((c, i) => c.classList.toggle('on', i < n)); 
const ecranPlein = n => { for (const k of ['title', 'menu', 'end', 'shop']) $(k).hidden = k !== n; $('hud').hidden = !!n; };
function action() {
  if (phase !== 'jeu' || moi.k || gen) return null; const p = moi.p;
  if (jeSuisZip()) { if (Z.t > 0 && Z.etat !== 'chasse' && Z.etat !== 'guette') return null; for (const c of L.cachettes) if (plat(p, c.front) < 1.1) return { t: 'Fouiller', f: () => { const j = tous().find(a => a.c && plat(a.p, c.front) < 1.1); Son.rideau(.8); if (j) attrapeJ(j); else { passe2('sonne', 1.4); dit('Personne.', 1.2); } } }; return null; }
  if (moi.cache) return { t: 'Sortir', f: () => { moi.p.copy(moi.cache.front); moi.cache = null; $('slats').hidden = true; Son.rideau(.4); } };
  for (const o of objets) if (!faits.has('f' + o.i) && plat(p, o.p) < 1.35) return { t: 'Prendre', f: () => { gagne(5); fait('f' + o.i); } };
  if (!courant && plat(p, L.boitier) < 1.7) return trouves() === NB ? { t: 'Ouvrir la grille', f: () => fait('c' + ++tr) } : { t: 'Fusibles', f: () => { Son.locked(); dit(`Il manque ${NB - trouves()} fusible${trouves() < NB - 1 ? 's' : ''}.`); } };
  for (const a of amis.values()) if (a.k && !perduZ(a.k) && Math.hypot(p.x - xToile(a.slot), p.z + 9.9) < 1.7) return { t: 'Libérer ' + a.nom, f: () => { fait(`l${a.slot}-${a.k}`); Son.glitch(); } };
  for (const c of L.cachettes) if (plat(p, c.front) < .95) return { t: 'Se cacher', f: () => { moi.cache = c; moi.yaw = c.yaw; moi.pit = 0; $('slats').hidden = false; Son.rideau(.5); } };
  return null;
}
const xToile = s => (s - 1.5) * 2, trouves = () => { let n = 0; for (let i = 0; i < NB; i++) if (faits.has('f' + i)) n++; return n; };
function agir() { const a = action(); if (a) a.f(); }

// ---------- Faits partagés ----------
function fait(e) { if (faits.has(e)) return; faits.add(e); surFait(e); diffuse(true); }
function surFait(e) {
  if (e[0] === 'f' && e !== 'fin') { const o = objets[+e[1]]; if (o) o.m.visible = false; Son.pick(); const n = trouves(); casesF(n); L.voyants.forEach((v, i) => v.visible = i < n); if (n === NB) dit('Les cinq fusibles ! Direction le local électrique.'); else { dit(['', 'Quelque chose vient de courir dans le couloir.', 'Il a ri. Tout près.', 'Les affiches te suivent des yeux.', 'Plus qu’un. Il le sait aussi.'][n]); Son.roule(.6, Math.random() * 2 - 1); } panne = 2.2; Son.locked(); if (hote()) Z.t = Math.min(Z.t, n === NB ? 5 : 7); }
  if (e[0] === 'c') { courant = true; chrono = 75; tr = +e.slice(1); Son.impact(.7); Son.grille(); dit('La grille se lève. Cours !', 4); if (hote()) Z.t = 3; }
  if (e[0] === 'r') { courant = false; chrono = 0; Son.grille(); dit('La grille est retombée. Retourne au local électrique.', 5); }
  if (e[0] === 'l') { const [s, n] = e.slice(1).split('-').map(Number); if (s === moi.slot && n === moi.k) libere(); }
  if (e[0] === 'b') { const s = +e[1]; if (s !== moi.slot && phase === 'jeu' && !gen && !moi.k) joue(blague([...amis.values()].find(a => a.slot === s)?.nom || 'un joueur')); }
  if (e === 'fin') lanceFin(partie.fin); if (e === 'perdu') lanceFin(3);
}

// ---------- Réseau ----------
const hote = () => { if (!partie?.ids) return true; const la = new Set([Reseau.moi(), ...Reseau.gens().map(g => g.peer)]); return partie.ids.find(i => la.has(i)) === Reseau.moi(); };
const idMaitre = () => { const la = new Set([Reseau.moi(), ...Reseau.gens().map(g => g.peer)]), z = partie.ids[partie.zip]; return z && la.has(z) ? z : partie.ids.find(i => la.has(i)); }, maitre = () => !partie?.ids || idMaitre() === Reseau.moi();
let tNet = 0, compte = null, compteN = 0, allezT = 0;
const monNom = () => court($('nom').value) || 'Joueur';
const r2 = v => Math.round(v * 100) / 100;
function diffuse(force) {
  if (phase === 'parvis') Reseau.dis({ n: monNom(), x: r2(moi.p.x), z: r2(moi.p.z), r: r2(moi.yaw), d: compte ? compte.n : 0, v: obj.zip && veutZip ? 1 : 0, a: moi.acc ? 1 : 0, j: 0, e: null, m: null, s: null, k: null });
  else if (partie?.ids) Reseau.dis({ n: monNom(), s: moi.slot, x: r2(moi.p.x), z: r2(moi.p.z), r: r2(moi.yaw), b: r2(moi.bruit), k: moi.k, c: moi.cache ? 1 : 0, a: moi.acc ? 1 : 0, i: moi.inv > 0 ? 1 : 0, j: phase === 'jeu' ? 2 : 1, e: [...faits], m: maitre() ? { e: Z.etat, x: r2(Z.p.x), z: r2(Z.p.z), r: r2(Z.yaw), c: Z.cible, q: Z.seq } : null });
}
function recoit(dt) {
  const gens = Reseau.gens(), vus = new Set();
  for (const g of gens) {
    const d = g.presence; if (phase === 'parvis' ? d.j !== 0 : !partie?.ids?.includes(g.peer)) continue; vus.add(g.peer);
    let a = amis.get(g.peer); if (!a) { const slot = partie ? partie.ids.indexOf(g.peer) : (amis.size + 1) % 4; a = { slot, p: V(num(d.x), 0, num(d.z)), yaw: 0, fig: makeJoueur(slot), k: 0, b: 0 }; lieu.scene.add(a.fig.root); amis.set(g.peer, a); a.nom = court(d.n) || 'Joueur'; const e = new T.Sprite(new T.SpriteMaterial({ map: canvasTex(256, 64, (x, w, h) => { x.clearRect(0, 0, w, h); x.font = '600 38px system-ui, sans-serif'; x.textAlign = 'center'; x.fillStyle = COULEURS[slot]; x.strokeStyle = '#000'; x.lineWidth = 7; x.strokeText(a.nom, 128, 44, 250); x.fillText(a.nom, 128, 44, 250); }), depthWrite: false, fog: false })); e.scale.set(1, .25, 1); e.position.y = 2.15; a.fig.root.add(e); }
    a.d = num(d.d, 0, 0, 4); a.b = num(d.b, 0, 0, 1); a.k = num(d.k, 0, 0, 99) | 0; a.c = d.c === 1; a.v = d.v === 1; a.acc = d.a === 1; a.inv = d.i === 1 ? 1 : 0; a.j = d.j; const bx = num(d.x), bz = num(d.z), px = a.p.x, pz = a.p.z, f = Math.min(1, dt * 9); if (Math.hypot(bx - px, bz - pz) > 4) a.p.set(bx, 0, bz); else { a.p.x = lerp(px, bx, f); a.p.z = lerp(pz, bz, f); } a.yaw += wrap(num(d.r) - a.yaw) * f;
    const r = a.fig.root; r.visible = !a.c && phase !== 'film' && a.slot !== partie?.zip; r.scale.setScalar(1); if (a.k) { r.position.set(xToile(a.slot), 1.5, -10.8); r.rotation.y = 0; r.scale.setScalar(1.2); frappe(a.fig, temps * 7 + a.slot); } else { r.position.set(a.p.x, lieu.sol(a.p.z), a.p.z); r.rotation.y = a.yaw + Math.PI; a.fig.cone.visible = phase === 'jeu'; marcheJoueur(a.fig, Math.min(.2, Math.hypot(a.p.x - px, a.p.z - pz)), dt || .016, a.acc); }
    if (partie) { if (Array.isArray(d.e)) for (const e of d.e.slice(0, 40)) if (typeof e === 'string' && /^(f[0-4]|fin|perdu|[cr]\d{1,2}|[lb][0-3]-\d{1,2})$/.test(e) && !faits.has(e) && phase === 'jeu') { faits.add(e); surFait(e); if (!partie) return; }
      if (d.m && typeof d.m === 'object' && g.peer === idMaitre()) { if (ETATS.includes(d.m.e)) Z.etat = d.m.e; const n = V(num(d.m.x), 0, num(d.m.z)); if (plat(n, Z.p) > 4) Z.p.copy(n); else Z.p.lerp(n, Math.min(1, dt * 10)); Z.yaw += wrap(num(d.m.r) - Z.yaw) * Math.min(1, dt * 10); Z.cible = num(d.m.c, 0, 0, 3) | 0; Z.seq = num(d.m.q, 0, 0, 9999) | 0; } }
  }
  for (const [id, a] of amis) if (!vus.has(id)) { a.fig.root.removeFromParent(); amis.delete(id); if (phase === 'jeu') dit(a.nom + ' a quitté la séance.'); }
  tNet -= dt; if (tNet < 0) { tNet = .1; diffuse(); }
}
const videAmis = () => { for (const a of amis.values()) a.fig.root.removeFromParent(); amis.clear(); };

// ---------- Devant le cinéma : les quatre entrées ----------
function majParvis(dt) {
  const d = Parvis.porteDe(moi.p), liste = n => [...amis.entries()].filter(([, a]) => a.d === n).map(([i]) => i);
  for (const q of Parvis.portes) { const n = liste(q.n).length + (d === q ? 1 : 0); Parvis.ecrit(q, q.n === 1 ? '1 JOUEUR' : q.n + ' JOUEURS', compte && d === q ? `Départ dans ${Math.ceil(compte.t)} s` : `${Math.min(n, q.n)} / ${q.n}`); q.halo.material.opacity = d === q ? .34 : .13 + .04 * Math.sin(temps * 2 + q.x); }
  if (d && liste(d.n).length >= d.n && !compte) { but('Cette entrée est pleine. Prends-en une autre.'); return; }
  if (!d) { compte = null; but(enLigne === null ? 'Avance vers une entrée : 1, 2, 3 ou 4 joueurs.' : enLigne ? 'Choisis ton entrée. Tes amis prennent la même.' : 'Le multijoueur n’est pas disponible ici. L’entrée 1 joueur marche.'); return; }
  const n = liste(d.n).length + 1; if (!compte || compte.n !== d.n) { compte = { n: d.n, t: 10, avec: n }; Son.poincon(); } if (n > compte.avec) { compte.t = Math.max(compte.t, 10); Son.poincon(); } compte.avec = n;
  const av = Math.ceil(compte.t); compte.t -= dt; if (Math.ceil(compte.t) !== av && compte.t > 0) Son.glass(); but(`${n} / ${d.n} joueur${d.n > 1 ? 's' : ''}. La séance commence dans ${Math.max(0, Math.ceil(compte.t))} s`);
  const ids = [Reseau.moi(), ...liste(d.n)].sort().slice(0, d.n), chef = ids[0];
  for (const { peer: id, presence: { go: g } } of Reseau.gens()) { if (g && typeof g === 'object' && Array.isArray(g.i) && g.i.length <= 4 && g.i[0] === id && g.i.includes(Reseau.moi()) && g.g !== allezT) { allezT = g.g; return entre({ code: court(g.c, 20), ids: g.i.map(String), graine: num(g.g, 1, 0, 1e9) | 0, fin: num(g.f, 0, 0, 2) | 0, zip: num(g.z, -1, -1, g.i.length - 1) | 0 }); } }
  if (compte.t <= 0 && (chef === Reseau.moi() || compte.t < -4)) {
    const seul = ids.length < 2 || compte.t < -4, vol = ids.map((id, i) => (id === Reseau.moi() ? obj.zip && veutZip : amis.get(id)?.v) ? i : -1).filter(i => i >= 0), z = seul || !vol.length ? -1 : vol[Math.random() * vol.length | 0], graine = Math.random() * 1e9 | 0, der = +(store.get('fin') ?? -1); let fin = Math.random() * 3 | 0; if (fin === der) fin = (fin + 1 + (Math.random() * 2 | 0)) % 3; const code = 'seance' + graine.toString(36);
    if (!seul) allezT = graine, Reseau.dis({ go: { c: code, i: ids, g: graine, f: fin, z } }); entre({ code, ids: seul ? null : ids, graine, fin, zip: z });
  }
}
function entre(p) { compte = null; joue((function* () { Son.creak(); const y = moi.yaw; yield* anime(1.1, k => { U.noir.value = k; moi.p.z = Math.max(-3.2, moi.p.z - .012); moi.yaw = lerp(y, 0, k); }); if (p.ids) { yield* attends(.8); let ok = null; Reseau.rejoint(p.code).then(v => ok = v); let t = 0; while (ok === null && t < 8) t += yield; if (!ok) p.ids = null; } else Reseau.dis({ go: null, j: 1, d: 0 }); videAmis(); prepare(p); yield* cineFilm(); })()); }
function prepare(p) { L.formes.forEach(m => m.visible = true);
  prises = 0; partie = p; faits = new Set(); courant = false; chrono = 0; tr = 0; seqVue = 0; etatVu = 'absent'; Object.assign(moi, { k: 0, vies: 3, cache: null, souffle: 1, acc: false, court: false, inv: 0, dash: 0, esq: 0, slot: p.ids ? Math.max(0, p.ids.indexOf(Reseau.moi())) : 0, bruit: 0 }); p.zip ??= -1; if (p.ids && p.zip === moi.slot) { obj.zip = Math.max(0, obj.zip - 1); garde(); } zcB = zcD = 0; Object.assign(Z, { etat: 'absent', t: 16, seq: 0, ch: [], perdu: 0 }); Z.p.set(0, 0, -9);
  const h = hasard(p.graine), l = L.emplacements.map(([i, j]) => L.pos(i, j)).sort(() => 0).map(v => [h(), v]).sort((a, b) => a[0] - b[0]).map(a => a[1]), ch = [l.shift()]; for (const e of [9, 6, 0]) for (const v of l) if (ch.length < NB && !ch.includes(v) && ch.every(c => plat(c, v) > e)) ch.push(v);
  objets.forEach(o => o.m.removeFromParent()); objets = ch.map((v, i) => { const m = new T.Mesh(fusibleGeo(), matVC); m.position.set(v.x, L.sol(v.z) + .93, v.z); m.rotation.z = 1.25; const g = new T.Mesh(ball(.2, 14, 10), new T.MeshBasicMaterial({ color: 0xff7a40, transparent: true, opacity: .1, blending: T.AdditiveBlending, depthWrite: false })); m.add(g); L.scene.add(m); return { i, p: v, m, g }; });
  casesF(0); L.voyants.forEach(v => v.visible = false); L.affiches.forEach(a => { if (a.mauvais) { a.material.map = a.material.emissiveMap = a.bon; a.mauvais = false; } }); L.rideauFer.position.y = L.sol(L.grille.z); L.aube.visible = false; lieu = L; moi.p.copy(L.places[moi.slot]); moi.p.z -= CASE; moi.yaw = 0; moi.pit = 0; ecran.uniforms.casse.value = 0; ecran.uniforms.bug.value = 0; ecran.uniforms.bosse.value = 0;
}

// ---------- Mise en scène ----------
function* attends(s) { let t = 0; while (t < s) t += yield; } function* anime(s, f) { let t = 0; while (t < s) { t += yield; f(Math.min(1, t / s), t); } }
const joue = g => { gen = g; gen.next(); }; const teteP = V(), avantT = V();
const pose = (m, o = {}) => { zip.mode = m; zip.gueule = o.g ?? 0; zip.herisse = o.h ?? 0; zip.cri = o.c ?? 0; zip.k = o.k ?? 0; zip.regard = o.r || [0, 0]; zip.oeil = o.y || [0, 0]; if (o.net) zip.q = null; };
function visage(c, d, dx = 0, dy = 0, roule = 0, vers = 0) { zip.root.updateMatrixWorld(true); zip.o.tete.getWorldPosition(teteP); const s = zip.root.scale.x, r = zip.root.rotation.y; avantT.set(Math.sin(r), 0, Math.cos(r)); teteP.y += .05 * s; if (d > .15 && c.aspect < 1) d *= 1.55; c.position.copy(teteP).addScaledVector(avantT, d + .12 * s); c.position.x += Math.cos(r) * dx; c.position.z -= Math.sin(r) * dx; c.position.y += dy; c.lookAt(teteP.x, teteP.y + vers, teteP.z); c.rotateZ(roule); }
const zoom = k => { cam.fov = (cam.aspect < 1 ? 84 : 66) * k; cam.updateProjectionMatrix(); };
function* cineFilm() {
  phase = 'film'; ecranPlein(null); $('hud').className = 'cine'; vueCam = cam; vueSc = L.scene; auScene(E.scene); zip.root.visible = false; E.gentil.visible = true; E.jour(1); E.arret(); filmOn = true; const eu = ecran.uniforms, siege = L.places[moi.slot]; eu.lum.value = 0; ecrit([]); moi.p.copy(siege); moi.y = 1.2; moi.yaw = Math.atan2(siege.x, siege.z + 10.9); moi.pit = .09; zoom(cam.aspect < 1 ? 1.08 : 1); torche.intensity = 0; amb.intensity = .3; but(''); let rien = 0; $('passer').hidden = !(store.get('vu') && !partie.ids); passer = false; const E2 = E.cam;
  const suite = function* (s, f) { let t = 0; while (t < s && !passer) { t += yield; f(Math.min(1, t / s), t); } };
  E.gentil.position.set(-20, 0, 0); E.gentil.rotation.y = Math.PI / 2; E2.position.set(-17, 1.5, 6); E2.lookAt(-20, 1.1, 0); Son.rattle(.05); yield* anime(1.4, k => { U.noir.value = 1 - k; eu.lum.value = k * .85; });
  ecrit(['BANDE-ANNONCE']); yield* suite(1.6, () => {}); ecrit([]); let pas = 0;
  yield* suite(4.2, (k, t) => { const x = -20 + t * 7; E.gentil.position.x = x; E.court(t, 3.2); E2.position.set(x + 3.4 - k * 2, 1.2 + k * .5, 5.4 - k * 1.4); E2.lookAt(x, 1.1, 0); if ((pas -= .016) < 0) { pas = .19; Son.patte(.22, 0, 1); } }); 
  yield* suite(1.7, (k, t) => { const x = 10 + t * 7; E.gentil.position.x = x; E.court(t, 3.2); E2.position.set(x + 2.6, .5 + k * .5, .5); E2.lookAt(x, 1.25, 0); }); ecrit(['ZIP !', 'Plus vite que la peur'], 220); Son.impact(.4); yield* suite(1.7, () => {}); ecrit([]);
  // Il s'arrête et vous regarde
  E.arret(); const X = 24; E.gentil.position.set(X, 0, 0); yield* suite(1.1, k => { E.gentil.rotation.y = Math.PI / 2 - ease(k) * Math.PI / 2; E2.position.set(X, 1.35, 5.5 - k); E2.lookAt(X, 1.2, 0); }); Son.rattle(0); yield* suite(1.8, k => { E2.position.set(X, 1.35, 4.5 - k * 2.2); E2.lookAt(X, 1.35, 0); });
  if (passer) Son.rattle(0); $('passer').hidden = true; E.gentil.position.set(X, 0, 0); E.gentil.rotation.y = 0; Son.glitch(); yield* anime(1.2, (k, t) => { E.jour(1 - k); eu.bug.value = k * .8; E.gentil.visible = calme || Math.sin(t * 17) > -.4; }); E.gentil.visible = false; eu.bug.value = .15; yield* attends(.9);
  // La vraie version, par à-coups
  zip.root.visible = true; zip.root.scale.setScalar(1); zip.root.rotation.set(0, 0, 0); zip.root.position.set(X, 0, -9); const lum = E.lampe ||= new T.PointLight(0xcfd8ff, 12, 14, 1.2); E.scene.add(lum); lum.position.set(X, 2.6, 3); pose('guette', { net: 1 }); E2.position.set(X, 1.7, 4.2); E2.lookAt(X, 1.6, 0);
  for (const [z, m, g] of [[-9, 'guette', 0], [-4.5, 'ecoute', .1], [-.8, 'renifle', .25]]) { zip.root.position.z = z; pose(m, { g, net: 1 }); zip.anime(.01); Son.glitch(); eu.bug.value = .8; yield* attends(.12); eu.bug.value = .1; yield* attends(1); }
  pose('guette', { g: .1, net: 1 }); zip.anime(.01); Son.souffle(1, 0); yield* anime(1.7, k => { visage(E2, 1.15 - k * .5); zip.gueule = .1 + k * .25; }); for (let i = 0; i < 3; i++) { Son.locked(); secousse = .5; yield* anime(.55, k => { eu.bosse.value = Math.sin(k * Math.PI) * (.5 + i * .3); eu.casse.value = i * .12 * Math.min(1, k * 6) || eu.casse.value; }); }
  // Il crève l'écran
  Son.verre(); Son.scream(2, .7); U.flash.value = calme ? .15 : .5; secousse = 1.4; eu.casse.value = 1; eu.bug.value = 1; E.scene.remove(lum); auScene(L.scene); filmOn = false; pose('sort', { g: .5, h: .5, net: 1 }); lueurE.color.set(0xbcd0ff);
  zip.root.position.set(0, 1.9, -11); yield* anime(2.8, (k, t) => { zip.root.position.set(0, lerp(1.9, .6, ease(clamp(k * 1.7 - .5))), lerp(-11, -8.9, ease(k))); zip.k = k; zip.ph = t; zoom(1 - .4 * ease(k)); moi.yaw = Math.atan2(siege.x, siege.z + 10.9 - k * 2); eu.lum.value = .8 * (.8 + .2 * Math.sin(t * 40)); if (Math.random() < .05) Son.patte(.7, 0); moi.pit = lerp(moi.pit, -.03, .03); });
  zip.root.position.y = L.sol(-8.9); pose('guette', { r: [0, -.6] }); Son.creak(); yield* anime(1.5, k => zip.regard = [0, lerp(-.7, .7, ease(k))]); zip.regard = [0, 0]; Son.clics(.9, 0); yield* attends(.7); pose('ouvre', { g: 1, h: 1, c: 1 }); Son.scream(0, .75); secousse = 1; yield* anime(1.7, k => { U.warp.value = Math.sin(k * Math.PI) * .25; zoom(.6 - .06 * k); }); U.warp.value = 0;
  // Puis il disparaît
  pose('boule'); Son.moteur(.9, 0); yield* anime(.75, k => zoom(.54 + .46 * ease(k))); Son.fuse(1, 0); const x1 = siege.x; yield* anime(.55, k => { zip.root.position.set(x1 * k * .9, L.sol(lerp(-8.9, siege.z, k)) + Math.sin(k * Math.PI) * 2.2 + k * 1.2, lerp(-8.9, siege.z + 2.5, k)); }); secousse = 1; Son.impact(1); zip.root.visible = false; eu.lum.value = 0; U.noir.value = 1; yield* attends(1.6);
  $('hud').classList.remove('cine'); store.set('vu', 1); debutJeu(); Son.pick(); yield* anime(.8, k => { U.noir.value = 1 - k; moi.y = lerp(1.2, 1.62, ease(k)); }); dit(jeSuisZip() ? 'Tu es Zip. Laisse-leur 12 secondes d’avance, puis attrape-les tous.' : partie.zip >= 0 ? 'Zip, c’est l’un de vous. Trouvez les fusibles et sortez !' : 'Il a disparu. La salle est vide… et la grille du cinéma est fermée.', 5); yield* attends(1.2);
}
let passer = false;
function debutJeu() { phase = 'jeu'; zoom(1); moi.yaw = 0; moi.p.copy(L.places[moi.slot]); moi.p.z -= CASE; moi.y = 1.62; zip.root.visible = false; auScene(L.scene); vueSc = L.scene; vueCam = cam; lieu = L; Son.air(.3); ecran.uniforms.lum.value = 0; Object.assign(Z, { etat: 'absent', t: jeSuisZip() ? 12 : 9 }); if (jeSuisZip()) moi.p.set(0, 0, -9.3), moi.yaw = Math.PI; }

// Sept sursauts différents, tirés d'un sac pour ne jamais se répéter
let sac = []; const cs = new T.PerspectiveCamera(70, 1, .03, 30);
function scene2() { auScene(noirSc); vueSc = noirSc; vueCam = cs; cs.aspect = cam.aspect; cs.fov = cam.aspect < 1 ? 82 : 62; cs.updateProjectionMatrix(); zip.root.visible = true; zip.root.position.set(0, 0, 0); zip.root.rotation.set(0, 0, 0); zip.root.scale.setScalar(1); nl.position.set(.25, 1.15, 1.35); nl2.position.set(-1.6, 2.9, -.3); nl.color.set(0xffe2bd); nl2.color.set(0xb01812); nl.intensity = 9; nl2.intensity = 9; U.grain.value = .05; nl3.intensity = 0; U.noir.value = 0; }
const eclat = v => { U.flash.value = calme ? v * .25 : v; };
const SURSAUTS = [
  function* gueule() { pose('ouvre', { net: 1 }); zip.anime(.3); Son.scream(0); eclat(.5); yield* anime(1.15, (k, t) => { zip.gueule = Math.min(1.1, t * 9); zip.herisse = Math.min(1, t * 4); zip.cri = 1; visage(cs, lerp(1.7, .19, 1 - (1 - k) ** 7), Math.sin(t * 60) * .035, Math.cos(t * 53) * .035, Math.sin(t * 38) * .06); }); },
  function* plafond() { pose('guette', { net: 1 }); zip.anime(.4); nl.intensity = 1.2; Son.creak(); yield* anime(.5, k => { visage(cs, .8, 0, 0, Math.PI); cs.position.y += 1.6; }); Son.scream(1); eclat(.35); nl.intensity = 11; pose('ouvre', { g: 1, h: 1, c: 1 }); yield* anime(1.2, (k, t) => { const c = Math.exp(-t * 5) * Math.cos(t * 16); visage(cs, .52 - k * .22, Math.sin(t * 6) * .07, 0, Math.PI + Math.sin(t * 9) * .12); cs.position.y += c * 1.2; }); },
  function* dos() { pose('guette', { net: 1 }); zip.anime(.4); zip.root.visible = false; Son.souffle(1.3, .9); yield* attends(.8); zip.root.visible = true; yield* anime(.28, k => { visage(cs, .5); cs.rotateY((1 - ease(k)) * 3); }); yield* anime(.22, () => visage(cs, .5)); Son.scream(3); eclat(.4); pose('attaque', { g: 1, h: 1, c: 1 }); zip.vite = 20; yield* anime(1, (k, t) => visage(cs, .5 - k * .2, Math.sin(t * 70) * .03, 0, Math.sin(t * 31) * .1)); },
  function* acoups() { pose('guette', { net: 1 }); zip.anime(.4); for (const [d, m, g] of [[6, 'guette', 0], [3.6, 'ecoute', .1], [1.9, 'renifle', .3], [.9, 'guette', .45]]) { U.noir.value = 1; Son.locked(); yield* attends(.2); pose(m, { g, net: 1 }); zip.anime(.01); visage(cs, d); U.noir.value = 0; yield* attends(.2); } U.noir.value = 1; yield* attends(.4); U.noir.value = 0; Son.scream(5); eclat(.4); pose('ouvre', { g: 1, h: 1, c: 1, net: 1 }); yield* anime(1, (k, t) => visage(cs, .3, Math.sin(t * 80) * .025, Math.sin(t * 67) * .025)); },
  function* avale() { pose('attaque', { g: .3, net: 1 }); zip.anime(.4); Son.scream(4); nl3.intensity = 4; yield* anime(1.9, (k, t) => { zip.gueule = Math.min(1.25, .3 + t * 1.6); zip.cri = .6; visage(cs, lerp(.75, -.13, ease(k)), 0, lerp(.02, -.13, k), Math.sin(t * 5) * .1, lerp(0, -.13, k)); nl3.position.copy(cs.position); U.warp.value = k * .3; }); U.warp.value = 0; U.noir.value = 1; Son.locked(); yield* attends(.4); },
  function* murmure() { pose('guette', { net: 1 }); zip.anime(.4); nl.intensity = 1.6; Son.gresil(); yield* anime(1.15, k => { visage(cs, .42, .34 - ease(k) * .3, 0, .1); zip.oeil = [lerp(-.5, .3, k), 0]; }); yield* attends(.35); nl.intensity = 12; Son.scream(3, 1.1); eclat(.45); pose('ouvre', { g: 1, h: 1, c: 1 }); zip.vite = 24; yield* anime(.95, (k, t) => visage(cs, .4 - k * .16, .03 * Math.sin(t * 63), 0, .1 + Math.sin(t * 44) * .1)); },
  function* boule() { pose('boule'); cs.position.set(0, .7, 0); cs.lookAt(0, .55, -9); let n = 0; yield* anime(1, (k, t) => { zip.root.position.set(Math.sin(t * 9) * .3, Math.abs(Math.sin(t * 9)) * .2, lerp(-9, -1.1, k * k)); nl.position.set(0, 2, zip.root.position.z + 1.5); if ((n -= .016) < 0) { n = .11; Son.roule(.4 + k, 0); } cs.lookAt(0, .55, -9); }); zip.root.position.set(0, 0, 0); nl.position.set(.4, 2.6, 2); pose('attaque', { g: 1, h: 1, c: 1, net: 1 }); zip.anime(.01); Son.scream(1); Son.verre(); eclat(.5); yield* anime(1.1, (k, t) => visage(cs, .55 - k * .3, Math.sin(t * 75) * .03, 0, Math.sin(t * 29) * .12)); },
];
function* sursaut(n) { if (n === undefined) { if (!sac.length) { sac = SURSAUTS.map((_, i) => i).sort(() => Math.random() - .5); if (sac[sac.length - 1] === +store.get('sursaut')) sac.reverse(); } n = sac.pop(); store.set('sursaut', n); } Micro.assourdi(3); navigator.vibrate?.([200, 60, 300]); U.warp.value = 0; $('hud').classList.add('cine'); dit(''); scene2(); zip.vite = 16; yield* SURSAUTS[n](); U.noir.value = 1; U.grain.value = 0; zip.vite = 9; if (phase === 'jeu') $('hud').classList.remove('cine'); zip.root.visible = false; auScene(L.scene); vueSc = L.scene; vueCam = cam; }
let prises = 0;
function* blague(nom) { yield* sursaut(); yield* attends(.3); yield* anime(.5, k => U.noir.value = 1 - k); dit(`C’était ${nom} ! Aucun mal, juste la peur.`, 3.5); }
let tPeur = 0, tEsq = 0, zcB = 0, zcD = 0, nPeur = 0;
function effraie() { if (!partie?.ids || !obj.peur || tPeur > 0 || gen || phase !== 'jeu') return; obj.peur--; garde(); tPeur = 25; fait(`b${moi.slot}-${++nPeur % 100}`); dit('Tout le monde vient de sursauter.', 2.5); }
function esquive() { if (jeSuisZip() || tEsq > 0 || moi.k || moi.cache || gen || phase !== 'jeu') return; if (!moi.esq) { if (!obj.esq) return; obj.esq--; garde(); moi.esq = 3; } moi.esq--; tEsq = 3; moi.inv = 1; moi.dash = .28; const c = Math.cos(moi.yaw), s = Math.sin(moi.yaw), [x, y] = Math.hypot(cmd.x, cmd.y) > .2 ? [cmd.x, cmd.y] : [0, 1], l = Math.hypot(x, y); moi.dx = (x * c + y * s) / l; moi.dz = (-x * s + y * c) / l; Son.whoosh(.5); }
function foncer() { if (!jeSuisZip() || zcB > 0 || !['guette', 'chasse'].includes(Z.etat)) return; zcB = 8; passe2('elan', .7); }
function disparais() { if (!jeSuisZip() || zcD > 0 || !['guette', 'chasse'].includes(Z.etat)) return; zcD = 22; passe2('absent', 4); }
function attrape() {
  moi.cache = null; $('slats').hidden = true; moi.k = ++prises; moi.acc = false; const solo = seulHumain(); if (solo) moi.vies--;
  joue((function* () {
    yield* sursaut(); if (!partie) return; if (solo) { const n = moi.vies; moi.k = 0; moi.p.copy(L.places[0]); moi.p.z -= CASE; moi.yaw = 0; moi.pit = 0; Z.etat = 'absent'; Z.t = 16; yield* attends(1); if (n <= 0) return void fait('perdu'); yield* anime(1, k => U.noir.value = 1 - k); dit(n === 1 ? 'Tu te réveilles dans ton fauteuil. La prochaine fois sera la dernière.' : 'Tu te réveilles dans ton fauteuil. Il joue avec toi.', 4.5); }
    else { moi.p.set(xToile(moi.slot), 0, -10.2); moi.yaw = Math.PI; moi.pit = -.1; yield* attends(.6); yield* anime(1, k => U.noir.value = 1 - k); dit(perduZ(moi.k) ? 'Trois fois pris. Tu restes dans l’écran.' : 'Tu es enfermé dans l’écran. Un ami peut te libérer depuis la scène.', 5); }
  })());
}
function libere() { moi.k = 0; moi.p.set(xToile(moi.slot), 0, -9.4); moi.yaw = Math.PI; dit('Libre !'); Son.glitch(); }

// ---------- Trois fins au hasard, plus la mauvaise ----------
const FINS = [['L’aube', 'Vous sortez. Derrière vous, l’enseigne s’éteint. Le film ne sera plus jamais projeté.'], ['Deuxième séance', 'Vous n’êtes jamais sortis. C’était la suite du film.'], ['Il connaît la sortie', 'La grille n’enfermait pas les clients. Elle l’enfermait, lui.'], ['Place occupée', 'La salle n’est plus vide. Il a gardé un fauteuil pour chacun.']];
function lanceFin(n) { L.formes.forEach(m => m.visible = false); phase = 'fin'; but(''); dit(''); $('hud').classList.add('cine'); joue(cineFin(n)); }
function* cineFin(n) {
  const P = Parvis, figs = [moi.slot, ...[...amis.values()].map(a => a.slot)].filter(s => !partie.ids || s !== partie.zip).map(s => makeJoueur(s)), place = (s, f) => { figs.forEach((g, i) => { s.add(g.root); g.cone.visible = false; f(g, i); }); }; for (const a of amis.values()) a.fig.root.visible = false; Micro.assourdi(60); $('slats').hidden = true; moi.cache = null; const n0 = U.noir.value; yield* anime(.8, k => { U.noir.value = Math.max(n0, k); U.flash.value = 0; }); Son.air(.12); Son.rattle(0); pTorche.intensity = 0; zip.root.visible = false; cam.rotation.set(0, 0, 0); vueCam = cs; cs.aspect = cam.aspect; cs.fov = cam.aspect < 1 ? 74 : 50; cs.updateProjectionMatrix();
  if (n === 0 || n === 2) {
    const jour = n === 0, bg = P.scene.background.clone(); vueSc = P.scene; if (jour) { P.scene.background.set(0xd98a6a); P.scene.fog.color.set(0xd98a6a); P.amb.intensity = 2.6; P.amb.color.set(0xffc8a0); }
    place(P.scene, (g, i) => { g.root.position.set((i - (figs.length - 1) / 2) * .9, 0, -4.3); }); let av = 0;
    yield* anime(5, (k, t) => { U.noir.value = Math.max(0, 1 - k * 5); figs.forEach((g, i) => { const z = -4.3 + Math.min(4.6, t * 1.15); marcheJoueur(g, z - g.root.position.z, .016); g.root.position.z = z; }); cs.position.set(2.2 - k * 1.4, 1.5, 4.6); cs.lookAt(0, 1.5, -3); if ((av -= .016) < 0) { av = .5; Son.step(false, false); } if (jour && k > .72) P.enseigne.visible = P.bulbs.visible = k < .8 || (k > .84 && k < .88); });
    if (jour) { yield* anime(3, k => { cs.position.set(.8, 1.5 + k * 1.6, 4.6 + k * 3); cs.lookAt(0, 2 + k, -3); U.flash.value = ease(k) * .9; }); P.enseigne.visible = P.bulbs.visible = true; }
    else {
      auScene(P.scene); zip.root.visible = true; zip.root.scale.setScalar(1); zip.root.rotation.set(0, 0, 0); pose('guette', { net: 1 }); Son.souffle(.9, 0);
      for (const z of [-3.6, -2, -.75]) { U.noir.value = 1; Son.locked(); yield* attends(.35); zip.root.position.set(.15, 0, z); U.noir.value = 0; cs.position.set(1.5, 1.6, 4.4); cs.lookAt(0, 1.6, -1); yield* attends(1.3); } pose('ouvre', { g: 1, h: 1 }); Son.scream(4, .5); yield* attends(.5); yield* sursaut(4);
    }
    P.scene.background.copy(bg); P.scene.fog.color.copy(bg); P.amb.intensity = 1.5; P.amb.color.set(0x5a6a90);
  } else {
    vueSc = L.scene; auScene(L.scene); amb.intensity = 1.7; ecran.uniforms.casse.value = 0; ecran.uniforms.bug.value = 0; ecran.uniforms.lum.value = .9; const s0 = L.places[0], assis = (g, i) => { const p = [0, 1, -1, -2][i] * CASE * 1; g.root.position.set(s0.x - 1.6 + p, L.sol(s0.z) - .16, s0.z + .05); g.root.rotation.y = Math.PI; g.legs.forEach(l => { l.th.rotation.x = -1.5; l.sh.rotation.x = 1.5; }); g.arms.forEach(a => a.up.rotation.x = -.7); };
    place(L.scene, assis); const zx = s0.x - 1.6 + 2 * CASE; zip.root.position.set(zx, L.sol(s0.z), s0.z - .05); zip.root.rotation.set(0, Math.PI, 0); zip.root.scale.setScalar(.82); pose('assise', { net: 1 }); zip.anime(.4); zip.root.visible = n === 3; Son.rattle(.05);
    if (n === 1) { ecrit(['ZIP ! 2', 'Avec vous'], 190); yield* anime(4, k => { U.noir.value = Math.max(0, 1 - k * 4); cs.position.set(s0.x - 1.4, L.sol(s0.z) + 1.9, s0.z + 2.6 - k * .5); cs.lookAt(s0.x * .3, 3, -10); }); zip.root.visible = true; Son.creak(); }
    const cy = L.sol(s0.z) + 1.35; let n2 = 0; yield* anime(5, (k, t) => { U.noir.value = n === 3 ? Math.max(0, 1 - k * 4) : 0; pose('applaud', { r: [0, ease(clamp(k * 2 - .8)) * .2], g: .2 * k }); zip.ph = t * 2.4; if (Math.floor(t * 2.4) !== n2) { n2 = Math.floor(t * 2.4); Son.clap(); } cs.position.set(s0.x - .65, cy + .8, s0.z - 3.3 + k * .5); cs.lookAt(s0.x - .6, cy - .2, s0.z); }); Son.rattle(0); U.noir.value = 1; Son.locked(); yield* attends(.8); if (n === 1) yield* sursaut(5); else yield* sursaut();
    amb.intensity = .3; ecrit([]);
  }
  pTorche.intensity = 5; figs.forEach(g => g.root.removeFromParent()); zip.root.visible = false; zip.root.scale.setScalar(1); if (n < 3) store.set('fin', n); const vues = new Set((store.get('fins') || '').split('').filter(Boolean)); vues.add(String(n)); store.set('fins', [...vues].join('')); const v3 = [0, 1, 2].filter(i => vues.has(String(i))).length;
  const z = partie.ids && partie.zip === moi.slot, prime = z ? (n === 3 ? 60 : 15) : n < 3 ? (partie.ids ? 60 : 40) : 10; gagne(prime);
  U.noir.value = 1; U.flash.value = 0; finVue = n; $('endT').textContent = z ? (n === 3 ? 'Tu les as tous eus' : 'Ils se sont échappés') : FINS[n][0]; $('endP').textContent = FINS[n][1]; $('score').textContent = `+${prime} tickets. Fins trouvées : ${v3} sur 3`; Son.air(0); ecranPlein('end'); $('again').focus();
}

// ---------- Zip : il voit très bien, et il entend ta vraie voix ----------
const ETATS = ['absent', 'guette', 'rode', 'elan', 'fonce', 'sonne', 'chasse', 'fouille', 'attrape'];
const tous = () => [{ slot: moi.slot, p: moi.p, yaw: moi.yaw, k: moi.k || (gen && !moi.cache ? 1 : 0), b: moi.bruit, c: !!moi.cache, acc: moi.acc, inv: moi.inv > 0 }, ...[...amis.values()].filter(a => a.j === 2)].filter(a => !a.k && !(partie?.ids && a.slot === partie.zip));
// Accroupi : caché derrière les fauteuils et les meubles, et moins visible de loin
const voitZ = j => !j.c && plat(Z.p, j.p) < (j.acc ? 8 : 19) && L.voit(Z.p, j.p) && (!j.acc || plat(Z.p, j.p) < 1.6 || L.voit(Z.p, j.p, L.ouvert)), regarde = j => { const dx = Z.p.x - j.p.x, dz = Z.p.z - j.p.z; return Math.abs(wrap(Math.atan2(-dx, -dz) - j.yaw)) < .75 && L.voit(j.p, Z.p); };
function passe2(e, t) { Z.etat = e; Z.t = t; Z.ch = []; Z.tch = 0; } const disparait = () => passe2('absent', Math.max(5, 13 - trouves() * 1.6) * (courant ? .45 : 1) * (.7 + Math.random() * .6));
function va(but, v, dt) { Z.tch -= dt; if (Z.tch <= 0 || !Z.ch.length) { Z.tch = .35; Z.ch = L.chemin(Z.p, but); } let c = Z.ch[0]; while (c && plat(L.pos(...c), Z.p) < .3) { Z.ch.shift(); c = Z.ch[0]; } const b = c ? L.pos(...c) : but, d = plat(b, Z.p); if (d > .02) { const s = Math.min(1, v * dt / d); Z.yaw += wrap(Math.atan2(b.x - Z.p.x, b.z - Z.p.z) - Z.yaw) * Math.min(1, dt * 9); Z.p.x += (b.x - Z.p.x) * s; Z.p.z += (b.z - Z.p.z) * s; } }
function attrapeJ(j) { if (j.inv) { passe2('sonne', 1.4); return; } Z.cible = j.slot; Z.seq++; passe2('attrape', 1.2); }
function cerveau(dt) {
  const J = tous(); Z.t -= dt; if (!J.length) { if (Z.etat !== 'attrape' && Z.etat !== 'absent') disparait(); if (Z.etat === 'attrape' && Z.t < 0) disparait(); return; }
  const j = J.find(a => a.slot === Z.cible) || J[0], fort = J.reduce((a, b) => b.b > a.b ? b : a);
  switch (Z.etat) {
    case 'absent': Z.t -= fort.b * dt * 9; if (Z.t < 0) {
      const c = fort.b > .2 ? fort : J[Math.random() * J.length | 0]; Z.cible = c.slot; const loin = L.libres.filter(p => { const d = plat(p, c.p); return d > 6.5 && d < 13; }), vus = loin.filter(p => L.voit(p, c.p)), derr = vus.filter(p => !(Math.abs(wrap(Math.atan2(c.p.x - p.x, c.p.z - p.z) - c.yaw)) < 1.2)), rode = derr.length && Math.random() < .35, l = rode ? derr : vus.length ? vus : loin; if (!l.length) { Z.t = 2; break; }
      Z.p.copy(l[Math.random() * l.length | 0]); Z.yaw = Math.atan2(c.p.x - Z.p.x, c.p.z - Z.p.z); if (c.c || !vus.length) { Z.vu.copy(c.p); passe2('fouille', 11); } else rode ? passe2('rode', 14) : passe2('guette', 2.6 + Math.random() * 1.8); } break;
    case 'guette': Z.yaw += wrap(Math.atan2(j.p.x - Z.p.x, j.p.z - Z.p.z) - Z.yaw) * dt * 5; if (Z.t < 0) { if (j.c || !L.voit(Z.p, j.p)) { Z.vu.copy(j.p); passe2(Math.random() < .5 ? 'fouille' : 'absent', 8); } else passe2('elan', 1.05); } break;
    case 'rode': va(j.p, 1.7, dt); if (J.some(regarde)) passe2('elan', .9); else if (plat(Z.p, j.p) < 1.1 && !j.c) attrapeJ(j); else if (Z.t < 0 || j.c) disparait(); break;
    case 'elan': Z.yaw += wrap(Math.atan2(j.p.x - Z.p.x, j.p.z - Z.p.z) - Z.yaw) * dt * (Z.t > .3 ? 9 : 0); if (Z.t < 0) { Z.dir.set(Math.sin(Z.yaw), 0, Math.cos(Z.yaw)); Z.dist = 13; passe2('fonce', 2); } break;
    case 'fonce': ruee(J, dt); break;
    case 'sonne': if (Z.t < 0) passe2('chasse', 12 + trouves()); break;
    case 'chasse': { const p = J.filter(voitZ).sort((a, b) => plat(a.p, Z.p) - plat(b.p, Z.p))[0]; if (p) { Z.cible = p.slot; Z.vu.copy(p.p); Z.perdu = 0; } else Z.perdu += dt; va(p ? p.p : Z.vu, 3.1 + trouves() * .08 + (courant ? .2 : 0), dt); if (p && plat(p.p, Z.p) < .85) attrapeJ(p); else if (j.c && Z.perdu < .5 && plat(j.p, Z.p) < 2.4) attrapeJ(j); else if (Z.perdu > 3.2) passe2('fouille', 8); else if (Z.t < 0) disparait(); break; }
    case 'fouille': { if (fort.b > .25) Z.vu.copy(fort.p); if (plat(Z.p, Z.vu) > 1.5) va(Z.vu, 1.7, dt); const v = J.find(voitZ); if (v) { Z.cible = v.slot; passe2('elan', .8); } else { const h = J.find(a => a.c && plat(a.p, Z.p) < 3.2 && a.b > .3); if (h) attrapeJ(h); else if (Z.t < 0) disparait(); } break; }
    case 'attrape': if (Z.t < 0) disparait(); break;
  }
}
function ruee(J, dt) { let mur = false; for (let i = 0; i < 4 && !mur; i++) { const s = 9 * dt / 4; Z.p.addScaledVector(Z.dir, s); Z.dist -= s; const a = Z.p.clone(); L.collide(a, .3); if (plat(a, Z.p) > .004) { const g = a.clone().sub(Z.p).normalize(); if (Z.dir.dot(g) < -.55) mur = true; Z.p.copy(a); } const v = J.find(q => !q.c && !q.inv && plat(q.p, Z.p) < .8); if (v) return attrapeJ(v); } if (mur || Z.dist < 0) passe2('sonne', mur ? 1.9 : 1.1); }
// Zip dirigé par un joueur
function cerveauJoueur(dt) {
  const J = tous(), e = Z.etat; Z.t -= dt; zcB -= dt; zcD -= dt; if (e === 'fonce') { ruee(J, dt); moi.p.copy(Z.p); return; }
  Z.dist = 0; const d = plat(Z.p, moi.p); Z.p.copy(moi.p); Z.yaw = wrap(moi.yaw + Math.PI);
  if (e === 'elan') { if (Z.t < 0) { Z.dir.set(Math.sin(Z.yaw), 0, Math.cos(Z.yaw)); passe2('fonce', 2); Z.dist = 13; } return; }
  if (['absent', 'sonne', 'attrape'].includes(e) && Z.t > 0) return; if (e === 'attrape') return passe2('absent', 11);
  Z.imm = d > .003 ? 0 : (Z.imm || 0) + dt; Z.etat = Z.imm > .3 ? 'guette' : 'chasse'; const v = J.find(q => !q.c && !q.inv && plat(q.p, Z.p) < .95); if (v) attrapeJ(v);
}
const son3 = p => { const d = plat(p, moi.p), a = wrap(Math.atan2(-(p.x - moi.p.x), -(p.z - moi.p.z)) - moi.yaw); return [clamp(1.15 - d / 17), -Math.sin(a) * .9]; }; let pasZ = 0, avantZ = V();
const pense = dt => { if (maitre()) jeSuisZip() ? cerveauJoueur(dt) : cerveau(dt); }; let tHurle = 0;
function majZip(dt) { tHurle -= dt;
  pense(dt); const [v, pan] = son3(Z.p), e = Z.etat, d = plat(Z.p, moi.p);
  if (e !== etatVu) { etatVu = e; if (e === 'guette') { Son.gresil(); if (d < 14 && L.voit(Z.p, moi.p)) Son.clics(v * .7, pan); } if (e === 'elan') { Son.moteur(v, pan); Micro.assourdi(1); } if (e === 'fonce') { Son.fuse(v, pan); Micro.assourdi(1); } if (e === 'sonne') { Son.impact(v * .7); if (d < 6) secousse = .6; } if (e === 'chasse' && tHurle < 0) { tHurle = 9; Son.hurle(v * .8, pan); Micro.assourdi(2); } if (e === 'fouille') Son.souffle(v, pan); if (e === 'absent') Son.whoosh(.35); }
  if (Z.seq !== seqVue) { seqVue = Z.seq; if (Z.cible === moi.slot && !moi.k && !gen) return attrape(); if (partie.ids && Z.cible !== moi.slot) { const a = [...amis.values()].find(q => q.slot === Z.cible); dit(`${a ? a.nom : 'Un joueur'} est dans l’écran ! Va le libérer.`, 4); Son.hurle(.5, 0); } }
  const la = e !== 'absent' && e !== 'attrape'; zip.root.visible = la || jeSuisZip(); const pas = plat(avantZ, Z.p); avantZ.copy(Z.p); pasZ += pas;
  if (la || jeSuisZip()) { zip.root.position.set(Z.p.x, L.sol(Z.p.z), Z.p.z); zip.root.rotation.set(0, Z.yaw, 0); zip.root.scale.setScalar(1); zip.ph += pas / (e === 'chasse' ? 1.7 : 1.1); zip.k = clamp(pas / Math.max(dt, .001) / 3);
    const m = { guette: ['guette', 0, .2], rode: ['rampe', .25, 0], elan: ['elan', .4, 1], fonce: ['boule', 0, 0], sonne: ['ouvre', 1, 1, 1], chasse: ['galop', .55 + .25 * Math.sin(temps * 9), .7, .4], fouille: [plat(Z.p, Z.vu) > 1.6 ? 'marche' : 'renifle', .15, .1] }[e] || ['guette', 0, 0]; zip.mode = m[0]; zip.gueule += (m[1] - zip.gueule) * Math.min(1, dt * 8); zip.herisse += (m[2] - zip.herisse) * Math.min(1, dt * 6); zip.cri = m[3] || 0;
    zip.regard = e === 'guette' || e === 'sonne' ? [0, 0] : zip.regard; if (pasZ > (e === 'chasse' ? .85 : e === 'fonce' ? .7 : .75)) { pasZ = 0; e === 'fonce' ? Son.roule(v, pan) : Son.patte(v * (e === 'rode' ? .25 : 1), pan, e === 'chasse'); } if (e === 'fouille' && Math.random() < dt * .4) Son.souffle(v, pan); }
  const danger = la && !jeSuisZip() ? clamp(1.25 - d / 12) * (e === 'rode' ? .15 : 1) : 0; U.peur.value += (danger - U.peur.value) * Math.min(1, dt * 3); U.rouge.value = U.peur.value * .7; coeur -= dt; if (danger > .25 && coeur < 0) { coeur = 1.15 - danger * .6; Son.heart(.3 + danger * .5); }
}
let coeur = 0;

// ---------- Joueur ----------
function majJoueur(dt) {
  let { x, y } = cmd; const t = cmd.touches; if (t.KeyA || t.KeyQ || t.ArrowLeft) x -= 1; if (t.KeyD || t.ArrowRight) x += 1; if (t.KeyW || t.KeyZ || t.ArrowUp) y -= 1; if (t.KeyS || t.ArrowDown) y += 1; let l = Math.hypot(x, y), zz = jeSuisZip(), court2 = !zz && !moi.acc && l > .3 && (moi.court || t.ShiftLeft || cmd.course) && moi.souffle > 0; if (l < .1) moi.court = false; if (l > 1) { x /= l; y /= l; l = 1; }
  if (moi.cache || moi.k || gen || (zz && (['elan', 'fonce', 'sonne', 'attrape'].includes(Z.etat) || phase !== 'jeu'))) l = 0; if (!gen) moi.y += ((moi.acc ? .95 : 1.62) - moi.y) * Math.min(1, dt * 10); moi.inv = Math.max(0, moi.inv - dt); tPeur -= dt; tEsq -= dt; if (moi.dash > 0) { moi.dash -= dt; for (let i = 0; i < 4; i++) { moi.p.x += moi.dx * 11 * dt / 4; moi.p.z += moi.dz * 11 * dt / 4; lieu.collide(moi.p, .27); } } if (moi.vide) { court2 = false; if (moi.souffle > .35) moi.vide = false; } if (moi.souffle <= 0) { moi.vide = true; moi.court = false; }
  const v = (zz ? (Z.etat === 'absent' ? 5 : 3.5) : court2 ? 4.3 : moi.acc ? 1.4 : 2.5) * l, c = Math.cos(moi.yaw), s = Math.sin(moi.yaw), ax = moi.p.x, az = moi.p.z; if (l > .08) { const dx = (x * c + y * s) * v * dt, dz = (-x * s + y * c) * v * dt, n = Math.ceil(Math.hypot(dx, dz) / .15) || 1; for (let i = 0; i < n; i++) { moi.p.x += dx / n; moi.p.z += dz / n; lieu.collide(moi.p, .27); } }
  const d = Math.hypot(moi.p.x - ax, moi.p.z - az); moi.souffle = clamp(moi.souffle + (court2 && d > .001 ? -dt / 7 : dt / 6)); const b = moi.bob; moi.bob += d * 1.25; if (Math.floor(b) !== Math.floor(moi.bob) && d > 0) Son.step(court2, lieu === L && 'SCVDA'.includes(L.zone(moi.p)));
  moi.bruit = Micro.maj(dt);
}
let tiers = store.get('vue') === '3', mon = makeJoueur(0), monSlot = 0; const avantM = V();
function placeCam(dt) {
  secousse = Math.max(0, secousse - dt * 1.6); const q = calme ? 0 : secousse * .03; let y = lieu.sol(moi.p.z) + moi.y + (calme ? 0 : Math.sin(moi.bob * Math.PI * 2) * .022); cam.position.set(moi.p.x, y, moi.p.z); if (moi.cache) { cam.position.lerpVectors(moi.cache.p, moi.cache.front, .55); cam.position.y = lieu.sol(moi.cache.p.z) + 1.5; moi.yaw = moi.cache.yaw + clamp(wrap(moi.yaw - moi.cache.yaw), -.7, .7); } if (moi.k && phase === 'jeu') { cam.position.set(xToile(moi.slot), 3, -10.7); }
  const zz = jeSuisZip(), der3 = (phase === 'parvis' || (phase === 'jeu' && (tiers || zz))) && !moi.cache && !moi.k; if (der3) { const c = Math.cos(moi.pit), D = V(Math.sin(moi.yaw) * c, -Math.sin(moi.pit), Math.cos(moi.yaw) * c), m = zz ? 3.4 : 2.9, o = cam.position.clone(); o.y += zz ? .75 : .3; let k = .3; for (; k < m; k += .12) { const q = o.clone().addScaledVector(D, k + .25); if (lieu === L ? !L.vide(...L.cell(q)) || q.y > L.sol(q.z) + 2.75 && L.zone(q) !== 'S' : q.z > 9) break; } cam.position.copy(o).addScaledVector(D, k); cam.position.y = Math.max(cam.position.y, lieu.sol(cam.position.z) + .25); }
  if (mon.root.parent !== lieu.scene) lieu.scene.add(mon.root); if (monSlot !== moi.slot) { monSlot = moi.slot; mon.root.removeFromParent(); mon = makeJoueur(monSlot); lieu.scene.add(mon.root); } mon.root.visible = der3 && !zz && phase !== 'titre'; if (mon.root.visible) { mon.root.position.set(moi.p.x, lieu.sol(moi.p.z), moi.p.z); mon.root.rotation.y = moi.yaw + Math.PI; mon.cone.visible = false; marcheJoueur(mon, Math.min(.3, plat(moi.p, avantM)), Math.max(dt, .001), moi.acc); } avantM.copy(moi.p);
  cam.rotation.set(moi.pit + (Math.random() - .5) * q, moi.yaw + (Math.random() - .5) * q, (Math.random() - .5) * q); cam.updateMatrixWorld(); const f = V(0, 0, -1).applyQuaternion(cam.quaternion), t = lieu === Parvis ? pTorche : torche; t.position.set(moi.p.x, lieu.sol(moi.p.z) + moi.y, moi.p.z); if (!der3) t.position.copy(cam.position); else t.position.addScaledVector(f, .4); bras.visible = phase === 'jeu' && !der3 && !moi.cache && !moi.k; if (bras.visible) { bras.quaternion.copy(cam.quaternion); bras.position.copy(cam.position).add(V(cam.aspect < 1 ? .25 : .34, -.3 + Math.sin(moi.bob * Math.PI * 2) * .008, cam.aspect < 1 ? -.44 : -.52).applyQuaternion(cam.quaternion)); } t.position.add(V(.18, -.2, 0).applyQuaternion(cam.quaternion)); t.target.position.lerp(t.position.clone().addScaledVector(f, 6), Math.min(1, dt * 14)); t.target.updateMatrixWorld();
}
let clig = 1, panne = 0;
let tLoin = 6, vuAff = 0; const vueP = p => { const dx = p.x - moi.p.x, dz = p.z - moi.p.z; return Math.abs(wrap(Math.atan2(-dx, -dz) - moi.yaw)) < 1.05 && Math.hypot(dx, dz) < 22 && L.voit(moi.p, p); };
function majBizarre(dt) {
  if ((tLoin -= dt) < 0) { tLoin = 7 + Math.random() * 12; if (!gen) Son.loin(Math.random() * 7 | 0); }
  // Les formes sous les draps se rapprochent dans ton dos, et te font face
  for (const m of L.formes) if ((m.t -= dt) < 0) { m.t = .7; if (vueP(m.position)) continue; m.t = 3 + Math.random() * 6; const l = L.siegesP.filter(p => { const d = plat(p, moi.p); return d > 1.3 && d < 13 && !vueP(p) && L.formes.every(f => f === m || plat(f.position, p) > .5); }); if (l.length) m.position.copy(l[Math.random() * l.length | 0]); m.rotation.y = Math.atan2(moi.p.x - m.position.x, moi.p.z - m.position.z); }
  for (const a of L.affiches) if (a.mal && trouves() > 0 && !vueP(a.position) && plat(a.position, moi.p) < 16) { a.bon ||= a.material.map; a.material.map = a.material.emissiveMap = a.mal; a.mauvais = true; }
  if (!vueP(L.carton.position)) L.carton.rotation.y = Math.atan2(moi.p.x - L.carton.position.x, moi.p.z - L.carton.position.z);
}
function majLumieres(dt) {
  const jeu = phase === 'jeu', la = jeu && Z.etat !== 'absent' && !jeSuisZip(), pres = la ? clamp(1.25 - plat(Z.p, moi.p) / 11) : 0; panne = Math.max(0, panne - dt); const but2 = panne > 0 ? .03 : phase === 'film' ? .07 : phase === 'fin' ? .55 : phase === 'titre' ? (Math.sin(temps * 1.7) > .96 && !calme ? .12 : .95) : (Math.random() < pres * .2 ? .2 : 1) * (courant ? 1.25 : .95); clig += (but2 - clig) * Math.min(1, dt * (but2 < clig ? 25 : 9)); L.al.value = clig; L.ampoule.color.setScalar(.1 + 2.6 * clig);
  torche.intensity = jeu && !moi.k && !moi.cache ? 34 * (la ? clamp((plat(Z.p, moi.p) - .3) / 4.5, .15, 1) : 1) : 0; if (jeu || phase === 'titre') amb.intensity = (jeSuisZip() ? 1.4 : .5) * (.4 + .6 * clig); const l = L.lampes.reduce((a, b) => plat(a, moi.p) < plat(b, moi.p) ? a : b), f = feux[0]; f.position.set(l.x, l.y - .4, l.z); f.intensity = jeu ? 2.2 * clig : phase === 'titre' ? 0 : 0;
  lueurE.intensity = ecran.uniforms.lum.value * (phase === 'film' || phase === 'fin' ? 16 * (.85 + .15 * Math.sin(temps * 13)) : 0); let a = null; if (jeu) for (const q of amis.values()) if (!q.k && !q.c && (!a || plat(q.p, moi.p) < plat(a.p, moi.p))) a = q; torche2.intensity = a ? 10 : 0; if (a) { const h = L.sol(a.p.z) + 1.25; torche2.position.set(a.p.x, h, a.p.z); torche2.target.position.set(a.p.x - Math.sin(a.yaw) * 5, h - .3, a.p.z - Math.cos(a.yaw) * 5); torche2.target.updateMatrixWorld(); }
  objets.forEach(o => { o.m.rotation.y = temps; o.g.material.opacity = .1 + .07 * Math.sin(temps * 3); });
}
function majJeu(dt) {
  if (chrono > 0) { chrono -= dt; L.rideauFer.position.y = Math.min(L.sol(L.grille.z) + 2.9, L.rideauFer.position.y + dt * .9); if (chrono <= 0 && hote()) { chrono = 0; fait('r' + tr); } } else if (!courant) L.rideauFer.position.y = Math.max(L.sol(L.grille.z), L.rideauFer.position.y - dt * 3); $('chrono').textContent = chrono > 0 ? Math.ceil(chrono) + ' s' : ''; $('chrono').hidden = !(chrono > 0);
  const J = tous(), n = trouves(); if (hote() && !gen) { const H = [moi, ...amis.values()].filter(a => a.slot !== partie.zip); if (!seulHumain() && H.length && H.every(a => a.k)) { return fait('perdu'); } if (courant && J.length && J.every(j => plat(j.p, L.grille) < 2.1)) return fait('fin'); }
  // Repère : l'objectif le plus proche
  let c = null; if (jeSuisZip()) { const j = J.filter(a => !a.c && (plat(a.p, moi.p) < 12 || a.b > .25)).sort((a, b) => plat(a.p, moi.p) - plat(b.p, moi.p))[0]; c = j ? j.p : null; const H = [...amis.values()]; but(Z.etat === 'absent' && Z.t > 4.5 ? `Tu seras visible dans ${Math.ceil(Z.t)} s` : partie.ids.length === 2 ? 'Attrape-le trois fois' : `Dans l’écran : ${H.filter(a => a.k).length} sur ${H.length}`); } else if (!moi.k) { if (courant) c = L.grille; else if (n === NB) c = L.boitier; else for (const o of objets) if (!faits.has('f' + o.i) && (!c || plat(o.p, moi.p) < plat(c, moi.p))) c = o.p; const pris = [...amis.values()].find(a => a.k && !perduZ(a.k)); if (pris && !courant) c = V(xToile(pris.slot), 0, -9.6); if (pris) but(`Libère ${pris.nom} depuis la scène, devant l’écran`); else but(courant ? (plat(moi.p, L.grille) < 2.1 ? 'Attends les autres !' : 'Sors par la grille du hall !') : n === NB ? 'Mets les fusibles au local électrique' : `Fusible ${n + 1} sur ${NB} : ${ZONES[L.zone(c)] || 'tout près'}`); } else but(perduZ(moi.k) ? 'Pris trois fois : tu regardes la fin d’ici' : 'Un ami peut te libérer depuis la scène');
  $('nav').style.display = c ? '' : 'none'; if (c) { $('dist').textContent = Math.round(plat(c, moi.p)) + ' m'; $('arrow').style.transform = `rotate(${-wrap(Math.atan2(-(c.x - moi.p.x), -(c.z - moi.p.z)) - moi.yaw)}rad)`; }
  $('vies').textContent = !seulHumain() || jeSuisZip() ? '' : '♥'.repeat(Math.max(0, moi.vies));
}

// ---------- Boucle ----------
function pas(dt) {
  temps += dt; U.t.value = temps % 1000; U.flash.value = Math.max(0, U.flash.value - dt * 3); if (subT > 0 && (subT -= dt) <= 0) dit('', 0);
  if (phase === 'titre') { cs.aspect = cam.aspect; cs.fov = cam.aspect < 1 ? 78 : 50; cs.updateProjectionMatrix(); const h = cam.aspect < 1; const A = L.pos(9, 31), B = L.pos(9, h ? 25 : 26); cs.position.set(A.x + Math.sin(temps * .3) * .12 + (h ? 0 : -.35), 1.5 + L.sol(A.z), A.z); cs.lookAt(B.x + (h ? 0 : -.75), L.sol(B.z) + (h ? .95 : 1.35), B.z); auScene(L.scene); zip.root.visible = true; zip.root.position.set(B.x, L.sol(B.z), B.z); zip.root.rotation.set(0, 0, 0); zip.root.scale.setScalar(1); zip.mode = 'guette'; zip.herisse = .25; zip.gueule = .12 + .08 * Math.sin(temps); vueCam = cs; vueSc = L.scene; U.noir.value = Math.max(0, U.noir.value - dt); }
  if (phase === 'parvis' || phase === 'jeu') { majJoueur(dt); if (phase === 'parvis' || partie?.ids) recoit(dt); } else if (partie?.ids) { Micro.maj(dt); recoit(dt); }
  if (gen) { const g = gen, r = g.next(dt); if (r.done && gen === g) gen = null; } else if (phase === 'parvis') majParvis(dt);
  if (phase === 'jeu') { if (vueSc !== noirSc) majZip(dt); else pense(dt); if (phase === 'jeu') majJeu(dt); if (phase === 'jeu') majBizarre(dt); } if (phase !== 'titre') { placeCam(dt); }
  if (zip.root.visible) { if (vueSc === noirSc || phase !== 'jeu') { zip.anime(dt); } else if (plat(Z.p, moi.p) < 26) zip.anime(dt); } majLumieres(dt);
  if (phase === 'titre' || phase === 'parvis') { for (const l of Parvis.portes) l.halo.visible = true; if (phase === 'titre') for (const q of Parvis.portes) Parvis.ecrit(q, q.n === 1 ? '1 JOUEUR' : q.n + ' JOUEURS', 'Entrée'); }
  const a = action(); $('act').hidden = !a; boutons(); if (a && $('actT').textContent !== a.t) $('actT').textContent = a.t; $('stam').style.opacity = moi.souffle < .99 && phase === 'jeu' ? 1 : 0; $('stam').firstElementChild.style.width = moi.souffle * 100 + '%'; $('mic').hidden = !Micro.actif; $('mic').firstElementChild.style.width = Micro.niveau * 100 + '%';
}
const met = (id, voir, txt, off) => { const b = $(id); if (b.hidden === !!voir) b.hidden = !voir; if (voir) { const c = b.lastElementChild; if (c.textContent !== txt) c.textContent = txt; if (b.disabled !== !!off) b.disabled = !!off; } };
function boutons() {
  const j = phase === 'jeu', z = jeSuisZip(), h = (j || phase === 'parvis') && !z && !moi.cache && !moi.k, s = t => t > 0 ? Math.ceil(t) + ' s' : ''; met('bCourir', h, '', moi.vide); met('bAcc', h, ''); $('bCourir').classList.toggle('on', moi.court); $('bAcc').classList.toggle('on', moi.acc);
  met('bEsq', j && h && (moi.esq || obj.esq), '' + (tEsq > 0 ? Math.ceil(tEsq) + ' s' : '×' + (moi.esq || 3)), tEsq > 0); met('bPeur', j && partie?.ids && obj.peur, tPeur > 0 ? Math.ceil(tPeur) + ' s' : '×' + obj.peur, tPeur > 0); met('bBoule', z, '' + s(zcB), zcB > 0); met('bDisp', z, '' + s(zcD), zcD > 0); $('bVue').hidden = !j || z; $('bShop').hidden = phase !== 'parvis';
}
function rendu() {
  if (filmOn) { R3.setRenderTarget(filmRT); R3.render(E.scene, E.cam); } R3.setRenderTarget(rt); R3.render(vueSc, vueCam); quad.material = flou; const f = flou.uniforms; f.map.value = rt.texture; f.seuil.value = .75; f.d.value.set(1.6 / b1.width, 0); R3.setRenderTarget(b2); R3.render(pScene, pc); f.map.value = b2.texture; f.seuil.value = 0; f.d.value.set(0, 1.6 / b1.height); R3.setRenderTarget(b1); R3.render(pScene, pc); quad.material = post; R3.setRenderTarget(null); R3.render(pScene, pc);
}
let der = 0, lent = 0, nIm = 0; function boucle(t) { requestAnimationFrame(boucle); if (manuel) return; const brut = (t - der) / 1000; der = t; if (pause || document.hidden) return; const dt = Math.min(.05, brut); lent += brut; if (++nIm === 90) { const m = lent / 90; if (m > .025 && qualite > .5 && m < .4) { qualite *= .82; taille(); } nIm = lent = 0; } pas(dt); rendu(); }

// ---------- Commandes ----------
const doigts = new Map(), stick = $('stick'); const cv = $('c');
cv.addEventListener('pointerdown', e => { if (phase === 'titre') return; try { cv.setPointerCapture(e.pointerId); } catch {} const g = e.pointerType !== 'mouse' && e.clientX < innerWidth * .45 && ![...doigts.values()].some(d => d.g); doigts.set(e.pointerId, { g, x: e.clientX, y: e.clientY, x0: e.clientX, y0: e.clientY }); if (g) { stick.hidden = false; stick.style.left = e.clientX + 'px'; stick.style.top = e.clientY + 'px'; } });
cv.addEventListener('pointermove', e => { const d = doigts.get(e.pointerId); if (!d) return; if (d.g) { let x = (e.clientX - d.x0) / 52, y = (e.clientY - d.y0) / 52; const l = Math.hypot(x, y); if (l > 1) { x /= l; y /= l; } cmd.x = x; cmd.y = y; stick.firstElementChild.style.transform = `translate(${x * 42}px,${y * 42}px)`; } else if (phase === 'parvis' || phase === 'jeu') { moi.yaw = wrap(moi.yaw - (e.clientX - d.x) * .0052 * sens); moi.pit = clamp(moi.pit - (e.clientY - d.y) * .0042 * sens, -1.2, 1.2); } d.x = e.clientX; d.y = e.clientY; });
const leve = e => { const d = doigts.get(e.pointerId); if (!d) return; doigts.delete(e.pointerId); if (d.g) { cmd.x = cmd.y = 0; stick.hidden = true; stick.firstElementChild.style.transform = ''; } }; cv.addEventListener('pointerup', leve); cv.addEventListener('pointercancel', leve);
addEventListener('keydown', e => { if (e.target.tagName === 'INPUT') return; cmd.touches[e.code] = true; if (!e.repeat) { if (e.code === 'KeyE') agir(); if (e.code === 'KeyC' || e.code === 'ControlLeft') accroupi(); if (e.code === 'Space') { e.preventDefault(); jeSuisZip() ? foncer() : esquive(); } if (e.code === 'KeyF') jeSuisZip() ? disparais() : effraie(); if (e.code === 'KeyV') vue(); } if (e.code === 'Escape' && !e.repeat && phase !== 'titre' && phase !== 'fin') menu(!pause); }); addEventListener('keyup', e => cmd.touches[e.code] = false); addEventListener('blur', () => cmd.touches = {}); $('act').addEventListener('click', agir); const accroupi = () => { if (jeSuisZip()) return; moi.acc = !moi.acc; moi.court = false; }, vue = () => { tiers = !tiers; store.set('vue', tiers ? 3 : 1); };
$('bCourir').onclick = () => { if (moi.vide) return; moi.court = !moi.court; if (moi.court) moi.acc = false; }; $('bAcc').onclick = accroupi; $('bEsq').onclick = esquive; $('bPeur').onclick = effraie; $('bBoule').onclick = foncer; $('bDisp').onclick = disparais; $('bVue').onclick = vue;
let retour = null; const ouvre = r => { retour = r; boutique(); ecranPlein('shop'); }; $('bShop').onclick = () => ouvre(null); $('shopT').onclick = () => ouvre('title'); $('shopE').onclick = () => ouvre('end'); $('fermer').onclick = () => { ecranPlein(retour); };
$('passer').onclick = () => passer = true;
function menu(o) { pause = o && !partie?.ids; ecranPlein(o ? 'menu' : null); if (pause) Son.pause(true); else Son.pause(false); if (o) $('back').focus(); }
$('pause').onclick = () => menu(true); $('back').onclick = () => menu(false); $('sens').value = sens; $('sens').oninput = e => { sens = +e.target.value; store.set('sens', sens); }; $('vol').oninput = e => Son.volume(+e.target.value); $('msens').value = store.get('msens') || 1; const ms = () => { Micro.sensibilite(+$('msens').value); store.set('msens', $('msens').value); }; $('msens').oninput = ms; ms(); $('nom').value = store.get('nom') || ''; $('nom').onchange = () => store.set('nom', monNom());
function parvis() { gen = null; pause = false; if (partie?.ids) Reseau.quitte(); partie = null; videAmis(); objets.forEach(o => o.m.removeFromParent()); objets = []; phase = 'parvis'; lieu = Parvis; vueSc = Parvis.scene; vueCam = cam; zip.root.visible = false; filmOn = false; courant = false; chrono = 0; Object.assign(moi, { yaw: 0, pit: .06, k: 0, y: 1.62, cache: null, acc: false, court: false, slot: 0 }); taille(); moi.p.set((Math.random() - .5) * 1.5, 0, cam.aspect < 1 ? 3.4 : 1.2); moi.pit = cam.aspect < 1 ? .02 : .06; $('hud').className = 'parvis'; $('slats').hidden = true; $('nav').style.display = 'none'; $('chrono').hidden = true; $('vies').textContent = ''; $('passer').hidden = true; Object.assign(U.warp, { value: 0 }); U.peur.value = U.rouge.value = U.flash.value = 0; U.noir.value = 1; Son.rattle(0); Son.air(.12); Son.pause(false); ecranPlein(null); joue((function* () { yield* anime(.8, k => U.noir.value = 1 - k); })()); Reseau.dis({ go: null }); }
$('go').onclick = () => { Son.start(); Son.volume(+$('vol').value); if (touch && !matchMedia('(display-mode:standalone)').matches) document.documentElement.requestFullscreen?.().catch(() => {}); parvis(); };
$('restart').onclick = $('again').onclick = parvis;
async function micro() { Son.start(); const b = [$('micro'), $('micro2')]; b.forEach(x => x.disabled = true); const ok = await Micro.demande(); b.forEach(x => { x.disabled = ok; x.textContent = ok ? 'Micro branché : il t’entend' : 'Activer le micro'; }); $('microT').textContent = ok ? 'Le son reste sur ton appareil. Il n’est ni enregistré ni envoyé.' : 'Micro refusé ou indisponible ici. Ouvre la page dans Safari ou Chrome, ou joue sans.'; } $('micro').onclick = $('micro2').onclick = micro;
Reseau.init().then(ok => enLigne = ok);
taille(); $('go').disabled = false; $('go').textContent = 'Jouer'; ecranPlein('title'); requestAnimationFrame(boucle); document.fonts?.load('40px Limelight').then(() => Parvis.neons.forEach(f => f())).catch(() => {}); document.fonts?.ready.then(() => Parvis.portes.forEach(p => p.etat = ''));
window.DS = { manuel(v) { manuel = v; }, avance(s, dt = 1 / 30) { for (let t = 0; t < s; t += dt) pas(dt); }, rendu, moi, Z, L, zip, U, cs, cmd, faits: () => faits, objets: () => objets, action, agir, get phase() { return phase; }, get gen() { return !!gen; }, get partie() { return partie; }, get courant() { return courant; }, get chrono() { return chrono; }, get fin() { return finVue; }, amis, obj, tous, esquive, effraie, foncer, disparais, jeSuisZip, maitre, get tickets() { return tickets; }, joue, sursaut, prepare, debutJeu, fait, lanceFin, cineFilm, hote, passe: passe2, parvis };
}
