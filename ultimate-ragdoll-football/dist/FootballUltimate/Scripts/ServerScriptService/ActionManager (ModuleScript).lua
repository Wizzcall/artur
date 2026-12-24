--[[
	ActionManager (ModuleScript) — ServerScriptService/ActionManager
	Actions "corps" des joueurs, toutes validées et simulées par le serveur :

	  Tackle    → sans sprinter : tacle debout (SkillManager) ; en sprintant : glissade au sol : renverse l'adversaire touché, récupère le ballon
	  Dribble   → 4 gestes selon la direction (SkillManager)
	  Special   → geste spécial selon les attributs (SkillManager)
	  Dive      → plongeon (gardien ou tête plongeante) : dévie le ballon, compte les arrêts
	  Ragdoll   → se laisser tomber (et se relever plus tôt en réappuyant)
	  Celebrate → célébrations physiques (hors temps de jeu uniquement)

	Plus deux réactions automatiques :
	  Bump      → deux adversaires qui se percutent à pleine course : le plus lent tombe
	  (Le ballon frappé fort qui renverse un joueur est géré dans BallManager.)

	Le client envoie seulement : l'action + une direction de visée. Le serveur vérifie
	l'état du match, le cooldown, l'endurance, et calcule tout le reste.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Modules.Config)
local Poses = require(ReplicatedStorage.Modules.Poses)

local ActionManager = {}

local deps -- { Remotes, Security, RagdollManager, BallManager, MovementManager, TeamManager, PlayerStats,
-- PlayerAttributes, ProgressionManager, RefereeManager, GoalkeeperManager, SkillManager }

-- Raccourci : effet d'un attribut (low à 40 points, high à 99)
local function attr(player, id, low, high)
	return deps.PlayerAttributes.scale(player, id, low, high)
end
local matchState

local cooldowns = {} -- [player] = { [action] = os.clock() de fin }
local active = {} -- [player] = { kind, direction, windowEnd, hitVictims, ballDone, parts, teamKey }
local bumpCooldowns = {} -- ["idA:idB"] = os.clock() de fin
local bumpAccumulator = 0

local ALLOWED_STATES = {
	Tackle = { Playing = true, Overtime = true, Waiting = true, Training = true, FreePlay = true },
	Dribble = { Playing = true, Overtime = true, Waiting = true, Training = true, FreePlay = true },
	Special = { Playing = true, Overtime = true, Waiting = true, Training = true, FreePlay = true },
	Dive = {
		Playing = true,
		Overtime = true,
		Waiting = true,
		Penalty = true,
		PenaltyKick = true,
		Training = true,
		FreePlay = true,
	},
	Ragdoll = {
		Playing = true,
		Overtime = true,
		Waiting = true,
		Goal = true,
		FullTime = true,
		Training = true,
		FreePlay = true,
	},
	Emote = { Waiting = true },
	Celebrate = { Waiting = true, Goal = true, FullTime = true, Training = true, FreePlay = true },
}
local IN_PLAY = { Playing = true, Overtime = true }
local BUMP_STATES = { Playing = true, Overtime = true, Waiting = true, Training = true, FreePlay = true }
local BALL_TO_ME_COOLDOWN = { Training = 0.8, FreePlay = 4 }

local LEG_PART_NAMES = {
	LeftFoot = true,
	RightFoot = true,
	LeftLowerLeg = true,
	RightLowerLeg = true,
	LeftUpperLeg = true,
	RightUpperLeg = true,
	["Left Leg"] = true,
	["Right Leg"] = true,
	HumanoidRootPart = true,
}

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function isOnCooldown(player, action)
	local playerCooldowns = cooldowns[player]
	return playerCooldowns ~= nil and (playerCooldowns[action] or 0) > os.clock()
end

local function setCooldown(player, action, seconds)
	cooldowns[player] = cooldowns[player] or {}
	cooldowns[player][action] = os.clock() + seconds
end

local function notifyAll(kind, player)
	deps.Remotes.MatchNotify:FireAllClients("Action", { kind = kind, player = player.DisplayName })
end

-- Direction horizontale validée : visée client si valide, sinon regard du personnage
local function horizontalDirection(aim, root)
	local direction = nil
	if deps.Security.isFiniteVector3(aim) then
		local f = flat(aim)
		if f.Magnitude > 0.05 then
			direction = f.Unit
		end
	end
	if not direction then
		direction = flat(root.CFrame.LookVector)
		direction = direction.Magnitude > 0.05 and direction.Unit or Vector3.xAxis
	end
	return direction
end

local function collectParts(character, filter)
	local parts = {}
	for _, child in character:GetChildren() do
		if child:IsA("BasePart") and (not filter or filter[child.Name]) then
			table.insert(parts, child)
		end
	end
	return parts
end

-- Distance minimale (approx.) entre un point et les membres listés
local function closestDistance(parts, point)
	local best = math.huge
	for _, part in parts do
		if part.Parent then
			local d = (part.Position - point).Magnitude - math.max(part.Size.X, part.Size.Y, part.Size.Z) / 2
			if d < best then
				best = d
			end
		end
	end
	return best
end

---------------------------------------------------------------- Actions

local function startTackle(player, root)
	local cfg = Config.Actions.Tackle
	-- Défense : tacle moins coûteux
	if
		not deps.MovementManager.consumeStamina(player, math.floor(cfg.Stamina * attr(player, "Defense", 1.15, 0.8)))
	then
		return
	end
	setCooldown(player, "Tackle", cfg.Cooldown)

	local direction = flat(root.CFrame.LookVector)
	direction = direction.Magnitude > 0.05 and direction.Unit or Vector3.xAxis
	-- Garde un peu de l'élan de course
	local carried = flat(root.AssemblyLinearVelocity):Dot(direction)
	local speed = cfg.Speed + math.max(carried, 0) * 0.3
	local ok = deps.RagdollManager.ragdoll(
		player,
		direction * speed + Vector3.new(0, cfg.Lift, 0),
		nil,
		cfg.Duration,
		"Tackle"
	)
	if ok then
		player:SetAttribute("Tackles", (player:GetAttribute("Tackles") or 0) + 1) -- effet Glacier
		active[player] = {
			kind = "Tackle",
			direction = direction,
			windowEnd = os.clock() + cfg.Window,
			hitVictims = {},
			ballDone = false,
			parts = collectParts(player.Character, LEG_PART_NAMES),
			teamKey = deps.TeamManager.getTeamKey(player),
			hitRadius = cfg.HitRadius
				* attr(player, "Defense", 0.88, 1.14)
				* (deps.SkillManager.isActive(player, "Defenseur") and 1.4 or 1),
		}
	end
end

local function startDive(player, root, aim)
	local cfg = Config.Actions.Dive
	if not deps.MovementManager.consumeStamina(player, cfg.Stamina) then
		return
	end
	-- Gardien dans sa surface : plongeon plus rapide, plus long, récupération plus courte
	local keeper = deps.GoalkeeperManager ~= nil and deps.GoalkeeperManager.isKeeperInOwnArea(player)
	local gk = Config.Goalkeeper
	-- Réflexes : plongeon plus rapide, plus long, récupération plus courte
	setCooldown(
		player,
		"Dive",
		cfg.Cooldown * attr(player, "Reflexes", 1.15, 0.85) * (keeper and gk.DiveCooldownMultiplier or 1)
	)
	local diveSpeed = cfg.Speed * attr(player, "Reflexes", 0.9, 1.12) * (keeper and gk.DiveSpeedMultiplier or 1)

	local direction = horizontalDirection(aim, root)
	-- Le corps tourne sur le côté pendant le plongeon (plus spectaculaire, meilleure couverture)
	local spin = direction:Cross(Vector3.yAxis) * -3
	local ok = deps.RagdollManager.ragdoll(
		player,
		direction * diveSpeed + Vector3.new(0, cfg.Lift * attr(player, "Jump", 0.92, 1.08), 0),
		spin,
		cfg.Duration,
		"Dive"
	)
	if ok then
		active[player] = {
			kind = "Dive",
			direction = direction,
			windowEnd = os.clock() + cfg.Window,
			hitVictims = {},
			ballDone = false,
			parts = collectParts(player.Character),
			teamKey = deps.TeamManager.getTeamKey(player),
			ballReach = cfg.BallReach
				* attr(player, "Reflexes", 0.85, 1.18)
				* (keeper and gk.DiveReachMultiplier or 1)
				* (deps.SkillManager.isActive(player, "Mur") and 1.4 or 1),
		}
	end
end

local function toggleManualRagdoll(player, root)
	local cfg = Config.Ragdoll
	if deps.RagdollManager.isRagdolled(player) then
		-- Se relever plus tôt : seulement après un ragdoll volontaire
		if
			deps.RagdollManager.getReason(player) == "Manual"
			and deps.RagdollManager.getElapsed(player) >= cfg.ManualMinTime
		then
			deps.RagdollManager.recover(player)
		end
		return
	end
	if isOnCooldown(player, "Ragdoll") then
		return
	end
	setCooldown(player, "Ragdoll", cfg.ManualCooldown)
	local forward = flat(root.CFrame.LookVector)
	deps.RagdollManager.ragdoll(player, forward * 4 + Vector3.new(0, 2, 0), nil, cfg.ManualDuration, "Manual")
end

local function startCelebration(player, root, moveName)
	local cfg = Config.Actions.Celebrate
	local move = typeof(moveName) == "string" and cfg.Moves[moveName]
	if not move then
		return
	end
	-- Célébrations débloquées par niveau (cosmétique)
	if deps.ProgressionManager and not deps.ProgressionManager.ownsCelebration(player, moveName) then
		return
	end
	setCooldown(player, "Celebrate", cfg.Cooldown)
	if move.Pose then
		-- Célébration debout : les clients l'animent (MatchFX)
		ActionManager.pose(player, moveName)
		return
	end
	local forward = flat(root.CFrame.LookVector)
	forward = forward.Magnitude > 0.05 and forward.Unit or Vector3.xAxis
	local right = forward:Cross(Vector3.yAxis)
	local velocity = forward * move.Forward + Vector3.new(0, move.Up, 0)
	local spin = move.Spin ~= 0 and right * move.Spin or nil
	deps.RagdollManager.ragdoll(player, velocity, spin, cfg.Duration, "Celebrate")
end

-- Affiche une célébration debout. PoseCount change à chaque fois : la même peut être rejouée
function ActionManager.pose(player, moveName)
	local character = player.Character
	if character then
		character:SetAttribute("Pose", moveName)
		character:SetAttribute("PoseCount", (character:GetAttribute("PoseCount") or 0) + 1)
	end
end

-- Exécute l'action si l'état du match, la forme du joueur et les délais le permettent
local function perform(player, action, aim, extra)
	local state = matchState:GetAttribute("State")
	if not ALLOWED_STATES[action][state] then
		return
	end
	local _, _, root = deps.Security.getAliveCharacter(player)
	if not root or not deps.TeamManager.getTeamKey(player) then
		return
	end

	if action == "Ragdoll" then
		toggleManualRagdoll(player, root)
		return
	end
	if deps.RagdollManager.isRagdolled(player) or isOnCooldown(player, action) then
		return
	end

	if action == "Dribble" then
		deps.SkillManager.dribble(player, root, aim, extra)
	elseif action == "Special" then
		deps.SkillManager.special(player, root, aim, IN_PLAY[state] == true)
	elseif action == "Tackle" then
		local slide = player:GetAttribute("Sprinting") == true
		if deps.TeamManager.isBot(player) then
			slide = extra == "Slide"
		end
		if slide then
			startTackle(player, root)
		else
			deps.SkillManager.standTackle(player, root)
		end
	elseif action == "Dive" then
		startDive(player, root, aim)
	elseif action == "Emote" then
		-- Animation équipée, lue dans le profil : le client ne choisit pas laquelle
		local data = deps.DataManager.getData(player)
		local emote = data and data.Appearance and data.Appearance.Emote
		if Poses.exists(emote) then
			setCooldown(player, "Emote", 1)
			ActionManager.pose(player, emote)
		end
	elseif action == "Celebrate" then
		startCelebration(player, root, extra)
	end
end

-- Joueurs ordinateur : mêmes règles que les vrais joueurs
function ActionManager.botAction(bot, action, aim, extra)
	perform(bot, action, aim, extra)
end

local function onBodyAction(player, action, aim, extra)
	if not deps.Security.allow(player, "BodyAction", 4, 4) then
		return
	end
	if typeof(action) ~= "string" or not ALLOWED_STATES[action] then
		deps.Security.flag(player, "BodyAction: action invalide")
		return
	end
	if aim ~= nil and not deps.Security.isFiniteVector3(aim) then
		deps.Security.flag(player, "BodyAction: aim invalide")
		return
	end
	if extra ~= nil and (typeof(extra) ~= "string" or #extra > 20) then
		deps.Security.flag(player, "BodyAction: extra invalide")
		return
	end

	perform(player, action, aim, extra)
end

---------------------------------------------------------------- Détections (Heartbeat)

-- Faute éventuelle d'un contact (tacle ou charge), signalée à l'arbitrage
local function reportContactFoul(kind, offender, victim, victimRoot, direction, ballWon)
	if not deps.RefereeManager or not victimRoot then
		return
	end
	-- Obstruction : contact sur le gardien dans sa surface
	if deps.GoalkeeperManager and deps.GoalkeeperManager.isKeeperInOwnArea(victim) then
		deps.RefereeManager.report({
			type = "Obstruction",
			offender = offender,
			victim = victim,
			position = victimRoot.Position,
		})
		return
	end
	local ball = deps.BallManager.getBall()
	local ballDistance = ball and (ball.Position - victimRoot.Position).Magnitude or math.huge
	if kind == "Tackle" then
		local facing = flat(victimRoot.CFrame.LookVector)
		local fromBehind = facing.Magnitude > 0.1 and facing.Unit:Dot(direction) > Config.Fouls.TackleBehindDot
		local late = not ballWon and ballDistance > Config.Fouls.TackleLateDistance
		if fromBehind or late then
			deps.RefereeManager.report({
				type = "Tackle",
				offender = offender,
				victim = victim,
				position = victimRoot.Position,
				fromBehind = fromBehind,
			})
		end
	elseif kind == "Charge" and ballDistance > Config.Fouls.ChargeBallDistance then
		deps.RefereeManager.report({
			type = "Charge",
			offender = offender,
			victim = victim,
			position = victimRoot.Position,
		})
	end
end

local function knockVictim(tackler, victim, direction, ballWon)
	local cfg = Config.Actions.Tackle
	-- Analyse AVANT le ragdoll (orientation de la victime au moment du contact)
	local _, _, victimRoot = deps.Security.getAliveCharacter(victim)
	if victimRoot then
		reportContactFoul("Tackle", tackler, victim, victimRoot, direction, ballWon)
	end
	if deps.SkillManager.isActive(victim, "Defenseur") then
		return -- impossible à renverser (la faute éventuelle reste sifflée)
	end
	local push = direction * cfg.VictimKnock + Vector3.new(0, cfg.VictimLift, 0)
	-- Équilibre de la victime : se relève plus vite
	local duration = cfg.VictimDuration * attr(victim, "Balance", 1.12, 0.82)
	if deps.RagdollManager.ragdoll(victim, push, nil, duration, "Tackled") then
		deps.PlayerStats.increment(tackler, "Tacles")
		notifyAll("Tackle", tackler)
	end
end

local function updateTackle(player, data, ball)
	local cfg = Config.Actions.Tackle
	local centerPart = data.parts[1]
	if not centerPart then
		return
	end

	-- Ballon joué en premier ? (un tacle qui prend le ballon avant l'adversaire est régulier)
	if not data.ballDone and ball and closestDistance(data.parts, ball.Position) <= cfg.BallRadius then
		data.ballDone = true
		deps.BallManager.applyTouch(player, data.direction * cfg.BallSpeed + Vector3.new(0, 6, 0), "Tackle")
	end

	-- Adversaires touchés par les jambes du tacleur
	for _, other in deps.TeamManager.getEveryone() do
		if other ~= player and not data.hitVictims[other] then
			local otherTeam = deps.TeamManager.getTeamKey(other)
			if otherTeam and otherTeam ~= data.teamKey and not deps.RagdollManager.isRagdolled(other) then
				local _, _, otherRoot = deps.Security.getAliveCharacter(other)
				if otherRoot and closestDistance(data.parts, otherRoot.Position) <= data.hitRadius then
					data.hitVictims[other] = true
					knockVictim(player, other, data.direction, data.ballDone)
				end
			end
		end
	end
end

local function updateDive(player, data, ball)
	if data.ballDone or not ball then
		return
	end
	local cfg = Config.Actions.Dive
	local radius = Config.Ball.Diameter / 2
	if closestDistance(data.parts, ball.Position) > radius + data.ballReach then
		return
	end
	data.ballDone = true

	-- Gardien dans sa surface : il attrape le ballon si la frappe n'est pas trop puissante
	if deps.GoalkeeperManager and deps.GoalkeeperManager.tryCatch(player) then
		return
	end

	local attackDir = Config.Teams[data.teamKey].AttackDirection
	local incoming = ball.AssemblyLinearVelocity
	local ownGoalX = Config.Field.Center.X - attackDir * Config.Field.Length / 2

	-- Arrêt : le ballon filait vers notre but, assez vite, près de notre but
	local towardOwnGoal = -incoming.X * attackDir
	local nearOwnGoal = math.abs(ball.Position.X - ownGoalX) <= cfg.SaveMaxDistance
	local isSave = towardOwnGoal >= cfg.SaveMinSpeed and nearOwnGoal

	-- Déviation : vers l'avant (sens d'attaque) mélangée à la direction du plongeon
	local outward = (Vector3.new(attackDir, 0, 0) * 0.7 + data.direction * 0.5)
	outward = outward.Magnitude > 0.05 and outward.Unit or Vector3.new(attackDir, 0, 0)
	local speed = math.clamp(incoming.Magnitude * 0.55, cfg.DeflectMinSpeed, cfg.DeflectMaxSpeed)
	local touched = deps.BallManager.applyTouch(
		player,
		outward * speed + Vector3.new(0, cfg.DeflectLift, 0),
		isSave and "Save" or "Dive"
	)

	if touched and isSave and IN_PLAY[matchState:GetAttribute("State")] then
		deps.PlayerStats.increment(player, "Arrêts")
		notifyAll("Save", player)
	end
end

local function updateBumps()
	local cfg = Config.Actions.Bump
	local now = os.clock()
	local list = {}
	for _, player in deps.TeamManager.getEveryone() do
		local teamKey = deps.TeamManager.getTeamKey(player)
		local _, _, root = deps.Security.getAliveCharacter(player)
		if teamKey and root and not deps.RagdollManager.isRagdolled(player) then
			table.insert(list, { player = player, root = root, teamKey = teamKey })
		end
	end

	for i = 1, #list do
		for j = i + 1, #list do
			local a, b = list[i], list[j]
			if a.teamKey ~= b.teamKey then
				local offset = flat(b.root.Position - a.root.Position)
				local distance = offset.Magnitude
				if distance > 0.1 and distance <= cfg.Radius then
					local normal = offset.Unit -- de A vers B
					local va = flat(a.root.AssemblyLinearVelocity)
					local vb = flat(b.root.AssemblyLinearVelocity)
					local closing = (va - vb):Dot(normal)
					local key = a.player.UserId < b.player.UserId and (a.player.UserId .. ":" .. b.player.UserId)
						or (b.player.UserId .. ":" .. a.player.UserId)
					if closing >= cfg.MinClosingSpeed * 0.9 and (bumpCooldowns[key] or 0) <= now then
						bumpCooldowns[key] = now + cfg.PairCooldown
						-- Celui qui arrive le moins fort (vitesse × équilibre) tombe
						local aScore = va:Dot(normal) * attr(a.player, "Balance", 0.85, 1.2)
						local bScore = -vb:Dot(normal) * attr(b.player, "Balance", 0.85, 1.2)
						local victim, push
						if aScore >= bScore then
							victim, push = b, normal
						else
							victim, push = a, -normal
						end
						-- Un joueur très stable demande un choc plus violent pour tomber
						local threshold = cfg.MinClosingSpeed * attr(victim.player, "Balance", 0.9, 1.2)
						if closing >= threshold and not deps.SkillManager.isActive(victim.player, "Defenseur") then
							-- Charge irrégulière : l'attaquant arrive bien plus vite sur un adversaire sans ballon
							local attacker = victim == b and a or b
							local attackerSpeed = victim == b and va:Dot(normal) or -vb:Dot(normal)
							local victimSpeed = victim == b and -vb:Dot(normal) or va:Dot(normal)
							if attackerSpeed >= math.max(victimSpeed, 1) * Config.Fouls.ChargeMinSpeedRatio then
								reportContactFoul("Charge", attacker.player, victim.player, victim.root, push, false)
							end
							deps.RagdollManager.ragdoll(
								victim.player,
								push * closing * cfg.Knock + Vector3.new(0, cfg.Lift, 0),
								nil,
								cfg.Duration * attr(victim.player, "Balance", 1.15, 0.8),
								"Bump"
							)
						end
					end
				end
			end
		end
	end
end

function ActionManager.step(dt)
	local now = os.clock()
	local ball = deps.BallManager.getBall()
	local ballActive = ball and not ball.Anchored and deps.BallManager.areKicksEnabled()

	for player, data in active do
		if now > data.windowEnd or not deps.RagdollManager.isRagdolled(player) or not player.Parent then
			active[player] = nil
		elseif data.kind == "Tackle" then
			updateTackle(player, data, ballActive and ball or nil)
		elseif data.kind == "Dive" then
			updateDive(player, data, ballActive and ball or nil)
		end
	end

	bumpAccumulator += dt
	if bumpAccumulator >= 0.1 then
		bumpAccumulator = 0
		if BUMP_STATES[matchState:GetAttribute("State")] then
			updateBumps()
		end
	end
end

function ActionManager.init(dependencies)
	deps = dependencies
	matchState = ReplicatedStorage:WaitForChild("MatchState")
	deps.Remotes.BodyAction.OnServerEvent:Connect(onBodyAction)

	-- Entraînement / Free Play : touche ACTION = le ballon revient devant soi
	-- Les autres demandes règlent l'entraînement (défenseurs, obstacles) : TrainingManager
	deps.Remotes.TrainingAction.OnServerEvent:Connect(function(player, action, value)
		if action ~= "BallToMe" then
			if
				deps.Security.allow(player, "TrainingSetup", 6, 10)
				and not deps.TrainingManager.request(player, action, value)
			then
				deps.Security.flag(player, "TrainingAction: demande invalide")
			end
			return
		end
		if not deps.Security.allow(player, "TrainingAction", 2, 3) then
			return
		end
		local cooldown = BALL_TO_ME_COOLDOWN[matchState:GetAttribute("State")]
		if not cooldown or isOnCooldown(player, "BallToMe") then
			return
		end
		local _, _, root = deps.Security.getAliveCharacter(player)
		if root and not deps.RagdollManager.isRagdolled(player) then
			setCooldown(player, "BallToMe", cooldown)
			deps.BallManager.placeInFrontOf(root)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		cooldowns[player] = nil
		active[player] = nil
		for key in bumpCooldowns do
			if string.find(key, tostring(player.UserId), 1, true) then
				bumpCooldowns[key] = nil
			end
		end
	end)
end

return ActionManager
