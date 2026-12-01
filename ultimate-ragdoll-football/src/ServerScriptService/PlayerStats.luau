--[[
	PlayerStats (ModuleScript) — ServerScriptService/PlayerStats
	V1 : statistiques de session affichées dans le classement Roblox (leaderstats).
	Seul le serveur les modifie. La sauvegarde DataStore arrive avec DataManager (étape 3).
]]

local Players = game:GetService("Players")

local PlayerStats = {}

local STATS = { "Buts", "Passes D.", "Arrêts", "Tacles" }

local function setup(player)
	if player:FindFirstChild("leaderstats") then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	for _, statName in STATS do
		local value = Instance.new("IntValue")
		value.Name = statName
		value.Value = 0
		value.Parent = folder
	end
	folder.Parent = player
end

function PlayerStats.init()
	Players.PlayerAdded:Connect(setup)
	for _, player in Players:GetPlayers() do
		setup(player)
	end
end

function PlayerStats.increment(player, statName, amount)
	if not player or not player.Parent then
		return
	end
	local folder = player:FindFirstChild("leaderstats")
	local value = folder and folder:FindFirstChild(statName)
	if value then
		value.Value += amount or 1
	else
		warn("[PlayerStats] Statistique inconnue : " .. tostring(statName))
	end
end

return PlayerStats
