# Prépare la version du jeu pour GitHub Pages : python3 site.py <dossier>
import hashlib, pathlib, re, shutil, sys
ici, vers = pathlib.Path(__file__).parent, pathlib.Path(sys.argv[1])
URL = 'https://wizzcall.github.io/artur/derniere-seance/'
vers.mkdir(parents=True, exist_ok=True)
for d in ('vendor', 'sons'): shutil.copytree(ici / d, vers / d, dirs_exist_ok=True)
for f in [*ici.glob('*.js'), ici / 'apercu.jpg']: shutil.copy(f, vers / f.name)
h = (ici / 'index.html').read_text()
h = re.sub(r'<meta name="claude:search"[^>]*>\n?', '', h).replace('<claude-share></claude-share>', '')
texte = 'Seul ou jusqu’à 4 joueurs. Zip est sorti de l’écran. Trouve les cinq fusibles avant qu’il te trouve.'
tete = f'''<meta name="description" content="{texte}">
<meta property="og:title" content="Dernière Séance">
<meta property="og:description" content="{texte}">
<meta property="og:type" content="website">
<meta property="og:url" content="{URL}">
<meta property="og:image" content="{URL}apercu.jpg">
<meta name="twitter:card" content="summary_large_image">
<link rel="icon" href="data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 32 32'><rect width='32' height='32' rx='6' fill='%23120a0c'/><circle cx='11' cy='14' r='4' fill='%23ff4a2e'/><circle cx='21' cy='14' r='4' fill='%23ff4a2e'/></svg>">
'''
h = h.replace('<meta name="viewport"', tete + '<meta name="viewport"', 1)
# La police ne doit jamais retarder le jeu
h, n = re.subn(r'<link rel="stylesheet" href="(https://fonts[^"]+)">', r'<link rel="stylesheet" href="\1" media="print" onload="this.media=\'all\'">', h)
assert n == 1
# Chaque version a ses propres adresses de fichiers, sinon le navigateur mélange l'ancienne et la nouvelle
h = re.sub(r'<script src="([^"]+)"', lambda m: f'<script src="{m[1]}?v={hashlib.sha256((ici / m[1]).read_bytes()).hexdigest()[:8]}"', h)
(vers / 'index.html').write_text(h)
