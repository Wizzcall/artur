// Essai du multijoueur entre deux machines : node essai-reseau.js <adresse> <code> <0|1>
const { chromium } = require(process.env.CI ? 'playwright-core' : 'playwright'), [, , url, code, rang] = process.argv;
(async () => {
  const b = await chromium.launch({ channel: process.env.CI ? 'chrome' : undefined, args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] }), p = await b.newPage({ viewport: { width: 320, height: 240 } }); p.on('pageerror', e => console.log('ERREUR', e.message)); p.on('console', m => /WebSocket|ICE/i.test(m.text()) && console.log('console', m.text().slice(0, 160)));
  const enCours = new Set(); p.on('request', r => enCours.add(r.url())); for (const k of ['requestfinished', 'requestfailed']) p.on(k, r => enCours.delete(r.url()));
  await p.goto(url, { waitUntil: 'commit' }); const D = Date.now(); 
  await p.waitForFunction(() => window.DS, null, { timeout: 90000, polling: 300 }).catch(async () => { console.log('0.0 s page pas chargée ; en attente :', [...enCours].join(' ') || 'rien'); process.exit(1); }); console.log('0.0 s page chargée en', ((Date.now() - D) / 1000).toFixed(1), 's'); await p.evaluate(() => DS.manuel(true));
  const T = Date.now(), s = () => ((Date.now() - T) / 1000).toFixed(1) + ' s'; let ok = false;
  while (!ok && Date.now() - T < 200000) { ok = await p.evaluate(([c, h]) => Reseau.prive(c, typeof Relais !== 'undefined' ? 'Essai' + h : h), [code, rang === '0']); if (!ok) { console.log(s(), 'refus :', await p.evaluate(() => Reseau.cause)); await p.waitForTimeout(3000); } }
  console.log(s(), 'connecté', ok, await p.evaluate(() => JSON.stringify(Reseau.base.lignes?.() ?? null))); if (!ok) { await b.close(); process.exit(1); }
  await p.evaluate(() => { document.getElementById('go').click(); DS.manuel(true); setInterval(() => DS.avance(.1, .05), 100); });
  const vu = await p.waitForFunction(() => Reseau.gens().length, null, { timeout: 200000, polling: 200 }).then(() => true, () => false); console.log(s(), 'se voient', vu, await p.evaluate(() => JSON.stringify(Reseau.base.lignes?.() ?? null))); if (!vu) { await b.close(); process.exit(1); }
  await p.evaluate(() => { const q = Parvis.portes.find(q => q.n === 2); DS.moi.p.x = q.x; for (let z = 6; z > -6 && Parvis.porteDe(DS.moi.p)?.n !== 2; z -= .2) DS.moi.p.z = z; });
  const film = await p.waitForFunction(() => DS.phase === 'film' && Reseau.partie && Reseau.gens().length, null, { timeout: 60000, polling: 200 }).then(() => true, () => false); console.log(s(), 'partie à deux', film, await p.evaluate(() => DS.phase + ' ' + Reseau.partie)); 
  let n = 0; for (let i = 0; i < 40; i++) { n += await p.evaluate(() => Reseau.gens().length); await p.waitForTimeout(250); } console.log(s(), 'ami présent', n + '/40'); await b.close(); process.exit(film && n > 30 ? 0 : 1);
})();
