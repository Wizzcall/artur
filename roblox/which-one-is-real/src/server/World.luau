-- Pont entre les règles (Round) et Roblox : avatars, téléportations, lumières, fusibles.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage.Shared.Config)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Data = require(script.Parent.Data)

local World = {}
World.__index = World

function World.new(map, remote)
	local self = setmetatable({}, World)
	self.map = map
	self.remote = remote
	self.round = nil
	self.rng = Random.new()
	self.lightMode = "warm"
	self.sabotageToken = 0
	self.fuses = {}
	self.sounds = {}
	for name, id in Config.Sounds do
		local sound = Instance.new("Sound")
		sound.Name = name
		sound.SoundId = id
		sound.Volume = 0.8
		sound.Parent = SoundService
		self.sounds[name] = sound
	end
	self:_buildPrompts()
	return self
end

local function root(p)
	return p.model and p.model:FindFirstChild("HumanoidRootPart")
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
	if self.sounds[name] then
		self.sounds[name]:Play()
	end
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
	holder.Position = Vector3.new(if r.Position.X < 0 then -20 else 20, 6, if r.Position.Z < 0 then -20 else 20)
	holder.Parent = workspace
	local sound = Instance.new("Sound")
	sound.SoundId = Config.Scream
	sound.Volume = 1.5
	sound.RollOffMinDistance = 25
	sound.RollOffMaxDistance = 160
	sound.Parent = holder
	sound:Play()
	Debris:AddItem(holder, 10)
end

-- Bloque la porte la plus proche ; faux s'il n'y en a pas
function World:lockDoor(p)
	local r = root(p)
	if not r then
		return false
	end
	local door, best = nil, Config.LockRange
	for _, candidate in self.map.doors do
		local distance = ((candidate.Position - r.Position) * Vector3.new(1, 0, 1)).Magnitude
		if distance <= best and not candidate.CanCollide then
			door, best = candidate, distance
		end
	end
	if not door then
		return false
	end
	door.CanCollide = true
	door.Transparency = 0
	task.delay(Config.LockTime, function()
		door.CanCollide = false
		door.Transparency = 1
	end)
	return true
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
	for _, position in self.map.fuseSpots do
		local fuse = Instance.new("Part")
		fuse.Name = "Fuse"
		fuse.Size = Vector3.new(0.8, 2, 0.8)
		fuse.Position = position
		fuse.Color = Color3.fromRGB(255, 220, 60)
		fuse.Material = Enum.Material.Neon
		fuse.Anchored = true
		fuse.CanCollide = false
		fuse.Parent = self.map.folder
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
	prompt.Parent = self.map.generator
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
	self:resetFuses()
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
	for _ = 1, 5 do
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

-- ===== Lumières =====
function World:_applyLights(mode)
	local settings = {
		warm = { true, Color3.fromRGB(255, 190, 120), 1.4 },
		dim = { true, Color3.fromRGB(150, 160, 230), 0.6 },
		off = { false, Color3.new(0, 0, 0), 0 },
	}
	local s = settings[mode]
	for _, lamp in self.map.lamps do
		lamp.light.Enabled = s[1]
		lamp.light.Color = s[2]
		lamp.light.Brightness = s[3]
		lamp.part.Color = s[2]
	end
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
-- `p` prend l'apparence de `source` (ou la sienne si source == p)
function World:look(p, source)
	local h = humanoid(p)
	if not h or not source.desc then
		return
	end
	local ok, message = pcall(function()
		h:ApplyDescriptionAsync(source.desc)
	end)
	if not ok then
		warn("Copie d'avatar impossible : " .. tostring(message))
	end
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
	gui.Size = UDim2.fromScale(6, if totem then 3 else 1.3)
	gui.StudsOffset = Vector3.new(0, if totem then 4.6 else 3.7, 0)
	gui.MaxDistance = 70
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.TextScaled = true
	text.Font = Enum.Font.GothamBold
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.4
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
	local spots = Rules.shuffle(self.rng, self.map.spawns)
	for i, p in list do
		local spot = spots[(i - 1) % #spots + 1]
		self:_place(p, CFrame.new(spot) * CFrame.Angles(0, self.rng:NextNumber() * 2 * math.pi, 0), false)
	end
end

function World:room(p)
	local r = root(p)
	return if r then Rules.roomAt(r.Position.X, r.Position.Z) else "living"
end

function World:distance(p, q)
	local a, b = root(p), root(q)
	return if a and b then (a.Position - b.Position).Magnitude else math.huge
end

function World:trial(a, b, voters)
	local center = self.map.trial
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
		local spot = center + Vector3.new((i - (#voters + 1) / 2) * 5, 3.5, 15)
		self:_place(p, CFrame.lookAt(spot, Vector3.new(0, spot.Y, center.Z)), true)
		self:send(p, "role", { text = "role.voter" })
	end
	self:send(nil, "camera", {
		cframe = CFrame.lookAt(center + Vector3.new(0, 9, 24), center + Vector3.new(0, 5, 0)),
	})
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
	self:look(double, double) -- le masque tombe
	self:plate(double, double.name .. " 👹", nil)
	if double.player then
		self:effect(double, Data.effect(double.player), true)
	end
	for _, p in suspects do
		local highlight = Instance.new("Highlight")
		highlight.Name = "Reveal"
		highlight.FillColor = if p == double then Color3.fromRGB(255, 0, 0) else Color3.fromRGB(60, 255, 110)
		highlight.FillTransparency = 0.6
		highlight.Parent = p.model
		task.delay(6, function()
			highlight:Destroy()
		end)
	end
end

function World:endTrial(alive)
	self:send(nil, "camera", {})
	self:scatter(alive)
end

function World:kill(p)
	local h, r = humanoid(p), root(p)
	if r then
		r.Anchored = false
	end
	if h and h.Health > 0 then
		h.Health = 0
	end
	local player = p.player
	if player then
		task.delay(3, function()
			-- Encore éliminé dans la même partie : retour au lobby en spectateur
			if player.Parent and self.round and self:_participant(player) == p and not p.alive then
				player:LoadCharacterAsync()
				local models = {}
				for _, other in self.round and self.round:living() or {} do
					table.insert(models, other.model)
				end
				self:send(p, "spectate", { models = models })
			end
		end)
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

function World:prepareBot(index, name)
	local rng = self.rng
	local desc = Instance.new("HumanoidDescription")
	local skin = Color3.fromHSV(0.07, rng:NextNumber(0.25, 0.6), rng:NextNumber(0.45, 0.95))
	local shirt = Color3.fromHSV(rng:NextNumber(), 0.7, 0.75)
	local pants = Color3.fromHSV(rng:NextNumber(), 0.5, 0.35)
	desc.HeadColor, desc.LeftArmColor, desc.RightArmColor = skin, skin, skin
	desc.TorsoColor = shirt
	desc.LeftLegColor, desc.RightLegColor = pants, pants
	local model = Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
	model.Name = "Bot" .. index
	local h = model:FindFirstChildOfClass("Humanoid")
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	h.WalkSpeed = Config.BotWalkSpeed
	model:PivotTo(CFrame.new(self.map.spawns[1]))
	model.Parent = workspace
	return { id = "bot" .. index, name = name, isBot = true, model = model, desc = desc }
end

function World:cleanup(participants)
	for _, p in participants do
		if p.isBot and p.model then
			p.model:Destroy()
		end
	end
	self:lights("warm")
	self:resetFuses()
end

return World
