-- L'arbitre : matchs, règles, ballon, actions. Tout ce qui compte est décidé ici.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Balle = require(Shared:WaitForChild("Balle"))
local Equipes = require(script.Parent:WaitForChild("Equipes"))
local IA = require(script.Parent:WaitForChild("IA"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))
Players.CharacterAutoLoads = false

local L, W, CAGE = Config.DemiLongueur, Config.DemiLargeur, Config.But
local V = Vector3.new
local plat = V(1, 0, 1)
local dist = IA.dist
local function distant(nom)
	local r = Instance.new("RemoteEvent")
	r.Name, r.Parent = nom, ReplicatedStorage
	return r
end
local Jeu, Action = distant("Jeu"), distant("Action")

------------------------------------------------ état du match
local b = { p = V(0, Balle.R, 0), v = Vector3.zero, s = 0 } -- o : porteur, mains : tenue à la main
local M = { joueurs = {}, balle = b, phase = "Presentation", t = os.clock(), trace = {}, debutTrace = 0, numero = 0, chasseurs = {}, rang = {} }
local camp = 1 -- s'inverse à la mi-temps
local scores, clubs = { 0, 0 }, { Config.Clubs[1], Config.Clubs[2] }
local jeton, temps = 0, 0
function M.sens(eq)
	return (if eq == 1 then 1 else -1) * camp
end
IA.brancher(M)
local function dire(cle, v)
	Jeu:FireAllClients(cle, v)
end
local function phase(nom)
	M.phase = nom
	workspace:SetAttribute("Phase", nom)
end
local function racine(p)
	return p.modele and p.modele.Parent and p.modele:FindFirstChild("HumanoidRootPart")
end
local function regard(p)
	local r = racine(p)
	local d = if r then r.CFrame.LookVector * plat else V(0, 0, 1)
	return if d.Magnitude > 0.01 then d.Unit else V(0, 0, M.sens(p.eq))
end
local function placer(p, pos, vers)
	local h = p.modele and p.modele:FindFirstChildOfClass("Humanoid")
	local r = racine(p)
	if not h or not r then
		return
	end
	local ici = V(pos.X, h.HipHeight + r.Size.Y / 2 + 0.05, pos.Z)
	local la = V(vers.X, ici.Y, vers.Z)
	p.modele:PivotTo(if (la - ici).Magnitude > 0.1 then CFrame.lookAt(ici, la) else CFrame.new(ici))
	r.AssemblyLinearVelocity = Vector3.zero
	p.pos, p.vit, p.but = ici * plat, Vector3.zero, ici * plat
end
local function figer(p, oui)
	p.fige = oui
	if p.modele then
		p.modele:SetAttribute("Fige", oui)
	end
end
local function geste(p, nom, dir)
	dire("Geste", { n = p.id, g = nom, d = dir })
end
function M.gardien(eq)
	return M.joueurs[(eq - 1) * Config.Joueurs + 1]
end
local function gagner(p, cle, n)
	p.bilan[cle] = (p.bilan[cle] or 0) + 1
	if p.joueur then
		Donnees.ajouter(p.joueur, "Pieces", Config.Gains[n or cle])
		Jeu:FireClient(p.joueur, "Gain", { quoi = cle, n = Config.Gains[n or cle] })
	end
end

------------------------------------------------ ballon
local function diffuser(genre)
	dire("Balle", { p = b.p, v = b.v, s = b.s, t = workspace:GetServerTimeNow(), o = if b.o then b.o.id else 0, m = b.mains, h = b.haut, g = genre, e = b.effet })
end
local function retracer()
	M.numero += 1
	M.trace, M.debutTrace = Balle.tracer(b, 3.2, 0.1), M.t
end
local function donner(p, mains)
	local avant = M.dernier
	if avant and avant ~= p and avant.eq == p.eq and b.genre == "Passe" then
		p.offerte = avant
	elseif avant and avant.eq ~= p.eq then
		p.offerte = nil
		if M.phase == "Jeu" and p.poste ~= 1 then
			gagner(p, "Recup")
		end
	end
	b.o, b.mains, b.haut, b.v, b.s, b.genre, b.effet = p, mains == true, false, Vector3.zero, 0, nil, nil
	b.reste = 0
	M.dernier, M.cible = p, nil
	p.depuis, p.patience = M.t, 0.9 + math.random() * 1.4
	diffuser("Prise")
end
local function lancer(p, v, s, genre, depart)
	b.p = depart or b.p
	b.o, b.mains, b.haut, b.v, b.s, b.genre, b.reste = nil, false, false, v, s or 0, genre, 0
	b.effet = if genre == "Tir" and p.joueur then p.joueur:GetAttribute("Effet") else nil
	p.bloque = M.t + 0.4
	M.dernier, M.cible = p, nil
	if genre == "Tir" then
		M.frappeur = p
	end
	if M.tireur then
		figer(M.tireur, false)
		M.tireur = nil
		for _, q in M.joueurs do
			figer(q, false)
		end
		phase("Jeu")
	end
	retracer()
	diffuser(genre)
end
local function hasard(sigma)
	return (math.random() + math.random() + math.random() - 1.5) * sigma * 1.6
end
local function peutJouer(p)
	return p.pos and (M.phase == "Jeu" or M.tireur == p) and M.t > (p.sol or 0)
end

-- `x` : -1 à 1 selon l'axe X du monde, `y` : 0 à 1 en hauteur, `courbe` : poussée vers X positif
function M.tirer(p, x, y, force, courbe)
	if not peutJouer(p) then
		return false
	end
	local reprise = false
	if b.o ~= p then -- reprise de volée ou tête
		if b.o or M.tireur or dist(b.p, p.pos) > 5.5 or b.p.Y > Config.Controle.tete or M.t < (p.bloque or 0) then
			return false
		end
		reprise = b.p.Y > 4.6
	end
	local s = M.sens(p.eq)
	local cage = V(0, 0, s * L)
	local depart = b.p
	if b.mains then
		return M.degager(p)
	end
	local d = dist(depart, cage)
	if d > 150 or (depart.Z - cage.Z) * s > -1 then
		return M.degager(p)
	end
	local talent = Config.talent(p.joueur, "Tir")
	local gene = IA.gene(p.eq, p.pos)
	local sigma = (0.5 + d * 0.021 + (if gene < 6 then 1.1 else 0) + math.max(0, force - 0.85) * 9) * (1 - talent) * (if p.joueur then 0.8 else 1.45)
	local cible = V(x * (CAGE.demi - 1.4) + hasard(sigma), math.max(Balle.R + 0.2, y * (CAGE.hauteur - 1.6) + 1 + hasard(sigma * 0.55) + math.max(0, force - 0.88) * d * 0.09), cage.Z)
	local vitesse = (Config.Tir.mini + (Config.Tir.maxi - Config.Tir.mini) * force) * (1 + talent * 0.4) * (if reprise then 0.78 else 1)
	local spin = math.clamp(courbe, -1, 1) * 0.5 * s
	lancer(p, Balle.viser(depart, cible, vitesse, spin), spin, "Tir")
	p.bilan.Tirs = (p.bilan.Tirs or 0) + 1
	geste(p, if reprise then "Tete" else "Tir")
	return true
end
-- Dégagement ou ballon en profondeur, droit devant
function M.degager(p, dir)
	if not peutJouer(p) or b.o ~= p then
		return false
	end
	local u = dir or (if p.joueur then regard(p) else V(hasard(0.5), 0, M.sens(p.eq)).Unit)
	local n = if p.poste == 1 then 95 else 70
	local c = p.pos + u * n
	lancer(p, Balle.lober(b.p, V(math.clamp(c.X, -W + 6, W - 6), 1, math.clamp(c.Z, -L + 6, L - 6)), 1.75), 0, "Passe")
	geste(p, "Tir")
	return true
end
function M.passer(p, q, haut, dir)
	if not peutJouer(p) or b.o ~= p then
		return false
	end
	local depart = b.p
	local c, d
	if q then
		d = dist(q.pos, depart)
		c = q.pos + q.vit * (if haut then 0.8 + d * 0.011 else d / (30 + d * 0.55)) * 0.85
	else
		c = p.pos + dir * 42
	end
	c = V(math.clamp(c.X, -W + 3, W - 3), Balle.R, math.clamp(c.Z, -L + 3, L - 3))
	d = math.max(6, dist(c, depart))
	local sigma = d * 0.032 * (1 - Config.talent(p.joueur, "Passe")) * (if p.joueur then 0.7 else 1)
	c += V(hasard(sigma), 0, hasard(sigma))
	if haut then
		lancer(p, Balle.lober(depart, c, 0.8 + d * 0.011), 0, "Passe")
	else
		lancer(p, ((c - depart) * plat).Unit * math.min(104, 32 + d * 0.6), 0, "Passe")
	end
	M.cible = q
	geste(p, if b.haut then "Touche" else "Passe")
	return true
end
local function pousser(p, dir, vitesse, duree)
	p.elan, p.elanV, p.elanFin = dir, vitesse, M.t + duree
end
function M.crocheter(p, dir)
	if b.o ~= p or b.mains or M.phase ~= "Jeu" or M.t < (p.crochet or 0) or M.t < (p.sol or 0) then
		return
	end
	p.crochet, p.abri = M.t + Config.Crochet.recharge, M.t + Config.Crochet.abri
	pousser(p, dir, Config.Crochet.vitesse * 0.9, Config.Crochet.duree)
	geste(p, "Crochet", dir)
end
function M.plonger(p, sensX, haut)
	if M.t < (p.plonge or 0) or p.poste ~= 1 or b.o == p or M.t < (p.sol or 0) then
		return
	end
	p.plonge, p.vole = M.t + Config.Plongeon.recharge, M.t + Config.Plongeon.duree
	local dir = V(sensX, 0, 0)
	pousser(p, dir, Config.Plongeon.vitesse, 0.34)
	p.sol = nil
	p.apres = M.t + Config.Plongeon.duree
	geste(p, "Plongeon", V(sensX, if haut then 1 else 0, 0))
end
local remise -- définie plus bas
function M.tacler(p)
	if M.phase ~= "Jeu" or M.t < (p.tacle or 0) or M.t < (p.sol or 0) then
		return
	end
	p.tacle = M.t + Config.Tacle.recharge
	geste(p, "Tacle")
	local o = b.o
	if not o or o.eq == p.eq or b.mains or math.min(dist(o.pos, p.pos), dist(b.p, p.pos)) > Config.Tacle.rayon then
		return
	end
	local face = regard(o):Dot(((p.pos - o.pos) * plat + V(0.01, 0, 0)).Unit) -- 1 : on arrive de face
	local chance = (if p.joueur then Config.Tacle.reussite else 0.4) + Config.talent(p.joueur, "Defense") - Config.talent(o.joueur, "Dribble") + (if face > 0.2 then 0.12 elseif face < -0.4 then -0.3 else 0)
	if M.t > (o.abri or 0) and math.random() < chance then
		o.bloque = M.t + 0.8
		donner(p)
		dire("Tacle", { n = p.id, o = o.id, ok = true })
	else
		p.sol = M.t + 0.35
	end
end
function M.glisser(p, dir)
	if M.phase ~= "Jeu" or M.t < (p.tacle or 0) or M.t < (p.sol or 0) or b.o == p or p.poste == 1 then
		return
	end
	dir = if dir.Magnitude > 0.1 then dir.Unit else regard(p)
	p.tacle, p.glisse = M.t + Config.Glissade.recharge, { fin = M.t + Config.Glissade.duree, dir = dir }
	pousser(p, dir, Config.Glissade.vitesse, Config.Glissade.duree)
	geste(p, "Glissade", dir)
end
local function faute(p, o)
	local cage = V(0, 0, -M.sens(p.eq) * L)
	local surface = math.abs(o.pos.X) < Config.Surface.demi and math.abs(o.pos.Z - cage.Z) < Config.Surface.profondeur
	p.jaunes = (p.jaunes or 0) + 1
	dire("Faute", { n = p.id, o = o.id, penalty = surface })
	remise(if surface then "Penalty" else "CoupFranc", o.eq, if surface then V(0, 0, cage.Z + M.sens(p.eq) * Config.Penalty) else o.pos)
end
local function glissades()
	for _, p in M.joueurs do
		local g = p.glisse
		if g and p.pos then
			if M.t > g.fin then
				p.glisse, p.sol = nil, M.t + Config.Glissade.sol
			elseif M.phase == "Jeu" and not g.touche and b.p.Y < 3 and not b.mains and dist(b.p, p.pos + g.dir * 2) < Config.Glissade.rayon - 1.4 and not (b.o and b.o.eq == p.eq) then
				g.touche = true
				local o = b.o
				if o then
					o.sol, o.bloque = M.t + 0.9, M.t + 1
					geste(o, "Chute", g.dir)
					if regard(o):Dot(g.dir) > 0.45 and math.random() < 0.62 then
						faute(p, o)
						return
					end
					p.bilan.Recup = (p.bilan.Recup or 0) + 1
				end
				lancer(p, g.dir * 40 + V(0, 8, 0), 0, "Tacle")
				p.bloque = g.fin
			end
		end
	end
end

------------------------------------------------ contacts avec la balle
local function arreter(p, vitesse, ecart)
	local vole = M.t < (p.vole or 0)
	local tir = b.genre == "Tir"
	local chance = 1.1 - math.max(0, vitesse - 70) * 0.0055 - math.max(0, ecart - 2) * 0.07 + Config.talent(p.joueur, "Defense") + (if p.joueur then 0.12 else 0)
	if math.random() > math.clamp(chance, 0.12, 0.97) then
		p.rate = M.numero -- battu
		return
	end
	if tir then
		gagner(p, "Arret")
		dire("Arret", { n = p.id })
	end
	if vitesse < 88 or math.random() < 0.45 then
		donner(p, true)
	else -- repousse sur le côté
		local s = M.sens(p.eq)
		local x = if math.abs(b.p.X - p.pos.X) > 0.4 then math.sign(b.p.X - p.pos.X) else math.random(0, 1) * 2 - 1
		lancer(p, V(x * (26 + math.random() * 14), 10 + math.random() * 10, s * (8 + math.random() * 22)), 0, "Parade")
	end
	if not vole then
		geste(p, "Prise")
	end
end
local function contacts(avant)
	local vitesse, mieux, qui, ecartQui = b.v.Magnitude, 99, nil, 0
	local trajet = b.p - avant
	for _, p in M.joueurs do
		if p.pos and M.t > (p.bloque or 0) and M.t > (p.sol or 0) and not p.glisse then
			local k = if trajet.Magnitude > 0.01 then math.clamp(((p.pos - avant) * plat):Dot(trajet * plat) / math.max(0.01, (trajet * plat):Dot(trajet * plat)), 0, 1) else 0
			local pt = avant + trajet * k
			local d = dist(pt, p.pos)
			local gb = p.poste == 1 and math.abs(p.pos.X) < Config.Surface.demi and math.abs(p.pos.Z + M.sens(p.eq) * L) < Config.Surface.profondeur
			local rayon, haut = Config.Controle.rayon, Config.Controle.hauteur
			if gb then
				local vole = M.t < (p.vole or 0)
				rayon, haut = if vole then 5.4 else Config.Plongeon.debout, if vole then 9.8 else 8.6
				if p.rate == M.numero then
					continue
				end
			elseif M.cible == p then
				rayon += 0.9
			end
			if d < rayon and pt.Y < haut and d < mieux then
				if not gb then
					if vitesse > 74 and d > 2 then
						continue -- trop rapide pour la contrôler
					end
					if M.dernier and M.dernier.eq ~= p.eq and vitesse > 34 then
						if p.essai == M.numero then
							continue
						end
						p.essai = M.numero
						if math.random() > 0.62 then
							continue
						end
					end
				end
				mieux, qui, ecartQui = d, p, d
			end
		end
	end
	if not qui then
		return
	end
	if qui.poste == 1 and math.abs(qui.pos.Z + M.sens(qui.eq) * L) < Config.Surface.profondeur and math.abs(qui.pos.X) < Config.Surface.demi then
		if b.genre == "Passe" and M.dernier and M.dernier.eq == qui.eq and vitesse < 60 then
			donner(qui) -- passe en retrait : au pied
		else
			arreter(qui, vitesse, ecartQui)
		end
	elseif vitesse > 74 then -- contre
		b.p = V(b.p.X, b.p.Y, b.p.Z)
		local v = b.v
		lancer(qui, V(v.X * -0.2 + hasard(22), math.abs(v.Y) * 0.4 + 8 + math.random() * 10, v.Z * -0.22), 0, "Contre")
	else
		donner(qui)
	end
end

------------------------------------------------ remises en jeu
local function eloigner(centre, eq, rayon)
	for _, q in M.joueurs do
		if q.pos and q.eq ~= eq and q.poste ~= 1 and dist(q.pos, centre) < rayon then
			local d = (q.pos - centre) * plat
			d = if d.Magnitude > 0.2 then d.Unit else V(0, 0, M.sens(eq))
			local c = centre + d * (rayon + 1)
			if math.abs(c.X) > W - 2 or math.abs(c.Z) > L - 2 then
				c = centre + (V(0, 0, 0) - centre).Unit * (rayon + 1)
			end
			placer(q, c, centre)
		end
	end
end
function remise(genre, eq, pos)
	jeton += 1
	local mien = jeton
	phase("Arret")
	if M.tireur then
		figer(M.tireur, false)
		M.tireur = nil
	end
	b.o, b.v, b.s, M.cible, b.genre = nil, b.v * 0.3, 0, nil, nil
	diffuser("Arret")
	dire("Remise", { genre = genre, eq = eq, pos = pos })
	task.spawn(function()
		if genre ~= "Engagement" then
			task.wait(Config.Pauses.Remise)
			if mien ~= jeton then
				return
			end
		end
		pos *= plat
		-- Le tireur : la vraie personne la mieux placée, sinon le robot le plus proche
		local tireur, mieux = nil, math.huge
		for _, q in M.joueurs do
			if q.eq == eq and q.pos then
				local n = dist(q.pos, pos) - (if q.joueur then 38 else 0)
				if genre == "SixMetres" then
					n = if q.poste == 1 then -1 else math.huge
				elseif q.poste == 1 then
					n += 400
				elseif genre == "Engagement" then
					n = if Config.Postes[q.poste].id == "BU" then 0 else 100 + q.id
				elseif genre == "Penalty" and Config.Postes[q.poste].id == "BU" then
					n -= 30
				end
				if n < mieux then
					tireur, mieux = q, n
				end
			end
		end
		if not tireur then
			return
		end
		local s = M.sens(eq)
		local vise = if genre == "Touche" then V(0, 0, pos.Z + s * 14) elseif genre == "Corner" then V(0, 0, s * (L - 22)) else V(0, 0, s * L)
		local u = ((vise - pos) * plat).Unit
		if genre == "Penalty" then
			for _, q in M.joueurs do
				if q ~= tireur and q.poste ~= 1 and q.pos then
					placer(q, V((q.id % 7 - 3) * 9, 0, s * (L - Config.Surface.profondeur - 6 - q.eq * 3)), pos)
				end
			end
			placer(M.gardien(3 - eq), V(0, 0, s * (L - 1.5)), pos)
		else
			eloigner(pos, eq, if genre == "Touche" then 10 else 22)
		end
		placer(tireur, pos - u * 2.1, pos + u * 10)
		figer(tireur, true)
		tireur.sol = nil
		M.tireur, M.genre, M.limite = tireur, genre, M.t + (if tireur.joueur then Config.Pauses.Delai else 1.2 + math.random() * 0.8)
		b.p = pos + V(0, Balle.R, 0)
		b.o, b.mains, b.haut, b.v, M.dernier, M.cible = tireur, genre == "Touche", genre == "Touche", Vector3.zero, tireur, nil
		tireur.depuis, tireur.offerte = M.t, nil
		diffuser("Pose")
		if tireur.joueur then
			Jeu:FireClient(tireur.joueur, "ATonTour", genre)
		end
	end)
end
-- Le robot tire ; une personne trop lente est jouée d'office
local function executerRemise()
	local p = M.tireur
	if not p or M.t < M.limite then
		return
	end
	M.limite = M.t + 1
	local s = M.sens(p.eq)
	if M.genre == "Penalty" then
		M.tirer(p, (math.random(0, 1) * 2 - 1) * (0.5 + math.random() * 0.45), math.random() * 0.7, 0.45 + math.random() * 0.35, 0)
	elseif M.genre == "CoupFranc" and dist(p.pos, V(0, 0, s * L)) < 75 then
		local c = math.random(0, 1) * 2 - 1
		M.tirer(p, c * 0.8, 0.75, 0.45, c * 0.9)
	elseif M.genre == "Corner" then
		local mieux, qui = math.huge, nil
		for _, q in M.joueurs do
			if q.eq == p.eq and q ~= p and q.pos then
				local d = dist(q.pos, V(0, 0, s * (L - 20)))
				if d < mieux then
					mieux, qui = d, q
				end
			end
		end
		M.passer(p, qui, true)
	else
		local q = IA.receveur(p)
		M.passer(p, q, q ~= nil and (dist(q.pos, p.pos) > 46 or M.genre == "SixMetres" and dist(q.pos, p.pos) > 30))
	end
end
local function engagement(eq)
	for _, p in M.joueurs do
		if p.modele then
			local poste = Config.Postes[p.poste]
			local s = M.sens(p.eq)
			local z = poste.z * 0.62 - 0.12
			local c = V(-poste.x * s * W, 0, (if p.poste == 1 then poste.z else math.min(-0.09, z)) * s * L)
			if poste.id == "BU" then
				c = V(0, 0, if p.eq == eq then 0 else -24 * s)
			end
			p.sol, p.glisse, p.elanFin, p.bloque = nil, nil, nil, nil
			placer(p, c, V(0, 0, 0) + V(c.X, 0, c.Z + 10 * s))
			figer(p, true)
		end
	end
	b.p, b.v = V(0, Balle.R, 0), Vector3.zero
	remise("Engagement", eq, V(0, 0, 0))
end
local pretBut = false
local function but(eq)
	jeton += 1
	local mien = jeton
	scores[eq] += 1
	workspace:SetAttribute("Score" .. eq, scores[eq])
	phase("But")
	local auteur = if M.frappeur and M.frappeur.eq == eq then M.frappeur elseif M.dernier and M.dernier.eq == eq then M.dernier else nil
	local passeur = auteur and auteur.offerte
	if auteur then
		gagner(auteur, "But")
		if auteur.joueur then
			Donnees.ajouter(auteur.joueur, "Buts", 1)
		end
		if passeur and passeur ~= auteur then
			gagner(passeur, "Passe")
			if passeur.joueur then
				Donnees.ajouter(passeur.joueur, "Passes", 1)
			end
		else
			passeur = nil
		end
	end
	b.o = nil
	local joie = if auteur and auteur.joueur then auteur.joueur:GetAttribute("Joie") or "Bras" else Config.Rayons[2].articles[math.random(1, 4)].id
	dire("But", { eq = eq, n = if auteur then auteur.id else 0, nom = if auteur then auteur.nom else nil, passe = if passeur then passeur.nom else nil, joie = joie, v = math.floor(b.v.Magnitude) })
	for _, p in M.joueurs do
		if p.pos then -- on file fêter ça vers le poteau de corner, les autres reviennent au centre
			p.but = if p == auteur then V(math.sign(p.pos.X + 0.1) * (W - 14), 0, M.sens(eq) * (L - 16)) elseif auteur and p.eq == eq and p.poste ~= 1 then V(math.sign(auteur.pos.X + 0.1) * (W - 20 - p.poste * 1.5), 0, M.sens(eq) * (L - 22 - p.poste * 2)) else V(p.pos.X * 0.5, 0, p.pos.Z * 0.4)
			p.sprint = p.eq == eq
		end
	end
	pretBut = true
	task.delay(Config.Pauses.But, function()
		pretBut = false
		if mien == jeton then
			engagement(3 - eq)
		end
	end)
end
-- La balle est-elle sortie ? `b.p` au-delà d'une ligne
local function sorties()
	local p = b.p
	local x, z = math.abs(p.X), math.abs(p.Z)
	local dernier = M.dernier and M.dernier.eq or 1
	if z > L + Balle.R then
		local bout = math.sign(p.Z)
		local defend = if M.sens(1) == bout then 2 else 1 -- qui garde ce but
		if x < CAGE.demi and p.Y < CAGE.hauteur then
			but(3 - defend)
		elseif dernier == defend then
			remise("Corner", 3 - defend, V(math.sign(p.X + 0.01) * (W - 1), 0, bout * (L - 1)))
		else
			remise("SixMetres", defend, V(math.sign(p.X + 0.01) * 9, 0, bout * (L - 14)))
		end
		return true
	elseif x > W + Balle.R then
		remise("Touche", 3 - dernier, V(math.sign(p.X) * (W + 0.4), 0, math.clamp(p.Z, -L + 4, L - 4)))
		return true
	end
	return false
end

------------------------------------------------ chaque image
local repartition = 0
local function bouger(p, dt)
	local h = p.modele:FindFirstChildOfClass("Humanoid")
	local r = racine(p)
	if not h or not r then
		return
	end
	if p.elanFin and M.t < p.elanFin then
		h.WalkSpeed = p.elanV
		h:Move(p.elan, false)
		return
	end
	if p.fige or M.t < (p.sol or 0) or M.tireur == p or (p.apres and M.t < p.apres) then
		h:Move(Vector3.zero, false)
		return
	end
	local but = p.but or p.pos
	if M.phase == "Arret" and b.o and b.o.eq ~= p.eq and p.poste ~= 1 and dist(but, b.p) < 22 then
		local e = (but - b.p) * plat
		but = b.p + (if e.Magnitude > 0.5 then e.Unit else V(0, 0, -M.sens(p.eq))) * 23
	end
	local d = (but - p.pos) * plat
	if d.Magnitude < (if p.poste == 1 then 0.7 else 1.6) then
		h:Move(Vector3.zero, false)
		local vers = (b.p - p.pos) * plat -- à l'arrêt, il regarde la balle
		if vers.Magnitude > 3 and b.o ~= p then
			r.CFrame = r.CFrame:Lerp(CFrame.lookAt(r.CFrame.Position, r.CFrame.Position + vers), math.min(1, dt * 8))
		end
		return
	end
	local v = if p.sprint then Config.Vitesse.robot else Config.Vitesse.marche * 0.86
	h.WalkSpeed = v * (if b.o == p then Config.Vitesse.balle else 1) * (if d.Magnitude < 4 then 0.7 else 1)
	h:Move(d.Unit, false)
end
local dernierTick, dernierEnvoi = os.clock(), 0
RunService.Heartbeat:Connect(function()
	local t = os.clock()
	local dt = math.min(0.1, t - dernierTick)
	dernierTick, M.t = t, t
	for _, p in M.joueurs do
		local r = racine(p)
		if r then
			local ici = r.CFrame.Position * plat
			local v = if p.pos then (ici - p.pos) / math.max(dt, 0.001) else Vector3.zero
			p.vit = if v.Magnitude > 70 then Vector3.zero else (p.vit or Vector3.zero):Lerp(v, math.min(1, dt * 10))
			p.pos = ici
		else
			p.pos = nil
		end
	end
	-- Porteur disparu
	if b.o and not b.o.pos then
		b.o, b.mains, b.haut = nil, false, false
		retracer()
		diffuser("Libre")
	end
	local avant = b.p
	if b.o then
		local r = racine(b.o)
		if M.tireur == b.o and not b.haut then
			-- posée au sol, elle attend
		elseif b.mains then
			b.p = Balle.mains(r.CFrame, b.haut)
		else
			b.p = Balle.pied(r.CFrame, b.o.vit.Magnitude, t)
		end
	else
		Balle.avancer(b, dt)
	end
	if M.phase == "Jeu" then
		if not (b.o and b.mains) and sorties() then
			return
		end
		if not b.o then
			contacts(avant)
		end
		glissades()
	elseif M.phase == "Arret" then
		executerRemise()
	end
	if M.phase == "Jeu" or M.phase == "Arret" then
		temps += dt
		if t > repartition then
			repartition = t + 0.1
			IA.repartir()
		end
		-- Une main secourable : la balle ne reste jamais dans un gant plus de 6 s
		if b.o and b.mains and M.phase == "Jeu" and b.o.joueur and t > b.o.depuis + 6 then
			M.degager(b.o)
		end
	end
	for _, p in M.joueurs do
		if p.pos and not p.joueur then
			if (M.phase == "Jeu" or M.phase == "Arret") and M.tireur ~= p and t > (p.pense or 0) then
				p.pense = t + 0.08 + math.random() * 0.05
				IA.penser(p)
			end
			bouger(p, dt)
		end
	end
	if t > dernierEnvoi + 0.6 then
		dernierEnvoi = t
		if not b.o then
			diffuser()
		end
		local total = Config.MiTemps
		workspace:SetAttribute("Temps", math.floor(if M.periode == 3 then 5400 + temps / Config.Prolongation * 900 else ((M.periode or 1) - 1) * 2700 + math.min(1.06, temps / total) * 2700))
	end
end)

------------------------------------------------ qui joue où
local function creerPlaces()
	for eq = 1, 2 do
		for poste = 1, Config.Joueurs do
			local id = (eq - 1) * Config.Joueurs + poste
			local p = { id = id, eq = eq, poste = poste, bilan = {}, patience = 1, depuis = 0, vit = Vector3.zero }
			p.robot = Equipes.robot(id)
			p.modele = p.robot
			p.nom = if p.robot then p.robot.Name else "Robot"
			p.nomRobot = p.nom
			table.insert(M.joueurs, p)
		end
	end
end
local function afficherPlaces()
	local l = {}
	for i, p in M.joueurs do
		l[i] = if p.joueur then p.joueur.Name else ""
	end
	workspace:SetAttribute("Places", table.concat(l, ","))
end
local function habillerTous()
	for _, p in M.joueurs do
		if p.modele then
			Equipes.habiller(p, clubs[p.eq])
		end
	end
end
local function placeDe(j)
	for _, p in M.joueurs do
		if p.joueur == j then
			return p
		end
	end
	return nil
end
local function quitter(j)
	local p = placeDe(j)
	if not p then
		return
	end
	local ici = p.pos
	if b.o == p then
		b.o, b.mains, b.haut = nil, false, false
		if M.tireur == p then -- le robot prend le relais
			M.limite = M.t + 1
			b.o = p
		else
			retracer()
			diffuser("Libre")
		end
	end
	p.joueur, p.modele, p.nom = nil, p.robot, p.nomRobot
	if p.robot then
		p.robot.Parent = workspace
		Equipes.habiller(p, clubs[p.eq])
		placer(p, ici or IA.lieu(p.eq, Config.Postes[p.poste].x, Config.Postes[p.poste].z), b.p)
		figer(p, p.fige == true)
	end
	j:SetAttribute("Place", 0)
	afficherPlaces()
end
local function incarner(p, j)
	local perso = j.Character
	if not perso or placeDe(j) ~= p then
		return
	end
	local ici = p.pos or IA.lieu(p.eq, Config.Postes[p.poste].x, Config.Postes[p.poste].z)
	if p.robot then
		p.robot.Parent = nil
	end
	p.modele, p.nom = perso, j.DisplayName
	Equipes.normaliser(perso)
	if placeDe(j) ~= p or j.Character ~= perso then
		return
	end
	Equipes.habiller(p, clubs[p.eq])
	placer(p, ici, b.p)
	figer(p, p.fige == true)
end
local entrees = {}
local function entrer(j, id)
	if type(id) ~= "number" or id ~= math.floor(id) then
		return
	end
	local p = M.joueurs[id]
	if not p or p.joueur or os.clock() < (entrees[j] or 0) then
		return
	end
	entrees[j] = os.clock() + 1.5
	quitter(j)
	p.joueur, p.bilan = j, {}
	j:SetAttribute("Place", id)
	afficherPlaces()
	j:LoadCharacter() -- CharacterAdded termine le travail
end

------------------------------------------------ messages des téléphones
local function nombre(x, a, z)
	return if type(x) == "number" and x == x then math.clamp(x, a, z) else 0
end
local function direction(d)
	if typeof(d) ~= "Vector3" or d ~= d or (d * plat).Magnitude < 0.05 or d.Magnitude > 10 then
		return nil
	end
	return (d * plat).Unit
end
local ACTES = {
	Tir = function(p, a)
		local s = M.sens(p.eq)
		local r = racine(p)
		if b.o == p and not b.mains and M.phase == "Jeu" and r and regard(p):Dot(((V(0, 0, s * L) - p.pos) * plat).Unit) < -0.35 then
			return M.degager(p) -- dos au but : il dégage
		end
		M.tirer(p, -s * nombre(a.x, -1.15, 1.15), nombre(a.y, 0, 1.1), nombre(a.f, 0, 1), -s * nombre(a.c, -1, 1))
	end,
	Passe = function(p, a)
		local dir = direction(a.d) or regard(p)
		if b.mains and p.poste == 1 and a.h then
			return M.degager(p, dir)
		end
		local q, note = nil, 0
		if b.o == p then
			q, note = IA.receveur(p, dir)
		end
		M.passer(p, if note > -500 then q else nil, a.h == true, dir)
	end,
	Tacle = function(p)
		M.tacler(p)
	end,
	Glissade = function(p, a)
		M.glisser(p, direction(a.d) or regard(p))
	end,
	Crochet = function(p, a)
		M.crocheter(p, direction(a.d) or regard(p))
	end,
	Plongeon = function(p, a)
		local d = direction(a.d)
		M.plonger(p, if d and math.abs(d.X) > 0.15 then math.sign(d.X) else math.sign(b.p.X - (p.pos or b.p).X + 0.01), a.h == true)
	end,
	Appel = function(p)
		if M.t > (p.finAppel or 0) then
			p.appel, p.finAppel = M.t + 1.8, M.t + 2
			geste(p, "Appel")
		end
	end,
}
local cadence = {}
Action.OnServerEvent:Connect(function(j, quoi, a, c)
	if quoi == "Entrer" then
		entrer(j, a)
	elseif quoi == "Sortir" then
		quitter(j)
		if j.Character then
			j.Character:Destroy()
		end
	elseif quoi == "Acheter" then
		Jeu:FireClient(j, "Achat", { rep = Donnees.acheter(j, a, c), id = c })
		local p = placeDe(j)
		if p and p.modele == j.Character and p.modele and a == "Crampons" then
			Equipes.habiller(p, clubs[p.eq])
		end
	elseif type(quoi) == "string" and ACTES[quoi] and type(a) == "table" then
		local p = placeDe(j)
		if p and p.pos and M.t > (cadence[j] or 0) then
			cadence[j] = M.t + 0.06
			ACTES[quoi](p, a)
		end
	end
end)

------------------------------------------------ arrivées et départs
local function arriver(j)
	j:SetAttribute("Place", 0)
	j.CharacterAdded:Connect(function(perso)
		local p = placeDe(j)
		if not p then
			return
		end
		perso:WaitForChild("HumanoidRootPart")
		local h = perso:WaitForChild("Humanoid")
		h.Died:Once(function()
			task.wait(2)
			if j.Parent == Players and j.Character == perso and placeDe(j) then
				j:LoadCharacter()
			end
		end)
		task.wait(0.1)
		incarner(p, j)
	end)
	Donnees.charger(j)
end
Players.PlayerAdded:Connect(arriver)
Players.PlayerRemoving:Connect(function(j)
	quitter(j)
	cadence[j], entrees[j] = nil, nil
	Donnees.liberer(j)
end)
game:BindToClose(Donnees.tous)
task.spawn(function()
	while true do
		task.wait(120)
		for _, j in Players:GetPlayers() do
			Donnees.sauver(j)
		end
	end
end)

------------------------------------------------ déroulement d'un match
local function attendre(cond)
	repeat
		task.wait(0.1)
	until cond()
end
local function periode(n, duree, premier, enOr)
	M.periode, temps = n, 0
	workspace:SetAttribute("Periode", n)
	engagement(premier)
	attendre(function()
		if enOr and scores[1] ~= scores[2] and pretBut then
			return true
		end
		-- L'arbitre laisse finir l'action
		local danger = math.abs(b.p.Z) > L - 48 and temps < duree + 9
		return temps >= duree and M.phase == "Jeu" and not danger
	end)
	if enOr and pretBut then
		task.wait(Config.Pauses.But - 1)
	end
	jeton += 1
	M.tireur = nil
end
local function bilanDe(p)
	local x = p.bilan
	return (x.But or 0) * 3 + (x.Passe or 0) * 2 + (x.Arret or 0) * 1.1 + (x.Recup or 0) * 0.25 + (x.Tirs or 0) * 0.2
end
local function match()
	local i = math.random(#Config.Clubs)
	local k = (i + math.random(#Config.Clubs - 1) - 1) % #Config.Clubs + 1
	clubs, scores, camp = { Config.Clubs[i], Config.Clubs[k] }, { 0, 0 }, 1
	M.periode, temps, M.dernier, M.frappeur, M.tireur = 1, 0, nil, nil, nil
	b.o, b.mains, b.haut, b.v, b.p = nil, false, false, Vector3.zero, V(0, Balle.R, 0)
	for eq = 1, 2 do
		workspace:SetAttribute("Club" .. eq, clubs[eq].id)
		workspace:SetAttribute("Score" .. eq, 0)
	end
	workspace:SetAttribute("Temps", 0)
	workspace:SetAttribute("Camp", camp)
	habillerTous()
	phase("Presentation")
	diffuser("Pose")
	for _, p in M.joueurs do
		p.bilan, p.jaunes, p.offerte = {}, 0, nil
		if p.modele then -- les deux équipes alignées face à la tribune

			placer(p, V(0, 0, (if p.eq == 1 then -1 else 1) * (6 + (p.poste - 1) * 4.6)), V(-60, 0, (if p.eq == 1 then -1 else 1) * (6 + (p.poste - 1) * 4.6)))
			figer(p, true)
		end
	end
	task.wait(Config.Pauses.Presentation)
	local premier = math.random(1, 2)
	periode(1, Config.MiTemps, premier)
	phase("MiTemps")
	dire("MiTemps", { scores[1], scores[2] })
	task.wait(Config.Pauses.MiTemps)
	camp = -1
	workspace:SetAttribute("Camp", camp)
	periode(2, Config.MiTemps, 3 - premier)
	if scores[1] == scores[2] then
		dire("Prolongation", true)
		periode(3, Config.Prolongation, premier, true)
	end
	-- Résultat
	local homme, mieux = nil, -1
	for _, p in M.joueurs do
		local n = bilanDe(p) + (if scores[p.eq] > scores[3 - p.eq] then 1 else 0)
		if n > mieux then
			homme, mieux = p, n
		end
	end
	local tableau = {}
	for k2, p in M.joueurs do
		local x = p.bilan
		tableau[k2] = { nom = p.nom, eq = p.eq, poste = Config.Postes[p.poste].id, b = x.But or 0, p = x.Passe or 0, a = x.Arret or 0, r = x.Recup or 0, note = math.min(10, math.floor((5.8 + bilanDe(p) * 0.55 + (if scores[p.eq] > scores[3 - p.eq] then 0.6 else 0)) * 10) / 10) }
		if p.joueur then
			local gagne, perdu = scores[p.eq] > scores[3 - p.eq], scores[p.eq] < scores[3 - p.eq]
			Donnees.ajouter(p.joueur, "Matchs", 1)
			Donnees.ajouter(p.joueur, "Arrets", x.Arret or 0)
			if gagne then
				Donnees.ajouter(p.joueur, "Victoires", 1)
			end
			gagner(p, if gagne then "Victoire" elseif perdu then "Defaite" else "Nul")
		end
	end
	b.o = nil
	phase("Fin")
	dire("Fin", { scores = { scores[1], scores[2] }, homme = homme and homme.nom, n = homme and homme.id, tableau = tableau })
	task.wait(Config.Pauses.Fin)
end

require(script.Parent:WaitForChild("Stade")).construire()
creerPlaces()
afficherPlaces()
for _, j in Players:GetPlayers() do
	task.spawn(arriver, j)
end
workspace:SetAttribute("Pret", true)
while true do
	match()
end
