--[[
	MatchmakingManager (ModuleScript) — ServerScriptService/MatchmakingManager
	Matchmaking entre TOUS les serveurs du jeu publié.

	  File d'attente  : une MemoryStoreSortedMap par mode ("URF_Queue_<mode>"),
	                    triée par cote (Classé / Pro League) ou par heure d'arrivée.
	                    Chaque entrée expire si son serveur ne la rafraîchit plus (joueur parti).
	  Matchmaker      : un seul serveur à la fois (verrou MemoryStore) forme les matchs :
	                    - modes classés : joueurs de cote proche, tolérance qui s'élargit avec l'attente,
	                      équipes équilibrées en "serpent" (1-2-2-1...)
	                    - autres modes : premier arrivé, premier servi
	  Serveur de match: TeleportService:ReserveServer ; la composition des équipes est écrite dans
	                    MemoryStore (jamais confiée au client) ; chaque joueur reçoit son affectation
	                    et le serveur où il se trouve le téléporte.
	  Retour          : en fin de match, téléportation vers un serveur public (Match rapide).

	Studio : la téléportation n'existe pas → choisir un mode le lance sur le serveur de test.
]]

local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Config = require(ReplicatedStorage.Modules.Config)
local ModeDefinitions = require(ReplicatedStorage.Modules.ModeDefinitions)

local MatchmakingManager = {}

local QUEUE_PREFIX = "URF_Queue_"
local ASSIGNMENT_MAP = "URF_Assignments"
local LOCK_MAP = "URF_Matchmaker"
local FREEPLAY_MAP = "URF_FreePlayServers"
local SERVER_CONFIG_LIFETIME = 7200

local deps -- { Remotes, Security, ModeManager, DataManager, RankingManager }
local queued = {} -- [player] = { modeId, joined, entry }

local clubMatchmaker = nil -- ClubManager.formMatches

---------------------------------------------------------------- Outils

local function sendStatus(player, state, modeId, message)
	if player.Parent then
		deps.Remotes.QueueStatus:FireClient(player, {
			state = state, -- "Idle" | "Searching" | "Found" | "Teleporting" | "Error" | "Info"
			modeId = modeId,
			message = message,
			since = queued[player] and queued[player].joined or nil,
		})
	end
end

local function withRetries(label, fn, attempts)
	for attempt = 1, attempts or 3 do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		warn(string.format("[Matchmaking] %s : %s (essai %d)", label, tostring(result), attempt))
		task.wait(attempt)
	end
	return false, nil
end

local function getQueue(modeId)
	return MemoryStoreService:GetSortedMap(QUEUE_PREFIX .. modeId)
end

local function profileOf(player)
	local data = deps.DataManager.getData(player)
	return {
		Level = data and data.Level or 1,
		MMR = deps.RankingManager.getMMR(player),
	}
end

local function teleport(players, accessCode, modeId)
	local options = Instance.new("TeleportOptions")
	if accessCode then
		options.ReservedServerAccessCode = accessCode
	end
	options:SetTeleportData({ mode = modeId })
	for _, player in players do
		sendStatus(player, "Teleporting", modeId, "Connexion au serveur de match...")
	end
	local ok, err = pcall(function()
		TeleportService:TeleportAsync(game.PlaceId, players, options)
	end)
	if not ok then
		warn("[Matchmaking] Téléportation impossible : " .. tostring(err))
		for _, player in players do
			sendStatus(player, "Error", modeId, "Téléportation impossible, réessaie.")
		end
	end
	return ok
end

-- Crée un serveur réservé et y enregistre sa configuration. Renvoie le code d'accès.
local function reserveServer(config)
	local ok, accessCode, privateServerId = pcall(function()
		return TeleportService:ReserveServer(game.PlaceId)
	end)
	if not ok or not accessCode then
		warn("[Matchmaking] ReserveServer a échoué : " .. tostring(accessCode))
		return nil
	end
	config.accessCode = accessCode
	config.createdAt = os.time()
	local map = MemoryStoreService:GetHashMap(deps.ModeManager.ServerConfigMap)
	local saved = withRetries("Écriture config serveur", function()
		map:SetAsync(privateServerId, config, SERVER_CONFIG_LIFETIME)
	end)
	return saved and accessCode or nil
end

---------------------------------------------------------------- Entrée / sortie de file

local function leaveQueue(player, silent)
	local info = queued[player]
	if not info then
		return
	end
	queued[player] = nil
	task.spawn(function()
		pcall(function()
			getQueue(info.modeId):RemoveAsync(tostring(player.UserId))
		end)
	end)
	if not silent then
		sendStatus(player, "Idle", info.modeId)
	end
end

local function writeQueueEntry(player, info)
	local mode = ModeDefinitions.get(info.modeId)
	local sortKey = mode.ranked and info.entry.mmr or info.entry.joined
	return pcall(function()
		getQueue(info.modeId):SetAsync(
			tostring(player.UserId),
			info.entry,
			Config.Matchmaking.QueueEntryLifetime,
			sortKey
		)
	end)
end

local function joinGlobalQueue(player, mode, wantsReferee)
	local profile = profileOf(player)
	local info = {
		modeId = mode.id,
		joined = os.time(),
		entry = {
			userId = player.UserId,
			mmr = profile.MMR,
			level = profile.Level,
			joined = os.time(),
			wantsReferee = wantsReferee == true,
		},
	}
	local ok, err = writeQueueEntry(player, info)
	if not ok then
		warn("[Matchmaking] File indisponible : " .. tostring(err))
		return sendStatus(player, "Error", mode.id, "File d'attente indisponible, réessaie.")
	end
	queued[player] = info
	sendStatus(player, "Searching", mode.id, "Recherche de joueurs...")
end

local function joinFreePlay(player, mode)
	sendStatus(player, "Found", mode.id, "Recherche d'un terrain libre...")
	local servers = MemoryStoreService:GetSortedMap(FREEPLAY_MAP)
	local ok, items = pcall(function()
		return servers:GetRangeAsync(Enum.SortDirection.Ascending, 20)
	end)
	if ok then
		for _, item in items do
			local value = item.value
			if typeof(value) == "table" and value.code and (value.count or 0) < (mode.maxPlayers or 16) then
				return teleport({ player }, value.code, mode.id)
			end
		end
	end
	local accessCode = reserveServer({ mode = mode.id })
	if accessCode then
		teleport({ player }, accessCode, mode.id)
	else
		sendStatus(player, "Error", mode.id, "Impossible de créer un terrain, réessaie.")
	end
end

local function onQueueJoin(player, modeId, option)
	if not deps.Security.allow(player, "QueueJoin", 0.5, 3) then
		return
	end
	if typeof(modeId) ~= "string" or not table.find(ModeDefinitions.Menu, modeId) then
		deps.Security.flag(player, "QueueJoin: mode invalide")
		return
	end
	if option ~= nil and option ~= "Referee" then
		deps.Security.flag(player, "QueueJoin: option invalide")
		return
	end
	local mode = ModeDefinitions.get(modeId)
	leaveQueue(player, true)

	-- Studio : pas de téléportation possible → le mode est lancé ici
	if deps.ModeManager.isStudio() then
		deps.ModeManager.requestLocalSwitch(modeId)
		return sendStatus(player, "Info", modeId, "Studio : « " .. mode.name .. " » lancé sur ce serveur de test")
	end

	local allowed, reason = ModeDefinitions.checkRequirements(mode, profileOf(player))
	if not allowed then
		return sendStatus(player, "Error", modeId, reason)
	end

	if mode.queue == "Public" then
		if deps.ModeManager.isReserved() then
			return teleport({ player }, nil, modeId)
		end
		return sendStatus(player, "Info", modeId, "Tu es déjà sur un serveur Match rapide")
	elseif mode.queue == "Solo" then
		MatchmakingManager.launchSolo(player, modeId)
	elseif mode.queue == "Open" then
		joinFreePlay(player, mode)
	else
		joinGlobalQueue(player, mode, option == "Referee" and mode.referee == true)
	end
end

-- Pour les matchs de clubs (ClubManager) : mêmes serveurs réservés, même verrou
function MatchmakingManager.reserve(config)
	return reserveServer(config)
end
function MatchmakingManager.teleport(players, accessCode, modeId)
	return teleport(players, accessCode, modeId)
end
function MatchmakingManager.setClubMatchmaker(fn)
	clubMatchmaker = fn
end

-- Serveur réservé pour un seul joueur (entraînement, carrière). Renvoie true si le départ est lancé.
function MatchmakingManager.launchSolo(player, modeId)
	leaveQueue(player, true)
	sendStatus(player, "Found", modeId, "Préparation du terrain...")
	local accessCode = reserveServer({ mode = modeId, teams = { Home = { player.UserId }, Away = {} } })
	if accessCode and teleport({ player }, accessCode, modeId) then
		return true
	end
	sendStatus(player, "Error", modeId, "Impossible de créer le terrain, réessaie.")
	return false
end

---------------------------------------------------------------- Formation des matchs (matchmaker)

local function acquireLock()
	local got = false
	local ok = pcall(function()
		MemoryStoreService:GetHashMap(LOCK_MAP):UpdateAsync("lock", function(old)
			got = false
			if typeof(old) == "table" and old.job ~= game.JobId and (old.expires or 0) > os.time() then
				return nil
			end
			got = true
			return { job = game.JobId, expires = os.time() + Config.Matchmaking.MatchmakerInterval * 3 }
		end, 60)
	end)
	return ok and got
end

local function createMatch(mode, entries)
	-- Mode Arbitre : un joueur arbitre (volontaire en priorité, sinon le plus haut niveau)
	local refereeEntry = nil
	if mode.referee then
		local function isBetterReferee(candidate, current)
			local candidateWants, currentWants = candidate.wantsReferee == true, current.wantsReferee == true
			if candidateWants ~= currentWants then
				return candidateWants
			end
			return (candidate.level or 1) > (current.level or 1)
		end
		local refereeIndex = 1
		for index, entry in entries do
			if isBetterReferee(entry.value, entries[refereeIndex].value) then
				refereeIndex = index
			end
		end
		refereeEntry = table.remove(entries, refereeIndex)
	end

	-- Composition des équipes
	local teams = { Home = {}, Away = {}, Referee = refereeEntry and { refereeEntry.value.userId } or nil }
	if mode.ranked then
		table.sort(entries, function(a, b)
			return a.value.mmr > b.value.mmr
		end)
		-- Serpent : 1 → A, 2 → B, 3 → B, 4 → A, 5 → A, 6 → B... (somme des cotes équilibrée)
		for index, entry in entries do
			local round = math.ceil(index / 2)
			local home = (round % 2 == 1) == (index % 2 == 1)
			table.insert(teams[home and "Home" or "Away"], entry.value.userId)
		end
	else
		for index, entry in entries do
			table.insert(teams[index % 2 == 1 and "Home" or "Away"], entry.value.userId)
		end
	end

	-- Retire les joueurs de la file (arbitre compris)
	local queue = getQueue(mode.id)
	if refereeEntry then
		table.insert(entries, refereeEntry)
	end
	for _, entry in entries do
		pcall(function()
			queue:RemoveAsync(entry.key)
		end)
	end

	local accessCode = reserveServer({ mode = mode.id, teams = teams })
	if not accessCode then
		return -- les serveurs d'origine remettront leurs joueurs en file au prochain rafraîchissement
	end
	local assignments = MemoryStoreService:GetHashMap(ASSIGNMENT_MAP)
	for _, entry in entries do
		pcall(function()
			assignments:SetAsync(tostring(entry.value.userId), { code = accessCode, mode = mode.id }, 120)
		end)
	end
end

local function formMatches(mode)
	local ok, items = pcall(function()
		return getQueue(mode.id):GetRangeAsync(Enum.SortDirection.Ascending, 100)
	end)
	if not ok or #items == 0 then
		return
	end
	local entries = {}
	for _, item in items do
		if typeof(item.value) == "table" and item.value.userId then
			table.insert(entries, { key = item.key, value = item.value })
		end
	end
	local needed = mode.teamSize * 2 + (mode.referee and 1 or 0)
	local now = os.time()
	local i = 1
	while i + needed - 1 <= #entries do
		local window = {}
		for j = i, i + needed - 1 do
			table.insert(window, entries[j])
		end
		local accept = true
		if mode.ranked then
			local spread = window[#window].value.mmr - window[1].value.mmr
			local oldest = now
			for _, entry in window do
				oldest = math.min(oldest, entry.value.joined or now)
			end
			local allowed = math.min(
				Config.Matchmaking.RankedBaseSpread + Config.Matchmaking.RankedSpreadGrowth * (now - oldest),
				Config.Matchmaking.RankedMaxSpread
			)
			accept = spread <= allowed
		end
		if accept then
			createMatch(mode, window)
			i += needed
		else
			i += 1
		end
	end
end

---------------------------------------------------------------- Boucles

-- Copie de la file locale : les appels MemoryStore suspendent le script et la table
-- peut changer pendant ce temps (on ne parcourt jamais une table modifiée en cours de route)
local function snapshotQueued()
	local list = {}
	for player, info in queued do
		table.insert(list, { player = player, info = info })
	end
	return list
end

local function pollAssignments()
	local assignments = MemoryStoreService:GetHashMap(ASSIGNMENT_MAP)
	for _, item in snapshotQueued() do
		local player, info = item.player, item.info
		local key = tostring(player.UserId)
		local ok, value = pcall(function()
			return assignments:GetAsync(key)
		end)
		if ok and typeof(value) == "table" and value.code and queued[player] == info then
			pcall(function()
				assignments:RemoveAsync(key)
			end)
			queued[player] = nil
			pcall(function()
				getQueue(info.modeId):RemoveAsync(key)
			end)
			sendStatus(player, "Found", info.modeId, "Match trouvé !")
			task.spawn(teleport, { player }, value.code, value.mode)
		end
	end
end

local function refreshEntries()
	for _, item in snapshotQueued() do
		if queued[item.player] == item.info then
			writeQueueEntry(item.player, item.info)
		end
	end
end

-- Serveur Free Play : s'annonce comme terrain ouvert
local function heartbeatFreePlay()
	local config = deps.ModeManager.getServerConfig()
	if not config or not config.accessCode then
		return
	end
	local count = #Players:GetPlayers()
	pcall(function()
		MemoryStoreService:GetSortedMap(FREEPLAY_MAP)
			:SetAsync(game.PrivateServerId, { code = config.accessCode, count = count }, 45, count)
	end)
end

---------------------------------------------------------------- API

function MatchmakingManager.init(dependencies)
	deps = dependencies

	deps.Remotes.QueueJoin.OnServerEvent:Connect(onQueueJoin)
	deps.Remotes.QueueLeave.OnServerEvent:Connect(function(player)
		if deps.Security.allow(player, "QueueLeave", 1, 3) then
			leaveQueue(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		leaveQueue(player, true)
	end)
	TeleportService.TeleportInitFailed:Connect(function(player, _result, message)
		sendStatus(player, "Error", nil, "Téléportation échouée : " .. tostring(message))
	end)

	if deps.ModeManager.isStudio() then
		return -- aucune boucle MemoryStore dans Studio
	end

	local isReserved = deps.ModeManager.isReserved()
	local mode = deps.ModeManager.get()

	task.spawn(function()
		local lastRefresh = os.clock()
		while true do
			task.wait(Config.Matchmaking.PollInterval)
			pollAssignments()
			if os.clock() - lastRefresh >= Config.Matchmaking.RefreshInterval then
				lastRefresh = os.clock()
				refreshEntries()
			end
		end
	end)

	if not isReserved then
		task.spawn(function()
			while true do
				task.wait(Config.Matchmaking.MatchmakerInterval)
				if acquireLock() then
					for _, modeId in ModeDefinitions.Order do
						local m = ModeDefinitions.get(modeId)
						if m.queue == "Global" then
							formMatches(m)
						end
					end
					if clubMatchmaker then
						local ok, err = pcall(clubMatchmaker)
						if not ok then
							warn("[Matchmaking] Clubs : " .. tostring(err))
						end
					end
				end
			end
		end)
	elseif mode.queue == "Open" then
		task.spawn(function()
			while true do
				heartbeatFreePlay()
				task.wait(15)
			end
		end)
	end
end

-- Fin de match sur un serveur réservé : tout le monde retourne sur un serveur public
function MatchmakingManager.returnToLobby(players)
	if deps.ModeManager.isStudio() or #players == 0 then
		return false
	end
	return teleport(players, nil, "QuickMatch")
end

return MatchmakingManager
