--[[
	ClubManager (ModuleScript) — ServerScriptService/ClubManager
	CLUBS DE PROS : créés par les joueurs, matchs entre clubs présents sur des serveurs différents.

	Fiches     : DataStore "URF_Clubs_v1", clé Club_<id>. Toute modification passe par UpdateAsync et les règles de
	             ClubDefinitions ; Name_<nom> réserve le nom (unique).
	Création   : une licence (Developer Product). Elle n'est consommée qu'une fois le club enregistré.
	Invitations: MemoryStore, valables 3 jours, par nom de joueur.
	Matchs     : les membres appuient sur JOUER (championnat ou coupe), depuis n'importe quel serveur. Le club entre
	             en file ; un seul serveur à la fois forme les rencontres, crée un serveur réservé et y envoie tout
	             le monde. L'ordinateur complète les équipes. Le serveur de match enregistre le résultat, une fois.
	Studio     : sans accès au DataStore, les clubs vivent en mémoire et le match se joue sur le serveur de test.
]]

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local ClubDefinitions = require(ReplicatedStorage.Modules.ClubDefinitions)
local Config = require(ReplicatedStorage.Modules.Config)
local ModeDefinitions = require(ReplicatedStorage.Modules.ModeDefinitions)
local NationData = require(ReplicatedStorage.Modules.NationData)

local ClubManager = {}

local STORE = "URF_Clubs_v1"
local INVITES = "URF_ClubInvites"
local READY = "URF_ClubReady"
local ASSIGNMENTS = "URF_ClubAssignments"
local INVITE_LIFETIME = 3 * 86400
local READY_LIFETIME = 45 -- un joueur prêt doit être confirmé régulièrement par son serveur
local FRESH = 15 -- pour jouer, il doit avoir été confirmé il y a moins longtemps (< GATHER : pas de fantôme)
local GATHER = 20 -- secondes laissées aux coéquipiers pour se joindre
local ALONE = 60 -- au-delà, adversaire à l'ordinateur (petites divisions)
local MODES = { League = "ClubLeague", Cup = "ClubCup" }

local deps -- { Remotes, Security, DataManager, ModeManager, MatchmakingManager, MenuManager, MatchManager,
-- NationManager, BotManager, TeamManager }
local store = nil
local memory = {} -- Studio sans DataStore
local cache = {} -- [clubId] = { club, time }
local ready = {} -- [player] = { clubId, kind, since }
local invites = {} -- [player] = { { Id, Name, Tag, By } }
local busy = setmetatable({}, { __mode = "k" }) -- [player] = une demande est en cours
local studioMatch = nil -- match de club demandé dans Studio

---------------------------------------------------------------- Accès aux fiches

local function readKey(key)
	if not store then
		return true, memory[key]
	end
	return pcall(function()
		return store:GetAsync(key)
	end)
end

-- fn(ancienne valeur) → nouvelle valeur, ou nil pour ne rien écrire. Renvoie succès, valeur
local function updateKey(key, fn)
	if not store then
		local value = fn(memory[key])
		if value ~= nil then
			memory[key] = value
		end
		return true, memory[key]
	end
	local lastError
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return store:UpdateAsync(key, fn)
		end)
		if ok then
			return true, result
		end
		lastError = result
		task.wait(attempt)
	end
	warn("[ClubManager] Écriture impossible : " .. tostring(lastError))
	return false, nil
end

local function remember(club)
	if club then
		cache[club.Id] = { club = club, time = os.clock() }
	end
	return club
end

local function getClub(clubId, maxAge)
	local entry = cache[clubId]
	if entry and os.clock() - entry.time < (maxAge or 15) then
		return entry.club
	end
	local ok, club = readKey("Club_" .. clubId)
	if ok then
		if club and club.Closed then
			club = nil
		end
		if not club then
			cache[clubId] = nil
		end
		return remember(club), true
	end
	return entry and entry.club or nil, false
end

local function clubIdOf(player)
	local data = deps.DataManager.getData(player)
	return data and data.Club or nil
end

local function setClub(player, clubId)
	deps.DataManager.update(player, function(data)
		data.Club = clubId or false
	end)
end

---------------------------------------------------------------- Envoi au client

local function reply(player, ok, message)
	deps.Remotes.notify(player, "ClubReply", { ok = ok, message = message })
end

local function sendClub(player)
	local clubId = clubIdOf(player)
	local club = clubId and getClub(clubId) or nil
	local members = {}
	for userId, member in club and club.Members or {} do
		table.insert(members, {
			UserId = tonumber(userId),
			Name = member.Name,
			Role = member.Role,
			Matches = member.Matches,
			Goals = member.Goals,
		})
	end
	table.sort(members, function(a, b)
		if a.Matches ~= b.Matches then
			return a.Matches > b.Matches
		end
		return a.Name < b.Name
	end)
	local summary = nil
	if club then
		summary = {}
		for key, value in club do
			if key ~= "Members" and key ~= "Applied" then
				summary[key] = value
			end
		end
	end
	local waiting = ready[player]
	deps.Remotes.notify(player, "ClubData", {
		club = summary,
		members = members,
		role = club and ClubDefinitions.roleOf(club, player.UserId) or nil,
		invites = invites[player] or {},
		ready = waiting and { kind = waiting.kind, count = waiting.count or 1, since = waiting.since } or nil,
	})
end

local function sendToClub(clubId)
	for _, player in Players:GetPlayers() do
		if clubIdOf(player) == clubId then
			sendClub(player)
		end
	end
end

-- Applique une règle de ClubDefinitions sur la fiche enregistrée. Renvoie succès, raison
local function changeClub(clubId, action, actorId, target)
	local allowed, reason = false, "Club introuvable"
	local ok, club = updateKey("Club_" .. clubId, function(old)
		allowed, reason = false, "Club introuvable"
		if typeof(old) ~= "table" or old.Closed then
			return nil
		end
		allowed, reason = ClubDefinitions.change(old, action, actorId, target)
		if not allowed then
			return nil
		end
		if ClubDefinitions.memberCount(old) == 0 then
			old.Closed = true -- plus personne : le nom est libéré ensuite
		end
		return old
	end)
	if not ok then
		return false, "Service indisponible, réessaie"
	end
	if allowed and club then
		if club.Closed then
			cache[clubId] = nil
			updateKey("Name_" .. ClubDefinitions.nameKey(club.Name), function()
				return { Id = "" }
			end)
		else
			remember(club)
		end
	end
	return allowed, reason
end

---------------------------------------------------------------- Demandes

local actions = {}

function actions.Refresh(player)
	local ok, map = pcall(function()
		return MemoryStoreService:GetHashMap(INVITES)
	end)
	if ok then
		local success, list = pcall(function()
			return map:GetAsync(tostring(player.UserId))
		end)
		if success then
			invites[player] = typeof(list) == "table" and list or {}
		end
	end
	local clubId = clubIdOf(player)
	if clubId then
		local club, certain = getClub(clubId, 5)
		if certain and (not club or not ClubDefinitions.roleOf(club, player.UserId)) then
			setClub(player, nil) -- exclu, ou club fermé pendant l'absence
		end
	end
	sendClub(player)
end

local function hasLicence(player)
	local data = deps.DataManager.getData(player)
	return deps.ModeManager.isStudio() or (data.ClubLicences or 0) > 0
end

function actions.Create(player, name, tag, kit)
	if clubIdOf(player) then
		return reply(player, false, "Quitte d'abord ton club actuel")
	elseif not hasLicence(player) then
		return reply(player, false, "Il faut une licence de club (boutique)")
	elseif deps.DataManager.isGuest(player) and not deps.ModeManager.isStudio() then
		return reply(player, false, "Sauvegarde indisponible pour l'instant")
	end
	local cleanName, nameError = ClubDefinitions.cleanName(name)
	local cleanTag, tagError = ClubDefinitions.cleanTag(tag)
	if not cleanName or not cleanTag then
		return reply(player, false, nameError or tagError)
	elseif typeof(kit) ~= "string" or not ClubDefinitions.isKit(kit) then
		return reply(player, false, "Choisis un maillot")
	end
	-- Filtre de texte de Roblox : obligatoire pour un nom vu par les autres
	local filtered, safe = pcall(function()
		local text = cleanName .. " " .. cleanTag
		return TextService:FilterStringAsync(text, player.UserId):GetNonChatStringForBroadcastAsync() == text
	end)
	if not filtered then
		return reply(player, false, "Vérification du nom impossible, réessaie")
	elseif not safe then
		return reply(player, false, "Ce nom n'est pas autorisé")
	end

	local id = string.gsub(string.lower(HttpService:GenerateGUID(false)), "[^%w]", "")
	local free = false
	local reserved = updateKey("Name_" .. ClubDefinitions.nameKey(cleanName), function(old)
		free = typeof(old) ~= "table" or old.Id == ""
		return free and { Id = id } or nil
	end)
	if not reserved then
		return reply(player, false, "Service indisponible, réessaie")
	elseif not free then
		return reply(player, false, "Ce nom est déjà pris")
	end
	local saved, club = updateKey("Club_" .. id, function()
		return ClubDefinitions.create(id, cleanName, cleanTag, kit, player.UserId, player.DisplayName, os.time())
	end)
	if not saved then
		updateKey("Name_" .. ClubDefinitions.nameKey(cleanName), function()
			return { Id = "" }
		end)
		return reply(player, false, "Création impossible, ta licence est conservée")
	end
	if not deps.DataManager.getData(player) then
		-- Parti pendant la création : rien n'est dépensé, le nom redevient libre
		updateKey("Club_" .. id, function(old)
			old.Closed = true
			return old
		end)
		updateKey("Name_" .. ClubDefinitions.nameKey(cleanName), function()
			return { Id = "" }
		end)
		return
	end
	remember(club)
	deps.DataManager.update(player, function(data)
		data.Club = id
		if not deps.ModeManager.isStudio() then
			data.ClubLicences -= 1
		end
	end)
	deps.DataManager.saveNow(player)
	reply(player, true, cleanName .. " est né !")
	sendClub(player)
end

function actions.Invite(player, name)
	local clubId = clubIdOf(player)
	local club = clubId and getClub(clubId)
	if not club or typeof(name) ~= "string" or #name > 40 then
		return
	elseif not ClubDefinitions.can(ClubDefinitions.roleOf(club, player.UserId), "Invite") then
		return reply(player, false, "Réservé au président et aux capitaines")
	elseif ClubDefinitions.memberCount(club) >= ClubDefinitions.MaxMembers then
		return reply(player, false, "Ton club est complet")
	end
	local found, userId = pcall(function()
		return Players:GetUserIdFromNameAsync(name)
	end)
	if not found or not userId then
		return reply(player, false, "Joueur introuvable : écris son nom d'utilisateur exact")
	elseif ClubDefinitions.roleOf(club, userId) then
		return reply(player, false, "Il est déjà dans le club")
	end
	local invite = { Id = club.Id, Name = club.Name, Tag = club.Tag, By = player.DisplayName }
	local sent = pcall(function()
		MemoryStoreService:GetHashMap(INVITES):UpdateAsync(tostring(userId), function(old)
			local list = {}
			for _, item in typeof(old) == "table" and old or {} do
				if item.Id ~= club.Id then
					table.insert(list, item)
				end
			end
			table.insert(list, 1, invite)
			while #list > 5 do
				table.remove(list)
			end
			return list
		end, INVITE_LIFETIME)
	end)
	reply(player, sent, sent and "Invitation envoyée à " .. name or "Invitation impossible, réessaie")
	local target = Players:GetPlayerByUserId(userId)
	if sent and target then
		actions.Refresh(target)
	end
end

local function removeInvite(player, clubId)
	local list = {}
	for _, item in invites[player] or {} do
		if item.Id ~= clubId then
			table.insert(list, item)
		end
	end
	invites[player] = list
	pcall(function()
		MemoryStoreService:GetHashMap(INVITES):SetAsync(tostring(player.UserId), list, INVITE_LIFETIME)
	end)
end

function actions.Accept(player, clubId)
	if typeof(clubId) ~= "string" or clubIdOf(player) then
		return reply(player, false, "Quitte d'abord ton club actuel")
	end
	-- L'invitation doit exister côté serveur : le client ne peut pas entrer où il veut
	local invited = false
	for _, item in invites[player] or {} do
		invited = invited or item.Id == clubId
	end
	if not invited then
		return reply(player, false, "Invitation expirée")
	end
	local ok, reason = changeClub(clubId, "Join", player.UserId, { name = player.DisplayName })
	if ok then
		removeInvite(player, clubId)
		setClub(player, clubId)
		sendToClub(clubId)
	end
	reply(player, ok, ok and "Bienvenue au club !" or reason)
	sendClub(player)
end

function actions.Decline(player, clubId)
	if typeof(clubId) == "string" then
		removeInvite(player, clubId)
		sendClub(player)
	end
end

function actions.Leave(player)
	local clubId = clubIdOf(player)
	if not clubId then
		return
	end
	ready[player] = nil
	local ok, reason = changeClub(clubId, "Leave", player.UserId)
	if ok or reason == "Tu n'es plus dans ce club" or reason == "Club introuvable" then
		setClub(player, nil)
		sendToClub(clubId)
		reply(player, true, "Tu as quitté le club")
	else
		reply(player, false, reason)
	end
	sendClub(player)
end

local function manage(player, action, target)
	local clubId = clubIdOf(player)
	if not clubId then
		return
	end
	local ok, reason = changeClub(clubId, action, player.UserId, target)
	if not ok then
		return reply(player, false, reason)
	end
	sendToClub(clubId)
	return true
end

function actions.Kick(player, userId)
	if typeof(userId) == "number" and manage(player, "Kick", { userId = userId }) then
		reply(player, true, "Joueur exclu du club")
		local target = Players:GetPlayerByUserId(userId)
		if target then
			setClub(target, nil)
			sendClub(target)
		end
	end
end

function actions.Role(player, userId, role)
	if typeof(userId) == "number" and typeof(role) == "string" then
		manage(player, "Role", { userId = userId, role = role })
	end
end

function actions.Kit(player, kit)
	if typeof(kit) == "string" and manage(player, "Kit", kit) then
		reply(player, true, "Nouveau maillot adopté")
	end
end

---------------------------------------------------------------- File des clubs

local function opponentClub(division)
	local kit = ClubDefinitions.Kits[math.random(#ClubDefinitions.Kits)]
	local team = NationData.ById[kit]
	return { Id = "", Name = team.name, Kit = kit, Division = division }
end

local function matchConfig(kind, home, away, homeIds, awayIds)
	return {
		mode = MODES[kind],
		teams = { Home = homeIds, Away = awayIds },
		club = {
			MatchId = HttpService:GenerateGUID(false),
			Kind = kind,
			Home = { Id = home.Id, Name = home.Name, Kit = home.Kit, Division = home.Division },
			Away = { Id = away.Id, Name = away.Name, Kit = away.Kit, Division = away.Division },
		},
	}
end

function actions.Ready(player, kind)
	local clubId = clubIdOf(player)
	local club = clubId and getClub(clubId, 5)
	if not club or not MODES[kind] then
		return
	elseif kind == "Cup" then
		local open, reason = ClubDefinitions.cupEntry(club, os.time())
		if not open and not deps.ModeManager.isStudio() then
			return reply(player, false, reason)
		end
	end
	if deps.ModeManager.isStudio() then
		studioMatch = matchConfig(kind, club, opponentClub(club.Division), { player.UserId }, {}).club
		deps.ModeManager.requestLocalSwitch(MODES[kind])
		deps.MenuManager.enterGame(player)
		return
	elseif deps.ModeManager.isReserved() then
		return reply(player, false, "Retourne d'abord au lobby")
	end
	ready[player] = { clubId = clubId, kind = kind, since = os.time(), count = 1 }
	reply(player, true, "Prêt ! Préviens tes coéquipiers.")
	sendClub(player)
end

function actions.Unready(player)
	ready[player] = nil
	sendClub(player)
end

local function onAction(player, name, a, b, c)
	if not deps.Security.allow(player, "ClubAction", 1.5, 6) then
		return
	end
	local action = typeof(name) == "string" and actions[name]
	if not action then
		deps.Security.flag(player, "ClubAction: action inconnue")
		return
	end
	if not deps.DataManager.getData(player) then
		return reply(player, false, "Profil en cours de chargement")
	end
	-- Une demande à la fois : deux créations simultanées ne peuvent pas partager une licence
	if busy[player] then
		return
	end
	busy[player] = true
	local ok, err = pcall(action, player, a, b, c)
	busy[player] = nil
	if not ok then
		warn("[ClubManager] " .. name .. " : " .. tostring(err))
		reply(player, false, "Erreur, réessaie")
	end
end

-- Ce serveur confirme ses joueurs prêts dans la fiche partagée du club
local function publishReady()
	local groups = {}
	for player, info in table.clone(ready) do
		if player.Parent then
			local key = info.clubId .. "|" .. info.kind
			groups[key] = groups[key] or { clubId = info.clubId, kind = info.kind, players = {} }
			table.insert(groups[key].players, player)
		else
			ready[player] = nil
		end
	end
	local map = MemoryStoreService:GetSortedMap(READY)
	for key, group in groups do
		local club = getClub(group.clubId, 30)
		if club then
			local now = os.time()
			local ok, entry = pcall(function()
				return map:UpdateAsync(key, function(old)
					local value = typeof(old) == "table" and old or { since = now, players = {} }
					value.id, value.kind = group.clubId, group.kind
					value.name, value.kit, value.division = club.Name, club.Kit, club.Division
					value.round = club.CupRound
					for userId, seen in table.clone(value.players) do
						if now - seen > READY_LIFETIME then
							value.players[userId] = nil
						end
					end
					for _, player in group.players do
						value.players[tostring(player.UserId)] = now
					end
					return value, value.since
				end, READY_LIFETIME)
			end)
			if ok and entry then
				local count = 0
				for _ in entry.players do
					count += 1
				end
				for _, player in group.players do
					if ready[player] and ready[player].count ~= count then
						ready[player].count = count
						sendClub(player)
					end
				end
			end
		end
	end
end

local function pollAssignments()
	local map = MemoryStoreService:GetHashMap(ASSIGNMENTS)
	for player, info in table.clone(ready) do
		local ok, value = pcall(function()
			return map:GetAsync(tostring(player.UserId))
		end)
		if ok and typeof(value) == "table" and ready[player] == info then
			ready[player] = nil
			pcall(function()
				map:RemoveAsync(tostring(player.UserId))
			end)
			reply(player, true, "Match trouvé contre " .. tostring(value.opponent) .. " !")
			task.spawn(deps.MatchmakingManager.teleport, { player }, value.code, value.mode)
		end
	end
end

-- Appelé par le serveur qui tient le verrou du matchmaking (un seul à la fois)
function ClubManager.formMatches()
	local map = MemoryStoreService:GetSortedMap(READY)
	local ok, items = pcall(function()
		return map:GetRangeAsync(Enum.SortDirection.Ascending, 100)
	end)
	if not ok or #items == 0 then
		return
	end
	local now = os.time()
	local entries = {}
	for _, item in items do
		local value = item.value
		if typeof(value) == "table" and value.players then
			local players = {}
			for userId, seen in value.players do
				if now - seen <= FRESH then
					table.insert(players, tonumber(userId))
				end
			end
			table.sort(players)
			table.insert(entries, {
				id = value.id,
				key = item.key,
				kind = value.kind,
				division = value.division,
				round = value.round or 0,
				since = value.since,
				players = players,
				name = value.name,
				kit = value.kit,
			})
		end
	end
	local size = ModeDefinitions.get("ClubLeague").teamSize
	local assignments = MemoryStoreService:GetHashMap(ASSIGNMENTS)
	for _, pair in ClubDefinitions.pair(entries, now, GATHER, ALONE) do
		local a, b = pair.a, pair.b
		local function pick(entry)
			return entry and table.move(entry.players, 1, math.min(size, #entry.players), 1, {}) or {}
		end
		local home = { Id = a.id, Name = a.name, Kit = a.kit, Division = a.division }
		local away = b and { Id = b.id, Name = b.name, Kit = b.kit, Division = b.division } or opponentClub(a.division)
		local config = matchConfig(a.kind, home, away, pick(a), pick(b))
		for _, entry in { a, b } do
			pcall(function()
				map:RemoveAsync(entry.key)
			end)
		end
		local code = deps.MatchmakingManager.reserve(config)
		if code then
			for teamKey, opponent in { Home = away.Name, Away = home.Name } do
				for _, userId in config.teams[teamKey] do
					pcall(function()
						assignments:SetAsync(
							tostring(userId),
							{ code = code, mode = config.mode, opponent = opponent },
							120
						)
					end)
				end
			end
		end
	end
end

---------------------------------------------------------------- Le match

local function currentClubMatch()
	if deps.ModeManager.isStudio() then
		return studioMatch
	end
	local config = deps.ModeManager.getServerConfig()
	return config and config.club or nil
end

local function onBegin(mode)
	if not mode.club then
		return nil
	end
	local match = currentClubMatch()
	if match then
		deps.NationManager.setOverride(
			match.Home.Kit,
			match.Away.Kit,
			{ Home = match.Home.Name, Away = match.Away.Name }
		)
		deps.BotManager.setSkill(ClubDefinitions.level(match.Home.Division), ClubDefinitions.level(match.Away.Division))
	end
	return nil
end

local function record(match, info)
	local scorers, playersOf = {}, { Home = {}, Away = {} }
	for _, report in info.reports or {} do
		scorers[tostring(report.player.UserId)] = report.entry.counters.Goals
		table.insert(playersOf[report.teamKey], report.player.UserId)
	end
	for teamKey, other in { Home = "Away", Away = "Home" } do
		local side = match[teamKey]
		if side.Id ~= "" then
			local outcome = nil
			local ok, club = updateKey("Club_" .. side.Id, function(old)
				outcome = nil
				if typeof(old) ~= "table" or old.Closed then
					return nil
				end
				outcome = ClubDefinitions.applyResult(old, {
					matchId = match.MatchId,
					kind = match.Kind,
					own = info.score[teamKey],
					other = info.score[other],
					won = info.winner == teamKey,
					opponent = match[other].Name,
					scorers = scorers,
					players = playersOf[teamKey],
				}, os.time())
				return outcome and old or nil
			end)
			if ok and outcome then
				remember(club)
				for _, report in info.reports or {} do
					if report.teamKey == teamKey and report.eligible and report.player.Parent then
						deps.DataManager.update(report.player, function(data)
							data.Credits = (data.Credits or 0) + outcome.credits
						end)
						deps.Remotes.notify(report.player, "ClubMatchEnd", outcome)
						sendClub(report.player)
					end
				end
			end
		end
	end
end

local function backToMenu()
	studioMatch = nil
	if deps.ModeManager.isStudio() then
		task.delay(Config.Match.FullTimeDuration, function()
			deps.ModeManager.requestLocalSwitch("QuickMatch")
			for _, player in Players:GetPlayers() do
				deps.MenuManager.leaveGame(player)
			end
		end)
	end
end

local function onEnd(mode, info)
	local match = mode.club and currentClubMatch()
	if match then
		record(match, info)
		backToMenu()
	end
end

-- Tout le monde a quitté : défaite 0-3 contre l'ordinateur, sinon rien (les deux clubs sont partis)
local function onAbort(mode)
	local match = mode.club and currentClubMatch()
	if match then
		if match.Away.Id == "" then
			record(match, { score = { Home = 0, Away = 3 }, winner = "Away" })
		end
		backToMenu()
	end
end

function ClubManager.init(dependencies)
	deps = dependencies
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE)
	end)
	store = ok and result or nil
	if store and deps.ModeManager.isStudio() then
		-- Studio sans « Enable Studio Access to API Services » : clubs en mémoire, pour pouvoir tester
		local readable = pcall(function()
			store:GetAsync("Test")
		end)
		store = readable and store or nil
	end

	deps.Remotes.ClubAction.OnServerEvent:Connect(onAction)
	deps.MatchManager.onMatchBegin(onBegin)
	deps.MatchManager.onMatchEnd(onEnd)
	deps.MatchManager.onMatchAbort(onAbort)
	Players.PlayerRemoving:Connect(function(player)
		ready[player] = nil
		invites[player] = nil
	end)

	if deps.ModeManager.isStudio() or deps.ModeManager.isReserved() then
		return
	end
	task.spawn(function()
		while true do
			task.wait(5)
			if next(ready) then
				local worked, err = pcall(function()
					pollAssignments()
					publishReady()
				end)
				if not worked then
					warn("[ClubManager] " .. tostring(err))
				end
			end
		end
	end)
end

return ClubManager
