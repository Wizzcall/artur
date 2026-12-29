-- La Bête : en mode difficile, le Double ET son complice peuvent devenir un monstre, chacun de son côté.
-- Le jour et au procès, il a l'air humain. Pendant la chasse, il se transforme quand il veut, le reste autant qu'il veut,
-- et redevient humain quand il veut (R).
-- Aucune API Roblox ici : tout passe par `world`, comme dans Round.
local Beast = {}

function Beast.install(Round)
	function Round:isBeast(p)
		return self.hard == true and p == self.killer and not p.isBot
	end

	-- Qui peut se transformer : le Double comme son complice, s'ils sont joués
	function Round:canTurn(p)
		return (self.hard == true or self.phase == "WAR" or self.phase == "MUSTER") and self:isEvil(p) and not p.isBot
	end

	-- Quelqu'un joue-t-il un monstre dans cette partie ?
	function Round:played()
		return #self:living(function(p)
			return self:canTurn(p)
		end) > 0
	end

	-- Il doit toujours rester de quoi tenir un procès (un vrai et un témoin) : la partie va jusqu'à la troisième nuit
	function Round:reserve()
		return if self.hard and self.night < self.config.MaxNights then self.config.Beast.Reserve else self.config.Reserve
	end

	function Round:beastFree(p)
		return self:canTurn(p) and p.alive and not p.hidden and not p.trappedUntil and (self.phase == "HUNT" or self.phase == "WAR") and not self:outcome()
	end

	-- R : se transformer. R encore : redevenir humain.
	function Round:beastTurn(p)
		if not self:beastFree(p) or self.phase == "WAR" then -- à la chasse finale, on ne redevient plus humain
			return false
		end
		if p.beast then
			self:beastEnd(p)
			return true
		end
		local now = self.world:now()
		local wait = (p.beastReady or 0) - now
		if wait > 0 then
			self.world:send(p, "toast", { text = { k = "toast.beast.wait", n = math.ceil(wait) } })
			return false
		end
		if p == self.double then
			self:endFlaw()
		end
		p.carrying, p.game, p.torch = false, nil, false
		p.beast = { grab = now + self.config.Beast.Turn, leap = 0, echo = 0, climb = 0, leapUntil = 0, up = false }
		self:updateTorches()
		self.world:voice(p, false) -- on reconnaîtrait sa voix
		self.world:beast(p, true)
		local ally = self:allyOf(p)
		self.world:send(p, "beast", { on = true, ally = ally and { model = self.world:body(ally), id = ally.id } or nil })
		return true
	end

	function Round:beastEnd(p)
		if not p or not p.beast then
			return
		end
		self:uncloak(p)
		p.beast = nil
		p.beastReady = self.world:now() + self.config.Beast.Rest
		self.world:voice(p, p ~= self.double) -- le Double se tait jusqu'au verdict, monstre ou pas
		self.world:beast(p, false)
		if not p.isBot then
			self.world:send(p, "beast", { on = false })
		end
	end

	function Round:updateBeast()
		for _, p in { self.double, self.killer } do
			if p.beast and (not p.alive or self.phase ~= "HUNT" and self.phase ~= "WAR") then
				self:beastEnd(p)
			end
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
			if not self:isEvil(other) and not other.hidden and self.world:distance(p, other) <= c.EchoRange and self.world:pace(other) > self.config.Stalker.Quiet then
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

	-- Repu, il blesse au lieu de tuer : la victime lâche tout, et sa lampe est morte. Il a donc toujours quelque chose à faire.
	function Round:maul(p, victim)
		self:unhide(victim)
		if self.world:sheltered(victim) then
			return
		end
		victim.carrying, victim.battery, victim.torch = false, 0, false
		self:updateTorches()
		self:sendTorch(victim)
		self:spook(victim, "beast", "fiend")
		self:screamAt(victim)
		self.world:send(victim, "brushed", {})
		self.world:send(victim, "toast", { text = "toast.mauled", seconds = 5 })
		self.world:send(p, "toast", { text = "toast.beast.full", seconds = 4 })
	end

	-- Attraper, c'est tuer. Il peut aussi arracher quelqu'un de son armoire.
	function Round:beastGrab(p)
		if self.phase == "WAR" then
			return self:claw(p)
		end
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
		local victim, best, copy = nil, reach, false
		for _, other in self:living() do
			if other ~= p and not self:isEvil(other) and type(other.hidden) ~= "table" and not other.trappedUntil then
				local distance = self.world:distance(p, other)
				if distance <= best and (other.hidden or self.world:sees(p, other)) then
					if other == self.target then
						copy = true
					else
						victim, best = other, distance
					end
				end
			end
		end
		if b.up then
			b.up = false
			self.world:beastUp(p, false)
			self.world:send(p, "beast", { up = false })
		end
		if victim and self:hunger() <= 0 then
			b.grab = now + c.Maul
			self:maul(p, victim)
			self.world:send(p, "powers", { power = "attack", seconds = c.Maul })
			return true
		end
		if not victim then
			self.world:send(p, "beast", { miss = true })
			if copy then
				self.world:send(p, "toast", { text = "toast.beast.copy", seconds = 4 })
			elseif self:allyNear(p, reach) then
				self.world:send(p, "toast", { text = "toast.ally", seconds = 3 })
			end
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
