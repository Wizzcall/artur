-- L'accueil vivant : les quatre scènes tournent, la caméra reste dans le décor, tout est rangé quand on entre en jeu.
-- lune run tests/coulisses [dossier] exporte chaque plan pour le regarder.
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
a:SetAttribute("Club", process.args[2] or "ALLDOR")
local avant
T.suivre = function()
	local p = a:GetAttribute("Place")
	if p ~= avant then avant = p T.signalDe(a, "attrPlace"):Fire() end
end
local cl = T.jeu:GetService("StarterPlayer").StarterPlayerScripts.Client
T.lancer(cl.Principal)
T.avancer(0.5)
local C, menu, cam = T.require(cl.Coulisses), a.PlayerGui.Menu, ws.CurrentCamera
verifier("on arrive sur l'accueil", menu.Enabled and menu.Toile.Pages.ACCUEIL.Visible and ws:FindFirstChild("Coulisses") ~= nil)
local function exporter(nom)
	local l, q = {}, {}
	for _, p in ws.Coulisses:GetChildren() do
		if p:IsA("BasePart") then
				local x = {}
				for _, t in p:GetChildren() do if t:IsA("Texture") then table.insert(x, { f = t.Face.Name, i = t.Texture, u = t.StudsPerTileU, v = t.StudsPerTileV, ou = t.OffsetStudsU, ov = t.OffsetStudsV, c = { t.Color3.R, t.Color3.G, t.Color3.B }, t = t.Transparency }) elseif t:IsA("SurfaceGui") and t:FindFirstChild("Image") then table.insert(x, { f = "Front", pub = t.Image.ImageRectOffset.Y / 128 }) end end
				table.insert(l, { n = p.Name, g = p:GetAttribute("Groupe"), sh = if p:IsA("WedgePart") then "Wedge" elseif p:IsA("Part") then p.Shape.Name else nil, c = { p.Color.R, p.Color.G, p.Color.B }, m = p.Material.Name, v = p.MaterialVariant, t = p.Transparency, s = { p.Size.X, p.Size.Y, p.Size.Z }, cf = { p.CFrame:GetComponents() }, x = x })
			l[#l].b, l[#l].pendu = p:GetAttribute("Blason"), p:GetAttribute("Pendu")
		end
	end
	for _, x in C.acteurs do
		local j = {}
		for n, r in x.pose do if n ~= "haut" then j[n] = r end end
		table.insert(q, { t = x.t, avant = x.avant, c = x.couleur and { x.couleur.R, x.couleur.G, x.couleur.B }, fige = x.fige ~= nil, j = j, haut = x.pose.haut or 0, base = { x.base:GetComponents() } })
	end
	fs.writeFile(dossier .. "/coul_" .. nom .. ".json", serde.encode("json", { blocs = l, acteurs = q, cam = { cam.CFrame:GetComponents() }, fov = cam.FieldOfView, pluie = C.pluie }))
end
local vues, coupes, mal, dedans = {}, 0, nil, nil
for i = 1, 520 do -- deux tours complets, dix images par seconde
	T.avancer(0.1)
	local cle = C.nom .. C.plan
	if not vues[cle] then vues[cle] = { n = 0, blocs = #ws.Coulisses:GetDescendants() } end
	local v = vues[cle]
	v.n += 1
	local c = cam.CFrame.Position
	for _, x in C.acteurs do
		local b = x.base.Position
		if ((c - b) * V.new(1, 0, 1)).Magnitude < 1.6 and math.abs(c.Y - b.Y) < 7 then mal = cle end
		if b.X ~= b.X then mal = "position impossible " .. cle end
	end
	for _, p in ws.Coulisses:GetChildren() do -- jamais la tête dans un mur
		if p:IsA("BasePart") and p.Transparency < 0.9 then
			local r = p.CFrame:PointToObjectSpace(c)
			if math.abs(r.X) < p.Size.X / 2 + 0.2 and math.abs(r.Y) < p.Size.Y / 2 + 0.2 and math.abs(r.Z) < p.Size.Z / 2 + 0.2 then dedans = cle .. " " .. p.Name end
		end
	end
	if dossier and (v.n == 12 or v.n == 38) then exporter(string.gsub(cle, "[^%w]", "") .. "_" .. v.n) end
end
local n = 0
for k, v in vues do n += 1 T.ecrire("     " .. k .. " : " .. v.n / 10 .. " s, " .. v.blocs .. " objets") end
verifier("dix plans vus", n == 10)
verifier("aucun figurant dans l'objectif" .. (if mal then " : " .. mal else ""), mal == nil)
verifier("la caméra ne traverse rien" .. (if dedans then " : " .. dedans else ""), dedans == nil)
verifier("la pluie tombe à son tour", ws:FindFirstChild("Pluie") ~= nil)
menu.Toile.Pages.ACCUEIL.Lieu.Apres.Activated:Fire() T.avancer(0.3)
menu.Toile.Pages.ACCUEIL.Colonne.Jouer.Activated:Fire() T.avancer(0.3)
verifier("JOUER ouvre le match", menu.Toile.Pages.MATCH.Visible)
menu.Toile.OngletSTADES.Activated:Fire() T.avancer(0.3)
verifier("le décor est rangé pour voir les stades", ws:FindFirstChild("Coulisses") == nil)
menu.Toile.OngletACCUEIL.Activated:Fire() T.avancer(0.3)
verifier("il revient avec l'accueil", ws:FindFirstChild("Coulisses") ~= nil)
-- Une veste s'enfile et se retire sans rien perdre
local Corps, m = T.require(T.jeu:GetService("ReplicatedStorage").Shared.Corps), nil
for _, x in ws:GetChildren() do if x:FindFirstChild("Tenue") and x:GetAttribute("Num") then m = x break end end
if m then
	local function etat() local s = {} for _, p in m.Tenue:GetChildren() do local z = p:FindFirstChildOfClass("SurfaceAppearance") table.insert(s, p.Name .. p.TextureID .. tostring(p.Color) .. p.Transparency .. (if z then z.Name else "")) end table.sort(s) return table.concat(s, "|") end
	Corps.veste(m, nil) -- il pleut peut-être déjà
	local e0 = etat()
	Corps.veste(m, (T.roblox :: any).Color3.new(1, 0, 0))
	local e1 = etat()
	Corps.veste(m, nil)
	if etat() ~= e0 then local x, y = string.split(e0, "|"), string.split(etat(), "|") for i, l in x do if l ~= y[i] then T.ecrire(l .. "  >  " .. tostring(y[i])) end end end
	verifier("veste mise puis retirée", e1 ~= e0 and etat() == e0)
end
verifier("aucune erreur ni alerte", T.erreurs == 0 and #T.alertes == 0)
T.ecrire(math.floor(T.duree()) .. " s")
T.ecrire(if T.echecs == 0 then "TOUT EST BON" else T.echecs .. " ÉCHEC(S)")
process.exit(T.echecs)
