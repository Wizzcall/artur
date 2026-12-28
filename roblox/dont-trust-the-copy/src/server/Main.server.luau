-- Boucle du serveur : lobby -> partie -> résultat -> lobby
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local Config = require(ReplicatedStorage.Shared.Config)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Bots = require(script.Parent.Bots)
local Badges = require(script.Parent.Badges)
local Data = require(script.Parent.Data)
local Leaderboards = require(script.Parent.Leaderboards)
local MapBuilder = require(script.Parent.MapBuilder)
local Monsters = require(script.Parent.Monsters)
local Round = require(script.Parent.Round).setup(require(script.Parent.Questions), require(script.Parent.Duo))
local Nightmare = require(script.Parent.Nightmare)(Round)
local Secrets = require(script.Parent.Secrets)
local Shop = require(script.Parent.Shop)
local Voice = require(script.Parent.Voice)
local World = require(script.Parent.World)

Players.CharacterAutoLoads = false

local toClient = Instance.new("RemoteEvent")
toClient.Name = "ToClient"
toClient.Parent = ReplicatedStorage
local toServer = Instance.new("RemoteEvent")
toServer.Name = "ToServer"
toServer.Parent = ReplicatedStorage

local world = World.new(MapBuilder.build(), toClient)
Data.start(toClient)
Monsters.start()
Voice.start()
Leaderboards.start(world.map.boards)

-- Les auras n'existent que dans le lobby : en partie, elles trahiraient le Double
local lobbyOpen = true
local function aura(player)
	if lobbyOpen and player.Character then
		local p = { model = player.Character }
		world:effect(p, Data.effect(player), false)
		local data = Data.get(player)
		local level = Levels.of(data.xp)
		world:rank(player.Character, level, if data.owned["title:insider"] then "rank.insider" else Levels.title(level))
		if Shop.isVip(player) then
			local humanoid = world.humanoid(p)
			if humanoid then
				humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			end
			world:plate(p, "👑 " .. player.DisplayName, nil)
			local plate = world.root(p) and world.root(p):FindFirstChild("Plate")
			if plate then
				plate.TextLabel.TextColor3 = Color3.fromRGB(255, 205, 60)
			end
		end
	end
end

-- ===== Chat : coupé pendant la partie, sinon le vrai pseudo trahit le Double =====
local chatOpen = true
local function applyChat(source)
	if source:IsA("TextSource") then
		source.CanSend = chatOpen
	end
end
TextChatService.DescendantAdded:Connect(applyChat)
local function setChat(open)
	chatOpen = open
	for _, descendant in TextChatService:GetDescendants() do
		applyChat(descendant)
	end
end

Secrets.start(toClient, function()
	return lobbyOpen
end, aura)
Shop.start(Data.purchase, function(player)
	Data.push(player)
	aura(player)
end)

-- ===== Joueurs =====
local function onPlayer(player)
	-- Mort hors partie (chute dans le lobby…) : on réapparaît
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if not humanoid then
			return
		end
		if character:WaitForChild("HumanoidRootPart", 10) then
			aura(player)
		end
		humanoid.Died:Connect(function()
			local p = world:_participant(player)
			if p and p.alive then
				return -- géré par la partie
			end
			task.wait(4)
			if player.Parent and player.Character == character and not (p and world.round) then
				player:LoadCharacterAsync()
			end
		end)
	end)
	player:LoadCharacterAsync()
	Shop.load(player)
	Data.load(player)
	aura(player)
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end

Players.PlayerRemoving:Connect(function(player)
	local p = world:_participant(player)
	if p then
		world.round:eliminate(p)
	end
end)

-- ===== Vote de la map, dans le lobby =====
local voting = false
local votingEnds = 0
local mapVotes = {}

local VOTES = table.clone(Config.Maps)
table.insert(VOTES, "nightmare") -- la Nuit du monstre, dans une map au hasard

local function countVotes()
	local counts = {}
	for _, id in VOTES do
		counts[id] = 0
	end
	for player, id in mapVotes do
		if player.Parent then
			counts[id] += 1
		end
	end
	return counts
end

local function sendVotes()
	toClient:FireAllClients("maps", { counts = countVotes() })
end

local function sendLobby(player)
	local data = {
		phase = "LOBBY",
		night = 0,
		duration = math.max(0, votingEnds - os.clock()),
		title = "game.title",
		subtitle = "lobby.sub",
	}
	if player then
		toClient:FireClient(player, "phase", data)
		toClient:FireClient(player, "maps", { counts = countVotes() })
	else
		toClient:FireAllClients("phase", data)
		sendVotes()
	end
end

local function chooseMap()
	local counts, best, ties = countVotes(), -1, {}
	for _, id in VOTES do
		if id == "nightmare" and counts[id] == 0 then
			continue -- ce mode se choisit, il ne tombe jamais au hasard
		end
		if counts[id] > best then
			best, ties = counts[id], { id }
		elseif counts[id] == best then
			table.insert(ties, id)
		end
	end
	return ties[world.rng:NextInteger(1, #ties)]
end

-- Un joueur qui arrive pendant le vote doit aussi pouvoir voter
Players.PlayerAdded:Connect(function(player)
	if voting then
		sendLobby(player)
	end
end)

-- ===== Actions des clients : jamais de confiance, tout est revérifié dans Round =====
local lastAction = {}
local testRole = nil
toServer.OnServerEvent:Connect(function(player, kind, value)
	local now = os.clock()
	if now - (lastAction[player] or 0) < 0.1 then
		return
	end
	lastAction[player] = now
	if kind == "effect" then
		if Data.chooseEffect(player, value) then
			aura(player)
		end
		return
	end
	if kind == "monster" then
		if type(value) == "table" then
			Data.chooseMonster(player, value.slot, value.id)
		end
		return
	end
	if kind == "code" then
		Secrets.redeem(player, value)
		return
	elseif kind == "codes" then
		Secrets.open(player)
		return
	elseif kind == "codeNew" then
		Secrets.create(player, value)
		return
	elseif kind == "codeDelete" then
		Secrets.remove(player, value)
		return
	end
	if kind == "hideKeys" then
		Data.setHideKeys(player, value)
		return
	end
	if kind == "map" then
		if voting and table.find(VOTES, value) then
			mapVotes[player] = value
			sendVotes()
		end
		return
	end
	if kind == "buy" then
		Shop.prompt(player, value)
		return
	end
	if kind == "testRole" then -- le menu de test, jamais actif dans le jeu publié
		if RunService:IsStudio() and type(value) == "string" then
			testRole = if value == "RANDOM" then nil else value
		end
		return
	end
	local p = world:_participant(player)
	if not p then
		return
	end
	local round = world.round
	if kind == "attack" then
		round:attack(p)
	elseif kind == "sabotage" then
		round:sabotage(p)
	elseif kind == "lock" then
		round:lockDoor(p)
	elseif kind == "scream" then
		round:fakeScream(p)
	elseif kind == "scare" then
		round:scare(p)
	elseif kind == "guard" then
		round:protect(p, value)
	elseif kind == "photo" then
		round:shoot(p, value)
	elseif kind == "say" then
		round:say(p, value)
	elseif kind == "haunt" then
		local near = type(value) == "table" and world:_byModel(value.model)
		round:haunt(p, type(value) == "table" and value.kind, near or nil, type(value) == "table" and value.word)
	elseif kind == "duo" then
		round:actDuo(p, value)
	elseif kind == "duoClose" then
		round:closeDuo(p)
	elseif kind == "stir" then
		round:stir(p)
	elseif kind == "torch" then
		round:toggleTorch(p)
	elseif kind == "taskDone" then
		round:finishTask(p)
	elseif kind == "trap" or kind == "doll" then
		round:placeTrap(p, kind)
	elseif kind == "emote" then
		round:emote(p, value)
	elseif kind == "bet" then
		round:bet(p, value)
	elseif kind == "power" then
		round:usePower(p)
	elseif kind == "detective" then
		round:detect(p)
	elseif kind == "whisper" then
		round:whisper(p, value)
	elseif kind == "answer" then
		round:answer(p, value)
	elseif kind == "mirror" then
		round:reflect(p, value)
	elseif kind == "vote" then
		round:vote(p, value)
	end
end)
Players.PlayerRemoving:Connect(function(player)
	lastAction[player] = nil
end)

-- ===== Partie =====
local function gather(nightmare)
	local participants = {}
	for _, player in Rules.shuffle(world.rng, Players:GetPlayers()) do
		if #participants < Config.MaxParticipants then
			local ok, p = pcall(world.preparePlayer, world, player)
			if ok and p then
				table.insert(participants, p)
			end
		end
	end
	-- Deux pseudos identiques fausseraient tout : on numérote les doublons
	local taken = {}
	for _, p in participants do
		local base, n = p.name, 1
		while taken[p.name] do
			n += 1
			p.name = base .. " " .. n
		end
		taken[p.name] = true
	end
	local names = {}
	for _, name in Rules.shuffle(world.rng, Config.BotNames) do
		if not taken[name] then
			table.insert(names, name)
		end
	end
	local index = 0
	while not nightmare and #participants > 0 and #participants < Config.MinParticipants do
		index += 1
		table.insert(participants, world:prepareBot(index, names[index] or "Bot " .. index))
	end
	return participants
end

local function playRound(nightmare)
	lobbyOpen = false
	Secrets.calm() -- plus de grosses têtes : elles fausseraient les avatars copiés
	local participants = gather(nightmare)
	-- Ceux qui ont quitté pendant la préparation
	for i = #participants, 1, -1 do
		local p = participants[i]
		if p.player and not p.player.Parent then
			table.remove(participants, i)
		end
	end
	if #participants < (if nightmare then 1 else 3) then
		world:cleanup(participants)
		lobbyOpen = true
		return
	end

	local round = (if nightmare then Nightmare else Round).new(world, Config, Rules, world.rng, participants)
	world.round = round
	for _, p in participants do
		if p.player then
			p.look, p.cry = Data.monster(p.player)
		end
		local humanoid = world.humanoid(p)
		if humanoid then
			humanoid.Died:Connect(function()
				if world.round == round then
					round:eliminate(p)
				end
			end)
		end
	end
	setChat(false)

	-- Pendant le premier calme, chacun garde une copie des vrais visages (scène de fin, photos)
	task.delay(4, function()
		if world.round == round and (round.phase == "CALM" or nightmare) then
			local list = {}
			for _, p in participants do
				table.insert(list, { name = p.name, model = p.model or p.player and p.player.Character })
			end
			world:send(nil, "faces", { list = list })
		end
	end)

	local forced = if RunService:IsStudio() then testRole or Config.ForceRole else nil
	local ok, message = xpcall(function()
		-- Les rôles sont tirés au début de run() ; les bots attendent la première phase
		for _, p in participants do
			if p.isBot then
				Bots.start(world, round, p)
			end
		end
		round.forceEvent = if RunService:IsStudio() then Config.ForceEvent else nil
		local winner = round:run(forced)
		local awards, scares = Rules.awards(participants), {}
		for _, p in participants do
			if p.scare then
				table.insert(scares, {
					name = p.name,
					kind = p.scare.kind,
					night = p.scare.night,
					room = p.scare.room,
					look = round.double.look,
				})
			end
		end
		for _, p in participants do
			if p.player and p.player.Parent then
				local coins, won = Rules.reward(Config.Rewards, p, round:isEvil(p), winner)
				local xp = coins
				if Shop.isVip(p.player) then
					coins *= 2
				end
				local before, after = Data.reward(p.player, {
					coins = coins,
					xp = xp,
					won = won,
					survived = p.alive,
					goodVotes = p.goodVotes,
					fuses = p.fuses,
					tasks = p.tasksDone,
					doors = p.doors,
					hides = p.hides,
					liar = won and p == round.double,
				})
				for _, id in Rules.badges(p, won, p == round.double, p == round.killer) do
					Badges.give(p.player, id)
				end
				world:send(p, "report", {
					won = won,
					coins = coins,
					before = before or 0,
					after = after or xp,
					stats = { fuses = p.fuses, tasks = p.tasksDone, goodVotes = p.goodVotes, kills = p.kills, scares = p.scares },
					awards = awards,
					scares = scares,
					look = round.double.look,
				})
				task.spawn(Data.save, p.player)
			end
		end
	end, debug.traceback)
	if not ok then
		warn("Partie interrompue : " .. tostring(message))
		toClient:FireAllClients("blackout", { on = false })
	else
		task.wait(if nightmare then Config.Nightmare.EndTime else Config.EndTime)
	end

	world.round = nil
	for _, player in Players:GetPlayers() do
		Voice.allow(player, true)
	end
	toClient:FireAllClients("camera", {})
	setChat(true)
	world:cleanup(participants)
	lobbyOpen = true
	for _, player in Players:GetPlayers() do
		task.spawn(function()
			player:LoadCharacterAsync()
		end)
	end
end

while true do
	while #Players:GetPlayers() == 0 do
		task.wait(1)
	end
	mapVotes = {}
	voting = true
	votingEnds = os.clock() + Config.LobbyTime
	sendLobby(nil)
	task.wait(Config.LobbyTime)
	voting = false
	local map = chooseMap()
	local nightmare = map == "nightmare"
	if nightmare then
		map = Config.Maps[world.rng:NextInteger(1, #Config.Maps)]
	end
	toClient:FireAllClients("toast", { text = { k = "map.chosen", map = { k = if nightmare then "map.nightmare" else "map." .. map } }, seconds = 5 })
	world:setArena(map)
	toClient:FireAllClients("map", { id = map })
	playRound(nightmare)
end
