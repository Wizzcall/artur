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

-- `tools` : { part, door, light, hide } fournis par MapBuilder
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
		-- Poutres, tuyaux, flaques et gravats
		for _, x in { -8.5, 8.5 } do
			base(1, 0.9, 33, x, 11.2, 0, theme.trim, theme.trimMaterial, { ghost = true })
		end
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
		tools.sign(key, center + Vector3.new(0, 8.4, 0))
		for _, o in { { 7.6, 0 }, { 0, 7.6 } } do
			table.insert(arena.fuseSpots, center + Vector3.new(o[1], 1.5, o[2]))
		end
		table.insert(arena.batterySpots, center + Vector3.new(0, 0.4, -7.6))
	end
	centers[arena.id](Props.maker(folder, CFrame.new(SECOND)))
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
