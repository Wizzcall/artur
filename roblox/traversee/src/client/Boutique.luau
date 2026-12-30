-- La boutique : deux rayons, des cartes par rareté, et son propre personnage en 3D qui essaie l'article choisi.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Textes = require(Shared:WaitForChild("Textes"))
local Chapeaux = require(Shared:WaitForChild("Chapeaux"))
local Style = require(script.Parent:WaitForChild("Style"))
local Interface = require(script.Parent:WaitForChild("Interface"))
local Action = ReplicatedStorage:WaitForChild("Action")
local moi = Players.LocalPlayer
local T, creer, texte, animer = Textes.lire, Style.creer, Style.texte, Interface.animer
local rgb = Color3.fromRGB
local Boutique = {}
local clic = function() end
function Boutique.auClic(f)
	clic = f
end
local RARETES = { { "Commun", rgb(70, 130, 230) }, { "Rare", rgb(140, 80, 240) }, { "Epique", rgb(232, 50, 130) }, { "Legendaire", rgb(240, 150, 30) } }
local RAYONS = { { cle = "Trainees", attribut = "Trainee", articles = Config.Trainees }, { cle = "Chapeaux", attribut = "Chapeau", articles = Config.Chapeaux } }
local GAUCHE = Enum.TextXAlignment.Left

-- Voile plein écran + fenêtre
local voile = creer("Frame", { Name = "Boutique", Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(8, 6, 30), BackgroundTransparency = 0.35, BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 10 }, Interface.gui)
Boutique.panneau = voile
local fenetre = creer("Frame", { Name = "Fenetre", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.53), Size = UDim2.fromOffset(740, 350), BackgroundColor3 = Style.Encre, BorderSizePixel = 0 }, voile)
local echelle = creer("UIScale", {}, fenetre)
Style.arrondir(fenetre, 22)
Style.contour(fenetre, Style.Or, 4, 0)
Style.degrade(fenetre, rgb(255, 255, 255), rgb(170, 160, 220))

-- En-tête
local entete = creer("Frame", { Name = "Entete", Size = UDim2.new(1, 0, 0, 56), BackgroundColor3 = Style.Nuit, BorderSizePixel = 0 }, fenetre)
Style.arrondir(entete, 22)
Style.relief(entete)
Style.ampoules(fenetre, 740, 5)
Style.sac(entete, 34, UDim2.fromOffset(38, 28))
Style.lisere(texte(entete, { Name = "Titre", Position = UDim2.fromOffset(64, 6), Size = UDim2.fromOffset(170, 44), TextSize = 30, Font = Style.Titre, Text = string.upper(T("Boutique")), TextXAlignment = GAUCHE }), 3)
local onglets = {}
local bourse = Style.porteMonnaie(entete, "Bourse", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -66, 0.5, 0), Size = UDim2.fromOffset(112, 34) })
Style.bouton(entete, { Name = "Fermer", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(44, 42), Text = "X", TextSize = 24 }, true, function()
	clic()
	Boutique.ouvrir(false)
end)

-- Vitrine : le personnage, le nom, la rareté, le grand bouton
local vitrine = creer("Frame", { Name = "Vitrine", Position = UDim2.fromOffset(14, 68), Size = UDim2.fromOffset(250, 268), BackgroundColor3 = Style.Nuit, BorderSizePixel = 0 }, fenetre)
Style.arrondir(vitrine, 16)
local fondVitrine = Style.degrade(vitrine, rgb(255, 255, 255), rgb(70, 60, 130))
Style.contour(vitrine, Style.Ivoire, 2.5, 0.2)
local vue = creer("ViewportFrame", { Name = "Vue", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 0, 158), BackgroundTransparency = 1, Ambient = rgb(185, 180, 200), LightColor = rgb(255, 246, 230), LightDirection = Vector3.new(0.5, -1, 0.8) }, vitrine)
local cam = creer("Camera", { FieldOfView = 32 }, vue)
vue.CurrentCamera = cam
local badge = creer("Frame", { Name = "Badge", Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(98, 22), BackgroundColor3 = Style.Encre, BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 2 }, vitrine)
Style.arrondir(badge, "rond")
local motBadge = texte(badge, { Name = "Mot", Size = UDim2.fromScale(1, 1), TextSize = 12, Font = Style.Titre })
local nom = texte(vitrine, { Name = "Nom", Position = UDim2.fromOffset(8, 164), Size = UDim2.new(1, -16, 0, 26), TextSize = 21, Font = Style.Titre })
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

-- Le mannequin : son avatar si possible, sinon une petite silhouette
local mannequin, tete
local function habiller()
	if mannequin then
		mannequin:Destroy()
	end
	mannequin, tete = nil, nil
	local c = moi.Character
	if c and c:FindFirstChild("UpperTorso") then
		c.Archivable = true
		local copie = c:Clone()
		for _, n in { "Tenue", "Deguisement", "Contour", "Chapeau" } do
			local o = copie:FindFirstChild(n)
			if o then
				o:Destroy()
			end
		end
		copie:PivotTo(CFrame.new(0, 3, 0))
		mannequin, tete = copie, copie:FindFirstChild("Head")
	end
	if not tete then
		mannequin = Instance.new("Model")
		local function p(n, sx, sy, sz, x, y, z, c3, ax)
			return creer("Part", { Name = n, Anchored = true, Size = Vector3.new(sx, sy, sz), CFrame = CFrame.new(x, y, z) * CFrame.Angles(ax or 0, 0, 0), Color = c3, Material = Enum.Material.SmoothPlastic }, mannequin)
		end
		local peau, haut, bas = rgb(255, 206, 160), rgb(60, 140, 255), rgb(40, 50, 120)
		tete = p("Head", 1.2, 1.2, 1.2, 0, 4.7, 0, peau)
		p("Torse", 2, 2, 1, 0, 3, 0, haut)
		p("BrasG", 0.95, 2, 0.95, -1.5, 3, -0.5, haut, 0.6)
		p("BrasD", 0.95, 2, 0.95, 1.5, 3, 0.5, haut, -0.6)
		p("JambeG", 0.95, 2, 0.95, -0.5, 1, 0.45, bas, -0.5)
		p("JambeD", 0.95, 2, 0.95, 0.5, 1, -0.45, bas, 0.5)
		for _, x in { -0.28, 0.28 } do
			p("Oeil", 0.16, 0.24, 0.05, x, 4.8, -0.61, rgb(30, 26, 60))
		end
	end
	mannequin.Parent = vue
end
local essai
local function couleurA(couleurs, u)
	local k = math.min(math.floor(u * (#couleurs - 1)), #couleurs - 2)
	return couleurs[k + 1]:Lerp(couleurs[k + 2], u * (#couleurs - 1) - k)
end
local function essayer(rayon, article)
	if essai then
		essai:Destroy()
	end
	essai = creer("Model", { Name = "Essai" }, vue)
	if rayon.cle == "Chapeaux" then
		Chapeaux.batir(article.id, tete.CFrame, essai)
	else -- le ruban ondule derrière le personnage
		for k = 0, 15 do
			local u = k / 15
			creer("Part", { Anchored = true, Size = Vector3.new(0.14, 2.5 - u * 1.4, 0.62), CFrame = CFrame.new(math.sin(u * 6) * 0.45, 2.9 + math.sin(u * 4) * 0.25, 1 + k * 0.56), Color = couleurA(article.couleurs, u), Material = Enum.Material.Neon, Transparency = u * 0.75 }, essai)
		end
	end
end

-- Les cartes
local grille = creer("Frame", { Name = "Grille", Position = UDim2.fromOffset(278, 68), Size = UDim2.fromOffset(448, 268), BackgroundTransparency = 1 }, fenetre)
local cartes = {}
local rayonActif, choisi = RAYONS[1], nil
local function possede(id)
	return string.find("," .. (moi:GetAttribute("Possede") or "") .. ",", "," .. id .. ",", 1, true) ~= nil
end
function Boutique.actualiser()
	local pieces = moi:GetAttribute("Pieces") or 0
	bourse.Text = tostring(pieces)
	local abordable = false
	for _, r in RAYONS do
		for _, a in r.articles do
			abordable = abordable or (pieces >= a.prix and not possede(a.id))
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
		c.prix.Text = if porte == c.article.id then T("Equipee") elseif aMoi then T("AToi") else tostring(c.article.prix)
		c.piece.Visible = not aMoi
		c.prix.TextColor3 = if porte == c.article.id then rgb(130, 255, 160) elseif aMoi or pieces >= c.article.prix then Style.Ivoire else rgb(255, 150, 160)
	end
	local aMoi, manque = possede(choisi.id), choisi.prix - pieces
	local rarete = RARETES[choisi.rarete]
	nom.Text, motBadge.Text, motBadge.TextColor3 = T(choisi.id), T(rarete[1]), rarete[2]:Lerp(Style.Ivoire, 0.45)
	vitrine.BackgroundColor3 = rarete[2]
	jauge.Visible = not aMoi
	plein.Size = UDim2.fromScale(math.clamp(pieces / choisi.prix, 0.06, 1), 1)
	motJauge.Text = math.min(pieces, choisi.prix) .. " / " .. choisi.prix
	piece.Visible = not aMoi and manque <= 0
	motAcheter.Text = if porte == choisi.id then T("Retirer") elseif aMoi then T("Equiper") elseif manque > 0 then T("Manque", manque) else "      " .. choisi.prix
	motAcheter.TextSize = if not aMoi and manque > 0 then 18 else 23
	acheter.BackgroundColor3 = if porte == choisi.id then Style.Sang elseif aMoi then Style.Ciel elseif manque > 0 then rgb(96, 92, 140) else rgb(40, 190, 100)
end
local function choisir(article)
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
		Style.degrade(b, rgb(255, 255, 255), rgb(80, 70, 140))
		local trait = Style.contour(b, Style.Ivoire, 2, 0.45)
		if rayon.cle == "Trainees" then
			for k = 0, 2 do -- trois rubans qui filent
				local ruban = creer("Frame", { Name = "Ruban", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(72 + (k - 1) * 6, 28 + k * 17), Size = UDim2.fromOffset(104 - math.abs(k - 1) * 26, 13), Rotation = -12, BackgroundColor3 = Style.Ivoire, BorderSizePixel = 0 }, b)
				Style.arrondir(ruban, "rond")
				local points = {}
				for q, c in a.couleurs do
					table.insert(points, ColorSequenceKeypoint.new((q - 1) / (#a.couleurs - 1), c))
				end
				creer("UIGradient", { Color = ColorSequence.new(points) }, ruban)
			end
		else
			local v = creer("ViewportFrame", { Name = "Vue", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 0, 76), BackgroundTransparency = 1, Ambient = rgb(190, 186, 205), LightColor = rgb(255, 246, 230), LightDirection = Vector3.new(0.5, -1, 0.8) }, b)
			v.CurrentCamera = creer("Camera", { FieldOfView = 30, CFrame = CFrame.lookAt(Vector3.new(-2.6, 2, -5), Vector3.new(0, 0.55, 0)) }, v)
			creer("Part", { Anchored = true, Size = Vector3.new(1.2, 1.2, 1.2), CFrame = CFrame.new(), Color = rgb(150, 140, 190), Material = Enum.Material.SmoothPlastic }, v)
			Chapeaux.batir(a.id, CFrame.new(), v)
		end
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
	choisir(rayon.articles[1])
end
for i, r in RAYONS do
	onglets[r.cle] = Style.bouton(entete, { Name = r.cle, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 278 + (i - 1) * 130, 0.5, 0), Size = UDim2.fromOffset(122, 36), Text = T(r.cle), TextSize = 18 }, false, function()
		clic()
		garnir(r)
	end)
end
acheter.Activated:Connect(function()
	clic()
	tailleAcheter.Scale = 0.92
	animer(tailleAcheter, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	if possede(choisi.id) or (moi:GetAttribute("Pieces") or 0) >= choisi.prix then
		Action:FireServer(choisi.id)
	end
end)
habiller()
garnir(RAYONS[1])
moi.AttributeChanged:Connect(Boutique.actualiser)

function Boutique.ouvrir(oui)
	voile.Visible = oui
	if oui then
		habiller()
		choisir(choisi)
		local e = workspace.CurrentCamera.ViewportSize
		local s = math.clamp(math.min((e.Y - 24) / 364, (e.X - 40) / 750), 0.55, 1.35)
		echelle.Scale = s * 0.7
		animer(echelle, 0.3, { Scale = s }, Enum.EasingStyle.Back)
	end
end
-- Le personnage tourne doucement ; plan serré pour un chapeau, large pour une traînée
function Boutique.image(t)
	if not voile.Visible then
		return
	end
	if rayonActif.cle == "Chapeaux" then
		local a = math.sin(t * 0.7) * 0.7
		cam.CFrame = CFrame.lookAt(Vector3.new(math.sin(a) * 9, 5.8, -math.cos(a) * 9), Vector3.new(0, 4.7, 0))
	else
		local a = 1.15 + math.sin(t * 0.6) * 0.35
		cam.CFrame = CFrame.lookAt(Vector3.new(-math.sin(a) * 17, 6.4, 2 - math.cos(a) * 17), Vector3.new(0, 2.9, 2.4))
	end
end
return Boutique
