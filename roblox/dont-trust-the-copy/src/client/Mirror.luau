-- Le Test du miroir : les gestes des deux suspects, animés chez chaque joueur pour rester fluides.
-- Les suspects sont ancrés sur leur estrade : on ne fait bouger que l'image, jamais leur position réelle.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Creature = require(Shared:WaitForChild("Creature"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Sfx = require(Shared:WaitForChild("Sfx"))

local Mirror = {}

local TIME = 1.1
local homes = {} -- racine -> { place de départ, lien }

local function hold(k) -- monte, tient la pose, redescend
	return math.clamp(math.min(k / 0.22, (1 - k) / 0.3), 0, 1)
end

-- Chaque geste : le corps, et les articulations quand l'avatar en a
local MOVES = {
	reach = {
		body = function(k)
			return CFrame.Angles(-0.12 * hold(k), 0, 0)
		end,
		joints = { LeftShoulder = Vector3.new(1.5, 0, 0), RightShoulder = Vector3.new(1.5, 0, 0) },
	},
	turn = {
		body = function(k)
			return CFrame.Angles(0, hold(k) * math.pi, 0)
		end,
	},
	bow = {
		body = function(k)
			return CFrame.new(0, -0.4 * hold(k), 0) * CFrame.Angles(-0.8 * hold(k), 0, 0)
		end,
		joints = { Neck = Vector3.new(-0.7, 0, 0) },
	},
}

function Mirror.gesture(data)
	local root = data.model and data.model:FindFirstChild("HumanoidRootPart")
	local move = MOVES[data.move]
	if not root or not root.Anchored or not move then
		return
	end
	local entry = homes[root]
	if entry then
		entry.link:Disconnect()
	else
		entry = { home = root.CFrame }
		homes[root] = entry
	end
	local joints = {}
	for _, joint in if move.joints then data.model:GetDescendants() else {} do
		if joint:IsA("Motor6D") and move.joints[joint.Name] then
			joints[joint] = move.joints[joint.Name]
		end
	end
	local start = os.clock()
	-- PreSimulation : après les animations de Roblox, sinon elles remettent les bras en place
	entry.link = RunService.PreSimulation:Connect(function()
		local k = (os.clock() - start) / TIME
		if k >= 1 or not root.Parent or not root.Anchored then
			entry.link:Disconnect()
			homes[root] = nil
			if root.Parent and root.Anchored then
				root.CFrame = entry.home
			end
			return
		end
		root.CFrame = entry.home * move.body(k)
		for joint, turn in joints do
			local a = turn * hold(k)
			joint.Transform = CFrame.Angles(a.X, a.Y, a.Z)
		end
	end)
end

-- La lumière saute. Une fraction de seconde, il est derrière les deux suspects : exactement au milieu,
-- pour ne désigner personne.
function Mirror.shade(gui, at, look)
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3, back.BorderSizePixel, back.ZIndex = Color3.new(0, 0, 0), 0, 3
	back.Parent = gui
	local rig = Creature.build(look)
	rig.model.Name = "MirrorShade"
	local lamp = Instance.new("Part")
	lamp.Size, lamp.Transparency = Vector3.one * 0.1, 1
	lamp.Anchored, lamp.CanCollide, lamp.CanQuery, lamp.CanTouch = true, false, false, false
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromRGB(200, 214, 255), 22, 5, false
	light.Parent = lamp
	lamp.Parent = rig.model
	task.spawn(function()
		task.wait(0.7)
		local ground = CFrame.lookAt(at, at + Vector3.new(0, 0, 1))
		local face = Creature.pose(rig, ground, 0, 0, 0.8, 0.5, 1.1)
		lamp.Position = face + Vector3.new(0, -1, 2.4)
		rig.model.Parent = workspace.CurrentCamera
		back.BackgroundTransparency = 1
		Sfx.play(Sounds.Monster.cry, 1.7, nil, 0.85)
		Sfx.play(Sounds.Dread.hit, 1.3, nil, 1)
		local start = os.clock()
		while os.clock() - start < 0.42 do
			Creature.pose(rig, ground, 0, 0, 0.8, math.random() * 1.2 - 0.6, 1.1)
			task.wait()
		end
		back.BackgroundTransparency = 0
		rig.model:Destroy()
		task.wait(0.35)
		back:Destroy()
	end)
end

-- Fin du test : personne ne reste figé dans une pose
function Mirror.stop()
	for root, entry in homes do
		entry.link:Disconnect()
		if root.Parent and root.Anchored then
			root.CFrame = entry.home
		end
	end
	homes = {}
end

-- Code secret « regard » : tous les autres tournent la tête vers toi
function Mirror.stare(seconds)
	local link
	local stop = os.clock() + seconds
	link = RunService.PreSimulation:Connect(function()
		local me = Players.LocalPlayer.Character
		local head = me and me:FindFirstChild("Head")
		if os.clock() > stop then
			link:Disconnect()
			return
		end
		for _, other in Players:GetPlayers() do
			local model = other ~= Players.LocalPlayer and other.Character
			local theirs = model and model:FindFirstChild("Head")
			local torso = model and model:FindFirstChild("UpperTorso")
			local neck = theirs and theirs:FindFirstChild("Neck")
			if head and torso and neck and neck:IsA("Motor6D") then
				local aim = torso.CFrame:PointToObjectSpace(head.Position)
				neck.Transform = CFrame.Angles(0, math.atan2(-aim.X, -aim.Z), 0) -- même à l'envers
			end
		end
	end)
	return function()
		link:Disconnect()
	end
end

return Mirror
