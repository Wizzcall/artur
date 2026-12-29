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
vraiTask.delay(90, function()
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
	function s:Wait()
		vraiTask.wait()
	end
	return s
end
-- Un signal par instance et par événement
local signaux = {}
local function signalDe(inst, nom)
	for _, e in signaux do
		if e.inst == inst and e.nom == nom then
			return e.s
		end
	end
	local e = { inst = inst, nom = nom, s = signal() }
	table.insert(signaux, e)
	return e.s
end
for _, paire in {
	{ "Instance", "AttributeChanged" }, { "ProximityPrompt", "Triggered" }, { "Humanoid", "Died" },
	{ "Players", "PlayerAdded" }, { "Players", "PlayerRemoving" }, { "Player", "CharacterAdded" },
	{ "RemoteEvent", "OnServerEvent" }, { "RemoteEvent", "OnClientEvent" },
	{ "RunService", "Heartbeat" }, { "RunService", "RenderStepped" }, { "GuiButton", "Activated" },
	{ "MarketplaceService", "PromptGamePassPurchaseFinished" },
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
roblox.implementMethod("BasePart", "SetNetworkOwner", function() end)
roblox.implementMethod("Sound", "Play", function() end)
roblox.implementMethod("PVInstance", "PivotTo", function(inst, cf)
	inst:FindFirstChild("HumanoidRootPart").CFrame = cf
end)
local rayons = 0
roblox.implementMethod("WorldRoot", "Raycast", function(_, origine, dir, params)
	rayons += 1
	for _, m in params.FilterDescendantsInstances do
		local demi, p = m.Size / 2, m.CFrame.Position
		local entree, sortie = 0, 1
		for _, axe in { "X", "Y", "Z" } do
			local o, d = origine[axe] - p[axe], dir[axe]
			if math.abs(d) < 1e-9 then
				if math.abs(o) > demi[axe] then
					entree = 2
				end
			else
				local a, b = (-demi[axe] - o) / d, (demi[axe] - o) / d
				entree, sortie = math.max(entree, math.min(a, b)), math.min(sortie, math.max(a, b))
			end
		end
		if entree <= sortie then
			return { Instance = m }
		end
	end
	return nil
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
roblox.implementMethod("RemoteEvent", "FireClient", function(r, j, ...)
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
	for _, nom in { "Instance", "Vector2", "Vector3", "CFrame", "Color3", "UDim", "UDim2", "Enum" } do
		env[nom] = (roblox :: any)[nom]
	end
	env.TweenInfo = { new = function(...) return { ... } end }
	env.RaycastParams = { new = function() return {} end }
	env.Random = { new = function()
		return {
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
	for _, nom in { "r", "corps", "porte" } do
		source = source:gsub("%f[%w]" .. nom .. "%.Position", nom .. ".CFrame.Position")
	end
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
	local perso = roblox.Instance.new("Model")
	local h = roblox.Instance.new("Humanoid")
	h.Health = 100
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
		jeu:GetService("RunService").RenderStepped:Fire(dt)
		ws.AttributeChanged:Fire("Temps")
		for _, j in joueurs do
			j.AttributeChanged:Fire("Pieces")
		end
	end
end)

------------------------------------------------ labyrinthe
local fini, erreurTest = xpcall(function()
print("Labyrinthe")
local Shared = jeu:GetService("ReplicatedStorage"):FindFirstChild("Shared")
local L = executer(Shared:FindFirstChild("Labyrinthe"))
local valide, chemins = true, true
for _ = 1, 300 do
	local o = L.generer(8, 18, math.random)
	local d = L.distances(8, o, 1)
	for case = 1, 64 do
		if not d[case] then
			valide = false
		end
	end
	local ici, pas = math.random(64), 0
	local but = math.random(64)
	local attendu = L.distances(8, o, ici)[but]
	while ici ~= but and pas < 100 do
		ici = L.prochaine(8, o, ici, but)
		pas += 1
	end
	chemins = chemins and pas == attendu
end
verifier("300 labyrinthes : toutes les cases accessibles", valide)
verifier("300 trajets : toujours le plus court chemin", chemins)

------------------------------------------------ serveur
print("Serveur")
local C = executer(Shared:FindFirstChild("Config"))
stockage.j_1 = { Pieces = 1000, Lampe = 1 }
local serveur = jeu:GetService("ServerScriptService"):FindFirstChild("Server")
lancer(serveur:FindFirstChild("Principal"))
vraiTask.wait(0.05)
local a, ra = ajouter("Alice", 1)
local b, rb = ajouter("Bob", 2)
attendre(function() return a:GetAttribute("Pret") and b:GetAttribute("Pret") end, 5)
vraiTask.wait(0.05)
verifier("sauvegarde relue + bonus quotidien", a:GetAttribute("Pieces") == 1050 and a:GetAttribute("Lampe") == 1)

Players.LocalPlayer = a
local cam = roblox.Instance.new("Camera")
cam.Parent = ws
ws.CurrentCamera = cam
cam.ViewportSize = roblox.Vector2.new(1280, 720)
for _, m in { "BindAction", "SetTitle", "SetPosition" } do
	roblox.implementMethod("ContextActionService", m, function() end)
end
roblox.implementMethod("TweenService", "Create", function() return { Play = function() end } end)
roblox.implementMethod("CollectionService", "GetTagged", function(_, tag)
	local l = {}
	for _, i in ws:GetDescendants() do
		if i:HasTag(tag) then table.insert(l, i) end
	end
	return l
end)
lancer(jeu:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts"):FindFirstChild("Client"):FindFirstChild("Interface"))
vraiTask.wait(0.1)
local gui = a.PlayerGui:FindFirstChild("Blackout")
verifier("interface créée", gui ~= nil and #gui:GetDescendants() > 50)

local Action = jeu:GetService("ReplicatedStorage"):FindFirstChild("Action")
local function agir(j, ...)
	Action.OnServerEvent:Fire(j, ...)
	vraiTask.wait(0.03)
end
agir(a, "Amelioration", "Lampe")
verifier("amélioration payée (400) et appliquée", a:GetAttribute("Pieces") == 650 and a:GetAttribute("Lampe") == 2)
agir(b, "Amelioration", "Lampe")
verifier("achat refusé sans assez de pièces", b:GetAttribute("Lampe") == 0 and b:GetAttribute("Pieces") == 50)
agir(b, "Amelioration", {})
agir(b, "Produit", "Reanimation")
agir(b, 42)
agir(b, "Passe", "nexistepas")
verifier("requêtes de triche ignorées", b:GetAttribute("Jetons") == 0 and #erreurs == 0)

C = cacheModules[Shared:FindFirstChild("Config"):GetFullName()]
C.Produits.Pieces500.Id = 777
local recu = { PlayerId = 2, ProductId = 777, PurchaseId = "r1" }
local r1 = traiterRecu(recu)
local r2 = traiterRecu(recu)
verifier("reçu Robux livré une seule fois et sauvegardé", b:GetAttribute("Pieces") == 550 and stockage.j_2.Pieces == 550 and r1 == r2)
local setAsync = magasin.SetAsync
magasin.SetAsync = function() error("panne") end
enStudio = false
local r3 = traiterRecu({ PlayerId = 2, ProductId = 777, PurchaseId = "r2" })
magasin.SetAsync = setAsync
local r4 = traiterRecu({ PlayerId = 2, ProductId = 777, PurchaseId = "r2" })
enStudio = true
verifier("panne de sauvegarde : achat redemandé puis livré une fois",
	r3 == Enum.ProductPurchaseDecision.NotProcessedYet and r4 == Enum.ProductPurchaseDecision.PurchaseGranted and b:GetAttribute("Pieces") == 1050)

------------------------------------------------ manche 1 : capture, réanimation, évasion
print("Manche 1")
verifier("la manche démarre", attendre(function() return ws:GetAttribute("Phase") == "Manche" and ws:FindFirstChild("Hopital") end, 40))
vraiTask.wait(0.03)
local hop = ws.Hopital
local function tous(nom)
	local l = {}
	for _, i in hop:GetChildren() do
		if i.Name == nom then table.insert(l, i) end
	end
	return l
end
verifier("6 fusibles pour 2 joueurs, " .. #tous("Casier") .. " casiers", #tous("Fusible") == 6 and #tous("Casier") >= 8)
verifier("joueurs téléportés", ra.CFrame.Position.X > 900 and rb.CFrame.Position.X > 900)

local casier = tous("Casier")[1]
casier.ProximityPrompt.Triggered:Fire(a)
vraiTask.wait(0.02)
verifier("Alice cachée", a:GetAttribute("Cache") == true and ra.Anchored)
casier.ProximityPrompt.Triggered:Fire(b)
vraiTask.wait(0.02)
verifier("casier occupé refusé à Bob", not b:GetAttribute("Cache"))

local corps = hop.Veilleur.Corps
local dep = corps.AlignPosition.Position
verifier("Bob finit attrapé, Alice cachée épargnée",
	attendre(function() return b:GetAttribute("Statut") == "Attrape" end, 200) and a:GetAttribute("Statut") == "EnJeu")
verifier("le monstre s'est déplacé", (corps.AlignPosition.Position - dep).Magnitude > 5)
verifier("Bob ramené au lobby avec offre de réanimation", math.abs(rb.CFrame.Position.X) < 50 and b:GetAttribute("PeutReanimer") == true)
agir(b, "Reanimer")
verifier("réanimation", b:GetAttribute("Statut") == "EnJeu" and rb.CFrame.Position.X > 900 and b:GetAttribute("Jetons") == 0)

casier.ProximityPrompt.Triggered:Fire(a)
vraiTask.wait(0.02)
verifier("Alice sort du casier", not a:GetAttribute("Cache") and not ra.Anchored)
local avant = a:GetAttribute("Pieces")
ra.CFrame = CFrame.new(hop.Sortie.CFrame.Position)
vraiTask.wait(0.03)
verifier("sortie fermée sans les fusibles", a:GetAttribute("Statut") == "EnJeu")
ra.CFrame = CFrame.new(1000, 500, 5000) -- hors de vue le temps du ramassage
for _, f in tous("Fusible") do
	local declenche = f.ProximityPrompt.Triggered
	declenche:Fire(a)
	declenche:Fire(a) -- double déclenchement
end
verifier("fusibles comptés une seule fois", ws:GetAttribute("Fusibles") == 6 and a:GetAttribute("Pieces") == avant + 90)
verifier("sortie ouverte", ws:GetAttribute("SortieOuverte") == true)
ra.CFrame = CFrame.new(hop.Sortie.CFrame.Position)
verifier("Alice évadée et payée", attendre(function() return a:GetAttribute("Statut") == "Evade" end, 3) and a:GetAttribute("Pieces") == avant + 165)
verifier("fin de manche et carte supprimée", attendre(function() return ws:GetAttribute("Phase") == "Attente" and not ws:FindFirstChild("Hopital") end, 330))

------------------------------------------------ manche 2 : départ en cours de partie
print("Manche 2")
C.DureeManche = 60
attendre(function() return ws:FindFirstChild("Hopital") end, 40)
vraiTask.wait(0.05)
table.remove(joueurs, table.find(joueurs, b))
Players.PlayerRemoving:Fire(b)
b.Parent = nil
vraiTask.wait(0.05)
verifier("départ de Bob sauvegardé", stockage.j_2.Pieces >= 1050)
hop = ws.Hopital
tous("Casier")[1].ProximityPrompt.Triggered:Fire(a)
verifier("Alice cachée : la manche se termine au chrono", attendre(function() return ws:GetAttribute("Phase") == "Attente" end, 330))
verifier("Alice libérée au lobby", not ra.Anchored and not a:GetAttribute("Cache") and math.abs(ra.CFrame.Position.X) < 50)
verifier("troisième manche enchaînée", attendre(function() return ws:FindFirstChild("Hopital") ~= nil end, 40))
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
