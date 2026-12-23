--[[
	MomentRules (ModuleScript) — ServerScriptService/MomentRules
	Joue les ACTIONS DÉCISIVES d'un match de carrière (MomentDefinitions) sur le vrai terrain :
	  mise en place → l'action se joue librement contre les joueurs ordinateur → le serveur juge le résultat
	  → note, score, et parfois un but « pendant que tu ne joues pas » selon le niveau des deux équipes.
	Tout est décidé ici : le client ne fait qu'afficher les messages "Moment" et "MomentResult".
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Modules.Config)
local NationData = require(ReplicatedStorage.Modules.NationData)
local MomentDefinitions = require(ReplicatedStorage.Modules.MomentDefinitions)

local MomentRules = {}

local deps -- { BallManager, MovementManager, RagdollManager, TeamManager, GoalkeeperManager, BotManager,
-- RefereeManager, PlayerStats }
local rng = Random.new()

function MomentRules.init(dependencies)
	deps = dependencies
end

local function world(point, height)
	local c = Config.Field.Center
	return Vector3.new(c.X + point[1], c.Y + height, c.Z + point[2])
end

local function place(player, position, lookAt)
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		local flatTarget = Vector3.new(lookAt.X, position.Y, lookAt.Z)
		if (flatTarget - position).Magnitude < 0.5 then
			flatTarget = position + Vector3.xAxis
		end
		character:PivotTo(CFrame.lookAt(position, flatTarget))
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end
end

local function fieldBots(teamKey)
	local list = {}
	for _, player in deps.TeamManager.getSquad(teamKey) do
		if deps.TeamManager.isBot(player) and not deps.GoalkeeperManager.isKeeper(player) then
			table.insert(list, player)
		end
	end
	return list
end

local function setUp(moment, me)
	deps.BallManager.setKicksEnabled(false)
	deps.GoalkeeperManager.clearHold()
	deps.RagdollManager.recoverAll()
	deps.BallManager.reset(world(moment.ball, Config.Ball.Diameter / 2 + 0.3))
	deps.MovementManager.setFrozen(true)
	local ball = world(moment.ball, 3.5)
	local goal = world({ Config.Field.Length / 2, 0 }, 3.5)
	local mates, foes = fieldBots("Home"), fieldBots("Away")
	place(me, world(moment.me, 3.5), moment.start == "me" and goal or ball)
	for index, bot in mates do
		local spot = moment.mates[index]
		if spot then
			place(bot, world(spot, 3.5), ball)
		end
	end
	for index, bot in foes do
		local spot = moment.foes[index]
		if spot then
			place(bot, world(spot, 3.5), ball)
		end
	end
	for teamKey, side in { Home = -1, Away = 1 } do
		local keeper = deps.GoalkeeperManager.getKeeper(teamKey)
		if keeper and keeper ~= me then
			place(keeper, world({ side * (Config.Field.Length / 2 - 3), 0 }, 3.5), ball)
		end
	end
	return mates, foes
end

-- Attend la fin de l'action. Renvoie un identifiant de MomentDefinitions.Results, la zone de but éventuelle
local function play(ctx, moment, me)
	local start = os.clock()
	local foeSince, homeSince = nil, nil
	local attack = moment.kind == "attack"
	while true do
		RunService.Heartbeat:Wait()
		if ctx.shouldStop() or not me.Parent then
			return "Abort"
		end
		local now = os.clock()
		local left = moment.time - (now - start)
		ctx.setAttr("TimeLeft", math.max(0, math.ceil(left)))
		local zone = ctx.findGoalZone()
		local last, previous = deps.BallManager.getTouches()
		if zone then
			if zone.ScoringTeam == "Away" then
				return "Conceded", zone
			elseif last and last.player == me then
				return "Goal", zone
			elseif previous and previous.player == me then
				return "Assist", zone
			end
			return "TeamGoal", zone
		end
		if deps.RefereeManager.hasPending() then
			local decision = deps.RefereeManager.takePending()
			return decision.team == "Home" and "FoulWon" or "FoulLost"
		end
		local owner = deps.BallManager.getHolder() or deps.BallManager.getOwner()
		local team = owner and deps.TeamManager.getTeamKey(owner)
		foeSince = team == "Away" and (foeSince or now) or nil
		homeSince = team == "Home" and (homeSince or now) or nil
		if attack then
			if owner and owner == deps.GoalkeeperManager.getKeeper("Away") then
				return "Saved"
			elseif foeSince and now - foeSince > 0.7 then
				return "Lost"
			end
		elseif homeSince and now - homeSince > 0.6 then
			return owner == me and "Stop" or "TeamStop"
		end
		if left <= 0 then
			-- Un tir encore en route a droit à sa fin
			local ball = deps.BallManager.getBall()
			if not attack or ball.AssemblyLinearVelocity.X < 25 or left < -2 then
				return attack and "Timeout" or "TeamStop"
			end
		end
	end
end

--[[
	ctx = { setAttr, notify, findGoalZone, shouldStop, goal(zone, pause), addScore(teamKey), getScore() }
	setup = { player, bench, home (0-1), away (0-1), homeName, awayName }
	Renvoie { note (somme), tackles } ou nil si interrompu
]]
function MomentRules.run(ctx, setup)
	local me = setup.player
	local count = setup.bench and MomentDefinitions.BenchCount or MomentDefinitions.Count
	local moments = MomentDefinitions.pick(count, rng)
	local minutes = MomentDefinitions.minutes(count, setup.bench and 58 or 4, rng)
	local sum = 0
	for index, moment in moments do
		ctx.setAttr("State", "Kickoff")
		local mates, foes = setUp(moment, me)
		ctx.notify("Moment", {
			index = index,
			total = count,
			minute = minutes[index],
			title = moment.title,
			text = moment.text,
			defend = moment.kind == "defend",
		})
		for step = 3, 1, -1 do
			ctx.setAttr("Message", tostring(step))
			task.wait(0.8)
			if ctx.shouldStop() then
				return nil
			end
		end
		ctx.setAttr("Message", "")
		local server = moment.start == "mate" and mates[1] or moment.start == "foe" and foes[1] or nil
		if server then
			deps.BotManager.hold(server, moment.start == "mate" and 1.1 or 0.5)
		end
		deps.MovementManager.setFrozen(false)
		deps.BallManager.setFrozen(false)
		deps.BallManager.setKicksEnabled(true)
		ctx.setAttr("State", "Playing")
		if moment.start == "mate" and server then
			task.delay(0.7, function()
				if ctx.isPlaying() then
					deps.BotManager.serve(server, me, moment.high == true)
				end
			end)
		end

		local result, zone = play(ctx, moment, me)
		if result == "Abort" then
			return nil
		end
		local info = MomentDefinitions.Results[result]
		sum += info.note
		if result == "Stop" then
			deps.PlayerStats.increment(me, "Tacles")
		end
		deps.BallManager.setKicksEnabled(false)
		ctx.notify("MomentResult", {
			result = result,
			text = info.text,
			note = MomentDefinitions.finalNote(sum, false, true),
			good = info.note > 0,
		})
		if zone then
			ctx.goal(zone, 3)
		else
			ctx.setAttr("State", "Goal") -- arrêt de jeu : plus personne ne joue
			task.wait(1.8)
		end
		if ctx.shouldStop() then
			return nil
		end

		-- Le match continue sans toi jusqu'à la prochaine action
		if index < count then
			local other = nil
			if rng:NextNumber() < 0.07 + 0.14 * setup.away then
				other = "Away"
			elseif rng:NextNumber() < 0.05 + 0.12 * setup.home then
				other = "Home"
			end
			if other then
				ctx.addScore(other)
				local minute = math.floor((minutes[index] + minutes[index + 1]) / 2)
				local name = other == "Home" and setup.homeName or setup.awayName
				ctx.setAttr("Message", string.format("%d' BUT DE %s", minute, NationData.upper(name)))
				task.wait(1.6)
				ctx.setAttr("Message", "")
			end
		end
	end
	return { note = sum }
end

function MomentRules.finalNote(sum, winner)
	return MomentDefinitions.finalNote(sum, winner == "Home", winner == nil)
end

return MomentRules
