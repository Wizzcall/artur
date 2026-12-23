-- Dans Studio : créer un club, jouer le championnat contre l'ordinateur, retour au menu. Et une célébration debout.
local Sim = require("./roblox")
local Bot = {}
Sim.start({ studio = true })
Sim.run(0.5)
Sim.field = Sim.module("Config").Field
local player = Sim.addPlayer(-1, "Testeur")
local client = Sim.startClient(player)
Sim.run(2)
local remotes = Sim.services.ReplicatedStorage.RemoteEvents
local state = Sim.services.ReplicatedStorage.MatchState
local function send(...)
	Sim.currentClient = player
	remotes.ClubAction:FireServer(...)
	Sim.run(1.5)
end
assert(Sim.services.Workspace:FindFirstChild("URF_LockerRoom"), "vestiaire absent au menu")
send("Create", "Étoile Test", "ET", "TROC")
send("Ready", "League")
Sim.run(12)
print(state:GetAttribute("Mode"), state:GetAttribute("HomeName"), "contre", state:GetAttribute("AwayName"))
assert(not Sim.services.Workspace:FindFirstChild("URF_LockerRoom"), "vestiaire resté en match")
local poses = 0
Sim.run(420, function()
	for _, bot in Sim.services.Workspace.URF_Bots:GetChildren() do
		if (bot:GetAttribute("PoseCount") or 0) > 0 and not Bot[bot] then
			Bot[bot] = true
			poses += 1
		end
	end
end, function()
	return player:GetAttribute("InGame") ~= true
end)
Sim.run(3)
local id = Sim.module("DataManager").getData(player).Club
local club = Sim.stores["DS:URF_Clubs_v1"]["Club_" .. id]
print(
	club.Name,
	club.LastMatch and (club.LastMatch.For .. "-" .. club.LastMatch.Against .. " " .. club.LastMatch.Message),
	"joués",
	club.Played
)
print(
	"bots qui ont fêté un but",
	poses,
	"mode",
	state:GetAttribute("Mode"),
	"vestiaire revenu",
	Sim.services.Workspace:FindFirstChild("URF_LockerRoom") ~= nil,
	client ~= nil
)
for _, line in Sim.problems() do
	print(line)
end
