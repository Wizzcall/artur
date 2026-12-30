-- Six cartes de Noël : une grande plateforme plate, sans aucun obstacle, lignes blanches, décor tout autour.
-- La piste est identique partout ; chaque lieu a son sol, son horizon et sa lumière.
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Lighting = game:GetService("Lighting")
local MODELES = game:GetService("ServerStorage"):WaitForChild("Modeles")
local L, P, C = Config.DemiLargeur, Config.DemiLongueur, Config.ProfondeurCamp
local rgb, M, PI = Color3.fromRGB, Enum.Material, math.pi
local BOULE, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
local DEBOUT = CFrame.Angles(0, 0, PI / 2)
local BLANC = rgb(255, 255, 255)
local Carte = { Barrieres = {} }
local alea = Random.new()
local terrain = workspace.Terrain

local monde = Instance.new("Model")
monde.Name = "Piste"
local decor, dalles = nil, {}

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
local ROUGE, VERT, OR = rgb(222, 36, 48), rgb(24, 140, 72), rgb(255, 206, 70)
local AMPOULES = { rgb(255, 60, 60), rgb(255, 214, 70), rgb(70, 220, 110), rgb(80, 170, 255), rgb(255, 120, 220) }
-- Sapin : étages en disques, bordés de neige, boules lumineuses et étoile
local function sapin(parent, x, y, z, h, allume)
	cylindre(parent, h * 0.16, h * 0.1, x, y + h * 0.07, z, rgb(110, 70, 44), nil, false)
	local n = 0
	for etage = 0, 2 do
		for k = 0, 2 do
			local d = h * (0.62 - etage * 0.16) * (1 - k * 0.27)
			local base = y + h * (0.15 + etage * 0.25 + k * 0.085)
			cylindre(parent, h * 0.087, d, x, base + h * 0.043, z, if k == 0 then rgb(20, 118, 62) else rgb(26, 138, 72), nil, false)
			if k > 0 then
				cylindre(parent, h * 0.014, d * 1.05, x, base + h * 0.004, z, BLANC, nil, false)
			end
		end
		if allume then
			local d = h * (0.62 - etage * 0.16) / 2
			for a = 0, 6 - etage do
				n += 1
				local t = (a + etage * 0.4) * 2 * PI / (7 - etage)
				boule(parent, h * 0.045, x + math.cos(t) * d, y + h * (0.17 + etage * 0.25), z + math.sin(t) * d, AMPOULES[n % 5 + 1], M.Neon, { Shape = BOULE, CanCollide = false, CastShadow = false })
			end
		end
	end
	if allume then
		for k = 0, 2 do
			piece(parent, V(h * 0.09, h * 0.09, h * 0.03), CFrame.new(x, y + h * 0.94, z) * CFrame.Angles(0, 0, k * PI / 6), OR, M.Neon, LEGER)
		end
	end
end
local function cadeau(parent, x, y, z, t, papier, ruban, angle)
	local b = CFrame.new(x, y, z) * CFrame.Angles(0, angle or 0, 0)
	piece(parent, V(t, t * 0.8, t), b * CFrame.new(0, t * 0.4, 0), papier)
	piece(parent, V(t * 1.08, t * 0.18, t * 1.08), b * CFrame.new(0, t * 0.82, 0), papier)
	piece(parent, V(t * 0.2, t * 0.93, t * 1.1), b * CFrame.new(0, t * 0.46, 0), ruban)
	piece(parent, V(t * 1.1, t * 0.93, t * 0.2), b * CFrame.new(0, t * 0.46, 0), ruban)
	for _, c in { -1, 1 } do
		piece(parent, V(t * 0.42, t * 0.1, t * 0.24), b * CFrame.new(c * t * 0.2, t * 1.03, 0) * CFrame.Angles(0, 0, c * 0.5), ruban, nil, LEGER)
	end
	boule(parent, t * 0.18, x, y + t * 0.96, z, ruban)
end
local function canne(parent, x, y, z, h, angle)
	local b, d = CFrame.new(x, y, z) * CFrame.Angles(0, angle or 0, 0), h * 0.11
	for k = 0, 8 do
		piece(parent, V(h * 0.085, d, d), b * CFrame.new(0, h * (0.04 + k * 0.083), 0) * DEBOUT, if k % 2 == 0 then ROUGE else BLANC, nil, { Shape = CYL, CanCollide = false })
	end
	for k = 0, 8 do
		local a = k * PI / 8
		piece(parent, V(d, d, d) * 1.02, b * CFrame.new(h * 0.17 - math.cos(a) * h * 0.17, h * 0.75 + math.sin(a) * h * 0.17, 0), if k % 2 == 1 then ROUGE else BLANC, nil, { Shape = BOULE, CanCollide = false })
	end
end
local function bonhomme(parent, x, y, z, h, vers)
	local b = CFrame.new(x, y, z) * CFrame.Angles(0, vers or 0, 0)
	local function b3(t, px, py, pz, c)
		piece(parent, V(t, t, t) * h, b * CFrame.new(px * h, py * h, pz * h), c, nil, { Shape = BOULE, CanCollide = false })
	end
	b3(0.52, 0, 0.22, 0, BLANC) b3(0.38, 0, 0.56, 0, BLANC) b3(0.28, 0, 0.82, 0, BLANC)
	b3(0.04, -0.06, 0.86, -0.125, rgb(20, 24, 34)) b3(0.04, 0.06, 0.86, -0.125, rgb(20, 24, 34))
	b3(0.045, 0, 0.58, -0.18, ROUGE) b3(0.045, 0, 0.48, -0.18, ROUGE)
	piece(parent, V(0.04, 0.04, 0.16) * h, b * CFrame.new(0, 0.81 * h, -0.2 * h), rgb(255, 130, 30), nil, LEGER)
	piece(parent, V(0.07, 0.32, 0.32) * h, b * CFrame.new(0, 0.7 * h, 0) * DEBOUT, ROUGE, nil, { Shape = CYL, CanCollide = false })
	piece(parent, V(0.03, 0.36, 0.36) * h, b * CFrame.new(0, 0.94 * h, 0) * DEBOUT, rgb(30, 34, 46), nil, { Shape = CYL, CanCollide = false })
	piece(parent, V(0.18, 0.23, 0.23) * h, b * CFrame.new(0, 1.03 * h, 0) * DEBOUT, rgb(30, 34, 46), nil, { Shape = CYL, CanCollide = false })
end
-- Chalet : toit enneigé, fenêtres éclairées, porte et cheminée ; la façade regarde vers -Z local
local function chalet(parent, base, t, mur)
	local function p(sx, sy, sz, x, y, z, c, m, a)
		return piece(parent, V(sx, sy, sz) * t, base * CFrame.new(x * t, y * t, z * t) * CFrame.Angles(0, 0, a or 0), c, m, { CanCollide = false })
	end
	p(1, 0.62, 0.9, 0, 0.31, 0, mur, M.WoodPlanks)
	for _, c in { -1, 1 } do
		p(0.78, 0.07, 1.08, c * 0.3, 0.83, 0, rgb(120, 60, 44), M.WoodPlanks, -c * 0.76)
		p(0.8, 0.09, 1.12, c * 0.32, 0.9, 0, BLANC, nil, -c * 0.76)
		p(0.2, 0.2, 0.03, c * 0.3, 0.36, -0.455, OR, M.Neon)
		p(0.25, 0.035, 0.05, c * 0.3, 0.25, -0.46, BLANC)
		for k = 0, 4 do -- guirlande le long du toit
			local q = p(0.045, 0.045, 0.045, c * (0.08 + k * 0.12), 1.04 - k * 0.114, -0.575, AMPOULES[(k + c) % 5 + 1], M.Neon)
			q.Shape, q.CastShadow = BOULE, false
		end
	end
	for k = 0, 3 do -- pignon
		p(0.86 - k * 0.22, 0.115, 0.88, 0, 0.67 + k * 0.11, 0, mur, M.WoodPlanks)
	end
	p(0.22, 0.4, 0.04, 0, 0.2, -0.46, rgb(150, 34, 40), M.WoodPlanks)
	p(0.16, 0.36, 0.16, 0.28, 1.04, 0.18, rgb(166, 78, 64), M.Brick)
	p(0.2, 0.06, 0.2, 0.28, 1.24, 0.18, BLANC)
end
-- Regarde la piste depuis (x, z)
local function versPiste(x, y, z)
	return CFrame.lookAt(V(x, y, z), V(math.clamp(x, -20, 20), y, math.clamp(z, -90, 90)))
end
local function ilot(x, z, d)
	cylindre(decor, 6, d * 1.06, x, MER + 1, z, rgb(170, 214, 244), nil, false)
	cylindre(decor, 5, d, x, MER + 5, z, BLANC, M.Snow, false)
	return MER + 7.5
end
local function traineau(x, y, z, angle)
	local m = Instance.new("Model")
	m.Name = "Flotte"
	m.Parent = decor
	local b = CFrame.new(x, y, z) * CFrame.Angles(0, angle, 0)
	m.PrimaryPart = piece(m, V(7, 4, 12), b, ROUGE)
	piece(m, V(7.4, 6, 2), b * CFrame.new(0, 2, 6), ROUGE)
	piece(m, V(7.8, 0.7, 12.4), b * CFrame.new(0, 2.2, 0), OR)
	for _, c in { -1, 1 } do
		piece(m, V(0.5, 0.5, 17), b * CFrame.new(c * 3.2, -3.4, -1), OR)
	end
	boule(m, 7, x, y + 4, z, rgb(150, 92, 54))
	for k = 0, 3 do -- quatre rennes
		local q = b * CFrame.new((k % 2 * 2 - 1) * 3, -0.5, -14 - math.floor(k / 2) * 9)
		piece(m, V(2.2, 2.6, 5), q, rgb(160, 104, 66))
		piece(m, V(1.6, 3, 1.6), q * CFrame.new(0, 2, -2.6), rgb(160, 104, 66))
		piece(m, V(1.8, 1.7, 2.8), q * CFrame.new(0, 3.8, -3.4), rgb(176, 118, 76))
		piece(m, V(0.8, 0.8, 0.8), q * CFrame.new(0, 3.8, -5), if k == 3 then rgb(255, 40, 40) else rgb(50, 34, 28), if k == 3 then M.Neon else nil, { Shape = BOULE })
		for _, c in { -1, 1 } do
			piece(m, V(0.35, 2.4, 0.35), q * CFrame.new(c * 0.8, 5.6, -2.8) * CFrame.Angles(0, 0, -c * 0.5), rgb(228, 200, 160))
			for _, d in { -1.6, 1.6 } do
				piece(m, V(0.6, 2.8, 0.6), q * CFrame.new(c * 0.7, -2.4, d), rgb(130, 82, 52))
			end
		end
	end
end
-- Guirlandes lumineuses tout le long de la piste, sur chaque carte
local function guirlandes()
	for _, s in { -1, 1 } do
		local x = (L + 3) * s
		for i = 0, 6 do
			local z = -P - C + 4 + i * 47.3
			for k = 0, 5 do
				cylindre(decor, 2, 1.2, x, 1 + k * 2, z, if k % 2 == 0 then ROUGE else BLANC, nil, false)
			end
			boule(decor, 2.4, x, 13, z, OR)
			if i < 6 then
				for k = 1, 9 do
					local u = k / 10
					boule(decor, 0.95, x, 12.6 - 16 * u * (1 - u), z + 47.3 * u, AMPOULES[(k + i) % 5 + 1], M.Neon, { Shape = BOULE, CanCollide = false, CastShadow = false })
				end
			end
		end
	end
end

------------------------------------------------ les lieux
local PAPIERS = { { ROUGE, OR }, { VERT, BLANC }, { rgb(50, 130, 240), BLANC }, { BLANC, ROUGE }, { rgb(160, 80, 220), OR } }
local LIEUX = {}
LIEUX.Village = {
	matiere = M.Snow, eau = 0.25, sol = rgb(238, 246, 255), dalle = rgb(222, 236, 252), bord = rgb(150, 200, 240), mer = rgb(40, 140, 220), heure = 15.5, voile = ROUGE,
	batir = function()
		for _, s in { -1, 1 } do
			for k = 0, 5 do
				local x, z = (L + 46 + (k % 2) * 16) * s, -145 + k * 58
				local y = ilot(x, z, 52)
				chalet(decor, versPiste(x, y, z), 22, ({ rgb(196, 110, 66), rgb(206, 62, 58), rgb(70, 130, 90) })[k % 3 + 1])
				sapin(decor, x + 4 * s, y, z + 20, 22, k % 2 == 0)
			end
		end
		local y = ilot(0, P + C + 80, 110)
		sapin(decor, 0, y, P + C + 80, 88, true)
		for k = 0, 7 do
			local a = k * PI / 4
			cadeau(decor, math.cos(a) * 32, y, P + C + 80 + math.sin(a) * 32, 8, PAPIERS[k % 5 + 1][1], PAPIERS[k % 5 + 1][2], a)
		end
		ilot(0, -P - C - 60, 70)
		bonhomme(decor, 0, MER + 7.5, -P - C - 60, 34, PI)
	end,
	mini = function(m)
		chalet(m, CFrame.new(-8, 0, -4) * CFrame.Angles(0, PI, 0), 13, rgb(206, 62, 58))
		sapin(m, 11, 0, -6, 19, true)
	end,
}
LIEUX.PoleNord = {
	matiere = M.Ice, eau = 0.2, sol = rgb(196, 232, 255), dalle = rgb(176, 222, 255), bord = rgb(110, 184, 240), mer = rgb(16, 96, 196), heure = 12.5, voile = rgb(90, 160, 255),
	batir = function()
		for k = 1, 20 do
			local x, z = autour(66, 230)
			local t = hasard(16, 54)
			piece(decor, V(t, t * 0.9, t * 0.8), CFrame.new(x, MER + t * 0.12, z) * CFrame.Angles(hasard(-0.3, 0.3), hasard(0, 3), hasard(-0.35, 0.35)), if k % 3 == 0 then rgb(150, 214, 255) else rgb(240, 250, 255))
			piece(decor, V(t * 1.7, 2.4, t * 1.5), CFrame.new(x, MER + 0.6, z) * CFrame.Angles(0, hasard(0, 3), 0), rgb(228, 246, 255))
		end
		for _, s in { -1, 1 } do
			for k = 0, 2 do
				local x, z = (L + 40) * s, -95 + k * 95
				local y = ilot(x, z, 44)
				if (k + s) % 2 == 0 then
					bonhomme(decor, x, y, z, 26, -PI / 2 * s)
				else -- igloo
					boule(decor, 32, x, y - 1, z, rgb(238, 248, 255))
					piece(decor, V(12, 12, 12), CFrame.new(x - 14 * s, y + 1, z) * CFrame.Angles(0, 0, 0), rgb(222, 240, 255), nil, { Shape = CYL })
					piece(decor, V(12.6, 8, 8), CFrame.new(x - 14 * s, y + 1, z), rgb(40, 70, 120), nil, { Shape = CYL })
				end
			end
		end
		local y = ilot(0, P + C + 60, 60) -- le poteau du pôle
		for k = 0, 9 do
			cylindre(decor, 5, 5, 0, y + 2.5 + k * 5, P + C + 60, if k % 2 == 0 then ROUGE else BLANC, nil, false)
		end
		boule(decor, 13, 0, y + 55, P + C + 60, OR)
		traineau(-30, 58, 150, 0.9)
	end,
	mini = function(m)
		bonhomme(m, -9, 0, -3, 15, PI)
		for k = 0, 5 do
			cylindre(m, 2.4, 2.2, 10, 1.2 + k * 2.4, -5, if k % 2 == 0 then ROUGE else BLANC)
		end
		boule(m, 4.5, 10, 16, -5, OR)
	end,
}
LIEUX.Cadeaux = {
	sol = rgb(204, 38, 52), dalle = rgb(188, 28, 44), bord = OR, mer = rgb(20, 116, 66), heure = 14, voile = OR,
	batir = function()
		for k = 1, 26 do
			local x, z = autour(24, 170)
			local t, c = hasard(22, 60), PAPIERS[k % 5 + 1]
			cadeau(decor, x + math.sign(x) * t * 0.5, MER, z + (if math.abs(x) < L + 24 then math.sign(z) * t * 0.5 else 0), t, c[1], c[2], hasard(0, 1.5))
		end
		for _, s in { -1, 1 } do
			for k = 0, 3 do
				canne(decor, (L + 26) * s, MER, -120 + k * 80, 48, if s > 0 then PI else 0)
			end
		end
	end,
	mini = function(m)
		cadeau(m, -9, 0, -5, 11, VERT, BLANC, 0.3)
		cadeau(m, 9, 0, -6, 9, rgb(50, 130, 240), OR, -0.4)
		cadeau(m, 1, 0, 4, 6, BLANC, ROUGE, 0.7)
	end,
}
LIEUX.SucreOrge = {
	eau = 0.1, sol = rgb(255, 206, 222), dalle = rgb(255, 238, 244), bord = rgb(150, 86, 52), mer = rgb(255, 130, 176), heure = 13.5, voile = rgb(255, 120, 170),
	batir = function()
		for _, s in { -1, 1 } do
			for k = 0, 6 do
				canne(decor, (L + 28) * s, MER, -138 + k * 46, 56, if s > 0 then PI else 0)
			end
			for k = 0, 2 do -- maisons en pain d'épices
				local x, z = (L + 82) * s, -100 + k * 100
				local y = ilot(x, z, 60)
				chalet(decor, versPiste(x, y, z), 34, rgb(184, 110, 60))
			end
		end
		for k = 1, 9 do -- cupcakes de Noël
			local x, z = autour(95, 190)
			local d = hasard(46, 84)
			boule(decor, d, x, MER, z, ({ ROUGE, VERT, rgb(176, 110, 66) })[k % 3 + 1])
			boule(decor, d * 0.62, x, MER + d * 0.34, z, BLANC)
			boule(decor, d * 0.16, x, MER + d * 0.7, z, ROUGE)
		end
	end,
	mini = function(m)
		canne(m, -13, 0, -4, 18)
		chalet(m, CFrame.new(8, 0, -5) * CFrame.Angles(0, PI, 0), 12, rgb(184, 110, 60))
	end,
}
LIEUX.Sapins = {
	matiere = M.Snow, eau = 0.15, sol = rgb(206, 222, 250), dalle = rgb(190, 210, 244), bord = rgb(84, 110, 170), mer = rgb(28, 50, 120), heure = 18.2, voile = VERT,
	batir = function()
		for _, s in { -1, 1 } do
			for k = 0, 4 do
				ilot((L + 52) * s, -130 + k * 65, 74)
			end
			for k = 0, 9 do
				sapin(decor, (L + 30 + (k % 3) * 18) * s, MER + 7.5, -144 + k * 32, 34 + (k * 7) % 20, k % 2 == 0)
			end
			ilot(0, (P + C + 60) * s, 90)
			sapin(decor, 0, MER + 7.5, (P + C + 60) * s, 70, true)
			sapin(decor, -26, MER + 7.5, (P + C + 56) * s, 40, false)
			sapin(decor, 26, MER + 7.5, (P + C + 56) * s, 44, false)
		end
		boule(decor, 46, -150, 190, 330, rgb(255, 250, 226), M.Neon, { Shape = BOULE, CanCollide = false, CastShadow = false }) -- la lune
		traineau(60, 84, 170, 1.1)
	end,
	mini = function(m)
		sapin(m, -11, 0, -5, 17, true)
		sapin(m, 1, 0, -9, 22, true)
		sapin(m, 12, 0, -3, 15, false)
	end,
}
LIEUX.Toits = {
	matiere = M.Snow, sol = rgb(232, 240, 252), dalle = rgb(214, 228, 248), bord = rgb(150, 60, 58), mer = rgb(108, 124, 160), heure = 17.2, voile = rgb(120, 220, 255), bas = -100,
	batir = function()
		-- La piste est le toit d'une tour ; les immeubles officiels Roblox l'entourent, couverts de neige
		piece(decor, V(2 * L + 4, 96, 2 * (P + C) + 4), CFrame.new(0, -54, 0), rgb(166, 74, 66), M.Brick)
		for y = -14, -96, -12 do
			piece(decor, V(2 * L + 6, 1.4, 2 * (P + C) + 6), CFrame.new(0, y, 0), BLANC)
		end
		local n = 0
		for _, s in { -1, 1 } do
			for k = 0, 3 do
				n += 1
				local source = MODELES[({ "K", "B", "F", "G", "A" })[n % 5 + 1]]
				local t = source:GetAttribute("Taille")
				local haut = hasard(-24, 14)
				local base = CFrame.new((L + 62) * s, haut - t.Y, -130 + k * 88) * CFrame.Angles(0, PI / 2 * s, 0)
				for _, p in source:GetChildren() do
					local q = p:Clone()
					q.CFrame = base * p.CFrame
					q.Parent = decor
				end
				piece(decor, V(t.X, 2, t.Z), base * CFrame.new(0, t.Y + 0.8, 0), BLANC, M.Snow)
				sapin(decor, (L + 62) * s, haut + 1.6, -130 + k * 88, 24, true)
			end
		end
		for k = 1, 40 do -- la ville au loin, fenêtres allumées
			local x, z = autour(150, 260)
			local h, c = hasard(60, 210), ({ rgb(66, 104, 176), rgb(186, 84, 76), rgb(110, 126, 176), rgb(214, 150, 96), rgb(86, 84, 148) })[k % 5 + 1]
			local l = hasard(22, 44)
			piece(decor, V(l, h, l), CFrame.new(x, -100 + h / 2, z), c)
			piece(decor, V(l * 1.05, 4, l * 1.05), CFrame.new(x, -98 + h, z), BLANC)
			for e = 1, 3 do
				piece(decor, V(l * 1.02, 2.4, l * 1.02), CFrame.new(x, -100 + h * (1 - e * 0.13), z), rgb(255, 214, 120), M.Neon, LEGER)
			end
		end
		traineau(0, 66, 175, 1.3)
	end,
	mini = function(m)
		for k, x in { -11, 9 } do -- cheminées
			piece(m, V(6, 9, 6), CFrame.new(x, 4.5, -5), rgb(166, 74, 66), M.Brick)
			piece(m, V(7.4, 1.6, 7.4), CFrame.new(x, 9.6, -5), BLANC)
		end
		cadeau(m, 0, 0, 3, 6, ROUGE, OR, 0.4)
	end,
}

------------------------------------------------ service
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
	guirlandes()
	decor.Parent = monde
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
	lieu.mini(m)
	m.Parent = miniatures
end
miniatures.Parent = game:GetService("ReplicatedStorage")
monde.Parent = workspace
return Carte
