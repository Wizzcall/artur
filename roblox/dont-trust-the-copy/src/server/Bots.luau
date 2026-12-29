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
		return bot.alive and world.round == round and humanoid.Parent ~= nil and (round:canInteract(bot) or round.phase == "WAR")
	end

	-- Avance vers un point. Coincé ? Il saute, fait un pas de côté et cherche un autre chemin.
	-- Abandonne si la phase change ou après `limit` secondes.
	local lost = 0
	local function walkTo(goal, limit, arrived)
		local phase = round.phase
		local deadline = os.clock() + limit
		local function going()
			return active() and round.phase == phase and os.clock() < deadline
		end
		for attempt = 1, 4 do
			local path = PathfindingService:CreatePath({ AgentRadius = if attempt < 3 then 2 else 1.2, AgentHeight = 5, AgentCanJump = attempt > 2 })
			local ok = pcall(function()
				path:ComputeAsync(root.Position, goal)
			end)
			local stuck = not ok or path.Status ~= Enum.PathStatus.Success
			for _, waypoint in if stuck then {} else path:GetWaypoints() do
				local stuckAt = os.clock() + 1.6
				humanoid:MoveTo(waypoint.Position)
				while ((root.Position - waypoint.Position) * Vector3.new(1, 0, 1)).Magnitude > 2 do
					if not going() then
						humanoid:MoveTo(root.Position)
						return false
					end
					world:openNear(bot)
					if arrived and arrived() then
						humanoid:MoveTo(root.Position)
						lost = 0
						return true
					end
					if os.clock() > stuckAt then
						stuck = true
						break
					end
					task.wait(0.1)
				end
				if stuck then
					break
				end
			end
			if not stuck then
				lost = 0
				return true
			end
			if not going() then
				return false
			end
			humanoid.Jump = true
			humanoid:MoveTo(root.Position + Vector3.new(rng:NextNumber(-4, 4), 0, rng:NextNumber(-4, 4)))
			task.wait(0.45)
		end
		-- Vraiment enfermé (meuble, porte bloquée) : au bout de trois échecs, il repart du point libre le plus proche
		lost += 1
		if lost >= 3 and going() then
			lost = 0
			local best, near = nil, math.huge
			for _, spot in world.arena.spawns do
				local distance = (spot - root.Position).Magnitude
				if distance < near then
					best, near = spot, distance
				end
			end
			if best then
				bot.model:PivotTo(CFrame.new(best))
			end
		end
		return false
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
		-- Un des trois plus proches, pour qu'ils ne courent pas tous au même
		table.sort(choices, function(a, b)
			return (a.part.Position - root.Position).Magnitude < (b.part.Position - root.Position).Magnitude
		end)
		local entry = choices[rng:NextInteger(1, math.min(3, #choices))]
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

	-- La mission à deux : il rejoint son poste et attend son partenaire
	local function together()
		local duo, kind = bot.duo, round:duoStation(bot)
		if not duo or duo.done then
			return false
		end
		for _, station in world.arena.stations do
			if station.kind == kind and walkTo(station.front, 16) and round:openDuo(bot) then
				local phase, stop = round.phase, os.clock() + Config.BotDuoWait
				local partner = round:duoPartner(bot)
				while active() and round.phase == phase and not duo.done and (os.clock() < stop or duo.open[partner]) do
					task.wait(0.3)
				end
				round:closeDuo(bot)
				return true
			end
		end
		return false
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

	-- Un cri tout près : n'importe qui s'enfuit, le Double aussi, sinon il se trahirait
	local heard = 0
	local function flee()
		-- Le Traqueur approche : il file, ou il se cache
		local danger = world:threat(root.Position)
		if danger and (danger - root.Position).Magnitude < 24 and world:now() - heard > 3 then
			world.lastScream = { position = danger, at = world:now() }
		end
		local scream = world.lastScream
		if not scream or scream.at <= heard or world:now() - scream.at > 5 then
			return false
		end
		heard = scream.at
		if (scream.position - root.Position).Magnitude > 34 then
			return false
		end
		local best, far = nil, 0
		for _ = 1, 5 do
			local spot = world.arena.spawns[rng:NextInteger(1, #world.arena.spawns)]
			local distance = (spot - scream.position).Magnitude
			if distance > far then
				best, far = spot, distance
			end
		end
		humanoid.WalkSpeed = Config.BotWalkSpeed * 1.2
		walkTo(best, 8)
		humanoid.WalkSpeed = Config.BotWalkSpeed
		return true
	end

	-- Seul dans le noir : il rejoint quelqu'un et reste près de lui
	local function regroup()
		local nearest, best = nil, math.huge
		for _, p in round:living() do
			if p ~= bot and not p.hidden then
				local distance = world:distance(bot, p)
				if distance < best then
					nearest, best = p, distance
				end
			end
		end
		local other = nearest and world.root(nearest)
		if not other or best < 14 then
			return false
		end
		walkTo(other.Position, 7, function()
			return world:distance(bot, nearest) < 7
		end)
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
			-- Il suit la cible au lieu de courir vers l'endroit où elle était
			for _ = 1, 3 do
				if walkTo(victimRoot.Position, 2.5, function()
					return world:distance(bot, victim) <= Config.AttackRange - 2
				end) or not active() then
					break
				end
			end
			if active() and world:distance(bot, victim) <= Config.AttackRange then
				round:attack(bot)
			end
		end
	end

	-- LA CHASSE FINALE. Un humain reste avec les autres et tire sur ce qu'il voit ; un monstre fonce, ou se cache et attend.
	local function nearest(evil)
		local best, near = nil, math.huge
		for _, p in round:living() do
			if p ~= bot and round:isEvil(p) == evil then
				local distance = world:distance(bot, p)
				-- Fondu dans le décor, il ne se voit que de tout près
				if distance < near and not (evil and p.beast and p.beast.camoUntil and distance > 8) then
					best, near = p, distance
				end
			end
		end
		return best, near
	end
	local function fight()
		if world:now() < round.phaseStart + Config.War.Ready then
			task.wait(0.3)
			return
		end
		if round:isEvil(bot) then
			humanoid.WalkSpeed = Config.BotWalkSpeed * 1.08
			local prey, distance = nearest(false)
			local goal = prey and world.root(prey)
			if not goal then
				return
			end
			if distance > 20 and distance < 50 and rng:NextNumber() < 0.35 then
				round:camo(bot)
			end
			walkTo(goal.Position, 2.5, function()
				return world:distance(bot, prey) <= Config.Beast.Reach - 1.5
			end)
			if active() then
				round:claw(bot)
			end
			return
		end
		local monster, distance = nearest(true)
		local goal = monster and world.root(monster)
		if goal and distance < 60 and world:sees(bot, monster) then
			humanoid:MoveTo(root.Position)
			local aim = goal.Position + Vector3.new(0, 1.2, 0) - root.Position - Vector3.new(0, 1.5, 0)
			root.CFrame = CFrame.lookAt(root.Position, root.Position + aim * Vector3.new(1, 0, 1))
			local off = if rng:NextNumber() < Config.War.BotAim then 0 else 0.3
			round:gun(bot, (aim.Unit + Vector3.new(rng:NextNumber(-off, off), rng:NextNumber(-off, off) * 0.5, rng:NextNumber(-off, off))).Unit)
			task.wait(rng:NextNumber(0.9, 1.5))
			if distance < 16 then -- trop près : il recule en courant
				walkTo(root.Position - aim.Unit * Vector3.new(12, 0, 12), 1)
			end
			return
		end
		local friend, gap = nearest(false)
		if friend and gap > 12 and rng:NextNumber() < 0.7 then
			walkTo(world.root(friend).Position, 3, function()
				return world:distance(bot, friend) < 8
			end)
		else
			walkTo(world.arena.spawns[rng:NextInteger(1, #world.arena.spawns)], 3)
		end
	end

	task.spawn(function()
		while bot.alive and world.round == round and humanoid.Parent do
			if round.phase == "WAR" then
				local ok, message = pcall(fight)
				if not ok then
					warn("Bot au combat : " .. tostring(message))
				end
			elseif active() then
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
				elseif bot.duo and not bot.duo.done and rng:NextNumber() < (if bot.duo.open[round:duoPartner(bot)] then 0.9 else 0.12) and together() then
					task.wait(0.2)
				elseif bot.battery < 10 and rng:NextNumber() < 0.35 then
					recharge()
				elseif round.phase == "HUNT" and flee() then
					task.wait(0.2)
				elseif hunting and rng:NextNumber() < 0.2 then
					search()
				elseif hunting then
					hunt()
				elseif not round:isEvil(bot) and round.phase == "HUNT" and world:now() >= bot.hideReady and rng:NextNumber() < Config.BotHideChance then
					hide()
				elseif round.phase == "HUNT" and rng:NextNumber() < 0.3 and regroup() then
					task.wait(rng:NextNumber(0.3, 1.2))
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
