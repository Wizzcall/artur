-- Le monstre : un corps décharné, sculpté membre par membre.
--   Creature.build(look)          crée la créature
--   Creature.pose(rig, sol, ...)  l'anime debout
--   Creature.crawl(rig, sol, ...) l'anime à quatre pattes (au sol, ou au plafond si `sol` est retourné)
--   Creature.scale(rig, taille)   la fait grandir (1 = environ 10 studs)
--   Creature.show(rig, membre, visible)
-- Creature.templates est rempli par Sculpt (vrais maillages). Sans lui, on utilise
-- les ellipsoïdes ci-dessous.
local Creature = {}
Creature.templates = nil :: { [string]: any }?

-- Teintes appliquées sur la peau peinte des maillages
local TINTS = {
	stalker = Color3.fromRGB(255, 250, 240),
	shadow = Color3.fromRGB(92, 84, 92),
	burnt = Color3.fromRGB(214, 138, 112),
	doll = Color3.fromRGB(255, 255, 255),
	toxic = Color3.fromRGB(128, 196, 96),
	gold = Color3.fromRGB(255, 200, 84),
	void = Color3.fromRGB(96, 52, 150),
	ivory = Color3.fromRGB(255, 255, 255),
	beast = Color3.fromRGB(196, 74, 62), -- l'écorché : le monstre aveugle
	fiend = Color3.fromRGB(58, 50, 56), -- la Bête jouée par un joueur : noire, mouillée
	-- Un look par map
	cabin = Color3.fromRGB(150, 186, 222), -- gelé
	school = Color3.fromRGB(222, 212, 196), -- uniforme déchiré
	hospital = Color3.fromRGB(226, 204, 184), -- bandages
}

local M = Enum.Material
local rgb = Color3.fromRGB

Creature.Looks = {
	stalker = { skin = rgb(158, 150, 138), dark = rgb(74, 60, 56), bone = rgb(206, 196, 170), hole = rgb(8, 3, 5), eye = rgb(255, 244, 214), hair = rgb(14, 11, 11) },
	shadow = { skin = rgb(24, 21, 26), dark = rgb(10, 8, 12), bone = rgb(186, 176, 150), hole = rgb(0, 0, 0), eye = rgb(255, 26, 18), hair = rgb(4, 4, 6) },
	doll = { skin = rgb(214, 202, 190), dark = rgb(90, 70, 70), bone = rgb(226, 216, 190), hole = rgb(8, 3, 5), eye = rgb(230, 240, 255), hair = rgb(40, 24, 18) },
	cabin = { skin = rgb(120, 144, 168), dark = rgb(48, 62, 84), bone = rgb(196, 214, 226), hole = rgb(2, 6, 14), eye = rgb(150, 225, 255), hair = rgb(196, 212, 226) },
	school = { skin = rgb(158, 150, 138), dark = rgb(74, 60, 56), bone = rgb(206, 196, 170), hole = rgb(8, 3, 5), eye = rgb(255, 214, 120), hair = rgb(14, 11, 11) },
	hospital = { skin = rgb(164, 146, 130), dark = rgb(84, 62, 58), bone = rgb(206, 196, 170), hole = rgb(8, 3, 5), eye = rgb(255, 70, 50), hair = rgb(26, 20, 18) },
	toxic = { skin = rgb(84, 122, 62), dark = rgb(34, 54, 28), bone = rgb(204, 214, 160), hole = rgb(2, 8, 2), eye = rgb(170, 255, 60), hair = rgb(18, 26, 14) },
	gold = { skin = rgb(196, 150, 56), dark = rgb(92, 62, 20), bone = rgb(244, 226, 170), hole = rgb(10, 6, 0), eye = rgb(255, 255, 255), hair = rgb(60, 40, 12) },
	beast = { skin = rgb(112, 38, 34), dark = rgb(52, 14, 16), bone = rgb(214, 200, 168), hole = rgb(10, 0, 2), eye = rgb(52, 14, 16), hair = rgb(30, 8, 10) },
	fiend = { skin = rgb(34, 28, 32), dark = rgb(14, 10, 14), bone = rgb(196, 184, 158), hole = rgb(4, 0, 2), eye = rgb(206, 204, 190), hair = rgb(8, 6, 8) },
	-- Codes secrets seulement
	void = { skin = rgb(46, 26, 74), dark = rgb(18, 8, 34), bone = rgb(196, 170, 230), hole = rgb(4, 0, 10), eye = rgb(255, 60, 240), hair = rgb(24, 8, 44) },
	ivory = { skin = rgb(236, 232, 226), dark = rgb(150, 140, 136), bone = rgb(250, 248, 240), hole = rgb(20, 0, 0), eye = rgb(255, 0, 0), hair = rgb(230, 226, 220) },
	burnt = { skin = rgb(92, 54, 44), dark = rgb(40, 22, 20), bone = rgb(190, 170, 140), hole = rgb(6, 2, 2), eye = rgb(255, 150, 40), hair = rgb(20, 14, 12) },
}

-- Chaque pièce : { largeur, hauteur, profondeur, x, y, z, teinte, rx, rz, forme }
-- en fraction de la taille du membre. L'avant est vers -Z. Forme : ellipsoïde, sauf "bar".
local SHAPES = {}

do
	local head = {
		{ 0.98, 0.9, 1.02, 0, 0.12, 0.04, "skin" }, -- crâne
		{ 0.7, 0.56, 0.7, 0, -0.14, -0.13, "skin" }, -- face
		{ 0.13, 0.2, 0.12, 0, -0.1, -0.455, "hole" }, -- nez rongé jusqu'à l'os
		{ 0.05, 0.22, 0.12, 0.004, -0.04, -0.46, "skin" },
		{ 0.5, 0.74, 0.3, 0.01, -0.5, -0.32, "hole" }, -- gueule béante
		{ 0.6, 0.2, 0.56, 0.015, -0.88, -0.14, "skin" }, -- mâchoire décrochée
		{ 0.2, 0.07, 0.36, 0.03, -0.76, -0.34, "dark" }, -- langue
		{ 0.52, 0.07, 0.1, 0, -0.225, -0.43, "dark" }, -- gencives
		{ 0.44, 0.07, 0.1, 0.015, -0.8, -0.4, "dark" },
	}
	for _, s in { -1, 1 } do
		-- Orbites profondes, de taille inégale ; l'œil n'est qu'une lueur au fond
		local w = if s < 0 then 0.31 else 0.27
		table.insert(head, { w, 0.27, 0.24, s * 0.2, 0.08, -0.4, "hole", 0, s * -14 })
		table.insert(head, { 0.05, 0.045, 0.05, s * 0.195, 0.07, -0.515, "eye" })
		table.insert(head, { 0.36, 0.09, 0.2, s * 0.2, 0.225, -0.41, "skin", 0, s * -16 }) -- arcade froncée
		table.insert(head, { 0.24, 0.07, 0.3, s * 0.27, -0.08, -0.36, "skin", 0, s * 22 }) -- pommette
		table.insert(head, { 0.14, 0.4, 0.34, s * 0.31, -0.32, -0.17, "dark" }) -- joue creuse
		table.insert(head, { 0.07, 0.6, 0.2, s * 0.3, -0.56, -0.12, "skin", -10, s * 5 }) -- tendon de mâchoire
		table.insert(head, { 0.08, 0.24, 0.16, s * 0.49, 0.02, 0.05, "skin", 0, s * -12 }) -- oreille
		for i = 0, 3 do -- lambeaux de peau entre les lèvres
			table.insert(head, { 0.022, 0.5 + i * 0.04, 0.03, s * (0.2 + i * 0.028), -0.5, -0.42 + i * 0.06, "skin", 0, s * (3 + i * 3) })
		end
		for i = 0, 3 do -- rides et veines autour des yeux
			table.insert(head, { 0.012, 0.16, 0.02, s * (0.12 + i * 0.06), -0.1 + math.abs(i - 1) * 0.02, -0.47 + i * 0.03, "dark", 0, s * (i * 16 - 12) })
			table.insert(head, { 0.2, 0.012, 0.02, s * 0.13, 0.32 + i * 0.035, -0.44 + i * 0.022, "dark", 0, s * (i * 5 - 14) })
		end
	end
	-- Dents fines, irrégulières, trop nombreuses
	for i = -6, 6 do
		local bend = i * i * 0.0022
		local long = 0.09 + ((i * 5) % 7) * 0.016
		local lean = ((i * 3) % 5 - 2) * 4
		table.insert(head, { 0.032, long * 2, 0.045, i * 0.036, -0.25 - long * 0.4, -0.475 + bend, "bone", 8, lean })
		if i % 6 ~= 1 then
			table.insert(head, { 0.03, long * 1.8, 0.04, i * 0.032 + 0.015, -0.78 + long * 0.4, -0.45 + bend, "bone", -8, -lean })
		end
	end
	for i = 0, 27 do -- cheveux filasses
		local angle = i / 27 * math.pi * 1.1 - 0.15
		local long = 0.8 + (i * 7 % 6) * 0.17
		table.insert(head, { 0.045, long, 0.04, math.cos(angle) * 0.5, 0.46 - long / 2, math.sin(angle) * 0.48 - 0.02, "hair", (i % 3 - 1) * 3, math.cos(angle) * 6, "bar" })
	end
	for i, x in { -0.3, -0.12, 0.07, 0.24, 0.36 } do -- mèches devant le visage
		local long = 0.55 + (i * 3 % 4) * 0.2
		table.insert(head, { 0.02, long, 0.02, x, 0.42 - long / 2, -0.56, "hair", -5, x * 14, "bar" })
	end
	table.insert(head, { 1.02, 0.46, 1.04, 0, 0.38, 0.09, "hair" })
	SHAPES.Head = head

	local chest = {
		{ 1, 0.62, 0.86, 0, 0.2, 0, "skin" },
		{ 0.62, 0.8, 0.66, 0, -0.14, 0.04, "dark" },
		{ 0.1, 0.72, 0.16, 0, 0.08, -0.42, "bone" }, -- sternum
		{ 0.28, 0.4, 0.34, 0, 0.56, -0.02, "skin" }, -- cou
	}
	for _, s in { -1, 1 } do
		table.insert(chest, { 0.42, 0.09, 0.14, s * 0.24, 0.42, -0.34, "skin", 0, s * 10 }) -- clavicule
		table.insert(chest, { 0.36, 0.42, 0.5, s * 0.42, 0.32, 0, "skin" }) -- épaule
		table.insert(chest, { 0.3, 0.44, 0.14, s * 0.22, 0.14, 0.4, "skin", 0, s * -14 }) -- omoplate
		for i = 0, 5 do -- côtes saillantes
			table.insert(chest, { 0.5 - i * 0.03, 0.055, 0.3, s * 0.24, 0.26 - i * 0.12, -0.28 + i * 0.012, "skin", 0, s * (14 + i * 3) })
			table.insert(chest, { 0.1, 0.05, 0.6, s * (0.45 - i * 0.025), 0.2 - i * 0.12, 0, "skin", 12, 0 })
		end
	end
	for i = 0, 6 do -- vertèbres
		table.insert(chest, { 0.13, 0.1, 0.28, 0, 0.5 - i * 0.16, 0.46, "bone", 28, 0 })
	end
	SHAPES.UpperTorso = chest

	SHAPES.LowerTorso = {
		{ 0.62, 1.1, 0.62, 0, 0.3, 0, "dark" },
		{ 1, 0.7, 0.9, 0, -0.16, 0, "skin" },
		{ 0.34, 0.5, 0.3, -0.36, 0.05, -0.3, "skin", 0, -24 },
		{ 0.34, 0.5, 0.3, 0.36, 0.05, -0.3, "skin", 0, 24 },
		{ 0.18, 0.3, 0.3, 0, 0.3, 0.42, "bone" },
	}

	local function bone(thin)
		return {
			{ 1, 0.24, 1, 0, 0.42, 0, "skin" }, -- articulation
			{ thin, 1, thin, 0, 0, 0, "skin" },
			{ thin * 1.35, 0.5, thin * 1.3, 0, 0.16, 0.04, "skin" }, -- muscle desséché
			{ 0.14, 0.7, 0.14, thin * 0.42, -0.06, -thin * 0.3, "dark" }, -- tendons
			{ 0.12, 0.6, 0.12, -thin * 0.4, -0.02, -thin * 0.32, "dark" },
			{ 0.86, 0.18, 0.9, 0, -0.44, 0, "skin" },
		}
	end
	SHAPES.UpperArm, SHAPES.LowerArm = bone(0.66), bone(0.58)
	SHAPES.UpperLeg, SHAPES.LowerLeg = bone(0.74), bone(0.56)

	local hand = { { 1, 0.7, 0.6, 0, 0.2, 0, "skin" } }
	for f = -2, 2 do
		local spread = f * 7
		table.insert(hand, { 0.17, 0.8, 0.26, f * 0.2, -0.4, -0.06, "skin", 8, spread })
		table.insert(hand, { 0.19, 0.17, 0.3, f * 0.23, -0.74, -0.1, "dark" })
		table.insert(hand, { 0.13, 0.8, 0.2, f * 0.27, -1.1, -0.2, "skin", 16, spread })
		table.insert(hand, { 0.1, 0.5, 0.16, f * 0.32, -1.62, -0.42, "bone", 28, spread })
	end
	SHAPES.Hand = hand
	SHAPES.Foot = {
		{ 0.9, 0.9, 0.8, 0, 0.1, 0.12, "skin" },
		{ 0.18, 0.4, 0.5, -0.3, -0.25, -0.5, "bone" },
		{ 0.18, 0.4, 0.56, 0, -0.25, -0.54, "bone" },
		{ 0.18, 0.4, 0.5, 0.3, -0.25, -0.5, "bone" },
	}
end

-- Proportions de la créature autonome : trop grande, bras trop longs
local SIZES = {
	Head = Vector3.new(1.5, 2, 1.7),
	UpperTorso = Vector3.new(2.1, 2.3, 1.15),
	LowerTorso = Vector3.new(1.35, 1.1, 0.9),
	UpperArm = Vector3.new(0.55, 2.5, 0.55),
	LowerArm = Vector3.new(0.5, 2.7, 0.5),
	Hand = Vector3.new(0.7, 0.75, 0.4),
	UpperLeg = Vector3.new(0.72, 2.5, 0.75),
	LowerLeg = Vector3.new(0.6, 2.6, 0.62),
	Foot = Vector3.new(0.65, 0.35, 1.3),
}

local function kindOf(limb)
	return string.gsub(string.gsub(limb, "^Left", ""), "^Right", "")
end

local function sculpt(parent, shapes, size, look, anchored)
	local pieces = {}
	for _, s in shapes do
		local p = Instance.new("Part")
		p.Name = "Flesh"
		p.Size = Vector3.new(
			math.max(0.05, s[1] * size.X),
			math.max(0.05, s[2] * size.Y),
			math.max(0.05, s[3] * size.Z)
		)
		p.Color = look[s[7]]
		p.Material = if s[7] == "eye" then M.Neon elseif s[7] == "hair" then M.Fabric elseif s[7] == "skin" or s[7] == "dark" then M.Leather else M.SmoothPlastic
		p.Anchored = anchored
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		if s[10] ~= "bar" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		end
		p.Parent = parent
		table.insert(pieces, {
			part = p,
			offset = CFrame.new(s[4] * size.X, s[5] * size.Y, s[6] * size.Z) * CFrame.Angles(math.rad(s[8] or 0), 0, math.rad(s[9] or 0)),
		})
	end
	return pieces
end

local LIMBS = {
	"Head", "UpperTorso", "LowerTorso",
	"LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot",
}
Creature.Limbs = LIMBS

local function meshPiece(rig, limb, name, color)
	local source = (Creature.templates :: any)[name]
	local part = source.part:Clone()
	part.Color = color
	local surface = part:FindFirstChildOfClass("SurfaceAppearance")
	if surface then
		surface.Color = color -- une peau texturée se teinte ici
	end
	part.Anchored = true
	part.Parent = rig.model
	rig.limbs[limb] = { { part = part, offset = CFrame.new(source.center) * (source.turn or CFrame.new()), size = source.size } }
end

-- ===== Habillage par map =====
-- Pièce : { membres, largeur, hauteur, profondeur, x, y, z, couleur, matière, rx, rz, forme, transparence }
-- en studs, centrée sur le membre. x et rz s'inversent sur le côté gauche.
local DRESS = { cabin = {}, school = {}, hospital = {}, beast = {}, fiend = {} }
do
	local ARM = { "LeftUpperArm", "RightUpperArm" }
	local FOREARM = { "LeftLowerArm", "RightLowerArm" }
	local THIGH = { "LeftUpperLeg", "RightUpperLeg" }
	local SHIN = { "LeftLowerLeg", "RightLowerLeg" }
	local HEAD, CHEST, HIPS, JAW = { "Head" }, { "UpperTorso" }, { "LowerTorso" }, { "Jaw" }

	-- Hôpital : des bandes sales, enroulées de travers, qui pendent
	local clean, dirty, stain = rgb(150, 138, 114), rgb(120, 104, 80), rgb(76, 52, 38)
	local function wrap(limbs, width, depth, from, to, step)
		local i = 0
		for y = from, to, step do
			i += 1
			local tone = if i % 5 == 0 then stain elseif i % 2 == 0 then dirty else clean
			table.insert(DRESS.hospital, { limbs, width * (0.97 + i % 3 * 0.03), step * 2.7, depth, 0, y, 0, tone, M.Fabric, (i % 3 - 1) * 9, (i % 4 - 1.5) * 9 })
		end
	end
	wrap(ARM, 0.56, 0.56, -0.9, 1, 0.15)
	wrap(FOREARM, 0.48, 0.48, -1.2, 0.5, 0.15)
	wrap(THIGH, 0.7, 0.72, -0.6, 1, 0.17)
	wrap(SHIN, 0.57, 0.57, -1.2, 0.2, 0.16)
	wrap(CHEST, 1.9, 1.28, -1.15, 0.2, 0.2)
	wrap(HIPS, 1.2, 0.94, -0.1, 0.8, 0.18)
	for i = 0, 3 do -- le front et un seul œil
		table.insert(DRESS.hospital, { HEAD, 1.62, 0.26, 1.86, 0, 0.42 + i * 0.13, 0.03, if i % 2 == 0 then clean else dirty, M.Fabric, 4 - i * 3, i * 4 - 6 })
	end
	table.insert(DRESS.hospital, { HEAD, 1.66, 0.4, 1.9, 0, 0.16, 0.05, dirty, M.Fabric, 0, 27 })
	table.insert(DRESS.hospital, { HEAD, 0.34, 0.24, 0.08, 0.27, 0.12, -0.86, stain, M.Fabric, 0, 20 })
	for i, strip in { { ARM, 0.12, -1.4 }, { FOREARM, 0.1, -1.6 }, { THIGH, 0.36, -1.2 }, { CHEST, 0.7, -1.7 }, { CHEST, -0.5, -1.9 } } do
		table.insert(DRESS.hospital, { strip[1], 0.13, 1 + i % 3 * 0.35, 0.03, strip[2], strip[3], -0.28, if i % 2 == 0 then dirty else clean, M.Fabric, 6, i * 5 - 12, "bar" })
	end

	-- École : un uniforme en lambeaux, trop petit pour lui
	local navy, night, white, red = rgb(21, 23, 30), rgb(12, 13, 18), rgb(150, 142, 124), rgb(78, 18, 20)
	local function sew(...)
		table.insert(DRESS.school, { ... })
	end
	sew(CHEST, 2.5, 0.8, 1.36, 0, 0.95, 0.02, navy, M.Fabric, 0, 0)
	for _, s in { -1, 1 } do
		sew(CHEST, 0.8, 2.5, 1.26, s * 0.78, 0, 0.05, navy, M.Fabric, 0, s * -5)
		sew(CHEST, 0.34, 1.7, 0.16, s * 0.42, 0.5, -0.68, night, M.Fabric, -6, s * 17) -- revers de la veste
		sew(CHEST, 0.62, 0.3, 0.2, s * 0.3, 1.24, -0.5, white, M.Fabric, 0, s * -24) -- col
		for i = 0, 4 do -- bas de veste déchiré
			sew(CHEST, 0.3, 0.9 + (i * 3 % 4) * 0.24, 0.05, s * (0.42 + i * 0.17), -1.35, -0.5 + i * 0.13, if i % 2 == 0 then navy else night, M.Fabric, 4, s * (i * 4 - 6), "bar")
		end
	end
	sew(CHEST, 0.3, 0.3, 0.22, 0, 1.08, -0.72, red, M.Fabric, 0, 0) -- cravate
	sew(CHEST, 0.34, 1.9, 0.1, 0.06, 0.1, -0.76, red, M.Fabric, -3, 5)
	sew(CHEST, 0.3, 0.36, 0.06, 0.8, 0.5, -0.66, rgb(110, 88, 40), M.Metal, 0, 0) -- écusson
	sew(HIPS, 1.66, 1.5, 1.14, 0, -0.1, 0, night, M.Fabric, 0, 0)
	sew(ARM, 0.72, 2.1, 0.72, 0, 0.55, 0, navy, M.Fabric, 0, 0)
	sew(THIGH, 0.88, 2.1, 0.88, 0, 0.75, 0, night, M.Fabric, 0, 0)
	for i = 0, 5 do -- manches et pantalon effilochés
		local a = i / 6 * 2 * math.pi
		sew(ARM, 0.17, 0.7 + i % 3 * 0.25, 0.05, math.cos(a) * 0.32, -0.35, math.sin(a) * 0.32, if i % 2 == 0 then navy else night, M.Fabric, 0, i * 6 - 15, "bar")
		sew(THIGH, 0.2, 0.8 + i % 3 * 0.3, 0.05, math.cos(a) * 0.38, -0.3, math.sin(a) * 0.38, night, M.Fabric, 0, i * 5 - 12, "bar")
	end

	-- Chalet : gelé vivant. Stalactites, givre et neige
	local ice, frost, snow = rgb(138, 184, 212), rgb(104, 134, 160), rgb(164, 182, 200)
	local function freeze(...)
		table.insert(DRESS.cabin, { ... })
	end
	for i = -3, 3 do -- la mâchoire et l'arcade gouttent
		freeze(JAW, 0.09, 0.5 + (i * i * 3 % 5) * 0.16, 0.09, i * 0.13, -0.62 - (i * i * 3 % 5) * 0.06, -0.42 + math.abs(i) * 0.08, ice, M.Ice, 0, 0, nil, 0.15)
		freeze(HEAD, 0.07, 0.28 + (i * i % 3) * 0.12, 0.07, i * 0.17, 0.26, -0.78 + math.abs(i) * 0.07, ice, M.Ice, 0, 0, nil, 0.2)
	end
	freeze(HEAD, 1.24, 0.3, 1.4, 0, 0.9, 0.12, snow, M.Snow, 0, 3)
	for _, s in { -1, 1 } do
		for i = 0, 2 do -- neige tassée sur les épaules
			freeze(CHEST, 0.5 - i * 0.06, 0.2, 0.62 - i * 0.08, s * (0.62 + i * 0.24), 1.36 - i * 0.1, 0.08 - i * 0.03, snow, M.Snow, 0, s * (-8 - i * 14))
		end
		for i = 0, 6 do -- des glaçons pendent de chaque côte
			local long = 0.3 + (i * 5 % 4) * 0.17
			freeze(CHEST, 0.07, long, 0.07, s * (0.2 + (i * 3 % 5) * 0.17), 0.75 - i * 0.28 - long / 2, -0.6 + (i * 3 % 5) * 0.07, ice, M.Ice, 0, 0, nil, 0.15)
		end
	end
	for i, limbs in { ARM, FOREARM, THIGH, SHIN } do
		for k = 0, 2 do -- croûte de givre, par plaques fines
			freeze(limbs, 0.4, 0.75 - k * 0.1, 0.4, 0.1 - k * 0.09, 0.9 - k * 0.75, -0.09 + k * 0.05, frost, M.Ice, 0, k * 9 - 9, nil, 0.25)
		end
		for k = 0, 4 do
			freeze(limbs, 0.09, 0.45 + (i + k) % 3 * 0.25, 0.09, 0.16 - k % 3 * 0.16, 0.9 - k * 0.5, 0.26, ice, M.Ice, 8, 0, nil, 0.15)
		end
	end
	-- LA BÊTE D'UN JOUEUR : quatre pattes d'os lui sortent du dos, et trop d'yeux, tous morts
	local tar, horn, claw, dead, wet = rgb(20, 16, 20), rgb(96, 78, 58), rgb(58, 46, 40), rgb(104, 92, 74), rgb(56, 5, 9)
	local function spawn(...)
		table.insert(DRESS.fiend, { ... })
	end
	for i, e in { { 0.27, 0.1, 0.1 }, { 0.13, 0.33, 0.07 }, { 0.4, 0.3, 0.06 }, { 0.26, 0.5, 0.08 }, { 0.08, 0.58, 0.05 }, { 0.47, 0.08, 0.055 } } do
		for _, s in { -1, 1 } do
			local x, y, w = s * (e[1] + i % 2 * 0.02 * s), e[2] + s * 0.03, e[3] * (if s < 0 then 1.15 else 1)
			local z = -0.66 + (x * x) * 0.75 + math.max(0, y - 0.2) * 0.42
			spawn(HEAD, w, w * 0.85, 0.08, x, y, z - 0.01, dead, M.SmoothPlastic, 0, 0)
		end
	end
	for _, s in { -1, 1 } do -- des crocs de chaque côté de la mâchoire
		for i = 0, 2 do
			spawn(JAW, 0.075, 0.5 - i * 0.07, 0.08, s * (0.4 + i * 0.07), -0.42 + i * 0.12, -0.52 + i * 0.2, horn, M.SmoothPlastic, 38 - i * 10, s * (-34 - i * 12))
		end
		spawn(CHEST, 0.5, 1.6, 0.4, s * 0.5, 0.1, -0.5, wet, M.SmoothPlastic, 0, s * 12) -- la poitrine ouverte
		for i = 0, 4 do -- les côtes qui en sortent
			spawn(CHEST, 0.11, 0.95 - i * 0.08, 0.11, s * (0.62 - i * 0.03), 0.8 - i * 0.36, -0.78, horn, M.SmoothPlastic, -38, s * (58 + i * 4))
		end
	end
	for f = -2, 2 do
		spawn({ "LeftHand", "RightHand" }, 0.12, 1.25, 0.12, f * 0.17, -1.5, -0.25, claw, M.SmoothPlastic, 16, f * 7)
	end
	for _, k in { "Back1", "Back2" } do
		local upper, lower = { "Left" .. k .. "Upper", "Right" .. k .. "Upper" }, { "Left" .. k .. "Lower", "Right" .. k .. "Lower" }
		spawn(upper, 0.36, 3.5, 0.36, 0, 0, 0, tar, M.SmoothPlastic, 0, 0)
		spawn(upper, 0.5, 0.55, 0.5, 0, 1.6, 0, horn, M.SmoothPlastic, 0, 0) -- le coude, à nu
		spawn(upper, 0.6, 0.7, 0.6, 0, -1.6, 0, wet, M.SmoothPlastic, 0, 0) -- là où ça a percé la peau
		spawn(lower, 0.26, 3.2, 0.26, 0, -0.2, 0, tar, M.SmoothPlastic, 0, 0)
		spawn(lower, 0.17, 2.2, 0.17, 0, 1.7, 0, horn, M.SmoothPlastic, 0, 0) -- et la pointe
	end
	-- La Bête : pas d'yeux, une crinière d'os, l'échine qui perce
	local raw, bone, tip = rgb(84, 26, 24), rgb(178, 160, 128), rgb(40, 16, 16)
	local function grow(...)
		table.insert(DRESS.beast, { ... })
	end
	for _, s in { -1, 1 } do -- la peau a poussé par-dessus les yeux
		grow(HEAD, 0.46, 0.4, 0.16, s * 0.27, 0.1, -0.6, tip, M.SmoothPlastic, 0, s * 12)
		for k = -2, 2 do -- cousue de travers
			grow(HEAD, 0.035, 0.36 - math.abs(k) * 0.05, 0.05, s * 0.27 + k * 0.075, 0.1, -0.69 + math.abs(k) * 0.02, raw, M.SmoothPlastic, 0, k * 11 + s * 8)
		end
	end
	for row = 0, 2 do -- une crinière d'os, couchée vers l'arrière
		for k = -2, 2 do
			local long = 1.5 - math.abs(k) * 0.22 - row * 0.15
			grow(HEAD, 0.17, long, 0.17, k * 0.27, 0.95 - math.abs(k) * 0.13 - row * 0.3, 0.2 + row * 0.42, if (k + row) % 2 == 0 then bone else tip, M.SmoothPlastic, 48 + row * 14, k * -9)
		end
	end
	for i = 0, 5 do -- l'échine
		grow(CHEST, 0.24, 1.7 - math.abs(i - 2) * 0.22, 0.24, 0, 1.2 - i * 0.44, 0.75, bone, M.SmoothPlastic, 55, 0)
	end
	for f = -2, 2 do
		grow({ "LeftHand", "RightHand" }, 0.1, 0.95, 0.1, f * 0.17, -1.4, -0.2, tip, M.SmoothPlastic, 14, f * 6)
	end
	for f = -2, 2 do
		freeze({ "LeftHand", "RightHand" }, 0.08, 0.6, 0.08, f * 0.17, -1.35, -0.2, ice, M.Ice, 14, f * 6, nil, 0.15)
	end
end

local function dress(rig, lookName)
	for _, d in DRESS[lookName] or {} do
		for _, limb in d[1] do
			local side = if string.find(limb, "^Left") then -1 else 1
			local part = Instance.new("Part")
			part.Name = "Dress"
			part.Size = Vector3.new(d[2], d[3], d[4])
			part.Color = d[8]
			part.Material = d[9]
			part.Anchored = true
			part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
			if d[12] ~= "bar" then
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = part
			end
			part.Transparency = d[13] or 0
			part.Parent = rig.model
			rig.limbs[limb] = rig.limbs[limb] or {}
			table.insert(rig.limbs[limb], {
				part = part,
				offset = CFrame.new(d[5] * side, d[6], d[7]) * CFrame.Angles(math.rad(d[10]), 0, math.rad(d[11] * side)),
				size = part.Size,
				alpha = d[13],
			})
		end
	end
end

function Creature.build(lookName)
	local look = Creature.Looks[lookName] or Creature.Looks.stalker
	local rig = { model = Instance.new("Model"), limbs = {}, size = 1 }
	rig.model.Name = "Creature"
	if Creature.templates then
		local tint = TINTS[lookName] or TINTS.stalker
		for _, limb in LIMBS do
			meshPiece(rig, limb, if limb == "LeftHand" then limb else kindOf(limb), tint)
		end
		meshPiece(rig, "Jaw", "Jaw", tint)
		local bald = lookName == "beast" or lookName == "fiend"
		if not bald then
			meshPiece(rig, "Hair", "Hair", if lookName == "cabin" then look.hair else Color3.new(1, 1, 1))
		end
		-- Deux lueurs au fond des orbites
		for _, s in if bald then {} else { -1, 1 } do
			local eye = Instance.new("Part")
			eye.Name = "Eye"
			eye.Shape = Enum.PartType.Ball
			eye.Color = look.eye
			eye.Material = M.Neon
			eye.Anchored = true
			eye.CanCollide, eye.CanQuery, eye.CanTouch = false, false, false
			eye.Parent = rig.model
			table.insert(rig.limbs.Head, { part = eye, offset = CFrame.new(s * 0.265, 0.1, -0.6), size = Vector3.one * 0.075 })
		end
	else
		for _, limb in LIMBS do
			local kind = kindOf(limb)
			rig.limbs[limb] = sculpt(rig.model, SHAPES[kind], SIZES[kind], look, true)
			for _, piece in rig.limbs[limb] do
				piece.size = piece.part.Size
			end
		end
	end
	dress(rig, lookName)
	Creature.scale(rig, 1)
	Creature.pose(rig, CFrame.new(), 0, 0, 0)
	return rig
end

function Creature.scale(rig, size)
	rig.size = size
	for _, pieces in rig.limbs do
		for _, piece in pieces do
			piece.part.Size = piece.size * size
		end
	end
end

function Creature.show(rig, limb, visible)
	for name, pieces in rig.limbs do
		if name == limb or (limb == "Head" and (name == "Jaw" or name == "Hair")) then
			for _, piece in pieces do
				piece.part.Transparency = if visible then piece.alpha or 0 else 1
			end
		end
	end
end

-- Les pattes du dos, quand le monstre en a. Debout, elles cherchent devant lui ; à quatre pattes, elles courent avec lui.
local function backs(rig, put, chest, stride, down)
	if not rig.limbs.LeftBack1Upper then
		return
	end
	local A = CFrame.Angles
	for name, s in { Left = -1, Right = 1 } do
		for i = 1, 2 do
			local wave = math.sin(stride * 1.3 + i * 1.9 + s) * (if down then 0.3 else 0.12)
			local root = CFrame.new((chest * CFrame.new(s * 0.4, 0.85 - i * 0.6, 0.45)).Position)
			local upper = root * A((if i == 1 then -0.45 else 0.35) + wave, 0, -s * (if down then 0.95 else 0.35 + i * 0.35))
			put(name .. "Back" .. i .. "Upper", upper * CFrame.new(0, 1.7, 0))
			local lower = upper * CFrame.new(0, 3.4, 0) * A(if down then 0 else -0.75, 0, -s * (if down then 1.75 else 1.35 - i * 0.2))
			put(name .. "Back" .. i .. "Lower", lower * CFrame.new(0, 1.7, 0))
		end
	end
end

-- `feet` : position au sol, tournée vers -Z. `stride` : avancement de la marche en radians,
-- `effort` : 0 immobile, 1 course. `reach` : 0 bras ballants, 1 bras tendus vers la proie.
-- `jaw` : 0 bouche fermée, 1 mâchoire décrochée. Renvoie le centre du visage.
function Creature.pose(rig, feet, stride, effort, reach, tilt, jaw)
	local size = rig.size
	local function put(limb, cframe)
		for _, piece in rig.limbs[limb] or {} do
			local at = cframe * piece.offset
			piece.part.CFrame = feet * (at.Rotation + at.Position * size)
		end
	end
	local A = CFrame.Angles
	local open = jaw or 0.12
	local swing = math.sin(stride) * 0.75 * effort
	local lean = -0.42 - 0.15 * effort -- voûté
	local hips = CFrame.new(0, 5.35 - math.abs(math.sin(stride)) * 0.25 * effort, 0) * A(lean * 0.4, 0, math.sin(stride) * 0.05)
	put("LowerTorso", hips)
	local chest = hips * CFrame.new(0, 0.5, 0) * A(lean, swing * 0.2, 0) * CFrame.new(0, 1.45, 0)
	put("UpperTorso", chest)
	backs(rig, put, chest, stride, false)
	local head = chest * CFrame.new(0, 1.35, -0.2) * A(-lean * 1.3, 0, tilt or 0.18) * CFrame.new(0, 1.1, -0.55)
	put("Head", head)
	put("Hair", head)
	put("Jaw", head * CFrame.new(0, -0.3 * open, -0.12 * open) * A(-0.46 * open, 0, 0.09 * open))
	for name, s in { Left = -1, Right = 1 } do
		local arm = chest * CFrame.new(s * 1.05, 0.75, 0) * A(-lean + 0.1 + swing * s * 0.8 + reach * 1.35, 0, s * (0.24 - reach * 0.05))
		put(name .. "UpperArm", arm * CFrame.new(0, -1.2, 0))
		local elbow = arm * CFrame.new(0, -2.4, 0) * A(0.55 + 0.2 * effort - reach * 0.35 + s * 0.08, 0, -s * 0.2)
		put(name .. "LowerArm", elbow * CFrame.new(0, -1.3, 0))
		put(name .. "Hand", elbow * CFrame.new(0, -2.95, 0) * A(0.2 + reach * 0.3, 0, s * 0.12))
		local leg = CFrame.new(s * 0.45, 5.1, 0) * A(-swing * s + 0.12, 0, s * 0.04)
		put(name .. "UpperLeg", leg * CFrame.new(0, -1.2, 0))
		local bend = -0.24 - effort * 0.8 * math.max(0, math.cos(stride) * s)
		local knee = leg * CFrame.new(0, -2.4, 0) * A(bend, 0, 0)
		put(name .. "LowerLeg", knee * CFrame.new(0, -1.25, 0))
		put(name .. "Foot", knee * CFrame.new(0, -2.55, -0.1) * A(-bend - 0.12, 0, 0))
	end
	return feet * (head.Position * size)
end

-- À quatre pattes, coudes et genoux écartés comme une araignée. `stride` : avancement en radians.
-- `twist` : tour de la tête sur elle-même (pi = à l'envers). Renvoie le centre du visage.
function Creature.crawl(rig, feet, stride, tilt, jaw, twist)
	local size = rig.size
	local A = CFrame.Angles
	local function put(limb, cframe)
		for _, piece in rig.limbs[limb] or {} do
			local at = cframe * piece.offset
			piece.part.CFrame = feet * (at.Rotation + at.Position * size)
		end
	end
	local open = jaw or 0.12
	local bob = math.sin(stride * 2) * 0.12
	local hips = CFrame.new(0, 3.5 + bob, 1.7) * A(-1.32, 0, math.sin(stride) * 0.12)
	put("LowerTorso", hips)
	local chest = hips * CFrame.new(0, 0.5, 0) * A(-0.1, 0, math.sin(stride) * -0.2) * CFrame.new(0, 1.45, 0)
	put("UpperTorso", chest)
	backs(rig, put, chest, stride, true)
	local head = chest * CFrame.new(0, 1.5, -0.1) * A(1.42, 0, tilt or 0) * CFrame.new(0, 0.55, -0.75) * A(0, 0, twist or 0)
	put("Head", head)
	put("Hair", head)
	put("Jaw", head * CFrame.new(0, -0.3 * open, -0.12 * open) * A(-0.46 * open, 0, 0.09 * open))
	for name, s in { Left = -1, Right = 1 } do
		local step = math.sin(stride) * s
		local shoulder = (chest * CFrame.new(s * 1.05, 0.75, 0)).Position
		local arm = CFrame.new(shoulder) * A(0, step * 0.55 + s * 0.35, 0) * A(0.25, 0, s * 1.35)
		put(name .. "UpperArm", arm * CFrame.new(0, -1.2, 0))
		local elbow = arm * CFrame.new(0, -2.4, 0) * A(0, 0, -s * 1.22)
		put(name .. "LowerArm", elbow * CFrame.new(0, -1.3, 0))
		put(name .. "Hand", elbow * CFrame.new(0, -2.95, 0) * A(0.9, 0, 0))
		local hip = (hips * CFrame.new(s * 0.45, -0.3, 0)).Position
		local leg = CFrame.new(hip) * A(0, -step * 0.5 - s * 0.45, 0) * A(-0.2, 0, s * 1.28)
		put(name .. "UpperLeg", leg * CFrame.new(0, -1.2, 0))
		local knee = leg * CFrame.new(0, -2.4, 0) * A(0, 0, -s * 1.2)
		put(name .. "LowerLeg", knee * CFrame.new(0, -1.25, 0))
		put(name .. "Foot", knee * CFrame.new(0, -2.55, -0.1))
	end
	return feet * (head.Position * size)
end

return Creature
