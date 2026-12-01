--[[
	FieldBuilder (ModuleScript) — ServerScriptService/FieldBuilder
	Construit le stade au démarrage du serveur, entièrement par code :
	  Workspace.Stadiums.ClassicStadium  → pelouse rayée, lignes, buts, filets, murs invisibles, panneaux, tribunes
	  Workspace.MatchZones               → zones de but (détection mathématique côté serveur)
	  Workspace.SpawnPoints              → SpawnLocations des deux équipes
	Aucun asset externe : rien à importer à la main.
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Modules.Config)
local ModeDefinitions = require(ReplicatedStorage.Modules.ModeDefinitions)

local FieldBuilder = {}

local WHITE = Color3.fromRGB(245, 245, 245)
local WALL_THICKNESS = 2

local function getFolder(parent, name)
	local folder = parent:FindFirstChild(name)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = parent
	end
	return folder
end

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

local function makeDecor(props)
	props.CanCollide = false
	props.CanQuery = false
	props.CanTouch = false
	props.CastShadow = false
	return makePart(props)
end

-- Ligne au sol entre deux points (x, z)
local function line(parent, groundY, ax, az, bx, bz)
	local a = Vector3.new(ax, groundY + 0.025, az)
	local b = Vector3.new(bx, groundY + 0.025, bz)
	local length = (b - a).Magnitude
	local thickness = Config.Field.LineThickness
	return makeDecor({
		Name = "Line",
		Size = Vector3.new(thickness, 0.05, length + thickness),
		CFrame = CFrame.lookAt((a + b) / 2, b),
		Color = WHITE,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})
end

local function spot(parent, position, diameter)
	return makeDecor({
		Name = "Spot",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.05, diameter, diameter),
		CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2),
		Color = WHITE,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})
end

local function buildPitch(model, center)
	local f = Config.Field
	local halfL, halfW = f.Length / 2, f.Width / 2
	local groundY = center.Y

	-- Bande extérieure (sous les tribunes)
	makePart({
		Name = "Surround",
		Size = Vector3.new(f.Length + 220, 1, f.Width + 220),
		Position = Vector3.new(center.X, groundY - 0.8, center.Z),
		Color = Color3.fromRGB(44, 92, 40),
		Material = Enum.Material.Grass,
		Parent = model,
	})

	-- Pelouse rayée
	local pitch = getFolder(model, "Pitch")
	local stripeLength = f.Length / f.StripeCount
	for i = 0, f.StripeCount - 1 do
		makePart({
			Name = "Stripe" .. i,
			Size = Vector3.new(stripeLength, 1, f.Width + 2 * f.SideMargin),
			Position = Vector3.new(center.X - halfL + (i + 0.5) * stripeLength, groundY - 0.5, center.Z),
			Color = (i % 2 == 0) and f.GrassColorA or f.GrassColorB,
			Material = Enum.Material.Grass,
			Parent = pitch,
		})
	end

	-- Lignes
	local lines = getFolder(model, "Lines")
	local cx, cz = center.X, center.Z
	line(lines, groundY, cx - halfL, cz - halfW, cx + halfL, cz - halfW)
	line(lines, groundY, cx - halfL, cz + halfW, cx + halfL, cz + halfW)
	line(lines, groundY, cx - halfL, cz - halfW, cx - halfL, cz + halfW)
	line(lines, groundY, cx + halfL, cz - halfW, cx + halfL, cz + halfW)
	line(lines, groundY, cx, cz - halfW, cx, cz + halfW)

	local segments = 48
	for i = 0, segments - 1 do
		local a0 = (i / segments) * math.pi * 2
		local a1 = ((i + 1) / segments) * math.pi * 2
		local r = f.CenterCircleRadius
		line(lines, groundY, cx + math.cos(a0) * r, cz + math.sin(a0) * r, cx + math.cos(a1) * r, cz + math.sin(a1) * r)
	end
	spot(lines, Vector3.new(cx, groundY + 0.025, cz), 1.6)

	for _, side in { 1, -1 } do
		local goalX = cx + side * halfL
		-- Surface de réparation
		local paX = goalX - side * f.PenaltyAreaDepth
		local paZ = f.PenaltyAreaWidth / 2
		line(lines, groundY, paX, cz - paZ, paX, cz + paZ)
		line(lines, groundY, goalX, cz - paZ, paX, cz - paZ)
		line(lines, groundY, goalX, cz + paZ, paX, cz + paZ)
		-- Surface de but
		local gaX = goalX - side * f.GoalAreaDepth
		local gaZ = f.GoalAreaWidth / 2
		line(lines, groundY, gaX, cz - gaZ, gaX, cz + gaZ)
		line(lines, groundY, goalX, cz - gaZ, gaX, cz - gaZ)
		line(lines, groundY, goalX, cz + gaZ, gaX, cz + gaZ)
		-- Point de penalty
		spot(lines, Vector3.new(goalX - side * 24, groundY + 0.025, cz), 1.4)
	end
end

local function buildGoal(model, center, side)
	local f = Config.Field
	local halfL = f.Length / 2
	local groundY = center.Y
	local gx = center.X + side * halfL
	local pt, gw, gh, gd = f.PostThickness, f.GoalWidth, f.GoalHeight, f.GoalDepth

	local goal = Instance.new("Model")
	goal.Name = side == 1 and "Goal_PositiveX" or "Goal_NegativeX"
	goal.Parent = model

	local postProps = {
		Color = WHITE,
		Material = Enum.Material.SmoothPlastic,
		Reflectance = 0.08,
		CustomPhysicalProperties = PhysicalProperties.new(2, 0.3, 0.6, 1, 1),
		Parent = goal,
	}
	for _, zSide in { 1, -1 } do
		local p = table.clone(postProps)
		p.Name = "Post"
		p.Size = Vector3.new(pt, gh + pt, pt)
		p.Position = Vector3.new(gx + side * pt / 2, groundY + (gh + pt) / 2, center.Z + zSide * (gw / 2 + pt / 2))
		makePart(p)
	end
	local bar = table.clone(postProps)
	bar.Name = "Crossbar"
	bar.Size = Vector3.new(pt, pt, gw + 2 * pt)
	bar.Position = Vector3.new(gx + side * pt / 2, groundY + gh + pt / 2, center.Z)
	makePart(bar)

	-- Filet : n'amortit pas le ballon (élasticité 0, frottement max)
	local netPhysics = PhysicalProperties.new(0.7, 2, 0, 100, 100)
	local netProps = {
		Color = WHITE,
		Material = Enum.Material.Fabric,
		Transparency = 0.55,
		CastShadow = false,
		CustomPhysicalProperties = netPhysics,
		Parent = goal,
	}
	local back = table.clone(netProps)
	back.Name = "NetBack"
	back.Size = Vector3.new(0.3, gh + pt, gw + 2 * pt)
	back.Position = Vector3.new(gx + side * (gd + 0.15), groundY + (gh + pt) / 2, center.Z)
	makePart(back)
	for _, zSide in { 1, -1 } do
		local s = table.clone(netProps)
		s.Name = "NetSide"
		s.Size = Vector3.new(gd, gh + pt, 0.3)
		s.Position = Vector3.new(gx + side * gd / 2, groundY + (gh + pt) / 2, center.Z + zSide * (gw / 2 + pt + 0.15))
		makePart(s)
	end
	local roof = table.clone(netProps)
	roof.Name = "NetRoof"
	roof.Size = Vector3.new(gd, 0.3, gw + 2 * pt)
	roof.Position = Vector3.new(gx + side * gd / 2, groundY + gh + pt + 0.15, center.Z)
	makePart(roof)

	makePart({
		Name = "GoalFloor",
		Size = Vector3.new(gd + 0.3, 1, gw + 2 * pt + 0.6),
		Position = Vector3.new(gx + side * (gd + 0.3) / 2, groundY - 0.5, center.Z),
		Color = f.GrassColorB,
		Material = Enum.Material.Grass,
		Parent = goal,
	})
end

local function buildWalls(model, center)
	local f = Config.Field
	local halfL, halfW = f.Length / 2, f.Width / 2
	local groundY = center.Y
	local wt, wh = WALL_THICKNESS, f.WallHeight
	local openingHalf = f.GoalWidth / 2 + f.PostThickness
	local walls = getFolder(model, "InvisibleWalls")

	local wallProps = {
		Transparency = 1,
		CastShadow = false,
		CustomPhysicalProperties = PhysicalProperties.new(1, 0.2, 0.45, 1, 1),
		Parent = walls,
	}
	local function wall(name, size, position)
		local p = table.clone(wallProps)
		p.Name = name
		p.Size = size
		p.Position = position
		return makePart(p)
	end

	local outerZ = halfW + f.SideMargin
	-- Murs latéraux
	for _, zSide in { 1, -1 } do
		wall(
			"SideWall",
			Vector3.new(f.Length + 2 * wt, wh, wt),
			Vector3.new(center.X, groundY + wh / 2, center.Z + zSide * (outerZ + wt / 2))
		)
	end
	-- Murs de fond, ouverts au niveau du but
	for _, side in { 1, -1 } do
		local x = center.X + side * (halfL + wt / 2)
		local segLength = outerZ - openingHalf
		for _, zSide in { 1, -1 } do
			wall(
				"EndWall",
				Vector3.new(wt, wh, segLength),
				Vector3.new(x, groundY + wh / 2, center.Z + zSide * (openingHalf + segLength / 2))
			)
		end
		local topBottom = f.GoalHeight + f.PostThickness
		wall(
			"EndWallTop",
			Vector3.new(wt, wh - topBottom, openingHalf * 2),
			Vector3.new(x, groundY + topBottom + (wh - topBottom) / 2, center.Z)
		)
	end
	-- Plafond
	wall(
		"Ceiling",
		Vector3.new(f.Length + 2 * wt, wt, 2 * outerZ + 2 * wt),
		Vector3.new(center.X, groundY + wh + wt / 2, center.Z)
	)
end

local function addBoardText(board, face, text)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 25
	gui.LightInfluence = 0.2
	gui.Parent = board

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = WHITE
	label.Text = text
	label.Parent = gui
end

local function buildBoardsAndStands(model, center)
	local f = Config.Field
	local halfL, halfW = f.Length / 2, f.Width / 2
	local groundY = center.Y
	local outerZ = halfW + f.SideMargin
	local decor = getFolder(model, "Decor")

	-- Panneaux publicitaires le long des touches
	local boardLength = 44
	local count = math.floor(f.Length / boardLength)
	local texts = { Config.GameName, Config.Teams.Home.Name, "URF", Config.Teams.Away.Name }
	for _, zSide in { 1, -1 } do
		for i = 0, count - 1 do
			local x = center.X - (count * boardLength) / 2 + (i + 0.5) * boardLength
			local board = makePart({
				Name = "AdBoard",
				Size = Vector3.new(boardLength - 0.4, 3, 0.6),
				Position = Vector3.new(x, groundY + 1.5, center.Z + zSide * (outerZ + WALL_THICKNESS + 0.3)),
				Color = (i % 2 == 0) and Color3.fromRGB(18, 22, 34) or Color3.fromRGB(28, 34, 52),
				Material = Enum.Material.SmoothPlastic,
				Parent = decor,
			})
			-- Face tournée vers le terrain : Front (-Z) pour le côté +Z, Back (+Z) pour le côté -Z
			addBoardText(board, zSide == 1 and Enum.NormalId.Front or Enum.NormalId.Back, texts[(i % #texts) + 1])
		end
	end

	-- Tribunes en gradins
	local tiers = 6
	local concrete = Color3.fromRGB(70, 74, 84)
	local stands = getFolder(model, "Stands")
	local standOffset = outerZ + WALL_THICKNESS + 6
	for _, zSide in { 1, -1 } do
		for t = 1, tiers do
			local height = t * 3
			local z = center.Z + zSide * (standOffset + (t - 0.5) * 4)
			makePart({
				Name = "Tier",
				Size = Vector3.new(f.Length + 30, height, 4),
				Position = Vector3.new(center.X, groundY - 0.3 + height / 2, z),
				Color = concrete,
				Material = Enum.Material.Concrete,
				Parent = stands,
			})
			for _, half in { -1, 1 } do
				local teamColor = half == -1 and Config.Teams.Home.Color or Config.Teams.Away.Color
				makeDecor({
					Name = "Seats",
					Size = Vector3.new((f.Length + 30) / 2 - 1, 0.6, 2.2),
					Position = Vector3.new(center.X + half * (f.Length + 30) / 4, groundY - 0.3 + height + 0.3, z),
					Color = teamColor:Lerp(Color3.new(0, 0, 0), 0.25 + (t % 2) * 0.1),
					Material = Enum.Material.SmoothPlastic,
					Parent = stands,
				})
			end
		end
	end
	local endOffset = halfL + WALL_THICKNESS + f.GoalDepth + 10
	for _, side in { 1, -1 } do
		for t = 1, tiers do
			local height = t * 3
			makePart({
				Name = "EndTier",
				Size = Vector3.new(4, height, 2 * standOffset),
				Position = Vector3.new(
					center.X + side * (endOffset + (t - 0.5) * 4),
					groundY - 0.3 + height / 2,
					center.Z
				),
				Color = concrete,
				Material = Enum.Material.Concrete,
				Parent = stands,
			})
		end
	end
end

local function buildZones(center)
	local f = Config.Field
	local halfL = f.Length / 2
	local radius = Config.Ball.Diameter / 2
	local zonesFolder = getFolder(workspace, "MatchZones")
	zonesFolder:ClearAllChildren()

	local zones = {}
	for _, side in { 1, -1 } do
		local sizeX = f.GoalDepth + 1 - radius
		local zone = makePart({
			Name = side == 1 and "GoalZone_PositiveX" or "GoalZone_NegativeX",
			Size = Vector3.new(sizeX, f.GoalHeight, f.GoalWidth),
			Position = Vector3.new(
				center.X + side * (halfL + radius + sizeX / 2),
				center.Y + f.GoalHeight / 2,
				center.Z
			),
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Parent = zonesFolder,
		})
		-- Le but +X est attaqué par Home (AttackDirection = 1)
		local scoringTeam = (Config.Teams.Home.AttackDirection == side) and "Home" or "Away"
		zone:SetAttribute("ScoringTeam", scoringTeam)

		local attachment = Instance.new("Attachment")
		attachment.Position = Vector3.new(0, -f.GoalHeight / 2 + 1, 0)
		attachment.Parent = zone

		local confetti = Instance.new("ParticleEmitter")
		confetti.Name = "Confetti"
		confetti.Enabled = false
		confetti.Rate = 0
		confetti.Color = ColorSequence.new(Config.Teams[scoringTeam].Color, WHITE)
		confetti.Size = NumberSequence.new(0.45, 0.2)
		confetti.Lifetime = NumberRange.new(2, 3.2)
		confetti.Speed = NumberRange.new(28, 45)
		confetti.SpreadAngle = Vector2.new(45, 45)
		confetti.Acceleration = Vector3.new(0, -32, 0)
		confetti.Drag = 1.2
		confetti.Rotation = NumberRange.new(0, 360)
		confetti.RotSpeed = NumberRange.new(-200, 200)
		confetti.LightEmission = 0.3
		confetti.EmissionDirection = Enum.NormalId.Top
		confetti.Parent = attachment

		table.insert(zones, { Part = zone, ScoringTeam = scoringTeam, Confetti = confetti })
	end
	return zones
end

local function buildSpawns(center)
	local f = Config.Field
	local spawnsFolder = getFolder(workspace, "SpawnPoints")
	spawnsFolder:ClearAllChildren()

	for teamKey, team in Config.Teams do
		-- Chaque équipe apparaît sur la bande latérale de sa propre moitié
		local ownHalfX = -team.AttackDirection * f.Length / 4
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = teamKey .. "Spawn"
		spawn.Anchored = true
		spawn.CanCollide = false
		spawn.Size = Vector3.new(16, 0.2, f.SideMargin - 1)
		spawn.Position = Vector3.new(center.X + ownHalfX, center.Y + 0.1, center.Z - (f.Width / 2 + f.SideMargin / 2))
		spawn.BrickColor = team.BrickColor
		spawn.Material = Enum.Material.Neon
		spawn.Transparency = 0.4
		spawn.Neutral = false
		spawn.TeamColor = team.BrickColor
		spawn.AllowTeamChangeOnTouch = false
		spawn.Duration = 0
		spawn.Parent = spawnsFolder
	end

	-- Désactive les SpawnLocations du template (ex : Baseplate) pour éviter les apparitions hors terrain
	for _, descendant in workspace:GetDescendants() do
		if descendant:IsA("SpawnLocation") and not descendant:IsDescendantOf(spawnsFolder) and descendant.Enabled then
			descendant.Enabled = false
			warn("[FieldBuilder] SpawnLocation désactivée : " .. descendant:GetFullName())
		end
	end
end

local function setupLighting()
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 3
	Lighting.GlobalShadows = true
	Lighting.OutdoorAmbient = Color3.fromRGB(120, 125, 135)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1

	local function ensure(className)
		local existing = Lighting:FindFirstChildOfClass(className)
		if existing then
			return existing, false
		end
		local instance = Instance.new(className)
		instance.Parent = Lighting
		return instance, true
	end

	local atmosphere, newAtmosphere = ensure("Atmosphere")
	if newAtmosphere then
		atmosphere.Density = 0.28
		atmosphere.Haze = 1.2
		atmosphere.Color = Color3.fromRGB(200, 215, 235)
	end
	local bloom, newBloom = ensure("BloomEffect")
	if newBloom then
		bloom.Intensity = 0.35
		bloom.Size = 24
		bloom.Threshold = 1.6
	end
	local cc, newCC = ensure("ColorCorrectionEffect")
	if newCC then
		cc.Saturation = 0.12
		cc.Contrast = 0.06
	end
	local rays, newRays = ensure("SunRaysEffect")
	if newRays then
		rays.Intensity = 0.04
	end
end

-- sizeName : "Small" | "Medium" | "Large" (ModeDefinitions.FieldSizes). Reconstruit tout le stade.
function FieldBuilder.build(sizeName)
	local size = ModeDefinitions.FieldSizes[sizeName or "Large"] or ModeDefinitions.FieldSizes.Large
	-- Les autres modules serveur lisent Config.Field : ils suivent automatiquement la nouvelle taille
	Config.Field.Length = size.Length
	Config.Field.Width = size.Width
	local center = Config.Field.Center
	local stadiums = getFolder(workspace, "Stadiums")
	local old = stadiums:FindFirstChild("ClassicStadium")
	if old then
		old:Destroy()
	end

	local model = Instance.new("Model")
	model.Name = "ClassicStadium"

	buildPitch(model, center)
	buildGoal(model, center, 1)
	buildGoal(model, center, -1)
	buildWalls(model, center)
	buildBoardsAndStands(model, center)
	model.Parent = stadiums

	local zones = buildZones(center)
	buildSpawns(center)
	setupLighting()

	return {
		Model = model,
		Center = center,
		GroundY = center.Y,
		BallSpawn = Vector3.new(center.X, center.Y + Config.Ball.Diameter / 2 + 0.3, center.Z),
		GoalZones = zones,
		SizeName = sizeName or "Large",
	}
end

return FieldBuilder
