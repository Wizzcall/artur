-- Le cerveau des robots : placement, appels, pressing, passes, tirs, gardien.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Balle = require(Shared:WaitForChild("Balle"))
local L, W = Config.DemiLongueur, Config.DemiLargeur
local V = Vector3.new
local plat = V(1, 0, 1)
local Dribbles = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Dribbles"))
local IA = {}
local M -- l'état du match, fourni par Principal
function IA.brancher(m)
	M = m
end
local function dist(a, b)
	return ((a - b) * plat).Magnitude
end
IA.dist = dist
-- Coordonnées de poste (droite, avant) vers le terrain, selon le sens d'attaque
local function lieu(eq, droite, avant)
	local s = M.sens(eq)
	return V(-droite * s * W, 0, avant * s * L)
end
IA.lieu = lieu

-- L'adversaire le plus proche d'un point
local function gene(eq, pos)
	local mieux, qui = 99, nil
	for _, q in M.joueurs do
		if q.eq ~= eq and q.pos and M.t > (q.sol or 0) then
			local d = dist(q.pos, pos)
			if d < mieux then
				mieux, qui = d, q
			end
		end
	end
	return mieux, qui
end
IA.gene = gene
-- Le couloir entre a et b est-il libre ? distance du plus proche adversaire au segment
local function couloir(eq, a, b)
	local ab = (b - a) * plat
	local n = math.max(1, ab.Magnitude)
	local u, mieux = ab / n, 99
	for _, q in M.joueurs do
		if q.eq ~= eq and q.pos then
			local k = ((q.pos - a) * plat):Dot(u)
			if k > 3 and k < n + 2 then
				mieux = math.min(mieux, dist(q.pos, a + u * k) + k * 0.02)
			end
		end
	end
	return mieux
end
IA.couloir = couloir

-- Meilleur coéquipier à servir ; `dir` : direction voulue (facultative)
function IA.receveur(p, dir)
	local s, mieux, qui = M.sens(p.eq), -math.huge, nil
	for _, q in M.joueurs do
		if q.eq == p.eq and q ~= p and q.pos and M.t > (q.sol or 0) then
			local d = (q.pos - p.pos) * plat
			local n = d.Magnitude
			local note
			if dir then
				local a = d.Unit:Dot(dir)
				note = if a < 0.25 then -1000 else a * 90 - n * 0.22 + math.min(12, (gene(p.eq, q.pos))) * 1.2
			else
				note = d.Z * s * 0.85 + math.min(18, (gene(p.eq, q.pos))) * 1.7 - math.max(0, n - 85) * 0.7 - (if n < 16 then 30 else 0)
				local libre = couloir(p.eq, p.pos, q.pos)
				note -= if libre < 8 then (8 - libre) * 11 else 0
				note -= if q.poste == 1 then 45 else 0
				note += if M.t < (q.appel or 0) then 70 elseif q.joueur then 16 else 0 -- la vraie personne touche souvent la balle
				note -= if M.horsJeu(q) then 60 else 0
			end
			if note > mieux then
				mieux, qui = note, q
			end
		end
	end
	return qui, mieux
end

-- Qui va chercher la balle libre ? Premier point de la trajectoire atteignable à temps
local function interception(p)
	local v = Config.Vitesse.robot
	for i, q in M.trace do
		local t = i * 0.1 - (M.t - M.debutTrace)
		if t > 0 and q.Y < 6 and dist(q, p.pos) < v * t + 2.5 then
			return q, t
		end
	end
	local fin = M.trace[#M.trace] or M.balle.p
	return fin, 3 + dist(fin, p.pos) / v
end

------------------------------------------------ gardien
local function gardien(p)
	local s = M.sens(p.eq)
	local ligne = -s * L
	local b = M.balle
	if b.o == p then
		p.but, p.sprint = p.pos, false
		if M.phase == "Jeu" and M.t > p.depuis + 1.6 then
			local q, note = IA.receveur(p)
			if q and note > -8 and math.random() < 0.75 then
				M.passer(p, q, dist(q.pos, p.pos) > 60)
			else
				M.degager(p)
			end
		end
		return
	end
	local a = b.p
	local versNous = b.v.Z * s < -11
	if not b.o and versNous then -- tir ou balle qui arrive
		if p.vu ~= M.numero then
			p.vu = M.numero
			p.arrivee, p.quand = Balle.franchir(b, ligne + s * 3)
			p.quand = p.quand and p.quand + M.t
			p.reflexe = M.t + 0.12 + math.random() * 0.14
		end
		local ici = p.arrivee
		if ici and math.abs(ici.X) < Config.But.demi + 4 and ici.Y < Config.But.hauteur + 3 and M.t > p.reflexe then
			local reste = p.quand - M.t
			p.but, p.sprint = V(math.clamp(ici.X, -12, 12), 0, ligne + s * 3), true
			local ecart = ici.X - p.pos.X
			if reste < 0.5 and reste > 0 and (math.abs(ecart) > 3.2 or ici.Y > 6) and M.t > (p.plonge or 0) then
				M.plonger(p, math.sign(ecart), ici.Y > 6)
			end
			return
		end
	end
	-- Sort sur une balle libre toute proche
	if not b.o and math.abs(a.X) < 44 and math.abs(a.Z - ligne) < 38 and (gene(p.eq, a)) > dist(p.pos, a) + 3 then
		p.but, p.sprint = a, true
		return
	end
	-- Se place entre la balle et le but, plus avancé quand la balle est loin
	local centre = V(0, 0, ligne)
	local d = (a - centre) * plat
	local avance = math.clamp(d.Magnitude * 0.13, 3.5, 26)
	if b.o and b.o.eq ~= p.eq and d.Magnitude < 46 then
		avance = math.min(d.Magnitude * 0.4, 17) -- ferme l'angle
	end
	local c = centre + (if d.Magnitude > 1 then d.Unit else V(0, 0, s)) * avance
	p.but, p.sprint = V(math.clamp(c.X, -15, 15), 0, c.Z), dist(p.pos, c) > 9
end

------------------------------------------------ avec la balle
local STYLES = { "Normal", "Normal", "Normal", "Enroule", "Enroule", "Rasant", "Trivela", "Puissant", "Pointu" }
local function porteur(p)
	local s = M.sens(p.eq)
	local cage = V(0, 0, s * L)
	local d = dist(p.pos, cage)
	local menace, qui = gene(p.eq, p.pos)
	local tenu = M.t - p.depuis
	local axe = math.abs(p.pos.X) / math.max(10, math.abs(p.pos.Z - cage.Z)) -- angle fermé si grand
	-- Tirer
	if d < 84 and axe < 1.2 and tenu > 0.25 then
		local libre = couloir(p.eq, p.pos, cage)
		local envie = if d < 34 then 0.6 elseif d < 58 then 0.4 else 0.13
		if libre < 3.5 then
			envie *= 0.6
		end
		if math.random() < envie then
			local g = M.gardien(3 - p.eq)
			local coin = if g and g.pos.X > 0.5 then -1 elseif g and g.pos.X < -0.5 then 1 else math.random(0, 1) * 2 - 1
			M.tirer(p, coin * (0.45 + math.random() * 0.5), 0.05 + math.random() ^ 1.6 * 0.8, 0.35 + math.random() * 0.5, coin * (math.random() - 0.35) * 0.5, STYLES[math.random(#STYLES)])
			return
		end
	end
	local ud = M.unedeux -- on m'a demandé un une-deux : je remets tout de suite
	if ud and ud.q == p then
		if M.t < ud.fin and tenu > 0.12 and ud.p.pos then
			M.unedeux = nil
			M.passer(p, ud.p, false, nil, "Profondeur")
			return
		elseif M.t >= ud.fin then
			M.unedeux = nil
		end
	end
	-- Passer : sous pression, balle gardée trop longtemps, ou coéquipier qui appelle
	local appel = false
	for _, q in M.joueurs do
		appel = appel or (q.eq == p.eq and q ~= p and M.t < (q.appel or 0))
	end
	if tenu > 0.35 and ((menace < 8 and math.random() < 0.22) or (tenu > p.patience and menace < 24) or (appel and tenu > 0.5)) then
		local q, note = IA.receveur(p)
		if q and note > (if menace < 7 then -12 else 10) then
			local n = dist(q.pos, p.pos)
			local aile = math.abs(p.pos.X) > 52 and d < 100 and dist(q.pos, cage) < 56
			M.passer(p, q, aile or (n > 62 and couloir(p.eq, p.pos, q.pos) < 6))
			return
		end
		p.patience = tenu + 0.6
	end
	-- Avancer en évitant
	local vers = (cage - p.pos) * plat
	if math.abs(p.pos.X) > 52 and d > 74 then
		vers = V(0, 0, s) + V(-math.sign(p.pos.X) * 0.12, 0, 0) -- déborde le long de la ligne
	end
	vers = vers.Unit
	if qui and menace < 17 then
		local e = ((p.pos - qui.pos) * plat)
		e = if e.Magnitude > 0.1 then e.Unit else V(1, 0, 0)
		local cote = V(-vers.Z, 0, vers.X)
		cote *= if e:Dot(cote) >= 0 then 1 else -1
		if math.abs(p.pos.X + cote.X * 12) > W - 6 then
			cote *= -1
		end
		vers = (vers + cote * (1 - menace / 17) * 1.5).Unit
		if menace < 7.5 and M.t > (p.crochet or 0) and math.random() < 0.045 then
			M.crocheter(p, cote, math.random(#Dribbles.Liste))
		end
	end
	local c = p.pos + vers * 14
	p.but, p.sprint = V(math.clamp(c.X, -W + 4, W - 4), 0, math.clamp(c.Z, -L + 4, L - 4)), (menace > 6 and menace < 26) or d < 70
end

------------------------------------------------ chacun son travail ; appelé environ dix fois par seconde
function IA.penser(p)
	local b = M.balle
	if p.poste == 1 then
		return gardien(p)
	end
	if b.o == p then
		return porteur(p)
	end
	local s = M.sens(p.eq)
	local base = Config.Postes[p.poste]
	local progres = math.clamp(b.p.Z * s / L, -1, 1) -- où en est la balle, de notre point de vue
	local cote = -b.p.X * s / W
	local attaque = (b.o and b.o.eq == p.eq) or (not b.o and M.dernier and M.dernier.eq == p.eq)
	p.sprint = false
	if not b.o then
		if M.cible == p then
			p.but, p.sprint = interception(p)
			p.sprint = true
			return
		end
		if M.phase == "Jeu" and M.chasseurs[p.eq] == p then
			p.but, p.sprint = (interception(p)), true
			return
		end
	end
	if attaque then
		local vague = math.sin(M.t * 0.4 + p.id * 2)
		local z = math.clamp(base.z * 0.5 + 0.12 + progres * 0.6, -0.8, 0.5)
		local x = base.x + cote * 0.14
		if base.id == "BU" then
			z, x = progres + 0.26 + 0.06 * vague, vague * 0.18 + cote * 0.12
		elseif base.id == "AG" or base.id == "AD" then
			z = progres + 0.22 + 0.08 * vague
			x = base.x * (if progres > 0.55 and cote * base.x < 0 then 0.35 else 1.06) -- au second poteau
		elseif base.id == "MCG" or base.id == "MCD" then
			z, x = math.clamp(progres - 0.04 + 0.05 * vague, -0.6, 0.72), base.x * 0.85 + cote * 0.2
		elseif base.id == "MDC" then
			z, x = math.clamp(progres - 0.2, -0.62, 0.4), cote * 0.35
		elseif (base.id == "DG" or base.id == "DD") and cote * base.x > 0.1 then
			z = math.clamp(progres - 0.08, -0.7, 0.6) -- le latéral monte de son côté
		end
		-- Les attaquants surveillent la ligne du hors-jeu
		z = math.min(math.clamp(z, -0.85, 0.9), math.max(0, progres, M.ligneHorsJeu(p.eq) * s / L) - 0.012)
		local c = lieu(p.eq, x, z)
		-- Se démarque : s'écarte de l'adversaire le plus proche
		local d, qui = gene(p.eq, c)
		if qui and d < 12 then
			local e = (c - qui.pos) * plat
			c += (if e.Magnitude > 0.1 then e.Unit else V(1, 0, 0)) * (12 - d)
		end
		p.but = V(math.clamp(c.X, -W + 5, W - 5), 0, math.clamp(c.Z, -L + 6, L - 6))
		p.sprint = dist(p.but, p.pos) > 34
		return
	end
	-- Défendre
	local rang = M.rang[p]
	if b.o and rang == 1 then
		local o = b.o
		if progres > 0.12 and o.poste ~= 1 and not (M.renfort and M.renfort.eq == p.eq and M.t < M.renfort.fin) then -- loin de notre but : il temporise, sans se jeter
			p.but, p.sprint = o.pos + V(0, 0, -s * 9), dist(o.pos, p.pos) > 30
			return
		elseif o.poste == 1 then
			p.but, p.sprint = lieu(p.eq, 0, 0.45), false
			return
		end
		p.but, p.sprint = o.pos + o.vit * 0.22 + V(0, 0, -s * 1.5), true
		local d = dist(o.pos, p.pos)
		if d < Config.Tacle.rayon - 0.6 and math.random() < 0.05 then
			M.tacler(p)
		elseif d < 9 and d > 4.5 and o.vit.Magnitude > 15 and math.random() < 0.012 then
			M.glisser(p, ((o.pos + o.vit * 0.25 - p.pos) * plat))
		end
		return
	elseif rang == 2 and M.renfort and M.renfort.eq == p.eq and M.t < M.renfort.fin then -- on m'appelle en renfort
		p.but, p.sprint = b.p * plat, true
		if dist(b.p, p.pos) < 5 and math.random() < 0.05 then
			M.tacler(p)
		end
		return
	elseif rang == 2 then
		local but = V(0, 0, -s * L)
		p.but = b.p:Lerp(but, math.clamp(15 / math.max(16, dist(b.p, but)), 0, 0.6)) * plat
		p.sprint = dist(p.but, p.pos) > 20
		return
	end
	-- Le bloc garde ses lignes et coulisse avec la balle
	local z = math.clamp(base.z * 0.5 - 0.17 + progres * 0.5, -0.86, 0.3)
	local c = lieu(p.eq, base.x * 0.72 + cote * 0.22, z)
	-- Marque l'attaquant qui entre dans sa zone, côté but
	local d, qui = gene(p.eq, c)
	if qui and d < 17 and qui.poste ~= 1 then
		c = c:Lerp(qui.pos + V(0, 0, -s * 5), if progres < -0.35 then 0.7 else 0.4)
	end
	p.but = V(math.clamp(c.X, -W + 5, W - 5), 0, math.clamp(c.Z, -L + 8, L - 8))
	p.sprint = dist(p.but, p.pos) > 30
end

-- Rôles communs, recalculés dix fois par seconde
function IA.repartir()
	M.chasseurs, M.rang = {}, {}
	local b = M.balle
	for eq = 1, 2 do
		local l = {}
		for _, p in M.joueurs do
			if p.eq == eq and p.pos and p.poste ~= 1 and M.t > (p.sol or 0) then
				local note
				if b.o then
					note = dist(p.pos, b.p) + (if (p.pos.Z - b.p.Z) * M.sens(eq) > 3 then 9 else 0) -- déjà dépassé
				else
					local _, t = interception(p)
					note = t
				end
				table.insert(l, { p = p, note = note })
			end
		end
		table.sort(l, function(x, y)
			return x.note < y.note
		end)
		-- Une vraie personne garde le choix : un robot vient toujours presser à côté d'elle
		local n = 0
		for _, x in l do
			if not x.p.joueur then
				n += 1
				M.rang[x.p] = n
				if n == 1 then
					M.chasseurs[eq] = x.p
				end
			end
		end
	end
end
return IA
