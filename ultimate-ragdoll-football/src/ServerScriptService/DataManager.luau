--[[
	DataManager (ModuleScript) — ServerScriptService/DataManager
	Sauvegarde des profils joueurs avec DataStoreService.

	Protections :
	  - VERROU DE SESSION : le profil est "réservé" par le serveur qui l'utilise (JobId + heure).
	    Un autre serveur qui tente de le charger attend, puis refuse : impossible de dupliquer
	    ou d'écraser des données en changeant rapidement de serveur.
	    Un verrou plus vieux que Config.Data.LockTimeout (crash serveur) est récupéré.
	  - UpdateAsync partout (jamais SetAsync) : lecture + écriture atomiques.
	  - Nouvelles tentatives avec délai croissant en cas de panne DataStore.
	  - Sauvegarde automatique, à la déconnexion et à la fermeture du serveur (BindToClose).
	  - Réconciliation : les champs ajoutés dans les futures versions sont créés automatiquement.
	  - MODE INVITÉ : si le DataStore est inaccessible (Studio sans accès API, panne),
	    le joueur joue normalement mais rien n'est sauvegardé — et rien n'est écrasé.

	Le client ne peut que LIRE sa fiche (ProfileSync) et proposer une répartition d'attributs
	(SaveBuild), revalidée ici avec StatsDefinitions.validate.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Modules.Config)
local StatsDefinitions = require(ReplicatedStorage.Modules.StatsDefinitions)
local CustomizationDefinitions = require(ReplicatedStorage.Modules.CustomizationDefinitions)

local DataManager = {}

local Remotes, Security, PlayerAttributes
local store = nil
local storeDisabledReason = nil
local profiles = {} -- [player] = { data, guest, loaded, dirty }
local loadedCallbacks = {}
local syncedCallbacks = {}
local releaseCallbacks = {}
local pendingSync = {}
local lastBuildChange = {}

local TEMPLATE = {
	Version = 1,
	Build = "Équilibré",
	Attributes = StatsDefinitions.defaultAttributes(),
	Level = 1,
	XP = 0,
	TotalXP = 0,
	Stats = {
		Matches = 0,
		Wins = 0,
		Losses = 0,
		Draws = 0,
		Goals = 0,
		Assists = 0,
		Saves = 0,
		Tackles = 0,
		Passes = 0,
		Shots = 0,
		OwnGoals = 0,
		RatingSum = 0,
		RatingCount = 0,
		BestRating = 0,
		ManOfTheMatch = 0,
		Fouls = 0,
		Yellows = 0,
		Reds = 0,
	},
	History = {},
	Ranked = { -- saison en cours
		MMR = 1000,
		Peak = 1000,
		Matches = 0,
		Wins = 0,
		Losses = 0,
		Draws = 0,
		Season = 0, -- 0 = pas encore rattaché à une saison (réglé au chargement)
	},
	RankedLifetime = { Matches = 0, Wins = 0, Losses = 0, Draws = 0 },
	SeasonHistory = {},
	-- Progression cosmétique (étape 5) ; les objets sont des ensembles { [id] = true }
	Credits = 0,
	RewardedLevel = 1,
	Inventory = {
		Titles = { Debutant = true },
		Trails = { Classic = true },
		Nameplates = { White = true },
		Celebrations = { Glissade = true, Poings = true },
		-- Étape 6 : objets gratuits de personnalisation
		Patterns = { Plain = true },
		Accents = { White = true, Black = true },
		Shorts = { Team = true, White = true },
		Socks = {},
		Nations = {},
		Outfits = {},
		Dribbles = {},
		Shoes = { Black = true },
		HairTints = { None = true },
		Looks = {},
		Hairstyles = {},
		Beards = {},
		Accessories = {},
		Emotes = { Wave = true },
	},
	Equipped = { Title = "Debutant", Trail = "Classic", Nameplate = "White" },
	Appearance = CustomizationDefinitions.DefaultAppearance,
	LookVersion = 2, -- voir finishLoad
	Settings = CustomizationDefinitions.DefaultSettings,
	Weather = "Random", -- météo demandée avant les matchs (WeatherManager)
	Energy = Config.Energy.Free, -- boissons énergétiques en réserve
	PurchaseLog = {}, -- identifiants des achats Robux déjà crédités (anti double crédit)
	Career = false, -- carrière pro en cours (CareerDefinitions.create)
	CareerHistory = {},
	Club = false, -- identifiant du club de pros (ClubManager)
	ClubLicences = 0, -- licences achetées, pas encore utilisées
	Missions = false, -- missions du jour et pass de saison (SeasonDefinitions.refresh)
	Pass = false,
	TutorialDone = false,
	FirstJoin = 0,
	LastJoin = 0,
}

local function deepCopy(value)
	if typeof(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in value do
		copy[k] = deepCopy(v)
	end
	return copy
end

-- Ajoute les champs manquants sans toucher aux valeurs existantes
local function reconcile(data, template)
	for key, value in template do
		if data[key] == nil then
			data[key] = deepCopy(value)
		elseif typeof(value) == "table" and typeof(data[key]) == "table" and key ~= "History" then
			reconcile(data[key], value)
		end
	end
	return data
end

local function keyFor(player)
	return "Player_" .. player.UserId
end

local function isAccessError(message)
	message = tostring(message)
	return string.find(message, "StudioAccessToApisNotAllowed", 1, true) ~= nil
		or string.find(message, "403", 1, true) ~= nil
		or string.find(message, "not allowed", 1, true) ~= nil
end

local function disableStore(reason)
	if store then
		warn("[DataManager] Sauvegarde désactivée : " .. tostring(reason))
	end
	store = nil
	storeDisabledReason = reason
end

---------------------------------------------------------------- Synchronisation client

local function buildSnapshot(profile)
	local d = profile.data
	local toNext = StatsDefinitions.xpToNext(d.Level)
	return {
		Guest = profile.guest,
		GuestReason = profile.guest
				and (storeDisabledReason and "Sauvegarde désactivée" or "Sauvegarde indisponible")
			or nil,
		Build = d.Build,
		Attributes = table.clone(d.Attributes),
		Level = d.Level,
		XP = d.XP,
		XPToNext = toNext == math.huge and -1 or toNext,
		TotalXP = d.TotalXP,
		Stats = table.clone(d.Stats),
		History = deepCopy(d.History),
		Ranked = table.clone(d.Ranked),
		RankedLifetime = table.clone(d.RankedLifetime),
		SeasonHistory = deepCopy(d.SeasonHistory),
		Credits = d.Credits,
		Energy = d.Energy,
		Inventory = deepCopy(d.Inventory),
		Equipped = table.clone(d.Equipped),
		Appearance = deepCopy(d.Appearance),
		Settings = table.clone(d.Settings),
		Weather = d.Weather,
		Career = deepCopy(d.Career),
		CareerHistory = deepCopy(d.CareerHistory),
		Club = d.Club,
		ClubLicences = d.ClubLicences,
		Missions = deepCopy(d.Missions),
		Pass = deepCopy(d.Pass),
		TutorialDone = d.TutorialDone,
	}
end

function DataManager.sync(player)
	if pendingSync[player] then
		return
	end
	pendingSync[player] = true
	task.delay(0.25, function()
		pendingSync[player] = nil
		local profile = profiles[player]
		if profile and profile.loaded and player.Parent then
			Remotes.ProfileSync:FireClient(player, buildSnapshot(profile))
			for _, callback in syncedCallbacks do
				task.spawn(callback, player, profile.data)
			end
		end
	end)
end

---------------------------------------------------------------- Chargement / sauvegarde

local function loadData(player)
	if not store then
		return "guest", nil
	end
	local key = keyFor(player)
	for attempt = 1, Config.Data.LoadAttempts do
		local lockedBy = nil
		local ok, result = pcall(function()
			return store:UpdateAsync(key, function(old)
				lockedBy = nil
				local data = old or {}
				local session = data.Session
				if
					typeof(session) == "table"
					and session.JobId ~= game.JobId
					and os.time() - (session.Time or 0) < Config.Data.LockTimeout
				then
					lockedBy = session.JobId
					return nil -- annule l'écriture : profil utilisé ailleurs
				end
				data.Session = { JobId = game.JobId, Time = os.time() }
				return data
			end)
		end)

		if ok and not lockedBy then
			return "ok", result
		elseif ok then
			warn(
				string.format(
					"[DataManager] Profil de %s verrouillé par un autre serveur (essai %d)",
					player.Name,
					attempt
				)
			)
		else
			if isAccessError(result) then
				disableStore(result)
				return "guest", nil
			end
			warn(
				string.format(
					"[DataManager] Échec de chargement pour %s : %s (essai %d)",
					player.Name,
					tostring(result),
					attempt
				)
			)
		end
		if not player.Parent then
			return "left", nil
		end
		task.wait(2 + attempt * 2)
	end
	return "failed", nil
end

local function saveData(player, profile, release)
	if not store or profile.guest or not profile.loaded then
		return true
	end
	local snapshot = deepCopy(profile.data)
	snapshot.Session = nil
	local key = keyFor(player)
	for attempt = 1, 3 do
		local lost = false
		local ok, err = pcall(function()
			store:UpdateAsync(key, function(old)
				lost = false
				if typeof(old) == "table" and typeof(old.Session) == "table" and old.Session.JobId ~= game.JobId then
					lost = true -- un autre serveur a récupéré le profil : ne pas l'écraser
					return nil
				end
				local new = deepCopy(snapshot)
				new.Session = (not release) and { JobId = game.JobId, Time = os.time() } or nil
				return new
			end)
		end)
		if ok then
			if lost then
				warn("[DataManager] Session perdue pour " .. player.Name .. " : sauvegarde ignorée")
			else
				profile.dirty = false
			end
			return not lost
		end
		if isAccessError(err) then
			disableStore(err)
			return false
		end
		warn(
			string.format(
				"[DataManager] Échec de sauvegarde pour %s : %s (essai %d)",
				player.Name,
				tostring(err),
				attempt
			)
		)
		task.wait(attempt * 2)
	end
	return false
end

local function finishLoad(player, data, guest)
	data = typeof(data) == "table" and data or {}
	if (data.LookVersion or 1) < 2 and typeof(data.Appearance) == "table" then
		-- Version 13 : tout le monde repart chauve, en tenue de base. Les objets achetés restent dans l'inventaire.
		local old = data.Appearance
		data.Appearance = deepCopy(CustomizationDefinitions.DefaultAppearance)
		for _, key in { "Nation", "Number", "ShowName", "Dribbles", "Emote" } do
			if old[key] ~= nil then
				data.Appearance[key] = old[key]
			end
		end
		data.LookVersion = 2
	end
	data = reconcile(data, TEMPLATE)
	data.Session = nil

	local valid, clean = StatsDefinitions.validate(data.Attributes)
	if not valid then
		data.Attributes = StatsDefinitions.defaultAttributes()
		data.Build = "Équilibré"
	else
		data.Attributes = clean
	end
	local now = os.time()
	if data.FirstJoin == 0 then
		data.FirstJoin = now
	end
	data.LastJoin = now

	local profile = { data = data, guest = guest, loaded = true, dirty = true }
	profiles[player] = profile
	PlayerAttributes.set(player, data.Attributes)
	for _, callback in loadedCallbacks do
		task.spawn(callback, player, data)
	end
	DataManager.sync(player)
end

local function onPlayerAdded(player)
	local status, data = loadData(player)
	if status == "left" or not player.Parent then
		return
	end
	if status == "ok" then
		finishLoad(player, data, false)
		if not player.Parent then
			-- Parti pendant le chargement : on libère tout de suite le verrou
			saveData(player, profiles[player], true)
			profiles[player] = nil
		end
	elseif status == "guest" or status == "failed" then
		finishLoad(player, nil, true)
	else
		player:Kick("Ton profil est encore ouvert sur un autre serveur. Réessaie dans une minute.")
	end
end

local function releasePlayer(player)
	local profile = profiles[player]
	if not profile or profile.releasing then
		return
	end
	profile.releasing = true
	for _, callback in releaseCallbacks do
		local ok, err = pcall(callback, player)
		if not ok then
			warn("[DataManager] Callback de départ en erreur : " .. tostring(err))
		end
	end
	saveData(player, profile, true)
	profile.closed = true
	profiles[player] = nil
	pendingSync[player] = nil
	lastBuildChange[player] = nil
end

---------------------------------------------------------------- Requêtes client

local function onSaveBuild(player, attributes, buildName)
	if not Security.allow(player, "SaveBuild", 1, 3) then
		return
	end
	local function reply(ok, message)
		Remotes.MatchNotify:FireClient(player, "BuildResult", { ok = ok, message = message })
	end
	local profile = profiles[player]
	if not profile or not profile.loaded then
		return reply(false, "Profil en cours de chargement")
	end
	local matchState = ReplicatedStorage:FindFirstChild("MatchState")
	local state = matchState and matchState:GetAttribute("State")
	local locked = {
		Playing = true,
		Kickoff = true,
		Overtime = true,
		Penalty = true,
		Foul = true,
		FreeKick = true,
		GoalKick = true,
		PenaltyKick = true,
	}
	if locked[state] then
		return reply(false, "Modifiable uniquement hors match (échauffement, but, fin de match)")
	end
	if os.clock() - (lastBuildChange[player] or 0) < Config.Progression.BuildChangeCooldown then
		return reply(false, "Patiente quelques secondes")
	end
	local valid, clean = StatsDefinitions.validate(attributes)
	if not valid then
		if typeof(attributes) ~= "table" then
			Security.flag(player, "SaveBuild: données invalides")
		end
		return reply(false, clean)
	end
	-- Le nom d'un profil type n'est gardé que si les valeurs correspondent exactement
	local preset = typeof(buildName) == "string" and StatsDefinitions.PresetByName[buildName] or nil
	local matchesPreset = preset ~= nil
	if preset then
		for id, value in preset.values do
			if clean[id] ~= value then
				matchesPreset = false
				break
			end
		end
	end
	if not matchesPreset then
		buildName = "Personnalisé"
	end

	lastBuildChange[player] = os.clock()
	profile.data.Attributes = clean
	profile.data.Build = buildName
	profile.dirty = true
	PlayerAttributes.set(player, clean)
	DataManager.sync(player)
	reply(true, "Profil « " .. buildName .. " » enregistré")
end

---------------------------------------------------------------- API

function DataManager.init(remotes, security, playerAttributes)
	Remotes = remotes
	Security = security
	PlayerAttributes = playerAttributes

	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.Data.StoreName)
	end)
	if ok then
		store = result
	else
		disableStore(result)
	end

	Remotes.ProfileRequest.OnServerEvent:Connect(function(player)
		if Security.allow(player, "ProfileRequest", 1, 3) then
			DataManager.sync(player)
		end
	end)
	Remotes.SaveBuild.OnServerEvent:Connect(onSaveBuild)

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(releasePlayer)

	-- Sauvegarde automatique (rafraîchit aussi le verrou de session)
	task.spawn(function()
		while true do
			task.wait(Config.Data.AutosaveInterval)
			for player, profile in profiles do
				if profile.loaded and not profile.releasing then
					task.spawn(saveData, player, profile, false)
				end
			end
		end
	end)

	-- Fermeture du serveur : tout le monde est sauvegardé avant l'arrêt
	game:BindToClose(function()
		local remaining = 0
		for player in profiles do
			remaining += 1
			task.spawn(function()
				releasePlayer(player)
				remaining -= 1
			end)
		end
		local deadline = os.clock() + 25
		while remaining > 0 and os.clock() < deadline do
			task.wait(0.2)
		end
	end)
end

function DataManager.isLoaded(player)
	local profile = profiles[player]
	return profile ~= nil and profile.loaded
end

function DataManager.isGuest(player)
	local profile = profiles[player]
	return profile == nil or profile.guest
end

function DataManager.getData(player)
	local profile = profiles[player]
	return profile and profile.data or nil
end

-- Modifie le profil : mutator(data). Renvoie false si le profil n'est pas chargé.
function DataManager.update(player, mutator)
	local profile = profiles[player]
	-- Autorisé pendant le départ (callbacks onBeforeRelease), interdit après la sauvegarde finale
	if not profile or not profile.loaded or profile.closed then
		return false
	end
	mutator(profile.data)
	profile.dirty = true
	DataManager.sync(player)
	return true
end

-- Sauvegarde immédiate (achats Robux) : renvoie true si le DataStore a confirmé
function DataManager.saveNow(player)
	local profile = profiles[player]
	if not profile or profile.guest or not store then
		return false
	end
	return saveData(player, profile, false)
end

-- callback(player, data) quand un profil est chargé
function DataManager.onLoaded(callback)
	table.insert(loadedCallbacks, callback)
end

-- callback(player, data) après chaque modification envoyée au client (niveau, objets équipés...)
function DataManager.onSynced(callback)
	table.insert(syncedCallbacks, callback)
end

-- callback(player) juste AVANT la sauvegarde finale (départ ou fermeture)
function DataManager.onBeforeRelease(callback)
	table.insert(releaseCallbacks, callback)
end

return DataManager
