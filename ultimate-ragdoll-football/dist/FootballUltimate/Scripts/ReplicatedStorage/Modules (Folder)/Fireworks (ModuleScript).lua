--[[
	Fireworks (ModuleScript, côté client) — ReplicatedStorage/Modules/Fireworks
	Feux d'artifice au-dessus des tribunes, gerbes d'étincelles et confettis : buts, entrée des joueurs, victoire.
	La quantité suit RÉGLAGES → Qualité des effets.
]]

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Config = require(script.Parent.Config)
local SoundKit = require(script.Parent.SoundKit)

local Fireworks = {}

local WHITE, GOLD = Color3.new(1, 1, 1), Color3.fromRGB(255, 215, 90)

function Fireworks.quality()
	return Players.LocalPlayer:GetAttribute("Setting_EffectsQuality") or 2
end

local function amount(count)
	return math.max(1, math.floor(count * ({ 0.35, 0.75, 1 })[Fireworks.quality()]))
end

local function holder()
	local folder = workspace.CurrentCamera:FindFirstChild("URF_Fireworks")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "URF_Fireworks"
		folder.Parent = workspace.CurrentCamera
	end
	return folder
end

local function point(position)
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Transparency = 1
	part.Size = Vector3.one * 0.2
	part.Position = position
	part.Parent = holder()
	return part
end

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	for key, value in props do
		e[key] = value
	end
	e.Parent = parent
	return e
end

local function firework(position, color)
	local rocket = point(position)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0.3, 0, 0), Vector3.new(-0.3, 0, 0)
	a0.Parent, a1.Parent = rocket, rocket
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Color = ColorSequence.new(color)
	trail.Lifetime, trail.LightEmission, trail.FaceCamera = 0.5, 1, true
	trail.Transparency = NumberSequence.new(0, 1)
	trail.Parent = rocket
	local top = position + Vector3.new(math.random(-14, 14), math.random(55, 85), math.random(-14, 14))
	TweenService:Create(rocket, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = top })
		:Play()
	Debris:AddItem(rocket, 1.6)
	SoundKit.play("Firework", nil, 0.5 + math.random() * 0.5)
	task.delay(0.8, function()
		for _, info in { { color, 70 }, { WHITE, 30 } } do
			local part = point(top)
			emitter(part, {
				Color = ColorSequence.new(info[1]),
				Lifetime = NumberRange.new(0.9, 1.6),
				Speed = NumberRange.new(28, 46),
				SpreadAngle = Vector2.new(180, 180),
				Size = NumberSequence.new(1.1, 0),
				LightEmission = 1,
				Drag = 2,
				Acceleration = Vector3.new(0, -14, 0),
			}):Emit(amount(info[2]))
			Debris:AddItem(part, 2.5)
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness = info[1], 60, 4
			light.Parent = part
			TweenService:Create(light, TweenInfo.new(1), { Brightness = 0 }):Play()
		end
	end)
end

-- count fusées, des deux côtés du terrain
function Fireworks.show(color, count)
	local field = Config.Field
	task.spawn(function()
		for i = 1, amount(count) do
			local side = i % 2 == 0 and 1 or -1
			firework(
				field.Center
					+ Vector3.new(
						(math.random() - 0.5) * field.Length,
						field.WallHeight * 0.6,
						side * (field.Width / 2 + 20)
					),
				i % 3 == 0 and GOLD or color
			)
			task.wait(0.22)
		end
	end)
end

-- Colonne d'étincelles dorées posée au sol
function Fireworks.fountain(position, seconds)
	local part = point(position)
	local sparks = emitter(part, {
		Color = ColorSequence.new(GOLD, Color3.fromRGB(255, 120, 30)),
		Lifetime = NumberRange.new(0.7, 1.1),
		Speed = NumberRange.new(24, 34),
		SpreadAngle = Vector2.new(7, 7),
		EmissionDirection = Enum.NormalId.Top,
		Size = NumberSequence.new(0.45, 0.05),
		LightEmission = 1,
		Acceleration = Vector3.new(0, -36, 0),
		Rate = amount(90),
	})
	task.delay(seconds, function()
		sparks.Enabled = false
	end)
	Debris:AddItem(part, seconds + 1.5)
end

-- Pluie de papiers aux couleurs données, au-dessus d'un point
function Fireworks.confetti(position, colors, seconds)
	local part = point(position + Vector3.new(0, 17, 0))
	part.Size = Vector3.new(30, 0.2, 24)
	for _, color in colors do
		local paper = emitter(part, {
			Color = ColorSequence.new(color),
			Lifetime = NumberRange.new(3, 4.5),
			Speed = NumberRange.new(2, 5),
			SpreadAngle = Vector2.new(40, 40),
			EmissionDirection = Enum.NormalId.Bottom,
			Size = NumberSequence.new(0.32),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-320, 320),
			Acceleration = Vector3.new(0, -3, 0),
			Drag = 1,
			Rate = amount(34),
		})
		task.delay(seconds, function()
			paper.Enabled = false
		end)
	end
	Debris:AddItem(part, seconds + 5)
end

return Fireworks
