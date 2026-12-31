-- Les gestes techniques. mode : où part le joueur ; piege : chance de mettre l'adversaire dans le vent ;
-- abri : secondes sans pouvoir être taclé ; saut : la balle passe au-dessus.
local L = {
	{ id = "Roulette", court = "Roulette", nom = "Roulette", quoi = "Un tour complet, balle protégée", prix = 0, mode = "avant", v = 23, duree = 0.42, abri = 0.75, piege = 0.25, portee = 8, recharge = 1.4 },
	{ id = "Crochet", court = "Crochet", nom = "Crochet court", quoi = "Coupe net sur le côté", prix = 0, mode = "cote", v = 27, duree = 0.28, abri = 0.5, piege = 0.35, portee = 8, recharge = 1.1 },
	{ id = "Passement", court = "Passement", nom = "Passement de jambes", quoi = "Le défenseur hésite", prix = 0, mode = "avant", v = 16, duree = 0.4, abri = 0.45, piege = 0.6, portee = 11, recharge = 1.5 },
	{ id = "Rabona", court = "Rabona", nom = "Feinte de rabona", quoi = "Le pied passe derrière l'autre jambe", prix = 0, mode = "cote", v = 21, duree = 0.4, abri = 0.6, piege = 0.6, portee = 10, recharge = 1.5 },
	{ id = "ArcEnCiel", court = "Arc-en-ciel", nom = "Arc-en-ciel", quoi = "Le geste le plus fou du football", prix = 0, mode = "avant", v = 29, duree = 0.62, abri = 1, piege = 0.8, portee = 12, recharge = 2.6, saut = 10 },
	{ id = "FeinteCorps", court = "Feinte corps", nom = "Feinte de corps", quoi = "Les épaules d'un côté, la balle de l'autre", prix = 0, mode = "cote", v = 20, duree = 0.3, abri = 0.4, piege = 0.5, portee = 9, recharge = 1.1 },
	{ id = "Croqueta", court = "Contact", nom = "Double contact", quoi = "D'un pied à l'autre, très rapide", prix = 0, mode = "cote", v = 31, duree = 0.24, abri = 0.55, piege = 0.45, portee = 8, recharge = 1 },
	{ id = "Rateau", court = "Râteau", nom = "Râteau", quoi = "Ramène la balle en arrière", prix = 500, mode = "arriere", v = 22, duree = 0.34, abri = 0.8, piege = 0.5, portee = 9, recharge = 1.3 },
	{ id = "FeinteFrappe", court = "Feinte", nom = "Feinte de frappe", quoi = "Tout le monde croit au tir", prix = 700, mode = "cote", v = 18, duree = 0.45, abri = 0.5, piege = 0.75, portee = 15, recharge = 2 },
	{ id = "PetitPont", court = "Petit pont", nom = "Petit pont", quoi = "Entre les jambes !", prix = 0, mode = "avant", v = 30, duree = 0.36, abri = 0.7, piege = 0.6, portee = 9, recharge = 1.7 },
	{ id = "Virgule", court = "Virgule", nom = "Virgule", quoi = "Extérieur puis intérieur du pied", prix = 1100, mode = "cote", v = 33, duree = 0.3, abri = 0.6, piege = 0.6, portee = 10, recharge = 1.4 },
	{ id = "GrandPont", court = "Grand pont", nom = "Grand pont", quoi = "Pousse la balle et sprinte", prix = 1200, mode = "avant", v = 37, duree = 0.46, abri = 0.55, piege = 0.35, portee = 10, recharge = 2.2 },
	{ id = "Sombrero", court = "Sombrero", nom = "Sombrero", quoi = "La balle passe par-dessus la tête", prix = 1600, mode = "avant", v = 26, duree = 0.55, abri = 0.9, piege = 0.7, portee = 10, recharge = 2.2, saut = 8 },
	{ id = "Elastico", court = "Élastico", nom = "Élastico", quoi = "Extérieur, intérieur, en un éclair", prix = 1800, mode = "cote", v = 24, duree = 0.34, abri = 0.65, piege = 0.75, portee = 10, recharge = 1.5 },
	{ id = "Talon", court = "Talon", nom = "Talon magique", quoi = "La balle passe derrière et te suit", prix = 1300, mode = "avant", v = 27, duree = 0.4, abri = 0.7, piege = 0.55, portee = 9, recharge = 1.8 },
	{ id = "Toupie", court = "Double tour", nom = "Double roulette", quoi = "Deux tours, intouchable", prix = 2000, mode = "avant", v = 22, duree = 0.72, abri = 1.1, piege = 0.45, portee = 9, recharge = 2.3 },
}
local parId = {}
for _, d in L do
	parId[d.id] = d
end
-- Direction de départ. `regard` : devant soi ; `d` : le joystick
local function direction(g, regard, d)
	if g.mode == "arriere" then
		return -regard
	elseif g.mode == "cote" then
		local droite = Vector3.new(-regard.Z, 0, regard.X)
		local s = droite:Dot(d)
		return (droite * (if math.abs(s) < 0.15 then (if math.random() < 0.5 then -1 else 1) else math.sign(s)) + regard * 0.35).Unit
	end
	return d
end
return { Liste = L, parId = parId, direction = direction }
