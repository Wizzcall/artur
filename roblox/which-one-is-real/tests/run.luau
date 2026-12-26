-- Lancer : luau tests/run.luau   (simule des centaines de parties, sans Roblox)
local Rules = require("../src/shared/Rules")
local Config = require("../src/shared/Config")
local Round = require("../src/server/Round")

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
assert(Rules.roomAt(-5, -5) == "Salon" and Rules.roomAt(5, 5) == "Atelier")
for _ = 1, 200 do
	local o = Rules.options(rngNew(), Config.Totems, "🦊", 4)
	assert(#o == 4 and table.find(o, "🦊"))
end

local function simulate(playerCount, forced, leaver)
	local time, rng = 0, rngNew()
	local round
	local people, seen = {}, {}
	for i = 1, 5 do
		people[i] = { id = tostring(i), name = "P" .. i, isBot = i > playerCount }
	end
	local world = {}
	local leaveAt = if leaver then math.random() * 150 else math.huge
	function world:now() return time end
	function world:wait(dt)
		time += dt
		if time >= leaveAt then
			leaveAt = math.huge
			round:eliminate(if leaver == "DOUBLE" then round.double elseif leaver == "TARGET" then (round.target or people[1]) else people[math.random(1, 5)])
		end
		for _, p in round:living() do
			if math.random() < dt / 14 then
				if p.carrying then round:deposit(p) else round:pickup(p) end
			end
		end
		if round.double.alive and math.random() < 0.05 then round:attack(round.double) end
		if math.random() < 0.01 then round:sabotage(round.double) end
		-- Entrées hostiles ou absurdes : doivent être ignorées
		if math.random() < 0.02 then
			local p = people[math.random(1, 5)]
			round:vote(p, "HACK"); round:answer(p, 99); round:answer(p, {}); round:attack(p)
		end
	end
	function world:send(p, kind, payload)
		seen[kind] = (seen[kind] or 0) + 1
		if kind == "role" and payload.isDouble then assert(p == round.double, "rôle secret divulgué") end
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
	function world:kill(p) assert(not p.alive) end
	for _, name in { "lights", "plate", "scatter", "sound", "sabotage", "trial", "endTrial", "reveal" } do
		world[name] = function() end
	end
	round = Round.new(world, Config, Rules, rng, people)
	local winner = round:run(forced)
	if forced == "DOUBLE" then assert(round.double == people[1]) end
	if forced == "TARGET" or forced == "WITNESS" then assert(round.double ~= people[1]) end
	assert(time < 480, "partie trop longue")
	return winner, time, seen
end

for _, players in { 0, 1, 3, 5 } do
	local wins, total, trials = { HUMANS = 0, DOUBLE = 0 }, 0, 0
	for _ = 1, 500 do
		local winner, time, seen = simulate(players)
		wins[winner] += 1; total += time; trials += seen.reveal or 0
	end
	print(string.format("%d joueur(s) : humains %d%%, Double %d%%, durée moyenne %d s, procès/partie %.1f",
		players, wins.HUMANS / 5, wins.DOUBLE / 5, total / 500, trials / 500))
end
for _, forced in { "DOUBLE", "TARGET", "WITNESS" } do
	for _ = 1, 300 do simulate(1, forced) end
end
for _, leaver in { "DOUBLE", "TARGET", "RANDOM" } do
	for _ = 1, 500 do simulate(3, nil, leaver) end
end
print("OK : tous les tests passent")
