-- Des carrières entières, sans terrain : calendrier, coupes, saisons, sauvegarde. lune run tests/carriere
local fs, luau, serde, process = require("@lune/fs"), require("@lune/luau"), require("@lune/serde"), require("@lune/process")
local rb = require("@lune/roblox") :: any
local function charger(f, env) env.Color3 = rb.Color3 return luau.load(luau.compile(fs.readFile(f)), { environment = env })() end
local Clubs = charger("src/shared/Clubs.luau", {})
local function w() return { WaitForChild = function(s) return s end } end
local C = charger("src/shared/Carriere.luau", { script = { Parent = w() }, require = function() return Clubs end })
local echecs = 0
local function v(nom, ok) print((if ok then "  ok     " else "  ÉCHEC  ") .. nom) if not ok then echecs += 1 end end
local vus = { titre = 0, montee = 0, descente = 0, champions = 0, offre = 0 }
local pb = {}
local function mal(m) pb[m] = (pb[m] or 0) + 1 end
local maxi, matchs = 0, {}
for i, x in Clubs.Tous do
	local c = C.creer(x.id, i % 11 + 1, i * 7919)
	for s = 1, 6 do
		local n = #c.clubs
		-- calendrier : tout le monde contre tout le monde, une seule fois
		local paires, dom = {}, 0
		for j = 1, C.journees(c) do
			local pris = {}
			for _, a in C.affiches(c, j) do
				local k = if a[1] < a[2] then a[1] .. a[2] else a[2] .. a[1]
				if paires[k] or pris[a[1]] or pris[a[2]] then mal("affiche en double") end
				paires[k], pris[a[1]], pris[a[2]] = true, true, true
				if a[1] == c.club then dom += 1 end
			end
		end
		local np = 0 for _ in paires do np += 1 end
		if np ~= n * (n - 1) / 2 then mal("calendrier incomplet") end
		if math.abs(dom - (n - 1) / 2) > 2.5 then mal("domicile déséquilibré " .. dom .. "/" .. n) end
		for _, k in { c.coupe, c.europe } do
			local u = {} for _, id in k.l do if u[id] then mal("club deux fois en coupe") end u[id] = true end
			if #k.l ~= 16 or not u[c.club] then mal("coupe mal formée " .. k.nom .. " " .. #k.l) end
		end
		if c.europe.nom == "COUPE DES CHAMPIONS" then vus.champions += 1 end
		local tours = 0
		C.avancer(c)
		while not c.fini and tours < 60 do
			tours += 1
			local m = C.prochain(c)
			if m.adv == c.club or not Clubs.parId[m.adv] then mal("adversaire absurde") end
			if tours % 3 == 0 then C.jouer(c, nil) else C.jouer(c, { x = if i % 3 == 0 then 3 elseif i % 3 == 1 then 0 else tours % 4, y = if i % 3 == 0 then 0 elseif i % 3 == 1 then 2 else tours % 3, b = tours % 2, p = 1, note = 7 }) end
			C.avancer(c)
			c = serde.decode("json", serde.encode("json", c)) -- la sauvegarde passe par du JSON
		end
		if not c.fini then mal("saison sans fin") end
		table.insert(matchs, tours)
		maxi = math.max(maxi, #serde.encode("json", c))
		local j, pts = 0, 0
		for _, l in C.classement(c) do j += l.j pts += l.d if l.j ~= n - 1 then mal("journées manquantes") end end
		if pts ~= 0 then mal("différence de buts non nulle") end
		if #c.coupe.l ~= 1 or #c.europe.l ~= 1 then mal("coupe sans vainqueur") end
		if #c.bilan.titres > 0 then vus.titre += 1 end
		if c.bilan.monte then vus.montee += 1 end if c.bilan.descend then vus.descente += 1 end
		if C.suivante(c, "INVENTE") then mal("club inventé accepté") end
		local avant = c.club
		local but = if s % 3 == 0 and c.offres[1] then c.offres[1] else c.club
		if not C.suivante(c, but) then mal("saison suivante refusée") end
		if c.club ~= avant then vus.offre += 1 end
		if not table.find(c.clubs, c.club) then mal("club hors de sa ligue") end
	end
end
table.sort(matchs)
for m, n in pb do print("   ", m, n) end
v("138 carrières de six saisons", next(pb) == nil)
v(string.format("saison de %d à %d matchs pour moi", matchs[1], matchs[#matchs]), matchs[1] >= 17 and matchs[#matchs] <= 27)
v("titres, montées, descentes, Champions, transferts vus : " .. vus.titre .. " " .. vus.montee .. " " .. vus.descente .. " " .. vus.champions .. " " .. vus.offre, vus.titre > 0 and vus.montee > 0 and vus.descente > 0 and vus.champions > 0 and vus.offre > 0)
v("sauvegarde légère (" .. maxi .. " octets)", maxi < 20000)
do -- le hasard respecte la force
	local c, g, bu = { g = 5 }, 0, 0
	for _ = 1, 4000 do local x, y = C.simuler(c, "FR1PAR", "FR1PSU", true) bu += x + y if x > y then g += 1 end end
	v(string.format("le grand club gagne plus souvent (%d %%), %.1f buts par match", g / 40, bu / 4000), g / 4000 > 0.6 and g / 4000 < 0.92 and bu / 4000 > 2 and bu / 4000 < 3.8)
end
print(if echecs == 0 then "TOUT EST BON" else echecs .. " ÉCHEC(S)")
process.exit(echecs)
