--[[
	BallFX (LocalScript) — StarterPlayer/StarterPlayerScripts/BallFX
	Le ballon que l'on VOIT (100 % visuel, aucun effet sur les règles : le vrai ballon reste celui du serveur) :
	  - ballon de foot à taches noires, qui roule vraiment et s'écrase un peu à chaque rebond (herbe, son)
	  - ballon VERROUILLÉ au pied du porteur, sans retard dû au réseau
	  - ombre au sol, anneau jaune sous le joueur qui a le ballon
	  - traînée sur les frappes ; aperçu de trajectoire pendant que l'on charge un tir
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Actors = require(Modules:WaitForChild("Actors"))
local Config = require(Modules:WaitForChild("Config"))
local MatchCamera = require(Modules:WaitForChild("MatchCamera"))
local SkillDefinitions = require(Modules:WaitForChild("SkillDefinitions"))
local SlowShot = require(Modules:WaitForChild("SlowShot"))
local SoundKit = require(Modules:WaitForChild("SoundKit"))

local player = Players.LocalPlayer
local football = workspace:WaitForChild("Football")
local ball = football:WaitForChild("Ball")
local RADIUS = Config.Ball.Diameter / 2
local YELLOW = Color3.fromRGB(255, 225, 77)
local WHITE = Color3.fromRGB(255, 255, 255)

local holder = Instance.new("Folder")
holder.Name = "URF_BallVisual"
holder.Parent = workspace.CurrentCamera -- objets locaux, jamais répliqués

local function make(name, size, color, shape, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.CastShadow = false
	part.Parent = holder
	return part
end

---------------------------------------------------------------- Ballon visible

local visual = Instance.new("Model")
visual.Name = "Ball"
visual.Parent = holder
local sphere = make("Sphere", Vector3.one * Config.Ball.Diameter, Color3.fromRGB(248, 248, 246))
sphere.CastShadow = true
sphere.Parent = visual
local mesh = Instance.new("SpecialMesh")
mesh.MeshType = Enum.MeshType.Sphere
mesh.Parent = sphere

-- 12 taches noires, aux sommets d'un icosaèdre (comme un ballon classique)
local patches = {}
local PHI = (1 + math.sqrt(5)) / 2
for _, a in { -1, 1 } do
	for _, b in { -PHI, PHI } do
		for _, v in { Vector3.new(0, a, b), Vector3.new(a, b, 0), Vector3.new(b, 0, a) } do
			local patch = make("Patch", Vector3.new(0.24, 0.95, 0.95), Color3.fromRGB(24, 24, 28), Enum.PartType.Block)
			-- Pastille bombée, presque au ras du ballon : nette aussi en gros plan
			local dome = Instance.new("SpecialMesh")
			dome.MeshType = Enum.MeshType.Sphere
			dome.Parent = patch
			patch.Parent = visual
			table.insert(patches, { part = patch, normal = v.Unit })
		end
	end
end
local outline = Instance.new("Highlight")
outline.FillTransparency = 1
outline.OutlineColor = Color3.fromRGB(20, 20, 20)
outline.OutlineTransparency = 0.35
outline.DepthMode = Enum.HighlightDepthMode.Occluded
outline.Parent = visual

-- Sur la neige, ballon orange : un ballon blanc y disparaîtrait
local matchState = ReplicatedStorage:WaitForChild("MatchState")
local function colorBall()
	sphere.Color = matchState:GetAttribute("Weather") == "Snow" and Color3.fromRGB(255, 125, 20)
		or Color3.fromRGB(248, 248, 246)
end
matchState:GetAttributeChangedSignal("Weather"):Connect(colorBall)
colorBall()

local rotation = CFrame.new()
local shown = ball.Position
local correction = Vector3.zero
local squash = 0
local lastOwner = nil
local stride = 0

local function drawBall()
	local scale = Vector3.new(1 + squash * 0.5, 1 - squash, 1 + squash * 0.5)
	local centre = shown - Vector3.new(0, RADIUS * squash * 0.8, 0)
	mesh.Scale = scale
	sphere.CFrame = CFrame.new(centre)
	for _, info in patches do
		local normal = rotation:VectorToWorldSpace(info.normal)
		local point = centre + normal * scale * (RADIUS - 0.095)
		-- L'axe d'un cylindre est X : on le dirige vers l'extérieur
		info.part.CFrame = CFrame.lookAt(point, point + normal) * CFrame.Angles(0, math.pi / 2, 0)
	end
end

-- Le vrai ballon est caché chez ce joueur seulement
local function hideReal()
	ball.LocalTransparencyModifier = 1
	local realOutline = ball:FindFirstChildOfClass("Highlight")
	if realOutline then
		realOutline.Enabled = false
	end
end

local function ownerRoot()
	local id = ball:GetAttribute("OwnerId")
	local owner = id and Actors.byUserId(id)
	local character = owner and owner.Character
	return character and character:FindFirstChild("HumanoidRootPart"), id
end

local function footPosition(root, dt)
	local velocity = root.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	stride += dt * (3 + speed * 0.35)
	local look = root.CFrame.LookVector
	local forward = Vector3.new(look.X, 0, look.Z)
	forward = forward.Magnitude > 0.05 and forward.Unit or Vector3.zAxis
	local push = speed > 3 and math.abs(math.sin(stride)) * (0.25 + speed * 0.02) or 0
	local point = root.Position + forward * (1.75 + push) + Vector3.new(-forward.Z, 0, forward.X) * 0.35
	return Vector3.new(point.X, ball.Position.Y, point.Z)
end

---------------------------------------------------------------- Ombre, anneau, traînée, herbe

local FLAT = CFrame.Angles(0, 0, math.pi / 2)
local marker = make("Shadow", Vector3.new(0.05, 2, 2), Color3.fromRGB(10, 10, 10), Enum.PartType.Cylinder)
local ring = make("OwnerRing", Vector3.new(0.05, 5, 5), YELLOW, Enum.PartType.Cylinder, Enum.Material.Neon)
ring.Transparency = 1

local trailHolder = make("Trail", Vector3.one * 0.2, WHITE)
trailHolder.Transparency = 1
local function attachment(y)
	local a = Instance.new("Attachment")
	a.Position = Vector3.new(0, y, 0)
	a.Parent = trailHolder
	return a
end
local trail = Instance.new("Trail")
trail.Attachment0, trail.Attachment1 = attachment(0.8), attachment(-0.8)
trail.Lifetime = 0.35
trail.MinLength = 0.1
trail.FaceCamera = true
trail.LightEmission = 0.7
trail.Color = ColorSequence.new(WHITE, Color3.fromRGB(150, 200, 255))
trail.Transparency = NumberSequence.new(0.25, 1)
trail.WidthScale = NumberSequence.new(1, 0)
trail.Enabled = false
trail.Parent = trailHolder

local grass = Instance.new("ParticleEmitter")
grass.Rate = 0
grass.Lifetime = NumberRange.new(0.3, 0.6)
grass.Speed = NumberRange.new(5, 12)
grass.SpreadAngle = Vector2.new(65, 65)
grass.Size = NumberSequence.new(0.28, 0.1)
grass.Color = ColorSequence.new(Color3.fromRGB(96, 160, 70), Color3.fromRGB(150, 120, 80))
grass.Acceleration = Vector3.new(0, -40, 0)
grass.EmissionDirection = Enum.NormalId.Right -- le haut d'un cylindre couché
grass.Parent = marker

local bounceSound = SoundKit.create("Bounce", sphere)

---------------------------------------------------------------- Aperçu de trajectoire

local DOTS, STEP = 30, 0.045
local dots = {}
for i = 1, DOTS do
	dots[i] = make("Dot", Vector3.one * (0.55 - i * 0.009), WHITE, Enum.PartType.Ball, Enum.Material.Neon)
	dots[i].Transparency = 1
end
local previewShown = false

local function hidePreview()
	if previewShown then
		previewShown = false
		for _, dot in dots do
			dot.Transparency = 1
		end
	end
end

local function drawPreview()
	local charge = player:GetAttribute("ShotCharge") or 0
	if charge <= 0 or not MatchCamera.hasBall() then
		return hidePreview()
	end
	previewShown = true
	local aim, spin = MatchCamera.preview(charge)
	local direction = Vector3.new(aim.X, 0, aim.Z)
	if direction.Magnitude < 0.05 then
		return hidePreview()
	end
	local velocity, acceleration =
		SkillDefinitions.computeShot(Config.Kick.Shot, direction.Unit, charge, SkillDefinitions.shotLevel(aim.Y), spin)
	local gravity = Vector3.new(0, -workspace.Gravity * Config.Ball.GravityScale, 0)
	local floor = Config.Field.Center.Y + RADIUS
	local limitX = Config.Field.Length / 2 + Config.Field.GoalDepth
	local point, time, finished = shown, 0, false
	local color = math.abs(spin) >= SkillDefinitions.Curve.DeadZone and YELLOW or WHITE
	for i, dot in dots do
		for _ = 1, 3 do
			local h = STEP / 3
			time += h
			if acceleration and time < SkillDefinitions.Curve.ReturnTime * 1.3 then
				velocity += acceleration * h
			end
			velocity += gravity * h
			point += velocity * h
			if point.Y < floor then
				point = Vector3.new(point.X, floor, point.Z)
				velocity = Vector3.new(velocity.X, math.abs(velocity.Y) * Config.Ball.Elasticity, velocity.Z)
			end
		end
		finished = finished or math.abs(point.X - Config.Field.Center.X) > limitX
		dot.Position = point
		dot.Color = color
		dot.Transparency = finished and 1 or 0.1 + i / DOTS * 0.6
	end
end

---------------------------------------------------------------- Boucle

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local previousY = 0

RunService.RenderStepped:Connect(function(dt)
	if not ball.Parent then
		return
	end
	hideReal()
	local root, ownerId = ownerRoot()
	local slow = SlowShot.ballPosition() -- dernier tir au ralenti
	local target = slow or root and footPosition(root, dt) or ball.Position
	if ownerId ~= lastOwner then
		-- Changement de porteur ou frappe : le ballon glisse vers sa nouvelle position, sans saut
		correction = shown - target
		if correction.Magnitude > 12 then
			correction = Vector3.zero
		end
		lastOwner = ownerId
	end
	correction *= math.exp(-16 * dt)
	local previous = shown
	shown = target + correction

	-- Roulement selon le déplacement réel
	local move = shown - previous
	local axis = Vector3.yAxis:Cross(Vector3.new(move.X, 0, move.Z))
	if axis.Magnitude > 1e-3 and axis.Magnitude < 15 then
		rotation = CFrame.fromAxisAngle(axis.Unit, axis.Magnitude / RADIUS) * rotation
	end

	-- Sol sous le ballon
	local exclude = { football, workspace.CurrentCamera, workspace:FindFirstChild("Referees") }
	for _, other in Actors.getAll() do
		if other.Character then
			table.insert(exclude, other.Character)
		end
	end
	rayParams.FilterDescendantsInstances = exclude
	local ground = workspace:Raycast(shown, Vector3.new(0, -80, 0), rayParams)
	if ground then
		local height = shown.Y - ground.Position.Y - RADIUS
		local size = math.clamp(2.4 - height * 0.04, 1.1, 2.4)
		marker.Size = Vector3.new(0.05, size, size)
		marker.CFrame = CFrame.new(ground.Position + Vector3.new(0, 0.05, 0)) * FLAT
		marker.Transparency = math.clamp(0.4 + height * 0.02, 0.4, 0.75)
		-- Rebond : la vitesse verticale s'inverse près du sol
		local vy = ball.AssemblyLinearVelocity.Y
		if not root and previousY < -9 and vy > previousY + 8 and height < 2.5 then
			local force = math.clamp(-previousY / 70, 0.1, 1)
			squash = math.max(squash, 0.08 + force * 0.26)
			grass:Emit(math.floor(4 + force * 14))
			if bounceSound then
				bounceSound.Volume = 0.2 + force * 0.8
				bounceSound.PlaybackSpeed = 0.95 + math.random() * 0.12
				bounceSound:Play()
			end
		end
		previousY = vy
	else
		marker.Transparency = 1
	end
	squash *= math.exp(-13 * dt)
	drawBall()

	-- Anneau sous le porteur
	if root then
		ring.CFrame = CFrame.new(root.Position.X, Config.Field.Center.Y + 0.06, root.Position.Z) * FLAT
		ring.Transparency = 0.6
	else
		ring.Transparency = 1
	end

	trailHolder.CFrame = CFrame.new(shown)
	trail.Enabled = not root and ball.AssemblyLinearVelocity.Magnitude > 50
	drawPreview()
end)

-- Couleurs de la traînée choisies par le dernier tireur (cosmétique débloqué par niveau)
local DEFAULT_COLORS = trail.Color
local function refreshTrailColors()
	local colors = ball:GetAttribute("TrailColors")
	trail.Color = typeof(colors) == "ColorSequence" and colors or DEFAULT_COLORS
end
ball:GetAttributeChangedSignal("TrailColors"):Connect(refreshTrailColors)
refreshTrailColors()
