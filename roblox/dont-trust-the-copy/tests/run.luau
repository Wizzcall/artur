-- Lancer : luau tests/run.luau   (simule des centaines de parties, sans Roblox)
local Rules = require("../src/shared/Rules")
local Config = require("./config_stub")
local Round = require("../src/server/Round")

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
assert(Rules.roomAt(-5, -5) == "living" and Rules.roomAt(5, 5) == "workshop")
for _ = 1, 200 do
	local o = Rules.options(rngNew(), Config.Totems, "🦊", 4)
	assert(#o == 4 and table.find(o, "🦊"))
end

local function simulate(playerCount, forced, leaver, size)
	size = size or 7
	local time, rng = 0, rngNew()
	local round
	local people, seen, caught = {}, {}, 0
	for i = 1, size do
		people[i] = { id = tostring(i), name = "P" .. i, isBot = i > playerCount }
	end
	local world = {}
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
				if p.carrying then round:deposit(p) else round:pickup(p) end
			end
		end
		for _, p in round:living() do
			if math.random() < 0.003 then round:useSpot(p, math.random(1, 4)) end
			if math.random() < 0.01 then round:emote(p, "laugh") end
			if p.hidden then assert(round.phase == "HUNT", "caché hors de la chasse") end
		end
		if round.double.alive and math.random() < 0.05 then round:attack(round.double) end
		if math.random() < 0.01 then round:sabotage(round.double) end
		if math.random() < 0.01 then round:lockDoor(round.double) end
		if math.random() < 0.01 then round:fakeScream(round.double) end
		-- Entrées hostiles ou absurdes : doivent être ignorées
		if math.random() < 0.02 then
			local p = people[math.random(1, size)]
			round:vote(p, "HACK"); round:answer(p, 99); round:answer(p, {}); round:attack(p); round:whisper(p, "x"); round:whisper(p, 9); round:lockDoor(p); round:fakeScream(p); round:emote(p, {}); round:bet(p, "Z"); round:useSpot(p, nil)
			if p ~= round.detective then assert(not round:detect(p)) end
		end
	end
	function world:send(p, kind, payload)
		if kind == "phase" then known(payload.title); known(payload.subtitle) elseif payload.text then known(payload.text) end
		seen[kind] = (seen[kind] or 0) + 1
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
			local truth = { ["q.totem"] = round.target.totem, ["q.room"] = round.target.room, ["q.fuses"] = Rules.fuseLabel(round.target.fuses), ["q.word"] = round.target.word, ["q.copied"] = round.previousTarget and round.previousTarget.name }
			assert(truth[payload.text.q.k] == payload.text.answer.k, "faux indice")
		end
		if kind == "question" then round:answer(p, math.random(1, #payload.options)) end
		if kind == "vote" then
			assert(p ~= round.double and p ~= round.target, "un suspect vote")
			round:vote(p, if math.random() < 0.5 then "A" else "B")
		end
	end
	function world:look(p, source)
		assert(p == round.double)
		if source ~= p then assert(source.alive and round.phase == "BLACKOUT", "copie hors du noir") end
	end
	function world:room(p) return Config.Rooms[math.random(1, 4)] end
	function world:distance() return math.random() * 40 end
	function world:lockDoor() return math.random() < 0.7 end
	function world:kill(p) assert(not p.alive) end
	for _, name in { "lights", "plate", "scatter", "sound", "sabotage", "scream", "hide", "emote", "trial", "endTrial", "reveal" } do
		world[name] = function() end
	end
	round = Round.new(world, Config, Rules, rng, people)
	local winner = round:run(forced)
	for _, p in people do
		local coins, won = Rules.reward(Config.Rewards, p, p == round.double, winner)
		assert(coins >= 10 and coins <= 150, "récompense aberrante")
		assert(won == ((winner == "DOUBLE") == (p == round.double)))
	end
	if forced == "DOUBLE" then assert(round.double == people[1]) end
	if forced == "TARGET" or forced == "WITNESS" then assert(round.double ~= people[1]) end
	assert(time < 840, "partie trop longue")
	return winner, time, seen
end

for _, players in { 0, 1, 3, 7, 12 } do
	local wins, total, trials, hints = { HUMANS = 0, DOUBLE = 0 }, 0, 0, 0
	for _ = 1, 300 do
		local winner, time, seen = simulate(players, nil, nil, math.max(7, players))
		wins[winner] += 1; total += time; trials += seen.reveal or 0
		hints += seen.clue or 0
	end
	print(string.format("%d joueur(s) : humains %d%%, Double %d%%, durée moyenne %d s, procès/partie %.1f, indices/partie %.1f",
		players, wins.HUMANS / 3, wins.DOUBLE / 3, total / 300, trials / 300, hints / 300))
end
for _, forced in { "DOUBLE", "TARGET", "WITNESS" } do
	for _ = 1, 200 do simulate(1, forced) end
end
for _, leaver in { "DOUBLE", "TARGET", "RANDOM" } do
	for _ = 1, 500 do simulate(3, nil, leaver) end
end
print("OK : tous les tests passent")
