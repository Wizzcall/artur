-- Carrière dans Studio simulé : création, semaine, puis un match (args : graine, Moments | Match)
local Sim = require("./roblox")
local args = require("@lune/process").args
Sim.seed = tonumber(args[1]) or 1
math.randomseed(Sim.seed)
local kind = args[2] or "Moments"
Sim.start({ studio = true })
Sim.run(0.5)
Sim.field = Sim.module("Config").Field
local player = Sim.addPlayer(-1, "Testeur")
if args[3] ~= "server" then
	Sim.startClient(player)
else
	Sim.currentClient = player
end
Sim.run(2)
local remote = Sim.services.ReplicatedStorage.RemoteEvents.CareerAction
local state = Sim.services.ReplicatedStorage.MatchState
local Data = Sim.module("DataManager")
local Nations = Sim.module("NationData")
local events = {}
Sim.onClientMessage = function(_, _, event, payload)
	if event == "Moment" then
		print(string.format("  %d' %s", payload.minute, payload.title))
	elseif event == "MomentResult" then
		print("      → " .. payload.text, payload.note)
	elseif type(event) == "string" then
		events[event] = (events[event] or 0) + 1
	end
end
local function act(...)
	remote:FireServer(...)
	Sim.run(0.6)
end
act("Create", "FRA", Nations.SmallTowns[1].id)
act("Activity", "Shoot")
act("Activity", "Rest")
act("Event", 1)
if args[4] == "bench" then
	Data.getData(player).Career.Coach = 10
end
act("Play", kind)
local BallManager, TeamManager = Sim.module("BallManager"), Sim.module("TeamManager")
local V3 = Sim.rbx.Vector3
local done = Sim.run(kind == "Match" and 420 or 260, function()
	if state:GetAttribute("State") ~= "Playing" or not TeamManager.getTeamKey(player) then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local owner, ball = BallManager.getOwner(), BallManager.getBall()
	if not root then
		return
	end
	local humanoid = player.Character.Humanoid
	if owner == player then
		local offset = V3.new(110, 3, math.random(-10, 10)) - root.Position
		humanoid:Move(offset.Unit)
		if offset.Magnitude < 48 then
			BallManager.kick(player, "Shot", 0.75, offset.Unit, 0)
		end
	else
		local offset = ball.Position - root.Position
		humanoid:Move(offset.Magnitude > 2 and offset.Unit or V3.zero)
	end
end, function()
	return Data.getData(player).Career.Matches > 0
end)
local career = Data.getData(player).Career
local r = career.LastResult
if r then
	print(
		string.format(
			"%s %s %d-%d %s · note %.1f · %d but(s) %d passe(s) %d tacle(s) · salaire %d · %s",
			r.Title,
			r.Home,
			r.For,
			r.Against,
			r.Away,
			r.Note,
			r.Goals,
			r.Assists,
			r.Tackles,
			r.Pay,
			r.Message
		)
	)
end
Sim.run(16)
print(
	"terminé",
	done,
	"phase",
	career.Phase,
	career.Round,
	"mode",
	state:GetAttribute("ModeId"),
	"en jeu",
	player:GetAttribute("InGame"),
	"attribut tir",
	Sim.module("PlayerAttributes").get(player).Power
)
act("Play", "Simulate")
print("simulé : journée", career.Round, "matchs", career.Matches)
for _, line in Sim.problems() do
	print(line)
end
