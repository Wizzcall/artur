--[[
	AppearanceManager (ModuleScript) — ServerScriptService/AppearanceManager
	Applique la tenue de football de chaque joueur (AppearanceBuilder) :
	  - à l'apparition du personnage (et après le chargement de l'avatar Roblox)
	  - au changement d'équipe et au tirage des nations du match (NationManager)
	  - quand le joueur enregistre une nouvelle tenue (SaveAppearance)
	La tenue reçue du client est revalidée : chaque objet doit exister et être possédé.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Modules.Config)
local CustomizationDefinitions = require(ReplicatedStorage.Modules.CustomizationDefinitions)
local ProgressionDefinitions = require(ReplicatedStorage.Modules.ProgressionDefinitions)
local AppearanceBuilder = require(ReplicatedStorage.Modules.AppearanceBuilder)
local FoulDefinitions = require(ReplicatedStorage.Modules.FoulDefinitions)
local NationData = require(ReplicatedStorage.Modules.NationData)

local AppearanceManager = {}

local NEUTRAL_COLOR = Color3.fromRGB(90, 96, 112) -- maillot dans le menu (sans équipe)

local deps -- { Remotes, Security, DataManager, TeamManager }

local function ownsFor(data)
	return function(category, itemId)
		return CustomizationDefinitions.isFree(category, itemId) or ProgressionDefinitions.owns(data, category, itemId)
	end
end

-- Tenue du profil, ou tenue par défaut si elle n'est plus valide (objet retiré du catalogue...)
local function getAppearance(player)
	if deps.TeamManager.isBot(player) then
		return player.Appearance
	end
	local data = deps.DataManager.getData(player)
	if not data then
		return CustomizationDefinitions.DefaultAppearance
	end
	local ok, clean = CustomizationDefinitions.validateAppearance(
		CustomizationDefinitions.migrateAppearance(data.Appearance),
		ownsFor(data)
	)
	return ok and clean or CustomizationDefinitions.DefaultAppearance
end

-- Silhouette fine, la même pour tous (avatars R15) : true si les proportions viennent de changer
local function shapeBody(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local changed = false
	for name, value in Config.Body do
		local scale = humanoid and humanoid:FindFirstChild(name)
		if scale and scale:IsA("NumberValue") and math.abs(scale.Value - value) > 0.001 then
			scale.Value = value
			changed = true
		end
	end
	return changed
end

function AppearanceManager.apply(player)
	local character = player.Character
	if not character or not character.Parent then
		return
	end
	if shapeBody(character) then
		-- Les détails du maillot se placent sur le corps à sa taille définitive
		task.delay(0.2, AppearanceManager.apply, player)
	end
	local teamKey = deps.TeamManager.getTeamKey(player)
	local teamColor = teamKey and Config.Teams[teamKey].Color or NEUTRAL_COLOR
	local appearance = getAppearance(player)
	local state = ReplicatedStorage:FindFirstChild("MatchState")
	local outfit = NationData.resolveKit(appearance, {
		nation = teamKey and state and state:GetAttribute(teamKey .. "Nation"),
		variant = teamKey and state and state:GetAttribute(teamKey .. "Variant"),
		locked = teamKey ~= nil and state ~= nil and state:GetAttribute("OutfitsLocked") == true,
		seed = player.UserId,
	})
	local displayName = player.DisplayName
	local role = player:GetAttribute("Role")
	if role == "Goalkeeper" and teamKey then
		-- Gardien : couleur distincte de son équipe + gants
		outfit = nil
		teamColor = FoulDefinitions.KeeperColors[teamKey]
		appearance = table.clone(appearance)
		appearance.Accessories = table.clone(appearance.Accessories or {})
		if not table.find(appearance.Accessories, "Gloves") then
			table.insert(appearance.Accessories, "Gloves")
		end
	elseif role == "Referee" then
		-- Arbitre : tenue noire, "ARBITRE" au dos, sans numéro
		outfit = nil
		teamColor = FoulDefinitions.RefereeColor
		appearance = table.clone(appearance)
		appearance.Pattern = "Collar"
		appearance.Accent = "White"
		appearance.Shorts = "Team"
		appearance.Socks = "Kit"
		appearance.Accessories = {}
		appearance.ShowName = true
		appearance.HideNumber = true
		displayName = "ARBITRE"
	end
	local ok, err = pcall(AppearanceBuilder.apply, character, appearance, teamColor, displayName, outfit)
	-- Effet signature de la collection portée (lu par OutfitFX chez tous les clients)
	player:SetAttribute("OutfitFX", outfit and outfit.club and outfit.club.id or nil)
	if not ok then
		warn("[AppearanceManager] Tenue non appliquée pour " .. player.Name .. " : " .. tostring(err))
	end
end

function AppearanceManager.applyAll()
	for _, player in deps.TeamManager.getEveryone() do
		AppearanceManager.apply(player)
	end
end

local function onSaveAppearance(player, appearance)
	if not deps.Security.allow(player, "SaveAppearance", 1, 3) then
		return
	end
	local data = deps.DataManager.getData(player)
	local function reply(ok, message)
		deps.Remotes.MatchNotify:FireClient(player, "AppearanceResult", { ok = ok, message = message })
	end
	if not data then
		return reply(false, "Profil en cours de chargement")
	end
	local ok, clean = CustomizationDefinitions.validateAppearance(appearance, ownsFor(data))
	if not ok then
		if typeof(appearance) ~= "table" then
			deps.Security.flag(player, "SaveAppearance: données invalides")
		end
		return reply(false, clean)
	end
	deps.DataManager.update(player, function(d)
		d.Appearance = clean
	end)
	AppearanceManager.apply(player)
	reply(true, "Tenue enregistrée")
end

function AppearanceManager.init(dependencies)
	deps = dependencies

	local function onPlayer(player)
		player.CharacterAdded:Connect(function()
			task.defer(AppearanceManager.apply, player)
		end)
		-- L'avatar Roblox (vêtements, accessoires) arrive parfois après le personnage : on réapplique
		player.CharacterAppearanceLoaded:Connect(function()
			AppearanceManager.apply(player)
		end)
		player:GetPropertyChangedSignal("Team"):Connect(function()
			AppearanceManager.apply(player)
		end)
		player:GetAttributeChangedSignal("Role"):Connect(function()
			AppearanceManager.apply(player)
		end)
		if player.Character then
			task.defer(AppearanceManager.apply, player)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end

	deps.DataManager.onLoaded(function(player)
		AppearanceManager.apply(player)
	end)
	deps.Remotes.SaveAppearance.OnServerEvent:Connect(onSaveAppearance)
end

return AppearanceManager
