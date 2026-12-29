-- La Bête, chez celui qui la joue (mode difficile). Elle est aveugle : elle voit les murs, mais pas les gens.
-- Un joueur qui marche normalement apparaît en rouge. Celui qui se fige, ou marche sans bruit, disparaît.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Sfx = require(Shared:WaitForChild("Sfx"))

local Beast = {}

local SPEED, HUMAN = 18.5, 16
local LOUD = 10 -- au-dessus de cette vitesse, on l'entend
local FADE = 0.7 -- une silhouette reste visible ce temps après le dernier bruit
local GLOW = Color3.fromRGB(255, 40, 24)

local on, up, stopAt = false, false, 0
local pieces, connection = {}, nil
local heard = {} -- personnage -> { jusqu'à quand, halo }
local shut = {} -- lampes et noms éteints chez lui seulement -> vrai

function Beast.on()
	return on
end

function Beast.left()
	return math.max(0, stopAt - os.clock())
end

local function body()
	local character = Players.LocalPlayer.Character
	return character and character:FindFirstChild("HumanoidRootPart"), character and character:FindFirstChildOfClass("Humanoid")
end

local function lift()
	local _, humanoid = body()
	if humanoid then
		humanoid.CameraOffset = Vector3.new(0, if not on then 0 elseif up then 6 else 3, 0)
	end
end

local function hear(model, seconds)
	local entry = heard[model]
	if not entry then
		local halo = Instance.new("Highlight")
		halo.FillColor, halo.OutlineColor = GLOW, Color3.fromRGB(255, 150, 120)
		halo.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		halo.Adornee = model
		halo.Parent = workspace.CurrentCamera
		entry = { 0, halo }
		heard[model] = entry
	end
	entry[1] = math.max(entry[1], os.clock() + seconds)
end

local function hide(model, hidden)
	for _, object in model:GetDescendants() do
		if object:IsA("BasePart") or object:IsA("Decal") then
			object.LocalTransparencyModifier = if hidden then 1 else 0
		elseif (object:IsA("Light") or object:IsA("BillboardGui")) and hidden and object.Enabled then
			object.Enabled = false
			shut[object] = true
		end
	end
end

local function others()
	local list = {}
	for _, model in workspace:GetChildren() do
		if model:IsA("Model") and model ~= Players.LocalPlayer.Character and model:FindFirstChild("HumanoidRootPart") and model:FindFirstChildOfClass("Humanoid") then
			table.insert(list, model)
		end
	end
	return list
end

local function listen()
	local mine = body()
	local now = os.clock()
	for _, model in others() do
		local root = model:FindFirstChild("HumanoidRootPart")
		local pace = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		if mine and not root.Anchored and pace > LOUD and (root.Position - mine.Position).Magnitude < Config.Stalker.Hear * 2 then
			hear(model, FADE)
		end
		hide(model, true)
	end
	for model, entry in heard do
		local left = entry[1] - now
		if left <= 0 or not model.Parent then
			entry[2]:Destroy()
			heard[model] = nil
		else
			local k = math.clamp(left / FADE, 0, 1)
			entry[2].FillTransparency, entry[2].OutlineTransparency = 1 - 0.75 * k, 1 - k
		end
	end
end

local function stop()
	on, up = false, false
	if connection then
		connection:Disconnect()
		connection = nil
	end
	for _, piece in pieces do
		piece:Destroy()
	end
	pieces = {}
	for _, entry in heard do
		entry[2]:Destroy()
	end
	heard = {}
	for _, model in others() do
		hide(model, false)
	end
	for object in shut do
		if object.Parent then
			object.Enabled = true
		end
	end
	shut = {}
	local _, humanoid = body()
	if humanoid then
		humanoid.WalkSpeed = HUMAN
	end
	lift()
end

local function start(seconds)
	stop()
	on, stopAt = true, os.clock() + seconds
	local root, humanoid = body()
	if humanoid then
		humanoid.WalkSpeed = SPEED
	end
	lift()
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Saturation, grade.Contrast, grade.TintColor = -0.85, 0.2, Color3.fromRGB(255, 150, 134)
	grade.Parent = Lighting
	table.insert(pieces, grade)
	if root then -- assez pour ne pas se cogner aux murs, chez lui seulement
		local glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Brightness = Color3.fromRGB(255, 120, 96), 34, 1.1
		glow.Parent = root
		table.insert(pieces, glow)
	end
	Sfx.play(Sounds.Haunt.bone, 3, nil, 0.6)
	Sfx.play(Sounds.Monster.layer, 2.4, nil, 0.7)
	local clock = 0
	connection = RunService.Heartbeat:Connect(function(dt)
		clock += dt
		if clock >= 0.08 then
			clock = 0
			listen()
		end
	end)
end

-- Ce que dit le serveur : { on, seconds } | { leap } | { echo } | { up } | { miss }
function Beast.update(data)
	if data.on ~= nil then
		if data.on then
			start(data.seconds)
		else
			stop()
		end
	elseif not on then
		return
	elseif data.leap then
		local root = body()
		if root then
			local way = (root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
			root.AssemblyLinearVelocity = way * 66 + Vector3.new(0, 26, 0)
			Sfx.play(Sounds.Haunt.rush, 2, nil, 0.8)
		end
	elseif data.echo then
		Sfx.roar(0.8, 0.8)
		for _, model in data.echo do
			hear(model, 3.5)
		end
		local pulse = Instance.new("ColorCorrectionEffect")
		pulse.Brightness = 0.18
		pulse.Parent = Lighting
		table.insert(pieces, pulse)
		TweenService:Create(pulse, TweenInfo.new(1.2), { Brightness = 0 }):Play()
	elseif data.up ~= nil then
		up = data.up
		lift()
		Sfx.play(Sounds.Haunt.tap, 1.6, nil, 0.6)
	elseif data.miss then
		Sfx.play(Sounds.Haunt.growl, 1.6, nil, 0.9)
	end
end

function Beast.stop()
	if on then
		stop()
	end
end

return Beast
