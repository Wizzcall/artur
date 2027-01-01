-- Une vraie carrière dans le jeu : création, match officiel joué jusqu'au bout, saison entière, offres, caméras.
-- rojo build -o Football.rbxlx && lune run tests/saison [dossier]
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
a:SetAttribute("Profil", "Buteur,Athletique,Sorti,Moyennes,") -- son joueur est déjà créé
local avant = {}
T.suivre = function()
	local p = a:GetAttribute("Place")
	if a:GetAttribute("Club") ~= avant.c then avant.c = a:GetAttribute("Club") T.signalDe(a, "attrClub"):Fire() end
	if p ~= avant.p then avant.p = p T.signalDe(a, "attrPlace"):Fire() end
	if a:GetAttribute("Reglages") ~= avant.r then avant.r = a:GetAttribute("Reglages") T.signalDe(a, "attrReglages"):Fire() end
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


local V2 = (T.roblox :: any).Vector2
local Act = T.jeu:GetService("ReplicatedStorage").Action
local CAR = T.require(T.jeu:GetService("ReplicatedStorage").Shared.Carriere)
local DON = T.require(T.jeu:GetService("ServerScriptService").Server.Donnees)
local metierP = menu.Toile.Pages["CARRIÈRE"]
local menuP = metierP.Joueur.Ecran
local function vu(p) return p.Visible end
menu.Toile["OngletCARRIÈRE"].Activated:Fire() T.avancer(0.3)
verifier("deux métiers proposés", metierP.Choix.Visible and metierP.Choix:FindFirstChild("Joueur") ~= nil and metierP.Choix:FindFirstChild("Arbitre") ~= nil)
ecran("car_choix")
metierP.Choix.Joueur.Activated:Fire() T.avancer(0.3)
verifier("sans carrière : écran de création", menuP.Debut.Visible and not menuP.Saison.Visible)
menuP.Debut.Choix.LigueApres.Activated:Fire() for _ = 1, 4 do menuP.Debut.Choix.LigueApres.Activated:Fire() end
menuP.Debut.Choix.Grille.Club2.Activated:Fire() T.avancer(0.3)
ecran("car_creer")
Act:FireServer("Carriere", "Creer", { club = "Rien" }) T.avancer(0.4)
Act:FireServer("Carriere", "Creer", "ALLDOR") T.avancer(0.4)
Act:FireServer("Carriere", "Supprimer") Act:FireServer("Carriere", 4) T.avancer(0.4)
verifier("carrières inventées refusées", DON.carriere(a) == nil)
menuP.Debut.Fiche.Commencer.Activated:Fire() T.avancer(0.4)
local c = DON.carriere(a)
verifier("carrière créée (" .. tostring(c and c.club) .. ", poste " .. tostring(c and c.poste) .. ")", c ~= nil and menuP.Saison.Visible and c.n == 1)
ecran("car_debut")
Act:FireServer("Carriere", "Suivante", c.club) T.avancer(0.4)
verifier("pas de saison suivante avant la fin", c.n == 1)
-- Le match officiel
local m = CAR.prochain(c)
menuP.Saison.Match.Jouer.Activated:Fire()
T.avancer(3, function() return a:GetAttribute("Place") == c.poste and ws:GetAttribute("Phase") == "Presentation" and ws:GetAttribute("Competition") ~= "" end)
T.avancer(1)
verifier("match officiel : mon club contre " .. m.adv, ws:GetAttribute("Club1") == c.club and ws:GetAttribute("Club2") == m.adv and ws:GetAttribute("Competition") == m.nom .. "|" .. m.tour)
verifier("affiche avec la compétition (" .. jeu.Affiche.Enjeu.Text .. ")", jeu.Affiche.Visible and jeu.Affiche.Enjeu.Visible)
ecran("car_affiche")
-- une autre personne arrive : pas chez l'adversaire
local b2 = T.ajouter("Bob", 2) T.avancer(1)
Act.OnServerEvent:Fire(b2, "Entrer", 20) T.avancer(0.4)
verifier("personne ne prend un poste chez l'adversaire", b2:GetAttribute("Place") == 0)
Act.OnServerEvent:Fire(b2, "Carriere", "Creer", { club = "FR1PAR", poste = 9 }) T.avancer(0.4)
Act.OnServerEvent:Fire(b2, "Carriere", "Jouer") T.avancer(0.4)
verifier("un seul match de carrière à la fois", b2:GetAttribute("Place") == 0 and DON.carriere(b2) ~= nil)
-- Les six caméras
T.avancer(20, function() return ws:GetAttribute("Phase") == "Jeu" end)
T.avancer(4)
local MA = jeu.Match
MA.Vue.Activated:Fire() T.avancer(0.2)
verifier("six vues proposées", MA.Vues.Visible and MA.Vues:FindFirstChild("Vue6") ~= nil and MA.Vues:FindFirstChild("Vue7") == nil)
ecran("car_vues")
local vues, mauvais = {}, 0
for n = 1, 6 do
	MA.Vues["Vue" .. n].Activated:Fire() T.avancer(1.5)
	for _ = 1, 4 do T.avancer(0.8)
	local cf = ws.CurrentCamera.CFrame
	local r = a.Character.HumanoidRootPart.CFrame.Position
	local q = cf:PointToObjectSpace(r)
	local tan = math.tan(math.rad(ws.CurrentCamera.FieldOfView / 2))
	if n < 6 then
		local x, y = q.X / -q.Z / tan / (844 / 390), q.Y / -q.Z / tan
		if q.Z > -4 or math.abs(x) > 0.95 or math.abs(y) > 0.95 or cf.Position.Y < 3 then mauvais += 1 T.ecrire("   vue", n, q, x, y) end
		for k, autre in vues do if k ~= n and (autre - cf.Position).Magnitude < 3 then mauvais += 1 T.ecrire("   vues pareilles", n, k) end end
		vues[n] = cf.Position
	end
	end
end
verifier("chaque vue est différente et me garde dans le cadre", mauvais == 0)
MA.Vues.Vue2.Activated:Fire() T.avancer(0.3)
verifier("vue retenue", a:GetAttribute("Vue") == 2)
T.avancer(3.5)
verifier("la rangée se referme", not MA.Vues.Visible)
-- Jusqu'au bout
local pas, argent, secousse, avantC, hors = c.pas, a:GetAttribute("Pieces"), 0, nil, 0
T.avancer(900, function()
	return ws:GetAttribute("Phase") == "Fin" or T.duree() > 95
end)
verifier("match de carrière terminé, inscrit", ws:GetAttribute("Phase") == "Fin" and #c.hist == 1 and c.pas > pas and c.m == 1)
verifier("score inscrit = score du tableau", c.hist[1] ~= nil and c.hist[1][3] == ws:GetAttribute("Score1") and c.hist[1][4] == ws:GetAttribute("Score2"))
T.avancer(16, function() return a:GetAttribute("Place") == 0 end)
T.avancer(0.5)
verifier("retour au vestiaire, sur la page carrière", a:GetAttribute("Place") == 0 and menu.Enabled and menuP.Visible and menuP.Saison.Visible)
ecran("car_apres")
-- Quitter en plein match n'inscrit rien
local n0 = #c.hist
T.jeu:GetService("Players").PlayerRemoving:Fire(b2) table.remove(T.joueurs, table.find(T.joueurs, b2)) b2.Parent = nil
menuP.Saison.Match.Jouer.Activated:Fire() T.avancer(3)
verifier("deuxième match lancé", a:GetAttribute("Place") == c.poste)
Act:FireServer("Sortir") T.avancer(1)
verifier("match quitté : rien d'inscrit, on pourra le rejouer", #c.hist == n0 and a:GetAttribute("Place") == 0)
-- Le reste de la saison, simulé
local garde = 0
while not c.fini and garde < 60 do
	garde += 1
	menuP.Saison.Match.Simuler.Activated:Fire() T.avancer(0.35)
	if garde == 12 then for _, n in { "CLASSEMENT", "MATCHS", "COUPE", "EUROPE", "BUTEURS", "PALMARÈS" } do menuP.Saison.Tableaux["Onglet" .. n].Activated:Fire() T.avancer(2) ecran("car_" .. string.gsub(n, "È", "E")) end end
end
verifier("saison finie en " .. #c.hist .. " matchs, offres reçues", c.fini and menuP.FinSaison.Visible and #c.offres == 3)
T.avancer(2) ecran("car_fin")
menuP.FinSaison.Offre2.Activated:Fire() T.avancer(0.5)
verifier("saison 2 dans le nouveau club " .. c.club, c.n == 2 and not c.fini and menuP.Saison.Visible and #c.palmares == 1)
menuP.Saison.Tableaux["OngletPALMARÈS"].Activated:Fire() T.avancer(0.4) ecran("car_palmares2")
DON.sauver(a)
verifier("carrière sauvegardée", T.stockage["j_1"] ~= nil and T.stockage["j_1"].Carriere ~= nil and T.stockage["j_1"].Carriere.n == 2)
verifier("aucune erreur ni alerte", T.erreurs == 0 and #T.alertes == 0)
T.ecrire(math.floor(T.duree()) .. " s")
T.ecrire(if T.echecs == 0 then "TOUT EST BON" else T.echecs .. " ÉCHEC(S)")
process.exit(T.echecs)
