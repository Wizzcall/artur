-- Le match d'un arbitre : 22 robots, une personne au sifflet. Chaque contact cache une vérité ; elle seule juge.
-- Rien ici ne révèle la vérité au téléphone : il reçoit ce que l'arbitre a pu voir d'où il était.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local S = require(Shared:WaitForChild("Sifflet"))
local Jeu = game:GetService("ReplicatedStorage"):WaitForChild("Jeu")
local V = Vector3.new
local plat = V(1, 0, 1)
local W, L = Config.DemiLargeur, Config.DemiLongueur
local A = { actif = nil }
local X, M, b, E -- outils du match, état du match, balle, état de l'arbitrage

function A.brancher(outils)
	X, M, b = outils, outils.M, outils.M.balle
	A.outils = outils
end
local function dist(a, z)
	return ((a - z) * plat).Magnitude
end
local function ici() -- où se tient l'arbitre
	local r = X.arbitre.m and X.arbitre.m:FindFirstChild("HumanoidRootPart")
	return if r then r.CFrame.Position * plat else V(0, 0, 0)
end
local function envoyer(cle, v)
	Jeu:FireClient(E.j, "Sifflet", { cle, v })
end
local function dansSurface(lieu, eq, marge) -- la surface que défend `eq`
	local z = -M.sens(eq) * L
	marge = marge or 0
	return math.abs(lieu.X) < Config.Surface.demi + marge and math.abs(lieu.Z - z) < Config.Surface.profondeur + marge
end
local function fiche(p)
	return p and { n = p.id, nom = p.nom, eq = p.eq, num = Config.Postes[p.poste].numero, jaune = (p.jaunes or 0) > 0 }
end
local function minute()
	local d = M.duree or Config.MiTemps
	return math.clamp(math.ceil((((M.periode or 1) - 1) * d + math.min(X.temps(), d)) / d * 45), 1, 120)
end

------------------------------------------------ ouverture et fermeture
function A.ouvrir(j, a, m)
	E = {
		j = j, a = a, m = m, points = 0, poids = 0, place = 0, nPlace = 0, tension = 14 + m.enjeu * 4, somme = 0, nTension = 0,
		arrets = { buts = 0, cartons = 0, blesses = 0, videos = 0 }, ajout = {}, notesTemps = {}, l = {}, jaunes = 0, rouges = 0, penalties = 0,
		justes = 0, videos = 0, prochaine = M.t + 14, releve = 0, exclus = { 0, 0 },
	}
	A.actif = E
	j:SetAttribute("Tension", E.tension)
end
function A.fermer()
	A.actif, E = nil, nil
end
function A.resultat()
	local t = 0
	for _, n in E.notesTemps do
		t += n / #E.notesTemps
	end
	if #E.notesTemps == 0 then
		t = 0.5
	end
	local bilan = { points = E.points, poids = E.poids, place = if E.nPlace > 0 then E.place / E.nPlace else 0, tension = if E.nTension > 0 then E.somme / E.nTension else 50, temps = t }
	local note, exact = S.noter(bilan)
	return { note = note, j = E.jaunes, r = E.rouges, p = E.penalties, l = E.l, detail = { math.floor(exact * 100 + 0.5), math.floor(bilan.place * 100 + 0.5), math.floor(100 - bilan.tension + 0.5), math.floor(t * 100 + 0.5) } }
end

------------------------------------------------ les incidents
local function chauffer(n)
	E.tension = math.clamp(E.tension + (if n > 0 then n * (1 - 0.07 * E.a.t.Autorite) else n), 0, 100)
end
-- L'incident est clos : on note la décision
local function finir(inc, acte, carton, aide)
	if E.inc == inc then
		E.inc = nil
	end
	if inc.clos then
		return 0
	end
	inc.clos = true
	local n = S.juger(inc, { acte = acte, carton = carton }) * (if aide then 0.85 else 1)
	local p = S.poids(inc) * (if inc.genre == "HorsJeu" and not inc.drapeau and not inc.but then 0.4 else 1)
	E.points += n * p
	E.poids += p
	chauffer(if n < 0.4 then 7 * math.min(p, 2) elseif n < 0.75 then 3 else -5)
	local vraiA, vraiC = S.attendu(inc)
	local rien = inc.genre == "Propre" and acte == "Laisser"
	if not rien and #E.l < 24 then
		table.insert(E.l, { inc.min, inc.genre, acte, carton, vraiA, vraiC, math.floor(n * 100 + 0.5) })
	end
	if n >= 0.8 then
		E.justes += 1
	end
	if not (rien or inc.genre == "HorsJeu" and acte == "Laisser" and inc.vrai and not inc.drapeau) then
		envoyer("Observateur", { n = n, acte = vraiA, carton = vraiC, genre = inc.genre })
	end
	return n
end
local function ouvrir(inc)
	if E.inc then
		finir(E.inc, if E.inc.av then "Avantage" else "Laisser", 0)
	end
	inc.t, inc.min, inc.fin = M.t, minute(), M.t + (inc.duree or 5)
	inc.dist = dist(ici(), inc.lieu)
	E.inc = inc
	E.prochaine = M.t + 15 + math.random() * 13 - E.tension * 0.05
	return inc
end
local function seulAuBut(p, o) -- o partait seul au but, p l'arrête
	local s = M.sens(o.eq)
	if o.pos.Z * s < L - 110 or math.abs(o.pos.X) > 62 then
		return false
	end
	for _, q in M.joueurs do
		if q.eq == p.eq and q ~= p and q.poste ~= 1 and q.pos and q.pos.Z * s > o.pos.Z * s - 2 and math.abs(q.pos.X - o.pos.X) < 40 then
			return false
		end
	end
	return true
end
-- La balle s'échappe après le contact ; une fois sur deux un partenaire peut la jouer (avantage possible)
local function relancer(p, o, dir)
	local q, d = nil, 34
	if math.random() < 0.5 then
		for _, x in M.joueurs do
			if x.pos and x ~= o and x.eq == o.eq and x.poste ~= 1 and dist(x.pos, b.p) < d then
				q, d = x, dist(x.pos, b.p)
			end
		end
	end
	local v = if q then ((q.pos - b.p) * plat + V(0.01, 0, 0)).Unit * math.min(50, 20 + d) else dir * 22 + V(0, 4, 0)
	X.lancer(p, v, 0, "Tacle")
	M.cible = q
end
-- Une vraie faute : ni sifflet ni carton, seulement les faits
function A.faute(p, o, dur)
	if E.inc or p.poste == 1 then
		return relancer(p, o, X.regard(p))
	end
	local t, r = E.tension / 100, math.random()
	local grav = if r < (if dur then 0.07 + 0.13 * t else 0.02) then 2 elseif r < (if dur then 0.5 + 0.2 * t else 0.28) then 1 else 0
	local surface, seul = dansSurface(o.pos, p.eq), seulAuBut(p, o)
	if seul then
		grav = math.max(grav, if surface then 1 else 2)
	end
	ouvrir({ genre = "Faute", grav = grav, occasion = seul, qui = p, sur = o, lieu = o.pos * plat, surface = surface })
	o.sol, o.bloque = M.t + 1.2 + grav * 0.9, M.t + 1.2 + grav * 0.9
	if grav == 2 and math.random() < 0.6 then
		E.arrets.blesses += 1
	end
	X.dire("Contact", { n = o.id, p = p.id })
	relancer(p, o, X.regard(p))
	task.delay(1.6 + grav, function()
		if A.actif == E and E and o.pos and M.phase == "Jeu" then
			X.geste(o, "Proteste")
		end
	end)
end
-- Tacle propre : le ballon d'abord, même si l'adversaire tombe
function A.propre(p, o)
	if not E.inc and p.poste ~= 1 and o.pos then
		ouvrir({ genre = "Propre", grav = 0, qui = p, sur = o, lieu = o.pos * plat, surface = dansSurface(o.pos, p.eq), duree = 4 })
		X.dire("Contact", { n = o.id, p = p.id })
	end
end
local function simuler(p, o)
	ouvrir({ genre = "Simulation", grav = 1, qui = p, sur = o, lieu = o.pos * plat, surface = dansSurface(o.pos, p.eq) })
	o.sol, o.bloque = M.t + 1.6, M.t + 1.6
	X.geste(o, "Plonge", X.regard(o))
	X.dire("Contact", { n = o.id, p = p.id })
	local r = X.regard(o)
	X.lancer(o, r * 16, 0, "Tacle")
end
local function bras(p, tireur)
	local vrai = math.random() < 0.5
	ouvrir({ genre = "Main", vrai = vrai, grav = 0, qui = p, sur = tireur, lieu = p.pos * plat, surface = dansSurface(p.pos, p.eq) })
	X.geste(p, if vrai then "MainLoin" else "MainCorps")
	X.dire("Contact", { n = p.id, main = true })
	X.lancer(p, b.v * V(-0.22, 0.1, -0.22) + V(math.random() * 16 - 8, 5, 0), 0, "Contre")
end
-- Passe : qui était en position de hors-jeu, et de combien ?
function A.passe(p)
	E.marges = nil
	if M.phase ~= "Jeu" then
		return
	end
	local s = M.sens(p.eq)
	local ligne = math.max(0, b.p.Z * s, M.ligneHorsJeu(p.eq) * s)
	for _, q in M.joueurs do
		if q ~= p and q.eq == p.eq and q.pos and q.pos.Z * s - ligne > -4 then
			E.marges = E.marges or {}
			E.marges[q] = q.pos.Z * s - ligne
		end
	end
end
function A.recoit(p, avant)
	local marge = E.marges and E.marges[p]
	E.marges = nil
	if not marge or M.phase ~= "Jeu" or not avant or avant == p or avant.eq ~= p.eq or E.inc then
		return
	end
	local vrai = marge > 1.5
	local drapeau = math.random() < (if marge > 5 then 0.96 elseif vrai then 0.85 else 0.1)
	if vrai or drapeau then
		ouvrir({ genre = "HorsJeu", vrai = vrai, marge = marge, drapeau = drapeau, grav = 0, qui = p, lieu = p.pos * plat, surface = false, duree = if drapeau then 6 else 5 })
		if drapeau then
			X.bord.leve = M.t + 3.5
			X.dire("Juge", if M.sens(p.eq) == 1 then 1 else 2)
			envoyer("Drapeau")
		end
	end
end

------------------------------------------------ les questions posées à l'arbitre
-- Tant qu'une question est ouverte, la remise en jeu attend
local function poser(sorte, inc, duree, extra)
	local q = { sorte = sorte, inc = inc, limite = M.t + duree }
	E.question = q
	local v = { s = sorte, duree = duree }
	if inc then
		local vu, net = S.voir(inc, inc.dist or 0, E.a.t.Vision, sorte == "Video")
		v.vu, v.net, v.dist, v.age, v.lieu, v.min = vu, net, math.floor((inc.dist or 0) / 3.2 + 0.5), M.t - inc.t, inc.lieu, inc.min
		v.qui, v.sur, v.but, v.main, v.horsjeu = fiche(inc.qui), fiche(inc.sur), inc.but == true, inc.genre == "Main", inc.genre == "HorsJeu"
		q.penalty = inc.sur ~= nil and dansSurface(inc.lieu, inc.qui.eq, 10)
		q.video = E.m.video and sorte == "Decision" and E.videos < 3 and inc.genre ~= "Rien"
		v.penalty, v.video = q.penalty, q.video
	end
	for k, x in extra or {} do
		v[k] = x
		q[k] = x
	end
	envoyer("Question", v)
	return q
end
local function fermerQuestion()
	E.question = nil
	envoyer("Fermer")
end
local function carton(p, n)
	if n == 0 or not p or not p.pos then
		return false
	end
	local c = if n == 2 then "Rouge" else "Jaune"
	if n == 1 then
		p.jaunes = (p.jaunes or 0) + 1
		E.jaunes += 1
		if p.jaunes >= 2 then
			c = "Rouge"
		end
	end
	if c == "Rouge" and p.poste == 1 then
		c = "Jaune" -- jamais de but vide
	end
	E.arrets.cartons += 1
	if c == "Rouge" then
		E.rouges += 1
		E.exclus[p.eq] += 1
		X.montrerCarton(p, c, E.exclus[p.eq] <= 4) -- dehors pour de bon, sauf s'il ne reste plus assez de monde
	else
		X.montrerCarton(p, c, false)
	end
	return true
end
local function video(inc, rappel, avant)
	E.arrets.videos += 1
	E.videos += if rappel then 0 else 1
	X.dire("Video", true)
	X.direArbitre("Video", 3, nil)
	poser("Video", inc, 34, { rappel = rappel, avant = avant })
end
-- Le stade ne comprend pas, ou n'est pas d'accord : quelqu'un vient le dire
local function contester(n, eq)
	if E.dernierMot and M.t < E.dernierMot + 40 or math.random() > (if n < 0.5 then 0.75 else 0.1 + E.tension / 260) then
		return
	end
	local qui, d = nil, math.huge
	for _, q in M.joueurs do
		if q.eq == eq and q.pos and q.poste ~= 1 and dist(q.pos, ici()) < d then
			qui, d = q, dist(q.pos, ici())
		end
	end
	if qui then
		local possibles = {}
		for i, x in S.Mots do
			if x[2] <= (if E.tension > 60 then 2 elseif E.tension > 28 then 1 else 0) then
				table.insert(possibles, i)
			end
		end
		E.dernierMot = M.t
		E.conteste = { qui = qui, mot = possibles[math.random(#possibles)] }
	end
end
local function borner(lieu)
	return V(math.clamp(lieu.X, -W + 3, W - 3), 0, math.clamp(lieu.Z, -L + 4, L - 4))
end
-- La décision est prise : sifflet, geste, carton, remise
local function appliquer(inc, acte, n, apres, rappel)
	local p, o = inc.qui, inc.sur
	local but = inc.but and inc.butPour
	if apres and acte == "Balle" then
		acte = "Laisser"
	end
	if not (acte == "CoupFranc" or acte == "Penalty" or acte == "Simulation") then
		n = 0
	end
	local pts = if inc.genre == "Rien" then finir(inc, "Balle", 0) else finir(inc, acte, n, rappel)
	if but then
		if acte == "Laisser" or acte == "Balle" then
			X.dire("Verdict", "But")
			X.engagement(3 - but)
			return
		end
		X.annulerBut(but)
		E.arrets.buts -= 1
		X.dire("Verdict", "Annule")
	end
	local puni = if acte == "Simulation" then o else p
	local sorti = carton(puni, n)
	local pause = if sorti then Config.Arbitre.carton + 0.3 else 1.7
	if acte == "Penalty" and p then
		E.penalties += 1
		X.dire("Faute", { n = p.id, o = o and o.id, nom = p.nom, penalty = true })
		if not sorti then
			X.direArbitre("MontrePoint", 2)
		end
		X.remise("Penalty", 3 - p.eq, V(0, 0, -M.sens(p.eq) * L + M.sens(p.eq) * Config.Penalty), pause)
	elseif acte == "HorsJeu" and p then
		X.direArbitre("HorsJeu", 2)
		X.dire("HorsJeu", { n = p.id, nom = p.nom, eq = p.eq })
		X.remise("CoupFranc", 3 - p.eq, borner(inc.lieu), pause)
	elseif (acte == "CoupFranc" or acte == "Simulation") and puni then
		X.dire("Faute", { n = puni.id, nom = puni.nom })
		if not sorti then
			X.direArbitre("Montre", 2)
		end
		X.remise("CoupFranc", 3 - puni.eq, borner(inc.lieu), pause)
	else
		X.remise("Balle", if M.dernier then M.dernier.eq else 1, borner(b.p), 1.2)
	end
	contester(pts, if puni and acte ~= "Laisser" and acte ~= "Balle" then puni.eq elseif o then o.eq else math.random(1, 2))
end
-- Dans la remise, avant de poser le ballon : cartons en attente, contestations
function A.patienter()
	local moi = E
	local function attendre()
		while A.actif == moi and moi.question do
			task.wait(0.1)
		end
	end
	attendre()
	if A.actif == moi and moi.enAttente then
		local inc = moi.enAttente
		moi.enAttente = nil
		if inc.qui.pos then
			poser("Carton", inc, 10)
			attendre()
			if A.actif == moi and moi.sorti then
				task.wait(Config.Arbitre.carton)
			end
		else
			finir(inc, "Avantage", 0)
		end
	end
	if A.actif == moi and moi.conteste then
		local c = moi.conteste
		moi.conteste = nil
		if c.qui.pos then
			X.approcher(c.qui)
			X.geste(c.qui, "Proteste")
			poser("Contestation", nil, 9, { mot = c.mot, qui = fiche(c.qui), p = c.qui })
			attendre()
			if A.actif == moi and moi.sorti then
				task.wait(Config.Arbitre.carton)
			end
		end
	end
	if moi then
		moi.sorti = nil
	end
end

------------------------------------------------ ce que fait l'arbitre
local ACTES = { CoupFranc = true, Penalty = true, Simulation = true, HorsJeu = true, Balle = true }
local function repondre(acte, n)
	local q = E.question
	local inc = q.inc
	if q.sorte == "Carton" then
		fermerQuestion()
		finir(inc, "Avantage", n)
		E.sorti = carton(inc.qui, n)
	elseif q.sorte == "Contestation" then
		fermerQuestion()
		local grav = S.Mots[q.mot][2]
		local pts = S.jugerMot(grav, n)
		E.points += pts * 0.6
		E.poids += 0.6
		chauffer(if pts == 1 then -8 elseif pts > 0 then 3 else 8)
		if #E.l < 24 then
			table.insert(E.l, { minute(), "Contestation", "", n, "", grav, math.floor(pts * 100) })
		end
		envoyer("Observateur", { n = pts, genre = "Contestation", carton = grav })
		E.sorti = carton(q.p, n)
	else
		if q.sorte == "Decision" and E.m.video and inc.genre ~= "Rien" and inc.genre ~= "HorsJeu" then
			-- L'assistant vidéo n'intervient que pour une erreur manifeste : penalty ou carton rouge
			local vraiA, vraiC = S.attendu(inc)
			if (acte == "Penalty" or vraiA == "Penalty" or n == 2 or vraiC == 2) and S.juger(inc, { acte = acte, carton = n }) < 0.65 and math.random() < 0.9 then
				return video(inc, true, { acte, n })
			end
		end
		fermerQuestion()
		appliquer(inc, acte, n, q.sorte == "Video", q.rappel)
	end
end
local GESTES = {
	Siffler = function()
		if E.question then
			return
		end
		local inc = E.inc
		if inc and inc.but and M.phase == "But" or M.phase == "Jeu" then
			if not inc and E.sonne then
				E.siffleFin = true
				return
			end
			X.dire("CoupDeSifflet")
			X.direArbitre("Siffle", 1.2)
			X.stopper()
			poser("Decision", inc or { genre = "Rien", grav = 0, lieu = b.p * plat, t = M.t, min = minute(), dist = dist(ici(), b.p) }, 18)
		end
	end,
	Avantage = function()
		local inc = E.inc
		if not inc or inc.av or inc.genre == "HorsJeu" or M.phase ~= "Jeu" or E.question then
			return
		end
		inc.av, inc.fin = M.t, M.t + 6
		X.dire("Avantage", { eq = inc.sur.eq })
		X.direArbitre("Avantage", 0)
	end,
	Decider = function(a)
		local q = E.question
		if not q or type(a) ~= "table" then
			return
		end
		local n = if a.carton == 1 then 1 elseif a.carton == 2 then 2 else 0
		if q.sorte == "Carton" or q.sorte == "Contestation" then
			repondre("", n)
		elseif type(a.acte) == "string" and ACTES[a.acte] and (a.acte ~= "Penalty" or q.penalty) then
			repondre(a.acte, n)
		end
	end,
	Video = function()
		local q = E.question
		if q and q.sorte == "Decision" and q.video then
			video(q.inc, false, nil)
		end
	end,
	Ajouter = function(n)
		if E.annexe and type(n) == "number" and n == math.floor(n) and n >= 1 and n <= 8 then
			local juste = S.additionnel(E.arrets)
			E.ajout[E.annexe.periode] = n
			table.insert(E.notesTemps, S.noteTemps(n, juste))
			E.annexe = nil
			E.arrets = { buts = 0, cartons = 0, blesses = 0, videos = 0 }
			X.dire("Additionnel", n)
		end
	end,
	Calmer = function()
		if (M.phase == "Arret" or M.phase == "But") and M.t > (E.calme or 0) then
			E.calme = M.t + 40
			chauffer(-9 - 3 * E.a.t.Autorite)
			X.direArbitre("Calme", 2)
			X.dire("Calme")
		end
	end,
}
function A.action(j, a, c)
	if E and E.j == j and type(a) == "string" and GESTES[a] then
		GESTES[a](c)
	end
end

------------------------------------------------ le cours du match
function A.but(eq)
	E.arrets.buts += 1
	chauffer(3)
	local inc = E.inc
	if not inc or inc.genre == "Rien" then
		return
	end
	if inc.qui.eq == eq or inc.genre == "Simulation" and inc.sur.eq == eq then -- le but vient d'une action peut-être illicite
		inc.but, inc.butPour, inc.fin = true, eq, M.t + 7
		if E.m.video and M.periode ~= 3 then
			inc.rappel = M.t + 3
		end
	else -- l'équipe lésée marque : l'avantage a tout réglé
		E.inc = nil
		if inc.genre == "Faute" or inc.genre == "Main" then
			E.enAttente = inc
		else
			finir(inc, "Laisser", 0)
		end
	end
end
-- Un scénario se prépare : faute, tacle propre ou simulation. Jamais annoncé, jamais étiqueté.
local function provoquer()
	local o = b.o
	if not o or not o.pos or o.poste == 1 or b.mains or M.t < (o.sol or 0) then
		return
	end
	local p, d = nil, 10
	for _, q in M.joueurs do
		if q.eq ~= o.eq and q.poste ~= 1 and q.pos and M.t > (q.sol or 0) and M.t > (q.tacle or 0) and dist(q.pos, o.pos) < d then
			p, d = q, dist(q.pos, o.pos)
		end
	end
	if (E.genre or "HorsJeu") == "HorsJeu" and E.course == nil and math.random() < (if E.genre then 1 else 0.5) then
		-- Un attaquant part dans le dos de la défense, parfois une seconde trop tôt
		local s, q, mieux = M.sens(o.eq), nil, 70
		for _, x in M.joueurs do
			if x.eq == o.eq and x ~= o and x.poste >= Config.Joueurs - 4 and x.pos and M.t > (x.sol or 0) then
				local e = math.abs(x.pos.Z * s - math.max(0, M.ligneHorsJeu(o.eq) * s))
				if e < mieux and dist(x.pos, o.pos) > 18 and dist(x.pos, o.pos) < 110 then
					q, mieux = x, e
				end
			end
		end
		if q and o.pos.Z * s > -40 then
			E.course = { q = q, fin = M.t + 5, marge = if math.random() < 0.68 then 2.5 + math.random() * 6 else -3 + math.random() * 3.5 }
			E.prochaine = M.t + 3
			return
		end
	end
	if not p then
		return
	end
	E.genre = E.genre or (function()
		local r = math.random()
		return if r < 0.56 then "Faute" elseif r < 0.8 then "Propre" else "Simulation"
	end)()
	if E.genre == "Simulation" then
		if d > 3 and d < 7 and o.vit.Magnitude > 8 then
			E.genre = nil
			simuler(p, o)
		end
	elseif d > 2.5 then
		local vers = ((o.pos + o.vit * 0.22 - p.pos) * plat + V(0.01, 0, 0)).Unit
		p.tacle = 0
		M.glisser(p, vers)
		if p.glisse then
			p.glisse.truc = E.genre
			E.genre = nil
			E.prochaine = M.t + 3 -- s'il manque sa cible, on retentera
		end
	end
end
-- La course de l'attaquant : tout droit derrière la ligne, puis la passe part
local function courir()
	local c = E.course
	if M.t > c.fin or M.phase ~= "Jeu" or b.o and b.o.eq ~= c.q.eq or b.o == c.q or not c.q.pos or E.inc then
		E.course = nil
		return
	end
	local s = M.sens(c.q.eq)
	local ligne = math.max(0, b.p.Z * s, M.ligneHorsJeu(c.q.eq) * s)
	c.but = V(c.q.pos.X, 0, math.min(L - 8, ligne + c.marge) * s)
	local de = b.o
	if de and math.abs(c.q.pos.Z * s - ligne - c.marge) < 1.6 and dist(c.q.pos, de.pos) < 125 and c.q.pos.Z * s > b.p.Z * s then
		local q = c.q
		E.course = nil
		M.passer(de, q, dist(q.pos, de.pos) > 60)
	end
end
function A.guider(p) -- appelé après la pensée du robot
	local c = E.course
	if c and c.q == p and c.but then
		p.but, p.sprint = c.but, true
	end
end
function A.image(dt)
	local t = M.t
	if E.course then
		courir()
	end
	-- Le relevé de l'observateur
	if t > E.releve then
		E.releve = t + 0.5
		if M.phase == "Jeu" then
			E.place += S.placement(dist(ici(), b.p))
			E.nPlace += 1
		end
		E.somme += E.tension
		E.nTension += 1
		E.tension += (18 - E.tension) * 0.006
		E.j:SetAttribute("Tension", math.floor(E.tension + 0.5))
	end
	local q = E.question
	if q then
		if t > q.limite then
			if q.sorte == "Video" then
				repondre(if q.avant then q.avant[1] else "Balle", if q.avant then q.avant[2] else 0)
			elseif q.sorte == "Decision" then
				repondre(if q.inc.genre == "Rien" then "Balle" elseif q.inc.genre == "HorsJeu" then "HorsJeu" else "CoupFranc", 0)
			else
				repondre("", 0)
			end
		end
		return
	end
	local inc = E.inc
	if inc then
		if inc.rappel and t > inc.rappel and M.phase == "But" then
			inc.rappel = nil
			X.stopper()
			video(inc, true, nil)
			return
		end
		if inc.av and not inc.juge and t < inc.av + 3 and b.o and b.o.eq ~= inc.sur.eq and M.phase == "Jeu" then
			inc.juge, inc.perdu = true, true
			envoyer("Perdu")
		elseif inc.av and not inc.juge and t >= inc.av + 3 then
			inc.juge = true
			E.inc = nil
			if inc.genre == "Faute" or inc.genre == "Main" and inc.vrai then
				E.enAttente = inc
			else
				finir(inc, "Avantage", 0)
			end
		elseif t > inc.fin then
			local acte, n = S.attendu(inc)
			if E.m.video and not inc.perdu and (acte == "Penalty" or n == 2) and M.phase ~= "But" and math.random() < 0.85 then
				X.stopper()
				video(inc, true, nil)
				return
			end
			finir(inc, if inc.perdu then "AvantagePerdu" else "Laisser", 0)
			if inc.genre == "Faute" and M.phase == "Jeu" then
				contester(0, inc.sur.eq)
			end
		end
	end
	if M.phase ~= "Jeu" then
		return
	end
	local d = M.duree or Config.MiTemps
	local n = M.periode or 1
	if n <= 2 and not E.ajout[n] and not E.annexe and X.temps() > d - 14 then
		E.annexe = { periode = n, limite = t + 11 }
		envoyer("Additionnel", { duree = 11, arrets = E.arrets })
	elseif E.annexe and t > E.annexe.limite then
		envoyer("Fermer", "Additionnel")
		GESTES.Ajouter(2)
	end
	if not E.inc then
		-- Main : une frappe contrée de près
		if b.genre == "Tir" and not b.o and E.tirVu ~= M.numero and b.p.Y > 1.4 and b.p.Y < 6.5 and b.v.Magnitude > 30 then
			for _, x in M.joueurs do
				if x.poste ~= 1 and x.pos and M.dernier and x.eq ~= M.dernier.eq and dist(x.pos, b.p) < 3.4 then
					E.tirVu = M.numero
					if math.random() < 0.4 then
						bras(x, M.dernier)
					end
					return
				end
			end
		end
		if t > E.prochaine or b.o and b.o.pos and dansSurface(b.o.pos, 3 - b.o.eq) and t > E.prochaine - 12 then
			provoquer()
		end
	end
end
-- Fin d'une mi-temps : c'est l'arbitre qui la siffle
function A.finie(n, duree)
	if not E.ajout[n] then
		return false
	end
	local fin = duree + E.ajout[n] * duree / 45
	local t = X.temps()
	if t < fin or E.annexe or E.question then
		return false
	end
	if not E.sonne then
		E.sonne, E.siffleFin = true, false
		envoyer("Sonnerie")
	end
	if E.inc or M.phase ~= "Jeu" then
		return false
	end
	if E.siffleFin or t > fin + 16 then
		local danger = math.abs(b.p.Z) > L - 62
		local k = #E.notesTemps
		if k > 0 then
			E.notesTemps[k] *= if not E.siffleFin then 0.7 elseif danger and t < fin + 9 then 0.5 else 1
		end
		E.sonne, E.siffleFin = nil, nil
		X.dire("CoupDeSifflet")
		X.direArbitre("Siffle", 1.5)
		envoyer("Fermer")
		return true
	end
	return false
end
return A
