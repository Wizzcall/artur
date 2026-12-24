--[[
	OutfitFX (LocalScript) — StarterPlayer/StarterPlayerScripts/OutfitFX
	Effets signature des collections, visibles par tous, 100 % visuels (calculés chez chaque client).
	Le serveur publie seulement des attributs sur le joueur :
	  OutfitFX (collection portée), PowerShots et Tackles (compteurs), Sprinting.
]]

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = require(Modules:WaitForChild("Remotes"))
local SoundKit = require(Modules:WaitForChild("SoundKit"))

local localPlayer = Players.LocalPlayer
local matchState = ReplicatedStorage:WaitForChild("MatchState")
local FX_NAME = "URF_OutfitFX"

local function lowQuality()
	return localPlayer:GetAttribute("Setting_EffectsQuality") == 1
end

local function rootOf(player)
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

---------------------------------------------------------------- Briques

local function fxPart(size, cframe, color, shape)
	local p = Instance.new("Part")
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = Enum.Material.Neon
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = workspace.CurrentCamera -- local, jamais répliqué
	return p
end

local function animate(p, duration, goal)
	TweenService:Create(p, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
	Debris:AddItem(p, duration + 0.1)
end

-- Anneau plat qui s'étend au sol
local function shockwave(position, color, radius, duration)
	local cf = CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2)
	local p = fxPart(Vector3.new(0.15, 1, 1), cf, color, Enum.PartType.Cylinder)
	p.Transparency = 0.35
	animate(p, duration, { Size = Vector3.new(0.05, radius * 2, radius * 2), Transparency = 1 })
end

-- Éclats projetés vers le haut
local function shards(position, colors, count, height)
	count = lowQuality() and count // 3 or count
	for i = 1, count do
		local angle = i / count * math.pi * 2
		local size = 0.3 + math.random() * 0.6
		local p = fxPart(Vector3.new(size, size * 1.6, 0.1), CFrame.new(position), colors[i % #colors + 1])
		local reach = 3 + math.random() * 7
		local offset = Vector3.new(math.cos(angle) * reach, 2 + math.random() * height, math.sin(angle) * reach)
		local spin = CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		animate(p, 0.8 + math.random() * 0.6, { CFrame = CFrame.new(position + offset) * spin, Transparency = 1 })
	end
end

-- Éclair en ligne brisée entre deux points
local function bolt(from, to, color)
	local previous = from
	for i = 1, 7 do
		local jitter = i < 7 and Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 5
			or Vector3.zero
		local point = from:Lerp(to, i / 7) + jitter
		local length = (point - previous).Magnitude
		if length > 0.05 then
			local cf = CFrame.lookAt(previous:Lerp(point, 0.5), point)
			animate(fxPart(Vector3.new(0.3, 0.3, length), cf, color), 0.35, { Transparency = 1 })
		end
		previous = point
	end
end

---------------------------------------------------------------- Effets ponctuels

local GOAL_FX = {
	PHX = function(position)
		shards(position, { rgb(255, 70, 20), rgb(255, 150, 30), rgb(255, 215, 80) }, 42, 16)
		shockwave(position, rgb(255, 120, 30), 12, 0.8)
	end,
	LUM = function(position)
		local colors = { rgb(226, 48, 70), rgb(255, 214, 80), rgb(40, 180, 130), rgb(40, 130, 220), rgb(220, 80, 190) }
		shards(position, colors, 48, 11)
	end,
	LIO = function(position)
		for i = 0, 2 do
			task.delay(i * 0.18, shockwave, position, rgb(255, 200, 70), 14 + i * 5, 0.9)
		end
	end,
}

local function wearing(player, id)
	return player:GetAttribute("OutfitFX") == id
end

Remotes.MatchNotify.OnClientEvent:Connect(function(eventName, payload)
	if (eventName ~= "Goal" and eventName ~= "FreeGoal") or typeof(payload) ~= "table" or payload.ownGoal then
		return
	end
	local scorer = payload.scorerId and Players:GetPlayerByUserId(payload.scorerId)
	local root = scorer and rootOf(scorer)
	local effect = scorer and GOAL_FX[scorer:GetAttribute("OutfitFX")]
	if root and effect then
		effect(root.Position - Vector3.new(0, 2, 0))
	end
end)

-- Corsaires : vague au coup de sifflet
matchState:GetAttributeChangedSignal("State"):Connect(function()
	local state = matchState:GetAttribute("State")
	if state ~= "Playing" and state ~= "Overtime" then
		return
	end
	for _, player in Players:GetPlayers() do
		local root = rootOf(player)
		if root and wearing(player, "CRS") then
			for i = 0, 2 do
				local position = root.Position - Vector3.new(0, 2.6, 0)
				task.delay(i * 0.15, shockwave, position, rgb(110, 230, 220), 7 + i * 3, 0.8)
			end
		end
	end
end)

---------------------------------------------------------------- Effets continus (sprint / course)

local function buildContinuous(root, id)
	local old = root:FindFirstChild(FX_NAME)
	if old then
		old:Destroy()
	end
	if id ~= "NEO" and id ~= "CMT" then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = FX_NAME
	folder:SetAttribute("Id", id)
	folder.Parent = root
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, 1, 0.4)
	top.Parent = root
	local bottom = Instance.new("Attachment")
	bottom.Position = Vector3.new(0, -1.6, 0.4)
	bottom.Parent = root
	folder.Destroying:Connect(function()
		top:Destroy()
		bottom:Destroy()
	end)
	if id == "NEO" then
		local trail = Instance.new("Trail")
		trail.Name = "Effect"
		trail.Attachment0, trail.Attachment1 = top, bottom
		trail.Color = ColorSequence.new(rgb(255, 60, 190), rgb(60, 240, 255))
		trail.Transparency = NumberSequence.new(0.35, 1)
		trail.LightEmission = 0.9
		trail.Lifetime = 0.45
		trail.Enabled = false
		trail.Parent = folder
	else
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "Effect"
		emitter.Color = ColorSequence.new(rgb(200, 140, 255), rgb(110, 200, 255))
		emitter.Size = NumberSequence.new(0.45, 0)
		emitter.Lifetime = NumberRange.new(0.5, 0.9)
		emitter.Rate = lowQuality() and 10 or 28
		emitter.Speed = NumberRange.new(0.5, 2)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.LightEmission = 0.8
		emitter.Enabled = false
		emitter.Parent = bottom
		local reference = Instance.new("ObjectValue")
		reference.Name = "Emitter"
		reference.Value = emitter
		reference.Parent = folder
	end
end

local function updateContinuous(player)
	local root = rootOf(player)
	if not root then
		return
	end
	local id = player:GetAttribute("OutfitFX")
	local folder = root:FindFirstChild(FX_NAME)
	if (folder and folder:GetAttribute("Id")) ~= ((id == "NEO" or id == "CMT") and id or nil) then
		buildContinuous(root, id)
		folder = root:FindFirstChild(FX_NAME)
	end
	if not folder then
		return
	end
	if id == "NEO" then
		folder.Effect.Enabled = player:GetAttribute("Sprinting") == true
	else
		local reference = folder:FindFirstChild("Emitter")
		if reference and reference.Value then
			reference.Value.Enabled = root.AssemblyLinearVelocity.Magnitude > 8
		end
	end
end

---------------------------------------------------------------- Suivi des joueurs

local function onPlayer(player)
	player:GetAttributeChangedSignal("PowerShots"):Connect(function()
		local root = rootOf(player)
		if root and wearing(player, "TMP") then
			local target = root.Position + root.CFrame.LookVector * 2 - Vector3.new(0, 2, 0)
			bolt(target + Vector3.new(0, 26, 0), target, rgb(150, 225, 255))
			shockwave(target, rgb(110, 190, 255), 6, 0.4)
		end
	end)
	player:GetAttributeChangedSignal("Tackles"):Connect(function()
		local root = rootOf(player)
		if root then
			SoundKit.play("Tackle", root)
		end
		if root and wearing(player, "DYN") then
			local colors = { rgb(240, 252, 255), rgb(130, 205, 240), rgb(90, 170, 230) }
			for i = 0, 3 do
				task.delay(i * 0.12, function()
					if root.Parent then
						shards(root.Position - Vector3.new(0, 1.5, 0), colors, 9, 3)
					end
				end)
			end
		end
	end)
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	onPlayer(player)
end

while true do
	for _, player in Players:GetPlayers() do
		updateContinuous(player)
	end
	task.wait(0.15)
end
