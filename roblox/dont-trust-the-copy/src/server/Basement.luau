-- Le sous-sol : une annexe à l'est, un escalier qui descend, deux salles sous la maison,
-- et les passages secrets qui relient des pièces éloignées.
local Props = require(script.Parent.Props)

local Basement = {}

local M = Enum.Material
local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local rgb = Color3.fromRGB
local DARK = rgb(12, 11, 14)

Basement.Floor = -15 -- niveau du sol en bas
local TOP = -3 -- dessous de la dalle
local FIRST, SECOND = Vector3.new(34, -15, 9), Vector3.new(0, -15, 9)

-- Le trou de la cage d'escalier dans la dalle du terrain : un peu plus large que les murs, pour ne pas les traverser
function Basement.ground(part, theme)
	for _, g in { { -200, 51.2, -200, 200 }, { 60.8, 200, -200, 200 }, { 51.2, 60.8, -200, 11.7 }, { 51.2, 60.8, 38.8, 200 } } do
		part("Ground", Vector3.new(g[2] - g[1], 2, g[4] - g[3]), Vector3.new((g[1] + g[2]) / 2, -2, (g[3] + g[4]) / 2), theme.ground, theme.groundMaterial)
	end
end

-- Le gros œuvre d'une salle : piliers, voûtains, briques, dallage, tuyaux et chaînes.
-- `base` est centré sur la salle ; murs à 16,5 studs, plafond à 12.
local function masonry(base, wall, material, style, trim, random)
	local stone = wall:Lerp(DARK, 0.28)
	local light = wall:Lerp(rgb(255, 255, 255), 0.07)
	local G = { ghost = true }
	-- Soubassement humide et assises de pierre
	for _, s in { -1, 1 } do
		base(33, 2.4, 0.05, 0, 1.2, s * 16.47, wall:Lerp(DARK, 0.5), material, G)
		for _, y in { 2.5, 4.4, 6.3, 8.2, 10.1 } do
			base(33, 0.07, 0.04, 0, y, s * 16.46, wall:Lerp(DARK, 0.62), M.SmoothPlastic, G)
		end
		for _ = 1, 20 do -- briques qui ressortent, chacune sa teinte
			local tone = if random:NextNumber() < 0.6 then stone else light
			base(random:NextNumber(1.1, 1.9), 0.72, 0.16, random:NextNumber(-15.5, 15.5), 2.9 + random:NextInteger(0, 9) * 0.95, s * 16.45, tone:Lerp(wall, random:NextNumber(0, 0.5)), material, G)
		end
	end
	-- Piliers et voûtains : la salle a une ossature, plus quatre murs nus
	for _, x in { -9.8, 0, 9.8 } do
		for _, s in { -1, 1 } do
			base(1.5, 0.9, 1.2, x, 0.45, s * 16, stone, material)
			base(1.1, 10.4, 0.8, x, 5.6, s * 16.1, wall, material)
			base(1.6, 0.6, 1.4, x, 10.2, s * 15.9, stone, material, G)
			for i, step in { { 14.9, 10.8 }, { 13.6, 11.2 }, { 11.9, 11.5 } } do
				base(1.1, 0.9, 1.9, x, step[2], s * step[1], wall:Lerp(DARK, i * 0.05), material, { rx = s * (26 - i * 7), ghost = true })
			end
		end
		base(1.2, 0.7, 23, x, 11.6, 0, trim, M.Wood, G)
	end
	for _, s in { -1, 1 } do
		for _, z in { -9.9, 9.9 } do
			base(1.2, 0.9, 1.5, s * 16, 0.45, z, stone, material)
			base(0.8, 11, 1.1, s * 16.1, 5.9, z, wall, material)
		end
	end
	-- Solives entre les voûtains
	for i = -7, 7 do
		if i % 2 ~= 0 then
			base(33, 0.3, 0.4, 0, 11.75, i * 2, trim:Lerp(DARK, 0.4), M.Wood, G)
		end
	end
	-- Dallage usé
	for i = -2, 2 do
		base(0.09, 0.02, 33, i * 6.4, 0.02, 0, DARK, M.SmoothPlastic, G)
		base(33, 0.02, 0.09, 0, 0.02, i * 6.4, DARK, M.SmoothPlastic, G)
	end
	for _ = 1, 6 do
		base(6.2, 0.02, 6.2, random:NextInteger(-2, 2) * 6.4 - 3.2, 0.015, random:NextInteger(-2, 2) * 6.4 - 3.2, style.floor:Lerp(if random:NextNumber() < 0.5 then DARK else light, 0.22), style.floorMaterial, G)
	end
	-- Un tuyau descend, sa vanne, et la rouille qui a coulé dessous
	local rust = rgb(112, 62, 44)
	base(10.4, 0.5, 0.5, 12.6, 5.2, -15.7, rust, M.CorrodedMetal, { shape = CYL, rz = 90, ghost = true })
	for _, y in { 2, 7.6 } do
		base(0.35, 0.8, 0.8, 12.6, y, -15.7, rgb(80, 82, 84), M.CorrodedMetal, { shape = CYL, rz = 90, ghost = true })
	end
	base(0.2, 1.7, 1.7, 12.6, 4.6, -15.1, rgb(134, 34, 28), M.CorrodedMetal, { shape = CYL, ry = 90, ghost = true })
	base(1.5, 0.03, 0.9, 12.6, 0.05, -15.2, rust:Lerp(DARK, 0.4), M.SmoothPlastic, G)
	-- Chaînes qui pendent, de longueurs différentes, et un crochet
	for c, at in { { -5.2, 6.6, 7 }, { 4.6, -6.2, 5 }, { 6.6, 5.4, 9 } } do
		for i = 0, at[3] - 1 do
			base(0.09, 0.62, 0.3, at[1], 11.2 - i * 0.52, at[2], rgb(92, 88, 84), M.CorrodedMetal, { ry = i % 2 * 90, ghost = true })
		end
		if c ~= 2 then
			base(0.14, 0.9, 0.14, at[1], 11.2 - at[3] * 0.52 - 0.2, at[2], rgb(120, 116, 110), M.Metal, { rz = 34, ghost = true })
		end
	end
	-- Un câble électrique mal accroché
	for i = 0, 7 do
		local x = -14 + i * 4
		base(4.1, 0.08, 0.08, x, 9.6 + math.abs((i % 4) - 1.5) * 0.35, 16.3, DARK, M.SmoothPlastic, { rz = if i % 4 < 2 then -9 else 9, ghost = true })
	end
end

local function flame(add, x, y, z, color)
	local tip = add(0.2, 0.36, 0.2, x, y, z, color, M.Neon, { shape = BALL, ghost = true })
	return tip
end

local function glow(part, color, range, brightness)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = color, range, brightness, true
	light.Parent = part
end

-- ===== Ce qu'on trouve au centre de la salle du fond =====
local centers = {}

-- Chalet : deux cercles à la craie, des bougies, et une chaise vide tournée vers toi
function centers.cabin(add)
	local chalk = rgb(150, 146, 136)
	for i = 0, 23 do
		local a = i / 24 * 2 * math.pi
		for _, r in { 4.6, 3 } do
			add(r * 0.27, 0.04, 0.1, math.cos(a) * r, 0.04, math.sin(a) * r, chalk, M.SmoothPlastic, { ry = -math.deg(a) + 90, ghost = true })
		end
	end
	for i = 0, 4 do
		local a = i / 5 * 2 * math.pi
		local x, z = math.cos(a) * 4.5, math.sin(a) * 4.5
		local h = 0.5 + i % 3 * 0.25
		add(h, 0.34, 0.34, x, h / 2, z, rgb(196, 184, 156), M.SmoothPlastic, { shape = CYL, rz = 90, ghost = true })
		local tip = flame(add, x, h + 0.22, z, rgb(255, 150, 60))
		if i == 0 or i == 3 then
			glow(tip, rgb(255, 130, 50), 13, 0.9)
		end
	end
	local wood = rgb(48, 33, 25)
	add(2, 0.2, 2, 0, 2, 0, wood, M.Wood, { ry = 180 })
	add(2, 2.8, 0.2, 0, 3.5, 0.9, wood, M.Wood)
	for _, x in { -0.85, 0.85 } do
		for _, z in { -0.85, 0.85 } do
			add(0.2, 2, 0.2, x, 1, z, wood, M.Wood)
		end
	end
end

-- École : des petites chaises en cercle, toutes occupées par un cartable, sauf une
function centers.school(add)
	for i = 0, 6 do
		local a = i / 7 * 2 * math.pi
		local x, z, turn = math.cos(a) * 4.4, math.sin(a) * 4.4, math.deg(-a) - 90
		local tone = if i == 2 then rgb(120, 32, 32) else rgb(92, 108, 112)
		add(1.3, 0.14, 1.3, x, 1.3, z, tone, M.SmoothPlastic, { ry = turn })
		add(1.3, 1.2, 0.14, math.cos(a) * 5, 2.1, math.sin(a) * 5, tone, M.SmoothPlastic, { ry = turn, ghost = true })
		for _, s in { -0.5, 0.5 } do
			add(0.1, 1.3, 1.1, x - math.sin(a) * s, 0.65, z + math.cos(a) * s, rgb(70, 74, 78), M.Metal, { ry = turn, ghost = true })
		end
		if i ~= 2 then
			add(1, 1.2, 0.6, x, 2, z, Color3.fromHSV((i * 0.17) % 1, 0.4, 0.28), M.Fabric, { ry = turn, ghost = true })
		end
	end
	-- Dessins d'enfants au sol, tous le même grand personnage noir
	for i = 0, 6 do
		local a = i * 2.4
		local x, z = math.cos(a) * (1 + i * 0.25), math.sin(a) * (1 + i * 0.25)
		add(1.1, 0.02, 1.5, x, 0.03 + i * 0.004, z, rgb(214, 208, 190), M.SmoothPlastic, { ry = i * 50, ghost = true })
		add(0.16, 0.02, 0.9, x, 0.06, z, DARK, M.SmoothPlastic, { ry = i * 50, ghost = true })
	end
	local tip = add(0.5, 0.5, 0.5, 0, 9, 0, rgb(255, 214, 150), M.Neon, { shape = BALL, ghost = true })
	add(0.08, 3, 0.08, 0, 10.6, 0, DARK, M.Metal, { ghost = true })
	glow(tip, rgb(255, 200, 130), 15, 0.9)
end

-- Hôpital : un fauteuil à sangles sous une lampe d'opération
function centers.hospital(add)
	local leather, steel = rgb(70, 40, 34), rgb(120, 126, 130)
	add(2.4, 0.5, 2.6, 0, 2.2, 0, leather, M.Fabric)
	add(2.4, 3.8, 0.5, 0, 4.1, 1.5, leather, M.Fabric, { rx = 12 })
	add(2, 0.4, 2.2, 0, 1.4, -2, leather, M.Fabric, { rx = -34 })
	add(1.1, 2, 1.1, 0, 1, 0, steel, M.CorrodedMetal)
	add(3.4, 0.2, 3.4, 0, 0.1, 0, steel, M.CorrodedMetal)
	for _, s in { -1, 1 } do
		add(0.5, 0.3, 2.4, s * 1.5, 3.1, -0.1, leather, M.Fabric)
		for _, z in { -0.8, 0.5 } do
			add(0.7, 0.42, 0.24, s * 1.5, 3.15, z, rgb(178, 164, 132), M.Fabric, { ghost = true })
		end
	end
	add(2.7, 0.3, 0.7, 0, 4.2, 1.2, rgb(178, 164, 132), M.Fabric, { rx = 12, ghost = true })
	add(0.12, 2.2, 0.12, 0, 11, 0.4, steel, M.Metal, { ghost = true })
	add(0.6, 3, 3, 0, 9.8, 0.4, rgb(150, 158, 160), M.Metal, { shape = CYL, rz = 90, ghost = true })
	local lens = add(0.1, 2.2, 2.2, 0, 9.46, 0.4, rgb(196, 226, 235), M.Neon, { shape = CYL, rz = 90, ghost = true })
	glow(lens, rgb(196, 226, 235), 15, 0.9)
	add(5, 0.03, 3.4, 1.4, 0.03, -2.6, rgb(38, 30, 30), M.SmoothPlastic, { shape = BALL, ghost = true })
end

-- `tools` : { part, light, practical, hide, sign } fournis par MapBuilder
function Basement.build(arena, theme, tools)
	local folder, style, part = arena.folder, theme.basement, tools.part
	local floorY = Basement.Floor
	local wall, material = style.wall, style.wallMaterial
	-- Pavé donné par ses bornes
	local function block(name, x1, x2, y1, y2, z1, z2, color, kind)
		return part(name, Vector3.new(x2 - x1, y2 - y1, z2 - z1), Vector3.new((x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2), color, kind)
	end

	-- ===== Annexe et cage d'escalier =====
	block("Floor", 51, 60.5, -1, 0, 30, 38.5, style.floor, style.floorMaterial) -- palier du haut
	block("Floor", 51, 61.5, floorY - 1, floorY, 0, 39, style.floor, style.floorMaterial)
	block("Wall", 60.5, 61.5, floorY, 12, 12, 39.5, wall, material)
	block("Wall", 60.5, 61.5, floorY, TOP, 0, 12, wall, material)
	block("Wall", 51, 60.5, floorY, 12, 38.5, 39.5, wall, material)
	block("Wall", 51.5, 60.5, TOP, 12, 11, 12, wall, material)
	block("Wall", 51, 60.5, floorY, TOP, -0.5, 0.5, wall, material)
	block("Wall", 50.5, 51.5, floorY, 0, 9, 38.5, wall, material) -- sous le mur de la maison
	block("Lintel", 50.5, 51.5, -6, TOP, 0.5, 9, wall, material)
	block("BasementCeiling", 51, 60.5, TOP - 0.2, TOP, 0, 11, style.ceiling, M.Concrete)
	block("AnnexRoof", 50.5, 62, 12, 13, 10.5, 40, theme.ceiling, theme.ceilingMaterial)
	local add = Props.maker(folder, CFrame.new())
	-- Les marches se voient, une rampe invisible porte les joueurs et les bots
	local STEPS = 21
	for i = 0, STEPS - 1 do
		local top = -(i + 0.5) * 15 / STEPS
		add(9, top - floorY, 1, 56, (top + floorY) / 2, 29.5 - i, style.floor:Lerp(DARK, (i % 2) * 0.12), style.floorMaterial, { ghost = true, name = "Step" })
	end
	local slope = math.atan2(15, 21)
	add(9, 1, 25.9, 56, -7.5 - 0.5 * math.cos(slope), 19.5 + 0.5 * math.sin(slope), DARK, style.floorMaterial, { rx = -math.deg(slope), alpha = 1, name = "Ramp" })
	for _, x in { 51.9, 60.1 } do -- mains courantes
		add(0.2, 0.2, 25.8, x, -4.4, 19.5, theme.trim, M.Metal, { rx = -math.deg(slope), ghost = true })
	end
	-- La descente : nez de marche clairs, potelets, piliers et une veilleuse à mi-chemin
	local pale = style.floor:Lerp(rgb(255, 255, 255), 0.12)
	for i = 0, STEPS - 1 do
		local top = -(i + 0.5) * 15 / STEPS
		add(9, 0.1, 0.16, 56, top + 0.02, 29.06 - i, pale, style.floorMaterial, { ghost = true })
		if i % 4 == 1 then
			for _, x in { 51.9, 60.1 } do
				add(0.14, 3.1, 0.14, x, top + 1.5, 29.5 - i, theme.trim, M.Metal, { ghost = true })
			end
		end
	end
	for _, z in { 12.6, 20, 27.4 } do
		for _, x in { 51.8, 60.2 } do
			local height = if z < 13 then 10 else 24
			add(0.7, height, 1.1, x, floorY + height / 2, z, wall:Lerp(DARK, 0.2), material, { ghost = true })
		end
	end
	for _, y in { -12, -9, -6, -3, 0, 3, 6 } do
		for _, x in { 51.53, 60.47 } do
			add(0.05, 0.07, 26, x, y, 25, wall:Lerp(DARK, 0.6), M.SmoothPlastic, { ghost = true })
		end
	end
	tools.practical(CFrame.new(60, -0.5, 18.4) * CFrame.Angles(0, math.pi / 2, 0))
	tools.light(Vector3.new(56, 10.6, 34), 22)
	tools.light(Vector3.new(56, -5.4, 4.5), 20)

	-- ===== Les deux salles =====
	block("Wall", 50.5, 51.5, floorY, TOP, -8, 0.5, wall, material)
	for _, z in { -8.5, 25.5 } do
		block("Wall", -17.5, 51.5, floorY, TOP, z, z + 1, wall, material)
	end
	block("Wall", -17.5, -16.5, floorY, TOP, -8, 26, wall, material)
	block("Wall", 16.5, 17.5, floorY, TOP, -8, 5, wall, material)
	block("Wall", 16.5, 17.5, floorY, TOP, 13, 26, wall, material)
	block("Lintel", 16.5, 17.5, -5.5, TOP, 5, 13, wall, material)
	block("Floor", -17, 51, floorY - 1, floorY, -8, 26, style.floor, style.floorMaterial)
	block("BasementCeiling", -17, 51, TOP - 0.3, TOP, -8, 26, style.ceiling, M.Concrete)

	local random = Random.new(23)
	for index, center in { FIRST, SECOND } do
		local key = style.keys[index]
		table.insert(arena.rooms, { key = key, center = center })
		local base = Props.maker(folder, CFrame.new(center))
		masonry(base, wall, material, style, theme.trim, random)
		-- Tuyaux, flaques et gravats
		for i, z in { -14.8, -14 } do
			base(33, 0.45, 0.45, 0, 10.6 - i * 0.3, z, if i == 1 then rgb(110, 64, 48) else rgb(84, 90, 92), M.CorrodedMetal, { shape = CYL, ghost = true })
		end
		for _ = 1, 4 do
			local w = random:NextNumber(2, 5)
			base(w, 0.03, w * 0.7, random:NextNumber(-12, 12), 0.02, random:NextNumber(-12, 12), style.floor:Lerp(DARK, 0.5), M.Glass, { shape = BALL, ghost = true, alpha = 0.3, shine = 0.1 })
		end
		for _ = 1, 10 do
			local w = random:NextNumber(0.2, 0.7)
			base(w, w * 0.6, w, random:NextNumber(-15, 15), w * 0.3, random:NextNumber(-15, 15), wall, material, { ry = random:NextNumber(0, 90), ghost = true })
		end
		-- Traits comptés sur le mur : quelqu'un a attendu ici longtemps
		for i = 0, 13 do
			base(0.07, 0.9, 0.05, 5 + i * 0.32 + math.floor(i / 5) * 0.3, 5.4, -16.46, rgb(190, 186, 176), M.SmoothPlastic, { rz = if i % 5 == 4 then 58 else random:NextNumber(-6, 6), ghost = true })
		end
		-- Meubles dans trois coins, une cachette dans le quatrième
		local corners = { { -1, 1 }, { 1, 1 }, { 1, -1 }, { -1, -1 } }
		for c, corner in corners do
			local origin = CFrame.new(center + Vector3.new(corner[1] * 12.5, 0, corner[2] * 12.5)) * CFrame.Angles(0, if corner[2] < 0 then math.pi else 0, 0)
			local prop = style.props[index][c]
			if c == 2 then
				tools.hide(origin)
			elseif prop then
				Props[prop](Props.maker(folder, origin), index * 7 + c)
			end
		end
		tools.light(center + Vector3.new(if index == 1 then 0 else -9, 10.4, if index == 1 then 0 else 9), 24)
		-- Une veilleuse sur un pilier de chaque mur, et la brume qui traîne au sol
		for _, s in { -1, 1 } do
			tools.practical(CFrame.new(center + Vector3.new(0, 7.2, s * 15.5)) * CFrame.Angles(0, if s < 0 then math.pi else 0, 0))
		end
		local air = base(26, 1, 26, 0, 0.8, 0, DARK, M.SmoothPlastic, { alpha = 1, ghost = true, name = "Mist" })
		air.CanQuery = false
		local mist = Instance.new("ParticleEmitter")
		mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
		mist.Color = ColorSequence.new(theme.fogColor)
		mist.Size = NumberSequence.new(5)
		mist.Transparency = NumberSequence.new(0.93)
		mist.Lifetime = NumberRange.new(7)
		mist.Speed = NumberRange.new(0.4)
		mist.Rate = 5
		mist.Parent = air
		tools.sign(key, center + Vector3.new(0, 8.4, 0))
		for _, o in { { 7.6, 0 }, { 0, 7.6 } } do
			table.insert(arena.fuseSpots, center + Vector3.new(o[1], 1.5, o[2]))
		end
		table.insert(arena.batterySpots, center + Vector3.new(0, 0.4, -7.6))
	end
	centers[arena.id](Props.maker(folder, CFrame.new(SECOND)))
	arena.cellar = SECOND + Vector3.new(7.6, 3.5, 0) -- où le Traqueur emporte ses proies
	arena.heavySpot = SECOND + Vector3.new(-8.5, 1.5, 0)

	-- ===== Passages secrets : une trappe basse, au pied du mur nord, à gauche de la porte =====
	for index, pair in { { arena.rooms[1].center, arena.rooms[6].center }, { arena.rooms[7].center, SECOND } } do
		local passage = { ends = {} }
		for side, center in pair do
			local origin = CFrame.new(center + Vector3.new(-6.4, 0, -16.45)) * CFrame.Angles(0, math.pi, 0)
			local put = Props.maker(folder, origin)
			local underground = center.Y < -4
			local tone = if underground then wall else theme.wall
			local kind = if underground then material else theme.wallMaterial
			put(3.3, 4.3, 0.1, 0, 2.25, -0.02, DARK, M.SmoothPlastic, { ghost = true })
			local panel = put(3.1, 4.1, 0.24, 0, 2.2, -0.16, tone:Lerp(DARK, 0.12), kind, { ghost = true, name = "SecretPanel" })
			-- Indices discrets : rayures au sol en arc de cercle, et des doigts sur le panneau
			for i = 0, 5 do
				put(0.7, 0.02, 0.07, -1.5 + i * 0.55, 0.13, -1.1 - math.sin(i / 5 * math.pi) * 0.7, rgb(150, 138, 120), M.SmoothPlastic, { ry = -28 + i * 11, ghost = true })
			end
			for i = 0, 3 do
				put(0.06, 0.9, 0.03, 0.9 + i * 0.16, 2.5 - i * 0.05, -0.3, DARK, M.SmoothPlastic, { rz = 6, ghost = true })
			end
			passage.ends[side] = {
				panel = panel,
				closed = panel.CFrame,
				open = panel.CFrame * CFrame.new(2.7, 0, 0.1),
				exit = origin * CFrame.new(0, 3.2, -3.4),
			}
		end
		-- Pendant la traversée, le joueur attend dans la terre, hors de portée de tout
		passage.inside = CFrame.new(-120 - index * 30, -60, 0)
		table.insert(arena.passages, passage)
	end
end

return Basement
