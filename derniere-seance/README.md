# Dernière Séance

Jeu d'horreur 3D à la première personne, pour téléphone et ordinateur, de 1 à 4 joueurs. Aucune étape de construction : il suffit de servir ce dossier.

## Déroulé
1. Devant le cinéma, on choisit une entrée (1, 2, 3 ou 4 joueurs). Le départ a lieu après 10 secondes. À plusieurs, le compte à rebours attend qu'un deuxième joueur soit là. Un visiteur venu par le lien public seul n'est pas relié aux autres : il doit être invité et connecté. « Serveur privé » donne un code à 5 caractères : seuls ceux qui l'ont tapé se voient. Dans la boutique, tout est gratuit pour le propriétaire de la page (`isOwner`).
2. La bande-annonce de « ZIP ! » se dérègle, le monstre sort de l'écran puis disparaît.
3. Il faut trouver 5 fusibles, remettre le courant et sortir par la grille en 75 secondes.
4. L'histoire est unique, avec trois fins au hasard, et une mauvaise fin si tout le monde est pris.

Le film d'ouverture est tourné en direct dans le cinéma lui-même (`Extrait` n'est qu'une caméra) : façade, hall, couloir, puis la salle où l'on se voit assis.

Zip apparaît, patrouille et repart (`cerveau` dans `game.js`). S'il rate sa charge et percute un mur, il reste au sol (`assomme`), puis se relève enragé, plus rapide. Son pouvoir est la coupure (`noir`) : toute la lumière s'éteint et il n'attaque que ce qui bouge. Le sous-sol, les conduits d'aération et les neuf passages secrets (zone `K`, pans de mur qu'on pousse) sont décrits dans `lieu.js` ; Zip utilise aussi les conduits. La course est illimitée et l'esquive est gratuite.

L'aile est ajoute une galerie, la salle 2, les loges, le café, une chambre froide et un atelier. Dans la salle 2, l'écran montre le joueur filmé de dos en direct, et parfois Zip derrière lui. Deux postes (`L.postes`) donnent accès à dix caméras (`L.cams`). Chaque joueur a trois flashs qui aveuglent Zip (`ebloui`). Zip peut aussi approcher par le plafond, et de brèves apparitions (`ap`) surviennent quand il n'est pas là. Le sursaut (`sursaut`) part dès la première image.

Zip voit très bien et entend la vraie voix du joueur si le micro est activé. Courir ne fait pas de bruit. Le son est mesuré sur l'appareil ; seul un niveau de 0 à 1 est partagé avec les coéquipiers.

Les joueurs sont des bonshommes en blocs qui marchent, courent et s'accroupissent (accroupi, on est caché par les fauteuils et les meubles). Quatre options : réflexes (esquive rechargée plus vite), invisibilité (10 s), effrayer tout le monde et devenir Zip (les deux dernières à partir de 2 joueurs). Elles sont affichées à 0,50 € et la création d'un serveur privé à 1,99 € par mois, mais **aucun paiement n'est branché** : seul le propriétaire peut les prendre, gratuitement.

## Fluidité
Le décor est découpé en blocs et `L.cadre` ne garde que ceux visibles depuis la caméra. Zip a trois niveaux de détail (`detail` dans `monstre.js`). La finesse de l'image s'adapte à la vitesse mesurée (`regle` dans `game.js`), avec un réglage dans le menu Pause.

## Fichiers
- `game.js` : rendu, joueur, comportement du monstre, scènes, sursauts, fins.
- `lieu.js` : plan et décor du cinéma. `parvis.js` : les quatre entrées. `extrait.js` : la bande-annonce.
- `monstre.js` : habillage et animations de Zip. `monstre-data.js` : sa forme, produite par `node atelier/sculpte.js`.
- `reseau.js` : multijoueur et micro. `audio.js` : bruitages très bas et sans écho, seul le cri du sursaut est fort, et deux musiques qui se fondent selon le danger ; `sons/` : bruitages du domaine public assemblés par `atelier/sons.py`, musique originale calculée par `atelier/musique.py`. `models.js` : objets et textures.

Ajouter `#essai` à l'adresse permet de tester le multijoueur entre deux onglets du même navigateur.

## Le site

`python3 site.py <dossier>` prépare la version à mettre sur GitHub Pages (dossier `derniere-seance/` de la branche `gh-pages`).
Sur le site, `relais.js` relie les joueurs avec le code ou le lien d'invitation (`#serveur=CODE`), sans compte, par deux relais MQTT publics et gratuits (EMQX, HiveMQ) utilisés en même temps. Les messages sont chiffrés avec une clé tirée du code. Ces relais sont prévus pour les essais, sans garantie : si le jeu a du succès, il faudra le sien.
Il n'y a pas de devant de cinéma commun : on ne voit que les joueurs de son serveur privé. Le propriétaire est reconnu par une clé (`#cle=…`) dont seule l'empreinte est dans `game.js` ; c'est un confort, pas une protection, car tout le code tourne chez le joueur.
