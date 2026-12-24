--[[
	StadiumDecor (ModuleScript) — ServerScriptService/StadiumDecor
	Habillage du stade autour du terrain (appelé par FieldBuilder) :
	  - "Bowl"  : panneaux publicitaires, tribunes en gradins (sièges aux couleurs des équipes),
	              toit, drapeaux (international)
	  - "Urban" : grillages, immeubles avec fenêtres éclairées, mur de graffitis, lampadaires
	  - projecteurs : pylônes aux coins + lumières au-dessus du terrain (une SpotLight éclaire 60 studs max,
	    elles sont donc réparties en grille au-dessus de la pelouse)
	  - écrans géants derrière les buts (mis à jour par le client : StadiumFX)

	Repères posés pour le client (CollectionService) :
	  "URFCrowdRow"   → rangée où le client génère le public (attribut Side = "Home" / "Away")
	  "URFLight"      → lumière allumée / éteinte par StadiumManager, animée par le client sur un but
	  "URFScoreboard" → écran géant (SurfaceGui "ScoreboardGui")
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Modules.Config)

local StadiumArchitect = require(script.Parent.StadiumArchitect)

local StadiumDecor = {}

local WALL_THICKNESS = 2
local WHITE = Color3.fromRGB(245, 245, 245)

local function makePart(props)
	local part = Instance.new("Part")
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		if key ~= "Parent" then
			part[key] = value
		end
	end
	part.Parent = props.Parent
	return part
end

local function decor(props)
	props.CanCollide = props.CanCollide == true
	props.CanQuery = false
	props.CanTouch = false
	return makePart(props)
end

local function folder(parent, name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function crowdRow(props, side)
	props.Name = "CrowdRow"
	local row = decor(props)
	row:SetAttribute("Side", side)
	CollectionService:AddTag(row, "URFCrowdRow")
	return row
end

local function addText(part, face, text, color, font)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 25
	gui.LightInfluence = 0.2
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = font or Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = color or WHITE
	label.Text = text
	label.Parent = gui
	return gui
end

local function light(parent, cframe, kind, props)
	local holder = decor({
		Name = "LightHolder",
		Size = Vector3.new(1, 1, 1),
		CFrame = cframe,
		Transparency = 1,
		CastShadow = false,
		Parent = parent,
	})
	local lamp = Instance.new(kind)
	for key, value in props do
		lamp[key] = value
	end
	lamp.Parent = holder
	CollectionService:AddTag(lamp, "URFLight")
	return lamp
end

-- Face avant (-Z) tournée vers le sol. (CFrame.lookAt vers le bas est dégénéré : axe parallèle à "haut")
local function pointDown(position)
	return CFrame.new(position) * CFrame.Angles(-math.pi / 2, 0, 0)
end

---------------------------------------------------------------- Géométrie commune

local function dims()
	local f = Config.Field
	local halfL, halfW = f.Length / 2, f.Width / 2
	local outerZ = halfW + f.SideMargin
	return f, halfL, halfW, outerZ
end

---------------------------------------------------------------- Panneaux publicitaires

local DEFAULT_ACCENT = Color3.fromRGB(30, 96, 220)

-- Un seul message, à la couleur du stade : un panneau coloré sur deux, l'autre blanc
local function buildBoards(model, center, accent)
	local f, _, _, outerZ = dims()
	local boards = folder(model, "AdBoards")
	local boardLength = 44
	local count = math.floor(f.Length / boardLength)
	local message = string.upper(Config.GameName)
	for _, zSide in { 1, -1 } do
		for i = 0, count - 1 do
			local colored = i % 2 == 0
			local x = center.X - (count * boardLength) / 2 + (i + 0.5) * boardLength
			local board = makePart({
				Name = "AdBoard",
				Size = Vector3.new(boardLength - 0.4, 3, 0.6),
				Position = Vector3.new(x, center.Y + 1.5, center.Z + zSide * (outerZ + WALL_THICKNESS + 0.3)),
				Color = colored and accent or WHITE,
				Material = Enum.Material.SmoothPlastic,
				Parent = boards,
			})
			addText(
				board,
				zSide == 1 and Enum.NormalId.Front or Enum.NormalId.Back,
				message,
				colored and WHITE or accent,
				Enum.Font.Oswald
			)
		end
	end
end

---------------------------------------------------------------- Tribunes (Bowl)

local function buildBowl(model, center, stadium)
	local f, halfL, _, outerZ = dims()
	local stands = folder(model, "Stands")
	local tiers = stadium.tiers
	local standOffset = outerZ + WALL_THICKNESS + 6
	local endOffset = halfL + WALL_THICKNESS + f.GoalDepth + 10
	local standLength = f.Length + 30
	local home, away = Config.Teams.Home.Color, Config.Teams.Away.Color

	-- Tribunes latérales : moitié domicile (côté -X), moitié extérieur (côté +X)
	for _, zSide in { 1, -1 } do
		for t = 1, tiers do
			local height = t * 3
			local z = center.Z + zSide * (standOffset + (t - 0.5) * 4)
			makePart({
				Name = "Tier",
				Size = Vector3.new(standLength, height, 4),
				Position = Vector3.new(center.X, center.Y - 0.3 + height / 2, z),
				Color = stadium.standColor,
				Material = Enum.Material.SmoothPlastic,
				Parent = stands,
			})
			for _, half in { -1, 1 } do
				local teamColor = half == -1 and home or away
				crowdRow({
					Size = Vector3.new(standLength / 2 - 1, 0.6, 2.2),
					Position = Vector3.new(center.X + half * standLength / 4, center.Y - 0.3 + height + 0.3, z),
					Color = teamColor:Lerp(Color3.new(0, 0, 0), 0.3 + (t % 2) * 0.1),
					Material = Enum.Material.SmoothPlastic,
					Parent = stands,
				}, half == -1 and "Home" or "Away")
			end
		end
	end

	-- Tribunes derrière les buts : supporters de l'équipe qui défend ce but
	for _, side in { 1, -1 } do
		for t = 1, tiers do
			local height = t * 3
			local x = center.X + side * (endOffset + (t - 0.5) * 4)
			makePart({
				Name = "EndTier",
				Size = Vector3.new(4, height, 2 * standOffset),
				Position = Vector3.new(x, center.Y - 0.3 + height / 2, center.Z),
				Color = stadium.standColor,
				Material = Enum.Material.SmoothPlastic,
				Parent = stands,
			})
			local sideKey = side == -1 and "Home" or "Away"
			crowdRow({
				Size = Vector3.new(2.2, 0.6, 2 * standOffset - 4),
				Position = Vector3.new(x, center.Y - 0.3 + height + 0.3, center.Z),
				Color = (side == -1 and home or away):Lerp(Color3.new(0, 0, 0), 0.35),
				Material = Enum.Material.SmoothPlastic,
				Parent = stands,
			}, sideKey)
		end
	end

	local topY = center.Y + tiers * 3

	-- Toit
	if stadium.roof then
		local depth = tiers * 4 + 6
		for _, zSide in { 1, -1 } do
			local roof = makePart({
				Name = "Roof",
				Size = Vector3.new(standLength + 10, 1, depth),
				CFrame = CFrame.new(center.X, topY + 12, center.Z + zSide * (standOffset + depth / 2 - 4))
					* CFrame.Angles(zSide * math.rad(6), 0, 0),
				Color = Color3.fromRGB(30, 32, 40),
				Material = Enum.Material.Metal,
				Parent = stands,
			})
			roof.CanCollide = false
			for i = -2, 2 do
				decor({
					Name = "RoofPillar",
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(topY + 12 - center.Y, 1.4, 1.4),
					CFrame = CFrame.new(
						center.X + i * standLength / 5,
						center.Y + (topY + 12 - center.Y) / 2,
						center.Z + zSide * (standOffset + depth - 6)
					) * CFrame.Angles(0, 0, math.pi / 2),
					Color = Color3.fromRGB(70, 74, 84),
					Material = Enum.Material.Metal,
					Parent = stands,
				})
			end
		end
	end

	-- Drapeaux (international)
	if stadium.flags then
		local count = math.floor(standLength / 22)
		for _, zSide in { 1, -1 } do
			for i = 0, count do
				local x = center.X - standLength / 2 + i * (standLength / count)
				local baseZ = center.Z + zSide * (standOffset + tiers * 4 + 1)
				decor({
					Name = "FlagPole",
					Size = Vector3.new(0.3, 10, 0.3),
					Position = Vector3.new(x, topY + 5, baseZ),
					Color = WHITE,
					Material = Enum.Material.Metal,
					Parent = stands,
				})
				decor({
					Name = "Flag",
					Size = Vector3.new(4, 2.5, 0.1),
					Position = Vector3.new(x + 2, topY + 8.6, baseZ),
					Color = (i % 2 == 0) and home or away,
					Material = Enum.Material.Fabric,
					Parent = stands,
				})
			end
		end
	end

	return standOffset, endOffset, topY
end

---------------------------------------------------------------- Terrain urbain

local BUILDING_COLORS = {
	Color3.fromRGB(150, 80, 60),
	Color3.fromRGB(190, 170, 140),
	Color3.fromRGB(110, 110, 118),
	Color3.fromRGB(170, 120, 90),
	Color3.fromRGB(90, 96, 110),
}

local function windows(building, face, rng)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 4
	gui.LightInfluence = 0
	gui.Parent = building
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(12, 14)
	grid.CellPadding = UDim2.fromOffset(8, 10)
	grid.Parent = gui
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 8)
	padding.PaddingTop = UDim.new(0, 10)
	padding.Parent = gui
	local columns = math.floor(building.Size.X * 4 / 20)
	local rows = math.floor(building.Size.Y * 4 / 24)
	-- Plafonné pour les mobiles : ~40 fenêtres par façade suffisent à l'effet "ville la nuit"
	for _ = 1, math.min(columns * rows, 40) do
		local lit = rng:NextNumber() < 0.45
		local window = Instance.new("Frame")
		window.BorderSizePixel = 0
		window.BackgroundColor3 = lit and Color3.fromRGB(255, 214, 140) or Color3.fromRGB(30, 34, 44)
		window.Parent = gui
	end
end

local function buildUrban(model, center)
	local f, halfL, _, outerZ = dims()
	local city = folder(model, "City")
	local rng = Random.new(7) -- disposition identique à chaque fois
	local fenceColor = Color3.fromRGB(120, 124, 130)

	-- Grillages
	for _, zSide in { 1, -1 } do
		decor({
			Name = "Fence",
			Size = Vector3.new(f.Length + 6, 9, 0.3),
			Position = Vector3.new(center.X, center.Y + 4.5, center.Z + zSide * (outerZ + WALL_THICKNESS + 0.5)),
			Color = fenceColor,
			Material = Enum.Material.SmoothPlastic,
			Transparency = 0.55,
			Parent = city,
		})
		-- Public debout derrière le grillage
		for _, half in { -1, 1 } do
			crowdRow({
				Size = Vector3.new(f.Length * 0.4, 0.2, 2),
				Position = Vector3.new(
					center.X + half * f.Length * 0.22,
					center.Y + 0.1,
					center.Z + zSide * (outerZ + 6)
				),
				Transparency = 1,
				Parent = city,
			}, half == -1 and "Home" or "Away")
		end
	end

	-- Mur de graffitis derrière un but
	local wall = decor({
		Name = "GraffitiWall",
		CanCollide = true,
		Size = Vector3.new(1, 8, f.Width * 0.9),
		Position = Vector3.new(center.X - halfL - f.GoalDepth - 8, center.Y + 4, center.Z),
		Color = Color3.fromRGB(70, 70, 80),
		Material = Enum.Material.SmoothPlastic,
		Parent = city,
	})
	addText(wall, Enum.NormalId.Right, "STREET  FOOT  ·  URF", Color3.fromRGB(255, 90, 160), Enum.Font.FredokaOne)

	-- Immeubles tout autour
	local function row(axis, sign, from, to, distance)
		local position = from
		while position < to do
			local width = rng:NextNumber(18, 34)
			local height = rng:NextNumber(24, 72)
			local depth = 18
			local x, z, size
			if axis == "Z" then
				x = position + width / 2
				z = center.Z + sign * (distance + depth / 2)
				size = Vector3.new(width, height, depth)
			else
				x = center.X + sign * (distance + depth / 2)
				z = position + width / 2
				size = Vector3.new(depth, height, width)
			end
			local building = makePart({
				Name = "Building",
				Size = size,
				Position = Vector3.new(x, center.Y + height / 2, z),
				Color = BUILDING_COLORS[rng:NextInteger(1, #BUILDING_COLORS)],
				Material = rng:NextNumber() < 0.5 and Enum.Material.SmoothPlastic or Enum.Material.SmoothPlastic,
				Parent = city,
			})
			local face
			if axis == "Z" then
				face = sign == 1 and Enum.NormalId.Front or Enum.NormalId.Back
			else
				face = sign == 1 and Enum.NormalId.Left or Enum.NormalId.Right
			end
			windows(building, face, rng)
			position += width + rng:NextNumber(2, 6)
		end
	end
	local spanX = f.Length / 2 + 40
	local spanZ = outerZ + 40
	row("Z", 1, center.X - spanX, center.X + spanX, outerZ + 22)
	row("Z", -1, center.X - spanX, center.X + spanX, outerZ + 22)
	row("X", 1, center.Z - spanZ, center.Z + spanZ, halfL + f.GoalDepth + 26)
	row("X", -1, center.Z - spanZ, center.Z + spanZ, halfL + f.GoalDepth + 26)

	-- Lampadaires
	local count = math.floor(f.Length / 30)
	for _, zSide in { 1, -1 } do
		for i = 0, count do
			local x = center.X - f.Length / 2 + i * (f.Length / count)
			local z = center.Z + zSide * (outerZ + 4)
			decor({
				Name = "LampPost",
				Size = Vector3.new(0.5, 16, 0.5),
				Position = Vector3.new(x, center.Y + 8, z),
				Color = Color3.fromRGB(50, 52, 58),
				Material = Enum.Material.Metal,
				Parent = city,
			})
			decor({
				Name = "LampHead",
				Size = Vector3.new(1.6, 0.6, 1.6),
				Position = Vector3.new(x, center.Y + 16.2, z),
				Color = Color3.fromRGB(255, 220, 150),
				Material = Enum.Material.Neon,
				Parent = city,
			})
			light(city, CFrame.new(x, center.Y + 15.5, z), "PointLight", {
				Range = 38,
				Brightness = 1.6,
				Color = Color3.fromRGB(255, 214, 150),
				Shadows = false,
			})
		end
	end
end

---------------------------------------------------------------- Projecteurs

local function buildFloodlights(model, center, cornerDistanceX, cornerDistanceZ, towerHeight)
	local rig = folder(model, "Floodlights")

	-- Pylônes aux coins (visuels) avec panneau lumineux tourné vers le centre
	for _, sx in { 1, -1 } do
		for _, sz in { 1, -1 } do
			local base = Vector3.new(center.X + sx * cornerDistanceX, center.Y, center.Z + sz * cornerDistanceZ)
			decor({
				Name = "Tower",
				Size = Vector3.new(1.6, towerHeight, 1.6),
				Position = base + Vector3.new(0, towerHeight / 2, 0),
				Color = Color3.fromRGB(70, 74, 84),
				Material = Enum.Material.Metal,
				Parent = rig,
			})
			local headPosition = base + Vector3.new(0, towerHeight + 3, 0)
			local head = decor({
				Name = "FloodlightHead",
				Size = Vector3.new(12, 7, 1),
				CFrame = CFrame.lookAt(headPosition, center),
				Color = Color3.fromRGB(255, 250, 235),
				Material = Enum.Material.Neon,
				Parent = rig,
			})
			CollectionService:AddTag(head, "URFFloodlightHead")
		end
	end
end

-- Lumières réelles en grille au-dessus du terrain, orientées vers le sol
local function buildPitchLights(rig, center)
	local f = Config.Field
	local height = 40
	local columns, rows = 4, 3
	for i = 1, columns do
		for j = 1, rows do
			local x = center.X - f.Length / 2 + (i - 0.5) * (f.Length / columns)
			local z = center.Z - f.Width / 2 + (j - 0.5) * (f.Width / rows)
			local position = Vector3.new(x, center.Y + height, z)
			light(rig, pointDown(position), "SpotLight", {
				Face = Enum.NormalId.Front,
				Angle = 120,
				Range = 60,
				Brightness = 2.4,
				Color = Color3.fromRGB(255, 250, 240),
				Shadows = false,
			})
		end
	end
end

---------------------------------------------------------------- Écrans géants

-- L'écran est sur la face avant (-Z) de cframe
local function buildScreen(model, cframe, size)
	local screen = decor({
		Name = "Scoreboard",
		Size = size,
		CFrame = cframe,
		Color = Color3.fromRGB(12, 14, 20),
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	CollectionService:AddTag(screen, "URFScoreboard")
	local gui = Instance.new("SurfaceGui")
	gui.Name = "ScoreboardGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.LightInfluence = 0
	gui.Brightness = 2
	gui.Parent = screen

	local function label(name, position, size, text, color)
		local l = Instance.new("TextLabel")
		l.Name = name
		l.Position = position
		l.Size = size
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBlack
		l.TextScaled = true
		l.TextColor3 = color or WHITE
		l.Text = text
		l.Parent = gui
		return l
	end
	label("Info", UDim2.fromScale(0.05, 0.04), UDim2.fromScale(0.9, 0.16), "", Color3.fromRGB(170, 180, 200))
	label(
		"HomeName",
		UDim2.fromScale(0.03, 0.26),
		UDim2.fromScale(0.3, 0.2),
		Config.Teams.Home.Name,
		Config.Teams.Home.Color
	)
	label("Score", UDim2.fromScale(0.34, 0.2), UDim2.fromScale(0.32, 0.36), "0 - 0")
	label(
		"AwayName",
		UDim2.fromScale(0.67, 0.26),
		UDim2.fromScale(0.3, 0.2),
		Config.Teams.Away.Name,
		Config.Teams.Away.Color
	)
	label("Clock", UDim2.fromScale(0.3, 0.6), UDim2.fromScale(0.4, 0.22), "0:00", Color3.fromRGB(255, 210, 80))
	label("Flash", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), "", WHITE)
	return screen
end

local function buildFloodlightHead(model, cframe, size)
	local head = decor({
		Name = "FloodlightHead",
		Size = size,
		CFrame = cframe,
		Color = Color3.fromRGB(255, 250, 235),
		Material = Enum.Material.Neon,
		Parent = model,
	})
	CollectionService:AddTag(head, "URFFloodlightHead")
end

---------------------------------------------------------------- Entrée

function StadiumDecor.build(model, center, stadium)
	local f, halfL, _, outerZ = dims()
	if stadium.style == "Architect" then
		if stadium.architect ~= "Skyline" then
			buildBoards(model, center, stadium.accent or DEFAULT_ACCENT)
		end
		StadiumArchitect.build(model, center, stadium, { scoreboard = buildScreen, floodlight = buildFloodlightHead })
		buildPitchLights(folder(model, "Floodlights"), center)
	elseif stadium.style == "Urban" then
		buildUrban(model, center)
	else
		buildBoards(model, center, stadium.accent or DEFAULT_ACCENT)
		local standOffset, endOffset, topY = buildBowl(model, center, stadium)
		if stadium.floodlights then
			buildFloodlights(
				model,
				center,
				endOffset + stadium.tiers * 4 + 4,
				standOffset + stadium.tiers * 4 + 4,
				topY - center.Y + 34
			)
			buildPitchLights(folder(model, "PitchLights"), center)
		end
		if stadium.scoreboard then
			local x = endOffset + stadium.tiers * 4 + 3
			local height = topY + 10
			for side = -1, 1, 2 do
				local position = Vector3.new(center.X + side * x, height, center.Z)
				local target = Vector3.new(center.X, height, center.Z)
				buildScreen(model, CFrame.lookAt(position, target), Vector3.new(36, 15, 2))
			end
		end
	end
	-- Lumières de terrain discrètes en urbain (en plus des lampadaires)
	if stadium.style == "Urban" then
		local rig = folder(model, "PitchLights")
		for i = 1, 3 do
			for j = 1, 2 do
				local x = center.X - f.Length / 2 + (i - 0.5) * (f.Length / 3)
				local z = center.Z - outerZ + (j - 0.5) * (2 * outerZ / 2)
				local position = Vector3.new(x, center.Y + 38, z)
				light(rig, pointDown(position), "SpotLight", {
					Face = Enum.NormalId.Front,
					Angle = 120,
					Range = 60,
					Brightness = 1.4,
					Color = Color3.fromRGB(255, 225, 180),
					Shadows = false,
				})
			end
		end
	end
	return { halfLength = halfL }
end

return StadiumDecor
