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
		part("WallX", Vector3.new(1, 16, 82), Vector3.new(side * 40.5, 8, 0), WOOD)
		part("WallZ", Vector3.new(80, 16, 1), Vector3.new(0, 8, side * 40.5), WOOD)
		for _, c in { -20, 20 } do
			local glass = Color3.fromRGB(120, 150, 210)
			part("Window", Vector3.new(0.2, 5, 8), Vector3.new(side * 39.9, 8, c), glass, Enum.Material.Neon).Transparency = 0.5
			part("Window", Vector3.new(8, 5, 0.2), Vector3.new(c, 8, side * 39.9), glass, Enum.Material.Neon).Transparency = 0.5
		end
	end
	-- Murs intérieurs en croix : portes de 8 de large à ±20
	for _, segment in { { -40, -24 }, { -16, 16 }, { 24, 40 } } do
		local length, center = segment[2] - segment[1], (segment[1] + segment[2]) / 2
		part("InnerZ", Vector3.new(1, 16, length), Vector3.new(0, 8, center), DARK)
		part("InnerX", Vector3.new(length, 16, 1), Vector3.new(center, 8, 0), DARK)
	end
	for _, c in { -20, 20 } do -- linteaux
		part("Lintel", Vector3.new(1, 6, 8), Vector3.new(0, 13, c), DARK)
		part("Lintel", Vector3.new(8, 6, 1), Vector3.new(c, 13, 0), DARK)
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
	part("Workbench", Vector3.new(4, 4, 16), Vector3.new(37.5, 2, 20), DARK)
	for _, c in { { -20, -20, "SALON" }, { 20, -20, "CUISINE" }, { -20, 20, "CHAMBRE" }, { 20, 20, "ATELIER" } } do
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
			for _, o in { { -5, 5 }, { 5, -5 } } do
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
	label(title, "WHICH ONE\nIS REAL?", Vector3.zero, 16)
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
		lamps = lamps,
		generator = generator,
		fuseSpots = fuseSpots,
		spawns = spawns,
		podiums = podiums,
		trial = TRIAL,
	}
end

return MapBuilder
