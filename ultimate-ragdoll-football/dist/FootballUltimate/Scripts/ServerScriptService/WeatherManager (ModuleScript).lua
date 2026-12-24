--[[
	WeatherManager (ModuleScript) — ServerScriptService/WeatherManager
	Météo choisie par les joueurs avant le match.
	  - Chaque joueur demande une météo, ou « Hasard ». Le serveur vérifie la demande et la garde dans sa fiche.
	  - Avant le coup d'envoi, la météo la plus demandée par les joueurs sur le terrain est appliquée
	    (égalité : tirage au sort entre les premières). « Hasard » ne vote pas.
	  - Sans demande précise : tirage au sort (StadiumDefinitions.rollWeather).
	  - Pendant l'attente ou l'entraînement, le changement est immédiat ; pendant un match, il attend le suivant.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StadiumDefinitions = require(ReplicatedStorage.Modules.StadiumDefinitions)

local WeatherManager = {}

local LIVE = { Waiting = true, Training = true, FreePlay = true }

local deps -- { Remotes, Security, DataManager, StadiumManager }
local rng = Random.new()

-- Météo voulue par les joueurs sur le terrain, ou nil si tout le monde s'en remet au hasard
function WeatherManager.wanted()
	local votes = {}
	for _, player in Players:GetPlayers() do
		local data = player:GetAttribute("InGame") == true and deps.DataManager.getData(player)
		if data and data.Weather ~= StadiumDefinitions.RandomChoice then
			table.insert(votes, data.Weather)
		end
	end
	return StadiumDefinitions.countVotes(votes, rng)
end

local function onChoose(player, choice)
	if not deps.Security.allow(player, "ChooseWeather", 2, 6) then
		return
	end
	if not StadiumDefinitions.isWeatherChoice(choice) then
		deps.Security.flag(player, "ChooseWeather invalide")
		return
	end
	deps.DataManager.update(player, function(data)
		data.Weather = choice
	end)
	local state = ReplicatedStorage:FindFirstChild("MatchState")
	if player:GetAttribute("InGame") == true and state and LIVE[state:GetAttribute("State")] then
		deps.StadiumManager.applyWanted(choice == StadiumDefinitions.RandomChoice)
	end
end

function WeatherManager.init(dependencies)
	deps = dependencies
	deps.StadiumManager.setWeatherSource(WeatherManager.wanted)
	deps.Remotes.ChooseWeather.OnServerEvent:Connect(onChoose)
end

return WeatherManager
