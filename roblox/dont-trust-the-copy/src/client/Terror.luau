-- La peur, chez chaque joueur : on le VOIT. Neuf apparitions dans la maison pendant la chasse,
-- et un seul screamer, le même partout : ses yeux et sa bouche, dans le noir, contre la caméra.
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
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
	Creature.scale(rig, 1)
	local body = { rig = rig, tilt = 0, twitchAt = 0 }
	body.glow = lamp("PointLight", WARM, 1.3, 11, rig.model) -- le visage, par en dessous
	body.rim = lamp("SpotLight", COLD, 7, 18, rig.model) -- le contour : sa silhouette se détache du noir
	rig.model.Parent = workspace.CurrentCamera
	-- Où il est, où il regarde ; `how` : pose du corps. Renvoie son visage.
	-- Il bouge par saccades : figé, puis d'un coup ailleurs, comme une vidéo à laquelle il manque des images
	local frozenUntil, last = 0, nil
	function body.stand(spot, to, how)
		local now = os.clock()
		if now < frozenUntil and last then
			return last
		end
		frozenUntil = now + random:NextNumber(0.05, if random:NextNumber() < 0.15 then 0.32 else 0.13)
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
		last = face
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

-- Tout finit de la même façon : le noir, sa respiration, puis ses yeux et sa bouche contre ton visage
local FRONT, TILT, UPSIDE, SIDE = 1, 2, 3, 4
local function strike(body, plan)
	if body then
		body.gone()
	end
	if not allowed() then
		return
	end
	-- Plus d'une fois sur deux, rien ne l'annonce : ni noir, ni souffle
	Terror.grab(nil, nil, nil, { before = if random:NextNumber() < 0.6 then 0 else 0.8, plan = plan })
	while busy do
		task.wait()
	end
end

-- Il fond sur toi à quatre pattes. Juste avant qu'il te touche, tout s'éteint.
local function charge(body, from)
	at(Sounds.Haunt.run, 3, from, 0.7)
	jolt(0.7)
	during(0.55, function(t)
		local goal = viewpoint() or from
		local gap = (goal - from) * FLAT
		local way = if gap.Magnitude > 0.1 then gap.Unit else Vector3.zAxis
		body.stand(from + way * math.max(0, gap.Magnitude - 3.5) * (t / 0.55) ^ 1.5, goal, { crawl = t * 26, jaw = 0.4 })
	end)
	strike(body, if random:NextNumber() < 0.5 then FRONT else TILT)
end

-- ===== Les apparitions =====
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
	local attack = random:NextNumber() < 0.6
	during(random:NextNumber(2.2, 3.6), function(t)
		body.stand(spot, eye(), { jaw = math.min(0.9, t * 0.3), reach = math.min(0.35, t * 0.12) })
		return ((eye() - spot) * FLAT).Magnitude < 10
	end)
	if attack and allowed() then
		charge(body, spot)
	else
		attack = false
		dark(0.8)
		body.gone()
	end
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
	-- Tu t'es retourné. Tu le vois un instant, debout contre toi. Puis le noir.
	local body = summon()
	during(0.3, function()
		body.stand(spot, eye(), { reach = 0.6, jaw = 0.3 })
	end)
	strike(body, FRONT)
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
	if random:NextNumber() < 0.6 then -- il se laisse tomber : son visage arrive à l'envers
		at(Sounds.Haunt.tap, 2.4, to, 0.5)
		strike(body, UPSIDE)
	else
		body.gone()
		at(Sounds.Haunt.growl, 2.4, to, 0.8)
	end
	return true
end

-- 5. Deux éclairs : au deuxième, il est plus près. Il n'y en aura pas de troisième.
local FLASH = Color3.fromRGB(96, 112, 156)
local function storm()
	local far = ahead(20, 32, 0.3)
	local feet = viewpoint()
	if not far or not feet then
		return false
	end
	dark(3)
	Music.duck(true)
	local body = summon()
	body.rig.model.Parent = nil
	for i, share in { 1, 0.45 } do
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
		relight(FLASH)
		body.rig.model.Parent = workspace.CurrentCamera
		Sfx.play(Sounds.Haunt.thunder, 0.8, nil, 1.1)
		during(0.2, function()
			body.stand(spot, eye(), { still = true, tilt = i * 0.25, reach = i / 3, jaw = i / 4 })
		end)
		body.rig.model.Parent = nil
		if not Terror.busy() then -- sinon le gros plan tient la lumière, et la rendra
			relight(nil)
		end
	end
	task.wait(0.5)
	strike(body, SIDE)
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
		charge(body, spot)
	else
		dark(0.7)
		body.gone()
	end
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

-- 8. Ta lampe meurt. On respire, tout près.
local function facing()
	if not Torch.isOn() then
		return false
	end
	dark(3)
	Sfx.play(Sounds.Haunt.spark, 0.9)
	task.wait(1.2)
	strike(nil, if random:NextNumber() < 0.5 then SIDE else TILT)
	return true
end

-- 9. Une moitié de visage dépasse d'un mur. Il t'observe. Regarde-le trop longtemps, et il se retire.
local function peek()
	local middle = ahead(8, 24, 0.5)
	local feet = viewpoint()
	if not middle or not feet then
		return false
	end
	local side = CFrame.Angles(0, math.pi / 2, 0) * ((middle - feet) * FLAT).Unit * (if random:NextNumber() < 0.5 then 1 else -1)
	local up = Vector3.new(0, 5.4, 0)
	local edge = nil
	for step = 1, 18 do
		if not open(eye(), middle + side * step * 0.5 + up) then
			edge = middle + side * step * 0.5
			break
		end
	end
	if not edge or not clear(edge + side * 1.9) then
		return false
	end
	local body = summon()
	local seen, out = 0, 0
	at(Sounds.Haunt.tap, 1.8, edge + up, 0.6)
	during(9, function(t)
		out = math.min(1, t / 1.8)
		local gap = edge + up - eye()
		if workspace.CurrentCamera.CFrame.LookVector:Dot(gap.Unit) > 0.93 then
			seen += 1
		end
		body.stand(edge + side * (1.9 - 1.7 * out), eye(), { still = true, tilt = 0.5 * out, jaw = 0.15 })
		return seen > 100 or gap.Magnitude < 8
	end)
	during(0.16, function(t)
		body.stand(edge + side * (0.2 + 2.2 * t / 0.16), eye(), { still = true, tilt = 0.5, jaw = 0.3 })
	end)
	body.gone()
	at(Sounds.Haunt.run, 2.6, edge + side * 3, 0.75)
	return true
end

-- 10. Rien. Tu marches, tout va bien. Et il est là.
local function ambush()
	task.wait(random:NextNumber(0.5, 4))
	if not allowed() then
		return false
	end
	Terror.grab(nil, nil, nil, { before = 0 })
	while busy do
		task.wait()
	end
	return true
end

-- Un sac : aucune ne revient avant que les autres soient passées
-- Dans ton dos et au plafond : trois fois plus souvent que le reste
local ACTS = { behind, behind, behind, ceiling, ceiling, ceiling, stare, crossing, storm, statue, eyes, facing, peek, ambush, ambush }
local bag = {}
function Terror.haunt()
	if not allowed() then
		return false
	end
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

-- ===== LE SCREAMER =====
-- Le même partout. Noir complet, il respire ; puis deux yeux et une bouche, collés à la caméra, pendant
-- 2,5 secondes, et le cri dure exactement ce que dure l'image. Le décor est loin au-dessus de la maison.
local FACE = 2.5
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
-- Distance au visage (début, fin), hauteur visée, inclinaison de la caméra
local PLANS = {
	{ 2, 1.65, -0.35, 0 }, -- de face
	{ 1.85, 1.5, -0.5, 0.28 }, -- la tête penchée
	{ 1.9, 1.6, -0.4, math.pi }, -- à l'envers, tombé du plafond
	{ 1.6, 1.35, -0.4, 1.3 }, -- couché sur le côté : il remplit toute la largeur
}
local order = {}

-- ===== Il t'arrache la tête =====
-- Tu es la tête : il te tient à bout de bras, et ton corps tombe en dessous. RIP : durée, après le cri.
local RIP = 2.3
local FLESH, BONE = Color3.fromRGB(62, 5, 8), Color3.fromRGB(205, 194, 168)
local function morsel(parent, shape, size, color)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.Color, p.Material = shape, size, color, Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = parent
	return p
end

-- Un mort tombe en morceaux : on remet chaque membre à sa place, par ses points d'attache
local function assemble(model, root)
	local placed, waiting = { [root] = true }, {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part ~= root then
			table.insert(waiting, part)
		end
	end
	local moved = true
	while moved do
		moved = false
		for i = #waiting, 1, -1 do
			local part = waiting[i]
			for _, joint in part:GetChildren() do
				if joint:IsA("Attachment") and string.find(joint.Name, "RigAttachment") then
					for other in placed do
						local match = other:FindFirstChild(joint.Name)
						if match and waiting[i] == part then
							part.CFrame = other.CFrame * match.CFrame * joint.CFrame:Inverse()
							table.remove(waiting, i)
							placed[part] = true
							moved = true
							break
						end
					end
				end
				if placed[part] then
					break
				end
			end
		end
	end
end

-- Ton corps, sans la tête. Renvoie le modèle, la hauteur du cou et celle des pieds, depuis son centre.
local function corpse()
	local model, neck, feet = nil, 1.1, -3
	local character = Players.LocalPlayer.Character
	if character and character:FindFirstChild("HumanoidRootPart") then
		character.Archivable = true
		model = character:Clone()
	end
	if model then
		for _, object in model:GetDescendants() do
			if object:IsA("BasePart") then
				object.Anchored, object.CanCollide, object.CanQuery, object.CanTouch = true, false, false, false
				object.LocalTransparencyModifier = 0
				object.Transparency = if object.Name == "HumanoidRootPart" then 1 else 0
			elseif object:IsA("Humanoid") then -- gardé : sans lui, ses vêtements disparaissent
				object.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
				object.EvaluateStateMachine = false
			end
		end
		for _, object in model:GetDescendants() do -- reliés, déplacer un membre les déplacerait tous
			if object:IsA("JointInstance") or object:IsA("Constraint") or object:IsA("WeldConstraint") then
				object:Destroy()
			end
		end
		for _, object in model:GetChildren() do
			if object.Name == "Head" or object:IsA("Accessory") or object:IsA("LuaSourceContainer") then
				object:Destroy()
			end
		end
		local root = model:FindFirstChild("HumanoidRootPart")
		assemble(model, root)
		local chest, foot = model:FindFirstChild("UpperTorso"), model:FindFirstChild("LeftFoot")
		local top = chest and chest:FindFirstChild("NeckRigAttachment")
		if top and foot then
			neck = (root.CFrame:Inverse() * (chest.CFrame * top.CFrame)).Position.Y
			feet = (root.CFrame:Inverse() * foot.CFrame).Position.Y - foot.Size.Y / 2
		end
	else -- pas de personnage à copier : un corps simple
		model = Instance.new("Model")
		local root = morsel(model, Enum.PartType.Block, Vector3.new(2, 2, 1), Color3.fromRGB(47, 122, 69))
		root.Name, root.CFrame = "HumanoidRootPart", CFrame.new()
		model.PrimaryPart = root
		for _, side in { -0.5, 0.5 } do
			morsel(model, Enum.PartType.Block, Vector3.new(0.95, 2, 1), Color3.fromRGB(35, 40, 58)).CFrame = CFrame.new(side, -2, 0)
		end
	end
	model.Name = "Headless"
	model.PrimaryPart = model:FindFirstChild("HumanoidRootPart")
	-- Le cou : sombre, un bout d'os
	local at_ = model:FindFirstChild("HumanoidRootPart").CFrame * CFrame.new(0, neck, 0) * CFrame.Angles(0, 0, math.pi / 2)
	if Config.Blood then
		morsel(model, Enum.PartType.Cylinder, Vector3.new(0.3, 0.8, 0.8), FLESH).CFrame = at_
	end
	morsel(model, Enum.PartType.Cylinder, Vector3.new(0.5, 0.22, 0.22), BONE).CFrame = at_
	return model, neck, feet
end

-- Prépare la scène ; renvoie l'image à l'instant t. `spot` : son visage au moment où ça lâche.
local function beheading(parent, rig, spot, camera, torn)
	local floor = morsel(parent, Enum.PartType.Block, Vector3.new(78, 1, 78), Color3.fromRGB(42, 38, 36))
	floor.Material, floor.Position = Enum.Material.Slate, SET - Vector3.new(0, 0.5, 0)
	local body, neck, feet = torn[1], torn[2], torn[3]
	body.Parent = parent
	local eyes = spot + Vector3.new(0, 0, -2.3)
	local hang = eyes.Y - 0.6 - neck -- son centre quand il pend encore à ta tête
	local ground = SET.Y - feet
	local drops = {}
	if Config.Blood then
		for i = 1, 44 do
			local turn, reach = i * 2.399, 0.4 + (i * 13 % 10) / 8
			local drop = morsel(parent, Enum.PartType.Ball, Vector3.one * (0.06 + (i * 7 % 5) * 0.018), FLESH)
			drop.Transparency = 1
			drops[i] = { drop, Vector3.new(math.cos(turn) * reach, 2.6 + (i * 17 % 10) * 0.28, math.sin(turn) * reach), math.max(0, i - 26) * 0.03 }
		end
	end
	local above, aboveLight = lamp("PointLight", WARM, 2.2, 17, parent)
	above.Position = eyes + Vector3.new(1.8, 3.4, -2.2)
	aboveLight.Shadows = true
	-- Ça craque, ça lâche, ça tombe
	Sfx.play(Sounds.Monster.bone, 5, nil, 0.5)
	Sfx.play(Sounds.Monster.bone, 4, nil, 0.8)
	Sfx.play(Sounds.Haunt.tap, 3, nil, 0.45)
	local fallen, breathed = false, false
	return function(t)
		local up = 1 - (1 - math.clamp(t / 0.2, 0, 1)) ^ 3
		local down = math.clamp((t - RIP + 0.42) / 0.42, 0, 1) ^ 2 -- il te lâche
		local fall = math.clamp((t - 0.12) / 0.38, 0, 1) ^ 2
		local over = math.clamp((t - 0.55) / 0.5, 0, 1) ^ 2
		if fall == 1 and not fallen then
			fallen = true
			Sfx.play(Sounds.Haunt.tap, 3.4, nil, 0.4)
		end
		if t > 0.9 and not breathed then
			breathed = true
			Sfx.play(Sounds.Haunt.breath, 2.6, nil, 0.55)
		end
		Creature.pose(rig, HOME * CFrame.Angles(0.2, 0.05 * math.sin(t * 3), 0), 0, 0, 0.9, 0.14 * math.sin(t * 4), 0.9 - 0.5 * math.clamp(t / 1.4, 0, 1))
		-- Debout, puis à la renverse, vers toi
		local stand = Vector3.new(eyes.X, hang + (ground - hang) * fall, eyes.Z)
		local heels = CFrame.new(stand + Vector3.new(0, feet, 0)) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(1.5 * over, 0, 0)
		body:PivotTo(heels * CFrame.new(0, -feet, 0) + Vector3.new(0, 0.5 * over, 0))
		for _, drop in drops do
			local g = t - drop[3]
			if g > 0 then
				local y = eyes.Y - 0.7 + drop[2].Y * g - 19 * g * g / 2
				drop[1].Transparency = 0
				drop[1].Position = Vector3.new(eyes.X + drop[2].X * g, math.max(SET.Y + 0.03, y), eyes.Z + drop[2].Z * g)
			end
		end
		local quake = 0.09 * math.exp(-t * 4)
		local from = eyes + Vector3.new(0.5 * up, 0.35 + 1.75 * up + 0.25 * t, -2.9 * up)
		from = from:Lerp(Vector3.new(from.X, SET.Y + 0.6, from.Z - 1), down)
		local aim = Vector3.new(eyes.X, spot.Y - 1.5 - math.clamp(t, 0, 1.1) - 3 * down, eyes.Z + 1.2)
		camera.CameraType, camera.FieldOfView = Enum.CameraType.Scriptable, 70 -- la réapparition la rend au joueur
		camera.CFrame = CFrame.lookAt(from, aim)
			* CFrame.new(random:NextNumber(-quake, quake), random:NextNumber(-quake, quake), 0)
			* CFrame.Angles(0, 0, 0.35 * math.sin(t * 2.1) * (1 - down) + 0.7 * (1 - up) + 2.6 * down)
		return t >= RIP
	end
end

-- ===== Cinq autres morts =====
-- Chacune a un avant (tu comprends trop tard), le même gros plan qui hurle, et parfois un après.
-- Une étape reçoit { parent, rig, camera, torn } et renvoie l'image à l'instant t ; vraie quand c'est fini.
local DARK = Color3.fromRGB(9, 10, 15)
local function wall(parent, size, position, material, color)
	local p = morsel(parent, Enum.PartType.Block, size, color)
	p.Material, p.Position = material, position
	return p
end
local function ease(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function aim(camera, from, to, roll, shake, view)
	camera.CameraType, camera.FieldOfView = Enum.CameraType.Scriptable, view or 70
	camera.CFrame = CFrame.lookAt(from, to) * CFrame.new(random:NextNumber(-shake, shake), random:NextNumber(-shake, shake), 0) * CFrame.Angles(0, 0, roll)
end
-- Lève les bras du corps : `angle` 0 le long du corps, pi au-dessus de la tête
local function raise(model, angle)
	for _, side in { "Left", "Right" } do
		local upper = model:FindFirstChild(side .. "UpperArm")
		if upper then
			local shoulder = upper.CFrame * CFrame.new(0, upper.Size.Y * 0.4, 0)
			local turned = shoulder * CFrame.Angles(angle, 0, 0) * shoulder:Inverse()
			for _, name in { "UpperArm", "LowerArm", "Hand" } do
				local part = model:FindFirstChild(side .. name)
				if part then
					part.CFrame = turned * part.CFrame
				end
			end
		end
	end
end
local function drip(parent, from, spread)
	local drops = {}
	for i = 1, if Config.Blood then 22 else 0 do
		local turn = i * 2.399
		local drop = morsel(parent, Enum.PartType.Ball, Vector3.one * (0.07 + (i * 7 % 5) * 0.02), FLESH)
		drop.Transparency = 1
		drops[i] = { drop, from + Vector3.new(math.cos(turn), 0, math.sin(turn)) * (spread * (i % 4) / 4), i * 0.05 }
	end
	return function(t)
		for _, drop in drops do
			local g = t - drop[3]
			if g > 0 then
				drop[1].Transparency = 0
				drop[1].Position = Vector3.new(drop[2].X, math.max(SET.Y + 0.03, drop[2].Y - 19 * g * g / 2), drop[2].Z)
			end
		end
	end
end

local DEATHS: { [string]: any } = {}

-- LE PLAFOND. Deux mains descendent de chaque côté de ton visage, et tes pieds quittent le sol.
DEATHS.ceiling = { plan = UPSIDE }
function DEATHS.ceiling.before(scene)
	local parent, rig, camera = scene.parent, scene.rig, scene.camera
	wall(parent, Vector3.new(16, 1, 60), SET - Vector3.new(0, 0.5, 0), Enum.Material.WoodPlanks, Color3.fromRGB(58, 46, 38))
	for _, s in { -1, 1 } do
		wall(parent, Vector3.new(1, 24, 60), SET + Vector3.new(s * 6.5, 12, 0), Enum.Material.Plaster, Color3.fromRGB(60, 54, 52))
	end
	wall(parent, Vector3.new(16, 24, 1), SET + Vector3.new(0, 12, -22), Enum.Material.Plaster, Color3.fromRGB(70, 62, 58))
	local bulb = lamp("PointLight", WARM, 2.4, 26, parent)
	bulb.Position = SET + Vector3.new(0, 8, -13)
	local eyes = SET + Vector3.new(0, 5, 0)
	local near = lamp("PointLight", COLD, 1.8, 9, parent) -- ce qui descend devant toi se détache
	near.Position = eyes + Vector3.new(1.5, 0.5, 1)
	-- Pendu au plafond, au-dessus de toi : d'abord ses deux mains, puis, quand tu lèves les yeux, sa bouche
	local over = CFrame.Angles(0, math.pi, math.pi)
	Creature.pose(rig, over, 0, 0, 1.95, 0, 0.5)
	local hold = (rig.limbs.LeftHand[1].part.CFrame.Position + rig.limbs.RightHand[1].part.CFrame.Position) * 0.5
	local grabbed = false
	Sfx.play(Sounds.Haunt.tap, 2.2, nil, 0.6)
	return function(t)
		local down = ease((t - 0.35) / 0.55)
		local pull = math.clamp((t - 1.15) / 0.75, 0, 1) ^ 2
		if t > 1.05 and not grabbed then
			grabbed = true
			Sfx.play(Sounds.Monster.bone, 4, nil, 0.7)
			Sfx.play(Sounds.Haunt.rush, 2.6, nil, 0.8)
		end
		local close = ease((t - 0.95) / 0.12)
		-- On le place par ses mains : elles arrivent de chaque côté de ton visage, puis se referment
		local palms = eyes + Vector3.new(0, 6.5 - 6.7 * down + 13 * pull, -3.4 + 1.1 * close)
		local hang = over + palms - hold
		Creature.pose(rig, hang, 0, 0, 1.95, random:NextNumber(-0.1, 0.1), 0.5)
		local from = eyes + Vector3.new(0, 13 * pull, 0)
		near.Position = from + Vector3.new(1.5, 0.5, 1)
		local gaze = -0.05 + 1.1 * ease((t - 1.1) / 0.45) -- tu lèves les yeux
		aim(camera, from, from + Vector3.new(0, gaze * 8, -8), 0.18 * math.sin(t * 9) * pull, 0.02 + 0.12 * pull, 74)
		return t >= 1.9
	end
end
function DEATHS.ceiling.after(scene)
	local parent, camera, torn = scene.parent, scene.camera, scene.torn
	wall(parent, Vector3.new(60, 1, 60), SET - Vector3.new(0, 0.5, 0), Enum.Material.WoodPlanks, Color3.fromRGB(58, 46, 38))
	for _, side in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do -- le plafond, et son trou
		wall(parent, Vector3.new(20, 1, 20), SET + side * 11.6 + Vector3.new(0, 12, 0), Enum.Material.WoodPlanks, Color3.fromRGB(44, 36, 32))
	end
	local light = lamp("PointLight", COLD, 4.5, 26, parent)
	light.Position = SET + Vector3.new(3, 6.5, 5)
	local warm = lamp("PointLight", WARM, 2, 16, parent)
	warm.Position = SET + Vector3.new(-4, 4, 1)
	local body = torn[1]
	body.Parent = parent
	local bleed = drip(parent, SET + Vector3.new(0, 11, 0), 1.2)
	Sfx.play(Sounds.Haunt.drag, 3, nil, 0.8, 4)
	return function(t)
		-- Tes jambes battent encore, puis tout disparaît d'un coup
		local up = 7.6 + 1.4 * ease(t / 0.9) + 14 * math.clamp((t - 1) / 0.3, 0, 1) ^ 2
		body:PivotTo(CFrame.new(SET + Vector3.new(0, up, 0)) * CFrame.Angles(0.18 * math.sin(t * 17), t * 0.7, 0.16 * math.sin(t * 13)))
		bleed(t - 0.9)
		aim(camera, SET + Vector3.new(1.4, 1.4, 6.6), SET + Vector3.new(0, 8.4, 0), 0.12, 0.03, 54)
		return t >= 2.1
	end
end

-- L'ARMOIRE. Tu regardes dehors par les fentes. Il était déjà à l'intérieur.
DEATHS.closet = { plan = SIDE }
function DEATHS.closet.before(scene)
	local parent, rig, camera = scene.parent, scene.rig, scene.camera
	local wood = Color3.fromRGB(66, 44, 30)
	local eyes = SET + Vector3.new(0, 5, 0)
	for i = 0, 11 do -- la porte à claire-voie
		wall(parent, Vector3.new(5, 0.42, 0.2), eyes + Vector3.new(0, -3.4 + i * 0.6, -1.7), Enum.Material.Wood, wood)
	end
	for _, s in { -1, 1 } do
		wall(parent, Vector3.new(0.3, 12, 6), eyes + Vector3.new(s * 2.3, 0, 1), Enum.Material.Wood, wood)
	end
	wall(parent, Vector3.new(5, 12, 0.3), eyes + Vector3.new(0, 0, 4.6), Enum.Material.Wood, wood)
	wall(parent, Vector3.new(40, 24, 1), eyes + Vector3.new(0, 0, -13), Enum.Material.Plaster, Color3.fromRGB(84, 84, 92)) -- la pièce, dehors
	local out = lamp("PointLight", COLD, 5, 24, parent)
	out.Position = eyes + Vector3.new(1.5, 1, -7)
	local near = lamp("PointLight", WARM, 0, 7, parent)
	near.Position = eyes + Vector3.new(0.6, -1.4, 1)
	local glow = near:FindFirstChildOfClass("PointLight")
	Creature.scale(rig, 0.62)
	local face = Creature.pose(rig, CFrame.new(eyes), 0, 0, 0, 0.35, 0.1)
	local home = CFrame.new(eyes + eyes + Vector3.new(0.25, 0.2, 2) - face) -- son visage, juste derrière ton épaule
	local breath = false
	return function(t)
		if t > 0.7 and not breath then
			breath = true
			Sfx.play(Sounds.Haunt.breath, 3.4, nil, 0.55)
		end
		local turn = ease((t - 1.15) / 0.8) * (math.pi - 0.12)
		glow.Brightness = 1.7 * math.clamp((t - 1.3) / 0.4, 0, 1)
		Creature.pose(rig, home, 0, 0, 0, 0.35 + 0.05 * math.sin(t * 3), 0.12 + 0.5 * math.clamp((t - 1.9) / 0.3, 0, 1))
		aim(camera, eyes, eyes + Vector3.new(math.sin(turn) * 5, 0.1 + 0.2 * math.sin(turn / 2), -math.cos(turn) * 5), 0.02 * math.sin(t * 5), 0.008, 70)
		return t >= 2.4
	end
end

-- LE SOL. Quelque chose te tient la cheville. Il ne reste que tes bras, accrochés au bord.
DEATHS.floor = { plan = TILT }
function DEATHS.floor.before(scene)
	local parent, rig, camera = scene.parent, scene.rig, scene.camera
	local plank = Color3.fromRGB(62, 48, 38)
	for _, side in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
		wall(parent, Vector3.new(20, 0.6, 20), SET + side * 11.9 - Vector3.new(0, 0.3, 0), Enum.Material.WoodPlanks, plank)
	end
	local light = lamp("PointLight", WARM, 3, 16, parent)
	light.Position = SET + Vector3.new(2, 4.5, 2.6)
	local eyes = SET + Vector3.new(0, 5, 2.4)
	local caught = false
	-- Renversé en arrière : son visage regarde vers toi, d'en bas
	local back = CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0.95, 0, 0)
	local face = Creature.pose(rig, back, 0, 0, 1, 0, 0.5)
	Sfx.play(Sounds.Haunt.knock, 2.4, nil, 0.6)
	return function(t)
		local rise = ease((t - 0.5) / 0.4)
		local fall = math.clamp((t - 1.15) / 0.6, 0, 1) ^ 2
		if t > 1.05 and not caught then
			caught = true
			Sfx.play(Sounds.Monster.bone, 3.6, nil, 0.6)
			Sfx.play(Sounds.Haunt.drag, 3, nil, 1, 3)
		end
		-- Il sort du trou jusqu'aux épaules, les deux bras vers toi
		Creature.pose(rig, back + SET + Vector3.new(0, -5 + 5.4 * rise - 4 * fall, -1.2) - face, 0, 0, 0.5 + 0.6 * rise, random:NextNumber(-0.15, 0.15), 0.8 * rise)
		local from = eyes + Vector3.new(0, -4.2 * fall, -1.6 * fall)
		aim(camera, from, from + Vector3.new(0, -1 - 5 * ease((t - 0.15) / 0.4), -3.4), 0.3 * fall, 0.02 + 0.1 * fall, 74)
		return t >= 1.8
	end
end
function DEATHS.floor.after(scene)
	local parent, camera, torn = scene.parent, scene.camera, scene.torn
	for _, side in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
		wall(parent, Vector3.new(20, 0.6, 20), SET + side * 11.4 - Vector3.new(0, 0.3, 0), Enum.Material.WoodPlanks, Color3.fromRGB(62, 48, 38))
	end
	local light = lamp("PointLight", COLD, 4.5, 24, parent)
	light.Position = SET + Vector3.new(-4, 6, 5)
	local warm = lamp("PointLight", WARM, 2, 14, parent)
	warm.Position = SET + Vector3.new(4, 3, 5)
	local body, neck = torn[1], torn[2]
	body.Parent = parent
	raise(body, 1.75) -- les bras devant lui, à plat sur le plancher
	local nails, last = 0, 0
	Sfx.play(Sounds.Haunt.breath, 2.6, nil, 0.8)
	return function(t)
		-- Par à-coups : il tire, tu tiens ; il tire, tu tiens ; et puis plus rien
		local tug = math.floor(t / 0.42)
		if tug > nails and t < 1.5 then
			nails = tug
			Sfx.play(Sounds.Haunt.tap, 2.6, nil, 0.7 - tug * 0.05)
		end
		local slip = math.min(tug, 3) * 0.34 + 0.34 * ease((t % 0.42) / 0.16) * (if tug < 3 then 1 else 0)
		local gone = math.clamp((t - 1.5) / 0.25, 0, 1) ^ 2
		if gone == 1 and last == 0 then
			last = 1
			Sfx.play(Sounds.Dread.boom, 2, nil, 0.7, 4)
		end
		body:PivotTo(CFrame.new(SET + Vector3.new(0, 0.55 - neck - slip * 0.35 - 12 * gone, -0.3 * slip)) * CFrame.Angles(0.1 * math.sin(t * 21), math.pi, 0.05 * math.sin(t * 17)))
		aim(camera, SET + Vector3.new(1.5, 2.2, 6.6), SET + Vector3.new(0, 0.1, 0.6), 0.05, 0.02 + 0.05 * gone, 44)
		return t >= 2.2
	end
end

-- LA NUQUE. Il est derrière toi. Il te tourne la tête, cran par cran, jusqu'à ce que tu le regardes.
DEATHS.twist = { plan = FRONT }
function DEATHS.twist.before(scene)
	local parent, rig, camera = scene.parent, scene.rig, scene.camera
	wall(parent, Vector3.new(14, 1, 60), SET - Vector3.new(0, 0.5, 0), Enum.Material.WoodPlanks, Color3.fromRGB(58, 46, 38))
	wall(parent, Vector3.new(14, 1, 60), SET + Vector3.new(0, 14, 0), Enum.Material.Plaster, Color3.fromRGB(44, 40, 40))
	for _, s in { -1, 1 } do
		wall(parent, Vector3.new(1, 14, 60), SET + Vector3.new(s * 6, 7, 0), Enum.Material.Plaster, Color3.fromRGB(66, 58, 54))
		for z = -20, 20, 10 do
			wall(parent, Vector3.new(0.5, 9, 4), SET + Vector3.new(s * 5.4, 4.5, z), Enum.Material.Wood, Color3.fromRGB(50, 34, 26))
		end
	end
	local bulb = lamp("PointLight", WARM, 2.6, 26, parent)
	bulb.Position = SET + Vector3.new(0, 11, -12)
	local near = lamp("PointLight", COLD, 2.6, 9, parent)
	local eyes = SET + Vector3.new(0, 5, 0)
	Creature.scale(rig, 0.66)
	local face = Creature.pose(rig, CFrame.new(eyes), 0, 0, 0.5, 0, 0)
	local home = CFrame.new(eyes + eyes + Vector3.new(0, 0.3, 2.3) - face) -- contre ton dos, penché sur toi
	near.Position = eyes + Vector3.new(1.2, 1.2, 0.8)
	local TURNS = { { 0.75, 0.35 }, { 1.15, 1.05 }, { 1.5, 1.9 }, { 1.8, math.pi } } -- instant, angle atteint
	local done, yaw = 0, 0
	Sfx.play(Sounds.Haunt.tap, 2, nil, 0.5)
	return function(t)
		for i, turn in TURNS do
			if t > turn[1] and done < i then
				done = i
				Sfx.play(Sounds.Monster.bone, 3 + i * 0.6, nil, 0.95 - i * 0.1)
			end
		end
		local from = if done > 1 then TURNS[done - 1][2] else 0
		if done > 0 then
			yaw = from + (TURNS[done][2] - from) * ease((t - TURNS[done][1]) / 0.09)
		end
		Creature.pose(rig, home, 0, 0, 0.5, 0.1 * math.sin(t * 9), 0.1 + 0.7 * math.clamp((t - 1.7) / 0.4, 0, 1))
		aim(camera, eyes, eyes + Vector3.new(math.sin(yaw) * 5, 0.25 * math.sin(yaw / 2), -math.cos(yaw) * 5), 0.16 * math.sin(yaw), 0.012 + 0.012 * done, 70)
		return t >= 2.15
	end
end

-- LA CHARGE. Un couloir, trois ampoules. Il est au bout, à quatre pattes. Les ampoules claquent une à une.
DEATHS.rush = { plan = TILT }
function DEATHS.rush.before(scene)
	local parent, rig, camera = scene.parent, scene.rig, scene.camera
	wall(parent, Vector3.new(12, 1, 90), SET + Vector3.new(0, -0.5, -30), Enum.Material.Concrete, Color3.fromRGB(56, 52, 50))
	wall(parent, Vector3.new(12, 1, 90), SET + Vector3.new(0, 11, -30), Enum.Material.Concrete, Color3.fromRGB(40, 38, 38))
	for _, s in { -1, 1 } do
		wall(parent, Vector3.new(1, 12, 90), SET + Vector3.new(s * 5.5, 5.5, -30), Enum.Material.Brick, Color3.fromRGB(58, 48, 44))
		for z = -54, 0, 9 do
			wall(parent, Vector3.new(0.8, 12, 1.2), SET + Vector3.new(s * 4.8, 5.5, z), Enum.Material.Concrete, Color3.fromRGB(66, 60, 56))
		end
	end
	wall(parent, Vector3.new(12, 12, 1), SET + Vector3.new(0, 5.5, -38), Enum.Material.Brick, Color3.fromRGB(50, 42, 40))
	local bulbs = {}
	for i, z in { -30, -19, -8 } do
		local holder, light = lamp("PointLight", if i == 2 then COLD else WARM, 3.4, 20, parent)
		holder.Position = SET + Vector3.new(0, 9.5, z)
		bulbs[i] = { z = z, light = light }
	end
	local eyes = SET + Vector3.new(0, 5, 0)
	local close = lamp("PointLight", COLD, 2.2, 10, parent)
	close.Position = SET + Vector3.new(0, 60, 0)
	local running, steps = false, 0
	Sfx.play(Sounds.Monster.bone, 2.6, nil, 0.7)
	return function(t)
		local run = math.clamp((t - 1) / 0.85, 0, 1) ^ 1.6
		local z = -31 + 26.5 * run
		if t > 1 and not running then
			running = true
			Sfx.play(Sounds.Haunt.rush, 3, nil, 0.8)
		end
		if running and math.floor((t - 1) / 0.13) > steps then
			steps += 1
			Sfx.play(Sounds.Haunt.run, 2.6, nil, 0.7, 3)
		end
		for _, bulb in bulbs do
			if bulb.light.Enabled and z > bulb.z then
				bulb.light.Enabled = false
				Sfx.play(Sounds.Haunt.tap, 2.4, nil, 1.3, 3)
			end
		end
		-- Immobile, puis sa tête fait un demi-tour ; et il part
		local twist = if t < 1 then 2.6 * ease((t - 0.45) / 0.18) else 2.6 * (1 - run)
		local face = Creature.crawl(rig, CFrame.lookAt(SET + Vector3.new(math.sin(z * 0.35) * 1.2 * (1 - run), 0, z), SET + Vector3.new(0, 0, 4)), run * 30, 0, 0.3 + 0.7 * run, twist)
		if run > 0.55 then
			close.Position = face + Vector3.new(0.8, 1.6, 2.4)
		end
		local back = 1.2 * run -- tu recules ; ça ne sert à rien
		aim(camera, eyes + Vector3.new(0, 0, back), SET + Vector3.new(0, 4.2, -20), 0.05 * math.sin(t * 7), 0.015 + 0.07 * run, 36 + 44 * run)
		return t >= 1.86
	end
end

-- `done` : appelé quand le joueur retrouve sa vue ; skin = { look, cry } : le monstre du coupable
-- how = { before : secondes de noir et de souffle, plan, death : "head", "ceiling", "closet", "floor", "twist" ou "rush" }
-- Toute mort finit pareil : ta tête d'un côté, ton corps de l'autre.
local screen
function Terror.grab(gui, done, skin, how)
	if busy then
		if done then
			done()
		end
		return
	end
	busy = true
	how = if how and how.death == "head" then { before = 0, rip = true } else how or {}
	local death = DEATHS[how.death or ""]
	if death and not death.after then
		how.rip = true
	end
	Terror.clean()
	Sfx.cut(0.1)
	Music.duck(true)
	local camera = workspace.CurrentCamera
	local black = Instance.new("Frame")
	black.Size, black.BackgroundColor3, black.BorderSizePixel, black.ZIndex = UDim2.fromScale(1, 1), Color3.new(), 0, 75
	black.Parent = gui or screen
	local set = backdrop()
	local rig = Creature.build(skin and skin.look or look())
	rig.model.Parent = set
	-- Une petite lumière sous la mâchoire, qui n'atteint pas le front ; un filet froid sur le côté
	local low, lowLight = lamp("PointLight", WARM, 3.2, 5, set)
	local rim = lamp("SpotLight", COLD, 6, 10, set)
	set.Parent = camera
	if #order == 0 then
		order = { 1, 2, 3, 4 }
		random:Shuffle(order)
	end
	local plan = PLANS[if death then death.plan elseif how.rip then FRONT else how.plan or table.remove(order) :: number]
	local before = if death then 0.25 else how.before or 1.4
	local start, cryAt, shoutOff = os.clock(), nil, nil
	local jerkAt, tilt, lean = 0, 0, 0
	relight(Color3.fromRGB(4, 5, 8))
	-- Sa respiration, dans ton oreille
	if before > 0 then
		Sfx.play(Sounds.Haunt.breath, 3.4, nil, 0.62)
	end
	local rip, ripAt, cracks, spotNow = nil, nil, 0, SET
	local torn = if how.rip or death then { corpse() } else nil -- tout de suite : son personnage va disparaître

	local connection
	local function finish()
		connection:Disconnect()
		if shoutOff then
			shoutOff(0.12)
		end
		relight(nil)
		rig.model:Destroy()
		set:Destroy()
		if torn then
			torn[1]:Destroy()
		end
		camera.CameraType, camera.FieldOfView = Enum.CameraType.Custom, 70
		local humanoid = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			camera.CameraSubject = humanoid
		end
		Music.duck(false)
		busy = false
		-- Le réveil : du noir, puis la maison
		black.BackgroundTransparency = 0
		TweenService:Create(black, TweenInfo.new(1.2), { BackgroundTransparency = 1 }):Play()
		Debris:AddItem(black, 1.4)
		if done then
			done()
		end
	end
	local function face(now)
		if not shoutOff then
			Sfx.hush()
			shoutOff = Mutation.cry(1, skin and skin.cry)
		end
		if not cryAt then
			if not Mutation.heard() then
				return -- le noir tient tant que le cri ne sort pas
			end
			cryAt = now
		end
		local since = now - cryAt
		local mouth = Mutation.mouth()
		if now > jerkAt then -- sa tête saute d'une position à l'autre
			jerkAt = now + random:NextNumber(0.04, 0.12)
			tilt, lean = random:NextNumber(-0.12, 0.12), random:NextNumber(-0.09, 0.09)
			lowLight.Brightness = random:NextNumber(2.2, 3.8)
		end
		local spot = Creature.pose(rig, HOME, 0, 0, 0.35, tilt, 0.2 + 0.95 * mouth)
		local k = math.clamp(since / FACE, 0, 1)
		local quake = 0.012 + 0.035 * mouth
		spotNow = spot
		local pull = if how.rip then math.clamp((since - 1.5) / (FACE - 1.5), 0, 1) else 0 -- il tire, de plus en plus fort
		if pull > cracks * 0.24 then
			cracks += 1
			Sfx.play(Sounds.Monster.bone, 2.4 + cracks * 0.5, nil, 0.75 - cracks * 0.05)
		end
		quake += 0.05 * pull
		local aim = spot + Vector3.new(lean, plan[3] + 0.3 * pull, 0)
		camera.CameraType, camera.FieldOfView = Enum.CameraType.Scriptable, 58 + 9 * pull
		camera.CFrame = CFrame.lookAt(aim - Vector3.new(0, 0, plan[1] + (plan[2] - plan[1]) * k), aim)
			* CFrame.new(random:NextNumber(-quake, quake), random:NextNumber(-quake, quake), 0)
			* CFrame.Angles(0, 0, plan[4])
		low.Position = spot + Vector3.new(0.25, -1.25, -1.35)
		rim.CFrame = CFrame.lookAt(spot + Vector3.new(2.6, 3, 1.4), spot)
		black.BackgroundTransparency = 1
		return since >= FACE
	end
	-- Une étape d'une mort spéciale : son décor à elle, détruit dès qu'elle est finie. Vrai quand elle l'est.
	local stages = {}
	local function stage(name, now)
		local s = stages[name]
		if not s then
			local folder = Instance.new("Folder")
			folder.Parent = set
			lowLight.Enabled = false
			relight(DARK)
			s = { at = now, folder = folder }
			stages[name] = s
			s.run = (death :: any)[name]({ parent = folder, rig = rig, camera = camera, torn = torn })
		end
		if s.over then
			return true
		end
		black.BackgroundTransparency = 1
		if s.run(now - s.at) then
			s.over = true
			s.folder:Destroy()
			if torn and name == "after" then
				torn[1].Parent = nil
			end
			black.BackgroundTransparency = 0
			Creature.scale(rig, 1)
			rim.CFrame = CFrame.new(SET + Vector3.new(0, 30, 0))
			lowLight.Enabled = true
			relight(Color3.fromRGB(4, 5, 8))
		end
		return s.over
	end
	local screamed = false
	connection = RunService.RenderStepped:Connect(function()
		local ok, message = pcall(function()
			local now = os.clock()
			if now - start < before then
				return
			end
			if death and not stage("before", now) then
				return
			end
			if death and death.after then
				if not screamed and face(now) then
					screamed = true
					shoutOff(0.12)
					rig.model.Parent = nil
				end
				if screamed and stage("after", now) then
					finish()
				end
				return
			end
			if how.rip then
				if not rip and face(now) then
					shoutOff(0.05)
					ripAt = now
					relight(Color3.fromRGB(9, 10, 15))
					lowLight.Enabled = false
					rip = beheading(set, rig, spotNow, camera, torn)
				end
				if rip and rip(now - ripAt) then
					finish()
				end
			elseif face(now) then
				finish()
			end
		end)
		if not ok then
			warn("Gros plan interrompu : " .. tostring(message))
			finish()
		end
	end)
end

-- current() : le monstre de la map ; ready() : vrai quand une apparition est permise
function Terror.start(current, ready, gui)
	look, allowed, screen = current, ready, gui
	-- Les scènes de Mutation et les codes finissent sur le même visage
	Mutation.face = function(plan, skin)
		Terror.grab(nil, nil, skin, { before = 0.5, plan = plan })
	end
end

return Terror
