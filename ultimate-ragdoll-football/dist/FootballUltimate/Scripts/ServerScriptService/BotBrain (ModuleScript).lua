--[[
	BotBrain (ModuleScript) — ServerScriptService/BotBrain
	La tête des joueurs contrôlés par l'ordinateur : uniquement des calculs, aucun objet Roblox (donc testé
	automatiquement). BotManager lui donne des positions et exécute ses décisions.

	Repère « d'équipe » : x = avancée vers le but adverse (0 = milieu, +halfL = but adverse), z = largeur.
	Une position est une table { x, z }. skill : 0 = débutant, 1 = très fort.
]]

local BotBrain = {}

-- Postes à cinq (fractions de demi-terrain), dans l'ordre où on les remplit
BotBrain.Slots = {
	{ id = "Def", x = -0.5, z = 0 },
	{ id = "Striker", x = 0.32, z = 0 },
	{ id = "Left", x = -0.08, z = -0.5 },
	{ id = "Right", x = -0.08, z = 0.5 },
}

local function distance(a, b)
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end
BotBrain.distance = distance

-- Écart entre un point et un couloir de passe a → b (math.huge si le point est derrière ou au-delà)
function BotBrain.laneGap(a, b, point)
	local dx, dz = b.x - a.x, b.z - a.z
	local lengthSq = dx * dx + dz * dz
	if lengthSq < 1 then
		return math.huge
	end
	local t = ((point.x - a.x) * dx + (point.z - a.z) * dz) / lengthSq
	if t <= 0.05 or t >= 1.02 then
		return math.huge
	end
	return distance(point, { x = a.x + dx * t, z = a.z + dz * t })
end

function BotBrain.nearestDistance(from, others)
	local best = math.huge
	for _, other in others do
		best = math.min(best, distance(from, other))
	end
	return best
end

-- Les plus proches du ballon d'abord : renvoie les indices triés
function BotBrain.rankByDistance(list, ball)
	local order = {}
	for index in list do
		table.insert(order, index)
	end
	table.sort(order, function(a, b)
		local da, db = distance(list[a], ball), distance(list[b], ball)
		if da == db then
			return a < b
		end
		return da < db
	end)
	return order
end

--[[
	Position à occuper sans le ballon. possession : "us" | "them" | nil (ballon libre)
	offsideX : limite à ne pas dépasser (avant-dernier défenseur adverse), ou nil
]]
function BotBrain.formationSpot(slot, ball, possession, halfL, halfW, offsideX)
	local push = possession == "us" and 0.16 or possession == "them" and -0.14 or 0
	local spread = possession == "us" and 1 or 0.7
	local x = (slot.x + push) * halfL + ball.x * 0.5
	local z = slot.z * spread * halfW + ball.z * 0.32
	if slot.id == "Def" then
		x = math.min(x, halfL * 0.15) -- il reste toujours quelqu'un derrière
	end
	if offsideX then
		x = math.min(x, math.max(offsideX, ball.x, 0) - 1.5)
	end
	return {
		x = math.clamp(x, -halfL * 0.86, halfL * 0.88),
		z = math.clamp(z, -halfW * 0.88, halfW * 0.88),
	}
end

-- Limite du hors-jeu : avant-dernier adversaire (positions exprimées dans notre repère)
function BotBrain.offsideLine(opponents)
	if #opponents < 3 then
		return nil
	end
	local xs = {}
	for _, opponent in opponents do
		table.insert(xs, opponent.x)
	end
	table.sort(xs, function(a, b)
		return a > b
	end)
	return xs[2]
end

-- Marquage : se placer entre l'adversaire et notre but
function BotBrain.markSpot(opponent, halfL)
	local goal = { x = -halfL, z = 0 }
	local gap = math.max(distance(opponent, goal), 1)
	local k = math.min(5 / gap, 0.5)
	return { x = opponent.x + (goal.x - opponent.x) * k, z = opponent.z + (goal.z - opponent.z) * k }
end

--[[
	Meilleure passe. mates = { { x, z, human? } } ; renvoie index, score (nil si aucune passe correcte)
	Un humain qui demande le ballon (called) est servi dès que le couloir n'est pas fermé.
]]
function BotBrain.choosePass(me, mates, opponents, halfL, offsideX)
	local best, bestScore = nil, -math.huge
	for index, mate in mates do
		local range = distance(me, mate)
		if range >= 9 and range <= 95 then
			local lane = math.huge
			for _, opponent in opponents do
				lane = math.min(lane, BotBrain.laneGap(me, mate, opponent))
			end
			local open = BotBrain.nearestDistance(mate, opponents)
			local offside = offsideX ~= nil and mate.x > math.max(offsideX, me.x, 0) + 0.5
			if lane > 3.2 and not offside then
				local score = (mate.x - me.x) / halfL * 1.4
					+ math.min(open, 22) / 22
					+ math.min(lane, 12) / 24
					- math.max(range - 55, 0) / 60
				if mate.human then
					score += 0.18 -- on joue avec les vrais joueurs
				end
				if mate.called then
					score += 2
				end
				if score > bestScore then
					best, bestScore = index, score
				end
			end
		end
	end
	return best, best and bestScore or nil
end

-- Intérêt d'un tir (0 à 1) selon la distance, l'angle et les défenseurs dans le couloir
function BotBrain.shotValue(me, opponents, halfL, goalWidth, skill)
	local goal = { x = halfL, z = 0 }
	local range = distance(me, goal)
	local reach = 54 + 22 * skill
	if range > reach or me.x > halfL - 1 then
		return 0
	end
	local open = math.clamp((halfL - me.x) / math.max(range, 1), 0, 1) -- 1 = face au but
	local value = (1 - range / reach) * 0.75 + 0.35
	value *= 0.35 + 0.65 * open
	for _, opponent in opponents do
		local gap = BotBrain.laneGap(me, goal, opponent)
		if gap < goalWidth * 0.12 then
			value *= 0.78
		end
	end
	return math.clamp(value, 0, 1)
end

--[[
	Décision du porteur du ballon. roll : nombre aléatoire 0-1 (donné par l'appelant, donc testable)
	Renvoie { kind = "Shot" } | { kind = "Pass", mate = index } | { kind = "Dribble", x, z, evade? }
]]
function BotBrain.withBall(me, mates, opponents, field, skill, roll, offsideX)
	local halfL, halfW = field.halfL, field.halfW
	local pressure = BotBrain.nearestDistance(me, opponents)
	local shot = BotBrain.shotValue(me, opponents, halfL, field.goalWidth, skill)
	if shot > 0 and roll < shot * (0.6 + 0.5 * skill) then
		return { kind = "Shot" }
	end

	local mate, score = BotBrain.choosePass(me, mates, opponents, halfL, offsideX)
	if mate then
		local called = mates[mate].called == true
		local need = pressure < 7 and 0.45 or pressure < 13 and 1.15 or 1.55
		if called or score > need then
			return { kind = "Pass", mate = mate }
		end
	end

	-- Conduite : vers le but, en s'écartant de l'adversaire le plus proche devant soi
	local dx, dz = halfL - me.x, -me.z * 0.6
	local length = math.max(math.sqrt(dx * dx + dz * dz), 1)
	dx, dz = dx / length, dz / length
	for _, opponent in opponents do
		local gap = distance(me, opponent)
		if gap < 16 and opponent.x > me.x - 3 then
			local side = (me.z - opponent.z) >= 0 and 1 or -1
			if math.abs(me.z) > halfW * 0.75 then
				side = me.z > 0 and -1 or 1 -- pas contre le mur
			end
			dz += side * (16 - gap) / 16 * 1.2
		end
	end
	length = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
	return {
		kind = "Dribble",
		x = math.clamp(me.x + dx / length * 14, -halfL + 3, halfL - 3),
		z = math.clamp(me.z + dz / length * 14, -halfW + 3, halfW - 3),
		evade = pressure < 5.5,
	}
end

-- Point visé dans le but : un côté, avec une erreur qui diminue avec le niveau. r1, r2 : 0-1
function BotBrain.shotTarget(goalWidth, keeperZ, skill, r1, r2)
	local corner = goalWidth / 2 - 2.6
	local side = (keeperZ or 0) > 0.6 and -1 or (keeperZ or 0) < -0.6 and 1 or (r1 < 0.5 and -1 or 1)
	local spread = goalWidth * (0.34 - 0.24 * skill)
	return side * corner * (0.55 + 0.45 * skill) + (r2 * 2 - 1) * spread
end

---------------------------------------------------------------- Gardien

-- Sur la ligne ballon → but, plus avancé quand le ballon est loin
function BotBrain.keeperSpot(ball, halfL, goalWidth)
	local dx, dz = ball.x + halfL, ball.z
	local range = math.max(math.sqrt(dx * dx + dz * dz), 1)
	local out = math.clamp(range * 0.12, 1.8, 9)
	return {
		x = -halfL + math.max(dx / range * out, 1.2),
		z = math.clamp(dz / range * out, -goalWidth / 2 + 1, goalWidth / 2 - 1),
	}
end

--[[
	Un tir arrive-t-il ? velocity { x, z } dans notre repère. Renvoie temps, z d'arrivée ; nil sinon.
	Le gardien plonge si l'arrivée est loin de lui.
]]
function BotBrain.incomingShot(ball, velocity, keeperX, goalWidth)
	if velocity.x > -22 or ball.x <= keeperX then
		return nil
	end
	local time = (ball.x - keeperX) / -velocity.x
	local z = ball.z + velocity.z * time
	if time > 1.6 or math.abs(z) > goalWidth / 2 + 3 then
		return nil
	end
	return time, z
end

-- Valeurs des attributs d'un joueur ordinateur de ce niveau (skill 0-1), selon son poste
function BotBrain.attributes(skill, keeper)
	local base = math.floor(50 + skill * 34)
	local values = {}
	for _, id in
		{ "Speed", "Acceleration", "Power", "Accuracy", "Control", "Balance", "Jump", "Stamina", "Defense", "Reflexes" }
	do
		values[id] = base
	end
	values.Reflexes = keeper and math.min(base + 8, 95) or base - 8
	values.Speed = math.min(base, 80)
	return values
end

return BotBrain
