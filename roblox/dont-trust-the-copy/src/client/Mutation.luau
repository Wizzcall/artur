-- Le Double se transforme en monstre.
--   Mutation.scene(...)   une scène parmi cinq, vécue par une victime isolée : elle y survit
--   Mutation.start()      le Double démasqué au procès devient monstre, chez tous les joueurs
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Creature = require(Shared:WaitForChild("Creature"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Music = require(script.Parent:WaitForChild("Music"))

local Mutation = {}

local random = Random.new()
local HUMAN = 0.62 -- taille de la créature qui correspond à un avatar

-- ===== Sons =====
local lastCry = 0
-- Cris à débloquer : { groupe de sons, vitesse } ; sans nom, le cri ordinaire
local CRIES = {
	deep = { Sounds.Monster.cry, 0.64 },
	shrill = { Sounds.Monster.cry, 1.45 },
	beast = { Sounds.Haunt.growl, 0.8 },
	laugh = { Sounds.Haunt.giggle, 0.6 },
}
function Mutation.cry(volume, kind)
	-- Deux couches : un cri de démon et un hurlement, jamais le même démon deux fois de suite
	local special = CRIES[kind or ""]
	local cries, speed = Sounds.Monster.cry, 1
	if special then
		cries, speed = special[1], special[2]
	end
	local pick = random:NextInteger(1, #cries)
	if pick == lastCry then
		pick = pick % #cries + 1
	end
	lastCry = pick
	local layers = {}
	for i, id in { cries[pick], Sounds.Monster.layer[random:NextInteger(1, #Sounds.Monster.layer)] } do
		local sound = Instance.new("Sound")
		sound.SoundId = id
		sound.Volume = volume * (if i == 1 then 1 else 0.7)
		sound.PlaybackSpeed = random:NextNumber(0.9, 1.05) * speed
		local crush = Instance.new("DistortionSoundEffect")
		crush.Level = 0.35
		crush.Parent = sound
		sound.Parent = SoundService
		sound:Play()
		Debris:AddItem(sound, 15)
		table.insert(layers, sound)
	end
	return function(seconds) -- coupe le cri
		for _, sound in layers do
			TweenService:Create(sound, TweenInfo.new(seconds), { Volume = 0 }):Play()
			Debris:AddItem(sound, seconds + 0.1)
		end
	end
end

local function play(list, volume, speed)
	local sound = Instance.new("Sound")
	sound.SoundId = list[random:NextInteger(1, #list)]
	sound.Volume = volume
	sound.PlaybackSpeed = speed or random:NextNumber(0.85, 1.05)
	sound.Parent = SoundService
	sound:Play()
	Debris:AddItem(sound, 6)
	return sound
end

-- Les cris doivent partir à l'instant exact : on les charge à l'avance
function Mutation.preload()
	local list = {}
	for _, group in Sounds.Monster do
		for _, id in group do
			local sound = Instance.new("Sound")
			sound.SoundId = id
			table.insert(list, sound)
		end
	end
	task.spawn(function()
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(list)
		end)
	end)
end

-- ===== Avatar caché seulement chez ce joueur =====
local STAGES = {
	{ "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot", "LowerTorso" },
	{ "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand" },
	{ "UpperTorso" },
	{ "Head" },
}

local function hideAvatar(character, hidden)
	for _, object in character:GetDescendants() do
		if object:IsA("BasePart") or object:IsA("Decal") then
			object.LocalTransparencyModifier = hidden
		elseif object:IsA("BillboardGui") then
			object.Enabled = hidden == 0
		end
	end
end

local function ground(character)
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		return nil
	end
	return root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
end

-- ===== Les scènes =====
-- Cinq mises en scène, une seule chronologie : le serveur fige les deux joueurs `SceneTime`
-- secondes et fait entendre le cri à `SceneCry`. Chaque scène remplit le temps avant le cri.
local HUSH, HIT, DARK, WAKE = 3.6, 4, 5.2, 5.8
-- Noir juste avant le cri : pas partout, sinon on apprend à le sentir venir
local HUSHES = { stand = HUSH, ceiling = 3.82 }
Mutation.map = nil -- la map en cours : elle décide du look du monstre

-- Toujours la grande transformation en premier, puis un sac : aucune scène ne revient
-- avant que les autres soient passées
local STYLES = { "stand", "ceiling", "mirror", "door", "crawl" }
local bag, lastStyle = { "stand" }, nil
function Mutation.nextStyle()
	if RunService:IsStudio() and Config.ForceScene then
		return Config.ForceScene
	end
	if #bag == 0 then
		for i, style in STYLES do
			table.insert(bag, random:NextInteger(1, i), style)
		end
		if bag[#bag] == lastStyle then
			bag[1], bag[#bag] = bag[#bag], bag[1]
		end
	end
	lastStyle = table.remove(bag)
	return lastStyle
end

local function ease(t, from, to) -- 0 avant `from`, 1 après `to`, en douceur
	local k = math.clamp((t - from) / (to - from), 0, 1)
	return k * k * (3 - 2 * k)
end

--[[ Une scène reçoit `s` et renvoie act(t), appelée à chaque image avant le cri :
	s.eyes, s.spot, s.direction, s.distance   d'où tu regardes, où il est, vers toi
	s.look(cible, champ)                      place la caméra
	s.beat(durée)                             battement de noir
	s.at(t, instant)                          vrai une seule fois, à cet instant
	s.piece(...)                              élément de décor, détruit à la fin ]]
local scenes = {}

-- 1. La grande transformation : ses membres cèdent un par un devant toi
function scenes.stand(s)
	local rig = s.rig
	local SEIZE, STAND = 0.8, 2.6
	local stage = 0
	return function(t)
		local wanted = if t < SEIZE then 0 else math.min(#STAGES, math.floor((t - SEIZE) / (STAND - SEIZE) * #STAGES) + 1)
		while stage < wanted do
			stage += 1
			for _, limb in STAGES[stage] do
				Creature.show(rig, limb, true)
			end
			s.beat(0.07)
			play(Sounds.Monster.bone, 1.4)
			if stage == 2 then
				play(Sounds.Monster.flesh, 1)
			end
		end
		if stage > 0 and s.monster.Parent then
			for index, limbs in STAGES do
				for _, limb in limbs do
					local part = s.monster:FindFirstChild(limb)
					if part and part:IsA("BasePart") then
						part.LocalTransparencyModifier = if index <= stage then 1 else 0
					end
				end
			end
			if stage == #STAGES then
				hideAvatar(s.monster, 1)
			end
		end
		-- Il grandit, se redresse, puis se rapproche à chaque battement de noir
		local grown = math.clamp((t - SEIZE) / (STAND - SEIZE), 0, 1)
		local size = HUMAN + (1 - HUMAN) * grown * grown
		if math.abs(rig.size - size) > 0.001 then
			Creature.scale(rig, size)
		end
		local reach = s.distance
		for _, jump in { { STAND + 0.35, 0.7 }, { STAND + 0.7, 0.5 } } do
			if s.at(t, jump[1]) then
				s.beat(0.07)
			end
			if t >= jump[1] then
				reach = math.max(5.5, s.distance * jump[2])
			end
		end
		local shudder = if t < STAND then math.sin(t * 47) * 0.22 * grown + math.sin(t * 31) * 0.1 else 0
		local feet = CFrame.lookAt(s.spot, s.spot + s.direction) + s.direction * (s.distance - reach)
		local slow = math.clamp((t - STAND) / (HUSH - STAND), 0, 1)
		local face = Creature.pose(rig, feet * CFrame.Angles(0, shudder * 0.5, 0), 0, 0, slow * 0.35, 0.15 + shudder + slow * 0.35, 0.1 + slow * 0.5)
		s.light(face + s.direction * 3 - Vector3.new(0, 2.5, 0), 1.2)
		s.look(if stage == 0 then s.spot + Vector3.new(0, 4.4, 0) else face - Vector3.new(0, 0.8, 0), 22 * math.clamp((t - SEIZE) / (HUSH - SEIZE), 0, 1))
	end
end

-- 2. Il disparaît. La pièce est vide. Une goutte tombe : il est au-dessus de toi.
function scenes.ceiling(s)
	local rig = s.rig
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { s.victim, s.monster, rig.model }
	local ahead = s.eyes - s.direction * math.clamp(s.distance, 3, 6)
	local hit = workspace:Raycast(ahead, Vector3.new(0, 30, 0), params)
	local top = Vector3.new(ahead.X, if hit then math.max(hit.Position.Y, s.eyes.Y + 7) else s.eyes.Y + 9, ahead.Z)
	local cling = CFrame.lookAt(top, top + s.direction) * CFrame.Angles(0, 0, math.pi)
	local floor = s.spot.Y
	local drops = {}
	for i, falls in { 1.4, 2 } do
		drops[i] = { at = falls, part = s.piece(Vector3.new(0.14, 0.34, 0.14), CFrame.new(top), Color3.fromRGB(12, 6, 8), Enum.Material.Glass, "round") }
		drops[i].part.Transparency = 1
	end
	return function(t)
		if s.at(t, 0.8) then
			s.beat(0.3)
			play(Sounds.Haunt.rush, 0.8, 1.2)
			hideAvatar(s.monster, 1)
		end
		for _, drop in drops do
			local k = (t - drop.at) / 0.38
			drop.part.Transparency = if k > 0 and k < 1 then 0 else 1
			drop.part.CFrame = CFrame.new(top.X, top.Y - 4 - (top.Y - 4 - floor) * math.clamp(k, 0, 1) ^ 2, top.Z)
			if s.at(t, drop.at + 0.38) then
				play(Sounds.Haunt.drip, 1.6, 0.8)
			end
		end
		if t >= 1.1 then
			for _, limb in Creature.Limbs do
				Creature.show(rig, limb, true)
			end
		end
		if s.at(t, 2.85) then
			play(Sounds.Monster.bone, 1.6)
		end
		if s.at(t, 3.2) then
			play(Sounds.Haunt.growl, 1.3)
		end
		-- Son corps reste à l'envers, mais sa tête pivote pour te regarder à l'endroit
		local snap = ease(t, 2.8, 2.95)
		local face = Creature.crawl(rig, cling, if t > 3.2 then (t - 3.2) * 5 else 0, math.sin(t * 50) * 0.03, 0.1 + 0.6 * ease(t, 3, 3.5), math.pi * snap)
		local level = s.eyes - s.direction * 10
		if t < 2.25 then -- ta lampe balaie une pièce vide
			s.light(s.eyes - s.direction * 3.5 + s.direction:Cross(Vector3.new(0, 1, 0)) * math.sin((t - 0.8) * 2.6) * 2.5, 2.2)
		else
			s.light(face + s.direction * 2.6 - Vector3.new(0, 2, 0), 0.25 + 0.9 * ease(t, 2.3, 2.7))
		end
		if t < 0.8 then
			s.look(s.spot + Vector3.new(0, 4.4, 0), 0)
		else
			-- Tu cherches où il est passé, puis tu lèves les yeux
			local side = s.direction:Cross(Vector3.new(0, 1, 0)) * math.sin((t - 0.8) * 2.6) * 3.4 * (1 - ease(t, 1.9, 2.2))
			local down = Vector3.new(0, -3 * ease(t, 1.6, 1.9), 0)
			s.look((level + side + down):Lerp(face, ease(t, 2.2, 2.8)), 24 * ease(t, 2.8, 3.5))
		end
	end
end

-- 5. Il tombe à quatre pattes et vient vers toi par à-coups
function scenes.crawl(s)
	local rig = s.rig
	local jumps = { { 1.4, 0.8 }, { 1.85, 0.62 }, { 2.25, 0.46 }, { 2.55, 0.32 }, { 2.8, 0.2 } }
	local flat = CFrame.lookAt(s.spot, s.spot + s.direction)
	return function(t)
		if s.at(t, 0.75) then
			s.beat(0.14)
			play(Sounds.Monster.bone, 1.6)
			play(Sounds.Monster.flesh, 1)
			hideAvatar(s.monster, 1)
			for _, limb in Creature.Limbs do
				Creature.show(rig, limb, true)
			end
		end
		-- Noir. Plus rien devant toi. Son souffle est à côté.
		if s.at(t, 3.1) then
			s.beat(0.22)
			for _, limb in Creature.Limbs do
				Creature.show(rig, limb, false)
			end
			s.attack = s.side()
			play(Sounds.Haunt.breath, 1.3, 1.15)
		end
		local reach, count = s.distance, 0
		for i, jump in jumps do
			if s.at(t, jump[1]) then
				s.beat(0.06)
				play(Sounds.Monster.bone, 1.1 + i * 0.1)
				play(Sounds.Haunt.run, 1)
			end
			if t >= jump[1] then
				reach, count = math.max(6 - i * 0.12, s.distance * jump[2]), i
			end
		end
		-- Figé entre deux bonds : seule sa tête tressaille
		local twitch = if math.sin(t * 9) > 0.6 then math.sin(t * 70) * 0.25 else 0
		local face = Creature.crawl(rig, flat + s.direction * (s.distance - reach), count * 2.2 + 0.6, 0.2 + twitch, 0.15 + count * 0.12)
		if t < 3.1 then
			s.light(face + s.direction * 2.6 + Vector3.new(0, 1, 0), 1.1)
		else
			s.light(s.eyes - s.direction * 3.5, 2)
		end
		local up = s.spot + Vector3.new(0, 4.4, 0)
		s.look(if t < 0.75 then up else up:Lerp(face, ease(t, 0.75, 1.1)), 16 * ease(t, 1, 3) * (1 - ease(t, 3.1, 3.2)))
	end
end

-- Plateau à part, loin au-dessus de la map : un mur percé, et le noir derrière.
-- La scène y a toujours la place, quelle que soit la pièce où tu te trouvais.
local function buildSet(s, wallZ, width, bottom, height)
	local floor = s.eyes.Y + 400 - 4.7
	local origin = CFrame.new(s.eyes.X, floor, s.eyes.Z)
	local M = Enum.Material
	-- Mêmes murs et même sol que la pièce où tu étais : tu ne vois pas que le décor a changé
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace:FindFirstChild("Map") }
	local function surface(direction, color, material)
		local hit = workspace:Raycast(s.eyes, direction, params)
		local part = hit and hit.Instance
		if part and part:IsA("BasePart") and part.Transparency < 0.1 then
			return part.Color, part.Material
		end
		return color, material
	end
	local wall, wallMaterial = surface(Vector3.new(0, 0, -60), Color3.fromRGB(58, 44, 42), M.WoodPlanks)
	local wood, floorMaterial = surface(Vector3.new(0, -12, 0), Color3.fromRGB(40, 27, 21), M.WoodPlanks)
	local void = Color3.fromRGB(9, 8, 11)
	local function put(x, y, z, sx, sy, sz, color, material)
		return s.piece(Vector3.new(sx, sy, sz), origin * CFrame.new(x, y, z), color, material)
	end
	put(0, -0.5, 0, 16, 1, 16, wood, floorMaterial)
	put(0, -0.5, wallZ - 8, 16, 1, 16, void, floorMaterial)
	put(0, 12.5, -4, 16, 1, 32, void, M.SmoothPlastic)
	put(0, 6, wallZ - 14, 16, 14, 1, void, M.SmoothPlastic)
	put(0, 6, 9, 16, 14, 1, wall, wallMaterial)
	put(0, -0.5, 6, 16, 0.98, 8, wood, floorMaterial)
	for _, side in { -1, 1 } do
		put(side * 7, 6, -4, 1, 14, 32, wall, wallMaterial)
		local w = 7 - width / 2
		put(side * (width / 2 + w / 2), 6, wallZ, w, 12, 0.6, wall, wallMaterial)
		put(side * (width / 2 + w / 2), 0.5, wallZ + 0.36, w, 1, 0.2, wood:Lerp(void, 0.4), M.Wood)
	end
	local top = bottom + height
	put(0, (top + 12) / 2, wallZ, width, 12 - top, 0.6, wall, wallMaterial)
	if bottom > 0 then
		put(0, bottom / 2, wallZ, width, bottom, 0.6, wall, wallMaterial)
	end
	s.eyes = origin * Vector3.new(0, 4.7, 0)
	s.direction = Vector3.new(0, 0, 1)
	return origin, put
end

-- 3. Ton propre reflet. Puis il bouge sans toi.
function scenes.mirror(s)
	local rig, home = s.rig, s.spot + Vector3.new(0, 4.4, 0)
	local origin, put, reflection, glass, tall
	local cracks = {}
	local function build()
		origin, put = buildSet(s, -4.2, 4.2, 0.9, 7.6)
		local old, edge, M = Color3.fromRGB(44, 33, 27), Color3.fromRGB(92, 76, 52), Enum.Material
		for _, side in { -1, 1 } do
			-- Cadre large et noirci, avec un filet de vieux laiton à l'intérieur
			put(side * 2.35, 4.7, -3.8, 0.7, 8.6, 0.4, old, M.Wood)
			put(side * 2.62, 4.7, -3.62, 0.16, 8.9, 0.3, old, M.Wood)
			put(side * 2.04, 4.7, -3.66, 0.07, 7.6, 0.2, edge, M.CorrodedMetal)
			put(0, 4.7 + side * 4.1, -3.8, 5.4, 0.7, 0.4, old, M.Wood)
			put(0, 4.7 + side * 4.38, -3.62, 5.6, 0.16, 0.3, old, M.Wood)
			put(0, 4.7 + side * 3.78, -3.66, 4.1, 0.07, 0.2, edge, M.CorrodedMetal)
		end
		-- Fêlures : le verre était déjà abîmé
		for _, crack in { { -1.5, 7.4, 0.7, 1.7 }, { -1.1, 6.9, -0.5, 1.2 }, { 1.6, 2.2, 0.4, 1.4 } } do
			cracks[#cracks + 1] = s.piece(Vector3.new(0.02, crack[4], 0.02), origin * CFrame.new(crack[1], crack[2], -4.02) * CFrame.Angles(0, 0, crack[3]), Color3.fromRGB(88, 98, 106), M.Glass)
		end
		glass = put(0, 4.7, -4.1, 4.2, 7.6, 0.05, Color3.fromRGB(150, 175, 190), M.Glass)
		glass.Transparency = 0.9
		-- Le « reflet » est ta copie, posée derrière le cadre
		tall = s.victimRoot.Position.Y - s.ground.Y
		local kept = s.victim.Archivable
		s.victim.Archivable = true
		local ok, copy = pcall(function()
			return s.victim:Clone()
		end)
		s.victim.Archivable = kept
		if ok and copy then
			for _, object in copy:GetDescendants() do
				if object:IsA("BasePart") then
					object.Anchored = object.Name == "HumanoidRootPart"
					object.CanCollide = false
					object.LocalTransparencyModifier = 0
				elseif object:IsA("LuaSourceContainer") or object:IsA("BillboardGui") or object:IsA("Light") or object:IsA("Sound") then
					object:Destroy()
				end
			end
			copy.Parent = rig.model
			reflection = copy
		end
	end
	local function standing(away)
		local at = origin * CFrame.new(0, tall, -away)
		return CFrame.lookAt(at.Position, at.Position + s.direction)
	end
	-- Au cri, la vitre éclate et les morceaux te passent au ras du visage
	local shards = {}
	function s.after(t)
		if #shards == 0 and origin then
			glass.Transparency = 1
			for _, crack in cracks do
				crack.Transparency = 1
			end
			for i = 1, 16 do
				local size = Vector3.new(random:NextNumber(0.1, 0.5), random:NextNumber(0.2, 0.8), 0.04)
				local part = s.piece(size, origin * CFrame.new(random:NextNumber(-1.9, 1.9), random:NextNumber(2, 8), -4), Color3.fromRGB(170, 195, 210), Enum.Material.Glass)
				part.Transparency = 0.35
				shards[i] = { part = part, from = part.CFrame, push = Vector3.new(random:NextNumber(-5, 5), random:NextNumber(-1, 4), random:NextNumber(9, 16)), spin = random:NextNumber(-14, 14) }
			end
		end
		for _, shard in shards do
			local at = shard.from + shard.push * t - Vector3.new(0, 9 * t * t, 0)
			shard.part.CFrame = at * CFrame.Angles(shard.spin * t, shard.spin * t * 0.6, 0)
		end
	end
	return function(t)
		if t < 0.5 then
			s.look(home, 0)
			return
		end
		if s.at(t, 0.5) then
			s.beat(0.3)
			build()
		end
		local away = if t < 1.75 then 8.4 elseif t < 2.25 then 7 else 6
		if s.at(t, 1.75) or s.at(t, 2.25) then
			play(Sounds.Haunt.run, 1.1, 0.7) -- il avance. Toi, tu n'as pas bougé.
		end
		if s.at(t, 2.25) then
			s.beat(0.05)
		end
		if s.at(t, 2.65) then
			s.beat(0.16)
			play(Sounds.Monster.bone, 1.6)
			play(Sounds.Monster.flesh, 1.1)
			if reflection then
				reflection:Destroy()
				reflection = nil
			end
			for _, limb in Creature.Limbs do
				Creature.show(rig, limb, true)
			end
			Creature.scale(rig, 0.8)
		end
		if s.at(t, 3.15) then
			s.beat(0.05)
			play(Sounds.Haunt.growl, 1.3)
		end
		if reflection then
			local lean = 0.14 * ease(t, 1.3, 1.6) -- la tête penche, pas la tienne
			reflection:PivotTo(standing(away) * CFrame.Angles(0, 0, lean))
		end
		if t >= 2.65 then
			away = if t < 3.15 then 7 else 5.6
			local at = origin * Vector3.new(0, 0, -away)
			Creature.pose(rig, CFrame.lookAt(at, at + s.direction), 0, 0, 0.5 * ease(t, 3.1, 3.5), 0.15 + 0.3 * ease(t, 3, 3.5), 0.1 + 0.6 * ease(t, 3, 3.5))
		end
		s.light(origin * Vector3.new(0, 6.4, -1.4), 1.1 - 0.4 * ease(t, 2.6, 2.7))
		s.look(origin * Vector3.new(0, 4.9 + 1.5 * ease(t, 2.65, 3), -6), 18 * ease(t, 0.8, 3.5), true)
	end
end

-- 4. On frappe. Il est derrière la porte. Puis il n'y est plus. Tu te retournes.
function scenes.door(s)
	local rig, home = s.rig, s.spot + Vector3.new(0, 4.4, 0)
	local origin, leaf
	local function build()
		local put
		origin, put = buildSet(s, -5.4, 4.6, 0, 9.4)
		local M = Enum.Material
		-- La porte ressemble à celles de la map
		local map = workspace:FindFirstChild("Map")
		local model = map and map:FindFirstChild("DoorLeaf", true)
		local color = if model then model.Color else Color3.fromRGB(70, 46, 34)
		local trim = color:Lerp(Color3.new(0, 0, 0), 0.4)
		for _, side in { -1, 1 } do
			put(side * 2.55, 4.8, -5.2, 0.5, 9.8, 1, trim, M.Wood)
		end
		put(0, 9.6, -5.2, 5.6, 0.5, 1, trim, M.Wood)
		leaf = {}
		local function part(x, y, z, sx, sy, sz, tone, material)
			table.insert(leaf, { part = put(0, 0, 0, sx, sy, sz, tone, material), offset = CFrame.new(x, y, z) })
		end
		part(2.3, 4.7, 0, 4.5, 9.3, 0.3, color, if model then model.Material else M.Wood)
		for _, y in { 2.5, 6.9 } do
			part(2.3, y, 0.18, 3.1, 3.4, 0.12, trim, M.Wood)
			part(2.3, y, 0.24, 2.6, 2.9, 0.1, color, M.Wood)
		end
		part(4.15, 4.5, 0.2, 0.34, 0.9, 0.06, Color3.fromRGB(70, 62, 50), M.CorrodedMetal)
		local knob = s.piece(Vector3.new(0.3, 0.3, 0.3), CFrame.new(), Color3.fromRGB(96, 82, 58), M.Metal, "round")
		table.insert(leaf, { part = knob, offset = CFrame.new(4.15, 4.6, 0.36) })
		Creature.scale(rig, 0.92)
	end
	return function(t)
		if t < 0.5 then
			s.look(home, 0)
			return
		end
		if s.at(t, 0.5) then
			s.beat(0.3)
			build()
		end
		if s.at(t, 0.85) then
			play(Sounds.Haunt.knock, 1.6)
		end
		if s.at(t, 1.35) then
			play(Sounds.Haunt.handle, 1.2)
		end
		if s.at(t, 1.55) then
			play(Sounds.Door.open, 1.4, 0.75)
			for _, limb in Creature.Limbs do
				Creature.show(rig, limb, true)
			end
		end
		if s.at(t, 2.6) then
			play(Sounds.Monster.bone, 1.4)
		end
		if s.at(t, 2.9) then -- un battement de noir : le seuil est vide
			s.beat(0.16)
			for _, limb in Creature.Limbs do
				Creature.show(rig, limb, false)
			end
			s.attack = -s.direction
		end
		if s.at(t, 3.3) then
			play(Sounds.Haunt.breath, 1.5, 0.75)
		end
		-- Le battant s'ouvre vers toi, charnière à gauche
		local swing = -1.75 * ease(t, 1.55, 2.3)
		local hinge = origin * CFrame.new(-2.3, 0, -5.3) * CFrame.Angles(0, swing, 0)
		for _, piece in leaf do
			piece.part.CFrame = hinge * piece.offset
		end
		-- Immobile dans le noir : on voit d'abord ses yeux, puis sa tête se penche d'un coup
		local at = origin * Vector3.new(0.2, 0, -8.8)
		Creature.pose(rig, CFrame.lookAt(at, at + s.direction), 0, 0, 0, 0.04 + 0.6 * ease(t, 2.6, 2.68), 0.05 + 0.4 * ease(t, 2.65, 2.85))
		if t < 3.45 then
			s.light(origin * Vector3.new(0, 5.6, -1.5 - 1.7 * ease(t, 2.3, 2.6)), 0.55 + 0.75 * ease(t, 2.3, 2.6))
			s.look(origin * Vector3.new(0, 4.9 + 2 * ease(t, 1.8, 2.5) * (1 - ease(t, 3, 3.3)), -8), 20 * ease(t, 0.8, 2.8) * (1 - ease(t, 2.9, 3.1)), true)
		else -- tu te retournes, lentement
			local turn = math.pi * ease(t, 3.4, 4.05)
			local view = Vector3.new(math.sin(turn), 0, -math.cos(turn))
			s.light(s.eyes + view * 2.2, 1.1)
			s.look(s.eyes + view * 8, 0, true)
		end
	end
end

local playing = false
function Mutation.busy()
	return playing
end

-- skin = { look, cry } : le monstre choisi par le Double, s'il est déjà connu
function Mutation.scene(gui, monster, done, style, skin)
	local victim = Players.LocalPlayer.Character
	local victimRoot = victim and victim:FindFirstChild("HumanoidRootPart")
	local spot = monster and ground(monster)
	if playing or not victimRoot or not spot then
		return false
	end
	playing = true
	local camera = workspace.CurrentCamera
	local before, beforeView = camera.CFrame, camera.FieldOfView
	local eyes = victimRoot.Position + Vector3.new(0, 1.7, 0)
	local toward = (Vector3.new(eyes.X, 0, eyes.Z) - Vector3.new(spot.X, 0, spot.Z))
	local distance = toward.Magnitude
	local direction = if distance > 0.1 then toward.Unit else Vector3.new(0, 0, 1)
	if distance < 4 then -- collé à toi : on le recule, sinon la caméra serait dans son torse
		distance = 4
		spot = Vector3.new(eyes.X, spot.Y, eyes.Z) - direction * distance
	end

	local black = Instance.new("Frame")
	black.Size = UDim2.fromScale(1, 1)
	black.BackgroundColor3 = Color3.new(0, 0, 0)
	black.BackgroundTransparency = 1
	black.BorderSizePixel = 0
	black.ZIndex = 70
	black.Parent = gui
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Parent = Lighting
	TweenService:Create(grade, TweenInfo.new(0.8), { Brightness = -0.12, Saturation = -0.7, Contrast = 0.35 }):Play()
	Music.duck(true)
	play(Sounds.Haunt.breath, 1, 0.8)

	local rig = Creature.build(skin and skin.look or Mutation.map or "stalker")
	for _, limb in Creature.Limbs do
		Creature.show(rig, limb, false)
	end
	rig.model.Parent = camera
	-- Une lumière froide, rasante, qui suit le visage
	local lampHolder = Instance.new("Part")
	lampHolder.Name = "SceneLight"
	lampHolder.Anchored, lampHolder.CanCollide, lampHolder.CanQuery = true, false, false
	lampHolder.Transparency, lampHolder.Size = 1, Vector3.one * 0.1
	lampHolder.Parent = rig.model
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Brightness = Color3.fromRGB(205, 220, 255), 16, 1.2
	lamp.Shadows = true
	lamp.Parent = lampHolder

	local start, now, blackUntil = os.clock(), 0, 0
	local shoutOff
	local connection
	local fired = {}
	local s = {
		rig = rig,
		victim = victim,
		victimRoot = victimRoot,
		ground = ground(victim) or victimRoot.Position,
		monster = monster,
		eyes = eyes,
		spot = spot,
		direction = direction,
		distance = distance,
	}
	function s.beat(seconds)
		blackUntil = math.max(blackUntil, now + seconds)
	end
	function s.at(t, instant)
		if t < instant or fired[instant] then
			return fired[instant] == t -- plusieurs effets peuvent partager le même instant
		end
		fired[instant] = t
		return true
	end
	function s.light(position, brightness)
		lampHolder.Position = position
		lamp.Brightness = brightness
	end
	function s.look(target, zoom, cut)
		local aim = CFrame.lookAt(s.eyes, target)
		local turn = math.clamp(now / 0.55, 0, 1)
		camera.CFrame = if turn < 1 and not cut
			then before:Lerp(aim, 1 - (1 - turn) ^ 3)
			else aim * CFrame.Angles(random:NextNumber(-1, 1) * 0.003, random:NextNumber(-1, 1) * 0.003, 0)
		camera.FieldOfView = beforeView - zoom
	end
	function s.piece(size, cframe, color, material, shape)
		local part = Instance.new("Part")
		part.Name = "Set"
		part.Size = size
		part.CFrame = cframe
		part.Color = color
		part.Material = material
		part.Transparency = 0
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		if shape == "round" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		part.Parent = rig.model
		return part
	end

	local function finish()
		connection:Disconnect()
		rig.model:Destroy()
		grade:Destroy()
		black:Destroy()
		if monster.Parent then
			hideAvatar(monster, 0)
		end
		if victim.Parent then
			hideAvatar(victim, 0)
		end
		camera.FieldOfView = beforeView
		camera.CameraType = Enum.CameraType.Custom
		Music.duck(false)
		playing = false
		-- Sonné : vision trouble et jambes lourdes, quelques secondes
		local blur = Instance.new("BlurEffect")
		blur.Size = 16
		blur.Parent = Lighting
		TweenService:Create(blur, TweenInfo.new(Config.StunTime), { Size = 0 }):Play()
		Debris:AddItem(blur, Config.StunTime)
		local humanoid = victim:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = 8
			task.delay(Config.StunTime, function()
				humanoid.WalkSpeed = 16
			end)
		end
		done()
	end

	-- Le côté le plus dégagé : il surgit de là
	function s.side()
		local right = s.direction:Cross(Vector3.new(0, 1, 0))
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { s.victim, s.monster, rig.model }
		local best, room = s.direction, 5
		for _, way in { right, -right } do
			local hit = workspace:Raycast(s.eyes, way * 9, params)
			local free = if hit then (hit.Position - s.eyes).Magnitude else 9
			if free > room then
				best, room = -way, free
			end
		end
		return best
	end

	style = style or Mutation.nextStyle()
	local act = (scenes[style] or scenes.stand)(s)

	-- Le cri : son visage, à quelques centimètres. Chaque scène le fait arriver d'ailleurs :
	-- de face, du plafond la tête en bas, de côté, à travers la vitre, ou dans ton dos.
	local upside = style == "ceiling"
	local whip = nil -- d'où part la caméra quand il n'est pas devant toi
	local function attack(t)
		local toward = s.attack or s.direction
		if not shoutOff then
			whip = if s.attack then camera.CFrame else nil
			shoutOff = Mutation.cry(2.4, skin and skin.cry)
			hideAvatar(monster, 1)
			for _, limb in Creature.Limbs do
				Creature.show(rig, limb, true)
			end
			Creature.scale(rig, 1)
			if style == "mirror" then
				play(Sounds.Haunt.glass, 1.4)
			end
		end
		local rush = math.clamp((t - HIT) / 0.12, 0, 1)
		local near = 4 - 1.5 * rush - 0.5 * math.clamp((t - HIT) / (DARK - HIT), 0, 1)
		local base = Vector3.new(s.eyes.X, s.eyes.Y - 4.7, s.eyes.Z) - toward * near
		local pose = CFrame.lookAt(base, base + toward) * CFrame.Angles(0, 0, if upside then math.pi else 0)
		local jitter = random:NextNumber(-1, 1)
		local face = Creature.pose(rig, pose, 0, 0, 1, 0.05 + jitter * 0.09, 1)
		-- Il se met à hauteur de tes yeux ; il jaillit d'en bas s'il rampait, d'en haut s'il était au plafond
		local from = if upside then 4 else 0
		local lower = pose + Vector3.new(0, s.eyes.Y - face.Y + (if upside then -0.35 else 0.35) + from * (1 - rush), 0) - toward * (face - base):Dot(toward)
		face = Creature.pose(rig, lower, 0, 0, 1, 0.05 + jitter * 0.09, 1)
		if s.after then
			s.after(t - HIT)
		end
		s.light(face + toward * 1.8 - Vector3.new(0, 1.5, 0), random:NextNumber(0.9, 1.7))
		local quake = 0.09
		camera.FieldOfView = 64
		local aim = CFrame.lookAt(s.eyes, face - Vector3.new(0, if upside then -0.35 else 0.35, 0))
		if whip and t < HIT + 0.1 then
			aim = whip:Lerp(aim, (t - HIT) / 0.1)
		end
		camera.CFrame = aim
			* CFrame.new(random:NextNumber(-quake, quake), random:NextNumber(-quake, quake), 0)
			* CFrame.Angles(0, 0, random:NextNumber(-quake, quake))
	end

	local function step()
		local t = os.clock() - start
		now = t
		if t >= WAKE + 0.5 or not victim.Parent or not victimRoot.Parent then
			finish()
			return
		end
		camera.CameraType = Enum.CameraType.Scriptable
		hideAvatar(victim, 1)
		if t < HIT then
			act(t)
			-- Un court silence dans le noir total, juste avant le cri
			black.BackgroundTransparency = if t >= (HUSHES[style] or HIT) or t < blackUntil then 0 else 1
		elseif t < DARK then
			attack(t)
			black.BackgroundTransparency = 1
		else
			if shoutOff then
				shoutOff(0.12)
				shoutOff = nil
				play(Sounds.Haunt.breath, 1.2, 1.1)
				rig.model.Parent = nil
				if monster.Parent then
					hideAvatar(monster, 0)
				end
			end
			-- Au réveil, il a de nouveau son visage volé. Il te regarde.
			camera.FieldOfView = beforeView
			camera.CFrame = CFrame.lookAt(eyes, spot + Vector3.new(0, 4.4, 0))
			black.BackgroundTransparency = if t < WAKE then 0 else (t - WAKE) / 0.5
		end
	end

	connection = RunService.RenderStepped:Connect(function()
		local ok, message = pcall(step)
		if not ok then
			warn("Scène interrompue : " .. tostring(message))
			finish()
		end
	end)
	return true
end

-- Studio seulement : rejoue une scène avec un mannequin, sans lancer de partie
function Mutation.rehearse(gui, style)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if playing or not root or not RunService:IsStudio() then
		return false
	end
	local kept = character.Archivable
	character.Archivable = true
	local double = character:Clone()
	character.Archivable = kept
	for _, object in double:GetDescendants() do
		if object:IsA("BasePart") then
			object.Anchored, object.CanCollide = true, false
		elseif object:IsA("LuaSourceContainer") then
			object:Destroy()
		end
	end
	double:PivotTo(root.CFrame * CFrame.new(0, 0, -11) * CFrame.Angles(0, math.pi, 0))
	double.Parent = workspace
	local anchored, map = root.Anchored, Mutation.map
	root.Anchored = true
	Mutation.map = map or Config.Maps[random:NextInteger(1, #Config.Maps)]
	local started = Mutation.scene(gui, double, function()
		root.Anchored = anchored
		Mutation.map = map
		double:Destroy()
	end, style)
	if not started then
		root.Anchored = anchored
		Mutation.map = map
		double:Destroy()
	end
	return started
end

-- ===== Le Double démasqué =====
local worn = {}
local function wear(character)
	if worn[character] then
		return
	end
	local rig = Creature.build(character:GetAttribute("MonsterLook") or Mutation.map or "shadow")
	Creature.scale(rig, 0.9)
	rig.model.Parent = workspace.CurrentCamera
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = Color3.fromRGB(255, 40, 30), 12, 2
	light.Parent = rig.limbs.UpperTorso[1].part
	local start = os.clock()
	worn[character] = RunService.RenderStepped:Connect(function()
		local spot = ground(character)
		if not spot or not character.Parent or not character:GetAttribute("Monster") then
			worn[character]:Disconnect()
			worn[character] = nil
			rig.model:Destroy()
			if character.Parent then
				hideAvatar(character, 0)
			end
			return
		end
		hideAvatar(character, 1)
		local t = os.clock() - start
		local look = character.HumanoidRootPart.CFrame.LookVector * Vector3.new(1, 0, 1)
		local roar = math.clamp(t * 3, 0, 1) * math.clamp(3 - t, 0.25, 1)
		Creature.pose(rig, CFrame.lookAt(spot, spot + look), 0, 0, roar * 0.8, 0.15 + math.sin(t * 40) * 0.08 * roar, roar)
	end)
	Mutation.cry(1.3, character:GetAttribute("MonsterCry"))
end

function Mutation.start()
	Mutation.preload()
	local function watch(model)
		if not model:IsA("Model") then
			return
		end
		model:GetAttributeChangedSignal("Monster"):Connect(function()
			if model:GetAttribute("Monster") then
				wear(model)
			end
		end)
	end
	workspace.ChildAdded:Connect(watch)
	for _, child in workspace:GetChildren() do
		watch(child)
	end
end

return Mutation
