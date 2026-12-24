--[[
	StadiumFX (LocalScript) — StarterPlayer/StarterPlayerScripts/StadiumFX
	Ambiance du stade, 100 % côté client (aucun coût serveur, rien n'est répliqué) :
	  - PUBLIC ANIMÉ généré sur les rangées "URFCrowdRow" : supporters aux couleurs de leur équipe,
	    qui s'agitent quand le ballon approche d'un but, sautent quand leur équipe marque, lancent des olas.
	    Animation groupée (workspace:BulkMoveTo) à 15 images/s pour rester fluide même avec 2 400 supporters.
	  - ÉCRANS GÉANTS : score, chrono, mode / stade / météo, « BUT ! » clignotant.
	  - MÉTÉO : pluie, neige (particules qui suivent la caméra), éclairs pendant l'orage.
	  - JEU DE LUMIÈRES sur un but (projecteurs aux couleurs de l'équipe qui marque).
	  - SONS d'ambiance (rumeur, clameur, « oooh », pluie, tonnerre) si leurs identifiants sont renseignés.
	  - Poussière quand le ballon est frappé fort.
	La quantité de public et de particules suit le réglage « Qualité des effets » (PARAMÈTRES).
]]

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Config = require(Modules:WaitForChild("Config"))
local Remotes = require(Modules:WaitForChild("Remotes"))
local SoundKit = require(Modules:WaitForChild("SoundKit"))
local StadiumDefinitions = require(Modules:WaitForChild("StadiumDefinitions"))

local player = Players.LocalPlayer
local matchState = ReplicatedStorage:WaitForChild("MatchState")
local stadiumsFolder = workspace:WaitForChild("Stadiums")

local CENTER = Config.Field.Center
local DENSITY = { 0.35, 0.7, 1 }
local MAX_FANS = { 500, 1300, 2400 }
local PRECIPITATION_RATE = { 0.35, 0.7, 1 }

local function quality()
	local q = player:GetAttribute("Setting_EffectsQuality")
	if typeof(q) == "number" then
		return math.clamp(math.floor(q + 0.5), 1, 3)
	end
	return (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) and 1 or 2
end

local crowdLoop = SoundKit.create("CrowdAmbience")
local cheerSound = SoundKit.create("CrowdCheer")
local oohSound = SoundKit.create("CrowdOoh")
local rainLoop = SoundKit.create("Rain")
local thunderSound = SoundKit.create("Thunder")
if crowdLoop then
	crowdLoop:Play()
end

---------------------------------------------------------------- Terrain courant (buts)

local function goalLines()
	local zones = workspace:FindFirstChild("MatchZones")
	local lines = {}
	if zones then
		for _, zone in zones:GetChildren() do
			if zone:IsA("BasePart") then
				table.insert(lines, {
					x = zone.Position.X - math.sign(zone.Position.X - CENTER.X) * zone.Size.X / 2,
					width = zone.Size.Z,
				})
			end
		end
	end
	return lines
end

local function getBall()
	local folder = workspace:FindFirstChild("Football")
	return folder and folder:FindFirstChild("Ball")
end

---------------------------------------------------------------- Public

local crowdFolder = Instance.new("Folder")
crowdFolder.Name = "URF_Crowd"
crowdFolder.Parent = workspace

local SKIN = {
	Color3.fromRGB(255, 220, 185),
	Color3.fromRGB(230, 185, 140),
	Color3.fromRGB(190, 140, 95),
	Color3.fromRGB(140, 95, 60),
	Color3.fromRGB(95, 62, 40),
}
local RANDOM_SHIRTS = {
	Color3.fromRGB(240, 240, 240),
	Color3.fromRGB(30, 30, 35),
	Color3.fromRGB(240, 200, 60),
	Color3.fromRGB(90, 160, 90),
	Color3.fromRGB(150, 150, 160),
}

local fans = {} -- { body, head, baseBody, baseHead, phase, speed, side, angle }
local movingParts, targetCFrames = {}, {}
local excitement = 0.2
local goalSide, goalUntil = nil, 0
local waveActive, waveStart = false, 0

local function newPart(size, color, shape)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size
	part.Color = color
	if shape then
		part.Shape = shape
	end
	return part
end

local function buildCrowd()
	crowdFolder:ClearAllChildren()
	table.clear(fans)
	table.clear(movingParts)
	table.clear(targetCFrames)

	local arena = stadiumsFolder:FindFirstChild("Arena")
	local stadium = arena and StadiumDefinitions.get(arena:GetAttribute("StadiumId") or "Classic")
	if not stadium then
		return
	end
	local q = quality()
	local density = stadium.crowd * DENSITY[q]
	local maxFans = MAX_FANS[q]
	local rng = Random.new(42)
	local spacing = 2.4

	-- Grands stades : plus de places que de supporters possibles. On les répartit partout, plus serrés en bas,
	-- là où on les voit de près.
	local places = 0
	for _, row in CollectionService:GetTagged("URFCrowdRow") do
		if row:IsA("BasePart") and row:IsDescendantOf(arena) then
			local weight = row:GetAttribute("Far") and 0.6 or 1.6
			places += math.max(row.Size.X, row.Size.Z) / spacing * weight
		end
	end
	local share = places > 0 and maxFans / places or 1

	for _, row in CollectionService:GetTagged("URFCrowdRow") do
		if row:IsA("BasePart") and row:IsDescendantOf(arena) then
			local alongX = row.Size.X >= row.Size.Z
			local axis = alongX and row.CFrame.RightVector or row.CFrame.LookVector
			local length = alongX and row.Size.X or row.Size.Z
			local side = row:GetAttribute("Side")
			local teamColor = side and Config.Teams[side] and Config.Teams[side].Color or RANDOM_SHIRTS[1]
			local count = math.floor(length / spacing)
			local chance = math.min(density, share * (row:GetAttribute("Far") and 0.6 or 1.6))
			for i = 0, count - 1 do
				if #fans >= maxFans then
					break
				end
				if rng:NextNumber() < chance then
					local base = row.Position
						+ axis * (-length / 2 + (i + 0.5) * spacing)
						+ Vector3.new(0, row.Size.Y / 2, 0)
					local facing = CFrame.lookAt(base, Vector3.new(CENTER.X, base.Y, CENTER.Z))
					local shirt = rng:NextNumber() < 0.75 and teamColor
						or RANDOM_SHIRTS[rng:NextInteger(1, #RANDOM_SHIRTS)]
					local body = newPart(Vector3.new(1.3, 1.7, 0.8), shirt)
					local head = newPart(Vector3.new(1, 1, 1), SKIN[rng:NextInteger(1, #SKIN)], Enum.PartType.Ball)
					local baseBody = facing * CFrame.new(0, 0.85, 0)
					local baseHead = facing * CFrame.new(0, 2.2, 0)
					body.CFrame = baseBody
					head.CFrame = baseHead
					body.Parent = crowdFolder
					head.Parent = crowdFolder
					local offset = base - CENTER
					table.insert(fans, {
						body = body,
						head = head,
						baseBody = baseBody,
						baseHead = baseHead,
						phase = rng:NextNumber() * math.pi * 2,
						speed = rng:NextNumber(5, 8),
						side = side,
						angle = math.atan2(offset.Z, offset.X),
					})
					table.insert(movingParts, body)
					table.insert(movingParts, head)
					table.insert(targetCFrames, baseBody)
					table.insert(targetCFrames, baseHead)
				end
			end
		end
	end
end

-- Reconstruction groupée (les rangées arrivent une par une lors de la réplication)
local rebuildScheduled = false
local function scheduleCrowdRebuild()
	if rebuildScheduled then
		return
	end
	rebuildScheduled = true
	task.delay(1, function()
		rebuildScheduled = false
		buildCrowd()
	end)
end
CollectionService:GetInstanceAddedSignal("URFCrowdRow"):Connect(scheduleCrowdRebuild)
stadiumsFolder.ChildAdded:Connect(scheduleCrowdRebuild)
player:GetAttributeChangedSignal("Setting_EffectsQuality"):Connect(scheduleCrowdRebuild)
scheduleCrowdRebuild()

local function angleDistance(a, b)
	local d = (a - b) % (math.pi * 2)
	return math.min(d, math.pi * 2 - d)
end

local accumulator = 0
local lastOoh = 0
RunService.Heartbeat:Connect(function(dt)
	-- Intensité : le ballon près d'un but excite le public
	local ball = getBall()
	local target = 0.15
	local state = matchState:GetAttribute("State")
	if ball and (state == "Playing" or state == "Overtime" or state == "Penalty") then
		for _, goal in goalLines() do
			local distance = math.abs(ball.Position.X - goal.x)
			if distance < 35 then
				target = math.max(target, 1 - distance / 35)
			end
			-- « Oooh » : frappe rapide qui passe juste à côté
			local wide = math.abs(ball.Position.Z - CENTER.Z) - goal.width / 2
			if distance < 4 and wide > 0 and wide < 12 and ball.AssemblyLinearVelocity.Magnitude > 40 then
				if os.clock() - lastOoh > 6 and oohSound then
					lastOoh = os.clock()
					oohSound:Play()
				end
			end
		end
	end
	excitement += (target - excitement) * math.min(1, dt * 2)
	if crowdLoop then
		crowdLoop.Volume = 0.2 + excitement * 0.5
	end

	-- Ola de temps en temps pendant le jeu
	if not waveActive and state == "Playing" and quality() >= 2 and math.random() < dt / 60 then
		waveActive, waveStart = true, os.clock()
	end

	accumulator += dt
	if accumulator < 1 / 15 or #fans == 0 then
		return
	end
	accumulator = 0

	local now = os.clock()
	local celebrating = now < goalUntil
	local waveAngle = nil
	if waveActive then
		local elapsed = now - waveStart
		if elapsed > 9 then
			waveActive = false
		else
			waveAngle = (elapsed / 9) * math.pi * 2 - math.pi
		end
	end

	for index, fan in fans do
		local amplitude = 0.08 + excitement * 0.45
		if celebrating then
			amplitude = fan.side == goalSide and 1.7 or 0.03
		end
		if waveAngle and angleDistance(fan.angle, waveAngle) < 0.25 then
			amplitude += 1.3
		end
		local y = amplitude * math.max(0, math.sin(now * fan.speed + fan.phase))
		local lift = CFrame.new(0, y, 0)
		targetCFrames[index * 2 - 1] = fan.baseBody * lift
		targetCFrames[index * 2] = fan.baseHead * lift
	end
	workspace:BulkMoveTo(movingParts, targetCFrames, Enum.BulkMoveMode.FireCFrameChanged)
end)

---------------------------------------------------------------- Écrans géants

local function formatClock(seconds)
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function refreshScoreboards()
	local state = matchState:GetAttribute("State")
	local timeLeft = matchState:GetAttribute("TimeLeft") or 0
	local clock = formatClock(timeLeft)
	if state == "Penalty" then
		clock = string.format(
			"TAB  %d - %d",
			matchState:GetAttribute("PenaltyHome") or 0,
			matchState:GetAttribute("PenaltyAway") or 0
		)
	elseif state == "Training" or state == "FreePlay" then
		clock = "LIBRE"
	end
	local info = string.format(
		"%s  ·  %s  ·  %s",
		tostring(matchState:GetAttribute("ModeName") or ""),
		tostring(matchState:GetAttribute("StadiumName") or ""),
		tostring(matchState:GetAttribute("WeatherName") or "")
	)
	for _, screen in CollectionService:GetTagged("URFScoreboard") do
		local gui = screen:FindFirstChild("ScoreboardGui")
		if gui then
			gui.Score.Text = string.format(
				"%d - %d",
				matchState:GetAttribute("ScoreHome") or 0,
				matchState:GetAttribute("ScoreAway") or 0
			)
			gui.Clock.Text = clock
			gui.Info.Text = info
		end
	end
end
for _, name in
	{
		"ScoreHome",
		"ScoreAway",
		"TimeLeft",
		"State",
		"PenaltyHome",
		"PenaltyAway",
		"ModeName",
		"StadiumName",
		"WeatherName",
	}
do
	matchState:GetAttributeChangedSignal(name):Connect(refreshScoreboards)
end
CollectionService:GetInstanceAddedSignal("URFScoreboard"):Connect(function()
	task.defer(refreshScoreboards)
end)
refreshScoreboards()

local function flashScoreboards(color)
	for _, screen in CollectionService:GetTagged("URFScoreboard") do
		local gui = screen:FindFirstChild("ScoreboardGui")
		local flash = gui and gui:FindFirstChild("Flash")
		if flash then
			task.spawn(function()
				for i = 1, 8 do
					flash.Text = i % 2 == 1 and "BUT !" or ""
					flash.BackgroundColor3 = color
					flash.BackgroundTransparency = i % 2 == 1 and 0.1 or 1
					task.wait(0.3)
				end
				flash.Text = ""
				flash.BackgroundTransparency = 1
			end)
		end
	end
end

---------------------------------------------------------------- Lumières sur un but

local function lightShow(color)
	local lamps = {}
	for _, lamp in CollectionService:GetTagged("URFLight") do
		if lamp:IsA("Light") and lamp.Enabled then
			table.insert(lamps, { lamp = lamp, color = lamp.Color, brightness = lamp.Brightness })
		end
	end
	if #lamps == 0 then
		return
	end
	task.spawn(function()
		for i = 1, 10 do
			for _, info in lamps do
				if info.lamp.Parent then
					info.lamp.Color = i % 2 == 1 and color or Color3.new(1, 1, 1)
					info.lamp.Brightness = info.brightness * (i % 2 == 1 and 1.6 or 1)
				end
			end
			task.wait(0.25)
		end
		for _, info in lamps do
			if info.lamp.Parent then
				info.lamp.Color = info.color
				info.lamp.Brightness = info.brightness
			end
		end
	end)
end

Remotes.MatchNotify.OnClientEvent:Connect(function(eventName, payload)
	if eventName == "Goal" and typeof(payload) == "table" then
		local team = Config.Teams[payload.team]
		-- Les supporters de l'équipe qui marque explosent de joie
		goalSide = payload.team
		goalUntil = os.clock() + Config.Match.GoalCelebration
		if cheerSound then
			cheerSound:Play()
		end
		if team then
			lightShow(team.Color)
			flashScoreboards(team.Color)
		end
	end
end)

---------------------------------------------------------------- Météo

local weatherPart = Instance.new("Part")
weatherPart.Name = "URF_Weather"
weatherPart.Anchored = true
weatherPart.CanCollide = false
weatherPart.CanQuery = false
weatherPart.CanTouch = false
weatherPart.Transparency = 1
weatherPart.Size = Vector3.new(140, 1, 140)
weatherPart.Parent = workspace

local emitter = Instance.new("ParticleEmitter")
emitter.Enabled = false
emitter.EmissionDirection = Enum.NormalId.Bottom
emitter.LightInfluence = 0.6
emitter.Parent = weatherPart

-- Au ras de la pelouse, autour du joueur : éclaboussures de pluie ou nappes de brume
local groundPart = weatherPart:Clone()
groundPart:ClearAllChildren()
groundPart.Name = "URF_WeatherGround"
groundPart.Size = Vector3.new(110, 0.2, 110)
groundPart.Parent = workspace
local splash = Instance.new("ParticleEmitter")
splash.Enabled = false
splash.EmissionDirection = Enum.NormalId.Top
splash.Lifetime = NumberRange.new(0.18, 0.32)
splash.Speed = NumberRange.new(5, 11)
splash.SpreadAngle = Vector2.new(55, 55)
splash.Size = NumberSequence.new(0.22, 0)
splash.Transparency = NumberSequence.new(0.25, 1)
splash.Color = ColorSequence.new(Color3.fromRGB(220, 235, 255))
splash.Acceleration = Vector3.new(0, -45, 0)
splash.Parent = groundPart
local mist = Instance.new("ParticleEmitter")
mist.Enabled = false
mist.EmissionDirection = Enum.NormalId.Top
mist.Lifetime = NumberRange.new(7, 11)
mist.Speed = NumberRange.new(0.2, 0.8)
mist.SpreadAngle = Vector2.new(80, 80)
mist.Size = NumberSequence.new(16, 26)
mist.RotSpeed = NumberRange.new(-6, 6)
mist.Rotation = NumberRange.new(0, 360)
mist.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.3, 0.9),
	NumberSequenceKeypoint.new(0.7, 0.9),
	NumberSequenceKeypoint.new(1, 1),
})
mist.Color = ColorSequence.new(Color3.fromRGB(225, 232, 242))
mist.Parent = groundPart

local lightningEffect = Instance.new("ColorCorrectionEffect")
lightningEffect.Name = "URF_Lightning"
lightningEffect.Parent = Lighting

local currentWeather = nil
local function applyWeather()
	local weatherId = matchState:GetAttribute("Weather") or "Clear"
	local weather = StadiumDefinitions.Weathers[weatherId]
	currentWeather = weather
	local scale = PRECIPITATION_RATE[quality()]
	local storm = weatherId == "Storm"
	local rain = weather ~= nil and weather.precipitation == "Rain"
	splash.Rate = (storm and 420 or 260) * scale
	splash.Enabled = rain
	mist.Rate = 9 * scale
	mist.Enabled = weatherId == "Fog"
	if weather and weather.precipitation == "Rain" then
		emitter.Rate = (storm and 950 or 620) * scale
		emitter.Speed = NumberRange.new(90, 110)
		emitter.Lifetime = NumberRange.new(0.7, 0.9)
		emitter.Size = NumberSequence.new(0.12)
		emitter.Squash = NumberSequence.new(2.5) -- gouttes étirées verticalement
		emitter.Color = ColorSequence.new(Color3.fromRGB(200, 215, 235))
		emitter.Transparency = NumberSequence.new(0.35)
		emitter.Acceleration = storm and Vector3.new(60, 0, 25) or Vector3.new(4, 0, 2) -- bourrasques
		emitter.Orientation = Enum.ParticleOrientation.VelocityParallel
		emitter.SpreadAngle = Vector2.new(3, 3)
		emitter.RotSpeed = NumberRange.new(0)
		emitter.Enabled = true
	elseif weather and weather.precipitation == "Snow" then
		emitter.Rate = 380 * scale
		emitter.Speed = NumberRange.new(6, 10)
		emitter.Lifetime = NumberRange.new(5, 7)
		emitter.Size = NumberSequence.new(0.42)
		emitter.Squash = NumberSequence.new(0)
		emitter.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
		emitter.Transparency = NumberSequence.new(0.1)
		emitter.Acceleration = Vector3.new(3, -2, 1.5)
		emitter.Orientation = Enum.ParticleOrientation.FacingCamera
		emitter.SpreadAngle = Vector2.new(25, 25)
		emitter.RotSpeed = NumberRange.new(-60, 60)
		emitter.Enabled = true
	else
		emitter.Enabled = false
	end
	if rainLoop then
		if rain then
			rainLoop.Volume = storm and 0.65 or 0.45
			rainLoop:Play()
		else
			rainLoop:Stop()
		end
	end
end
matchState:GetAttributeChangedSignal("Weather"):Connect(applyWeather)
player:GetAttributeChangedSignal("Setting_EffectsQuality"):Connect(applyWeather)
applyWeather()

-- Le vestiaire 3D du menu est construit loin sous le stade
local function indoors()
	return workspace.CurrentCamera.CFrame.Position.Y < CENTER.Y - 100
end

RunService.RenderStepped:Connect(function()
	-- Au vestiaire (menu), la pluie reste au-dessus du stade
	local cameraPosition = indoors() and CENTER or workspace.CurrentCamera.CFrame.Position
	weatherPart.CFrame = CFrame.new(cameraPosition + Vector3.new(0, 35, 0))
	local look = indoors() and Vector3.zero or workspace.CurrentCamera.CFrame.LookVector * 40
	groundPart.CFrame = CFrame.new(cameraPosition.X + look.X, CENTER.Y + 0.1, cameraPosition.Z + look.Z)
end)

-- Un éclair qui tombe derrière les tribunes, dans le champ de la caméra
local function boltSegment(folder, from, to, width)
	local part = newPart(Vector3.new(width, width, (to - from).Magnitude + width), Color3.fromRGB(205, 225, 255))
	part.Material = Enum.Material.Neon
	part.CFrame = CFrame.lookAt((from + to) / 2, to)
	part.Parent = folder
end
local function lightningBolt()
	local folder = Instance.new("Folder")
	folder.Name = "URF_Bolt"
	folder.Parent = workspace
	local look = workspace.CurrentCamera.CFrame.LookVector
	local angle = math.atan2(look.Z, look.X) + (math.random() - 0.5) * 0.9
	local foot = CENTER + Vector3.new(math.cos(angle) * 240, 20, math.sin(angle) * 240)
	local point, steps = foot + Vector3.new((math.random() - 0.5) * 80, 340, (math.random() - 0.5) * 80), 9
	for i = 1, steps do
		local target = point:Lerp(foot, 1 / (steps - i + 1))
		if i < steps then
			target += Vector3.new(math.random(-16, 16), 0, math.random(-16, 16))
		end
		boltSegment(folder, point, target, 2.6 - i * 0.15)
		if i % 3 == 0 then -- branche
			local branch = target + Vector3.new(math.random(-34, 34), -26, math.random(-34, 34))
			boltSegment(folder, target, branch, 1)
			boltSegment(folder, branch, branch + Vector3.new(math.random(-20, 20), -22, math.random(-20, 20)), 0.6)
		end
		point = target
	end
	for _, part in folder:GetChildren() do
		TweenService
			:Create(part, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 })
			:Play()
	end
	task.delay(0.5, function()
		folder:Destroy()
	end)
end

-- Éclairs pendant l'orage
task.spawn(function()
	while true do
		task.wait(math.random(7, 16))
		if currentWeather and currentWeather.lightning and not indoors() then
			lightningBolt()
			lightningEffect.Brightness = 0.35 -- assez pour surprendre, sans éblouir
			TweenService:Create(lightningEffect, TweenInfo.new(0.35), { Brightness = 0 }):Play()
			task.wait(0.12)
			lightningEffect.Brightness = 0.2
			TweenService:Create(lightningEffect, TweenInfo.new(0.5), { Brightness = 0 }):Play()
			if thunderSound then
				task.wait(math.random(5, 15) / 10)
				thunderSound:Play()
			end
		end
	end
end)

---------------------------------------------------------------- Poussière à la frappe

local dustPart = Instance.new("Part")
dustPart.Name = "URF_Dust"
dustPart.Anchored = true
dustPart.CanCollide = false
dustPart.CanQuery = false
dustPart.CanTouch = false
dustPart.Transparency = 1
dustPart.Size = Vector3.one
dustPart.Parent = workspace
local dust = Instance.new("ParticleEmitter")
dust.Enabled = false
dust.Rate = 0
dust.Lifetime = NumberRange.new(0.4, 0.8)
dust.Speed = NumberRange.new(6, 14)
dust.SpreadAngle = Vector2.new(70, 70)
dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1.6) })
dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
dust.Color = ColorSequence.new(Color3.fromRGB(190, 200, 170))
dust.Acceleration = Vector3.new(0, -10, 0)
dust.EmissionDirection = Enum.NormalId.Top
dust.Parent = dustPart

local previousVelocity = Vector3.zero
RunService.Heartbeat:Connect(function()
	local ball = getBall()
	if not ball then
		return
	end
	local velocity = ball.AssemblyLinearVelocity
	if (velocity - previousVelocity).Magnitude > 45 and ball.Position.Y - CENTER.Y < 3 and quality() >= 2 then
		dustPart.CFrame = CFrame.new(ball.Position - Vector3.new(0, 1, 0))
		local fall = currentWeather and currentWeather.precipitation
		dust.Color = ColorSequence.new(
			fall == "Rain" and Color3.fromRGB(200, 215, 235)
				or fall == "Snow" and Color3.fromRGB(250, 252, 255)
				or Color3.fromRGB(190, 200, 170)
		)
		dust:Emit(fall and 24 or 12)
	end
	previousVelocity = velocity
end)
