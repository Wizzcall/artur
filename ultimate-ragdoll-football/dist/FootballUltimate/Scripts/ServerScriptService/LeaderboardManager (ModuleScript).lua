--[[
	LeaderboardManager (ModuleScript) — ServerScriptService/LeaderboardManager
	Classements, calculés et servis par le serveur :

	  Tableaux : MMR   → cote de la saison en cours (joueurs placés uniquement)
	             Level → XP totale (affichée en niveau)
	             Goals → buts en carrière
	  Portées  : Global  → OrderedDataStore, top 50, mis en cache 2 min (un seul appel pour tout le serveur)
	             Friends → amis Roblox du joueur (40 max), cache 5 min par joueur
	             Server  → joueurs présents sur ce serveur (toujours disponible, même dans Studio)

	Écritures : toutes les 2 min si la valeur a changé, et au départ du joueur.
	Les valeurs viennent du profil serveur : le client ne peut rien soumettre.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserService = game:GetService("UserService")

local ProgressionDefinitions = require(ReplicatedStorage.Modules.ProgressionDefinitions)

local LeaderboardManager = {}

local REFRESH_INTERVAL = 120
local FRIENDS_CACHE = 300
local TOP_SIZE = 50
local MAX_FRIENDS = 40

local deps -- { Remotes, Security, DataManager }
local disabledReason = nil
local stores = {}
local lastSubmitted = {} -- [player] = { [board] = value }
local topCache = {} -- [board] = { time, entries, storeName }
local friendsCache = {} -- [player] = { [board] = { time, entries } }
local nameCache = {}

local BOARDS = {
	MMR = {
		storeName = function()
			return "URF_LB_MMR_S" .. ProgressionDefinitions.getSeason(os.time())
		end,
		value = function(data)
			local r = data.Ranked
			if r and r.Matches >= ProgressionDefinitions.PlacementMatches then
				return math.floor(r.MMR)
			end
			return nil
		end,
	},
	Level = {
		storeName = function()
			return "URF_LB_TotalXP"
		end,
		value = function(data)
			return math.floor(data.TotalXP or 0)
		end,
	},
	Goals = {
		storeName = function()
			return "URF_LB_Goals"
		end,
		value = function(data)
			return math.floor(data.Stats and data.Stats.Goals or 0)
		end,
	},
}

local function isAccessError(message)
	message = tostring(message)
	return string.find(message, "StudioAccessToApisNotAllowed", 1, true) ~= nil
		or string.find(message, "403", 1, true) ~= nil
		or string.find(message, "not allowed", 1, true) ~= nil
end

local function getStore(board)
	if disabledReason then
		return nil
	end
	local name = BOARDS[board].storeName()
	if not stores[name] then
		local ok, store = pcall(function()
			return DataStoreService:GetOrderedDataStore(name)
		end)
		if not ok then
			disabledReason = "Classement mondial indisponible"
			return nil
		end
		stores[name] = store
	end
	return stores[name], name
end

-- Noms d'affichage en un seul appel (jusqu'à 200 identifiants)
local function resolveNames(userIds)
	local missing = {}
	for _, userId in userIds do
		if not nameCache[userId] then
			local player = Players:GetPlayerByUserId(userId)
			if player then
				nameCache[userId] = player.DisplayName
			elseif userId > 0 then
				table.insert(missing, userId)
			end
		end
	end
	if #missing > 0 then
		local ok, infos = pcall(function()
			return UserService:GetUserInfosByUserIdsAsync(missing)
		end)
		if ok then
			for _, info in infos do
				nameCache[info.Id] = info.DisplayName
			end
		end
	end
end

local function nameOf(userId)
	return nameCache[userId] or ("Joueur " .. tostring(userId))
end

---------------------------------------------------------------- Écriture

local function submit(player, force)
	local data = deps.DataManager.getData(player)
	if not data or deps.DataManager.isGuest(player) or disabledReason then
		return
	end
	lastSubmitted[player] = lastSubmitted[player] or {}
	for board, def in BOARDS do
		local value = def.value(data)
		if value and (force or lastSubmitted[player][board] ~= value) then
			local store = getStore(board)
			if not store then
				return
			end
			local ok, err = pcall(function()
				store:SetAsync(tostring(player.UserId), value)
			end)
			if ok then
				lastSubmitted[player][board] = value
			elseif isAccessError(err) then
				disabledReason = "Classement mondial indisponible (accès API désactivé)"
				return
			end
		end
	end
end

---------------------------------------------------------------- Lecture

local function refreshTop(board)
	local store, storeName = getStore(board)
	if not store then
		return
	end
	local ok, pages = pcall(function()
		return store:GetSortedAsync(false, TOP_SIZE)
	end)
	if not ok then
		if isAccessError(pages) then
			disabledReason = "Classement mondial indisponible (accès API désactivé)"
		end
		return
	end
	local entries, ids = {}, {}
	for rank, item in pages:GetCurrentPage() do
		local userId = tonumber(item.key)
		if userId then
			table.insert(entries, { rank = rank, userId = userId, value = item.value })
			table.insert(ids, userId)
		end
	end
	resolveNames(ids)
	for _, entry in entries do
		entry.name = nameOf(entry.userId)
	end
	topCache[board] = { time = os.clock(), entries = entries, storeName = storeName }
end

local function rankEntries(list)
	table.sort(list, function(a, b)
		return a.value > b.value
	end)
	for index, entry in list do
		entry.rank = index
	end
	return list
end

local function serverEntries(board)
	local list = {}
	for _, player in Players:GetPlayers() do
		local data = deps.DataManager.getData(player)
		local value = data and BOARDS[board].value(data)
		if value then
			table.insert(list, { userId = player.UserId, name = player.DisplayName, value = value })
		end
	end
	return rankEntries(list)
end

local function friendsEntries(player, board)
	local cache = friendsCache[player] and friendsCache[player][board]
	if cache and os.clock() - cache.time < FRIENDS_CACHE then
		return cache.entries, cache.note
	end

	local friends = {}
	local ok = pcall(function()
		local pages = Players:GetFriendsAsync(player.UserId)
		while #friends < MAX_FRIENDS do
			for _, item in pages:GetCurrentPage() do
				table.insert(friends, { userId = item.Id, name = item.DisplayName })
				if #friends >= MAX_FRIENDS then
					break
				end
			end
			if pages.IsFinished or #friends >= MAX_FRIENDS then
				break
			end
			pages:AdvanceToNextPageAsync()
		end
	end)
	if not ok then
		return {}, "Liste d'amis indisponible"
	end

	local list = {}
	local mine = deps.DataManager.getData(player)
	local myValue = mine and BOARDS[board].value(mine)
	if myValue then
		table.insert(list, { userId = player.UserId, name = player.DisplayName, value = myValue })
	end

	local store = getStore(board)
	local note = nil
	for _, friend in friends do
		local online = Players:GetPlayerByUserId(friend.userId)
		local value = nil
		if online then
			local data = deps.DataManager.getData(online)
			value = data and BOARDS[board].value(data)
		elseif store then
			-- Protège le budget DataStore du serveur
			local budget = DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.GetAsync)
			if budget > 10 then
				local success, result = pcall(function()
					return store:GetAsync(tostring(friend.userId))
				end)
				value = success and result or nil
			else
				note = "Classement amis partiel (serveur très sollicité)"
			end
		end
		if value then
			table.insert(list, { userId = friend.userId, name = friend.name, value = value })
		end
	end
	if not store then
		note = disabledReason or "Classement amis limité aux amis connectés ici"
	end

	local entries = rankEntries(list)
	friendsCache[player] = friendsCache[player] or {}
	friendsCache[player][board] = { time = os.clock(), entries = entries, note = note }
	return entries, note
end

local function onRequest(player, board, scope)
	if not deps.Security.allow(player, "LeaderboardRequest", 0.5, 4) then
		return
	end
	if typeof(board) ~= "string" or not BOARDS[board] or typeof(scope) ~= "string" then
		deps.Security.flag(player, "LeaderboardRequest: paramètres invalides")
		return
	end

	local entries, note = {}, nil
	if scope == "Server" then
		entries = serverEntries(board)
	elseif scope == "Friends" then
		entries, note = friendsEntries(player, board)
	elseif scope == "Global" then
		local cache = topCache[board]
		if not cache or os.clock() - cache.time > REFRESH_INTERVAL then
			refreshTop(board)
			cache = topCache[board]
		end
		entries = cache and cache.entries or {}
		note = disabledReason
	else
		deps.Security.flag(player, "LeaderboardRequest: portée invalide")
		return
	end

	local mine = deps.DataManager.getData(player)
	deps.Remotes.LeaderboardData:FireClient(player, {
		board = board,
		scope = scope,
		entries = entries,
		note = note,
		myValue = mine and BOARDS[board].value(mine) or nil,
		season = ProgressionDefinitions.getSeason(os.time()),
	})
end

---------------------------------------------------------------- API

function LeaderboardManager.init(dependencies)
	deps = dependencies
	deps.Remotes.LeaderboardRequest.OnServerEvent:Connect(onRequest)

	deps.DataManager.onBeforeRelease(function(player)
		submit(player, false)
		lastSubmitted[player] = nil
		friendsCache[player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(REFRESH_INTERVAL)
			for _, player in Players:GetPlayers() do
				submit(player, false)
			end
			for board in BOARDS do
				refreshTop(board)
			end
		end
	end)
end

return LeaderboardManager
