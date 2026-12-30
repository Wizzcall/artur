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
local CIEL, ORANGE, ENCRE = Style.Ciel, Style.Sang, Style.Encre
local rgb = Color3.fromRGB
local GAUCHE = Enum.TextXAlignment.Left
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

------------------------------------------------ barre de score
local barre = creer("Frame", { Name = "Barre", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(400, 64), BackgroundTransparency = 1 }, gui)
local function capsule(nom, x, couleur, mot, embleme)
	local f = creer("Frame", { Name = nom, Position = UDim2.fromOffset(x, 8), Size = UDim2.fromOffset(132, 48), BackgroundColor3 = couleur:Lerp(ENCRE, 0.6), BorderSizePixel = 0 }, barre)
	Style.arrondir(f, 10)
	Style.matiere(f, "Carte", couleur, 0.17)
	local droite = x > 0
	Style.objet(f, embleme, 58, UDim2.new(if droite then 1 else 0, if droite then -30 else 30, 0.5, -3), 3)
	local n = texte(f, { Name = "Nombre", Position = UDim2.fromOffset(if droite then 6 else 52, 4), Size = UDim2.new(1, -58, 0, 26), ZIndex = 5, TextSize = 24, FontFace = Style.Titre })
	Style.lisere(n, 2.4)
	texte(f, { Name = "Mot", Position = UDim2.fromOffset(if droite then 6 else 48, 30), Size = UDim2.new(1, -54, 0, 11), TextSize = 9, Text = T(mot), ZIndex = 5 })
	return f, n
end
local capCoureurs, nbCoureurs = capsule("CapsuleCoureurs", 0, rgb(48, 104, 196), "MotCoureurs", "Drapeau")
local capChasseurs, nbChasseurs = capsule("CapsuleChasseurs", 268, rgb(190, 44, 44), "MotChasseurs", "Couronne")
local centre = creer("Frame", { Name = "Centre", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(150, 66), BackgroundColor3 = ENCRE, BorderSizePixel = 0, ZIndex = 2 }, barre)
Style.arrondir(centre, 14)
Style.matiere(centre, "Panneau", nil, 0.2)
local chrono = texte(centre, { Name = "Chrono", Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 36), TextSize = 32, FontFace = Style.Titre, ZIndex = 3 })
Style.metal(chrono)
local points = {}
for i = 1, Config.Traversees do -- une pastille par traversée
	points[i] = creer("Frame", { Name = "Point" .. i, Position = UDim2.fromOffset(42 + (i - 1) * 23, 46), Size = UDim2.fromOffset(20, 6), BackgroundColor3 = Style.Ivoire, BackgroundTransparency = 0.7, BorderSizePixel = 0, ZIndex = 3 }, centre)
	Style.arrondir(points[i], "rond")
end
local etape = texte(gui, { Name = "Etape", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 80), Size = UDim2.fromOffset(420, 20), TextSize = 14, FontFace = Style.Titre })
Style.lisere(etape, 2)
-- Pendant la course : la piste vue de côté, du départ à la ligne. Moi en or, les attrapeurs en rouge, les autres en blanc.
local piste = creer("Frame", { Name = "PisteMini", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 84), Size = UDim2.fromOffset(330, 12), BackgroundColor3 = ENCRE, BackgroundTransparency = 0.25, BorderSizePixel = 0, Visible = false }, gui)
Style.arrondir(piste, "rond")
Style.contour(piste, rgb(170, 178, 196), 1.5, 0.35)
local parcouru = creer("Frame", { Name = "Parcouru", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Style.Or, BorderSizePixel = 0 }, piste)
Style.arrondir(parcouru, "rond")
Style.degrade(parcouru, rgb(150, 110, 40), Color3.new(1, 1, 1), 0)
Style.objet(piste, "Drapeau", 40, UDim2.new(1, 14, 0.5, -10), 6)
local metres = texte(piste, { Name = "Metres", Position = UDim2.fromOffset(0, 15), Size = UDim2.new(1, 0, 0, 18), TextSize = 14, FontFace = Style.Titre })
Style.lisere(metres, 2)
local jetons = {}
local function jeton(k)
	local j = jetons[k]
	if not j then
		j = creer("Frame", { Name = "Jeton", AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0 }, piste)
		Style.arrondir(j, "rond")
		Style.contour(j, ENCRE, 1.5, 0)
		jetons[k] = j
	end
	return j
end
-- `liste` : { { avance de 0 à 1, "moi" | "chasseur" | "coureur" } }, ou nil hors course
function Interface.piste(liste, reste)
	piste.Visible = liste ~= nil
	if liste then
		etape.Text = ""
	end
	if not liste then
		return
	end
	local mien
	for k, v in liste do
		local j, moiMeme = jeton(k), v[2] == "moi"
		local t = if moiMeme then 17 elseif v[2] == "chasseur" then 13 else 8
		j.Visible, j.Size, j.Position = true, UDim2.fromOffset(t, t), UDim2.fromScale(math.clamp(v[1], 0, 1), 0.5)
		j.BackgroundColor3 = if moiMeme then Style.Or elseif v[2] == "chasseur" then Style.Rouge else Style.Ivoire
		j.ZIndex = if moiMeme then 5 elseif v[2] == "chasseur" then 4 else 3
		mien = if moiMeme then v[1] else mien
	end
	for k = #liste + 1, #jetons do
		jetons[k].Visible = false
	end
	parcouru.Visible, parcouru.Size = reste ~= nil, UDim2.fromScale(math.clamp(mien or 0, 0, 1), 1)
	local surprise = workspace:GetAttribute("Evenement") or ""
	local mots = {}
	if reste then
		table.insert(mots, math.max(0, math.ceil(reste * 0.28)) .. " m")
	end
	if surprise ~= "" then
		table.insert(mots, T("Ev" .. surprise))
	end
	metres.Text = table.concat(mots, "  ·  ")
end

-- Le fil des prises, à gauche sous la bourse : qui a attrapé qui
local filPrises = creer("Frame", { Name = "Prises", Position = UDim2.new(0, 16, 0.17, 26), Size = UDim2.fromOffset(230, 80), BackgroundTransparency = 1 }, gui)
creer("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, filPrises)
local numeroPrise, lignes = 0, {}
function Interface.prise(a, b)
	numeroPrise += 1
	local moiDedans = a == moi.Name or b == moi.Name
	local f = creer("Frame", { Name = "Prise", LayoutOrder = -numeroPrise, Size = UDim2.fromOffset(220, 22), BackgroundColor3 = if moiDedans then rgb(110, 26, 30) else ENCRE, BackgroundTransparency = 0.3, BorderSizePixel = 0 }, filPrises)
	Style.arrondir(f, 6)
	creer("Frame", { Name = "Trait", Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = Style.Rouge, BorderSizePixel = 0 }, f)
	texte(f, { Name = "Mot", Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -14, 1, 0), TextSize = 12, TextXAlignment = GAUCHE, TextTruncate = Enum.TextTruncate.AtEnd, Text = T("Prise", a, b) })
	table.insert(lignes, f)
	if #lignes > 3 then
		table.remove(lignes, 1):Destroy()
	end
	task.delay(4.5, function()
		local k = table.find(lignes, f)
		if k then
			table.remove(lignes, k):Destroy()
		end
	end)
end

-- Danger : les bords de l'écran rougissent quand un attrapeur approche
local bords = {}
for cote = 0, 1 do
	local f = creer("Frame", { Name = "Danger", AnchorPoint = Vector2.new(cote, 0), Position = UDim2.fromScale(cote, 0), Size = UDim2.fromScale(0.2, 1), BackgroundColor3 = rgb(200, 16, 24), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0 }, gui)
	creer("UIGradient", { Transparency = if cote == 0 then NumberSequence.new(0, 1) else NumberSequence.new(1, 0) }, f)
	bords[cote] = f
end
function Interface.danger(force)
	for _, f in bords do
		f.BackgroundTransparency = 1 - force * 0.6
	end
end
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
	etape.Text = if piste.Visible then "" else mot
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
local grand = texte(gui, { Name = "Grand", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.4, -12), Size = UDim2.new(0.92, 0, 0, 62), FontFace = Style.Titre, TextTransparency = 1, TextScaled = true })
creer("UITextSizeConstraint", { MaxTextSize = 54 }, grand)
Style.metal(grand)
local traitGrand = Style.lisere(grand, 4)
local echelle = creer("UIScale", {}, grand)
Interface.compact = false -- en course, les annonces sont petites et en haut : elles ne cachent pas la piste
local sous = texte(gui, { Name = "Sous", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.4, 32), Size = UDim2.new(0.86, 0, 0, 30), TextSize = 19, TextWrapped = true, TextTransparency = 1 })
local traitSous = Style.lisere(sous, 2)
traitGrand.Transparency, traitSous.Transparency = 1, 1
local fil = 0
function Interface.annoncer(titre, detail, couleur, duree)
	fil += 1
	local n = fil
	local petit = Interface.compact
	local y = if petit then 0.33 else 0.4
	grand.Position, sous.Position, bandeau.Position = UDim2.new(0.5, 0, y, if petit then -8 else -12), UDim2.new(0.5, 0, y, if petit then 18 else 32), UDim2.fromScale(0.5, y)
	grand.Size, bandeau.Size, sous.TextSize = UDim2.new(if petit then 0.5 else 0.92, 0, 0, if petit then 34 else 62), UDim2.new(if petit then 0.6 else 0.9, 0, 0, if petit then 62 else 104), if petit then 15 else 19
	grand.Text, sous.Text, grand.TextColor3 = titre, detail or "", couleur or Style.Ivoire
	grand.TextTransparency, sous.TextTransparency, traitGrand.Transparency, traitSous.Transparency = 0, 0, 0, 0
	bandeau.BackgroundTransparency = 0.45
	echelle.Scale = 0.86
	animer(echelle, 0.28, { Scale = 1 }, Enum.EasingStyle.Quint)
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
local chiffre = texte(gui, { Name = "Chiffre", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.72), Size = UDim2.fromOffset(200, 130), TextSize = 110, FontFace = Style.Titre, TextColor3 = Style.Or, TextTransparency = 1 })
Style.metal(chiffre)
local traitChiffre = Style.lisere(chiffre, 6)
traitChiffre.Transparency = 1
local zoom = creer("UIScale", {}, chiffre)
function Interface.decompte(n)
	chiffre.Text, chiffre.TextTransparency, traitChiffre.Transparency, zoom.Scale = tostring(n), 0, 0, 1.35
	animer(zoom, 0.3, { Scale = 1 }, Enum.EasingStyle.Quint)
	task.delay(0.55, function()
		animer(chiffre, 0.3, { TextTransparency = 1 })
		animer(traitChiffre, 0.3, { Transparency = 1 })
	end)
end

------------------------------------------------ vote : chaque carte montre une maquette 3D du lieu
local bulletin = creer("Frame", { Name = "Vote", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 90, 0.58, 0), Size = UDim2.fromOffset(576, 210), BackgroundTransparency = 1, Visible = false }, gui)
local tailleVote = creer("UIScale", {}, bulletin)
local titreVote = texte(bulletin, { Name = "Titre", Size = UDim2.new(1, 0, 0, 32), TextSize = 27, FontFace = Style.Titre, Text = T("Vote") })
Style.metal(titreVote)
Style.lisere(titreVote, 3)
local vignettes, monVote, choixVu = {}, nil, nil
for i = 1, 3 do
	local b = creer("TextButton", { Name = "Carte" .. i, Position = UDim2.fromOffset((i - 1) * 195, 42), Size = UDim2.fromOffset(186, 166), Text = "", AutoButtonColor = false, BackgroundColor3 = Style.Ivoire, BorderSizePixel = 0 }, bulletin)
	Style.arrondir(b, 12)
	local acier, dore = Style.matiere(b, "CadreAcier", nil, 0.22, 4), Style.matiere(b, "CadreOr", nil, 0.22, 5)
	local degrade = creer("UIGradient", { Rotation = 90 }, b)
	local vue = creer("ViewportFrame", { Name = "Vue", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 0, 118), BackgroundTransparency = 1, Ambient = Color3.fromRGB(170, 175, 185), LightColor = Color3.fromRGB(255, 250, 235), LightDirection = Vector3.new(-0.6, -1, -0.4) }, b)
	local cam = creer("Camera", { FieldOfView = 40 }, vue)
	vue.CurrentCamera = cam
	local bas = creer("Frame", { Name = "Bas", Position = UDim2.fromOffset(4, 122), Size = UDim2.new(1, -8, 0, 40), BackgroundColor3 = ENCRE, BorderSizePixel = 0 }, b)
	Style.arrondir(bas, 7)
	local nom = texte(bas, { Name = "Nom", Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -58, 1, 0), TextSize = 15, FontFace = Style.Titre, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true })
	local pastille = creer("Frame", { Name = "Compte", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, -1), Size = UDim2.fromOffset(32, 26), BackgroundColor3 = Style.Ivoire, BorderSizePixel = 0 }, bas)
	Style.arrondir(pastille, 6)
	Style.degrade(pastille, Color3.new(1, 1, 1), rgb(176, 170, 160))
	local compte = texte(pastille, { Name = "Voix", Size = UDim2.fromScale(1, 1), TextSize = 18, FontFace = Style.Titre, TextColor3 = ENCRE })
	local taille = creer("UIScale", {}, b)
	b.Activated:Connect(function()
		monVote = i
		clic()
		taille.Scale = 0.92
		animer(taille, 0.25, { Scale = 1 }, Enum.EasingStyle.Quint)
		ReplicatedStorage.Vote:FireServer(i)
	end)
	vignettes[i] = { acier = acier, dore = dore, degrade = degrade, vue = vue, cam = cam, nom = nom, compte = compte, pastille = pastille }
end
function Interface.vote(visible, ecran, t)
	if visible and not bulletin.Visible then
		local e = math.clamp(math.min((ecran.Y - 60) / 340, (ecran.X - 220) / 576), 0.6, 1.25) -- à droite du menu
		tailleVote.Scale = e * 0.93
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
			v.dore.Visible, v.acier.Visible = choisi, not choisi
			v.pastille.BackgroundColor3 = if choisi then Style.Or else Style.Ivoire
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
local camp = texte(bloc, { Name = "Camp", Size = UDim2.new(1, 0, 0, 18), TextSize = 13, FontFace = Style.Titre, TextXAlignment = GAUCHE })
local vainqueur = texte(bloc, { Name = "Nom", Position = UDim2.fromOffset(0, 16), Size = UDim2.new(0.72, 0, 0, 62), TextSize = 52, FontFace = Style.Titre, TextXAlignment = GAUCHE, TextTruncate = Enum.TextTruncate.AtEnd })
Style.metal(vainqueur)
local exploit = texte(bloc, { Name = "Exploit", Position = UDim2.fromOffset(0, 80), Size = UDim2.new(0.72, 0, 0, 20), TextSize = 15, TextColor3 = rgb(206, 211, 221), TextXAlignment = GAUCHE, TextTruncate = Enum.TextTruncate.AtEnd })
local motGains = texte(bloc, { Name = "Gains", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -50, 0, 62), Size = UDim2.new(0.28, 0, 0, 38), TextSize = 28, FontFace = Style.Titre, TextColor3 = Style.Or, TextXAlignment = Enum.TextXAlignment.Right })
local pieceFinal = Style.piece(bloc, 44, UDim2.new(1, -20, 0, 81))
function Interface.final(b, gagnes)
	pieceFinal.Visible = gagnes > 0
	local coureurs = #b.survivants > 0
	camp.Text, camp.TextColor3 = T(if coureurs then "VictoireCoureurs" else "VictoireChasseurs"), if coureurs then Style.Ciel else Style.Sang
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
local question = creer("Frame", { Name = "Question", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.59), Size = UDim2.fromOffset(500, 246), BackgroundTransparency = 1, Visible = false, ZIndex = 6 }, gui)
local tailleQuestion = creer("UIScale", {}, question)
Style.lisere(texte(question, { Name = "Titre", Size = UDim2.new(1, 0, 0, 36), TextSize = 30, FontFace = Style.Titre, TextColor3 = Style.Or, Text = T("ATonTour"), ZIndex = 6 }), 3.5)
local tenues = {}
for i, choix in { "Heros", "Poulet" } do
	local b = creer("TextButton", { Name = choix, Position = UDim2.fromOffset((i - 1) * 256, 46), Size = UDim2.fromOffset(244, 200), Text = "", AutoButtonColor = false, Modal = true, BackgroundColor3 = if i == 1 then rgb(110, 22, 26) else rgb(24, 56, 116), BorderSizePixel = 0, ZIndex = 6 }, question)
	Style.arrondir(b, 12)
	Style.matiere(b, "Carte", if i == 1 then rgb(196, 40, 44) else rgb(44, 104, 206), 0.24)
	Style.matiere(b, "CadreOr", nil, 0.24, 1)
	Style.objet(b, "Socle", 150, UDim2.fromOffset(122, 92), 6)
	local vue = creer("ViewportFrame", { Name = "Vue", Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 0, 110), BackgroundTransparency = 1, Ambient = Color3.fromRGB(190, 186, 200), LightColor = Color3.fromRGB(255, 250, 235), LightDirection = Vector3.new(0.5, -1, 0.8), ZIndex = 7 }, b)
	local cam = creer("Camera", { FieldOfView = 30 }, vue)
	vue.CurrentCamera = cam
	local dessins = creer("Frame", { Name = "Dessins", Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 110), BackgroundTransparency = 1, ZIndex = 7 }, b)
	for k, a in Config.Deguisements[choix] do -- en attendant l'avatar : le costume seul
		local seul = #Config.Deguisements[choix] == 1
		creer("ImageLabel", { Name = "Image" .. k, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, if k == 2 then -30 else 4), Size = if seul then UDim2.fromOffset(136, 136) elseif k == 1 then UDim2.fromOffset(120, 120) else UDim2.fromOffset(70, 70), BackgroundTransparency = 1, Image = "rbxthumb://type=Asset&id=" .. a.image .. "&w=420&h=420", ZIndex = k }, dessins)
	end
	tenues[choix] = { vue = vue, cam = cam, dessins = dessins }
	Style.lisere(texte(b, { Name = "Nom", Position = UDim2.fromOffset(0, 121), Size = UDim2.new(1, 0, 0, 32), TextSize = 27, FontFace = Style.Titre, Text = T(choix), ZIndex = 8 }), 3)
	texte(b, { Name = "Aide", Position = UDim2.fromOffset(12, 150), Size = UDim2.new(1, -24, 0, 38), TextSize = 13, Text = T("Aide" .. choix), TextWrapped = true, ZIndex = 8 })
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
		if visible then -- la question prend la place de l'annonce en cours
			fil += 1
			grand.TextTransparency, sous.TextTransparency, traitGrand.Transparency, traitSous.Transparency, bandeau.BackgroundTransparency = 1, 1, 1, 1, 1
		end
		tailleQuestion.Scale = 0.8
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
			animer(tailleQuestion, 0.35, { Scale = math.clamp((ecran.Y - 90) / 290, 0.8, 1.3) }, Enum.EasingStyle.Quint)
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
