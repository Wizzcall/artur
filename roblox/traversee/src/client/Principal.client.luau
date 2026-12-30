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
local Inventions = require(Shared:WaitForChild("Inventions"))
local Interface = require(script.Parent:WaitForChild("Interface"))
local Effets = require(script.Parent:WaitForChild("Effets"))
local T, creer, texte = Textes.lire, Style.creer, Style.texte
local SonsArmes = require(script.Parent:WaitForChild("SonsArmes"))
local Final = require(script.Parent:WaitForChild("Final"))
local gui, annoncer = Interface.gui, Interface.annoncer
local camera = workspace.CurrentCamera

local auLobby = true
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

-- Flocons qui tombent doucement autour de la caméra
local nuage = creer("Part", { Name = "Neige", Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, Transparency = 1, Size = Vector3.new(100, 1, 100) }, workspace)
creer("ParticleEmitter", { Rate = 60, Texture = "rbxasset://textures/particles/sparkles_main.dds", Lifetime = NumberRange.new(5, 7), Speed = NumberRange.new(4, 7), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(20, 20), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90), Size = NumberSequence.new(0.35), Color = ColorSequence.new(Color3.fromRGB(250, 252, 255)), LightEmission = 0.3, LightInfluence = 0.6 }, nuage)
------------------------------------------------ boutique
local Missions = require(script.Parent:WaitForChild("Missions"))
local Boutique = require(script.Parent:WaitForChild("Boutique"))
local panneau = Boutique.panneau
Boutique.auClic(function()
	jouer("Clic", 0.6)
end)
local EcranRoue = require(script.Parent:WaitForChild("EcranRoue"))
local Lobby = require(script.Parent:WaitForChild("Lobby"))
local versServeur = ReplicatedStorage:WaitForChild("Lobby")
local menu = creer("Frame", { Name = "Menu", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.47, 0), Size = UDim2.fromOffset(170, 196), BackgroundTransparency = 1 }, gui)
local function ouvrirRoue()
	jouer("Clic", 0.6)
	Boutique.ouvrir(false)
	EcranRoue.ouvrir(true)
end
Boutique.versRoue = ouvrirRoue
local tuileBoutique = Style.tuile(menu, "OuvrirBoutique", 0, 0, string.upper(T("Boutique")), function()
	jouer("Clic", 0.6)
	Boutique.ouvrir(not panneau.Visible)
end)
Style.anime(tuileBoutique, "Coffre", 66, UDim2.new(0.5, 0, 0, 22), 5)
local pastille = Style.alerte(tuileBoutique)
local tuileRoue = Style.tuile(menu, "OuvrirRoue", 88, 0, T("MotRoue"), ouvrirRoue)
local petiteRoue = Style.image(tuileRoue, "Roue", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 24), Size = UDim2.fromOffset(56, 56), ZIndex = 3 })
local pastilleRoue = Style.alerte(tuileRoue)
local tuileRegarder = Style.tuile(menu, "Regarder", 0, 80, T("MotRegarder"), function()
	jouer("Clic", 0.6)
	if not Lobby.regarder(true) and (workspace:GetAttribute("Traversee") or 0) == 0 then
		annoncer(T("RienAVoir"), nil, nil, 1.6)
	end
end)
Style.anime(tuileRegarder, "LongueVue", 70, UDim2.new(0.5, 0, 0, 24), 5)
local tuilePause, motPause = Style.tuile(menu, "Pause", 88, 80, T("MotPause"), function()
	jouer("Clic", 0.6)
	versServeur:FireServer("Pause")
end)
Style.anime(tuilePause, "Sablier", 62, UDim2.new(0.5, 0, 0, 22), 5)
local solde = Style.porteMonnaie(menu, "Solde", { Position = UDim2.fromOffset(0, 160), Size = UDim2.fromOffset(98, 34) })
local fragments = Style.porteMonnaie(menu, "Fragments", { Position = UDim2.fromOffset(102, 160), Size = UDim2.fromOffset(66, 34) }, true)
-- Pendant la course, la même bourse en haut à gauche : elle bat à chaque pièce ramassée
local enPiste = creer("Frame", { Name = "Bourses", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.17, 0), Size = UDim2.fromOffset(170, 34), BackgroundTransparency = 1, Visible = false }, gui)
local soldePiste = Style.porteMonnaie(enPiste, "Solde", { Size = UDim2.fromOffset(98, 34) })
local fragmentsPiste = Style.porteMonnaie(enPiste, "Fragments", { Position = UDim2.fromOffset(102, 0), Size = UDim2.fromOffset(66, 34) }, true)
local battement = creer("UIScale", {}, enPiste)
-- Grand bouton pour entrer dans la partie déjà lancée
local function entrer()
	if (workspace:GetAttribute("Traversee") or 0) > 0 then
		Lobby.regarder(false)
		versServeur:FireServer("Rejoindre")
	elseif moi:GetAttribute("Pause") then
		versServeur:FireServer("Pause")
	else
		annoncer(T("Patience"), nil, nil, 1.6)
	end
end
local rejoindre = Style.bouton(gui, { Name = "Rejoindre", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -98), Size = UDim2.fromOffset(250, 54), BackgroundColor3 = Style.Bleu, Visible = false }, true, function()
	jouer("Clic", 0.6)
	entrer()
end)
Style.lisere(texte(rejoindre, { Name = "Mot", Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, 0, 0, 26), TextSize = 23, FontFace = Style.Titre, Text = T("Jouer") }), 2.5)
texte(rejoindre, { Name = "Aide", Position = UDim2.fromOffset(4, 30), Size = UDim2.new(1, -8, 0, 15), TextSize = 11, Text = T("EnCours") })
Lobby.actions = {
	Boutique = function()
		Boutique.ouvrir(true)
	end,
	Exclusifs = function()
		Boutique.ouvrir(true)
		Boutique.rayon("Exclusifs")
	end,
	Roue = ouvrirRoue,
	Jouer = entrer,
}
Missions.creer(gui, function(i)
	jouer("Clic", 0.6)
	versServeur:FireServer("Mission", i)
end, function()
	annoncer(T("Mission"), T("AideMission"), Style.Or, 2)
	jouer("Trompette", 0.4)
end)
-- Barre d'équipement : ce qu'on emporte, à changer d'un doigt avant la course
local equipement = creer("Frame", { Name = "Equipement", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(486, 74), BackgroundTransparency = 1 }, gui)
Style.lisere(texte(equipement, { Name = "Titre", Size = UDim2.new(1, 0, 0, 14), TextSize = 13, FontFace = Style.Titre, Text = string.upper(T("Equipement")), TextXAlignment = Enum.TextXAlignment.Left }), 2)
local cases = {}
for i, c in { { "Arme", "Epees", "SlotArme", Color3.fromRGB(196, 48, 52) }, { "Objet", "Objets", "SlotObjet", Color3.fromRGB(40, 142, 84) }, { "Ailes", "Ailes", "SlotAiles", Color3.fromRGB(196, 140, 52) } } do
	local b = creer("TextButton", { Name = c[1], Position = UDim2.fromOffset((i - 1) * 165, 18), Size = UDim2.fromOffset(156, 56), Text = "", AutoButtonColor = true, BackgroundColor3 = c[4], BorderSizePixel = 0 }, equipement)
	Style.arrondir(b, 10)
	Style.matiere(b, "Carte", c[4]:Lerp(Color3.fromRGB(40, 44, 56), 0.35), 0.16)
	local cadre = creer("Frame", { Name = "Cadre", Position = UDim2.fromOffset(7, 7), Size = UDim2.fromOffset(42, 42), BackgroundColor3 = c[4]:Lerp(Color3.new(0, 0, 0), 0.78), BorderSizePixel = 0, ClipsDescendants = true }, b)
	Style.arrondir(cadre, 6)
	Style.contour(cadre, Color3.new(0, 0, 0), 1, 0.4)
	local vue = creer("ViewportFrame", { Name = "Vue", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.1, 1.1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(200, 196, 214), LightColor = Color3.fromRGB(255, 250, 238), LightDirection = Vector3.new(0.5, -1, 1) }, cadre)
	local cam = creer("Camera", { FieldOfView = 30 }, vue)
	vue.CurrentCamera = cam
	local image = creer("ImageLabel", { Name = "Image", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit }, cadre)
	local gauche = Enum.TextXAlignment.Left
	texte(b, { Name = "Genre", Position = UDim2.fromOffset(57, 5), Size = UDim2.new(1, -60, 0, 13), TextSize = 11, FontFace = Style.Titre, TextColor3 = c[4]:Lerp(Style.Ivoire, 0.6), TextXAlignment = gauche, Text = T(c[3]) })
	local nom = texte(b, { Name = "Nom", Position = UDim2.fromOffset(57, 19), Size = UDim2.new(1, -60, 0, 17), TextSize = 13, FontFace = Style.Titre, TextXAlignment = gauche })
	local changer = texte(b, { Name = "Changer", Position = UDim2.fromOffset(57, 37), Size = UDim2.new(1, -60, 0, 13), TextSize = 11, TextColor3 = Color3.fromRGB(214, 216, 226), TextXAlignment = gauche })
	b.Activated:Connect(function()
		jouer("Clic", 0.6)
		Boutique.ouvrir(true)
		Boutique.rayon(c[2])
	end)
	cases[c[1]] = { vue = vue, cam = cam, image = image, nom = nom, changer = changer }
end
local function actualiserEquipement()
	for attribut, c in cases do
		local a = Config.porte(moi, attribut)
		c.nom.Text, c.changer.Text = if a then T(a.id) else "—", T(if a then "Changer" else "Choisir")
		if a and a.usages then
			local n = moi:GetAttribute("Stock" .. a.id) or 0
			c.changer.Text = "x" .. n .. "  ·  " .. T(if n > 0 then "Changer" else "Racheter")
			c.changer.TextColor3 = if n > 0 then Color3.fromRGB(214, 216, 226) else Style.Corail
		end
		c.vue.Visible = a ~= nil and a.invention == true
		c.image.Image = if a and a.image then "rbxthumb://type=Asset&id=" .. a.image .. "&w=150&h=150" else ""
		if c.vue.Visible then
			Inventions.exposer(a.id, c.vue, c.cam, 0)
		end
	end
end
local possedes = moi:GetAttribute("Possede")
local function actualiserSolde()
	if EcranRoue.tourne then -- la surprise d'abord
		return
	end
	local p = moi:GetAttribute("Possede")
	if p ~= possedes then
		possedes = p
		if panneau.Visible then -- un nouvel article !
			Effets.confettis(panneau)
			jouer("Trompette", 0.5)
		end
	end
	actualiserEquipement()
	solde.Text, fragments.Text = tostring(moi:GetAttribute("Pieces") or 0), tostring(moi:GetAttribute("Fragments") or 0)
	soldePiste.Text, fragmentsPiste.Text = solde.Text, fragments.Text
	Boutique.actualiser()
	pastille.Visible = Boutique.nouveaute
	pastilleRoue.Visible = EcranRoue.offert()
	EcranRoue.actualiser()
	Lobby.scores()
	motPause.Text = T(if moi:GetAttribute("Pause") then "MotReprendre" else "MotPause")
end
moi.AttributeChanged:Connect(actualiserSolde)
actualiserSolde()

------------------------------------------------ course : élan et esquive
local boutonEsquive = creer("TextButton", { Name = "Esquive", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -116, 1, -34), Size = UDim2.fromOffset(104, 104), BackgroundColor3 = Style.Ivoire, Text = "", AutoButtonColor = false, Visible = false }, gui)
Style.arrondir(boutonEsquive, "rond")
Style.image(boutonEsquive, "Anneau", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.1, 1.1) })
-- Le bouton se remplit de bas en haut pendant la recharge
local GRIS = Color3.fromRGB(44, 48, 60)
local jauge = creer("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, GRIS), ColorSequenceKeypoint.new(0.499, GRIS), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(52, 128, 214)), ColorSequenceKeypoint.new(1, Color3.fromRGB(14, 48, 104)) }) }, boutonEsquive)
local motEsquive = texte(boutonEsquive, { Name = "Mot", Position = UDim2.fromScale(0, 0.44), Size = UDim2.fromScale(1, 0.24), TextSize = 17, FontFace = Style.Titre, Text = T("Esquive"), ZIndex = 3 })
Style.lisere(motEsquive, 2.5)
local elan, derniereDir, finEsquive, dirEsquive = 0, Vector3.zero, 0, Vector3.zero
local Pouvoir = ReplicatedStorage:WaitForChild("Pouvoir")
local reserve, cote, roulis = Config.Esquive.reserve, 1, 0 -- esquives en réserve ; dernier côté ; caméra penchée
-- Trois barres d'or autour du mot : les esquives prêtes
local barres = {}
for k = 1, Config.Esquive.reserve do
	local fond = creer("Frame", { Name = "Reserve" .. k, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, (k - 2) * 24, 0.74, 0), Size = UDim2.fromOffset(20, 7), BackgroundColor3 = Color3.fromRGB(16, 20, 32), BorderSizePixel = 0, ZIndex = 2 }, boutonEsquive)
	Style.arrondir(fond, "rond")
	local plein = creer("Frame", { Name = "Plein", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Style.Or, BorderSizePixel = 0 }, fond)
	Style.arrondir(plein, "rond")
	barres[k] = plein
end
Style.image(boutonEsquive, "Fleches", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.32), Size = UDim2.fromScale(0.62, 0.62), ZIndex = 2 })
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
-- La commande brute du joueur (manche tactile, clavier, manette), pour glisser et esquiver juste
local commandes
task.spawn(function()
	pcall(function()
		commandes = require(moi:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 10)):GetControls()
	end)
end)
-- Direction demandée par le joueur, à plat, selon la caméra
local function demande()
	local v = commandes:GetMoveVector()
	if v.Magnitude < 0.05 then
		return Vector3.zero
	end
	local avant = camera.CFrame.LookVector * plat
	avant = if avant.Magnitude > 0.01 then avant.Unit else Vector3.new(0, 0, -1)
	local d = Vector3.new(-avant.Z, 0, avant.X) * v.X - avant * v.Z
	return if d.Magnitude > 1 then d.Unit else d
end
local function esquiver()
	local h, r = perso()
	local v = Config.Vitesse[role()]
	if not h or not r or not v or role() ~= "Coureur" or reserve < 1 or os.clock() < finEsquive or etourdi() or not enCourse() or moi:GetAttribute("Arrive") then
		return
	end
	-- Un crochet franc du côté où l'on penche, sans perdre l'avance : on glisse en diagonale
	local avant = camera.CFrame.LookVector * plat
	avant = if avant.Magnitude > 0.01 then avant.Unit else Vector3.new(0, 0, -1)
	local droite = Vector3.new(-avant.Z, 0, avant.X)
	local tenu = if commandes then demande() else h.MoveDirection
	local penche, devant = tenu:Dot(droite), tenu:Dot(avant)
	cote = if math.abs(penche) > 0.15 then math.sign(penche) else -cote -- tout droit : une fois à gauche, une fois à droite
	dirEsquive = (droite * cote + avant * math.clamp(devant, -0.6, 0.6)).Unit
	reserve -= 1
	finEsquive = os.clock() + v.duree
	Pouvoir:FireServer(if cote < 0 then "Gauche" else "Droite")
	roulis = -cote * 0.09
	jouer("Elan", 0.8, 1.15 + math.random() * 0.1)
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

------------------------------------------------ pouvoirs : l'épée frappe, les ailes s'envolent
pcall(function() -- pas de barre d'objets : l'épée est toujours en main
	game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)
local function rond(nom, taille, position, haut, bas)
	local b = creer("TextButton", { Name = nom, AnchorPoint = Vector2.new(1, 1), Position = position, Size = UDim2.fromOffset(taille, taille), BackgroundColor3 = Style.Ivoire, Text = "", AutoButtonColor = false, Visible = false }, gui)
	Style.arrondir(b, "rond")
	Style.image(b, "Anneau", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.12, 1.12) })
	local g = creer("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, GRIS), ColorSequenceKeypoint.new(0.499, GRIS), ColorSequenceKeypoint.new(0.5, haut), ColorSequenceKeypoint.new(1, bas) }) }, b)
	local image = creer("ImageLabel", { Name = "Image", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.74, 0.74), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit }, b)
	local vue = creer("ViewportFrame", { Name = "Vue", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.86, 0.86), BackgroundTransparency = 1, Ambient = Color3.fromRGB(200, 196, 214), LightColor = Color3.fromRGB(255, 250, 238), LightDirection = Vector3.new(0.5, -1, 1) }, b)
	local cam = creer("Camera", { FieldOfView = 30 }, vue)
	vue.CurrentCamera = cam
	local mot = texte(b, { Name = "Mot", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, 0, 0, 18), TextSize = 14, FontFace = Style.Titre, Text = T(nom), ZIndex = 2 })
	Style.lisere(mot, 2.5)
	return b, g, image, vue, mot, cam
end
local boutonCoup, jaugeCoup, _, vueCoup, _, camCoup = rond("Frapper", 104, UDim2.new(1, -116, 1, -34), Color3.fromRGB(176, 52, 44), Color3.fromRGB(82, 14, 18))
local boutonAiles, jaugeAiles, imageAiles = rond("Voler", 80, UDim2.new(1, -24, 1, -118), Color3.fromRGB(70, 128, 190), Color3.fromRGB(18, 48, 100))
local boutonObjet, jaugeObjet, _, vueObjet, motObjet, camObjet = rond("Objet", 84, UDim2.new(1, -234, 1, -44), Color3.fromRGB(48, 150, 96), Color3.fromRGB(10, 66, 40))
local boutonCri, jaugeCri, imageCri = rond("Rugir", 84, UDim2.new(1, -234, 1, -44), Color3.fromRGB(196, 92, 30), Color3.fromRGB(92, 26, 8))
imageCri.Visible = false
Style.objet(boutonCri, "Couronne", 62, UDim2.fromScale(0.5, 0.42), 2)
local pretCri = 0
local function rugir()
	if role() == "Chasseur" and enCourse() and not etourdi() and os.clock() > pretCri then
		pretCri = os.clock() + Config.Cri.recharge
		Pouvoir:FireServer("Cri")
	end
end
local boutonDanse, _, imageDanse = rond("Danser", 92, UDim2.new(1, -24, 1, -118), Color3.fromRGB(150, 60, 170), Color3.fromRGB(64, 18, 92))
local pretAiles = 0
local function danser()
	if auLobby and boutonDanse.Visible then
		versServeur:FireServer("Danser")
	end
end
local function resteCoup()
	return math.max(0, (moi:GetAttribute("Recharge") or 0) - workspace:GetServerTimeNow())
end
local function frapper()
	local h, r = perso()
	local arme = Config.porte(moi, "Arme")
	if not h or not r or not arme or role() ~= "Chasseur" or resteCoup() > 0 or etourdi() or not enCourse() then
		return
	end
	Pouvoir:FireServer()
	SonsArmes.frapper(arme.id, r.Position)
	-- Frapper, c'est se jeter en avant ; la Comète va plus loin
	dirEsquive = if h.MoveDirection.Magnitude > 0.1 then h.MoveDirection.Unit else (r.CFrame.LookVector * plat).Unit
	finEsquive = os.clock() + (arme.elan or 0.2)
	jouer("Elan", 0.6, 0.85)
end
local function voler()
	local h, r = perso()
	local ailes = Config.porte(moi, "Ailes")
	if not h or not r or not ailes or os.clock() < pretAiles or etourdi() or not enCourse() then
		return
	end
	pretAiles = os.clock() + ailes.recharge
	h:ChangeState(Enum.HumanoidStateType.Freefall)
	r.AssemblyLinearVelocity = r.AssemblyLinearVelocity * plat + Vector3.new(0, ailes.force, 0)
	jouer("Elan", 0.7, 0.7)
end
-- Attrapé avec un kit de soin en poche : quelques secondes pour s'en servir
local function soignable()
	return role() == "Chasseur" and moi:GetAttribute("ObjetEnJeu") == "Soin" and (moi:GetAttribute("Usages") or 0) > 0 and (moi:GetAttribute("Soignable") or 0) > workspace:GetServerTimeNow()
end
local function utiliser()
	if enCourse() and (soignable() or (role() == "Coureur" and not moi:GetAttribute("Arrive") and moi:GetAttribute("ObjetEnJeu") ~= "Soin" and (moi:GetAttribute("Usages") or 0) > 0)) then
		Pouvoir:FireServer("Objet")
		jouer("Elan", 0.7, 1.2)
	end
end
for b, action in { [boutonCoup] = frapper, [boutonAiles] = voler, [boutonObjet] = utiliser, [boutonDanse] = danser } do
	b.InputBegan:Connect(function(e)
		if e.UserInputType == Enum.UserInputType.Touch or e.UserInputType == Enum.UserInputType.MouseButton1 then
			action()
		end
	end)
end
boutonCri.InputBegan:Connect(function(e)
	if e.UserInputType == Enum.UserInputType.Touch or e.UserInputType == Enum.UserInputType.MouseButton1 then
		rugir()
	end
end)
UserInputService.InputBegan:Connect(function(e, pris)
	if pris then
		return
	end
	if e.UserInputType == Enum.UserInputType.MouseButton1 or e.KeyCode == Enum.KeyCode.E or e.KeyCode == Enum.KeyCode.ButtonR2 then
		frapper()
	elseif e.KeyCode == Enum.KeyCode.Q or e.KeyCode == Enum.KeyCode.ButtonX then
		rugir()
	elseif e.KeyCode == Enum.KeyCode.F or e.KeyCode == Enum.KeyCode.ButtonY then
		voler()
	elseif e.KeyCode == Enum.KeyCode.R or e.KeyCode == Enum.KeyCode.ButtonL1 then
		utiliser()
	elseif e.KeyCode == Enum.KeyCode.G or e.KeyCode == Enum.KeyCode.ButtonB then
		danser()
	end
end)
local function montrerPouvoirs()
	local arme, ailes, objet = Config.porte(moi, "Arme"), Config.porte(moi, "Ailes"), Config.porte(moi, "Objet", "ObjetEnJeu")
	local libre = enCourse() and not moi:GetAttribute("Arrive")
	boutonCoup.Visible, boutonAiles.Visible = libre and arme ~= nil and role() == "Chasseur", libre and ailes ~= nil
	imageAiles.Image = if ailes then "rbxthumb://type=Asset&id=" .. ailes.image .. "&w=150&h=150" else ""
	if arme then
		Inventions.exposer(arme.id, vueCoup, camCoup, 0)
	end
	boutonCri.Visible = libre and role() == "Chasseur"
	jaugeCri.Offset = Vector2.new(0, math.max(0, pretCri - os.clock()) / Config.Cri.recharge - 0.5)
	-- Le kit de soin s'allume quand on se fait toucher ; les autres objets servent en courant
	local soin = soignable()
	boutonCri.Visible = boutonCri.Visible and not soin -- le kit de soin prend sa place
	boutonObjet.Visible = libre and objet ~= nil and (soin or role() == "Coureur")
	if objet then
		local restent = moi:GetAttribute("Usages") or 0
		Inventions.exposer(objet.id, vueObjet, camObjet, 0)
		motObjet.Text = if soin then T("Soigner") elseif objet.id == "Soin" then "" else T("Objet") .. " x" .. restent
		jaugeObjet.Offset = Vector2.new(0, if soin or (objet.id ~= "Soin" and restent > 0) then -0.5 else 0.5)
		local t = if soin then 104 + math.sin(os.clock() * 9) * 8 else 84
		boutonObjet.Size = UDim2.fromOffset(t, t)
	end
	jaugeCoup.Offset = Vector2.new(0, if arme then math.min(1, resteCoup() / arme.recharge) - 0.5 else -0.5)
	jaugeAiles.Offset = Vector2.new(0, if ailes then math.max(0, pretAiles - os.clock()) / ailes.recharge - 0.5 else -0.5)
end

------------------------------------------------ annonces du serveur
local CORAIL, VERT, VIOLET = Style.Corail, Color3.fromRGB(150, 245, 140), Color3.fromRGB(222, 160, 255)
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
		annoncer(T("HerosPasse"), if moi.Name == nom then "+" .. T("Pieces", Config.Gains.Traversee + Config.Gains.Heros) .. "  +1 " .. T("Fragment") else T("AVous"), VERT, 2.6)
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
		local kit = moi:GetAttribute("ObjetEnJeu") == "Soin" and (moi:GetAttribute("Usages") or 0) > 0 and (moi:GetAttribute("Soignable") or 0) > workspace:GetServerTimeNow()
		annoncer(T("Attrape"), T(if kit then "AideSoigner" else "AideAttrape"), CORAIL, 3)
		jouer("Touche", 0.7)
	end,
	Touche = function(v)
		annoncer(T("Touche", v[1]), "+" .. T("Pieces", v[2]), VERT, 1.5)
		jouer("Touche", 0.6, 1.15)
	end,
	Dernier = function()
		annoncer(T("Dernier"), nil, Style.Or, 2.4)
	end,
	Bloque = function()
		annoncer(T("Bloque"), nil, CORAIL, 1.4)
		jouer("Touche", 0.6, 0.8)
	end,
	CoupReussi = function(n)
		annoncer(T("CoupReussi", n), nil, VERT, 1.2)
		SonsArmes.impact()
		jouer("Touche", 0.6, 1.3)
	end,
	Esquive = function(e)
		Effets.plonger(e.qui, e.cote)
		local m = workspace:FindFirstChild(e.qui)
		if m then
			Effets.silhouettes(m, if e.qui == moi.Name then Color3.fromRGB(255, 214, 120) else Color3.fromRGB(150, 200, 255))
		end
	end,
	Cri = function(c)
		local _, r = perso()
		local d = if r then (r.Position - c.pos).Magnitude else 999
		Effets.coup(c.pos, Config.Cri.rayon, Color3.fromRGB(255, 70, 50))
		if d < 120 then
			jouer("Cri", 0.9 * (1 - d / 130), 0.9)
			Effets.impact(c.pos, if d < 40 then 0.8 else 0)
		end
	end,
	Chute = function(c)
		Effets.tomber(c.qui, c.duree, c.sens)
	end,
	Parfaite = function(v)
		annoncer(T("Parfaite"), T("Serie", v.n, v.pieces), Style.Or, 1.1)
		SonsArmes.ramasser("Piece", 1 + v.n * 0.08)
		battement.Scale = 1.18
		Interface.animer(battement, 0.3, { Scale = 1 }, Enum.EasingStyle.Quint)
		elan = 1 -- récompense : on repart à pleine vitesse
	end,
	Trebuche = function()
		annoncer(T("Trebuche"), nil, CORAIL, 1)
		jouer("Touche", 0.5, 0.8)
	end,
	Prise = function(v)
		Interface.prise(v[1], v[2])
	end,
	Mission = function(v)
		annoncer("+" .. T("Pieces", v[1]), if v[2] > 0 then "+" .. v[2] .. " " .. T("Fragment") else nil, Style.Or, 2)
		jouer("Trompette", 0.5)
		Effets.confettis(gui)
	end,
	Freine = function()
		annoncer(T("Freine"), nil, CORAIL, 1.4)
		jouer("Touche", 0.6, 0.8)
	end,
	Freines = function(n)
		annoncer(T("Freines", n), nil, VERT, 1.2)
		SonsArmes.impact()
	end,
	Butin = function(b)
		SonsArmes.ramasser(if b.fragment then "Fragment" else "Piece")
		Effets.gain(b.pos, "+" .. b.n, if b.fragment then VIOLET else Style.Or)
		battement.Scale = 1.18
		Interface.animer(battement, 0.3, { Scale = 1 }, Enum.EasingStyle.Quint)
		if b.fragment then
			annoncer(T("FragmentPris"), T("AideFragmentPris"), VIOLET, 2.4)
		end
	end,
	FragmentLa = function()
		annoncer(T("FragmentLa"), T("AideFragment"), VIOLET, 2.4)
		SonsArmes.ramasser("Fragment")
	end,
	Bouclier = function()
		annoncer(T("Bouclier"), T("AideBouclier"), Style.Or, 1.8)
		jouer("Touche", 0.7, 1.5)
	end,
	Pare = function()
		annoncer(T("Pare"), nil, CORAIL, 1.2)
	end,
	Coup = function(c)
		Effets.frappe(c.pos, c.portee, c.couleur, c.arme)
		if c.arme and c.qui ~= moi.Name then -- son propre coup a déjà sonné, sans attendre le serveur
			SonsArmes.frapper(c.arme, c.pos)
		end
		if c.tir then
			Effets.tir(c.pos, c.tir, c.couleur)
		end
		if c.onde then
			Effets.coup(c.pos, c.onde, c.couleur)
		end
	end,
	Roue = function(v)
		jouer("Elan", 0.6, 0.7)
		EcranRoue.lancer(v[1], v[2], function(lot, doublon)
			actualiserSolde()
			jouer("Trompette", if lot.id then 0.6 else 0.35)
			if lot.id and not doublon then
				Effets.confettis(gui)
			end
		end)
	end,
	InfiniGagne = function(nom)
		annoncer(T("InfiniGagne", nom), nil, Style.Or, 5)
		jouer("Trompette", 0.6)
	end,
	Bientot = function()
		annoncer(T("Bientot"), nil, Style.Or, 1.8)
	end,
	VenteFinie = function()
		annoncer(T("VenteFinie"), nil, CORAIL, 1.8)
	end,
	Merci = function(id)
		annoncer(T("Merci"), T("AideMerci", T(id)), Style.Or, 3)
		Effets.confettis(gui)
	end,
	Revenu = function()
		annoncer(T("Revenu"), T("AideRevenu"), VERT, 2)
		jouer("Victoire", 0.4, 1.3)
	end,
	Sauvetage = function(nom)
		annoncer(T("Sauvetage", nom), nil, VERT, 1.8)
		jouer("Touche", 0.6, 1.4)
	end,
	PersonneIci = function()
		annoncer(T("PersonneIci"), nil, CORAIL, 1.2)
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
		if auLobby and not Lobby.spectateur() then -- resté au lobby : on ne lui coupe pas la boutique
			return
		end
		Interface.final(b, math.max(0, (moi:GetAttribute("Pieces") or 0) - piecesAvant))
		Final.commencer(Config.Resultats)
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

------------------------------------------------ glisse : on lit la commande brute et on la donne au personnage avec de l'inertie
local glisse, voulue, glisser = Vector3.zero, 0, false -- élan actuel, vitesse visée, en course ?
RunService:BindToRenderStep("Glisse", Enum.RenderPriority.Input.Value + 1, function(dt)
	local h = perso()
	if not h or not commandes or not glisser then
		glisse = Vector3.zero
		return
	end
	if os.clock() < finEsquive then
		glisse = dirEsquive * voulue -- on sort de l'esquive lancé dans sa direction
	else
		local d = demande()
		if d.Magnitude > 0 then
			glisse += (d * voulue - glisse) * math.min(1, dt * Config.Glisse.reprise)
		else
			local reste = math.max(0, glisse.Magnitude - dt * Config.Glisse.freinage)
			glisse = if reste > 0.5 then glisse.Unit * reste else Vector3.zero
		end
	end
	h.WalkSpeed = glisse.Magnitude
	h:Move(if glisse.Magnitude > 0.5 then glisse.Unit else Vector3.zero, false)
end)

------------------------------------------------ chaque image
RunService:BindToRenderStep("Roulis", Enum.RenderPriority.Camera.Value + 1, function(dt) -- la caméra penche avec l'esquive
	roulis *= math.max(0, 1 - dt * 7)
	if math.abs(roulis) > 0.001 and not Final.actif then
		camera.CFrame *= CFrame.Angles(0, 0, roulis)
	end
end)
local Lighting = game:GetService("Lighting")
local phaseVue, secondeVue, avantMinuit, ambiance, debitNeige
local prochainFeu, derniereMinute = 0, 0
local surpriseVue, finSol = 0, 0 -- dernière surprise annoncée ; fin de l'élan donné par une bande au sol
RunService.RenderStepped:Connect(function(dt)
	local h, r = perso()
	local phase, monRole = workspace:GetAttribute("Phase"), role()
	local reste = math.max(0, (workspace:GetAttribute("Fin") or 0) - workspace:GetServerTimeNow())
	local n = workspace:GetAttribute("Traversee") or 0
	local lieu, t = workspace:GetAttribute("Lieu"), os.clock()
	local surprise = workspace:GetAttribute("Evenement") or ""
	Interface.score(n, phase, reste, workspace:GetAttribute("Coureurs") or 0, workspace:GetAttribute("Chasseurs") or 0, if Lobby.spectateur() then T("Regarde", Lobby.spectateur()) elseif n > 0 then T("Traversee", n .. " / " .. Config.Traversees) elseif phase == "Vote" or phase == "Attente" then Interface.rebours(os.date("*t")) else (if lieu then T(lieu) else ""))
	Interface.vote(phase == "Vote" and not panneau.Visible and not EcranRoue.panneau.Visible, camera.ViewportSize, t)
	Effets.arrivee(enCourse() and monRole == "Coureur" and not moi:GetAttribute("Arrive"), if n % 2 == 1 then 1 else -1, t)
	Effets.poussiere(t, phase == "Course" or phase == "Heros" or phase == "Depart")
	Effets.butin(t)
	Effets.pencher(dt)
	-- La petite piste et le danger
	local enJeu = r and enCourse() and not auLobby and not Final.actif
	if (enJeu == true) ~= Interface.compact then -- en course, la caméra se cale derrière soi
		moi.CameraMinZoomDistance = 0.5
		moi.CameraMaxZoomDistance = if enJeu then 14 else 40
		moi.CameraMinZoomDistance = if enJeu then 14 else 0.5
	end
	Interface.compact = enJeu == true
	local liste, menace = nil, math.huge
	if enJeu then
		liste = {}
		local s = if n % 2 == 1 then 1 else -1
		for _, m in workspace:GetChildren() do
			local q = m:IsA("Model") and m:FindFirstChildOfClass("Humanoid") and m:FindFirstChild("HumanoidRootPart")
			if q and math.abs(q.Position.Y - r.Position.Y) < 200 then
				local chasse = m:FindFirstChild("Tenue") ~= nil
				table.insert(liste, { (q.Position.Z * s + Config.DemiLongueur) / (2 * Config.DemiLongueur), if m == moi.Character then "moi" elseif chasse then "chasseur" else "coureur" })
				if chasse and m ~= moi.Character then
					menace = math.min(menace, (q.Position - r.Position).Magnitude)
				end
			end
		end
	end
	local coureur = enJeu and monRole == "Coureur" and not moi:GetAttribute("Arrive")
	Interface.piste(liste, if coureur then Config.DemiLongueur - r.Position.Z * (if n % 2 == 1 then 1 else -1) else nil)
	local peur = if coureur then math.clamp(1 - (menace - 8) / 24, 0, 1) else 0
	Interface.danger(peur)
	if peur > 0.05 then
		jouer("Coeur", peur * 0.9, 1 + peur * 0.35, true)
	elseif sons.Coeur and sons.Coeur.IsPlaying then
		sons.Coeur:Stop()
	end
	if auLobby or (Config.Ambiances[lieu] or {})[1] ~= nil and Config.Ambiances[lieu][1] < 19 then
		prochainFeu = t + 2
	elseif t > prochainFeu then
		Effets.artifice(t) -- feux d'artifice sur les cartes de nuit
	end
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
	if Final.actif then
		Final.image()
	end
	Interface.scoreVisible(not Final.actif)
	local seconde = if phase == "Depart" then math.ceil(reste) else 0
	if seconde ~= secondeVue then
		secondeVue = seconde
		if seconde >= 1 and seconde <= 3 then
			Interface.decompte(seconde)
			jouer("Clic", 0.8, 1.5 - seconde * 0.15)
		end
	end
	Interface.question(phase == "Decision" and workspace:GetAttribute("Choisi") == moi.Name, camera.ViewportSize)
	nuage.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, 26, 0))
	-- Au lobby ou sur la piste : chacun sa lumière et ses boutons
	if r then
		local la = Lobby.dedans(r.Position)
		if auLobby and not la then
			EcranRoue.ouvrir(false)
			Boutique.ouvrir(false)
			Lobby.regarder(false)
		end
		auLobby = la
		Effets.centre = if la then Config.Hub else Vector3.zero
		Lobby.image(r.Position, t)
	end
	local ou = if auLobby and not Lobby.spectateur() then "Hub" else lieu
	local tempete = surprise == "Blizzard" and ou ~= "Hub"
	if ou .. tostring(tempete) ~= ambiance and Config.Ambiances[ou] then
		ambiance = ou .. tostring(tempete)
		local a = Config.Ambiances[ou]
		Lighting.ClockTime, Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient = a[1], a[2], a[3], a[4]
		Lighting.Air.Density, Lighting.Air.Haze, Lighting.Air.Color = a[5], a[6], Config.Vignettes[ou][2]
		if tempete then
			Lighting.Air.Density, Lighting.Air.Haze, Lighting.Air.Color = 0.62, 3, Color3.fromRGB(206, 214, 228)
		end
		local flocons = nuage:FindFirstChildOfClass("ParticleEmitter")
		if flocons then
			debitNeige = debitNeige or flocons.Rate
			flocons.Rate = debitNeige * (if tempete then 3 else 1)
		end
	end
	if t - derniereMinute > 1 then
		derniereMinute = t
		if sons.Attente then -- une danse en musique à côté, ou à l'essai dans la boutique : la musique du lobby s'efface
			sons.Attente.Volume = if Boutique.ecoute() or (r and Lobby.musiqueProche(r.Position)) then 0.04 else 0.35
		end
		pastilleRoue.Visible = EcranRoue.offert() and not EcranRoue.tourne
		if EcranRoue.panneau.Visible then
			EcranRoue.actualiser()
		end
	end
	local ferme = not panneau.Visible and not EcranRoue.panneau.Visible
	menu.Visible = auLobby and ferme
	Missions.panneau.Visible = menu.Visible and phase ~= "Vote" and not Lobby.spectateur()
	local danse = Config.porte(moi, "Danse")
	boutonDanse.Visible = menu.Visible and danse ~= nil and phase ~= "Vote"
	imageDanse.Image = if danse then "rbxthumb://type=Asset&id=" .. danse.image .. "&w=150&h=150" else ""
	rejoindre.Visible = auLobby and ferme and n > 0 and phase ~= "Resultats"
	Boutique.image(t)
	Style.tourner(t)
	petiteRoue.Rotation = t * 24 % 360
	if phase ~= phaseVue then
		phaseVue = phase
		if phase == "Depart" and surprise ~= "" and n ~= surpriseVue and not auLobby then -- la surprise de cette traversée
			surpriseVue = n
			annoncer(T("Ev" .. surprise), T("AideEv" .. surprise), Style.Or, 2.6)
			jouer("Trompette", 0.4)
		elseif n == 0 then
			surpriseVue = 0
		end
		if phase ~= "Resultats" then
			Interface.fermerFinal()
			Final.arreter(h)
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
	boutonEsquive.Visible = monRole == "Coureur" and enCourse()
	enPiste.Visible = v ~= nil and not auLobby and not Final.actif
	montrerPouvoirs()
	equipement.Visible = ferme and (auLobby and phase ~= "Vote" and phase ~= "Resultats" or phase == "Tirage" or phase == "Pret" or phase == "Depart")
	jauge.Offset = Vector2.new(0, if reserve < 1 then 0.5 - reserve % 1 else -0.5)
	for k, b in barres do
		b.Size = UDim2.fromScale(math.clamp(reserve - k + 1, 0, 1), 1)
	end
	reserve = if enCourse() then math.min(Config.Esquive.reserve, reserve + dt / Config.Esquive.recharge * (if surprise == "Esquives" then 3 else 1)) else Config.Esquive.reserve
	if not h or not r then
		return
	end
	local vitesse, trainee = if auLobby then 20 else 16, Config.porte(moi, "Trainee")
	if v then
		local dir = if commandes then demande() else h.MoveDirection
		if dir.Magnitude > 0.1 then
			if derniereDir:Dot(dir.Unit) < 0.4 then
				elan *= 0.7
			end
			elan = math.min(1, elan + dt / v.elan * (1 + (trainee and trainee.depart or 0) / 100))
			derniereDir = dir.Unit
		else
			elan = math.max(0, elan - dt * 7) -- arrêt net : la meilleure feinte
		end
		vitesse = v.depart + (v.max - v.depart) * elan
		if etourdi() or (phase ~= "Course" and phase ~= "Heros" and monRole == "Chasseur") then
			vitesse, elan = 0, 0
		elseif os.clock() < finEsquive then
			-- Départ très vif, puis l'élan retombe
			local u = math.clamp((finEsquive - os.clock()) / (v.duree or 0.2), 0, 1)
			r.AssemblyLinearVelocity = dirEsquive * (v.max + (v.esquive - v.max) * u) + Vector3.new(0, math.min(0, r.AssemblyLinearVelocity.Y), 0)
		end
	end
	if monRole == "Coureur" and (moi:GetAttribute("Turbo") or 0) > workspace:GetServerTimeNow() then
		vitesse *= Config.Turbo
	elseif monRole == "Coureur" and (moi:GetAttribute("Ralenti") or 0) > workspace:GetServerTimeNow() then
		vitesse *= Config.Lenteur
	end
	if monRole == "Coureur" and enCourse() then -- les bandes d'élan
		local dossier = workspace:FindFirstChild("Elans")
		for _, b in if dossier then dossier:GetChildren() else {} do
			local c = b:GetAttribute("Centre")
			if c and ((c - r.Position) * plat).Magnitude < Config.Elans.rayon and r.Position.Y < 9 and t > finSol - Config.Elans.duree * 0.5 then
				if t > finSol then
					jouer("Elan", 0.7, 1.3)
				end
				finSol, elan = t + Config.Elans.duree, 1
			end
		end
	end
	vitesse *= if t < finSol and monRole == "Coureur" then Config.Elans.force else 1
	vitesse *= if surprise == "Vitesse" and v then Config.VitesseFolle else 1
	voulue = if Final.actif then 0 else vitesse
	glisser = v ~= nil and commandes ~= nil and enCourse() and not auLobby and not Final.actif and not moi:GetAttribute("Arrive")
	if not glisser then
		h.WalkSpeed = voulue
	elseif voulue == 0 then
		glisse = Vector3.zero -- étourdi : plus d'élan
	end
	Effets.secouer(h, dt)
	if Final.actif then
		return -- Final.image tient la caméra
	end
	camera.FieldOfView += (70 + (if v then elan * 12 else 0) + (if os.clock() < finEsquive or os.clock() < finSol then 8 else 0) - camera.FieldOfView) * math.min(1, dt * 6)
end)
