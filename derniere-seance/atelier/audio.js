// Tout le son est fabriqué ici par le code : aucune musique ni aucun bruitage externe.
const Son = (() => {
  let ac, out, noise, drone, rattle, volume = 0.9;
  const now = () => ac.currentTime;
  function start() {
    if (ac) { ac.resume(); return; }
    const AC = window.AudioContext || window.webkitAudioContext;
    if (!AC) return;
    ac = new AC();
    const comp = ac.createDynamicsCompressor();
    out = ac.createGain(); out.gain.value = volume;
    out.connect(comp); comp.connect(ac.destination);
    noise = ac.createBuffer(1, ac.sampleRate * 2, ac.sampleRate);
    const d = noise.getChannelData(0);
    for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
    // Nappe grave dissonante
    drone = ac.createGain(); drone.gain.value = 0;
    const lp = ac.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 260;
    [41.2, 43.65, 61.9, 82.9, 87.1].forEach((f, i) => {
      const o = ac.createOscillator(), g = ac.createGain(), l = ac.createOscillator(), lg = ac.createGain();
      o.type = i < 2 ? 'sawtooth' : 'triangle'; o.frequency.value = f; g.gain.value = 0.16;
      l.frequency.value = 0.05 + i * 0.037; lg.gain.value = 0.09;
      l.connect(lg); lg.connect(g.gain); o.connect(g); g.connect(lp); o.start(); l.start();
    });
    lp.connect(drone); drone.connect(out); drone.lp = lp;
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
  const boite = [659.3, 784, 740, 587.3, 659.3, 493.9, 523.3, 466.2];
  return {
    start,
    pause(p) { if (ac) p ? ac.suspend() : ac.resume(); },
    volume(v) { volume = v; if (ac) to(out.gain, v, 0.05); },
    drone(v, cut = 260) { if (ac) { to(drone.gain, v, 0.8); to(drone.lp.frequency, cut, 0.8); } },
    rattle(v, rate = 1, pan = 0) { if (ac) { to(rattle.gain, v, 0.12); to(rattle.src.playbackRate, rate, 0.2); if (rattle.p.pan) to(rattle.p.pan, pan, 0.1); } },
    step(run, carpet) { hit(carpet ? 260 : 420, 0.11, run ? 0.34 : 0.18, { end: 90 }); },
    heart(v) { tone(58, 0.16, v, { end: 36 }); tone(50, 0.18, v * 0.7, { end: 32, delay: 0.2 }); },
    whoosh(v = 0.6) { hit(200, 1.1, v, { type: 'bandpass', end: 3200, attack: 0.7 }); },
    impact(v = 1) { tone(90, 1.6, v, { end: 24 }); hit(1400, 0.9, v * 0.5, { end: 60 }); },
    creak() { for (let i = 0; i < 9; i++) tone(170 + Math.random() * 90, 0.07, 0.09, { type: 'sawtooth', delay: i * 0.075 + Math.random() * 0.03 }); },
    glitch() { for (let i = 0; i < 7; i++) hit(600 + Math.random() * 4000, 0.05, 0.3, { type: 'bandpass', q: 4, delay: i * 0.06 }); },
    locked() { [0, 0.16, 0.27].forEach(d => { hit(700, 0.12, 0.6, { end: 160, delay: d }); tone(120, 0.1, 0.3, { end: 60, delay: d }); }); },
    pick() { [523.3, 622.3, 932.3].forEach((f, i) => tone(f, 1.3, 0.15, { type: 'triangle', delay: i * 0.09 })); hit(3000, 0.12, 0.2, { type: 'highpass' }); },
    spotted() { [233, 247, 349, 370].forEach(f => tone(f, 1.1, 0.13, { type: 'sawtooth', end: f * 1.04 })); tone(70, 0.8, 0.7, { end: 30 }); },
    scream() { [311, 330, 467, 622, 659, 932, 988].forEach(f => tone(f, 1.25, 0.17, { type: 'sawtooth', end: f * 1.35 })); hit(2600, 1.1, 0.7, { type: 'bandpass', end: 700, q: 0.6 }); tone(60, 1.3, 1, { end: 25 }); },
    musicBox(v = 0.09, slow = 1) { boite.forEach((f, i) => { tone(f, 1.5, v, { delay: i * 0.34 * slow }); tone(f * 2.76, 0.4, v * 0.25, { delay: i * 0.34 * slow }); }); },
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
