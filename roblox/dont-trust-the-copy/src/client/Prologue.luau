-- La toute première minute d'un nouveau joueur : il se réveille dans un couloir. Au bout, quelqu'un
-- lui tourne le dos. Quelqu'un qui porte ses vêtements. Une seule fois, et on peut la passer.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sounds = require(Shared:WaitForChild("Sounds"))
local Sfx = require(Shared:WaitForChild("Sfx"))
local Faces = require(script.Parent:WaitForChild("Faces"))
local Finale = require(script.Parent:WaitForChild("Finale"))
local Footsteps = require(script.Parent:WaitForChild("Footsteps"))
local Music = require(script.Parent:WaitForChild("Music"))
local Rumble = require(script.Parent:WaitForChild("Rumble"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local Prologue = {}

-- Instants : il ouvre les yeux, l'autre se retourne, le noir, il est devant toi, la règle, la fin
local AWAKE, TURN, DARK, FACE, RULE, LENGTH = 0.8, 6.6, 8.6, 9.5, 10.5, 13.4
Prologue.Length = LENGTH
local random = Random.new()
local stop = nil

function Prologue.busy()
	return stop ~= nil
end

function Prologue.stop()
	if stop then
		stop()
	end
end

-- gui : le calque plein écran ; t : traduction ; done : l'écran est rendu
function Prologue.play(gui, t, done)
	local avatar = Faces.get(Players.LocalPlayer.DisplayName)
	if stop or not avatar then
		return false
	end
	local camera = workspace.CurrentCamera
	local view = camera.FieldOfView
	local folder = Instance.new("Folder")
	folder.Name = "Prologue"
	folder.Parent = camera
	local key, red, glow, stage = Finale.set(folder)
	red.Enabled = false
	glow.Color = Color3.fromRGB(40, 56, 78)
	avatar.Parent = folder
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Contrast, grade.Saturation = 0.1, -0.3
	grade.Parent = Lighting

	local layer = Instance.new("Frame")
	layer.Name, layer.Size, layer.BackgroundTransparency, layer.ZIndex = "Prologue", UDim2.fromScale(1, 1), 1, 40
	layer.Parent = gui
	local black = Instance.new("Frame")
	black.Size, black.BackgroundColor3, black.BorderSizePixel, black.ZIndex = UDim2.fromScale(1, 1), Color3.new(), 0, 41
	black.Parent = layer
	local text = Ui.label(layer, UDim2.fromScale(0.5, 0.74), UDim2.fromScale(0.8, 0.14), 40)
	text.ZIndex, text.TextStrokeTransparency = 43, 0.3
	local skip = Ui.button(layer, t("prologue.skip"), Ui.Color.grey, function()
		Prologue.stop()
	end)
	skip.AnchorPoint, skip.Position, skip.Size = Vector2.new(1, 1), UDim2.fromScale(0.97, 0.95), UDim2.fromScale(0.13, 0.06)
	skip.ZIndex = 44

	Music.duck(true)
	local spot = stage.Position
	local start, steps, stage_ = os.clock(), 0, 0
	local connection
	stop = function()
		stop = nil
		connection:Disconnect()
		folder:Destroy()
		grade:Destroy()
		layer:Destroy()
		camera.FieldOfView = view
		camera.CameraType = Enum.CameraType.Custom
		Music.duck(false)
		done()
	end

	-- Sa place dans le couloir (z), de dos ou de face, et la nuque
	local function stand(z, back, neck)
		local at = spot + Vector3.new(0, 0, z)
		Faces.pose(avatar, CFrame.lookAt(at, at + Vector3.new(0, 0, if back then 1 else -1)), {
			Neck = neck,
			LeftShoulder = CFrame.Angles(0.06, 0, 0.04),
			RightShoulder = CFrame.Angles(-0.05, 0, -0.04),
		})
	end
	stand(9, true, CFrame.Angles(-0.35, 0, 0))

	local function reach(n)
		if stage_ < n then
			stage_ = n
			return true
		end
		return false
	end
	local function step()
		local now = os.clock() - start
		if now >= LENGTH then
			Prologue.stop()
			return
		end
		camera.CameraType = Enum.CameraType.Scriptable
		-- On se relève, on avance de quelques pas, puis plus rien n'avance
		local up = math.clamp((now - AWAKE) / 2, 0, 1)
		up = up * up * (3 - 2 * up)
		local walk = math.clamp(now - AWAKE - 2, 0, TURN - AWAKE - 2.4)
		local bob = if walk > 0 and now < TURN - 0.4 then math.sin(walk * 6) * 0.07 else 0
		local eye = spot + Vector3.new(math.sin(now * 0.7) * 0.1, 1.2 + 3.4 * up + bob, -15 + walk * 2.1)
		camera.FieldOfView = 62 - walk * 2
		camera.CFrame = CFrame.lookAt(eye, spot + Vector3.new(0, 3.6 + (1 - up) * 3, 9)) * CFrame.Angles(0, 0, (1 - up) * 0.5)
		if walk * 1.4 > steps + 1 and now < TURN - 0.4 then
			steps += 1
			Footsteps.play(eye - Vector3.new(0, 4.5, 0), Enum.Material.WoodPlanks, 0.8)
		end
		black.BackgroundTransparency = math.clamp((now - AWAKE) / 1.4, 0, 1) - (if now > AWAKE + 1.5 and now < AWAKE + 1.65 then 0.9 else 0) -- un clignement
		key.Parent.CFrame = CFrame.new(spot + Vector3.new(0, 9, 4))
		key.Brightness = if now > TURN - 1.4 and random:NextNumber() < 0.25 then 0.2 else 1.5
		if now > AWAKE + 0.4 and reach(1) then
			text.Text = t("prologue.1")
			Sfx.play(Sounds.Dread.whispers, 0.9)
		end
		if now > TURN and reach(2) then
			-- La tête d'abord. Le corps ne suit pas.
			stand(9, true, CFrame.Angles(0.1, math.rad(150), 0.25))
			text.Text = t("prologue.2")
			Sfx.play(Sounds.Haunt.bone, 2)
			Sfx.play(Sounds.Dread.swell, 1.2)
		end
		if now > DARK and now < FACE then
			black.BackgroundTransparency = 0
			if reach(3) then
				text.Text = ""
				Sfx.play(Sounds.Haunt.run, 2.2, nil, 0.8, 3)
			end
		elseif now >= FACE and now < RULE then
			if reach(4) then
				stand(eye.Z - spot.Z + 3.6, false, CFrame.Angles(0, 0, 0.35))
				Sfx.play(Sounds.Dread.hit, 1.6)
				Rumble.pulse(1, 0.6)
			end
			local head = avatar:FindFirstChild("Head")
			local face = if head then head.Position else eye + Vector3.new(0, 0, 3.6)
			camera.FieldOfView = 58
			camera.CFrame = CFrame.lookAt(Vector3.new(spot.X, face.Y + 0.1, eye.Z), face) * CFrame.new(random:NextNumber(-0.03, 0.03), random:NextNumber(-0.03, 0.03), 0)
			key.Parent.CFrame = camera.CFrame * CFrame.new(-1.5, 1.4, 0.4)
			key.Brightness = 1.6
			black.BackgroundTransparency = 1
		elseif now >= RULE then
			black.BackgroundTransparency = 0
			if reach(5) then
				text.Position, text.Size = UDim2.fromScale(0.5, 0.38), UDim2.fromScale(0.86, 0.24)
				text.Text = t("prologue.3")
				Sfx.play(Sounds.Dread.boom, 1.2, nil, 0.8, 5)
			end
		end
	end
	connection = RunService.RenderStepped:Connect(function()
		local ok, message = pcall(step)
		if not ok then
			warn("Prologue interrompu : " .. tostring(message))
			Prologue.stop()
		end
	end)
	return true
end

return Prologue
