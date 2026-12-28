-- LA NUIT DU MONSTRE : pas de Double, pas de procès, pas de fusibles. Lui, vous, et tenir jusqu'à l'aube.
-- Une partie ordinaire (Round) dont on ne garde que la chasse. Personne n'est éliminé : se faire
-- attraper, c'est le voir de très près, puis se réveiller ailleurs dans la maison.
return function(Round)
	local Night = setmetatable({}, { __index = Round })
	Night.__index = Night

	function Night.new(world, config, rules, rng, participants)
		local tuned = setmetatable({
			DarkTime = config.Nightmare.DarkTime,
			TorchTime = config.Nightmare.TorchTime,
		}, { __index = config })
		local self = setmetatable(Round.new(world, tuned, rules, rng, participants), Night)
		self.nightmare = true
		-- Personne ne joue le Double ; ce nom vide évite des cas particuliers partout ailleurs
		self.double = { id = "", name = "", alive = true, isBot = true }
		return self
	end

	local function nothing()
		return false
	end
	-- Rien à ramasser, à réparer ni à accuser
	for _, name in {
		"pickup", "deposit", "takeCamera", "shoot", "startTask", "doTask", "attack", "scare", "sabotage", "lockDoor",
		"fakeScream", "placeTrap", "usePower", "protect", "detect", "vote", "bet", "answer", "whisper", "reflect", "haunt",
		"updateFlaws", "updateEvent", "updatePaths", "updateDuos", "updateTraps", "endFlaw", "openDuo", "actDuo", "closeDuo",
	} do
		Night[name] = nothing
	end

	function Night:outcome()
		return if self.done or #self:living() == 0 then "HUMANS" else nil
	end

	function Night:caught(p)
		if self.phase ~= "HUNT" or not p.alive or type(p.hidden) == "table" or self:outcome() then
			return false
		end
		self:unhide(p)
		self:spook(p, "stalker")
		p.caught += 1
		p.battery, p.torch = 0, false
		p.darkUntil = self.world:now() + self.config.DarkTime
		self:updateTorches()
		self:sendTorch(p)
		self.world:drag(p, true)
		self.world:send(p, "grabbed", { times = p.caught })
		return true
	end

	-- Le sous-sol n'est pas un abri : il sent qu'on y descend, prévient, puis vient
	function Night:updateBelow()
		local now, c = self.world:now(), self.config.Nightmare
		for _, p in self:living() do
			if not self.world:below(p) then
				p.belowAt = nil
			elseif not p.belowAt then
				p.belowAt, p.belowTold = now, false
			elseif now - p.belowAt > c.BelowTime then
				p.belowAt = nil
				self:caught(p)
			elseif now - p.belowAt > c.BelowTime / 3 and not p.belowTold then
				p.belowTold = true
				self.world:send(p, "toast", { text = "night.below", seconds = 5 })
			end
		end
	end

	function Night:run()
		local c = self.config.Nightmare
		for _, p in self.participants do
			self.questions.fresh(p)
		end
		self.world:send(nil, "nightmare", { on = true })
		self.world:nightmare(true)
		self.world:scatter(self:living())
		for _, p in self:living() do
			p.torch = true
			self.world:plate(p, p.name, nil)
			self.world:send(p, "role", { isDouble = false, isKiller = false, text = "night.role" })
		end
		self:setPhase("HUNT", c.Time, "night.title", "night.sub")
		-- Trois actes : à chaque tiers de la nuit, il court plus vite
		for act = 1, 3 do
			self.night = act
			self.world:startStalker(act, c.Stalker)
			if act > 1 then
				self.world:send(nil, "toast", { text = "night.act" .. act, seconds = 5 })
			end
			self:waitPhase(c.Time / 3, function()
				self:updateBelow()
				return false
			end)
			if self:outcome() then
				break
			end
		end
		self.world:stopStalker()
		self:updateHidden(true)
		self.done = true
		self.phase = "END"
		self:updateTorches()
		self.world:nightmare(false)
		for _, p in self.participants do
			self.world:send(p, "end", { winner = "HUMANS", nightmare = true, caught = p.caught, duration = c.EndTime })
		end
		self.world:wait(4) -- l'aube, avant le bilan
		return "HUMANS"
	end

	return Night
end
