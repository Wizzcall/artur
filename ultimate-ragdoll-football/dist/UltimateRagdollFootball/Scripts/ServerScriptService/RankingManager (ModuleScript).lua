--[[
	RankingManager (ModuleScript) — ServerScriptService/RankingManager
	Cote compétitive (MMR, système Elo) des modes classés (Classé, Pro League).

	  - Cote de départ : Config.Matchmaking.StartingMMR (1000)
	  - Calcul par équipe : moyenne des cotes, probabilité de victoire Elo,
	    même variation pour tous les membres d'une équipe
	  - Matchs de placement (10 premiers) : variation doublée pour trouver vite son niveau
	  - Abandon en cours de match classé = défaite comptée au départ du joueur
	Les rangs visibles, saisons et classements mondiaux arrivent à l'étape 5.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Modules.Config)

local RankingManager = {}

local DataManager, Remotes

-- Match classé en cours : roster figé au coup d'envoi
local activeMatch = nil -- { mode, teams = { Home = { [player] = mmr }, Away = {...} }, settled = {} }

local function getRanked(data)
	data.Ranked = data.Ranked or {}
	local r = data.Ranked
	r.MMR = r.MMR or Config.Matchmaking.StartingMMR
	r.Matches = r.Matches or 0
	r.Wins = r.Wins or 0
	r.Losses = r.Losses or 0
	r.Draws = r.Draws or 0
	r.Peak = r.Peak or r.MMR
	return r
end

function RankingManager.getMMR(player)
	local data = DataManager.getData(player)
	return data and getRanked(data).MMR or Config.Matchmaking.StartingMMR
end

local function average(map)
	local sum, count = 0, 0
	for _, mmr in map do
		sum += mmr
		count += 1
	end
	return count > 0 and sum / count or Config.Matchmaking.StartingMMR
end

local function expectedScore(own, other)
	return 1 / (1 + 10 ^ ((other - own) / 400))
end

-- Applique le résultat à un joueur. score : 1 victoire, 0.5 nul, 0 défaite
local function settle(player, teamKey, score)
	if not activeMatch or activeMatch.settled[player] then
		return
	end
	activeMatch.settled[player] = true
	local own = average(activeMatch.teams[teamKey])
	local other = average(activeMatch.teams[teamKey == "Home" and "Away" or "Home"])
	local kFactor = activeMatch.mode.kFactor or 32

	local delta, newMMR = 0, nil
	DataManager.update(player, function(data)
		local r = getRanked(data)
		local k = r.Matches < Config.Matchmaking.PlacementMatches and kFactor * 2 or kFactor
		delta = math.floor(k * (score - expectedScore(own, other)) + 0.5)
		r.MMR = math.max(0, r.MMR + delta)
		r.Peak = math.max(r.Peak, r.MMR)
		r.Matches += 1
		if score == 1 then
			r.Wins += 1
		elseif score == 0 then
			r.Losses += 1
		else
			r.Draws += 1
		end
		newMMR = r.MMR
	end)
	if newMMR and player.Parent then
		Remotes.MatchNotify:FireClient(player, "RankedReport", {
			mmr = newMMR,
			delta = delta,
			placement = (DataManager.getData(player).Ranked.Matches or 0) <= Config.Matchmaking.PlacementMatches,
		})
	end
end

function RankingManager.init(dependencies)
	DataManager = dependencies.DataManager
	Remotes = dependencies.Remotes

	-- Quitter un match classé en cours = défaite
	DataManager.onBeforeRelease(function(player)
		if not activeMatch then
			return
		end
		for _, teamKey in { "Home", "Away" } do
			if activeMatch.teams[teamKey][player] then
				settle(player, teamKey, 0)
			end
		end
	end)
end

-- Début d'un match classé : fige les équipes et les cotes
function RankingManager.beginMatch(mode, playersByTeam)
	if not mode.ranked then
		activeMatch = nil
		return
	end
	activeMatch = { mode = mode, teams = { Home = {}, Away = {} }, settled = {} }
	for _, teamKey in { "Home", "Away" } do
		for _, player in playersByTeam[teamKey] do
			activeMatch.teams[teamKey][player] = RankingManager.getMMR(player)
		end
	end
end

-- Ajoute un joueur arrivé en retard (avant la fin) au roster classé
function RankingManager.addLatePlayer(player, teamKey)
	if activeMatch and teamKey and not activeMatch.teams[teamKey][player] then
		activeMatch.teams[teamKey][player] = RankingManager.getMMR(player)
	end
end

-- Fin du match classé. winner = "Home" | "Away" | nil
function RankingManager.endMatch(winner)
	if not activeMatch then
		return
	end
	for _, teamKey in { "Home", "Away" } do
		for player in activeMatch.teams[teamKey] do
			if player.Parent then
				local score = winner == nil and 0.5 or (winner == teamKey and 1 or 0)
				settle(player, teamKey, score)
			end
		end
	end
	activeMatch = nil
end

function RankingManager.cancelMatch()
	activeMatch = nil
end

return RankingManager
