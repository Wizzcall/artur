-- Pièces, victoires et effets : chargement, sauvegarde, achats.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Profile = require(script.Parent.Profile)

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

function Data.push(player)
	local data = Data.get(player)
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		stats.Wins.Value = data.wins
		stats.Coins.Value = data.coins
	end
	if remote and player.Parent then
		remote:FireClient(player, "profile", { coins = data.coins, owned = data.owned, equipped = data.equipped })
	end
end

function Data.load(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in { "Wins", "Coins" } do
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
	local pending = Profile.empty()
	if type(stored) == "table" and ok then
		pending.equipped = stored.equipped or "none"
	else
		stored = nil
	end
	-- Chargement raté : on n'écrira rien, pour ne jamais abîmer une vraie sauvegarde
	sessions[player] = { stored = stored, pending = pending, canSave = ok, saving = false }
	Data.push(player)
	if not ok and remote then
		remote:FireClient(player, "toast", { text = "toast.nosave" })
	end
end

function Data.save(player)
	local session = sessions[player]
	if not session or not session.canSave then
		return
	end
	while session.saving do
		task.wait(0.1)
	end
	local sent = session.pending
	if sent.coins == 0 and sent.games == 0 and next(sent.owned) == nil and (session.stored or {}).equipped == sent.equipped then
		return
	end
	session.saving = true
	local before = session.stored
	-- Ce qui est gagné pendant l'écriture va dans un nouveau lot
	session.pending = Profile.empty()
	session.pending.equipped = sent.equipped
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
	else
		warn("Sauvegarde impossible : " .. tostring(result))
		local later = session.pending
		local equipped = later.equipped
		session.stored = before
		later.coins += sent.coins
		later.wins += sent.wins
		later.games += sent.games
		for id in sent.owned do
			later.owned[id] = true
		end
		later.equipped = equipped
	end
	session.saving = false
end

function Data.reward(player, coins, won)
	local session = sessions[player]
	if session then
		session.pending.coins += coins
		session.pending.games += 1
		session.pending.wins += if won then 1 else 0
		Data.push(player)
	end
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
