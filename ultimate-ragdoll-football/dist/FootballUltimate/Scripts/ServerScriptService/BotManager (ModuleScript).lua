--[[
	BotManager (ModuleScript) — ServerScriptService/BotManager
	Les joueurs ordinateur : ils complètent les équipes (modes avec bots = true) et laissent leur place
	dès qu'un vrai joueur entre sur le terrain.

	Un joueur ordinateur est une table qui répond comme un Player (Character, DisplayName, UserId, GetAttribute,
	SetAttribute) : le ballon, les tacles, l'arbitrage et les gardiens appliquent donc les mêmes règles à tous.
	Ses attributs sont recopiés sur son personnage (Workspace.URF_Bots) pour les effets visuels des clients.

	Les décisions viennent de BotBrain (calculs purs) ; ici : perception, déplacements et gestes.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Modules.Config)
local CustomizationDefinitions = require(ReplicatedStorage.Modules.CustomizationDefinitions)
local SkillDefinitions = require(ReplicatedStorage.Modules.SkillDefinitions)
local BodyFactory = require(script.Parent.BodyFactory)
local BotBrain = require(script.Parent.BotBrain)

local BotManager = {}

local TICK = 0.1
local FIRST_ID = 100000 -- identifiants négatifs, loin de ceux des joueurs de test de Studio
local IN_PLAY = { Playing = true, Overtime = true, Training = true }
local TEAM_KEYS = { "Home", "Away" }

-- Prénoms ordinaires : aucun joueur réel visé
local NAMES = {
	"Mathis",
	"Ilyes",
	"Tomas",
	"Kenan",
	"Diego",
	"Oumar",
	"Luca",
	"Enzo",
	"Sacha",
	"Bilal",
	"Hugo",
	"Rafa",
	"Milo",
	"Adem",
	"Noa",
	"Yanis",
}

local deps -- { TeamManager, BallManager, RagdollManager, MovementManager, PlayerAttributes, AppearanceManager,
-- ProgressionManager, GoalkeeperManager, ActionManager, PenaltyRules, ModeManager }
local matchState
local folder
local pool = {} -- objets réutilisés d'un match à l'autre
local active = { Home = {}, Away = {} }
local skill = { Home = 0.45, Away = 0.45 }
local sizeOverride = nil -- { Home = n, Away = n } : effectif imposé (actions décisives de la carrière)
local sentOff = { Home = 0, Away = 0 }
local calledUntil = {} -- [player] = os.clock() : « passe-moi le ballon »
local paused = false
local rng = Random.new()

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

---------------------------------------------------------------- Le « joueur »

local Bot = {}
Bot.__index = Bot

local PRIVATE = { Stamina = true } -- change dix fois par seconde et ne sert à aucun client

function Bot:GetAttribute(name)
	return self.attributes[name]
end

function Bot:SetAttribute(name, value)
	self.attributes[name] = value
	if self.Character and not PRIVATE[name] then
		self.Character:SetAttribute(name, value)
	end
end

local function newBot(index)
	local bot = setmetatable({
		IsBot = true,
		index = index,
		UserId = -(FIRST_ID + index),
		Name = "Ordinateur" .. index,
		DisplayName = NAMES[(index - 1) % #NAMES + 1],
		attributes = {},
		nextDecision = 0,
		nextTackle = 0,
	}, Bot)
	local appearance = table.clone(CustomizationDefinitions.DefaultAppearance)
	local number = index % 10 + 2
	appearance.Number = number >= 10 and number + 1 or number -- le 10 est le numéro de départ des vrais joueurs
	appearance.Accessories = {}
	bot.Appearance = appearance
	return bot
end

local function rootOf(player)
	local character = player and player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local serveBall -- définie avec les gestes

---------------------------------------------------------------- Effectif

local function spawnBot(teamKey)
	local bot
	for _, candidate in pool do
		if not candidate.Parent then
			bot = candidate
			break
		end
	end
	if not bot then
		bot = newBot(#pool + 1)
		table.insert(pool, bot)
	end

	local ok, body =
		pcall(BodyFactory.create, bot.Name, BodyFactory.Skins[(bot.index * 3) % #BodyFactory.Skins + 1], "URF_Players")
	if not ok then
		warn("[BotManager] Personnage non créé : " .. tostring(body))
		return nil
	end
	bot.body = body
	bot.Character = body.model
	bot.Parent = folder
	bot.attributes = {}
	bot.role = nil
	body.model:SetAttribute("DisplayName", bot.DisplayName)
	body.model:SetAttribute("TeamKey", teamKey)
	bot:SetAttribute("Role", "Field")
	bot:SetAttribute("Yellows", 0)

	local dir = Config.Teams[teamKey].AttackDirection
	local center = Config.Field.Center
	local z = (#active[teamKey] % 2 == 0 and 1 or -1) * (10 + #active[teamKey] * 7)
	local position = center + Vector3.new(-dir * Config.Field.Length * 0.25, 3.5, z)
	body.model:PivotTo(CFrame.lookAt(position, position + Vector3.new(dir, 0, 0)))
	body.model:SetAttribute("UserId", bot.UserId)
	body.model.Parent = folder
	BodyFactory.start(body)

	deps.PlayerAttributes.set(bot, BotBrain.attributes(skill[teamKey], false))
	deps.TeamManager.addBot(bot, teamKey)
	table.insert(active[teamKey], bot)
	deps.MovementManager.addBot(bot)
	deps.AppearanceManager.apply(bot)
	deps.ProgressionManager.refreshNameplate(bot)
	return bot
end

local function removeBot(bot)
	local teamKey = bot.TeamKey
	local index = teamKey and table.find(active[teamKey], bot)
	if index then
		table.remove(active[teamKey], index)
	end
	if deps.BallManager.getHolder() == bot then
		deps.GoalkeeperManager.clearHold()
		deps.BallManager.release(Vector3.zero)
	end
	deps.RagdollManager.recover(bot)
	deps.BallManager.forget(bot)
	deps.MovementManager.removeBot(bot)
	deps.TeamManager.removeBot(bot)
	bot.Parent = nil
	if bot.Character then
		bot.Character:Destroy()
		bot.Character = nil
	end
	bot.body = nil
end

local function wantedCount(teamKey)
	local mode = deps.ModeManager.get()
	if not mode.bots or deps.TeamManager.getActiveCount() == 0 or (mode.training and not sizeOverride) then
		return 0
	end
	local size = sizeOverride and sizeOverride[teamKey] or mode.teamSize
	return math.max(0, size - #deps.TeamManager.getPlayers(teamKey) - sentOff[teamKey])
end

-- Complète ou allège chaque camp. Le gardien ordinateur part en dernier.
function BotManager.balance()
	for _, teamKey in TEAM_KEYS do
		local wanted = wantedCount(teamKey)
		local list = active[teamKey]
		while #list > wanted do
			local victim = list[#list]
			for index = #list, 1, -1 do
				if not deps.GoalkeeperManager.isKeeper(list[index]) and deps.BallManager.getOwner() ~= list[index] then
					victim = list[index]
					break
				end
			end
			removeBot(victim)
		end
		while #list < wanted do
			if not spawnBot(teamKey) then
				return
			end
		end
		if #list > 0 and not deps.GoalkeeperManager.getKeeper(teamKey) then
			deps.GoalkeeperManager.setKeeper(teamKey, list[1])
		end
		for _, bot in list do
			-- Changement de poste : attributs, tenue et plaque suivent
			local role = bot:GetAttribute("Role")
			if role ~= bot.role then
				bot.role = role
				deps.PlayerAttributes.set(bot, BotBrain.attributes(skill[teamKey], role == "Goalkeeper"))
				deps.AppearanceManager.apply(bot)
				deps.ProgressionManager.refreshNameplate(bot)
			end
		end
	end
end

-- Mise en scène (actions décisives) : ce joueur garde le ballon un instant avant de décider
function BotManager.hold(bot, seconds)
	bot.nextDecision = os.clock() + seconds
	bot.dribble = nil
end

-- Ce joueur sert `target`, au sol ou en cloche
function BotManager.serve(bot, target, high)
	local root, targetRoot =
		bot.body and bot.body.root, target.Character and target.Character:FindFirstChild("HumanoidRootPart")
	if not root or not targetRoot then
		return false
	end
	local lead = targetRoot.Position + Vector3.new(4, 0, 0) * Config.Teams[bot.TeamKey].AttackDirection
	return serveBall(bot, root, lead, high)
end

-- Niveau de chaque camp (0 = débutant, 1 = très fort)
function BotManager.setSkill(home, away)
	skill.Home, skill.Away = math.clamp(home, 0, 1), math.clamp(away, 0, 1)
	for _, teamKey in TEAM_KEYS do
		for _, bot in active[teamKey] do
			local keeper = deps.GoalkeeperManager.isKeeper(bot)
			deps.PlayerAttributes.set(bot, BotBrain.attributes(skill[teamKey], keeper))
		end
	end
end

function BotManager.setSquadSizes(sizes)
	sizeOverride = sizes
	BotManager.balance()
end

function BotManager.getBots(teamKey)
	return active[teamKey]
end

function BotManager.sendOff(bot)
	if bot.TeamKey then
		sentOff[bot.TeamKey] += 1
		removeBot(bot)
	end
end

function BotManager.beginMatch()
	sentOff.Home, sentOff.Away = 0, 0
	table.clear(calledUntil)
	for _, teamKey in TEAM_KEYS do
		for _, bot in active[teamKey] do
			bot:SetAttribute("Yellows", 0)
		end
	end
	BotManager.balance()
end

-- Personne ne bouge (mise en place d'une action de carrière)
function BotManager.setPaused(value)
	paused = value
end

---------------------------------------------------------------- Repère d'équipe

local function toRel(position, dir)
	local c = Config.Field.Center
	return { x = (position.X - c.X) * dir, z = (position.Z - c.Z) * dir }
end

local function toWorld(point, dir)
	local c = Config.Field.Center
	return Vector3.new(c.X + point.x * dir, c.Y + 3, c.Z + point.z * dir)
end

local function aimAt(from, target, level)
	local direction = flat(target - from)
	direction = direction.Magnitude > 0.05 and direction.Unit or Vector3.xAxis
	local pitch = SkillDefinitions.Height.NeutralPitch + (level or 0) * SkillDefinitions.Height.Range
	return direction * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)
end

---------------------------------------------------------------- Gestes

local function goTo(bot, target, sprint)
	local body = bot.body
	local offset = flat(target - body.root.Position)
	local arrived = offset.Magnitude < 1.6
	deps.MovementManager.setSprint(bot, sprint == true and offset.Magnitude > 6)
	if arrived then
		body.humanoid:Move(Vector3.zero)
		return true
	end
	body.humanoid:Move(offset.Unit)
	return false
end

local function face(bot, position)
	local root = bot.body.root
	local look = flat(position - root.Position)
	if look.Magnitude > 0.5 and flat(root.AssemblyLinearVelocity).Magnitude < 3 then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + look)
	end
end

local function keeperOffset(ctx)
	-- Position du gardien adverse dans la largeur de son but, vue de l'attaquant
	local keeper = deps.GoalkeeperManager.getKeeper(ctx.other)
	local root = rootOf(keeper)
	return root and toRel(root.Position, ctx.dir).z or 0
end

local function shoot(bot, ctx, root)
	local me = toRel(root.Position, ctx.dir)
	local level = skill[bot.TeamKey]
	local z = BotBrain.shotTarget(Config.Field.GoalWidth, keeperOffset(ctx), level, rng:NextNumber(), rng:NextNumber())
	local target = toWorld({ x = ctx.halfL, z = z }, ctx.dir)
	local range = ctx.halfL - me.x
	local power = math.clamp(0.42 + range / 95 + rng:NextNumber(-0.08, 0.1), 0.35, 1)
	local height = rng:NextNumber(-0.55, 0.12)
	return deps.BallManager.kick(bot, "Shot", power, aimAt(root.Position, target, height), 0)
end

local function pass(bot, root, mate)
	local mateRoot = rootOf(mate)
	if not mateRoot then
		return false
	end
	local lead = mateRoot.Position + flat(mateRoot.AssemblyLinearVelocity) * 0.3
	return deps.BallManager.kick(bot, "Pass", 0.5, aimAt(root.Position, lead, 0), 0)
end

function serveBall(bot, root, target, high)
	return deps.BallManager.kick(bot, "Pass", 0.6, aimAt(root.Position, target, high and 0.7 or 0), 0)
end

-- À l'entraînement, l'adversaire qui prend le ballon le rend au joueur
local function giveBack(bot, root, now)
	if now < bot.nextDecision then
		return
	end
	bot.nextDecision = now + 0.8
	for _, player in deps.TeamManager.getPlayers(deps.TeamManager.other(bot.TeamKey)) do
		local target = rootOf(player)
		if target then
			face(bot, target.Position)
			-- Un tir doux, pas une passe : la passe chercherait un autre défenseur
			local gap = flat(target.Position - root.Position).Magnitude
			local power = math.clamp((gap - 15) / 110, 0, 0.45)
			deps.BallManager.kick(bot, "Shot", power, aimAt(root.Position, target.Position, -0.3), 0)
			return
		end
	end
end

local function isTraining()
	return matchState:GetAttribute("State") == "Training"
end

---------------------------------------------------------------- Comportements

local function playWithBall(bot, ctx, root, now)
	if isTraining() then
		bot.body.humanoid:Move(Vector3.zero)
		giveBack(bot, root, now)
		return
	end
	local me = toRel(root.Position, ctx.dir)
	local level = skill[bot.TeamKey]
	if now >= bot.nextDecision then
		bot.nextDecision = now + 0.5 - 0.28 * level + rng:NextNumber(0, 0.12)
		local decision = BotBrain.withBall(
			me,
			ctx.matesOf(bot),
			ctx.opponents,
			{ halfL = ctx.halfL, halfW = ctx.halfW, goalWidth = Config.Field.GoalWidth },
			level,
			rng:NextNumber(),
			ctx.offside
		)
		if decision.kind == "Shot" and shoot(bot, ctx, root) then
			return
		elseif decision.kind == "Pass" then
			local mate = ctx.lastMates[decision.mate].player
			if pass(bot, root, mate) then
				calledUntil[mate] = nil
				return
			end
		end
		bot.dribble = decision.kind == "Dribble" and decision or bot.dribble
		if bot.dribble and bot.dribble.evade and rng:NextNumber() < 0.1 + 0.3 * level then
			local side = rng:NextNumber() < 0.5 and "Left" or "Right"
			deps.ActionManager.botAction(bot, "Dribble", root.CFrame.LookVector, side)
		end
	end
	local target = bot.dribble or { x = me.x + 12, z = me.z }
	goTo(bot, toWorld(target, ctx.dir), true)
end

local function press(bot, ctx, root, now, owner)
	local ownerRoot = rootOf(owner)
	local ball = ctx.ballPosition
	local target = ball
	if ownerRoot then
		-- On vient se placer entre le ballon et notre but, pas dans le dos
		local goal = toWorld({ x = -ctx.halfL, z = 0 }, ctx.dir)
		local toGoal = flat(goal - ball)
		target = ball + (toGoal.Magnitude > 1 and toGoal.Unit * 2.2 or Vector3.zero)
	end
	local gap = flat(ball - root.Position).Magnitude
	goTo(bot, target, gap > 9)
	if ownerRoot and gap < 5.4 and now >= bot.nextTackle then
		local level = skill[bot.TeamKey]
		bot.nextTackle = now + rng:NextNumber(0.9, 1.7) - 0.5 * level
		face(bot, ball)
		local toOwner = flat(ownerRoot.Position - root.Position)
		local look = flat(ownerRoot.CFrame.LookVector)
		local behind = toOwner.Magnitude > 0.1 and look.Magnitude > 0.1 and look.Unit:Dot(toOwner.Unit) > 0.35
		if not behind or rng:NextNumber() < 0.08 then
			deps.ActionManager.botAction(bot, "Tackle")
		end
	end
end

local function keep(bot, ctx, root, now)
	local holder = deps.BallManager.getHolder()
	if holder == bot then
		bot.heldSince = bot.heldSince or now
		bot.body.humanoid:Move(Vector3.zero)
		if now - bot.heldSince > 1.4 and isTraining() then
			bot.nextDecision = 0
			giveBack(bot, root, now)
			bot.heldSince = nil
		elseif now - bot.heldSince > 1.4 then
			local me = toRel(root.Position, ctx.dir)
			local index = BotBrain.choosePass(me, ctx.matesOf(bot), ctx.opponents, ctx.halfL, nil)
			local mate = index and ctx.lastMates[index].player
			if not mate or not pass(bot, root, mate) then
				local target = toWorld({ x = 0, z = rng:NextNumber(-0.5, 0.5) * ctx.halfW }, ctx.dir)
				deps.BallManager.kick(bot, "Shot", 0.8, aimAt(root.Position, target, 0.75), 0)
			end
			bot.heldSince = nil
		end
		return
	end
	bot.heldSince = nil

	local me = toRel(root.Position, ctx.dir)
	local ball = ctx.ball
	local time, z = BotBrain.incomingShot(ball, ctx.ballVelocity, me.x, Config.Field.GoalWidth)
	if time then
		if bot.shotSeen == nil then
			bot.shotSeen = now + rng:NextNumber(0.28, 0.42) - 0.24 * skill[bot.TeamKey] -- temps de réaction
		end
		if now >= bot.shotSeen then
			local side = z - me.z
			if math.abs(side) > 3 and time < 0.75 then
				local aim = toWorld({ x = me.x, z = z }, ctx.dir) - root.Position
				deps.ActionManager.botAction(bot, "Dive", flat(aim))
			else
				goTo(bot, toWorld({ x = me.x, z = z }, ctx.dir), true)
			end
		end
		return
	end
	bot.shotSeen = nil

	-- Sortie : ballon libre dans la surface, plus proche de lui que de tout adversaire
	local mine = BotBrain.distance(me, ball)
	local owner = deps.BallManager.getOwner()
	local inBox = ball.x < -ctx.halfL + Config.Field.PenaltyAreaDepth
		and math.abs(ball.z) < Config.Field.PenaltyAreaWidth / 2
	if owner == bot then
		playWithBall(bot, ctx, root, now) -- ballon au pied : il relance comme un joueur de champ
		return
	end
	if inBox and not owner and mine < BotBrain.nearestDistance(ball, ctx.opponents) then
		goTo(bot, ctx.ballPosition, true)
		return
	end
	if goTo(bot, toWorld(BotBrain.keeperSpot(ball, ctx.halfL, Config.Field.GoalWidth), ctx.dir), mine < 60) then
		face(bot, ctx.ballPosition)
	end
end

-- Tirs au but et penaltys : tireur ou gardien à l'ordinateur
local function penalty(bot, ctx, root, now)
	local shooter, keeper, kicked = deps.PenaltyRules.getDuel()
	if bot == shooter then
		bot.penaltyAt = bot.penaltyAt or now + rng:NextNumber(0.8, 1.8)
		if not kicked and now >= bot.penaltyAt then
			goTo(bot, ctx.ballPosition, false)
			if flat(ctx.ballPosition - root.Position).Magnitude < 4 then
				shoot(bot, ctx, root)
			end
		end
	elseif bot == keeper then
		if kicked and not bot.penaltyDive then
			bot.penaltyDive = true
			local _, z = BotBrain.incomingShot(ctx.ball, ctx.ballVelocity, -ctx.halfL + 1, Config.Field.GoalWidth)
			local right = rng:NextNumber() < 0.38 + 0.3 * skill[bot.TeamKey]
			local side = ((z or 0) >= 0) == right and 1 or -1
			deps.ActionManager.botAction(bot, "Dive", Vector3.new(0, 0, side * ctx.dir))
		end
	end
	if not kicked then
		bot.penaltyDive = nil
	else
		bot.penaltyAt = nil
	end
end

local function fieldPlayer(bot, ctx, root, now, slot, isPresser, isSecond)
	local owner = deps.BallManager.getOwner()
	if owner == bot then
		playWithBall(bot, ctx, root, now)
		return
	end
	if deps.BallManager.getPassTarget() == bot and not owner then
		goTo(bot, ctx.ballPosition + flat(ctx.ballWorldVelocity) * 0.25, true)
		return
	end
	local held = deps.BallManager.getHolder() ~= nil -- gardien ballon en main : on ne le charge pas
	if ctx.possession ~= "us" and isPresser and not held then
		press(bot, ctx, root, now, owner)
		return
	end
	local spot = BotBrain.formationSpot(slot, ctx.ball, ctx.possession, ctx.halfL, ctx.halfW, ctx.offside)
	if ctx.possession == "them" then
		if isSecond and not held then
			spot = BotBrain.markSpot(ctx.ball, ctx.halfL)
		elseif slot.id == "Def" then
			-- Le défenseur prend l'adversaire le plus avancé
			local threat = nil
			for _, opponent in ctx.opponents do
				if opponent.x < 0 and opponent.player ~= owner and (not threat or opponent.x < threat.x) then
					threat = opponent
				end
			end
			spot = threat and BotBrain.markSpot(threat, ctx.halfL) or spot
		end
	end
	local far = BotBrain.distance(toRel(root.Position, ctx.dir), spot) > 14
	if goTo(bot, toWorld(spot, ctx.dir), far) then
		face(bot, ctx.ballPosition)
	end
end

---------------------------------------------------------------- Boucle

local function buildContext(teamKey, ball)
	local dir = Config.Teams[teamKey].AttackDirection
	local other = deps.TeamManager.other(teamKey)
	local owner = deps.BallManager.getOwner() or deps.BallManager.getHolder()
	local ownerTeam = owner and deps.TeamManager.getTeamKey(owner)
	local velocity = ball.AssemblyLinearVelocity
	local ctx = {
		dir = dir,
		other = other,
		halfL = Config.Field.Length / 2,
		halfW = Config.Field.Width / 2,
		ballPosition = ball.Position,
		ballWorldVelocity = velocity,
		ball = toRel(ball.Position, dir),
		ballVelocity = { x = velocity.X * dir, z = velocity.Z * dir },
		possession = ownerTeam and (ownerTeam == teamKey and "us" or "them") or nil,
		squad = {},
		opponents = {},
	}
	local now = os.clock()
	for _, info in { { teamKey, ctx.squad }, { other, ctx.opponents } } do
		for _, player in deps.TeamManager.getSquad(info[1]) do
			local root = rootOf(player)
			if root then
				local point = toRel(root.Position, dir)
				point.player = player
				point.human = not deps.TeamManager.isBot(player)
				point.called = (calledUntil[player] or 0) > now
				point.keeper = deps.GoalkeeperManager.isKeeper(player)
				table.insert(info[2], point)
			end
		end
	end
	ctx.offside = deps.ModeManager.get().offside and BotBrain.offsideLine(ctx.opponents) or nil
	function ctx.matesOf(bot)
		local mates = {}
		for _, point in ctx.squad do
			if point.player ~= bot and not point.keeper then
				table.insert(mates, point)
			end
		end
		ctx.lastMates = mates
		return mates
	end
	return ctx
end

local function stepTeam(teamKey, ball, state, now)
	local ctx = buildContext(teamKey, ball)
	-- Ordre d'approche du ballon parmi les joueurs de champ, vrais joueurs compris
	local field = {}
	for _, point in ctx.squad do
		if not point.keeper then
			table.insert(field, point)
		end
	end
	local presser, second = nil, nil
	local humanFirst = nil
	for _, index in BotBrain.rankByDistance(field, ctx.ball) do
		local point = field[index]
		if point.human then
			humanFirst = humanFirst or (not presser and point) or nil
		elseif not presser then
			presser = point
		elseif not second then
			second = point
		end
	end
	-- Ballon libre qu'un vrai joueur du camp va prendre : on ne le lui vole pas
	if presser and humanFirst and not ctx.possession then
		if BotBrain.distance(humanFirst, ctx.ball) < BotBrain.distance(presser, ctx.ball) * 0.75 then
			presser, second = nil, nil
		end
	end

	local slotIndex = 0
	for _, bot in table.clone(active[teamKey]) do
		local body = bot.body
		local root = body and body.root
		if root and root.Parent then
			local keeper = deps.GoalkeeperManager.isKeeper(bot)
			if not keeper then
				slotIndex += 1
			end
			if root.Position.Y < Config.Field.Center.Y - 15 then
				local spot = toWorld({ x = -ctx.halfL * 0.5, z = 0 }, ctx.dir)
				body.model:PivotTo(CFrame.new(spot + Vector3.new(0, 2, 0)))
			elseif deps.RagdollManager.isRagdolled(bot) or paused then
				body.humanoid:Move(Vector3.zero)
			elseif state == "PenaltyKick" or state == "Penalty" then
				body.humanoid:Move(Vector3.zero)
				penalty(bot, ctx, root, now)
			elseif not IN_PLAY[state] then
				if state == "Goal" and bot.cheered ~= matchState:GetAttribute("Score" .. teamKey) then
					-- But de son équipe : il fête ça
					bot.cheered = matchState:GetAttribute("Score" .. teamKey)
					if bot.cheered > 0 and rng:NextNumber() < 0.7 then
						deps.ActionManager.pose(bot, rng:NextNumber() < 0.6 and "Poings" or "Avion")
					end
				end
				body.humanoid:Move(Vector3.zero)
				deps.MovementManager.setSprint(bot, false)
				face(bot, ctx.ballPosition)
			elseif keeper then
				keep(bot, ctx, root, now)
			else
				local slot = BotBrain.Slots[(slotIndex - 1) % #BotBrain.Slots + 1]
				local isPresser = presser ~= nil and presser.player == bot
				local isSecond = second ~= nil and second.player == bot and skill[teamKey] > 0.5
				fieldPlayer(bot, ctx, root, now, slot, isPresser, isSecond)
			end
		end
	end
end

function BotManager.init(dependencies)
	deps = dependencies
	matchState = ReplicatedStorage:WaitForChild("MatchState")
	folder = Instance.new("Folder")
	folder.Name = "URF_Bots"
	folder.Parent = workspace

	-- Touche PASSE sans le ballon : le coéquipier ordinateur te sert dès qu'il peut
	deps.BallManager.setPassCallHook(function(player)
		calledUntil[player] = os.clock() + 1.6
		local owner = deps.BallManager.getOwner()
		if owner and deps.TeamManager.isBot(owner) then
			owner.nextDecision = math.min(owner.nextDecision, os.clock() + 0.12)
		end
	end)

	task.spawn(function()
		local nextBalance = 0
		while true do
			task.wait(TICK)
			local ok, err = pcall(function()
				local now = os.clock()
				if now >= nextBalance then
					nextBalance = now + 1
					BotManager.balance()
				end
				local ball = deps.BallManager.getBall()
				local state = matchState:GetAttribute("State")
				if ball then
					for _, teamKey in TEAM_KEYS do
						if #active[teamKey] > 0 then
							stepTeam(teamKey, ball, state, now)
						end
					end
				end
			end)
			if not ok then
				warn("[BotManager] " .. tostring(err))
				task.wait(1)
			end
		end
	end)
end

return BotManager
