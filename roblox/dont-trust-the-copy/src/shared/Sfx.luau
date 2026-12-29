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

-- Le vide avant le cri. Si aucun cri ne suit, le monde revient tout seul.
function Sfx.hush()
	TweenService:Create(Sfx.world(), TweenInfo.new(0.08), { Volume = 0.02 }):Play()
	task.delay(1.5, function()
		if not Sfx.crying() and Sfx.world().Volume < 0.05 then
			TweenService:Create(Sfx.world(), TweenInfo.new(1), { Volume = QUIET }):Play()
		end
	end)
end

-- ===== LE CRI =====
-- Trois sons à la même milliseconde : hurlement, rugissement, coup de basse. Ils sont fabriqués et chargés
-- dès l'arrivée du joueur, et rejoués tels quels : un son créé au moment du cri partirait en retard sur l'image.
local BANKS = { { "cry", 3.5, 0.66 }, { "layer", 2, 0.62 }, { "bass", 1.4, 0.8 } } -- liste, puissance, vitesse : très grave.
-- La basse porte le cri sans l'écraser : plus forte, elle saturait et on n'entendait plus la gorge
local beast, house, stock, turns = nil, nil, nil, {}
local current = nil -- le cri en cours : jamais deux à la fois
Sfx.lag = 0 -- retard du casque (Bluetooth) : l'image attend d'autant (menu)

function Sfx.crying()
	return current ~= nil
end

-- Coupe le cri en cours : il s'arrête avec celui qui le pousse
function Sfx.cut(seconds)
	if current then
		current.fade(seconds or 0.25)
	end
end

function Sfx.prepare()
	if stock then
		return stock
	end
	stock = {}
	beast = Instance.new("SoundGroup")
	beast.Name = "Beast"
	local tone = Instance.new("EqualizerSoundEffect")
	tone.LowGain, tone.MidGain, tone.HighGain = 4, 0, 2
	tone.Priority, tone.Parent = 2, beast
	-- Tout ce qui est faible dans le cri remonte : il reste énorme du début à la fin, sans saturer
	local press = Instance.new("CompressorSoundEffect")
	press.Threshold, press.Ratio, press.Attack, press.Release, press.GainMakeup = -24, 10, 0.005, 0.12, 20
	press.Priority, press.Parent = 1, beast
	beast.Parent = SoundService
	-- Les hurlements placés dans la maison : mêmes basses, sans ce réglage, qui les ramènerait tous contre ton oreille
	house = Instance.new("SoundGroup")
	house.Name = "Howls"
	local deep = Instance.new("EqualizerSoundEffect")
	deep.LowGain, deep.MidGain, deep.HighGain = 6, 1, -2
	deep.Parent = house
	house.Parent = SoundService
	local all = {}
	for i in Sounds.Monster.cry do
		stock[i], turns[i] = {}, i
		for n, bank in BANKS do
			local sound = Sfx.tune(Instance.new("Sound"), Sounds.Monster[bank[1]][i], bank[2])
			sound.Name = "Cry" .. i .. bank[1]
			sound.SoundGroup = beast
			sound.Parent = SoundService
			stock[i][n] = { sound = sound, id = sound.SoundId, full = sound.Volume, start = Cues[string.match(sound.SoundId, "%d+")][1] }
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
	for _ = 1, #turns do -- jamais un cri pas encore chargé : il partirait en retard
		if only or stock[number][1].sound.IsLoaded then
			break
		end
		number = Sfx.pick(turns)
	end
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
	-- Vrai dès que le son sort vraiment (on écoute son volume, pas son horloge) : l'image attend ce moment
	local out, faded, fading = nil, nil, 0
	function cry.heard()
		local now = os.clock()
		if not out then
			local first = cry.sounds[1]
			if (first.IsPlaying and first.PlaybackLoudness > 10) or now - began > 0.6 then
				out = now + Sfx.lag
			end
		end
		return out ~= nil and now >= out
	end
	-- L'ouverture de la bouche, de 0 à 1, au volume exact du cri à cet instant
	local loudest = 1
	function cry.mouth()
		if not cry.heard() then
			return 0
		end
		local now, level = os.clock(), 1
		if faded then
			level = if fading > 0 then math.clamp(1 - (now - faded) / fading, 0, 1) else 0
		end
		if special then -- cri à débloquer : pas de courbe mesurée, on écoute en direct
			local first = cry.sounds[1]
			loudest = math.max(loudest, first.PlaybackLoudness)
			return level * (if loudest > 1 then first.PlaybackLoudness / loudest else 1)
		end
		local at = (now - out) * speed * 20
		local curve = Mouth[number]
		local i = math.floor(at)
		local a = tonumber(string.sub(curve, i + 1, i + 1)) or 0
		local b = tonumber(string.sub(curve, i + 2, i + 2)) or 0
		return level * ((a + (b - a) * (at - i)) / 9) ^ 1.4
	end
	function cry.fade(seconds, final)
		if current == cry then
			current = nil
			TweenService:Create(Sfx.world(), TweenInfo.new(1.8), { Volume = QUIET }):Play()
		elseif cry.done then
			return
		end
		cry.done = true
		faded, fading = os.clock(), seconds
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

-- LE MONSTRE, là où il est : un hurlement et son grondement, dans la maison. Jamais un souffle, jamais un murmure.
function Sfx.howl(part, power)
	Sfx.prepare()
	local lead
	for i, list in { Sounds.Monster.voice, Sounds.Monster.layer } do
		local sound = Sfx.play(list, (if i == 1 then 3.4 else 2.2) * power, part, random:NextNumber(0.62, 0.8), 9)
		sound.SoundGroup = house
		sound.RollOffMinDistance, sound.RollOffMaxDistance = 16, 190
		lead = lead or sound
	end
	return lead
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
