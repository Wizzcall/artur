-- Le champ de Mamie : maïs, bottes de paille, épouvantails, deux camps et la maison au fond.
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local L, P, C = Config.DemiLargeur, Config.DemiLongueur, Config.ProfondeurCamp
local rgb, M = Color3.fromRGB, Enum.Material
local Carte = { Obstacles = {}, Barrieres = {} }
local monde = Instance.new("Model")
monde.Name = "Champ"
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
local function lumiere(p, couleur, portee, force)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = couleur, portee, force
	l.Parent = p
end
local BOIS, PAILLE = rgb(94, 68, 46), rgb(206, 168, 84)

-- Sol, chemin de terre usé par les courses, lisière
piece({ Name = "Sol", Size = Vector3.new(440, 4, 520), CFrame = CFrame.new(0, -2, 0), Color = rgb(58, 82, 48), Material = M.Grass })
piece({ Size = Vector3.new(16, 0.1, 2 * P), CFrame = CFrame.new(0, 0.05, 0), Color = rgb(88, 70, 50), Material = M.Ground, CanCollide = false })
for _, x in { -1, 1 } do
	piece({ Name = "Limite", Size = Vector3.new(2, 60, 2 * (P + C)), CFrame = CFrame.new((L + 1) * x, 30, 0), Transparency = 1 })
	for z = -P - C, P + C - 10, 10 do
		piece({ Size = Vector3.new(0.7, 4.6, 0.7), CFrame = CFrame.new(L * x, 2.3, z) * CFrame.Angles(alea:NextNumber(-0.07, 0.07), 0, alea:NextNumber(-0.07, 0.07)), Color = BOIS, Material = M.Wood })
		for _, y in { 1.6, 3.4 } do
			piece({ Size = Vector3.new(0.25, 0.6, 10.2), CFrame = CFrame.new(L * x, y, z + 5) * CFrame.Angles(alea:NextNumber(-0.03, 0.03), 0, 0), Color = BOIS, Material = M.WoodPlanks })
		end
	end
end
for _, z in { -1, 1 } do
	piece({ Name = "Limite", Size = Vector3.new(2 * L + 4, 60, 2), CFrame = CFrame.new(0, 30, (P + C + 1) * z), Transparency = 1 })
end
local function arbre(x, z, h)
	piece({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 2.2, 2.2), CFrame = CFrame.new(x, h / 2, z) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(48, 38, 34), Material = M.Wood })
	for i = 1, 4 do
		local a = alea:NextNumber(0, 6.28)
		piece({ Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1) * alea:NextNumber(9, 15), CFrame = CFrame.new(x + math.cos(a) * 4, h + i * 1.6 - 3, z + math.sin(a) * 4), Color = rgb(28, 44 + i * 3, 34), Material = M.Grass, CanCollide = false })
	end
end
for _, x in { -1, 1 } do
	for z = -150, 150, 15 do
		arbre(x * alea:NextNumber(72, 82), z + alea:NextNumber(-5, 5), alea:NextNumber(15, 24))
		arbre(x * alea:NextNumber(92, 112), z + alea:NextNumber(-5, 5), alea:NextNumber(20, 32))
	end
end

-- Les camps : plancher, lanternes, barrière lumineuse
for i, z in { -1, 1 } do
	local milieu = (P + C / 2) * z
	piece({ Size = Vector3.new(2 * L, 0.3, C), CFrame = CFrame.new(0, 0.15, milieu), Color = rgb(112, 82, 56), Material = M.WoodPlanks })
	for x = -L + 8, L - 8, 26 do
		piece({ Size = Vector3.new(0.8, 9, 0.8), CFrame = CFrame.new(x, 4.5, (P + 1) * z), Color = BOIS, Material = M.Wood })
		local lampe = piece({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.5, 1.5, 1.5), CFrame = CFrame.new(x, 9.4, (P + 1) * z), Color = rgb(255, 196, 110), Material = M.Neon })
		lumiere(lampe, rgb(255, 180, 96), 30, 1.6)
	end
	piece({ Size = Vector3.new(2 * L, 0.12, 0.9), CFrame = CFrame.new(0, 0.32, P * z), Color = rgb(255, 214, 120), Material = M.Neon, CanCollide = false })
	Carte.Barrieres[i] = piece({ Name = "Barriere", Size = Vector3.new(2 * L, 30, 1), CFrame = CFrame.new(0, 15, P * z), Color = rgb(255, 214, 120), Material = M.ForceField, Transparency = 1, CanCollide = false })
end
local depart = Instance.new("SpawnLocation")
depart.Anchored, depart.Neutral, depart.Size, depart.Transparency = true, true, Vector3.new(40, 0.2, 14), 1
depart.CFrame, depart.CanCollide = CFrame.new(0, 0.3, -(P + C / 2)) * CFrame.Angles(0, math.pi, 0), false
depart.Duration = 0
depart.Parent = monde

-- La maison de Mamie, une seule fenêtre allumée. Elle regarde.
local maison = CFrame.new(0, 0, P + C + 34) 
piece({ Size = Vector3.new(46, 26, 24), CFrame = maison * CFrame.new(0, 13, 0), Color = rgb(70, 66, 74), Material = M.WoodPlanks })
for _, x in { -1, 1 } do
	piece({ Size = Vector3.new(31, 1.4, 28), CFrame = maison * CFrame.new(12 * x, 34, 0) * CFrame.Angles(0, 0, -0.72 * x), Color = rgb(38, 34, 42), Material = M.Slate })
end
for _, f in { { -14, 9, false }, { 14, 9, false }, { -9, 20, false }, { 9, 20, true } } do
	local v = piece({ Size = Vector3.new(5, 6.5, 0.4), CFrame = maison * CFrame.new(f[1], f[2], -12.1), Color = if f[3] then rgb(255, 186, 92) else rgb(18, 20, 30), Material = if f[3] then M.Neon else M.Glass })
	if f[3] then
		lumiere(v, rgb(255, 170, 80), 40, 2)
		piece({ Size = Vector3.new(1.7, 3, 0.2), CFrame = maison * CFrame.new(9, 18.4, -12.4), Color = rgb(12, 10, 12) })
		piece({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.7, 1.7, 1.7), CFrame = maison * CFrame.new(9, 20.6, -12.4), Color = rgb(12, 10, 12) })
		for _, x in { -0.5, 0.5 } do
			piece({ Size = Vector3.new(0.45, 2.2, 0.2), CFrame = maison * CFrame.new(9 + x, 22.2, -12.4), Color = rgb(12, 10, 12) })
		end
	end
end
piece({ Size = Vector3.new(6, 10, 0.5), CFrame = maison * CFrame.new(0, 5, -12.1), Color = rgb(74, 30, 28), Material = M.Wood })
piece({ Name = "Lune", Shape = Enum.PartType.Ball, Size = Vector3.new(34, 34, 34), CFrame = CFrame.new(90, 150, 330), Color = rgb(236, 232, 214), Material = M.Neon, CanCollide = false, CastShadow = false })

-- Obstacles : une disposition par traversée, sans jamais boucher le passage
local dispositions = {}
local function botte(x, z, d)
	piece({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(7, 6, 6), CFrame = CFrame.new(x, 3, z) * CFrame.Angles(0, alea:NextNumber(0, 3), 0), Color = PAILLE, Material = M.Fabric }, d.dossier)
	table.insert(d.obstacles, { x, z, 5.5 })
end
local function mais(x, z, d)
	for i = -2, 2 do
		for j = -2, 2 do
			local cx, cz, h = x + i * 2.6 + alea:NextNumber(-0.6, 0.6), z + j * 2.6 + alea:NextNumber(-0.6, 0.6), alea:NextNumber(6, 8.5)
			local pied = CFrame.new(cx, h / 2, cz) * CFrame.Angles(alea:NextNumber(-0.08, 0.08), alea:NextNumber(0, 3), alea:NextNumber(-0.08, 0.08))
			piece({ Size = Vector3.new(0.3, h, 0.3), CFrame = pied, Color = rgb(116, 128, 58), Material = M.Grass, CanCollide = false, CanQuery = false }, d.dossier)
			piece({ Size = Vector3.new(2.6, 0.5, 0.15), CFrame = pied * CFrame.new(0, h * 0.2, 0) * CFrame.Angles(0, 0, 0.5), Color = rgb(138, 142, 66), Material = M.Grass, CanCollide = false, CanQuery = false, CastShadow = false }, d.dossier)
		end
	end
end
local function epouvantail(x, z, d)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, alea:NextNumber(-0.6, 0.6), 0)
	piece({ Size = Vector3.new(0.6, 9, 0.6), CFrame = base * CFrame.new(0, 4.5, 0), Color = BOIS, Material = M.Wood }, d.dossier)
	piece({ Size = Vector3.new(7, 0.5, 0.5), CFrame = base * CFrame.new(0, 6.6, 0) * CFrame.Angles(0, 0, 0.08), Color = BOIS, Material = M.Wood }, d.dossier)
	piece({ Size = Vector3.new(2.6, 3.4, 1.3), CFrame = base * CFrame.new(0, 5.4, 0), Color = rgb(110, 44, 38), Material = M.Fabric }, d.dossier)
	piece({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), CFrame = base * CFrame.new(0, 8.4, 0), Color = PAILLE, Material = M.Fabric }, d.dossier)
	piece({ Size = Vector3.new(3.4, 0.3, 3.4), CFrame = base * CFrame.new(0, 9.2, 0) * CFrame.Angles(0.12, 0, 0.1), Color = rgb(44, 34, 30), Material = M.Fabric }, d.dossier)
	table.insert(d.obstacles, { x, z, 2.5 })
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
				if t < 0.36 then
					botte(x, z, d)
				elseif t < 0.56 + n * 0.05 then
					mais(x, z, d)
				elseif t < 0.68 + n * 0.05 then
					epouvantail(x, z, d)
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
