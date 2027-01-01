-- Faux moteur Roblox à temps virtuel : les vrais scripts du jeu tournent image par image, aussi vite que possible.
-- Ne couvre PAS : rendu, sons, tactile, réseau. Cela se vérifie dans le vrai jeu.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local stdio = require("@lune/stdio")
local vraiTask = require("@lune/task")
local T = { erreurs = 0, alertes = {}, recus = {}, sons = {}, ecoutes = {} }
local jeu = roblox.deserializePlace(fs.readFile("Football.rbxlx"))
local ws, Players = jeu:GetService("Workspace"), jeu:GetService("Players")
local Vector3, CFrame, Instance = roblox.Vector3 :: any, roblox.CFrame :: any, roblox.Instance :: any
T.jeu, T.ws, T.Players, T.roblox = jeu, ws, Players, roblox
function T.ecrire(...)
	local t = {}
	for _, v in { ... } do
		table.insert(t, tostring(v))
	end
	stdio.write(table.concat(t, " ") .. "\n")
end
local L0, W0 = 168, 108
local maintenant, file = 1000, {}
function T.horloge()
	return maintenant
end
local annules = {}
local vues = {}
local function reprendre(co, ...)
	if annules[co] then return end
	local ok, err = coroutine.resume(co, ...)
	if not ok and not vues[err] then
		vues[err] = true
		T.erreurs += 1
		T.ecrire("ERREUR", err, debug.traceback(co))
	end
end
local tache = {}
function tache.spawn(f, ...)
	local co = if type(f) == "thread" then f else coroutine.create(f)
	reprendre(co, ...)
	return co
end
function tache.delay(s, f, ...)
	local a = { ... }
	local e = { t = maintenant + (s or 0), f = function() tache.spawn(f, table.unpack(a)) end }
	table.insert(file, e)
	return e
end
function tache.defer(f, ...)
	return tache.delay(0, f, ...)
end
function tache.wait(s)
	local co, debut = coroutine.running(), maintenant
	table.insert(file, { t = maintenant + (s or 0), f = function() reprendre(co, maintenant - debut) end })
	return coroutine.yield()
end
function tache.cancel(e)
	if type(e) == "table" then e.f = function() end elseif type(e) == "thread" then annules[e] = true end
end
T.tache = tache
local function signal()
	local s = { liste = {} }
	function s:Connect(f)
		table.insert(self.liste, f)
		return { Disconnect = function() local i = table.find(self.liste, f) if i then table.remove(self.liste, i) end end }
	end
	s.Once = s.Connect
	function s:Fire(...)
		for _, f in table.clone(self.liste) do tache.spawn(f, ...) end
	end
	return s
end
local signaux = {}
local function signalDe(inst, nom)
	signaux[nom] = signaux[nom] or {}
	for _, e in signaux[nom] do if e.inst == inst then return e.s end end
	local e = { inst = inst, s = signal() }
	table.insert(signaux[nom], e)
	return e.s
end
T.signalDe = signalDe
for _, x in { { "Instance", "AttributeChanged" }, { "Players", "PlayerAdded" }, { "Players", "PlayerRemoving" }, { "Player", "CharacterAdded" }, { "UserInputService", "LastInputTypeChanged" }, { "RemoteEvent", "OnServerEvent" }, { "RemoteEvent", "OnClientEvent" }, { "RunService", "Heartbeat" }, { "RunService", "RenderStepped" }, { "RunService", "PreSimulation" }, { "GuiButton", "Activated" }, { "GuiObject", "InputBegan" }, { "GuiObject", "InputChanged" }, { "GuiObject", "InputEnded" }, { "UserInputService", "InputBegan" }, { "UserInputService", "InputEnded" }, { "UserInputService", "InputChanged" }, { "Humanoid", "Running" }, { "Humanoid", "Died" }, { "DataModel", "Loaded" }, { "Instance", "AncestryChanged" }, { "MarketplaceService", "PromptGamePassPurchaseFinished" } } do
	roblox.implementProperty(x[1], x[2], function(inst) return signalDe(inst, x[2]) end)
end
local function m(classe, nom, f) roblox.implementMethod(classe, nom, f) end
m("Instance", "GetAttributeChangedSignal", function(i, a) return signalDe(i, "attr" .. a) end)
m("Instance", "WaitForChild", function(i, nom)
	local e = i:FindFirstChild(nom)
	if not e then error("WaitForChild : " .. nom .. " absent de " .. i:GetFullName()) end
	return e
end)
m("Sound", "Play", function(s) T.sons[s.Name] = (T.sons[s.Name] or 0) + 1 if T.entendre then T.entendre(s) end end)
m("Sound", "Pause", function() end)
m("Sound", "Stop", function() end)
m("SoundService", "PlayLocalSound", function(_, s) T.sons[s.Name] = (T.sons[s.Name] or 0) + 1 end)
m("TweenService", "Create", function(_, i, _, props) return { Play = function() for c, v in props do i[c] = v end end, Cancel = function() end } end)
-- Manette et langue
T.langue = (require("@lune/process").env.LANGUE or "fr") .. "-fr"
jeu:GetService("UserInputService").GamepadEnabled = false
jeu:GetService("GuiService").MenuIsOpen = false
m("UserInputService", "GetFocusedTextBox", function() return nil end)
m("UserInputService", "GetStringForKeyCode", function() return "" end)
m("UserInputService", "GetImageForKeyCode", function() return "" end)
m("UserInputService", "GetLastInputType", function() return roblox.Enum.UserInputType.Gamepad1 end)
local json = require("@lune/serde")
m("HttpService", "JSONEncode", function(_, v) return json.encode("json", v) end)
m("HttpService", "JSONDecode", function(_, v) return json.decode("json", v) end)
m("Workspace", "GetServerTimeNow", function() return maintenant end)
m("DataModel", "BindToClose", function() end)
m("DataModel", "IsLoaded", function() return true end)
m("RunService", "BindToRenderStep", function(rs, _, _, f) rs.RenderStepped:Connect(f) end)
m("RunService", "IsStudio", function() return true end)
m("PhysicsService", "RegisterCollisionGroup", function() end)
m("PhysicsService", "CollisionGroupSetCollidable", function() end)
m("StarterGui", "SetCoreGuiEnabled", function() end)
m("StarterGui", "SetCore", function() end)
m("ContentProvider", "PreloadAsync", function() end)
m("ReplicatedFirst", "RemoveDefaultLoadingScreen", function() end)
m("PVInstance", "PivotTo", function(o, cf) local r = o:FindFirstChild("HumanoidRootPart") if r then r.CFrame = cf elseif o:IsA("BasePart") then o.CFrame = cf end end)
m("PVInstance", "GetPivot", function(o) return (o:FindFirstChild("HumanoidRootPart") or o).CFrame end)
m("ParticleEmitter", "Emit", function() T.sons.particules = (T.sons.particules or 0) + 1 end)
m("BasePart", "SetNetworkOwner", function() end)
m("MarketplaceService", "PromptGamePassPurchase", function() T.sons.Passe3D = (T.sons.Passe3D or 0) + 1 end)
m("MarketplaceService", "UserOwnsGamePassAsync", function() return false end)
local V3 = Vector3.new
local idFans = string.match(fs.readFile("src/shared/Images.luau"), 'Fans3D = "(%d+)"')
local idTenues = string.match(fs.readFile("src/shared/Images.luau"), 'Tenues = "(%d+)"')
T.faussesPieces = true -- false : simule un chargement raté
-- Import 3D volontairement tourné et à la mauvaise échelle : le jeu doit s'en remettre
local Modele = luau.load(luau.compile(fs.readFile("src/shared/Modele.luau")), { environment = { Vector3 = Vector3 } })()
m("InsertService", "LoadAsset", function(_, id)
	if not T.faussesPieces then error("asset refusé") end
	if tostring(id) == idFans then
		local a, g = Instance.new("Model"), CFrame.new(-9, 2, 6) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(math.pi / 2, 0, 0)
		local l = { RepereO = { V3(0, 0, 0), 0.2 }, RepereX = { V3(12, 0, 0), 0.2 }, RepereY = { V3(0, 12, 0), 0.2 }, RepereZ = { V3(0, 0, 12), 0.2 } }
		for i = 0, 3 do l["Gens" .. i] = { V3(0, 2.8, 0), V3(11.5, 5.6, 2) } l["Couleurs" .. i] = { V3(0, 3.8, 0), V3(11, 3.6, 1.4) } end
		for nom, x in l do
			local p = Instance.new("MeshPart")
			p.Name, p.Size, p.CFrame, p.Parent = nom, (if type(x[2]) == "number" then V3(x[2], x[2], x[2]) else x[2]) * 2.5, g * CFrame.new(x[1] * 2.5), a
		end
		return a
	end
	local a, g = Instance.new("Model"), CFrame.new(4, 5, 6) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	local plus = tostring(id) == idTenues
	for nom, x in Modele.pieces do
		if x.r ~= "" and (x.plus == true) ~= plus then continue end
		local p = Instance.new("MeshPart")
		p.Name, p.Size, p.CFrame, p.Parent = nom, x.t * 2.5, g * CFrame.new(x.c * 2.5), a
	end
	return a
end)
m("Player", "GetNetworkPing", function() return 0.05 end)
local mouvements = {}
m("Humanoid", "Move", function(h, d) mouvements[h] = d end)
m("Humanoid", "ApplyDescription", function() end)
m("Humanoid", "GetAppliedDescription", function() local d = Instance.new("HumanoidDescription") return setmetatable({ GetAccessories = function() return {} end, SetAccessories = function() end }, { __index = d, __newindex = function(_, c, v) d[c] = v end }) end)
T.joueurs = {}
m("Players", "GetPlayers", function() return table.clone(T.joueurs) end)
m("Players", "GetUserThumbnailAsync", function() return "", true end)
T.stockage = {}
local magasin = { GetAsync = function(_, c) return T.stockage[c] end, SetAsync = function(_, c, v) T.stockage[c] = table.clone(v) end }
m("DataStoreService", "GetDataStore", function() return magasin end)
m("RemoteEvent", "FireServer", function(r, ...) r.OnServerEvent:Fire(Players.LocalPlayer, ...) end)
m("RemoteEvent", "FireClient", function(r, j, c, v) table.insert(T.recus, { j.Name, c, v, maintenant }) r.OnClientEvent:Fire(c, v) end)
m("RemoteEvent", "FireAllClients", function(r, c, v)
	if c ~= "Balle" then table.insert(T.recus, { "tous", c, v, maintenant }) end
	r.OnClientEvent:Fire(c, v)
end)
-- Corps R15 : articulations comprises, pour les gestes
local OS = { { "LowerTorso", "HumanoidRootPart", "Root", 0, -1, 0 }, { "UpperTorso", "LowerTorso", "Waist", 0, 0.2, 0 }, { "Head", "UpperTorso", "Neck", 0, 0.8, 0 }, { "RightUpperLeg", "LowerTorso", "RightHip", 0.5, -0.2, 0 }, { "RightLowerLeg", "RightUpperLeg", "RightKnee", 0, -0.4, 0 }, { "RightFoot", "RightLowerLeg", "RightAnkle", 0, -0.5, 0 }, { "LeftUpperLeg", "LowerTorso", "LeftHip", -0.5, -0.2, 0 }, { "LeftLowerLeg", "LeftUpperLeg", "LeftKnee", 0, -0.4, 0 }, { "LeftFoot", "LeftLowerLeg", "LeftAnkle", 0, -0.5, 0 }, { "RightUpperArm", "UpperTorso", "RightShoulder", 1, 0.5, 0 }, { "RightLowerArm", "RightUpperArm", "RightElbow", 0, -0.3, 0 }, { "RightHand", "RightLowerArm", "RightWrist", 0, -0.6, 0 }, { "LeftUpperArm", "UpperTorso", "LeftShoulder", -1, 0.5, 0 }, { "LeftLowerArm", "LeftUpperArm", "LeftElbow", 0, -0.3, 0 } }
local function corps(nom)
	local c = Instance.new("Model")
	c.Name = nom
	local h = Instance.new("Humanoid")
	h.HipHeight, h.Parent = 2, c
	local r = Instance.new("Part")
	r.Name, r.Size, r.CFrame, r.Parent = "HumanoidRootPart", Vector3.new(2, 2, 1), CFrame.new(0, 3, 0), c
	for _, o in OS do
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Parent = o[1], Vector3.new(1, 1, 1), CFrame.new(0, 3, 0), c
		local j = Instance.new("Motor6D")
		j.Name, j.Part0, j.Part1, j.C0, j.Parent = o[3], c:FindFirstChild(o[2]), p, CFrame.new(o[4], o[5], o[6]), p
	end
	return c
end
m("Players", "CreateHumanoidModelFromDescription", function() return corps("Robot") end)
m("Player", "LoadCharacter", function(j)
	if j.Character then j.Character:Destroy() end
	local c = corps(j.Name)
	c.Parent = ws
	j.Character = c
	j.CharacterAdded:Fire(c)
end)
local dateFictive = { year = 2026, month = 12, day = 31, hour = 18, min = 42, sec = 7 }
local cache = {}
function T.executer(script)
	local env = {
		game = jeu, workspace = ws, script = script, task = tache,
		os = setmetatable({ clock = T.horloge, date = function() return dateFictive end }, { __index = os }),
		warn = function(...) table.insert(T.alertes, table.concat({ tostring((...)), tostring((select(2, ...))) }, " ")) T.ecrire("ALERTE", ...) end,
		require = function(x)
			local cle = x:GetFullName()
			if cache[cle] == nil then cache[cle] = T.executer(x) end
			return cache[cle]
		end,
		TweenInfo = { new = function(...) return { ... } end },
	}
	env.Color3 = nil
	for _, nom in { "Vector2", "Vector3", "CFrame", "Color3", "UDim", "UDim2", "Font", "Rect", "Enum", "NumberSequence", "NumberSequenceKeypoint", "ColorSequence", "ColorSequenceKeypoint", "NumberRange", "Instance", "PhysicalProperties" } do
		env[nom] = (roblox :: any)[nom]
	end
	env.typeof = roblox.typeof or typeof
	env.Random = { new = function(g) -- tirage reproductible
		local e = (g or 1) % 2147483647
		local function u() e = e * 48271 % 2147483647 return e / 2147483647 end
		return { NextNumber = function(_, x, y) return (x or 0) + u() * ((y or 1) - (x or 0)) end, NextInteger = function(_, x, y) return x + math.floor(u() * (y - x + 1)) end }
	end }
	return luau.load(luau.compile(script.Source, { optimizationLevel = 2 }), { debugName = script.Name, environment = env })()
end
function T.require(x)
	local cle = x:GetFullName()
	if cache[cle] == nil then cache[cle] = T.executer(x) end
	return cache[cle]
end
function T.lancer(script) tache.spawn(function() T.executer(script) end) end
function T.ajouter(nom, id)
	local j = Instance.new("Player" :: any)
	j.Name, j.UserId, j.DisplayName = nom, id, nom
	j.LocaleId = T.langue
	local pg, sc, mo = Instance.new("Folder"), Instance.new("Folder"), Instance.new("ModuleScript")
	pg.Name, pg.Parent, sc.Name, sc.Parent = "PlayerGui", j, "PlayerScripts", j
	mo.Name, mo.Source, mo.Parent = "PlayerModule", 'local j = script.Parent.Parent return { GetControls = function() return { GetMoveVector = function() return j:GetAttribute("Commande") or Vector3.zero end } end }', sc
	j.Parent = Players
	table.insert(T.joueurs, j)
	Players.PlayerAdded:Fire(j)
	return j
end
local RS = jeu:GetService("RunService")
T.images = 0
-- Avance d'une image
function T.image(dt)
	maintenant += dt
	T.images += 1
	local dus = {}
	for i = #file, 1, -1 do
		if file[i].t <= maintenant then table.insert(dus, table.remove(file, i)) end
	end
	table.sort(dus, function(a, c) return a.t < c.t end)
	for _, e in dus do e.f() end
	RS.RenderStepped:Fire(dt)
	RS.PreSimulation:Fire(dt)
	for h, d in mouvements do
		local c = h.Parent
		local r = c and c.Parent and c:FindFirstChild("HumanoidRootPart")
		if not r then mouvements[h] = nil continue end
		if d.Magnitude > 0.05 then
			local p = r.CFrame.Position + d.Unit * h.WalkSpeed * dt
			p = Vector3.new(math.clamp(p.X, -W0 - 12, W0 + 12), p.Y, math.clamp(p.Z, -L0 - 17, L0 + 17))
			r.CFrame = CFrame.lookAt(p, p + d.Unit)
		end
	end
	RS.Heartbeat:Fire(dt)
	if T.suivre then T.suivre() end
end
local reel = os.clock()
function T.avancer(s, cond, dt)
	local fin = maintenant + s
	while maintenant < fin do
		if cond and cond() then return true end
		T.image(dt or 1 / 30)
		if T.images % 300 == 0 then vraiTask.wait() end
	end
	return if cond then cond() else true
end
function T.duree() return os.clock() - reel end
T.echecs = 0
function T.verifier(nom, ok)
	T.ecrire((if ok then "  ok     " else "  ÉCHEC  ") .. nom)
	if not ok then T.echecs += 1 end
end
return T
