-- La dernière épreuve du procès, une par nuit : la suite, le détecteur, le souffle.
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
		if kind == "breath" then
			self.world:trialBeast() -- il entre dès l'annonce : on a le temps de le voir
		end
		self.world:send(self.target, "toast", { text = "final." .. kind .. ".real", seconds = 4 })
		self.world:send(self.double, "toast", { text = "final." .. kind .. ".double", seconds = 4 })
		self:waitPhase(3.5, stop)
	end

	-- NUIT 1, LA SUITE : des signes s'affichent, il faut les refaire dans l'ordre. Le Double les voit bien moins longtemps.
	-- Les choix apparaissent en direct : il peut copier l'autre, mais tout le monde le voit attendre.
	function Round:final_memory(stop)
		local c, world, rng = self.config.Memory, self.world, self.rng
		local errors, slow = { A = 0, B = 0 }, { A = 0, B = 0 }
		brief(self, "memory", 3.5 + #c.Lengths * (c.Show + c.Time + c.Result), stop)
		for _, length in c.Lengths do
			if stop() then
				break
			end
			local signs = {}
			for i = 1, length do
				signs[i] = rng:NextInteger(1, c.Signs)
			end
			for _, p in self.participants do
				world:send(p, "final", { step = "show", signs = signs, seconds = if p == self.double then c.ShowDouble else c.Show })
			end
			self:waitPhase(c.Show, stop)
			if stop() then
				break
			end
			local began = world:now()
			local picks, ended = { A = {}, B = {} }, {}
			self.final = {
				act = function(side, value)
					local mine = picks[side]
					if type(value) ~= "number" or value % 1 ~= 0 or value < 1 or value > c.Signs or #mine >= length then
						return false
					end
					table.insert(mine, value)
					if #mine == length then
						ended[side] = world:now() - began
					end
					world:send(nil, "final", { step = "pick", side = side, n = #mine, sign = value })
					return true
				end,
			}
			local bots = {}
			for side, suspect in self.suspects do
				if suspect.isBot then
					bots[side] = { p = suspect, at = rng:NextNumber(0.9, 1.6) }
				else
					world:send(suspect, "final", { step = "input", kind = "memory", side = side })
				end
			end
			self:waitPhase(c.Time, function()
				for side, bot in bots do
					local n = #picks[side] + 1
					if n <= length and world:now() - began >= bot.at then
						bot.at += rng:NextNumber(0.5, 1.3)
						local sure = if bot.p == self.double then c.BotDouble else c.BotReal
						self:act(bot.p, if rng:NextNumber() < sure then signs[n] else rng:NextInteger(1, c.Signs))
					end
				end
				return stop() or (ended.A ~= nil and ended.B ~= nil)
			end)
			self.final = nil
			if stop() then
				break
			end
			for side in self.suspects do
				for i, sign in signs do
					errors[side] += if picks[side][i] == sign then 0 else 1
				end
				slow[side] += ended[side] or c.Time
			end
			world:send(nil, "final", { step = "result", signs = signs })
			self:waitPhase(c.Result, stop)
		end
		if errors.A ~= errors.B then
			return if errors.A > errors.B then "A" else "B"
		end
		return if math.abs(slow.A - slow.B) < 2 then nil elseif slow.A > slow.B then "A" else "B"
	end

	-- NUIT 2, LE DÉTECTEUR : chacun retient son aiguille au centre. Elle saute au même instant pour les deux, plus fort chez le Double.
	function Round:final_needle(stop)
		local c, world, rng = self.config.Needle, self.world, self.rng
		brief(self, "needle", 3.5 + c.Time, stop)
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
				world:send(suspect, "final", { step = "input", kind = "needle", side = side })
			end
		end
		local began, last, jump = world:now(), world:now(), world:now() + 1
		if not stop() then
			self:waitPhase(c.Time, function()
				local now = world:now()
				local dt = now - last
				last = now
				local kick = now >= jump and now - began < c.Time - 1
				if kick then
					jump = now + rng:NextNumber(c.Gap[1], c.Gap[2])
				end
				for side, suspect in self.suspects do
					local v = value[side]
					v += v * c.Slide * dt -- plus elle penche, plus elle tombe
					if kick then
						local force = (0.6 + 0.8 * rng:NextNumber()) * (if suspect == self.double then c.KickDouble else c.Kick)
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
				world:send(nil, "final", { step = "needle", A = value.A, B = value.B, kick = kick or nil })
				return stop()
			end)
		end
		self.final = nil
		return if math.abs(red.A - red.B) < 0.8 then nil elseif red.A > red.B then "A" else "B"
	end

	-- NUIT 3, LE SOUFFLE : le monstre entre dans la salle et se penche sur l'un, puis sur l'autre. Celui qu'il flaire doit
	-- retenir son souffle. Le Double est prévenu en retard. On ne peut pas tenir tout le temps : l'air manque.
	function Round:final_breath(stop)
		local c, world, rng = self.config.Breath, self.world, self.rng
		brief(self, "breath", 3.5 + c.Visits * 2 * (c.Gap[2] + c.Warn + c.Lean + c.After), stop)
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
