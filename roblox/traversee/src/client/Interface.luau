-- Barre de score, annonces, décompte, vote avec maquettes 3D et écran de fin.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Textes = require(Shared:WaitForChild("Textes"))
local Style = require(script.Parent:WaitForChild("Style"))
local moi = Players.LocalPlayer
Textes.Langue = Textes.depuisLocale(moi.LocaleId)
local T, creer, texte = Textes.lire, Style.creer, Style.texte
local CIEL, ORANGE, ENCRE = Style.Ciel, Style.Sang, Style.Encre
local Interface = {}
local clic = function() end
function Interface.auClic(f)
	clic = f
end

local function animer(o, duree, props, style)
	TweenService:Create(o, TweenInfo.new(duree, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end
Interface.animer = animer
local gui = creer("ScreenGui", { Name = "Traversee", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, moi:WaitForChild("PlayerGui"))
Interface.gui = gui

------------------------------------------------ guirlande en haut de l'écran
local AMPOULES = { Color3.fromRGB(255, 70, 70), Color3.fromRGB(255, 214, 70), Color3.fromRGB(80, 220, 120), Color3.fromRGB(90, 170, 255) }
local ampoules = {}
for i = 0, 27 do
	local u = (i % 7) / 7
	local a = creer("Frame", { Name = "Ampoule", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new((i + 0.5) / 28, 0, 0, 2 + 44 * u * (1 - u)), Size = UDim2.fromOffset(9, 12), BackgroundColor3 = AMPOULES[i % 4 + 1], BorderSizePixel = 0, ZIndex = 0 }, gui)
	Style.arrondir(a, "rond")
	ampoules[i + 1] = a
end
function Interface.clignoter(t)
	for i, a in ampoules do
		a.BackgroundTransparency = 0.25 + 0.25 * math.sin(t * 2.5 + (i % 4) * 1.57)
	end
end

------------------------------------------------ barre de score
local barre = creer("Frame", { Name = "Barre", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(380, 62), BackgroundTransparency = 1 }, gui)
local function capsule(nom, x, couleur, mot)
	local f = creer("Frame", { Name = nom, Position = UDim2.fromOffset(x, 8), Size = UDim2.fromOffset(122, 46), BackgroundColor3 = couleur, BorderSizePixel = 0 }, barre)
	Style.arrondir(f, 12)
	Style.contour(f, Style.Ivoire, 2.5, 0)
	Style.relief(f)
	Style.ampoules(f, 122, 2, 0.7)
	local n = texte(f, { Name = "Nombre", Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, 0, 0, 26), ZIndex = 5, TextSize = 25, Font = Style.Titre })
	texte(f, { Name = "Mot", Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 13), TextSize = 11, Text = T(mot) })
	return f, n
end
local capCoureurs, nbCoureurs = capsule("CapsuleCoureurs", 0, CIEL, "MotCoureurs")
local capChasseurs, nbChasseurs = capsule("CapsuleChasseurs", 258, ORANGE, "MotChasseurs")
local centre = creer("Frame", { Name = "Centre", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(128, 62), BackgroundColor3 = ENCRE, BorderSizePixel = 0, ZIndex = 2 }, barre)
Style.arrondir(centre, 14)
Style.contour(centre, Style.Or, 2.5, 0)
local chrono = texte(centre, { Name = "Chrono", Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 36), TextSize = 33, Font = Style.Titre, ZIndex = 3 })
local points = {}
for i = 1, Config.Traversees do -- une pastille par traversée
	points[i] = creer("Frame", { Name = "Point" .. i, Position = UDim2.fromOffset(28 + (i - 1) * 25, 44), Size = UDim2.fromOffset(22, 8), BackgroundColor3 = Style.Ivoire, BackgroundTransparency = 0.7, BorderSizePixel = 0, ZIndex = 3 }, centre)
	Style.arrondir(points[i], "rond")
end
local etape = texte(gui, { Name = "Etape", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 76), Size = UDim2.fromOffset(420, 20), TextSize = 16, Font = Style.Titre })
Style.lisere(etape, 2)
function Interface.score(n, phase, reste, coureurs, chasseurs, mot)
	local s = math.ceil(reste)
	chrono.Text = string.format("%d:%02d", math.floor(s / 60), s % 60)
	chrono.TextColor3 = if phase == "Course" and reste < 10 then Style.Corail else Style.Ivoire
	capCoureurs.Visible, capChasseurs.Visible = n > 0, n > 0
	nbCoureurs.Text, nbChasseurs.Text = tostring(coureurs), tostring(chasseurs)
	for i, p in points do
		p.BackgroundColor3 = if i <= n then Style.Or else Style.Ivoire
		p.BackgroundTransparency = if i <= n then 0 else 0.7
	end
	etape.Text = mot
end

------------------------------------------------ minuit, à l'heure du joueur
-- `d` : date locale (os.date). Donne les secondes restantes avant la nouvelle année et l'année fêtée.
function Interface.minuit(d)
	if d.month == 12 then
		return (31 - d.day) * 86400 + 86400 - d.hour * 3600 - d.min * 60 - d.sec, d.year + 1
	end
	return 0, d.year
end
function Interface.rebours(d)
	local s, annee = Interface.minuit(d)
	if s > 0 then
		return T("NouvelAn", string.format("%d:%02d:%02d", s // 3600, s // 60 % 60, s % 60))
	end
	return T("BonneAnnee", annee)
end

------------------------------------------------ annonces
local bandeau = creer("Frame", { Name = "Bandeau", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.new(0.9, 0, 0, 104), BackgroundColor3 = ENCRE, BackgroundTransparency = 1, BorderSizePixel = 0 }, gui)
creer("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0), NumberSequenceKeypoint.new(0.7, 0), NumberSequenceKeypoint.new(1, 1) }) }, bandeau)
local grand = texte(gui, { Name = "Grand", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.4, -12), Size = UDim2.new(0.92, 0, 0, 62), Font = Style.Titre, TextTransparency = 1, TextScaled = true })
creer("UITextSizeConstraint", { MaxTextSize = 54 }, grand)
local traitGrand = Style.lisere(grand, 4)
local echelle = creer("UIScale", {}, grand)
local sous = texte(gui, { Name = "Sous", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.4, 32), Size = UDim2.new(0.86, 0, 0, 30), TextSize = 19, TextWrapped = true, TextTransparency = 1 })
local traitSous = Style.lisere(sous, 2)
traitGrand.Transparency, traitSous.Transparency = 1, 1
local fil = 0
function Interface.annoncer(titre, detail, couleur, duree)
	fil += 1
	local n = fil
	grand.Text, sous.Text, grand.TextColor3 = titre, detail or "", couleur or Style.Ivoire
	grand.TextTransparency, sous.TextTransparency, traitGrand.Transparency, traitSous.Transparency = 0, 0, 0, 0
	bandeau.BackgroundTransparency = 0.45
	echelle.Scale = 0.6
	animer(echelle, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(duree or 2.4, function()
		if n == fil then
			animer(grand, 0.35, { TextTransparency = 1 })
			animer(sous, 0.35, { TextTransparency = 1 })
			animer(traitGrand, 0.35, { Transparency = 1 })
			animer(traitSous, 0.35, { Transparency = 1 })
			animer(bandeau, 0.35, { BackgroundTransparency = 1 })
		end
	end)
end
-- 3, 2, 1
local chiffre = texte(gui, { Name = "Chiffre", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.72), Size = UDim2.fromOffset(200, 130), TextSize = 110, Font = Style.Titre, TextColor3 = Style.Or, TextTransparency = 1 })
local traitChiffre = Style.lisere(chiffre, 6)
traitChiffre.Transparency = 1
local zoom = creer("UIScale", {}, chiffre)
function Interface.decompte(n)
	chiffre.Text, chiffre.TextTransparency, traitChiffre.Transparency, zoom.Scale = tostring(n), 0, 0, 1.7
	animer(zoom, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(0.55, function()
		animer(chiffre, 0.3, { TextTransparency = 1 })
		animer(traitChiffre, 0.3, { Transparency = 1 })
	end)
end

------------------------------------------------ vote : chaque carte montre une maquette 3D du lieu
local bulletin = creer("Frame", { Name = "Vote", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.58), Size = UDim2.fromOffset(560, 206), BackgroundTransparency = 1, Visible = false }, gui)
local tailleVote = creer("UIScale", {}, bulletin)
Style.lisere(texte(bulletin, { Name = "Titre", Size = UDim2.new(1, 0, 0, 32), TextSize = 27, Font = Style.Titre, Text = T("Vote") }), 3)
local vignettes, monVote, choixVu = {}, nil, nil
for i = 1, 3 do
	local b = creer("TextButton", { Name = "Carte" .. i, Position = UDim2.fromOffset((i - 1) * 190, 42), Size = UDim2.fromOffset(180, 160), Text = "", AutoButtonColor = false, BackgroundColor3 = Style.Ivoire, BorderSizePixel = 0 }, bulletin)
	Style.arrondir(b, 16)
	Style.ampoules(b, 180, 4)
	local trait = Style.contour(b, Style.Ivoire, 3, 0)
	local degrade = creer("UIGradient", { Rotation = 90 }, b)
	local vue = creer("ViewportFrame", { Name = "Vue", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 0, 112), BackgroundTransparency = 1, Ambient = Color3.fromRGB(170, 175, 185), LightColor = Color3.fromRGB(255, 250, 235), LightDirection = Vector3.new(-0.6, -1, -0.4) }, b)
	local cam = creer("Camera", { FieldOfView = 40 }, vue)
	vue.CurrentCamera = cam
	local bas = creer("Frame", { Name = "Bas", Position = UDim2.fromOffset(0, 118), Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = ENCRE, BorderSizePixel = 0 }, b)
	Style.arrondir(bas, 14)
	local nom = texte(bas, { Name = "Nom", Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -58, 1, 0), TextSize = 15, Font = Style.Titre, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true })
	local pastille = creer("Frame", { Name = "Compte", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(36, 28), BackgroundColor3 = Style.Ivoire, BorderSizePixel = 0 }, bas)
	Style.arrondir(pastille, "rond")
	local compte = texte(pastille, { Name = "Voix", Size = UDim2.fromScale(1, 1), TextSize = 18, Font = Style.Titre, TextColor3 = ENCRE })
	local taille = creer("UIScale", {}, b)
	b.Activated:Connect(function()
		monVote = i
		clic()
		taille.Scale = 0.92
		animer(taille, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		ReplicatedStorage.Vote:FireServer(i)
	end)
	vignettes[i] = { trait = trait, degrade = degrade, vue = vue, cam = cam, nom = nom, compte = compte, pastille = pastille }
end
function Interface.vote(visible, ecran, t)
	if visible and not bulletin.Visible then
		animer(tailleVote, 0.3, { Scale = math.clamp((ecran.Y - 60) / 340, 0.75, 1.25) }, Enum.EasingStyle.Back)
	elseif not visible then
		monVote, tailleVote.Scale = nil, 0.5
	end
	bulletin.Visible = visible
	if not visible then
		return
	end
	local choix = workspace:GetAttribute("Choix") or ""
	local noms, voix = string.split(choix, ","), string.split(workspace:GetAttribute("Voix") or "", ",")
	local miniatures = ReplicatedStorage:FindFirstChild("Miniatures")
	for i, v in vignettes do
		local c = Config.Vignettes[noms[i]]
		if c then
			if choix ~= choixVu and miniatures then
				local ancien = v.vue:FindFirstChildOfClass("Model")
				if ancien then
					ancien:Destroy()
				end
				local source = miniatures:FindFirstChild(noms[i])
				if source then
					source:Clone().Parent = v.vue
				end
				v.degrade.Color = ColorSequence.new(c[1], c[2])
				v.nom.Text = T(noms[i])
			end
			v.compte.Text = voix[i] or "0"
			local choisi = monVote == i
			v.trait.Color, v.trait.Thickness = if choisi then Style.Or else Style.Ivoire, if choisi then 6 else 3
			v.pastille.BackgroundColor3 = if choisi then Style.Or else Style.Ivoire
			local a = 0.6 + math.sin(t * 0.5) * 0.5
			v.cam.CFrame = CFrame.lookAt(Vector3.new(math.sin(a) * 62, 36, math.cos(a) * 62), Vector3.new(0, 3, 0))
		end
	end
	if miniatures then
		choixVu = choix
	end
end

------------------------------------------------ écran de fin : les coureurs arrivés, le podium de ceux qui attrapent, les gains
local bilan = creer("Frame", { Name = "Bilan", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.57), Size = UDim2.fromOffset(600, 284), BackgroundColor3 = ENCRE, BorderSizePixel = 0, Visible = false, ZIndex = 4 }, gui)
Style.arrondir(bilan, 22)
Style.contour(bilan, Style.Or, 4, 0)
Style.degrade(bilan, Color3.new(1, 1, 1), Color3.fromRGB(170, 160, 220))
local tailleBilan = creer("UIScale", {}, bilan)
local tete = creer("Frame", { Name = "Tete", Size = UDim2.new(1, 0, 0, 56), BackgroundColor3 = CIEL, BorderSizePixel = 0 }, bilan)
Style.arrondir(tete, 22)
Style.relief(tete)
Style.ampoules(bilan, 600, 7)
local titre = texte(tete, { Name = "Titre", Position = UDim2.fromOffset(0, 3), Size = UDim2.new(1, 0, 1, -6), TextSize = 29, Font = Style.Titre })
Style.lisere(titre, 3)
local function colonne(x, cle)
	texte(bilan, { Position = UDim2.fromOffset(x, 64), Size = UDim2.fromOffset(276, 20), TextSize = 13, TextColor3 = Style.Gris, Text = T(cle), TextXAlignment = Enum.TextXAlignment.Left })
	return creer("Frame", { Name = cle, Position = UDim2.fromOffset(x, 86), Size = UDim2.fromOffset(276, 134), BackgroundTransparency = 1 }, bilan)
end
local passes, meilleurs = colonne(18, "OntPasse"), colonne(306, "Meilleurs")
-- Portrait rond : la photo Roblox du joueur, ou son initiale pour un robot
local FONDS = { Color3.fromRGB(240, 90, 150), Color3.fromRGB(70, 140, 255), Color3.fromRGB(150, 100, 245), Color3.fromRGB(250, 160, 50), Color3.fromRGB(50, 190, 150) }
local function portrait(parent, nom, x, t)
	local f = creer("Frame", { Name = "Portrait", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, x, 0.5, 0), Size = UDim2.fromOffset(t, t), BackgroundColor3 = FONDS[(#nom + string.byte(nom)) % #FONDS + 1], BorderSizePixel = 0 }, parent)
	Style.arrondir(f, "rond")
	Style.contour(f, Style.Ivoire, 2, 0)
	texte(f, { Size = UDim2.fromScale(1, 1), TextSize = t * 0.6, Font = Style.Titre, Text = string.upper(string.sub(nom, 1, 1)) })
	local j = Players:FindFirstChild(nom)
	if j then
		local photo = creer("ImageLabel", { Name = "Photo", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "rbxthumb://type=AvatarHeadShot&id=" .. j.UserId .. "&w=150&h=150", ZIndex = 2 }, f)
		Style.arrondir(photo, "rond")
	end
end
local function ligne(parent, nom, x, y, l, h)
	local f = creer("Frame", { Name = nom, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(l, h), BackgroundColor3 = Color3.fromRGB(64, 54, 130), BorderSizePixel = 0 }, parent)
	Style.arrondir(f, "rond")
	if nom == moi.Name then
		Style.contour(f, Style.Or, 2, 0)
	end
	return f
end
local MEDAILLES = { Style.Or, Color3.fromRGB(206, 214, 236), Color3.fromRGB(226, 146, 90) }
local gains = creer("Frame", { Name = "Gains", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(240, 46), BackgroundColor3 = Color3.fromRGB(40, 190, 100), BorderSizePixel = 0 }, bilan)
Style.arrondir(gains, 14)
Style.relief(gains)
Style.contour(gains, Style.Ivoire, 2.5, 0)
Style.piece(gains, 32, UDim2.new(0, 32, 0.5, -2))
local motGains = texte(gains, { Name = "Mot", Position = UDim2.fromOffset(44, 0), Size = UDim2.new(1, -52, 1, -4), TextSize = 25, Font = Style.Titre })
Style.lisere(motGains, 2.5)
function Interface.bilan(b, gagnes, ecran)
	local victoire = #b.survivants > 0
	tete.BackgroundColor3 = if victoire then CIEL else ORANGE
	titre.Text = T(if victoire then "GagneCoureurs" else "GagneChasseurs")
	passes:ClearAllChildren()
	meilleurs:ClearAllChildren()
	for i = 1, math.min(#b.survivants, 6) do
		local n = b.survivants[i]
		local f = ligne(passes, n, (i - 1) % 2 * 139, math.floor((i - 1) / 2) * 45, 133, 38)
		if i == 6 and #b.survivants > 6 then
			texte(f, { Name = "Nom", Size = UDim2.fromScale(1, 1), TextSize = 17, Font = Style.Titre, Text = "+ " .. #b.survivants - 5 })
		else
			portrait(f, n, 4, 30)
			texte(f, { Name = "Nom", Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -48, 1, 0), TextSize = 15, Font = Style.Titre, Text = n, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
		end
	end
	for i, p in b.prises do
		local f = ligne(meilleurs, p.nom, 0, (i - 1) * 45, 276, 38)
		local m = creer("Frame", { Name = "Rang", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = MEDAILLES[i], BorderSizePixel = 0 }, f)
		Style.arrondir(m, "rond")
		texte(m, { Size = UDim2.fromScale(1, 1), TextSize = 19, Font = Style.Titre, Text = tostring(i), TextColor3 = ENCRE })
		portrait(f, p.nom, 42, 30)
		texte(f, { Name = "Nom", Position = UDim2.fromOffset(82, 0), Size = UDim2.new(1, -140, 1, 0), TextSize = 17, Font = Style.Titre, Text = p.nom, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
		texte(f, { Name = "Prises", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.new(0, 50, 1, 0), TextSize = 21, Font = Style.Titre, TextColor3 = Style.Or, Text = "×" .. p.n, TextXAlignment = Enum.TextXAlignment.Right })
	end
	for _, c in { { passes, #b.survivants }, { meilleurs, #b.prises } } do
		if c[2] == 0 then
			texte(c[1], { Name = "Vide", Size = UDim2.new(1, 0, 0, 60), TextSize = 18, TextColor3 = Style.Gris, Text = T("Personne") })
		end
	end
	bilan.Visible = true
	tailleBilan.Scale = 0.4
	animer(tailleBilan, 0.35, { Scale = math.clamp((ecran.Y - 96) / 296, 0.7, 1.3) }, Enum.EasingStyle.Back)
	task.spawn(function() -- les pièces défilent
		for k = 1, 12 do
			motGains.Text = T("TuGagnes", math.floor(gagnes * k / 12))
			task.wait(0.06)
		end
	end)
end
------------------------------------------------ héros ou poulet : deux grands boutons avec un petit personnage 3D
local question = creer("Frame", { Name = "Question", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.59), Size = UDim2.fromOffset(500, 246), BackgroundTransparency = 1, Visible = false, ZIndex = 6 }, gui)
local tailleQuestion = creer("UIScale", {}, question)
Style.lisere(texte(question, { Name = "Titre", Size = UDim2.new(1, 0, 0, 36), TextSize = 32, Font = Style.Titre, TextColor3 = Style.Or, Text = T("ATonTour"), ZIndex = 6 }), 3.5)
local rgb = Color3.fromRGB
local function figurine(vue, choix)
	local m = Instance.new("Model")
	local function p(sx, sy, sz, x, y, z, c, rond, ax, az)
		creer("Part", { Anchored = true, Shape = if rond then Enum.PartType.Ball else Enum.PartType.Block, Size = Vector3.new(sx, sy, sz), CFrame = CFrame.new(x, y, z) * CFrame.Angles(ax or 0, 0, az or 0), Color = c, Material = Enum.Material.SmoothPlastic }, m)
	end
	if choix == "Heros" then
		local bleu, peau, rouge, orr = rgb(40, 110, 230), rgb(255, 206, 160), rgb(222, 36, 48), rgb(255, 206, 70)
		p(2, 2, 1, 0, 3, 0, bleu)
		p(0.9, 2, 0.95, -0.52, 1, 0, rgb(24, 60, 150)) p(0.9, 2, 0.95, 0.52, 1, 0, rgb(24, 60, 150))
		p(1, 0.6, 1.05, -0.52, 0.3, 0, rouge) p(1, 0.6, 1.05, 0.52, 0.3, 0, rouge)
		p(0.9, 2, 0.9, 1.5, 4.6, 0, bleu, false, 0, -0.25) p(0.9, 0.7, 0.9, 1.78, 5.7, 0, rouge, false, 0, -0.25)
		p(0.9, 1.9, 0.9, -1.55, 3, -0.1, bleu, false, 0, -0.35) p(1.3, 1.3, 1.3, 0, 4.7, 0, peau)
		p(1.4, 0.4, 1.4, 0, 5.4, 0, rgb(90, 50, 30)) p(1.36, 0.36, 0.2, 0, 4.85, -0.62, rouge)
		p(0.2, 0.2, 0.1, -0.3, 4.86, -0.73, rgb(255, 255, 255)) p(0.2, 0.2, 0.1, 0.3, 4.86, -0.73, rgb(255, 255, 255))
		p(0.8, 0.8, 0.1, 0, 3.3, -0.52, orr, false, 0, 0.785) p(2.04, 0.3, 1.04, 0, 2.1, 0, orr)
		p(2.5, 3.6, 0.15, -0.25, 2.5, 1.1, rouge, false, -0.3, -0.1)
	else
		local blanc, rouge, jaune = rgb(255, 255, 255), rgb(230, 40, 44), rgb(255, 160, 30)
		p(3.4, 3.4, 3.4, 0, 2.5, 0.2, blanc, true) p(2.1, 2.1, 2.1, 0, 4.5, -0.8, blanc, true)
		p(1.5, 1.5, 1.5, -1.5, 2.6, 0.3, rgb(236, 238, 244), true) p(1.5, 1.5, 1.5, 1.5, 2.6, 0.3, rgb(236, 238, 244), true)
		for k = -1, 1 do
			p(0.7, 0.7, 0.7, 0, 5.6 - math.abs(k) * 0.15, -0.8 + k * 0.5, rouge, true)
			p(0.5, 2, 0.7, k * 0.5, 3.6, 1.9, blanc, false, 0.6, -k * 0.35)
		end
		p(0.6, 0.4, 0.8, 0, 4.4, -2, jaune) p(0.4, 0.7, 0.4, 0, 3.8, -1.75, rouge, true)
		for _, c in { -1, 1 } do
			p(0.34, 0.42, 0.2, c * 0.45, 4.8, -1.72, rgb(20, 24, 34), true)
			p(0.25, 1.2, 0.25, c * 0.7, 0.6, 0.1, jaune) p(0.8, 0.2, 1.1, c * 0.7, 0.1, -0.2, jaune)
		end
	end
	m.Parent = vue
end
for i, choix in { "Heros", "Poulet" } do
	local b = creer("TextButton", { Name = choix, Position = UDim2.fromOffset((i - 1) * 256, 46), Size = UDim2.fromOffset(244, 200), Text = "", AutoButtonColor = false, Modal = true, BackgroundColor3 = if i == 1 then Style.Sang else Style.Ciel, BorderSizePixel = 0, ZIndex = 6 }, question)
	Style.arrondir(b, 18)
	Style.degrade(b, Color3.new(1, 1, 1), Color3.fromRGB(150, 130, 190))
	Style.contour(b, Style.Or, 4, 0)
	Style.ampoules(b, 244, 8)
	local vue = creer("ViewportFrame", { Name = "Vue", Position = UDim2.fromOffset(6, 8), Size = UDim2.new(1, -12, 0, 102), BackgroundTransparency = 1, Ambient = Color3.fromRGB(180, 180, 185), LightColor = Color3.fromRGB(255, 250, 235), LightDirection = Vector3.new(-0.5, -1, 0.8), ZIndex = 7 }, b)
	vue.CurrentCamera = creer("Camera", { FieldOfView = 30, CFrame = CFrame.lookAt(Vector3.new(-3.4, 4.8, -12), Vector3.new(0, 3.1, 0)) }, vue)
	figurine(vue, choix)
	Style.lisere(texte(b, { Name = "Nom", Position = UDim2.fromOffset(0, 108), Size = UDim2.new(1, 0, 0, 36), TextSize = 32, Font = Style.Titre, Text = T(choix), ZIndex = 8 }), 3)
	texte(b, { Name = "Aide", Position = UDim2.fromOffset(8, 146), Size = UDim2.new(1, -16, 0, 46), TextSize = 15, Text = T("Aide" .. choix), TextWrapped = true, ZIndex = 8 })
	b.Activated:Connect(function()
		clic()
		question.Visible = false
		ReplicatedStorage.Decision:FireServer(choix)
	end)
end
local aRepondre = false
function Interface.question(visible, ecran)
	if visible ~= aRepondre then
		aRepondre = visible
		question.Visible = visible
		tailleQuestion.Scale = 0.4
		if visible then
			animer(tailleQuestion, 0.35, { Scale = math.clamp((ecran.Y - 90) / 290, 0.8, 1.3) }, Enum.EasingStyle.Back)
		end
	end
end
function Interface.fermerBilan()
	bilan.Visible = false
end
return Interface
