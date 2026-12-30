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

------------------------------------------------ fin de manche : bandes de cinéma, un nom, les pièces gagnées ; le reste se passe à l'image
local fin = creer("Frame", { Name = "Final", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 4 }, gui)
local bandes = {}
for i = 0, 1 do
	bandes[i] = creer("Frame", { Name = "Bande", AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, fin)
end
local ombreFin = creer("Frame", { Name = "Ombre", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.5), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, fin)
creer("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0.25) }, ombreFin)
local bloc = creer("Frame", { Name = "Titre", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 60, 0.9, -14), Size = UDim2.new(1, -120, 0, 104), BackgroundTransparency = 1, ZIndex = 3 }, fin)
local camp = texte(bloc, { Name = "Camp", Size = UDim2.new(1, 0, 0, 18), TextSize = 13, FontFace = Style.Gras, TextXAlignment = GAUCHE })
local vainqueur = texte(bloc, { Name = "Nom", Position = UDim2.fromOffset(0, 16), Size = UDim2.new(0.72, 0, 0, 62), TextSize = 58, FontFace = Style.Titre, TextXAlignment = GAUCHE, TextTruncate = Enum.TextTruncate.AtEnd })
local exploit = texte(bloc, { Name = "Exploit", Position = UDim2.fromOffset(0, 80), Size = UDim2.new(0.72, 0, 0, 20), TextSize = 15, TextColor3 = rgb(206, 211, 221), TextXAlignment = GAUCHE, TextTruncate = Enum.TextTruncate.AtEnd })
local motGains = texte(bloc, { Name = "Gains", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 62), Size = UDim2.new(0.28, 0, 0, 38), TextSize = 32, FontFace = Style.Titre, TextColor3 = Style.Or, TextXAlignment = Enum.TextXAlignment.Right })
function Interface.final(b, gagnes)
	local coureurs = #b.survivants > 0
	camp.Text, camp.TextColor3 = T(if coureurs then "VictoireCoureurs" else "VictoireChasseurs"), if coureurs then CIEL else ROUGE
	if coureurs then
		local seul = #b.survivants == 1
		vainqueur.Text = if seul then b.survivants[1] else T("OntSurvecu", #b.survivants)
		local noms = table.concat(b.survivants, "   ", 1, math.min(4, #b.survivants))
		exploit.Text = if seul then T("SeulSurvivant") else noms .. (if #b.survivants > 4 then "   +" .. #b.survivants - 4 else "")
	else
		local p = b.prises[1]
		vainqueur.Text = if p then p.nom else ""
		exploit.Text = if p then T("MeilleurAttrapeur", p.n) else ""
	end
	motGains.Text = if gagnes > 0 then T("TuGagnes", 0) else ""
	fin.Visible = true
	for i = 0, 1 do
		bandes[i].Size = UDim2.fromScale(1, 0)
		animer(bandes[i], 0.6, { Size = UDim2.fromScale(1, 0.1) })
	end
	bloc.Position = UDim2.new(0, 30, 0.9, -14)
	animer(bloc, 0.8, { Position = UDim2.new(0, 60, 0.9, -14) })
	if gagnes > 0 then
		task.spawn(function() -- les pièces défilent
			for k = 1, 12 do
				motGains.Text = T("TuGagnes", math.floor(gagnes * k / 12))
				task.wait(0.06)
			end
		end)
	end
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
function Interface.fermerFinal()
	fin.Visible = false
end
-- Pendant la scène de fin, le bandeau de score s'efface
function Interface.scoreVisible(oui)
	barre.Visible, etape.Visible = oui, oui
end
return Interface
