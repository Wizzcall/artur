-- TOUS LES RÉGLAGES DU JEU SONT ICI. C'est le seul fichier à modifier au quotidien.
local Config = {}

-- 1. ROBUX : colle ici les identifiants créés sur create.roblox.com (0 = pas encore en vente).
-- Dans Studio, les achats à 0 sont simulés gratuitement pour que tu puisses tester.
Config.Passes = {
	VIP = { Id = 0, Nom = "VIP", Description = "Pièces x2 sur toutes les récompenses" },
	SuperLampe = { Id = 0, Nom = "Super Lampe", Description = "Faisceau plus large et plus puissant" },
}
Config.Produits = {
	Reanimation = { Id = 0, Nom = "Réanimation", Description = "Reviens dans la partie (1 fois par manche)" },
	Pieces500 = { Id = 0, Nom = "500 pièces", Description = "Un coup de pouce", Pieces = 500 },
	Pieces3000 = { Id = 0, Nom = "3000 pièces", Description = "Le meilleur prix par pièce", Pieces = 3000 },
}

-- 2. AMÉLIORATIONS achetées avec les pièces gagnées en jouant (un prix par niveau).
Config.Ameliorations = {
	Lampe = { Nom = "Lampe", Description = "Éclaire plus loin", Prix = { 150, 400, 900 } },
	Endurance = { Nom = "Endurance", Description = "Sprint plus long", Prix = { 150, 400, 900 } },
}

-- 3. DÉROULEMENT D'UNE MANCHE (durées en secondes)
Config.Entracte = 15
Config.DureeManche = 300
Config.Repit = 12 -- le monstre dort au début
Config.FusiblesBase = 5 -- +1 par joueur supplémentaire
Config.FusiblesMax = 9
Config.FenetreReanimation = 12
Config.FenetreAchat = 45 -- délai laissé une fois l'achat ouvert
Config.ProtectionReanimation = 6

-- 4. RÉCOMPENSES EN PIÈCES
Config.PiecesFusible = 15 -- à celui qui ramasse
Config.PiecesFusibleEquipe = 5 -- aux autres survivants
Config.PiecesEvasion = 75
Config.PiecesParticipation = 10
Config.PiecesQuotidien = 50 -- multiplié par la série de jours (7 max)

-- 5. JOUEUR
Config.VitesseMarche = 14
Config.VitesseSprint = 22
Config.EnduranceBase = 5
Config.EnduranceParNiveau = 1.5

-- 6. LE VEILLEUR (monstre)
Config.MonstrePatrouille = 10
Config.MonstrePoursuite = 17
Config.MonstreParFusible = 0.5 -- plus vous avancez, plus il est rapide
Config.MonstreVitesseMax = 20.5 -- reste sous la vitesse de sprint
Config.MonstreVue = 85
Config.MonstreMemoire = 4 -- secondes avant de perdre ta trace
Config.MonstrePortee = 5

-- 7. CARTE (nouveau labyrinthe à chaque manche)
Config.Grille = 8
Config.TailleCase = 28
Config.HauteurMur = 14
Config.OuverturesBonus = 18 -- murs retirés pour créer des boucles de fuite
Config.Casiers = 12
Config.OrigineCarte = Vector3.new(1000, 0, 0)

return Config
