// Multijoueur du site : les joueurs se relient directement entre eux (WebRTC, bibliothèque PeerJS).
// Celui qui crée le serveur reçoit la présence de chacun et la renvoie aux autres. Le code ne sert qu'à trouver son appareil.
const Direct = () => {
  const PRE = 'derniere-seance-zip-', MAX = 7, SILENCE = 12000;
  let peer = null, hote = false, code = '', lien = null, mien = {}, moi = 'moi', cause = '', tour = 0, dernier = 0, vuHote = 0, essai = 0, change = false, autres = new Map(), its = [];
  const charge = () => window.Peer ? Promise.resolve() : new Promise((ok, non) => { const s = document.createElement('script'); s.src = 'vendor/peerjs.min.js'; s.onload = ok; s.onerror = non; document.head.append(s); });
  const objet = d => d && typeof d === 'object' && !Array.isArray(d), petit = d => { try { return JSON.stringify(d).length < 4096; } catch { return false; } };
  const envoie = (c, m) => { try { if (c.open && (c.dataChannel?.bufferedAmount || 0) < 60000) c.send(m); } catch {} };
  const ferme = () => { tour++; its.forEach(clearInterval); its = []; try { peer?.destroy(); } catch {} peer = lien = null; autres.clear(); moi = 'moi'; hote = false; code = ''; vuHote = 0; };
  // L'hôte : une connexion par joueur
  const accueille = c => {
    if (autres.size >= MAX) return c.on('open', () => c.close());
    c.on('data', d => { if (objet(d) && petit(d)) { autres.set(c.peer, { d, c, vu: performance.now() }); change = true; } });
    const part = () => { if (autres.get(c.peer)?.c === c) { autres.delete(c.peer); change = true; } }; c.on('close', part); c.on('error', part);
  };
  const cherche = () => {
    if (!peer || peer.destroyed || peer.disconnected || !peer.open) return; const t = performance.now(); if (lien && (lien.open ? t - vuHote < SILENCE : t - essai < 12000)) return;
    try { lien?.close(); } catch {} autres.clear(); essai = t; const c = lien = peer.connect(PRE + code, { reliable: true, serialization: 'json' }); if (!c) return;
    c.on('open', () => { vuHote = performance.now(); cause = ''; envoie(c, mien); });
    c.on('data', m => { if (lien !== c || !objet(m)) return; vuHote = performance.now(); const n = new Map(); for (const [id, d] of Object.entries(m).slice(0, MAX + 1)) if (id !== moi && objet(d)) n.set(id, { d }); autres = n; });
    const perd = () => { if (lien === c) { lien = null; autres.clear(); } }; c.on('close', perd); c.on('error', perd);
  };
  const bat = () => {
    const t = performance.now(); if (!change && t - dernier < 1000) return; change = false; dernier = t;
    if (!hote) { if (lien) envoie(lien, mien); return; }
    for (const [id, a] of autres) if (t - a.vu > SILENCE) { autres.delete(id); try { a.c.close(); } catch {} }
    const m = { [moi]: mien }; for (const [id, a] of autres) m[id] = a.d; for (const a of autres.values()) envoie(a.c, m);
  };
  const ouvert = () => !!peer?.open && (hote || !!lien?.open && performance.now() - vuHote < SILENCE);
  // Un téléphone qui change d'application perd l'annuaire : on s'y réinscrit au retour
  const revient = () => { try { if (peer && !peer.destroyed && peer.disconnected) peer.reconnect(); } catch {} };
  document.addEventListener('visibilitychange', () => { if (!document.hidden) revient(); });
  return {
    get cause() { return cause; }, connected: () => ouvert() || !!(hote && peer && !peer.destroyed),
    presence: async o => { const d = { ...mien, ...o }; for (const k in d) if (d[k] === null) delete d[k]; mien = d; change = true; },
    peers: () => [{ peer: moi, presence: mien, sameTab: true, kind: 'viewer' }, ...(ouvert() || hote ? [...autres] : []).map(([p, a]) => ({ peer: p, presence: a.d, sameTab: false, kind: 'viewer' }))],
    async entre(c, cree) {
      ferme(); cause = ''; const t = tour; try { await charge(); } catch { cause = 'La connexion entre joueurs n’a pas pu se charger. Vérifie ton réseau.'; return false; } if (t !== tour) return false;
      code = c; hote = cree; const reglage = { debug: 0, ...window.PAIRS }, p = peer = cree ? new Peer(PRE + c, reglage) : new Peer(reglage);
      p.on('open', id => { moi = id; if (!hote) cherche(); }); if (cree) p.on('connection', accueille);
      p.on('disconnected', () => setTimeout(() => { if (peer === p) revient(); }, 2500));
      p.on('error', e => { if (e.type === 'peer-unavailable') { cause = 'Aucun serveur ouvert avec ce code. Vérifie-le, et demande à ton ami de garder le jeu ouvert.'; if (lien && !lien.open) { lien = null; } } else if (e.type === 'webrtc') cause = 'La connexion directe est bloquée par ton réseau. Essaie en Wi-Fi.'; else if (e.type === 'browser-incompatible') cause = 'Ce navigateur ne permet pas de jouer à plusieurs. Essaie Chrome ou Safari.'; else if (e.type === 'unavailable-id') cause = 'Ce code est déjà pris. Recrée un serveur.'; else cause = 'Le service qui relie les joueurs ne répond pas. Réessaie dans un instant.'; });
      its = [setInterval(bat, 90)]; if (!cree) its.push(setInterval(cherche, 3000));
      const fin = performance.now() + (cree ? 15000 : 40000); while (performance.now() < fin && t === tour && !p.destroyed) { if (ouvert()) return true; await new Promise(r => setTimeout(r, 120)); }
      if (t !== tour) return false; const k = cause || (cree ? 'Le service qui relie les joueurs ne répond pas. Réessaie dans un instant.' : 'La connexion directe est bloquée par un des deux réseaux. Essayez en Wi-Fi.'); ferme(); cause = k; return false;
    }, ferme,
  };
};
