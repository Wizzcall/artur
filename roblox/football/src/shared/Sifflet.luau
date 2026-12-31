-- La carrière d'un arbitre : ce qu'il voit, ce que valent ses décisions, sa note, ses désignations, ses grades.
-- Aucun lien avec l'écran ni le réseau. `a` est la sauvegarde ; le serveur la fait avancer, le téléphone la lit.
local Clubs = require(script.Parent:WaitForChild("Clubs"))
local Carriere = require(script.Parent:WaitForChild("Carriere"))
local S = { VERSION = 1, MATCHS = 8, MITEMPS = 150 }
-- Grades : ligues où l'on est désigné, vidéo ou non, prime par match
S.Rangs = {
	{ nom = "ARBITRE RÉGIONAL", ligues = { "FR2" }, video = false, prime = 80 },
	{ nom = "ARBITRE NATIONAL", ligues = { "FR2", "FR1" }, video = false, prime = 130 },
	{ nom = "ARBITRE ÉLITE", ligues = { "FR1" }, video = true, prime = 200 },
	{ nom = "ARBITRE INTERNATIONAL", ligues = { "FR1", "ANG", "ESP", "ITA", "ALL" }, video = true, prime = 280 },
	{ nom = "BADGE MONDIAL", ligues = { "ANG", "ESP", "ITA", "ALL", "FR1" }, video = true, prime = 380 },
}
S.Talents = {
	{ id = "Physique", nom = "PHYSIQUE", quoi = "Tu cours plus vite et plus longtemps" },
	{ id = "Vision", nom = "VISION", quoi = "Tu vois les détails de plus loin" },
	{ id = "Autorite", nom = "AUTORITÉ", quoi = "Les joueurs se calment plus vite" },
}
S.TALENTMAX = 6
S.MONTE, S.DESCEND = 7.3, 5.3 -- moyenne de la saison
S.Primes = { Monte = 800, Finale = 600, Premier = 1500 }

------------------------------------------------ le match
S.CLAIR, S.FLOU = 48, 88 -- studs : au-delà, on ne distingue plus rien
-- Ce que l'arbitre a vu, selon sa distance. Des clés, traduites à l'écran.
function S.voir(inc, distance, vision, video)
	local loin = 5 * (vision or 0)
	local net = video or distance < S.CLAIR + loin
	local flou = net or distance < S.FLOU + loin
	local l = {}
	if inc.genre == "Rien" then
		return { "Aucun contact vu" }, true
	end
	if inc.genre == "HorsJeu" then
		table.insert(l, if inc.drapeau then "Ton assistant a levé son drapeau" else "Ton assistant n'a pas bougé")
		if video or distance < S.FLOU + loin and inc.marge ~= nil and math.abs(inc.marge) > 5 then
			table.insert(l, if inc.vrai then "Il était derrière le dernier défenseur au départ de la passe" else "Il était couvert au départ de la passe")
		else
			table.insert(l, "C'était serré : impossible d'en être sûr")
		end
		return l, video == true
	end
	if inc.genre == "Main" then
		table.insert(l, if flou then "Le ballon touche le bras" else "Trop loin pour en être sûr")
		if flou then
			table.insert(l, if not net then "Position du bras : mal vue" elseif inc.vrai then "Bras écarté du corps" else "Bras collé au corps")
		end
		return l, net
	end
	if not flou then
		return { "Trop loin : tu as seulement vu la chute" }, false
	end
	if net then
		table.insert(l, if inc.genre == "Simulation" then "Aucun contact : il se laisse tomber" elseif inc.genre == "Propre" then "Le ballon est joué en premier" else "La jambe est touchée, pas le ballon")
		if inc.genre == "Faute" then
			table.insert(l, if inc.grav == 2 then "Geste violent, l'adversaire est en danger" elseif inc.grav == 1 then "Tacle imprudent, en retard" else "Contact léger, sans méchanceté")
			if inc.occasion then
				table.insert(l, "Il partait seul au but")
			end
		end
	else
		table.insert(l, if inc.genre == "Simulation" then "Contact ? Tu n'es pas sûr" else "Il y a eu un contact")
		table.insert(l, "Ballon touché ? Mal vu d'ici")
	end
	return l, net
end
-- Valeur d'une décision, de 0 à 1, et la bonne réponse. `choix` = { acte, carton } ; carton : 0, 1 jaune, 2 rouge
-- actes : Laisser, Avantage, AvantagePerdu, CoupFranc, Penalty, Simulation, HorsJeu, Balle (balle à terre)
function S.attendu(inc)
	if inc.genre == "Faute" or inc.genre == "Main" and inc.vrai then
		return if inc.surface then "Penalty" else "CoupFranc", inc.grav
	elseif inc.genre == "Simulation" then
		return "Simulation", 1
	elseif inc.genre == "HorsJeu" and inc.vrai then
		return "HorsJeu", 0
	end
	return "Laisser", 0
end
function S.juger(inc, choix)
	local acte, carton = S.attendu(inc)
	local n
	if inc.genre == "Rien" then
		return 0
	end
	if acte == "Laisser" then
		n = if choix.acte == "Laisser" or choix.acte == "Avantage" then 1 elseif choix.acte == "Balle" then 0.3 else 0
		return if choix.carton > 0 then n * 0.3 else n
	end
	if choix.acte == acte then
		n = 1
	elseif choix.acte == "Avantage" and (acte == "CoupFranc" or acte == "Penalty") then
		n = if acte == "Penalty" then 0.5 else 1
	elseif choix.acte == "AvantagePerdu" and (acte == "CoupFranc" or acte == "Penalty") then
		n = if acte == "Penalty" then 0.2 else 0.55
	elseif acte == "Simulation" then
		return if choix.acte == "Laisser" then 0.5 elseif choix.acte == "Balle" then 0.4 else 0
	elseif acte == "HorsJeu" then
		return 0
	elseif choix.acte == "CoupFranc" and acte == "Penalty" or choix.acte == "Penalty" and acte == "CoupFranc" then
		n = 0.35
	elseif choix.acte == "Laisser" then
		return if inc.grav == 0 and not inc.surface then 0.3 else 0
	else
		return 0
	end
	if acte == "Simulation" or acte == "HorsJeu" then
		return n
	end
	local ecart = math.abs(choix.carton - carton)
	return n * 0.6 + (if ecart == 0 then 0.4 elseif ecart == 1 then 0.14 else 0)
end
function S.poids(inc)
	if inc.genre == "Rien" then
		return 1
	elseif inc.genre == "HorsJeu" then
		return if inc.but then 3 else 1.3
	end
	local acte, carton = S.attendu(inc)
	return if acte == "Penalty" or carton == 2 or inc.but then 3 elseif acte == "Laisser" then (if inc.surface then 1.6 else 0.8) else 1.2 + carton * 0.4
end
-- Une contestation : la bonne réaction dépend des mots
S.Mots = {
	{ "Il n'y a rien, arbitre !", 0 }, { "Regardez-le mieux la prochaine fois !", 0 }, { "C'est toujours pour eux !", 0 }, { "Il l'a déjà fait trois fois !", 0 },
	{ "T'as vraiment rien vu !", 1 }, { "Il applaudit pour se moquer de toi", 1 }, { "Il jette le ballon au loin", 1 }, { "T'es aveugle ou quoi ?", 1 },
	{ "Il t'insulte devant tout le monde", 2 }, { "Il te bouscule avec le torse", 2 },
}
function S.jugerMot(grav, carton)
	local e = math.abs(grav - carton)
	return if e == 0 then 1 elseif e == 1 then 0.4 else 0
end
-- Temps additionnel, en minutes de jeu
S.Arrets = { { "buts", "Buts", 0.5 }, { "cartons", "Cartons", 0.5 }, { "blesses", "Blessés", 1 }, { "videos", "Vidéos", 1 } }
function S.additionnel(arrets)
	local n = 1
	for _, x in S.Arrets do
		n += (arrets[x[1]] or 0) * x[3]
	end
	return math.clamp(math.floor(n + 0.5), 1, 8)
end
function S.noteTemps(donne, juste)
	local e = math.abs(donne - juste)
	return if e == 0 then 1 elseif e == 1 then 0.8 elseif e == 2 then 0.4 else 0
end
-- Distance au ballon : assez près pour voir, assez loin pour ne pas gêner
function S.placement(d)
	return if d < 10 then 0.3 elseif d <= 58 then 1 elseif d < 100 then 1 - (d - 58) / 42 else 0
end
-- `b` = { points, poids, place (0 à 1), tension (moyenne, 0 à 100), temps (0 à 1) }
function S.noter(b)
	local exact = if b.poids > 0 then b.points / b.poids else 0.7
	local n = 10 * (exact * 0.62 + b.place * 0.17 + (1 - b.tension / 100) * 0.11 + b.temps * 0.1)
	return math.floor(math.clamp(n, 1, 10) * 10 + 0.5) / 10, exact
end

------------------------------------------------ la carrière
local function de(a)
	a.g = a.g * 48271 % 2147483647
	return a.g / 2147483647
end
local PRENOMS = { "A.", "B.", "C.", "D.", "E.", "F.", "G.", "H.", "J.", "K.", "L.", "M.", "N.", "P.", "R.", "S.", "T.", "V." }
local function saison(a)
	a.pas, a.fini, a.bilan, a.finale = 1, false, nil, nil
	a.sm, a.sn, a.hist, a.affiche = 0, 0, {}, nil
	a.autres = {}
	local pris = {}
	while #a.autres < 11 do
		local nom = PRENOMS[1 + math.floor(de(a) * #PRENOMS)] .. " " .. a.noms[1 + math.floor(de(a) * #a.noms)]
		if not pris[nom] then
			pris[nom] = true
			table.insert(a.autres, { nom, math.floor((5.9 + de(a) * 1.5 + a.rang * 0.12) * 100) / 100, 0 }) -- nom, niveau, somme des notes
		end
	end
end
function S.creer(graine, noms)
	local a = { v = S.VERSION, g = math.max(1, math.floor(graine) % 2147483646), n = 1, rang = 1, m = 0, tn = 0, tj = 0, tr = 0, tp = 0, finales = 0, pts = 1, t = { Physique = 0, Vision = 0, Autorite = 0 }, noms = table.clone(noms), palmares = {} }
	saison(a)
	S.prochain(a)
	return a
end
function S.moyenne(a)
	return if a.sm > 0 then a.sn / a.sm else 0
end
-- Moi et les onze autres, à la moyenne
function S.classement(a)
	local j, l = a.sm, {}
	for _, x in a.autres do
		table.insert(l, { nom = x[1], n = if j > 0 then x[3] / j else 0 })
	end
	table.insert(l, { moi = true, n = S.moyenne(a) })
	table.sort(l, function(x, y)
		return x.n > y.n or x.n == y.n and (x.moi == true and y.moi ~= true or x.moi ~= true and y.moi ~= true and x.nom < y.nom)
	end)
	return l
end
function S.place(a)
	for i, x in S.classement(a) do
		if x.moi then
			return i
		end
	end
	return 12
end
-- La désignation : plus tes notes récentes sont bonnes, plus l'affiche est grande

function S.prochain(a)
	if a.fini then
		return nil
	end
	if a.affiche then
		return a.affiche
	end
	local r = S.Rangs[a.rang]
	local m
	if a.pas > S.MATCHS then
		local monde = a.finale == "E"
		local l = {}
		for _, x in Clubs.Ligues do
			for i, k in x.clubs do
				if i <= 3 and (monde and x.id ~= "FR2" and x.id ~= "MON" or not monde and x.id == "FR1") then
					table.insert(l, k.id)
				end
			end
		end
		local i = 1 + math.floor(de(a) * #l)
		local k = (i - 1 + 1 + math.floor(de(a) * (#l - 1))) % #l + 1
		m = { chez = l[i], visiteur = l[k], nom = if monde then "COUPE DES CHAMPIONS" else "COUPE NATIONALE", tour = "FINALE", t = a.finale, neutre = true, enjeu = 5 }
	else
		local coupe = a.pas % 4 == 0
		local forme = if #a.hist == 0 then 6.5 else 0
		for i = math.max(1, #a.hist - 2), #a.hist do
			forme += a.hist[i][3] / math.min(3, #a.hist)
		end
		local id = r.ligues[1 + math.floor(de(a) * #r.ligues)]
		local clubs
		for _, x in Clubs.Ligues do
			if x.id == id then
				clubs = x.clubs
			end
		end
		-- Haut du tableau si la forme est là
		local haut = math.clamp((forme - 5.5) / 3, 0, 1)
		local debut = math.floor((1 - haut) * (#clubs - 7) * (0.5 + de(a) * 0.5))
		local i = 1 + debut + math.floor(de(a) * 7)
		local k = i
		while k == i do
			k = 1 + debut + math.floor(de(a) * 7)
		end
		m = { chez = clubs[i].id, visiteur = clubs[k].id, nom = if coupe then "COUPE NATIONALE" else "CHAMPIONNAT", tour = if coupe then Carriere.Tours[math.min(3, a.pas // 4 + 1)] else "", j = a.pas, t = if coupe then "C" else "L", enjeu = math.clamp(1 + math.floor((Carriere.force(clubs[i].id) + Carriere.force(clubs[k].id) - 140) / 11) + (if coupe then 1 else 0), 1, 5) }
	end
	m.video = r.video or a.pas > S.MATCHS
	m.prime = r.prime + (m.enjeu - 1) * 20 + (if a.pas > S.MATCHS then S.Primes.Finale else 0)
	a.affiche = m
	return m
end
-- Inscrit un match : r = { note, x, y (score), j, r, p (jaunes, rouges, penalties), l (décisions) }. Rend la prime et la suite.
function S.jouer(a, r)
	local m = S.prochain(a)
	if not m then
		return nil
	end
	a.m += 1
	a.tn += r.note
	a.tj += r.j
	a.tr += r.r
	a.tp += r.p
	a.sm += 1
	a.sn += r.note
	for _, x in a.autres do
		x[3] += math.clamp(x[2] + (de(a) - 0.5) * 2.4, 3, 9.8)
	end
	table.insert(a.hist, { m.chez, m.visiteur, r.note, r.x, r.y, r.j, r.r, r.p, m.t })
	a.rapport = { chez = m.chez, visiteur = m.visiteur, note = r.note, x = r.x, y = r.y, d = r.detail, l = r.l }
	local gagne = if r.note >= 8.5 then 2 elseif r.note >= 7 then 1 else 0
	a.pts += gagne
	local gain = math.floor(m.prime * (0.5 + r.note / 10))
	if m.t ~= "L" and m.tour == "FINALE" then
		a.finales += 1
	end
	local grande = a.pas > S.MATCHS
	a.pas += 1
	a.affiche = nil
	local finale, fin = nil, nil
	if a.pas == S.MATCHS + 1 and S.place(a) <= 3 then -- les trois meilleurs sifflent une finale
		a.finale = if a.rang >= 4 and S.place(a) == 1 then "E" else "C"
		finale = a.finale
	elseif a.pas > S.MATCHS then
		local moy, place = S.moyenne(a), S.place(a)
		local monte = moy >= S.MONTE and a.rang < #S.Rangs
		local descend = moy < S.DESCEND and a.rang > 1
		fin = { n = a.n, rang = a.rang, moy = math.floor(moy * 100) / 100, place = place, monte = monte, descend = descend, finale = grande and a.finale or nil, prime = (if monte then S.Primes.Monte else 0) + (if place == 1 then S.Primes.Premier else 0) }
		gain += fin.prime
		a.fini, a.bilan = true, fin
		table.insert(a.palmares, fin)
		if #a.palmares > 20 then
			table.remove(a.palmares, 1)
		end
	end
	S.prochain(a)
	return { gain = gain, points = gagne, finale = finale, fin = fin }
end
function S.suivante(a)
	if not a.fini then
		return false
	end
	a.rang = math.clamp(a.rang + (if a.bilan.monte then 1 elseif a.bilan.descend then -1 else 0), 1, #S.Rangs)
	a.n += 1
	saison(a)
	S.prochain(a)
	return true
end
function S.progresser(a, id)
	if a.pts > 0 and a.t[id] and a.t[id] < S.TALENTMAX then
		a.pts -= 1
		a.t[id] += 1
		return true
	end
	return false
end
-- Un match sans le jouer : une note autour de son niveau
function S.simuler(a)
	local m = S.prochain(a)
	if not m then
		return nil
	end
	local t = a.t.Physique + a.t.Vision + a.t.Autorite
	local x, y = Carriere.simuler(a, m.chez, m.visiteur, m.neutre)
	if x == y and m.t ~= "L" then
		x += 1
	end
	return S.jouer(a, { note = math.floor(math.clamp(5.6 + t * 0.11 + (de(a) - 0.5) * 2.2, 3, 9) * 10) / 10, x = x, y = y, j = math.floor(de(a) * 5), r = if de(a) < 0.12 then 1 else 0, p = if de(a) < 0.25 then 1 else 0 })
end
return S
