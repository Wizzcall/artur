-- Construit la maison, le jardin, les meubles et les portes.
local TweenService = game:GetService("TweenService")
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
local BOIS, BOIS_SOMBRE, BOIS_CLAIR = rgb(84, 56, 36), rgb(48, 31, 21), rgb(120, 86, 56)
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
local function bloc(nom, x, y, z, sx, sy, sz, couleur, materiau, parent, angle)
	local p = Instance.new("Part")
	p.Name = nom
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = Vector3.new(sx, sy, sz)
	p.CFrame = CFrame.new(x, y + sy / 2, z) * CFrame.Angles(0, math.rad(angle or 0), 0)
	p.Color = couleur
	p.Material = materiau or M.Wood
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
		if lambris and boiserie then
			for _, d in { { 0, 3, 1.16 }, { 3, 0.25, 1.34 }, { 0, 0.5, 1.34 } } do
				if axe == "x" then
					fantome(bloc("Boiserie", c, y + d[1], fixe, l, d[2], d[3], BOIS_SOMBRE, M.Wood))
				else
					fantome(bloc("Boiserie", fixe, y + d[1], c, d[3], d[2], l, BOIS_SOMBRE, M.Wood))
				end
			end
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
			vitre.Transparency = 0.65
			vitre.CastShadow = false
			piece("Croisillon", 0, o[3], 0.25, o[4] - o[3], 0.35, BOIS_SOMBRE)
			piece("Croisillon", 0, (o[3] + o[4]) / 2, o[2], 0.25, 0.35, BOIS_SOMBRE)
			piece("Appui", 0, o[3] - 0.2, o[2] + 0.8, 0.3, 1.7, BOIS_SOMBRE)
		end
		curseur = b
	end
	morceau(curseur, fin, 0, h, true)
end

local function dalle(x0, x1, z0, z1, haut, couleur, materiau, epaisseur)
	local e = epaisseur or 1
	return bloc("Dalle", (x0 + x1) / 2, haut - e, (z0 + z1) / 2, x1 - x0, e, z1 - z0, couleur, materiau, murs)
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
	local facade, papier, papierHaut, pierre = rgb(92, 88, 84), rgb(104, 92, 76), rgb(84, 92, 94), rgb(74, 72, 70)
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
	dalle(-32, 24, -28, 24, 0, BOIS, M.WoodPlanks)
	dalle(24, 32, -12, 24, 0, BOIS, M.WoodPlanks)
	dalle(-32, -8, -28, 24, 13, BOIS, M.WoodPlanks)
	dalle(-8, 0, -28, -23, 13, BOIS, M.WoodPlanks)
	dalle(-8, 0, -8, 24, 13, BOIS, M.WoodPlanks)
	dalle(0, 32, -28, 24, 13, BOIS, M.WoodPlanks)
	dalle(-32, 32, -28, 24, 26, rgb(70, 64, 58), M.WoodPlanks)

	-- Cave
	dalle(-16, 32, -28, 0, -13, rgb(56, 52, 48), M.Slate)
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
			fantome(bloc("Marche", x, h - 0.4, zDebut + dz * (i - 0.5), largeur, 0.4, math.abs(dz) + 0.25, couleur, materiau))
			fantome(bloc("Contremarche", x, h - 1.3, zDebut + dz * (if dy > 0 then i - 1 else i), largeur, 1, 0.15, BOIS_SOMBRE, materiau))
		end
		local a, b = Vector3.new(x, yDebut, zDebut), Vector3.new(x, yFin, zFin)
		local r = bloc("Rampe", x, 0, 0, largeur, 0.5, (b - a).Magnitude, couleur, M.Wood, murs)
		r.CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, -0.25, 0)
		r.Transparency = 1
	end
	escalier(-4, 7, -9, -23, 0, 13, BOIS_CLAIR, M.Wood)
	escalier(28, 7, -12, -25, 0, -13, rgb(66, 58, 50), M.WoodPlanks)

	local function rambarde(x0, z0, x1, z1)
		local lx, lz = math.abs(x1 - x0), math.abs(z1 - z0)
		local n = math.floor((lx + lz) / 1.1)
		bloc("Rampe", (x0 + x1) / 2, 16.3, (z0 + z1) / 2, math.max(lx, 0.5), 0.35, math.max(lz, 0.5), BOIS_SOMBRE)
		local garde = bloc("Garde", (x0 + x1) / 2, 13, (z0 + z1) / 2, math.max(lx, 0.3), 6, math.max(lz, 0.3), NOIR)
		garde.Transparency = 1
		for i = 0, n do
			local t = i / n
			fantome(bloc("Barreau", x0 + (x1 - x0) * t, 13, z0 + (z1 - z0) * t, 0.22, 3.4, 0.22, BOIS_SOMBRE))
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
local function creerPorte(id, x, y, z, axe, largeur)
	local l = largeur or 5
	local cadre = CFrame.new(x, y, z) * (if axe == "x" then CFrame.new() else CFrame.Angles(0, math.rad(90), 0))
	local p = bloc("Porte", 0, 0, 0, l - 0.3, HP - 0.15, 0.4, BOIS_CLAIR, M.Wood, murs)
	local fermee = cadre * CFrame.new(0, (HP - 0.15) / 2, 0)
	-- Pivot sur le bord gauche
	local ouverte = cadre * CFrame.new(-l / 2 + 0.15, 0, 0) * CFrame.Angles(0, math.rad(-100), 0) * CFrame.new(l / 2 - 0.15, (HP - 0.15) / 2, 0)
	p.CFrame = fermee
	local function ajout(nom, taille, cf, couleur, materiau)
		local q = fantome(bloc(nom, 0, 0, 0, taille.X, taille.Y, taille.Z, couleur, materiau))
		q.Anchored = false
		q.Massless = true
		q.CFrame = p.CFrame * cf
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0 = p, q, cf
		w.Parent = q
		q.Parent = p
	end
	for _, yy in { -1.9, 1.9 } do
		ajout("Panneau", Vector3.new(l - 1.8, 2.9, 0.52), CFrame.new(0, yy, 0), BOIS, M.Wood)
	end
	ajout("Poignee", Vector3.new(0.3, 0.3, 1), CFrame.new(l / 2 - 0.7, -0.3, 0), rgb(150, 120, 60), M.Metal)
	-- Encadrement
	for _, s in { -1, 1 } do
		local m = fantome(bloc("Cadre", 0, 0, 0, 0.5, HP + 0.4, 1.5, BOIS_SOMBRE, M.Wood))
		m.CFrame = cadre * CFrame.new(s * (l / 2 + 0.1), (HP + 0.4) / 2, 0)
	end
	local h = fantome(bloc("Cadre", 0, 0, 0, l + 0.9, 0.6, 1.5, BOIS_SOMBRE, M.Wood))
	h.CFrame = cadre * CFrame.new(0, HP + 0.25, 0)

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
local lampes = {}
local function lampe(x, y, z, portee)
	local socle = fantome(bloc("Lustre", x, y - 0.9, z, 1.8, 0.9, 1.8, rgb(255, 214, 150), M.Neon))
	boule(socle)
	fantome(bloc("Chaine", x, y - 0.2, z, 0.15, 0.3, 0.15, NOIR, M.Metal))
	socle.CastShadow = false
	local l = Instance.new("PointLight")
	l.Color = rgb(255, 190, 120)
	l.Range = portee or 26
	l.Brightness = 1.1
	l.Shadows = true
	l.Parent = socle
	socle:AddTag("Lustre")
	table.insert(lampes, socle)
end

-- "allume", "eteint" ou "rouge"
function Carte.lumieres(mode)
	for _, socle in lampes do
		local l = socle:FindFirstChildOfClass("PointLight")
		l.Enabled = mode ~= "eteint"
		l.Color = if mode == "rouge" then rgb(255, 40, 25) else rgb(255, 190, 120)
		l.Brightness = if mode == "rouge" then 0.55 else 1.1
		socle.Material = if mode == "eteint" then M.Glass else M.Neon
		socle.Color = if mode == "rouge" then rgb(200, 30, 20) elseif mode == "eteint" then rgb(70, 64, 56) else rgb(255, 214, 150)
	end
	workspace:SetAttribute("Lumieres", mode)
end

-- `face` : direction vers laquelle s'ouvre l'armoire
local function armoire(x, y, z, face)
	local c = bloc("Armoire", x, y, z, 4.4, 8.2, 3.2, BOIS_SOMBRE, M.Wood)
	c.CFrame = CFrame.lookAt(c.CFrame.Position, c.CFrame.Position + face)
	for _, s in { -1, 1 } do
		local v = fantome(bloc("Battant", 0, 0, 0, 2, 7.2, 0.2, BOIS, M.Wood))
		v.CFrame = c.CFrame * CFrame.new(s * 1.04, 0, -1.65)
		local b = fantome(boule(bloc("Bouton", 0, 0, 0, 0.3, 0.3, 0.3, rgb(150, 120, 60), M.Metal)))
		b.CFrame = c.CFrame * CFrame.new(s * 0.3, -0.2, -1.8)
	end
	table.insert(Carte.casiers, { part = c, invite = Carte.invite(c, "Se cacher", "Armoire") })
end

local function table_(x, y, z, sx, sz, h)
	bloc("Table", x, y + h - 0.35, z, sx, 0.35, sz, BOIS_CLAIR)
	for _, a in { -1, 1 } do
		for _, b in { -1, 1 } do
			bloc("Pied", x + a * (sx / 2 - 0.35), y, z + b * (sz / 2 - 0.35), 0.35, h - 0.35, 0.35, BOIS_SOMBRE)
		end
	end
end
local function chaise(x, y, z, angle)
	local cf = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(angle), 0)
	local function q(sx, sy, sz, dx, dy, dz)
		bloc("Chaise", 0, 0, 0, sx, sy, sz, BOIS).CFrame = cf * CFrame.new(dx, dy, dz)
	end
	q(1.8, 0.25, 1.8, 0, 1.9, 0)
	q(1.8, 2.6, 0.2, 0, 3.2, 0.8)
	for _, a in { -0.75, 0.75 } do
		for _, b in { -0.75, 0.75 } do
			q(0.22, 1.8, 0.22, a, 0.9, b)
		end
	end
end
local function lit(x, y, z, couleur, sens)
	bloc("Lit", x, y, z, 5.4, 1.4, 9, BOIS_SOMBRE)
	bloc("Matelas", x, y + 1.4, z, 5, 0.9, 8.6, BLANC_SALE, M.Fabric)
	bloc("Couette", x, y + 2.2, z - sens * 1.2, 5.3, 0.35, 6, couleur, M.Fabric)
	boule(bloc("Oreiller", x, y + 2.1, z + sens * 3.1, 3.4, 0.9, 1.7, rgb(200, 194, 180), M.Fabric))
	bloc("Tete", x, y, z + sens * 4.6, 5.6, 5, 0.4, BOIS_SOMBRE)
end
local function tapis(x, y, z, sx, sz, couleur)
	fantome(bloc("Tapis", x, y, z, sx, 0.08, sz, couleur, M.Carpet))
	fantome(bloc("Tapis", x, y + 0.03, z, sx - 1.6, 0.08, sz - 1.6, couleur:Lerp(NOIR, 0.35), M.Carpet))
end
-- Tableau accroché ; `face` = normale du mur
local function tableau(x, y, z, sx, sy, face, couleur)
	local cf = CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(x, y, z) + face)
	local a = fantome(bloc("Tableau", 0, 0, 0, sx, sy, 0.25, rgb(96, 74, 38), M.Wood))
	a.CFrame = cf
	local b = fantome(bloc("Toile", 0, 0, 0, sx - 0.6, sy - 0.6, 0.1, couleur, M.Fabric))
	b.CFrame = cf * CFrame.new(0, 0, -0.13)
	local v = fantome(boule(bloc("Portrait", 0, 0, 0, sx * 0.34, sy * 0.4, 0.12, rgb(150, 140, 124), M.Fabric)))
	v.CFrame = cf * CFrame.new(0, sy * 0.08, -0.16)
	for _, s in { -1, 1 } do -- des portraits sans yeux
		local o = fantome(boule(bloc("Portrait", 0, 0, 0, sx * 0.08, sy * 0.07, 0.08, NOIR, M.Fabric)))
		o.CFrame = cf * CFrame.new(s * sx * 0.075, sy * 0.12, -0.22)
	end
end
local COULEURS_LIVRES = { rgb(96, 36, 32), rgb(40, 58, 48), rgb(44, 48, 74), rgb(110, 88, 54), rgb(66, 44, 40) }
local function etagere(x, y, z, l, angle)
	local cf = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(angle), 0)
	bloc("Etagere", 0, 0, 0, l, 9, 0.2, BOIS_SOMBRE).CFrame = cf * CFrame.new(0, 4.5, 0.8)
	for _, s in { -1, 1 } do
		bloc("Etagere", 0, 0, 0, 0.3, 9, 1.8, BOIS_SOMBRE).CFrame = cf * CFrame.new(s * l / 2, 4.5, 0)
	end
	for i = 0, 4 do
		bloc("Etagere", 0, 0, 0, l, 0.25, 1.8, BOIS_SOMBRE).CFrame = cf * CFrame.new(0, 0.4 + i * 2.05, 0)
		if i < 4 then
			local dx = -l / 2 + 0.4
			while dx < l / 2 - 0.9 do
				local w, h = math.random(5, 11) / 10, math.random(11, 17) / 10
				fantome(bloc("Livres", 0, 0, 0, w, h, 1.2, COULEURS_LIVRES[math.random(5)], M.Leather)).CFrame = cf * CFrame.new(dx + w / 2, 0.55 + i * 2.05 + h / 2, 0.1)
				dx += w + (if math.random() < 0.15 then 0.9 else 0.04)
			end
		end
	end
end

local NORD, SUD, EST, OUEST = Vector3.new(0, 0, -1), Vector3.new(0, 0, 1), Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0)

local function meubler()
	-- Entrée
	tapis(0, 0, 12, 7, 17, rgb(92, 28, 28))
	table_(-6, 0, 19, 2.4, 5, 3)
	tableau(-7.35, 6.6, 19, 3, 4, EST, rgb(40, 34, 30))
	tableau(7.35, 6.6, 4.5, 3, 4, OUEST, rgb(34, 36, 40))
	for i = 0, 2 do
		fantome(bloc("Manteau", 7.1, 4.6, 17.5 + i * 1.8, 0.7, 4.2, 1.3, ({ rgb(38, 40, 46), rgb(64, 50, 40), rgb(30, 28, 30) })[i + 1], M.Fabric))
	end
	-- Salon
	tapis(-20, 0, 12, 14, 11, rgb(62, 46, 60))
	bloc("Canape", -20, 0, 18.4, 9, 2, 3.4, rgb(70, 40, 38), M.Leather)
	bloc("Canape", -20, 2, 19.7, 9, 2.4, 0.9, rgb(70, 40, 38), M.Leather)
	for _, s in { -1, 1 } do
		bloc("Canape", -20 + s * 4.4, 0, 18.4, 1, 3, 3.6, rgb(60, 34, 32), M.Leather)
	end
	table_(-20, 0, 12, 6, 3, 1.8)
	bloc("Cheminee", -30.4, 0, 4.4, 2.2, 6.5, 7, rgb(80, 70, 66), M.Brick)
	bloc("Cheminee", -30.6, 6.5, 4.4, 1.8, 5.4, 5, rgb(80, 70, 66), M.Brick)
	bloc("Foyer", -29.3, 0.3, 4.4, 0.3, 4, 4, NOIR, M.Slate)
	bloc("Manteau", -30, 6.4, 4.4, 3.4, 0.4, 8, BOIS_SOMBRE)
	table_(-10.4, 0, 20, 2.6, 3, 3.2) -- guéridon du téléphone
	bloc("Tele", -29.6, 0, 19.5, 2.6, 2.2, 5, BOIS)
	bloc("Tele", -29.8, 2.2, 19.5, 2.4, 3, 3.8, rgb(34, 32, 32), M.SmoothPlastic)
	bloc("Ecran", -28.55, 2.5, 19.5, 0.1, 2.3, 3, rgb(18, 24, 26), M.Glass)
	tableau(-14.5, 7, 0.75, 4, 3, SUD, rgb(44, 40, 32))
	tableau(-26, 7, 0.75, 3, 4, SUD, rgb(38, 32, 34))
	-- Cuisine
	for i = 0, 4 do
		bloc("Placard", 30.2, 0, 4 + i * 3.6, 2.8, 3.4, 3.5, rgb(92, 100, 92), M.Wood)
		if i ~= 2 then
			bloc("Placard", 30.7, 8.7, 4 + i * 3.6, 1.8, 2.6, 3.5, rgb(92, 100, 92), M.Wood)
		end
	end
	bloc("Plan", 30.1, 3.4, 11.2, 3.2, 0.3, 18.2, rgb(130, 126, 118), M.Marble)
	bloc("Frigo", 28, 0, 1.9, 3.6, 7.8, 2.8, BLANC_SALE, M.SmoothPlastic)
	bloc("Cuisiniere", 25, 0, 22.2, 3.4, 3.6, 2.6, rgb(50, 50, 52), M.Metal)
	table_(17.5, 0, 13, 8, 4.4, 3)
	chaise(15.6, 0, 10, 180)
	chaise(19.4, 0, 10, 180)
	chaise(15.6, 0, 16.2, 15)
	chaise(21.6, 0, 17.4, 70)
	fantome(bloc("Calendrier", 12.6, 5.5, 0.62, 2, 2.8, 0.1, BLANC_SALE, M.Cardboard))
	-- Couloirs
	tapis(0, 0, -4, 60, 4.4, rgb(70, 30, 30))
	tapis(0, 13, -4, 60, 4.4, rgb(44, 50, 66))
	for _, x in { -27, -11, 11, 27 } do
		tableau(x, 6.8, -0.75, 2.6, 3.4, NORD, rgb(36, 34, 32))
		tableau(x, 19.8, -0.75, 2.6, 3.4, NORD, rgb(32, 36, 38))
	end
	-- Bibliothèque
	etagere(-26, 0, -26.6, 9, 180)
	etagere(-13.5, 0, -26.6, 8, 180)
	etagere(-9.4, 0, -17, 10, 90)
	tapis(-20, 0, -17, 11, 9, rgb(48, 58, 48))
	table_(-21, 0, -17, 7, 3.6, 3.2)
	chaise(-21, 0, -19.6, 180)
	bloc("Horloge", -30.8, 0, -11, 1.6, 9, 2.4, BOIS_SOMBRE)
	fantome(boule(bloc("Cadran", -29.95, 6.6, -11, 0.15, 1.7, 1.7, BLANC_SALE, M.SmoothPlastic)))
	-- Débarras et buanderie
	etagere(4, 0, -26.6, 6, 180)
	for i = 0, 2 do
		bloc("Carton", 1.9 + (i % 2) * 0.4, i * 2, -20 + i * 0.4, 2.4, 2, 2.6, rgb(120, 94, 62), M.Cardboard, nil, i * 13)
	end
	bloc("Machine", 10, 0, -25.6, 3, 3.6, 3, BLANC_SALE, M.SmoothPlastic)
	bloc("Machine", 13.6, 0, -25.6, 3, 3.6, 3, BLANC_SALE, M.SmoothPlastic)
	fantome(boule(bloc("Hublot", 10, 1, -24.05, 1.7, 1.7, 0.3, NOIR, M.Glass)))
	fantome(boule(bloc("Hublot", 13.6, 1, -24.05, 1.7, 1.7, 0.3, NOIR, M.Glass)))
	for i = 0, 2 do -- draps suspendus : on ne voit pas derrière
		fantome(bloc("Drap", 11 + i * 4.6, 2.4, -19 + (i % 2) * 1.6, 3.8, 6.4, 0.12, rgb(168, 164, 152), M.Fabric))
	end
	bloc("Corde", 16, 8.8, -19, 15, 0.1, 0.1, NOIR, M.Fabric)
	-- Ma chambre
	lit(-28, 13, 17.5, rgb(48, 62, 88), 1)
	table_(-22.6, 13, 21.6, 3, 2.6, 2.6)
	tapis(-19, 13, 11, 9, 8, rgb(44, 56, 76))
	table_(-10.2, 13, 15, 3, 6, 3.2)
	chaise(-13, 13, 15, 90)
	-- Chambre d'Emma
	lit(28, 13, -21.8, rgb(150, 96, 112), -1)
	tapis(19, 13, -18, 10, 9, rgb(120, 78, 92))
	table_(12, 13, -26, 5, 2.6, 2.8)
	bloc("Coffre", 11, 13, -14, 3, 2.4, 5, rgb(130, 90, 98))
	for i = 0, 2 do -- poupées tournées vers la porte
		local corps = fantome(boule(bloc("Poupee", 10.6, 15.4, -15.4 + i * 1.4, 0.7, 1, 0.7, ({ rgb(150, 140, 150), rgb(120, 60, 66), rgb(80, 92, 110) })[i + 1], M.Fabric)))
		fantome(boule(bloc("Poupee", corps.CFrame.Position.X, 16.3, corps.CFrame.Position.Z, 0.62, 0.68, 0.62, rgb(212, 196, 178), M.SmoothPlastic)))
		for _, s in { -1, 1 } do
			fantome(boule(bloc("Poupee", 10.9, 16.62, corps.CFrame.Position.Z + s * 0.13, 0.12, 0.14, 0.12, NOIR, M.SmoothPlastic)))
		end
	end
	for i = 0, 5 do -- bâtons comptés sur le mur
		fantome(bloc("Griffure", 12 + i * 0.7, 18.5, -27.42, 0.12, 2 + (i % 3) * 0.3, 0.06, rgb(60, 20, 20), M.SmoothPlastic))
	end
	-- Chambre de Mamie
	lit(-20, 13, -22.6, rgb(74, 58, 54), -1)
	tapis(-20, 13, -13.5, 12, 6, rgb(66, 40, 40))
	table_(-15.4, 13, -26, 2.8, 2.4, 2.6)
	bloc("Fauteuil", -29, 13, -13, 3.4, 2.2, 3.4, rgb(76, 58, 46), M.Fabric)
	bloc("Fauteuil", -30.4, 15.2, -13, 0.8, 3.2, 3.4, rgb(76, 58, 46), M.Fabric)
	for i = 0, 5 do
		tableau(-31.35, 18 + (i % 2) * 3, -26.5 + i * 0.1 + (i // 2) * 2.1, 1.7, 2.2, EST, rgb(40, 36, 32))
	end
	-- Salle de bain
	fantome(bloc("Carrelage", 20, 13, 12, 23, 0.06, 23, rgb(128, 134, 130), M.CeramicTiles))
	bloc("Baignoire", 28, 13, 18.5, 5, 2.6, 9, rgb(188, 186, 178), M.Marble)
	bloc("Eau", 28, 15.45, 18.5, 4, 0.2, 8, rgb(24, 16, 16), M.Glass)
	fantome(bloc("Rideau", 25.3, 14, 20.6, 0.15, 8, 5, rgb(160, 156, 144), M.Fabric))
	bloc("Lavabo", 10, 13, 12, 3, 3.2, 4, rgb(188, 186, 178), M.Marble)
	bloc("WC", 11, 13, 21, 2.6, 2, 2, rgb(188, 186, 178), M.Marble)
	-- Bureau
	table_(0, 13, 20.6, 8, 3.4, 3.2)
	chaise(0, 13, 17.6, 180)
	etagere(-6.6, 13, 9, 9, 270)
	-- Cave
	for i = 0, 3 do
		bloc("Tonneau", -13.4 + (i % 2) * 3, -13, -25 + (i // 2) * 3.2, 2.6, 3.6, 2.6, BOIS_SOMBRE)
	end
	etagere(6, -13, -1.4, 9, 0)
	bloc("Chaudiere", 19.5, -13, -4, 5, 8, 5, METAL, M.CorrodedMetal)
	bloc("Tuyau", 19.5, -5, -4, 1.2, 4, 1.2, METAL, M.CorrodedMetal)
	bloc("Tuyau", 2, -2.6, -14, 36, 0.8, 0.8, METAL, M.CorrodedMetal)
	for i = 0, 1 do
		bloc("Pilier", -4 + i * 14, -13, -14, 1.6, 12, 1.6, BOIS_SOMBRE)
	end
	bloc("LitEnfant", -12.5, -13, -5, 3.4, 1.2, 6.4, METAL, M.CorrodedMetal)
	bloc("LitEnfant", -12.5, -11.8, -5, 3.2, 0.5, 6.2, rgb(120, 112, 98), M.Fabric)

	-- Cachettes
	armoire(-10.6, 0, 3, OUEST)
	armoire(-29.8, 0, -23, EST)
	armoire(10.2, 0, -12, EST)
	armoire(-15, 13, 2.2, SUD)
	armoire(12, 13, 2.2, SUD)
	armoire(30, 13, -11, OUEST)
	armoire(-14.2, -13, -14, EST)

	for _, l in {
		{ 0, 11.9, 12 }, { -20, 11.9, 12, 30 }, { 20, 11.9, 12, 30 }, { -20, 11.9, -4 }, { 14, 11.9, -4 }, { -20, 11.9, -18, 28 },
		{ 4, 11.9, -17, 18 }, { 16, 11.9, -16, 24 }, { -20, 24.9, -4 }, { 14, 24.9, -4 }, { 0, 24.9, -18, 24 }, { -20, 24.9, -17, 26 },
		{ 20, 24.9, -17, 26 }, { -20, 24.9, 12, 28 }, { 20, 24.9, 12, 28 }, { 0, 24.9, 12, 22 }, { 4, -1.1, -14, 34 },
	} do
		lampe(l[1], l[2], l[3], l[4])
	end
end

local function jardin()
	local herbe, terre = rgb(34, 42, 30), rgb(58, 50, 42)
	for _, r in { { -110, 110, 24.5, 130 }, { -110, 110, -90, -28.5 }, { -110, -32.5, -28.5, 24.5 }, { 32.5, 110, -28.5, 24.5 } } do
		dalle(r[1], r[2], r[3], r[4], -0.2, herbe, M.Grass, 2)
	end
	bloc("Allee", 0, -0.25, 58, 7, 0.2, 66, terre, M.Pebble)
	bloc("Perron", 0, -0.4, 28, 14, 0.4, 7, BOIS, M.WoodPlanks)
	bloc("Auvent", 0, 10.5, 28, 15, 0.5, 8, rgb(44, 40, 42), M.RoofShingles)
	for _, s in { -1, 1 } do
		bloc("Poteau", 6.4 * s, 0, 31, 0.7, 10.5, 0.7, BOIS_SOMBRE)
		for i = 0, 11 do
			local z = 32 + i * 5
			fantome(bloc("Piquet", 5.4 * s, -0.2, z, 0.35, 2.4, 0.35, BOIS_SOMBRE))
			fantome(bloc("Lisse", 5.4 * s, 1.4, z + 2.5, 0.2, 0.25, 5, BOIS_SOMBRE))
		end
	end
	-- Limites invisibles
	for _, l in { { 0, 96, 60, 1 }, { -24, 60, 1, 74 }, { 24, 60, 1, 74 } } do
		bloc("Limite", l[1], -1, l[2], l[3], 30, l[4], NOIR, nil, decor).Transparency = 1
	end
	local alea = Random.new(3)
	for i = 1, 46 do -- arbres morts
		local x, z = alea:NextNumber(-85, 85), alea:NextNumber(-70, 118)
		if math.abs(x) > 14 and not (math.abs(x) < 46 and z < 34 and z > -40) then
			local h = alea:NextNumber(16, 30)
			fantome(bloc("Arbre", x, -1, z, 1.5, h, 1.5, rgb(30, 25, 22), M.Wood, nil, i * 20))
			for j = 1, 5 do
				local b = fantome(bloc("Branche", 0, 0, 0, 0.45, h * 0.42, 0.45, rgb(30, 25, 22), M.Wood))
				b.CFrame = CFrame.new(x, h * (0.45 + j * 0.1), z) * CFrame.Angles(0, j * 1.9 + i, 0) * CFrame.Angles(math.rad(48), 0, 0) * CFrame.new(0, h * 0.2, 0)
			end
		end
	end
	-- La voiture, phares allumés vers la maison
	local rouge = rgb(74, 26, 26)
	bloc("Voiture", 0, 0.6, 88, 6.4, 2.2, 13, rouge, M.Metal)
	bloc("Voiture", 0, 2.8, 89.5, 5.6, 2.2, 7, rgb(24, 26, 30), M.Glass)
	for _, x in { -3, 3 } do
		for _, z in { 83.8, 92.2 } do
			boule(bloc("Roue", x, -0.2, z, 0.9, 2.4, 2.4, NOIR, M.Rubber))
		end
		local phare = bloc("Phare", x * 0.75, 1.5, 81.4, 1.1, 0.7, 0.2, rgb(255, 244, 214), M.Neon)
		local l = Instance.new("SpotLight")
		l.Face = Enum.NormalId.Front
		l.Range = 60
		l.Angle = 55
		l.Brightness = 1.6
		l.Color = rgb(255, 238, 200)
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
			creerPorte(p.id, p.x, p.y, p.z, p.axe, p.largeur)
		end
	end
	creerPorte("Entree", 0, 0, 24, "x")
	meubler()
	jardin()
	Carte.lumieres("allume")
	maison.Parent = workspace
end

------------------------------------------------ objets de l'histoire
-- Crée un petit objet à ramasser. `y` : dessous de l'objet.
function Carte.objet(genre, x, y, z)
	local modele = Instance.new("Folder")
	modele.Name = genre
	local part
	local function p(nom, dx, dy, dz, sx, sy, sz, couleur, materiau, rond)
		local q = fantome(bloc(nom, x + dx, y + dy, z + dz, sx, sy, sz, couleur, materiau, modele))
		if rond then
			boule(q)
		end
		part = part or q
		return q
	end
	if genre == "Cle" then
		p("Cle", 0, 0.05, 0, 0.9, 0.12, 0.2, rgb(196, 158, 70), M.Metal)
		p("Anneau", -0.6, 0.05, 0, 0.5, 0.12, 0.5, rgb(196, 158, 70), M.Metal, true)
		p("Dent", 0.35, 0.05, 0.2, 0.16, 0.12, 0.3, rgb(196, 158, 70), M.Metal)
	elseif genre == "Fusible" then
		p("Fusible", 0, 0, 0, 0.45, 1.1, 0.45, rgb(210, 190, 140), M.Glass)
		p("Culot", 0, 0, 0, 0.55, 0.25, 0.55, METAL, M.Metal)
		p("Culot", 0, 0.85, 0, 0.55, 0.25, 0.55, METAL, M.Metal)
	elseif genre == "Lampe" then
		p("Torche", 0, 0, 0, 0.45, 0.45, 1.5, rgb(40, 42, 46), M.Metal)
		p("Tete", 0, -0.05, -0.8, 0.65, 0.6, 0.4, rgb(150, 130, 50), M.Metal)
	elseif genre == "Note" then
		p("Papier", 0, 0.02, 0, 1, 0.04, 1.35, rgb(222, 212, 184), M.Cardboard)
	elseif genre == "Journal" then
		p("Journal", 0, 0, 0, 1.2, 0.35, 1.6, rgb(122, 50, 66), M.Leather)
		p("Pages", 0.05, 0.05, 0, 1.15, 0.22, 1.5, rgb(222, 212, 184), M.Cardboard)
	elseif genre == "Ours" then
		p("Corps", 0, 0, 0, 0.95, 1.1, 0.85, rgb(116, 82, 54), M.Fabric, true)
		p("Tete", 0, 0.9, 0, 0.8, 0.75, 0.75, rgb(116, 82, 54), M.Fabric, true)
		for _, s in { -1, 1 } do
			p("Oreille", s * 0.3, 1.45, 0, 0.3, 0.3, 0.18, rgb(90, 62, 40), M.Fabric, true)
			p("Oeil", s * 0.15, 1.28, -0.35, 0.1, 0.1, 0.08, NOIR, M.SmoothPlastic, true)
			p("Patte", s * 0.35, 0, -0.35, 0.38, 0.4, 0.6, rgb(90, 62, 40), M.Fabric, true)
		end
	elseif genre == "Telephone" then
		p("Socle", 0, 0, 0, 1.3, 0.6, 1.2, NOIR, M.SmoothPlastic)
		p("Combine", 0, 0.65, 0, 1.7, 0.3, 0.4, NOIR, M.SmoothPlastic)
		p("Cadran", -0.05, 0.55, -0.35, 0.6, 0.12, 0.5, BLANC_SALE, M.SmoothPlastic, true)
	elseif genre == "Tableau" then -- tableau électrique, contre le mur ouest de la cave
		p("Boitier", 0, 0, 0, 0.7, 4, 3, METAL, M.CorrodedMetal)
		for i = 0, 2 do
			p("Logement", 0.36, 2.2, -0.8 + i * 0.8, 0.1, 1, 0.45, NOIR, M.Metal)
		end
	elseif genre == "Coffre" then
		p("Coffre", 0, 0, 0, 2.6, 2.6, 2.4, rgb(52, 56, 58), M.DiamondPlate)
		p("Cadran", 0, 1, -1.25, 0.8, 0.8, 0.2, rgb(150, 150, 146), M.Metal, true)
	end
	-- Une lueur discrète guide l'œil sans casser l'ambiance
	if genre ~= "Tableau" and genre ~= "Coffre" then
		local l = Instance.new("PointLight")
		l.Color = rgb(255, 224, 170)
		l.Range = 5
		l.Brightness = 0.5
		l.Parent = part
	end
	modele.Parent = maison
	return modele, part
end

return Carte
