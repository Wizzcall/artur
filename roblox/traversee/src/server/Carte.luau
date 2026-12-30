-- Six cartes : une grande plateforme plate et ouverte au-dessus de la mer, couleurs vives, lignes blanches.
-- La piste est identique partout ; chaque lieu a son sol, son horizon, sa lumière et quelques obstacles.
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Lighting = game:GetService("Lighting")
local MODELES = game:GetService("ServerStorage"):WaitForChild("Modeles")
local L, P, C = Config.DemiLargeur, Config.DemiLongueur, Config.ProfondeurCamp
local rgb, M, PI = Color3.fromRGB, Enum.Material, math.pi
local BOULE, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
local DEBOUT = CFrame.Angles(0, 0, PI / 2)
local BLANC = rgb(255, 255, 255)
local Carte = { Obstacles = {}, Barrieres = {} }
local alea = Random.new()
local terrain = workspace.Terrain

local monde = Instance.new("Model")
monde.Name = "Piste"
local decor, dispositions, dalles = nil, {}, {}

local function piece(parent, taille, cf, couleur, matiere, props)
	local p = Instance.new("Part")
	p.Anchored, p.TopSurface, p.BottomSurface = true, Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material = taille, cf, couleur, matiere or M.SmoothPlastic
	for cle, v in props or {} do
		p[cle] = v
	end
	p.Parent = parent
	return p
end
local V = Vector3.new
local LEGER = { CanCollide = false, CastShadow = false }
local function hasard(a, b)
	return alea:NextNumber(a, b)
end
local function boule(parent, d, x, y, z, couleur, matiere, props)
	return piece(parent, V(d, d, d), CFrame.new(x, y, z), couleur, matiere, props or { Shape = BOULE })
end
local function cylindre(parent, h, d, x, y, z, couleur, matiere, solide)
	return piece(parent, V(h, d, d), CFrame.new(x, y, z) * DEBOUT, couleur, matiere, { Shape = CYL, CanCollide = solide ~= false })
end

------------------------------------------------ la piste, toujours la même
local socle = piece(monde, V(2 * L + 8, 8, 2 * (P + C) + 8), CFrame.new(0, -4, 0), BLANC, M.SmoothPlastic, { Name = "Sol" })
for i = 0, 4 do -- damier discret
	for j = 0, 11 do
		if (i + j) % 2 == 0 then
			table.insert(dalles, piece(monde, V(24, 0.1, 24.33), CFrame.new(-48 + i * 24, 0.05, -133.8 + j * 24.33), BLANC, M.SmoothPlastic, { CanCollide = false, CastShadow = false, Name = "Dalle" }))
		end
	end
end
for i, s in { -1, 1 } do
	piece(monde, V(2, 80, 2 * (P + C)), CFrame.new((L + 1) * s, 40, 0), BLANC, nil, { Name = "Limite", Transparency = 1 })
	piece(monde, V(2 * L + 4, 80, 2), CFrame.new(0, 40, (P + C + 1) * s), BLANC, nil, { Name = "Limite", Transparency = 1 })
	piece(monde, V(2 * L, 0.06, 1.8), CFrame.new(0, 0.13, P * s), BLANC, nil, { Name = "Ligne", CanCollide = false, CastShadow = false }) -- la ligne à passer
	piece(monde, V(1, 0.06, 2 * (P + C)), CFrame.new((L - 0.5) * s, 0.13, 0), BLANC, nil, LEGER)
	piece(monde, V(2 * L, 0.06, 1), CFrame.new(0, 0.13, (P + C - 0.5) * s), BLANC, nil, LEGER)
	Carte.Barrieres[i] = piece(monde, V(2 * L, 40, 0.6), CFrame.new(0, 20, P * s), BLANC, M.SmoothPlastic, { Name = "Barriere", Transparency = 1, CanCollide = false, CastShadow = false })
end
piece(monde, V(2 * L, 0.06, 0.8), CFrame.new(0, 0.13, 0), BLANC, nil, LEGER)
local depart = Instance.new("SpawnLocation")
depart.Anchored, depart.Neutral, depart.Size, depart.Transparency = true, true, V(40, 0.2, 14), 1
depart.CFrame, depart.CanCollide = CFrame.new(0, 0.3, -(P + C / 2)) * CFrame.Angles(0, PI, 0), false
depart.Duration = 0
depart.Parent = monde

------------------------------------------------ outils de décor
local MER = -14
-- Un point autour de la plateforme, à `d` studs du bord au moins
local function autour(d, largeur)
	while true do
		local x, z = hasard(-L - d - largeur, L + d + largeur), hasard(-P - C - d - largeur, P + C + d + largeur)
		if math.abs(x) > L + d or math.abs(z) > P + C + d then
			return x, z
		end
	end
end
local function palmier(parent, x, y, z, h, solide)
	local a, px, py = hasard(0, 6.28), 0, 0
	local penche = CFrame.new(x, y, z) * CFrame.Angles(0, a, 0)
	for k = 1, 5 do
		local i = 0.02 + k * 0.035
		piece(parent, V(h / 5 + 0.3, 1.7 - k * 0.12, 1.7 - k * 0.12), penche * CFrame.new(px + math.sin(i) * h / 10, py + h / 10, 0) * CFrame.Angles(0, 0, PI / 2 - i), if k % 2 == 0 then rgb(176, 122, 74) else rgb(158, 106, 62), nil, { Shape = CYL, CanCollide = solide or false })
		px += math.sin(i) * h / 5
		py += h / 5
	end
	local sommet = penche * CFrame.new(px, py, 0)
	for k = 0, 6 do
		local f = sommet * CFrame.Angles(0, k * 2 * PI / 7, 0)
		local vert = if k % 2 == 0 then rgb(48, 190, 74) else rgb(34, 164, 66)
		piece(parent, V(2.4, 0.25, 5), f * CFrame.Angles(-0.05, 0, 0) * CFrame.new(0, 0.3, -2.4), vert, nil, LEGER)
		piece(parent, V(1.8, 0.25, 4.4), f * CFrame.new(0, -0.6, -6.4) * CFrame.Angles(-0.5, 0, 0), vert, nil, LEGER)
	end
	for k = 0, 2 do
		local q = sommet * CFrame.Angles(0, k * 2.1, 0) * CFrame.new(0, -0.7, -0.9)
		piece(parent, V(1.1, 1.1, 1.1), q, rgb(110, 70, 40), nil, { Shape = BOULE, CanCollide = false })
	end
end
local function marquer(d, x, z, rayon)
	table.insert(d.obstacles, { x, z, rayon })
end
local function cristal(parent, x, y, z, t, couleur, matiere)
	for k = -1, 1 do
		piece(parent, V(t * 0.42, t * (1 - math.abs(k) * 0.35), t * 0.42), CFrame.new(x + k * t * 0.3, y + t * 0.36, z) * CFrame.Angles(hasard(-0.12, 0.12), hasard(0, 3), -k * 0.32), couleur, matiere)
	end
end

------------------------------------------------ les lieux
local LIEUX = {}
LIEUX.Plage = {
	matiere = M.Sand, eau = 0.35, sol = rgb(255, 222, 138), dalle = rgb(255, 214, 122), bord = rgb(232, 180, 96), mer = rgb(20, 190, 226), heure = 14, voile = rgb(70, 200, 255),
	batir = function()
		for _ = 1, 9 do -- îlots
			local x, z = autour(50, 260)
			local d = hasard(34, 74)
			cylindre(decor, 6, d, x, MER + 1, z, rgb(255, 224, 148))
			cylindre(decor, 5, d * 0.62, x, MER + 5, z, rgb(92, 214, 92))
			for _ = 1, 2 do
				palmier(decor, x + hasard(-d, d) * 0.2, MER + 7, z + hasard(-d, d) * 0.2, hasard(16, 24))
			end
		end
		for k = 0, 4 do -- voiliers
			local x, z = autour(40, 150)
			local b = CFrame.new(x, MER, z) * CFrame.Angles(0, k * 1.3, 0)
			local bateau = Instance.new("Model")
			bateau.Name = "Flotte"
			bateau.Parent = decor
			bateau.PrimaryPart = piece(bateau, V(6, 3, 12), b * CFrame.new(0, 1, 0), BLANC)
			piece(bateau, V(4.3, 3, 4.3), b * CFrame.new(0, 1, -6) * CFrame.Angles(0, PI / 4, 0), BLANC)
			piece(bateau, V(6.4, 0.6, 12), b * CFrame.new(0, 2.3, 0), rgb(196, 134, 80), M.WoodPlanks)
			piece(bateau, V(0.6, 22, 0.6), b * CFrame.new(0, 12, 0), rgb(150, 100, 60))
			local voile = Instance.new("WedgePart")
			voile.Anchored, voile.Size, voile.Color, voile.Material = true, V(0.3, 17, 8), ({ rgb(255, 70, 80), rgb(255, 196, 40), rgb(60, 130, 255) })[k % 3 + 1], M.SmoothPlastic
			voile.CFrame = b * CFrame.new(0, 13, -4.4)
			voile.Parent = bateau
		end
	end,
	obstacle = function(x, z, t, d)
		if t < 0.4 then
			palmier(d.dossier, x, 0, z, hasard(15, 19), true)
			marquer(d, x, z, 2.6)
		elseif t < 0.72 then -- parasol et serviette
			local c = ({ rgb(255, 66, 84), rgb(40, 150, 255), rgb(255, 170, 30) })[math.floor(t * 100) % 3 + 1]
			cylindre(d.dossier, 9, 0.6, x, 4.5, z, BLANC)
			cylindre(d.dossier, 0.6, 11, x, 9, z, c, nil, false)
			cylindre(d.dossier, 0.8, 6, x, 9.6, z, BLANC, nil, false)
			piece(d.dossier, V(4, 0.1, 8), CFrame.new(x + 4, 0.16, z), c, nil, LEGER)
			marquer(d, x, z, 1.6)
		else -- château de sable
			for _, q in { { -2.6, -2.6 }, { 2.6, -2.6 }, { -2.6, 2.6 }, { 2.6, 2.6 } } do
				cylindre(d.dossier, 5, 2.6, x + q[1], 2.5, z + q[2], rgb(240, 190, 98))
			end
			piece(d.dossier, V(5.4, 3.4, 5.4), CFrame.new(x, 1.7, z), rgb(248, 202, 112))
			marquer(d, x, z, 5)
		end
	end,
}
LIEUX.Banquise = {
	matiere = M.Snow, eau = 0.2, sol = rgb(214, 240, 255), dalle = rgb(196, 231, 255), bord = rgb(120, 196, 244), mer = rgb(18, 110, 216), heure = 12.5, voile = rgb(90, 160, 255),
	batir = function()
		for k = 1, 20 do -- icebergs
			local x, z = autour(36, 240)
			local t = hasard(16, 58)
			piece(decor, V(t, t * 0.9, t * 0.8), CFrame.new(x, MER + t * 0.12, z) * CFrame.Angles(hasard(-0.3, 0.3), hasard(0, 3), hasard(-0.35, 0.35)), if k % 3 == 0 then rgb(150, 214, 255) else rgb(240, 250, 255))
			piece(decor, V(t * 1.7, 2.4, t * 1.5), CFrame.new(x, MER + 0.6, z) * CFrame.Angles(0, hasard(0, 3), 0), rgb(228, 246, 255))
		end
	end,
	obstacle = function(x, z, t, d)
		if t < 0.45 then
			cristal(d.dossier, x, 0, z, hasard(8, 12), rgb(110, 206, 255), M.SmoothPlastic)
			marquer(d, x, z, 4.4)
		elseif t < 0.72 then -- bonhomme de neige
			for _, q in { { 5, 2.1 }, { 3.7, 5.6 }, { 2.7, 8.3 } } do
				boule(d.dossier, q[1], x, q[2], z, BLANC)
			end
			for _, e in { -0.5, 0.5 } do
				boule(d.dossier, 0.4, x + e, 8.7, z - 1.2, rgb(20, 24, 34))
			end
			piece(d.dossier, V(0.4, 0.4, 1.4), CFrame.new(x, 8.3, z - 1.8), rgb(255, 130, 30), nil, LEGER)
			cylindre(d.dossier, 0.7, 3.4, x, 6.9, z, rgb(255, 56, 70), nil, false)
			marquer(d, x, z, 3)
		else -- igloo
			boule(d.dossier, 13, x, 0, z, rgb(238, 248, 255))
			marquer(d, x, z, 7)
		end
	end,
}
LIEUX.Canyon = {
	matiere = M.Sandstone, eau = 0.3, sol = rgb(255, 158, 84), dalle = rgb(255, 147, 70), bord = rgb(206, 88, 44), mer = rgb(38, 196, 196), heure = 15.4, voile = rgb(255, 210, 90),
	batir = function()
		for _ = 1, 17 do -- mesas à étages
			local x, z = autour(46, 250)
			local d, h = hasard(34, 84), hasard(26, 90)
			for k, c in { rgb(214, 92, 46), rgb(240, 126, 62), rgb(198, 78, 42), rgb(250, 150, 80) } do
				cylindre(decor, h / 4 + 0.2, d * (1.12 - k * 0.09), x, MER + h / 4 * (k - 0.5), z, c)
			end
		end
	end,
	obstacle = function(x, z, t, d)
		if t < 0.55 then -- cactus
			local v, h = rgb(38, 170, 84), hasard(9, 13)
			cylindre(d.dossier, h, 2, x, h / 2, z, v)
			boule(d.dossier, 2, x, h, z, v)
			for _, s in { -1, 1 } do
				local y = h * (0.45 + 0.1 * s)
				piece(d.dossier, V(3, 1.3, 1.3), CFrame.new(x + 1.6 * s, y, z), v, nil, { Shape = CYL })
				cylindre(d.dossier, 3.4, 1.3, x + 3 * s, y + 1.5, z, v)
				boule(d.dossier, 1.3, x + 3 * s, y + 3.2, z, v)
			end
			boule(d.dossier, 1.3, x, h + 1.1, z, rgb(255, 90, 160))
			marquer(d, x, z, 3.6)
		else -- rochers empilés
			for k, q in { { 8, 3 }, { 6, 2.6 }, { 4, 2.2 } } do
				cylindre(d.dossier, q[2], q[1], x + hasard(-0.6, 0.6), ({ 1.5, 4.3, 6.7 })[k], z, if k == 2 then rgb(248, 142, 74) else rgb(208, 88, 46))
			end
			marquer(d, x, z, 4.6)
		end
	end,
}
local BONBONS = { rgb(255, 84, 150), rgb(80, 200, 255), rgb(255, 214, 60), rgb(130, 230, 110), rgb(176, 110, 255) }
local function sucette(parent, x, y, z, h, c)
	cylindre(parent, h, h * 0.06, x, y + h / 2, z, BLANC)
	for k = 0, 2 do -- spirale en disques
		piece(parent, V(h * (0.07 + k * 0.012), h * (0.62 - k * 0.2), h * (0.62 - k * 0.2)), CFrame.new(x, y + h * 1.1, z) * CFrame.Angles(0, PI / 2, 0), if k == 1 then BLANC else c, nil, { Shape = CYL, CanCollide = false })
	end
end
LIEUX.Bonbons = {
	eau = 0.1, sol = rgb(255, 176, 214), dalle = rgb(255, 164, 206), bord = rgb(150, 90, 62), mer = rgb(150, 110, 240), heure = 13.5, voile = rgb(255, 120, 200),
	batir = function()
		for k = 1, 12 do -- collines de glace à la vanille, à la fraise…
			local x, z = autour(60, 240)
			local d = hasard(50, 110)
			boule(decor, d, x, MER - d * 0.1, z, BONBONS[k % 5 + 1])
			boule(decor, d * 0.5, x, MER + d * 0.32, z, BLANC)
			boule(decor, d * 0.13, x, MER + d * 0.6, z, rgb(240, 30, 60))
		end
		for k = 1, 14 do
			local x, z = autour(16, 90)
			sucette(decor, x, MER, z, hasard(34, 60), BONBONS[k % 5 + 1])
		end
	end,
	obstacle = function(x, z, t, d)
		local c = BONBONS[math.floor(t * 100) % 5 + 1]
		if t < 0.45 then
			sucette(d.dossier, x, 0, z, hasard(9, 12), c)
			marquer(d, x, z, 1.8)
		elseif t < 0.75 then -- sucre d'orge
			for k = 0, 6 do
				cylindre(d.dossier, 1.6, 1.7, x, 0.8 + k * 1.6, z, if k % 2 == 0 then rgb(255, 50, 70) else BLANC)
			end
			for k = 0, 4 do
				local a = k * PI / 4
				boule(d.dossier, 1.8, x + 2 - math.cos(a) * 2, 11.2 + math.sin(a) * 2, z, if k % 2 == 1 then rgb(255, 50, 70) else BLANC)
			end
			marquer(d, x, z, 2)
		else -- donut couché
			for k = 0, 11 do
				local a = k * PI / 6
				boule(d.dossier, 3.2, x + math.cos(a) * 3.4, 1.4, z + math.sin(a) * 3.4, c)
			end
			marquer(d, x, z, 5.4)
		end
	end,
}
LIEUX.Volcan = {
	matiere = M.Basalt, sol = rgb(74, 66, 96), dalle = rgb(84, 75, 108), bord = rgb(46, 40, 62), mer = rgb(255, 104, 20), merNeon = true, heure = 17.3, voile = rgb(255, 130, 40),
	batir = function()
		for _, q in { { -10, 330, 250 }, { -250, 60, 130 }, { 260, -90, 160 } } do -- volcans
			for k = 0, 29 do -- pente fine, légèrement creusée
				cylindre(decor, q[3] * 0.026, q[3] * (0.24 + 0.95 * (1 - k / 30) ^ 1.25), q[1], MER + q[3] * 0.0235 * (k + 0.5), q[2], rgb(62 + k, 52 + math.floor(k * 0.5), 80 + k), M.Basalt)
			end
			cylindre(decor, 2, q[3] * 0.24, q[1], MER + q[3] * 0.715, q[2], rgb(255, 170, 40), M.Neon)
			for a = 0, 3 do -- coulées de lave qui épousent la pente
				local angle = a * 1.7 + 0.4
				for k = 0, 27 do
					local rayon = q[3] * (0.24 + 0.95 * (1 - k / 30) ^ 1.25) / 2
					piece(decor, V(q[3] * (0.045 + 0.012 * math.sin(k * 0.9 + a)), q[3] * 0.028, q[3] * 0.05), CFrame.new(q[1], MER + q[3] * 0.0235 * (k + 0.55), q[2]) * CFrame.Angles(0, angle + math.sin(k * 0.35 + a) * 0.09, 0) * CFrame.new(0, 0, -rayon), rgb(255, 120 + k, 30), M.Neon, LEGER)
				end
			end
		end
		for _ = 1, 16 do
			local x, z = autour(20, 200)
			local t = hasard(10, 32)
			cristal(decor, x, MER, z, t, rgb(58, 48, 76))
		end
	end,
	obstacle = function(x, z, t, d)
		if t < 0.6 then
			cristal(d.dossier, x, 0, z, hasard(8, 12), rgb(255, 92, 40), M.SmoothPlastic)
			marquer(d, x, z, 4.4)
		else -- rocher fendu de lave
			for k = 1, 3 do
				piece(d.dossier, V(5, 5 - k * 0.6, 4), CFrame.new(x + (k - 2) * 2.8, 1.8, z) * CFrame.Angles(0.2 * k, k, 0.1), rgb(48, 40, 64))
			end
			boule(d.dossier, 4.4, x, 2.4, z, rgb(255, 150, 40), M.Neon)
			marquer(d, x, z, 5)
		end
	end,
}
LIEUX.Toits = {
	matiere = M.Concrete, sol = rgb(92, 122, 176), dalle = rgb(100, 132, 188), bord = rgb(220, 226, 238), mer = rgb(108, 124, 150), heure = 16.6, voile = rgb(120, 220, 255), bas = -100,
	batir = function()
		-- Le terrain est le toit d'une tour ; les immeubles officiels Roblox l'entourent en contrebas
		piece(decor, V(2 * L + 4, 96, 2 * (P + C) + 4), CFrame.new(0, -54, 0), rgb(72, 146, 214), M.Glass, { Reflectance = 0.15 })
		for y = -14, -96, -12 do
			piece(decor, V(2 * L + 6, 1.4, 2 * (P + C) + 6), CFrame.new(0, y, 0), rgb(232, 238, 246))
		end
		local n = 0
		for _, s in { -1, 1 } do
			for k = 0, 3 do
				n += 1
				local nom = ({ "K", "B", "F", "G", "A" })[n % 5 + 1]
				local source = MODELES[nom]
				local base = CFrame.new((L + 62) * s, hasard(-24, 22) - source:GetAttribute("Taille").Y, -130 + k * 88) * CFrame.Angles(0, PI / 2 * s, 0)
				for _, p in source:GetChildren() do
					local q = p:Clone()
					q.CFrame = base * p.CFrame
					q.Parent = decor
				end
			end
		end
		for k = 1, 46 do -- tours au loin
			local x, z = autour(150, 260)
			local h, c = hasard(60, 210), ({ rgb(66, 134, 216), rgb(110, 172, 236), rgb(236, 240, 248), rgb(255, 178, 96), rgb(86, 104, 168) })[k % 5 + 1]
			local l = hasard(22, 44)
			piece(decor, V(l, h, l), CFrame.new(x, -100 + h / 2, z), c)
			piece(decor, V(l * 0.6, 6, l * 0.6), CFrame.new(x, -97 + h, z), BLANC)
		end
	end,
	obstacle = function(x, z, t, d)
		if t < 0.4 then -- climatisation
			piece(d.dossier, V(8, 5, 6), CFrame.new(x, 2.5, z), rgb(226, 232, 240))
			cylindre(d.dossier, 0.5, 4.4, x, 5.2, z, rgb(60, 70, 92))
			marquer(d, x, z, 5)
		elseif t < 0.7 then -- château d'eau
			for _, q in { { -2, -2 }, { 2, -2 }, { -2, 2 }, { 2, 2 } } do
				piece(d.dossier, V(0.6, 6, 0.6), CFrame.new(x + q[1], 3, z + q[2]), rgb(70, 78, 98))
			end
			cylindre(d.dossier, 7, 7, x, 9.4, z, rgb(255, 128, 60))
			cylindre(d.dossier, 1, 7.8, x, 13.2, z, rgb(255, 226, 90))
			marquer(d, x, z, 4)
		else -- verrière
			piece(d.dossier, V(9, 3, 5), CFrame.new(x, 1.5, z), rgb(90, 230, 255), M.Neon)
			piece(d.dossier, V(10, 1, 6), CFrame.new(x, 0.5, z), BLANC)
			marquer(d, x, z, 5.4)
		end
	end,
}

------------------------------------------------ service
function Carte.disposer(n)
	for i, d in dispositions do
		d.dossier.Parent = if i == n then monde else nil
	end
	Carte.Obstacles = dispositions[n].obstacles
end
function Carte.barriere(i, fermee)
	Carte.Barrieres[i].CanCollide, Carte.Barrieres[i].Transparency = fermee, if fermee then 0.72 else 1
end
function Carte.charger(nom)
	local lieu = LIEUX[nom]
	if decor then
		decor:Destroy()
	end
	for _, d in dispositions do
		d.dossier:Destroy()
	end
	dispositions = {}
	decor = Instance.new("Folder")
	decor.Name = nom
	local matiere = lieu.matiere or M.SmoothPlastic
	socle.Color, socle.Material = lieu.sol, matiere
	for _, p in dalles do
		p.Color, p.Material = lieu.dalle, matiere
	end
	for _, b in Carte.Barrieres do
		b.Color = lieu.voile
	end
	piece(decor, V(2 * L + 11, 3, 2 * (P + C) + 11), CFrame.new(0, -1.7, 0), lieu.bord) -- liseré
	if not lieu.bas then
		piece(decor, V(2 * L - 4, 14, 2 * (P + C) - 4), CFrame.new(0, -11, 0), lieu.bord)
	end
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			piece(decor, V(2048, 2, 2048), CFrame.new(1024 * x, (lieu.bas or MER) - (if lieu.eau then 3 else 1), 1024 * z), lieu.mer, if lieu.merNeon then M.Neon else M.SmoothPlastic, { Name = "Mer", CastShadow = false })
		end
	end
	-- Vraie eau animée près de la piste ; plus loin, un simple plan de la même couleur suffit
	terrain:Clear()
	if lieu.eau then
		terrain.WaterColor, terrain.WaterTransparency = lieu.mer, lieu.eau
		terrain:FillBlock(CFrame.new(0, MER - 4, 0), V(1400, 8, 1400), M.Water)
	end
	lieu.batir()
	for n = 1, Config.Traversees do
		local d = { dossier = Instance.new("Folder"), obstacles = {} }
		d.dossier.Name = "Disposition" .. n
		-- Terrain ouvert : quelques obstacles seulement, un peu plus à chaque traversée
		for rang = -3, 3 do
			for colonne = -1, 1 do
				if hasard(0, 1) < 0.36 + n * 0.08 then
					lieu.obstacle(colonne * 34 + (rang % 2) * 10 + hasard(-7, 7), rang * 30 + hasard(-7, 7), hasard(0, 1), d)
				end
			end
		end
		dispositions[n] = d
	end
	decor.Parent = monde
	Carte.disposer(1)
	Lighting.ClockTime = lieu.heure
	workspace:SetAttribute("Lieu", nom)
end
-- Une petite maquette de chaque lieu, montrée sur les cartes à voter
local miniatures = Instance.new("Folder")
miniatures.Name = "Miniatures"
for nom, lieu in LIEUX do
	local m = Instance.new("Model")
	m.Name = nom
	local matiere = lieu.matiere or M.SmoothPlastic
	piece(m, V(74, 1, 66), CFrame.new(0, -5, 0), lieu.mer, if lieu.merNeon then M.Neon else M.SmoothPlastic)
	piece(m, V(42, 4, 34), CFrame.new(0, -2.6, 0), lieu.bord)
	piece(m, V(40, 1, 32), CFrame.new(0, -0.5, 0), lieu.sol, matiere)
	for k = 0, 1 do
		piece(m, V(20, 0.1, 16), CFrame.new(-10 + k * 20, 0.05, -8 + k * 16), lieu.dalle, matiere)
	end
	piece(m, V(40, 0.1, 1.4), CFrame.new(0, 0.12, 12), BLANC)
	for k, t in { 0.12, 0.62, 0.9 } do
		lieu.obstacle(({ -11, 11, 0 })[k], ({ -4, -8, 5 })[k], t, { dossier = m, obstacles = {} })
	end
	m.Parent = miniatures
end
miniatures.Parent = game:GetService("ReplicatedStorage")
monde.Parent = workspace
return Carte
