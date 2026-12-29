-- La dernière épreuve du procès, à l'écran (les règles sont dans src/server/Finals.luau).
-- La salle voit tout en direct : les signes de chacun, les deux aiguilles, ou le monstre qui se penche.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Creature = require(Shared:WaitForChild("Creature"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Sfx = require(Shared:WaitForChild("Sfx"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local Finals = {}

local C = Ui.Color
local COLORS = { A = C.blue, B = C.orange }
local GOLD, BLOOD = C.gold, Color3.fromRGB(214, 34, 34)
local X = { A = 0.3, B = 0.7 } -- le même côté que son socle
local random = Random.new()

local gui, t, send, look
local frame, own -- le cadre de l'épreuve ; own : { kind, side } si tu es sur un socle
local boards, dials, breaths = nil, nil, nil
local rig, lights = nil, nil
local beast = { side = nil, k = 0, jaw = 0, roarAt = 0 }

-- Les quatre signes sont dessinés : une police n'a pas toujours le caractère
local function sign(parent, index, color)
	local function bar(x, y, w, h, turn, round)
		local f = Instance.new("Frame")
		f.AnchorPoint, f.Position, f.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(x, y), UDim2.fromScale(w, h)
		f.Rotation, f.BackgroundColor3, f.BorderSizePixel, f.ZIndex = turn or 0, color, 0, parent.ZIndex + 1
		if round then
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.5, 0)
			corner.Parent = f
		end
		f.Parent = parent
		return f
	end
	if index == 1 then -- la croix
		bar(0.5, 0.5, 0.72, 0.15, 45)
		bar(0.5, 0.5, 0.72, 0.15, -45)
	elseif index == 2 then -- l'œil
		bar(0.5, 0.5, 0.7, 0.7, 0, true)
		bar(0.5, 0.5, 0.36, 0.36, 0, true).BackgroundColor3 = C.ink
	elseif index == 3 then -- la griffe
		for i = -1, 1 do
			bar(0.5 + i * 0.23, 0.5, 0.12, 0.76, 14)
		end
	else -- le cercueil
		bar(0.5, 0.5, 0.44, 0.78)
		bar(0.5, 0.38, 0.66, 0.2)
	end
end

local function cell(parent, x, y, width, color)
	local f = Instance.new("Frame")
	f.AnchorPoint, f.Position, f.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(x, y), UDim2.fromScale(width, width)
	f.SizeConstraint = Enum.SizeConstraint.RelativeXX
	f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel, f.ZIndex = C.ink, 0.15, 0, 3
	Ui.round(f, 8)
	Ui.outline(f, color, 0.2)
	f.Parent = parent
	return f
end

local function wipe()
	if frame then
		frame:ClearAllChildren()
	end
	boards, dials, breaths = nil, nil, nil
end

function Finals.stop()
	if frame then
		frame:Destroy()
		frame = nil
	end
	if rig then
		rig.model:Destroy()
		rig = nil
	end
	boards, dials, breaths, own = nil, nil, nil, nil
	Finals.holding(false)
	beast.side, beast.k, beast.jaw = nil, 0, 0
end

local function open()
	if not frame then
		frame = Instance.new("Frame")
		frame.Name = "Final"
		frame.Size, frame.BackgroundTransparency = UDim2.fromScale(1, 1), 1
		frame.Parent = gui
	end
	return frame
end

-- ===== NUIT 1 : LA SUITE =====
local function row(signs, y, size, color)
	for i, index in signs do
		sign(cell(frame, 0.5 + (i - (#signs + 1) / 2) * size * 1.25, y, size, color), index, color)
	end
end

-- Deux rangées vides, une par suspect : elles se remplissent sous les yeux de tous
local function memoryBoards(length)
	wipe()
	boards = { A = {}, B = {} }
	for side, x in X do
		for i = 1, length do
			boards[side][i] = cell(frame, x + (i - (length + 1) / 2) * 0.052, 0.29, 0.044, COLORS[side])
		end
	end
end

-- ===== NUIT 2 : L'AIGUILLE =====
local function needleDials()
	wipe()
	dials = {}
	for side, x in X do
		local plate = Instance.new("Frame")
		plate.AnchorPoint, plate.Position, plate.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(x, 0.3), UDim2.fromScale(0.3, 0.075)
		plate.BackgroundColor3, plate.BackgroundTransparency, plate.BorderSizePixel, plate.ZIndex = C.ink, 0.1, 0, 3
		Ui.round(plate, 8)
		Ui.outline(plate, COLORS[side], 0.1)
		plate.Parent = frame
		local red = Config.Needle.Red
		for _, zone in { { 0, (1 - red) / 2, BLOOD }, { (1 - red) / 2, red, Color3.fromRGB(46, 120, 66) }, { (1 + red) / 2, (1 - red) / 2, BLOOD } } do
			local f = Instance.new("Frame")
			f.Position, f.Size = UDim2.fromScale(0.02 + zone[1] * 0.96, 0.2), UDim2.fromScale(zone[2] * 0.96, 0.6)
			f.BackgroundColor3, f.BorderSizePixel, f.ZIndex = zone[3], 0, 4
			f.Parent = plate
		end
		local needle = Instance.new("Frame")
		needle.AnchorPoint, needle.Position, needle.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(0, 6, 1.25, 0)
		needle.BackgroundColor3, needle.BorderSizePixel, needle.ZIndex = C.paper, 0, 6
		needle.Parent = plate
		dials[side] = { plate = plate, needle = needle, value = 0, shown = 0 }
	end
end

-- ===== NUIT 3 : LE SOUFFLE =====
local function breathLabels()
	wipe()
	breaths = {}
	for side, x in X do
		breaths[side] = Ui.label(frame, UDim2.fromScale(x, 0.27), UDim2.fromScale(0.26, 0.05), 24, C.ink)
		breaths[side].Text = side .. " · " .. t("final.breath.free")
	end
end

local function summon(spots)
	if rig then
		return
	end
	rig = Creature.build(look())
	rig.model.Name = "TrialBeast"
	Creature.scale(rig, 1.12)
	lights = {}
	for i, tone in { { Color3.fromRGB(255, 214, 176), 9, 1.6 }, { Color3.fromRGB(255, 40, 26), 15, 3 } } do
		local holder = Instance.new("Part")
		holder.Size, holder.Transparency = Vector3.one * 0.1, 1
		holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch = true, false, false, false
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = tone[1], tone[2], tone[3]
		light.Parent = holder
		holder.Parent = rig.model
		lights[i] = holder
	end
	beast.spots = spots
	beast.at = (spots.A + spots.B) * 0.5 + Vector3.new(0, 0, -8)
	rig.model.Parent = workspace.CurrentCamera
	Sfx.howl(lights[1], 0.8)
end

-- Au fond, entre les deux, il balance la tête. Puis il fond sur l'un d'eux, et son museau descend sur son épaule.
local function prowl(dt)
	local spots = beast.spots
	local middle = (spots.A + spots.B) * 0.5
	local floor = middle.Y - 5
	local now = os.clock()
	local goal, face = Vector3.new(middle.X + math.sin(now * 0.7) * 2.4, floor, middle.Z - 8), middle + Vector3.new(math.sin(now * 1.3) * 5, 0, 12)
	if beast.side then
		local spot = spots[beast.side]
		goal, face = Vector3.new(spot.X, floor, spot.Z - 4.2), Vector3.new(spot.X, floor, spot.Z + 10)
	end
	beast.k += ((if beast.side then 1 else 0) - beast.k) * math.min(1, dt * 4)
	beast.at += (Vector3.new(goal.X, floor, goal.Z) - Vector3.new(beast.at.X, floor, beast.at.Z)) * math.min(1, dt * 3.4)
	beast.at = Vector3.new(beast.at.X, floor, beast.at.Z)
	if now > (beast.twitch or 0) then
		beast.twitch, beast.tilt = now + random:NextNumber(0.08, 0.35), random:NextNumber(-0.45, 0.45)
	end
	local roar = math.clamp((beast.roarAt - now) / 0.9, 0, 1)
	local shake = random:NextNumber(-0.12, 0.12) * roar
	local ground = CFrame.lookAt(beast.at, Vector3.new(face.X, floor, face.Z)) + Vector3.new(shake, 0, 0)
	local mouth = Creature.pose(rig, ground, now * 2, 0.1 + 0.75 * beast.k, 0.15 + 0.35 * beast.k, beast.tilt or 0, 0.2 + 0.2 * beast.k + 0.8 * roar)
	lights[1].Position = mouth + Vector3.new(0.6, -0.8, 2.2)
	lights[2].Position = beast.at + Vector3.new(0, 7, -3)
end

-- ===== Les commandes de celui qui est sur le socle =====
local function press(value)
	send(value)
end

local holding, heldAt = false, 0
local function hold(on)
	if not own or own.kind ~= "breath" or on == holding then
		return
	end
	holding = on
	if on then
		heldAt = os.clock()
		send("hold")
	else -- le serveur ignore deux messages trop proches : on laisse passer un dixième
		local wait = math.max(0, 0.13 - (os.clock() - heldAt))
		task.delay(wait, function()
			if not holding then
				send("breathe")
			end
		end)
	end
end

function Finals.holding(on)
	holding = on
end

local function controls()
	if not own then
		return
	end
	local color = COLORS[own.side]
	if own.kind == "memory" then
		for i = 1, Config.Memory.Signs do
			local b = Ui.button(frame, "", color, function()
				press(i)
			end)
			b.AnchorPoint, b.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5 + (i - 2.5) * 0.1, 0.74)
			b.Size, b.SizeConstraint, b.ZIndex = UDim2.fromScale(0.085, 0.085), Enum.SizeConstraint.RelativeXX, 5
			sign(b, i, C.paper)
			local key = Ui.label(b, UDim2.fromScale(0.86, 0.02), UDim2.fromScale(0.24, 0.24), 16)
			key.Text, key.ZIndex = tostring(i), 7
		end
	elseif own.kind == "needle" then
		for i, way in { "left", "right" } do
			local b = Ui.button(frame, if way == "left" then "<" else ">", color, function()
				press(way)
			end)
			b.AnchorPoint, b.Position, b.Size, b.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5 + (i - 1.5) * 0.24, 0.74), UDim2.fromScale(0.2, 0.13), 5
		end
	else
		local b = Ui.button(frame, t("final.breath.btn"), color, function() end)
		b.AnchorPoint, b.Position, b.Size, b.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.75), UDim2.fromScale(0.36, 0.12), 5
		b.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				hold(true)
			end
		end)
		-- Le doigt peut glisser hors du bouton : c'est la fin du geste qui compte, où qu'il soit (voir InputEnded)
	end
end

local SIGN_KEYS = {
	[Enum.KeyCode.One] = 1, [Enum.KeyCode.KeypadOne] = 1, [Enum.KeyCode.ButtonX] = 1,
	[Enum.KeyCode.Two] = 2, [Enum.KeyCode.KeypadTwo] = 2, [Enum.KeyCode.ButtonY] = 2,
	[Enum.KeyCode.Three] = 3, [Enum.KeyCode.KeypadThree] = 3, [Enum.KeyCode.ButtonB] = 3,
	[Enum.KeyCode.Four] = 4, [Enum.KeyCode.KeypadFour] = 4, [Enum.KeyCode.ButtonA] = 4,
}
local WAYS = {
	[Enum.KeyCode.Left] = "left", [Enum.KeyCode.Q] = "left", [Enum.KeyCode.A] = "left", [Enum.KeyCode.DPadLeft] = "left",
	[Enum.KeyCode.Right] = "right", [Enum.KeyCode.D] = "right", [Enum.KeyCode.DPadRight] = "right",
}
local HOLDS = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.ButtonA] = true }

-- ===== Ce que le serveur annonce =====
local STEPS = {}
function STEPS.show(data)
	wipe()
	row(data.signs, 0.36, 0.075, GOLD)
	Sfx.play(Sounds.Haunt.knock, 2)
	local mine = frame
	task.delay(data.seconds, function() -- le Double la perd avant tout le monde
		if frame == mine and not boards then
			memoryBoards(#data.signs)
		end
	end)
	Finals.length = #data.signs
end
function STEPS.input(data)
	own = { kind = data.kind, side = data.side }
	if data.kind == "memory" then
		memoryBoards(Finals.length or 3)
	elseif data.kind == "needle" then
		needleDials()
	else
		breathLabels()
	end
	controls()
end
function STEPS.pick(data)
	if not boards then
		memoryBoards(Finals.length or 3)
	end
	local at = (boards :: any)[data.side][data.n]
	if at then
		sign(at, data.sign, C.paper)
		Sfx.play(Sounds.Game.tick, 1.4)
	end
end
function STEPS.result(data)
	own = nil
	for _, child in frame:GetChildren() do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	local title = Ui.label(frame, UDim2.fromScale(0.5, 0.42), UDim2.fromScale(0.4, 0.05), 24, C.ink)
	title.Text = t("final.result")
	row(data.signs, 0.55, 0.06, GOLD)
	Sfx.play(Sounds.Monster.bone, 2.4)
end
function STEPS.needle(data)
	if not dials then
		needleDials()
	end
	for side, dial in dials :: any do
		dial.value = data[side]
	end
	if data.kick then
		Sfx.play(Sounds.Haunt.knock, 1.6, nil, 1.3)
	end
end
function STEPS.hold(data)
	if not breaths then
		breathLabels()
	end
	local label = (breaths :: any)[data.side]
	label.Text = data.side .. " · " .. t(if data.on then "final.breath.hold" else "final.breath.free")
	label.BackgroundColor3 = if data.on then COLORS[data.side] else C.ink
	if not data.on and own and own.side == data.side then
		holding = false -- à bout d'air
	end
end
function STEPS.visit(data)
	if not breaths then
		breathLabels()
	end
	beast.side = data.side
	Sfx.play(Sounds.Haunt.run, 2.4, nil, 0.6, 3)
	Sfx.play(Sounds.Haunt.growl, 2.2, nil, 0.75)
end
function STEPS.smelled(data)
	local side = data.side
	if data.caught then
		beast.roarAt = os.clock() + 1.1
		Sfx.roar(0.75, 1)
		task.delay(1.1, Sfx.cut, 0.3)
	end
	local note = Ui.label(frame, UDim2.fromScale(0.5, 0.36), UDim2.fromScale(0.34, 0.06), 30, if data.caught then BLOOD else C.ink)
	note.Text = t(if data.caught then { k = "final.breath.caught", side = side } else "final.breath.safe")
	task.delay(1.1, function()
		note:Destroy()
		beast.side = nil
	end)
end

-- Le monstre entre dès l'annonce de l'épreuve, avant le premier danger
function Finals.enter(spots)
	open()
	breathLabels()
	summon(spots)
end

function Finals.update(data)
	if data.step == "over" then
		Finals.stop()
		return
	elseif data.step == "enter" then
		Finals.enter(data.spots)
		return
	end
	local step = STEPS[data.step]
	if not step then
		return
	end
	open()
	step(data)
end

function Finals.start(parent, translate, fire, monster)
	gui, t, send, look = parent, translate, fire, monster
	UserInputService.InputBegan:Connect(function(input)
		if not own or UserInputService:GetFocusedTextBox() then
			return
		end
		if own.kind == "memory" and SIGN_KEYS[input.KeyCode] then
			press(SIGN_KEYS[input.KeyCode])
		elseif own.kind == "needle" and WAYS[input.KeyCode] then
			press(WAYS[input.KeyCode])
		elseif own.kind == "breath" and HOLDS[input.KeyCode] then
			hold(true)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if HOLDS[input.KeyCode] or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			hold(false)
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		if dials then
			for _, dial in dials :: any do -- le serveur parle dix fois par seconde : entre deux, elle glisse
				dial.shown += (dial.value - dial.shown) * math.min(1, dt * 16)
				local x = dial.shown + random:NextNumber(-0.008, 0.008)
				dial.needle.Position = UDim2.fromScale(0.5 + x * 0.48, 0.5)
				dial.plate.BackgroundColor3 = if math.abs(dial.value) > Config.Needle.Red then BLOOD else C.ink
			end
		end
		if rig then
			prowl(dt)
		end
	end)
end

return Finals
