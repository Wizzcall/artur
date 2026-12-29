-- Construit le lobby, la salle du procès et, à chaque partie, la map choisie.
local Lighting = game:GetService("Lighting")
local Blood = require(script.Parent.Blood)
local Basement = require(script.Parent.Basement)
local Props = require(script.Parent.Props)
local Stations = require(script.Parent.Stations)
local Themes = require(script.Parent.Themes)

local MapBuilder = {}
local Kit = Props.kit
local Portraits = require(script.Parent.Portraits)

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
	Lighting.EnvironmentDiffuseScale = 0.08
	Lighting.EnvironmentSpecularScale = 1
	Lighting.ShadowSoftness = 0.15
	Lighting.ExposureCompensation = 0.25
	Lighting.Ambient = theme.ambient
	Lighting.OutdoorAmbient = theme.outdoor
	effect("Atmosphere", { Density = theme.fog, Color = theme.fogColor, Decay = Color3.new(), Haze = 0, Glare = 0 })
	effect("ColorCorrectionEffect", { Contrast = 0.24, Saturation = -0.12, TintColor = theme.tint })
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

	-- ===== Salle du procès : une cave. Une ampoule nue au-dessus de chaque suspect, et rien d'autre. =====
	local BRICK, SOIL = Color3.fromRGB(34, 28, 27), Color3.fromRGB(24, 21, 20)
	part("TrialFloor", Vector3.new(60, 1, 60), TRIAL + Vector3.new(0, -0.5, 0), SOIL, Enum.Material.Concrete)
	for _, side in { -1, 1 } do
		part("TrialWall", Vector3.new(1, 24, 60), TRIAL + Vector3.new(side * 30, 12, 0), BRICK, Enum.Material.Brick)
		part("TrialWall", Vector3.new(60, 24, 1), TRIAL + Vector3.new(0, 12, side * 30), BRICK, Enum.Material.Brick)
	end
	part("TrialRoof", Vector3.new(60, 1, 60), TRIAL + Vector3.new(0, 24.5, 0), SOIL, Enum.Material.Concrete)
	local podiums = {}
	for letter, x in { A = -7, B = 7 } do
		local podium = part("Podium" .. letter, Vector3.new(6, 2, 6), TRIAL + Vector3.new(x, 1, 0), Color3.fromRGB(40, 37, 35), Enum.Material.Concrete)
		label(podium, letter, Vector3.new(0, 7.6, 0), 1.5)
		-- L'ampoule au bout de son fil, juste au-dessus de sa tête
		part("TrialWire", Vector3.new(0.08, 11.6, 0.08), TRIAL + Vector3.new(x, 18.2, 1.6), Color3.new(), Enum.Material.SmoothPlastic).CanCollide = false
		local bulb = part("TrialBulb", Vector3.new(0.5, 0.65, 0.5), TRIAL + Vector3.new(x, 12.1, 1.6), Color3.fromRGB(255, 206, 140), Enum.Material.Neon)
		bulb.CanCollide = false
		bulb.CastShadow = false
		local halo = light(TRIAL + Vector3.new(x, 11.6, 1.8), 17, Color3.fromRGB(255, 196, 130), 1.7).part
		halo.Transparency, halo.CastShadow, halo.CanCollide = 1, false, false
		podiums[letter] = TRIAL + Vector3.new(x, 5, 0)
	end

	-- Des piliers mangés par le noir, et des tuyaux
	for _, sx in { -1, 1 } do
		for _, z in { -24, -8, 8, 24 } do
			local add = Props.maker(map, CFrame.new(TRIAL + Vector3.new(sx * 25, 0, z)))
			add(3, 24, 3, 0, 12, 0, Color3.fromRGB(30, 27, 27), Enum.Material.Concrete)
			add(3.6, 1.2, 3.6, 0, 0.6, 0, Color3.fromRGB(22, 20, 20), Enum.Material.Concrete)
		end
		part("TrialPipe", Vector3.new(0.7, 0.7, 58), TRIAL + Vector3.new(sx * 22, 21, 0), Color3.fromRGB(58, 38, 28), Enum.Material.CorrodedMetal).CanCollide = false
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
	for name, look in { TrialFloor = "Slabs", TrialWall = "BlackBrick", TrialRoof = "BlackBrick", LobbyFloor = "OldPlanks", LobbyWall = "Wallpaper", LobbyRoof = "DarkPlanks" } do
		for _, object in map:GetChildren() do
			if object.Name == name then
				object:SetAttribute("Look", look)
			end
		end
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
	for _ = 1, 3 do -- flaques : des lobes irréguliers, mouillés, jamais un rond parfait
		local x, z = random:NextNumber(-13, 13), random:NextNumber(-13, 13)
		for _ = 1, 4 do
			local w = random:NextNumber(0.7, 2.6)
			add(w, 0.04, w * random:NextNumber(0.4, 0.9), x + random:NextNumber(-1, 1), 0.02, z + random:NextNumber(-1, 1), floor:Lerp(shadow, 0.45), M.Glass, { round = true, ry = random:NextNumber(0, 180), ghost = true, alpha = 0.55, shine = 0.06 })
		end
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
		local book = Kit.sub(add, random:NextNumber(-13, 13), 0.16, random:NextNumber(-13, 13), 0, random:NextNumber(0, 360))
		local cover = Color3.fromHSV(random:NextNumber(), 0.45, 0.24)
		book(0.84, 0.2, 1.12, 0.02, 0, 0, Color3.fromRGB(176, 166, 140), M.SmoothPlastic, ghost)
		for _, s in { -1, 1 } do
			book(0.92, 0.04, 1.2, 0, s * 0.12, 0, cover, M.Leather, ghost)
		end
		book(1.2, 0.26, 0.26, -0.44, 0, 0, cover, M.Leather, { shape = Enum.PartType.Cylinder, ry = 90, ghost = true })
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

-- La vitre, vue de l'intérieur : givre ou crasse qui s'efface depuis les bords, coulures, parfois une main.
-- Des dégradés posés à plat sur le verre : aucun contour net, et la lumière de la pièce les éclaire.
local PANE = Vector2.new(640, 520) -- 80 pixels par stud
local function pane(glass, side, cold, random)
	local film = if cold then Color3.fromRGB(150, 170, 192) else Color3.fromRGB(84, 88, 80)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Pane"
	gui.Face, gui.LightInfluence, gui.MaxDistance = side, 1, 70
	gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 80
	local function mark(x, y, w, h, alpha, turn, radius)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position, f.Size, f.Rotation = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), turn or 0
		f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel = film, alpha, 0
		if radius then
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(radius, 0)
			corner.Parent = f
		end
		f.Parent = gui
		return f
	end
	local function fade(f, turn, from, to)
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = turn
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, from),
			NumberSequenceKeypoint.new(0.35, from + (to - from) * 0.55),
			NumberSequenceKeypoint.new(1, to),
		})
		gradient.Parent = f
	end
	-- Les quatre bords ; ils se croisent dans les angles, où le givre est donc le plus épais
	for _ = 1, 2 do
		local wide, tall = random:NextNumber(0.2, 0.42), random:NextNumber(0.2, 0.42)
		fade(mark(PANE.X * wide / 2, PANE.Y / 2, PANE.X * wide, PANE.Y, 0), 0, 0.74, 1)
		fade(mark(PANE.X * (1 - tall / 2), PANE.Y / 2, PANE.X * tall, PANE.Y, 0), 180, 0.74, 1)
		fade(mark(PANE.X / 2, PANE.Y * tall / 2, PANE.X, PANE.Y * tall, 0), 90, 0.78, 1)
		fade(mark(PANE.X / 2, PANE.Y * (1 - wide / 2), PANE.X, PANE.Y * wide, 0), -90, 0.68, 1)
	end
	for _ = 1, 5 do -- coulures
		local length = random:NextNumber(60, 220)
		fade(mark(random:NextNumber(30, 610), random:NextNumber(0, 260) + length / 2, random:NextNumber(3, 6), length, 0, 0, 0.5), 90, 1, 0.6)
	end
	if random:NextNumber() < 0.4 then
		-- Une main posée à plat, qui a glissé vers le bas
		local x, y = 320 + random:NextNumber(90, 220) * (if random:NextNumber() < 0.5 then -1 else 1), random:NextNumber(250, 340)
		local s, lean = if random:NextNumber() < 0.5 then -1 else 1, random:NextNumber(-14, 14)
		local turn = CFrame.Angles(0, 0, math.rad(lean))
		local function print_(dx, dy, w, h, alpha, angle)
			local at = turn * Vector3.new(s * dx, dy, 0)
			return mark(x + at.X, y + at.Y, w, h, alpha, lean + s * (angle or 0), 0.5)
		end
		print_(0, 0, 34, 38, 0.55)
		print_(0, 14, 30, 24, 0.6)
		for _, f in { { -16, -36, 30, -10 }, { -6, -43, 36, -3 }, { 5, -42, 34, 3 }, { 15, -34, 28, 11 } } do
			print_(f[1], f[2], 8, f[3], 0.55, f[4]) -- la phalange, puis le bout du doigt, plus appuyé
			print_(f[1] * 1.12, f[2] - f[3] * 0.4, 9, 11, 0.5, f[4])
		end
		print_(25, -5, 9, 28, 0.55, 52)
		for _, dx in { -10, 0, 11 } do -- la traînée
			fade(print_(dx, 58, 7, 84, 0), 90, 0.7, 1)
		end
	end
	gui.Parent = glass
end

-- ===== La map de la partie =====
function MapBuilder.buildArena(id, parent)
	local theme = Themes[id]
	ambiance(theme)
	local folder = Instance.new("Folder")
	folder.Name = "Arena"
	local part, _, label = tools(folder)
	local random = Random.new(11)
	local arena = { id = id, folder = folder, rooms = {}, lamps = {}, practicals = {}, doors = {}, hideSpots = {}, fuseSpots = {}, batterySpots = {}, passages = {}, spawns = {}, stations = {}, portraits = {}, windows = {} }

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
				local normal = if alongX then Vector3.new(0, 0, 1) else Vector3.new(1, 0, 0)
				for _, way in { -1, 1 } do
					if exterior and way == math.sign(line) then
						continue -- rien à accrocher dehors
					end
					local frame = put("Picture", 2.3, 3, 7.2, s * 6.4, 0.2, theme.trim, theme.trimMaterial)
					frame.Position += normal * way * 0.6
					local canvas = put("Canvas", 1.9, 2.6, 7.2, s * 6.4, 0.1, theme.canvas, Enum.Material.Fabric)
					canvas.Position += normal * way * 0.72
					-- Un vrai portrait : baguettes dorées, épaules, col, visage pâle aux orbites vides
					local at = CFrame.new(canvas.Position) * CFrame.Angles(0, (if alongX then 0 else math.pi / 2) + (if way > 0 then math.pi else 0), 0)
					local paint = Props.maker(folder, at)
					local gilt = Color3.fromRGB(118, 92, 50)
					for _, e in { -1, 1 } do
						Kit.tube(paint, Vector3.new(e * 1.06, -1.42, -0.02), Vector3.new(e * 1.06, 1.42, -0.02), 0.2, gilt, Enum.Material.Metal)
						Kit.tube(paint, Vector3.new(-1.06, e * 1.42, -0.02), Vector3.new(1.06, e * 1.42, -0.02), 0.2, gilt, Enum.Material.Metal)
					end
					local face = if alongX
						then (if way > 0 then Enum.NormalId.Back else Enum.NormalId.Front)
						else (if way > 0 then Enum.NormalId.Right else Enum.NormalId.Left)
					table.insert(arena.portraits, Portraits.hang(canvas, face, #arena.portraits % Portraits.Count + 1, function(figure)
						return Props.maker(figure, at)
					end, theme.canvas:Lerp(Color3.fromRGB(206, 190, 168), 0.6), random:NextNumber() < 0.2))
				end
			end
			put("Jamb", 0.6, 10.4, 5.2, s * 4.1, 1.5, theme.trim, theme.trimMaterial)
			-- Le bas des murs : panneaux moulurés au chalet, carreaux fêlés ailleurs
			for _, way in { -1, 1 } do
				if not exterior or way ~= math.sign(line) then
					local at = CFrame.new(if alongX then Vector3.new(center, 0, line) else Vector3.new(line, 0, center))
						* CFrame.Angles(0, (if alongX then 0 else math.pi / 2) + (if way > 0 then math.pi else 0), 0)
					local low = Props.maker(folder, at * CFrame.new(s * 10.4, 2.75, -0.5))
					local tone = theme.wall:Lerp(theme.trim, 0.45)
					if theme.beams then
						low(12.6, 3.4, 0.06, 0, 0, 0, theme.trim, theme.trimMaterial, { ghost = true })
						for i = -2, 2 do
							low(1.95, 2.75, 0.14, i * 2.46, 0, 0, tone, theme.trimMaterial, { ghost = true })
							low(1.45, 2.25, 0.22, i * 2.46, 0, 0, theme.wall:Lerp(theme.trim, 0.3), theme.trimMaterial, { ghost = true })
						end
					else
						low(12.4, 3.4, 0.06, 0, 0.05, 0, tone, Enum.Material.Marble, { ghost = true })
						for i = -3, 3 do
							low(0.05, 3.4, 0.08, i * 1.77, 0.05, 0, tone:Lerp(shadow, 0.5), Enum.Material.SmoothPlastic, { ghost = true })
						end
						low(12.4, 0.05, 0.08, 0, 0.05, 0, tone:Lerp(shadow, 0.5), Enum.Material.SmoothPlastic, { ghost = true })
						if random:NextNumber() < 0.7 then -- un carreau tombé
							low(1.7, 1.62, 0.1, random:NextInteger(-3, 2) * 1.77 + 0.88, 0.9, 0, theme.wall:Lerp(shadow, 0.55), Enum.Material.Concrete, { ghost = true })
						end
					end
				end
			end
		end
		if exterior then
			put("WallLow", 8, 3.5, 1.75, 0, 1, theme.wall, theme.wallMaterial)
			put("WallHigh", 8, HEIGHT - 10, (HEIGHT + 10) / 2, 0, 1, theme.wall, theme.wallMaterial)
			local glass = put("Glass", 8, 6.5, 6.75, 0, 0.3, Color3.fromRGB(150, 180, 210), Enum.Material.Glass)
			glass.Transparency = 0.6
			glass.Reflectance = 0.16
			glass.CastShadow = false
			local side = if alongX
				then (if line > 0 then Enum.NormalId.Front else Enum.NormalId.Back)
				else (if line > 0 then Enum.NormalId.Left else Enum.NormalId.Right)
			table.insert(arena.windows, { glass = glass, face = side })
			pane(glass, side, id == "cabin", random)
			-- La lune entre par la fenêtre : les croisillons dessinent leur ombre au sol
			local out = math.sign(line)
			local moon = put("Moon", 0.2, 0.2, 14, 0, 0.2, theme.moon, Enum.Material.SmoothPlastic)
			moon.Transparency, moon.CanCollide, moon.CanQuery, moon.CastShadow = 1, false, false, false
			local from = moon.Position + (if alongX then Vector3.new(0, 0, out * 6) else Vector3.new(out * 6, 0, 0))
			local to = moon.Position - (if alongX then Vector3.new(0, 14, out * 9) else Vector3.new(out * 9, 14, 0))
			moon.CFrame = CFrame.lookAt(from, to)
			local ray = Instance.new("SpotLight")
			ray.Face, ray.Angle, ray.Range, ray.Brightness = Enum.NormalId.Front, 58, 36, 3
			ray.Color, ray.Shadows = theme.moon, true
			ray.Parent = moon
			put("Mullion", 0.25, 6.5, 6.75, 0, 0.5, theme.trim, theme.trimMaterial)
			put("Mullion", 8, 0.25, 6.9, 0, 0.5, theme.trim, theme.trimMaterial)
			put("Sill", 8.8, 0.35, 3.6, 0, 1.9, theme.trim, theme.trimMaterial)
			-- La météo tombe juste derrière la vitre : c'est là qu'on la regarde
			local sky = put("Weather", 16, 1, theme.near.Height, 0, 11, shadow, Enum.Material.SmoothPlastic)
			sky.Position += (if alongX then Vector3.new(0, 0, 1) else Vector3.new(1, 0, 0)) * out * 7.5
			sky.Transparency, sky.CanCollide, sky.CanQuery, sky.CanTouch, sky.CastShadow = 1, false, false, false, false
			local fall = Instance.new("ParticleEmitter")
			fall.EmissionDirection, fall.LightInfluence = Enum.NormalId.Bottom, 0.2
			for name, value in theme.near.Drops do
				fall[name] = value
			end
			fall.Parent = sky
			if id == "cabin" then -- neige sur le rebord, stalactites
				local ledge = Props.maker(folder, CFrame.new(if alongX then Vector3.new(center, 0, line + out * 0.7) else Vector3.new(line + out * 0.7, 0, center)) * CFrame.Angles(0, if alongX then 0 else math.pi / 2, 0))
				ledge(8.4, 0.5, 0.9, 0, 3.8, 0, Color3.fromRGB(226, 234, 246), Enum.Material.Snow, { round = true, ghost = true })
				for i = 0, 5 do
					local length = 0.5 + (i * 5 % 4) * 0.4
					ledge(0.22, length * 2, 0.22, -3.4 + i * 1.36, 10, 0, Color3.fromRGB(190, 214, 236), Enum.Material.Ice, { round = true, ghost = true, alpha = 0.2 })
				end
			end
			-- Rideaux : une tringle, deux pans de tissu qui tombent, l'un parfois à moitié arraché
			local inside = Props.maker(folder, CFrame.new(if alongX then Vector3.new(center, 0, line) else Vector3.new(line, 0, center))
				* CFrame.Angles(0, (if alongX then 0 else math.pi / 2) + (if out < 0 then math.pi else 0), 0) * CFrame.new(0, 0, -1))
			local metal = Color3.fromRGB(96, 78, 48)
			Kit.tube(inside, Vector3.new(-4.9, 10.75, 0), Vector3.new(4.9, 10.75, 0), 0.16, metal, Enum.Material.Metal)
			for _, s in { -1, 1 } do
				inside(0.36, 0.36, 0.36, s * 5, 10.75, 0, metal, Enum.Material.Metal, { round = true })
				local torn = random:NextNumber() < 0.3
				local width, height = if torn then 0.9 else 1.7, if torn then 5.2 else 8.6
				Kit.drape(inside, width, height, s * 4.1, 10.7 - height / 2, 0, theme.curtain, if torn then 3 else 6)
			end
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
		local cabinet = Props.maker(folder, origin)(5, 8.2, 3.9, 0, 4.7, 2.05, theme.cabinet:Lerp(shadow, 0.3), theme.cabinetMaterial, { name = "Cabinet" })
		-- Tout le reste est rangé dessous : quand l'armoire tremble, tout tremble
		local add = Props.maker(cabinet, origin)
		local wood = theme.cabinetMaterial == Enum.Material.Wood
		Kit.soft(add, 5.8, 0.42, 4.7, 0, 9.15, 1.95, theme.trim, theme.trimMaterial, 0.18)
		add(5.4, 0.3, 4.3, 0, 8.85, 2, theme.cabinet, theme.cabinetMaterial)
		add(5.3, 0.45, 4.2, 0, 0.62, 2, theme.trim, theme.trimMaterial)
		for _, x in { -2.2, 2.2 } do
			for _, z in { 0.35, 3.6 } do
				add(0.6, 0.5, 0.6, x, 0.24, z, theme.trim, theme.trimMaterial, { round = true })
			end
			Kit.post(add, 7.9, 0.3, x * 1.13, 4.75, 0.02, theme.trim, theme.trimMaterial)
		end
		for _, side in { -1, 1 } do
			Kit.framed(add, 2.3, 4.2, side * 1.18, 2.95, -0.02, theme.cabinet, theme.cabinetMaterial, { rail = 0.32 })
			-- Persiennes : c'est par là qu'on regarde quand on se cache
			add(2.3, 3.5, 0.1, side * 1.18, 6.85, 0.04, shadow, Enum.Material.SmoothPlastic)
			for _, edge in { -1, 1 } do
				add(0.32, 3.5, 0.2, side * 1.18 + edge * 0.99, 6.85, -0.02, theme.cabinet, theme.cabinetMaterial)
				add(2.3, 0.32, 0.2, side * 1.18, 6.85 + edge * 1.6, -0.02, theme.cabinet, theme.cabinetMaterial)
			end
			for slat = 0, 7 do
				add(1.68, 0.3, 0.07, side * 1.18, 5.62 + slat * 0.35, -0.02, theme.cabinet, theme.cabinetMaterial, { rx = 38 })
			end
			if wood then
				Kit.knob(add, side * 0.24, 4.95, -0.14)
			else
				Kit.handle(add, 0.9, side * 0.24, 4.95, -0.1, Color3.fromRGB(150, 152, 156), true)
			end
			for _, y in { 1.6, 4.4, 7.9 } do
				Kit.post(add, 0.5, 0.15, side * 2.36, y, -0.12, Color3.fromRGB(110, 92, 60), Enum.Material.Metal)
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
		label(holder, key, Vector3.zero, 2.2).MaxDistance = 15 -- discret : on le lit en passant, pas de loin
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
		light.Color, light.Range, light.Brightness, light.Shadows = color, 12, 1.3, true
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
			local weave = Props.maker(folder, CFrame.new(center + Vector3.new(0, 0.1, 0)))
			local cloth, pale, flat = Enum.Material.Fabric, room.rug:Lerp(Color3.fromRGB(196, 170, 120), 0.45), { ghost = true }
			for _, s in { -1, 1 } do -- double liseré, coins, franges
				for _, d in { 4.9, 4.4 } do
					weave(d * 2, 0.02, 0.14, 0, 0, s * d, pale, cloth, flat)
					weave(0.14, 0.02, d * 2, s * d, 0, 0, pale, cloth, flat)
				end
				for i = 0, 15 do
					weave(0.14, 0.03, 0.6, -5.75 + i * 0.77, -0.06, s * 6.25, pale, cloth, { ry = (i * 7 % 5) * 5 - 10, ghost = true })
				end
				for _, t in { -1, 1 } do
					weave(1.5, 0.03, 1.5, s * 3.4, 0, t * 3.4, pale, cloth, { ry = 45, ghost = true })
					weave(1, 0.05, 1, s * 3.4, 0, t * 3.4, room.rug, cloth, { ry = 45, ghost = true })
				end
			end
			for i, ring in { { 5.2, pale }, { 4.7, theme.trim }, { 3.6, pale }, { 3.1, room.rug } } do -- médaillon
				Kit.post(weave, 0.02 + i * 0.008, ring[1], 0, 0, 0, ring[2], cloth, { ghost = true })
			end
			-- Le passage a usé la laine : des voiles à peine plus clairs, trop légers pour qu'on en voie le bord
			for _, w in { { 0, 3.6, 3, 5 }, { 0, -3.6, 2.8, 5 }, { 3.6, 0, 5, 2.8 }, { -3.6, 0, 5, 3 } } do
				for i = 1, 5 do
					local k = 1.3 - i * 0.2
					weave(w[3] * k, 0.02, w[4] * k, w[1] + random:NextNumber(-0.4, 0.4), 0.05 + i * 0.003, w[2] + random:NextNumber(-0.4, 0.4), room.rug:Lerp(Color3.fromRGB(140, 128, 108), 0.45), cloth, { round = true, ry = random:NextNumber(-20, 20), alpha = 0.9, ghost = true })
				end
			end
			-- Deux plis qui traversent le tapis : la même laine, juste soulevée
			for i = 1, 2 do
				local fold = Kit.sub(weave, 0, -0.03, (i * 2 - 3) * random:NextNumber(2.2, 4.2), 0, random:NextNumber(-9, 9), 0)
				for j = -4, 4 do -- en tronçons, pour qu'il ondule
					fold(1.75, 0.34 - math.abs(j) * 0.03, 0.5, j * 1.18, 0, math.sin(j * 1.3 + i) * 0.16, room.rug, cloth, { shape = Enum.PartType.Block, round = true, ry = math.cos(j * 1.3 + i) * -9, ghost = true })
				end
			end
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
		Blood.room(folder, center, ROOM / 2 - 0.5)

		-- Mission de la pièce, contre le mur du fond
		local kind = Stations.Kinds[index]
		local station = Instance.new("Model")
		station.Name = "Station"
		station:SetAttribute("Kind", kind)
		local stationAt = CFrame.new(center + Vector3.new(6.6, 0, -ROOM / 2 + 1.7)) * CFrame.Angles(0, math.pi, 0)
		local reacts = Stations.Build[kind](Props.maker(station, stationAt))
		reacts:SetAttribute("Look", "None") -- le serveur change sa couleur : pas de photo dessus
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
		local bulb = lampAt(theme.lampSize, center + Vector3.new(0, HEIGHT - 2.2, 0), 32, ({ 1.1, 0.7, 1, 0.55, 1.2, 0.8, 0.5, 1, 0.75 })[index])
		if index % 2 == 1 then -- une pièce sur deux
			practical(CFrame.new(center + Vector3.new(0, 11.7, -ROOM / 2 + 0.75)) * CFrame.Angles(0, math.pi, 0))
		end
		local above = Props.maker(folder, CFrame.new(center + Vector3.new(0, HEIGHT - 2, 0)))
		local pieces = {}
		if theme.beams then -- abat-jour en tôle au-dessus d'une ampoule
			bulb.Shape, bulb.Size = Enum.PartType.Ball, Vector3.one * 0.85
			for i, w in { 3, 2.5, 1.9, 1.2 } do
				pieces[i] = Kit.post(above, 0.16, w, 0, 0.02 + i * 0.13, 0, theme.trim, Enum.Material.Metal)
			end
			pieces[5] = Kit.post(above, 0.4, 0.4, 0, 0.75, 0, Color3.fromRGB(120, 94, 52), Enum.Material.Metal)
		else -- réglette : un tube qui éclaire, un tube mort à côté
			bulb.Shape, bulb.Size = Enum.PartType.Cylinder, Vector3.new(theme.lampSize.X - 0.5, 0.26, 0.26)
			bulb.Position += Vector3.new(0, -0.1, -0.32)
			above(theme.lampSize.X, 0.24, 0.5, 0, -0.02, 0, theme.trim, Enum.Material.Metal, { ghost = true }).CastShadow = false
			pieces[1] = above(theme.lampSize.X - 0.5, 0.26, 0.26, 0, -0.3, 0.32, Color3.fromRGB(96, 100, 100), Enum.Material.SmoothPlastic, { shape = Enum.PartType.Cylinder, ghost = true })
			for i, z in { -0.32, 0.32 } do
				pieces[i + 1] = above(theme.lampSize.X, 0.1, 0.8, 0, 0.05, z * 1.9, theme.trim, Enum.Material.Metal, { rx = -math.sign(z) * -24, ghost = true })
				pieces[i + 3] = above(0.24, 0.4, 1.1, math.sign(z) * (theme.lampSize.X / 2 - 0.1), -0.22, 0, Color3.fromRGB(60, 64, 66), Enum.Material.Metal, { ghost = true })
			end
		end
		for _, piece in pieces do
			piece.CastShadow = false
		end

		-- Poussière en suspension
		local dust = Instance.new("ParticleEmitter")
		dust.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		dust.Rate = 4
		dust.Lifetime = NumberRange.new(6)
		dust.Speed = NumberRange.new(0.3)
		dust.SpreadAngle = Vector2.new(180, 180)
		dust.Size = NumberSequence.new(0.06)
		dust.Transparency = NumberSequence.new(0.6)
		dust.LightInfluence = 1 -- on ne la voit que dans la lumière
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
	for i = 1, 40 do
		-- Réparti tout autour, plus dense près des fenêtres
		local angle, distance = (i + random:NextNumber(-0.4, 0.4)) * 2.4, 80 + 70 * random:NextNumber() ^ 1.5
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

	-- La photo que porte chaque grande surface (posée chez le joueur par Materials)
	for _, object in folder:GetChildren() do
		local surfaces = Themes.surfaces[object.Name]
		local look = surfaces and (theme.looks[object.Name] or surfaces)[object.Material.Name]
		if look then
			object:SetAttribute("Look", look)
		end
	end

	-- Les petits détails, rangés par pièce : chaque joueur ne dessine que ceux qui sont près de lui
	local shelves = {}
	for i, room in arena.rooms do
		local shelf = Instance.new("Folder")
		shelf.Name = "Detail"
		shelf:SetAttribute("Center", room.center)
		shelf.Parent = folder
		shelves[i] = shelf
	end
	for _, object in folder:GetChildren() do
		if object.Name == "Prop" and not object.CanQuery and math.max(math.abs(object.Position.X), math.abs(object.Position.Z)) < HALF + 1 then
			local best, gap = 1, math.huge
			for i, room in arena.rooms do
				local distance = (object.Position - room.center).Magnitude
				if distance < gap then
					best, gap = i, distance
				end
			end
			object.Parent = shelves[best]
		end
	end

	folder.Parent = parent
	return arena
end

return MapBuilder
