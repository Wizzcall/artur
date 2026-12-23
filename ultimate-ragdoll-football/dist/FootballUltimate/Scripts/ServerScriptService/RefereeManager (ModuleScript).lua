--[[
	RefereeManager (ModuleScript) — ServerScriptService/RefereeManager
	Arbitrage des 5 fautes (FoulDefinitions), entièrement décidé par le serveur.

	Politique du mode (ModeDefinitions.fouls) :
	  "Auto"    → les fautes détectées sont sifflées automatiquement
	  "Referee" → mode Arbitre : un joueur arbitre (rôle "Referee", sans équipe, traverse joueurs et ballon).
	              Les fautes détectées lui sont PROPOSÉES ; il valide, ignore, ou siffle lui-même
	              n'importe laquelle des 5 fautes avec le carton de son choix.
	              Sans arbitre (absent / parti), l'arbitrage automatique prend le relais.
	  "Off"     → pas de fautes (Entraînement, Free Play, Tirs au but)

	Détections reçues : tacle et charge (ActionManager), main (BallManager), obstruction du gardien
	(ActionManager), hors-jeu (ici : position des joueurs au moment de chaque passe / tir).
	Décision : carton (FoulDefinitions.decideCard, cumul compris) + reprise (coup franc / penalty),
	transmise à MatchManager qui arrête le jeu et organise la reprise.
	Carton rouge : le joueur est exclu (spectateur) jusqu'à la fin du match.
]]

local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Modules.Config)
local FoulDefinitions = require(ReplicatedStorage.Modules.FoulDefinitions)

local RefereeManager = {}

local deps -- { Remotes, Security, TeamManager, BallManager, PlayerStats, GoalkeeperManager, ModeManager, onSendOff }
local matchState
local policy = "Off"
local offsideEnabled = false
local refereeModeActive = false
local referee = nil
local pending = nil -- décision en attente d'exécution par MatchManager
local records = {} -- [player] = { fouls, yellows, red }
local lastFoulClock = 0
local offsideWatch = nil -- { team, players = { [player] = true }, time }
local suggestions = {} -- [id] = { foul, time }
local nextSuggestionId = 0
local lastHandball = {} -- [player] = os.clock()

local IN_PLAY = { Playing = true, Overtime = true }

---------------------------------------------------------------- Groupes de collision

-- À appeler au démarrage, avant la création du ballon et des personnages
function RefereeManager.setupCollisionGroups()
	for _, name in { "URF_Players", "URF_Ball", "URF_BallHeld", "URF_Referee" } do
		pcall(function()
			PhysicsService:RegisterCollisionGroup(name)
		end)
	end
	pcall(function()
		PhysicsService:CollisionGroupSetCollidable("URF_Referee", "URF_Players", false)
		PhysicsService:CollisionGroupSetCollidable("URF_Referee", "URF_Ball", false)
		-- Ballon au pied : il ne bute pas dans les jambes
		PhysicsService:CollisionGroupSetCollidable("URF_BallHeld", "URF_Players", false)
		PhysicsService:CollisionGroupSetCollidable("URF_BallHeld", "URF_Referee", false)
		PhysicsService:CollisionGroupSetCollidable("URF_Referee", "URF_Referee", false)
	end)
end

local function groupFor(player)
	return player:GetAttribute("Role") == "Referee" and "URF_Referee" or "URF_Players"
end

local function applyGroup(player)
	local character = player.Character
	if not character then
		return
	end
	local group = groupFor(player)
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = group
		end
	end
end

---------------------------------------------------------------- Outils

local function setAttr(name, value)
	if matchState and matchState:GetAttribute(name) ~= value then
		matchState:SetAttribute(name, value)
	end
end

local function fieldDims()
	return deps.GoalkeeperManager.fieldDims()
end

local function rootOf(player)
	local character = player and player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function inPlay()
	return matchState ~= nil and IN_PLAY[matchState:GetAttribute("State")] == true
end

local function hasReferee()
	return refereeModeActive and referee ~= nil and referee.Parent ~= nil
end

local function record(player)
	records[player] = records[player] or { fouls = 0, yellows = 0, red = false }
	return records[player]
end

local function publishReferee()
	setAttr("FoulPolicy", policy)
	setAttr("RefereeMode", refereeModeActive)
	setAttr("Referee", hasReferee() and referee.DisplayName or "")
end

---------------------------------------------------------------- Décision

local foulCount = 0
local function decide(foul, forcedCard, byReferee)
	local offender = foul.offender
	local offenderTeam = deps.TeamManager.getTeamKey(offender)
	if not offenderTeam then
		return
	end
	local rec = record(offender)
	local card
	if forcedCard then
		card = FoulDefinitions.escalate(forcedCard, rec)
	else
		card = FoulDefinitions.decideCard(foul, rec)
	end
	rec.fouls += 1
	if card == "Yellow" then
		rec.yellows += 1
	elseif card == "Red" then
		rec.red = true
	end

	local restart = FoulDefinitions.decideRestart(
		foul.type,
		foul.position.X,
		foul.position.Z,
		Config.Teams[offenderTeam].AttackDirection,
		fieldDims()
	)
	local fouledTeam = deps.TeamManager.other(offenderTeam)
	-- L'arbitre du terrain vient sur place et montre le carton (RefereeBody)
	foulCount += 1
	setAttr("FoulPosition", foul.position)
	setAttr("FoulCall", string.format("%d;%s;%s", foulCount, foul.type, card))
	pending = {
		foul = foul,
		card = card,
		kind = restart.kind,
		team = fouledTeam,
		position = Vector3.new(restart.x, foul.position.Y, restart.z),
		victim = foul.victim,
	}
	lastFoulClock = os.clock()
	offsideWatch = nil

	deps.PlayerStats.increment(offender, "Fautes")
	if card == "Yellow" then
		deps.PlayerStats.increment(offender, "Jaunes")
	elseif card == "Red" then
		deps.PlayerStats.increment(offender, "Rouges")
	end
	offender:SetAttribute("Yellows", rec.yellows)

	deps.Remotes.MatchNotify:FireAllClients("Foul", {
		foul = foul.type,
		name = FoulDefinitions.Fouls[foul.type].name,
		offender = offender.DisplayName,
		victim = foul.victim and foul.victim.DisplayName or nil,
		card = card,
		restart = restart.kind,
		team = fouledTeam,
		byReferee = byReferee == true,
	})

	if card == "Red" and Config.Fouls.SendOffOnRed and deps.onSendOff then
		task.delay(1.5, function()
			if offender.Parent and deps.TeamManager.getTeamKey(offender) then
				deps.onSendOff(offender)
			end
		end)
	end
end

--[[
	Signalement d'une faute détectée.
	foul = { type, offender, victim?, position (Vector3), fromBehind?, preventsGoal? }
]]
function RefereeManager.report(foul)
	if policy == "Off" or not inPlay() or pending then
		return
	end
	if os.clock() - lastFoulClock < Config.Fouls.StoppageCooldown then
		return
	end
	if not foul.offender or not deps.TeamManager.getTeamKey(foul.offender) then
		return
	end
	if hasReferee() then
		-- Mode Arbitre : proposition seulement, l'arbitre décide
		nextSuggestionId += 1
		suggestions[nextSuggestionId] = { foul = foul, time = os.clock() }
		deps.Remotes.MatchNotify:FireClient(referee, "FoulSuggestion", {
			id = nextSuggestionId,
			foul = foul.type,
			name = FoulDefinitions.Fouls[foul.type].name,
			offender = foul.offender.DisplayName,
			offenderUserId = foul.offender.UserId,
			suggestedCard = FoulDefinitions.decideCard(foul, record(foul.offender)),
		})
		return
	end
	decide(foul, nil, false)
end

function RefereeManager.hasPending()
	return pending ~= nil
end

function RefereeManager.takePending()
	local decision = pending
	pending = nil
	return decision
end

---------------------------------------------------------------- Main

local function reportHandball(player, _hitPart, ballVelocity)
	if not inPlay() then
		return
	end
	-- Gardien dans sa surface : il a le droit
	if deps.GoalkeeperManager.isKeeperInOwnArea(player) then
		return
	end
	local ball = deps.BallManager.getBall()
	local root = rootOf(player)
	if not ball or not root then
		return
	end
	-- Rebond au ras du sol ignoré (sauf joueur au sol en plongeon / ragdoll)
	local height = ball.Position.Y - Config.Field.Center.Y
	if height < Config.Fouls.HandballMinHeight and player.Character:GetAttribute("Ragdolled") ~= true then
		return
	end
	if os.clock() - (lastHandball[player] or 0) < 2 then
		return
	end
	lastHandball[player] = os.clock()

	-- Main qui empêche un but : ballon qui file vers son propre but, dans sa surface
	local teamKey = deps.TeamManager.getTeamKey(player)
	local attackDir = Config.Teams[teamKey].AttackDirection
	local towardOwnGoal = -ballVelocity.X * attackDir
	local inOwnArea = deps.GoalkeeperManager.isInOwnArea(player)
	RefereeManager.report({
		type = "Handball",
		offender = player,
		position = ball.Position,
		preventsGoal = inOwnArea and towardOwnGoal > 30,
	})
end

---------------------------------------------------------------- Hors-jeu

local function relOf(position, attackDir)
	return (position.X - Config.Field.Center.X) * attackDir
end

local function onKicked(kicker)
	if not offsideEnabled or policy == "Off" or not inPlay() then
		offsideWatch = nil
		return
	end
	local teamKey = deps.TeamManager.getTeamKey(kicker)
	local ball = deps.BallManager.getBall()
	if not teamKey or not ball then
		return
	end
	local attackDir = Config.Teams[teamKey].AttackDirection
	local defenders = {}
	for _, opponent in deps.TeamManager.getSquad(deps.TeamManager.other(teamKey)) do
		local root = rootOf(opponent)
		if root then
			table.insert(defenders, relOf(root.Position, attackDir))
		end
	end
	-- Le hors-jeu n'a de sens qu'avec des équipes assez fournies
	if #defenders < 3 then
		offsideWatch = nil
		return
	end
	local watched = {}
	local any = false
	local ballRel = relOf(ball.Position, attackDir)
	for _, mate in deps.TeamManager.getSquad(teamKey) do
		local root = rootOf(mate)
		if mate ~= kicker and root then
			if
				FoulDefinitions.isOffsidePosition(
					relOf(root.Position, attackDir),
					ballRel,
					defenders,
					Config.Field.Length / 2
				)
			then
				watched[mate] = true
				any = true
			end
		end
	end
	offsideWatch = any and { team = teamKey, players = watched, time = os.clock() } or nil
end

local function onTouched(player)
	local watch = offsideWatch
	if not watch then
		return
	end
	if os.clock() - watch.time > 6 then
		offsideWatch = nil
		return
	end
	local teamKey = deps.TeamManager.getTeamKey(player)
	if teamKey ~= watch.team then
		offsideWatch = nil -- un adversaire a touché le ballon
		return
	end
	if watch.players[player] then
		offsideWatch = nil
		local root = rootOf(player)
		RefereeManager.report({
			type = "Offside",
			offender = player,
			position = root and root.Position or deps.BallManager.getBall().Position,
		})
	end
end

---------------------------------------------------------------- Arbitre humain

local function setReferee(player)
	if referee and referee ~= player and referee.Parent then
		referee:SetAttribute("Role", "Field")
		applyGroup(referee)
	end
	referee = player
	if player then
		player:SetAttribute("Role", "Referee")
		applyGroup(player)
		deps.Remotes.MatchNotify:FireAllClients("RefereeAssigned", { player = player.DisplayName })
	end
	publishReferee()
end

local function onRefereeCall(player, foulType, offenderUserId, card, suggestionId)
	if not deps.Security.allow(player, "RefereeCall", 1, 3) then
		return
	end
	if player ~= referee or not hasReferee() then
		return -- seul l'arbitre désigné peut siffler
	end
	if not FoulDefinitions.isValidFoul(foulType) or not FoulDefinitions.isValidCard(card) then
		deps.Security.flag(player, "RefereeCall: faute ou carton invalide")
		return
	end
	if typeof(offenderUserId) ~= "number" or (suggestionId ~= nil and typeof(suggestionId) ~= "number") then
		deps.Security.flag(player, "RefereeCall: paramètres invalides")
		return
	end
	if not inPlay() or pending then
		return
	end
	local offender = Players:GetPlayerByUserId(offenderUserId)
	if not offender or not deps.TeamManager.getTeamKey(offender) then
		return
	end

	local foul
	local suggestion = suggestionId and suggestions[suggestionId]
	if
		suggestion
		and os.clock() - suggestion.time <= Config.Fouls.SuggestionLifetime
		and suggestion.foul.offender == offender
	then
		foul = suggestion.foul
		foul.type = foulType
		suggestions[suggestionId] = nil
	else
		local root = rootOf(offender)
		local ball = deps.BallManager.getBall()
		local position = (foulType == "Handball" and ball) and ball.Position or (root and root.Position)
		if not position then
			return
		end
		foul = { type = foulType, offender = offender, position = position }
	end
	decide(foul, card, true)
end

local function onBecomeReferee(player)
	if not deps.Security.allow(player, "BecomeReferee", 0.5, 2) then
		return
	end
	if not refereeModeActive or hasReferee() then
		return
	end
	-- Le rôle "Referee" posé par MenuManager déclenche setReferee (signal d'attribut ci-dessous)
	deps.onBecomeReferee(player)
end

---------------------------------------------------------------- Cycle du match

-- Appelé à chaque changement de mode
function RefereeManager.setMode(mode)
	policy = mode.fouls or "Off"
	offsideEnabled = mode.offside == true
	refereeModeActive = mode.referee == true
	if not refereeModeActive and referee then
		local old = referee
		referee = nil
		if old.Parent then
			old:SetAttribute("Role", "Field")
			applyGroup(old)
		end
	end
	pending = nil
	publishReferee()
end

function RefereeManager.beginMatch()
	records = {}
	pending = nil
	offsideWatch = nil
	table.clear(suggestions)
	for _, player in Players:GetPlayers() do
		player:SetAttribute("Yellows", 0)
	end
end

-- Fin du match : expulsés réintégrés, XP de l'arbitre
function RefereeManager.endMatch(valid)
	for _, player in Players:GetPlayers() do
		player:SetAttribute("SentOff", nil)
		player:SetAttribute("Yellows", 0)
	end
	if hasReferee() and valid then
		deps.PlayerStats.grantXP(referee, Config.Fouls.RefereeXP)
	end
	records = {}
	pending = nil
	offsideWatch = nil
end

function RefereeManager.cancelPending()
	pending = nil
end

function RefereeManager.getReferee()
	return hasReferee() and referee or nil
end

function RefereeManager.init(dependencies)
	deps = dependencies
	matchState = ReplicatedStorage:WaitForChild("MatchState")

	deps.Remotes.RefereeCall.OnServerEvent:Connect(onRefereeCall)
	deps.Remotes.BecomeReferee.OnServerEvent:Connect(onBecomeReferee)
	deps.BallManager.setHandballReporter(reportHandball)
	deps.BallManager.onKicked(onKicked)
	deps.BallManager.onTouched(onTouched)

	local function onPlayer(player)
		player.CharacterAdded:Connect(function(character)
			applyGroup(player)
			-- Pièces ajoutées plus tard (colliders du ragdoll, tenue...)
			character.DescendantAdded:Connect(function(descendant)
				if descendant:IsA("BasePart") then
					descendant.CollisionGroup = groupFor(player)
				end
			end)
		end)
		-- Arbitre imposé par le matchmaking (TeamManager pose le rôle)
		player:GetAttributeChangedSignal("Role"):Connect(function()
			local role = player:GetAttribute("Role")
			if role == "Referee" and refereeModeActive and referee ~= player then
				setReferee(player)
			elseif role ~= "Referee" and referee == player then
				-- L'arbitre a quitté son rôle (retour au menu) : arbitrage automatique
				referee = nil
				publishReferee()
				deps.Remotes.MatchNotify:FireAllClients("RefereeLeft", {})
			end
			applyGroup(player)
		end)
		if player.Character then
			applyGroup(player)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		records[player] = nil
		lastHandball[player] = nil
		if player == referee then
			referee = nil
			publishReferee()
			deps.Remotes.MatchNotify:FireAllClients("RefereeLeft", {})
		end
	end)

	-- Suggestions périmées
	task.spawn(function()
		while true do
			task.wait(5)
			for id, suggestion in suggestions do
				if os.clock() - suggestion.time > Config.Fouls.SuggestionLifetime then
					suggestions[id] = nil
				end
			end
		end
	end)

	publishReferee()
	if RunService:IsStudio() then
		print("[URF] Arbitrage prêt (5 fautes, gardiens, mode Arbitre)")
	end
end

return RefereeManager
