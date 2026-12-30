-- Charge Traversee.rbxlx et fait tourner les vrais scripts dans un faux moteur Roblox accéléré.
-- Lancer : rojo build -o Traversee.rbxlx && lune run tests/simulation
-- Ne couvre PAS : rendu, physique, sons, tactile. Cela se vérifie dans Studio.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local vraiTask = require("@lune/task")
local stdio = require("@lune/stdio")

local function print(...)
	local t = {}
	for _, v in { ... } do
		table.insert(t, tostring(v))
	end
	stdio.write(table.concat(t, " ") .. "\n")
end
-- Garde-fou : une erreur du test ne doit pas laisser tourner les boucles du jeu
vraiTask.delay(80, function()
	print("ÉCHEC : délai dépassé")
	process.exit(1)
end)

local VITESSE = 20
local jeu = roblox.deserializePlace(fs.readFile("Traversee.rbxlx"))
local Vector3, CFrame, Enum = roblox.Vector3 :: any, roblox.CFrame :: any, roblox.Enum :: any
local echecs = 0
local erreurs, dejaVu = {}, {}
local function proteger(f, ...)
	local ok, err = xpcall(f, function(e)
		return tostring(e) .. "\n" .. debug.traceback()
	end, ...)
	if not ok and not dejaVu[err] then
		dejaVu[err] = true
		table.insert(erreurs, err)
		stdio.write("ERREUR " .. err .. "\n")
	end
end
local function verifier(nom, condition)
	print((if condition then "  ok     " else "  ÉCHEC  ") .. nom)
	if not condition then
		echecs += 1
	end
end

------------------------------------------------ faux moteur
local t0 = os.clock()
local function horloge()
	return (os.clock() - t0) * VITESSE + 1000
end
local tache = {
	wait = function(s)
		local a = horloge()
		vraiTask.wait((s or 0) / VITESSE)
		return horloge() - a
	end,
	spawn = vraiTask.spawn,
	cancel = vraiTask.cancel,
	defer = vraiTask.defer,
	delay = function(s, f, ...)
		return vraiTask.delay(s / VITESSE, f, ...)
	end,
}
local function signal()
	local s = { liste = {} }
	function s:Connect(f)
		table.insert(self.liste, f)
		return {
			Disconnect = function()
				local i = table.find(self.liste, f)
				if i then
					table.remove(self.liste, i)
				end
			end,
		}
	end
	function s:Fire(...)
		for _, f in table.clone(self.liste) do
			vraiTask.spawn(proteger, f, ...)
		end
	end
	function s:Once(f)
		return self:Connect(f)
	end
	function s:Wait()
		vraiTask.wait()
	end
	return s
end
-- Un signal par instance et par événement
local signaux = {}
local function signalDe(inst, nom)
	local liste = signaux[nom] or {}
	signaux[nom] = liste
	for _, e in liste do
		if e.inst == inst then
			return e.s
		end
	end
	local e = { inst = inst, s = signal() }
	table.insert(liste, e)
	return e.s
end
jeu:GetService("UserInputService").KeyboardEnabled = false
jeu:GetService("UserInputService").GamepadEnabled = false
for _, paire in {
	{ "Instance", "AttributeChanged" }, { "Players", "PlayerAdded" }, { "Players", "PlayerRemoving" }, { "Player", "CharacterAdded" },
	{ "RemoteEvent", "OnServerEvent" }, { "RemoteEvent", "OnClientEvent" }, { "RunService", "Heartbeat" }, { "RunService", "RenderStepped" },
	{ "GuiButton", "Activated" }, { "GuiObject", "InputBegan" }, { "UserInputService", "InputBegan" }, { "Humanoid", "Running" }, { "MarketplaceService", "PromptGamePassPurchaseFinished" },
} do
	roblox.implementProperty(paire[1], paire[2], function(inst)
		return signalDe(inst, paire[2])
	end)
end
roblox.implementMethod("Instance", "WaitForChild", function(inst, nom)
	for _ = 1, 200 do
		local e = inst:FindFirstChild(nom)
		if e then return e end
		vraiTask.wait()
	end
	error("WaitForChild infini : " .. nom)
end)
local sonsJoues = {}
roblox.implementMethod("Sound", "Play", function(son) sonsJoues[son.Name] = (sonsJoues[son.Name] or 0) + 1 son.IsPlaying = true end)
roblox.implementMethod("Sound", "Stop", function(son) son.IsPlaying = false end)
roblox.implementMethod("TweenService", "Create", function(_, inst, _, props)
	return { Play = function() for cle, v in props do inst[cle] = v end end }
end)
roblox.implementMethod("Workspace", "GetServerTimeNow", horloge)
roblox.implementMethod("DataModel", "BindToClose", function() end)
local geants = 0
roblox.implementMethod("Model", "ScaleTo", function(_, k) if k > 1 then geants += 1 end end)
roblox.implementMethod("RunService", "BindToRenderStep", function(rs, _, _, f) rs.RenderStepped:Connect(f) end)
roblox.implementMethod("RunService", "IsStudio", function() return true end)
roblox.implementMethod("PVInstance", "PivotTo", function(m, cf) local r = m:FindFirstChild("HumanoidRootPart") if r then r.CFrame = cf end end)
roblox.implementMethod("PVInstance", "GetPivot", function(m) return m.PrimaryPart.CFrame end)
local passes, vitrines = {}, {}
local ordres = {}
local Enum = roblox.Enum
roblox.implementMethod("DataStoreService", "GetOrderedDataStore", function(_, nom)
	ordres[nom] = ordres[nom] or { ["501"] = 7300, ["502"] = 90 }
	local o = ordres[nom]
	return {
		SetAsync = function(_, cle, v) assert(type(cle) == "string" and v == math.floor(v)) o[cle] = v end,
		GetSortedAsync = function(_, montant, taille, mini)
			local l = {}
			for cle, v in o do if v >= mini then table.insert(l, { key = cle, value = v }) end end
			table.sort(l, function(x, y) return x.value > y.value end)
			return { GetCurrentPage = function() return table.move(l, 1, math.min(taille, #l), 1, {}) end }
		end,
	}
end)
roblox.implementMethod("Players", "GetNameFromUserIdAsync", function(_, id) return "Joueur" .. id end)
roblox.implementMethod("MarketplaceService", "UserOwnsGamePassAsync", function(_, id, passe) return passes[id .. ":" .. passe] == true end)
roblox.implementMethod("MarketplaceService", "PromptGamePassPurchase", function(_, j, passe) table.insert(vitrines, { j.Name, passe }) end)
local eau = 0
roblox.implementMethod("Terrain", "Clear", function() eau = 0 end)
roblox.implementMethod("Terrain", "FillBlock", function() eau += 1 end)
local impacts = 0
roblox.implementMethod("ParticleEmitter", "Emit", function() impacts += 1 end)
local mouvements = {}
roblox.implementMethod("Humanoid", "Move", function(h, d) mouvements[h] = d end)
local joueurs, stockage = {}, {}
local Players = jeu:GetService("Players")
local ws = jeu:GetService("Workspace")
roblox.implementMethod("Players", "GetPlayerByUserId", function(_, id) for _, j in joueurs do if j.UserId == id then return j end end return nil end)
roblox.implementMethod("Players", "GetPlayers", function() return table.clone(joueurs) end)
local magasin = {}
function magasin:GetAsync(cle) return stockage[cle] end
function magasin:SetAsync(cle, v) stockage[cle] = table.clone(v) end
roblox.implementMethod("DataStoreService", "GetDataStore", function() return magasin end)
local recues = {}
roblox.implementMethod("RemoteEvent", "FireClient", function(r, j, cle, v)
	table.insert(recues, { j.Name, cle, v })
	if j == joueurs[1] then r.OnClientEvent:Fire(cle, v) end
end)
roblox.implementMethod("RemoteEvent", "FireAllClients", function(r, cle, v)
	table.insert(recues, { "tous", cle, v })
	r.OnClientEvent:Fire(cle, v)
end)
local function corpsDe(nom)
	local m = roblox.Instance.new("Model")
	m.Name = nom
	local h = roblox.Instance.new("Humanoid")
	h.MoveDirection = Vector3.new(0, 0, 1)
	h.HipHeight = 2
	h.Parent = m
	for _, n in { "HumanoidRootPart", "Head" } do
		local p = roblox.Instance.new("Part")
		p.Name = n
		p.CFrame = CFrame.new()
		p.Parent = m
	end
	return m
end
local function attache(parent, nom)
	local a = roblox.Instance.new("Attachment")
	a.Name, a.Parent = nom, parent
end
roblox.implementMethod("Players", "CreateHumanoidModelFromDescription", function(_, d)
	local m = corpsDe("Robot")
	for _, p in { "BackAccessory", "HatAccessory", "FaceAccessory" } do
		local lu, v = pcall(function() return d[p] end)
		if lu and v ~= "" then
			local a, h = roblox.Instance.new("Accessory"), roblox.Instance.new("Part")
			h.Name, h.Parent, a.Parent = "Handle", a, m
			attache(h, if p == "BackAccessory" then "BodyBackAttachment" else "HatAttachment")
		end
	end
	return m
end)
roblox.implementMethod("Humanoid", "AddAccessory", function(h, a) a.Parent = h.Parent end)
roblox.implementMethod("Humanoid", "EquipTool", function(h, a) a.Parent = h.Parent end)
roblox.implementMethod("Humanoid", "ChangeState", function() end)
roblox.implementMethod("StarterGui", "SetCoreGuiEnabled", function() end)
local dateFictive = { year = 2026, month = 12, day = 31, hour = 18, min = 42, sec = 7 }
local faussOs = setmetatable({ clock = horloge, date = function() return dateFictive end }, { __index = os })
local cacheModules, alertes = {}, {}
local function executer(script)
	local env = {}
	env = {
		game = jeu, workspace = ws, script = script, task = tache, os = faussOs,
		warn = function(...) local t = { ... } for i, v in t do t[i] = tostring(v) end table.insert(alertes, table.concat(t, " ")) print("ALERTE", ...) end,
		require = function(m)
			local cle = m:GetFullName()
			cacheModules[cle] = cacheModules[cle] or executer(m)
			return cacheModules[cle]
		end,
	}
	for _, nom in { "Vector2", "Vector3", "CFrame", "Color3", "UDim", "UDim2", "Font", "Rect", "Enum", "NumberSequence", "NumberSequenceKeypoint", "ColorSequence", "ColorSequenceKeypoint", "NumberRange", "Region3" } do
		env[nom] = (roblox :: any)[nom]
	end
	env.Instance = { new = function(classe)
		local i = roblox.Instance.new(classe)
		if classe == "Sound" then i.IsPlaying = false end
		return i
	end }
	env.TweenInfo = { new = function(...) return { ... } end }
	env.Random = { new = function() return { NextNumber = function(_, a, b) return a + math.random() * (b - a) end } end }
	-- Lune ne déduit pas Position de CFrame
	local source = script.Source
	for _, nom in { "r", "s", "q", "ici", "cible" } do
		source = source:gsub("%f[%w]" .. nom .. "%.Position", nom .. ".CFrame.Position")
	end
	source = source:gsub("racine%(p%)%.Position", "racine(p).CFrame.Position")
	return luau.load(luau.compile(source), { debugName = script.Name, environment = env })()
end
local function ajouter(nom, id, locale)
	local j = roblox.Instance.new("Player" :: any)
	j.Name, j.UserId, j.DisplayName, j.LocaleId = nom, id, nom, locale
	j.Character = corpsDe(nom)
	j.Character:FindFirstChild("HumanoidRootPart").CFrame = CFrame.new(0, 503, -1336)
	j.Character.Parent = ws
	local pg = roblox.Instance.new("Folder")
	pg.Name = "PlayerGui"
	pg.Parent = j
	if process.args[1] == "bis" then -- les commandes de Roblox : « bis » joue avec la glisse, les autres sans
		local ps, mo = roblox.Instance.new("Folder"), roblox.Instance.new("ModuleScript")
		ps.Name, mo.Name, mo.Parent, ps.Parent = "PlayerScripts", "PlayerModule", ps, j
		mo.Source = 'local j = script.Parent.Parent return { GetControls = function() return { GetMoveVector = function() return j:GetAttribute("Commande") or Vector3.zero end } end }'
	end
	j.Parent = Players
	table.insert(joueurs, j)
	Players.PlayerAdded:Fire(j)
	return j, j.Character:FindFirstChild("HumanoidRootPart")
end
local function attendre(cond, s)
	local fin = horloge() + s
	while horloge() < fin do
		if cond() then return true end
		vraiTask.wait()
	end
	return cond()
end
-- Déplace les robots comme le ferait le moteur, et vérifie qu'ils ne traversent pas les murs invisibles
local sorties, bloques = 0, 0
vraiTask.spawn(function()
	local avant = horloge()
	while true do
		vraiTask.wait()
		local t = horloge()
		local dt = math.min(t - avant, 0.5)
		avant = t
		for h, d in mouvements do
			local m = h.Parent
			local r = m and m.Parent and m:FindFirstChild("HumanoidRootPart")
			if not r then mouvements[h] = nil continue end
			local p = r.CFrame.Position + d * h.WalkSpeed * dt
			if p ~= p then sorties += 1 end
			if math.abs(p.X) > 44 then p = Vector3.new(math.sign(p.X) * 44, p.Y, p.Z) end
			r.CFrame = CFrame.new(p)
			local humain = false
			for _, j in joueurs do humain = humain or j.Character == m end
			if math.abs(p.Z) > 147 and not humain then sorties += 1 end
		end
		jeu:GetService("RunService").Heartbeat:Fire(dt)
		jeu:GetService("RunService").RenderStepped:Fire(dt)
		for _, j in joueurs do j.AttributeChanged:Fire("Pieces") j.AttributeChanged:Fire("Missions") end
	end
end)

local fini, erreurTest = xpcall(function()
	local Shared = jeu:GetService("ReplicatedStorage").Shared
	local Config = executer(Shared.Config)
	if process.args[1] ~= "apercu" then Config.Butin.pieces, Config.Butin.chance = 0, 0 end -- semé plus tard, pour des comptes exacts
	local Textes = executer(Shared.Textes)
	cacheModules[Shared.Config:GetFullName()], cacheModules[Shared.Textes:GetFullName()] = Config, Textes
	for cle, t in Textes.Mots do
		if #t ~= 4 then verifier("quatre langues : " .. cle, false) end
	end
	for _, r in Config.Rayons do for _, t in r.articles do if not Textes.Mots[t.id] or (t.invention and not Textes.Mots["Effet" .. t.id]) then verifier("nom de " .. t.id, false) end end end
	local langue = Textes.Langue
	Textes.Langue = 1
	verifier("textes à plusieurs valeurs", Textes.lire("EffetNocturne", 2.6, 17, 10) == "Ralentit les coureurs autour 2.6 s\nPortée 17 · toutes les 10 s" and Textes.lire("EffetPiege", 2, 3) == "Pose un piège : étourdit 3 s\n2 max par manche · se consomme" and Textes.lire("EffetBonus", 50) == "+50 % de pièces")
	Textes.Langue = langue
	verifier("langues", Textes.depuisLocale("fr-fr") == 1 and Textes.depuisLocale("de-de") == 3 and Textes.depuisLocale("pt-br") == 2)
	ws.CurrentCamera.ViewportSize = roblox.Vector2.new(844, 390)
	Players.LocalPlayer = nil
	local lancer = function(s) vraiTask.spawn(proteger, executer, s) end
	lancer(jeu:GetService("ServerScriptService").Server.Principal)
	verifier("champ construit", attendre(function() return ws:FindFirstChild("Piste") ~= nil and ws:GetAttribute("Phase") == "Vote" end, 10))
	local champ = ws.Piste
	-- Chaque lieu : poids, piste plate, aucun obstacle
	local Carte = cacheModules[jeu:GetService("ServerScriptService").Server.Carte:GetFullName()]
	for _, nom in Config.Lieux do
		verifier("nom du lieu " .. nom, Textes.Mots[nom] ~= nil)
		Carte.charger(nom)
		local annonce = ws:GetAttribute("Lieu") -- tout de suite : le vote peut finir pendant le comptage
		local n = 0
		for _, p in champ:GetDescendants() do if p:IsA("BasePart") then n += 1 end end
		print("  " .. nom .. " : " .. n .. " pièces")
		verifier("décor léger, lieu annoncé, vignette", n < 3900 and (annonce == nom or process.args[1] == "apercu") and Config.Vignettes[nom] ~= nil)
		local gene = 0 -- rien du décor lointain ne doit empiéter sur la piste
		for _, p in champ:GetDescendants() do
			if p:IsA("BasePart") and p.Parent.Name ~= "Flotte" then -- le traîneau vole bien au-dessus
				local c, r = p.CFrame.Position, math.min(p.Size.X, p.Size.Z) / 2
				if math.abs(c.X) - r < Config.DemiLargeur and math.abs(c.Z) - r < 146 and c.Y + p.Size.Y / 2 > 0.1 and p.Size.X < 1000 and p.Transparency < 0.95 and p.Name ~= "Ligne" and c.Y + p.Size.Y / 2 > 0.2 then gene += 1 end
			end
		end
		verifier("rien ne déborde sur la piste (" .. gene .. ")", gene == 0)
		if process.args[1] == "apercu" then
			local l, sol = {}, {}
			for _, p in champ:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 0.95 then
					table.insert(l, { sh = if p:IsA("Part") then p.Shape.Name else nil, n = p.Name, k = p.ClassName, c = { p.Color.R, p.Color.G, p.Color.B }, m = p.Material.Name, t = p.Transparency, s = { p.Size.X, p.Size.Y, p.Size.Z }, cf = { p.CFrame:GetComponents() } })
				end
			end
			fs.writeFile(process.args[2] .. "/" .. nom .. ".json", require("@lune/serde").encode("json", { parts = l, sol = sol }))
		end
	end
	Carte.charger("Lac")
	local a, ra = ajouter("Alice", 1, "fr-fr")
	Players.LocalPlayer = a
	lancer(jeu:GetService("StarterPlayer").StarterPlayerScripts.Client.Principal)
	verifier("interface créée", attendre(function() return a.PlayerGui:FindFirstChild("Traversee") ~= nil end, 5))
	local gui = a.PlayerGui.Traversee
	if process.args[1] == "apercu" then -- exporte la scène et l'interface pour les regarder
	local function noeud(o)
		local e = { k = o.ClassName, n = o.Name, e = {} }
		if o:IsA("GuiObject") then
			local p, t = o.Position, o.Size
			e.p, e.t = { p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset }, { t.X.Scale, t.X.Offset, t.Y.Scale, t.Y.Offset }
			e.a = { o.AnchorPoint.X, o.AnchorPoint.Y }
			e.c = { o.BackgroundColor3.R, o.BackgroundColor3.G, o.BackgroundColor3.B, o.BackgroundTransparency }
			e.v, e.z, e.r = o.Visible, o.ZIndex, o.Rotation
			if o:IsA("TextLabel") or o:IsA("TextButton") then
				e.x = { t = o.Text, s = o.TextSize, f = o.FontFace.Family, g = o.FontFace.Weight.Name, c = { o.TextColor3.R, o.TextColor3.G, o.TextColor3.B, o.TextTransparency }, h = o.TextXAlignment.Name, v = o.TextYAlignment.Name, w = o.TextWrapped }
			end
			if o:IsA("ViewportFrame") then e.inv = o:GetAttribute("Objet") end
			if o:IsA("ImageLabel") then
				e.img = o.Image
				e.ic = { o.ImageColor3.R, o.ImageColor3.G, o.ImageColor3.B }
				e.ir = { o.ImageRectOffset.X, o.ImageRectOffset.Y, o.ImageRectSize.X }
				if o.ScaleType == Enum.ScaleType.Slice then e.is = { o.SliceCenter.Min.X, o.SliceCenter.Min.Y, o.SliceCenter.Max.X, o.SliceCenter.Max.Y, o.SliceScale } end
			end
		elseif o:IsA("UICorner") then
			e.u = { o.CornerRadius.Scale, o.CornerRadius.Offset }
		elseif o:IsA("UIStroke") then
			e.st = { o.Color.R, o.Color.G, o.Color.B, o.Transparency, o.Thickness, o.ApplyStrokeMode.Name }
		elseif o:IsA("UIGradient") then
			local k = {}
			for _, q in o.Color.Keypoints do table.insert(k, { q.Time, q.Value.R, q.Value.G, q.Value.B }) end
			local ks = {}
			for _, q in o.Transparency.Keypoints do table.insert(ks, { q.Time, q.Value }) end
			e.g = { k, o.Offset.Y, o.Rotation, ks }
		elseif o:IsA("UIScale") then
			e.sc = o.Scale
		end
		for _, f in o:GetChildren() do
			table.insert(e.e, noeud(f))
		end
		return e
	end
		local sortie = process.args[2]
		local function ecran(nom)
			fs.writeFile(sortie .. "/ui_" .. nom .. ".json", require("@lune/serde").encode("json", noeud(gui)))
		end
		vraiTask.wait(0.1)
		attendre(function() return gui.Vote.Visible and gui.Vote.Carte1.Bas.Nom.Text ~= "" end, 200)
		jeu:GetService("ReplicatedStorage").Vote.OnServerEvent:Fire(a, 2)
		vraiTask.wait(0.05)
		ecran("cartes")
		cacheModules[jeu:GetService("ServerScriptService").Server.Donnees:GetFullName()].gagner(a, 2130)
		vraiTask.wait(0.05)
		attendre(function() return ws:GetAttribute("Phase") == "Attente" and gui.Menu.Visible and gui.Equipement.Visible end, 30)
		verifier("menu du lobby", gui.Menu.Visible and gui.Equipement.Visible)
		do
			local D = cacheModules[jeu:GetService("ServerScriptService").Server.Donnees:GetFullName()]
			for _, x in { { "Manches", 3 }, { "Lignes", 6 }, { "Butin", 11 }, { "Parfaites", 2 }, { "Captures", 1 } } do D.mission(a, x[1], x[2]) end
			vraiTask.wait(0.05)
		end
		ecran("lobby")
		-- Tableaux remplis avec des joueurs inventés, pour l'aperçu
		for cle, base in { Temps = 171000, Victoires = 214, Prises = 655 } do
			local g = ws.Hub["Tableau" .. cle].Ecran
			for i, n in { "NovaGlace", "Zephyr_77", "LunaBlanche", "TurboMax", "Kiwi_Pro", "Sirocco", "PetitLoup", "Arkanis", "MissTempo", "Pixel_Roi" } do
				g["Ligne" .. i].Nom.Text = n
				local v = math.floor(base * 0.86 ^ (i - 1))
				g["Ligne" .. i].Valeur.Text = if cle == "Temps" then Textes.duree(v) else tostring(v)
				g["Ligne" .. i].Photo.Image = ""
			end
			fs.writeFile(sortie .. "/ui_tab_" .. cle .. ".json", require("@lune/serde").encode("json", noeud(g)))
		end
		gui.Menu.OuvrirRoue.Activated:Fire()
		vraiTask.wait(0.05)
		ecran("roue")
		gui.Roue.Fenetre.Fermer.Activated:Fire()
		jeu:GetService("ReplicatedStorage").Action.OnServerEvent:Fire(a, "Lune")
		vraiTask.wait(0.05)
		local gb = gui.Boutique
		gb.Visible = true
		gb.Fenetre:FindFirstChildOfClass("UIScale").Scale = (390 - 14) / 428
		for _, r in { "Exclusifs", "Epees", "Objets", "Ailes", "Chapeaux", "Trainees", "Danses" } do
			gb.Fenetre.Entete[r].Activated:Fire()
			vraiTask.wait(0.03)
			gb.Fenetre.Grille[({ Exclusifs = "Solaris", Epees = "Eclipse", Danses = "DanseFloss", Objets = "Soin", Ailes = "AilesMinuit", Chapeaux = "Couronne2027", Trainees = "Arc" })[r]].Activated:Fire()
			vraiTask.wait(0.03)
			gui.Boutique.Visible, gui.Menu.Visible, gui.Equipement.Visible = true, false, false
			ecran("rayon_" .. r)
		end
		gb.Visible = false
		cacheModules[jeu:GetService("ReplicatedStorage").Shared.Config:GetFullName()].PoidsJoueur = 1000
		attendre(function() return ws:GetAttribute("Phase") == "Pret" end, 25)
		vraiTask.wait(0.05)
		a:SetAttribute("Ailes", "AilesDragon")
		vraiTask.wait(0.05)
		ecran("menu")
		cacheModules[jeu:GetService("ReplicatedStorage").Shared.Config:GetFullName()].PoidsJoueur = 1000
		attendre(function() return gui.Question.Visible end, 60)
		vraiTask.wait(0.05)
		gui.Question.Visible, gui.Equipement.Visible, gui.Vote.Visible, gui.Menu.Visible = true, false, false, false
		gui.Esquive.Visible, gui.Frapper.Visible, gui.Voler.Visible, gui.Objet.Visible, gui.Danser.Visible = false, false, false, false, false
		ecran("question")
		gui.Question.Visible = false
		jeu:GetService("ReplicatedStorage").Decision.OnServerEvent:Fire(a, "Heros")
		a:SetAttribute("Ailes", "AilesDragon")
		a:SetAttribute("Arme", "Eclipse")
		a:SetAttribute("ObjetEnJeu", "Piege")
		a:SetAttribute("Usages", 2)
		for i, role in { "Coureur", "Chasseur" } do
			gui.Question.Visible = false
			a:SetAttribute("Role", role)
			a:SetAttribute("Arrive", false)
			ws:SetAttribute("Phase", "Course")
			ws:SetAttribute("Fin", horloge() + 32)
			ws:SetAttribute("Evenement", "Blizzard")
			for _, v in { { "Onyx", "Vega" }, { "Onyx", "Alice" } } do jeu:GetService("ReplicatedStorage").Annonce.OnClientEvent:Fire("Prise", v) end
			vraiTask.wait(0.03)
			ecran(if i == 1 then "jeu" else "jeu2")
		end
		attendre(function() return gui.Final.Visible end, 200)
		vraiTask.wait(0.12)
		ecran("note")
		local mini = {}
		for _, m in jeu:GetService("ReplicatedStorage").Miniatures:GetChildren() do
			local l = {}
			for _, p in m:GetDescendants() do if p:IsA("BasePart") then
				table.insert(l, { sh = if p:IsA("Part") then p.Shape.Name else nil, n = p.Name, k = p.ClassName, c = { p.Color.R, p.Color.G, p.Color.B }, m = p.Material.Name, t = p.Transparency, s = { p.Size.X, p.Size.Y, p.Size.Z }, cf = { p.CFrame:GetComponents() } })
			end end
			fs.writeFile(sortie .. "/mini_" .. m.Name .. ".json", require("@lune/serde").encode("json", { parts = l }))
		end
		-- figurines du choix et déguisements sur un mannequin
		local Costume = executer(jeu:GetService("ServerScriptService"):FindFirstChild("Costume", true))
		local function sauver(nom, m)
			local l = {}
			for _, p in m:GetDescendants() do if p:IsA("BasePart") then
				table.insert(l, { sh = p.Shape.Name, n = p.Name, k = p.ClassName, c = { p.Color.R, p.Color.G, p.Color.B }, m = p.Material.Name, t = p.Transparency, s = { p.Size.X, p.Size.Y, p.Size.Z }, cf = { p.CFrame:GetComponents() } })
			end end
			fs.writeFile(sortie .. "/mini_" .. nom .. ".json", require("@lune/serde").encode("json", { parts = l }))
		end
		for _, c in { "Heros", "Poulet", "Chasseur" } do
			local m = roblox.Instance.new("Model")
			for nom, d in { UpperTorso = { 2, 1.6, 1, 0, 3.2 }, LowerTorso = { 2, 0.4, 1, 0, 2.2 }, Head = { 1.2, 1.2, 1.2, 0, 4.6 }, LG = { 0.95, 2, 0.95, -0.5, 1 }, LD = { 0.95, 2, 0.95, 0.5, 1 }, BG = { 0.95, 2, 0.95, -1.5, 3 }, BD = { 0.95, 2, 0.95, 1.5, 3 } } do
				local p = roblox.Instance.new("Part")
				p.Name, p.Size, p.CFrame, p.Color, p.Parent = nom, roblox.Vector3.new(d[1], d[2], d[3]), roblox.CFrame.new(d[4], d[5], 0), if nom == "Head" then roblox.Color3.fromRGB(255, 206, 160) else roblox.Color3.fromRGB(80, 140, 220), m
			end
			if c == "Chasseur" then Costume.chasseur(m) else Costume.deguiser(m, c) end
			sauver("cos" .. c, m)
		end
		process.exit(0)
	end
	verifier("la manche démarre seul avec des robots", attendre(function() return ws:GetAttribute("Phase") == "Tirage" end, 25))
	attendre(function() return ws:GetAttribute("Phase") == "Pret" end, 25)
	verifier("dix participants", ws:GetAttribute("Coureurs") + ws:GetAttribute("Chasseurs") == Config.Participants)
	local vuesSurprises, surprisesTot, elansVus, dejaS = 0, 0, 0, {}
	vraiTask.spawn(function()
		while true do
			vraiTask.wait()
			local e = ws:GetAttribute("Evenement") or ""
			if e ~= "" then
				if not dejaS[e] then dejaS[e] = true vuesSurprises += 1 end
				if ws:GetAttribute("Traversee") == 1 then surprisesTot += 1 end
			end
			if ws:GetAttribute("Phase") == "Course" then elansVus = #ws.Elans:GetChildren() end
		end
	end)
	-- Alice répond quand on la choisit : poulet d'abord, héroïne plus tard
	local bravoure, choisie, heroique, faux = false, 0, 0, 0
	vraiTask.spawn(function()
		local Decision = jeu:GetService("ReplicatedStorage").Decision
		while true do
			vraiTask.wait()
			if ws:GetAttribute("Phase") == "Decision" and ws:GetAttribute("Choisi") == "Alice" then
				choisie += 1
				if not attendre(function() return gui.Question.Visible end, 3) then faux += 1 end
				Decision.OnServerEvent:Fire(a, "Pirate")
				Decision.OnServerEvent:Fire(a, if bravoure then "Heros" else "Poulet")
				attendre(function() return ws:GetAttribute("Phase") ~= "Decision" end, 12)
				if gui.Question.Visible then faux += 1 end
				if bravoure and attendre(function() return ws:GetAttribute("Phase") == "Heros" end, 8) then
					local s, avant = if ws:GetAttribute("Traversee") % 2 == 1 then 1 else -1, a:GetAttribute("Pieces")
					local z = -117 * s
					local devant = 0
					while ws:GetAttribute("Phase") == "Heros" and not a:GetAttribute("Arrive") do
						z += s * 2.5
						ra.CFrame = CFrame.new(38, 30, z)
						for _, m in ws:GetChildren() do -- personne d'autre ne part
							local r = m ~= a.Character and m:FindFirstChildOfClass("Humanoid") and not m:FindFirstChild("Tenue") and m:FindFirstChild("HumanoidRootPart")
							if r and math.abs(r.CFrame.Position.Z) < 119 then devant += 1 end
						end
						vraiTask.wait(0.1 / VITESSE)
					end
					vraiTask.wait(0.5 / VITESSE)
					if a:GetAttribute("Pieces") == avant + 40 and a:GetAttribute("Fragments") > 0 and devant == 0 then heroique += 1 else faux += 1 print("  héros :", a:GetAttribute("Pieces"), avant, devant) end
				end
			elseif ws:GetAttribute("Phase") == "Decision" and gui.Question.Visible then
				faux += 1
			end
		end
	end)
	verifier("première manche : coureur", a:GetAttribute("Role") == "Coureur")
	local mesh = 0
	for _, m in ws:GetChildren() do if m:FindFirstChild("Tenue") then mesh += 1 end end
	verifier("une seule personne attrape au départ", mesh == 1 and ws:GetAttribute("Chasseurs") == 1)
	verifier("barrières fermées", champ:FindFirstChild("Barriere").CanCollide)
	-- Alice traverse trois fois sans se faire toucher : on la fait passer en hauteur, à vitesse normale
	for n = 1, 3 do
		verifier("traversée " .. n, attendre(function() return ws:GetAttribute("Phase") == "Course" and ws:GetAttribute("Traversee") == n end, 110) or ws:GetAttribute("Phase") == "Resultats")
		if ws:GetAttribute("Phase") ~= "Course" then break end
		verifier("barrières ouvertes", not champ:FindFirstChild("Barriere").CanCollide)
		verifier("zone d'arrivée illuminée", attendre(function() return ws.Arrivee.Transparency < 1 end, 1))
		verifier("contours d'équipe en course", attendre(function() return a.Character:FindFirstChild("Equipe") ~= nil end, 4))
		verifier("bouton d'esquive visible", attendre(function() return gui.Esquive.Visible end, 1))
		if process.args[1] == "bis" and n == 1 then
			local h, regard = a.Character.Humanoid, ws.CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)
			a:SetAttribute("Commande", Vector3.new(0, 0, -1))
			verifier("glisse : on accélère", attendre(function() return h.WalkSpeed > 18 end, 3))
			verifier("glisse : on part là où regarde la caméra", (mouvements[h] - (if regard.Magnitude > 0.01 then regard.Unit else Vector3.new(0, 0, -1))).Magnitude < 0.05)
			a:SetAttribute("Commande", Vector3.zero)
			vraiTask.wait(0.012)
			local v = h.WalkSpeed
			verifier("glisse : on dérape en lâchant (" .. math.floor(v) .. ")", v > 0 and v < 30)
			verifier("glisse : puis on s'arrête", attendre(function() return h.WalkSpeed == 0 end, 3))
		end
		local s = if n % 2 == 1 then 1 else -1
		local z = -128 * s
		while a:GetAttribute("Role") == "Coureur" and not a:GetAttribute("Arrive") and ws:GetAttribute("Phase") == "Course" do
			z += s * 25 * 0.1
			ra.CFrame = CFrame.new(41, 30, z)
			vraiTask.wait(0.1 / VITESSE)
			if math.abs(z) > 140 then vraiTask.wait(0.5 / VITESSE) end
		end
		verifier("arrivée à l'abri, pièces gagnées", a:GetAttribute("Arrive") == true and a:GetAttribute("Pieces") == 10 * n)
		print("  coureurs " .. ws:GetAttribute("Coureurs") .. ", chasseurs " .. ws:GetAttribute("Chasseurs"))
	end
	verifier("résultats", attendre(function() return ws:GetAttribute("Phase") == "Resultats" end, 60))
	verifier("scène de fin", attendre(function() return gui.Final.Visible and gui.Final.Titre.Camp.Text == "VICTOIRE DES COUREURS" and gui.Final.Titre.Nom.Text ~= "" end, 3))
	verifier("gains affichés", attendre(function() return gui.Final.Titre.Gains.Text == "+ 80 pièces" end, 3))
	vraiTask.wait(0.05)
	verifier("caméra de cinéma, score effacé", ws.CurrentCamera.CameraType == Enum.CameraType.Scriptable and not gui.Barre.Visible and not gui.Etape.Visible)
	verifier("les gagnants sont dans le cadre", math.abs(ra.CFrame.Position.X) < 25 and math.abs(ra.CFrame.Position.Z) < 20)
	print("  fin affichée : " .. gui.Final.Titre.Nom.Text .. " / " .. gui.Final.Titre.Exploit.Text .. " / " .. gui.Final.Titre.Gains.Text)
	verifier("victoire payée", attendre(function() return a:GetAttribute("Victoires") == 1 and a:GetAttribute("Pieces") == 80 end, 3))
	print("  attrapés : " .. ws:GetAttribute("Chasseurs") - 1)
	print("  bilan manche 1 : " .. ws:GetAttribute("Coureurs") .. " survivants")
	verifier("robots retirés après la manche", attendre(function() return ws:GetAttribute("Phase") == "Vote" and not ws:FindFirstChild("Orion") and not ws:FindFirstChild("Vega") end, 20))
	verifier("ambiance remise", ws:GetAttribute("Traversee") == 0)

	-- Boutique
	local Action = jeu:GetService("ReplicatedStorage").Action
	Action.OnServerEvent:Fire(a, "Lune")
	verifier("achat refusé sans pièces", a:GetAttribute("Trainee") == "" and a:GetAttribute("Pieces") == 80)
	Action.OnServerEvent:Fire(a, 12) Action.OnServerEvent:Fire(a, "Pirate")
	cacheModules[jeu:GetService("ServerScriptService").Server.Donnees:GetFullName()].gagner(a, 100)
	Action.OnServerEvent:Fire(a, "Lune")
	verifier("traînée achetée et portée", a:GetAttribute("Trainee") == "Lune" and a:GetAttribute("Pieces") == 80 and ra:FindFirstChild("Trainee") ~= nil)
	Action.OnServerEvent:Fire(a, "Lune")
	verifier("traînée retirée sans repayer", a:GetAttribute("Trainee") == "" and a:GetAttribute("Pieces") == 80 and ra:FindFirstChild("Trainee") == nil)
	local Donnees = cacheModules[jeu:GetService("ServerScriptService").Server.Donnees:GetFullName()]
	-- Danse : achetée, faite au lobby en musique, arrêtée quand on bouge
	Donnees.gagner(a, 700)
	Action.OnServerEvent:Fire(a, "DanseFloss")
	verifier("bouton DANSER", a:GetAttribute("Danse") == "DanseFloss" and a:GetAttribute("Pieces") == 80 and attendre(function() return gui.Danser.Visible or ws:GetAttribute("Phase") == "Vote" end, 2))
	local versDanse = jeu:GetService("ReplicatedStorage").Lobby.OnServerEvent
	versDanse:Fire(a, "Danser")
	local sonDanse = ra:FindFirstChild("MusiqueDanse")
	verifier("danse en musique", sonDanse ~= nil and sonDanse.IsPlaying and string.find(sonDanse.SoundId, "1843468325") ~= nil)
	ra.CFrame = ra.CFrame + Vector3.new(6, 0, 0)
	verifier("bouger arrête la danse", attendre(function() return ra:FindFirstChild("MusiqueDanse") == nil end, 2))
	-- Objets : à l'unité, neuf au plus ; les choisir ne coûte rien
	verifier("trois kits offerts", a:GetAttribute("StockSoin") == 3)
	Donnees.gagner(a, 40 * 7)
	for _ = 1, 8 do Action.OnServerEvent:Fire(a, "Soin") end
	verifier("objets : neuf au plus", a:GetAttribute("StockSoin") == 9 and a:GetAttribute("Pieces") == 80 + 40)
	Action.OnServerEvent:Fire(a, "Teleporteur")
	Action.OnServerEvent:Fire(a, "Teleporteur")
	verifier("objets : une pièce de moins, rien de plus", a:GetAttribute("StockTeleporteur") == 1 and a:GetAttribute("Pieces") == 30 and a:GetAttribute("Objet") == "Soin")
	Action.OnServerEvent:Fire(a, "Bulle", "Porter")
	verifier("objets : on ne porte pas ce qu'on n'a pas", a:GetAttribute("Objet") == "Soin")
	Action.OnServerEvent:Fire(a, "Teleporteur", "Porter")
	verifier("objets : porter", a:GetAttribute("Objet") == "Teleporteur" and a:GetAttribute("Pieces") == 30)
	Action.OnServerEvent:Fire(a, "Soin", "Porter")
	Donnees.gagner(a, 50)
	-- Article rare : seulement contre des fragments
	Donnees.gagner(a, 9000)
	Donnees.modifier(a, function(d) d.Fragments = 6 end)
	Action.OnServerEvent:Fire(a, "Couronne2027")
	verifier("rare : refusé avec six fragments et 9000 pièces", a:GetAttribute("Chapeau") == "" and a:GetAttribute("Pieces") == 9080)
	Donnees.modifier(a, function(d) d.Fragments, d.Pieces = 7, 80 end)
	gui.Boutique.Visible = true
	Action.OnServerEvent:Fire(a, "Couronne2027")
	verifier("confettis à l'achat", attendre(function() return gui.Boutique:FindFirstChild("Confettis") ~= nil end, 2))
	gui.Boutique.Visible = false
	verifier("chapeau acheté et porté", a:GetAttribute("Chapeau") == "Couronne2027" and a:GetAttribute("Fragments") == 0 and a:GetAttribute("Pieces") == 80 and a:GetAttribute("Trainee") == "")
	local Costume = cacheModules[jeu:GetService("ServerScriptService").Server.Costume:GetFullName()]
	Costume.enlever(a.Character)
	local function porte(nom) return a.Character:FindFirstChild(nom) ~= nil end
	Donnees.gagner(a, 700)
	Action.OnServerEvent:Fire(a, "Comete")
	verifier("couronne et katana portés", porte("Boutique_Couronne2027") and porte("Boutique_Comete") and a:GetAttribute("Arme") == "Comete")
	Costume.chasseur(a.Character)
	verifier("attrapeur : couronne à cornes, katana gardé", not porte("Boutique_Couronne2027") and porte("Boutique_Comete") and porte("Tenue"))
	Costume.deguiser(a.Character, "Poulet")
	verifier("poulet : costume, épée gardée", porte("Deguise_121390996") and porte("Boutique_Comete") and not porte("Boutique_Couronne2027") and not porte("Tenue"))
	Costume.deguiser(a.Character, "Heros")
	verifier("héros : cape et masque", porte("Deguise_501959589") and porte("Deguise_13844618") and not porte("Deguise_121390996") and porte("Contour"))
	Costume.enlever(a.Character)
	verifier("les articles reviennent", porte("Boutique_Couronne2027") and porte("Boutique_Comete") and not porte("Deguise_501959589") and not porte("Contour"))
	-- Vitrine : sans avatar, le dessin ; avec, l'avatar porte l'article
	local bq = gui.Boutique.Fenetre
	verifier("vitrine et cartes", bq.Vitrine:FindFirstChild("Dessin") ~= nil and #bq.Grille:GetChildren() == 6)
	local buste = roblox.Instance.new("Part")
	buste.Name, buste.Parent = "UpperTorso", a.Character
	local paume = roblox.Instance.new("Part")
	paume.Name, paume.Parent = "RightHand", a.Character
	attache(paume, "RightGripAttachment")
	attache(buste, "BodyBackAttachment") attache(a.Character.Head, "HatAttachment")
	bq.Entete.Objets.Activated:Fire()
	vraiTask.wait(0.02)
	verifier("barre d'équipement", gui.Equipement.Arme.Nom.Text == Textes.lire("Comete") and gui.Equipement.Objet.Nom.Text == Textes.lire("Soin"))
	gui.Equipement.Ailes.Activated:Fire()
	verifier("CHANGER ouvre le bon rayon", gui.Boutique.Visible and bq.Grille:FindFirstChild("AilesEau") ~= nil)
	gui.Boutique.Visible = false
	bq.Entete.Objets.Activated:Fire()
	vraiTask.wait(0.02)
	verifier("vitrine des objets", bq.Vitrine:FindFirstChild("Dessin") ~= nil and bq.Vitrine.Dessin.Invention:GetAttribute("Objet") == "Soin" and not bq.Vitrine.Vue.Visible)
	for _, r in { "Ailes", "Chapeaux", "Trainees", "Danses", "Epees" } do
		bq.Entete[r].Activated:Fire()
		vraiTask.wait(0.02)
		local monde = bq.Vitrine.Vue:FindFirstChildOfClass("WorldModel")
		local m = monde and monde:FindFirstChildOfClass("Model")
		local n = 0
		for _, o in if m then m:GetChildren() else {} do if o:IsA("Accessory") or o.Name == "Epee" then n += 1 end end
		verifier("essayage " .. r, m ~= nil and #monde:GetChildren() == 1 and bq.Vitrine.Vue.Visible and bq.Vitrine:FindFirstChild("Dessin") == nil and (if r == "Trainees" then n == 0 and bq.Vitrine.Vue:FindFirstChild("Essai") ~= nil elseif r == "Danses" then n == 0 else n == 1))
	end
	buste:Destroy() paume:Destroy()
	local art = jeu:GetService("ReplicatedStorage").Articles
	local lame = art.Eclipse
	local soudees = 0
	for _, p in lame:GetChildren() do if p.Name == "Piece" and p:FindFirstChildOfClass("Weld") and not p.Anchored then soudees += 1 end end
	verifier("épées assemblées (" .. soudees .. " pièces soudées)", soudees == #lame:GetChildren() - 2 and lame:FindFirstChild("Aura") ~= nil and #lame.Aura:GetChildren() == 3 and lame:FindFirstChildWhichIsA("Script") == nil)
	-- Poignée tenue droite : la pointe de la lame est devant la main
	local bout = lame.Grip:Inverse() * lame.Handle.CFrame:Inverse() * roblox.CFrame.new(0, 4.4, 0)
	verifier("prise en main", math.abs(bout.X) < 0.01 and math.abs(bout.Y - 4.4) < 0.01)
	Action.OnServerEvent:Fire(a, "Nocturne")

	-- Manche 2 : Alice se fait toucher, Bruno arrive en cours de route
	-- Vote : Alice change d'avis, une voix absurde est ignorée, la carte la plus demandée gagne
	local Vote = jeu:GetService("ReplicatedStorage").Vote
	do
		local Sons, sans = cacheModules[jeu:GetService("StarterPlayer").StarterPlayerScripts.Client.SonsArmes:GetFullName()], {}
		for _, r in Config.Rayons do
			for _, arme in r.articles do
				if arme.place == "Outil" then
					local avant = sonsJoues[arme.id] or 0
					Sons.frapper(arme.id, Vector3.zero)
					if (sonsJoues[arme.id] or 0) ~= avant + 1 then table.insert(sans, arme.id) end
				end
			end
		end
		verifier("chaque arme a son propre son " .. table.concat(sans, ","), #sans == 0 and (sonsJoues.Eclipse or 0) > 0)
		verifier("les coups des robots s'entendent", Sons.joues > 0)
	end
	verifier("bulletin affiché", attendre(function() return ws:GetAttribute("Phase") == "Vote" and gui.Vote.Visible end, 30))
	verifier("tout est rangé pour le vote", ws:GetAttribute("Choisi") == "" and not gui.Question.Visible)
	verifier("maquettes 3D affichées", attendre(function() return gui.Vote.Carte1.Vue:FindFirstChildOfClass("Model") ~= nil and gui.Vote.Carte3.Vue:FindFirstChildOfClass("Model") ~= nil end, 2))
	verifier("scène de fin refermée, caméra rendue", not gui.Final.Visible and gui.Barre.Visible and ws.CurrentCamera.CameraType == Enum.CameraType.Custom)
	Vote.OnServerEvent:Fire(a, 1) Vote.OnServerEvent:Fire(a, 9) Vote.OnServerEvent:Fire(a, "2") Vote.OnServerEvent:Fire(a, 3)
	verifier("une seule voix par joueur", ws:GetAttribute("Voix") == "0,0,1")
	local voulu, avantVote = string.split(ws:GetAttribute("Choix"), ",")[3], ws:GetAttribute("Lieu")
	attendre(function() return ws:GetAttribute("Phase") == "Attente" end, 20)
	verifier("la carte élue est chargée", ws:GetAttribute("Lieu") == voulu and voulu ~= avantVote and champ:FindFirstChild(voulu) ~= nil)
	Vote.OnServerEvent:Fire(a, 1)
	verifier("vote fermé ensuite", ws:GetAttribute("Voix") == "0,0,1" and attendre(function() return not gui.Vote.Visible end, 2))
	local cartes = { voulu }
	verifier("deuxième manche", attendre(function() return ws:GetAttribute("Phase") == "Course" end, 90))
	ra.CFrame = CFrame.new(0, 3, -130)
	vraiTask.wait(0.2 / VITESSE)
	local chasseur
	for _, m in ws:GetChildren() do if m:FindFirstChild("Tenue") and m ~= a.Character then chasseur = m end end
	local Pouvoir = jeu:GetService("ReplicatedStorage").Pouvoir
	local function recu(cle)
		local n = 0
		for _, x in recues do if x[1] == "Alice" and x[2] == cle then n += 1 end end
		return n
	end
	if a:GetAttribute("Role") == "Coureur" and chasseur then
		-- Coureuse : elle esquive mais ne frappe pas
		verifier("coureur : ESQUIVE, pas de FRAPPER", attendre(function() return gui.Esquive.Visible and not gui.Frapper.Visible and not gui.Voler.Visible end, 2))
		if chasseur.Parent then ra.CFrame = chasseur.HumanoidRootPart.CFrame * CFrame.new(7, 0, 0) end
		Pouvoir.OnServerEvent:Fire(a)
		verifier("coureur : son coup est refusé", (a:GetAttribute("Recharge") or 0) == 0 and chasseur:FindFirstChild("Etoiles") == nil)
		ra.CFrame = CFrame.new(0, 3, -130)
		attendre(function()
			if chasseur.Parent then ra.CFrame = chasseur.HumanoidRootPart.CFrame end
			return a:GetAttribute("Role") == "Chasseur"
		end, 20)
		verifier("la couronne a paré deux touches", recu("Bouclier") == 2)
		Action.OnServerEvent:Fire(a, "Couronne2027")
	end
	-- Kit de soin : touchée, elle repart ; une seule fois par manche
	Pouvoir.OnServerEvent:Fire(a, "Objet")
	verifier("kit de soin : elle court à nouveau", a:GetAttribute("Role") == "Coureur" and not a.Character:FindFirstChild("Tenue") and recu("Revenu") == 1 and a:GetAttribute("Usages") == 0 and a:GetAttribute("StockSoin") == 8 and a.Character:FindFirstChild("Bulle") ~= nil)
	attendre(function()
		for _, m in ws:GetChildren() do if m:FindFirstChild("Tenue") and m ~= a.Character then ra.CFrame = m.HumanoidRootPart.CFrame end end
		return a:GetAttribute("Role") == "Chasseur"
	end, 20)
	Pouvoir.OnServerEvent:Fire(a, "Objet")
	verifier("touchée : elle devient chasseur", a:GetAttribute("Role") == "Chasseur" and a.Character:FindFirstChild("Tenue") ~= nil)
	verifier("attrapeur : FRAPPER, pas d'ESQUIVE", attendre(function() return gui.Frapper.Visible and not gui.Esquive.Visible or ws:GetAttribute("Phase") ~= "Course" end, 2))
	do
		local function cris() local n = 0 for _, x in recues do if x[2] == "Cri" and x[3].qui == "Alice" then n += 1 end end return n end
		local fait = attendre(function() Pouvoir.OnServerEvent:Fire(a, "Cri") return cris() > 0 or ws:GetAttribute("Phase") ~= "Course" end, 6)
		Pouvoir.OnServerEvent:Fire(a, "Cri")
		verifier("cri : une fois, puis il recharge", fait and cris() <= 1)
	end
	verifier("et reste étourdie un instant", (a:GetAttribute("Etourdi") or 0) > horloge() - 8)
	local b = ajouter("Bruno", 2, "de-de")
	verifier("arrivée en pleine manche : elle attend au lobby", not attendre(function() return b:GetAttribute("Role") == "Chasseur" end, 2))
	local RS = jeu:GetService("ReplicatedStorage")
	local versLobby = RS.Lobby.OnServerEvent
	-- La roue : un tour offert, puis 150 pièces ; chances justes ; armes exclusives jamais données
	local Commerce = cacheModules[jeu:GetService("ServerScriptService").Server.Commerce:GetFullName()]
	local Donnees = cacheModules[jeu:GetService("ServerScriptService").Server.Donnees:GetFullName()]
	local somme, vus = 0, {}
	for i, lot in Config.Roue do somme += lot.chance vus[i] = 0 end
	for n = 1, 100000 do vus[Commerce.tirer(n)] += 1 end
	local juste = somme == 100000
	for i, lot in Config.Roue do juste = juste and vus[i] == lot.chance end
	verifier("roue : chances exactes, Infini 1 sur 100 000", juste and vus[1] == 1 and Config.Roue[1].id == "Infini")
	local function roues() local n = 0 for _, x in recues do if x[1] == "Bruno" and x[2] == "Roue" then n += 1 end end return n end
	versLobby:Fire(b, "Tour")
	verifier("roue : premier tour offert", roues() == 1 and b:GetAttribute("Tour") > 0)
	versLobby:Fire(b, "Tour")
	verifier("roue : pas deux tours d'un coup", roues() == 1)
	attendre(function() return false end, 6)
	Donnees.modifier(b, function(d) d.Pieces, d.Tours = 149, 0 end)
	versLobby:Fire(b, "Tour")
	verifier("roue : 149 pièces ne suffisent pas", roues() == 1 and b:GetAttribute("Pieces") == 149)
	Donnees.modifier(b, function(d) d.Pieces = 150 end)
	versLobby:Fire(b, "Tour")
	verifier("roue : 150 pièces paient un tour", roues() == 2)
	local E = Config.Rayons[#Config.Rayons].articles
	Donnees.modifier(b, function(d) d.Pieces = 9000 end)
	Action.OnServerEvent:Fire(b, "Infini")
	Action.OnServerEvent:Fire(b, "Solaris")
	verifier("exclusives : jamais contre des pièces", b:GetAttribute("Pieces") == 9000 and not string.find(b:GetAttribute("Possede"), "Infini") and not string.find(b:GetAttribute("Possede"), "Solaris") and #vitrines == 0)
	E[2].pass = 777
	local fin = Config.FinExclusifs
	Config.FinExclusifs = 0
	Action.OnServerEvent:Fire(b, "Solaris")
	verifier("exclusives : vente fermée après la date", #vitrines == 0)
	Config.FinExclusifs = math.huge
	Action.OnServerEvent:Fire(b, "Solaris")
	verifier("exclusives : achat Roblox proposé", #vitrines == 1 and vitrines[1][2] == 777)
	Config.FinExclusifs = fin
	local paye = jeu:GetService("MarketplaceService").PromptGamePassPurchaseFinished
	paye:Fire(b, 777, false)
	verifier("exclusives : achat annulé, rien n'est donné", not string.find(b:GetAttribute("Possede"), "Solaris"))
	paye:Fire(b, 777, true)
	verifier("exclusives : achetée et portée", string.find(b:GetAttribute("Possede"), "Solaris") ~= nil and b:GetAttribute("Arme") == "Solaris")
	versLobby:Fire(b, "Pause")
	verifier("pause", b:GetAttribute("Pause") == true)
	if ws:GetAttribute("Traversee") > 0 and ws:GetAttribute("Phase") ~= "Resultats" then
		versLobby:Fire(b, "Rejoindre")
		verifier("le portail fait entrer du côté des attrapeurs", attendre(function() return b:GetAttribute("Role") == "Chasseur" and not b:GetAttribute("Pause") end, 3))
	else print("  (manche finie avant l'entrée de Bruno)") end
	-- Pièces et fragment sur la piste (semés à la manche suivante, ramassés en courant)
	-- Alice chasse : elle attrape un robot
	attendre(function() return horloge() > (a:GetAttribute("Etourdi") or 0) + 0.3 end, 5)
	local avant, prises = a:GetAttribute("Pieces"), false
	prises = attendre(function()
		for _, m in ws:GetChildren() do
			local r = m:FindFirstChild("HumanoidRootPart")
			if r and m:FindFirstChildOfClass("Humanoid") and not m:FindFirstChild("Tenue") and math.abs(r.CFrame.Position.Z) < 110 then
				ra.CFrame = r.CFrame
				break
			end
		end
		return a:GetAttribute("Pieces") >= avant + 15
	end, 100)
	verifier("chasseur : capture payée", prises)
	-- Attrapeur armé : il touche à 6 pas
	attendre(function() return horloge() > math.max(a:GetAttribute("Recharge") or 0, a:GetAttribute("Etourdi") or 0) end, 20)
	local loin = false
	if ws:GetAttribute("Phase") == "Course" then
		local av = a:GetAttribute("Pieces")
		for _, m in ws:GetChildren() do
			local r = m:FindFirstChild("HumanoidRootPart")
			if r and m:FindFirstChildOfClass("Humanoid") and not m:FindFirstChild("Tenue") and math.abs(r.CFrame.Position.Z) < 110 then
				ra.CFrame = r.CFrame * CFrame.new(5.5, 0, 0)
				Pouvoir.OnServerEvent:Fire(a)
				loin = true
				if a:GetAttribute("Pieces") < av + 15 then
					print("  cible " .. m.Name .. " z " .. r.CFrame.Position.Z .. " bulle " .. tostring(m:FindFirstChild("Bulle") ~= nil) .. " phase " .. ws:GetAttribute("Phase") .. " alice " .. tostring(a:GetAttribute("Role")) .. " recharge " .. (a:GetAttribute("Recharge") or 0) - horloge() .. " étourdie " .. (a:GetAttribute("Etourdi") or 0) - horloge())
				end
				local fin = a:GetAttribute("Recharge")
				Pouvoir.OnServerEvent:Fire(a)
				verifier("recharge respectée", a:GetAttribute("Recharge") == fin and fin > horloge())
				verifier("attrapeur : touche à l'épée de loin (ou parée par une bulle)", a:GetAttribute("Pieces") >= av + 15 or (a:GetAttribute("Etourdi") or 0) > horloge())
				break
			end
		end
	end
	if not loin then print("  (coup de l'attrapeur : personne à portée cette fois)") end
	local couronne = Config.Rayons[4].articles[6]
	a:SetAttribute("Chapeau", couronne.id)
	verifier("bonus lu sur le chapeau", Config.porte(a, "Chapeau") == couronne and Config.porte(a, "Ailes") == nil)
	a:SetAttribute("Chapeau", "")
	-- Classements : score envoyé, trié, affiché avec le nom
	local Cl = cacheModules[jeu:GetService("ServerScriptService").Server.Classement:GetFullName()]
	Donnees.modifier(a, function(d) d.Temps, d.Victoires, d.Prises = 5400, 12, 40 end)
	Cl.envoyer(a)
	Cl.lire()
	local ta = ws.Hub.TableauTemps.Ecran
	verifier("classement : trié, nommé, en heures", ta.Ligne1.Nom.Text == "Joueur501" and ta.Ligne1.Valeur.Text == "2 h 01" and ta.Ligne2.Nom.Text == "Alice" and ta.Ligne2.Valeur.Text == "1 h 30" and ta.Ligne3.Valeur.Text == "1 min" and ta.Ligne4.Nom.Text == "—")
	verifier("classement : manches gagnées et attrapeurs", ws.Hub.TableauVictoires.Ecran.Ligne3.Valeur.Text == "12" and ws.Hub.TableauPrises.Ecran.Ligne3.Valeur.Text == "40")
	vraiTask.wait(0.1) -- le temps que l'interface reçoive les nouveaux scores
	verifier("classement : ma ligne", a:GetAttribute("Temps") >= 5400 and ta.Toi.Valeur.Text == Textes.duree(a:GetAttribute("Temps")) and ta.Tete.Titre.Text == "TEMPS DE JEU")
	verifier("la manche se termine", attendre(function() return ws:GetAttribute("Phase") == "Resultats" end, 200))
	Players.PlayerRemoving:Fire(b)
	table.remove(joueurs, 2)
	-- Manches 3 à 6 : le jeu tourne tout seul, et Alice finit par commencer en chasseur
	local debutChasseur, coureursGagnent = false, 0
	bravoure, Config.PoidsJoueur, Config.PremierChoix = true, 1000, 1
	local essayes, reussis = 0, 0
	-- Alice attrape aux tours 1 et 4 : « simulation bis » essaie les deux autres objets
	Config.Butin.pieces, Config.Butin.chance = 16, 1
	local ramasse, vusButin = 0, 0
	vraiTask.spawn(function()
		if not attendre(function() return ws:GetAttribute("Phase") == "Course" and a:GetAttribute("Role") == "Coureur" and not a:GetAttribute("Arrive") and #ws.Butin:GetChildren() >= 17 end, 300) then return end
		vusButin = #ws.Butin:GetChildren()
		local n, f = recu("Butin"), a:GetAttribute("Fragments")
		for _, m in ws.Butin:GetChildren() do
			local c = m:GetAttribute("Centre")
			if m.Name == "Fragment" and c then
				attendre(function() ra.CFrame = CFrame.new(c.X, 9, c.Z) return a:GetAttribute("Fragments") > f end, 2)
			end
		end
		ramasse = recu("Butin") - n
		if a:GetAttribute("Fragments") <= f then ramasse = -1 end
	end)
	local objets = if process.args[1] == "bis" then { "Piege", "Teleporteur", "Turbo", "Fantome", "Drone" } else { "Teleporteur", "Bulle", "Aimant", "Turbo", "Drone" }
	for tour = 1, 5 do
		local id = objets[tour]
		attendre(function() return ws:GetAttribute("Phase") == "Attente" end, 60)
		Donnees.modifier(a, function(d) d.Objet, d.Stock[id] = id, 5 end)
		vraiTask.spawn(function() -- l'objet du tour, dès qu'elle court
			if not attendre(function() return ws:GetAttribute("Phase") == "Course" and a:GetAttribute("ObjetEnJeu") == id and a:GetAttribute("Role") == "Coureur" and not a:GetAttribute("Arrive") and (id ~= "Drone" or ws:GetAttribute("Chasseurs") >= 2) end, 150) then return end
			local n = ws:GetAttribute("Chasseurs")
			local sens = if ws:GetAttribute("Traversee") % 2 == 1 then 1 else -1
			local butin = ws.Butin
			ra.CFrame = CFrame.new(38, 30, -100 * sens)
			if id == "Aimant" then Config.Butin.pieces = 16 end
			if id == "Drone" then
				attendre(function()
					for _, m in ws:GetChildren() do if m:FindFirstChild("Tenue") and m ~= a.Character then ra.CFrame = m.HumanoidRootPart.CFrame * CFrame.new(9, 20, 0) n = ws:GetAttribute("Chasseurs") Pouvoir.OnServerEvent:Fire(a, "Objet") if recu("Sauvetage") > 0 then return true end end end
					return ws:GetAttribute("Phase") ~= "Course"
				end, 15)
			else
				Pouvoir.OnServerEvent:Fire(a, "Objet")
			end
			essayes += 1
			local bon = if id == "Bulle" then a.Character:FindFirstChild("Bulle") ~= nil elseif id == "Piege" then ws:FindFirstChild("Piege") ~= nil elseif id == "Fantome" then a.Character.Head.Transparency > 0.8 elseif id == "Teleporteur" then ra.CFrame.Position.Z * sens > -75 and a:GetAttribute("StockTeleporteur") == 4 elseif id == "Aimant" then a:GetAttribute("StockAimant") == 4 elseif id == "Turbo" then (a:GetAttribute("Turbo") or 0) > horloge() else recu("Sauvetage") > 0
			print("  objet " .. id .. " : " .. tostring(bon))
			if bon then reussis += 1 end
		end)
		if not attendre(function() return ws:GetAttribute("Phase") == "Depart" end, 80) then break end
		if cartes[#cartes] == ws:GetAttribute("Lieu") then verifier("jamais deux fois la même carte de suite", false) end
		table.insert(cartes, ws:GetAttribute("Lieu"))
		vraiTask.wait(0.3 / VITESSE)
		debutChasseur = debutChasseur or a:GetAttribute("Role") == "Chasseur"
		local suite, vu = {}, 0
		if not attendre(function()
			local n = ws:GetAttribute("Traversee")
			if n > vu and ws:GetAttribute("Phase") == "Course" then
				vu = n
				table.insert(suite, ws:GetAttribute("Coureurs"))
			end
			return ws:GetAttribute("Phase") == "Resultats"
		end, 320) then break end
		print("  coureurs au départ de chaque traversée : " .. table.concat(suite, " > ") .. ", Alice " .. a:GetAttribute("Role"))
		print("  survivants : " .. ws:GetAttribute("Coureurs"))
		coureursGagnent += if ws:GetAttribute("Coureurs") > 0 then 1 else 0
	end
	print("  Alice a commencé en chasseur : " .. tostring(debutChasseur) .. " ; coureurs gagnants " .. coureursGagnent .. "/5")
	print("  Alice choisie " .. choisie .. " fois, héroïne " .. heroique .. " fois")
	verifier("héros : seule à courir, prime payée", heroique >= 1 and faux == 0)
	verifier("objets utilisés en course (" .. reussis .. "/" .. essayes .. ")", essayes >= 1 and reussis == essayes)
	verifier("butin : 16 pièces et un fragment semés, fragment ramassé (" .. vusButin .. ", " .. ramasse .. ")", (vusButin == 17 or vusButin == 49) and ramasse >= 1)
	verifier("un effet à chaque capture", impacts > 6)
	verifier("les cartes changent (" .. table.concat(cartes, ", ") .. ")", #cartes >= 5)
	verifier("les manches s'enchaînent", ws:GetAttribute("Phase") == "Resultats")
	-- Le cri de l'attrapeur
	local cris = 0
	for _, x in recues do if x[2] == "Cri" then cris += 1 end end
	print("  cris d'attrapeurs : " .. cris)
	verifier("contours d'équipe retirés hors course", attendre(function() for _, m in ws:GetChildren() do if m:FindFirstChild("Equipe") then return false end end return true end, 3))
	-- Surprises et missions
	do
		local vues = {}
		for _, x in recues do if x[2] == "Chute" then vues[x[3].sens] = true end end
		verifier("chutes : attrapé sur le dos", vues[1] == true)
		verifier("façon de courir rendue au lobby", a.Character:GetAttribute("Allure") ~= "Heros")
	end
	verifier("surprises : jamais à la première traversée, variées (" .. vuesSurprises .. "), géant " .. geants, surprisesTot == 0 and vuesSurprises >= 3 and (geants >= 1) == (dejaS.Geant == true))
	verifier("six bandes d'élan", elansVus == Config.Elans.nombre)
	do
		local Lob = jeu:GetService("ReplicatedStorage").Lobby
		local liste = string.split(a:GetAttribute("Missions"), ",")
		for i = 1, 3 do
			local id = string.split(liste[i], ":")[1]
			local but, prix for _, m in Config.Missions do if m.id == id then but, prix = m.but, m.prix end end
			Donnees.mission(a, id, but - 1 - tonumber(string.split(liste[i], ":")[2]))
			local avant = a:GetAttribute("Pieces")
			Lob.OnServerEvent:Fire(a, "Mission", i)
			verifier("mission " .. id .. " : pas de prime avant la fin", a:GetAttribute("Pieces") == avant)
			Donnees.mission(a, id)
			local f = a:GetAttribute("Fragments")
			Lob.OnServerEvent:Fire(a, "Mission", i)
			Lob.OnServerEvent:Fire(a, "Mission", i)
			verifier("mission " .. id .. " : payée une seule fois", a:GetAttribute("Pieces") == avant + prix and a:GetAttribute("Fragments") == f + (if i == 3 then Config.PrimeMissions else 0))
		end
		Lob.OnServerEvent:Fire(a, "Mission", "9")
		verifier("missions : cochées à l'écran", attendre(function() return gui.Missions.Mission1.Prix.Text == "✓" and gui.Missions.Mission3.Prix.Text == "✓" end, 3))
	end
	-- Minuit chez le joueur
	verifier("compte à rebours", attendre(function() return gui.Etape.Text == "NOUVEL AN DANS 5:17:53" end, 90))
	dateFictive = { year = 2026, month = 12, day = 31, hour = 23, min = 59, sec = 57 }
	verifier("trois… avant minuit", attendre(function() return gui.Chiffre.Text == "3" and gui.Chiffre.TextTransparency < 1 end, 2))
	dateFictive = { year = 2027, month = 1, day = 1, hour = 0, min = 0, sec = 0 }
	verifier("BONNE ANNÉE à minuit", attendre(function() return gui.Grand.Text == "BONNE ANNÉE 2027 !" end, 1))
	verifier("bouquet final", attendre(function() local n = 0 for _, p in ws:GetChildren() do if p.Name == "Fusee" then n += 1 end end return n >= 5 end, 6))
	Players.PlayerRemoving:Fire(a)
	table.remove(joueurs, 1)
	verifier("progression sauvegardée", stockage.j_1 and stockage.j_1.Possede == "Nocturne,Lune,DanseFloss,Couronne2027,Comete" and stockage.j_1.Stock.Turbo ~= nil and stockage.j_1.Victoires >= 1)
	verifier("aucun robot perdu hors du terrain (" .. sorties .. ")", sorties == 0)
	verifier("aucune alerte", #alertes == 0)
	verifier("aucune erreur de script", #erreurs == 0)
end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
if not fini then print("TEST INTERROMPU " .. tostring(erreurTest)) echecs += 1 end
print(if echecs == 0 then "TOUT EST BON" else echecs .. " ÉCHEC(S)")
process.exit(if echecs == 0 then 0 else 1)
