-- Plan de la maison : pièces rectangulaires reliées par des passages.
-- Sert à construire les portes ET à guider le monstre (y compris dans les escaliers).
local Plan = {}

local function pente(z, zHaut, zBas, yHaut, yBas)
	local t = math.clamp((zHaut - z) / (zHaut - zBas), 0, 1)
	return yHaut + (yBas - yHaut) * t
end

-- { x0, x1, z0, z1, y } ; `sol` pour les escaliers
Plan.Zones = {
	Entree = { -8, 8, 0, 24, 0 },
	Salon = { -32, -8, 0, 24, 0 },
	Cuisine = { 8, 32, 0, 24, 0 },
	Couloir = { -32, 32, -8, 0, 0 },
	Bibliotheque = { -32, -8, -28, -8, 0 },
	Escalier = { -8, 0, -28, -8, 0, sol = function(z) return pente(z, -9, -23, 0, 13) end },
	Debarras = { 0, 8, -28, -8, 0 },
	Buanderie = { 8, 24, -28, -8, 0 },
	RampeCave = { 24, 32, -28, -8, 0, sol = function(z) return pente(z, -12, -25, 0, -13) end },
	Cave = { -16, 24, -28, 0, -13 },
	Palier = { -32, 32, -8, 0, 13 },
	Galerie = { 0, 8, -28, -8, 13 },
	ChambreMamie = { -32, -8, -28, -8, 13 },
	ChambreEmma = { 8, 32, -28, -8, 13 },
	MaChambre = { -32, -8, 0, 24, 13 },
	SalleDeBain = { 8, 32, 0, 24, 13 },
	Bureau = { -8, 8, 0, 24, 13 },
	-- De l'autre côté du coin : le monde imaginaire d'Emma
	EnversCouloir = { -452, -348, -6, 6, 0 },
	PapierNO = { -456, -406, 100, 150, 0 },
	PapierNE = { -406, -356, 100, 150, 0 },
	PapierSO = { -456, -406, 150, 200, 0 },
	PapierSE = { -406, -356, 150, 200, 0 },
	Veillee = { -424, -376, -130, -94, 0 },
}

-- axe : direction du mur traversé. porte : vrai s'il y a un battant.
Plan.Passages = {
	{ id = "EntreeCouloir", a = "Entree", b = "Couloir", x = 0, z = 0, y = 0, axe = "x" },
	{ id = "EntreeSalon", a = "Entree", b = "Salon", x = -8, z = 12, y = 0, axe = "z", porte = true, retourne = true },
	{ id = "EntreeCuisine", a = "Entree", b = "Cuisine", x = 8, z = 12, y = 0, axe = "z", porte = true },
	{ id = "SalonCouloir", a = "Salon", b = "Couloir", x = -20, z = 0, y = 0, axe = "x", porte = true },
	{ id = "CuisineCouloir", a = "Cuisine", b = "Couloir", x = 20, z = 0, y = 0, axe = "x", porte = true },
	{ id = "Bibliotheque", a = "Couloir", b = "Bibliotheque", x = -20, z = -8, y = 0, axe = "x", porte = true },
	{ id = "BasEscalier", a = "Couloir", b = "Escalier", x = -4, z = -8, y = 0, axe = "x" },
	{ id = "Debarras", a = "Couloir", b = "Debarras", x = 4, z = -8, y = 0, axe = "x", porte = true },
	{ id = "Buanderie", a = "Couloir", b = "Buanderie", x = 16, z = -8, y = 0, axe = "x", porte = true },
	{ id = "Cave", a = "Buanderie", b = "RampeCave", x = 24, z = -10.5, y = 0, axe = "z", porte = true, largeur = 4, angle = 86 },
	{ id = "BasCave", a = "RampeCave", b = "Cave", x = 24, z = -26.2, y = -13, axe = "z" },
	{ id = "HautEscalier", a = "Escalier", b = "Galerie", x = 0, z = -25.5, y = 13, axe = "z", libre = true },
	{ id = "GaleriePalier", a = "Galerie", b = "Palier", x = 4, z = -8, y = 13, axe = "x" },
	{ id = "Mamie", a = "Palier", b = "ChambreMamie", x = -20, z = -8, y = 13, axe = "x", porte = true },
	{ id = "Emma", a = "Palier", b = "ChambreEmma", x = 20, z = -8, y = 13, axe = "x", porte = true },
	{ id = "MaChambre", a = "Palier", b = "MaChambre", x = -20, z = 0, y = 13, axe = "x", porte = true },
	{ id = "SalleDeBain", a = "Palier", b = "SalleDeBain", x = 20, z = 0, y = 13, axe = "x", porte = true },
	{ id = "Bureau", a = "Palier", b = "Bureau", x = 0, z = 0, y = 13, axe = "x", porte = true },
	{ id = "PapierN", a = "PapierNO", b = "PapierNE", x = -406, z = 125, y = 0, axe = "z", libre = true },
	{ id = "PapierS", a = "PapierSO", b = "PapierSE", x = -406, z = 175, y = 0, axe = "z", libre = true },
	{ id = "PapierO", a = "PapierNO", b = "PapierSO", x = -431, z = 150, y = 0, axe = "x", libre = true },
	{ id = "PapierE", a = "PapierNE", b = "PapierSE", x = -381, z = 150, y = 0, axe = "x", libre = true },
}

function Plan.sol(zone: string, z: number): number
	local d = Plan.Zones[zone] :: any
	return if d.sol then d.sol(z) else d[5]
end

function Plan.centre(zone: string): Vector3
	local d = Plan.Zones[zone] :: any
	local z = (d[3] + d[4]) / 2
	return Vector3.new((d[1] + d[2]) / 2, Plan.sol(zone, z), z)
end

-- Dans quelle pièce se trouve ce point ? `pieds` : hauteur des pieds.
function Plan.zoneDe(x: number, pieds: number, z: number): string?
	local meilleur, ecart = nil, 7
	for nom, d in Plan.Zones :: any do
		if x >= d[1] and x <= d[2] and z >= d[3] and z <= d[4] then
			local e = math.abs(Plan.sol(nom, z) - pieds)
			if e < ecart then
				meilleur, ecart = nom, e
			end
		end
	end
	return meilleur
end

-- Prochain passage à emprunter pour aller de `depart` à `arrivee`. `ferme[id]` = verrouillé.
function Plan.prochain(depart: string, arrivee: string, ferme: { [string]: boolean })
	if depart == arrivee then
		return nil
	end
	local file, tete, vu = { arrivee }, 1, { [arrivee] = true }
	while file[tete] do
		local zone = file[tete]
		tete += 1
		for _, p in Plan.Passages do
			local autre = if p.a == zone then p.b elseif p.b == zone then p.a else nil
			if autre and not vu[autre] and not ferme[p.id] then
				if autre == depart then
					return p, zone
				end
				vu[autre] = true
				table.insert(file, autre)
			end
		end
	end
	return nil
end

return Plan
