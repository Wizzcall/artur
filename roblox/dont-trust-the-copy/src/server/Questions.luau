-- Les questions du procès. Chacune porte sur un fait que le serveur a vraiment noté :
-- la bonne réponse est toujours vraie, et jamais ambiguë.
local Questions = {}

local COUNTS = { "0", "1", "2", "3+" }

-- Ce qu'un joueur a vécu cette nuit, remis à zéro à chaque calme
function Questions.fresh(p)
	p.facts = { hid = false, caught = false, below = false, battery = false, met = {}, seen = {} }
end

function Questions.install(Round)
	-- `rooms` : les deux pièces que sépare la porte, celle du joueur en premier
	function Round:usedDoor(p, rooms)
		p.doors += 1
		if p.facts then
			p.facts.door = rooms
		end
	end

	-- Pendant la chasse, une fois toutes les 1,5 s : où est le vrai, et qui il croise
	function Round:updateFacts()
		for _, p in self:living() do
			if p.facts then
				local room = self.world:room(p)
				p.facts.woke = p.facts.woke or room
				p.facts.last = room
				p.facts.below = p.facts.below or self.world:below(p)
			end
		end
		local me = self.target
		if not me or not me.alive or me.hidden then
			return
		end
		for _, q in self:living() do
			if q ~= me and q ~= self.double and not q.hidden then
				local distance = self.world:distance(me, q)
				if distance < 45 and self.world:sees(me, q) then
					me.facts.seen[q] = true -- aperçu de loin : ni une bonne, ni une fausse réponse
					me.facts.met[q] = me.facts.met[q] or distance < 13 or nil
				end
			end
		end
	end

	-- Trois questions au plus par procès : jamais deux « oui / non », jamais une déjà posée si on peut l'éviter
	function Round:makeQuestions()
		local target, rng, rules, facts = self.target, self.rng, self.rules, self.target.facts
		local all = {}
		-- still : la réponse ne bougera plus de la nuit (le Double peut donc la voler)
		local function ask(id, correct, options, still)
			table.insert(all, { id = "whisper." .. id, key = id, text = "q." .. id, correct = correct, options = options, still = still, yes = options[1] == "ans.yes" })
		end
		local function among(id, list, correct, still)
			if correct and #list >= 2 then
				ask(id, correct, rules.options(rng, list, correct, 4), still)
			end
		end
		local function yes(id, value)
			ask(id, if value then "ans.yes" else "ans.no", { "ans.yes", "ans.no" }, false)
		end
		local function names(filter, extra)
			local list = { extra }
			for _, p in self.participants do
				if p.name ~= extra and p ~= target and filter(p) then
					table.insert(list, p.name)
				end
			end
			return list
		end

		among("totem", self.config.Totems, target.totem, true)
		among("room", self.rooms, target.room, true)
		among("word", self.config.Words, target.word, true)
		ask("fuses", rules.fuseLabel(target.fuses), COUNTS, false)
		if target.tasks[1] then
			local kinds = {}
			for _, item in self.world:tasks() do
				if not (target.duo and self:duoStation(target) == item.kind) then
					table.insert(kinds, "task." .. item.kind)
				end
			end
			among("task", kinds, "task." .. target.tasks[1].kind, true)
		end
		if self.previousTarget then
			local before = self.previousTarget.name
			local list = {}
			for _, p in self.participants do
				table.insert(list, p.name)
			end
			among("copied", list, before, true)
		end
		if target.knows then -- il a lu le mot secret d'un seul joueur
			among("knows", names(function()
				return true
			end, target.knows), target.knows, true)
		end
		if target.duo then
			local partner = self:duoPartner(target).name
			among("partner", names(function()
				return true
			end, partner), partner, true)
		end
		if facts then
			among("woke", self.rooms, facts.woke, false)
			among("last", self.rooms, facts.last, false)
			if facts.door then -- une porte touche deux pièces : l'autre n'est jamais proposée
				local list = {}
				for _, room in self.rooms do
					if room ~= facts.door[2] then
						table.insert(list, room)
					end
				end
				among("door", list, facts.door[1], false)
			end
			-- Qui était dans la même pièce que lui au moment du noir
			local mates = {}
			for _, p in self.participants do
				if p ~= target and p ~= self.double and p.roomNight == self.night and p.room == target.room then
					table.insert(mates, p.name)
				end
			end
			if #mates > 0 then
				local mate = mates[rng:NextInteger(1, #mates)]
				among("mate", names(function(p)
					return p ~= self.double and p.roomNight == self.night and p.room ~= target.room
				end, mate), mate, true)
			end
			local met = {}
			for p in facts.met do
				table.insert(met, p.name)
			end
			if #met > 0 then
				table.sort(met)
				local one = met[rng:NextInteger(1, #met)]
				among("met", names(function(p)
					return p ~= self.double and not facts.seen[p]
				end, one), one, false)
			end
			yes("hid", facts.hid)
			yes("caught", facts.caught)
			yes("below", facts.below)
			yes("battery", facts.battery)
			yes("carry", target.carrying)
		end

		-- Les nouvelles d'abord, puis une seule question à deux réponses parmi les trois premières
		local list, late, binary = {}, {}, 0
		for _, old in { false, true } do
			for _, q in rules.shuffle(rng, all) do
				if (self.asked[q.key] == true) == old then
					if q.yes and binary >= 1 and #list < 3 then
						table.insert(late, q)
					else
						binary += if q.yes then 1 else 0
						table.insert(list, q)
					end
				end
			end
		end
		for _, q in late do
			table.insert(list, q)
		end
		return list
	end
end

return Questions
