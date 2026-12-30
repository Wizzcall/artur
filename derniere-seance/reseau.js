// Multijoueur (présence en direct) et micro. Le son du micro n'est jamais enregistré ni envoyé : seul un niveau de 0 à 1 sert au jeu.
const Micro = (() => {
  let an = null, buf, bruit = -55, sourd = 0, sens = 1, niv = 0;
  return {
    get actif() { return !!an; }, get niveau() { return niv; }, sensibilite(v) { sens = v; }, assourdi(s) { sourd = Math.max(sourd, s); },
    async demande() {
      if (an) return true; if (!navigator.mediaDevices?.getUserMedia || !Son.ac) return false;
      try { const f = await navigator.mediaDevices.getUserMedia({ audio: { echoCancellation: true, noiseSuppression: false, autoGainControl: false } }); const s = Son.ac.createMediaStreamSource(f); an = Son.ac.createAnalyser(); an.fftSize = 1024; buf = new Float32Array(1024); s.connect(an); f.getTracks()[0].onended = () => { an = null; niv = 0; }; return true; } catch { return false; }
    },
    maj(dt) {
      sourd = Math.max(0, sourd - dt); if (!an) return niv = 0; an.getFloatTimeDomainData(buf); let e = 0; for (const v of buf) e += v * v; const db = 10 * Math.log10(e / buf.length + 1e-9);
      bruit += (db - bruit) * dt * (db < bruit ? 2 : .06); const v = Math.min(1, Math.max(0, (db - bruit - 11 / sens) / (28 / sens))); niv = sourd ? 0 : v > niv ? v : niv + (v - niv) * Math.min(1, dt * 5); return niv;
    },
  };
})();
const Reseau = (() => {
  // Même interface pour la vraie salle en ligne et pour les essais entre deux onglets (#essai)
  const essai = () => {
    const moi = Math.random().toString(36).slice(2, 10), salle = nom => {
      const c = new BroadcastChannel('ds-' + nom), pairs = new Map([[moi, { presence: {}, vu: Infinity }]]), env = () => c.postMessage({ p: moi, d: pairs.get(moi).presence }); let vivant = true; c.onmessage = e => { e.data.fin ? pairs.delete(e.data.p) : pairs.set(e.data.p, { presence: e.data.d, vu: Date.now() }); };
      const it = setInterval(env, 400); addEventListener('pagehide', () => c.postMessage({ p: moi, fin: 1 }));
      return { presence: async o => { if (!vivant) return; const m = pairs.get(moi), d = { ...m.presence, ...o }; for (const k in d) if (d[k] === null) delete d[k]; m.presence = d; env(); }, peers: () => [...pairs].filter(([, v]) => v.vu > Date.now() - 4000).map(([peer, v]) => ({ peer, presence: v.presence, sameTab: peer === moi, kind: 'viewer' })), connected: () => true, leave: async () => { vivant = false; clearInterval(it); c.postMessage({ p: moi, fin: 1 }); c.close(); } };
    }; return { ...salle('parvis'), join: async n => salle(n) };
  };
  let pret = false, vu = 0, deja = false;
  const R = { base: null, salon: null, code: '', partie: null, async init() { try { R.base = location.hash === '#essai' ? essai() : await window.claude?.use?.('room') || null; } catch { R.base = null; } pret = true; vu = performance.now(); return !!R.base; },
    // null : connexion en cours, true : relié aux autres, false : impossible ici (lien public sans invitation, pas de compte)
    etat() { if (!pret) return null; if (!R.base) return false; const t = performance.now(); let c = false; try { c = R.base.connected(); } catch {} if (c) { vu = t; deja = true; return true; } return t - vu > 8000 ? false : deja || null; } };
  const lire = s => { try { return s ? s.peers().filter(p => p.kind === 'viewer' && p.presence && p.presence.n !== undefined) : []; } catch { return []; } };
  const moi = s => { try { return s?.peers().find(p => p.sameTab)?.peer || 'moi'; } catch { return 'moi'; } };
  R.gens = () => lire(R.partie || R.salon || R.base).filter(p => !p.sameTab); R.moi = () => moi(R.base);
  R.dis = o => { (R.partie || R.salon || R.base)?.presence(o).catch(() => {}); };
  R.rejoint = async nom => { if (!R.base) return false; try { R.partie = await R.base.join(nom); (R.salon || R.base).presence({ j: 1, d: 0 }).catch(() => {}); return true; } catch { return false; } };
  // Serveur privé : un parvis à part, que seuls voient ceux qui ont tapé le même code
  R.prive = async code => { if (!R.base) return false; try { const s = await R.base.join('prive-' + code.toLowerCase()); if (R.salon && R.salon !== s) R.salon.leave().catch(() => {}); R.salon = s; R.code = code; R.base.presence({ j: 1, d: 0, go: null }).catch(() => {}); return true; } catch { return false; } };
  R.public = async () => { const s = R.salon; R.salon = null; R.code = ''; try { await s?.leave(); } catch {} };
  R.quitte = async () => { const p = R.partie; R.partie = null; try { await p?.leave(); } catch {} };
  return R;
})();
const num = (v, d = 0, a = -99, b = 99) => typeof v === 'number' && isFinite(v) ? Math.min(b, Math.max(a, v)) : d, court = (v, n = 14) => String(v ?? '').replace(/[^\p{L}\p{N} _.-]/gu, '').trim().slice(0, n);
