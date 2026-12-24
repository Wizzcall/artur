-- Météo choisie avant le match : demande vérifiée, appliquée au coup d'envoi, vote à plusieurs, hasard.
local Sim = require("./roblox")
Sim.start({ studio = true })
Sim.run(1)
local failures = 0
local function check(name, ok, detail)
	print(ok and "  ✓" or "  ✗", name, detail == nil and "" or tostring(detail))
	failures += ok and 0 or 1
end
local state = Sim.services.ReplicatedStorage.MatchState
local remotes = Sim.services.ReplicatedStorage.RemoteEvents
local Data, Stadium, Ball = Sim.module("DataManager"), Sim.module("StadiumManager"), Sim.module("BallManager")
local Weather = Sim.module("WeatherManager")
local player = Sim.addPlayer(-1, "Testeur")
local client = Sim.startClient(player)
Sim.run(3)

check("nouvelle fiche : hasard", Data.getData(player).Weather == "Random")
local tiles = {}
for _, item in player.PlayerGui:GetDescendants() do
	if item:IsA("TextButton") and (item.Name == "Storm" or item.Name == "Random") then
		table.insert(tiles, item)
	end
end
check("choix présent dans la fenêtre JOUER", #tiles == 2, #tiles)
for _, item in tiles do
	if item.Name == "Storm" then
		Sim.click(item)
		break
	end
end
Sim.run(1)
check("clic : demande enregistrée", Data.getData(player).Weather == "Storm")
remotes.ChooseWeather:FireServer("Tornado")
remotes.ChooseWeather:FireServer({})
Sim.run(1)
check("demandes invalides refusées", Data.getData(player).Weather == "Storm")

remotes.EnterGame:FireServer()
Sim.run(6)
check("match lancé avec l'orage", state:GetAttribute("Weather") == "Storm", state:GetAttribute("State"))
local arena = Sim.services.Workspace.Stadiums.Arena
check("pelouse brillante", arena.Pitch.Stripe0.Reflectance > 0.1)
local bolts = 0
Sim.run(40, function()
	bolts += Sim.services.Workspace:FindFirstChild("URF_Bolt") and 1 or 0
end)
check("éclairs", bolts > 0, bolts)

-- En plein match, le changement attend le suivant
while state:GetAttribute("State") == "Waiting" do
	Sim.run(1)
end
Sim.run(3)
remotes.ChooseWeather:FireServer("Snow")
Sim.run(1)
check("en plein match : pas de changement", state:GetAttribute("Weather") == "Storm", state:GetAttribute("State"))
check("demande gardée pour le suivant", Data.getData(player).Weather == "Snow")
Stadium.applyWanted()
check("match suivant : neige", state:GetAttribute("Weather") == "Snow" and state:GetAttribute("WeatherName") == "Neige")
check("pelouse blanche", arena.Pitch.Stripe0.Color.R > 0.6, arena.Pitch.Stripe0.Color)
check("lignes lisibles", arena.Lines:GetChildren()[1].Color.B > 0.8)

-- À plusieurs : la plus demandée gagne ; « Hasard » et les joueurs au menu ne votent pas
local others = {}
for index, choice in { "Rain", "Rain", "Random" } do
	local other = Sim.addPlayer(-1 - index, "Joueur" .. index)
	others[index] = other
	Sim.run(1)
	Data.update(other, function(data)
		data.Weather = choice
	end)
end
check("joueurs au menu : pas comptés", Weather.wanted() == "Snow", Weather.wanted())
for _, other in others do
	other:SetAttribute("InGame", true)
end
check("la plus demandée gagne", Weather.wanted() == "Rain", Weather.wanted())
for _, other in others do
	other:SetAttribute("InGame", false)
end

-- Retour au hasard : nouveau tirage, jamais bloqué sur la dernière demande
Data.update(player, function(data)
	data.Weather = "Random"
end)
check("hasard : aucune demande", Weather.wanted() == nil)
local seen, count = {}, 0
for _ = 1, 60 do
	Stadium.applyWanted(true)
	seen[state:GetAttribute("Weather")] = true
end
for _ in seen do
	count += 1
end
check("hasard : toutes les météos sortent", count == 6, count)
Stadium.applyWanted()
local kept = state:GetAttribute("Weather")
Stadium.applyWanted()
check("hasard : stable avant le match", state:GetAttribute("Weather") == kept)
for _, id in Sim.module("StadiumDefinitions").WeatherOrder do
	Stadium.setWeather(id)
	Sim.run(1.5)
end
check("ballon présent", Ball.getBall() ~= nil and client ~= nil)
for _, message in Sim.errors do
	check("erreur", false, message)
end
print(failures == 0 and "MÉTÉO OK" or failures .. " ÉCHEC(S)")
if failures > 0 then
	require("@lune/process").exit(1)
end
