-- Course (élan, esquive), affichage, ambiance et boutique.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Textes = require(Shared:WaitForChild("Textes"))
local Style = require(script.Parent:WaitForChild("Style"))
local Annonce, Action = ReplicatedStorage:WaitForChild("Annonce"), ReplicatedStorage:WaitForChild("Action")
local moi = Players.LocalPlayer
Textes.Langue = Textes.depuisLocale(moi.LocaleId)
local T, creer, texte = Textes.lire, Style.creer, Style.texte
local camera = workspace.CurrentCamera

local function animer(o, duree, props)
	TweenService:Create(o, TweenInfo.new(duree, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end
local sons = {}
local function jouer(nom, volume, vitesse, boucle)
	local s = sons[nom]
	if not s then
		s = creer("Sound", { Name = nom, SoundId = "rbxassetid://" .. Config.Sons[nom], Looped = boucle or false }, SoundService)
		sons[nom] = s
	end
	s.Volume, s.PlaybackSpeed = volume, vitesse or 1
	if not (boucle and s.IsPlaying) then
		s:Play()
	end
	return s
end

------------------------------------------------ affichage
local gui = creer("ScreenGui", { Name = "Traversee", ResetOnSpawn = false, IgnoreGuiInset = true }, moi:WaitForChild("PlayerGui"))
local barre = creer("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(330, 58), BackgroundColor3 = Style.Nuit, BackgroundTransparency = 0.25, BorderSizePixel = 0 }, gui)
Style.arrondir(barre, 12)
Style.contour(barre, Style.Or, 1.4, 0.5)
local etape = texte(barre, { Name = "Etape", Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, 0, 0, 18), TextSize = 14, TextColor3 = Style.Or })
local chrono = texte(barre, { Name = "Chrono", Position = UDim2.fromOffset(110, 22), Size = UDim2.new(1, -220, 0, 32), TextSize = 30, Font = Style.Titre })
local nbCoureurs = texte(barre, { Position = UDim2.fromOffset(14, 24), Size = UDim2.fromOffset(90, 26), TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left })
local nbChasseurs = texte(barre, { Position = UDim2.new(1, -104, 0, 24), Size = UDim2.fromOffset(90, 26), TextSize = 20, TextXAlignment = Enum.TextXAlignment.Right })
local grand = texte(gui, { Name = "Grand", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.new(0.92, 0, 0, 70), TextSize = 54, Font = Style.Titre, TextTransparency = 1, TextStrokeTransparency = 1, TextScaled = true })
creer("UITextSizeConstraint", { MaxTextSize = 58 }, grand)
local sous = texte(gui, { Name = "Sous", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.3, 50), Size = UDim2.new(0.86, 0, 0, 44), TextSize = 20, TextWrapped = true, TextTransparency = 1, TextStrokeTransparency = 1 })
-- Neige : un nuage de flocons suit la caméra, seulement sur la banquise
local nuage = creer("Part", { Name = "Neige", Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, Transparency = 1, Size = Vector3.new(110, 1, 110) }, workspace)
local flocons = creer("ParticleEmitter", { Enabled = false, Rate = 260, Lifetime = NumberRange.new(5, 7), Speed = NumberRange.new(7, 11), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(14, 14), Size = NumberSequence.new(0.16), Color = ColorSequence.new(Color3.new(1, 1, 1)), LightInfluence = 1, WindAffectsDrag = true, Drag = 0.4 }, nuage)
-- Vote : trois grandes cartes à toucher
local bulletin = creer("Frame", { Name = "Vote", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56), Size = UDim2.fromOffset(500, 170), BackgroundTransparency = 1, Visible = false }, gui)
texte(bulletin, { Name = "Titre", Size = UDim2.new(1, 0, 0, 28), TextSize = 24, Font = Style.Titre, Text = T("Vote"), TextStrokeTransparency = 0.3 })
local vignettes, monVote = {}, nil
for i = 1, 3 do
	local b = creer("TextButton", { Name = "Carte" .. i, Position = UDim2.fromOffset((i - 1) * 170, 38), Size = UDim2.fromOffset(160, 128), Text = "", AutoButtonColor = true, BackgroundColor3 = Style.Ivoire, BorderSizePixel = 0 }, bulletin)
	Style.arrondir(b, 16)
	local trait = Style.contour(b, Style.Ivoire, 3, 0)
	local degrade = creer("UIGradient", { Rotation = 90 }, b)
	local image = texte(b, { Name = "Image", Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 54), TextSize = 46 })
	local nom = texte(b, { Name = "Nom", Position = UDim2.fromOffset(4, 64), Size = UDim2.new(1, -8, 0, 26), TextSize = 17, Font = Style.Titre, TextStrokeTransparency = 0.3 })
	local compte = texte(b, { Name = "Voix", Position = UDim2.fromOffset(0, 92), Size = UDim2.new(1, 0, 0, 30), TextSize = 20, Font = Style.Titre, TextStrokeTransparency = 0.3 })
	b.Activated:Connect(function()
		monVote = i
		jouer("Clic", 0.6)
		ReplicatedStorage.Vote:FireServer(i)
	end)
	vignettes[i] = { trait = trait, degrade = degrade, image = image, nom = nom, compte = compte }
end
local function afficherVote(phase)
	bulletin.Visible = phase == "Vote" and not gui.Boutique.Visible
	if phase ~= "Vote" then
		monVote = nil
		return
	end
	local noms, voix = string.split(workspace:GetAttribute("Choix") or "", ","), string.split(workspace:GetAttribute("Voix") or "", ",")
	for i, v in vignettes do
		local c = Config.Vignettes[noms[i]]
		if c then
			v.degrade.Color = ColorSequence.new(c[2], c[3])
			v.image.Text, v.nom.Text, v.compte.Text = c[1], T(noms[i]), "👍 " .. (voix[i] or 0)
			v.trait.Color, v.trait.Thickness = if monVote == i then Style.Or else Style.Ivoire, if monVote == i then 6 else 3
		end
	end
end
local fil = 0
local function annoncer(titre, detail, couleur, duree)
	fil += 1
	local n = fil
	grand.Text, sous.Text, grand.TextColor3 = titre, detail or "", couleur or Style.Ivoire
	for _, o in { grand, sous } do
		o.TextTransparency, o.TextStrokeTransparency = 0, 0.4
	end
	task.delay(duree or 2.4, function()
		if n == fil then
			animer(grand, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
			animer(sous, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
		end
	end)
end

------------------------------------------------ boutique
local panneau = creer("Frame", { Name = "Boutique", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(440, 330), BackgroundColor3 = Style.Nuit, BackgroundTransparency = 0.05, BorderSizePixel = 0, Visible = false, ZIndex = 5 }, gui)
Style.arrondir(panneau, 14)
Style.contour(panneau, Style.Or, 1.4, 0.5)
local ajuste = creer("UIScale", {}, panneau)
texte(panneau, { Position = UDim2.fromOffset(20, 12), Size = UDim2.fromOffset(200, 34), TextSize = 28, Font = Style.Titre, Text = T("Boutique"), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6 })
local bourse = texte(panneau, { Position = UDim2.new(1, -230, 0, 14), Size = UDim2.fromOffset(160, 30), TextSize = 17, TextColor3 = Style.Or, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 6 })
Style.bouton(panneau, { Position = UDim2.new(1, -58, 0, 10), Size = UDim2.fromOffset(44, 38), Text = "×", ZIndex = 6 }, false, function()
	panneau.Visible = false
end)
local lignes = {}
for i, t in Config.Trainees do
	local y = 56 + (i - 1) * 44
	local pastille = creer("Frame", { Position = UDim2.fromOffset(20, y + 8), Size = UDim2.fromOffset(40, 22), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 6 }, panneau)
	Style.arrondir(pastille, "rond")
	local points = {}
	for k, c in t.couleurs do
		table.insert(points, ColorSequenceKeypoint.new((k - 1) / (#t.couleurs - 1), c))
	end
	creer("UIGradient", { Color = ColorSequence.new(points) }, pastille)
	texte(panneau, { Position = UDim2.fromOffset(74, y), Size = UDim2.fromOffset(200, 38), TextSize = 18, Text = T(t.id), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6 })
	lignes[t.id] = Style.bouton(panneau, { Name = t.id, Position = UDim2.new(1, -164, 0, y), Size = UDim2.fromOffset(144, 38), TextSize = 18, ZIndex = 6 }, false, function()
		jouer("Clic", 0.6)
		Action:FireServer(t.id)
	end)
end
local boutonBoutique = Style.bouton(gui, { Name = "OuvrirBoutique", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.42, 0), Size = UDim2.fromOffset(118, 44), TextSize = 20, Text = T("Boutique") }, false, function()
	panneau.Visible = not panneau.Visible
end)
local solde = texte(gui, { Name = "Solde", Position = UDim2.new(0, 14, 0.42, 26), Size = UDim2.fromOffset(118, 24), TextSize = 16, TextColor3 = Style.Or, TextStrokeTransparency = 0.5 })
local function actualiserBoutique()
	local pieces = moi:GetAttribute("Pieces") or 0
	solde.Text = T("Pieces", pieces)
	bourse.Text = solde.Text
	local possede, portee = "," .. (moi:GetAttribute("Possede") or "") .. ",", moi:GetAttribute("Trainee")
	for _, t in Config.Trainees do
		local b, aMoi = lignes[t.id], string.find(possede, "," .. t.id .. ",", 1, true) ~= nil
		b.Text = if portee == t.id then T("Equipee") elseif aMoi then T("Equiper") else T("Pieces", t.prix)
		b.TextTransparency = if aMoi or pieces >= t.prix then 0 else 0.55
		b.BackgroundColor3 = if portee == t.id then Style.Sang else Style.Nuit
	end
end
moi.AttributeChanged:Connect(actualiserBoutique)
actualiserBoutique()

------------------------------------------------ course : élan et esquive
local boutonEsquive = creer("TextButton", { Name = "Esquive", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -116, 1, -34), Size = UDim2.fromOffset(104, 104), BackgroundColor3 = Style.Sang, BackgroundTransparency = 0.12, Text = "", AutoButtonColor = false, Visible = false }, gui)
Style.arrondir(boutonEsquive, "rond")
Style.contour(boutonEsquive, Style.Ivoire, 3, 0.1)
local motEsquive = texte(boutonEsquive, { Size = UDim2.fromScale(1, 1), TextSize = 15 })
local elan, derniereDir, finEsquive, pret, dirEsquive = 0, Vector3.zero, 0, 0, Vector3.zero
local plat = Vector3.new(1, 0, 1)
local function role()
	return moi:GetAttribute("Role") or "Attente"
end
local function perso()
	local c = moi.Character
	return c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
end
local function etourdi()
	return (moi:GetAttribute("Etourdi") or 0) > workspace:GetServerTimeNow()
end
local function esquiver()
	local h, r = perso()
	local v = Config.Vitesse[role()]
	if not h or not r or not v or os.clock() < pret or etourdi() or workspace:GetAttribute("Phase") ~= "Course" then
		return
	end
	local avant = camera.CFrame.LookVector * plat
	avant = if avant.Magnitude > 0.01 then avant.Unit else Vector3.new(0, 0, -1)
	local droite = Vector3.new(-avant.Z, 0, avant.X)
	if role() == "Chasseur" then -- bond vers l'avant
		dirEsquive = if h.MoveDirection.Magnitude > 0.1 then h.MoveDirection.Unit else avant
	else -- pas de côté, du côté où l'on penche
		local penche = h.MoveDirection:Dot(droite)
		dirEsquive = droite * (if math.abs(penche) > 0.15 then math.sign(penche) elseif math.random() < 0.5 then -1 else 1)
	end
	pret, finEsquive = os.clock() + v.recharge, os.clock() + v.duree
	jouer("Elan", 0.7)
end
boutonEsquive.InputBegan:Connect(function(e)
	if e.UserInputType == Enum.UserInputType.Touch or e.UserInputType == Enum.UserInputType.MouseButton1 then
		esquiver()
	end
end)
UserInputService.InputBegan:Connect(function(e, pris)
	if not pris and (e.KeyCode == Enum.KeyCode.Q or e.KeyCode == Enum.KeyCode.LeftShift or e.KeyCode == Enum.KeyCode.ButtonX) then
		esquiver()
	end
end)

------------------------------------------------ annonces du serveur
local CORAIL, VERT = Color3.fromRGB(255, 140, 90), Color3.fromRGB(150, 245, 140)
local RECUS = {
	Lieu = function(nom)
		annoncer(T(nom), nil, Style.Or, 3)
		jouer("Foule", 0.4)
	end,
	-- Les noms défilent de plus en plus lentement, puis s'arrêtent sur la personne tirée au sort
	Tirage = function(t)
		panneau.Visible = false
		local debut, i = os.clock(), math.random(#t.noms)
		local duree = Config.Tirage - 0.3
		while os.clock() - debut < duree do
			i = i % #t.noms + 1
			annoncer(t.noms[i], T("Tirage"), Style.Ivoire, 2)
			jouer("Clic", 0.35, 1.3)
			task.wait(0.07 + 0.3 * ((os.clock() - debut) / duree) ^ 2)
		end
		annoncer(T("Designe", t.elu), nil, Style.Or, 2)
		jouer("Sifflet", 0.6)
	end,
	Role = function(r)
		annoncer(T("TonRole" .. r), T("Aide" .. r), if r == "Chasseur" then CORAIL else Style.Ivoire, 4)
	end,
	Courez = function()
		annoncer(T("Courez"), nil, Style.Or, 1.3)
		jouer("Sifflet", 0.8)
	end,
	Demi = function()
		annoncer(T("Traversee", 2), T("Demi"), nil, 3.6)
	end,
	Derniere = function()
		annoncer(T("Traversee", 3), T("Derniere"), nil, 3.6)
	end,
	Sauve = function()
		annoncer(T("Sauve"), "+" .. T("Pieces", Config.Gains.Traversee), VERT, 1.8)
		jouer("Foule", 0.5)
	end,
	Attrape = function()
		annoncer(T("Attrape"), T("AideAttrape"), CORAIL, 3)
		jouer("Touche", 0.7)
	end,
	Touche = function(nom)
		annoncer(T("Touche", nom), "+" .. T("Pieces", Config.Gains.Capture), VERT, 1.5)
		jouer("Touche", 0.6, 1.15)
	end,
	Dernier = function()
		annoncer(T("Dernier"), nil, Style.Or, 2.4)
	end,
	GagneCoureurs = function(noms)
		annoncer(T("GagneCoureurs"), T("Survivants", noms), VERT, 6)
		jouer("Victoire", 0.7)
	end,
	GagneChasseurs = function()
		annoncer(T("GagneChasseurs"), nil, CORAIL, 6)
		jouer("Victoire", 0.7)
	end,
}
Annonce.OnClientEvent:Connect(function(cle, valeur)
	if RECUS[cle] then
		RECUS[cle](valeur)
	end
end)

------------------------------------------------ chaque image
jouer("Oiseaux", 0.3, 1, true)
local phaseVue
RunService.RenderStepped:Connect(function(dt)
	local h, r = perso()
	local phase, monRole = workspace:GetAttribute("Phase"), role()
	local reste = math.max(0, (workspace:GetAttribute("Fin") or 0) - workspace:GetServerTimeNow())
	local n = workspace:GetAttribute("Traversee") or 0
	-- Barre du haut
	chrono.Text = string.format("%d:%02d", math.floor(math.ceil(reste) / 60), math.ceil(reste) % 60)
	chrono.TextColor3 = if phase == "Course" and reste < 10 then CORAIL else Style.Ivoire
	local lieu = workspace:GetAttribute("Lieu")
	afficherVote(phase)
	flocons.Enabled = lieu == "Banquise"
	nuage.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, 26, 0))
	etape.Text = if n > 0 then T("Traversee", n .. " / " .. Config.Traversees) elseif phase == "Vote" then T("Vote") else T("Attente") .. (if lieu then " · " .. T(lieu) else "")
	nbCoureurs.Text = if n > 0 then "🏃 " .. (workspace:GetAttribute("Coureurs") or 0) else ""
	nbChasseurs.Text = if n > 0 then (workspace:GetAttribute("Chasseurs") or 0) .. " ✋" else ""
	boutonBoutique.Visible = phase == "Attente" or phase == "Vote" or phase == "Resultats" or monRole == "Attente"
	solde.Visible = boutonBoutique.Visible
	ajuste.Scale = math.clamp((camera.ViewportSize.Y - 90) / 330, 0.6, 1.2)
	if phase ~= phaseVue then
		phaseVue = phase
		if phase == "Course" then
			jouer("Course", 0.4, 1, true)
		elseif sons.Course then
			sons.Course:Stop()
		end
		if phase == "Attente" or phase == "Vote" then
			jouer("Attente", 0.35, 1, true)
		elseif sons.Attente then
			sons.Attente:Stop()
		end
	end
	-- Élan : on accélère en ligne droite, on casse sa vitesse en changeant brusquement de direction
	local v = Config.Vitesse[monRole]
	boutonEsquive.Visible = v ~= nil and phase == "Course"
	motEsquive.Text = if os.clock() < pret then string.format("%.1f", pret - os.clock()) else T(if monRole == "Chasseur" then "Bond" else "Esquive")
	boutonEsquive.BackgroundTransparency = if os.clock() < pret then 0.6 else 0.12
	if not h or not r then
		return
	end
	local vitesse = 16
	if v then
		local dir = h.MoveDirection
		if dir.Magnitude > 0.1 then
			if derniereDir:Dot(dir.Unit) < 0.4 then
				elan *= 0.4
			end
			elan = math.min(1, elan + dt / v.elan)
			derniereDir = dir.Unit
		else
			elan = math.max(0, elan - dt * 3)
		end
		vitesse = v.depart + (v.max - v.depart) * elan
		if etourdi() or ((phase == "Depart" or phase == "Tirage") and monRole == "Chasseur") then
			vitesse, elan = 0, 0
		elseif os.clock() < finEsquive then
			r.AssemblyLinearVelocity = dirEsquive * v.esquive + Vector3.new(0, if monRole == "Chasseur" then 10 else 2, 0)
		end
	end
	h.WalkSpeed = vitesse
	camera.FieldOfView += (70 + (if v then elan * 12 else 0) + (if os.clock() < finEsquive then 8 else 0) - camera.FieldOfView) * math.min(1, dt * 6)
end)
