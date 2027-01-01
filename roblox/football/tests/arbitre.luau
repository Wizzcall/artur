-- Un match entier au sifflet : fautes, plongeons, hors-jeu, cartons, vidéo, contestations, temps additionnel, rapport.
-- rojo build -o Football.rbxlx && lune run tests/arbitre [dossier|-] [graine] [juste|fou|muet] [grade]
local T = require("./moteur")
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local ws, V, verifier = T.ws, (T.roblox :: any).Vector3, T.verifier
local dossier = if process.args[1] ~= "-" then process.args[1] else nil
local style, grade = process.args[3] or "juste", tonumber(process.args[4]) or 3
math.randomseed(tonumber(process.args[2]) or 7)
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
	if a:GetAttribute("Siffle") ~= avant.a then avant.a = a:GetAttribute("Siffle") T.signalDe(a, "attrSiffle"):Fire() end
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



local Act = T.jeu:GetService("ReplicatedStorage").Action
local Serveur = T.jeu:GetService("ServerScriptService").Server
local REG = T.require(T.jeu:GetService("ReplicatedStorage").Shared.Sifflet)
local ARB, DON = T.require(Serveur.Arbitrage), T.require(Serveur.Donnees)
local metiers = menu.Toile.Pages["CARRIÈRE"]
local page = metiers.Arbitre.Ecran
menu.Toile["OngletCARRIÈRE"].Activated:Fire() T.avancer(0.3)
metiers.Choix.Arbitre.Activated:Fire() T.avancer(0.3)
verifier("écran de présentation", page.Debut.Visible and not page.Saison.Visible)
ecran("arb_debut")
Act:FireServer("Arbitre", "Jouer") T.avancer(0.4)
verifier("pas de match sans carrière", not a:GetAttribute("Siffle"))
page.Debut.Commencer.Activated:Fire() T.avancer(0.4)
local c = DON.arbitre(a)
verifier("carrière d'arbitre créée", c ~= nil and page.Saison.Visible and c.rang == 1)
c.rang, c.affiche, c.t.Vision = grade, nil, 2
REG.prochain(c)
page.Saison.Tableaux["OngletPROGRÈS"].Activated:Fire() T.avancer(0.3)
page.Saison.Tableaux["PROGRÈS"].Physique.Plus.Activated:Fire() T.avancer(0.4)
verifier("un point placé, pas deux", c.t.Physique == 1 and c.pts == 0)
page.Saison.Tableaux["PROGRÈS"].Physique.Plus.Activated:Fire() T.avancer(0.4)
verifier("sans point, rien ne bouge", c.t.Physique == 1)
ecran("arb_progres")
page.Saison.Tableaux.OngletCLASSEMENT.Activated:Fire() T.avancer(0.3)
ecran("arb_saison")
local m = c.affiche
page.Saison.Match.Jouer.Activated:Fire()
T.avancer(4, function() return a:GetAttribute("Siffle") == true and ws:GetAttribute("Phase") == "Presentation" and a.Character ~= nil and a.Character:GetAttribute("Arbitre") end)
T.avancer(0.6)
verifier("au sifflet de " .. m.chez .. " - " .. m.visiteur, a:GetAttribute("Siffle") == true and ws:GetAttribute("Club1") == m.chez and ws:GetAttribute("Club2") == m.visiteur)
local arbitres = 0
for _, x in ws:GetChildren() do if x:GetAttribute("Arbitre") then arbitres += 1 end end
if arbitres ~= 1 then T.ecrire(arbitres, a.Character:FindFirstChild("Tenue"), a.Character:GetAttribute("Num"), a.Character:GetAttribute("Arbitre")) end
verifier("un seul arbitre, en tenue", arbitres == 1 and a.Character:FindFirstChild("Tenue") ~= nil and not a.Character:GetAttribute("Num"))
Act:FireServer("Entrer", 5) T.avancer(0.4)
verifier("l'arbitre ne prend pas un poste de joueur", a:GetAttribute("Place") == 0)
local b2 = T.ajouter("Bob", 2) T.avancer(0.6)
Act.OnServerEvent:Fire(b2, "Entrer", 4) Act.OnServerEvent:Fire(b2, "Sifflet", "Siffler") T.avancer(0.4)
verifier("personne d'autre n'entre ni ne siffle", b2:GetAttribute("Place") == 0 and ws:GetAttribute("Phase") ~= "Arret")
T.avancer(20, function() return ws:GetAttribute("Phase") == "Jeu" end)
T.avancer(1.5)
local MA = jeu.Match
verifier("boutons de l'arbitre, pas ceux des joueurs", MA.Sifflet.Visible and MA.Sifflet.Siffler.Visible and not MA.A1.Visible and not MA.FamilleTIR.Visible and MA.Sprint.Visible)
ecran("arb_jeu")
-- Le robot de test : court derrière le ballon, puis juge selon son style
local balle, vus3, compte, dernierQ, photos = V.new(0, 0, 0), {}, { sifflets = 0, inc = 0 }, nil, {}
T.jeu:GetService("ReplicatedStorage").Jeu.OnClientEvent:Connect(function(k, v) if k == "Balle" then balle = v.p end end)
local suivre = T.suivre
local attente, cadre, hors = 0, 0, 0
T.suivre = function()
	suivre()
	local E = ARB.actif
	local r = a.Character and a.Character:FindFirstChild("HumanoidRootPart")
	if not E or not r then return end
	cadre += 1
	local p = r.CFrame.Position
	local d = (balle - p) * V.new(1, 0, 1)
	if style ~= "muet" and d.Magnitude > 34 and not E.question then a.Character:PivotTo(r.CFrame + d.Unit * 0.34) end
	local inc, t = E.inc, T.horloge()
	if inc and not vus3[inc] then
		vus3[inc] = t + 0.7
		compte.inc += 1
		compte[inc.genre] = (compte[inc.genre] or 0) + 1
	end
	if t < attente then return end
	local q = E.question
	if q then
		if q ~= dernierQ then dernierQ, attente = q, t + 1 compte["q" .. q.sorte] = (compte["q" .. q.sorte] or 0) + 1 return end
		if jeu.Decision.Visible and not photos[q.sorte] then photos[q.sorte] = true ecran("arb_" .. string.lower(q.sorte)) end
		if style == "muet" or not jeu.Decision.Visible then return end
		attente = t + 0.4
		if q.sorte == "Contestation" then
			Act:FireServer("Sifflet", "Decider", { carton = if style == "juste" then REG.Mots[q.mot][2] else math.random(0, 2) })
		else
			local acte, n = REG.attendu(q.inc)
			if q.inc.genre == "Rien" or acte == "Laisser" then acte = "Balle" end
			if style == "fou" then acte, n = ({ "CoupFranc", "Penalty", "Simulation", "HorsJeu", "Balle" })[math.random(5)], math.random(0, 2) if acte == "Penalty" and not q.penalty then acte = "CoupFranc" end end
			if q.sorte ~= "Carton" then jeu.Decision[acte].Activated:Fire() end
			jeu.Decision[({ [0] = "Aucun", "Jaune", "Rouge" })[n]].Activated:Fire()
			jeu.Decision.Valider.Activated:Fire()
		end
		return
	end
	if jeu.Additionnel.Visible and style ~= "muet" then
		if not photos.add then photos.add = true ecran("arb_additionnel") end
		jeu.Additionnel["N" .. (if style == "juste" then REG.additionnel(E.arrets) else math.random(8))].Activated:Fire()
		attente = t + 0.5
	elseif style ~= "muet" and ws:GetAttribute("Phase") == "Jeu" then
		if inc and t > vus3[inc] and (style == "fou" or REG.attendu(inc) ~= "Laisser") then
			if style == "juste" and inc.genre == "Faute" and not inc.surface and not inc.av and compte.inc % 3 == 0 then
				Act:FireServer("Sifflet", "Avantage")
				attente = t + 1
			elseif not inc.av or inc.perdu then
				compte.sifflets += 1
				Act:FireServer("Sifflet", "Siffler")
				attente = t + 0.3
			end
		elseif E.sonne and not inc then
			Act:FireServer("Sifflet", "Siffler")
			attente = t + 0.5
		elseif style == "fou" and math.random() < 0.0015 then
			Act:FireServer("Sifflet", "Siffler")
			attente = t + 0.3
		end
	elseif ws:GetAttribute("Phase") == "Arret" and E.tension > 45 and style == "juste" then
		Act:FireServer("Sifflet", "Calmer")
		attente = t + 1
	end
end
local arretDepuis, bloque, maxiArret = T.horloge(), 0, 0
T.avancer(1500, function()
	if ws:GetAttribute("Phase") ~= "Arret" then arretDepuis = T.horloge() end
	maxiArret = math.max(maxiArret, T.horloge() - arretDepuis)
	return ws:GetAttribute("Phase") == "Fin" or T.duree() > 200
end)
verifier("match arbitré jusqu'au bout", ws:GetAttribute("Phase") == "Fin" and c.m == 1 and #c.hist == 1)
verifier(string.format("le jeu repart toujours (arrêt le plus long : %d s)", maxiArret), maxiArret < 100)
local l = {}
for k, n in compte do table.insert(l, k .. " " .. n) end table.sort(l)
local h = c.hist[1] or {}
T.ecrire("score", ws:GetAttribute("Score1"), "-", ws:GetAttribute("Score2"), "| note", h[3], "| jaunes, rouges, penalties", h[6], h[7], h[8], "|", table.concat(l, ", "))
if c.rapport then T.ecrire("critères", table.concat(c.rapport.d, " "), "| décisions", #c.rapport.l) end
verifier("entre 6 et 26 situations à juger", compte.inc >= 6 and compte.inc <= 26)
if style == "juste" then verifier("un arbitre juste est bien noté (" .. tostring(h[3]) .. ")", (h[3] or 0) >= 8)
elseif style == "muet" then verifier("sans décision, mauvaise note (" .. tostring(h[3]) .. ")", (h[3] or 10) <= 4.5)
else verifier("au hasard, note moyenne ou mauvaise (" .. tostring(h[3]) .. ")", (h[3] or 10) <= 7) end
local fuite = false
for _, r in T.recus do
	local v = r[2] == "Sifflet" and r[3]
	if v and v[1] == "Question" and (v[2].genre or v[2].grav or v[2].vrai ~= nil or v[2].inc) then fuite = true end
	if r[2] == "Contact" and (r[3].genre or r[3].grav) then fuite = true end
end
verifier("la vérité n'est jamais envoyée au téléphone", not fuite)
T.avancer(2.5)
verifier("rapport de l'observateur affiché", jeu.RapportMatch.Visible)
ecran("arb_rapport")
jeu.RapportMatch.Continuer.Activated:Fire()
T.avancer(12, function() return not a:GetAttribute("Siffle") end) T.avancer(0.6)
verifier("retour au vestiaire, le robot reprend le sifflet", not a:GetAttribute("Siffle") and menu.Enabled and page.Saison.Visible and ws:FindFirstChild("Arbitre") ~= nil and ARB.actif == nil)
ecran("arb_apres")
-- Un départ en plein match, une question ouverte : le stade continue de vivre
if style == "juste" then
	T.jeu:GetService("Players").PlayerRemoving:Fire(b2) table.remove(T.joueurs, table.find(T.joueurs, b2)) b2.Parent = nil
	page.Saison.Match.Jouer.Activated:Fire() T.avancer(3)
	T.avancer(30, function() return ws:GetAttribute("Phase") == "Jeu" end)
	style = "muet"
	Act:FireServer("Sifflet", "Siffler") T.avancer(0.5)
	verifier("sifflet sans raison : question ouverte", jeu.Decision.Visible and ws:GetAttribute("Phase") == "Arret")
	ecran("arb_rien")
	Act:FireServer("Sortir") T.avancer(3)
	verifier("parti en plein match : rien d'inscrit, un autre match commence", c.m == 1 and not a:GetAttribute("Siffle") and ARB.actif == nil and ws:GetAttribute("Phase") == "Presentation" and not jeu.Decision.Visible)
	local n = 0
	while not c.fini and n < 12 do n += 1 page.Saison.Match.Simuler.Activated:Fire() T.avancer(0.4) end
	verifier("saison finie en " .. c.sm .. " matchs", c.fini and page.FinSaison.Visible)
	ecran("arb_fin")
	page.FinSaison.Suite.Activated:Fire() T.avancer(0.4)
	verifier("saison 2", c.n == 2 and page.Saison.Visible)
	for _, x in { "MATCHS", "PALMARÈS", "RAPPORT" } do page.Saison.Tableaux["Onglet" .. x].Activated:Fire() T.avancer(0.3) ecran("arb_v" .. string.sub(x, 1, 4)) end
	DON.sauver(a)
	verifier("carrière sauvegardée", T.stockage["j_1"].Arbitre ~= nil and T.stockage["j_1"].Arbitre.n == 2)
end
verifier("aucune erreur ni alerte", T.erreurs == 0 and #T.alertes == 0)
T.ecrire(math.floor(T.duree()) .. " s")
T.ecrire(if T.echecs == 0 then "TOUT EST BON" else T.echecs .. " ÉCHEC(S)")
process.exit(T.echecs)
