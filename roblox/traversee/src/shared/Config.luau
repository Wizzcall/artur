-- Tous les réglages du jeu. Unités : studs et secondes.
local Config = {}
Config.Traversees = 3
Config.Vote = 12 -- choix de la carte par les joueurs
Config.Attente = 4 -- le temps de découvrir la carte élue
Config.Decompte = 5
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

Config.Gains = { Traversee = 10, Victoire = 50, Capture = 15, VictoireChasseur = 20 }
Config.Trainees = {
	{ id = "Lune", prix = 100, couleurs = { Color3.fromRGB(190, 210, 255), Color3.fromRGB(80, 110, 220) } },
	{ id = "Carotte", prix = 200, couleurs = { Color3.fromRGB(255, 150, 40), Color3.fromRGB(80, 190, 70) } },
	{ id = "Fraise", prix = 350, couleurs = { Color3.fromRGB(255, 40, 30), Color3.fromRGB(90, 0, 0) } },
	{ id = "Toxique", prix = 600, couleurs = { Color3.fromRGB(150, 255, 60), Color3.fromRGB(20, 120, 60) } },
	{ id = "Or", prix = 1200, couleurs = { Color3.fromRGB(255, 226, 120), Color3.fromRGB(214, 140, 20) } },
	{ id = "Arc", prix = 2500, couleurs = { Color3.fromRGB(255, 80, 120), Color3.fromRGB(255, 220, 80), Color3.fromRGB(80, 200, 255), Color3.fromRGB(190, 100, 255) } },
}
Config.Lieux = { "Plage", "Banquise", "Canyon", "Bonbons", "Volcan", "Toits" }
Config.Vignettes = { -- cartes à voter : emoji et couleurs du dégradé
	Plage = { "🏝️", Color3.fromRGB(60, 200, 255), Color3.fromRGB(255, 206, 100) },
	Banquise = { "🧊", Color3.fromRGB(190, 236, 255), Color3.fromRGB(40, 130, 240) },
	Canyon = { "🌵", Color3.fromRGB(255, 196, 90), Color3.fromRGB(226, 92, 44) },
	Bonbons = { "🍭", Color3.fromRGB(255, 160, 210), Color3.fromRGB(160, 100, 255) },
	Volcan = { "🌋", Color3.fromRGB(255, 140, 40), Color3.fromRGB(110, 40, 90) },
	Toits = { "🏙️", Color3.fromRGB(120, 200, 255), Color3.fromRGB(60, 80, 170) },
}
-- Musiques APM et bruitages Pro Sound Effects / Roblox, libres dans Roblox
Config.Sons = {
	Attente = 1839595507, Course = 1839886691, Sifflet = 9118113825, Touche = 9117261163, Elan = 15674975792,
	Clic = 15675028888, Oiseaux = 9118752861, Victoire = 1836473422, Foule = 9112766176,
}
return Config
