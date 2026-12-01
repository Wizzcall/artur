--[[
	MatchManager (ModuleScript) — ServerScriptService/MatchManager
	Machine à états du match, 100 % côté serveur :

	  Waiting  → échauffement libre tant qu'il manque des joueurs
	  Kickoff  → joueurs replacés et bloqués, compte à rebours 3-2-1
	  Playing  → chrono qui tourne, détection des buts
	  Goal     → célébration, puis coup d'envoi pour l'équipe qui a encaissé
	  FullTime → résultat, mélange des équipes, nouveau match

	L'état est publié dans ReplicatedStorage.MatchState sous forme d'attributs
	(State, TimeLeft, ScoreHome, ScoreAway, Message, KickoffTeam).
	Les clients LISENT ces attributs, ils ne peuvent pas les modifier côté serveur.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Modules.Config)

local MatchManager = {}

local deps -- { Remotes, BallManager, TeamManager, MovementManager, PlayerStats, RagdollManager, Field }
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
	sound.Volume = 0.7
	sound.Parent = workspace
	sound:Play()
	sound.Ended:Once(function()
		sound:Destroy()
	end)
end

local function enoughPlayers()
	return deps.TeamManager.getActiveCount() >= Config.Match.MinPlayers
end

local function findGoalZone()
	local ball = deps.BallManager.getBall()
	if not ball then
		return nil
	end
	for _, zone in deps.Field.GoalZones do
		local rel = zone.Part.CFrame:PointToObjectSpace(ball.Position)
		local half = zone.Part.Size / 2
		if math.abs(rel.X) <= half.X and math.abs(rel.Y) <= half.Y and math.abs(rel.Z) <= half.Z then
			return zone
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

local function waitForPlayers()
	setAttr("State", "Waiting")
	deps.MovementManager.setFrozen(false)
	deps.BallManager.setFrozen(false)
	deps.BallManager.setKicksEnabled(true)

	while not enoughPlayers() do
		setAttr(
			"Message",
			string.format("En attente de joueurs (%d/%d)", deps.TeamManager.getActiveCount(), Config.Match.MinPlayers)
		)
		-- Échauffement : un but ne compte pas, le ballon revient au centre
		if findGoalZone() then
			task.wait(1.5)
			deps.BallManager.reset()
			deps.BallManager.setFrozen(false)
		end
		task.wait(0.25)
	end

	-- Laisse jusqu'à 5 s aux personnages pour apparaître avant le coup d'envoi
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

-- Joue jusqu'à un but, la fin du temps ou un manque de joueurs
local function playUntilStoppage()
	setAttr("State", "Playing")
	while timeLeft > 0 do
		local dt = RunService.Heartbeat:Wait()
		timeLeft -= dt
		setAttr("TimeLeft", math.max(0, math.ceil(timeLeft)))

		local zone = findGoalZone()
		if zone then
			return "Goal", zone
		end
		if not enoughPlayers() then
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

local function fullTime()
	setAttr("State", "FullTime")
	deps.BallManager.setKicksEnabled(false)
	playSound(Config.Sounds.Whistle)

	local winner = nil
	if score.Home > score.Away then
		winner = "Home"
	elseif score.Away > score.Home then
		winner = "Away"
	end
	notify("FullTime", { winner = winner, scoreHome = score.Home, scoreAway = score.Away })
	-- Notes, XP, victoires/défaites → profils sauvegardés
	deps.PlayerStats.endMatch(score.Home, score.Away, winner)

	task.wait(Config.Match.FullTimeDuration)
	deps.TeamManager.shuffle()
end

local function resetMatch()
	score.Home, score.Away = 0, 0
	timeLeft = Config.Match.Duration
	setAttr("ScoreHome", 0)
	setAttr("ScoreAway", 0)
	setAttr("TimeLeft", Config.Match.Duration)
	deps.MovementManager.refillAll()
end

local function runForever()
	while true do
		waitForPlayers()
		resetMatch()
		notify("MatchStart", {})
		deps.PlayerStats.beginMatch()

		local kickingTeam = math.random(2) == 1 and "Home" or "Away"
		local aborted = false
		while timeLeft > 0 do
			doKickoff(kickingTeam)
			local result, zone = playUntilStoppage()
			if result == "Goal" then
				handleGoal(zone)
				kickingTeam = deps.TeamManager.other(zone.ScoringTeam)
			elseif result == "Abort" then
				aborted = true
				break
			end
		end

		if aborted then
			notify("Aborted", {})
			deps.PlayerStats.abortMatch()
		else
			fullTime()
		end
	end
end

function MatchManager.init(dependencies)
	deps = dependencies

	stateFolder = ReplicatedStorage:FindFirstChild("MatchState")
	if not stateFolder then
		stateFolder = Instance.new("Folder")
		stateFolder.Name = "MatchState"
		stateFolder.Parent = ReplicatedStorage
	end
	setAttr("State", "Waiting")
	setAttr("TimeLeft", Config.Match.Duration)
	setAttr("ScoreHome", 0)
	setAttr("ScoreAway", 0)
	setAttr("Message", "")
	setAttr("KickoffTeam", "Home")

	-- Tirs cadrés ou non : toute frappe volontaire (sauf passe) pendant le jeu
	deps.BallManager.onKicked(function(player, _touchKind, _power, requestedKind)
		if requestedKind == "Shot" and stateFolder:GetAttribute("State") == "Playing" then
			deps.PlayerStats.increment(player, "Tirs")
		end
	end)

	task.spawn(runForever)
end

return MatchManager
