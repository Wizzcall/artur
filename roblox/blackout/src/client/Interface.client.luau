-- Tout ce que voit et entend le joueur : lampe, sprint, HUD, boutique, jumpscare.
local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Notifier = ReplicatedStorage:WaitForChild("Notifier")
local Capture = ReplicatedStorage:WaitForChild("Capture")
local Action = ReplicatedStorage:WaitForChild("Action")
local moi = Players.LocalPlayer
local camera = workspace.CurrentCamera

local ROUGE, JAUNE = Color3.fromRGB(230, 45, 40), Color3.fromRGB(255, 200, 60)
local FOND, BLANC = Color3.fromRGB(16, 16, 20), Color3.fromRGB(235, 235, 230)

local function attribut(cle, defaut)
	local v = moi:GetAttribute(cle)
	return if v == nil then defaut else v
end

---------------------------------------------------------------- Interface
local gui = Instance.new("ScreenGui")
gui.Name = "Blackout"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = moi:WaitForChild("PlayerGui")

local function creer(classe, props, parent)
	local o = Instance.new(classe)
	for cle, valeur in props do
		o[cle] = valeur
	end
	o.Parent = parent
	return o
end
local function arrondir(o, rayon)
	creer("UICorner", { CornerRadius = UDim.new(0, rayon or 8) }, o)
end
local function texte(parent, props)
	local base = {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextColor3 = BLANC,
		TextSize = 20,
		Text = "",
	}
	for cle, valeur in props do
		base[cle] = valeur
	end
	return creer("TextLabel", base, parent)
end
local function bouton(parent, props, clic)
	local base = {
		Font = Enum.Font.GothamBold,
		TextColor3 = BLANC,
		TextSize = 18,
		BackgroundColor3 = ROUGE,
		BorderSizePixel = 0,
	}
	for cle, valeur in props do
		base[cle] = valeur
	end
	local b = creer("TextButton", base, parent)
	arrondir(b)
	b.Activated:Connect(clic)
	return b
end

local danger = creer("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(140, 0, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 0,
}, gui)

-- Le HUD est mis à l'échelle sur les petits écrans (la majorité des joueurs Roblox sont sur mobile)
local hud = creer("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
local echelle = creer("UIScale", {}, hud)
local function ajuster()
	local s = math.clamp(camera.ViewportSize.Y / 720, 0.6, 1.4)
	echelle.Scale = s
	hud.Size = UDim2.fromScale(1 / s, 1 / s)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(ajuster)
ajuster()

local etat = texte(hud, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 12),
	Size = UDim2.fromOffset(520, 34),
	TextSize = 26,
	TextStrokeTransparency = 0.4,
})
local objectif = texte(hud, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 46),
	Size = UDim2.fromOffset(520, 26),
	TextColor3 = JAUNE,
	TextStrokeTransparency = 0.4,
})
local message = texte(hud, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.2),
	Size = UDim2.fromOffset(760, 60),
	TextSize = 26,
	TextWrapped = true,
	TextStrokeTransparency = 0.3,
	TextTransparency = 1,
})
local pieces = texte(hud, {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 16, 0.5, -34),
	Size = UDim2.fromOffset(190, 34),
	TextColor3 = JAUNE,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextStrokeTransparency = 0.4,
})
local barre = creer("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -24),
	Size = UDim2.fromOffset(260, 10),
	BackgroundColor3 = FOND,
	BorderSizePixel = 0,
}, hud)
arrondir(barre, 5)
local jauge = creer("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLANC, BorderSizePixel = 0 }, barre)
arrondir(jauge, 5)

-- Boutique
local boutique = creer("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(560, 560),
	BackgroundColor3 = FOND,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 5,
}, hud)
arrondir(boutique, 12)
texte(boutique, { Size = UDim2.new(1, 0, 0, 56), Text = "BOUTIQUE", TextSize = 28 })
bouton(boutique, { Position = UDim2.new(1, -48, 0, 10), Size = UDim2.fromOffset(38, 38), Text = "X" }, function()
	boutique.Visible = false
end)
local ouvrir = bouton(hud, {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 16, 0.5, 14),
	Size = UDim2.fromOffset(140, 46),
	Text = "BOUTIQUE",
}, function()
	boutique.Visible = not boutique.Visible
end)

local rafraichir = {}
local rang = 0
local function ligne(titre, description, couleur, clic)
	local f = creer("Frame", {
		Position = UDim2.fromOffset(16, 60 + rang * 70),
		Size = UDim2.new(1, -32, 0, 62),
		BackgroundColor3 = Color3.fromRGB(32, 32, 40),
		BorderSizePixel = 0,
	}, boutique)
	rang += 1
	arrondir(f)
	local nom = texte(f, {
		Position = UDim2.fromOffset(14, 8),
		Size = UDim2.new(1, -170, 0, 24),
		Text = titre,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	texte(f, {
		Position = UDim2.fromOffset(14, 32),
		Size = UDim2.new(1, -170, 0, 20),
		Text = description,
		TextSize = 15,
		TextColor3 = Color3.fromRGB(165, 165, 170),
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local b = bouton(f, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(134, 40),
		BackgroundColor3 = couleur,
	}, clic)
	return nom, b
end

for _, cle in { "Lampe", "Endurance" } do
	local a = Config.Ameliorations[cle]
	local nom, b = ligne(a.Nom, a.Description, Color3.fromRGB(150, 105, 20), function()
		Action:FireServer("Amelioration", cle)
	end)
	table.insert(rafraichir, function()
		local niveau = attribut(cle, 0)
		nom.Text = a.Nom .. "  " .. niveau .. "/" .. #a.Prix
		local prix = a.Prix[niveau + 1]
		b.Text = if prix then prix .. " pièces" else "MAX"
	end)
end

-- Le prix affiché vient de Roblox : il est toujours exact, même si tu le changes sur le site
local function afficherPrix(b, id, typeInfo)
	b.Text = if id > 0 then "Robux" elseif RunService:IsStudio() then "TEST" else "Bientôt"
	if id > 0 then
		task.spawn(function()
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfo(id, typeInfo)
			end)
			if ok and info.PriceInRobux and b.Text == "Robux" then
				b.Text = info.PriceInRobux .. " Robux"
			end
		end)
	end
end
local VERT = Color3.fromRGB(25, 120, 65)
for _, cle in { "VIP", "SuperLampe" } do
	local p = Config.Passes[cle]
	local _, b = ligne(p.Nom, p.Description, VERT, function()
		Action:FireServer("Passe", cle)
	end)
	afficherPrix(b, p.Id, Enum.InfoType.GamePass)
	table.insert(rafraichir, function()
		if attribut(cle, false) then
			b.Text = "ACQUIS"
		end
	end)
end
for _, cle in { "Pieces500", "Pieces3000" } do
	local p = Config.Produits[cle]
	local _, b = ligne(p.Nom, p.Description, VERT, function()
		Action:FireServer("Produit", cle)
	end)
	afficherPrix(b, p.Id, Enum.InfoType.Product)
end
boutique.Size = UDim2.fromOffset(560, 70 + rang * 70)

-- Réanimation
local reanimation = creer("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.6),
	Size = UDim2.fromOffset(400, 170),
	BackgroundColor3 = FOND,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 6,
}, hud)
arrondir(reanimation, 12)
texte(reanimation, { Size = UDim2.new(1, 0, 0, 50), Text = "Revenir dans la partie ?", TextSize = 24 })
local boutonReanimer = bouton(reanimation, {
	Position = UDim2.fromOffset(20, 56),
	Size = UDim2.new(1, -40, 0, 52),
	BackgroundColor3 = VERT,
	TextSize = 20,
}, function()
	Action:FireServer("Reanimer")
end)
bouton(reanimation, {
	Position = UDim2.fromOffset(20, 116),
	Size = UDim2.new(1, -40, 0, 38),
	BackgroundColor3 = Color3.fromRGB(55, 55, 62),
	Text = "Non merci",
}, function()
	reanimation.Visible = false
end)
local prixReanimation = creer("TextLabel", { Visible = false }, reanimation)
afficherPrix(prixReanimation, Config.Produits.Reanimation.Id, Enum.InfoType.Product)

-- Écran de jumpscare : le visage du Veilleur
local ecran = creer("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(),
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 20,
}, gui)
local visage = creer("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.2, 0.2),
	BackgroundTransparency = 1,
}, ecran)
creer("UIAspectRatioConstraint", {}, visage)
for _, x in { 0.25, 0.75 } do
	local oeil = creer("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x, 0.35),
		Size = UDim2.fromScale(0.26, 0.26),
		BackgroundColor3 = BLANC,
		BorderSizePixel = 0,
	}, visage)
	creer("UICorner", { CornerRadius = UDim.new(1, 0) }, oeil)
	local pupille = creer("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.25, 0.25),
		BackgroundColor3 = ROUGE,
		BorderSizePixel = 0,
	}, oeil)
	creer("UICorner", { CornerRadius = UDim.new(1, 0) }, pupille)
end
for i = 0, 6 do
	creer("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.14 + i * 0.12, 0.65),
		Size = UDim2.fromScale(0.07, if i % 2 == 0 then 0.34 else 0.22),
		BackgroundColor3 = BLANC,
		BorderSizePixel = 0,
	}, visage)
end

---------------------------------------------------------------- Sons (fournis avec Roblox)
local function son(nom, volume, hauteur)
	return creer("Sound", { SoundId = "rbxasset://sounds/" .. nom, Volume = volume, PlaybackSpeed = hauteur }, gui)
end
local coeur = son("bass.wav", 1, 0.5)
local ping = son("electronicpingshort.wav", 0.5, 1)
local choc = son("bass.wav", 3, 0.25)

---------------------------------------------------------------- Réactions
local numeroMessage = 0
Notifier.OnClientEvent:Connect(function(contenu)
	numeroMessage += 1
	local numero = numeroMessage
	message.Text = contenu
	message.TextTransparency = 0
	message.TextStrokeTransparency = 0.3
	ping:Play()
	task.delay(3.5, function()
		if numero == numeroMessage then
			TweenService:Create(message, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end)

Capture.OnClientEvent:Connect(function()
	visage.Size = UDim2.fromScale(0.2, 0.2)
	ecran.Visible = true
	choc:Play()
	TweenService:Create(visage, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromScale(1.3, 1.3) }):Play()
	local fin = os.clock() + 1.1
	while os.clock() < fin do
		visage.Position = UDim2.new(0.5, math.random(-18, 18), 0.5, math.random(-18, 18))
		RunService.RenderStepped:Wait()
	end
	ecran.Visible = false
end)

local endurance, sprint, epuise = Config.EnduranceBase, false, false

local function actualiser()
	local enJeu = attribut("Statut", "Lobby") == "EnJeu"
	moi.CameraMode = if enJeu then Enum.CameraMode.LockFirstPerson else Enum.CameraMode.Classic
	ouvrir.Visible = not enJeu
	barre.Visible = enJeu
	if enJeu then
		boutique.Visible = false
	end
	pieces.Text = attribut("Pieces", 0) .. " pièces"
	reanimation.Visible = attribut("PeutReanimer", false)
	boutonReanimer.Text = if attribut("Jetons", 0) > 0 then "RÉANIMATION (gratuite)" else "RÉANIMATION - " .. prixReanimation.Text
	for _, f in rafraichir do
		f()
	end
end
moi.AttributeChanged:Connect(function(cle)
	if cle == "Statut" then
		endurance, epuise = Config.EnduranceBase + attribut("Endurance", 0) * Config.EnduranceParNiveau, false
	end
	actualiser()
end)
actualiser()

local function afficherEtat()
	local phase = workspace:GetAttribute("Phase")
	local temps = workspace:GetAttribute("Temps") or 0
	if phase == "Manche" then
		etat.Text = string.format("%d:%02d", temps // 60, temps % 60)
		objectif.Text = if workspace:GetAttribute("SortieOuverte")
			then "COUREZ VERS LA SORTIE !"
			else "Fusibles : " .. (workspace:GetAttribute("Fusibles") or 0) .. " / " .. (workspace:GetAttribute("Requis") or 0)
	else
		etat.Text = "Prochaine nuit dans " .. temps .. " s"
		objectif.Text = ""
	end
end
workspace.AttributeChanged:Connect(afficherEtat)
afficherEtat()

---------------------------------------------------------------- Sprint (Maj, manette L3 ou bouton tactile)
ContextActionService:BindAction("Sprint", function(_, phase)
	sprint = phase == Enum.UserInputState.Begin
	return Enum.ContextActionResult.Pass
end, true, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)
ContextActionService:SetTitle("Sprint", "COURIR")
ContextActionService:SetPosition("Sprint", UDim2.new(1, -170, 1, -90))

---------------------------------------------------------------- Lampe torche
local support = creer("Part", {
	Name = "Lampe",
	Anchored = true,
	CanCollide = false,
	CanQuery = false,
	CanTouch = false,
	Transparency = 1,
	Size = Vector3.new(0.2, 0.2, 0.2),
}, camera)
local faisceau = creer("SpotLight", { Face = Enum.NormalId.Front, Shadows = true }, support)

-- Les lampes des coéquipiers sont créées localement
local function lampeAllie(joueur)
	local r = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
	if not r then
		return
	end
	local l = r:FindFirstChild("LampeAllie")
		or creer("SpotLight", { Name = "LampeAllie", Face = Enum.NormalId.Front, Range = 40, Angle = 60, Brightness = 2 }, r)
	l.Enabled = joueur:GetAttribute("Statut") == "EnJeu" and not joueur:GetAttribute("Cache")
end

local prochainBattement, prochainLent = 0, 0
RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	local enJeu = attribut("Statut", "Lobby") == "EnJeu"
	local perso = moi.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	local r = perso and perso:FindFirstChild("HumanoidRootPart")

	local maximum = Config.EnduranceBase + attribut("Endurance", 0) * Config.EnduranceParNiveau
	local court = enJeu and sprint and not epuise and h ~= nil and h.MoveDirection.Magnitude > 0.1
	if court then
		endurance = math.max(0, endurance - dt)
		epuise = endurance == 0
	else
		endurance = math.min(maximum, endurance + dt * 0.7)
		if endurance > maximum * 0.3 then
			epuise = false
		end
	end
	if h then
		h.WalkSpeed = if court then Config.VitesseSprint else Config.VitesseMarche
	end
	jauge.Size = UDim2.fromScale(endurance / maximum, 1)
	jauge.BackgroundColor3 = if epuise then ROUGE else BLANC

	local super = attribut("SuperLampe", false)
	support.CFrame = camera.CFrame
	faisceau.Enabled = enJeu
	faisceau.Range = 36 + attribut("Lampe", 0) * 8
	faisceau.Angle = if super then 95 else 62
	faisceau.Brightness = if super then 5 else 3

	-- Proximité du Veilleur : battements de cœur et écran rouge
	local hopital = workspace:FindFirstChild("Hopital")
	local monstre = hopital and hopital:FindFirstChild("Veilleur")
	local corps = monstre and monstre:FindFirstChild("Corps")
	local peur = 0
	if enJeu and r and corps then
		peur = math.clamp(1 - (corps.Position - r.Position).Magnitude / 70, 0, 1)
		if peur > 0 and t >= prochainBattement then
			prochainBattement = t + 1.2 - peur * 0.85
			coeur.Volume = 0.3 + peur * 1.5
			coeur:Play()
		end
	end
	danger.BackgroundTransparency = 1 - peur * (0.12 + 0.06 * math.sin(t * 8))

	-- Démarche désarticulée du monstre
	if monstre then
		local rythme = if monstre:GetAttribute("Poursuite") then 11 else 5
		for nom, sens in { BrasG = 1, BrasD = -1, JambeG = -1, JambeD = 1 } do
			local membre = monstre:FindFirstChild(nom)
			local w = membre and membre:FindFirstChild("Soudure")
			if w then
				local bras = nom == "BrasG" or nom == "BrasD"
				local x = if nom:sub(-1) == "G" then -1 else 1
				local pivot = if bras then CFrame.new(1.6 * x, 2.3, 0) else CFrame.new(0.6 * x, -2.5, 0)
				local longueur = if bras then 3.2 else 1.5
				local leve = if bras and monstre:GetAttribute("Poursuite") then 1.3 else 0
				w.C0 = pivot * CFrame.Angles(leve + math.sin(t * rythme) * 0.5 * sens, 0, 0) * CFrame.new(0, -longueur, 0)
			end
		end
	end

	if t >= prochainLent then
		prochainLent = t + 0.1
		for _, neon in CollectionService:GetTagged("Clignote") do
			local allume = math.random() > 0.12
			neon.Material = if allume then Enum.Material.Neon else Enum.Material.SmoothPlastic
			local l = neon:FindFirstChildOfClass("PointLight")
			if l then
				l.Enabled = allume
			end
		end
		for _, joueur in Players:GetPlayers() do
			if joueur ~= moi then
				lampeAllie(joueur)
			end
		end
	end
end)
