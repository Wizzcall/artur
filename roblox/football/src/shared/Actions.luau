-- Tous les gestes que l'on peut demander avec un bouton. Le serveur et le téléphone lisent la même liste.
local Actions = {}

-- v : puissance ; sigma : imprécision ; courbe : effet vers l'extérieur ; y : hauteur imposée (0 à 1) ;
-- charge : secondes pour remplir la jauge ; force : part tout de suite, sans jauge ; recharge : secondes avant de le refaire
Actions.Tirs = {
	Normal = { mot = "TIR", v = 1, sigma = 1, charge = 1, geste = "Tir" },
	Puissant = { mot = "POWER SHOT", v = 1.3, sigma = 1.15, charge = 1.3, recharge = 6, geste = "Puissant" },
	Enroule = { mot = "ENROULÉ", v = 0.84, sigma = 0.7, courbe = 0.95, charge = 0.9, geste = "Enroule" },
	Trivela = { mot = "TRIVELA", v = 0.96, sigma = 0.95, courbe = -0.95, charge = 0.95, geste = "Trivela" },
	Rasant = { mot = "RASANT", v = 1.02, sigma = 0.72, y = 0.02, charge = 0.9, geste = "Tir" },
	Pique = { mot = "PIQUÉ", v = 1, sigma = 0.9, lob = true, charge = 0.7, geste = "Pique" },
	RabonaTir = { mot = "RABONA", v = 0.86, sigma = 1.15, courbe = 0.4, charge = 1, geste = "RabonaTir" },
	Pointu = { mot = "POINTU", v = 1.1, sigma = 1.1, charge = 1, force = 0.62, geste = "Pointu" },
	-- sans contrôler, sur une balle libre
	Volee = { mot = "VOLÉE", v = 0.95, sigma = 1, charge = 0.8, geste = "Tir", libre = true },
	Tete = { mot = "TÊTE", v = 0.72, sigma = 0.8, charge = 0.6, geste = "Tete", libre = true, bas = 3 },
	Ciseau = { mot = "RETOURNÉ", v = 1.05, sigma = 1.2, charge = 0.8, geste = "Ciseau", libre = true, bas = 2.2 },
}
-- haut : balle en l'air ; devant : en avance sur la course ; loin : cherche le coéquipier le plus avancé
Actions.Passes = {
	Sol = { mot = "PASSE", geste = "Passe" },
	Appuyee = { mot = "APPUYÉE", v = 1.32, geste = "Passe" },
	Profondeur = { mot = "PROFONDEUR", devant = 24, geste = "Passe" },
	Centre = { mot = "CENTRE", haut = true, geste = "Passe" },
	Ouverture = { mot = "OUVERTURE", haut = true, loin = true, devant = 12, geste = "Tir" },
	Talonnade = { mot = "TALONNADE", arriere = true, v = 0.9, geste = "Talonnade" },
	RabonaPasse = { mot = "RABONA", haut = true, sigma = 1.4, geste = "RabonaTir" },
	UneDeux = { mot = "UNE-DEUX", retour = true, v = 1.1, geste = "Passe" },
}
Actions.Defenses = {
	Tacle = { mot = "TACLE", recharge = 0.9 },
	Glissade = { mot = "GLISSADE", recharge = 2.4 },
	Epaule = { mot = "ÉPAULE", recharge = 1.6, rayon = 5.4, chance = 0.55 },
	Interception = { mot = "INTERCEPTER", recharge = 1.8, duree = 0.5, rayon = 6.2, v = 27 },
	Contre = { mot = "CONTRE", recharge = 1.8, duree = 0.7, rayon = 5.6 },
	Contenir = { mot = "CONTENIR", chance = 0.16, v = 10.5 },
	Renfort = { mot = "RENFORT", recharge = 5, duree = 4 },
	Degager = { mot = "DÉGAGER", recharge = 0.6 },
	-- gardien
	Plongeon = { mot = "PLONGEON", recharge = 1.5 },
	PlongeonG = { mot = "PLONGE GAUCHE", recharge = 1.5 },
	PlongeonD = { mot = "PLONGE DROITE", recharge = 1.5 },
	Detente = { mot = "DÉTENTE", recharge = 1.5 },
	Boxer = { mot = "BOXER", recharge = 1.4, duree = 0.7, rayon = 6 },
	Sortie = { mot = "SORTIE", recharge = 2, duree = 0.7, rayon = 5.6, v = 27 },
	Parade = { mot = "PARADE PIED", recharge = 1.3, duree = 0.6, rayon = 5.6 },
	-- sans la balle
	Appel = { mot = "APPEL", recharge = 2 },
	AppelLoin = { mot = "LANCE-MOI", recharge = 2.5 },
}
-- L'ordre des boutons, du plus utilisé au plus rare
Actions.Grilles = {
	TIR = { "Normal", "Puissant", "Enroule", "Trivela", "Rasant", "Pique", "RabonaTir", "Pointu" },
	PASSE = { "Sol", "Profondeur", "Centre", "Appuyee", "UneDeux", "Talonnade", "Ouverture", "RabonaPasse" },
	DEFENSE = { "Tacle", "Glissade", "Epaule", "Interception", "Contre", "Contenir", "Renfort", "Degager" },
	GARDIEN = { "PlongeonD", "PlongeonG", "Detente", "Boxer", "Sortie", "Parade" },
	REPRISE = { "Volee", "Tete", "Ciseau" },
	APPEL = { "Appel", "AppelLoin" },
}
return Actions
