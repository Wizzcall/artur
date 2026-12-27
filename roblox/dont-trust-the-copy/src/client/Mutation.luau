-- Le Double se transforme en monstre.
--   Mutation.scene(...)   la grande scène, vécue par une victime isolée : elle y survit
--   Mutation.start()      le Double démasqué au procès devient monstre, chez tous les joueurs
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Creature = require(Shared:WaitForChild("Creature"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Music = require(script.Parent:WaitForChild("Music"))

local Mutation = {}

local random = Random.new()
local HUMAN = 0.62 -- taille de la créature qui correspond à un avatar

-- ===== Sons =====
local lastCry = 0
function Mutation.cry(volume)
	-- Deux couches : un cri de démon et un hurlement, jamais le même démon deux fois de suite
	local cries = Sounds.Monster.cry
	local pick = random:NextInteger(1, #cries)
	if pick == lastCry then
		pick = pick % #cries + 1
	end
	lastCry = pick
	local layers = {}
	for i, id in { cries[pick], Sounds.Monster.layer[random:NextInteger(1, #Sounds.Monster.layer)] } do
		local sound = Instance.new("Sound")
		sound.SoundId = id
		sound.Volume = volume * (if i == 1 then 1 else 0.7)
		sound.PlaybackSpeed = random:NextNumber(0.9, 1.05)
		local crush = Instance.new("DistortionSoundEffect")
		crush.Level = 0.35
		crush.Parent = sound
		sound.Parent = SoundService
		sound:Play()
		Debris:AddItem(sound, 15)
		table.insert(layers, sound)
	end
	return function(seconds) -- coupe le cri
		for _, sound in layers do
			TweenService:Create(sound, TweenInfo.new(seconds), { Volume = 0 }):Play()
			Debris:AddItem(sound, seconds + 0.1)
		end
	end
end

local function play(list, volume, speed)
	local sound = Instance.new("Sound")
	sound.SoundId = list[random:NextInteger(1, #list)]
	sound.Volume = volume
	sound.PlaybackSpeed = speed or random:NextNumber(0.85, 1.05)
	sound.Parent = SoundService
	sound:Play()
	Debris:AddItem(sound, 6)
	return sound
end

-- Les cris doivent partir à l'instant exact : on les charge à l'avance
function Mutation.preload()
	local list = {}
	for _, group in Sounds.Monster do
		for _, id in group do
			local sound = Instance.new("Sound")
			sound.SoundId = id
			table.insert(list, sound)
		end
	end
	task.spawn(function()
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(list)
		end)
	end)
end

-- ===== Avatar caché seulement chez ce joueur =====
local STAGES = {
	{ "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot", "LowerTorso" },
	{ "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand" },
	{ "UpperTorso" },
	{ "Head" },
}

local function hideAvatar(character, hidden)
	for _, object in character:GetDescendants() do
		if object:IsA("BasePart") or object:IsA("Decal") then
			object.LocalTransparencyModifier = hidden
		elseif object:IsA("BillboardGui") then
			object.Enabled = hidden == 0
		end
	end
end

local function ground(character)
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		return nil
	end
	return root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
end

-- ===== La scène =====
-- Chronologie, en secondes
local SEIZE, STAND, HUSH, HIT, DARK, WAKE = 0.8, 2.6, 3.6, 4, 5.2, 5.8

local playing = false
function Mutation.scene(gui, monster, done)
	local victim = Players.LocalPlayer.Character
	local victimRoot = victim and victim:FindFirstChild("HumanoidRootPart")
	local spot = monster and ground(monster)
	if playing or not victimRoot or not spot then
		return false
	end
	playing = true
	local camera = workspace.CurrentCamera
	local before, beforeView = camera.CFrame, camera.FieldOfView
	local eyes = victimRoot.Position + Vector3.new(0, 1.7, 0)
	local toward = (Vector3.new(eyes.X, 0, eyes.Z) - Vector3.new(spot.X, 0, spot.Z))
	local distance, direction = toward.Magnitude, toward.Unit

	local black = Instance.new("Frame")
	black.Size = UDim2.fromScale(1, 1)
	black.BackgroundColor3 = Color3.new(0, 0, 0)
	black.BackgroundTransparency = 1
	black.BorderSizePixel = 0
	black.ZIndex = 70
	black.Parent = gui
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Parent = Lighting
	TweenService:Create(grade, TweenInfo.new(0.8), { Brightness = -0.12, Saturation = -0.7, Contrast = 0.35 }):Play()
	Music.duck(true)
	play(Sounds.Haunt.breath, 1, 0.8)

	local rig = Creature.build("stalker")
	for _, limb in Creature.Limbs do
		Creature.show(rig, limb, false)
	end
	rig.model.Parent = camera
	-- Une lumière froide, rasante, qui suit le visage
	local lampHolder = Instance.new("Part")
	lampHolder.Anchored, lampHolder.CanCollide, lampHolder.CanQuery = true, false, false
	lampHolder.Transparency, lampHolder.Size = 1, Vector3.one * 0.1
	lampHolder.Parent = rig.model
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Brightness = Color3.fromRGB(205, 220, 255), 16, 1.2
	lamp.Shadows = true
	lamp.Parent = lampHolder

	local start, stage, blackUntil = os.clock(), 0, 0
	local shoutOff
	local connection

	local function finish()
		connection:Disconnect()
		rig.model:Destroy()
		grade:Destroy()
		black:Destroy()
		if monster.Parent then
			hideAvatar(monster, 0)
		end
		if victim.Parent then
			hideAvatar(victim, 0)
		end
		camera.FieldOfView = beforeView
		camera.CameraType = Enum.CameraType.Custom
		Music.duck(false)
		playing = false
		-- Sonné : vision trouble et jambes lourdes, quelques secondes
		local blur = Instance.new("BlurEffect")
		blur.Size = 16
		blur.Parent = Lighting
		TweenService:Create(blur, TweenInfo.new(Config.StunTime), { Size = 0 }):Play()
		Debris:AddItem(blur, Config.StunTime)
		local humanoid = victim:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = 8
			task.delay(Config.StunTime, function()
				humanoid.WalkSpeed = 16
			end)
		end
		done()
	end

	local function step()
		local t = os.clock() - start
		if t >= WAKE + 0.5 or not victim.Parent or not victimRoot.Parent then
			finish()
			return
		end
		camera.CameraType = Enum.CameraType.Scriptable
		hideAvatar(victim, 1)

		-- 1. Les membres cèdent un par un, chacun dans un battement de noir
		local wanted = if t < SEIZE then 0 else math.min(#STAGES, math.floor((t - SEIZE) / (STAND - SEIZE) * #STAGES) + 1)
		while stage < wanted do
			stage += 1
			for _, limb in STAGES[stage] do
				Creature.show(rig, limb, true)
			end
			blackUntil = t + 0.07
			play(Sounds.Monster.bone, 1.4)
			if stage == 2 then
				play(Sounds.Monster.flesh, 1)
			end
		end
		if stage > 0 and monster.Parent then
			for index, limbs in STAGES do
				for _, limb in limbs do
					local part = monster:FindFirstChild(limb)
					if part and part:IsA("BasePart") then
						part.LocalTransparencyModifier = if index <= stage then 1 else 0
					end
				end
			end
			if stage == #STAGES then
				hideAvatar(monster, 1)
			end
		end

		-- 2. Il grandit, se redresse, puis se rapproche à chaque battement de noir
		local grown = math.clamp((t - SEIZE) / (STAND - SEIZE), 0, 1)
		local size = HUMAN + (1 - HUMAN) * grown * grown
		if math.abs(rig.size - size) > 0.001 then
			Creature.scale(rig, size)
		end
		local reach = distance
		for _, jump in { { STAND + 0.35, 0.7 }, { STAND + 0.7, 0.5 } } do
			if t >= jump[1] then
				if t < jump[1] + 0.07 then
					blackUntil = jump[1] + 0.07
				end
				reach = math.max(5.5, distance * jump[2])
			end
		end
		local shudder = if t < STAND then math.sin(t * 47) * 0.22 * grown + math.sin(t * 31) * 0.1 else 0
		local flat = CFrame.lookAt(spot, spot + direction)

		if t < HIT then
			local feet = flat + direction * (distance - reach)
			local slow = math.clamp((t - STAND) / (HUSH - STAND), 0, 1)
			local face = Creature.pose(rig, feet * CFrame.Angles(0, shudder * 0.5, 0), 0, 0, slow * 0.35, 0.15 + shudder + slow * 0.35, 0.1 + slow * 0.5)
			lampHolder.Position = face + direction * 3 - Vector3.new(0, 2.5, 0)
			local target = if stage == 0 then spot + Vector3.new(0, 4.4, 0) else face - Vector3.new(0, 0.8, 0)
			local aim = CFrame.lookAt(eyes, target)
			local turn = math.clamp(t / 0.55, 0, 1)
			camera.CFrame = if turn < 1
				then before:Lerp(aim, 1 - (1 - turn) ^ 3)
				else aim * CFrame.Angles(random:NextNumber(-1, 1) * 0.003, random:NextNumber(-1, 1) * 0.003, 0)
			camera.FieldOfView = beforeView - 22 * math.clamp((t - SEIZE) / (HUSH - SEIZE), 0, 1)
		else
			-- 4. Son visage, à quelques centimètres
			if not shoutOff then
				shoutOff = Mutation.cry(2.4)
			end
			local near = 4 - 1.5 * math.clamp((t - HIT) / 0.12, 0, 1) - 0.5 * math.clamp((t - HIT) / (DARK - HIT), 0, 1)
			local pose = flat + direction * (distance - near)
			local jitter = random:NextNumber(-1, 1)
			local face = Creature.pose(rig, pose, 0, 0, 1, 0.05 + jitter * 0.09, 1)
			-- Il se baisse à hauteur de tes yeux
			local lower = pose + Vector3.new(0, eyes.Y - face.Y + 0.35, 0) + direction * (distance - near - (face - spot):Dot(direction))
			face = Creature.pose(rig, lower, 0, 0, 1, 0.05 + jitter * 0.09, 1)
			lampHolder.Position = face + direction * 1.8 - Vector3.new(0, 1.5, 0)
			lamp.Brightness = random:NextNumber(0.9, 1.7)
			local quake = 0.09
			camera.FieldOfView = 64
			camera.CFrame = CFrame.lookAt(eyes, face - Vector3.new(0, 0.35, 0))
				* CFrame.new(random:NextNumber(-quake, quake), random:NextNumber(-quake, quake), 0)
				* CFrame.Angles(0, 0, random:NextNumber(-quake, quake))
		end

		-- 3. Un court silence dans le noir total, juste avant le cri ; et noir après
		local hush = t >= HUSH and t < HIT
		if t >= DARK then
			if shoutOff then
				shoutOff(0.12)
				shoutOff = nil
				play(Sounds.Haunt.breath, 1.2, 1.1)
			end
			-- Au réveil, il a de nouveau son visage volé. Il te regarde.
			Creature.show(rig, "Head", false)
			for _, limb in Creature.Limbs do
				Creature.show(rig, limb, false)
			end
			if monster.Parent then
				hideAvatar(monster, 0)
			end
			lamp.Enabled = false
			camera.FieldOfView = beforeView
			camera.CFrame = CFrame.lookAt(eyes, spot + Vector3.new(0, 4.4, 0))
			black.BackgroundTransparency = if t < WAKE then 0 else (t - WAKE) / 0.5
		else
			black.BackgroundTransparency = if hush or t < blackUntil then 0 else 1
		end
	end

	connection = RunService.RenderStepped:Connect(function()
		local ok, message = pcall(step)
		if not ok then
			warn("Scène interrompue : " .. tostring(message))
			finish()
		end
	end)
	return true
end

-- ===== Le Double démasqué =====
local worn = {}
local function wear(character)
	if worn[character] then
		return
	end
	local rig = Creature.build("shadow")
	Creature.scale(rig, 0.9)
	rig.model.Parent = workspace.CurrentCamera
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = Color3.fromRGB(255, 40, 30), 12, 2
	light.Parent = rig.limbs.UpperTorso[1].part
	local start = os.clock()
	worn[character] = RunService.RenderStepped:Connect(function()
		local spot = ground(character)
		if not spot or not character.Parent or not character:GetAttribute("Monster") then
			worn[character]:Disconnect()
			worn[character] = nil
			rig.model:Destroy()
			if character.Parent then
				hideAvatar(character, 0)
			end
			return
		end
		hideAvatar(character, 1)
		local t = os.clock() - start
		local look = character.HumanoidRootPart.CFrame.LookVector * Vector3.new(1, 0, 1)
		local roar = math.clamp(t * 3, 0, 1) * math.clamp(3 - t, 0.25, 1)
		Creature.pose(rig, CFrame.lookAt(spot, spot + look), 0, 0, roar * 0.8, 0.15 + math.sin(t * 40) * 0.08 * roar, roar)
	end)
	Mutation.cry(1.3)
end

function Mutation.start()
	Mutation.preload()
	local function watch(model)
		if not model:IsA("Model") then
			return
		end
		model:GetAttributeChangedSignal("Monster"):Connect(function()
			if model:GetAttribute("Monster") then
				wear(model)
			end
		end)
	end
	workspace.ChildAdded:Connect(watch)
	for _, child in workspace:GetChildren() do
		watch(child)
	end
end

return Mutation
