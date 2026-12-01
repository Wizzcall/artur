--[[
	BallFX (LocalScript) — StarterPlayer/StarterPlayerScripts/BallFX
	Effets 100 % visuels côté client (aucun impact sur le gameplay serveur) :
	  - Ombre / repère au sol sous le ballon : indispensable pour juger un ballon aérien
	  - Traînée quand le ballon va vite (frappe puissante)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local football = workspace:WaitForChild("Football")
local ball = football:WaitForChild("Ball")

local marker = Instance.new("Part")
marker.Name = "BallMarker"
marker.Shape = Enum.PartType.Cylinder
marker.Anchored = true
marker.CanCollide = false
marker.CanQuery = false
marker.CanTouch = false
marker.CastShadow = false
marker.Material = Enum.Material.SmoothPlastic
marker.Color = Color3.fromRGB(10, 10, 10)
marker.Transparency = 0.55
marker.Parent = workspace.CurrentCamera -- objet local, jamais répliqué

-- Traînée : un petit support non physique qui suit le ballon sans tourner avec lui
local trailHolder = Instance.new("Part")
trailHolder.Name = "BallTrailHolder"
trailHolder.Size = Vector3.one * 0.2
trailHolder.Transparency = 1
trailHolder.Anchored = true
trailHolder.CanCollide = false
trailHolder.CanQuery = false
trailHolder.CanTouch = false
trailHolder.Parent = workspace.CurrentCamera

local a0 = Instance.new("Attachment")
a0.Position = Vector3.new(0, 0.6, 0)
a0.Parent = trailHolder
local a1 = Instance.new("Attachment")
a1.Position = Vector3.new(0, -0.6, 0)
a1.Parent = trailHolder

local trail = Instance.new("Trail")
trail.Attachment0 = a0
trail.Attachment1 = a1
trail.Lifetime = 0.25
trail.MinLength = 0.1
trail.FaceCamera = true
trail.LightEmission = 0.6
trail.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 200, 255))
trail.Transparency = NumberSequence.new(0.35, 1)
trail.WidthScale = NumberSequence.new(1, 0)
trail.Enabled = false
trail.Parent = trailHolder

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

RunService.RenderStepped:Connect(function()
	if not ball.Parent then
		return
	end
	local exclude = { ball, workspace.CurrentCamera }
	if player.Character then
		table.insert(exclude, player.Character)
	end
	rayParams.FilterDescendantsInstances = exclude

	local position = ball.Position
	local result = workspace:Raycast(position, Vector3.new(0, -80, 0), rayParams)
	if result then
		local height = position.Y - result.Position.Y
		local size = math.clamp(2.4 - height * 0.04, 1.2, 2.4)
		marker.Size = Vector3.new(0.05, size, size)
		marker.CFrame = CFrame.new(result.Position + Vector3.new(0, 0.04, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		marker.Transparency = height > 2 and 0.45 or 1
	else
		marker.Transparency = 1
	end

	trailHolder.CFrame = CFrame.new(position)
	trail.Enabled = ball.AssemblyLinearVelocity.Magnitude > 60
end)

-- Couleurs de la traînée choisies par le dernier tireur (cosmétique débloqué par niveau)
local DEFAULT_COLORS = trail.Color
local function refreshTrailColors()
	local colors = ball:GetAttribute("TrailColors")
	trail.Color = typeof(colors) == "ColorSequence" and colors or DEFAULT_COLORS
end
ball:GetAttributeChangedSignal("TrailColors"):Connect(refreshTrailColors)
refreshTrailColors()
