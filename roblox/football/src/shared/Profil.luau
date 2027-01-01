-- Le joueur de chacun : poste, club de cœur, maillot, chaussettes, corpulence. Chaque choix donne et retire des points.
-- Le serveur et les téléphones lisent le même tableau ; `points` est vu par toutes les formules du match (Config.talent).
local Profil = {}
Profil.Stats = {
	{ id = "Vitesse", nom = "VITESSE", court = "VITESSE" },
	{ id = "Acceleration", nom = "ACCÉLÉRATION", court = "ACCÉL." },
	{ id = "Detente", nom = "DÉTENTE", court = "DÉTENTE" },
	{ id = "Tir", nom = "FRAPPE", court = "FRAPPE" },
	{ id = "Passe", nom = "PASSE", court = "PASSE" },
	{ id = "Dribble", nom = "DRIBBLE", court = "DRIBBLE" },
	{ id = "Defense", nom = "DÉFENSE", court = "DÉFENSE" },
	{ id = "Endurance", nom = "ENDURANCE", court = "ENDUR." },
}
-- places : numéros dans Config.Postes, du préféré au moins bon
Profil.Postes = {
	{ id = "Gardien", nom = "GARDIEN", icone = "Gant", places = { 1 }, pts = { Detente = 4, Defense = 3, Passe = 1, Vitesse = -2 } },
	{ id = "Defenseur", nom = "DÉFENSEUR", icone = "Tacle", places = { 4, 3 }, pts = { Defense = 4, Detente = 2, Endurance = 1, Dribble = -1 } },
	{ id = "Lateral", nom = "LATÉRAL", icone = "Sprint", places = { 5, 2 }, pts = { Endurance = 3, Vitesse = 2, Defense = 2, Tir = -1 } },
	{ id = "Milieu", nom = "MILIEU", icone = "Passe", places = { 8, 7, 6 }, pts = { Passe = 4, Endurance = 2, Dribble = 1, Detente = -1 } },
	{ id = "Ailier", nom = "AILIER", icone = "Dribble", places = { 10, 9 }, pts = { Dribble = 3, Acceleration = 3, Vitesse = 2, Defense = -2 } },
	{ id = "Buteur", nom = "BUTEUR", icone = "Tir", places = { 11 }, pts = { Tir = 4, Acceleration = 2, Detente = 1, Defense = -1 } },
}
-- haut, large : le corps en 3D, par rapport au modèle
Profil.Corps = {
	{ id = "Vif", nom = "PETIT ET VIF", taille = 168, poids = 62, haut = 0.95, large = 0.96, pts = { Acceleration = 3, Dribble = 2, Vitesse = 1, Detente = -1, Tir = -2, Defense = -3 } },
	{ id = "Athletique", nom = "ATHLÉTIQUE", taille = 178, poids = 74, haut = 1, large = 1, pts = {} },
	{ id = "Elance", nom = "ÉLANCÉ", taille = 184, poids = 73, haut = 1.035, large = 0.94, pts = { Vitesse = 2, Detente = 2, Acceleration = -1, Tir = -1, Defense = -2 } },
	{ id = "Costaud", nom = "COSTAUD", taille = 181, poids = 88, haut = 1.01, large = 1.08, pts = { Tir = 3, Defense = 3, Dribble = -2, Acceleration = -3, Vitesse = -1 } },
	{ id = "Geant", nom = "GÉANT", taille = 195, poids = 92, haut = 1.085, large = 1.02, pts = { Detente = 4, Defense = 2, Tir = 1, Vitesse = -1, Acceleration = -3, Dribble = -3 } },
}
Profil.Maillots = {
	{ id = "Rentre", nom = "RENTRÉ", quoi = "Serré au corps, mais il tient chaud", pts = { Vitesse = 1, Endurance = -1 } },
	{ id = "Sorti", nom = "SORTI", quoi = "Il laisse passer l'air, mais il flotte", pts = { Endurance = 1, Vitesse = -1 } },
}
Profil.Chaussettes = {
	{ id = "Basses", nom = "BASSES", quoi = "Mollets libres, tibias exposés", pts = { Acceleration = 2, Defense = -2 } },
	{ id = "Moyennes", nom = "MOYENNES", quoi = "L'équilibre", pts = {} },
	{ id = "Hautes", nom = "HAUTES", quoi = "Tibias protégés, jambes serrées", pts = { Defense = 2, Acceleration = -2 } },
}
Profil.Coeur = { Tir = 1, Endurance = 1 } -- quand on joue pour son club préféré
Profil.Ordre = { "Poste", "Corps", "Maillot", "Chaussettes" }
local RAYONS = { Poste = Profil.Postes, Corps = Profil.Corps, Maillot = Profil.Maillots, Chaussettes = Profil.Chaussettes }
Profil.parId = {}
for r, l in RAYONS do
	Profil.parId[r] = {}
	for _, x in l do
		Profil.parId[r][x.id] = x
	end
end
Profil.Defaut = { Poste = "Buteur", Corps = "Athletique", Maillot = "Sorti", Chaussettes = "Moyennes", Club = "" }
Profil.Visages = 8 -- autant que Corps.Tetes
-- Rangé en une ligne : « Poste,Corps,Maillot,Chaussettes,Club,Visage »
function Profil.ecrire(p)
	local s = table.concat({ p.Poste, p.Corps, p.Maillot, p.Chaussettes, p.Club or "" }, ",")
	return if p.Visage then s .. "," .. p.Visage else s
end
local memoire = {}
function Profil.lire(s) -- nil si rien n'a encore été choisi
	if type(s) ~= "string" or s == "" then
		return nil
	end
	if memoire[s] == nil then
		local l, p = string.split(s, ","), {}
		for i, r in Profil.Ordre do
			p[r] = if Profil.parId[r][l[i] or ""] then l[i] else Profil.Defaut[r]
		end
		p.Club = l[5] or ""
		local v = tonumber(l[6] or "")
		p.Visage = if v and v % 1 == 0 and v >= 0 and v < Profil.Visages then v else nil -- pas choisi : un visage au hasard, toujours le même
		memoire[s] = p
	end
	return memoire[s]
end
-- Un choix venu d'un téléphone : chaque mot doit être connu
function Profil.valide(p)
	if type(p) ~= "table" then
		return false
	end
	for _, r in Profil.Ordre do
		if type(p[r]) ~= "string" or not Profil.parId[r][p[r]] then
			return false
		end
	end
	local v = p.Visage
	if v ~= nil and not (type(v) == "number" and v % 1 == 0 and v >= 0 and v < Profil.Visages) then
		return false
	end
	return type(p.Club) == "string"
end
-- Points d'un profil pour une qualité ; `club` : le club pour lequel il joue
function Profil.somme(p, stat, club)
	local n = 0
	for _, r in Profil.Ordre do
		local x = Profil.parId[r][p[r] or ""]
		n += x and x.pts[stat] or 0
	end
	if club and club ~= "" and p.Club == club then
		n += Profil.Coeur[stat] or 0
	end
	return n
end
function Profil.points(joueur, stat)
	local p = joueur and Profil.lire(joueur:GetAttribute("Profil"))
	return if p then Profil.somme(p, stat, joueur:GetAttribute("Club")) else 0
end
-- Ce que valent les points là où il n'y a pas de talent : démarrage et détente
function Profil.elan(joueur)
	return math.clamp(1 + Profil.points(joueur, "Acceleration") * 0.1, 0.45, 2)
end
function Profil.saut(joueur)
	return math.clamp(1 + Profil.points(joueur, "Detente") * 0.045, 0.7, 1.45)
end
-- Ce que le corps doit porter : lu par Corps.vetir et les mannequins
function Profil.tenue(p, t)
	local c = Profil.parId.Corps[p.Corps]
	t.haut, t.large, t.maillot, t.chaussettes = c.haut, c.large, p.Maillot, p.Chaussettes
	t.tete = p.Visage or t.tete
	return t
end
-- Les robots aussi ont chacun leur corps : un géant dans les buts, des défenseurs solides, des ailiers vifs
local GABARITS = { { "Geant", "Elance" }, { "Athletique", "Vif" }, { "Costaud", "Geant" }, { "Geant", "Costaud" }, { "Athletique", "Elance" }, { "Costaud", "Athletique" }, { "Athletique", "Vif" }, { "Vif", "Elance" }, { "Vif", "Athletique" }, { "Elance", "Vif" }, { "Elance", "Costaud" } }
function Profil.robot(id, poste)
	local n = id * 7 + id // 11 * 3
	return { Corps = GABARITS[poste][id // 12 + 1], Maillot = if n % 3 == 0 then "Rentre" else "Sorti", Chaussettes = ({ "Hautes", "Moyennes", "Hautes", "Basses", "Moyennes" })[n % 5 + 1] }
end
return Profil
