-- Le téléphone du joueur : déplacements, tirs visés, caméra, sons, annonces.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Actions = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Actions"))
local Dribbles = require(Shared:WaitForChild("Dribbles"))
local Config = require(Shared:WaitForChild("Config"))
local Profil = require(Shared:WaitForChild("Profil"))
local T = require(Shared:WaitForChild("Textes"))
local moi = Players.LocalPlayer
local Jeu, Action = ReplicatedStorage:WaitForChild("Jeu"), ReplicatedStorage:WaitForChild("Action")
local Style = require(script.Parent:WaitForChild("Style"))
local Reglages = require(script.Parent:WaitForChild("Reglages"))
local Navigation = require(script.Parent:WaitForChild("Navigation"))
local I = require(script.Parent:WaitForChild("Interface"))
local Menu = require(script.Parent:WaitForChild("Menu"))
local Ballon = require(script.Parent:WaitForChild("Ballon"))
local Camera = require(script.Parent:WaitForChild("Camera"))
local Tribunes = require(script.Parent:WaitForChild("Tribunes"))
local Gestes = require(script.Parent:WaitForChild("Gestes"))
local Ralenti = require(script.Parent:WaitForChild("Ralenti"))
local Coulisses = require(script.Parent:WaitForChild("Coulisses"))
local Pluie = require(script.Parent:WaitForChild("Pluie"))
local Siffler = require(script.Parent:WaitForChild("Siffler"))
local Effets = require(script.Parent:WaitForChild("Effets"))
Gestes.quand = Effets.geste
local Corps = require(Shared:WaitForChild("Corps"))
local cam = workspace.CurrentCamera
local V = Vector3.new
local plat = V(1, 0, 1)
local L, W, CAGE = Config.DemiLongueur, Config.DemiLargeur, Config.But
local creer, jouer = Style.creer, Style.jouer

task.spawn(function()
	for _, g in { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Health, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.EmotesMenu } do
		pcall(function()
			game:GetService("StarterGui"):SetCoreGuiEnabled(g, false)
		end)
	end
	pcall(function()
		UserInputService.MouseIconEnabled = true
	end)
end)

------------------------------------------------ qui est où
local connus, prochain = {}, 0
local function recenser()
	connus = {}
	for _, m in workspace:GetChildren() do
		local n = m:GetAttribute("Num")
		if n and m:IsA("Model") then
			connus[n] = m
		end
	end
end
local function corps(id)
	local m = connus[id]
	return if m and m.Parent == workspace then m else nil
end
local function maPlace()
	return moi:GetAttribute("Place") or 0
end
local function monEquipe()
	return if maPlace() > Config.Joueurs then 2 else 1
end
local function sensDe(eq)
	return (if eq == 1 then 1 else -1) * (workspace:GetAttribute("Camp") or 1)
end
-- L'arbitre n'a pas de poste, mais il est bien sur la pelouse
local function siffle()
	return moi:GetAttribute("Siffle") == true
end
local function enPiste()
	return maPlace() > 0 or siffle()
end
local function leArbitre()
	for _, m in workspace:GetChildren() do
		if m:GetAttribute("Arbitre") and m:FindFirstChild("HumanoidRootPart") then
			return m
		end
	end
	return nil
end
local function perso()
	local c = moi.Character
	local r = c and c.Parent and c:FindFirstChild("HumanoidRootPart")
	return c, r, c and c:FindFirstChildOfClass("Humanoid")
end
local function phase()
	return workspace:GetAttribute("Phase") or ""
end
local function enJeu()
	return phase() == "Jeu" or phase() == "Arret"
end
local function gardien()
	return maPlace() % Config.Joueurs == 1
end

------------------------------------------------ commandes
local commandes
task.spawn(function()
	pcall(function()
		commandes = require(moi:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 10)):GetControls()
	end)
end)
-- Direction du joystick, à plat, vue par la caméra
local function demande()
	local v = commandes and commandes:GetMoveVector() or Vector3.zero
	if v.Magnitude < 0.08 then
		return Vector3.zero
	end
	local avant = cam.CFrame.LookVector * plat
	avant = if avant.Magnitude > 0.01 then avant.Unit else V(0, 0, -1)
	local d = V(-avant.Z, 0, avant.X) * v.X - avant * v.Z
	return if d.Magnitude > 1 then d.Unit else d
end
local vue = Vector2.zero -- taille de l'écran
local passerScene, manette -- définis plus bas
local elan, endurance, sprint, essouffle = Vector3.zero, 1, false, false
local ruee = nil -- { dir, vitesse, fin } : crochet, glissade, plongeon
local sol = 0 -- à terre jusque-là
local attente = {} -- recharges
local function pret(nom, duree)
	if os.clock() < (attente[nom] or 0) then
		return false
	end
	attente[nom] = os.clock() + duree
	return true
end
local faits = {}
local function geste(nom, sens)
	local c = moi.Character
	if c then
		faits[nom] = os.clock()
		Gestes.jouer(c, nom, sens)
	end
end
local function jaiLaBalle()
	return maPlace() > 0 and Ballon.porteur == maPlace()
end
local function regard()
	local _, r = perso()
	local d = demande()
	if d.Magnitude > 0.1 then
		return d.Unit
	end
	return if r then (r.CFrame.LookVector * plat).Unit else V(0, 0, 1)
end

------------------------------------------------ tir : on charge, on vise en glissant le doigt, on lâche
local charge = nil -- { debut, depart = position du doigt, vise = Vector2 }
local cible = creer("Part", { Name = "Mire", Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, Transparency = 1, Size = V(3.6, 3.6, 0.1) }, workspace)
local mireGui = creer("BillboardGui", { Name = "Mire", Size = UDim2.fromScale(3.4, 3.4), AlwaysOnTop = true, LightInfluence = 0, Enabled = false }, cible)
local anneau = Style.cadre(mireGui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.82, 0.82), BackgroundTransparency = 1 })
Style.arrondir(anneau, "rond")
local anneauBord = Style.contour(anneau, Style.Vif, 3)
local pointMire = Style.cadre(mireGui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.16, 0.16), BackgroundColor3 = Style.Vif })
Style.arrondir(pointMire, "rond")
local function force()
	local u = (os.clock() - charge.debut) / charge.t.charge
	return if u <= 1 then math.max(0.08, u) else math.max(0.7, 1 - (u - 1) * 0.25)
end
-- x : -1 à 1 vu par le tireur, y : 0 à 1, courbe
local function visee()
	local s = sensDe(monEquipe())
	local d = demande()
	local lateral = -d.X * s -- joystick vers la droite du but
	local x, y, c = lateral * 0.8, 0.12 + force() * 0.5, lateral * 0.35
	if charge.vise then
		x, y, c = charge.vise.X, y + charge.vise.Y, charge.vise.X * 0.5
	end
	return math.clamp(x, -1.05, 1.05), math.clamp(y, 0, 1.05), math.clamp(c, -1, 1)
end
local function tirer(style, x, y, f, c)
	local mien = jaiLaBalle()
	Action:FireServer("Tir", { x = x, y = y, f = f, c = c, t = style })
	if not mien then
		return -- reprise : le serveur choisit le geste selon la hauteur de la balle
	end
	local t = Actions.Tirs[style]
	if pret("GesteTir", 0.4) then
		geste(t.geste)
	end
	Reglages.vibrer(if style == "Puissant" then 1 else 0.3 + f * 0.4, if style == "Puissant" then 0.4 else 0.15)
	if style == "Puissant" then
		Effets.geste(moi.Character, "Puissant")
		attente["T:Puissant"] = os.clock() + t.recharge
		Camera.choc()
	end
end
local function commencerTir(depart, style)
	local t = Actions.Tirs[style]
	if charge or maPlace() == 0 or not enJeu() or os.clock() < (attente["T:" .. style] or 0) then
		return
	end
	charge = { debut = os.clock(), depart = depart, vise = nil, t = t, style = style }
	if t.force then -- pointu : part aussitôt
		local x, y, c = visee()
		charge = nil
		if jaiLaBalle() then
			tirer(style, x, y, t.force, c)
		end
	end
end
local function lacherTir()
	if not charge then
		return
	end
	local x, y, c = visee()
	local f, style = force(), charge.style
	charge = nil
	if jaiLaBalle() or Ballon.libre then
		tirer(style, x, y, f, c)
	end
end

------------------------------------------------ les actes de chaque bouton
local contient = false -- ralentit face au porteur, prêt à tacler
local function passer(style)
	if jaiLaBalle() and pret("Passe", 0.25) then
		geste(if phase() == "Arret" and Ballon.hautes then "Touche" else Actions.Passes[style].geste)
		Action:FireServer("Passe", { d = regard(), t = style })
	end
end
local function sauter(n, g)
	if g.saut then
		Ballon.saut = { n = n, t = os.clock(), d = g.duree + 0.1, h = g.saut }
	end
end
local function possedes(d)
	return d.prix == 0 or table.find(string.split(moi:GetAttribute("Possede") or "", ","), d.id) ~= nil
end
local function dribbler(id)
	local g = Dribbles.parId[id]
	if not possedes(g) then
		jouer("Refus", 0.5)
		I.annoncer(Style.majuscules(T(g.nom)), T("Débloque-le dans la BOUTIQUE") .. "  ·  " .. Menu.milliers(g.prix), Style.Or, 1.6)
		return
	end
	if not (jaiLaBalle() and phase() == "Jeu") or not pret("Crochet", g.recharge) then
		return
	end
	local _, r = perso()
	local avant = if r then (r.CFrame.LookVector * plat).Unit else V(0, 0, 1)
	local d = Dribbles.direction(g, avant, regard())
	local cote = if r and r.CFrame.RightVector:Dot(d) < 0 then -1 else 1
	ruee = { dir = d, v = g.v, fin = os.clock() + g.duree, dos = g.mode == "arriere" }
	geste(g.id, cote)
	sauter(maPlace(), g)
	jouer("Passe", 0.35, 1.25)
	Action:FireServer("Crochet", { d = d, k = id })
end
-- Les gestes qui se rechargent ensemble
local RECHARGE = { Glissade = "Tacle", Epaule = "Tacle", Interception = "Etend", Contre = "Etend", Boxer = "Etend", Sortie = "Etend", Parade = "Etend", PlongeonG = "Plongeon", PlongeonD = "Plongeon", Detente = "Plongeon", AppelLoin = "Appel" }
local function plonger(nom)
	local _, r = perso()
	if not r or phase() ~= "Jeu" or not pret("Plongeon", Config.Plongeon.recharge) then
		return
	end
	local d = demande()
	local droite = math.sign(cam.CFrame.RightVector.X + 0.001) -- vue du gardien
	local x = if nom == "PlongeonD" then droite elseif nom == "PlongeonG" then -droite elseif math.abs(d.X) > 0.25 then math.sign(d.X) else math.sign(Ballon.p.X - r.CFrame.Position.X + 0.01)
	ruee = { dir = V(x, 0, 0), v = Config.Plongeon.vitesse * Profil.saut(moi), fin = os.clock() + 0.34 }
	sol = os.clock() + Config.Plongeon.duree + 0.3
	geste("Plongeon", if r.CFrame.RightVector.X * x >= 0 then 1 else -1)
	Action:FireServer("Plongeon", { d = V(x, 0, 0), h = nom == "Detente" or Ballon.p.Y > 5 })
end
local function defendre(nom)
	local a = Actions.Defenses[nom]
	if nom == "Plongeon" or RECHARGE[nom] == "Plongeon" then
		return plonger(nom)
	elseif nom == "Contenir" then
		contient = true
		Action:FireServer("Defense", { n = nom, oui = true })
		return
	elseif nom == "Degager" and not (jaiLaBalle() or Ballon.libre) then
		return
	end
	if (nom ~= "Appel" and nom ~= "AppelLoin" and phase() ~= "Jeu") or not pret(RECHARGE[nom] or nom, a.recharge) then
		return
	end
	local d = regard()
	if nom == "Tacle" then
		geste("Tacle")
		Action:FireServer("Tacle", {})
	elseif nom == "Glissade" then
		ruee = { dir = d, v = Config.Glissade.vitesse, fin = os.clock() + Config.Glissade.duree }
		sol = os.clock() + Config.Glissade.duree + Config.Glissade.sol
		geste("Glissade")
		Action:FireServer("Glissade", { d = d })
	elseif nom == "Appel" or nom == "AppelLoin" then
		geste("Appel")
		Action:FireServer("Appel", { l = nom == "AppelLoin" })
	else
		if a.v or nom == "Epaule" then
			ruee = { dir = d, v = a.v or 24, fin = os.clock() + (if a.v then 0.36 else 0.2) }
		end
		if nom ~= "Degager" then
			geste(if nom == "Sortie" then "Interception" elseif nom == "Renfort" then "Appel" else nom)
		end
		Action:FireServer("Defense", { n = nom })
	end
end
local function agir(id, depart)
	local genre, nom = string.sub(id, 1, 1), string.sub(id, 3)
	if genre == "T" then
		commencerTir(depart, nom)
	elseif genre == "P" then
		passer(nom)
	elseif genre == "D" then
		dribbler(nom)
	else
		defendre(nom)
	end
end

------------------------------------------------ les familles de boutons
local situation, famille, page, avecBalle = "", "DEFENSE", 1, "TIR"
local DISPO = {
	Balle = { TIR = true, PASSE = true, DRIBBLE = true }, Arret = { TIR = true, PASSE = true }, Mains = { PASSE = true },
	But = { DEFENSE = true, PASSE = true }, Libre = { TIR = true, PASSE = true, DEFENSE = true }, Amie = { PASSE = true, DEFENSE = true }, Eux = { DEFENSE = true, PASSE = true },
}
local function suite(prefixe, noms, premier, second)
	local l = { premier, second }
	for _, n in noms do
		if prefixe .. n ~= premier and #l < 9 then
			table.insert(l, prefixe .. n)
		end
	end
	return l
end
local function mesDribbles()
	local l, vus = {}, {}
	local function mettre(d)
		if d and not vus[d.id] then
			vus[d.id] = true
			table.insert(l, d)
		end
	end
	for i = 1, 3 do
		mettre(Dribbles.parId[moi:GetAttribute("Drib" .. i)])
	end
	for _, eus in { true, false } do
		for _, d in Dribbles.Liste do
			if possedes(d) == eus then
				mettre(d)
			end
		end
	end
	return l
end
local G = Actions.Grilles
local function composer()
	local avec = situation == "Balle" or situation == "Arret"
	if famille == "TIR" then
		return if avec then suite("T:", G.TIR, "T:Normal", "P:Sol") else suite("T:", G.REPRISE, "T:Volee", "F:Appel")
	elseif famille == "PASSE" then
		if situation == "Mains" then
			return { "F:Degager", "P:Sol", "P:Appuyee", "P:Profondeur" }
		end
		return if avec then suite("P:", G.PASSE, "P:Sol", "T:Normal") else { "F:Appel", false, "F:AppelLoin" }
	elseif famille == "DRIBBLE" then
		local tous, l, ferme = mesDribbles(), {}, {}
		for i = page * 8 - 7, math.min(page * 8, #tous) do
			table.insert(l, "D:" .. tous[i].id)
			ferme["D:" .. tous[i].id] = not possedes(tous[i])
		end
		table.insert(l, 2, "P:Sol")
		return l, ferme
	end
	return if situation == "But" then suite("F:", G.GARDIEN, "F:Plongeon", "F:Appel") else suite("F:", G.DEFENSE, "F:Tacle", "F:Appel")
end
local grilleCle = nil
local function montrerGrille()
	local cle = situation .. famille .. page .. (moi:GetAttribute("Possede") or "") .. tostring(moi:GetAttribute("Drib1")) .. tostring(moi:GetAttribute("Drib2")) .. tostring(moi:GetAttribute("Drib3"))
	if cle ~= grilleCle then
		grilleCle = cle
		I.grille(composer())
		I.famille(famille, DISPO[situation], if famille == "DRIBBLE" then page .. "/" .. math.ceil(#Dribbles.Liste / 8) else nil)
	end
	for i = 1, 9 do
		local acte = I.boutons["A" .. i].acte
		if acte then
			local genre, nom = string.sub(acte, 1, 1), string.sub(acte, 3)
			local fin = attente[if genre == "T" then acte elseif genre == "D" then "Crochet" elseif genre == "F" then RECHARGE[nom] or nom else "Passe"] or 0
			I.recharge("A" .. i, if genre == "P" then 0 else math.max(0, fin - os.clock()))
		end
	end
end
-- La bonne famille arrive toute seule quand le jeu change ; un onglet touché reste jusqu'au prochain changement
local function situer(s)
	if s == situation then
		return
	end
	situation, page = s, 1
	famille = if s == "Balle" then avecBalle elseif s == "Arret" then (if Ballon.hautes then "PASSE" else "TIR") elseif s == "Mains" or s == "Amie" then "PASSE" elseif s == "Libre" then "TIR" else "DEFENSE"
end
local function choisir(f)
	if Menu.ouvert or maPlace() == 0 or not (DISPO[situation] or {})[f] then
		return
	end
	if f == famille and f == "DRIBBLE" then
		page = page % math.ceil(#Dribbles.Liste / 8) + 1
	else
		page = 1
	end
	famille = f
	if situation == "Balle" then
		avecBalle = f
	end
	jouer("Clic", 0.35)
end
local function familleSuivante()
	if famille == "DRIBBLE" and page * 8 < #Dribbles.Liste then
		return choisir("DRIBBLE")
	end
	local i = table.find(I.Familles, famille) or 1
	for k = 1, 4 do
		local f = I.Familles[(i + k - 1) % 4 + 1]
		if (DISPO[situation] or {})[f] then
			return choisir(f)
		end
	end
end
for id, o in I.onglets do
	o.b.InputBegan:Connect(function(e) -- au toucher, pas au relâcher : on ne perd pas une seconde
		if e.UserInputType == Enum.UserInputType.Touch or e.UserInputType == Enum.UserInputType.MouseButton1 then
			choisir(id)
		end
	end)
end
local function presser(nom, depart)
	if siffle() and nom ~= "Sprint" then
		local x = ({ A1 = "Siffler", A2 = "Avantage", A3 = "Calmer" })[nom]
		if x and not Menu.ouvert then
			Siffler.presser(x)
		end
		return
	end
	if Menu.ouvert or Ralenti.actif or not enPiste() then
		return
	end
	if nom == "Sprint" then
		sprint = if depart or Reglages.v.sprint ~= "Maintenir" then not sprint else true
		return
	end
	local r = I.boutons[nom]
	local acte = r and r.b.Visible and r.acte
	if not acte then
		return
	end
	I.presser(nom, true)
	agir(acte, depart)
end
local function relacher(nom)
	if I.boutons[nom] then
		I.presser(nom, false)
	end
	if charge and charge.par == nom then
		lacherTir()
	end
	if contient then
		contient = false
		Action:FireServer("Defense", { n = "Contenir", oui = false })
	end
end
local doigts = {}
for nom, r in I.boutons do
	r.b.InputBegan:Connect(function(e)
		if e.UserInputType == Enum.UserInputType.Touch or e.UserInputType == Enum.UserInputType.MouseButton1 then
			presser(nom, V(e.Position.X, e.Position.Y, 0))
			doigts[e] = nom
			if charge and not charge.par then
				charge.par, charge.doigt = nom, e
			end
		end
	end)
end
UserInputService.InputChanged:Connect(function(e)
	if charge and charge.doigt and charge.depart and (e == charge.doigt or (charge.doigt.UserInputType == Enum.UserInputType.MouseButton1 and e.UserInputType == Enum.UserInputType.MouseMovement)) then
		local d = V(e.Position.X, e.Position.Y, 0) - charge.depart
		if d.Magnitude > 10 then
			local k = I.echelle or 1
			charge.vise = Vector2.new(math.clamp(d.X / (70 * k), -1.05, 1.05), math.clamp(-d.Y / (110 * k), -0.5, 0.7))
		end
	end
end)
UserInputService.InputEnded:Connect(function(e)
	local nom = doigts[e]
	if nom then
		doigts[e] = nil
		relacher(nom)
	end
end)
local function changerVue(n)
	Camera.choisir(n)
	Camera.couper()
	Action:FireServer("Camera", n)
	I.vues(Camera.Modes, n, nil)
end
local stickDroit = Vector2.zero
-- Une touche du clavier ou de la manette. `pris` : Roblox l'a déjà utilisée (le saut, sur Espace et A) ; nos touches passent quand même
local function gestePour(e, pris)
	if e.UserInputType == Enum.UserInputType.MouseButton1 then
		return not pris and "A1" or nil
	end
	if UserInputService:GetFocusedTextBox() or GuiService.MenuIsOpen then
		return nil
	end
	return Reglages.geste(e.KeyCode)
end
UserInputService.InputBegan:Connect(function(e, pris)
	Reglages.noter(e.UserInputType)
	if Menu.ouvert then
		if Menu.reglages.touche(e.KeyCode) then
			return
		elseif e.KeyCode == Enum.KeyCode.ButtonL1 or e.KeyCode == Enum.KeyCode.ButtonR1 then
			return Menu.tourner(if e.KeyCode == Enum.KeyCode.ButtonL1 then -1 else 1)
		elseif e.KeyCode == Enum.KeyCode.ButtonB then
			return Menu.reculer()
		end
	end
	local nom = gestePour(e, pris)
	if not nom then
		return
	end
	local manette = Reglages.estManette(e.KeyCode.Name)
	if manette and Navigation.choisi() and nom ~= "Menu" then
		return -- un panneau est ouvert : la manette sert à choisir
	end
	if I.passer.Visible and (nom == "A1" or nom == "A2") and e.UserInputType ~= Enum.UserInputType.MouseButton1 then
		return passerScene()
	end
	if nom == "Famille" then
		familleSuivante()
	elseif nom == "Vue" then
		if enPiste() and not Menu.ouvert then
			changerVue(Camera.mode % #Camera.Modes + 1)
		end
	elseif nom == "Menu" then
		if enPiste() or not Menu.ouvert then
			Menu.ouvrir(not Menu.ouvert)
		end
	else
		local souris = e.UserInputType == Enum.UserInputType.MouseButton1
		presser(nom, if souris then V(e.Position.X, e.Position.Y, 0) else nil)
		if charge and not charge.par then
			charge.par, charge.doigt = nom, if souris then e else nil
			charge.stick = manette
			doigts[e] = if souris then nom else nil
		end
	end
end)
UserInputService.InputEnded:Connect(function(e)
	local nom = if e.UserInputType == Enum.UserInputType.MouseButton1 then "A1" else Reglages.geste(e.KeyCode)
	if nom == "Sprint" then
		if Reglages.v.sprint == "Maintenir" then
			sprint = false
		end
	elseif nom and charge and charge.par == nom and not charge.doigt then
		relacher(nom)
	elseif nom and I.boutons[nom] then
		if contient then
			relacher(nom)
		else
			I.presser(nom, false)
		end
	end
end)
-- Stick droit : tourne la vue ; pendant un tir, il vise
UserInputService.InputChanged:Connect(function(e)
	if e.KeyCode == Enum.KeyCode.Thumbstick2 then
		local p = Vector2.new(e.Position.X, e.Position.Y)
		stickDroit = if p.Magnitude > 0.18 then p else Vector2.zero
		Reglages.noter(e.UserInputType)
	end
end)
function manette(dt) -- à chaque image
	if charge and charge.stick then
		if stickDroit.Magnitude > 0 then
			charge.vise = Vector2.new(stickDroit.X * 1.05, stickDroit.Y * 0.6)
		end
	elseif stickDroit.X ~= 0 and not Menu.ouvert and not Ralenti.actif then
		Camera.glisser(stickDroit.X * 420 * dt * Reglages.v.vitesse / 5)
	end
	if not Navigation.active() then
		return Navigation.lacher()
	end
	local panneau = not Menu.ouvert and Siffler.panneau()
	if Menu.ouvert and not Menu.reglages.attend then
		Navigation.tenir(Menu.page())
	elseif panneau then
		Navigation.tenir(panneau)
	else
		Navigation.lacher()
	end
end
I.menu.Activated:Connect(function()
	Menu.ouvrir(true)
end)
I.camera.Activated:Connect(function()
	jouer("Clic", 0.4)
	I.vues(Camera.Modes, Camera.mode, changerVue)
end)
-- Glisser sur la pelouse (ou clic droit) tourne la caméra
local vueDoigt = nil
UserInputService.InputBegan:Connect(function(e, pris)
	local touche = e.UserInputType == Enum.UserInputType.Touch and e.Position.X > cam.ViewportSize.X * 0.42
	if not pris and (touche or e.UserInputType == Enum.UserInputType.MouseButton2) then
		vueDoigt = { e = e, x = e.Position.X, souris = not touche }
	end
end)
UserInputService.InputChanged:Connect(function(e)
	if vueDoigt and (e == vueDoigt.e or vueDoigt.souris and e.UserInputType == Enum.UserInputType.MouseMovement) then
		Camera.glisser((e.Position.X - vueDoigt.x) * 844 / math.max(844, cam.ViewportSize.X) * Reglages.v.vitesse / 5)
		vueDoigt.x = e.Position.X
	end
end)
UserInputService.InputEnded:Connect(function(e)
	if vueDoigt and e == vueDoigt.e then
		vueDoigt = nil
	end
end)
Reglages.quand(function()
	local a = Reglages.appareil
	I.aides(a, Reglages[a], Reglages.dessiner)
	Siffler.aides(a, Reglages[a], Reglages.dessiner)
	Style.volumes.Stade, Style.volumes.Effets = Reglages.v.stade / 10, Reglages.v.effets / 10
	Camera.calme = not Reglages.v.secousses
	I.taille = ({ 0.9, 1, 1.1 })[Reglages.v.boutons] or 1
	vue = Vector2.zero -- l'écran se remet à la bonne taille
end)
T.quand(function() -- autre langue : les neuf boutons se redessinent
	grilleCle = nil
	for i = 1, 9 do
		I.boutons["A" .. i].acte = nil
	end
end)
Siffler.brancher(corps)

------------------------------------------------ repères au sol et au-dessus des têtes
local fleche = creer("BillboardGui", { Name = "Moi", Size = UDim2.fromOffset(24, 18), StudsOffsetWorldSpace = V(0, 4.6, 0), AlwaysOnTop = true, LightInfluence = 0, Enabled = false }, workspace)
local flecheMot = Style.texte(fleche, { Size = UDim2.fromScale(1, 1), TextSize = 22, TextColor3 = Style.Vif, Text = "▼" })
creer("UIStroke", { Color = Style.Nuit, Thickness = 1.5 }, flecheMot)
local receveur = creer("BillboardGui", { Name = "Receveur", Size = UDim2.fromOffset(96, 34), StudsOffsetWorldSpace = V(0, 4.8, 0), AlwaysOnTop = true, LightInfluence = 0, Enabled = false }, workspace)
local receveurNom = Style.texte(receveur, { Size = UDim2.new(1, 0, 0, 16), TextSize = 12, TextColor3 = Style.Cyan, FontFace = Style.Gras })
creer("UIStroke", { Color = Style.Nuit, Thickness = 1.5 }, receveurNom)
local receveurFleche = Style.texte(receveur, { Position = UDim2.fromOffset(0, 15), Size = UDim2.new(1, 0, 0, 16), TextSize = 18, TextColor3 = Style.Cyan, Text = "▼" })
creer("UIStroke", { Color = Style.Nuit, Thickness = 1.5 }, receveurFleche)
-- Le but à attaquer et le nôtre, visibles de partout
local buts = {}
for i, x in { { "Tir", Style.Or }, { "Gant", Style.Cyan } } do
	local p = creer("Part", { Name = "RepereBut", Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, Transparency = 1, Size = V(1, 1, 1) }, workspace)
	local g = creer("BillboardGui", { Name = "Repere", Size = UDim2.fromOffset(22, 22), AlwaysOnTop = true, LightInfluence = 0, Enabled = false }, p)
	local f = Style.cadre(g, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Style.Nuit, BackgroundTransparency = 0.45 })
	Style.arrondir(f, "rond")
	Style.contour(f, x[2], 1.5)
	Style.icone(f, x[1], { Size = UDim2.fromScale(0.7, 0.7), ImageColor3 = x[2] })
	buts[i] = { p = p, g = g }
end
-- Le coéquipier que la passe va trouver : même choix que l'arbitre
local function prevu(dir, ici)
	local mieux, qui, eq = 0, nil, monEquipe()
	for i = 1, Config.Joueurs do
		local id = (eq - 1) * Config.Joueurs + i
		local m = id ~= maPlace() and corps(id)
		local r = m and m:FindFirstChild("HumanoidRootPart")
		if r then
			local d = (r.CFrame.Position - ici) * plat
			local n = math.max(0.1, d.Magnitude)
			local a = (d / n):Dot(dir)
			local note = a * 90 - n * 0.22
			if a >= 0.25 and note > mieux then
				mieux, qui = note, m
			end
		end
	end
	return qui
end

------------------------------------------------ ambiance : foule, panneaux, écrans, filets
local public, panneaux, ecrans, filets = {}, {}, {}, {}
local fans, drapeaux, tifos = {}, {}, {}
local niveau = 0 -- 0 : tout ; 1 et 2 : téléphone à la peine
local ferveur, saut = 0, 0
local reperer, habillerTribunes
local tribunesDe = nil -- les deux clubs dont les tribunes portent les couleurs
task.spawn(function()
	local stade = workspace:WaitForChild("Stade", 30)
	if not stade then
		return
	end
	reperer = function(ou)
	for _, p in ou:GetDescendants() do
		if p.Name == "Public" then
			table.insert(public, { p = p, cf = p.CFrame, d = #public * 2.39996, m = p:FindFirstChild("Maillots"), eq = p:GetAttribute("Club"), k = p:GetAttribute("Rang") or 0 })
		elseif p.Name == "Fan" then
			table.insert(fans, { p = p, cf = p.CFrame, d = p:GetAttribute("Phase"), eq = p:GetAttribute("Club"), k = p:GetAttribute("Rang") })
			p.LocalTransparencyModifier = if niveau == 2 or niveau == 1 and p:GetAttribute("Rang") % 2 == 0 then 1 else 0
		elseif p.Name == "Drapeau" or p.Name == "Hampe" then
			table.insert(drapeaux, { p = p, cf = p.CFrame, d = p:GetAttribute("Phase"), eq = p:GetAttribute("Club"), bande = p:GetAttribute("Bande") })
		elseif p.Name == "Tifo" then
			local L_ = 460 * p:GetAttribute("Ratio")
			local g = creer("SurfaceGui", { Name = "Bache", Face = Enum.NormalId.Front, CanvasSize = Vector2.new(L_, 460), LightInfluence = 0.6, Brightness = 1, Enabled = false, ClipsDescendants = true }, p)
			local f = Style.cadre(g, { Name = "Toile", Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0, 1) })
			local b = {}
			for k = 0, 8 do
				b[k] = Style.cadre(f, { Position = UDim2.fromScale(k / 9, 0), Size = UDim2.fromScale(1 / 9 + 0.002, 1) })
			end
			table.insert(tifos, { g = g, f = f, b = b, e = Style.blason(f, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(420, 420), ZIndex = 3 }) })
		elseif p.Name == "Pub" and p:IsA("BasePart") then
			table.insert(panneaux, { i = p.SurfaceGui.Image, k = p:GetAttribute("Rang") })
		elseif p.Name == "Filet" then
			table.insert(filets, { p = p, cf = p.CFrame })
		elseif p.Name == "Ecran" then
			local g = creer("SurfaceGui", { Name = "Affichage", Face = Enum.NormalId.Front, CanvasSize = Vector2.new(1240, 460), LightInfluence = 0, Brightness = 1.3 }, p)
			local e = { b = {}, s = {} }
			Style.cadre(g, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Style.Nuit })
			for eq = 1, 2 do
				e.b[eq] = Style.blason(g, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(if eq == 1 then 0.17 else 0.83, 0.45), Size = UDim2.fromOffset(330, 330) })
			end
			e.score = Style.texte(g, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(520, 260), FontFace = Style.Titre, TextSize = 230 })
			e.temps = Style.texte(g, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.82), Size = UDim2.fromOffset(400, 90), FontFace = Style.Titre, TextSize = 90, TextColor3 = Style.Vif })
			table.insert(ecrans, e)
		end
	end
	end
	reperer(stade)
	-- Le stade choisi dans le menu, sinon celui du club qui reçoit
	local function stadeVoulu()
		local choix = moi:GetAttribute("Stade")
		local id = if choix and choix ~= "" then choix else workspace:GetAttribute("StadeDuMatch")
		local m = id and Tribunes.montrer(id)
		if m then
			public, ecrans, fans, drapeaux, tifos = {}, {}, {}, {}, {}
			reperer(m)
			tribunesDe = nil
			habillerTribunes()
		end
	end
	moi:GetAttributeChangedSignal("Stade"):Connect(stadeVoulu)
	workspace:GetAttributeChangedSignal("StadeDuMatch"):Connect(stadeVoulu)
	stadeVoulu()
end)
local Ambiance = require(script.Parent:WaitForChild("Ambiance"))
local tifoFin = 0 -- la bâche reste levée jusque-là
-- Le ballon près d'un but : la foule retient son souffle
local function danger()
	if phase() ~= "Jeu" then
		return 0
	end
	return math.clamp(1 - (Config.DemiLongueur - math.abs(Ballon.p.Z)) / 75, 0, 1) * math.clamp(1.3 - math.abs(Ballon.p.X) / 85, 0, 1)
end
Gestes.pas = function(m, allure, p)
	if Menu.ouvert then
		return
	end
	local c = moi.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if r then
		Ambiance.pas(allure, (r.CFrame.Position - p).Magnitude, m == c)
	end
end
local musique = creer("Sound", { Name = "Lobby", SoundId = "rbxassetid://" .. require(Shared.Images).Sons.Lobby, Looped = true, Volume = 0 }, workspace)
local tourPub, tranche, imageFoule = 0, 0, 0
local function ambiance(t, dt)
	ferveur = math.max(0, ferveur - dt * 0.16)
	musique.Volume += ((if Menu.ouvert then 0.06 * Reglages.v.musique else 0) - musique.Volume) * math.min(1, dt * 1.8)
	if Menu.ouvert and not musique.Playing then
		musique:Play()
	elseif not Menu.ouvert and musique.Volume < 0.01 and musique.Playing then
		musique:Pause()
	end
	Ambiance.image(t, dt, Menu.ouvert, phase(), ferveur, danger())
	-- Une rangée sur quatre bouge à chaque image : fluide même sur un petit téléphone
	if ferveur > 0.05 or saut > 0 then
		tranche = (tranche + 1) % 4
		saut = if ferveur > 0.05 then 1 else 0
		for i = 1 + tranche, #public, 4 do
			local x = public[i]
			x.p.CFrame = x.cf * CFrame.new(0, if ferveur > 0.05 then math.abs(math.sin(t * 6.5 + x.d)) * 1.3 * math.min(1, ferveur * 2) else 0, 0)
		end
	end
	-- Premier rang en 3D : balancement au repos, bonds de joie quand ça chauffe
	imageFoule += 1
	if niveau < 2 then
		local joie = math.min(1, ferveur * 1.6)
		local pas = if joie > 0.05 then 3 else 6
		for i = 1 + imageFoule % pas, #fans, pas do
			local x = fans[i]
			local s = math.sin(t * (2 + joie * 5) + x.d)
			x.p.CFrame = x.cf * CFrame.Angles(0, 0, s * 0.012) + Vector3.new(0, math.abs(s) * (0.1 + joie * 1.15), 0)
		end
		if imageFoule % 2 == 0 then
			for _, x in drapeaux do
				local a = math.sin(t * (1.5 + joie * 1.6) + x.d)
				local pied = x.pied
				if not pied then
					pied = x.cf -- pied de la hampe : tout le drapeau tourne autour
					local h = x.p:GetAttribute("Bande")
					x.haut = if h == nil then x.p.Size.Y * 0.41 else (8.6 - h * 2.6) * x.p.Size.X / 8
					x.cote = if h == nil then 0 else 4.1 * x.p.Size.X / 8
					pied = x.cf * CFrame.new(-x.cote, -x.haut, 0)
					x.pied = pied
				end
				x.p.CFrame = pied * CFrame.Angles(0.12, 0, a * 0.42) * CFrame.new(0, x.haut, 0) * CFrame.Angles(0, if x.cote > 0 then math.sin(t * 5 + x.d) * 0.28 else 0, 0) * CFrame.new(x.cote, 0, 0)
			end
		end
	end
	-- Tifo : la bâche monte pendant la présentation et après un but du club qui reçoit
	local voulu = workspace:GetAttribute("Phase") == "Presentation" or t < tifoFin
	for _, x in tifos do
		if x.vu ~= voulu then
			x.vu = voulu
			if voulu then
				x.g.Enabled = true
				Style.animer(x.f, 1.4, { Position = UDim2.fromScale(0, 0) })
			else
				Style.animer(x.f, 0.9, { Position = UDim2.fromScale(0, 1) })
				task.delay(1, function()
					if x.g.Parent then
						x.g.Enabled = x.vu
					end
				end)
			end
		end
	end
	local n = math.floor(t / 9)
	if n ~= tourPub then
		tourPub = n
		for _, p in panneaux do
			p.i.ImageRectOffset = Vector2.new(0, (p.k + n * 3) % 8 * 128)
		end
	end
end
function habillerTribunes()
	local cle = tostring(workspace:GetAttribute("Club1")) .. tostring(workspace:GetAttribute("Club2")) .. tostring(workspace:GetAttribute("Kit2")) .. #public
	if cle == tribunesDe then
		return
	end
	tribunesDe = cle
	for _, x in fans do
		if x.eq then
			local c1, c2 = Style.couleurs(x.eq)
			x.p.Color = if x.k % 4 == 3 then c2 else c1
		end
	end
	for _, x in drapeaux do
		if x.eq then
			local c1, c2 = Style.couleurs(x.eq)
			x.p.Color = if x.bande == 0 then c1 else c2
		end
	end
	for _, x in tifos do
		local c1, c2 = Style.couleurs(1)
		for k, b in x.b do
			b.BackgroundColor3 = if k % 2 == 0 then c1 else c2
		end
		Style.mettreBlason(x.e, workspace:GetAttribute("Club1"))
	end
	for _, x in public do
		if x.m then
			local c1, c2 = Style.couleurs(x.eq or 1)
			x.m.Color3 = if x.k % 4 == 3 then c2 else c1
		end
	end
end
-- Allège l'image quand le téléphone peine (30 images par seconde en économie d'énergie, c'est normal), et ne dessine pas ce qui est trop loin pour être vu
local lent, moyenne, dernierTri, qualiteVue = 0, 60, 0, "Auto"
local reglages = setmetatable({}, { __mode = "k" })
local function alleger(t, dt)
	moyenne += (1 / math.max(dt, 0.001) - moyenne) * math.min(1, dt)
	if t < dernierTri + 0.5 then
		return
	end
	dernierTri = t
	lent = if moyenne < 26 then lent + 0.5 else math.max(0, lent - 0.25)
	local q = Reglages.v.qualite
	local voulu = if q == "Belle" then 0 elseif q == "Legere" then 2 elseif qualiteVue ~= q then 0 elseif lent > 4 then math.min(2, niveau + 1) else niveau
	qualiteVue = q
	if voulu ~= niveau then
		niveau, lent = voulu, 0
		for i, x in fans do -- moins de détails : un groupe 3D sur deux, puis plus aucun
			x.p.LocalTransparencyModifier = if niveau == 2 or niveau == 1 and x.k % 2 == 0 then 1 else 0
		end
		game:GetService("Lighting").GlobalShadows = niveau < 2
	end
	local oeil = cam.CFrame.Position
	for _, m in workspace:GetChildren() do
		local r = m:IsA("Model") and m:FindFirstChild("Tenue") and m:FindFirstChild("HumanoidRootPart")
		if r then
			local d = (r.CFrame.Position - oeil).Magnitude
			local bord = m:GetAttribute("Bord")
			local etat = (if d < (if niveau == 0 then 95 else 45) then 1 else 0) + (if bord and (d > 190 or niveau == 2) then 2 else 0)
			if reglages[m] ~= etat then
				reglages[m] = etat
				for _, p in m.Tenue:GetChildren() do
					if p:IsA("BasePart") then
						if p:GetAttribute("Ombre") == nil then
							p:SetAttribute("Ombre", p.CastShadow)
						end
						p.CastShadow = etat % 2 == 1 and p:GetAttribute("Ombre")
						if bord then -- les joueurs du match, eux, sont cachés par le ralenti seulement
							p.LocalTransparencyModifier = if etat >= 2 then 1 else 0
						end
					end
				end
			end
		end
	end
end
local function secouerFilet(p)
	for _, f in filets do
		if (f.cf.Position - p).Magnitude < 24 then
			local pousse = Vector3.new(0, 0, math.sign(p.Z) * 1.1)
			f.p.CFrame = f.cf + pousse
			Style.animer(f.p, 0.9, { CFrame = f.cf }, Enum.EasingStyle.Elastic)
		end
	end
end
-- Trois fumigènes dans le virage, sous le tifo, aux couleurs du club
local function fumer(eq, duree)
	local x = tifos[1]
	local p = x and x.g.Parent
	if p then
		local c1, c2 = Style.couleurs(eq)
		local l = {}
		for i = -1, 1 do
			l[i + 2] = p.CFrame * CFrame.new(i * p.Size.X * 0.36, -p.Size.Y * 0.4, 0)
		end
		for i, cf in l do -- à l'endroit, quel que soit le sens de la bâche
			l[i] = CFrame.new(cf.Position)
		end
		Effets.fumigene(l, if c1.R + c1.G + c1.B < 0.5 then c2 else c1, duree)
	end
end
Ballon.contact = function(e, etat)
	local v = etat.v.Magnitude
	if e == "Poteau" then
		jouer("Poteau", 0.9, 0.95 + math.random() * 0.1)
		jouer("Oh", 0.8)
		jouer("Deception", 3)
		Camera.secousse = 0.5
		ferveur = math.max(ferveur, 0.5)
	elseif e == "Filet" then
		jouer("Filet", 0.8)
		secouerFilet(etat.p)
	elseif v > 12 then
		Effets.rebond(etat.p, v)
		jouer("Rebond", math.clamp(v / 90, 0.1, 0.5), 0.9 + math.random() * 0.2)
	end
end

------------------------------------------------ messages de l'arbitre
local arretFilm = 0
local passe = false -- la scène en cours est passée
function passerScene()
	jouer("Clic", 0.4)
	passe = true
	I.passer.Visible = false
	Action:FireServer("Passer")
end
I.passer.Activated:Connect(passerScene)
local dansLeBut = nil
local derniereFaute = nil
local plan = 0 -- gros plan sur l'arbitre jusque-là
local REMISES = { Engagement = "COUP D'ENVOI", Touche = "TOUCHE", Corner = "CORNER", SixMetres = "SIX MÈTRES", CoupFranc = "COUP FRANC", Penalty = "PENALTY", Balle = "BALLE À TERRE" }
local function confettis(centre, c1, c2)
	for i = 1, 3 do
		local a = creer("Attachment", { WorldPosition = centre + V((i - 2) * 9, 16, 0) }, workspace.Terrain)
		local p = creer("ParticleEmitter", { Enabled = false, Texture = "rbxasset://textures/particles/sparkles_main.dds", Lifetime = NumberRange.new(2, 3.4), Speed = NumberRange.new(8, 26), SpreadAngle = Vector2.new(180, 180), Acceleration = V(0, -9, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200), Size = NumberSequence.new(0.7), Color = ColorSequence.new(if i % 2 == 0 then c1 else c2), LightEmission = 0.3 }, a)
		p:Emit(60)
		task.delay(4, function()
			a:Destroy()
		end)
	end
end
local gains = nil -- ce que le match a rapporté, montré après le coup de sifflet final
local dernierSacre = nil -- trophée à annoncer après le coup de sifflet final
local RECUS = {
	Balle = function(m)
		Ballon.recevoir(m)
		Ballon.hautes = m.h == true
		if m.g == "Tir" then
			jouer("Frappe", 0.8, 0.94 + math.random() * 0.12)
			ferveur = math.max(ferveur, 0.3)
		elseif m.g == "Passe" or m.g == "Tacle" or m.g == "Contre" then
			jouer("Passe", 0.55, 0.94 + math.random() * 0.14)
		elseif m.g == "Parade" then
			jouer("Passe", 0.8, 0.7)
		end
	end,
	Geste = function(g)
		local m = corps(g.n)
		if not m then
			return
		end
		local sens = 1
		if g.d then
			local r = m:FindFirstChild("HumanoidRootPart")
			sens = if r and r.CFrame.RightVector:Dot(g.d) < 0 then -1 else 1
		end
		local dr = Dribbles.parId[g.g]
		if dr and g.n ~= maPlace() then
			sauter(g.n, dr)
		end
		Ralenti.geste(g.n, g.g, sens)
		if g.g == "Puissant" then -- tout le stade le sent
			Ballon.embraser()
			jouer("Frappe", 1, 0.72)
			local _, moiR = perso()
			if g.n ~= maPlace() and moiR and (moiR.CFrame.Position - Ballon.p).Magnitude < 60 then
				Camera.secousse = 0.5
			end
		end
		if m == moi.Character then
			if g.g == "Chute" then
				sol, ruee = os.clock() + 0.9, nil
			elseif g.g == "Ciseau" then
				sol, ruee = os.clock() + 1, nil
			elseif os.clock() - (faits[g.g] or 0) < 0.6 then
				return -- déjà joué au toucher du bouton
			end
		end
		Gestes.jouer(m, g.g, sens)
	end,
	Remise = function(r)
		if r.genre ~= "Engagement" then
			jouer("Sifflet", 0.35)
			local c = Style.club(workspace:GetAttribute("Club" .. r.eq))
			local f = derniereFaute
			derniereFaute = nil
			I.annoncer(T(REMISES[r.genre]), if f and (r.genre == "CoupFranc" or r.genre == "Penalty") then T("Faute de") .. " " .. f.nom else c.nom, c.c1, 1.9)
		end
	end,
	ATonTour = function()
		I.annoncer(T("À TOI DE JOUER"), nil, Style.Vif, 1.6)
	end,
	Faute = function(f)
		derniereFaute = f
		jouer("Sifflet", 0.6)
		jouer("Deception", 2.4)
		ferveur = math.max(ferveur, 0.35)
	end,
	-- L'arbitre s'exprime
	Arbitre = function(a)
		local m = leArbitre()
		if m then
			Gestes.jouer(m, a.g, 1)
		end
	end,
	Juge = function(i)
		local m = workspace:FindFirstChild("Juge" .. i)
		if m then
			Gestes.jouer(m, "HorsJeu", 1)
		end
	end,
	HorsJeu = function(h)
		jouer("Sifflet", 0.6)
		ferveur = math.max(ferveur, 0.3)
		I.annoncer(T("HORS-JEU"), h.nom, Style.Or, 2)
		if not jaiLaBalle() then
			plan = os.clock() + 1.7
		end
	end,
	Avantage = function(a)
		local c = Style.club(workspace:GetAttribute("Club" .. a.eq))
		I.annoncer(T("AVANTAGE"), T("Jouez ! L'arbitre laisse continuer"), c.c1, 1.8)
	end,
	Carton = function(f)
		jouer("Sifflet", 0.6, 0.92)
		jouer("Huees", if f.c == "Rouge" then 1.1 else 0.7)
		ferveur = math.max(ferveur, 0.6)
		I.carton(f, 2.7)
		plan = os.clock() + 2.4
	end,
	Video = function(siffleur)
		jouer("Sifflet", 0.4)
		if siffleur then
			return -- c'est lui qui regarde l'écran
		end
		I.annoncer(T("ARBITRAGE VIDÉO"), T("Penalty ou pas ? L'arbitre vérifie"), Style.Cyan, 2.9)
		plan = os.clock() + 2.8
	end,
	Sifflet = Siffler.recevoir,
	ArbitreCarriere = function(v)
		Menu.arbitre(v.a, v.x)
		Siffler.rapport(v.a, v.x)
	end,
	-- Un contact, peut-être une faute, peut-être rien : le stade réagit pareil
	Contact = function(x)
		local m = corps(x.n)
		local r = m and m:FindFirstChild("HumanoidRootPart")
		local loin = if r then (r.CFrame.Position - cam.CFrame.Position).Magnitude else 100
		jouer("Rebond", math.clamp(1 - loin / 160, 0.15, 0.8), 0.6)
		jouer("Oh", 0.5, 0.95 + math.random() * 0.1)
		ferveur = math.max(ferveur, 0.4)
	end,
	CoupDeSifflet = function()
		jouer("Sifflet", 0.8)
	end,
	Calme = function()
		if siffle() then
			I.bref(T("Tu calmes les deux capitaines"), Style.Cyan)
		end
	end,
	Additionnel = function(n)
		I.annoncer("+" .. n, T("Temps additionnel"), Style.Cyan, 2.5)
	end,
	Verdict = function(ok)
		if type(ok) == "string" then
			jouer(if ok == "But" then "Clameur" else "Oh", 0.9)
			I.annoncer(T(if ok == "But" then "BUT ACCORDÉ" else "BUT ANNULÉ"), nil, if ok == "But" then Style.Vif else Style.Rouge, 2.4)
			return
		end
		jouer("Oh", 0.8)
		I.bref(T(if ok then "PENALTY CONFIRMÉ" else "PAS DE PENALTY"), if ok then Style.Rouge else Style.Vif)
	end,
	Retour = function(f)
		I.bref(f.nom .. " " .. T("revient en jeu"), Style.Cyan)
	end,
	Dribble = function(d)
		jouer("Oh", 0.35, 1.2)
		ferveur = math.max(ferveur, 0.25)
		if d.n == maPlace() then
			I.bref(Style.majuscules(T(d.nom)) .. (if d.eus > 1 then "  x" .. d.eus else " !"))
		end
	end,
	Defi = function(n)
		jouer("Achat", 0.6)
		I.bref(T("DÉFI RÉUSSI") .. "  +" .. n, Style.Vif)
	end,
	Attente = function(nom)
		I.annoncer(nom, T("Ton club jouera au prochain match"), Style.Cyan, 3)
	end,
	Arret = function(a)
		jouer("Oh", 0.7, 1.1)
		ferveur = math.max(ferveur, 0.45)
		if a.n == maPlace() then
			I.annoncer(T("ARRÊT !"), nil, Style.Or, 1.4)
		end
	end,
	Tacle = function(x)
		if x.n == maPlace() then
			jouer("Clic", 0.5, 1.3)
		end
	end,
	Recap = function(r)
		gains = r
	end,
	Niveau = function(n) -- hors de la fin de match : juste une annonce
		jouer("Achat", 0.6)
		I.bref(T("NIVEAU") .. " " .. n .. " !", Style.Cyan)
	end,
	Gain = function(g)
		I.gain(g.n)
	end,
	Achat = function(a)
		Menu.achat(a.rep)
	end,
	MiTemps = function(s)
		jouer("Sifflet", 0.6)
		I.annoncer(T("MI-TEMPS"), s[1] .. " - " .. s[2], Style.Cyan, 4)
	end,
	Prolongation = function()
		I.annoncer(T("BUT EN OR"), T("Le prochain but gagne"), Style.Or, 4)
	end,
	But = function(b)
		charge = nil
		local quand, ou = os.clock(), Ballon.p
		dansLeBut = b
		jouer("Clameur", 1)
		jouer("Explosion", if b.eq == 1 then 1.5 else 0.6)
		jouer("Sifflet", 0.4)
		ferveur, Camera.secousse = 2.2, 0.8
		if b.eq == 1 then
			tifoFin = quand + 9
			Ambiance.chanter(16, 2)
		else
			jouer("Deception", 3)
		end
		Reglages.vibrer(1, 0.7)
		if b.eq == 1 then
			fumer(1, 9)
		end
		local c = Style.club(workspace:GetAttribute("Club" .. b.eq))
		confettis(V(0, 0, ou.Z - math.sign(ou.Z) * 8), c.c1, c.c2)
		I.but(b, 3.4)
		-- Le buteur fête, ses partenaires aussi, les autres baissent la tête
		task.delay(0.6, function() -- sur le banc aussi
			for i = 1, 2 do
				local m = workspace:FindFirstChild("Entraineur" .. i)
				if m then
					Gestes.jouer(m, if i == b.eq then "Bras" else "Deception", 1)
				end
			end
		end)
		task.delay(0.9, function()
			for id = 1, 2 * Config.Joueurs do
				local m = corps(id)
				if m then
					local ami = (if id <= Config.Joueurs then 1 else 2) == b.eq
					task.delay(math.random() * 0.5, function()
						local g = if id == b.n then b.joie elseif ami then "Bras" elseif math.random() < 0.6 then "Deception" else nil
						if g and phase() == "But" then
							Gestes.jouer(m, g, 1)
							Ralenti.geste(id, g, 1)
						end
					end)
				end
			end
		end)
		task.delay(3.7, function()
			if phase() == "But" and dansLeBut == b and not Menu.ouvert then
				passe = false
				I.volet(b.eq)
				I.coin.Visible = true
				Ralenti.jouer(quand, corps, function()
					return phase() == "But" and not Menu.ouvert and not passe
				end, ou)
				I.coin.Visible = false
				if phase() == "But" then
					I.volet(b.eq)
				end
			end
		end)
	end,
	Carriere = function(v)
		Menu.carriere(v.c, v.x)
		if v.x and v.x.joue then
			dernierSacre = v.x
		end
	end,
	Avis = function(mot)
		Menu.avis(T(mot), Style.Or)
	end,
	Fin = function(f)
		jouer("Sifflet", 0.6)
		jouer("Clameur", 0.8)
		ferveur = 2
		arretFilm = f.n or 0
		task.delay(1.5, function()
			if phase() == "Fin" and not Menu.ouvert then
				if siffle() then
					return -- il lit son rapport
				end
				local eq, r = if maPlace() > 0 then monEquipe() else 0, gains
				gains = nil
				if r then -- d'abord ce qu'on a gagné, puis les notes de tout le monde
					local vu = false
					local function notes()
						if not vu and phase() == "Fin" and not Menu.ouvert then
							I.recap(nil)
							I.bilan(f, eq)
						end
						vu = true
					end
					I.recap(r, notes)
					task.delay(8, notes)
				else
					I.bilan(f, eq)
				end
				local s = dernierSacre
				dernierSacre = nil
				if s and s.trophee then
					I.annoncer(T(s.trophee), T("TROPHÉE GAGNÉ !"), Style.Or, 4)
				elseif s and s.titre then
					I.annoncer(T("CHAMPION !"), T("CHAMPIONNAT"), Style.Or, 4)
				end
			end
		end)
	end,
}
Jeu.OnClientEvent:Connect(function(cle, v)
	local f = RECUS[cle]
	if f then
		f(v)
	end
end)

------------------------------------------------ déplacement : on lance et on freine, avec du poids
RunService:BindToRenderStep("Courir", Enum.RenderPriority.Input.Value + 1, function(dt)
	local c, r, h = perso()
	if not h or not r or not enPiste() then
		return
	end
	local t = os.clock()
	if c:GetAttribute("Fige") or Siffler.question or phase() == "Presentation" or phase() == "Fin" then
		elan = Vector3.zero
		h.WalkSpeed = 0
		h:Move(Vector3.zero, false)
		local d = demande() -- il peut quand même s'orienter avant de jouer la balle
		if jaiLaBalle() and d.Magnitude > 0.2 then
			r.CFrame = r.CFrame:Lerp(CFrame.lookAt(r.CFrame.Position, r.CFrame.Position + d), math.min(1, dt * 7))
		end
		return
	end
	if ruee and t < ruee.fin then
		elan = ruee.dir * ruee.v
	elseif t < sol then
		ruee = nil
		elan *= math.max(0, 1 - dt * 9)
	else
		ruee = nil
		local d = demande()
		local veut = sprint and d.Magnitude > 0.5 and not essouffle and not charge
		local physique = if siffle() then Menu.physique() else 0
		local duree = Config.Endurance.duree * (if siffle() then 1.15 + physique * 0.14 else 1 + Config.talent(moi, "Endurance"))
		endurance = math.clamp(endurance + (if veut then -dt / duree else dt / Config.Endurance.retour), 0, 1)
		if endurance <= 0 then
			essouffle = true
		elseif endurance > 0.22 then
			essouffle = false
		end
		local v = (if veut then Config.Vitesse.course else Config.Vitesse.marche) * (if siffle() then 1.06 + physique * 0.02 else 1 + Config.talent(moi, "Vitesse")) * (if jaiLaBalle() then Config.Vitesse.balle else 1) * (if charge then 0.72 else 1) * (if contient then 0.6 else 1)
		local but = d * v
		elan += (but - elan) * math.min(1, dt * (if d.Magnitude < 0.05 then 6.5 else 4.6 * (if siffle() then 1 else Profil.elan(moi))))
		if elan.Magnitude < 0.6 and d.Magnitude < 0.05 then
			elan = Vector3.zero
		end
	end
	h.WalkSpeed = elan.Magnitude
	h:Move(if elan.Magnitude > 0.5 then elan.Unit else Vector3.zero, false)
end)

------------------------------------------------ les corps : tous ceux qui sont debout, animés ici
local vivants, prochainAppel = {}, 0
local function animer(t, dt)
	if t > prochainAppel then
		prochainAppel, vivants = t + 0.5, {}
		for _, m in workspace:GetChildren() do
			if m:FindFirstChild("Tenue") and m:FindFirstChild("HumanoidRootPart") and not m:GetAttribute("Assis") and m.Name ~= "Double" then
				table.insert(vivants, m)
				Gestes.taire(m)
			end
		end
	end
	local oeil, regard = cam.CFrame.Position, cam.CFrame.LookVector
	for _, m in vivants do
		local r = m.Parent and m:FindFirstChild("HumanoidRootPart")
		if r then
			local d = r.CFrame.Position - oeil
			local n = d.Magnitude
			local num = m:GetAttribute("Num")
			local gb = (num == 1 or num == Config.Joueurs + 1) and (Ballon.p - r.CFrame.Position).Magnitude < 110
			Gestes.vivre(m, dt, Ballon.p, if n > 20 and d.Unit:Dot(regard) < 0.3 then 6 elseif n > 200 then 4 elseif n > 100 then 2 else 1, if gb then 1 else 0)
		end
	end
end

------------------------------------------------ chaque image
local debutPresentation, finBut = nil, nil
local enCoulisses, enVeste = false, false
-- Entrée des joueurs sous la pluie : tout le monde garde sa veste jusqu'au coup d'envoi
local function vestes(oui)
	if oui == enVeste and not oui then
		return
	end
	enVeste = oui
	for _, m in connus do
		local n = m.Parent and m:GetAttribute("Num")
		if type(n) == "number" and n > 0 and m:FindFirstChild("Tenue") then
			local c1 = Style.couleurs(if n > Config.Joueurs then 2 else 1)
			Corps.veste(m, if oui then c1 else nil)
		end
	end
end
local dernierePhase, fumee = nil, nil
local derniereSeconde, derniereRadar = 0, 0
RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	if cam.ViewportSize ~= vue then
		vue = cam.ViewportSize
		I.echelle = I.ajuster(vue)
		I.ajusterPanneaux(math.clamp(math.min(vue.X / 844, vue.Y / 390), 0.7, 2.1))
		Siffler.ajuster(math.clamp(math.min(vue.X / 844, vue.Y / 390), 0.7, 2.1))
		Menu.ajuster(vue)
	end
	if t > prochain then
		prochain = t + 0.3
		recenser()
	end
	if not Ralenti.actif then
		Ballon.image(dt, corps)
		Ralenti.enregistrer(corps)
	end
	if not Ralenti.actif then
		animer(t, dt)
	end
	alleger(t, dt)
	ambiance(t, dt)
	manette(dt)
	local c, r = perso()
	local place, ph = maPlace(), phase()
	local surTerrain = enPiste() and r ~= nil and not Menu.ouvert
	I.toile.Visible = surTerrain and enJeu()
	I.affiche(ph == "Presentation" and not Menu.ouvert)
	if ph ~= dernierePhase then
		dernierePhase, passe = ph, false
	end
	I.passer.Visible = enPiste() and not Menu.ouvert and not passe and (ph == "Presentation" or ph == "MiTemps" or ph == "But" and Ralenti.actif)
	if ph ~= "Presentation" then
		debutPresentation = nil
	end
	if ph ~= "Fin" then
		I.bilan(nil)
		I.recap(nil)
	end
	-- Caméra
	local avantCoulisses = enCoulisses
	enCoulisses = false
	if Ralenti.actif then
		-- le ralenti la dirige
	elseif Menu.ouvert or not enPiste() or not r then
		Menu.image(t)
		local o, vise, angle = Menu.vuePoste()
		if o then -- choix du poste : on voit tout le terrain depuis notre but
			Camera.fixe(o, vise, dt, angle, 30)
		else
		if Menu.stades() then
			Camera.survol(t, dt, V(0, 22, 0), 96, 20, 0.12)
		else
			local scene, angleScene = Menu.scene(t)
			enCoulisses = scene ~= nil
			if scene then
				Camera.poser(scene, angleScene)
			else
				Camera.survol(t, dt, V(0, 0, 0), 112, 44, 0.035)
			end
		end
		end
	elseif ph == "Presentation" then
		-- On sort du tunnel, puis on passe devant les joueurs
		debutPresentation = debutPresentation or t
		local u = t - debutPresentation
		if u < 0.1 then
			Camera.couper()
		end
		if u < 2.6 then
			local k = u / 2.6
			k = k * k * (3 - 2 * k)
			Camera.fixe(V(-Config.DemiLargeur - 20.5 + k * 28.5, 6.4, 0), V(0, 12 - k * 6, 0), dt, 66, 30) -- plus loin, le premier rang boucherait la vue
		elseif u < 5 then -- travelling devant les visages
			if u - dt < 2.6 then
				Camera.couper()
			end
			local z = (if monEquipe() == 2 then 1 else -1) * (44 - (u - 2.6) * 15)
			Camera.fixe(V(-10, 5.6, z), V(0, 4.9, z * 0.86), dt, 36, 30)
		else -- caméra sur câble, au-dessus du rond central
			if u - dt < 5 then
				Camera.couper()
			end
			local k = u - 5
			Camera.fixe(V(-34 + k * 5, 30 - k * 4, -52 + k * 9), V(0, 0, 4), dt, 56, 30)
		end
	elseif siffle() and Siffler.cadrer(r, dt) then
		-- il juge : la caméra est à la hauteur de ses yeux
	elseif t < plan and leArbitre() then
		local q = leArbitre().HumanoidRootPart.CFrame
		Camera.fixe(q * V(4.6, 2.2, -9.5), q * V(-0.6, 1.6, 0), dt, 42, 9)
	elseif ph == "But" then
		local m = dansLeBut and corps(dansLeBut.n)
		local q = m and m:FindFirstChild("HumanoidRootPart")
		local ici = if q then q.CFrame.Position else Ballon.p
		finBut = if finBut and t < finBut + 20 then finBut else t
		local u = t - finBut
		if u < 1.4 then
			Camera.fixe(V(ici.X * 0.62, 6.5, ici.Z - math.sign(ici.Z + 0.01) * 21), ici + V(0, 1.5, 0), dt, 50, 4)
		else -- le steadicam tourne autour du buteur
			local a = (u - 1.4) * 0.42 * (if ici.X > 0 then -1 else 1) + (if ici.Z > 0 then math.pi / 2 else -math.pi / 2)
			Camera.fixe(ici + V(math.cos(a) * 11, 3.4, -math.sin(a) * 11), ici + V(0, 1.2, 0), dt, 46, 3.2)
		end
	elseif ph == "Fin" or ph == "MiTemps" then
		local m = ph == "Fin" and corps(arretFilm)
		local q = m and m:FindFirstChild("HumanoidRootPart")
		Camera.survol(t, dt, if q then q.CFrame.Position * plat else V(0, 0, 0), if q then 15 else 104, if q then 6 else 38, 0.18)
	elseif siffle() then
		Camera.arbitre(dt, r, Ballon.p, sprint and elan.Magnitude > 17)
	else
		Camera.jeu(dt, r, sensDe(monEquipe()), Ballon.p, jaiLaBalle(), sprint and elan.Magnitude > 17, gardien())
	end
	if avantCoulisses and not enCoulisses then
		Menu.horsScene()
		Camera.couper()
	end
	-- La pluie : sur l'échauffement de l'accueil, ou sur le match si la météo s'en mêle
	local mouille = workspace:GetAttribute("Pluie") == true
	Pluie.image(if enCoulisses then Coulisses.pluie else mouille and not (Menu.ouvert and Menu.stades()), cam.CFrame, dt, (if Menu.ouvert then 0.16 else 0.3) * Style.volumes.Stade)
	vestes(mouille and ph == "Presentation")
	do -- gros plans : la mise au point suit ce que la caméra regarde
		local net = nil
		if enCoulisses then
			net = cam.CFrame.Position + cam.CFrame.LookVector * 22
		elseif Ralenti.actif then
			net = Ralenti.vise
		elseif not Menu.ouvert and enPiste() then
			if ph == "Presentation" then
				net = V(0, 4.9, cam.CFrame.Position.Z)
			elseif ph == "But" then
				local m = dansLeBut and corps(dansLeBut.n)
				net = m and m:FindFirstChild("HumanoidRootPart") and m.HumanoidRootPart.CFrame.Position or Ballon.p
			elseif t < plan and leArbitre() then
				net = leArbitre().HumanoidRootPart.CFrame.Position
			end
		end
		Effets.image(t, dt, if Ralenti.actif then Ralenti.gens else vivants, niveau, mouille, net, net ~= nil)
		if ph == "Presentation" and fumee ~= "P" then
			fumee = "P"
			fumer(1, 12)
		elseif ph ~= "Presentation" and ph ~= "But" then
			fumee = nil
		end
	end
	-- Boutons selon la situation
	contient = contient and I.toile.Visible and not jaiLaBalle()
	Siffler.image(t, surTerrain and enJeu(), if Menu.ouvert then "" else ph, r, Ballon.p)
	if I.toile.Visible and siffle() then
		I.sprint(sprint, endurance)
		if t > derniereRadar + 0.1 then
			derniereRadar = t
			I.radar(corps, Ballon.p, 1, 0, r.CFrame.Position)
		end
	elseif I.toile.Visible then
		local mien = jaiLaBalle()
		local amie = Ballon.porteur > 0 and (if Ballon.porteur > Config.Joueurs then 2 else 1) == monEquipe()
		local proche = Ballon.libre and (Ballon.p - r.CFrame.Position).Magnitude < 16
		situer(if mien and gardien() and ph == "Jeu" then "Mains" elseif mien then (if ph == "Arret" then "Arret" else "Balle") elseif gardien() then "But" elseif proche then "Libre" elseif amie then "Amie" else "Eux")
		montrerGrille()
		I.sprint(sprint, endurance)
		if t > derniereRadar + 0.1 then
			derniereRadar = t
			I.radar(corps, Ballon.p, sensDe(monEquipe()), place)
		end
	elseif charge then
		charge = nil
	end
	-- Mire et puissance
	if charge and not jaiLaBalle() and not Ballon.libre then
		charge = nil
	end
	mireGui.Enabled = charge ~= nil
	local fort = charge ~= nil and charge.style == "Puissant"
	Camera.serre = if fort then 0.25 + force() * 0.75 elseif charge then force() * 0.3 else 0
	Ballon.aura = fort and force() > 0.3
	I.cinema(if fort then 1 else 0, dt)
	I.puissance(if charge then force() else nil, if charge then T(charge.t.mot) else nil)
	if charge then
		local x, y = visee()
		local s = sensDe(monEquipe())
		cible.CFrame = CFrame.new(-x * s * (CAGE.demi - 1.4), 1 + y * (CAGE.hauteur - 1.6), s * L)
		local couleur = if force() > 0.88 then Style.Rouge else Style.Vif
		anneauBord.Color, pointMire.BackgroundColor3 = couleur, couleur
	end
	for i, x in buts do
		x.g.Enabled = I.toile.Visible and not siffle()
		x.p.CFrame = CFrame.new(0, CAGE.hauteur + 7, (if i == 1 then L else -L) * sensDe(monEquipe()))
	end
	-- Flèches
	fleche.Enabled, fleche.Adornee = surTerrain and enJeu() and not siffle(), r
	local q = if surTerrain and jaiLaBalle() and not charge then prevu(regard(), r.CFrame.Position) else nil
	receveur.Enabled = q ~= nil
	if q then
		receveur.Adornee, receveurNom.Text = q:FindFirstChild("HumanoidRootPart"), q:GetAttribute("Affiche") or ""
	end
	if t > derniereSeconde + 0.25 then
		derniereSeconde = t
		habillerTribunes()
		I.tableau()
		I.pieces.Text = Menu.milliers(moi:GetAttribute("Pieces") or 0)
		for _, e in ecrans do
			for eq = 1, 2 do
				Style.mettreBlason(e.b[eq], workspace:GetAttribute("Club" .. eq))
			end
			local s = workspace:GetAttribute("Temps") or 0
			e.score.Text, e.temps.Text = (workspace:GetAttribute("Score1") or 0) .. "-" .. (workspace:GetAttribute("Score2") or 0), string.format("%d:%02d", s // 60, s % 60)
		end
		if Menu.ouvert then
			Menu.actualiser()
			Menu.match()
		end
	end
end)

------------------------------------------------ entrée et sortie du terrain
local function suivrePlace()
	grilleCle = nil -- l'arbitre a pu vider les boutons
	I.arbitrer(siffle())
	if enPiste() then
		Menu.ouvrir(false)
		task.spawn(I.volet, monEquipe())
		Camera.versBut(sensDe(monEquipe()))
		Camera.couper()
		elan, endurance, sprint, ruee, sol = Vector3.zero, 1, false, nil, 0
	else
		Menu.ouvrir(true)
	end
end
moi:GetAttributeChangedSignal("Place"):Connect(suivrePlace)
moi:GetAttributeChangedSignal("Siffle"):Connect(suivrePlace)
moi:GetAttributeChangedSignal("Club"):Connect(Menu.fini)
moi:GetAttributeChangedSignal("Profil"):Connect(Menu.profil)
local function retrouverVue() -- la caméra choisie la dernière fois
	local n = moi:GetAttribute("Vue")
	if type(n) == "number" and n ~= Camera.mode then
		Camera.choisir(n)
	end
end
moi:GetAttributeChangedSignal("Vue"):Connect(retrouverVue)
retrouverVue()
local function retrouverReglages() -- une seule fois : ensuite c'est le joueur qui décide
	if moi:GetAttribute("Reglages") and not Reglages.lu then
		Reglages.lu = true
		Reglages.lire(moi.PlayerGui)
	end
end
moi:GetAttributeChangedSignal("Reglages"):Connect(retrouverReglages)
retrouverReglages()
Menu.fini()
Menu.profil()
suivrePlace()
moi:SetAttribute("InterfacePrete", true)
Action:FireServer("Carriere", "Voir")
