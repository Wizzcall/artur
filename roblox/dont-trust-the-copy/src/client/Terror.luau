-- La peur, chez chaque joueur : on le VOIT. Sept apparitions dans la maison, et quatre
-- gros plans quand il t'attrape ou qu'on te tue, filmés dans un décor noir avec une lumière rasante qui creuse la peau.
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Creature = require(Shared:WaitForChild("Creature"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Sfx = require(Shared:WaitForChild("Sfx"))
local Music = require(script.Parent:WaitForChild("Music"))
local Mutation = require(script.Parent:WaitForChild("Mutation"))
local Torch = require(script.Parent:WaitForChild("Torch"))

local Terror = {}

local busy = false -- pendant un gros plan
function Terror.busy()
	return busy
end

local random = Random.new()
local FLAT = Vector3.new(1, 0, 1)
local COLD, WARM = Color3.fromRGB(138, 170, 255), Color3.fromRGB(255, 226, 196)
local look = function()
	return "stalker"
end
local allowed = function()
	return false
end

-- ===== Où le mettre =====
local function arena()
	local map = workspace:FindFirstChild("Map")
	return map and map:FindFirstChild("Arena")
end

local function eye()
	return workspace.CurrentCamera.CFrame.Position
end

local function viewpoint()
	local camera = workspace.CurrentCamera.CFrame
	local way = camera.LookVector * FLAT
	if way.Magnitude < 0.1 then
		return nil
	end
	return Vector3.new(camera.X, if camera.Y < -5 then -15 else 0, camera.Z), way.Unit
end

local function open(from, to)
	local folder = arena()
	if not folder then
		return false
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { folder }
	return workspace:Raycast(from, to - from, params) == nil
end

-- Assez de place pour son corps : ni mur ni meuble
local function clear(spot)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { arena() }
	for _, part in workspace:GetPartBoundsInBox(CFrame.new(spot + Vector3.new(0, 4.6, 0)), Vector3.new(3.4, 6.4, 3.4), params) do
		if part.CanCollide then
			return false
		end
	end
	return true
end

-- Une place libre et bien visible, devant toi ; `spread` : écart maximal avec ton regard, en radians
local function ahead(low, high, spread)
	local feet, way = viewpoint()
	if not feet or not arena() then
		return nil
	end
	for _ = 1, 18 do
		local spot = feet + CFrame.Angles(0, random:NextNumber(-spread, spread), 0) * way * random:NextNumber(low, high)
		if open(eye(), spot + Vector3.new(0, 5.6, 0)) and clear(spot) and not open(spot + Vector3.new(0, 3, 0), spot - Vector3.new(0, 2, 0)) then
			return spot
		end
	end
	return nil
end

-- La lumière générale, le temps d'un plan. On ne la rend que si le serveur ne l'a pas changée entre-temps.
local base, tinted
local function relight(color)
	local current = Lighting.Ambient
	if color then
		if base == nil or current ~= tinted then
			base = current
		end
		Lighting.Ambient = color
		tinted = Lighting.Ambient
	elseif base then
		if current == tinted then
			Lighting.Ambient = base
		end
		base = nil
	end
end

-- ===== Son corps et sa lumière =====
local function lamp(class, color, brightness, range, parent)
	local holder = Instance.new("Part")
	holder.Name = "TerrorLight"
	holder.Size, holder.Transparency = Vector3.one * 0.1, 1
	holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch, holder.CastShadow = true, false, false, false, false
	local light = Instance.new(class)
	light.Color, light.Brightness, light.Range = color, brightness, range
	if class == "SpotLight" then
		light.Face, light.Angle, light.Shadows = Enum.NormalId.Front, 70, true
	end
	light.Parent = holder
	holder.Parent = parent
	return holder, light
end

local function summon()
	local rig = Creature.build(look())
	rig.model.Name = "Terror"
	Creature.scale(rig, 0.92)
	local body = { rig = rig, tilt = 0, twitchAt = 0 }
	body.glow = lamp("PointLight", WARM, 1.3, 11, rig.model) -- le visage, par en dessous
	body.rim = lamp("SpotLight", COLD, 7, 18, rig.model) -- le contour : sa silhouette se détache du noir
	rig.model.Parent = workspace.CurrentCamera
	-- Où il est, où il regarde ; `how` : pose du corps. Renvoie son visage.
	function body.stand(spot, to, how)
		local now = os.clock()
		if now > body.twitchAt then -- sa tête bouge par à-coups, jamais en douceur
			body.twitchAt = now + random:NextNumber(0.07, 0.45)
			body.tilt = random:NextNumber(-0.65, 0.65)
		end
		local way = (to - spot) * FLAT
		way = if way.Magnitude > 0.1 then way.Unit else Vector3.zAxis
		local ground = CFrame.lookAt(spot, spot + way)
		local face
		if how.crawl then
			face = Creature.crawl(rig, if how.ceiling then ground * CFrame.Angles(0, 0, math.pi) else ground, how.crawl, body.tilt * 0.4, how.jaw or 0.4, how.twist or 0)
		else
			face = Creature.pose(rig, ground, 0, 0, how.reach or 0, if how.still then how.tilt or 0.3 else body.tilt, how.jaw or 0.2)
		end
		local up = if how.ceiling then -1 else 1
		body.glow.Position = face + way * 1.7 - Vector3.new(0, 1.3 * up, 0)
		body.rim.CFrame = CFrame.lookAt(spot - way * 5 + Vector3.new(0, 10 * up, 0), face)
		return face
	end
	function body.gone()
		rig.model:Destroy()
	end
	return body
end

-- Répète `step(temps écoulé)` à chaque image ; s'arrête si `step` renvoie vrai, ou si la partie l'exige
local function during(seconds, step)
	local start = os.clock()
	while os.clock() - start < seconds do
		if not allowed() then
			return false
		end
		if step(os.clock() - start) then
			return true
		end
		RunService.RenderStepped:Wait()
	end
	return true
end

local function at(list, volume, position, speed)
	local holder = Instance.new("Attachment")
	holder.WorldPosition = position
	holder.Parent = workspace.Terrain
	Debris:AddItem(holder, 10)
	return Sfx.play(list, volume, holder, speed, 9)
end

-- Le noir complet autour de toi, un instant : il en profite toujours
local function dark(seconds)
	local folder, off = arena(), {}
	for _, object in if folder then folder:GetChildren() else {} do
		for _, light in if object.Name == "Lamp" or object.Name == "Moon" or object.Name == "Practical" then object:GetChildren() else {} do
			if light:IsA("Light") and light.Enabled then
				light.Enabled = false
				table.insert(off, light)
			end
		end
	end
	if Torch.isOn() then
		Torch.fail(seconds)
	end
	task.delay(seconds, function()
		for _, light in off do
			-- Une lampe morte que son passage avait rallumée ne doit pas le rester
			light.Enabled = light.Parent ~= nil and not light.Parent:GetAttribute("Dead")
		end
	end)
end

local function jolt(strength)
	local camera = workspace.CurrentCamera
	camera.FieldOfView = 70 - 16 * strength
	TweenService:Create(camera, TweenInfo.new(0.8, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { FieldOfView = 70 }):Play()
end

-- Lance le cri et attend qu'il sorte vraiment : son attaque et l'image tombent ensemble
local function scream(power, hold)
	Mutation.cry(power)
	local limit = os.clock() + 0.6
	while not Mutation.heard() and os.clock() < limit do
		if hold then
			hold()
		end
		RunService.RenderStepped:Wait()
	end
end

-- Il fond sur toi à quatre pattes et disparaît contre ton visage
local function charge(body, from)
	scream(0.9, function()
		body.stand(from, eye(), { crawl = 0, jaw = 0.1 })
	end)
	return during(0.75, function(t)
		local goal = (viewpoint() or from)
		local k = math.min(1, t / 0.7) ^ 1.6
		local gap = (goal - from) * FLAT
		local reach = math.max(0, gap.Magnitude - 3.4)
		body.stand(from + (if gap.Magnitude > 0.1 then gap.Unit else Vector3.zAxis) * reach * k, goal, { crawl = t * 26, jaw = 0.25 + Mutation.mouth() })
	end)
end

-- ===== Les six apparitions =====
-- Chacune renvoie faux si l'endroit ne s'y prête pas : on en tente alors une autre.

-- 1. Il est là, au bout de la pièce. Il te regarde. Puis il n'y est plus… ou il court.
local function stare()
	local spot = ahead(15, 30, 0.45)
	if not spot then
		return false
	end
	dark(0.3)
	task.wait(0.3)
	local body = summon()
	at(Sounds.Monster.bone, 1.6, spot + Vector3.new(0, 5, 0))
	local attack = random:NextNumber() < 0.5
	during(random:NextNumber(2.2, 3.6), function(t)
		body.stand(spot, eye(), { jaw = math.min(0.9, t * 0.3), reach = math.min(0.35, t * 0.12) })
		return ((eye() - spot) * FLAT).Magnitude < 10
	end)
	if attack and allowed() then
		charge(body, spot)
		jolt(1)
	end
	dark(0.8)
	body.gone()
	if not attack then
		task.wait(0.9)
		local feet, way = viewpoint()
		if feet then
			at(Sounds.Haunt.breath, 2, feet - way * 3 + Vector3.new(0, 5, 0), 0.75)
		end
	end
	return true
end

-- 2. On respire dans ton dos. Ne te retourne pas.
local function behind()
	local feet, way = viewpoint()
	local spot = feet and feet - way * 6
	if not spot or not clear(spot) or not open(eye(), spot + Vector3.new(0, 5.6, 0)) then
		return false
	end
	at(Sounds.Haunt.breath, 2.4, spot + Vector3.new(0, 5, 0), 0.7)
	local seen = false
	during(7, function(t)
		if t > 3.2 and t < 3.25 then
			at(Sounds.Monster.bone, 1.6, spot + Vector3.new(0, 5, 0))
		end
		local gap = (spot - eye()) * FLAT
		seen = gap.Magnitude < 13 and gap.Magnitude > 3 and workspace.CurrentCamera.CFrame.LookVector:Dot(gap.Unit) > 0.6
		return seen or gap.Magnitude >= 13
	end)
	if not seen then
		return true -- il était là. Tu ne l'as pas su.
	end
	scream(0.95)
	local body = summon()
	jolt(1.1)
	during(0.75, function(t)
		local gap = (eye() - spot) * FLAT
		body.stand(spot + gap.Unit * math.max(0, gap.Magnitude - 3.6) * math.min(1, t / 0.4), eye(), { reach = 1, jaw = 0.25 + Mutation.mouth() })
	end)
	dark(0.7)
	body.gone()
	return true
end

-- 3. Quelque chose traverse l'encadrement d'une porte, au fond
local function crossing()
	local middle = ahead(13, 30, 0.4)
	local feet = viewpoint()
	if not middle or not feet then
		return false
	end
	local side = CFrame.Angles(0, math.pi / 2, 0) * ((middle - feet) * FLAT).Unit * (if random:NextNumber() < 0.5 then 1 else -1)
	local up = Vector3.new(0, 3.4, 0)
	for width = 6, 13 do
		local from, to = middle - side * width, middle + side * width
		if not open(from + up, to + up) then
			return false
		end
		if not open(eye(), from + up) and not open(eye(), to + up) then
			local body = summon()
			at(Sounds.Haunt.run, 3, middle, 0.8)
			during(0.7, function(t)
				body.stand(from:Lerp(to, t / 0.7), to + side * 5, { crawl = t * 24, jaw = 0.5 })
			end)
			body.gone()
			at(Sounds.Monster.voice, 2, to)
			return true
		end
	end
	return false
end

-- 4. Une goutte. Il est au plafond, et il passe au-dessus de toi.
local function ceiling()
	local spot = ahead(9, 17, 0.35)
	local folder = arena()
	if not spot or not folder then
		return false
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { folder }
	local roof = workspace:Raycast(spot + Vector3.new(0, 5, 0), Vector3.new(0, 14, 0), params)
	if not roof or roof.Position.Y - spot.Y < 9 then
		return false
	end
	at(Sounds.Haunt.drip, 2, spot)
	task.wait(0.8)
	local body = summon()
	at(Sounds.Haunt.tap, 2, roof.Position, 0.6)
	local feet = viewpoint() or spot
	local over = (feet - spot) * FLAT
	local from = Vector3.new(spot.X, roof.Position.Y - 0.2, spot.Z)
	local to = from + over + over.Unit * 6
	during(2.6, function(t)
		body.stand(from:Lerp(to, (t / 2.6) ^ 1.4), to + over.Unit * 9, { crawl = t * 11, ceiling = true, jaw = 0.6, twist = math.sin(t * 2) * 0.8 })
	end)
	body.gone()
	at(Sounds.Haunt.growl, 2.4, to, 0.8)
	return true
end

-- 5. Trois éclairs. À chacun, il est plus près.
local FLASH = Color3.fromRGB(96, 112, 156)
local function storm()
	local far = ahead(20, 32, 0.3)
	local feet = viewpoint()
	if not far or not feet then
		return false
	end
	dark(2.9)
	Music.duck(true)
	local body = summon()
	body.rig.model.Parent = nil
	for i, share in { 1, 0.55, 0 } do
		task.wait(if i == 1 then 0.6 else 0.7)
		if not allowed() then
			break
		end
		local here = viewpoint() or feet
		local gap = (far - here) * FLAT
		if gap.Magnitude < 6 then
			break
		end
		local spot = here + gap.Unit * math.max(4.2, gap.Magnitude * share)
		if i == 3 then
			scream(0.95)
		end
		relight(FLASH)
		body.rig.model.Parent = workspace.CurrentCamera
		if i == 3 then
			jolt(1.1)
		else
			Sfx.play(Sounds.Haunt.thunder, 0.8, nil, 1.1)
		end
		during(if i == 3 then 0.7 else 0.17, function()
			body.stand(spot, eye(), { still = i < 3, tilt = i * 0.25, reach = i / 3, jaw = if i == 3 then 0.25 + Mutation.mouth() else i / 4 })
		end)
		body.rig.model.Parent = nil
		if not Terror.busy() then -- sinon le gros plan tient la lumière, et la rendra
			relight(nil)
		end
	end
	body.gone()
	Music.duck(false)
	return true
end

-- 6. Il ne bouge que si tu ne le regardes pas
local function statue()
	local spot = ahead(18, 30, 0.4)
	if not spot then
		return false
	end
	local body = summon()
	local pose = { still = true, tilt = 0.3, reach = 0.1, jaw = 0.2 }
	local last, moved = os.clock(), false
	local close = false
	during(11, function()
		local now = os.clock()
		local dt = now - last
		last = now
		local gap = (eye() - spot) * FLAT
		local watched = workspace.CurrentCamera.CFrame.LookVector:Dot(-gap.Unit) > 0.45 and open(eye(), spot + Vector3.new(0, 5.6, 0))
		if not watched then
			spot += gap.Unit * math.min(dt * 11, math.max(0, gap.Magnitude - 4))
			moved = true
		elseif moved then -- nouvelle pose à chaque regard : on n'est jamais sûr
			moved = false
			pose = { still = true, tilt = random:NextNumber(-0.7, 0.7), reach = random:NextNumber(0.2, 1), jaw = random:NextNumber(0.2, 1) }
			at(Sounds.Monster.bone, 1.6, spot + Vector3.new(0, 5, 0))
		end
		body.stand(spot, eye(), pose)
		close = watched and gap.Magnitude < 9
		return close
	end)
	if close and allowed() then
		task.wait(0.35)
		charge(body, spot)
		jolt(1)
	end
	dark(0.7)
	body.gone()
	return true
end

-- 7. Deux yeux au fond du noir. Ta lampe se pose dessus : il n'y a plus rien.
local function eyes()
	local spot = ahead(16, 32, 0.6)
	if not spot then
		return false
	end
	local body = summon()
	body.glow:Destroy()
	body.rim:Destroy()
	for _, object in body.rig.model:GetDescendants() do
		if object:IsA("BasePart") and object.Name ~= "Eye" then
			object.Transparency = 1
		end
	end
	local lit = 0
	at(Sounds.Haunt.breath, 1.8, spot + Vector3.new(0, 5, 0), 0.7)
	during(8, function(t)
		local gap = spot + Vector3.new(0, 6, 0) - eye()
		body.stand(spot, eye(), { still = true, tilt = math.sin(t * 0.8) * 0.35, jaw = 0.2 })
		lit = if workspace.CurrentCamera.CFrame.LookVector:Dot(gap.Unit) > 0.965 then lit + 1 else 0
		return lit > 40 or gap.Magnitude < 9
	end)
	body.gone()
	local feet, way = viewpoint()
	if feet and allowed() then -- il n'est pas parti : il a changé de place
		task.wait(1.1)
		at(Sounds.Haunt.run, 2.4, feet - way * 8, 0.8)
		at(Sounds.Haunt.growl, 1.8, feet - way * 6 + Vector3.new(0, 5, 0), 0.8)
	end
	return true
end

-- Un sac : aucune ne revient avant que les autres soient passées
local ACTS = { stare, behind, crossing, ceiling, storm, statue, eyes }
local bag = {}
function Terror.haunt()
	-- Deuxième tour avec un sac neuf : la seule apparition restante peut être impossible ici
	for _ = 1, 2 do
		for i = #bag, 1, -1 do
			local ok, done = pcall(bag[i])
			if not ok then
				warn("Apparition interrompue : " .. tostring(done))
				Terror.clean()
			end
			if done then
				table.remove(bag, i)
				return true
			end
		end
		if not allowed() then
			return false
		end
		bag = table.clone(ACTS)
		random:Shuffle(bag)
	end
	return false
end

function Terror.clean()
	for _, object in workspace.CurrentCamera:GetChildren() do
		if object.Name == "Terror" then
			object:Destroy()
		end
	end
end

-- ===== Attrapé : le gros plan =====
-- Loin au-dessus de la maison, dans le noir. Une lumière rasante d'un côté, un contour froid de l'autre :
-- c'est cet angle qui fait ressortir le grain de la peau.
local SET = Vector3.new(0, 1600, 0)
local function backdrop()
	local box = Instance.new("Model")
	for _, side in { Vector3.xAxis, -Vector3.xAxis, Vector3.yAxis, -Vector3.yAxis, Vector3.zAxis, -Vector3.zAxis } do
		local wall = Instance.new("Part")
		wall.Anchored, wall.CanCollide, wall.CanQuery, wall.CanTouch = true, false, false, false
		wall.Color, wall.Material = Color3.new(0, 0, 0), Enum.Material.SmoothPlastic
		wall.Size = Vector3.new(80, 80, 80) - Vector3.new(math.abs(side.X), math.abs(side.Y), math.abs(side.Z)) * 79
		wall.Position = SET + side * 40
		wall.Parent = box
	end
	return box
end

-- Chaque plan : { instant du cri, durée après le cri, image(t, k, rig) }
-- t : temps écoulé ; k : 0 avant le cri, puis 0 à 1 en un éclair ; m : volume du cri. Renvoie visage et caméra.
local HOME = CFrame.new(SET)
local function front(face, distance, rise)
	return CFrame.lookAt(face + Vector3.new(0, rise, -distance), face - Vector3.new(0, 0.35, 0))
end
local PLANS = {
	-- Sa peau, de tout près, en silence. Puis il ouvre la bouche.
	{ 1.5, 1.5, function(t, k, rig, m)
		local face = Creature.pose(rig, HOME, 0, 0, 0.6 * k, 0.12 + 0.05 * k, 0.12 + 0.95 * m)
		local slide = math.min(1, t / 1.5)
		local close = CFrame.lookAt(face + Vector3.new(-1.1 + slide * 0.8, 0.45 - slide * 0.35, -2.5), face + Vector3.new(-0.35 + slide * 0.3, 0.2 - slide * 0.15, -0.5))
		return face, close:Lerp(front(face, 3.05, -0.4), k)
	end },
	-- Il arrive du noir à quatre pattes
	{ 0.45, 1.45, function(t, k, rig, m)
		local far = 17 * (1 - math.clamp((t - 0.45) / 0.5, 0, 1) ^ 0.7)
		local face = Creature.crawl(rig, HOME * CFrame.new(0, 0, far), t * 22, 0.12 * math.sin(t * 31), 0.35 + 0.75 * m, 0)
		local eyes = SET + Vector3.new(0, 3.7, -5.6)
		return face, CFrame.lookAt(eyes, Vector3.new(face.X, face.Y - 0.2, face.Z))
	end },
	-- La tête en bas : il descend devant tes yeux
	{ 0.9, 1.5, function(t, k, rig, m)
		local face = Creature.pose(rig, HOME, 0, 0, 0.8 * k, 0.05 * math.sin(t * 38) * k, 0.15 + 0.95 * m)
		local drop = 3.2 * (1 - math.min(1, t / 0.85)) ^ 2
		return face, front(face, 4.6 - 1.55 * k, -0.4) * CFrame.new(0, -drop, 0) * CFrame.Angles(0, 0, math.pi)
	end },
	-- Il te fixe. Sa tête se penche, lentement. Trop.
	{ 1.25, 1.5, function(t, k, rig, m)
		local bend = 1.15 * math.min(1, t / 1.2) ^ 2 * (1 - k)
		local face = Creature.pose(rig, HOME, 0, 0, k, bend, 0.1 + 1 * m)
		return face, front(face, 5.4 - 2.35 * k, -0.35)
	end },
}
local order = {}

-- `done` : appelé quand le joueur retrouve sa vue ; skin = { look, cry } : le monstre du coupable
function Terror.grab(gui, done, skin)
	if busy then
		if done then
			done()
		end
		return
	end
	busy = true
	Terror.clean()
	Music.duck(true)
	local camera = workspace.CurrentCamera
	local black = Instance.new("Frame")
	black.Size, black.BackgroundColor3, black.BorderSizePixel, black.ZIndex = UDim2.fromScale(1, 1), Color3.new(), 0, 60
	black.Parent = gui
	local set = backdrop()
	local rig = Creature.build(skin and skin.look or look())
	rig.model.Parent = set
	local key = lamp("SpotLight", WARM, 6, 16, set)
	local rim = lamp("SpotLight", COLD, 11, 16, set)
	local fill, fillLight = lamp("PointLight", COLD, 0.25, 14, set)
	set.Parent = camera
	if #order == 0 then
		order = { 1, 2, 3, 4 }
		random:Shuffle(order)
	end
	local plan = PLANS[table.remove(order) :: number]
	local start, cryAt, shoutOff = os.clock(), nil, nil
	relight(Color3.fromRGB(9, 10, 14))
	Sfx.play(Sounds.Haunt.breath, 2.2, nil, 0.7)

	local connection
	local function finish()
		connection:Disconnect()
		if shoutOff then
			shoutOff(0.3)
		end
		relight(nil)
		set:Destroy()
		camera.CameraType, camera.FieldOfView = Enum.CameraType.Custom, 70
		local humanoid = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			camera.CameraSubject = humanoid
		end
		Music.duck(false)
		busy = false
		-- Le réveil : du noir, puis la maison
		black.BackgroundTransparency = 0
		TweenService:Create(black, TweenInfo.new(1.4), { BackgroundTransparency = 1 }):Play()
		Debris:AddItem(black, 1.6)
		if done then
			done()
		end
	end
	connection = RunService.RenderStepped:Connect(function()
		local ok, message = pcall(function()
			local now = os.clock()
			local t = now - start
			if t > 5 or (cryAt and now - cryAt > plan[2]) then
				finish()
				return
			end
			if t >= plan[1] and not shoutOff then
				shoutOff = Mutation.cry(1, skin and skin.cry)
			end
			if shoutOff and not cryAt then
				if Mutation.heard() then
					cryAt = now
				else -- l'image attend le son : on retient le temps
					start = now - plan[1]
					t = plan[1]
				end
			end
			local since = if cryAt then now - cryAt else 0
			local k = if cryAt then math.clamp(since / 0.11, 0, 1) else 0
			local face, view = plan[3](t, k, rig, if cryAt then Mutation.mouth() else 0)
			local quake = 0.07 * k * math.max(0, 1 - since / plan[2])
			camera.CameraType, camera.FieldOfView = Enum.CameraType.Scriptable, 46
			view *= CFrame.new(0, 0, -0.35 * since / plan[2]) -- il continue d'avancer pendant tout le cri
			camera.CFrame = view * CFrame.new(random:NextNumber(-quake, quake), random:NextNumber(-quake, quake), 0) * CFrame.Angles(0, 0, random:NextNumber(-quake, quake) * 0.6)
			key.CFrame = CFrame.lookAt(face + Vector3.new(-3.6, -1.1, -2.6), face)
			rim.CFrame = CFrame.lookAt(face + Vector3.new(3.2, 3.2, 1.1), face)
			fill.Position = view.Position
			fillLight.Brightness = 0.25 + 0.45 * k
			black.BackgroundTransparency = math.clamp((t - 0.25) / 0.2, 0, 1)
		end)
		if not ok then
			warn("Gros plan interrompu : " .. tostring(message))
			finish()
		end
	end)
end

-- current() : le monstre de la map ; ready() : vrai quand une apparition est permise
function Terror.start(current, ready)
	look, allowed = current, ready
end

return Terror
