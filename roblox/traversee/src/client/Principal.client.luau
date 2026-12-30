-- Course (élan, esquive), affichage, ambiance et boutique.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Textes = require(Shared:WaitForChild("Textes"))
local Style = require(script.Parent:WaitForChild("Style"))
local Annonce, Action = ReplicatedStorage:WaitForChild("Annonce"), ReplicatedStorage:WaitForChild("Action")
local moi = Players.LocalPlayer
local Interface = require(script.Parent:WaitForChild("Interface"))
local Effets = require(script.Parent:WaitForChild("Effets"))
local T, creer, texte = Textes.lire, Style.creer, Style.texte
local gui, annoncer = Interface.gui, Interface.annoncer
local camera = workspace.CurrentCamera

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

Interface.auClic(function()
	jouer("Clic", 0.6)
end)

-- Paillettes dorées qui tombent doucement autour de la caméra
local nuage = creer("Part", { Name = "Paillettes", Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, Transparency = 1, Size = Vector3.new(100, 1, 100) }, workspace)
creer("ParticleEmitter", { Rate = 45, Texture = "rbxasset://textures/particles/sparkles_main.dds", Lifetime = NumberRange.new(5, 7), Speed = NumberRange.new(4, 7), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(20, 20), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90), Size = NumberSequence.new(0.35), Color = ColorSequence.new(Color3.fromRGB(255, 222, 130), Color3.fromRGB(255, 150, 210)), LightEmission = 0.7, LightInfluence = 0 }, nuage)
------------------------------------------------ boutique
local panneau = creer("Frame", { Name = "Boutique", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(440, 330), BackgroundColor3 = Style.Encre, BackgroundTransparency = 0.06, BorderSizePixel = 0, Visible = false, ZIndex = 5 }, gui)
Style.arrondir(panneau, 14)
Style.contour(panneau, Style.Or, 3, 0)
Style.ampoules(panneau, 440, 7)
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
local boutonEsquive = creer("TextButton", { Name = "Esquive", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -116, 1, -34), Size = UDim2.fromOffset(104, 104), BackgroundColor3 = Style.Ivoire, Text = "", AutoButtonColor = false, Visible = false }, gui)
Style.arrondir(boutonEsquive, "rond")
Style.contour(boutonEsquive, Style.Ivoire, 4, 0)
-- Le bouton se remplit de bas en haut pendant la recharge
local GRIS = Color3.fromRGB(96, 104, 128)
local jauge = creer("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, GRIS), ColorSequenceKeypoint.new(0.499, GRIS), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 80, 150)), ColorSequenceKeypoint.new(1, Color3.fromRGB(210, 24, 110)) }) }, boutonEsquive)
local motEsquive = texte(boutonEsquive, { Name = "Mot", Size = UDim2.fromScale(1, 1), TextSize = 19, Font = Style.Titre })
Style.lisere(motEsquive, 2.5)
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
-- Quand un héros court, les autres coureurs attendent leur tour
local function enCourse()
	local phase = workspace:GetAttribute("Phase")
	return phase == "Course" or (phase == "Heros" and (role() == "Chasseur" or moi:GetAttribute("Heros") == true))
end
local function esquiver()
	local h, r = perso()
	local v = Config.Vitesse[role()]
	if not h or not r or not v or os.clock() < pret or etourdi() or not enCourse() then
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
local CORAIL, VERT = Style.Corail, Color3.fromRGB(150, 245, 140)
local piecesAvant = 0
local RECUS = {
	Lieu = function(nom)
		annoncer(T(nom), nil, Style.Or, 3)
		jouer("Trompette", 0.5)
	end,
	-- Les noms défilent de plus en plus lentement, puis s'arrêtent sur la personne tirée au sort
	Tirage = function(t)
		panneau.Visible = false
		piecesAvant = moi:GetAttribute("Pieces") or 0
		jouer("Tambour", 0.5)
		local debut, i = os.clock(), math.random(#t.noms)
		local duree = Config.Tirage - 0.3
		while os.clock() - debut < duree do
			i = i % #t.noms + 1
			annoncer(t.noms[i], T("Tirage"), Style.Ivoire, 2)
			jouer("Clic", 0.35, 1.3)
			task.wait(0.07 + 0.3 * ((os.clock() - debut) / duree) ^ 2)
		end
		sons.Tambour:Stop()
		annoncer(T("Designe", t.elu), nil, Style.Or, 2)
		jouer("Sifflet", 0.6)
	end,
	Role = function(r)
		annoncer(T("TonRole" .. r), T("Aide" .. r), if r == "Chasseur" then CORAIL else Style.Ivoire, 2.6)
	end,
	Courez = function()
		annoncer(T("Courez"), nil, Style.Or, 1.3)
		jouer("Sifflet", 0.8)
	end,
	Choisi = function(nom)
		if nom == moi.Name then
			panneau.Visible = false
		else
			annoncer(T("Choix", nom), T("ATonTour"), Style.Or, 3)
		end
		jouer("Tambour", 0.45)
	end,
	Decision = function(d)
		if sons.Tambour then
			sons.Tambour:Stop()
		end
		local heros = d.choix == "Heros"
		annoncer(T(if heros then "EstHeros" else "EstPoulet", d.nom), T(if heros then "SeulFace" else "EnMemeTemps"), if heros then Style.Or else Style.Ivoire, 2.8)
		jouer(if heros then "Heros" else "Touche", 0.6, if heros then 1 else 1.7)
	end,
	HerosPasse = function(nom)
		annoncer(T("HerosPasse"), if moi.Name == nom then "+" .. T("Pieces", Config.Gains.Traversee + Config.Gains.Heros) else T("AVous"), VERT, 2.6)
		jouer("Foule", 0.6)
		Effets.bouquet(3)
	end,
	HerosPris = function()
		annoncer(T("HerosPris"), T("AVous"), CORAIL, 2.6)
	end,
	Demi = function()
		annoncer(T("Traversee", 2), T("Demi"), nil, 2.4)
	end,
	Derniere = function()
		annoncer(T("Traversee", 3), T("Derniere"), nil, 2.4)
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
	Impact = function(pos)
		local _, r = perso()
		local d = if r then (r.Position - pos).Magnitude else 999
		Effets.impact(pos, if d < 8 then 1.6 elseif d < 45 then 0.35 else 0)
		if d >= 8 and d < 90 then
			jouer("Touche", 0.35 * (1 - d / 90), 0.9)
		end
	end,
	Bilan = function(b)
		Interface.bilan(b, math.max(0, (moi:GetAttribute("Pieces") or 0) - piecesAvant), camera.ViewportSize)
		jouer("Victoire", 0.7)
		if #b.survivants > 0 then
			Effets.confettis(gui)
			Effets.bouquet(6)
			jouer("Feu", 0.5)
		end
	end,
}
Annonce.OnClientEvent:Connect(function(cle, valeur)
	if RECUS[cle] then
		RECUS[cle](valeur)
	end
end)

------------------------------------------------ chaque image
local phaseVue, secondeVue, avantMinuit
RunService.RenderStepped:Connect(function(dt)
	local h, r = perso()
	local phase, monRole = workspace:GetAttribute("Phase"), role()
	local reste = math.max(0, (workspace:GetAttribute("Fin") or 0) - workspace:GetServerTimeNow())
	local n = workspace:GetAttribute("Traversee") or 0
	local lieu, t = workspace:GetAttribute("Lieu"), os.clock()
	Interface.score(n, phase, reste, workspace:GetAttribute("Coureurs") or 0, workspace:GetAttribute("Chasseurs") or 0, if n > 0 then T("Traversee", n .. " / " .. Config.Traversees) elseif phase == "Vote" or phase == "Attente" then Interface.rebours(os.date("*t")) else (if lieu then T(lieu) else ""))
	Interface.vote(phase == "Vote" and not panneau.Visible, camera.ViewportSize, t)
	Effets.arrivee(enCourse() and monRole == "Coureur" and not moi:GetAttribute("Arrive"), if n % 2 == 1 then 1 else -1, t)
	Effets.poussiere(t)
	Effets.flotter(lieu, t)
	Effets.artifice(t)
	-- Minuit chez le joueur : dix, neuf, huit… puis le bouquet, même en pleine course
	local s, annee = Interface.minuit(os.date("*t"))
	if s ~= avantMinuit then
		if s >= 1 and s <= 10 then
			Interface.decompte(s)
			jouer("Clic", 0.8, 0.9)
		elseif s == 0 and avantMinuit then
			annoncer(T("BonneAnnee", annee), nil, Style.Or, 6)
			Effets.confettis(gui)
			Effets.bouquet(16)
			jouer("Minuit", 0.8)
			jouer("Feu", 0.6)
		end
		avantMinuit = s
	end
	local seconde = if phase == "Depart" then math.ceil(reste) else 0
	if seconde ~= secondeVue then
		secondeVue = seconde
		if seconde >= 1 and seconde <= 3 then
			Interface.decompte(seconde)
			jouer("Clic", 0.8, 1.5 - seconde * 0.15)
		end
	end
	Interface.clignoter(t)
	Interface.question(phase == "Decision" and workspace:GetAttribute("Choisi") == moi.Name, camera.ViewportSize)
	nuage.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, 26, 0))
	boutonBoutique.Visible = phase == "Attente" or phase == "Vote" or phase == "Resultats" or monRole == "Attente"
	solde.Visible = boutonBoutique.Visible
	ajuste.Scale = math.clamp((camera.ViewportSize.Y - 90) / 330, 0.6, 1.2)
	if phase ~= phaseVue then
		phaseVue = phase
		if phase ~= "Resultats" then
			Interface.fermerBilan()
		end
		if phase == "Course" or phase == "Heros" then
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
	boutonEsquive.Visible = v ~= nil and enCourse()
	motEsquive.Text = T(if monRole == "Chasseur" then "Bond" else "Esquive")
	jauge.Offset = Vector2.new(0, if v and t < pret then (pret - t) / v.recharge - 0.5 else -0.5)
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
		if etourdi() or (phase ~= "Course" and phase ~= "Heros" and monRole == "Chasseur") then
			vitesse, elan = 0, 0
		elseif os.clock() < finEsquive then
			r.AssemblyLinearVelocity = dirEsquive * v.esquive + Vector3.new(0, if monRole == "Chasseur" then 10 else 2, 0)
		end
	end
	h.WalkSpeed = vitesse
	Effets.secouer(h, dt)
	camera.FieldOfView += (70 + (if v then elan * 12 else 0) + (if os.clock() < finEsquive then 8 else 0) - camera.FieldOfView) * math.min(1, dt * 6)
end)
