-- Comportement des bots : se promener, réparer, et chasser s'ils sont le Double.
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Bots = {}

-- Animations R15 par défaut de Roblox (un modèle de bot n'est pas animé tout seul)
local IDLE, RUN = "rbxassetid://507766388", "rbxassetid://507767714"

local function animate(humanoid)
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	local function track(id, priority)
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local loaded = animator:LoadAnimation(animation)
		loaded.Looped = true
		loaded.Priority = priority
		return loaded
	end
	local idle, run = track(IDLE, Enum.AnimationPriority.Idle), track(RUN, Enum.AnimationPriority.Movement)
	idle:Play()
	local swing = track("rbxassetid://522635514", Enum.AnimationPriority.Action)
	swing.Looped = false
	humanoid.Running:Connect(function(speed)
		if speed > 0.5 then
			if not run.IsPlaying then
				run:Play(0.15)
			end
			run:AdjustSpeed(speed / 16)
		else
			run:Stop(0.15)
		end
	end)
	return swing
end

function Bots.start(world, round, bot)
	local rng = Random.new()
	local humanoid, root = world.humanoid(bot), world.root(bot)
	bot.swing = animate(humanoid)

	local function active()
		return bot.alive and world.round == round and round:canInteract(bot)
	end

	-- Avance vers un point ; abandonne si la phase change ou après `limit` secondes
	local function walkTo(goal, limit, arrived)
		local phase = round.phase
		local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = false })
		local ok = pcall(function()
			path:ComputeAsync(root.Position, goal)
		end)
		if not ok or path.Status ~= Enum.PathStatus.Success then
			return false
		end
		local deadline = os.clock() + limit
		for _, waypoint in path:GetWaypoints() do
			local stuckAt = os.clock() + 3
			humanoid:MoveTo(waypoint.Position)
			while ((root.Position - waypoint.Position) * Vector3.new(1, 0, 1)).Magnitude > 2 do
				if not active() or round.phase ~= phase or os.clock() > deadline or os.clock() > stuckAt then
					humanoid:MoveTo(root.Position)
					return false
				end
				world:openNear(bot)
				if arrived and arrived() then
					humanoid:MoveTo(root.Position)
					return true
				end
				task.wait(0.1)
			end
		end
		return true
	end

	local function repair()
		local choices = {}
		for _, entry in world.fuses do
			if entry.active then
				table.insert(choices, entry)
			end
		end
		if #choices == 0 then
			return
		end
		local entry = choices[rng:NextInteger(1, #choices)]
		if not bot.carrying and walkTo(entry.part.Position, 18) then
			task.wait(0.6)
			world:takeFuse(bot, entry)
		end
		if bot.carrying and walkTo(world.arena.generatorFront, 22) then
			task.wait(1)
			world:useGenerator(bot)
		end
	end

	-- Le Double et le Tueur font semblant, comme tout le monde
	local function mission()
		for _, item in bot.tasks do
			if not item.done then
				for _, station in world.arena.stations do
					if station.kind == item.kind and walkTo(station.front, 16) then
						task.wait(Config.BotTaskTime * rng:NextNumber(0.7, 1.3))
						round:doTask(bot, item.kind)
						return
					end
				end
			end
		end
	end

	-- Pile presque vide : il va en chercher une, comme un joueur
	local function recharge()
		for _, entry in world.batteries do
			if entry.active and walkTo(entry.part.Position, 16) then
				world:takeBattery(bot, entry)
				return
			end
		end
	end

	local function hide()
		local index = rng:NextInteger(1, #world.arena.hideSpots)
		if walkTo(world.arena.hideSpots[index].exit.Position, 10) then
			round:useSpot(bot, index)
		end
	end

	-- Le Double fouille une armoire au hasard, sans savoir si elle est occupée
	local function search()
		local index = rng:NextInteger(1, #world.arena.hideSpots)
		if walkTo(world.arena.hideSpots[index].exit.Position, 8) then
			for _, p in round:living() do
				if p.hidden == index and p ~= round.target and not round:isEvil(p) then
					round:useSpot(bot, index)
					return
				end
			end
		end
	end

	-- Le Double s'approche d'un joueur seul, puis se transforme devant lui
	local function stalk()
		local players, others = {}, {}
		for _, p in round:living() do
			if p ~= bot and round:canScare(p) then
				table.insert(if p.isBot then others else players, p)
			end
		end
		-- Une scène vécue par un vrai joueur vaut mieux que par un bot
		local pool = if #players > 0 then players else others
		local victim = pool[if #pool > 0 then rng:NextInteger(1, #pool) else 0]
		local victimRoot = victim and world.root(victim)
		if not victimRoot then
			return false
		end
		local function close()
			return world:distance(bot, victim) < Config.ScareRange - 4 and world:sees(bot, victim)
		end
		if close() or walkTo(victimRoot.Position, 12, close) then
			if active() and close() and round:canScare(victim) then
				return round:scare(bot)
			end
		end
		return true
	end

	local function hunt()
		-- Vise la victime la plus isolée
		local victim, bestScore = nil, -1
		for _, p in round:living() do
			if not round:isEvil(p) and p ~= round.target and not p.hidden then
				local nearest = math.huge
				for _, other in round:living() do
					if other ~= p and other ~= bot then
						nearest = math.min(nearest, world:distance(p, other))
					end
				end
				if nearest > bestScore then
					victim, bestScore = p, nearest
				end
			end
		end
		local victimRoot = victim and world.root(victim)
		if victimRoot then
			walkTo(victimRoot.Position, 4)
			if active() and world:distance(bot, victim) <= Config.AttackRange then
				round:attack(bot)
			end
		end
	end

	task.spawn(function()
		while bot.alive and world.round == round and humanoid.Parent do
			if active() then
				local hunting = round:isEvil(bot)
					and round.phase == "HUNT"
					and round.strikes > 0
					and world:now() - round.phaseStart > Config.AttackDelay + 4
				if bot == round.double and round.phase == "HUNT" and rng:NextNumber() < Config.BotTrapChance then
					local trap = rng:NextInteger(1, 3)
					if trap == 1 then
						round:sabotage(bot)
					elseif trap == 2 then
						round:lockDoor(bot)
					else
						round:fakeScream(bot)
					end
				end
				if rng:NextNumber() < 0.05 then
					round:say(bot, ({ "alone", "follow", "where", "trust" })[rng:NextInteger(1, 4)])
				end
				if bot == round.killer and round.phase == "HUNT" and rng:NextNumber() < Config.BotTrapChance then
					round:placeTrap(bot, if rng:NextInteger(1, 3) == 1 then "doll" else "trap")
				end
				if
					bot == round.double
					and round.phase == "HUNT"
					and world:now() - round.phaseStart > 8
					and world:now() >= round.nextPower.scare
					and rng:NextNumber() < Config.BotScareChance
					and stalk()
				then
					task.wait(0.2)
				elseif round.phase == "HUNT" and rng:NextNumber() < 0.08 and round:toggleTorch(bot) then
					task.wait(0.2) -- éteindre ou rallumer par moments : rien ne distingue le Double
				elseif bot.battery < 10 and rng:NextNumber() < 0.35 then
					recharge()
				elseif hunting and rng:NextNumber() < 0.2 then
					search()
				elseif hunting then
					hunt()
				elseif not round:isEvil(bot) and round.phase == "HUNT" and world:now() >= bot.hideReady and rng:NextNumber() < Config.BotHideChance then
					hide()
				elseif not bot.carrying and rng:NextNumber() < Config.BotTaskChance then
					mission()
				elseif bot.carrying or rng:NextNumber() < Config.BotFuseChance then
					repair()
				else
					local spots = world.arena.spawns
					walkTo(spots[rng:NextInteger(1, #spots)], 10)
					task.wait(rng:NextNumber(0.5, 2.5))
				end
			end
			task.wait(0.3)
		end
	end)
end

return Bots
