-- Côté joueur : menu, sous-titres, notes, coffre, mort, fins, lampe et ambiance.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Monstre = require(Shared:WaitForChild("Monstre"))
local Plan = require(Shared:WaitForChild("Plan"))
local Langue = require(Shared:WaitForChild("Langue"))
local Dossier = script.Parent
local Style = require(Dossier:WaitForChild("Style"))
local Sons = require(Dossier:WaitForChild("Sons"))
local Voix = require(Dossier:WaitForChild("Voix"))
local Traduction = require(Dossier:WaitForChild("Traduction"))
local Traque = require(Dossier:WaitForChild("Traque"))
local Screamer = require(Dossier:WaitForChild("Screamer"))
local Bave = require(Dossier:WaitForChild("Bave"))
local Filles = require(Dossier:WaitForChild("Filles"))
local Commandes = require(Dossier:WaitForChild("Commandes"))
local Notifier, Dialogue = ReplicatedStorage:WaitForChild("Notifier"), ReplicatedStorage:WaitForChild("Dialogue")
local Effet, Capture = ReplicatedStorage:WaitForChild("Effet"), ReplicatedStorage:WaitForChild("Capture")
local Action = ReplicatedStorage:WaitForChild("Action")
local moi = Players.LocalPlayer
local camera = workspace.CurrentCamera
local creer, texte, bouton = Style.creer, Style.texte, Style.bouton

local function attribut(cle, defaut)
	local v = moi:GetAttribute(cle)
	return if v == nil then defaut else v
end
local function statut()
	return attribut("Statut", "Menu")
end
local function animer(o, duree, props, style)
	TweenService:Create(o, TweenInfo.new(duree, style or Enum.EasingStyle.Quad), props):Play()
end

------------------------------------------------ calques
local gui = creer("ScreenGui", {
	Name = "Blackout",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 5,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, moi:WaitForChild("PlayerGui"))
local PLEIN = UDim2.fromScale(1, 1)
gui.ClipToDeviceSafeArea = false
-- Plein écran véritable, encoche et coins compris : voile, repères et fondus au noir.
-- Le reste (boutons, textes) demeure dans la zone sûre du téléphone.
local function ecranEntier(nom, ordre)
	return creer("ScreenGui", { Name = nom, ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = ordre, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, moi.PlayerGui)
end
local guiFond, guiNoir = ecranEntier("BlackoutFond", 4), ecranEntier("BlackoutNoir", 6)
local guiRecit = creer("ScreenGui", { Name = "BlackoutRecit", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 7, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, moi.PlayerGui)

local vignette = creer("Frame", { Name = "Vignette", Size = PLEIN, BackgroundTransparency = 1, ZIndex = 0 }, guiFond)
local bordures = {}
for _, b in {
	{ UDim2.fromScale(1, 0.34), UDim2.fromScale(0, 0), 90 }, { UDim2.fromScale(1, 0.34), UDim2.fromScale(0, 0.66), 270 },
	{ UDim2.fromScale(0.26, 1), UDim2.fromScale(0, 0), 0 }, { UDim2.fromScale(0.26, 1), UDim2.fromScale(0.74, 0), 180 },
} do
	local f = creer("Frame", { Size = b[1], Position = b[2], BackgroundColor3 = Color3.new(), BorderSizePixel = 0, BackgroundTransparency = 0.25 }, vignette)
	creer("UIGradient", { Rotation = b[3], Transparency = NumberSequence.new(0, 1) }, f)
	table.insert(bordures, f)
end

-- Rendu « pellicule » : vignettage doux et grain animé (images du Creator Store, chargées par leur miniature)
local function image(id)
	return "rbxthumb://type=Asset&id=" .. id .. "&w=420&h=420"
end
creer("ImageLabel", { Size = PLEIN, BackgroundTransparency = 1, Image = image(4576475453), ImageTransparency = 0.12 }, vignette)
local grain = creer("ImageLabel", { Size = UDim2.new(1, 420, 1, 420), BackgroundTransparency = 1, Image = image(9392437747), ImageTransparency = 0.93, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(300, 300) }, vignette)

local function calque(nom, z, ou)
	return creer("Frame", { Name = nom, BackgroundTransparency = 1, Size = PLEIN, ZIndex = z }, ou or gui)
end
local reperes = calque("Reperes", 1, guiFond)
local hud = calque("Hud", 1)
local menu = calque("Menu", 4)
local panneaux = calque("Panneaux", 6)
-- Le noir passe sous l'écran de mort et le récit, mais au-dessus du reste
local noir = creer("Frame", { Name = "Noir", Size = PLEIN, BackgroundColor3 = Color3.new(), BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 8 }, guiNoir)
local recit = calque("Recit", 9, guiRecit)

local echelles = {}
local salon = calque("Salon", 4)
for _, c in { hud, menu, salon, panneaux, recit } do
	echelles[c] = creer("UIScale", {}, c)
end
local function ajuster()
	local s = math.clamp(math.min(camera.ViewportSize.Y / 640, camera.ViewportSize.X / 1040), 0.5, 1.6)
	for c, e in echelles do
		e.Scale = s
		c.Size = UDim2.fromScale(1 / s, 1 / s)
	end
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(ajuster)
ajuster()
-- Interface Roblox réduite au minimum pendant l'histoire
task.spawn(function()
	for _, element in { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu } do
		pcall(function()
			StarterGui:SetCoreGuiEnabled(element, false)
		end)
	end
end)

------------------------------------------------ HUD
local objectif = creer("Frame", {
	Position = UDim2.new(0, 34, 0, 94),
	Size = UDim2.fromOffset(640, 62),
	BackgroundTransparency = 1,
}, hud)
creer("Frame", { Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = Style.Sang, BorderSizePixel = 0 }, objectif)
texte(objectif, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -16, 0, 18), Text = "OBJECTIF", TextSize = 13, TextColor3 = Style.Or, TextXAlignment = Enum.TextXAlignment.Left })
local objectifTexte = texte(objectif, {
	Position = UDim2.fromOffset(16, 18),
	Size = UDim2.new(1, -16, 0, 46),
	Font = Style.Titre,
	TextSize = 24,
	TextWrapped = true,
	TextStrokeTransparency = 0.6,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
})
local vies = creer("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -34, 0, 94), Size = UDim2.fromOffset(120, 26), BackgroundTransparency = 1 }, hud)
local bougies = {}
for i = 1, Config.Difficultes.Facile.Vies do
	local b = creer("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -(i - 1) * 30, 0, 0), Size = UDim2.fromOffset(20, 20), Rotation = 45, BackgroundColor3 = Style.Sang, BorderSizePixel = 0 }, vies)
	Style.contour(b, Style.Ivoire, 1.4, 0.35)
	table.insert(bougies, b)
end
local viseur = creer("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(5, 5), BackgroundColor3 = Style.Ivoire, BackgroundTransparency = 0.45, BorderSizePixel = 0 }, hud)
Style.arrondir(viseur, "rond")
Commandes.creer(hud)
Commandes.invites(gui)

-- Sous-titres et messages : visibles aussi sur fond noir
local sousTitre = creer("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -48), Size = UDim2.fromOffset(740, 116), BackgroundTransparency = 1 }, recit)
local quiParle = texte(sousTitre, { Size = UDim2.new(1, 0, 0, 24), TextSize = 17, TextStrokeTransparency = 0.5 })
local parole = texte(sousTitre, { Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 90), Font = Style.Titre, TextSize = 28, TextWrapped = true, TextStrokeTransparency = 0.3, TextYAlignment = Enum.TextYAlignment.Top })
local info = texte(recit, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.24), Size = UDim2.fromOffset(680, 36), Font = Style.Titre, TextSize = 25, TextTransparency = 1, TextStrokeTransparency = 1 })

local numeroParole, numeroInfo = 0, 0
local COULEURS = { Toi = Style.Gris, Emma = Color3.fromRGB(196, 142, 158), Maissan = Color3.fromRGB(128, 158, 206), ["La Veilleuse"] = Color3.fromRGB(214, 48, 40), Mamie = Color3.fromRGB(150, 170, 206) }
local finParole = 0
local function sousTitrer(qui, contenu, duree)
	contenu = Langue.traduire(contenu)
	finParole = os.clock() + duree
	numeroParole += 1
	local n = numeroParole
	quiParle.Text = string.upper(qui)
	quiParle.TextColor3 = COULEURS[qui] or Style.Or
	parole.Text = contenu
	parole.MaxVisibleGraphemes = 0
	local total = utf8.len(contenu) or #contenu
	local debut = os.clock()
	while n == numeroParole and os.clock() - debut < duree do
		parole.MaxVisibleGraphemes = math.floor((os.clock() - debut) / math.min(duree * 0.6, total * 0.035) * total)
		task.wait(0.03)
	end
	if n == numeroParole then
		quiParle.Text, parole.Text = "", ""
	end
end
Dialogue.OnClientEvent:Connect(function(qui, contenu, duree)
	if not Screamer.actif then -- pendant un screamer, il n'y a que lui
		Voix.dire(qui, contenu)
	end
	sousTitrer(qui, contenu, duree)
end)
-- Ses marmonnements ne coupent jamais un dialogue de l'histoire
Voix.parler = function(contenu, duree)
	local libre = os.clock() > finParole and not Screamer.actif
	if libre then
		task.spawn(sousTitrer, "La Veilleuse", contenu, duree)
	end
	return libre
end
Notifier.OnClientEvent:Connect(function(contenu)
	numeroInfo += 1
	local n = numeroInfo
	info.Text, info.TextTransparency, info.TextStrokeTransparency = contenu, 0, 0.4
	task.delay(3, function()
		if n == numeroInfo then
			animer(info, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
		end
	end)
end)

------------------------------------------------ notes
local note = creer("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(500, 500), BackgroundColor3 = Color3.fromRGB(220, 209, 180), BorderSizePixel = 0, Rotation = -1.2, Visible = false }, panneaux)
creer("UIGradient", { Rotation = 62, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(186, 168, 136)) }, note)
Style.contour(note, Color3.fromRGB(88, 70, 46), 2, 0.3)
local ENCRE = Color3.fromRGB(44, 32, 26)
local noteTitre = texte(note, { Position = UDim2.fromOffset(34, 26), Size = UDim2.new(1, -68, 0, 36), Font = Style.Titre, TextSize = 30, TextColor3 = Color3.fromRGB(120, 24, 20), TextXAlignment = Enum.TextXAlignment.Left })
local noteTexte = texte(note, { Position = UDim2.fromOffset(34, 74), Size = UDim2.new(1, -68, 1, -160), Font = Style.Machine, TextSize = 21, TextColor3 = ENCRE, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
bouton(note, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -20), Size = UDim2.fromOffset(200, 52), Text = "Refermer" }, true, function()
	note.Visible = false
end)

------------------------------------------------ coffre
local coffre = creer("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(330, 520), BackgroundColor3 = Style.Nuit, BackgroundTransparency = 0.06, BorderSizePixel = 0, Visible = false }, panneaux)
Style.arrondir(coffre, 14)
Style.contour(coffre, Style.Ivoire, 1.5, 0.5)
local ecranCode = texte(coffre, { Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 70), Font = Style.Machine, TextSize = 54, Text = "_ _ _" })
local code = ""
local function afficherCode()
	local t = {}
	for i = 1, 3 do
		t[i] = if i <= #code then code:sub(i, i) else "_"
	end
	ecranCode.Text = table.concat(t, " ")
end
for i = 1, 9 do
	bouton(coffre, {
		Position = UDim2.fromOffset(21 + ((i - 1) % 3) * 98, 100 + ((i - 1) // 3) * 98),
		Size = UDim2.fromOffset(90, 90),
		Text = tostring(i),
		TextSize = 38,
	}, false, function()
		if #code < 3 then
			code ..= tostring(i)
			Sons.jouer("Interrupteur", 0.6)
			afficherCode()
			if #code == 3 then
				Action:FireServer("Code", code)
				task.wait(0.5)
				code = ""
				afficherCode()
			end
		end
	end)
end
bouton(coffre, { Position = UDim2.fromOffset(21, 402), Size = UDim2.fromOffset(286, 62), Text = "S'éloigner" }, true, function()
	coffre.Visible = false
end)
coffre.Size = UDim2.fromOffset(330, 484)

------------------------------------------------ boutique
local boutique = creer("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(640, 560), BackgroundColor3 = Style.Nuit, BackgroundTransparency = 0.05, BorderSizePixel = 0, Visible = false }, panneaux)
Style.arrondir(boutique, 14)
Style.contour(boutique, Style.Ivoire, 1.5, 0.55)
texte(boutique, { Position = UDim2.fromOffset(28, 14), Size = UDim2.fromOffset(300, 48), Text = "Boutique", Font = Style.Titre, TextSize = 38, TextXAlignment = Enum.TextXAlignment.Left })
local solde = texte(boutique, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -94, 0, 14), Size = UDim2.fromOffset(240, 48), Font = Style.Titre, TextSize = 26, TextColor3 = Style.Or, TextXAlignment = Enum.TextXAlignment.Right })
bouton(boutique, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 14), Size = UDim2.fromOffset(54, 48), Text = "×", TextSize = 38 }, false, function()
	boutique.Visible = false
end)
local rafraichir, rang = {}, 0
local function ligne(titre, description, clic)
	local f = creer("Frame", { Position = UDim2.fromOffset(20, 76 + rang * 78), Size = UDim2.new(1, -40, 0, 70), BackgroundColor3 = Color3.fromRGB(30, 27, 30), BackgroundTransparency = 0.2, BorderSizePixel = 0 }, boutique)
	rang += 1
	Style.arrondir(f, 8)
	local nom = texte(f, { Position = UDim2.fromOffset(18, 8), Size = UDim2.new(1, -210, 0, 30), Font = Style.Titre, TextSize = 26, Text = titre, TextXAlignment = Enum.TextXAlignment.Left })
	texte(f, { Position = UDim2.fromOffset(18, 40), Size = UDim2.new(1, -210, 0, 20), Text = description, TextSize = 14, TextColor3 = Style.Gris, TextXAlignment = Enum.TextXAlignment.Left })
	return nom, bouton(f, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(170, 50), TextSize = 22 }, false, clic)
end
for _, cle in { "Lampe", "Endurance" } do
	local a = Config.Ameliorations[cle]
	local nom, b = ligne(a.Nom, a.Description, function()
		Action:FireServer("Amelioration", cle)
	end)
	table.insert(rafraichir, function()
		local niveau = attribut(cle, 0)
		nom.Text = a.Nom .. "   " .. niveau .. " / " .. #a.Prix
		local prix = a.Prix[niveau + 1]
		b.Text = if prix then prix .. " pièces" else "Maximum"
	end)
end
-- Le prix affiché vient de Roblox : il est toujours exact
local function afficherPrix(b, id, typeInfo)
	b.Text = if id > 0 then "Robux" elseif RunService:IsStudio() then "Test" else "Bientôt"
	if id > 0 then
		task.spawn(function()
			local ok, produit = pcall(function()
				return MarketplaceService:GetProductInfo(id, typeInfo)
			end)
			if ok and produit.PriceInRobux and b.Text == "Robux" then
				b.Text = produit.PriceInRobux .. " Robux"
			end
		end)
	end
end
-- L'identifiant arrive du serveur dès que le produit existe sur Roblox
local function suivreProduit(b, cle)
	local function maj()
		afficherPrix(b, workspace:GetAttribute("Produit" .. cle) or Config.Produits[cle].Id, Enum.InfoType.Product)
	end
	workspace.AttributeChanged:Connect(function(nom)
		if nom == "Produit" .. cle then
			maj()
		end
	end)
	maj()
end
for _, cle in { "VIP", "SuperLampe" } do
	local p = Config.Passes[cle]
	local _, b = ligne(p.Nom, p.Description, function()
		Action:FireServer("Passe", cle)
	end)
	afficherPrix(b, p.Id, Enum.InfoType.GamePass)
	table.insert(rafraichir, function()
		if attribut(cle, false) then
			b.Text = "Acquis"
		end
	end)
end
for _, cle in { "Pieces500", "Pieces3000" } do
	local p = Config.Produits[cle]
	local _, b = ligne(p.Nom, p.Description, function()
		Action:FireServer("Produit", cle)
	end)
	suivreProduit(b, cle)
end
boutique.Size = UDim2.fromOffset(640, 88 + rang * 78)

------------------------------------------------ menu
-- L'affiche du jeu, plein écran ; le titre est à part pour n'être jamais rogné
local affiche = creer("ImageLabel", { Name = "Affiche", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = PLEIN, BackgroundColor3 = Color3.fromRGB(8, 2, 3), BorderSizePixel = 0, Image = "rbxassetid://" .. Config.Affiche.Fond, ScaleType = Enum.ScaleType.Crop, ZIndex = 6, Visible = false }, guiFond)
local ombre = creer("Frame", { Position = UDim2.fromScale(0, 0.55), Size = UDim2.fromScale(1, 0.45), BackgroundColor3 = Color3.new(), BorderSizePixel = 0 }, affiche)
creer("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0.25) }, ombre)
local titreMenu = creer("ImageLabel", { Name = "Titre", Position = UDim2.fromOffset(64, 74), Size = UDim2.fromOffset(530, 274), BackgroundTransparency = 1, Image = "rbxassetid://" .. Config.Affiche.Titre, ScaleType = Enum.ScaleType.Fit }, menu)
bouton(menu, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -60, 1, -108), Size = UDim2.fromOffset(460, 84), Text = "Jouer", TextSize = 42 }, true, function()
	Action:FireServer("Jouer")
end)
bouton(menu, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -298, 1, -36), Size = UDim2.fromOffset(222, 60), Text = "Boutique", TextSize = 26 }, false, function()
	boutique.Visible = true
end)
-- Luminosité au choix : chaque téléphone affiche le noir différemment
local LUMINOSITES = { { "réaliste", 0 }, { "claire", 0.7 }, { "très claire", 1.4 } }
local niveauLumiere, exposition = 1, LUMINOSITES[1][2]
local boutonLumiere
boutonLumiere = bouton(menu, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -60, 1, -36), Size = UDim2.fromOffset(226, 60), Text = "Luminosité : réaliste", TextSize = 20 }, false, function()
	niveauLumiere = niveauLumiere % #LUMINOSITES + 1
	exposition = LUMINOSITES[niveauLumiere][2]
	boutonLumiere.Text = "Luminosité : " .. LUMINOSITES[niveauLumiere][1]
	Lighting.ExposureCompensation = exposition
end)
texte(menu, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 64, 1, -36), Size = UDim2.fromOffset(400, 44), Text = "Mets un casque. Joue dans le noir.\nContient des screamers.", TextSize = 16, TextColor3 = Style.Gris, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
texte(menu, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 64, 1, -12), Size = UDim2.fromOffset(400, 16), Text = "Voix : Kokoro (SIWIS, CC-BY)", TextSize = 11, TextColor3 = Style.Gris, TextTransparency = 0.35, TextXAlignment = Enum.TextXAlignment.Left })

-- La langue : celle du compte Roblox au départ, modifiable ici
local boutonsLangue = {}
for i, l in Langue.Ordre do
	boutonsLangue[l] = bouton(menu, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -60 - (4 - i) * 117, 1, -206), Size = UDim2.fromOffset(109, 46), Text = Langue.Noms[l], TextSize = 20 }, false, function()
		Action:FireServer("Langue", l)
	end)
end
local langueEntendue
local function actualiserLangue()
	local l = attribut("Langue", nil) or Langue.depuisLocale(moi.LocaleId)
	if l == langueEntendue then
		return
	end
	langueEntendue = l
	Traduction.choisir(l)
	Voix.precharger()
	for nom, b in boutonsLangue do
		b.BackgroundColor3 = if nom == l then Style.Sang else Style.Nuit
		b.BackgroundTransparency = if nom == l then 0.05 else 0.25
	end
end

------------------------------------------------ vestibule : choix de la nuit
local TEINTES = { Facile = Color3.fromRGB(104, 190, 126), Moyen = Color3.fromRGB(232, 162, 70), Difficile = Color3.fromRGB(214, 48, 40) }
local ORDRE = { "Facile", "Moyen", "Difficile" }
local SURTITRES = { Facile = "PREMIÈRE NUIT", Moyen = "TROISIÈME NUIT", Difficile = "DERNIÈRE NUIT" }
local RESUMES = {
	Facile = { "5 vies", "Elle est lente", "Pièces ×1" },
	Moyen = { "3 vies", "Elle t'entend venir", "Pièces ×1,5" },
	Difficile = { "2 vies", "Rapide. Sans repères.", "Pièces ×2" },
}
local function filet(parent, y, largeur, couleur, transparence)
	local f = creer("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), Size = UDim2.fromOffset(largeur, 1), BackgroundColor3 = couleur, BackgroundTransparency = transparence or 0, BorderSizePixel = 0 }, parent)
	creer("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }, f)
	return f
end
-- Losanges de danger : un, deux ou trois allumés
local function danger(parent, x, y, n, couleur, taille)
	for i = 1, 3 do
		local d = creer("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + (i - 1) * (taille + 9), y), Size = UDim2.fromOffset(taille, taille), Rotation = 45, BackgroundColor3 = couleur, BackgroundTransparency = if i <= n then 0 else 1, BorderSizePixel = 0 }, parent)
		Style.contour(d, couleur, 1.2, if i <= n then 0 else 0.55)
	end
end
local entete = creer("Frame", { Name = "Entete", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 54), Size = UDim2.fromOffset(700, 100), BackgroundTransparency = 1 }, salon)
texte(entete, { Size = UDim2.new(1, 0, 0, 54), Text = "Choisis ta nuit", Font = Style.Titre, TextSize = 50, TextStrokeTransparency = 0.6 })
filet(entete, 58, 420, Style.Or, 0.1)
texte(entete, { Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 0, 24), Text = "Seul ou jusqu'à 4. Touche une carte, ou monte sur une plateforme.", TextSize = 16, TextColor3 = Style.Or, TextStrokeTransparency = 0.6 })
bouton(salon, { Position = UDim2.new(0, 34, 0, 94), Size = UDim2.fromOffset(140, 50), Text = "Retour", TextSize = 23, Modal = false }, false, function()
	Action:FireServer("QuitterHall")
end)

local cartes = creer("Frame", { Name = "Cartes", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -26), Size = UDim2.fromOffset(762, 188), BackgroundTransparency = 1 }, salon)
local compteurs = {}
for i, nom in ORDRE do
	local teinte = TEINTES[nom]
	local c = creer("TextButton", { Name = nom, Position = UDim2.fromOffset((i - 1) * 258, 0), Size = UDim2.fromOffset(246, 188), BackgroundColor3 = Style.Nuit, BackgroundTransparency = 0.12, BorderSizePixel = 0, Text = "", AutoButtonColor = true }, cartes)
	Style.arrondir(c, 6)
	Style.contour(c, teinte, 1.4, 0.45)
	creer("Frame", { Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = teinte, BorderSizePixel = 0 }, c)
	texte(c, { Position = UDim2.fromOffset(18, 14), Size = UDim2.fromOffset(150, 16), Text = SURTITRES[nom], TextSize = 12, TextColor3 = Style.Or, TextXAlignment = Enum.TextXAlignment.Left })
	danger(c, 184, 23, i, teinte, 9)
	texte(c, { Position = UDim2.fromOffset(18, 30), Size = UDim2.new(1, -36, 0, 46), Text = nom, Font = Style.Titre, TextSize = 42, TextColor3 = teinte, TextXAlignment = Enum.TextXAlignment.Left })
	for k, l in RESUMES[nom] do
		texte(c, { Position = UDim2.fromOffset(18, 78 + (k - 1) * 21), Size = UDim2.new(1, -36, 0, 20), Text = l, TextSize = 15, TextColor3 = if k == 1 then Style.Ivoire else Style.Gris, TextXAlignment = Enum.TextXAlignment.Left })
	end
	creer("Frame", { Position = UDim2.fromOffset(18, 149), Size = UDim2.new(1, -36, 0, 1), BackgroundColor3 = Style.Ivoire, BackgroundTransparency = 0.8, BorderSizePixel = 0 }, c)
	compteurs[nom] = texte(c, { Position = UDim2.fromOffset(18, 155), Size = UDim2.new(1, -36, 0, 24), TextSize = 14, TextColor3 = Style.Gris, TextXAlignment = Enum.TextXAlignment.Left })
	c.Activated:Connect(function()
		Sons.jouer("Interrupteur", 0.5)
		Action:FireServer("Choisir", nom)
	end)
end

local voyage = texte(recit, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(700, 50), Font = Style.Titre, TextSize = 34, Text = "Ouverture de la partie…", Visible = false })
local groupe = creer("Frame", { Name = "Groupe", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -26), Size = UDim2.fromOffset(720, 188), BackgroundColor3 = Style.Nuit, BackgroundTransparency = 0.1, BorderSizePixel = 0, Visible = false }, salon)
Style.arrondir(groupe, 6)
local groupeContour = Style.contour(groupe, Style.Ivoire, 1.4, 0.3)
local rail = creer("Frame", { Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = Color3.fromRGB(44, 40, 42), BorderSizePixel = 0 }, groupe)
local jauge = creer("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, rail)
local groupeSurtitre = texte(groupe, { Position = UDim2.fromOffset(28, 20), Size = UDim2.fromOffset(300, 16), TextSize = 12, TextColor3 = Style.Or, TextXAlignment = Enum.TextXAlignment.Left })
local groupeTitre = texte(groupe, { Position = UDim2.fromOffset(28, 36), Size = UDim2.fromOffset(300, 46), Font = Style.Titre, TextSize = 44, TextXAlignment = Enum.TextXAlignment.Left })
local groupeInfo = texte(groupe, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -28, 0, 28), Size = UDim2.fromOffset(330, 44), TextSize = 17, TextColor3 = Style.Ivoire, TextXAlignment = Enum.TextXAlignment.Right })
local places = {}
for i = 1, Config.JoueursMax do
	local f = creer("Frame", { Position = UDim2.fromOffset(28 + (i - 1) * 78, 100), Size = UDim2.fromOffset(66, 66), BackgroundColor3 = Color3.fromRGB(34, 31, 34), BorderSizePixel = 0 }, groupe)
	Style.arrondir(f, "rond")
	local contour = Style.contour(f, Style.Ivoire, 1.6, 0.7)
	local vide = texte(f, { Size = PLEIN, Text = "+", TextSize = 28, TextColor3 = Style.Gris, TextTransparency = 0.4 })
	local portrait = creer("ImageLabel", { Size = PLEIN, BackgroundTransparency = 1, Visible = false }, f)
	Style.arrondir(portrait, "rond")
	places[i] = { contour, vide, portrait }
end
local descendre = bouton(groupe, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -270, 0, 104), Size = UDim2.fromOffset(100, 60), Text = "Quitter", TextSize = 21, Modal = false }, false, function()
	Action:FireServer("Descendre")
end)
local lancer = bouton(groupe, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -28, 0, 104), Size = UDim2.fromOffset(230, 60), Text = "Commencer", TextSize = 30, Modal = false }, true, function()
	Action:FireServer("Lancer")
end)
local groupeAttente = texte(groupe, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -28, 0, 104), Size = UDim2.fromOffset(230, 60), TextSize = 16, TextWrapped = true, TextColor3 = Style.Gris })
local groupeEntendu, compteEntendu = nil, 0
local function actualiserSalon()
	local s = statut()
	salon.Visible = s == "Hall"
	voyage.Visible = s == "Voyage"
	if s ~= "Hall" then
		return
	end
	for nom, t in compteurs do
		local n = workspace:GetAttribute("Attente" .. nom) or 0
		t.Text = if n == 0 then "Personne n'attend" elseif n == 1 then "1 joueur attend" else n .. " joueurs attendent"
		t.TextColor3 = if n > 0 then TEINTES[nom] else Style.Gris
	end
	local nom = attribut("Groupe", nil)
	groupe.Visible, cartes.Visible = nom ~= nil, nom == nil
	if nom == "Complet" then
		groupeSurtitre.Text, groupeTitre.Text, groupeInfo.Text = "DÉSOLÉ", "Complet", "Déjà 4 joueurs ici. Choisis une autre plateforme."
		groupeTitre.TextColor3, groupeContour.Color, jauge.BackgroundColor3 = Style.Gris, Style.Gris, Style.Gris
		lancer.Visible, groupeAttente.Visible = false, false
	elseif nom then
		local n, chef, reste = attribut("GroupeNombre", 1), attribut("GroupeChef", false), attribut("GroupeReste", 0)
		groupeSurtitre.Text = SURTITRES[nom]
		groupeTitre.Text, groupeTitre.TextColor3, groupeContour.Color, jauge.BackgroundColor3 = nom, TEINTES[nom], TEINTES[nom], TEINTES[nom]
		groupeInfo.Text = n .. " / " .. Config.JoueursMax .. "   ·   départ dans " .. reste .. " s"
		animer(jauge, 0.3, { Size = UDim2.fromScale(math.clamp(reste / Config.AttenteSalon, 0, 1), 1) })
		lancer.Visible, groupeAttente.Visible = chef, not chef
		groupeAttente.Text = "Le premier arrivé peut lancer la partie"
	end
	-- On monte sur une plateforme : elle l'a senti. Les cinq dernières secondes s'égrènent.
	if nom ~= groupeEntendu then
		groupeEntendu = nom
		if nom and nom ~= "Complet" then
			Sons.jouer("Coups", 1.4, 0.7)
			Sons.jouer("Chuchotement", 1.6, 0.8)
		end
	end
	local compte = if nom and nom ~= "Complet" then attribut("GroupeReste", 0) else 0
	if compte ~= compteEntendu then
		compteEntendu = compte
		if compte > 0 and compte <= 5 then
			Sons.jouer("Chute", 1.2, 0.7 + (5 - compte) * 0.08)
		end
	end
	local ids = string.split(attribut("GroupeMembres", ""), ",")
	for i, p in places do
		local id = ids[i]
		local pris = id ~= nil and id ~= ""
		p[1].Color, p[1].Transparency = if pris then TEINTES[nom] or Style.Ivoire else Style.Ivoire, if pris then 0.1 else 0.7
		p[2].Visible, p[3].Visible = not pris, pris
		if pris then
			local portrait = "rbxthumb://type=AvatarHeadShot&id=" .. id .. "&w=150&h=150"
			if p[3].Image ~= portrait then
				p[3].Image = portrait
			end
		end
	end
	descendre.Visible = nom ~= nil
end

------------------------------------------------ effrayer un ami
-- Petit médaillon à droite de l'écran : la tête du monstre, et le prix dessous
local boutonPeur = bouton(hud, { Name = "Effrayer", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -36, 0, 140), Size = UDim2.fromOffset(88, 88), Text = "", BackgroundColor3 = Color3.fromRGB(40, 4, 5), BackgroundTransparency = 0, Modal = false, Visible = false, ZIndex = 5 }, false, function() end)
boutonPeur:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.5, 0)
local contourPeur = boutonPeur:FindFirstChildOfClass("UIStroke")
contourPeur.Color, contourPeur.Thickness, contourPeur.Transparency = Style.Sang, 3, 0
Style.arrondir(creer("ImageLabel", { Size = PLEIN, BackgroundTransparency = 1, Image = "rbxassetid://" .. Config.ImageFrayeur, ScaleType = Enum.ScaleType.Crop }, boutonPeur), "rond")
local prixBouton = texte(boutonPeur, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, 2), Size = UDim2.fromOffset(84, 24), BackgroundTransparency = 0, BackgroundColor3 = Style.Nuit, TextSize = 15, TextColor3 = Style.Or, ZIndex = 2 })
Style.arrondir(prixBouton, 12)
suivreProduit(prixBouton, "Frayeur")
local peur = creer("Frame", { Name = "Peur", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -140, 0, 138), Size = UDim2.fromOffset(320, 60), BackgroundColor3 = Style.Nuit, BackgroundTransparency = 0.08, BorderSizePixel = 0, Visible = false, ZIndex = 5 }, hud)
Style.arrondir(peur, 6)
Style.contour(peur, Style.Sang, 1.4, 0.2)
texte(peur, { Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -32, 0, 24), Name = "Question", Text = "Qui veux-tu terrifier ?", Font = Style.Titre, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left })
local prixPeur = texte(peur, { Position = UDim2.fromOffset(16, 32), Size = UDim2.new(1, -32, 0, 18), TextSize = 13, TextColor3 = Style.Or, TextXAlignment = Enum.TextXAlignment.Left })
suivreProduit(prixPeur, "Frayeur")
local lignesPeur = {}
for i = 1, Config.JoueursMax do
	local b
	b = bouton(peur, { Position = UDim2.fromOffset(12, 58 + (i - 1) * 56), Size = UDim2.new(1, -24, 0, 50), TextSize = 20, Modal = false, Visible = false }, true, function()
		peur.Visible = false
		Action:FireServer("Effrayer", tostring(b:GetAttribute("Joueur")))
	end)
	lignesPeur[i] = b
end
boutonPeur.Activated:Connect(function()
	peur.Visible = not peur.Visible
	Sons.jouer("Interrupteur", 0.7) -- le toucher se sent toujours
end)
local function actualiserPeur()
	local n = 0
	for _, j in Players:GetPlayers() do
		if j ~= moi and j:GetAttribute("Statut") == "EnJeu" and n < #lignesPeur then
			n += 1
			lignesPeur[n].Text = j.DisplayName
			lignesPeur[n]:SetAttribute("Joueur", j.UserId)
		end
	end
	local amis = n
	if moi.UserId == game.CreatorId then -- le créateur peut essayer sur lui-même, sans payer
		n += 1
		lignesPeur[n].Text = "Moi (essai gratuit)"
		lignesPeur[n]:SetAttribute("Joueur", moi.UserId)
	end
	for i, b in lignesPeur do
		b.Visible = i <= n
	end
	peur.Size = UDim2.fromOffset(320, 64 + n * 56)
	boutonPeur.Visible = true
	peur.Question.Text = if amis > 0 then "Qui veux-tu terrifier ?" else "Tu es seul : joue avec un ami"
end

------------------------------------------------ mort
local mort = creer("Frame", { Name = "Mort", Size = PLEIN, BackgroundTransparency = 1, Visible = false }, recit)
texte(mort, { Position = UDim2.new(0, 0, 0.5, -170), Size = UDim2.new(1, 0, 0, 80), Text = "Elle veille sur toi.", Font = Style.Titre, TextSize = 68, TextColor3 = Color3.fromRGB(190, 36, 30) })
local mortDetail = texte(mort, { Position = UDim2.new(0, 0, 0.5, -84), Size = UDim2.new(1, 0, 0, 30), Font = Style.Machine, TextSize = 21, TextColor3 = Style.Gris })
local continuer = bouton(mort, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, -28), Size = UDim2.fromOffset(400, 74), TextSize = 32 }, true, function()
	Action:FireServer("Continuer")
end)
local prixReanimation = creer("TextLabel", { Visible = false }, mort)
suivreProduit(prixReanimation, "Reanimation")
local reanimer = bouton(mort, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 60), Size = UDim2.fromOffset(400, 60), TextSize = 25 }, false, function()
	Action:FireServer("Reanimer")
end)

------------------------------------------------ textes plein écran
local carton = texte(recit, { Position = UDim2.new(0.5, -380, 0.5, -90), Size = UDim2.fromOffset(760, 180), Font = Style.Machine, TextSize = 27, TextWrapped = true, TextTransparency = 1 })
local sousCarton = texte(recit, { Position = UDim2.new(0.5, -380, 0.5, 26), Size = UDim2.fromOffset(760, 40), TextSize = 19, TextColor3 = Style.Or, TextTransparency = 1 })
local numeroCarton = 0
local function afficherCarton(contenu, duree, police, taille)
	carton.Text, carton.Font, carton.TextSize = contenu, police or Style.Machine, taille or 27
	animer(carton, 0.7, { TextTransparency = 0 })
	task.wait(duree)
	animer(carton, 0.6, { TextTransparency = 1 })
	task.wait(0.7)
end

-- Carton lu à voix haute, dans la langue du joueur
local function raconter(c)
	Voix.dire(c[3] or "Toi", c[1])
	afficherCarton(c[1], Langue.dureeCarte(c))
end

local EFFETS = {}
local enCinematique = false
function EFFETS.Intro()
	numeroCarton += 1
	enCinematique = true
	noir.BackgroundTransparency = 0
	for _, c in Config.Intro do
		raconter(c)
	end
	enCinematique = false
	animer(noir, 2.2, { BackgroundTransparency = 1 })
end
function EFFETS.Titre(numero, titre)
	numeroCarton += 1
	local n = numeroCarton
	Sons.jouer("TonnerreLoin", 1)
	sousCarton.Text = string.upper(numero)
	carton.Text, carton.Font, carton.TextSize = titre, Style.Titre, 64
	animer(carton, 0.8, { TextTransparency = 0 })
	animer(sousCarton, 0.8, { TextTransparency = 0 })
	task.wait(3)
	if n == numeroCarton then
		animer(carton, 0.8, { TextTransparency = 1 })
		animer(sousCarton, 0.8, { TextTransparency = 1 })
	end
end
function EFFETS.Note(titre, contenu)
	Sons.jouer("Papier", 1)
	noteTitre.Text, noteTexte.Text = titre, contenu
	note.Visible = true
end
function EFFETS.Coffre()
	code = ""
	afficherCode()
	note.Visible = false
	coffre.Visible = true
end
function EFFETS.FermerCoffre()
	coffre.Visible = false
end
function EFFETS.Son(nom, volume)
	Sons.jouer(nom, volume)
end

function EFFETS.Aide(contenu)
	task.wait(5)
	numeroInfo += 1
	info.Text, info.TextTransparency, info.TextStrokeTransparency = contenu, 0, 0.4
	task.wait(5)
	animer(info, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
end

local actualiserReperes
local secousse, clignoteJusqua = 0, 0
-- Hallucination : elle se tient au bout de la pièce, puis la lampe saute et il n'y a plus rien
local double, corpsDouble
function EFFETS.Apparition()
	if statut() ~= "EnJeu" or attribut("Cache", false) or Screamer.actif then
		return
	end
	local oeil, regard = camera.CFrame.Position, camera.CFrame.LookVector
	local filtre = RaycastParams.new()
	filtre.FilterType = Enum.RaycastFilterType.Include
	filtre.FilterDescendantsInstances = { workspace:WaitForChild("Maison"):WaitForChild("Murs") }
	local endroit
	for nom in Plan.Zones do
		local sol = Plan.centre(nom)
		local vers = sol + Vector3.new(0, 6, 0) - oeil
		if vers.Magnitude > 12 and vers.Magnitude < 38 and vers.Unit:Dot(regard) > 0.72 and not workspace:Raycast(oeil, vers, filtre) then
			endroit = sol
			break
		end
	end
	if not endroit then
		return
	end
	if not double then
		double, corpsDouble = Monstre.construire()
		double.Name = "Ombre"
		corpsDouble.Anchored = true
		double.Parent = workspace
	end
	local base = endroit + Vector3.new(0, Monstre.Hauteur, 0)
	corpsDouble.CFrame = CFrame.lookAt(base, Vector3.new(oeil.X, base.Y, oeil.Z))
	Sons.jouer("Frisson", 1.1, 0.9)
	task.wait(0.9)
	clignoteJusqua = os.clock() + 0.7
	task.wait(0.25)
	corpsDouble.CFrame = CFrame.new(0, -600, 0)
end
-- Fondu au noir, le temps de changer de monde
function EFFETS.Noir(duree)
	if Screamer.actif then -- l'écran lui appartient
		return
	end
	animer(noir, 0.28, { BackgroundTransparency = 0 })
	task.wait(0.3 + duree)
	if statut() == "EnJeu" and not Screamer.actif then
		animer(noir, 1.1, { BackgroundTransparency = 1 })
	end
end
-- Emma et Maissan apparaissent, tournent la tête ensemble, et s'effacent
local passageFilles = 0
function EFFETS.Filles(sol, vers, duree)
	passageFilles += 1
	local n = passageFilles
	Filles.placer(sol, vers)
	task.wait(duree * 0.6)
	local debut = os.clock()
	while os.clock() - debut < duree * 0.4 and n == passageFilles do
		Filles.regarder(math.min(1, (os.clock() - debut) / 0.7))
		RunService.RenderStepped:Wait()
	end
	if n == passageFilles then
		clignoteJusqua = os.clock() + 0.6
		Sons.jouer("Chuchotement2", 0.9)
		task.wait(0.2)
		Filles.cacher()
	end
end
-- Après un screamer : rendre l'image, quel que soit l'état du joueur à ce moment-là
local ecranMort = false
local actualiser
local function apresScreamer()
	local s = statut()
	if s == "Mort" then
		ecranMort = true
		actualiser()
	elseif s ~= "Fin" and s ~= "Voyage" then -- le groupe a pu recommencer le chapitre pendant le cri
		animer(noir, 0.8, { BackgroundTransparency = 1 })
	end
end
-- Un ami vient de se faire prendre, quelque part dans la maison
function EFFETS.AmiPris(nom)
	if Screamer.actif or statut() ~= "EnJeu" then
		return
	end
	Sons.jouer("CriFond", 1.3, 0.9)
	clignoteJusqua = os.clock() + 1
	secousse = math.max(secousse, 0.5)
	task.wait(1.2)
	Sons.jouer("Os", 0.8, 0.8)
	numeroInfo += 1
	local n = numeroInfo
	info.Text, info.TextTransparency, info.TextStrokeTransparency = "Elle a eu " .. nom .. ".", 0, 0.4
	task.wait(3)
	if n == numeroInfo then
		animer(info, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
	end
end
-- Un ami a payé pour ça
function EFFETS.Frayeur(auteur)
	if Screamer.actif or statut() ~= "EnJeu" then
		return
	end
	Voix.taire()
	Traque.taire()
	Screamer.jouer(noir)
	apresScreamer()
	numeroInfo += 1
	local n = numeroInfo
	info.Text, info.TextTransparency, info.TextStrokeTransparency = auteur .. " t'a envoyé le lapin.", 0, 0.4
	task.wait(3)
	if n == numeroInfo then
		animer(info, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
	end
end
function EFFETS.Secousse(force)
	secousse = math.max(secousse, force)
end
function EFFETS.Clignoter(duree)
	clignoteJusqua = os.clock() + duree
end
local function eclair()
	Sons.jouer("Tonnerre", 1.3)
	for _, v in { 1.6, 0, 1 } do
		Lighting.ExposureCompensation = exposition + v
		task.wait(0.09)
	end
	animer(Lighting, 0.6, { ExposureCompensation = exposition })
end
EFFETS.Eclair = eclair
-- Tourne la tête du joueur vers un point, puis lui rend la main
function EFFETS.Regarder(cible, duree)
	if statut() ~= "EnJeu" or attribut("Cache", false) then
		return
	end
	enCinematique = true
	camera.CameraType = Enum.CameraType.Scriptable
	local depuis = camera.CFrame
	local vers = CFrame.lookAt(depuis.Position, cible)
	local debut = os.clock()
	while os.clock() - debut < duree and not Screamer.actif do
		local t = math.min(1, (os.clock() - debut) / 0.28)
		camera.CFrame = depuis:Lerp(vers, t * t * (3 - 2 * t))
		RunService.RenderStepped:Wait()
	end
	if not Screamer.actif then
		camera.CameraType = Enum.CameraType.Custom
	end
	enCinematique = false
end
function EFFETS.Fin(bonne, gain, captures, semees)
	enCinematique = true
	Sons.silence()
	noir.BackgroundTransparency = 0
	Sons.jouer("Fin", 1.2)
	task.wait(1.4)
	for _, c in if bonne then Config.CartonsFin.Bonne else Config.CartonsFin.Mauvaise do
		raconter(c)
	end
	if bonne then
		afficherCarton("EMMA ET MAISSAN SONT LIBRES", 4.2, Style.Titre, 58)
	else
		afficherCarton("ELLE VEILLE ENCORE", 4.2, Style.Titre, 70)
	end
	-- Le bilan de la nuit : de quoi se comparer entre amis
	local rang = if captures == 0 then "FANTÔME" elseif captures <= 2 then "SURVIVANT" elseif captures <= 5 then "PROIE" else "JOUET DE MAMIE"
	afficherCarton(rang .. "\n\nAttrapé " .. captures .. " fois   ·   Semée " .. semees .. " fois", 4, Style.Titre, 40)
	afficherCarton("+" .. gain .. " pièces\n\n" .. (if bonne then "Bonne fin. Merci d'avoir joué." else "Il existe une autre fin.\nQu'ont perdu Emma et Maissan, sous la maison ?"), 4.6)
	enCinematique = false
end
Effet.OnClientEvent:Connect(function(nom, ...)
	if EFFETS[nom] then
		EFFETS[nom](...)
	end
end)

------------------------------------------------ états
local endurance, epuise = Config.EnduranceBase, false
function actualiser()
	actualiserLangue()
	local s = statut()
	local joue = s == "EnJeu"
	moi.CameraMode = if joue then Enum.CameraMode.LockFirstPerson else Enum.CameraMode.Classic
	menu.Visible = s == "Menu" and workspace:GetAttribute("Pret") == true
	affiche.Visible = menu.Visible
	hud.Visible = joue
	mort.Visible = s == "Mort" and ecranMort
	if s ~= "Menu" then
		boutique.Visible = false
	end
	if not joue then
		note.Visible, coffre.Visible = false, false
	end
	actualiserSalon()
	solde.Text = attribut("Pieces", 0) .. " pièces"
	local restantes = workspace:GetAttribute("Vies") or 0
	for i, b in bougies do
		b.Visible = i <= restantes
	end
	mortDetail.Text = if restantes > 0 then "Il te reste " .. restantes .. (if restantes > 1 then " vies" else " vie") else "Plus aucune vie. La nuit recommence."
	continuer.Text = if restantes > 0 then "Se réveiller" else "Recommencer le chapitre"
	reanimer.Visible = attribut("PeutReanimer", false)
	reanimer.Text = if attribut("Jetons", 0) > 0 then "Seconde chance (gratuite)" else "Seconde chance  ·  " .. prixReanimation.Text
	local o = workspace:GetAttribute("Objectif") or ""
	objectif.Visible = o ~= ""
	objectifTexte.Text = o
	for _, f in rafraichir do
		f()
	end
end
local dernierStatut = statut()
moi.AttributeChanged:Connect(function()
	local s = statut()
	if s ~= dernierStatut then
		dernierStatut = s
		if s == "EnJeu" then
			ecranMort = false
			Commandes.sprint, Commandes.accroupi = false, false
			camera.CameraType = Enum.CameraType.Custom
			endurance, epuise = Config.EnduranceBase + attribut("Endurance", 0) * Config.EnduranceParNiveau, false
			if not enCinematique then
				animer(noir, 1.4, { BackgroundTransparency = 1 })
			end
		elseif s == "Voyage" then
			noir.BackgroundTransparency = 0
			Sons.jouer("Sursaut", 0.8) -- la partie est lancée : départ vers l'autre serveur
		elseif s == "Hall" or s == "Menu" then
			camera.CameraType = Enum.CameraType.Custom
			noir.BackgroundTransparency = 0
			animer(noir, 2, { BackgroundTransparency = 1 })
		end
	end
	actualiser()
end)
workspace.AttributeChanged:Connect(actualiser)
Capture.OnClientEvent:Connect(function()
	quiParle.Text, parole.Text = "", ""
	Voix.taire()
	Traque.taire()
	while Screamer.actif do -- déjà en plein screamer offert par un ami
		task.wait()
	end
	if statut() == "Mort" then
		Screamer.jouer(noir)
	end
	apresScreamer()
end)
actualiser()
Traduction.demarrer()
task.spawn(pcall, Screamer.precharger)
task.delay(1, function()
	if statut() == "Menu" or statut() == "Hall" then
		animer(noir, 2.5, { BackgroundTransparency = 1 })
	end
end)

------------------------------------------------ lampe torche, pluie, étalonnage
creer("ColorCorrectionEffect", { Saturation = -0.24, Contrast = 0.16, TintColor = Color3.fromRGB(238, 234, 228) }, Lighting)
creer("BloomEffect", { Intensity = 0.4, Size = 30, Threshold = 1.5 }, Lighting)
creer("DepthOfFieldEffect", { FarIntensity = 0.22, NearIntensity = 0, FocusDistance = 12, InFocusRadius = 22 }, Lighting)
local flou = creer("BlurEffect", { Size = 0 }, Lighting)

local function fantome(props)
	local base = { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
	for cle, valeur in props do
		base[cle] = valeur
	end
	return creer("Part", base, camera)
end
local support = fantome({ Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2) })
local faisceau = creer("SpotLight", { Face = Enum.NormalId.Front, Shadows = true, Color = Color3.fromRGB(255, 240, 214) }, support)
local halo = creer("PointLight", { Range = 6, Brightness = 0.06, Color = Color3.fromRGB(255, 240, 214) }, support)

-- Poussière en suspension, visible dans le faisceau de la lampe
local air = fantome({ Transparency = 1, Size = Vector3.new(26, 12, 26) })
creer("ParticleEmitter", { Rate = 26, Lifetime = NumberRange.new(5, 9), Speed = NumberRange.new(0.1, 0.4), SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(0.045), Transparency = NumberSequence.new(0.45), LightInfluence = 1, Brightness = 1.4, Color = ColorSequence.new(Color3.fromRGB(255, 236, 206)) }, air)

local gouttes = {}
for i = 1, 90 do
	gouttes[i] = {
		part = fantome({ Size = Vector3.new(0.035, 1.5, 0.035), Color = Color3.fromRGB(170, 190, 220), Material = Enum.Material.Glass, Transparency = 0.6 }),
		x = math.random(-22, 22), z = math.random(-22, 22), y = math.random() * 26,
	}
end

-- Petits losanges dorés sur l'objectif ; hors champ, le plus proche glisse au bord de l'écran
local losanges = {}
for i = 1, 6 do
	local f = creer("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(10, 10), Rotation = 45, BackgroundColor3 = Style.Or, BorderSizePixel = 0, Visible = false }, reperes)
	Style.contour(f, Style.Nuit, 1.5, 0.25)
	local d = texte(reperes, { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(60, 14), TextSize = 12, TextStrokeTransparency = 0.5, Visible = false })
	losanges[i] = { f, d }
end
local cibles, texteCibles = {}, nil
function actualiserReperes(visible, oeil)
	local brut = workspace:GetAttribute("Cibles") or ""
	if brut ~= texteCibles then
		texteCibles = brut
		cibles = {}
		for x, y, z in string.gmatch(brut, "([%-%d%.]+),([%-%d%.]+),([%-%d%.]+)") do
			table.insert(cibles, Vector3.new(tonumber(x), tonumber(y), tonumber(z)))
		end
	end
	local regle = Config.Difficultes[workspace:GetAttribute("Difficulte")] or Config.Difficultes.Moyen
	local proche, dProche = nil, math.huge
	for i, c in cibles do
		local d = (c - oeil).Magnitude
		if d < dProche then
			proche, dProche = i, d
		end
	end
	local taille = camera.ViewportSize
	local cx, cy = taille.X / 2, taille.Y / 2
	for i, l in losanges do
		local c = cibles[i]
		local d = if c then (c - oeil).Magnitude else 0
		local voir = visible and c ~= nil and d > 6 and d < regle.Repere
		if voir then
			local p = camera:WorldToViewportPoint(c)
			local dx, dy = p.X - cx, p.Y - cy
			if p.Z < 0 then
				dx, dy = -dx, -dy
			end
			local rx, ry = cx * 0.86, cy * 0.78
			local ecart = math.sqrt((dx / rx) ^ 2 + (dy / ry) ^ 2)
			local bord = p.Z < 0 or ecart > 1
			if bord then
				voir = i == proche
				ecart = math.max(ecart, 0.001)
				dx, dy = dx / ecart, dy / ecart
			end
			l[1].Position = UDim2.fromOffset(cx + dx, cy + dy)
			l[1].BackgroundTransparency = if bord then 0.4 else 0.1
			l[2].Position = UDim2.fromOffset(cx + dx, cy + dy + 10)
			l[2].Text = math.floor(d / 3.3 + 0.5) .. " m"
		end
		l[1].Visible, l[2].Visible = voir, voir
	end
end

local MENU_CAMERA = CFrame.lookAt(Vector3.new(-15, 6.5, 64), Vector3.new(-5, 12.5, 20))
local prochainLent, prochainFrisson, prochainEclair = 0, os.clock() + 25, os.clock() + 9
local oscillation, inertie = 0, camera.CFrame.Rotation
local dernierPas, baisse, etaitCache = 0, 0, false
local positionMonstre, allureMonstre = nil, 0
local prochainVacille = 0
local prochainPied, englue = 0, false
Commandes.surSouffle = function(v)
	Action:FireServer("Souffle", v)
	Sons.jouer("Haletement", if v then 0 else 0.7)
end

RunService.RenderStepped:Connect(function(dt)
	if Screamer.actif then
		return
	end
	local t = os.clock()
	local s = statut()
	local joue = s == "EnJeu"
	local perso = moi.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	local r = perso and perso:FindFirstChild("HumanoidRootPart")
	local cache = attribut("Cache", false)

	if s == "Menu" then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = MENU_CAMERA * CFrame.Angles(math.sin(t * 0.3) * 0.008, math.sin(t * 0.21) * 0.02, 0)
	end

	-- Course et endurance ; pendant la fuite finale, l'adrénaline fait tenir deux fois plus longtemps
	local maximum = Config.EnduranceBase + attribut("Endurance", 0) * Config.EnduranceParNiveau
	local bouge = h ~= nil and h.MoveDirection.Magnitude > 0.1
	local inspecte = cache and attribut("Inspecte", false)
	if cache and not etaitCache then -- face aux persiennes en entrant dans l'armoire
		local c = r and r.CFrame
		if c then
			camera.CFrame = CFrame.lookAt(camera.CFrame.Position, camera.CFrame.Position + c.LookVector)
		end
	end
	etaitCache = cache
	local court = joue and Commandes.sprint and not epuise and bouge and not cache
	if court then
		endurance = math.max(0, endurance - dt * (if workspace:GetAttribute("Fuite") then 0.5 else 1))
		if endurance == 0 then
			epuise, Commandes.sprint = true, false
			Sons.jouer("Haletement", 0.8)
		end
	else
		endurance = math.min(maximum, endurance + dt * 0.85)
		if endurance > maximum * 0.35 then
			epuise = false
		end
	end
	Commandes.viser(camera.CFrame, joue and not inspecte and not note.Visible and not coffre.Visible, cache)
	Commandes.actualiser(joue and not cache, endurance / maximum, court, epuise, joue and inspecte)
	local bloque = note.Visible or coffre.Visible or enCinematique or not joue
	if h and s == "Hall" then
		h.WalkSpeed, h.CameraOffset = 16, Vector3.zero
	elseif h then
		h.WalkSpeed = if bloque then 0 elseif court then Config.VitesseSprint elseif Commandes.accroupi then Config.VitesseAccroupi else Config.VitesseMarche
		if t > prochainPied and r then
			prochainPied = t + 0.1
			local colle = joue and not cache and Bave.colle(r.CFrame.Position - Vector3.new(0, 3, 0))
			if colle and not englue then
				Sons.jouer("Goutte", 2, 0.5).TimePosition = 0.28 -- ton pied s'enfonce dedans
			end
			englue = colle
		end
		if englue then
			h.WalkSpeed *= Config.LenteurBave
		end
		-- Balancement de la tête en marchant
		if bouge and not bloque then
			oscillation += dt * (if court then 13 elseif Commandes.accroupi then 4 else 7.5)
			-- Le vieux plancher craque de temps en temps sous tes pas
			if oscillation - dernierPas > math.pi * 2 then
				dernierPas = oscillation
				if not Commandes.accroupi and math.random() < (if court then 0.6 else 0.35) then
					Sons.jouer("Pas", if court then 0.6 else 0.4, 0.85 + math.random() * 0.3)
				end
			end
		end
		local ampleur = if bouge and not bloque then (if court then 0.17 else 0.09) else 0
		baisse = if Commandes.accroupi and not cache then -1.9 else 0
		h.CameraOffset = h.CameraOffset:Lerp(Vector3.new(math.cos(oscillation / 2) * ampleur, baisse + math.sin(oscillation) * ampleur, 0), math.min(1, dt * 10))
	end

	-- La lampe suit le regard avec un léger retard, comme tenue à la main
	inertie = inertie:Lerp(camera.CFrame.Rotation, math.min(1, dt * 11))
	support.CFrame = CFrame.new(camera.CFrame.Position) * inertie * CFrame.new(0.6, -0.5, 0)
	local super = attribut("SuperLampe", false)
	local clignote = t < clignoteJusqua
	local allumee = joue and workspace:GetAttribute("LampeTrouvee") == true and not (clignote and math.sin(t * 19) > 0.2)
	faisceau.Enabled, halo.Enabled = allumee, allumee
	faisceau.Range = 40 + attribut("Lampe", 0) * 6
	faisceau.Angle = if super then 88 else 60
	faisceau.Brightness = (if super then 4.6 else 3) * (if cache then 0.3 else 1)

	-- Dedans ou dehors ?
	local oeil = camera.CFrame.Position
	local dehors = math.abs(oeil.X) > 33 or oeil.Z > 24.5 or oeil.Z < -29
	local ailleurs = math.abs(oeil.X) > 300 -- vestibule et monde imaginaire : ni pluie ni orage
	local papier = oeil.X < -300 and oeil.Z > 50
	if ailleurs then
		dehors = false
	end
	local muet = noir.BackgroundTransparency < 0.5 and not enCinematique and s ~= "Menu"
	Sons.boucle("Pluie", if muet then 0 elseif ailleurs then 0 elseif dehors then 0.75 else 0.2, dt)
	Sons.boucle("Vent", if muet then 0 elseif papier then 0.5 elseif oeil.Y > 13 then 0.28 else 0.08, dt)
	local attente = s == "Menu" or s == "Hall" or s == "Voyage"
	Sons.boucle("Ambiance", if muet or attente or s == "Fin" then 0 else 0.4, dt)
	Sons.boucle("MusiqueHall", if attente then 0.6 else 0, dt)
	air.CFrame = if dehors then CFrame.new(0, -300, 0) else CFrame.new(oeil)
	for _, g in gouttes do
		g.y -= dt * 62
		if g.y < 0 then
			g.x, g.y, g.z = math.random(-22, 22), 26, math.random(-22, 22)
		end
		local x, z = oeil.X + g.x, oeil.Z + g.z
		local abri = not dehors or (math.abs(x) < 39 and z < 28 and z > -32)
		g.part.CFrame = if abri then CFrame.new(0, -300, 0) else CFrame.new(x, oeil.Y - 12 + g.y, z)
	end

	-- La Veilleuse : animation, cœur, musique, vision qui se trouble
	local monstre = workspace:FindFirstChild("Veilleuse")
	local corps = monstre and monstre:FindFirstChild("Corps")
	local peur, poursuite, avance = 0, false, 0
	if corps and r then
		local mode = monstre:GetAttribute("Mode")
		local pm = corps.CFrame.Position
		avance = if positionMonstre then (pm - positionMonstre).Magnitude else 0
		positionMonstre = pm
		allureMonstre += ((if avance > 5 then 0 else avance / math.max(dt, 0.001)) - allureMonstre) * math.min(1, dt * 8)
		Monstre.poser(monstre, t, mode, allureMonstre, Traque.phase)
		if Bave.actualiser(monstre, corps, t, avance, mode == "Poursuite") then
			Traque.eclabousser()
		end
		if joue then
			peur = math.clamp(1 - (corps.CFrame.Position - r.CFrame.Position).Magnitude / 48, 0, 1)
			poursuite = mode == "Poursuite" and peur > 0.02
		end
	end
	-- Le cœur s'emballe à mesure qu'elle approche, et elle marmonne
	local coeur = Sons.boucle("Coeur", if peur > 0.08 then 0.5 + peur * 2.3 else 0, dt)
	coeur.PlaybackSpeed = 0.85 + peur * 0.85
	Voix.actualiser(monstre, t, peur, poursuite, muet)
	actualiserReperes(joue and not bloque and not cache, oeil)
	Traque.actualiser(corps, dt, t, avance, peur, poursuite, muet or not joue)
	if inspecte then
		coeur.PlaybackSpeed = 1.7
	end
	if poursuite and peur > 0.3 and (note.Visible or coffre.Visible) then
		note.Visible, coffre.Visible = false, false -- on ne lit pas pendant qu'elle arrive : le joueur peut fuir
	end
	if poursuite and peur > 0.55 and t > prochainVacille then -- la lampe faiblit quand elle est sur tes talons
		prochainVacille = t + 2 + math.random() * 2.5
		clignoteJusqua = math.max(clignoteJusqua, t + 0.4)
	end
	grain.Position = UDim2.fromOffset(-math.random(0, 400), -math.random(0, 400))
	grain.ImageTransparency = 0.93 - peur * 0.08
	flou.Size = if peur > 0.6 and not cache then (peur - 0.6) * 14 else 0
	local rouge = Color3.new(peur * 0.32, 0, 0)
	for _, b in bordures do
		b.BackgroundColor3 = rouge
		b.BackgroundTransparency = if cache then 0.12 else 0.3 - peur * 0.3
	end

	secousse = math.max(0, secousse - dt)
	local force = secousse * 0.05 + (if poursuite then peur * 0.012 else 0)
	if Traque.choc > 0.02 and joue and not enCinematique then -- le sol tremble à chacun de ses pas
		camera.CFrame *= CFrame.Angles(-Traque.choc * 0.016, 0, (if math.sin(Traque.phase) > 0 then 1 else -1) * Traque.choc * 0.011)
	end
	if force > 0 and joue and not enCinematique then
		camera.CFrame *= CFrame.Angles((math.random() - 0.5) * force, (math.random() - 0.5) * force, (math.random() - 0.5) * force)
	end

	-- La maison vit : bruits aléatoires et orage
	if t > prochainFrisson and (s == "Hall" or joue and peur < 0.2 and workspace:GetAttribute("LampeTrouvee")) then
		prochainFrisson = t + (if s == "Hall" then math.random(7, 15) else math.random(13, 30))
		-- Quelque part autour de toi, jamais au même endroit
		local choix = ({ "Grincement", "Chuchotement2", "Coups", "GrincementCourt", "Rire", "Goutte", "Friture", "Pas", "Poignee", "Chute", "Placard" })[math.random(11)]
		local a = math.random() * math.pi * 2
		local lieu = creer("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, CFrame = CFrame.new(oeil + Vector3.new(math.cos(a) * 15, math.random(-2, 7), math.sin(a) * 15)) }, workspace)
		local bruit = creer("Sound", { SoundId = "rbxassetid://" .. Config.Sons[choix], Volume = Sons.niveau(choix, if choix == "Rire" then 0.5 else 0.9), PlaybackSpeed = if choix == "Rire" then 0.8 else 0.85 + math.random() * 0.25, RollOffMinDistance = 9, RollOffMaxDistance = 60 }, lieu)
		bruit:Play()
		task.delay(20, function()
			lieu:Destroy()
		end)
	end
	if t > prochainEclair and not muet and not ailleurs then
		prochainEclair = t + math.random(18, 40)
		task.spawn(eclair)
	end

	if t >= prochainLent then
		prochainLent = t + 0.09
		if joue then
			actualiserPeur()
		end
		for _, lustre in CollectionService:GetTagged("Lustre") do
			local l = lustre:FindFirstChildOfClass("PointLight")
			if l and l.Enabled then
				local base = l:GetAttribute("Base") or 1
				l.Shadows = (lustre.CFrame.Position - oeil).Magnitude < 34 -- ombres proches seulement : fluide sur téléphone
				l.Brightness = if clignote then (if math.random() < 0.5 then 0 else base) elseif math.random() < 0.03 then base * 0.35 else base
			end
		end
		for _, flamme in CollectionService:GetTagged("Bougie") do
			local l = flamme:FindFirstChildOfClass("PointLight")
			if l then
				l.Brightness = 0.28 + math.random() * 0.17
			end
		end
		-- Lampes des autres joueurs
		for _, j in Players:GetPlayers() do
			local racineAllie = j ~= moi and j.Character and j.Character:FindFirstChild("HumanoidRootPart")
			if racineAllie then
				local l = racineAllie:FindFirstChild("LampeAllie") or creer("SpotLight", { Name = "LampeAllie", Face = Enum.NormalId.Front, Range = 36, Angle = 58, Brightness = 2 }, racineAllie)
				l.Enabled = j:GetAttribute("Statut") == "EnJeu" and not j:GetAttribute("Cache") and workspace:GetAttribute("LampeTrouvee") == true
			end
		end
	end
end)
