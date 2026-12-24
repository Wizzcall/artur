--[[
	LockerRoom (ModuleScript, côté client) — ReplicatedStorage/Modules/LockerRoom
	Le vestiaire en 3D du menu principal : le joueur en tenue devant les casiers, caméra posée, éclairage de néons.
	Construit uniquement chez le joueur, loin du stade ; détruit dès qu'il entre sur le terrain.
	LockerRoom.start() / LockerRoom.stop()
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local AppearanceBuilder = require(Modules:WaitForChild("AppearanceBuilder"))
local BodyMotion = require(Modules:WaitForChild("BodyMotion"))
local BodyRig = require(Modules:WaitForChild("BodyRig"))
local Config = require(Modules:WaitForChild("Config"))
local CustomizationDefinitions = require(Modules:WaitForChild("CustomizationDefinitions"))
local PlayerCard = require(Modules:WaitForChild("PlayerCard"))
local NationData = require(Modules:WaitForChild("NationData"))
local Poses = require(Modules:WaitForChild("Poses"))
local UIKit = require(Modules:WaitForChild("UIKit"))

local LockerRoom = {}

local player = Players.LocalPlayer
local room = nil -- Model
local avatar = nil -- { model, joints }
local standee = nil -- { part, edge, card } : la carte du joueur, en volume, à côté de lui
local connections = {}
local startedAt = 0
local builtLook = nil

-- Repère du vestiaire : le joueur est à l'origine et regarde vers -Z (la caméra)
local function origin()
	return CFrame.new(Config.Field.Center + Vector3.new(0, -160, -420))
end

local WALL = Color3.fromRGB(222, 226, 230)
local TILE = Color3.fromRGB(74, 82, 92)
local WOOD = Color3.fromRGB(150, 104, 62)
local FRAME = Color3.fromRGB(38, 44, 54)
local LIGHT = Color3.fromRGB(255, 246, 226)

local function block(size, cframe, color, material, props)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	for key, value in props or {} do
		part[key] = value
	end
	part.CFrame = origin() * cframe
	part.Parent = room
	return part
end

-- Un maillot pendu dans un casier : buste, deux manches, numéro
local function hangingShirt(x, kit, number)
	local shirt, trim = NationData.toColor3(kit.shirt), NationData.toColor3(kit.trim or kit.shirt)
	local fabric = Enum.Material.Fabric
	block(Vector3.new(1.5, 2, 0.24), CFrame.new(x, 5.1, 6.4), shirt, fabric)
	for side = -1, 1, 2 do
		block(
			Vector3.new(0.5, 1, 0.22),
			CFrame.new(x + side * 0.9, 5.65, 6.4) * CFrame.Angles(0, 0, side * 0.42),
			shirt,
			fabric
		)
		block(
			Vector3.new(0.52, 0.12, 0.24),
			CFrame.new(x + side * 1.1, 5.2, 6.4) * CFrame.Angles(0, 0, side * 0.42),
			trim,
			fabric
		)
	end
	block(Vector3.new(0.5, 0.12, 0.26), CFrame.new(x, 6.1, 6.4), trim, fabric)
	local back = block(Vector3.new(1.2, 1.2, 0.02), CFrame.new(x, 5.2, 6.27), shirt, fabric, { Transparency = 1 })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.LightInfluence = 1
	gui.Parent = back
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.Text = tostring(number)
	label.TextScaled = true
	label.TextColor3 = trim
	label.Parent = gui
end

local function build(kit)
	room = Instance.new("Model")
	room.Name = "URF_LockerRoom"
	local tiles, plaster, wood, metal =
		Enum.Material.Slate, Enum.Material.SmoothPlastic, Enum.Material.WoodPlanks, Enum.Material.Metal
	local shirt = NationData.toColor3(kit.shirt)

	-- Murs, sol, plafond : pièce fermée, on ne voit rien du dehors
	block(Vector3.new(44, 1, 40), CFrame.new(0, -0.5, -6), TILE, tiles)
	block(Vector3.new(44, 1, 40), CFrame.new(0, 11.5, -6), WALL, plaster)
	block(Vector3.new(44, 12, 1), CFrame.new(0, 6, 8.5), WALL, plaster)
	block(Vector3.new(44, 12, 1), CFrame.new(0, 6, -26), WALL, plaster)
	for side = -1, 1, 2 do
		block(Vector3.new(1, 12, 40), CFrame.new(side * 21.5, 6, -6), WALL, plaster)
		block(Vector3.new(0.1, 1, 34), CFrame.new(side * 20.95, 4, -8), shirt, plaster)
	end
	block(Vector3.new(44, 1, 0.1), CFrame.new(0, 9.6, 7.95), shirt, plaster)

	-- Casiers ouverts, bancs et maillots
	for index = -3, 3 do
		local x = index * 5 + 1
		block(Vector3.new(0.3, 8.4, 2.4), CFrame.new(x - 2.5, 4.2, 6.8), WOOD, wood)
		block(Vector3.new(5, 0.3, 2.4), CFrame.new(x, 8.4, 6.8), WOOD, wood)
		block(Vector3.new(4.7, 0.2, 2.2), CFrame.new(x, 7.1, 6.8), WOOD, wood)
		block(Vector3.new(4.7, 7.8, 0.2), CFrame.new(x, 4.4, 7.8), FRAME, plaster)
		block(Vector3.new(4.4, 0.1, 0.1), CFrame.new(x, 6.3, 6.6), FRAME, metal)
		hangingShirt(x, kit, ({ 1, 4, 6, 10, 8, 7, 9 })[index + 4])
		block(Vector3.new(4.7, 0.35, 2.6), CFrame.new(x, 1.9, 5.6), WOOD, wood)
		block(Vector3.new(0.3, 1.7, 2.2), CFrame.new(x - 2.2, 0.85, 5.6), FRAME, metal)
		-- Chaussures posées sous le banc, une paire sur deux
		if index % 2 == 0 then
			for foot = -1, 1, 2 do
				block(Vector3.new(0.45, 0.4, 1.1), CFrame.new(x + foot * 0.35, 0.2, 5.2), index == 0 and shirt or FRAME)
			end
		end
	end
	block(Vector3.new(0.3, 8.4, 2.4), CFrame.new(18.5, 4.2, 6.8), WOOD, wood)

	-- Ballons rangés dans un coin
	for _, spot in { { -5.4, 0.75, 1.5 }, { -7.2, 0.75, 2.2 }, { -6.2, 0.75, 3.4 } } do
		block(
			Vector3.new(1.5, 1.5, 1.5),
			CFrame.new(spot[1], spot[2], spot[3]),
			Color3.new(0.95, 0.95, 0.95),
			plaster,
			{
				Shape = Enum.PartType.Ball,
			}
		)
	end

	-- Néons du plafond
	for index = -1, 1 do
		local tube = block(Vector3.new(10, 0.2, 0.8), CFrame.new(index * 13, 10.9, 0), LIGHT, Enum.Material.Neon)
		local light = Instance.new("SurfaceLight")
		light.Face = Enum.NormalId.Bottom
		light.Angle = 150
		light.Range = 26
		light.Brightness = 1.6
		light.Color = LIGHT
		light.Shadows = index == 0
		light.Parent = tube
	end
	-- Lumière de face douce, pour lire le visage
	local fill = block(Vector3.new(0.2, 0.2, 0.2), CFrame.new(4, 7, -11), LIGHT, plaster, { Transparency = 1 })
	local soft = Instance.new("PointLight")
	soft.Range = 24
	soft.Brightness = 0.9
	soft.Color = Color3.fromRGB(214, 228, 255)
	soft.Parent = fill
	room.Parent = workspace
end

---------------------------------------------------------------- La carte du joueur, en volume

local CARD_WIDTH = 2.7
local CARD_PLACE = CFrame.new(-3.35, 3.35, -0.9)

local function buildStandee()
	local height = CARD_WIDTH * PlayerCard.Ratio
	local part =
		block(Vector3.new(CARD_WIDTH, height, 0.14), CARD_PLACE, UIKit.Colors.Dark, nil, { Name = "PlayerCard" })
	local edge = block(
		Vector3.new(CARD_WIDTH + 0.12, height + 0.12, 0.08),
		CARD_PLACE,
		UIKit.Colors.Accent,
		Enum.Material.Neon,
		{ Name = "PlayerCardEdge" }
	)
	local gui = UIKit.create("SurfaceGui", {
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 130,
		LightInfluence = 0,
		Parent = part,
	})
	standee = { part = part, edge = edge, card = PlayerCard.create({ Size = UDim2.fromScale(1, 1), Parent = gui }) }
end

local function refreshStandee()
	local data = PlayerCard.ownData()
	standee.card.update(data)
	standee.edge.Color = PlayerCard.accent(data.card.overall)
end

---------------------------------------------------------------- Le joueur

local function currentKit()
	local profile = UIKit.getProfile()
	local appearance = CustomizationDefinitions.migrateAppearance(
		profile and profile.Appearance or CustomizationDefinitions.DefaultAppearance
	)
	return appearance, NationData.resolveKit(appearance, { seed = player.UserId })
end

local function removeAvatar()
	if avatar then
		avatar.model:Destroy()
		avatar = nil
	end
end

local function placeAvatar()
	removeAvatar()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local source = character and character:FindFirstChild("HumanoidRootPart")
	if not room or not humanoid or not source then
		return
	end
	character.Archivable = true
	local model = character:Clone()
	if not model then
		return
	end
	for _, item in model:GetDescendants() do
		if
			item:IsA("LuaSourceContainer")
			or item:IsA("BillboardGui")
			or item:IsA("Highlight")
			or item:IsA("Animator")
			or item:IsA("ForceField")
		then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
		end
	end
	model.Name = "Avatar"
	local cloneHumanoid = model:FindFirstChildOfClass("Humanoid")
	cloneHumanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local rootPart = model:FindFirstChild("HumanoidRootPart")
	rootPart.Anchored = true
	model:PivotTo(origin() * CFrame.new(0, humanoid.HipHeight + source.Size.Y / 2, 0) * CFrame.Angles(0, 0.18, 0))
	model.Parent = room
	local appearance, outfit = currentKit()
	AppearanceBuilder.apply(model, appearance, NationData.toColor3(outfit.kit.shirt), player.DisplayName, outfit)
	local joints = {}
	for _, jointName in BodyMotion.JointNames do
		local part = model:FindFirstChild(BodyRig.Joints[jointName].part)
		local joint = part and part:FindFirstChild(jointName)
		if joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
			joints[jointName] = joint
		end
	end
	avatar = { model = model, joints = joints }
	standee.card.showOwn()
end

-- La tenue, sous une forme comparable : on ne reconstruit que si elle a changé
local function lookKey()
	local appearance = currentKit()
	local list = {}
	for key, value in appearance do
		table.insert(list, key .. "=" .. tostring(value))
	end
	table.sort(list)
	return table.concat(list, ",")
end

local function rebuild()
	if standee then
		standee.card.destroy()
		standee = nil
	end
	if room then
		room:Destroy()
		room, avatar = nil, nil
	end
	builtLook = lookKey()
	local _, outfit = currentKit()
	build(outfit.kit)
	buildStandee()
	refreshStandee()
	placeAvatar()
end

-- Une seule inscription : ces rappels durent autant que le jeu
UIKit.onProfile(function()
	if room and lookKey() ~= builtLook then
		rebuild()
	elseif room and standee then
		refreshStandee()
	end
end)

function LockerRoom.start()
	if room then
		return
	end
	startedAt = os.clock()
	rebuild()
	table.insert(
		connections,
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("HumanoidRootPart", 10)
			task.wait(0.3)
			if room and player.Character == character then
				placeAvatar()
			end
		end)
	)
	table.insert(
		connections,
		RunService.Stepped:Connect(function()
			if avatar then
				local time = os.clock() - startedAt
				for jointName, movement in BodyMotion.standing(time, Poses.get("Vestiaire", time)) do
					local joint = avatar.joints[jointName]
					if joint then
						joint.Transform = movement
					end
				end
			end
		end)
	)
	table.insert(
		connections,
		RunService.RenderStepped:Connect(function()
			-- Le joueur à droite du menu ; la caméra suit très légèrement la souris
			local camera = workspace.CurrentCamera
			local viewport = camera.ViewportSize
			local mouse = UserInputService:GetMouseLocation()
			local dx = math.clamp(mouse.X / math.max(viewport.X, 1) - 0.5, -0.5, 0.5)
			local dy = math.clamp(mouse.Y / math.max(viewport.Y, 1) - 0.5, -0.5, 0.5)
			local breathe = math.sin((os.clock() - startedAt) * 0.4) * 0.08
			-- La carte flotte et pivote doucement
			if standee then
				local time = os.clock() - startedAt
				local place = CARD_PLACE
					* CFrame.new(0, math.sin(time * 1.1) * 0.06, 0)
					* CFrame.Angles(0, -0.3 + math.sin(time * 0.8) * 0.22 - dx * 0.4, 0)
				standee.part.CFrame = origin() * place
				standee.edge.CFrame = origin() * place * CFrame.new(0, 0, 0.05)
			end
			camera.CameraType = Enum.CameraType.Scriptable
			camera.FieldOfView = 46
			camera.CFrame = origin()
				* CFrame.lookAt(Vector3.new(1.4 - dx * 0.7, 3.8 - dy * 0.4 + breathe, -9.4), Vector3.new(1.9, 3.1, 0))
		end)
	)
end

function LockerRoom.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	if standee then
		standee.card.destroy()
		standee = nil
	end
	if room then
		room:Destroy()
		room, avatar = nil, nil
		workspace.CurrentCamera.FieldOfView = 70
	end
end

return LockerRoom
