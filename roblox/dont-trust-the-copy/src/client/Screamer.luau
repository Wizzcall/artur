-- Screamers plein écran : un visage 3D sculpté qui se jette sur la caméra.
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sounds = require(Shared:WaitForChild("Sounds"))
local Creature = require(Shared:WaitForChild("Creature"))

local Screamer = {}

local M = Enum.Material
local rgb = Color3.fromRGB

-- ellipsoïde : une sphère n'accepte pas d'étirement, un SpecialMesh si
local function blob(parent, sx, sy, sz, cframe, color, material)
	local p = Instance.new("Part")
	p.Size = Vector3.new(sx, sy, sz)
	p.CFrame = cframe
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.Anchored = true
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	p.Parent = parent
	return p
end

local function bar(parent, sx, sy, sz, cframe, color, material, shape)
	local p = Instance.new("Part")
	p.Size = Vector3.new(sx, sy, sz)
	p.CFrame = cframe
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.Shape = shape or Enum.PartType.Block
	p.Anchored = true
	p.Parent = parent
	return p
end

local LOOKS = {
	doll = { skin = rgb(232, 214, 200), iris = rgb(20, 20, 24), socket = rgb(40, 20, 24), tooth = rgb(245, 240, 230), hair = rgb(74, 40, 20), jaw = 0.9 },
}

-- Visage tourné vers -Z ; renvoie le modèle et les pièces de la mâchoire
local function build(kind)
	local look = LOOKS[kind]
	local model = Instance.new("Model")
	local jaw = {}
	local at = CFrame.new
	blob(model, 4, 5, 4, at(0, 0.6, 0), look.skin) -- crâne
	blob(model, 3, 1.4, 1.6, at(0, 1.5, -1.2), look.skin) -- arcade
	for _, s in { -1, 1 } do
		blob(model, 1.2, 0.8, 1.3, at(s * 1.2, -0.25, -1.05) * CFrame.Angles(0, 0, s * 0.35), look.skin) -- pommette
		blob(model, 1.35, 1.25, 0.9, at(s * 0.82, 0.75, -1.72), look.socket)
		local eye = blob(model, 0.8, 0.8, 0.7, at(s * 0.82, 0.75, -1.95), rgb(236, 230, 214))
		eye.Name = "Eye"
		blob(model, 0.36, 0.36, 0.2, at(s * 0.8, 0.75, -2.28), look.iris, M.Neon)
		blob(model, 0.12, 0.12, 0.1, at(s * 0.8, 0.75, -2.38), rgb(0, 0, 0))
		-- cernes et veines
		for v = 0, 2 do
			bar(model, 0.05, 0.9, 0.06, at(s * (0.5 + v * 0.35), -0.35, -1.98 + v * 0.2) * CFrame.Angles(0.2, 0, s * (v - 1) * 0.3), look.socket)
		end
		blob(model, 0.3, 0.45, 0.3, at(s * 0.2, -0.35, -2.1), look.socket) -- narines
		blob(model, 0.6, 1.2, 0.9, at(s * 2, 0.4, 0), look.skin) -- oreille
	end
	-- Bouche béante
	blob(model, 2.4, 1.4 + look.jaw, 1.4, at(0, -1.7 - look.jaw * 0.4, -1.15), rgb(20, 2, 4))
	table.insert(jaw, blob(model, 2.8, 1.2, 2.6, at(0, -2.5 - look.jaw, -0.6), look.skin))
	table.insert(jaw, blob(model, 1, 0.35, 1.4, at(0, -2 - look.jaw * 0.8, -1.4), rgb(96, 20, 28))) -- langue
	for i = -4, 4 do
		local bend = math.abs(i) * 0.07
		local long = 0.55 + (if i % 2 == 0 then 0.3 else 0)
		bar(model, 0.22, long, 0.18, at(i * 0.25, -1.15 - long / 2, -1.85 + bend) * CFrame.Angles(0.1, 0, i * 0.05), look.tooth)
		table.insert(jaw, bar(model, 0.2, long, 0.18, at(i * 0.24, -2.05 - look.jaw + long / 2, -1.75 + bend) * CFrame.Angles(-0.1, 0, -i * 0.05), look.tooth))
	end
	-- Cheveux en mèches
	local rng = Random.new(5)
	for i = 0, 34 do
		local angle = i / 34 * math.pi + math.rad(rng:NextNumber(-4, 4))
		local x, z = math.cos(angle) * 2.05, math.sin(angle) * 1.6
		local length = rng:NextNumber(4, 7)
		bar(model, 0.22, length, 0.16, at(x, 2.4 - length / 2, z - 0.4) * CFrame.Angles(rng:NextNumber(-0.1, 0.1), 0, x * 0.05), look.hair, M.Fabric)
	end
	blob(model, 4.3, 2.6, 4.2, at(0, 2.2, 0.35), look.hair, M.Fabric)
	for i = -2, 2 do -- mèches devant le visage
		local length = rng:NextNumber(1.6, 3.4)
		bar(model, 0.13, length, 0.08, at(i * 0.7 + 0.2, 2.35 - length / 2, -1.75) * CFrame.Angles(0.12, 0, i * 0.08), look.hair, M.Fabric)
	end
	-- Mains griffues, de chaque côté
	local hands = {}
	for _, s in { -1, 1 } do
		table.insert(hands, blob(model, 1.7, 1.9, 0.8, at(s * 4, -1.6, -1.6), look.skin))
		for f = -2, 2 do
			local base = at(s * 4 + f * 0.36, -0.2 + (2 - math.abs(f)) * 0.15, -2) * CFrame.Angles(-0.5, 0, -f * 0.12)
			table.insert(hands, bar(model, 0.26, 1.9, 0.26, base, look.skin))
			table.insert(hands, bar(model, 0.14, 0.8, 0.14, base * at(0, 1.2, -0.15) * CFrame.Angles(-0.4, 0, 0), rgb(30, 24, 22)))
		end
	end
	return model, jaw, hands
end

-- Chaque sujet renvoie : modèle, hauteur du visage, animation(ouverture 0..1, temps)
local function dollSubject()
	local model, jaw, hands = build("doll")
	local jawStart, handStart = {}, {}
	for i, p in jaw do
		jawStart[i] = p.CFrame
	end
	for i, p in hands do
		handStart[i] = p.CFrame
	end
	return model, Vector3.new(0, -0.6, 0), 1, function(open)
		for i, p in jaw do
			p.CFrame = jawStart[i] * CFrame.new(0, (1 - open) * 1.1, 0)
		end
		for i, p in hands do
			p.CFrame = handStart[i] + Vector3.new(0, -2 + open * 2, open * -1.4)
		end
	end
end

local function creatureSubject(look)
	local rig = Creature.build(look)
	return rig.model, rig.limbs.Head[1].part.Position - Vector3.new(0, 0.75, 0), 0.68, function(open, time)
		Creature.pose(rig, CFrame.new(), 0, 0, open * 0.95, math.sin(time * 60) * 0.12 * open)
	end
end

-- Un vrai modèle 3D chargé par le serveur (voir Monsters), s'il y en a un
local function modelSubject()
	local folder = ReplicatedStorage:FindFirstChild("Monsters")
	local models = if folder then folder:GetChildren() else {}
	if #models == 0 then
		return nil
	end
	local model = models[math.random(1, #models)]:Clone()
	local head = model:FindFirstChild("Head", true)
	if not head then
		model:Destroy()
		return nil
	end
	model:PivotTo(CFrame.new())
	return model, head.Position, 0.5, function(open, time)
		model:PivotTo(CFrame.Angles(-0.2 * open, 0, math.sin(time * 60) * 0.06 * open))
	end
end

local busy = false

-- kind : "shadow" (mort), "doll" (poupée maudite) ou "random"
function Screamer.play(gui, kind)
	if busy then
		return
	end
	busy = true
	local model, face, zoom, animate
	if kind == "doll" then
		model, face, zoom, animate = dollSubject()
	elseif kind == "random" then
		if math.random() < 0.4 then
			model, face, zoom, animate = modelSubject()
		end
		if not model then
			model, face, zoom, animate = creatureSubject(if math.random() < 0.5 then "stalker" else "burnt")
		end
	else
		model, face, zoom, animate = creatureSubject("shadow")
	end

	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.new(0, 0, 0)
	back.BorderSizePixel = 0
	back.ZIndex = 60
	back.Parent = gui
	local view = Instance.new("ViewportFrame")
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.Ambient = if kind == "shadow" then rgb(120, 104, 112) else rgb(62, 52, 58)
	view.LightColor = rgb(255, 214, 200)
	view.LightDirection = Vector3.new(0.3, 0.8, 1) -- éclairé par en dessous
	view.ZIndex = 61
	view.Parent = back
	model.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = 60
	camera.Parent = view
	view.CurrentCamera = camera

	-- Deux couches de son : le choc et le cri
	for i, list in { Sounds.Haunt.screamer, Sounds.Haunt.rush } do
		local sound = Instance.new("Sound")
		sound.SoundId = list[math.random(1, #list)]
		sound.Volume = if i == 1 then 1.7 else 0.9
		sound.Parent = SoundService
		sound:Play()
		Debris:AddItem(sound, 3)
	end

	local rng = Random.new()
	local start, length = os.clock(), 1.3
	local connection
	connection = RunService.RenderStepped:Connect(function()
		local time = (os.clock() - start) / length
		if time >= 1 then
			connection:Disconnect()
			back:Destroy()
			busy = false
			return
		end
		-- Surgit du noir, se fige une fraction de seconde, puis se jette sur l'écran
		local distance
		if time < 0.18 then
			distance = 22 - 40 * time
		elseif time < 0.35 then
			distance = 14.8
		else
			distance = 14.8 - 10.6 * math.min(1, (time - 0.35) / 0.2)
		end
		local shake = (if time > 0.35 then 0.32 else 0.06) * zoom
		camera.CFrame = CFrame.lookAt(face - Vector3.new(0, 0, distance * zoom), face)
			* CFrame.new(rng:NextNumber(-shake, shake), rng:NextNumber(-shake, shake), 0)
			* CFrame.Angles(0, 0, rng:NextNumber(-shake, shake) * 0.5)
		animate(math.clamp((time - 0.3) / 0.15, 0, 1), time)
		-- Rares coupures au noir, sans flash blanc
		view.ImageTransparency = if time > 0.75 and rng:NextNumber() < 0.15 then 0.7 else 0
	end)
end

return Screamer
