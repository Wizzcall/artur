local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local SoundService = game:GetService("SoundService")

local Sons = {}
local cache = {}

-- Téléphones : les haut-parleurs avalent les graves, on remonte donc ce qui s'entend
local EFFETS = {
	Poursuite = { "EqualizerSoundEffect", { LowGain = -7, MidGain = 4, HighGain = 4 } },
	VoixGrave = { "DistortionSoundEffect", { Level = 0.35 } },
	Coeur = { "DistortionSoundEffect", { Level = 0.3 } },
}
-- Les cris du screamer passent par un compresseur : tout est ramené au plafond, donc bien plus fort à l'oreille
local CRIS = { Rugit = true, VoixGrave = true, Strident = true, Hurlement = true, Cri = true, Crissement = true, Sursaut = true }
local groupe
local function groupeCris()
	if not groupe then
		groupe = Instance.new("SoundGroup")
		groupe.Name = "Cris"
		groupe.Volume = 2
		local c = Instance.new("CompressorSoundEffect")
		c.Threshold, c.Ratio, c.Attack, c.Release, c.GainMakeup = -18, 8, 0.005, 0.12, 18
		c.Parent = groupe
		groupe.Parent = SoundService
	end
	return groupe
end
function Sons.niveau(nom, volume)
	return math.min(10, volume * (Config.Gains[nom] or 1))
end

function Sons.obtenir(nom, boucle)
	local s = cache[nom]
	if not s then
		s = Instance.new("Sound")
		s.Name = nom
		s.SoundId = "rbxassetid://" .. Config.Sons[nom]
		s.Looped = boucle or false
		s.Volume = 0
		if EFFETS[nom] then
			local e = Instance.new(EFFETS[nom][1])
			for cle, valeur in EFFETS[nom][2] do
				e[cle] = valeur
			end
			e.Parent = s
		end
		if CRIS[nom] then
			s.SoundGroup = groupeCris()
		end
		s.Parent = SoundService
		cache[nom] = s
	end
	return s
end

function Sons.jouer(nom, volume, vitesse)
	local s = Sons.obtenir(nom)
	s.Volume = Sons.niveau(nom, volume or 1)
	s.PlaybackSpeed = vitesse or 1
	s.TimePosition = 0
	s:Play()
	return s
end

-- Pendant qu'une voix parle, la pluie, le vent et la musique s'effacent
local FOND = { Pluie = true, Vent = true, Ambiance = true, MusiqueHall = true }
local finVoix = 0
function Sons.discret(duree)
	finVoix = math.max(finVoix, os.clock() + duree)
end

-- Boucle dont le volume glisse doucement vers la valeur demandée (à appeler à chaque image)
function Sons.boucle(nom, volume, dt)
	local s = Sons.obtenir(nom, true)
	if FOND[nom] and os.clock() < finVoix then
		volume *= 0.4
	end
	s.Volume += (Sons.niveau(nom, volume) - s.Volume) * math.min(1, dt * 1.6)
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
