--[[
	MovementManager (ModuleScript) — ServerScriptService/MovementManager
	Vitesse, sprint et endurance calculés par le serveur.
	Le client demande seulement "je veux sprinter / je ne veux plus".
	L'endurance est répliquée via l'attribut "Stamina" du joueur (lu par le HUD).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Modules.Config)

local MovementManager = {}

local TICK = 0.1
local Security
local frozen = false
local states = {} -- [player] = { stamina, wantsSprint, exhausted, lastSprintTime }

local function applyToHumanoid(humanoid, walkSpeed)
	humanoid.UseJumpPower = true
	humanoid.WalkSpeed = walkSpeed
	humanoid.JumpPower = frozen and 0 or Config.Movement.JumpPower
end

local function setupPlayer(player)
	local cfg = Config.Movement
	states[player] = {
		stamina = cfg.MaxStamina,
		wantsSprint = false,
		exhausted = false,
		lastSprintTime = 0,
	}
	player:SetAttribute("Stamina", cfg.MaxStamina)
	player:SetAttribute("Sprinting", false)

	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid then
			applyToHumanoid(humanoid, frozen and 0 or cfg.WalkSpeed)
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

			if sprinting then
				state.stamina = math.max(0, state.stamina - cfg.SprintDrain * TICK)
				state.lastSprintTime = now
				if state.stamina <= 0 then
					state.exhausted = true
					sprinting = false
				end
			elseif now - state.lastSprintTime >= cfg.RegenDelay then
				state.stamina = math.min(cfg.MaxStamina, state.stamina + cfg.StaminaRegen * TICK)
			end

			local speed = frozen and 0 or (sprinting and cfg.SprintSpeed or cfg.WalkSpeed)
			if humanoid.WalkSpeed ~= speed then
				applyToHumanoid(humanoid, speed)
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

function MovementManager.init(remotes, security)
	Security = security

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
	for player in states do
		local _, humanoid = Security.getAliveCharacter(player)
		if humanoid then
			applyToHumanoid(humanoid, frozen and 0 or Config.Movement.WalkSpeed)
		end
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

-- Remet l'endurance au maximum (début de match)
function MovementManager.refillAll()
	for player, state in states do
		state.stamina = Config.Movement.MaxStamina
		state.exhausted = false
		player:SetAttribute("Stamina", Config.Movement.MaxStamina)
	end
end

return MovementManager
