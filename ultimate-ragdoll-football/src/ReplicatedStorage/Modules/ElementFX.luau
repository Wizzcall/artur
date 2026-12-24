--[[
	ElementFX (ModuleScript, côté client) — ReplicatedStorage/Modules/ElementFX
	Le feu et la foudre de la bande-annonce autour d'un joueur : geste spécial et duel des capitaines.
	ElementFX.attach(root, "Fire" | "Lightning", quality) renvoie une fonction qui éteint l'effet.
	quality : 1 (léger) à 3. Un effet s'arrête aussi tout seul si le personnage disparaît.
]]

local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")

local ElementFX = {}

local BLUE, ICE = Color3.fromRGB(60, 150, 255), Color3.fromRGB(205, 235, 255)
local RATE = 1 / 15 -- un nouvel éclair toutes les 0,07 s : au-delà, on ne voit qu'un bruit
local SEGMENTS = 6

local function segment(parent, thickness, color)
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Size = Vector3.new(thickness, thickness, 1)
	part.Transparency = 1
	part.Parent = parent
	return part
end

-- Ligne brisée de from à to, posée sur les pièces données
local function bolt(parts, from, to, jitter)
	local previous = from
	for index, part in parts do
		local goal = from:Lerp(to, index / #parts)
		if index < #parts then
			goal += Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * jitter
		end
		local offset = goal - previous
		if offset.Magnitude > 0.01 then
			part.Size = Vector3.new(part.Size.X, part.Size.Y, offset.Magnitude)
			part.CFrame = CFrame.lookAt(previous + offset / 2, goal)
			part.Transparency = 0.05
		end
		previous = goal
	end
end

local function folder()
	local found = workspace.CurrentCamera:FindFirstChild("URF_Elements")
	if not found then
		found = Instance.new("Folder")
		found.Name = "URF_Elements"
		found.Parent = workspace.CurrentCamera
	end
	return found
end

local function lamp(root, color, range)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = color, range, 3
	light.Parent = root
	return light
end

local function lightning(root, quality)
	local arcs = {}
	for index = 1, 2 + quality * 2 do
		arcs[index] = {}
		for piece = 1, SEGMENTS do
			arcs[index][piece] = segment(folder(), 0.07, index % 3 == 0 and ICE or BLUE)
		end
	end
	local light = lamp(root, BLUE, 16)
	local clock = 0
	local connection = RunService.Heartbeat:Connect(function(dt)
		clock -= dt
		if clock > 0 or not root.Parent then
			return
		end
		clock = RATE
		light.Brightness = 2 + math.random() * 3
		for _, parts in arcs do
			local angle = math.random() * math.pi * 2
			local near = Vector3.new(math.cos(angle) * 1.4, math.random() * 5.4 - 2.8, math.sin(angle) * 1.4)
			local far = Vector3.new(math.cos(angle + 1.3) * 2.6, math.random() * 6 - 2.8, math.sin(angle + 1.3) * 2.6)
			bolt(parts, root.Position + near, root.Position + far, 1.3)
		end
	end)
	return function()
		connection:Disconnect()
		light:Destroy()
		for _, parts in arcs do
			for _, part in parts do
				part:Destroy()
			end
		end
	end
end

local function fire(root, quality)
	local feet = Instance.new("Attachment")
	feet.Position = Vector3.new(0, -2.6, 0)
	feet.Parent = root
	local flames = Instance.new("ParticleEmitter")
	flames.Texture = "rbxasset://textures/particles/fire_main.dds"
	flames.Color = ColorSequence.new(Color3.fromRGB(255, 214, 90), Color3.fromRGB(255, 70, 20))
	flames.LightEmission, flames.LightInfluence = 0.9, 0
	flames.Lifetime = NumberRange.new(0.45, 0.85)
	flames.Speed = NumberRange.new(6, 11)
	flames.SpreadAngle = Vector2.new(18, 18)
	flames.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.5),
		NumberSequenceKeypoint.new(0.35, 2.3),
		NumberSequenceKeypoint.new(1, 0.2),
	})
	flames.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(0.3, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	flames.Rotation, flames.RotSpeed = NumberRange.new(-30, 30), NumberRange.new(-60, 60)
	flames.Rate = 22 * quality
	flames.Parent = feet
	local sparks = Instance.new("ParticleEmitter")
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 190, 70), Color3.fromRGB(255, 80, 20))
	sparks.LightEmission = 1
	sparks.Lifetime = NumberRange.new(0.6, 1.2)
	sparks.Speed = NumberRange.new(8, 16)
	sparks.SpreadAngle = Vector2.new(35, 35)
	sparks.Size = NumberSequence.new(0.22, 0)
	sparks.Rate = 14 * quality
	sparks.Parent = feet
	local light = lamp(root, Color3.fromRGB(255, 130, 50), 18)
	local connection = RunService.Heartbeat:Connect(function()
		light.Brightness = 3 + math.sin(os.clock() * 23) * 0.8
	end)
	return function()
		connection:Disconnect()
		light:Destroy()
		-- Les dernières flammes finissent de monter
		flames.Enabled, sparks.Enabled = false, false
		Debris:AddItem(feet, 1.3)
	end
end

function ElementFX.attach(root, element, quality)
	quality = math.clamp(quality or 2, 1, 3)
	local stop = element == "Fire" and fire(root, quality) or lightning(root, quality)
	local done = false
	local function finish()
		if not done then
			done = true
			stop()
		end
	end
	root.Destroying:Once(finish)
	return finish
end

-- Un grand éclair tombe du ciel sur ce point
function ElementFX.strike(position)
	local parts = {}
	for index = 1, 12 do
		parts[index] = segment(folder(), 0.55, ICE)
		Debris:AddItem(parts[index], 0.22)
	end
	bolt(parts, position + Vector3.new(-6, 70, -8), position, 8)
end

return ElementFX
