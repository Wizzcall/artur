-- La Bête : en mode difficile, le complice du Double est un monstre joué par quelqu'un.
-- Le jour et au procès, il a l'air humain. Pendant la chasse, il se transforme quand il veut, le reste autant qu'il veut,
-- et redevient humain quand il veut (R).
-- Aucune API Roblox ici : tout passe par `world`, comme dans Round.
local Beast = {}

function Beast.install(Round)
	function Round:isBeast(p)
		return self.hard == true and p == self.killer and not p.isBot
	end

	function Round:beastFree(p)
		return self:isBeast(p) and p.alive and not p.hidden and not p.trappedUntil and self.phase == "HUNT" and not self:outcome()
	end

	-- R : se transformer. R encore : redevenir humain.
	function Round:beastTurn(p)
		if not self:beastFree(p) then
			return false
		end
		if p.beast then
			self:beastEnd(p)
			return true
		end
		local now = self.world:now()
		local wait = (self.beastReady or 0) - now
		if wait > 0 then
			self.world:send(p, "toast", { text = { k = "toast.beast.wait", n = math.ceil(wait) } })
			return false
		end
		p.carrying, p.game, p.torch = false, nil, false
		p.beast = { grab = now + 0.6, leap = 0, echo = 0, climb = 0, leapUntil = 0, up = false }
		self:updateTorches()
		self.world:voice(p, false) -- on reconnaîtrait sa voix
		self.world:beast(p, true)
		self.world:send(p, "beast", { on = true })
		return true
	end

	function Round:beastEnd(p)
		if not p or not p.beast then
			return
		end
		p.beast = nil
		self.beastReady = self.world:now() + self.config.Beast.Rest
		self.world:voice(p, true)
		self.world:beast(p, false)
		self.world:send(p, "beast", { on = false })
	end

	function Round:updateBeast()
		local p = self.killer
		if p and p.beast and (not p.alive or self.phase ~= "HUNT") then
			self:beastEnd(p)
		end
	end

	-- Un pouvoir : prêt ? Alors on lance son attente, et le bouton disparaît chez lui
	local function spend(self, p, power, seconds)
		local now = self.world:now()
		if not self:beastFree(p) or not p.beast or now < p.beast[power] then
			return false
		end
		p.beast[power] = now + seconds
		return true
	end

	-- Bond : pendant un instant, il attrape de plus loin
	function Round:beastLeap(p)
		local c = self.config.Beast
		if not spend(self, p, "leap", c.LeapWait) then
			return false
		end
		p.beast.leapUntil = self.world:now() + 0.9
		self.world:send(p, "beast", { leap = true })
		self.world:send(p, "powers", { power = "beastLeap", seconds = c.LeapWait })
		return true
	end

	-- Hurlement : il « voit » tous ceux qui bougent. Ceux qui se figent lui échappent.
	function Round:beastEcho(p)
		local c = self.config.Beast
		if not spend(self, p, "echo", c.EchoWait) then
			return false
		end
		local models = {}
		for _, other in self:living() do
			if other ~= p and not other.hidden and self.world:distance(p, other) <= c.EchoRange and self.world:pace(other) > self.config.Stalker.Quiet then
				table.insert(models, self.world:body(other))
			end
		end
		self.world:beastCry(p)
		self.world:send(p, "beast", { echo = models })
		self.world:send(p, "powers", { power = "beastEcho", seconds = c.EchoWait })
		return true
	end

	-- Plafond : il y marche sans bruit, et se laisse tomber sur sa proie
	function Round:beastClimb(p)
		if not spend(self, p, "climb", 1) then
			return false
		end
		if not p.beast.up and not self.world:roof(p) then
			self.world:send(p, "toast", { text = "toast.beast.noroof" })
			return false
		end
		p.beast.up = not p.beast.up
		self.world:beastUp(p, p.beast.up)
		self.world:send(p, "beast", { up = p.beast.up })
		return true
	end

	-- Attraper, c'est tuer. Il peut aussi arracher quelqu'un de son armoire.
	function Round:beastGrab(p)
		local c, now = self.config.Beast, self.world:now()
		if now < self.phaseStart + c.From then
			self.world:send(p, "toast", { text = { k = "toast.beast.wait", n = math.ceil(self.phaseStart + c.From - now) } })
			return false
		end
		if not spend(self, p, "grab", c.Miss) then
			return false
		end
		local b = p.beast
		local reach = if b.up then c.Drop elseif now < b.leapUntil then c.LeapReach else c.Reach
		local victim, best = nil, reach
		for _, other in self:living() do
			if other ~= p and type(other.hidden) ~= "table" and not other.trappedUntil and not self:spared(other) then
				local distance = self.world:distance(p, other)
				if distance <= best and (other.hidden or self.world:sees(p, other)) then
					victim, best = other, distance
				end
			end
		end
		if b.up then
			b.up = false
			self.world:beastUp(p, false)
			self.world:send(p, "beast", { up = false })
		end
		if victim and self:hunger() <= 0 then
			self.world:send(p, "toast", { text = "toast.beast.full", seconds = 4 })
			victim = nil
		end
		if not victim then
			self.world:send(p, "beast", { miss = true })
			return false
		end
		b.grab = now + c.Fed
		if not self:caught(victim, { look = "fiend", cry = p.cry }) then
			return false
		end
		p.kills += 1
		self.world:send(p, "powers", { power = "attack", seconds = c.Fed })
		return true
	end
end

return Beast
