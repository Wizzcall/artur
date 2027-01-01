-- Les cas rares de l'arbitre, provoqués un par un : but refusé, but validé, rouge oublié, avantage puis carton, erreur corrigée.
-- rojo build -o Football.rbxlx && lune run tests/video [dossier]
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
local X = ARB.outils
local M = X.M
Act:FireServer("Arbitre", "Creer") T.avancer(0.4)
local c = DON.arbitre(a)
c.rang, c.affiche = 3, nil REG.prochain(c)
Act:FireServer("Arbitre", "Jouer")
T.avancer(20, function() return ws:GetAttribute("Phase") == "Jeu" and ARB.actif ~= nil end) T.avancer(1)
local E = ARB.actif
local P = jeu.Decision
local function calme() E.inc, E.course, E.conteste, E.enAttente, E.prochaine, E.dernierMot = nil, nil, nil, nil, M.t + 500, M.t + 500 end
local function reprise(nom)
	T.avancer(25, function() calme() return ws:GetAttribute("Phase") == "Jeu" and M.balle.o ~= nil and not M.balle.mains end)
	verifier(nom, ws:GetAttribute("Phase") == "Jeu" and not E.question)
	T.avancer(0.5) calme()
end
local function joueur(eq, poste) return M.joueurs[(eq - 1) * 11 + poste] end
local function attendre(sorte, d) T.avancer(d or 12, function() return P.Visible and E.question and E.question.sorte == sorte end) return P.Visible and E.question ~= nil and E.question.sorte == sorte end
local function repondre(acte, n)
	if acte then P[acte].Activated:Fire() end
	P[({ [0] = "Aucun", "Jaune", "Rouge" })[n]].Activated:Fire()
	T.avancer(0.1) P.Valider.Activated:Fire() T.avancer(0.3)
end
local function marquer(eq) local z = M.sens(eq) * (168 + 1.2) M.balle.o, M.balle.mains, M.balle.p, M.balle.v = nil, false, V.new(0, 3, z), V.new(0, 0, M.sens(eq) * 5) T.avancer(0.3) end
local function faute(p, o, grav, lieu)
	T.avancer(2, function() calme() return o.pos ~= nil and p.pos ~= nil end)
	ARB.faute(p, o, true)
	E.inc.grav, E.inc.occasion = grav, false
	if lieu then E.inc.lieu, E.inc.surface = lieu, false end
	return E.inc
end
calme() T.avancer(6) calme()
-- 1. Hors-jeu non sifflé, puis but : la vidéo appelle, le but est annulé
local att = joueur(1, 11)
E.marges = { [att] = 6 } math.randomseed(4)
for _ = 1, 30 do if not E.inc then E.marges = { [att] = 6 } ARB.recoit(att, joueur(1, 10)) end end
verifier("hors-jeu relevé", E.inc ~= nil and E.inc.genre == "HorsJeu" and E.inc.vrai)
marquer(1)
verifier("but au tableau", ws:GetAttribute("Score1") == 1 and ws:GetAttribute("Phase") == "But")
verifier("la vidéo rappelle l'arbitre, après avoir remontré l'action", attendre("Video", 30) and P.Balle.Mot.Text == "BUT VALABLE")
ecran("arb_butvideo")
repondre("HorsJeu", 0)
verifier("but annulé", ws:GetAttribute("Score1") == 0)
reprise("coup franc pour la défense, le jeu repart")
-- 2. Tacle propre, puis but : on vérifie, le but est bon
ARB.propre(joueur(2, 6), joueur(1, 9)) E.inc.sur, E.inc.qui = joueur(2, 6), joueur(1, 9)
marquer(1)
verifier("deuxième but vérifié", attendre("Video", 30))
repondre("Balle", 0)
verifier("but accordé", ws:GetAttribute("Score1") == 1)
reprise("engagement, le jeu repart")
-- 3. Faute violente ignorée : la vidéo rappelle, rouge, plus jamais onze
local brute, victime = joueur(2, 4), joueur(1, 9)
math.randomseed(2)
faute(brute, victime, 2)
verifier("rouge oublié : la vidéo rappelle", attendre("Video", 40))
ecran("arb_rougevideo")
repondre("CoupFranc", 2)
T.avancer(4)
verifier("exclu", brute.exclu ~= nil and brute.exclu > M.t + 1000 and E.rouges == 1)
ecran("arb_rouge")
reprise("le jeu repart à dix")
T.avancer(5) calme()
verifier("il ne revient pas", brute.pos == nil)
-- 4. Avantage respecté, puis carton au premier arrêt
local p4, o4 = joueur(2, 6), joueur(1, 10)
local inc = faute(p4, o4, 1)
M.balle.o, M.balle.v = joueur(1, 1), V.zero M.dernier = joueur(1, 1)
Act:FireServer("Sifflet", "Avantage") T.avancer(0.2)
verifier("avantage annoncé", inc.av ~= nil)
inc.av = M.t - 2.95 T.avancer(0.4) -- trois secondes ont passé, la balle est toujours à eux
verifier("carton gardé en attente", E.enAttente == inc)
M.balle.o, M.balle.mains, M.balle.p, M.balle.v = nil, false, V.new(110, 1, 20), V.new(10, 0, 0)
verifier("à la touche, on demande le carton", attendre("Carton", 8))
ecran("arb_carton")
repondre(nil, 1)
verifier("jaune donné, compté", E.jaunes == 1 and p4.jaunes == 1)
reprise("la touche est jouée")
-- 5. Penalty donné à tort : l'assistant vidéo prévient, la décision est corrigée
local p5, o5 = joueur(2, 5), joueur(1, 9)
faute(p5, o5, 0, V.new(20, 0, M.sens(1) * (168 - 56)))
Act:FireServer("Sifflet", "Siffler")
verifier("panneau ouvert, penalty proposé près de la ligne", attendre("Decision", 3) and P.Penalty.BackgroundTransparency < 0.1)
local essais = 0
math.randomseed(1)
repondre("Penalty", 0)
verifier("erreur manifeste : la vidéo rappelle, l'ancien choix est repris", attendre("Video", 30) and P.Penalty.BackgroundColor3.G > 0.7)
repondre("CoupFranc", 0)
verifier("penalty corrigé en coup franc", E.penalties == 0)
reprise("le coup franc est joué")
-- 6. Deux jaunes = rouge ; 7. personne ne répond : tout finit par repartir
faute(p4, o4, 1) Act:FireServer("Sifflet", "Siffler") attendre("Decision", 3)
repondre("CoupFranc", 1) T.avancer(0.5)
verifier("deuxième jaune : rouge", E.rouges == 2 and p4.exclu ~= nil)
reprise("à neuf contre onze")
faute(p5, o5, 0) Act:FireServer("Sifflet", "Siffler") attendre("Decision", 3)
T.avancer(19.5)
verifier("sans réponse, coup franc d'office", not E.question and not P.Visible)
reprise("le jeu repart tout seul")
T.verifier("aucune erreur ni alerte", T.erreurs == 0 and #T.alertes == 0)
T.ecrire(math.floor(T.duree()) .. " s")
T.ecrire(if T.echecs == 0 then "TOUT EST BON" else T.echecs .. " ÉCHEC(S)")
process.exit(T.echecs)
