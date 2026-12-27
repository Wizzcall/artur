-- Le Traqueur, chez chaque joueur : son corps, sa voix, et la peur qui monte quand il approche.
-- Le serveur ne déplace qu'un point invisible (« Prowler ») ; tout le reste est fabriqué ici.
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
local Vignette = require(script.Parent:WaitForChild("Vignette"))

local Prowler = {}

local random = Random.new()
local danger, hunted = 0, false
local body = nil
local lamps = {} -- lumières qu'il fait trembler -> leur vraie puissance

-- Vrai quand il est assez près : les fausses apparitions se taisent, la vraie suffit
function Prowler.near()
	return hunted or danger > 0.3
end

local function flicker(at)
	local map = workspace:FindFirstChild("Map")
	local arena = map and map:FindFirstChild("Arena")
	local shaking = {}
	for _, lamp in if arena and at then arena:GetChildren() else {} do
		if lamp.Name == "Lamp" and (lamp.Position - at).Magnitude < 24 then
			for _, light in lamp:GetChildren() do
				if light:IsA("Light") and light.Enabled then
					lamps[light] = lamps[light] or light.Brightness
					light.Brightness = lamps[light] * (if random:NextNumber() < 0.45 then 0.08 else random:NextNumber(0.5, 1))
					shaking[light] = true
				end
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

local function drop()
	if body then
		body.rig.model:Destroy()
		body = nil
	end
	flicker(nil)
	danger = 0
	Rumble.danger(0)
	Music.tension(0)
	if not hunted then
		Vignette.set(0, 1.5)
	end
end

local function build(point, look)
	local rig = Creature.build(look)
	rig.model.Name = "ProwlerBody"
	Creature.scale(rig, 0.85)
	local heart = Instance.new("Part")
	heart.Name = "ProwlerHeart"
	heart.Size, heart.Transparency = Vector3.one * 0.2, 1
	heart.Anchored, heart.CanCollide, heart.CanQuery, heart.CanTouch = true, false, false, false
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromRGB(190, 204, 226), 17, 2.2, false
	light.Parent = heart
	heart.Parent = rig.model
	rig.model.Parent = workspace.CurrentCamera
	return { point = point, rig = rig, heart = heart, light = light, at = point.Position, stride = 0, steps = 0, voiceAt = 0, flickAt = 0, state = nil }
end

-- look() : le monstre de la map ; active() : faux quand une scène occupe l'écran
function Prowler.start(look, active)
	RunService.RenderStepped:Connect(function(dt)
		local point = workspace:FindFirstChild("Prowler")
		local state = point and point:GetAttribute("State")
		if not point or not state or state == "rest" then
			if body then
				drop()
			end
			return
		end
		if not body or body.point ~= point then
			drop()
			body = build(point, look())
		end
		local now = os.clock()
		local before = body.at
		local gap = point.Position - body.at
		-- Le serveur parle vingt fois par seconde : entre deux, il glisse
		body.at = if gap.Magnitude > 16 then point.Position else body.at + gap * math.min(1, dt * 9)
		local moved = (body.at - before).Magnitude
		local way = point.CFrame.LookVector
		body.way = if body.way then body.way:Lerp(way, math.min(1, dt * 8)) else way
		body.stride += moved * (if state == "chase" then 0.75 else 0.5)
		local ground = CFrame.lookAt(body.at, body.at + body.way)
		local camera = workspace.CurrentCamera
		local distance = (camera.CFrame.Position - body.at).Magnitude

		if state ~= body.state then
			body.state = state
			if state == "spot" then
				-- Un seul grand cri par poursuite, et seulement pour sa proie. Les autres l'entendent au loin.
				if point:GetAttribute("Prey") == tostring(Players.LocalPlayer.UserId) then
					Sfx.roar(1)
				else
					Sfx.play(Sounds.Monster.layer, 2, body.heart, 0.8).RollOffMaxDistance = 150
				end
			end
			body.voiceAt = now + 3
		end
		-- Sa tête bouge par à-coups, jamais en douceur
		if now > (body.twitchAt or 0) then
			body.twitchAt = now + random:NextNumber(0.08, 0.5)
			body.tilt = random:NextNumber(-0.6, 0.6)
		end
		local face
		if state == "chase" then
			face = Creature.crawl(body.rig, ground, body.stride, body.tilt * 0.3, 0.9, 0)
		elseif state == "spot" then
			face = Creature.pose(body.rig, ground, 0, 0, 0.9, body.tilt, 1.2)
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
						if body then
							Sfx.play(Sounds.Haunt.tap, 1.8, body.heart, random:NextNumber(0.5, 0.65), 3)
						end
					end)
				end
			end
			body.clawAt = body.clawAt or now + 1
			body.voiceAt = now + 3 -- il écoute : il ne grogne pas
		else
			local searching = if state == "look" then math.sin(now * 1.7) * 0.9 else 0
			face = Creature.pose(body.rig, ground * CFrame.Angles(0, searching, 0), body.stride, 0.45, 0.15, body.tilt, 0.2)
		end
		body.heart.Position = face + body.way * 1.5
		if now >= body.voiceAt then
			body.voiceAt = now + (if state == "chase" then random:NextNumber(2.4, 3.6) else random:NextNumber(4, 7))
			Sfx.play(Sounds.Monster.voice, if state == "chase" then 2.4 else 1.6, body.heart, random:NextNumber(0.75, 0.9))
		end
		if body.stride / math.pi > body.steps + 1 then
			body.steps = math.floor(body.stride / math.pi)
			Sfx.play(Sounds.Haunt.run, 2.4, body.heart, if state == "chase" then 0.8 else 0.55, 3)
		end

		-- La peur : sa distance, à travers les murs et sans jamais le montrer
		local close = if math.abs(camera.CFrame.Y - body.at.Y) > 14 then 0 else math.clamp(1 - (distance - 9) / 46, 0, 1)
		danger = if hunted then math.max(close, 0.6) else close
		if now >= body.flickAt then
			body.flickAt = now + 0.09
			flicker(body.at)
			if active() then
				Music.tension(danger)
				Rumble.danger(danger)
				Vignette.set(danger * 0.55, 0.5)
			end
		end
		if active() and state == "chase" and distance < 26 then
			local quake = 0.12 * (1 - distance / 26)
			camera.CFrame *= CFrame.new(random:NextNumber(-quake, quake), random:NextNumber(-quake, quake), 0)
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
	drop()
end

return Prowler
