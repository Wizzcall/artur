-- Les huit stades. Chacun reprend une grande famille d'architecture ; noms et dessins sont inventés.
-- étage : r = recul du premier rang, y = hauteur, n = rangs, dr / dy = profondeur / montée d'un rang, mur = hauteur du balcon devant
local rgb = Color3.fromRGB
local B, N = rgb(238, 241, 246), rgb(24, 28, 40)
local BAS = { r = 0.4, y = 4.6, n = 14, dr = 3.1, dy = 1.75, mur = 4.6 }
local Stades = {}
Stades.Liste = {
	{ id = "Nova", nom = "NOVA ARENA", quoi = "Grandes arches blanches", heure = "Jour", tonte = "Bandes", rayon = 14, coin = 1,
		siege = rgb(70, 96, 150), beton = rgb(150, 158, 172), balcon = rgb(34, 42, 62), ruban = rgb(24, 150, 214),
		etages = { BAS, { r = 43.5, y = 35, n = 15, dr = 3.3, dy = 2.6, mur = 7 } }, toit = "Arches", haut = 92, fondY = 84 },
	{ id = "Parc", nom = "ARÈNE DES PRINCES", quoi = "Anneau de béton, toit fermé, de nuit", heure = "Nuit", tonte = "Damier", rayon = 30, coin = 4,
		siege = rgb(28, 44, 92), siege2 = rgb(176, 26, 44), beton = rgb(176, 172, 166), balcon = rgb(18, 26, 54), ruban = rgb(230, 40, 60),
		etages = { BAS, { r = 38, y = 34, n = 14, dr = 3.2, dy = 2.45, mur = 9, loges = true } }, toit = "Nervures", ecran = { 64, 34 }, haut = 80, fondY = 78 },
	{ id = "Mur", nom = "LE GRAND MUR", quoi = "Une tribune géante derrière le but", heure = "Nuit", tonte = "Bandes", rayon = 14, coin = 1,
		siege = rgb(236, 196, 20), siege2 = rgb(30, 30, 32), beton = rgb(96, 98, 104), balcon = rgb(22, 22, 24), ruban = rgb(255, 214, 0),
		etages = { BAS, { r = 43, y = 33, n = 13, dr = 3.1, dy = 2.6, mur = 6 } },
		sud = { { r = 0.4, y = 4.6, n = 29, dr = 2.75, dy = 2.12, mur = 4.6 } }, toit = "Mats", accent = rgb(255, 208, 0), ecran = { 66, 36 }, haut = 84, fondY = 74 },
	{ id = "Tours", nom = "LES ONZE TOURS", quoi = "Tours rondes et poutres rouges", heure = "Soir", tonte = "Diagonales", rayon = 14, coin = 1,
		siege = rgb(188, 40, 44), siege2 = rgb(36, 74, 160), beton = rgb(196, 190, 180), balcon = rgb(176, 170, 160), ruban = rgb(255, 176, 60),
		etages = { BAS, { r = 40, y = 34, n = 8, dr = 3.1, dy = 2.3, mur = 8 }, { r = 60, y = 61, n = 9, dr = 3.1, dy = 2.8, mur = 9 } }, toit = "Poutres", accent = rgb(196, 34, 30), ecran = { 80, 38 }, haut = 98, fondY = 90 },
	{ id = "Campo", nom = "CAMPO GRANDE", quoi = "Cuvette géante à ciel ouvert", heure = "Jour", tonte = "Damier", rayon = 30, coin = 3,
		siege = rgb(38, 66, 150), siege2 = rgb(158, 24, 62), beton = rgb(204, 198, 186), balcon = rgb(212, 206, 194), ruban = rgb(246, 196, 40),
		etages = { BAS, { r = 42, y = 30, n = 9, dr = 3.3, dy = 2.1, mur = 6 }, { r = 73, y = 54, n = 12, dr = 3.4, dy = 2.7, mur = 6 } }, toit = "Tribune", haut = 104, fondY = 88 },
	{ id = "Anglais", nom = "OLD ROAD", quoi = "Quatre tribunes collées au terrain", heure = "Gris", tonte = "Bandes", rayon = 14, coin = 0,
		siege = rgb(178, 24, 34), beton = rgb(150, 82, 62), balcon = rgb(140, 20, 28), ruban = rgb(240, 240, 240),
		etages = { { r = 0.4, y = 3.6, n = 13, dr = 2.9, dy = 1.55, mur = 3.6 } }, grande = { { r = 0.4, y = 3.6, n = 13, dr = 2.9, dy = 1.55, mur = 3.6 }, { r = 35, y = 30, n = 11, dr = 3, dy = 2.3, mur = 6 } },
		toit = "Pignons", pylones = true, ville = "Briques", fondY = 24 },
	{ id = "Faubourg", nom = "STADE DU FAUBOURG", quoi = "Petit stade populaire au milieu des immeubles", heure = "Soir", tonte = "Bandes", rayon = 14, coin = 0,
		siege = rgb(24, 120, 66), siege2 = rgb(236, 238, 236), beton = rgb(168, 164, 158), balcon = rgb(20, 104, 58), ruban = rgb(236, 238, 236),
		etages = { { r = 0.4, y = 3.2, n = 8, dr = 2.9, dy = 1.5, mur = 3.2 } }, grande = { { r = 0.4, y = 4, n = 16, dr = 2.9, dy = 1.75, mur = 4 } },
		toit = "Simple", pylones = true, ville = "Immeubles", fondY = 16 },
	{ id = "Bulle", nom = "LA BULLE", quoi = "Coussins lumineux, trois anneaux", heure = "Nuit", tonte = "Cercles", rayon = 30, coin = 3,
		siege = rgb(150, 154, 164), beton = rgb(120, 126, 138), balcon = rgb(40, 44, 54), ruban = rgb(236, 30, 50),
		etages = { BAS, { r = 41, y = 32, n = 7, dr = 3.2, dy = 2.2, mur = 6 }, { r = 60, y = 54, n = 10, dr = 3.2, dy = 2.75, mur = 6 } }, toit = "Coussins", accent = rgb(255, 60, 70), ecran = { 80, 36 }, haut = 92, fondY = 82 },
}
Stades.parId = {}
for _, s in Stades.Liste do
	Stades.parId[s.id] = s
end
-- Chaque club a son type de stade ; à défaut, un des styles de son championnat
local CLUBS = { FR1PAR = "Parc", FR1LYO = "Bulle", FR1MAR = "Nova", FR1LEN = "Anglais", FR2SOR = "Faubourg", FR2STE = "Anglais", FR2BOR = "Nova", ALLMUR = "Bulle", ALLDOR = "Mur", ALLBEF = "Faubourg", ALLHBR = "Faubourg", ITAMIR = "Tours", ITAMIB = "Tours", ESPBAR = "Campo", ESPMBL = "Campo", ESPBIL = "Nova", ANGMCI = "Bulle", ANGLNO = "Nova", ANGLBC = "Nova", EURICA = "Mur", EURILI = "Bulle" }
local LIGUES = { FR1 = { "Nova", "Parc" }, FR2 = { "Faubourg", "Anglais" }, ANG = { "Anglais" }, ESP = { "Campo", "Nova" }, ITA = { "Tours", "Campo" }, ALL = { "Mur", "Bulle" }, EUR = { "Nova", "Mur", "Campo" }, MON = { "Campo", "Tours", "Nova" } }
function Stades.duClub(id)
	local l = LIGUES[string.sub(id, 1, 3)]
	local s = CLUBS[id] or (l and l[string.byte(id, 6) % #l + 1])
	return s or "Nova"
end
-- Le stade du club qui reçoit ; jamais deux fois de suite le même
function Stades.prochain(chezNous, visiteur, avant)
	for _, id in { Stades.duClub(chezNous), Stades.duClub(visiteur) } do
		if id ~= avant then
			return id
		end
	end
	for i, s in Stades.Liste do
		if s.id == avant then
			return Stades.Liste[i % #Stades.Liste + 1].id
		end
	end
	return "Nova"
end
return Stades
