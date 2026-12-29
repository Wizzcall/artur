-- Le corps de la Veilleuse. Utilisé par le serveur (dans la maison) et par le client (screamer).
-- Avant = -Z. L'origine est à 4,5 studs du sol.
local Monstre = {}

Monstre.Hauteur = 4.5

local PEAU = Color3.fromRGB(142, 142, 130) -- chair de noyée
local PEAU_SOMBRE = Color3.fromRGB(74, 68, 62)
local OS = Color3.fromRGB(168, 160, 138)
local LINCEUL = Color3.fromRGB(38, 34, 34)
local LINCEUL_CLAIR = Color3.fromRGB(66, 58, 54)
local NOIR = Color3.fromRGB(6, 5, 6)
local SANG = Color3.fromRGB(74, 8, 8)
local DENT = Color3.fromRGB(176, 160, 116)

function Monstre.construire()
	local modele = Instance.new("Model")
	modele.Name = "Veilleuse"
	local alea = Random.new(7)

	local function forme(parent, nom, taille, decalage, couleur, rond, materiau)
		local p = Instance.new("Part")
		p.Name = nom
		p.Size = taille
		p.Color = couleur
		p.Material = materiau or Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if rond then
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
		end
		if parent then
			p.Massless = true
			p.CFrame = parent.CFrame * decalage
			local w = Instance.new("Weld")
			w.Name = "Joint"
			w.Part0 = parent
			w.Part1 = p
			w.C0 = decalage
			w.Parent = p
		end
		p.Parent = modele
		return p
	end
	local function a(x, y, z)
		return CFrame.new(x, y, z)
	end
	local function rot(x, y, z)
		return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
	end

	local TISSU, VIDE = Enum.Material.Fabric, Enum.Material.Neon -- le néon noir reste noir même éclairé : trous sans fond
	local corps = forme(nil, "Corps", Vector3.new(0.9, 1, 0.8), nil, PEAU_SOMBRE, true)
	corps.CFrame = CFrame.new(0, 0, 0)
	modele.PrimaryPart = corps

	-- Torse décharné, voûté : cage thoracique, clavicules, colonne qui perce la peau
	forme(corps, "Buste", Vector3.new(1.35, 2.5, 0.95), a(0, 1.35, -0.2) * rot(-16, 0, 0), PEAU, true)
	forme(corps, "Ventre", Vector3.new(0.85, 1.8, 0.6), a(0, 0.1, 0.02), PEAU_SOMBRE, true)
	forme(corps, "Bassin", Vector3.new(1.35, 0.9, 0.85), a(0, -0.75, 0.05), PEAU, true)
	for i = 0, 5 do
		for _, x in { -1, 1 } do
			forme(corps, "Cote", Vector3.new(0.82 - i * 0.05, 0.13, 0.2), a((0.33 - i * 0.01) * x, 2 - i * 0.27, -0.78 + i * 0.085) * rot(0, 28 * x, -16 * x), OS, true)
			forme(corps, "Creux", Vector3.new(0.7 - i * 0.05, 0.1, 0.16), a((0.33 - i * 0.01) * x, 1.87 - i * 0.27, -0.74 + i * 0.085) * rot(0, 28 * x, -16 * x), NOIR, true)
		end
	end
	for _, x in { -1, 1 } do
		forme(corps, "Clavicule", Vector3.new(0.95, 0.15, 0.17), a(0.48 * x, 2.36, -0.66) * rot(0, 14 * x, 15 * x), OS, true)
		forme(corps, "Epaule", Vector3.new(0.55, 0.55, 0.55), a(1 * x, 2.2, -0.3), PEAU, true)
	end
	for i = 0, 8 do
		forme(corps, "Vertebre", Vector3.new(0.17, 0.2, 0.42), a(0, 2.5 - i * 0.36, 0.22 + math.sin(i / 8 * math.pi) * 0.12) * rot(-20, 0, 0), OS, true)
	end

	-- Linceul trempé : longues bandes déchirées qui traînent
	forme(corps, "Jupe", Vector3.new(1.55, 4.8, 1.25), a(0, -2.5, 0.1), LINCEUL, true, TISSU)
	for i = 1, 30 do
		local angle = i / 30 * 2 * math.pi
		local long = alea:NextNumber(2, 3.9)
		forme(corps, "Lambeau", Vector3.new(alea:NextNumber(0.2, 0.42), long, 0.06),
			CFrame.Angles(0, angle, 0) * a(0, -0.6 - long / 2, 0.64 + (i % 2) * 0.08) * rot(alea:NextNumber(-12, -3), 0, alea:NextNumber(-6, 6)),
			if i % 4 == 0 then LINCEUL_CLAIR else LINCEUL, false, TISSU)
	end
	for i = 1, 12 do -- écharpe en travers du torse
		local k = i / 12
		forme(corps, "Lambeau", Vector3.new(0.3, alea:NextNumber(0.7, 1.7), 0.05), a(0.85 - k * 1.6, 2.15 - k * 1.5, -0.86 + k * 0.28) * rot(-6, 0, -30 + alea:NextNumber(-14, 14)), LINCEUL, false, TISSU)
	end

	-- Cou étiré, tendons saillants
	forme(corps, "Cou", Vector3.new(0.42, 2, 0.42), a(0, 2.95, -0.72) * rot(-28, 0, 0), PEAU, true)
	for _, x in { -1, 1 } do
		forme(corps, "Tendon", Vector3.new(0.09, 1.7, 0.1), a(0.15 * x, 2.85, -0.9) * rot(-28, 0, -7 * x), PEAU_SOMBRE, true)
	end

	-- Tête : crâne étroit, joues aspirées
	local tete = forme(corps, "Tete", Vector3.new(1.28, 1.7, 1.45), a(0, 4.1, -1.2) * rot(0, 0, 11), PEAU, true)
	forme(tete, "Museau", Vector3.new(0.86, 1.25, 0.95), a(0, -0.5, -0.22), PEAU, true)
	forme(tete, "Nez", Vector3.new(0.11, 0.36, 0.2), a(0, -0.04, -0.67) * rot(12, 0, 0), PEAU, true)
	for _, x in { -1, 1 } do
		-- Yeux enfoncés, inégaux : un reflet blanc minuscule au fond du trou
		local g = if x < 0 then 1 else 0.82
		forme(tete, "Cerne", Vector3.new(0.5, 0.42, 0.3), a(0.28 * x, 0.08, -0.55) * rot(0, 0, 16 * x), PEAU_SOMBRE, true)
		forme(tete, "Orbite", Vector3.new(0.4 * g, 0.31 * g, 0.3), a(0.27 * x, 0.08, -0.6) * rot(0, 0, 18 * x), NOIR, true, VIDE)
		forme(tete, "Pupille", Vector3.new(0.05, 0.05, 0.04), a(0.245 * x, 0.06, -0.75), Color3.fromRGB(255, 244, 220), true, VIDE)
		forme(tete, "Arcade", Vector3.new(0.46, 0.13, 0.26), a(0.27 * x, 0.27, -0.6) * rot(8, -22 * x, 20 * x), PEAU, true)
		forme(tete, "Ride", Vector3.new(0.3, 0.025, 0.05), a(0.16 * x, 0.42, -0.69) * rot(0, -10 * x, 14 * x), PEAU_SOMBRE, true)
		forme(tete, "Pommette", Vector3.new(0.36, 0.16, 0.34), a(0.4 * x, -0.2, -0.46) * rot(0, 0, 28 * x), PEAU, true)
		forme(tete, "Joue", Vector3.new(0.15, 0.75, 0.42), a(0.375 * x, -0.58, -0.4) * rot(0, 0, 5 * x), PEAU_SOMBRE, true)
		forme(tete, "Narine", Vector3.new(0.06, 0.1, 0.08), a(0.05 * x, -0.2, -0.77), NOIR, true, VIDE)
		for i = 1, 3 do -- larmes de sang noir
			forme(tete, "Larme", Vector3.new(0.028, 0.4 + i * 0.13, 0.05), a((0.15 + i * 0.075) * x, -0.24 - i * 0.05, -0.7 + i * 0.045) * rot(-4, 0, 3 * x), SANG, true)
		end
		for i = 1, 4 do -- veines noires des tempes
			forme(tete, "Veine", Vector3.new(0.02, 0.34, 0.03), a((0.3 + i * 0.065) * x, 0.42 + (i % 2) * 0.12, -0.6 + i * 0.055) * rot(-20, 0, (18 * i - 40) * x), PEAU_SOMBRE, true)
		end
	end

	-- La gueule : une plaie verticale, trop longue, garnie d'aiguilles
	forme(tete, "Plaie", Vector3.new(0.7, 1.1, 0.3), a(0, -0.74, -0.52), SANG, true)
	local bouche = forme(tete, "Bouche", Vector3.new(0.54, 0.82, 0.3), a(0, -0.74, -0.58), NOIR, true, VIDE)
	for i = -5, 5 do
		local c = math.abs(i) / 5
		forme(tete, "DentHaut", Vector3.new(0.045, alea:NextNumber(0.2, 0.42) * (1 - c * 0.35), 0.05), a(i * 0.044, -0.46 - c * c * 0.16, -0.73 + c * 0.07) * rot(6, 0, i * 1.5 + alea:NextNumber(-6, 6)), DENT, true)
	end
	for i = 1, 6 do -- chairs étirées en travers de la bouche
		forme(tete, "Fil", Vector3.new(0.022, alea:NextNumber(0.5, 0.8), 0.03), a(-0.21 + i * 0.06, -0.76, -0.735 + math.abs(i - 3.5) * 0.02) * rot(0, 0, alea:NextNumber(-12, 12)), SANG, true)
	end
	local machoire = forme(tete, "Machoire", Vector3.new(0.6, 0.34, 0.6), a(0, -1.2, -0.38), PEAU, true)
	for i = -5, 5 do
		local c = math.abs(i) / 5
		forme(machoire, "DentBas", Vector3.new(0.042, alea:NextNumber(0.2, 0.4) * (1 - c * 0.35), 0.05), a(i * 0.042, 0.2 + c * c * 0.1, -0.33 + c * 0.07) * rot(-6, 0, -i * 1.5 + alea:NextNumber(-6, 6)), DENT, true)
	end
	for i = 1, 5 do -- filets qui coulent du menton
		forme(machoire, "Bave", Vector3.new(0.03, alea:NextNumber(0.35, 0.95), 0.04), a(-0.2 + i * 0.068, -0.32, -0.25), SANG, true)
	end

	-- Cheveux trempés, rares sur le crâne, un rideau devant la moitié du visage
	forme(tete, "Crane", Vector3.new(1.36, 1.3, 1.46), a(0, 0.42, 0.1), NOIR, true, TISSU)
	for i = 1, 60 do
		local angle = math.rad(-112 + (i - 1) / 59 * 224) + alea:NextNumber(-0.05, 0.05)
		local long = alea:NextNumber(2, 4.4)
		forme(tete, "Meche", Vector3.new(alea:NextNumber(0.05, 0.13), long, 0.07),
			CFrame.Angles(0, angle, 0) * a(0, 0.6 - long / 2, if i % 2 == 0 then 0.7 else 0.6) * rot(alea:NextNumber(-2, 4), 0, alea:NextNumber(-4, 4)), NOIR, true, TISSU)
	end
	for i = 1, 11 do
		local x = 0.2 + (i - 1) / 10 * 0.42
		forme(tete, "Meche", Vector3.new(alea:NextNumber(0.03, 0.055), alea:NextNumber(1.6, 2.7), 0.04), a(x, -0.42, -0.83 + x * x * 0.75) * rot(-3, 0, alea:NextNumber(-3, 5)), NOIR, true, TISSU)
	end
	for i = 1, 6 do
		local x = -0.62 + i * 0.05
		forme(tete, "Meche", Vector3.new(0.035, alea:NextNumber(1.6, 2.4), 0.04), a(x, -0.4, -0.83 + x * x * 0.75) * rot(-3, 0, alea:NextNumber(-5, 2)), NOIR, true, TISSU)
	end

	-- Quatre bras démesurés : la deuxième paire sort du dos
	local function membre(suffixe, x, ep)
		local bras = forme(corps, "Bras" .. suffixe, Vector3.new(0.34 * ep, 3.3, 0.34 * ep), a(1.05 * x, 0.6, -0.2), PEAU, true)
		forme(bras, "Muscle", Vector3.new(0.14 * ep, 2.4, 0.4 * ep), a(0.03 * x, 0.2, 0), PEAU_SOMBRE, true)
		forme(bras, "Coude", Vector3.new(0.36 * ep, 0.42, 0.4 * ep), a(0, -1.5, 0.02), OS, true)
		local avant = forme(bras, "AvantBras" .. suffixe, Vector3.new(0.27 * ep, 3.5, 0.27 * ep), a(0, -2.9, -0.2), PEAU, true)
		local main = forme(avant, "Main" .. suffixe, Vector3.new(0.4 * ep, 0.66, 0.18), a(0, -1.8, 0), PEAU_SOMBRE, true)
		for i = -1.5, 1.5 do
			local doigt = forme(main, "Doigt", Vector3.new(0.085, 0.9, 0.085), a(i * 0.12 * ep, -0.66, -0.06) * rot(16, 0, i * 8), PEAU, true)
			local bout = forme(doigt, "Doigt", Vector3.new(0.07, 0.8, 0.07), a(0, -0.7, -0.13) * rot(24, 0, -i * 4), PEAU_SOMBRE, true)
			forme(bout, "Griffe", Vector3.new(0.065, 0.62, 0.065), a(0, -0.58, -0.07) * rot(16, 0, 0), NOIR, true)
		end
	end
	for nom, x in { G = -1, D = 1 } do
		membre(nom, x, 1)
		membre(nom .. "2", x, 0.78)
	end
	Monstre.poser(modele, 0, "Immobile")
	return modele, corps
end

-- Positions de repos des articulations animées
-- Décalage du corps quand elle se penche contre une armoire : visage à hauteur du joueur
Monstre.Penchee = CFrame.new(0, -2.4, 0) * CFrame.Angles(-0.25, 0, 0)

function Monstre.poser(modele, t: number, mode: string)
	local function joint(nom, cf)
		local p = modele:FindFirstChild(nom)
		local w = p and p:FindFirstChild("Joint")
		if w then
			w.C0 = cf
		end
	end
	local chasse = mode == "Poursuite"
	local rythme = if chasse then 9 else 2.6
	local s = math.sin(t * rythme)
	-- Spasmes : la tête claque d'un côté puis se fige
	local tic = if math.sin(t * 1.7) > 0.9 then math.sin(t * 60) * 0.3 elseif math.sin(t * 0.63) > 0.55 then 0.42 else 0
	local ecoute = mode == "Ecoute" -- penchée contre l'armoire, elle tend l'oreille
	if ecoute then
		joint("Tete", CFrame.new(0, 3.75, -1.5) * CFrame.Angles(-0.2, tic * 0.3, 0.45 + math.sin(t * 0.8) * 0.3))
	else
		joint("Tete", CFrame.new(0, 4.1, -1.2) * CFrame.Angles(0, tic * 0.5, 0.19 + tic * 0.9 + math.sin(t * 0.9) * 0.06))
	end
	-- La mâchoire respire ; elle s'ouvre en grand pendant la chasse
	local ouvre = if chasse then 0.55 + math.sin(t * 13) * 0.12 else 0.06 + math.max(0, math.sin(t * 1.4)) * 0.14
	joint("Machoire", CFrame.new(0, -1.2 - 0.45 * ouvre, -0.38) * CFrame.Angles(-0.2 * ouvre, 0, 0))
	joint("Bouche", CFrame.new(0, -0.74 - 0.2 * ouvre, -0.58))
	for nom, x in { G = -1, D = 1 } do
		local leve = if chasse then 1.35 + s * 0.22 * x elseif ecoute then 0.2 + math.sin(t * 1.3) * 0.05 * x elseif mode == "Immobile" then 0.03 else s * 0.16 * x
		joint("Bras" .. nom, CFrame.new(1.05 * x, 2.15, -0.25) * CFrame.Angles(leve, 0, 0.1 * x) * CFrame.new(0, -1.5, 0))
		local plie = if chasse then 0.35 - s * 0.2 * x else 0.16
		joint("AvantBras" .. nom, CFrame.new(0, -1.45, 0) * CFrame.Angles(plie, 0, 0) * CFrame.new(0, -1.55, 0))
		-- Bras du dos : repliés comme des pattes, ils se déploient en chasse
		local v = math.sin(t * rythme * 1.3 + x) * (if chasse then 0.22 else 0.07)
		local ecarte = if chasse then 1.5 elseif ecoute then 0.5 else 0.95
		joint("Bras" .. nom .. "2", CFrame.new(0.55 * x, 2.1, 0.2) * CFrame.Angles(0.25 + v, 0, (ecarte + v) * x) * CFrame.new(0, -1.5, 0))
		joint("AvantBras" .. nom .. "2", CFrame.new(0, -1.45, 0) * CFrame.Angles(0.5 - v, 0, -(ecarte + 0.35) * x) * CFrame.new(0, -1.55, 0))
	end
end

return Monstre
