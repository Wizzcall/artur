-- L'arbitre : matchs, règles, ballon, actions. Tout ce qui compte est décidé ici.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Balle = require(Shared:WaitForChild("Balle"))
local Profil = require(Shared:WaitForChild("Profil"))
local Equipes = require(script.Parent:WaitForChild("Equipes"))
local Actions = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Actions"))
local Dribbles = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Dribbles"))
local IA = require(script.Parent:WaitForChild("IA"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))
local Niveaux = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Niveaux"))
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
local Clubs = require(Shared:WaitForChild("Clubs"))
local Stades = require(Shared:WaitForChild("Stades"))
local Corps = require(Shared:WaitForChild("Corps"))
local Carriere = require(Shared:WaitForChild("Carriere"))
local Sifflet = require(Shared:WaitForChild("Sifflet"))
local Arbitrage = require(script.Parent:WaitForChild("Arbitrage"))
local officiel = nil -- match de carrière en cours : { j, m = affiche, essai }
local scores, clubs, tenues = { 0, 0 }, { Clubs.Tous[1], Clubs.Tous[2] }, {}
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
-- Hors-jeu : la ligne est l'avant-dernier adversaire, ou la balle si elle est plus loin
function M.ligneHorsJeu(eq)
	local s, a, z = M.sens(eq), -L, -L
	for _, q in M.joueurs do
		if q.eq ~= eq and q.pos then
			local v = q.pos.Z * s
			if v > a then
				a, z = v, a
			elseif v > z then
				z = v
			end
		end
	end
	return z * s
end
function M.horsJeu(q)
	local s = M.sens(q.eq)
	return q.pos.Z * s > math.max(0, b.p.Z * s, M.ligneHorsJeu(q.eq) * s) + 1.5
end
function M.gardien(eq)
	return M.joueurs[(eq - 1) * Config.Joueurs + 1]
end
local function gagner(p, cle, part) -- part : moins d'un entier si on n'a pas joué tout le match
	p.bilan[cle] = (p.bilan[cle] or 0) + 1
	if p.joueur then
		local n = math.floor(Config.Gains[cle] * (part or 1) + 0.5)
		Donnees.ajouter(p.joueur, "Pieces", n)
		local prime = Donnees.defi(p.joueur, cle)
		if prime > 0 then
			p.primes = (p.primes or 0) + prime
			Jeu:FireClient(p.joueur, "Defi", prime)
		end
		Jeu:FireClient(p.joueur, "Gain", { quoi = cle, n = n })
	end
end
-- But annulé : tout ce qu'il avait rapporté repart
local function perdre(p, cle, stat)
	if (p.bilan[cle] or 0) > 0 then
		p.bilan[cle] -= 1
		if p.joueur then
			Donnees.ajouter(p.joueur, "Pieces", -Config.Gains[cle])
			Donnees.ajouter(p.joueur, stat, -1)
			Donnees.defaire(p.joueur, cle)
		end
	end
end
-- L'XP du match, versée une seule fois : à la fin, ou en partant. `fin` : { resultat, part, note, prime }
local function verser(p, fin)
	if not p.joueur or p.verse then
		return
	end
	p.verse = true
	local l, xp = {}, 0
	local function ligne(nom, fois, pieces, x)
		xp += x
		if pieces > 0 or x > 0 then
			table.insert(l, { nom, fois, pieces, x })
		end
	end
	if fin then
		ligne(if fin.resultat == "Victoire" then "MATCH GAGNÉ" else "MATCH JOUÉ", 1, math.floor(Config.Gains[fin.resultat] * fin.part + 0.5), math.floor(Niveaux.Resultats[fin.resultat] * fin.part + 0.5))
	end
	for _, x in Niveaux.Actions do
		local n = p.bilan[x.id] or 0
		ligne(x.nom, n, n * Config.Gains[x.id], Niveaux.action(x, n))
	end
	if fin then
		ligne("BELLE NOTE", 1, 0, math.floor(Niveaux.note(fin.note) * fin.part + 0.5))
		ligne("DÉFIS RÉUSSIS", 1, p.primes or 0, 0)
		ligne("PRIME DE CARRIÈRE", 1, fin.prime, 0)
	end
	if xp > 0 then
		local avant, apres, lots = Donnees.xp(p.joueur, xp)
		if fin then
			Jeu:FireClient(p.joueur, "Recap", { resultat = fin.resultat, lignes = l, avant = avant, apres = apres, lots = lots })
		elseif #lots > 0 then
			Jeu:FireClient(p.joueur, "Niveau", lots[#lots].n)
		end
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
local signaler -- définie plus bas
local function donner(p, mains)
	local avant = M.dernier
	if Arbitrage.actif then -- une personne au sifflet : c'est elle qui verra, ou pas
		Arbitrage.recoit(p, avant)
		M.illicites = nil
	end
	if M.illicites and M.phase == "Jeu" and avant and avant ~= p and avant.eq == p.eq and M.illicites[p] then
		M.illicites = nil
		signaler(p)
		return
	end
	M.illicites = nil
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
	-- Qui est hors-jeu au départ de la balle ? (jamais sur touche, corner ou six mètres)
	M.illicites = nil
	if Arbitrage.actif then
		Arbitrage.passe(p)
	end
	if M.phase == "Jeu" or M.genre == "CoupFranc" then
		for _, q in M.joueurs do
			if q ~= p and q.eq == p.eq and q.pos and M.horsJeu(q) then
				M.illicites = M.illicites or {}
				M.illicites[q] = true
			end
		end
	end
	if genre == "Tir" then
		M.frappeur = p
	end
	if M.tireur then
		figer(M.tireur, false)
		M.tireur = nil
		for _, q in M.joueurs do
			if not q.exclu then
				figer(q, false)
			end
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
function M.tirer(p, x, y, force, courbe, style)
	local t = Actions.Tirs[style] or Actions.Tirs.Normal
	if t.recharge then -- le tir surpuissant se mérite
		if M.t < (p.puissant or 0) then
			t = Actions.Tirs.Normal
		else
			p.puissant = M.t + t.recharge
		end
	end
	if not peutJouer(p) then
		return false
	end
	local reprise = false
	if b.o ~= p then -- reprise de volée ou tête
		if b.o or M.tireur or dist(b.p, p.pos) > 5.5 or b.p.Y > Config.Controle.tete * Profil.saut(p.joueur) or M.t < (p.bloque or 0) then
			return false
		end
		if not t.libre or b.p.Y < (t.bas or 0) then
			t = if b.p.Y > 4.6 then Actions.Tirs.Tete else Actions.Tirs.Volee
		end
		reprise = true
	elseif t.libre then
		t = Actions.Tirs.Normal
	end
	local s = M.sens(p.eq)
	local cage = V(0, 0, s * L)
	local depart = b.p
	if b.mains then
		return M.degager(p)
	end
	local d = dist(depart, cage)
	if d > (if t == Actions.Tirs.Normal then 170 else 260) or (depart.Z - cage.Z) * s > -1 then
		return M.degager(p, nil, t.geste) -- trop loin pour viser : la balle part quand même devant
	end
	local talent = Config.talent(p.joueur, "Tir")
	local gene = IA.gene(p.eq, p.pos)
	local sigma = (0.5 + d * 0.019 + (if gene < 6 then 1.1 else 0) + math.max(0, force - 0.85) * 9) * (1 - talent) * (if p.joueur then 0.8 else 1.45) * t.sigma
	force = t.force or force
	y = t.y or y
	if t.courbe then -- enroulé et trivela : l'effet dépend du côté visé
		courbe = t.courbe * (if x >= 0 then 1 else -1)
	end
	local cible = V(x * (CAGE.demi - 1.4) + hasard(sigma), math.max(Balle.R + 0.2, y * (CAGE.hauteur - 1.6) + 1 + hasard(sigma * 0.55) + math.max(0, force - 0.88) * d * 0.09), cage.Z)
	local vitesse = (Config.Tir.mini + (Config.Tir.maxi - Config.Tir.mini) * force) * (1 + talent * 0.4) * t.v
	local spin = math.clamp(courbe, -1, 1) * 0.5 * s
	if t.lob and not reprise and d > 9 then
		spin = 0
		lancer(p, Balle.lober(depart, V(cible.X, CAGE.hauteur * 0.45, cage.Z), 0.75 + d * 0.0125), 0, "Tir")
	else
		lancer(p, Balle.viser(depart, cible, vitesse, spin), spin, "Tir")
	end
	p.bilan.Tirs = (p.bilan.Tirs or 0) + 1
	geste(p, t.geste)
	if t.geste == "Ciseau" then
		p.sol = M.t + 1
	end
	return true
end
-- Dégagement ou ballon en profondeur, droit devant
function M.degager(p, dir, g)
	if not peutJouer(p) or b.o ~= p then
		return false
	end
	local u = dir or (if p.joueur then regard(p) else V(hasard(0.5), 0, M.sens(p.eq)).Unit)
	local n = if p.poste == 1 then 125 else 85
	local c = p.pos + u * n
	lancer(p, Balle.lober(b.p, V(math.clamp(c.X, -W + 6, W - 6), 1, math.clamp(c.Z, -L + 6, L - 6)), 2.3), 0, "Passe")
	geste(p, g or "Tir")
	return true
end
function M.passer(p, q, haut, dir, style)
	local t = Actions.Passes[style] or Actions.Passes[if haut then "Centre" else "Sol"]
	if not peutJouer(p) or b.o ~= p then
		return false
	end
	local depart = b.p
	local c, d
	if q then
		d = dist(q.pos, depart)
		c = q.pos + q.vit * (if haut then 0.9 + d * 0.012 else d / (30 + d * 0.42)) * 0.85 + (if q.poste >= 7 and M.sens(p.eq) * (q.pos.Z - p.pos.Z) > 12 then V(0, 0, M.sens(p.eq) * 9) else Vector3.zero)
	else
		c = p.pos + (dir or regard(p)) * 50
	end
	if t.devant then
		c += V(0, 0, M.sens(p.eq) * t.devant)
	end
	c = V(math.clamp(c.X, -W + 3, W - 3), Balle.R, math.clamp(c.Z, -L + 3, L - 3))
	d = math.max(6, dist(c, depart))
	local sigma = d * 0.032 * (1 - Config.talent(p.joueur, "Passe")) * (if p.joueur then 0.7 else 1) * (t.sigma or 1)
	c += V(hasard(sigma), 0, hasard(sigma))
	if haut then
		lancer(p, Balle.lober(depart, c, 0.9 + d * 0.012), 0, "Passe")
	else
		lancer(p, ((c - depart) * plat).Unit * math.min(96, (33 + d * 0.52) * (t.v or 1)), 0, "Passe")
	end
	M.cible = q
	geste(p, if b.haut then "Touche" else t.geste)
	if t.retour and q then
		M.unedeux = { p = p, q = q, fin = M.t + 3.5 }
		p.appel = M.t + 3
	end
	return true
end
local function pousser(p, dir, vitesse, duree)
	p.elan, p.elanV, p.elanFin = dir, vitesse, M.t + duree
end
-- `k` : nom du geste pour une vraie personne, son numéro pour un robot
function M.crocheter(p, dir, k)
	if b.o ~= p or b.mains or M.phase ~= "Jeu" or M.t < (p.crochet or 0) or M.t < (p.sol or 0) then
		return
	end
	local g = if p.joueur then Dribbles.parId[k] else Dribbles.Liste[k]
	if not g or (p.joueur and g.prix > 0 and not Donnees.possede(p.joueur, g.id)) then
		return
	end
	p.crochet, p.abri = M.t + g.recharge - (if p.joueur then 0.1 else -0.6), M.t + g.abri
	pousser(p, dir, g.v * (if p.joueur then 1 else 0.85), g.duree)
	geste(p, g.id, dir)
	-- Les défenseurs proches peuvent mordre à la feinte
	local eus = 0
	for _, q in M.joueurs do
		if q.pos and q.eq ~= p.eq and q.poste ~= 1 and M.t > (q.sol or 0) and dist(q.pos, p.pos) < g.portee and regard(p):Dot(((q.pos - p.pos) * plat + V(0.01, 0, 0)).Unit) > -0.3 then
			if math.random() < g.piege * (if p.joueur then 1 else 0.45) + Config.talent(p.joueur, "Dribble") * 0.3 then
				eus += 1
				q.tacle = math.max(q.tacle or 0, M.t + 0.9)
				if not q.joueur then
					q.sol = M.t + 0.55 + math.random() * 0.35
					geste(q, "Trompe", dir)
				end
			end
		end
	end
	if eus > 0 and p.joueur then
		gagner(p, "Dribble")
		dire("Dribble", { n = p.id, nom = g.nom, eus = eus })
	end
end
function M.plonger(p, sensX, haut)
	if M.t < (p.plonge or 0) or p.poste ~= 1 or b.o == p or M.t < (p.sol or 0) then
		return
	end
	p.plonge, p.vole = M.t + Config.Plongeon.recharge, M.t + Config.Plongeon.duree
	local dir = V(sensX, 0, 0)
	pousser(p, dir, Config.Plongeon.vitesse * Profil.saut(p.joueur), 0.34)
	p.sol = nil
	p.apres = M.t + Config.Plongeon.duree
	geste(p, "Plongeon", V(sensX, if haut then 1 else 0, 0))
end
local remise, faute -- définies plus bas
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
	local chance = (if p.joueur then Config.Tacle.reussite else 0.32) + Config.talent(p.joueur, "Defense") - Config.talent(o.joueur, "Dribble") + (if p.contenir and M.t < p.contenir then Actions.Defenses.Contenir.chance else 0) + (if face > 0.2 then 0.12 elseif face < -0.4 then -0.3 else 0)
	if M.t > (o.abri or 0) and math.random() < chance then
		o.bloque = M.t + 0.8
		donner(p)
		dire("Tacle", { n = p.id, o = o.id, ok = true })
	else
		p.sol = M.t + 0.35
		if face < -0.4 and M.t > (o.abri or 0) and math.random() < 0.22 then -- accroché par derrière
			o.sol = M.t + 0.9
			geste(o, "Chute", regard(p))
			faute(p, o, false)
		end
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
-- Charge à l'épaule : la balle saute, sans faute si on arrive de côté
function M.epauler(p)
	local a = Actions.Defenses.Epaule
	if M.phase ~= "Jeu" or M.t < (p.tacle or 0) or M.t < (p.sol or 0) or b.o == p then
		return
	end
	p.tacle = M.t + a.recharge
	geste(p, "Epaule")
	local o = b.o
	if not o or o.eq == p.eq or b.mains or dist(o.pos, p.pos) > a.rayon then
		return
	end
	local face = regard(o):Dot(((p.pos - o.pos) * plat + V(0.01, 0, 0)).Unit)
	if M.t > (o.abri or 0) and math.random() < a.chance + Config.talent(p.joueur, "Defense") - Config.talent(o.joueur, "Dribble") then
		local u = ((o.pos - p.pos) * plat + V(0.01, 0, 0)).Unit
		o.bloque, o.sol = M.t + 0.9, M.t + 0.45
		lancer(p, u * 20 + V(hasard(6), 3, hasard(6)), 0, "Contre")
		geste(o, "Trompe", u)
		if face < -0.55 and math.random() < 0.5 then
			faute(p, o, false)
		end
	else
		p.sol = M.t + 0.3
	end
end
-- Tendre la jambe, contrer, boxer, sortir : pendant un instant on couvre plus de terrain
function M.etendre(p, nom)
	local a = Actions.Defenses[nom]
	if M.phase ~= "Jeu" or M.t < (p.etend or 0) or M.t < (p.sol or 0) or b.o == p then
		return
	end
	p.etend = M.t + a.recharge
	p.large = { fin = M.t + a.duree, r = a.rayon, h = if nom == "Boxer" then 11 else 6 }
	p.boxe = if nom == "Boxer" or nom == "Parade" then M.t + a.duree else nil
	geste(p, if nom == "Sortie" then "Interception" else nom)
end
-- Loin devant, sans contrôler
function M.liberer(p)
	if b.o == p then
		return M.degager(p)
	end
	if M.phase ~= "Jeu" or b.o or M.t < (p.sol or 0) or dist(b.p, p.pos) > 5.8 or b.p.Y > Config.Controle.tete * Profil.saut(p.joueur) then
		return
	end
	local c = p.pos + V(hasard(14), 0, M.sens(p.eq) * 80)
	lancer(p, Balle.lober(b.p, V(math.clamp(c.X, -W + 6, W - 6), 1, math.clamp(c.Z, -L + 6, L - 6)), 2.1), 0, "Contre")
	geste(p, if b.p.Y > 4.6 then "Tete" else "Tir")
end
------------------------------------------------ l'arbitre
local arbitre = { but = V(12, 0, 0), occupe = 0 }
local function direArbitre(g, quoi, vers)
	arbitre.occupe = M.t + (quoi or 1.6)
	arbitre.vers = vers
	dire("Arbitre", { g = g })
end
-- Sur le banc, le temps d'une exclusion
local function banc(p)
	placer(p, V(-W - 9, 0, (if p.eq == 1 then 1 else -1) * (26 + p.poste * 2.5)), V(0, 0, 0))
	figer(p, true)
	p.pos = nil
end
local function sanctionner(p, dur)
	local r, c = math.random(), nil
	if r < Config.Arbitre.rouge * (if dur then 2 else 0.4) then
		c = "Rouge"
	elseif r < Config.Arbitre.jaune * (if dur then 1.4 else 0.7) or (p.fautes or 0) >= 3 then
		p.jaunes = (p.jaunes or 0) + 1
		c = if p.jaunes >= 2 then "Rouge" else "Jaune"
	end
	if c == "Rouge" and p.poste == 1 then
		c = "Jaune" -- jamais de but vide
	end
	return c
end
local function montrerCarton(p, c, definitif)
	local deux = c == "Rouge" and (p.jaunes or 0) >= 2
	dire("Carton", { n = p.id, nom = p.nom, eq = p.eq, c = c, deux = deux, dehors = if definitif then nil else Config.Arbitre.exclusion })
	direArbitre("Carton", Config.Arbitre.carton, p.pos)
	if arbitre.m then
		if p.pos and not Arbitrage.actif then -- il est tout près du fautif
			local d = (V(0, 0, 0) - p.pos) * plat
			d = if d.Magnitude > 1 then d.Unit else V(1, 0, 0)
			arbitre.m:PivotTo(CFrame.lookAt(p.pos + d * 5.5 + V(0, arbitre.haut, 0), p.pos + V(0, arbitre.haut, 0)))
		end
		local m = arbitre.m
		Equipes.carton(m, c)
		task.delay(Config.Arbitre.carton, function()
			Equipes.carton(m, nil)
		end)
	end
	geste(p, "Proteste")
	if c == "Rouge" then
		p.exclu, p.jaunes = if definitif then math.huge else M.t + Config.Arbitre.carton + Config.Arbitre.exclusion, 0
		p.sort = M.t + Config.Arbitre.carton - 0.2
	end
end
-- Juges de touche, entraîneurs et remplaçants
local bord = { juges = {}, coachs = {}, banc = {} }
local function bougerJuges()
	for i, m in bord.juges do
		local r, h = m:FindFirstChild("HumanoidRootPart"), m:FindFirstChildOfClass("Humanoid")
		if r and h then
			-- Chacun sa moitié : à hauteur du dernier défenseur, ou de la balle
			local s = if i == 1 then 1 else -1
			local eq = if M.sens(1) == s then 1 else 2
			local z = math.max(2, b.p.Z * s, M.ligneHorsJeu(eq) * s)
			local ici = r.CFrame.Position * plat
			local d = V((W + 3.2) * s, 0, math.min(z, L) * s) - ici
			if d.Magnitude < 1.6 or M.t < (bord.leve or 0) then
				h:Move(Vector3.zero, false)
				r.CFrame = r.CFrame:Lerp(CFrame.lookAt(r.CFrame.Position, r.CFrame.Position + V(-s, 0, 0)), 0.2)
			else
				h.WalkSpeed = math.clamp(d.Magnitude * 1.4, 5, 20)
				h:Move(d.Unit, false)
			end
		end
	end
end
function signaler(p)
	bord.leve = M.t + 2.2
	dire("Juge", if M.sens(p.eq) == 1 then 1 else 2)
	dire("HorsJeu", { n = p.id, nom = p.nom, eq = p.eq })
	direArbitre("HorsJeu", 2, nil)
	remise("CoupFranc", 3 - p.eq, V(math.clamp(p.pos.X, -W + 3, W - 3), 0, p.pos.Z), 2)
end
local function siffler(p, o, lieu, surface, carton)
	local cage = V(0, 0, -M.sens(p.eq) * L)
	local point = V(0, 0, cage.Z + M.sens(p.eq) * Config.Penalty)
	dire("Faute", { n = p.id, o = o.id, nom = p.nom, penalty = surface })
	if surface and math.random() < Config.Arbitre.video then -- l'arbitre va revoir l'action
		local oui = math.random() < 0.65
		dire("Video")
		direArbitre("Video", 3, nil)
		remise(if oui then "Penalty" else "SixMetres", if oui then o.eq else p.eq, if oui then point else V(9, 0, cage.Z + M.sens(p.eq) * Config.Surface.petiteProf), 4.6, function()
			dire("Verdict", oui)
			direArbitre(if oui then "MontrePoint" else "Montre", 1.6, cage)
		end)
		return
	end
	if carton and p.pos then
		montrerCarton(p, carton)
	else
		direArbitre(if surface then "MontrePoint" else "Montre", 2, lieu)
	end
	remise(if surface then "Penalty" else "CoupFranc", o.eq, if surface then point else lieu, if carton then Config.Arbitre.carton + 0.3 else 1.9)
end
function faute(p, o, dur)
	if Arbitrage.actif then
		return Arbitrage.faute(p, o, dur)
	end
	local cage = V(0, 0, -M.sens(p.eq) * L)
	local lieu = o.pos
	local surface = math.abs(lieu.X) < Config.Surface.demi and math.abs(lieu.Z - cage.Z) < Config.Surface.profondeur
	p.fautes = (p.fautes or 0) + 1
	local carton = sanctionner(p, dur)
	-- Loi de l'avantage : un partenaire libre tout près du ballon ? On laisse jouer.
	if not surface and carton ~= "Rouge" then
		local q, d = nil, 26
		for _, x in M.joueurs do
			if x.pos and x ~= o and x.eq == o.eq and x.poste ~= 1 and M.t > (x.sol or 0) and dist(x.pos, b.p) < d and IA.gene(x.eq, x.pos) > 9 then
				q, d = x, dist(x.pos, b.p)
			end
		end
		if q then
			M.avantage = { p = p, o = o, lieu = lieu, carton = carton, fin = M.t + Config.Arbitre.avantage }
			dire("Avantage", { eq = o.eq })
			direArbitre("Avantage", 1.8, V(0, 0, M.sens(o.eq) * L))
			lancer(o, ((q.pos - b.p) * plat).Unit * math.min(54, 20 + d), 0, "Passe")
			M.cible = q
			return
		end
	end
	siffler(p, o, lieu, surface, carton)
end
-- L'équipe avantagée perd la balle trop vite : on revient à la faute. Sinon le carton attend l'arrêt de jeu.
local function suivreAvantage()
	local a = M.avantage
	if not a then
		return
	end
	if (b.o and b.o.eq ~= a.o.eq) and M.t < a.fin then
		M.avantage = nil
		siffler(a.p, a.o, a.lieu, false, a.carton)
	elseif M.t >= a.fin then
		M.avantage = nil
		if a.carton then
			M.enAttente = a
		end
	end
end
local function bougerArbitre()
	if Arbitrage.actif then
		return -- une vraie personne court
	end
	local m = arbitre.m
	local r = m and m:FindFirstChild("HumanoidRootPart")
	local h = m and m:FindFirstChildOfClass("Humanoid")
	if not r or not h then
		return
	end
	local ici = r.CFrame.Position * plat
	if M.t < arbitre.occupe or M.phase == "Presentation" then
		h:Move(Vector3.zero, false)
		local v = if arbitre.vers then (arbitre.vers - ici) * plat else Vector3.zero
		if v.Magnitude > 2 then
			r.CFrame = r.CFrame:Lerp(CFrame.lookAt(r.CFrame.Position, r.CFrame.Position + v), 0.2)
		end
		return
	end
	-- Il suit le jeu en diagonale, sans gêner l'action
	local c = b.p * plat
	local cible = V(math.clamp(c.X + (if c.X > 0 then -24 else 24), -W + 12, W - 12), 0, math.clamp(c.Z * 0.88 - math.sign(c.Z + 0.01) * 14, -L + 26, L - 26))
	local d = cible - ici
	if d.Magnitude < 5 then
		h:Move(Vector3.zero, false)
		local v = c - ici
		if v.Magnitude > 2 then
			r.CFrame = r.CFrame:Lerp(CFrame.lookAt(r.CFrame.Position, r.CFrame.Position + v), 0.15)
		end
	else
		h.WalkSpeed = math.clamp(d.Magnitude * 0.7, 7, 20)
		h:Move(d.Unit, false)
	end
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
					if g.truc == "Propre" or not g.truc and Arbitrage.actif and regard(o):Dot(g.dir) <= 0.45 then
						Arbitrage.propre(p, o)
					elseif g.truc or regard(o):Dot(g.dir) > 0.45 and math.random() < 0.62 then
						faute(p, o, true)
						return
					end
					p.bilan.Recup = (p.bilan.Recup or 0) + 1
				end
				lancer(p, g.dir * 30 + V(0, 6, 0), 0, "Tacle")
				p.bloque = g.fin
			end
		end
	end
end

------------------------------------------------ contacts avec la balle
local function arreter(p, vitesse, ecart)
	local vole = M.t < (p.vole or 0)
	local tir = b.genre == "Tir"
	local chance = 1.1 - math.max(0, vitesse - 52) * 0.0072 - math.max(0, ecart - 2) * 0.07 + Config.talent(p.joueur, "Defense") + (if p.joueur then 0.12 else 0)
	if math.random() > math.clamp(chance, 0.12, 0.97) then
		p.rate = M.numero -- battu
		return
	end
	if tir then
		gagner(p, "Arret")
		dire("Arret", { n = p.id })
	end
	if M.t >= (p.boxe or 0) and (vitesse < 66 or math.random() < 0.45) then
		donner(p, true)
	else -- repousse sur le côté
		local s = M.sens(p.eq)
		local x = if math.abs(b.p.X - p.pos.X) > 0.4 then math.sign(b.p.X - p.pos.X) else math.random(0, 1) * 2 - 1
		lancer(p, V(x * (20 + math.random() * 12), 8 + math.random() * 8, s * (7 + math.random() * 16)), 0, "Parade")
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
				if p.joueur then -- la détente du gardien : il couvre plus ou moins de but
					local s = Profil.saut(p.joueur)
					rayon, haut = rayon * (0.5 + s * 0.5), haut * s
				end
				if p.rate == M.numero then
					continue
				end
			elseif M.cible == p then
				rayon += 0.9
			end
			local tendu = p.large ~= nil and M.t < p.large.fin
			if tendu then
				rayon, haut = math.max(rayon, p.large.r), math.max(haut, p.large.h)
			end
			if d < rayon and pt.Y < haut and d < mieux then
				if not gb and not tendu then
					if vitesse > 60 and d > 2 then
						continue -- trop rapide pour la contrôler
					end
					if M.dernier and M.dernier.eq ~= p.eq and vitesse > 24 then
						if p.essai == M.numero then
							continue
						end
						p.essai = M.numero
						if math.random() > 0.36 then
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
	elseif vitesse > 60 then -- contre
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
function remise(genre, eq, pos, pause, verdict)
	local a = M.enAttente
	M.avantage, M.enAttente = nil, nil
	if a and genre ~= "Engagement" and genre ~= "Penalty" and not pause and a.p.pos then -- le carton gardé en attente
		montrerCarton(a.p, a.carton)
		pause = Config.Arbitre.carton + 0.3
	elseif not pause and (genre == "Corner" or genre == "Touche" or genre == "SixMetres") then
		direArbitre("Montre", 1.2, pos)
	end
	jeton += 1
	local mien = jeton
	phase("Arret")
	if M.tireur then
		figer(M.tireur, false)
		M.tireur = nil
	end
	b.o, b.v, b.s, M.cible, b.genre = nil, b.v * 0.3, 0, nil, nil
	diffuser("Arret")
	if verdict then
		task.delay(3, function()
			if mien == jeton then
				verdict()
				dire("Remise", { genre = genre, eq = eq, pos = pos })
			end
		end)
	else
		dire("Remise", { genre = genre, eq = eq, pos = pos })
	end
	task.spawn(function()
		if genre ~= "Engagement" then
			task.wait(pause or Config.Pauses.Remise)
			if mien ~= jeton then
				return
			end
		end
		if Arbitrage.actif then -- un carton en attente, une contestation : le ballon attend
			Arbitrage.patienter()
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
		local vise = if genre == "Touche" then V(0, 0, pos.Z + s * 14) elseif genre == "Corner" then V(0, 0, s * (L - 26)) else V(0, 0, s * L)
		local u = ((vise - pos) * plat).Unit
		if genre == "Penalty" then
			for _, q in M.joueurs do
				if q ~= tireur and q.poste ~= 1 and q.pos then
					placer(q, V((q.poste - 6) * 8, 0, s * (L - Config.Surface.profondeur - 6 - q.eq * 3)), pos)
				end
			end
			placer(M.gardien(3 - eq), V(0, 0, s * (L - 1.2)), pos)
		else
			eloigner(pos, eq, if genre == "Touche" then 10 else 29)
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
	elseif M.genre == "CoupFranc" and dist(p.pos, V(0, 0, s * L)) < 80 then
		local c = math.random(0, 1) * 2 - 1
		M.tirer(p, c * 0.8, 0.75, 0.45, c * 0.9)
	elseif M.genre == "Corner" then
		local mieux, qui = math.huge, nil
		for _, q in M.joueurs do
			if q.eq == p.eq and q ~= p and q.pos then
				local d = dist(q.pos, V(0, 0, s * (L - 26)))
				if d < mieux then
					mieux, qui = d, q
				end
			end
		end
		M.passer(p, qui, true)
	else
		local q = IA.receveur(p)
		M.passer(p, q, q ~= nil and (dist(q.pos, p.pos) > 60 or M.genre == "SixMetres" and dist(q.pos, p.pos) > 40))
	end
end
local function engagement(eq)
	for _, p in M.joueurs do
		if p.modele and not p.exclu then
			local poste = Config.Postes[p.poste]
			local s = M.sens(p.eq)
			local z = poste.z * 0.62 - 0.12
			local c = V(-poste.x * s * W, 0, (if p.poste == 1 then poste.z else math.min(-0.09, z)) * s * L)
			if poste.id == "BU" then
				c = V(0, 0, if p.eq == eq then 0 else -31 * s)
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
	M.comptes = { auteur, passeur ~= auteur and passeur or nil }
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
	M.avantage, M.enAttente = nil, nil
	if Arbitrage.actif then
		Arbitrage.but(eq)
	end
	direArbitre("Montre", 2.5, V(0, 0, 0))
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
			remise("SixMetres", defend, V(math.sign(p.X + 0.01) * 9, 0, bout * (L - Config.Surface.petiteProf)))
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
-- Personne ne se bloque, mais on ne marche pas l'un dans l'autre : chacun s'écarte de qui le touche
local PLACE = 2.7
local function ecartement(p)
	local e = Vector3.zero
	for _, q in M.joueurs do
		if q ~= p and q.pos then
			local x, z = p.pos.X - q.pos.X, p.pos.Z - q.pos.Z
			local d = math.sqrt(x * x + z * z)
			if d < PLACE then
				if d < 0.05 then
					x, z, d = (if p.poste > q.poste then 1 else -1), 0, 1
				end
				e += V(x / d, 0, z / d) * (1 - math.min(d, PLACE) / PLACE)
			end
		end
	end
	return e
end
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
		p.lance = nil
		return
	end
	local but = p.but or p.pos
	if M.phase == "Arret" and b.o and b.o.eq ~= p.eq and p.poste ~= 1 and dist(but, b.p) < 29 then
		local e = (but - b.p) * plat
		but = b.p + (if e.Magnitude > 0.5 then e.Unit else V(0, 0, -M.sens(p.eq))) * 30
	end
	local d = (but - p.pos) * plat
	local e = if p.poste ~= 1 and b.o ~= p and p.pos then ecartement(p) else Vector3.zero
	-- Comme un vrai joueur : il lance sa course, ralentit avant d'arriver, et ne repart pas pour un pas
	local vit = p.lance or Vector3.zero
	local function aller(voulu, nerf)
		vit += (voulu - vit) * math.min(1, dt * nerf)
		p.lance = vit
		local n = vit.Magnitude
		h.WalkSpeed = math.floor(n * 4 + 0.5) / 4
		h:Move(if n > 0.7 then vit / n else Vector3.zero, false)
	end
	local seuil = if p.poste == 1 then 0.7 else 1.6
	if d.Magnitude < (if p.pose then seuil * 2.2 else seuil) then
		p.pose = true
		if e.Magnitude > 0.2 then
			aller(e.Unit * 6, 6)
			return
		end
		aller(Vector3.zero, 8)
		if vit.Magnitude > 2 then
			return
		end
		local vers = (b.p - p.pos) * plat -- à l'arrêt, il regarde la balle
		if vers.Magnitude > 3 and b.o ~= p then
			r.CFrame = r.CFrame:Lerp(CFrame.lookAt(r.CFrame.Position, r.CFrame.Position + vers), math.min(1, dt * 8))
		end
		return
	end
	p.pose = false
	local v = if p.sprint then Config.Vitesse.robot else Config.Vitesse.marche * 0.86
	v = v * (M.force and M.force[p.eq] or 1) * (if b.o == p then Config.Vitesse.balle else 1)
	if p.sprint ~= true and d.Magnitude < 9 then
		v = math.min(v, 4.5 + d.Magnitude * 1.3)
	end
	local cap = d.Unit + e * 2.2
	aller((if cap.Magnitude > 0.1 then cap.Unit else d.Unit) * v, if p.poste == 1 then 9 else 5.5)
end
local dernierTick, dernierEnvoi = os.clock(), 0
RunService.Heartbeat:Connect(function()
	local t = os.clock()
	local dt = math.min(0.1, t - dernierTick)
	dernierTick, M.t = t, t
	for _, p in M.joueurs do
		local r = racine(p)
		if p.exclu then
			if p.sort and t > p.sort then
				p.sort = nil
				if b.o == p then
					b.o, b.mains, b.haut = nil, false, false
					retracer()
					diffuser("Libre")
				end
				banc(p)
			elseif t > p.exclu then
				p.exclu = nil
				placer(p, V(-W + 3, 0, (if p.eq == 1 then 1 else -1) * 20), V(0, 0, 0))
				figer(p, false)
				dire("Retour", { n = p.id, nom = p.nom })
			end
		end
		if r and (not p.exclu or p.sort) then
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
		suivreAvantage()
	elseif M.phase == "Arret" then
		executerRemise()
	end
	if Arbitrage.actif then
		Arbitrage.image(dt)
	end
	bougerArbitre()
	bougerJuges()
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
			if Arbitrage.actif then
				Arbitrage.guider(p)
			end
			bouger(p, dt)
		end
	end
	if t > dernierEnvoi + 0.6 then
		dernierEnvoi = t
		if not b.o then
			diffuser()
		end
		local total = M.duree or Config.MiTemps
		workspace:SetAttribute("Temps", math.floor(((M.periode or 1) - 1) * total + math.min(temps, if M.periode == 3 then M.finale or Config.Prolongation elseif Arbitrage.actif then total + 45 else total + 9)))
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
			Equipes.habiller(p, clubs[p.eq], tenues[p.eq])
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
	verser(p) -- ses gestes comptent, même s'il part avant la fin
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
		Equipes.habiller(p, clubs[p.eq], tenues[p.eq])
		placer(p, ici or IA.lieu(p.eq, Config.Postes[p.poste].x, Config.Postes[p.poste].z), b.p)
		if p.exclu then
			banc(p)
		else
			figer(p, p.fige == true)
		end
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
	Equipes.habiller(p, clubs[p.eq], tenues[p.eq])
	if p.exclu then -- changer de place n'efface pas un carton rouge
		banc(p)
	else
		placer(p, ici, b.p)
		figer(p, p.fige == true)
	end
end
local entrees = {}
local relancer
local function entrer(j, id)
	if type(id) ~= "number" or id ~= math.floor(id) or j:GetAttribute("Siffle") then
		return
	end
	local p = M.joueurs[id]
	if not p or (p.joueur and p.joueur ~= j) or os.clock() < (entrees[j] or 0) then
		return
	end
	if officiel and officiel.j ~= j and (p.eq == 2 or officiel.sifflet) then
		Jeu:FireClient(j, "Avis", "Match de carrière : rejoins l'autre équipe")
		return
	end
	entrees[j] = os.clock() + 1.5
	quitter(j)
	local seul = true
	for _, q in M.joueurs do
		seul = seul and q.joueur == nil
	end
	p.joueur, p.bilan, p.primes, p.verse, p.arrive = j, {}, 0, false, M.t
	j:SetAttribute("Place", id)
	afficherPlaces()
	local voulu = Clubs.parId[j:GetAttribute("Club")]
	if officiel then
		if officiel.j == j and not officiel.lance then
			officiel.lance = true
			relancer()
		end
	elseif voulu and voulu ~= clubs[p.eq] then
		if seul then
			relancer() -- personne d'autre sur le terrain : le match recommence avec son club
		else
			dire("Attente", voulu.nom)
		end
	end
	j:LoadCharacter() -- CharacterAdded termine le travail
end

------------------------------------------------ carrière
local function envoyerCarriere(j, extra)
	Jeu:FireClient(j, "Carriere", { c = Donnees.carriere(j), x = extra })
end
-- Le match est officiel : on l'inscrit, on paie, et l'écran du joueur apprend la suite
local function inscrire(j, moi)
	local c = Donnees.carriere(j)
	if not c then
		return
	end
	local r = Carriere.jouer(c, moi)
	if not r then
		return
	end
	local fin = Carriere.avancer(c) -- les jours où il ne joue pas
	if fin and fin.fin then
		r.fin = fin.fin
	end
	local gain = r.gain + (if r.fin then r.fin.prime else 0)
	if gain > 0 then
		Donnees.ajouter(j, "Pieces", gain)
	end
	envoyerCarriere(j, { r = r.r, gain = gain, trophee = r.trophee, titre = r.titre, fin = r.fin ~= nil, joue = moi ~= nil })
	return gain
end
local function rendreSifflet(j) -- le robot reprend le sifflet
	if j:GetAttribute("Siffle") then
		j:SetAttribute("Siffle", nil)
	end
	Arbitrage.fermer()
	if arbitre.robot then
		arbitre.m, arbitre.robot = arbitre.robot, nil
		arbitre.m.Parent = workspace
		Equipes.carton(arbitre.m, nil)
	end
end
local function abandonner(j)
	if officiel and officiel.j == j then
		local sifflet = officiel.sifflet
		officiel = nil
		if sifflet then
			rendreSifflet(j)
			relancer() -- plus personne pour répondre : un autre match commence
		end
	end
end
-- La personne devient l'arbitre
local function incarnerArbitre(j)
	local perso = j.Character
	if not perso or not (officiel and officiel.sifflet and officiel.j == j) then
		return
	end
	Equipes.normaliser(perso)
	if j.Character ~= perso or not (officiel and officiel.j == j) then
		return
	end
	if not arbitre.robot then
		arbitre.robot = arbitre.m
		arbitre.robot.Parent = nil
	end
	arbitre.m = perso
	Equipes.tenueArbitre(perso, { tenues[1].c1, tenues[2].c1 })
	Equipes.marquerArbitre(perso, j.DisplayName)
	local h, r = perso:FindFirstChildOfClass("Humanoid"), perso:FindFirstChild("HumanoidRootPart")
	local y = h.HipHeight + r.Size.Y / 2 + 0.05
	perso:PivotTo(CFrame.lookAt(V(14, y, 0), V(0, y, 0)))
end
local function envoyerArbitre(j, extra)
	Jeu:FireClient(j, "ArbitreCarriere", { a = Donnees.arbitre(j), x = extra })
end
local function inscrireArbitre(j, r)
	local a = Donnees.arbitre(j)
	if not a or a.fini then
		return
	end
	local res = if r then Sifflet.jouer(a, r) else Sifflet.simuler(a)
	if not res then
		return
	end
	if res.gain > 0 then
		Donnees.ajouter(j, "Pieces", res.gain)
	end
	if r then -- il a vraiment sifflé le match
		local _, _, lots = Donnees.xp(j, math.floor(Niveaux.Arbitre.base + r.note * Niveaux.Arbitre.note))
		if #lots > 0 then
			Jeu:FireClient(j, "Niveau", lots[#lots].n)
		end
	end
	envoyerArbitre(j, { note = (r or a.rapport).note, gain = res.gain, points = res.points, finale = res.finale, fin = res.fin ~= nil, joue = r ~= nil })
end
local function stadePrive()
	local ok, id = pcall(function()
		return game.PrivateServerId
	end)
	return ok and id ~= ""
end
local function seulIci(j)
	for _, q in Players:GetPlayers() do
		if q ~= j then
			return false
		end
	end
	return true
end
local function chezLui(j, genre) -- du monde ici : un stade rien que pour lui
	if not stadePrive() and not seulIci(j) then
		local ok = pcall(function()
			Donnees.sauver(j)
			local o = Instance.new("TeleportOptions")
			o.ShouldReserveServer = true
			o:SetTeleportData({ carriere = genre })
			game:GetService("TeleportService"):TeleportAsync(game.PlaceId, { j }, o)
		end)
		Jeu:FireClient(j, "Avis", if ok then "On t'ouvre ton stade..." else "Stade indisponible, réessaie")
		return false
	end
	return os.clock() >= (entrees[j] or 0)
end
local function jouerArbitre(j)
	local a = Donnees.arbitre(j)
	local m = a and Sifflet.prochain(a)
	if not m or officiel or not arbitre.m or not chezLui(j, "arbitre") then
		return
	end
	entrees[j] = os.clock() + 1.5
	quitter(j)
	officiel = { j = j, m = m, club = m.chez, sifflet = true, lance = true }
	officiel.m = { chez = m.chez, visiteur = m.visiteur, adv = m.visiteur, nom = m.nom, tour = m.tour, t = m.t, neutre = m.neutre, enjeu = m.enjeu, video = m.video }
	j:SetAttribute("Siffle", true)
	relancer()
	j:LoadCharacter()
end
local function jouerCarriere(j)
	local c = Donnees.carriere(j)
	local m = c and Carriere.prochain(c)
	if not m or m.repos or officiel and (officiel.j ~= j or officiel.sifflet) or not chezLui(j, "joueur") then
		return
	end
	officiel = { j = j, m = m, club = c.club }
	entrer(j, c.poste)
	if j:GetAttribute("Place") ~= c.poste then
		officiel = nil
	end
end
local cadenceC = {}
local ARBITRE = {
	Creer = function(j)
		if not Donnees.arbitre(j) then
			Donnees.poserArbitre(j, Sifflet.creer(math.random(1, 2 ^ 30), Config.Noms))
			envoyerArbitre(j)
		end
	end,
	Jouer = jouerArbitre,
	Simuler = function(j)
		if not (officiel and officiel.j == j) then
			inscrireArbitre(j, nil)
		end
	end,
	Progresser = function(j, id)
		local a = Donnees.arbitre(j)
		if a and type(id) == "string" and Sifflet.progresser(a, id) then
			envoyerArbitre(j)
		end
	end,
	Suivante = function(j)
		local a = Donnees.arbitre(j)
		if a and Sifflet.suivante(a) then
			envoyerArbitre(j)
		end
	end,
}
local CARRIERE = {
	Voir = function(j)
		envoyerCarriere(j)
	end,
	Creer = function(j, a)
		if type(a) == "table" and type(a.club) == "string" and Clubs.parId[a.club] and not (officiel and officiel.j == j) then
			local c = Carriere.creer(a.club, math.floor(if type(a.poste) == "number" and a.poste == a.poste then a.poste else 11), math.random(1, 2 ^ 30))
			Donnees.poserCarriere(j, c)
			Carriere.avancer(c)
			envoyerCarriere(j)
		end
	end,
	Jouer = jouerCarriere,
	Simuler = function(j)
		if not (officiel and officiel.j == j) then
			inscrire(j, nil)
		end
	end,
	Poste = function(j, a)
		local c = Donnees.carriere(j)
		if c and type(a) == "number" and a == math.floor(a) and a >= 1 and a <= Config.Joueurs then
			c.poste = a
			envoyerCarriere(j)
		end
	end,
	Suivante = function(j, a)
		local c = Donnees.carriere(j)
		if c and type(a) == "string" and Carriere.suivante(c, a) then
			Carriere.avancer(c)
			envoyerCarriere(j)
		end
	end,
}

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
		local simple = a.t == nil or a.t == "Normal" or a.t == "Rasant" or a.t == "Pointu"
		if simple and b.o == p and not b.mains and M.phase == "Jeu" and r and regard(p):Dot(((V(0, 0, s * L) - p.pos) * plat).Unit) < -0.35 then
			return M.degager(p) -- dos au but : il dégage
		end
		M.tirer(p, -s * nombre(a.x, -1.15, 1.15), nombre(a.y, 0, 1.1), nombre(a.f, 0, 1), -s * nombre(a.c, -1, 1), if type(a.t) == "string" then a.t else nil)
	end,
	Passe = function(p, a)
		local dir = direction(a.d) or regard(p)
		local t = type(a.t) == "string" and Actions.Passes[a.t] or Actions.Passes.Sol
		if b.mains and p.poste == 1 and t.haut then
			return M.degager(p, dir)
		end
		if t.arriere then
			dir = -regard(p)
		end
		local q, note = nil, 0
		if b.o == p then
			q, note = IA.receveur(p, dir)
			if t.loin then -- ouverture : le plus avancé devant soi
				local mieux = 40
				for _, o in M.joueurs do
					if o.eq == p.eq and o ~= p and o.pos and not M.horsJeu(o) then
						local v = (o.pos - p.pos) * plat
						local n = v.Magnitude * math.max(0, v.Unit:Dot(dir))
						if v.Unit:Dot(dir) > 0.45 and v.Magnitude < 150 and n > mieux then
							mieux, q, note = n, o, 0
						end
					end
				end
			end
		end
		M.passer(p, if note > -500 then q else nil, t.haut == true, dir, if type(a.t) == "string" then a.t else nil)
	end,
	Tacle = function(p)
		M.tacler(p)
	end,
	Glissade = function(p, a)
		M.glisser(p, direction(a.d) or regard(p))
	end,
	Crochet = function(p, a)
		M.crocheter(p, direction(a.d) or regard(p), if type(a.k) == "string" then a.k else "")
	end,
	Defense = function(p, a)
		local n = a.n
		if n == "Epaule" then
			M.epauler(p)
		elseif n == "Interception" or n == "Contre" then
			M.etendre(p, n)
		elseif (n == "Boxer" or n == "Sortie" or n == "Parade") and p.poste == 1 then
			M.etendre(p, n)
		elseif n == "Degager" then
			M.liberer(p)
		elseif n == "Contenir" then
			p.contenir = if a.oui == true then M.t + 4 else nil
		elseif n == "Renfort" and M.t > (p.renfort or 0) then
			p.renfort = M.t + Actions.Defenses.Renfort.recharge
			M.renfort = { eq = p.eq, fin = M.t + Actions.Defenses.Renfort.duree }
			geste(p, "Appel")
		end
	end,
	Plongeon = function(p, a)
		local d = direction(a.d)
		M.plonger(p, if d and math.abs(d.X) > 0.15 then math.sign(d.X) else math.sign(b.p.X - (p.pos or b.p).X + 0.01), a.h == true)
	end,
	Appel = function(p, a)
		if M.t > (p.finAppel or 0) then
			if a.l == true and b.o and b.o.eq == p.eq and b.o ~= p and not b.o.joueur then -- « lance-moi » : la balle dans la course
				M.unedeux = { p = p, q = b.o, fin = M.t + 2 }
			end
			p.appel, p.finAppel = M.t + 1.8, M.t + 2
			geste(p, "Appel")
		end
	end,
}
local cadence, cadenceR = {}, {}
Action.OnServerEvent:Connect(function(j, quoi, a, c)
	if quoi == "Entrer" then
		entrer(j, a)
	elseif quoi == "Sortir" then
		abandonner(j)
		quitter(j)
		if j.Character then
			j.Character:Destroy()
		end
	elseif quoi == "Carriere" then
		if type(a) == "string" and CARRIERE[a] and os.clock() > (cadenceC[j] or 0) then
			cadenceC[j] = os.clock() + 0.25
			CARRIERE[a](j, c)
		end
	elseif quoi == "Arbitre" then
		if type(a) == "string" and ARBITRE[a] and os.clock() > (cadenceC[j] or 0) then
			cadenceC[j] = os.clock() + 0.25
			ARBITRE[a](j, c)
		end
	elseif quoi == "Sifflet" then
		Arbitrage.action(j, a, c)
	elseif quoi == "Camera" then
		if type(a) == "number" and a == math.floor(a) and a >= 1 and a <= 6 then
			Donnees.camera(j, a)
		end
	elseif quoi == "Reglages" then
		if os.clock() > (cadenceR[j] or 0) then
			cadenceR[j] = os.clock() + 0.4
			Donnees.reglages(j, a)
		end
	elseif quoi == "Passer" then
		if M.votes then
			M.votes[j] = true
		end
	elseif quoi == "Club" then
		if type(a) == "string" and Clubs.parId[a] then
			Donnees.club(j, a)
		end
	elseif quoi == "Profil" then
		if os.clock() > (cadenceR[j] or 0) then
			cadenceR[j] = os.clock() + 0.4
			Donnees.profil(j, a)
		end
	elseif quoi == "Stade" then
		if a == "" or type(a) == "string" and Stades.parId[a] then
			Donnees.stade(j, a)
		end
	elseif quoi == "Acheter" then
		Jeu:FireClient(j, "Achat", { rep = Donnees.acheter(j, a, c), id = c })
		local p = placeDe(j)
		if p and p.modele == j.Character and p.modele and a == "Crampons" then
			Equipes.habiller(p, clubs[p.eq], tenues[p.eq])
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
	j.CanLoadCharacterAppearance = not Corps.pret()
	j.CharacterAdded:Connect(function(perso)
		local p = placeDe(j)
		if not p then
			if j:GetAttribute("Siffle") then
				perso:WaitForChild("HumanoidRootPart")
				perso:WaitForChild("Humanoid")
				task.wait(0.1)
				incarnerArbitre(j)
			end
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
	if j.Parent ~= Players then
		return
	end
	envoyerCarriere(j)
	envoyerArbitre(j)
	local ok, d = pcall(function()
		return j:GetJoinData().TeleportData
	end)
	if ok and type(d) == "table" and (d.carriere == true or d.carriere == "joueur" or d.carriere == "arbitre") then -- arrivé pour son match
		repeat
			task.wait(0.2)
		until j:GetAttribute("InterfacePrete") or j.Parent ~= Players
		if j.Parent == Players then
			if d.carriere == "arbitre" then
				jouerArbitre(j)
			else
				jouerCarriere(j)
			end
		end
	end
end
function Donnees.nouveau(j)
	local p = placeDe(j)
	if p and p.modele == j.Character and p.modele then
		Equipes.habiller(p, clubs[p.eq], tenues[p.eq])
	end
end
Players.PlayerAdded:Connect(arriver)
Players.PlayerRemoving:Connect(function(j)
	abandonner(j)
	quitter(j)
	cadence[j], cadenceR[j], entrees[j], cadenceC[j] = nil, nil, nil, nil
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
		if Arbitrage.actif and n < 3 then
			return Arbitrage.finie(n, duree)
		end
		-- L'arbitre laisse finir l'action
		local danger = math.abs(b.p.Z) > L - 62 and temps < duree + 9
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
-- Chaque camp prend le club de sa première personne ; l'adversaire vient de la même ligue
local function choisirClubs()
	local v = {}
	for _, p in M.joueurs do
		if p.joueur and not v[p.eq] then
			v[p.eq] = Clubs.parId[p.joueur:GetAttribute("Club")]
		end
	end
	if v[1] and v[1] == v[2] then
		v[2] = nil
	end
	if officiel then
		v = { Clubs.parId[officiel.club], Clubs.parId[officiel.m.adv] }
	end
	for eq = 1, 2 do
		if not v[eq] then
			local autre = v[3 - eq]
			local l = if autre then autre.ligue.clubs else Clubs.Ligues[math.random(#Clubs.Ligues)].clubs
			repeat
				v[eq] = l[math.random(#l)]
			until v[eq] ~= autre
		end
	end
	clubs = v
	tenues = { { kit = v[1].id, c1 = v[1].c1 }, { kit = v[2].id, c1 = v[2].c1 } }
	if Clubs.ecart(v[1].c1, v[2].c1) < 0.42 then -- maillots trop proches : l'extérieur change de tenue
		local k = Clubs.contraste(Clubs.Exterieurs, { v[1].c1 })
		tenues[2] = { kit = k, c1 = Clubs.Exterieurs[k][1] }
	end
	for eq = 1, 2 do
		tenues[eq].gardien = Clubs.contraste(Clubs.Gardiens, { tenues[1].c1, tenues[2].c1 })
		workspace:SetAttribute("Kit" .. eq, tenues[eq].kit)
	end
end
-- Une pause que tout le monde peut passer
local function pause(s)
	M.votes = {}
	local fin = os.clock() + s
	while os.clock() < fin do
		local humains, pour = 0, 0
		for _, p in M.joueurs do
			if p.joueur then
				humains += 1
				pour += if M.votes[p.joueur] then 1 else 0
			end
		end
		if Arbitrage.actif then
			humains += 1
			pour += if M.votes[Arbitrage.actif.j] then 1 else 0
		end
		if humains > 0 and pour >= humains then
			break
		end
		task.wait(0.15)
	end
	M.votes = nil
end
local function match()
	local of = officiel
	if of and not of.lance then -- le joueur n'est pas encore entré
		of = nil
	end
	choisirClubs()
	M.duree, M.finale, M.force = nil, nil, nil
	if of then
		local function f(id)
			return 1 + math.clamp((Carriere.force(id) - 80) * 0.004, -0.06, 0.04)
		end
		M.duree, M.finale, M.force = if of.sifflet then Sifflet.MITEMPS else Config.Carriere.MiTemps, Config.Carriere.ButEnOr, { f(clubs[1].id), f(clubs[2].id) }
	end
	workspace:SetAttribute("Competition", if of then of.m.nom .. "|" .. of.m.tour else "")
	scores, camp = { 0, 0 }, 1
	M.periode, temps, M.dernier, M.frappeur, M.tireur = 1, 0, nil, nil, nil
	b.o, b.mains, b.haut, b.v, b.p = nil, false, false, Vector3.zero, V(0, Balle.R, 0)
	for eq = 1, 2 do
		workspace:SetAttribute("Club" .. eq, clubs[eq].id)
		workspace:SetAttribute("Score" .. eq, 0)
	end
	workspace:SetAttribute("StadeDuMatch", if of and of.m.neutre then "Nova" elseif of then Stades.prochain(of.m.chez, of.m.visiteur, workspace:GetAttribute("StadeDuMatch")) else Stades.prochain(clubs[1].id, clubs[2].id, workspace:GetAttribute("StadeDuMatch")))
	workspace:SetAttribute("Temps", 0)
	workspace:SetAttribute("Camp", camp)
	M.avantage, M.enAttente = nil, nil
	habillerTous()
	if of and of.sifflet then
		Arbitrage.ouvrir(of.j, Donnees.arbitre(of.j), of.m)
	end
	if arbitre.m then
		Equipes.tenueArbitre(arbitre.m, { tenues[1].c1, tenues[2].c1 })
		arbitre.m:PivotTo(CFrame.lookAt(V(0, arbitre.haut, 0), V(-W, arbitre.haut, 0)))
	end
	for i, m in bord.juges do
		local s = if i == 1 then 1 else -1
		Equipes.tenueArbitre(m, { tenues[1].c1, tenues[2].c1 })
		m:PivotTo(CFrame.lookAt(V((W + 3.2) * s, arbitre.haut, 20 * s), V(0, arbitre.haut, 20 * s)))
	end
	for _, x in bord.banc do
		Corps.vetir(x.m, { kit = tenues[x.eq].kit, tete = x.tete, crampon = "Origine" })
		Equipes.asseoir(x.m) -- après la tenue, qui remet le squelette debout
	end
	for _, m in bord.coachs do
		Equipes.tenueArbitre(m, { tenues[1].c1, tenues[2].c1, Color3.new(1, 0.9, 0.1) })
	end
	workspace:SetAttribute("Pluie", math.random() < 0.25) -- un match sur quatre sous la pluie
	phase("Presentation")
	diffuser("Pose")
	M.coupDEnvoi = M.t
	for _, p in M.joueurs do
		p.bilan, p.jaunes, p.offerte, p.fautes, p.exclu, p.sort = {}, 0, nil, 0, nil, nil
		p.primes, p.verse = 0, false
		if p.modele then -- les deux équipes alignées face à la tribune

			placer(p, V(0, 0, (if p.eq == 1 then -1 else 1) * (6 + (p.poste - 1) * 3.4)), V(-W - 40, 0, (if p.eq == 1 then -1 else 1) * (6 + (p.poste - 1) * 3.4)))
			figer(p, true)
		end
	end
	pause(Config.Pauses.Presentation)
	local premier = math.random(1, 2)
	periode(1, M.duree or Config.MiTemps, premier)
	phase("MiTemps")
	dire("MiTemps", { scores[1], scores[2] })
	pause(Config.Pauses.MiTemps)
	camp = -1
	workspace:SetAttribute("Camp", camp)
	periode(2, M.duree or Config.MiTemps, 3 - premier)
	if scores[1] == scores[2] and not (of and of.m.t == "L") then -- en championnat, un nul reste un nul
		dire("Prolongation", true)
		periode(3, M.finale or Config.Prolongation, premier, true)
	end
	-- Résultat
	local homme, mieux = nil, -1
	for _, p in M.joueurs do
		local n = bilanDe(p) + (if scores[p.eq] > scores[3 - p.eq] then 1 else 0)
		if n > mieux then
			homme, mieux = p, n
		end
	end
	local tableau, payes = {}, {}
	for k2, p in M.joueurs do
		local x = p.bilan
		tableau[k2] = { nom = p.nom, eq = p.eq, poste = Config.Postes[p.poste].id, b = x.But or 0, p = x.Passe or 0, a = x.Arret or 0, r = x.Recup or 0, note = math.min(10, math.floor((5.8 + bilanDe(p) * 0.55 + (if scores[p.eq] > scores[3 - p.eq] then 0.6 else 0)) * 10) / 10) }
		if p.joueur then
			local gagne, perdu = scores[p.eq] > scores[3 - p.eq], scores[p.eq] < scores[3 - p.eq]
			Donnees.ajouter(p.joueur, "Matchs", 1)
			local prime = Donnees.defi(p.joueur, "Match")
			if prime > 0 then
				p.primes = (p.primes or 0) + prime
				Jeu:FireClient(p.joueur, "Defi", prime)
			end
			Donnees.ajouter(p.joueur, "Arrets", x.Arret or 0)
			if gagne then
				Donnees.ajouter(p.joueur, "Victoires", 1)
			end
			-- Arrivé en cours de match : payé au temps passé sur le terrain
			local fin = { resultat = if gagne then "Victoire" elseif perdu then "Defaite" else "Nul", part = math.clamp((M.t - math.max(M.coupDEnvoi, p.arrive or 0)) / math.max(1, M.t - M.coupDEnvoi), 0.25, 1), note = tableau[k2].note, prime = 0 }
			gagner(p, fin.resultat, fin.part)
			payes[p] = fin
		end
	end
	if of and officiel == of and of.sifflet and Arbitrage.actif then
		local r = Arbitrage.resultat()
		r.x, r.y = scores[1], scores[2]
		inscrireArbitre(of.j, r)
	end
	local mien, primeCarriere = of and officiel == of and placeDe(of.j), 0
	if mien then
		primeCarriere = inscrire(of.j, { x = scores[mien.eq], y = scores[3 - mien.eq], b = mien.bilan.But or 0, p = mien.bilan.Passe or 0, note = tableau[mien.id].note })
	end
	for p, fin in payes do
		fin.prime = if p == mien then primeCarriere or 0 else 0
		verser(p, fin)
	end
	b.o = nil
	phase("Fin")
	dire("Fin", { scores = { scores[1], scores[2] }, homme = homme and homme.nom, n = homme and homme.id, tableau = tableau })
	if of and of.sifflet then
		pause(Config.Pauses.Rapport) -- le temps de lire son rapport
	else
		task.wait(Config.Pauses.Fin)
	end
	if of and officiel == of then -- retour au vestiaire
		officiel = nil
		if of.sifflet then
			rendreSifflet(of.j)
		end
		quitter(of.j)
		if of.j.Character then
			of.j.Character:Destroy()
		end
	end
end

require(script.Parent:WaitForChild("Stade")).construire()
require(Shared:WaitForChild("Foule")).installer() -- en cas d'échec, le premier rang reste en images
Corps.installer() -- en cas d'échec, on garde les avatars Roblox
creerPlaces()
Arbitrage.brancher({
	M = M, arbitre = arbitre, bord = bord, dire = dire, geste = geste, regard = regard, lancer = lancer, remise = remise,
	montrerCarton = montrerCarton, engagement = engagement, direArbitre = direArbitre,
	temps = function()
		return temps
	end,
	stopper = function() -- coup de sifflet : tout s'arrête, sans remise pour l'instant
		jeton += 1
		if M.tireur then
			figer(M.tireur, false)
			M.tireur = nil
		end
		phase("Arret")
		b.o, b.mains, b.haut, b.v, b.s, M.cible, b.genre = nil, false, false, b.v * 0.3, 0, nil, nil
		diffuser("Arret")
	end,
	annulerBut = function(eq)
		scores[eq] -= 1
		workspace:SetAttribute("Score" .. eq, scores[eq])
		local c = M.comptes
		M.comptes = nil
		if c and c[1] then
			perdre(c[1], "But", "Buts")
			if c[2] then
				perdre(c[2], "Passe", "Passes")
			end
		end
	end,
	approcher = function(p) -- vient parler à l'arbitre
		local r = arbitre.m and arbitre.m:FindFirstChild("HumanoidRootPart")
		if r and p.pos then
			local ici = r.CFrame.Position * plat
			local d = (p.pos - ici) * plat
			placer(p, ici + (if d.Magnitude > 0.5 then d.Unit else V(1, 0, 0)) * 6.5, ici)
		end
	end,
})
arbitre.m = Equipes.arbitre({ Clubs.Tous[1].c1, Clubs.Tous[2].c1 })
if arbitre.m then
	arbitre.m:SetAttribute("Arbitre", true) -- pas les juges de touche
	arbitre.haut = arbitre.m:FindFirstChildOfClass("Humanoid").HipHeight + arbitre.m.HumanoidRootPart.Size.Y / 2 + 0.05
end
if arbitre.m then
	for i = 1, 2 do
		local m = Equipes.arbitre({ Clubs.Tous[1].c1, Clubs.Tous[2].c1 })
		if m then
			m.Name = "Juge" .. i
			Equipes.drapeau(m, Color3.fromRGB(255, 196, 0))
			bord.juges[i] = m
		end
		local cote = CFrame.lookAt(V(-W - 15, 0, if i == 1 then -46 else 46), V(0, 0, if i == 1 then -46 else 46))
		local c = Equipes.bord(30 + i, "Entraineur" .. i)
		if c then
			c:PivotTo(cote * CFrame.new(3, arbitre.haut, -7))
			bord.coachs[i] = c
		end
		for k = -1, 1 do
			local a = Equipes.bord(33 + i * 3 + k, "Remplacant" .. i .. k + 2)
			if a then
				a:PivotTo(cote * CFrame.new(k * 5.8, arbitre.haut - 0.82, 0.75))
				table.insert(bord.banc, { m = a, eq = i, tete = (i * 3 + k) % Corps.Tetes })
			end
		end
	end
end
afficherPlaces()
for _, j in Players:GetPlayers() do
	task.spawn(arriver, j)
end
workspace:SetAttribute("Pret", true)
local fil
local function lancer()
	fil = task.spawn(function()
		while true do
			match()
		end
	end)
end
function relancer()
	task.cancel(fil)
	jeton += 1
	M.tireur = nil
	lancer()
end
lancer()
