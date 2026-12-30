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
local gui = creer("ScreenGui", { Name = "Traversee", ResetOnSpawn = false, IgnoreGuiInset = true }, moi:WaitForChild("PlayerGui"))
Interface.gui = gui

------------------------------------------------ barre de score
local barre = creer("Frame", { Name = "Barre", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(380, 62), BackgroundTransparency = 1 }, gui)
local function capsule(nom, x, couleur, mot)
	local f = creer("Frame", { Name = nom, Position = UDim2.fromOffset(x, 8), Size = UDim2.fromOffset(122, 46), BackgroundColor3 = couleur, BorderSizePixel = 0 }, barre)
	Style.arrondir(f, 12)
	Style.contour(f, Style.Ivoire, 2.5, 0)
	local n = texte(f, { Name = "Nombre", Position = UDim2.fromOffset(0, 1), Size = UDim2.new(1, 0, 0, 28), TextSize = 25, Font = Style.Titre })
	texte(f, { Name = "Mot", Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 13), TextSize = 11, Text = T(mot) })
	return f, n
end
local capCoureurs, nbCoureurs = capsule("CapsuleCoureurs", 0, CIEL, "MotCoureurs")
local capChasseurs, nbChasseurs = capsule("CapsuleChasseurs", 258, ORANGE, "MotChasseurs")
local centre = creer("Frame", { Name = "Centre", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(128, 62), BackgroundColor3 = ENCRE, BorderSizePixel = 0, ZIndex = 2 }, barre)
Style.arrondir(centre, 14)
Style.contour(centre, Style.Ivoire, 2.5, 0)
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

------------------------------------------------ écran de fin
local bilan = creer("Frame", { Name = "Bilan", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(460, 252), BackgroundColor3 = ENCRE, BackgroundTransparency = 0.06, BorderSizePixel = 0, Visible = false, ZIndex = 4 }, gui)
Style.arrondir(bilan, 18)
Style.contour(bilan, Style.Ivoire, 3, 0)
local tailleBilan = creer("UIScale", {}, bilan)
local tete = creer("Frame", { Name = "Tete", Size = UDim2.new(1, 0, 0, 56), BackgroundColor3 = CIEL, BorderSizePixel = 0, ZIndex = 5 }, bilan)
Style.arrondir(tete, 18)
local titre = texte(tete, { Name = "Titre", Size = UDim2.fromScale(1, 1), TextSize = 28, Font = Style.Titre, ZIndex = 6 })
Style.lisere(titre, 2.5)
local function colonne(x, cle)
	texte(bilan, { Position = UDim2.fromOffset(x, 66), Size = UDim2.fromOffset(200, 20), TextSize = 13, TextColor3 = Style.Gris, Text = T(cle), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 })
	return texte(bilan, { Name = cle, Position = UDim2.fromOffset(x, 88), Size = UDim2.fromOffset(200, 104), TextSize = 19, Font = Style.Titre, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 5 })
end
local passes, meilleurs = colonne(24, "OntPasse"), colonne(244, "Meilleurs")
local gains = creer("Frame", { Name = "Gains", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(260, 40), BackgroundColor3 = Style.Or, BorderSizePixel = 0, ZIndex = 5 }, bilan)
Style.arrondir(gains, "rond")
local motGains = texte(gains, { Name = "Mot", Size = UDim2.fromScale(1, 1), TextSize = 21, Font = Style.Titre, TextColor3 = ENCRE, ZIndex = 6 })
function Interface.bilan(b, gagnes, ecran)
	local victoire = #b.survivants > 0
	tete.BackgroundColor3 = if victoire then CIEL else ORANGE
	titre.Text = T(if victoire then "GagneCoureurs" else "GagneChasseurs")
	local liste = {}
	for i = 1, math.min(#b.survivants, 4) do
		liste[i] = b.survivants[i]
	end
	if #b.survivants > 4 then
		table.insert(liste, "+ " .. #b.survivants - 4)
	end
	passes.Text = if victoire then table.concat(liste, "\n") else "—"
	local prises = {}
	for i, p in b.prises do
		prises[i] = i .. ".  " .. p.nom .. "  ×" .. p.n
	end
	meilleurs.Text = if #prises > 0 then table.concat(prises, "\n") else "—"
	motGains.Text = T("TuGagnes", gagnes)
	bilan.Visible = true
	tailleBilan.Scale = 0.4
	animer(tailleBilan, 0.35, { Scale = math.clamp((ecran.Y - 110) / 260, 0.8, 1.3) }, Enum.EasingStyle.Back)
end
function Interface.fermerBilan()
	bilan.Visible = false
end
return Interface
