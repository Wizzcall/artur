-- Réglages du jeu de football. Le terrain est centré en (0, 0, 0), les buts sont en Z = ± DemiLongueur.
local Config = {}
Config.Nom = "NOVA FOOTBALL"
Config.DemiLongueur, Config.DemiLargeur = 130, 82
Config.But = { demi = 13, hauteur = 10, fond = 9 }
Config.Surface = { demi = 42, profondeur = 40 } -- surface de réparation
Config.Penalty = 30
Config.MiTemps = 150 -- secondes de jeu réel par mi-temps (affichées comme 45 minutes)
Config.Prolongation = 60 -- but en or
Config.Pauses = { Presentation = 7, But = 11, MiTemps = 7, Fin = 13, Remise = 1.1, Delai = 7 }

-- x : -1 à gauche, 1 à droite ; z : -1 son propre but, 1 le but adverse
Config.Postes = {
	{ id = "GB", nom = "Gardien", x = 0, z = -0.97, numero = 1 },
	{ id = "DG", nom = "Défenseur gauche", x = -0.45, z = -0.62, numero = 3 },
	{ id = "DD", nom = "Défenseur droit", x = 0.45, z = -0.62, numero = 4 },
	{ id = "MC", nom = "Milieu", x = 0, z = -0.3, numero = 8 },
	{ id = "AG", nom = "Ailier gauche", x = -0.66, z = 0.02, numero = 11 },
	{ id = "AD", nom = "Ailier droit", x = 0.66, z = 0.02, numero = 7 },
	{ id = "BU", nom = "Buteur", x = 0, z = 0.22, numero = 9 },
}
Config.Joueurs = #Config.Postes

Config.Vitesse = { marche = 19, course = 27, balle = 0.93, robot = 25 }
Config.Endurance = { duree = 7, retour = 9 } -- secondes de sprint, secondes pour récupérer
Config.Controle = { rayon = 3.7, hauteur = 5.6, tete = 9.5 }
Config.Tacle = { rayon = 5.6, recharge = 0.9, reussite = 0.72 }
Config.Glissade = { rayon = 6, duree = 0.55, vitesse = 44, sol = 0.75, recharge = 2.4 }
Config.Crochet = { duree = 0.32, vitesse = 40, abri = 0.6, recharge = 1.3 }
Config.Plongeon = { portee = 11, debout = 4.4, duree = 0.6, recharge = 1.5, vitesse = 40 }
Config.Tir = { mini = 66, maxi = 138, charge = 0.85 } -- secondes pour remplir la jauge

-- Clubs inventés. haut / bas : images des maillots (voir images/fabrique.py)
Config.Clubs = {
	{ id = "Azur", nom = "AZUR ROYAL", sigle = "AZR", c1 = Color3.fromRGB(28, 98, 232), c2 = Color3.fromRGB(255, 255, 255) },
	{ id = "Lava", nom = "FC LAVA", sigle = "LAV", c1 = Color3.fromRGB(222, 34, 40), c2 = Color3.fromRGB(20, 20, 26) },
	{ id = "Orion", nom = "ORION CITY", sigle = "ORI", c1 = Color3.fromRGB(244, 246, 250), c2 = Color3.fromRGB(212, 168, 70) },
	{ id = "Jade", nom = "JADE UNITED", sigle = "JAD", c1 = Color3.fromRGB(16, 158, 92), c2 = Color3.fromRGB(255, 255, 255) },
	{ id = "Volt", nom = "VOLT SPORT", sigle = "VOL", c1 = Color3.fromRGB(252, 212, 24), c2 = Color3.fromRGB(16, 28, 66) },
	{ id = "Nuit", nom = "NUIT NOIRE", sigle = "NUI", c1 = Color3.fromRGB(34, 26, 58), c2 = Color3.fromRGB(196, 84, 255) },
}

Config.Gains = { But = 60, Passe = 35, Arret = 25, Recup = 8, Victoire = 120, Nul = 60, Defaite = 40 }
-- Points forts à améliorer : +effet par niveau
Config.Talents = {
	{ id = "Vitesse", nom = "VITESSE", quoi = "Tu cours plus vite", effet = 0.012 },
	{ id = "Tir", nom = "TIR", quoi = "Tirs plus forts et plus précis", effet = 0.03 },
	{ id = "Passe", nom = "PASSE", quoi = "Passes plus précises", effet = 0.05 },
	{ id = "Dribble", nom = "DRIBBLE", quoi = "On te prend moins la balle", effet = 0.04 },
	{ id = "Defense", nom = "DÉFENSE", quoi = "Tacles et arrêts plus sûrs", effet = 0.03 },
	{ id = "Endurance", nom = "ENDURANCE", quoi = "Tu sprintes plus longtemps", effet = 0.08 },
}
Config.NiveauMax = 10
function Config.prixTalent(niveau)
	return 80 + niveau * 70
end
function Config.note(joueur)
	local somme = 0
	for _, t in Config.Talents do
		somme += joueur:GetAttribute("T" .. t.id) or 0
	end
	return 60 + math.floor(somme * 39 / (Config.NiveauMax * #Config.Talents) + 0.5)
end
function Config.talent(joueur, id)
	for _, t in Config.Talents do
		if t.id == id then
			return (joueur and joueur:GetAttribute("T" .. id) or 0) * t.effet
		end
	end
	return 0
end

local rgb = Color3.fromRGB
Config.Rayons = {
	{ id = "Effet", nom = "TIRS", articles = {
		{ id = "Blanc", nom = "Classique", prix = 0, c = { rgb(255, 255, 255), rgb(200, 220, 255) } },
		{ id = "Feu", nom = "Boulet de feu", prix = 400, c = { rgb(255, 230, 120), rgb(255, 90, 20) } },
		{ id = "Glace", nom = "Tir glacé", prix = 400, c = { rgb(230, 252, 255), rgb(70, 190, 255) } },
		{ id = "Foudre", nom = "Foudre", prix = 900, c = { rgb(255, 255, 210), rgb(150, 90, 255) } },
		{ id = "Or", nom = "Pied d'or", prix = 1800, c = { rgb(255, 246, 190), rgb(255, 176, 30) } },
	} },
	{ id = "Joie", nom = "CÉLÉBRATIONS", articles = {
		{ id = "Bras", nom = "Les bras au ciel", prix = 0 },
		{ id = "Genoux", nom = "Glissade à genoux", prix = 300 },
		{ id = "Avion", nom = "L'avion", prix = 300 },
		{ id = "Salto", nom = "Salto arrière", prix = 800 },
		{ id = "Roi", nom = "Le roi", prix = 1500 },
	} },
	{ id = "Crampons", nom = "CRAMPONS", articles = {
		{ id = "Noir", nom = "Noir cuir", prix = 0, c = { rgb(24, 24, 28), rgb(24, 24, 28) } },
		{ id = "Rouge", nom = "Rouge vif", prix = 200, c = { rgb(230, 30, 50), rgb(230, 30, 50) } },
		{ id = "Neon", nom = "Vert électrique", prix = 350, c = { rgb(170, 255, 40), rgb(170, 255, 40) } },
		{ id = "Dore", nom = "Dorés", prix = 1200, c = { rgb(255, 200, 70), rgb(255, 200, 70) } },
	} },
}
function Config.article(rayon, id)
	for _, r in Config.Rayons do
		if r.id == rayon then
			for _, a in r.articles do
				if a.id == id then
					return a
				end
			end
			return r.articles[1]
		end
	end
	return nil
end
return Config
