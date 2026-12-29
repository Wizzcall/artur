-- La dernière épreuve du procès, une par nuit : « ne te retourne pas », « le noir », « ne respire plus ».
-- Aucune jauge à lire : ce sont les corps des deux suspects qui parlent.
-- Les trois suivent la même règle : le vrai et le faux jouent au même jeu, mais le Double a un désavantage qu'il doit cacher.
-- Chacune renvoie le côté qui s'en est nettement moins bien sorti ("A", "B"), ou nil.
-- Aucune API Roblox ici : tout passe par `world`, comme dans Round.
local Finals = {}

function Finals.install(Round)
	-- Un geste d'un suspect pendant l'épreuve. Tout ce qui n'est pas attendu est ignoré.
	function Round:act(p, value)
		local final = self.final
		if self.phase ~= "FINAL" or not final or not self.suspects then
			return false
		end
		local side = if p == self.suspects.A then "A" elseif p == self.suspects.B then "B" else nil
		return side ~= nil and final.act(side, value) == true
	end

	function Round:finale(kind, stop)
		self.final = nil
		local side = self["final_" .. kind](self, stop)
		self.final = nil
		self.world:send(nil, "final", { step = "over" })
		return side
	end

	-- Le vrai et le Double savent chacun ce qui les attend ; personne d'autre ne le lit
	local function brief(self, kind, seconds, stop)
		self:setPhase("FINAL", seconds, "final." .. kind .. ".title", "final." .. kind .. ".sub")
		self.world:trialBeast(self.suspects) -- il entre dès l'annonce : on a le temps de le voir
		self.world:send(self.target, "toast", { text = "final." .. kind .. ".real", seconds = 6 })
		self.world:send(self.double, "toast", { text = "final." .. kind .. ".double", seconds = 6 })
		self:waitPhase(4.5, stop) -- le temps de lire et de le regarder entrer
	end

	-- NUIT 1, « NE TE RETOURNE PAS » : le monstre est debout derrière eux. Quelque chose leur tourne la tête vers lui ;
	-- ils résistent. La tête du Double est tirée plus fort. Tout le monde voit les têtes tourner.
	function Round:final_stare(stop)
		local c, world, rng = self.config.Stare, self.world, self.rng
		brief(self, "stare", 4.5 + c.Time + c.Lunge, stop)
		local value, red, pushed = { A = 0, B = 0 }, { A = 0, B = 0 }, { A = -1, B = -1 }
		self.final = {
			act = function(side, way)
				local now = world:now()
				if (way ~= "left" and way ~= "right") or now - pushed[side] < c.Every then
					return false
				end
				pushed[side] = now
				value[side] = math.clamp(value[side] + (if way == "left" then -c.Push else c.Push), -1, 1)
				return true
			end,
		}
		for side, suspect in self.suspects do
			if not suspect.isBot then
				world:send(suspect, "final", { step = "input", kind = "stare", side = side })
			end
		end
		local began, last, jump = world:now(), world:now(), world:now() + 1
		if not stop() then
			self:waitPhase(c.Time, function()
				local now = world:now()
				local dt = now - last
				last = now
				local pull = now >= jump and now - began < c.Time - 1
				if pull then
					jump = now + rng:NextNumber(c.Gap[1], c.Gap[2])
				end
				for side, suspect in self.suspects do
					local v = value[side]
					v += v * c.Slide * dt -- plus elle tourne, plus elle tourne vite
					if pull then
						local force = (0.6 + 0.8 * rng:NextNumber()) * (if suspect == self.double then c.PullDouble else c.Pull)
						v += if rng:NextInteger(1, 2) == 1 then force else -force
					end
					value[side] = math.clamp(v, -1, 1)
					if suspect.isBot and math.abs(v) > 0.15 and rng:NextNumber() < c.BotSkill then
						self:act(suspect, if v > 0 then "left" else "right")
					end
					if math.abs(value[side]) > c.Red then
						red[side] += dt
					end
				end
				world:send(nil, "final", { step = "gaze", A = value.A, B = value.B })
				return stop()
			end)
		end
		self.final = nil
		-- Il se jette sur la salle. Pas à chaque fois : on ne doit jamais savoir
		if not stop() and rng:NextNumber() < c.LungeChance then
			world:send(nil, "final", { step = "lunge" })
			self:waitPhase(c.Lunge, stop)
		end
		return if math.abs(red.A - red.B) < 0.8 then nil elseif red.A > red.B then "A" else "B"
	end

	-- NUIT 2, « LE NOIR » : la lumière s'éteint, et leur corps se tord tout seul. Ils ont trois secondes pour se remettre droits,
	-- os après os. La lumière revient : celui qui est encore tordu se trahit. Le Double a plus d'os à remettre.
	function Round:final_dark(stop)
		local c, world, rng = self.config.Dark, self.world, self.rng
		local WAYS = { "left", "right" }
		brief(self, "dark", 4.5 + c.Turns * (c.Time + c.Light), stop)
		local bent = { A = 0, B = 0 }
		for turn = 1, c.Turns do
			if stop() then
				break
			end
			local need, done, want, at = {}, { A = 0, B = 0 }, {}, {}
			world:send(nil, "final", { step = "dark", turn = turn, seconds = c.Time })
			local function ask(side)
				want[side] = WAYS[rng:NextInteger(1, 2)]
				if not self.suspects[side].isBot then
					world:send(self.suspects[side], "final", {
						step = "bone",
						side = side,
						way = if done[side] < need[side] then want[side] else nil,
						left = need[side] - done[side],
					})
				end
			end
			for side, suspect in self.suspects do
				need[side] = if suspect == self.double then c.BonesDouble else c.Bones
				at[side] = world:now() + rng:NextNumber(0.4, 0.8)
				ask(side)
			end
			self.final = {
				act = function(side, way)
					if (way ~= "left" and way ~= "right") or done[side] >= need[side] then
						return false
					end
					done[side] = if way == want[side] then done[side] + 1 else math.max(0, done[side] - 1)
					world:send(nil, "final", { step = "crack" }) -- on entend les os, jamais de qui
					ask(side)
					return true
				end,
			}
			self:waitPhase(c.Time, function()
				for side, suspect in self.suspects do
					if suspect.isBot and world:now() >= at[side] and done[side] < need[side] then
						at[side] = world:now() + rng:NextNumber(c.BotPace[1], c.BotPace[2])
						local other = if want[side] == "left" then "right" else "left"
						self:act(suspect, if rng:NextNumber() < c.BotSkill then want[side] else other)
					end
				end
				return stop()
			end)
			self.final = nil
			if stop() then
				break
			end
			local left = { A = 1 - done.A / need.A, B = 1 - done.B / need.B }
			bent.A += left.A
			bent.B += left.B
			world:send(nil, "final", { step = "lit", turn = turn, last = turn == c.Turns, seconds = c.Light, A = left.A, B = left.B })
			self:waitPhase(c.Light, stop)
		end
		return if math.abs(bent.A - bent.B) < c.Doubt then nil elseif bent.A > bent.B then "A" else "B"
	end

	-- NUIT 3, LE SOUFFLE : le monstre entre dans la salle et se penche sur l'un, puis sur l'autre. Celui qu'il flaire doit
	-- retenir son souffle. Le Double est prévenu en retard. On ne peut pas tenir tout le temps : l'air manque.
	function Round:final_breath(stop)
		local c, world, rng = self.config.Breath, self.world, self.rng
		brief(self, "breath", 4.5 + c.Visits * 2 * (c.Gap[2] + c.Warn + c.Lean + c.After), stop)
		local caught = { A = 0, B = 0 }
		local held, tired = {}, { A = 0, B = 0 }
		local function hold(side, on)
			local now = world:now()
			if on == (held[side] ~= nil) or (on and now < tired[side]) then
				return false
			end
			held[side] = if on then now else nil
			world:send(nil, "final", { step = "hold", side = side, on = on })
			return true
		end
		self.final = {
			act = function(side, value)
				return (value == "hold" and hold(side, true)) or (value == "breathe" and hold(side, false))
			end,
		}
		for side, suspect in self.suspects do
			if not suspect.isBot then
				world:send(suspect, "final", { step = "input", kind = "breath", side = side })
			end
		end
		local order = {}
		for _ = 1, c.Visits do
			table.insert(order, "A")
			table.insert(order, "B")
		end
		-- À bout d'air : il souffle malgré lui
		local function air()
			for _, side in { "A", "B" } do
				if held[side] and world:now() - held[side] >= c.Air then
					hold(side, false)
					tired[side] = world:now() + c.Tired
				end
			end
			return stop()
		end
		for _, side in self.rules.shuffle(rng, order) do
			self:waitPhase(rng:NextNumber(c.Gap[1], c.Gap[2]), air)
			if stop() then
				break
			end
			local suspect = self.suspects[side]
			local at, told, smelled = world:now(), false, false
			for _, p in self.participants do
				if p ~= self.double then
					world:send(p, "final", { step = "visit", side = side, warn = c.Warn })
				end
			end
			local react = rng:NextNumber(0.4, 0.95) + (if suspect == self.double then c.Lag else 0)
			local fails = rng:NextNumber() < c.BotFail
			self:waitPhase(c.Warn + c.Lean, function()
				local passed = world:now() - at
				if not told and passed >= c.Lag then
					told = true
					world:send(self.double, "final", { step = "visit", side = side, warn = c.Warn - passed })
				end
				if suspect.isBot and not fails and not held[side] and passed >= react and passed < c.Warn + 0.3 then
					self:act(suspect, "hold")
				end
				if air() then
					return true
				end
				smelled = smelled or (passed >= c.Warn and not held[side])
				return smelled
			end)
			if stop() then
				break
			end
			if suspect.isBot then
				self:act(suspect, "breathe")
			end
			caught[side] += if smelled then 1 else 0
			world:send(nil, "final", { step = "smelled", side = side, caught = smelled })
			self:waitPhase(c.After, air)
		end
		self.final = nil
		return if caught.A == caught.B then nil elseif caught.A > caught.B then "A" else "B"
	end
end

return Finals
