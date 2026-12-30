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
	if p ~= avant.p then avant.p = p T.signalDe(a, "attrPlace"):Fire() end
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
for _, o in { "PROGRESSER", "BOUTIQUE", "AIDE", "JOUER" } do
	menu.Toile["Onglet" .. o].Activated:Fire() T.avancer(0.4)
	verifier("onglet " .. o, menu.Toile.Pages[o].Visible)
	ecran("menu_" .. o)
end
local prix = a:GetAttribute("Pieces")
menu.Toile.Pages.PROGRESSER.Tir.Monter.Activated:Fire()
verifier("talent acheté", a:GetAttribute("TTir") == 1 and a:GetAttribute("Pieces") == prix - 80)
menu.Toile.Pages.BOUTIQUE.Or.Activated:Fire()
verifier("trop cher : refusé", a:GetAttribute("Effet") == "Blanc")
menu.Toile.Pages.JOUER:FindFirstChild("Terrain").Place7.Activated:Fire()
T.avancer(0.5)
verifier("poste de buteur pris", a:GetAttribute("Place") == 7 and a.Character:GetAttribute("Num") == 7 and not menu.Enabled)
ecran("presentation")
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
T.avancer(1)
verifier("on sprinte (" .. math.floor(a.Character.Humanoid.WalkSpeed) .. ")", a.Character.Humanoid.WalkSpeed > 24)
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
		if balle.o > 7 and T.images % 20 == 0 then racine().CFrame = (T.roblox :: any).CFrame.new(p.X, 3, p.Z) if A.A1.Visible and A.A1.Mot.Text ~= "TIR" then taper(A.A1) end end
		return false
	end)
end
verifier("je récupère la balle", coller(60, function() return balle.o == 7 end))
T.avancer(0.1)
ecran("jeu_avec")
verifier("boutons du porteur", A.A1.Mot.Text == "TIR" and A.A2.Mot.Text == "PASSE" or ws:GetAttribute("Phase") ~= "Jeu")
local function passes() return vus("Geste", function(g) return g.n == 7 and (g.g == "Passe" or g.g == "Touche") end) end
a:SetAttribute("Commande", V.new(0, 0, 1))
local p0 = passes()
for _ = 1, 10 do if passes() > p0 then break end coller(20, function() return balle.o == 7 end) taper(A.A2) T.avancer(0.2) end
verifier("passe", passes() > p0)
a:SetAttribute("Commande", V.zero)
-- Tirs visés près du but, jusqu'à marquer
local function mesButs() return vus("But", function(b) return b.n == 7 end) end
local tirs, mire = 0, false
for _ = 1, 40 do
	if mesButs() > 0 then break end
	if not coller(40, function() return balle.o == 7 and ws:GetAttribute("Phase") == "Jeu" end) then break end
	local s = ws:GetAttribute("Camp")
	racine().CFrame = (T.roblox :: any).CFrame.lookAt(V.new(6, 3, 92 * s), V.new(0, 3, 130 * s))
	T.avancer(0.12)
	if balle.o ~= 7 then continue end
	taper(A.A1, 62, -20, 0.3)
	mire = mire or jeu.Match.Puissance ~= nil
	tirs += 1
	T.avancer(2)
end
verifier("je marque (" .. tirs .. " tirs)", mesButs() == 1 and a:GetAttribute("Buts") == 1)
verifier("écran de but", jeu.But.Visible and jeu.But.Nom.Text == "ALICE" or ws:GetAttribute("Phase") ~= "But")
ecran("but")
local vuRalenti = false
T.avancer(9, function() vuRalenti = vuRalenti or (jeu.Ralenti.Visible and ws:FindFirstChild("Double") ~= nil) return ws:GetAttribute("Phase") ~= "But" end)
verifier("ralenti montré, puis rangé", vuRalenti and not jeu.Ralenti.Visible and ws:FindFirstChild("Double") == nil)
-- Gardien
menu.Enabled = false
T.avancer(1.6)
T.jeu:GetService("ReplicatedStorage").Action:FireServer("Entrer", 8)
T.avancer(2)
verifier("changer pour gardien", a:GetAttribute("Place") == 8 and A.A1.Mot.Text == "PLONGEON" or ws:GetAttribute("Phase") ~= "Jeu")
T.avancer(20, function() return ws:GetAttribute("Phase") == "Jeu" and A.Visible end)
T.avancer(0.1)
ecran("jeu_gardien")
local function plongeons() return vus("Geste", function(g) return g.n == 8 and g.g == "Plongeon" end) end
for _ = 1, 8 do
	if plongeons() > 0 then break end
	T.avancer(20, function() return ws:GetAttribute("Phase") == "Jeu" and A.Visible and A.A1.Mot.Text == "PLONGEON" end)
	taper(A.A1) T.avancer(1)
end
verifier("plongeon", plongeons() == 1)
-- Triche : messages absurdes
local Act = T.jeu:GetService("ReplicatedStorage").Action
for _, x in { { "Tir", "x" }, { "Tir", { x = 0 / 0, y = "a" } }, { "Entrer", "y" }, { "Entrer", 99 }, { "Passe", { d = V.new(0 / 0, 0, 0) } }, { "Acheter", 3, {} }, { "Inconnu" }, { 5 } } do Act:FireServer(table.unpack(x)) T.avancer(0.1) end
verifier("messages absurdes ignorés", T.erreurs == 0)
verifier("fin de match : bilan", T.avancer(600, function() return ws:GetAttribute("Phase") == "Fin" or T.duree() > 85 end) and T.avancer(3) and jeu.Bilan.Visible and a:GetAttribute("Matchs") == 1)
ecran("fin")
T.avancer(20, function() return ws:GetAttribute("Phase") == "Presentation" end)
T.avancer(1)
verifier("match suivant", ws:GetAttribute("Phase") == "Presentation" and not jeu.Bilan.Visible)
Act:FireServer("Sortir")
T.avancer(1)
verifier("quitter : retour au menu, le robot revient", menu.Enabled and a:GetAttribute("Place") == 0)
verifier("aucune erreur ni alerte", T.erreurs == 0 and #T.alertes == 0)
if dossier then
	local l = {}
	for _, p in ws.Stade:GetDescendants() do
		if p:IsA("BasePart") then
			local x = {}
			for _, t in p:GetChildren() do if t:IsA("Texture") then table.insert(x, { f = t.Face.Name, i = t.Texture, u = t.StudsPerTileU, v = t.StudsPerTileV, ou = t.OffsetStudsU, c = { t.Color3.R, t.Color3.G, t.Color3.B }, t = t.Transparency }) elseif t:IsA("SurfaceGui") and t:FindFirstChild("Image") then table.insert(x, { f = "Front", pub = t.Image.ImageRectOffset.Y / 128 }) end end
			table.insert(l, { n = p.Name, sh = p:IsA("Part") and p.Shape.Name or nil, c = { p.Color.R, p.Color.G, p.Color.B }, m = p.Material.Name, t = p.Transparency, s = { p.Size.X, p.Size.Y, p.Size.Z }, cf = { p.CFrame:GetComponents() }, x = x })
		end
	end
	T.ecrire("morceaux du stade", #l)
	fs.writeFile(dossier .. "/stade.json", serde.encode("json", l))
end
T.ecrire(math.floor(T.duree()) .. " s")
T.ecrire(if T.echecs == 0 then "TOUT EST BON" else T.echecs .. " ÉCHEC(S)")
process.exit(T.echecs)
