-- Joue un son au bon moment et à la bonne puissance.
-- Beaucoup de fichiers commencent par plusieurs secondes de blanc, ou sont vingt fois trop faibles :
-- Cues dit où chacun commence vraiment, et de combien le monter.
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local Cues = require(script.Parent:WaitForChild("Cues"))

local Sounds = require(script.Parent:WaitForChild("Sounds"))

local Sfx = {}

local LOUDEST = 10 -- limite de Roblox
local random = Random.new()
local bags = setmetatable({}, { __mode = "k" }) -- une liste oubliée emporte son sac

-- Un sac par liste : aucun son ne revient avant que tous soient passés
function Sfx.pick(list)
	local bag = bags[list]
	if not bag or #bag.left == 0 then
		local left = table.clone(list)
		for i = #left, 2, -1 do
			local j = random:NextInteger(1, i)
			left[i], left[j] = left[j], left[i]
		end
		if bag and #left > 1 and left[#left] == bag.last then
			left[1], left[#left] = left[#left], left[1]
		end
		bag = { left = left }
		bags[list] = bag
	end
	bag.last = table.remove(bag.left)
	return bag.last
end

-- Prépare un son : identifiant, départ, puissance
function Sfx.tune(sound, id, volume)
	local cue = Cues[string.match(id, "%d+")]
	sound.SoundId = id
	sound.Volume = math.min(LOUDEST, volume * (if cue then cue[3] else 1))
	if cue and cue[2] > 0 then
		sound.PlaybackRegionsEnabled = true
		sound.PlaybackRegion = NumberRange.new(cue[1], cue[2])
		sound.TimePosition = cue[1]
	end
	return sound
end

-- parent : une pièce ou une attache (son placé), rien (son dans la tête)
function Sfx.play(list, volume, parent, speed, life)
	local sound = Instance.new("Sound")
	Sfx.tune(sound, Sfx.pick(list), volume)
	sound.PlaybackSpeed = speed or random:NextNumber(0.94, 1.06)
	sound.RollOffMinDistance, sound.RollOffMaxDistance = 10, 130
	sound.Parent = parent or SoundService
	sound:Play()
	Debris:AddItem(sound, life or 14)
	return sound
end

-- Le compresseur des cris de monstre : il tasse les pointes, donc on peut pousser fort sans grésiller
local beast
local function beastGroup()
	if not beast then
		beast = Instance.new("SoundGroup")
		beast.Name = "Beast"
		local press = Instance.new("CompressorSoundEffect")
		press.Threshold, press.Ratio = -14, 5
		press.Attack, press.Release = 0.004, 0.12
		press.GainMakeup = 11
		press.Parent = beast
		beast.Parent = SoundService
	end
	return beast
end

-- UN cri de monstre : le hurlement, et son rugissement grave dont on gonfle les basses.
-- `special` : une autre liste que les huit cris (cris à débloquer). Renvoie les deux sons.
function Sfx.roar(volume, parent, speed, special)
	local cries, layers = Sounds.Monster.cry, Sounds.Monster.layer
	local cry = Sfx.pick(special or cries)
	local low = layers[table.find(cries, cry) or random:NextInteger(1, #layers)]
	speed = speed or 1
	local pair = {
		Sfx.play({ cry }, volume, parent, speed * random:NextNumber(0.94, 1.03)),
		Sfx.play({ low }, volume * 1.5, parent, math.max(0.55, speed * 0.8)),
	}
	for i, sound in pair do
		sound.SoundGroup = beastGroup()
		local tone = Instance.new("EqualizerSoundEffect")
		tone.LowGain = if i == 2 then 9 else 4
		tone.MidGain = if i == 2 then 1 else 0
		tone.HighGain = if i == 2 then -4 else -2 -- moins d'aigu qui pique, plus de coffre
		tone.Parent = sound
		local crush = Instance.new("DistortionSoundEffect")
		crush.Level = if i == 2 then 0.3 else 0.2 -- les basses restent audibles sur un téléphone
		crush.Parent = sound
	end
	return pair
end

-- Il est là, donc on l'entend : grognements et souffles, jamais en boucle, tant que `part` existe.
-- Renvoie de quoi le faire taire.
function Sfx.voice(part, list, volume, low, high)
	local on = true
	task.spawn(function()
		while on and part.Parent do
			Sfx.play(list, volume, part, random:NextNumber(0.78, 0.98))
			task.wait(random:NextNumber(low or 1.6, high or 3.2))
		end
	end)
	return function()
		on = false
	end
end

return Sfx
