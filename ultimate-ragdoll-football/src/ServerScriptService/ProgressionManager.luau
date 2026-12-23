--[[
	ProgressionManager (ModuleScript) — ServerScriptService/ProgressionManager
	Progression cosmétique (étape 5) :
	  - récompenses des niveaux : données en fin de match (PlayerStats) et rattrapées à la connexion
	    (un joueur déjà niveau 30 reçoit tout ce qu'il a débloqué) — opération idempotente
	  - équipement des cosmétiques (titre, traînée de ballon, couleur du nom) : possession vérifiée
	  - plaque au-dessus de la tête : titre, nom coloré, niveau et rang compétitif
	  - fournit la traînée du tireur au BallManager et la liste des célébrations débloquées
	Aucun cosmétique ne modifie le gameplay.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProgressionDefinitions = require(ReplicatedStorage.Modules.ProgressionDefinitions)

local ProgressionManager = {}

local deps -- { Remotes, Security, DataManager }

local DEFAULT_EQUIPPED = { Title = "Debutant", Trail = "Classic", Nameplate = "White" }
local DEFAULT_TRAIL = ProgressionDefinitions.Catalog.Trails.Classic.colors

-- Un objet équipé mais plus possédé (données corrompues, catalogue modifié) revient au défaut
local function sanitizeEquipped(data)
	data.Equipped = data.Equipped or {}
	for category, slot in ProgressionDefinitions.EquipSlots do
		local itemId = data.Equipped[slot]
		if not itemId or not ProgressionDefinitions.owns(data, category, itemId) then
			data.Equipped[slot] = DEFAULT_EQUIPPED[slot]
		end
	end
end

---------------------------------------------------------------- Plaque de nom

local function makeLabel(parent, name, position, size, font)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Position = position
	label.Size = size
	label.Font = font
	label.TextScaled = true
	label.TextStrokeTransparency = 0.35
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Parent = parent
	return label
end

local function refreshNameplate(player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not head or not humanoid then
		return
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None

	local gui = head:FindFirstChild("URFNameplate")
	if not gui then
		gui = Instance.new("BillboardGui")
		gui.Name = "URFNameplate"
		gui.Size = UDim2.new(7, 0, 2, 0) -- en studs : lisible et proportionné au personnage
		gui.StudsOffset = Vector3.new(0, 2.6, 0)
		gui.MaxDistance = 110
		gui.LightInfluence = 0
		gui.Adornee = head
		makeLabel(gui, "Title", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.28), Enum.Font.GothamBold)
		makeLabel(gui, "PlayerName", UDim2.fromScale(0, 0.28), UDim2.fromScale(1, 0.42), Enum.Font.GothamBlack)
		makeLabel(gui, "Info", UDim2.fromScale(0, 0.72), UDim2.fromScale(1, 0.28), Enum.Font.GothamBold)
		gui.Parent = head
	end

	local data = deps.DataManager.getData(player)
	local equipped = data and data.Equipped or DEFAULT_EQUIPPED
	local nameplate = ProgressionDefinitions.Catalog.Nameplates[equipped.Nameplate]
		or ProgressionDefinitions.Catalog.Nameplates.White
	local ranked = data and data.Ranked
	local rank = ProgressionDefinitions.getRank(ranked and ranked.MMR or 1000, ranked and ranked.Matches or 0)

	gui.Title.Text = ProgressionDefinitions.describe("Titles", equipped.Title) or ""
	gui.Title.TextColor3 = Color3.fromRGB(255, 210, 90)
	gui.PlayerName.Text = player.DisplayName
	gui.PlayerName.TextColor3 = nameplate.color
	local role = player:GetAttribute("Role")
	local prefix = role == "Goalkeeper" and "GARDIEN  ·  " or role == "Referee" and "ARBITRE  ·  " or ""
	local yellows = player:GetAttribute("Yellows") or 0
	local cards = yellows > 0 and string.rep("🟨", yellows) .. "  " or ""
	if typeof(player) == "table" then
		-- Joueur ordinateur : on le dit clairement
		gui.Title.Text = ""
		gui.Info.Text = cards .. prefix .. "ORDINATEUR"
		gui.Info.TextColor3 = Color3.fromRGB(175, 184, 204)
		return
	end
	gui.Info.Text = string.format("%s%sNiv. %d  ·  %s", cards, prefix, data and data.Level or 1, rank.name)
	gui.Info.TextColor3 = rank.color
end

---------------------------------------------------------------- Équipement

local function onEquip(player, category, itemId)
	if not deps.Security.allow(player, "EquipItem", 2, 4) then
		return
	end
	local slot = typeof(category) == "string" and ProgressionDefinitions.EquipSlots[category]
	if not slot or typeof(itemId) ~= "string" or #itemId > 40 then
		deps.Security.flag(player, "EquipItem: données invalides")
		return
	end
	local data = deps.DataManager.getData(player)
	if not data or not ProgressionDefinitions.owns(data, category, itemId) then
		return -- pas possédé : refus silencieux (le client ne peut pas forcer un objet)
	end
	deps.DataManager.update(player, function(d)
		d.Equipped[slot] = itemId
	end)
	refreshNameplate(player)
end

---------------------------------------------------------------- API

function ProgressionManager.refreshNameplate(player)
	refreshNameplate(player)
end

function ProgressionManager.init(dependencies)
	deps = dependencies

	deps.DataManager.onLoaded(function(player)
		local granted = {}
		deps.DataManager.update(player, function(data)
			granted = ProgressionDefinitions.grantLevelRewards(data)
			sanitizeEquipped(data)
		end)
		if #granted > 0 then
			deps.Remotes.MatchNotify:FireClient(player, "RewardsGranted", { rewards = granted })
		end
		refreshNameplate(player)
	end)
	-- Niveau, rang ou objet équipé modifié → plaque à jour
	deps.DataManager.onSynced(refreshNameplate)

	local function onPlayer(player)
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("Head", 10)
			refreshNameplate(player)
		end)
		player:GetAttributeChangedSignal("Role"):Connect(function()
			refreshNameplate(player)
		end)
		player:GetAttributeChangedSignal("Yellows"):Connect(function()
			refreshNameplate(player)
		end)
		if player.Character then
			task.spawn(refreshNameplate, player)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end

	deps.Remotes.EquipItem.OnServerEvent:Connect(onEquip)
end

-- Couleurs de la traînée du ballon quand ce joueur frappe
function ProgressionManager.getTrailColors(player)
	local data = deps.DataManager.getData(player)
	local trail = data and ProgressionDefinitions.Catalog.Trails[data.Equipped.Trail]
	return trail and trail.colors or DEFAULT_TRAIL
end

function ProgressionManager.ownsCelebration(player, move)
	local data = deps.DataManager.getData(player)
	if not data then
		return move == "Glissade" or move == "Poings"
	end
	return ProgressionDefinitions.owns(data, "Celebrations", move)
end

return ProgressionManager
