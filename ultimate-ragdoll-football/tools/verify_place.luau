--[[
	Vérifie un fichier de jeu généré par Rojo (.rbxl ou .rbxlx), avec Lune :
	    lune run tools/verify_place.luau dist/FootballUltimate.rbxl
	(depuis le dossier ultimate-ragdoll-football)

	Contrôles :
	  1. Contenu    : chaque fichier de src/ est présent au bon endroit, avec la bonne classe
	                  (Script / LocalScript / ModuleScript / ScreenGui) et un Source identique au fichier.
	  2. Réglages   : propriétés des init.meta.json (ScreenGui), Lighting.Technology = Future,
	                  StarterPlayer.EnableMouseLockOption = false, services attendus.
	  3. Câblage    : chaque require(...) vise un module qui existe ; chaque Remotes.X utilisé est créé
	                  par Remotes.luau ; chaque message serveur → client a au moins un client qui l'écoute.
	Code de sortie 1 si un contrôle bloquant échoue.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local placePath = process.args[1] or "dist/FootballUltimate.rbxl"

local errors, warnings, checks = {}, {}, 0
local function fail(message)
	table.insert(errors, message)
end
local function warn(message)
	table.insert(warnings, message)
end
local function check(condition, message)
	checks += 1
	if not condition then
		fail(message)
	end
	return condition
end

local contents = fs.readFile(placePath)
local game = if string.sub(placePath, -6) == ".rbxlx" or string.sub(placePath, -5) == ".rbxl"
	then roblox.deserializePlace(contents)
	else error("fichier .rbxl ou .rbxlx attendu")

---------------------------------------------------------------- 1. Contenu

-- Dossier src → instance du jeu (même correspondance que default.project.json)
local ROOTS = {
	{ dir = "src/ReplicatedStorage/Modules", path = { "ReplicatedStorage", "Modules" } },
	{ dir = "src/ServerScriptService", path = { "ServerScriptService" } },
	{ dir = "src/StarterPlayer/StarterPlayerScripts", path = { "StarterPlayer", "StarterPlayerScripts" } },
	{
		dir = "src/StarterPlayer/StarterCharacterScripts",
		path = { "StarterPlayer", "StarterCharacterScripts" },
	},
	{ dir = "src/StarterGui", path = { "StarterGui" } },
}

local function findPath(path)
	local current = game
	for _, name in path do
		current = current and current:FindFirstChild(name)
	end
	return current
end

local function normalize(text)
	return (string.gsub(text, "\r\n", "\n"))
end

local scripts = {} -- { path, className, source, instance }
local expectedCount = 0

local function scriptInfo(fileName)
	local suffixes = {
		{ ".server.luau", "Script" },
		{ ".client.luau", "LocalScript" },
		{ ".luau", "ModuleScript" },
	}
	for _, entry in suffixes do
		local suffix = entry[1]
		if string.sub(fileName, -#suffix) == suffix then
			return string.sub(fileName, 1, #fileName - #suffix), entry[2]
		end
	end
	return nil
end

local function walk(dir, instance, label)
	local names = fs.readDir(dir)
	table.sort(names)
	for _, name in names do
		local full = dir .. "/" .. name
		if fs.isDir(full) then
			local metaPath = full .. "/init.meta.json"
			local meta = fs.isFile(metaPath) and serde.decode("json", fs.readFile(metaPath)) or nil
			local className = meta and meta.className or "Folder"
			local child = instance and instance:FindFirstChild(name)
			if check(child ~= nil, label .. "/" .. name .. " : absent du fichier de jeu") then
				check(
					child.ClassName == className,
					string.format("%s/%s : classe %s, attendu %s", label, name, child.ClassName, className)
				)
				for property, value in (meta and meta.properties or {}) do
					local actual = child[property]
					local ok = if typeof(actual) == "EnumItem" then actual.Name == value else actual == value
					check(
						ok,
						string.format(
							"%s/%s.%s = %s, attendu %s",
							label,
							name,
							property,
							tostring(actual),
							tostring(value)
						)
					)
				end
			end
			walk(full, child, label .. "/" .. name)
		elseif name ~= "init.meta.json" then
			local scriptName, className = scriptInfo(name)
			if scriptName then
				expectedCount += 1
				local child = instance and instance:FindFirstChild(scriptName)
				local where = label .. "/" .. scriptName
				if check(child ~= nil, where .. " : script absent du fichier de jeu") then
					check(
						child.ClassName == className,
						string.format("%s : classe %s, attendu %s", where, child.ClassName, className)
					)
					local source = normalize(fs.readFile(full))
					check(
						normalize(child.Source) == source,
						where .. " : le code dans le fichier de jeu diffère de " .. full
					)
					table.insert(
						scripts,
						{ path = where, className = className, source = source, instance = child, file = full }
					)
				end
			end
		end
	end
end

for _, root in ROOTS do
	local instance = findPath(root.path)
	if check(instance ~= nil, table.concat(root.path, ".") .. " : absent du fichier de jeu") then
		walk(root.dir, instance, table.concat(root.path, "."))
	end
end

-- Aucun script en trop (scripts du fichier de jeu sans fichier source)
local known = {}
for _, entry in scripts do
	known[entry.instance] = true
end
for _, descendant in game:GetDescendants() do
	if descendant:IsA("LuaSourceContainer") and not known[descendant] then
		fail("script en trop dans le fichier de jeu : " .. descendant:GetFullName())
	end
end

---------------------------------------------------------------- 2. Réglages

for _, service in
	{
		"Workspace",
		"Lighting",
		"ReplicatedStorage",
		"ServerScriptService",
		"StarterPlayer",
		"StarterGui",
		"Teams",
		"SoundService",
	}
do
	check(game:FindFirstChildOfClass(service) ~= nil, "service manquant : " .. service)
end
local lighting = game:FindFirstChildOfClass("Lighting")
check(lighting and lighting.Technology.Name == "Future", "Lighting.Technology doit être Future")
local starterPlayer = game:FindFirstChildOfClass("StarterPlayer")
check(
	starterPlayer and starterPlayer.EnableMouseLockOption == false,
	"StarterPlayer.EnableMouseLockOption doit être false"
)
check(
	starterPlayer and starterPlayer:FindFirstChild("StarterCharacterScripts") ~= nil,
	"StarterCharacterScripts manquant"
)

---------------------------------------------------------------- 3. Câblage entre systèmes

local byName = {} -- nom → instances (pour require(script.Parent.X) etc.)
local modules = findPath({ "ReplicatedStorage", "Modules" })
local server = game:FindFirstChildOfClass("ServerScriptService")

-- RemoteEvents créés par Remotes.luau
local remotesSource = normalize(fs.readFile("src/ReplicatedStorage/Modules/Remotes.luau"))
local namesBlock = string.match(remotesSource, "local NAMES = (%b{})") or ""
local remoteNames = {}
for name in string.gmatch(namesBlock, '"(%w+)"') do
	remoteNames[name] = true
end
-- Fonctions du module Remotes (Remotes.notify...)
for name in string.gmatch(remotesSource, "function Remotes%.(%w+)") do
	remoteNames[name] = true
end
check(next(remoteNames) ~= nil, "liste des RemoteEvents introuvable dans Remotes.luau")

local REMOTE_METHODS =
	{ OnServerEvent = true, OnClientEvent = true, FireServer = true, FireClient = true, FireAllClients = true }
local sentEvents, handledEvents = {}, {}

for _, entry in scripts do
	local source, where = entry.source, entry.path
	-- Modules partagés
	for name in string.gmatch(source, "require%(ReplicatedStorage%.Modules%.(%w+)%)") do
		check(
			modules and modules:FindFirstChild(name) ~= nil,
			where .. " : require(ReplicatedStorage.Modules." .. name .. ") introuvable"
		)
	end
	for name in string.gmatch(source, 'Modules:WaitForChild%("(%w+)"%)') do
		check(
			modules and modules:FindFirstChild(name) ~= nil,
			where .. ' : Modules:WaitForChild("' .. name .. '") introuvable'
		)
	end
	-- Modules serveur (Main : local server = script.Parent)
	for name in string.gmatch(source, "require%(server%.(%w+)%)") do
		check(server and server:FindFirstChild(name) ~= nil, where .. " : require(server." .. name .. ") introuvable")
	end
	for name in string.gmatch(source, "require%(script%.Parent%.(%w+)%)") do
		check(
			entry.instance.Parent:FindFirstChild(name) ~= nil,
			where .. " : require(script.Parent." .. name .. ") introuvable"
		)
	end
	-- RemoteEvents utilisés
	if entry.file ~= "src/ReplicatedStorage/Modules/Remotes.luau" then
		for name in string.gmatch(source, "Remotes%.(%w+)") do
			if not REMOTE_METHODS[name] then
				check(remoteNames[name] == true, where .. " : Remotes." .. name .. " n'est pas créé par Remotes.luau")
			end
		end
	end
	-- Messages serveur → client (MatchNotify)
	if entry.className ~= "LocalScript" then
		for name in string.gmatch(source, 'MatchNotify:FireAllClients%("(%w+)"') do
			sentEvents[name] = sentEvents[name] or where
		end
		for name in string.gmatch(source, 'MatchNotify:FireClient%([%w%.]+, "(%w+)"') do
			sentEvents[name] = sentEvents[name] or where
		end
		for name in string.gmatch(source, 'Remotes%.notify%([%w%.]+, "(%w+)"') do
			sentEvents[name] = sentEvents[name] or where
		end
		for name in string.gmatch(source, '[^%w]notify%("(%w+)"') do
			sentEvents[name] = sentEvents[name] or where
		end
	else
		for name in string.gmatch(source, 'eventName == "(%w+)"') do
			handledEvents[name] = true
		end
	end
	byName[entry.instance.Name] = entry
end

-- Messages informatifs que l'interface peut ignorer sans conséquence
local OPTIONAL_EVENTS = { MatchStart = true, Overtime = true }
for name, where in sentEvents do
	if not handledEvents[name] and not OPTIONAL_EVENTS[name] then
		warn(string.format('message "%s" envoyé par %s mais écouté par aucune interface', name, where))
	end
end

---------------------------------------------------------------- Bilan

local counts = { Script = 0, LocalScript = 0, ModuleScript = 0 }
for _, entry in scripts do
	counts[entry.className] += 1
end
print(string.format("Fichier vérifié : %s (%d octets)", placePath, #contents))
print(
	string.format(
		"Scripts : %d / %d fichiers source  (Script %d · LocalScript %d · ModuleScript %d)",
		#scripts,
		expectedCount,
		counts.Script,
		counts.LocalScript,
		counts.ModuleScript
	)
)
local remoteCount = 0
for _ in remoteNames do
	remoteCount += 1
end
print(string.format("RemoteEvents déclarés : %d · contrôles effectués : %d", remoteCount, checks))
for _, message in warnings do
	print("  ⚠ " .. message)
end
if #errors > 0 then
	for _, message in errors do
		print("  ✗ " .. message)
	end
	print(string.format("ÉCHEC : %d erreur(s)", #errors))
	process.exit(1)
end
print("OK : aucune erreur")
