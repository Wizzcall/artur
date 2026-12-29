# BLACKOUT : guide

Lien du jeu : https://www.roblox.com/games/9331314315 (privé)

## L'histoire (attention, tout est dévoilé)
1. **Le retour** : entrer dans la maison, répondre au téléphone, monter à la chambre d'Emma, trouver la lampe.
2. **Le noir** : clé de la cave (cuisine), 3 fusibles (places au hasard), tableau électrique à la cave.
3. **La chambre d'Emma** : 3 chiffres (salle de bain, cuisine, bureau), coffre de la bibliothèque, journal.
4. **Ne te retourne pas** : clé de l'entrée (chambre de Mamie), puis fuite.

Fin secrète : ramasser l'ours en peluche à la cave pendant le chapitre 3.

5 vieilles photos sont cachées dans la maison : 15 pièces chacune, 100 pour la dernière.

**Mode Cauchemar** (après une première fin) : 1 seule vie, monstre plus rapide, gains doublés.

## Le monstre
Elle voit, et elle entend : courir s'entend de loin, marcher de près, s'accroupir jamais. Si elle vient écouter à l'armoire, il faut retenir son souffle jusqu'à ce qu'elle reparte.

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
- Exporter la scène et l'interface en JSON : `lune run tests/simulation apercu <dossier>`

## Meubles et matières
`assets/` contient les modèles 3D et matières des packs gratuits officiels de Roblox (« Duvall Drive » : meubles 10847897579, objets 10840642581, jardin 10840661513, matières 10841357434 ; arbres 6432306802, boîte aux lettres 6370681139). Aucun script n'en est conservé. Pour refaire l'extraction : `lune run tools/extraire <dossier>`.
