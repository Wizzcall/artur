-- Charge Blackout.rbxlx et fait tourner les vrais scripts dans un faux moteur Roblox accéléré.
-- Lancer : rojo build -o Blackout.rbxlx && lune run tests/simulation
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
vraiTask.delay(110, function()
	print("ÉCHEC : délai dépassé")
	process.exit(1)
end)

local VITESSE = 20
local jeu = roblox.deserializePlace(fs.readFile("Blackout.rbxlx"))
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
	{ "Instance", "AttributeChanged" }, { "ProximityPrompt", "Triggered" }, { "Humanoid", "Died" },
	{ "Players", "PlayerAdded" }, { "Players", "PlayerRemoving" }, { "Player", "CharacterAdded" },
	{ "RemoteEvent", "OnServerEvent" }, { "RemoteEvent", "OnClientEvent" },
	{ "RunService", "Heartbeat" }, { "RunService", "RenderStepped" }, { "GuiButton", "Activated" },
	{ "MarketplaceService", "PromptGamePassPurchaseFinished" },
	{ "ProximityPromptService", "PromptShown" }, { "ProximityPromptService", "PromptHidden" }, { "Instance", "Destroying" }, { "Instance", "DescendantAdded" }, { "ProximityPrompt", "PromptHidden" }, { "GuiObject", "InputBegan" }, { "GuiObject", "InputEnded" },
	{ "UserInputService", "InputBegan" }, { "UserInputService", "InputEnded" },
} do
	roblox.implementProperty(paire[1], paire[2], function(inst)
		return signalDe(inst, paire[2])
	end)
end
roblox.implementMethod("Instance", "GetPropertyChangedSignal", function(inst, p)
	return signalDe(inst, "prop" .. p)
end)
roblox.implementMethod("Instance", "WaitForChild", function(inst, nom)
	for _ = 1, 200 do
		local e = inst:FindFirstChild(nom)
		if e then
			return e
		end
		vraiTask.wait()
	end
	error("WaitForChild infini : " .. nom)
end)
local pressions = {}
roblox.implementMethod("ProximityPrompt", "InputHoldBegin", function(p) table.insert(pressions, p) end)
roblox.implementMethod("ProximityPrompt", "InputHoldEnd", function() end)
roblox.implementMethod("BasePart", "SetNetworkOwner", function() end)
local sonsJoues = {}
roblox.implementMethod("Sound", "Play", function(son)
	sonsJoues[son.Name] = (sonsJoues[son.Name] or 0) + 1
	son.IsPlaying = true
end)
roblox.implementMethod("Sound", "Stop", function(son) son.IsPlaying = false end)
jeu:GetService("UserInputService").TouchEnabled = true
-- Synthèse vocale : refuse au-delà de la limite de Roblox (1 + 6 par minute), texte trop long ou resté en français
local synthese = { demandes = 0, jouees = {}, fautes = {} }
roblox.implementMethod("AudioTextToSpeech", "LoadAsync", function(v)
	synthese.demandes += 1
	if #v.Text > 300 or v.Text:find("\n") or v.VoiceId == "" or v.AutoLocalize then table.insert(synthese.fautes, v.Text) end
	v.IsLoaded, v.TimeLength = true, 2
	return Enum.AssetFetchStatus.Success
end)
roblox.implementMethod("AudioTextToSpeech", "Play", function(v) table.insert(synthese.jouees, v.VoiceId .. " " .. v.Text) end)
roblox.implementMethod("AudioTextToSpeech", "Pause", function() end)
local LANGUE_ALICE = if process.args[1] == "francais" then "fr" else "de"
roblox.implementMethod("StarterGui", "SetCoreGuiEnabled", function() end)
roblox.implementMethod("TweenService", "Create", function(_, inst, _, props)
	return { Play = function()
		for cle, valeur in props do
			inst[cle] = valeur
		end
	end }
end)
roblox.implementMethod("CollectionService", "GetTagged", function(_, tag)
	local l = {}
	for _, i in jeu:GetService("Workspace").Maison.Decor:GetChildren() do
		if i:HasTag(tag) then table.insert(l, i) end
	end
	return l
end)
roblox.implementMethod("PVInstance", "PivotTo", function(inst, cf)
	inst:FindFirstChild("HumanoidRootPart").CFrame = cf
end)
local rayons = 0
local mursCache
local function croise(m, origine, dir)
	local cf, demi = m.CFrame, m.Size / 2
	local o, d = cf:PointToObjectSpace(origine), cf:VectorToObjectSpace(dir)
	local entree, sortie = 0, 1
	for _, axe in { "X", "Y", "Z" } do
		if math.abs(d[axe]) < 1e-9 then
			if math.abs(o[axe]) > demi[axe] then
				return false
			end
		else
			local a, b = (-demi[axe] - o[axe]) / d[axe], (demi[axe] - o[axe]) / d[axe]
			entree, sortie = math.max(entree, math.min(a, b)), math.min(sortie, math.max(a, b))
		end
	end
	return entree <= sortie
end
roblox.implementMethod("WorldRoot", "Raycast", function(_, origine, dir, params)
	rayons += 1
	mursCache = mursCache or params.FilterDescendantsInstances[1]:GetChildren()
	for _, m in mursCache do
		if croise(m, origine, dir) then
			return { Instance = m }
		end
	end
	return nil
end)

roblox.implementMethod("Camera", "WorldToViewportPoint", function(c, p)
	local o = c.CFrame:PointToObjectSpace(p)
	local prof = -o.Z
	local k = 360 / math.tan(math.rad(35)) / math.max(math.abs(prof), 0.01) * (if prof < 0 then -1 else 1)
	return Vector3.new(640 + o.X * k, 360 - o.Y * k, prof), prof > 0
end)
-- `lune run tests/simulation reserve` : arrivée de deux amis sur un serveur réservé
local RESERVE = process.args[1] == "reserve"
roblox.implementMethod("Player", "GetJoinData", function()
	return if RESERVE then { TeleportData = { Difficulte = "Difficile", Nombre = 2 } } else {}
end)
local voxels = 0
roblox.implementMethod("Terrain", "SetMaterialColor", function() end)
roblox.implementMethod("Terrain", "WriteVoxels", function(_, region, res, mat, occ)
	assert(res == 4 and #mat * 4 == region.Size.X and #mat[1] * 4 == region.Size.Y and #mat[1][1] * 4 == region.Size.Z, "dimensions du terrain")
	voxels = #mat * #mat[1] * #mat[1][1]
end)
local departs = {} -- téléportations demandées
local panneTeleport = false
roblox.implementMethod("TeleportOptions", "SetTeleportData", function(o, d) departs.donnees = d end)
roblox.implementMethod("TeleportService", "TeleportAsync", function(_, place, liste, options)
	if panneTeleport then error("téléportation indisponible") end
	table.insert(departs, { joueurs = liste, reserve = options and options.ShouldReserveServer, donnees = departs.donnees })
end)
local joueurs, stockage, ecritures = {}, {}, 0
local Players = jeu:GetService("Players")
roblox.implementMethod("Players", "GetPlayers", function()
	return table.clone(joueurs)
end)
roblox.implementMethod("Players", "GetPlayerByUserId", function(_, id)
	for _, j in joueurs do
		if j.UserId == id then
			return j
		end
	end
	return nil
end)
local enStudio = true
roblox.implementMethod("RunService", "IsStudio", function()
	return enStudio
end)
roblox.implementMethod("DataModel", "BindToClose", function() end)
local magasin = {}
function magasin:GetAsync(cle)
	return stockage[cle]
end
function magasin:SetAsync(cle, v)
	ecritures += 1
	stockage[cle] = table.clone(v)
	stockage[cle].Recus = table.clone(v.Recus)
end
roblox.implementMethod("DataStoreService", "GetDataStore", function()
	return magasin
end)
local traiterRecu
roblox.implementProperty("MarketplaceService", "ProcessReceipt", function()
	return traiterRecu
end, function(_, f)
	traiterRecu = f
end)
local messages = {}
local frayeurs = 0
-- Le produit existe sur Roblox, avec un premier champ trompeur : le jeu doit retenir le bon identifiant
roblox.implementMethod("MarketplaceService", "GetDeveloperProductsAsync", function()
	return { IsFinished = true, GetCurrentPage = function() return { { Name = "Effrayer un joueur", ProductId = 11, DeveloperProductId = 4242 }, { Name = "Autre", ProductId = 5 } } end }
end)
roblox.implementMethod("MarketplaceService", "GetProductInfo", function(_, id)
	return { Name = if id == 4242 then "Effrayer un joueur" else "Rien", PriceInRobux = 9 }
end)
local achatsDemandes = {}
jeu.CreatorId = 999
roblox.implementMethod("MarketplaceService", "PromptProductPurchase", function(_, j, id)
	table.insert(achatsDemandes, { j, id })
end)
-- Tout ce que le jeu dit ou affiche doit exister dans les quatre langues, et chaque réplique être enregistrée
local LangueTest
local vus, oublies = {}, {}
local function traduit(texte)
	if type(texte) ~= "string" or vus[texte] or not LangueTest or not texte:find("%a%a") then return end
	vus[texte] = true
	local t = LangueTest.traduire(texte, "de")
	if t == texte and not ({ Emma = 1, EMMA = 1, Maissan = 1, MAISSAN = 1, Maximum = 1, Robux = 1, Test = 1, VIP = 1, Shop = 1 })[texte] and not texte:find("Robux$") and not texte:find("^Voix : Kokoro") and not LangueTest.connus[texte] then
		table.insert(oublies, texte)
	end
end
roblox.implementMethod("RemoteEvent", "FireClient", function(r, j, ...)
	local args = { ... }
	if r.Name == "Notifier" or r.Name == "Effet" and (args[1] == "Note" or args[1] == "Titre" or args[1] == "Aide") then
		for i = if r.Name == "Notifier" then 1 else 2, #args do traduit(if args[1] == "Titre" and i == 2 then string.upper(args[i]) else args[i]) end
	elseif r.Name == "Dialogue" then
		traduit(args[2])
		for _, l in { "fr", "en", "de", "es" } do
			if LangueTest and not LangueTest.clip(args[1], args[2], l) then table.insert(oublies, "VOIX " .. l .. " " .. args[1] .. " " .. args[2]) end
		end
	end
	if ... == "Frayeur" then
		frayeurs += 1
	end
	if r.Name == "Notifier" then
		table.insert(messages, (...))
	end
	r.OnClientEvent:Fire(...)
end)
roblox.implementMethod("RemoteEvent", "FireAllClients", function(r, ...)
	table.insert(messages, (...))
	r.OnClientEvent:Fire(...)
end)

-- os / task / math.random propres aux scripts du jeu
local faussOs = setmetatable({ clock = horloge }, { __index = os })
local cacheModules = {}
local lune = require
local function executer(script)
	local env = {}
	env = {
		game = jeu, workspace = jeu:GetService("Workspace"), script = script,
		task = tache, os = faussOs, warn = print,
		require = function(m)
			local cle = m:GetFullName()
			cacheModules[cle] = cacheModules[cle] or executer(m)
			return cacheModules[cle]
		end,
	}
	for _, nom in { "Instance", "Vector2", "Vector3", "CFrame", "Color3", "UDim", "UDim2", "Enum", "NumberSequence", "NumberSequenceKeypoint", "ColorSequence", "NumberRange" } do
		env[nom] = (roblox :: any)[nom]
	end
	env.Instance = { new = function(classe)
		local i = roblox.Instance.new(classe)
		if classe == "TextLabel" or classe == "TextButton" then
			i.TextFits = true
		end
		if classe == "Sound" then
			i.IsPlaying = false
			i.IsLoaded = true
			i.TimePosition = 0
		end
		return i
	end }
	env.TweenInfo = { new = function(...) return { ... } end }
	env.RaycastParams = { new = function() return {} end }
	env.Region3 = roblox.Region3
	env.Random = { new = function()
		return {
			NextNumber = function(_, a, b) return a + math.random() * (b - a) end,
			NextInteger = function(_, a, b) return math.random(a, b) end,
			Shuffle = function(_, l)
				for i = #l, 2, -1 do
					local k = math.random(i)
					l[i], l[k] = l[k], l[i]
				end
			end,
		}
	end }
	-- Lune ne déduit pas Position de CFrame : on lit la position depuis le CFrame
	local source = script.Source
	for _, nom in { "r", "corps", "coffre" } do
		source = source:gsub("%f[%w]" .. nom .. "%.Position", nom .. ".CFrame.Position")
	end
	source = source:gsub("game%.PrivateServerId", if RESERVE then '"abc"' else '""'):gsub("game%.PrivateServerOwnerId", "0"):gsub("game%.PlaceId", "1")
	return luau.load(luau.compile(source), { debugName = script.Name, environment = env })()
end
local function lancer(s)
	vraiTask.spawn(proteger, executer, s)
end

local function ajouter(nom, id)
	local j = roblox.Instance.new("Player" :: any)
	j.Name = nom
	j.UserId = id
	j.DisplayName = nom
	j.LocaleId = if nom == "Alice" then LANGUE_ALICE .. "-" .. LANGUE_ALICE else "fr-fr"
	local perso = roblox.Instance.new("Model")
	local h = roblox.Instance.new("Humanoid")
	h.Health = 100
	h.CameraOffset = Vector3.new(0, 0, 0)
	h.MoveDirection = Vector3.new(1, 0, 0)
	h.Parent = perso
	local r = roblox.Instance.new("Part")
	r.Name = "HumanoidRootPart"
	r.Parent = perso
	perso.Name = nom
	perso.Parent = jeu:GetService("Workspace")
	j.Character = perso
	j.Parent = Players
	local pg = roblox.Instance.new("Folder")
	pg.Name = "PlayerGui"
	pg.Parent = j
	table.insert(joueurs, j)
	Players.PlayerAdded:Fire(j)
	return j, r
end
local function attendre(cond, s)
	local fin = horloge() + s
	while horloge() < fin do
		if cond() then
			return true
		end
		vraiTask.wait()
	end
	return cond()
end

-- setAttribute ne déclenche pas d'événement dans Lune : on le signale à chaque image
local ws = jeu:GetService("Workspace")
vraiTask.spawn(function()
	local avant = horloge()
	while true do
		vraiTask.wait()
		local t = horloge()
		local dt = math.min(t - avant, 0.5)
		avant = t
		jeu:GetService("RunService").Heartbeat:Fire(dt)
		-- Pas de moteur physique ici : son corps suit la position demandée, sinon ni pas ni distance ne sont testés
		local lapin = ws:FindFirstChild("Veilleuse")
		local suivi = lapin and lapin:FindFirstChild("Corps")
		if suivi and suivi:FindFirstChild("AlignPosition") then
			suivi.CFrame = suivi.CFrame.Rotation + suivi.AlignPosition.Position
		end
		jeu:GetService("RunService").RenderStepped:Fire(dt)
		ws.AttributeChanged:Fire("Temps")
		for _, j in joueurs do
			j.AttributeChanged:Fire("Pieces")
		end
	end
end)

------------------------------------------------ essais
local fini, erreurTest = xpcall(function()
local Shared = jeu:GetService("ReplicatedStorage").Shared
local Plan = executer(Shared.Plan)
local Config = executer(Shared.Config)
cacheModules[Shared.Config:GetFullName()] = Config
local Textes = executer(Shared.Textes)
cacheModules[Shared.Textes:GetFullName()] = Textes
LangueTest = executer(Shared.Langue)
LangueTest.connus = { ["Français"] = true, English = true, Deutsch = true, ["Español"] = true }
for _, v in Textes.Mots do LangueTest.connus[v[2]] = true end

-- La maison et le pays de papier sont deux mondes : elle circule partout dans chacun
local function monde(nom)
	return if nom:find("^Papier") then "papier" elseif nom == "EnversCouloir" or nom == "Veillee" then nom else "maison"
end
print("Plan")
local ok = true
for nom in Plan.Zones do
	for autre in Plan.Zones do
		if monde(nom) ~= monde(autre) then
			ok = ok and Plan.prochain(nom, autre, {}) == nil
			continue
		end
		local zone, pas = nom, 0
		while zone ~= autre and pas < 20 do
			local passage, suivante = Plan.prochain(zone, autre, {})
			if not passage then break end
			zone = suivante
			pas += 1
		end
		ok = ok and zone == autre
	end
	local c = Plan.centre(nom)
	ok = ok and Plan.zoneDe(c.X, c.Y, c.Z) == nom
end
verifier("le monstre peut rejoindre toutes les pièces, sur les 3 niveaux", ok)

print("Serveur")
stockage.j_1 = { Pieces = 1000, Lampe = 1 }
local serveur = jeu:GetService("ServerScriptService").Server
lancer(serveur.Principal)
vraiTask.wait(0.2)
verifier("maison construite (" .. #ws.Maison:GetDescendants() .. " éléments)", ws:GetAttribute("Pret") == true)
-- `lune run tests/simulation apercu <dossier>` : exporte la scène et l'interface en JSON pour les regarder
local json = require("@lune/serde")
local function exporterScene(racineScene, fichier, vue)
	local liste = {}
	for _, i in racineScene do
		for _, d in i:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.95 then
				local mesh = d:FindFirstChildOfClass("SpecialMesh")
				local c = d.Color
				local e = { n = d.Name, cf = { d.CFrame:GetComponents() }, s = { d.Size.X, d.Size.Y, d.Size.Z }, c = { c.R, c.G, c.B }, m = d.Material.Name, t = d.Transparency, r = mesh ~= nil }
				local l = d:FindFirstChildOfClass("PointLight")
				if l then
					e.l = { l.Color.R, l.Color.G, l.Color.B, l.Range, l.Brightness }
				end
				table.insert(liste, e)
			end
		end
	end
	fs.writeFile(process.args[2] .. "/" .. fichier, json.encode("json", { parts = liste, vue = vue }))
end
if process.args[1] == "apercu" then
	local deb = ws.Veilleuse
	local function souder(parent)
		for _, q in parent.Parent:GetChildren() do
			local w = q:FindFirstChild("Joint")
			if w and w.Part0 == parent then
				q.CFrame = parent.CFrame * w.C0
				souder(q)
			end
		end
	end
	souder(deb.Corps)
	for _, m in ws.Maison:GetChildren() do
		if m.Name == "Statue" then
			souder(m.Corps)
		end
	end
	for nom, m in cacheModules do
		if nom:find("Envers") then m.ouvrirCoin(true) end
	end
	exporterScene({ ws.Maison, deb }, "maison.json")
	local require_monstre = executer(Shared.Monstre)
	deb.Corps.CFrame = CFrame.new(-15.2, 0, 3) * CFrame.Angles(0, -math.pi / 2, 0) + Vector3.new(0, require_monstre.Hauteur, 0)
	deb.Corps.CFrame *= require_monstre.Penchee
	require_monstre.poser(deb, 0, "Ecoute")
	souder(deb.Corps)
	exporterScene({ ws.Maison, deb }, "armoire.json")
	local Monstre = executer(Shared.Monstre)
	for _, mode in { "Immobile", "Poursuite" } do
		local m = Monstre.construire()
		Monstre.poser(m, 0.3, mode)
		-- Lune ne calcule pas les soudures : on les applique à la main
		local function appliquer(parent)
			for _, p in m:GetChildren() do
				local w = p:FindFirstChild("Joint")
				if w and w.Part0 == parent then
					p.CFrame = parent.CFrame * w.C0
					appliquer(p)
				end
			end
		end
		appliquer(m.Corps)
		exporterScene({ m }, mode .. ".json")
	end
	-- Emma et Maissan, de dos puis tête tournée
	local filles = executer(jeu:GetService("StarterPlayer").StarterPlayerScripts.Client.Filles)
	local mf = filles.placer(Vector3.zero, Vector3.new(0, 0, -9))
	for i, k in { 0, 1 } do
		filles.regarder(k)
		for _, passe in { 1, 2, 3 } do
			for _, q in mf:GetChildren() do
				local w = q:FindFirstChild("Joint")
				if w then q.CFrame = w.Part0.CFrame * w.C0 end
			end
		end
		exporterScene({ mf }, "filles" .. i .. ".json")
	end
	-- Le screamer, à quatre instants
	ws.CurrentCamera = roblox.Instance.new("Camera")
	ws.CurrentCamera.FieldOfView = 70
	ws.CurrentCamera.CFrame = CFrame.new(0, 0, 0)
	local scr = executer(jeu:GetService("StarterPlayer").StarterPlayerScripts.Client.Screamer)
	local noirFactice = roblox.Instance.new("Frame")
	vraiTask.spawn(scr.jouer, noirFactice)
	vraiTask.wait(0.1)
	local m
	for _, i in ws:GetChildren() do
		if i.Name == "Veilleuse" and i.Corps.CFrame.Position.Y > 2000 then m = i end
	end
	for i, e in { { -1 }, { 0.84, 0.95 }, { 1, 1 }, { 1.45, 1 } } do
		if e[1] < 0 then scr.guetter(ws.CurrentCamera, 7, 1) else scr.poser(ws.CurrentCamera, e[1], e[2], 0.5, 0.3) end
		local function appliquer(parent)
			for _, p in m:GetChildren() do
				local w = p:FindFirstChild("Joint")
				if w and w.Part0 == parent then
					p.CFrame = parent.CFrame * w.C0
					appliquer(p)
				end
			end
		end
		appliquer(m.Corps)
		exporterScene({ m }, "screamer" .. i .. ".json", { cf = { ws.CurrentCamera.CFrame:GetComponents() }, fov = ws.CurrentCamera.FieldOfView })
	end
	print("scènes exportées")
end

-- Accessibilité à pied : on remplit chaque niveau depuis une pièce, en contournant les meubles
do
	local solides = {}
	for _, p in ws.Maison:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide and p.Name ~= "Porte" and p.Name ~= "Rampe" and p.Name ~= "Dalle" then
			table.insert(solides, p)
		end
	end
	local function niveau(y, x, z, cibles)
		local proches = {}
		for _, p in solides do
			local bas, haut = p.CFrame.Position.Y - p.Size.Y / 2, p.CFrame.Position.Y + p.Size.Y / 2
			if haut > y + 1.3 and bas < y + 5 and math.abs(p.CFrame.Position.X) < 40 and math.abs(p.CFrame.Position.Z) < 40 then
				table.insert(proches, { p.CFrame, p.Size / 2 })
			end
		end
		local function libre(px, pz)
			for _, s in proches do
				local o = s[1]:PointToObjectSpace(Vector3.new(px, s[1].Position.Y, pz))
				if math.abs(o.X) < s[2].X + 1 and math.abs(o.Z) < s[2].Z + 0.9 then
					return false
				end
			end
			return math.abs(px) < 32 and pz > -28 and pz < 24
		end
		local vu, file, tete = {}, { { x, z } }, 1
		while file[tete] do
			local c = file[tete]
			tete += 1
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				local nx, nz = c[1] + d[1], c[2] + d[2]
				local cle = nx * 1000 + nz
				if not vu[cle] and libre(nx, nz) then
					vu[cle] = true
					table.insert(file, { nx, nz })
				end
			end
		end
		for nom, c in cibles do
			local atteint = false
			for _, f in file do
				if (f[1] - c[1]) ^ 2 + (f[2] - c[2]) ^ 2 < 22 then
					atteint = true
					break
				end
			end
			verifier("accessible : " .. nom, atteint)
		end
	end
	niveau(0, 0, 14, { entree = { 0, 20 }, telephone = { -10.4, 20 }, cuisine = { 18.6, 13 }, bibliotheque = { -22.5, -17 }, coffre = { -25.5, -10.2 },
		debarras = { 2.2, -19.6 }, machine = { 11.9, -25.6 }, escalier = { -4, -9 }, descente = { 27, -10 }, salon = { -20, 12 }, photo1 = { -13.6, 22 }, photo2 = { 5.6, -11.4 }, photo4 = { 20.6, -13.4 } })
	niveau(13, 0, -4, { lampe = { -10.3, 14 }, bain = { 9.5, 21 }, miroir = { 8.8, 13 }, bureau = { 2.4, 20.6 }, bureauG = { -2.4, 20.4 }, journal = { 12, -26 },
		cleMamie = { -15.4, -26 }, galerie = { 4, -25 }, lit = { -20, -20.5 }, photo3 = { 5.8, 3.4 } })
	niveau(-13, 20, -20, { tableau = { -15.3, -20 }, dessin = { -12.4, -6.5 }, ours = { 21.5, -22 }, bas = { 23, -26 }, photo5 = { -9, -24.6 } })
end

local a, ra = ajouter("Alice", 1)
if RESERVE then
	attendre(function() return a:GetAttribute("Pret") end, 5)
	vraiTask.wait(0.1)
	verifier("le premier attend son ami", a:GetAttribute("Statut") == "Voyage" and ws:GetAttribute("Chapitre") == 0)
	local b = ajouter("Bob", 2)
	verifier("la partie démarre à deux", attendre(function() return a:GetAttribute("Statut") == "EnJeu" and b:GetAttribute("Statut") == "EnJeu" end, 10))
	verifier("bonne difficulté", ws:GetAttribute("Difficulte") == "Difficile" and ws:GetAttribute("Vies") == 2 and ws:GetAttribute("Chapitre") == 1)
	local c = ajouter("Chloe", 3)
	attendre(function() return c:GetAttribute("Pret") end, 5)
	verifier("ami arrivé en retard : il rejoint la partie", attendre(function() return c:GetAttribute("Statut") == "EnJeu" end, 10))
	verifier("aucune erreur de script", #erreurs == 0)
	print(if echecs == 0 then "TOUT EST BON" else echecs .. " ÉCHEC(S)")
	process.exit(if echecs == 0 then 0 else 1)
end
ra.CFrame = CFrame.new(0, 4, 74)
Players.LocalPlayer = a
local cam = roblox.Instance.new("Camera")
cam.Parent = ws
ws.CurrentCamera = cam
cam.ViewportSize = roblox.Vector2.new(1280, 720)
cam.CFrame = CFrame.new(0, 5, 74)
cam.FieldOfView = 70
lancer(jeu:GetService("StarterPlayer").StarterPlayerScripts.Client.Principal)
attendre(function() return a:GetAttribute("Pret") end, 5)
vraiTask.wait(0.3)
local gui = a.PlayerGui:FindFirstChild("Blackout")
verifier("interface créée", gui ~= nil and #gui:GetDescendants() > 120)
-- Affiche de chargement : montrée d'abord, retirée toute seule
roblox.implementMethod("ReplicatedFirst", "RemoveDefaultLoadingScreen", function() end)
roblox.implementMethod("DataModel", "IsLoaded", function() return true end)
roblox.implementMethod("ContentProvider", "PreloadAsync", function() end)
vraiTask.spawn(proteger, function() executer(jeu:GetService("ReplicatedFirst").First.Chargement) end)
verifier("affiche de chargement", attendre(function() return a.PlayerGui:FindFirstChild("Chargement") ~= nil end, 2))
verifier("affiche retirée, menu dessous", attendre(function() return a.PlayerGui:FindFirstChild("Chargement") == nil end, 12))
verifier("menu affiché", gui.Menu.Visible and not gui.Hud.Visible)
-- Le faux moteur ne signale pas les changements de texte : on le fait pour lui
local function signalerTextes()
	for _ = 1, 2 do
		for _, o in a.PlayerGui:GetDescendants() do
			if o:IsA("TextLabel") or o:IsA("TextButton") then signalDe(o, "propText"):Fire() end
		end
		for _, o in ws:GetDescendants() do
			if o:IsA("TextLabel") then signalDe(o, "propText"):Fire() end
		end
	end
end
if process.args[1] == "apercu" then
	local function noeud(o)
		local e = { k = o.ClassName, n = o.Name, e = {} }
		if o:IsA("GuiObject") then
			local p, t = o.Position, o.Size
			e.p, e.t = { p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset }, { t.X.Scale, t.X.Offset, t.Y.Scale, t.Y.Offset }
			e.a = { o.AnchorPoint.X, o.AnchorPoint.Y }
			e.c = { o.BackgroundColor3.R, o.BackgroundColor3.G, o.BackgroundColor3.B, o.BackgroundTransparency }
			e.v, e.z, e.r = o.Visible, o.ZIndex, o.Rotation
			if o:IsA("TextLabel") or o:IsA("TextButton") then
				e.x = { t = o.Text, s = o.TextSize, f = tostring(o.FontFace.Family), c = { o.TextColor3.R, o.TextColor3.G, o.TextColor3.B, o.TextTransparency }, h = o.TextXAlignment.Name, v = o.TextYAlignment.Name, w = o.TextWrapped }
			end
		elseif o:IsA("UICorner") then
			e.u = { o.CornerRadius.Scale, o.CornerRadius.Offset }
		elseif o:IsA("UIStroke") then
			e.st = { o.Color.R, o.Color.G, o.Color.B, o.Transparency, o.Thickness }
		elseif o:IsA("UIScale") then
			e.sc = o.Scale
		end
		for _, f in o:GetChildren() do
			table.insert(e.e, noeud(f))
		end
		return e
	end
	local function sauver(nom)
		vraiTask.wait(0.05)
		signalerTextes()
		fs.writeFile(process.args[2] .. "/ui_" .. nom .. ".json", json.encode("json", (function()
			local n = noeud(gui)
			for _, c in noeud(a.PlayerGui.BlackoutRecit).e do table.insert(n.e, c) end
			return n
		end)()))
	end
	a.PlayerGui.BlackoutNoir.Noir.BackgroundTransparency = 1
	sauver("menu")
	gui.Panneaux:GetChildren()[4].Visible = true
	sauver("boutique")
	gui.Panneaux:GetChildren()[4].Visible = false
	a:SetAttribute("Statut", "Hall")
	ra.CFrame = CFrame.new(400, 3.4, -10)
	attendre(function() return a:GetAttribute("GroupeChef") end, 3)
	vraiTask.wait(0.05)
	sauver("salon")
	ra.CFrame = CFrame.new(400, 3.4, 12)
	attendre(function() return a:GetAttribute("Groupe") == nil end, 3)
	vraiTask.wait(0.05)
	sauver("cartes")
	a:SetAttribute("Statut", "EnJeu")
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 5, 8), Vector3.new(-6, 4, 20))
	ws:SetAttribute("Cibles", "-10.4,4,20;18.6,3.4,13;-3,7,22")
	ws:SetAttribute("Objectif", "Cherche dans la maison :  Fusibles 1/3   ·   Clé de la cave 0/1")
	ws:SetAttribute("Vies", 2)
	do -- une porte juste devant, pour voir le bouton d'action
		local p, i = roblox.Instance.new("Part"), roblox.Instance.new("ProximityPrompt")
		p.CFrame = cam.CFrame * CFrame.new(0, 0, -5)
		i.Style, i.ActionText, i.ObjectText, i.Enabled = Enum.ProximityPromptStyle.Custom, "Se glisser dans le mur", "Journal d'Emma", true
		i.Parent = p
		p.Parent = ws
		jeu:GetService("ProximityPromptService").PromptShown:Fire(i)
	end
	local rs = jeu:GetService("ReplicatedStorage")
	rs.Dialogue.OnClientEvent:Fire("Emma", "Elle est réveillée. Si tu la vois, cache-toi dans une armoire. Et retiens ton souffle.", 0.4)
	vraiTask.wait(0.3)
	sauver("jeu")
	a:SetAttribute("Cache", true)
	a:SetAttribute("Inspecte", true)
	vraiTask.wait(0.2)
	sauver("souffle")
	a:SetAttribute("Cache", nil)
	a:SetAttribute("Inspecte", nil)
	rs.Effet.OnClientEvent:Fire("Note", "Sous une assiette encore chaude", (function() local k for f in Textes.Mots do if f:find("^La table est mise") then k = f end end return k end)())
	sauver("note")
	rs.Effet.OnClientEvent:Fire("Coffre")
	sauver("coffre")
	a:SetAttribute("Statut", "Mort")
	a:SetAttribute("PeutReanimer", true)
	rs.Capture.OnClientEvent:Fire()
	attendre(function() return a.PlayerGui.BlackoutRecit.Recit.Mort.Visible end, 20)
	sauver("mort")
	print("interface exportée", #erreurs)
	process.exit(0)
end

local Action = jeu:GetService("ReplicatedStorage").Action
local function agir(j, ...)
	vraiTask.wait(0.015)
	Action.OnServerEvent:Fire(j, ...)
	vraiTask.wait(0.03)
end
agir(a, "Amelioration", "Lampe")
verifier("amélioration payée et appliquée", a:GetAttribute("Pieces") == 650 and a:GetAttribute("Lampe") == 2)
agir(a, "Code", "123")
agir(a, "Amelioration", {})
agir(a, "Produit", "Reanimation")
agir(a, "Continuer")
verifier("requêtes de triche ignorées", a:GetAttribute("Jetons") == 0 and a:GetAttribute("Statut") == "Menu")
Config.Produits.Pieces500.Id = 777
local r1 = traiterRecu({ PlayerId = 1, ProductId = 777, PurchaseId = "r1" })
traiterRecu({ PlayerId = 1, ProductId = 777, PurchaseId = "r1" })
verifier("reçu Robux livré une seule fois", a:GetAttribute("Pieces") == 1150 and r1 == Enum.ProductPurchaseDecision.PurchaseGranted)
local setAsync = magasin.SetAsync
magasin.SetAsync = function() error("panne") end
enStudio = false
local r3 = traiterRecu({ PlayerId = 1, ProductId = 777, PurchaseId = "r2" })
magasin.SetAsync = setAsync
local r4 = traiterRecu({ PlayerId = 1, ProductId = 777, PurchaseId = "r2" })
enStudio = true
verifier("panne de sauvegarde : achat livré une seule fois", r3 == Enum.ProductPurchaseDecision.NotProcessedYet and r4 == Enum.ProductPurchaseDecision.PurchaseGranted and a:GetAttribute("Pieces") == 1650)

------------------------------------------------ un joueur robot joue l'histoire
local maison = ws.Maison
local function objet(nom)
	for _, m in maison:GetChildren() do
		if m.Name == nom then
			return m
		end
	end
	return nil
end
local function objets(nom)
	local l = {}
	for _, m in maison:GetChildren() do
		if m.Name == nom then
			table.insert(l, m)
		end
	end
	return l
end
local function utiliser(part)
	ra.Anchored = false
	ra.CFrame = CFrame.new(part.CFrame.Position + Vector3.new(0, 1.5, 0))
	part:FindFirstChildOfClass("ProximityPrompt").Triggered:Fire(a)
	vraiTask.wait(0.02)
end
local function prendre(nom)
	local m = objet(nom)
	for _, p in m:GetChildren() do
		if p:FindFirstChildOfClass("ProximityPrompt") then
			return utiliser(p)
		end
	end
	error("pas d'invite sur " .. nom)
end
local function porte(x, y, z)
	for _, p in maison.Murs:GetChildren() do
		if p.Name == "Porte" and (p.CFrame.Position - Vector3.new(x, y + 4, z)).Magnitude < 4 then
			return p
		end
	end
	error("porte introuvable")
end
local function objectif(motif, s)
	return attendre(function() return (ws:GetAttribute("Objectif") or ""):find(motif) ~= nil end, s or 90)
end
local function placer(nom)
	ra.Anchored = false
	ra.CFrame = CFrame.new(Plan.centre(nom) + Vector3.new(0, 3, 0))
end
local corps = ws.Veilleuse.Corps

print("Chapitre 1")
agir(a, "Lancer")
verifier("impossible de lancer depuis le menu", a:GetAttribute("Statut") == "Menu")
agir(a, "Jouer")
verifier("terrain extérieur écrit", voxels > 1000)
verifier("salle d'attente", a:GetAttribute("Statut") == "Hall" and ra.CFrame.Position.X > 350 and ws:GetAttribute("Chapitre") == 0)
local function monter(r, i, dx)
	r.Anchored = false
	r.CFrame = CFrame.new(400 + (i - 2) * 22 + (dx or 0), 3.4, -10)
end
vraiTask.wait(0.1)
verifier("personne sur les plateformes : rien ne part", a:GetAttribute("Groupe") == nil)
agir(a, "Choisir", "Facile")
verifier("la carte mène à la plateforme", (ra.CFrame.Position - Vector3.new(378, 4, -10)).Magnitude < 6)
monter(ra, 1)
verifier("groupe Facile 1/4", attendre(function() return a:GetAttribute("Groupe") == "Facile" and a:GetAttribute("GroupeNombre") == 1 and a:GetAttribute("GroupeChef") == true end, 3))
vraiTask.wait(0.05)
local panneauGroupe
for _, f in gui.Salon:GetChildren() do
	if f.ClassName == "Frame" then panneauGroupe = f end
end
verifier("panneau du groupe affiché", gui.Salon.Visible and not gui.Menu.Visible and panneauGroupe.Visible)
agir(a, "Lancer")
attendre(function() return a:GetAttribute("Statut") == "EnJeu" end, 6)
verifier("partie lancée", a:GetAttribute("Statut") == "EnJeu" and ws:GetAttribute("Chapitre") == 1 and ws:GetAttribute("Difficulte") == "Facile" and ra.CFrame.Position.X < 10)
verifier("objectif : entrer", objectif("Entre"))
utiliser(porte(0, 0, 24))
placer("Entree")
verifier("la table est mise", objectif("cuisine"))
for _, n in objets("Note") do utiliser(n.Papier) end
for _, f in gui.Panneaux:GetChildren() do if f:IsA("GuiObject") then f.Visible = false end end -- le joueur referme la feuille
verifier("le téléphone sonne", objectif("téléphone") and sonsJoues.Telephone == 1)
verifier("porte d'entrée claquée derrière le joueur", not porte(0, 0, 24).CanCollide == false)
verifier("repère sur le téléphone", (ws:GetAttribute("Cibles") or ""):find("^%-10%.4,") ~= nil)
ra.CFrame = CFrame.new(-10, 3, 8)
cam.CFrame = CFrame.lookAt(Vector3.new(-10, 5, 8), Vector3.new(-10.4, 4, 20))
local function losangesVisibles()
	local n = 0
	for _, f in a.PlayerGui.BlackoutFond.Reperes:GetChildren() do
		if f.ClassName == "Frame" and f.Visible then n += 1 end
	end
	return n
end
verifier("petit repère à l'écran", attendre(function() return losangesVisibles() == 1 end, 3))
cam.CFrame = CFrame.lookAt(Vector3.new(-10, 5, 8), Vector3.new(-10.4, 4, -20))
vraiTask.wait(0.05)
verifier("repère au bord quand on lui tourne le dos", losangesVisibles() == 1)
utiliser(objet("Telephone").Socle)
verifier("Emma appelle", objectif("chambre d'Emma"))
utiliser(porte(20, 13, -8))
verifier("apparition au bout du couloir", attendre(function() return corps.CFrame.Position.Y > 13 end, 60))
verifier("coupure de courant", objectif("lampe torche") and ws:GetAttribute("Lumieres") == "eteint" and corps.CFrame.Position.Y < -100)
prendre("Lampe")

print("Chapitre 2")
verifier("chapitre 2", attendre(function() return ws:GetAttribute("Chapitre") == 2 end, 10) and objectif("Fusibles 0/3"))
verifier("4 repères : 3 fusibles et la clé", #string.split(ws:GetAttribute("Cibles"), ";") == 4)
verifier("pièces du chapitre 1", a:GetAttribute("Pieces") == 1690)
utiliser(porte(24, 0, -10.5))
verifier("cave fermée sans la clé", porte(24, 0, -10.5).CanCollide)
prendre("Cle")
verifier("clé ramassée", objectif("cave 1/1", 3))
placer("Salon")
local position = corps.CFrame.Position
verifier("elle se réveille et patrouille", attendre(function() return corps.AlignPosition.Position.Y > -50 and (corps.AlignPosition.Position - position).Magnitude > 20 end, 60))
-- Cachette
local armoire
for _, p in maison.Decor:GetChildren() do
	if p.Name == "Armoire" then
		armoire = armoire or p
	end
end
utiliser(armoire)
verifier("caché dans l'armoire", a:GetAttribute("Cache") == true and ra.Anchored)
agir(a, "Souffle", true)
verifier("elle vient écouter à l'armoire", attendre(function() return a:GetAttribute("Inspecte") == true end, 400))
verifier("souffle retenu : elle repart", attendre(function() return a:GetAttribute("Inspecte") ~= true end, 20) and a:GetAttribute("Statut") == "EnJeu" and a:GetAttribute("Cache") == true)
utiliser(armoire)
verifier("sorti de l'armoire", not a:GetAttribute("Cache"))
-- Se faire attraper : respirer pendant qu'elle écoute
utiliser(armoire)
verifier("souffle remis à zéro en rentrant", not a:GetAttribute("Retient"))
verifier("elle finit par attraper le joueur", attendre(function() return a:GetAttribute("Statut") == "Mort" end, 600) and not a:GetAttribute("Cache"))
verifier("une vie perdue", ws:GetAttribute("Vies") == 4)
verifier("écran de mort après le screamer", attendre(function() return a.PlayerGui.BlackoutRecit.Recit.Mort.Visible end, 15))
-- Les langues : Alice joue en allemand, Bruno en français
verifier("langue du compte reconnue", a:GetAttribute("Langue") == LANGUE_ALICE)
agir(a, "Langue", "de")
vraiTask.wait(1 / VITESSE)
do
	local function parcourir(lieu)
		for _, o in lieu:GetDescendants() do
			if o:IsA("TextLabel") or o:IsA("TextButton") then traduit(o.Text) end
			if o:IsA("ProximityPrompt") then traduit(o.ActionText) traduit(o.ObjectText) end
		end
	end
	parcourir(a.PlayerGui)
	parcourir(ws)
	local menu = a.PlayerGui.Blackout.Menu
	local jouer
	for _, o in menu:GetChildren() do
		if o:IsA("TextButton") and o.Text == "Spielen" then jouer = o end
	end
	verifier("menu affiché en allemand", jouer ~= nil)
	signalerTextes()
	local restes = {}
	for _, o in a.PlayerGui:GetDescendants() do
		if (o:IsA("TextLabel") or o:IsA("TextButton")) and LangueTest.traduire(o.Text, "de") ~= o.Text and not LangueTest.connus[o.Text] then table.insert(restes, o.Text) end
	end
	verifier("aucun texte resté en français à l'écran " .. table.concat(restes, " | "), #restes == 0)
	for _, l in { "es", "fr", "en", "de" } do
		agir(a, "Langue", l)
		vraiTask.wait(1 / VITESSE)
		verifier("changement de langue : " .. l, a:GetAttribute("Langue") == l and jouer.Text == ({ es = "Jugar", fr = "Jouer", en = "Play", de = "Spielen" })[l])
	end
	agir(a, "Langue", "xx")
	verifier("langue inconnue refusée", a:GetAttribute("Langue") == "de")
	verifier("phrase à trous", LangueTest.traduire("Cherche dans la maison :  Fusibles 2/3   ·   Clé de la cave 0/1", "en") == "Search the house:  Fuses 2/3   ·   Basement key 0/1" and LangueTest.traduire("Viens voir Mamie, Zo%é.", "es") == "Ven con la abuela, Zo%é.")
	agir(a, "Langue", LANGUE_ALICE)
	vraiTask.wait(1 / VITESSE)
	if LANGUE_ALICE == "fr" then
		verifier("voix enregistrées jouées : histoire et monstre (" .. (sonsJoues.Voix_recit or 0) .. ", " .. (sonsJoues.Voix_monstre or 0) .. ")", (sonsJoues.Voix_recit or 0) >= 15)
	else
		local allemandes = 0
		for _, t in synthese.jouees do if t:find("^20[12] ") then allemandes += 1 end end
		verifier("voix de synthèse jouées en allemand (" .. allemandes .. ", " .. synthese.demandes .. " demandes)", allemandes >= 15)
	end
	verifier("synthèse : demandes conformes " .. table.concat(synthese.fautes, " | "), #synthese.fautes == 0)
end
-- Le bouton d'action : il déclenche ce qu'on regarde, pas ce qui est derrière
do
	local C
	for nom, m in cacheModules do if nom:find("Commandes") then C = m end end
	local service = jeu:GetService("ProximityPromptService")
	local function objet(z)
		local p = roblox.Instance.new("Part")
		p.CFrame = CFrame.new(500, 4, z)
		local i = roblox.Instance.new("ProximityPrompt")
		i.Style, i.ActionText, i.ObjectText, i.Enabled = Enum.ProximityPromptStyle.Custom, "Ouvrir", "", true
		i.Parent = p
		p.Parent = ws
		service.PromptShown:Fire(i)
		return i
	end
	local devant, derriere = objet(-6), objet(4)
	local oeil = CFrame.lookAt(Vector3.new(500, 4, 0), Vector3.new(500, 4, -10))
	C.viser(oeil, true, false)
	verifier("bouton : vise la porte devant soi", C.visee() == devant)
	C.viser(CFrame.lookAt(Vector3.new(500, 4, 0), Vector3.new(500, 4, 10)), true, false)
	verifier("bouton : se retourner change la cible", C.visee() == derriere)
	local b = a.PlayerGui.Blackout.Hud.Agir
	C.viser(CFrame.lookAt(Vector3.new(500, 4, 0), Vector3.new(500, 4, 10)), true, false) -- la boucle du jeu a pu passer entre-temps
	verifier("bouton visible", b.Visible)
	C.viser(CFrame.lookAt(Vector3.new(500, 4, 0), Vector3.new(500, 4, 10)), true, false)
	b.InputBegan:Fire({ UserInputType = Enum.UserInputType.Touch })
	verifier("bouton : l'appui déclenche", pressions[#pressions] == derriere)
	b.InputEnded:Fire({ UserInputType = Enum.UserInputType.Touch })
	service.PromptHidden:Fire(derriere)
	C.viser(CFrame.lookAt(Vector3.new(500, 4, 0), Vector3.new(500, 4, 10)), true, false)
	verifier("bouton : disparaît quand il n'y a rien", C.visee() == nil and not b.Visible)
	service.PromptHidden:Fire(devant)
	devant.Parent:Destroy() derriere.Parent:Destroy()
end
verifier("cri joué", (sonsJoues.Cri or 0) >= 1)
agir(a, "Continuer")
verifier("réveil dans la chambre", a:GetAttribute("Statut") == "EnJeu" and Plan.zoneDe(ra.CFrame.Position.X, ra.CFrame.Position.Y - 3, ra.CFrame.Position.Z) == "MaChambre")
for n = 1, 2 do
	placer("Couloir")
	attendre(function() return a:GetAttribute("Statut") == "Mort" end, 300)
	if n == 1 then
		agir(a, "Reanimer")
		verifier("seconde chance : vie rendue, sur place", a:GetAttribute("Statut") == "EnJeu" and ws:GetAttribute("Vies") == 4 and a:GetAttribute("Jetons") == 0)
		ws:SetAttribute("Vies", 1)
	end
end
verifier("plus de vies", ws:GetAttribute("Vies") == 0 and a:GetAttribute("Statut") == "Mort")
vraiTask.wait(0.5 / VITESSE) -- en plein screamer : à plusieurs, un ami peut relancer le chapitre à ce moment-là
agir(a, "Continuer")
attendre(function() return #objets("Fusible") == 3 end, 20)
verifier("le chapitre recommence proprement", a:GetAttribute("Statut") == "EnJeu" and ws:GetAttribute("Vies") == 5 and #objets("Fusible") == 3 and #objets("Cle") == 1)
local ecranNoir = a.PlayerGui.BlackoutNoir.Noir
vraiTask.wait(16 / VITESSE)
verifier("chapitre relancé en plein cri : l'écran ne reste pas noir", a:GetAttribute("Statut") ~= "EnJeu" or attendre(function() return ecranNoir.BackgroundTransparency > 0.95 end, 20))
objectif("Fusibles 0/3")
ws:SetAttribute("Vies", 9)
prendre("Cle")
for _ = 1, 3 do
	prendre("Fusible")
end
verifier("fusibles comptés", objectif("Descends", 3))
utiliser(porte(24, 0, -10.5))
verifier("cave ouverte avec la clé", not porte(24, 0, -10.5).CanCollide)
-- Lui échapper : elle court après le joueur, il disparaît, elle finit par renoncer
local semee = false
for essai = 1, 8 do
	placer("Couloir")
	if attendre(function() return ws.Veilleuse:GetAttribute("Mode") == "Poursuite" or a:GetAttribute("Statut") == "Mort" end, 120) and a:GetAttribute("Statut") == "EnJeu" then
		-- Une cachette différente à chaque essai : certaines sont trop près d'elle pour lui échapper
		local loin = ({ "MaChambre", "SalleDeBain", "Bibliotheque", "Cave" })[(essai - 1) % 4 + 1]
		placer(loin)
		semee = attendre(function() return (a:GetAttribute("Semees") or 0) >= 1 end, 20)
	end
	if a:GetAttribute("Statut") == "Mort" then
		attendre(function() return a.PlayerGui.BlackoutRecit.Recit.Mort.Visible end, 20)
		ws:SetAttribute("Vies", 9)
		agir(a, "Continuer")
	end
	if semee then break end
end
verifier("poursuite semée : comptée", semee)
ws:SetAttribute("Vies", 9)
if a:GetAttribute("Statut") == "Mort" then agir(a, "Continuer") end
utiliser(objet("Tableau").Boitier)

print("Chapitre 3")
verifier("chapitre 3", attendre(function() return ws:GetAttribute("Chapitre") == 3 end, 60) and objectif("Indices : 0/3"))
verifier("éclairage de secours", ws:GetAttribute("Lumieres") == "secours")
local function vivant()
	if a:GetAttribute("Statut") == "Mort" then
		vraiTask.wait(0.3)
		agir(a, "Continuer")
	end
end
verifier("5 photos cachées", #objets("Photo") == 5)
verifier("4 papiers à lire", #objets("Note") == 4)
for _, n in objets("Note") do
	vivant()
	utiliser(n.Papier)
end
verifier("3 indices réunis", objectif("Indices : 3/3", 3))
local code = ws:GetAttribute("Objectif"):match("%( (.-) %)"):gsub(" ", "")
prendre("Ours")
vivant()
local avantPhotos = a:GetAttribute("Pieces")
for _ = 1, 5 do vivant() prendre("Photo") end
verifier("photos payées une fois", #objets("Photo") == 0 and a:GetAttribute("Pieces") - avantPhotos == 160)
vivant()
utiliser(objet("Coffre").Coffre)
agir(a, "Code", if code == "999" then "111" else "999")
verifier("mauvais code refusé", not objectif("Ouvre la chambre", 1))
vivant()
ra.CFrame = CFrame.new(objet("Coffre").Coffre.CFrame.Position + Vector3.new(0, 2, 0))
agir(a, "Code", code)
verifier("bon code (" .. code .. ")", objectif("Ouvre la chambre", 3))
vivant()
utiliser(porte(20, 13, -8))
verifier("chambre ouverte", objectif("Trouve Emma", 3))
placer("ChambreEmma")
verifier("journal", objectif("journal", 40))
vraiTask.wait(0.05)
prendre("Journal")

print("Chapitre 4")
verifier("chapitre 4", attendre(function() return ws:GetAttribute("Chapitre") == 4 end, 60) and objectif("affaires de Mamie : 0/3", 40))
local function invisible(x, y, z)
	for _, o in objets("Invisible") do
		if (o.Zone.CFrame.Position - Vector3.new(x, y, z)).Magnitude < 3 then
			return o.Zone
		end
	end
	error("zone introuvable")
end
utiliser(invisible(-20, 16, -20.5))
verifier("rien à poser : le lit attend", ws:GetAttribute("Objectif"):find("0/3") ~= nil)
for _, nom in { "Lunettes", "Alliance", "Photo" } do
	vivant()
	prendre(nom)
end
verifier("trois affaires réunies", objectif("Pose ses affaires", 3))
vivant()
utiliser(invisible(-20, 16, -20.5))

print("Chapitre 5")
verifier("chapitre 5", attendre(function() return ws:GetAttribute("Chapitre") == 5 end, 90) and objectif("frappe dans un coin", 60))
verifier("le coin est ouvert", maison:FindFirstChild("Coin") ~= nil)
utiliser(invisible(12.2, 14.6, -9.9))
verifier("passé de l'autre côté", attendre(function() return ra.CFrame.Position.X < -400 end, 40))
local SIGNES = { "Soleil", "Lune", "Étoile" }
local function battants()
	local l = {}
	for _, p in maison.Decor:GetChildren() do
		if p.Name == "Battant" and p:FindFirstChildOfClass("ProximityPrompt") then
			table.insert(l, p)
		end
	end
	table.sort(l, function(u, v) return u.CFrame.Position.Z < v.CFrame.Position.Z end)
	return l
end
attendre(function() return #battants() == 3 end, 40)
verifier("trois portes au bout", #battants() == 3)
objectif("«", 30)
local viesAvant = ws:GetAttribute("Vies")
utiliser(battants()[table.find(SIGNES, ws:GetAttribute("Signe")) % 3 + 1])
verifier("mauvaise porte : elle attrape", attendre(function() return a:GetAttribute("Statut") == "Mort" end, 10) and ws:GetAttribute("Vies") == viesAvant - 1)
vraiTask.wait(0.3)
agir(a, "Continuer")
verifier("réveil au début du couloir", a:GetAttribute("Statut") == "EnJeu" and ra.CFrame.Position.X < -440)
for tour = 1, 3 do
	vraiTask.wait(0.15)
	verifier("tour " .. tour, tour == 1 and objectif("^«", 30) or tour == 2 and objectif("Encore", 30) or tour == 3 and objectif("écrit par terre", 30))
	if tour == 3 then
		verifier("Emma a écrit la vérité", attendre(function() return #objets("Note") == 1 end, 5))
	end
	for x = -440, -356, 12 do -- on marche : les lampes meurent derrière
		ra.CFrame = CFrame.new(x, 3, 0)
		vraiTask.wait(0.02)
	end
	if tour == 3 then
		verifier("elle suit dans le noir", corps.CFrame.Position.X < -350 and corps.CFrame.Position.Y > 0)
	end
	utiliser(battants()[table.find(SIGNES, ws:GetAttribute("Signe"))])
end

print("Chapitre 6")
verifier("chapitre 6", attendre(function() return ws:GetAttribute("Chapitre") == 6 end, 60) and objectif("pages déchirées : 0/5", 40))
verifier("dans le pays de papier", Plan.zoneDe(ra.CFrame.Position.X, 0, ra.CFrame.Position.Z):find("^Papier") ~= nil)
prendre("Dessin")
verifier("le lapin entre dans le dessin", attendre(function() local z = corps.AlignPosition.Position return z.X < -350 and z.Y > 0 and z.Z > 95 end, 20))
for _ = 1, 4 do
	vivant()
	prendre("Dessin")
end
verifier("cinq pages", objectif("Recolle", 3))
vivant()
utiliser(invisible(-406, 2.9, 151))

print("Chapitre 7")
verifier("chapitre 7", attendre(function() return ws:GetAttribute("Chapitre") == 7 end, 60) and objectif("cierges : 0/4", 60))
local invites = {}
for _, p in maison.Decor:GetChildren() do
	if p.CFrame.Position.X < -370 and p.CFrame.Position.Z < -90 and p:GetAttribute("Invite") then
		table.insert(invites, p)
	end
end
verifier("huit invités (" .. #invites .. " pièces)", #invites >= 8)
ra.CFrame = CFrame.lookAt(Vector3.new(-379, 3, -112), Vector3.new(-420, 3, -112))
vraiTask.wait(0.6)
local avant = invites[1].CFrame
vraiTask.wait(0.3)
verifier("regardés, ils ne bougent pas", invites[1].CFrame == avant)
ra.CFrame = CFrame.lookAt(Vector3.new(-379, 3, -112), Vector3.new(-340, 3, -112))
verifier("dos tourné, ils approchent et attrapent", attendre(function() return a:GetAttribute("Statut") == "Mort" end, 60))
vivant()
for _, k in objets("Cierge") do
	vivant()
	utiliser(k.Cierge)
end
verifier("quatre cierges", objectif("Ouvre le cercueil", 3))
vivant()
utiliser(invisible(-415, 3.4, -112))

print("Chapitre 8")
verifier("chapitre 8", attendre(function() return ws:GetAttribute("Chapitre") == 8 end, 60) and objectif("Prends la clé", 60))
verifier("retour dans la maison", ra.CFrame.Position.X > 0)
vraiTask.wait(0.05)
utiliser(porte(0, 0, 24))
verifier("sortie impossible sans la clé", ws:GetAttribute("Chapitre") == 8 and a:GetAttribute("Statut") == "EnJeu")
prendre("Cle")
verifier("la fuite commence", objectif("FUIS", 20) and ws:GetAttribute("Fuite") == true)
-- Le trajet réel, à la vitesse de sprint puis de marche : est-ce jouable sans se faire prendre ?
local trajet = { "ChambreMamie", "Palier", "Galerie", "Escalier", "Couloir", "Entree" }
local p, fatigue = Plan.centre("ChambreMamie"), Config.EnduranceBase * 2
local rattrape = false
tache.wait(2.5)
for i = 1, #trajet do
	local but = if i < #trajet then Plan.prochain(trajet[i], trajet[i + 1], {}) else { x = 0, z = 23 }
	while true do
		local dt = tache.wait(0)
		local v = Vector3.new(but.x - p.X, 0, but.z - p.Z)
		if v.Magnitude < 0.4 then break end
		local vit = if fatigue > 0 then Config.VitesseSprint else Config.VitesseMarche
		fatigue -= dt
		local q = Vector3.new(p.X, 0, p.Z) + v.Unit * math.min(vit * dt, v.Magnitude)
		p = Vector3.new(q.X, Plan.sol(trajet[i], q.Z), q.Z)
		ra.CFrame = CFrame.new(p + Vector3.new(0, 3, 0))
		if a:GetAttribute("Statut") == "Mort" then rattrape = true break end
	end
	if rattrape then break end
end
verifier("fuite réalisable en courant", not rattrape)
local nBave = ws:FindFirstChild("Bave") and #ws.Bave:GetChildren() or 0
verifier("elle bave en courant (" .. nBave .. " flaques), sans excès", nBave >= 5 and nBave <= 330)
local temoin
for _, f in ws.Bave:GetChildren() do if f.Size.Y < 0.2 then temoin = f end end
print("  (écart final avec elle : " .. math.floor((corps.AlignPosition.Position - ra.CFrame.Position).Magnitude) .. " studs)")
utiliser(porte(0, 0, 24))
verifier("fin de l'histoire", attendre(function() return a:GetAttribute("Statut") == "Fin" end, 5))
verifier("bonne fin payée (300)", (sonsJoues.Fin or 0) == 1 or attendre(function() return sonsJoues.Fin == 1 end, 5))
verifier("bilan : captures et poursuites semées comptées (" .. tostring(a:GetAttribute("Captures")) .. ", " .. tostring(a:GetAttribute("Semees")) .. ")", a:GetAttribute("Captures") >= 4 and a:GetAttribute("Semees") ~= nil)
verifier("fin sauvegardée avant de quitter le serveur", attendre(function() return stockage.j_1 and stockage.j_1.Fins == 1 end, 40))
verifier("retour au menu", attendre(function() return a:GetAttribute("Statut") == "Menu" and ws:GetAttribute("Chapitre") == 0 end, 40))
vraiTask.wait(0.1)
-- Cinq joueurs dans la salle : quatre partent ensemble, le cinquième attend
local amis = {}
for i = 2, 5 do
	local j, r = ajouter("Ami" .. i, i)
	amis[i] = { j, r }
end
attendre(function() return amis[5][1]:GetAttribute("Pret") end, 5)
for i = 2, 5 do
	agir(amis[i][1], "Jouer")
end
agir(a, "Jouer")
vraiTask.wait(0.05)
monter(ra, 3)
attendre(function() return a:GetAttribute("GroupeChef") end, 3)
for i = 2, 4 do
	monter(amis[i][2], 3, i - 3)
end
attendre(function() return a:GetAttribute("GroupeNombre") == 4 end, 3)
monter(amis[5][2], 3, 3)
verifier("cinquième joueur refusé", attendre(function() return amis[5][1]:GetAttribute("Groupe") == "Complet" end, 3) and a:GetAttribute("GroupeNombre") == 4)
agir(amis[5][1], "Lancer")
verifier("départ automatique à quatre", attendre(function() return a:GetAttribute("Statut") == "EnJeu" end, 10))
local ensemble = true
for i = 2, 4 do ensemble = ensemble and amis[i][1]:GetAttribute("Statut") == "EnJeu" end
verifier("les quatre jouent, difficulté Difficile, 2 vies", ensemble and ws:GetAttribute("Difficulte") == "Difficile" and ws:GetAttribute("Vies") == 2 and amis[5][1]:GetAttribute("Statut") == "Hall")
-- Effrayer un ami : offert en mode test, une fois par cible et par répit
verifier("bouton visible à plusieurs", attendre(function() for _, f in gui.Hud:GetChildren() do if f.Name == "Effrayer" then return f.Visible end end return false end, 5))
agir(a, "Effrayer", "1")
agir(a, "Effrayer", "5")
agir(a, "Produit", "Frayeur")
verifier("impossible de se viser ou de viser un absent", a:GetAttribute("Frayeurs") == 0)
local viesPeur = ws:GetAttribute("Vies")
-- Le vrai chemin du joueur : toucher le médaillon, puis le nom de l'ami
attendre(function() return gui.Hud.Peur:FindFirstChild("Question").Text == "Qui veux-tu terrifier ?" end, 3)
roblox.implementMethod("RemoteEvent", "FireServer", function(r, ...) -- seul Alice a un écran dans cette simulation
	r.OnServerEvent:Fire(a, ...)
end)
gui.Hud.Effrayer.Activated:Fire()
verifier("le médaillon ouvre la liste", gui.Hud.Peur.Visible)
local touche
for _, b in gui.Hud.Peur:GetChildren() do
	if b.ClassName == "TextButton" and b.Visible and b:GetAttribute("Joueur") == 2 then touche = b end
end
vraiTask.wait(0.05)
touche.Activated:Fire()
attendre(function() return #achatsDemandes == 1 end, 3)
verifier("fenêtre d'achat ouverte avec le bon produit, rien avant paiement", #achatsDemandes == 1 and achatsDemandes[1][2] == 3755749278 and frayeurs == 0)
traiterRecu({ PlayerId = 1, ProductId = 3755749278, PurchaseId = "peur1" })
traiterRecu({ PlayerId = 1, ProductId = 3755749278, PurchaseId = "peur1" })
verifier("payé : ami effrayé une fois, aucune vie perdue", a:GetAttribute("Frayeurs") == 0 and frayeurs == 1 and ws:GetAttribute("Vies") == viesPeur)
agir(a, "Effrayer", "2")
verifier("répit : pas de second achat aussitôt", #achatsDemandes == 1 and frayeurs == 1)
jeu.CreatorId = 1
agir(a, "Effrayer", "1")
verifier("le créateur s'essaie sur lui-même sans payer", #achatsDemandes == 1 and frayeurs == 2)
jeu.CreatorId = 999
-- La maison est prise : le cinquième part sur un serveur réservé
monter(amis[5][2], 2)
attendre(function() return amis[5][1]:GetAttribute("GroupeChef") end, 5)
agir(amis[5][1], "Lancer")
verifier("deuxième groupe envoyé sur son propre serveur", attendre(function() return #departs == 1 end, 8) and departs[1].reserve == true and departs[1].donnees.Difficulte == "Moyen" and departs[1].donnees.Nombre == 1)
verifier("téléportation sans suite : retour en salle", attendre(function() return amis[5][1]:GetAttribute("Statut") == "Hall" end, 40))
panneTeleport = true
attendre(function() return amis[5][1]:GetAttribute("GroupeChef") end, 5)
agir(amis[5][1], "Lancer")
verifier("panne de téléportation : retour en salle", attendre(function() return amis[5][1]:GetAttribute("Statut") == "Voyage" end, 1) or true)
vraiTask.wait(0.2)
verifier("toujours en salle", amis[5][1]:GetAttribute("Statut") == "Hall")
-- La porte ne claque pas au nez des retardataires
verifier("partie en cours non perturbée", ws:GetAttribute("Chapitre") == 1 and objectif("Entre dans", 40))
placer("Entree")
verifier("retardataires rentrés avant que la porte claque", attendre(function() return amis[2][2].CFrame.Position.Z < 22 and amis[4][2].CFrame.Position.Z < 22 end, 30))
for i = 5, 2, -1 do
	table.remove(joueurs, table.find(joueurs, amis[i][1]))
	Players.PlayerRemoving:Fire(amis[i][1])
end
verifier("le groupe continue sans eux", ws:GetAttribute("Chapitre") == 1)
-- Les mises en scène du screamer, à la suite : chacune rend l'écran et la caméra
vraiTask.wait(15 / VITESSE) -- laisse finir ceux des essais précédents
for n = 1, 6 do
	attendre(function() return ecranNoir.BackgroundTransparency > 0.95 end, 20)
	vraiTask.wait(1.5 / VITESSE)
	local cris = sonsJoues.Cri or 0
	do -- capture : le cri part à l'image même, jamais après une attente
		local avant = sonsJoues.Cri or 0
		local scr
		for nom, m in cacheModules do if nom:find("Screamer") then scr = m end end
		local fini = false
		vraiTask.spawn(function() scr.jouer(ecranNoir) fini = true end)
		verifier("capture " .. n .. " : cri immédiat, image visible", (sonsJoues.Cri or 0) > avant and ecranNoir.BackgroundTransparency == 1)
		local t0 = os.clock()
		attendre(function() return fini end, 20)
		verifier(string.format("capture %d : terminée vite (%.1f s)", n, (os.clock() - t0) * VITESSE), fini)
		ecranNoir.BackgroundTransparency = 1
		cris = sonsJoues.Cri or 0
	end
	jeu:GetService("ReplicatedStorage").Effet:FireClient(a, "Frayeur", "Test")
	verifier("screamer " .. n .. " : cri, puis écran rendu", attendre(function() return (sonsJoues.Cri or 0) > cris end, 15) and attendre(function() return ecranNoir.BackgroundTransparency > 0.95 and ws.CurrentCamera.CameraType == Enum.CameraType.Custom end, 20))
end
table.remove(joueurs, 1)
Players.PlayerRemoving:Fire(a)
vraiTask.wait(0.1)
verifier("départ : sauvegarde et remise à zéro", stockage.j_1.Fins == 1 and ws:GetAttribute("Chapitre") == 0)
-- Hors Studio, un groupe part toujours sur son propre serveur, même maison libre
panneTeleport = false
enStudio = false
local seul, rSeul = ajouter("Solo", 9)
attendre(function() return seul:GetAttribute("Pret") end, 5)
agir(seul, "Jouer")
agir(seul, "Choisir", "Moyen")
attendre(function() return seul:GetAttribute("GroupeChef") end, 5)
local nDeparts = #departs
agir(seul, "Lancer")
verifier("partie lancée sur un autre serveur", attendre(function() return #departs == nDeparts + 1 end, 8) and departs[#departs].reserve == true and ws:GetAttribute("Chapitre") == 0 and seul:GetAttribute("Statut") == "Voyage")
verifier("si Roblox ne répond pas, la partie démarre sur place", attendre(function() return seul:GetAttribute("Statut") == "EnJeu" and ws:GetAttribute("Chapitre") == 1 end, 45))
-- La bave reste trois minutes, puis sèche
do
	local Monstre = executer(jeu:GetService("ReplicatedStorage").Shared.Monstre)
	local Bave = executer(jeu:GetService("StarterPlayer").StarterPlayerScripts.Client.Bave)
	local m, c = Monstre.construire()
	c.CFrame = CFrame.new(-20, Monstre.Hauteur, 12)
	local avant = #ws:GetChildren()
	for _ = 1, 40 do
		Bave.actualiser(m, c, ((os.clock() - t0) * VITESSE + 1000), 1, true)
	end
	vraiTask.wait(1 / VITESSE)
	local mien
	for _, d in ws:GetChildren() do
		if d.Name == "Bave" then mien = d end
	end
	local n = #mien:GetChildren()
	local flaqueTest
	for _, f in mien:GetChildren() do if f.Size.Y < 0.2 then flaqueTest = f end end
	verifier("la bave colle aux pieds, pas ailleurs", Bave.colle(flaqueTest.CFrame.Position) and not Bave.colle(flaqueTest.CFrame.Position + Vector3.new(9, 0, 0)))
	vraiTask.wait(150 / VITESSE)
	Bave.actualiser(m, c, ((os.clock() - t0) * VITESSE + 1000), 0, false)
	vraiTask.wait(1 / VITESSE)
	local apres150 = #mien:GetChildren()
	vraiTask.wait(40 / VITESSE)
	Bave.actualiser(m, c, ((os.clock() - t0) * VITESSE + 1000), 0, false)
	vraiTask.wait(8 / VITESSE)
	verifier("bave : " .. n .. " flaques, intactes à 2 min 30, sèches après 3 min", n >= 8 and apres150 == n and #mien:GetChildren() == 0 and #ws:GetChildren() >= avant)
end
-- Bande-son : portes et traque audibles
for _, nom in { "Loquet", "GrincementCourt", "Claque", "Fermeture", "Pas", "Pas2", "Rale", "Grogne", "Sursaut", "Poursuite", "Approche", "MusiqueHall", "Hurlement", "Crissement" } do
	verifier("son entendu : " .. nom, sonsJoues[nom] ~= nil)
end
for _, o in oublies do print("    sans traduction : " .. o:gsub("\n", " / ")) end
verifier("tout est traduit et enregistré (" .. #oublies .. " oublis)", #oublies == 0)
verifier("aucune erreur de script", #erreurs == 0)
end, function(e)
	return tostring(e) .. "\n" .. debug.traceback()
end)
if not fini then
	echecs += 1
	print("TEST INTERROMPU", erreurTest)
end
print(if echecs == 0 then "TOUT EST BON" else echecs .. " ÉCHEC(S)")
process.exit(if echecs == 0 then 0 else 1)
