-- Joue un son au bon moment et à la bonne puissance.
-- Beaucoup de fichiers commencent par plusieurs secondes de blanc, ou sont vingt fois trop faibles :
-- Cues dit où chacun commence vraiment, et de combien le monter.
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Cues = require(script.Parent:WaitForChild("Cues"))

local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Mouth = require(script.Parent:WaitForChild("Mouth"))

local Sfx = {} :: any

local LOUDEST = 10 -- limite de Roblox
local QUIET = 0.7 -- le monde joue sous le niveau des cris, pour leur laisser la place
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
	sound.SoundGroup = Sfx.world()
	sound.Parent = parent or SoundService
	sound:Play()
	Debris:AddItem(sound, life or 14)
	return sound
end

-- Tout ce qui n'est ni un cri ni la réserve passe par ce groupe : on peut donc le faire taire d'un coup
local world
function Sfx.world()
	if not world then
		world = Instance.new("SoundGroup")
		world.Name, world.Volume = "World", QUIET
		world.Parent = SoundService
	end
	return world
end

-- ===== LE CRI =====
-- Trois sons à la même milliseconde : hurlement, rugissement, coup de basse. Ils sont fabriqués et chargés
-- dès l'arrivée du joueur, et rejoués tels quels : un son créé au moment du cri partirait en retard sur l'image.
local BANKS = { { "cry", 1.5, 0.9 }, { "layer", 1.2, 0.8 }, { "bass", 2, 1 } } -- liste, puissance, vitesse
local beast, stock, turns = nil, nil, {}
local current = nil -- le cri en cours : jamais deux à la fois

function Sfx.prepare()
	if stock then
		return stock
	end
	stock = {}
	beast = Instance.new("SoundGroup")
	beast.Name = "Beast"
	local tone = Instance.new("EqualizerSoundEffect")
	tone.LowGain, tone.MidGain, tone.HighGain = 2, 0, 0
	tone.Parent = beast
	beast.Parent = SoundService
	local all = {}
	for i in Sounds.Monster.cry do
		stock[i], turns[i] = {}, i
		for n, bank in BANKS do
			local sound = Sfx.tune(Instance.new("Sound"), Sounds.Monster[bank[1]][i], bank[2])
			sound.Name = "Cry" .. i .. bank[1]
			sound.SoundGroup = beast
			sound.Parent = SoundService
			stock[i][n] = { sound = sound, id = sound.SoundId, full = sound.Volume, start = sound.TimePosition }
			table.insert(all, sound)
		end
	end
	task.spawn(function()
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(all)
		end)
	end)
	return stock
end

-- power : 0 à 1. speed : plus grave ou plus aigu. special : une liste à la place du hurlement (cris à débloquer).
-- only : force un des huit cris. Renvoie { sounds, heard(), mouth(), fade(secondes, vitesse finale) }.
function Sfx.roar(power, speed, special, only)
	Sfx.prepare()
	if Sfx.onRoar then -- les vibrations de la manette (client/Rumble)
		Sfx.onRoar(power or 1)
	end
	speed = speed or 1
	if current then
		current.fade(0)
	end
	local number = only or Sfx.pick(turns)
	local trio = stock[number]
	local cry, tweens, began = { sounds = {} }, {}, os.clock()
	-- Le monde se tait d'un coup : c'est ce vide qui rend le cri énorme
	Sfx.world().Volume = QUIET * 0.06
	for n, voice in trio do
		local sound = voice.sound
		if n == 1 and special then
			sound = Sfx.tune(Instance.new("Sound"), Sfx.pick(special), BANKS[1][2])
			sound.SoundGroup, sound.Parent = beast, SoundService
			Debris:AddItem(sound, 10)
		else
			for _, tween in voice.tweens or {} do
				tween:Cancel()
			end
			sound:Stop()
			sound.Volume = voice.full
			sound.TimePosition = voice.start
			voice.tweens = tweens
		end
		sound.Volume *= power or 1
		sound.PlaybackSpeed = BANKS[n][3] * (if n == 3 then 1 else speed)
		sound:Play()
		cry.sounds[n] = sound
	end
	-- Vrai dès que le son sort vraiment : l'image attend ce moment (0,6 s au plus)
	function cry.heard()
		local first = cry.sounds[1]
		return os.clock() - began > 0.6 or (first.IsPlaying and first.TimePosition > trio[1].start + 0.01)
	end
	-- L'ouverture de la bouche, de 0 à 1, au volume exact du cri à cet instant
	local loudest = 1
	function cry.mouth()
		local first = cry.sounds[1]
		if cry.done or not cry.heard() then
			return 0
		end
		if special then -- cri à débloquer : pas de courbe mesurée, on écoute en direct
			loudest = math.max(loudest, first.PlaybackLoudness)
			return if loudest > 1 then first.PlaybackLoudness / loudest else 1
		end
		local at = first.TimePosition
		at = (if at >= trio[1].start then at - trio[1].start else at) / BANKS[1][3] * 20
		local curve = Mouth[number]
		local i = math.floor(at)
		local a = tonumber(string.sub(curve, i + 1, i + 1)) or 0
		local b = tonumber(string.sub(curve, i + 2, i + 2)) or 0
		return ((a + (b - a) * (at - i)) / 9) ^ 1.4
	end
	function cry.fade(seconds, final)
		if current == cry then
			current = nil
			TweenService:Create(Sfx.world(), TweenInfo.new(1.8), { Volume = QUIET }):Play()
		elseif cry.done then
			return
		end
		cry.done = true
		for _, sound in cry.sounds do
			if seconds <= 0 then
				sound:Stop()
			else
				local tween = TweenService:Create(sound, TweenInfo.new(seconds), { Volume = 0, PlaybackSpeed = final or sound.PlaybackSpeed })
				table.insert(tweens, tween)
				tween:Play()
			end
		end
	end
	current = cry
	task.delay(4, function() -- personne ne l'a coupé : le monde revient quand même
		if current == cry then
			cry.fade(1.5)
		end
	end)
	return cry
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
