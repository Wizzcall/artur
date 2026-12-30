-- Tous les réglages du jeu. Unités : studs et secondes.
local Config = {}
Config.Traversees = 3
Config.Attente = 15 -- entre deux manches
Config.Decompte = 5
Config.Duree = { 45, 45, 50 }
Config.Resultats = 8
Config.Participants = 10 -- complété par des robots
Config.CoureursParLapin = 7

-- Le champ : les coureurs vont d'un camp à l'autre le long de Z
Config.DemiLargeur = 60
Config.DemiLongueur = 120 -- au-delà : camp, à l'abri
Config.ProfondeurCamp = 26

-- Course : on prend de l'élan, on le perd dans les virages serrés
Config.Vitesse = {
	Coureur = { depart = 13, max = 25, elan = 2.4, esquive = 62, duree = 0.2, recharge = 2.6 },
	Lapin = { depart = 13, max = 26, elan = 2.8, esquive = 66, duree = 0.26, recharge = 4 },
}
Config.Portee = 4.6 -- distance à laquelle un lapin attrape
Config.Etourdi = 2.5 -- un nouveau lapin reste immobile le temps que les autres s'éloignent

Config.Gains = { Traversee = 10, Victoire = 50, Capture = 15, VictoireLapin = 20 }
Config.Trainees = {
	{ id = "Lune", prix = 100, couleurs = { Color3.fromRGB(190, 210, 255), Color3.fromRGB(80, 110, 220) } },
	{ id = "Carotte", prix = 200, couleurs = { Color3.fromRGB(255, 150, 40), Color3.fromRGB(80, 190, 70) } },
	{ id = "Sang", prix = 350, couleurs = { Color3.fromRGB(255, 40, 30), Color3.fromRGB(90, 0, 0) } },
	{ id = "Toxique", prix = 600, couleurs = { Color3.fromRGB(150, 255, 60), Color3.fromRGB(20, 120, 60) } },
	{ id = "Or", prix = 1200, couleurs = { Color3.fromRGB(255, 226, 120), Color3.fromRGB(214, 140, 20) } },
	{ id = "Arc", prix = 2500, couleurs = { Color3.fromRGB(255, 80, 120), Color3.fromRGB(255, 220, 80), Color3.fromRGB(80, 200, 255), Color3.fromRGB(190, 100, 255) } },
}
-- À chaque traversée, la nuit se referme
Config.Ambiances = {
	{ FogEnd = 420, FogStart = 40, Brightness = 2, OutdoorAmbient = Color3.fromRGB(62, 72, 108) },
	{ FogEnd = 105, FogStart = 10, Brightness = 1.4, OutdoorAmbient = Color3.fromRGB(54, 62, 88) },
	{ FogEnd = 78, FogStart = 6, Brightness = 0.35, OutdoorAmbient = Color3.fromRGB(26, 26, 42) },
}
Config.Sons = {
	Cri = 9114397739, Sursaut = 1845448821, Chute = 9113481839, Vent = 9113286969, Coeur = 9043365727,
	Grogne = 9113980512, Poursuite = 1837126063, Attente = 1838645732, Clic = 9120484192, Fin = 1840490743,
}
return Config
