--[[
	Actors (ModuleScript) — ReplicatedStorage/Modules/Actors
	Tous ceux qui jouent, vus de la même façon : vrais joueurs et joueurs ordinateur.
	Un joueur ordinateur est un personnage du dossier Workspace.URF_Bots ; ses informations sont des attributs
	du personnage (UserId négatif, DisplayName, TeamKey, Sprinting...). Côté client, on le manipule avec un petit
	objet qui répond comme un Player : Character, DisplayName, UserId, GetAttribute, GetAttributeChangedSignal.
]]

local Players = game:GetService("Players")

local Actors = {}

local FOLDER = "URF_Bots"
local wrappers = setmetatable({}, { __mode = "k" }) -- [personnage] = objet

local function wrap(model)
	local actor = wrappers[model]
	if not actor then
		actor = {
			IsBot = true,
			Character = model,
			UserId = model:GetAttribute("UserId"),
			DisplayName = model:GetAttribute("DisplayName") or model.Name,
		}
		function actor:GetAttribute(name)
			return model:GetAttribute(name)
		end
		function actor:GetAttributeChangedSignal(name)
			return model:GetAttributeChangedSignal(name)
		end
		wrappers[model] = actor
	end
	return actor
end

local function bots()
	local folder = workspace:FindFirstChild(FOLDER)
	return folder and folder:GetChildren() or {}
end

function Actors.getBots()
	local list = {}
	for _, model in bots() do
		if model:GetAttribute("UserId") then
			table.insert(list, wrap(model))
		end
	end
	return list
end

function Actors.getAll()
	local list = Actors.getBots()
	for _, player in Players:GetPlayers() do
		table.insert(list, player)
	end
	return list
end

function Actors.byUserId(userId)
	if typeof(userId) ~= "number" then
		return nil
	end
	if userId > -1000 then
		-- Studio : les joueurs de test ont aussi des identifiants négatifs (-1, -2...)
		return Players:GetPlayerByUserId(userId)
	end
	for _, model in bots() do
		if model:GetAttribute("UserId") == userId then
			return wrap(model)
		end
	end
	return nil
end

-- Camp d'un joueur ou d'un joueur ordinateur : "Home", "Away" ou nil
function Actors.teamKey(actor)
	if typeof(actor) == "table" then
		return actor:GetAttribute("TeamKey")
	end
	return actor.Team and actor.Team:GetAttribute("TeamKey") or nil
end

-- Appelle callback(actor) pour chaque joueur ordinateur présent, puis à chaque arrivée (client)
function Actors.onBot(callback)
	local folder = workspace:WaitForChild(FOLDER)
	folder.ChildAdded:Connect(function(model)
		if not model:GetAttribute("UserId") then
			model:GetAttributeChangedSignal("UserId"):Wait()
		end
		callback(wrap(model))
	end)
	for _, actor in Actors.getBots() do
		task.spawn(callback, actor)
	end
end

return Actors
