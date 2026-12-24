--[[
	StadiumArchitect (ModuleScript) — ServerScriptService/StadiumArchitect
	Les grands stades, un par mode de jeu (appelé par StadiumDecor quand le stade a un champ "architect") :
	  Nova     Match 5 contre 5        deux anneaux, toit blanc à nervures lumineuses, cube vidéo suspendu
	  Cauldron Carrière, match entier  quatre tribunes séparées, tours de brique, toits en tôle, pylônes
	  Volcano  Carrière, moments forts cuvette noire et raide, cratère de roche et coulées de lave
	  Coliseum Championnat des clubs   pierre claire, arcade antique au sommet, colonnes et étendards
	  Crown    Coupe du week-end       trois anneaux noir et or, couronne de pointes, faisceaux, trophées géants
	  Academy  Entraînement            campus : tribune, terrains annexes, bâtiment de verre, arbres, collines
	  Skyline  Parcours                terrain posé sur un gratte-ciel, au milieu des tours

	Les tribunes suivent un rectangle aux angles arrondis : ring(shape, d) donne ses segments à la distance d.
	Tout est décoratif : le jeu est fermé par les murs invisibles de FieldBuilder.
	Chaque rangée de sièges porte l'étiquette "URFCrowdRow" : le public est généré chez le joueur (StadiumFX).
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Modules.Config)

local StadiumArchitect = {}

local rgb = Color3.fromRGB
local BLACK, WHITE = rgb(0, 0, 0), rgb(245, 245, 245)
local M = Enum.Material

local parent, origin -- dossier et centre du stade en construction

---------------------------------------------------------------- Briques

local function part(name, size, cframe, color, material, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.Color = color
	p.Material = material or M.SmoothPlastic
	for key, value in props or {} do
		p[key] = value
	end
	p.CFrame = CFrame.new(origin) * cframe
	p.Parent = parent
	return p
end

local function cylinder(name, height, diameter, position, color, material, props)
	props = props or {}
	props.Shape = Enum.PartType.Cylinder
	return part(
		name,
		Vector3.new(height, diameter, diameter),
		CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2),
		color,
		material,
		props
	)
end

local function ball(name, diameter, position, color, material, props)
	props = props or {}
	props.Shape = Enum.PartType.Ball
	return part(name, Vector3.one * diameter, CFrame.new(position), color, material, props)
end

local function lamp(position, color, range, brightness)
	local holder = part("StandLight", Vector3.one, CFrame.new(position), WHITE, nil, { Transparency = 1 })
	local l = Instance.new("PointLight")
	l.Range, l.Brightness, l.Color, l.Shadows = range, brightness, color, false
	l.Parent = holder
	CollectionService:AddTag(l, "URFLight")
end

---------------------------------------------------------------- Anneau

--[[
	shape = { ax, az, r, corner = nombre de segments par angle (0 = angles ouverts) }
	Renvoie { { cframe (face vers le terrain), length, kind = "Long"|"End"|"Corner", side = "Home"|"Away", index } }
]]
local function ring(shape, d)
	local list = {}
	local lx, lz, r = shape.ax - shape.r, shape.az - shape.r, shape.r + d
	local function add(x, z, nx, nz, length, kind)
		local position = Vector3.new(x, 0, z)
		table.insert(list, {
			cframe = CFrame.lookAt(position, position - Vector3.new(nx, 0, nz)),
			length = length,
			kind = kind,
			side = x < 0 and "Home" or "Away",
			index = #list + 1,
		})
	end
	for _, s in { 1, -1 } do
		add(-lx / 2, s * (shape.az + d), 0, s, lx, "Long")
		add(lx / 2, s * (shape.az + d), 0, s, lx, "Long")
		add(s * (shape.ax + d), 0, s, 0, lz * 2, "End")
	end
	if shape.corner > 0 then
		local step = math.pi / 2 / shape.corner
		local length = 2 * r * math.tan(step / 2) + 0.2
		for _, sx in { 1, -1 } do
			for _, sz in { 1, -1 } do
				for i = 1, shape.corner do
					local a = (i - 0.5) * step
					local nx, nz = sx * math.cos(a), sz * math.sin(a)
					add(sx * lx + nx * r, sz * lz + nz * r, nx, nz, length, "Corner")
				end
			end
		end
	end
	return list
end

-- Anneau de blocs : height et depth fixes, en haut du bloc = y
local function band(shape, d, y, height, depth, color, material, props, only)
	for _, segment in ring(shape, d) do
		if not only or segment.kind == only then
			part(
				"Band",
				Vector3.new(segment.length, height, depth),
				segment.cframe + Vector3.new(0, y - height / 2, 0),
				typeof(color) == "function" and color(segment) or color,
				material,
				props
			)
		end
	end
end

--[[
	Un étage de tribune. t = { d (distance du premier rang), y, rows, rise, run, seats(row, segment) → couleur, far }
	Renvoie la distance et la hauteur du dernier rang.
]]
local function tier(shape, t)
	for row = 1, t.rows do
		local top = t.y + row * t.rise
		for _, segment in ring(shape, t.d + (row - 0.5) * t.run) do
			if not t.skip or not t.skip(segment) then
				local height = t.rise + 0.8
				local seat = part(
					"CrowdRow",
					Vector3.new(segment.length, height, t.run + 0.1),
					segment.cframe + Vector3.new(0, top - height / 2, 0),
					t.seats(row, segment)
				)
				-- Premiers rangs : la caméra du match ne passe pas au travers
				seat.CanQuery = not t.far and row <= 5
				seat:SetAttribute("Side", segment.side)
				seat:SetAttribute("Far", t.far == true)
				CollectionService:AddTag(seat, "URFCrowdRow")
			end
		end
	end
	return t.d + t.rows * t.run, t.y + t.rows * t.rise
end

-- Toit : plaques inclinées de la distance `from` à `to`
local function roof(shape, from, to, y, tilt, color, material, only)
	local depth = to - from
	for _, segment in ring(shape, to) do
		if not only or only(segment) then
			local inner = segment.cframe * CFrame.new(0, 0, -depth / 2)
			part(
				"Roof",
				Vector3.new(segment.length + 1, 1.2, depth),
				(inner + Vector3.new(0, y, 0)) * CFrame.Angles(math.rad(tilt), 0, 0),
				color,
				material
			)
		end
	end
end

-- Appelle fn(cframe, i) tous les `spacing` studs le long de l'anneau
local function along(shape, d, spacing, fn)
	local index = 0
	for _, segment in ring(shape, d) do
		local count = math.max(1, math.floor(segment.length / spacing + 0.5))
		for i = 1, count do
			index += 1
			fn(
				segment.cframe * CFrame.new(-segment.length / 2 + (i - 0.5) * segment.length / count, 0, 0),
				index,
				segment
			)
		end
	end
end

local function letters(position, size, text, color, font)
	local board = part("Sign", size, position, rgb(16, 18, 26))
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 14
	gui.LightInfluence = 0
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = font or Enum.Font.Oswald
	label.TextScaled = true
	label.TextColor3 = color
	label.Text = text
	label.Parent = gui
	return board
end

-- Tunnel des joueurs et bancs de touche, côté -Z
local function touchline(color)
	local z = -(Config.Field.Width / 2 + Config.Field.SideMargin + 5)
	for side = -1, 1, 2 do
		part("DugoutBack", Vector3.new(24, 5, 0.4), CFrame.new(side * 34, 2.5, z - 2), color)
		part(
			"DugoutRoof",
			Vector3.new(24, 0.3, 4),
			CFrame.new(side * 34, 5.1, z - 0.4),
			WHITE,
			M.Glass,
			{ Transparency = 0.35 }
		)
		part("Bench", Vector3.new(22, 1, 1.4), CFrame.new(side * 34, 1.4, z - 1), rgb(30, 34, 44))
	end
end

-- Cube vidéo suspendu au-dessus du rond central
local function videoCube(tools, y, color)
	for index = 0, 3 do
		local wide = index % 2 == 0
		local size = Vector3.new(wide and 44 or 30, 20, 1)
		local offset = CFrame.Angles(0, index * math.pi / 2, 0) * CFrame.new(0, y, wide and -15 or -22)
		tools.scoreboard(parent, CFrame.new(origin) * offset, size)
	end
	part("CubeTop", Vector3.new(46, 1.5, 32), CFrame.new(0, y + 10.7, 0), color, M.Neon)
	part("CubeBottom", Vector3.new(46, 1.5, 32), CFrame.new(0, y - 10.7, 0), color, M.Neon)
end

---------------------------------------------------------------- Les stades

local BUILD = {}

function BUILD.Nova(tools)
	local shape = { ax = 131, az = 86, r = 44, corner = 3 }
	local navy, blue, ice = rgb(38, 62, 124), rgb(52, 112, 216), rgb(214, 228, 250)
	local function seats(row, segment)
		local wave = (row + segment.index * 3) % 9
		return wave == 0 and ice or wave < 4 and blue or navy
	end
	band(shape, 0, 3.2, 3.2, 0.6, rgb(30, 120, 255), M.Neon)
	local d, y = tier(shape, { d = 1, y = 3, rows = 12, rise = 2.5, run = 3.6, seats = seats })
	band(shape, d - 0.5, y + 6, 6, 1, rgb(24, 28, 40), M.SmoothPlastic)
	band(shape, d - 1.2, y + 4.4, 2.4, 0.3, rgb(70, 200, 255), M.Neon)
	local d2, y2 = tier(shape, { d = d - 4, y = y + 7, rows = 15, rise = 3.2, run = 3.6, seats = seats, far = true })
	band(shape, d2 + 1, y2 + 14, 14, 1, rgb(20, 24, 36), M.Glass, { Transparency = 0.25 })
	-- Toit blanc en porte-à-faux, cerclé de lumière, avec une nervure tous les 28 studs
	local inner = d2 - 46
	roof(shape, inner, d2 + 8, y2 + 17, -5, rgb(232, 238, 246), M.SmoothPlastic)
	band(shape, inner, y2 + 15.4, 2, 1.6, rgb(90, 210, 255), M.Neon)
	along(shape, d2 + 8, 28, function(cframe)
		part(
			"Rib",
			Vector3.new(0.8, 0.5, 54),
			(cframe * CFrame.new(0, 0, -27) + Vector3.new(0, y2 + 16, 0)) * CFrame.Angles(math.rad(-5), 0, 0),
			rgb(120, 220, 255),
			M.Neon
		)
	end)
	videoCube(tools, 74, rgb(70, 200, 255))
	for index = 0, 9 do
		local a = index / 10 * math.pi * 2
		lamp(Vector3.new(math.cos(a) * 170, y + 24, math.sin(a) * 125), rgb(210, 230, 255), 60, 1.4)
	end
	touchline(blue)
end

function BUILD.Cauldron(tools)
	-- Angles ouverts : quatre tribunes, comme les vieux stades de quartier
	local shape = { ax = 131, az = 88, r = 20, corner = 0 }
	local red, cream, brick = rgb(150, 26, 32), rgb(236, 224, 200), rgb(140, 66, 48)
	local function seats(row, segment)
		if segment.kind == "End" then
			return row % 2 == 0 and red or cream
		end
		return row % 6 == 0 and cream or red
	end
	band(shape, 0, 4, 4, 1, brick, M.SmoothPlastic)
	local d, y = tier(shape, { d = 1, y = 3, rows = 11, rise = 2.3, run = 3.6, seats = seats })
	band(shape, d, y + 7, 7, 1, brick, M.SmoothPlastic)
	local d2, y2 = tier(shape, { d = d - 3, y = y + 7, rows = 10, rise = 3, run = 3.6, seats = seats, far = true })
	band(shape, d2 + 1, y2 + 14, 14, 1.4, brick, M.SmoothPlastic)
	roof(shape, d2 - 38, d2 + 5, y2 + 15, 7, rgb(74, 82, 92), M.SmoothPlastic)
	along(shape, d2 - 22, 40, function(cframe)
		cylinder(
			"RoofPillar",
			y2 + 12,
			1.4,
			(cframe + Vector3.new(0, (y2 + 12) / 2, 0)).Position,
			rgb(230, 230, 225),
			M.Metal
		)
	end)
	-- Fronton de chaque tribune
	along(shape, d2 - 38, 60, function(cframe, index)
		letters(
			cframe + Vector3.new(0, y2 + 11, 0),
			Vector3.new(44, 5, 0.6),
			index % 2 == 0 and "LE CHAUDRON" or "ICI C'EST CHEZ NOUS",
			cream,
			Enum.Font.Oswald
		)
	end)
	-- Tours d'angle en brique, horloge et pylône
	for _, sx in { 1, -1 } do
		for _, sz in { 1, -1 } do
			local base = Vector3.new(sx * 158, 0, sz * 116)
			part("Tower", Vector3.new(26, 78, 26), CFrame.new(base + Vector3.new(0, 39, 0)), brick, M.SmoothPlastic)
			part("TowerBelt", Vector3.new(27, 2, 27), CFrame.new(base + Vector3.new(0, 50, 0)), cream, M.SmoothPlastic)
			part("TowerTop", Vector3.new(29, 3, 29), CFrame.new(base + Vector3.new(0, 79, 0)), cream, M.SmoothPlastic)
			local face = CFrame.lookAt(base + Vector3.new(0, 63, 0), Vector3.new(0, 63, 0))
			part(
				"Clock",
				Vector3.new(0.6, 14, 14),
				face * CFrame.new(0, 0, -18.4) * CFrame.Angles(0, math.pi / 2, 0),
				cream,
				nil,
				{
					Shape = Enum.PartType.Cylinder,
				}
			)
			part("Hand", Vector3.new(0.7, 6, 0.4), face * CFrame.new(0, 2, -19), BLACK)
			part("Hand", Vector3.new(4.5, 0.7, 0.4), face * CFrame.new(2, 0, -19), BLACK)
			part("Mast", Vector3.new(2, 40, 2), CFrame.new(base + Vector3.new(0, 100, 0)), rgb(70, 74, 84), M.Metal)
			tools.floodlight(
				parent,
				CFrame.lookAt(origin + base + Vector3.new(0, 122, 0), origin),
				Vector3.new(22, 12, 1.5)
			)
		end
	end
	touchline(red)
end

function BUILD.Volcano(tools)
	local shape = { ax = 150, az = 128, r = 108, corner = 6 }
	local ash, coal, lava = rgb(104, 84, 78), rgb(72, 58, 58), rgb(255, 84, 20)
	local d, y = tier(shape, {
		d = 1,
		y = 3,
		rows = 24,
		rise = 3.5,
		run = 3.4,
		seats = function(row, segment)
			-- Coulées de sièges rouges qui descendent du cratère
			local flow = (segment.index * 7) % 5
			if flow < 2 and row > 6 + flow * 5 then
				return row > 17 and rgb(255, 120, 30) or rgb(214, 52, 28)
			end
			return row % 2 == 0 and ash or coal
		end,
	})
	band(shape, 0, 3.4, 3.4, 1, lava, M.Neon)
	-- Parvis de roche entre la pelouse et le premier rang
	local rng = Random.new(4)
	along(shape, d + 6, 17, function(cframe, index)
		local height = rng:NextNumber(26, 62)
		local tilt = CFrame.Angles(
			math.rad(rng:NextNumber(4, 22)),
			math.rad(rng:NextNumber(-30, 30)),
			math.rad(rng:NextNumber(-14, 14))
		)
		part(
			"Crater",
			Vector3.new(rng:NextNumber(18, 28), height, rng:NextNumber(14, 22)),
			(cframe + Vector3.new(0, y + height / 2 - 14, 0)) * tilt,
			index % 3 == 0 and rgb(138, 104, 84) or rgb(106, 82, 72),
			M.SmoothPlastic
		)
		if index % 3 == 0 then
			part(
				"LavaVein",
				Vector3.new(rng:NextNumber(2, 4), height * 0.8, 1),
				(cframe * CFrame.new(rng:NextNumber(-4, 4), 0, -14) + Vector3.new(0, y + height * 0.4 - 6, 0)) * tilt,
				lava,
				M.Neon
			)
		end
	end)
	for index = 0, 9 do
		local a = index / 10 * math.pi * 2
		lamp(Vector3.new(math.cos(a) * 185, 60, math.sin(a) * 160), rgb(255, 120, 60), 60, 2)
	end
	-- Lave au pied des tribunes
	for _, sx in { 1, -1 } do
		for _, sz in { 1, -1 } do
			cylinder("LavaPool", 0.4, 26, Vector3.new(sx * 128, 0, sz * 92), lava, M.CrackedLava)
		end
	end
	for side = -1, 1, 2 do
		tools.scoreboard(
			parent,
			CFrame.lookAt(origin + Vector3.new(side * 212, 74, 0), origin + Vector3.new(0, 74, 0)),
			Vector3.new(60, 26, 2)
		)
	end
	touchline(rgb(120, 30, 20))
end

function BUILD.Coliseum(tools)
	local shape = { ax = 136, az = 92, r = 74, corner = 5 }
	local stone, sand, wine = rgb(222, 206, 172), rgb(196, 176, 138), rgb(126, 30, 44)
	local function seats(row, segment)
		return (row + segment.index) % 7 == 0 and wine or row % 2 == 0 and stone or sand
	end
	band(shape, 0, 5, 5, 1.5, stone, M.SmoothPlastic)
	local d, y = tier(shape, { d = 1, y = 4, rows = 12, rise = 2.5, run = 3.7, seats = seats })
	band(shape, d + 1, y + 8, 8, 2, sand, M.SmoothPlastic)
	local d2, y2 = tier(shape, { d = d + 2, y = y + 8, rows = 11, rise = 3.1, run = 3.7, seats = seats, far = true })
	-- Arcade antique : piliers, voûtes et corniche
	local h = 24
	band(shape, d2 + 9, y2 + h, h, 1, rgb(120, 92, 66), M.SmoothPlastic)
	along(shape, d2 + 5, 15, function(cframe, index)
		part("Pillar", Vector3.new(4.4, h, 5), cframe * CFrame.new(-7.5, y2 + h / 2, 0), stone, M.SmoothPlastic)
		part(
			"Vault",
			Vector3.new(4, 13, 13),
			cframe * CFrame.new(0, y2 + h - 8, 1) * CFrame.Angles(0, math.pi / 2, 0),
			rgb(70, 50, 38),
			M.SmoothPlastic,
			{
				Shape = Enum.PartType.Cylinder,
			}
		)
		if index % 3 == 0 then
			part(
				"Banner",
				Vector3.new(6, 26, 0.3),
				cframe * CFrame.new(-7.5, y2 + h - 14, -2.9),
				index % 2 == 0 and wine or rgb(214, 164, 60),
				M.Fabric
			)
		end
	end)
	band(shape, d2 + 5, y2 + h + 6, 6, 7, stone, M.SmoothPlastic)
	band(shape, d2 + 4, y2 + h + 8, 2, 9, sand, M.SmoothPlastic)
	along(shape, d2 + 5, 44, function(cframe)
		part("FlagPole", Vector3.new(0.6, 26, 0.6), cframe * CFrame.new(0, y2 + h + 20, 0), rgb(90, 70, 50), M.Metal)
		part("Flag", Vector3.new(11, 7, 0.2), cframe * CFrame.new(5.8, y2 + h + 28, 0), wine, M.Fabric)
	end)
	-- Quatre colonnes monumentales aux angles
	for _, sx in { 1, -1 } do
		for _, sz in { 1, -1 } do
			local x, z = sx * 121, sz * 82
			part("Base", Vector3.new(9, 3, 9), CFrame.new(x, 1.5, z), stone, M.SmoothPlastic)
			cylinder("Column", 26, 5, Vector3.new(x, 16, z), stone, M.SmoothPlastic)
			part("Capital", Vector3.new(8, 2.4, 8), CFrame.new(x, 30, z), stone, M.SmoothPlastic)
			ball("Statue", 7, Vector3.new(x, 34.6, z), rgb(214, 164, 60), M.Metal, { Reflectance = 0.2 })
		end
	end
	for side = -1, 1, 2 do
		tools.scoreboard(
			parent,
			CFrame.lookAt(origin + Vector3.new(side * 224, y2 + 10, 0), origin + Vector3.new(0, y2 + 10, 0)),
			Vector3.new(56, 24, 2)
		)
	end
	touchline(wine)
end

local function trophy(x, z, y, scale)
	local gold = rgb(255, 196, 60)
	local shine = { Reflectance = 0.25 }
	local base = Vector3.new(x, y, z)
	part(
		"TrophyBase",
		Vector3.new(12, 5, 12) * scale,
		CFrame.new(base + Vector3.new(0, 2.5, 0) * scale),
		rgb(20, 20, 26)
	)
	cylinder(
		"TrophyFoot",
		3 * scale,
		8 * scale,
		base + Vector3.new(0, 6.5, 0) * scale,
		gold,
		M.Metal,
		table.clone(shine)
	)
	cylinder(
		"TrophyStem",
		10 * scale,
		3 * scale,
		base + Vector3.new(0, 13, 0) * scale,
		gold,
		M.Metal,
		table.clone(shine)
	)
	ball("TrophyCup", 13 * scale, base + Vector3.new(0, 23, 0) * scale, gold, M.Metal, table.clone(shine))
	cylinder("TrophyRim", 2.4 * scale, 14 * scale, base + Vector3.new(0, 28, 0) * scale, rgb(255, 224, 130), M.Neon)
	for side = -1, 1, 2 do
		part(
			"TrophyHandle",
			Vector3.new(1.4, 9, 1.4) * scale,
			CFrame.new(base + Vector3.new(0, 23, side * 8.5) * scale),
			gold,
			M.Metal,
			table.clone(shine)
		)
	end
end

function BUILD.Crown(tools)
	local shape = { ax = 134, az = 88, r = 60, corner = 4 }
	local onyx, gold, wine = rgb(62, 50, 74), rgb(236, 184, 64), rgb(142, 30, 66)
	local function seats(row, segment)
		local x = (row + segment.index * 2) % 8
		return x == 0 and gold or x < 3 and wine or onyx
	end
	band(shape, 0, 3.4, 3.4, 0.8, gold, M.Neon)
	local d, y = 1, 3
	for level = 1, 3 do
		d, y = tier(shape, {
			d = d,
			y = y,
			rows = 9,
			rise = 2 + level * 0.5,
			run = 3.5,
			seats = seats,
			far = level > 1,
		})
		if level < 3 then
			band(shape, d - 0.6, y + 5, 5, 1, onyx, M.SmoothPlastic)
			band(shape, d - 1.3, y + 3.6, 1.6, 0.3, rgb(255, 206, 90), M.Neon)
			d, y = d - 3, y + 6
		end
	end
	band(shape, d + 1, y + 12, 12, 1.2, onyx, M.SmoothPlastic)
	-- La couronne : pointes d'or penchées vers le terrain, une perle lumineuse sur chacune
	along(shape, d + 2, 26, function(cframe, index)
		local tall = index % 2 == 0
		local height = tall and 74 or 48
		local tilt = (cframe + Vector3.new(0, y + 6, 0)) * CFrame.Angles(math.rad(-24), 0, 0)
		part(
			"Spike",
			Vector3.new(tall and 6 or 4.5, height, 3),
			tilt * CFrame.new(0, height / 2, 0),
			gold,
			M.Metal,
			{ Reflectance = 0.15 }
		)
		part(
			"SpikeLight",
			Vector3.new(1, height * 0.94, 0.4),
			tilt * CFrame.new(0, height / 2, -1.8),
			rgb(255, 226, 150),
			M.Neon
		)
		ball("Pearl", tall and 9 or 6, (tilt * CFrame.new(0, height + 2, 0)).Position, rgb(255, 236, 190), M.Neon)
	end)
	-- Faisceaux vers le ciel
	for index = 0, 7 do
		local a = (index + 0.5) / 8 * math.pi * 2
		local base = CFrame.new(math.cos(a) * 225, y, math.sin(a) * 180)
			* CFrame.Angles(math.sin(a) * 0.25, 0, -math.cos(a) * 0.25)
		part(
			"Beam",
			Vector3.new(260, 7, 7),
			base * CFrame.new(0, 130, 0) * CFrame.Angles(0, 0, math.pi / 2),
			rgb(255, 226, 160),
			M.Neon,
			{
				Shape = Enum.PartType.Cylinder,
				Transparency = 0.86,
			}
		)
	end
	trophy(134, 60, 0, 1.05)
	trophy(-134, 60, 0, 1.05)
	trophy(134, -60, 0, 1.05)
	trophy(-134, -60, 0, 1.05)
	videoCube(tools, 78, gold)
	for index = 0, 9 do
		local a = index / 10 * math.pi * 2
		lamp(Vector3.new(math.cos(a) * 175, 52, math.sin(a) * 132), rgb(255, 214, 140), 60, 1.6)
	end
	touchline(wine)
end

local function tree(x, z, scale, color)
	local y = -0.8
	cylinder("Trunk", 9 * scale, 1.8 * scale, Vector3.new(x, y + 4.5 * scale, z), rgb(104, 74, 50), M.Wood)
	ball("Leaves", 13 * scale, Vector3.new(x, y + 13 * scale, z), color, M.Grass)
	ball("Leaves", 9 * scale, Vector3.new(x + 2.5 * scale, y + 19 * scale, z + scale), color:Lerp(WHITE, 0.08), M.Grass)
end

function BUILD.Academy(tools)
	local shape = { ax = 131, az = 92, r = 20, corner = 0 }
	local green, white = rgb(30, 128, 92), rgb(238, 242, 244)
	local function mainStand(segment)
		return not (segment.kind == "Long" and segment.cframe.Position.Z > 0)
	end
	-- Une seule grande tribune, au toit en aile
	local d, y = tier(shape, {
		d = 4,
		y = 2,
		rows = 14,
		rise = 2.4,
		run = 3.6,
		skip = mainStand,
		seats = function(row, segment)
			return (row + segment.index * 2) % 5 == 0 and white or green
		end,
	})
	roof(shape, d - 40, d + 14, y + 20, -9, white, M.SmoothPlastic, function(segment)
		return not mainStand(segment)
	end)
	for index = -3, 3 do
		part("Mast", Vector3.new(1.6, y + 34, 1.6), CFrame.new(index * 32, (y + 34) / 2, 92 + d + 4), green, M.Metal)
	end
	-- Bâtiment du club : verre et béton, derrière le but
	for level = 0, 4 do
		part(
			"GlassFloor",
			Vector3.new(44, 11, 150 - level * 16),
			CFrame.new(188 + level * 3, 6 + level * 13, level * 5),
			rgb(120, 180, 205),
			M.Glass,
			{
				Transparency = 0.25,
				Reflectance = 0.2,
			}
		)
		part(
			"Slab",
			Vector3.new(50, 2, 156 - level * 16),
			CFrame.new(188 + level * 3, 12.5 + level * 13, level * 5),
			white,
			M.SmoothPlastic
		)
	end
	letters(
		CFrame.lookAt(Vector3.new(164, 40, 0), Vector3.new(0, 40, 0)),
		Vector3.new(70, 9, 1),
		"ACADÉMIE ULTIMATE",
		WHITE
	)
	-- Terrains annexes
	local line = rgb(236, 240, 236)
	for _, info in { { -40, -190 }, { 110, -190 }, { -230, -60 }, { -230, 70 } } do
		local x, z = info[1], info[2]
		part("SidePitch", Vector3.new(130, 0.4, 100), CFrame.new(x, -0.15, z), rgb(66, 150, 62), M.Grass)
		for side = -1, 1, 2 do
			part("Line", Vector3.new(118, 0.1, 0.8), CFrame.new(x, 0.1, z + side * 44), line)
			part("Line", Vector3.new(0.8, 0.1, 88), CFrame.new(x + side * 59, 0.1, z), line)
			part("GoalBar", Vector3.new(0.8, 0.8, 22), CFrame.new(x + side * 59, 9, z), line)
			for post = -1, 1, 2 do
				part("GoalPost", Vector3.new(0.8, 9, 0.8), CFrame.new(x + side * 59, 4.5, z + post * 11), line)
			end
		end
		part("Line", Vector3.new(0.8, 0.1, 88), CFrame.new(x, 0.1, z), line)
	end
	-- Lac, arbres et collines
	cylinder("Lake", 0.5, 120, Vector3.new(-180, -0.2, 230), rgb(70, 140, 190), M.Glass, { Reflectance = 0.3 })
	local rng = Random.new(12)
	for index = 1, 46 do
		local a = index / 46 * math.pi * 2
		local radius = rng:NextNumber(0, 40)
		tree(
			math.cos(a) * (300 + radius),
			math.sin(a) * (262 + radius),
			rng:NextNumber(0.9, 1.7),
			rgb(rng:NextInteger(44, 78), rng:NextInteger(110, 146), rng:NextInteger(44, 66))
		)
	end
	for index = -8, 8 do
		if math.abs(index) > 1 then
			tree(index * 16, -96 - (index % 2) * 8, 1, rgb(66, 134, 58))
		end
	end
	for index = 0, 11 do
		local a = (index + 0.3) / 12 * math.pi * 2
		local size = rng:NextNumber(170, 260)
		if math.abs(math.cos(a) * 470) < 230 then
			size = 130 -- le vestiaire du menu et la salle d'attente sont construits sous ces collines
		end
		ball("Hill", size, Vector3.new(math.cos(a) * 470, -size * 0.3, math.sin(a) * 430), rgb(86, 138, 74), M.Grass)
	end
	for _, sx in { 1, -1 } do
		for _, sz in { 1, -1 } do
			local base = Vector3.new(sx * 128, 0, sz * 88)
			part("Mast", Vector3.new(1.6, 60, 1.6), CFrame.new(base + Vector3.new(0, 30, 0)), white, M.Metal)
			tools.floodlight(
				parent,
				CFrame.lookAt(origin + base + Vector3.new(0, 62, 0), origin),
				Vector3.new(12, 6, 1)
			)
		end
	end
	touchline(green)
end

function BUILD.Skyline()
	local f = Config.Field
	local halfX, halfZ = f.Length / 2 + 26, f.Width / 2 + 24
	local pink, cyan = rgb(255, 70, 160), rgb(60, 220, 255)
	-- L'immeuble qui porte le terrain
	part(
		"Tower",
		Vector3.new(halfX * 2 - 8, 130, halfZ * 2 - 8),
		CFrame.new(0, -67, 0),
		rgb(40, 46, 66),
		M.Glass,
		{ Reflectance = 0.15 }
	)
	part("Street", Vector3.new(1400, 1, 1400), CFrame.new(0, -134, 0), rgb(84, 74, 108), M.Asphalt)
	for side = -1, 1, 2 do
		-- Garde-corps de verre cerclé de néon
		part(
			"Rail",
			Vector3.new(halfX * 2, 9, 0.5),
			CFrame.new(0, 4, side * halfZ),
			rgb(150, 210, 240),
			M.Glass,
			{ Transparency = 0.6 }
		)
		part(
			"Rail",
			Vector3.new(0.5, 9, halfZ * 2),
			CFrame.new(side * halfX, 4, 0),
			rgb(150, 210, 240),
			M.Glass,
			{ Transparency = 0.6 }
		)
		part(
			"Neon",
			Vector3.new(halfX * 2, 0.5, 0.7),
			CFrame.new(0, 8.7, side * halfZ),
			side == 1 and pink or cyan,
			M.Neon
		)
		part(
			"Neon",
			Vector3.new(0.7, 0.5, halfZ * 2),
			CFrame.new(side * halfX, 8.7, 0),
			side == 1 and cyan or pink,
			M.Neon
		)
		-- Spectateurs le long du garde-corps
		for half = -1, 1, 2 do
			local row = part(
				"CrowdRow",
				Vector3.new(f.Length * 0.42, 0.4, 2),
				CFrame.new(half * f.Length * 0.23, -0.1, side * (halfZ - 5)),
				BLACK,
				nil,
				{
					Transparency = 1,
				}
			)
			row:SetAttribute("Side", half == -1 and "Home" or "Away")
			CollectionService:AddTag(row, "URFCrowdRow")
		end
	end
	-- Les tours voisines, du plus proche au plus lointain
	local rng = Random.new(21)
	local glass = { rgb(92, 112, 186), rgb(134, 98, 182), rgb(78, 136, 182), rgb(182, 112, 160), rgb(108, 116, 158) }
	local signs = { "BUT !", "ULTIMATE", "DRIBBLE", "5 CONTRE 5", "TIRE !", "ALLEZ" }
	for ringIndex = 1, 3 do
		local count = 12 + ringIndex * 5
		for index = 1, count do
			local a = (index + ringIndex * 0.4) / count * math.pi * 2
			local radius = 160 + ringIndex * 82
			local x, z = math.cos(a) * (radius + 50), math.sin(a) * radius
			-- Le vestiaire du menu est construit sous le stade, vers -Z : aucune tour à cet endroit
			if not (z < -350 and math.abs(x) < 80) then
				local top = rng:NextNumber(20, 70) + ringIndex * 42
				local width, depth = rng:NextNumber(36, 58), rng:NextNumber(36, 58)
				local height = top + 133
				local body = CFrame.new(x, top - height / 2, z)
				local color = glass[rng:NextInteger(1, #glass)]
				part("Building", Vector3.new(width, height, depth), body, color, M.Glass, { Reflectance = 0.1 })
				-- Étages éclairés : bandes lumineuses tout autour
				for floor = 1, 4 do
					local level = top - floor * rng:NextNumber(10, 20)
					part(
						"Windows",
						Vector3.new(width + 0.5, 1.8, depth + 0.5),
						CFrame.new(x, level, z),
						rng:NextNumber() < 0.5 and rgb(255, 214, 150) or rgb(170, 214, 255),
						M.Neon,
						{
							Transparency = 0.25,
						}
					)
				end
				part(
					"Roof",
					Vector3.new(width + 1, 1.4, depth + 1),
					CFrame.new(x, top, z),
					index % 2 == 0 and pink or cyan,
					M.Neon
				)
				if ringIndex > 1 and index % 3 == 0 then
					cylinder("Antenna", 40, 1.6, Vector3.new(x, top + 20, z), rgb(200, 206, 220), M.Metal)
					ball("Beacon", 4, Vector3.new(x, top + 41, z), rgb(255, 60, 60), M.Neon)
				elseif ringIndex == 1 and index % 3 == 0 then
					local at = Vector3.new(x, top + 13, z)
					letters(
						CFrame.lookAt(at, Vector3.new(0, at.Y, 0)),
						Vector3.new(46, 20, 1.5),
						signs[index // 3 % #signs + 1],
						index % 2 == 0 and pink or cyan,
						Enum.Font.Bangers
					)
				end
			end
		end
	end
	-- Anneaux lumineux au-dessus du terrain
	for index = -1, 1 do
		for side = -1, 1, 2 do
			part(
				"ArchLeg",
				Vector3.new(1.6, 58, 1.6),
				CFrame.new(index * 80, 29, side * halfZ),
				rgb(30, 34, 50),
				M.Metal
			)
		end
		part(
			"ArchTop",
			Vector3.new(1.6, 1.6, halfZ * 2),
			CFrame.new(index * 80, 58, 0),
			index == 0 and pink or cyan,
			M.Neon
		)
	end
end

function StadiumArchitect.build(model, center, stadium, tools)
	parent = Instance.new("Folder")
	parent.Name = "Architecture"
	origin = center
	BUILD[stadium.architect](tools)
	parent.Parent = model
end

return StadiumArchitect
