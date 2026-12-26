-- Prépare les vrais modèles 3D de monstres et les met à disposition des joueurs.
-- Sources : les modèles officiels de Config.MonsterAssets, et ceux que tu glisses
-- toi-même dans ServerStorage > Monstres (avec un HumanoidRootPart).
local InsertService = game:GetService("InsertService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Monsters = {}

-- Un modèle importé ne garde que son apparence : ni script, ni son, ni collision
local function adopt(source, folder)
	local model = source:Clone()
	for _, object in model:GetDescendants() do
		if object:IsA("LuaSourceContainer") or object:IsA("Sound") or object:IsA("Tool") or object:IsA("BillboardGui") then
			object:Destroy()
		elseif object:IsA("BasePart") then
			object.Anchored = false
			object.CanCollide = false
			object.CanQuery = false
			object.CanTouch = false
			object.Massless = true
		end
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then
		model:Destroy()
		warn("Monstre ignoré (pas de HumanoidRootPart) : " .. source.Name)
		return
	end
	model.PrimaryPart = root
	root.Transparency = 1
	root.Anchored = true
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		if not humanoid:FindFirstChildOfClass("Animator") then
			Instance.new("Animator").Parent = humanoid
		end
	end
	-- Un monstre doit être plus grand que toi
	local _, size = model:GetBoundingBox()
	if size.Y > 0 then
		model:ScaleTo(model:GetScale() * 7.5 / size.Y)
	end
	local box, scaled = model:GetBoundingBox()
	model:SetAttribute("Height", root.Position.Y - (box.Position.Y - scaled.Y / 2))
	model.Parent = folder
end

local function findRigs(container, folder)
	for _, object in container:GetDescendants() do
		if object:IsA("Model") and object:FindFirstChildOfClass("Humanoid") then
			adopt(object, folder)
		end
	end
end

function Monsters.start()
	local folder = Instance.new("Folder")
	folder.Name = "Monsters"
	folder.Parent = ReplicatedStorage
	task.spawn(function()
		local mine = ServerStorage:FindFirstChild("Monstres")
		if mine then
			findRigs(mine, folder)
		end
		for _, id in Config.MonsterAssets do
			local ok, result = pcall(function()
				return InsertService:LoadAsset(id)
			end)
			if ok then
				findRigs(result, folder)
				result:Destroy()
			else
				warn("Modèle de monstre " .. id .. " indisponible : " .. tostring(result))
			end
		end
		for _, id in Config.MonsterOutfits do
			local ok, result = pcall(function()
				local description = Players:GetHumanoidDescriptionFromOutfitIdAsync(id)
				return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
			end)
			if ok then
				adopt(result, folder)
				result:Destroy()
			else
				warn("Tenue de monstre " .. id .. " indisponible : " .. tostring(result))
			end
		end
		print("Monstres 3D chargés : " .. #folder:GetChildren())
	end)
end

return Monsters
