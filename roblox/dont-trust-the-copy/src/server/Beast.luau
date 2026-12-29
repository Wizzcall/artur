-- La Bête : en mode difficile, le complice du Double est un monstre joué par quelqu'un.
-- Le jour et au procès, il a l'air humain. Pendant la chasse, il se transforme, chasse à l'oreille, puis redevient humain.
-- Aucune API Roblox ici : tout passe par `world`, comme dans Round.
local Beast = {}

function Beast.install(Round)
	function Round:isBeast(p)
		return self.hard == true and p == self.killer and not p.isBot
	end

	function Round:beastFree(p)
		return self:isBeast(p) and p.alive and not p.hidden and not p.trappedUntil and self.phase == "HUNT" and not self:outcome()
	end

	-- Se transformer, ou redevenir humain avant la fin
	function Round:beastTurn(p)
		if not self:beastFree(p) then
			return false
		end
		if p.beast then
			self:beastEnd(p)
			return true
		end
		local now, c = self.world:now(), self.config.Beast
		local wait = math.max(self.phaseStart + c.From, self.beastReady or 0) - now
		if wait > 0 then
			self.world:send(p, "toast", { text = { k = "toast.beast.wait", n = math.ceil(wait) } })
			return false
		end
		p.carrying, p.game, p.torch = false, nil, false
		p.beast = { stop = now + c.Time, grab = now + 1, leap = 0, echo = 0, climb = 0, leapUntil = 0, up = false }
		self:updateTorches()
		self.world:voice(p, false) -- on reconnaîtrait sa voix
		self.world:beast(p, true)
		self.world:send(p, "beast", { on = true, seconds = c.Time })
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
		if p and p.beast and (self.world:now() >= p.beast.stop or not p.alive or self.phase ~= "HUNT") then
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

	-- La première prise traîne au sous-sol. La deuxième, sur la même personne, tue : une fois par nuit.
	function Round:beastGrab(p)
		local c, now = self.config.Beast, self.world:now()
		if not spend(self, p, "grab", c.Miss) then
			return false
		end
		local b = p.beast
		local reach = if b.up then c.Drop elseif now < b.leapUntil then c.LeapReach else c.Reach
		local victim, best = nil, reach
		for _, other in self:living() do
			if other ~= p and not other.hidden and not other.trappedUntil then
				local distance = self.world:distance(p, other)
				if distance <= best and self.world:sees(p, other) then
					victim, best = other, distance
				end
			end
		end
		if b.up then
			b.up = false
			self.world:beastUp(p, false)
			self.world:send(p, "beast", { up = false })
		end
		if not victim then
			self.world:send(p, "beast", { miss = true })
			return false
		end
		b.grab = now + c.Fed
		if self.world:sheltered(victim) then
			self.world:send(victim, "toast", { text = "power.saved", seconds = 4 })
			return false
		end
		-- Le vrai n'est jamais tué : il lui faut son procès. Le Double non plus.
		local deadly = victim.clawed and self.beastKills < c.Kills and victim ~= self.target and not self:isEvil(victim)
		if deadly and victim == self.guarded then
			self.guarded = nil
			deadly = false
			self.world:send(self.guard, "toast", { text = { k = "toast.guardWorked", name = victim.name }, seconds = 5 })
		end
		if deadly then
			self.beastKills += 1
			p.kills += 1
			self:screamAt(victim)
			self:spook(victim, "beast")
			self:eliminate(victim, { look = "beast", cry = p.cry })
		elseif self:caught(victim, "beast") then
			victim.clawed = true
		else
			return false
		end
		self.world:send(p, "powers", { power = "attack", seconds = c.Fed })
		return true
	end
end

return Beast
