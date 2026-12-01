--[[
	MatchManager (ModuleScript) — ServerScriptService/MatchManager
	Fait tourner le mode du serveur (ModeManager), 100 % côté serveur.

	Règles "Standard" (Match rapide, 1v1, 2v2, 4v4, 5v5, Classé, Pro League) :
	  Waiting → Kickoff → Playing → (Goal → Kickoff → Playing)* → [Overtime] → [Penalty] → FullTime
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

local MatchManager = {}

local deps -- { Remotes, BallManager, TeamManager, MovementManager, PlayerStats, RagdollManager,
-- RankingManager, ModeManager, PenaltyRules, FieldBuilder, MatchmakingManager, Field }
local field
local stateFolder
local score = { Home = 0, Away = 0 }
local timeLeft = 0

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

local function playSound(soundId)
	if soundId == nil or soundId == "" then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = soundId
	sound.SoundGroup = game:GetService("SoundService"):FindFirstChild("URF_SFX")
	sound.Volume = 0.7
	sound.Parent = workspace
	sound:Play()
	sound.Ended:Once(function()
		sound:Destroy()
	end)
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
	return #deps.TeamManager.getPlayers(teamKey)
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
		for index, player in deps.TeamManager.getPlayers(teamKey) do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root then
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
end

local function playersByTeam()
	return { Home = deps.TeamManager.getPlayers("Home"), Away = deps.TeamManager.getPlayers("Away") }
end

---------------------------------------------------------------- Changement de mode

local function applyMode(mode)
	deps.RagdollManager.recoverAll()
	deps.MovementManager.setFrozen(false)
	field = deps.StadiumManager.setup(mode)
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
		deps.TeamManager.setSolo(mode.id == "Training")
		if mode.id ~= "Training" then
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
			local bothTeams = teamCount("Home") >= 1 and (teamCount("Away") >= 1 or currentMode().id == "Training")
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
			for _, player in deps.TeamManager.getPlayers(teamKey) do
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
	playSound(Config.Sounds.Whistle)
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

		local home, away = teamCount("Home"), teamCount("Away")
		if home == 0 and away == 0 then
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

local function handleGoal(zone)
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
	playSound(Config.Sounds.Goal)
	notify("Goal", {
		team = scoringTeam,
		scorer = scorer and scorer.DisplayName or nil,
		assist = assist and assist.DisplayName or nil,
		ownGoal = ownGoal,
		how = how, -- "Header", "Volley", "Shot", "Tackle", "Dribble"...
		scoreHome = score.Home,
		scoreAway = score.Away,
	})

	task.wait(Config.Match.GoalCelebration)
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

local function fullTime(mode, winner, extra)
	setAttr("State", "FullTime")
	setAttr("Message", "")
	deps.BallManager.setKicksEnabled(false)
	playSound(Config.Sounds.Whistle)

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
	deps.PlayerStats.endMatch(score.Home, score.Away, winner, {
		modeId = mode.id,
		countCounters = mode.countsStats,
		xpMultiplier = mode.xpMultiplier,
	})
	deps.RankingManager.endMatch(winner)

	task.wait(Config.Match.FullTimeDuration)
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
	deps.PlayerStats.abortMatch()
	deps.RankingManager.cancelMatch()
	if reason ~= "Switch" then
		notify("Aborted", {})
	end
end

---------------------------------------------------------------- Règles

-- Renvoie "Finished" | "Switch" | "Aborted"
local function runStandard(mode)
	resetScore(mode.duration)
	notify("MatchStart", { modeId = mode.id, name = mode.name })
	deps.PlayerStats.beginMatch()
	deps.RankingManager.beginMatch(mode, playersByTeam())

	local kickingTeam = math.random(2) == 1 and "Home" or "Away"
	local outcome, forfeitWinner = "Time", nil

	while timeLeft > 0 do
		doKickoff(kickingTeam)
		local result, extra = playUntilStoppage("Playing")
		if result == "Goal" then
			handleGoal(extra)
			kickingTeam = deps.TeamManager.other(extra.ScoringTeam)
		elseif result == "Time" then
			break
		else
			outcome, forfeitWinner = result, extra
			break
		end
	end

	-- Prolongation : but en or
	if outcome == "Time" and score.Home == score.Away and mode.goldenGoal then
		setAttr("State", "Overtime")
		setAttr("Message", "PROLONGATION — BUT EN OR")
		notify("Overtime", { duration = mode.goldenGoal })
		task.wait(2.5)
		timeLeft = mode.goldenGoal
		doKickoff(math.random(2) == 1 and "Home" or "Away")
		local result, extra = playUntilStoppage("Overtime")
		if result == "Goal" then
			handleGoal(extra)
		elseif result ~= "Time" then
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
	resetScore(0)
	notify("MatchStart", { modeId = mode.id, name = mode.name })
	deps.PlayerStats.beginMatch()
	deps.PlayerStats.markParticipants()
	deps.RankingManager.beginMatch(mode, playersByTeam())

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

-- Entraînement / Free Play : pas de chrono, pas de statistiques, le ballon revient après un but
local function runFreeSession(mode)
	setAttr("State", mode.id == "Training" and "Training" or "FreePlay")
	setAttr("TimeLeft", 0)
	setAttr("Message", "")
	resetScore(0)
	deps.MovementManager.setFrozen(false)
	deps.BallManager.reset()
	deps.BallManager.setFrozen(false)
	deps.BallManager.setKicksEnabled(true)

	while true do
		if switchRequested() then
			return "Switch"
		end
		local zone = findGoalZone()
		if zone then
			score[zone.ScoringTeam] += 1
			setAttr("ScoreHome", score.Home)
			setAttr("ScoreAway", score.Away)
			local last = deps.BallManager.getTouches()
			zone.Confetti:Emit(60)
			notify("FreeGoal", { team = zone.ScoringTeam, scorer = last and last.player and last.player.DisplayName })
			task.wait(1.5)
			deps.BallManager.reset()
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
			local result
			if mode.ruleset == "Penalty" then
				result = runPenaltyMode(mode)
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
	elseif mode.id == "Training" then
		deps.TeamManager.setSolo(true)
	end

	-- Tirs : toute frappe volontaire (sauf passe) pendant le jeu
	deps.BallManager.onKicked(function(player, _touchKind, _power, requestedKind)
		local state = stateFolder:GetAttribute("State")
		if requestedKind == "Shot" and (state == "Playing" or state == "Overtime") then
			deps.PlayerStats.increment(player, "Tirs")
		end
	end)

	task.spawn(runForever)
end

-- Pour les modules qui ont besoin du terrain courant
function MatchManager.getField()
	return field
end

return MatchManager
