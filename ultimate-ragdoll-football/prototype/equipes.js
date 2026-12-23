// Équipes : villes réelles et couleurs proches des vrais maillots. Aucun écusson, sponsor ni nom officiel de club.
// p = motif, c = couleur, a = 2e couleur, sl = manches, sh = short, so = chaussettes, n = numéro
window.CLUBS = [
  { n: 'Paris', s: 'PAR', lvl: 3, home: { p: 'centre', c: '#0c1f47', a: '#d3172e', b: '#ffffff', sh: '#0c1f47', so: '#0c1f47', n: '#ffffff' }, away: { p: 'uni', c: '#f4f4f2', a: '#0c1f47', sh: '#f4f4f2', so: '#f4f4f2', n: '#0c1f47' } },
  { n: 'Marseille', s: 'MAR', lvl: 1, home: { p: 'uni', c: '#f7f8f8', a: '#2faee0', sh: '#f7f8f8', so: '#f7f8f8', n: '#2faee0' }, away: { p: 'uni', c: '#16243f', a: '#2faee0', sh: '#16243f', so: '#16243f', n: '#2faee0' } },
  { n: 'Madrid', s: 'MAD', lvl: 3, home: { p: 'uni', c: '#fbfbfa', a: '#c9a24a', sh: '#fbfbfa', so: '#fbfbfa', n: '#1d2440' }, away: { p: 'uni', c: '#1c2340', a: '#c9a24a', sh: '#1c2340', so: '#1c2340', n: '#ffffff' } },
  { n: 'Barcelone', s: 'BAR', lvl: 3, home: { p: 'rayures', c: '#15408f', a: '#9b1740', w: 5, sh: '#15306f', so: '#15306f', n: '#f3c13a' }, away: { p: 'uni', c: '#f0c93c', a: '#15306f', sh: '#f0c93c', so: '#f0c93c', n: '#15306f' } },
  { n: 'Manchester', s: 'MAN', lvl: 2, home: { p: 'uni', c: '#79b8e3', a: '#ffffff', sh: '#ffffff', so: '#79b8e3', n: '#14284a' }, away: { p: 'uni', c: '#1b1c22', a: '#d8e04a', sh: '#1b1c22', so: '#1b1c22', n: '#d8e04a' } },
  { n: 'Liverpool', s: 'LIV', lvl: 2, home: { p: 'uni', c: '#c4122a', a: '#f2e9dd', sh: '#c4122a', so: '#c4122a', n: '#ffffff' }, away: { p: 'uni', c: '#eceeea', a: '#1c6b58', sh: '#1c6b58', so: '#eceeea', n: '#1c6b58' } },
  { n: 'Milan', s: 'MIL', lvl: 1, home: { p: 'rayures', c: '#c01828', a: '#17171a', w: 7, sh: '#ffffff', so: '#17171a', n: '#ffffff' }, away: { p: 'uni', c: '#f4f3ef', a: '#c01828', sh: '#f4f3ef', so: '#f4f3ef', n: '#17171a' } },
  { n: 'Munich', s: 'MUN', lvl: 2, home: { p: 'uni', c: '#d3122c', a: '#ffffff', sl: '#b50d24', sh: '#d3122c', so: '#d3122c', n: '#ffffff' }, away: { p: 'uni', c: '#23252b', a: '#e9e4d8', sh: '#23252b', so: '#23252b', n: '#e9e4d8' } }];
window.NATIONS = [
  { n: 'France', s: 'FRA', lvl: 3, home: { p: 'uni', c: '#1d3273', a: '#d8232f', sh: '#ffffff', so: '#c8202f', n: '#ffffff' } },
  { n: 'Brésil', s: 'BRE', lvl: 3, home: { p: 'uni', c: '#f5d021', a: '#16864a', sh: '#1f4aa0', so: '#ffffff', n: '#16864a' } },
  { n: 'Maroc', s: 'MAR', lvl: 2, home: { p: 'uni', c: '#b81f2d', a: '#16704a', sh: '#16704a', so: '#b81f2d', n: '#ffffff' } },
  { n: 'Sénégal', s: 'SEN', lvl: 2, home: { p: 'uni', c: '#f6f6f2', a: '#1a8a4c', sh: '#f6f6f2', so: '#f6f6f2', n: '#1a8a4c' } },
  { n: 'Algérie', s: 'ALG', lvl: 2, home: { p: 'uni', c: '#f7f8f6', a: '#157a4b', sh: '#f7f8f6', so: '#f7f8f6', n: '#157a4b' } },
  { n: 'Argentine', s: 'ARG', lvl: 3, home: { p: 'rayures', c: '#f7f8f8', a: '#7db9e2', w: 7, sh: '#1b1c22', so: '#f7f8f8', n: '#1b1c22' } },
  { n: 'Portugal', s: 'POR', lvl: 3, home: { p: 'uni', c: '#a81c2f', a: '#17653f', sh: '#17653f', so: '#a81c2f', n: '#f2d34c' } },
  { n: 'Espagne', s: 'ESP', lvl: 3, home: { p: 'uni', c: '#bf1e2c', a: '#f0c02e', sh: '#1a2748', so: '#1a2748', n: '#f0c02e' } }];
for (const t of [...CLUBS, ...NATIONS]) t.away = t.away || { p: 'uni', c: t.home.c > '#dddddd' ? '#1f2430' : '#f3f3f0', a: t.home.a, sh: t.home.c > '#dddddd' ? '#1f2430' : '#f3f3f0', so: t.home.c > '#dddddd' ? '#1f2430' : '#f3f3f0', n: t.home.c > '#dddddd' ? '#ffffff' : '#1f2430' };
