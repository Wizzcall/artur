-- Pont entre les règles (Round) et Roblox : avatars, téléportations, lumières, fusibles.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Sounds = require(ReplicatedStorage.Shared.Sounds)
local Sfx = require(ReplicatedStorage.Shared.Sfx)
local Badges = require(script.Parent.Badges)
local Blood = require(script.Parent.Blood)
local Data = require(script.Parent.Data)
local MapBuilder = require(script.Parent.MapBuilder)

local Stalker = require(script.Parent.Stalker)
local Themes = require(script.Parent.Themes)
local Voice = require(script.Parent.Voice)

local World = {}
World.__index = World

-- Les fantômes traversent les portes et les vivants : ils ne peuvent ni les pousser, ni les gêner
local PhysicsService = game:GetService("PhysicsService")
for _, name in { "Ghost", "Body", "Door" } do
	PhysicsService:RegisterCollisionGroup(name)
end
for _, name in { "Ghost", "Body", "Door" } do
	PhysicsService:CollisionGroupSetCollidable("Ghost", name, false)
end

-- Range tout le personnage, et ce qu'on lui ajoutera, dans un groupe
local function grouped(model, name)
	local function sort(object)
		if object:IsA("BasePart") then
			object.CollisionGroup = name
		end
	end
	model.DescendantAdded:Connect(sort)
	for _, object in model:GetDescendants() do
		sort(object)
	end
end

function World.new(map, remote)
	local self = setmetatable({}, World)
	self.map = map
	self.remote = remote
	self.round = nil
	self.rng = Random.new()
	self.riders = {} -- les monstres joués en ce moment : participant -> { point, up, cry }
	self.lightMode = "warm"
	self.sabotageToken = 0
	self.fuses = {}
	self.sounds = {}
	for name, list in Sounds.Global do
		self.sounds[name] = {}
		for _, id in list do
			local sound = Instance.new("Sound")
			sound.Name = name
			Sfx.tune(sound, id, 0.8)
			sound.Parent = SoundService
			table.insert(self.sounds[name], sound)
		end
	end
	self.traps = {}
	self.nextTrap = 0
	return self
end

local function root(p)
	return p.model and p.model:FindFirstChild("HumanoidRootPart")
end

-- Distance à plat, infinie d'un étage à l'autre
local function flat(a, b)
	return if math.abs(a.Y - b.Y) > 9 then math.huge else ((a - b) * Vector3.new(1, 0, 1)).Magnitude
end

-- Hauteur du sol sous les pieds
local function groundOf(r)
	local y = r.Position.Y
	return if y < -10 then -14.88 elseif y > -0.5 then 0.12 else y - 2.9 -- entre les deux : l'escalier
end

local function humanoid(p)
	return p.model and p.model:FindFirstChildOfClass("Humanoid")
end

World.root = root
World.humanoid = humanoid

-- ===== Temps et réseau =====
function World:now()
	return workspace:GetServerTimeNow()
end

function World:wait(seconds)
	task.wait(seconds)
end

function World:send(p, kind, payload)
	if p == nil then
		self.remote:FireAllClients(kind, payload)
	elseif p.player and p.player.Parent then
		self.remote:FireClient(p.player, kind, payload)
	end
end

function World:sound(name)
	local list = self.sounds[name]
	if list then
		list[self.rng:NextInteger(1, #list)]:Play()
	end
end

-- Son placé dans le décor, entendu par tous ceux qui sont assez près
function World:soundAt(part, list, volume, distance)
	local sound = Sfx.tune(Instance.new("Sound"), Sfx.pick(list), volume)
	sound.RollOffMinDistance = 10
	sound.RollOffMaxDistance = distance or 90
	sound.Parent = part
	sound:Play()
	Debris:AddItem(sound, 12)
end

-- Cri localisé dans une pièce : vraie mort ou faux cri, c'est indiscernable
function World:scream(p)
	local r = root(p)
	if not r then
		return
	end
	local holder = Instance.new("Part")
	holder.Name = "Scream"
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.Transparency = 1
	holder.Size = Vector3.one
	holder.Position = self:_nearestRoom(r.Position).center + Vector3.new(0, 6, 0)
	holder.Parent = workspace
	self.lastScream = { position = r.Position, at = self:now() } -- les bots proches s'enfuient
	-- On pioche dans un sac : aucun cri ne revient avant que tous soient passés
	if not self.screams or #self.screams == 0 then
		self.screams = Rules.shuffle(self.rng, Sounds.Scream)
	end
	self:soundAt(holder, { table.remove(self.screams) }, 2.1, 180)
	Debris:AddItem(holder, 12)
end

-- Bloque la porte la plus proche ; faux s'il n'y en a pas
function World:lockDoor(p)
	local r = root(p)
	if not r then
		return false
	end
	local door, best = nil, Config.LockRange
	for _, candidate in self.arena.doors do
		local distance = flat(candidate.center, r.Position)
		if distance <= best and not candidate.locked then
			door, best = candidate, distance
		end
	end
	if not door then
		return false
	end
	self:_lock(door, Config.LockTime)
	return true
end

function World:_lock(door, seconds)
	self:setDoor(door, false, true)
	door.locked = true
	door.prompt.Enabled = false
	self:soundAt(door.handle, Sounds.Door.lock, 1.2, 140)
	for _, leaf in door.leaves do
		local glow = Instance.new("Highlight")
		glow.FillColor = Color3.fromRGB(200, 0, 0)
		glow.FillTransparency = 0.75
		glow.OutlineColor = Color3.fromRGB(255, 30, 30)
		glow.DepthMode = Enum.HighlightDepthMode.Occluded
		glow.Parent = leaf.part
		Debris:AddItem(glow, seconds)
	end
	door.lockId = (door.lockId or 0) + 1
	local id = door.lockId
	task.delay(seconds, function()
		if door.lockId == id then
			door.locked = false
			door.prompt.Enabled = true
		end
	end)
end

-- ===== Portes =====
local DOOR_SWING = TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local DOOR_SLAM = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

function World:setDoor(door, open, silent)
	if door.locked or door.open == open then
		return false
	end
	door.open = open
	door.moves = (door.moves or 0) + 1
	door.prompt:SetAttribute("ActionKey", if open then "prompt.close" else "prompt.open")
	for _, leaf in door.leaves do
		leaf.part.CanCollide = not open -- un battant ouvert ne coince personne
		TweenService:Create(leaf.part, if open or not silent then DOOR_SWING else DOOR_SLAM, { CFrame = if open then leaf.open else leaf.closed }):Play()
	end
	if not silent then
		self:soundAt(door.handle, if open then Sounds.Door.open else Sounds.Door.close, 0.9, 80)
	end
	if open then
		self:_closeLater(door, door.moves)
	end
	return true
end

-- La Bête enfonce une porte, même verrouillée : elle s'ouvre d'un coup, et toute la maison l'entend
function World:smash(door)
	if door.open then
		return
	end
	if door.locked then
		door.locked = false
		door.lockId = (door.lockId or 0) + 1 -- la fin du verrou ne concerne plus personne
		door.prompt.Enabled = true
		for _, leaf in door.leaves do
			local glow = leaf.part:FindFirstChildOfClass("Highlight")
			if glow then
				glow:Destroy()
			end
		end
	end
	self:setDoor(door, true, true)
	self:soundAt(door.handle, Sounds.Haunt.knock, 6, 170)
	self:soundAt(door.handle, Sounds.Door.close, 3, 120)
end

-- Les deux pièces de part et d'autre d'une porte, celle du joueur en premier
function World:_sides(door, p)
	local rooms = table.clone(self.arena.rooms)
	table.sort(rooms, function(a, b)
		return ((a.center - door.center) * Vector3.new(1, 3, 1)).Magnitude < ((b.center - door.center) * Vector3.new(1, 3, 1)).Magnitude
	end)
	local mine = self:room(p)
	return { mine, if rooms[1].key == mine then rooms[2].key else rooms[1].key }
end

function World:_closeLater(door, move)
	task.delay(Config.DoorCloseTime, function()
		if door.moves ~= move or not door.handle.Parent then
			return
		end
		for _, p in self.round and self.round:living() or {} do
			local r = root(p)
			if r and flat(r.Position, door.center) < 6 then
				self:_closeLater(door, move) -- quelqu'un est dans le passage
				return
			end
		end
		self:setDoor(door, false)
	end)
end

-- Un bot ouvre la porte devant lui
function World:openNear(p)
	local r = root(p)
	for _, door in self.arena.doors do
		if r and not door.open and flat(r.Position, door.center) < 6 then
			if self:setDoor(door, true) and self.round then
				self.round:usedDoor(p, self:_sides(door, p))
			end
		end
	end
end

function World:_buildDoors()
	local arena = self.arena
	for _, door in arena.doors do
		local prompt = Instance.new("ProximityPrompt")
		prompt:SetAttribute("ActionKey", "prompt.open")
		prompt:SetAttribute("ObjectKey", "prompt.door")
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 8
		prompt.RequiresLineOfSight = false
		prompt.Parent = door.handle
		door.prompt = prompt
		for _, leaf in door.leaves do
			leaf.part.CollisionGroup = "Door"
		end
		prompt.Triggered:Connect(function(player)
			local p = self:_participant(player)
			if p and self.round:beastFree(p) and p.beast then
				if door.locked or not door.open then
					self:smash(door)
				else
					self:setDoor(door, false, true)
				end
			elseif p and self.round:canInteract(p) and self:setDoor(door, not door.open) then
				self.round:usedDoor(p, self:_sides(door, p))
			end
		end)
	end
	-- Pendant la chasse, une porte bouge parfois toute seule
	task.spawn(function()
		while self.arena == arena do
			task.wait(self.rng:NextNumber(Config.GhostDoorDelay[1], Config.GhostDoorDelay[2]))
			if self.arena == arena and self.round and self.round.phase == "HUNT" then
				local door = arena.doors[self.rng:NextInteger(1, #arena.doors)]
				self:setDoor(door, not door.open)
			end
		end
	end)
end

-- ===== Missions dans les pièces =====
function World:tasks()
	local list = {}
	for _, station in self.arena.stations do
		table.insert(list, { kind = station.kind, room = station.room })
	end
	return list
end

function World:_buildStations()
	for _, station in self.arena.stations do
		local prompt = Instance.new("ProximityPrompt")
		prompt:SetAttribute("ActionKey", "prompt.task")
		prompt:SetAttribute("ObjectKey", "task." .. station.kind)
		prompt.HoldDuration = 0.3
		prompt.MaxActivationDistance = 7
		prompt.RequiresLineOfSight = false
		prompt.Parent = station.anchor
		prompt.Triggered:Connect(function(player)
			local p = self:_participant(player)
			if p then
				self.round:startTask(p, station.kind)
			end
		end)
	end
end

function World:nearTask(p, kind)
	local r = root(p)
	for _, station in self.arena.stations do
		if r and station.kind == kind then
			return flat(r.Position, station.anchor.Position) < 16
		end
	end
	return false
end

-- Aucun mur ni porte fermée entre les deux
function World:sees(p, q)
	local a, b = root(p), root(q)
	if not a or not b then
		return false
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { self.arena.folder }
	local from = a.Position + Vector3.new(0, 1.7, 0)
	return workspace:Raycast(from, b.Position + Vector3.new(0, 1.7, 0) - from, params) == nil
end

-- Les deux joueurs se retrouvent face à face
function World:faceOff(p, q)
	local a, b = root(p), root(q)
	if a and b then
		local flat = Vector3.new(b.Position.X, a.Position.Y, b.Position.Z)
		if (flat - a.Position).Magnitude > 0.5 then
			p.model:PivotTo(CFrame.lookAt(a.Position, flat))
			q.model:PivotTo(CFrame.lookAt(b.Position, Vector3.new(a.Position.X, b.Position.Y, a.Position.Z)))
		end
	end
end

function World:taskEffect(kind)
	for _, station in self.arena.stations do
		if station.kind == kind then
			self:soundAt(station.anchor, Sounds.Task[kind], 1, 90)
			local part = station.reacts
			local color, material = station.color or part.Color, station.material or part.Material
			station.color, station.material = color, material
			part.Color, part.Material = Color3.fromRGB(255, 190, 90), Enum.Material.Neon
			local light = Instance.new("PointLight")
			light.Color = part.Color
			light.Range = 14
			light.Parent = part
			Debris:AddItem(light, 8)
			station.uses = (station.uses or 0) + 1
			local use = station.uses
			task.delay(8, function()
				if station.uses == use then
					part.Color, part.Material = color, material
				end
			end)
		end
	end
end

-- Remplace la map par celle que les joueurs ont choisie
function World:setArena(id)
	if self.arena then
		self:endEvent()
		self:stopStalker()
		self.arena.folder:Destroy()
	end
	self.fuses = {}
	self.arena = MapBuilder.buildArena(id, self.map.folder)
	self:_buildPrompts()
	self:_buildBatteries()
	self:_buildCamera()
	self:_buildDoors()
	self:_buildStations()
	self:_buildPassages()
	self:_buildHeavy()
	self:lights("warm")
end

function World:rooms()
	local keys = {}
	for _, room in self.arena.rooms do
		table.insert(keys, room.key)
	end
	return keys
end

function World:_nearestRoom(position)
	local nearest, best = self.arena.rooms[1], math.huge
	for _, room in self.arena.rooms do
		local distance = ((position - room.center) * Vector3.new(1, 3, 1)).Magnitude
		if distance < best then
			nearest, best = room, distance
		end
	end
	return nearest
end

-- ===== Le Tueur : arme et objets posés =====
function World:weapon(p)
	local hand = p.model and (p.model:FindFirstChild("RightHand") or p.model:FindFirstChild("Right Arm"))
	if not hand then
		return
	end
	local knife = Instance.new("Model")
	knife.Name = "Weapon"
	local grip = hand.CFrame * CFrame.new(0, -0.3, -0.2)
	local function piece(size, offset, color, material, shape)
		local part = Instance.new("Part")
		part.Size = size
		part.CFrame = grip * offset
		part.Color = color
		part.Material = material
		part.Shape = shape or Enum.PartType.Block
		part.CanCollide = false
		part.CanQuery = false
		part.Massless = true
		part.Reflectance = if material == Enum.Material.Metal then 0.25 else 0
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hand
		weld.Part1 = part
		weld.Parent = part
		part.Parent = knife
	end
	local steel, leather = Color3.fromRGB(190, 196, 204), Color3.fromRGB(46, 28, 20)
	piece(Vector3.new(0.28, 0.28, 1.1), CFrame.new(), leather, Enum.Material.Fabric)
	piece(Vector3.new(0.34, 0.34, 0.18), CFrame.new(0, 0, 0.6), Color3.fromRGB(170, 130, 50), Enum.Material.Metal)
	piece(Vector3.new(0.3, 0.95, 0.18), CFrame.new(0, 0, -0.6), Color3.fromRGB(170, 130, 50), Enum.Material.Metal)
	piece(Vector3.new(0.1, 0.55, 2.3), CFrame.new(0, 0, -1.8), steel, Enum.Material.Metal)
	piece(Vector3.new(0.1, 0.38, 0.5), CFrame.new(0, -0.05, -3.1) * CFrame.Angles(math.rad(12), 0, 0), steel, Enum.Material.Metal)
	for i = 0, 4 do
		piece(Vector3.new(0.12, 0.14, 0.14), CFrame.new(0, 0.3, -1 - i * 0.4) * CFrame.Angles(math.rad(45), 0, 0), steel, Enum.Material.Metal)
	end
	knife.Parent = p.model
	Debris:AddItem(knife, 2)
	self:send(p, "swing", {})
	if p.swing then
		p.swing:Play()
	end
end

local function ghostPart(parent, size, cframe, color, material, shape)
	local part = Instance.new("Part")
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Shape = shape or Enum.PartType.Block
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Parent = parent
	return part
end

-- Pose un piège à mâchoires ou une poupée maudite aux pieds du joueur ; renvoie son identifiant
function World:placeTrap(p, kind)
	local r = root(p)
	if not r then
		return nil
	end
	self.nextTrap += 1
	local base = CFrame.new(r.Position.X, groundOf(r), r.Position.Z) * CFrame.Angles(0, self.rng:NextNumber() * 6, 0)
	local model = Instance.new("Model")
	model.Name = kind
	if kind == "trap" then
		local iron = Color3.fromRGB(70, 62, 58)
		ghostPart(model, Vector3.new(0.15, 1.4, 1.4), base * CFrame.Angles(0, 0, math.rad(90)), iron, Enum.Material.CorrodedMetal, Enum.PartType.Cylinder)
		for i = 0, 15 do
			local angle = i / 16 * 2 * math.pi
			local rim = base * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0.1, -1.4)
			ghostPart(model, Vector3.new(0.6, 0.18, 0.2), rim, iron, Enum.Material.CorrodedMetal)
			ghostPart(model, Vector3.new(0.14, 0.5, 0.14), rim * CFrame.new(0, 0.3, 0) * CFrame.Angles(math.rad(-25), 0, 0), Color3.fromRGB(150, 146, 140), Enum.Material.Metal)
		end
	else
		local cloth, skin = Color3.fromRGB(120, 30, 40), Color3.fromRGB(226, 208, 192)
		ghostPart(model, Vector3.new(1, 1.1, 0.8), base * CFrame.new(0, 0.55, 0), cloth, Enum.Material.Fabric)
		ghostPart(model, Vector3.new(0.95, 0.95, 0.95), base * CFrame.new(0, 1.5, 0), skin, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		ghostPart(model, Vector3.new(1.05, 0.5, 1), base * CFrame.new(0, 1.85, 0.12), Color3.fromRGB(60, 36, 20), Enum.Material.Fabric)
		for _, side in { -1, 1 } do
			ghostPart(model, Vector3.new(0.2, 0.2, 0.1), base * CFrame.new(side * 0.2, 1.55, -0.46), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic)
			ghostPart(model, Vector3.new(0.28, 0.28, 0.9), base * CFrame.new(side * 0.28, 0.2, -0.6), skin, Enum.Material.SmoothPlastic)
			ghostPart(model, Vector3.new(0.24, 0.8, 0.24), base * CFrame.new(side * 0.62, 0.7, 0) * CFrame.Angles(0, 0, math.rad(side * 25)), skin, Enum.Material.SmoothPlastic)
		end
	end
	model.Parent = self.arena.folder
	self.traps[self.nextTrap] = { model = model, position = base.Position }
	return self.nextTrap
end

function World:trapDistance(id, p)
	local trap, r = self.traps[id], root(p)
	if not trap or not r then
		return math.huge
	end
	return flat(r.Position, trap.position)
end

function World:removeTrap(id)
	local trap = self.traps[id]
	if trap then
		trap.model:Destroy()
		self.traps[id] = nil
	end
end

function World:snare(p, caught)
	local r = root(p)
	if r then
		r.Anchored = caught
		if p.isBot and not caught then
			r:SetNetworkOwner(nil)
		end
	end
end

-- ===== Voix et phrases =====
function World:voice(p, on)
	if p.player then
		Voice.allow(p.player, on)
	end
end

function World:say(p, id)
	self:send(nil, "say", { model = p.model, id = id }) -- chacun la lit dans sa langue
end

function World:_byModel(model)
	for _, p in self.round and self.round.participants or {} do
		if typeof(model) == "Instance" and p.model == model then
			return p
		end
	end
	return nil
end

-- ===== Le masque glisse =====
function World:flaw(p, kind)
	if p.flawOff then
		p.flawOff()
		p.flawOff = nil
	end
	local head = p.model and p.model:FindFirstChild("Head")
	if not kind or not head then
		return
	end
	local neck = p.model:FindFirstChild("Neck", true)
	if kind == "neck" and neck and neck:IsA("Motor6D") then
		-- La nuque casse d'un coup sur le côté
		local rest = neck.C0
		neck.C0 = rest * CFrame.Angles(0, 0, math.rad(if self.rng:NextInteger(1, 2) == 1 then 58 else -58))
		p.flawOff = function()
			neck.C0 = rest
		end
	elseif kind == "smoke" then
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
		emitter.Color = ColorSequence.new(Color3.new(0, 0, 0))
		emitter.Size = NumberSequence.new(0.7, 2)
		emitter.Transparency = NumberSequence.new(0.15, 1)
		emitter.Lifetime = NumberRange.new(0.8, 1.2)
		emitter.Speed = NumberRange.new(1.5, 3)
		emitter.SpreadAngle = Vector2.new(50, 50)
		emitter.Rate = 45
		emitter.Parent = head
		p.flawOff = function()
			emitter.Enabled = false
			Debris:AddItem(emitter, 1.2)
		end
	else
		-- Ses yeux deviennent deux points blancs
		local eyes = Instance.new("Model")
		eyes.Name = "FlawEyes"
		for _, side in { -1, 1 } do
			local eye = Instance.new("Part")
			eye.Shape = Enum.PartType.Ball
			eye.Size = Vector3.one * 0.2
			eye.CFrame = head.CFrame * CFrame.new(side * head.Size.X * 0.17, head.Size.Y * 0.1, -head.Size.Z * 0.5)
			eye.Color = Color3.new(1, 1, 1)
			eye.Material = Enum.Material.Neon
			eye.CanCollide, eye.CanQuery, eye.CanTouch, eye.Massless = false, false, false, true
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = head, eye
			weld.Parent = eye
			eye.Parent = eyes
		end
		eyes.Parent = p.model
		p.flawOff = function()
			eyes:Destroy()
		end
	end
end

-- ===== Appareil photo =====
function World:_buildCamera()
	local model = Instance.new("Model")
	model.Name = "PhotoCamera"
	local M, black, steel = Enum.Material, Color3.fromRGB(24, 24, 28), Color3.fromRGB(150, 150, 156)
	local at = CFrame.new(0, 0.55, 0)
	local body = ghostPart(model, Vector3.new(1.5, 0.95, 0.6), at, black, M.Leather)
	ghostPart(model, Vector3.new(1.5, 0.2, 0.62), at * CFrame.new(0, 0.5, 0), steel, M.Metal)
	ghostPart(model, Vector3.new(0.6, 0.7, 0.7), at * CFrame.new(0, 0, -0.45) * CFrame.Angles(0, math.rad(90), 0), black, M.Metal, Enum.PartType.Cylinder)
	ghostPart(model, Vector3.new(0.1, 0.5, 0.5), at * CFrame.new(0, 0, -0.78) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(90, 130, 190), M.Glass, Enum.PartType.Cylinder)
	local bulb = ghostPart(model, Vector3.new(0.5, 0.34, 0.3), at * CFrame.new(0.42, 0.75, -0.1), Color3.fromRGB(255, 250, 225), M.Neon)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = bulb.Color, 9, 1
	light.Parent = bulb
	local prompt = Instance.new("ProximityPrompt")
	prompt:SetAttribute("ActionKey", "prompt.take")
	prompt:SetAttribute("ObjectKey", "prompt.camera")
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = body
	model.PrimaryPart = body
	self.camera = model
	prompt.Triggered:Connect(function(player)
		local p = self:_participant(player)
		if p and model.Parent and self.round:takeCamera(p) then
			model.Parent = nil
		end
	end)
end

-- Posé dans une pièce au hasard, au début de la nuit ou quand son porteur meurt
function World:placeCamera()
	self:_clearPhoto()
	local room = self.arena.rooms[self.rng:NextInteger(1, #self.arena.rooms)]
	self.camera:PivotTo(CFrame.new(room.center + Vector3.new(-5, 0.55, 5)) * CFrame.Angles(0, self.rng:NextNumber() * 6, 0))
	self.camera.Parent = self.arena.folder
end

function World:_clearPhoto()
	if self.photoFolder then
		self.photoFolder:Destroy()
		self.photoFolder = nil
	end
end

-- Fige ce que voit le photographe : des doubles immobiles, ressortis au procès dans la vraie pièce
function World:snapshot(p, look)
	local r = root(p)
	if not r or typeof(look) ~= "Vector3" or not (look.Magnitude > 0.5 and look.Magnitude < 2) then
		return nil
	end
	look = (look :: Vector3).Unit
	if math.abs(look.Y) > 0.98 then
		return nil
	end
	local from = r.Position + Vector3.new(0, 1.7, 0) + look * 1.2
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { self.arena.folder }
	local folder = Instance.new("Folder")
	folder.Name = "Photo"
	local seen, figures = {}, {}
	for _, other in self.round:living() do
		local o = root(other)
		if other ~= p and o and not other.hidden and not other.beast then
			local way = o.Position + Vector3.new(0, 1, 0) - from
			if way.Magnitude <= Config.PhotoRange and way.Unit:Dot(look) > 0.8 and not workspace:Raycast(from, way, params) then
				other.model.Archivable = true
				local copy = other.model:Clone()
				local h = copy:FindFirstChildOfClass("Humanoid")
				if h then
					h.RequiresNeck, h.BreakJointsOnDeath, h.EvaluateStateMachine = false, false, false
				end
				for _, object in copy:GetDescendants() do
					if object:IsA("BasePart") then
						object.Anchored = true
						object.CanCollide, object.CanQuery, object.CanTouch = false, false, false
					elseif object:IsA("LuaSourceContainer") or object:IsA("BillboardGui") or object:IsA("Animator") or object:IsA("Sound") then
						object:Destroy()
					end
				end
				copy.Parent = folder
				table.insert(seen, other)
				figures[other] = copy
			end
		end
	end
	for _, mark in self.arena.folder:GetChildren() do
		if mark.Name == "Trace" and (mark.Position - from).Magnitude < Config.PhotoRange then
			local copy = mark:Clone()
			copy.Name = "OldTrace"
			copy.Transparency = 0
			copy.Parent = folder
		end
	end
	-- L'éclair se voit de loin : prendre une photo, c'est se montrer
	local flash = Instance.new("PointLight")
	flash.Range, flash.Brightness = 40, 12
	flash.Parent = r
	Debris:AddItem(flash, 0.15)
	self:soundAt(r, Sounds.Camera, 1.2, 80)
	self:_clearPhoto()
	self.photoFolder = folder
	self.photoFigures = figures
	self.photoCamera = CFrame.lookAt(from, from + look)
	return { seen = seen, room = self:_nearestRoom(from + look * 8).key }
end

function World:showPhoto(suspects)
	if not self.photoFolder then
		return
	end
	for p, figure in self.photoFigures do
		local side = if p == suspects.A then "A" elseif p == suspects.B then "B" else nil
		local head = figure:FindFirstChild("Head") or figure.PrimaryPart
		if head then
			local gui = Instance.new("BillboardGui")
			gui.Size = UDim2.fromScale(if side then 2 else 5, if side then 2 else 1)
			gui.StudsOffset = Vector3.new(0, 2.2, 0)
			gui.AlwaysOnTop = true
			local text = Instance.new("TextLabel")
			text.Size = UDim2.fromScale(1, 1)
			text.BackgroundTransparency = 1
			text.TextScaled = true
			text.Font = Enum.Font.GothamBlack
			text.TextStrokeTransparency = 0
			text.TextColor3 = if side == "A" then Color3.fromRGB(110, 175, 255) elseif side == "B" then Color3.fromRGB(255, 170, 70) else Color3.new(1, 1, 1)
			text.Text = side or p.name
			text.Parent = gui
			gui.Parent = head
		end
	end
	self.photoFolder.Parent = self.arena.folder
	self:send(nil, "photo", { cframe = self.photoCamera })
end

function World:hidePhoto()
	self:_clearPhoto()
	self:send(nil, "photo", {})
	self:send(nil, "camera", { cframe = self.trialCamera })
end

-- ===== Les éliminés hantent la maison =====
function World:haunt(p, kind, word)
	local r = root(p)
	if not r then
		return
	end
	local function near(list, place)
		local pick, best = nil, math.huge
		for _, item in list do
			local distance = (place(item) - r.Position).Magnitude
			if distance < best then
				pick, best = item, distance
			end
		end
		return pick
	end
	if kind == "door" then
		local door = near(self.arena.doors, function(d)
			return d.center
		end)
		if door and self:setDoor(door, not door.open, true) then
			self:soundAt(door.handle, Sounds.Door.close, 1.5, 100)
		end
	elseif kind == "lamp" then
		local lamp = near(self.arena.lamps, function(l)
			return l.part.Position
		end)
		self:soundAt(lamp.part, Sounds.Haunt.spark, 0.9, 60)
		task.spawn(function()
			for i = 1, 9 do
				lamp.light.Enabled = i % 2 == 0
				if lamp.spot then
					lamp.spot.Enabled = lamp.light.Enabled
				end
				task.wait(self.rng:NextNumber(0.06, 0.3))
			end
			lamp.light.Enabled = lamp.part:GetAttribute("Dead") ~= true
			if lamp.spot then
				lamp.spot.Enabled = lamp.light.Enabled
			end
		end)
	elseif kind == "write" then
		self:_write(near(self.arena.windows, function(w)
			return w.glass.Position
		end), word)
	else
		local room = self:_nearestRoom(r.Position)
		local holder = ghostPart(self.arena.folder, Vector3.one, CFrame.new(room.center + Vector3.new(self.rng:NextNumber(-15, 15), 5, 15)), Color3.new(), Enum.Material.SmoothPlastic)
		holder.Transparency = 1
		self:soundAt(holder, Sounds.Haunt.knock, 1.4, 70)
		Debris:AddItem(holder, 8)
	end
end

-- De la buée monte sur la vitre, puis un doigt y écrit
function World:_write(window, word)
	if not window or window.busy then
		return
	end
	window.busy = true
	local glass = window.glass
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Mist"
	gui.Face, gui.LightInfluence, gui.ZOffset = window.face, 0.7, 1 -- par-dessus le givre
	gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 60
	local mist = Instance.new("Frame")
	mist.Size = UDim2.fromScale(1, 1)
	mist.BackgroundColor3, mist.BackgroundTransparency, mist.BorderSizePixel = Color3.fromRGB(150, 162, 172), 1, 0
	mist.Parent = gui
	local text = Instance.new("TextLabel")
	text.AnchorPoint, text.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.42)
	text.Size, text.Rotation = UDim2.fromScale(0.86, 0.34), self.rng:NextNumber(-5, 5)
	text.BackgroundTransparency, text.TextTransparency = 1, 1
	text.Font, text.TextScaled = Enum.Font.PermanentMarker, true
	text.TextColor3 = Color3.fromRGB(16, 20, 26)
	text:SetAttribute("TextKey", "mist." .. word)
	text.Parent = gui
	gui.Parent = glass
	self:soundAt(glass, Sounds.Haunt.breath, 1.2, 45)
	TweenService:Create(mist, TweenInfo.new(2), { BackgroundTransparency = 0.45 }):Play()
	TweenService:Create(text, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 1.4), { TextTransparency = 0.05 }):Play()
	task.delay(11, function()
		local fade = TweenInfo.new(3)
		TweenService:Create(mist, fade, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(text, fade, { TextTransparency = 1 }):Play()
		task.wait(3.1)
		gui:Destroy()
		window.busy = false
	end)
end

-- Troisième nuit : quelqu'un n'est plus dans son tableau
function World:nightfall(night)
	if night ~= 3 then
		return
	end
	for _, frame in self.arena.portraits do
		if frame.leaves then
			frame.figure:Destroy()
			frame.canvas:SetAttribute("Gone", true) -- la photo s'efface chez chaque joueur
			frame.canvas.Color = Color3.fromRGB(30, 24, 21)
			local prompt = Instance.new("ProximityPrompt")
			prompt:SetAttribute("ActionKey", "prompt.touch")
			prompt:SetAttribute("ObjectKey", "prompt.frame")
			prompt.HoldDuration, prompt.MaxActivationDistance = 1, 8
			prompt.RequiresLineOfSight = false
			prompt.Parent = frame.canvas
			prompt.Triggered:Connect(function(player)
				local p = self:_participant(player)
				if p and self.round:canInteract(p) and not p.frame then
					p.frame = true
					self:send(p, "toast", { text = "toast.frame", seconds = 4 })
					Badges.give(p.player, "frame")
					self:soundAt(frame.canvas, Sounds.Dread.howl, 1.6, 30)
				end
			end)
		end
	end
end

-- ===== Lampe de poche et traces =====
function World:torch(p, on)
	local r = root(p)
	if not r then
		return
	end
	local old = p.model:FindFirstChild("Torch")
	if old then
		old:Destroy()
	end
	if self.round and self.round.phase == "HUNT" then
		self:soundAt(r, Sounds.Torch.click, 0.35, 30)
	end
	if not on then
		return
	end
	local torch = Instance.new("Model")
	torch.Name = "Torch"
	-- La lumière part du buste : stable, et elle survit à un changement d'apparence
	local beam = Instance.new("Part")
	beam.Name = "Beam"
	beam.Size = Vector3.one * 0.2
	beam.Transparency = 1
	beam.CanCollide, beam.CanQuery, beam.CanTouch, beam.Massless = false, false, false, true
	beam.CFrame = r.CFrame * CFrame.new(0, 0.9, -1)
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Front
	light.Angle, light.Range, light.Brightness = 62, 44, 2.6
	light.Color = Color3.fromRGB(255, 240, 214)
	light.Shadows = true
	light.Parent = beam
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = r, beam
	weld.Parent = beam
	beam.Parent = torch
	local hand = p.model:FindFirstChild("LeftHand") or p.model:FindFirstChild("Left Arm")
	if hand then
		for i, size in { Vector3.new(1, 0.3, 0.3), Vector3.new(0.3, 0.44, 0.44) } do
			local tube = Instance.new("Part")
			tube.Shape = Enum.PartType.Cylinder
			tube.Size = size
			tube.CFrame = hand.CFrame * CFrame.new(0, -0.2, if i == 1 then -0.3 else -0.9) * CFrame.Angles(0, math.rad(90), 0)
			tube.Color = if i == 1 then Color3.fromRGB(34, 34, 38) else Color3.fromRGB(255, 240, 214)
			tube.Material = if i == 1 then Enum.Material.Metal else Enum.Material.Neon
			tube.CanCollide, tube.CanQuery, tube.CanTouch, tube.Massless = false, false, false, true
			local grip = Instance.new("WeldConstraint")
			grip.Part0, grip.Part1 = hand, tube
			grip.Parent = tube
			tube.Parent = torch
		end
	end
	torch.Parent = p.model
end

local SOOT = Color3.fromRGB(6, 4, 6)
local function stain(parent, cframe, size, life)
	local mark = Instance.new("Part")
	mark.Name = "Trace"
	mark.Size = size
	mark.CFrame = cframe
	mark.Color = SOOT
	mark.Material = Enum.Material.SmoothPlastic
	mark.Anchored = true
	mark.CanCollide, mark.CanQuery, mark.CanTouch, mark.CastShadow = false, false, false, false
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = mark
	mark.Parent = parent
	TweenService:Create(mark, TweenInfo.new(life * 0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, life * 0.6), { Transparency = 1 }):Play()
	Debris:AddItem(mark, life)
end

-- Griffures au sol, là où il s'est transformé
function World:claw(p)
	local r = root(p)
	if not r then
		return
	end
	local base = CFrame.new(r.Position.X, groundOf(r), r.Position.Z) * CFrame.Angles(0, self.rng:NextNumber() * 6, 0)
	for hand = -1, 1, 2 do
		for i = -2, 2 do
			stain(self.arena.folder, base * CFrame.new(hand * 1.7 + i * 0.3, 0, math.abs(i) * 0.2) * CFrame.Angles(0, i * 0.07, 0), Vector3.new(0.13, 0.04, 3 - math.abs(i) * 0.4), Config.TraceLife * 2)
		end
	end
	p.lastPrint = r.Position
end

-- Un pas noir tous les deux mètres, du côté du pied qui avance
function World:footprint(p)
	local r = root(p)
	if not r then
		return
	end
	local from = p.lastPrint or r.Position
	local move = (r.Position - from) * Vector3.new(1, 0, 1)
	if move.Magnitude < 2.4 then
		return
	end
	p.lastPrint = r.Position
	p.leftFoot = not p.leftFoot
	local ground = Vector3.new(r.Position.X, groundOf(r), r.Position.Z)
	local foot = CFrame.lookAt(ground, ground + move) * CFrame.new(if p.leftFoot then -0.5 else 0.5, 0, 0)
	stain(self.arena.folder, foot, Vector3.new(0.55, 0.05, 1.3), Config.TraceLife)
	for i = -1, 1 do -- trois longs orteils : ce n'est pas un pied humain
		stain(self.arena.folder, foot * CFrame.new(i * 0.24, 0, -0.95) * CFrame.Angles(0, i * -0.3, 0), Vector3.new(0.14, 0.05, 0.8), Config.TraceLife)
	end
end

function World:_buildBatteries()
	self.batteries = {}
	for _, position in self.arena.batterySpots do
		local model = Instance.new("Model")
		model.Name = "Battery"
		local at = CFrame.new(position) * CFrame.Angles(0, self.rng:NextNumber() * 6, 0)
		ghostPart(model, Vector3.new(1.1, 0.6, 0.6), at, Color3.fromRGB(28, 30, 32), Enum.Material.Metal, Enum.PartType.Cylinder)
		local glow = ghostPart(model, Vector3.new(0.5, 0.64, 0.64), at * CFrame.new(-0.2, 0, 0), Color3.fromRGB(70, 255, 120), Enum.Material.Neon, Enum.PartType.Cylinder)
		ghostPart(model, Vector3.new(0.16, 0.26, 0.26), at * CFrame.new(0.62, 0, 0), Color3.fromRGB(190, 190, 190), Enum.Material.Metal, Enum.PartType.Cylinder)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = glow.Color, 7, 0.8
		light.Parent = glow
		local prompt = Instance.new("ProximityPrompt")
		prompt:SetAttribute("ActionKey", "prompt.take")
		prompt:SetAttribute("ObjectKey", "prompt.battery")
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 8
		prompt.RequiresLineOfSight = false
		prompt.Parent = glow
		local entry = { part = glow, model = model, active = false }
		table.insert(self.batteries, entry)
		prompt.Triggered:Connect(function(player)
			local p = self:_participant(player)
			if p then
				self:takeBattery(p, entry)
			end
		end)
	end
	self:_fillBatteries()
end

function World:_fillBatteries(except)
	local free, active = {}, 0
	for _, entry in self.batteries do
		if entry.active then
			active += 1
		elseif entry ~= except then
			table.insert(free, entry)
		end
	end
	for _, entry in Rules.shuffle(self.rng, free) do
		if active >= Config.Batteries then
			break
		end
		entry.active = true
		entry.model.Parent = self.arena.folder
		active += 1
	end
end

function World:takeBattery(p, entry)
	if entry.active and self.round and self.round:takeBattery(p) then
		entry.active = false
		entry.model.Parent = nil
		self:_fillBatteries(entry)
		return true
	end
	return false
end

-- ===== Fusibles et générateur =====
function World:_participant(player)
	if self.round then
		for _, p in self.round.participants do
			if p.player == player then
				return p
			end
		end
	end
	return nil
end

function World:_buildPrompts()
	for _, position in self.arena.fuseSpots do
		local fuse = Instance.new("Part")
		fuse.Name = "Fuse"
		fuse.Size = Vector3.new(0.8, 2, 0.8)
		fuse.Position = position
		fuse.Color = Color3.fromRGB(255, 220, 60)
		fuse.Material = Enum.Material.Neon
		fuse.Anchored = true
		fuse.CanCollide = false
		fuse.Parent = self.arena.folder
		local prompt = Instance.new("ProximityPrompt")
		prompt:SetAttribute("ActionKey", "prompt.take")
		prompt:SetAttribute("ObjectKey", "prompt.fuse")
		prompt.HoldDuration = 0.5
		prompt.MaxActivationDistance = 9
		prompt.RequiresLineOfSight = false
		prompt.Parent = fuse
		local entry = { part = fuse, prompt = prompt, active = false }
		table.insert(self.fuses, entry)
		prompt.Triggered:Connect(function(player)
			local p = self:_participant(player)
			if p then
				self:takeFuse(p, entry)
			end
		end)
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt:SetAttribute("ActionKey", "prompt.place")
	prompt:SetAttribute("ObjectKey", "prompt.generator")
	prompt.HoldDuration = 1
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.Parent = self.arena.generator
	prompt.Triggered:Connect(function(player)
		local p = self:_participant(player)
		if not p then
			return
		end
		if not p.carrying then
			self:send(p, "toast", { text = "toast.nofuse" })
		else
			self:useGenerator(p)
		end
	end)
	for index, spot in self.arena.hideSpots do
		local hidePrompt = Instance.new("ProximityPrompt")
		hidePrompt:SetAttribute("ActionKey", "prompt.hide")
		hidePrompt:SetAttribute("ObjectKey", "prompt.cabinet")
		hidePrompt.HoldDuration = 0.3
		hidePrompt.MaxActivationDistance = 8
		hidePrompt.RequiresLineOfSight = false
		hidePrompt.Parent = spot.part
		hidePrompt.Triggered:Connect(function(player)
			local p = self:_participant(player)
			if p then
				self.round:useSpot(p, index)
			end
		end)
	end
	self:resetFuses()
end

-- Dans l'armoire, le joueur est figé ; les parois le cachent, son nom compris
function World:hide(p, index, hidden)
	if type(index) == "table" then -- passage secret
		self:_place(p, if hidden then self.arena.passages[index.passage].inside else self.arena.passages[index.passage].ends[index.to].exit, hidden)
		return
	end
	local spot = self.arena.hideSpots[index]
	self:_place(p, if hidden then spot.inside else spot.exit, hidden)
end

function World:_setFuse(entry, active)
	entry.active = active
	entry.prompt.Enabled = active
	entry.part.Transparency = if active then 0 else 1
end

function World:_activateRandomFuse(except)
	local free = {}
	for _, entry in self.fuses do
		if not entry.active and entry ~= except then
			table.insert(free, entry)
		end
	end
	if #free > 0 then
		self:_setFuse(free[self.rng:NextInteger(1, #free)], true)
	end
end

function World:resetFuses()
	for _, entry in self.fuses do
		self:_setFuse(entry, false)
	end
	for _ = 1, 9 do
		self:_activateRandomFuse()
	end
end

function World:takeFuse(p, entry)
	if entry.active and self.round and self.round:pickup(p) then
		self:_setFuse(entry, false)
		self:_activateRandomFuse(entry)
	end
end

function World:useGenerator(p)
	if self.round then
		self.round:deposit(p)
	end
end

-- ===== Passages secrets =====
function World:_buildPassages()
	for index, passage in self.arena.passages do
		for side, mouth in passage.ends do
			local prompt = Instance.new("ProximityPrompt")
			prompt:SetAttribute("ActionKey", "prompt.crawl")
			prompt:SetAttribute("ObjectKey", "prompt.passage")
			prompt.HoldDuration = 0.4
			prompt.MaxActivationDistance = 5.5 -- il faut le chercher
			prompt.RequiresLineOfSight = false
			prompt.Parent = mouth.panel
			prompt.Triggered:Connect(function(player)
				local p = self:_participant(player)
				if p then
					self.round:crawl(p, { passage = index, from = side, to = 3 - side })
				end
			end)
		end
	end
end

-- Le panneau glisse des deux côtés : on t'entend entrer, et on t'entend arriver
function World:openPassage(spot, seconds)
	local ends = self.arena.passages[spot.passage].ends
	local info = TweenInfo.new(0.5, Enum.EasingStyle.Quad)
	for side, mouth in ends do
		mouth.moves = (mouth.moves or 0) + 1
		local move = mouth.moves
		task.delay(if side == spot.from then 0 else math.max(0, seconds - 0.5), function()
			if not mouth.panel.Parent then
				return
			end
			self:soundAt(mouth.panel, Sounds.Passage.panel, 1, 55)
			TweenService:Create(mouth.panel, info, { CFrame = mouth.open }):Play()
			task.wait(1.6)
			if mouth.moves == move then
				TweenService:Create(mouth.panel, info, { CFrame = mouth.closed }):Play()
			end
		end)
	end
end

-- ===== Le fusible lourd du sous-sol : il compte double =====
function World:_buildHeavy()
	local at = CFrame.new(self.arena.heavySpot)
	local model = Instance.new("Model")
	model.Name = "HeavyFuse"
	local core = ghostPart(model, Vector3.new(2.4, 1, 1), at * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(255, 96, 40), Enum.Material.Neon, Enum.PartType.Cylinder)
	for _, y in { -1.3, 1.3 } do
		ghostPart(model, Vector3.new(0.5, 1.3, 1.3), at * CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(120, 116, 108), Enum.Material.Metal, Enum.PartType.Cylinder)
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = core.Color, 10, 1
	light.Parent = core
	local prompt = Instance.new("ProximityPrompt")
	prompt:SetAttribute("ActionKey", "prompt.take")
	prompt:SetAttribute("ObjectKey", "prompt.heavy")
	prompt.HoldDuration = 1.2
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = core
	self.heavy = model
	prompt.Triggered:Connect(function(player)
		local p = self:_participant(player)
		if p and model.Parent and self.round:pickup(p, true) then
			model.Parent = nil
		end
	end)
end

function World:stockBasement() -- un par nuit
	self.heavy.Parent = self.arena.folder
end

-- ===== Événements de la nuit =====
local LINE = 48 -- la chose traverse la maison d'un mur à l'autre, par le milieu des pièces

function World:startEvent(kind, seconds)
	self:endEvent()
	self.eventToken = (self.eventToken or 0) + 1
	local token = self.eventToken
	local function active()
		return self.eventToken == token
	end
	local payload = { kind = kind, seconds = seconds, map = self.arena.id }
	if kind == "fog" then
		-- L'image se fait chez chaque joueur (Weather) ; ici, la fumée gêne aussi le Traqueur
		self.foggy = true
		self.eventUndo = function()
			self.foggy = false
		end
	elseif kind == "lock" then
		for _, door in self.arena.doors do
			self:_lock(door, seconds)
		end
	elseif kind == "alarm" then
		self.eventUndo = function()
			self:_applyLights(self.lightMode)
		end
		task.spawn(function()
			local on = true
			while active() do
				self:_applyLights(if on then "alarm" else "off")
				on = not on
				task.wait(0.6)
			end
		end)
	elseif kind == "thing" then
		local along = self.rng:NextInteger(1, 2) == 1
		local lane, way = self.rng:NextInteger(-1, 1) * 34, if self.rng:NextInteger(1, 2) == 1 then 1 else -1
		local function point(t)
			return if along then Vector3.new(t * way, 0, lane) else Vector3.new(lane, 0, t * way)
		end
		local from, to, warn = point(-LINE), point(LINE), Config.ThingWarn
		payload.from, payload.to, payload.warn = from, to, warn
		task.spawn(function()
			local start = os.clock()
			while active() do
				local t = (os.clock() - start - warn) / (seconds - warn)
				if t >= 1 then
					break
				elseif t < 0 then -- les lampes de son chemin s'affolent
					for _, lamp in self.arena.lamps do
						if math.abs((if along then lamp.part.Position.Z else lamp.part.Position.X) - lane) < 6 and lamp.part.Position.Y > 0 then
							lamp.light.Enabled = self.lightMode ~= "off" and self.rng:NextNumber() < 0.5
							if lamp.spot then
								lamp.spot.Enabled = lamp.light.Enabled
							end
						end
					end
				else
					self.thingAt = from:Lerp(to, t)
					for _, door in self.arena.doors do
						if flat(door.center, self.thingAt) < 9 then
							self:setDoor(door, true)
						end
					end
				end
				task.wait(0.1)
			end
			if active() then
				self.thingAt = nil
				self:_applyLights(self.lightMode)
			end
		end)
		self.eventUndo = function()
			self:_applyLights(self.lightMode)
		end
	end
	self:send(nil, "event", payload)
end

function World:endEvent()
	self.eventToken = (self.eventToken or 0) + 1
	self.thingAt = nil
	if self.eventUndo then
		self.eventUndo()
		self.eventUndo = nil
		self:send(nil, "event", {})
	end
end

-- La chose touche-t-elle ce joueur ?
function World:brushes(p)
	local r = root(p)
	return self.thingAt ~= nil and r ~= nil and flat(r.Position, self.thingAt) < Config.ThingRange
end

-- Sous terre ?
function World:below(p)
	local r = root(p)
	return r ~= nil and r.Position.Y < -8
end

-- Devant l'armoire où il se cache, au rez-de-chaussée ; nil s'il n'est pas dans une armoire
function World:_front(p)
	local spot = type(p.hidden) == "number" and self.arena.hideSpots[p.hidden]
	if not spot or spot.exit.Position.Y < -4 then
		return nil
	end
	return spot.exit.Position * Vector3.new(1, 0, 1)
end

-- ===== Le Traqueur =====
-- look : « beast » pour le monstre aveugle, nil pour celui de la map
function World:startStalker(night, look)
	self:stopStalker()
	local settings = table.clone(Config.Stalker) :: any
	for key, value in if look then Config.Blind else {} do
		settings[key] = value
	end
	for key, value in if self.round.hard then Config.HardStalker else {} do
		settings[key] = value
	end
	local PathfindingService = game:GetService("PathfindingService")
	local arena, round = self.arena, self.round
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { arena.folder }
	local floors = {}
	for _, spot in arena.spawns do
		table.insert(floors, Vector3.new(spot.X, 0, spot.Z))
	end
	local pathway = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = false })
	local brain
	brain = Stalker.new({
		now = function()
			return self:now()
		end,
		spots = function()
			return floors
		end,
		-- Ceux du sous-sol sont hors de portée : on n'y est jamais traqué deux fois de suite
		crowd = function()
			local list = {}
			for _, p in round:living() do
				local r = root(p)
				if r and r.Position.Y > -4 then
					table.insert(list, Vector3.new(r.Position.X, 0, r.Position.Z))
				end
			end
			return list
		end,
		prey = function()
			local list = {}
			for _, p in round:living() do
				local r = root(p)
				if r and r.Position.Y > -4 and not p.trappedUntil and not p.beast and round:edible(p) and type(p.hidden) ~= "table" then
					local speed = self:pace(p)
					if look and p.isBot then -- un bot ne sait pas marcher sans bruit : on ne l'entend que par moments
						local turn = math.floor(os.clock() / 3) * 0.618 + tonumber(string.match(p.id, "%d+")) * 0.37
						speed = if turn % 1 < Config.BotLoud then speed else 0
					end
					-- Le générateur tourne : son bruit couvre les pas lointains
					if look and round.powered and brain.at and flat(brain.at, r.Position) > Config.PoweredSight then
						speed = 0
					end
					table.insert(list, { p = p, position = Vector3.new(r.Position.X, 0, r.Position.Z), speed = speed, lit = p.lit, hidden = p.hidden ~= nil, front = self:_front(p), sniffed = p.sniffed, stirred = p.stirred })
				end
			end
			return list
		end,
		sees = function(from, to)
			if self.foggy and (to - from).Magnitude > Config.FogSight then
				return false -- lui non plus n'y voit rien
			end
			if round.powered and (to - from).Magnitude > Config.PoweredSight then
				return false -- maison rallumée : il est ébloui
			end
			local eyes = from + Vector3.new(0, 4.6, 0)
			return workspace:Raycast(eyes, to + Vector3.new(0, 4.2, 0) - eyes, params) == nil
		end,
		path = function(from, to)
			local ok = pcall(function()
				pathway:ComputeAsync(from + Vector3.new(0, 2, 0), to + Vector3.new(0, 2, 0))
			end)
			if not ok or pathway.Status ~= Enum.PathStatus.Success then
				return nil
			end
			local points = {}
			for _, waypoint in pathway:GetWaypoints() do
				table.insert(points, Vector3.new(waypoint.Position.X, 0, waypoint.Position.Z))
			end
			return points
		end,
		blocked = function(at, heading)
			for _, door in arena.doors do
				local gap = (door.center - at) * Vector3.new(1, 0, 1)
				if not door.open and gap.Magnitude < 6 and (gap.Magnitude < 1.5 or heading:Dot(gap.Unit) > 0.3) then
					if door.locked then
						if os.clock() >= (door.knockAt or 0) then
							door.knockAt = os.clock() + 1.1
							self:soundAt(door.handle, Sounds.Haunt.knock, 3, 120)
						end
						return true
					end
					self:setDoor(door, true)
				end
			end
			return false
		end,
		hunted = function(p, on)
			self.prowler:SetAttribute("Prey", if on then p.id else nil) -- avant son état : le cri part au bon moment
			self:send(p, "hunted", { on = on, blind = look ~= nil })
		end,
		caught = function(p)
			round:caught(p, if look then { look = look } else nil)
		end,
		sniff = function(p, seconds)
			return round:sniff(p, seconds)
		end,
		unsniff = function(p)
			round:unsniff(p)
		end,
	}, settings, self.rng, night)
	local point = Instance.new("Part")
	point.Name = "Prowler"
	point.Size, point.Transparency = Vector3.one, 1
	point.Anchored, point.CanCollide, point.CanQuery, point.CanTouch = true, false, false, false
	point:SetAttribute("State", "rest")
	point:SetAttribute("Look", look)
	self.prowlerLook = look -- jamais « self.look » : ça écraserait la fonction World:look
	point.Parent = workspace
	self.stalker, self.prowler = brain, point
	task.spawn(function()
		local last = os.clock()
		while self.stalker == brain do
			task.wait(0.05)
			local dt = math.min(os.clock() - last, 0.3)
			last = os.clock()
			if self.stalker ~= brain then
				break
			end
			if self.thingAt and brain.state ~= "rest" then
				brain:rest() -- une seule horreur à la fois
			end
			if next(self.riders) then -- un monstre joué rôde : l'autre attend son tour
				if brain.state ~= "rest" then
					brain:rest()
				end
				brain.wake = math.max(brain.wake, self:now() + 6)
				if point:GetAttribute("State") ~= "rest" then
					point:SetAttribute("State", "rest")
				end
				for p, ride in table.clone(self.riders) do
					local fine, message = pcall(self._ride, self, p, ride)
					if not fine then
						warn("Bête : " .. tostring(message))
					end
				end
				continue
			end
			local ok, message = pcall(brain.step, brain, dt)
			if not ok then
				warn("Traqueur : " .. tostring(message))
				brain:rest()
			end
			if brain.at then
				point.CFrame = CFrame.lookAt(brain.at, brain.at + brain.heading)
			end
			if point:GetAttribute("State") ~= brain.state then
				point:SetAttribute("State", brain.state)
			end
		end
	end)
end

function World:stopStalker()
	local brain, point = self.stalker, self.prowler
	self.stalker, self.prowler = nil, nil
	for _, ride in self.riders or {} do
		ride.point:Destroy()
	end
	self.riders = {}
	if brain then
		if brain.target then
			self:send(brain.target, "hunted", { on = false })
		end
		point:Destroy()
	end
end

-- ===== La Bête, jouée par quelqu'un (mode difficile) =====
-- Le point invisible suit son personnage : chaque client dessine le monstre dessus (client/Prowler)
function World:_ride(p, ride)
	local r, point = root(p), ride.point
	if not r then
		return
	end
	local v = r.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local way = if v.Magnitude > 1 then v else r.CFrame.LookVector * Vector3.new(1, 0, 1)
	-- Il fonce : la porte cède
	for _, door in if v.Magnitude > 4 and r.Position.Y > -4 then self.arena.doors else {} do
		local gap = (door.center - r.Position) * Vector3.new(1, 0, 1)
		if not door.open and gap.Magnitude < 6.5 and (gap.Magnitude < 1.5 or v.Unit:Dot(gap.Unit) > 0.5) then
			self:smash(door)
		end
	end
	local at = Vector3.new(r.Position.X, if r.Position.Y < -5 then -15 else 0, r.Position.Z)
	if way.Magnitude > 0.01 then
		point.CFrame = CFrame.lookAt(at, at + way.Unit)
	end
	point:SetAttribute("Roof", if ride.up then self:roof(p) else nil)
	point:SetAttribute("State", if os.clock() < ride.cry then "spot" elseif v.Magnitude > 4 then "chase" else "look")
end

function World:pace(p)
	local r = root(p)
	return if r then (r.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude else 0
end

-- Hauteur du plafond au-dessus de lui ; nil s'il est trop haut, ou dans un escalier
function World:roof(p)
	local r = root(p)
	if not r then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { self.arena.folder }
	local hit = workspace:Raycast(r.Position, Vector3.new(0, 16, 0), params)
	return if hit and hit.Distance > 6 then hit.Position.Y - 0.2 else nil
end

-- Son corps humain disparaît pour tout le monde ; le monstre est dessiné chez chacun (client/Prowler)
function World:beast(p, on)
	local model = p.model
	if not model then
		return
	end
	for _, object in model:GetDescendants() do
		if object:IsA("BasePart") or object:IsA("Decal") then
			if on and object:GetAttribute("Seen") == nil then
				object:SetAttribute("Seen", object.Transparency)
				object.Transparency = 1
			elseif not on and object:GetAttribute("Seen") ~= nil then
				object.Transparency = object:GetAttribute("Seen")
				object:SetAttribute("Seen", nil)
			end
		elseif object:IsA("BillboardGui") then
			object.Enabled = not on
		end
	end
	model:SetAttribute("Beast", on or nil)
	local r, ride = root(p), self.riders[p]
	if r then
		self:soundAt(r, Sounds.Haunt.bone, 2.4, 70) -- le changement s'entend dans la pièce d'à côté
	end
	if ride then
		ride.point:Destroy()
		self.riders[p] = nil
	end
	if on and r then
		local point = Instance.new("Part")
		point.Name = "Prowler"
		point.Size, point.Transparency = Vector3.one, 1
		point.Anchored, point.CanCollide, point.CanQuery, point.CanTouch = true, false, false, false
		point:SetAttribute("Rider", p.id)
		point:SetAttribute("Look", "fiend")
		-- Il se redresse et hurle : la première chose qu'on voit, c'est lui
		self.riders[p] = { point = point, up = false, cry = os.clock() + Config.Beast.Turn }
		self:_ride(p, self.riders[p])
		point.Parent = workspace
	end
end

function World:beastUp(p, up)
	local ride = self.riders[p]
	if ride then
		ride.up = up
	end
end

function World:beastCry(p)
	local ride, r = self.riders[p], root(p)
	if ride and r then
		ride.cry = os.clock() + 1.6
		self.lastScream = { position = r.Position, at = self:now() }
	end
end

-- Où est le danger pour lui ? Les bots le fuient, joué ou non
function World:threat(from)
	local best, near = if self.stalker then self.stalker.at else nil, math.huge
	for p in self.riders do
		local r = root(p)
		if r and (r.Position - from).Magnitude < near then
			best, near = r.Position, (r.Position - from).Magnitude
		end
	end
	return best
end

-- ===== Les têtes =====
-- Elle roule par terre. On la ramasse, on la lance : le bruit attire le monstre qui rôde.
function World:dropHead(p)
	local head = p.model and p.model:FindFirstChild("Head")
	local map = self.arena.folder.Parent
	if not head or not map then
		return
	end
	local function bare(part)
		part.Archivable = true
		local copy = part:Clone()
		for _, object in copy:GetDescendants() do
			if object:IsA("JointInstance") or object:IsA("Constraint") or object:IsA("WeldConstraint") or object:IsA("BillboardGui") or object:IsA("Sound") or object:IsA("LuaSourceContainer") then
				object:Destroy()
			end
		end
		copy.CFrame, copy.Anchored, copy.CanTouch, copy.CanQuery = part.CFrame, false, false, false
		return copy
	end
	local folder = map:FindFirstChild("Heads") or Instance.new("Folder")
	folder.Name, folder.Parent = "Heads", map
	Blood.murder(map, self.arena.folder, head.Position)
	local lost = bare(head)
	lost.Name, lost.CanCollide, lost.Transparency = "LostHead", true, 0
	lost.CollisionGroup = "Body" -- un fantôme ne peut pas la pousser
	lost.CustomPhysicalProperties = PhysicalProperties.new(1, 0.5, 0.35)
	for _, accessory in p.model:GetChildren() do -- ses cheveux et son chapeau partent avec elle
		local handle = accessory:IsA("Accessory") and accessory:FindFirstChild("Handle")
		if handle and (handle.Position - head.Position).Magnitude < 2.5 then
			local copy = bare(handle)
			copy.CanCollide, copy.Massless, copy.Transparency = false, true, 0
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = lost, copy
			weld.Parent = copy
			copy.Parent = lost
			accessory:Destroy()
		end
	end
	head.Transparency = 1
	for _, object in head:GetDescendants() do
		if object:IsA("Decal") then
			object.Transparency = 1
		end
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt:SetAttribute("ActionKey", "prompt.take")
	prompt:SetAttribute("ObjectKey", "prompt.head")
	prompt.HoldDuration, prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 0.2, 8, false
	prompt.Parent = lost
	lost.Parent = folder
	lost.AssemblyLinearVelocity = Vector3.new(self.rng:NextNumber(-9, 9), 16, self.rng:NextNumber(-9, 9))
	lost.AssemblyAngularVelocity = Vector3.new(self.rng:NextNumber(-12, 12), 4, self.rng:NextNumber(-12, 12))
	local holder, grip
	prompt.Triggered:Connect(function(player)
		local by = self:_participant(player)
		local r = by and root(by)
		if not r or not by.alive or by.beast or by.hidden or not lost.Parent then
			return
		end
		if holder == by and grip and grip.Parent then -- il la lance devant lui
			grip:Destroy()
			holder, grip = nil, nil
			lost.CanCollide, lost.Massless = true, false
			lost.CFrame = r.CFrame * CFrame.new(0, 1.4, -2.6)
			lost.AssemblyLinearVelocity = r.CFrame.LookVector * 46 + Vector3.new(0, 20, 0)
			lost.AssemblyAngularVelocity = r.CFrame.RightVector * -14
			prompt:SetAttribute("ActionKey", "prompt.take")
			task.delay(0.8, function()
				if lost.Parent then
					self:soundAt(lost, Sounds.Haunt.tap, 2, 70)
					if self.stalker and lost.Position.Y > -4 then
						self.stalker:noise(lost.Position * Vector3.new(1, 0, 1), 45, true)
					end
				end
			end)
			return
		elseif holder and holder.alive and grip and grip.Parent then
			return -- quelqu'un la tient déjà
		end
		lost.CanCollide, lost.Massless = false, true
		lost.CFrame = r.CFrame * CFrame.new(0.9, 0.7, -2.2) * CFrame.Angles(0, math.pi, 0) -- à bout de bras, le visage vers toi
		grip = Instance.new("WeldConstraint")
		grip.Part0, grip.Part1 = r, lost
		grip.Parent = lost
		holder = by
		local held = grip
		r.Destroying:Once(function() -- il meurt ou il part avec : elle retombe
			if lost.Parent and grip == held then
				lost.CanCollide, lost.Massless = true, false
				prompt:SetAttribute("ActionKey", "prompt.take")
			end
		end)
		prompt:SetAttribute("ActionKey", "prompt.throw")
	end)
end

function World:clearHeads()
	local map = self.arena.folder.Parent
	local folder = map and map:FindFirstChild("Heads")
	if folder then
		folder:Destroy()
	end
end

-- ===== Les pouvoirs des métiers =====
function World:body(p)
	return p.model or p.player and p.player.Character
end

function World:prowling()
	return self.stalker ~= nil and (next(self.riders) ~= nil or self.stalker.at ~= nil and self.stalker.state ~= "rest")
end

-- La bulle du Garde : une lumière bleue que tout le monde voit, et que le Traqueur ne franchit pas
function World:dome(p, radius, seconds)
	local r = root(p)
	if not r then
		return
	end
	local shell = Instance.new("Part")
	shell.Name = "Dome"
	shell.Shape, shell.Size = Enum.PartType.Ball, Vector3.one * radius * 2
	shell.Material, shell.Color, shell.Transparency = Enum.Material.ForceField, Color3.fromRGB(96, 170, 255), 0.1
	shell.Anchored, shell.CanCollide, shell.CanQuery, shell.CanTouch, shell.CastShadow = true, false, false, false, false
	shell.Position = r.Position
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = shell.Color, radius * 2, 2
	light.Parent = shell
	shell.Parent = self.arena.folder
	self.shelter = { at = r.Position, radius = radius, stop = os.clock() + seconds }
	self:soundAt(shell, Sounds.Dread.swell, 1, 60)
	Debris:AddItem(shell, seconds)
end

function World:sheltered(p)
	local s, r = self.shelter, root(p)
	return s ~= nil and r ~= nil and os.clock() < s.stop and (r.Position - s.at).Magnitude < s.radius
end

-- Un bruit à l'endroit de ce joueur
function World:noise(p, radius)
	local r = root(p)
	if self.stalker and r and r.Position.Y > -4 then
		self.stalker:noise(Vector3.new(r.Position.X, 0, r.Position.Z), radius)
	end
end

-- ===== Lumières =====
local DEAD = Color3.fromRGB(34, 34, 38) -- le verre d'une lampe éteinte
function World:_applyLights(mode)
	local settings = {
		warm = { true, nil, 1.5 },
		night = { false, DEAD, 1.5 }, -- la partie se joue sans plafonnier
		dim = { false, DEAD, 1.5 },
		alarm = { true, Color3.fromRGB(255, 40, 30), 0.9 },
		lit = { true, nil, 1.1 }, -- le générateur est plein : la maison est rallumée pour la nuit
		off = { false, DEAD, 1.5 },
	}
	local s = settings[mode]
	local theme = Themes[self.arena.id]
	local themeColor = theme.lamp
	if mode == "warm" or mode == "lit" then
		self:_ambient(if mode == "lit" then 0.4 else 0.65)
	else
		local base = if mode == "night" then Config.NightAmbient else Config.HuntNight
		local level = if mode == "off" then 0.35 else 1
		Lighting.Ambient = Color3.new():Lerp(base, level)
		Lighting.OutdoorAmbient = Color3.new():Lerp(Config.NightOutdoor, level)
	end
	for _, lamp in self.arena.lamps do
		local color = s[2] or themeColor
		lamp.light.Enabled = s[1]
		lamp.light.Color = if s[1] then color else themeColor
		lamp.light.Brightness = s[3] * (lamp.power or 1) * (if lamp.spot then 0.55 else 1)
		if lamp.spot then
			lamp.spot.Enabled, lamp.spot.Color = s[1], lamp.light.Color
			lamp.spot.Brightness = s[3] * lamp.power * 1.8
		end
		lamp.part.Color = color
		lamp.part:SetAttribute("Dead", not s[1]) -- chez le joueur, elle peut quand même grésiller
	end
	-- Les veilleuses tiennent pendant la chasse, mais pas quand le courant est coupé
	for _, light in self.arena.practicals or {} do
		light.light.Enabled = mode ~= "off"
		light.part.Color = if mode ~= "off" then light.color else Color3.new(0, 0, 0)
	end
end

function World:_ambient(level)
	local theme = Themes[self.arena.id]
	Lighting.Ambient = Color3.new():Lerp(theme.ambient, level)
	Lighting.OutdoorAmbient = Color3.new():Lerp(theme.outdoor, level)
end

function World:lights(mode)
	self.lightMode = mode
	self.sabotageToken += 1
	self:_applyLights(mode)
end

function World:sabotage(duration)
	self.sabotageToken += 1
	local token = self.sabotageToken
	self:_applyLights("off")
	self:sound("sabotage")
	task.delay(duration, function()
		if self.sabotageToken == token then
			self:_applyLights(self.lightMode)
		end
	end)
end

-- ===== Avatars =====
-- Le Double démasqué : chaque joueur affiche le monstre sculpté (voir Mutation)
function World:_monster(p)
	if p.model then
		p.model:SetAttribute("MonsterLook", p.look)
		p.model:SetAttribute("MonsterCry", p.cry)
		p.model:SetAttribute("Monster", true)
	end
end

function World:_clearMonster(p)
	if p.model then
		p.model:SetAttribute("Monster", nil)
	end
end

-- `p` prend l'apparence de `source` (ou la sienne si source == p)
function World:look(p, source)
	local h = humanoid(p)
	if not h or not source.desc then
		return
	end
	self:_clearMonster(p)
	local ok, message = pcall(function()
		h:ApplyDescriptionAsync(source.desc)
	end)
	if not ok then
		warn("Copie d'avatar impossible : " .. tostring(message))
	end
end

-- Niveau et titre au-dessus de la tête, au lobby seulement. Chaque client traduit le titre.
function World:rank(model, level, title)
	local r = root({ model = model })
	if not r then
		return
	end
	local old = r:FindFirstChild("Rank")
	if old then
		old:Destroy()
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Rank"
	gui.Size = UDim2.fromScale(6, 0.9)
	gui.StudsOffset = Vector3.new(0, 4.9, 0)
	gui.MaxDistance = 50
	local text = Instance.new("TextLabel")
	text.Name = "RankText"
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.GothamBlack
	text.TextScaled = true
	text.TextColor3 = Color3.fromRGB(255, 205, 60)
	text.TextStrokeTransparency = 0.3
	text.Text = "⭐ " .. level
	text:SetAttribute("Level", level)
	text:SetAttribute("TextKey", title)
	text.Parent = gui
	gui.Parent = r
end

function World:plate(p, name, totem)
	local r = root(p)
	if not r then
		return
	end
	local old = r:FindFirstChild("Plate")
	if old then
		old:Destroy()
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Plate"
	-- Petit, et seulement de tout près : un nom qui flotte à l'autre bout du couloir tue la peur
	gui.Size = UDim2.fromScale(3.4, if totem then 1.7 else 0.6)
	gui.StudsOffset = Vector3.new(0, if totem then 3.6 else 2.9, 0)
	gui.MaxDistance = if totem then 26 else 20 -- un totem se mérite : il faut s'approcher
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.TextScaled = true
	text.Font = Enum.Font.GothamBold
	text.TextColor3 = Color3.fromRGB(196, 190, 182)
	text.TextTransparency, text.TextStrokeTransparency = 0.15, 0.6
	text.Text = if totem then totem .. "\n" .. name else name
	text.Parent = gui
	gui.Parent = r
end

-- ===== Positions =====
function World:_place(p, cframe, frozen)
	local r = root(p)
	if not r then
		return
	end
	r.Anchored = frozen
	r.AssemblyLinearVelocity = Vector3.zero
	p.model:PivotTo(cframe)
	if p.isBot and not frozen then
		r:SetNetworkOwner(nil)
	end
end

function World:scatter(list)
	local spots = Rules.shuffle(self.rng, self.arena.spawns)
	for i, p in list do
		local spot = spots[(i - 1) % #spots + 1]
		self:_place(p, CFrame.new(spot) * CFrame.Angles(0, self.rng:NextNumber() * 2 * math.pi, 0), false)
	end
end

function World:room(p)
	local r = root(p)
	return self:_nearestRoom(if r then r.Position else Vector3.zero).key
end

function World:distance(p, q)
	local a, b = root(p), root(q)
	return if a and b then (a.Position - b.Position).Magnitude else math.huge
end

local TRIAL_NIGHT = 0.16 -- lumière générale au procès
function World:trial(a, b, voters)
	local center = self.map.trial
	self:_ambient(TRIAL_NIGHT) -- deux îlots de lumière dans le noir : les suspects
	for letter, p in { A = a, B = b } do
		local spot = self.map.podiums[letter]
		self:_place(p, CFrame.lookAt(spot, spot + Vector3.new(0, 0, 1)), true)
		self:send(p, "role", {
			isDouble = p == self.round.double,
			isTarget = p == self.round.target,
			text = { k = "role.suspect", side = letter },
		})
	end
	for i, p in voters do
		local spot = center + Vector3.new((i - (#voters + 1) / 2) * math.min(5, 50 / #voters), 3.5, 15)
		self:_place(p, CFrame.lookAt(spot, Vector3.new(0, spot.Y, center.Z)), true)
		self:send(p, "role", { text = "role.voter" })
	end
	self.trialCamera = CFrame.lookAt(center + Vector3.new(0, 9, 24), center + Vector3.new(0, 5, 0))
	self:send(nil, "camera", { cframe = self.trialCamera })
end

local TEXTURES = {
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
	sparkles = "rbxasset://textures/particles/sparkles_main.dds",
}

-- Effet cosmétique : aura légère dans le lobby, explosion au moment du démasquage
function World:effect(p, effect, burst)
	local r = root(p)
	if not r then
		return
	end
	local old = r:FindFirstChild("Effect")
	if old then
		old:Destroy()
	end
	if not effect or not effect.texture then
		return
	end
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Effect"
	emitter.Texture = TEXTURES[effect.texture]
	emitter.Color = ColorSequence.new(effect.color)
	emitter.LightEmission = 0.8
	emitter.Size = NumberSequence.new(if burst then 3 else 1, 0)
	emitter.Lifetime = NumberRange.new(1, 2)
	emitter.Speed = NumberRange.new(if burst then 12 else 2)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rate = if burst then 60 else 12
	emitter.Parent = r
	if burst then
		emitter:Emit(80)
		-- Doit disparaître : à la nuit suivante, il trahirait le Double
		task.delay(4, function()
			emitter:Destroy()
		end)
	end
end

function World:reveal(suspects, double, _side)
	self:_monster(double) -- le masque tombe
	self:plate(double, double.name, nil)
	if double.player then
		self:effect(double, Data.effect(double.player), true)
	end
	for _, p in suspects do
		local highlight = Instance.new("Highlight")
		highlight.Name = "Reveal"
		highlight.FillColor = if p == double then Color3.fromRGB(255, 0, 0) else Color3.fromRGB(60, 255, 110)
		highlight.FillTransparency = if p == double then 1 else 0.6
		highlight.OutlineColor = highlight.FillColor
		highlight.Parent = p.model
		task.delay(6, function()
			highlight:Destroy()
		end)
	end
end

-- La scène de fin se joue dans la salle du procès, avec le vrai visage du Double
function World:finale(double)
	self:_ambient(1)
	task.spawn(function()
		local ok, model = pcall(function()
			return Players:CreateHumanoidModelFromDescriptionAsync(double.desc, Enum.HumanoidRigType.R15)
		end)
		if not ok then
			warn("Avatar de fin indisponible : " .. tostring(model))
			return
		end
		for _, object in model:GetDescendants() do
			if object:IsA("BasePart") then
				object.Anchored, object.CanCollide = true, false
			elseif object:IsA("LuaSourceContainer") then
				object:Destroy()
			elseif object:IsA("Humanoid") then
				object.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
				object.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
			end
		end
		model.Name = "Finale"
		model.Parent = ReplicatedStorage
		Debris:AddItem(model, 12)
	end)
	return { look = double.look, cry = double.cry }
end

-- LE DÉCOR DU PROCÈS, un par nuit : une cave nue, puis une morgue, puis un abattoir
function World:court(night)
	self:_uncourt()
	local center = self.map.trial
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Court", workspace
	self.courtroom = folder
	local function piece(size, at, material, color, shape)
		local p = Instance.new("Part")
		p.Size, p.CFrame, p.Material, p.Color = size, CFrame.new(center) * at, material, color
		p.Shape = shape or Enum.PartType.Block
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Parent = folder
		return p
	end
	local function glow(at, color, range, power)
		local p = piece(Vector3.one * 0.2, CFrame.new(at), Enum.Material.SmoothPlastic, color)
		p.Transparency = 1
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = color, range, power
		light.Parent = p
	end
	local steel, rust = Color3.fromRGB(62, 64, 70), Color3.fromRGB(74, 46, 34)
	if night == 2 then -- des corps suspendus dans des sacs, derrière eux
		local cloth = Color3.fromRGB(58, 54, 48)
		for i, x in { -14.5, -10.6, -3.4, 0.2, 3.6, 10.4, 14.2 } do
			local z = -7.5 - i % 3 * 2.2
			local low = 4.4 + i % 2 * 1.3
			for k = 0, math.floor((24 - low - 6) / 0.7) do
				piece(Vector3.new(0.14, 0.8, 0.36), CFrame.new(x, 24 - k * 0.7, z) * CFrame.Angles(0, k % 2 * math.pi / 2, 0), Enum.Material.Metal, rust)
			end
			local lean = CFrame.new(x, low + 2.6, z) * CFrame.Angles(0.05 * (i % 3 - 1), i * 1.3, 0.06 * (i % 2 * 2 - 1))
			piece(Vector3.new(6, 2, 2), lean * CFrame.Angles(0, 0, math.pi / 2), Enum.Material.Fabric, cloth, Enum.PartType.Cylinder)
			piece(Vector3.new(2, 1.9, 2), lean * CFrame.new(0, 2.9, 0), Enum.Material.Fabric, cloth, Enum.PartType.Ball)
			piece(Vector3.new(2, 1.7, 2), lean * CFrame.new(0, -2.9, 0), Enum.Material.Fabric, Color3.fromRGB(52, 20, 18), Enum.PartType.Ball)
			for _, y in { -1.6, 0.2, 1.9 } do -- la corde qui les serre
				piece(Vector3.new(0.18, 2.12, 2.12), lean * CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.pi / 2), Enum.Material.Fabric, Color3.fromRGB(34, 28, 22), Enum.PartType.Cylinder)
			end
			if Config.Blood then
				Blood.pool(folder, center + Vector3.new(x, 0.06, z), 1.1, self.rng)
			end
		end
		glow(Vector3.new(0, 10, -13), Color3.fromRGB(150, 176, 196), 24, 0.7)
	elseif night >= 3 then -- des chaînes, des crochets, du rouge
		for i, x in { -15, -12, -3.2, 0, 3.2, 12, 15 } do
			local long = 9 + (i * 5 % 4) * 1.6
			for k = 0, math.floor(long / 0.7) do
				piece(Vector3.new(0.16, 0.8, 0.42), CFrame.new(x, 24 - k * 0.7, -9 - i % 2 * 3) * CFrame.Angles(0, k % 2 * math.pi / 2, 0), Enum.Material.Metal, rust)
			end
			local low = 24 - long
			piece(Vector3.new(0.22, 1.7, 0.22), CFrame.new(x, low - 1, -9 - i % 2 * 3), Enum.Material.Metal, steel)
			piece(Vector3.new(0.22, 1.1, 0.22), CFrame.new(x + 0.4, low - 1.6, -9 - i % 2 * 3) * CFrame.Angles(0, 0, -0.7), Enum.Material.Metal, steel)
		end
		for _, s in { -1, 1 } do
			glow(Vector3.new(s * 13, 13, -6), Color3.fromRGB(255, 30, 20), 34, 2.6)
		end
		glow(Vector3.new(0, 9, -13), Color3.fromRGB(255, 26, 16), 26, 2.2)
		if Config.Blood then
			for i, x in { -8, 0.5, 9 } do
				Blood.splash(folder, CFrame.new(center + Vector3.new(x, 9 + i % 2 * 2, -29.4)) * CFrame.Angles(0, math.pi, 0), 2, self.rng)
			end
			for _, x in { -7, 7 } do
				Blood.pool(folder, center + Vector3.new(x, 2.06, -0.6), 2.2, self.rng)
			end
			Blood.trail(folder, center + Vector3.new(0, 0.06, 11), center + Vector3.new(0, 0.06, -12), self.rng)
		end
	end
end

function World:_uncourt()
	if self.courtroom then
		self.courtroom:Destroy()
		self.courtroom = nil
	end
end

function World:trialBeast(suspects)
	self:send(nil, "final", { step = "enter", spots = self.map.podiums, models = { A = suspects.A.model, B = suspects.B.model } })
end

-- LA SENTENCE, vue par toute la salle. « floor » : le socle l'avale ; « ceiling » : quelque chose le tire en l'air ;
-- « rush » : le noir, un hurlement, et la place est vide.
function World:sentence(p, kind)
	local model, r = p.model, root(p)
	if not model or not r then
		return
	end
	self:soundAt(r, Sounds.Monster.bone, 4, 120)
	if kind == "rush" then
		local center = self.map.trial
		self:send(nil, "blink", { seconds = 0.9 })
		self:wait(0.3)
		self:soundAt(r, Sounds.Monster.cry, 4, 200)
		if Config.Blood then
			local spot = r.Position
			Blood.pool(self.courtroom or workspace, Vector3.new(spot.X, center.Y + 2.09, spot.Z), 3, self.rng)
		end
		model:PivotTo(model:GetPivot() + Vector3.new(0, -16, 0))
		self:wait(2.2) -- la lumière revient : sa place est vide, le sang est là
		return
	end
	local from, way = model:GetPivot(), if kind == "ceiling" then 1 else -1
	local start = self:now()
	while self:now() - start < 1.1 and model.Parent do
		local k = (self:now() - start) / 1.1
		model:PivotTo((from + Vector3.new(0, way * 18 * k ^ 3, 0)) * CFrame.Angles(0.25 * math.sin(k * 26), 0, 0.2 * math.sin(k * 21)))
		task.wait()
	end
	self:soundAt(r, Sounds.Haunt.knock, 5, 120)
end

-- La dernière épreuve : la caméra s'approche des deux suspects, puis revient
-- La salle s'éteint : il ne reste qu'un projecteur sur chaque suspect.
function World:mirrorView(on)
	local center = self.map.trial
	self:_ambient(if on then 0.12 else TRIAL_NIGHT)
	for _, beam in self.beams or {} do
		beam:Destroy()
	end
	self.beams = {}
	for _, spot in if on then self.map.podiums else {} do
		local beam = Instance.new("Part")
		beam.Name = "MirrorBeam"
		beam.Size, beam.Transparency = Vector3.one * 0.2, 1
		beam.Anchored, beam.CanCollide, beam.CanQuery, beam.CanTouch = true, false, false, false
		beam.Position = spot + Vector3.new(0, 11, 2)
		local light = Instance.new("SpotLight")
		light.Face, light.Angle, light.Range, light.Brightness = Enum.NormalId.Bottom, 44, 26, 9
		light.Color, light.Shadows = Color3.fromRGB(226, 232, 255), true
		light.Parent = beam
		beam.Parent = workspace
		table.insert(self.beams, beam)
	end
	self:send(nil, "camera", {
		cframe = if on then CFrame.lookAt(center + Vector3.new(0, 7.5, 13.5), center + Vector3.new(0, 5, 0)) else self.trialCamera,
	})
end

function World:endTrial(alive)
	self:_uncourt()
	self:send(nil, "photo", {})
	self:send(nil, "camera", {})
	self:scatter(alive)
end

function World:kill(p)
	local h, r = humanoid(p), root(p)
	local at = r and r.Position
	if r then
		r.Anchored = false
	end
	if h and h.Health > 0 then
		h.Health = 0
	end
	local player = p.player
	if player then
		task.delay(3, function()
			-- Encore éliminé dans la même partie : il revient en fantôme, là où il est mort
			if player.Parent and self.round and self:_participant(player) == p and not p.alive then
				self:_ghost(player, at)
				local models = {}
				for _, other in self.round and self.round:living() or {} do
					table.insert(models, other.model)
				end
				self:send(p, "spectate", { models = models })
			end
		end)
	end
end

-- Un fantôme : il marche dans la maison, traverse les portes, et seuls les autres morts le voient (client/Ghosts)
function World:_ghost(player, at)
	Voice.ghost(player, true) -- avant son nouveau corps : les vivants n'entendent jamais les morts
	player:LoadCharacterAsync()
	local character = player.Character
	local h = character and character:WaitForChild("Humanoid", 8)
	if not h or not character:WaitForChild("HumanoidRootPart", 8) then
		return
	end
	local function vanish(object)
		if object:IsA("BasePart") or object:IsA("Decal") then
			object.Transparency = 1
		elseif object:IsA("BillboardGui") then
			object.Enabled = false
		end
	end
	character:SetAttribute("Ghost", true)
	grouped(character, "Ghost")
	character.DescendantAdded:Connect(vanish)
	for _, object in character:GetDescendants() do
		vanish(object)
	end
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	-- Mort au procès : il revient dans la maison
	local home = self.arena.spawns[1]
	if not at or flat(at, home) > 90 then
		at = home
	end
	character:PivotTo(CFrame.new(at + Vector3.new(0, 1, 0)))
end

-- Un éliminé revient : un corps neuf, et la partie le suit de nouveau
function World:revive(p)
	local player = p.player
	if not player or not player.Parent then
		return false
	end
	local ok = pcall(player.LoadCharacterAsync, player)
	local character = ok and player.Character
	local h = character and character:WaitForChild("Humanoid", 8)
	if not h or not character:WaitForChild("HumanoidRootPart", 8) then
		return false
	end
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	p.model = character
	Voice.ghost(player, false)
	grouped(character, "Body")
	local round = self.round
	h.Died:Connect(function()
		if self.round == round and p.model == character then
			round:eliminate(p)
		end
	end)
	return true
end

-- ===== LA CHASSE FINALE (les règles sont dans War.luau) =====
-- Les morts reviennent, tous en même temps. Renvoie ceux qui sont vraiment là.
function World:rally(list)
	local back, waiting = {}, #list
	for _, p in list do
		task.spawn(function()
			local ok, ready = pcall(if p.isBot then self._rebuild else self.revive, self, p)
			if not ok then
				warn("Retour impossible : " .. tostring(ready))
			elseif ready then
				table.insert(back, p)
			end
			waiting -= 1
		end)
	end
	local limit = os.clock() + 10
	while waiting > 0 and os.clock() < limit do
		task.wait(0.1)
	end
	return table.clone(back) -- un retardataire ne rejoint pas une bataille commencée
end

-- Un bot mort reçoit un corps neuf
function World:_rebuild(p)
	local old = p.model
	local fresh = self:prepareBot(tonumber(string.match(p.id, "%d+")), p.name, p.desc)
	p.model = fresh.model
	if old then
		old:Destroy()
	end
	local round = self.round
	humanoid(p).Died:Connect(function()
		if self.round == round and p.model == fresh.model then
			round:eliminate(p)
		end
	end)
	p.risen = true
	return true
end

-- Les humains ensemble, les monstres au plus loin
function World:muster(humans, monsters)
	local spots = self.arena.spawns
	local home = spots[self.rng:NextInteger(1, #spots)]
	local sorted = table.clone(spots)
	table.sort(sorted, function(a, b)
		return flat(a, home) < flat(b, home)
	end)
	for i, p in humans do
		self:_place(p, CFrame.new(sorted[(i - 1) % math.max(1, math.ceil(#sorted / 3)) + 1]), false)
	end
	for i, p in monsters do
		self:look(p, p) -- son vrai visage, sous le monstre
		self:_clearMonster(p)
		self:_place(p, CFrame.new(sorted[#sorted - (i - 1) % #sorted]), false)
	end
	for _, list in { humans, monsters } do
		for _, p in list do
			self:plate(p, p.name, nil)
			if p.risen then
				p.risen = nil
				if self.startBot then
					self.startBot(p)
				end
			end
		end
	end
	-- Les monstres joués avancent ici : aucun autre ne rôde cette fois
	local token = {}
	self.battle = token
	task.spawn(function()
		while self.battle == token do
			task.wait(0.05)
			for p, ride in table.clone(self.riders) do
				local fine, message = pcall(self._ride, self, p, ride)
				if not fine then
					warn("Bête : " .. tostring(message))
				end
			end
		end
	end)
end

function World:demob()
	self.battle = nil
	for _, tool in self.rifles or {} do
		tool:Destroy()
	end
	self.rifles = nil
	for _, ride in self.riders do
		ride.point:Destroy()
	end
	self.riders = {}
end

-- Le fusil : un vieux modèle à pompe, construit pièce par pièce
function World:arm(p)
	local h = humanoid(p)
	if not h then
		return
	end
	local tool = Instance.new("Tool")
	tool.Name, tool.CanBeDropped, tool.RequiresHandle = "Rifle", false, true
	tool.ManualActivationOnly = true
	local wood, steel = Color3.fromRGB(62, 38, 24), Color3.fromRGB(40, 41, 45)
	local handle
	local function piece(size, at, color, material, shape)
		local part = Instance.new("Part")
		part.Size, part.CFrame, part.Color, part.Material = size, at, color, material
		part.Shape = shape or Enum.PartType.Block
		part.CanCollide, part.CanQuery, part.CanTouch, part.Massless = false, false, false, true
		if handle then
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1, weld.Parent = handle, part, part
		else
			handle = part
			part.Name = "Handle"
		end
		part.Parent = tool
		return part
	end
	local along = CFrame.Angles(0, math.pi / 2, 0)
	piece(Vector3.new(0.24, 0.5, 0.42), CFrame.Angles(0.35, 0, 0), wood, Enum.Material.Wood)
	piece(Vector3.new(0.26, 0.5, 1.5), CFrame.new(0, 0.12, 0.95) * CFrame.Angles(0.12, 0, 0), wood, Enum.Material.Wood)
	piece(Vector3.new(0.28, 0.42, 1), CFrame.new(0, 0.36, -0.45), steel, Enum.Material.Metal)
	piece(Vector3.new(2.7, 0.18, 0.18), CFrame.new(0, 0.46, -2.2) * along, steel, Enum.Material.Metal, Enum.PartType.Cylinder)
	piece(Vector3.new(2.2, 0.17, 0.17), CFrame.new(0, 0.26, -2) * along, steel, Enum.Material.Metal, Enum.PartType.Cylinder)
	piece(Vector3.new(0.34, 0.34, 0.8), CFrame.new(0, 0.24, -1.7), wood, Enum.Material.Wood).Name = "Pump"
	local muzzle = piece(Vector3.one * 0.1, CFrame.new(0, 0.46, -3.6), steel, Enum.Material.Metal)
	muzzle.Name, muzzle.Transparency = "Muzzle", 1
	h:UnequipTools()
	self.rifles = self.rifles or {}
	table.insert(self.rifles, tool)
	tool.Parent = p.model -- dans le personnage : il est déjà en main
end

-- Le serveur refait le tir. Renvoie : tir valable ?, et le monstre touché
function World:fire(p, way, monsters)
	local head = p.model and p.model:FindFirstChild("Head")
	if not head or typeof(way) ~= "Vector3" or not (way.Magnitude > 0.5 and way.Magnitude < 2) then
		return false, nil
	end
	way = way.Unit
	local c, from = Config.War, head.Position
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { self.arena.folder }
	local wall = workspace:Raycast(from, way * c.Range, params)
	local far, struck = if wall then wall.Distance else c.Range, nil
	for _, monster in monsters do
		local r, ride = root(monster), self.riders[monster]
		if r then
			local center = r.Position + Vector3.new(0, 1.2, 0)
			local roof = ride and ride.up and self:roof(monster)
			if roof then
				center = Vector3.new(center.X, roof - 1.5, center.Z)
			end
			local along = (center - from):Dot(way)
			local gap = center - from - way * along
			if along > 0 and along < far + 1.5 and (gap * Vector3.new(1, 0, 1)).Magnitude < c.Width and math.abs(gap.Y) < 4.6 then
				far, struck = along, monster
			end
		end
	end
	self:send(nil, "shot", { model = p.model, to = from + way * far, hit = struck ~= nil })
	return true, struck
end

-- Dans le décor : chaque client efface son corps (client/Prowler)
function World:camo(p, on)
	local ride = self.riders[p]
	if ride then
		ride.point:SetAttribute("Camo", on or nil)
	end
end

function World:expose(monsters)
	for _, p in monsters do
		local ride = self.riders[p]
		if ride then
			ride.point:SetAttribute("Exposed", true)
		end
	end
end

-- Un monstre tombe : son cri s'étrangle, et il ne reste qu'un corps humain
function World:fell(p)
	local r = root(p)
	if r then
		self:soundAt(r, Sounds.Monster.cry, 4, 220)
		self:soundAt(r, Sounds.Monster.bone, 4, 120)
		if Config.Blood then
			Blood.murder(self.arena.folder.Parent, self.arena.folder, r.Position)
		end
	end
end

-- ===== Préparation / nettoyage =====
function World:preparePlayer(player)
	player:LoadCharacterAsync()
	local character = player.Character
	local h = character and character:WaitForChild("Humanoid", 10)
	if not h or not character:WaitForChild("HumanoidRootPart", 10) then
		return nil
	end
	local deadline = os.clock() + 6
	while player.Parent and not player:HasAppearanceLoaded() and os.clock() < deadline do
		task.wait(0.1)
	end
	if not player.Parent then
		return nil
	end
	grouped(character, "Body")
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	return {
		id = tostring(player.UserId),
		name = player.DisplayName,
		isBot = false,
		player = player,
		model = character,
		desc = h:GetAppliedDescription(),
	}
end

-- Un vrai personnage du catalogue Roblox ; à défaut, un corps simple coloré
local outfits = {}
function World:_botLook(index)
	if index == 1 then
		self.wardrobe = Rules.shuffle(self.rng, Config.BotOutfits)
	end
	local id = self.wardrobe[(index - 1) % #self.wardrobe + 1]
	if not outfits[id] then
		local ok, result = pcall(function()
			return Players:GetHumanoidDescriptionFromOutfitIdAsync(id)
		end)
		if ok then
			outfits[id] = result
		else
			warn("Tenue " .. id .. " indisponible : " .. tostring(result))
		end
	end
	if outfits[id] then
		return outfits[id]:Clone()
	end
	local rng = self.rng
	local desc = Instance.new("HumanoidDescription")
	local skin = Color3.fromHSV(0.07, rng:NextNumber(0.25, 0.6), rng:NextNumber(0.45, 0.95))
	local pants = Color3.fromHSV(rng:NextNumber(), 0.5, 0.35)
	desc.HeadColor, desc.LeftArmColor, desc.RightArmColor = skin, skin, skin
	desc.TorsoColor = Color3.fromHSV(rng:NextNumber(), 0.7, 0.75)
	desc.LeftLegColor, desc.RightLegColor = pants, pants
	return desc
end

function World:prepareBot(index, name, known)
	local desc = known or self:_botLook(index)
	local model = Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
	model.Name = "Bot" .. index
	local h = model:FindFirstChildOfClass("Humanoid")
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	h.WalkSpeed = Config.BotWalkSpeed
	grouped(model, "Body")
	model:PivotTo(CFrame.new(self.arena.spawns[1]))
	model.Parent = workspace
	return { id = "bot" .. index, name = name, isBot = true, model = model, desc = desc }
end

function World:cleanup(participants)
	for _, p in participants do
		if p.isBot and p.model then
			p.model:Destroy()
		end
	end
	for id in self.traps do
		self:removeTrap(id)
	end
	self:demob()
	self:endEvent()
	self:clearHeads()
	Blood.clean(self.arena.folder.Parent)
	self:_uncourt()
	self:lights("warm")
	self:resetFuses()
end

return World
