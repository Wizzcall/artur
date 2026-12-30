-- L'autre côté du coin : le couloir sans fin, le pays de papier d'Emma, et la veillée.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan = require(Shared:WaitForChild("Plan"))
local Carte = require(script.Parent:WaitForChild("Carte"))

local o = Carte.outils
local bloc, fantome, boule, cylindre, modele, placer, coque = o.bloc, o.fantome, o.boule, o.cylindre, o.modele, o.placer, o.coque
local M = Enum.Material
local rgb = Color3.fromRGB
local NOIR, PAPIER, ENCRE, ROUGE = rgb(8, 7, 9), rgb(196, 188, 168), rgb(20, 18, 24), rgb(140, 22, 20)
local X = -400

local Envers = {}
Envers.SIGNES = { "Soleil", "Lune", "Étoile" }

local function lueur(x, y, z, couleur, portee, force, ombres)
	local p = fantome(bloc("Lueur", x, y, z, 0.2, 0.2, 0.2, couleur))
	p.Transparency = 1
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = couleur, portee, force, ombres or false
	l.Parent = p
	return l, p
end

-- Dessine au crayon sur une feuille géante. Repère : (0,0) au centre, unités libres, face vers +Z.
local function trait(cf, x0, y0, x1, y1, ep, couleur)
	local dx, dy = x1 - x0, y1 - y0
	local q = fantome(bloc("Trait", 0, 0, 0, math.sqrt(dx * dx + dy * dy) + ep, ep, 0.06, couleur, M.SmoothPlastic))
	q.CFrame = cf * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, 0.05) * CFrame.Angles(0, 0, math.atan2(dy, dx))
	q.CastShadow = false
end
local function rond(cf, x, y, r, ep, couleur, n)
	n = n or 11
	for i = 0, n - 1 do
		local a, b = i / n * 6.283, (i + 1) / n * 6.283
		local t = 1 + (i * 7 % 3 - 1) * 0.05 -- main d'enfant : jamais bien rond
		trait(cf, x + math.cos(a) * r * t, y + math.sin(a) * r, x + math.cos(b) * r, y + math.sin(b) * r * t, ep, couleur)
	end
end
local DESSINS = {}
function DESSINS.Dame(cf, e) -- la très grande dame aux oreilles
	rond(cf, 0, 3 * e, 0.9 * e, 0.12 * e, ENCRE)
	for _, s in { -1, 1 } do
		rond(cf, s * 0.35 * e, 3.1 * e, 0.2 * e, 0.14 * e, ENCRE, 7)
		trait(cf, s * 0.4 * e, 3.8 * e, s * 0.75 * e, 5.4 * e, 0.14 * e, ENCRE)
		trait(cf, s * 0.75 * e, 5.4 * e, s * 0.8 * e, 3.6 * e, 0.12 * e, ENCRE)
		trait(cf, s * 0.6 * e, 1.6 * e, s * 2.5 * e, -1.7 * e, 0.14 * e, ENCRE)
		for i = -1, 1 do
			trait(cf, s * 2.5 * e, -1.7 * e, s * (2.6 + i * 0.35) * e, -2.7 * e, 0.09 * e, ROUGE)
		end
		trait(cf, s * 0.4 * e, -2 * e, s * 0.6 * e, -5 * e, 0.14 * e, ENCRE)
	end
	for i = 0, 5 do
		trait(cf, (-0.5 + i * 0.2) * e, 2.6 * e, (-0.4 + i * 0.2) * e, 2.35 * e, 0.07 * e, ROUGE)
		trait(cf, (-0.6 + i * 0.05) * e, (2 - i * 0.7) * e, (0.6 - i * 0.05) * e, (1.7 - i * 0.7) * e, 0.1 * e, ROUGE)
	end
end
function DESSINS.Enfant(cf, e)
	rond(cf, 0, 1.2 * e, 0.7 * e, 0.1 * e, ENCRE)
	trait(cf, -0.3 * e, 1 * e, 0.3 * e, 1 * e, 0.08 * e, ROUGE)
	for _, s in { -1, 1 } do
		trait(cf, 0, 0.5 * e, s * 1 * e, -1.7 * e, 0.1 * e, rgb(150, 74, 96))
		trait(cf, 0, 0, s * 1.4 * e, 0.4 * e, 0.09 * e, ENCRE)
		trait(cf, s * 0.4 * e, -1.7 * e, s * 0.45 * e, -2.8 * e, 0.09 * e, ENCRE)
		boule(fantome(bloc("Oeil", 0, 0, 0, 0.14 * e, 0.18 * e, 0.08, ENCRE, M.SmoothPlastic))).CFrame = cf * CFrame.new(s * 0.25 * e, 1.4 * e, 0.05)
	end
	trait(cf, -1 * e, -1.7 * e, 1 * e, -1.7 * e, 0.1 * e, rgb(150, 74, 96))
end
function DESSINS.Maison(cf, e)
	trait(cf, -2 * e, -2 * e, -2 * e, 1 * e, 0.12 * e, ENCRE)
	trait(cf, 2 * e, -2 * e, 2 * e, 1 * e, 0.12 * e, ENCRE)
	trait(cf, -2 * e, -2 * e, 2 * e, -2 * e, 0.12 * e, ENCRE)
	trait(cf, -2.4 * e, 1 * e, 0, 3 * e, 0.14 * e, ROUGE)
	trait(cf, 2.4 * e, 1 * e, 0, 3 * e, 0.14 * e, ROUGE)
	rond(cf, 0, 0.1 * e, 0.55 * e, 0.1 * e, ENCRE, 8)
	for i = 0, 7 do -- la fenêtre a été gribouillée avec rage
		trait(cf, (-0.6 + (i % 3) * 0.3) * e, -0.5 * e, (0.6 - (i % 4) * 0.25) * e, 0.7 * e, 0.08 * e, ENCRE)
	end
end
DESSINS.Soleil = function(cf, e)
	rond(cf, 0, 0, 0.8 * e, 0.14 * e, rgb(196, 140, 40))
	for i = 0, 7 do
		local a = i / 8 * 6.283
		trait(cf, math.cos(a) * 1.1 * e, math.sin(a) * 1.1 * e, math.cos(a) * 1.7 * e, math.sin(a) * 1.7 * e, 0.13 * e, rgb(196, 140, 40))
	end
end
DESSINS.Lune = function(cf, e)
	for i = 0, 6 do
		local a, b = math.rad(60 + i * 34), math.rad(94 + i * 34)
		trait(cf, math.cos(a) * 1.4 * e, math.sin(a) * 1.4 * e, math.cos(b) * 1.4 * e, math.sin(b) * 1.4 * e, 0.14 * e, rgb(92, 118, 168))
		trait(cf, (0.6 + math.cos(a) * 1.1) * e, math.sin(a) * 1.25 * e, (0.6 + math.cos(b) * 1.1) * e, math.sin(b) * 1.25 * e, 0.11 * e, rgb(92, 118, 168))
	end
end
DESSINS["Étoile"] = function(cf, e)
	for i = 0, 4 do
		local a, b = math.rad(90 + i * 144), math.rad(90 + (i + 1) * 144)
		trait(cf, math.cos(a) * 1.5 * e, math.sin(a) * 1.5 * e, math.cos(b) * 1.5 * e, math.sin(b) * 1.5 * e, 0.14 * e, ROUGE)
	end
end
local function feuille(cf, l, h, dessin, e, solide)
	local q = bloc("Feuille", 0, 0, 0, l, h, 0.12, PAPIER, M.SmoothPlastic, if solide then o.murs else nil)
	q.CFrame = cf
	q.CanCollide = solide or false
	DESSINS[dessin](cf * CFrame.new(0, 0, 0.03), e)
	if solide then -- visible des deux côtés
		DESSINS[dessin](cf * CFrame.Angles(0, math.pi, 0) * CFrame.new(0, 0, 0.03), e)
	end
	return q
end
Envers.feuille = feuille

------------------------------------------------ 1. le couloir sans fin
local function porteFixe(cadre, l, h)
	o.encadrer(cadre, l, h, false)
	local lb, hb = l - o.JOUE * 2 - 0.02, h - o.JOUE - 0.08
	local cf = cadre * CFrame.new(0, hb / 2 + 0.07, 0.4)
	local function piece(sx, sy, sz, c, couleur, materiau)
		local q = fantome(bloc("Battant", 0, 0, 0, sx, sy, sz, couleur or rgb(70, 40, 28), materiau or M.Wood, nil, nil, if materiau then nil else "Wood Floor MV"))
		q.CFrame = cf * c
		q.CastShadow = false
		return q
	end
	local fond = piece(lb, hb, 0.3, CFrame.new())
	fond.CanCollide = true
	o.dessinerBattant(lb, hb, piece)
	return fond
end

local function couloir()
	local x0, x1 = -452, -348
	local long, H = x1 - x0, 12
	local mur = rgb(96, 62, 50)
	bloc("Sol", X, -1, 0, long, 1, 12, rgb(70, 46, 32), M.Wood, o.murs, nil, "Wood Floor Herringbone MV")
	bloc("Plafond", X, H, 0, long, 1, 12, rgb(86, 78, 68), M.Plaster, o.murs)
	for i = 0, 6 do
		o.tapis("Swan House Carpet", x0 + 7.4 + i * 14.9, 0, 0, 4.6, 14.9, 0)
	end
	for _, s in { -1, 1 } do
		bloc("Mur", X, 0, s * 6.5, long, H, 1, mur, M.Wood, o.murs, nil, "Wallpaper MV")
		local function lambris(a, b)
			modele("Wall_Panel 10x4pt5", (a + b) / 2, 0, s * 5.8, if s > 0 then 90 else -90, 0.42, 3.2, b - a)
		end
		lambris(x0, x0 + 9)
		lambris(x0 + 93.4, x1)
		for i = 0, 6 do
			lambris(x0 + 15 + i * 11.2, x0 + 20.2 + i * 11.2)
		end
		for i = 0, 7 do -- des portes, toujours des portes, condamnées
			porteFixe(CFrame.new(x0 + 12 + i * 11.2, 0, s * 6.5) * CFrame.Angles(0, if s > 0 then math.pi else 0, 0), 4.4, 8.2)
			if (i + (s + 1) / 2) % 2 == 0 then
				o.tableau(x0 + 17.6 + i * 11.2, 7.4, s * 5.75, 2.4, 3.1, Vector3.new(0, 0, -s))
			end
		end
	end
	bloc("Mur", x0 - 0.5, 0, 0, 1, H, 13, mur, M.Wood, o.murs, nil, "Wallpaper MV")
	-- Le mobilier est au plafond : ici, le monde est à l'envers
	for i, nom in { "Kitchen_DiningChair", "Furniture_CoffeeTable", "Kitchen_DiningChair", "ArmChair", "Furniture_SideTable_B", "RockingChair", "Kitchen_DiningChair" } do
		placer(nom, CFrame.new(x0 + 6 + i * 12.6, H, (i % 3 - 1) * 2.6) * CFrame.Angles(math.pi, i * 1.3, 0))
	end
	local lampes = {}
	for i = 0, 6 do
		local x = x0 + 9 + i * 14.4
		cylindre("Applique", x, H - 0.35, 0, 1.5, 0.35, rgb(110, 88, 60), M.Metal)
		local a = fantome(boule(bloc("Ampoule", x, H - 0.75, 0, 0.6, 0.5, 0.6, rgb(255, 190, 120), M.Neon)))
		a.CastShadow = false
		local l = o.source(a, rgb(255, 150, 82), 17, 0.6)
		lampes[i + 1] = { a, l }
	end
	-- Au bout : trois portes, trois signes
	local cadres = {}
	local fond = x1
	bloc("Mur", fond + 0.5, 9, 0, 1, H - 9, 13, mur, M.Wood, o.murs, nil, "Wallpaper MV")
	for i = 1, 3 do
		local z = (i - 2) * 4
		local cadre = CFrame.new(fond + 0.5, 0, z) * CFrame.Angles(0, math.rad(-90), 0)
		local battant = porteFixe(cadre, 3.3, 8.2)
		local signe = CFrame.new(fond - 0.62, 10.55, z) * CFrame.Angles(0, math.rad(-90), 0)
		feuille(signe, 2.6, 2.6, Envers.SIGNES[i], 0.62)
		cadres[i] = battant
	end
	bloc("Mur", fond + 1.4, 0, 0, 0.6, H, 13, NOIR, M.Wood, o.murs)
	lueur(fond - 4, 8.4, 0, rgb(200, 60, 44), 13, 0.7)
	Envers.couloir = { entree = CFrame.lookAt(Vector3.new(x0 + 6, 3.2, 0), Vector3.new(X, 3.2, 0)), portes = cadres, lampes = lampes, fin = fond, debut = x0 }
end

------------------------------------------------ 2. le pays de papier
local function triangle(cf, l, h, ep, couleur) -- deux coins dos à dos
	for _, s in { -1, 1 } do
		local w = Instance.new("WedgePart")
		w.Name, w.Anchored, w.CanCollide = "Feuillage", true, false
		w.Size, w.Color, w.Material = Vector3.new(ep, h, l / 2), couleur, M.SmoothPlastic
		w.CFrame = cf * CFrame.new(s * l / 4, h / 2, 0) * CFrame.Angles(0, math.rad(-90 * s), 0)
		w.Parent = o.decor
	end
end
local function arbre(x, z, h, angle, teinte)
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, angle, math.rad((x * 7 + z) % 9 - 4))
	local tronc = bloc("Tronc", 0, 0, 0, h * 0.09, h * 0.4, 0.4, rgb(120, 112, 98), M.SmoothPlastic)
	tronc.CFrame = cf * CFrame.new(0, h * 0.2, 0)
	for i = 0, 2 do
		triangle(cf * CFrame.new(0, h * (0.28 + i * 0.2), 0), h * (0.52 - i * 0.12), h * 0.32, 0.16, teinte)
	end
	for i = 0, 2 do -- hachures d'encre
		trait(cf * CFrame.new(0, 0, 0.1), -h * 0.1, h * (0.34 + i * 0.2), h * 0.09, h * (0.4 + i * 0.2), h * 0.012, ENCRE)
		trait(cf * CFrame.new(0, 0, -0.2), -h * 0.1, h * (0.34 + i * 0.2), h * 0.09, h * (0.4 + i * 0.2), h * 0.012, ENCRE)
	end
end
local function crayon(x, z, long, d, angle, couleur)
	local cf = CFrame.new(x, d / 2, z) * CFrame.Angles(0, math.rad(angle), 0)
	local corps = bloc("Crayon", 0, 0, 0, long, d, d, couleur, M.Wood, o.murs)
	corps.Shape = Enum.PartType.Cylinder
	corps.CFrame = cf
	for i, s in { 0.8, 0.55, 0.3 } do
		local q = fantome(bloc("Mine", 0, 0, 0, d * 0.45, d * s, d * s, if i == 3 then couleur else rgb(186, 146, 104), M.Wood))
		q.Shape = Enum.PartType.Cylinder
		q.CFrame = cf * CFrame.new(long / 2 + d * (0.22 + (i - 1) * 0.45), 0, 0)
	end
end
local function cube(x, z, t, angle, lettre, couleur)
	local q = bloc("Cube", x, 0, z, t, t, t, rgb(150, 122, 88), M.Wood, o.murs, angle, "Wood Floor Rough MV")
	for _, f in { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right } do
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud = f, Enum.SurfaceGuiSizingMode.PixelsPerStud, 20
		g.LightInfluence = 1
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency, l.Size = 1, UDim2.fromScale(1, 1)
		l.Font, l.TextSize, l.TextColor3, l.Text = Enum.Font.Garamond, math.min(100, t * 15), couleur, lettre
		l.Parent = g
		g.Parent = q
	end
end

local function paysDePapier()
	local x0, x1, z0, z1 = -456, -356, 100, 200
	local cx, cz = X - 6, 150
	-- Une feuille de cahier grande comme une plaine, posée sur le vide
	bloc("Sol", cx, -1, cz, 100, 1, 100, rgb(150, 142, 124), M.SmoothPlastic, o.murs)
	for i = 0, 23 do
		local l = fantome(bloc("Ligne", cx, -0.03, z0 + 2 + i * 4.2, 100, 0.05, 0.12, rgb(92, 104, 132), M.SmoothPlastic))
		l.CastShadow = false
	end
	fantome(bloc("Marge", x0 + 8, -0.03, cz, 0.18, 0.06, 100, ROUGE, M.SmoothPlastic)).CastShadow = false
	bloc("Vide", cx, -9, cz, 420, 1, 420, NOIR, M.SmoothPlastic, nil)
	for _, b in { { cx, z0 - 0.5, 102, 1 }, { cx, z1 + 0.5, 102, 1 }, { x0 - 0.5, cz, 1, 102 }, { x1 + 0.5, cz, 1, 102 } } do
		coque(b[1], 0, b[2], b[3], 40, b[4])
	end
	-- Lisière de papier découpé, puis bosquets
	local alea = Random.new(11)
	for i = 0, 43 do
		local t = (i % 11) / 11 * 100 + 4
		local cote = i // 11
		local x = if cote == 0 then x0 + t elseif cote == 1 then x0 + t elseif cote == 2 then x0 + 1 else x1 - 1
		local z = if cote == 0 then z0 + 1 elseif cote == 1 then z1 - 1 else z0 + t
		arbre(x + alea:NextNumber(-1.5, 1.5), z + alea:NextNumber(-1.5, 1.5), alea:NextNumber(20, 34), (if cote < 2 then 0 else math.pi / 2) + alea:NextNumber(-0.3, 0.3), rgb(74, 72, 74))
	end
	for i, c in { { -446, 116 }, { -440, 137 }, { -424, 112 }, { -416, 134 }, { -396, 110 }, { -388, 136 }, { -368, 118 }, { -364, 142 }, { -448, 162 }, { -436, 184 }, { -420, 166 }, { -414, 190 }, { -394, 164 }, { -390, 186 }, { -372, 170 }, { -364, 190 }, { -430, 126 }, { -378, 126 }, { -430, 174 }, { -380, 180 } } do
		arbre(c[1], c[2], alea:NextNumber(11, 18), i * 1.1, rgb(118 - i % 4 * 12, 112 - i % 4 * 12, 102 - i % 4 * 12))
	end
	-- Dessins géants dressés comme des murs : ils cachent la vue
	for _, d in {
		{ -438, 122, 20, 16, 0.4, "Dame", 1.25 }, { -384, 116, 17, 13, -0.5, "Maison", 2 }, { -406, 142, 18, 14, 0, "Enfant", 2.1 },
		{ -442, 172, 17, 14, 1.3, "Enfant", 2 }, { -376, 156, 20, 16, -1.2, "Dame", 1.25 }, { -404, 178, 22, 17, 3, "Dame", 1.35 }, { -424, 152, 14, 11, 1.9, "Maison", 1.6 }, { -390, 192, 16, 12, 2.7, "Maison", 1.8 },
	} do
		feuille(CFrame.new(d[1], d[4] / 2 - 0.3, d[2]) * CFrame.Angles(math.rad(-3), d[5], math.rad(2)), d[3], d[4], d[6], d[7], true)
	end
	-- Jouets géants
	crayon(-418, 122, 15, 1.9, 24, rgb(120, 28, 26))
	crayon(-394, 146, 18, 2.2, -40, rgb(44, 62, 104))
	crayon(-434, 190, 16, 2, 80, rgb(58, 88, 58))
	crayon(-366, 180, 14, 1.8, 10, rgb(134, 104, 40))
	cube(-444, 146, 6, 20, "E", rgb(140, 30, 28))
	cube(-437.5, 149, 5, -12, "M", rgb(48, 62, 104))
	cube(-368, 134, 6.5, 34, "M", rgb(58, 88, 58))
	cube(-398, 126, 5, 8, "A", rgb(134, 96, 34))
	placer("RockingChair", CFrame.new(-386, 0, 172) * CFrame.Angles(0, 2.2, 0), 13, 18, 16)
	coque(-386, 0, 172, 9, 9, 10, 126)
	placer("GrandfatherClock", CFrame.new(-452, 0, 126) * CFrame.Angles(0, -1.2, 0), 9, 30, 6)
	placer("Kitchen_DiningChair", CFrame.new(-383, 0, 105) * CFrame.Angles(0, 0.7, 0.05), 11, 20, 11)
	-- Le lit d'Emma, au centre, seul endroit chaud de ce monde
	placer("Furniture_DaughterBedroom_FullBed", CFrame.new(-406, 0, 158) * CFrame.Angles(0, math.pi, 0), 10, 5.4, 11.5)
	coque(-406, 0, 158, 8.6, 3.4, 11)
	lueur(-406, 9, 156, rgb(255, 168, 92), 24, 0.9, true)
	for i = 0, 6 do
		local a = i / 7 * 6.283
		o.bougie(-406 + math.cos(a) * 9, 0, 158 + math.sin(a) * 9, 0.6 + i % 3 * 0.2)
	end
	-- Lune de papier suspendue à un fil
	local lune = boule(fantome(bloc("Lune", -424, 58, 118, 20, 20, 1.6, rgb(168, 164, 150), M.Neon)))
	lune.CFrame *= CFrame.Angles(0, 0.5, 0)
	lune.CastShadow = false
	fantome(bloc("Fil", -424, 78, 118, 0.1, 80, 0.1, ENCRE))
	for _, c in { { -440, 118 }, { -376, 122 }, { -442, 184 }, { -372, 186 }, { -406, 122 }, { -404, 188 } } do
		lueur(c[1], 16, c[2], rgb(112, 126, 170), 34, 0.45)
	end
	for i = 1, 34 do -- étoiles découpées
		local s = fantome(bloc("EtoilePapier", cx + alea:NextNumber(-110, 110), alea:NextNumber(38, 70), cz + alea:NextNumber(-110, 110), 0.7, 0.7, 0.1, rgb(150, 146, 132), M.Neon))
		s.CFrame *= CFrame.Angles(0, alea:NextNumber(0, 3), alea:NextNumber(0, 1.5))
		s.CastShadow = false
	end
	-- Feuilles qui tombent sans fin
	local pluie = fantome(bloc("PluiePapier", cx, 34, cz, 96, 0.2, 96, NOIR))
	pluie.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Color, e.Size = ColorSequence.new(rgb(170, 164, 148)), NumberSequence.new(0.22)
	e.EmissionDirection = Enum.NormalId.Bottom
	e.Rate, e.Lifetime, e.Speed = 26, NumberRange.new(13, 17), NumberRange.new(1.8, 2.6)
	e.RotSpeed, e.Rotation, e.SpreadAngle, e.LightInfluence = NumberRange.new(-120, 120), NumberRange.new(0, 360), Vector2.new(20, 20), 1
	e.Parent = pluie
	o.armoire(-452, 0, 108, Vector3.new(1, 0, 0))
	o.armoire(-360, 0, 154, Vector3.new(-1, 0, 0))
	o.armoire(-424, 0, 196, Vector3.new(0, 0, -1))
	Envers.papier = {
		entree = CFrame.lookAt(Vector3.new(-406, 3.2, 104.5), Vector3.new(-406, 3.2, 150)),
		pages = { Vector3.new(-447, 0, 112), Vector3.new(-363, 0, 110), Vector3.new(-449, 0, 192), Vector3.new(-362, 0, 194), Vector3.new(-412, 0, 184) },
		lit = Vector3.new(-406, 3.2, 151),
	}
end

------------------------------------------------ 3. la veillée
local function veillee()
	local x0, x1, z0, z1, H = -424, -376, -130, -94, 13
	local mur = rgb(40, 30, 34)
	bloc("Sol", X, -1, -112, x1 - x0, 1, z1 - z0, rgb(58, 38, 28), M.Wood, o.murs, nil, "Wood Floor MV")
	bloc("Plafond", X, H, -112, x1 - x0, 1, z1 - z0, rgb(34, 28, 28), M.Plaster, o.murs)
	for _, s in { -1, 1 } do
		bloc("Mur", X, 0, -112 + s * 18.5, x1 - x0 + 2, H, 1, mur, M.Wood, o.murs, nil, "Wallpaper MV")
		bloc("Mur", X + s * 24.5, 0, -112, 1, H, z1 - z0, mur, M.Wood, o.murs, nil, "Wallpaper MV")
		for i = 0, 19 do -- tentures de deuil
			fantome(bloc("Tenture", X - 23 + i * 2.42, 0, -112 + s * (17.7 + (i % 2) * 0.16), 2.5, H, 0.3, rgb(20, 15, 18), M.Fabric, nil, nil, "Fabric MV"))
		end
		for i = 0, 14 do
			fantome(bloc("Tenture", X + s * (23.7 + (i % 2) * 0.16), 0, -112 - 17 + i * 2.42, 0.3, H, 2.5, rgb(20, 15, 18), M.Fabric, nil, nil, "Fabric MV"))
		end
	end
	o.tapis("Swan House Carpet", X + 2, 0, -112, 7, 36, 0)
	-- Les invités : ils regardent tous le cercueil. Pour l'instant.
	local invites = {}
	for r = 0, 3 do
		for _, s in { -1, 1 } do
			for k = 0, 1 do
				local x, z = X + 12 - r * 7, -112 + s * (6.5 + k * 5)
				modele("Kitchen_DiningChair", x, 0, z, -90)
				if (r + k + (s + 1) / 2) % 2 == 0 then
					local cf = CFrame.lookAt(Vector3.new(x + 2, 0, z), Vector3.new(X - 20, 0, -112))
					local m = placer("Mannequin_Corrupted", cf)
					local pieces = {}
					for _, q in m.pieces do
						q:SetAttribute("Invite", true)
						table.insert(pieces, { q, cf:ToObjectSpace(q.CFrame) })
					end
					table.insert(invites, { origine = cf, cf = cf, pieces = pieces })
				end
			end
		end
	end
	-- Le cercueil sur ses tréteaux
	local bx, bz = X - 17, -112
	for _, dz in { -2.6, 2.6 } do
		bloc("Treteau", bx, 0, bz + dz, 2.6, 1.7, 0.5, rgb(40, 26, 18), M.Wood)
	end
	bloc("Cercueil", bx, 1.7, bz, 3.2, 1.8, 8.4, rgb(48, 26, 18), M.Wood, nil, nil, "Wood Floor MV")
	local couvercle = bloc("Couvercle", bx, 3.5, bz, 3.5, 0.35, 8.8, rgb(58, 32, 22), M.Wood, nil, nil, "Wood Floor MV")
	for _, dz in { -2.8, 0, 2.8 } do
		fantome(bloc("Poignee", bx + 1.7, 2.5, bz + dz, 0.16, 0.2, 1.1, rgb(150, 118, 62), M.Metal))
	end
	fantome(bloc("Garniture", bx, 3.42, bz, 2.7, 0.08, 7.9, rgb(150, 138, 122), M.Fabric))
	o.tableau(X - 23.2, 7.6, bz, 4.4, 5.6, Vector3.new(1, 0, 0), 21)
	for _, s in { -1, 1 } do
		modele("Fern_Var01_Wet", bx - 2, 0, bz + s * 7.6, 40 * s, 3.4, 2.6, 3.4)
	end
	lueur(bx + 1, 9, bz, rgb(255, 146, 74), 13, 0.55, true)
	lueur(X + 16, 9, bz, rgb(116, 126, 170), 15, 0.3)
	Envers.veillee = {
		entree = CFrame.lookAt(Vector3.new(X + 21, 3.2, -112), Vector3.new(bx, 3.2, -112)),
		cierges = { Vector3.new(X + 19, 0, -98), Vector3.new(X + 19, 0, -126), Vector3.new(X - 20, 0, -98), Vector3.new(X - 20, 0, -126) },
		invites = invites, couvercle = couvercle, couvercleFerme = couvercle.CFrame, cercueil = Vector3.new(bx + 2, 3.4, bz),
	}
end

function Envers.placerInvite(invite, cf)
	invite.cf = cf
	for _, p in invite.pieces do
		p[1].CFrame = cf * p[2]
	end
end

-- Flamme d'un cierge allumé par un joueur
function Envers.flamme(p)
	local f = boule(fantome(bloc("Flamme", p.X, p.Y, p.Z, 0.24, 0.6, 0.24, rgb(255, 186, 86), M.Neon, o.maison)))
	f.CastShadow = false
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = rgb(255, 150, 72), 22, 1, true
	l.Parent = f
	return f
end

function Envers.construire()
	Carte.horsCourant(function()
		couloir()
		paysDePapier()
		veillee()
	end)
	-- Le petit passage dans le coin de la chambre d'Emma : invisible tant qu'elle n'a pas répondu
	local dossier = Instance.new("Folder")
	dossier.Name = "Coin"
		local coin = CFrame.new(12.2, 13, -9.02) * CFrame.Angles(0, math.pi, 0) -- tourné vers la pièce
	local function q(nom, x, y, z, sx, sy, sz, couleur, materiau)
		local p = fantome(bloc(nom, 0, 0, 0, sx, sy, sz, couleur, materiau, dossier))
		p.CFrame = coin * CFrame.new(x, y, z)
		return p
	end
	q("Trou", 0, 1.9, 0, 2.2, 3.7, 0.2, NOIR, M.Neon)
	for i = 0, 8 do -- papier peint déchiré, tracé à la craie
		local a = i / 8 * math.pi
		local b = q("Lambeau", math.cos(a) * 1.15, 1.9 + math.sin(a) * 1.9, 0.14, 0.7, 0.8, 0.05, rgb(150, 112, 118), M.SmoothPlastic)
		b.CFrame *= CFrame.Angles(math.rad(-24), 0, a)
	end
	for _, s in { -1, 1 } do
		q("Craie", s * 1.25, 1.7, 0.16, 0.08, 3.4, 0.05, rgb(196, 192, 180), M.Neon)
	end
	q("Craie", 0, 3.95, 0.16, 2.5, 0.08, 0.05, rgb(196, 192, 180), M.Neon)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = rgb(150, 170, 220), 9, 0.8
	l.Parent = q("Souffle", 0, 1.5, 0.6, 0.2, 0.2, 0.2, NOIR)
	Envers.coin = { dossier = dossier, position = Vector3.new(12.2, 14.6, -9.9) }
end

function Envers.ouvrirCoin(ouvert)
	Envers.coin.dossier.Parent = if ouvert then o.maison else nil
end

return Envers
