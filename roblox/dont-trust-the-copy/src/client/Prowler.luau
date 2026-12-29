-- Le Traqueur, chez chaque joueur : son corps, sa voix, et la peur qui monte quand il approche.
-- Le serveur ne déplace que des points invisibles (« Prowler ») : celui du monstre qui rôde, et un par Bête jouée.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Creature = require(Shared:WaitForChild("Creature"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Sfx = require(Shared:WaitForChild("Sfx"))
local Rumble = require(script.Parent:WaitForChild("Rumble"))
local Music = require(script.Parent:WaitForChild("Music"))
local Torch = require(script.Parent:WaitForChild("Torch"))
local Vignette = require(script.Parent:WaitForChild("Vignette"))

local Prowler = {}

local random = Random.new()
local danger, hunted = 0, false
local bodies = {} -- point -> son corps
local dead = {} -- lampes mortes qu'il réveille
local lamps = {} -- lumières qu'il fait trembler -> leur vraie puissance

-- Vrai quand il est assez près : les fausses apparitions se taisent, la vraie suffit
function Prowler.near()
	return hunted or danger > 0.3
end

local function flicker(spots)
	local map = workspace:FindFirstChild("Map")
	local arena = map and map:FindFirstChild("Arena")
	local shaking = {}
	for _, lamp in if arena and #spots > 0 then arena:GetChildren() else {} do
		local close = false
		for _, at in if lamp.Name == "Lamp" then spots else {} do
			close = close or (lamp.Position - at).Magnitude < 24
		end
		if close then
			for _, light in lamp:GetChildren() do
				if light:IsA("Light") and lamp:GetAttribute("Dead") then
					-- Une lampe morte se rallume par éclats sur son passage : on le voit une image sur dix
					light.Enabled = random:NextNumber() < 0.12
					light.Color = Color3.fromRGB(190, 208, 255)
					dead[light] = true
					shaking[light] = true
				elseif light:IsA("Light") and light.Enabled then
					lamps[light] = lamps[light] or light.Brightness
					light.Brightness = lamps[light] * (if random:NextNumber() < 0.45 then 0.08 else random:NextNumber(0.5, 1))
					shaking[light] = true
				end
			end
		end
	end
	for light in dead do
		if not shaking[light] then
			dead[light] = nil
			if light.Parent and light.Parent:GetAttribute("Dead") then
				light.Enabled = false
			end
		end
	end
	for light, brightness in lamps do
		if not shaking[light] then
			light.Brightness = brightness
			lamps[light] = nil
		end
	end
end

local function drop(point)
	if bodies[point] then
		bodies[point].rig.model:Destroy()
		bodies[point] = nil
	end
end

-- Plus un seul monstre : tout redevient calme
local function quiet()
	flicker({})
	danger = 0
	Rumble.danger(0)
	Torch.fear(0)
	Music.tension(0)
	if not hunted then
		Vignette.set(0, 1.5)
	end
end

local function build(point, look, own)
	local rig = Creature.build(look)
	rig.model.Name = "ProwlerBody"
	rig.model:SetAttribute("Rider", point:GetAttribute("Rider")) -- Beast y retrouve son allié
	Creature.scale(rig, if look == "fiend" then 1.16 elseif look == "beast" then 1.04 else 0.92)
	local heart = Instance.new("Part")
	heart.Name = "ProwlerHeart"
	heart.Size, heart.Transparency = Vector3.one * 0.2, 1
	heart.Anchored, heart.CanCollide, heart.CanQuery, heart.CanTouch = true, false, false, false
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromRGB(255, 214, 176), 9, 0.8, false
	light.Parent = heart
	-- Presque pas de lumière à lui : un contour froid dans le dos, deux yeux. Le reste, c'est ta lampe qui le montre.
	local back = heart:Clone()
	back.Name = "ProwlerRim"
	local rim = back:FindFirstChildOfClass("PointLight")
	rim.Color, rim.Range, rim.Brightness = Color3.fromRGB(120, 156, 255), 11, 1.8
	if own then -- c'est toi, et tu te vois de dos : noir sur noir, tu ne verrais rien
		light.Range, light.Brightness = 16, 2.2
		rim.Color, rim.Range, rim.Brightness = Color3.fromRGB(214, 220, 255), 32, 11
	end
	back.Parent = rig.model
	heart.Parent = rig.model
	rig.model.Parent = workspace.CurrentCamera
	return { point = point, look = look, rig = rig, heart = heart, back = back, light = light, at = point.Position, stride = 0, steps = 0, voiceAt = 0, state = nil, own = own }
end

-- Fondu dans le décor (chasse finale) : presque rien quand il ne bouge pas, un frisson dans l'air quand il marche
local function cloak(body, level)
	if body.cloak == level then
		return
	end
	body.cloak = level
	body.skin = body.skin or {}
	for _, object in body.rig.model:GetDescendants() do
		if object:IsA("BasePart") or object:IsA("Decal") then
			body.skin[object] = body.skin[object] or object.Transparency
			object.Transparency = math.max(body.skin[object], level)
		elseif object:IsA("Light") then
			object.Enabled = level == 0
		elseif object:IsA("ParticleEmitter") then
			object.Enabled = level == 0
		end
	end
end

-- Un monstre, une image. Renvoie à quel point il fait peur ici (0 à 1), ou nil s'il n'est pas là.
local function draw(point, look, active, dt)
	local state = point:GetAttribute("State")
	if not point.Parent or not state or state == "rest" then
		drop(point)
		return nil
	end
	do
		local me = Players.LocalPlayer
		local own = point:GetAttribute("Rider") == tostring(me.UserId) -- c'est toi, la Bête
		local body = bodies[point]
		local wanted = point:GetAttribute("Look") or look()
		if not body or body.look ~= wanted then
			drop(point)
			body = build(point, wanted, own)
			bodies[point] = body
		end
		local target, way = point.Position, point.CFrame.LookVector
		local root = own and me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		if root then -- ton propre corps ne doit pas être en retard
			target = Vector3.new(root.Position.X, if root.Position.Y < -5 then -15 else 0, root.Position.Z)
			way = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		end
		local now = os.clock()
		local hidden = point:GetAttribute("Camo") == true
		if point:GetAttribute("Exposed") and not body.halo then
			local halo = Instance.new("Highlight")
			halo.FillTransparency, halo.OutlineColor = 1, Color3.fromRGB(230, 30, 20)
			halo.DepthMode, halo.Adornee = Enum.HighlightDepthMode.AlwaysOnTop, body.rig.model
			halo.Parent = body.rig.model
			body.halo = halo
		end
		local before = body.at
		local gap = target - body.at
		-- Le serveur parle vingt fois par seconde : entre deux, il glisse
		body.at = if gap.Magnitude > 16 then target else body.at + gap * math.min(1, dt * (if own then 30 else 9))
		local moved = (body.at - before).Magnitude
		body.way = if body.way then body.way:Lerp(way, math.min(1, dt * 8)) else way
		body.speed = (body.speed or 0) + (moved / math.max(dt, 0.001) - (body.speed or 0)) * math.min(1, dt * 6)
		cloak(body, if not hidden then 0 elseif own then 0.6 elseif body.speed > 3 then 0.93 else 0.985)
		if hidden then -- il retient sa voix : seul son souffle le trahit, de tout près
			body.voiceAt = now + 1.5
			if not own and now >= (body.breathAt or 0) then
				body.breathAt = now + random:NextNumber(1.8, 2.8)
				Sfx.play(Sounds.Haunt.breath, 1.7, body.heart, 0.62)
			end
		end
		body.stride += moved * (if state == "chase" then 0.75 else 0.5)
		-- Son corps ne glisse pas : il saute d'une position à la suivante, comme une vidéo à laquelle il manque des images
		if now >= (body.jumpAt or 0) then
			body.jumpAt = now + (if state == "chase" then random:NextNumber(0.05, 0.1) else random:NextNumber(0.07, 0.2))
			body.shown, body.pace = CFrame.lookAt(body.at, body.at + body.way), body.stride
		end
		local ground = if own then CFrame.lookAt(body.at, body.at + body.way) else body.shown
		local roof = point:GetAttribute("Roof") -- la Bête est au plafond
		local camera = workspace.CurrentCamera
		local distance = (camera.CFrame.Position - body.at).Magnitude

		if state ~= body.state then
			body.state = state
			if state == "spot" then
				-- Il t'a vu : le premier grand cri, placé, qui traverse la maison
				body.voice = Sfx.howl(body.heart, 1)
				body.loud = nil
			end
			body.voiceAt = now + 3
		end
		-- Sa tête bouge par à-coups, jamais en douceur
		if now > (body.twitchAt or 0) then
			body.twitchAt = now + random:NextNumber(0.08, 0.5)
			body.tilt = random:NextNumber(-0.6, 0.6)
		end
		-- La mâchoire suit le son qui sort de lui
		local jaw = 0
		if body.voice and body.voice.IsPlaying then
			body.loud = math.max(body.loud or 60, body.voice.PlaybackLoudness)
			jaw = math.max(jaw, 0.7 * body.voice.PlaybackLoudness / body.loud)
		end
		local stride = body.pace
		local face
		if roof then
			local over = ground + Vector3.new(0, roof - ground.Y, 0)
			face = Creature.crawl(body.rig, over * CFrame.Angles(0, 0, math.pi), stride, body.tilt * 0.3, math.max(0.4, jaw), 0)
			body.voiceAt = now + 2 -- là-haut, il se tait
		elseif state == "chase" then
			face = Creature.crawl(body.rig, ground, stride, body.tilt * 0.3, math.max(0.3, jaw), 0)
		elseif state == "spot" then
			-- Il se redresse, et sa bouche s'ouvre avec le cri, pas avant
			face = Creature.pose(body.rig, ground, 0, 0, 0.25 + 0.75 * jaw, body.tilt * (0.3 + jaw), 0.1 + 1.1 * jaw)
		elseif state == "sniff" then
			-- Le nez contre la porte : il se balance à peine, et ses griffes descendent le bois
			local lean = 0.75 + math.sin(now * 2.1) * 0.1
			face = Creature.pose(body.rig, ground * CFrame.Angles(0, math.sin(now * 0.9) * 0.12, 0), 0, lean, 0.1, body.tilt * 0.5, 0.35)
			if now >= (body.breathAt or 0) then
				body.breathAt = now + random:NextNumber(1.1, 1.6)
				Sfx.play(Sounds.Haunt.breath, 2.6, body.heart, random:NextNumber(0.6, 0.72))
			end
			if now >= (body.clawAt or now + 1) then
				body.clawAt = now + random:NextNumber(1.3, 2.2)
				for i = 0, 3 do
					task.delay(i * 0.11, function()
						if bodies[point] == body then
							Sfx.play(Sounds.Haunt.tap, 1.8, body.heart, random:NextNumber(0.5, 0.65), 3)
						end
					end)
				end
			end
			body.clawAt = body.clawAt or now + 1
			body.voiceAt = now + 3 -- il écoute : il ne grogne pas
		else
			local searching = if state == "look" then math.sin(now * 1.7) * 0.9 else 0
			face = Creature.pose(body.rig, ground * CFrame.Angles(0, searching, 0), stride, 0.45, 0.15, body.tilt, 0.15 + jaw)
		end
		body.heart.Position = face + body.way * 1.5 - Vector3.new(0, 1, 0)
		body.back.Position = if own then body.at - body.way * 8 + Vector3.new(0, 9, 0) else face - body.way * 2.2 + Vector3.new(0, 1.6, 0)
		if now >= body.voiceAt then
			body.voiceAt = now + (if state == "chase" then random:NextNumber(2.6, 3.8) else random:NextNumber(5, 9))
			body.voice = Sfx.howl(body.heart, if own then 0.35 elseif state == "chase" then 1 else 0.75)
		end
		if body.stride / math.pi > body.steps + 1 then
			body.steps = math.floor(body.stride / math.pi)
			Sfx.play(Sounds.Haunt.run, if hidden then 0.35 elseif roof then 0.5 else 2.4, body.heart, if state == "chase" then 0.8 else 0.55, 3)
		end

		-- La peur : sa distance, à travers les murs et sans jamais le montrer
		local close = if own or hidden then 0 elseif math.abs(camera.CFrame.Y - body.at.Y) > 14 then 0 else math.clamp(1 - (distance - 9) / 46, 0, 1)
		if active() and not own and state == "chase" and distance < 26 then
			local quake = 0.12 * (1 - distance / 26)
			camera.CFrame *= CFrame.new(random:NextNumber(-quake, quake), random:NextNumber(-quake, quake), 0)
		end
		return close
	end
end

-- look() : le monstre de la map ; active() : faux quand une scène occupe l'écran
function Prowler.start(look, active)
	local points, flickAt = {}, 0
	local function add(object)
		if object.Name == "Prowler" then
			points[object] = true
		end
	end
	workspace.ChildAdded:Connect(add)
	for _, object in workspace:GetChildren() do
		add(object)
	end
	RunService.RenderStepped:Connect(function(dt)
		local had = next(bodies) ~= nil
		local fear, spots, others, seen = 0, {}, false, 0
		for point in points do
			local ok, close = pcall(draw, point, look, active, dt)
			if not ok then
				warn("Monstre : " .. tostring(close))
				drop(point)
			elseif close then
				fear = math.max(fear, close)
				if not point:GetAttribute("Camo") then
					table.insert(spots, bodies[point].at) -- caché, il ne fait pas trembler les lampes
				end
				seen += 1
				others = others or not bodies[point].own
			end
			if not point.Parent then
				points[point] = nil
			end
		end
		if seen == 0 then
			if had then
				quiet()
			end
			return
		end
		danger = if hunted then math.max(fear, 0.6) else fear
		local now = os.clock()
		if now >= flickAt then
			flickAt = now + 0.09
			flicker(spots)
			if active() and others then
				Music.tension(danger)
				Rumble.danger(danger)
				Torch.fear(danger)
				Vignette.set(danger * 0.55, 0.5)
			end
		end
	end)
end

-- C'est toi qu'il poursuit, ou plus
function Prowler.hunt(on)
	hunted = on
	Music.chase(on)
	local camera = workspace.CurrentCamera
	TweenService:Create(camera, TweenInfo.new(if on then 0.35 else 1.5), { FieldOfView = if on then 80 else 70 }):Play()
end

function Prowler.stop()
	if hunted then
		Prowler.hunt(false)
	end
	for point in table.clone(bodies) do
		drop(point)
	end
	quiet()
end

return Prowler
