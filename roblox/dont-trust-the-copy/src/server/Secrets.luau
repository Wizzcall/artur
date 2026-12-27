-- Les codes secrets. Aucun code n'est écrit ici : le propriétaire du jeu les crée depuis le lobby,
-- et ils vivent dans la sauvegarde du jeu. Fouiller le jeu ou son code source ne donne donc rien.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(script.Parent.Data)

local Secrets = {}

local MAX_CODES = 60
local REFRESH = 60 -- un nouveau code marche partout en une minute au plus
local TRIES, COOLDOWN = 6, 60 -- essais ratés avant une pause

local store
pcall(function() -- échoue si le jeu n'est pas publié : les codes ne durent alors que le temps du test
	store = DataStoreService:GetDataStore("SecretCodes_v1")
end)

local codes = {} -- CODE -> { reward, till (0 = sans fin), born }
local uses = {} -- CODE -> utilisations pas encore enregistrées
local misses = {} -- [player] = { n, till }
local remote, isLobby, refreshAura
local effect -- { id, till }

-- Majuscules, sans espace ni ponctuation : « gross tete! » vaut « GROSSTETE »
function Secrets.clean(text)
	if type(text) ~= "string" or #text > 60 then
		return nil
	end
	local word = string.gsub(string.upper(text), "[^%w]", "")
	return if #word >= 4 and #word <= 20 then word else nil
end

local function reward(id)
	for _, item in Config.Secrets do
		if item.id == id then
			return item
		end
	end
	return nil
end

function Secrets.isOwner(player)
	if RunService:IsStudio() then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User then
		return player.UserId == game.CreatorId
	end
	local ok, rank = pcall(player.GetRankInGroupAsync, player, game.CreatorId)
	return ok and rank == 255
end

-- Toute écriture relit d'abord la sauvegarde : deux serveurs ne s'effacent pas
local function change(edit)
	if not store then
		edit(codes)
		return true
	end
	local ok, result = pcall(store.UpdateAsync, store, "all", function(old)
		local list = if type(old) == "table" then old else {}
		edit(list)
		return list
	end)
	if ok and result then
		codes = result
		return true
	end
	warn("Codes non enregistrés : " .. tostring(result))
	if RunService:IsStudio() then -- sans accès à la sauvegarde, on peut quand même essayer
		store = nil
		edit(codes)
		return true
	end
	return false
end

local function refresh()
	if store then
		local ok, result = pcall(store.GetAsync, store, "all")
		if ok then
			codes = if type(result) == "table" then result else {}
		end
	end
end

local function flush()
	if next(uses) == nil then
		return
	end
	local sent = uses
	uses = {}
	local ok = change(function(list)
		for code, n in sent do
			if list[code] then
				list[code].uses = (list[code].uses or 0) + n
			end
		end
	end)
	if not ok then
		for code, n in sent do
			uses[code] = (uses[code] or 0) + n
		end
	end
end

local function toast(player, text)
	remote:FireClient(player, "toast", { text = text, seconds = 5 })
end

-- La liste complète ne part que chez le propriétaire
local function show(player)
	local list = {}
	for code, entry in codes do
		table.insert(list, {
			code = code,
			reward = entry.reward,
			left = if entry.till == 0 then -1 else math.max(0, entry.till - os.time()),
			uses = (entry.uses or 0) + (uses[code] or 0),
			born = entry.born,
		})
	end
	table.sort(list, function(a, b)
		return a.born > b.born
	end)
	remote:FireClient(player, "codes", { owner = true, list = list, saved = store ~= nil })
end

function Secrets.create(player, value)
	if not Secrets.isOwner(player) or type(value) ~= "table" then
		return false
	end
	local code, item, days = Secrets.clean(value.code), reward(value.reward), value.days
	if not code or not item or type(days) ~= "number" or days ~= days or days < 0 or days > 365 then
		toast(player, "code.badword")
		return false
	end
	local full = false
	local ok = change(function(list)
		local count = 0
		for _ in list do
			count += 1
		end
		full = count >= MAX_CODES and list[code] == nil
		if not full then
			list[code] = { reward = item.id, till = if days == 0 then 0 else os.time() + math.floor(days * 86400), born = os.time(), uses = 0 }
		end
	end)
	toast(player, if full then "code.full" elseif ok then { k = "code.made", code = code } else "code.failed")
	show(player)
	return ok and not full
end

function Secrets.remove(player, code)
	if not Secrets.isOwner(player) or type(code) ~= "string" then
		return false
	end
	local ok = change(function(list)
		list[code] = nil
	end)
	show(player)
	return ok
end

-- ===== Effets du lobby =====
local function scaleHead(character, factor)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local head = humanoid and humanoid:FindFirstChild("HeadScale")
	if head then
		local base = head:GetAttribute("Base") or head.Value
		head:SetAttribute("Base", base)
		head.Value = base * factor
	end
end

local function dress(character)
	local id = effect and effect.id
	pcall(function()
		scaleHead(character, if id == "bighead" then 2.8 else 1)
		character:ScaleTo(if id == "tiny" then 0.45 elseif id == "giant" then 1.7 else 1)
	end)
end

local function dressAll()
	workspace.Gravity = if effect and effect.id == "moon" then 45 else 196.2
	for _, player in Players:GetPlayers() do
		if player.Character then
			dress(player.Character)
		end
	end
end

-- Fin de l'effet : au bout du temps, ou dès qu'une partie commence
function Secrets.calm()
	if effect then
		effect = nil
		dressAll()
		remote:FireAllClients("secret", {})
	end
end

local function trigger(id)
	effect = { id = id, till = os.clock() + Config.SecretTime }
	local mine = effect
	dressAll()
	remote:FireAllClients("secret", { id = id, seconds = Config.SecretTime })
	task.delay(Config.SecretTime, function()
		if effect == mine then
			Secrets.calm()
		end
	end)
end

function Secrets.redeem(player, text)
	local miss = misses[player] or { n = 0, till = 0 }
	misses[player] = miss
	if os.clock() < miss.till then
		toast(player, "code.wait")
		return false
	end
	local code = Secrets.clean(text)
	local entry = code and codes[code]
	local item = entry and reward(entry.reward)
	if not entry or not item then
		miss.n += 1
		if miss.n >= TRIES then
			miss.n, miss.till = 0, os.clock() + COOLDOWN
		end
		toast(player, "code.unknown")
		return false
	end
	miss.n = 0
	if entry.till ~= 0 and os.time() > entry.till then
		toast(player, "code.expired")
		return false
	end
	if item.lobby then
		if not isLobby() then
			toast(player, "code.lobby")
			return false
		elseif effect then
			toast(player, "code.busy")
			return false
		end
		trigger(item.id)
	else
		local result = Data.secret(player, code .. ":" .. entry.born, item)
		if result ~= "ok" then
			toast(player, if result == "used" then "code.used" else "code.failed")
			return false
		end
		toast(player, { k = "code.won", reward = { k = "secret." .. item.id } })
		refreshAura(player)
	end
	uses[code] = (uses[code] or 0) + 1
	-- Les autres savent qu'il s'est passé quelque chose, jamais quel était le mot
	remote:FireAllClients("secretFound", { name = player.DisplayName })
	return true
end

function Secrets.start(remoteEvent, lobby, aura)
	remote, isLobby, refreshAura = remoteEvent, lobby, aura
	local function watch(player)
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("Humanoid", 10)
			while player.Parent and character.Parent and not player:HasAppearanceLoaded() do
				task.wait(0.2)
			end
			if effect and isLobby() then
				dress(character)
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		misses[player] = nil
	end)
	game:BindToClose(flush)
	task.spawn(function()
		while true do
			refresh()
			task.wait(REFRESH)
			flush()
		end
	end)
end

-- Ouverture du panneau : le propriétaire reçoit sa liste
function Secrets.open(player)
	if Secrets.isOwner(player) then
		show(player)
	end
end

return Secrets
