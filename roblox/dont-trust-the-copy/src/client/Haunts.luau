-- Événements effrayants, propres à chaque joueur : « tu as vu ça ? » « non… »
-- Purement visuels et sonores : ils ne donnent aucun indice sur le Double.
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sounds = require(Shared:WaitForChild("Sounds"))
local Creature = require(Shared:WaitForChild("Creature"))
local Footsteps = require(script.Parent:WaitForChild("Footsteps"))

local Haunts = {}

local random = Random.new()
local FLAT = Vector3.new(1, 0, 1)
local LOOKS = { "stalker", "shadow", "burnt" }

local function choose(list)
	return list[random:NextInteger(1, #list)]
end

-- Son dans la tête (position nil) ou placé dans le décor
local function play(list, volume, position, speed)
	local sound = Instance.new("Sound")
	sound.SoundId = choose(list)
	sound.Volume = volume
	sound.PlaybackSpeed = speed or random:NextNumber(0.94, 1.06)
	local holder = sound
	if position then
		holder = Instance.new("Attachment")
		holder.WorldPosition = position
		holder.Parent = workspace.Terrain
		sound.RollOffMinDistance = 10
		sound.RollOffMaxDistance = 130
		sound.Parent = holder
	else
		sound.Parent = SoundService
	end
	sound:Play()
	Debris:AddItem(holder, 12)
end

local function arena()
	local map = workspace:FindFirstChild("Map")
	return map and map:FindFirstChild("Arena")
end

-- Point au sol sous la caméra, et direction du regard à plat
local function viewpoint()
	local camera = workspace.CurrentCamera
	local look = camera.CFrame.LookVector * FLAT
	if look.Magnitude < 0.1 then
		return nil
	end
	return Vector3.new(camera.CFrame.X, 0, camera.CFrame.Z), look.Unit
end

local function clear(from, direction, length)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace:FindFirstChild("Map") }
	local hit = workspace:Raycast(from + Vector3.new(0, 5, 0), direction * length, params)
	return if hit then hit.Distance else length
end

local function around(low, high)
	local feet = viewpoint() or workspace.CurrentCamera.CFrame.Position * FLAT
	local angle = random:NextNumber(0, 2 * math.pi)
	return feet + Vector3.new(math.cos(angle), 0, math.sin(angle)) * random:NextNumber(low, high) + Vector3.new(0, 4, 0)
end

-- ===== Monstres =====
-- Un vrai modèle 3D si le serveur en a chargé un, sinon la créature sculptée.
-- Renvoie move(position au sol, point regardé, avancement, effort, bras tendus) et remove().
local function spawnMonster()
	local folder = ReplicatedStorage:FindFirstChild("Monsters")
	local models = if folder then folder:GetChildren() else {}
	if #models > 0 and random:NextNumber() < 0.5 then
		local model = choose(models):Clone()
		local root = model:FindFirstChild("HumanoidRootPart")
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local height = model:GetAttribute("Height") or 3
		root.Anchored = true
		model.Parent = workspace.CurrentCamera -- hors de workspace : ignoré par les bruits de pas
		local track
		local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
		return function(feet, target, _, effort)
			model:PivotTo(CFrame.lookAt(feet + Vector3.new(0, height, 0), Vector3.new(target.X, feet.Y + height, target.Z)))
			if animator and not track and humanoid.RigType == Enum.HumanoidRigType.R15 then
				local animation = Instance.new("Animation")
				animation.AnimationId = if effort > 0 then "rbxassetid://616163682" else "rbxassetid://616158929" -- démarche de zombie Roblox
				track = animator:LoadAnimation(animation)
				track:Play(0)
			end
		end, function()
			model:Destroy()
		end
	end
	local rig = Creature.build(choose(LOOKS))
	rig.model.Parent = workspace.CurrentCamera
	return function(feet, target, stride, effort, reach)
		local flat = Vector3.new(target.X, feet.Y, target.Z)
		Creature.pose(rig, CFrame.lookAt(feet, flat), stride, effort, reach, math.sin(os.clock() * 9) * 0.12 + 0.15)
	end, function()
		rig.model:Destroy()
	end
end

local function animate(seconds, step)
	local start = os.clock()
	while true do
		local progress = (os.clock() - start) / seconds
		if progress >= 1 then
			return
		end
		step(progress)
		RunService.Heartbeat:Wait()
	end
end

-- Immobile au fond de la pièce, une seconde
local function apparition()
	local feet, look = viewpoint()
	if not feet then
		return false
	end
	local distance = clear(feet, look, 38) - 3
	if distance < 12 then
		return false
	end
	local move, remove = spawnMonster()
	play(Sounds.Haunt.sting, 0.7)
	animate(random:NextNumber(0.7, 1.3), function()
		move(feet + look * distance, feet, 0, 0, 0)
	end)
	remove()
	return true
end

-- Il fonce sur toi, puis disparaît juste avant de te toucher
local function charge()
	local feet, look = viewpoint()
	if not feet or clear(feet, look, 30) < 29 then
		return false
	end
	local move, remove = spawnMonster()
	play(Sounds.Haunt.rush, 1)
	animate(0.75, function(progress)
		move(feet + look * (28 - 24 * progress * progress), feet, progress * 16, 1, progress)
	end)
	remove()
	return true
end

-- Il traverse la pièce devant toi en courant
local function crossing()
	local feet, look = viewpoint()
	if not feet then
		return false
	end
	local distance = math.min(clear(feet, look, 30) - 3, 24)
	if distance < 13 then
		return false
	end
	local side = Vector3.new(-look.Z, 0, look.X) * (if random:NextNumber() < 0.5 then 1 else -1)
	local center = feet + look * distance
	local move, remove = spawnMonster()
	local steps = 0
	animate(0.9, function(progress)
		local position = center + side * (11 - 22 * progress)
		move(position, position - side, progress * 20, 1, 0)
		if progress * 5 > steps then
			steps += 1
			play(Sounds.Haunt.run, 1, position)
		end
	end)
	remove()
	return true
end

-- Il est derrière toi. Il ne disparaît que quand tu te retournes.
local function behind()
	local feet, look = viewpoint()
	if not feet or clear(feet, -look, 13) < 12 then
		return false
	end
	local spot = feet - look * 10
	local move, remove = spawnMonster()
	play(Sounds.Haunt.breath, 1, spot + Vector3.new(0, 7, 0))
	local start = os.clock()
	local seen = nil
	while os.clock() - start < 9 do
		local here, now = viewpoint()
		if not here or (here - spot).Magnitude > 40 then
			break
		end
		move(spot, here, 0, 0, if seen then 0.8 else 0)
		if not seen and now:Dot((spot - here).Unit) > 0.6 then
			seen = os.clock()
			play(Sounds.Haunt.rush, 0.9)
		elseif seen and os.clock() - seen > 0.45 then
			break
		end
		RunService.Heartbeat:Wait()
	end
	remove()
	return true
end

-- ===== Décor =====
local function lampsOn()
	local lights = {}
	local folder = arena()
	for _, lamp in if folder then folder:GetChildren() else {} do
		local light = lamp.Name == "Lamp" and lamp:FindFirstChildOfClass("PointLight")
		if light and light.Enabled then
			lights[light] = light.Brightness
		end
	end
	return lights
end

local function flicker()
	local lights = lampsOn()
	play(Sounds.Haunt.spark, 0.5, around(4, 9))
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
	return true
end

-- Un éclair révèle toutes les pièces pendant un instant
local function lightning()
	local before = Lighting.Ambient
	for _ = 1, 2 do
		Lighting.Ambient = Color3.fromRGB(150, 165, 200)
		task.wait(0.07)
		Lighting.Ambient = before
		task.wait(0.09)
	end
	task.wait(random:NextNumber(0.3, 1))
	play(Sounds.Haunt.thunder, 0.9)
	return true
end

-- L'armoire la plus proche tremble comme si quelqu'un voulait sortir
local function rattle()
	local folder, feet = arena(), viewpoint()
	if not folder or not feet then
		return false
	end
	local cabinet, best = nil, 26
	for _, object in folder:GetChildren() do
		if object.Name == "Cabinet" then
			local distance = ((object.Position - feet) * FLAT).Magnitude
			if distance < best then
				cabinet, best = object, distance
			end
		end
	end
	if not cabinet then
		return false
	end
	local base = cabinet:GetAttribute("Home") or cabinet.CFrame
	cabinet:SetAttribute("Home", base)
	play(Sounds.Haunt.handle, 1, cabinet.Position)
	play(Sounds.Haunt.knock, 1, cabinet.Position)
	animate(1.1, function()
		cabinet.CFrame = base * CFrame.Angles(0, random:NextNumber(-0.03, 0.03), random:NextNumber(-0.02, 0.02))
	end)
	cabinet.CFrame = base
	return true
end

-- Un cadre se décroche du mur
local function fallingPicture()
	local folder, feet = arena(), viewpoint()
	if not folder or not feet then
		return false
	end
	local near = {}
	for _, object in folder:GetChildren() do
		if object.Name == "Picture" and (object.Position - feet).Magnitude < 24 then
			table.insert(near, object)
		end
	end
	if #near == 0 then
		return false
	end
	local source = choose(near)
	local copy = source:Clone()
	copy.CanCollide = false
	copy.Parent = workspace.CurrentCamera
	Debris:AddItem(copy, 6)
	local ground = Vector3.new(copy.Position.X, 0.3, copy.Position.Z)
	local info = TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(copy, info, { CFrame = CFrame.new(ground) * CFrame.Angles(math.rad(82), random:NextNumber(0, 3), 0) }):Play()
	task.wait(0.52)
	play(Sounds.Haunt.glass, 1, ground)
	return true
end

local function footstepsAround()
	local position = around(9, 15)
	local direction = (viewpoint() or position) - position
	for i = 0, random:NextInteger(4, 7) do
		Footsteps.play(position + direction * FLAT * (i * 0.1), Enum.Material.WoodPlanks, 1.3)
		task.wait(random:NextNumber(0.2, 0.3))
	end
	return true
end

local function noise(name, volume, low, high)
	return function()
		play(Sounds.Haunt[name], volume, around(low, high))
		return true
	end
end

-- { poids, événement }
local EVENTS = {
	{ 10, apparition },
	{ 7, charge },
	{ 9, crossing },
	{ 8, behind },
	{ 9, rattle },
	{ 8, fallingPicture },
	{ 9, footstepsAround },
	{ 6, flicker },
	{ 5, lightning },
	{ 6, noise("giggle", 0.9, 3, 6) },
	{ 6, noise("breath", 1, 2, 4) },
	{ 5, noise("knock", 1, 10, 18) },
	{ 5, noise("tap", 1, 10, 20) },
	{ 4, noise("growl", 0.9, 12, 22) },
	{ 4, noise("bone", 1, 4, 9) },
	{ 2, noise("bell", 0.7, 50, 70) },
}

local function randomEvent(last)
	local total = 0
	for _, entry in EVENTS do
		total += entry[1]
	end
	while true do
		local roll = random:NextNumber(0, total)
		for _, entry in EVENTS do
			roll -= entry[1]
			if roll <= 0 then
				if entry[2] ~= last then
					return entry[2]
				end
				break
			end
		end
	end
end

-- `canHaunt()` : nil, "CALM" ou "HUNT". `mapName()` : la map en cours.
function Haunts.start(config, canHaunt, mapName)
	task.spawn(function()
		local last
		while true do
			local slow = if canHaunt() == "CALM" then config.HauntCalmFactor else 1
			task.wait(random:NextNumber(config.HauntDelay[1], config.HauntDelay[2]) * slow)
			if canHaunt() then
				-- Un événement peut être impossible ici (mur trop proche) : on en tente un autre
				for _ = 1, 5 do
					local event = randomEvent(last)
					local ok, done = pcall(event)
					if not ok then
						warn("Événement effrayant interrompu : " .. tostring(done))
					end
					if done then
						last = event
						break
					end
				end
			end
		end
	end)
	-- Bruitages permanents, tirés du décor de la map
	task.spawn(function()
		while true do
			task.wait(random:NextNumber(config.ScatterDelay[1], config.ScatterDelay[2]))
			if canHaunt() then
				local pool = table.clone(Sounds.Scatter.common)
				for _, entry in Sounds.Scatter[mapName()] or {} do
					table.insert(pool, entry)
					table.insert(pool, entry) -- la map a deux fois plus de chances
				end
				local entry = choose(pool)
				play(entry[1], entry[2], around(entry[3], entry[4]))
			end
		end
	end)
end

-- La silhouette de la fenêtre se rapproche chaque nuit
local watcher
function Haunts.watcher(night)
	if watcher then
		watcher.model:Destroy()
		watcher = nil
	end
	local folder = arena()
	if not folder or night < 1 then
		return
	end
	local z = (folder:GetAttribute("WatcherWall") or 0) - ({ 16, 9, 5, 3 })[math.clamp(night, 1, 4)]
	watcher = Creature.build("shadow")
	watcher.model.Name = "Watcher"
	watcher.model.Parent = folder
	Creature.pose(watcher, CFrame.lookAt(Vector3.new(0, -1, z), Vector3.new(0, -1, 0)), 0, 0, if night >= 4 then 0.9 else 0, 0.3)
end

return Haunts
