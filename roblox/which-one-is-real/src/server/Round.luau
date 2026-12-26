-- Déroulé d'une partie. N'appelle aucune API Roblox : tout passe par `world`,
-- ce qui permet de simuler des parties complètes hors de Studio.
local Round = {}
Round.__index = Round

--[[ participant = {
	id, name, isBot, player?, model?, desc?,
	alive, totem, fuses, carrying, room
} ]]

function Round.new(world, config, rules, rng, participants)
	local self = setmetatable({}, Round)
	self.world = world
	self.config = config
	self.rules = rules
	self.rng = rng
	self.participants = participants
	self.fuses = 0
	self.needed = #participants * config.FusesPerParticipant
	self.night = 0
	self.phase = "START"
	self.phaseStart = 0
	self.killedThisNight = false
	self.nextSabotage = 0
	self.copied = {}
	self.votes = {}
	self.answers = {}
	self.suspects = nil
	self.voters = {}
	for _, p in participants do
		p.alive, p.fuses, p.carrying, p.totem, p.room = true, 0, false, "", ""
	end
	return self
end

function Round:living(filter)
	local list = {}
	for _, p in self.participants do
		if p.alive and (not filter or filter(p)) then
			table.insert(list, p)
		end
	end
	return list
end

function Round:outcome()
	local humans = self:living(function(p)
		return p ~= self.double
	end)
	return self.rules.outcome(self.double.alive, #humans, self.fuses, self.needed)
end

function Round:setPhase(name, duration, title, subtitle)
	self.phase = name
	self.phaseStart = self.world:now()
	self.world:send(nil, "phase", {
		phase = name,
		night = self.night,
		duration = duration,
		title = title,
		subtitle = subtitle,
	})
end

-- Attend la fin de la phase ; s'arrête plus tôt si `early()` est vrai ou si la partie est finie
function Round:waitPhase(duration, early)
	local finish = self.world:now() + duration
	while self.world:now() < finish do
		if self:outcome() or (early and early()) then
			return
		end
		self.world:wait(0.1)
	end
end

function Round:canInteract(p)
	return p.alive and (self.phase == "CALM" or self.phase == "HUNT") and not self:outcome()
end

function Round:pickup(p)
	if not self:canInteract(p) or p.carrying then
		return false
	end
	p.carrying = true
	self.world:send(p, "carry", { carrying = true })
	return true
end

function Round:deposit(p)
	if not self:canInteract(p) or not p.carrying then
		return false
	end
	p.carrying = false
	p.fuses += 1
	self.fuses += 1
	self.world:send(p, "carry", { carrying = false })
	self.world:sound("fuse")
	self:sendProgress()
	return true
end

function Round:sendProgress()
	self.world:send(nil, "progress", { fuses = self.fuses, needed = self.needed })
end

function Round:eliminate(p)
	if not p.alive then
		return
	end
	p.alive = false
	p.carrying = false
	self.world:kill(p)
	self.world:send(p, "dead", {})
end

function Round:attack(p)
	if p ~= self.double or not p.alive or self.phase ~= "HUNT" or self.killedThisNight or self:outcome() then
		return false
	end
	if self.world:now() - self.phaseStart < self.config.AttackDelay then
		self.world:send(p, "toast", { text = "Trop tôt… attends qu'ils se séparent." })
		return false
	end
	local victim, best = nil, self.config.AttackRange
	for _, other in self:living() do
		if other ~= p and other ~= self.target then -- le vrai est protégé : il faut le procès
			local distance = self.world:distance(p, other)
			if distance <= best then
				victim, best = other, distance
			end
		end
	end
	if not victim then
		self.world:send(p, "toast", { text = "Personne à portée (le vrai est intouchable)." })
		return false
	end
	self.killedThisNight = true
	self:eliminate(victim)
	self.world:sound("kill")
	self.world:send(nil, "toast", { text = "😱 Un cri retentit dans le chalet…" })
	self.world:send(p, "powers", { attackUsed = true })
	return true
end

function Round:sabotage(p)
	local now = self.world:now()
	if p ~= self.double or not p.alive or self.phase ~= "HUNT" or now < self.nextSabotage or self:outcome() then
		return false
	end
	self.nextSabotage = now + self.config.SabotageCooldown
	self.fuses = math.max(0, self.fuses - 1)
	self:sendProgress()
	self.world:sabotage(self.config.SabotageDarkTime)
	self.world:send(nil, "toast", { text = "⚡ Le générateur a été saboté !" })
	self.world:send(p, "powers", { sabotageCooldown = self.config.SabotageCooldown })
	return true
end

function Round:answer(p, index)
	local question = self.question
	if self.phase ~= "QUESTION" or not question or not self.suspects then
		return
	end
	if p ~= self.suspects.A and p ~= self.suspects.B then
		return
	end
	if type(index) == "number" and question.options[index] and not self.answers[p.id] then
		self.answers[p.id] = question.options[index]
	end
end

function Round:vote(p, choice)
	if self.phase ~= "VOTE" or not self.voters[p.id] or not p.alive then
		return
	end
	if choice == "A" or choice == "B" or choice == "SKIP" then
		self.votes[p.id] = choice
	end
end

function Round:chooseRoles(forced)
	local double
	local player
	for _, p in self.participants do
		if not p.isBot then
			player = p
			break
		end
	end
	if forced == "DOUBLE" and player then
		double = player
	elseif forced and player then
		repeat
			double = self.participants[self.rng:NextInteger(1, #self.participants)]
		until double ~= player
	else
		double = self.participants[self.rng:NextInteger(1, #self.participants)]
	end
	self.double = double
	self.forcedTarget = if forced == "TARGET" then player else nil
	self.avoidTarget = if forced == "WITNESS" then player else nil
end

function Round:chooseTarget()
	if self.forcedTarget and self.forcedTarget.alive then
		return self.forcedTarget
	end
	local humans = self:living(function(p)
		return p ~= self.double and p ~= self.avoidTarget
	end)
	local fresh = {}
	for _, p in humans do
		if not self.copied[p.id] then
			table.insert(fresh, p)
		end
	end
	local pool = if #fresh > 0 then fresh else humans
	return pool[self.rng:NextInteger(1, #pool)]
end

function Round:calm()
	self.target = nil
	self.killedThisNight = false
	local totems = self.rules.shuffle(self.rng, self.config.Totems)
	for i, p in self:living() do
		p.totem = totems[(i - 1) % #totems + 1]
		self.world:plate(p, p.name, p.totem)
	end
	self.world:lights("warm")
	self.world:scatter(self:living())
	if self.night == 1 then
		self:setPhase(
			"CALM",
			self.config.CalmTime,
			"OBSERVE TES AMIS",
			"Retiens leur totem et où ils sont. Répare le générateur."
		)
		for _, p in self.participants do
			self.world:send(p, "role", {
				isDouble = p == self.double,
				text = if p == self.double
					then "Tu es LE DOUBLE. À la coupure, tu voleras l'apparence de quelqu'un. Mémorise tout !"
					else "Tu es humain. Bientôt, l'un de vous sera copié…",
			})
		end
	else
		self:setPhase(
			"CALM",
			self.config.CalmTime,
			self.double.name .. " EST LE DOUBLE",
			"Il vous espionne avant de voler un nouveau visage."
		)
	end
	self:sendProgress()
	self:waitPhase(self.config.CalmTime)
end

function Round:blackout()
	for _, p in self:living() do
		p.room = self.world:room(p)
	end
	self:setPhase("BLACKOUT", self.config.BlackoutTime, "COUPURE DE COURANT", "")
	local finish = self.world:now() + self.config.BlackoutTime
	self.world:send(nil, "blackout", { on = true })
	self.world:sound("blackout")
	self.world:lights("off")
	self.world:wait(1) -- laisse l'écran devenir noir avant toute transformation
	-- Quelqu'un a pu quitter la partie pendant l'attente
	if not self:outcome() then
		self.target = self:chooseTarget()
	end
	if self.target then
		self.copied[self.target.id] = true
		self.world:look(self.double, self.target)
		for _, p in self:living() do
			self.world:plate(p, if p == self.double then self.target.name else p.name, nil)
		end
		-- Tout le monde change de place : impossible de suivre le Double à sa position
		self.world:scatter(self:living())
	end
	while self.world:now() < finish do
		self.world:wait(0.1)
	end
	self.world:send(nil, "blackout", { on = false })
end

function Round:hunt()
	self.world:lights("dim")
	self:setPhase(
		"HUNT",
		self.config.HuntTime,
		"IL Y A DEUX " .. string.upper(self.target.name),
		"L'un des deux est un monstre. Ne reste jamais seul."
	)
	for _, p in self:living() do
		local text = "Trouve lequel est le vrai " .. self.target.name .. "."
		if p == self.double then
			text = "Tu ressembles à " .. self.target.name .. ". Élimine UN joueur isolé, puis mens au procès."
		elseif p == self.target then
			text = "Quelqu'un a volé TON visage. Tu devras prouver que tu es le vrai !"
		end
		self.world:send(p, "role", { isDouble = p == self.double, isTarget = p == self.target, text = text })
	end
	self:waitPhase(self.config.HuntTime)
	self.world:send(self.double, "powers", { hide = true })
end

function Round:makeQuestions()
	local target, rng, rules = self.target, self.rng, self.rules
	local counts = { "0", "1", "2", "3 ou plus" }
	local all = {
		{
			text = "Quel était ton totem avant la coupure ?",
			correct = target.totem,
			options = rules.options(rng, self.config.Totems, target.totem, 4),
		},
		{
			text = "Dans quelle pièce étais-tu quand la lumière s'est coupée ?",
			correct = target.room,
			options = rules.options(rng, self.config.Rooms, target.room, 4),
		},
		{
			text = "Combien de fusibles as-tu posés depuis le début ?",
			correct = rules.fuseLabel(target.fuses),
			options = counts,
		},
	}
	return rules.shuffle(rng, all)
end

function Round:trialValid()
	return self.target.alive and self.double.alive and not self:outcome()
end

function Round:trial()
	local config, world = self.config, self.world
	local pair = self.rules.shuffle(self.rng, { self.double, self.target })
	self.suspects = { A = pair[1], B = pair[2] }
	local voters = self:living(function(p)
		return p ~= self.double and p ~= self.target
	end)
	self.voters = {}
	for _, p in voters do
		self.voters[p.id] = true
	end
	world:trial(self.suspects.A, self.suspects.B, voters)
	local function stop()
		return not self:trialValid()
	end

	local questions = self:makeQuestions()
	local score = { A = 0, B = 0 }
	for i = 1, math.min(config.QuestionsPerTrial, #questions) do
		local question = questions[i]
		self.question = question
		self.answers = {}
		self:setPhase("QUESTION", config.QuestionTime, "L'INTERROGATOIRE", question.text)
		for side, suspect in self.suspects do
			if suspect.isBot then
				local chance = if suspect == self.double then config.BotDoubleCorrect else config.BotRealCorrect
				local reply = question.correct
				if self.rng:NextNumber() > chance then
					repeat
						reply = question.options[self.rng:NextInteger(1, #question.options)]
					until reply ~= question.correct
				end
				self.answers[suspect.id] = reply
			else
				world:send(suspect, "question", { text = question.text, options = question.options, side = side })
			end
		end
		local shownAt = world:now()
		self:waitPhase(config.QuestionTime, function()
			-- Durée minimale : une réponse instantanée trahirait un bot
			local both = self.answers[pair[1].id] and self.answers[pair[2].id]
			return stop() or (both and world:now() - shownAt >= 4)
		end)
		if stop() then
			break
		end
		self.phase = "ANSWERS"
		local payload = { text = question.text }
		for side, suspect in self.suspects do
			payload[side] = self.answers[suspect.id] or "… (silence)"
			if payload[side] == question.correct then
				score[side] += 1
			end
		end
		world:send(nil, "answers", payload)
		self:waitPhase(config.AnswerShowTime, stop)
	end

	if not stop() then
		self.votes = {}
		self:setPhase("VOTE", config.VoteTime, "QUI EST LE DOUBLE ?", "Le choisi sera jeté dehors, dans la tempête.")
		for _, p in voters do
			if p.isBot then
				local choice = if self.rng:NextInteger(1, 2) == 1 then "A" else "B"
				if score.A ~= score.B and self.rng:NextNumber() < config.BotVoteSmart then
					choice = if score.A < score.B then "A" else "B"
				end
				self:vote(p, choice)
			else
				world:send(p, "vote", {})
			end
		end
		local shownAt = world:now()
		self:waitPhase(config.VoteTime, function()
			for _, p in voters do
				if p.alive and not self.votes[p.id] then
					return stop()
				end
			end
			return stop() or world:now() - shownAt >= 4
		end)
	end

	if not stop() then
		local side = self.rules.tally(self.votes)
		local chosen = side and self.suspects[side]
		self.phase = "REVEAL"
		world:send(nil, "reveal", {
			side = side,
			wasDouble = chosen == self.double,
			name = self.target.name,
			doubleName = self.double.name,
		})
		world:wait(3) -- suspense : le client affiche « Le groupe a choisi… »
		world:sound("reveal")
		world:reveal(self.suspects, self.double, side)
		world:wait(config.RevealTime - 3)
		if chosen then
			self:eliminate(chosen)
		end
	end
	self.question = nil
	self.suspects = nil
	world:endTrial(self:living())
end

function Round:run(forced)
	self:chooseRoles(forced)
	self:sendProgress()
	for night = 1, self.config.MaxNights do
		self.night = night
		self:calm()
		if self:outcome() then
			break
		end
		self:blackout()
		if self:outcome() then
			break
		end
		self:hunt()
		if self:outcome() then
			break
		end
		if self.target.alive then
			self:trial()
		end
		if self:outcome() then
			break
		end
		self.world:look(self.double, self.double)
	end
	local winner = self:outcome() or "DOUBLE" -- les nuits sont écoulées
	self.phase = "END"
	self.world:send(nil, "end", {
		winner = winner,
		doubleName = self.double.name,
		escaped = self.fuses >= self.needed,
		duration = self.config.EndTime,
	})
	return winner
end

return Round
