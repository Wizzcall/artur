-- LA CHASSE FINALE : le Double est démasqué au dernier procès. Il n'a plus besoin de se cacher.
-- Les morts reviennent, chaque humain reçoit un fusil. En face, le Double et son complice restent des monstres jusqu'au bout,
-- et peuvent se fondre dans le décor. Balles et coups illimités : la partie finit quand un camp est mort, ou au lever du jour.
-- Aucune API Roblox ici : tout passe par `world`, comme dans Round.
local War = {}

function War.install(Round)
	function Round:warSides()
		local humans, monsters = {}, {}
		for _, p in self:living() do
			table.insert(if self:isEvil(p) then monsters else humans, p)
		end
		return humans, monsters
	end

	function Round:warCount()
		local humans, monsters = self:warSides()
		self.world:send(nil, "war", { humans = #humans, monsters = #monsters })
	end

	-- Renvoie le gagnant, et pourquoi
	function Round:war()
		local c, world = self.config.War, self.world
		self.phase = "MUSTER"
		world:send(nil, "blackout", { on = true })
		world:lights("dim")
		-- Tout le monde se bat : les morts reviennent
		local dead = {}
		for _, p in self.participants do
			if not p.alive then
				table.insert(dead, p)
			end
		end
		for _, p in world:rally(dead) do
			p.alive, p.carrying, p.hidden, p.trappedUntil, p.inScene, p.game = true, false, nil, nil, nil, nil
			world:send(p, "revived", { war = true })
		end
		self.returning = nil
		local humans, monsters = self:warSides()
		-- Chaque démasquage des nuits précédentes l'a affaibli
		local health = math.ceil(#humans * c.Toughness / math.max(1, #monsters) * (1 - c.Wound * self.wounds))
		for _, p in self:living() do
			local evil = self:isEvil(p)
			p.max = if evil then health else c.Life
			p.hp, p.shotReady = p.max, 0
			p.battery, p.torch = self.config.TorchTime, not evil
			world:voice(p, true)
			world:send(p, "role", {
				isDouble = p == self.double,
				isKiller = p == self.killer,
				isBeast = self:isBeast(p),
				turns = self:canTurn(p),
				text = if evil then "role.war.monster" else "role.war.human",
			})
		end
		world:muster(humans, monsters)
		self:setPhase("WAR", c.Ready + c.Time, "war.title", "war.sub")
		world:send(nil, "blackout", { on = false })
		local now = world:now()
		for _, p in humans do
			world:arm(p)
			world:send(p, "war", { armed = true, hp = p.hp, max = p.max })
		end
		for _, p in monsters do
			p.beast = { grab = now + c.Ready, leap = now + c.Ready, echo = 0, climb = 0, camo = 0, leapUntil = 0, up = false }
			world:beast(p, true)
			local ally = self:allyOf(p)
			if not p.isBot then
				world:send(p, "beast", { on = true, ally = ally and { model = world:body(ally), id = ally.id } or nil })
				world:send(p, "war", { hp = p.hp, max = p.max })
			end
		end
		self:warCount()
		self.exposed = false
		self:waitPhase(c.Ready + c.Time, function()
			local men, beasts = self:warSides()
			local passed = world:now() - self.phaseStart
			for _, p in beasts do
				if p.beast.camoUntil and world:now() >= p.beast.camoUntil then
					self:uncloak(p)
				end
			end
			if passed >= c.Expose and not self.exposed then -- plus personne ne peut se cacher : il faut que ça finisse
				self.exposed = true
				for _, p in beasts do
					self:uncloak(p)
				end
				world:expose(beasts)
				world:send(nil, "toast", { text = "war.exposed", seconds = 6 })
			end
			return #men == 0 or #beasts == 0
		end)
		local men, beasts = self:warSides()
		for _, p in beasts do
			self:beastEnd(p)
		end
		world:demob()
		if #beasts == 0 then
			return "HUMANS", "slain"
		elseif #men == 0 then
			return "DOUBLE", "eaten"
		end
		return "HUMANS", "dawn"
	end

	-- Se fondre dans le décor. Frapper, ou prendre une balle, le trahit.
	function Round:camo(p)
		local c, now = self.config.War, self.world:now()
		local b = p.beast
		if self.phase ~= "WAR" or not p.alive or not b or b.camoUntil or self.exposed then
			return false
		end
		if now < b.camo then
			return false
		end
		b.camoUntil, b.camo = now + c.Camo, now + c.Camo + c.CamoWait
		self.world:camo(p, true)
		if not p.isBot then
			self.world:send(p, "beast", { camo = true })
			self.world:send(p, "powers", { power = "camo", seconds = c.Camo + c.CamoWait })
		end
		return true
	end

	function Round:uncloak(p)
		if p.beast and p.beast.camoUntil then
			p.beast.camoUntil = nil
			self.world:camo(p, false)
			if not p.isBot then
				self.world:send(p, "beast", { camo = false })
			end
		end
	end

	-- `way` : la direction visée. Le serveur refait le tir lui-même.
	function Round:gun(p, way)
		local c, now = self.config.War, self.world:now()
		if self.phase ~= "WAR" or not p.alive or self:isEvil(p) or now < self.phaseStart + c.Ready or now < p.shotReady then
			return false
		end
		local _, monsters = self:warSides()
		local ok, hit = self.world:fire(p, way, monsters)
		if not ok then
			return false
		end
		p.shotReady = now + c.Reload
		if not hit then
			return true
		end
		self:uncloak(hit)
		hit.hp -= 1
		self.world:send(p, "war", { hit = true })
		self.world:send(hit, "war", { hp = math.max(0, hit.hp), max = hit.max, hurt = true })
		if hit.hp <= 0 then
			p.kills += 1
			self.world:fell(hit)
			self:eliminate(hit, nil, "shot")
			self:warCount()
		end
		return true
	end

	-- Le coup de griffe. Le dernier arrache la tête.
	function Round:claw(p)
		local c, now = self.config.War, self.world:now()
		local b = p.beast
		if self.phase ~= "WAR" or not p.alive or not b or now < b.grab then
			return false
		end
		local reach = if b.up then self.config.Beast.Drop elseif now < b.leapUntil then self.config.Beast.LeapReach else self.config.Beast.Reach
		local victim, best = nil, reach
		for _, other in (self:warSides()) do
			local distance = self.world:distance(p, other)
			if distance <= best and self.world:sees(p, other) then
				victim, best = other, distance
			end
		end
		if b.up then
			b.up = false
			self.world:beastUp(p, false)
			self.world:send(p, "beast", { up = false })
		end
		b.grab = now + (if victim then c.ClawWait else self.config.Beast.Miss)
		self:uncloak(p)
		if not victim then
			if not p.isBot then
				self.world:send(p, "beast", { miss = true })
			end
			return false
		end
		victim.hp -= 1
		if victim.hp > 0 then
			self:screamAt(victim)
			self.world:send(victim, "war", { hp = victim.hp, max = victim.max, hurt = true })
			return true
		end
		p.kills += 1
		self:spook(victim, "beast", "fiend")
		self:screamAt(victim)
		self:eliminate(victim, { look = "fiend", cry = p.cry })
		self:warCount()
		return true
	end
end

return War
