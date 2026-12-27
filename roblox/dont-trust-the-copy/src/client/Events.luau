-- Les événements de la nuit, côté joueur : sons, et la chose qui traverse la maison
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Players = game:GetService("Players")
local Creature = require(Shared:WaitForChild("Creature"))
local Sounds = require(Shared:WaitForChild("Sounds"))

local Haunts = require(script.Parent:WaitForChild("Haunts"))
local Vignette = require(script.Parent:WaitForChild("Vignette"))

local Events = {}

local random = Random.new()
local stopCurrent = nil

local function play(list, volume, parent, speed)
	local sound = Instance.new("Sound")
	sound.SoundId = list[random:NextInteger(1, #list)]
	sound.Volume = volume
	sound.PlaybackSpeed = speed or 1
	sound.RollOffMinDistance, sound.RollOffMaxDistance = 12, 110
	sound.Parent = parent or SoundService
	sound:Play()
	Debris:AddItem(sound, 25)
	return sound
end

local function hush(sound)
	TweenService:Create(sound, TweenInfo.new(1), { Volume = 0 }):Play()
	Debris:AddItem(sound, 1.1)
end

function Events.stop()
	if stopCurrent then
		stopCurrent()
		stopCurrent = nil
	end
end

-- Le sol qui tremble : on déplace la caméra, jamais le joueur. `strength()` en studs, nil pour arrêter.
local function tremble(strength)
	local connection
	local function rest()
		connection:Disconnect()
		local humanoid = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.CameraOffset = Vector3.zero
		end
	end
	connection = RunService.RenderStepped:Connect(function()
		local humanoid = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		local power = strength()
		if not power then
			rest()
		elseif humanoid then
			humanoid.CameraOffset = Vector3.new(random:NextNumber(-power, power), random:NextNumber(-power, power), 0)
		end
	end)
	return rest
end

local function arena()
	local map = workspace:FindFirstChild("Map")
	return map and map:FindFirstChild("Arena")
end

-- Les objets d'un certain nom, du plus proche au plus loin
local function nearest(name, limit)
	local folder, here = arena(), workspace.CurrentCamera.CFrame.Position
	local found = {}
	for _, object in if folder then folder:GetChildren() else {} do
		if object.Name == name and math.abs(object.Position.Y - here.Y) < 12 then
			table.insert(found, { object, (object.Position - here).Magnitude })
		end
	end
	table.sort(found, function(a, b)
		return a[2] < b[2]
	end)
	local list = {}
	for i = 1, math.min(limit, #found) do
		list[i] = found[i][1]
	end
	return list
end

-- À quatre pattes, d'un mur à l'autre. Elle ne regarde personne.
local function thing(data)
	local rig = Creature.build(data.map or "shadow")
	Creature.scale(rig, 1.3) -- son dos frôle le plafond
	rig.model.Name = "Thing"
	local body = Instance.new("Part")
	body.Name = "ThingSound"
	body.Size, body.Transparency = Vector3.one, 1
	body.Anchored, body.CanCollide, body.CanQuery = true, false, false
	body.Parent = rig.model
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = Color3.fromRGB(255, 70, 40), 26, 3.6
	light.Shadows = true
	light.Parent = body
	-- La poussière que ses pas font tomber du plafond
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(Color3.fromRGB(96, 88, 80))
	dust.Size = NumberSequence.new(0.6, 2)
	dust.Transparency = NumberSequence.new(0.6, 1)
	dust.Lifetime = NumberRange.new(1, 2)
	dust.Speed = NumberRange.new(3, 6)
	dust.SpreadAngle = Vector2.new(180, 180)
	dust.Rate = 26
	dust.Parent = body
	local start, length = os.clock(), data.seconds - data.warn
	local direction = (data.to - data.from).Unit
	body.CFrame = CFrame.new(data.from + Vector3.new(0, 3, 0))
	play(Sounds.Haunt.growl, 1.6, nil, 0.7)
	play(Sounds.Dread.boom, 1)
	Vignette.set(0.4, 2)
	local rest = tremble(function()
		-- Pendant l'annonce ça gronde ; ensuite, c'est sa distance qui compte
		local t = os.clock() - start - data.warn
		if t < 0 then
			return 0.05 + 0.05 * math.max(0, math.sin(t * 9))
		end
		local near = 1 - math.min((body.Position - workspace.CurrentCamera.CFrame.Position).Magnitude / 45, 1)
		return 0.35 * near * near
	end)
	local nextSound, nextStep = 0, 0
	local connection
	connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start - data.warn
		if t < 0 then
			return
		end
		local k = math.min(t / length, 1)
		rig.model.Parent = if k < 1 then workspace.CurrentCamera else nil
		local at = data.from:Lerp(data.to, k)
		body.CFrame = CFrame.new(at + Vector3.new(0, 3, 0))
		local twitch = if math.sin(t * 7) > 0.7 then math.sin(t * 60) * 0.3 else 0
		-- La tête tourne sur elle-même sans que le corps ralentisse
		local spin = math.clamp(math.sin(t * 2.2) * 3, 0, 1) * math.pi
		Creature.crawl(rig, CFrame.lookAt(at, at + direction), t * 11, 0.15 + twitch, 0.5 + 0.5 * math.sin(t * 3), spin)
		if t >= nextStep and k < 1 then
			nextStep = t + 0.28
			play(Sounds.Haunt.run, 1.5, body, 0.6)
		end
		if t >= nextSound and k < 1 then
			nextSound = t + 1.6
			play(Sounds.Event.thing, 1.8, body, random:NextNumber(0.75, 0.9))
		end
	end)
	return function()
		connection:Disconnect()
		rest()
		Vignette.set(0, 1.5)
		rig.model:Destroy()
	end
end

-- Gyrophares sur les lampes les plus proches, et quelqu'un entre deux éclats
local function alarm(data)
	local sound = play(if data.map == "school" then Sounds.Event.alarmSchool else Sounds.Event.alarm, 0.7)
	sound.Looped = true
	local on = true
	local beacons = {}
	for i, lamp in nearest("Lamp", 4) do
		local holder = Instance.new("Part")
		holder.Name = "Beacon"
		holder.Size, holder.Transparency = Vector3.one * 0.2, 1
		holder.Anchored, holder.CanCollide, holder.CanQuery = true, false, false
		holder.Position = lamp.Position - Vector3.new(0, 1.2, 0)
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local beam = Instance.new("SpotLight")
			beam.Face, beam.Angle, beam.Range, beam.Brightness = face, 50, 38, 5
			beam.Color = Color3.fromRGB(255, 34, 24)
			beam.Shadows = i == 1
			beam.Parent = holder
		end
		holder.Parent = workspace.CurrentCamera
		beacons[i] = holder
	end
	local start = os.clock()
	local connection = RunService.RenderStepped:Connect(function()
		for i, holder in beacons do
			holder.CFrame = CFrame.new(holder.Position) * CFrame.Angles(0, (os.clock() - start) * 4.4 + i, 0) * CFrame.Angles(-0.3, 0, 0)
		end
	end)
	Haunts.strobe(function()
		return on
	end)
	return function()
		on = false
		connection:Disconnect()
		for _, holder in beacons do
			holder:Destroy()
		end
		hush(sound)
	end
end

-- Le vent, l'air qui s'épaissit, et des gens immobiles dedans
local function fog()
	local on = true
	local cloud = Instance.new("Part")
	cloud.Name = "FogBank"
	cloud.Size, cloud.Transparency = Vector3.new(60, 1, 60), 1
	cloud.Anchored, cloud.CanCollide, cloud.CanQuery = true, false, false
	local mist = Instance.new("ParticleEmitter")
	mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
	mist.Color = ColorSequence.new(Color3.fromRGB(150, 158, 170))
	mist.Size = NumberSequence.new(7, 12)
	mist.Transparency = NumberSequence.new(0.86, 1)
	mist.Lifetime = NumberRange.new(4, 6)
	mist.Speed = NumberRange.new(0.6, 1.4)
	mist.Rotation = NumberRange.new(0, 360)
	mist.Rate = 34
	mist.Parent = cloud
	cloud.Parent = workspace.CurrentCamera
	Vignette.set(0.35, 3)
	task.spawn(function()
		while on do
			local at = workspace.CurrentCamera.CFrame.Position
			cloud.Position = Vector3.new(at.X, if at.Y < -5 then -14 else 1, at.Z)
			play(Sounds.Event.fog, 0.8)
			for _ = 1, 9 do
				task.wait(0.5)
				at = workspace.CurrentCamera.CFrame.Position
				cloud.Position = Vector3.new(at.X, if at.Y < -5 then -14 else 1, at.Z)
			end
		end
	end)
	Haunts.shapes(function()
		return on
	end)
	return function()
		on = false
		Vignette.set(0, 2)
		mist.Enabled = false
		Debris:AddItem(cloud, 6)
	end
end

-- Toutes les portes claquent, puis quelque chose cogne contre la plus proche
local function lock(data)
	play(Sounds.Event.lock, 1.2)
	play(Sounds.Dread.boom, 1.2)
	local on, power = true, 0.45
	local rest = tremble(function()
		power *= 0.9
		return power
	end)
	task.spawn(function()
		task.wait(1.4)
		local start = os.clock()
		while on and os.clock() - start < data.seconds - 1.6 do
			local leaf = nearest("DoorLeaf", 1)[1]
			if not leaf then
				break
			end
			-- Le bruit et l'onde viennent de la porte ; le serveur reste seul maître du battant
			play(Sounds.Haunt.knock, 1.6, leaf, 0.75)
			play(Sounds.Haunt.handle, 1.2, leaf)
			local near = 1 - math.min((leaf.Position - workspace.CurrentCamera.CFrame.Position).Magnitude / 40, 1)
			power = 0.3 * near
			task.wait(random:NextNumber(0.55, 1.1))
		end
		if on then
			play(Sounds.Haunt.growl, 1.3, nearest("DoorLeaf", 1)[1], 0.8)
		end
	end)
	return function()
		on = false
		rest()
	end
end

local KINDS = { thing = thing, alarm = alarm, fog = fog, lock = lock }
function Events.start(data)
	Events.stop()
	if data.kind then
		stopCurrent = KINDS[data.kind](data)
	end
end

-- Studio : revoir un événement sans partie. La chose traverse la rangée de pièces où tu es.
function Events.rehearse(kind)
	if not arena() or math.abs(workspace.CurrentCamera.CFrame.Z) > 90 then
		return false -- au lobby, il n'y a ni portes ni pièces à traverser
	end
	local at = workspace.CurrentCamera.CFrame
	local lane = math.clamp(math.round(at.Z / 34), -1, 1) * 34
	local seconds = 9
	Events.start({ kind = kind, seconds = seconds, warn = 2, map = "shadow", from = Vector3.new(-48, 0, lane), to = Vector3.new(48, 0, lane) })
	local mine = stopCurrent
	task.delay(seconds, function()
		if stopCurrent == mine then
			Events.stop()
		end
	end)
	return true
end

function Events.brushed()
	play(Sounds.Haunt.rush, 1.4)
	play(Sounds.Haunt.growl, 1.6, nil, 0.8)
end

function Events.crawl(seconds)
	play(Sounds.Passage.crawl, 1.2)
	play(Sounds.Haunt.breath, 0.7)
	task.delay(seconds * 0.5, function()
		play(Sounds.Passage.crawl, 1.2)
	end)
end

return Events
