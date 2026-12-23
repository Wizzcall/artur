--[[
	MovementManager (ModuleScript) — ServerScriptService/MovementManager
	Vitesse, sprint et endurance calculés par le serveur.
	Attributs utilisés : Vitesse, Accélération (montée progressive au sprint), Détente (saut), Endurance.
	Le client demande seulement "je veux sprinter / je ne veux plus".
	L'endurance est répliquée via l'attribut "Stamina" du joueur (lu par le HUD).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Modules.Config)

local MovementManager = {}

local TICK = 0.1
local Security, PlayerAttributes
local frozen = false
local states = {} -- [player] = { stamina, wantsSprint, exhausted, lastSprintTime, locked }

local function jumpPowerFor(player)
	return Config.Movement.JumpPower * PlayerAttributes.scale(player, "Jump", 0.92, 1.1)
end

local function applyToHumanoid(humanoid, walkSpeed, jumpPower)
	humanoid.UseJumpPower = true
	humanoid.WalkSpeed = walkSpeed
	humanoid.JumpPower = frozen and 0 or jumpPower
end

local function newState(player)
	local cfg = Config.Movement
	states[player] = {
		stamina = cfg.MaxStamina,
		wantsSprint = false,
		exhausted = false,
		lastSprintTime = 0,
		currentSpeed = cfg.WalkSpeed,
	}
	player:SetAttribute("Stamina", cfg.MaxStamina)
	player:SetAttribute("Sprinting", false)
end

local function setupPlayer(player)
	local cfg = Config.Movement
	newState(player)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid then
			applyToHumanoid(humanoid, frozen and 0 or cfg.WalkSpeed, jumpPowerFor(player))
		end
	end)
end

local function update()
	local cfg = Config.Movement
	local now = os.clock()
	for player, state in states do
		local _, humanoid, root = Security.getAliveCharacter(player)
		if humanoid then
			local moving = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude > 2

			if state.exhausted and state.stamina >= cfg.MinStaminaToSprint then
				state.exhausted = false
			end
			local sprinting = not frozen and state.wantsSprint and not state.exhausted and moving

			-- Effets des attributs
			local walkSpeed = cfg.WalkSpeed * PlayerAttributes.scale(player, "Speed", 0.94, 1.06)
			local sprintSpeed = cfg.SprintSpeed * PlayerAttributes.scale(player, "Speed", 0.93, 1.07)
			local acceleration = PlayerAttributes.scale(player, "Acceleration", 15, 60) -- studs/s gagnés par seconde
			local drain = cfg.SprintDrain * PlayerAttributes.scale(player, "Stamina", 1.18, 0.84)
			local regen = cfg.StaminaRegen * PlayerAttributes.scale(player, "Stamina", 0.85, 1.18)
			local jumpPower = jumpPowerFor(player)
			-- Accélération ou ralentissement temporaire (dribble, geste spécial, tacle esquivé)
			local boosted = state.boost and now < state.boost.expires
			if boosted then
				walkSpeed *= state.boost.multiplier
				sprintSpeed *= state.boost.multiplier
				drain = state.boost.freeStamina and 0 or drain
			end

			if sprinting then
				state.stamina = math.max(0, state.stamina - drain * TICK)
				state.lastSprintTime = now
				if state.stamina <= 0 then
					state.exhausted = true
					sprinting = false
				end
			elseif now - state.lastSprintTime >= cfg.RegenDelay then
				state.stamina = math.min(cfg.MaxStamina, state.stamina + regen * TICK)
			end

			-- Accélération : la vitesse de sprint est atteinte progressivement
			if sprinting then
				state.currentSpeed = boosted and sprintSpeed
					or math.min(sprintSpeed, math.max(state.currentSpeed, walkSpeed) + acceleration * TICK)
			else
				state.currentSpeed = walkSpeed
			end

			local speed = (frozen or state.locked) and 0 or state.currentSpeed
			local expectedJump = frozen and 0 or jumpPower
			if math.abs(humanoid.WalkSpeed - speed) > 0.05 or math.abs(humanoid.JumpPower - expectedJump) > 0.05 then
				applyToHumanoid(humanoid, speed, jumpPower)
			end

			-- Valeur entière : limite le trafic réseau
			local rounded = math.floor(state.stamina + 0.5)
			if player:GetAttribute("Stamina") ~= rounded then
				player:SetAttribute("Stamina", rounded)
			end
			if player:GetAttribute("Sprinting") ~= sprinting then
				player:SetAttribute("Sprinting", sprinting)
			end
		end
	end
end

function MovementManager.init(remotes, security, playerAttributes)
	Security = security
	PlayerAttributes = playerAttributes

	remotes.SetSprint.OnServerEvent:Connect(function(player, wantsSprint)
		if not Security.allow(player, "SetSprint", 8, 10) then
			return
		end
		if typeof(wantsSprint) ~= "boolean" then
			Security.flag(player, "SetSprint: type invalide")
			return
		end
		local state = states[player]
		if state then
			state.wantsSprint = wantsSprint
		end
	end)

	Players.PlayerAdded:Connect(setupPlayer)
	for _, player in Players:GetPlayers() do
		setupPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(TICK)
			update()
		end
	end)
end

-- Bloque / débloque tous les joueurs (coup d'envoi)
function MovementManager.setFrozen(value)
	frozen = value
	for player, state in states do
		local _, humanoid = Security.getAliveCharacter(player)
		if humanoid then
			state.currentSpeed = Config.Movement.WalkSpeed
			applyToHumanoid(humanoid, frozen and 0 or Config.Movement.WalkSpeed, jumpPowerFor(player))
		end
	end
end

-- Joueurs ordinateur : même endurance et mêmes vitesses que les vrais joueurs
function MovementManager.addBot(bot)
	newState(bot)
	local _, humanoid = Security.getAliveCharacter(bot)
	if humanoid then
		applyToHumanoid(humanoid, frozen and 0 or Config.Movement.WalkSpeed, jumpPowerFor(bot))
	end
end

function MovementManager.removeBot(bot)
	states[bot] = nil
end

function MovementManager.setSprint(player, wantsSprint)
	local state = states[player]
	if state then
		state.wantsSprint = wantsSprint
	end
end

-- Bloque un seul joueur (vitesse 0, saut conservé) : gardien et spectateurs pendant un penalty
function MovementManager.setLocked(player, locked)
	local state = states[player]
	if state then
		state.locked = locked
	end
end

-- multiplier : 1.2 = +20 %. freeStamina : le sprint ne coûte rien pendant l'effet
function MovementManager.boost(player, multiplier, duration, freeStamina)
	local state = states[player]
	if state then
		state.boost = { multiplier = multiplier, expires = os.clock() + duration, freeStamina = freeStamina }
	end
end

-- Consomme de l'endurance (tacle, plongeon). Renvoie false si pas assez.
function MovementManager.consumeStamina(player, amount)
	local state = states[player]
	if not state or state.stamina < amount then
		return false
	end
	state.stamina -= amount
	state.lastSprintTime = os.clock() -- retarde la régénération
	player:SetAttribute("Stamina", math.floor(state.stamina + 0.5))
	return true
end

function MovementManager.getStamina(player)
	local state = states[player]
	return state and state.stamina or 0
end

-- Remet l'endurance d'un seul joueur au maximum (boisson énergétique)
function MovementManager.refill(player)
	local state = states[player]
	if state then
		state.stamina = Config.Movement.MaxStamina
		state.exhausted = false
		player:SetAttribute("Stamina", state.stamina)
	end
end

-- Remet l'endurance au maximum (début de match)
function MovementManager.refillAll()
	for player, state in states do
		state.stamina = Config.Movement.MaxStamina
		state.exhausted = false
		player:SetAttribute("Stamina", Config.Movement.MaxStamina)
	end
end

return MovementManager
