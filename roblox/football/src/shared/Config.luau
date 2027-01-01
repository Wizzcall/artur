-- Réglages du jeu de football. Le terrain est centré en (0, 0, 0), les buts sont en Z = ± DemiLongueur.
local Profil = require(script.Parent:WaitForChild("Profil"))
local Config = {}
Config.Nom = "NOVA FOOTBALL"
-- Taille réelle : un joueur fait 5,8 studs, le terrain 105 m sur 68 m
Config.DemiLongueur, Config.DemiLargeur = 168, 108
Config.But = { demi = 12, hauteur = 8.4, fond = 8 }
Config.Surface = { demi = 60, profondeur = 50, petite = 28, petiteProf = 17, rond = 29 } -- surface de réparation
Config.Penalty = 35
Config.MiTemps = 240 -- le chrono avance en vraies secondes
Config.Prolongation = 90 -- but en or
Config.Carriere = { MiTemps = 180, ButEnOr = 420 } -- matchs de carrière plus courts ; en coupe, il faut un vainqueur
Config.Pauses = { Presentation = 7, But = 11, MiTemps = 7, Fin = 17, Rapport = 39, Remise = 1.1, Delai = 7 }

-- x : -1 à gauche, 1 à droite ; z : -1 son propre but, 1 le but adverse
Config.Postes = {
	{ id = "GB", nom = "Gardien", x = 0, z = -0.97, numero = 1 },
	{ id = "DG", nom = "Arrière gauche", x = -0.72, z = -0.58, numero = 3 },
	{ id = "DCG", nom = "Défenseur central", x = -0.25, z = -0.68, numero = 5 },
	{ id = "DCD", nom = "Défenseur central", x = 0.25, z = -0.68, numero = 4 },
	{ id = "DD", nom = "Arrière droit", x = 0.72, z = -0.58, numero = 2 },
	{ id = "MDC", nom = "Milieu défensif", x = 0, z = -0.42, numero = 6 },
	{ id = "MCG", nom = "Milieu gauche", x = -0.36, z = -0.2, numero = 8 },
	{ id = "MCD", nom = "Milieu droit", x = 0.36, z = -0.2, numero = 10 },
	{ id = "AG", nom = "Ailier gauche", x = -0.7, z = 0.08, numero = 11 },
	{ id = "AD", nom = "Ailier droit", x = 0.7, z = 0.08, numero = 7 },
	{ id = "BU", nom = "Buteur", x = 0, z = 0.2, numero = 9 },
}
Config.Joueurs = #Config.Postes
-- Les robots sur le terrain et les buteurs des autres clubs
Config.Noms = { "Diallo", "Moretti", "Vasquez", "Lindqvist", "Okafor", "Petrov", "Silvano", "Kerr", "Yamada", "Bennani", "Costa", "Novak", "Traoré", "Keller", "Almeida", "Rossi", "Jensen", "Haddad", "Mendy", "Ferro" }

Config.Vitesse = { marche = 13.5, course = 21, balle = 0.92, robot = 19.5 }
Config.Endurance = { duree = 10, retour = 11 } -- secondes de sprint, secondes pour récupérer
Config.Controle = { rayon = 3.6, hauteur = 5.4, tete = 9 }
Config.Tacle = { rayon = 5.6, recharge = 0.9, reussite = 0.72 }
Config.Glissade = { rayon = 6, duree = 0.6, vitesse = 31, sol = 0.8, recharge = 2.4 }
Config.Plongeon = { portee = 11, debout = 4.4, duree = 0.6, recharge = 1.5, vitesse = 31 }
Config.Tir = { mini = 48, maxi = 108, charge = 1 } -- secondes pour remplir la jauge

-- L'arbitre : cartons et loi de l'avantage
Config.Arbitre = { avantage = 3, exclusion = 40, jaune = 0.4, rouge = 0.05, carton = 2.6, video = 0.35 }
-- Trois défis par jour, les mêmes pour tout le monde
Config.Defis = {
	{ id = "But", nom = "Marque 3 buts", n = 3, gain = 200 },
	{ id = "Passe", nom = "Fais 2 passes décisives", n = 2, gain = 180 },
	{ id = "Recup", nom = "Récupère 10 ballons", n = 10, gain = 150 },
	{ id = "Dribble", nom = "Réussis 12 dribbles", n = 12, gain = 200 },
	{ id = "Victoire", nom = "Gagne 2 matchs", n = 2, gain = 250 },
	{ id = "Arret", nom = "Fais 4 arrêts", n = 4, gain = 180 },
	{ id = "Match", nom = "Joue 3 matchs", n = 3, gain = 150 },
}
function Config.defisDuJour(t)
	local k, l = t // 86400, {}
	for i = 0, 2 do
		table.insert(l, Config.Defis[(k * 3 + i) % #Config.Defis + 1])
	end
	return l
end
Config.Gains = { Dribble = 5, But = 60, Passe = 35, Arret = 25, Recup = 8, Victoire = 120, Nul = 60, Defaite = 40 }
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
-- La qualité affichée, de 30 à 99 : 70 pour un joueur moyen, plus ce qu'il est, ce qu'il a travaillé et ses crampons
function Config.qualite(joueur, id, pts)
	local a = Config.article("Crampons", joueur:GetAttribute("Crampons"))
	return math.clamp(70 + (pts or Profil.points(joueur, id)) * 4 + ((joueur:GetAttribute("T" .. id) or 0) + (a.bonus[id] or 0)) * 2, 30, 99)
end
function Config.talent(joueur, id)
	for _, t in Config.Talents do
		if t.id == id and joueur then
			local a = Config.article("Crampons", joueur:GetAttribute("Crampons"))
			return ((joueur:GetAttribute("T" .. id) or 0) + (a.bonus[id] or 0) + Profil.points(joueur, id) * (if id == "Vitesse" then 1.5 else 1)) * t.effet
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
		-- Ceux-là ne s'achètent pas : on les gagne en montant de niveau
		{ id = "TirEmeraude", nom = "Tir émeraude", rang = "Niveau", niveau = 5, prix = 1, c = { rgb(214, 255, 226), rgb(30, 214, 120) } },
		{ id = "TirPlasma", nom = "Plasma", rang = "Niveau", niveau = 12, prix = 1, c = { rgb(255, 224, 250), rgb(244, 70, 190) } },
		{ id = "TirSolaire", nom = "Tir solaire", rang = "Niveau", niveau = 24, prix = 1, c = { rgb(255, 255, 224), rgb(255, 214, 40) } },
		{ id = "TirCosmos", nom = "Cosmos", rang = "Niveau", niveau = 40, prix = 1, c = { rgb(206, 250, 255), rgb(120, 92, 255) } },
	} },
	{ id = "Joie", nom = "CÉLÉBRATIONS", articles = {
		{ id = "Bras", nom = "Les bras au ciel", prix = 0 },
		{ id = "Genoux", nom = "Glissade à genoux", prix = 300 },
		{ id = "Avion", nom = "L'avion", prix = 300 },
		{ id = "Salto", nom = "Salto arrière", prix = 800 },
		{ id = "Roi", nom = "Le roi", prix = 1500 },
	} },
	{ id = "Crampons", nom = "CRAMPONS", articles = {
		{ id = "Origine", nom = "ORIGINE", rang = "Base", prix = 0, bonus = {}, n = 0 },
		{ id = "Eclair", nom = "ÉCLAIR", rang = "Jour", prix = 450, bonus = { Vitesse = 1 }, n = 1 },
		{ id = "Lave", nom = "COULÉE DE LAVE", rang = "Jour", prix = 600, bonus = { Tir = 1 }, n = 2 },
		{ id = "Ocean", nom = "GRAND LARGE", rang = "Jour", prix = 400, bonus = { Endurance = 1 }, n = 3 },
		{ id = "Marbre", nom = "MARBRE BLANC", rang = "Jour", prix = 750, bonus = { Passe = 1 }, n = 4 },
		{ id = "Carbone", nom = "CARBONE", rang = "Jour", prix = 500, bonus = { Defense = 1 }, n = 5 },
		{ id = "Jungle", nom = "JUNGLE", rang = "Jour", prix = 450, bonus = { Defense = 1 }, n = 6 },
		{ id = "Rose", nom = "ROSE FLUO", rang = "Jour", prix = 550, bonus = { Dribble = 1 }, n = 7 },
		{ id = "Rayon", nom = "RAYON", rang = "Jour", prix = 400, bonus = { Passe = 1 }, n = 8 },
		{ id = "Menthe", nom = "MENTHE GLACÉE", rang = "Jour", prix = 500, bonus = { Vitesse = 1 }, n = 9 },
		{ id = "Rubis", nom = "RUBIS", rang = "Jour", prix = 650, bonus = { Tir = 1 }, n = 10 },
		{ id = "Sable", nom = "DÉSERT", rang = "Jour", prix = 400, bonus = { Endurance = 1 }, n = 11 },
		{ id = "Galaxie", nom = "GALAXIE", rang = "Semaine", prix = 2400, bonus = { Dribble = 2, Vitesse = 1 }, n = 12 },
		{ id = "Dragon", nom = "ÉCAILLES DE DRAGON", rang = "Semaine", prix = 2200, bonus = { Tir = 2, Defense = 1 }, n = 13 },
		{ id = "Chrome", nom = "CHROME LIQUIDE", rang = "Semaine", prix = 2600, bonus = { Passe = 2, Vitesse = 1 }, n = 14 },
		{ id = "Aurore", nom = "AURORE", rang = "Semaine", prix = 2500, bonus = { Vitesse = 2, Dribble = 1 }, n = 15 },
		{ id = "Phenix", nom = "PHÉNIX", rang = "Exclusif", prix = 200, bonus = { Tir = 2, Vitesse = 1 }, n = 16, passe = 0 },
		{ id = "TitanOr", nom = "TITAN D'OR", rang = "Exclusif", prix = 250, bonus = { Defense = 2, Tir = 1 }, n = 17, passe = 0 },
		{ id = "Spectre", nom = "SPECTRE", rang = "Exclusif", prix = 300, bonus = { Vitesse = 2, Dribble = 1 }, n = 18, passe = 0 },
	} },
}
-- Exclusifs : prix en Robux. `passe` = numéro du pass créé sur le site ; 0 = pas encore en vente.
-- La vitrine tourne toute seule : quatre paires par jour, deux par semaine (heure universelle).
function Config.vitrine(t)
	local jour = t // 86400
	local semaine = (jour + 3) // 7 -- change le lundi
	local r = { Jour = {}, Semaine = {}, Exclusif = {}, finJour = (jour + 1) * 86400 - t, finSemaine = (semaine * 7 + 4) * 86400 - t }
	local rangs = { Jour = {}, Semaine = {} }
	for _, a in Config.Rayons[3].articles do
		if a.rang == "Exclusif" then
			table.insert(r.Exclusif, a)
		elseif rangs[a.rang] then
			table.insert(rangs[a.rang], a)
		end
	end
	for i = 0, 3 do
		table.insert(r.Jour, rangs.Jour[(jour * 4 + i) % #rangs.Jour + 1])
	end
	for i = 0, 1 do
		table.insert(r.Semaine, rangs.Semaine[(semaine * 2 + i) % #rangs.Semaine + 1])
	end
	return r
end
function Config.enVitrine(a, t)
	local v = Config.vitrine(t)
	return table.find(v.Jour, a) ~= nil or table.find(v.Semaine, a) ~= nil
end
table.insert(Config.Rayons, { id = "Drib", nom = "DRIBBLES", articles = require(script.Parent:WaitForChild("Dribbles")).Liste })
function Config.article(rayon, id)
	rayon = string.gsub(rayon, "%d$", "") -- Drib1, Drib2, Drib3 : les trois boutons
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
