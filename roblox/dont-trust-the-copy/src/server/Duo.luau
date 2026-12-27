-- Les missions à deux : chacun devant son objet, dans deux pièces différentes, en même temps.
-- L'un sait, l'autre agit. Et rien n'oblige celui qui sait à dire la vérité.
local Duo = {}

-- length : symboles à transmettre ; rounds : nombre de manches ; pull : chacun tire son levier au signal
Duo.Kinds = {
	code = { length = 4, rounds = 1 },
	wires = { length = 1, rounds = 3 },
	levers = { rounds = 3, pull = true },
}
Duo.Signs = 6 -- symboles (ou couleurs) possibles

function Duo.install(Round)
	local ORDER = { "code", "wires", "levers" }

	function Round:duoPartner(p)
		local duo = p.duo
		return duo and (if duo.a == p then duo.b else duo.a)
	end

	function Round:duoStation(p)
		local duo = p.duo
		return duo and duo.stations[p].kind
	end

	-- Un joueur dans chaque paire au moins : deux bots ensemble n'amuseraient personne
	function Round:giveDuos(all)
		self.duos = {}
		for _, p in self.participants do
			p.duo = nil
		end
		local order = self.rules.shuffle(self.rng, self:living(function(p)
			return not p.isBot
		end))
		local players = #order
		for _, p in self.rules.shuffle(self.rng, self:living(function(p)
			return p.isBot
		end)) do
			table.insert(order, p)
		end
		local kinds = self.rules.shuffle(self.rng, ORDER)
		for i = 1, math.clamp(math.floor(#order / 4), 1, #ORDER) do
			local a, b = order[i * 2 - 1], order[i * 2]
			if not b or i * 2 - 1 > players then
				break
			end
			if self.rng:NextInteger(1, 2) == 1 then
				a, b = b, a
			end
			local free = {}
			for _, item in self.rules.shuffle(self.rng, all) do
				local mine = false
				for _, p in { a, b } do
					mine = mine or p.tasks[1] ~= nil and p.tasks[1].kind == item.kind
				end
				if not mine then
					table.insert(free, item)
				end
			end
			if #free < 2 then
				break
			end
			local duo = { kind = kinds[i], a = a, b = b, stations = { [a] = free[1], [b] = free[2] }, open = {}, round = 1, done = false }
			a.duo, b.duo = duo, duo
			table.insert(self.duos, duo)
			self:shuffleDuo(duo)
		end
	end

	function Round:shuffleDuo(duo)
		duo.sent, duo.typed, duo.secret, duo.pulled = {}, {}, {}, {}
		duo.cue, duo.nextCue = nil, nil
		for i = 1, Duo.Kinds[duo.kind].length or 0 do
			duo.secret[i] = self.rng:NextInteger(1, Duo.Signs)
		end
	end

	-- Le secret ne part que chez celui qui doit le lire
	function Round:sendDuo(duo)
		local kind = Duo.Kinds[duo.kind]
		for _, p in { duo.a, duo.b } do
			if duo.open[p] then
				local other = self:duoPartner(p)
				local reads = not kind.pull and p == duo.a
				self.world:send(p, "duo", {
					kind = duo.kind,
					role = if kind.pull then "pull" elseif reads then "read" else "do",
					with = other.name,
					here = duo.open[other] == true,
					secret = if reads then duo.secret else nil,
					sent = duo.sent,
					typed = duo.typed,
					length = kind.length,
					round = duo.round,
					rounds = kind.rounds,
					cue = duo.cue ~= nil,
					pulled = duo.pulled[p] ~= nil,
				})
			end
		end
	end

	function Round:openDuo(p)
		local duo = p.duo
		if not duo or duo.done or not self:canInteract(p) then
			return false
		end
		duo.open[p] = true
		local other = self:duoPartner(p)
		if not duo.open[other] then
			self.world:send(other, "toast", { text = { k = "toast.duo.wait", name = p.name, room = { k = duo.stations[other].room } }, seconds = 5 })
		end
		self:sendDuo(duo)
		return true
	end

	function Round:closeDuo(p)
		local duo = p.duo
		if duo and duo.open[p] then
			duo.open[p] = nil
			duo.cue, duo.pulled, duo.nextCue = nil, {}, nil
			self.world:send(p, "duoOff", {})
			self:sendDuo(duo)
		end
	end

	function Round:failDuo(duo)
		-- Une erreur s'entend : elle appelle le Traqueur sur celui qui agit
		for _, p in if Duo.Kinds[duo.kind].pull then { duo.a, duo.b } else { duo.b } do
			self.world:noise(p, 60)
		end
		for _, p in { duo.a, duo.b } do
			self.world:send(p, "toast", { text = "toast.duo.wrong" })
		end
		duo.round = 1
		self:shuffleDuo(duo)
		self:sendDuo(duo)
	end

	function Round:passDuo(duo)
		if duo.round < Duo.Kinds[duo.kind].rounds then
			duo.round += 1
			self:shuffleDuo(duo)
			self:sendDuo(duo)
			return
		end
		duo.done = true
		self.fuses += self.config.DuoFuses
		for _, p in { duo.a, duo.b } do
			p.tasksDone += 1
			p.duosDone += 1
			duo.open[p] = nil
			self.world:taskEffect(duo.stations[p].kind)
			self.world:send(p, "duoOff", { won = true })
			self.world:send(p, "toast", { text = { k = "toast.duo.done", n = self.config.DuoFuses }, seconds = 4 })
			self:sendTasks(p)
		end
		self:sendProgress()
	end

	-- value : un symbole de 1 à 6 (lire ou agir), ou "pull"
	function Round:actDuo(p, value)
		local duo = p.duo
		if not duo or duo.done or not duo.open[p] or not duo.open[self:duoPartner(p)] or not self:canInteract(p) then
			return false
		end
		local kind = Duo.Kinds[duo.kind]
		if kind.pull then
			if value ~= "pull" or duo.pulled[p] then
				return false
			end
			if not duo.cue then -- trop tôt
				self:failDuo(duo)
				return true
			end
			duo.pulled[p] = true
			if duo.pulled[duo.a] and duo.pulled[duo.b] then
				self:passDuo(duo)
			else
				self:sendDuo(duo)
			end
			return true
		end
		if type(value) ~= "number" or value % 1 ~= 0 or value < 1 or value > Duo.Signs then
			return false
		end
		if p == duo.a then
			if #duo.sent >= kind.length then
				return false
			end
			table.insert(duo.sent, value)
			self:sendDuo(duo)
			return true
		end
		if #duo.sent < kind.length then
			return false -- il n'a pas encore tout reçu
		end
		table.insert(duo.typed, value)
		if #duo.typed < kind.length then
			self:sendDuo(duo)
			return true
		end
		for i, sign in duo.secret do
			if duo.typed[i] ~= sign then
				self:failDuo(duo)
				return true
			end
		end
		self:passDuo(duo)
		return true
	end

	-- Un bot fait sa part. Celui qui a quelque chose à cacher se trompe plus souvent.
	local function botAct(self, duo, bot)
		local kind = Duo.Kinds[duo.kind]
		if kind.pull then
			return if duo.cue and not duo.pulled[bot] then "pull" else nil
		elseif bot == duo.a then
			local sign = duo.secret[#duo.sent + 1]
			if sign and self:isEvil(bot) and self.rng:NextNumber() < self.config.BotDuoLie then
				sign = sign % Duo.Signs + 1
			end
			return sign
		end
		return if #duo.sent == kind.length then duo.sent[#duo.typed + 1] else nil
	end

	function Round:updateDuos()
		local now = self.world:now()
		for _, duo in self.duos do
			for _, p in { duo.a, duo.b } do
				if duo.open[p] and (not self:canInteract(p) or not self.world:nearTask(p, duo.stations[p].kind)) then
					self:closeDuo(p)
				end
			end
			if not duo.done and duo.open[duo.a] and duo.open[duo.b] then
				if Duo.Kinds[duo.kind].pull then
					duo.nextCue = duo.nextCue or now + 1.5 + self.rng:NextNumber() * 2.5
					if not duo.cue and now >= duo.nextCue then
						duo.cue = now
						self:sendDuo(duo)
					elseif duo.cue and now - duo.cue > self.config.DuoPullTime then
						self:failDuo(duo)
					end
				end
				for _, p in { duo.a, duo.b } do
					if p.isBot and not duo.done and now >= (duo.botAt or 0) then
						local move = botAct(self, duo, p)
						if move then
							duo.botAt = now + 0.9 + self.rng:NextNumber() * 0.6
							self:actDuo(p, move)
						end
					end
				end
			end
		end
	end

	function Round:endDuos()
		for _, duo in self.duos do
			self:closeDuo(duo.a)
			self:closeDuo(duo.b)
			duo.done = true
		end
	end
end

return Duo
