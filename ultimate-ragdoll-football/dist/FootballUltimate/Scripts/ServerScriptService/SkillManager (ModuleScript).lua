--[[
	SkillManager (ModuleScript) — ServerScriptService/SkillManager
	Dribbles, tacle debout et geste spécial, décidés par le serveur (appelé par ActionManager, qui a déjà
	vérifié le débit, les types, l'état du match et que le joueur est debout).
	Attributs publiés sur le joueur pour l'interface et les animations (SkillFX, HUD) :
	  SkillMove ("id#compteur"), SpecialId, SpecialReadyAt, SpecialActive
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProgressionDefinitions = require(ReplicatedStorage.Modules.ProgressionDefinitions)
local SkillDefinitions = require(ReplicatedStorage.Modules.SkillDefinitions)

local SkillManager = {}

local deps -- { BallManager, MovementManager, RagdollManager, TeamManager, PlayerStats, PlayerAttributes, DataManager, RefereeManager, Remotes }
local evadeUntil = {} -- [player] = os.clock()
local cooldowns = {} -- [player] = { Dribble, StandTackle }
local moveCounter = 0

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function unit(v, fallback)
	v = flat(v)
	return v.Magnitude > 0.05 and v.Unit or fallback
end

local function ready(player, action, seconds)
	cooldowns[player] = cooldowns[player] or {}
	if (cooldowns[player][action] or 0) > os.clock() then
		return false
	end
	cooldowns[player][action] = os.clock() + seconds
	return true
end

local function publishMove(player, id)
	moveCounter += 1
	player:SetAttribute("SkillMove", id .. "#" .. moveCounter)
end

local function toast(player, kind, name)
	deps.Remotes.MatchNotify:FireClient(player, "Skill", { kind = kind, name = name })
end

function SkillManager.isEvading(player)
	return (evadeUntil[player] or 0) > os.clock()
end

function SkillManager.isActive(player, specialId)
	return player:GetAttribute("SpecialActive") == specialId
end

---------------------------------------------------------------- Dribble

function SkillManager.dribble(player, root, aim, direction)
	local cfg = SkillDefinitions.Dribble
	if not SkillDefinitions.Directions[direction] or not deps.BallManager.canPlay(player, root) then
		return
	end
	local data = deps.DataManager.getData(player)
	local equipped = data and data.Appearance and data.Appearance.Dribbles
	local id, move = SkillDefinitions.resolveDribble(equipped, direction, function(moveId)
		return data ~= nil and ProgressionDefinitions.owns(data, "Dribbles", moveId)
	end)
	if not ready(player, "Dribble", cfg.Cooldown) or not deps.MovementManager.consumeStamina(player, cfg.Stamina) then
		return
	end

	-- Repère de la caméra : avant, droite → direction du geste
	local forward = unit(aim or root.CFrame.LookVector, Vector3.xAxis)
	local right = Vector3.new(-forward.Z, 0, forward.X)
	local along = direction == "Left" and -right
		or direction == "Right" and right
		or direction == "Back" and -forward
		or forward
	local run = direction == "Still" and 0 or flat(root.AssemblyLinearVelocity).Magnitude * 0.8

	evadeUntil[player] = os.clock() + cfg.Evade
	publishMove(player, id)
	deps.MovementManager.boost(player, cfg.Boost, cfg.BoostTime, false)

	local function strike()
		deps.BallManager.applyTouch(player, along * (run + move.along) + Vector3.new(0, move.up, 0), "Dribble")
	end
	if move.feint then
		deps.BallManager.applyTouch(player, along * (run * 0.6 + move.feint.along), "Dribble")
		task.delay(move.feint.delay, function()
			-- Le ballon a pu être pris entre-temps : le geste ne va pas le rechercher
			local touch = deps.BallManager.getTouches()
			if root.Parent and touch and touch.player == player and deps.BallManager.canPlay(player, root) then
				strike()
			end
		end)
	else
		strike()
	end
end

---------------------------------------------------------------- Tacle debout

local function policyActive()
	local state = ReplicatedStorage:FindFirstChild("MatchState")
	return state ~= nil and state:GetAttribute("FoulPolicy") ~= "Off"
end

function SkillManager.standTackle(player, root)
	local cfg = SkillDefinitions.StandTackle
	if
		not ready(player, "StandTackle", cfg.Cooldown) or not deps.MovementManager.consumeStamina(player, cfg.Stamina)
	then
		return
	end
	publishMove(player, "StandTackle")
	local strong = SkillManager.isActive(player, "Defenseur")
	local range = cfg.Range * (strong and SkillDefinitions.Specials.Defenseur.reach or 1)
	if not deps.BallManager.canPlay(player, root, range) then
		return
	end
	local forward = unit(root.CFrame.LookVector, Vector3.xAxis)
	local toBall = flat(deps.BallManager.getBall().Position - root.Position)
	if toBall.Magnitude > 2 and toBall.Unit:Dot(forward) < 0.2 then
		return -- ballon dans le dos
	end

	local touch = deps.BallManager.getTouches()
	local owner = deps.BallManager.getOwner() or touch and touch.player
	local opponent = owner
		and owner ~= player
		and deps.TeamManager.getTeamKey(owner) ~= deps.TeamManager.getTeamKey(player)
	if opponent and SkillManager.isEvading(owner) and not strong then
		deps.MovementManager.boost(player, cfg.MissSlow, cfg.MissTime, false)
		toast(player, "Dodged")
		toast(owner, "Dodge")
		return
	end
	-- Dans le dos du porteur : faute, sans récupération du ballon
	local victimRoot = opponent and owner.Character and owner.Character:FindFirstChild("HumanoidRootPart")
	if victimRoot and deps.BallManager.getOwner() == owner and policyActive() then
		if unit(victimRoot.CFrame.LookVector, forward):Dot(forward) > cfg.BehindDot then
			deps.RagdollManager.ragdoll(owner, forward * 14 + Vector3.new(0, 6, 0), nil, 0.9, "Tackle")
			deps.RefereeManager.report({
				type = "Tackle",
				offender = player,
				victim = owner,
				position = victimRoot.Position,
			})
			return
		end
	end
	deps.BallManager.applyTouch(player, forward * cfg.BallSpeed + Vector3.new(0, 1, 0), "Tackle")
	deps.BallManager.blockDribble(player, 0) -- le tacleur peut repartir balle au pied aussitôt
	if opponent then
		deps.BallManager.blockDribble(owner, cfg.VictimBlock)
		deps.PlayerStats.increment(player, "Tacles")
		toast(player, "Steal")
	end
end

---------------------------------------------------------------- Geste spécial

local function currentSpecial(player)
	return SkillDefinitions.getSpecial(deps.PlayerAttributes.get(player), player:GetAttribute("Role") == "Goalkeeper")
end

function SkillManager.special(player, root, aim, inPlay)
	local now = workspace:GetServerTimeNow()
	if (player:GetAttribute("SpecialReadyAt") or math.huge) > now then
		return
	end
	local id = currentSpecial(player)
	local special = SkillDefinitions.Specials[id]

	if id == "Retourne" then
		if not deps.BallManager.canPlay(player, root, special.range, 12) then
			toast(player, "NeedBall") -- rien n'est consommé
			return
		end
		local direction = unit(aim or root.CFrame.LookVector, Vector3.xAxis)
		local right = Vector3.new(-direction.Z, 0, direction.X)
		local power = deps.PlayerAttributes.scale(player, "Power", 0.92, 1.08)
		deps.RagdollManager.ragdoll(player, Vector3.new(0, 26, 0), right * 9, special.duration, "Special")
		deps.BallManager.applyTouch(
			player,
			direction * special.ballSpeed * power + Vector3.new(0, special.ballLift, 0),
			"Bicycle"
		)
		if inPlay then
			deps.PlayerStats.increment(player, "Tirs")
		end
	elseif id == "Vitesse" then
		deps.MovementManager.boost(player, special.boost, special.duration, true)
	end

	player:SetAttribute("SpecialReadyAt", now + SkillDefinitions.SpecialCooldown)
	player:SetAttribute("SpecialActive", id)
	toast(player, "Special", special.name)
	task.delay(special.duration, function()
		if player.Parent and player:GetAttribute("SpecialActive") == id then
			player:SetAttribute("SpecialActive", nil)
		end
	end)
end

function SkillManager.init(dependencies)
	deps = dependencies

	Players.PlayerRemoving:Connect(function(player)
		evadeUntil[player] = nil
		cooldowns[player] = nil
	end)
	-- Le geste suit le profil et le poste du joueur (modifiables à tout moment)
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				player:SetAttribute("SpecialId", currentSpecial(player))
				if not player:GetAttribute("SpecialReadyAt") then
					local first = workspace:GetServerTimeNow() + SkillDefinitions.SpecialFirstDelay
					player:SetAttribute("SpecialReadyAt", first)
				end
			end
			task.wait(1)
		end
	end)
end

return SkillManager
