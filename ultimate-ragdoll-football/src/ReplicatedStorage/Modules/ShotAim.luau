--[[
	ShotAim (ModuleScript) — ReplicatedStorage/Modules/ShotAim
	Aide au tir : calcule la visée qui envoie le ballon dans le cadre, du côté choisi par le joueur.
	Calcul pur, sur l'ordinateur du tireur. Il n'envoie qu'une direction, comme avant : le serveur garde ses
	contrôles, ajoute l'imprécision du joueur et décide seul de la trajectoire.
]]

local Config = require(script.Parent.Config)
local SkillDefinitions = require(script.Parent.SkillDefinitions)

local ShotAim = {}

local STEP = 1 / 60

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

-- Où passe le ballon à la ligne de but : écart (z) et hauteur du centre du ballon, nil s'il n'arrive pas
local function crossing(from, direction, power, level, spin, goalX, gravity)
	local velocity, acceleration = SkillDefinitions.computeShot(Config.Kick.Shot, direction, power, level, spin)
	local point, time = from, 0
	local floor = Config.Field.Center.Y + Config.Ball.Diameter / 2
	local drag = math.exp(-Config.Ball.AirDrag * STEP)
	while time < 4 do
		if acceleration and time < SkillDefinitions.Curve.ReturnTime * 1.3 then
			velocity += acceleration * STEP
		end
		velocity = Vector3.new(velocity.X * drag, velocity.Y - gravity * STEP, velocity.Z * drag)
		local nextPoint = point + velocity * STEP
		if (nextPoint.X - goalX) * (point.X - goalX) <= 0 then
			return nextPoint.Z, nextPoint.Y
		end
		if nextPoint.Y < floor then
			nextPoint = Vector3.new(nextPoint.X, floor, nextPoint.Z)
			velocity = Vector3.new(velocity.X, math.abs(velocity.Y) * Config.Ball.Elasticity, velocity.Z)
		end
		point = nextPoint
		time += STEP
	end
	return nil
end

--[[
	from : position du ballon · goalX : ligne de but visée · side : -1 à 1 (z négatif ou positif)
	power : 0 à 1 · gravity : gravité du ballon
	Renvoie la visée (Vector3 unitaire : direction et hauteur) et l'effet.
]]
function ShotAim.solve(from, goalX, side, power, gravity)
	local cfg, field = Config.ShotAssist, Config.Field
	local target = Vector3.new(goalX, 0, field.Center.Z + side * cfg.Reach * field.GoalWidth)
	local toward = flat(target - from).Unit
	-- L'effet ramène le ballon vers le poteau visé : + = tourne vers la droite du tireur
	local right = Vector3.new(-toward.Z, 0, toward.X)
	local spin = math.abs(side) > 0.6 and cfg.Spin * math.sign(right.Z * side) or 0

	local wantedY = field.Center.Y + field.GoalHeight * cfg.Height
	-- Hauteur : la meilleure parmi des tirs de plus en plus levés
	local best, bestGap = 0, math.huge
	for level = -1, 1, 0.1 do
		local _, y = crossing(from, toward, power, level, spin, goalX, gravity)
		local gap = y and math.abs(y - wantedY) or math.huge
		if gap < bestGap then
			best, bestGap = level, gap
		end
	end
	-- Direction : corrige l'écart dû à l'effet
	local aimZ = target.Z
	for _ = 1, 3 do
		local z = crossing(from, toward, power, best, spin, goalX, gravity)
		if not z then
			break -- tir trop faible pour atteindre le but
		end
		aimZ += target.Z - z
		toward = flat(Vector3.new(goalX, 0, aimZ) - from).Unit
	end
	return ShotAim.withLevel(toward, best), spin
end

-- Visée = direction à plat + hauteur (-1 ras de terre, 0 tendu, 1 lob), telle que le serveur la lit
function ShotAim.withLevel(direction, level)
	local pitch = SkillDefinitions.Height.NeutralPitch + level * SkillDefinitions.Height.Range
	return direction * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)
end

-- Le but à viser : celui que l'équipe attaque ; seul à l'entraînement ou aux tirs au but, celui d'en face
function ShotAim.goalX(teamKey, state, forward)
	local field, team = Config.Field, Config.Teams[teamKey]
	local side = team and team.AttackDirection or 1
	if state == "Penalty" or state == "Training" or state == "FreePlay" then
		side = forward.X >= 0 and 1 or -1
	end
	return field.Center.X + side * field.Length / 2
end

return ShotAim
