-- Construit le lobby, la salle du procès et, à chaque partie, la map choisie.
local Lighting = game:GetService("Lighting")
local Basement = require(script.Parent.Basement)
local Props = require(script.Parent.Props)
local Stations = require(script.Parent.Stations)
local Themes = require(script.Parent.Themes)

local MapBuilder = {}

local DARK = Color3.fromRGB(48, 36, 30)
local WOOD = Color3.fromRGB(92, 64, 45)
local shadow = Color3.fromRGB(5, 5, 8)
local TRIAL = Vector3.new(0, 0, 500)
local LOBBY = Vector3.new(0, 0, -500)

local ROOM = 34 -- côté d'une pièce ; une map fait 3 x 3 pièces
local HALF = ROOM * 1.5
local HEIGHT = 14

local function tools(map)
	local function part(name, size, position, color, material)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Position = position
		p.Color = color
		p.Material = material or Enum.Material.WoodPlanks
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = map
		return p
	end

	local function light(position, range, color, brightness)
		local holder = part("Lamp", Vector3.new(2, 0.6, 2), position, color, Enum.Material.Neon)
		local l = Instance.new("PointLight")
		l.Range = range
		l.Color = color
		l.Brightness = brightness
		l.Shadows = true
		l.Parent = holder
		return { part = holder, light = l }
	end

	local function label(parent, text, offset, size)
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromScale(size, size)
		gui.StudsOffset = offset
		gui.Parent = parent
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.TextScaled = true
		t.Font = Enum.Font.GothamBlack
		t.TextColor3 = Color3.new(1, 1, 1)
		t.TextStrokeTransparency = 0.3
		t.Text = text
		t:SetAttribute("TextKey", text) -- traduit chez chaque joueur
		t.Parent = gui
		return gui
	end

	return part, light, label
end

local function effect(class, properties)
	local e = Lighting:FindFirstChildOfClass(class) or Instance.new(class)
	for name, value in properties do
		e[name] = value
	end
	e.Parent = Lighting
end

local function ambiance(theme)
	Lighting.ClockTime = 0
	Lighting.Brightness = 1
	Lighting.EnvironmentDiffuseScale = 0.4
	Lighting.EnvironmentSpecularScale = 1
	Lighting.ShadowSoftness = 0.15
	Lighting.ExposureCompensation = 0.2
	Lighting.Ambient = theme.ambient
	Lighting.OutdoorAmbient = theme.outdoor
	effect("Atmosphere", { Density = theme.fog, Color = theme.fogColor, Haze = 2 })
	effect("ColorCorrectionEffect", { Contrast = 0.26, Saturation = -0.08, TintColor = theme.tint })
	-- Image nette : aucun flou de profondeur, et un halo réservé aux vraies lumières
	effect("BloomEffect", { Intensity = 0.35, Size = 14, Threshold = 1.6 })
end

-- ===== Lobby et procès : construits une seule fois =====
function MapBuilder.build()
	local map = Instance.new("Folder")
	map.Name = "Map"
	map.Parent = workspace
	local part, light, label = tools(map)
	ambiance(Themes.cabin)

	-- ===== Salle du procès =====
	part("TrialFloor", Vector3.new(60, 1, 60), TRIAL + Vector3.new(0, -0.5, 0), DARK, Enum.Material.Slate)
	for _, side in { -1, 1 } do
		part("TrialWall", Vector3.new(1, 24, 60), TRIAL + Vector3.new(side * 30, 12, 0), Color3.fromRGB(25, 22, 28), Enum.Material.Slate)
		part("TrialWall", Vector3.new(60, 24, 1), TRIAL + Vector3.new(0, 12, side * 30), Color3.fromRGB(25, 22, 28), Enum.Material.Slate)
	end
	part("TrialRoof", Vector3.new(60, 1, 60), TRIAL + Vector3.new(0, 24.5, 0), DARK, Enum.Material.Slate)
	local podiums = {}
	for letter, x in { A = -7, B = 7 } do
		local color = if letter == "A" then Color3.fromRGB(70, 150, 255) else Color3.fromRGB(255, 160, 50)
		local podium = part("Podium" .. letter, Vector3.new(7, 2, 7), TRIAL + Vector3.new(x, 1, 0), DARK, Enum.Material.Slate)
		local ring = part("Ring" .. letter, Vector3.new(7.4, 0.3, 7.4), TRIAL + Vector3.new(x, 1.7, 0), color, Enum.Material.Neon)
		ring.CanCollide = false
		label(podium, letter, Vector3.new(0, 10.5, 0), 4)
		light(TRIAL + Vector3.new(x, 18, 5), 30, Color3.fromRGB(255, 240, 220), 2.5)
		podiums[letter] = TRIAL + Vector3.new(x, 5, 0)
	end

	for _, sx in { -1, 1 } do
		for _, z in { -24, -8, 8, 24 } do
			local base = CFrame.new(TRIAL + Vector3.new(sx * 27, 0, z))
			local add = Props.maker(map, base)
			add(3, 24, 3, 0, 12, 0, Color3.fromRGB(44, 40, 48), Enum.Material.Cobblestone)
			add(4, 1.5, 4, 0, 0.75, 0, Color3.fromRGB(34, 31, 38), Enum.Material.Slate)
			local flame = add(0.7, 1.1, 0.7, -sx * 2, 9, 0, Color3.fromRGB(255, 120, 40), Enum.Material.Neon, { shape = Enum.PartType.Ball })
			local fire = Instance.new("PointLight")
			fire.Color = Color3.fromRGB(255, 120, 50)
			fire.Range = 16
			fire.Parent = flame
		end
	end

	-- ===== Lobby =====
	for i, corner in { { -20, 20, 180 }, { 20, 20, 180 }, { -20, -20, 0 }, { 20, -20, 0 } } do
		local origin = CFrame.new(LOBBY + Vector3.new(corner[1], 0, corner[2])) * CFrame.Angles(0, math.rad(corner[3] + 180), 0)
		local prop = ({ "fireplace", "bookshelf", "sofa", "piano" })[i]
		Props[prop](Props.maker(map, origin), i)
	end
	part("LobbyRoof", Vector3.new(51, 1, 51), LOBBY + Vector3.new(0, 14.5, 0), DARK)
	for z = -20, 20, 10 do
		part("LobbyBeam", Vector3.new(50, 0.9, 1.2), LOBBY + Vector3.new(0, 13.6, z), WOOD)
	end
	part("LobbyFloor", Vector3.new(50, 1, 50), LOBBY + Vector3.new(0, -0.5, 0), WOOD)
	for _, side in { -1, 1 } do
		part("LobbyWall", Vector3.new(1, 14, 50), LOBBY + Vector3.new(side * 25, 7, 0), DARK)
		part("LobbyWall", Vector3.new(50, 14, 1), LOBBY + Vector3.new(0, 7, side * 25), DARK)
	end
	light(LOBBY + Vector3.new(0, 13, 0), 50, Color3.fromRGB(255, 190, 120), 1.5)
	local title = part("Title", Vector3.new(1, 1, 1), LOBBY + Vector3.new(0, 9, -22), DARK)
	title.Transparency = 1
	label(title, "DON'T TRUST\nTHE COPY", Vector3.zero, 16)
	local board = part("Rules", Vector3.new(26, 9, 0.5), LOBBY + Vector3.new(0, 6.5, 24.2), shadow, Enum.Material.SmoothPlastic)
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Front
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 40
	surface.Parent = board
	local rules = Instance.new("TextLabel")
	rules.Size = UDim2.fromScale(1, 1)
	rules.BackgroundTransparency = 1
	rules.TextScaled = true
	rules.Font = Enum.Font.GothamBold
	rules.TextColor3 = Color3.new(1, 1, 1)
	rules:SetAttribute("TextKey", "lobby.rules")
	rules.Parent = surface
	-- Classements mondiaux, sur les murs latéraux
	local boards = {}
	for stat, side in { detective = -1, liar = 1 } do
		local wall = part("Board", Vector3.new(0.5, 11, 16), LOBBY + Vector3.new(side * 24.2, 6.5, 0), shadow, Enum.Material.SmoothPlastic)
		local screen = Instance.new("SurfaceGui")
		screen.Face = if side < 0 then Enum.NormalId.Right else Enum.NormalId.Left
		screen.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		screen.PixelsPerStud = 40
		screen.Parent = wall
		local function line(y, height, color)
			local l = Instance.new("TextLabel")
			l.Position = UDim2.fromScale(0.05, y)
			l.Size = UDim2.fromScale(0.9, height)
			l.BackgroundTransparency = 1
			l.TextScaled = true
			l.Font = Enum.Font.GothamBold
			l.TextColor3 = color
			l.Text = "—"
			l.Parent = screen
			return l
		end
		line(0.03, 0.14, Color3.fromRGB(255, 205, 60)):SetAttribute("TextKey", "board." .. stat)
		boards[stat] = line(0.2, 0.77, Color3.new(1, 1, 1))
	end
	local spawnLocation = Instance.new("SpawnLocation")
	spawnLocation.Size = Vector3.new(12, 0.4, 12)
	spawnLocation.Position = LOBBY + Vector3.new(0, 0.2, 5)
	spawnLocation.Anchored = true
	spawnLocation.Neutral = true
	spawnLocation.Duration = 0
	spawnLocation.Color = Color3.fromRGB(130, 40, 40)
	spawnLocation.Material = Enum.Material.Fabric
	spawnLocation.Parent = map

	return { folder = map, podiums = podiums, trial = TRIAL, boards = boards }
end

-- Porte à deux battants. Le bois principal est ancré, le reste est soudé dessus.
local function doubleDoor(folder, theme, alongX, line, center)
	local frame = CFrame.new(if alongX then Vector3.new(center, 0, line) else Vector3.new(line, 0, center))
		* CFrame.Angles(0, if alongX then 0 else math.pi / 2, 0)
	local door = { center = frame.Position, leaves = {}, open = false, locked = false }
	for _, s in { -1, 1 } do
		local closed = frame * CFrame.new(s * 2, 5, 0)
		local leaf = Instance.new("Part")
		leaf.Name = "DoorLeaf"
		leaf.Size = Vector3.new(3.96, 9.9, 0.35)
		leaf.CFrame = closed
		leaf.Color = theme.cabinet
		leaf.Material = theme.cabinetMaterial
		leaf.Anchored = true
		local pass = Instance.new("PathfindingModifier")
		pass.PassThrough = true -- les bots savent ouvrir les portes
		pass.Parent = leaf
		local function detail(sx, sy, sz, x, y, z, color, material)
			local p = Instance.new("Part")
			p.Name = "DoorDetail"
			p.Size = Vector3.new(sx, sy, sz)
			p.CFrame = closed * CFrame.new(x, y, z)
			p.Color = color
			p.Material = material
			p.CanCollide = false
			p.CanQuery = false
			p.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = leaf
			weld.Part1 = p
			weld.Parent = p
			p.Parent = folder
			return p
		end
		for _, side in { -1, 1 } do
			local z = side * 0.2
			for _, y in { -4.6, 0.1, 4.6 } do
				detail(3.9, 0.5, 0.12, 0, y, z, theme.trim, theme.trimMaterial)
			end
			for _, x in { -1.72, 1.72 } do
				detail(0.45, 9.6, 0.12, x, 0, z, theme.trim, theme.trimMaterial)
			end
			for _, y in { -2.3, 2.4 } do
				detail(2.3, 3.4, 0.06, 0, y, z, theme.cabinet, theme.cabinetMaterial)
			end
			detail(0.4, 1.1, 0.08, -s * 1.55, -0.4, side * 0.28, Color3.fromRGB(150, 118, 58), Enum.Material.Metal)
			detail(0.7, 0.16, 0.16, -s * 1.35, -0.2, side * 0.42, Color3.fromRGB(190, 152, 78), Enum.Material.Metal)
		end
		for _, y in { -3.6, 0, 3.6 } do
			detail(0.2, 0.7, 0.5, s * 1.95, y, 0, Color3.fromRGB(70, 66, 62), Enum.Material.Metal)
		end
		leaf.Parent = folder
		local hinge = frame * CFrame.new(s * 4, 5, 0)
		table.insert(door.leaves, {
			part = leaf,
			closed = closed,
			-- Pas tout à fait 90° : le battant reste visible, entrouvert sur le noir
			open = hinge * CFrame.Angles(0, s * math.rad(97), 0) * CFrame.new(-s * 2, 0, 0),
		})
	end
	local handle = Instance.new("Part")
	handle.Name = "DoorHandle"
	handle.Size = Vector3.one
	handle.Position = door.center + Vector3.new(0, 4.5, 0)
	handle.Transparency = 1
	handle.Anchored = true
	handle.CanCollide = false
	handle.CanQuery = false
	handle.Parent = folder
	door.handle = handle
	return door
end

-- Désordre et usure : chaque pièce est différente
local function clutter(folder, theme, center, floor, random)
	local add = Props.maker(folder, CFrame.new(center))
	local ghost = { ghost = true }
	local M = Enum.Material
	-- Corniche et structure du plafond
	for _, s in { -1, 1 } do
		add(ROOM - 1, 0.5, 0.5, 0, HEIGHT - 0.3, s * (ROOM / 2 - 0.7), theme.trim, theme.trimMaterial, ghost)
		add(0.5, 0.5, ROOM - 1, s * (ROOM / 2 - 0.7), HEIGHT - 0.3, 0, theme.trim, theme.trimMaterial, ghost)
	end
	if theme.beams then
		for _, x in { -11, -5.5, 5.5, 11 } do
			add(1, 1, ROOM - 1, x, HEIGHT - 0.6, 0, theme.trim, theme.trimMaterial, ghost)
		end
	else
		for i, x in { -13, -12.2 } do
			add(ROOM - 1, 0.5, 0.5, x, HEIGHT - 1, 0, if i == 1 then Color3.fromRGB(110, 64, 48) else Color3.fromRGB(96, 104, 106), M.CorrodedMetal, { shape = Enum.PartType.Cylinder, ry = 90, ghost = true })
		end
		add(2.4, 0.12, 2.4, 9, HEIGHT - 0.1, -9, Color3.fromRGB(90, 96, 98), M.Metal, ghost)
		for i = 0, 4 do
			add(2, 0.1, 0.18, 9, HEIGHT - 0.2, -9.8 + i * 0.4, Color3.fromRGB(24, 26, 28), M.Metal, ghost)
		end
	end
	-- Taches d'humidité, lattes disjointes, fissures
	for _ = 1, 4 do
		local w = random:NextNumber(1.5, 5)
		add(0.03, w, w * random:NextNumber(0.6, 1), random:NextNumber(-13, 13), 0.03, random:NextNumber(-13, 13), floor:Lerp(shadow, 0.35), M.Concrete, { shape = Enum.PartType.Cylinder, rz = 90, ghost = true, alpha = 0.35 })
	end
	for _, s in { -1, 1 } do
		local x, y = random:NextNumber(9, 14) * s, random:NextNumber(9, 11)
		for i = 0, 4 do
			add(0.07, 1.3, 0.05, x + i * 0.35 * s, y - i * 0.85, s * (ROOM / 2 - 0.52), shadow, M.SmoothPlastic, { rz = s * (if i % 2 == 0 then 44 else 8), ghost = true })
		end
	end
	-- Papiers, éclats et livres tombés
	for _ = 1, 9 do
		add(0.75, 0.02, 1, random:NextNumber(-13, 13), 0.12, random:NextNumber(-13, 13), theme.canvas:Lerp(Color3.new(1, 1, 1), random:NextNumber(0.1, 0.5)), M.SmoothPlastic, { ry = random:NextNumber(0, 180), rx = random:NextNumber(-3, 3), ghost = true })
	end
	for _ = 1, 3 do
		add(0.9, 0.25, 1.2, random:NextNumber(-13, 13), 0.2, random:NextNumber(-13, 13), Color3.fromHSV(random:NextNumber(), 0.45, 0.3), M.Fabric, { ry = random:NextNumber(0, 180), ghost = true })
	end
	for _ = 1, 6 do
		add(random:NextNumber(0.2, 0.6), 0.12, random:NextNumber(0.2, 0.5), random:NextNumber(-14, 14), 0.08, random:NextNumber(-14, 14), theme.wall, theme.wallMaterial, { ry = random:NextNumber(0, 180), ghost = true })
	end
	-- Toiles d'araignée dans deux angles
	for _, c in { { -1, 1 }, { 1, -1 } } do
		for i = 0, 5 do
			add(0.03, random:NextNumber(2.5, 4), 0.03, c[1] * (ROOM / 2 - 1.4), HEIGHT - 1.7, c[2] * (ROOM / 2 - 1.4), Color3.fromRGB(190, 190, 195), M.Fabric, { rx = i * 30, rz = 45 - i * 14, ghost = true, alpha = 0.55 })
		end
	end
end

-- ===== La map de la partie =====
function MapBuilder.buildArena(id, parent)
	local theme = Themes[id]
	ambiance(theme)
	local folder = Instance.new("Folder")
	folder.Name = "Arena"
	local part, _, label = tools(folder)
	local random = Random.new(11)
	local arena = { id = id, folder = folder, rooms = {}, lamps = {}, practicals = {}, doors = {}, hideSpots = {}, fuseSpots = {}, batterySpots = {}, passages = {}, spawns = {}, stations = {} }

	Basement.ground(part, theme)
	part("Roof", Vector3.new(HALF * 2 + 3, 1, HALF * 2 + 3), Vector3.new(0, HEIGHT + 0.5, 0), theme.ceiling, theme.ceilingMaterial)

	-- Un pan de mur de 34, percé au milieu : porte à l'intérieur, fenêtre à l'extérieur
	local function wall(alongX, line, center, exterior)
		local function put(name, length, height, y, offset, thickness, color, material)
			local size = if alongX then Vector3.new(length, height, thickness) else Vector3.new(thickness, height, length)
			local position = if alongX then Vector3.new(center + offset, y, line) else Vector3.new(line, y, center + offset)
			return part(name, size, position, color, material)
		end
		for _, s in { -1, 1 } do
			put("Wall", 13, HEIGHT, HEIGHT / 2, s * 10.5, 1, theme.wall, theme.wallMaterial)
			put("Baseboard", 13, 0.9, 0.45, s * 10.5, 1.3, theme.trim, theme.trimMaterial)
			put("Rail", 13, 0.25, 4.6, s * 10.5, 1.2, theme.trim, theme.trimMaterial)
			-- Cadres entre la porte et les meubles ; certains portraits te regardent
			if random:NextNumber() < 0.6 then
				local face = if alongX then Vector3.new(0, 0, 1) else Vector3.new(1, 0, 0)
				for _, way in { -1, 1 } do
					local frame = put("Picture", 2.3, 3, 7.2, s * 6.4, 0.2, theme.trim, theme.trimMaterial)
					frame.Position += face * way * 0.6
					local canvas = put("Canvas", 1.9, 2.6, 7.2, s * 6.4, 0.1, theme.canvas, Enum.Material.Fabric)
					canvas.Position += face * way * 0.72
					local head = put("Portrait", 0.8, 1, 7.5, s * 6.4, 0.06, shadow, Enum.Material.Fabric)
					head.Position += face * way * 0.8
					local bust = put("Portrait", 1.4, 0.8, 6.4, s * 6.4, 0.06, shadow, Enum.Material.Fabric)
					bust.Position += face * way * 0.8
					if random:NextNumber() < 0.3 then
						for _, e in { -0.17, 0.17 } do
							local eye = put("Eye", 0.13, 0.08, 7.6, s * 6.4 + e, 0.05, Color3.fromRGB(255, 60, 40), Enum.Material.Neon)
							eye.Position += face * way * 0.85
						end
					end
				end
			end
			put("Jamb", 0.6, 10.4, 5.2, s * 4.1, 1.5, theme.trim, theme.trimMaterial)
		end
		if exterior then
			put("WallLow", 8, 3.5, 1.75, 0, 1, theme.wall, theme.wallMaterial)
			put("WallHigh", 8, HEIGHT - 10, (HEIGHT + 10) / 2, 0, 1, theme.wall, theme.wallMaterial)
			local glass = put("Glass", 8, 6.5, 6.75, 0, 0.3, Color3.fromRGB(150, 180, 210), Enum.Material.Glass)
			glass.Transparency = 0.6
			glass.Reflectance = 0.08
			glass.CastShadow = false
			-- La lune entre par la fenêtre : les croisillons dessinent leur ombre au sol
			local out = math.sign(line)
			local moon = put("Moon", 0.2, 0.2, 14, 0, 0.2, theme.moon, Enum.Material.SmoothPlastic)
			moon.Transparency, moon.CanCollide, moon.CanQuery, moon.CastShadow = 1, false, false, false
			local from = moon.Position + (if alongX then Vector3.new(0, 0, out * 6) else Vector3.new(out * 6, 0, 0))
			local to = moon.Position - (if alongX then Vector3.new(0, 14, out * 9) else Vector3.new(out * 9, 14, 0))
			moon.CFrame = CFrame.lookAt(from, to)
			local ray = Instance.new("SpotLight")
			ray.Face, ray.Angle, ray.Range, ray.Brightness = Enum.NormalId.Front, 58, 34, 3.2
			ray.Color, ray.Shadows = theme.moon, true
			ray.Parent = moon
			put("Mullion", 0.25, 6.5, 6.75, 0, 0.5, theme.trim, theme.trimMaterial)
			put("Mullion", 8, 0.25, 6.9, 0, 0.5, theme.trim, theme.trimMaterial)
			put("Sill", 8.8, 0.35, 3.6, 0, 1.9, theme.trim, theme.trimMaterial)
		else
			put("Lintel", 8, HEIGHT - 10, (HEIGHT + 10) / 2, 0, 1, theme.wall, theme.wallMaterial)
			put("Frame", 9.2, 0.7, 10.2, 0, 1.6, theme.trim, theme.trimMaterial)
			table.insert(arena.doors, doubleDoor(folder, theme, alongX, line, center))
		end
	end
	for _, line in { -HALF, -ROOM / 2, ROOM / 2, HALF } do
		for cell = -1, 1 do
			wall(true, line, cell * ROOM, math.abs(line) == HALF)
			-- La dernière pièce s'ouvre à l'est sur l'escalier du sous-sol
			wall(false, line, cell * ROOM, math.abs(line) == HALF and not (line == HALF and cell == 1))
		end
	end

	local function hideout(origin)
		local add = Props.maker(folder, origin)
		local cabinet = add(5, 9, 4, 0, 4.5, 2, theme.cabinet, theme.cabinetMaterial, { name = "Cabinet" })
		add(5.6, 0.5, 4.5, 0, 9.2, 1.9, theme.trim, theme.trimMaterial)
		add(0.15, 8, 0.1, 0, 4.6, -0.03, shadow, Enum.Material.SmoothPlastic)
		for _, side in { -1, 1 } do
			add(2.1, 7.6, 0.12, side * 1.2, 4.6, -0.04, theme.cabinet, theme.cabinetMaterial)
			add(0.2, 0.9, 0.2, side * 0.35, 4.6, -0.18, Color3.fromRGB(190, 160, 80), Enum.Material.Metal)
			for slat = 0, 4 do
				add(1.5, 0.1, 0.08, side * 1.2, 6.6 + slat * 0.3, -0.12, shadow, Enum.Material.SmoothPlastic)
			end
		end
		table.insert(arena.hideSpots, {
			part = cabinet,
			inside = origin * CFrame.new(0, 3.2, 2),
			exit = origin * CFrame.new(0, 3.2, -3.5),
		})
	end

	local function sign(key, position)
		local holder = part("Sign", Vector3.one, position, shadow)
		holder.Transparency = 1
		holder.CanCollide = false
		holder.CanQuery = false
		label(holder, key, Vector3.zero, 6).MaxDistance = 34
	end

	-- Une lampe : un cône vers le sol, et un halo plus faible autour. Aucune n'éclaire comme sa voisine.
	local function lampAt(size, position, range, power)
		local bulb = part("Lamp", size, position, theme.lamp, Enum.Material.Neon)
		bulb.CastShadow = false
		local halo = Instance.new("PointLight")
		halo.Range, halo.Shadows = range, true
		halo.Parent = bulb
		local cone = Instance.new("SpotLight")
		cone.Face, cone.Angle, cone.Range, cone.Shadows = Enum.NormalId.Bottom, 115, range, true
		cone.Parent = bulb
		table.insert(arena.lamps, { part = bulb, light = halo, spot = cone, power = power })
		return bulb
	end

	-- Une veilleuse : elle reste allumée pendant la chasse et fait un îlot de couleur dans le noir.
	-- Repère : dos au mur côté +Z.
	local function practical(origin)
		local add = Props.maker(folder, origin)
		local color, M = theme.practical, Enum.Material
		local glass
		if id == "cabin" then -- lanterne
			add(0.5, 0.12, 0.7, 0, 0.75, 0.1, theme.trim, M.Metal, { ghost = true })
			add(0.7, 0.14, 0.7, 0, 0.55, -0.15, theme.trim, M.Metal, { ghost = true })
			add(0.7, 0.14, 0.7, 0, -0.5, -0.15, theme.trim, M.Metal, { ghost = true })
			for _, x in { -0.28, 0.28 } do
				for _, z in { -0.43, 0.13 } do
					add(0.07, 1, 0.07, x, 0, z, theme.trim, M.Metal, { ghost = true })
				end
			end
			glass = add(0.26, 0.55, 0.26, 0, -0.1, -0.15, color, M.Neon, { ghost = true })
		elseif id == "school" then -- bloc de sortie de secours
			add(2.6, 1.1, 0.3, 0, 0, 0.1, Color3.fromRGB(34, 38, 38), M.Metal, { ghost = true })
			glass = add(2.4, 0.9, 0.08, 0, 0, -0.1, color, M.Neon, { ghost = true })
			add(0.9, 0.16, 0.04, 0.4, 0, -0.16, Color3.fromRGB(236, 250, 240), M.Neon, { ghost = true })
			for _, s in { -1, 1 } do
				add(0.45, 0.14, 0.04, 0.72, s * 0.13, -0.16, Color3.fromRGB(236, 250, 240), M.Neon, { rz = s * -42, ghost = true })
			end
			add(0.3, 0.5, 0.04, -0.6, 0, -0.16, Color3.fromRGB(236, 250, 240), M.Neon, { ghost = true })
		else -- feu d'urgence
			add(1, 1, 0.3, 0, 0, 0.1, Color3.fromRGB(46, 48, 50), M.Metal, { ghost = true })
			glass = add(0.6, 0.6, 0.6, 0, 0, -0.15, color, M.Neon, { shape = Enum.PartType.Ball, ghost = true })
			for i = -1, 1 do
				add(0.06, 0.9, 0.06, i * 0.25, 0, -0.5, Color3.fromRGB(70, 72, 74), M.Metal, { ghost = true })
			end
		end
		glass.Name = "Practical"
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = color, 15, 1.7, true
		light.Parent = glass
		table.insert(arena.practicals, { part = glass, light = light, color = color })
	end

	for index, room in theme.rooms do
		local col, row = (index - 1) % 3 - 1, math.floor((index - 1) / 3) - 1
		local center = Vector3.new(col * ROOM, 0, row * ROOM)
		table.insert(arena.rooms, { key = room.key, center = center })
		part("Floor", Vector3.new(ROOM, 1, ROOM), center + Vector3.new(0, -0.5, 0), room.floor, room.material)
		if room.rug then
			part("Rug", Vector3.new(11, 0.08, 11), center + Vector3.new(0, 0.04, 0), room.rug, Enum.Material.Fabric)
			part("RugBorder", Vector3.new(12, 0.05, 12), center + Vector3.new(0, 0.025, 0), theme.trim, Enum.Material.Fabric)
		end

		-- Trois meubles et une cachette, un par coin
		local corners = { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }
		local hideCorner = random:NextInteger(1, 4)
		local nextProp = 1
		for c, corner in corners do
			local origin = CFrame.new(center + Vector3.new(corner[1] * 12.5, 0, corner[2] * 12.5))
				* CFrame.Angles(0, if corner[2] < 0 then math.pi else 0, 0)
			if c == hideCorner then
				hideout(origin)
			else
				local add = Props.maker(folder, origin)
				local name = room.props[nextProp]
				nextProp += 1
				local main = Props[name](add, index * 10 + c)
				if name == "generator" then
					arena.generator = main
					arena.generatorFront = (origin * CFrame.new(0, 1, -3.6)).Position
					label(main, "⚙️", Vector3.new(0, 7, 0), 3)
				end
			end
		end

		clutter(folder, theme, center, room.floor, random)

		-- Mission de la pièce, contre le mur du fond
		local kind = Stations.Kinds[index]
		local station = Instance.new("Model")
		station.Name = "Station"
		station:SetAttribute("Kind", kind)
		local stationAt = CFrame.new(center + Vector3.new(6.6, 0, -ROOM / 2 + 1.7)) * CFrame.Angles(0, math.pi, 0)
		local reacts = Stations.Build[kind](Props.maker(station, stationAt))
		local anchor = Instance.new("Part")
		anchor.Name = "Anchor"
		anchor.Size = Vector3.one
		anchor.CFrame = stationAt * CFrame.new(0, 3, -0.6)
		anchor.Transparency = 1
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.Parent = station
		station.Parent = folder
		table.insert(arena.stations, {
			kind = kind,
			room = room.key,
			anchor = anchor,
			reacts = reacts,
			front = (stationAt * CFrame.new(0, 1, -3.4)).Position,
		})

		-- Suspension
		part("Cord", Vector3.new(0.12, 2, 0.12), center + Vector3.new(0, HEIGHT - 1, 0), shadow, Enum.Material.Metal)
		lampAt(theme.lampSize, center + Vector3.new(0, HEIGHT - 2.2, 0), 32, ({ 1.1, 0.7, 1, 0.55, 1.2, 0.8, 0.5, 1, 0.75 })[index])
		if index % 2 == 1 then -- une pièce sur deux
			practical(CFrame.new(center + Vector3.new(0, 11.7, -ROOM / 2 + 0.75)) * CFrame.Angles(0, math.pi, 0))
		end
		local shade = part("Shade", theme.lampSize + Vector3.new(0.6, 0, 0.6), center + Vector3.new(0, HEIGHT - 1.8, 0), theme.trim, Enum.Material.Metal)
		shade.CastShadow = false

		-- Poussière en suspension
		local dust = Instance.new("ParticleEmitter")
		dust.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		dust.Rate = 4
		dust.Lifetime = NumberRange.new(6)
		dust.Speed = NumberRange.new(0.3)
		dust.SpreadAngle = Vector2.new(180, 180)
		dust.Size = NumberSequence.new(0.06)
		dust.Transparency = NumberSequence.new(0.6)
		local air = part("Air", Vector3.new(22, 6, 22), center + Vector3.new(0, 6, 0), shadow)
		air.Transparency = 1
		air.CanCollide = false
		air.CanQuery = false
		dust.Parent = air

		sign(room.key, center + Vector3.new(0, 9.5, 0))

		for _, o in { { 7.6, 0 }, { -7.6, 0 }, { 0, 7.6 } } do
			table.insert(arena.fuseSpots, center + Vector3.new(o[1], 1.5, o[2]))
		end
		table.insert(arena.batterySpots, center + Vector3.new(0, 0.4, -7.6))
		for _, o in { { 5, 5 }, { -5, -5 } } do
			table.insert(arena.spawns, center + Vector3.new(o[1], 3.5, o[2]))
		end
	end

	Basement.build(arena, theme, {
		part = part,
		hide = hideout,
		practical = practical,
		sign = sign,
		light = function(position, range)
			lampAt(Vector3.new(1.4, 0.4, 1.4), position, range, 1.3)
		end,
	})

	-- ===== Dehors =====
	for _ = 1, 90 do
		local angle, distance = random:NextNumber(0, 2 * math.pi), random:NextNumber(82, 170)
		theme.scenery(Props.maker(folder, CFrame.new(math.cos(angle) * distance, -1, math.sin(angle) * distance) * CFrame.Angles(0, angle, 0)), random)
	end
	for _, o in { { 0, HALF + 10, 130, 18 }, { 0, -HALF - 10, 130, 18 }, { HALF + 10, -30, 18, 78 }, { HALF + 10, 55, 18, 26 }, { -HALF - 10, 0, 18, 130 } } do
		local cloud = part("Weather", Vector3.new(o[3], 1, o[4]), Vector3.new(o[1], 32, o[2]), shadow)
		cloud.Transparency = 1
		cloud.CanCollide = false
		cloud.CanQuery = false
		local drops = Instance.new("ParticleEmitter")
		drops.EmissionDirection = Enum.NormalId.Bottom
		for name, value in theme.weather do
			drops[name] = value
		end
		drops.Parent = cloud
	end
	-- La silhouette derrière une fenêtre approche chaque nuit : elle est posée par Haunts
	folder:SetAttribute("WatcherWall", -HALF)

	folder.Parent = parent
	return arena
end

return MapBuilder
