-- Les réglages du joueur : langue, touches, sons, image. Gardés avec sa partie.
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local T = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Textes"))
local Action = game:GetService("ReplicatedStorage"):WaitForChild("Action")
local moi = game:GetService("Players").LocalPlayer
local R = {}
-- Ce que font les touches, dans l'ordre de la page
R.Gestes = { "A1", "A2", "A3", "A4", "A5", "A6", "A7", "A8", "A9", "Sprint", "Famille", "Vue", "Menu" }
R.Modeles = {
	Classique = { A1 = "ButtonB", A2 = "ButtonA", A3 = "ButtonX", A4 = "ButtonY", A5 = "ButtonR1", A6 = "DPadUp", A7 = "DPadRight", A8 = "DPadDown", A9 = "DPadLeft", Sprint = "ButtonR2", Famille = "ButtonL1", Vue = "ButtonR3", Menu = "ButtonSelect" },
	Gachettes = { A1 = "ButtonR2", A2 = "ButtonA", A3 = "ButtonX", A4 = "ButtonY", A5 = "ButtonB", A6 = "DPadUp", A7 = "DPadRight", A8 = "DPadDown", A9 = "DPadLeft", Sprint = "ButtonL2", Famille = "ButtonR1", Vue = "ButtonL1", Menu = "ButtonSelect" },
}
R.Clavier = { A1 = "Space", A2 = "E", A3 = "One", A4 = "Two", A5 = "Three", A6 = "Four", A7 = "Five", A8 = "Six", A9 = "Seven", Sprint = "LeftShift", Famille = "R", Vue = "V", Menu = "M" }
local DEFAUT = { langue = "", musique = 7, stade = 10, effets = 10, qualite = "Auto", flou = true, secousses = true, vitesse = 5, boutons = 2, sprint = "Maintenir", vibrations = true }
local RESERVEES = { Escape = true, ButtonStart = true, Slash = true, Unknown = true, Thumbstick1 = true, Thumbstick2 = true, W = true, A = true, S = true, D = true, Up = true, Down = true, Left = true, Right = true, Z = true, Q = true }
R.v = table.clone(DEFAUT)
R.manette, R.clavier = table.clone(R.Modeles.Classique), table.clone(R.Clavier)
local suites, parTouche = {}, {}
function R.quand(f)
	table.insert(suites, f)
	f()
end
local function indexer()
	parTouche = {}
	for _, l in { R.clavier, R.manette } do
		for geste, touche in l do
			parTouche[touche] = geste
		end
	end
end
indexer()
-- Le geste d'une touche, ou nil
function R.geste(touche)
	return parTouche[touche.Name]
end
local function prevenir()
	indexer()
	for _, f in suites do
		f()
	end
end
-- Un seul envoi quand on touche dix curseurs d'affilée
local envoi = 0
local function garder()
	envoi += 1
	local n = envoi
	task.delay(0.8, function()
		if n == envoi then
			local d = table.clone(R.v)
			d.manette, d.clavier = R.manette, R.clavier
			Action:FireServer("Reglages", HttpService:JSONEncode(d))
		end
	end)
end
function R.changer(cle, valeur)
	R.v[cle] = valeur
	prevenir()
	garder()
end
function R.estManette(nom)
	return string.sub(nom, 1, 6) == "Button" or string.sub(nom, 1, 4) == "DPad"
end
-- Donne une touche à un geste ; si elle servait déjà, les deux s'échangent. Rend "Non", "Echange" ou "Oui"
function R.attribuer(genre, geste, touche)
	local l = R[genre]
	local nom = touche.Name
	if RESERVEES[nom] or R.estManette(nom) ~= (genre == "manette") then
		return "Non"
	end
	local avant, rep = l[geste], "Oui"
	for autre, t in l do
		if t == nom and autre ~= geste then
			l[autre], rep = avant, "Echange"
		end
	end
	l[geste] = nom
	prevenir()
	garder()
	return rep
end
function R.modele(genre, nom)
	R[genre] = table.clone(if genre == "manette" then R.Modeles[nom] else R.Clavier)
	prevenir()
	garder()
end
function R.estModele(nom)
	for g, t in R.Modeles[nom] do
		if R.manette[g] ~= t then
			return false
		end
	end
	return true
end
function R.remettre()
	local l = R.v.langue
	R.v = table.clone(DEFAUT)
	R.v.langue = l
	R.manette, R.clavier = table.clone(R.Modeles.Classique), table.clone(R.Clavier)
	prevenir()
	garder()
end
function R.langue(l, racine)
	T.changer(l, racine)
	R.changer("langue", l)
end
-- Ce que le serveur avait gardé
function R.lire(racine)
	local texte = moi:GetAttribute("Reglages")
	if type(texte) ~= "string" or texte == "" then
		return
	end
	local ok, d = pcall(HttpService.JSONDecode, HttpService, texte)
	if not ok or type(d) ~= "table" then
		return
	end
	for cle, v in DEFAUT do
		if type(d[cle]) == type(v) then
			R.v[cle] = d[cle]
		end
	end
	for _, genre in { "manette", "clavier" } do
		for geste, t in if type(d[genre]) == "table" then d[genre] else {} do
			if R[genre][geste] and type(t) == "string" then
				R[genre][geste] = t
			end
		end
	end
	if R.v.langue ~= "" then
		T.changer(R.v.langue, racine)
	end
	prevenir()
end

------------------------------------------------ l'appareil en main : "tactile", "clavier" ou "manette"
R.appareil = if UserInputService.TouchEnabled then "tactile" elseif UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then "manette" else "clavier"
local function appareil(genre)
	local nom = genre.Name
	local a = if nom == "Touch" then "tactile" elseif string.sub(nom, 1, 7) == "Gamepad" then "manette" elseif nom == "Keyboard" or string.sub(nom, 1, 5) == "Mouse" then "clavier" else nil
	if a == "clavier" and nom ~= "Keyboard" and R.appareil == "tactile" and UserInputService.TouchEnabled then
		return -- un doigt envoie aussi de faux événements de souris
	end
	if a and a ~= R.appareil then
		R.appareil = a
		prevenir()
	end
end
UserInputService.LastInputTypeChanged:Connect(appareil)
R.noter = appareil

------------------------------------------------ nom et dessin d'une touche
local COURTS = {
	Space = "ESP", LeftShift = "MAJ", LeftControl = "CTRL", LeftAlt = "ALT", Tab = "TAB", Return = "ENTR", Backspace = "RET", CapsLock = "VERR",
	One = "1", Two = "2", Three = "3", Four = "4", Five = "5", Six = "6", Seven = "7", Eight = "8", Nine = "9", Zero = "0",
	ButtonA = "A", ButtonB = "B", ButtonX = "X", ButtonY = "Y", ButtonR1 = "RB", ButtonL1 = "LB", ButtonR2 = "RT", ButtonL2 = "LT", ButtonR3 = "RS", ButtonL3 = "LS", ButtonSelect = "VIEW",
	DPadUp = "↑", DPadDown = "↓", DPadLeft = "←", DPadRight = "→",
}
function R.nom(touche)
	if not R.estManette(touche) and #touche == 1 then -- la lettre dépend du clavier (AZERTY, QWERTZ...)
		local ok, l = pcall(function()
			return UserInputService:GetStringForKeyCode(Enum.KeyCode[touche])
		end)
		if ok and type(l) == "string" and l ~= "" then
			return string.upper(l)
		end
	end
	return if COURTS[touche] then T(COURTS[touche]) else string.upper(touche)
end
-- Écrit la touche dans une étiquette ; à la manette, le vrai dessin du bouton (croix, rond... ou A, B...)
function R.dessiner(etiquette, touche)
	local image = nil
	if R.estManette(touche) then
		pcall(function()
			image = UserInputService:GetImageForKeyCode(Enum.KeyCode[touche])
		end)
	end
	local i = etiquette:FindFirstChild("Dessin")
	local oui = type(image) == "string" and image ~= ""
	if oui and not i then
		i = Instance.new("ImageLabel")
		i.Name, i.BackgroundTransparency, i.AnchorPoint, i.Position, i.Size = "Dessin", 1, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(1, 2, 1, 2)
		i.ScaleType, i.ZIndex, i.Parent = Enum.ScaleType.Fit, etiquette.ZIndex + 1, etiquette
	end
	if i then
		i.Visible, i.Image = oui, if oui then image else ""
	end
	etiquette.Text = if oui then "" else R.nom(touche)
end
-- Petite secousse dans la manette
function R.vibrer(force, duree)
	if not R.v.vibrations or R.appareil ~= "manette" then
		return
	end
	pcall(function()
		local H = game:GetService("HapticService")
		local qui = UserInputService:GetLastInputType()
		H:SetMotor(qui, Enum.VibrationMotor.Large, force)
		task.delay(duree, function()
			H:SetMotor(qui, Enum.VibrationMotor.Large, 0)
		end)
	end)
end
return R
