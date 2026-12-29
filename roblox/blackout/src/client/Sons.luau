local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local SoundService = game:GetService("SoundService")

local Sons = {}
local cache = {}

function Sons.obtenir(nom, boucle)
	local s = cache[nom]
	if not s then
		s = Instance.new("Sound")
		s.Name = nom
		s.SoundId = "rbxassetid://" .. Config.Sons[nom]
		s.Looped = boucle or false
		s.Volume = 0
		s.Parent = SoundService
		cache[nom] = s
	end
	return s
end

function Sons.jouer(nom, volume, vitesse)
	local s = Sons.obtenir(nom)
	s.Volume = volume or 1
	s.PlaybackSpeed = vitesse or 1
	s.TimePosition = 0
	s:Play()
	return s
end

-- Boucle dont le volume glisse doucement vers la valeur demandée (à appeler à chaque image)
function Sons.boucle(nom, volume, dt)
	local s = Sons.obtenir(nom, true)
	s.Volume += (volume - s.Volume) * math.min(1, dt * 1.6)
	if s.Volume > 0.01 and not s.IsPlaying then
		s:Play()
	elseif s.Volume <= 0.01 and volume == 0 and s.IsPlaying then
		s:Stop()
	end
	return s
end

function Sons.silence()
	for _, s in cache do
		s.Volume = 0
		s:Stop()
	end
end

return Sons
