--[[
	BodyFactory (ModuleScript) — ServerScriptService/BodyFactory
	Fabrique un corps humain R15 simulé par le serveur : arbitres (RefereeBody) et joueurs ordinateur (BotManager).
	Même silhouette fine que les joueurs (Config.Body), animations de base fournies par Roblox à tous les jeux.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Modules.Config)

local BodyFactory = {}

local ANIMATIONS = {
	Idle = "rbxassetid://507766666",
	Run = "rbxassetid://507767714",
	Jump = "rbxassetid://507765000",
}

BodyFactory.Skins = {
	Color3.fromRGB(244, 204, 172),
	Color3.fromRGB(224, 172, 132),
	Color3.fromRGB(198, 134, 92),
	Color3.fromRGB(141, 85, 52),
	Color3.fromRGB(92, 58, 40),
}

-- Renvoie { model, humanoid, root, tracks } ; le modèle n'a pas encore de parent
function BodyFactory.create(name, skin, group)
	local description = Instance.new("HumanoidDescription")
	for key, value in Config.Body do
		-- HumanoidDescription nomme ces réglages sans « Body » (sauf BodyTypeScale)
		local property = key == "BodyTypeScale" and key or string.gsub(key, "^Body", "")
		description[property] = value
	end
	for _, limb in { "Head", "LeftArm", "LeftLeg", "RightArm", "RightLeg", "Torso" } do
		description[limb .. "Color"] = skin
	end
	local model = Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
	model.Name = name
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.BreakJointsOnDeath = false
	humanoid.RequiresNeck = false
	-- Pièces présentes et à venir (tenue, colliders du ragdoll) dans le bon groupe de collision
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = group
		end
	end
	model.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("BasePart") then
			descendant.CollisionGroup = group
		end
	end)
	return { model = model, humanoid = humanoid, root = root, tracks = {} }
end

-- À appeler une fois le modèle dans Workspace (les animations ne se chargent que là)
function BodyFactory.start(body)
	local animator = body.humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = body.humanoid
	for key, id in ANIMATIONS do
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local ok, track = pcall(function()
			return animator:LoadAnimation(animation)
		end)
		if ok then
			track.Looped = key ~= "Jump"
			body.tracks[key] = track
		end
	end
	if body.tracks.Idle then
		body.tracks.Idle:Play()
	end
	pcall(function()
		body.root:SetNetworkOwner(nil) -- toujours simulé par le serveur
	end)
end

-- Course ou repos selon la vitesse réelle (appelé régulièrement)
function BodyFactory.animate(body, speed)
	local run = body.tracks.Run
	if not run then
		return
	end
	local moving = speed > 1.5
	if moving ~= body.running then
		body.running = moving
		if moving then
			run:Play(0.15)
		else
			run:Stop(0.2)
		end
	end
	if moving then
		run:AdjustSpeed(math.clamp(speed / 16, 0.6, 1.9))
	end
end

return BodyFactory
