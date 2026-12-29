-- Bruits de pas de tout le monde, selon la matière du sol. Remplace le son de course de Roblox.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sounds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sounds"))

local Footsteps = {}

local STRIDE = 5.4 -- studs entre deux pas
local HEARING = 75
local M = Enum.Material
local SURFACE = {
	[M.Wood] = "wood", [M.WoodPlanks] = "wood",
	[M.Marble] = "tile", [M.Glass] = "tile", [M.SmoothPlastic] = "tile",
	[M.Fabric] = "carpet", [M.Carpet] = "carpet",
	[M.Metal] = "metal", [M.DiamondPlate] = "metal", [M.CorrodedMetal] = "metal",
	[M.Snow] = "ground", [M.Grass] = "ground", [M.Ground] = "ground",
}

local random = Random.new()

function Footsteps.play(position, material, volume)
	local step = Sounds.Steps[SURFACE[material] or "hard"]
	local holder = Instance.new("Attachment")
	holder.WorldPosition = position
	holder.Parent = workspace.Terrain
	local function add(set, factor)
		local sound = Instance.new("Sound")
		sound.SoundId = set[1][random:NextInteger(1, #set[1])]
		sound.Volume = set[2] * factor
		sound.PlaybackSpeed = set[3] * random:NextNumber(0.9, 1.1)
		sound.RollOffMinDistance = 9
		sound.RollOffMaxDistance = HEARING
		sound.Parent = holder
		sound:Play()
	end
	add(step, volume or 1)
	if step == Sounds.Steps.wood and random:NextNumber() < 0.12 then
		add(Sounds.Steps.creak, volume or 1)
	end
	Debris:AddItem(holder, 3)
end

-- Un faux pas : même son qu'un vrai, celui du sol qui se trouve vraiment là
local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include
function Footsteps.at(position, volume)
	local map = workspace:FindFirstChild("Map")
	if not map then
		return
	end
	ground.FilterDescendantsInstances = { map }
	local floor = workspace:Raycast(position + Vector3.new(0, 2.5, 0), Vector3.new(0, -7, 0), ground)
	if floor then
		Footsteps.play(floor.Position, floor.Material, volume)
	end
end

function Footsteps.start()
	local walkers = {} -- [HumanoidRootPart] = { dernière position, distance parcourue }
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local clock = 0
	RunService.Heartbeat:Connect(function(dt)
		clock += dt
		if clock < 0.05 then
			return
		end
		clock = 0
		local map = workspace:FindFirstChild("Map")
		if not map then
			return
		end
		params.FilterDescendantsInstances = { map }
		local ear = workspace.CurrentCamera.CFrame.Position
		for _, model in workspace:GetChildren() do
			local root = model:IsA("Model") and model:FindFirstChild("HumanoidRootPart")
			local humanoid = root and model:FindFirstChildOfClass("Humanoid")
			if not humanoid or humanoid.Health <= 0 or model:GetAttribute("Beast") or model:GetAttribute("Ghost") then
				continue
			end
			local default = root:FindFirstChild("Running")
			if default and default:IsA("Sound") then
				default.Volume = 0
			end
			local walker = walkers[root]
			if not walker then
				walkers[root] = { root.Position, 0 }
				continue
			end
			local moved = ((root.Position - walker[1]) * Vector3.new(1, 0, 1)).Magnitude
			walker[1] = root.Position
			-- Un grand saut est une téléportation, pas un pas
			walker[2] = if moved > 6 or root.Anchored then 0 else walker[2] + moved
			if walker[2] >= STRIDE and (root.Position - ear).Magnitude < HEARING then
				walker[2] = 0
				local floor = workspace:Raycast(root.Position, Vector3.new(0, -5, 0), params)
				if floor then
					local mine = model == Players.LocalPlayer.Character
					-- À pas de loup, on n'entend presque rien, et le Traqueur non plus
					Footsteps.play(floor.Position, floor.Material, (if mine then 0.8 else 1) * (if moved < 0.55 then 0.2 else 1))
				end
			end
		end
		for root in walkers do
			if not root.Parent then
				walkers[root] = nil
			end
		end
	end)
end

return Footsteps
