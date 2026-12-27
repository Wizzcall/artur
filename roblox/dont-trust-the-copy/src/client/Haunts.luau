-- Événements effrayants, propres à chaque joueur : « tu as vu ça ? » « non… »
-- Purement visuels et sonores : ils ne donnent aucun indice sur le Double.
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
local Mutation = require(script.Parent:WaitForChild("Mutation"))
local Torch = require(script.Parent:WaitForChild("Torch"))
local Vignette = require(script.Parent:WaitForChild("Vignette"))

local Haunts = {}

local random = Random.new()
local FLAT = Vector3.new(1, 0, 1)
local currentMap = function()
	return ""
end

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

local function clear(from, direction, length)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace:FindFirstChild("Map") }
	local hit = workspace:Raycast(from + Vector3.new(0, 5, 0), direction * length, params)
	return if hit then hit.Distance else length
end

local function around(low, high)
	local feet = viewpoint() or Vector3.new(workspace.CurrentCamera.CFrame.X, level(workspace.CurrentCamera.CFrame), workspace.CurrentCamera.CFrame.Z)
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
	local rig = Creature.build(if Creature.Looks[currentMap()] then currentMap() else "stalker")
	rig.model.Parent = workspace.CurrentCamera
	-- Une lueur froide au ras du visage : on le lit même dans le noir complet
	local glow = Instance.new("Part")
	glow.Name = "FaceLight"
	glow.Size, glow.Transparency = Vector3.one * 0.1, 1
	glow.Anchored, glow.CanCollide, glow.CanQuery, glow.CanTouch = true, false, false, false
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromRGB(190, 204, 226), 20, 4, false
	light.Parent = glow
	glow.Parent = rig.model
	-- Il bouge comme un film auquel il manque des images, avec des coups de tête trop rapides
	local nextFrame, tilt, twitchAt = 0, 0.15, os.clock() + random:NextNumber(0.2, 0.6)
	local function move(feet, target, stride, effort, reach, jaw)
		local now = os.clock()
		if now < nextFrame then
			return
		end
		nextFrame = now + random:NextNumber(0.045, 0.085)
		if now > twitchAt then
			tilt = random:NextNumber(-0.75, 0.75)
			twitchAt = now + (if random:NextNumber() < 0.4 then 0.07 else random:NextNumber(0.35, 0.9))
			play(Sounds.Haunt.bone, 0.35, feet + Vector3.new(0, 7, 0), 1.3)
		end
		local flat = Vector3.new(target.X, feet.Y, target.Z)
		local ground = CFrame.lookAt(feet, flat)
		local face = Creature.pose(rig, ground, stride, effort, reach, tilt, (jaw or 0.2) + random:NextNumber(0, 0.12))
		glow.Position = face + ground.LookVector * 1.6 - Vector3.new(0, 1.6, 0)
	end
	Sfx.voice(glow, Sounds.Monster.voice, 1.3, 1.2, 2.6) -- chaque fois qu'on le voit, on l'entend
	return move, function()
		rig.model:Destroy()
	end, rig, glow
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

-- De tout près, il se baisse : son visage arrive à hauteur de tes yeux, pas son torse
local function faceDown(position)
	return Vector3.new(position.X, workspace.CurrentCamera.CFrame.Y - 8.2, position.Z)
end

-- L'écran coupé un battement de cils : tout peut bouger pendant ce temps
local function blink(seconds)
	local lights = {}
	local folder = arena()
	for _, lamp in if folder then folder:GetChildren() else {} do
		if lamp.Name == "Lamp" then
			for _, light in lamp:GetChildren() do
				if light:IsA("Light") and light.Enabled then
					lights[light] = light.Brightness
					light.Brightness = 0
				end
			end
		end
	end
	Torch.fail(seconds)
	task.wait(seconds)
	for light, brightness in lights do
		if light.Brightness == 0 then -- sinon le serveur a repris la main
			light.Brightness = brightness
		end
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
	play(Sounds.Haunt.sting, 0.9)
	play(Sounds.Monster.spot, 1.2, feet + look * distance)
	animate(random:NextNumber(1.1, 1.8), function(k)
		move(feet + look * distance, feet, 0, 0, k * 0.5, k)
	end)
	blink(0.25)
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
	play(Sounds.Monster.spot, 1.6, center)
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
	local room = if feet then clear(feet, -look, 13) else 0
	if room < 7 then
		return false
	end
	local spot = feet - look * math.min(room - 2, 10)
	local move, remove = spawnMonster()
	play(Sounds.Haunt.breath, 1, spot + Vector3.new(0, 7, 0))
	local start = os.clock()
	local seen = nil
	while os.clock() - start < 9 do
		local here, now = viewpoint()
		if not here or (here - spot).Magnitude > 40 then
			break
		end
		if seen then -- il se penche d'un coup, à deux pas de toi
			move(faceDown(here - ((here - spot) * FLAT).Unit * 4.6), here, 0, 0, 1, 1.2)
		else
			move(spot, here, 0, 0, 0, 0.1)
		end
		if not seen and now:Dot((spot - here).Unit) > 0.6 then
			seen = os.clock()
			Mutation.cry(1.6)
		elseif seen and os.clock() - seen > 0.55 then
			break
		end
		RunService.Heartbeat:Wait()
	end
	remove()
	return true
end

-- Il ne bouge que quand tu ne le regardes pas. Et si tu le fixes trop longtemps, la lumière cligne pour lui.
local function statue()
	local feet, look = viewpoint()
	if not feet then
		return false
	end
	local distance = math.min(clear(feet, look, 34) - 3, 28)
	if distance < 15 then
		return false
	end
	local spot = feet + look * distance
	local move, remove = spawnMonster()
	local reach, stared, last, steps = 0, 0, os.clock(), 0
	local start = last
	move(spot, feet, 0, 0, 0)
	play(Sounds.Dread.swell, 0.6)
	while os.clock() - start < 16 do
		RunService.Heartbeat:Wait()
		local now = os.clock()
		local step = now - last
		last = now
		local here, facing = viewpoint()
		if not here then
			break
		end
		local gap = (here - spot) * FLAT
		if gap.Magnitude > 60 or math.abs(here.Y - spot.Y) > 3 then
			break -- semé
		end
		local seen = facing:Dot(-gap.Unit) > 0.5
		stared = if seen then stared + step else 0
		local forward = 0
		if not seen then
			forward = 15 * step
		elseif stared > 1.5 then
			stared = 0
			play(Sounds.Haunt.spark, 0.5)
			blink(0.28)
			last = os.clock()
			forward = math.max(5, gap.Magnitude * 0.4)
		end
		if forward > 0 then
			-- Un mur entre vous : il attend
			forward = math.min(forward, math.max(0, clear(spot, gap.Unit, forward + 2) - 2), gap.Magnitude - 7)
			if forward > 0 then
				spot += gap.Unit * forward
				steps += forward
				reach = math.clamp(1 - (gap.Magnitude - 6) / 22, 0, 1)
				move(spot, here, steps * 0.6, 0.4, reach, 0.2 + reach * 0.7)
				if steps % 5 < forward then
					play(Sounds.Haunt.run, 0.9, spot)
				end
			end
		end
		if (here - spot).Magnitude < 7.5 and seen then
			-- À portée de main
			Mutation.cry(1.8)
			animate(0.4, function(k)
				local at = viewpoint() or here
				local away = ((spot - at) * FLAT).Unit
				move(faceDown(at + away * (6 - 2.4 * k)), at, 0, 0, 1, 1.2)
			end)
			blink(0.6)
			remove()
			return true
		end
	end
	remove()
	return true
end

-- À quatre pattes au bout de la pièce. Il t'a vu. Il galope.
local function charge()
	local feet, look = viewpoint()
	if not feet then
		return false
	end
	local distance = math.min(clear(feet, look, 36) - 4, 30)
	if distance < 18 then
		return false
	end
	local _, remove, rig, glow = spawnMonster()
	if not rig then -- modèle importé : il ne sait pas ramper
		remove()
		return false
	end
	local from = feet + look * distance
	local function crawl(at, target, stride, jaw, twist)
		local face = Creature.crawl(rig, CFrame.lookAt(at, Vector3.new(target.X, at.Y, target.Z)), stride, random:NextNumber(-0.15, 0.15), jaw, twist)
		glow.Position = face + ((target - at) * FLAT).Unit * 1.4
	end
	play(Sounds.Haunt.growl, 1, from + Vector3.new(0, 4, 0), 0.8)
	animate(1.1, function(k)
		-- Il tourne la tête à l'envers avant de partir
		crawl(from, feet, 0, 0.2, math.clamp((k - 0.45) * 8, 0, 1) * math.pi)
	end)
	local quiet = Mutation.cry(1.8)
	local steps = 0
	animate(0.85, function(k)
		local target = viewpoint() or feet
		local gap = (target - from) * FLAT
		local at = from + gap.Unit * math.max(0, gap.Magnitude - 4.5) * k * k
		crawl(at, target, k * 26, 0.4 + 0.8 * k, math.pi * (1 - k))
		if k * 7 > steps then
			steps += 1
			play(Sounds.Haunt.run, 1.2, at)
		end
	end)
	play(Sounds.Dread.boom, 1)
	quiet(0.5)
	blink(0.7)
	remove()
	task.wait(0.5)
	play(Sounds.Haunt.breath, 1, (viewpoint() or feet) - look * 4 + Vector3.new(0, 5, 0))
	return true
end

-- Il passe au plafond, au-dessus de ta tête, et ne s'arrête pas
local function overhead()
	local feet, look = viewpoint()
	if not feet or clear(feet, look, 16) < 15 then
		return false
	end
	local _, remove, rig, glow = spawnMonster()
	if not rig then
		remove()
		return false
	end
	local top = if feet.Y < -5 then -3.4 else 13.4
	local from = Vector3.new(feet.X, top, feet.Z) + look * 13
	local length = 13 + math.min(clear(feet, -look, 14) - 2, 12)
	local steps = 0
	animate(3.4, function(k)
		local go = math.clamp((k - 0.18) / 0.82, 0, 1) -- un temps d'arrêt, tête tournée vers toi
		local at = from - look * length * go
		-- Le sol de la créature est le plafond : on retourne tout
		local face = Creature.crawl(rig, CFrame.lookAt(at, at - look) * CFrame.Angles(0, 0, math.pi), go * 17, math.sin(k * 30) * 0.12, 0.5, if go < 0.45 then math.pi else 0)
		glow.Position = face - Vector3.new(0, 1.2, 0)
		if go * 9 > steps then
			steps += 1
			play(Sounds.Haunt.tap, 0.9, at)
		end
	end)
	remove()
	return true
end

local rehearsing = false -- essai depuis le menu, dans Studio

-- Ta lampe s'éteint. Elle se rallume : il est là, dans le faisceau. Elle s'éteint encore. Plus rien.
local function torchFails()
	local feet, look = viewpoint()
	if not feet or not (Torch.isOn() or rehearsing) or clear(feet, look, 16) < 15 then
		return false
	end
	Music.duck(true)
	play(Sounds.Torch.click, 0.8)
	Torch.fail(1.6)
	task.wait(1.6)
	feet, look = viewpoint()
	local distance = if feet then math.min(clear(feet, look, 16) - 3, 11) else 0
	if distance >= 7 then
		local move, remove = spawnMonster()
		animate(0.55, function()
			move(feet + look * distance, feet, 0, 0, 0.25)
		end)
		Torch.fail(1.1)
		Mutation.cry(1.5)(1.1)
		remove()
		task.wait(1.1)
		play(Sounds.Haunt.breath, 1.1, feet - look * 3 + Vector3.new(0, 5, 0))
	end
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
			Footsteps.play(Vector3.new(here.X, level(here), here.Z) + behindYou * 7, Enum.Material.WoodPlanks, 1.6)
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

-- Deux yeux ambrés au fond du noir. Ils se ferment si tu approches ou si tu les fixes.
local function eyes()
	local feet, look = viewpoint()
	if not feet then
		return false
	end
	local distance = clear(feet, look, 40) - 2
	if distance < 16 then
		return false
	end
	local across = Vector3.new(-look.Z, 0, look.X)
	local at = feet + look * distance + across * random:NextNumber(-3, 3) + Vector3.new(0, 6.6, 0)
	local pair = {}
	for i, side in { -1, 1 } do
		local eye = Instance.new("Part")
		eye.Name = "Stare"
		eye.Shape = Enum.PartType.Ball
		eye.Size = Vector3.one * 0.2
		eye.Position = at + across * side * 0.3
		eye.Color = Color3.fromRGB(255, 150, 40)
		eye.Material = Enum.Material.Neon
		eye.Anchored = true
		eye.CanCollide, eye.CanQuery, eye.CanTouch, eye.CastShadow = false, false, false, false
		eye.Parent = workspace.CurrentCamera
		pair[i] = eye
	end
	local start, stared = os.clock(), 0
	while os.clock() - start < 8 do
		local here, now = viewpoint()
		if here then
			local gap = (at - here) * FLAT
			stared += if now:Dot(gap.Unit) > 0.97 then 0.05 else 0
			if gap.Magnitude < 11 or stared > 1.6 then
				play(Sounds.Haunt.growl, 1, at)
				break
			end
		end
		-- Il cligne
		local shut = (os.clock() - start) % 2.3 < 0.12
		for _, eye in pair do
			eye.Transparency = if shut then 1 else 0
		end
		task.wait(0.05)
	end
	for _, eye in pair do
		eye:Destroy()
	end
	return true
end

-- Des silhouettes dans le brouillard. Tu t'approches : plus personne.
function Haunts.shapes(active)
	task.spawn(function()
		while active() do
			local feet, look = viewpoint()
			local turn = CFrame.Angles(0, random:NextNumber(-0.6, 0.6), 0)
			local way = if feet then turn * look else nil
			local distance = if feet then math.min(clear(feet, way, 26) - 2, 19) else 0
			if distance > 9 then
				local spot = feet + way * distance
				local move, remove = spawnMonster()
				play(Sounds.Dread.whispers, 0.5, spot + Vector3.new(0, 6, 0))
				local start = os.clock()
				while active() and os.clock() - start < 3 do
					local here = viewpoint()
					if here and (here - spot).Magnitude < 8 then
						play(Sounds.Haunt.rush, 0.9, spot)
						break
					end
					move(spot, here or feet, 0, 0, 0.1)
					RunService.Heartbeat:Wait()
				end
				remove()
			end
			task.wait(random:NextNumber(1.2, 2.6))
		end
	end)
end

-- Pendant l'alarme : à chaque retour du rouge, il est plus près
function Haunts.strobe(active)
	task.spawn(function()
		task.wait(1.5)
		local feet, look = viewpoint()
		local distance = if feet then math.min(clear(feet, look, 32) - 3, 26) else 0
		if distance < 12 then
			return
		end
		local move, remove = spawnMonster()
		local spot = feet + look * distance
		while active() do
			local here = viewpoint() or feet
			local gap = (here - spot) * FLAT
			if gap.Magnitude < 8 then
				play(Sounds.Dread.hit, 1)
				move(faceDown(here - gap.Unit * 4.5), here, 0, 0, 1, 1.2)
				task.wait(0.35)
				blink(0.4)
				break
			end
			local start = os.clock()
			while active() and os.clock() - start < 0.8 do
				move(spot, here, 0, 0, 0.4, 0.5)
				RunService.Heartbeat:Wait()
			end
			blink(0.3)
			spot += gap.Unit * math.min(4.5, math.max(0, clear(spot, gap.Unit, 6) - 2))
		end
		remove()
	end)
end

-- Seul dans une pièce : personne à portée de vue
local function alone()
	local me = Players.LocalPlayer.Character
	local here = viewpoint()
	for _, model in workspace:GetChildren() do
		if here and model ~= me and model:IsA("Model") and model:FindFirstChildOfClass("Humanoid") then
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
		if Lighting.Ambient == Color3.fromRGB(150, 165, 200) then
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

-- Les rencontres, au sommet d'une vague : { poids, événement, plus fréquent quand on est seul, première nuit }
local PEAKS = {
	{ 9, statue, true, 1 },
	{ 8, charge, true, 2 },
	{ 8, overhead, true, 1 },
	{ 8, behind, true, 1 },
	{ 7, torchFails, true, 1 },
	{ 5, apparition, true, 1 },
	{ 5, crossing, true, 1 },
	{ 5, eyes, true, 1 },
	{ 5, followed, true, 1 },
}
-- Le décor, pendant le répit
local SMALL = {
	{ 9, rattle },
	{ 8, fallingPicture },
	{ 6, footstepsAround },
	{ 6, flicker },
	{ 5, lightning },
	{ 5, noise("giggle", 0.9, 5, 9) },
	{ 5, noise("knock", 1, 10, 18) },
	{ 5, noise("tap", 1, 10, 20) },
	{ 4, noise("growl", 0.9, 12, 22) },
	{ 4, noise("bone", 1, 4, 9) },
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
	Music.duck(true)
	Vignette.set(0.5, seconds)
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
			Footsteps.play(feet + back * (24 - 17 * k), Enum.Material.WoodPlanks, 1 + k)
		end
		if k > 0.45 and not sparked then
			sparked = true
			task.spawn(flicker)
		elseif k > 0.75 and not breathed and feet then
			breathed = true
			play(Sounds.Dread.whispers, 0.7, feet - look * 5 + Vector3.new(0, 5, 0))
		end
		task.wait(0.05)
	end
	-- Le silence, d'un coup : c'est lui qui prévient
	TweenService:Create(rise, TweenInfo.new(0.12), { Volume = 0 }):Play()
	Debris:AddItem(rise, 0.3)
	if fine then
		task.wait(random:NextNumber(0.5, 1.3))
	end
	return fine and allowed() ~= nil
end

-- `canHaunt()` : nil, "CALM" ou "HUNT". `mapName()` : la map en cours.
function Haunts.start(config, canHaunt, mapName)
	currentMap = mapName -- chaque map a son monstre, et c'est toujours lui qu'on croise
	local function between(range)
		return random:NextNumber(range[1], range[2]) * (1 - config.HauntPerNight * (currentNight - 1))
	end
	task.spawn(function()
		while true do
			local slow = if canHaunt() == "CALM" then config.HauntCalmFactor else 1
			local rest = between(config.DreadRest) * slow
			task.wait(rest / 2)
			if canHaunt() then
				happen(SMALL)
			end
			task.wait(rest / 2)
			if canHaunt() then
				-- Trois façons de l'annoncer, tirées au sort : on ne peut pas apprendre le rythme
				local mood = random:NextNumber()
				if mood < config.DreadAmbush then
					happen(PEAKS) -- rien du tout : il est là
				elseif build(between(config.DreadBuild), canHaunt) and random:NextNumber() > config.DreadFalse then
					happen(PEAKS)
					if random:NextNumber() < config.DreadTwice and canHaunt() then
						Vignette.set(0, 0.6) -- tu crois que c'est fini
						task.wait(random:NextNumber(1.2, 3.5))
						if canHaunt() then
							happen(PEAKS)
						end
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
	eyes = eyes,
	behind = behind,
	statue = statue,
	charge = charge,
	overhead = overhead,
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
