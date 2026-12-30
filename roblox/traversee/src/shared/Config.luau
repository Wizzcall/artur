-- Tous les réglages du jeu. Unités : studs et secondes.
local Config = {}
Config.Traversees = 3
Config.Vote = 12 -- choix de la carte par les joueurs
Config.Attente = 4 -- le temps de découvrir la carte élue
Config.Decompte = 4
Config.Decision = 9 -- pour choisir héros ou poulet
Config.DureeHeros = 25
Config.PoidsJoueur = 3 -- un vrai joueur a plus de chances qu'un robot d'être choisi
Config.Duree = { 45, 45, 50 }
Config.Resultats = 8
Config.Participants = 10 -- complété par des robots
Config.Tirage = 3.6 -- suspense avant de savoir qui attrape

-- Le champ : les coureurs vont d'un camp à l'autre le long de Z
Config.DemiLargeur = 60
Config.DemiLongueur = 120 -- au-delà : camp, à l'abri
Config.ProfondeurCamp = 26

-- Course : on prend de l'élan, on le perd dans les virages serrés
Config.Vitesse = {
	Coureur = { depart = 13, max = 25, elan = 2.4, esquive = 62, duree = 0.2, recharge = 2.6 },
	Chasseur = { depart = 13, max = 26, elan = 2.8, esquive = 66, duree = 0.26, recharge = 4 },
}
Config.Portee = 4.6 -- distance à laquelle on se fait attraper
Config.Etourdi = 2.5 -- un nouvel attrapeur reste immobile le temps que les autres s'éloignent

Config.Gains = { Heros = 30, Traversee = 10, Victoire = 50, Capture = 15, VictoireChasseur = 20 }
Config.Trainees = {
	{ id = "Lune", rarete = 1, prix = 100, couleurs = { Color3.fromRGB(190, 210, 255), Color3.fromRGB(80, 110, 220) } },
	{ id = "Carotte", rarete = 1, prix = 200, couleurs = { Color3.fromRGB(255, 150, 40), Color3.fromRGB(80, 190, 70) } },
	{ id = "Fraise", rarete = 2, prix = 350, couleurs = { Color3.fromRGB(255, 40, 30), Color3.fromRGB(90, 0, 0) } },
	{ id = "Toxique", rarete = 2, prix = 600, couleurs = { Color3.fromRGB(150, 255, 60), Color3.fromRGB(20, 120, 60) } },
	{ id = "Or", rarete = 3, prix = 1200, couleurs = { Color3.fromRGB(255, 226, 120), Color3.fromRGB(214, 140, 20) } },
	{ id = "Arc", rarete = 4, prix = 2500, couleurs = { Color3.fromRGB(255, 80, 120), Color3.fromRGB(255, 220, 80), Color3.fromRGB(80, 200, 255), Color3.fromRGB(190, 100, 255) } },
}
-- Accessoires créés par Roblox (numéros du catalogue) ; `place` : emplacement sur le personnage
local DOS, TETE, VISAGE = "BackAccessory", "HatAccessory", "FaceAccessory"
Config.Rayons = {
	{ cle = "Katanas", attribut = "Arme", articles = {
		{ id = "KatanaNoir", rarete = 1, prix = 150, image = 4247287310, place = DOS },
		{ id = "KatanaRouge", rarete = 1, prix = 300, image = 6703972957, place = DOS },
		{ id = "SabreNeige", rarete = 2, prix = 500, image = 4464990363, place = DOS },
		{ id = "Jumelles", rarete = 2, prix = 800, image = 833771729, place = DOS },
		{ id = "LameAstrale", rarete = 3, prix = 1800, image = 118478951959343, place = DOS },
		{ id = "KatanaFlammes", rarete = 4, prix = 3500, image = 4790788200, place = DOS },
	} },
	{ cle = "Ailes", attribut = "Ailes", articles = {
		{ id = "AilesEmeraude", rarete = 1, prix = 350, image = 1033116801, place = DOS },
		{ id = "AilesEau", rarete = 2, prix = 700, image = 1320950054, place = DOS },
		{ id = "AilesOr", rarete = 2, prix = 900, image = 968192196, place = DOS },
		{ id = "AilesDragon", rarete = 3, prix = 1700, image = 107758660402174, place = DOS },
		{ id = "AilesMinuit", rarete = 3, prix = 2027, image = 133475251347339, place = DOS },
		{ id = "AilesGivre", rarete = 4, prix = 4000, image = 73974892231117, place = DOS },
	} },
	{ cle = "Chapeaux", attribut = "Chapeau", articles = {
		{ id = "CasqueChat", rarete = 1, prix = 200, image = 244159564, place = TETE },
		{ id = "HautDeForme", rarete = 1, prix = 300, image = 163538941, place = TETE },
		{ id = "Samourai", rarete = 2, prix = 600, image = 8569514, place = TETE },
		{ id = "Kitsune", rarete = 2, prix = 850, image = 3756446030, place = VISAGE },
		{ id = "CouronneFeu", rarete = 3, prix = 1600, image = 169285139, place = TETE },
		{ id = "Couronne2027", rarete = 4, prix = 3000, image = 98274162219743, place = TETE },
	} },
	{ cle = "Trainees", attribut = "Trainee", articles = Config.Trainees },
}
Config.Deguisements = {
	Heros = { { image = 501959589, place = DOS }, { image = 13844618, place = VISAGE } },
	Poulet = { { image = 121390996, place = TETE } },
}
Config.Lieux = { "GrandePlace", "Port", "Disco", "Ballons", "Toits", "Gateau" }
Config.Vignettes = { -- cartes à voter : couleurs du ciel derrière la maquette
	GrandePlace = { Color3.fromRGB(40, 50, 130), Color3.fromRGB(240, 150, 90) },
	Port = { Color3.fromRGB(20, 30, 100), Color3.fromRGB(70, 130, 255) },
	Disco = { Color3.fromRGB(60, 30, 140), Color3.fromRGB(240, 60, 150) },
	Ballons = { Color3.fromRGB(150, 110, 230), Color3.fromRGB(255, 170, 200) },
	Toits = { Color3.fromRGB(30, 30, 90), Color3.fromRGB(130, 80, 200) },
	Gateau = { Color3.fromRGB(100, 50, 160), Color3.fromRGB(255, 120, 170) },
}
-- Musiques APM et bruitages Pro Sound Effects / Roblox, libres dans Roblox
Config.Sons = {
	Attente = 1844837042, Course = 1835908376, Trompette = 9117240797, Feu = 9114447104, Minuit = 9044909356, Heros = 1836860398, Tambour = 1840444182, Sifflet = 9118113825, Touche = 6586979979, Elan = 15674975792,
	Clic = 15675028888, Victoire = 1836473422, Foule = 9112766176,
}
return Config
