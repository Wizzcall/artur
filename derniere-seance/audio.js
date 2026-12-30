// Bruitages : vrais enregistrements du domaine public, superposés par atelier/sons.py. Aucune musique.
const Son = (() => {
  let ac, echo, out, noise, drone, rattle, volume = 0.9, fond = 0;
  const now = () => ac.currentTime, NOMS = 'cri0 cri1 cri2 cri3 cri4 cri5 cri6 hurle0 hurle1 hurle2 hurle3 grogne souffle renifle rire pleurs dents os coeur porte armoire claque coups verrou prend grille verre impact elan fonce air tissu siege metal chaine goutte plat gresil feu gong ambiance chute tole0 tole1 tole2 dur0 dur1 dur2 dur3 dur4 moq0 moq1 moq2 moq3 moq4 patte0 patte1 patte2 patte3 patte4'.split(' '), brut = {}, buf = {};
  for (const n of NOMS) brut[n] = fetch(`sons/${n}.mp3`).then(r => r.ok ? r.arrayBuffer() : null).catch(() => null);
  const hz = (a = .06) => 1 + (Math.random() * 2 - 1) * a;
  // Joue un enregistrement. loin : 0 tout près, 1 au fond du cinéma (étouffé, surtout de l'écho)
  function joue(n, vol, { pan = 0, rate = 1, delay = 0, loin = 0, sec = 0, ech = 1 } = {}) {
    const b = ac && buf[n]; if (!b || vol <= .001) return; const t = now() + delay, s = ac.createBufferSource(), f = ac.createBiquadFilter(), g = ac.createGain(), e = ac.createGain(); s.buffer = b; s.playbackRate.value = rate; f.type = 'lowpass'; f.frequency.value = 18000 * (1 - loin) ** 2 + 900; g.gain.value = vol * (1 - loin * .75); e.gain.value = vol * (sec ? 0 : .9 + loin * .9) * ech;
    s.connect(f); let o = f; if (pan && ac.createStereoPanner) { o = ac.createStereoPanner(); o.pan.value = Math.max(-1, Math.min(1, pan)); f.connect(o); } o.connect(g); o.connect(e); g.connect(out); e.connect(echo); s.start(t); return s;
  }
  function start() {
    if (ac) { ac.resume(); return; }
    const AC = window.AudioContext || window.webkitAudioContext;
    if (!AC) return;
    ac = new AC();
    const comp = ac.createDynamicsCompressor();
    out = ac.createGain(); out.gain.value = volume;
    const fin = ac.createGain(); comp.threshold.value = -14; comp.ratio.value = 14; comp.attack.value = .002; comp.release.value = .18; fin.gain.value = .55; const doux = ac.createWaveShaper(), cb = new Float32Array(2049); for (let i = 0; i < 2049; i++) cb[i] = Math.tanh((i / 1024 - 1) * 1.25) * .95; doux.curve = cb; out.connect(comp); comp.connect(fin); fin.connect(doux); doux.connect(ac.destination);
    // Écho d'une grande salle vide : premières réflexions, longue traîne de 6 s, et le son qui revient du fond
    const sr = ac.sampleRate, ir = ac.createBuffer(2, sr * 6.5, sr); for (let c = 0; c < 2; c++) { const b = ir.getChannelData(c); let l = 0, g = 0; for (let i = 0; i < b.length; i++) { const t = i / sr, w = Math.random() * 2 - 1; l += (w - l) * Math.max(.05, .55 * Math.exp(-t * .9)); g += (w - g) * .02; b[i] = (l * Math.exp(-t * 1.02) + g * 1.4 * Math.exp(-t * .8)) * Math.min(1, t / .03); } for (const [d, k] of [[.021, .7], [.037, .6], [.058, .55], [.083, .45], [.127, .4], [.19, .3]]) b[(d + c * .007) * sr | 0] += k * (c && d > .05 ? -1 : 1) * 2; }
    const conv = ac.createConvolver(), eg = ac.createGain(), dl = ac.createDelay(1), df = ac.createBiquadFilter(), fb = ac.createGain(), dg = ac.createGain(); conv.buffer = ir; echo = ac.createGain(); eg.gain.value = 2.5; echo.connect(conv); conv.connect(eg); eg.connect(out); dl.delayTime.value = .37; df.type = 'lowpass'; df.frequency.value = 1900; fb.gain.value = .56; dg.gain.value = .62; echo.connect(dl); dl.connect(df); df.connect(fb); fb.connect(dl); df.connect(dg); dg.connect(out); dg.connect(conv);
    noise = ac.createBuffer(1, ac.sampleRate * 2, ac.sampleRate);
    const d = noise.getChannelData(0);
    for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
    // Souffle de la ventilation : une ambiance, pas une musique
    drone = ac.createGain(); drone.gain.value = 0; const vs = ac.createBufferSource(), vf = ac.createBiquadFilter(); vs.buffer = noise; vs.loop = true; vs.playbackRate.value = .5; vf.type = 'lowpass'; vf.frequency.value = 190; vs.connect(vf); vf.connect(drone); drone.connect(out); vs.start();
    for (const n of NOMS) brut[n].then(b => b && ac.decodeAudioData(b.slice(0))).then(b => { if (!b) return; buf[n] = b; if (n === 'ambiance') { const s = ac.createBufferSource(), g = ac.createGain(); s.buffer = b; s.loop = true; g.gain.value = 3; s.connect(g); g.connect(drone); s.start(); } }).catch(() => {});
    // Cliquetis du projecteur, en boucle
    const n = Math.floor(ac.sampleRate / 12), rb = ac.createBuffer(1, n * 12, ac.sampleRate), r = rb.getChannelData(0);
    for (let k = 0; k < 12; k++) for (let i = 0; i < n; i++) {
      const a = Math.exp(-i / 160), b = i > n / 2 ? Math.exp(-(i - n / 2) / 90) * 0.5 : 0;
      r[k * n + i] = (Math.random() * 2 - 1) * (a + b) * (0.8 + 0.2 * Math.random());
    }
    const s = ac.createBufferSource(); s.buffer = rb; s.loop = true;
    const bp = ac.createBiquadFilter(); bp.type = 'bandpass'; bp.frequency.value = 1900; bp.Q.value = 0.7;
    const p = ac.createStereoPanner ? ac.createStereoPanner() : ac.createGain();
    rattle = ac.createGain(); rattle.gain.value = 0; rattle.src = s; rattle.p = p;
    s.connect(bp); bp.connect(rattle); rattle.connect(p); p.connect(out); s.start();
  }
  const to = (param, v, t = 0.3) => param.setTargetAtTime(v, now(), t);
  function chain(vol, pan) {
    const g = ac.createGain(); g.gain.value = vol;
    if (pan && ac.createStereoPanner) { const p = ac.createStereoPanner(); p.pan.value = Math.max(-1, Math.min(1, pan)); g.connect(p); p.connect(out); }
    else g.connect(out);
    g.connect(echo);
    return g;
  }
  function hit(freq, dur, vol, { type = 'lowpass', q = 1, end = freq, pan = 0, attack = 0.004, delay = 0 } = {}) {
    if (!ac) return;
    const t = now() + delay, s = ac.createBufferSource(), f = ac.createBiquadFilter(), g = ac.createGain();
    s.buffer = noise; s.loop = true; f.type = type; f.Q.value = q;
    f.frequency.setValueAtTime(freq, t); f.frequency.exponentialRampToValueAtTime(end, t + dur);
    g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(1, t + attack); g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    s.connect(f); f.connect(g); g.connect(chain(vol, pan)); s.start(t, Math.random()); s.stop(t + dur + 0.05);
  }
  function tone(freq, dur, vol, { type = 'sine', end = freq, pan = 0, attack = 0.005, delay = 0 } = {}) {
    if (!ac) return;
    const t = now() + delay, o = ac.createOscillator(), g = ac.createGain();
    o.type = type; o.frequency.setValueAtTime(freq, t); o.frequency.exponentialRampToValueAtTime(end, t + dur);
    g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(1, t + attack); g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    o.connect(g); g.connect(chain(vol, pan)); o.start(t); o.stop(t + dur + 0.05);
  }
  return {
    start,
    pause(p) { if (ac) p ? ac.suspend() : ac.resume(); },
    volume(v) { volume = v; if (ac) to(out.gain, v, 0.05); },
    air(v) { fond = v; if (ac) to(drone.gain, v, .8); },
    // Coupe le fond sonore un instant : le silence rend le cri bien plus violent
    tole(v = 1, pan = 0) { joue('tole' + (Math.random() * 3 | 0), 1.1 * v, { pan, ech: .6, rate: hz(.12) }); },
    chute(v, pan) { joue('chute', 1.5 * v, { pan }); joue('os', 1.3 * v, { pan, delay: .25 }); tone(48, .8, .7 * v, { end: 25 }); },
    // Ses cris reviennent de partout à la fois
    partout(v = 1) { const n = Math.random() * 4 | 0; [[-.9, 0, .45], [.9, .42, .65], [-.3, .95, .85]].forEach(([p, d, l], i) => joue('hurle' + (n + i) % 4, 1.25 * v, { pan: p * (Math.random() < .5 ? -1 : 1), delay: d + Math.random() * .12, loin: l, rate: hz(.1) })); },
    silence(d) { if (!ac) return; const t = now(); drone.gain.cancelScheduledValues(t); drone.gain.setTargetAtTime(.0001, t, .04); drone.gain.setTargetAtTime(fond, t + d, .8); },
    get ac() { return ac; }, get prets() { return Object.keys(buf).length; }, joue, grogne(v, pan) { joue('grogne', v, { pan }); },
    rattle(v, rate = 1, pan = 0) { if (ac) { to(rattle.gain, v, 0.12); to(rattle.src.playbackRate, rate, 0.2); if (rattle.p.pan) to(rattle.p.pan, pan, 0.1); } },
    step(run, carpet) { const n = Math.random() * 5 | 0; joue((carpet ? 'moq' : 'dur') + n, run ? 1.5 : .8, { rate: hz(.09) * (run ? 1.08 : .96), ech: .45, pan: (this.pied = -(this.pied || .12)) }); if (run) joue('tissu', .1, { rate: hz(.2) }); },
    // Bruits lointains, au hasard : jamais de musique
    loin(n) { const pan = Math.random() * 1.8 - .9, L = .55 + Math.random() * .35, k = [() => { for (let i = 0; i < 9; i++) joue('dur' + i % 5, 1.3, { pan: pan * (1 - i / 5), delay: i * .23 + Math.random() * .03, loin: L }); }, () => joue('rire', .8, { pan, loin: L, rate: .92 }), () => joue('claque', 1.3, { pan, loin: L }), () => joue('porte', .9, { pan, loin: L }), () => joue('pleurs', .7, { pan, loin: L, rate: .85 }), () => joue('coups', 1.3, { pan, loin: L * .8 }), () => joue('siege', .9, { pan, loin: L * .7 }), () => joue('metal', .8, { pan, loin: L }), () => joue('chaine', .8, { pan, loin: L }), () => joue('grogne', .9, { pan, loin: L }), () => { for (let i = 0; i < 4; i++) joue(i & 1 ? 'goutte' : 'plat', .5, { pan, loin: .4, delay: i * .8 + Math.random() * .3, rate: hz(.1) }); }, () => joue('souffle', .7, { pan: Math.sign(pan), loin: .1, sec: 1 })]; k[Math.random() * k.length | 0](); },
    heart(v) { joue('coeur', 1.7 * v, { sec: 1 }); },
    whoosh(v = .6) { joue('air', 1.1 * v, { rate: hz(.1) }); },
    impact(v = 1) { joue('impact', 1.1 * v, { rate: hz() }); tone(60, 1, .5 * v, { end: 24 }); },
    creak() { joue('porte', 1, { rate: hz(.12) }); },
    glitch() { for (let i = 0; i < 7; i++) hit(600 + Math.random() * 4000, 0.05, 0.3, { type: 'bandpass', q: 4, delay: i * 0.06 }); },
    locked() { joue('verrou', 1.2, { rate: hz(.08) }); },
    pick() { joue('prend', 1.2); },
    scream(n = 0, v = 1) { joue('cri' + n % 7, 1.25 * v, { rate: hz(.05) }); tone(52, .9, .8 * v, { end: 26 }); },
    moteur(v, pan) { joue('elan', 1.1 * v, { pan }); },
    fuse(v, pan) { joue('fonce', 1.3 * v, { pan, rate: hz() }); },
    roule(v, pan) { joue('patte' + (Math.random() * 5 | 0), .7 * v, { pan, rate: 1.35 * hz(.1) }); },
    gresil() { joue('gresil', .6, { rate: hz(.15) }); },
    grille() { joue('grille', 1.3); },
    verre() { joue('verre', 1.4); joue('impact', .8); },
    patte(v, pan, vite) { joue('patte' + (Math.random() * 5 | 0), (vite ? 1.1 : .8) * v, { pan, rate: (vite ? 1.12 : .9) * hz(.08), ech: .6 }); },
    souffle(v, pan) { joue(Math.random() < .4 ? 'renifle' : 'souffle', 1.2 * v, { pan, rate: hz(.08) }); },
    clics(v, pan) { joue(Math.random() < .5 ? 'os' : 'dents', 1.4 * v, { pan, rate: hz(.1) }); },
    rideau(v, pan) { joue('armoire', 1.4 * v, { pan, rate: hz(.06) }); },
    hurle(v, pan) { joue('hurle' + (Math.random() * 4 | 0), 1.2 * v, { pan, rate: hz(.07), loin: Math.max(0, .5 - v * .6) }); },
    poincon() { hit(2600, .05, .8, { type: 'bandpass', q: 2 }); tone(900, .05, .3, { end: 300, delay: .07 }); },
    feu() { joue('feu', 1.2); },
    clap() { hit(1500, 0.08, 0.55, { type: 'bandpass', q: 1.2, end: 900 }); },
    glass() { tone(120, 0.18, 0.6, { end: 70 }); hit(2400, 0.08, 0.15, { type: 'bandpass' }); },
  };
})();
