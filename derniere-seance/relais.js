// Multijoueur du site : tout passe par des relais publics (MQTT sur WebSocket), jamais d'appareil à appareil.
// Chacun envoie sur tous les relais joignables ; un seul en commun suffit. Il n'y a pas d'hôte : le serveur vit tant qu'un joueur y est.
// Le sujet et la clé de chiffrement sont tirés du code : le relais ne voit ni le code, ni les pseudos.
const Relais = () => {
  const URLS = window.RELAIS || ['wss://broker.emqx.io:8084/mqtt', 'wss://broker.hivemq.com:8884/mqtt', 'wss://test.mosquitto.org:8081/mqtt'];
  const SILENCE = 12000, MAX = 7, moi = Array.from(crypto.getRandomValues(new Uint8Array(8)), v => v.toString(16).padStart(2, '0')).join(''), enc = new TextEncoder(), dec = new TextDecoder();
  let mien = {}, autres = new Map(), sujet = '', cle = null, lignes = [], tour = 0, n = 0, change = false, dernier = 0, it = 0;
  const texte = s => { const b = enc.encode(s); return [b.length >> 8, b.length & 255, ...b]; };
  const paquet = (type, corps) => { const l = []; let r = corps.length; do { l.push(r % 128 | (r > 127 ? 128 : 0)); r = r >> 7; } while (r); const p = new Uint8Array(1 + l.length + corps.length); p[0] = type; p.set(l, 1); p.set(corps, 1 + l.length); return p; };
  const ligne = url => {
    const o = { ws: null, pret: false, vu: 0, essai: 0, rate: 0, ping: 0 };
    o.ouvre = () => {
      try { o.ws?.close(); } catch {} o.pret = false; o.essai = performance.now(); let ws, reste = new Uint8Array(0); try { ws = o.ws = new WebSocket(url, 'mqtt'); } catch { return; } ws.binaryType = 'arraybuffer';
      ws.onopen = () => ws.send(paquet(0x10, [...texte('MQTT'), 4, 2, 0, 40, ...texte('ds' + moi + Math.random().toString(36).slice(2, 6))]));
      ws.onmessage = e => {
        if (o.ws !== ws) return; const a = new Uint8Array(e.data), b = new Uint8Array(reste.length + a.length); b.set(reste); b.set(a, reste.length); let i = 0; o.vu = performance.now();
        for (;;) {
          let j = i + 1, l = 0, m = 1, c; if (j >= b.length) break; do { c = b[j++]; l += (c & 127) * m; m *= 128; } while (c & 128 && j < b.length); if (c & 128 || j + l > b.length) break;
          const tete = b[i], t = tete >> 4, p = b.subarray(j, j + l); i = j + l;
          if (t === 2) { if (p[1] === 0) ws.send(paquet(0x82, [0, 1, ...texte(sujet), 0])); else ws.close(); }
          else if (t === 9) { if (p[2] !== 128) { o.pret = true; o.rate = 0; change = true; } }
          else if (t === 3) { const k = (p[0] << 8 | p[1]) + 2 + (tete & 6 ? 2 : 0); recoit(p.slice(k)); }
        }
        reste = b.slice(i);
      };
      ws.onclose = ws.onerror = () => { if (o.ws === ws) { if (o.pret || o.ws) o.rate++; o.pret = false; o.ws = null; } };
    };
    o.veille = t => { if (o.pret && t - o.vu > 7000) o.ouvre(); else if (!o.ws && t - o.essai > Math.min(20000, 1500 * 2 ** o.rate) || o.ws && !o.pret && t - o.essai > 10000) o.ouvre(); if (o.pret && t - o.ping > 20000) { o.ping = t; o.envoie(paquet(0xC0, [])); } };
    o.envoie = p => { if (o.pret && o.ws?.readyState === 1 && o.ws.bufferedAmount < 60000) o.ws.send(p); };
    return o;
  };
  async function recoit(p) {
    const k = cle; if (!k || p.length > 6000 || p.length < 29) return; let m; try { m = JSON.parse(dec.decode(await crypto.subtle.decrypt({ name: 'AES-GCM', iv: p.subarray(0, 12) }, k, p.subarray(12)))); } catch { return; }
    if (k !== cle || !m || typeof m.i !== 'string' || !/^[0-9a-f]{16}$/.test(m.i) || m.i === moi || typeof m.s !== 'number') return; const a = autres.get(m.i);
    if (m.fin) { autres.delete(m.i); partis.add(m.i); return; } if (partis.has(m.i) || a && m.s <= a.s || !a && autres.size >= MAX || !m.d || typeof m.d !== 'object' || Array.isArray(m.d)) return; autres.set(m.i, { s: m.s, d: m.d, vu: performance.now() });
  }
  let partis = new Set();
  const publie = async m => { const k = cle, s = sujet, L = lignes; if (!k || !L.some(l => l.pret)) return; const iv = crypto.getRandomValues(new Uint8Array(12)), c = new Uint8Array(await crypto.subtle.encrypt({ name: 'AES-GCM', iv }, k, enc.encode(JSON.stringify({ i: moi, s: ++n, ...m })))), t = texte(s), b = new Uint8Array(t.length + 12 + c.length); b.set(t); b.set(iv, t.length); b.set(c, t.length + 12); const p = paquet(0x30, b); for (const l of L) l.envoie(p); };
  const bat = () => { const t = performance.now(); for (const l of lignes) l.veille(t); for (const [i, a] of autres) if (t - a.vu > SILENCE) autres.delete(i); if (change ? t - dernier > 90 : t - dernier > 1500) { change = false; dernier = t; publie({ d: mien }); } };
  const ouvert = () => lignes.some(l => l.pret), ferme = () => { publie({ fin: 1 }).catch(() => {}); tour++; clearInterval(it); const L = lignes; lignes = []; setTimeout(() => { for (const l of L) { const w = l.ws; l.ws = null; try { w?.close(); } catch {} } }, 300); cle = null; autres = new Map(); };
  // Au retour d'une autre application, les lignes sont souvent mortes sans le dire
  document.addEventListener('visibilitychange', () => { if (!document.hidden) { const t = performance.now(); for (const l of lignes) if (t - l.vu > 4000) { l.rate = 0; l.ouvre(); } } });
  return {
    cause: '', connected: ouvert, lignes: () => lignes.map(l => l.pret), ferme,
    presence: async o => { const d = { ...mien, ...o }; for (const k in d) if (d[k] === null) delete d[k]; mien = d; change = true; },
    peers: () => [{ peer: moi, presence: mien, sameTab: true, kind: 'viewer' }, ...[...autres].map(([peer, a]) => ({ peer, presence: a.d, sameTab: false, kind: 'viewer' }))],
    async entre(code) {
      ferme(); this.cause = ''; const t = tour, b = new Uint8Array(await crypto.subtle.deriveBits({ name: 'PBKDF2', hash: 'SHA-256', salt: enc.encode('derniere-seance'), iterations: 150000 }, await crypto.subtle.importKey('raw', enc.encode(code), 'PBKDF2', false, ['deriveBits']), 384)); if (t !== tour) return false;
      const k = await crypto.subtle.importKey('raw', b.slice(16), 'AES-GCM', false, ['encrypt', 'decrypt']); if (t !== tour) return false;
      sujet = 'derniere-seance/' + Array.from(b.slice(0, 16), v => v.toString(16).padStart(2, '0')).join(''); cle = k; partis = new Set(); lignes = URLS.map(ligne); lignes.forEach(l => l.ouvre()); it = setInterval(bat, 45);
      const fin = performance.now() + 20000; while (performance.now() < fin && t === tour) { if (ouvert()) return true; await new Promise(r => setTimeout(r, 100)); }
      if (t === tour) { ferme(); this.cause = 'Les relais du jeu ne répondent pas sur ce réseau. Essaie en Wi-Fi ou en 4G.'; } return false;
    },
  };
};
