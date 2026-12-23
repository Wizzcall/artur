--[[
	Les deux entraînements, serveur + client : lune run tests/sim/training.luau [graine]
	Gardien, défenseurs, niveau, obstacles, parcours, cibles, demandes invalides, retour au match.
]]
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
local BallManager = Sim.module("BallManager")
local TeamManager = Sim.module("TeamManager")
local GoalkeeperManager = Sim.module("GoalkeeperManager")
local Training = Sim.module("TrainingDefinitions")
local ball = Sim.services.Workspace.Football.Ball

local failures = 0
function Sim.vector(x, y, z)
	return Sim.rbx.Vector3.new(x, y, z)
end
local function check(label, ok, detail)
	if not ok then
		failures += 1
	end
	print(ok and "  ✓" or "  ✗ ÉCHEC", label, detail or "")
end
local function count(team)
	return #TeamManager.getSquad(team)
end
local function attr(name)
	return state:GetAttribute("Training" .. name)
end

remotes.EnterGame:FireServer()
remotes.QueueJoin:FireServer("Training")
Sim.run(8)
print("FACE AU BUT", state:GetAttribute("State"), state:GetAttribute("StadiumName"))
check("seul avec le gardien", count("Home") == 1 and count("Away") == 1, count("Home") .. " / " .. count("Away"))
check("le gardien garde le but", GoalkeeperManager.getKeeper("Away") ~= nil)
for _, n in { 3, 4, 1, 0, 2 } do
	remotes.TrainingAction:FireServer("Defenders", n)
	Sim.run(2)
	check(n .. " défenseurs", count("Away") == 1 + n and attr("Defenders") == n, count("Away") - 1)
end
remotes.TrainingAction:FireServer("Level", 3)
for _, bad in { 5, -1, 1.5, 0 / 0, "3" } do
	remotes.TrainingAction:FireServer("Defenders", bad)
	Sim.run(1)
end
remotes.TrainingAction:FireServer("Place", "Cone")
remotes.TrainingAction:FireServer("Preset", "Slalom")
Sim.run(2)
check("demandes invalides refusées", count("Away") == 3 and attr("Obstacles") == 0 and attr("Level") == 3)
local root = player.Character.HumanoidRootPart
local nearest = math.huge
for _ = 1, 3 do -- refusé si un défenseur vient de renverser le joueur : il redemande
	remotes.TrainingAction:FireServer("BallToMe")
	Sim.run(1.5, function()
		nearest = math.min(nearest, (ball.Position - root.Position).Magnitude)
	end)
end
check("ballon à moi", nearest < 6, math.floor(nearest))

-- Le joueur attend : les défenseurs prennent le ballon puis le rendent
local taken, back, last = 0, 0, nil
Sim.run(60, function()
	local owner = BallManager.getOwner() or BallManager.getHolder()
	if owner and owner ~= last then
		if TeamManager.isBot(owner) then
			taken += 1
		elseif last ~= nil then
			back += 1
		end
		last = owner
	end
end)
check("les défenseurs jouent puis rendent le ballon", taken > 0 and back > 0, taken .. " pris, " .. back .. " rendus")

-- Tirs au but : le gardien réagit
local saves, goals = 0, 0
for index = 1, 12 do
	local before = state:GetAttribute("ScoreHome")
	local x = Sim.field.Center.X + Sim.field.Length / 2 - 40
	BallManager.reset(Sim.vector(x, 2, 0))
	BallManager.setFrozen(false)
	ball.AssemblyLinearVelocity = Sim.vector(95, 8, (index % 5 - 2) * 7)
	local caught = false
	Sim.run(3, function()
		caught = caught or BallManager.getHolder() ~= nil
	end)
	saves += caught and 1 or 0
	goals += state:GetAttribute("ScoreHome") > before and 1 or 0
end
print("  12 tirs :", goals, "buts,", saves, "prises de balle")

remotes.QueueJoin:FireServer("TrainingCourse")
Sim.run(8)
print("PARCOURS", state:GetAttribute("State"), state:GetAttribute("StadiumName"))
local folder = Sim.services.Workspace.URF_Training
check("personne en face", count("Away") == 0)
check(
	"slalom posé au départ",
	attr("Obstacles") == #Training.Presets.Slalom.list and #folder:GetChildren() == attr("Obstacles")
)
for id, preset in Training.Presets do
	remotes.TrainingAction:FireServer("Preset", id)
	Sim.run(0.5)
	check("parcours " .. preset.name, #folder:GetChildren() == #preset.list, #folder:GetChildren())
end
remotes.TrainingAction:FireServer("Clear")
Sim.run(0.5)
check("tout effacer", #folder:GetChildren() == 0 and attr("Hits") == 0)
for index, id in Training.ObstacleOrder do
	root = player.Character.HumanoidRootPart
	player.Character:PivotTo(root.CFrame + Sim.vector(0, 0, (index - 5) * 4 - (index == 1 and 0 or (index - 6) * 4)))
	remotes.TrainingAction:FireServer("Place", id)
	Sim.run(0.5)
end
check("les neuf obstacles posés", attr("Obstacles") == 9, attr("Obstacles"))
remotes.TrainingAction:FireServer("Place", "Target")
remotes.TrainingAction:FireServer("Undo")
Sim.run(0.5)
remotes.TrainingAction:FireServer("Place", "Bombe")
remotes.TrainingAction:FireServer("Defenders", 2)
Sim.run(0.5)
check("obstacle inconnu refusé", count("Away") == 0)
remotes.TrainingAction:FireServer("Keeper", true)
Sim.run(2)
check("gardien ajouté", count("Away") == 1 and GoalkeeperManager.getKeeper("Away") ~= nil)
remotes.TrainingAction:FireServer("Keeper", false)
Sim.run(2)
check("gardien retiré", count("Away") == 0)

remotes.TrainingAction:FireServer("Preset", "Slalom")
Sim.run(0.5)
local gate = Sim.field.Center.X + Sim.field.Length / 2 - 28
BallManager.reset(Sim.vector(gate - 12, 1.5, 0))
BallManager.setFrozen(false)
ball.AssemblyLinearVelocity = Sim.vector(50, 0, 0)
Sim.run(1)
check("ballon dans la porte : +1", attr("Hits") == 1, attr("Hits"))

for _ = 1, 60 do
	remotes.TrainingAction:FireServer("Place", "Cone")
end
Sim.run(1)
check("rafale de demandes limitée", attr("Obstacles") <= Training.MaxObstacles)

remotes.QueueJoin:FireServer("QuickMatch")
Sim.run(12)
check("retour au 5 contre 5", count("Home") == 5 and count("Away") == 5, count("Home") .. " / " .. count("Away"))
check("obstacles retirés", #folder:GetChildren() == 0 and attr("Kit") == "")
for _, line in Sim.problems() do
	if not string.find(line, "demande invalide", 1, true) then -- refus attendus
		failures += 1
		print(line)
	end
end
print(failures == 0 and "ENTRAÎNEMENTS OK" or failures .. " PROBLÈME(S)")
