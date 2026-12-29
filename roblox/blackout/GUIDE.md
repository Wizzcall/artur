# BLACKOUT : guide

Lien du jeu : https://www.roblox.com/games/9331314315 (privé)

## L'histoire (attention, tout est dévoilé)
1. **Le retour** : entrer dans la maison, répondre au téléphone, monter à la chambre d'Emma, trouver la lampe.
2. **Le noir** : clé de la cave (cuisine), 3 fusibles (places au hasard), tableau électrique à la cave.
3. **La chambre d'Emma** : 3 chiffres (salle de bain, cuisine, bureau), coffre de la bibliothèque, journal.
4. **Ne te retourne pas** : clé de l'entrée (chambre de Mamie), puis fuite.

Fin secrète : ramasser l'ours en peluche à la cave pendant le chapitre 3.

## Commandes
| Action | Mobile | PC |
|---|---|---|
| Courir | Bouton COURIR (un appui pour lancer, un pour arrêter) | Maintenir Maj |
| Interagir | Bouton rond sur l'objet | E |

## Réglages
`src/shared/Config.luau` : vitesses, vies, prix, récompenses, sons et identifiants Robux.

## Développement
- Construire : `rojo build -o Blackout.rbxlx`
- Tester l'histoire entière : `lune run tests/simulation`
- Exporter la scène et l'interface en JSON : `lune run tests/simulation apercu <dossier>`
