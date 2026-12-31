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
    }; return salle('parvis');
  };
  let pret = false, vu = 0, deja = false, fini = false, lu = 0;
  const R = { base: null, code: '', partie: null, cause: '', site: false, async init() { if (!window.claude && location.hash !== '#essai') { R.site = pret = true; R.base = Relais(); return true; } try { R.base = location.hash === '#essai' ? essai() : await window.claude?.use?.('room') || null; if (!R.base) R.cause = 'salle absente'; } catch (e) { R.base = null; R.cause = String(e?.code || 'erreur'); } pret = true; vu = performance.now(); try { R.base?.onConnection?.(() => {}, e => { fini = true; R.cause = String(e?.code || 'coupée'); }); } catch {} return !!R.base; },
    // null : connexion en cours, true : relié aux autres, false : impossible ici (lien public sans invitation, pas de compte)
    etat() { if (!pret) return null; if (R.site) return R.base.connected(); if (!R.base || fini) return false; const t = performance.now(); if (t - lu > 3000) vu = t; lu = t; let c = false; try { c = R.base.connected(); } catch {} if (c) { vu = t; deja = true; return true; } return t - vu > 8000 ? false : deja || null; } };
  const lire = s => { try { return s ? s.peers().filter(p => p.kind === 'viewer' && p.presence && p.presence.n !== undefined) : []; } catch { return []; } };
  const moi = s => { try { return s?.peers().find(p => p.sameTab)?.peer || 'moi'; } catch { return 'moi'; } };
  // Tout passe par la salle commune : chacun annonce le groupe où il est (serveur privé ou partie), et ne voit que ce groupe
  const groupe = () => R.partie || (R.code ? 'prive-' + R.code : null);
  R.gens = () => { const g = groupe(); return lire(R.base).filter(p => !p.sameTab && (p.presence.w ?? null) === g); }; R.tous = () => lire(R.base).filter(p => !p.sameTab); R.moi = () => moi(R.base);
  R.dis = o => { R.base?.presence({ ...o, w: groupe() }).catch(() => {}); };
  R.rejoint = async nom => { if (!R.base) return false; R.partie = nom; return true; };
  R.prive = async (code, n) => { if (!R.base) return false; if (R.site && !await R.base.entre(code)) { R.cause = R.base.cause; return false; } R.code = code; try { await R.base.presence({ ...(R.site ? { n } : {}), w: groupe(), j: 1, d: 0, go: null }); return true; } catch (e) { R.code = ''; R.cause = String(e?.code || 'refus'); return false; } };
  R.public = async () => { R.code = ''; if (R.site) R.base.ferme(); R.dis({ j: 1, d: 0, go: null }); };
  R.quitte = async () => { R.partie = null; };
  return R;
})();
const num = (v, d = 0, a = -99, b = 99) => typeof v === 'number' && isFinite(v) ? Math.min(b, Math.max(a, v)) : d, court = (v, n = 14) => String(v ?? '').replace(/[^\p{L}\p{N} _.-]/gu, '').trim().slice(0, n);
