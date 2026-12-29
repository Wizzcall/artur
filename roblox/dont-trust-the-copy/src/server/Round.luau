-- Déroulé d'une partie. N'appelle aucune API Roblox : tout passe par `world`,
-- ce qui permet de simuler des parties complètes hors de Studio.
local Round = {}
Round.__index = Round
-- `Questions`, `Duo`, `Beast` et `Finals` ajoutent leurs méthodes ici (voir Round.setup)
function Round.setup(questions, duo, beast, finals)
	Round.questions = questions
	questions.install(Round)
	duo.install(Round)
	beast.install(Round)
	finals.install(Round)
	return Round
end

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
	self.needed = math.ceil(#participants * config.FusesPerParticipant)
		+ math.max(0, #participants - config.MinParticipants) * config.FusesExtra
	self.rooms = world:rooms()
	self.strikes = 0
	self.traps = {}
	self.night = 0
	self.eventBag, self.forceEvent = {}, nil
	self.phase = "START"
	self.phaseStart = 0
	self.masks = config.DoubleMasks
	self.bets = {}
	self.previousTarget = nil
	self.nextPower = { sabotage = 0, lock = 0, scream = 0, scare = 0 }
	self.detectiveUsed = false
	self.canDetect = false
	self.whisperQuestions = nil
	self.copied = {}
	self.duos, self.asked, self.returning = {}, {}, nil
	self.returns = if #participants >= config.BigGroup then 2 else 1 -- retours d'entre les morts, par partie
	self.hard, self.eaten = false, 0 -- mode difficile : voir Beast.luau
	self.graves = {} -- les têtes arrachées, pour le ralenti de la fin
	self.votes = {}
	self.answers = {}
	self.suspects = nil
	self.voters = {}
	for _, p in participants do
		p.alive, p.fuses, p.carrying, p.totem, p.room = true, 0, false, "", ""
		p.goodVotes, p.kills, p.goodBets = 0, 0, 0
		p.scares, p.scare = 0, nil
		p.load, p.crawlReady = 1, 0
		p.hidden, p.hiddenUntil, p.hideReady, p.emoteReady, p.word = nil, 0, 0, 0, ""
		p.trappedUntil, p.inScene, p.scaredNight, p.game = nil, nil, 0, nil
		p.tasks, p.tasksDone, p.doors, p.hides = {}, 0, 0, 0
		p.sayReady, p.hauntReady, p.flawed = 0, 0, false
		p.torch, p.lit, p.battery = false, false, config.TorchTime
		p.powerNight, p.path = 0, {}
		p.beast, p.beastReady = nil, 0
		p.duo, p.duosDone, p.held, p.revived, p.knows = nil, 0, 0, false, nil
		p.sniffed, p.stirred, p.roomNight, p.facts = false, false, 0, nil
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

function Round:isEvil(p)
	return p == self.double or p == self.killer
end

function Round:outcome()
	local humans = self:living(function(p)
		return not self:isEvil(p)
	end)
	return self.rules.outcome(self.double.alive, #humans, self.fuses, self.needed)
end

function Round:setPhase(name, duration, title, subtitle)
	self.phase = name
	self.phaseStart = self.world:now()
	self:updateTorches() -- toutes éteintes hors du calme et de la chasse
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
		self:updateHidden()
		self:updateTraps()
		self:updateTorches()
		self:updateFlaws()
		self:updateEvent()
		self:updatePaths()
		self:updateDuos()
		self:updateBeast()
		self.world:wait(0.1)
	end
end

function Round:canInteract(p)
	return p.alive and not p.hidden and not p.trappedUntil and not p.beast and (self.phase == "CALM" or self.phase == "HUNT") and not self:outcome()
end

function Round:pickup(p, heavy)
	if not self:canInteract(p) or p.carrying then
		return false
	end
	p.carrying = true
	p.load = if heavy then self.config.HeavyFuse else 1
	self.world:send(p, "carry", { carrying = true })
	if heavy then
		self.world:send(p, "toast", { text = { k = "toast.heavy", n = p.load }, seconds = 4 })
	end
	return true
end

function Round:deposit(p)
	if not self:canInteract(p) or not p.carrying then
		return false
	end
	p.carrying = false
	p.fuses += 1
	self.fuses += p.load
	self.world:noise(p, 40) -- le générateur s'entend de loin
	self.world:send(p, "carry", { carrying = false })
	self.world:sound("fuse")
	self:sendProgress()
	return true
end

-- ===== Lampes de poche =====
-- `torch` : le joueur la veut allumée ; `lit` : elle éclaire vraiment
function Round:sendTorch(p)
	self.world:send(p, "torch", { on = p.lit, charge = p.battery, max = self.config.TorchTime, drains = self.phase == "HUNT" })
end

function Round:updateTorches()
	local now = self.world:now()
	local elapsed = now - (self.torchAt or now)
	self.torchAt = now
	local usable = self.phase == "CALM" or self.phase == "HUNT"
	for _, p in self.participants do
		if p.lit and self.phase == "HUNT" then
			p.battery = math.max(0, p.battery - elapsed)
			if p.battery <= 0 then
				p.torch = false
				self.world:send(p, "toast", { text = "toast.flat" })
			end
		end
		local lit = usable and p.alive and p.torch and not p.hidden and not p.inScene
		if lit ~= p.lit then
			p.lit = lit
			self.world:torch(p, lit)
			self:sendTorch(p)
		end
	end
end

function Round:toggleTorch(p)
	if not p.alive or p.inScene or p.beast or (self.phase ~= "CALM" and self.phase ~= "HUNT") or self:outcome() then
		return false
	end
	if not p.torch and p.battery <= 0 then
		self.world:send(p, "toast", { text = "toast.flat" })
		return false
	end
	p.torch = not p.torch
	self:updateTorches()
	return true
end

function Round:takeBattery(p)
	if not self:canInteract(p) then
		return false
	end
	if p.battery >= self.config.TorchTime then
		self.world:send(p, "toast", { text = "toast.full" })
		return false
	end
	p.battery = math.min(self.config.TorchTime, p.battery + self.config.BatteryPack)
	self:sendTorch(p)
	p.facts.battery = true
	self.world:send(p, "toast", { text = "toast.battery" })
	return true
end

-- ===== Le Garde =====
function Round:offerGuard()
	self.guarded, self.guardOptions = nil, nil
	if not self.guard or not self.guard.alive then
		return
	end
	local options = {}
	for _, p in self.rules.shuffle(self.rng, self:living()) do
		if p ~= self.guard and p ~= self.lastGuarded and #options < self.config.GuardChoices then
			table.insert(options, p)
		end
	end
	if #options == 0 then
		return
	end
	self.guardOptions = options
	if self.guard.isBot then
		self:protect(self.guard, self.rng:NextInteger(1, #options))
	else
		local names = {}
		for _, p in options do
			table.insert(names, p.name)
		end
		self.world:send(self.guard, "guard", { options = names })
	end
end

function Round:protect(p, index)
	if p ~= self.guard or not p.alive or self.phase ~= "CALM" or not self.guardOptions or type(index) ~= "number" then
		return false
	end
	local chosen = self.guardOptions[index]
	if not chosen then
		return false
	end
	self.guarded = chosen
	self.world:send(p, "toast", { text = { k = "toast.guarding", name = chosen.name } })
	return true
end

-- ===== Les pouvoirs des métiers : une fois par nuit, pendant la chasse =====
local JOBS = { "detective", "medium", "guard" }

function Round:jobOf(p)
	for _, job in JOBS do
		if self[job] == p then
			return job
		end
	end
	return nil
end

-- Les pièces traversées depuis le noir ; la première est celle d'avant le noir
function Round:updatePaths()
	if self.phase ~= "HUNT" or self.world:now() < (self.nextPath or 0) then
		return
	end
	self.nextPath = self.world:now() + 1.5
	self:updateFacts()
	for _, p in self:living() do
		local room = self.world:room(p)
		if p.path[#p.path] ~= room or #p.path == 1 then
			table.insert(p.path, room)
			if #p.path > 6 then
				table.remove(p.path, 2)
			end
		end
	end
end

function Round:usePower(p)
	local job = self:jobOf(p)
	if not job or self.phase ~= "HUNT" or not self:canInteract(p) or p.powerNight == self.night then
		return false
	end
	local config, world = self.config, self.world
	if job == "detective" then
		local nearest, best = nil, config.PowerRange
		for _, q in self:living() do
			local distance = world:distance(p, q)
			if q ~= p and distance < best and not q.hidden and not q.inScene and not q.beast then
				nearest, best = q, distance
			end
		end
		if not nearest then
			world:send(p, "toast", { text = "power.nobody" })
			return false
		end
		-- Le nom affiché, jamais le vrai : à lui de comparer avec ce que les autres ont vu
		world:send(p, "power", {
			name = if nearest == self.double then self.target.name else nearest.name,
			rooms = table.clone(nearest.path),
			model = world:body(nearest),
		})
	elseif job == "medium" then
		if not world:prowling() then
			world:send(p, "toast", { text = "power.silence" })
			return false
		end
		world:send(p, "power", { vision = config.VisionTime })
	else
		world:dome(p, config.DomeRange, config.DomeTime)
		world:send(p, "power", { dome = true })
		world:send(p, "toast", { text = "power.dome", seconds = 4 })
	end
	p.powerNight = self.night
	return true
end

-- ===== Les petits défauts de la copie =====
local FLAWS = { "eyes", "neck", "smoke" }

function Round:endFlaw()
	if self.double.flawed then
		self.double.flawed = false
		self.world:flaw(self.double, nil)
	end
	self.flawAt, self.flawEnd = nil, nil
end

function Round:updateFlaws()
	local double, now, delay = self.double, self.world:now(), self.config.FlawDelay
	local able = self.phase == "HUNT" and double.alive and not double.hidden and not double.trappedUntil and not double.beast
	if not able then
		self:endFlaw()
		self.nextFlaw = now + self.rng:NextNumber() * (delay[2] - delay[1]) + delay[1]
	elseif double.flawed then
		if now >= self.flawEnd then
			self:endFlaw()
			self.nextFlaw = now + self.rng:NextNumber() * (delay[2] - delay[1]) + delay[1]
		end
	elseif self.flawAt then
		if now >= self.flawAt then
			double.flawed = true
			self.flawAt, self.flawEnd = nil, now + self.config.FlawTime
			self.world:flaw(double, FLAWS[self.rng:NextInteger(1, #FLAWS)])
		end
	elseif now >= (self.nextFlaw or math.huge) then
		self.flawAt = now + self.config.FlawWarn
		self.world:send(double, "toast", { text = "toast.flaw" })
	end
end

-- ===== L'appareil photo =====
function Round:resetCamera()
	self.photo, self.cameraOwner = nil, nil
	self.world:placeCamera()
	self.world:send(nil, "photoReady", { on = false })
end

function Round:takeCamera(p)
	if self.cameraOwner or not self:canInteract(p) then
		return false
	end
	self.cameraOwner = p
	self.world:send(p, "photoReady", { on = true })
	self.world:send(p, "toast", { text = "toast.camera", seconds = 5 })
	return true
end

function Round:shoot(p, look)
	if p ~= self.cameraOwner or self.phase ~= "HUNT" or not self:canInteract(p) then
		return false
	end
	local shot = self.world:snapshot(p, look)
	if not shot then
		return false
	end
	self.cameraOwner = nil
	self.world:send(p, "photoReady", { on = false })
	if #shot.seen == 0 then
		self.world:send(p, "toast", { text = "toast.missed" })
		return true
	end
	-- Compromettante : le Double y est, son masque a glissé ou il laisse des traces
	shot.proof = table.find(shot.seen, self.double) ~= nil and (self.double.flawed or self.traceUntil ~= nil)
	self.photo = shot
	-- Jamais de nom : celui du photographe pourrait trahir le Double
	self.world:send(nil, "toast", { text = "toast.shot" })
	return true
end

-- ===== Fantômes et phrases =====
local HAUNTS = { door = true, lamp = true, knock = true, write = true }
local WORDS = 4 -- phrases que la buée peut porter : aucune ne nomme personne
function Round:haunt(p, kind, near, word)
	local now = self.world:now()
	if p.alive or self.phase ~= "HUNT" or type(kind) ~= "string" or not HAUNTS[kind] or now < p.hauntReady then
		return false
	end
	if not near or not near.alive or self:outcome() then
		return false
	end
	if kind == "write" and (type(word) ~= "number" or word % 1 ~= 0 or word < 1 or word > WORDS) then
		return false
	end
	-- Hanter un suspect serait un signal : l'effet part chez quelqu'un d'autre, sans le dire
	if near == self.double or near == self.target then
		local others = self:living(function(q)
			return q ~= self.double and q ~= self.target
		end)
		near = others[if #others > 0 then self.rng:NextInteger(1, #others) else 0]
	end
	p.hauntReady = now + self.config.HauntCooldown
	self.world:send(p, "haunted", { seconds = self.config.HauntCooldown })
	if near then
		self.world:haunt(near, kind, word)
	end
	return true
end

local PHRASES = { alone = true, help = true, follow = true, where = true, him = true, real = true, prints = true, trust = true }
local TALK = { CALM = true, HUNT = true, PHOTO = true, QUESTION = true, ANSWERS = true, VOTE = true }
function Round:say(p, id)
	local now = self.world:now()
	if not p.alive or not TALK[self.phase] or type(id) ~= "string" or not PHRASES[id] or now < p.sayReady then
		return false
	end
	if p.hidden or p.inScene or p.beast then
		return false
	end
	p.sayReady = now + self.config.SayCooldown
	self.world:say(p, id)
	return true
end

-- ===== Missions de la nuit =====
function Round:giveTasks()
	local all = self.world:tasks()
	for _, p in self:living() do
		p.tasks, p.game = {}, nil
		for i, item in self.rules.shuffle(self.rng, all) do
			if i > self.config.TasksPerNight then
				break
			end
			table.insert(p.tasks, { kind = item.kind, room = item.room, done = false })
		end
	end
	self:giveDuos(all)
	for _, p in self:living() do
		self:sendTasks(p)
	end
end

-- Sa mission, et celle qu'il doit faire avec quelqu'un
function Round:sendTasks(p)
	local list = table.clone(p.tasks)
	if p.duo then
		local station = p.duo.stations[p]
		table.insert(list, { kind = station.kind, room = station.room, done = p.duo.done, duo = p.duo.kind, with = self:duoPartner(p).name })
	end
	self.world:send(p, "tasks", { list = list })
end

-- Ouvre le mini-jeu chez le joueur ; finishTask vérifie ensuite temps et distance
function Round:startTask(p, kind)
	if not self:canInteract(p) then
		return false
	end
	if self:duoStation(p) == kind and not p.duo.done then
		return self:openDuo(p)
	end
	for _, item in p.tasks do
		if item.kind == kind and not item.done then
			p.game = { kind = kind, at = self.world:now() }
			self.world:send(p, "minigame", { kind = kind })
			return true
		end
	end
	self.world:send(p, "toast", { text = "toast.nottask" })
	return false
end

function Round:finishTask(p)
	local open = p.game
	if not open or not self:canInteract(p) then
		return false
	end
	if self.world:now() - open.at < self.config.TaskMinTime or not self.world:nearTask(p, open.kind) then
		return false
	end
	p.game = nil
	return self:doTask(p, open.kind)
end

function Round:doTask(p, kind)
	if not self:canInteract(p) then
		return false
	end
	local mine, left = nil, 0
	for _, item in p.tasks do
		if not item.done then
			if item.kind == kind then
				mine = item
			else
				left += 1
			end
		end
	end
	if not mine then
		self.world:send(p, "toast", { text = "toast.nottask" })
		return false
	end
	mine.done = true
	p.tasksDone += 1
	self.world:taskEffect(kind)
	self:sendTasks(p)
	if left > 0 then
		self.world:send(p, "toast", { text = "toast.task" })
		return true
	end
	-- Le Double et le Tueur voient le même message, mais n'aident personne
	self.world:send(p, "toast", { text = { k = "toast.tasks", n = self.config.TaskFuses } })
	if not self:isEvil(p) then
		self.fuses += self.config.TaskFuses
		self:sendProgress()
	end
	return true
end

function Round:sendProgress()
	self.world:send(nil, "progress", { fuses = self.fuses, needed = self.needed, masks = self.masks })
end

-- Retient la dernière grosse peur d'un joueur, pour la photo du bilan
function Round:spook(p, kind, look)
	p.scares += 1
	p.scare = { kind = kind, night = self.night, room = self.world:room(p), look = look }
end

-- Les façons de mourir pendant la chasse, au hasard. Tué dans une armoire : elle se referme sur toi.
local DEATHS = { "head", "ceiling", "floor", "twist", "rush" }

-- `by` : le coupable, dont la victime voit le monstre ; `death` : une mort imposée
function Round:eliminate(p, by, death)
	if not p.alive then
		return
	end
	self:beastEnd(p)
	if by then
		death = death or DEATHS[self.rng:NextInteger(1, #DEATHS)]
		table.insert(self.graves, { name = p.name, night = self.night, room = self.world:room(p), look = by.look })
		self.world:dropHead(p) -- avant de le tuer : après, il tombe en morceaux
	end
	p.alive = false
	p.carrying = false
	p.hidden = nil
	p.trappedUntil, p.inScene = nil, nil
	self:updateTorches()
	if p == self.double then
		self:endFlaw()
	end
	if p == self.cameraOwner then -- il lâche l'appareil : un autre peut le retrouver
		self.cameraOwner = nil
		self.world:placeCamera()
	end
	self.world:kill(p)
	self.world:send(p, "dead", { look = by and by.look, cry = by and by.cry, death = death })
end

-- Le Double peut-il frapper maintenant ? Explique pourquoi si ce n'est pas le cas
function Round:canStrike(p)
	if not self:isEvil(p) or self:isBeast(p) or p.beast or not p.alive or p.hidden or p.trappedUntil or self.phase ~= "HUNT" or self:outcome() then
		return false
	end
	local reason
	if self.strikes <= 0 then
		reason = "toast.hunted"
	elseif self.world:now() - self.phaseStart < self.config.AttackDelay then
		reason = "toast.early"
	elseif self:humans() <= self:reserve() then
		reason = "toast.keep"
	end
	if reason then
		self.world:send(p, "toast", { text = reason })
		return false
	end
	return true
end

-- Protégé par le Garde ? La protection ne sert qu'une fois, contre n'importe quel monstre.
function Round:shielded(victim)
	if victim ~= self.guarded then
		return false
	end
	self.guarded = nil
	self.world:sound("snap")
	self.world:send(victim, "toast", { text = "toast.saved", seconds = 5 })
	self.world:send(self.guard, "toast", { text = { k = "toast.guardWorked", name = victim.name }, seconds = 5 })
	return true
end

function Round:spend()
	self.strikes -= 1
	if self.strikes <= 0 then
		for _, evil in { self.double, self.killer } do
			self.world:send(evil, "powers", { attackUsed = true })
		end
	end
end

function Round:strike(p, victim)
	self:spend()
	if p == self.killer then
		self.world:weapon(p) -- la lame se voit : attention aux témoins
	end
	if self:shielded(victim) then
		self.world:send(p, "toast", { text = "toast.guarded" })
	else
		p.kills += 1
		local inside = type(victim.hidden) == "number"
		self:unhide(victim)
		self:screamAt(victim)
		self:spook(victim, "death")
		self:eliminate(victim, p, if inside then "closet" else nil)
	end
	return true
end

-- Le Double et son complice ne peuvent jamais se blesser : chacun sait qui est l'autre
function Round:allyOf(p)
	local ally = if p == self.double then self.killer elseif p == self.killer then self.double else nil
	return if ally and ally.alive then ally else nil
end

function Round:allyNear(p, reach)
	local ally = self:allyOf(p)
	return ally ~= nil and not ally.hidden and self.world:distance(p, ally) <= reach
end

function Round:attack(p)
	if p.beast or self:isBeast(p) then
		return self:beastGrab(p)
	end
	if not self:canStrike(p) then
		return false
	end
	local victim, best = nil, self.config.AttackRange
	for _, other in self:living() do
		-- Le vrai est protégé (il faut le procès), et un joueur caché est invisible
		if not self:isEvil(other) and other ~= self.target and not other.hidden and not other.inScene then
			local distance = self.world:distance(p, other)
			if distance <= best then
				victim, best = other, distance
			end
		end
	end
	if not victim then
		self.world:send(p, "toast", { text = if self:allyNear(p, self.config.AttackRange) then "toast.ally" else "toast.nobody" })
		return false
	end
	return self:strike(p, victim)
end

-- ===== Cachettes =====
function Round:unhide(p)
	if not p.hidden then
		return
	end
	local spot = p.hidden
	p.hidden = nil
	p.stirred = false
	if type(spot) == "table" then
		p.crawlReady = self.world:now() + self.config.PassageCooldown
	else
		p.hideReady = self.world:now() + self.config.HideCooldown
	end
	self.world:hide(p, spot, false)
end

function Round:updateHidden(everyone)
	for _, p in self.participants do
		if p.hidden and (everyone or self.world:now() >= p.hiddenUntil) then
			self:unhide(p)
		end
	end
end

-- Se cacher, sortir, ou fouiller une armoire occupée quand on est le Double
function Round:useSpot(p, spot)
	if not p.alive or p.trappedUntil or p.beast or self.phase ~= "HUNT" or self:outcome() then
		return false
	end
	if type(p.hidden) == "table" then
		return false -- dans un passage, on va jusqu'au bout
	end
	if p.hidden then
		self:unhide(p)
		return true
	end
	for _, other in self.participants do
		if other.alive and other.hidden == spot then
			if not self:isEvil(p) then
				self.world:send(p, "toast", { text = "toast.occupied" })
				return false
			elseif other == self.target or self:isEvil(other) then
				self.world:send(p, "toast", { text = "toast.nobody" })
				return false
			end
			return self:canStrike(p) and self:strike(p, other)
		end
	end
	if self.world:now() < p.hideReady then
		self.world:send(p, "toast", { text = "toast.hidewait" })
		return false
	end
	if p == self.double then
		self:endFlaw()
	end
	p.hidden = spot
	p.hiddenUntil = self.world:now() + self.config.HideTime
	p.hides += 1
	p.facts.hid, p.sniffed, p.stirred = true, false, false
	self.world:hide(p, spot, true)
	self.world:send(p, "toast", { text = { k = "toast.hidden", seconds = self.config.HideTime } })
	return true
end

-- Le Traqueur s'arrête devant l'armoire. On ne bouge plus, on ne sort plus : il écoute.
function Round:sniff(p, seconds)
	if not p.alive or type(p.hidden) ~= "number" then
		return false
	end
	p.sniffed, p.stirred = true, false
	p.hiddenUntil = math.max(p.hiddenUntil, self.world:now() + seconds + 1.5)
	self.world:send(p, "sniff", { on = true, seconds = seconds })
	return true
end

-- Il s'en va : tu as tenu
function Round:unsniff(p)
	if p.alive and p.hidden then
		p.held += 1
		self.world:send(p, "sniff", { on = false })
	end
end

-- Le joueur a bougé dans l'armoire. Un client qui ne le dirait pas n'y gagne qu'une peur en moins.
function Round:stir(p)
	if p.alive and p.sniffed and type(p.hidden) == "number" then
		p.stirred = true
	end
end

-- ===== Passages secrets =====
-- Tout le monde peut les prendre, le Double aussi. On y est intouchable, mais on fait du bruit.
function Round:crawl(p, spot)
	if not self:canInteract(p) then
		return false
	end
	if self.world:now() < p.crawlReady then
		self.world:send(p, "toast", { text = "toast.crawlwait" })
		return false
	end
	if p == self.double then
		self:endFlaw()
	end
	p.hidden = spot
	p.hiddenUntil = self.world:now() + self.config.PassageTime
	self.world:noise(p, 24)
	self.world:send(p, "crawl", { seconds = self.config.PassageTime })
	self.world:openPassage(spot, self.config.PassageTime)
	self.world:hide(p, spot, true)
	return true
end

-- ===== Un événement par nuit, pendant la chasse =====
-- « thing » reste jouable à la main, mais n'est plus tirée au sort : un seul monstre dans la maison
local EVENTS = { "fog", "lock", "alarm" }

function Round:planEvent()
	if #self.eventBag == 0 then
		self.eventBag = self.rules.shuffle(self.rng, EVENTS)
	end
	local delay = self.config.EventDelay
	self.nextEvent = self.forceEvent or table.remove(self.eventBag)
	self.eventAt = self.world:now() + delay[1] + self.rng:NextNumber() * (delay[2] - delay[1])
	self.eventEnd = nil
	for _, p in self.participants do
		p.brushed = false
	end
end

function Round:updateEvent()
	if self.phase ~= "HUNT" then
		return
	end
	local now = self.world:now()
	if self.eventAt and now >= self.eventAt then
		self.eventAt = nil
		self.eventEnd = now + self.config.EventTime[self.nextEvent]
		self.world:startEvent(self.nextEvent, self.config.EventTime[self.nextEvent])
		self.world:send(nil, "toast", { text = "event." .. self.nextEvent, seconds = 5 })
	elseif self.eventEnd and now >= self.eventEnd then
		self:stopEvent()
	elseif self.eventEnd and self.nextEvent == "thing" then
		for _, p in self:living() do
			if not p.brushed and not p.hidden and not p.trappedUntil and self.world:brushes(p) then
				self:brush(p)
			end
		end
	end
end

-- La chose ne tue pas : elle prend ta lumière et te fait lâcher ce que tu portes.
-- Le Double y a droit aussi, sinon elle le dénoncerait.
function Round:brush(p)
	p.brushed = true
	if not self:isEvil(p) then
		self:spook(p, "thing")
	end
	p.carrying = false
	p.battery = 0
	p.torch = false
	self:updateTorches()
	self:sendTorch(p)
	self.world:send(p, "brushed", {})
	self.world:send(p, "toast", { text = "toast.brushed", seconds = 5 })
end

-- Les deux copies sont à l'abri des monstres : le vrai doit arriver jusqu'au procès.
-- Comme ils ignorent les deux de la même façon, ça ne dit pas laquelle est la fausse.
function Round:spared(p)
	return p == self.double or p == self.target
end

-- Combien de morts les monstres peuvent encore faire cette nuit : sinon il n'y aurait plus personne au procès
function Round:hunger()
	local humans = self:humans()
	local appetite = if humans + self.eaten >= self.config.Hungry then 2 else 1
	if self.hard then
		return math.min(appetite + self.config.Beast.More - self.eaten, humans - self:reserve())
	end
	return appetite - self.eaten
end

function Round:humans()
	return #self:living(function(p)
		return not self:isEvil(p)
	end)
end

-- Ce que peut encore prendre celui que personne ne joue : il laisse toujours une proie aux monstres joués, et ne touche ni le Double ni son complice
function Round:edible(p)
	return not self:spared(p) and not self:isEvil(p) and self:hunger() > (if self:played() then 1 else 0)
end

-- Le monstre t'a eu : il t'arrache la tête.
-- `by` : { look, cry } de celui qui l'a pris, si ce n'est pas le monstre de la map
function Round:caught(p, by)
	if self.phase ~= "HUNT" or not p.alive or p.trappedUntil or p.inScene or p.beast or type(p.hidden) == "table" or self:spared(p) or self:hunger() <= 0 or self:outcome() then
		return false
	end
	if not (by and by.look == "fiend") and not self:edible(p) then
		return false
	end
	if self.world:sheltered(p) then -- la bulle du Garde l'arrête net
		self.world:send(p, "toast", { text = "power.saved", seconds = 4 })
		return false
	end
	local inside = type(p.hidden) == "number"
	self:unhide(p)
	if self:shielded(p) then
		return false
	end
	self.eaten += 1
	if not self:isEvil(p) then
		self:spook(p, if by and by.look == "fiend" then "beast" else "stalker", by and by.look)
	end
	self:screamAt(p)
	self:eliminate(p, by or {}, if inside then "closet" else nil)
	return true
end

function Round:stopEvent()
	self.eventAt = nil
	if self.eventEnd then
		self.eventEnd = nil
		self.world:endEvent()
	end
end

-- ===== Objets posés par le Tueur =====
function Round:placeTrap(p, kind)
	if p ~= self.killer or p.beast or not p.alive or p.hidden or p.trappedUntil or self.phase ~= "HUNT" or self:outcome() then
		return false
	end
	if (kind ~= "trap" and kind ~= "doll") or self.trapsLeft[kind] <= 0 then
		return false
	end
	local id = self.world:placeTrap(p, kind)
	if not id then
		return false
	end
	self.trapsLeft[kind] -= 1
	table.insert(self.traps, { id = id, kind = kind })
	if self.trapsLeft[kind] <= 0 then
		self.world:send(p, "powers", { gone = kind })
	end
	self.world:send(p, "toast", { text = "toast.placed." .. kind })
	return true
end

function Round:updateTraps()
	for _, p in self.participants do
		if p.trappedUntil and self.world:now() >= p.trappedUntil then
			local changed = p.inScene and p == self.double
			local prey = p.inScene and p ~= self.double
			p.trappedUntil, p.inScene = nil, nil
			self.world:snare(p, false)
			if changed and self.phase == "HUNT" then -- il redevient humain, mais pas tout à fait
				self.traceUntil = self.world:now() + self.config.TraceTime
				self.world:claw(p)
				self.world:send(p, "toast", { text = { k = "toast.trace", n = self.config.TraceTime }, seconds = 5 })
			elseif prey and self.phase == "HUNT" and not self:outcome() then
				-- Il a repris son visage volé. On croit que c'est fini.
				if not self:shielded(p) then
					self.double.kills += 1
					self:eliminate(p, self.double, "head")
				end
			end
		end
	end
	if self.traceUntil then
		if self.world:now() >= self.traceUntil or not self.double.alive then
			self.traceUntil = nil
		elseif not self.double.hidden then
			self.world:footprint(self.double)
		end
	end
	-- Le cri de la scène s'entend dans toute la map, comme une vraie mort
	if self.sceneCry and self.world:now() >= self.sceneCry.at then
		local victim = self.sceneCry.victim
		self.sceneCry = nil
		if victim.alive then
			self:screamAt(victim)
		end
	end
	if self.phase ~= "HUNT" then
		return
	end
	for i = #self.traps, 1, -1 do
		local trap = self.traps[i]
		local reach = if trap.kind == "trap" then self.config.TrapRange else self.config.DollRange
		for _, p in self:living() do
			if not self:isEvil(p) and not p.hidden and not p.trappedUntil and self.world:trapDistance(trap.id, p) <= reach then
				table.remove(self.traps, i)
				self.world:removeTrap(trap.id)
				if trap.kind == "trap" then
					p.trappedUntil = self.world:now() + self.config.TrapTime
					self.world:snare(p, true)
					self.world:sound("snap")
					self.world:send(p, "toast", { text = "toast.trapped" })
				else
					self:spook(p, "doll")
					self.world:send(p, "screamer", { kind = "doll" })
				end
				break
			end
		end
	end
end

function Round:clearTraps()
	for _, trap in self.traps do
		self.world:removeTrap(trap.id)
	end
	self.traps = {}
	self.sceneCry, self.traceUntil = nil, nil
	for _, p in self.participants do
		if p.trappedUntil then
			p.trappedUntil, p.inScene = nil, nil
			self.world:snare(p, false)
		end
	end
end

-- ===== Emotes du procès et paris des éliminés =====
local EMOTES = { pointA = true, pointB = true, scared = true, laugh = true, clap = true }

function Round:emote(p, id)
	local talking = self.phase == "QUESTION" or self.phase == "ANSWERS" or self.phase == "VOTE"
	-- Pendant le miroir, un suspect ne bouge que pour obéir
	if self.phase == "MIRROR" and p ~= self.double and p ~= self.target then
		talking = true
	end
	if not talking or not p.alive or type(id) ~= "string" or not EMOTES[id] then
		return false
	end
	if self.world:now() < p.emoteReady then
		return false
	end
	p.emoteReady = self.world:now() + self.config.EmoteCooldown
	self.world:emote(p, id)
	return true
end

function Round:bet(p, choice)
	if self.phase ~= "VOTE" or p.alive or (choice ~= "A" and choice ~= "B") then
		return false
	end
	self.bets[p.id] = choice
	self.world:send(p, "toast", { text = "toast.bet" })
	return true
end

-- Même message et même son pour une vraie mort et un faux cri
function Round:screamAt(p)
	self.world:scream(p)
	self.world:send(nil, "toast", { text = { k = "toast.scream", room = { k = self.world:room(p) } } })
end

function Round:canUsePower(p, power)
	return p == self.double
		and p.alive
		and not p.hidden
		and not p.trappedUntil
		and not p.beast
		and self.phase == "HUNT"
		and self.world:now() >= self.nextPower[power]
		and not self:outcome()
end

function Round:startCooldown(p, power, seconds)
	self.nextPower[power] = self.world:now() + seconds
	self.world:send(p, "powers", { power = power, seconds = seconds })
end

function Round:lockDoor(p)
	if not self:canUsePower(p, "lock") then
		return false
	end
	if not self.world:lockDoor(p) then
		self.world:send(p, "toast", { text = "toast.nodoor" })
		return false
	end
	self:startCooldown(p, "lock", self.config.LockCooldown)
	self.world:send(nil, "toast", { text = "toast.locked" })
	return true
end

function Round:fakeScream(p)
	if not self:canUsePower(p, "scream") then
		return false
	end
	self:startCooldown(p, "scream", self.config.ScreamCooldown)
	self:screamAt(p)
	self.world:noise(p, 80) -- un faux cri attire aussi le Traqueur : à double tranchant
	return true
end

-- ===== La transformation =====
-- Vrai si personne d'autre que le Double ne peut voir ce joueur
function Round:isolated(p)
	for _, other in self:living() do
		if other ~= p and other ~= self.double and not other.hidden then
			if self.world:distance(p, other) <= self.config.ScareAlone and self.world:sees(p, other) then
				return false
			end
		end
	end
	return true
end

function Round:canScare(p)
	return not self:isEvil(p) and not p.hidden and not p.trappedUntil and p.scaredNight ~= self.night and self:isolated(p)
end

-- Le Double devient monstre devant un joueur seul, puis lui arrache la tête. Ça lui coûte son attaque de la nuit.
function Round:scare(p)
	-- En mode difficile, un Double joué se transforme pour de vrai (Beast.luau) : plus de scène où il reste figé
	if self:canTurn(p) or not self:canUsePower(p, "scare") or not self:canStrike(p) then
		return false
	end
	local left = self.config.HuntTime - (self.world:now() - self.phaseStart)
	local victim, best = nil, self.config.ScareRange
	if left > self.config.SceneTime + 1 then
		for _, other in self:living() do
			local distance = self.world:distance(p, other)
			if other ~= p and distance <= best and self:canScare(other) and self.world:sees(p, other) then
				victim, best = other, distance
			end
		end
	end
	if not victim then
		self.world:send(p, "toast", { text = "toast.notalone" })
		return false
	end
	self:endFlaw()
	self:spend()
	local now = self.world:now()
	victim.scaredNight = self.night
	for _, one in { p, victim } do
		one.trappedUntil, one.inScene = now + self.config.SceneTime, true
		self.world:snare(one, true)
	end
	self.sceneCry = { at = now + self.config.SceneCry, victim = victim }
	self:startCooldown(p, "scare", self.config.ScareCooldown)
	self.world:faceOff(p, victim)
	self:spook(victim, "scene")
	-- Première nuit : le monstre de la map, sinon son look dirait qui est le Double.
	-- Ensuite, son identité est annoncée à tous.
	local known = self.night > 1
	self.world:send(victim, "scene", { monster = p.model, look = known and p.look or nil, cry = known and p.cry or nil })
	self.world:send(p, "toast", { text = "toast.scaring" })
	return true
end

function Round:sabotage(p)
	if not self:canUsePower(p, "sabotage") then
		return false
	end
	self:startCooldown(p, "sabotage", self.config.SabotageCooldown)
	self.fuses = math.max(0, self.fuses - 1)
	self:sendProgress()
	self.world:sabotage(self.config.SabotageDarkTime)
	self.world:send(nil, "toast", { text = "toast.sabotage" })
	return true
end

-- Le Détective ajoute une question, une seule fois par partie
function Round:detect(p)
	if p ~= self.detective or not self.canDetect or not p.alive or self.detectiveUsed then
		return false
	end
	if self.phase ~= "QUESTION" and self.phase ~= "ANSWERS" then
		return false
	end
	self.detectiveUsed = true
	self.canDetect = false
	self.extraQuestion = true
	self.world:send(p, "detective", { on = false })
	self.world:send(nil, "toast", { text = "toast.detective" })
	return true
end

-- Un mort choisit la vérité que le Médium va recevoir (une par procès)
function Round:whisper(p, index)
	local questions = self.whisperQuestions
	if not questions or (p and p.alive) or type(index) ~= "number" or not questions[index] then
		return false
	end
	self.whisperQuestions = nil
	for _, other in self.participants do
		if not other.alive then
			self.world:send(other, "whisperDone", {})
		end
	end
	if not self.medium.alive then -- parti pendant le procès
		return false
	end
	local question = questions[index]
	self.mediumKnows = true
	self.world:send(self.medium, "role", {
		text = { k = "medium.hint", q = { k = question.text }, answer = { k = question.correct } },
	})
	self.world:send(self.medium, "clue", {})
	if p then
		self.world:send(p, "toast", { text = "medium.sent" })
	end
	return true
end

function Round:offerWhisper(first, second)
	self.mediumKnows = false
	self.whisperQuestions = nil
	if not self.medium or not self.voters[self.medium.id] then
		return
	end
	local dead = {}
	for _, p in self.participants do
		if not p.alive then
			table.insert(dead, p)
		end
	end
	if #dead == 0 then
		return
	end
	self.whisperQuestions = { first, second }
	for _, p in dead do
		if not p.isBot then
			self.world:send(p, "whisper", { options = { first.id, second.id } })
		end
	end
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
	-- Le Tueur : complice du Double, à partir d'un certain nombre de participants
	self.killer = nil
	if forced == "KILLER" and player then
		self.killer = player
	elseif #self.participants >= self.config.KillerFrom then
		local pool = {}
		for _, p in self.participants do
			if p ~= double and not (forced and p == player) then
				table.insert(pool, p)
			end
		end
		if self.hard then -- la Bête se joue : un vrai joueur, s'il en reste un
			local real = {}
			for _, p in pool do
				if not p.isBot then
					table.insert(real, p)
				end
			end
			pool = if #real > 0 then real else pool
		end
		self.killer = pool[self.rng:NextInteger(1, #pool)]
	end
	self.forcedTarget = if forced == "TARGET" then player else nil
	-- On ne copie pas celui qui teste un métier : il doit pouvoir voter et s'en servir
	local spared = forced == "WITNESS" or forced ~= nil and table.find(JOBS, string.lower(forced)) ~= nil
	self.avoidTarget = if spared then player else nil
end

-- Détective, Médium et Garde parmi les humains, joueurs avant bots
function Round:assignJobs(forced)
	local players, bots = {}, {}
	for _, p in self.participants do
		if not self:isEvil(p) then
			table.insert(if p.isBot then bots else players, p)
		end
	end
	local order = self.rules.shuffle(self.rng, players)
	for _, p in self.rules.shuffle(self.rng, bots) do
		table.insert(order, p)
	end
	local jobs = self.rules.shuffle(self.rng, if #order >= 3 then { "detective", "medium", "guard" } else { "detective", "medium" })
	local wanted = forced and table.find(jobs, string.lower(forced))
	if wanted then
		jobs[1], jobs[wanted] = jobs[wanted], jobs[1] -- le premier de la liste est un joueur
	end
	for i, job in jobs do
		self[job] = order[i]
	end
end

function Round:chooseTarget()
	if self.forcedTarget and self.forcedTarget.alive then
		return self.forcedTarget
	end
	local humans = self:living(function(p)
		return not self:isEvil(p) and p ~= self.avoidTarget
	end)
	if #humans == 0 then
		humans = self:living(function(p)
			return not self:isEvil(p)
		end)
	end
	local fresh = {}
	for _, p in humans do
		if not self.copied[p.id] then
			table.insert(fresh, p)
		end
	end
	local pool = if #fresh > 0 then fresh else humans
	return pool[self.rng:NextInteger(1, #pool)]
end

-- Chacun reçoit son mot et celui d'UN autre joueur : quelqu'un peut donc démentir le Double
function Round:giveWords()
	local circle = self.rules.shuffle(self.rng, self:living())
	local words = self.rules.shuffle(self.rng, self.config.Words)
	for i, p in circle do
		p.word = words[(i - 1) % #words + 1]
	end
	for i, p in circle do
		local other = circle[i % #circle + 1]
		p.knows = if other ~= p then other.name else nil
		self.world:send(p, "memo", {
			text = { k = "memo.word", own = { k = p.word }, name = other.name, other = { k = other.word } },
		})
	end
end

function Round:calm()
	self.target = nil
	self:comeBack()
	for _, p in self.participants do
		self.questions.fresh(p)
	end
	self.world:nightfall(self.night)
	-- Partagé entre le Double et le Tueur : le premier qui frappe l'utilise
	self.strikes = if #self:living() >= self.config.BigGroup then 2 else 1
	self.eaten = 0 -- morts dues aux monstres cette nuit
	self.trapsLeft = { trap = self.config.TrapsPerNight, doll = self.config.DollsPerNight }
	local totems = self.rules.shuffle(self.rng, self.config.Totems)
	for i, p in self:living() do
		p.totem = totems[(i - 1) % #totems + 1]
		self.world:plate(p, p.name, p.totem)
	end
	self.world:lights("night")
	self.world:scatter(self:living())
	for _, p in self:living() do
		p.torch, p.battery = true, self.config.TorchTime -- sans elle, on ne voit rien
	end
	if self.night == 1 then
		self:setPhase(
			"CALM",
			self.config.CalmTime,
			"calm.title",
			"calm.sub"
		)
		for _, p in self.participants do
			self.world:send(p, "role", {
				isDouble = p == self.double,
				isKiller = p == self.killer,
				isBeast = self:isBeast(p),
				turns = self:canTurn(p),
				card = if p == self.double then (if self:canTurn(p) then "double.hard" else "double") elseif self:isBeast(p) then "beast" elseif p == self.killer then "killer" else self:jobOf(p) or "human",
				text = if p == self.double then "role.double" elseif self:isBeast(p) then "role.beast" elseif p == self.killer then "role.killer" else "role.human",
			})
		end
		for _, job in JOBS do
			if self[job] then
				self.world:send(self[job], "power", { job = job })
			end
		end
		if self.killer then
			self.world:send(self.killer, "job", { text = { k = if self:isBeast(self.killer) then "job.beast" else "job.killer", name = self.double.name } })
			self.world:send(self.double, "job", { text = { k = if self:isBeast(self.killer) then "job.ally.beast" else "job.ally", name = self.killer.name } })
		end
		if self.hard then
			self.world:send(nil, "toast", { text = "toast.hard", seconds = 9 })
		end
	else
		self:setPhase(
			"CALM",
			self.config.CalmTime,
			{ k = "calm2.title", name = self.double.name },
			"calm2.sub"
		)
	end
	self:giveWords()
	self:giveTasks()
	for _, p in self:living() do
		self.world:voice(p, true)
	end
	self:resetCamera()
	self:offerGuard()
	self.world:stockBasement()
	self:sendProgress()
	self:waitPhase(self.config.CalmTime)
	self.lastGuarded, self.guardOptions = self.guarded, nil
end

-- Un éliminé qui a démasqué le Double au procès revient d'entre les morts, une seule fois par partie
function Round:comeBack()
	local p = self.returning
	self.returning = nil
	if not p or p.alive or p.revived or self:outcome() or not self.world:revive(p) then
		return
	end
	self.returns -= 1
	p.alive, p.revived = true, true
	p.carrying, p.hidden, p.trappedUntil, p.inScene, p.game = false, nil, nil, nil, nil
	p.torch, p.lit, p.battery = false, false, self.config.TorchTime
	p.hideReady, p.crawlReady = 0, 0
	self.world:send(p, "revived", {})
	self.world:send(nil, "toast", { text = { k = "toast.revived", name = p.name }, seconds = 6 })
end

function Round:blackout()
	self:updateHidden(true) -- personne ne reste dans un passage
	for _, p in self:living() do
		p.room = self.world:room(p)
		p.path, p.roomNight = { p.room }, self.night
	end
	self:setPhase("BLACKOUT", self.config.BlackoutTime, "blackout.title", "")
	local finish = self.world:now() + self.config.BlackoutTime
	self.world:send(nil, "blackout", { on = true })
	self.world:sound("blackout")
	self.world:sound("howl")
	self.world:lights("off")
	self.world:wait(1) -- laisse l'écran devenir noir avant toute transformation
	-- Quelqu'un a pu quitter la partie pendant l'attente
	if not self:outcome() then
		self.target = self:chooseTarget()
	end
	if self.target then
		self.copied[self.target.id] = true
		self.world:look(self.double, self.target)
		-- Une voix se reconnaît : les deux copies se taisent jusqu'au verdict
		for _, p in { self.double, self.target } do
			self.world:voice(p, false)
			self.world:send(p, "toast", { text = "toast.muted", seconds = 5 })
		end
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
	for _, p in self:living() do
		p.torch = true -- tout le monde commence allumé : à chacun d'économiser
	end
	self:setPhase(
		"HUNT",
		self.config.HuntTime,
		{ k = "hunt.title", name = self.target.name },
		"hunt.sub"
	)
	for _, p in self:living() do
		local key = "role.hunt.witness"
		if p == self.double then
			key = if self:canTurn(p) then "role.hunt.double.hard" else "role.hunt.double"
		elseif p == self.killer then
			key = if self:isBeast(p) then "role.hunt.beast" else "role.hunt.killer"
		elseif p == self.target then
			key = "role.hunt.target"
		end
		self.world:send(p, "role", {
			isDouble = p == self.double,
			isTarget = p == self.target,
			isKiller = p == self.killer,
			isBeast = self:isBeast(p), -- sans ça, il perdait sa transformation dès la nuit 2
			turns = self:canTurn(p),
			text = { k = key, name = self.target.name },
		})
	end
	-- Le Double vole aussi UN souvenir : il a toujours de quoi mentir
	local memories = {}
	for _, question in self:makeQuestions() do
		if question.still then
			table.insert(memories, question)
		end
	end
	local memory = memories[self.rng:NextInteger(1, #memories)]
	self.world:send(self.double, "job", {
		text = { k = "job.memory", q = { k = memory.text }, answer = { k = memory.correct } },
	})
	self:planEvent()
	-- Certaines nuits, celui qui rôde est aveugle. En mode difficile, toujours : impossible de savoir s'il est joué.
	local blind = self.hard or self.rng:NextNumber() < (self.config.BlindNight[self.night] or 0)
	self.world:startStalker(self.night, if blind then "beast" else nil)
	if blind then
		self.world:send(nil, "toast", { text = "toast.blind", seconds = 9 })
	end
	self:waitPhase(self.config.HuntTime)
	self:beastEnd(self.double)
	self:beastEnd(self.killer)
	self.world:stopStalker()
	self:stopEvent()
	self:endDuos()
	self:updateHidden(true)
	self:endFlaw()
	self:clearTraps()
	if self.killer then
		self.world:send(self.killer, "powers", { hide = true })
	end
	self.world:send(self.double, "powers", { hide = true })
end

function Round:trialValid()
	return self.target.alive and self.double.alive and not self:outcome()
end

local MOVES = { "reach", "turn", "bow" }

-- Un suspect fait un geste : un seul par ordre, et on note en combien de temps
function Round:reflect(p, move)
	local turn = self.mirrorTurn
	if self.phase ~= "MIRROR" or not turn or not self.suspects or turn.done[p.id] then
		return false
	end
	if (p ~= self.suspects.A and p ~= self.suspects.B) or not table.find(MOVES, move) then
		return false
	end
	turn.done[p.id] = { good = move == turn.move, time = self.world:now() - turn.at }
	self.world:gesture(p, move)
	return true
end

-- Le Test du miroir : tout le monde voit l'ordre, sauf le Double, qui l'apprend `MirrorLag` plus tard.
-- Il peut attendre, imiter l'autre, ou deviner. Renvoie le côté nettement plus lent, ou nil.
function Round:mirror(stop)
	local config, world, rng = self.config, self.world, self.rng
	self:setPhase("MIRROR", config.MirrorTurns * (config.MirrorTime + config.MirrorGap[2]), "mirror.title", "mirror.sub")
	world:mirrorView(true)
	world:send(self.target, "toast", { text = "mirror.real", seconds = 3 })
	world:send(self.double, "toast", { text = "mirror.double", seconds = 3 })
	self:waitPhase(2.5, stop) -- le temps de lire
	local slow, last = { A = 0, B = 0 }, nil
	local shade = rng:NextInteger(2, config.MirrorTurns) -- avant cet ordre, la lumière saute
	for i = 1, config.MirrorTurns do
		if i == shade and not stop() then
			world:mirrorShade()
			self:waitPhase(2, stop)
		end
		self:waitPhase(rng:NextNumber(config.MirrorGap[1], config.MirrorGap[2]), stop)
		if stop() then
			break
		end
		local move
		repeat
			move = MOVES[rng:NextInteger(1, #MOVES)]
		until move ~= last
		last = move
		local turn = { move = move, at = world:now(), done = {} }
		self.mirrorTurn = turn
		local plans = {}
		for side, suspect in self.suspects do
			if suspect.isBot then
				local late = if suspect == self.double then config.MirrorLag else 0
				local guess = late > 0 and rng:NextNumber() < 0.25 -- il tente sa chance
				plans[suspect] = {
					at = rng:NextNumber(0.55, 1.15) + (if guess then 0 else late),
					move = if guess or rng:NextNumber() < 0.05 then MOVES[rng:NextInteger(1, #MOVES)] else move,
				}
			else
				world:send(suspect, "mirrorTurn", { side = side })
			end
		end
		for _, p in self.participants do
			if p ~= self.double then
				world:send(p, "order", { move = move })
			end
		end
		local told = false
		self:waitPhase(config.MirrorTime, function()
			local passed = world:now() - turn.at
			if not told and passed >= config.MirrorLag then
				told = true
				world:send(self.double, "order", { move = move })
			end
			for suspect, plan in plans do
				if passed >= plan.at then
					self:reflect(suspect, plan.move)
				end
			end
			return stop()
		end)
		self.mirrorTurn = nil
		for side, suspect in self.suspects do
			local done = turn.done[suspect.id]
			slow[side] += if done and done.good then done.time else config.MirrorTime
		end
	end
	world:mirrorView(false)
	return if math.abs(slow.A - slow.B) < 0.6 then nil elseif slow.A > slow.B then "A" else "B"
end

-- Contre-interrogatoire : les votants choisissent la dernière question. `at` : sa place dans la liste.
function Round:cross(questions, at, stop)
	if not questions[at + 1] then
		return
	end
	local choice = { questions[at], questions[at + 1] }
	self.crossVotes = {}
	self:setPhase("CROSS", self.config.CrossTime, "cross.title", "cross.sub")
	local voters = self:living(function(p)
		return self.voters[p.id] == true
	end)
	for _, p in voters do
		if p.isBot then
			self:pickQuestion(p, self.rng:NextInteger(1, 2))
		else
			self.world:send(p, "cross", { options = { choice[1].text, choice[2].text } })
		end
	end
	local shownAt = self.world:now()
	self:waitPhase(self.config.CrossTime, function()
		for _, p in voters do
			if p.alive and not self.crossVotes[p.id] then
				return stop()
			end
		end
		return stop() or self.world:now() - shownAt >= 3
	end)
	local count = { 0, 0 }
	for _, index in self.crossVotes do
		count[index] += 1
	end
	self.crossVotes = nil
	if count[2] > count[1] then
		questions[at], questions[at + 1] = choice[2], choice[1]
	end
end

function Round:pickQuestion(p, index)
	if self.phase ~= "CROSS" or not self.crossVotes or not self.voters[p.id] or not p.alive or (index ~= 1 and index ~= 2) then
		return false
	end
	self.crossVotes[p.id] = index
	return true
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
	local plan = config.Trials[math.min(self.night, #config.Trials)]
	world:trial(self.suspects.A, self.suspects.B, voters)
	world:court(self.night)
	local function stop()
		return not self:trialValid()
	end
	self:setPhase("OPENING", config.OpeningTime, "trial." .. self.night .. ".title", "trial." .. self.night .. ".sub")
	self:waitPhase(config.OpeningTime, stop)

	-- La photo de la nuit, vue par tous. Elle seule dit qui, de A ou de B, faisait quoi.
	local photo = self.photo
	if photo and not stop() then
		self:setPhase("PHOTO", config.PhotoTime, "photo.title", { k = "photo.sub", room = { k = photo.room } })
		world:showPhoto(self.suspects)
		self:waitPhase(config.PhotoTime, stop)
		world:hidePhoto()
	end

	local questions = self:makeQuestions()
	local score = { A = 0, B = 0 }
	self.extraQuestion = false
	self.canDetect = self.detective.alive and self.voters[self.detective.id] == true and not self.detectiveUsed
	local i = 0
	while not stop() and i < math.min(plan.questions + (if plan.cross then 1 else 0) + (if self.extraQuestion then 1 else 0), #questions) do
		i += 1
		if plan.cross and i == plan.questions + 1 then
			self:cross(questions, i, stop)
			if stop() then
				break
			end
		end
		local question = questions[i]
		self.question = question
		self.asked[question.key] = true
		self.answers = {}
		self:setPhase("QUESTION", config.QuestionTime, "question.title", question.text)
		if i == 1 then
			self:offerWhisper(questions[1], questions[2])
			if self.canDetect and not self.detective.isBot then
				world:send(self.detective, "detective", { on = true })
			end
		elseif i == plan.questions and self.canDetect and self.detective.isBot then
			if self.rng:NextNumber() < config.BotDetectiveChance then
				self:detect(self.detective)
			end
		end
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
		if self.whisperQuestions then -- aucun mort n'a choisi à temps
			self:whisper(nil, self.rng:NextInteger(1, 2))
		end
		self.phase = "ANSWERS"
		local payload = { text = question.text }
		for side, suspect in self.suspects do
			payload[side] = self.answers[suspect.id] or "silence"
			if payload[side] == question.correct then
				score[side] += 1
			end
		end
		world:send(nil, "answers", payload)
		self:waitPhase(config.AnswerShowTime, stop)
	end

	self.canDetect = false
	self.whisperQuestions = nil
	local slower, failed = nil, nil
	if plan.mirror and not stop() then
		slower = self:mirror(stop)
	end
	if not stop() then
		world:mirrorView(true)
		failed = self:finale(plan.final, stop)
		world:mirrorView(false)
	end
	if not stop() then
		self.votes = {}
		self.bets = {}
		self:setPhase("VOTE", config.VoteTime, "vote.title", "vote.sub")
		for _, p in voters do
			if p.isBot then
				local choice = if self.rng:NextInteger(1, 2) == 1 then "A" else "B"
				if score.A ~= score.B and self.rng:NextNumber() < config.BotVoteSmart then
					choice = if score.A < score.B then "A" else "B"
				end
				if slower and self.rng:NextNumber() < config.BotMirrorTrust then
					choice = slower
				end
				if failed and self.rng:NextNumber() < config.BotFinalTrust then
					choice = failed
				end
				if photo and photo.proof and self.rng:NextNumber() < config.BotPhotoTrust then
					choice = if self.suspects.A == self.double then "A" else "B"
				end
				if p == self.killer then -- le complice protège le Double
					choice = if self.suspects.A == self.double then "B" else "A"
				elseif p == self.medium and self.mediumKnows and self.rng:NextNumber() < 0.6 then
					choice = if self.suspects.A == self.double then "A" else "B"
				end
				self:vote(p, choice)
				if self.rng:NextNumber() < 0.6 then
					self:emote(p, "point" .. choice)
				end
			else
				world:send(p, "vote", {})
			end
		end
		for _, p in self.participants do
			if not p.alive and not p.isBot then
				world:send(p, "bet", {})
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
		local doubleSide = if self.suspects.A == self.double then "A" else "B"
		for _, p in voters do
			if self.votes[p.id] == doubleSide and p ~= self.killer then
				p.goodVotes += 1
			end
		end
		for _, p in self.participants do
			if self.bets[p.id] == doubleSide then
				p.goodBets += 1
			end
		end
		-- Les complices savaient : leur pari ne vaut pas un retour
		local seers = {}
		for _, p in self.participants do
			if self.bets[p.id] == doubleSide and not p.alive and not p.revived and not self:isEvil(p) then
				table.insert(seers, p)
			end
		end
		self.returning = if #seers > 0 and self.returns > 0 and self.night < self.config.MaxNights then seers[self.rng:NextInteger(1, #seers)] else nil
		local caught = chosen == self.double
		local escapes = caught and self.masks > 1
		self.phase = "REVEAL"
		world:send(nil, "reveal", {
			side = side,
			wasDouble = caught,
			escapes = escapes,
			name = self.target.name,
			doubleName = self.double.name,
		})
		world:wait(3) -- suspense : le client affiche « Le groupe a choisi… »
		world:sound("reveal")
		world:reveal(self.suspects, self.double, side)
		world:wait(config.RevealTime - 3)
		if caught then
			self.masks -= 1
			self.unmasked = self.masks <= 0
			self:sendProgress()
		end
		if chosen and not escapes then
			world:sentence(chosen, plan.sentence) -- tout le monde le voit partir
			self:eliminate(chosen, nil, plan.sentence)
		end
		if self.returning and not self:outcome() then
			world:send(self.returning, "toast", { text = "toast.returning", seconds = 6 })
		end
	end
	self.question = nil
	self.mirrorTurn = nil
	self.suspects = nil
	world:endTrial(self:living())
end

function Round:run(forced)
	self:chooseRoles(forced)
	self:assignJobs(forced)
	if self.hard then -- choisi après la création de la partie
		self.needed -= math.floor(#self.participants * (self.config.FusesPerParticipant - self.config.FusesHard))
	end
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
		self.previousTarget = self.target
		self.world:look(self.double, self.double)
	end
	local winner = self:outcome() or "DOUBLE" -- les nuits sont écoulées
	-- Pourquoi ça s'arrête : écrit en toutes lettres sur l'écran de fin
	local reason = if winner == "HUMANS"
		then (if self.fuses >= self.needed then "escaped" elseif self.unmasked then "unmasked" else "left")
		else (if self:outcome() then "alone" else "nights")
	self.phase = "END"
	self:endFlaw()
	for _, p in self:living() do
		self.world:voice(p, true)
	end
	self:updateTorches()
	self.world:send(nil, "end", {
		grave = self.graves[1], -- la première tête arrachée : personne n'a envie que ce soit la sienne
		winner = winner,
		doubleName = self.double.name,
		killerName = self.killer and self.killer.name,
		escaped = self.fuses >= self.needed,
		reason = reason,
		duration = self.config.EndTime,
		finale = self.world:finale(self.double),
	})
	return winner
end

return Round
