--[[
	MatchFX (LocalScript) — StarterPlayer/StarterPlayerScripts/MatchFX
	Effets spectaculaires et gestes des corps, 100 % visuels, chez chaque joueur :
	  frappe (onde de choc, herbe, flash), but et victoire (feux d'artifice), sprint (mottes d'herbe),
	  dribbles (traînées aux pieds), chocs (éclats), énergie (aura verte), carton géant à l'écran,
	  flashs de photographes et fumigènes en tribune, chants et huées du public
	  + animation de frappe et inclinaison du corps en course et en virage
	La quantité suit PARAMÈTRES → Qualité des effets.
]]

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Actors = require(Modules:WaitForChild("Actors"))
local Config = require(Modules:WaitForChild("Config"))
local MatchCamera = require(Modules:WaitForChild("MatchCamera"))
local Remotes = require(Modules:WaitForChild("Remotes"))
local SoundKit = require(Modules:WaitForChild("SoundKit"))

local player = Players.LocalPlayer
local matchState = ReplicatedStorage:WaitForChild("MatchState")
local ball = workspace:WaitForChild("Football"):WaitForChild("Ball")
local holder = Instance.new("Folder")
holder.Name = "URF_MatchFX"
holder.Parent = workspace.CurrentCamera

local GRASS = ColorSequence.new(Color3.fromRGB(96, 160, 70), Color3.fromRGB(150, 120, 80))
local GREEN = Color3.fromRGB(110, 255, 140)
local WHITE = Color3.new(1, 1, 1)

local function amount(count)
	return math.max(1, math.floor(count * ({ 0.35, 0.75, 1 })[player:GetAttribute("Setting_EffectsQuality") or 2]))
end

local function invisiblePart(position)
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Transparency = 1
	part.Size = Vector3.one * 0.2
	part.Position = position
	part.Parent = holder
	return part
end

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	for key, value in props do
		e[key] = value
	end
	e.Parent = parent
	return e
end

local function burst(position, count, props, life)
	local part = invisiblePart(position)
	emitter(part, props):Emit(amount(count))
	Debris:AddItem(part, life or 2)
	return part
end

---------------------------------------------------------------- Frappe

local function shockwave(position, size, color)
	local ring = invisiblePart(position)
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = color
	ring.Transparency = 0.45
	ring.Size = Vector3.new(0.08, 1, 1)
	ring.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2)
	TweenService:Create(
		ring,
		TweenInfo.new(0.35, Enum.EasingStyle.Quad),
		{ Size = Vector3.new(0.08, size, size), Transparency = 1 }
	):Play()
	Debris:AddItem(ring, 0.5)
end

ball:GetAttributeChangedSignal("Kick"):Connect(function()
	local _, userId, kind, power = string.match(ball:GetAttribute("Kick") or "", "^(%d+);(%-?%d+);(%w+);([%d%.]+)$")
	local kicker = userId and Actors.byUserId(tonumber(userId))
	power = tonumber(power) or 0
	if not kicker then
		return
	end
	local position = ball.Position
	burst(position - Vector3.new(0, 1.1, 0), 6 + power * 16, {
		Color = GRASS,
		Lifetime = NumberRange.new(0.35, 0.8),
		Speed = NumberRange.new(8, 20),
		SpreadAngle = Vector2.new(60, 60),
		Size = NumberSequence.new(0.35, 0.1),
		Acceleration = Vector3.new(0, -45, 0),
	})
	if kind ~= "Pass" and power > 0.6 then
		shockwave(position - Vector3.new(0, 1, 0), 7 + power * 8, WHITE)
		-- Gros frappeur (puissance 80 et plus) : une seconde onde, dorée
		if kicker:GetAttribute("Strong") == true then
			shockwave(position - Vector3.new(0, 0.8, 0), 12 + power * 12, Color3.fromRGB(255, 200, 70))
		end
		local light = Instance.new("PointLight")
		light.Range, light.Brightness = 16, 3
		light.Parent = invisiblePart(position)
		TweenService:Create(light, TweenInfo.new(0.25), { Brightness = 0 }):Play()
		Debris:AddItem(light.Parent, 0.4)
		if kicker == player then
			MatchCamera.shake(power * 0.35)
		end
	end
end)

---------------------------------------------------------------- Feux d'artifice

local function firework(position, color)
	local rocket = invisiblePart(position)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0.3, 0, 0), Vector3.new(-0.3, 0, 0)
	a0.Parent, a1.Parent = rocket, rocket
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Color = ColorSequence.new(color)
	trail.Lifetime, trail.LightEmission, trail.FaceCamera = 0.5, 1, true
	trail.Transparency = NumberSequence.new(0, 1)
	trail.Parent = rocket
	local top = position + Vector3.new(math.random(-14, 14), math.random(55, 85), math.random(-14, 14))
	TweenService:Create(rocket, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = top })
		:Play()
	Debris:AddItem(rocket, 1.6)
	SoundKit.play("Firework", nil, 0.5 + math.random() * 0.5)
	task.delay(0.8, function()
		for _, info in { { color, 70 }, { WHITE, 30 } } do
			local part = burst(top, info[2], {
				Color = ColorSequence.new(info[1]),
				Lifetime = NumberRange.new(0.9, 1.6),
				Speed = NumberRange.new(28, 46),
				SpreadAngle = Vector2.new(180, 180),
				Size = NumberSequence.new(1.1, 0),
				LightEmission = 1,
				Drag = 2,
				Acceleration = Vector3.new(0, -14, 0),
			}, 2.5)
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness = info[1], 60, 4
			light.Parent = part
			TweenService:Create(light, TweenInfo.new(1), { Brightness = 0 }):Play()
		end
	end)
end

local function fireworks(color, count)
	local field = Config.Field
	task.spawn(function()
		for i = 1, amount(count) do
			local side = i % 2 == 0 and 1 or -1
			firework(
				field.Center
					+ Vector3.new(
						(math.random() - 0.5) * field.Length,
						field.WallHeight * 0.6,
						side * (field.Width / 2 + 20)
					),
				i % 3 == 0 and Color3.fromRGB(255, 215, 90) or color
			)
			task.wait(0.22)
		end
	end)
end

---------------------------------------------------------------- Carton à l'écran

local gui = Instance.new("ScreenGui")
gui.Name = "URF_MatchFX"
gui.ResetOnSpawn = false
gui.DisplayOrder = 2
gui.Parent = player:WaitForChild("PlayerGui")

local function showCard(color)
	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Size = UDim2.fromOffset(112, 158)
	card.Position = UDim2.fromScale(0.5, -0.3)
	card.Rotation = -40
	card.BackgroundColor3 = color
	card.BorderSizePixel = 0
	card.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = card
	local shade = Instance.new("UIGradient")
	shade.Color = ColorSequence.new(WHITE, Color3.fromRGB(190, 190, 190))
	shade.Rotation = 60
	shade.Parent = card
	TweenService:Create(
		card,
		TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Position = UDim2.fromScale(0.5, 0.68), Rotation = 8 }
	):Play()
	task.delay(1.9, function()
		TweenService:Create(card, TweenInfo.new(0.35), { Position = UDim2.fromScale(0.5, 1.3), Rotation = 30 }):Play()
		Debris:AddItem(card, 0.5)
	end)
end

Remotes.MatchNotify.OnClientEvent:Connect(function(eventName, payload)
	if typeof(payload) ~= "table" then
		return
	end
	if eventName == "Goal" then
		local team = Config.Teams[payload.team]
		fireworks(team and team.Color or WHITE, 12)
		SoundKit.play("Net")
		MatchCamera.shake(0.6)
	elseif eventName == "Action" and payload.kind == "Save" then
		SoundKit.play("Save")
	elseif eventName == "PenaltySetup" then
		SoundKit.play("Tension")
	elseif eventName == "FullTime" and payload.winner then
		SoundKit.play("CrowdCheer")
		SoundKit.play("Confetti")
		local team = Config.Teams[payload.winner]
		fireworks(team and team.Color or WHITE, 18)
	elseif eventName == "Foul" then
		SoundKit.play("CrowdBoo")
		if payload.card == "Yellow" then
			task.delay(1, showCard, Color3.fromRGB(255, 214, 0))
		elseif payload.card == "Red" then
			task.delay(1, showCard, Color3.fromRGB(214, 20, 30))
		end
	end
end)

---------------------------------------------------------------- Effets portés par les joueurs

local function footTrails(character, color)
	for _, name in { "LeftFoot", "RightFoot" } do
		local foot = character:FindFirstChild(name)
		if foot then
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Position, a1.Position = Vector3.new(0, 0.3, 0), Vector3.new(0, -0.4, 0)
			a0.Parent, a1.Parent = foot, foot
			local trail = Instance.new("Trail")
			trail.Attachment0, trail.Attachment1 = a0, a1
			trail.Color = ColorSequence.new(color, WHITE)
			trail.Lifetime, trail.LightEmission = 0.3, 0.9
			trail.Transparency = NumberSequence.new(0.2, 1)
			trail.Parent = foot
			for _, instance in { a0, a1, trail } do
				Debris:AddItem(instance, 0.8)
			end
		end
	end
end

local function onCharacter(owner, character)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root then
		return
	end
	local feet = Instance.new("Attachment")
	feet.Position = Vector3.new(0, -2.9, 0.6)
	feet.Parent = root
	local turf = emitter(feet, {
		Color = GRASS,
		Lifetime = NumberRange.new(0.25, 0.5),
		Speed = NumberRange.new(5, 11),
		SpreadAngle = Vector2.new(35, 35),
		Size = NumberSequence.new(0.22, 0.08),
		Acceleration = Vector3.new(0, -35, 0),
		EmissionDirection = Enum.NormalId.Top,
	})
	-- Joueur rapide (vitesse 80 et plus) : l'air file derrière lui en sprint
	local wind = {}
	for side = -1, 1, 2 do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(side * 1.1, 0.7, 0.4), Vector3.new(side * 1.1, 0.45, 0.4)
		a0.Parent, a1.Parent = root, root
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Color = ColorSequence.new(WHITE)
		trail.Lifetime, trail.LightEmission = 0.35, 0.6
		trail.Transparency = NumberSequence.new(0.45, 1)
		trail.Enabled = false
		trail.Parent = root
		table.insert(wind, trail)
	end
	local function refreshSprint()
		local sprinting = owner:GetAttribute("Sprinting") == true
		turf.Rate = sprinting and amount(16) or 0
		for _, trail in wind do
			trail.Enabled = sprinting and owner:GetAttribute("Fast") == true
		end
	end
	local connection = owner:GetAttributeChangedSignal("Sprinting"):Connect(refreshSprint)
	refreshSprint()
	character:GetAttributeChangedSignal("Ragdolled"):Connect(function()
		if character:GetAttribute("Ragdolled") == true and root.Parent then
			burst(root.Position, 14, {
				Color = ColorSequence.new(Color3.fromRGB(255, 236, 150), WHITE),
				Lifetime = NumberRange.new(0.3, 0.6),
				Speed = NumberRange.new(14, 26),
				SpreadAngle = Vector2.new(180, 180),
				Size = NumberSequence.new(0.5, 0),
				LightEmission = 0.8,
				Drag = 3,
			})
			if owner == player then
				MatchCamera.shake(0.5)
			end
		end
	end)
	character.Destroying:Once(function()
		connection:Disconnect()
	end)
end

local function onPlayer(owner)
	if typeof(owner) == "Instance" then -- un joueur ordinateur garde toujours le même personnage
		owner.CharacterAdded:Connect(function(character)
			onCharacter(owner, character)
		end)
	end
	if owner.Character then
		task.spawn(onCharacter, owner, owner.Character)
	end
	owner:GetAttributeChangedSignal("SkillMove"):Connect(function()
		if owner.Character and owner:GetAttribute("SkillMove") then
			footTrails(owner.Character, Color3.fromRGB(90, 210, 255))
		end
	end)
	owner:GetAttributeChangedSignal("EnergyDrink"):Connect(function()
		local root = owner.Character and owner.Character:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		shockwave(root.Position - Vector3.new(0, 2.6, 0), 14, GREEN)
		local aura = emitter(root, {
			Color = ColorSequence.new(GREEN, WHITE),
			Lifetime = NumberRange.new(0.5, 0.9),
			Speed = NumberRange.new(5, 10),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(20, 20),
			Size = NumberSequence.new(0.7, 0),
			LightEmission = 1,
			Rate = amount(60),
		})
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = GREEN, 16, 4
		light.Parent = root
		TweenService:Create(light, TweenInfo.new(1.6), { Brightness = 0 }):Play()
		task.delay(1.4, function()
			aura.Enabled = false
		end)
		Debris:AddItem(aura, 2.6)
		Debris:AddItem(light, 1.8)
		if owner == player then
			SoundKit.play("Energy")
		end
	end)
end
Players.PlayerAdded:Connect(onPlayer)
for _, other in Players:GetPlayers() do
	onPlayer(other)
end

Actors.onBot(onPlayer)

---------------------------------------------------------------- Tribunes : flashs, fumigènes, chants

local function randomRow()
	local rows = CollectionService:GetTagged("URFCrowdRow")
	return #rows > 0 and rows[math.random(#rows)] or nil
end

local flashPart = invisiblePart(Vector3.new(0, -100, 0))
local flash = emitter(flashPart, {
	Color = ColorSequence.new(WHITE),
	Lifetime = NumberRange.new(0.12, 0.2),
	Speed = NumberRange.new(0),
	Size = NumberSequence.new(2.4, 0),
	LightEmission = 1,
})
task.spawn(function()
	while true do
		-- Plus de flashs quand le ballon approche d'un but, et pendant une célébration
		local near = math.abs(ball.Position.X - Config.Field.Center.X) / (Config.Field.Length / 2)
		local busy = matchState:GetAttribute("State") == "Goal"
		local row = randomRow()
		if row and row:IsA("BasePart") then
			local size = row.Size
			local along = size.X > size.Z and Vector3.new((math.random() - 0.5) * size.X, 3, 0)
				or Vector3.new(0, 3, (math.random() - 0.5) * size.Z)
			flashPart.Position = row.CFrame:PointToWorldSpace(along)
			flash:Emit(1)
		end
		task.wait(busy and 0.05 or near > 0.65 and 0.18 or 0.7)
	end
end)

-- Fumigènes aux couleurs des deux camps au coup d'envoi et sur un but
local function smoke(teamKey, seconds)
	local team, field = Config.Teams[teamKey], Config.Field
	local x = -team.AttackDirection * (field.Length / 2 + 16)
	for _, z in { -0.3, 0.3 } do
		local part = invisiblePart(field.Center + Vector3.new(x, 8, z * field.Width))
		local e = emitter(part, {
			Texture = "rbxasset://textures/particles/smoke_main.dds",
			Color = ColorSequence.new(team.Color),
			Lifetime = NumberRange.new(3, 5),
			Speed = NumberRange.new(4, 8),
			SpreadAngle = Vector2.new(30, 30),
			Size = NumberSequence.new(4, 14),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.5),
				NumberSequenceKeypoint.new(0.6, 0.75),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Rate = amount(9),
		})
		task.delay(seconds, function()
			e.Enabled = false
		end)
		Debris:AddItem(part, seconds + 6)
	end
end
matchState:GetAttributeChangedSignal("State"):Connect(function()
	local state = matchState:GetAttribute("State")
	if state == "Kickoff" and (player:GetAttribute("Setting_EffectsQuality") or 2) >= 2 then
		smoke("Home", 5)
		smoke("Away", 5)
	end
end)

task.spawn(function()
	while true do
		task.wait(math.random(28, 50))
		if matchState:GetAttribute("State") == "Playing" then
			SoundKit.play("CrowdChant")
		end
	end
end)
