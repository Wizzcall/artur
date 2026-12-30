-- La boutique : quatre rayons, des cartes par rareté, et son propre avatar animé qui essaie l'article choisi.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Textes = require(Shared:WaitForChild("Textes"))
local Style = require(script.Parent:WaitForChild("Style"))
local Inventions = require(Shared:WaitForChild("Inventions"))
local Mannequin = require(script.Parent:WaitForChild("Mannequin"))
local Interface = require(script.Parent:WaitForChild("Interface"))
local Action = ReplicatedStorage:WaitForChild("Action")
local moi = Players.LocalPlayer
local T, creer, texte, animer = Textes.lire, Style.creer, Style.texte, Interface.animer
local rgb = Color3.fromRGB
local Boutique = {}
local clic = function() end
function Boutique.versRoue() end
function Boutique.auClic(f)
	clic = f
end
local RARETES = { { "Commun", rgb(70, 130, 230) }, { "Rare", rgb(140, 80, 240) }, { "Epique", rgb(232, 50, 130) }, { "Legendaire", rgb(240, 150, 30) }, { "RareExclusif", rgb(40, 196, 220) } }
local RAYONS = Config.Rayons
local GAUCHE = Enum.TextXAlignment.Left

-- Voile plein écran + fenêtre
local voile = creer("Frame", { Name = "Boutique", Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(8, 9, 14), BackgroundTransparency = 0.35, BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 10 }, Interface.gui)
Boutique.panneau = voile
local fenetre = creer("Frame", { Name = "Fenetre", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.53), Size = UDim2.fromOffset(740, 350), BackgroundColor3 = Style.Encre, BorderSizePixel = 0 }, voile)
local echelle = creer("UIScale", {}, fenetre)
Style.arrondir(fenetre, 22)
Style.contour(fenetre, rgb(10, 11, 16), 4, 0)
Style.degrade(fenetre, rgb(255, 255, 255), rgb(170, 176, 196))

-- En-tête
local entete = creer("Frame", { Name = "Entete", Size = UDim2.new(1, 0, 0, 56), BackgroundColor3 = Style.Nuit, BorderSizePixel = 0 }, fenetre)
Style.arrondir(entete, 22)
Style.relief(entete)
Style.sac(entete, 34, UDim2.fromOffset(38, 28))
Style.lisere(texte(entete, { Name = "Titre", Position = UDim2.fromOffset(62, 6), Size = UDim2.fromOffset(140, 44), TextSize = 26, Font = Style.Titre, Text = string.upper(T("Boutique")), TextXAlignment = GAUCHE }), 3)
local onglets = {}
local bourse = Style.porteMonnaie(entete, "Bourse", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -64, 0.5, 0), Size = UDim2.fromOffset(104, 34) })
Style.bouton(entete, { Name = "Fermer", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(44, 42), Text = "X", TextSize = 24 }, true, function()
	clic()
	Boutique.ouvrir(false)
end)

-- Vitrine : le personnage, le nom, la rareté, le grand bouton
local vitrine = creer("Frame", { Name = "Vitrine", Position = UDim2.fromOffset(14, 68), Size = UDim2.fromOffset(250, 268), BackgroundColor3 = Style.Nuit, BorderSizePixel = 0 }, fenetre)
Style.arrondir(vitrine, 16)
local fondVitrine = Style.degrade(vitrine, rgb(255, 255, 255), rgb(58, 62, 78))
Style.contour(vitrine, Style.Ivoire, 2.5, 0.2)
local vue = creer("ViewportFrame", { Name = "Vue", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 0, 134), BackgroundTransparency = 1, Ambient = rgb(185, 180, 200), LightColor = rgb(255, 246, 230), LightDirection = Vector3.new(0.5, -1, 0.8) }, vitrine)
local cam = creer("Camera", { FieldOfView = 32 }, vue)
vue.CurrentCamera = cam
local badge = creer("Frame", { Name = "Badge", Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(98, 22), BackgroundColor3 = Style.Encre, BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 2 }, vitrine)
Style.arrondir(badge, "rond")
local motBadge = texte(badge, { Name = "Mot", Size = UDim2.fromScale(1, 1), TextSize = 12, Font = Style.Titre })
local nom = texte(vitrine, { Name = "Nom", Position = UDim2.fromOffset(8, 136), Size = UDim2.new(1, -16, 0, 26), TextSize = 21, Font = Style.Titre })
local effet = texte(vitrine, { Name = "Effet", Position = UDim2.fromOffset(6, 161), Size = UDim2.new(1, -12, 0, 32), TextSize = 13, Font = Style.Titre, TextColor3 = rgb(255, 236, 170) })
Style.lisere(nom, 2.5)
-- Jauge : ce qu'il reste à gagner avant de pouvoir l'acheter
local jauge = creer("Frame", { Name = "Jauge", Position = UDim2.fromOffset(16, 194), Size = UDim2.new(1, -32, 0, 14), BackgroundColor3 = Style.Encre, BorderSizePixel = 0 }, vitrine)
Style.arrondir(jauge, "rond")
local plein = creer("Frame", { Name = "Plein", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Style.Or, BorderSizePixel = 0 }, jauge)
Style.arrondir(plein, "rond")
local motJauge = texte(jauge, { Name = "Mot", Size = UDim2.fromScale(1, 1), TextSize = 11, ZIndex = 2 })
Style.lisere(motJauge, 1.5)
local acheter = creer("TextButton", { Name = "Acheter", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -28, 0, 44), Text = "", AutoButtonColor = true, Modal = true, BorderSizePixel = 0 }, vitrine)
Style.arrondir(acheter, 14)
Style.relief(acheter)
Style.contour(acheter, Style.Ivoire, 2.5, 0)
local piece = Style.piece(acheter, 26, UDim2.new(0.5, -44, 0.5, -2))
local motAcheter = texte(acheter, { Name = "Mot", Size = UDim2.new(1, 0, 1, -4), TextSize = 23, Font = Style.Titre, ZIndex = 2 })
Style.lisere(motAcheter, 2.5)
local tailleAcheter = creer("UIScale", {}, acheter)

-- Dessin d'un article : l'image officielle du catalogue, ou une comète pour une traînée
local function dessiner(parent, a, t, position)
	local lueur = creer("Frame", { Name = "Lueur", AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromOffset(t * 0.86, t * 0.86), BackgroundColor3 = (a.couleur or Style.Ivoire):Lerp(Style.Ivoire, 0.35), BackgroundTransparency = 0.35, BorderSizePixel = 0 }, parent)
	Style.arrondir(lueur, "rond")
	Style.degrade(lueur, Color3.new(1, 1, 1), rgb(120, 110, 170))
	local cadre = creer("Frame", { Name = "Dessin", AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromOffset(t, t), BackgroundTransparency = 1 }, parent)
	if a.image then
		creer("ImageLabel", { Name = "Image", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Image = "rbxthumb://type=Asset&id=" .. a.image .. "&w=420&h=420" }, cadre)
		return cadre
	end
	if a.invention then
		local v = creer("ViewportFrame", { Name = "Invention", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.24, 1.24), BackgroundTransparency = 1, Ambient = rgb(200, 196, 214), LightColor = rgb(255, 250, 238), LightDirection = Vector3.new(0.5, -1, 1) }, cadre)
		local c = creer("Camera", { FieldOfView = 30 }, v)
		v.CurrentCamera = c
		Inventions.exposer(a.id, v, c, 0)
		return cadre, function(angle)
			Inventions.exposer(a.id, v, c, angle)
		end
	end
	local points = {}
	for q, c in a.couleurs do
		table.insert(points, ColorSequenceKeypoint.new((q - 1) / (#a.couleurs - 1), c))
	end
	for k, f in { { 0.36, 0.3, 0.62 }, { 0.5, 0.5, 0.98 }, { 0.66, 0.2, 0.7 }, { 0.22, 0.1, 0.4 }, { 0.8, 0.12, 0.44 } } do -- { hauteur, épaisseur, longueur }
		local ruban = creer("Frame", { Name = "Ruban", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.06, f[1]), Size = UDim2.fromScale(f[3], f[2] * 0.5), BackgroundColor3 = Style.Ivoire, BorderSizePixel = 0 }, cadre)
		Style.arrondir(ruban, "rond")
		creer("UIGradient", { Color = ColorSequence.new(points), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.15), NumberSequenceKeypoint.new(1, 1) }) }, ruban)
	end
	Style.lisere(texte(cadre, { Name = "Etoile", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.2, 0.48), Size = UDim2.fromScale(0.6, 0.6), TextSize = t * 0.56, Text = "★", TextColor3 = a.couleurs[1]:Lerp(Style.Ivoire, 0.55), ZIndex = 2 }), t * 0.025)
	return cadre
end

local avatar, pose, dessin, tourner
local function habiller(rayon)
	if avatar then
		avatar:Destroy()
	end
	avatar = Mannequin.creer(vue, if rayon.cle == "Trainees" then 913376220 else 507766388)
end
local essai
local function couleurA(couleurs, u)
	local k = math.min(math.floor(u * (#couleurs - 1)), #couleurs - 2)
	return couleurs[k + 1]:Lerp(couleurs[k + 2], u * (#couleurs - 1) - k)
end
local function essayer(rayon, article)
	for _, o in { essai or false, pose or false, dessin or false } do
		if o then
			o:Destroy()
		end
	end
	essai, pose, dessin, tourner = nil, nil, nil, nil
	local modele = article.image or (article.place and article.id)
	local lueur = vitrine:FindFirstChild("Lueur")
	if lueur then
		lueur:Destroy()
	end
	if avatar and modele then
		pose = Mannequin.mettre(avatar, modele)
	elseif avatar and article.couleurs then -- le ruban ondule derrière le personnage
		essai = creer("Model", { Name = "Essai" }, vue)
		for k = 0, 29 do
			local u = k / 29
			creer("Part", { Anchored = true, Size = Vector3.new(0.12, 2.5 - u * 1.5, 0.32), CFrame = CFrame.new(math.sin(u * 6) * 0.45, 2.9 + math.sin(u * 4) * 0.25, 1 + k * 0.29), Color = couleurA(article.couleurs, u), Material = Enum.Material.Neon, Transparency = u * 0.8 }, essai)
		end
	end
	vue.Visible = avatar ~= nil
	if not avatar or (not article.couleurs and not pose) then -- objet, ou avatar pas encore chargé : on montre le grand dessin
		vue.Visible = false
		dessin, tourner = dessiner(vitrine, article, 126, UDim2.fromOffset(125, 74))
	end
end

-- Les cartes
local grille = creer("Frame", { Name = "Grille", Position = UDim2.fromOffset(278, 68), Size = UDim2.fromOffset(448, 268), BackgroundTransparency = 1 }, fenetre)
local cartes = {}
local rayonActif, choisi = RAYONS[1], nil
local function possede(id)
	return string.find("," .. (moi:GetAttribute("Possede") or "") .. ",", "," .. id .. ",", 1, true) ~= nil
end
-- Ouvre directement un rayon (barre d'équipement)
function Boutique.rayon(cle)
	for _, r in RAYONS do
		if r.cle == cle then
			Boutique.garnir(r)
		end
	end
end
function Boutique.actualiser()
	local pieces = moi:GetAttribute("Pieces") or 0
	bourse.Text = tostring(pieces)
	local abordable = false
	for _, r in RAYONS do
		for _, a in r.articles do
			abordable = abordable or (not a.robux and not a.roue and pieces >= a.prix and not possede(a.id))
		end
	end
	Boutique.nouveaute = abordable -- petite pastille sur le bouton du menu
	if not choisi then
		return
	end
	local porte = moi:GetAttribute(rayonActif.attribut)
	for _, c in cartes do
		local aMoi, sel = possede(c.article.id), c.article == choisi
		c.trait.Color, c.trait.Thickness = if sel then Style.Or else Style.Ivoire, if sel then 5 else 2
		c.trait.Transparency = if sel then 0 else 0.45
		c.prix.Text = if porte == c.article.id then T("Equipee") elseif aMoi then T("AToi") elseif c.article.robux then T("PrixRobux", c.article.robux) elseif c.article.roue then "0,001 %" elseif c.article.prix == 0 then T("Offert") else tostring(c.article.prix)
		c.piece.Visible = not aMoi and c.article.prix > 0
		c.prix.TextColor3 = if porte == c.article.id then rgb(130, 255, 160) elseif aMoi or pieces >= c.article.prix then Style.Ivoire else rgb(255, 150, 160)
	end
	local aMoi, manque = possede(choisi.id), choisi.prix - pieces
	local rarete = RARETES[choisi.rarete]
	nom.Text, motBadge.Text, motBadge.TextColor3 = T(choisi.id), T(rarete[1]), rarete[2]:Lerp(Style.Ivoire, 0.45)
	vitrine.BackgroundColor3 = rarete[2]
	local special = not aMoi and (choisi.robux or choisi.roue)
	jauge.Visible = not aMoi and not special
	plein.Size = UDim2.fromScale(math.clamp(pieces / math.max(1, choisi.prix), 0.06, 1), 1)
	motJauge.Text = math.min(pieces, choisi.prix) .. " / " .. choisi.prix
	piece.Visible = not aMoi and not special and manque <= 0
	motAcheter.Text = if porte == choisi.id then T("Retirer") elseif aMoi then T("Equiper") elseif choisi.robux then T("PrixRobux", choisi.robux) elseif choisi.roue then T("AllerRoue") elseif manque > 0 then T("Manque", manque) else "      " .. choisi.prix
	motAcheter.TextSize = if not aMoi and manque > 0 then 18 else 23
	acheter.BackgroundColor3 = if porte == choisi.id then Style.Sang elseif aMoi then Style.Ciel elseif manque > 0 then rgb(96, 92, 140) else rgb(40, 190, 100)
end
-- À quoi sert l'article
local function utilite(a)
	if a.gel then
		return T("Effet" .. a.id, a.gel, a.portee, a.recharge)
	elseif a.usages then
		return T("Effet" .. a.id, a.usages, a.duree)
	elseif a.force then
		return T("EffetAiles", a.force, a.recharge)
	elseif a.bonus then
		return T("EffetBonus", a.bonus) .. (if a.boucliers > 0 then "\n" .. T("EffetBouclier", a.boucliers) else "")
	end
	return T("EffetTrainee", a.depart)
end
local function choisir(article)
	effet.Text = utilite(article)
	choisi = article
	essayer(rayonActif, article)
	Boutique.actualiser()
end
local function garnir(rayon)
	rayonActif = rayon
	for _, c in cartes do
		c.bouton:Destroy()
	end
	table.clear(cartes)
	for cle, o in onglets do
		o.BackgroundColor3 = if cle == rayon.cle then Style.Sang else Style.Encre
	end
	for i, a in rayon.articles do
		local rarete = RARETES[a.rarete]
		local b = creer("TextButton", { Name = a.id, Position = UDim2.fromOffset((i - 1) % 3 * 152, math.floor((i - 1) / 3) * 138), Size = UDim2.fromOffset(144, 130), Text = "", AutoButtonColor = false, BackgroundColor3 = rarete[2], BorderSizePixel = 0 }, grille)
		Style.arrondir(b, 16)
		Style.degrade(b, rgb(205, 200, 225), rgb(52, 46, 84))
		local trait = Style.contour(b, Style.Ivoire, 2, 0.45)
		dessiner(b, a, 78, UDim2.new(0.5, 0, 0, 41))
		texte(b, { Name = "Nom", Position = UDim2.fromOffset(4, 78), Size = UDim2.new(1, -8, 0, 18), TextSize = 13, Font = Style.Titre, Text = T(a.id) })
		local pied = creer("Frame", { Name = "Pied", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -7), Size = UDim2.new(1, -20, 0, 24), BackgroundColor3 = Style.Encre, BackgroundTransparency = 0.15, BorderSizePixel = 0 }, b)
		Style.arrondir(pied, "rond")
		local p = Style.piece(pied, 18, UDim2.new(0, 16, 0.5, 0))
		local prix = texte(pied, { Name = "Prix", Size = UDim2.fromScale(1, 1), TextSize = 15, Font = Style.Titre })
		local taille = creer("UIScale", {}, b)
		b.Activated:Connect(function()
			clic()
			taille.Scale = 0.93
			animer(taille, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
			choisir(a)
		end)
		cartes[i] = { bouton = b, article = a, trait = trait, prix = prix, piece = p }
	end
	habiller(rayon)
	choisir(rayon.articles[1])
end
Boutique.garnir = garnir
local ordre = table.clone(RAYONS)
table.insert(ordre, 1, table.remove(ordre)) -- les exclusivités d'abord
for i, r in ordre do
	local etoile = r.cle == "Exclusifs"
	onglets[r.cle] = Style.bouton(entete, { Name = r.cle, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, if etoile then 190 else 232 + (i - 2) * 68, 0.5, 0), Size = UDim2.fromOffset(if etoile then 38 else 64, 36), Text = if etoile then "★" else T(r.cle), TextSize = if etoile then 21 else 12, TextColor3 = if etoile then Style.Or else Style.Ivoire }, false, function()
		clic()
		garnir(r)
	end)
end
acheter.Activated:Connect(function()
	clic()
	tailleAcheter.Scale = 0.92
	animer(tailleAcheter, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	if choisi.roue and not possede(choisi.id) then
		Boutique.ouvrir(false)
		Boutique.versRoue()
		return
	end
	if possede(choisi.id) or (moi:GetAttribute("Pieces") or 0) >= choisi.prix then
		Action:FireServer(choisi.id)
	end
end)
garnir(RAYONS[1])
moi.AttributeChanged:Connect(Boutique.actualiser)

function Boutique.ouvrir(oui)
	voile.Visible = oui
	if oui then
		habiller(rayonActif)
		choisir(choisi)
		local e = workspace.CurrentCamera.ViewportSize
		local s = math.clamp(math.min((e.Y - 24) / 364, (e.X - 40) / 750), 0.55, 1.35)
		echelle.Scale = s * 0.7
		animer(echelle, 0.3, { Scale = s }, Enum.EasingStyle.Back)
	end
end
-- Chapeau et épée : de face ; traînée : de profil ; ailes : on tourne autour, surtout côté dos
function Boutique.image(t)
	if not voile.Visible then
		return
	end
	if tourner then
		tourner(math.sin(t * 0.9) * 0.6)
	end
	if rayonActif.cle == "Chapeaux" then
		local a = math.sin(t * 0.7) * 0.7
		cam.CFrame = CFrame.lookAt(Vector3.new(math.sin(a) * 9, 5.6, -math.cos(a) * 9), Vector3.new(0, 4.6, 0))
	elseif rayonActif.cle == "Epees" then
		local a = 0.35 + math.sin(t * 0.7) * 0.6
		cam.CFrame = CFrame.lookAt(Vector3.new(math.sin(a) * 14, 4.6, -math.cos(a) * 14), Vector3.new(0, 3.3, -0.6))
	elseif rayonActif.cle == "Trainees" then
		local a = 1.15 + math.sin(t * 0.6) * 0.35
		cam.CFrame = CFrame.lookAt(Vector3.new(-math.sin(a) * 17, 6.4, 2 - math.cos(a) * 17), Vector3.new(0, 2.9, 2.4))
	else
		local a = math.sin(t * 0.55) * 1.3
		cam.CFrame = CFrame.lookAt(Vector3.new(math.sin(a) * 13, 5, math.cos(a) * 13), Vector3.new(0, 3.1, 0))
	end
end
return Boutique
