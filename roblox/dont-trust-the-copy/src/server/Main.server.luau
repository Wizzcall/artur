-- Boucle du serveur : lobby -> partie -> résultat -> lobby
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local Config = require(ReplicatedStorage.Shared.Config)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Bots = require(script.Parent.Bots)
local Data = require(script.Parent.Data)
local Leaderboards = require(script.Parent.Leaderboards)
local MapBuilder = require(script.Parent.MapBuilder)
local Round = require(script.Parent.Round)
local Shop = require(script.Parent.Shop)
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
Leaderboards.start(world.map.boards)

-- Les auras n'existent que dans le lobby : en partie, elles trahiraient le Double
local lobbyOpen = true
local function aura(player)
	if lobbyOpen and player.Character then
		local p = { model = player.Character }
		world:effect(p, Data.effect(player), false)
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

-- ===== Actions des clients : jamais de confiance, tout est revérifié dans Round =====
local lastAction = {}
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
	if kind == "buy" then
		Shop.prompt(player, value)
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
	elseif kind == "emote" then
		round:emote(p, value)
	elseif kind == "bet" then
		round:bet(p, value)
	elseif kind == "detective" then
		round:detect(p)
	elseif kind == "whisper" then
		round:whisper(p, value)
	elseif kind == "answer" then
		round:answer(p, value)
	elseif kind == "vote" then
		round:vote(p, value)
	end
end)
Players.PlayerRemoving:Connect(function(player)
	lastAction[player] = nil
end)

-- ===== Partie =====
local function gather()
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
	while #participants > 0 and #participants < Config.MinParticipants do
		index += 1
		table.insert(participants, world:prepareBot(index, names[index] or "Bot " .. index))
	end
	return participants
end

local function playRound()
	lobbyOpen = false
	local participants = gather()
	-- Ceux qui ont quitté pendant la préparation
	for i = #participants, 1, -1 do
		local p = participants[i]
		if p.player and not p.player.Parent then
			table.remove(participants, i)
		end
	end
	if #participants < 3 then
		world:cleanup(participants)
		lobbyOpen = true
		return
	end

	local round = Round.new(world, Config, Rules, world.rng, participants)
	world.round = round
	for _, p in participants do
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

	local forced = if RunService:IsStudio() then Config.ForceRole else nil
	local ok, message = xpcall(function()
		-- Les rôles sont tirés au début de run() ; les bots attendent la première phase
		for _, p in participants do
			if p.isBot then
				Bots.start(world, round, p)
			end
		end
		local winner = round:run(forced)
		for _, p in participants do
			if p.player and p.player.Parent then
				local coins, won = Rules.reward(Config.Rewards, p, p == round.double, winner)
				if Shop.isVip(p.player) then
					coins *= 2
				end
				world:send(p, "toast", { text = { k = "toast.rewards", coins = coins }, seconds = 5 })
				Data.reward(p.player, {
					coins = coins,
					won = won,
					survived = p.alive,
					goodVotes = p.goodVotes,
					fuses = p.fuses,
					liar = won and p == round.double,
				})
				task.spawn(Data.save, p.player)
			end
		end
	end, debug.traceback)
	if not ok then
		warn("Partie interrompue : " .. tostring(message))
		toClient:FireAllClients("blackout", { on = false })
	else
		task.wait(Config.EndTime)
	end

	world.round = nil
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
	toClient:FireAllClients("phase", {
		phase = "LOBBY",
		night = 0,
		duration = Config.LobbyTime,
		title = "game.title",
		subtitle = "lobby.sub",
	})
	task.wait(Config.LobbyTime)
	playRound()
end
