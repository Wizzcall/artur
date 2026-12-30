-- Six cartes du Nouvel An, la nuit, tout illuminées : une grande plateforme plate, sans aucun obstacle, lignes blanches, décor tout autour.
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
local ROSE, BLEU, OR, VIOLET, NUIT = rgb(240, 44, 128), rgb(50, 130, 255), rgb(255, 206, 70), rgb(140, 80, 240), rgb(30, 30, 84)
local AMPOULES = { rgb(255, 80, 150), rgb(255, 214, 70), rgb(90, 230, 150), rgb(90, 180, 255), rgb(190, 120, 255) }
local LUMIERE = { CanCollide = false, CastShadow = false }
-- L'année fêtée : celle qui arrive en fin d'année, celle qui commence ensuite
local date = os.date("*t")
local ANNEE = tostring(if date.month >= 11 then date.year + 1 else date.year)
local CHIFFRES = {
	["0"] = "111101101101111", ["1"] = "010110010010111", ["2"] = "111001111100111", ["3"] = "111001111001111", ["4"] = "101101111001001",
	["5"] = "111100111001111", ["6"] = "111100111101111", ["7"] = "111001001001001", ["8"] = "111101111101111", ["9"] = "111101111001111",
}
-- Grands chiffres lumineux ; `base` : milieu du bas, lisible depuis -Z local
local function ecrire(parent, base, mot, t)
	for k = 1, #mot do
		local motif, couleur = CHIFFRES[string.sub(mot, k, k)], AMPOULES[(k - 1) % 5 + 1]
		for ligne = 0, 4 do
			for col = 0, 2 do
				if string.sub(motif, ligne * 3 + col + 1, ligne * 3 + col + 1) == "1" then
					local x = ((#mot * 4 - 1) / 2 - (k - 1) * 4 - col - 0.5) * t
					piece(parent, V(t, t, t * 0.7), base * CFrame.new(x, (4.5 - ligne) * t, 0), couleur, M.Neon, LUMIERE)
				end
			end
		end
	end
end
local function ballon(parent, x, y, z, d, couleur)
	piece(parent, V(d, d * 1.15, d), CFrame.new(x, y, z), couleur, nil, { Shape = BOULE, CanCollide = false })
	boule(parent, d, x, y + d * 0.08, z, couleur, nil, { Shape = BOULE, CanCollide = false })
	piece(parent, V(d * 0.18, d * 0.12, d * 0.18), CFrame.new(x, y - d * 0.53, z), couleur, nil, LEGER)
	piece(parent, V(d * 0.03, d * 1.3, d * 0.03), CFrame.new(x, y - d * 1.2, z), BLANC, nil, LEGER)
end
local function fusee(parent, x, y, z, h, couleur, penche)
	local b = CFrame.new(x, y, z) * CFrame.Angles(0, 0, penche or 0)
	local function rond(ht, d, dy, c, m)
		piece(parent, V(ht, d, d) * h, b * CFrame.new(0, dy * h, 0) * DEBOUT, c, m, { Shape = CYL, CanCollide = false })
	end
	piece(parent, V(0.04, 0.6, 0.04) * h, b * CFrame.new(0.12 * h, 0.3 * h, 0), rgb(150, 100, 60), nil, LEGER)
	rond(0.4, 0.22, 0.55, couleur) rond(0.05, 0.235, 0.45, OR) rond(0.05, 0.235, 0.65, OR)
	for k = 0, 4 do
		rond(0.05, 0.27 - k * 0.055, 0.775 + k * 0.045, if k % 2 == 0 then BLANC else couleur)
	end
	rond(0.05, 0.12, 0.325, rgb(255, 170, 60), M.Neon)
end
-- Chapeau pointu à rayures, avec un pompon
local function chapeau(parent, x, y, z, h, a, c)
	for k = 0, 9 do
		cylindre(parent, h * 0.09, h * 0.62 * (1 - k * 0.092), x, y + h * (0.045 + k * 0.09), z, if k % 2 == 0 then a else c, nil, false)
	end
	boule(parent, h * 0.2, x, y + h * 0.95, z, OR, nil, { Shape = BOULE, CanCollide = false })
end
local function cadeau(parent, x, y, z, t, papier, ruban, angle)
	local b = CFrame.new(x, y, z) * CFrame.Angles(0, angle or 0, 0)
	piece(parent, V(t, t * 0.8, t), b * CFrame.new(0, t * 0.4, 0), papier)
	piece(parent, V(t * 0.2, t * 0.83, t * 1.04), b * CFrame.new(0, t * 0.415, 0), ruban)
	piece(parent, V(t * 1.04, t * 0.83, t * 0.2), b * CFrame.new(0, t * 0.415, 0), ruban)
	for _, c in { -1, 1 } do
		piece(parent, V(t * 0.42, t * 0.1, t * 0.24), b * CFrame.new(c * t * 0.2, t * 0.93, 0) * CFrame.Angles(0, 0, c * 0.5), ruban, nil, LEGER)
	end
end
-- Tour de l'horloge : quatre cadrans qui marquent minuit moins cinq
local function horloge(parent, x, y, z, h)
	local b = CFrame.new(x, y, z)
	local function p(sx, sy, sz, cf, c, m)
		return piece(parent, V(sx, sy, sz) * h, b * cf, c, m, { CanCollide = false })
	end
	p(0.24, 0.72, 0.24, CFrame.new(0, 0.36 * h, 0), rgb(214, 160, 110), M.Brick)
	p(0.3, 0.03, 0.3, CFrame.new(0, 0.5 * h, 0), BLANC)
	p(0.28, 0.24, 0.28, CFrame.new(0, 0.64 * h, 0), rgb(234, 186, 130))
	p(0.32, 0.03, 0.32, CFrame.new(0, 0.77 * h, 0), BLANC)
	for k = 0, 4 do
		p(0.27 - k * 0.055, 0.05, 0.27 - k * 0.055, CFrame.new(0, (0.81 + k * 0.05) * h, 0), rgb(56, 74, 160))
	end
	boule(parent, h * 0.05, x, y + h * 1.06, z, OR, M.Neon, { Shape = BOULE, CanCollide = false })
	for a = 0, 3 do
		local f = CFrame.Angles(0, a * PI / 2, 0) * CFrame.new(0, 0.64 * h, -0.142 * h)
		local cadran = p(0.012, 0.21, 0.21, f * CFrame.Angles(0, PI / 2, 0), rgb(255, 244, 200), M.Neon)
		cadran.Shape, cadran.CastShadow = CYL, false
		for k = 0, 11 do
			p(0.012, 0.025, 0.012, f * CFrame.Angles(0, 0, k * PI / 6) * CFrame.new(0, 0.085 * h, -0.004 * h), NUIT)
		end
		p(0.016, 0.06, 0.016, f * CFrame.new(0, 0.028 * h, -0.008 * h), NUIT)
		p(0.012, 0.085, 0.016, f * CFrame.Angles(0, 0, -PI / 6) * CFrame.new(0, 0.04 * h, -0.008 * h), ROSE)
	end
	for k = 0, 3 do -- fenêtres de la tour
		for _, c in { -1, 1 } do
			p(0.05, 0.05, 0.25, CFrame.new(c * 0.05 * h, (0.08 + k * 0.1) * h, 0), rgb(255, 214, 120), M.Neon)
		end
	end
end
-- Maison de ville : fenêtres allumées ; la façade regarde vers -Z local
local function maison(parent, base, l, h, mur)
	local function p(sx, sy, sz, x, y, z, c, m)
		return piece(parent, V(sx, sy, sz), base * CFrame.new(x, y, z), c, m, LEGER)
	end
	p(l, h, l * 0.8, 0, h / 2, 0, mur)
	for k = 0, 3 do
		p(l * (1.06 - k * 0.24), l * 0.1, l * 0.86, 0, h + l * (0.05 + k * 0.1), 0, rgb(70, 66, 130))
	end
	p(l * 0.2, l * 0.36, 0.6, 0, l * 0.18, -l * 0.4, rgb(120, 60, 50))
	for y = l * 0.6, h - l * 0.2, l * 0.42 do
		for c = -1, 1 do
			p(l * 0.17, l * 0.24, 0.6, c * l * 0.3, y, -l * 0.4, rgb(255, 214, 120), M.Neon)
			p(l * 0.22, l * 0.04, 1.4, c * l * 0.3, y - l * 0.14, -l * 0.4, BLANC)
		end
	end
end
local function immeuble(x, y, z, l, h, c)
	piece(decor, V(l, h, l), CFrame.new(x, y + h / 2, z), c, nil, LEGER)
	piece(decor, V(l * 0.6, 5, l * 0.6), CFrame.new(x, y + h + 2, z), c, nil, LEGER)
	for e = 1, 5 do
		piece(decor, V(l * 1.02, 2.2, l * 1.02), CFrame.new(x, y + h * (1 - e * 0.09), z), AMPOULES[(e + math.floor(h)) % 5 + 1], M.Neon, LUMIERE)
	end
end
-- Regarde la piste depuis (x, z)
local function versPiste(x, y, z)
	return CFrame.lookAt(V(x, y, z), V(math.clamp(x, -20, 20), y, math.clamp(z, -90, 90)))
end
-- L'année en lettres géantes, aux deux bouts de la piste
local function annees(y, recul, t)
	for _, s in { -1, 1 } do
		ecrire(decor, versPiste(0, y, (P + C + recul) * s), ANNEE, t)
	end
end
local function bateau(x, z, t, coque)
	local m = Instance.new("Model")
	m.Name = "Flotte"
	m.Parent = decor
	local b = CFrame.new(x, MER, z) * CFrame.Angles(0, hasard(0, 6), 0)
	m.PrimaryPart = piece(m, V(t * 0.4, t * 0.16, t), b * CFrame.new(0, t * 0.06, 0), coque, nil, LEGER)
	piece(m, V(t * 0.42, t * 0.03, t * 1.03), b * CFrame.new(0, t * 0.13, 0), BLANC, nil, LEGER)
	piece(m, V(t * 0.26, t * 0.18, t * 0.34), b * CFrame.new(0, t * 0.22, t * 0.1), BLANC, nil, LEGER)
	piece(m, V(t * 0.27, t * 0.07, t * 0.35), b * CFrame.new(0, t * 0.24, t * 0.1), rgb(255, 214, 120), M.Neon, LUMIERE)
	piece(m, V(t * 0.03, t * 0.6, t * 0.03), b * CFrame.new(0, t * 0.5, 0), BLANC, nil, LEGER)
	for k = 0, 6 do -- guirlande de la proue au mât, du mât à la poupe
		local u = k / 3 - 1
		boule(m, t * 0.045, 0, 0, 0, AMPOULES[k % 5 + 1], M.Neon, { Shape = BOULE, CanCollide = false, CastShadow = false, CFrame = b * CFrame.new(0, t * (0.8 - math.abs(u) * 0.6), u * t * 0.48) })
	end
end
-- Guirlandes lumineuses tout le long de la piste, sur chaque carte
local function guirlandes()
	for _, s in { -1, 1 } do
		local x = (L + 3) * s
		piece(decor, V(0.7, 0.7, 2 * (P + C) + 9), CFrame.new((L + 4.6) * s, 0.2, 0), if s > 0 then ROSE else BLEU, M.Neon, LUMIERE)
		for i = 0, 6 do
			local z = -P - C + 4 + i * 47.3
			cylindre(decor, 12, 1, x, 6, z, NUIT, nil, false)
			cylindre(decor, 0.6, 1.3, x, 4, z, OR, nil, false)
			boule(decor, 2.6, x, 13, z, rgb(255, 236, 170), M.Neon, { Shape = BOULE, CanCollide = false, CastShadow = false })
			if i < 6 then
				for k = 1, 9 do
					local u = k / 10
					boule(decor, 1, x, 12.6 - 16 * u * (1 - u), z + 47.3 * u, AMPOULES[(k + i) % 5 + 1], M.Neon, { Shape = BOULE, CanCollide = false, CastShadow = false })
				end
			end
		end
	end
end

------------------------------------------------ les lieux
local MURS = { rgb(236, 130, 100), rgb(250, 190, 110), rgb(110, 160, 230), rgb(230, 120, 170), rgb(130, 200, 170) }
local LIEUX = {}
LIEUX.GrandePlace = {
	matiere = M.Cobblestone, sol = rgb(134, 146, 206), dalle = rgb(116, 128, 192), bord = rgb(84, 90, 160), mer = rgb(66, 72, 132), heure = 20, voile = OR, bas = -8,
	batir = function()
		for _, s in { -1, 1 } do
			for k = 0, 8 do
				local x, z = (L + 48) * s, -168 + k * 42
				maison(decor, CFrame.lookAt(V(x, -8, z), V(0, -8, z)), 38, 46 + (k * 17) % 30, MURS[(k + s) % 5 + 1])
			end
			for k = 0, 3 do
				maison(decor, CFrame.lookAt(V(-126 + k * 84, -8, (P + C + 150) * s), V(-126 + k * 84, -8, 0)), 46, 60 + (k * 23) % 34, MURS[(k * 2 + s) % 5 + 1])
			end
		end
		horloge(decor, 0, -8, P + C + 80, 130)
		ecrire(decor, versPiste(0, -6, -P - C - 60), ANNEE, 8)
	end,
	mini = function(m)
		horloge(m, 0, 0, -6, 21)
		maison(m, CFrame.new(-14, 0, -8) * CFrame.Angles(0, PI, 0), 9, 10, MURS[1])
		maison(m, CFrame.new(14, 0, -8) * CFrame.Angles(0, PI, 0), 9, 12, MURS[3])
	end,
}
LIEUX.Port = {
	matiere = M.WoodPlanks, eau = 0.15, sol = rgb(214, 156, 104), dalle = rgb(196, 138, 88), bord = rgb(110, 72, 50), mer = rgb(26, 60, 160), heure = 20.5, voile = BLEU,
	batir = function()
		for _, s in { -1, 1 } do
			for k = 0, 4 do -- pontons de lancement
				local x, z = (L + 46) * s, -124 + k * 62
				piece(decor, V(34, 4, 30), CFrame.new(x, MER + 2, z), rgb(150, 100, 66), M.WoodPlanks)
				for q = -1, 1 do
					fusee(decor, x + q * 9, MER + 4, z, 34 + (k + q) % 3 * 6, AMPOULES[(k + q) % 5 + 1], -0.12 * q)
				end
			end
			for k = 0, 5 do
				bateau((L + hasard(90, 210)) * s, -190 + k * 76, hasard(30, 48), MURS[k % 5 + 1])
			end
		end
		annees(MER + 3, 80, 11)
		for _, s in { -1, 1 } do
			piece(decor, V(190, 4, 18), CFrame.new(0, MER + 1, (P + C + 80) * s), rgb(150, 100, 66), M.WoodPlanks)
		end
	end,
	mini = function(m)
		fusee(m, -11, 0, -4, 17, ROSE)
		fusee(m, 0, 0, -8, 21, BLEU)
		fusee(m, 11, 0, -4, 17, OR)
	end,
}
LIEUX.Disco = {
	dalles = { rgb(236, 70, 150), rgb(70, 140, 255), rgb(150, 90, 245), rgb(255, 180, 60), rgb(60, 200, 170) },
	sol = rgb(64, 56, 128), dalle = ROSE, bord = rgb(36, 30, 84), mer = rgb(40, 28, 96), heure = 21, voile = VIOLET,
	batir = function()
		for _, s in { -1, 1 } do
			for k = 0, 4 do -- enceintes géantes
				local b = versPiste((L + 44) * s, MER, -128 + k * 64) * CFrame.new(0, 26, 0)
				piece(decor, V(30, 52, 22), b, rgb(28, 26, 48))
				piece(decor, V(32, 1.4, 22.6), b * CFrame.new(0, 26, 0), AMPOULES[k % 5 + 1], M.Neon, LUMIERE)
				for q, d in { 22, 14 } do
					local f = b * CFrame.new(0, if q == 1 then -10 else 13, -11) * CFrame.Angles(0, PI / 2, 0)
					piece(decor, V(1, d, d), f, AMPOULES[(k + q) % 5 + 1], M.Neon, { Shape = CYL, CanCollide = false, CastShadow = false })
					piece(decor, V(1.6, d * 0.86, d * 0.86), f, rgb(60, 58, 90), nil, { Shape = CYL, CanCollide = false })
					piece(decor, V(2.4, d * 0.3, d * 0.3), f, rgb(200, 204, 230), nil, { Shape = CYL, CanCollide = false })
				end
			end
			for k = 0, 6 do -- faisceaux des projecteurs
				piece(decor, V(3, 150, 3), CFrame.new((L + 110) * s, 40, -180 + k * 60) * CFrame.Angles(0.25 * math.sin(k * 2), 0, 0.3 * s), AMPOULES[k % 5 + 1], M.Neon, { CanCollide = false, CastShadow = false, Transparency = 0.6 })
			end
			-- Boule à facettes
			local z = (P + C + 90) * s
			boule(decor, 74, 0, 58, z, rgb(210, 216, 240), M.Metal, { Shape = BOULE, CanCollide = false, Reflectance = 0.3 })
			for i = 1, 5 do
				local lat = -PI / 2 + i * PI / 6
				for k = 0, 11 do
					local a = k * PI / 6 + i * 0.2
					local dir = V(math.cos(lat) * math.cos(a), math.sin(lat), math.cos(lat) * math.sin(a))
					local c = V(0, 58, z) + dir * 37
					piece(decor, V(7, 7, 1), CFrame.lookAt(c, c + dir), if (i + k) % 3 == 0 then AMPOULES[(i + k) % 5 + 1] else BLANC, M.Neon, LUMIERE)
				end
			end
			piece(decor, V(1.5, 120, 1.5), CFrame.new(0, 155, z), BLANC, nil, LEGER)
		end
	end,
	mini = function(m)
		boule(m, 13, 0, 12, -5, rgb(210, 216, 240), nil)
		for i = 1, 4 do
			for k = 0, 9 do
				local lat, a = -PI / 2 + i * PI / 5, k * PI / 5
				local dir = V(math.cos(lat) * math.cos(a), math.sin(lat), math.cos(lat) * math.sin(a))
				local c = V(0, 12, -5) + dir * 6.4
				piece(m, V(2, 2, 0.4), CFrame.lookAt(c, c + dir), AMPOULES[(i + k) % 5 + 1], M.Neon)
			end
		end
		for _, x in { -14, 14 } do
			piece(m, V(7, 12, 6), CFrame.new(x, 6, -6), rgb(28, 26, 48))
			piece(m, V(0.6, 5, 5), CFrame.new(x, 4, -2.8) * CFrame.Angles(0, PI / 2, 0), ROSE, M.Neon, { Shape = CYL })
		end
	end,
}
LIEUX.Ballons = {
	sol = rgb(255, 214, 236), dalle = rgb(246, 188, 224), bord = OR, mer = rgb(150, 110, 210), heure = 18, voile = rgb(255, 130, 200), bas = -60,
	batir = function()
		for k = 1, 34 do
			local x, z = autour(26, 150)
			ballon(decor, x, hasard(-10, 60), z, hasard(14, 30), AMPOULES[k % 5 + 1])
		end
		for k = 1, 26 do -- nuages
			local x, z = autour(50, 200)
			local d = hasard(34, 70)
			for q = -1, 1 do
				piece(decor, V(d, d * (0.6 - math.abs(q) * 0.15), d * 0.9), CFrame.new(x + q * d * 0.6, -44 + d * 0.1, z), rgb(255, 232, 250), nil, { CanCollide = false, CastShadow = false, Transparency = 0.1, Shape = BOULE })
			end
		end
		annees(-4, 60, 10)
		for _, s in { -1, 1 } do -- ballons attachés aux chiffres
			for k = 0, 5 do
				ballon(decor, -70 + k * 28, 74 + k % 2 * 14, (P + C + 60) * s, 20, AMPOULES[k % 5 + 1])
			end
		end
	end,
	mini = function(m)
		for k, b in { { -12, 13, -5, 8 }, { 0, 17, -9, 9 }, { 12, 12, -4, 8 }, { -4, 9, 2, 6 } } do
			ballon(m, b[1], b[2], b[3], b[4], AMPOULES[k])
		end
	end,
}
LIEUX.Toits = {
	matiere = M.Concrete, sol = rgb(98, 112, 186), dalle = rgb(84, 98, 172), bord = rgb(166, 74, 100), mer = rgb(40, 42, 100), heure = 20.5, voile = rgb(120, 220, 255), bas = -100,
	batir = function()
		-- La piste est le toit d'une tour ; les immeubles officiels Roblox l'entourent
		piece(decor, V(2 * L + 4, 96, 2 * (P + C) + 4), CFrame.new(0, -54, 0), rgb(150, 70, 96), M.Brick)
		for y = -14, -96, -12 do
			piece(decor, V(2 * L + 6, 1.4, 2 * (P + C) + 6), CFrame.new(0, y, 0), rgb(255, 214, 120), M.Neon, LUMIERE)
		end
		local n = 0
		for _, s in { -1, 1 } do
			for k = 0, 3 do
				n += 1
				local source = MODELES[({ "K", "B", "F", "G", "A" })[n % 5 + 1]]
				local t = source:GetAttribute("Taille")
				local haut = hasard(-24, 10)
				local base = CFrame.new((L + 62) * s, haut - t.Y, -130 + k * 88) * CFrame.Angles(0, PI / 2 * s, 0)
				for _, p in source:GetChildren() do
					local q = p:Clone()
					q.CFrame = base * p.CFrame
					q.Parent = decor
				end
				for q = 0, 2 do
					fusee(decor, (L + 54 + q * 8) * s, haut, -130 + k * 88, 24, AMPOULES[(n + q) % 5 + 1])
				end
			end
		end
		for k = 1, 46 do -- la ville au loin
			local x, z = autour(170, 240)
			immeuble(x, -100, z, hasard(24, 46), hasard(80, 230), ({ rgb(54, 62, 140), rgb(84, 56, 130), rgb(40, 50, 110), rgb(110, 62, 120) })[k % 4 + 1])
		end
		for _, s in { -1, 1 } do -- l'année posée sur le toit d'en face
			piece(decor, V(210, 90, 50), CFrame.new(0, -55, (P + C + 90) * s), rgb(60, 60, 130))
		end
		annees(-10, 90, 12)
	end,
	mini = function(m)
		for k, h in { 14, 20, 12 } do
			piece(m, V(8, h, 8), CFrame.new(-24 + k * 12, h / 2, -7), ({ rgb(54, 62, 140), rgb(84, 56, 130), rgb(110, 62, 120) })[k])
			for e = 1, 3 do
				piece(m, V(8.2, 0.8, 8.2), CFrame.new(-24 + k * 12, h - e * 2.8, -7), AMPOULES[(k + e) % 5 + 1], M.Neon)
			end
		end
	end,
}
LIEUX.Gateau = {
	sol = rgb(255, 240, 216), dalle = rgb(255, 224, 200), bord = rgb(240, 110, 160), mer = rgb(116, 60, 170), heure = 18.6, voile = ROSE,
	batir = function()
		for _, s in { -1, 1 } do
			for k = 0, 11 do -- coulures de glaçage le long du gâteau
				cylindre(decor, 9 + k % 3 * 2, 13, (L + 4) * s, -7 - k % 3, -140 + k * 25.4, BLANC, nil, false)
			end
			for k = 0, 5 do -- bougies géantes
				local x, z, h = (L + 32) * s, -125 + k * 50, 46 + k % 2 * 12
				for q = 0, 5 do
					cylindre(decor, h / 6, 8, x, MER + h * (q + 0.5) / 6, z, if q % 2 == 0 then AMPOULES[k % 5 + 1] else BLANC, nil, false)
				end
				piece(decor, V(6, 11, 6), CFrame.new(x, MER + h + 6, z), rgb(255, 170, 50), M.Neon, { Shape = BOULE, CanCollide = false, CastShadow = false })
				boule(decor, 7.5, x, MER + h + 5, z, rgb(255, 210, 90), M.Neon, { Shape = BOULE, CanCollide = false, CastShadow = false })
			end
			for k = 0, 3 do
				chapeau(decor, (L + 82) * s, MER, -126 + k * 84, 66, AMPOULES[(k + 2) % 5 + 1], AMPOULES[k % 5 + 1])
				cadeau(decor, (L + 72) * s, MER, -84 + k * 84, 26, AMPOULES[(k + 1) % 5 + 1], BLANC, k)
			end
		end
		annees(MER + 2, 70, 11)
	end,
	mini = function(m)
		chapeau(m, -11, 0, -5, 15, ROSE, OR)
		cadeau(m, 1, 0, 2, 7, BLEU, BLANC, 0.4)
		for q = 0, 5 do
			cylindre(m, 2.4, 3, 12, 1.2 + q * 2.4, -5, if q % 2 == 0 then VIOLET else BLANC)
		end
		boule(m, 3.4, 12, 16, -5, rgb(255, 190, 70), M.Neon)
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
	for i, p in dalles do
		p.Color, p.Material = if lieu.dalles then lieu.dalles[i % #lieu.dalles + 1] else lieu.dalle, matiere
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
