# BLACKOUT : guide de démarrage

## Tester le jeu
1. Sur ton ordinateur (Windows ou Mac), va sur https://create.roblox.com, connecte-toi et installe **Roblox Studio**.
2. Télécharge `Blackout.rbxlx`, puis dans Studio : **File > Open from File** et choisis ce fichier.
   La scène paraît vide : c'est normal, le décor se construit au lancement.
3. Appuie sur **Play** (ou F5). Tu arrives au lobby, la nuit commence 15 secondes plus tard.
4. Pour arrêter : **Stop** (ou Maj + F5).

Si quelque chose ne marche pas, ouvre la fenêtre **Output** et copie-moi les lignes rouges.

## Commandes
| Action | PC | Mobile |
|---|---|---|
| Courir | Maj gauche | Bouton COURIR |
| Prendre un fusible, entrer/sortir d'un casier | Maintenir E | Appuyer sur l'invite |

## Régler le jeu
Dans l'Explorer : **ReplicatedStorage > Shared > Config**. Durées, vitesses, prix et récompenses y sont tous.

## Activer les Robux (une fois le jeu publié)
1. **File > Publish to Roblox**.
2. Sur https://create.roblox.com, ouvre ton jeu, rubrique monétisation : crée 2 passes (VIP, Super Lampe) et 3 produits développeur (Réanimation, 500 pièces, 3000 pièces).
3. Copie chaque identifiant dans `Config` à la place du `0` correspondant, puis publie à nouveau.

Tant qu'un identifiant vaut 0, l'achat est gratuit dans Studio (mode test) et affiche « Bientôt » en ligne.
La sauvegarde fonctionne en ligne après publication. Dans Studio, elle exige d'activer l'accès aux API dans les paramètres du jeu.

## Pour les développeurs
`rojo build -o Blackout.rbxlx` puis `lune run tests/simulation`.
Le code source est dans `src/` : une modification faite dans Studio n'y est pas recopiée.
