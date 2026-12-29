-- La dernière épreuve du procès, à l'écran (les règles sont dans src/server/Finals.luau).
-- Aucune jauge : la salle regarde les corps des deux suspects, et ce qui se tient derrière eux.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Creature = require(Shared:WaitForChild("Creature"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Sfx = require(Shared:WaitForChild("Sfx"))
local Music = require(script.Parent:WaitForChild("Music"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local Finals = {}

local C = Ui.Color
local COLORS = { A = C.blue, B = C.orange }
local BLOOD = Color3.fromRGB(214, 34, 34)
local X = { A = 0.3, B = 0.7 } -- le même côté que son socle
local random = Random.new()
local mode = nil -- l'épreuve en cours

local gui, t, send, look
local frame, own -- le cadre de l'épreuve ; own : { kind, side } si tu es sur un socle
local breaths, veil, prompt = nil, nil, nil
local bodies = {} -- A, B -> { joints, want, now }
local rig, lights = nil, nil
local quiet = false -- la musique est coupée
local beast = { side = nil, k = 0, jaw = 0, roarAt = 0 }

local function wipe()
	if frame then
		frame:ClearAllChildren()
	end
	breaths, veil, prompt = nil, nil, nil
end

-- Les articulations qu'on tord : les anciennes (Motor6D) comme les nouvelles (AnimationConstraint)
local function joints(model)
	local found = {}
	for _, object in if model then model:GetDescendants() else {} do
		if (object:IsA("Motor6D") or object:IsA("AnimationConstraint")) and (object.Name == "Neck" or object.Name == "Waist" or string.find(object.Name, "Shoulder")) then
			found[object.Name] = object
		end
	end
	return found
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
	for _, body in bodies do -- personne ne reste tordu
		for _, joint in body.joints do
			joint.Transform = CFrame.identity
		end
	end
	if quiet then
		quiet = false
		Music.duck(false)
	end
	bodies = {}
	breaths, veil, prompt, own = nil, nil, nil, nil
	Finals.holding(false)
	beast.side, beast.k, beast.jaw, beast.stage, beast.leap, beast.behind = nil, 0, 0, nil, nil, nil
end

-- Un corps, une image. Nuit 1 : la tête part dans le dos. Nuit 2 : tout le buste est vrillé.
local function twist(body, dt)
	body.now += (body.want - body.now) * math.min(1, dt * (body.rate or 9))
	local v, k, j = body.now, math.abs(body.now), body.joints
	if mode == "stare" then
		local shiver = random:NextNumber(-0.03, 0.03) * k
		if j.Neck then
			j.Neck.Transform = CFrame.Angles(-0.12 * k, v * 2.7 + shiver, 0.35 * v)
		end
		if j.Waist then
			j.Waist.Transform = CFrame.Angles(0, v * 0.35, -0.1 * v)
		end
	elseif mode == "dark" then
		local s = body.hand
		if j.Waist then
			j.Waist.Transform = CFrame.Angles(-0.35 * k, s * 1.5 * k, s * 0.55 * k)
		end
		if j.Neck then
			j.Neck.Transform = CFrame.Angles(0.5 * k, s * 1.3 * k, -s * 0.9 * k)
		end
		if j.LeftShoulder then
			j.LeftShoulder.Transform = CFrame.Angles(2.6 * k, 0, -0.7 * k)
		end
		if j.RightShoulder then
			j.RightShoulder.Transform = CFrame.Angles(-1.5 * k, 0.6 * k, 0.5 * k)
		end
	end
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

-- ===== NUIT 2 : LE NOIR =====
-- Noir complet, plein écran : même la barre du haut disparaît
local function darken(on)
	if on and not veil then
		veil = Instance.new("Frame")
		veil.Position, veil.Size = UDim2.new(0, -100, 0, -200), UDim2.new(1, 200, 1, 400)
		veil.BackgroundColor3, veil.BorderSizePixel, veil.ZIndex = Color3.new(), 0, 2
		veil.Parent = frame
	elseif not on and veil then
		veil:Destroy()
		veil = nil
	end
end

-- ===== LE SON =====
-- Une seule règle : on l'entend venir, puis on n'entend plus rien, puis il crie. Le cri n'arrive qu'à la fin.
local function silence(on)
	if quiet ~= on then
		quiet = on
		Music.duck(on)
	end
end

-- Ses pas viennent de là où il est : plus il est près, plus ils sont forts
local function stomps(count, gap, first)
	local mine = rig
	for i = 0, count - 1 do
		task.delay((first or 0) + i * gap, function()
			if rig and rig == mine and not beast.leap then
				Sfx.play(Sounds.Haunt.stomp, 4, lights[2], random:NextNumber(0.82, 0.95), 5)
				Sfx.play(Sounds.Haunt.creak, 2, lights[2], random:NextNumber(0.6, 0.75), 5)
			end
		end)
	end
end

local function growl(after, volume)
	local mine = rig
	task.delay(after, function()
		if rig and rig == mine and not beast.leap then
			Sfx.play(Sounds.Haunt.breath, volume, lights[2], random:NextNumber(0.55, 0.68), 9)
		end
	end)
end

-- Il se jette sur la caméra, et le noir retombe avant que le cri ne retombe
local function pounce()
	local mine = rig
	beast.leap, beast.roarAt = os.clock(), os.clock() + 0.9
	Sfx.roar(1.15, 1)
	task.delay(0.95, Sfx.cut, 0.2)
	task.delay(0.8, function()
		if frame and rig == mine and beast.leap then
			darken(true)
		end
	end)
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
	stomps(4, 0.75, 0.2) -- il entre : des pas, pas de cri
	growl(3.2, 2.6)
end

-- Au fond, entre les deux, il balance la tête. Puis il fond sur l'un d'eux, et son museau descend sur son épaule.
local function prowl(dt)
	local spots = beast.spots
	local middle = (spots.A + spots.B) * 0.5
	local floor = middle.Y - 5
	local now = os.clock()
	local goal, face = Vector3.new(middle.X + math.sin(now * 0.7) * 2.4, floor, middle.Z - 8), middle + Vector3.new(math.sin(now * 1.3) * 5, 0, 12)
	if mode == "stare" then -- derrière l'un, puis derrière l'autre : il ne désigne personne
		local side = if math.floor(now / 2.6) % 2 == 0 then "A" else "B"
		goal, face = Vector3.new(spots[side].X, floor, middle.Z - 5.5), Vector3.new(spots[side].X, floor, middle.Z + 10)
		if beast.behind ~= side then -- il change d'épaule : on l'entend passer dans leur dos
			beast.behind = side
			stomps(2, 0.55)
			if random:NextNumber() < 0.4 then
				growl(1.2, 2.2)
			end
		end
	elseif beast.stage then -- le noir : il ne bouge jamais sous tes yeux. À chaque lumière, il est plus près.
		goal, face = Vector3.new(middle.X, floor, middle.Z - 11 + 13 * beast.stage), Vector3.new(middle.X, floor, middle.Z + 30)
		beast.at = goal
	end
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
	if beast.leap == nil and beast.stage then
		local still = Creature.pose(rig, ground, 0, 0.25, 0.2, 0.35, 0.3)
		lights[1].Position = still + Vector3.new(0.6, -0.8, 2.2)
		lights[2].Position = beast.at + Vector3.new(0, 7, -3)
		return
	elseif beast.leap then -- la dernière lumière : il se jette sur la caméra
		local k = math.clamp((now - beast.leap) / 0.16, 0, 1)
		local eye = workspace.CurrentCamera.CFrame
		local flat = CFrame.lookAt(beast.at, beast.at + Vector3.new(0, 0, 1))
		-- Son visage arrive pile devant l'objectif, à sa hauteur
		local reach = eye.Position + eye.LookVector * 3 - Creature.pose(rig, flat, 0, 0.3, 0.9, 0, 1)
		local snout = Creature.pose(rig, flat + reach * k + Vector3.new(shake, shake, 0), 0, 0.3, 0.9, (beast.tilt or 0) * 0.4, 0.5 + 0.6 * roar)
		lights[1].Position = snout + Vector3.new(0.6, 0.4, 2)
		lights[2].Position = snout + Vector3.new(0, 2, -3)
		return
	end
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
	if own.kind ~= "breath" then
		for i, way in { "left", "right" } do
			local b = Ui.button(frame, if way == "left" then "<" else ">", color, function()
				press(way)
			end)
			b.AnchorPoint, b.Position, b.Size, b.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5 + (i - 1.5) * 0.24, 0.78), UDim2.fromScale(0.2, 0.13), 5
		end
		prompt = Ui.label(frame, UDim2.fromScale(0.5, 0.64), UDim2.fromScale(0.3, 0.08), 40)
		prompt.ZIndex, prompt.Text = 5, if own.kind == "stare" then t("final.stare.hold") else ""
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

local WAYS = {
	[Enum.KeyCode.Left] = "left", [Enum.KeyCode.Q] = "left", [Enum.KeyCode.A] = "left", [Enum.KeyCode.DPadLeft] = "left",
	[Enum.KeyCode.Right] = "right", [Enum.KeyCode.D] = "right", [Enum.KeyCode.DPadRight] = "right",
}
local HOLDS = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.ButtonA] = true }

-- ===== Ce que le serveur annonce =====
local STEPS = {}
function STEPS.input(data)
	own = { kind = data.kind, side = data.side }
	if data.kind == "breath" then
		breathLabels()
	else
		wipe()
	end
	controls()
end
-- Nuit 1 : où en sont les deux têtes
function STEPS.gaze(data)
	mode = "stare"
	for side, body in bodies do
		local before = math.abs(body.want)
		body.want, body.rate = data[side], 11
		local now = math.abs(body.want)
		if now > Config.Stare.Red and before <= Config.Stare.Red then -- l'os lâche
			Sfx.play(Sounds.Monster.bone, 3, nil, 0.9, 2)
		elseif now - before > 0.15 then
			Sfx.play(Sounds.Monster.bone, 1.3, nil, 1.3, 2)
		end
	end
end
-- Nuit 2 : la lumière s'éteint
function STEPS.dark(data)
	mode = "dark"
	darken(true)
	silence(true)
	Sfx.play(Sounds.Haunt.thud, 2.6, nil, 0.8, 3)
	beast.stage = (data.turn - 1) / (Config.Dark.Turns - 1)
	-- Il marche dans le noir, de plus en plus vite. La dernière fois : plus un bruit.
	if data.turn < Config.Dark.Turns then
		stomps(1 + data.turn, 0.95 - 0.2 * data.turn, 0.7)
		if data.turn > 1 then
			growl(2.3, 2.6)
		end
	end
	for _, body in bodies do -- personne ne le voit : les corps se vrillent
		body.want, body.now, body.hand = 1, 1, if random:NextNumber() < 0.5 then 1 else -1
	end
end
function STEPS.bone(data)
	if not own then
		own = { kind = "dark", side = data.side }
		controls()
	end
	if prompt then
		prompt.Text = if data.way then (if data.way == "left" then "<<<   " else "") .. t({ k = "final.dark.left", n = data.left }) .. (if data.way == "right" then "   >>>" else "") else t("final.dark.done")
	end
end
function STEPS.crack()
	Sfx.play(Sounds.Monster.bone, 2.2, nil, random:NextNumber(0.8, 1.25), 2)
end
-- Elle revient : ce qui est encore tordu reste tordu sous les yeux de tous
function STEPS.lit(data)
	mode = "dark"
	for side, body in bodies do
		body.want, body.now = data[side], data[side]
	end
	darken(false)
	if prompt then
		prompt.Text = ""
	end
	if not data.last then -- la dernière lumière revient en silence
		Sfx.play(Sounds.Dread.boom, 0.9 + (beast.stage or 0), nil, 0.8, 5)
	end
	if data.last then
		task.delay(data.seconds - 0.95, function()
			if rig and mode == "dark" then
				pounce()
			end
		end)
	end
end
-- Nuit 1, la fin : le noir, une demi-seconde de vide, et il est sur toi
function STEPS.lunge()
	local mine = rig
	silence(true)
	darken(true)
	Sfx.play(Sounds.Haunt.thud, 2.6, nil, 0.8, 3)
	task.delay(0.75, function()
		if rig and rig == mine and frame then
			darken(false)
			pounce()
		end
	end)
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
	silence(true)
	stomps(3, 0.3)
	growl(1, 3)
end
function STEPS.smelled(data)
	local side = data.side
	if data.caught then
		beast.roarAt = os.clock() + 1.1
		Sfx.roar(1.15, 1)
		task.delay(1.1, Sfx.cut, 0.3)
	end
	local note = Ui.label(frame, UDim2.fromScale(0.5, 0.36), UDim2.fromScale(0.34, 0.06), 30, if data.caught then BLOOD else C.ink)
	note.Text = t(if data.caught then { k = "final.breath.caught", side = side } else "final.breath.safe")
	task.delay(1.1, function()
		note:Destroy()
		beast.side = nil
		if frame then
			silence(false) -- il s'éloigne, la musique revient, plus haute
			stomps(2, 0.5)
		end
	end)
end

-- Le monstre entre dès l'annonce de l'épreuve, avant le premier danger. models : les corps des deux suspects.
function Finals.enter(spots, models)
	open()
	mode = nil
	bodies = {}
	for side, model in models or {} do
		bodies[side] = { joints = joints(model), want = 0, now = 0, hand = 1 }
	end
	summon(spots)
end

function Finals.update(data)
	if data.step == "over" then
		Finals.stop()
		return
	elseif data.step == "enter" then
		Finals.enter(data.spots, data.models)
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
		if own.kind ~= "breath" and WAYS[input.KeyCode] then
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
	-- PreSimulation : après les animations de Roblox, sinon elles remettent la tête en place
	RunService.PreSimulation:Connect(function(dt)
		if mode then
			for _, body in bodies do
				twist(body, dt)
			end
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		if rig then
			prowl(dt)
		end
	end)
end

return Finals
