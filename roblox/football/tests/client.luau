-- Une vraie personne joue : menu, poste, passes, tir, but, tacle, gardien, achats. Tourne le script du téléphone.
-- lune run tests/client [dossier] exporte aussi le stade et les écrans pour les regarder.
local T = require("./moteur")
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local ws, V, verifier = T.ws, (T.roblox :: any).Vector3, T.verifier
local dossier = process.args[1]
math.randomseed(7)
ws.CurrentCamera.ViewportSize = (T.roblox :: any).Vector2.new(844, 390)
local uis = T.jeu:GetService("UserInputService")
uis.KeyboardEnabled, uis.TouchEnabled = false, true
T.lancer(T.jeu:GetService("ServerScriptService").Server.Principal)
local a = T.ajouter("Alice", 1)
T.Players.LocalPlayer = a
local avant = {}
T.suivre = function()
	local p = a:GetAttribute("Place")
	if a:GetAttribute("Club") ~= avant.c then avant.c = a:GetAttribute("Club") T.signalDe(a, "attrClub"):Fire() end
	if p ~= avant.p then avant.p = p T.signalDe(a, "attrPlace"):Fire() end
	if a:GetAttribute("Reglages") ~= avant.r then avant.r = a:GetAttribute("Reglages") T.signalDe(a, "attrReglages"):Fire() end
	if a:GetAttribute("Profil") ~= avant.f then avant.f = a:GetAttribute("Profil") T.signalDe(a, "attrProfil"):Fire() end
	if a:GetAttribute("Stade") ~= avant.s then avant.s = a:GetAttribute("Stade") T.signalDe(a, "attrStade"):Fire() end
	if ws:GetAttribute("StadeDuMatch") ~= avant.m then avant.m = ws:GetAttribute("StadeDuMatch") T.signalDe(ws, "attrStadeDuMatch"):Fire() end
end
T.lancer(T.jeu:GetService("StarterPlayer").StarterPlayerScripts.Client.Principal)
T.avancer(0.5)
local pg = a.PlayerGui
local jeu, menu = pg.Football, pg.Menu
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
local function taper(b, dx, dy, tenir)
	local e = { UserInputType = T.roblox.Enum.UserInputType.Touch, Position = { X = 700, Y = 300 }, KeyCode = T.roblox.Enum.KeyCode.Z }
	b.InputBegan:Fire(e)
	T.avancer(tenir or 0.1)
	if dx then e.Position = { X = 700 + dx, Y = 300 + dy } uis.InputChanged:Fire(e) T.avancer(0.1) end
	uis.InputEnded:Fire(e)
end
local function vus(cle, cond) local n = 0 for _, r in T.recus do if r[2] == cle and (not cond or cond(r[3])) then n += 1 end end return n end

verifier("menu ouvert à l'arrivée", menu.Enabled and not jeu.Match.Visible)
verifier("nouveau joueur : on lui demande de créer son joueur", menu.Toile.Pages.JOUEUR.Visible and not menu.Toile.OngletMATCH.Visible and not menu.Toile.Bourse.Visible)
do
	local J, PR = menu.Toile.Pages.JOUEUR, T.require(T.jeu:GetService("ReplicatedStorage").Shared.Profil)
	local C = J.Choix
	local function val(s) return tonumber(J.Stats[s].Valeur.Text) end
	menu.Toile.OngletACCUEIL.Activated:Fire()
	verifier("impossible d'y échapper", J.Visible)
	local v0 = val("Vitesse")
	C.Zone1.Ailier.Activated:Fire() T.avancer(0.8) ecran("creer_1")
	verifier("ailier : la vitesse affichée monte (" .. v0 .. " à " .. val("Vitesse") .. ")", val("Vitesse") > v0 and J.Stats.Vitesse.Ecart.Text ~= "")
	C.Suivant.Activated:Fire() T.avancer(0.2)
	C.Suivant.Activated:Fire() T.avancer(0.2)
	verifier("pas d'équipe, pas de suite", C.Zone2.Visible)
	C.Zone2.Ligues.ESP.Activated:Fire() C.Zone2.Clubs.Club2.Activated:Fire() T.avancer(0.3) ecran("creer_2")
	C.Suivant.Activated:Fire() T.avancer(0.2)
	local function pieces() local l = {} for _, x in J.Joueur.Scene.Mannequin:GetChildren() do l[x.Name] = x end return l end
	C.Zone3.Maillot.Rentre.Activated:Fire() C.Zone3.Chaussettes.Basses.Activated:Fire() T.avancer(0.8) ecran("creer_3")
	local l = pieces()
	verifier("maillot rentré et chaussettes basses sur le joueur", l.MaillotRentre ~= nil and l.Maillot == nil and l.ChaussetteBasseLeft ~= nil and l.TibiaLeft ~= nil and l.ChaussetteLeft == nil)
	C.Suivant.Activated:Fire() T.avancer(0.2)
	local large = l.MaillotRentre.Size
	C.Zone4.Costaud.Activated:Fire() T.avancer(0.4)
	verifier("costaud : plus large, moins vif", (pieces().MaillotRentre.Size - large).Magnitude > 0.05 and val("Defense") > val("Acceleration") - 20)
	C.Zone4.Vif.Activated:Fire() T.avancer(0.4) ecran("creer_4")
	local function tete() for n in pieces() do local k = string.match(n, "^Tete(%d)$") if k then return tonumber(k) end end return -1 end
	local t0 = tete()
	J.Joueur.Visage.Apres.Activated:Fire() T.avancer(0.3)
	verifier("visage suivant (" .. t0 .. " à " .. tete() .. ")", tete() == (t0 + 1) % 8)
	C.Suivant.Activated:Fire() T.avancer(0.5)
	verifier("joueur enregistré", a:GetAttribute("Profil") == "Ailier,Vif,Rentre,Basses," .. a:GetAttribute("Club") .. "," .. (t0 + 1) % 8 and string.sub(a:GetAttribute("Club"), 1, 3) == "ESP")
	verifier("il court plus vite, il démarre plus fort, il saute moins", PR.points(a, "Vitesse") == 4 and PR.elan(a) > 1.5 and PR.saut(a) < 1)
	local RE = T.jeu:GetService("ReplicatedStorage").Action
	local bon = a:GetAttribute("Profil")
	T.avancer(1) RE:FireServer("Profil", { Poste = "Dieu", Corps = "Vif", Maillot = "Rentre", Chaussettes = "Basses", Club = "FR2SOR" })
	T.avancer(1) RE:FireServer("Profil", { Poste = "Ailier", Corps = "Vif", Maillot = "Rentre", Chaussettes = "Basses", Club = "x" })
	T.avancer(1) RE:FireServer("Profil", "Ailier")
	verifier("triche refusée", a:GetAttribute("Profil") == bon)
	menu.Toile.Pages.ACCUEIL.MonJoueur.Activated:Fire() T.avancer(0.2)
	verifier("modifiable depuis l'accueil", J.Visible and C.Precedent.Visible)
	C.Precedent.Activated:Fire() T.avancer(0.3)
end
verifier("accueil d'abord", menu.Toile.Pages.ACCUEIL.Visible and ws:FindFirstChild("Coulisses") ~= nil)
ecran("menu_ACCUEIL")
for _, o in { "ENTRAÎNEMENT", "PROGRESSER", "BOUTIQUE", "DÉFIS", "AIDE", "MATCH" } do
	menu.Toile["Onglet" .. o].Activated:Fire() T.avancer(0.4)
	verifier("onglet " .. o, menu.Toile.Pages[o].Visible)
	ecran("menu_" .. o)
end
local prix = a:GetAttribute("Pieces")
menu.Toile.Pages.PROGRESSER.Tir.Monter.Activated:Fire()
verifier("talent acheté", a:GetAttribute("TTir") == 1 and a:GetAttribute("Pieces") == prix - 80)
-- Boutique : vitrine du jour, achat, refus, exclusif
local BQ = menu.Toile.Pages.BOUTIQUE
local Action0, CFG = T.jeu:GetService("ReplicatedStorage").Action, T.require(T.jeu:GetService("ReplicatedStorage").Shared.Config)
menu.Toile.OngletBOUTIQUE.Activated:Fire()
local v = CFG.vitrine(os.time())
verifier("vitrine : 4 du jour, 2 de la semaine, 3 exclusifs", #v.Jour == 4 and #v.Semaine == 2 and #v.Exclusif == 3 and v.finJour > 0 and v.finSemaine > 0 and v.finSemaine <= 7 * 86400)
local vus3 = {}
for j = 0, 13 do for _, x in CFG.vitrine(os.time() + j * 86400).Jour do vus3[x.id] = true end end
local nb = 0 for _ in vus3 do nb += 1 end
verifier("toutes les paires du jour passent en deux semaines (" .. nb .. ")", nb == 11)
BQ.Liste:FindFirstChild(v.Jour[1].id).Activated:Fire()
BQ.Vitrine.Acheter.Activated:Fire()
verifier("trop cher : refusé", a:GetAttribute("Crampons") == "Origine")
local DON = T.require(T.jeu:GetService("ServerScriptService").Server.Donnees)
DON.ajouter(a, "Pieces", 3000)
BQ.Vitrine.Acheter.Activated:Fire()
verifier("paire du jour achetée et portée", a:GetAttribute("Crampons") == v.Jour[1].id)
local tal = nil for k in v.Jour[1].bonus do tal = k end
verifier("les crampons donnent un bonus", CFG.talent(a, tal) > 0)
Action0:FireServer("Acheter", "Crampons", "Phenix")
verifier("exclusif jamais donné sans pass", a:GetAttribute("Crampons") ~= "Phenix")
for _, x in CFG.Rayons[3].articles do if x.rang == "Jour" and not table.find(v.Jour, x) then Action0:FireServer("Acheter", "Crampons", x.id) verifier("hors vitrine : refusé", a:GetAttribute("Crampons") == v.Jour[1].id) break end end
BQ.Liste.Phenix.Activated:Fire() T.avancer(0.3)
ecran("menu_BOUTIQUE")
for _, r in { "Collection", "Effet", "Joie" } do BQ.Rayons[r].Activated:Fire() T.avancer(0.3) end
ecran("menu_BOUTIQUE2")
-- Dribbles : achat, trois boutons, échange, triche
BQ.Rayons.Drib.Activated:Fire() T.avancer(0.3)
DON.ajouter(a, "Pieces", 3000)
BQ.Liste.Sombrero.Activated:Fire()
BQ.Vitrine.Boutons.Case2.Activated:Fire()
BQ.Vitrine.Acheter.Activated:Fire() T.avancer(0.3)
verifier("sombrero acheté et mis sur le bouton 2", a:GetAttribute("Drib2") == "Sombrero")
Action0:FireServer("Acheter", "Drib1", "Sombrero")
verifier("échange de boutons", a:GetAttribute("Drib1") == "Sombrero" and a:GetAttribute("Drib2") == "Roulette")
for _, x in { "Drib", "Drib4", "Pieces", "Club" } do Action0:FireServer("Acheter", x, "Crochet") end
verifier("rayons inventés refusés", a:GetAttribute("Drib") == nil and a:GetAttribute("Drib4") == nil and type(a:GetAttribute("Pieces")) == "number" and T.erreurs == 0)
verifier("le mannequin montre le geste", BQ.Vitrine.Geste3D.Visible and BQ.Vitrine.Geste3D:FindFirstChild("Mannequin") ~= nil)
ecran("menu_DRIBBLES")
-- Ligue, club, poste
menu.Toile.OngletMATCH.Activated:Fire()
local M = menu.Toile.Pages.MATCH
M.Choix.Ligues.FR2.Activated:Fire()
M.Choix.Clubs.Club2.Activated:Fire() T.avancer(0.3)
verifier("Saint-Ouen choisi en deuxième division", M.Fiche.Club.Text == "SAINT-OUEN ROUGE")
ecran("menu_CLUBS")
-- Tablette et ordinateur : tout tient dans l'écran
for nom, t in { tablette = { 1180, 820 }, ordi = { 1920, 1080 }, petit = { 667, 375 } } do
	ws.CurrentCamera.ViewportSize = (T.roblox :: any).Vector2.new(t[1], t[2]) T.avancer(0.2)
	local to = menu.Toile
	local k = to:FindFirstChildOfClass("UIScale").Scale
	verifier(nom .. " : le menu remplit l'écran sans déborder", to.Size.X.Offset * k <= t[1] + 0.5 and to.Size.Y.Offset * k <= t[2] + 0.5 and to.Size.Y.Offset * k > t[2] * 0.9)
	ecran("menu_" .. nom)
	menu.Toile.OngletACCUEIL.Activated:Fire() T.avancer(0.3) ecran("accueil_" .. nom)
	menu.Toile.OngletMATCH.Activated:Fire() T.avancer(0.3)
end
ws.CurrentCamera.ViewportSize = (T.roblox :: any).Vector2.new(844, 390) T.avancer(0.2)
M.Fiche.Go.Activated:Fire() T.avancer(0.3)
verifier("étape du poste", M.Compo.Visible and a:GetAttribute("Club") == "FR2SOR")
ecran("menu_POSTE")
M.Compo:FindFirstChild("Terrain").Place11.Activated:Fire()
M.Compo.Jouer.Activated:Fire()
T.avancer(0.5)
verifier("le match recommence avec mon club, contre la même ligue", ws:GetAttribute("Club1") == "FR2SOR" and string.sub(ws:GetAttribute("Club2"), 1, 3) == "FR2" and ws:GetAttribute("Phase") == "Presentation")
local function complet(m) local t, n = m:FindFirstChild("Tenue"), 0 if not t then return false end for _, p in t:GetChildren() do if p:FindFirstChildOfClass("SurfaceAppearance") then n += 1 end end return n >= 21 end
verifier("pas dans l'herbe et chants prêts, pas de bruit de plastique", ws.SonsTribunes:FindFirstChild("Herbe0") ~= nil and ws.SonsTribunes:FindFirstChild("Chant0") ~= nil and T.jeu:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("RbxCharacterSounds") ~= nil)
local tous = 0 for _, m in ws:GetChildren() do if m:GetAttribute("Num") and complet(m) then tous += 1 end end
verifier("vingt-deux corps 3D complets (" .. tous .. ")", tous == 22)
verifier("mes crampons aux pieds", a.Character.Tenue.CramponLeft:FindFirstChild(v.Jour[1].id) ~= nil)
do -- la calibration remet chaque pièce à sa place exacte
	local MO, pire = T.require(T.jeu:GetService("ReplicatedStorage").Shared.Modele), 0
	for _, p in T.jeu:GetService("ReplicatedStorage").Corps:GetChildren() do local x = MO.pieces[p.Name] pire = math.max(pire, (p.Size - x.t * x.e).Magnitude, (p.CFrame.Position - x.f).Magnitude, (p.CFrame.UpVector - V.new(0, 1, 0)).Magnitude) end
	verifier("import tourné et agrandi : remis d'aplomb (écart " .. string.format("%.4f", pire) .. ")", pire < 0.002)
end
verifier("poste de buteur pris", a:GetAttribute("Place") == 11 and a.Character:GetAttribute("Num") == 11 and not menu.Enabled)
ecran("presentation")
T.avancer(0.8)
do
	local d, bord = nil, 0
	for _, x in ws.Stade:GetDescendants() do if x.Name == "Maillots" and x.Parent:GetAttribute("Club") == 1 and x.Parent:GetAttribute("Rang") % 4 ~= 3 then d = x end end
	local vert = T.require(T.jeu:GetService("ReplicatedStorage").Shared.Clubs).parId.FR2SOR.c1
	verifier("tribunes aux couleurs du club", d ~= nil and math.abs(d.Color3.R - vert.R) + math.abs(d.Color3.G - vert.G) < 0.01)
	local fan, drap, tif, sans = nil, nil, nil, 0
	for _, x in ws.Stade.Tribunes:GetDescendants() do
		if x.Name == "Fan" and x:GetAttribute("Club") then fan = fan or x if (x.Color.R > 0.9) ~= (x:GetAttribute("Rang") % 4 == 3) and x:GetAttribute("Club") == 1 then sans += 1 end end
		if x.Name == "Drapeau" then drap = x elseif x.Name == "Tifo" then tif = x end
	end
	verifier("supporters 3D aux couleurs", fan ~= nil and sans == 0)
	verifier("tifo déployé pendant la présentation", ws:GetAttribute("Phase") == "Presentation" and tif.Bache.Enabled)
	local y, h, d0 = fan.CFrame.Position.Y, 0, drap.CFrame.Position
	for _ = 1, 40 do T.avancer(0.05) h = math.max(h, math.abs(fan.CFrame.Position.Y - y)) end
	verifier(string.format("la foule vit (%.2f), les drapeaux aussi (%.1f)", h, (drap.CFrame.Position - d0).Magnitude), h > 0.02 and h < 1.5 and (drap.CFrame.Position - d0).Magnitude < 9)
	for _, m in ws:GetChildren() do if m:GetAttribute("Bord") and m:FindFirstChild("Tenue") then bord += 1 end end
	verifier("deux entraîneurs et six remplaçants (" .. bord .. ")", bord == 8)
	local g = ws.Remplacant11.LeftUpperLeg:FindFirstChild("LeftHip")
	verifier("remplaçants assis", g ~= nil and g.C0.LookVector.Y > 0.9)
	verifier("deux juges avec drapeau", ws:FindFirstChild("Juge1") ~= nil and ws.Juge1:FindFirstChild("Drapeau") ~= nil and ws:FindFirstChild("Juge2") ~= nil)
	verifier("bouton pour passer la présentation", jeu.Passer.Visible)
	jeu.Passer.Activated:Fire()
	T.avancer(0.6)
	verifier("présentation passée", ws:GetAttribute("Phase") ~= "Presentation" and not jeu.Passer.Visible)
end
T.avancer(12, function() return ws:GetAttribute("Phase") == "Jeu" end)
T.avancer(0.3)
local moi = a.Character
local function racine() return a.Character.HumanoidRootPart end
local A = jeu.Match
verifier("en jeu : boutons et tableau", A.Visible and A.Sprint.Visible and A.Tableau.Corps.Sigle1.Text ~= "")
ecran("jeu_sans")
-- Courir
a:SetAttribute("Commande", V.new(0, 0, -1))
taper(A.Sprint)
T.avancer(6, function() return a.Character.Humanoid.WalkSpeed > 18 end)
verifier("on sprinte (" .. math.floor(a.Character.Humanoid.WalkSpeed) .. ")", a.Character.Humanoid.WalkSpeed > 18)
do -- la foulée bouge les jambes, la semelle d'appui reste au sol
	local h, g = a.Character.RightUpperLeg.RightHip, a.Character.LeftUpperLeg.LeftHip
	local mini, maxi, oppose = 9, -9, 0
	for _ = 1, 60 do T.avancer(1 / 60) local x, y = h.C0.LookVector.Y, g.C0.LookVector.Y mini, maxi = math.min(mini, x), math.max(maxi, x) if x * y < 0 then oppose += 1 end end
	verifier(string.format("les jambes courent en alternance (%.2f à %.2f)", mini, maxi), maxi > 0.5 and mini < -0.25 and oppose > 15)
	local rob = nil for _, m in ws:GetChildren() do if m:GetAttribute("Num") == 9 then rob = m end end
	verifier("plus aucune animation toute faite", a.Character:FindFirstChild("Animate") == nil and rob:FindFirstChild("Animate") == nil)
end
a:SetAttribute("Commande", V.zero)
T.avancer(1)
verifier("et on s'arrête", a.Character.Humanoid.WalkSpeed < 1)
-- Suit la balle jusqu'à l'avoir, en appelant et en taclant
local balle = { o = 0, p = V.zero }
T.jeu:GetService("ReplicatedStorage").Jeu.OnClientEvent:Connect(function(c, v) if c == "Balle" then balle = v end end)
local function ballon() return ws.Ballon.Coeur.CFrame.Position end
local function coller(s, cond)
	return T.avancer(s, function()
		if cond() then return true end
		local p = ballon()
		if ws:GetAttribute("Phase") == "Jeu" and balle.o == 0 and p.Y < 5 then racine().CFrame = (T.roblox :: any).CFrame.new(p.X, 3, p.Z) end
		if balle.o > 11 and T.images % 20 == 0 then racine().CFrame = (T.roblox :: any).CFrame.new(p.X, 3, p.Z) if A.A1.Visible and A.A1.Mot.Text ~= "TIR" then taper(A.A1) end end
		return false
	end)
end
verifier("je récupère la balle", coller(60, function() return balle.o == 11 end))
T.avancer(0.1)
ecran("jeu_avec")
for _ = 1, 4 do if balle.o == 11 then break end coller(15, function() return balle.o == 11 end) T.avancer(0.1) end -- perdue aussitôt : on la reprend
verifier("boutons du porteur", A.A1.Mot.Text == "TIR" and A.A2.Mot.Text == "PASSE" or ws:GetAttribute("Phase") ~= "Jeu")
local function dribbles() return vus("Geste", function(g) return g.n == 11 and CFG.article("Drib", g.g) ~= nil end) end
local function gestes(n) return vus("Geste", function(g) return g.n == 11 and g.g == n end) end
local ACT = T.require(T.jeu:GetService("ReplicatedStorage").Shared.Actions)
local function avoir() return coller(30, function() return balle.o == 11 and ws:GetAttribute("Phase") == "Jeu" and A.A2.Visible and A.FamilleTIR.Mot.TextTransparency == 0 and A.FamilleDRIBBLE.Mot.TextTransparency == 0 end) end
local function onglet(n) taper(A["Famille" .. n]) T.avancer(0.05) end
avoir() onglet("TIR") ecran("jeu_tir") onglet("PASSE") ecran("jeu_passe") onglet("DRIBBLE") ecran("jeu_dribble")
verifier("dribbles : 9 boutons", A.A9.Visible and A.A2.Mot.Text == "PASSE")
onglet("DRIBBLE") ecran("jeu_dribble2")
verifier("page 2 des dribbles", A.FamilleDRIBBLE.Page.Text == "2/2")
do local n = dribbles() taper(A.A8) T.avancer(0.2) verifier("dribble verrouillé refusé (" .. A.A8.Mot.Text .. ")", dribbles() == n) end
for nom, t in { tablette = { 1024, 768 }, ordi = { 1920, 1080 }, petit = { 667, 375 } } do
	ws.CurrentCamera.ViewportSize = (T.roblox :: any).Vector2.new(t[1], t[2]) T.avancer(0.1)
	local to = A.Size
	local L, H, faux = to.X.Scale * t[1], to.Y.Scale * t[2], 0
	local l = {}
	for _, n in { "A1", "A2", "A3", "A4", "A5", "A6", "A7", "A8", "A9", "Sprint" } do local b = A[n] table.insert(l, { L + b.Position.X.Offset, H + b.Position.Y.Offset, b.Size.X.Offset / 2, b.Size.X.Offset / 2 }) end
	for i, x in l do
		for j = i + 1, #l do if math.sqrt((x[1] - l[j][1]) ^ 2 + (x[2] - l[j][2]) ^ 2) < x[3] + l[j][3] then faux += 1 end end
		if (x[2] + x[3] > H - 54 and x[1] - x[3] < L / 2 + 83) or x[1] + x[3] > L or x[2] - x[3] < 124 then faux += 1 end
	end
	verifier(nom .. " : aucun bouton ne se touche", faux == 0)
end
ws.CurrentCamera.ViewportSize = (T.roblox :: any).Vector2.new(844, 390) T.avancer(0.1)
-- Chaque dribble, chaque passe et chaque tir, un par un, avec le vrai bouton
local DR = T.require(T.jeu:GetService("ReplicatedStorage").Shared.Dribbles)
local function essayer(fam, fois)
	local rates, ids = {}, {}
	if fam == "DRIBBLE" then
		for _, d in DR.Liste do if d.prix == 0 and #ids < 8 then table.insert(ids, d.id) end end
	else
		ids = ACT.Grilles[fam]
	end
	for k, id in ids do
		local g = if fam == "TIR" then ACT.Tirs[id].geste elseif fam == "PASSE" then ACT.Passes[id].geste else id
		local n0 = gestes(g)
		for _ = 1, 10 do
			if gestes(g) > n0 then break end
			if not avoir() then continue end -- mi-temps, ou balle pas encore reprise
			onglet(fam)
			local b
			if fam == "DRIBBLE" then
				for i = 1, 9 do if i ~= 2 and string.lower(A["A" .. i].Mot.Text) == string.lower(DR.parId[id].court) then b = A["A" .. i] end end
				if not b then onglet(fam) for i = 1, 9 do if i ~= 2 and string.lower(A["A" .. i].Mot.Text) == string.lower(DR.parId[id].court) then b = A["A" .. i] end end end
				if not b then break end
			else
				b = A["A" .. (if k == 1 then 1 else k + 1)]
			end
			if fam == "TIR" and k % 2 == 0 then -- une fois sur deux depuis le camp adverse
				local s = ws:GetAttribute("Camp") racine().CFrame = (T.roblox :: any).CFrame.lookAt(V.new(6, 3, 100 * s), V.new(0, 3, 168 * s)) T.avancer(0.1)
				if balle.o ~= 11 then continue end
			end
			taper(b, nil, nil, fois)
			T.avancer(0.15)
			if gestes(g) == n0 then T.avancer(1.6) end
		end
		if gestes(g) == n0 then table.insert(rates, id) end
	end
	verifier("chaque bouton " .. fam .. " fait son geste (" .. #ids .. ")" .. (if #rates > 0 then " sauf " .. table.concat(rates, ",") else ""), #rates == 0)
end
essayer("DRIBBLE") essayer("PASSE") essayer("TIR", 0.35)
verifier("rabona, arc-en-ciel, passement joués", gestes("Rabona") > 0 and gestes("ArcEnCiel") > 0 and gestes("Passement") > 0)
verifier("tirs spéciaux joués", gestes("Puissant") > 0 and gestes("Enroule") > 0 and gestes("Trivela") > 0 and gestes("Pique") > 0 and gestes("RabonaTir") > 0 and gestes("Pointu") > 0)
verifier("passes spéciales jouées", gestes("Talonnade") > 0)
-- Défense : au contact d'un adversaire
for _, n in { "Epaule", "Interception", "Contre" } do
	local i = (table.find(ACT.Grilles.DEFENSE, n) :: number) + 1
	for _ = 1, 12 do
		if gestes(n) > 0 then break end
		T.avancer(20, function() return balle.o > 12 and ws:GetAttribute("Phase") == "Jeu" and A.Visible end)
		onglet("DEFENSE") if n == "Epaule" then ecran("jeu_defense") end
		local p = ballon() racine().CFrame = (T.roblox :: any).CFrame.new(p.X + 1, 3, p.Z)
		taper(A["A" .. i]) T.avancer(2)
	end
	verifier("défense : " .. n, gestes(n) > 0)
end
-- Zoom du tir surpuissant
do
	local ok, dit = false, ""
	for _ = 1, 8 do
		if ok then break end
		avoir() T.avancer(6.5) avoir() onglet("TIR")
		local large, n = ws.CurrentCamera.FieldOfView, gestes("Puissant")
		local mot = A.A3.Mot.Text
		local e = { UserInputType = T.roblox.Enum.UserInputType.Touch, Position = { X = 700, Y = 300 }, KeyCode = T.roblox.Enum.KeyCode.Z }
		A.A3.InputBegan:Fire(e) T.avancer(1.2) local serre, bande = ws.CurrentCamera.FieldOfView, A.Bande1.Visible ecran("jeu_power")
		uis.InputEnded:Fire(e) T.avancer(0.35)
		local apres = ws.CurrentCamera.FieldOfView
		dit = string.format("%.0f, %.0f, %.0f", large, serre, apres)
		ok = mot == "POWER SHOT" and gestes("Puissant") > n and bande and serre < large - 8 and apres > serre + 10
	end
	verifier("power shot : zoom, bandes noires, puis la vue s'ouvre (" .. dit .. ")", ok)
end
local function passes() return vus("Geste", function(g) return g.n == 11 and (g.g == "Passe" or g.g == "Touche") end) end
a:SetAttribute("Commande", V.new(0, 0, 1))
local p0 = passes()
for _ = 1, 10 do if passes() > p0 then break end coller(20, function() return balle.o == 11 end) taper(A.A2) T.avancer(0.2) end
verifier("passe", passes() > p0)
a:SetAttribute("Commande", V.zero)
-- Tirs visés près du but, jusqu'à marquer
local function mesButs() return vus("But", function(b) return b.n == 11 end) end
T.avancer(12, function() return ws:GetAttribute("Phase") ~= "But" end)
local tirs, mire, deja = 0, false, mesButs()
for _ = 1, 40 do
	if mesButs() > deja then break end
	if not coller(40, function() return balle.o == 11 and ws:GetAttribute("Phase") == "Jeu" end) then continue end
	local s = ws:GetAttribute("Camp")
	racine().CFrame = (T.roblox :: any).CFrame.lookAt(V.new(6, 3, 132 * s), V.new(0, 3, 168 * s))
	T.avancer(0.12)
	if balle.o ~= 11 then continue end
	taper(A.A1, 62, -20, 0.3)
	mire = mire or jeu.Match.Puissance ~= nil
	tirs += 1
	T.avancer(2)
end
verifier("je marque (" .. tirs .. " tirs)", mesButs() == deja + 1 and a:GetAttribute("Buts") == deja + 1)
verifier("écran de but", jeu.But.Visible and jeu.But.Nom.Text == "ALICE" or ws:GetAttribute("Phase") ~= "But")
ecran("but")
local vuRalenti, jumeaux = false, 0
T.avancer(12, function()
	if ws:FindFirstChild("Double") then
		for _, m in ws:GetChildren() do
			local t = m:GetAttribute("Num") and m:FindFirstChild("Tenue")
			local mt = t and t:FindFirstChild("Maillot")
			local lu, cache = pcall(function() return mt.LocalTransparencyModifier end)
			if mt and not (lu and cache >= 1) then jumeaux += 1 end
		end
	end
	vuRalenti = vuRalenti or (jeu.Ralenti.Visible and ws:FindFirstChild("Double") ~= nil) return ws:GetAttribute("Phase") ~= "But" end)
verifier("ralenti : personne en double (" .. jumeaux .. ")", jumeaux == 0)
verifier("ralenti montré, puis rangé", vuRalenti and not jeu.Ralenti.Visible and ws:FindFirstChild("Double") == nil)
-- Gardien
menu.Enabled = false
T.avancer(1.6)
T.jeu:GetService("ReplicatedStorage").Action:FireServer("Entrer", 12)
T.avancer(2)
verifier("changer pour gardien", a:GetAttribute("Place") == 12 and A.A1.Mot.Text == "PLONGEON" or ws:GetAttribute("Phase") ~= "Jeu")
T.avancer(20, function() return ws:GetAttribute("Phase") == "Jeu" and A.Visible end)
T.avancer(0.1)
ecran("jeu_gardien")
local function plongeons() return vus("Geste", function(g) return g.n == 12 and g.g == "Plongeon" end) end
for _ = 1, 8 do
	if plongeons() > 0 then break end
	T.avancer(20, function() return ws:GetAttribute("Phase") == "Jeu" and A.Visible and A.A1.Mot.Text == "PLONGEON" end)
	taper(A.A1) T.avancer(1)
end
verifier("plongeon", plongeons() >= 1)
-- Cartons, vidéo, avantage : ce que voit le joueur
local J = T.jeu:GetService("ReplicatedStorage").Jeu
J:FireAllClients("Avantage", { eq = 1 }) T.avancer(0.5) verifier("avantage annoncé", jeu.Bandeau.Visible and jeu.Bandeau.Grand.Text == "AVANTAGE")
J:FireAllClients("Carton", { n = 9, nom = "Moretti", eq = 2, c = "Rouge", deux = true, dehors = 40 }) T.avancer(0.8)
verifier("carton affiché", jeu.Carton.Visible and jeu.Carton.Mot.Text == "DEUXIÈME JAUNE" and jeu.Carton.Premier.Visible)
ecran("carton") T.avancer(3)
J:FireAllClients("Video") T.avancer(1) J:FireAllClients("Verdict", true) J:FireAllClients("Defi", 200) J:FireAllClients("Attente", "PARIS") T.avancer(0.5)
J:FireAllClients("Juge", 1) J:FireAllClients("HorsJeu", { n = 3, nom = "Petrov", eq = 1 }) T.avancer(0.5)
verifier("hors-jeu annoncé", jeu.Bandeau.Grand.Text == "HORS-JEU")
verifier("les juges suivent la ligne de touche", math.abs(math.abs(ws.Juge1.HumanoidRootPart.CFrame.Position.X) - 111.2) < 3)
verifier("aucune erreur d'arbitrage", T.erreurs == 0)
local arb = ws:FindFirstChild("Arbitre")
verifier("l'arbitre court sur le terrain, en tenue", arb ~= nil and arb:FindFirstChild("Tenue") ~= nil and math.abs(arb.HumanoidRootPart.CFrame.Position.X) < 125)
-- Triche : messages absurdes
local Act = T.jeu:GetService("ReplicatedStorage").Action
for _, x in { { "Tir", "x" }, { "Tir", { x = 0 / 0, y = "a" } }, { "Entrer", "y" }, { "Entrer", 99 }, { "Passe", { d = V.new(0 / 0, 0, 0) } }, { "Acheter", 3, {} }, { "Inconnu" }, { 5 }, { "Tir", { t = {}, f = 1 } }, { "Tir", { t = "zz" } }, { "Passe", { t = 4 } }, { "Passe", { t = "zz" } }, { "Crochet", { k = 3 } }, { "Crochet", { k = "Toupie" } }, { "Defense", {} }, { "Defense", { n = {} } }, { "Defense", { n = "Boxer" } }, { "Appel", { l = 5 } } } do Act:FireServer(table.unpack(x)) T.avancer(0.1) end
verifier("messages absurdes ignorés", T.erreurs == 0)
verifier("fin de match : bilan", T.avancer(600, function() return ws:GetAttribute("Phase") == "Fin" or T.duree() > 150 end) and T.avancer(3) and jeu.Recap.Visible and a:GetAttribute("Matchs") == 1)
do
	local N = T.require(T.jeu:GetService("ReplicatedStorage").Shared.Niveaux)
	local R, p, x = jeu.Recap, 0, 0
	for i = 1, 9 do local l = R["L" .. i] if l.Visible then p += tonumber(string.match(l.Pieces.Text, "%d+") or 0) x += tonumber(string.match(l.XP.Text, "%d+") or 0) end end
	verifier("le total est la somme des lignes : " .. R.Total.Pieces.Text .. ", " .. R.Total.XP.Text, R.Total.Pieces.Text == "+" .. p and R.Total.XP.Text == "+" .. x .. " XP" and x > 0)
	verifier("XP enregistrée (" .. a:GetAttribute("XP") .. ")", a:GetAttribute("XP") >= x and a.leaderstats.Niveau.Value == N.de(a:GetAttribute("XP")))
	T.avancer(3) ecran("recap")
	R.Niveau.Suite.Activated:Fire() T.avancer(0.2)
	verifier("puis les notes", jeu.Bilan.Visible and not R.Visible)
end
ecran("fin")
T.avancer(20, function() return ws:GetAttribute("Phase") == "Presentation" end)
T.avancer(1)
verifier("match suivant", ws:GetAttribute("Phase") == "Presentation" and not jeu.Bilan.Visible)
Act:FireServer("Sortir")
T.avancer(1)
do local n = 0 for _, x in ws.Stade.Tribunes:GetDescendants() do if x.Name == "Tifo" and x.Bache.Enabled then n += 1 end end T.ecrire("tifos", n, ws:GetAttribute("Phase")) end
verifier("quitter : retour au menu, le robot revient", menu.Enabled and a:GetAttribute("Place") == 0)
do -- choisir son stade
	local t = menu.Toile
	t.OngletSTADES.Activated:Fire() T.avancer(0.3)
	local P = t.Pages.STADES
	verifier("stade du club par défaut", P.Cartes.Auto.UIStroke.Enabled and P.Nom.Text ~= "" and not menu.Fond.Visible)
	for _, id in { "Faubourg", "Bulle", "Mur" } do
		P.Cartes[id].Activated:Fire() T.avancer(1.5)
		local n, pub, coul = 0, 0, 0
		for _, x in ws.Stade:GetChildren() do if x.Name == "Tribunes" then n += 1 end end
		for _, x in ws.Stade.Tribunes:GetDescendants() do if x.Name == "Maillots" then pub += 1 if x.Color3 ~= (T.roblox :: any).Color3.new(1, 1, 1) then coul += 1 end end end
		verifier("stade " .. id .. " : choisi, enregistré, tribunes teintes (" .. coul .. "/" .. pub .. ")", a:GetAttribute("Stade") == id and n == 1 and P.Cartes[id].UIStroke.Enabled and coul > pub * 0.4)
	end
	T.avancer(0.3) ecran("menu_STADES")
	Act:FireServer("Stade", "Rien") Act:FireServer("Stade", {}) T.avancer(0.2)
	verifier("stade inconnu refusé", a:GetAttribute("Stade") == "Mur")
	verifier("écrans géants recâblés", ws.Stade.Tribunes:FindFirstChild("Ecran", true):FindFirstChild("Affichage") ~= nil)
end
verifier("aucune erreur ni alerte", T.erreurs == 0 and #T.alertes == 0)
T.ecrire(math.floor(T.duree()) .. " s")
T.ecrire(if T.echecs == 0 then "TOUT EST BON" else T.echecs .. " ÉCHEC(S)")
process.exit(T.echecs)
