-- La scène de fin, au ralenti : le Double reprend son vrai visage, puis montre l'autre.
-- Les humains ont gagné : il tombe en cendres. Il a gagné : il vient vers toi.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Creature = require(Shared:WaitForChild("Creature"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Sfx = require(Shared:WaitForChild("Sfx"))
local TweenService = game:GetService("TweenService")
local Faces = require(script.Parent:WaitForChild("Faces"))
local Music = require(script.Parent:WaitForChild("Music"))
local Mutation = require(script.Parent:WaitForChild("Mutation"))

local Finale = {}

local TURN, LENGTH = 2.8, 7.4 -- instants de la transformation et de la fin
local HUMAN = 0.62
local random = Random.new()
local playing = false
local pieces = {} -- tout ce que la scène a créé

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

-- Le décor de la scène : un couloir à elle, loin de la map, éclairé comme un plateau de cinéma.
-- Le fond lumineux découpe la silhouette, la lampe de face montre le visage.
local STAGE = CFrame.new(0, 600, 0)
local function buildSet(folder)
	local M = Enum.Material
	local function box(x, y, z, sx, sy, sz, color, material)
		local p = Instance.new("Part")
		p.Name = "Set"
		p.Size = Vector3.new(sx, sy, sz)
		p.CFrame = STAGE * CFrame.new(x, y, z)
		p.Color, p.Material = color, material
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Parent = folder
		return p
	end
	local wall, trim = Color3.fromRGB(58, 50, 52), Color3.fromRGB(30, 25, 27)
	box(0, -0.25, 0, 26, 0.5, 44, Color3.fromRGB(44, 40, 42), M.WoodPlanks).Reflectance = 0.06
	box(0, 14.2, 0, 26, 0.5, 44, trim, M.WoodPlanks)
	for _, s in { -1, 1 } do
		box(s * 9, 7, 0, 0.6, 14.4, 44, wall, M.Plaster)
		box(s * 8.6, 1.4, 0, 0.3, 2.8, 44, trim, M.Wood)
		for i = 0, 4 do
			box(s * 8.3, 7, -14 + i * 7, 0.9, 14.4, 1, trim, M.Wood)
		end
		box(s * 6.2, 7, 13, 5.8, 14.4, 0.6, wall, M.Plaster)
		box(s * 3.5, 5.6, 12.6, 0.7, 11.2, 0.9, trim, M.Wood)
	end
	box(0, 12.6, 13, 6.8, 3.4, 0.6, wall, M.Plaster)
	box(0, 11.1, 12.6, 7.6, 0.7, 0.9, trim, M.Wood)
	-- La porte du fond, ouverte sur une lueur froide
	local glow = box(0, 5.4, 15, 7, 11, 0.2, Color3.fromRGB(74, 104, 138), M.Neon)
	glow.CastShadow = false
	local function light(x, y, z, color, range, brightness)
		local holder = box(x, y, z, 0.1, 0.1, 0.1, color, M.SmoothPlastic)
		holder.Transparency = 1
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = color, range, brightness, false
		l.Parent = holder
		return l
	end
	light(0, 9, -2, Color3.fromRGB(150, 160, 190), 30, 1.1) -- jamais de noir complet
	light(0, 7, 10, Color3.fromRGB(110, 160, 230), 22, 2.8) -- contre-jour
	local key = light(-4.5, 7.5, -8, Color3.fromRGB(255, 226, 196), 22, 2.2)
	key.Shadows = true
	return key, light(5, 2.5, -5, Color3.fromRGB(150, 40, 30), 16, 0.9), glow
end

-- data = { look, cry, humans, avatar } ; text = { before, name, result, detail }
function Finale.play(gui, data, text, done)
	if playing then
		return false
	end
	playing = true
	local camera = workspace.CurrentCamera
	local beforeView = camera.FieldOfView
	local layer = frame(gui, UDim2.new(), UDim2.fromScale(1, 1), Color3.new(0, 0, 0), 40)
	layer.BackgroundTransparency = 1
	pieces = { layer }
	local black = frame(layer, UDim2.new(), UDim2.fromScale(1, 1), Color3.new(0, 0, 0), 41)
	frame(layer, UDim2.new(), UDim2.fromScale(1, 0.07), Color3.new(0, 0, 0), 42)
	frame(layer, UDim2.fromScale(0, 0.87), UDim2.fromScale(1, 0.13), Color3.new(0, 0, 0), 42)
	local top = caption(layer, 0.09, 0.12, 74)
	local bottom = caption(layer, 0.885, 0.095, 38)
	bottom.Text = text.before

	local folder = Instance.new("Folder")
	folder.Name = "FinaleStage"
	folder.Parent = camera
	table.insert(pieces, folder)
	local key, red, glow = buildSet(folder)
	local spot = STAGE.Position
	local facing = CFrame.lookAt(spot, spot - Vector3.new(0, 0, 1))
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Contrast, grade.Saturation = 0.12, -0.15
	grade.Parent = Lighting
	table.insert(pieces, grade)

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

	-- L'avatar : la copie gardée depuis le début, sinon celle que le serveur prépare
	local avatar
	local function seat(model)
		avatar = model
		local ok, problem = pcall(Faces.pose, avatar, facing, { Neck = CFrame.Angles(-0.32, 0, 0) }) -- tête baissée
		if not ok then
			warn("Pose de fin impossible : " .. tostring(problem))
			avatar:PivotTo(facing + Vector3.new(0, 3, 0))
		end
		avatar.Parent = folder
	end
	if data.avatar then
		seat(data.avatar)
	end

	Music.duck(true)
	local start = os.clock()
	local shoutOff, turned, lunged, hush, drone, dying
	local step2 = 0
	local lifted = false
	local connection
	local function finish()
		connection:Disconnect()
		if shoutOff then
			shoutOff(0.4)
		end
		if hush then
			hush()
			drone:Destroy()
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
			if not avatar then
				local source = ReplicatedStorage:FindFirstChild("Finale")
				if source then
					seat(source:Clone())
				end
			end
			-- Tête baissée, immobile. Puis il relève les yeux vers toi, d'un coup.
			if t > 1.55 and avatar and not lifted then
				lifted = true
				pcall(Faces.pose, avatar, facing, { Neck = CFrame.Angles(0.1, 0, 0.3) })
			end
			local k = t / TURN
			local eye = spot + Vector3.new(-1.6 + 1.6 * k, 4.1 - 0.2 * k, -11 + 4.4 * k)
			camera.FieldOfView = 46
			camera.CFrame = CFrame.lookAt(eye, spot + Vector3.new(0, 3.1 + 0.9 * k, 0))
			-- La lumière lâche juste avant qu'il ne change
			local on = not (t > 2 and random:NextNumber() < 0.45)
			key.Brightness = if on then 2.2 else 0.1
			black.BackgroundTransparency = if t > TURN - 0.2 then 0 else math.clamp((t - 0.25) / 0.5, 0, 1)
			return
		end
		if not turned then
			turned = true
			if avatar then
				avatar:Destroy()
			end
			rig.model.Parent = folder
			red.Brightness, red.Range = 3, 20
			key.Brightness = 3.4
			glow.Color = Color3.fromRGB(96, 26, 24)
			shoutOff = Mutation.cry(2.4, data.cry)
			-- Le ralenti a sa voix : des râles étirés, deux fois plus graves
			hush = Sfx.voice(key.Parent, Sounds.Monster.voice, 1.6, 1.1, 1.8)
			drone = Sfx.play(Sounds.Monster.layer, 1.4, nil, 0.42, 12)
			bottom.Text = text.name
		end
		black.BackgroundTransparency = 1
		local s = t - TURN -- temps réel ; `slow` est celui de la créature, quatre fois plus lent
		local slow = math.min(s, 0.35) + math.max(0, s - 0.35) * 0.25
		if s > 1.1 and top.Text == "" then
			top.Text = text.result
			top.TextColor3 = if data.humans then Color3.fromRGB(110, 214, 150) else Color3.fromRGB(226, 60, 60)
			bottom.Text = text.name .. "\n" .. text.detail
		end
		local shake = 0.06 * math.clamp(1 - s, 0, 1)
		local jitter = CFrame.new(random:NextNumber(-shake, shake), random:NextNumber(-shake, shake), 0)
		if data.humans then
			-- Il se cabre, puis s'efface des pieds à la tête
			Creature.scale(rig, HUMAN + 0.38 * math.clamp(slow * 2, 0, 1))
			local face = Creature.pose(rig, facing, 0, 0, 0.9 - slow * 0.5, 0.15 + math.sin(slow * 16) * 0.12, 1)
			local gone = math.clamp((s - 1.7) / 2.4, 0, 1)
			if gone > 0 and not dying then -- il hurle en s'effaçant, de plus en plus grave
				dying = Sfx.roar(2.2, nil, 0.8)
				for _, sound in dying do
					TweenService:Create(sound, TweenInfo.new(2.6), { PlaybackSpeed = 0.35, Volume = 0 }):Play()
				end
			end
			ash.Enabled = gone > 0 and gone < 0.85
			for _, pieces in rig.limbs do
				for _, piece in pieces do
					local height = (piece.part.Position.Y - spot.Y) / 10
					local fade = math.clamp(gone * 2 - height, 0, 1)
					piece.part.Transparency = math.max(piece.alpha or 0, fade)
				end
			end
			local angle = -0.4 + s * 0.16
			camera.FieldOfView = 50
			camera.CFrame = CFrame.lookAt(face + Vector3.new(math.sin(angle) * 7.4, -2.2, -math.cos(angle) * 7.4), face + Vector3.new(0, -0.9, 0)) * jitter
		else
			-- Il marche vers toi, au ralenti. Puis plus du tout au ralenti.
			local rush = math.clamp((t - (LENGTH - 0.8)) / 0.14, 0, 1)
			Creature.scale(rig, 1)
			local feet = facing * CFrame.new(0, 0, -slow * 3.4)
			local stride = if rush > 0 then 0 else slow * 5
			local face = Creature.pose(rig, feet, stride, 0.7 * (1 - rush), 0.25 + 0.75 * rush, 0.2 + math.sin(slow * 20) * 0.08, 0.35 + 0.85 * rush)
			local far = 7 - 4.3 * rush
			if rush == 0 and stride / math.pi > step2 then -- chaque pas pèse
				step2 += 1
				Sfx.play(Sounds.Dread.boom, 1, nil, 0.8, 5)
			end
			if rush > 0 and not lunged then
				lunged = true
				shoutOff(0.05)
				shoutOff = Mutation.cry(3, data.cry)
			end
			camera.FieldOfView = 54
			camera.CFrame = CFrame.lookAt(face + Vector3.new(0.6 * (1 - rush), -2.8 * (1 - rush) - 0.3, -far), face + Vector3.new(0, -0.9 * (1 - rush) - 0.3 * rush, 0)) * jitter
			black.BackgroundTransparency = if t > LENGTH - 0.28 then 0 else 1
		end
		-- La lampe de face suit la caméra : le visage reste lisible jusqu'au bout
		key.Parent.CFrame = camera.CFrame * CFrame.new(-2, 1.4, 0.5)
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

-- La scène n'a pas pu se monter : on rend l'écran, et le texte de fin prend le relais
function Finale.abort()
	for _, piece in pieces do
		piece:Destroy()
	end
	pieces, playing = {}, false
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	Music.duck(false)
end

return Finale
