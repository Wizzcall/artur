-- La musique suit la peur : un fond par phase, une nappe qui monte quand il approche,
-- et une poursuite quand il court après toi.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sounds = require(Shared:WaitForChild("Sounds"))
local Sfx = require(Shared:WaitForChild("Sfx"))

local Music = {}

local phase = nil

-- Coupe presque tout pendant un screamer : c'est le silence qui fait peur
local group = Instance.new("SoundGroup")
group.Name = "MusicGroup"
group.Parent = Sfx.world() -- les cris font taire la musique avec le reste
function Music.duck(on)
	TweenService:Create(group, TweenInfo.new(if on then 0.5 else 2.5), { Volume = if on then 0.03 else 1 }):Play()
end

-- Une couche : une piste au hasard, enchaînée tant que son niveau est au-dessus de zéro
local function layer()
	local self = { name = nil, level = 0, sound = nil, full = 0 }
	local start
	local function fade(sound, seconds)
		TweenService:Create(sound, TweenInfo.new(seconds), { Volume = 0 }):Play()
		task.delay(seconds, function()
			sound:Destroy()
		end)
	end
	function start(seconds)
		local set = Sounds.Music[self.name]
		local sound = Sfx.tune(Instance.new("Sound"), Sfx.pick(set[1]), set.volume)
		sound.Name = "Music"
		self.full = sound.Volume
		sound.Volume = 0
		sound.SoundGroup = group
		sound.Parent = SoundService
		sound:Play()
		self.sound = sound
		TweenService:Create(sound, TweenInfo.new(seconds), { Volume = self.full * self.level }):Play()
		sound.Ended:Connect(function()
			if self.sound == sound then
				sound:Destroy()
				start(2)
			end
		end)
	end
	function self.set(name, level, seconds)
		seconds = seconds or 2
		if level <= 0 or not Sounds.Music[name or ""] then
			local old = self.sound
			self.name, self.level, self.sound = nil, 0, nil
			if old then
				fade(old, seconds)
			end
			return
		end
		local moved = math.abs(level - self.level) > 0.04
		self.level = level
		if name ~= self.name then
			local old = self.sound
			self.name, self.sound = name, nil
			if old then
				fade(old, seconds)
			end
			start(seconds)
		elseif moved and self.sound then
			TweenService:Create(self.sound, TweenInfo.new(seconds), { Volume = self.full * level }):Play()
		end
	end
	return self
end

local bed, near, chase = layer(), layer(), layer()

function Music.play(name)
	if name == phase then
		return
	end
	phase = name
	bed.set(name, if name then 1 else 0, 1.8)
	if name ~= "HUNT" then
		near.set(nil, 0, 1)
		chase.set(nil, 0, 1)
	end
end

-- danger : 0 il est loin, 1 il est sur toi. La nappe ne démarre qu'à partir d'un vrai danger.
function Music.tension(danger)
	if phase == "HUNT" then
		near.set("NEAR", if danger < 0.12 then 0 else danger, 0.6)
	end
end

-- La poursuite démarre sec, et met longtemps à retomber
local chasing = false
function Music.chase(on)
	if on ~= chasing then
		chasing = on
		chase.set(if on and phase == "HUNT" then "CHASE" else nil, if on then 1 else 0, if on then 0.25 else 4)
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
