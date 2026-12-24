--[[
	Caméra verrouillée et 5 touches, clavier seul : lune run tests/sim/controls.luau
	Virage, demi-tour, retour derrière le joueur, tirs cadrés depuis plusieurs endroits, côté choisi aux flèches.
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
local GoalkeeperManager = Sim.module("GoalkeeperManager")
local V3, CF = Sim.rbx.Vector3, Sim.rbx.CFrame
local failures = 0
local function check(label, ok, detail)
	if not ok then
		failures += 1
	end
	print(ok and "  ✓" or "  ✗ ÉCHEC", label, detail or "")
end
remotes.EnterGame:FireServer()
remotes.QueueJoin:FireServer("Training")
Sim.run(8)
remotes.TrainingAction:FireServer("Defenders", 0)
Sim.run(2)
local camera = Sim.services.Workspace.CurrentCamera
local function root()
	return player.Character.HumanoidRootPart
end
local function yawOf(v)
	return math.deg(math.atan2(-v.X, -v.Z))
end
local function gap(a, b)
	return math.abs((a - b + 180) % 360 - 180)
end
local function behind()
	return gap(yawOf(camera.CFrame.LookVector), yawOf(root().CFrame.LookVector))
end
local function place(x, z, lookX)
	local position = V3.new(x, root().Position.Y, z)
	root().CFrame = CF.lookAt(position, position + V3.new(lookX or 1, 0, 0))
	root().AssemblyLinearVelocity = V3.zero
end

place(-60, 0)
Sim.run(0.3)
Sim.keys.Up = true
Sim.run(1)
check("avant : la caméra est derrière", behind() < 5, string.format("%.0f°", behind()))
local before = yawOf(camera.CFrame.LookVector)
Sim.keys.Right = true
Sim.run(0.6)
local turned = gap(yawOf(camera.CFrame.LookVector), before)
check("avant + droite : tout tourne", turned > 25, string.format("%.0f° en 0,6 s", turned))
Sim.keys.Right = nil
Sim.run(0.6)
check("la caméra est revenue derrière", behind() < 8, string.format("%.0f°", behind()))
before = yawOf(camera.CFrame.LookVector)
Sim.keys.Up = nil
Sim.keys.Down = true
Sim.run(1.2)
turned = gap(yawOf(camera.CFrame.LookVector), before)
check("arrière tenu : demi-tour", turned > 165 and behind() < 10, string.format("%.0f°", turned))
Sim.keys.Down = nil

-- Tirs
local goalX = Sim.field.Center.X + Sim.field.Length / 2
local ball = Sim.services.Workspace.Football.Ball
local function shoot(x, z, hold, key)
	for _ = 1, 25 do
		if state:GetAttribute("State") == "Training" and not ball.Anchored then
			break
		end
		Sim.run(0.5)
	end
	Sim.run(3.5) -- l.entraînement replace le ballon après un but
	place(x, z)
	ball.CFrame = CF.new(x + 2, Sim.field.Center.Y + 1.3, z)
	ball.AssemblyLinearVelocity = V3.zero
	Sim.run(0.35)
	if key then
		Sim.keys[key] = true
	end
	Sim.press("URF_Shoot")
	Sim.run(hold)
	Sim.press("URF_Shoot", true)
	Sim.keys[key or ""] = nil
	local crossZ, crossY, saved
	local start = Sim.now
	Sim.run(3.5, function()
		-- Le gardien est écarté : on mesure la visée, pas ses arrêts
		local keeper = GoalkeeperManager.getKeeper("Away")
		if keeper and keeper.Character then
			keeper.Character.HumanoidRootPart.CFrame = CF.new(-90, 3.5, 60)
		end
	end, function()
		local p = ball.Position
		if not crossZ and p.X > goalX then
			crossZ, crossY = p.Z, p.Y
		end
		local touch = ball:GetAttribute("OwnerId")
		if touch and touch ~= player.UserId then
			saved = true
		end
		return crossZ ~= nil or saved or (Sim.now > start + 0.5 and ball.AssemblyLinearVelocity.X < 1)
	end)
	local on = crossZ ~= nil
		and math.abs(crossZ - Sim.field.Center.Z) < Sim.field.GoalWidth / 2
		and crossY < Sim.field.Center.Y + Sim.field.GoalHeight
	return on, crossZ, crossY
end
local total, good = 0, 0
for _, spot in { { 85, 0 }, { 70, 20 }, { 70, -20 }, { 55, 0 }, { 60, 40 }, { 60, -40 }, { 35, 10 } } do
	for _, hold in { 0.35, 0.7, 1 } do
		local on, z, y = shoot(spot[1], spot[2], hold)
		total += 1
		good += on and 1 or 0
		print(
			string.format(
				"    x=%d z=%d charge %.2f : %s",
				spot[1],
				spot[2],
				hold,
				z and string.format("ligne z=%.1f y=%.1f", z, y)
					or string.format("pas passé, ballon en x=%.0f z=%.0f", ball.Position.X, ball.Position.Z)
			),
			on
		)
	end
end
check("tirs cadrés", good / total > 0.75, good .. "/" .. total)
local _, right = shoot(70, 0, 0.7, "Right")
local _, left = shoot(70, 0, 0.7, "Left")
print("    droite, gauche :", right, left)
check("la flèche choisit le côté", (right == nil or right > 0) and (left == nil or left < 0))
print(failures == 0 and "CAMÉRA ET TOUCHES OK" or failures .. " ÉCHEC(S)")
for _, line in Sim.problems() do
	print(line)
end
