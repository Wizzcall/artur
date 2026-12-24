--[[
	BodyFactory (ModuleScript) — ServerScriptService/BodyFactory
	Fabrique un footballeur simulé par le serveur : arbitres (RefereeBody) et joueurs ordinateur (BotManager).
	Même corps que les joueurs (BodyRig) ; ses mouvements sont calculés par chaque client (BodyMotion).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BodyRig = require(ReplicatedStorage.Modules.BodyRig)

local BodyFactory = {}

BodyFactory.Skins = {
	Color3.fromRGB(244, 204, 172),
	Color3.fromRGB(224, 172, 132),
	Color3.fromRGB(198, 134, 92),
	Color3.fromRGB(141, 85, 52),
	Color3.fromRGB(92, 58, 40),
}

-- Renvoie { model, humanoid, root } ; le modèle n'a pas encore de parent
function BodyFactory.create(name, skin, group)
	local model = BodyRig.create(name)
	model:SetAttribute("Skin", skin)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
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
	return { model = model, humanoid = humanoid, root = root }
end

-- À appeler une fois le modèle dans Workspace
function BodyFactory.start(body)
	pcall(function()
		body.root:SetNetworkOwner(nil) -- toujours simulé par le serveur
	end)
end

return BodyFactory
