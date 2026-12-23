-- Match du serveur avec un vrai joueur et des joueurs ordinateur, serveur + client
local Sim = require("./roblox")
Sim.seed = tonumber((require("@lune/process").args)[1]) or 1
Sim.start({ studio = true })
Sim.run(1)
Sim.field = Sim.module("Config").Field
local player = Sim.addPlayer(-1, "Testeur")
Sim.startClient(player)
Sim.run(3)
local state = Sim.services.ReplicatedStorage.MatchState
local remotes = Sim.services.ReplicatedStorage.RemoteEvents
remotes.EnterGame:FireServer()
local ball = Sim.services.Workspace.Football.Ball
local BallManager = Sim.module("BallManager")
local TeamManager = Sim.module("TeamManager")
local owners, last, spread, samples = {}, nil, 0, 0
local seen, events = {}, {}
Sim.onClientMessage = function(_, name, event, payload)
	if name == "MatchNotify" then
		local key = event
			.. (
				(event == "Goal" and "/" .. payload.team .. "/" .. tostring(payload.how))
				or (event == "Foul" and "/" .. payload.foul .. "/" .. payload.restart .. "/" .. payload.card)
				or (event == "Action" or event == "Skill") and "/" .. payload.kind
				or ""
			)
		events[key] = (events[key] or 0) + 1
	end
end
local t0 = os.clock()
Sim.run(tonumber((require("@lune/process").args)[2]) or 340, function()
	local s = state:GetAttribute("State")
	seen[s] = (seen[s] or 0) + 1
	local owner = BallManager.getOwner()
	if owner ~= last then
		last = owner
		if owner then
			owners[owner.DisplayName] = (owners[owner.DisplayName] or 0) + 1
		end
	end
end)
print("durée réelle", os.clock() - t0)
print(
	"score",
	state:GetAttribute("ScoreHome"),
	state:GetAttribute("ScoreAway"),
	"bots",
	#TeamManager.getSquad("Home"),
	#TeamManager.getSquad("Away")
)
for k, v in seen do
	print("  état", k, v / 30)
end
for k, v in owners do
	print("  porteur", k, v)
end
print("interface", #player.PlayerGui:GetDescendants())
for k, v in events do
	print("  évènement", k, v)
end
for k, v in Sim.sent do
	print("  message", k, v)
end
for _, line in Sim.problems() do
	print(line)
end
