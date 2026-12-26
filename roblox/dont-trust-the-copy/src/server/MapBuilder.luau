-- Construit le chalet, la salle du procès et le lobby au lancement du serveur.
local Lighting = game:GetService("Lighting")

local MapBuilder = {}

local WOOD = Color3.fromRGB(92, 64, 45)
local DARK = Color3.fromRGB(48, 36, 30)
local TRIAL = Vector3.new(0, 0, 300)
local LOBBY = Vector3.new(0, 0, -300)

function MapBuilder.build()
	local map = Instance.new("Folder")
	map.Name = "Map"
	map.Parent = workspace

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

	-- ===== Ambiance =====
	Lighting.ClockTime = 0
	Lighting.Brightness = 1
	Lighting.Ambient = Color3.fromRGB(38, 38, 52)
	Lighting.OutdoorAmbient = Color3.fromRGB(30, 34, 52)
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.4
	atmosphere.Color = Color3.fromRGB(150, 160, 190)
	atmosphere.Parent = Lighting
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Contrast = 0.15
	grade.Saturation = -0.2
	grade.Parent = Lighting

	-- ===== Chalet 80 x 80 =====
	part("Snow", Vector3.new(260, 2, 260), Vector3.new(0, -2, 0), Color3.fromRGB(225, 232, 245), Enum.Material.Snow)
	part("Floor", Vector3.new(82, 1, 82), Vector3.new(0, -0.5, 0), WOOD)
	part("Roof", Vector3.new(82, 1, 82), Vector3.new(0, 16.5, 0), DARK)
	for _, side in { -1, 1 } do
		-- Mur percé de deux vraies fenêtres : on voit la tempête dehors
		local function wall(name, length, y, height, along, color, material)
			local size = Vector3.new(1, height, length)
			local position = Vector3.new(side * 40.5, y, along)
			local a = part(name, size, position, color, material)
			local b = part(name, Vector3.new(size.Z, size.Y, size.X), Vector3.new(along, y, position.X), color, material)
			return a, b
		end
		for _, s in { { -41, -24 }, { -16, 16 }, { 24, 41 } } do
			wall("Wall", s[2] - s[1], 8, 16, (s[1] + s[2]) / 2, WOOD)
		end
		for _, c in { -20, 20 } do
			wall("WallLow", 8, 2.75, 5.5, c, WOOD)
			wall("WallHigh", 8, 13.25, 5.5, c, WOOD)
			local a, b = wall("Glass", 8, 8, 5, c, Color3.fromRGB(150, 180, 220), Enum.Material.Glass)
			a.Transparency, b.Transparency = 0.6, 0.6
			wall("Frame", 0.4, 8, 5, c, DARK)
		end
	end
	-- Murs intérieurs en croix : portes de 8 de large à ±20
	for _, segment in { { -40, -24 }, { -16, 16 }, { 24, 40 } } do
		local length, center = segment[2] - segment[1], (segment[1] + segment[2]) / 2
		part("InnerZ", Vector3.new(1, 16, length), Vector3.new(0, 8, center), DARK)
		part("InnerX", Vector3.new(length, 16, 1), Vector3.new(center, 8, 0), DARK)
	end
	local doors = {} -- invisibles et ouvertes, sauf quand le Double les verrouille
	for _, c in { -20, 20 } do -- linteaux
		for _, door in
			{
				part("Door", Vector3.new(0.6, 10, 8), Vector3.new(0, 5, c), Color3.fromRGB(110, 25, 25)),
				part("Door", Vector3.new(8, 10, 0.6), Vector3.new(c, 5, 0), Color3.fromRGB(110, 25, 25)),
			}
		do
			door.CanCollide = false
			door.CanQuery = false
			door.Transparency = 1
			table.insert(doors, door)
		end
		part("Lintel", Vector3.new(1, 6, 8), Vector3.new(0, 13, c), DARK)
		part("Lintel", Vector3.new(8, 6, 1), Vector3.new(c, 13, 0), DARK)
	end

	-- Poutres au plafond
	for z = -32, 32, 16 do
		part("Beam", Vector3.new(80, 1, 1.2), Vector3.new(0, 15.4, z), DARK)
	end

	-- Dehors : forêt, neige qui tombe et une silhouette qui observe
	local random = Random.new(7)
	for _ = 1, 60 do
		local angle, distance = random:NextNumber(0, 2 * math.pi), random:NextNumber(66, 120)
		local x, z, height = math.cos(angle) * distance, math.sin(angle) * distance, random:NextNumber(14, 26)
		part("Trunk", Vector3.new(1.6, height, 1.6), Vector3.new(x, height / 2 - 1, z), DARK, Enum.Material.Wood)
		for level = 1, 3 do
			local width = 11 - level * 2.6
			local leaves = part("Leaves", Vector3.new(width, 3, width), Vector3.new(x, height * (0.35 + level * 0.2), z), Color3.fromRGB(38, 62, 52), Enum.Material.Snow)
			leaves.Orientation = Vector3.new(0, level * 30, 0)
		end
	end
	for _, o in { { 0, 52, 130, 18 }, { 0, -52, 130, 18 }, { 52, 0, 18, 130 }, { -52, 0, 18, 130 } } do
		local cloud = part("Snowfall", Vector3.new(o[3], 1, o[4]), Vector3.new(o[1], 30, o[2]), DARK)
		cloud.Transparency = 1
		cloud.CanCollide = false
		local flakes = Instance.new("ParticleEmitter")
		flakes.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		flakes.EmissionDirection = Enum.NormalId.Bottom
		flakes.Rate = 60
		flakes.Lifetime = NumberRange.new(4)
		flakes.Speed = NumberRange.new(7, 10)
		flakes.Acceleration = Vector3.new(3, 0, 1)
		flakes.Size = NumberSequence.new(0.35)
		flakes.Parent = cloud
	end
	local shadow = Color3.fromRGB(5, 5, 8)
	part("WatcherBody", Vector3.new(2.4, 8, 1.4), Vector3.new(-20, 3, -56), shadow, Enum.Material.SmoothPlastic)
	part("WatcherHead", Vector3.new(1.8, 2, 1.6), Vector3.new(-20, 8, -56), shadow, Enum.Material.SmoothPlastic)
	for _, x in { -20.4, -19.6 } do
		part("WatcherEye", Vector3.new(0.3, 0.2, 0.1), Vector3.new(x, 8.2, -55.15), Color3.fromRGB(255, 20, 20), Enum.Material.Neon)
	end

	-- Mobilier, plaqué contre les murs extérieurs
	local red, white = Color3.fromRGB(130, 40, 40), Color3.fromRGB(200, 200, 205)
	part("Rug", Vector3.new(16, 0.1, 16), Vector3.new(-20, 0.05, -20), red, Enum.Material.Fabric)
	part("Sofa", Vector3.new(4, 3, 12), Vector3.new(-37, 1.5, -28), red, Enum.Material.Fabric)
	part("Fireplace", Vector3.new(10, 9, 3), Vector3.new(-28, 4.5, -38), Color3.fromRGB(90, 90, 95), Enum.Material.Cobblestone)
	part("Fire", Vector3.new(5, 3, 0.4), Vector3.new(-28, 2, -36.4), Color3.fromRGB(255, 120, 30), Enum.Material.Neon)
	part("Counter", Vector3.new(20, 4, 4), Vector3.new(24, 2, -37.5), white, Enum.Material.Marble)
	part("Fridge", Vector3.new(4, 9, 4), Vector3.new(37.5, 4.5, -37.5), white, Enum.Material.Metal)
	for _, x in { -32, -20 } do
		part("Bed", Vector3.new(7, 2.5, 10), Vector3.new(x, 1.25, 34.5), Color3.fromRGB(60, 80, 130), Enum.Material.Fabric)
		part("Pillow", Vector3.new(5, 0.8, 2.5), Vector3.new(x, 2.9, 38), white, Enum.Material.Fabric)
	end
	part("Shelf", Vector3.new(9, 10, 2), Vector3.new(-6.5, 5, -38.8), DARK)
	for i = 0, 11 do -- livres
		local color = Color3.fromHSV((i * 0.17) % 1, 0.5, 0.45)
		part("Book", Vector3.new(0.9, 1.6, 0.4), Vector3.new(-9.6 + (i % 6) * 1.2, if i < 6 then 4 else 7, -37.7), color, Enum.Material.Fabric)
	end
	-- Une armoire-cachette par pièce : { centre, direction de la porte }
	local hideSpots = {}
	for _, spot in
		{
			{ Vector3.new(-37.9, 4.5, -12.4), Vector3.new(1, 0, 0) },
			{ Vector3.new(37.9, 4.5, -9.5), Vector3.new(-1, 0, 0) },
			{ Vector3.new(-6, 4.5, 37.9), Vector3.new(0, 0, -1) },
			{ Vector3.new(8, 4.5, 37.9), Vector3.new(0, 0, -1) },
		}
	do
		local center, out = spot[1], spot[2]
		local alongX = out.X ~= 0
		local cabinet = part("Cabinet", if alongX then Vector3.new(4, 9, 5) else Vector3.new(5, 9, 4), center, DARK)
		part("CabinetGap", if alongX then Vector3.new(0.1, 8, 0.25) else Vector3.new(0.25, 8, 0.1), center + out * 2.03, shadow, Enum.Material.SmoothPlastic)
		local inside = Vector3.new(center.X, 3.2, center.Z)
		local exit = inside + out * 5
		table.insert(hideSpots, {
			part = cabinet,
			inside = CFrame.lookAt(inside, exit),
			exit = CFrame.lookAt(exit, exit + out),
		})
	end
	part("Clock", Vector3.new(3, 10, 2), Vector3.new(-38.5, 5, -7), DARK)
	part("ClockFace", Vector3.new(0.1, 2, 2), Vector3.new(-36.95, 8, -7), white, Enum.Material.Neon)
	for i, z in { 6, 9.5 } do
		local barrel = part("Barrel", Vector3.new(4, 3, 3), Vector3.new(38, 2, z), WOOD)
		barrel.Shape = Enum.PartType.Cylinder
		barrel.Orientation = Vector3.new(0, i * 15, 90)
	end
	-- Portraits dont les yeux brillent
	for _, z in { -8, 8 } do
		for _, side in { -1, 1 } do
			part("Portrait", Vector3.new(0.3, 5, 4), Vector3.new(side * 0.7, 8, z), Color3.fromRGB(120, 90, 40), Enum.Material.Wood)
			part("Canvas", Vector3.new(0.1, 4.2, 3.2), Vector3.new(side * 0.9, 8, z), shadow, Enum.Material.Fabric)
			for _, eye in { -0.5, 0.5 } do
				part("Eye", Vector3.new(0.1, 0.18, 0.35), Vector3.new(side * 0.97, 8.7, z + eye), Color3.fromRGB(255, 60, 40), Enum.Material.Neon)
			end
		end
	end
	-- Le feu reste allumé pendant les coupures
	local fireLight = Instance.new("PointLight")
	fireLight.Color = Color3.fromRGB(255, 120, 40)
	fireLight.Range = 18
	fireLight.Brightness = 1.2
	fireLight.Parent = map.Fire
	part("Workbench", Vector3.new(4, 4, 16), Vector3.new(37.5, 2, 20), DARK)
	for _, c in { { -20, -20, "living" }, { 20, -20, "kitchen" }, { -20, 20, "bedroom" }, { 20, 20, "workshop" } } do
		local sign = part("Sign", Vector3.new(1, 1, 1), Vector3.new(c[1], 13, c[2]), DARK)
		sign.Transparency = 1
		sign.CanCollide = false
		label(sign, c[3], Vector3.zero, 7).MaxDistance = 45
	end

	local lamps = {}
	for _, x in { -20, 20 } do
		for _, z in { -20, 20 } do
			table.insert(lamps, light(Vector3.new(x, 15.6, z), 40, Color3.fromRGB(255, 190, 120), 1.4))
		end
	end

	local generator = part("Generator", Vector3.new(8, 6, 4), Vector3.new(26, 3, 37), Color3.fromRGB(70, 90, 70), Enum.Material.DiamondPlate)
	label(generator, "⚙️", Vector3.new(0, 5, 0), 3)

	-- Emplacements des fusibles et points d'apparition
	local fuseSpots, spawns = {}, {}
	for _, cx in { -20, 20 } do
		for _, cz in { -20, 20 } do
			for _, o in { { -10, -8 }, { 10, 8 }, { 10, -9 } } do
				table.insert(fuseSpots, Vector3.new(cx + o[1], 1.5, cz + o[2]))
			end
			for _, o in { { -5, 5 }, { 5, -5 }, { 5, 5 } } do
				table.insert(spawns, Vector3.new(cx + o[1], 4, cz + o[2]))
			end
		end
	end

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

	-- ===== Lobby =====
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
	spawnLocation.Color = red
	spawnLocation.Material = Enum.Material.Fabric
	spawnLocation.Parent = map

	return {
		folder = map,
		doors = doors,
		hideSpots = hideSpots,
		boards = boards,
		lamps = lamps,
		generator = generator,
		fuseSpots = fuseSpots,
		spawns = spawns,
		podiums = podiums,
		trial = TRIAL,
	}
end

return MapBuilder
