-- Le corps de la Veilleuse. Utilisé par le serveur (dans la maison) et par le client (screamer).
-- Avant = -Z. L'origine est à 4,5 studs du sol.
local Monstre = {}

Monstre.Hauteur = 4.5

local PEAU = Color3.fromRGB(180, 178, 168)
local PEAU_SOMBRE = Color3.fromRGB(116, 108, 102)
local ROBE = Color3.fromRGB(118, 112, 100)
local ROBE_SOMBRE = Color3.fromRGB(74, 66, 58)
local NOIR = Color3.fromRGB(6, 5, 6)
local DENT = Color3.fromRGB(205, 190, 140)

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

	local corps = forme(nil, "Corps", Vector3.new(1, 1, 1), nil, ROBE, true, Enum.Material.Fabric)
	corps.CFrame = CFrame.new(0, 0, 0)
	modele.PrimaryPart = corps

	-- Chemise de nuit
	forme(corps, "Buste", Vector3.new(2, 3.4, 1.35), a(0, 0.9, -0.1) * rot(-14, 0, 0), ROBE, true, Enum.Material.Fabric)
	forme(corps, "Bassin", Vector3.new(1.9, 2.6, 1.5), a(0, -0.8, 0.1), ROBE, true, Enum.Material.Fabric)
	forme(corps, "Jupe", Vector3.new(2.5, 5.4, 2.2), a(0, -2.2, 0.1), ROBE, true, Enum.Material.Fabric)
	for i = 1, 16 do
		local angle = i / 16 * 2 * math.pi
		local long = alea:NextNumber(2.2, 3.3)
		forme(corps, "Lambeau", Vector3.new(0.55, long, 0.08),
			CFrame.Angles(0, angle, 0) * a(0, -2.1 - long / 2 + 0.6, 1.08) * rot(alea:NextNumber(-7, 3), 0, alea:NextNumber(-8, 8)),
			if i % 3 == 0 then ROBE_SOMBRE else ROBE, false, Enum.Material.Fabric)
	end
	for i = 0, 3 do
		for _, x in { -1, 1 } do
			forme(corps, "Cote", Vector3.new(0.75, 0.1, 0.12), a(0.38 * x, 1.7 - i * 0.32, -0.95 + i * 0.09) * rot(0, 22 * x, -12 * x), PEAU_SOMBRE, true)
		end
	end

	-- Cou trop long, cassé vers l'avant
	forme(corps, "Cou", Vector3.new(0.5, 2, 0.5), a(0, 2.9, -0.75) * rot(-28, 0, 0), PEAU, true)
	local tete = forme(corps, "Tete", Vector3.new(1.45, 2, 1.5), a(0, 4.1, -1.2) * rot(0, 0, 11), PEAU, true)
	forme(tete, "Joues", Vector3.new(1.05, 1.5, 1.1), a(0, -0.55, -0.2), PEAU, true)
	-- Le néon noir reste parfaitement noir, même éclairé : les trous du visage paraissent sans fond
	local VIDE = Enum.Material.Neon
	for _, x in { -1, 1 } do
		forme(tete, "Pommette", Vector3.new(0.4, 0.2, 0.36), a(0.4 * x, -0.2, -0.46) * rot(0, 0, 20 * x), PEAU, true)
		forme(tete, "Cerne", Vector3.new(0.62, 0.72, 0.3), a(0.3 * x, 0.12, -0.575), PEAU_SOMBRE, true)
		forme(tete, "Orbite", Vector3.new(0.47, 0.58, 0.3), a(0.3 * x, 0.13, -0.615) * rot(0, 0, 10 * x), NOIR, true, VIDE)
		forme(tete, "Pupille", Vector3.new(0.075, 0.075, 0.05), a(0.27 * x, 0.1, -0.775), Color3.new(1, 1, 1), true, VIDE)
		for i, d in { { 0.2, 0.42, -0.655 }, { 0.29, 0.62, -0.6 }, { 0.38, 0.34, -0.53 } } do -- larmes noires
			forme(tete, "Larme", Vector3.new(0.035, d[2], 0.05), a(d[1] * x, -0.12 - d[2] / 2, d[3]) * rot(if i == 2 then 3 else 0, 0, 3 * x), NOIR, true)
		end
		forme(tete, "Narine", Vector3.new(0.075, 0.15, 0.08), a(0.055 * x, -0.24, -0.72), NOIR, true, VIDE)
		forme(tete, "Ride", Vector3.new(0.04, 0.5, 0.05), a(0.33 * x, -0.62, -0.62) * rot(0, 0, 14 * x), PEAU_SOMBRE, true)
	end

	-- La bouche : gorge fixe, mâchoire mobile (elle se décroche pendant le screamer)
	local bouche = forme(tete, "Bouche", Vector3.new(0.62, 0.62, 0.3), a(0, -0.72, -0.62), NOIR, true, VIDE)
	for i = -3, 3 do
		forme(tete, "DentHaut", Vector3.new(0.065, 0.2 - math.abs(i) * 0.02, 0.05), a(i * 0.075, -0.52 - math.abs(i) * 0.022, -0.77 + math.abs(i) * 0.014) * rot(0, 0, alea:NextNumber(-9, 9)), DENT, false)
	end
	local machoire = forme(tete, "Machoire", Vector3.new(0.72, 0.36, 0.62), a(0, -1.08, -0.42), PEAU, true)
	for i = -3, 3 do
		forme(machoire, "DentBas", Vector3.new(0.06, 0.17, 0.05), a(i * 0.072, 0.17 + math.abs(i) * 0.015, -0.37 + math.abs(i) * 0.014) * rot(0, 0, alea:NextNumber(-11, 11)), DENT, false)
	end
	bouche:SetAttribute("Repos", bouche.Size)

	-- Cheveux longs et poisseux
	forme(tete, "Crane", Vector3.new(1.62, 1.5, 1.62), a(0, 0.5, 0.17), NOIR, true, Enum.Material.Fabric)
	for i = 1, 74 do -- fines mèches sur deux couches, tout autour sauf le visage
		local angle = math.rad(-124 + (i - 1) / 73 * 248) + alea:NextNumber(-0.03, 0.03)
		local long = alea:NextNumber(1.9, 4.2)
		local rayon = if i % 2 == 0 then 0.78 else 0.68
		forme(tete, "Meche", Vector3.new(alea:NextNumber(0.07, 0.15), long, 0.08),
			CFrame.Angles(0, angle, 0) * a(0, 0.62 - long / 2, rayon) * rot(alea:NextNumber(-2, 5), 0, alea:NextNumber(-5, 5)), NOIR, true, Enum.Material.Fabric)
	end
	for i, x in { -0.6, -0.5, -0.42, -0.31, 0.36, 0.45, 0.57, 0.62 } do -- mèches collées sur le visage
		forme(tete, "Meche", Vector3.new(0.045, alea:NextNumber(1.7, 2.6), 0.05), a(x, -0.35, -0.74 + math.abs(x) * 0.34) * rot(-5, 0, x * 9 + (i % 3) * 2 - 2), NOIR, true, Enum.Material.Fabric)
	end

	-- Bras démesurés : épaule -> coude -> main
	for nom, x in { G = -1, D = 1 } do
		local bras = forme(corps, "Bras" .. nom, Vector3.new(0.4, 3.3, 0.4), a(1.1 * x, 0.6, -0.2), PEAU, true)
		local avant = forme(bras, "AvantBras" .. nom, Vector3.new(0.3, 3.5, 0.3), a(0, -2.9, -0.2), PEAU, true)
		forme(bras, "Coude", Vector3.new(0.34, 0.4, 0.34), a(0, -1.5, 0), PEAU_SOMBRE, true)
		local main = forme(avant, "Main" .. nom, Vector3.new(0.42, 0.62, 0.2), a(0, -1.85, 0), PEAU_SOMBRE, true)
		for i = -1.5, 1.5 do
			local doigt = forme(main, "Doigt", Vector3.new(0.09, 1.1, 0.09), a(i * 0.13, -0.72, -0.06) * rot(14, 0, i * 7), PEAU_SOMBRE, true)
			forme(doigt, "Griffe", Vector3.new(0.08, 0.6, 0.08), a(0, -0.62, -0.08) * rot(20, 0, 0), NOIR, true)
		end
	end
	return modele, corps
end

-- Positions de repos des articulations animées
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
	local tic = if math.sin(t * 1.7) > 0.93 then math.sin(t * 60) * 0.25 else 0 -- spasmes de la tête
	joint("Tete", CFrame.new(0, 4.1, -1.2) * CFrame.Angles(0, tic, 0.19 + tic * 0.6 + math.sin(t * 0.9) * 0.06))
	for nom, x in { G = -1, D = 1 } do
		local leve = if chasse then 1.35 + s * 0.22 * x elseif mode == "Immobile" then 0.03 else s * 0.16 * x
		joint("Bras" .. nom, CFrame.new(1.1 * x, 2.05, -0.2) * CFrame.Angles(leve, 0, 0.1 * x) * CFrame.new(0, -1.5, 0))
		local plie = if chasse then 0.35 - s * 0.2 * x else 0.16
		joint("AvantBras" .. nom, CFrame.new(0, -1.45, 0) * CFrame.Angles(plie, 0, 0) * CFrame.new(0, -1.55, 0))
	end
end

return Monstre
