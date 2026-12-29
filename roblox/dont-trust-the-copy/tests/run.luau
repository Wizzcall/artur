-- Lancer : luau tests/run.luau   (simule des centaines de parties, sans Roblox)
-- run.sh la lance en 4 parts, en même temps : chacune joue un quart des parties (PARTS, défini par run.sh)
local PARTS = PARTS or 1
math.randomseed(os.time() + (PART or 0) * 7919)
local function share(n) return math.ceil(n / PARTS) end
local Rules = require("../src/shared/Rules")
local Config = require("./config_stub")
local Duo = require("../src/server/Duo")
local Round = require("../src/server/Round").setup(require("../src/server/Questions"), Duo, require("../src/server/Beast"), require("../src/server/Finals"), require("../src/server/War"))

local Texts = require("../src/shared/Texts")
local Profile = require("../src/server/Profile")

-- Textes : deux langues, mêmes variables, pseudos piégés sans effet
for key, entry in Texts.all do
	assert(#entry == 2, key)
	local function vars(s) local l = {} for v in string.gmatch(s, "{(%w+)}") do table.insert(l, v) end table.sort(l) return table.concat(l, ",") end
	assert(vars(entry[1]) == vars(entry[2]), "variables différentes : " .. key)
end
assert(Texts.get("en", { k = "role.hunt.witness", name = "%1 {side}" }) == "Find out which %1 {side} is real.")
assert(Texts.get("fr", "🦊") == "🦊")

-- Sauvegarde : deux serveurs en parallèle ne s'effacent pas
local gain1, gain2 = Profile.empty(), Profile.empty()
gain1.coins, gain1.owned.fire = 50, true
gain2.coins, gain2.owned.gold = -20, true
local merged = Profile.merge(Profile.merge({ coins = 100 }, gain1), gain2)
assert(merged.coins == 130 and merged.owned.fire and merged.owned.gold)
assert(Profile.merge(nil, Profile.empty()).coins == 0)

-- Bonus du jour : une fois par jour, même sur deux serveurs ; série perdue après un trou
local day1 = Profile.merge(nil, Profile.empty(100))
assert(day1.coins == 20 and day1.daily.streak == 1)
assert(Profile.merge(day1, Profile.empty(100)).coins == 20, "bonus pris deux fois")
local day2 = Profile.merge(day1, Profile.empty(101))
assert(day2.coins == 50 and day2.daily.streak == 2)
assert(Profile.merge(day2, Profile.empty(105)).daily.streak == 1, "série non remise à zéro")
-- Achats : un reçu rejoué ne crédite qu'une fois
local bought = Profile.empty()
bought.receipts.r1 = 300
local paid = Profile.merge(nil, bought)
assert(paid.coins == 300 and Profile.merge(paid, bought).coins == 300, "achat crédité deux fois")
assert(Profile.combine(bought, bought).receipts.r1 == 300)
-- Missions : récompense unique, progrès additionnés, remise à zéro le lendemain
for day = 100, 112 do
	local list = Profile.missionsFor(day)
	assert(list[1].id ~= list[2].id and list[2].id ~= list[3].id and list[1].id ~= list[3].id)
	for _, m in list do assert(Texts.all["mission." .. m.stat], m.stat) end
end
local m = Profile.missionsFor(100)[1]
local base = Profile.merge(nil, Profile.empty(100))
local half = Profile.empty(100)
half.missions.progress[m.stat] = math.ceil(m.goal / 2)
local once = Profile.merge(Profile.merge(base, half), half)
assert(once.missions.done[m.id] and once.coins >= base.coins + m.coins, "mission non payée")
assert(Profile.merge(once, half).coins == once.coins or not Profile.merge(once, half).missions.done[m.id] == false)
assert(Profile.merge(once, Profile.empty(100)).coins == once.coins, "mission payée deux fois")
assert(next(Profile.merge(once, Profile.empty(101)).missions.done) == nil)
-- Boutons cachés : le choix est gardé
local quietKeys = Profile.empty(100)
quietKeys.hideKeys = true
assert(Profile.merge(base, quietKeys).hideKeys and Profile.combine(half, quietKeys).hideKeys and not Profile.combine(quietKeys, half).hideKeys)
-- Échec d'écriture : rien n'est perdu
local both = Profile.combine(half, half)
assert(both.missions.progress[m.stat] == 2 * math.ceil(m.goal / 2))

local function known(message)
	if message == "" then return end
	local key = if type(message) == "table" then message.k else message
	assert(Texts.all[key], "texte manquant : " .. tostring(key))
	assert(not string.find(Texts.get("fr", message), "{%w+}"), "variable oubliée : " .. key)
end

local function rngNew()
	return {
		NextInteger = function(_, a, b) return math.random(a, b) end,
		NextNumber = function(_) return math.random() end,
	}
end

-- Règles
assert(Rules.tally({ a = "A", b = "B" }) == nil, "égalité")
assert(Rules.tally({ a = "A", b = "A", c = "B" }) == "A")
assert(Rules.tally({ a = "SKIP", b = "B" }) == nil)
assert(Rules.tally({}) == nil)
assert(Rules.outcome(false, 1) == "HUMANS")
assert(Rules.outcome(true, 1) == "DOUBLE")
assert(Rules.outcome(true, 2) == nil)
for _ = 1, 200 do
	local o = Rules.options(rngNew(), Config.Totems, "🦊", 4)
	assert(#o == 4 and table.find(o, "🦊"))
end

local WAR_CLAW = 0.04 -- hypothèse : une griffe qui porte toutes les 7 s environ, une balle sur cinq qui touche
local askedKinds, duoGiven = {}, 0
local scenes, prints, flat, packs = 0, 0, 0, 0
local Levels = require("../src/shared/Levels")
local spooks, awarded = 0, 0
local reasons = {}
local tally = { duoDone = 0, duoWrong = 0, back = 0, sniffed = 0, held = 0, eaten = 0, scareKill = 0, full = 0, crawl = 0, heavy = 0, event = 0, brushed = 0, flaw = 0, saved = 0, photo = 0, proof = 0, haunt = 0, say = 0, muted = 0, blind = 0, turned = 0, heads = 0, beastHit = 0, beastKill = 0, leap = 0, echo = 0, climb = 0, death_head = 0, death_ceiling = 0, death_floor = 0, death_closet = 0, death_twist = 0, death_rush = 0, death_shot = 0, cross = 0, sentence = 0, stare = 0, dark = 0, relit = 0, spared = 0, war = 0, camo = 0, shots = 0, slain = 0, risen = 0, breath = 0, smelled = 0, gasp = 0, mauled = 0, ally = 0, doubleTurned = 0 }
local function simulate(playerCount, forced, leaver, size, hard)
	size = size or 8
	local time, rng = 0, rngNew()
	local round
	local people, seen, caught = {}, {}, 0
	for i = 1, size do
		people[i] = { id = tostring(i), name = "P" .. i, isBot = i > playerCount, look = "gold", cry = "deep" }
	end
	local world = {}
	local near, heavy, prowling = true, false, false
	local leaveAt = if leaver then math.random() * 150 else math.huge
	function world:now() return time end
	function world:wait(dt)
		time += dt
		if time >= leaveAt then
			leaveAt = math.huge
			local who = (if leaver == "DOUBLE" then round.double elseif leaver == "TARGET" then (round.target or people[1]) else people[math.random(1, size)])
			who.gone = true; round:eliminate(who)
		end
		for _, p in round:living() do
			if math.random() < dt / 14 then
				if p.carrying then local was, load = round.fuses, p.load; if round:deposit(p) then assert(round.fuses == was + load) end else local big = heavy and math.random() < 0.1; if round:pickup(p, big) and big then heavy = false; tally.heavy += 1; assert(p.load == Config.HeavyFuse) end end
			end
		end
		for _, p in round:living() do
			if math.random() < 0.003 then round:useSpot(p, math.random(1, 4)) end
			if math.random() < dt / 90 and round:canInteract(p) then
				local before, done = round.fuses, 0
				for _, item in p.tasks do if not item.done then assert(round:doTask(p, item.kind)); assert(not round:doTask(p, item.kind), "mission faite deux fois"); break end end
				for _, item in p.tasks do if item.done then done += 1 end end
				assert(round.fuses - before <= (if round:isEvil(p) then 0 else Config.TaskFuses), "fusible en trop")
			end
			if type(p.hidden) == "number" then assert(round.phase == "HUNT", "caché hors de la chasse") elseif p.hidden then assert(round.phase == "HUNT" or round.phase == "CALM", "coincé dans un passage"); assert(not round:useSpot(p, 1) and not round:pickup(p)) end
			if p.duo and not p.duo.done then
				if math.random() < 0.012 then round:openDuo(p) elseif math.random() < 0.004 then round:closeDuo(p) end
				local before, was = round.fuses, p.duo.round
				local x = math.random()
				if x < 0.1 then
					local kind, move = Duo.Kinds[p.duo.kind], nil
					if kind.pull then move = if p.duo.cue then "pull" else nil
					elseif p == p.duo.a then move = p.duo.secret[#p.duo.sent + 1] else move = p.duo.sent[#p.duo.typed + 1] end
					if move and math.random() < 0.02 then move = math.random(1, Duo.Signs) end
					if move then round:actDuo(p, move) end
				elseif x < 0.21 then assert(not round:actDuo(p, "HACK") and not round:actDuo(p, 99) and not round:actDuo(p, 1.5) and not round:actDuo(p, {})) end
				assert(round.fuses - before == 0 or (round.fuses - before == Config.DuoFuses and p.duo.done), "fusibles du duo")
				if p.duo.done then tally.duoDone += 1; assert(not round:actDuo(p, 1) and not round:openDuo(p) and round:duoPartner(p).duosDone > 0) end
			end
			if type(p.hidden) == "number" and math.random() < 0.02 then
				if round:sniff(p, 4) then assert(p.hiddenUntil >= time + 5); round:stir(p); assert(p.stirred); tally.sniffed += 1; local h = p.held; round:unsniff(p); assert(p.held == h + 1); tally.held += 1 end
			end
			if math.random() < 0.01 and p.facts then round:usedDoor(p, { "hall", "gym" }) end
			if math.random() < 0.002 and round:crawl(p, { passage = 1, from = 1, to = 2 }) then tally.crawl += 1; assert(p.hidden and not round:crawl(p, { passage = 1, from = 1, to = 2 })) end
		end
		assert(prowling == (round.phase == "HUNT"), "Traqueur hors de la chasse")
		if math.random() < dt / 22 then
			local p = people[math.random(1, size)]
			local ok = not p.alive or p.trappedUntil or type(p.hidden) == "table" or round.phase ~= "HUNT" or p == round.double or p == round.target or p.beast or not round:edible(p)
			local hunger, before = round:hunger(), round.eaten
			local got = round:caught(p)
			assert(not (ok and got), "attrapé à tort")
			assert(not (got and hunger <= 0), "le monstre mange trop")
			if got then assert(not p.alive and round.eaten == before + 1 and round.eaten <= (if round.hard then 3 else 2), "attrapé mais vivant"); tally.eaten += 1 end
		end
		if math.random() < 0.03 then
			local p = people[math.random(1, size)]
			local job, fresh = round:jobOf(p), p.powerNight ~= round.night
			local free = round:canInteract(p)
			if round:usePower(p) then
				assert(job and free and fresh and round.phase == "HUNT" and not round:isEvil(p), "pouvoir volé")
				assert(not round:usePower(p), "deux pouvoirs la même nuit")
				tally[job] = (tally[job] or 0) + 1
			end
		end
		if round.phase ~= "WAR" and round.double.alive and math.random() < 0.05 then round:attack(round.double) end
		if round.killer then
			assert(round.killer ~= round.double and round.killer ~= round.target and round.killer ~= round.medium and round.killer ~= round.detective, "rôle en double")
			if round.phase ~= "WAR" and round.killer.alive and math.random() < 0.05 then round:attack(round.killer) end
			if math.random() < 0.02 then round:placeTrap(round.killer, if math.random() < 0.5 then "trap" else "doll") end
		end
		for _, p in people do if p.trappedUntil then assert(p.alive and (p.inScene or not round:isEvil(p)) and not round:canInteract(p) and round.phase == "HUNT") end end
		if math.random() < 0.03 then
			local ok = round:scare(round.double)
			if ok then
				local victims = 0
				for _, p in people do if p.inScene and p ~= round.double then victims += 1; assert(p.scaredNight == round.night and not round:isEvil(p)) end end
				assert(victims == 1 and not round:scare(round.double) and not round:attack(round.double), "Double libre pendant la scène")
				scenes += 1
			end
		end
		if math.random() < 0.004 then
			local p = people[math.random(1, size)]
			if round:canInteract(p) and p.tasks[1] and not p.tasks[1].done then
				assert(round:startTask(p, p.tasks[1].kind) and not round:finishTask(p), "mission trop rapide")
				p.game.at -= 10; near = false; assert(not round:finishTask(p), "mission à distance"); near = true
				assert(round:finishTask(p) and not round:finishTask(p))
			end
		end
		for _, p in people do
			assert(p.battery >= 0 and p.battery <= Config.TorchTime, "pile impossible")
			assert(not p.lit or (p.alive and p.battery > 0 and (round.phase == "CALM" or round.phase == "HUNT" or round.phase == "WAR")), "lampe allumée à tort")
			if p.battery == 0 then flat += 1; assert(not round:toggleTorch(p), "lampe vide rallumée") end
			if math.random() < 0.004 then round:toggleTorch(p) end
			if math.random() < 0.003 and round:takeBattery(p) then packs += 1 end
		end
		-- Défauts, photo, fantômes, phrases
		assert(not round.double.flawed or (round.phase == "HUNT" and round.double.alive and not round.double.hidden), "défaut au mauvais moment")
		for _, p in people do
			local x = math.random()
			if x < 0.004 then round:takeCamera(p)
			elseif x < 0.02 then
				local had = round.cameraOwner == p
				if round:shoot(p, 1) then assert(had and round.phase == "HUNT" and round.cameraOwner == nil) end
			elseif x < 0.03 then
				local dead = not p.alive
				local before = p.sayReady
				if round:say(p, "alone") then assert(not dead and before <= time and not round:say(p, "alone"), "phrase illégitime"); tally.say += 1 end
				assert(not round:say(p, "HACK") and not round:say(p, {}))
			elseif x < 0.04 then
				if round:haunt(p, "door", people[math.random(1, size)]) then assert(not p.alive and round.phase == "HUNT" and not round:haunt(p, "door", round.double)); tally.haunt += 1 end
				assert(not round:haunt(p, "write", people[1], 99) and not round:haunt(p, "write", people[1], "x"))
				assert(not round:haunt(p, "HACK", people[1]) and not round:haunt(p, "door", nil))
			elseif x < 0.045 then
				assert(not round:protect(p, 99) and not round:protect(p, "x"))
				if p ~= round.guard then assert(not round:protect(p, 1), "faux Garde") end
			end
		end
		for _, p in people do
			if p.beast and round.phase ~= "WAR" then assert(round.hard and (p == round.killer or p == round.double) and not p.isBot and p.alive and not p.hidden and not p.carrying and not p.lit and round.phase == "HUNT", "Bête impossible") end
			local x = math.random()
			if round.hard and (p == round.killer or p == round.double) and not p.isBot then assert(round:canTurn(p)) end
			if not round:canTurn(p) then
				if x < 0.01 and round.phase ~= "WAR" then assert(not round:beastTurn(p) and not round:beastLeap(p) and not round:beastEcho(p) and not round:beastClimb(p) and not round:beastGrab(p), "fausse Bête") end
			elseif x < 0.05 and not p.beast then round:beastTurn(p)
			elseif p.beast then
				if round.phase == "WAR" then if x < 0.02 then round:beastLeap(p) elseif x < 0.04 then round:beastClimb(p) elseif x < 0.05 then round:beastEcho(p) elseif x < 0.06 then assert(not round:beastTurn(p), "redevenu humain en pleine chasse finale") end
				elseif x < 0.3 then
					local before, eaten = p.kills, round.eaten
					if round:attack(p) then tally.beastHit += 1 end
					if p.kills > before then tally.beastKill += 1; assert(round.eaten == eaten + 1 and round.eaten <= 3 and (round.night == Config.MaxNights or round:humans() >= Config.Beast.Reserve), "trop de morts dans la nuit") end
				elseif x < 0.34 then if round:beastLeap(p) then assert(not round:beastLeap(p)); tally.leap += 1 end
				elseif x < 0.38 then if round:beastEcho(p) then assert(not round:beastEcho(p)); tally.echo += 1 end
				elseif x < 0.42 then if round:beastClimb(p) then tally.climb += 1 end
				elseif x < 0.43 then assert(not round:canInteract(p) and not round:toggleTorch(p) and not round:useSpot(p, 1)) end
			end
		end
		if math.random() < 0.01 then round:sabotage(round.double) end
		-- La dernière épreuve : un seul des deux suspects peut agir, et rien d'absurde ne passe
		do
			local p = people[math.random(1, size)]
			assert(not round:act(p, "HACK") and not round:act(p, {}) and not round:act(p, 99) and not round:act(p, 1.5) and not round:act(p, nil), "geste absurde accepté")
			if not round.suspects or (p ~= round.suspects.A and p ~= round.suspects.B) then assert(not round:act(p, 1) and not round:act(p, "left") and not round:act(p, "hold"), "un témoin joue l'épreuve") end
			if round.phase ~= "WAR" then assert(not round:gun(p, 1) and not round:camo(p) and not round:claw(p), "combat hors de la chasse finale") else
				assert(not round:gun(p, "HACK"))
				for _, q in round:living() do
					if round:isEvil(q) then if math.random() < 0.05 then round:camo(q) end if math.random() < WAR_CLAW then round:claw(q) end assert(not round:gun(q, 1), "un monstre tire")
					else if math.random() < 0.09 then local ok = round:gun(q, 1) if ok then assert(not round:gun(q, 1), "deux tirs à la fois") end end assert(not round:claw(q) and not round:camo(q)) end
				end
			end
			for side, s in round.suspects or {} do
				if not s.isBot and round.final and round.phase == "FINAL" and math.random() < 0.3 then round:act(s, ({ math.random(1, 4), "left", "right", "hold", "breathe" })[math.random(1, 5)]) end
			end
			assert(not round:pickQuestion(p, 3) and not round:pickQuestion(p, "1"))
			if p == round.double or p == round.target then assert(not round:pickQuestion(p, 1), "un suspect choisit la question") end
		end
		if math.random() < 0.01 then round:lockDoor(round.double) end
		if math.random() < 0.01 then round:fakeScream(round.double) end
		-- Entrées hostiles ou absurdes : doivent être ignorées
		if math.random() < 0.02 then
			local p = people[math.random(1, size)]
			round:vote(p, "HACK"); round:answer(p, 99); round:answer(p, {}); round:attack(p); round:whisper(p, "x"); round:whisper(p, 9); round:lockDoor(p); round:fakeScream(p); round:bet(p, "Z"); round:useSpot(p, nil); if p ~= round.double then assert(not round:scare(p)) end; assert(not round:doTask(p, "HACK")); if p ~= round.killer then assert(not round:placeTrap(p, "trap")) end
			if p ~= round.detective then assert(not round:detect(p)) end
		end
	end
	function world:send(p, kind, payload)
		if kind == "phase" then known(payload.title); known(payload.subtitle) elseif payload.text then known(payload.text) end
		seen[kind] = (seen[kind] or 0) + 1
		if kind == "scene" and round.night == 1 then assert(payload.look == nil and payload.cry == nil, "le look dénonce le Double") end
		if kind == "role" and payload.isDouble then assert(p == round.double, "rôle secret divulgué") end
		if kind == "detective" and payload.on then
			assert(p == round.detective and p ~= round.double and not round.detectiveUsed)
			if math.random() < 0.5 then assert(round:detect(p)); assert(not round:detect(p), "deux fois") end
		end
		if kind == "job" and payload.text.k == "job.memory" then assert(p == round.double, "souvenir au mauvais joueur") end
		if kind == "bet" then assert(not p.alive); assert(round:bet(p, if math.random() < 0.5 then "A" else "B")) end
		if kind == "reveal" and payload.wasDouble then caught += 1; assert(payload.last == (round.night == Config.MaxNights)) end
		if kind == "whisper" then
			assert(not p.alive)
			if math.random() < 0.7 then round:whisper(p, math.random(1, 2)) end
		end
		if type(payload.text) == "table" and payload.text.k == "medium.hint" then
			assert(p == round.medium and p.alive, "indice au mauvais joueur")
			local g for _, x in round:makeQuestions() do if x.text == payload.text.q.k then g = x end end
			local names = { met = 1, mate = 1 }
			local truth = names[g.key] and { [g.text] = payload.text.answer.k } or (g.yes or g.key == "woke" or g.key == "last" or g.key == "door" or g.key == "knows" or g.key == "partner") and { [g.text] = g.correct } or { ["q.totem"] = round.target.totem, ["q.room"] = round.target.room, ["q.fuses"] = Rules.fuseLabel(round.target.fuses), ["q.word"] = round.target.word, ["q.task"] = "task." .. round.target.tasks[1].kind, ["q.copied"] = round.previousTarget and round.previousTarget.name }
			assert(truth[payload.text.q.k] == payload.text.answer.k, "faux indice")
		end
		if kind == "toast" and payload.text == "toast.beast.full" then assert(p.beast); tally.full += 1 end
		if kind == "toast" and payload.text == "toast.mauled" then assert(p.alive and not round:isEvil(p) and p ~= round.target and p.battery == 0 and not p.carrying); tally.mauled += 1 end
		-- À chaque message de rôle qui dit « Tueur », la Bête doit rester la Bête : sinon elle perd ses boutons
		if kind == "role" and payload.isKiller ~= nil then assert((payload.isBeast == true) == round:isBeast(p) and (payload.turns == true) == round:canTurn(p), "transformation perdue") end
		if kind == "end" and not leaver then assert(round.night == Config.MaxNights, "la partie s'arrête avant la fin de la troisième nuit : " .. payload.reason) end
		if kind == "toast" and payload.text == "toast.relight" then tally.relit += 1; assert(round.powered) end
		if kind == "toast" and payload.text == "toast.spared" then tally.spared += 1 end
		if kind == "end" then known("end.why." .. payload.reason); reasons[payload.reason] = (reasons[payload.reason] or 0) + 1; assert((payload.winner == "HUMANS") == (payload.reason == "slain" or payload.reason == "dawn" or payload.reason == "left")) end
		if kind == "power" then
			if payload.job then assert(round[payload.job] == p and not round:isEvil(p), "métier au mauvais joueur") end
			if payload.rooms then
				assert(p == round.detective and #payload.rooms >= 1 and #payload.rooms <= 6)
				for _, q in people do if q.name == payload.name then assert(q ~= round.double or round.target == q, "le vrai nom du Double divulgué") end end
			end
			if payload.dome then assert(p == round.guard) end
		end
		if kind == "guard" then assert(p == round.guard and round.phase == "CALM" and #payload.options <= Config.GuardChoices); assert(round:protect(p, 1) and round.guarded ~= p) end
		if kind == "toast" and payload.text == "toast.saved" then assert(p.alive, "sauvé mais mort"); tally.saved += 1 end
		if kind == "toast" and payload.text == "toast.flaw" then assert(p == round.double, "défaut annoncé au mauvais joueur") end
		if payload.isKiller then assert(p == round.killer, "Tueur divulgué") end
		if payload.isBeast then assert(round.hard and p == round.killer and not p.isBot, "Bête divulguée") end
		if kind == "beast" then assert(round:canTurn(p), "Bête divulguée") end
		if kind == "beast" and payload.ally then assert(round:isEvil(p) and people[tonumber(payload.ally.id)] == round:allyOf(p), "allié divulgué") end
		if kind == "beast" and payload.echo then for _, m in payload.echo do assert(not round:isEvil(m), "allié repéré comme une proie") end end
		if kind == "toast" and payload.text == "toast.ally" then assert(round:isEvil(p)); tally.ally += 1 end
		if kind == "powers" and payload.power == "attack" then assert(round:canTurn(p)) end
		if payload.card then known("card." .. payload.card); known("card." .. payload.card .. ".sub") end
		if kind == "dead" and payload.death then tally["death_" .. payload.death] += 1; if p.scaredNight == round.night then tally.scareKill += 1 end end
		if kind == "end" then assert((payload.grave ~= nil) == (#round.graves > 0)); if payload.grave then known({ k = "shame.name", name = payload.grave.name, night = payload.grave.night, room = { k = payload.grave.room } }) end end
		if kind == "job" and (payload.text.k == "job.killer" or payload.text.k == "job.ally") then assert(round:isEvil(p), "complices divulgués") end
		if kind == "phase" and payload.phase == "FINAL" then
			local want = Config.Trials[round.night].final
			assert(payload.title == "final." .. want .. ".title", "mauvaise épreuve"); tally[want] += 1
		end
		if kind == "phase" and payload.phase == "CROSS" then assert(round.night == 2); tally.cross += 1 end
		if kind == "cross" then assert(round.voters[p.id] and #payload.options == 2 and payload.options[1] ~= payload.options[2]); for _, o in payload.options do known(o) end round:pickQuestion(p, math.random(1, 2)) end
		if kind == "final" then
			if payload.step == "input" then assert(not p.isBot and round.suspects[payload.side] == p, "commandes au mauvais joueur") end
			if payload.step == "visit" and p ~= round.double then round.visitAt = time end
			if payload.step == "visit" and p == round.double then assert(time - round.visitAt >= Config.Breath.Lag - 0.001, "le Double prévenu trop tôt") end
			if payload.step == "smelled" and payload.caught then tally.smelled += 1 end
			if payload.step == "hold" and not payload.on then tally.gasp += 1 end
			if payload.step == "gaze" then assert(math.abs(payload.A) <= 1 and math.abs(payload.B) <= 1) end
			if payload.step == "bone" then assert(round.suspects[payload.side] == p and not p.isBot, "os au mauvais joueur"); if payload.way and math.random() < 0.7 then round:act(p, payload.way) end end
			if payload.step == "crack" then assert(payload.side == nil, "on sait qui craque") end
			if payload.step == "lit" then assert(payload.A >= 0 and payload.A <= 1 and payload.B >= 0 and payload.B <= 1) end
		end
		if kind == "question" then round:answer(p, math.random(1, #payload.options)) end
		if kind == "question" then
			askedKinds[payload.text] = (askedKinds[payload.text] or 0) + 1
			local uniq = {} for _, o in payload.options do assert(not uniq[o], "option en double"); uniq[o] = true end
			local g = round.question
			assert(uniq[g.correct] and #payload.options >= 2 and #payload.options <= 4, "bonne réponse absente")
			local t = round.target
			if g.key == "met" then for _, o in payload.options do for q in t.facts.seen do assert(o == g.correct or o ~= q.name, "deux réponses vraies") end end end
			if g.key == "door" then assert(not uniq[t.facts.door[2]], "deux pièces justes") end
			if g.key == "met" or g.key == "mate" then assert(not uniq[round.double.name], "le Double nommé") end
			for _, k in { "hid", "below", "battery" } do if g.key == k then assert((g.correct == "ans.yes") == (t.facts[k] == true)) end end
		end
		if kind == "duo" then
			assert(p.duo and p.duo.open[p] and (payload.secret == nil or (p == p.duo.a and payload.role == "read")), "code du duo divulgué")
		end
		if kind == "revived" and payload.war then assert(p.alive and round.phase == "MUSTER") elseif kind == "revived" then assert(p.alive and p.revived and not round:isEvil(p) and not p.isBot); tally.back += 1 end
		if kind == "toast" and payload.text == "toast.duo.wrong" then tally.duoWrong += 1 end
		if kind == "question" and payload.text == "q.task" then local n = 0 for _, o in payload.options do for _, item in round.target.tasks do if o == "task." .. item.kind then n += 1 end end end assert(n == 1, "réponse ambiguë") end
		if kind == "vote" then
			assert(p ~= round.double and p ~= round.target, "un suspect vote")
			round:vote(p, if math.random() < 0.5 then "A" else "B")
		end
	end
	function world:look(p, source)
		assert(p == round.double)
		if source ~= p then assert(source.alive and round.phase == "BLACKOUT", "copie hors du noir") end
	end
	local ROOMS = { "living", "kitchen", "bedroom", "library", "hall", "gym" }
	function world:rooms() return ROOMS end
	function world:tasks() local l = {} for i, k in { "candles", "radio", "valve", "phone", "musicbox", "mirror", "breaker", "clock", "safe" } do l[i] = { kind = k, room = "hall" } end return l end
	function world:room(p) return ROOMS[math.random(1, 6)] end
	local trapCount = 0
	function world:placeTrap(p) assert(p == round.killer); trapCount += 1; return trapCount end
	function world:trapDistance() return math.random() * 400 end
	function world:sees() return math.random() < 0.4 end
	function world:nearTask() return near end
	function world:distance() return math.random() * 40 end
	function world:lockDoor() return math.random() < 0.7 end
	function world:startStalker(night, look) assert(look == nil or look == "beast") assert(not round.hard or look == "beast") if look then tally.blind += 1 end assert(not prowling and round.phase == "HUNT" and night == round.night); prowling = true end
	function world:stopStalker() prowling = false end
	local shelter = 0
	function world:body(p) return p end
	function world:prowling() return math.random() < 0.6 end
	function world:dome(p, r, s) assert(p == round.guard and r == Config.DomeRange); shelter = time + s end
	function world:sheltered() return time < shelter and math.random() < 0.3 end
	-- La Bête : un seul corps à la fois, et toujours celui du joueur choisi
	local form = {}
	function world:beast(p, on) assert((round:canTurn(p) or round.phase == "WAR" and round:isEvil(p)) and (form[p] ~= nil) ~= on); form[p] = if on then true else nil; if on then if p == round.double then tally.doubleTurned += 1 end assert((round.phase == "HUNT" or round.phase == "WAR") and p.alive and not p.lit); tally.turned += 1 end end
	function world:beastUp(p) assert(form[p]) end
	function world:beastCry(p) assert(form[p]) end
	function world:roof() return if math.random() < 0.7 then 13 else nil end
	function world:pace() return math.random() * 18 end
	function world:dropHead(p) assert(p.alive, "tête perdue après la mort"); tally.heads += 1 end
	local quiet, event, touched = {}, nil, {}
	function world:openPassage() end
	function world:stockBasement() heavy = true end
	function world:startEvent(kind, seconds) assert(not event and round.phase == "HUNT" and seconds == Config.EventTime[kind]); event = kind; touched = {}; tally.event += 1 end
	function world:endEvent() assert(event); event = nil end
	function world:finale(p) assert(p == round.double and round.phase == "END"); return { stage = "ici" } end
	function world:brushes(p) assert(event == "thing" and p.alive and not p.hidden and not touched[p]); if math.random() < 0.02 then touched[p] = true; tally.brushed += 1; return true end return false end
	function world:voice(p, on) if not on then assert(p == round.double or p == round.target or p.beast); tally.muted += 1 end quiet[p] = not on end
	function world:say(p) assert(p.alive) end
	function world:below() return math.random() < 0.05 end
	function world:nightfall(n) assert(n == round.night) for _, d in round.duos do duoGiven += 1; if d.done then end end end
	function world:revive(p) assert(not p.alive and not p.isBot); return true end
	function world:haunt(p, kind) assert(p.alive and p ~= round.double and p ~= round.target, "fantôme qui dénonce") end
	function world:flaw(p, kind) assert(p == round.double); if kind then assert(p.flawed); tally.flaw += 1 end end
	function world:snapshot(p)
		local list = {}
		for _, q in round:living() do if q ~= p and math.random() < 0.3 then table.insert(list, q) end end
		return { seen = list, room = "hall" }
	end
	function world:showPhoto(s) assert(round.phase == "PHOTO" and s.A and s.B); tally.photo += 1; if round.photo.proof then tally.proof += 1 end end
	-- Pendant la chasse, ni le Double ni son complice ne meurent (sauf départ d'un joueur)
	function world:kill(p) assert(not p.alive); assert(leaver or round.phase ~= "HUNT" or not round:isEvil(p), "allié tué") end
	-- La chasse finale : tout le monde est là, armé, face à deux monstres
	local cloaked = {}
	function world:rally(list) assert(round.phase == "MUSTER" and round.night == Config.MaxNights) local back = {} for _, p in list do assert(not p.alive); if not p.gone then table.insert(back, p); tally.risen += 1 end end return back end
	function world:muster(h, m) for _, p in h do assert(p.alive and not round:isEvil(p)) end for _, p in m do assert(p.alive and round:isEvil(p)) end tally.war += 1 end
	function world:arm(p) assert(p.alive and not round:isEvil(p)) end
	function world:fire(p, way, m) if way == "HACK" then return false end tally.shots += 1; return true, if math.random() < 0.22 and #m > 0 then m[math.random(1, #m)] else nil end
	function world:camo(p, on) assert(round.phase == "WAR" and form[p] and (cloaked[p] == true) ~= on); cloaked[p] = on or nil; if on then tally.camo += 1 end end
	function world:expose(list) assert(next(cloaked) == nil, "encore caché au lever du jour") end
	function world:fell(p) assert(round:isEvil(p) and p.alive); tally.slain += 1 end
	function world:demob() assert(next(form) == nil, "monstre oublié") end
	function world:court(n) assert(n == round.night) end
	function world:trialBeast(s) assert(round.phase == "FINAL" and s.A and s.B) end
	function world:sentence(p, kind) assert(p.alive and kind == Config.Trials[round.night].sentence); tally.sentence += 1 end
	for _, name in { "lights", "plate", "scatter", "sound", "sabotage", "scream", "hide", "taskEffect", "faceOff", "weapon", "removeTrap", "snare", "torch", "claw", "placeCamera", "hidePhoto", "trial", "endTrial", "reveal", "mirrorView", "noise" } do
		world[name] = function() end
	end
	function world:footprint(p) assert(p == round.double and p.alive and not p.hidden and not p.inScene and round.phase == "HUNT", "trace au mauvais moment"); prints += 1 end
	round = Round.new(world, Config, Rules, rng, people)
	round.hard = hard == true or (hard == nil and math.random() < 0.3)
	if math.random() < 0.15 then round.forceEvent = "thing" end
	if math.random() < 0.015 then round.jump = ({ "2", "3", "WAR" })[math.random(3)] end -- le menu de test
	local winner = round:run(forced)
	assert(not event, "événement jamais arrêté")
	assert(next(form) == nil, "Bête jamais redevenue humaine")
	if round.hard then local real = 0 for _, p in people do if not p.isBot and p ~= round.double and p ~= round.leaver then real += 1 end end if real > 0 and not leaver and not forced then assert(round:isBeast(round.killer), "personne ne joue la Bête") end end
	for _, p in round:living() do assert(not quiet[p], "voix restée coupée") end
	if round.guard then assert(round.guard ~= round.double and round.guard ~= round.killer and round.guard ~= round.medium and round.guard ~= round.detective, "Garde en double") end
	for _, p in people do
		local coins, won = Rules.reward(Config.Rewards, p, round:isEvil(p), winner)
		assert(coins >= 10 and coins <= 150, "récompense aberrante")
		assert(won == ((winner == "DOUBLE") == round:isEvil(p)))
	end
	for _, p in people do
		assert((p.scares > 0) == (p.scare ~= nil))
		if p.scare then spooks += 1; assert(not round:isEvil(p) and p.scare.room and p.scare.night >= 1, "peur impossible"); known({ k = "scare." .. p.scare.kind, name = p.name, night = p.scare.night, room = { k = p.scare.room } }) end
	end
	local had = {}
	for _, award in Rules.awards(people) do awarded += 1; known({ k = "award." .. award.id, name = award.name }); assert(not had[award.name], "deux récompenses"); had[award.name] = true end
	if forced == "DOUBLE" then assert(round.double == people[1]) end
	if forced == "DETECTIVE" or forced == "MEDIUM" or forced == "GUARD" then assert(round[string.lower(forced)] == people[1], "métier forcé ignoré") end
	if forced == "KILLER" then assert(round.killer == people[1]) elseif forced then assert(round.killer ~= people[1]) end
	if forced == "TARGET" or forced == "WITNESS" then assert(round.double ~= people[1]) end
	assert(time < 1300, "partie trop longue : " .. time)
	return winner, time, seen
end

for _, players in { 0, 1, 3, 8, 12 } do
	local wins, total, trials, hints = { HUMANS = 0, DOUBLE = 0 }, 0, 0, 0
	for _ = 1, share(150) do
		local winner, time, seen = simulate(players, nil, nil, math.max(8, players))
		wins[winner] += 1; total += time; trials += seen.reveal or 0
		hints += seen.clue or 0
	end
	print(string.format("SOMME %d joueur(s), humains gagnent\t%d\t%d", players, wins.HUMANS, share(150)))
	print(string.format("SOMME %d joueur(s), durée moyenne (100 %% = 100 s)\t%d\t%d", players, total, share(150) * 100))
end
for _, forced in { "DOUBLE", "KILLER", "TARGET", "WITNESS", "DETECTIVE", "MEDIUM", "GUARD" } do
	for _ = 1, share(100) do simulate(1, forced) end
end
for _, leaver in { "DOUBLE", "TARGET", "RANDOM" } do
	for _ = 1, share(200) do simulate(3, nil, leaver) end
end
-- Mode difficile : la Bête ne doit ni gagner à tous les coups, ni ne servir à rien
do
	local wins = { HUMANS = 0, DOUBLE = 0 }
	for i = 1, share(300) do local winner = simulate(if i % 2 == 0 then 8 else 3, nil, nil, 8, true) wins[winner] += 1 end
	print(string.format("SOMME mode difficile, humains gagnent\t%d\t%d", wins.HUMANS, share(300)))
	for _ = 1, share(60) do simulate(1, "KILLER", nil, 8, true) end
	for _ = 1, share(100) do simulate(3, nil, "RANDOM", 8, true) end
end
-- Un Double joué en mode difficile n'a plus de scène : il se transforme (Beast.luau)
print("SOMME scènes (100 % = 100)\t" .. scenes .. "\t25")
assert(scenes > 200 / PARTS, "la scène n'arrive presque jamais")
assert(prints > 1000 / PARTS and flat > 0 and packs > 100 / PARTS, "traces ou piles jamais utilisées")
local n = 0 for k, c in askedKinds do n += 1; assert(c > 15 / PARTS, "question trop rare : " .. k) end
assert(n == 17, "questions : " .. n)
print("CHASSE", tally.war, "risen", tally.risen, "slain", tally.slain, "relit", tally.relit, "spared", tally.spared, "fins", reasons.slain, reasons.eaten, reasons.dawn, reasons.nights, reasons.left, reasons.alone)
for name, n in tally do assert(n > 12 / PARTS, "jamais utilisé : " .. name) end
-- Les trois épreuves finales, seules, entre deux bots, des centaines de fois : un indice utile, jamais une preuve
for _, kind in { "stare", "dark", "breath" } do
	local v, all = { 0, 0, 0 }, share(1200)
	for i = 1, all do
		local time = 0
		local real, fake = { id = 1, name = "vrai", isBot = true, alive = true }, { id = 2, name = "faux", isBot = true, alive = true }
		local judge = setmetatable({ config = Config, rules = Rules, target = real, double = fake, participants = { real, fake } }, Round)
		judge.suspects = if i % 2 == 0 then { A = real, B = fake } else { A = fake, B = real }
		judge.rng = {
			NextNumber = function(_, a, b) return (a or 0) + math.random() * ((b or 1) - (a or 0)) end,
			NextInteger = function(_, a, b) return math.random(a, b) end,
		}
		judge.world = { now = function() return time end, send = function() end, trialBeast = function() end }
		function judge:setPhase(name) self.phase = name end
		function judge:waitPhase(seconds, early)
			local over = time + seconds
			while time < over and not (early and early()) do time += 0.1 end
		end
		local side = judge:finale(kind, function() return false end)
		v[if not side then 3 elseif judge.suspects[side] == fake then 1 else 2] += 1
	end
	print(string.format("SOMME épreuve %s désigne le Double\t%d\t%d", kind, v[1], all))
	print(string.format("SOMME épreuve %s désigne le vrai\t%d\t%d", kind, v[2], all))
	assert(v[1] > v[2] * 1.5 and v[2] + v[3] > all * 0.15, "épreuve inutile, ou trop sûre : " .. kind)
end
for _, why in { "slain", "eaten", "left", "nights" } do assert(reasons[why], "fin jamais vue : " .. why) end
print("duos réussis", tally.duoDone / 2, "sur", duoGiven, "retours", tally.back)
print("défauts", tally.flaw, "sauvés", tally.saved, "photos", tally.photo, "dont preuves", tally.proof, "hantises", tally.haunt)
assert(spooks > 200 / PARTS and awarded > 500 / PARTS)
-- Niveaux et déblocages
assert(Levels.total(1) == 0 and Levels.total(2) == 40)
local last = 0
for xp = 0, 12000, 7 do
	local level, into, need = Levels.of(xp)
	assert(level >= last and level - last <= 1 and into >= 0 and into < need and Levels.total(level) + into == xp, "niveau faux")
	last = level
	known(Levels.title(level))
end
assert(Levels.of(39) == 1 and Levels.of(40) == 2 and Levels.title(1) == "rank.newcomer" and Levels.title(99) == "rank.legend")
for slot, list in { look = Config.Looks, cry = Config.Cries } do
	assert(list[1].level == 1 and Levels.has(slot, list[1], 1, {}))
	for i, item in list do
		if item.secret then assert(not Levels.has(slot, item, 99, {}) and Levels.has(slot, item, 1, { [slot .. ":" .. item.id] = true }), "look secret gratuit"); known(slot .. "." .. item.id); continue end
		known(slot .. "." .. item.id)
		assert(i == 1 or (item.level > list[i - 1].level and item.price > list[i - 1].price and not Levels.has(slot, item, item.level - 1, {}) and Levels.has(slot, item, item.level, {}) and Levels.has(slot, item, 1, { [slot .. ":" .. item.id] = true })))
	end
end
for _, item in Config.Secrets do known("secret." .. item.id) end
local worn = Profile.empty(100); worn.xp = 50; worn.look = "gold"; worn.owned["look:gold"] = true
local kept = Profile.merge(Profile.merge(nil, worn), worn)
assert(kept.xp == 100 and kept.look == "gold" and kept.owned["look:gold"] and Profile.combine(worn, worn).xp == 100 and Profile.combine(Profile.empty(), worn).look == "gold")
assert(Profile.merge({ coins = 5 }, Profile.empty()).xp == 0, "ancienne sauvegarde")
-- Cris : 5 voix humaines, 8 cris de monstre, chacun avec son rugissement, tous mesurés
local Sounds, Cues = require("../src/shared/Sounds"), require("../src/shared/Cues")
assert(#Sounds.Scream == 5 and #Sounds.Monster.cry == 8 and #Sounds.Monster.layer == 8 and #Sounds.Monster.bass == 8, "nombre de cris")
local heard = {}
for _, list in { Sounds.Scream, Sounds.Monster.cry, Sounds.Monster.layer, Sounds.Monster.bass } do
	for _, id in list do
		assert(not heard[id], "cri en double : " .. id)
		heard[id] = true
		assert(Cues[string.match(id, "%d+")], "cri non mesuré : " .. id)
	end
end
-- La bouche suit le son : une courbe par cri, qui frappe tout de suite, et dure au moins un gros plan
local Mouth = require("../src/shared/Mouth")
assert(#Mouth == #Sounds.Monster.cry)
for i, curve in Mouth do
	assert(string.match(curve, "^%d+$") and #curve >= 30, "courbe du cri " .. i)
	assert(tonumber(string.sub(curve, 1, 1)) >= 6 and tonumber(string.sub(curve, 2, 2)) >= 6, "le cri " .. i .. " part en retard sur l'image")
end
for _, name in { "LOBBY", "CALM", "HUNT", "RISE", "NEAR", "CHASE", "QUESTION", "VOTE" } do
	for _, id in Sounds.Music[name][1] do assert(Cues[string.match(id, "%d+")], "musique non mesurée : " .. id) end
end
print("OK : tous les tests passent")
