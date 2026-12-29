-- La Bête, chez celui qui la joue (mode difficile) : le Double ou son complice.
-- Elle se voit se transformer, puis elle est libre. Ceux qui font du bruit apparaissent en rouge, même derrière un mur.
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

local on, up = false, false
local pieces, connection = {}, nil
local heard = {} -- personnage -> { jusqu'à quand, halo }
local ally = nil -- l'autre méchant : { model, id, halo }, en bleu, jamais en rouge
local intro = nil -- fin de la transformation : on se voit de face, puis on joue

function Beast.on()
	return on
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

local function others()
	local list = {}
	for _, model in workspace:GetChildren() do
		if model:IsA("Model") and model ~= Players.LocalPlayer.Character and not model:GetAttribute("Ghost") and model:FindFirstChild("HumanoidRootPart") and model:FindFirstChildOfClass("Humanoid") then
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
		if mine and not (ally and ally.model == model) and not root.Anchored and pace > LOUD and (root.Position - mine.Position).Magnitude < Config.Stalker.Hear * 2 then
			hear(model, FADE)
		end
	end
	if ally then -- transformé, son corps humain est invisible : le bleu passe sur le monstre
		local shape = ally.model
		for _, object in workspace.CurrentCamera:GetChildren() do
			if object.Name == "ProwlerBody" and object:GetAttribute("Rider") == ally.id then
				shape = object
			end
		end
		ally.halo.Adornee = shape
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
	if ally then
		ally.halo:Destroy()
		ally = nil
	end
	if intro then
		intro = nil
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	end
	local _, humanoid = body()
	if humanoid then
		humanoid.WalkSpeed = HUMAN
	end
	lift()
end

-- La caméra passe devant lui pendant qu'il se redresse et hurle, puis se replace dans son dos
local function watch()
	local root = body()
	local camera = workspace.CurrentCamera
	if not intro or not root then
		return
	end
	local way = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	way = if way.Magnitude > 0.01 then way.Unit else Vector3.new(0, 0, -1)
	if os.clock() >= intro then
		intro = nil
		camera.CameraType = Enum.CameraType.Custom
		camera.CFrame = CFrame.lookAt(root.Position - way * 12 + Vector3.new(0, 6, 0), root.Position + way * 8)
		return
	end
	local eyes = root.Position + Vector3.new(0, 2.5, 0)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignored = others()
	table.insert(ignored, Players.LocalPlayer.Character)
	params.FilterDescendantsInstances = ignored
	-- Un mur devant lui ? On se met du côté le plus dégagé
	local best, room = way, 0
	for _, side in { way, (way + way:Cross(Vector3.yAxis)).Unit, (way - way:Cross(Vector3.yAxis)).Unit, way:Cross(Vector3.yAxis), -way:Cross(Vector3.yAxis) } do
		local hit = workspace:Raycast(eyes, side * 11, params)
		local free = if hit then hit.Distance - 1 else 10.5
		if free > room + 2 then
			best, room = side, free
		end
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(eyes + best * math.max(room, 4), eyes + Vector3.new(0, 1.6, 0))
end

local function start(friend)
	stop()
	on = true
	if friend and friend.model then
		local halo = Instance.new("Highlight")
		halo.FillColor, halo.OutlineColor = Color3.fromRGB(60, 130, 255), Color3.fromRGB(150, 200, 255)
		halo.FillTransparency = 0.75
		halo.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		halo.Adornee = friend.model
		halo.Parent = workspace.CurrentCamera
		ally = { model = friend.model, id = friend.id, halo = halo }
	end
	intro = os.clock() + Config.Beast.Turn
	local root, humanoid = body()
	if humanoid then
		humanoid.WalkSpeed = 0
	end
	lift()
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Saturation, grade.Contrast, grade.Brightness, grade.TintColor = -0.35, 0.1, 0.04, Color3.fromRGB(255, 206, 196)
	grade.Parent = Lighting
	table.insert(pieces, grade)
	if root then -- il voit dans le noir, chez lui seulement
		local glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Brightness = Color3.fromRGB(255, 176, 156), 44, 1.7
		glow.Parent = root
		table.insert(pieces, glow)
	end
	Sfx.play(Sounds.Haunt.bone, 3, nil, 0.6)
	Sfx.roar(0.7, 0.85)
	local clock = 0
	local look = RunService.RenderStepped:Connect(watch)
	table.insert(pieces, {
		Destroy = function()
			look:Disconnect()
		end,
	})
	watch()
	connection = RunService.Heartbeat:Connect(function(dt)
		clock += dt
		local _, me = body()
		if me then -- d'autres scripts touchent à sa vitesse : la sienne a le dernier mot
			me.WalkSpeed = if intro then 0 else SPEED
		end
		if clock >= 0.08 then
			clock = 0
			listen()
		end
	end)
end

-- Ce que dit le serveur : { on } | { leap } | { echo } | { up } | { miss }
function Beast.update(data)
	if data.on ~= nil then
		if data.on then
			start(data.ally)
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
