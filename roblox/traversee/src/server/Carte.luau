-- La vallée : prairie en plein soleil, collines, moulin, ruisseau, et une ligne d'arrivée à chaque bout.
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local L, P, C = Config.DemiLargeur, Config.DemiLongueur, Config.ProfondeurCamp
local rgb, M = Color3.fromRGB, Enum.Material
local Carte = { Obstacles = {}, Barrieres = {} }
local monde = Instance.new("Model")
monde.Name = "Vallee"
local alea = Random.new(47)

local function piece(props, parent)
	local p = Instance.new("Part")
	p.Anchored, p.TopSurface, p.BottomSurface = true, Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for cle, v in props do
		p[cle] = v
	end
	p.Parent = parent or monde
	return p
end
local BOIS, PAILLE, BLANC = rgb(168, 118, 74), rgb(246, 208, 104), rgb(255, 255, 255)
local BOULE, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
local DEBOUT = CFrame.Angles(0, 0, math.pi / 2)
local function rond(d, cf, couleur, matiere)
	return piece({ Shape = BOULE, Size = Vector3.new(d, d, d), CFrame = cf, Color = couleur, Material = matiere or M.SmoothPlastic, CanCollide = false })
end

-- Prairie tondue en bandes, comme un terrain de sport
piece({ Name = "Sol", Size = Vector3.new(700, 4, 760), CFrame = CFrame.new(0, -2, 0), Color = rgb(112, 190, 84), Material = M.Grass })
for i = 0, 11 do
	if i % 2 == 0 then
		piece({ Size = Vector3.new(2 * L, 0.06, 2 * P / 12), CFrame = CFrame.new(0, 0.03, -P + (i + 0.5) * 2 * P / 12), Color = rgb(134, 208, 98), Material = M.Grass, CanCollide = false, CastShadow = false })
	end
end
for _, x in { -1, 1 } do
	piece({ Name = "Limite", Size = Vector3.new(2, 60, 2 * (P + C)), CFrame = CFrame.new((L + 1) * x, 30, 0), Transparency = 1 })
	for z = -P - C, P + C - 12, 12 do
		piece({ Size = Vector3.new(0.7, 4, 0.7), CFrame = CFrame.new(L * x, 2, z), Color = BLANC, Material = M.WoodPlanks })
		for _, y in { 1.5, 3 } do
			piece({ Size = Vector3.new(0.3, 0.6, 12), CFrame = CFrame.new(L * x, y, z + 6), Color = BLANC, Material = M.WoodPlanks })
		end
	end
end
for _, z in { -1, 1 } do
	piece({ Name = "Limite", Size = Vector3.new(2 * L + 4, 60, 2), CFrame = CFrame.new(0, 30, (P + C + 1) * z), Transparency = 1 })
end
-- Arbres ronds, fleurs, collines et montagnes
local function arbre(x, z, h)
	piece({ Shape = CYL, Size = Vector3.new(h, 2, 2), CFrame = CFrame.new(x, h / 2, z) * DEBOUT, Color = rgb(140, 96, 62), Material = M.Wood })
	local v = alea:NextNumber(0, 1)
	local teinte = if v < 0.12 then rgb(255, 170, 200) elseif v < 0.5 then rgb(92, 180, 76) else rgb(120, 200, 84)
	rond(h * 0.85, CFrame.new(x, h, z), teinte, M.Grass)
	rond(h * 0.6, CFrame.new(x + h * 0.3, h * 0.86, z + h * 0.15), teinte, M.Grass)
	rond(h * 0.55, CFrame.new(x - h * 0.28, h * 0.9, z - h * 0.2), teinte, M.Grass)
end
local FLEURS = { rgb(255, 90, 110), rgb(255, 214, 70), BLANC, rgb(170, 120, 255), rgb(255, 150, 60) }
for _, x in { -1, 1 } do
	for z = -140, 140, 28 do
		arbre(x * alea:NextNumber(70, 80), z + alea:NextNumber(-7, 7), alea:NextNumber(11, 16))
		arbre(x * alea:NextNumber(92, 118), z + alea:NextNumber(-9, 9), alea:NextNumber(13, 20))
	end
	for i = 1, 34 do
		rond(0.9, CFrame.new(x * alea:NextNumber(62, 70), 0.5, alea:NextNumber(-145, 145)), FLEURS[i % #FLEURS + 1])
	end
	for i, c in { { 150, -120, 130 }, { 170, 10, 170 }, { 150, 130, 140 } } do -- collines : grosses boules enterrées
		rond(c[3], CFrame.new(x * c[1], -c[3] * 0.32, c[2]), if i == 2 then rgb(126, 200, 90) else rgb(104, 182, 78), M.Grass)
	end
end
for i, c in { { -190, 330, 150 }, { -70, 360, 190 }, { 80, 350, 160 }, { 200, 330, 190 }, { -150, -350, 170 }, { 30, -370, 200 }, { 190, -340, 150 } } do
	piece({ Size = Vector3.new(c[3], c[3], c[3]), CFrame = CFrame.new(c[1], -c[3] * 0.08, c[2]) * CFrame.Angles(math.rad(45), i, math.rad(35)), Color = rgb(136, 156, 186), Material = M.Slate, CanCollide = false })
end
for _ = 1, 14 do -- nuages
	local x, y, z = alea:NextNumber(-280, 280), alea:NextNumber(120, 170), alea:NextNumber(-330, 330)
	for k = -1, 1 do
		local b = rond(alea:NextNumber(20, 30) - math.abs(k) * 7, CFrame.new(x + k * 15, y, z), BLANC)
		b.CastShadow, b.Transparency = false, 0.08
	end
end

-- À chaque bout : zone d'arrivée, damier, arche et fanions
for i, z in { -1, 1 } do
	local couleur = if z < 0 then rgb(70, 160, 255) else rgb(255, 112, 40)
	piece({ Size = Vector3.new(2 * L, 0.3, C), CFrame = CFrame.new(0, 0.15, (P + C / 2) * z), Color = rgb(236, 206, 150), Material = M.Sand })
	for c = 0, 29 do
		for rang = 0, 1 do
			piece({ Size = Vector3.new(4, 0.12, 2), CFrame = CFrame.new(-L + 2 + c * 4, 0.36, (P + 1 + rang * 2) * z), Color = if (c + rang) % 2 == 0 then BLANC else rgb(30, 34, 44), Material = M.SmoothPlastic, CanCollide = false, CastShadow = false })
		end
	end
	for _, x in { -1, 1 } do
		piece({ Shape = CYL, Size = Vector3.new(18, 2.4, 2.4), CFrame = CFrame.new(24 * x, 9, (P + 2) * z) * DEBOUT, Color = couleur, Material = M.SmoothPlastic })
		rond(3.4, CFrame.new(24 * x, 18.6, (P + 2) * z), rgb(255, 220, 90))
	end
	piece({ Size = Vector3.new(48, 4, 1.2), CFrame = CFrame.new(0, 16, (P + 2) * z), Color = couleur, Material = M.SmoothPlastic })
	for x = -L + 6, L - 6, 6 do
		piece({ Size = Vector3.new(2, 2, 0.15), CFrame = CFrame.new(x, 11.4 + math.abs(x % 24 - 12) * 0.12, (P + C - 1) * z) * CFrame.Angles(0, 0, math.pi / 4), Color = FLEURS[(x // 6) % #FLEURS + 1], Material = M.Fabric, CanCollide = false, CastShadow = false })
	end
	Carte.Barrieres[i] = piece({ Name = "Barriere", Size = Vector3.new(2 * L, 30, 1), CFrame = CFrame.new(0, 15, P * z), Color = couleur, Material = M.ForceField, Transparency = 1, CanCollide = false })
end
local depart = Instance.new("SpawnLocation")
depart.Anchored, depart.Neutral, depart.Size, depart.Transparency = true, true, Vector3.new(40, 0.2, 14), 1
depart.CFrame, depart.CanCollide = CFrame.new(0, 0.3, -(P + C / 2)) * CFrame.Angles(0, math.pi, 0), false
depart.Duration = 0
depart.Parent = monde

-- Le moulin sur sa butte
local moulin = CFrame.new(-44, 0, P + C + 40)
rond(90, moulin * CFrame.new(0, -36, 6), rgb(120, 196, 86), M.Grass)
piece({ Shape = CYL, Size = Vector3.new(34, 15, 15), CFrame = moulin * CFrame.new(0, 24, 0) * DEBOUT, Color = rgb(255, 246, 226), Material = M.SmoothPlastic })
rond(15.4, moulin * CFrame.new(0, 41, 0), rgb(226, 84, 60))
piece({ Size = Vector3.new(4, 7, 0.5), CFrame = moulin * CFrame.new(0, 11.5, -7.4), Color = BOIS, Material = M.Wood })
rond(2.6, moulin * CFrame.new(0, 38, -9), BOIS)
for k = 0, 3 do
	piece({ Size = Vector3.new(4, 19, 0.4), CFrame = moulin * CFrame.new(0, 38, -9.2) * CFrame.Angles(0, 0, k * math.pi / 2 + 0.4) * CFrame.new(1.4, 10.5, 0), Color = BLANC, Material = M.Fabric, CanCollide = false })
end

-- Obstacles : une disposition par traversée, sans jamais boucher le passage
local dispositions = {}
local function botte(x, z, d)
	piece({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(7, 6, 6), CFrame = CFrame.new(x, 3, z) * CFrame.Angles(0, alea:NextNumber(0, 3), 0), Color = PAILLE, Material = M.Fabric }, d.dossier)
	table.insert(d.obstacles, { x, z, 5.5 })
end
local function buisson(x, z, d)
	for k = 1, 3 do
		local t = alea:NextNumber(4, 5.5)
		piece({ Shape = BOULE, Size = Vector3.new(t, t, t), CFrame = CFrame.new(x + (k - 2) * 2.6, t * 0.35, z + alea:NextNumber(-1, 1)), Color = rgb(74, 160, 70), Material = M.Grass }, d.dossier)
		piece({ Shape = BOULE, Size = Vector3.new(0.7, 0.7, 0.7), CFrame = CFrame.new(x + (k - 2) * 2.6, t * 0.8, z - 1.4), Color = FLEURS[k], CanCollide = false }, d.dossier)
	end
	table.insert(d.obstacles, { x, z, 5.5 })
end
local function rocher(x, z, d)
	for k = 1, 2 do
		local t = alea:NextNumber(4, 6.5) - k
		piece({ Shape = BOULE, Size = Vector3.new(t, t, t), CFrame = CFrame.new(x + (k - 1.5) * 3.4, t * 0.3, z), Color = rgb(168, 176, 188), Material = M.Slate }, d.dossier)
	end
	table.insert(d.obstacles, { x, z, 4.5 })
end
local function mouton(x, z, d)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, alea:NextNumber(0, 6.2), 0)
	local function b(t, cf, c)
		piece({ Shape = BOULE, Size = Vector3.new(t, t, t), CFrame = base * cf, Color = c, Material = M.SmoothPlastic }, d.dossier)
	end
	b(3.6, CFrame.new(0, 2.6, 0), BLANC) b(3.2, CFrame.new(0, 2.7, 1.2), BLANC)
	b(1.8, CFrame.new(0, 3.4, -1.9), rgb(60, 54, 58))
	b(0.4, CFrame.new(-0.4, 3.7, -2.7), BLANC) b(0.4, CFrame.new(0.4, 3.7, -2.7), BLANC)
	for _, p in { { -0.8, -0.6 }, { 0.8, -0.6 }, { -0.8, 1.6 }, { 0.8, 1.6 } } do
		piece({ Size = Vector3.new(0.5, 1.6, 0.5), CFrame = base * CFrame.new(p[1], 0.8, p[2]), Color = rgb(60, 54, 58), Material = M.SmoothPlastic }, d.dossier)
	end
	table.insert(d.obstacles, { x, z, 3.5 })
end
for n = 1, Config.Traversees do
	local d = { dossier = Instance.new("Folder"), obstacles = {} }
	d.dossier.Name = "Disposition" .. n
	-- Une grille décalée : un objet par case, tiré au sort
	for rang = -4, 4 do
		for colonne = -2, 2 do
			local x = colonne * 22 + (rang % 2) * 9 + alea:NextNumber(-4, 4)
			local z = rang * 23 + alea:NextNumber(-5, 5)
			if math.abs(x) < L - 8 then
				local t = alea:NextNumber(0, 1)
				if t < 0.26 then
					botte(x, z, d)
				elseif t < 0.42 + n * 0.04 then
					buisson(x, z, d)
				elseif t < 0.56 + n * 0.04 then
					rocher(x, z, d)
				elseif t < 0.68 + n * 0.04 then
					mouton(x, z, d)
				end
			end
		end
	end
	dispositions[n] = d
end
function Carte.disposer(n)
	for i, d in dispositions do
		d.dossier.Parent = if i == n then monde else nil
	end
	Carte.Obstacles = dispositions[n].obstacles
end
function Carte.barriere(i, fermee)
	local b = Carte.Barrieres[i]
	b.CanCollide, b.Transparency = fermee, if fermee then 0.2 else 1
end
Carte.disposer(1)
monde.Parent = workspace
return Carte
