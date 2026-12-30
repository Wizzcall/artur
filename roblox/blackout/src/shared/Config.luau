-- TOUS LES RÉGLAGES DU JEU SONT ICI.
local Config = {}

-- 1. ROBUX. Id = 0 : le jeu cherche tout seul, au démarrage, un produit développeur portant exactement ce Nom.
Config.Passes = {
	VIP = { Id = 0, Nom = "VIP", Description = "Pièces x2 sur toutes les récompenses" },
	SuperLampe = { Id = 0, Nom = "Super Lampe", Description = "Faisceau plus large et plus puissant" },
}
Config.Produits = {
	Frayeur = { Id = 3755749278, Nom = "Effrayer un joueur", Description = "Le lapin surgit au visage de ton ami" }, -- 9 Robux
	Reanimation = { Id = 0, Nom = "Seconde chance", Description = "Reviens sur place sans perdre de vie" },
	Pieces500 = { Id = 0, Nom = "500 pièces", Description = "Un coup de pouce", Pieces = 500 },
	Pieces3000 = { Id = 0, Nom = "3000 pièces", Description = "Le meilleur prix par pièce", Pieces = 3000 },
}

-- 2. AMÉLIORATIONS achetées avec les pièces gagnées en jouant
Config.Ameliorations = {
	Lampe = { Nom = "Lampe", Description = "Éclaire plus loin", Prix = { 150, 400, 900 } },
	Endurance = { Nom = "Endurance", Description = "Sprint plus long", Prix = { 150, 400, 900 } },
}

-- 3. HISTOIRE
Config.JoueursMax = 4 -- par partie
Config.AttenteSalon = 20 -- secondes avant le départ d'un groupe
-- Vies par chapitre, vitesse et vue du monstre, multiplicateur de pièces, portée des repères d'objectif
Config.Difficultes = {
	Facile = { Vies = 5, Vitesse = 0.85, Vue = 0.7, Gains = 1, Repere = 1000, Description = "5 vies · elle est lente" },
	Moyen = { Vies = 3, Vitesse = 1, Vue = 1, Gains = 1.5, Repere = 1000, Description = "3 vies · pièces ×1,5" },
	Difficile = { Vies = 2, Vitesse = 1.12, Vue = 1.2, Gains = 2, Repere = 30, Description = "2 vies · rapide · pièces ×2" },
}
Config.PiecesChapitre = { 40, 80, 100, 100, 80, 120, 120, 0 }
Config.PiecesFin = { Mauvaise = 150, Bonne = 300 }
Config.PiecesQuotidien = 50 -- multiplié par la série de jours (7 max)
Config.ImageFrayeur = 103427382033675 -- icône du produit : la tête du monstre
Config.Affiche = { Fond = 111415975876011, Titre = 70553912284238 }
Config.RepitFrayeur = 30 -- secondes minimum entre deux frayeurs sur la même personne
Config.ProtectionRetour = 8 -- secondes d'invisibilité après un retour

-- 4. JOUEUR
Config.VitesseMarche = 10
Config.VitesseSprint = 18
Config.EnduranceBase = 6
Config.EnduranceParNiveau = 2

-- 5. LA VEILLEUSE
Config.Patrouille = 6.5
Config.Poursuite = 13.5 -- plus rapide que la marche, plus lente que le sprint
Config.Rage = 15.5 -- chapitre final
Config.Vue = 60
Config.Memoire = 5 -- secondes avant de perdre ta trace
Config.Portee = 4.5
Config.Alerte = 9 -- vitesse quand elle va vérifier un bruit
Config.BruitCourse = 42 -- distance à laquelle elle entend courir
Config.BruitMarche = 13 -- marcher ; s'accroupir ne fait aucun bruit
Config.VitesseAccroupi = 5
Config.Inspection = 4.5 -- secondes à retenir son souffle quand elle regarde dans l'armoire
Config.RepitInspection = 40
Config.DureeBave = 180 -- secondes pendant lesquelles sa bave reste au sol

-- 6. SONS : catalogues Pro Sound Effects et APM Music, fournis par Roblox à tous les créateurs
Config.Sons = {
	Pluie = 9112853563,
	Tonnerre = 9120016037,
	TonnerreLoin = 9120018172,
	Grincement = 9120838740,
	GrincementCourt = 9120839010,
	Claque = 9114153270,
	Poignee = 9114138392,
	Serrure = 9116323871,
	Telephone = 9117304268,
	Coeur = 9043365727,
	Panne = 9117873165,
	Interrupteur = 9120484192,
	Fusible = 9114543680,
	Cles = 9113849445,
	Souffle = 9113984056,
	Coups = 9114140374,
	Papier = 9125723307,
	Tiroir = 9116570547,
	Chuchotement = 9126213995,
	Chuchotement2 = 9126214616,
	Os = 9119560554,
	Ambiance = 1837172508,
	Poursuite = 1837126063,
	Approche = 9046799798,
	Sursaut = 1845448821,
	Grogne = 9113980512,
	Grogne2 = 9116292585,
	Siffle = 9113983657,
	Loquet = 9114142431,
	Fermeture = 9120839581,
	Bris = 9120805470,
	Frisson = 9043338954,
	BoiteMusique = 9043209939,
	Rire = 9125368273,
	Cri = 9114397739,
	Hurlement = 9043346345,
	Crissement = 9041754051,
	MusiqueHall = 1838645732,
	CriMonstre = 9113980319,
	CriFond = 9043345728,
	-- Sa voix quand elle te tient : rugissement immédiat, râle de gorge très grave, stridence
	Rugit = 9043346336,
	VoixGrave = 9043346123,
	Strident = 9043346574,
	Fin = 1840490743,
	Placard = 9113817164,
	Tissu = 9113384209,
	Pas = 9114493937,
	Haletement = 9125572110,
	Friture = 9118027586,
	Goutte = 9112893331,
	Vent = 9113286969,
	Chute = 9113481839,
}
-- Beaucoup d'enregistrements sont très faibles : gain mesuré sur chaque fichier pour qu'ils s'entendent vraiment
Config.Gains = {
	GrincementCourt = 7,
	Grincement = 7,
	Loquet = 7,
	Fermeture = 5,
	Chute = 4,
	Pas = 7,
	Placard = 8,
	Tissu = 6,
	Cles = 3.5,
	Goutte = 6,
	Souffle = 5,
	Poignee = 1.5,
	Serrure = 1.3,
	Vent = 2.5,
	Haletement = 1.4,
	Bris = 1.4,
}

-- Ce qu'elle marmonne quand elle rôde tout près (répliques enregistrées : voir outils/voix.py)
-- Synthèse de Roblox : pour dire ton nom, et pour les langues sans enregistrement
Config.VoixMonstre = { fr = "402", en = "2", de = "202", es = "102" }
Config.VoixToi = { fr = "401", en = "1", de = "201", es = "101" }
Config.Timbres = { Toi = { 0, 0.95 }, Emma = { 5, 0.95 }, Maissan = { 3, 0.9 }, Mamie = { -2, 0.8 }, ["La Veilleuse"] = { -7, 0.8 } } -- demi-tons, débit
Config.Paroles = {
	"Dodo... l'enfant do...",
	"Je sens ta peur, mon petit.",
	"Un, deux, trois... je te vois.",
	"Tu as les os si tendres.",
	"Pourquoi tu ne dors pas ?",
	"J'entends ton petit cœur. Boum. Boum. Boum.",
	"Mamie a faim.",
	"Je me suis cousue une peau toute neuve.",
	"Emma aussi se cachait là.",
	"Rodod... tnafne'l... odod...",
}
Config.ParolesChasse = {
	"TROUVÉ !",
	"Ne cours pas dans la maison !",
	"Donne-moi ta peau !",
}

-- Elle connaît ton nom : quand elle perd ta trace, et parfois quand elle rôde
Config.ParolesNom = { -- avec ton nom ; à défaut, sans
	{ "{nom}... je sais que tu es là.", "Je sais que tu es là." },
	{ "Viens voir Mamie, {nom}.", "Viens voir Mamie." },
	{ "{nom}... sors de ta cachette.", "Sors de ta cachette." },
	{ "Je sens ton odeur, {nom}.", "Je sens ton odeur." },
}
Config.PiecesSemee = 10 -- bonus de fin par poursuite semée (10 au maximum)
Config.LenteurBave = 0.65 -- marcher dans sa bave ralentit
-- Ce qu'elle te dit au moment où elle t'attrape
Config.ParolesCapture = { "Je t'ai trouvé.", "Je sens ta peur, mon petit.", "Mamie a faim." }

-- Cartons lus à voix haute : { texte, durée minimale, voix }
Config.Intro = {
	{ "23 h 47.\nTon téléphone a sonné. Un numéro que tu connais par cœur :\ncelui de la maison de Mamie.", 4.4 },
	{ "La ligne est coupée depuis dix ans.\nDepuis la nuit où ta petite sœur Emma et Maissan,\nson inséparable amie, ont disparu ensemble.", 4.2 },
	{ "Tu as pris la voiture.", 1.9 },
}
Config.CartonsFin = {
	Bonne = {
		{ "Tu cours sous la pluie, l'ours serré contre toi.\nDerrière, la maison s'éteint. Pièce après pièce.", 5 },
		{ "Dans l'herbe, deux petites filles te sourient, main dans la main.\nPuis il n'y a plus que la pluie.", 5 },
	},
	Mauvaise = {
		{ "Tu cours jusqu'à la voiture. Tu roules jusqu'à l'aube.\nC'est fini.", 5 },
		{ "À 23 h 47, ton téléphone sonne.\n« Tu as oublié Nono... »", 5.2, "Emma" },
	},
}

return Config
