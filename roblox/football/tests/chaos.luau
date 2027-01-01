-- Le chaos : on appuie partout, on envoie n'importe quoi, des gens arrivent et partent. Rien ne doit casser.
-- rojo build -o Football.rbxlx && lune run tests/chaos <graine>
local T = require("./moteur")
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local ws, V, verifier = T.ws, (T.roblox :: any).Vector3, T.verifier
math.randomseed(tonumber(process.args[1]) or 7)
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

local rs = T.jeu:GetService("ReplicatedStorage")
local Act = rs.Action
local E = T.roblox.Enum
local function doigt(x, y) return { UserInputType = E.UserInputType.Touch, Position = { X = x, Y = y }, KeyCode = E.KeyCode.Z } end
local function visible(o)
	while o and o:IsA("GuiObject") do if not o.Visible then return false end o = o.Parent end
	return o and o:IsA("ScreenGui") and o.Enabled
end
local SALE = { -1, 0, 0.5, 1e9, 0 / 0, 1 / 0, "", "x", "Normal", "Sol", "Voir", "Nova", "FR1PAR", true, false, {}, { d = 1 }, { d = V.new(0 / 0, 0, 0) }, { x = "a", y = {}, f = 0 / 0, c = 1e30, t = "Normal" }, { t = "Rien" }, { n = "Contenir", oui = 3 }, { n = {} }, { acte = "Penalty", carton = 9 }, { acte = {}, carton = "x" }, { k = "Roulette", d = "non" } }
local CMDS = { "Profil", "Tir", "Passe", "Crochet", "Tacle", "Glissade", "Plongeon", "Defense", "Appel", "Entrer", "Sortir", "Club", "Stade", "Camera", "Reglages", "Acheter", "Passer", "Carriere", "Arbitre", "Sifflet", "Reglages", "Inconnu" }
local SOUS = { "Creer", "Jouer", "Simuler", "Progresser", "Suivante", "Voir", "Siffler", "Avantage", "Decider", "Video", "Ajouter", "Calmer", "Choisir" }
local function sale() return SALE[math.random(#SALE)] end
local TOUCHES = { "Space", "E", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "LeftShift", "R", "V", "M", "ButtonA", "ButtonB", "ButtonX", "ButtonY", "ButtonR1", "ButtonL1", "ButtonR2", "ButtonL2", "ButtonSelect", "ButtonStart", "DPadUp", "DPadDown", "DPadLeft", "DPadRight" }
local coups, invites, dernier = 0, {}, ""
local vu = 0
T.avancer(0.5)
while T.duree() < 48 do
	coups += 1
	local d = math.random()
	if d < 0.4 then
		local l = {}
		for _, g in { pg.Football, pg.Menu } do
			for _, o in g:GetDescendants() do if (o:IsA("TextButton") or o:IsA("ImageButton")) and visible(o) then table.insert(l, o) end end
		end
		local b = #l > 0 and l[math.random(#l)]
		if b then
			dernier = b:GetFullName()
			local e = doigt(math.random(844), math.random(390))
			b.InputBegan:Fire(e) b.Activated:Fire() T.avancer(math.random() * 0.4) uis.InputEnded:Fire(e)
		end
	elseif d < 0.6 then
		local k = { UserInputType = E.UserInputType.Keyboard, Position = { X = 0, Y = 0 }, KeyCode = E.KeyCode[TOUCHES[math.random(#TOUCHES)]] }
		dernier = tostring(k.KeyCode)
		uis.InputBegan:Fire(k, false) T.avancer(math.random() * 0.5) uis.InputEnded:Fire(k, false)
	elseif d < 0.85 then
		local c = CMDS[math.random(#CMDS)]
		dernier = "envoi " .. c
		local x = if math.random() < 0.5 then SOUS[math.random(#SOUS)] else sale()
		if math.random() < 0.3 and #invites > 0 then Act.OnServerEvent:Fire(invites[math.random(#invites)], c, x, sale()) else Act:FireServer(c, x, sale(), sale()) end
	elseif d < 0.9 and #invites < 6 then
		vu += 1
		local b = T.ajouter("Invite" .. vu, 100 + vu)
		table.insert(invites, b)
		dernier = "arrivée"
		Act.OnServerEvent:Fire(b, "Entrer", math.random(22))
	elseif d < 0.93 and #invites > 0 then
		local b = table.remove(invites, math.random(#invites))
		dernier = "départ"
		T.jeu:GetService("Players").PlayerRemoving:Fire(b)
		if b.Character then b.Character:Destroy() b.Character = nil end
		local i = table.find(T.joueurs, b) if i then table.remove(T.joueurs, i) end
		b.Parent = nil
	else
		Act:FireServer("Entrer", math.random(22)) dernier = "Entrer"
	end
	local avantE = T.erreurs
	T.avancer(math.random() * 0.8)
	if T.erreurs > avantE then T.ecrire("   après : " .. dernier .. " | phase " .. tostring(ws:GetAttribute("Phase"))) end
	if T.erreurs > 12 then break end
end
-- Après la tempête, un match normal doit encore se jouer
Act:FireServer("Sortir") T.avancer(2)
local p0 = T.horloge()
local phases = {}
T.avancer(200, function() phases[ws:GetAttribute("Phase")] = true return phases.Jeu and phases.Presentation or T.duree() > 58 end)
local lp = {} for k in phases do table.insert(lp, k) end T.ecrire(table.concat(lp, " "), "jeu de pieces", a:GetAttribute("Pieces"), "langue", a:GetAttribute("Langue"))
verifier("le jeu tourne encore (" .. coups .. " coups, " .. vu .. " invités)", phases.Jeu == true)
verifier("aucune erreur ni alerte (" .. T.erreurs .. ", " .. #T.alertes .. ")", T.erreurs == 0 and #T.alertes == 0)
T.ecrire(if T.echecs == 0 then "TOUT EST BON" else T.echecs .. " ÉCHEC(S)")
process.exit(T.echecs)
