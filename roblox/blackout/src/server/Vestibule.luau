-- Le vestibule : là où l'on choisit sa nuit. Trois arches, une scène par difficulté.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Monstre = require(Shared:WaitForChild("Monstre"))
local Carte = require(script.Parent:WaitForChild("Carte"))

local o = Carte.outils
local bloc, fantome, boule, cylindre, modele, coque = o.bloc, o.fantome, o.boule, o.cylindre, o.modele, o.coque
local M = Enum.Material
local rgb = Color3.fromRGB
local HX = 400 -- loin de la maison
local L, P, H = 78, 52, 24
local FOND = -P / 2
local PROF = 13 -- profondeur des alcôves
local ARCHE_L, ARCHE_H = 14, 13.5
local MARBRE, MARBRE_NOIR, BOIS, OR = rgb(150, 142, 130), rgb(30, 28, 30), rgb(54, 34, 24), rgb(150, 114, 58)

local Vestibule = {}

local function lumiere(classe, x, y, z, couleur, portee, force, props)
	local p = fantome(bloc("Lueur", x, y, z, 0.2, 0.2, 0.2, couleur))
	p.Transparency = 1
	local l = Instance.new(classe)
	l.Color, l.Range, l.Brightness, l.Shadows = couleur, portee, force, true
	for cle, v in props or {} do
		l[cle] = v
	end
	l.Parent = p
	return p, l
end

local function plaque(parent, face, lignes)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 45
	gui.LightInfluence = 0
	gui.Brightness = 1.3
	gui.Parent = parent
	local faites = {}
	for i, d in lignes do
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Position, t.Size = UDim2.fromScale(0, d[1]), UDim2.fromScale(1, d[2])
		t.Font, t.TextSize, t.TextColor3, t.Text = d[3], d[4], d[5], d[6]
		t.Parent = gui
		faites[i] = t
	end
	return faites
end

local function architecture()
	-- Damier de marbre poli
	bloc("Sol", HX, -1.1, 0, L, 1, P, MARBRE_NOIR, M.Marble).Reflectance = 0.06
	for i = 0, 12 do
		for k = 0, 8 do
			if (i + k) % 2 == 0 then
				local d = fantome(bloc("Dalle_", HX - L / 2 + 3 + i * 6, -0.1, FOND + 2 + k * 5.6 + 0.8, 5.96, 0.1, 5.56, MARBRE, M.Marble))
				d.Reflectance, d.CastShadow = 0.06, false
			else
				local d = fantome(bloc("Dalle_", HX - L / 2 + 3 + i * 6, -0.1, FOND + 2 + k * 5.6 + 0.8, 5.96, 0.1, 5.56, MARBRE_NOIR, M.Marble))
				d.Reflectance, d.CastShadow = 0.08, false
			end
		end
	end
	bloc("Socle_", HX, -0.12, 0, L, 0.1, P, rgb(20, 18, 18), M.Slate)
	-- Plafond à caissons
	bloc("Plafond", HX, H, -4, L, 1, P + 12, rgb(38, 26, 20), M.Wood)
	for i = 0, 6 do
		fantome(bloc("Poutre", HX - L / 2 + i * 13, H - 1.2, 0, 1.4, 1.2, P, BOIS, M.Wood, nil, nil, "Wood Floor MV"))
	end
	for k = 0, 4 do
		fantome(bloc("Poutre", HX, H - 1, FOND + k * 13, L, 1, 1.2, BOIS, M.Wood, nil, nil, "Wood Floor MV"))
	end
	-- Murs de côté et d'entrée : soubassement, tapisserie, pilastres
	local TAPIS = rgb(58, 26, 28)
	for _, s in { -1, 1 } do
		bloc("MurHall", HX + s * (L / 2 + 0.5), 0, 0, 1, H, P + 2, TAPIS, M.Wood, nil, nil, "Wallpaper MV")
		for k = 0, 4 do
			modele("Wall_Panel 10x4pt5", HX + s * (L / 2 - 0.2), 0, FOND + (k + 0.5) * P / 5, if s > 0 then 180 else 0, 0.45, 5, P / 5)
		end
		for k = 0, 4 do
			local z = FOND + 1.4 + k * (P - 2.8) / 4
			fantome(bloc("Pilastre", HX + s * (L / 2 - 0.5), 0, z, 1, H, 2.2, BOIS, M.Wood, nil, nil, "Wood Floor MV"))
			fantome(bloc("Chapiteau", HX + s * (L / 2 - 0.7), H - 3, z, 1.4, 1, 2.8, OR, M.Metal))
		end
	end
	bloc("MurHall", HX, 0, P / 2 + 0.5, L, H, 1, TAPIS, M.Wood, nil, nil, "Wallpaper MV")
	for i = 0, 7 do
		modele("Wall_Panel 10x4pt5", HX - L / 2 + (i + 0.5) * L / 8, 0, P / 2 - 0.2, 90, 0.45, 5, L / 8)
	end
	-- Mur du fond percé de trois arches
	local x0 = HX - L / 2
	for i = 1, 3 do
		local a = HX + (i - 2) * 22 - ARCHE_L / 2
		bloc("MurHall", (x0 + a) / 2, 0, FOND - 0.5, a - x0, H, 1, TAPIS, M.Wood, nil, nil, "Wallpaper MV")
		bloc("MurHall", a + ARCHE_L / 2, ARCHE_H, FOND - 0.5, ARCHE_L, H - ARCHE_H, 1, TAPIS, M.Wood, nil, nil, "Wallpaper MV")
		x0 = a + ARCHE_L
	end
	bloc("MurHall", (x0 + HX + L / 2) / 2, 0, FOND - 0.5, HX + L / 2 - x0, H, 1, TAPIS, M.Wood, nil, nil, "Wallpaper MV")
	for i = 0, 3 do -- colonnes de marbre entre les arches
		local x = HX + (i - 1.5) * 22
		cylindre("Colonne", x, 1.4, FOND + 1.9, 2.3, H - 3.4, MARBRE, M.Marble).Reflectance = 0.05
		for _, b in { { 0, 0.8, 4 }, { 0.8, 0.6, 3.2 }, { H - 2, 0.7, 3.2 }, { H - 1.3, 1.3, 4 } } do
			fantome(bloc("Base", x, b[1], FOND + 1.9, b[3], b[2], b[3], MARBRE, M.Marble))
		end
		coque(x, 0, FOND + 1.9, 3.2, 8, 3.2)
		local h = 4.4
		modele("Candelabra", x, h, FOND + 3.5, 0, 1.6, 2.3, 1.6)
		fantome(bloc("Console", x, h - 0.3, FOND + 3.4, 2, 0.3, 1.8, OR, M.Metal))
		for _, dx in { -0.55, 0, 0.55 } do
			o.bougie(x + dx, h + 1.9, FOND + 3.5, 0.6)
		end
	end
end

-- Plateforme gravée, anneau lumineux, faisceau venu du plafond, enseigne
local function plateforme(i, nom, teinte)
	local x, z = HX + (i - 2) * 22, -10
	cylindre("Marche", x, 0, z, 15, 0.3, rgb(46, 42, 42), M.Slate).CanCollide = true
	cylindre("Anneau", x, 0.05, z, 13.8, 0.36, teinte, M.Neon).CastShadow = false
	cylindre("Plateau", x, 0.1, z, 13.3, 0.42, rgb(26, 24, 26), M.Marble).CanCollide = true
	cylindre("Filet", x, 0.14, z, 10.4, 0.42, OR, M.Metal)
	cylindre("Coeur", x, 0.18, z, 10.1, 0.42, rgb(36, 32, 33), M.Marble).CanCollide = true
	for k = 1, i do -- un, deux ou trois losanges : la difficulté se lit au sol
		local los = fantome(bloc("Embleme", 0, 0, 0, 1.3, 0.05, 1.3, teinte, M.Neon))
		los.CFrame = CFrame.new(x + (k - (i + 1) / 2) * 2.3, 0.62, z) * CFrame.Angles(0, math.rad(45), 0)
		los.CastShadow = false
	end
	lumiere("PointLight", x, 2.2, z, teinte, 13, 0.75)
	local spot = lumiere("SpotLight", x, H - 1.6, z + 1.5, rgb(255, 226, 190), 34, 1.5, { Angle = 42, Face = Enum.NormalId.Bottom })
	local voile = cylindre("Voile", x, 0.6, z, 12, H - 3, teinte, M.Neon) -- colonne de lumière à peine visible
	voile.Transparency, voile.CastShadow = 0.975, false
	local poussiere = Instance.new("ParticleEmitter")
	poussiere.Rate, poussiere.Lifetime, poussiere.Speed = 7, NumberRange.new(6, 9), NumberRange.new(0.2, 0.6)
	poussiere.SpreadAngle = Vector2.new(40, 40)
	poussiere.Size, poussiere.Transparency = NumberSequence.new(0.06), NumberSequence.new(0.35)
	poussiere.Color, poussiere.LightEmission = ColorSequence.new(teinte), 0.6
	poussiere.EmissionDirection = Enum.NormalId.Bottom
	poussiere.Parent = spot

	-- Encadrement de l'arche et enseigne gravée
	for _, s in { -1, 1 } do
		fantome(bloc("Jambage", x + s * (ARCHE_L / 2 + 0.3), 0, FOND, 1.2, ARCHE_H, 1.8, BOIS, M.Wood, nil, nil, "Wood Floor MV"))
		fantome(bloc("Dorure", x + s * (ARCHE_L / 2 - 0.35), 0, FOND + 0.5, 0.14, ARCHE_H, 1, OR, M.Metal))
	end
	fantome(bloc("Linteau", x, ARCHE_H - 0.4, FOND, ARCHE_L + 2.6, 1, 2, BOIS, M.Wood, nil, nil, "Wood Floor MV"))
	fantome(bloc("Dorure", x, ARCHE_H - 0.55, FOND + 0.5, ARCHE_L, 0.14, 1, OR, M.Metal))
	fantome(bloc("CadreEnseigne", x, ARCHE_H + 0.9, FOND + 0.35, 15.4, 6.4, 0.5, OR, M.Metal))
	local e = fantome(bloc("Enseigne", x, ARCHE_H + 1.15, FOND + 0.5, 14.9, 5.9, 0.5, rgb(16, 13, 14), M.Marble))
	local lignes = plaque(e, Enum.NormalId.Back, {
		{ 0.04, 0.16, Enum.Font.Garamond, 40, OR, ({ "PREMIÈRE NUIT", "TROISIÈME NUIT", "DERNIÈRE NUIT" })[i] },
		{ 0.17, 0.4, Enum.Font.Garamond, 118, teinte, string.upper(nom) },
		{ 0.57, 0.18, Enum.Font.GothamMedium, 32, rgb(212, 202, 182), Config.Difficultes[nom].Description },
		{ 0.76, 0.18, Enum.Font.GothamMedium, 30, rgb(255, 255, 255), "0 / 4 joueurs" },
	})
	return { centre = Vector3.new(x, 3, z), rayon = 6.6, compteur = lignes[4] }
end

-- Boîte de l'alcôve : sol, plafond, trois murs
local function alcove(i, mur, sol)
	local x, z = HX + (i - 2) * 22, FOND - 1 - PROF / 2
	bloc("SolAlcove", x, -1, z, ARCHE_L, 1, PROF, sol, M.Wood, nil, nil, "Wood Floor Rough MV")
	bloc("PlafondAlcove", x, ARCHE_H + 0.4, z, ARCHE_L + 2, 1, PROF, rgb(30, 26, 24), M.Plaster)
	for _, s in { -1, 1 } do
		bloc("MurAlcove", x + s * (ARCHE_L / 2 + 0.5), 0, z, 1, ARCHE_H + 1, PROF, mur, M.Wood, nil, nil, "Wallpaper MV")
	end
	bloc("MurAlcove", x, 0, z - PROF / 2 - 0.5, ARCHE_L + 2, ARCHE_H + 1, 1, mur, M.Wood, nil, nil, "Wallpaper MV")
	coque(x, 0, FOND - 0.4, ARCHE_L, 12, 0.6) -- on regarde, on n'entre pas
	return x, z
end

local function scenes()
	-- Facile : la chambre d'enfant, veilleuse allumée
	local x, z = alcove(1, rgb(92, 104, 88), rgb(120, 86, 60))
	modele("Furniture_SonsBedroom_FullBed", x - 2.4, 0, z - 1.4, 180, 6.6, 3.8, 8.4)
	modele("Furniture_KidsRoom_Nightstand", x + 3.4, 0, z - 4.6, 180, 2.4, 2.5, 2.2)
	o.abatJour(x + 3.4, 2.5, z - 4.6, 0.8)
	o.tapis("Rug 2", x + 2, 0, z + 2.4, 7, 5, 90)
	modele("Soccer_Ball", x + 4.6, 0.05, z + 3)
	for _, b in { { 0, 0, 0.95, 1.1 }, { 0, 0.9, 0.8, 0.75 }, { -0.3, 1.45, 0.3, 0.3 }, { 0.3, 1.45, 0.3, 0.3 } } do
		fantome(boule(bloc("Nono", x + 1.8 + b[1], b[2], z + 3.4, b[3], b[4], 0.8, rgb(96, 68, 45), M.Fabric)))
	end
	o.tableau(x + 3.4, 8, z - PROF / 2 + 0.2, 2.6, 3.4, Vector3.new(0, 0, 1))
	-- Moyen : quelqu'un a laissé le fauteuil se balancer
	x, z = alcove(2, rgb(98, 72, 48), rgb(84, 58, 40))
	modele("RockingChair", x - 1.6, 0, z - 0.6, 150)
	modele("Mannequin_Corrupted", x + 3.4, 0, z - 3.4, -160)
	modele("Furniture_SideTable_B", x - 4.8, 0, z - 3.6)
	modele("Gramophone", x - 4.8, 2.38, z - 3.6, 160)
	o.tapis("Shirvan Kilim", x, 0, z, 9, 6, 90)
	modele("GrandfatherClock", x + 0.6, 0, z - 5.3, 180, 2.9, 9, 1.7)
	modele("Cobweb_A", x - 5.8, ARCHE_H - 3, z - 5.6, 0, 3, 3, 0.3)
	lumiere("PointLight", x - 3.4, 6.4, z + 1.4, rgb(255, 158, 70), 14, 0.8)
	-- Difficile : elle est là, dans la fumée
	x, z = alcove(3, rgb(44, 26, 26), rgb(46, 32, 26))
	local statue, corps = Monstre.construire()
	statue.Name = "Statue"
	Monstre.poser(statue, 2.2, "Immobile", 0)
	corps.Anchored = true
	corps.CFrame = CFrame.new(x, Monstre.Hauteur, z - 0.5) * CFrame.Angles(0, math.pi, 0)
	statue.Parent = o.maison
	lumiere("PointLight", x - 1.6, 8.6, z - 5, rgb(206, 32, 22), 15, 1.5)
	lumiere("PointLight", x + 1.8, 1, z + 4, rgb(255, 150, 90), 9, 0.35)
	for k = 1, 5 do
		modele("Cobweb_" .. ({ "A", "B", "C" })[k % 3 + 1], x - 6 + k * 2.2, ARCHE_H - 2.6, z + 5.4 - k % 2 * 2, k * 40, 3, 3, 0.3)
	end
	local fumee = fantome(bloc("Fumee", x, 0.2, z, 12, 0.2, 10, MARBRE_NOIR))
	fumee.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(rgb(96, 60, 58))
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.86), NumberSequenceKeypoint.new(1, 1) })
	e.Size = NumberSequence.new(5)
	e.Lifetime, e.Rate, e.Speed = NumberRange.new(5, 8), 4, NumberRange.new(0.2, 0.6)
	e.RotSpeed, e.Rotation, e.LightInfluence = NumberRange.new(-8, 8), NumberRange.new(0, 360), 1
	e.Parent = fumee
end

local function mobilier()
	o.tapis("Swan House Carpet", HX, 0, 10, 26, 13, 0)
	modele("DiningRoom_Chandelier_Off", HX, H - 9, 9, 0, 9, 8, 9)
	for k = 0, 5 do
		local a = k / 6 * 6.283
		local f = fantome(boule(bloc("Flamme", HX + math.cos(a) * 3.1, H - 6.4, 9 + math.sin(a) * 3.1, 0.2, 0.45, 0.2, rgb(255, 190, 100), M.Neon)))
		f.CastShadow = false
	end
	lumiere("PointLight", HX, H - 7.6, 9, rgb(255, 170, 96), 34, 0.8)
	for _, s in { -1, 1 } do
		o.meuble("Couch_Quad_Dark", HX + s * 30, 0, 14, if s > 0 then 90 else -90, nil, nil, nil, 2.2)
		o.meuble("Furniture_SideTable_B", HX + s * 33, 0, 21.5, 0)
		o.abatJour(HX + s * 33, 2.38, 21.5, 1.1)
		modele(if s < 0 then "Womans_Bust" else " Sculpture_Mans Bust", HX + s * 35, 4, -4, if s > 0 then 90 else -90, 1.9, 3.6, 1.7)
		bloc("Piedestal", HX + s * 35, 0, -4, 2.6, 4, 2.6, MARBRE, M.Marble)
		o.tableau(HX + s * (L / 2 - 0.25), 11.5, 14, 6.4, 8, if s > 0 then Vector3.new(-1, 0, 0) else Vector3.new(1, 0, 0))
		o.tableau(HX + s * (L / 2 - 0.25), 11.5, 2, 4.2, 5.4, if s > 0 then Vector3.new(-1, 0, 0) else Vector3.new(1, 0, 0))
		modele("Rubber_Plant", HX + s * 34, 0, 5.5, 0, 3, 6.4, 3)
	end
	-- La grande porte par où l'on est entré
	local cadre = CFrame.new(HX, 0, P / 2 - 0.1)
	o.encadrer(cadre, 9, 13, false)
	for _, s in { -1, 1 } do
		local cf = cadre * CFrame.new(s * 2.18, 6.4, -0.2)
		local function piece(sx, sy, sz, c, couleur, materiau)
			local q = fantome(bloc("GrandePorte", 0, 0, 0, sx, sy, sz, couleur or rgb(70, 40, 27), materiau or M.Wood, nil, nil, if materiau then nil else "Wood Floor MV"))
			q.CFrame = cf * CFrame.new(c.Position * Vector3.new(-s, 1, 1)) * c.Rotation
			return q
		end
		piece(4.3, 12.7, 0.3, CFrame.new())
		o.dessinerBattant(4.3, 12.7, piece)
	end
end

function Vestibule.construire()
	Carte.horsCourant(function()
		architecture()
		scenes()
		mobilier()
		local plateformes = {}
		for i, nom in { "Facile", "Moyen", "Difficile" } do
			plateformes[nom] = plateforme(i, nom, ({ rgb(92, 178, 116), rgb(226, 150, 58), rgb(206, 38, 30) })[i])
		end
		Carte.hall = { depart = CFrame.new(HX, 4, 12), plateformes = plateformes }
	end)
end

return Vestibule
