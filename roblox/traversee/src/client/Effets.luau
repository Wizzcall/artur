-- Ce qui donne du punch : impacts, poussière, confettis, secousses, zone d'arrivée, bateaux, feux d'artifice.
local TweenService = game:GetService("TweenService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Style = require(script.Parent:WaitForChild("Style"))
local creer = Style.creer
local Effets = { secousse = 0 }
local L, P, C = Config.DemiLargeur, Config.DemiLongueur, Config.ProfondeurCamp
local FUMEE, ETINCELLE = "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/sparkles_main.dds"
local BLANC = Color3.new(1, 1, 1)

local function animer(o, duree, props, style)
	TweenService:Create(o, TweenInfo.new(duree, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end
local function invisible(nom, cf)
	return creer("Part", { Name = nom, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Transparency = 1, Size = Vector3.new(1, 1, 1), CFrame = cf }, workspace)
end

-- Quelqu'un vient d'être touché : onde au sol, éclats, nuage
function Effets.impact(pos, force)
	local p = invisible("Impact", CFrame.new(pos))
	local eclats = creer("ParticleEmitter", { Enabled = false, Texture = ETINCELLE, Lifetime = NumberRange.new(0.35, 0.7), Speed = NumberRange.new(16, 30), SpreadAngle = Vector2.new(180, 180), Drag = 4, Rate = 0, LightEmission = 1, Size = NumberSequence.new(1.5, 0), Color = ColorSequence.new(Color3.fromRGB(255, 236, 150), Color3.fromRGB(255, 120, 40)) }, p)
	local nuage = creer("ParticleEmitter", { Enabled = false, Texture = FUMEE, Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(6, 12), SpreadAngle = Vector2.new(180, 180), Drag = 3, Rate = 0, LightInfluence = 1, Size = NumberSequence.new(1.6, 4), Transparency = NumberSequence.new(0.45, 1), Color = ColorSequence.new(BLANC) }, p)
	eclats:Emit(26)
	nuage:Emit(10)
	local onde = creer("Part", { Name = "Onde", Shape = Enum.PartType.Cylinder, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 190, 90), Transparency = 0.35, Size = Vector3.new(0.12, 2, 2), CFrame = CFrame.new(pos.X, 0.3, pos.Z) * CFrame.Angles(0, 0, math.pi / 2) }, workspace)
	animer(onde, 0.45, { Size = Vector3.new(0.12, 20, 20), Transparency = 1 })
	Effets.secousse = math.max(Effets.secousse, force)
	task.delay(1, function()
		p:Destroy()
		onde:Destroy()
	end)
end

-- Coup d'épée : un disque de lumière qui s'ouvre jusqu'à la portée réelle du coup
-- « +5 » qui s'envole de la pièce ramassée
function Effets.gain(pos, mot, couleur)
	local p = invisible("Gain", CFrame.new(pos))
	local b = creer("BillboardGui", { Name = "Gain", Size = UDim2.fromOffset(120, 40), StudsOffsetWorldSpace = Vector3.new(0, 1.5, 0), AlwaysOnTop = true }, p)
	local t = Style.texte(b, { Size = UDim2.fromScale(1, 1), Text = mot, TextSize = 26, FontFace = Style.Titre, TextColor3 = couleur })
	Style.lisere(t, 2.5)
	animer(b, 0.7, { StudsOffsetWorldSpace = Vector3.new(0, 5, 0) })
	animer(t, 0.7, { TextTransparency = 1 })
	task.delay(0.75, function()
		p:Destroy()
	end)
end
-- Les pièces et les fragments de la piste tournent sur eux-mêmes
local tournants = {} -- [modèle] = { centre, pièces }
function Effets.butin(t)
	local dossier = workspace:FindFirstChild("Butin")
	for m in tournants do
		if not m.Parent then
			tournants[m] = nil
		end
	end
	for _, m in if dossier then dossier:GetChildren() else {} do
		local v = tournants[m]
		if not v then
			local centre = m:GetAttribute("Centre")
			v = { centre = centre, pieces = {} }
			for _, p in m:GetChildren() do
				if p:IsA("BasePart") and p.Name ~= "Rayon" then
					table.insert(v.pieces, { p, CFrame.new(centre):Inverse() * p.CFrame })
				end
			end
			tournants[m] = v
		end
		local cf = CFrame.new(v.centre + Vector3.new(0, math.sin(t * 2 + v.centre.X) * 0.3, 0)) * CFrame.Angles(0, t * 2.2 + v.centre.Z, 0)
		for _, c in v.pieces do
			c[1].CFrame = cf * c[2]
		end
	end
end
function Effets.coup(pos, portee, couleur)
	local onde = creer("Part", { Name = "Onde", Shape = Enum.PartType.Cylinder, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Material = Enum.Material.Neon, Color = couleur, Transparency = 0.45, Size = Vector3.new(0.1, 3, 3), CFrame = CFrame.new(pos.X, 0.35, pos.Z) * CFrame.Angles(0, 0, math.pi / 2) }, workspace)
	animer(onde, 0.35, { Size = Vector3.new(0.1, portee * 2, portee * 2), Transparency = 1 })
	local p = invisible("Impact", CFrame.new(pos))
	local traits = creer("ParticleEmitter", { Enabled = false, Texture = ETINCELLE, Lifetime = NumberRange.new(0.2, 0.4), Speed = NumberRange.new(portee * 2, portee * 3), SpreadAngle = Vector2.new(180, 10), Drag = 3, Rate = 0, LightEmission = 1, Size = NumberSequence.new(1.1, 0), Color = ColorSequence.new(couleur) }, p)
	traits:Emit(18)
	task.delay(0.6, function()
		p:Destroy()
		onde:Destroy()
	end)
end

------------------------------------------------ chaque arme frappe à sa façon ; une seule lueur douce, jamais de clignotement
local function eclat(forme, taille, cf, couleur, tr)
	return creer("Part", { Name = "Eclat", Shape = forme or Enum.PartType.Block, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Material = Enum.Material.Neon, Color = couleur, Transparency = tr or 0, Size = taille, CFrame = cf }, workspace)
end
local V, A, PI = Vector3.new, CFrame.Angles, math.pi
local FRAPPES = {}
function FRAPPES.eclairs(sol, r, couleur, p)
	for k = 0, 6 do -- des arcs électriques partent en étoile
		local a, prec = k * 2 * PI / 7 + math.random() * 0.5, sol + V(0, 2.5, 0)
		for q = 1, 4 do
			local d = r * q / 4
			local b = a + (math.random() - 0.5) * 0.7
			local pt = sol + V(math.cos(b) * d, 0.4 + math.random() * 3 * (1 - q / 5), math.sin(b) * d)
			local e = eclat(nil, V(0.22, 0.22, (pt - prec).Magnitude), CFrame.lookAt((pt + prec) / 2, pt), if q % 2 == 0 then couleur else couleur:Lerp(BLANC, 0.6))
			animer(e, 0.4, { Transparency = 1, Size = V(0.02, 0.02, e.Size.Z) })
			table.insert(p, e)
			prec = pt
		end
	end
end
function FRAPPES.piques(sol, r, couleur, p)
	for k = 0, 17 do -- des lames jaillissent du sol
		local a, d = k * 2.4, r * (0.35 + 0.65 * k / 17)
		local h = 2.6 + math.random() * 2.4
		local cf = CFrame.new(sol + V(math.cos(a) * d, 0, math.sin(a) * d)) * A(math.sin(a) * 0.35, a, -math.cos(a) * 0.35)
		local e = eclat(nil, V(0.7, 0.2, 0.7), cf * CFrame.new(0, -0.6, 0) * A(0, PI / 4, 0), if k % 3 == 0 then couleur:Lerp(BLANC, 0.55) else couleur)
		animer(e, 0.16, { Size = V(0.55, h, 0.55), CFrame = cf * CFrame.new(0, h / 2 - 0.3, 0) * A(0, PI / 4, 0) })
		task.delay(0.42, function()
			animer(e, 0.25, { Size = V(0.05, h, 0.05), Transparency = 1 })
		end)
		table.insert(p, e)
	end
end
function FRAPPES.croissants(sol, r, couleur, p)
	for s = -1, 1, 2 do -- deux lames d'énergie balaient tout autour
		for k = 0, 10 do
			local a = k / 10 * 2.5 + (if s == 1 then 0 else PI)
			local l = math.sin(k / 10 * PI)
			local function cf(d)
				return CFrame.new(sol + V(0, 2.4 + s * 0.5, 0)) * A(s * 0.16, a, 0) * CFrame.new(0, 0, d)
			end
			local e = eclat(nil, V(r * 0.09, 0.16, 0.3 + l * 1.5), cf(r * 0.25), couleur:Lerp(BLANC, l * 0.4), 0.05)
			animer(e, 0.45, { CFrame = cf(r * 0.95), Size = V(r * 0.26, 0.05, 0.2 + l * 0.9), Transparency = 1 })
			table.insert(p, e)
		end
	end
end
function FRAPPES.astre(sol, r, couleur, p)
	local c = sol + V(0, 2.6, 0)
	local boule = eclat(Enum.PartType.Ball, V(2, 2, 2), CFrame.new(c), couleur, 0.35)
	animer(boule, 0.45, { Size = V(r, r, r) * 1.7, Transparency = 1 })
	table.insert(p, boule)
	for k = 0, 11 do -- une couronne de rayons
		local cf = CFrame.new(c) * A(0, k * PI / 6, 0) * A(if k % 2 == 0 then 0.25 else -0.1, 0, 0)
		local e = eclat(nil, V(0.5, 0.5, 1), cf * CFrame.new(0, 0, 1), if k % 2 == 0 then couleur else couleur:Lerp(BLANC, 0.6))
		animer(e, 0.4, { Size = V(0.06, 0.06, r * 0.9), CFrame = cf * CFrame.new(0, 0, r * 0.75), Transparency = 1 })
		table.insert(p, e)
	end
end
local STYLES = { Nocturne = "croissants", Voltage = "eclairs", Comete = "piques", Glaciale = "piques", Faucheuse = "croissants", Eclipse = "astre", Solaris = "astre", Abysse = "croissants", Ronce = "piques", Infini = "astre", Piege = "eclairs" }
function Effets.frappe(pos, portee, couleur, arme)
	Effets.coup(pos, portee, couleur)
	local style = STYLES[arme]
	if not style then
		return
	end
	local p, sol = {}, Vector3.new(pos.X, math.max(0.2, pos.Y - 2.8), pos.Z)
	FRAPPES[style](sol, portee, couleur, p)
	if arme == "Infini" then
		FRAPPES.eclairs(sol, portee, Color3.fromRGB(120, 230, 255), p)
	end
	local lueur = creer("PointLight", { Color = couleur, Range = portee * 1.6, Brightness = 3 }, p[1])
	animer(lueur, 0.45, { Brightness = 0 })
	task.delay(0.9, function()
		for _, o in p do
			o:Destroy()
		end
	end)
end

-- Le rayon des armes qui tirent : il file droit devant et éclate au bout
function Effets.tir(pos, trajet, couleur)
	local boule = creer("Part", { Name = "Tir", Shape = Enum.PartType.Ball, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Material = Enum.Material.Neon, Color = couleur, Size = Vector3.new(1.6, 1.6, 1.6), CFrame = CFrame.new(pos) }, workspace)
	animer(boule, 0.45, { CFrame = CFrame.new(pos + trajet) })
	task.delay(0.45, function()
		boule:Destroy()
		Effets.coup(pos + trajet, 9, couleur)
	end)
end

-- Poussière sous les pieds de tous ceux qui courent vite
-- Couleurs d'équipe : contour bleu et sillages bleus pour ceux qui courent, rouge pour ceux qui attrapent, or pour le héros
local BLEU, ROUGE, DORE = Color3.fromRGB(60, 190, 255), Color3.fromRGB(255, 50, 60), Color3.fromRGB(255, 212, 70)
local equipes = {} -- [modèle] = { contour, sillages, couleur }
local function habiller(m, r, vitesse, enCourse)
	local e = equipes[m]
	if not enCourse then
		if e then
			e.contour:Destroy()
			for _, s in e.sillages do
				s:Destroy()
			end
			equipes[m] = nil
		end
		return
	end
	local heros = m:FindFirstChild("Contour") ~= nil and m:FindFirstChild("Tenue") == nil
	local couleur = if m:FindFirstChild("Tenue") then ROUGE elseif heros then DORE else BLEU
	if not e then
		e = { contour = creer("Highlight", { Name = "Equipe", FillTransparency = 1, OutlineTransparency = 0.1, DepthMode = Enum.HighlightDepthMode.Occluded }, m), sillages = {} }
		for _, x in { -1.15, 1.15 } do
			local haut = creer("Attachment", { Name = "SillageHaut", CFrame = CFrame.new(x, 0.25, 0.5) }, r)
			local bas = creer("Attachment", { Name = "SillageBas", CFrame = CFrame.new(x, -0.25, 0.5) }, r)
			local sillage = creer("Trail", { Name = "Sillage", Lifetime = 0.32, LightEmission = 1, Enabled = false, Transparency = NumberSequence.new(0.25, 1), WidthScale = NumberSequence.new(1, 0.1) }, r)
			sillage.Attachment0, sillage.Attachment1 = haut, bas
			table.insert(e.sillages, sillage)
			table.insert(e.sillages, haut)
			table.insert(e.sillages, bas)
		end
		equipes[m] = e
	end
	if e.couleur ~= couleur then
		e.couleur = couleur
		e.contour.OutlineColor = couleur
		for _, s in e.sillages do
			if s:IsA("Trail") then
				s.Color = ColorSequence.new(couleur)
			end
		end
	end
	for _, s in e.sillages do
		if s:IsA("Trail") then
			s.Enabled = vitesse > 19
		end
	end
end
local suivis, dernierTour = {}, 0
function Effets.poussiere(t, enCourse)
	if t - dernierTour < 0.2 then
		return
	end
	local dt = t - dernierTour
	dernierTour = t
	local vus = {}
	for _, m in workspace:GetChildren() do
		local r = m:FindFirstChildOfClass("Humanoid") and m:FindFirstChild("HumanoidRootPart")
		if r then
			local e = suivis[r]
			if not e then
				local a = creer("Attachment", { Name = "Pieds", CFrame = CFrame.new(0, -2.7, 0.6) }, r)
				e = { emetteur = creer("ParticleEmitter", { Enabled = false, Texture = FUMEE, Rate = 14, Lifetime = NumberRange.new(0.35, 0.6), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(35, 35), Size = NumberSequence.new(0.7, 2.2), Transparency = NumberSequence.new(0.6, 1), Color = ColorSequence.new(BLANC), LightInfluence = 1 }, a), pos = r.Position }
			end
			local d = (r.Position - e.pos) * Vector3.new(1, 0, 1)
			e.emetteur.Enabled = d.Magnitude / dt > 17
			habiller(m, r, d.Magnitude / dt, enCourse and r.Position.Y < 100)
			e.pos = r.Position
			vus[r] = e
		end
	end
	suivis = vus
	for m in equipes do
		if not m.Parent then
			equipes[m] = nil
		end
	end
end

-- La zone à atteindre s'illumine devant ceux qui courent
local zone = creer("Part", { Name = "Arrivee", Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Material = Enum.Material.Neon, Color = Color3.fromRGB(80, 255, 130), Transparency = 1, Size = Vector3.new(2 * L - 2, 0.05, C - 3) }, workspace)
function Effets.arrivee(visible, sens, t)
	zone.Transparency = if visible then 0.68 + 0.14 * math.sin(t * 5) else 1
	zone.CFrame = CFrame.new(0, 0.18, (P + C / 2) * sens)
end

local PAPIERS = { Color3.fromRGB(226, 188, 112), Color3.fromRGB(240, 242, 246), Color3.fromRGB(176, 140, 74), Color3.fromRGB(150, 160, 180) }
function Effets.confettis(gui)
	local nappe = creer("Frame", { Name = "Confettis", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 8 }, gui)
	for i = 1, 54 do
		local x, duree = math.random(), 1.8 + math.random() * 1.8
		local f = creer("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, -0.05 - math.random() * 0.25), Size = UDim2.fromOffset(math.random(3, 6), math.random(8, 14)), Rotation = math.random(0, 360), BackgroundColor3 = PAPIERS[i % #PAPIERS + 1], BorderSizePixel = 0, ZIndex = 8 }, nappe)
		animer(f, duree, { Position = UDim2.fromScale(x + (math.random() - 0.5) * 0.25, 1.1), Rotation = math.random(-700, 700) }, Enum.EasingStyle.Linear)
	end
	task.delay(4, function()
		nappe:Destroy()
	end)
end

-- Feux d'artifice autour de la piste : une fusée monte, puis une gerbe retombe doucement (jamais de flash)
local TEINTES = { Color3.fromRGB(255, 80, 150), Color3.fromRGB(255, 214, 80), Color3.fromRGB(90, 220, 255), Color3.fromRGB(150, 255, 140), Color3.fromRGB(200, 130, 255), Color3.fromRGB(255, 150, 70) }
Effets.centre = Vector3.zero -- là où est le joueur : la piste ou le lobby
local prochain, vol = 0, 0
local function feu()
	if vol >= 7 then -- reste fluide sur téléphone
		return
	end
	vol += 1
	local cote = if math.random() < 0.5 then -1 else 1
	local x, z
	if math.random() < 0.6 then -- droit devant, dans l'axe de la course
		x, z = math.random(-150, 150), (P + C + math.random(110, 190)) * cote
	else
		x, z = (L + math.random(110, 190)) * cote, math.random(-160, 160)
	end
	local haut = math.random(85, 165)
	local p = creer("Part", { Name = "Fusee", Shape = Enum.PartType.Ball, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 226, 150), Size = Vector3.new(1.6, 1.6, 1.6), CFrame = CFrame.new(Effets.centre + Vector3.new(x, -20, z)) }, workspace)
	local a, b = math.random(#TEINTES), math.random(#TEINTES)
	local function gerbe(couleur, vitesse, taille)
		return creer("ParticleEmitter", { Enabled = false, Rate = 0, Texture = ETINCELLE, LightEmission = 1, LightInfluence = 0, Lifetime = NumberRange.new(1.3, 2.1), Speed = NumberRange.new(vitesse * 0.85, vitesse), SpreadAngle = Vector2.new(180, 180), Drag = 1.6, Acceleration = Vector3.new(0, -14, 0), Size = NumberSequence.new(taille, taille * 0.3), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.6, 0.2), NumberSequenceKeypoint.new(1, 1) }), Color = ColorSequence.new(couleur) }, p)
	end
	local grande, coeur = gerbe(TEINTES[a], 78, 6), gerbe(TEINTES[b], 40, 5)
	animer(p, 1.1, { CFrame = CFrame.new(Effets.centre + Vector3.new(x, haut, z)) })
	task.delay(1.1, function()
		p.Transparency = 1
		grande:Emit(64)
		coeur:Emit(26)
	end)
	task.delay(3.4, function()
		vol -= 1
		p:Destroy()
	end)
end
function Effets.artifice(t)
	if t > prochain then
		prochain = t + 1 + math.random() * 1.6
		feu()
	end
end
-- Bouquet : `n` fusées à la suite
function Effets.bouquet(n)
	task.spawn(function()
		for _ = 1, n do
			feu()
			task.wait(0.35)
		end
	end)
end

-- Une esquive : trois silhouettes de lumière restent en arrière, et la neige gicle
function Effets.silhouettes(perso, couleur)
	local r = perso:FindFirstChild("HumanoidRootPart")
	if not r then
		return
	end
	local neige = invisible("Neige", CFrame.new(r.Position - Vector3.new(0, 2.6, 0)))
	creer("ParticleEmitter", { Enabled = false, Texture = FUMEE, Lifetime = NumberRange.new(0.3, 0.6), Speed = NumberRange.new(8, 16), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, -20, 0), Drag = 2, Rate = 0, Size = NumberSequence.new(1, 2.6), Transparency = NumberSequence.new(0.3, 1), Color = ColorSequence.new(BLANC) }, neige):Emit(14)
	task.delay(0.8, function()
		neige:Destroy()
	end)
	for k = 0, 2 do
		task.delay(k * 0.07, function()
			if not perso.Parent then
				return
			end
			local ombre = creer("Model", { Name = "Silhouette" }, workspace)
			for _, p in perso:GetChildren() do
				if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 1 then
					local c = creer("Part", { Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Material = Enum.Material.Neon, Color = couleur, Transparency = 0.62 + k * 0.08, Size = p.Size * 0.96, CFrame = p.CFrame }, ombre)
					animer(c, 0.32, { Transparency = 1 })
				end
			end
			task.delay(0.36, function()
				ombre:Destroy()
			end)
		end)
	end
end
-- Tout le monde se penche : dans les virages, à pleine vitesse, et très fort pendant une esquive
local hanches = {} -- [articulation] = { position d'origine, penché, incliné }
local plongeons = {} -- [nom] = { côté, début }
local chutes = {} -- [nom] = { début, durée, sens }
local ROULADE = 0.44
function Effets.plonger(nom, cote)
	plongeons[nom] = { cote, os.clock() }
end
-- `sens` : 1, projeté sur le dos ; -1, il trébuche et s'étale en avant
function Effets.tomber(nom, duree, sens)
	chutes[nom] = { os.clock(), duree, sens }
end
local function doux(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
function Effets.pencher(dt)
	local oeil, t = workspace.CurrentCamera.CFrame.Position, os.clock()
	for j in hanches do
		if not j.Parent then
			hanches[j] = nil
		end
	end
	for _, m in workspace:GetChildren() do
		local r = m:IsA("Model") and m:FindFirstChild("HumanoidRootPart")
		local bas = r and m:FindFirstChild("LowerTorso")
		local j = bas and bas:FindFirstChild("Root")
		if j and (r.Position - oeil).Magnitude < 160 then
			local h = hanches[j]
			if not h then
				h = { j.C0, 0, 0, m:GetAttribute("Taille") or 1 }
				hanches[j] = h
			end
			local v = r.CFrame:VectorToObjectSpace(r.AssemblyLinearVelocity)
			local roule, pique = math.clamp(-v.X / 60, -0.3, 0.3), -math.clamp(-v.Z / 30, 0, 1) * 0.16
			local p, c, haut = plongeons[m.Name], chutes[m.Name], 0
			local figure -- roulade ou chute : elle remplace le balancement
			if c and t < c[1] + c[2] then
				local x = t - c[1]
				local couche = doux(x / 0.28) * (1 - doux((x - c[2] + 0.45) / 0.45)) -- tombe vite, se relève à la fin
				local vol = math.sin(math.clamp(x / 0.32, 0, 1) * math.pi) * (if c[3] > 0 then 1.6 else 0.4)
				figure, haut = CFrame.Angles(couche * c[3] * 1.5, 0, 0), vol - couche * 1.45
			elseif p and t < p[2] + ROULADE then
				local u = (t - p[2]) / ROULADE
				figure, haut = CFrame.Angles(-0.25, 0, -p[1] * doux(u) * math.pi * 2), math.sin(u * math.pi) * 1.3 -- tour complet sur le côté
			end
			local k = math.min(1, dt * 14)
			h[2] += (roule - h[2]) * k
			h[3] += (pique - h[3]) * k
			local k2 = (m:GetAttribute("Taille") or 1) / h[4] -- un géant garde ses proportions
			j.C0 = (h[1] + h[1].Position * (k2 - 1) + Vector3.new(0, haut * k2, 0)) * (figure or CFrame.Angles(h[3], 0, h[2]))
		end
	end
end
-- Secousse douce de la caméra, vite amortie
function Effets.secouer(h, dt)
	if Effets.secousse > 0.01 then
		Effets.secousse *= math.max(0, 1 - dt * 7)
		h.CameraOffset = Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * Effets.secousse
	elseif Effets.secousse > 0 then
		Effets.secousse, h.CameraOffset = 0, Vector3.zero
	end
end
return Effets
