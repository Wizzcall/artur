-- Lancer : luau tests/run.luau   (simule des centaines de parties, sans Roblox)
local Rules = require("../src/shared/Rules")
local Config = require("./config_stub")
local Duo = require("../src/server/Duo")
local Round = require("../src/server/Round").setup(require("../src/server/Questions"), Duo)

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
assert(Rules.outcome(false, 1, 0, 9) == "HUMANS")
assert(Rules.outcome(true, 1, 0, 9) == "DOUBLE")
assert(Rules.outcome(true, 2, 9, 9) == "HUMANS")
assert(Rules.outcome(true, 2, 0, 9) == nil)
for _ = 1, 200 do
	local o = Rules.options(rngNew(), Config.Totems, "🦊", 4)
	assert(#o == 4 and table.find(o, "🦊"))
end

local askedKinds, duoGiven = {}, 0
local scenes, prints, flat, packs = 0, 0, 0, 0
local Levels = require("../src/shared/Levels")
local spooks, awarded = 0, 0
local tally = { duoDone = 0, duoWrong = 0, back = 0, sniffed = 0, held = 0, grabbed = 0, relit = 0, mirror = 0, crawl = 0, heavy = 0, event = 0, brushed = 0, flaw = 0, saved = 0, photo = 0, proof = 0, haunt = 0, say = 0, muted = 0 }
local function simulate(playerCount, forced, leaver, size)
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
			round:eliminate(if leaver == "DOUBLE" then round.double elseif leaver == "TARGET" then (round.target or people[1]) else people[math.random(1, size)])
		end
		for _, p in round:living() do
			if math.random() < dt / 14 then
				if p.carrying then local was, load = round.fuses, p.load; if round:deposit(p) then assert(round.fuses == was + load) end else local big = heavy and math.random() < 0.1; if round:pickup(p, big) and big then heavy = false; tally.heavy += 1; assert(p.load == Config.HeavyFuse) end end
			end
		end
		for _, p in round:living() do
			if math.random() < 0.003 then round:useSpot(p, math.random(1, 4)) end
			if math.random() < 0.01 then round:emote(p, "laugh") end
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
			local ok = not p.alive or p.trappedUntil or type(p.hidden) == "table" or round.phase ~= "HUNT"
			local got = round:caught(p)
			assert(not (ok and got), "attrapé à tort")
			if got then assert(p.battery == 0 and (p.scare and p.scare.kind == "stalker") == not round:isEvil(p) or round:isEvil(p)) end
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
		if round.double.alive and math.random() < 0.05 then round:attack(round.double) end
		if round.killer then
			assert(round.killer ~= round.double and round.killer ~= round.target and round.killer ~= round.medium and round.killer ~= round.detective, "rôle en double")
			if round.killer.alive and math.random() < 0.05 then round:attack(round.killer) end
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
			assert(not p.lit or (p.alive and p.battery > 0 and (round.phase == "CALM" or round.phase == "HUNT")), "lampe allumée à tort")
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
		if math.random() < 0.01 then round:sabotage(round.double) end
		if math.random() < 0.01 then round:lockDoor(round.double) end
		if math.random() < 0.01 then round:fakeScream(round.double) end
		-- Entrées hostiles ou absurdes : doivent être ignorées
		if math.random() < 0.02 then
			local p = people[math.random(1, size)]
			round:vote(p, "HACK"); round:answer(p, 99); round:answer(p, {}); round:attack(p); round:whisper(p, "x"); round:whisper(p, 9); round:lockDoor(p); round:fakeScream(p); round:emote(p, {}); round:bet(p, "Z"); if not round.mirrorTurn then assert(not round:reflect(p, "reach")) end; round:useSpot(p, nil); if p ~= round.double then assert(not round:scare(p)) end; assert(not round:doTask(p, "HACK")); if p ~= round.killer then assert(not round:placeTrap(p, "trap")) end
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
		if kind == "reveal" and payload.wasDouble then caught += 1; assert(payload.escapes == (caught < Config.DoubleMasks)) end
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
		if kind == "toast" and payload.text == "toast.relit" then assert(p.battery >= Config.DarkSpark and not p.darkUntil); tally.relit += 1 end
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
		if kind == "job" and (payload.text.k == "job.killer" or payload.text.k == "job.ally") then assert(round:isEvil(p), "complices divulgués") end
		if kind == "order" then
			assert(round.phase == "MIRROR" and round.mirrorTurn.move == payload.move)
			if p == round.double then assert(time - round.mirrorTurn.at >= Config.MirrorLag, "le Double prévenu trop tôt"); tally.mirror += 1 else assert(time == round.mirrorTurn.at) end
		end
		if kind == "mirrorTurn" then
			assert((p == round.double or p == round.target) and payload.move == nil, "ordre divulgué")
			assert(not round:reflect(p, "HACK") and round:reflect(p, "reach") and not round:reflect(p, "turn"), "deux gestes")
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
			for _, k in { "hid", "caught", "below", "battery" } do if g.key == k then assert((g.correct == "ans.yes") == (t.facts[k] == true)) end end
		end
		if kind == "duo" then
			assert(p.duo and p.duo.open[p] and (payload.secret == nil or (p == p.duo.a and payload.role == "read")), "code du duo divulgué")
		end
		if kind == "revived" then assert(p.alive and p.revived and not round:isEvil(p) and not p.isBot); tally.back += 1 end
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
	function world:startStalker(night) assert(not prowling and round.phase == "HUNT" and night == round.night); prowling = true end
	function world:stopStalker() prowling = false end
	local shelter = 0
	function world:body() end
	function world:prowling() return math.random() < 0.6 end
	function world:dome(p, r, s) assert(p == round.guard and r == Config.DomeRange); shelter = time + s end
	function world:sheltered() return time < shelter and math.random() < 0.3 end
	function world:drag(p) assert(prowling and p.alive and not p.hidden and not p.carrying and p.battery == 0 and not p.lit and p.darkUntil > time); tally.grabbed += 1 end
	local quiet, event, touched = {}, nil, {}
	function world:openPassage() end
	function world:stockBasement() heavy = true end
	function world:startEvent(kind, seconds) assert(not event and round.phase == "HUNT" and seconds == Config.EventTime[kind]); event = kind; touched = {}; tally.event += 1 end
	function world:endEvent() assert(event); event = nil end
	function world:finale(p) assert(p == round.double and round.phase == "END"); return { stage = "ici" } end
	function world:brushes(p) assert(event == "thing" and p.alive and not p.hidden and not touched[p]); if math.random() < 0.02 then touched[p] = true; tally.brushed += 1; return true end return false end
	function world:voice(p, on) if not on then assert(p == round.double or p == round.target); tally.muted += 1 end quiet[p] = not on end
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
	function world:kill(p) assert(not p.alive) end
	for _, name in { "lights", "plate", "scatter", "sound", "sabotage", "scream", "hide", "emote", "taskEffect", "faceOff", "weapon", "removeTrap", "snare", "torch", "claw", "placeCamera", "hidePhoto", "trial", "endTrial", "reveal", "mirrorView", "mirrorShade", "gesture", "noise" } do
		world[name] = function() end
	end
	function world:footprint(p) assert(p == round.double and p.alive and not p.hidden and not p.inScene and round.phase == "HUNT", "trace au mauvais moment"); prints += 1 end
	round = Round.new(world, Config, Rules, rng, people)
	if math.random() < 0.15 then round.forceEvent = "thing" end
	local winner = round:run(forced)
	assert(not event, "événement jamais arrêté")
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
	assert(time < 860, "partie trop longue")
	return winner, time, seen
end

for _, players in { 0, 1, 3, 8, 12 } do
	local wins, total, trials, hints = { HUMANS = 0, DOUBLE = 0 }, 0, 0, 0
	for _ = 1, 150 do
		local winner, time, seen = simulate(players, nil, nil, math.max(8, players))
		wins[winner] += 1; total += time; trials += seen.reveal or 0
		hints += seen.clue or 0
	end
	print(string.format("%d joueur(s) : humains %d%%, Double %d%%, durée moyenne %d s, procès/partie %.1f, indices/partie %.1f",
		players, wins.HUMANS / 1.5, wins.DOUBLE / 1.5, total / 150, trials / 150, hints / 150))
end
for _, forced in { "DOUBLE", "KILLER", "TARGET", "WITNESS", "DETECTIVE", "MEDIUM", "GUARD" } do
	for _ = 1, 100 do simulate(1, forced) end
end
for _, leaver in { "DOUBLE", "TARGET", "RANDOM" } do
	for _ = 1, 200 do simulate(3, nil, leaver) end
end
assert(scenes > 500, "la scène n'arrive presque jamais")
assert(prints > 1000 and flat > 0 and packs > 100, "traces ou piles jamais utilisées")
local n = 0 for k, c in askedKinds do n += 1; assert(c > 15, "question trop rare : " .. k) end
assert(n == 18, "questions : " .. n)
for name, n in tally do assert(n > 50, "jamais utilisé : " .. name) end
print("duos réussis", tally.duoDone / 2, "sur", duoGiven, "retours", tally.back)
print("défauts", tally.flaw, "sauvés", tally.saved, "photos", tally.photo, "dont preuves", tally.proof, "hantises", tally.haunt)
assert(spooks > 200 and awarded > 500)
-- La Nuit du monstre : seul ou à douze, personne n'est éliminé, et la partie finit toujours à l'aube
local Nightmare = require("../src/server/Nightmare")(Round)
do
	local grabs, dragged, solo = 0, 0, 0
	for run = 1, 200 do
		local time, rng, people, round = 0, rngNew(), {}, nil
		local size, prowling, asleep, ended, acts = ({ 1, 2, 5, 12 })[run % 4 + 1], false, false, 0, 0
		for i = 1, size do people[i] = { id = tostring(i), name = "P" .. i, isBot = false } end
		local gone = if run % 5 == 0 then people[1] else nil
		local deep = {}
		local world = {}
		function world:now() return time end
		function world:rooms() return { "hall" } end
		function world:room() return "hall" end
		function world:nightmare(on) asleep = on end
		function world:startStalker(act, tuning) assert(asleep and round.phase == "HUNT" and act == acts + 1 and tuning == Config.Nightmare.Stalker and act <= #Config.Stalker.Chase); acts = act; prowling = true end
		function world:stopStalker() prowling = false end
		function world:below(p) return deep[p] == true end
		function world:drag(p, upstairs) assert(upstairs and p.alive and not p.hidden and not p.lit and p.battery == 0); deep[p] = nil; dragged += 1 end
		function world:kill() end
		for _, name in { "scatter", "plate", "torch", "hide", "openPassage", "noise", "placeCamera", "emote", "say", "voice", "sound" } do world[name] = function() end end
		function world:send(p, kind, payload)
			if kind == "phase" then assert(payload.phase == "HUNT" and payload.duration == Config.Nightmare.Time); known(payload.title); known(payload.subtitle) elseif payload.text then known(payload.text) end
			if kind == "end" then ended += 1; assert(payload.nightmare and payload.caught == p.caught) end
			assert(kind ~= "dead" or p == gone, "éliminé pendant la Nuit du monstre")
			assert(kind ~= "progress" and kind ~= "job" and kind ~= "tasks" and kind ~= "question")
		end
		function world:wait(dt)
			time += dt
			if round.phase ~= "HUNT" then return end
			if gone and gone.alive and time > 60 then round:eliminate(gone) end
			for _, p in people do
				if math.random() < 0.004 and round:caught(p) then grabs += 1; assert(p.alive and p.scare.night == round.night) end
				if math.random() < 0.01 then round:useSpot(p, math.random(1, 9)) end
				if math.random() < 0.002 then round:crawl(p, { passage = 1, from = 1, to = 2 }) end
				if math.random() < 0.004 then round:toggleTorch(p); round:takeBattery(p) end
				if math.random() < 0.001 then deep[p] = true end
				assert(p.battery >= 0 and p.battery <= Config.Nightmare.TorchTime)
				assert(not round:pickup(p) and not round:deposit(p) and not round:finishTask(p) and not round:attack(p) and not round:scare(p) and not round:detect(p) and not round:usePower(p) and not round:shoot(p, 1) and not round:protect(p, 1) and not round:haunt(p, "door", p))
				round:vote(p, "A"); round:bet(p, "A"); round:answer(p, 1); round:whisper(p, 1); round:reflect(p, "turn"); round:closeDuo(p); round:actDuo(p, 1); round:placeTrap(p, "trap"); round:say(p, "alone"); round:stir(p); round:emote(p, "dance")
			end
		end
		round = Nightmare.new(world, Config, Rules, rng, people)
		local winner = round:run()
		assert(winner == "HUMANS" and not prowling and not asleep and ended == size)
		if gone and size == 1 then solo += 1; assert(time < 70, "nuit sans joueur") else assert(time > Config.Nightmare.Time and time < Config.Nightmare.Time + 6 and acts == 3) end
		for _, p in people do
			assert(p.alive or p == gone)
			local coins, won = Rules.reward(Config.Rewards, p, round:isEvil(p), winner)
			assert(won and coins >= 10 and coins <= 60, "récompense de la nuit aberrante")
			for _, id in Rules.badges(p, won, p == round.double, p == round.killer) do assert(id ~= "judge" and id ~= "liar" and id ~= "accomplice" and id ~= "back") end
			if p.scare then known({ k = "scare." .. p.scare.kind, name = p.name, night = p.scare.night, room = { k = "room.hall" } }) end
		end
	end
	assert(grabs > 500 and dragged >= grabs and solo > 5)
	print("Nuit du monstre : 200 nuits,", grabs, "prises,", dragged - grabs, "au sous-sol")
end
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
print("OK : tous les tests passent")
