--[[
	SecurityManager (ModuleScript) — ServerScriptService/SecurityManager
	Outils de validation pour tout ce qui arrive du client :
	  - limitation de débit (token bucket) par joueur et par action
	  - vérification des types et des valeurs (NaN, infini, vecteurs)
	  - compteur d'infractions (données malformées = client modifié)
]]

local Players = game:GetService("Players")

local SecurityManager = {}

local MAX_FLAGS_BEFORE_KICK = 25

local buckets = {} -- [player] = { [actionKey] = { tokens, lastTime } }
local flags = {} -- [player] = count

function SecurityManager.isFiniteNumber(value)
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function SecurityManager.isFiniteVector3(value)
	return typeof(value) == "Vector3"
		and SecurityManager.isFiniteNumber(value.X)
		and SecurityManager.isFiniteNumber(value.Y)
		and SecurityManager.isFiniteNumber(value.Z)
end

-- Renvoie true si l'action est autorisée. ratePerSecond = recharge, burst = capacité max.
function SecurityManager.allow(player, actionKey, ratePerSecond, burst)
	local playerBuckets = buckets[player]
	if not playerBuckets then
		playerBuckets = {}
		buckets[player] = playerBuckets
	end

	local now = os.clock()
	local bucket = playerBuckets[actionKey]
	if not bucket then
		bucket = { tokens = burst, lastTime = now }
		playerBuckets[actionKey] = bucket
	end

	bucket.tokens = math.min(burst, bucket.tokens + (now - bucket.lastTime) * ratePerSecond)
	bucket.lastTime = now

	if bucket.tokens >= 1 then
		bucket.tokens -= 1
		return true
	end
	return false
end

-- À appeler uniquement pour des données impossibles à produire avec un client normal
-- (mauvais type, NaN...). Les échecs de distance dus au lag ne doivent PAS être signalés.
function SecurityManager.flag(player, reason)
	flags[player] = (flags[player] or 0) + 1
	warn(string.format("[Security] %s : %s (%d)", player.Name, reason, flags[player]))
	if flags[player] >= MAX_FLAGS_BEFORE_KICK then
		player:Kick("Données réseau invalides.")
	end
end

function SecurityManager.getAliveCharacter(player)
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then
		return nil
	end
	return character, humanoid, root
end

Players.PlayerRemoving:Connect(function(player)
	buckets[player] = nil
	flags[player] = nil
end)

return SecurityManager
