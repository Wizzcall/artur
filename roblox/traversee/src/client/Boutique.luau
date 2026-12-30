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
local SonsArmes = require(script.Parent:WaitForChild("SonsArmes"))
local Action = ReplicatedStorage:WaitForChild("Action")
local SoundService = game:GetService("SoundService")
local moi = Players.LocalPlayer
local T, creer, texte, animer = Textes.lire, Style.creer, Style.texte, Interface.animer
local rgb = Color3.fromRGB
local Boutique = {}
local clic = function() end
function Boutique.versRoue() end
function Boutique.auClic(f)
	clic = f
end
local RARETES = { { "Commun", rgb(104, 122, 156) }, { "Rare", rgb(40, 98, 200) }, { "Epique", rgb(118, 54, 186) }, { "Legendaire", rgb(214, 142, 44) }, { "RareExclusif", rgb(24, 146, 158) } }
local RAYONS = Config.Rayons
local GAUCHE = Enum.TextXAlignment.Left

-- Voile plein écran + fenêtre
local voile = creer("Frame", { Name = "Boutique", Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(8, 9, 14), BackgroundTransparency = 0.35, BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 10 }, Interface.gui)
Boutique.panneau = voile
local fenetre = creer("Frame", { Name = "Fenetre", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.53), Size = UDim2.fromOffset(740, 392), BackgroundColor3 = Style.Encre, BorderSizePixel = 0 }, voile)
local echelle = creer("UIScale", {}, fenetre)
Style.arrondir(fenetre, 13)
Style.matiere(fenetre, "Panneau", nil, 0.27)

-- En-tête
local entete = creer("Frame", { Name = "Entete", Size = UDim2.new(1, 0, 0, 98), BackgroundTransparency = 1, ZIndex = 2 }, fenetre)
Style.anime(entete, "Coffre", 78, UDim2.fromOffset(40, 24), 5)
local titre = texte(entete, { Name = "Titre", Position = UDim2.fromOffset(74, 7), Size = UDim2.fromOffset(240, 44), TextColor3 = Style.Or, TextSize = 25, FontFace = Style.Titre, Text = string.upper(T("Boutique")), TextXAlignment = GAUCHE })
Style.metal(titre)
Style.lisere(titre, 3)
local onglets = {}
local bourse = Style.porteMonnaie(entete, "Bourse", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -146, 0, 31), Size = UDim2.fromOffset(116, 34) })
local bourseFragments = Style.porteMonnaie(entete, "BourseFragments", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -66, 0, 31), Size = UDim2.fromOffset(74, 34) }, true)
Style.bouton(entete, { Name = "Fermer", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0, 31), Size = UDim2.fromOffset(44, 40), Text = "X", TextSize = 20 }, true, function()
	clic()
	Boutique.ouvrir(false)
end)

-- Vitrine : le personnage, le nom, la rareté, le grand bouton
local vitrine = creer("Frame", { Name = "Vitrine", Position = UDim2.fromOffset(14, 108), Size = UDim2.fromOffset(250, 270), BackgroundColor3 = Style.Nuit, BorderSizePixel = 0 }, fenetre)
Style.arrondir(vitrine, 12)
local plaque = Style.matiere(vitrine, "Carte", nil, 0.24)
creer("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), rgb(92, 96, 112)) }, plaque)
Style.matiere(vitrine, "CadreOr", nil, 0.24)
local socle = Style.objet(vitrine, "Socle", 164, UDim2.fromOffset(125, 112), 1)
local vue = creer("ViewportFrame", { Name = "Vue", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 0, 134), ZIndex = 2, BackgroundTransparency = 1, Ambient = rgb(185, 180, 200), LightColor = rgb(255, 246, 230), LightDirection = Vector3.new(0.5, -1, 0.8) }, vitrine)
local cam = creer("Camera", { FieldOfView = 32 }, vue)
vue.CurrentCamera = cam
local badge = creer("Frame", { Name = "Badge", Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(98, 20), BackgroundColor3 = Style.Encre, BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 4 }, vitrine)
Style.arrondir(badge, 6)
local motBadge = texte(badge, { Name = "Mot", Size = UDim2.fromScale(1, 1), TextSize = 12, FontFace = Style.Titre })
local nom = texte(vitrine, { Name = "Nom", Position = UDim2.fromOffset(8, 143), Size = UDim2.new(1, -16, 0, 26), TextSize = 21, FontFace = Style.Titre })
local effet = texte(vitrine, { Name = "Effet", Position = UDim2.fromOffset(6, 165), Size = UDim2.new(1, -12, 0, 30), TextSize = 12, FontFace = Style.Titre, TextColor3 = rgb(255, 236, 170) })
Style.lisere(nom, 2.5)
-- Jauge : ce qu'il reste à gagner avant de pouvoir l'acheter
local jauge = creer("Frame", { Name = "Jauge", Position = UDim2.fromOffset(16, 198), Size = UDim2.new(1, -32, 0, 12), BackgroundColor3 = Style.Encre, BorderSizePixel = 0 }, vitrine)
Style.arrondir(jauge, "rond")
local plein = creer("Frame", { Name = "Plein", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Style.Or, BorderSizePixel = 0 }, jauge)
Style.arrondir(plein, "rond")
Style.degrade(plein, Color3.new(1, 1, 1), rgb(170, 130, 80))
local motJauge = texte(jauge, { Name = "Mot", Size = UDim2.fromScale(1, 1), TextSize = 11, ZIndex = 2 })
Style.lisere(motJauge, 1.5)
local acheter = creer("TextButton", { Name = "Acheter", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(1, -28, 0, 42), Text = "", AutoButtonColor = true, Modal = true, BorderSizePixel = 0 }, vitrine)
Style.arrondir(acheter, 10)
Style.matiere(acheter, "Bouton", nil, 0.17)
Style.matiere(acheter, "CadreOr", nil, 0.17)
local piece = Style.piece(acheter, 26, UDim2.new(0.5, -44, 0.5, -2))
local eclat = Style.fragment(acheter, 28, UDim2.new(0.5, -34, 0.5, -2))
local motAcheter = texte(acheter, { Name = "Mot", Size = UDim2.new(1, 0, 1, -4), TextSize = 23, FontFace = Style.Titre, ZIndex = 2 })
Style.lisere(motAcheter, 2.5)
local tailleAcheter = creer("UIScale", {}, acheter)
-- Pour les objets en stock : choisir celui qu'on emporte
local porter = Style.bouton(vitrine, { Name = "Porter", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -12), Size = UDim2.fromOffset(108, 42), Visible = false }, false, function()
	clic()
	Boutique.porter()
end)
local motPorter = texte(porter, { Name = "Mot", Size = UDim2.new(1, 0, 1, -4), TextSize = 15, FontFace = Style.Titre, ZIndex = 3 })
Style.lisere(motPorter, 2.2)

-- Dessin d'un article : l'image officielle du catalogue, ou une comète pour une traînée
local function dessiner(parent, a, t, position)
	local cadre = creer("Frame", { Name = "Dessin", AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromOffset(t, t), BackgroundTransparency = 1 }, parent)
	if a.image then
		creer("ImageLabel", { Name = "Image", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Image = "rbxthumb://type=Asset&id=" .. a.image .. "&w=420&h=420" }, cadre)
		return cadre
	end
	if a.invention then
		local v = creer("ViewportFrame", { Name = "Invention", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.24, 1.24), BackgroundTransparency = 1, Ambient = rgb(150, 154, 170), LightColor = rgb(255, 250, 238), LightDirection = Vector3.new(0.5, -1, 1) }, cadre)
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
	local tete = creer("Frame", { Name = "Tete", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.16, 0.5), Size = UDim2.fromScale(0.3, 0.3), BackgroundColor3 = a.couleurs[1]:Lerp(Style.Ivoire, 0.75), BorderSizePixel = 0, ZIndex = 2 }, cadre) -- la tête brillante de la comète
	Style.arrondir(tete, "rond")
	Style.contour(tete, a.couleurs[1], t * 0.05, 0.45)
	return cadre
end

local avatar, pose, dessin, tourner
local morceau -- la musique d'une danse à l'essai
local function taire()
	if morceau then
		morceau:Destroy()
		morceau = nil
	end
end
function Boutique.ecoute()
	return morceau ~= nil
end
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
	local modele = article.place and (article.image or article.id)
	taire()
	if article.danse then -- l'avatar fait la danse, en musique si elle en a une
		if avatar then
			avatar:Destroy()
		end
		avatar = Mannequin.creer(vue, article.danse)
		pose = nil
		if article.musique and voile.Visible then
			morceau = creer("Sound", { Name = "EssaiDanse", SoundId = "rbxassetid://" .. article.musique, Volume = article.volume * 0.7, Looped = true }, SoundService)
			morceau.TimePosition = article.debut or 0
			morceau:Play()
		end
	elseif avatar and modele then
		pose = Mannequin.mettre(avatar, modele)
	elseif avatar and article.couleurs then -- le ruban ondule derrière le personnage
		essai = creer("Model", { Name = "Essai" }, vue)
		for k = 0, 29 do
			local u = k / 29
			creer("Part", { Anchored = true, Size = Vector3.new(0.12, 2.5 - u * 1.5, 0.32), CFrame = CFrame.new(math.sin(u * 6) * 0.45, 2.9 + math.sin(u * 4) * 0.25, 1 + k * 0.29), Color = couleurA(article.couleurs, u), Material = Enum.Material.Neon, Transparency = u * 0.8 }, essai)
		end
	end
	vue.Visible = avatar ~= nil
	if not avatar or (not article.couleurs and not article.danse and not pose) then -- objet, ou avatar pas encore chargé : on montre le grand dessin
		vue.Visible = false
		dessin, tourner = dessiner(vitrine, article, 104, UDim2.fromOffset(133, 64))
		dessin.ZIndex = 2
	end
end

-- Les cartes
local grille = creer("Frame", { Name = "Grille", Position = UDim2.fromOffset(278, 108), Size = UDim2.fromOffset(448, 270), BackgroundTransparency = 1 }, fenetre)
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
	local pieces, fragments = moi:GetAttribute("Pieces") or 0, moi:GetAttribute("Fragments") or 0
	bourse.Text, bourseFragments.Text = tostring(pieces), tostring(fragments)
	-- Ce que coûte un article, et ce qu'on a dans cette monnaie
	local function cout(a)
		return a.fragments or a.prix, if a.fragments then fragments else pieces
	end
	local abordable = false
	for _, r in RAYONS do
		for _, a in r.articles do
			local prix, bourseA = cout(a)
			abordable = abordable or (not a.robux and not a.roue and not a.usages and bourseA >= prix and not possede(a.id))
		end
	end
	Boutique.nouveaute = abordable -- petite pastille sur le bouton du menu
	if not choisi then
		return
	end
	local porte = moi:GetAttribute(rayonActif.attribut)
	local VERTCLAIR = rgb(130, 255, 160)
	for _, c in cartes do
		local a = c.article
		local prix, bourseA = cout(a)
		local aMoi = possede(a.id)
		c.dore.Visible = a == choisi
		c.prix.Text = if porte == a.id and not a.usages then T("Equipee") elseif aMoi then T("AToi") elseif a.robux then T("PrixRobux", a.robux) elseif a.roue then "0,001 %" elseif prix == 0 then T("Offert") else tostring(prix)
		c.piece.Visible = not aMoi and prix > 0
		c.prix.TextColor3 = if porte == a.id and not a.usages then VERTCLAIR elseif aMoi or a.robux or a.roue or bourseA >= prix then Style.Ivoire else rgb(255, 150, 160)
		if c.stock then
			local n = moi:GetAttribute("Stock" .. a.id) or 0
			c.stock.Text, c.stock.TextColor3 = "x" .. n, if n == 0 then rgb(170, 174, 188) elseif porte == a.id then VERTCLAIR else Style.Or
		end
	end
	local rarete = RARETES[choisi.rarete]
	nom.Text, motBadge.Text, motBadge.TextColor3 = T(choisi.id), T(rarete[1]), rarete[2]:Lerp(Style.Ivoire, 0.45)
	vitrine.BackgroundColor3, plaque.ImageColor3 = rarete[2]:Lerp(Style.Encre, 0.6), rarete[2]
	local prix, bourseA = cout(choisi)
	local aMoi, manque = possede(choisi.id), prix - bourseA
	local special = not aMoi and (choisi.robux or choisi.roue)
	local stock = choisi.usages and (moi:GetAttribute("Stock" .. choisi.id) or 0)
	local complet = stock and stock >= Config.StockMax
	jauge.Visible = not aMoi and not special
	plein.Size = UDim2.fromScale(math.clamp(if stock then stock / Config.StockMax else bourseA / math.max(1, prix), 0.06, 1), 1)
	plein.BackgroundColor3 = if stock then Style.Vert elseif choisi.fragments then rgb(196, 110, 255) else Style.Or
	motJauge.Text = if stock then T("Stock", stock, Config.StockMax) else math.min(bourseA, prix) .. " / " .. prix
	-- Objet en stock : deux boutons, racheter à gauche et porter à droite
	porter.Visible = stock ~= nil and stock > 0
	motPorter.Text = T(if porte == choisi.id then "Retirer" else "Equiper")
	Style.teindre(porter, if porte == choisi.id then Style.Rouge else Style.Bleu)
	acheter.Position = if porter.Visible then UDim2.new(0, 68, 1, -12) else UDim2.new(0.5, 0, 1, -12)
	acheter.Size = if porter.Visible then UDim2.fromOffset(108, 42) else UDim2.new(1, -28, 0, 42)
	local payable = not aMoi and not special and manque <= 0 and not complet
	piece.Visible, eclat.Visible = payable and not choisi.fragments, payable and choisi.fragments ~= nil
	piece.Position = UDim2.new(0.5, if porter.Visible then -30 else -44, 0.5, -2)
	motAcheter.Text = if complet then T("Complet") elseif porte == choisi.id and not stock then T("Retirer") elseif aMoi then T("Equiper") elseif choisi.robux then T("PrixRobux", choisi.robux) elseif choisi.roue then T("AllerRoue") elseif manque > 0 then T(if choisi.fragments then "ManqueFragments" else "Manque", manque) else "      " .. prix
	motAcheter.TextSize = if complet or not aMoi and not special and manque > 0 then (if porter.Visible then 11 else 16) else 20
	Style.teindre(acheter, if porte == choisi.id and not stock then Style.Rouge elseif aMoi then Style.Bleu elseif complet or manque > 0 and not special then Style.Eteint else Style.Vert)
end
function Boutique.porter()
	Action:FireServer(choisi.id, "Porter")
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
	if a.danse then
		return T("EffetDanse") .. "\n" .. T(if a.musique then "AvecMusique" else "SansMusique")
	end
	return T("EffetTrainee", a.depart)
end
local function choisir(article)
	effet.Text = utilite(article)
	if article ~= choisi and article.usages == nil and article.place == "Outil" and voile.Visible then
		SonsArmes.essayer(article.id)
	end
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
		Style.teindre(o, if cle == rayon.cle then Style.Rouge else rgb(52, 58, 74))
	end
	local grand = #rayon.articles <= 4 -- peu d'articles : de grandes cartes, deux par ligne
	local serre = #rayon.articles > 6
	local colonnes, pas = if grand then 2 elseif serre then 4 else 3, if grand then 228 elseif serre then 114 else 152
	for i, a in rayon.articles do
		local rarete = RARETES[a.rarete]
		local b = creer("TextButton", { Name = a.id, Position = UDim2.fromOffset((i - 1) % colonnes * pas, math.floor((i - 1) / colonnes) * 138), Size = UDim2.fromOffset(pas - 8, 130), Text = "", AutoButtonColor = false, BackgroundColor3 = rarete[2]:Lerp(Style.Encre, 0.6), BorderSizePixel = 0 }, grille)
		Style.arrondir(b, 10)
		creer("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), rgb(96, 100, 116)) }, Style.matiere(b, "Carte", rarete[2], 0.2))
		local dore = Style.matiere(b, "CadreOr", nil, 0.2, 4)
		Style.objet(b, "Socle", if grand then 112 else 88, UDim2.new(0.5, 0, 0, 61), 1)
		dessiner(b, a, if grand then 70 else 60, UDim2.new(0.5, 4, 0, if grand then 41 else 39)).ZIndex = 2
		texte(b, { Name = "Nom", Position = UDim2.fromOffset(4, 83), Size = UDim2.new(1, -8, 0, 16), ZIndex = 3, TextSize = if serre then 11 else 12, FontFace = Style.Titre, Text = T(a.id) })
		local stock = a.usages and texte(b, { Name = "Stock", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -9, 0, 7), Size = UDim2.fromOffset(34, 20), TextSize = 16, FontFace = Style.Titre, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4 })
		if stock then
			Style.lisere(stock, 2.2)
		end
		local pied = creer("Frame", { Name = "Pied", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -20, 0, 22), ZIndex = 3, BackgroundColor3 = Style.Encre, BackgroundTransparency = 0.25, BorderSizePixel = 0 }, b)
		Style.arrondir(pied, 5)
		local p = (if a.fragments then Style.fragment else Style.piece)(pied, 18, UDim2.new(0, 16, 0.5, 0))
		local prix = texte(pied, { Name = "Prix", Size = UDim2.fromScale(1, 1), TextSize = 13, FontFace = Style.Titre })
		local taille = creer("UIScale", {}, b)
		b.Activated:Connect(function()
			clic()
			taille.Scale = 0.93
			animer(taille, 0.25, { Scale = 1 }, Enum.EasingStyle.Quint)
			choisir(a)
		end)
		cartes[i] = { bouton = b, article = a, dore = dore, prix = prix, piece = p, stock = stock }
	end
	habiller(rayon)
	choisir(rayon.articles[1])
end
Boutique.garnir = garnir
-- string.upper ne connaît pas les accents
local ACCENTS = { ["é"] = "É", ["î"] = "Î", ["ü"] = "Ü", ["ä"] = "Ä" }
local function majuscules(mot)
	for petit, grand in ACCENTS do
		mot = string.gsub(mot, petit, grand)
	end
	return string.upper(mot)
end
local ordre = table.clone(RAYONS)
table.insert(ordre, 1, table.remove(ordre)) -- les exclusivités d'abord
for i, r in ordre do
	local etoile = r.cle == "Exclusifs"
	onglets[r.cle] = Style.bouton(entete, { Name = r.cle, Position = UDim2.fromOffset(if etoile then 14 else 68 + (i - 2) * 110, 60), Size = UDim2.fromOffset(if etoile then 48 else 104, 38), Text = if etoile then "★" else majuscules(T(r.cle)), TextSize = if etoile then 21 else 13, TextColor3 = if etoile then Style.Or else Style.Ivoire }, false, function()
		clic()
		garnir(r)
	end)
end
acheter.Activated:Connect(function()
	clic()
	tailleAcheter.Scale = 0.92
	animer(tailleAcheter, 0.3, { Scale = 1 }, Enum.EasingStyle.Quint)
	if choisi.roue and not possede(choisi.id) then
		Boutique.ouvrir(false)
		Boutique.versRoue()
		return
	end
	local assez = (moi:GetAttribute(if choisi.fragments then "Fragments" else "Pieces") or 0) >= (choisi.fragments or choisi.prix)
	if choisi.usages and assez and (moi:GetAttribute("Stock" .. choisi.id) or 0) < Config.StockMax then
		SonsArmes.ramasser("Piece")
	end
	if possede(choisi.id) or assez then
		Action:FireServer(choisi.id)
	end
end)
garnir(RAYONS[1])
moi.AttributeChanged:Connect(Boutique.actualiser)

function Boutique.ouvrir(oui)
	voile.Visible = oui
	taire()
	if oui then
		habiller(rayonActif)
		choisir(choisi)
		local e = workspace.CurrentCamera.ViewportSize
		local s = math.clamp(math.min((e.Y - 14) / 428, (e.X - 40) / 750), 0.55, 1.35)
		echelle.Scale = s * 0.9
		animer(echelle, 0.3, { Scale = s }, Enum.EasingStyle.Quint)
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
	elseif rayonActif.cle == "Danses" then
		cam.CFrame = CFrame.lookAt(Vector3.new(math.sin(t * 0.4) * 5, 4.4, -13.5), Vector3.new(0, 2.8, 0))
	elseif rayonActif.cle == "Trainees" then
		local a = 1.15 + math.sin(t * 0.6) * 0.35
		cam.CFrame = CFrame.lookAt(Vector3.new(-math.sin(a) * 17, 6.4, 2 - math.cos(a) * 17), Vector3.new(0, 2.9, 2.4))
	else
		local a = math.sin(t * 0.55) * 1.3
		cam.CFrame = CFrame.lookAt(Vector3.new(math.sin(a) * 13, 5, math.cos(a) * 13), Vector3.new(0, 3.1, 0))
	end
end
return Boutique
