--[[
	Faux Roblox pour exécuter les VRAIS scripts du jeu hors de Studio (avec Lune) :
	  - arbre d'instances, attributs, signaux, services ; chaque propriété est contrôlée avec la base officielle
	    des classes Roblox (nom inconnu ou mauvais type = erreur, comme dans le moteur)
	  - horloge virtuelle : un match de 5 minutes se joue en quelques secondes
	  - physique très simple : sol, gravité, rebonds, murs, buts, course des personnages
	  - messages réseau et sauvegardes contrôlés (types interdits = erreur)
	Ce que ça ne remplace pas : le vrai moteur (collisions, animations, rendu, interface à l'écran, réseau réel).
]]

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rbx = require("@lune/roblox")

local db = rbx.getReflectionDatabase()
local V3, CF = rbx.Vector3, rbx.CFrame

local Sim = { now = 0, errors = {}, warnings = {}, log = {}, quiet = true }
local REAL_START = os.time()

local realTypeof = typeof
local function simTypeof(value)
	if type(value) == "table" then
		local mt = getmetatable(value)
		if type(mt) == "table" and mt.__simtype then
			return mt.__simtype
		end
	end
	return realTypeof(value)
end
Sim.typeof = simTypeof

---------------------------------------------------------------- Ordonnanceur

local queue = {} -- { at, seq, thread, args }
local sequence = 0

local function report(thread, err)
	local text = tostring(err) .. "\n" .. debug.traceback(thread)
	local key = string.match(tostring(err), "^[^\n]*") or tostring(err)
	if not Sim.errors[key] then
		Sim.errors[key] = { count = 0, text = text }
	end
	Sim.errors[key].count += 1
end

local function resume(thread, ...)
	if coroutine.status(thread) ~= "suspended" then
		return
	end
	local ok, err = coroutine.resume(thread, ...)
	if not ok then
		report(thread, err)
	end
end

local function schedule(delay, thread, ...)
	sequence += 1
	table.insert(
		queue,
		{ at = Sim.now + math.max(delay or 0, 0), seq = sequence, thread = thread, args = table.pack(...) }
	)
	return thread
end

local function toThread(fn)
	return type(fn) == "thread" and fn or coroutine.create(fn)
end

local cancelled = setmetatable({}, { __mode = "k" })
local task = {
	spawn = function(fn, ...)
		local thread = toThread(fn)
		resume(thread, ...)
		return thread
	end,
	defer = function(fn, ...)
		return schedule(0, toThread(fn), ...)
	end,
	delay = function(seconds, fn, ...)
		return schedule(seconds, toThread(fn), ...)
	end,
	wait = function(seconds)
		local start = Sim.now
		schedule(math.max(seconds or 0, 1 / 60), coroutine.running())
		coroutine.yield()
		return Sim.now - start
	end,
	cancel = function(thread)
		cancelled[thread] = true
		pcall(coroutine.close, thread)
	end,
}
Sim.task = task

local function runQueue()
	-- Tout ce qui est dû, dans l'ordre ; ce qui est ajouté pendant ce temps attend le tour suivant
	for _ = 1, 50 do
		local due, rest = {}, {}
		for _, item in queue do
			table.insert(item.at <= Sim.now + 1e-9 and due or rest, item)
		end
		if #due == 0 then
			return
		end
		queue = rest
		table.sort(due, function(a, b)
			if a.at == b.at then
				return a.seq < b.seq
			end
			return a.at < b.at
		end)
		for _, item in due do
			if not cancelled[item.thread] then
				resume(item.thread, table.unpack(item.args, 1, item.args.n))
			end
		end
	end
end

---------------------------------------------------------------- Signaux

local Signal = { __simtype = "RBXScriptSignal" }
Signal.__index = Signal
local function newSignal()
	return setmetatable({ handlers = {} }, Signal)
end
local Connection = { __simtype = "RBXScriptConnection" }
Connection.__index = Connection
function Connection:Disconnect()
	self.Connected = false
	local index = table.find(self.signal.handlers, self)
	if index then
		table.remove(self.signal.handlers, index)
	end
end
function Signal:Connect(fn)
	assert(type(fn) == "function", "Connect attend une fonction")
	local connection = setmetatable({ signal = self, fn = fn, Connected = true }, Connection)
	table.insert(self.handlers, connection)
	return connection
end
function Signal:Once(fn)
	local connection
	connection = self:Connect(function(...)
		connection:Disconnect()
		fn(...)
	end)
	return connection
end
function Signal:Wait()
	local thread = coroutine.running()
	self:Once(function(...)
		resume(thread, ...)
	end)
	return coroutine.yield()
end
function Signal:Fire(...)
	for _, connection in table.clone(self.handlers) do
		if connection.Connected then
			resume(coroutine.create(connection.fn), ...)
		end
	end
end

---------------------------------------------------------------- Classes

local classInfo = {}
local function getClass(name)
	local info = classInfo[name]
	if info == nil then
		local class = db:GetClass(name)
		if not class then
			classInfo[name] = false
			return false
		end
		info = { name = name, properties = {}, defaults = {}, ancestors = {} }
		local current = class
		while current do
			info.ancestors[current.Name] = true
			for property, details in current.Properties do
				info.properties[property] = info.properties[property] or details
			end
			current = current.Superclass and db:GetClass(current.Superclass) or nil
		end
		for property, value in class.DefaultProperties do
			info.defaults[property] = value
		end
		classInfo[name] = info
	end
	return info
end

-- Propriétés réelles absentes (ou en lecture seule) de la base fournie avec Lune
local EXTRA_DEFAULTS = {
	MarketplaceService = { ProcessReceipt = function() end }, -- remplacée par ShopManager dès qu'un produit existe
	BasePart = {
		CFrame = CF.new(),
		Position = V3.zero,
		AssemblyLinearVelocity = V3.zero,
		AssemblyAngularVelocity = V3.zero,
		AssemblyMass = 5,
		LocalTransparencyModifier = 0,
	},
	Humanoid = { MoveDirection = V3.zero, Health = 100, MaxHealth = 100 },
	Sound = { IsPlaying = false, IsLoaded = true, TimePosition = 0, TimeLength = 5 },
	Motor6D = { Transform = CF.new() },
	Workspace = { Gravity = 196.2 },
	GuiObject = { AbsoluteSize = rbx.Vector2.new(1280, 720), AbsolutePosition = rbx.Vector2.new(0, 0) },
	ScreenGui = { AbsoluteSize = rbx.Vector2.new(1280, 720) },
	Camera = { ViewportSize = rbx.Vector2.new(1280, 720), CFrame = CF.new() },
	UIListLayout = { AbsoluteContentSize = rbx.Vector2.new(100, 100) },
	UIGridLayout = { AbsoluteContentSize = rbx.Vector2.new(100, 100) },
	Player = { UserId = 0, DisplayName = "", MembershipType = rbx.Enum.MembershipType.None },
}

local EVENTS = {}
for name in
	string.gmatch(
		[[AncestryChanged Changed ChildAdded ChildRemoved DescendantAdded DescendantRemoving Destroying AttributeChanged
		Touched TouchEnded Died StateChanged Heartbeat RenderStepped Stepped PreRender PreSimulation PostSimulation
		OnServerEvent OnClientEvent Event PlayerAdded PlayerRemoving CharacterAdded CharacterRemoving
		CharacterAppearanceLoaded Activated MouseEnter MouseLeave MouseButton1Down MouseButton1Up InputBegan InputChanged
		InputEnded Completed Ended TeleportInitFailed PromptProductPurchaseFinished FocusLost Focused LastInputTypeChanged
		SelectionGained SelectionLost WindowFocused WindowFocusReleased Triggered]],
		"%S+"
	)
do
	EVENTS[name] = true
end

---------------------------------------------------------------- Instances

local Instance = {
	__simtype = "Instance",
	__tostring = function(self)
		return rawget(self, "_props").Name
	end,
}
local Methods = {} -- [classe] = { [méthode] = fonction }
local tags = {}
local rootParts = {} -- [HumanoidRootPart] = personnage
Sim.balls = {}

local function raw(instance)
	return rawget(instance, "_props")
end

local function signal(instance, name)
	local signals = rawget(instance, "_signals")
	if not signals[name] then
		signals[name] = newSignal()
	end
	return signals[name]
end
local function fire(instance, name, ...)
	local existing = rawget(instance, "_signals")[name]
	if existing then
		existing:Fire(...)
	end
end
Sim.fire = fire

local function isA(instance, class)
	return rawget(instance, "_info").ancestors[class] == true
end

local function findMethod(instance, name)
	local info = rawget(instance, "_info")
	local cached = info.methods and info.methods[name]
	if cached ~= nil then
		return cached
	end
	info.methods = info.methods or {}
	local found = false
	for class, list in Methods do
		if list[name] and (class == "Instance" or info.ancestors[class]) then
			found = list[name]
			if class ~= "Instance" then
				break
			end
		end
	end
	info.methods[name] = found
	return found
end

local function defaultOf(info, name)
	local value = info.defaults[name]
	if value ~= nil then
		return value
	end
	for class, list in EXTRA_DEFAULTS do
		if info.ancestors[class] and list[name] ~= nil then
			return list[name]
		end
	end
	return nil
end

local function hasProperty(info, name)
	if info.properties[name] or info.defaults[name] ~= nil then
		return true
	end
	for class, list in EXTRA_DEFAULTS do
		if info.ancestors[class] and list[name] ~= nil then
			return true
		end
	end
	return false
end

local function childNamed(instance, name)
	for _, child in rawget(instance, "_children") do
		if raw(child).Name == name then
			return child
		end
	end
	return nil
end

-- Membre d'un personnage : sa position suit le bassin
local function cframeOf(part)
	local props = raw(part)
	local link = rawget(part, "_link")
	if link and link.root ~= part then
		return raw(link.root).CFrame * link.offset
	end
	return props.CFrame or CF.new()
end

local DERIVED = {
	Position = function(part)
		return cframeOf(part).Position
	end,
	CFrame = cframeOf,
	AssemblyLinearVelocity = function(part)
		local link = rawget(part, "_link")
		return raw(link and link.root or part).AssemblyLinearVelocity or V3.zero
	end,
}

Instance.__index = function(self, key)
	local info = rawget(self, "_info")
	if key == "Parent" then
		return rawget(self, "_parent")
	elseif key == "ClassName" then
		return info.name
	end
	local props = raw(self)
	if info.isPart and DERIVED[key] then
		return DERIVED[key](self)
	end
	local value = props[key]
	if value ~= nil then
		return value
	end
	local method = findMethod(self, key)
	if method then
		return method
	end
	if hasProperty(info, key) then
		return defaultOf(info, key)
	end
	if EVENTS[key] then
		return signal(self, key)
	end
	local child = childNamed(self, key)
	if child then
		return child
	end
	error(string.format('%s is not a valid member of %s "%s"', tostring(key), info.name, props.Name), 2)
end

local function descend(instance, callback)
	for _, child in table.clone(rawget(instance, "_children")) do
		callback(child)
		descend(child, callback)
	end
end

-- Un membre suit le bassin de son personnage, une pièce soudée suit la pièce qui la porte
local function link(part, root)
	local offset = raw(root).CFrame:ToObjectSpace(cframeOf(part))
	rawset(part, "_link", { root = root, offset = offset })
end
local function registerCharacter(model)
	local root = childNamed(model, "HumanoidRootPart")
	if not root or rawget(root, "_link") then
		return
	end
	link(root, root)
	rootParts[root] = model
	for _, child in rawget(model, "_children") do
		if rawget(child, "_info").isPart and child ~= root then
			link(child, root)
		end
	end
end
local function registerWeld(weld)
	local a, b = raw(weld).Part0, raw(weld).Part1
	local la, lb = a and rawget(a, "_link"), b and rawget(b, "_link")
	if la and b and not lb then
		link(b, la.root)
	elseif lb and a and not la then
		link(a, lb.root)
	end
end

local function setParent(self, parent)
	local old = rawget(self, "_parent")
	if old == parent then
		return
	end
	if rawget(self, "_destroyed") and parent ~= nil then
		error("The Parent property of " .. raw(self).Name .. " is locked", 3)
	end
	if parent ~= nil and simTypeof(parent) ~= "Instance" then
		error("invalid argument #3 (Instance expected, got " .. simTypeof(parent) .. ")", 3)
	end
	if old then
		local children = rawget(old, "_children")
		table.remove(children, table.find(children, self) :: number)
		fire(old, "ChildRemoved", self)
	end
	rawset(self, "_parent", parent)
	if parent then
		table.insert(rawget(parent, "_children"), self)
		fire(parent, "ChildAdded", self)
		local ancestor = parent
		while ancestor do
			local signals = rawget(ancestor, "_signals")
			if signals.DescendantAdded then
				signals.DescendantAdded:Fire(self)
				descend(self, function(child)
					signals.DescendantAdded:Fire(child)
				end)
			end
			ancestor = rawget(ancestor, "_parent")
		end
	end
	if parent and rawget(self, "_info").name == "Humanoid" then
		registerCharacter(parent)
	elseif parent and rawget(self, "_info").name == "WeldConstraint" then
		registerWeld(self)
	end
	fire(self, "AncestryChanged", self, parent)
	fire(self, "P:Parent")
end

local function sameKind(a, b)
	local ta, tb = simTypeof(a), simTypeof(b)
	return ta == tb or (tb == "Instance" and a == nil)
end

local function moveModelRoot(part, cframe)
	raw(part).CFrame = cframe
end

Instance.__newindex = function(self, key, value)
	if key == "Parent" then
		setParent(self, value)
		return
	end
	local info = rawget(self, "_info")
	local props = raw(self)
	if not hasProperty(info, key) then
		error(string.format('%s is not a valid member of %s "%s"', tostring(key), info.name, props.Name), 2)
	end
	local default = defaultOf(info, key)
	if value ~= nil and default ~= nil and not sameKind(value, default) then
		local kind = simTypeof(default)
		local soft = kind == "string" and type(value) == "number"
			or kind == "Font" and simTypeof(value) == "EnumItem"
			or kind == "EnumItem"
			or kind == "Content"
		if not soft then
			error(string.format("Unable to assign property %s. %s expected, got %s", key, kind, simTypeof(value)), 2)
		end
	end
	if value == nil and default ~= nil and simTypeof(default) ~= "Instance" then
		error(string.format("Unable to assign property %s. %s expected, got nil", key, simTypeof(default)), 2)
	end
	if type(value) == "number" and value ~= value then
		error("NaN dans " .. key, 2)
	end
	if simTypeof(value) == "Vector3" and value.X ~= value.X then
		error("NaN dans " .. key, 2)
	end
	if info.isPart then
		local link = rawget(self, "_link")
		local target = link and link.root or self
		if key == "Position" then
			value = CF.new(value) * (cframeOf(self) - cframeOf(self).Position)
			key = "CFrame"
		end
		if key == "CFrame" and target ~= self then
			raw(target).CFrame = value * link.offset:Inverse()
			return
		end
		if key == "AssemblyLinearVelocity" then
			raw(target)[key] = value
			return
		end
	end
	local old = props[key]
	if old == nil then
		old = default
	end
	props[key] = value
	if old ~= value then
		fire(self, "P:" .. key)
		fire(self, "Changed", key)
		if key == "Playing" and info.name == "Sound" then
			props.IsPlaying = value
		end
	end
end

local function create(class, name)
	local info = getClass(class)
	if not info then
		error(string.format('Unable to create an Instance of type "%s"', tostring(class)), 3)
	end
	if info.isPart == nil then
		info.isPart = info.ancestors.BasePart == true
	end
	local instance = setmetatable({
		_info = info,
		_props = { Name = name or class },
		_children = {},
		_signals = {},
		_attributes = {},
	}, Instance)
	if class == "Player" then
		raw(instance).Neutral = true
	end
	return instance
end
Sim.create = create

local function define(class, list)
	Methods[class] = Methods[class] or {}
	for name, fn in list do
		Methods[class][name] = fn
	end
end

local ATTRIBUTE_TYPES = {}
for name in
	string.gmatch(
		"string boolean number UDim UDim2 BrickColor Color3 Vector2 Vector3 CFrame NumberSequence ColorSequence NumberRange Rect Font EnumItem",
		"%S+"
	)
do
	ATTRIBUTE_TYPES[name] = true
end

define("Instance", {
	GetAttribute = function(self, name)
		return rawget(self, "_attributes")[name]
	end,
	GetAttributes = function(self)
		return table.clone(rawget(self, "_attributes"))
	end,
	SetAttribute = function(self, name, value)
		assert(
			type(name) == "string" and string.match(name, "^[%w_]+$") and #name <= 100,
			"nom d'attribut invalide : " .. tostring(name)
		)
		if value ~= nil and not ATTRIBUTE_TYPES[simTypeof(value)] then
			error(simTypeof(value) .. " is not a supported attribute type (" .. name .. ")", 2)
		end
		local attributes = rawget(self, "_attributes")
		if attributes[name] ~= value then
			attributes[name] = value
			fire(self, "A:" .. name)
			fire(self, "AttributeChanged", name)
		end
	end,
	GetAttributeChangedSignal = function(self, name)
		return signal(self, "A:" .. name)
	end,
	GetPropertyChangedSignal = function(self, name)
		if name ~= "Parent" and not hasProperty(rawget(self, "_info"), name) then
			error(name .. " is not a valid property name.", 2)
		end
		return signal(self, "P:" .. name)
	end,
	FindFirstChild = function(self, name, recursive)
		assert(type(name) == "string", "FindFirstChild attend un nom")
		local found = childNamed(self, name)
		if not found and recursive then
			descend(self, function(child)
				if not found and raw(child).Name == name then
					found = child
				end
			end)
		end
		return found
	end,
	WaitForChild = function(self, name, timeout)
		assert(type(name) == "string", "WaitForChild attend un nom")
		local start = Sim.now
		while true do
			local child = childNamed(self, name)
			if child then
				return child
			end
			if Sim.now - start >= (timeout or 40) then
				if not timeout then
					error("Infinite yield possible on '" .. raw(self).Name .. ':WaitForChild("' .. name .. "\")'", 2)
				end
				return nil
			end
			task.wait(1 / 30)
		end
	end,
	FindFirstChildOfClass = function(self, class)
		for _, child in rawget(self, "_children") do
			if rawget(child, "_info").name == class then
				return child
			end
		end
		return nil
	end,
	FindFirstChildWhichIsA = function(self, class)
		for _, child in rawget(self, "_children") do
			if isA(child, class) then
				return child
			end
		end
		return nil
	end,
	FindFirstAncestorOfClass = function(self, class)
		local current = rawget(self, "_parent")
		while current do
			if rawget(current, "_info").name == class then
				return current
			end
			current = rawget(current, "_parent")
		end
		return nil
	end,
	IsA = function(self, class)
		return isA(self, class)
	end,
	IsDescendantOf = function(self, ancestor)
		local current = rawget(self, "_parent")
		while current do
			if current == ancestor then
				return true
			end
			current = rawget(current, "_parent")
		end
		return false
	end,
	GetChildren = function(self)
		return table.clone(rawget(self, "_children"))
	end,
	GetDescendants = function(self)
		local list = {}
		descend(self, function(child)
			table.insert(list, child)
		end)
		return list
	end,
	GetFullName = function(self)
		local parent = rawget(self, "_parent")
		return (parent and parent:GetFullName() .. "." or "") .. raw(self).Name
	end,
	ClearAllChildren = function(self)
		for _, child in table.clone(rawget(self, "_children")) do
			child:Destroy()
		end
	end,
	Destroy = function(self)
		if rawget(self, "_destroyed") then
			return
		end
		fire(self, "Destroying")
		for _, child in table.clone(rawget(self, "_children")) do
			child:Destroy()
		end
		setParent(self, nil)
		rawset(self, "_destroyed", true)
		rootParts[self] = nil
		Sim.balls[self] = nil
		for _, list in tags do
			list[self] = nil
		end
		for _, existing in rawget(self, "_signals") do
			table.clear(existing.handlers)
		end
	end,
	Clone = function(self)
		local copies = {}
		local function copy(source)
			local clone = create(rawget(source, "_info").name)
			for key, value in raw(source) do
				raw(clone)[key] = value
			end
			rawset(clone, "_attributes", table.clone(rawget(source, "_attributes")))
			copies[source] = clone
			for _, child in rawget(source, "_children") do
				setParent(copy(child), clone)
			end
			return clone
		end
		local clone = copy(self)
		for source, target in copies do
			local link = rawget(source, "_link")
			if link and copies[link.root] then
				rawset(target, "_link", { root = copies[link.root], offset = link.offset })
				if target == copies[link.root] then
					rootParts[target] = rawget(target, "_parent")
				end
			end
			for key, value in raw(target) do
				if copies[value] then
					raw(target)[key] = copies[value]
				end
			end
		end
		return clone
	end,
	AddTag = function(self, tag)
		tags[tag] = tags[tag] or {}
		tags[tag][self] = true
	end,
	HasTag = function(self, tag)
		return tags[tag] ~= nil and tags[tag][self] == true
	end,
})

define("BasePart", {
	SetNetworkOwner = function(self, owner)
		if owner ~= nil and simTypeof(owner) ~= "Instance" then
			error("Unable to cast " .. simTypeof(owner) .. " to Instance", 2)
		end
		if self.Anchored then
			error("Network Ownership API cannot be called on Anchored parts or parts welded to Anchored parts.", 2)
		end
	end,
})
define("PVInstance", {
	PivotTo = function(self, cframe)
		assert(simTypeof(cframe) == "CFrame", "PivotTo attend un CFrame")
		if isA(self, "BasePart") then
			self.CFrame = cframe
			return
		end
		local pivot = self:GetPivot()
		local seen = {}
		descend(self, function(child)
			if rawget(child, "_info").isPart then
				local link = rawget(child, "_link")
				local target = link and link.root or child
				if not seen[target] then
					seen[target] = true
					raw(target).CFrame = cframe * pivot:Inverse() * (raw(target).CFrame or CF.new())
				end
			end
		end)
	end,
	GetPivot = function(self)
		if isA(self, "BasePart") then
			return self.CFrame
		end
		local root = childNamed(self, "HumanoidRootPart") or self.PrimaryPart
		if root then
			return root.CFrame
		end
		local first = nil
		descend(self, function(child)
			first = first or (rawget(child, "_info").isPart and child)
		end)
		return first and first.CFrame or CF.new()
	end,
})
define("Model", {
	MoveTo = function(self, position)
		self:PivotTo(CF.new(position))
	end,
	ScaleTo = function() end,
	GetExtentsSize = function()
		return V3.new(4, 6, 2)
	end,
	GetBoundingBox = function(self)
		return self:GetPivot(), V3.new(4, 6, 2)
	end,
})
define("Humanoid", {
	Move = function(self, direction)
		assert(simTypeof(direction) == "Vector3", "Move attend un Vector3")
		raw(self).MoveDirection = direction.Magnitude > 1 and direction.Unit or direction
		raw(self)._goal = nil
	end,
	MoveTo = function(self, position)
		raw(self)._goal = position
	end,
	ChangeState = function(self, state)
		raw(self)._state = state
	end,
	GetState = function(self)
		return raw(self)._state or rbx.Enum.HumanoidStateType.Running
	end,
	SetStateEnabled = function() end,
	LoadAnimation = function(self, animation)
		return create("AnimationTrack", animation.Name)
	end,
	GetAppliedDescription = function()
		return create("HumanoidDescription")
	end,
})
define("Animator", {
	LoadAnimation = function(self, animation)
		assert(animation.AnimationId ~= "", "Animation sans identifiant")
		return create("AnimationTrack", animation.Name)
	end,
})
define("AnimationTrack", {
	Play = function(self)
		raw(self).IsPlaying = true
	end,
	Stop = function(self)
		raw(self).IsPlaying = false
	end,
	AdjustSpeed = function(_, speed)
		assert(type(speed) == "number")
	end,
	AdjustWeight = function() end,
})
define("Sound", {
	Play = function(self)
		raw(self).IsPlaying = true
		if not self.Looped then
			task.delay(2, function()
				if not rawget(self, "_destroyed") then
					raw(self).IsPlaying = false
					fire(self, "Ended", self.SoundId)
				end
			end)
		end
	end,
	Stop = function(self)
		raw(self).IsPlaying = false
	end,
	Pause = function(self)
		raw(self).IsPlaying = false
	end,
	Resume = function(self)
		raw(self).IsPlaying = true
	end,
})
define("ParticleEmitter", {
	Emit = function(_, count)
		assert(count == nil or type(count) == "number", "Emit attend un nombre")
	end,
	Clear = function() end,
})
define("Trail", { Clear = function() end })
define("Team", {
	GetPlayers = function(self)
		local list = {}
		for _, player in Sim.services.Players:GetPlayers() do
			if player.Team == self then
				table.insert(list, player)
			end
		end
		return list
	end,
})

---------------------------------------------------------------- Réseau : types autorisés, copie des tables

local function checkNetwork(value, path, seen)
	local kind = simTypeof(value)
	if kind == "function" or kind == "thread" then
		error("Valeur non transmissible (" .. kind .. ") dans " .. path, 0)
	end
	if kind ~= "table" then
		return value
	end
	seen = seen or {}
	if seen[value] then
		error("Table cyclique dans " .. path, 0)
	end
	seen[value] = true
	if getmetatable(value) ~= nil then
		error("Table avec métatable (objet) dans " .. path, 0)
	end
	local copy, strings, numbers = {}, 0, 0
	for key, item in value do
		if type(key) == "number" then
			numbers += 1
		elseif type(key) == "string" then
			strings += 1
		else
			error("Clé " .. simTypeof(key) .. " dans " .. path, 0)
		end
		copy[key] = checkNetwork(item, path .. "." .. tostring(key), seen)
	end
	if strings > 0 and numbers > 0 then
		error("Table mixte (clés texte et nombres) dans " .. path, 0)
	end
	if numbers > 0 and #value ~= numbers then
		error("Liste à trous dans " .. path, 0)
	end
	seen[value] = nil
	return copy
end

local function checkStored(value, path)
	checkNetwork(value, path)
	local function walk(item, where)
		local kind = simTypeof(item)
		if kind == "table" then
			for key, child in item do
				walk(child, where .. "." .. tostring(key))
			end
		elseif kind ~= "string" and kind ~= "number" and kind ~= "boolean" then
			error("Valeur non sauvegardable (" .. kind .. ") : " .. where, 0)
		elseif kind == "number" and (item ~= item or math.abs(item) == math.huge) then
			error("Nombre non sauvegardable : " .. where, 0)
		end
	end
	if value ~= nil then
		walk(value, path)
	end
end
local function deepCopy(value)
	if type(value) ~= "table" or getmetatable(value) then
		return value
	end
	local copy = {}
	for key, item in value do
		copy[key] = deepCopy(item)
	end
	return copy
end

Sim.sent = {} -- [nom du RemoteEvent] = nombre
local function packArgs(name, ...)
	local args = table.pack(...)
	for index = 1, args.n do
		args[index] = checkNetwork(args[index], name .. "#" .. index)
	end
	Sim.sent[name] = (Sim.sent[name] or 0) + 1
	return args
end
define("RemoteEvent", {
	FireServer = function(self, ...)
		local args = packArgs(raw(self).Name, ...)
		local player = Sim.currentClient
		assert(player, "FireServer hors d'un client")
		fire(self, "OnServerEvent", player, table.unpack(args, 1, args.n))
	end,
	FireClient = function(self, player, ...)
		if simTypeof(player) ~= "Instance" or not isA(player, "Player") then
			error("FireClient: player argument must be a Player object", 2)
		end
		local args = packArgs(raw(self).Name, ...)
		if Sim.onClientMessage then
			Sim.onClientMessage(player, raw(self).Name, table.unpack(args, 1, args.n))
		end
		local client = Sim.clients[player]
		if client then
			client.fire(self, table.unpack(args, 1, args.n))
		end
	end,
	FireAllClients = function(self, ...)
		for _, player in Sim.services.Players:GetPlayers() do
			self:FireClient(player, ...)
		end
	end,
})
define("BindableEvent", {
	Fire = function(self, ...)
		fire(self, "Event", ...)
	end,
})

---------------------------------------------------------------- Personnages

define("Player", {
	Move = function(self, direction)
		assert(simTypeof(direction) == "Vector3", "Move attend un Vector3")
		local character = self.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			raw(humanoid).MoveDirection = direction.Magnitude > 1 and direction.Unit or direction
		end
	end,
	LoadCharacter = function(self)
		local old = raw(self).Character
		if old then
			fire(self, "CharacterRemoving", old)
			old:Destroy()
		end
		local starter = Sim.services.StarterPlayer:FindFirstChild("StarterCharacter")
		local model = assert(starter, "StarterCharacter absent"):Clone()
		raw(model).Name = raw(self).Name
		raw(self).Character = model
		local spawn = Sim.spawnFor and Sim.spawnFor(self) or V3.new(0, 4, 0)
		model:PivotTo(CF.new(spawn))
		setParent(model, Sim.services.Workspace)
		fire(self, "CharacterAdded", model)
		task.delay(0.3, function()
			if not rawget(model, "_destroyed") then
				fire(self, "CharacterAppearanceLoaded", model)
			end
		end)
	end,
	Kick = function(self, reason)
		table.insert(Sim.log, "KICK " .. raw(self).Name .. " : " .. tostring(reason))
		Sim.removePlayer(self)
	end,
	GetFriendsAsync = function()
		return {
			GetCurrentPage = function()
				return {}
			end,
			IsFinished = true,
		}
	end,
	IsFriendsWith = function()
		return false
	end,
	GetNetworkPing = function()
		return 0.05
	end,
	IsInGroup = function()
		return false
	end,
})

---------------------------------------------------------------- Services

local services = {}
Sim.services = services
local game = create("DataModel", "Game")
raw(game).PlaceId, raw(game).GameId, raw(game).JobId = 1, 1, "job-1"
raw(game).PrivateServerId, raw(game).PrivateServerOwnerId = "", 0
Sim.game = game
Sim.clients = {}
Sim.studio = true

local function service(name, class)
	local instance = create(class or name, name)
	setParent(instance, game)
	services[name] = instance
	return instance
end
for _, name in
	{
		"Workspace",
		"Players",
		"Lighting",
		"ReplicatedStorage",
		"ServerScriptService",
		"StarterPlayer",
		"StarterGui",
		"Teams",
		"SoundService",
		"CollectionService",
		"GeometryService",
		"PhysicsService",
		"DataStoreService",
		"MemoryStoreService",
		"TeleportService",
		"MarketplaceService",
		"TweenService",
		"Debris",
		"UserInputService",
		"ContextActionService",
		"GuiService",
		"HttpService",
		"TextService",
		"UserService",
		"ContentProvider",
		"HapticService",
		"PolicyService",
		"RunService",
	}
do
	service(name)
end
setParent(create("Terrain", "Terrain"), services.Workspace)
raw(services.Workspace).Terrain = services.Workspace:FindFirstChild("Terrain")
local camera = create("Camera", "Camera")
setParent(camera, services.Workspace)
raw(services.Workspace).CurrentCamera = camera

Sim.closers = {}
define("DataModel", {
	GetService = function(_, name)
		if name == "RunService" then
			return Sim.runService()
		end
		return services[name] or error("Service inconnu du simulateur : " .. tostring(name), 2)
	end,
	BindToClose = function(_, fn)
		table.insert(Sim.closers, fn)
	end,
	IsLoaded = function()
		return true
	end,
})
define("Workspace", {
	GetServerTimeNow = function()
		return REAL_START + Sim.now
	end,
	Raycast = function(_, from, direction)
		assert(simTypeof(from) == "Vector3" and simTypeof(direction) == "Vector3", "Raycast : arguments")
		local ground = Sim.groundY()
		if direction.Y < 0 and from.Y > ground and from.Y + direction.Y <= ground then
			local t = (from.Y - ground) / -direction.Y
			return {
				Instance = Sim.groundPart,
				Position = from + direction * t,
				Normal = V3.yAxis,
				Distance = 1,
				Material = rbx.Enum.Material.Grass,
			}
		end
		return nil
	end,
	BulkMoveTo = function(_, parts, cframes)
		assert(#parts == #cframes, "BulkMoveTo")
	end,
	GetPartBoundsInRadius = function()
		return {}
	end,
})
Sim.groundPart = create("Part", "Pelouse")
local players = {}
define("Players", {
	GetPlayers = function()
		return table.clone(players)
	end,
	GetPlayerByUserId = function(_, id)
		assert(type(id) == "number", "GetPlayerByUserId attend un nombre")
		for _, player in players do
			if raw(player).UserId == id then
				return player
			end
		end
		return nil
	end,
	GetPlayerFromCharacter = function(_, model)
		for _, player in players do
			if model and raw(player).Character == model then
				return player
			end
		end
		return nil
	end,
	GetNameFromUserIdAsync = function(_, id)
		return "Joueur" .. id
	end,
	GetUserIdFromNameAsync = function(_, name)
		for _, player in players do
			if string.lower(raw(player).Name) == string.lower(name) then
				return raw(player).UserId
			end
		end
		local id = string.match(name, "^Joueur(%d+)$")
		if id then
			return tonumber(id)
		end
		error("Players:GetUserIdFromNameAsync() failed: Unknown user")
	end,
	GetHumanoidDescriptionFromUserId = function()
		return create("HumanoidDescription")
	end,
	GetUserThumbnailAsync = function()
		return "rbxassetid://0", true
	end,
})
raw(services.Players).MaxPlayers = 10
define("GeometryService", {
	UnionAsync = function(_, main, parts, options)
		assert(isA(main, "BasePart") and #parts > 0 and type(options) == "table", "UnionAsync")
		task.wait(0.1)
		-- Encombrement réel des pièces (coins de chaque bloc)
		local low, high = V3.one * math.huge, V3.one * -math.huge
		local solids = { main }
		for _, part in parts do
			assert(isA(part, "Part"), "UnionAsync : pièces simples seulement")
			table.insert(solids, part)
		end
		for _, part in solids do
			local round = part.Shape.Name == "Ball"
			for i = 0, 7 do
				local corner = V3.new(i % 2 - 0.5, i // 2 % 2 - 0.5, i // 4 - 0.5) * part.Size
				local p = round and part.Position + corner or (part.CFrame * CF.new(corner)).Position
				low, high = low:Min(p), high:Max(p)
			end
		end
		local union = create("UnionOperation", "Union")
		raw(union).Size = high - low
		raw(union).CFrame = main.CFrame
		return { union }
	end,
})
define("CollectionService", {
	GetTagged = function(_, tag)
		local list = {}
		for instance in tags[tag] or {} do
			table.insert(list, instance)
		end
		return list
	end,
	AddTag = function(_, instance, tag)
		instance:AddTag(tag)
	end,
	HasTag = function(_, instance, tag)
		return instance:HasTag(tag)
	end,
	GetInstanceAddedSignal = function(self, tag)
		return signal(self, "TagAdded:" .. tag)
	end,
	GetInstanceRemovedSignal = function(self, tag)
		return signal(self, "TagRemoved:" .. tag)
	end,
})
define("PhysicsService", { RegisterCollisionGroup = function() end, CollisionGroupSetCollidable = function() end })
define("Debris", {
	AddItem = function(_, instance, seconds)
		assert(simTypeof(instance) == "Instance", "Debris:AddItem attend une Instance")
		task.delay(seconds or 10, function()
			instance:Destroy()
		end)
	end,
})
define("TweenService", {
	Create = function(_, instance, info, goals)
		assert(info and info.Time, "TweenInfo manquant")
		for key, value in goals do
			local current = instance[key]
			if current ~= nil and simTypeof(current) ~= simTypeof(value) then
				error("TweenService:Create property named '" .. key .. "' : type " .. simTypeof(value), 2)
			end
		end
		local tween = create("Tween", "Tween")
		rawset(tween, "_run", function()
			task.delay(info.Time + (info.DelayTime or 0), function()
				if not rawget(instance, "_destroyed") then
					for key, value in goals do
						instance[key] = value
					end
				end
				fire(tween, "Completed", rbx.Enum.PlaybackState.Completed)
			end)
		end)
		return tween
	end,
	GetValue = function(_, alpha)
		return alpha
	end,
})
define("TweenBase", {
	Play = function(self)
		rawget(self, "_run")()
	end,
	Cancel = function() end,
	Pause = function() end,
})
define("Tween", {
	Play = function(self)
		rawget(self, "_run")()
	end,
	Cancel = function() end,
	Pause = function() end,
})
define("MarketplaceService", {
	PromptProductPurchase = function(_, player, productId)
		assert(type(productId) == "number" and productId > 0, "productId")
		table.insert(Sim.log, "ACHAT " .. productId)
	end,
	GetProductInfo = function(_, productId)
		return { PriceInRobux = Sim.prices and Sim.prices[productId] or nil }
	end,
})
Sim.teleports = {}
define("TeleportService", {
	ReserveServer = function()
		sequence += 1
		return "code-" .. sequence, "private-" .. sequence
	end,
	TeleportAsync = function(_, place, list, options)
		table.insert(Sim.teleports, { players = list, code = options and raw(options).ReservedServerAccessCode })
	end,
})
define("TeleportOptions", {
	SetTeleportData = function(_, data)
		checkNetwork(data, "TeleportData")
	end,
})
define("ContextActionService", {
	BindAction = function(_, name, fn, _, ...)
		assert(type(fn) == "function")
		Sim.actions[name] = fn
	end,
	BindActionAtPriority = function(_, name, fn)
		Sim.actions[name] = fn
	end,
	UnbindAction = function(_, name)
		Sim.actions[name] = nil
	end,
	SetTitle = function() end,
	SetPosition = function() end,
	SetImage = function() end,
	GetButton = function()
		return nil
	end,
})
Sim.actions = {}
Sim.keys = {} -- touches tenues par le test : Sim.keys.Left = true
define("UserInputService", {
	GetStringForKeyCode = function(_, key)
		return key.Name
	end,
	GetLastInputType = function()
		return rbx.Enum.UserInputType.Keyboard
	end,
	GetFocusedTextBox = function()
		return nil
	end,
	GetMouseDelta = function()
		return rbx.Vector2.new(0, 0)
	end,
	GetMouseLocation = function()
		return rbx.Vector2.new(0, 0)
	end,
	IsMouseButtonPressed = function()
		return false
	end,
	IsKeyDown = function(_, key)
		return Sim.keys[key.Name] == true
	end,
	GetGamepadConnected = function()
		return false
	end,
	GetGamepadState = function()
		return {}
	end,
})
define("HttpService", {
	GenerateGUID = function()
		sequence += 1
		return string.format("%08d-guid", sequence)
	end,
	JSONEncode = function(_, value)
		return require("@lune/serde").encode("json", value)
	end,
	JSONDecode = function(_, value)
		return require("@lune/serde").decode("json", value)
	end,
})
define("TextService", {
	FilterStringAsync = function(_, text)
		return {
			GetNonChatStringForBroadcastAsync = function()
				return (string.gsub(text, "[Mm]erde", "#####"))
			end,
		}
	end,
})
define("UserService", {
	GetUserInfosByUserIdsAsync = function(_, ids)
		local list = {}
		for _, id in ids do
			table.insert(list, { Id = id, DisplayName = "Joueur" .. id, Username = "Joueur" .. id })
		end
		return list
	end,
})
define("PolicyService", {
	GetPolicyInfoForPlayerAsync = function()
		return { ArePaidRandomItemsRestricted = false }
	end,
})
define("GuiObject", {
	TweenPosition = function() end,
	TweenSize = function() end,
})
define("TextBox", { CaptureFocus = function() end, ReleaseFocus = function() end })

-- Sauvegardes partagées par tous les « serveurs » simulés
local stores = {}
Sim.stores = stores
local function newStore(name)
	stores[name] = stores[name] or {}
	local data = stores[name]
	local store = {}
	local function key(k)
		assert(type(k) == "string" and #k > 0 and #k <= 50, "clé DataStore invalide : " .. tostring(k))
		return k
	end
	function store:GetAsync(k)
		return deepCopy(data[key(k)])
	end
	function store:SetAsync(k, value)
		checkStored(value, name .. "/" .. k)
		data[key(k)] = deepCopy(value)
	end
	function store:UpdateAsync(k, fn)
		local value = fn(deepCopy(data[key(k)]))
		if value ~= nil then
			checkStored(value, name .. "/" .. k)
			data[k] = deepCopy(value)
		end
		return deepCopy(data[k])
	end
	function store:RemoveAsync(k)
		local old = data[key(k)]
		data[k] = nil
		return old
	end
	function store:GetSortedAsync(ascending, size)
		local rows = {}
		for k, value in data do
			table.insert(rows, { key = k, value = value })
		end
		table.sort(rows, function(a, b)
			if ascending then
				return a.value < b.value
			end
			return a.value > b.value
		end)
		return {
			GetCurrentPage = function()
				return table.move(rows, 1, math.min(size, #rows), 1, {})
			end,
			IsFinished = true,
			AdvanceToNextPageAsync = function() end,
		}
	end
	return store
end
define("DataStoreService", {
	GetDataStore = function(_, name)
		return newStore("DS:" .. name)
	end,
	GetOrderedDataStore = function(_, name)
		return newStore("ODS:" .. name)
	end,
	GetRequestBudgetForRequestType = function()
		return 100
	end,
})
local memory = {}
Sim.memory = memory
local function newMap(name, sorted)
	memory[name] = memory[name] or {}
	local data = memory[name]
	local map = {}
	local function alive(k)
		local entry = data[k]
		if entry and entry.expires <= Sim.now then
			data[k] = nil
			return nil
		end
		return entry
	end
	function map:GetAsync(k)
		assert(type(k) == "string", "clé MemoryStore")
		local entry = alive(k)
		return entry and deepCopy(entry.value), entry and entry.sort
	end
	function map:SetAsync(k, value, expiration, sort)
		assert(type(k) == "string" and type(expiration) == "number" and expiration > 0, "MemoryStore SetAsync")
		checkStored(value, name .. "/" .. k)
		data[k] = { value = deepCopy(value), expires = Sim.now + expiration, sort = sort }
		return true
	end
	function map:UpdateAsync(k, fn, expiration)
		assert(type(expiration) == "number", "MemoryStore UpdateAsync")
		local entry = alive(k)
		local value, sort = fn(entry and deepCopy(entry.value), entry and entry.sort)
		if value == nil then
			return nil
		end
		checkStored(value, name .. "/" .. k)
		data[k] = { value = deepCopy(value), expires = Sim.now + expiration, sort = sort }
		return deepCopy(value)
	end
	function map:RemoveAsync(k)
		assert(type(k) == "string", "clé MemoryStore")
		data[k] = nil
	end
	if sorted then
		function map:GetRangeAsync(direction, count)
			assert(count <= 200, "GetRangeAsync : 200 maximum")
			local rows = {}
			for k in table.clone(data) do
				local entry = alive(k)
				if entry then
					table.insert(rows, { key = k, value = deepCopy(entry.value), sortKey = entry.sort })
				end
			end
			table.sort(rows, function(a, b)
				if a.sortKey ~= b.sortKey and a.sortKey and b.sortKey then
					return a.sortKey < b.sortKey
				end
				return a.key < b.key
			end)
			return table.move(rows, 1, math.min(count, #rows), 1, {})
		end
	end
	return map
end
define("MemoryStoreService", {
	GetHashMap = function(_, name)
		return newMap("H:" .. name)
	end,
	GetSortedMap = function(_, name)
		return newMap("S:" .. name, true)
	end,
})

---------------------------------------------------------------- RunService (serveur ou client selon qui le demande)

local ticks = { Heartbeat = newSignal(), Stepped = newSignal(), RenderStepped = newSignal() }
local currentSide = "server"
local renderSteps = {}
local function runServiceFor(side)
	return setmetatable({
		Heartbeat = ticks.Heartbeat,
		Stepped = ticks.Stepped,
		RenderStepped = side == "client" and ticks.RenderStepped or nil,
		PreRender = ticks.RenderStepped,
		PreSimulation = ticks.Stepped,
		IsServer = function()
			return side == "server"
		end,
		IsClient = function()
			return side == "client"
		end,
		IsStudio = function()
			return Sim.studio
		end,
		IsRunning = function()
			return true
		end,
		-- Les fonctions liées passent dans l'ordre de leur priorité, avant RenderStepped
		BindToRenderStep = function(_, _, priority, fn)
			local bound = newSignal()
			bound:Connect(fn)
			table.insert(renderSteps, { priority = priority, signal = bound })
			table.sort(renderSteps, function(a, b)
				return a.priority < b.priority
			end)
		end,
		UnbindFromRenderStep = function() end,
	}, {
		__index = function(_, key)
			error("RunService." .. tostring(key) .. " inconnu", 2)
		end,
	})
end
local runServices = { server = runServiceFor("server"), client = runServiceFor("client") }
Sim.runService = function()
	return runServices[currentSide]
end

---------------------------------------------------------------- Scripts

local RandomMock = { __simtype = "Random" }
RandomMock.__index = RandomMock
local seedCounter = 0
function RandomMock.new(seed)
	seedCounter += 1
	return setmetatable(
		{ state = math.floor(math.abs(seed or (Sim.seed or 7) * 7919 + seedCounter * 104729)) % 2147483646 + 1 },
		RandomMock
	)
end
function RandomMock:_next()
	self.state = (self.state * 48271) % 2147483647
	return self.state / 2147483647
end
function RandomMock:NextNumber(a, b)
	a, b = a or 0, b or 1
	return a + (b - a) * self:_next()
end
function RandomMock:NextInteger(a, b)
	assert(b >= a, "NextInteger : bornes")
	return a + math.min(math.floor(self:_next() * (b - a + 1)), b - a)
end

local function record(kind, ...)
	local parts = {}
	for index = 1, select("#", ...) do
		parts[index] = tostring((select(index, ...)))
	end
	local text = table.concat(parts, " ")
	if kind == "warn" then
		Sim.warnings[text] = (Sim.warnings[text] or 0) + 1
	end
	if not Sim.quiet then
		print("[" .. kind .. "] " .. text)
	end
end

-- Lecture et compilation à l'avance : ces appels de Lune suspendent le fil d'exécution
local compiled = {}
function Sim.bytecode(path)
	return compiled[path]
end

local function makeEnvironment(side, player)
	local cache = {}
	local env = {}
	for _, name in
		{
			"assert",
			"error",
			"getmetatable",
			"setmetatable",
			"ipairs",
			"next",
			"pairs",
			"pcall",
			"xpcall",
			"rawequal",
			"rawget",
			"rawset",
			"rawlen",
			"select",
			"tonumber",
			"tostring",
			"type",
			"unpack",
			"math",
			"string",
			"table",
			"coroutine",
			"bit32",
			"utf8",
			"buffer",
			"debug",
		}
	do
		env[name] = getfenv(0)[name]
	end
	for _, name in
		{
			"Vector3",
			"CFrame",
			"Vector2",
			"UDim2",
			"UDim",
			"Color3",
			"BrickColor",
			"NumberSequence",
			"ColorSequence",
			"NumberSequenceKeypoint",
			"ColorSequenceKeypoint",
			"NumberRange",
			"PhysicalProperties",
			"Rect",
			"Enum",
			"Font",
			"Ray",
		}
	do
		env[name] = rbx[name]
	end
	env.typeof = simTypeof
	env.task = task
	env.wait = task.wait
	env.print = function(...)
		record("print", ...)
	end
	env.warn = function(...)
		record("warn", ...)
	end
	env.os = {
		clock = function()
			return Sim.now + 1000
		end,
		time = function(t)
			return t and os.time(t) or (Sim.fakeTime or math.floor(REAL_START + Sim.now))
		end,
		date = os.date,
	}
	env.tick = function()
		return REAL_START + Sim.now
	end
	env.Random = RandomMock
	env.Instance = {
		new = function(class, parent)
			local instance = create(class)
			if parent then
				setParent(instance, parent)
			end
			return instance
		end,
	}
	env.TweenInfo = {
		new = function(time, style, direction, count, reverses, delay)
			return setmetatable({
				Time = time or 1,
				EasingStyle = style,
				EasingDirection = direction,
				RepeatCount = count or 0,
				DelayTime = delay or 0,
			}, { __simtype = "TweenInfo" })
		end,
	}
	env.RaycastParams = {
		new = function()
			return {}
		end,
	}
	env.OverlapParams = {
		new = function()
			return {}
		end,
	}
	env.workspace = services.Workspace
	env.shared = {}
	-- game vu par ce côté : Players.LocalPlayer et RunService dépendent du client
	local localPlayers = player
		and setmetatable({}, {
			__simtype = "Instance",
			__index = function(_, key)
				if key == "LocalPlayer" then
					return player
				end
				local value = services.Players[key]
				if type(value) == "function" then
					return function(_, ...)
						return value(services.Players, ...)
					end
				end
				return value
			end,
			__newindex = function(_, key, value)
				services.Players[key] = value
			end,
		})
	env.game = setmetatable({}, {
		__simtype = "Instance",
		__index = function(_, key)
			if key == "GetService" then
				return function(_, name)
					if name == "RunService" then
						return runServices[side]
					elseif name == "Players" and localPlayers then
						return localPlayers
					end
					return game:GetService(name)
				end
			end
			local value = game[key]
			if type(value) == "function" then
				return function(_, ...)
					return value(game, ...)
				end
			end
			return value
		end,
	})
	local run
	env.require = function(module)
		assert(simTypeof(module) == "Instance", "require attend un ModuleScript")
		local path = rawget(module, "_source")
		assert(path, "module sans source : " .. raw(module).Name)
		if cache[module] == nil then
			cache[module] = { loading = true }
			local result = run(module)
			assert(result ~= nil, raw(module).Name .. " ne renvoie rien")
			-- Un test peut remplir un module avant que les scripts ne le lisent
			local prepare = Sim.prepare and Sim.prepare[raw(module).Name]
			if prepare then
				prepare(result)
			end
			cache[module] = { value = result }
		end
		assert(not cache[module].loading, "require en boucle : " .. raw(module).Name)
		return cache[module].value
	end
	run = function(scriptInstance)
		local path = rawget(scriptInstance, "_source")
		local scope = table.clone(env)
		scope.script = scriptInstance
		scope._G = scope
		local fn = luau.load(Sim.bytecode(path), {
			debugName = string.gsub(path, "^src/", ""),
			environment = scope,
			injectGlobals = false,
		})
		return fn()
	end
	return { run = run, env = env, cache = cache }
end

-- Recrée l'arborescence Rojo (dossiers, ScreenGui, scripts) sous parent
local function mount(path, parent, scripts)
	for _, entry in fs.readDir(path) do
		local full = path .. "/" .. entry
		if fs.isDir(full) then
			local class = "Folder"
			if fs.isFile(full .. "/init.meta.json") then
				local meta = fs.readFile(full .. "/init.meta.json")
				class = string.match(meta, '"className"%s*:%s*"(%w+)"') or class
			end
			local folder = create(class, entry)
			if class == "ScreenGui" then
				local order = string.match(fs.readFile(full .. "/init.meta.json"), '"DisplayOrder"%s*:%s*(%d+)')
				raw(folder).DisplayOrder = tonumber(order or "0")
			end
			setParent(folder, parent)
			mount(full, folder, scripts)
		else
			local name, kind = string.match(entry, "^([%w_]+)%.(%w+)%.luau$")
			if not name then
				name = string.match(entry, "^([%w_]+)%.luau$")
				kind = "module"
			end
			if name then
				local class = kind == "server" and "Script" or kind == "client" and "LocalScript" or "ModuleScript"
				local instance = create(class, name)
				rawset(instance, "_source", full)
				compiled[full] = compiled[full] or luau.compile(fs.readFile(full), { debugLevel = 2 })
				setParent(instance, parent)
				if kind ~= "module" then
					table.insert(scripts, instance)
				end
			end
		end
	end
end

---------------------------------------------------------------- Démarrage

function Sim.start(options)
	options = options or {}
	Sim.studio = options.studio ~= false
	if options.privateServerId then
		raw(game).PrivateServerId = options.privateServerId
	end
	mount(
		"src/ReplicatedStorage/Modules",
		(function()
			local folder = create("Folder", "Modules")
			setParent(folder, services.ReplicatedStorage)
			return folder
		end)(),
		{}
	)
	local serverScripts = {}
	mount("src/ServerScriptService", services.ServerScriptService, serverScripts)
	Sim.server = makeEnvironment("server")
	for _, scriptInstance in serverScripts do
		task.spawn(function()
			currentSide = "server"
			Sim.server.run(scriptInstance)
		end)
	end
end

-- Accès au module du serveur (les tests lisent et pilotent le jeu par là)
function Sim.module(name)
	local module = services.ServerScriptService:FindFirstChild(name)
		or services.ReplicatedStorage.Modules:FindFirstChild(name)
	return Sim.server.env.require(module)
end

function Sim.addPlayer(userId, name)
	local player = create("Player", name or "Joueur" .. userId)
	raw(player).UserId = userId
	raw(player).DisplayName = name or "Joueur" .. userId
	raw(player).AccountAge = 100
	setParent(create("PlayerGui", "PlayerGui"), player)
	setParent(create("PlayerScripts", "PlayerScripts"), player)
	table.insert(players, player)
	setParent(player, services.Players)
	fire(services.Players, "PlayerAdded", player)
	return player
end

function Sim.removePlayer(player)
	local index = table.find(players, player)
	if not index then
		return
	end
	table.remove(players, index)
	fire(services.Players, "PlayerRemoving", player)
	Sim.clients[player] = nil
	if raw(player).Character then
		raw(player).Character:Destroy()
	end
	setParent(player, nil)
end

-- Lance tous les scripts clients pour ce joueur
function Sim.startClient(player)
	local client = makeEnvironment("client", player)
	client.fire = function(remote, ...)
		fire(remote, "OnClientEvent", ...)
	end
	Sim.clients[player] = client
	Sim.currentClient = player
	local scripts = {}
	mount("src/StarterPlayer/StarterPlayerScripts", player:FindFirstChild("PlayerScripts"), scripts)
	mount("src/StarterGui", player:FindFirstChild("PlayerGui"), scripts)
	for _, scriptInstance in scripts do
		task.spawn(client.run, scriptInstance)
	end
	return client
end

-- Appuie sur une touche (action enregistrée par le client)
function Sim.press(action, released)
	local input = { UserInputType = rbx.Enum.UserInputType.Keyboard, KeyCode = rbx.Enum.KeyCode.E }
	local fn = Sim.actions[action]
	assert(fn, "action inconnue : " .. action)
	task.spawn(fn, action, released and rbx.Enum.UserInputState.End or rbx.Enum.UserInputState.Begin, input)
end

-- Clique sur un bouton de l'interface
function Sim.click(button)
	fire(button, "Activated")
end

---------------------------------------------------------------- Physique simplifiée

function Sim.groundY()
	return Sim.field and Sim.field.Center.Y or 0.5
end

local function stepCharacters(dt)
	local ground = Sim.groundY()
	for root, model in rootParts do
		local props = raw(root)
		if rawget(model, "_parent") and not props.Anchored then
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			local cframe, velocity = props.CFrame, props.AssemblyLinearVelocity or V3.zero
			local position = cframe.Position
			local floor = ground + 3
			local grounded = position.Y <= floor + 0.05
			local ragdolled = model:GetAttribute("Ragdolled") == true
			if ragdolled then
				local friction = grounded and math.exp(-2.2 * dt) or 1
				velocity = V3.new(velocity.X * friction, velocity.Y - 196 * dt, velocity.Z * friction)
			else
				local move = raw(humanoid).MoveDirection or V3.zero
				local goal = raw(humanoid)._goal
				if goal then
					local offset = V3.new(goal.X - position.X, 0, goal.Z - position.Z)
					move = offset.Magnitude > 1 and offset.Unit or V3.zero
				end
				local wanted = V3.new(move.X, 0, move.Z) * humanoid.WalkSpeed
				local ease = math.min(1, dt * 12)
				velocity = V3.new(
					velocity.X + (wanted.X - velocity.X) * ease,
					grounded and 0 or velocity.Y - 196 * dt,
					velocity.Z + (wanted.Z - velocity.Z) * ease
				)
				if move.Magnitude > 0.1 then
					local look = cframe.LookVector
					local turned = V3.new(look.X, 0, look.Z):Lerp(V3.new(move.X, 0, move.Z), math.min(1, dt * 12))
					if turned.Magnitude > 0.05 then
						cframe = CF.lookAt(position, position + turned)
					end
				end
			end
			local nextPosition = position + velocity * dt
			if nextPosition.Y < floor and position.Y > ground - 20 then
				nextPosition = V3.new(nextPosition.X, floor, nextPosition.Z)
				velocity = V3.new(velocity.X, 0, velocity.Z)
			end
			if Sim.field and math.abs(position.Y - floor) < 40 then
				local f = Sim.field
				local maxX, maxZ = f.Length / 2 + 4, f.Width / 2 + f.SideMargin - 1
				nextPosition = V3.new(
					math.clamp(nextPosition.X, f.Center.X - maxX, f.Center.X + maxX),
					nextPosition.Y,
					math.clamp(nextPosition.Z, f.Center.Z - maxZ, f.Center.Z + maxZ)
				)
			end
			props.CFrame = cframe - cframe.Position + nextPosition
			props.AssemblyLinearVelocity = velocity
		end
	end
end

local function stepBall(dt)
	local folder = services.Workspace:FindFirstChild("Football")
	local ball = folder and folder:FindFirstChild("Ball")
	local f = Sim.field
	if not ball or not f or ball.Anchored then
		return
	end
	local props = raw(ball)
	local position, velocity = ball.Position, props.AssemblyLinearVelocity or V3.zero
	velocity -= V3.new(0, 196.2 * 0.62 * dt, 0)
	position += velocity * dt
	local radius = ball.Size.X / 2
	local floor = f.Center.Y + radius
	local vx, vy, vz = velocity.X, velocity.Y, velocity.Z
	local px, py, pz = position.X, position.Y, position.Z
	if py < floor then
		py = floor
		vy = vy < -4 and -vy * 0.68 or 0
	end
	local wallZ = f.Width / 2 + f.SideMargin - radius
	if math.abs(pz - f.Center.Z) > wallZ then
		pz = f.Center.Z + math.sign(pz - f.Center.Z) * wallZ
		vz = -vz * 0.6
	end
	local relX, relZ = px - f.Center.X, pz - f.Center.Z
	local inMouth = math.abs(relZ) < f.GoalWidth / 2 - radius * 0.5 and py < f.Center.Y + f.GoalHeight - radius * 0.5
	local limit = inMouth and f.Length / 2 + f.GoalDepth - radius or f.Length / 2 + (f.SideMargin or 0) * 0.5
	if math.abs(relX) > limit then
		px = f.Center.X + math.sign(relX) * limit
		vx = -vx * (inMouth and 0.1 or 0.6)
	end
	props.CFrame = CF.new(px, py, pz)
	props.AssemblyLinearVelocity = V3.new(vx, vy, vz)
	-- Contacts avec les joueurs
	if ball.CollisionGroup ~= "URF_BallHeld" then
		for root, model in rootParts do
			if rawget(model, "_parent") and rawget(model, "_parent").Name ~= "Referees" then
				local offset = V3.new(px, py, pz) - root.Position
				local flat = V3.new(offset.X, 0, offset.Z)
				if flat.Magnitude < radius + 0.9 and math.abs(offset.Y) < 3 + radius then
					local height = offset.Y
					local name = height < -1.5 and "RightFoot"
						or height < 0 and "LowerTorso"
						or height < 1.2 and "UpperTorso"
						or "Head"
					if math.random() < 0.05 then
						name = "LeftHand"
					end
					local normal = flat.Magnitude > 0.05 and flat.Unit or V3.xAxis
					local v = props.AssemblyLinearVelocity
					local along = v:Dot(normal)
					if along < 0 then
						props.AssemblyLinearVelocity = v - normal * along * 1.4
					end
					fire(ball, "Touched", model:FindFirstChild(name))
				end
			end
		end
	end
end

-- Avance le jeu. onStep(dt) : pilotage par le test (déplacements, touches)
function Sim.run(seconds, onStep, untilTrue)
	local dt = 1 / 30
	local stop = Sim.now + seconds
	while Sim.now < stop do
		Sim.now += dt
		runQueue()
		if next(Sim.clients) then
			for _, bound in renderSteps do
				bound.signal:Fire(dt)
			end
			ticks.RenderStepped:Fire(dt)
		end
		ticks.Stepped:Fire(Sim.now, dt)
		stepCharacters(dt)
		stepBall(dt)
		ticks.Heartbeat:Fire(dt)
		runQueue()
		if onStep then
			onStep(dt)
		end
		if untilTrue and untilTrue() then
			return true
		end
	end
	return untilTrue == nil
end

function Sim.count(list)
	local n = 0
	for _ in list do
		n += 1
	end
	return n
end

function Sim.problems()
	local lines = {}
	for key, info in Sim.errors do
		table.insert(lines, string.format("ERREUR x%d : %s", info.count, info.text))
	end
	for text, count in Sim.warnings do
		table.insert(lines, string.format("avertissement x%d : %s", count, text))
	end
	return lines
end

Sim.rbx = rbx
return Sim
