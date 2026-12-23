--[[
	TeamManager (ModuleScript) — ServerScriptService/TeamManager
	Crée les deux équipes (service Teams), répartit les joueurs de façon équilibrée
	et colore les personnages (contour Highlight aux couleurs de l'équipe).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeamsService = game:GetService("Teams")

local Config = require(ReplicatedStorage.Modules.Config)

local TeamManager = {}

local teamObjects = {} -- [teamKey] = Team

local function applyTeamLook(player)
	local character = player.Character
	local teamKey = TeamManager.getTeamKey(player)
	if not character then
		return
	end
	if not teamKey then
		local old = character:FindFirstChild("TeamHighlight")
		if old then
			old:Destroy()
		end
		return
	end
	local color = Config.Teams[teamKey].Color

	local highlight = character:FindFirstChild("TeamHighlight")
	if not highlight then
		highlight = Instance.new("Highlight")
		highlight.Name = "TeamHighlight"
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Parent = character
	end
	highlight.FillColor = color
	highlight.FillTransparency = 1 -- le maillot porte déjà la couleur d'équipe : contour seulement
	highlight.OutlineColor = color
	highlight.OutlineTransparency = 0.1
end

function TeamManager.init()
	for _, teamKey in { "Home", "Away" } do
		local cfg = Config.Teams[teamKey]
		local team = TeamsService:FindFirstChild(cfg.Name)
		if not team then
			team = Instance.new("Team")
			team.Name = cfg.Name
			team.Parent = TeamsService
		end
		team.TeamColor = cfg.BrickColor
		team.AutoAssignable = false
		team:SetAttribute("TeamKey", teamKey)
		teamObjects[teamKey] = team
	end

	-- Les joueurs n'ont pas d'équipe tant qu'ils sont dans le menu (MenuManager appelle assign)
	local function onPlayerAdded(player)
		player.CharacterAdded:Connect(function()
			task.defer(applyTeamLook, player)
		end)
		if player.Character then
			applyTeamLook(player)
		end
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

function TeamManager.getTeamKey(player)
	local team = player.Team
	if team then
		return team:GetAttribute("TeamKey")
	end
	return nil
end

function TeamManager.getPlayers(teamKey)
	return teamObjects[teamKey] and teamObjects[teamKey]:GetPlayers() or {}
end

function TeamManager.getActiveCount()
	return #TeamManager.getPlayers("Home") + #TeamManager.getPlayers("Away")
end

function TeamManager.other(teamKey)
	return teamKey == "Home" and "Away" or "Home"
end

local fixedTeams = nil -- [userId] = teamKey (serveur réservé par le matchmaking)
local soloTeam = false -- Entraînement : tout le monde dans la même équipe

-- Composition imposée par le matchmaking
function TeamManager.setFixedTeams(map)
	fixedTeams = map
	for _, player in Players:GetPlayers() do
		TeamManager.assign(player)
	end
end

function TeamManager.setSolo(enabled)
	soloTeam = enabled
	if enabled then
		for _, player in Players:GetPlayers() do
			TeamManager.assign(player)
		end
	end
end

function TeamManager.isFixed()
	return fixedTeams ~= nil
end

-- Spectateur (menu principal) : sans équipe, ignoré par le match, les stats et le matchmaking
function TeamManager.unassign(player)
	player.Team = nil
	player.Neutral = true
	applyTeamLook(player)
end

-- Place le joueur : équipe imposée, sinon équipe la moins remplie. Uniquement s'il est en jeu.
function TeamManager.assign(player)
	if player:GetAttribute("InGame") ~= true then
		TeamManager.unassign(player)
		return nil
	end
	local teamKey = fixedTeams and fixedTeams[player.UserId]
	if teamKey == "Referee" then
		-- Arbitre désigné par le matchmaking : sur le terrain, mais sans équipe
		TeamManager.unassign(player)
		player:SetAttribute("Role", "Referee")
		return nil
	end
	if not teamKey and soloTeam then
		teamKey = "Home"
	end
	if not teamKey then
		local home = #TeamManager.getPlayers("Home")
		local away = #TeamManager.getPlayers("Away")
		local current = TeamManager.getTeamKey(player)
		if current == "Home" then
			home -= 1
		elseif current == "Away" then
			away -= 1
		end
		if home == away then
			teamKey = math.random(2) == 1 and "Home" or "Away"
		else
			teamKey = home < away and "Home" or "Away"
		end
	end
	player.Team = teamObjects[teamKey]
	player.Neutral = false
	applyTeamLook(player)
	return teamKey
end

-- Rééquilibre les équipes entre deux matchs (mélange aléatoire)
function TeamManager.shuffle()
	if fixedTeams or soloTeam then
		return -- équipes du matchmaking conservées
	end
	local all = {}
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("InGame") == true then
			table.insert(all, player)
		end
	end
	for i = #all, 2, -1 do
		local j = math.random(i)
		all[i], all[j] = all[j], all[i]
	end
	for index, player in all do
		local teamKey = (index % 2 == 1) and "Home" or "Away"
		player.Team = teamObjects[teamKey]
		applyTeamLook(player)
	end
end

return TeamManager
