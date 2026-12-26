-- Événements effrayants, propres à chaque joueur : « tu as vu ça ? » « non… »
-- Purement visuels et sonores : ils ne donnent aucun indice sur le Double.
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Haunts = {}

local random = Random.new()
local BLACK = Color3.fromRGB(4, 4, 7)

local function play(id, volume, speed)
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume
	sound.PlaybackSpeed = speed or 1
	sound.Parent = SoundService
	sound:Play()
	Debris:AddItem(sound, 8)
end

local function piece(model, size, cframe, color, material)
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Parent = model
	return p
end

-- Une silhouette au fond de la pièce, moins d'une seconde
local function apparition(config)
	local camera = workspace.CurrentCamera
	local look = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.1 then
		return
	end
	look = look.Unit
	local origin = Vector3.new(camera.CFrame.X, 5, camera.CFrame.Z)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace:FindFirstChild("Map") } -- ignore les personnages
	local hit = workspace:Raycast(origin, look * 38, params)
	local distance = if hit then hit.Distance - 2 else 36
	if distance < 12 then
		return -- trop près d'un mur : on la garde pour plus tard
	end
	local base = CFrame.lookAt(origin + look * distance - Vector3.new(0, 5, 0), origin - Vector3.new(0, 5, 0))
	local model = Instance.new("Model")
	piece(model, Vector3.new(2, 7, 1.2), base * CFrame.new(0, 3.5, 0), BLACK, Enum.Material.SmoothPlastic)
	piece(model, Vector3.new(1.6, 1.9, 1.5), base * CFrame.new(0, 7.8, 0), BLACK, Enum.Material.SmoothPlastic)
	for _, x in { -0.4, 0.4 } do
		piece(model, Vector3.new(0.3, 0.16, 0.1), base * CFrame.new(x, 8, -0.8), Color3.fromRGB(255, 25, 25), Enum.Material.Neon)
	end
	model.Parent = workspace
	Debris:AddItem(model, random:NextNumber(0.5, 0.9))
	play(config.HauntSounds.sting, 0.6)
end

local function flicker()
	local map = workspace:FindFirstChild("Map")
	if not map then
		return
	end
	local lights = {}
	for _, lamp in map:GetChildren() do
		local light = lamp.Name == "Lamp" and lamp:FindFirstChildOfClass("PointLight")
		if light and light.Enabled then
			lights[light] = light.Brightness
		end
	end
	for _ = 1, random:NextInteger(3, 6) do
		for light, brightness in lights do
			light.Brightness = brightness * 0.1
		end
		task.wait(random:NextNumber(0.04, 0.12))
		for light, brightness in lights do
			-- Si le serveur a changé l'éclairage entre-temps, on n'y touche plus
			if math.abs(light.Brightness - brightness * 0.1) < 0.01 then
				light.Brightness = brightness
			else
				lights[light] = nil
			end
		end
		task.wait(random:NextNumber(0.05, 0.2))
	end
end

-- Elle fonce sur toi, puis disparaît juste avant de te toucher
local function charge(config)
	local camera = workspace.CurrentCamera
	local look = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.1 then
		return
	end
	look = look.Unit
	local feet = Vector3.new(camera.CFrame.X, 0, camera.CFrame.Z)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace:FindFirstChild("Map") }
	if workspace:Raycast(feet + Vector3.new(0, 5, 0), look * 26, params) then
		return
	end
	local model = Instance.new("Model")
	local body = piece(model, Vector3.new(2.4, 8, 1.4), CFrame.new(0, 4, 0), BLACK, Enum.Material.SmoothPlastic)
	piece(model, Vector3.new(1.8, 2, 1.6), CFrame.new(0, 9, 0), BLACK, Enum.Material.SmoothPlastic)
	for _, x in { -0.45, 0.45 } do
		piece(model, Vector3.new(0.35, 0.2, 0.1), CFrame.new(x, 9.2, -0.85), Color3.fromRGB(255, 25, 25), Enum.Material.Neon)
	end
	model.PrimaryPart = body
	model.Parent = workspace
	play(config.Scream, 0.9, 1.15)
	local start = os.clock()
	while os.clock() - start < 0.55 do
		local progress = (os.clock() - start) / 0.55
		local position = feet + look * (26 - 21 * progress) + Vector3.new(0, 4, 0)
		model:PivotTo(CFrame.lookAt(position, Vector3.new(feet.X, 4, feet.Z)))
		task.wait()
	end
	model:Destroy()
end

-- `canHaunt()` : vrai quand le joueur est vivant et dans le chalet
function Haunts.start(config, canHaunt)
	local events = {
		function()
			charge(config)
		end,
		function()
			apparition(config)
		end,
		function()
			play(config.HauntSounds.slam, 0.7)
			flicker()
		end,
		flicker,
		function()
			play(config.HauntSounds.creak, 0.6)
		end,
		function()
			play(config.HauntSounds.whispers, 0.5, 0.85)
		end,
	}
	task.spawn(function()
		local last = 0
		while true do
			task.wait(random:NextNumber(config.HauntDelay[1], config.HauntDelay[2]))
			if canHaunt() then
				local pick = random:NextInteger(1, #events)
				if pick == last then
					pick = pick % #events + 1
				end
				last = pick
				events[pick]()
			end
		end
	end)
end

-- La silhouette de la fenêtre se rapproche chaque nuit
function Haunts.watcher(night)
	local map = workspace:FindFirstChild("Map")
	if not map then
		return
	end
	local z = ({ -56, -49, -43 })[math.clamp(night, 1, 3)]
	for _, object in map:GetChildren() do
		if object.Name == "WatcherEye" then
			object.Position = Vector3.new(object.Position.X, object.Position.Y, z + 0.85)
		elseif object.Name == "WatcherBody" or object.Name == "WatcherHead" then
			object.Position = Vector3.new(object.Position.X, object.Position.Y, z)
		end
	end
end

-- Visage plein écran à la mort
function Haunts.jumpscare(gui)
	local face = Instance.new("Frame")
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Position = UDim2.fromScale(0.5, 0.5)
	face.Size = UDim2.fromScale(0.5, 0.5)
	face.BackgroundColor3 = BLACK
	face.BorderSizePixel = 0
	face.ZIndex = 50
	face.Parent = gui
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 0.8
	ratio.Parent = face
	local function oval(x, y, w, h, color, z)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(x, y)
		f.Size = UDim2.fromScale(w, h)
		f.BackgroundColor3 = color
		f.BorderSizePixel = 0
		f.ZIndex = z
		f.Parent = face
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = f
	end
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.45, 0)
	corner.Parent = face
	for _, x in { 0.28, 0.72 } do
		oval(x, 0.36, 0.26, 0.17, Color3.fromRGB(240, 235, 225), 51)
		oval(x, 0.36, 0.09, 0.07, Color3.fromRGB(230, 0, 0), 52)
	end
	oval(0.5, 0.74, 0.6, 0.3, Color3.fromRGB(70, 0, 5), 51)
	for i = 0, 5 do
		oval(0.27 + i * 0.092, 0.64, 0.05, 0.09, Color3.fromRGB(235, 230, 210), 52)
	end
	TweenService:Create(face, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.fromScale(1.7, 1.7) }):Play()
	Debris:AddItem(face, 0.8)
end

return Haunts
