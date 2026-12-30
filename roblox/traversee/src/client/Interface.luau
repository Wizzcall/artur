-- Barre de score, annonces, décompte, vote avec maquettes 3D et écran de fin.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Textes = require(Shared:WaitForChild("Textes"))
local Style = require(script.Parent:WaitForChild("Style"))
local Mannequin = require(script.Parent:WaitForChild("Mannequin"))
local moi = Players.LocalPlayer
Textes.Langue = Textes.depuisLocale(moi.LocaleId)
local T, creer, texte = Textes.lire, Style.creer, Style.texte
local CIEL, ROUGE, ENCRE = Style.Ciel, Style.Sang, Style.Encre
local rgb = Color3.fromRGB
local GAUCHE = Enum.TextXAlignment.Left
local Interface = {}
local clic = function() end
function Interface.auClic(f)
	clic = f
end

local function animer(o, duree, props, style)
	TweenService:Create(o, TweenInfo.new(duree, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props):Play()
end
Interface.animer = animer
local gui = creer("ScreenGui", { Name = "Traversee", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, moi:WaitForChild("PlayerGui"))
Interface.gui = gui

------------------------------------------------ barre de score : un seul bandeau de verre
local barre = creer("Frame", { Name = "Barre", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(348, 62), BackgroundColor3 = Style.Fond, BackgroundTransparency = 0.25, BorderSizePixel = 0 }, gui)
Style.arrondir(barre, 4)
Style.contour(barre)
local function camp(nom, droite, couleur, mot)
	local f = creer("Frame", { Name = nom, AnchorPoint = Vector2.new(if droite then 1 else 0, 0), Position = UDim2.fromScale(if droite then 1 else 0, 0), Size = UDim2.fromOffset(116, 42), BackgroundTransparency = 1 }, barre)
	local cote = if droite then Enum.TextXAlignment.Right else GAUCHE
	local n = texte(f, { Name = "Nombre", Position = UDim2.fromOffset(12, 3), Size = UDim2.new(1, -24, 0, 24), TextSize = 25, FontFace = Style.Titre, TextColor3 = couleur, TextXAlignment = cote })
	texte(f, { Name = "Mot", Position = UDim2.fromOffset(12, 27), Size = UDim2.new(1, -24, 0, 12), TextSize = 9, FontFace = Style.Gras, TextColor3 = Style.Gris, Text = T(mot), TextXAlignment = cote })
	return f, n
end
local capCoureurs, nbCoureurs = camp("CapsuleCoureurs", false, CIEL, "MotCoureurs")
local capChasseurs, nbChasseurs = camp("CapsuleChasseurs", true, ROUGE, "MotChasseurs")
local chrono = texte(barre, { Name = "Chrono", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 1), Size = UDim2.fromOffset(116, 38), TextSize = 37, FontFace = Style.Titre })
local etape = texte(gui, { Name = "Etape", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 47), Size = UDim2.fromOffset(330, 14), TextSize = 11, FontFace = Style.Gras, TextColor3 = Style.Gris, ZIndex = 2 })
local points = {}
for i = 1, Config.Traversees do -- un segment par traversée, au bord du bandeau
	local l = 348 / Config.Traversees
	points[i] = Style.bloc(barre, "Point" .. i, (i - 1) * l + 1, 60, l - 2, 2, Style.Ivoire, 0.85)
end
function Interface.score(n, phase, reste, coureurs, chasseurs, mot)
	local s = math.ceil(reste)
	chrono.Text = string.format("%d:%02d", math.floor(s / 60), s % 60)
	chrono.TextColor3 = if phase == "Course" and reste < 10 then Style.Corail else Style.Ivoire
	capCoureurs.Visible, capChasseurs.Visible = n > 0, n > 0
	nbCoureurs.Text, nbChasseurs.Text = tostring(coureurs), tostring(chasseurs)
	for i, p in points do
		p.BackgroundColor3 = if i <= n then Style.Or else Style.Ivoire
		p.BackgroundTransparency = if i <= n then 0 else 0.85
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
local bandeau = creer("Frame", { Name = "Bandeau", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.new(1, 0, 0, 88), BackgroundColor3 = Style.Fond, BackgroundTransparency = 1, BorderSizePixel = 0 }, gui)
creer("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.32, 0), NumberSequenceKeypoint.new(0.68, 0), NumberSequenceKeypoint.new(1, 1) }) }, bandeau)
local grand = texte(gui, { Name = "Grand", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.4, -12), Size = UDim2.new(0.92, 0, 0, 52), FontFace = Style.Titre, TextTransparency = 1, TextScaled = true })
creer("UITextSizeConstraint", { MaxTextSize = 50 }, grand)
local echelle = creer("UIScale", {}, grand)
local sous = texte(gui, { Name = "Sous", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.4, 26), Size = UDim2.new(0.86, 0, 0, 30), TextSize = 14, TextWrapped = true, TextColor3 = rgb(206, 211, 221), TextTransparency = 1 })
local fil = 0
function Interface.annoncer(titre, detail, couleur, duree)
	fil += 1
	local n = fil
	grand.Text, sous.Text, grand.TextColor3 = titre, detail or "", couleur or Style.Ivoire
	grand.TextTransparency, sous.TextTransparency = 0, 0
	bandeau.BackgroundTransparency = 0.18
	echelle.Scale = 1.06
	animer(echelle, 0.35, { Scale = 1 })
	task.delay(duree or 2.4, function()
		if n == fil then
			animer(grand, 0.35, { TextTransparency = 1 })
			animer(sous, 0.35, { TextTransparency = 1 })
			animer(bandeau, 0.35, { BackgroundTransparency = 1 })
		end
	end)
end
-- 3, 2, 1
local chiffre = texte(gui, { Name = "Chiffre", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.7), Size = UDim2.fromOffset(200, 130), TextSize = 120, FontFace = Style.Titre, TextTransparency = 1 })
local ombre = creer("UIStroke", { Color = ENCRE, Thickness = 1.5, Transparency = 1 }, chiffre)
local zoom = creer("UIScale", {}, chiffre)
function Interface.decompte(n)
	chiffre.Text, chiffre.TextTransparency, ombre.Transparency, zoom.Scale = tostring(n), 0, 0.5, 1.25
	animer(zoom, 0.35, { Scale = 1 })
	task.delay(0.55, function()
		animer(chiffre, 0.3, { TextTransparency = 1 })
		animer(ombre, 0.3, { Transparency = 1 })
	end)
end

------------------------------------------------ vote : chaque carte montre une maquette 3D du lieu
local bulletin = Style.fenetre(gui, { Name = "Vote", Position = UDim2.new(0.5, 80, 0.58, 0), Size = UDim2.fromOffset(592, 206), BackgroundTransparency = 0.12, Visible = false })
local tailleVote = creer("UIScale", {}, bulletin)
texte(bulletin, { Name = "Titre", Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -32, 0, 26), TextSize = 21, FontFace = Style.Titre, Text = T("Vote"), TextXAlignment = GAUCHE })
local vignettes, monVote, choixVu = {}, nil, nil
for i = 1, 3 do
	local b = creer("TextButton", { Name = "Carte" .. i, Position = UDim2.fromOffset(16 + (i - 1) * 190, 42), Size = UDim2.fromOffset(180, 148), Text = "", AutoButtonColor = false, BackgroundColor3 = Style.Ivoire, BorderSizePixel = 0 }, bulletin)
	Style.arrondir(b, 4)
	local trait = Style.contour(b)
	local degrade = creer("UIGradient", { Rotation = 90 }, b)
	local vue = creer("ViewportFrame", { Name = "Vue", Size = UDim2.new(1, 0, 0, 112), BackgroundTransparency = 1, Ambient = rgb(170, 175, 185), LightColor = rgb(255, 250, 235), LightDirection = Vector3.new(-0.6, -1, -0.4) }, b)
	local cam = creer("Camera", { FieldOfView = 40 }, vue)
	vue.CurrentCamera = cam
	local bas = creer("Frame", { Name = "Bas", Position = UDim2.fromOffset(0, 112), Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = Style.Carte, BorderSizePixel = 0 }, b)
	Style.arrondir(bas, 4)
	local nom = texte(bas, { Name = "Nom", Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -48, 1, 0), TextSize = 17, FontFace = Style.Titre, TextXAlignment = GAUCHE, TextWrapped = true })
	local compte = texte(bas, { Name = "Voix", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 28, 1, 0), TextSize = 20, FontFace = Style.Titre, TextColor3 = Style.Gris, TextXAlignment = Enum.TextXAlignment.Right })
	b.Activated:Connect(function()
		monVote = i
		clic()
		ReplicatedStorage.Vote:FireServer(i)
	end)
	vignettes[i] = { trait = trait, degrade = degrade, vue = vue, cam = cam, nom = nom, compte = compte }
end
function Interface.vote(visible, ecran, t)
	if visible and not bulletin.Visible then
		local e = math.clamp(math.min((ecran.Y - 60) / 340, (ecran.X - 190) / 592), 0.6, 1.25) -- à droite du menu
		tailleVote.Scale = e * 0.95
		animer(tailleVote, 0.3, { Scale = e })
	elseif not visible then
		monVote = nil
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
			v.trait.Color, v.trait.Thickness, v.trait.Transparency = if choisi then Style.Or else Style.Ivoire, if choisi then 2 else 1, if choisi then 0 else 0.86
			v.compte.TextColor3 = if choisi then Style.Or else Style.Gris
			local a = 0.6 + math.sin(t * 0.5) * 0.5
			v.cam.CFrame = CFrame.lookAt(Vector3.new(math.sin(a) * 62, 36, math.cos(a) * 62), Vector3.new(0, 3, 0))
		end
	end
	if miniatures then
		choixVu = choix
	end
end

------------------------------------------------ écran de fin : les coureurs arrivés, le podium de ceux qui attrapent, les gains
local bilan = Style.fenetre(gui, { Name = "Bilan", Position = UDim2.fromScale(0.5, 0.57), Size = UDim2.fromOffset(600, 268), Visible = false, ZIndex = 4 })
local tailleBilan = creer("UIScale", {}, bilan)
local tete = creer("Frame", { Name = "Tete", Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1 }, bilan)
local filet = Style.bloc(tete, "Filet", 20, 16, 3, 28, CIEL)
local titre = texte(tete, { Name = "Titre", Position = UDim2.fromOffset(34, 10), Size = UDim2.new(1, -230, 0, 40), TextSize = 29, FontFace = Style.Titre, TextXAlignment = GAUCHE })
local gains = creer("Frame", { Name = "Gains", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 10), Size = UDim2.fromOffset(170, 40), BackgroundTransparency = 1, ZIndex = 2 }, bilan)
local motGains = texte(gains, { Name = "Mot", Size = UDim2.fromScale(1, 1), TextSize = 24, FontFace = Style.Titre, TextColor3 = Style.Or, TextXAlignment = Enum.TextXAlignment.Right })
Style.bloc(bilan, "Ligne", 20, 58, 560, 1, Style.Ivoire, 0.88)
local function colonne(x, cle)
	texte(bilan, { Position = UDim2.fromOffset(x, 70), Size = UDim2.fromOffset(272, 16), TextSize = 10, FontFace = Style.Gras, TextColor3 = Style.Gris, Text = T(cle), TextXAlignment = GAUCHE })
	return creer("Frame", { Name = cle, Position = UDim2.fromOffset(x, 94), Size = UDim2.fromOffset(272, 154), BackgroundTransparency = 1 }, bilan)
end
local passes, meilleurs = colonne(20, "OntPasse"), colonne(308, "Meilleurs")
-- Portrait carré : la photo Roblox du joueur, ou son initiale pour un robot
local function portrait(parent, nom, x, t)
	local f = creer("Frame", { Name = "Portrait", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, x, 0.5, 0), Size = UDim2.fromOffset(t, t), BackgroundColor3 = rgb(52, 59, 74), BorderSizePixel = 0 }, parent)
	Style.arrondir(f, 3)
	texte(f, { Size = UDim2.fromScale(1, 1), TextSize = t * 0.62, FontFace = Style.Titre, TextColor3 = rgb(190, 197, 210), Text = string.upper(string.sub(nom, 1, 1)) })
	local j = Players:FindFirstChild(nom)
	if j then
		local photo = creer("ImageLabel", { Name = "Photo", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "rbxthumb://type=AvatarHeadShot&id=" .. j.UserId .. "&w=150&h=150", ZIndex = 2 }, f)
		Style.arrondir(photo, 3)
	end
end
local function ligne(parent, nom, x, y, l, h)
	local f = Style.bloc(parent, nom, x, y, l, h, Style.Carte)
	Style.arrondir(f, 4)
	if nom == moi.Name then
		Style.contour(f, Style.Or, 1, 0.2)
	end
	return f
end
local MEDAILLES = { Style.Or, rgb(190, 198, 212), rgb(196, 138, 98) }
function Interface.bilan(b, gagnes, ecran)
	local victoire = #b.survivants > 0
	filet.BackgroundColor3 = if victoire then CIEL else ROUGE
	titre.Text = T(if victoire then "GagneCoureurs" else "GagneChasseurs")
	passes:ClearAllChildren()
	meilleurs:ClearAllChildren()
	for i = 1, math.min(#b.survivants, 6) do
		local n = b.survivants[i]
		local f = ligne(passes, n, (i - 1) % 2 * 139, math.floor((i - 1) / 2) * 48, 133, 40)
		if i == 6 and #b.survivants > 6 then
			texte(f, { Name = "Nom", Size = UDim2.fromScale(1, 1), TextSize = 17, FontFace = Style.Titre, Text = "+ " .. #b.survivants - 5 })
		else
			portrait(f, n, 6, 28)
			texte(f, { Name = "Nom", Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -48, 1, 0), TextSize = 12, FontFace = Style.Gras, Text = n, TextXAlignment = GAUCHE, TextTruncate = Enum.TextTruncate.AtEnd })
		end
	end
	for i, p in b.prises do
		local f = ligne(meilleurs, p.nom, 0, (i - 1) * 48, 272, 40)
		texte(f, { Name = "Rang", Size = UDim2.fromOffset(34, 40), TextSize = 21, FontFace = Style.Titre, Text = tostring(i), TextColor3 = MEDAILLES[i] })
		portrait(f, p.nom, 36, 28)
		texte(f, { Name = "Nom", Position = UDim2.fromOffset(74, 0), Size = UDim2.new(1, -130, 1, 0), TextSize = 13, FontFace = Style.Gras, Text = p.nom, TextXAlignment = GAUCHE, TextTruncate = Enum.TextTruncate.AtEnd })
		texte(f, { Name = "Prises", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.new(0, 50, 1, 0), TextSize = 21, FontFace = Style.Titre, Text = tostring(p.n), TextXAlignment = Enum.TextXAlignment.Right })
	end
	for _, c in { { passes, #b.survivants }, { meilleurs, #b.prises } } do
		if c[2] == 0 then
			texte(c[1], { Name = "Vide", Size = UDim2.new(1, 0, 0, 40), TextSize = 13, TextColor3 = Style.Gris, Text = T("Personne"), TextXAlignment = GAUCHE })
		end
	end
	bilan.Visible = true
	local e = math.clamp((ecran.Y - 96) / 280, 0.7, 1.3)
	tailleBilan.Scale = e * 0.95
	animer(tailleBilan, 0.35, { Scale = e })
	task.spawn(function() -- les pièces défilent
		for k = 1, 12 do
			motGains.Text = T("TuGagnes", math.floor(gagnes * k / 12))
			task.wait(0.06)
		end
	end)
end
------------------------------------------------ héros ou poulet : deux grands boutons, avec son avatar en costume
local question = Style.fenetre(gui, { Name = "Question", Position = UDim2.fromScale(0.5, 0.58), Size = UDim2.fromOffset(520, 262), BackgroundTransparency = 0.12, Visible = false, ZIndex = 6 })
local tailleQuestion = creer("UIScale", {}, question)
texte(question, { Name = "Titre", Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -32, 0, 30), TextSize = 25, FontFace = Style.Titre, Text = T("ATonTour"), ZIndex = 6, TextXAlignment = GAUCHE })
local tenues = {}
for i, choix in { "Heros", "Poulet" } do
	local couleur = if i == 1 then Style.Or else CIEL
	local b = creer("TextButton", { Name = choix, Position = UDim2.fromOffset(16 + (i - 1) * 250, 46), Size = UDim2.fromOffset(238, 200), Text = "", AutoButtonColor = true, Modal = true, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 6 }, question)
	Style.arrondir(b, 4)
	Style.degrade(b, Style.Carte:Lerp(couleur, 0.3), Style.Carte)
	Style.contour(b, couleur, 1, 0.45)
	local vue = creer("ViewportFrame", { Name = "Vue", Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 0, 114), BackgroundTransparency = 1, Ambient = rgb(180, 184, 194), LightColor = rgb(255, 250, 235), LightDirection = Vector3.new(0.5, -1, 0.8), ZIndex = 7 }, b)
	local cam = creer("Camera", { FieldOfView = 30 }, vue)
	vue.CurrentCamera = cam
	local dessins = creer("Frame", { Name = "Dessins", Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 114), BackgroundTransparency = 1, ZIndex = 7 }, b)
	for k, a in Config.Deguisements[choix] do -- en attendant l'avatar : le costume seul
		local seul = #Config.Deguisements[choix] == 1
		creer("ImageLabel", { Name = "Image" .. k, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, if k == 2 then -30 else 4), Size = if seul then UDim2.fromOffset(120, 120) elseif k == 1 then UDim2.fromOffset(112, 112) else UDim2.fromOffset(64, 64), BackgroundTransparency = 1, Image = "rbxthumb://type=Asset&id=" .. a.image .. "&w=420&h=420", ZIndex = k }, dessins)
	end
	tenues[choix] = { vue = vue, cam = cam, dessins = dessins }
	texte(b, { Name = "Nom", Position = UDim2.fromOffset(14, 118), Size = UDim2.new(1, -28, 0, 32), TextSize = 27, FontFace = Style.Titre, Text = T(choix), ZIndex = 8, TextXAlignment = GAUCHE })
	texte(b, { Name = "Aide", Position = UDim2.fromOffset(14, 150), Size = UDim2.new(1, -24, 0, 44), TextSize = 12, Text = T("Aide" .. choix), TextColor3 = rgb(190, 197, 210), TextWrapped = true, ZIndex = 8, TextXAlignment = GAUCHE, TextYAlignment = Enum.TextYAlignment.Top })
	b.Activated:Connect(function()
		clic()
		question.Visible = false
		ReplicatedStorage.Decision:FireServer(choix)
	end)
end
local aRepondre = false
function Interface.question(visible, ecran)
	if visible then
		local t = os.clock()
		local h = 0.5 + math.sin(t * 0.8) * 0.35 -- balancement de trois quarts face
		tenues.Heros.cam.CFrame = CFrame.lookAt(Vector3.new(math.sin(math.pi - h) * -10, 4.6, math.cos(math.pi - h) * 10), Vector3.new(0, 3.4, 0))
		local p = math.sin(t * 0.8) * 0.4
		tenues.Poulet.cam.CFrame = CFrame.lookAt(Vector3.new(math.sin(p) * 8, 5, -math.cos(p) * 8), Vector3.new(0, 4.2, 0))
	end
	if visible ~= aRepondre then
		aRepondre = visible
		question.Visible = visible
		for choix, v in tenues do -- son avatar, déjà en costume
			if v.avatar then
				v.avatar:Destroy()
				v.avatar = nil
			end
			if visible then
				v.avatar = Mannequin.creer(v.vue, 507766388)
				local complet = v.avatar ~= nil
				for _, a in Config.Deguisements[choix] do
					complet = complet and Mannequin.mettre(v.avatar, a.image) ~= nil
				end
				v.vue.Visible, v.dessins.Visible = complet, not complet
			end
		end
		if visible then
			local e = math.clamp((ecran.Y - 90) / 290, 0.8, 1.3)
			tailleQuestion.Scale = e * 0.95
			animer(tailleQuestion, 0.35, { Scale = e })
		end
	end
end
function Interface.fermerBilan()
	bilan.Visible = false
end
return Interface
