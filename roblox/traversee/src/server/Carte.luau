-- Six cartes d'hiver très détaillées autour d'une piste plate, sans aucun obstacle.
-- La piste est identique partout ; chaque lieu a son sol, son horizon et sa lumière (Config.Ambiances).
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Decor = require(script.Parent:WaitForChild("Decor"))
local Chiffres = require(script.Parent:WaitForChild("Chiffres"))
local L, P, C = Config.DemiLargeur, Config.DemiLongueur, Config.ProfondeurCamp
local rgb, M, PI, V, A = Color3.fromRGB, Enum.Material, math.pi, Vector3.new, CFrame.Angles
local BLANC = rgb(255, 255, 255)
local T = Decor.Couleurs
local Carte = { Barrieres = {} }

local monde = Instance.new("Model")
monde.Name = "Piste"
local base = Decor.nouveau(monde, CFrame.new())
local piece = base.piece
local LEGER = { CanCollide = false, CastShadow = false }
local DEBOUT_X = A(0, 0, PI / 2) -- couche un cylindre selon X

------------------------------------------------ la piste, toujours la même
local socle = piece(V(2 * L + 8, 8, 2 * (P + C) + 8), CFrame.new(0, -4, 0), BLANC, M.Snow, { Name = "Sol" })
local lignes = {}
for i, s in { -1, 1 } do
	piece(V(2, 80, 2 * (P + C)), CFrame.new((L + 1) * s, 40, 0), BLANC, nil, { Name = "Limite", Transparency = 1 })
	piece(V(2 * L + 4, 80, 2), CFrame.new(0, 40, (P + C + 1) * s), BLANC, nil, { Name = "Limite", Transparency = 1 })
	table.insert(lignes, piece(V(2 * L, 0.06, 2.2), CFrame.new(0, 0.17, P * s), BLANC, nil, { Name = "Ligne", CanCollide = false, CastShadow = false })) -- la ligne à passer
	table.insert(lignes, piece(V(0.8, 0.06, 2 * (P + C)), CFrame.new((L - 0.6) * s, 0.16, 0), BLANC, nil, LEGER))
	Carte.Barrieres[i] = piece(V(2 * L, 40, 0.6), CFrame.new(0, 20, P * s), BLANC, M.SmoothPlastic, { Name = "Barriere", Transparency = 1, CanCollide = false, CastShadow = false })
end
------------------------------------------------ décor commun
local k -- les outils du lieu en construction
local SOL = -0.4
local function face(x, z, y)
	return CFrame.lookAt(V(x, y or SOL, z), V(0, y or SOL, z)) -- tourné vers la piste
end
local function bout(z, x)
	return CFrame.lookAt(V(x or 0, SOL, z), V(x or 0, SOL, 0))
end
-- Congères, clôtures, bannières d'arrivée et lanternes reliées par des guirlandes
local function abords(o)
	for _, s in { -1, 1 } do
		for i = 0, 15 do
			local h = 2 + (i * 5) % 7 * 0.45
			k.congere((L + 9.6 + i % 3) * s, SOL, -P - C + 6 + i * 18.6, 15 + i % 3 * 2, h, 25, 0)
		end
		for i = 0, 6 do
			k.congere(-60 + i * 20, SOL, (P + C + 9.5) * s, 27, 2.4 + i * 3 % 5 * 0.4, 15, 0)
		end
		for i = 0, 8 do -- drapeaux tout le long
			k.drapeau(face((L + 21) * s, -P - C + 12 + i * 33.5) * A(0, PI / 2, 0), 23, ({ rgb(142, 34, 40), rgb(34, 62, 112), rgb(206, 156, 62), rgb(38, 90, 74) })[i % 4 + 1])
		end
		for _, z in { -P, P } do
			k.banniere(face((L + 4) * s, z), 21, o.banniere or T.rouge, true)
		end
		if o.lanternes then
			for i = 0, 6 do
				local z = -P - C + 8 + i * 45.6
				k.lanterne(face((L + 4.6) * s, z), 14, i % 2 == 0)
				if i < 6 and o.guirlandes then
					k.guirlande(V((L + 4.6) * s, 13.4, z), V((L + 4.6) * s, 13.4, z + 45.6), 6, 2.2)
				end
			end
		end
		if o.cloture then
			k.cloture(V((L + 19) * s, SOL, -P - C), V((L + 19) * s, SOL, P + C), 22)
		end
	end
end
local function foret(n, d1, d2, h1, h2, cotes)
	for i = 1, n do
		local s = if i % 2 == 0 then 1 else -1
		if i % 5 == 0 and cotes ~= false then
			k.sapin(k.hasard(-120, 120), SOL, (P + C + k.hasard(d1, d2)) * (if i % 10 == 0 then 1 else -1), k.hasard(h1, h2), 4, 4)
		else
			local h = k.hasard(h1, h2)
			k.sapin((L + d1 + h * 0.3 + k.hasard(0, d2 - d1)) * s, SOL, -175 + (i * 47.3) % 350, h, 4, 4)
		end
	end
end
local function montagnes(d, t)
	for i, m in { { -1, -0.75, 1 }, { -1.1, 0.05, 1.25 }, { -0.95, 0.9, 1 }, { 1, -0.6, 1.1 }, { 1.15, 0.25, 1.3 }, { 0.9, 1, 0.95 }, { -0.35, 1.45, 1.35 }, { 0.4, 1.5, 1.1 }, { 0.1, -1.5, 1.3 }, { -0.6, -1.4, 0.9 } } do
		k.pic(m[1] * d * 1.35, SOL - t * 0.2, m[2] * d * 1.35, m[3] * t * 0.72, i * 1.3)
		k.pic(m[2] * d * 1.2 + 90, SOL - t * 0.2, m[1] * d * 1.5, m[3] * t * 0.55, i * 2.1)
	end
end
local function aurore()
	for b = 0, 1 do
		for i = 0, 21 do
			local x = -420 + i * 40
			local z = 330 + b * 90 + math.sin(i * 0.55 + b * 2) * 60
			k.piece(V(44, 90 + math.sin(i * 0.8) * 30, 1), CFrame.new(x, 210 + b * 40 + math.sin(i * 0.4) * 22, z) * A(0.12, -math.cos(i * 0.55 + b * 2) * 0.68, 0), if b == 0 then rgb(70, 230, 180) else rgb(110, 130, 240), M.Neon, { Transparency = 0.84 })
		end
	end
end
local function annee(cf, t) -- l'année taillée dans la glace, éclairée de l'intérieur
	Chiffres.ecrire(k.parent, cf, Chiffres.annee, t, rgb(176, 224, 250), M.Ice)
	Chiffres.ecrire(k.parent, cf * CFrame.new(0, 0, t * 0.1), Chiffres.annee, t, rgb(110, 190, 255), M.Neon, 0.66)
	k.piece(V(16.5 * t, t * 0.7, t * 1.7), cf * CFrame.new(0, -t * 0.35, 0), T.roche, M.Slate)
	k.masse(17.5 * t, t * 0.9, t * 2.4, cf * CFrame.new(0, 0, 0))
end
local function horloge(cf, d)
	k.cyl(1, d * 1.16, cf * A(PI / 2, 0, 0), T.sombre, M.Wood, LEGER)
	k.cyl(1.2, d, cf * A(PI / 2, 0, 0), rgb(246, 226, 180), M.Neon)
	for i = 0, 11 do
		k.piece(V(d * 0.03, d * 0.1, 0.3), cf * A(0, 0, i * PI / 6) * CFrame.new(0, d * 0.41, -0.7), T.fer, nil, LEGER)
	end
	k.piece(V(d * 0.05, d * 0.36, 0.3), cf * A(0, 0, -0.52) * CFrame.new(0, d * 0.17, -0.8), T.fer, nil, LEGER)
	k.piece(V(d * 0.06, d * 0.26, 0.3), cf * A(0, 0, -0.04) * CFrame.new(0, d * 0.12, -0.8), T.fer, nil, LEGER)
end

------------------------------------------------ les lieux
local LIEUX = {}
LIEUX.Village = {
	sol = rgb(228, 236, 247), matiere = M.Snow, terre = T.neige, ligne = rgb(176, 36, 46),
	batir = function()
		local TONS = { rgb(110, 72, 46), rgb(136, 110, 88), rgb(88, 58, 42), rgb(150, 132, 112), rgb(104, 60, 44) }
		local VOLETS = { rgb(120, 36, 38), rgb(40, 74, 62), rgb(44, 62, 98) }
		for _, s in { -1, 1 } do
			for i = 0, 5 do
				k.chalet(face((L + 40 + i % 2 * 5) * s, -124 + i * 50), 28 + i % 3 * 3, if (i + s) % 2 == 0 then 21 else 15, 24, { couleur = TONS[(i + s) % 5 + 1], volet = VOLETS[(i + s) % 3 + 1], pierre = i % 3 == 1 })
				k.sapin((L + 28) * s, SOL, -99 + i * 50, 24 + i % 3 * 5, 4, 5)
			end
			for i = 0, 3 do
				local x, z = (L + 22) * s, -138 + i * 72
				if i % 2 == 0 then
					k.tonneau(CFrame.new(x, SOL, z))
					k.tonneau(CFrame.new(x + 3.4 * s, SOL, z + 1.6))
					k.caisse(CFrame.new(x + 1 * s, SOL, z + 6) * A(0, 0.4, 0), 4)
				else
					k.buches(CFrame.new(x, SOL, z) * A(0, 0.2, 0))
				end
			end
		end
		-- L'église et sa tour, au bout de la rue
		local e = bout(P + C + 66)
		k.chalet(e * CFrame.new(0, 0, 12), 44, 26, 46, { couleur = rgb(150, 146, 146), pierre = true, volet = VOLETS[3] })
		k.piece(V(18, 62, 18), e * CFrame.new(0, 31, -14), rgb(140, 138, 142), M.Cobblestone)
		for _, y in { 4, 34, 60 } do
			k.piece(V(19.6, 2, 19.6), e * CFrame.new(0, y, -14), T.pierre, M.Slate)
		end
		horloge(e * CFrame.new(0, 48, -23.4), 13)
		k.piece(V(5, 11, 1), e * CFrame.new(0, 23, -23.2), rgb(236, 158, 76), M.Neon)
		k.pointe(5, 5, 1, e * CFrame.new(0, 28.5, -23.2), rgb(236, 158, 76), M.Neon)
		for q = 0, 3 do
			for f = 0, 1 do
				k.pointe(21 * (1 - f * 0.4), 44 * (1 - f * 0.4), 1, e * CFrame.new(0, 61 + f * 17.6, -14) * A(0, q * PI / 2, 0) * CFrame.new(0, 0, -10.4 * (1 - f * 0.42)) * A(0.235, 0, 0) * CFrame.new(0, 0, -f * 0.5), if f == 0 then T.nuit else T.neige, if f == 0 then M.Slate else M.Snow)
			end
		end
		k.piece(V(0.8, 9, 0.8), e * CFrame.new(0, 108, -14), T.dore, M.Metal)
		for _, s in { -1, 1 } do
			k.chalet(bout(P + C + 48, 52 * s), 30, 16, 24, { couleur = TONS[if s == 1 then 2 else 4], volet = VOLETS[1] })
			k.chalet(bout(-P - C - 50, 46 * s), 32, 21, 24, { couleur = TONS[if s == 1 then 1 else 3], volet = VOLETS[2] })
		end
		k.sapin(0, SOL, -P - C - 34, 58, 7, 7, true)
		foret(18, 78, 120, 30, 54)
		montagnes(480, 330)
		abords({ lanternes = true, guirlandes = true })
	end,
	mini = function()
		k.chalet(CFrame.new(-11, 0, -5) * A(0, PI + 0.3, 0), 11, 8, 9, { simple = true })
		k.chalet(CFrame.new(10, 0, -7) * A(0, PI - 0.3, 0), 11, 10, 9, { simple = true, couleur = rgb(136, 110, 88), volet = rgb(40, 74, 62) })
		k.sapin(0, 0, -11, 18, 4, 5)
		k.sapin(17, 0, 4, 9, 4, 5)
	end,
}
LIEUX.Lac = {
	sol = rgb(150, 198, 226), matiere = M.Ice, terre = T.neige, ligne = rgb(22, 46, 92),
	batir = function()
		for i = 0, 33 do -- fissures dans la glace
			local x, z, a = -54 + (i * 37) % 108, -138 + i * 8.3, i * 2.1
			for q = 0, 2 do
				local lg = 9 - q * 2
				k.piece(V(0.22, 0.04, lg), CFrame.new(x, 0.13, z) * A(0, a, 0), rgb(232, 246, 255), nil, LEGER)
				x, z, a = x - math.sin(a) * lg * 0.5, z - math.cos(a) * lg * 0.5, a + (q * 2 - 1) * 0.8
			end
		end
		for _, s in { -1, 1 } do
			for i = 0, 7 do -- blocs de banquise dressés
				local x, z, t = (L + 21 + i * 5 % 9) * s, -140 + i * 40, 9 + i * 7 % 8
				k.piece(V(t, t * 1.3, t * 0.7), CFrame.new(x, t * 0.2, z) * A(0.5, i, 0.4 * s), T.glace, M.Ice, { Transparency = 0.08 })
				k.piece(V(t * 0.7, t, t * 0.6), CFrame.new(x + t * 0.6 * s, t * 0.1, z + t * 0.7) * A(-0.4, i * 2, 0.5), T.glace:Lerp(T.neige, 0.4), M.Glacier)
				k.masse(t * 2, t * 0.5, t * 1.7, CFrame.new(x, SOL, z))
			end
			for i = 0, 2 do -- cabanes de pêcheurs
				local cf = face((L + 38) * s, -96 + i * 92)
				k.chalet(cf, 18, 12, 15, { simple = true, couleur = ({ rgb(120, 44, 40), rgb(54, 78, 96), rgb(116, 92, 66) })[i + 1], volet = rgb(220, 216, 206) })
				k.tonneau(cf * CFrame.new(12, 0, -8))
				k.caisse(cf * CFrame.new(-12, 0, -8) * A(0, 0.5, 0), 3.6)
				k.trait2(cf, V(14, 0, -5), V(9, 12, -16), 0.35, T.clair) -- canne à pêche
				k.lanterne(cf * CFrame.new(-15, 0, -10), 11, true)
			end
			-- Le navire pris dans les glaces
			local n = CFrame.new(-100 * s, 0, (P + C + 36) * s) * A(0.05, 0.9 + (if s == 1 then 0 else PI), 0.12)
			for r = 0, 5 do
				k.piece(V(14 + r * 1.5, 2.4, 52 + r * 2.4), n * CFrame.new(0, 1 + r * 2.3, 0), if r % 2 == 0 then T.bois else T.sombre, M.WoodPlanks)
				k.piece(V((14 + r * 1.5) * 0.7, 2.4, (14 + r * 1.5) * 0.7), n * CFrame.new(0, 1 + r * 2.3, -26 - r * 1.2) * A(0, PI / 4, 0), if r % 2 == 0 then T.bois else T.sombre, M.WoodPlanks)
			end
			k.piece(V(22, 1, 64), n * CFrame.new(0, 14.4, 0), T.neige, M.Snow)
			k.piece(V(18, 9, 14), n * CFrame.new(0, 18, 24), T.bois, M.WoodPlanks)
			k.masse(20, 4, 16, n * CFrame.new(0, 22.6, 24))
			for m = 0, 1 do
				k.cyl(58 - m * 10, 1.8, n * CFrame.new(0, 40 - m * 5, -14 + m * 24), T.sombre, M.Wood)
				for v = 0, 1 do
					k.piece(V(28 - v * 8, 0.8, 0.8), n * CFrame.new(0, 34 + v * 18, -14 + m * 24), T.sombre, M.Wood)
					k.masse(26 - v * 8, 3.4, 3, n * CFrame.new(0, 33 + v * 18, -14 + m * 24), rgb(206, 200, 186), M.Fabric)
					k.glacons(n * CFrame.new(0, 32 + v * 18, -14 + m * 24), 24 - v * 8, 8, 3.4)
				end
			end
			k.congere(-100 * s, SOL, (P + C + 36) * s, 66, 5, 66)
		end
		annee(bout(P + C + 40), 5)
		foret(30, 52, 100, 26, 50, false)
		montagnes(440, 300)
		aurore()
		abords({ banniere = rgb(30, 60, 112) })
	end,
	mini = function()
		k.piece(V(39, 0.2, 31), CFrame.new(0, 0.05, 0), rgb(150, 198, 226), M.Ice)
		for i, b in { { -13, -6, 12 }, { -7, -11, 8 }, { 14, -8, 10 } } do
			k.piece(V(b[3] * 0.5, b[3], b[3] * 0.5), CFrame.new(b[1], b[3] * 0.3, b[2]) * A(0.4, i, 0.4), T.glace, M.Ice)
			k.masse(b[3], 3, b[3], CFrame.new(b[1], 0, b[2]))
		end
		k.chalet(CFrame.new(4, 0, -9) * A(0, PI, 0), 9, 7, 7, { simple = true, couleur = rgb(120, 44, 40) })
		k.sapin(17, 0, 3, 11, 4, 5)
	end,
}
LIEUX.Foret = {
	sol = rgb(222, 232, 244), matiere = M.Snow, terre = T.neige, ligne = rgb(176, 36, 46),
	batir = function()
		for _, s in { -1, 1 } do
			for i = 0, 2 do -- campements
				local x, z = (L + 27) * s, -104 + i * 104
				k.brasero(CFrame.new(x, SOL, z), 0.9)
				for q = 0, 2 do
					k.cyl(8, 2, CFrame.new(x, SOL + 0.8, z) * A(0, q * 2.1 + s, 0) * CFrame.new(0, 0, 7) * DEBOUT_X, T.bois, M.Wood)
					k.cyl(8.1, 1.4, CFrame.new(x, SOL + 0.8, z) * A(0, q * 2.1 + s, 0) * CFrame.new(0, 0, 7) * DEBOUT_X, rgb(196, 152, 104), M.Wood, LEGER)
				end
				if (i + s) % 2 == 0 then -- tente de toile
					local t = face((L + 42) * s, z + 6)
					for a = -1, 1, 2 do
						k.piece(V(15, 0.5, 16), t * CFrame.new(0, 11, 0) * A(0, 0, -a * 1) * CFrame.new(a * 7.4, 0, 0), rgb(150, 120, 84), M.Fabric)
						k.masse(9, 1.6, 15, t * CFrame.new(0, 11.4, 0) * A(0, 0, -a * 1) * CFrame.new(a * 5, 0, 0))
					end
					k.pointe(15, 11.5, 0.3, t * CFrame.new(0, 0, 6), rgb(120, 92, 62), M.Fabric)
				else
					k.chalet(face((L + 46) * s, z), 26, 15, 20, { couleur = rgb(84, 56, 40), volet = rgb(40, 74, 62) })
					k.buches(face((L + 32) * s, z + 18))
				end
			end
			for i = 0, 5 do
				k.rocher((L + 26 + i * 5 % 8) * s, SOL, -146 + i * 56, 6 + i % 3 * 2, i * 1.7)
				k.cyl(3, 4, CFrame.new((L + 23) * s, SOL + 1.4, -70 + i * 38), T.bois, M.Wood) -- souche
				k.masse(4.2, 1.4, 4.2, CFrame.new((L + 23) * s, SOL + 3, -70 + i * 38))
			end
			for i = 0, 3 do -- grands sapins au premier plan
				k.sapin((L + 25) * s, SOL, -128 + i * 84 + s * 8, 46 + i * 11 % 16, 6, 6)
			end
		end
		k.chalet(bout(P + C + 46), 46, 24, 32, { couleur = rgb(96, 62, 42), volet = rgb(120, 36, 38) })
		foret(34, 44, 110, 36, 68)
		montagnes(520, 340)
		abords({ lanternes = true, cloture = true, banniere = rgb(36, 78, 62) })
	end,
	mini = function()
		for i, b in { { -14, -6, 19 }, { -6, -12, 23 }, { 5, -11, 18 }, { 14, -7, 21 }, { -17, 5, 11 } } do
			k.sapin(b[1], 0, b[2], b[3], 4, 5)
		end
		k.brasero(CFrame.new(6, 0, 1), 0.7)
	end,
}
LIEUX.Forteresse = {
	sol = rgb(214, 224, 238), matiere = M.Snow, terre = T.neige, ligne = rgb(214, 164, 72),
	batir = function()
		for _, s in { -1, 1 } do
			for i = 0, 3 do
				k.rempart(face((L + 24) * s, -123 + i * 82), 66, 30)
				if i < 3 then
					k.tour(CFrame.new((L + 26) * s, SOL, -82 + i * 82), 19, 40, i == 1)
				end
				for q = -1, 1, 2 do -- étendards suspendus au mur
					local b = face((L + 24) * s, -123 + i * 82) * CFrame.new(q * 15, 0, -4.6)
					k.piece(V(7.6, 0.8, 0.8), b * CFrame.new(0, 25, 0), T.sombre, M.Wood)
					k.piece(V(6.6, 13, 0.3), b * CFrame.new(0, 18.4, 0), T.rouge, M.Fabric)
					k.pointe(6.6, 4, 0.3, b * CFrame.new(0, 11.9, 0) * A(0, 0, PI), T.rouge, M.Fabric)
					for z = 0, 2 do
						k.piece(V(0.5, 5, 0.4), b * CFrame.new(0, 19, -0.1) * A(0, 0, z * PI / 3), T.dore, M.Metal, LEGER)
					end
				end
			end
			for i = 0, 5 do
				k.brasero(CFrame.new((L + 9) * s, SOL + 1, -125 + i * 50), 1.15)
			end
			k.tour(CFrame.new((L + 26) * s, SOL, P + C + 24), 28, 58, true)
			k.tour(CFrame.new((L + 26) * s, SOL, -P - C - 24), 28, 50, true)
		end
		-- La porte d'un côté, le donjon de l'autre
		for _, s in { -1, 1 } do
			k.rempart(bout(-P - C - 24, 42 * s), 60, 30)
			k.rempart(bout(P + C + 24, 45 * s), 58, 34)
		end
		local g = bout(-P - C - 24)
		k.piece(V(26, 44, 12), g * CFrame.new(0, 22, 2), T.pierre, M.Brick)
		k.piece(V(16, 24, 1), g * CFrame.new(0, 12, -4.4), T.sombre, M.WoodPlanks)
		k.pointe(16, 8, 1, g * CFrame.new(0, 24, -4.4), T.sombre, M.WoodPlanks)
		for i = 0, 3 do
			k.piece(V(17, 0.9, 1.4), g * CFrame.new(0, 4 + i * 6, -4.6), T.fer, M.Metal)
			k.piece(V(0.9, 28, 1.4), g * CFrame.new(-6 + i * 4, 14, -4.5), T.fer, M.Metal)
		end
		k.masse(29, 5, 15, g * CFrame.new(0, 44.6, 2))
		local d = bout(P + C + 62)
		k.piece(V(64, 70, 44), d * CFrame.new(0, 35, 0), T.pierre:Lerp(T.roche, 0.3), M.Brick)
		for _, y in { 3, 46, 70 } do
			k.piece(V(66.6, 2.6, 46.6), d * CFrame.new(0, y, 0), T.roche, M.Slate)
			k.glacons(d * CFrame.new(0, y - 1.3, -23), 64, 22, 5)
		end
		for x = -2, 2 do
			for y = 0, 1 do
				k.piece(V(4, 10, 1), d * CFrame.new(x * 11, 36 + y * 21, -22.2), rgb(236, 158, 76), M.Neon)
				k.pointe(4, 4, 1, d * CFrame.new(x * 11, 41 + y * 21, -22.2), rgb(236, 158, 76), M.Neon)
				k.piece(V(0.5, 14, 1.4), d * CFrame.new(x * 11, 37 + y * 21, -22.2), T.fer, M.Metal)
			end
		end
		for i = 0, 8 do
			k.piece(V(4.4, 5, 3), d * CFrame.new(-30 + i * 7.5, 73.6, -20.6), T.pierre, M.Brick)
			k.masse(5, 2.4, 3.8, d * CFrame.new(-30 + i * 7.5, 76.2, -20.6))
		end
		for _, s in { -1, 1 } do
			k.tour(d * CFrame.new(33 * s, 0, -20), 18, 88, true)
		end
		foret(16, 62, 120, 34, 56)
		montagnes(470, 350)
		abords({})
	end,
	mini = function()
		k.rempart(CFrame.new(0, 0, -11) * A(0, PI, 0), 34, 11)
		for _, x in { -16, 16 } do
			k.tour(CFrame.new(x, 0, -10), 8, 15, true)
		end
		k.banniere(CFrame.new(-6, 0, -4) * A(0, PI, 0), 13, T.rouge)
		k.banniere(CFrame.new(6, 0, -4) * A(0, PI, 0), 13, T.rouge)
	end,
}
local function wagon(cf, l, couleur)
	k.piece(V(11, 11, l), cf * CFrame.new(0, 10, 0), couleur, M.Metal)
	k.piece(V(11.3, 0.8, l + 0.3), cf * CFrame.new(0, 7.6, 0), T.dore, M.Metal)
	k.piece(V(12, 1.4, l + 1.4), cf * CFrame.new(0, 4.2, 0), T.fer, M.Metal)
	k.cyl(l + 1, 11.6, cf * CFrame.new(0, 13.6, 0) * A(PI / 2, 0, 0), couleur:Lerp(T.fer, 0.6), M.Metal)
	k.masse(10.4, 4, l + 1, cf * CFrame.new(0, 19, 0))
	local n = math.floor(l / 6)
	for i = 0, n - 1 do
		local z = -l / 2 + (i + 0.5) * l / n
		k.piece(V(11.3, 4.4, 3.6), cf * CFrame.new(0, 11.6, z), rgb(244, 178, 96), M.Neon)
		k.piece(V(11.6, 0.4, 3.8), cf * CFrame.new(0, 11.8, z), T.sombre, M.Wood)
	end
	for i = 0, 1 do
		for q = 0, 1 do
			k.cyl(9.6, 4, cf * CFrame.new(0, 2.2, (i * 2 - 1) * l * 0.34 + (q * 2 - 1) * 2.4) * DEBOUT_X, T.fer, M.Metal)
		end
	end
end
LIEUX.Gare = {
	sol = rgb(216, 226, 240), matiere = M.Snow, terre = T.neige, ligne = rgb(236, 180, 60),
	batir = function()
		-- Le quai et le train de minuit
		local x = L + 34
		k.piece(V(13, 1.6, 2 * (P + C)), CFrame.new(L + 20, 0.2, 0), T.pierre, M.Slate)
		k.piece(V(1.2, 0.2, 2 * (P + C)), CFrame.new(L + 25.6, 1.1, 0), rgb(236, 180, 60))
		for i = 0, 40 do
			k.piece(V(13, 0.7, 2.2), CFrame.new(x, SOL + 0.4, -200 + i * 10), T.sombre, M.Wood)
		end
		for s = -1, 1, 2 do
			k.piece(V(0.7, 0.9, 420), CFrame.new(x + s * 3.6, SOL + 1, 0), T.fer, M.Metal)
		end
		for i = 0, 4 do
			wagon(CFrame.new(x, SOL, -128 + i * 40), 37, if i % 2 == 0 then rgb(24, 52, 78) else rgb(104, 26, 34))
		end
		local lo = CFrame.new(x, SOL, 84) -- la locomotive, vers +Z
		k.piece(V(11, 2, 54), lo * CFrame.new(0, 4.6, 6), T.fer, M.Metal)
		k.cyl(36, 9.6, lo * CFrame.new(0, 10.6, 13) * A(PI / 2, 0, 0), rgb(30, 34, 42), M.Metal)
		for i = 0, 4 do
			k.cyl(0.9, 10.1, lo * CFrame.new(0, 10.6, -2 + i * 8) * A(PI / 2, 0, 0), T.dore, M.Metal)
		end
		k.cyl(1.6, 8, lo * CFrame.new(0, 10.6, 31.4) * A(PI / 2, 0, 0), T.rouge, M.Metal)
		k.cyl(2.4, 3.6, lo * CFrame.new(0, 14.4, 32) * A(PI / 2, 0, 0), rgb(255, 236, 190), M.Neon)
		k.cyl(8, 3.4, lo * CFrame.new(0, 18.4, 26), T.fer, M.Metal)
		k.cyl(2, 5, lo * CFrame.new(0, 22.6, 26), T.dore, M.Metal)
		k.cyl(3.4, 4, lo * CFrame.new(0, 16.4, 12), T.dore, M.Metal)
		k.piece(V(12, 13, 14), lo * CFrame.new(0, 11.6, -13), T.rouge, M.Metal)
		k.piece(V(12.3, 4.6, 6), lo * CFrame.new(0, 14, -13), rgb(244, 178, 96), M.Neon)
		k.piece(V(14, 1.2, 17), lo * CFrame.new(0, 18.6, -13), T.fer, M.Metal)
		k.masse(14, 4, 17, lo * CFrame.new(0, 19.4, -13))
		for i = 0, 3 do
			k.cyl(11.8, 7, lo * CFrame.new(0, 3.6, -8 + i * 8.6) * DEBOUT_X, T.fer, M.Metal)
			k.cyl(12.2, 5, lo * CFrame.new(0, 3.6, -8 + i * 8.6) * DEBOUT_X, T.rouge, M.Metal)
			k.cyl(12.6, 1.6, lo * CFrame.new(0, 3.6, -8 + i * 8.6) * DEBOUT_X, T.dore, M.Metal)
		end
		k.piece(V(12.9, 0.9, 27), lo * CFrame.new(0, 3, 5), T.dore, M.Metal)
		for i = -2, 2 do
			k.trait2(lo, V(i * 2.2, 5, 32), V(i * 1.2, 0.8, 37), 0.7, T.rouge, M.Metal)
		end
		local fumee = Instance.new("ParticleEmitter")
		fumee.Texture, fumee.Rate, fumee.Lifetime, fumee.Speed = "rbxasset://textures/particles/smoke_main.dds", 5, NumberRange.new(4, 6), NumberRange.new(9, 13)
		fumee.EmissionDirection, fumee.Color, fumee.LightInfluence = Enum.NormalId.Right, ColorSequence.new(rgb(236, 240, 250)), 1
		fumee.Size, fumee.Transparency, fumee.SpreadAngle = NumberSequence.new(4, 20), NumberSequence.new(0.45, 1), Vector2.new(12, 12)
		fumee.Parent = k.cyl(0.4, 3, lo * CFrame.new(0, 23.8, 26), rgb(20, 20, 24))
		-- Marquise de fer et de verre au-dessus du quai
		for i = 0, 7 do
			local z = -140 + i * 32
			k.cyl(24, 1, CFrame.new(L + 17, 12, z), T.nuit, M.Metal)
			k.cyl(1.6, 2.4, CFrame.new(L + 17, 1.6, z), T.dore, M.Metal)
			k.cyl(1.2, 2, CFrame.new(L + 17, 22.6, z), T.dore, M.Metal)
			k.trait(V(L + 17, 18, z), V(L + 26, 24.6, z), 0.6, T.nuit, M.Metal)
			k.piece(V(16, 0.8, 1), CFrame.new(L + 21, 24.8, z), T.nuit, M.Metal)
			if i < 7 then
				k.piece(V(15, 0.3, 30), CFrame.new(L + 21, 25.4, z + 16), rgb(150, 190, 214), M.Glass, { Transparency = 0.45, CanCollide = false })
				k.masse(13, 2.2, 30, CFrame.new(L + 21, 25.6, z + 16))
				k.glacons(CFrame.new(L + 13.6, 25, z + 16) * A(0, PI / 2, 0), 30, 11, 2.8)
				local p = k.piece(V(1.4, 1.8, 1.4), CFrame.new(L + 17, 20, z + 16), T.chaud, M.Neon)
				k.trait2(CFrame.new(), V(L + 17, 21, z + 16), V(L + 17, 25, z + 16), 0.2, T.fer, M.Metal)
				if i % 2 == 0 then
					k.lumiere(p, T.chaud, 28, 1.6)
				end
			end
		end
		-- La gare de brique, en face
		local BRIQUE = rgb(126, 62, 50)
		for i = -2, 2 do
			local g = face(-L - 44, i * 52)
			local haut = if i == 0 then 46 else 27
			local av = if i == 0 then -17 else -13
			k.piece(V(52, haut, 26), g * CFrame.new(0, haut / 2, if i == 0 then -4 else 0), BRIQUE, M.Brick)
			k.piece(V(53, 3, 28), g * CFrame.new(0, 1.5, if i == 0 then -4 else 0), T.pierre, M.Slate)
			for _, y in if i == 0 then { 26, 45 } else { 15.4, 26 } do
				k.piece(V(53, 1.4, 28), g * CFrame.new(0, y, if i == 0 then -4 else 0), rgb(196, 188, 172), M.Concrete)
			end
			k.piece(V(51, 1.6, 26), g * CFrame.new(0, haut + 0.8, if i == 0 then -4 else 0), T.neige, M.Snow)
			k.glacons(g * CFrame.new(0, haut - 1.4, av - 0.9), 52, 18, 3.4)
			for q = -2, 2 do
				local f = g * CFrame.new(q * 10, 0, av - 0.2)
				k.piece(V(5, 9, 0.6), f * CFrame.new(0, 7.6, 0), rgb(244, 178, 96), M.Neon)
				k.cyl(0.6, 5, f * CFrame.new(0, 12, 0) * A(PI / 2, 0, 0), rgb(244, 178, 96), M.Neon)
				k.piece(V(0.5, 11, 0.9), f * CFrame.new(0, 8.4, 0), T.nuit, M.Metal)
				k.piece(V(5, 0.5, 0.9), f * CFrame.new(0, 8, 0), T.nuit, M.Metal)
				k.piece(V(5, 0.5, 0.9), f * CFrame.new(0, 11.9, 0), T.nuit, M.Metal)
				k.piece(V(1.6, 24, 1), f * CFrame.new(5, 14, 0), BRIQUE:Lerp(T.sombre, 0.3), M.Brick)
				k.piece(V(4, 5.6, 0.6), f * CFrame.new(0, 20.6, 0), if (q + i) % 3 == 0 then rgb(60, 70, 96) else rgb(244, 178, 96), if (q + i) % 3 == 0 then M.Glass else M.Neon)
				k.piece(V(5.4, 0.7, 1.4), f * CFrame.new(0, 17.6, 0), rgb(196, 188, 172), M.Concrete)
				k.masse(5.4, 1, 1.8, f * CFrame.new(0, 18.1, -0.2))
			end
			if i == 0 then
				horloge(g * CFrame.new(0, 36, av - 0.8), 13)
				k.pointe(52, 15, 2, g * CFrame.new(0, 46, av + 1), BRIQUE, M.Brick)
				for s = -1, 1, 2 do
					k.trait2(g, V(s * 27, 46, av), V(0, 62, av), 2, rgb(196, 188, 172), M.Concrete)
					k.masse(30, 3.4, 5, g * CFrame.new(s * 13.5, 55.4, av + 0.6) * A(0, 0, -s * 0.53))
				end
			end
		end
		for i = 0, 5 do -- bagages oubliés sur le parvis
			local z = -120 + i * 47
			k.caisse(CFrame.new(-L - 21, SOL, z) * A(0, i, 0), 4 - i % 2)
			k.caisse(CFrame.new(-L - 22, SOL + 4 - i % 2, z) * A(0, i * 2, 0), 2.4)
			k.lanterne(face(-L - 17, z + 18), 15, i % 2 == 0)
			k.piece(V(3, 0.6, 11), CFrame.new(L + 19, 3, z), T.bois, M.WoodPlanks) -- bancs du quai
			k.piece(V(0.6, 3, 11), CFrame.new(L + 20.6, 4.6, z), T.bois, M.WoodPlanks)
		end
		annee(bout(P + C + 36), 5)
		foret(20, 74, 130, 34, 58, false)
		montagnes(500, 340)
		abords({ banniere = T.nuit })
	end,
	mini = function()
		k.cyl(20, 7, CFrame.new(3, 6, -7) * DEBOUT_X, rgb(30, 34, 42), M.Metal)
		k.cyl(1, 6, CFrame.new(13.4, 6, -7) * DEBOUT_X, T.rouge, M.Metal)
		k.cyl(5, 2.4, CFrame.new(9, 11, -7), T.fer, M.Metal)
		k.cyl(1.4, 3.6, CFrame.new(9, 14, -7), T.dore, M.Metal)
		k.piece(V(9, 10, 8.6), CFrame.new(-10, 7, -7), T.rouge, M.Metal)
		k.piece(V(5, 4, 9), CFrame.new(-10, 8.6, -7), rgb(244, 178, 96), M.Neon)
		k.masse(11, 4, 10, CFrame.new(-10, 12.4, -7))
		for i = 0, 3 do
			k.cyl(8.6, 4, CFrame.new(-10 + i * 6, 2, -7) * A(PI / 2, 0, 0), T.rouge, M.Metal)
			k.cyl(9, 1.4, CFrame.new(-10 + i * 6, 2, -7) * A(PI / 2, 0, 0), T.dore, M.Metal)
		end
		k.piece(V(36, 0.6, 1), CFrame.new(0, 0.3, -3.6), T.fer, M.Metal)
	end,
}
LIEUX.Faille = {
	sol = rgb(120, 150, 186), matiere = M.Glacier, terre = rgb(150, 174, 206), ligne = rgb(255, 236, 190),
	batir = function()
		local ROCHE, CYAN, VIOLET = rgb(48, 54, 74), rgb(80, 200, 255), rgb(150, 110, 255)
		for _, s in { -1, 1 } do
			for i = 0, 8 do -- falaises : gros blocs inclinés, strates de neige
				local z = -168 + i * 42
				for e = 0, 2 do
					local h = 34 - e * 5 + (i * 7 + e * 3) % 9
					local x = (L + 40 + e * 15 + (i + e) % 3 * 4) * s
					local cf = CFrame.new(x, 12 + e * 25, z + e * 9) * A(0.06 * ((i + e) % 3 - 1), (i * 5 + e) % 7 * 0.12, -s * (0.1 + e * 0.05))
					k.piece(V(38, h, 46), cf, ROCHE:Lerp(T.roche, (i + e) % 4 * 0.14), M.Slate)
					k.piece(V(39, 2, 47), cf * CFrame.new(0, h / 2, 0), T.neige, M.Snow, LEGER)
					k.glacons(cf * CFrame.new(-19.3 * s, h / 2 - 0.6, 0) * A(0, PI / 2, 0), 42, 12, 8)
				end
				-- cascade figée et cristaux
				if i % 3 == 1 then
					for q = -2, 2 do
						k.piece(V(4, 58 - math.abs(q) * 9, 4.4), CFrame.new((L + 21) * s, 26 - math.abs(q) * 4, z + 20 + q * 4) * A(0, q, -s * 0.13), T.glace:Lerp(T.neige, math.abs(q) * 0.2), M.Ice, { Transparency = 0.12 })
					end
					k.congere((L + 20) * s, SOL, z + 20, 14, 4, 30)
				else
					local pied = CFrame.new((L + 19) * s, SOL - 1, z + 12)
					local c = if i % 2 == 0 then CYAN else VIOLET
					for q, d in { { 0, 0, 20 }, { 0.5, 0.35, 14 }, { -0.5, 0.3, 15 }, { 0.2, -0.45, 11 }, { -0.25, 0.6, 9 } } do
						k.cristal(pied * CFrame.new(-s * (q - 1) * 0.8, 0, d[1] * 9) * A(d[1] * 0.9, q, s * d[2]), d[3], c, q % 2 == 1)
					end
					k.lumiere(k.piece(V(1, 1, 1), pied * CFrame.new(-s * 4, 6, 0), c, nil, { Transparency = 1, CanCollide = false }), c, 40, 2.4)
					k.congere((L + 18) * s, SOL, z + 12, 10, 2.4, 18)
				end
			end
			-- arche de glace à chaque bout
			local g = bout((P + C + 26) * s)
			local avant
			for q = 0, 12 do
				local a = q / 12 * PI
				local pt = V(math.cos(a) * 52, math.sin(a) * 58, 0)
				if avant then
					k.piece(V(11, 11, (pt - avant).Magnitude + 5), g * CFrame.lookAt((pt + avant) / 2, pt) * A(0, 0, q * 0.5), T.glace:Lerp(ROCHE, q % 3 * 0.12), M.Ice, { Transparency = 0.05 })
					if q > 2 and q < 11 then
						k.glacons(g * CFrame.new((pt + avant) / 2 - V(0, 6, 0)), 10, 3, 9)
					end
				end
				avant = pt
			end
			k.pic(-70, -30, (P + C + 170) * s, 150, 1)
			k.pic(90, -30, (P + C + 200) * s, 170, 2)
		end
		annee(bout(P + C + 30), 4.4)
		montagnes(460, 360)
		aurore()
		abords({ banniere = rgb(66, 52, 128) })
	end,
	mini = function()
		for i, b in { { -13, -8, 17, 0.2 }, { -7, -10, 12, -0.2 }, { 11, -9, 19, -0.15 }, { 16, -4, 11, -0.4 }, { 5, -11, 11, 0.25 } } do
			k.cristal(CFrame.new(b[1], -1, b[2]) * A(0, 0, b[4]), b[3], if i % 2 == 0 then rgb(150, 110, 255) else rgb(80, 200, 255), i % 2 == 1)
		end
		k.rocher(-1, 0, -11, 7, 1)
		k.congere(0, 0, -11, 36, 2, 7)
	end,
}

------------------------------------------------ service
local decor
function Carte.barriere(i, fermee)
	Carte.Barrieres[i].CanCollide, Carte.Barrieres[i].Transparency = fermee, if fermee then 0.72 else 1
end
function Carte.charger(nom)
	local lieu = LIEUX[nom]
	if decor then
		decor:Destroy()
	end
	decor = Instance.new("Folder")
	decor.Name = nom
	socle.Color, socle.Material = lieu.sol, lieu.matiere
	for _, l in lignes do
		l.Color = lieu.ligne
	end
	for _, b in Carte.Barrieres do
		b.Color = lieu.ligne
	end
	k = Decor.nouveau(decor, CFrame.new())
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			k.piece(V(1400, 2, 1400), CFrame.new(700 * x, SOL - 1, 700 * z), lieu.terre, M.Snow, { Name = "Plaine", CastShadow = false })
		end
	end
	lieu.batir()
	decor.Parent = monde
	workspace:SetAttribute("Lieu", nom)
end
-- Une petite maquette de chaque lieu, montrée sur les cartes à voter
local miniatures = Instance.new("Folder")
miniatures.Name = "Miniatures"
for nom, lieu in LIEUX do
	local m = Instance.new("Model")
	m.Name = nom
	k = Decor.nouveau(m, CFrame.new())
	k.piece(V(42, 5, 34), CFrame.new(0, -3.1, 0), T.roche, M.Slate)
	k.piece(V(41, 1.2, 33), CFrame.new(0, -0.6, 0), lieu.sol, lieu.matiere)
	k.piece(V(40, 0.1, 1.4), CFrame.new(0, 0.12, 11), lieu.ligne)
	lieu.mini()
	m.Parent = miniatures
end
miniatures.Parent = game:GetService("ReplicatedStorage")
monde.Parent = workspace
return Carte
