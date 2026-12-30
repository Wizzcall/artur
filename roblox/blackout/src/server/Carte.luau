-- Construit la maison, le jardin, les meubles et les portes.
local TweenService = game:GetService("TweenService")
local Modeles = game:GetService("ServerStorage"):WaitForChild("Modeles")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Plan = require(Shared:WaitForChild("Plan"))

local Carte = {}
Carte.portes = {} -- [id] = { part, ouverte, verrou, invite, ... }
Carte.verrous = {} -- [id] = true quand une porte est fermée à clé (lu par le monstre)
Carte.casiers = {}

local M = Enum.Material
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local BOIS_SOMBRE, BOIS_CLAIR = rgb(48, 31, 21), rgb(176, 122, 82)
local CREME = rgb(206, 196, 174)
local BLANC_SALE, METAL, NOIR = rgb(176, 170, 156), rgb(98, 102, 106), rgb(14, 13, 14)

local maison = Instance.new("Folder")
maison.Name = "Maison"
local murs = Instance.new("Folder")
murs.Name = "Murs"
murs.Parent = maison
local decor = Instance.new("Folder")
decor.Name = "Decor"
decor.Parent = maison
Carte.murs = murs

-- x, z : centre ; y : dessous de l'objet
local function bloc(nom, x, y, z, sx, sy, sz, couleur, materiau, parent, angle, variante)
	local p = Instance.new("Part")
	p.Name = nom
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = Vector3.new(sx, sy, sz)
	p.CFrame = CFrame.new(x, y + sy / 2, z) * CFrame.Angles(0, math.rad(angle or 0), 0)
	p.Color = couleur
	p.Material = materiau or M.Wood
	if variante then
		p.MaterialVariant = variante
	end
	p.Parent = parent or decor
	return p
end
local function fantome(p) -- décor sans collision
	p.CanCollide = false
	return p
end
local function boule(p)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

local function cylindre(nom, x, y, z, diametre, h, couleur, materiau, variante)
	local p = bloc(nom, x, y, z, h, diametre, diametre, couleur, materiau, nil, nil, variante)
	p.Shape = Enum.PartType.Cylinder
	p.CFrame = CFrame.new(x, y + h / 2, z) * CFrame.Angles(0, 0, math.rad(90))
	return fantome(p)
end

-- Pose un modèle 3D : `sx, sy, sz` = taille voulue dans le repère du modèle (défaut : taille d'origine)
local function placer(nom, cadre, sx, sy, sz, parent, filtre)
	local source = Modeles:FindFirstChild(nom)
	assert(source, "Modèle introuvable : " .. nom)
	local t = source:GetAttribute("Taille")
	local e = Vector3.new((sx or t.X) / t.X, (sy or t.Y) / t.Y, (sz or t.Z) / t.Z)
	local pieces = {}
	for _, origine in source:GetChildren() do
		if not filtre or filtre(origine) then
			local p = origine:Clone()
			local cf = origine.CFrame
			local s = origine.Size
			p.Size = Vector3.new(s.X * (cf.RightVector * e).Magnitude, s.Y * (cf.UpVector * e).Magnitude, s.Z * (cf.LookVector * e).Magnitude)
			p.CFrame = cadre * CFrame.new(cf.Position * e) * cf.Rotation
			local forme = p:FindFirstChildOfClass("SpecialMesh")
			if forme and forme.MeshType == Enum.MeshType.FileMesh then
				forme.Scale = forme.Scale * Vector3.new((cf.RightVector * e).Magnitude, (cf.UpVector * e).Magnitude, (cf.LookVector * e).Magnitude)
			end
			-- Les petits bibelots ne projettent pas d'ombre : ça soulage les téléphones
			if math.max(p.Size.X, p.Size.Y, p.Size.Z) < 2 then
				p.CastShadow = false
			end
			p.Parent = parent or decor
			table.insert(pieces, p)
		end
	end
	return { pieces = pieces, taille = Vector3.new(t.X * e.X, t.Y * e.Y, t.Z * e.Z) }
end
local function modele(nom, x, y, z, angle, sx, sy, sz, parent)
	return placer(nom, CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(angle or 0), 0), sx, sy, sz, parent)
end

function Carte.son(parent, nom, volume, options)
	local s = Instance.new("Sound")
	s.Name = nom
	s.SoundId = "rbxassetid://" .. Config.Sons[nom]
	s.Volume = volume or 1
	s.RollOffMaxDistance = 90
	s.RollOffMinDistance = 8
	for cle, valeur in options or {} do
		s[cle] = valeur
	end
	s.Parent = parent
	return s
end
function Carte.jouer(parent, nom, volume, options)
	local s = Carte.son(parent, nom, volume, options)
	s:Play()
	task.delay(15, function()
		s:Destroy()
	end)
end

function Carte.invite(part, action, objet, rappel, distance)
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.ObjectText = objet or ""
	p.HoldDuration = 0
	p.MaxActivationDistance = distance or 8
	p.RequiresLineOfSight = false
	p.Style = Enum.ProximityPromptStyle.Custom
	p.Parent = part
	if rappel then
		p.Triggered:Connect(rappel)
	end
	return p
end

------------------------------------------------ gros œuvre
-- Revêtement des murs de chaque pièce : { couleur, matière, variante, lambris }
local BRUT = { rgb(168, 160, 142), M.Plaster, nil, false }
local MURS = {
	Entree = { rgb(150, 124, 92), M.Wood, "Wallpaper MV", true },
	Salon = { rgb(126, 78, 64), M.Wood, "Wallpaper MV", true },
	Cuisine = { rgb(178, 170, 138), M.Wood, "Wallpaper MV", true },
	Couloir = { rgb(134, 118, 88), M.Wood, "Wallpaper MV", true },
	Bibliotheque = { rgb(84, 100, 78), M.Wood, "Wallpaper MV", true },
	Escalier = { rgb(134, 118, 88), M.Wood, "Wallpaper MV", false },
	Palier = { rgb(122, 112, 100), M.Wood, "Wallpaper MV", true },
	Galerie = { rgb(122, 112, 100), M.Wood, "Wallpaper MV", true },
	ChambreMamie = { rgb(144, 104, 98), M.Wood, "Wallpaper MV", true },
	ChambreEmma = { rgb(172, 128, 136), M.Wood, "Wallpaper MV", true },
	MaChambre = { rgb(96, 110, 128), M.Wood, "Wallpaper MV", true },
	Bureau = { rgb(98, 104, 78), M.Wood, "Wallpaper MV", true },
	SalleDeBain = { rgb(196, 202, 194), M.CeramicTiles, nil, false },
	Debarras = BRUT, Buanderie = BRUT, RampeCave = BRUT,
}
-- Habille les deux faces d'un morceau de mur, pièce par pièce
local function habiller(axe, fixe, a, b, y, bas, haut, lambris)
	for nom, style in MURS do
		local z = Plan.Zones[nom]
		local etage = z[5] == y or (nom == "Escalier" and y == 13)
		for _, cote in { -1, 1 } do
			local n0, n1, l0, l1
			if axe == "x" then
				n0, n1, l0, l1 = z[3], z[4], z[1], z[2]
			else
				n0, n1, l0, l1 = z[1], z[2], z[3], z[4]
			end
			local n = fixe + cote * 1.5
			local c, d = math.max(a, l0), math.min(b, l1)
			if etage and n > n0 and n < n1 and d - c > 0.05 then
				local milieu, long, f = (c + d) / 2, d - c, fixe + cote * 0.52
				local peau = if axe == "x"
					then bloc("Tapisserie", milieu, y + bas, f, long, haut - bas, 0.06, style[1], style[2], nil, nil, style[3])
					else bloc("Tapisserie", f, y + bas, milieu, 0.06, haut - bas, long, style[1], style[2], nil, nil, style[3])
				fantome(peau).CastShadow = false
				if lambris and style[4] then
					local nb = math.max(1, math.floor(long / 9 + 0.5))
					local angle = if axe == "x" then -90 * cote else (if cote > 0 then 0 else 180)
					for i = 1, nb do
						local l = c + long * (i - 0.5) / nb
						local g = fixe + cote * 0.72
						local m = modele("Wall_Panel 10x4pt5", if axe == "x" then l else g, y, if axe == "x" then g else l, angle, 0.42, 3.2, long / nb)
						for _, p in m.pieces do
							p.CastShadow = false
						end
					end
				elseif lambris then
					local plinthe = if axe == "x"
						then bloc("Plinthe", milieu, y, fixe + cote * 0.6, long, 0.6, 0.16, rgb(206, 200, 186), M.Wood)
						else bloc("Plinthe", fixe + cote * 0.6, y, milieu, 0.16, 0.6, long, rgb(206, 200, 186), M.Wood)
					fantome(plinthe).CastShadow = false
				end
				if haut >= 11.9 then -- corniche
					for _, k in { { 0.3, 0.5, 11.4 } } do
						local co = if axe == "x"
							then bloc("Corniche", milieu, y + k[3], fixe + cote * (0.5 + k[1] / 2), long, k[2], k[1], CREME, M.Plaster)
							else bloc("Corniche", fixe + cote * (0.5 + k[1] / 2), y + k[3], milieu, k[1], k[2], long, CREME, M.Plaster)
						fantome(co).CastShadow = false
					end
				end
			end
		end
	end
end
-- Mur le long de `axe`, percé d'ouvertures { centre, largeur, bas, haut, vitre? }
local function mur(axe, fixe, debut, fin, y, h, couleur, materiau, ouvertures, boiserie)
	local function morceau(a, b, bas, haut, lambris)
		if b - a < 0.05 or haut - bas < 0.05 then
			return
		end
		local c, l = (a + b) / 2, b - a
		if axe == "x" then
			bloc("Mur", c, y + bas, fixe, l, haut - bas, 1, couleur, materiau, murs)
		else
			bloc("Mur", fixe, y + bas, c, 1, haut - bas, l, couleur, materiau, murs)
		end
		if boiserie then
			habiller(axe, fixe, a, b, y, bas, math.min(haut, 11.95), lambris)
		end
	end
	table.sort(ouvertures, function(p, q)
		return p[1] < q[1]
	end)
	local curseur = debut
	for _, o in ouvertures do
		local a, b = o[1] - o[2] / 2, o[1] + o[2] / 2
		morceau(curseur, a, 0, h, true)
		morceau(a, b, 0, o[3], o[3] >= 3)
		morceau(a, b, o[4], h)
		if o[5] then
			local function piece(nom, dc, dy, l, sy, ep, coul, mat)
				local p = if axe == "x"
					then bloc(nom, o[1] + dc, y + dy, fixe, l, sy, ep, coul, mat)
					else bloc(nom, fixe, y + dy, o[1] + dc, ep, sy, l, coul, mat)
				return p
			end
			local vitre = piece("Vitre", 0, o[3], o[2], o[4] - o[3], 0.15, rgb(120, 145, 175), M.Glass)
			vitre.Transparency = 1
			vitre.CastShadow = false
			local angle = (if axe == "x" then 0 else 90) + (if fixe > 0 then 0 else 180)
			local fenetre = modele("Window_C", if axe == "x" then o[1] else fixe, y + 2.55, if axe == "x" then fixe else o[1], angle, 7.6, 6.9, 1.75)
			for _, v in fenetre.pieces do
				if v.Name == "Window_C_Glass" then -- carreaux : nuit bleutée au dehors
					v.Material, v.Color, v.Transparency, v.Reflectance, v.CastShadow = M.Glass, rgb(96, 118, 150), 0.6, 0.12, false
				else
					v.Color = rgb(206, 198, 180)
				end
			end
			-- Rideaux à plis, côté intérieur
			local dedans = if fixe > 0 then -1.1 else 1.1
			for i = 1, 8 do
				local s = if i <= 4 then -1 else 1
				local dc = s * (o[2] / 2 + 0.75 - ((i - 1) % 4) * 0.55)
				local pli = dedans + (i % 2) * 0.16
				local q = if axe == "x"
					then bloc("Rideau", o[1] + dc, y + 0.4, fixe + pli, 0.58, o[4] + 0.6, 0.22, rgb(96, 40, 38), M.Fabric, nil, nil, "Fabric MV")
					else bloc("Rideau", fixe + pli, y + 0.4, o[1] + dc, 0.22, o[4] + 0.6, 0.58, rgb(96, 40, 38), M.Fabric, nil, nil, "Fabric MV")
				fantome(q)
			end
			local tringle = if axe == "x"
				then bloc("Tringle", o[1], y + o[4] + 1, fixe + dedans, o[2] + 2.6, 0.2, 0.2, rgb(120, 92, 46), M.Metal)
				else bloc("Tringle", fixe + dedans, y + o[4] + 1, o[1], 0.2, 0.2, o[2] + 2.6, rgb(120, 92, 46), M.Metal)
			fantome(tringle)
			-- Clair de lune froid, en contraste avec les lampes chaudes
			if y > 0 or o[1] < 0 then
				local source = fantome(bloc("Lune", 0, 0, 0, 1, 1, 1, NOIR))
				local dehors = if fixe > 0 then 2.5 else -2.5
				local pos = if axe == "x" then Vector3.new(o[1], y + 8.5, fixe + dehors) else Vector3.new(fixe + dehors, y + 8.5, o[1])
				local vise = if axe == "x" then Vector3.new(o[1], y, fixe - dehors * 3) else Vector3.new(fixe - dehors * 3, y, o[1])
				source.CFrame = CFrame.lookAt(pos, vise)
				source.Transparency = 1
				local l = Instance.new("SpotLight")
				l.Face = Enum.NormalId.Front
				l.Color, l.Range, l.Angle, l.Brightness, l.Shadows = rgb(110, 136, 196), 20, 46, 0.55, false
				l.Parent = source
			end
		end
		curseur = b
	end
	morceau(curseur, fin, 0, h, true)
end

local function dalle(x0, x1, z0, z1, haut, couleur, materiau, epaisseur, variante)
	local e = epaisseur or 1
	return bloc("Dalle", (x0 + x1) / 2, haut - e, (z0 + z1) / 2, x1 - x0, e, z1 - z0, couleur, materiau, murs, nil, variante)
end

local HP = 8.5 -- hauteur des portes
local function trous(axe, fixe, y) -- ouvertures de tous les passages situés sur ce mur
	local liste = {}
	for _, p in Plan.Passages do
		local surMur = if axe == "x" then p.z == fixe else p.x == fixe
		if p.axe == axe and p.y == y and surMur then
			table.insert(liste, { if axe == "x" then p.x else p.z, p.largeur or (if p.porte then 5 else 6.4), 0, if p.porte then HP else 9.5 })
		end
	end
	return liste
end
local function plus(liste, ...)
	for _, o in { ... } do
		table.insert(liste, o)
	end
	return liste
end

local function grosOeuvre()
	local facade, papier, papierHaut, pierre = rgb(92, 88, 84), rgb(136, 108, 76), rgb(120, 100, 78), rgb(74, 72, 70)
	local function f(c)
		return { c, 6, 3.2, 8.4, true }
	end
	-- Rez-de-chaussée puis étage : murs extérieurs
	mur("x", 24, -32.5, 32.5, 0, 13, facade, M.WoodPlanks, { { 0, 5, 0, HP }, f(-20), f(20) }, true)
	mur("x", -28, -32.5, 32.5, 0, 13, facade, M.WoodPlanks, { f(-20), f(16) }, true)
	mur("z", -32, -28, 24, 0, 13, facade, M.WoodPlanks, { f(12), f(-18) }, true)
	mur("z", 32, -28, 24, 0, 13, facade, M.WoodPlanks, { f(12) }, true)
	mur("x", 24, -32.5, 32.5, 13, 12, facade, M.WoodPlanks, { f(-20), f(0), f(20) }, true)
	mur("x", -28, -32.5, 32.5, 13, 12, facade, M.WoodPlanks, { f(-20), f(20), f(4) }, true)
	mur("z", -32, -28, 24, 13, 12, facade, M.WoodPlanks, { f(12), f(-18), f(-4) }, true)
	mur("z", 32, -28, 24, 13, 12, facade, M.WoodPlanks, { f(12), f(-18), f(-4) }, true)

	-- Cloisons du rez-de-chaussée
	mur("x", 0, -32, 32, 0, 12, papier, M.Plaster, trous("x", 0, 0), true)
	mur("x", -8, -32, 32, 0, 12, papier, M.Plaster, trous("x", -8, 0), true)
	mur("z", -8, 0, 24, 0, 12, papier, M.Plaster, trous("z", -8, 0), true)
	mur("z", 8, 0, 24, 0, 12, papier, M.Plaster, trous("z", 8, 0), true)
	mur("z", -8, -28, -8, 0, 12, papier, M.Plaster, {}, true)
	mur("z", 0, -28, -8, 0, 12, papier, M.Plaster, {}, true)
	mur("z", 8, -28, -8, 0, 12, papier, M.Plaster, {}, true)
	mur("z", 24, -28, -8, 0, 12, papier, M.Plaster, trous("z", 24, 0), true)

	-- Cloisons de l'étage
	mur("x", 0, -32, 32, 13, 12, papierHaut, M.Plaster, trous("x", 0, 13), true)
	mur("x", -8, -32, -8, 13, 12, papierHaut, M.Plaster, { { -20, 5, 0, HP } }, true)
	mur("x", -8, 0, 32, 13, 12, papierHaut, M.Plaster, { { 4, 6.4, 0, 9.5 }, { 20, 5, 0, HP } }, true)
	mur("z", -8, 0, 24, 13, 12, papierHaut, M.Plaster, {}, true)
	mur("z", 8, 0, 24, 13, 12, papierHaut, M.Plaster, {}, true)
	mur("z", -8, -28, -8, 13, 12, papierHaut, M.Plaster, {}, true)
	mur("z", 8, -28, -8, 13, 12, papierHaut, M.Plaster, {}, true)

	-- Dalles. Trous : cage d'escalier à l'étage, descente de cave au rez-de-chaussée
	dalle(-32, 24, -28, 24, 0, BOIS_CLAIR, M.Wood, nil, "Wood Floor MV")
	dalle(24, 32, -12, 24, 0, BOIS_CLAIR, M.Wood, nil, "Wood Floor MV")
	dalle(-32, -8, -28, 24, 13, BOIS_CLAIR, M.Wood, nil, "Wood Floor MV")
	dalle(-8, 0, -28, -23, 13, BOIS_CLAIR, M.Wood, nil, "Wood Floor MV")
	dalle(-8, 0, -8, 24, 13, BOIS_CLAIR, M.Wood, nil, "Wood Floor MV")
	dalle(0, 32, -28, 24, 13, BOIS_CLAIR, M.Wood, nil, "Wood Floor MV")
	dalle(-32, 32, -28, 24, 26, rgb(70, 64, 58), M.WoodPlanks)

	-- Cave
	dalle(-16, 32, -28, 0, -13, rgb(112, 106, 100), M.Concrete, nil, "Concrete Wet MV")
	mur("x", 0, -16.5, 32.5, -13, 12, pierre, M.Cobblestone, {})
	mur("x", -28, -16.5, 32.5, -13, 12, pierre, M.Cobblestone, {})
	mur("z", -16, -28, 0, -13, 12, pierre, M.Cobblestone, {})
	mur("z", 32, -28, 0, -13, 12, pierre, M.Cobblestone, {})
	mur("z", 24, -28, 0, -13, 12, pierre, M.Cobblestone, { { -26.2, 3.2, 0, 9.5 } })

	-- Escaliers : marches décoratives + rampe invisible pour monter sans à-coups
	local function escalier(x, largeur, zDebut, zFin, yDebut, yFin, couleur, materiau)
		local n = 13
		local dz, dy = (zFin - zDebut) / n, (yFin - yDebut) / n
		for i = 1, n do
			local h = yDebut + dy * (if dy > 0 then i else i - 1)
			fantome(bloc("Marche", x, h - 0.4, zDebut + dz * (i - 0.5), largeur, 0.4, math.abs(dz) + 0.25, couleur, materiau, nil, nil, "Wood Floor MV"))
			if yFin > 0 then -- chemin d'escalier
				fantome(bloc("TapisMarche", x, h - 0.38, zDebut + dz * (i - 0.5), 3.6, 0.42, math.abs(dz) + 0.32, rgb(106, 36, 34), M.Fabric, nil, nil, "Fabric MV")).CastShadow = false
			end
			fantome(bloc("Contremarche", x, h - 1.3, zDebut + dz * (if dy > 0 then i - 1 else i), largeur, 1, 0.15, rgb(196, 188, 172), M.Wood))
		end
		local a, b = Vector3.new(x, yDebut, zDebut), Vector3.new(x, yFin, zFin)
		local r = bloc("Rampe", x, 0, 0, largeur, 0.5, (b - a).Magnitude, couleur, M.Wood, murs)
		r.CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, -0.25, 0)
		r.Transparency = 1
	end
	escalier(-4, 7, -9, -23, 0, 13, BOIS_CLAIR, M.Wood)
	escalier(28, 7, -12, -25, 0, -13, rgb(104, 82, 62), M.Wood)

	local function rambarde(x0, z0, x1, z1)
		local lx, lz = math.abs(x1 - x0), math.abs(z1 - z0)
		local garde = bloc("Garde", (x0 + x1) / 2, 13, (z0 + z1) / 2, math.max(lx, 0.3), 6, math.max(lz, 0.3), NOIR)
		garde.Transparency = 1
		local n = math.max(1, math.floor((lx + lz) / 7.5 + 0.5))
		for i = 1, n do
			local t = (i - 0.5) / n
			modele("Rail_A", x0 + (x1 - x0) * t, 12.9, z0 + (z1 - z0) * t, if lx > lz then 90 else 0, 0.6, 4, (lx + lz) / n)
		end
		for _, t in { 0, 1 } do
			modele("Newel_Post", x0 + (x1 - x0) * t, 13, z0 + (z1 - z0) * t, 0, 0.95, 5, 0.95)
		end
	end
	rambarde(0, -23, 0, -8)
	rambarde(-8, -8, 0, -8)

	-- Toit
	for _, s in { -1, 1 } do
		local t = bloc("Toit", 0, 0, 0, 39, 1, 58, rgb(40, 38, 42), M.RoofShingles, decor)
		t.CFrame = CFrame.new(17.2 * s, 33, -2) * CFrame.Angles(0, 0, math.rad(-22 * s))
	end
	for _, z in { 24, -28 } do
		for i = 0, 6 do
			bloc("Pignon", 0, 26 + i * 1.9, z, 64 - i * 9.4, 1.95, 1, facade, M.WoodPlanks)
		end
	end
end

------------------------------------------------ portes
-- Tout est taillé sur mesure dans l'ouverture : tableau, chambranles des deux côtés, feuillure et battant.
-- Aucun jour possible entre la porte et le mur.
local JOUE, SAILLIE = 0.18, 0.98 -- épaisseur du tableau ; débord de part et d'autre du mur (lambris compris)
local BOIS_PORTE, BOIS_CADRE = rgb(92, 58, 38), rgb(70, 44, 30)
local function encadrer(cadre, l, h, battant)
	local function piece(nom, x, y, z, sx, sy, sz, couleur)
		local q = fantome(bloc(nom, 0, 0, 0, sx, sy, sz, couleur or BOIS_CADRE, M.Wood, nil, nil, "Wood Floor MV"))
		q.CFrame = cadre * CFrame.new(x, y, z)
		return q
	end
	for _, s in { -1, 1 } do
		piece("Tableau_", s * (l / 2 - JOUE / 2 + 0.02), h / 2, 0, JOUE + 0.04, h, SAILLIE * 2)
		for _, f in { -1, 1 } do -- chambranle mouluré, à cheval sur le mur et le tableau
			piece("Chambranle", s * (l / 2 + 0.26), h / 2 + 0.05, f * (SAILLIE + 0.05), 0.9, h + 0.1, 0.18)
			piece("Moulure", s * (l / 2 + 0.6), h / 2 + 0.05, f * (SAILLIE + 0.12), 0.16, h + 0.1, 0.16)
			piece("Moulure", s * (l / 2 - 0.1), h / 2 - 0.05, f * (SAILLIE + 0.1), 0.1, h - 0.1, 0.14)
			piece("Socle_", s * (l / 2 + 0.26), 0.4, f * (SAILLIE + 0.08), 1, 0.8, 0.26)
		end
	end
	piece("Tableau_", 0, h - JOUE / 2 + 0.02, 0, l, JOUE + 0.04, SAILLIE * 2)
	for _, f in { -1, 1 } do
		piece("Chambranle", 0, h + 0.3, f * (SAILLIE + 0.06), l + 1.6, 0.9, 0.2)
		piece("Corniche_", 0, h + 0.84, f * (SAILLIE + 0.12), l + 1.9, 0.2, 0.36)
	end
	if battant then -- feuillure : le battant vient s'appuyer dessus, elle masque les bords
		for _, s in { -1, 1 } do
			piece("Feuillure", s * (l / 2 - JOUE - 0.09), h / 2, 0.36, 0.22, h, 0.18)
		end
		piece("Feuillure", 0, h - JOUE - 0.09, 0.36, l, 0.22, 0.18)
		piece("Seuil", 0, 0.03, 0, l, 0.08, SAILLIE * 2)
	end
end

-- Battant plein à six panneaux. `ajouter(sx, sy, sz, cf, couleur, matière)` crée une pièce dans son repère.
local function dessinerBattant(l, h, ajouter)
	local e = 0.3
	for _, f in { -1, 1 } do
		local function relief_(x, y, sx, sy, prof, couleur)
			ajouter(sx, sy, prof, CFrame.new(x, y, f * (e / 2 + prof / 2 - 0.01)), couleur)
		end
		local lp = (l - 1.35) / 2
		for _, r in { { -h / 2 + 1.75, 2.3 }, { 0.75, 2.6 }, { h / 2 - 1.15, 1.35 } } do
			for _, s in { -1, 1 } do
				local x = s * (lp / 2 + 0.19)
				relief_(x, r[1], lp + 0.16, r[2] + 0.16, 0.05, rgb(62, 38, 26))
				relief_(x, r[1], lp - 0.06, r[2] - 0.06, 0.1)
				relief_(x, r[1], lp - 0.42, r[2] - 0.42, 0.15, rgb(100, 64, 42))
			end
		end
		-- Plaque de propreté et bouton de laiton
		local laiton = rgb(150, 118, 62)
		ajouter(0.32, 1.1, 0.05, CFrame.new(l / 2 - 0.36, -0.55, f * (e / 2 + 0.02)), laiton, M.Metal)
		ajouter(0.13, 0.13, 0.3, CFrame.new(l / 2 - 0.36, -0.4, f * (e / 2 + 0.15)), laiton, M.Metal)
		boule(ajouter(0.36, 0.36, 0.3, CFrame.new(l / 2 - 0.36, -0.4, f * (e / 2 + 0.34)), laiton, M.Metal))
		ajouter(0.07, 0.17, 0.03, CFrame.new(l / 2 - 0.36, -0.82, f * (e / 2 + 0.05)), NOIR)
	end
end

-- `retourne` : s'ouvre de l'autre côté ; `angle` : ouverture maximale
local function creerPorte(id, x, y, z, axe, largeur, retourne, angle)
	local l = largeur or 5
	local cadre = CFrame.new(x, y, z) * (if axe == "x" then CFrame.new() else CFrame.Angles(0, math.rad(90), 0))
	if retourne then
		cadre *= CFrame.Angles(0, math.pi, 0)
	end
	encadrer(cadre, l, HP, true)
	local lb, hb = l - JOUE * 2 - 0.02, HP - JOUE - 0.08
	local p = bloc("Porte", 0, 0, 0, lb, hb, 0.3, BOIS_PORTE, M.Wood, murs, nil, "Wood Floor MV")
	local fermee = cadre * CFrame.new(0, hb / 2 + 0.07, 0.6)
	-- Gonds sur le bord gauche, au nu du chambranle : ouverte, elle dégage tout le passage
	local gond = CFrame.new(-lb / 2, 0, 0.15)
	local ouverte = fermee * gond * CFrame.Angles(0, math.rad(-(angle or 96)), 0) * gond:Inverse()
	p.CFrame = fermee
	dessinerBattant(lb, hb, function(sx, sy, sz, cf, couleur, materiau)
		local q = fantome(bloc("Battant", 0, 0, 0, sx, sy, sz, couleur or BOIS_PORTE, materiau or M.Wood, p, nil, if materiau then nil else "Wood Floor MV"))
		q.CFrame = fermee * cf
		q.CastShadow = false
		q.Massless = true
		q.Anchored = false
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0 = p, q, cf
		w.Parent = q
		return q
	end)

	local porte = { id = id, part = p, ouverte = false, cfFermee = fermee, cfOuverte = ouverte, siVerrou = nil }
	porte.invite = Carte.invite(p, "Ouvrir", "", function(joueur)
		if Carte.verrous[id] then
			if porte.siVerrou then
				porte.siVerrou(joueur)
			else
				Carte.jouer(p, "Poignee", 1.2)
				Carte.message(joueur, "C'est fermé à clé.")
			end
		else
			Carte.bouger(id, not porte.ouverte)
		end
	end, 7)
	Carte.portes[id] = porte
end
Carte.message = function(_joueur, _texte) end -- branché par Principal

function Carte.bouger(id, ouvrir, claquer)
	local porte = Carte.portes[id]
	if porte.ouverte == ouvrir then
		return
	end
	porte.ouverte = ouvrir
	porte.invite.ActionText = if ouvrir then "Fermer" else "Ouvrir"
	porte.part.CanCollide = false
	Carte.jouer(porte.part, if claquer then "Claque" else "GrincementCourt", if claquer then 3 else 0.7)
	local duree = if claquer then 0.15 else 0.7
	TweenService:Create(porte.part, TweenInfo.new(duree, Enum.EasingStyle.Quad), { CFrame = if ouvrir then porte.cfOuverte else porte.cfFermee }):Play()
	task.delay(duree, function()
		porte.part.CanCollide = not porte.ouverte
	end)
end

function Carte.verrouiller(id, ferme)
	Carte.verrous[id] = if ferme then true else nil
	if ferme then
		Carte.bouger(id, false)
	end
end

------------------------------------------------ meubles
-- Modèles 3D des packs gratuits officiels de Roblox (voir tools/extraire.luau).
-- Avant vers -Z, base centrée. La collision est assurée par des volumes invisibles (`coque`).
local NORD, SUD, EST, OUEST = Vector3.new(0, 0, -1), Vector3.new(0, 0, 1), Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0)
local function coque(x, y, z, sx, sy, sz, angle)
	local p = bloc("Coque", x, y, z, sx, sy, sz, NOIR, M.Wood, nil, angle)
	p.Transparency = 1
	p.CastShadow = false
	return p
end
-- Meuble solide posé au sol
local function meuble(nom, x, y, z, angle, sx, sy, sz, hauteur)
	local t = modele(nom, x, y, z, angle, sx, sy, sz).taille
	coque(x, y, z, t.X * 0.94, hauteur or t.Y, t.Z * 0.94, angle)
end
local function angleVers(face)
	return if face == NORD then 0 elseif face == SUD then 180 elseif face == EST then -90 else 90
end

-- Tout ce qui s'éteint : { pièce, couleur allumée, matière éteinte, couleur éteinte }
local ampoules, lumieresFixes, lumieresPetites = {}, {}, {}
local function source(parent, couleur, portee, force)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = couleur, portee, force, true
	l:SetAttribute("Base", force)
	l.Parent = parent
	parent:AddTag("Lustre")
	return l
end
local function lampe(x, y, z, portee, lustre)
	local haut = if lustre then 4.6 else 3.3
	if lustre then
		modele("DiningRoom_Chandelier_Off", x, y + 0.1 - haut, z, 0, 4.8, haut, 4.8)
	else
		modele("CeilingLight", x, y + 0.1 - haut, z, 0, 2.3, haut, 2.3)
	end
	local ampoule = boule(fantome(bloc("Lustre", x, y - haut + (if lustre then 0.9 else 0.35), z, 0.42, 0.42, 0.42, rgb(255, 214, 150), M.Neon)))
	ampoule.CastShadow = false
	table.insert(ampoules, { ampoule, rgb(255, 214, 150), M.Glass, rgb(70, 64, 56), true })
	table.insert(lumieresFixes, source(ampoule, rgb(255, 164, 92), (portee or 26) * 0.82, 0.42))
end
-- Lampe à abat-jour : la vraie source d'ambiance. `y` : dessus du meuble.
local function abatJour(x, y, z, echelle, nom)
	local e = echelle or 1
	local m = modele(nom or "Table_Lamp_A", x, y, z, 0, 1.75 * e, 3 * e, 1.75 * e)
	for _, p in m.pieces do
		p.CastShadow = false
		if p.Material == M.Neon then
			local allumee = rgb(255, 188, 104)
			p.Color = allumee
			table.insert(ampoules, { p, allumee, M.Fabric, rgb(120, 100, 76), false })
		end
	end
	local coeur = fantome(boule(bloc("Ampoule", x, y + 2 * e, z, 0.3, 0.3, 0.3, rgb(255, 220, 160), M.Neon)))
	coeur.CastShadow = false
	table.insert(ampoules, { coeur, rgb(255, 220, 160), M.Glass, rgb(120, 110, 90), false })
	table.insert(lumieresPetites, source(coeur, rgb(255, 146, 66), 15, 0.95))
end
-- Bougie : ne s'éteint jamais, même pendant la coupure
local function bougie(x, y, z, h)
	local haut = h or 0.8
	modele(if haut > 0.9 then "CandleOnly_Tall_A" elseif haut > 0.65 then "CandleOnly_Medium_A" else "CandleOnly_Short_A", x, y, z, x * 40, 0.5, haut, 0.5)
	local flamme = fantome(boule(bloc("Flamme", x, y + haut * 0.92, z, 0.11, 0.3, 0.11, rgb(255, 186, 86), M.Neon)))
	flamme.CastShadow = false
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = rgb(255, 132, 48), 10, 0.6
	l.Parent = flamme
	flamme:AddTag("Bougie")
end

-- "allume", "eteint" ou "secours" (seules les petites lampes marchent)
function Carte.lumieres(mode)
	for _, a in ampoules do
		local marche = if a[5] then mode == "allume" else mode ~= "eteint"
		a[1].Material = if marche then M.Neon else a[3]
		a[1].Color = if marche then a[2] else a[4]
	end
	for _, l in lumieresFixes do
		l.Enabled = mode == "allume"
	end
	for _, l in lumieresPetites do
		l.Enabled = mode ~= "eteint"
	end
	workspace:SetAttribute("Lumieres", mode)
end

-- Exécute `f` ; les lampes qu'elle pose ne dépendent pas du courant de la maison
function Carte.horsCourant(f)
	local listes = { { ampoules, #ampoules }, { lumieresFixes, #lumieresFixes }, { lumieresPetites, #lumieresPetites } }
	f()
	for _, l in listes do
		for i = #l[1], l[2] + 1, -1 do
			table.remove(l[1], i)
		end
	end
end

-- `face` : direction vers laquelle s'ouvre l'armoire
local function armoire(x, y, z, face)
	-- Volume invisible qui porte la collision et l'invite ; le meuble est creux :
	-- caché dedans, on voit la pièce à travers les persiennes
	local c = bloc("Armoire", x, y, z, 4.4, 8.4, 3.4, BOIS_SOMBRE, M.Wood)
	c.CFrame = CFrame.lookAt(c.CFrame.Position, c.CFrame.Position + face)
	c.Transparency = 1
	local function q(sx, sy, sz, cf, couleur)
		local p = fantome(bloc("Placard", 0, 0, 0, sx, sy, sz, couleur or rgb(92, 60, 42), M.Wood))
		p.CFrame = c.CFrame * cf
		return p
	end
	q(4.4, 8.4, 0.2, CFrame.new(0, 0, 1.6))
	for _, s in { -1, 1 } do
		q(0.2, 8.4, 3.4, CFrame.new(s * 2.1, 0, 0))
		-- Battant : cadre + lattes inclinées
		for _, dx in { 0.16, 1.92 } do
			q(0.28, 7.6, 0.22, CFrame.new(s * dx, 0, -1.6), rgb(124, 82, 56))
		end
		for _, dy in { -3.66, -0.2, 3.66 } do
			q(2, 0.3, 0.22, CFrame.new(s * 1.04, dy, -1.6), rgb(124, 82, 56))
		end
		for i = 0, 15 do
			local dy = if i < 8 then -3.3 + i * 0.4 else 0.2 + (i - 8) * 0.42
			q(1.55, 0.3, 0.05, CFrame.new(s * 1.04, dy, -1.6) * CFrame.Angles(math.rad(38), 0, 0), rgb(124, 82, 56)).CastShadow = false
		end
		local b = boule(q(0.26, 0.26, 0.26, CFrame.new(s * 0.18, -0.4, -1.8), rgb(176, 142, 74)))
		b.Material = M.Metal
	end
	q(4.7, 0.35, 3.7, CFrame.new(0, 4.25, 0), rgb(124, 82, 56))
	q(4.7, 0.4, 3.7, CFrame.new(0, -4, 0), rgb(124, 82, 56))
	table.insert(Carte.casiers, { part = c, invite = Carte.invite(c, "Se cacher", "Armoire") })
end


local function tapis(nom, x, y, z, long, large, angle)
	local m = modele(nom, x, y + 0.05, z, angle or 0, large, 0.1, long)
	for _, p in m.pieces do
		p.CastShadow = false
	end
end
-- Vrais tableaux de musée, choisis pour leur côté inquiétant
local PORTRAITS, PAYSAGES = { 29, 25, 24, 22, 17, 20, 18, 13, 15, 16, 23, 28, 8, 1, 31 }, { 2, 27, 3 }
local rangPortrait, rangPaysage = 0, 0
local function tableau(x, y, z, sx, sy, face, numero)
	if not numero then
		if sy >= sx then
			rangPortrait += 1
			numero = PORTRAITS[(rangPortrait - 1) % #PORTRAITS + 1]
		else
			rangPaysage += 1
			numero = PAYSAGES[(rangPaysage - 1) % #PAYSAGES + 1]
		end
	end
	modele("Peinture" .. numero, x, y - sy / 2, z, angleVers(face), sx, sy, 0.35)
end
local function etagere(x, y, z, l, angle, haut)
	local n = math.max(1, math.floor(l / 4.4 + 0.5))
	local cf = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(angle), 0)
	for i = 1, n do
		local c = cf * CFrame.new(-l / 2 + l * (i - 0.5) / n, 0, 0)
		modele(if haut then "Furniture_BookShelf_B" else "Furniture_Bookshelf_B", c.X, y, c.Z, angle, l / n, haut or 8.6, 1.75)
	end
	coque(x, y, z, l, haut or 8.6, 1.8, angle)
end
local function chaise(x, y, z, angle, nom)
	modele(nom or "Kitchen_DiningChair", x, y, z, angle)
	coque(x, y, z, 1.7, 2.1, 1.7, angle)
end
local function assise(nom, x, y, z, angle)
	modele(nom, x, y, z, angle)
	coque(x, y, z, 3.2, 2.6, 3, angle)
end
local function mannequin(x, y, z, angle)
	modele("Mannequin_Corrupted", x, y, z, angle)
	coque(x, y, z, 1.5, 6, 1.5)
end
local function tonneau(x, y, z)
	cylindre("Tonneau", x, y, z, 2.5, 3.6, rgb(112, 76, 48), M.Wood, "Wood Floor Rough MV")
	for _, dy in { 0.35, 1.7, 3 } do
		cylindre("Cercle", x, y + dy, z, 2.6, 0.22, rgb(70, 62, 56), M.CorrodedMetal)
	end
	coque(x, y, z, 2.4, 3.6, 2.4)
end

-- Boîte à outils des autres lieux (Vestibule, Envers)
Carte.outils = {
	bloc = bloc, fantome = fantome, boule = boule, cylindre = cylindre, placer = placer, modele = modele, coque = coque, meuble = meuble,
	source = source, lampe = lampe, abatJour = abatJour, bougie = bougie, armoire = armoire, tapis = tapis, tableau = tableau,
	encadrer = encadrer, dessinerBattant = dessinerBattant, decor = decor, murs = murs, maison = maison, JOUE = JOUE,
}

local function meubler()
	-- Entrée
	tapis("Khamseh Carpet", 0, 0, 12, 17, 8)
	meuble("Furniture_Console_A", -6.3, 0, 19, -90, 5, 3, 2.1)
	abatJour(-6.4, 3, 20.6)
	modele("PhotoAlbum", -6.2, 3, 18.4, -70)
	modele(" Sculpture_Mans Bust", -6.4, 3, 17.1, -90, 1.1, 2.3, 1)
	tableau(-7.3, 7.6, 19, 3.2, 4.1, EST)
	tableau(7.3, 7.4, 4.5, 3.2, 4.1, OUEST)
	meuble("Furniture_Foyer_EntryWay_Bench", 6.3, 0, 19.4, 90, 4.9, 2.5, 2.1)
	tableau(7.3, 7.4, 19.4, 3.2, 4.1, OUEST)
	modele("Furniture_FloorCoatRack", 6.4, 0, 16)
	coque(6.4, 0, 16, 1, 5, 1)
	modele("Rubber_Plant", -6.3, 0, 14.9, 0, 2.6, 5, 2.6)
	modele("Asklepios_LG", 5.8, 0, 2.6, 120, 2.9, 7.2, 2.5)
	coque(5.8, 0, 2.6, 2.4, 7, 2.2)
	modele("Newspaper_Driveway", 1.8, 0.1, 21, 30)

	-- Salon
	tapis("Rug 4", -20, 0, 12, 15, 13, 90)
	modele("Couch_Quad_Dark", -20, 0, 19.2, 0, 10.6, 3.85, 4.2)
	coque(-20, 0, 18.8, 10, 2.1, 3.2)
	coque(-20, 0, 20.6, 10, 3.7, 1)
	meuble("Furniture_CoffeeTable", -20, 0, 12, 0, 6, 1.8, 3.2)
	modele("Prop_ChessBoard", -21.6, 1.8, 12, 20, 1.7, 0.5, 1.7)
	modele("Stemware_Glass_Empty", -18, 1.8, 11.2)
	bloc("Cheminee", -30.4, 0, 4.4, 2.2, 6.5, 7, rgb(126, 92, 80), M.Brick)
	bloc("Cheminee", -30.6, 6.5, 4.4, 1.8, 5.4, 5, rgb(126, 92, 80), M.Brick)
	bloc("Atre", -29.4, 0, 4.4, 2.6, 0.35, 7.6, rgb(120, 114, 108), M.Pavement, nil, nil, "Flagstone MV")
	bloc("Foyer", -29.28, 0.35, 4.4, 0.1, 4, 4, NOIR, M.Slate)
	bloc("Tablette", -30, 6.4, 4.4, 3.2, 0.45, 8, rgb(92, 58, 38), M.Wood, nil, nil, "Wood Floor MV")
	for i, dz in { -0.7, 0, 0.7 } do -- bûches et braises : le feu ne meurt jamais
		cylindre("Buche", -28.75, 0.4 + (i % 2) * 0.3, 4.4 + dz, 0.45, 0.1, rgb(48, 34, 26), M.Wood).Size = Vector3.new(1.3, 0.5, 0.5)
	end
	local braise = fantome(bloc("Braise", -28.8, 0.4, 4.4, 0.9, 0.2, 2, rgb(255, 96, 26), M.Neon))
	local feu = Instance.new("Fire")
	feu.Size, feu.Heat, feu.Color, feu.SecondaryColor = 3, 4, rgb(255, 150, 60), rgb(190, 50, 20)
	feu.Parent = braise
	local lueur = Instance.new("PointLight")
	lueur.Color, lueur.Range, lueur.Brightness = rgb(255, 118, 44), 20, 1.4
	lueur.Parent = braise
	braise:AddTag("Bougie")
	modele("Fireplace_Tools", -28.6, 0.35, 7.6, -90, 1.4, 2.7, 0.7)
	modele("Deer_Trophy", -28, 7.3, 4.4, -90, 3.4, 4.6, 3.5)
	modele(" Barn owl_L", -29.8, 6.85, 7.2, -110, 1.7, 2.3, 1.8)
	meuble("Furniture_SideTable_B", -10.4, 0, 20.2, 90, 3.6, 3.2, 2.6) -- guéridon du téléphone
	abatJour(-10.4, 3.2, 21.6, 0.85, "Table_Lamp_B")
	meuble("Furniture_SideTable_B", -30, 0, 9.8, -90, 2.3, 2.6, 2.2)
	abatJour(-30, 2.6, 9.8, 1.1)
	meuble("Furniture_Credenza_A", -30, 0, 19.2, -90, 6.4, 2.6, 2.5)
	bloc("Tele", -30, 2.6, 19.2, 1.9, 2.7, 3.4, rgb(66, 44, 32), M.Wood, nil, nil, "Wood Floor MV")
	fantome(bloc("Tele", -29.02, 2.85, 19.45, 0.12, 2.2, 2.6, rgb(26, 24, 24), M.SmoothPlastic))
	local ecran = fantome(bloc("Ecran", -28.94, 3, 19.45, 0.06, 1.9, 2.3, rgb(16, 20, 22), M.Glass))
	ecran.Reflectance = 0.12
	modele("VHS_Stack1", -30, 2.6, 22.2, -90, 1, 1, 0.8)
	modele("Radio", -30, 2.6, 16.6, -90, 1.6, 1.2, 0.9)
	assise("ArmChair", -26.6, 0, 14.6, 115)
	assise("Couch_Single_Dark", -11.8, 0, 5.2, -50)
	modele("Rubber_Plant", -30.2, 0, 22.9, 40, 2.2, 5, 2.2)
	tableau(-14.5, 7.4, 0.7, 4.6, 3.6, SUD)
	tableau(-26, 7.4, 0.7, 3.2, 4.1, SUD)

	-- Cuisine
	for i, nom in { "Furniture_Kitchen_LowerCabinetDoors", "Lower-SingleCabinetDrawers", "Furniture_Kitchen_LowerCabinetDoors_Sink", "Lower-Dishwasher", "Furniture_Kitchen_LowerCabinetDoors" } do
		modele(nom, 30.05, 0, 0.6 + i * 3.6, 90, 3.6, if i == 3 then 5.2 else 3.7, 3)
	end
	coque(30.05, 0, 11.4, 2.9, 3.7, 18)
	for _, z in { 4.2, 7.1, 16.9 } do
		modele("Furniture_Kitchen_UpperSmallMiddleCabinet", 30.6, 7.6, z, 90, 3, 2.8, 1.8)
	end
	meuble("Furniture_Kitchen_Fridge_Normal", 26.4, 0, 2, 180, 4.6, 7.4, 3)
	meuble("Furniture_Kitchen_Oven", 25.4, 0, 22, 0, 3.8, 3.7, 2.9)
	modele("TeaKettle", 24.6, 3.65, 22.3, 60)
	modele("Pan_Sauce", 26.3, 3.65, 21.8, 200)
	modele("CoffeeMachine", 30.4, 3.7, 16.6, 90)
	modele("UtensilHolder", 30.6, 3.7, 14.6, 90)
	modele("Bowl_Stack", 30.4, 3.7, 7.8, 20)
	modele("Plate_Stack", 30.2, 3.7, 6, 0)
	modele("DecorativeBowl1", 30, 3.7, 3.8, 0)
	abatJour(30.3, 3.7, 19.3, 0.85)
	meuble("Kitchen_DiningTable", 17.5, 0, 13, 0, 8, 3, 4.4)
	modele("Candelabra", 17.5, 3, 13, 10, 2.2, 2.4, 1.3)
	bougie(17.5, 5.1, 13, 0.5)
	modele("DinnerwareSet_1", 15, 3, 11.9, 180)
	modele("DinnerwareSet_2", 20, 3, 11.9, 180)
	modele("DinnerwareSet_1", 20, 3, 14.2, 0)
	chaise(15.6, 0, 10, 180)
	chaise(19.4, 0, 10, 180)
	chaise(15.6, 0, 16.2, 15)
	chaise(21.6, 0, 17.4, 70)
	meuble("Furniture_DiningRoom_Hutch", 9.9, 0, 19, -90, 8, 8.4, 2.6)
	fantome(bloc("Calendrier", 12.6, 5.5, 0.62, 2, 2.8, 0.1, BLANC_SALE, M.Cardboard))
	tapis("Kitchen_Mat", 26.8, 0, 11.4, 3, 5, 90)

	-- Couloirs
	for i = 0, 3 do
		tapis("Shirvan Kilim", -22.8 + i * 15.2, 0, -4, 15, 5, 90)
		tapis("Ushak prayer rug", -22.8 + i * 15.2, 13, -4, 15, 5, 90)
	end
	for _, c in { { -25.5, 0 }, { 12, 0 }, { -26, 13 }, { 27, 13 } } do
		meuble("Furniture_Console_A", c[1], c[2], -1.35, 0, 4.4, 2.8, 1.5)
		abatJour(c[1] - 1.2, c[2] + 2.8, -1.35, 0.9, if c[2] == 0 then nil else "Table_Lamp_B")
	end
	modele("Gramophone", 13, 2.8, -1.5, 25, 1.3, 2.3, 2.6)
	modele("Womans_Bust", -24.6, 2.8, -1.3, 10, 1.1, 1.8, 0.8)
	modele("Decorative_ Bottles", 27.8, 15.8, -1.3, 0)
	modele("Prop_RavenTaxidermy_L", -24.8, 15.8, -1.3, 20)
	for _, x in { -27, -11, 11, 27 } do
		tableau(x, 7.7, -0.7, 3, 3.9, NORD)
		tableau(x, 20.7, -0.7, 3, 3.9, NORD)
	end

	-- Bibliothèque
	etagere(-27.2, 0, -26.5, 8, 180, 10.8)
	etagere(-12.9, 0, -26.5, 8, 180, 10.8)
	etagere(-9.5, 0, -17, 10, 90, 10.8)
	tapis("Rug 2", -20.6, 0, -17, 13, 9.6, 90)
	meuble("Furniture_Study_Desk", -21, 0, -17, 0, 7.4, 3.2, 3.8)
	abatJour(-18.7, 3.2, -16.6, 0.9, "Table_Lamp_B")
	bougie(-23.6, 3.2, -16.2)
	modele("Book_Open", -21, 3.2, -17.6, 5)
	modele("Paper_Stack", -19.4, 3.2, -17.9, 15)
	chaise(-21, 0, -20, 180, "Study_OfficeChair")
	meuble("GrandfatherClock", -30.5, 0, -11.4, -90, 2.9, 9, 1.7)
	assise("Couch_Single_Dark", -28, 0, -15, -110)
	modele("Earth Globe", -12.6, 0, -22, 0, 3.2, 2.9, 3.2)
	coque(-12.6, 0, -22, 2.4, 2.6, 2.4)

	-- Débarras et buanderie
	meuble("Metal Shelf", 4, 0, -26.6, 180, 6, 8.3, 1.9)
	mannequin(6.3, 0, -23.4, 165)
	for i = 0, 2 do
		bloc("Carton", 1.9 + (i % 2) * 0.4, i * 2, -20 + i * 0.4, 2.4, 2, 2.6, rgb(150, 116, 78), M.Cardboard, nil, i * 13)
	end
	modele("GamesStackedGroup1", 2, 0, -16.6, 70)
	modele("Cobweb_B", 1.6, 8.4, -26.5, 135, 4.2, 3.4, 0.1)
	meuble("Lower-Dishwasher", 10, 0, -25.7, 180, 3, 3.6, 3.1)
	meuble("Lower-Dishwasher", 13.2, 0, -25.7, 180, 3, 3.6, 3.1)
	bougie(10, 3.6, -26.4, 0.7)
	for i = 0, 2 do -- draps suspendus : on ne voit pas derrière
		fantome(bloc("Drap", 11 + i * 4.6, 2.4, -19 + (i % 2) * 1.6, 3.8, 6.4, 0.12, rgb(214, 208, 194), M.Fabric, nil, nil, "Fabric MV"))
	end
	bloc("Corde", 16, 8.8, -19, 15, 0.08, 0.08, rgb(120, 104, 80), M.Fabric)

	-- Ma chambre
	modele("Furniture_SonsBedroom_FullBed", -27.6, 13, 18.9, 0, 8, 4.1, 8.8)
	coque(-27.6, 13, 18.9, 6.6, 2.8, 8.6)
	meuble("Furniture_KidsRoom_Nightstand", -22.2, 13, 21.8, 0, 2.6, 2.6, 2.4)
	abatJour(-22.2, 15.6, 21.8, 0.85)
	tapis("Carpet 1", -19, 13, 11, 12, 7.4, 90)
	meuble("Furniture_RoomAgnostic_Console_B", -10.2, 13, 15, 90, 6.4, 3.2, 2.8)
	bougie(-10.3, 16.2, 17.2, 0.7)
	chaise(-12.8, 13, 15, -90)
	meuble("Furniture_KidsRoom_TallDresser", -30.2, 13, 6.4, -90, 4.4, 4.8, 2.3)
	modele("GamesStackedGroup3", -30.2, 17.8, 6.8, -80)
	modele("Soccer_Ball", -25.4, 13.05, 7.4)
	modele("Couch_Ottoman_Dark", -16.8, 13, 19.6, 20)
	coque(-16.8, 13, 19.6, 2.3, 2, 2.8, 20)
	tableau(-31.3, 20.4, 6.4, 3, 3.9, EST)

	-- Chambre d'Emma
	modele("Furniture_DaughterBedroom_FullBed", 27.6, 13, -22.9, 180, 8, 4.1, 8.8)
	coque(27.6, 13, -22.9, 6.6, 2.8, 8.6)
	tapis("Rug 2", 18.6, 13, -18, 12, 9, 90)
	meuble("Furniture_RoomAgnostic_Console_B", 12, 13, -26, 180, 5.4, 2.8, 2.6)
	abatJour(13.9, 15.8, -26.3, 0.8)
	meuble("Furniture_KidsRoom_Chest", 10, 13, -14, -90, 5, 2.4, 2.6)
	modele("DogSculpture_Medium_Corrupted", 10, 15.4, -12.8, -90, 1.2, 2, 2)
	modele("Prop_ChessBoard", 10, 15.4, -15, -90, 1.5, 0.4, 1.5)
	mannequin(9.9, 13, -20.6, -120)
	modele("Soccer_Ball", 22.6, 13.05, -15)
	for i = 0, 5 do -- bâtons comptés sur le mur
		fantome(bloc("Griffure", 15.6 + i * 0.6, 18.5, -27.42, 0.1, 2 + (i % 3) * 0.3, 0.06, rgb(60, 20, 20), M.SmoothPlastic))
	end

	-- Chambre de Mamie
	modele("Furniture_GrandparentsBedroom_KingBedFrame", -21.3, 13, -22.7, 180, 9.2, 5.2, 9.4)
	coque(-21.3, 13, -22.7, 7.6, 2.5, 9.2)
	tapis("Rug 4", -20, 13, -13.8, 13, 8, 90)
	meuble("Furniture_ParentsRoom_Nightstand", -15.2, 13, -26, 180, 2.5, 2.6, 2.4)
	abatJour(-14.5, 15.6, -26.6, 0.6)
	meuble("Furniture_ParentsRoom_WideDresser", -9.9, 13, -20, 90, 6.4, 4, 2.3)
	modele("Antique Box_Perfume Bottles", -9.8, 17, -18.6, 90)
	bougie(-9.8, 17, -21.6, 0.9)
	tableau(-8.75, 21.4, -20, 5, 3.6, OUEST, 21) -- miroir
	assise("RockingChair", -28.6, 13, -12.6, -125)
	for i = 0, 2 do
		tableau(-31.3, 20.6, -26 + i * 2.1, 1.7, 2.2, EST)
	end

	-- Salle de bain
	local email = rgb(222, 218, 206)
	for _, s in { -1, 1 } do
		bloc("Baignoire", 28 + s * 2.1, 13.3, 17.3, 0.5, 2.4, 7.4, email, M.Marble)
		cylindre("Baignoire", 28, 13.3, 17.3 + s * 3.7, 4.7, 2.4, email, M.Marble)
		cylindre("Pied", 28 + s * 1.8, 13, 17.3 + 3.2, 0.5, 0.4, rgb(150, 116, 58), M.Metal)
		cylindre("Pied", 28 + s * 1.8, 13, 17.3 - 3.2, 0.5, 0.4, rgb(150, 116, 58), M.Metal)
	end
	bloc("Baignoire", 28, 13.3, 17.3, 4.2, 1.6, 7.4, email, M.Marble)
	local eau = fantome(bloc("Eau", 28, 15.2, 17.3, 3.9, 0.35, 7.4, rgb(30, 12, 12), M.Glass))
	eau.Reflectance = 0.2
	coque(28, 13, 17.3, 4.8, 2.7, 11)
	cylindre("Robinet", 28, 15.7, 21.8, 0.25, 1.3, rgb(170, 140, 80), M.Metal)
	for i = 0, 7 do
		fantome(bloc("Rideau", 25.2 + (i % 2) * 0.18, 13.7, 17.7 + i * 0.55, 0.2, 8.2, 0.6, rgb(206, 200, 184), M.Fabric, nil, nil, "Fabric MV"))
	end
	modele("Furniture_Kitchen_LowerCabinetDoors_Sink", 10.1, 13, 12, -90, 4.1, 4.48, 3.1)
	coque(10.1, 13, 12, 2.9, 2.6, 4)
	tableau(8.7, 19.2, 12, 4, 3.4, EST, 21)
	bougie(9, 16.2, 10.6, 0.6)
	cylindre("WC", 11.4, 13, 21, 1.5, 1.4, email, M.Marble)
	boule(fantome(bloc("WC", 11.5, 13.7, 21, 2.5, 1.5, 2, email, M.Marble)))
	boule(fantome(bloc("Lunette", 11.6, 15, 21, 2.5, 0.35, 2, rgb(96, 62, 42), M.Wood)))
	bloc("WC", 9.5, 14.6, 21, 1.2, 2.2, 2.5, email, M.Marble)
	coque(11, 13, 21, 3, 2.2, 2.2)
	meuble("Furniture_SideTable_A", 30.4, 13, 9.4, 0, 1.8, 2.6, 1.8)
	abatJour(30.4, 15.6, 9.4, 0.8)
	tapis("Kitchen_Mat", 23.4, 13, 17.6, 3, 5, 90)

	-- Bureau
	meuble("Furniture_Study_Desk", 0, 13, 20.6, 0, 8, 3.2, 3.8)
	abatJour(-3.1, 16.2, 21.2, 0.85, "Table_Lamp_B")
	modele("Camera_Polaroid", 1, 16.2, 21.4, 20)
	bougie(3.4, 16.2, 21.6, 0.6)
	chaise(0, 13, 17.4, 180, "Study_OfficeChair")
	etagere(-6.5, 13, 9, 9, 270)
	meuble("Furniture_FilingCabinet", -6.2, 13, 21.6, -90, 2.2, 3, 2.4)
	tapis("Carpet 1", 0, 13, 11, 13, 7.6)
	modele("Piano", 4.6, 13, 11.2, 0, 4.8, 4.1, 8.2)
	coque(5, 13, 12.2, 3.8, 3.8, 5.8)
	coque(4.6, 13, 7.6, 2, 1.5, 1)
	tableau(7.3, 20.4, 11, 3.2, 4.1, OUEST)

	-- Cave
	for i = 0, 3 do
		tonneau(-13.4 + (i % 2) * 3, -13, -25 + (i // 2) * 3.2)
	end
	bougie(-13.3, -9.4, -21.8, 1)
	meuble("Metal Shelf", 3.2, -13, -1.6, 0, 5.6, 8.3, 2)
	meuble("Metal Shelf", 8.9, -13, -1.6, 0, 5.6, 8.3, 2)
	bloc("Chaudiere", 19.5, -13, -4, 5, 0.6, 5, METAL, M.CorrodedMetal)
	cylindre("Chaudiere", 19.5, -12.4, -4, 4.8, 7.2, rgb(118, 96, 82), M.CorrodedMetal)
	cylindre("Cerclage", 19.5, -10.6, -4, 5, 0.4, METAL, M.Metal)
	cylindre("Cerclage", 19.5, -7.2, -4, 5, 0.4, METAL, M.Metal)
	coque(19.5, -13, -4, 4.8, 8, 4.8)
	cylindre("Tuyau", 19.5, -5.2, -4, 1.1, 4.2, METAL, M.CorrodedMetal)
	local tuyau = cylindre("Tuyau", 2, -2.6, -14, 0.7, 36, METAL, M.CorrodedMetal)
	tuyau.CFrame = CFrame.new(2, -2.3, -14)
	for i = 0, 1 do
		bloc("Pilier", -4 + i * 14, -13, -14, 1.4, 12, 1.4, rgb(116, 84, 58), M.Wood, nil, nil, "Wood Floor Rough MV")
	end
	modele("Furniture_SonsBedroom_FullBed", -12.9, -13, -5, 0, 5, 3, 6.6)
	coque(-12.9, -13, -5, 4, 2.1, 6.4)
	assise("RockingChair", -6.5, -13, -6, 90)
	meuble("Furniture_WorksStation", 13.5, -13, -26, 180, 8, 6, 2.8, 3.4)
	modele("Ritual_Candle_Group_D_Off", -8.4, -13, -9.4, 0, 1.4, 2, 1.1)
	bougie(-8.9, -13, -9, 0.7)
	modele("Bones_Assortment", -7.4, -13, -9.8, 40)
	mannequin(5.5, -13, -24.5, 150)
	modele("Cobweb_B", -14.6, -5.2, -26.6, 135, 4.6, 3.6, 0.1)
	modele("Cobweb_A", 22.4, -4.2, -1.8, -45, 5, 2, 0.1)
	modele("Cobweb_B", 30.7, 7.8, 0.9, 135 + 90, 3, 3, 0.1)

	-- Cachettes
	armoire(-10.6, 0, 3, OUEST)
	armoire(-29.8, 0, -22.4, EST)
	armoire(10.2, 0, -12, EST)
	armoire(-15, 13, 2.2, SUD)
	armoire(12, 13, 2.2, SUD)
	armoire(30, 13, -11, OUEST)
	armoire(-14.2, -13, -14, EST)

	for _, l in {
		{ 0, 11.9, 12, 26, true }, { -20, 11.9, 12, 30, true }, { 20, 11.9, 12, 30 }, { -20, 11.9, -4 }, { 14, 11.9, -4 }, { -20, 11.9, -18, 28, true },
		{ 4, 11.9, -17, 18 }, { 16, 11.9, -16, 24 }, { -20, 24.9, -4 }, { 14, 24.9, -4 }, { 4, 24.9, -18, 24 }, { -20, 24.9, -17, 26, true },
		{ 20, 24.9, -17, 26 }, { -20, 24.9, 12, 28 }, { 20, 24.9, 12, 28 }, { 0, 24.9, 12, 22 }, { 4, -1.1, -14, 34 },
	} do
		lampe(l[1], l[2], l[3], l[4], l[5])
	end
end

local function finitions()
	-- Parquets, carrelages et plafonds, pièce par pièce
	local CHENE, NOYER = rgb(176, 122, 82), rgb(128, 82, 56)
	local sols = {
		Entree = { NOYER, "Wood Floor Herringbone MV" }, Salon = { NOYER, "Wood Floor Herringbone MV" }, Couloir = { CHENE, "Wood Floor MV" }, Bibliotheque = { NOYER, "Wood Floor Herringbone MV" },
		Debarras = { CHENE, "Wood Floor Rough MV" }, Palier = { CHENE, "Wood Floor MV" }, Galerie = { CHENE, "Wood Floor MV" }, ChambreMamie = { NOYER, "Wood Floor MV" },
		ChambreEmma = { CHENE, "Wood Floor MV" }, MaChambre = { CHENE, "Wood Floor MV" }, Bureau = { NOYER, "Wood Floor Herringbone MV" },
	}
	for nom, z in Plan.Zones do
		if not z.sol and z[1] > -300 then -- la maison seulement
			local s = sols[nom]
			local matiere = if s then M.Wood elseif nom == "Cave" then M.Concrete else M.CeramicTiles
			local couleur = if s then s[1] elseif nom == "Cave" then rgb(112, 106, 100) elseif nom == "SalleDeBain" then rgb(188, 192, 184) else rgb(176, 166, 146)
			local p = fantome(bloc("Sol", (z[1] + z[2]) / 2, z[5], (z[3] + z[4]) / 2, z[2] - z[1], 0.05, z[4] - z[3], couleur, matiere, nil, nil, if s then s[2] elseif nom == "Cave" then "Concrete Wet MV" else nil))
			p.CastShadow = false
			if nom ~= "Cave" then
				local plafond = fantome(bloc("Plafond", (z[1] + z[2]) / 2, z[5] + 11.92, (z[3] + z[4]) / 2, z[2] - z[1], 0.06, z[4] - z[3], rgb(196, 184, 160), M.Plaster))
				plafond.CastShadow = false
			end
		end
	end
	-- Poutres du plafond de la cave et de l'étage
	for i = -3, 3 do
		fantome(bloc("Poutre", i * 9.5, 24.1, -2, 0.8, 0.9, 51, rgb(108, 72, 48), M.Wood, nil, nil, "Wood Floor Rough MV")).CastShadow = false
		if i > -2 and i < 3 then
			fantome(bloc("Poutre", i * 9.5, -2.1, -14, 0.8, 1, 27, rgb(108, 76, 52), M.Wood, nil, nil, "Wood Floor Rough MV")).CastShadow = false
		end
	end
	-- Radiateurs en fonte
	local function radiateur(x, y, z, angle)
		local cf = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(angle), 0)
		for i = -4, 4 do
			local e = boule(fantome(bloc("Radiateur", 0, 0, 0, 0.36, 2.5, 0.75, rgb(206, 198, 178), M.Metal)))
			e.CFrame = cf * CFrame.new(i * 0.4, 1.45, 0)
			e.CastShadow = false
		end
		fantome(bloc("Radiateur", 0, 0, 0, 3.7, 0.18, 0.25, rgb(190, 182, 162), M.Metal)).CFrame = cf * CFrame.new(0, 0.6, 0)
		fantome(bloc("Radiateur", 0, 0, 0, 3.7, 0.18, 0.25, rgb(190, 182, 162), M.Metal)).CFrame = cf * CFrame.new(0, 2.2, 0)
	end
	radiateur(-30.9, 0, 13.2, 90)
	radiateur(30.9, 13, -4, 90)
	radiateur(-30.9, 13, -4, 90)
	radiateur(-19.6, 13, 22.9, 0)
end

-- Hauteur du terrain : plat et boueux près de l'allée, vallonné au loin
local function relief(x, z)
	local ondule = math.noise(x / 14, z / 14, 3.7)
	local allee = math.clamp((math.abs(x) - 6) / 5, 0, 1)
	local bord = math.max(math.abs(x) - 26, z - 98, -34 - z, 0)
	return -0.65 + allee * (0.85 + ondule * 0.55) + math.min(bord, 60) * (0.09 + ondule * 0.07)
end

-- Vrai terrain Roblox : son herbe 3D ondule au vent. On laisse un vide autour de la maison et de la cave.
local function terrain()
	local T = workspace.Terrain
	local HERBE, FEUILLES, BOUE = M.Grass, M.LeafyGrass, M.Mud
	T:SetMaterialColor(HERBE, rgb(62, 68, 44))
	T:SetMaterialColor(FEUILLES, rgb(72, 62, 42))
	T:SetMaterialColor(BOUE, rgb(58, 46, 36))
	local x0, y0, z0, nx, ny, nz = -124, -12, -104, 62, 7, 64
	local mat, occ = table.create(nx), table.create(nx)
	for i = 1, nx do
		local x = x0 + i * 4 - 2
		mat[i], occ[i] = table.create(ny), table.create(ny)
		for j = 1, ny do
			mat[i][j], occ[i][j] = table.create(nz), table.create(nz)
			for k = 1, nz do
				local z = z0 + k * 4 - 2
				local maison_ = math.abs(x) < 39 and z > -35 and z < 33
				local o = if maison_ then 0 else math.clamp((relief(x, z) - (y0 + (j - 1) * 4)) / 4, 0, 1)
				local tache = math.noise(x / 9, z / 9, 8.1)
				occ[i][j][k] = o
				mat[i][j][k] = if o <= 0 then M.Air elseif math.abs(x) < 8 and z > 24 or tache > 0.42 then BOUE elseif tache < -0.12 then FEUILLES else HERBE
			end
		end
	end
	T:WriteVoxels(Region3.new(Vector3.new(x0, y0, z0), Vector3.new(x0 + nx * 4, y0 + ny * 4, z0 + nz * 4)), 4, mat, occ)
end

local function jardin()
	terrain()
	local herbe, terre = rgb(74, 62, 50), rgb(112, 104, 96)
	for _, r in { { -110, 110, 24.5, 130 }, { -110, 110, -90, -28.5 }, { -110, -32.5, -28.5, 24.5 }, { 32.5, 110, -28.5, 24.5 } } do
		dalle(r[1], r[2], r[3], r[4], -0.2, herbe, M.Mud, 2, "Mud MV")
	end
	bloc("Allee", 0, -0.25, 58, 7, 0.2, 66, terre, M.Asphalt, nil, nil, "Gravel Puddle MV")
	bloc("Perron", 0, -0.4, 28, 14, 0.4, 7, rgb(112, 84, 62), M.Wood, nil, nil, "Wood Floor Rough MV")
	bloc("Auvent", 0, 10.5, 28, 15, 0.5, 8, rgb(44, 40, 42), M.RoofShingles)
	for _, s in { -1, 1 } do
		bloc("Poteau", 6.4 * s, 0, 31, 0.7, 10.5, 0.7, BOIS_SOMBRE)
		for i = 0, 11 do
			-- Vieille clôture : piquets de travers, une lisse tombée ici et là
			local z = 32 + i * 5
			local piquet = fantome(bloc("Piquet", 5.4 * s, -0.8, z, 0.34, 2.9 + (i * 7 % 4) * 0.12, 0.34, BOIS_SOMBRE, M.Wood, nil, nil, "Wood Floor Rough MV"))
			piquet.CFrame *= CFrame.Angles(math.rad((i * 37 + s * 11) % 13 - 6), 0, math.rad((i * 53) % 15 - 7))
			for n, h in { 0.55, 1.35 } do
				local lisse = fantome(bloc("Lisse", 5.4 * s, h, z + 2.5, 0.16, 0.3, 5.1, BOIS_SOMBRE, M.Wood, nil, nil, "Wood Floor Rough MV"))
				if (i * 5 + n * 3 + s) % 7 == 0 then
					lisse.CFrame = CFrame.new(5.4 * s, 0.55, z + 2.4) * CFrame.Angles(math.rad(13), 0, 0)
				end
			end
		end
	end
	-- Limites invisibles
	for _, l in { { 0, 96, 60, 1 }, { -24, 60, 1, 74 }, { 24, 60, 1, 74 } } do
		bloc("Limite", l[1], -1, l[2], l[3], 30, l[4], NOIR, nil, decor).Transparency = 1
	end
	local alea = Random.new(3)
	local function libre(x, z)
		return not (math.abs(x) < 46 and z < 36 and z > -40)
	end
	for i = 1, 78 do -- forêt morte, plus dense au fond
		local x, z = alea:NextNumber(-100, 100), alea:NextNumber(-78, 134)
		if (math.abs(x) > 14 or z > 104) and libre(x, z) then
			local h = alea:NextNumber(17, 34)
			modele("Meshes/Dogwood Trees 01_Trunk", x, relief(x, z) - 0.8, z, i * 47, h * alea:NextNumber(0.6, 0.9), h, h * alea:NextNumber(0.6, 0.9))
		end
	end
	for i = 1, 74 do -- sous-bois
		local x, z = alea:NextNumber(-46, 46), alea:NextNumber(34, 112)
		if (math.abs(x) > 8.5 or z > 98) and libre(x, z) then
			local y, t, genre = relief(x, z) - 0.25, alea:NextNumber(0.7, 1.25), i % 7
			if genre == 0 then
				modele("BranchVar01", x, y, z, i * 61, 7 * t, 1 * t, 3.4 * t)
			elseif genre <= 2 then
				modele("RhododendronVar01_Wet", x, y, z, i * 83, 5 * t, 3.4 * t, 5.4 * t)
			else
				modele("Fern_Var01_Wet", x, y, z, i * 71, 6 * t, 2.7 * t, 6.2 * t)
			end
		end
	end
	for _, c in { { -14, 44 }, { 14, 52 }, { -14, 66 }, { 14, 78 }, { 0, 100 }, { -28, 40 }, { 28, 40 } } do -- brume au ras du sol
		local nappe = fantome(bloc("Brume", c[1], 0, c[2], 26, 0.2, 14, NOIR))
		nappe.Transparency = 1
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Color = ColorSequence.new(rgb(150, 156, 172))
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.93), NumberSequenceKeypoint.new(1, 1) })
		e.Size = NumberSequence.new(9)
		e.Lifetime, e.Rate = NumberRange.new(9, 14), 1.3
		e.Speed, e.RotSpeed, e.Rotation = NumberRange.new(0.2, 0.6), NumberRange.new(-5, 5), NumberRange.new(0, 360)
		e.LightInfluence = 1
		e.Parent = nappe
	end
	-- Façade : volets à lamelles, soubassement de pierre, planches d'angle, gouttières
	local volet = rgb(44, 52, 50)
	for i, f in { { -20, 0 }, { 20, 0 }, { -20, 13 }, { 0, 13 }, { 20, 13 } } do
		for _, s in { -1, 1 } do
			local penche = if (i * 3 + s) % 5 == 0 then 6 * s else 0 -- un volet sur cinq pend de travers
			local pivot = CFrame.new(f[1] + 4.95 * s, f[2] + 6, 24.68) * CFrame.Angles(0, 0, math.rad(penche))
			local function piece(x, y, sx, sy, sz, incline)
				local p = fantome(bloc("Volet", 0, 0, 0, sx, sy, sz, volet, M.Wood, nil, nil, "Wood Floor Rough MV"))
				p.CFrame = pivot * CFrame.new(x, y, 0) * CFrame.Angles(math.rad(incline or 0), 0, 0)
			end
			piece(-0.9, 0, 0.24, 7, 0.22)
			piece(0.9, 0, 0.24, 7, 0.22)
			for _, y in { -3.38, 0, 3.38 } do
				piece(0, y, 1.6, 0.28, 0.22)
			end
			for n = 0, 13 do
				if (n * 5 + i * 3 + s) % 11 ~= 0 then -- lamelles manquantes
					piece(0, -2.9 + n * 0.45, 1.6, 0.4, 0.06, 32)
				end
			end
		end
	end
	for _, s in { -1, 1 } do
		fantome(bloc("Soubassement", 19.75 * s, -0.5, 24.6, 25.5, 1.9, 0.5, rgb(92, 88, 84), M.Cobblestone))
		fantome(bloc("Angle", 32.2 * s, 0, 24.6, 0.9, 25, 0.4, rgb(70, 68, 66), M.Wood))
		fantome(bloc("Descente", 31.2 * s, 0, 24.85, 0.35, 25, 0.35, rgb(52, 50, 50), M.CorrodedMetal))
	end
	-- Végétation autour de la maison
	for i, x in { -29, -11.5, 11.5, 29 } do
		modele("RhododendronVar01_Wet", x, -0.3, 27.4, i * 90, 5, 3.2, 5.4)
	end
	for i, c in { { -9.5, 40 }, { 9.8, 47 }, { -10.5, 61 }, { 10.6, 70 }, { -16, 52 }, { 17, 58 } } do
		modele("Fern_Var01_Wet", c[1], -0.3, c[2], i * 70, 6, 2.6, 6.2)
	end
	for _, c in { { -22.5, 40 }, { 22.5, 40 }, { -22.5, 57 }, { 22.5, 57 }, { -22.5, 74 }, { 22.5, 74 } } do
		modele("Hedge_Bush_Long", c[1], -0.4, c[2], 0, 4.2, 6.5, 18.4)
	end
	modele("FallenTree", -15.5, -0.3, 34, 100, 13, 3.4, 3)
	modele("BranchVar01", 11.5, -0.2, 37, 35, 7, 1, 3.4)
	modele("Mailbox_01_A", 7.4, -0.2, 72, 90, 2.1, 4.2, 1.9)
	modele("Lamp_Porch_Sm_On", 5.6, 5.2, 24.9, 180, 1.2, 2.3, 0.7)
	local veille = fantome(bloc("Veilleuse", 5.6, 6.2, 25.1, 0.3, 0.3, 0.3, rgb(255, 196, 120), M.Neon))
	local lv = Instance.new("PointLight")
	lv.Color, lv.Range, lv.Brightness = rgb(255, 160, 84), 14, 0.7
	lv.Parent = veille
	veille:AddTag("Bougie")
	-- La voiture, phares allumés vers la maison (avant vers -Z)
	local rouge, chrome, verre = rgb(92, 26, 28), rgb(168, 170, 172), rgb(20, 24, 28)
	local function v(nom, y, z, sx, sy, sz, couleur, materiau, x)
		local p = bloc(nom, x or 0, y, z, sx, sy, sz, couleur, materiau)
		p.Reflectance = if couleur == rouge then 0.08 else 0
		return p
	end
	local function coin(y, z, sx, sy, sz, couleur, materiau, arriere)
		local p = Instance.new("WedgePart")
		p.Name, p.Anchored = "Voiture", true
		p.Size, p.Color, p.Material = Vector3.new(sx, sy, sz), couleur, materiau
		p.CFrame = CFrame.new(0, y + sy / 2, z) * CFrame.Angles(0, if arriere then math.pi else 0, 0)
		p.Parent = decor
		return p
	end
	v("Voiture", 0.7, 88, 6.2, 1.5, 13.4, rouge, M.SmoothPlastic) -- caisse
	v("Voiture", 2.2, 88.6, 5.9, 0.5, 12, rouge, M.SmoothPlastic)
	coin(2.2, 82, 5.9, 0.5, 1.2, rouge, M.SmoothPlastic)
	coin(2.7, 85.6, 5.2, 1.7, 2.2, verre, M.Glass) -- pare-brise
	coin(2.7, 93, 5.2, 1.7, 1.8, verre, M.Glass, true)
	v("Vitres", 2.7, 89.4, 5.2, 1.65, 5.4, verre, M.Glass)
	v("Voiture", 4.35, 89.4, 5.25, 0.18, 5.6, rouge, M.SmoothPlastic)
	for _, z in { 86.75, 89.4, 92.05 } do
		v("Montant", 2.7, z, 5.3, 1.7, 0.22, rouge, M.SmoothPlastic)
	end
	v("Calandre", 1.15, 81.26, 3, 0.75, 0.1, NOIR, M.Metal)
	for i = 0, 3 do
		v("Calandre", 1.22 + i * 0.19, 81.2, 2.9, 0.06, 0.08, chrome, M.Metal)
	end
	v("PareChocs", 0.6, 81.2, 6.3, 0.45, 0.5, chrome, M.Metal)
	v("PareChocs", 0.6, 94.8, 6.3, 0.45, 0.5, chrome, M.Metal)
	v("Plaque", 0.68, 80.92, 1.4, 0.35, 0.06, BLANC_SALE, M.SmoothPlastic)
	for _, x in { -1, 1 } do
		v("Jonc", 1.5, 88, 0.06, 0.1, 13, chrome, M.Metal, x * 3.12)
		v("Poignee", 1.95, 89.2, 0.1, 0.12, 0.6, chrome, M.Metal, x * 3.12)
		v("Retro", 2.8, 86.4, 0.6, 0.45, 0.3, rouge, M.SmoothPlastic, x * 3)
		v("Feu", 1.3, 94.72, 1, 0.5, 0.1, rgb(150, 14, 14), M.Neon, x * 2.4)
		for _, z in { 83.8, 92.2 } do
			local roue = cylindre("Roue", x * 2.85, 0, z, 2.2, 0.75, NOIR, M.Rubber)
			roue.CFrame = CFrame.new(x * 2.85, 0.9, z)
			local jante = cylindre("Jante", x * 2.9, 0, z, 1.25, 0.75, chrome, M.Metal)
			jante.CFrame = CFrame.new(x * 2.9, 0.9, z)
		end
		local cercle = boule(v("Optique", 1.05, 81.25, 1.15, 0.95, 0.3, chrome, M.Metal, x * 2.25))
		cercle.CanCollide = false
		local phare = boule(v("Phare", 1.15, 81.12, 0.9, 0.75, 0.25, rgb(255, 244, 214), M.Neon, x * 2.25))
		local l = Instance.new("SpotLight")
		l.Face = Enum.NormalId.Front
		l.Range, l.Angle, l.Brightness, l.Color = 60, 55, 1.6, rgb(255, 238, 200)
		l.Parent = phare
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Depart"
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.Transparency = 1
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(5, 1, 3)
	spawn.CFrame = CFrame.new(0, 0, 76)
	spawn.Parent = maison
end

function Carte.construire()
	grosOeuvre()
	for _, p in Plan.Passages do
		if p.porte then
			creerPorte(p.id, p.x, p.y, p.z, p.axe, p.largeur, p.retourne, p.angle)
		elseif p.y >= 0 and not p.libre then
			encadrer(CFrame.new(p.x, p.y, p.z) * CFrame.Angles(0, math.rad(if p.axe == "x" then 0 else 90), 0), p.largeur or 6.4, 9.5, false)
		end
	end
	creerPorte("Entree", 0, 0, 24, "x")
	meubler()
	finitions()
	jardin()
	Carte.lumieres("allume")
	maison.Parent = workspace
end

------------------------------------------------ objets de l'histoire
-- Crée un petit objet à ramasser. `y` : dessous de l'objet.
function Carte.objet(genre, x, y, z)
	local dossier = Instance.new("Folder")
	dossier.Name = genre
	local part
	local function p(nom, dx, dy, dz, sx, sy, sz, couleur, materiau, rond)
		local q = fantome(bloc(nom, x + dx, y + dy, z + dz, sx, sy, sz, couleur, materiau, dossier))
		if rond then
			boule(q)
		end
		part = part or q
		return q
	end
	local function habit(nom, sx, sy, sz, angle) -- vrai modèle 3D posé sur le volume invisible
		modele(nom, x, y, z, angle, sx, sy, sz, dossier)
	end
	if genre == "Cle" then
		p("Cle", 0, 0.05, 0, 1, 0.12, 0.4, NOIR).Transparency = 1
		habit("DoorKey", 1.4, 0.12, 0.48)
	elseif genre == "Fusible" then
		p("Fusible", 0, 0, 0, 0.45, 1.1, 0.45, rgb(210, 190, 140), M.Glass)
		p("Culot", 0, 0, 0, 0.55, 0.25, 0.55, METAL, M.Metal)
		p("Culot", 0, 0.85, 0, 0.55, 0.25, 0.55, METAL, M.Metal)
	elseif genre == "Lampe" then
		p("Torche", 0, 0, 0, 0.45, 0.45, 1.5, rgb(40, 42, 46), M.Metal)
		p("Tete", 0, -0.05, -0.8, 0.65, 0.6, 0.4, rgb(150, 130, 50), M.Metal)
	elseif genre == "Note" then
		p("Papier", 0, 0.02, 0, 1, 0.04, 1.35, NOIR).Transparency = 1
		habit("SinglePaper ", 1.3, 0.05, 1.6)
	elseif genre == "Photo" then
		p("Papier", 0, 0.02, 0, 0.95, 0.05, 1.15, rgb(224, 218, 200), M.SmoothPlastic)
		p("Image", 0, 0.05, -0.1, 0.75, 0.04, 0.75, rgb(48, 40, 38), M.SmoothPlastic)
		p("Visage", 0, 0.07, -0.05, 0.3, 0.05, 0.36, rgb(176, 150, 126), M.SmoothPlastic, true)
	elseif genre == "Journal" then
		p("Journal", 0, 0, 0, 1.2, 0.35, 1.6, NOIR).Transparency = 1
		habit("Journal", 1.15, 0.28, 1.75)
	elseif genre == "Ours" then
		p("Corps", 0, 0, 0, 0.95, 1.1, 0.85, rgb(116, 82, 54), M.Fabric, true)
		p("Tete", 0, 0.9, 0, 0.8, 0.75, 0.75, rgb(116, 82, 54), M.Fabric, true)
		for _, s in { -1, 1 } do
			p("Oreille", s * 0.3, 1.45, 0, 0.3, 0.3, 0.18, rgb(90, 62, 40), M.Fabric, true)
			p("Oeil", s * 0.15, 1.28, -0.35, 0.1, 0.1, 0.08, NOIR, M.SmoothPlastic, true)
			p("Patte", s * 0.35, 0, -0.35, 0.38, 0.4, 0.6, rgb(90, 62, 40), M.Fabric, true)
		end
	elseif genre == "Telephone" then
		p("Socle", 0, 0, 0, 1.3, 0.6, 1.2, NOIR).Transparency = 1
		habit("Telephone", 1.7, 0.85, 1.3, 90)
	elseif genre == "Tableau" then -- tableau électrique, contre le mur ouest de la cave
		p("Boitier", 0, 0, 0, 0.7, 4, 3, METAL, M.CorrodedMetal)
		for i = 0, 2 do
			p("Logement", 0.36, 2.2, -0.8 + i * 0.8, 0.1, 1, 0.45, NOIR, M.Metal)
		end
	elseif genre == "Lunettes" then
		for _, s in { -1, 1 } do
			p("Verre", s * 0.24, 0.08, 0, 0.38, 0.3, 0.05, rgb(150, 160, 160), M.Glass, true)
			p("Branche", s * 0.42, 0.18, 0.32, 0.04, 0.04, 0.64, rgb(150, 118, 62), M.Metal)
		end
		p("Pont", 0, 0.2, 0, 0.14, 0.04, 0.04, rgb(150, 118, 62), M.Metal)
	elseif genre == "Alliance" then
		p("Coussin", 0, 0, 0, 0.8, 0.2, 0.8, rgb(70, 20, 26), M.Fabric)
		for i = 0, 9 do
			local a = i / 10 * 6.283
			p("Alliance", math.cos(a) * 0.15, 0.2, math.sin(a) * 0.15, 0.1, 0.07, 0.1, rgb(214, 172, 80), M.Metal)
		end
	elseif genre == "BoiteMusique" then
		p("Boite", 0, 0, 0, 1.1, 0.55, 0.8, rgb(74, 40, 26), M.Wood)
		local couvercle = p("Couvercle", 0, 0.62, 0.38, 1.1, 0.8, 0.08, rgb(92, 52, 34), M.Wood)
		couvercle.CFrame *= CFrame.Angles(math.rad(12), 0, 0)
		p("Danseuse", 0, 0.55, 0, 0.12, 0.5, 0.12, rgb(208, 190, 180), M.SmoothPlastic, true)
		p("Tutu", 0, 0.7, 0, 0.36, 0.08, 0.36, rgb(170, 110, 120), M.Fabric, true)
	elseif genre == "Dessin" then
		p("Papier", 0, 0.02, 0, 1.7, 0.04, 2.1, rgb(214, 206, 186), M.SmoothPlastic)
		for i = 0, 4 do
			local q = p("Trait", -0.5 + i * 0.22, 0.05, (i * 7 % 5) * 0.2 - 0.4, 0.05, 0.03, 0.8, if i % 2 == 0 then rgb(150, 26, 24) else rgb(26, 24, 30), M.SmoothPlastic)
			q.CFrame *= CFrame.Angles(0, i * 0.9, 0)
		end
	elseif genre == "Cierge" then
		p("Cierge", 0, 0, 0, 0.5, 3.4, 0.5, rgb(206, 194, 164), M.SmoothPlastic)
		p("Pied", 0, 0, 0, 1.3, 0.3, 1.3, rgb(120, 92, 46), M.Metal, true)
	elseif genre == "Invisible" then
		p("Zone", 0, 0, 0, 1, 1, 1, NOIR).Transparency = 1
	elseif genre == "Coffre" then
		p("Coffre", 0, 0, 0, 2.6, 2.6, 2.4, rgb(52, 56, 58), M.DiamondPlate)
		p("Cadran", 0, 1, -1.25, 0.8, 0.8, 0.2, rgb(150, 150, 146), M.Metal, true)
	end
	-- Une lueur discrète guide l'œil sans casser l'ambiance
	if genre ~= "Tableau" and genre ~= "Coffre" and genre ~= "Invisible" and genre ~= "Cierge" then
		local l = Instance.new("PointLight")
		l.Color = rgb(255, 224, 170)
		l.Range = 4
		l.Brightness = 0.4
		l.Parent = part
	end
	dossier.Parent = maison
	return dossier, part
end

return Carte
