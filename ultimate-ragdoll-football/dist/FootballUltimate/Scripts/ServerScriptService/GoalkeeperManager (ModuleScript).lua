--[[
	GoalkeeperManager (ModuleScript) — ServerScriptService/GoalkeeperManager
	Rôle de gardien de but (attribut joueur "Role" = "Goalkeeper"), un par équipe :
	  - choisi par le joueur (bouton du HUD) si la place est libre
	  - sinon désigné automatiquement au coup d'envoi à partir de 3 joueurs par équipe
	    (le joueur qui a les meilleurs Réflexes)
	Pouvoirs, uniquement DANS SA SURFACE DE RÉPARATION :
	  - attraper le ballon (debout ou en plongeon) s'il n'est pas trop puissant
	    → règle de la passe en retrait : pas de prise en main sur une passe ou un tir d'un coéquipier
	  - garder le ballon en main 6 s max, puis relancer (PASSE = à la main, TIR = dégagement +15 %)
	  - plongeon plus rapide, plus long, récupération plus courte ; main autorisée (pas de faute)
	Sortir de sa surface ballon en main = le ballon tombe au sol.
	Tout est décidé par le serveur ; la tenue du gardien change de couleur (AppearanceManager).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Modules.Config)
local FoulDefinitions = require(ReplicatedStorage.Modules.FoulDefinitions)

local GoalkeeperManager = {}

local deps -- { Remotes, Security, TeamManager, BallManager, RagdollManager, PlayerAttributes, PlayerStats }
local matchState
local held = nil -- { keeper, since }
local releasedAt = setmetatable({}, { __mode = "k" }) -- [gardien] = dernier lâcher volontaire
local boostNextKickBy = nil

local IN_PLAY = { Playing = true, Overtime = true, Waiting = true, Training = true }

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

function GoalkeeperManager.fieldDims()
	local f = Config.Field
	return {
		centerX = f.Center.X,
		centerZ = f.Center.Z,
		length = f.Length,
		width = f.Width,
		penaltyDepth = f.PenaltyAreaDepth,
		penaltyWidth = f.PenaltyAreaWidth,
	}
end

function GoalkeeperManager.isKeeper(player)
	return player:GetAttribute("Role") == "Goalkeeper"
end

function GoalkeeperManager.getKeeper(teamKey)
	for _, player in deps.TeamManager.getSquad(teamKey) do
		if GoalkeeperManager.isKeeper(player) then
			return player
		end
	end
	return nil
end

-- Position dans la surface de réparation de SON équipe
function GoalkeeperManager.isInOwnArea(player, position)
	local teamKey = deps.TeamManager.getTeamKey(player)
	if not teamKey then
		return false
	end
	if not position then
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root then
			return false
		end
		position = root.Position
	end
	return FoulDefinitions.isInOwnPenaltyArea(
		position.X,
		position.Z,
		Config.Teams[teamKey].AttackDirection,
		GoalkeeperManager.fieldDims()
	)
end

function GoalkeeperManager.isKeeperInOwnArea(player)
	return GoalkeeperManager.isKeeper(player) and GoalkeeperManager.isInOwnArea(player)
end

local function setRole(player, role)
	if player:GetAttribute("Role") ~= role then
		player:SetAttribute("Role", role)
	end
end

function GoalkeeperManager.setKeeper(teamKey, player)
	local current = GoalkeeperManager.getKeeper(teamKey)
	if current and current ~= player then
		setRole(current, "Field")
	end
	if player then
		setRole(player, "Goalkeeper")
		if not deps.TeamManager.isBot(player) then
			deps.Remotes.MatchNotify:FireAllClients("Keeper", { player = player.DisplayName, team = teamKey })
		end
	end
end

---------------------------------------------------------------- Ballon en main

local function releaseHeld(velocity)
	if not held then
		return
	end
	releasedAt[held.keeper] = os.clock()
	held = nil
	if deps.BallManager.getHolder() then
		deps.BallManager.release(velocity or Vector3.zero)
	end
end

local function isSave(keeper)
	local teamKey = deps.TeamManager.getTeamKey(keeper)
	local ball = deps.BallManager.getBall()
	if not teamKey or not ball then
		return false
	end
	local attackDir = Config.Teams[teamKey].AttackDirection
	local towardOwnGoal = -ball.AssemblyLinearVelocity.X * attackDir
	return towardOwnGoal >= Config.Actions.Dive.SaveMinSpeed
end

-- Tente une prise en main (debout ou en plongeon). Renvoie true si le ballon est attrapé.
function GoalkeeperManager.tryCatch(keeper)
	if held or releasedAt[keeper] and os.clock() - releasedAt[keeper] < 1 then
		return false -- il vient de relancer : il ne reprend pas son propre ballon
	end
	if not GoalkeeperManager.isKeeperInOwnArea(keeper) then
		return false
	end
	local ball = deps.BallManager.getBall()
	if not ball or ball.Anchored or not deps.BallManager.areKicksEnabled() then
		return false
	end
	if ball.AssemblyLinearVelocity.Magnitude > Config.Goalkeeper.CatchMaxSpeed then
		return false -- trop puissant : seulement repoussé (physique / plongeon)
	end
	-- Passe en retrait : pas de prise en main sur une frappe volontaire d'un coéquipier
	local last = deps.BallManager.getTouches()
	if last and last.player and last.player ~= keeper and last.teamKey == deps.TeamManager.getTeamKey(keeper) then
		if last.kind == "Pass" or last.kind == "Shot" or last.kind == "Volley" or last.kind == "Header" then
			return false
		end
	end

	local save = isSave(keeper)
	held = { keeper = keeper, since = os.clock() }
	deps.BallManager.hold(keeper)
	if
		save
		and IN_PLAY[matchState:GetAttribute("State")]
		and matchState:GetAttribute("State") ~= "Waiting"
		and matchState:GetAttribute("State") ~= "Training"
	then
		deps.PlayerStats.increment(keeper, "Arrêts")
		deps.Remotes.MatchNotify:FireAllClients("Action", { kind = "Save", player = keeper.DisplayName })
	end
	deps.Remotes.notify(keeper, "KeeperHolding", { seconds = Config.Goalkeeper.HoldMax })
	return true
end

-- Appelé par BallManager avant chaque frappe : le gardien qui tient le ballon le relâche pour frapper
local function onPreKick(player)
	if held and held.keeper == player then
		boostNextKickBy = player
		releaseHeld(Vector3.zero)
	end
end

function GoalkeeperManager.step()
	local state = matchState:GetAttribute("State")
	if held then
		local keeper = held.keeper
		local character = keeper.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local lost = not keeper.Parent
			or not root
			or deps.BallManager.getHolder() ~= keeper
			-- Au sol après son propre plongeon, il garde le ballon ; renversé par autre chose, il le lâche
			or (deps.RagdollManager.isRagdolled(keeper) and deps.RagdollManager.getReason(keeper) ~= "Dive")
			or not GoalkeeperManager.isInOwnArea(keeper)
			or not IN_PLAY[state]
		if lost then
			-- Le ballon tombe devant lui
			held = nil
			if deps.BallManager.getHolder() == keeper then
				local forward = root and flat(root.CFrame.LookVector) or Vector3.zero
				deps.BallManager.release(forward * 6)
			end
			return
		end
		if os.clock() - held.since > Config.Goalkeeper.HoldMax then
			releaseHeld(flat(root.CFrame.LookVector) * 8 + Vector3.new(0, 4, 0))
			return
		end
		if deps.RagdollManager.isRagdolled(keeper) then
			-- Plongeon : le ballon reste plaqué contre le corps
			deps.BallManager.moveHeld(CFrame.new(root.Position + Vector3.new(0, 1.2, 0)))
		else
			deps.BallManager.moveHeld(root.CFrame * CFrame.new(0, 0.6, -2.4))
		end
		return
	end

	if not IN_PLAY[state] or state == "Waiting" then
		return
	end
	-- Prise en main debout : ballon à portée du gardien dans sa surface
	local ball = deps.BallManager.getBall()
	if not ball or ball.Anchored then
		return
	end
	for _, teamKey in { "Home", "Away" } do
		local keeper = GoalkeeperManager.getKeeper(teamKey)
		if keeper and not deps.RagdollManager.isRagdolled(keeper) then
			local root = keeper.Character and keeper.Character:FindFirstChild("HumanoidRootPart")
			if root and (ball.Position - root.Position).Magnitude <= Config.Goalkeeper.CatchRadius then
				if GoalkeeperManager.tryCatch(keeper) then
					return
				end
			end
		end
	end
end

---------------------------------------------------------------- Désignation

-- Au coup d'envoi : retire les rôles devenus invalides, désigne un gardien si besoin
function GoalkeeperManager.ensureKeepers(mode)
	for _, player in deps.TeamManager.getEveryone() do
		if GoalkeeperManager.isKeeper(player) and not deps.TeamManager.getTeamKey(player) then
			setRole(player, "Field")
		end
	end
	for _, teamKey in { "Home", "Away" } do
		local players = deps.TeamManager.getSquad(teamKey)
		local keepers = {}
		for _, player in players do
			if GoalkeeperManager.isKeeper(player) then
				table.insert(keepers, player)
			end
		end
		-- Un seul gardien par équipe (un vrai joueur passe avant l'ordinateur)
		table.sort(keepers, function(a, b)
			return not deps.TeamManager.isBot(a) and deps.TeamManager.isBot(b)
		end)
		for index = 2, #keepers do
			setRole(keepers[index], "Field")
		end
		if
			#keepers == 0
			and mode
			and mode.ruleset == "Standard"
			and #players >= Config.Goalkeeper.AutoAssignMinTeamSize
		then
			local best, bestReflexes = nil, -1
			for _, player in players do
				local reflexes = deps.PlayerAttributes.get(player).Reflexes or 0
				if deps.TeamManager.isBot(player) then
					reflexes += 1000 -- l'ordinateur garde le but : les vrais joueurs jouent devant
				end
				if reflexes > bestReflexes then
					best, bestReflexes = player, reflexes
				end
			end
			GoalkeeperManager.setKeeper(teamKey, best)
		end
	end
end

function GoalkeeperManager.clearHold()
	held = nil
end

local function onRequestRole(player, role)
	if not deps.Security.allow(player, "RequestRole", 0.5, 2) then
		return
	end
	if role ~= "Goalkeeper" and role ~= "Field" then
		deps.Security.flag(player, "RequestRole: rôle invalide")
		return
	end
	local teamKey = deps.TeamManager.getTeamKey(player)
	local function reply(message)
		deps.Remotes.MatchNotify:FireClient(
			player,
			"RoleResult",
			{ message = message, role = player:GetAttribute("Role") }
		)
	end
	if not teamKey then
		return reply("Entre sur le terrain pour choisir ton poste")
	end
	if role == "Field" then
		if held and held.keeper == player then
			releaseHeld(Vector3.zero)
		end
		setRole(player, "Field")
		return reply("Tu joues joueur de champ")
	end
	local current = GoalkeeperManager.getKeeper(teamKey)
	if current and current ~= player and not deps.TeamManager.isBot(current) then
		return reply(current.DisplayName .. " est déjà gardien")
	end
	GoalkeeperManager.setKeeper(teamKey, player)
	reply("Tu es gardien : attrape le ballon dans ta surface !")
end

function GoalkeeperManager.init(dependencies)
	deps = dependencies
	matchState = ReplicatedStorage:WaitForChild("MatchState")
	deps.Remotes.RequestRole.OnServerEvent:Connect(onRequestRole)
	deps.BallManager.setPreKickHook(onPreKick)

	-- Dégagement plus puissant juste après une prise en main
	deps.BallManager.onKicked(function(player)
		if boostNextKickBy == player then
			boostNextKickBy = nil
			local ball = deps.BallManager.getBall()
			if ball and not ball.Anchored then
				ball.AssemblyLinearVelocity *= Config.Goalkeeper.PuntBoost
			end
		end
	end)

	local function onPlayer(player)
		if player:GetAttribute("Role") == nil then
			player:SetAttribute("Role", "Field")
		end
		player:GetPropertyChangedSignal("Team"):Connect(function()
			if GoalkeeperManager.isKeeper(player) and not deps.TeamManager.getTeamKey(player) then
				setRole(player, "Field")
			end
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		if held and held.keeper == player then
			held = nil
		end
	end)
end

return GoalkeeperManager
