-- Événements effrayants, propres à chaque joueur : « tu as vu ça ? » « non… »
-- Et le monstre lui-même (Terror) : toujours celui de la map, il ne donne donc aucun indice sur le Double.
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sounds = require(Shared:WaitForChild("Sounds"))
local Sfx = require(Shared:WaitForChild("Sfx"))
local Creature = require(Shared:WaitForChild("Creature"))
local Footsteps = require(script.Parent:WaitForChild("Footsteps"))
local Music = require(script.Parent:WaitForChild("Music"))
local Torch = require(script.Parent:WaitForChild("Torch"))
local Vignette = require(script.Parent:WaitForChild("Vignette"))

local Haunts = { peak = nil :: (() -> boolean)? } -- l'apparition du monstre, branchée par Main

local random = Random.new()
local FLAT = Vector3.new(1, 0, 1)

-- Le sol sous une position : la maison, ou le sous-sol
local function level(position)
	return if position.Y < -5 then -15 else 0
end

local function choose(list)
	return list[random:NextInteger(1, #list)]
end

-- Son dans la tête (position nil) ou placé dans le décor
local function play(list, volume, position, speed)
	local holder = nil
	if position then
		holder = Instance.new("Attachment")
		holder.WorldPosition = position
		holder.Parent = workspace.Terrain
		Debris:AddItem(holder, 12)
	end
	Sfx.play(list, volume, holder, speed, 12)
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
	return Vector3.new(camera.CFrame.X, level(camera.CFrame), camera.CFrame.Z), look.Unit
end

local function around(low, high)
	local feet = viewpoint() or Vector3.new(workspace.CurrentCamera.CFrame.X, level(workspace.CurrentCamera.CFrame), workspace.CurrentCamera.CFrame.Z)
	local angle = random:NextNumber(0, 2 * math.pi)
	return feet + Vector3.new(math.cos(angle), 0, math.sin(angle)) * random:NextNumber(low, high) + Vector3.new(0, 4, 0)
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

local rehearsing = false -- essai depuis le menu, dans Studio

-- Ta lampe meurt. Deux secondes de noir et de silence. Quelque chose respire contre ta nuque. Elle revient.
local function torchFails()
	local feet, look = viewpoint()
	if not feet or not (Torch.isOn() or rehearsing) then
		return false
	end
	Music.duck(true)
	play(Sounds.Torch.click, 0.8)
	Torch.fail(2.6)
	task.wait(1.3)
	feet, look = viewpoint()
	if feet then
		play(Sounds.Haunt.breath, 1.4, feet - look * 2.5 + Vector3.new(0, 5, 0))
	end
	task.wait(1.4)
	Music.duck(false)
	return true
end

-- Des pas dans les tiens. Quand tu t'arrêtes, ils font un pas de trop.
local function followed()
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local feet = viewpoint()
	if not humanoid or not feet or humanoid.MoveDirection.Magnitude < 0.1 then
		return false
	end
	local start, last, extra = os.clock(), 0, 0
	local behindYou = Vector3.new(0, 0, 1)
	while os.clock() - start < 10 and character.Parent do
		local moving = humanoid.MoveDirection
		if moving.Magnitude > 0.1 then
			behindYou, extra = -moving.Unit, 0
		else
			extra += 1
		end
		if extra <= 2 then
			local here = character:GetPivot().Position
			Footsteps.at(Vector3.new(here.X, level(here), here.Z) + behindYou * 7, 1.6)
			last += 1
		elseif last > 5 then
			break
		end
		task.wait(if extra > 0 then 0.55 else 0.36)
	end
	task.wait(0.8)
	play(Sounds.Haunt.breath, 1, character:GetPivot().Position + behindYou * 4)
	return true
end

-- Seul dans une pièce : personne à portée de vue
local function alone()
	local me = Players.LocalPlayer.Character
	local here = viewpoint()
	for _, model in workspace:GetChildren() do
		if here and model ~= me and model:IsA("Model") and not model:GetAttribute("Ghost") and model:FindFirstChildOfClass("Humanoid") then
			if ((model:GetPivot().Position - here) * FLAT).Magnitude < 28 then
				return false
			end
		end
	end
	return true
end

-- ===== Décor =====
local function lampsOn()
	local lights = {}
	local folder = arena()
	for _, lamp in if folder then folder:GetChildren() else {} do
		for _, light in if lamp.Name == "Lamp" then lamp:GetChildren() else {} do
			if light:IsA("Light") and light.Enabled then
				lights[light] = light.Brightness
			end
		end
	end
	return lights
end

-- La lampe morte la plus proche se rallume par à-coups. On voit la pièce. Puis plus rien.
local function revive()
	local feet, lamp, best = viewpoint(), nil, 40
	for _, object in if arena() and feet then arena():GetChildren() else {} do
		if object.Name == "Lamp" and object:GetAttribute("Dead") then
			local distance = ((object.Position - feet) * FLAT).Magnitude
			if distance < best then
				lamp, best = object, distance
			end
		end
	end
	if not lamp then
		return false
	end
	local color = lamp.Color
	play(Sounds.Haunt.spark, 0.9, lamp.Position)
	for _ = 1, random:NextInteger(3, 6) do
		for _, on in { true, false } do
			if not lamp.Parent or not lamp:GetAttribute("Dead") then
				return true -- le serveur a repris la main
			end
			for _, light in lamp:GetChildren() do
				if light:IsA("Light") then
					light.Enabled, light.Color = on, Color3.fromRGB(190, 208, 255)
				end
			end
			lamp.Color = if on then Color3.fromRGB(214, 226, 255) else color
			task.wait(random:NextNumber(0.04, if on then 0.16 else 0.3))
		end
	end
	return true
end

local function flicker()
	if revive() then
		return true
	end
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

local FLASH = Color3.fromRGB(78, 90, 120) -- assez pour deviner la pièce, jamais un voile blanc
-- Un éclair révèle toutes les pièces pendant un instant
local function lightning()
	local before = Lighting.Ambient
	for _ = 1, 2 do
		Lighting.Ambient = FLASH
		task.wait(0.07)
		if Lighting.Ambient == FLASH then
			Lighting.Ambient = before
		end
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
			if distance < best and math.abs(object.Position.Y - feet.Y) < 9 then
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
	local function move(to)
		for _, piece in cabinet:GetChildren() do
			if piece:IsA("BasePart") then
				piece.CFrame = to * cabinet.CFrame:ToObjectSpace(piece.CFrame)
			end
		end
		cabinet.CFrame = to
	end
	animate(1.1, function()
		move(base * CFrame.Angles(0, random:NextNumber(-0.03, 0.03), random:NextNumber(-0.02, 0.02)))
	end)
	move(base)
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
		if object.Name == "Picture" and (object.Position - feet).Magnitude < 24 and math.abs(object.Position.Y - feet.Y) < 12 then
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
		Footsteps.at(position + direction * FLAT * (i * 0.1), 1.3)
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

-- Au sommet d'une vague : { poids, événement, plus fréquent quand on est seul, première nuit }
-- Rien qu'on voie : le seul monstre qu'on croise dans la maison est le vrai, le Traqueur.
local PEAKS = {
	{ 6, torchFails, true, 1 },
	{ 6, followed, true, 1 },
}
-- Le décor, pendant le répit
local SMALL = {
	{ 9, rattle },
	{ 8, fallingPicture },
	{ 6, footstepsAround },
	{ 7, noise("growl", 1.2, 20, 32) },
	{ 6, noise("breath", 1.6, 7, 12) },
	{ 5, noise("run", 1.6, 18, 28) },
	{ 6, flicker },
	{ 5, lightning },
	{ 5, noise("knock", 1, 10, 18) },
	{ 5, noise("tap", 1, 10, 20) },
	{ 2, noise("bell", 0.7, 50, 70) },
}

local currentNight = 1
local lastEvent = nil
local function draw(list, tried)
	local isolated, total, pool = alone(), 0, {}
	for _, entry in list do
		if entry[2] ~= lastEvent and not tried[entry[2]] and currentNight >= (entry[4] or 1) then
			local weight = entry[1] * (if entry[3] and isolated then 2 else 1)
			total += weight
			table.insert(pool, { weight, entry[2] })
		end
	end
	if #pool == 0 then
		return nil
	end
	local roll = random:NextNumber(0, total)
	for _, entry in pool do
		roll -= entry[1]
		if roll <= 0 then
			return entry[2]
		end
	end
	return pool[#pool][2]
end

-- Un événement peut être impossible ici (mur trop proche) : on en tente un autre
local function happen(list)
	local tried = {}
	for _ = 1, #list do
		local event = draw(list, tried)
		if not event then
			break
		end
		tried[event] = true
		local ok, done = pcall(event)
		if not ok then
			warn("Événement effrayant interrompu : " .. tostring(done))
		end
		if done then
			lastEvent = event
			return true
		end
	end
	return false
end

-- ===== La montée =====
-- Rien à voir : seulement des choses qui se rapprochent. Renvoie faux si la partie l'interrompt.
local function build(seconds, allowed)
	local rise = Instance.new("Sound")
	Sfx.tune(rise, Sfx.pick(Sounds.Dread.rise), 1)
	local loud = rise.Volume
	rise.Volume = 0
	rise.Parent = SoundService
	rise:Play()
	TweenService:Create(rise, TweenInfo.new(seconds), { Volume = loud }):Play()
	Vignette.set(0.5, seconds) -- la musique continue de monter : elle ne se coupe qu'à la toute fin
	local start, nextStep, breathed, sparked = os.clock(), 0, false, false
	local angle = random:NextNumber(-0.7, 0.7)
	local fine = true
	while os.clock() - start < seconds do
		local k = (os.clock() - start) / seconds
		if not allowed() then
			fine = false
			break
		end
		local feet, look = viewpoint()
		if feet and k * seconds >= nextStep then
			-- Des pas dans ton dos, de plus en plus près, de plus en plus vite
			nextStep = k * seconds + 1.15 - 0.75 * k
			local back = CFrame.Angles(0, angle, 0) * -look
			Footsteps.at(feet + back * (24 - 17 * k), 1 + k)
		end
		if k > 0.45 and not sparked then
			sparked = true
			task.spawn(flicker)
		elseif k > 0.75 and not breathed and feet then
			breathed = true
			play(Sounds.Dread.howl, 0.7, feet - look * 5 + Vector3.new(0, 5, 0))
		end
		task.wait(0.05)
	end
	-- Le silence, d'un coup : c'est lui qui prévient
	Music.duck(true)
	TweenService:Create(rise, TweenInfo.new(0.12), { Volume = 0 }):Play()
	Debris:AddItem(rise, 0.3)
	if fine then
		task.wait(random:NextNumber(0.5, 1.3))
	end
	return fine and allowed() ~= nil
end

-- `canHaunt()` : nil, "CALM" ou "HUNT". `mapName()` : la map en cours.
function Haunts.start(config, canHaunt, mapName)
	local function between(range)
		return random:NextNumber(range[1], range[2]) * (1 - config.HauntPerNight * (currentNight - 1))
	end
	task.spawn(function()
		while true do
			local slow = if canHaunt() == "CALM" then config.HauntCalmFactor else 1
			-- De pire en pire. Pendant le calme, on l'entend seulement.
			local rest = between(config.DreadRest) * slow * config.DreadNight[math.clamp(currentNight, 1, #config.DreadNight)]
			task.wait(rest / 2)
			if canHaunt() then
				happen(SMALL)
			end
			task.wait(rest / 2)
			if canHaunt() then
				-- Parfois la montée ne donne rien : on ne peut pas apprendre le rythme
				if build(between(config.DreadBuild), canHaunt) and random:NextNumber() > config.DreadFalse then
					if not (Haunts.peak and random:NextNumber() < config.TerrorChance and Haunts.peak()) then
						happen(PEAKS)
					end
				end
				Music.duck(false)
				Vignette.set(0, 2.5)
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
	currentNight = math.clamp(night, 1, 4)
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

-- Studio seulement : rejoue un moment précis depuis le menu
local TESTS = {
	torch = torchFails,
	steps = followed,
	wave = function()
		local ok = build(8, function()
			return "HUNT"
		end) and happen(PEAKS)
		Music.duck(false)
		Vignette.set(0, 2.5)
		return ok
	end,
}
function Haunts.rehearse(name)
	if not RunService:IsStudio() then
		return false
	end
	rehearsing = true
	local done = TESTS[name]()
	rehearsing = false
	return done
end

return Haunts
