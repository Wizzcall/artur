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
local RARETES = { { "Commun", rgb(132, 146, 168) }, { "Rare", rgb(96, 154, 220) }, { "Epique", rgb(168, 118, 214) }, { "Legendaire", rgb(226, 168, 84) }, { "RareExclusif", rgb(92, 204, 206) } }
local RAYONS = Config.Rayons
local GAUCHE = Enum.TextXAlignment.Left

-- Voile plein écran + fenêtre
local voile = creer("Frame", { Name = "Boutique", Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(8, 9, 14), BackgroundTransparency = 0.35, BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 10 }, Interface.gui)
Boutique.panneau = voile
local fenetre = Style.fenetre(voile, { Name = "Fenetre", Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(756, 356) })
local echelle = creer("UIScale", {}, fenetre)

-- En-tête : titre, rayons soulignés, solde, croix
local entete = creer("Frame", { Name = "Entete", Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1 }, fenetre)
texte(entete, { Name = "Titre", Position = UDim2.fromOffset(20, 0), Size = UDim2.fromOffset(110, 52), TextSize = 27, FontFace = Style.Titre, Text = string.upper(T("Boutique")), TextXAlignment = GAUCHE })
Style.bloc(entete, "Ligne", 0, 51, 756, 1, Style.Ivoire, 0.88)
local onglets = {}
local bourse = Style.porteMonnaie(entete, "Bourse", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -54, 0.5, 0), Size = UDim2.fromOffset(92, 28), BackgroundColor3 = Style.Carte, BackgroundTransparency = 0 })
Style.fermer(entete, function()
	clic()
	Boutique.ouvrir(false)
end)

-- Vitrine : le personnage, la rareté, le nom, l'effet, le bouton
local vitrine = creer("Frame", { Name = "Vitrine", Position = UDim2.fromOffset(16, 66), Size = UDim2.fromOffset(250, 274), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, fenetre)
Style.arrondir(vitrine, 4)
local fondVitrine = Style.degrade(vitrine, Style.Carte, Style.Carte)
local vue = creer("ViewportFrame", { Name = "Vue", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 0, 134), BackgroundTransparency = 1, Ambient = rgb(178, 182, 194), LightColor = rgb(255, 246, 230), LightDirection = Vector3.new(0.5, -1, 0.8) }, vitrine)
local cam = creer("Camera", { FieldOfView = 32 }, vue)
vue.CurrentCamera = cam
local motBadge = texte(vitrine, { Name = "Badge", Position = UDim2.fromOffset(16, 138), Size = UDim2.new(1, -32, 0, 12), TextSize = 10, FontFace = Style.Gras, TextXAlignment = GAUCHE, ZIndex = 2 })
local nom = texte(vitrine, { Name = "Nom", Position = UDim2.fromOffset(16, 149), Size = UDim2.new(1, -32, 0, 30), TextSize = 26, FontFace = Style.Titre, TextXAlignment = GAUCHE })
local effet = texte(vitrine, { Name = "Effet", Position = UDim2.fromOffset(16, 179), Size = UDim2.new(1, -24, 0, 30), TextSize = 11, TextColor3 = rgb(190, 197, 210), TextXAlignment = GAUCHE })
-- Filet : ce qu'il reste à gagner avant de pouvoir l'acheter
local jauge = creer("Frame", { Name = "Jauge", Position = UDim2.fromOffset(16, 214), Size = UDim2.new(1, -32, 0, 2), BackgroundColor3 = rgb(56, 63, 78), BorderSizePixel = 0 }, vitrine)
local plein = creer("Frame", { Name = "Plein", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Style.Or, BorderSizePixel = 0 }, jauge)
local acheter = creer("TextButton", { Name = "Acheter", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(1, -32, 0, 40), Text = "", AutoButtonColor = true, Modal = true, BorderSizePixel = 0 }, vitrine)
Style.arrondir(acheter, 4)
local traitAcheter = Style.contour(acheter)
local piece = Style.piece(acheter, 14, UDim2.new(0.5, -34, 0.5, 0))
local motAcheter = texte(acheter, { Name = "Mot", Size = UDim2.fromScale(1, 1), TextSize = 21, FontFace = Style.Titre, ZIndex = 2 })

-- Dessin d'un article : l'image officielle du catalogue, ou une comète pour une traînée
local function dessiner(parent, a, t, position)
	local cadre = creer("Frame", { Name = "Dessin", AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromOffset(t, t), BackgroundTransparency = 1 }, parent)
	if a.image then
		creer("ImageLabel", { Name = "Image", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Image = "rbxthumb://type=Asset&id=" .. a.image .. "&w=420&h=420" }, cadre)
		return cadre
	end
	if a.invention then
		local v = creer("ViewportFrame", { Name = "Invention", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.24, 1.24), BackgroundTransparency = 1, Ambient = rgb(190, 194, 204), LightColor = rgb(255, 250, 238), LightDirection = Vector3.new(0.5, -1, 1) }, cadre)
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
	for k = 0, 8 do -- filets de vitesse : un long au centre, de plus en plus courts vers les bords
		local e = math.abs(k - 4)
		local ruban = creer("Frame", { Name = "Ruban", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1.02 - e * 0.05 - k % 2 * 0.06, 0.14 + k * 0.09), Size = UDim2.fromScale(1.05 - e * 0.13 - k % 2 * 0.14, if e == 0 then 0.055 elseif k % 2 == 0 then 0.034 else 0.02), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, cadre)
		creer("UIGradient", { Rotation = 180, Color = ColorSequence.new(points), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.3), NumberSequenceKeypoint.new(1, 1) }) }, ruban)
	end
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
		dessin, tourner = dessiner(vitrine, article, 126, UDim2.fromOffset(125, 72))
	end
end

-- Les cartes
local grille = creer("Frame", { Name = "Grille", Position = UDim2.fromOffset(278, 66), Size = UDim2.fromOffset(462, 274), BackgroundTransparency = 1 }, fenetre)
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
		c.trait.Thickness, c.trait.Transparency = if sel then 1.5 else 1, if sel then 0 else 0.9
		c.prix.Text = if porte == c.article.id then T("Equipee") elseif aMoi then T("AToi") elseif c.article.robux then T("PrixRobux", c.article.robux) elseif c.article.roue then "0,001 %" elseif c.article.prix == 0 then T("Offert") else tostring(c.article.prix)
		c.piece.Visible = not aMoi and c.article.prix > 0
		c.prix.TextColor3 = if porte == c.article.id then Style.Vert elseif aMoi or pieces < c.article.prix then Style.Gris else Style.Ivoire
		c.prix.Position = UDim2.fromOffset(if c.piece.Visible then 30 else 12, 110)
	end
	local aMoi, manque = possede(choisi.id), choisi.prix - pieces
	local rarete = RARETES[choisi.rarete]
	nom.Text, motBadge.Text, motBadge.TextColor3 = T(choisi.id), T(rarete[1]), rarete[2]
	fondVitrine.Color = ColorSequence.new(Style.Carte:Lerp(if choisi.rarete == 5 then choisi.couleur else rarete[2], 0.34), Style.Carte)
	local special = not aMoi and (choisi.robux or choisi.roue)
	jauge.Visible = not aMoi and not special
	plein.Size = UDim2.fromScale(math.clamp(pieces / math.max(1, choisi.prix), 0, 1), 1)
	piece.Visible = not aMoi and not special and manque <= 0
	motAcheter.Text = if porte == choisi.id then T("Retirer") elseif aMoi then T("Equiper") elseif choisi.robux then T("PrixRobux", choisi.robux) elseif choisi.roue then T("AllerRoue") elseif manque > 0 then T("Manque", manque) else "    " .. choisi.prix
	local clair = porte ~= choisi.id and (aMoi or special or manque <= 0) -- une seule action possible : bouton clair
	acheter.BackgroundColor3 = if clair then Style.Ivoire else rgb(36, 41, 52)
	motAcheter.TextColor3 = if clair then Style.Encre elseif porte == choisi.id then Style.Ivoire else Style.Gris
	traitAcheter.Transparency = if clair then 1 else 0.86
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
		o.TextColor3 = if cle == rayon.cle then Style.Ivoire else Style.Gris
		o.Filet.Visible = cle == rayon.cle
	end
	local n = if #rayon.articles <= 4 then 2 else 3 -- peu d'articles : de grandes cartes
	for i, a in rayon.articles do
		local rarete = RARETES[a.rarete]
		local b = creer("TextButton", { Name = a.id, Position = UDim2.fromOffset((i - 1) % n * (468 / n), math.floor((i - 1) / n) * 140), Size = UDim2.fromOffset(468 / n - 6, 134), Text = "", AutoButtonColor = true, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, grille)
		Style.arrondir(b, 4)
		Style.degrade(b, Style.Carte:Lerp(if a.rarete == 5 then a.couleur else rarete[2], 0.22), Style.Carte)
		local trait = Style.contour(b, Style.Ivoire, 1, 0.9)
		dessiner(b, a, if n == 2 then 104 else 74, if n == 2 then UDim2.new(1, -72, 0, 62) else UDim2.new(0.5, 0, 0, 43))
		texte(b, { Name = "Nom", Position = UDim2.fromOffset(12, 86), Size = UDim2.new(1, -20, 0, 22), TextSize = 17, FontFace = Style.Titre, Text = T(a.id), TextXAlignment = GAUCHE })
		local p = Style.piece(b, 11, UDim2.fromOffset(18, 118))
		local prix = texte(b, { Name = "Prix", Position = UDim2.fromOffset(30, 110), Size = UDim2.new(1, -40, 0, 16), TextSize = 12, FontFace = Style.Gras, TextXAlignment = GAUCHE })
		creer("Frame", { Name = "Rarete", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0, 118), Size = UDim2.fromOffset(16, 2), BackgroundColor3 = rarete[2], BorderSizePixel = 0 }, b)
		b.Activated:Connect(function()
			clic()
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
	local b = creer("TextButton", { Name = r.cle, Position = UDim2.fromOffset(132 + (i - 1) * 78, 0), Size = UDim2.fromOffset(78, 52), BackgroundTransparency = 1, Text = T(if r.cle == "Exclusifs" then "RareExclusif" else r.cle), TextSize = if r.cle == "Exclusifs" then 14 else 16, FontFace = Style.Titre }, entete)
	creer("Frame", { Name = "Filet", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(46, 2), BackgroundColor3 = Style.Or, BorderSizePixel = 0 }, b)
	b.Activated:Connect(function()
		clic()
		garnir(r)
	end)
	onglets[r.cle] = b
end
acheter.Activated:Connect(function()
	clic()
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
		local s = math.clamp(math.min((e.Y - 24) / 356, (e.X - 40) / 756), 0.55, 1.35)
		echelle.Scale = s * 0.96
		animer(echelle, 0.25, { Scale = s })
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
