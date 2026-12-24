-- Le corps du jeu est bien porté par le joueur, et l'animation équipée passe par le serveur
local Sim = require("./roblox")
Sim.start({ studio = true })
Sim.run(1)
Sim.field = Sim.module("Config").Field
local player = Sim.addPlayer(-1, "Testeur")
Sim.startClient(player)
Sim.run(3)
Sim.services.ReplicatedStorage.RemoteEvents.EnterGame:FireServer()
Sim.run(1.5)
local body = player.Character:FindFirstChild("URFBody")
assert(body and #body:GetChildren() == 33, "corps incomplet")
assert(body.Face:FindFirstChild("URFFace"), "visage absent")
Sim.services.ReplicatedStorage.MatchState:SetAttribute("State", "Waiting")
Sim.press("URF_Dribble")
Sim.run(0.3)
assert(player.Character:GetAttribute("Pose") == "Wave", "animation non jouée")
assert(player.Character.RightUpperArm.RightShoulder.Transform.Position.Magnitude < 0.01, "épaule déplacée")
print("corps, visage et animation : OK")
for _, line in Sim.problems() do
	print(line)
end
