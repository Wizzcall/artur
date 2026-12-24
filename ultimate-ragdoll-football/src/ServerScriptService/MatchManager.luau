--[[
	MatchManager (ModuleScript) — ServerScriptService/MatchManager
	Fait tourner le mode du serveur (ModeManager), 100 % côté serveur.

	Règles "Standard" (Match rapide, 1v1, 2v2, 4v4, 5v5, Classé, Pro League) :
	  Waiting → Kickoff → Playing → (Goal → Kickoff → Playing)* → [Overtime] → [Penalty] → FullTime
	  - Avant le premier coup d'envoi : scène d'entrée des joueurs (état Intro) ; à la fin : les vainqueurs
	  - Prolongation "but en or" si égalité (modes classés)
	  - Tirs au but si encore égalité (Pro League)
	  - Forfait si une équipe imposée reste vide (serveurs de matchmaking)
	Règles "Penalty" : séance de tirs au but complète (PenaltyRules).
	Règles "Free" (Entraînement, Free Play) : terrain libre, sans chrono ni statistiques.

	Sur un serveur réservé, les joueurs retournent au lobby après le match.
	Dans Studio, un changement de mode demandé depuis le menu JOUER est appliqué immédiatement.

	État publié dans ReplicatedStorage.MatchState (attributs) :
	  State, TimeLeft, ScoreHome, ScoreAway, Message, KickoffTeam, ModeId, ModeName,
	  PenaltyHome, PenaltyAway, IsReserved
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Modules.Config)
local FoulDefinitions = require(ReplicatedStorage.Modules.FoulDefinitions)
local SceneDefinitions = require(ReplicatedStorage.Modules.SceneDefinitions)
local SoundKit = require(ReplicatedStorage.Modules.SoundKit)

local MatchManager = {}

local deps -- { Remotes, BallManager, TeamManager, MovementManager, PlayerStats, RagdollManager,
-- RankingManager, ModeManager, PenaltyRules, FieldBuilder, StadiumManager, MatchmakingManager,
-- RefereeManager, GoalkeeperManager, SceneManager, ActionManager, Field }
local field
local stateFolder
local score = { Home = 0, Away = 0 }
local timeLeft = 0

local beginCallbacks, endCallbacks, abortCallbacks = {}, {}, {}

-- Positions de coup d'envoi : X = fraction de la demi-longueur vers son propre but,
-- Y = fraction de la demi-largeur. Le premier slot est le tireur du coup d'envoi.
local KICKOFF_SLOTS = {
	Vector2.new(0.04, 0),
	Vector2.new(0.3, -0.35),
	Vector2.new(0.3, 0.35),
	Vector2.new(0.55, 0),
	Vector2.new(0.92, 0),
	Vector2.new(0.55, -0.62),
	Vector2.new(0.55, 0.62),
	Vector2.new(0.3, 0),
	Vector2.new(0.75, -0.3),
	Vector2.new(0.75, 0.3),
}

---------------------------------------------------------------- Outils

local function setAttr(name, value)
	if stateFolder:GetAttribute(name) ~= value then
		stateFolder:SetAttribute(name, value)
	end
end

local function notify(eventName, payload)
	deps.Remotes.MatchNotify:FireAllClients(eventName, payload or {})
end

-- Sifflets de l'arbitre : Short (coup d'envoi), Foul, Goal, End (trois coups)
local function whistle(kind)
	SoundKit.play("Whistle" .. kind)
	setAttr("Whistle", (stateFolder:GetAttribute("Whistle") or 0) + 1) -- geste de l'arbitre
end

local function currentMode()
	return deps.ModeManager.get()
end

local function switchRequested()
	return deps.ModeManager.hasPendingSwitch()
end

local function enoughPlayers()
	return deps.TeamManager.getActiveCount() >= deps.ModeManager.getMinPlayers()
end

local function teamCount(teamKey)
	return #deps.TeamManager.getSquad(teamKey)
end

local function findGoalZone()
	local ball = deps.BallManager.getBall()
	if not ball then
		return nil
	end
	for _, zone in field.GoalZones do
		if zone.Part.Parent then
			local rel = zone.Part.CFrame:PointToObjectSpace(ball.Position)
			local half = zone.Part.Size / 2
			if math.abs(rel.X) <= half.X and math.abs(rel.Y) <= half.Y and math.abs(rel.Z) <= half.Z then
				return zone
			end
		end
	end
	return nil
end

local function placePlayers(kickingTeam)
	local f = Config.Field
	local center = f.Center
	local halfL, halfW = f.Length / 2, f.Width / 2

	for _, teamKey in { "Home", "Away" } do
		local attackDir = Config.Teams[teamKey].AttackDirection
		local index = 0
		for _, player in deps.TeamManager.getSquad(teamKey) do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and deps.GoalkeeperManager.isKeeper(player) then
				-- Le gardien commence dans son but
				local position = Vector3.new(center.X - attackDir * (halfL - 3), center.Y + 3.5, center.Z)
				character:PivotTo(CFrame.lookAt(position, position + Vector3.new(attackDir, 0, 0)))
				root.AssemblyLinearVelocity = Vector3.zero
			elseif root then
				index += 1
				local slot = KICKOFF_SLOTS[((index - 1) % #KICKOFF_SLOTS) + 1]
				local fracX = slot.X
				if index == 1 and teamKey ~= kickingTeam then
					-- L'équipe qui n'engage pas reste hors du rond central
					fracX = (f.CenterCircleRadius + 4) / halfL
				end
				local extraRow = math.floor((index - 1) / #KICKOFF_SLOTS) * 0.08
				local position = Vector3.new(
					center.X - attackDir * (fracX + extraRow) * halfL,
					center.Y + 3.5,
					center.Z + slot.Y * halfW
				)
				character:PivotTo(CFrame.lookAt(position, position + Vector3.new(attackDir, 0, 0)))
				root.AssemblyLinearVelocity = Vector3.zero
				root.AssemblyAngularVelocity = Vector3.zero
			end
		end
	end

	-- L'arbitre (mode Arbitre) sur la ligne médiane, au bord du terrain
	local referee = deps.RefereeManager.getReferee()
	local refereeRoot = referee and referee.Character and referee.Character:FindFirstChild("HumanoidRootPart")
	if refereeRoot then
		local position = Vector3.new(center.X, center.Y + 3.5, center.Z - halfW + 4)
		referee.Character:PivotTo(CFrame.lookAt(position, center + Vector3.new(0, 3.5, 0)))
	end
end

local function playersByTeam()
	return { Home = deps.TeamManager.getPlayers("Home"), Away = deps.TeamManager.getPlayers("Away") }
end

---------------------------------------------------------------- Changement de mode

local function applyMode(mode)
	deps.RagdollManager.recoverAll()
	deps.MovementManager.setFrozen(false)
	field = deps.StadiumManager.setup(mode)
	deps.RefereeManager.setMode(mode)
	deps.BallManager.setField(field)
	deps.BallManager.reset()
	deps.BallManager.setFrozen(false)
	deps.BallManager.setKicksEnabled(true)
	deps.BallManager.setKickWhitelist(nil)
	deps.BallManager.setDribbleEnabled(true)

	local fixed = deps.ModeManager.getFixedTeams()
	if fixed then
		deps.TeamManager.setFixedTeams(fixed)
	else
		deps.TeamManager.setSolo(mode.solo == true)
		if not mode.solo then
			deps.TeamManager.shuffle()
		end
	end

	score.Home, score.Away = 0, 0
	setAttr("ScoreHome", 0)
	setAttr("ScoreAway", 0)
	setAttr("PenaltyHome", 0)
	setAttr("PenaltyAway", 0)
	setAttr("TimeLeft", mode.duration or 0)
	setAttr("Message", "")
	deps.ModeManager.publish()

	-- Tout le monde est replacé sur le nouveau terrain
	for _, player in Players:GetPlayers() do
		if player.Character then
			task.spawn(function()
				player:LoadCharacter()
			end)
		end
	end
end

-- Nouveau stade / météo sans changer de mode (rotation entre deux matchs, test Studio)
local function rebuildArena(mode, announce)
	deps.RagdollManager.recoverAll()
	field = deps.StadiumManager.setup(mode)
	deps.BallManager.setField(field)
	deps.BallManager.reset()
	deps.BallManager.setFrozen(false)
	if announce then
		notify("StadiumChanged", {
			stadium = stateFolder:GetAttribute("StadiumName"),
			weather = stateFolder:GetAttribute("WeatherName"),
		})
	end
end

local function applyPendingSwitch()
	local mode = deps.ModeManager.consumePendingSwitch()
	if mode then
		deps.PlayerStats.abortMatch()
		deps.RankingManager.cancelMatch()
		applyMode(mode)
		notify("ModeChanged", { modeId = mode.id, name = mode.name })
	end
end

---------------------------------------------------------------- Phases communes

-- Renvoie "Ready", "Switch" ou "Cancel" (serveur réservé dont les joueurs ne sont jamais arrivés)
local function waitForPlayers()
	setAttr("State", "Waiting")
	deps.MovementManager.setFrozen(false)
	deps.BallManager.setFrozen(false)
	deps.BallManager.setKicksEnabled(true)

	local expected = deps.ModeManager.getExpectedPlayerCount()
	local waitStart = os.clock()
	while true do
		if switchRequested() then
			return "Switch"
		end
		local count = deps.TeamManager.getActiveCount()
		local ready
		if expected > 0 then
			local waited = os.clock() - waitStart
			local bothTeams = teamCount("Home") >= 1
				and (teamCount("Away") >= 1 or currentMode().solo or currentMode().bots)
			ready = count >= expected or (waited > Config.Matchmaking.PlayersExpectedTimeout and bothTeams)
			if not ready and waited > Config.Matchmaking.PlayersExpectedTimeout * 2 then
				return "Cancel"
			end
			setAttr("Message", string.format("Arrivée des joueurs (%d/%d)", count, expected))
		else
			ready = enoughPlayers()
			setAttr("Message", string.format("En attente de joueurs (%d/%d)", count, deps.ModeManager.getMinPlayers()))
		end
		if ready then
			break
		end
		-- Échauffement : un but ne compte pas, le ballon revient au centre
		if findGoalZone() then
			task.wait(1.5)
			deps.BallManager.reset()
			deps.BallManager.setFrozen(false)
		end
		task.wait(0.25)
	end

	-- Laisse jusqu'à 5 s aux personnages pour apparaître
	setAttr("Message", "Préparation du match...")
	local deadline = os.clock() + 5
	while os.clock() < deadline do
		local allReady = true
		for _, teamKey in { "Home", "Away" } do
			for _, player in deps.TeamManager.getSquad(teamKey) do
				local character = player.Character
				if not (character and character:FindFirstChild("HumanoidRootPart")) then
					allReady = false
				end
			end
		end
		if allReady then
			break
		end
		task.wait(0.2)
	end
	setAttr("Message", "")
	return "Ready"
end

local function doKickoff(kickingTeam)
	setAttr("State", "Kickoff")
	setAttr("KickoffTeam", kickingTeam)
	deps.BallManager.setKicksEnabled(false)
	deps.BallManager.reset()
	-- Un corps en ragdoll ne peut pas être téléporté proprement : tout le monde se relève
	deps.RagdollManager.recoverAll()
	deps.MovementManager.setFrozen(true)
	deps.GoalkeeperManager.clearHold()
	deps.GoalkeeperManager.ensureKeepers(currentMode())
	placePlayers(kickingTeam)
	deps.PlayerStats.markParticipants()
	for _, teamKey in { "Home", "Away" } do
		for _, player in deps.TeamManager.getPlayers(teamKey) do
			deps.RankingManager.addLatePlayer(player, teamKey)
		end
	end

	for i = Config.Match.KickoffCountdown, 1, -1 do
		setAttr("Message", tostring(i))
		task.wait(1)
	end

	setAttr("Message", "GO !")
	whistle("Short")
	deps.MovementManager.setFrozen(false)
	deps.BallManager.setFrozen(false)
	deps.BallManager.setKicksEnabled(true)
	task.delay(0.8, function()
		if stateFolder:GetAttribute("Message") == "GO !" then
			setAttr("Message", "")
		end
	end)
end

--[[
	Joue jusqu'à un arrêt de jeu. stateName = "Playing" | "Overtime"
	Renvoie : "Goal", zone | "Time" | "Abort" | "Forfeit", gagnant | "Switch"
]]
local function playUntilStoppage(stateName)
	setAttr("State", stateName)
	local fixed = deps.TeamManager.isFixed()
	local emptySince = nil
	while timeLeft > 0 do
		local dt = RunService.Heartbeat:Wait()
		timeLeft -= dt
		setAttr("TimeLeft", math.max(0, math.ceil(timeLeft)))

		if switchRequested() then
			return "Switch"
		end
		local zone = findGoalZone()
		if zone then
			return "Goal", zone
		end
		if deps.RefereeManager.hasPending() then
			return "Foul", deps.RefereeManager.takePending()
		end

		local home, away = teamCount("Home"), teamCount("Away")
		if (home == 0 and away == 0) or deps.TeamManager.getActiveCount() == 0 then
			return "Abort"
		elseif fixed then
			-- Équipes imposées : une équipe vide trop longtemps perd par forfait
			if home == 0 or away == 0 then
				emptySince = emptySince or os.clock()
				if os.clock() - emptySince >= Config.Match.ForfeitDelay then
					return "Forfeit", home == 0 and "Away" or "Home"
				end
			else
				emptySince = nil
			end
		elseif not enoughPlayers() then
			return "Abort"
		end
	end
	return "Time"
end

local function handleGoal(zone, pause)
	local scoringTeam = zone.ScoringTeam
	score[scoringTeam] += 1
	setAttr("ScoreHome", score.Home)
	setAttr("ScoreAway", score.Away)
	setAttr("State", "Goal")
	deps.BallManager.setKicksEnabled(false)

	local last, previous = deps.BallManager.getTouches()
	local scorer, assist, ownGoal = nil, nil, false
	local how = last and last.kind or nil
	if last and last.player then
		scorer = last.player
		if last.teamKey ~= scoringTeam then
			ownGoal = true
		elseif
			previous
			and previous.player
			and previous.player ~= last.player
			and previous.teamKey == scoringTeam
			and os.clock() - previous.time <= Config.Match.AssistWindow
		then
			assist = previous.player
		end
	end

	if scorer and not ownGoal then
		deps.PlayerStats.increment(scorer, "Buts")
	elseif scorer and ownGoal then
		deps.PlayerStats.increment(scorer, "CSC")
	end
	if assist then
		deps.PlayerStats.increment(assist, "Passes D.")
	end

	zone.Confetti:Emit(160)
	whistle("Goal")
	SoundKit.play("Goal")
	notify("Goal", {
		team = scoringTeam,
		scorer = scorer and scorer.DisplayName or nil,
		scorerId = scorer and scorer.UserId or nil,
		assist = assist and assist.DisplayName or nil,
		ownGoal = ownGoal,
		how = how, -- "Header", "Volley", "Shot", "Tackle", "Dribble"...
		scoreHome = score.Home,
		scoreAway = score.Away,
	})

	task.wait(pause or Config.Match.GoalCelebration)
end

local function penaltyContext()
	return {
		setAttr = setAttr,
		notify = notify,
		findGoalZone = findGoalZone,
		shouldStop = function()
			return switchRequested() or deps.TeamManager.getActiveCount() == 0
		end,
	}
end

-- Aligne un camp : le premier devant, les autres deux par deux derrière lui. forward : vers où ils regardent
local function lineUp(squad, front, forward, pose)
	local side = Vector3.new(-forward.Z, 0, forward.X)
	for index, player in squad do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			local position = front
			if index > 1 then
				local row = math.floor(index / 2)
				position += side * (index % 2 == 0 and 1 or -1) * (1.8 + row * 1.6) - forward * (1.6 + row * 2.6)
			end
			character:PivotTo(CFrame.lookAt(position, position + forward))
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
		end
		deps.ActionManager.pose(player, pose)
	end
end

-- Le capitaine d'une scène : un vrai joueur de champ si possible, sinon le premier de l'équipe
local function withCaptainFirst(teamKey)
	local squad = table.clone(deps.TeamManager.getSquad(teamKey))
	local best, bestRank = 1, 0
	for index, player in squad do
		local rank = (deps.TeamManager.isBot(player) and 0 or 2) + (deps.GoalkeeperManager.isKeeper(player) and 0 or 1)
		if rank > bestRank then
			best, bestRank = index, rank
		end
	end
	if squad[best] then
		table.insert(squad, 1, table.remove(squad, best))
	end
	-- Le gardien ferme le groupe
	for index = 2, #squad - 1 do
		if deps.GoalkeeperManager.isKeeper(squad[index]) then
			table.insert(squad, table.remove(squad, index))
			break
		end
	end
	return squad
end

-- Tout le monde est immobile pendant une scène placée par le serveur
local function stage(callback)
	deps.BallManager.setKicksEnabled(false)
	deps.BallManager.reset()
	deps.RagdollManager.recoverAll()
	deps.MovementManager.setFrozen(true)
	deps.BotManager.setPaused(true)
	callback()
	deps.BotManager.setPaused(false)
end

-- Tunnel, stade, duel des capitaines. Le coup d'envoi (ou l'action de carrière) replace ensuite chacun
local function playIntro(mode)
	deps.GoalkeeperManager.clearHold()
	deps.GoalkeeperManager.ensureKeepers(mode)
	local home, away = withCaptainFirst("Home"), withCaptainFirst("Away")
	if not home[1] or not away[1] then
		return
	end
	setAttr("State", "Intro")
	stage(function()
		local center = Config.Field.Center + Vector3.new(0, 3.05, 0)
		for teamKey, squad in { Home = home, Away = away } do
			local forward = Vector3.new(Config.Teams[teamKey].AttackDirection, 0, 0)
			lineUp(squad, center - forward * SceneDefinitions.DuelGap, forward, "Duel")
		end
		deps.SceneManager.play("Intro", {
			homeId = home[1].UserId,
			awayId = away[1].UserId,
			homeName = home[1].DisplayName,
			awayName = away[1].DisplayName,
			stadium = stateFolder:GetAttribute("StadiumName"),
		}, function()
			return switchRequested() or deps.TeamManager.getActiveCount() == 0
		end)
	end)
end

local function playWinners(winner)
	local squad = withCaptainFirst(winner)
	if squad[1] then
		stage(function()
			lineUp(squad, Config.Field.Center + Vector3.new(0, 3.05, 0), Vector3.new(0, 0, -1), "Victoire")
			-- L'autre équipe regarde, derrière la caméra
			local others = withCaptainFirst(winner == "Home" and "Away" or "Home")
			lineUp(others, Config.Field.Center + Vector3.new(0, 3.05, -32), Vector3.new(0, 0, 1), nil)
			-- Le ballon laisse la place aux vainqueurs
			deps.BallManager.reset(Config.Field.Center + Vector3.new(-40, 1.6, 30))
			deps.SceneManager.play("Winner", { team = winner })
		end)
		deps.MovementManager.setFrozen(false)
	end
end

local function fullTime(mode, winner, extra)
	setAttr("State", "FullTime")
	setAttr("Message", "")
	deps.BallManager.setKicksEnabled(false)
	whistle("End")

	notify("FullTime", {
		winner = winner,
		scoreHome = score.Home,
		scoreAway = score.Away,
		forfeit = extra and extra.forfeit or false,
		penaltyHome = extra and extra.penalties and extra.penalties.Home or nil,
		penaltyAway = extra and extra.penalties and extra.penalties.Away or nil,
		modeName = mode.name,
	})
	-- Notes, XP, victoires/défaites → profils ; puis cote des modes classés
	local reports = deps.PlayerStats.endMatch(score.Home, score.Away, winner, {
		modeId = mode.id,
		countCounters = mode.countsStats,
		xpMultiplier = mode.xpMultiplier,
		note = extra and extra.note or nil,
	})
	deps.RankingManager.endMatch(winner)
	deps.RefereeManager.endMatch(true)
	for _, callback in endCallbacks do
		local info =
			{ score = table.clone(score), winner = winner, reports = reports, note = extra and extra.note or nil }
		task.spawn(callback, mode, info)
	end

	local start = os.clock()
	if winner then
		playWinners(winner)
	end
	task.wait(Config.Match.FullTimeDuration - (os.clock() - start))
	deps.TeamManager.shuffle()
end

local function resetScore(duration)
	score.Home, score.Away = 0, 0
	timeLeft = duration
	setAttr("ScoreHome", 0)
	setAttr("ScoreAway", 0)
	setAttr("PenaltyHome", 0)
	setAttr("PenaltyAway", 0)
	setAttr("TimeLeft", math.ceil(duration))
	deps.MovementManager.refillAll()
end

local function winnerFromScore()
	if score.Home > score.Away then
		return "Home"
	elseif score.Away > score.Home then
		return "Away"
	end
	return nil
end

-- Interruption (changement de mode, plus aucun joueur) : rien n'est compté comme match joué
local function abortCurrentMatch(reason)
	for _, callback in abortCallbacks do
		task.spawn(callback, currentMode(), { score = table.clone(score) })
	end
	deps.PlayerStats.abortMatch()
	deps.RankingManager.cancelMatch()
	deps.RefereeManager.endMatch(false)
	deps.NationManager.clear()
	if reason ~= "Switch" then
		notify("Aborted", {})
	end
end

---------------------------------------------------------------- Règles

---------------------------------------------------------------- Fautes : reprises de jeu

local setPieceToken = 0
local setPieceActive = false

local function placeCharacter(player, position, lookDirection)
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		character:PivotTo(CFrame.lookAt(position, position + lookDirection))
		root.AssemblyLinearVelocity = Vector3.zero
	end
end

local function nearestPlayer(players, position, exclude)
	local best, bestDistance = nil, math.huge
	for _, player in players do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and player ~= exclude then
			local distance = (root.Position - position).Magnitude
			if distance < bestDistance then
				best, bestDistance = player, distance
			end
		end
	end
	return best
end

local function goalKickPosition(teamKey)
	local attackDir = Config.Teams[teamKey].AttackDirection
	local center = Config.Field.Center
	return Vector3.new(center.X - attackDir * (Config.Field.Length / 2 - 8), center.Y, center.Z)
end

-- Coup franc / sortie de but : ballon placé, adversaires à 10 studs, l'équipe "team" joue en premier
local function doSetPiece(kind, team, position)
	setAttr("State", kind)
	deps.BallManager.setKicksEnabled(false)
	deps.RagdollManager.recoverAll()
	deps.GoalkeeperManager.clearHold()
	local f = Config.Field
	local cx, cz = FoulDefinitions.clampToField(position.X, position.Z, deps.GoalkeeperManager.fieldDims())
	local ballPosition = Vector3.new(cx, f.Center.Y + Config.Ball.Diameter / 2 + 0.3, cz)
	deps.BallManager.reset(ballPosition)
	deps.MovementManager.setFrozen(true)

	local attackDir = Config.Teams[team].AttackDirection
	local forward = Vector3.new(attackDir, 0, 0)
	local wall = Config.Fouls.FreeKickWallDistance
	for _, opponent in deps.TeamManager.getSquad(deps.TeamManager.other(team)) do
		local root = opponent.Character and opponent.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local offset = Vector3.new(root.Position.X - cx, 0, root.Position.Z - cz)
			if offset.Magnitude < wall then
				local direction = offset.Magnitude > 0.1 and offset.Unit or forward
				local target = Vector3.new(cx, f.Center.Y + 3.5, cz) + direction * (wall + 0.5)
				placeCharacter(opponent, target, -direction)
			end
		end
	end
	local players = deps.TeamManager.getSquad(team)
	local taker = (kind == "GoalKick" and deps.GoalkeeperManager.getKeeper(team))
		or nearestPlayer(players, ballPosition, nil)
	if taker then
		placeCharacter(taker, Vector3.new(cx, f.Center.Y + 3.5, cz) - forward * 4, forward)
	end

	setAttr("Message", kind == "GoalKick" and "SORTIE DE BUT" or "COUP FRANC")
	task.wait(Config.Fouls.SetPieceCountdown)
	setAttr("Message", "")

	-- Seule l'équipe qui bénéficie de la reprise peut toucher le ballon en premier
	local whitelist = {}
	for _, player in players do
		whitelist[player] = true
	end
	setPieceToken += 1
	local token = setPieceToken
	setPieceActive = true
	deps.BallManager.setKickWhitelist(whitelist)
	deps.MovementManager.setFrozen(false)
	deps.BallManager.setFrozen(false)
	deps.BallManager.setKicksEnabled(true)
	task.delay(Config.Fouls.FreeKickWhitelistTime, function()
		if token == setPieceToken and setPieceActive then
			setPieceActive = false
			deps.BallManager.setKickWhitelist(nil)
		end
	end)
end

-- Penalty sifflé pendant le match. Renvoie "Goal", zone | "Resume" | "Abort" | "Switch"
local function takeFoulPenalty(decision, goldenGoal)
	setAttr("State", "PenaltyKick")
	local team = decision.team
	local defending = deps.TeamManager.other(team)
	local victim = decision.victim
	local shooter = (victim and victim.Parent and deps.TeamManager.getTeamKey(victim) == team) and victim
		or nearestPlayer(deps.TeamManager.getSquad(team), decision.position, nil)
	if not shooter then
		doSetPiece("GoalKick", defending, goalKickPosition(defending))
		return "Resume"
	end
	local keeper = deps.GoalkeeperManager.getKeeper(defending) or deps.TeamManager.getSquad(defending)[1]
	local decisive = goldenGoal or timeLeft <= SceneDefinitions.DecisiveSeconds
	local result, scoredZone =
		deps.PenaltyRules.takeSingleKick(penaltyContext(), team, shooter, keeper, "PENALTY", decisive)
	if result == "Abort" then
		return switchRequested() and "Switch" or "Abort"
	end
	if scoredZone then
		return "Goal", scoredZone
	end
	doSetPiece("GoalKick", defending, goalKickPosition(defending))
	return "Resume"
end

-- Exécute la décision de l'arbitre. Renvoie "Goal", zone | "Resume" | "Abort" | "Switch"
local function handleFoul(decision, goldenGoal)
	setAttr("State", "Foul")
	deps.BallManager.setKicksEnabled(false)
	deps.GoalkeeperManager.clearHold()
	whistle("Foul")
	task.wait(2.2) -- le temps de lire la décision (bannière)
	if switchRequested() then
		return "Switch"
	end
	if decision.kind == "Penalty" then
		return takeFoulPenalty(decision, goldenGoal)
	end
	doSetPiece("FreeKick", decision.team, decision.position)
	return "Resume"
end

--[[
	Joue une période (temps réglementaire ou prolongation "but en or"), fautes comprises.
	Renvoie "Time" | "GoldenGoal" | "Switch" | "Abort" | "Forfeit", gagnant
]]
local function playPeriod(stateName, kickingTeam, goldenGoal)
	local needKickoff = true
	while timeLeft > 0 do
		if needKickoff then
			doKickoff(kickingTeam)
		end
		needKickoff = true
		local result, extra = playUntilStoppage(stateName)
		if result == "Goal" then
			handleGoal(extra)
			kickingTeam = deps.TeamManager.other(extra.ScoringTeam)
			if goldenGoal then
				return "GoldenGoal"
			end
		elseif result == "Foul" then
			local restart, zone = handleFoul(extra, goldenGoal)
			if restart == "Goal" then
				handleGoal(zone)
				kickingTeam = deps.TeamManager.other(zone.ScoringTeam)
				if goldenGoal then
					return "GoldenGoal"
				end
			elseif restart == "Abort" or restart == "Switch" then
				return restart
			else
				needKickoff = false -- le jeu reprend sur coup franc, pas d'engagement
			end
		elseif result == "Time" then
			return "Time"
		else
			return result, extra
		end
	end
	return "Time"
end

local function prepareMatch(mode)
	-- Réglages particuliers (carrière, clubs) ; sinon retour aux valeurs normales
	deps.NationManager.setOverride(nil)
	deps.BotManager.setSkill(0.45, 0.45)
	local setup = {}
	for _, callback in beginCallbacks do
		for key, value in callback(mode) or {} do
			setup[key] = value
		end
	end
	resetScore(setup.duration or mode.duration or 0)
	score.Home, score.Away = setup.scoreHome or 0, setup.scoreAway or 0
	setAttr("ScoreHome", score.Home)
	setAttr("ScoreAway", score.Away)
	return setup
end

-- Renvoie "Finished" | "Switch" | "Aborted"
local function runStandard(mode)
	prepareMatch(mode)
	deps.NationManager.beginMatch(mode)
	notify("MatchStart", { modeId = mode.id, name = mode.name })
	deps.PlayerStats.beginMatch()
	deps.RefereeManager.beginMatch()
	deps.BotManager.beginMatch()
	deps.RankingManager.beginMatch(mode, playersByTeam())

	playIntro(mode)
	local outcome, forfeitWinner = playPeriod("Playing", math.random(2) == 1 and "Home" or "Away", false)

	-- Prolongation : but en or
	if outcome == "Time" and score.Home == score.Away and mode.goldenGoal then
		setAttr("State", "Overtime")
		setAttr("Message", "PROLONGATION — BUT EN OR")
		notify("Overtime", { duration = mode.goldenGoal })
		task.wait(2.5)
		timeLeft = mode.goldenGoal
		local result, extra = playPeriod("Overtime", math.random(2) == 1 and "Home" or "Away", true)
		if result ~= "Time" and result ~= "GoldenGoal" then
			outcome, forfeitWinner = result, extra
		end
	end

	-- Tirs au but (Pro League)
	local penalties, penaltyWinner = nil, nil
	if outcome == "Time" and score.Home == score.Away and mode.shootoutTiebreak then
		setAttr("Message", "TIRS AU BUT")
		task.wait(2)
		local result, winnerOrAbort = deps.PenaltyRules.runShootout(penaltyContext(), 3)
		if result then
			penalties, penaltyWinner = result, winnerOrAbort
		else
			outcome = switchRequested() and "Switch" or "Abort"
		end
	end

	if outcome == "Switch" or outcome == "Abort" then
		abortCurrentMatch(outcome)
		return outcome == "Switch" and "Switch" or "Aborted"
	end

	local winner
	if outcome == "Forfeit" then
		winner = forfeitWinner
	else
		winner = penaltyWinner or winnerFromScore()
	end
	fullTime(mode, winner, { forfeit = outcome == "Forfeit", penalties = penalties })
	return "Finished"
end

local function runPenaltyMode(mode)
	prepareMatch(mode)
	deps.NationManager.beginMatch(mode)
	notify("MatchStart", { modeId = mode.id, name = mode.name })
	deps.PlayerStats.beginMatch()
	deps.PlayerStats.markParticipants()
	deps.RankingManager.beginMatch(mode, playersByTeam())

	playIntro(mode)
	local result, winner = deps.PenaltyRules.runShootout(penaltyContext(), mode.rounds or 5)
	if not result then
		local reason = switchRequested() and "Switch" or "Abort"
		abortCurrentMatch(reason)
		return reason == "Switch" and "Switch" or "Aborted"
	end
	score.Home, score.Away = result.Home, result.Away
	setAttr("ScoreHome", score.Home)
	setAttr("ScoreAway", score.Away)
	fullTime(mode, winner, { penalties = result })
	return "Finished"
end

-- Carrière : suite d'actions décisives
local function runMoments(mode)
	local setup = prepareMatch(mode)
	if not setup.moments then
		task.wait(1) -- aucune carrière à jouer : ne pas relancer la boucle sans pause
		return "Aborted"
	end
	deps.NationManager.beginMatch(mode)
	notify("MatchStart", { modeId = mode.id, name = mode.name })
	deps.PlayerStats.beginMatch()
	deps.RefereeManager.beginMatch()
	deps.BotManager.beginMatch()
	deps.GoalkeeperManager.clearHold()
	deps.GoalkeeperManager.ensureKeepers(mode)

	playIntro(mode)

	local context = penaltyContext()
	context.goal = handleGoal
	context.isPlaying = function()
		return stateFolder:GetAttribute("State") == "Playing"
	end
	context.addScore = function(teamKey)
		score[teamKey] += 1
		setAttr("ScoreHome", score.Home)
		setAttr("ScoreAway", score.Away)
	end
	local result = deps.MomentRules.run(context, setup.moments)
	if not result then
		local reason = switchRequested() and "Switch" or "Abort"
		abortCurrentMatch(reason)
		return reason == "Switch" and "Switch" or "Aborted"
	end
	local winner = winnerFromScore()
	local note = deps.MomentRules.finalNote(result.note, winner)
	fullTime(mode, winner, { note = note })
	return "Finished"
end

-- Entraînement / Free Play : pas de chrono, pas de statistiques, le ballon revient après un but
local function runFreeSession(mode)
	setAttr("State", mode.training and "Training" or "FreePlay")
	setAttr("TimeLeft", 0)
	setAttr("Message", "")
	resetScore(0)
	deps.NationManager.clear()
	deps.MovementManager.setFrozen(false)
	deps.TrainingManager.begin(mode)
	local ballSpot = mode.training and deps.TrainingManager.ballSpot() or nil
	deps.BallManager.reset(ballSpot)
	deps.BallManager.setFrozen(false)
	deps.BallManager.setKicksEnabled(true)

	while true do
		if switchRequested() then
			deps.TrainingManager.finish()
			return "Switch"
		end
		local zone = findGoalZone()
		if zone then
			score[zone.ScoringTeam] += 1
			setAttr("ScoreHome", score.Home)
			setAttr("ScoreAway", score.Away)
			local last = deps.BallManager.getTouches()
			zone.Confetti:Emit(60)
			notify("FreeGoal", {
				team = zone.ScoringTeam,
				scorer = last and last.player and last.player.DisplayName,
				scorerId = last and last.player and last.player.UserId,
			})
			task.wait(1.5)
			deps.BallManager.reset(ballSpot)
			deps.BallManager.setFrozen(false)
		end
		task.wait(0.15)
	end
end

-- Serveur réservé : fin de session, retour de tout le monde sur un serveur public
local function returnToLobbyForever()
	setAttr("State", "FullTime")
	while true do
		setAttr("Message", "Retour au lobby...")
		local players = Players:GetPlayers()
		if #players > 0 and deps.MatchmakingManager then
			deps.MatchmakingManager.returnToLobby(players)
		end
		task.wait(15)
	end
end

local function runForever()
	while true do
		local mode = currentMode()
		local status = waitForPlayers()
		if status == "Switch" then
			applyPendingSwitch()
		elseif status == "Cancel" then
			notify("Aborted", {})
			returnToLobbyForever()
		else
			deps.StadiumManager.applyWanted() -- météo demandée par les joueurs présents
			local result
			if mode.ruleset == "Penalty" then
				result = runPenaltyMode(mode)
			elseif mode.ruleset == "Moments" then
				result = runMoments(mode)
			elseif mode.ruleset == "Free" then
				result = runFreeSession(mode)
			else
				result = runStandard(mode)
			end

			if result == "Switch" then
				applyPendingSwitch()
			elseif deps.ModeManager.isReserved() and not deps.ModeManager.isStudio() then
				setAttr("Message", string.format("Retour au lobby dans %d s", Config.Match.ReturnToLobbyDelay))
				task.wait(Config.Match.ReturnToLobbyDelay)
				returnToLobbyForever()
			elseif result == "Finished" and deps.StadiumManager.canRotate(mode) then
				-- Serveur public : un nouveau stade et une nouvelle météo à chaque match
				rebuildArena(mode, true)
			end
		end
	end
end

---------------------------------------------------------------- API

function MatchManager.init(dependencies)
	deps = dependencies
	field = deps.Field

	stateFolder = ReplicatedStorage:FindFirstChild("MatchState")
	if not stateFolder then
		stateFolder = Instance.new("Folder")
		stateFolder.Name = "MatchState"
		stateFolder.Parent = ReplicatedStorage
	end
	local mode = currentMode()
	setAttr("State", "Waiting")
	setAttr("TimeLeft", mode.duration or 0)
	setAttr("ScoreHome", 0)
	setAttr("ScoreAway", 0)
	setAttr("PenaltyHome", 0)
	setAttr("PenaltyAway", 0)
	setAttr("Message", "")
	setAttr("KickoffTeam", "Home")
	deps.ModeManager.publish()
	deps.StadiumManager.publish()

	-- Studio : changer de stade / météo à la volée (bouton de test du menu JOUER)
	deps.Remotes.DebugEnvironment.OnServerEvent:Connect(function(player, kind)
		if not RunService:IsStudio() or (kind ~= "Stadium" and kind ~= "Weather") then
			return
		end
		local newId = deps.StadiumManager.cycleDebug(kind)
		local forcedStadium, forcedWeather = deps.StadiumManager.getForced()
		rebuildArena(currentMode(), true)
		print(
			string.format(
				"[URF] Studio : %s → %s (stade forcé : %s, météo forcée : %s) par %s",
				kind,
				newId,
				tostring(forcedStadium),
				tostring(forcedWeather),
				player.Name
			)
		)
	end)

	-- Équipes imposées (matchmaking) ou solo (Entraînement)
	local fixed = deps.ModeManager.getFixedTeams()
	if fixed then
		deps.TeamManager.setFixedTeams(fixed)
	elseif mode.solo then
		deps.TeamManager.setSolo(true)
	end

	deps.RefereeManager.setMode(mode)

	-- Première frappe d'un coup franc : tout le monde peut de nouveau jouer le ballon
	deps.BallManager.onKicked(function()
		if setPieceActive then
			setPieceActive = false
			deps.BallManager.setKickWhitelist(nil)
		end
	end)

	-- Passe réussie : le ballon passé arrive à un coéquipier avant tout autre joueur
	local openPass = nil
	deps.BallManager.onKicked(function(player, _touchKind, _power, requestedKind)
		openPass = requestedKind == "Pass"
				and { player = player, team = deps.TeamManager.getTeamKey(player), time = os.clock() }
			or nil
	end)
	deps.BallManager.onTouched(function(player)
		local pass = openPass
		openPass = nil
		local state = stateFolder:GetAttribute("State")
		if
			pass
			and pass.player ~= player
			and pass.team == deps.TeamManager.getTeamKey(player)
			and os.clock() - pass.time <= Config.Match.PassWindow
			and (state == "Playing" or state == "Overtime")
		then
			deps.PlayerStats.increment(pass.player, "Passes")
		end
	end)

	-- Reprise jouée balle au pied : l'adversaire peut défendre une seconde plus tard
	deps.BallManager.onTouched(function(_player, kind)
		if setPieceActive and kind == "Dribble" then
			local token = setPieceToken
			task.delay(1, function()
				if setPieceActive and token == setPieceToken then
					setPieceActive = false
					deps.BallManager.setKickWhitelist(nil)
				end
			end)
		end
	end)

	-- Tirs : toute frappe volontaire (sauf passe) pendant le jeu
	deps.BallManager.onKicked(function(player, _touchKind, power, requestedKind)
		if requestedKind == "Shot" and typeof(power) == "number" and power >= 0.7 then
			player:SetAttribute("PowerShots", (player:GetAttribute("PowerShots") or 0) + 1) -- effet Tempête
		end
		local state = stateFolder:GetAttribute("State")
		if requestedKind == "Shot" and (state == "Playing" or state == "Overtime") then
			deps.PlayerStats.increment(player, "Tirs")
		end
	end)

	task.spawn(runForever)
end

-- callback(mode) avant chaque match : peut renvoyer { duration, scoreHome, scoreAway, moments } et attendre
function MatchManager.onMatchBegin(callback)
	table.insert(beginCallbacks, callback)
end

-- callback(mode, { score, winner, reports, note }) à la fin normale d'un match
function MatchManager.onMatchEnd(callback)
	table.insert(endCallbacks, callback)
end

-- callback(mode, { score }) quand un match est interrompu
function MatchManager.onMatchAbort(callback)
	table.insert(abortCallbacks, callback)
end

-- Pour les modules qui ont besoin du terrain courant
function MatchManager.getField()
	return field
end

return MatchManager
