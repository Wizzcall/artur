-- La carrière d'un joueur : saisons, championnat, deux coupes, objectifs, offres. Aucun lien avec l'écran ni le réseau.
-- `c` est la sauvegarde ; le serveur la fait avancer, le téléphone ne fait que la lire.
local Clubs = require(script.Parent:WaitForChild("Clubs"))
local C = { VERSION = 1 }
C.Tours = { "8es DE FINALE", "QUART DE FINALE", "DEMI-FINALE", "FINALE" }
C.Primes = { Victoire = 100, Champion = 2500, Coupe = 1200, Europe = 2000, Objectif = 600 }
local PAYS = { FR1 = "FR2", FR2 = "FR1" } -- le seul pays à deux divisions : montées et descentes
C.QUALIFIES = 4

-- Hasard reproductible, rangé dans la sauvegarde : relancer la partie ne change pas un résultat
local function de(c)
	c.g = c.g * 48271 % 2147483647
	return c.g / 2147483647
end
local function melanger(c, l)
	for i = #l, 2, -1 do
		local k = 1 + math.floor(de(c) * i)
		l[i], l[k] = l[k], l[i]
	end
	return l
end

-- Force d'un club, de 62 à 90 : les ligues sont écrites des plus grands clubs aux plus petits
local DIVISION = { FR1 = 0, ANG = 1, ESP = 1, ITA = 0, ALL = 0, EUR = -2, MON = -3, FR2 = -9 }
function C.force(id)
	local x = Clubs.parId[id]
	if not x then
		return 70
	end
	local rang = table.find(x.ligue.clubs, x) or 10
	return math.floor(89 + (DIVISION[x.ligue.id] or -2) - (rang - 1) * 0.95 + 0.5)
end
-- Match entre robots : buts tirés selon l'écart de force et l'avantage du terrain
function C.simuler(c, a, z, neutre)
	local e = (C.force(a) - C.force(z)) / 11 + (if neutre then 0 else 0.22)
	local function buts(m)
		local n, p, seuil = 0, de(c), math.exp(-m)
		while p > seuil and n < 7 do
			n += 1
			p *= de(c)
		end
		return n
	end
	return buts(math.clamp(1.3 + e * 0.55, 0.25, 3.6)), buts(math.clamp(1.3 - e * 0.55, 0.25, 3.6))
end

-- Championnat : chacun rencontre chaque autre une fois. Rend les affiches { chez, visiteur } d'une journée.
function C.journees(c)
	return #c.clubs - (1 - #c.clubs % 2)
end
function C.affiches(c, j)
	local l = table.clone(c.clubs)
	if #l % 2 == 1 then
		table.insert(l, "")
	end
	local n, r = #l, {}
	for i = 0, n / 2 - 1 do
		local a = if i == 0 then n else (j - 1 + i) % (n - 1) + 1
		local z = (j - 1 - i) % (n - 1) + 1
		if l[a] ~= "" and l[z] ~= "" then
			local inverse = if i == 0 then j % 2 == 0 else i % 2 == 1
			table.insert(r, if inverse then { l[z], l[a] } else { l[a], l[z] })
		end
	end
	return r
end

-- L'agenda de la saison : les journées, et les tours de coupe glissés entre elles
local TYPES = { "C", "E" }
function C.agenda(c)
	local n, l = C.journees(c), {}
	for j = 1, n do
		table.insert(l, { t = "L", j = j })
		for k, t in TYPES do
			for tour = 1, 4 do
				-- les finales ferment la saison
				local apres = if tour == 4 then n else math.floor(n * (tour * 0.24 - 0.12 + (k - 1) * 0.1) + 0.5)
				if apres == j then
					table.insert(l, { t = t, j = tour })
				end
			end
		end
	end
	return l
end
local function coupeDe(c, t)
	return if t == "C" then c.coupe else c.europe
end
local function nouvelleCoupe(c, nom, clubs)
	return { nom = nom, l = melanger(c, clubs), tour = 1, s = {} } -- l : clubs encore en lice ; s : scores de chaque tour
end
local function choisir(c, bassin, n)
	local l = { c.club }
	for _, id in bassin do
		if #l < n and id ~= c.club then
			table.insert(l, id)
		end
	end
	return l
end
local function saison(c)
	c.pas, c.fini, c.offres, c.bilan = 1, false, nil, nil
	c.table, c.hist = {}, {}
	c.m, c.b, c.p, c.notes = 0, 0, 0, 0
	melanger(c, c.clubs)
	for _, id in c.clubs do
		c.table[id] = { 0, 0, 0, 0, 0 } -- gagnés, nuls, perdus, buts pour, buts contre
	end
	-- Coupe nationale : les clubs du pays ; ailleurs, ceux de la ligue
	local pays = table.clone(c.clubs)
	table.sort(pays, function(a, z)
		return C.force(a) > C.force(z) or C.force(a) == C.force(z) and a < z
	end)
	local autre = PAYS[c.ligue]
	if autre then
		pays = choisir(c, pays, 11)
		for _, x in Clubs.Ligues do
			if x.id == autre then
				for _, k in x.clubs do
					if #pays < 16 and not table.find(pays, k.id) then
						table.insert(pays, k.id)
					end
				end
			end
		end
	end
	c.coupe = nouvelleCoupe(c, "COUPE NATIONALE", choisir(c, pays, 16))
	-- Les quatre premiers de la saison passée jouent la Coupe des Champions ; les autres, la Coupe Nova
	local bassin = {}
	for rang = 1, 6 do
		for _, x in Clubs.Ligues do
			if x.id ~= "FR2" then
				local k = x.clubs[if c.qualifie then rang else rang + 6]
				if k then
					table.insert(bassin, k.id)
				end
			end
		end
	end
	c.europe = nouvelleCoupe(c, if c.qualifie then "COUPE DES CHAMPIONS" else "COUPE NOVA", choisir(c, bassin, 16))
	-- L'objectif du président dépend du rang attendu
	local plus = 0
	for _, id in c.clubs do
		plus += if C.force(id) > C.force(c.club) then 1 else 0
	end
	c.but = if plus < 3 then 1 elseif plus < 7 then 4 elseif plus < 13 then 10 else #c.clubs - 3
end
function C.creer(club, poste, graine)
	local x = Clubs.parId[club]
	if not x then
		return nil
	end
	local c = { v = C.VERSION, n = 1, g = math.max(1, graine % 2147483647), club = club, poste = math.clamp(poste, 1, 11), ligue = x.ligue.id, clubs = {}, palmares = {}, tm = 0, tb = 0, tp = 0, qualifie = false }
	for _, k in x.ligue.clubs do
		table.insert(c.clubs, k.id)
	end
	saison(c)
	return c
end

function C.points(x)
	return x[1] * 3 + x[2]
end
function C.classement(c)
	local l = {}
	for id, x in c.table do
		table.insert(l, { id = id, j = x[1] + x[2] + x[3], g = x[1], n = x[2], p = x[3], d = x[4] - x[5], bp = x[4], pts = C.points(x) })
	end
	table.sort(l, function(a, z)
		if a.pts ~= z.pts then
			return a.pts > z.pts
		elseif a.d ~= z.d then
			return a.d > z.d
		elseif a.bp ~= z.bp then
			return a.bp > z.bp
		end
		return a.id < z.id
	end)
	return l
end
function C.rang(c)
	for i, x in C.classement(c) do
		if x.id == c.club then
			return i
		end
	end
	return 0
end
-- Mon prochain match : { t, j, chez, visiteur, adv, dom, neutre, nom, tour }, ou nil si la saison est finie
function C.prochain(c)
	if c.fini then
		return nil
	end
	local e = C.agenda(c)[c.pas]
	if not e then
		return nil
	end
	if e.t == "L" then
		for _, x in C.affiches(c, e.j) do
			if x[1] == c.club or x[2] == c.club then
				return { t = "L", j = e.j, chez = x[1], visiteur = x[2], adv = if x[1] == c.club then x[2] else x[1], dom = x[1] == c.club, nom = "CHAMPIONNAT", tour = "JOURNÉE " .. e.j }
			end
		end
		return { t = "L", j = e.j, repos = true }
	end
	local k = coupeDe(c, e.t)
	local i = table.find(k.l, c.club)
	if not i then
		return { t = e.t, j = e.j, repos = true }
	end
	local a, z = k.l[i - (i - 1) % 2], k.l[i - (i - 1) % 2 + 1]
	return { t = e.t, j = e.j, chez = a, visiteur = z, adv = if a == c.club then z else a, dom = a == c.club, neutre = e.j == 4, nom = k.nom, tour = C.Tours[e.j] }
end
local function noter(c, a, z, x, y)
	local ta, tz = c.table[a], c.table[z]
	ta[4] += x
	ta[5] += y
	tz[4] += y
	tz[5] += x
	ta[if x > y then 1 elseif x == y then 2 else 3] += 1
	tz[if y > x then 1 elseif x == y then 2 else 3] += 1
end
local function cloturer(c)
	local l, rang = C.classement(c), C.rang(c)
	local b = { n = c.n, club = c.club, ligue = c.ligue, rang = rang, champion = l[1].id, m = c.m, b = c.b, p = c.p, note = if c.m > 0 then math.floor(c.notes / c.m * 10 + 0.5) / 10 else 0, titres = {}, prime = 0, objectif = rang <= c.but }
	if rang == 1 then
		table.insert(b.titres, "CHAMPIONNAT")
		b.prime += C.Primes.Champion
	end
	if c.coupe.l[1] == c.club then
		table.insert(b.titres, c.coupe.nom)
		b.prime += C.Primes.Coupe
	end
	if c.europe.l[1] == c.club then
		table.insert(b.titres, c.europe.nom)
		b.prime += C.Primes.Europe
	end
	b.prime += if b.objectif then C.Primes.Objectif else 0
	b.monte = c.ligue == "FR2" and rang <= 2
	b.descend = c.ligue == "FR1" and rang > #c.clubs - 2
	table.insert(c.palmares, { n = c.n, club = c.club, rang = rang, m = c.m, b = c.b, p = c.p, t = table.clone(b.titres) })
	if #c.palmares > 30 then
		table.remove(c.palmares, 1)
	end
	-- Trois offres : plus la saison est belle, plus les clubs sont grands
	local niveau = C.force(c.club) + (if rang <= c.but then 3 else -3) + #b.titres * 3 + math.clamp((b.note - 6.5) * 2, -4, 5)
	local tous = {}
	for _, x in Clubs.Tous do
		if x.id ~= c.club and math.abs(C.force(x.id) - niveau) <= 4 then
			table.insert(tous, x.id)
		end
	end
	melanger(c, tous)
	c.offres = { tous[1], tous[2], tous[3] }
	c.bilan, c.fini = b, true
	return b
end
-- Mon match est joué (ou simulé) : tout le monde joue le sien, puis on avance.
-- moi = { x = buts de mon club, y = buts adverses, b = mes buts, p = mes passes, note, tab = vrai si victoire aux tirs au but }
-- Rend le résultat { r = "G"|"N"|"P", gain, fin = bilan de saison }
function C.jouer(c, moi)
	local m = C.prochain(c)
	if not m then
		return nil
	end
	local e, retour = C.agenda(c)[c.pas], { gain = 0 }
	if not m.repos and not moi then -- simulé
		local x, y = C.simuler(c, m.chez, m.visiteur, m.neutre)
		moi = { x = if m.dom then x else y, y = if m.dom then y else x }
	end
	if not m.repos then
		local gagne = moi.x > moi.y or moi.x == moi.y and moi.tab == true
		if m.t ~= "L" and moi.x == moi.y and moi.tab == nil then
			gagne = de(c) < 0.5
		end
		retour.r = if gagne then "G" elseif m.t == "L" and moi.x == moi.y then "N" else "P"
		table.insert(c.hist, { c.pas, m.adv, moi.x, moi.y, retour.r, if m.dom then 1 else 0 })
		if moi.note then
			c.m += 1
			c.b += moi.b or 0
			c.p += moi.p or 0
			c.notes += moi.note
			c.tm += 1
			c.tb += moi.b or 0
			c.tp += moi.p or 0
			retour.gain += if retour.r == "G" then C.Primes.Victoire else 0
		end
	end
	if e.t == "L" then
		c.der = {}
		for _, a in C.affiches(c, e.j) do
			local x, y
			if a[1] == c.club then
				x, y = moi.x, moi.y
			elseif a[2] == c.club then
				x, y = moi.y, moi.x
			else
				x, y = C.simuler(c, a[1], a[2])
			end
			noter(c, a[1], a[2], x, y)
			table.insert(c.der, { a[1], a[2], x, y })
		end
	else
		local k = coupeDe(c, e.t)
		local suite, scores = {}, {}
		for i = 1, #k.l, 2 do
			local a, z = k.l[i], k.l[i + 1]
			local x, y, gagnant
			if a == c.club or z == c.club then
				x, y = if a == c.club then moi.x else moi.y, if a == c.club then moi.y else moi.x
				gagnant = if (retour.r == "G") == (a == c.club) then a else z
			else
				x, y = C.simuler(c, a, z, e.j == 4)
				gagnant = if x > y then a elseif y > x then z elseif de(c) < 0.5 then a else z
			end
			table.insert(suite, gagnant)
			table.insert(scores, { a, z, x, y, gagnant })
		end
		k.s[e.j], k.l, k.tour = scores, suite, e.j + 1
		if e.j == 4 and suite[1] == c.club then
			retour.trophee = k.nom
		end
	end
	c.pas += 1
	if not C.agenda(c)[c.pas] then
		retour.fin = cloturer(c)
		if retour.fin.rang == 1 then
			retour.titre = true
		end
	end
	return retour
end
-- Les jours sans match pour moi passent tout seuls
function C.avancer(c)
	local dernier
	while not c.fini do
		local m = C.prochain(c)
		if not m or not m.repos then
			break
		end
		dernier = C.jouer(c, nil)
	end
	return dernier
end
-- Saison suivante, dans son club ou dans l'un des trois qui font une offre
function C.suivante(c, club)
	if not c.fini then
		return false
	end
	local b = c.bilan
	if club ~= c.club and not table.find(c.offres or {}, club) then
		return false
	end
	c.n += 1
	if club == c.club then
		c.qualifie = b.rang <= C.QUALIFIES and c.ligue ~= "FR2"
		if b.monte or b.descend then
			c.ligue = PAYS[c.ligue]
			c.clubs = {}
			for _, x in Clubs.Ligues do
				if x.id == c.ligue then
					for _, k in x.clubs do
						table.insert(c.clubs, k.id)
					end
				end
			end
			if not table.find(c.clubs, c.club) then -- il prend la place du dernier
				c.clubs[#c.clubs] = c.club
			end
		end
	else
		local x = Clubs.parId[club]
		local rang = table.find(x.ligue.clubs, x)
		c.qualifie = rang <= C.QUALIFIES and x.ligue.id ~= "FR2"
		c.club, c.ligue, c.clubs = club, x.ligue.id, {}
		for _, k in x.ligue.clubs do
			table.insert(c.clubs, k.id)
		end
	end
	saison(c)
	return true
end
-- Meilleurs buteurs du championnat : le buteur de chaque club, et moi
function C.buteurs(c, noms)
	local l = {}
	for id, x in c.table do
		local h = 0
		for i = 1, #id do
			h = (h * 31 + string.byte(id, i)) % 9973
		end
		table.insert(l, { nom = noms[h % #noms + 1], id = id, b = math.floor(x[4] * (0.34 + h % 17 / 100)) })
	end
	table.insert(l, { moi = true, id = c.club, b = c.b })
	table.sort(l, function(a, z)
		return if a.b ~= z.b then a.b > z.b else a.id < z.id
	end)
	return l
end
return C
