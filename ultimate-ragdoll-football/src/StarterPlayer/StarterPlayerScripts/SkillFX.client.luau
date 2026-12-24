--[[
	SkillFX (LocalScript) — StarterPlayer/StarterPlayerScripts/SkillFX
	Animations des dribbles et du tacle debout, aura du geste spécial : 100 % visuel, pour tous les joueurs.
	Le corps est animé par l'articulation racine (C0), sans animation à importer. Compatible R15 et R6.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local ElementFX = require(Modules:WaitForChild("ElementFX"))
local SkillDefinitions = require(Modules:WaitForChild("SkillDefinitions"))
local SoundKit = require(Modules:WaitForChild("SoundKit"))

local AURA = "URF_SpecialAura"
-- Comme dans la bande-annonce : le retourné s'enflamme, l'ultra vitesse est chargée de foudre
local ELEMENTS = { Retourne = "Fire", Vitesse = "Lightning" }
local burning = setmetatable({}, { __mode = "k" }) -- [joueur] = éteindre
local running = {} -- [Motor6D] = { base, started, duration, pose }

local function joint(character, partName, jointName)
	local part = character:FindFirstChild(partName)
	local found = part and part:FindFirstChild(jointName)
	return found and found:IsA("Motor6D") and found or nil
end

-- pose(t) : t de 0 à 1 → rotation ajoutée ; base restaurée à la fin
local function play(motor, duration, pose, after)
	if not motor then
		return
	end
	local current = running[motor]
	local base = current and current.base or motor.C0
	running[motor] = { base = base, started = os.clock(), duration = duration, pose = pose, after = after }
end

RunService.RenderStepped:Connect(function()
	for motor, info in running do
		local t = (os.clock() - info.started) / info.duration
		if not motor.Parent then
			running[motor] = nil
		elseif t >= 1 then
			motor.C0 = info.base
			running[motor] = nil
		else
			motor.C0 = info.after and info.base * info.pose(t) or info.pose(t) * info.base
		end
	end
end)

local function wave(t)
	return math.sin(t * math.pi)
end

local function animate(character, id)
	local body = joint(character, "LowerTorso", "Root") or joint(character, "HumanoidRootPart", "RootJoint")
	local leg = joint(character, "RightUpperLeg", "RightHip")
	local move = SkillDefinitions.Moves[id]
	if not move then
		return
	end
	local spin, lean = math.rad(move.spin or 0), math.rad(move.lean or 0)
	play(body, move.spin and 0.55 or 0.4, function(t)
		local sway = move.slot == "Side" and math.sin(t * math.pi * 2) or 0
		return CFrame.Angles(-lean * wave(t), spin * t, lean * sway)
	end)
	play(leg, 0.4, function(t)
		return CFrame.Angles(math.rad(45) * wave(t), 0, math.rad(20) * wave(t))
	end, true)
end

local function refreshAura(player)
	if burning[player] then
		burning[player]()
		burning[player] = nil
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local old = root:FindFirstChild(AURA)
	if old then
		old:Destroy()
	end
	local special = SkillDefinitions.Specials[player:GetAttribute("SpecialActive")]
	if not special then
		return
	end
	SoundKit.play("Special", root)
	local element = ELEMENTS[player:GetAttribute("SpecialActive")]
	if element then
		burning[player] =
			ElementFX.attach(root, element, Players.LocalPlayer:GetAttribute("Setting_EffectsQuality") or 2)
		return
	end
	local color = Color3.fromRGB(special.color[1], special.color[2], special.color[3])
	local attachment = Instance.new("Attachment")
	attachment.Name = AURA
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color)
	emitter.Size = NumberSequence.new(0.8, 0)
	emitter.Lifetime = NumberRange.new(0.4, 0.8)
	emitter.Rate = Players.LocalPlayer:GetAttribute("Setting_EffectsQuality") == 1 and 15 or 45
	emitter.Speed = NumberRange.new(2, 6)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.LightEmission = 0.8
	emitter.Parent = attachment
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 14
	light.Brightness = 3
	light.Parent = attachment
	attachment.Parent = root
end

local function onPlayer(player)
	player:GetAttributeChangedSignal("SkillMove"):Connect(function()
		local id = string.match(player:GetAttribute("SkillMove") or "", "^(%w+)#")
		if id and player.Character and player.Character:GetAttribute("Ragdolled") ~= true then
			animate(player.Character, id)
		end
	end)
	player:GetAttributeChangedSignal("SpecialActive"):Connect(function()
		refreshAura(player)
	end)
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	onPlayer(player)
end
