--[[
	Steering (ModuleScript) — ReplicatedStorage/Modules/Steering
	Direction « derrière le joueur » : une seule main suffit, sans souris ni pavé tactile.
	  avant          : tout droit · côté : le joueur part en diagonale et la caméra tourne avec lui
	  arrière bref   : recule face à la caméra · arrière tenu : demi-tour, la caméra passe derrière
	Calcul pur : Steering.step(suivi, x, y, dt) avec x = droite, y = avant (-1 à 1).
]]

local Config = require(script.Parent.Config)

local Steering = {}

local cfg = Config.Camera

local function wrap(angle)
	return math.atan2(math.sin(angle), math.cos(angle))
end
Steering.wrap = wrap

function Steering.direction(yaw)
	return Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
end

function Steering.new(yaw)
	return { yaw = yaw or 0, back = 0 }
end

--[[
	Met à jour follow.yaw et renvoie la direction de course (Vector3, longueur 0 à 1).
	locked = la caméra ne tourne pas avec les touches (charge d'un tir)
]]
function Steering.step(follow, x, y, dt, locked)
	local strength = math.min(math.sqrt(x * x + y * y), 1)
	if strength < 0.12 then
		follow.back, follow.heading = 0, nil
		return Vector3.zero
	end
	local angle = math.atan2(-x, y) -- + = vers la gauche, comme yaw
	if locked then
		follow.back, follow.heading = 0, nil
		return Steering.direction(follow.yaw + angle) * strength
	end
	if math.abs(angle) > math.rad(cfg.UTurnAngle) then
		-- La direction reste la même dans le monde pendant que la caméra fait le tour
		if not follow.heading then
			follow.heading = follow.yaw + angle
		end
		follow.back += dt
		if follow.back > cfg.UTurnDelay then
			local gap = wrap(follow.heading - follow.yaw)
			follow.yaw += math.clamp(gap, -7 * dt, 7 * dt)
		end
		return Steering.direction(follow.heading) * strength
	end
	follow.back, follow.heading = 0, nil
	local limit = math.rad(cfg.SideAngle)
	local turn = math.clamp(angle / math.rad(90), -1, 1)
	follow.yaw += turn * strength * cfg.TurnSpeed * dt
	return Steering.direction(follow.yaw + math.clamp(angle, -limit, limit)) * strength
end

return Steering
