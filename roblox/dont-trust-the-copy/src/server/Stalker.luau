-- Le Traqueur : un vrai monstre qui rôde dans la maison pendant la chasse.
-- Il ENTEND ceux qui courent, il VOIT les lampes, il POURSUIT, et il se perd si on casse sa ligne de vue.
-- Il ne sait pas qui est le Double : il traque tout le monde de la même façon, donc il ne le dénonce jamais.
-- Ici, seulement ses décisions. `env` (fourni par World) lui donne des yeux, des jambes et des portes.
local Stalker = {}
Stalker.__index = Stalker

local FLAT = Vector3.new(1, 0, 1)

function Stalker.new(env, config, rng, night)
	local self = setmetatable({}, Stalker)
	self.env, self.c, self.rng = env, config, rng
	self.night = math.clamp(night, 1, #config.Chase)
	self.state = "rest" -- rest, roam, seek, look, spot, chase, stalk, sniff
	self.at, self.heading = nil, Vector3.new(0, 0, -1)
	self.wake = env.now() + config.From
	self.path, self.fails = {}, 0
	return self
end

local function between(rng, range)
	return range[1] + rng:NextNumber() * (range[2] - range[1])
end

function Stalker:become(state)
	local before = self.target
	if state ~= "chase" and state ~= "spot" then
		self.target = nil
	end
	if state ~= "stalk" and state ~= "sniff" then
		self.prize = nil
	end
	self.state, self.since = state, self.env.now()
	if before ~= self.target and before then
		self.env.hunted(before, false)
	end
end

function Stalker:rest()
	self:become("rest")
	self.at, self.path = nil, {}
	self.wake = self.env.now() + between(self.rng, self.c.Rest) * self.c.RestNight[self.night]
end

-- Il réapparaît loin, et hors de vue : jamais sur quelqu'un, jamais surgi de nulle part.
-- Plus il attend une place, moins il est exigeant : à douze dans la maison, le coin parfait n'existe pas.
function Stalker:appear()
	self.tries = (self.tries or 0) + 1
	local need = math.max(self.c.Clear - 3 * self.tries, 18)
	local best, score = nil, -1
	for _, spot in self.env.spots() do
		local near, seen = 60, false
		for _, position in self.env.crowd() do -- même ceux qu'il ne chasse pas : il ne surgit devant personne
			near = math.min(near, ((position - spot) * FLAT).Magnitude)
			seen = seen or self.env.sees(spot, position)
		end
		if near >= need and (not seen or self.tries > 8) then
			local mark = near + self.rng:NextNumber() * 14 -- pas toujours le même coin
			if mark > score then
				best, score = spot, mark
			end
		end
	end
	if best then
		self.tries = 0
		self.at = best * FLAT
		self:become("roam")
	else
		self.wake = self.env.now() + 1
	end
end

function Stalker:go(goal)
	local path = self.env.path(self.at, goal)
	self.path = path or {}
	self.fails = if path then 0 else self.fails + 1
	if self.fails >= 4 then -- coincé : il disparaît, et reviendra d'ailleurs
		self.fails = 0
		self:rest()
	end
	return path ~= nil
end

-- Avance le long du chemin ; vrai quand il est arrivé
function Stalker:walk(distance)
	while distance > 0 and #self.path > 0 do
		local gap = (self.path[1] - self.at) * FLAT
		if gap.Magnitude < 0.6 then
			table.remove(self.path, 1)
		else
			self.heading = gap.Unit
			if self.env.blocked(self.at, self.heading) then
				return false -- porte verrouillée : il attend derrière, et il cogne
			end
			local step = math.min(distance, gap.Magnitude)
			self.at += self.heading * step
			distance -= step
		end
	end
	return #self.path == 0
end

-- Un bruit : il vient voir, sauf s'il a mieux à faire
-- Aveugle, il n'a que ses oreilles : un gros bruit (`loud`) le détourne même en pleine poursuite.
function Stalker:noise(position, radius, loud)
	radius *= if self.c.Blind then 1.5 else 1
	if self.at and (self.state == "roam" or self.state == "look" or self.state == "seek" or (loud and self.c.Blind and self.state == "chase")) and ((position - self.at) * FLAT).Magnitude <= radius then
		self:become("seek")
		self:go(position)
		return true
	end
	return false
end

-- Une cachette occupée tout près : il s'en approche, sans courir. Une seule fois par cachette.
function Stalker:suspect()
	for _, prey in self.env.prey() do
		if prey.hidden and prey.front and not prey.sniffed and ((prey.front - self.at) * FLAT).Magnitude < self.c.SniffRange then
			prey.p.sniffed = true
			if self.rng:NextNumber() < self.c.Sniff then
				self:become("stalk")
				self.prize = prey.p
				return self:go(prey.front)
			end
		end
	end
	return false
end

-- Celui qui l'intéresse, encore caché ; sinon ce qu'il est devenu
function Stalker:prized()
	for _, prey in self.env.prey() do
		if prey.p == self.prize then
			return prey
		end
	end
	return nil
end

function Stalker:perceive()
	if self.c.Blind then
		-- Il n'y a que le bruit. Immobile ou à pas de loup, tu n'existes pas, même contre lui.
		local near, nearAt, far, farAt = nil, self.c.Blind, nil, self.c.Hear
		for _, prey in self.env.prey() do
			local distance = ((prey.position - self.at) * FLAT).Magnitude
			if prey.hidden or prey.speed <= self.c.Quiet then
				continue
			elseif distance < nearAt then
				near, nearAt = prey, distance
			elseif distance < farAt then
				far, farAt = prey, distance
			end
		end
		return near, far
	end
	local seen, seenAt, heard, heardAt = nil, math.huge, nil, self.c.Hear
	for _, prey in self.env.prey() do
		local gap = (prey.position - self.at) * FLAT
		local distance = gap.Magnitude
		if prey.hidden or distance > self.c.SightLit then
			continue
		end
		local facing = distance < 9 or self.heading:Dot(gap.Unit) > 0.15
		if distance < (if prey.lit then self.c.SightLit else self.c.SightDark) and distance < seenAt and facing and self.env.sees(self.at, prey.position) then
			seen, seenAt = prey, distance
		elseif prey.speed > self.c.Quiet and distance < heardAt then
			heard, heardAt = prey, distance
		end
	end
	return seen, heard
end

function Stalker:step(dt)
	local env, c, now = self.env, self.c, self.env.now()
	if self.state == "rest" then
		if now >= self.wake then
			self:appear()
		end
		return
	end
	if self.state == "sniff" then
		-- Devant l'armoire. Il souffle, il gratte. Le moindre mouvement, et il ouvre.
		local p, prey = self.prize, self:prized()
		if not prey then
			self:become("look")
			return
		end
		local gap = (prey.position - self.at) * FLAT
		self.heading = if gap.Magnitude > 0.1 then gap.Unit else self.heading
		if not prey.hidden or prey.stirred then
			self:rest()
			env.caught(p)
		elseif now - self.since >= c.SniffTime then
			env.unsniff(p)
			self:become("roam")
			self.path = {}
			self.calmUntil, self.deafUntil = now + c.Calm, now + c.Deaf
		end
		return
	end
	local seen, heard = self:perceive()

	if self.state == "spot" then
		-- Il se fige et hurle : c'est ta seconde d'avance
		-- De près il n'attend pas : il crie en courant. De loin, il se dresse un instant.
		for _, prey in env.prey() do
			if prey.p == self.target then
				local gap = (prey.position - self.at) * FLAT
				self.heading = if gap.Magnitude > 0.1 then gap.Unit else self.heading
				if gap.Magnitude < c.Near then
					self.since = math.min(self.since, now - c.Shout + 0.15)
				end
			end
		end
		if now - self.since >= c.Shout then
			self.tired = now + c.Tire
			self.lostAt = now
			self:become("chase")
		end
		return
	end

	if self.state == "chase" then
		local prey = nil
		for _, one in env.prey() do
			if one.p == self.target then
				prey = one
			end
		end
		if not prey then -- mort, au sous-sol, ou en pleine scène
			self:become("look")
			return
		end
		local gap = (prey.position - self.at) * FLAT
		if prey.hidden then
			-- Caché sous ses yeux : il l'en sort. Sinon il cherche autour, puis s'en va.
			if now - self.lostAt < 0.7 and gap.Magnitude < c.Drag then
				local p = self.target
				self:rest()
				env.caught(p)
			else
				self:become("look")
			end
			return
		end
		local direct = gap.Magnitude < c.SightLit and env.sees(self.at, prey.position)
		local visible = if c.Blind then prey.speed > c.Quiet and gap.Magnitude < c.Hear else direct
		if visible then
			self.lostAt, self.last = now, prey.position
		end
		if gap.Magnitude < c.Reach and visible and direct then
			local p = self.target
			self:rest()
			env.caught(p)
			return
		elseif now - self.lostAt > c.Lose or now > self.tired then
			local last = self.last or prey.position
			self:become("seek")
			self:go(last)
			return
		end
		if visible and direct and gap.Magnitude < 14 then
			self.path = { prey.position }
		elseif now >= (self.nextPath or 0) then
			self.nextPath = now + 0.5
			self:go(if visible or now - self.lostAt < 1.2 then prey.position else self.last or prey.position)
		end
		if self.at then
			self:walk(c.Chase[self.night] * dt)
		end
		return
	end

	-- Après une poursuite ratée, il souffle avant d'en relancer une
	if seen and now >= (self.calmUntil or 0) then
		self.target, self.last = seen.p, seen.position
		self.calmUntil = now + c.Tire + c.Calm
		self.heading = ((seen.position - self.at) * FLAT).Unit
		self:become("spot")
		env.hunted(seen.p, true)
		return
	elseif heard and self.state == "roam" and now >= (self.deafUntil or 0) then
		self:become("seek")
		self:go(heard.position)
	end
	if self.state == "stalk" then
		local prey = self:prized()
		if not prey or not prey.hidden then
			self:become("look")
		elseif self:walk(c.Roam * dt) and self.at then
			if ((prey.front - self.at) * FLAT).Magnitude < 4 and env.sniff(self.prize, c.SniffTime) then
				local p = self.prize
				self:become("sniff")
				self.prize = p
			else
				self:become("look")
			end
		end
	elseif self.state == "seek" then
		if self:walk(c.Seek * dt) then
			self:become("look")
		end
	elseif self.state == "look" then
		if self:suspect() then
			return
		end
		if now - self.since > 2.6 then
			self:become("roam")
			self.path = {}
			self.deafUntil = now + c.Deaf -- il ne revient pas sur ses pas à chaque bruit
		end
	elseif self.state == "roam" and self:suspect() then
		return
	elseif self.state == "roam" and self:walk(c.Roam * dt) then
		-- Il se rapproche souvent de quelqu'un, sans savoir où exactement
		local spots, preys = env.spots(), env.prey()
		local goal = spots[self.rng:NextInteger(1, #spots)]
		if #preys > 0 and self.rng:NextNumber() < c.Drift then
			local prey, best = preys[self.rng:NextInteger(1, #preys)], math.huge
			for _, spot in spots do
				local gap = ((spot - prey.position) * FLAT).Magnitude
				if gap > 6 and gap < best then
					goal, best = spot, gap
				end
			end
		end
		self:go(goal)
	end
end

return Stalker
