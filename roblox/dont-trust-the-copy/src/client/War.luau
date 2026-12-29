-- La chasse finale, à l'écran : le fusil, la visée, les balles, et ce qu'il reste de vie.
-- Le client choisit où il vise ; c'est le serveur qui dit s'il touche (src/server/War.luau).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Sfx = require(Shared:WaitForChild("Sfx"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local War = {}

local C = Ui.Color
local random = Random.new()
local send, cross, life, trigger, veil, t
local on, armed, readyAt = false, false, 0
local kick = 0 -- recul restant de la caméra

function War.on()
	return on
end

local function rifle(model)
	local tool = model and model:FindFirstChild("Rifle")
	return tool, tool and tool:FindFirstChild("Muzzle")
end

-- Une étincelle, un éclair, et la balle : une fraction de seconde
local function blast(model, to)
	local _, muzzle = rifle(model)
	if not muzzle then
		return
	end
	local flash = Instance.new("PointLight")
	flash.Color, flash.Range, flash.Brightness = Color3.fromRGB(255, 206, 130), 26, 9
	flash.Parent = muzzle
	local fire = Instance.new("Part")
	fire.Shape, fire.Material, fire.Color = Enum.PartType.Ball, Enum.Material.Neon, Color3.fromRGB(255, 214, 140)
	fire.Size, fire.Position = Vector3.one * random:NextNumber(0.45, 0.7), muzzle.Position
	fire.Anchored, fire.CanCollide, fire.CanQuery, fire.CanTouch, fire.CastShadow = true, false, false, false, false
	fire.Parent = workspace.CurrentCamera
	if to then
		local length = (to - muzzle.Position).Magnitude
		if length > 1 then
			local trail = fire:Clone()
			trail.Shape, trail.Size, trail.Transparency = Enum.PartType.Block, Vector3.new(0.05, 0.05, length), 0.5
			trail.CFrame = CFrame.lookAt(muzzle.Position:Lerp(to, 0.5), to)
			trail.Parent = workspace.CurrentCamera
			task.delay(0.05, trail.Destroy, trail)
		end
	end
	task.delay(0.06, function()
		flash:Destroy()
		fire:Destroy()
	end)
end

local function bang(part, volume)
	Sfx.play(Sounds.Rifle.shot, 3.4 * volume, part, random:NextNumber(0.94, 1.04), 3)
	Sfx.play(Sounds.Rifle.boom, 2.4 * volume, part, 1, 3)
	task.delay(0.36, Sfx.play, Sounds.Rifle.pump, 1.2 * volume, part, 1, 2)
end

local function busy()
	return UserInputService:GetFocusedTextBox() ~= nil
end

local function shoot()
	local character = Players.LocalPlayer.Character
	local head = character and character:FindFirstChild("Head")
	if not on or not armed or os.clock() < readyAt or not head or busy() then
		return
	end
	readyAt = os.clock() + Config.War.Reload + 0.05
	-- Le centre de l'écran, vu depuis la caméra ; la balle, elle, part de la tête
	local camera = workspace.CurrentCamera
	local from, look = camera.CFrame.Position, camera.CFrame.LookVector
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	-- On vise au-delà de sa propre tête, même de dos
	local skip = math.max(0, (head.Position - from):Dot(look)) + 1
	local hit = workspace:Raycast(from + look * skip, look * Config.War.Range, params)
	local goal = if hit then hit.Position else from + look * Config.War.Range
	local way = goal - head.Position
	send("shoot", if way.Magnitude > 0.5 then way.Unit else look)
	blast(character, goal)
	bang(nil, 1)
	kick = 1
end

-- Un tir, vu par tous. Le tien est déjà parti chez toi.
function War.shot(data)
	if not data.model or data.model == Players.LocalPlayer.Character then
		return
	end
	blast(data.model, data.to)
	local _, muzzle = rifle(data.model)
	if muzzle then
		bang(muzzle, 1.2)
	end
end

local function pulse(color, strength)
	veil.BackgroundColor3, veil.BackgroundTransparency = color, 1 - strength
	TweenService:Create(veil, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
end

function War.update(data)
	if data.armed then
		armed = true
		readyAt = os.clock() + Config.War.Ready
		cross.Visible, trigger.Visible = true, UserInputService.TouchEnabled
		Sfx.play(Sounds.Rifle.pump, 2, nil, 0.9, 2)
	end
	if data.hp then
		life.Visible = true
		life.Text = t({ k = "war.life", hp = data.hp, max = data.max })
		life.TextColor3 = if data.hp <= math.max(1, data.max * 0.25) then Color3.fromRGB(240, 84, 78) else C.paper
	end
	if data.hurt then
		pulse(Color3.fromRGB(150, 0, 0), if armed then 0.6 else 0.25)
		kick = if armed then 2.4 else 0.6
		Sfx.play(Sounds.Monster.bone, 2.2, nil, 0.9, 2)
	end
	if data.hit then -- touché : la croix devient rouge, et on l'entend
		for _, bar in cross:GetChildren() do
			bar.BackgroundColor3 = Color3.fromRGB(230, 30, 30)
		end
		Sfx.play(Sounds.Monster.bone, 1.6, nil, 1.5, 2)
		task.delay(0.18, function()
			for _, bar in cross:GetChildren() do
				bar.BackgroundColor3 = C.paper
			end
		end)
	end
end

function War.phase(name)
	on = name == "WAR"
	if not on then
		War.stop()
	end
end

function War.stop()
	armed, kick = false, 0
	cross.Visible, trigger.Visible, life.Visible = false, false, false
end

function War.start(tools)
	send, t = tools.send, tools.t
	veil = Instance.new("Frame")
	veil.Name = "Wound"
	veil.Size, veil.BackgroundTransparency, veil.BorderSizePixel, veil.ZIndex = UDim2.fromScale(1, 1), 1, 0, 2
	veil.Parent = tools.overlay
	cross = Instance.new("Frame")
	cross.Name = "Aim"
	cross.AnchorPoint, cross.Position, cross.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(26, 26)
	cross.BackgroundTransparency, cross.Visible = 1, false
	cross.Parent = tools.overlay
	for _, bar in { { 0.5, 0.1, 2, 7 }, { 0.5, 0.9, 2, 7 }, { 0.1, 0.5, 7, 2 }, { 0.9, 0.5, 7, 2 } } do
		local f = Instance.new("Frame")
		f.AnchorPoint, f.Position, f.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(bar[1], bar[2]), UDim2.fromOffset(bar[3], bar[4])
		f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel = C.paper, 0.2, 0
		f.Parent = cross
	end
	life = tools.label(tools.gui, UDim2.fromScale(0.5, 0.93), UDim2.fromScale(0.16, 0.045), 24, C.ink)
	life.Visible = false
	trigger = tools.button(tools.gui, t("btn.shoot"), C.red, shoot)
	trigger.AnchorPoint, trigger.Position, trigger.Size, trigger.Visible = Vector2.new(1, 0.5), UDim2.fromScale(0.97, 0.52), UDim2.fromScale(0.13, 0.16), false
	UserInputService.InputBegan:Connect(function(input, taken)
		if not taken and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2) then
			shoot()
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		if on and armed and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) and os.clock() >= readyAt + 0.12 and UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
			shoot() -- clic maintenu : il recharge et retire
		end
		if kick > 0.01 then
			workspace.CurrentCamera.CFrame *= CFrame.Angles(kick * 0.35 * dt, random:NextNumber(-0.05, 0.05) * kick * dt, 0)
			kick *= math.max(0, 1 - dt * 7)
		end
	end)
end

return War
