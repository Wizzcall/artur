--[[
	PenaltyRules (ModuleScript) — ServerScriptService/PenaltyRules
	Séance de tirs au but, utilisée par :
	  - le mode "Tirs au but" (Penalty)
	  - la Pro League, pour départager après la prolongation

	Déroulement d'un tir (tout est arbitré par le serveur) :
	  1. Ballon sur le point de penalty, tireur derrière, gardien sur sa ligne, les autres à la ligne médiane.
	  2. Compte à rebours ; seul le tireur peut frapper (une seule frappe), le gardien ne peut pas
	     avancer (vitesse 0) mais peut sauter et plonger (Q).
	  3. 8 secondes pour tirer, puis 4 secondes max pour que le ballon entre : BUT, ARRÊT ou RATÉ.
	Séance : N tirs par équipe (arrêt anticipé si l'écart est irrattrapable), puis mort subite.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Modules.Config)
local SceneDefinitions = require(ReplicatedStorage.Modules.SceneDefinitions)

local PenaltyRules = {}

local SHOT_CLOCK = 8
local RESOLVE_TIME = 4
local MAX_SUDDEN_DEATH = 10

local deps -- { BallManager, MovementManager, RagdollManager, TeamManager, GoalkeeperManager, SceneManager }
local currentShooter = nil
local currentKeeper = nil
local kickedBy = nil

function PenaltyRules.init(dependencies)
	deps = dependencies
	deps.BallManager.onKicked(function(player)
		if currentShooter and player == currentShooter then
			kickedBy = player
			-- Une seule frappe autorisée
			deps.BallManager.setKickWhitelist({})
		end
	end)
end

local function placeCharacter(player, position, lookDirection)
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		character:PivotTo(CFrame.lookAt(position, position + lookDirection))
		root.AssemblyLinearVelocity = Vector3.zero
	end
end

local function allPlayers()
	local list = {}
	for _, teamKey in { "Home", "Away" } do
		for _, player in deps.TeamManager.getSquad(teamKey) do
			table.insert(list, player)
		end
	end
	return list
end

--[[
	Un tir. ctx = { setAttr, notify, findGoalZone, shouldStop }
	decisive : ce tir peut finir le match → scène du dernier tir, puis ralenti
	Renvoie "Goal" | "Save" | "Miss" | "Abort", et la zone du but marqué
]]
local function takeKick(ctx, shooterTeam, shooter, keeper, label, decisive)
	local f = Config.Field
	local center = f.Center
	local dir = Config.Teams[shooterTeam].AttackDirection
	local goalX = center.X + dir * f.Length / 2
	local spot = Vector3.new(goalX - dir * 24, center.Y + Config.Ball.Diameter / 2 + 0.3, center.Z)
	local forward = Vector3.new(dir, 0, 0)

	-- Mise en place
	deps.BallManager.setKicksEnabled(false)
	deps.RagdollManager.recoverAll()
	deps.BallManager.reset(spot)
	deps.MovementManager.setFrozen(true)

	placeCharacter(shooter, Vector3.new(spot.X - dir * 7, center.Y + 3.5, center.Z), forward)
	placeCharacter(keeper, Vector3.new(goalX - dir * 1.5, center.Y + 3.5, center.Z), -forward)
	local others = 0
	for _, player in allPlayers() do
		if player ~= shooter and player ~= keeper then
			others += 1
			local z = center.Z + (others % 2 == 0 and 1 or -1) * (8 + math.floor(others / 2) * 5)
			placeCharacter(player, Vector3.new(center.X, center.Y + 3.5, z), forward)
		end
	end

	ctx.notify("PenaltySetup", {
		shooter = shooter.DisplayName,
		keeper = keeper and keeper.DisplayName or nil,
		team = shooterTeam,
		label = label,
	})
	-- La caméra montre le tireur et le gardien pendant que tout le monde est en place
	local people =
		{ shooterId = shooter.UserId, keeperId = keeper and keeper.UserId or nil, team = shooterTeam, label = label }
	deps.SceneManager.play(decisive and "LastShot" or "Penalty", people, ctx.shouldStop)
	if ctx.shouldStop() then
		return "Abort"
	end
	if decisive then
		ctx.notify("SlowShotReady", people)
	end

	-- Seul le tireur bouge ; le gardien peut sauter / plonger mais pas avancer
	deps.MovementManager.setFrozen(false)
	for _, player in allPlayers() do
		if player ~= shooter then
			deps.MovementManager.setLocked(player, true)
		end
	end
	currentShooter, currentKeeper, kickedBy = shooter, keeper, nil
	deps.BallManager.setDribbleEnabled(false)
	deps.BallManager.setKickWhitelist({ [shooter] = true })
	deps.BallManager.setFrozen(false)
	deps.BallManager.setKicksEnabled(true)

	local result, scored = "Miss", nil
	local startClock = os.clock()
	local kickClock = nil
	while true do
		RunService.Heartbeat:Wait()
		if ctx.shouldStop() or not shooter.Parent then
			result = shooter.Parent and "Abort" or "Miss"
			break
		end
		local now = os.clock()
		if not kickedBy then
			local remaining = SHOT_CLOCK - (now - startClock)
			ctx.setAttr("TimeLeft", math.max(0, math.ceil(remaining)))
			if remaining <= 0 then
				result = "Miss"
				break
			end
		else
			kickClock = kickClock or now
			local zone = ctx.findGoalZone()
			if zone then
				result = zone.ScoringTeam == shooterTeam and "Goal" or "Miss"
				scored = result == "Goal" and zone or nil
				break
			end
			local ball = deps.BallManager.getBall()
			local velocity = ball.AssemblyLinearVelocity
			local elapsed = now - kickClock
			local towardGoal = velocity.X * dir
			-- Ballon renvoyé ou arrêté : plus de chance de but
			if elapsed > 0.4 and (towardGoal < -6 or velocity.Magnitude < 2.5) or elapsed > RESOLVE_TIME then
				local last = deps.BallManager.getTouches()
				result = (keeper and last and last.player == keeper) and "Save" or "Miss"
				break
			end
		end
	end

	-- Le ralenti se termine chez les joueurs avant l'annonce du résultat
	if decisive and kickClock and result ~= "Abort" then
		local flight = os.clock() - kickClock
		task.wait(math.min(flight / SceneDefinitions.SlowRate - flight + 0.35, SceneDefinitions.SlowHold))
	end
	if decisive then
		deps.SceneManager.finish()
	end
	if scored then
		scored.Confetti:Emit(90)
	end

	-- Nettoyage
	currentShooter, currentKeeper = nil, nil
	deps.BallManager.setKickWhitelist(nil)
	deps.BallManager.setDribbleEnabled(true)
	deps.BallManager.setKicksEnabled(false)
	for _, player in allPlayers() do
		deps.MovementManager.setLocked(player, false)
	end
	return result, scored
end

-- Tireur et gardien du tir en cours (BotManager joue ceux qui sont à l'ordinateur)
function PenaltyRules.getDuel()
	return currentShooter, currentKeeper, kickedBy ~= nil
end

-- Penalty isolé sifflé pendant le match (faute dans la surface)
function PenaltyRules.takeSingleKick(ctx, shooterTeam, shooter, keeper, label, decisive)
	return takeKick(ctx, shooterTeam, shooter, keeper, label, decisive)
end

--[[
	Séance complète.
	ctx = { setAttr, notify, findGoalZone, shouldStop }
	Renvoie (score { Home, Away }, winner | nil) ou (nil, "Abort")
]]
function PenaltyRules.runShootout(ctx, rounds)
	local score = { Home = 0, Away = 0 }
	local taken = { Home = 0, Away = 0 }
	local shooterIndex = { Home = 0, Away = 0 }
	local keeperIndex = { Home = 0, Away = 0 }
	local order = math.random(2) == 1 and { "Home", "Away" } or { "Away", "Home" }

	ctx.setAttr("PenaltyHome", 0)
	ctx.setAttr("PenaltyAway", 0)
	ctx.setAttr("State", "Penalty")

	local function nextFrom(list, indexTable, teamKey)
		if #list == 0 then
			return nil
		end
		indexTable[teamKey] = (indexTable[teamKey] % #list) + 1
		return list[indexTable[teamKey]]
	end

	local function shoot(teamKey, round, suddenDeath)
		local defending = teamKey == "Home" and "Away" or "Home"
		local shooter = nextFrom(deps.TeamManager.getSquad(teamKey), shooterIndex, teamKey)
		-- Le gardien désigné garde le but ; sinon les défenseurs se relaient
		local keeper = (deps.GoalkeeperManager and deps.GoalkeeperManager.getKeeper(defending))
			or nextFrom(deps.TeamManager.getSquad(defending), keeperIndex, defending)
		local result
		if not shooter then
			result = "Miss" -- équipe vide : tir perdu
		else
			local label = suddenDeath and "MORT SUBITE" or string.format("TIR %d / %d", round, rounds)
			local decisive = SceneDefinitions.isDecisive(score, taken, teamKey, order[2], rounds, suddenDeath)
			result = takeKick(ctx, teamKey, shooter, keeper, label, decisive)
		end
		if result == "Abort" then
			return false
		end
		taken[teamKey] += 1
		if result == "Goal" then
			score[teamKey] += 1
		end
		ctx.setAttr("PenaltyHome", score.Home)
		ctx.setAttr("PenaltyAway", score.Away)
		ctx.notify("PenaltyResult", {
			result = result,
			team = teamKey,
			shooter = shooter and shooter.DisplayName or nil,
			keeper = keeper and keeper.DisplayName or nil,
			scoreHome = score.Home,
			scoreAway = score.Away,
		})
		task.wait(2)
		return true
	end

	local function decided()
		local homeMax = score.Home + (rounds - taken.Home)
		local awayMax = score.Away + (rounds - taken.Away)
		return homeMax < score.Away or awayMax < score.Home
	end

	for round = 1, rounds do
		for _, teamKey in order do
			if not shoot(teamKey, round, false) then
				return nil, "Abort"
			end
			if decided() then
				break
			end
		end
		if decided() then
			break
		end
	end

	local extra = 0
	while score.Home == score.Away and extra < MAX_SUDDEN_DEATH do
		extra += 1
		for _, teamKey in order do
			if not shoot(teamKey, rounds + extra, true) then
				return nil, "Abort"
			end
		end
	end

	local winner = nil
	if score.Home > score.Away then
		winner = "Home"
	elseif score.Away > score.Home then
		winner = "Away"
	end
	return score, winner
end

return PenaltyRules
