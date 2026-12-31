-- Des carrières d'arbitre sans terrain : décisions, notes, désignations, grades, sauvegarde. lune run tests/sifflet
local fs, luau, serde, process = require("@lune/fs"), require("@lune/luau"), require("@lune/serde"), require("@lune/process")
local rb = require("@lune/roblox") :: any
local function charger(f, env) env.Color3 = rb.Color3 return luau.load(luau.compile(fs.readFile(f)), { environment = env })() end
local Clubs = charger("src/shared/Clubs.luau", {})
local mods = { Clubs = Clubs }
local function env() return { script = { Parent = { WaitForChild = function(_, n) return n end } }, require = function(n) return mods[n] end } end
mods.Carriere = charger("src/shared/Carriere.luau", env())
local S = charger("src/shared/Sifflet.luau", env())
local echecs = 0
local function v(nom, ok) print((if ok then "  ok     " else "  ÉCHEC  ") .. nom) if not ok then echecs += 1 end end
-- La bonne décision vaut toujours 1, et aucune autre ne la bat
local ACTES, mal = { "Laisser", "Avantage", "AvantagePerdu", "CoupFranc", "Penalty", "Simulation", "HorsJeu", "Balle" }, {}
for _, g in { "Faute", "Propre", "Simulation", "HorsJeu", "Main" } do
	for _, surface in { true, false } do for grav = 0, 2 do for _, vrai in { true, false } do
		local inc = { genre = g, surface = surface, grav = grav, vrai = vrai, marge = 3 }
		if g == "Main" and not vrai or g ~= "Faute" and g ~= "Main" then inc.grav = 0 end
		local acte, carton = S.attendu(inc)
		if S.juger(inc, { acte = acte, carton = carton }) ~= 1 then table.insert(mal, g .. acte .. grav) end
		for _, x in ACTES do for c = 0, 2 do
			local n = S.juger(inc, { acte = x, carton = c })
			if n < 0 or n > 1 then table.insert(mal, "hors bornes " .. g .. x) end
			if n == 1 and x ~= acte and not (x == "Avantage" or acte == "Laisser") then table.insert(mal, "égalité " .. g .. x .. acte) end
		end end
		for _, d in { 10, 60, 100, 300 } do for _, vid in { true, false } do local l = S.voir(inc, d, 0, vid) if #l == 0 then table.insert(mal, "rien vu") end end end
	end end end
end
v("la bonne décision est toujours la mieux payée", #mal == 0) if #mal > 0 then print(table.concat(mal, " | ")) end
v("de près on voit, de loin on doute", #S.voir({ genre = "Faute", grav = 1 }, 20, 0) == 2 and select(2, S.voir({ genre = "Faute", grav = 1 }, 20, 0)) and not select(2, S.voir({ genre = "Faute", grav = 1 }, 70, 0)) and select(2, S.voir({ genre = "Faute", grav = 1 }, 70, 5)))
local parfait, nul = S.noter({ points = 10, poids = 10, place = 1, tension = 10, temps = 1 }), S.noter({ points = 0, poids = 10, place = 0, tension = 90, temps = 0 })
v("notes : parfait " .. parfait .. ", catastrophe " .. nul, parfait >= 9.5 and nul <= 2)
-- Carrières entières, bon, moyen et mauvais arbitre
local pb, atteint, maxi, finales = {}, { 0, 0, 0 }, 0, 0
local NOMS = { "Diallo", "Moretti", "Vasquez", "Okafor", "Petrov", "Kerr", "Yamada" }
for i = 1, 60 do
	local a = S.creer(i * 7919, NOMS)
	local genre = i % 3 + 1
	for s = 1, 8 do
		local tours = 0
		while not a.fini and tours < 20 do
			tours += 1
			local m = S.prochain(a)
			if not (Clubs.parId[m.chez] and Clubs.parId[m.visiteur]) or m.chez == m.visiteur or m.enjeu ~= m.enjeu or m.enjeu < 1 or m.enjeu > 5 then pb["affiche absurde"] = true end
			if tours > S.MATCHS then finales += 1 end
			local r = if i % 10 == 0 then S.simuler(a) else S.jouer(a, { note = ({ 8.4, 6.5, 4 })[genre] + (tours % 3) * 0.2, x = 1, y = 0, j = 2, r = 0, p = 0, l = {} })
			if not r or r.gain < 0 then pb["pas de prime"] = true end
			a = serde.decode("json", serde.encode("json", a))
			maxi = math.max(maxi, #serde.encode("json", a))
		end
		if not a.fini or a.sm < 8 or a.sm > 9 or #S.classement(a) ~= 12 then pb["saison fausse"] = true end
		while S.progresser(a, "Vision") do end S.progresser(a, "Rien")
		if S.progresser(a, "Vision") then pb["talent sans fin"] = true end
		if not S.suivante(a) or S.suivante(a) then pb["saison suivante"] = true end
	end
	if i % 10 ~= 0 then atteint[genre] = math.max(atteint[genre], a.rang) if genre == 1 and a.rang < 5 then pb["bon arbitre bloqué"] = true end end
end
for m in pb do print("   ", m) end
v("60 carrières de huit saisons, " .. finales .. " finales", next(pb) == nil and finales > 10)
v(string.format("grades atteints : bon %d, moyen %d, mauvais %d", atteint[1], atteint[2], atteint[3]), atteint[1] == 5 and atteint[3] == 1)
v("sauvegarde légère (" .. maxi .. " octets)", maxi < 9000)
print(if echecs == 0 then "TOUT EST BON" else echecs .. " ÉCHEC(S)")
process.exit(echecs)
