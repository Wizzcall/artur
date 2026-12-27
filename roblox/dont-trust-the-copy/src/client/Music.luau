-- Musiques : plusieurs pistes par phase, enchaînées en fondu. Et le fond sonore de la map.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Sounds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sounds"))

local Music = {}

local random = Random.new()
local current, phase, last = nil, nil, {}

-- Coupe presque tout pendant un screamer : c'est le silence qui fait peur
local group = Instance.new("SoundGroup")
group.Name = "MusicGroup"
group.Parent = SoundService
function Music.duck(on)
	TweenService:Create(group, TweenInfo.new(if on then 0.5 else 2.5), { Volume = if on then 0.03 else 1 }):Play()
end

local function fadeOut(sound, seconds)
	TweenService:Create(sound, TweenInfo.new(seconds), { Volume = 0 }):Play()
	task.delay(seconds, function()
		sound:Destroy()
	end)
end

local function start(name)
	local set = Sounds.Music[name]
	local tracks = set[1]
	local pick = random:NextInteger(1, #tracks)
	if pick == last[name] then
		pick = pick % #tracks + 1
	end
	last[name] = pick
	local sound = Instance.new("Sound")
	sound.Name = "Music"
	sound.SoundId = tracks[pick]
	sound.Volume = 0
	sound.SoundGroup = group
	sound.Parent = SoundService
	sound:Play()
	TweenService:Create(sound, TweenInfo.new(2), { Volume = set.volume }):Play()
	current = sound
	sound.Ended:Connect(function()
		if current == sound then
			sound:Destroy()
			start(name)
		end
	end)
end

function Music.play(name)
	if name == phase then
		return
	end
	phase = name
	if current then
		local old = current
		current = nil
		fadeOut(old, 1.5)
	end
	if Sounds.Music[name] then
		start(name)
	end
end

local ambience = Instance.new("Sound")
ambience.Name = "Ambience"
ambience.Looped = true
ambience.SoundGroup = group
ambience.Parent = SoundService

function Music.ambience(map)
	local track = map and Sounds.Ambience[map]
	if not track then
		ambience:Stop()
	elseif ambience.SoundId ~= track[1] or not ambience.IsPlaying then
		ambience.SoundId = track[1]
		ambience.Volume = track[2]
		ambience:Play()
	end
end

return Music
