-- Les événements de la nuit, côté joueur : sons, et la chose qui traverse la maison
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Creature = require(Shared:WaitForChild("Creature"))
local Sounds = require(Shared:WaitForChild("Sounds"))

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

-- À quatre pattes, d'un mur à l'autre. Elle ne regarde personne.
local function thing(data)
	local rig = Creature.build(data.map or "shadow")
	rig.model.Name = "Thing"
	local body = Instance.new("Part")
	body.Name = "ThingSound"
	body.Size, body.Transparency = Vector3.one, 1
	body.Anchored, body.CanCollide, body.CanQuery = true, false, false
	body.Parent = rig.model
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = Color3.fromRGB(255, 70, 40), 13, 1.1
	light.Shadows = true
	light.Parent = body
	local start, length = os.clock(), data.seconds - data.warn
	local direction = (data.to - data.from).Unit
	body.CFrame = CFrame.new(data.from + Vector3.new(0, 3, 0))
	play(Sounds.Haunt.growl, 1.6, nil, 0.7)
	local nextSound = 0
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
		Creature.crawl(rig, CFrame.lookAt(at, at + direction), t * 11, 0.15 + twitch, 0.35 + 0.2 * math.sin(t * 3))
		if t >= nextSound and k < 1 then
			nextSound = t + 1.6
			play(Sounds.Event.thing, 1.6, body, random:NextNumber(0.75, 0.9))
			play(Sounds.Haunt.run, 1.3, body, 0.7)
		end
	end)
	return function()
		connection:Disconnect()
		rig.model:Destroy()
	end
end

function Events.start(data)
	Events.stop()
	if not data.kind then
		return
	end
	if data.kind == "thing" then
		stopCurrent = thing(data)
	elseif data.kind == "alarm" then
		local alarm = play(if data.map == "school" then Sounds.Event.alarmSchool else Sounds.Event.alarm, 0.55)
		alarm.Looped = true
		stopCurrent = function()
			hush(alarm)
		end
	elseif data.kind == "fog" then
		local on = true
		task.spawn(function()
			while on do
				play(Sounds.Event.fog, 0.7)
				task.wait(4.5)
			end
		end)
		stopCurrent = function()
			on = false
		end
	else
		play(Sounds.Event.lock, 0.9)
	end
end

-- Studio : la chose traverse la rangée de pièces où tu es
function Events.rehearse()
	local at = workspace.CurrentCamera.CFrame
	local lane = math.clamp(math.round(at.Z / 34), -1, 1) * 34
	local seconds = 9
	Events.start({ kind = "thing", seconds = seconds, warn = 2, map = "shadow", from = Vector3.new(-48, 0, lane), to = Vector3.new(48, 0, lane) })
	local mine = stopCurrent
	task.delay(seconds, function()
		if stopCurrent == mine then
			Events.stop()
		end
	end)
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
