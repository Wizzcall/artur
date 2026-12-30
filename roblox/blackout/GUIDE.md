# Ne réveille pas Mamie (dossier « blackout »)

Lien du jeu : https://www.roblox.com/games/9331314315 (privé)

## L'histoire (attention, tout est dévoilé)
1. **Le retour** : entrer dans la maison, trouver la table mise, répondre au téléphone, monter à la chambre d'Emma, trouver la lampe.
2. **Le noir** : clé de la cave (cuisine), 3 fusibles (places au hasard), tableau électrique à la cave.
3. **La chambre d'Emma** : 3 chiffres (salle de bain, cuisine, bureau), coffre de la bibliothèque, journal.
4. **Ce qui lui appartient** : lunettes (bibliothèque), alliance (cuisine), photo de mariage (cave), à poser sur le lit de Mamie.
5. **Le coin** : un trou s'ouvre dans un coin de la chambre d'Emma. Couloir sans fin, trois portes, trois tours. Au troisième, la voix ment : seule la feuille par terre dit vrai. Une mauvaise porte coûte une vie.
6. **Le pays de papier** : monde imaginaire dessiné par Emma, 5 pages à retrouver, à recoller sur son lit.
7. **Les invités** : 4 cierges à allumer. Les mannequins avancent quand personne ne les regarde.
8. **Ne te retourne pas** : clé de l'entrée (chambre de Mamie), puis fuite.

Fin secrète : ramasser l'ours en peluche à la cave pendant le chapitre 3.

5 vieilles photos sont cachées dans la maison : 15 pièces chacune, 100 pour la dernière.

## Vestibule et difficultés
**Jouer** envoie dans un grand vestibule : trois arches, trois plateformes. On touche une carte ou on monte sur une plateforme. 4 joueurs maximum par plateforme ; départ après 20 s, 5 s si elle est pleine, ou quand le premier arrivé appuie sur « Commencer ».

| | Vies | Monstre | Pièces |
|---|---|---|---|
| Facile | 5 | plus lent, voit moins loin | ×1 |
| Moyen | 3 | normal | ×1,5 |
| Difficile | 2 | plus rapide, repères visibles seulement de près | ×2 |

Chaque partie part sur son propre serveur réservé ; le groupe revient au serveur public à la fin. Si Roblox n'ouvre pas de serveur en 30 s, la partie démarre sur place.

## Effrayer un ami (9 Robux)
Pendant une partie à plusieurs, bouton « Effrayer un ami » : screamer chez la personne choisie, sans perte de vie, une fois toutes les 30 s. Le jeu trouve seul le produit développeur nommé exactement `Effrayer un joueur` (idem pour `Seconde chance`, `500 pièces`, `3000 pièces`).

## Le monstre
Elle voit, et elle entend : courir s'entend de loin, marcher de près, s'accroupir jamais. Si elle vient écouter à l'armoire, il faut retenir son souffle jusqu'à ce qu'elle reparte.

Tout près, le cœur s'emballe et elle marmonne (phrases dans `Config.Paroles`, voix de synthèse française de Roblox).

## Commandes
| Action | Mobile | PC |
|---|---|---|
| Courir | Bouton COURIR (un appui pour lancer, un pour arrêter) | Maintenir Maj |
| S'accroupir (silencieux) | Bouton ACCROUPI | C |
| Retenir son souffle (armoire) | Maintenir le bouton rouge | Maintenir Espace |
| Interagir | Bouton rond sur l'objet | E |

## Réglages
`src/shared/Config.luau` : vitesses, vies, prix, récompenses, sons et identifiants Robux.

## Développement
- Construire : `rojo build -o Blackout.rbxlx`
- Tester l'histoire entière : `lune run tests/simulation`
- Tester l'arrivée d'un groupe téléporté : `lune run tests/simulation reserve`
- Exporter la scène et l'interface en JSON : `lune run tests/simulation apercu <dossier>`

## Meubles et matières
`assets/` contient les modèles 3D et matières des packs gratuits officiels de Roblox (« Duvall Drive » : meubles 10847897579, objets 10840642581, jardin 10840661513, matières 10841357434 ; arbres 6432306802, boîte aux lettres 6370681139). Aucun script n'en est conservé. Pour refaire l'extraction : `lune run tools/extraire <dossier>`.

## Fichiers de l'histoire
`Principal.server.luau` : chapitres 1 à 3 et 8. `Histoire.luau` : chapitres 4 à 7. `Envers.luau` : couloir, pays de papier, veillée. `Vestibule.luau` : choix de la difficulté.

## La mascotte
Le lapin est construit en pièces simples dans `Monstre.luau`. `tools/mascotte/sculpte.py` en sculpte une version détaillée (13 pièces `.glb`, mêmes articulations), à envoyer à Roblox comme modèles avant de la brancher.

## Bruitages
Les identifiants sont dans `Config.Sons`, le volume propre à chaque fichier dans `Config.Gains`. Les sons du monstre et la musique de poursuite sont réglés dans `src/client/Traque.luau`, ceux des portes dans `Carte.bouger`.
