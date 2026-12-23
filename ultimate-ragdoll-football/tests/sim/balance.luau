-- Équilibre du jeu à l'ordinateur : tirs, passes, buts, possession. Le vrai joueur est immobile ou piloté simplement.
local Sim = require("./roblox")
local args = require("@lune/process").args
Sim.seed = tonumber(args[1]) or 1
math.randomseed(Sim.seed)
local human = args[2] ~= "idle"
Sim.start({ studio = true })
Sim.run(0.5)
Sim.field = Sim.module("Config").Field
local player = Sim.addPlayer(-1, "Testeur")
Sim.run(1)
Sim.module("MenuManager").enterGame(player)
local BallManager, TeamManager = Sim.module("BallManager"), Sim.module("TeamManager")
local BotManager = Sim.module("BotManager")
if tonumber(args[3]) then
	BotManager.setSkill(tonumber(args[3]), tonumber(args[4] or args[3]))
end
local state = Sim.services.ReplicatedStorage.MatchState
local kicks, goals, saves, fouls, results = {}, { Home = 0, Away = 0 }, 0, 0, {}
BallManager.onKicked(function(who, kind)
	local team = TeamManager.getTeamKey(who) or "?"
	local key = (TeamManager.isBot(who) and "bot " or "HUMAIN ") .. kind
	kicks[key] = (kicks[key] or 0) + 1
end)
Sim.onClientMessage = function(_, name, event, payload)
	if event == "Goal" then
		goals[payload.team] += 1
	elseif event == "Action" and payload.kind == "Save" then
		saves += 1
	elseif event == "Foul" then
		fouls += 1
	end
end
local possession = { Home = 0, Away = 0, none = 0 }
local thirds = { 0, 0, 0 }
local changes, last = 0, nil
Sim.run(300, function(dt)
	if state:GetAttribute("State") ~= "Playing" then
		return
	end
	local owner = BallManager.getOwner()
	local team = owner and TeamManager.getTeamKey(owner) or "none"
	possession[team] += dt
	if owner and owner ~= last then
		changes += 1
		last = owner
	end
	local x = BallManager.getBall().Position.X
	thirds[x < -36 and 1 or x > 36 and 3 or 2] += dt
	-- Le vrai joueur : court vers le ballon s'il est proche, sinon attend au poste ; tire près du but
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if human and root then
		local humanoid = player.Character.Humanoid
		local dir = Sim.module("Config").Teams[TeamManager.getTeamKey(player)].AttackDirection
		if owner == player then
			local goal = Sim.rbx.Vector3.new(dir * 110, 3, 0)
			local offset = goal - root.Position
			humanoid:Move(offset.Unit)
			if offset.Magnitude < 50 then
				BallManager.kick(player, "Shot", 0.7, offset.Unit, 0)
			end
		else
			local offset = BallManager.getBall().Position - root.Position
			humanoid:Move(
				(team ~= TeamManager.getTeamKey(player) and offset.Magnitude > 2) and offset.Unit
					or Sim.rbx.Vector3.zero
			)
		end
	end
end)
if args[5] then
	local b = BallManager.getBall()
	local touch = BallManager.getTouches()
	print(
		"BALLON",
		b.Position,
		b.Anchored,
		b.AssemblyLinearVelocity,
		"touche",
		touch and touch.player and touch.player.DisplayName,
		touch and touch.kind,
		"porteur",
		BallManager.getOwner() and BallManager.getOwner().DisplayName,
		"tenu",
		BallManager.getHolder() and BallManager.getHolder().DisplayName
	)
	for _, key in { "Home", "Away" } do
		for _, p in TeamManager.getSquad(key) do
			local r = p.Character.HumanoidRootPart
			print(
				key,
				p.DisplayName,
				p:GetAttribute("Role"),
				r.Position,
				r.AssemblyLinearVelocity,
				p.Character.Humanoid.WalkSpeed,
				p.Character:GetAttribute("Ragdolled")
			)
		end
	end
end
local out = {}
for k, v in kicks do
	table.insert(out, k .. "=" .. v)
end
table.sort(out)
print(
	string.format(
		"buts %d-%d arrêts %d fautes %d | possession %.0f/%.0f libre %.0f | tiers %.0f %.0f %.0f | prises %d | %s",
		goals.Home,
		goals.Away,
		saves,
		fouls,
		possession.Home,
		possession.Away,
		possession.none,
		thirds[1],
		thirds[2],
		thirds[3],
		changes,
		table.concat(out, " ")
	)
)
for _, line in Sim.problems() do
	print(line)
end
