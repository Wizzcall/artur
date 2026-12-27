-- Pièces, victoires et effets : chargement, sauvegarde, achats.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Leaderboards = require(script.Parent.Leaderboards)
local Profile = require(script.Parent.Profile)
local Shop = require(script.Parent.Shop)

local Data = {}

local sessions = {} -- [player] = { stored, pending, canSave, saving }
local remote

local store
pcall(function() -- échoue si le jeu n'est pas publié
	store = DataStoreService:GetDataStore("PlayerData_v1")
end)

local function view(session)
	return Profile.merge(session.stored, session.pending)
end

function Data.get(player)
	local session = sessions[player]
	return if session then view(session) else Profile.empty()
end

function Data.missionList(data)
	local list = {}
	for _, mission in Profile.missionsFor(data.missions.day) do
		table.insert(list, {
			stat = mission.stat,
			goal = mission.goal,
			coins = mission.coins,
			progress = math.min(data.missions.progress[mission.stat] or 0, mission.goal),
			done = data.missions.done[mission.id] == true,
		})
	end
	return list
end

function Data.push(player)
	local data = Data.get(player)
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		stats.Wins.Value = data.wins
		stats.Coins.Value = data.coins
		stats.Level.Value = (Levels.of(data.xp))
	end
	if remote and player.Parent then
		remote:FireClient(player, "profile", {
			coins = data.coins,
			owned = data.owned,
			equipped = data.equipped,
			hideKeys = data.hideKeys,
			xp = data.xp,
			look = data.look,
			cry = data.cry,
			games = data.games,
			loaded = sessions[player] ~= nil,
			missions = Data.missionList(data),
			streak = data.daily.streak,
			vip = Shop.isVip(player),
			tomorrow = Profile.DailyCoins[math.min(data.daily.streak + 1, #Profile.DailyCoins)],
		})
	end
end

function Data.load(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in { "Level", "Wins", "Coins" } do
		local value = Instance.new("IntValue")
		value.Name = name
		value.Parent = stats
	end
	stats.Parent = player

	local ok, stored = false, nil
	for attempt = 1, 3 do
		if not store then
			break
		end
		ok, stored = pcall(store.GetAsync, store, "u" .. player.UserId)
		if ok then
			break
		end
		task.wait(attempt)
	end
	if not player.Parent then
		return
	end
	local pending = Profile.empty(Profile.today())
	if type(stored) == "table" and ok then
		pending.equipped = stored.equipped or "none"
		pending.hideKeys = stored.hideKeys == true
		pending.look, pending.cry = stored.look or "map", stored.cry or "wild"
	else
		stored = nil
	end
	-- Chargement raté : on n'écrira rien, pour ne jamais abîmer une vraie sauvegarde
	sessions[player] = { stored = stored, pending = pending, canSave = ok, saving = false }
	Data.push(player)
	local daily = view(sessions[player]).daily
	if ok and daily.claimed and remote then
		local coins = Profile.DailyCoins[math.min(daily.streak, #Profile.DailyCoins)]
		remote:FireClient(player, "toast", { text = { k = "toast.daily", streak = daily.streak, coins = coins }, seconds = 6 })
		task.spawn(Data.save, player)
	end
	if not ok and remote then
		remote:FireClient(player, "toast", { text = "toast.nosave" })
	end
end

function Data.save(player)
	local session = sessions[player]
	if not session or not session.canSave then
		return false
	end
	while session.saving do
		task.wait(0.1)
	end
	local sent = session.pending
	local stored = session.stored or {}
	local newDay = sent.daily.day > (stored.daily and stored.daily.day or 0)
	if not newDay and sent.coins == 0 and sent.games == 0 and next(sent.owned) == nil and next(sent.receipts) == nil and stored.equipped == sent.equipped and (stored.hideKeys == true) == sent.hideKeys and (stored.look or "map") == sent.look and (stored.cry or "wild") == sent.cry then
		return true
	end
	session.saving = true
	local before = session.stored
	-- Ce qui est gagné pendant l'écriture va dans un nouveau lot
	session.pending = Profile.empty(Profile.today())
	session.pending.equipped = sent.equipped
	session.pending.hideKeys = sent.hideKeys
	session.pending.look, session.pending.cry = sent.look, sent.cry
	session.stored = Profile.merge(before, sent)
	local ok, result
	for attempt = 1, 3 do
		ok, result = pcall(store.UpdateAsync, store, "u" .. player.UserId, function(old)
			return Profile.merge(old, sent)
		end)
		if ok then
			break
		end
		task.wait(attempt)
	end
	if ok then
		session.stored = result
		Leaderboards.submit(player, result)
	else
		warn("Sauvegarde impossible : " .. tostring(result))
		session.stored = before
		session.pending = Profile.combine(sent, session.pending)
	end
	session.saving = false
	return ok
end

function Data.reward(player, result)
	local session = sessions[player]
	if not session then
		return
	end
	local pending, today = session.pending, Profile.today()
	if pending.missions.day ~= today then -- minuit est passé pendant la partie
		pending.missions = { day = today, progress = {}, done = {} }
		pending.daily.day = today
	end
	local before = view(session)
	local function count(stat, amount)
		pending.missions.progress[stat] = (pending.missions.progress[stat] or 0) + amount
	end
	pending.coins += result.coins
	pending.games += 1
	pending.xp += result.xp
	pending.wins += if result.won then 1 else 0
	pending.detective += result.goodVotes
	pending.liar += if result.liar then 1 else 0
	count("games", 1)
	count("wins", if result.won then 1 else 0)
	count("survived", if result.survived then 1 else 0)
	count("goodVotes", result.goodVotes)
	count("fuses", result.fuses)
	count("tasks", result.tasks)
	count("doors", result.doors)
	count("hides", result.hides)
	Data.push(player)
	local after = view(session)
	local bonus = 0
	for _, mission in Profile.missionsFor(today) do
		if after.missions.done[mission.id] and not before.missions.done[mission.id] then
			bonus += mission.coins
		end
	end
	if bonus > 0 then
		task.delay(9, function() -- après la scène de fin
			if player.Parent then
				remote:FireClient(player, "toast", { text = { k = "toast.mission", coins = bonus }, seconds = 5 })
			end
		end)
	end
	return before.xp, after.xp
end

-- Achat de pièces : vrai seulement quand le reçu est bien enregistré
function Data.purchase(player, purchaseId, coins)
	local session = sessions[player]
	if not session or not session.canSave then
		return false
	end
	if not view(session).receipts[purchaseId] then
		session.pending.receipts[purchaseId] = coins
	end
	local saved = Data.save(player)
	Data.push(player)
	return saved and session.stored ~= nil and session.stored.receipts[purchaseId] ~= nil
end

local function findEffect(id)
	for _, effect in Config.Effects do
		if effect.id == id then
			return effect
		end
	end
	return nil
end

-- Achète si besoin, puis équipe
function Data.chooseEffect(player, id)
	local session, effect = sessions[player], findEffect(id)
	if not session or not effect then
		return false
	end
	if effect.passId and not Shop.owns(player, effect.passId) then
		Shop.promptPass(player, effect.passId)
		return false
	end
	local data = view(session)
	if effect.price > 0 and not data.owned[id] then
		if data.coins < effect.price then
			remote:FireClient(player, "toast", { text = "toast.poor" })
			return false
		end
		session.pending.coins -= effect.price
		session.pending.owned[id] = true
	end
	session.pending.equipped = id
	Data.push(player)
	return true
end

-- Récompense d'un code secret : une seule fois par joueur et par code
function Data.secret(player, key, item)
	local session = sessions[player]
	if not session then
		return "failed"
	end
	local owned = view(session).owned
	if owned["code:" .. key] then
		return "used"
	end
	local pending = session.pending
	pending.owned["code:" .. key] = true
	pending.coins += item.coins or 0
	if item.look then
		pending.owned["look:" .. item.look] = true
	end
	if item.title then
		pending.owned["title:" .. item.title] = true
	end
	Data.push(player)
	task.spawn(Data.save, player)
	return "ok"
end

local CATALOG = { look = Config.Looks, cry = Config.Cries }

-- Look ou cri du monstre : débloqué par le niveau, ou acheté en avance
function Data.chooseMonster(player, slot, id)
	local session, catalog = sessions[player], CATALOG[slot]
	if not session or not catalog then
		return false
	end
	for _, item in catalog do
		if item.id == id then
			local data = view(session)
			if not Levels.has(slot, item, (Levels.of(data.xp)), data.owned) then
				if item.secret then
					remote:FireClient(player, "toast", { text = "toast.secret", seconds = 5 })
					return false
				elseif data.coins < item.price then
					remote:FireClient(player, "toast", { text = "toast.poor" })
					return false
				end
				session.pending.coins -= item.price
				session.pending.owned[slot .. ":" .. id] = true
			end
			session.pending[slot] = id
			Data.push(player)
			return true
		end
	end
	return false
end

-- Ce que les autres verront ; nil = le monstre et le cri ordinaires
function Data.monster(player)
	local data = Data.get(player)
	return if data.look ~= "map" then data.look else nil, if data.cry ~= "wild" then data.cry else nil
end

function Data.setHideKeys(player, hidden)
	local session = sessions[player]
	if session and type(hidden) == "boolean" then
		session.pending.hideKeys = hidden
	end
end

function Data.effect(player)
	return findEffect(Data.get(player).equipped)
end

function Data.start(remoteEvent)
	remote = remoteEvent
	Players.PlayerRemoving:Connect(function(player)
		Data.save(player)
		sessions[player] = nil
	end)
	game:BindToClose(function()
		local left = 0
		for player in sessions do
			left += 1
			task.spawn(function()
				Data.save(player)
				left -= 1
			end)
		end
		local deadline = os.clock() + 25
		while left > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return Data
