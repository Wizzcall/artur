-- Réglages : quatre langues, touches au choix, menus et match à la manette, sauvegarde contrôlée par le serveur.
-- lune run tests/reglages [dossier]   (exporte les écrans)
local T = require("./moteur")
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local ws, V, verifier = T.ws, (T.roblox :: any).Vector3, T.verifier
local dossier, langue = process.args[1], process.args[2] -- langue : démarre et exporte dans cette langue
if dossier == "-" then dossier = nil end
math.randomseed(5)
ws.CurrentCamera.ViewportSize = (T.roblox :: any).Vector2.new(844, 390)
local E = (T.roblox :: any).Enum
local uis = T.jeu:GetService("UserInputService")
uis.KeyboardEnabled, uis.TouchEnabled = false, true
if langue then T.langue = langue .. "-xx" end
T.lancer(T.jeu:GetService("ServerScriptService").Server.Principal)
T.stockage["j_1"] = { Profil = "Buteur,Athletique,Sorti,Moyennes," } -- son joueur est déjà créé
local a = T.ajouter("Alice", 1)
T.Players.LocalPlayer = a
local avant = {}
T.suivre = function()
	local p = a:GetAttribute("Place")
	if a:GetAttribute("Club") ~= avant.c then avant.c = a:GetAttribute("Club") T.signalDe(a, "attrClub"):Fire() end
	if p ~= avant.p then avant.p = p T.signalDe(a, "attrPlace"):Fire() end
	if a:GetAttribute("Reglages") ~= avant.r then avant.r = a:GetAttribute("Reglages") T.signalDe(a, "attrReglages"):Fire() end
	if a:GetAttribute("Stade") ~= avant.s then avant.s = a:GetAttribute("Stade") T.signalDe(a, "attrStade"):Fire() end
	if ws:GetAttribute("StadeDuMatch") ~= avant.m then avant.m = ws:GetAttribute("StadeDuMatch") T.signalDe(ws, "attrStadeDuMatch"):Fire() end
end
local CL = T.jeu:GetService("StarterPlayer").StarterPlayerScripts.Client
local TX = T.require(T.jeu:GetService("ReplicatedStorage").Shared.Textes)
-- Tous les mots passés à T doivent exister ; les noms propres sont connus
local en = T.require(T.jeu:GetService("ReplicatedStorage").Shared.Langues.en)
local manque = {}
local PROPRES = { EUROPE = true, ["FRANCE 2"] = true, ["NOVA ARENA"] = true, ["OLD ROAD"] = true, VIEW = true }
local mt = getmetatable(TX)
local vraiT = mt.__call
mt.__call = function(s, cle)
	if en[cle] == nil and not PROPRES[cle] and #cle > 2 and string.find(cle, "%a") then manque[cle] = true end
	return vraiT(s, cle)
end
T.lancer(CL.Principal)
T.avancer(0.6)
local pg, GS = a.PlayerGui, T.jeu:GetService("GuiService")
local jeu, menu = pg.Football, pg.Menu
local R, Camera = T.require(CL.Reglages), T.require(CL.Camera)
local IDS = {}
local function noeud(o)
	local e = { k = o.ClassName, n = o.Name, e = {} }
	if o:IsA("GuiObject") then
		local p, t = o.Position, o.Size
		e.p, e.t = { p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset }, { t.X.Scale, t.X.Offset, t.Y.Scale, t.Y.Offset }
		e.a, e.c = { o.AnchorPoint.X, o.AnchorPoint.Y }, { o.BackgroundColor3.R, o.BackgroundColor3.G, o.BackgroundColor3.B, o.BackgroundTransparency }
		e.v, e.z, e.r, e.clip = o.Visible, o.ZIndex, o.Rotation, o.ClipsDescendants
		if o:IsA("TextLabel") or o:IsA("TextButton") then e.x = { t = o.Text, s = o.TextSize, f = o.FontFace.Family, g = o.FontFace.Weight.Name, c = { o.TextColor3.R, o.TextColor3.G, o.TextColor3.B, o.TextTransparency }, h = o.TextXAlignment.Name, w = o.TextWrapped } end
		if o:IsA("ImageLabel") or o:IsA("ImageButton") then e.img, e.ic, e.ir = o.Image, { o.ImageColor3.R, o.ImageColor3.G, o.ImageColor3.B }, { o.ImageRectOffset.X, o.ImageRectOffset.Y, o.ImageRectSize.X, o.ImageRectSize.Y } end
	elseif o:IsA("UICorner") then e.u = { o.CornerRadius.Scale, o.CornerRadius.Offset }
	elseif o:IsA("UIStroke") then e.st = { o.Color.R, o.Color.G, o.Color.B, o.Transparency, o.Thickness, o.ApplyStrokeMode.Name, o.Enabled }
	elseif o:IsA("UIScale") then e.sc = o.Scale
	elseif o:IsA("UIGradient") then
		local c, q = {}, {}
		for _, k in o.Color.Keypoints do table.insert(c, { k.Time, k.Value.R, k.Value.G, k.Value.B }) end
		for _, k in o.Transparency.Keypoints do table.insert(q, { k.Time, k.Value }) end
		e.g = { c, q, o.Rotation }
	end
	for _, f in o:GetChildren() do table.insert(e.e, noeud(f)) end
	return e
end
local function ecran(nom)
	if dossier then
		local l = {}
		for _, g in { jeu, menu } do if g.Enabled then table.insert(l, noeud(g)) end end
		fs.writeFile(dossier .. "/ui_" .. nom .. ".json", serde.encode("json", l))
	end
end
local function tous(racine, f) for _, o in racine:GetDescendants() do f(o) end end
local function textes() -- chemin -> texte, pour tout ce qui s'affiche
	local l, n = {}, {}
	for _, g in { menu, jeu } do
		tous(g, function(o)
			if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text ~= "" then
				local c = o:GetFullName()
				n[c] = (n[c] or 0) + 1
				l[c .. "#" .. n[c]] = o.Text
			end
		end)
	end
	return l
end
local function onglet(n) menu.Toile["Onglet" .. n].Activated:Fire() T.avancer(0.4) end
local function touche(k, oui, genre)
	local e = { KeyCode = k, UserInputType = genre or (if string.find(k.Name, "^Button") or string.find(k.Name, "^DPad") then E.UserInputType.Gamepad1 else E.UserInputType.Keyboard), Position = V.new(0, 0, 0) }
	if oui ~= false then uis.InputBegan:Fire(e, true) end -- « true » : Roblox s'en est déjà servi, ça doit marcher quand même
	if oui ~= true then uis.InputEnded:Fire(e, true) end
end

for _, o in { "MATCH", "CARRIÈRE", "STADES", "ENTRAÎNEMENT", "BOUTIQUE", "DÉFIS", "PROGRESSER", "AIDE", "RÉGLAGES", "ACCUEIL" } do
	onglet(o)
end
for _, n in { "Collection", "Drib", "Effet", "Joie", "Crampons" } do menu.Toile.Pages.BOUTIQUE.Rayons[n].Activated:Fire() T.avancer(0.2) end

local RG = menu.Toile.Pages["RÉGLAGES"]
if langue then -- une partie lancée directement dans cette langue : référence, et écrans à regarder
	verifier("langue de l'appareil : " .. TX.langue, TX.langue == langue)
	for _, o in { "MATCH", "CARRIÈRE", "BOUTIQUE", "DÉFIS", "PROGRESSER", "AIDE", "RÉGLAGES", "ACCUEIL" } do
		onglet(o)
		ecran(langue .. "_" .. o)
	end
	menu.Toile.Pages.ACCUEIL.MonNiveau.Activated:Fire() T.avancer(0.3) ecran(langue .. "_NIVEAUX")
	onglet("ACCUEIL")
	menu.Toile.Pages.ACCUEIL.MonJoueur.Activated:Fire() T.avancer(0.3)
	local CH = menu.Toile.Pages.JOUEUR.Choix
	for i = 1, 4 do CH["Etape" .. i].Activated:Fire() T.avancer(0.3) ecran(langue .. "_J" .. i) end
	CH.Etape1.Activated:Fire() CH.Precedent.Activated:Fire() T.avancer(0.3)
	onglet("RÉGLAGES")
	for _, z in { "MANETTE", "CLAVIER", "SON", "IMAGE ET CONFORT" } do
		RG["Onglet" .. z].Activated:Fire() T.avancer(0.2)
		ecran(langue .. "_R_" .. string.sub(z, 1, 5))
	end
else
	verifier("français par défaut ici", TX.langue == "fr")
	onglet("RÉGLAGES")
	verifier("la page s'ouvre sur les langues", RG.Visible and RG.ZoneLANGUE.Visible)
	local fr = textes()
	for _, l in { "de", "es", "en", "fr" } do
		RG.ZoneLANGUE[l].Activated:Fire()
		T.avancer(1.2)
		local d, pareils, exemple = T.require(T.jeu:GetService("ReplicatedStorage").Shared.Langues[if l == "fr" then "de" else l]), 0, nil
		local reste = {}
		for c, t in textes() do
			if l == "fr" then
				if fr[c] and fr[c] ~= t and not string.find(c, "Zone") and not string.find(t, "%d") then table.insert(reste, fr[c] .. " -> " .. t) end
			elseif d[t] and d[t] ~= t and fr[c] == t and not string.find(c, "ZoneLANGUE") and not string.find(c, "QTir") then -- « TIR » abrège aussi TIRO
				table.insert(reste, t)
			end
		end
		if l == "de" and process.env.PAREILS then
			local vu = {}
			for c, t in textes() do if fr[c] == t and string.find(t, "%a%a%a") and not vu[t] then vu[t] = true T.ecrire("   pareil :", t) end end
		end
		verifier("tout passe en " .. l .. (if #reste > 0 then " ; reste : " .. table.concat(reste, " | ") else ""), #reste == 0)
	end
	RG.ZoneLANGUE.de.Activated:Fire() T.avancer(1.2)
	verifier("langue gardée sur le serveur", string.find(a:GetAttribute("Reglages") or "", '"de"') ~= nil)
	-- Manette
	menu.Toile.Pages["RÉGLAGES"].OngletMANETTE.Activated:Fire()
	local zm = RG.ZoneMANETTE
	zm.A1.Activated:Fire() T.avancer(0.1)
	verifier("attend une touche", zm.A1.Touche.Text == "?")
	touche(E.KeyCode.ButtonX)
	verifier("tir sur X, et l'ancien geste de X prend B", R.manette.A1 == "ButtonX" and R.manette.A3 == "ButtonB" and zm.A1.Touche.Text == "X" and zm.A3.Touche.Text == "B")
	zm.A2.Activated:Fire() touche(E.KeyCode.ButtonStart)
	verifier("START refusé", R.manette.A2 == "ButtonA")
	touche(E.KeyCode.ButtonL3)
	verifier("puis L3 accepté", R.manette.A2 == "ButtonL3")
	zm.Gachettes.Activated:Fire()
	verifier("modèle gâchettes", R.manette.A1 == "ButtonR2" and R.manette.Sprint == "ButtonL2")
	zm.Classique.Activated:Fire()
	RG.OngletCLAVIER.Activated:Fire()
	local zc = RG.ZoneCLAVIER
	zc.A1.Activated:Fire() touche(E.KeyCode.W)
	verifier("W reste pour courir", R.clavier.A1 == "Space")
	touche(E.KeyCode.F)
	verifier("tir sur F", R.clavier.A1 == "F")
	T.avancer(1.5)
	verifier("touches gardées", string.find(a:GetAttribute("Reglages"), '"F"') ~= nil)
	zc.Clavier.Activated:Fire()
	-- Sons et image
	RG.OngletSON.Activated:Fire()
	RG.ZoneSON.R3.Rail.C4.Activated:Fire() RG.ZoneSON.R3.Moins.Activated:Fire()
	local Style = T.require(CL.Style)
	verifier("effets à 3 sur 10", R.v.effets == 3 and math.abs(Style.volumes.Effets - 0.3) < 1e-6)
	for _ = 1, 12 do RG.ZoneSON.R2.Moins.Activated:Fire() end
	T.avancer(3)
	verifier("stade muet", R.v.stade == 0 and ws.SonsTribunes.Ambiance.Volume < 0.01 and ws.SonsTribunes.Foule.Volume < 0.01 and ws.SonsTribunes.Tribune.Volume < 0.01 and ws.SonsTribunes.Chant0.Volume < 0.01)
	RG["OngletIMAGE ET CONFORT"].Activated:Fire()
	local zi = RG["ZoneIMAGE ET CONFORT"]
	zi.R3.Choix2.Activated:Fire()
	verifier("secousses coupées", Camera.calme == true)
	zi.R1.Choix3.Activated:Fire() T.avancer(1.2)
	verifier("image légère : plus d'ombres", T.jeu:GetService("Lighting").GlobalShadows == false)
	zi.R1.Choix2.Activated:Fire() T.avancer(1.2)
	verifier("image belle : les ombres reviennent", T.jeu:GetService("Lighting").GlobalShadows == true)
	zi.R5.Plus.Activated:Fire() T.avancer(0.2)
	verifier("gros boutons", math.abs(jeu.Match:FindFirstChildOfClass("UIScale").Scale - 1.1) < 0.01)
	zi.Remettre.Activated:Fire() T.avancer(1.2)
	verifier("tout remis, la langue reste", R.v.effets == 10 and not Camera.calme and TX.langue == "de" and R.v.langue == "de")
	-- Le serveur ne garde que ce qu'il connaît
	local Action = T.jeu:GetService("ReplicatedStorage").Action
	local garde = a:GetAttribute("Reglages")
	for _, x in { 12, "{", string.rep("a", 4000), '"texte"', "[1,2]" } do Action:FireServer("Reglages", x) T.avancer(0.5) end
	local d = serde.decode("json", a:GetAttribute("Reglages"))
	verifier("données folles ignorées", d.virus == nil)
	Action:FireServer("Reglages", '{"virus":"x","musique":9e9,"langue":"<b>","manette":{"A1":"Button<","A2":"ButtonY","Z":"Q"},"flou":"oui"}') T.avancer(0.5)
	d = serde.decode("json", a:GetAttribute("Reglages"))
	verifier("nettoyées : " .. a:GetAttribute("Reglages"), d.virus == nil and d.musique == 10 and d.langue == nil and d.manette.A1 == nil and d.manette.A2 == "ButtonY" and d.manette.Z == nil and d.flou == nil)
	-- Menus à la manette
	onglet("ACCUEIL")
	menu.Toile.Pages.ACCUEIL.MonJoueur.Activated:Fire() T.avancer(0.3)
	touche(E.KeyCode.ButtonR1) T.avancer(0.2)
	local PJ = menu.Toile.Pages.JOUEUR
	verifier("mon joueur à la manette : on reste sur la page, SUIVANT est choisi", PJ.Visible and GS.SelectedObject and GS.SelectedObject.Name == "Suivant")
	ecran("joueur_manette")
	GS.SelectedObject.Activated:Fire() T.avancer(0.2)
	touche(E.KeyCode.ButtonB) T.avancer(0.2)
	verifier("B revient d'une étape", PJ.Choix.Zone1.Visible)
	touche(E.KeyCode.ButtonB) T.avancer(0.3)
	verifier("B encore : accueil", menu.Toile.Pages.ACCUEIL.Visible)
	touche(E.KeyCode.ButtonR1) T.avancer(0.2)
	verifier("la manette est reconnue, un bouton est choisi : " .. tostring(GS.SelectedObject and GS.SelectedObject.Name), R.appareil == "manette" and GS.SelectedObject ~= nil)
	verifier("R1 : page suivante", menu.Toile.Pages.MATCH.Visible)
	GS.SelectedObject.Activated:Fire() T.avancer(0.3)
	verifier("club choisi, on passe au poste", menu.Toile.Pages.MATCH.Compo.Visible)
	touche(E.KeyCode.ButtonB) T.avancer(0.2)
	verifier("B revient au club", menu.Toile.Pages.MATCH.Choix.Visible)
	GS.SelectedObject = nil T.avancer(0.2) GS.SelectedObject.Activated:Fire() T.avancer(0.3)
	verifier("JOUER est choisi", GS.SelectedObject and GS.SelectedObject.Name == "Jouer")
	GS.SelectedObject.Activated:Fire()
	T.avancer(20, function() return not menu.Enabled end)
	verifier("sur le terrain", not menu.Enabled and a:GetAttribute("Place") > 0)
	T.avancer(0.3)
	verifier("plus aucun bouton choisi", GS.SelectedObject == nil)
	T.avancer(20, function() return jeu.Passer.Visible or ws:GetAttribute("Phase") == "Jeu" end)
	if jeu.Passer.Visible then touche(E.KeyCode.ButtonA) T.avancer(0.1) verifier("A passe la scène", not jeu.Passer.Visible) end
	T.avancer(60, function() return ws:GetAttribute("Phase") == "Jeu" and jeu.Match.Visible end)
	verifier("étiquettes de la manette sur les boutons", jeu.Match.A1.Touche.Visible and jeu.Match.A1.Touche.Text == "B" and jeu.Match.Touche.Text == "LB")
	ecran("hud_manette")
	local c0 = ws.CurrentCamera.CFrame.LookVector
	uis.InputChanged:Fire({ KeyCode = E.KeyCode.Thumbstick2, UserInputType = E.UserInputType.Gamepad1, Position = V.new(1, 0, 0) })
	T.avancer(0.5)
	verifier("stick droit : la vue tourne", (ws.CurrentCamera.CFrame.LookVector - c0).Magnitude > 0.3)
	uis.InputChanged:Fire({ KeyCode = E.KeyCode.Thumbstick2, UserInputType = E.UserInputType.Gamepad1, Position = V.new(0, 0, 0) })
	a:SetAttribute("Commande", V.new(0, 0, -1))
	touche(E.KeyCode.ButtonR2, true) T.avancer(1)
	local vite = a.Character.Humanoid.WalkSpeed
	touche(E.KeyCode.ButtonR2, false) T.avancer(1.2)
	verifier(string.format("R2 tenu : il sprinte (%.1f), lâché : il trottine (%.1f)", vite, a.Character.Humanoid.WalkSpeed), vite > a.Character.Humanoid.WalkSpeed + 2)
	a:SetAttribute("Commande", nil)
	local n = #T.recus
	touche(E.KeyCode.ButtonR3) T.avancer(0.3)
	verifier("R3 change de caméra", a:GetAttribute("Vue") == 2)
	touche(E.KeyCode.ButtonSelect) T.avancer(0.3)
	verifier("SELECT ouvre le menu", menu.Enabled)
	touche(E.KeyCode.ButtonSelect) T.avancer(0.3)
	verifier("et le referme", not menu.Enabled)
	touche(E.KeyCode.E) T.avancer(0.1)
	verifier("clavier : les étiquettes suivent", R.appareil == "clavier" and jeu.Match.A2.Touche.Text == "E")
	uis.InputBegan:Fire({ KeyCode = E.KeyCode.Z, UserInputType = E.UserInputType.Touch, Position = V.new(300, 300, 0) }, false) T.avancer(0.1)
	verifier("doigt : plus d'étiquettes", not jeu.Match.A1.Touche.Visible)
	-- autre langue en plein match : les boutons suivent
	local mots = {}
	for i = 1, 9 do mots[i] = jeu.Match["A" .. i].Mot.Text end
	R.langue("es", pg) T.avancer(0.3)
	local change = 0
	for i = 1, 9 do if jeu.Match["A" .. i].Visible and jeu.Match["A" .. i].Mot.Text ~= mots[i] then change += 1 end end
	verifier("boutons traduits en plein match (" .. change .. ")", change >= 1)
end
mt.__call = vraiT
local l = {}
for c in manque do table.insert(l, c) end
table.sort(l)
verifier("rien d'oublié dans les dictionnaires" .. (if #l > 0 then " : " .. table.concat(l, " | ") else ""), #l == 0)
verifier("aucune erreur", T.erreurs == 0 and #T.alertes == 0)
process.exit(T.echecs)
