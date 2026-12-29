-- La scène de fin, au ralenti : le Double reprend son vrai visage, puis montre l'autre.
-- Les humains ont gagné : il tombe en cendres. Il a gagné : il vient vers toi, puis il danse avec ton avatar.
-- Finale.shame : la première tête arrachée de la partie, repassée au ralenti devant tout le monde.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Creature = require(Shared:WaitForChild("Creature"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Sfx = require(Shared:WaitForChild("Sfx"))
local Faces = require(script.Parent:WaitForChild("Faces"))
local Music = require(script.Parent:WaitForChild("Music"))
local Mutation = require(script.Parent:WaitForChild("Mutation"))

local Finale = {}

local TURN, LENGTH = 2.8, 7.4 -- instants de la transformation et de la fin
local HUMAN = 0.62
local DANCE, BEAT = 4.2, 0.42 -- durée de la danse, et d'un temps
local SHAME = 5.2
local ARMS = { "LeftShoulder", "RightShoulder" }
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
	return key, light(5, 2.5, -5, Color3.fromRGB(150, 40, 30), 16, 0.9), glow, STAGE
end
Finale.set = buildSet -- le prologue se passe dans le même couloir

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
	local partner, beats, box -- la danse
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
		if box then
			box:Destroy()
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

	-- Il a gagné : il danse, et ton avatar danse avec lui. Tu n'as pas eu ton mot à dire.
	local function dance(t)
		if not beats then
			beats = -1
			shoutOff(0.05)
			if hush then
				hush()
				drone:Destroy()
				hush = nil
			end
			partner = Faces.get(Players.LocalPlayer.DisplayName)
			if partner then
				partner.Parent = folder
			end
			box = Sfx.play(Sounds.Task.musicbox, 3, nil, 1.25, DANCE + 1)
			top.Text, bottom.Text = "", text.dance
			Creature.scale(rig, 0.8)
		end
		local beat = t / BEAT
		if math.floor(beat) > beats then -- à chaque temps, une couleur et un coup de talon
			beats = math.floor(beat)
			local color = Color3.fromHSV(beats * 0.23 % 1, 0.75, 1)
			glow.Color, red.Color = color, color
			Sfx.play(Sounds.Haunt.tap, 1.8, nil, 0.6, 2)
		end
		red.Brightness, red.Range, key.Brightness = 3.4, 30, 3
		local swing = math.sin(beat * math.pi)
		local hop = math.abs(math.sin(beat * math.pi)) * 0.7
		local turn = if beat > 6 then math.min(1, (beat - 6) / 1.6) * math.pi * 2 else 0
		Creature.pose(rig, facing * CFrame.new(2.4, hop, 0) * CFrame.Angles(0, swing * 0.35 + turn, 0), beat * math.pi, 0.5, 0.75 + 0.6 * swing, 0.45 * swing, 0.35 + 0.3 * math.abs(swing))
		if partner then
			local up = CFrame.Angles(2.5 + 0.35 * swing, 0, 0)
			local down = CFrame.Angles(0.7 - 0.5 * swing, 0, 0)
			local left = beats % 4 < 2 -- un bras en l'air, puis l'autre
			pcall(Faces.pose, partner, facing * CFrame.new(-2.7, hop * 1.2, -0.6) * CFrame.Angles(0, -swing * 0.45 - turn, 0.1 * swing), {
				[ARMS[1]] = if left then up else down,
				[ARMS[2]] = if left then down else up,
				LeftHip = CFrame.Angles(0.5 * math.max(0, swing), 0, 0),
				RightHip = CFrame.Angles(0.5 * math.max(0, -swing), 0, 0),
				LeftKnee = CFrame.Angles(-0.8 * math.max(0, swing), 0, 0),
				RightKnee = CFrame.Angles(-0.8 * math.max(0, -swing), 0, 0),
				Neck = CFrame.Angles(0, 0, 0.3 * swing),
			})
		end
		camera.CameraType, camera.FieldOfView = Enum.CameraType.Scriptable, 50
		camera.CFrame = CFrame.lookAt(spot + Vector3.new(math.sin(t * 0.7) * 1.6, 4.4, -14.5 + t * 0.5), spot + Vector3.new(0, 4.3, 0))
		black.BackgroundTransparency = if t < 0.12 or t > DANCE - 0.12 then 0 else 1
		key.Parent.CFrame = camera.CFrame * CFrame.new(-2, 1.4, 0.5)
	end

	local function step()
		local t = os.clock() - start
		if t >= LENGTH + (if data.humans then 0 else DANCE) then
			finish()
			return
		elseif t >= LENGTH then
			dance(t - LENGTH)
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
			shoutOff = Mutation.cry(1, data.cry)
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
				dying = Sfx.roar(1, 0.85)
				dying.fade(2.6, 0.35)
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
			local face = Creature.pose(rig, feet, stride, 0.7 * (1 - rush), 0.25 + 0.75 * rush, 0.2 + math.sin(slow * 20) * 0.08, if rush > 0 then 0.2 + Mutation.mouth() else 0.35)
			local far = 7 - 4.3 * rush
			if rush == 0 and stride / math.pi > step2 then -- chaque pas pèse
				step2 += 1
				Sfx.play(Sounds.Dread.boom, 1, nil, 0.8, 5)
			end
			if rush > 0 and not lunged then
				lunged = true
				shoutOff(0.05)
				shoutOff = Mutation.cry(1, data.cry)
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

-- La première tête arrachée de la partie, au ralenti. data = { avatar, look } ; text = { title, name }
function Finale.shame(gui, data, text, done)
	if playing or not data.avatar then
		return false
	end
	local head = data.avatar:FindFirstChild("Head")
	if not head then
		return false
	end
	playing = true
	local camera = workspace.CurrentCamera
	local beforeView = camera.FieldOfView
	local layer = frame(gui, UDim2.new(), UDim2.fromScale(1, 1), Color3.new(), 40)
	layer.BackgroundTransparency = 1
	local black = frame(layer, UDim2.new(), UDim2.fromScale(1, 1), Color3.new(), 41)
	frame(layer, UDim2.new(), UDim2.fromScale(1, 0.07), Color3.new(), 42)
	frame(layer, UDim2.fromScale(0, 0.87), UDim2.fromScale(1, 0.13), Color3.new(), 42)
	local top = caption(layer, 0.09, 0.12, 74)
	local bottom = caption(layer, 0.885, 0.095, 42)
	top.Text, top.TextColor3 = text.title, Color3.fromRGB(255, 214, 84)
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "ShameStage", camera
	pieces = { layer, folder }
	local key = buildSet(folder)
	key.Brightness, key.Range = 4, 26
	local spot = STAGE.Position
	local facing = CFrame.lookAt(spot, spot - Vector3.new(0, 0, 1))
	local victim = data.avatar
	victim.Parent = folder
	local rig = Creature.build(data.look or Mutation.map or "shadow")
	Creature.scale(rig, 0.95)
	rig.model.Parent = folder
	-- Sa tête, ses cheveux et son chapeau s'envolent ensemble
	local lost = { head }
	for _, accessory in victim:GetChildren() do
		local handle = accessory:IsA("Accessory") and accessory:FindFirstChild("Handle")
		if handle then
			table.insert(lost, handle)
		end
	end
	local drops = {}
	for i = 1, if Config.Blood then 26 else 0 do
		local drop = Instance.new("Part")
		drop.Shape, drop.Size, drop.Color = Enum.PartType.Ball, Vector3.one * (0.08 + i % 4 * 0.03), Color3.fromRGB(70, 5, 8)
		drop.Anchored, drop.CanCollide, drop.CanQuery, drop.CanTouch, drop.Transparency = true, false, false, false, 1
		drop.Parent = folder
		drops[i] = drop
	end
	local offsets, neck = nil, nil
	Music.duck(true)
	Sfx.play(Sounds.Dread.boom, 2, nil, 0.6, 5)
	local start, popped, landed, voiced = os.clock(), false, false, false
	local connection
	local function finish()
		connection:Disconnect()
		for _, piece in pieces do
			piece:Destroy()
		end
		pieces, playing = {}, false
		camera.FieldOfView, camera.CameraType = beforeView, Enum.CameraType.Custom
		Music.duck(false)
		done()
	end
	local POP = 2.3
	local function step()
		local t = os.clock() - start
		if t >= SHAME then
			finish()
			return
		end
		camera.CameraType = Enum.CameraType.Scriptable
		black.BackgroundTransparency = if t < 0.15 or t > SHAME - 0.15 then 0 else 1
		-- Avant : il fait coucou, l'air de rien. Derrière lui, on se penche.
		local lean = math.clamp((t - 0.5) / 1.4, 0, 1)
		local fall = math.clamp((t - POP - 0.25) / 1.5, 0, 1) ^ 2
		local wave = if t < POP then 2.6 + 0.4 * math.sin(t * 7) else 2.9
		Faces.pose(victim, facing * CFrame.Angles(1.5 * fall, 0, 0), {
			RightShoulder = CFrame.Angles(wave, 0, 0),
			LeftShoulder = CFrame.Angles(if t < POP then 0.1 else 2.9, 0, 0),
			LeftKnee = CFrame.Angles(-0.5 * fall, 0, 0),
		})
		if not offsets then
			offsets, neck = {}, head.CFrame
			for i, part in lost do
				offsets[i] = head.CFrame:Inverse() * part.CFrame
			end
		end
		local s = math.max(0, t - POP)
		if s > 0 and not popped then
			popped = true
			bottom.Text = text.name
			Sfx.play(Sounds.Monster.bone, 4.5, nil, 0.42) -- tout est deux fois trop lent
			Sfx.play(Sounds.Haunt.rush, 2, nil, 0.45)
		end
		if t > 0.9 and not voiced then
			voiced = true
			Sfx.play(Sounds.Haunt.breath, 2.4, nil, 0.5)
		end
		Creature.pose(rig, facing * CFrame.new(0, -3.4 * (1 - lean), 3.1 + 0.5 * s), 0, 0, if s > 0 then 1.1 else 0.55 * lean, 0.3 * math.sin(t * 2), 0.2 + 0.6 * lean)
		if s > 0 then
			-- Elle monte en tournant, retombe, rebondit, et finit nez à nez avec la caméra
			local y = neck.Y + 5.2 * s - 3.5 * s * s
			local floor = spot.Y + 0.6
			if y < floor then
				y = floor + math.abs(math.sin((s - 1.9) * 5)) * 0.8 * math.max(0, 1 - (s - 1.9))
				if not landed then
					landed = true
					Sfx.play(Sounds.Haunt.tap, 3, nil, 0.5, 3)
				end
			end
			local z = neck.Z - math.min(s, 2.4) * 2.3
			local place = CFrame.new(neck.X + 0.35 * math.min(s, 2.4), y, z) * CFrame.Angles(-math.min(s, 2.4) / 2.4 * math.pi * 4, 0, 0.5 * math.min(1, s / 2.4))
			for i, part in lost do
				part.CFrame = place * offsets[i]
			end
			for i, drop in drops do
				local a, reach = i * 2.399, 0.3 + i % 5 * 0.16
				drop.Transparency = 0
				drop.Position = Vector3.new(neck.X + math.cos(a) * reach * s, math.max(spot.Y + 0.05, neck.Y - 0.5 + (2 + i % 4 * 0.7) * s - 3.5 * s * s), neck.Z + math.sin(a) * reach * s)
			end
		end
		local k = math.clamp(s / 2.4, 0, 1)
		camera.FieldOfView = 48
		camera.CFrame = CFrame.lookAt(spot + Vector3.new(-1.4 + 1.8 * k, 4.6 - 3.4 * k, -13 + 0.6 * k), spot + Vector3.new(0.4 * k, 5.4 - 2.9 * k, 0))
		key.Parent.CFrame = camera.CFrame * CFrame.new(-2, 1.4, 0.5)
	end
	connection = RunService.RenderStepped:Connect(function()
		local ok, message = pcall(step)
		if not ok then
			warn("Ralenti interrompu : " .. tostring(message))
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
