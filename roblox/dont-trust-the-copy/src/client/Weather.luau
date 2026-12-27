-- Le brouillard, le froid et la buée : tout ce qui rend l'air visible. Rien ici ne décide du jeu.
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Weather = {}

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local COLOR = Color3.fromRGB(74, 83, 98)
local THICK = 30 -- au plus fort, on ne voit plus rien à cette distance
local random = Random.new()

local bank, low, veil -- la nappe qui suit la caméra
local grade, frost
local air = nil -- l'Atmosphere, rangée pendant le brouillard : tant qu'elle est là, FogEnd ne fait rien
local foggy, token = false, 0
local place, active = "", false -- la map, et si on est en pleine nuit

local function smoke(parent, size, clear, life, speed)
	local e = Instance.new("ParticleEmitter")
	e.Texture = SMOKE
	e.Color = ColorSequence.new(Color3.fromRGB(150, 160, 176))
	e.Size = NumberSequence.new(size * 0.6, size)
	-- Elle naît et meurt invisible : aucune bouffée n'apparaît d'un coup
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, clear),
		NumberSequenceKeypoint.new(0.7, clear + (1 - clear) * 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Lifetime = NumberRange.new(life * 0.7, life)
	e.Speed = NumberRange.new(speed * 0.4, speed)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-9, 9)
	e.Acceleration = Vector3.new(0.5, 0.03, 0.3) -- un courant d'air
	e.LightInfluence = 0.35
	e.Rate = 0
	e.Parent = parent
	return e
end

local function build()
	bank = Instance.new("Part")
	bank.Name = "FogBank"
	bank.Size, bank.Transparency = Vector3.new(54, 3, 54), 1
	bank.Anchored, bank.CanCollide, bank.CanQuery, bank.CanTouch = true, false, false, false
	local cloud = bank:Clone()
	low = smoke(bank, 15, 0.5, 8, 1.4) -- épaisse, au ras du sol
	cloud.Name, cloud.Size = "FogVeil", Vector3.new(44, 9, 44)
	cloud.Parent = bank
	veil = smoke(cloud, 12, 0.8, 7, 1)
	bank.Parent = workspace
	grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "Cold"
	grade.Parent = Lighting
end

-- ===== Le givre : des fougères de glace qui poussent depuis les bords de l'écran =====
local function line(parent, x, y, length, angle, thick, clear)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset(x + math.cos(angle) * length / 2, y + math.sin(angle) * length / 2)
	f.Size = UDim2.fromOffset(length, thick)
	f.Rotation = math.deg(angle)
	f.BackgroundColor3 = Color3.fromRGB(214, 232, 246)
	f.BackgroundTransparency = clear
	f.BorderSizePixel = 0
	f.Parent = parent
end

local function fern(parent, x, y, length, angle)
	line(parent, x, y, length, angle, 2, 0.35)
	local step = 11
	for d = step, length - step, step do
		local side = (length - d) * 0.42
		for _, s in { -1, 1 } do
			line(parent, x + math.cos(angle) * d, y + math.sin(angle) * d, side * random:NextNumber(0.7, 1), angle + s * 1.02, 1, 0.5)
		end
	end
end

local function ice()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Frost"
	gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = true, false, 2
	frost = Instance.new("CanvasGroup") -- un seul réglage fait apparaître tout le givre
	frost.Size, frost.BackgroundTransparency, frost.GroupTransparency = UDim2.fromScale(1, 1), 1, 1
	frost.Active = false
	frost.Parent = gui
	for _, side in { { 0, 0, 0.16, 1, 0 }, { 0.84, 0, 0.16, 1, 180 }, { 0, 0, 1, 0.2, 90 }, { 0, 0.8, 1, 0.2, 270 } } do
		local edge = Instance.new("Frame")
		edge.Position, edge.Size = UDim2.fromScale(side[1], side[2]), UDim2.fromScale(side[3], side[4])
		edge.BackgroundColor3, edge.BorderSizePixel = Color3.fromRGB(196, 220, 238), 0
		local fade = Instance.new("UIGradient")
		fade.Rotation, fade.Transparency = side[5], NumberSequence.new(0.45, 1)
		fade.Parent = edge
		edge.Parent = frost
	end
	local view = workspace.CurrentCamera.ViewportSize
	local w, h = math.max(view.X, 320), math.max(view.Y, 240)
	for i = 0, 27 do
		-- Un point du bord, plus souvent près des coins, et une branche vers l'intérieur
		local corner = Vector2.new(if i % 2 == 0 then 0 else w, if i % 4 < 2 then 0 else h)
		local slide = random:NextNumber() ^ 1.7 * 0.4
		local x, y = corner.X, corner.Y
		if i % 3 == 0 then
			y += (if corner.Y == 0 then 1 else -1) * slide * h
		else
			x += (if corner.X == 0 then 1 else -1) * slide * w
		end
		local aim = math.atan2(h / 2 - y, w / 2 - x) + random:NextNumber(-0.6, 0.6)
		fern(frost, x, y, h * random:NextNumber(0.1, 0.24) * (1.2 - slide), aim)
	end
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function freeze(level, seconds)
	if not frost then
		ice()
	end
	TweenService:Create(frost, TweenInfo.new(seconds), { GroupTransparency = 1 - level }):Play()
end

-- ===== La buée : tout le monde respire pareil, le Double aussi =====
local function breathe()
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, model in workspace:GetChildren() do
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local head, body = model:FindFirstChild("Head"), model:FindFirstChild("HumanoidRootPart")
		-- Un corps ancré est caché ou figé : sa buée le trahirait
		if humanoid and humanoid.Health > 0 and head and body and not body.Anchored and head.Transparency < 0.5 and (head.Position - eye).Magnitude < 45 then
			local mouth = head:FindFirstChild("Breath")
			if not mouth then
				mouth = Instance.new("Attachment")
				mouth.Name = "Breath"
				mouth.CFrame = CFrame.new(0, -0.25, -0.65) * CFrame.Angles(0, math.pi / 2, 0)
				mouth.Parent = head
				local puff = smoke(mouth, 1.7, 0.55, 1.7, 2.4)
				puff.Color = ColorSequence.new(Color3.fromRGB(222, 232, 242))
				puff.Size = NumberSequence.new(0.2, 1.7)
				puff.EmissionDirection = Enum.NormalId.Right
				puff.SpreadAngle = Vector2.new(9, 9)
				puff.Drag = 2.2
				puff.Acceleration = Vector3.new(0, 0.7, 0)
			end
			task.delay(random:NextNumber(0, 1.6), function()
				for _ = 1, 5 do
					local puff = mouth:FindFirstChildOfClass("ParticleEmitter")
					if puff then
						puff:Emit(2)
					end
					task.wait(0.07)
				end
			end)
		end
	end
end

-- La fumée se glisse sous les portes et par les fenêtres autour de toi
local function pour(seconds)
	local map = workspace:FindFirstChild("Map")
	local arena = map and map:FindFirstChild("Arena")
	local eye = workspace.CurrentCamera.CFrame.Position
	local gaps = {}
	for _, object in if arena then arena:GetChildren() else {} do
		if object.Name == "DoorLeaf" or object.Name == "Glass" then
			table.insert(gaps, { object, (object.Position - eye).Magnitude })
		end
	end
	table.sort(gaps, function(a, b)
		return a[2] < b[2]
	end)
	for i = 1, math.min(#gaps, 8) do
		local from = gaps[i][1].Position
		local way = (eye - from) * Vector3.new(1, 0, 1)
		way = if way.Magnitude > 0.1 then way.Unit else Vector3.zAxis
		local source = Instance.new("Part")
		source.Name = "FogLeak"
		source.Size, source.Transparency = Vector3.new(6, 0.4, 0.4), 1
		source.Anchored, source.CanCollide, source.CanQuery, source.CanTouch = true, false, false, false
		local floor = if gaps[i][1].Name == "Glass" then from.Y - 3 else from.Y - 4.6
		source.CFrame = CFrame.lookAt(Vector3.new(from.X, floor, from.Z) + way, Vector3.new(from.X, floor, from.Z) + way * 2)
		local jet = smoke(source, 7, 0.35, 4, 7)
		jet.EmissionDirection = Enum.NormalId.Front
		jet.SpreadAngle = Vector2.new(24, 5)
		jet.Drag, jet.Rate = 0.6, 16
		source.Parent = bank
		task.delay(seconds, function()
			jet.Enabled = false
		end)
		Debris:AddItem(source, seconds + 5)
	end
end

local function settle()
	if not bank then
		return
	end
	low.Rate = if foggy then 46 elseif active then 5 else 0
	veil.Rate = if foggy then 16 else 0
	local snow = active and place == "cabin"
	freeze(if foggy then 1 elseif snow then 0.4 else 0, 3)
	TweenService:Create(grade, TweenInfo.new(3), {
		TintColor = if foggy then Color3.fromRGB(196, 216, 246) elseif snow then Color3.fromRGB(228, 238, 255) else Color3.new(1, 1, 1),
		Saturation = if foggy then -0.35 else 0,
	}):Play()
end

-- Le vrai mur de brume : les murs s'effacent à quelques pas de toi
function Weather.fog(on)
	if on == foggy or not bank then
		return
	end
	foggy = on
	token += 1
	local mine = token
	settle()
	if on then
		local found = Lighting:FindFirstChildOfClass("Atmosphere")
		if found then
			air = found
			air.Parent = nil
		end
		Lighting.FogColor, Lighting.FogStart, Lighting.FogEnd = COLOR, 0, 260
		TweenService:Create(Lighting, TweenInfo.new(5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FogEnd = THICK }):Play()
		pour(9)
		return
	end
	TweenService:Create(Lighting, TweenInfo.new(4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { FogEnd = 400 }):Play()
	task.delay(4.1, function()
		if token == mine then
			Lighting.FogEnd = 100000
			if air then
				air.Parent = Lighting
				air = nil
			end
		end
	end)
end

function Weather.phase(name, map, playing)
	place, active = map, playing and (name == "CALM" or name == "BLACKOUT" or name == "HUNT")
	if not active and foggy then
		Weather.fog(false)
	end
	settle()
end

function Weather.start()
	build()
	task.spawn(function()
		local next = 0
		while true do
			local at = workspace.CurrentCamera.CFrame.Position
			local floor = if at.Y < -3 then -15 else 0
			bank.Position = Vector3.new(at.X, floor + 1.2, at.Z)
			bank.FogVeil.Position = Vector3.new(at.X, floor + 5.5, at.Z)
			if (foggy or active and place == "cabin") and os.clock() >= next then
				next = os.clock() + 3.2
				breathe()
			end
			task.wait(0.15)
		end
	end)
end

return Weather
