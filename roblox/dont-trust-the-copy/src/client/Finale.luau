-- La scène de fin, au ralenti : le Double reprend son vrai visage, puis montre l'autre.
-- Les humains ont gagné : il tombe en cendres. Il a gagné : il vient vers toi.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Creature = require(Shared:WaitForChild("Creature"))
local Music = require(script.Parent:WaitForChild("Music"))
local Mutation = require(script.Parent:WaitForChild("Mutation"))

local Finale = {}

local TURN, LENGTH = 2.4, 6.5 -- instants de la transformation et de la fin
local HUMAN = 0.62
local random = Random.new()
local playing = false

local function frame(parent, position, size, color, z)
	local f = Instance.new("Frame")
	f.Position, f.Size = position, size
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = z
	f.Parent = parent
	return f
end

local function caption(parent, y, height, size)
	local text = Instance.new("TextLabel")
	text.AnchorPoint = Vector2.new(0.5, 0)
	text.Position = UDim2.fromScale(0.5, y)
	text.Size = UDim2.fromScale(0.86, height)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.GothamBlack
	text.TextScaled = true
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.3
	text.Text = ""
	text.ZIndex = 43
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.Parent = text
	text.Parent = parent
	return text
end

-- data = { stage, look, cry, humans } ; text = { before, name, result, detail }
function Finale.play(gui, data, text, done)
	if playing or not data.stage then
		return false
	end
	playing = true
	local camera = workspace.CurrentCamera
	local beforeView = camera.FieldOfView
	local layer = frame(gui, UDim2.new(), UDim2.fromScale(1, 1), Color3.new(0, 0, 0), 40)
	layer.BackgroundTransparency = 1
	local black = frame(layer, UDim2.new(), UDim2.fromScale(1, 1), Color3.new(0, 0, 0), 41)
	frame(layer, UDim2.new(), UDim2.fromScale(1, 0.1), Color3.new(0, 0, 0), 42)
	frame(layer, UDim2.fromScale(0, 0.86), UDim2.fromScale(1, 0.14), Color3.new(0, 0, 0), 42)
	local top = caption(layer, 0.12, 0.13, 74)
	local bottom = caption(layer, 0.875, 0.1, 40)
	bottom.Text = text.before

	local folder = Instance.new("Folder")
	folder.Name = "FinaleStage"
	folder.Parent = camera
	local spot = data.stage + Vector3.new(0, 0, 17)
	local facing = CFrame.lookAt(spot, spot - Vector3.new(0, 0, 1))
	local lampHolder = Instance.new("Part")
	lampHolder.Name = "FinaleLight"
	lampHolder.Size, lampHolder.Transparency = Vector3.one * 0.1, 1
	lampHolder.Anchored, lampHolder.CanCollide, lampHolder.CanQuery = true, false, false
	lampHolder.Position = spot + Vector3.new(4, 7, -6)
	lampHolder.Parent = folder
	local lamp = Instance.new("PointLight")
	lamp.Range, lamp.Brightness, lamp.Shadows = 24, 1.4, true
	lamp.Color = Color3.fromRGB(205, 220, 255)
	lamp.Parent = lampHolder
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Contrast, grade.Saturation = 0.2, -0.25
	grade.Parent = Lighting

	local rig = Creature.build(data.look or Mutation.map or "shadow")
	local ash = Instance.new("ParticleEmitter")
	ash.Texture = "rbxasset://textures/particles/smoke_main.dds"
	ash.Color = ColorSequence.new(Color3.fromRGB(40, 36, 40))
	ash.Size = NumberSequence.new(0.5, 0)
	ash.Lifetime = NumberRange.new(1.2, 2.2)
	ash.Speed = NumberRange.new(2, 5)
	ash.SpreadAngle = Vector2.new(60, 60)
	ash.Rate = 90
	ash.Enabled = false
	ash.Parent = rig.limbs.UpperTorso[1].part

	-- L'avatar arrive du serveur ; s'il tarde trop, la scène se joue sans lui
	local avatar
	local function fetch()
		local source = ReplicatedStorage:FindFirstChild("Finale")
		if avatar or not source then
			return
		end
		avatar = source:Clone()
		avatar:PivotTo(facing + Vector3.new(0, 3, 0))
		local root = avatar:FindFirstChild("HumanoidRootPart")
		local humanoid = avatar:FindFirstChildOfClass("Humanoid")
		if root and humanoid then
			avatar:PivotTo(facing + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0))
		end
		avatar.Parent = folder
	end

	Music.duck(true)
	local start = os.clock()
	local shoutOff, turned, lunged
	local connection
	local function finish()
		connection:Disconnect()
		if shoutOff then
			shoutOff(0.4)
		end
		folder:Destroy()
		rig.model:Destroy()
		grade:Destroy()
		layer:Destroy()
		camera.FieldOfView = beforeView
		camera.CameraType = Enum.CameraType.Custom
		Music.duck(false)
		playing = false
		done()
	end

	local function step()
		local t = os.clock() - start
		if t >= LENGTH then
			finish()
			return
		end
		camera.CameraType = Enum.CameraType.Scriptable
		if t < TURN then
			fetch()
			local k = t / TURN
			local eye = spot + Vector3.new(-3 + 2 * k, 4.4 - 0.6 * k, -9.5 + 3 * k)
			camera.FieldOfView = 50
			camera.CFrame = CFrame.lookAt(eye, spot + Vector3.new(0, 3.6, 0))
			-- La lumière lâche juste avant qu'il ne change
			lamp.Brightness = if t > 1.6 and random:NextNumber() < 0.5 then 0 else 1.4
			black.BackgroundTransparency = if t > TURN - 0.18 then 0 else math.clamp((t - 0.4) / 0.6, 0, 1)
			return
		end
		if not turned then
			turned = true
			if avatar then
				avatar:Destroy()
			end
			rig.model.Parent = folder
			lamp.Color, lamp.Brightness = Color3.fromRGB(255, 96, 70), 2.2
			shoutOff = Mutation.cry(1.6, data.cry)
			bottom.Text = text.name
		end
		black.BackgroundTransparency = 1
		local s = t - TURN -- temps réel ; `slow` est celui de la créature, quatre fois plus lent
		local slow = math.min(s, 0.35) + math.max(0, s - 0.35) * 0.25
		if s > 1.1 and top.Text == "" then
			top.Text = text.result
			top.TextColor3 = if data.humans then Color3.fromRGB(90, 230, 140) else Color3.fromRGB(235, 60, 65)
			bottom.Text = text.name .. "\n" .. text.detail
		end
		local shake = 0.05 * math.clamp(1 - s, 0, 1)
		local jitter = CFrame.new(random:NextNumber(-shake, shake), random:NextNumber(-shake, shake), 0)
		if data.humans then
			-- Il se cabre, puis s'efface des pieds à la tête
			Creature.scale(rig, HUMAN + 0.38 * math.clamp(slow * 2, 0, 1))
			local face = Creature.pose(rig, facing, 0, 0, 0.9 - slow * 0.5, 0.15 + math.sin(slow * 16) * 0.12, 1)
			local gone = math.clamp((s - 1.2) / 2.4, 0, 1)
			ash.Enabled = gone > 0 and gone < 0.85
			for _, pieces in rig.limbs do
				for _, piece in pieces do
					local height = (piece.part.Position.Y - spot.Y) / 10
					local fade = math.clamp(gone * 2 - height, 0, 1)
					piece.part.Transparency = math.max(piece.alpha or 0, fade)
				end
			end
			lamp.Brightness = 2.2 * (1 - gone * 0.7)
			local angle = -0.35 + s * 0.17
			camera.FieldOfView = 52
			camera.CFrame = CFrame.lookAt(face + Vector3.new(math.sin(angle) * 9, -2.4, -math.cos(angle) * 9), face + Vector3.new(0, 0.3, 0)) * jitter
		else
			-- Il marche vers toi, au ralenti. Puis plus du tout au ralenti.
			local rush = math.clamp((t - (LENGTH - 0.75)) / 0.14, 0, 1)
			Creature.scale(rig, 1)
			local walked = slow * 3.4
			local feet = facing * CFrame.new(0, 0, -walked)
			local stride = if rush > 0 then 0 else slow * 5
			local face = Creature.pose(rig, feet, stride, 0.7 * (1 - rush), rush, 0.2 + math.sin(slow * 20) * 0.08, 0.35 + 0.65 * rush)
			local far = 9 - 6.4 * rush
			if rush > 0 and not lunged then
				lunged = true
				shoutOff(0.05)
				shoutOff = Mutation.cry(2, data.cry)
			end
			camera.FieldOfView = 56
			camera.CFrame = CFrame.lookAt(face + Vector3.new(0.6 * (1 - rush), -4.2 * (1 - rush) - 0.3, -far), face + Vector3.new(0, 0.5 * (1 - rush) - 0.3 * rush, 0)) * jitter
			black.BackgroundTransparency = if t > LENGTH - 0.28 then 0 else 1
		end
	end
	connection = RunService.RenderStepped:Connect(function()
		local ok, message = pcall(step)
		if not ok then
			warn("Scène de fin interrompue : " .. tostring(message))
			finish()
		end
	end)
	return true
end

return Finale
