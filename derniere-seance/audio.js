// Tout le son est fabriqué ici par le code : aucune musique ni aucun bruitage externe.
const Son = (() => {
  let ac, echo, out, noise, drone, rattle, volume = 0.9;
  const now = () => ac.currentTime;
  function start() {
    if (ac) { ac.resume(); return; }
    const AC = window.AudioContext || window.webkitAudioContext;
    if (!AC) return;
    ac = new AC();
    const comp = ac.createDynamicsCompressor();
    out = ac.createGain(); out.gain.value = volume;
    out.connect(comp); comp.connect(ac.destination);
    // Écho d'une grande salle vide, volontairement partiel
    const ir = ac.createBuffer(2, ac.sampleRate * 2.4, ac.sampleRate); for (let c = 0; c < 2; c++) { const b = ir.getChannelData(c); let l = 0; for (let i = 0; i < b.length; i++) { const t = i / ac.sampleRate; l += (Math.random() * 2 - 1 - l) * Math.max(.08, .6 - t * .3); b[i] = l * Math.exp(-t * 2.6) * (t < .02 ? .2 : 1); } for (const [d, k] of [[.045, .5], [.083, .4], [.14, .3]]) b[(d + c * .009) * ac.sampleRate | 0] += k; }
    echo = ac.createConvolver(); echo.buffer = ir; const eg = ac.createGain(); eg.gain.value = .34; echo.connect(eg); eg.connect(out);
    noise = ac.createBuffer(1, ac.sampleRate * 2, ac.sampleRate);
    const d = noise.getChannelData(0);
    for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
    // Souffle de la ventilation : une ambiance, pas une musique
    drone = ac.createGain(); drone.gain.value = 0; const vs = ac.createBufferSource(), vf = ac.createBiquadFilter(); vs.buffer = noise; vs.loop = true; vs.playbackRate.value = .5; vf.type = 'lowpass'; vf.frequency.value = 190; vs.connect(vf); vf.connect(drone); drone.connect(out); vs.start();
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
    air(v) { if (ac) to(drone.gain, v, .8); },
    get ac() { return ac; },
    rattle(v, rate = 1, pan = 0) { if (ac) { to(rattle.gain, v, 0.12); to(rattle.src.playbackRate, rate, 0.2); if (rattle.p.pan) to(rattle.p.pan, pan, 0.1); } },
    step(run, carpet) { const v = run ? .42 : .24; hit(carpet ? 300 : 900, .07, v, { end: 110 }); tone(carpet ? 74 : 96, .09, v * .8, { end: 45 }); if (!carpet) hit(2600, .03, v * .35, { type: 'bandpass', q: 1.5, delay: .012 }); hit(500, .09, v * .35, { type: 'bandpass', delay: .085 }); },
    // Bruits lointains, au hasard : jamais de musique
    loin(n) { const p = Math.random() * 1.6 - .8; [() => { for (let i = 0; i < 7; i++) hit(380, .08, .11, { end: 90, pan: p + i * .1, delay: i * .19 }); }, () => { for (let i = 0; i < 6; i++) tone(620 - i * 34 + Math.random() * 90, .1, .035, { type: 'triangle', end: 480 - i * 30, pan: p, delay: i * .15 + Math.random() * .03, attack: .02 }); }, () => { hit(300, .7, .5, { end: 60, pan: p }); tone(88, .9, .35, { end: 40, pan: p }); }, () => { for (let i = 0; i < 14; i++) tone(230 + Math.sin(i * .5) * 60 + Math.random() * 20, .08, .05, { type: 'sawtooth', pan: p, delay: i * .085 }); }, () => { for (let i = 0; i < 9; i++) hit(1700 + Math.random() * 1600, .09 + Math.random() * .1, .07, { type: 'bandpass', q: 5, pan: p, delay: i * .14 + Math.random() * .06, attack: .03 }); }, () => { hit(700, 2.2, .16, { type: 'bandpass', q: 4, end: 330, attack: .9, pan: p }); }, () => { for (const d of [0, .32, .64]) { hit(210, .16, .55, { end: 80, pan: p, delay: d }); tone(110, .15, .4, { end: 60, pan: p, delay: d }); } }][n % 7](); },
    heart(v) { tone(58, 0.16, v, { end: 36 }); tone(50, 0.18, v * 0.7, { end: 32, delay: 0.2 }); },
    whoosh(v = 0.6) { hit(200, 1.1, v, { type: 'bandpass', end: 3200, attack: 0.7 }); },
    impact(v = 1) { tone(90, 1.6, v, { end: 24 }); hit(1400, 0.9, v * 0.5, { end: 60 }); },
    creak() { for (let i = 0; i < 9; i++) tone(170 + Math.random() * 90, 0.07, 0.09, { type: 'sawtooth', delay: i * 0.075 + Math.random() * 0.03 }); },
    glitch() { for (let i = 0; i < 7; i++) hit(600 + Math.random() * 4000, 0.05, 0.3, { type: 'bandpass', q: 4, delay: i * 0.06 }); },
    locked() { [0, 0.16, 0.27].forEach(d => { hit(700, 0.12, 0.6, { end: 160, delay: d }); tone(120, 0.1, 0.3, { end: 60, delay: d }); }); },
    pick() { hit(2600, .06, .5, { type: 'bandpass', q: 3 }); hit(900, .12, .4, { type: 'bandpass', delay: .06 }); },
// Cri construit comme une voix : cordes vocales, formants, saturation. n change le timbre.
    scream(n = 0, v = 1) {
      if (!ac) return; const t = now(), D = [1.5, 1.2, 1.9, 1.4, 2.2, 1.1][n % 6], f0 = [310, 520, 150, 420, 95, 680][n % 6], g = ac.createGain(), sh = ac.createWaveShaper(), cv = new Float32Array(512); for (let i = 0; i < 512; i++) cv[i] = Math.tanh((i / 256 - 1) * 5); sh.curve = cv;
      g.gain.setValueAtTime(.0001, t); g.gain.exponentialRampToValueAtTime(.6 * v, t + .025); g.gain.setValueAtTime(.6 * v, t + D * .7); g.gain.exponentialRampToValueAtTime(.0001, t + D); g.connect(out); g.connect(echo);
      for (const [F, q, a] of [[700 + n * 90, 5, 1], [1250 + n * 160, 7, .8], [2900, 6, .55], [4100, 5, .3]]) { const b = ac.createBiquadFilter(), bg = ac.createGain(); b.type = 'bandpass'; b.Q.value = q; b.frequency.setValueAtTime(F * .7, t); b.frequency.linearRampToValueAtTime(F * 1.15, t + D * .3); b.frequency.linearRampToValueAtTime(F * .8, t + D); bg.gain.value = a; sh.connect(b); b.connect(bg); bg.connect(g); }
      for (const k of [1, 1.007, 1.498, .5]) { const o = ac.createOscillator(), l = ac.createOscillator(), lg = ac.createGain(); o.type = 'sawtooth'; o.frequency.setValueAtTime(f0 * k * .6, t); o.frequency.exponentialRampToValueAtTime(f0 * k * 1.5, t + .12); o.frequency.exponentialRampToValueAtTime(f0 * k * .75, t + D); l.frequency.value = 27 + n * 6; lg.gain.value = f0 * .12; l.connect(lg); lg.connect(o.frequency); const og = ac.createGain(); og.gain.value = .3; o.connect(og); og.connect(sh); o.start(t); l.start(t); o.stop(t + D); l.stop(t + D); }
      const s = ac.createBufferSource(), sg = ac.createGain(); s.buffer = noise; s.loop = true; sg.gain.value = .45; s.connect(sg); sg.connect(sh); s.start(t); s.stop(t + D);
      tone(78, 1.5, 1 * v, { end: 24 }); hit(n & 1 ? 5200 : 1800, .5, .7 * v, { type: 'bandpass', end: 300 });
    },
    moteur(v, pan) { for (let i = 0; i < 16; i++) hit(300 + i * 60, .05, .5 * v, { type: 'bandpass', q: 2, pan, delay: .75 * Math.sqrt(i / 16) }); },
    fuse(v, pan) { hit(500, .7, 1 * v, { type: 'bandpass', end: 5200, attack: .22, pan }); tone(60, .5, .6 * v, { end: 30, pan }); },
    roule(v, pan) { hit(240, .16, .9 * v, { end: 120, pan }); hit(2600, .05, .25 * v, { type: 'highpass', pan }); },
    gresil() { for (let i = 0; i < 5; i++) hit(3000 + Math.random() * 3000, .04, .1, { type: 'bandpass', q: 6, delay: i * .07 + Math.random() * .05 }); },
    grille() { for (let i = 0; i < 26; i++) hit(700 + Math.random() * 900, .07, .5, { type: 'bandpass', q: 2, delay: i * .11 }); tone(50, 3, .5, { end: 44 }); },
    verre() { for (let i = 0; i < 24; i++) tone(2000 + Math.random() * 5000, .12 + Math.random() * .3, .06, { delay: Math.random() * .4 }); hit(5000, .4, .8, { type: 'highpass' }); tone(80, .7, 1, { end: 28 }); },
    patte(v, pan, vite) { hit(vite ? 520 : 340, .1, .55 * v, { end: 90, pan }); tone(vite ? 96 : 66, .14, .6 * v, { end: 40, pan }); hit(3800, .035, .12 * v, { type: 'highpass', pan, delay: .02 }); },
    souffle(v, pan) { hit(420, 1.5, .32 * v, { type: 'bandpass', q: 3, end: 900, attack: .7, pan }); hit(1100, 1, .1 * v, { type: 'bandpass', q: 9, end: 500, attack: .3, pan, delay: 1.2 }); },
    clics(v, pan) { for (let i = 0; i < 9; i++) hit(1500 + Math.random() * 900, .02, .4 * v, { type: 'bandpass', q: 7, pan, delay: i * .055 + Math.random() * .03 }); },
    rideau(v, pan) { hit(5200, .55, .3 * v, { type: 'bandpass', q: 1.4, end: 2600, attack: .12, pan }); for (let i = 0; i < 12; i++) tone(2300 + Math.random() * 1500, .05, .05 * v, { type: 'square', pan, delay: i * .035 }); hit(600, .5, .35 * v, { type: 'bandpass', end: 180, pan }); },
    hurle(v, pan) { [146, 155, 219, 415, 440, 831].forEach((f, i) => tone(f, 1.7, .15 * v, { type: 'sawtooth', end: f * (i & 1 ? .7 : 1.5), attack: .12, pan })); hit(1500, 1.6, .7 * v, { type: 'bandpass', q: 1.2, end: 480, attack: .1, pan }); for (let i = 0; i < 20; i++) hit(1900, .03, .3 * v, { type: 'bandpass', q: 3, delay: i * .07, pan }); },
    poincon() { hit(2600, .05, .8, { type: 'bandpass', q: 2 }); tone(900, .05, .3, { end: 300, delay: .07 }); },
    feu() { hit(700, 4, .7, { end: 260, attack: .8 }); for (let i = 0; i < 40; i++) hit(1500 + Math.random() * 3000, .03, .3, { type: 'bandpass', q: 3, delay: Math.random() * 4 }); },
    clap() { hit(1500, 0.08, 0.55, { type: 'bandpass', q: 1.2, end: 900 }); },
    glass() { tone(120, 0.18, 0.6, { end: 70 }); hit(2400, 0.08, 0.15, { type: 'bandpass' }); },
  };
})();
