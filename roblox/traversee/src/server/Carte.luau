-- Trois lieux réalistes : forêt au bord d'un lac, montagne enneigée, centre-ville.
-- Relief en Terrain Roblox, arbres, rochers et immeubles des packs officiels (assets/Modeles.rbxm).
-- La piste reste plate et identique partout : seuls le sol, les obstacles et les alentours changent.
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Lighting = game:GetService("Lighting")
local MODELES = game:GetService("ServerStorage"):WaitForChild("Modeles")
local L, P, C = Config.DemiLargeur, Config.DemiLongueur, Config.ProfondeurCamp
local rgb, M = Color3.fromRGB, Enum.Material
local Carte = { Obstacles = {}, Lieu = nil }
local alea = Random.new()
local terrain = workspace.Terrain

local monde = Instance.new("Model")
monde.Name = "Piste"
local decor, dispositions, rubans = nil, {}, {}

local function piece(props, parent)
	local p = Instance.new("Part")
	p.Anchored, p.TopSurface, p.BottomSurface = true, Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for cle, v in props do
		p[cle] = v
	end
	p.Parent = parent
	return p
end
-- Pose un modèle officiel ; `h` : hauteur voulue ; `solide` : on bute dessus
local function poser(nom, x, y, z, angle, h, parent, solide)
	local source = MODELES[nom]
	local e = if h then h / source:GetAttribute("Taille").Y else 1
	local base = CFrame.new(x, y, z) * CFrame.Angles(0, angle, 0)
	for _, p in source:GetChildren() do
		local q = p:Clone()
		local cf = p.CFrame
		if e ~= 1 then
			q.Size = p.Size * e
			cf = CFrame.new(cf.Position * e) * (cf - cf.Position)
		end
		q.CFrame = base * cf
		q.CanCollide = solide or false
		q.Parent = parent
	end
	return e
end
local function tour()
	return alea:NextNumber(0, math.pi * 2)
end
local function choix(liste)
	return liste[math.floor(alea:NextNumber(0, #liste - 0.001)) + 1]
end

------------------------------------------------ ce qui ne change jamais
piece({ Name = "Sol", Size = Vector3.new(2 * L + 60, 4, 2 * (P + C) + 60), CFrame = CFrame.new(0, -2.3, 0), Transparency = 1 }, monde) -- filet de sécurité pendant un changement de carte
for _, s in { -1, 1 } do
	piece({ Name = "Limite", Size = Vector3.new(2, 80, 2 * (P + C)), CFrame = CFrame.new((L + 1) * s, 40, 0), Transparency = 1 }, monde)
	piece({ Name = "Limite", Size = Vector3.new(2 * L + 4, 80, 2), CFrame = CFrame.new(0, 40, (P + C + 1) * s), Transparency = 1 }, monde)
end
Carte.Barrieres = {}
for i, s in { -1, 1 } do
	-- Ligne à damier peinte au sol
	for c = 0, 39 do
		for rang = 0, 1 do
			piece({ Name = "Ligne", Size = Vector3.new(3, 0.1, 1.5), CFrame = CFrame.new(-L + 1.5 + c * 3, 0.1, (P + 0.75 + rang * 1.5) * s), Color = if (c + rang) % 2 == 0 then rgb(236, 236, 232) else rgb(28, 28, 30), Material = M.Concrete, CanCollide = false, CastShadow = false }, monde)
		end
	end
	-- Arche de course : deux mâts en aluminium et une banderole en toile
	for _, x in { -1, 1 } do
		piece({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(17, 0.7, 0.7), CFrame = CFrame.new(20 * x, 8.5, (P + 1.5) * s) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(170, 174, 180), Material = M.Metal }, monde)
		piece({ Size = Vector3.new(3.4, 0.7, 3.4), CFrame = CFrame.new(20 * x, 0.35, (P + 1.5) * s), Color = rgb(70, 72, 76), Material = M.Concrete }, monde)
	end
	local toile = piece({ Name = "Banderole", Size = Vector3.new(40, 4, 0.2), CFrame = CFrame.new(0, 14.6, (P + 1.5) * s), Color = if s < 0 then rgb(28, 74, 140) else rgb(196, 70, 22), Material = M.Fabric, CanCollide = false }, monde)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui")
		g.Face, g.CanvasSize = face, Vector2.new(1000, 100)
		local t = Instance.new("TextLabel")
		t.Size, t.BackgroundTransparency, t.TextScaled, t.TextColor3 = UDim2.fromScale(1, 1), 1, true, rgb(250, 250, 248)
		t.Font, t.Text = Enum.Font.FredokaOne, "PASSE LA LIGNE !"
		t.Parent = g
		g.Parent = toile
	end
	-- Ruban de départ : visible et infranchissable jusqu'au signal
	Carte.Barrieres[i] = piece({ Name = "Barriere", Size = Vector3.new(2 * L, 40, 1), CFrame = CFrame.new(0, 20, P * s), Transparency = 1, CanCollide = false }, monde)
	rubans[i] = piece({ Name = "Ruban", Size = Vector3.new(2 * L, 0.35, 0.05), CFrame = CFrame.new(0, 3, P * s), Color = rgb(214, 40, 36), Material = M.Fabric, Transparency = 1, CanCollide = false, CastShadow = false }, monde)
end
local depart = Instance.new("SpawnLocation")
depart.Anchored, depart.Neutral, depart.Size, depart.Transparency = true, true, Vector3.new(40, 0.2, 14), 1
depart.CFrame, depart.CanCollide = CFrame.new(0, 0.3, -(P + C / 2)) * CFrame.Angles(0, math.pi, 0), false
depart.Duration = 0
depart.Parent = monde

------------------------------------------------ relief
local GX, GZ, BAS, HAUT = 72, 86, -4, 34 -- demi-étendue et hauteurs, en cases de 4 studs
local function lisse(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
-- Distance à la piste : 0 dessus, puis augmente dehors
local function dehors(x, z)
	local dx, dz = math.max(math.abs(x) - L - 5, 0), math.max(math.abs(z) - P - C - 5, 0)
	return math.sqrt(dx * dx + dz * dz)
end
local LIEUX = {}

local function sculpter(lieu)
	terrain:Clear()
	for matiere, couleur in lieu.couleurs do
		terrain:SetMaterialColor(matiere, couleur)
	end
	local ny = HAUT - BAS
	-- Par tranches, pour ne jamais figer le serveur
	for debut = -GZ, GZ - 1, 12 do
		local fin = math.min(debut + 12, GZ)
		local mats, pleins = {}, {}
		for ix = 1, 2 * GX do
			local colM, colP = table.create(ny), table.create(ny)
			for iy = 1, ny do
				colM[iy], colP[iy] = table.create(fin - debut, M.Air), table.create(fin - debut, 0)
			end
			for iz = 1, fin - debut do
				local x, z = (ix - GX - 0.5) * 4, (debut + iz - 0.5) * 4
				local h = lieu.hauteur(x, z)
				local matiere = lieu.matiere(x, z, h)
				for iy = 1, math.min(ny, math.floor(h / 4) - BAS + 1) do
					colM[iy][iz], colP[iy][iz] = matiere, math.clamp(h / 4 - (BAS + iy - 1), 0, 1)
				end
				if lieu.eau and h < lieu.eau then
					for iy = math.max(1, math.floor(h / 4) - BAS + 1), math.floor(lieu.eau / 4) - BAS do
						if colP[iy][iz] < 0.5 then
							colM[iy][iz], colP[iy][iz] = M.Water, 1
						end
					end
				end
			end
			mats[ix], pleins[ix] = colM, colP
		end
		terrain:WriteVoxels(Region3.new(Vector3.new(-GX * 4, BAS * 4, debut * 4), Vector3.new(GX * 4, HAUT * 4, fin * 4)), 4, mats, pleins)
		task.wait()
	end
end

------------------------------------------------ outils communs aux lieux
-- Tronc : le feuillage ne gêne ni la course ni la caméra, on ne bute que sur le bois
local function arbre(nom, x, z, h, parent, tronc)
	local y = if tronc then 0 else Carte.Lieu.hauteur(x, z)
	poser(nom, x, y - h * 0.025, z, tour(), h, parent)
	if tronc then
		piece({ Name = "Tronc", Shape = Enum.PartType.Cylinder, Size = Vector3.new(20, tronc * 2, tronc * 2), CFrame = CFrame.new(x, 10, z) * CFrame.Angles(0, 0, math.pi / 2), Transparency = 1, CastShadow = false }, parent)
	end
end
-- Sème des modèles autour de la piste ; `lieu.interdit` protège l'eau
local function semer(nombre, dMin, dMax, liste, hMin, hMax)
	local poses, essais = 0, 0
	while poses < nombre and essais < nombre * 6 do
		essais += 1
		local x, z = alea:NextNumber(-L - dMax, L + dMax), alea:NextNumber(-P - C - dMax, P + C + dMax)
		local d = dehors(x, z)
		if d >= dMin and d <= dMax then
			local h = Carte.Lieu.hauteur(x, z)
			if not Carte.Lieu.eau or h > Carte.Lieu.eau + 0.6 then
				local t = alea:NextNumber(hMin, hMax)
				poser(choix(liste), x, h - t * 0.045, z, tour(), t, decor)
				poses += 1
			end
		end
	end
end
local function cloture(couleur)
	for _, s in { -1, 1 } do
		local x = (L + 2) * s
		for z = -P - C, P + C, 9.7 do
			piece({ Size = Vector3.new(0.55, 3.9, 0.55), CFrame = CFrame.new(x, 1.6, z) * CFrame.Angles(alea:NextNumber(-0.05, 0.05), tour(), alea:NextNumber(-0.05, 0.05)), Color = couleur, Material = M.Wood }, decor)
			if z + 9 < P + C then
				for _, y in { 1.3, 2.7 } do
					piece({ Size = Vector3.new(0.22, 0.42, 10), CFrame = CFrame.new(x + 0.3 * s, y, z + 4.85) * CFrame.Angles(alea:NextNumber(-0.02, 0.02), 0, alea:NextNumber(-0.1, 0.1)), Color = couleur, Material = M.Wood, CastShadow = false }, decor)
				end
			end
		end
	end
end
local function bloc(nom, x, z, h, rayon, d)
	poser(nom, x, -h * 0.12, z, tour(), h, d.dossier, true)
	table.insert(d.obstacles, { x, z, rayon })
end
-- Tronc couché : plusieurs cercles, pour que les robots le contournent en entier
local function tronc(nom, x, z, h, demi, d)
	local a = alea:NextNumber(-0.5, 0.5)
	poser(nom, x, -h * 0.1, z, a, h, d.dossier, true)
	for k = -1, 1 do
		table.insert(d.obstacles, { x + math.cos(a) * demi * 0.7 * k, z - math.sin(a) * demi * 0.7 * k, 4 })
	end
end

------------------------------------------------ 1. la forêt et son lac
LIEUX.Foret = {
	eau = -4,
	couleurs = { [M.Grass] = rgb(92, 112, 58), [M.LeafyGrass] = rgb(84, 98, 50), [M.Ground] = rgb(104, 84, 62), [M.Rock] = rgb(112, 108, 102), [M.Mud] = rgb(82, 66, 50), [M.Sand] = rgb(166, 148, 114) },
	air = { Density = 0.33, Offset = 0.1, Color = rgb(206, 218, 224), Decay = rgb(110, 126, 128), Glare = 0.25, Haze = 1.3 },
}
function LIEUX.Foret.hauteur(x, z)
	local d = dehors(x, z)
	if d == 0 then
		return 0
	end
	local n = math.noise(x / 90, z / 90, 3.7) + 0.4 * math.noise(x / 28, z / 28, 8.1)
	local h = lisse(d / 160) * (34 + 46 * n) + lisse(d / 14) * (1.2 + 2.4 * math.noise(x / 17, z / 17, 1.3))
	-- Le lac, sur la droite
	local lac = lisse(1 - math.sqrt(((x - 150) / 78) ^ 2 + ((z + 10) / 118) ^ 2) * 0.86) * 2.6
	return h + (-13 - h) * math.clamp(lac, 0, 1) * lisse(d / 16)
end
function LIEUX.Foret.matiere(x, z, h)
	if h < -2.5 then
		return M.Sand
	elseif dehors(x, z) == 0 then
		local sentier = math.abs(x - 14 * math.sin(z / 34)) + 5 * math.noise(x / 9, z / 9, 5)
		if sentier < 7 then
			return M.Ground
		end
		return if math.noise(x / 26, z / 26, 2) > 0.12 then M.LeafyGrass else M.Grass
	end
	return if h > 44 then M.Rock elseif math.noise(x / 30, z / 30, 9) > 0.05 then M.LeafyGrass else M.Grass
end
function LIEUX.Foret.batir()
	cloture(rgb(98, 80, 62))
	semer(34, 6, 60, { "BeechwoodTree_Var03", "BroadLeafTree_Var01", "DogwoodTree_Var01", "MapleLeafTreeVar01" }, 30, 52)
	semer(26, 16, 110, { "BeechwoodTree_Var01", "BeechwoodTreeLarge_Var01" }, 60, 105)
	semer(46, 40, 170, { "RedwoodTree-Var01" }, 90, 150)
	semer(46, 3, 40, { "Fern_Var01", "FernTallVar01", "RhododendronVar01", "RhododendronVar02", "MountainLaurelBush_Var01", "BeechwoodSapling_Var01" }, 3.5, 7)
	semer(16, 13, 80, { "MediumBoulderVar01", "MediumMossBoulder01", "LargeBoulder_Var01" }, 6, 17)
	semer(30, 2, 16, { "WildFlower01", "Wildflower02", "WildFlower03", "WildFlower04" }, 1.8, 2.8)
	semer(4, 42, 90, { "FallenTreeMossyVar01" }, 9, 13)
end
function LIEUX.Foret.obstacle(x, z, t, d)
	if t < 0.3 then
		local nom = choix({ "BeechwoodTree_Var03", "BroadLeafTree_Var01", "DogwoodTree_Var01", "MapleLeafTreeVar01" })
		arbre(nom, x, z, alea:NextNumber(30, 44), d.dossier, 1.7)
		table.insert(d.obstacles, { x, z, 3 })
	elseif t < 0.5 then
		bloc("MediumMossBoulder01", x, z, alea:NextNumber(6, 8.5), 4.6, d)
	elseif t < 0.62 then
		bloc("TreeStump", x, z, alea:NextNumber(4, 5.5), 5, d)
	elseif t < 0.72 then
		tronc("FallenTree", x, z, 5.5, 9, d)
	elseif t < 0.88 then -- fougères : on passe à travers
		poser(choix({ "Fern_Var01", "RhododendronVar01", "MountainLaurelBush_Var01" }), x, -0.2, z, tour(), alea:NextNumber(3, 4.5), d.dossier)
	end
end

------------------------------------------------ 2. la montagne enneigée
LIEUX.Montagne = {
	couleurs = { [M.Snow] = rgb(232, 238, 246), [M.Rock] = rgb(98, 98, 104), [M.Glacier] = rgb(176, 208, 226), [M.Ice] = rgb(164, 200, 220), [M.Slate] = rgb(96, 98, 106) },
	air = { Density = 0.36, Offset = 0.15, Color = rgb(214, 224, 238), Decay = rgb(130, 146, 170), Glare = 0.3, Haze = 1.6 },
}
function LIEUX.Montagne.hauteur(x, z)
	local d = dehors(x, z)
	if d == 0 then
		return 0
	end
	local n = math.noise(x / 100, z / 100, 21.3)
	local crete = 1 - math.abs(math.noise(x / 60, z / 60, 14.2)) * 1.7 -- arêtes vives
	return math.min(lisse(d / 185) * (60 + 60 * n + 34 * crete) + lisse(d / 12) * (1.6 + 2 * math.noise(x / 15, z / 15, 4.4)), 132)
end
function LIEUX.Montagne.matiere(x, z, h)
	if h > 24 then -- la roche perce la neige dans les pentes
		local pente = math.abs(LIEUX.Montagne.hauteur(x + 4, z) - h) + math.abs(LIEUX.Montagne.hauteur(x, z + 4) - h)
		if pente > 4.6 + 2 * math.noise(x / 20, z / 20, 6) then
			return M.Rock
		end
	end
	return if dehors(x, z) == 0 and math.noise(x / 24, z / 24, 11.5) > 0.3 then M.Glacier else M.Snow
end
function LIEUX.Montagne.batir()
	cloture(rgb(84, 72, 62))
	semer(62, 5, 130, { "Redwood_Snowy01" }, 38, 88)
	semer(20, 14, 90, { "LargeBoulder_Var01", "LargeBoulder_Var02", "MediumBoulderVar01" }, 8, 24)
	semer(16, 3, 30, { "SmallRockGroupVar02", "SmallRockGroupVar03" }, 1.4, 2.6)
end
function LIEUX.Montagne.obstacle(x, z, t, d)
	if t < 0.3 then
		arbre("Redwood_Snowy01", x, z, alea:NextNumber(30, 46), d.dossier, 1.6)
		table.insert(d.obstacles, { x, z, 3 })
	elseif t < 0.54 then
		bloc("LargeBoulder_Var01", x, z, alea:NextNumber(9, 13), 5, d)
	elseif t < 0.68 then
		bloc("MediumBoulderVar01", x, z, alea:NextNumber(5, 6.5), 5.4, d)
	elseif t < 0.8 then
		tronc("FallenTree", x, z, 5.5, 9, d)
	end
end

------------------------------------------------ 3. le centre-ville
LIEUX.Ville = {
	couleurs = {},
	air = { Density = 0.3, Offset = 0, Color = rgb(204, 210, 218), Decay = rgb(120, 122, 130), Glare = 0.2, Haze = 1.5 },
}
function LIEUX.Ville.batir()
	-- Chaussée, trottoirs et marquages
	piece({ Size = Vector3.new(700, 1, 760), CFrame = CFrame.new(0, -0.5, 0), Color = rgb(74, 75, 78), Material = M.Asphalt }, decor)
	for _, s in { -1, 1 } do
		piece({ Size = Vector3.new(22, 0.6, 2 * (P + C) + 24), CFrame = CFrame.new((L + 12) * s, 0.3, 0), Color = rgb(150, 148, 142), Material = M.Pavement }, decor)
		piece({ Size = Vector3.new(0.8, 0.7, 2 * (P + C) + 24), CFrame = CFrame.new((L + 1) * s, 0.35, 0), Color = rgb(176, 174, 168), Material = M.Concrete }, decor)
		piece({ Size = Vector3.new(2 * L + 46, 0.6, 14), CFrame = CFrame.new(0, 0.3, (P + C + 9) * s), Color = rgb(150, 148, 142), Material = M.Pavement }, decor)
		piece({ Size = Vector3.new(0.5, 0.06, 2 * P), CFrame = CFrame.new(1.1 * s, 0.03, 0), Color = rgb(206, 158, 44), Material = M.Concrete, CanCollide = false, CastShadow = false }, decor)
		for z = -P + 8, P - 8, 20 do
			for _, x in { 20, 40 } do
				piece({ Size = Vector3.new(0.5, 0.06, 9), CFrame = CFrame.new(x * s, 0.03, z), Color = rgb(214, 214, 208), Material = M.Concrete, CanCollide = false, CastShadow = false }, decor)
			end
		end
	end
	for x = -L + 5, L - 5, 7 do -- passage piéton au milieu
		piece({ Size = Vector3.new(3.4, 0.07, 12), CFrame = CFrame.new(x, 0.035, 0), Color = rgb(220, 220, 214), Material = M.Concrete, CanCollide = false, CastShadow = false }, decor)
	end
	-- Les immeubles se touchent, façade sur la rue
	local rangees = {
		{ -1, { "E", "B", "J", "C" } }, { 1, { "K", "G", "F", "A", "C" } },
	}
	for _, r in rangees do
		local s, z = r[1], -P - C - 6
		for _, nom in r[2] do
			local t = MODELES[nom]:GetAttribute("Taille")
			poser(nom, (L + 23 + t.Z / 2) * s, 0.4, z + t.X / 2, math.pi / 2 * s, nil, decor)
			z += t.X + 0.5
		end
		-- Au bout de l'avenue
		local x = -L - 20
		for _, nom in if s < 0 then { "A", "K" } else { "J", "B" } do
			local t = MODELES[nom]:GetAttribute("Taille")
			poser(nom, x + t.X / 2, 0.4, (P + C + 16 + t.Z / 2) * s, if s > 0 then 0 else math.pi, nil, decor)
			x += t.X + 1
		end
	end
	for _, s in { -1, 1 } do
		for z = -126, 126, 42 do
			poser("StreetLightPole_01_A", (L + 4) * s, 0.6, z, math.pi / 2 * s, nil, decor)
			arbre("BroadLeafTree_Var01", (L + 7) * s, z + 21, 24, decor, 0.8)
		end
		for z = -140, 130, 23.4 do
			poser("Railing_01_A", (L + 1.6) * s, 0.6, z + 11, math.pi / 2, nil, decor)
		end
		poser("Bus_Stop_01_A", (L + 13) * s, 0.6, -40 * s, math.pi / 2 * s, nil, decor)
		poser("Mailbox_01_A", (L + 6) * s, 0.6, 30 * s, math.pi / 2 * s, nil, decor)
		poser("Newspaper_Stand_01_A", (L + 6) * s, 0.6, 36 * s, math.pi / 2 * s, nil, decor)
	end
end
function LIEUX.Ville.obstacle(x, z, t, d)
	local angle = choix({ 0, math.pi / 2, math.pi, -math.pi / 2 })
	local function mobilier(nom, h, rayon)
		poser(nom, x, 0, z, angle, h, d.dossier, true)
		table.insert(d.obstacles, { x, z, rayon })
	end
	if t < 0.16 then
		mobilier("Planter_Round_01_A", 4.4, 5.4)
	elseif t < 0.3 then
		mobilier("Planter_Square_01_A", 4, 5.4)
	elseif t < 0.4 then
		mobilier("Kiosk_01_A", nil, 4)
	elseif t < 0.5 then
		mobilier("Garbage_Bin_01", 9, 5.6)
	elseif t < 0.62 then
		mobilier("MetalBench_01_A", nil, 4.6)
	elseif t < 0.76 then -- barils de chantier
		for k = -1, 1 do
			poser("StreeBarrel_01_A", x + k * 4.5, 0, z, tour(), nil, d.dossier, true)
		end
		table.insert(d.obstacles, { x, z, 6.4 })
	end
end

------------------------------------------------ service
function Carte.disposer(n)
	for i, d in dispositions do
		d.dossier.Parent = if i == n then monde else nil
	end
	Carte.Obstacles = dispositions[n].obstacles
end
function Carte.barriere(i, fermee)
	Carte.Barrieres[i].CanCollide = fermee
	rubans[i].Transparency = if fermee then 0 else 1
end
function Carte.charger(nom)
	local lieu = LIEUX[nom]
	Carte.Lieu = lieu
	if decor then
		decor:Destroy()
	end
	for _, d in dispositions do
		d.dossier:Destroy()
	end
	dispositions = {}
	decor = Instance.new("Folder")
	decor.Name = nom
	decor.Parent = monde
	if lieu.hauteur then
		sculpter(lieu)
	else
		terrain:Clear()
	end
	lieu.batir()
	for n = 1, Config.Traversees do
		local d = { dossier = Instance.new("Folder"), obstacles = {} }
		d.dossier.Name = "Disposition" .. n
		-- Une grille décalée : un objet par case, tiré au sort
		for rang = -4, 4 do
			for colonne = -2, 2 do
				local x = colonne * 22 + (rang % 2) * 9 + alea:NextNumber(-4, 4)
				if math.abs(x) < L - 9 then
					lieu.obstacle(x, rang * 23 + alea:NextNumber(-5, 5), alea:NextNumber(0, 1), d)
				end
			end
		end
		dispositions[n] = d
	end
	Carte.disposer(1)
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	if air then
		for cle, v in lieu.air do
			air[cle] = v
		end
	end
	workspace:SetAttribute("Lieu", nom)
end
monde.Parent = workspace
return Carte
