-- Les neuf missions sont de vrais mini-jeux à l'écran. Pendant que tu joues,
-- la partie continue autour de toi : tu ne vois plus qui approche.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local Sounds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sounds"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local MiniGames = {}

local random = Random.new()
local rgb = Color3.fromRGB
local INK, STEEL, WHITE = rgb(16, 14, 20), rgb(58, 56, 68), rgb(238, 232, 220)
local GOOD, BAD, GOLD = rgb(58, 168, 92), rgb(186, 44, 48), rgb(236, 180, 60)

local function click(name, speed)
	local list = Sounds.Game[name]
	local sound = Instance.new("Sound")
	sound.SoundId = list[random:NextInteger(1, #list)]
	sound.Volume = 0.8
	sound.PlaybackSpeed = speed or 1
	sound.Parent = SoundService
	sound:Play()
	Debris:AddItem(sound, 3)
end

local function round(object, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(radius, 0)
	corner.Parent = object
end

local function place(object, x, y, w, h)
	object.Position = UDim2.fromScale(x, y)
	object.Size = UDim2.fromScale(w, h)
end

local function frame(parent, x, y, w, h, color)
	local f = Instance.new("Frame")
	place(f, x, y, w, h)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function write(object, text, size)
	object.Font = Enum.Font.GothamBold
	object.TextColor3 = WHITE
	object.TextScaled = true
	object.Text = text
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size or 34
	limit.Parent = object
end

local function text(parent, value, x, y, w, h, size)
	local t = Instance.new("TextLabel")
	place(t, x, y, w, h)
	t.BackgroundTransparency = 1
	write(t, value, size)
	t.Parent = parent
	return t
end

local function button(parent, value, x, y, w, h, color, callback)
	local b = Instance.new("TextButton")
	place(b, x, y, w, h)
	b.BackgroundColor3 = color or STEEL
	b.BorderSizePixel = 0
	write(b, value)
	round(b, 0.15)
	b.Parent = parent
	b.Activated:Connect(callback)
	return b
end

-- Vrai tant que le bouton est maintenu (souris, doigt, manette)
local function holdable(b)
	local state = { down = false }
	b.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.ButtonA then
			state.down = true
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					state.down = false
				end
			end)
		end
	end)
	return state
end

local function shuffled(count)
	local list = {}
	for i = 1, count do
		table.insert(list, random:NextInteger(1, i), i)
	end
	return list
end

-- Chaque jeu reçoit : body (la zone de jeu), win(), t(clé), every(fonction appelée à chaque image)
local GAMES = {}

-- Un code à trois chiffres ; chaque essai dit « plus haut » ou « plus bas »
function GAMES.safe(body, win, t)
	local code, digits, shows, hints, tries = {}, { 5, 5, 5 }, {}, {}, 0
	local info = text(body, "", 0.1, 0.72, 0.4, 0.2, 24)
	local function reset()
		tries = 5
		for i = 1, 3 do
			code[i] = random:NextInteger(0, 9)
		end
	end
	reset()
	for i = 1, 3 do
		local x = 0.14 + (i - 1) * 0.26
		local function turn(by)
			return function()
				digits[i] = (digits[i] + by) % 10
				shows[i].Text = tostring(digits[i])
				click("tick")
			end
		end
		button(body, "▲", x, 0, 0.2, 0.17, STEEL, turn(1))
		local back = frame(body, x, 0.19, 0.2, 0.26, rgb(8, 8, 10))
		round(back, 0.1)
		shows[i] = text(back, "5", 0, 0, 1, 1, 60)
		button(body, "▼", x, 0.47, 0.2, 0.17, STEEL, turn(-1))
		hints[i] = text(body, "", x + 0.2, 0.22, 0.06, 0.2, 40)
	end
	info.Text = t({ k = "game.tries", n = tries })
	button(body, t("game.try"), 0.55, 0.74, 0.32, 0.2, GOLD, function()
		local right = 0
		for i = 1, 3 do
			local same = digits[i] == code[i]
			right += if same then 1 else 0
			hints[i].Text = if same then "✅" elseif digits[i] < code[i] then "↑" else "↓"
			hints[i].TextColor3 = if same then GOOD else GOLD
		end
		if right == 3 then
			win()
			return
		end
		click("wrong")
		tries -= 1
		if tries == 0 then -- le mécanisme se brouille : nouveau code
			reset()
			for i = 1, 3 do
				hints[i].Text = ""
			end
		end
		info.Text = t({ k = "game.tries", n = tries })
	end)
end

-- Trouver trois stations, et rester dessus malgré la dérive
function GAMES.radio(body, win, t, every)
	local at, goal, locked, found = 0.5, random:NextNumber(0.05, 0.3), 0, 0
	local dial = frame(body, 0.05, 0.42, 0.9, 0.14, rgb(150, 126, 86))
	for i = 0, 20 do
		frame(dial, i / 20, 0, 0.004, if i % 5 == 0 then 0.8 else 0.4, INK)
	end
	local needle = frame(dial, 0.5, -0.3, 0.008, 1.6, BAD)
	local bars = {}
	for i = 1, 10 do
		bars[i] = frame(body, 0.2 + (i - 1) * 0.06, 0.3 - i * 0.026, 0.045, 0.04 + i * 0.026, STEEL)
	end
	local info = text(body, "0/3", 0.4, 0.6, 0.2, 0.14)
	local left = holdable(button(body, "◀", 0.08, 0.72, 0.3, 0.24, STEEL, function() end))
	local right = holdable(button(body, "▶", 0.62, 0.72, 0.3, 0.24, STEEL, function() end))
	every(function(dt)
		at += ((if right.down then 1 else 0) - (if left.down then 1 else 0)) * 0.22 * dt
		at = math.clamp(at + math.sin(os.clock() * 0.9) * 0.012 * dt, 0, 1)
		needle.Position = UDim2.fromScale(at, -0.3)
		local signal = math.clamp(1 - math.abs(at - goal) / 0.3, 0, 1) ^ 2
		for i, bar in bars do
			bar.BackgroundColor3 = if signal * 10 + random:NextNumber(-0.6, 0.6) >= i then (if signal > 0.8 then GOOD else GOLD) else STEEL
		end
		locked = if signal > 0.8 then locked + dt else 0
		if locked > 1.4 then
			locked, found = 0, found + 1
			info.Text = found .. "/3"
			click("good", 1 + found * 0.1)
			goal = (goal + random:NextNumber(0.35, 0.65)) % 1
			if found == 3 then
				win()
			end
		end
	end)
end

-- Garder l'aiguille dans le vert : maintenir pour monter, lâcher pour descendre
function GAMES.valve(body, win, t, every)
	local at, speed, center, done = 0.2, 0, 0.5, 0
	local gauge = frame(body, 0.05, 0.12, 0.9, 0.24, rgb(8, 8, 10))
	local zone = frame(gauge, 0.38, 0, 0.24, 1, GOOD)
	local needle = frame(gauge, 0.2, -0.1, 0.015, 1.2, WHITE)
	local track = frame(body, 0.05, 0.42, 0.9, 0.06, STEEL)
	local fill = frame(track, 0, 0, 0, 1, GOLD)
	local hold = holdable(button(body, t("game.hold"), 0.25, 0.58, 0.5, 0.34, BAD, function() end))
	every(function(dt)
		speed = math.clamp(speed + (if hold.down then 1.5 else -1.2) * dt, -0.7, 0.7)
		at += speed * dt
		if at <= 0 or at >= 1 then
			at, speed = math.clamp(at, 0, 1), 0
		end
		center = 0.5 + math.sin(os.clock() * 0.8) * 0.3
		zone.Position = UDim2.fromScale(center - 0.12, 0)
		needle.Position = UDim2.fromScale(at, -0.1)
		done = math.clamp(done + (if math.abs(at - center) < 0.12 then dt else -dt * 0.5), 0, 5)
		fill.Size = UDim2.fromScale(done / 5, 1)
		if done >= 5 then
			win()
		end
	end)
end

-- Une voix dicte un numéro : le retenir, puis le composer
function GAMES.phone(body, win, t)
	local number, typed, ready = "", "", false
	local screen = text(body, "", 0.1, 0, 0.8, 0.22, 56)
	local function ring()
		number, typed, ready = "", "", false
		for _ = 1, 6 do
			number ..= tostring(random:NextInteger(0, 9))
		end
		screen.TextColor3 = GOLD
		screen.Text = number
		task.delay(3, function()
			ready = true
			screen.TextColor3 = WHITE
			screen.Text = "______"
		end)
	end
	ring()
	for i = 0, 9 do
		local digit = (i + 1) % 10
		button(body, tostring(digit), 0.1 + (i % 5) * 0.165, 0.32 + math.floor(i / 5) * 0.34, 0.145, 0.28, STEEL, function()
			if not ready then
				return
			end
			click("tick", 0.8 + digit * 0.06)
			typed ..= tostring(digit)
			screen.Text = typed .. string.rep("_", 6 - #typed)
			if typed ~= string.sub(number, 1, #typed) then
				click("wrong")
				ring()
			elseif #typed == 6 then
				ready = false
				win()
			end
		end)
	end
end

-- Rejouer la mélodie, de plus en plus longue
function GAMES.musicbox(body, win, t)
	local tune, step, level, listening = {}, 1, 0, false
	local pads = {}
	local COLORS = { rgb(150, 50, 60), rgb(50, 90, 150), rgb(160, 130, 50), rgb(60, 120, 80) }
	local info = text(body, "0/3", 0.4, 0.84, 0.2, 0.14)
	local function light(i)
		pads[i].BackgroundColor3 = WHITE
		click("note", 0.7 + i * 0.2)
		task.wait(0.32)
		pads[i].BackgroundColor3 = COLORS[i]
		task.wait(0.12)
	end
	local function demo()
		listening, step = false, 1
		tune = {}
		for i = 1, 3 + level do
			tune[i] = random:NextInteger(1, 4)
		end
		task.spawn(function()
			task.wait(0.7)
			for _, i in tune do
				light(i)
			end
			listening = true
		end)
	end
	for i = 1, 4 do
		pads[i] = button(body, tostring(i), 0.05 + (i - 1) * 0.23, 0.1, 0.21, 0.66, COLORS[i], function()
			if not listening then
				return
			end
			click("note", 0.7 + i * 0.2)
			if tune[step] ~= i then
				click("wrong")
				demo()
				return
			end
			step += 1
			if step > #tune then
				level += 1
				info.Text = level .. "/3"
				if level == 3 then
					listening = false
					win()
				else
					demo()
				end
			end
		end)
	end
	demo()
end

-- Un seul reflet ne te copie pas : le trouver avant qu'il ne bouge
function GAMES.mirror(body, win, t, every)
	local PAIRS = { { "😶", "😐" }, { "👁", "👀" }, { "🙂", "🙃" }, { "😑", "😐" }, { "😨", "😰" } }
	local found, left, cells, odd = 0, 0, {}, 1
	local bar = frame(body, 0.05, 0.94, 0.9, 0.04, GOLD)
	local function deal()
		local pair = PAIRS[random:NextInteger(1, #PAIRS)]
		odd, left = random:NextInteger(1, 15), 7
		for i, cell in cells do
			cell.Text = if i == odd then pair[2] else pair[1]
		end
	end
	for i = 1, 15 do
		cells[i] = button(body, "", 0.05 + ((i - 1) % 5) * 0.18, math.floor((i - 1) / 5) * 0.31, 0.165, 0.28, rgb(70, 82, 92), function()
			if i == odd then
				found += 1
				click("good", 1 + found * 0.1)
				if found == 3 then
					win()
					return
				end
			else
				click("wrong")
			end
			deal()
		end)
	end
	deal()
	every(function(dt)
		left -= dt
		bar.Size = UDim2.fromScale(0.9 * math.clamp(left / 7, 0, 1), 0.04)
		if left <= 0 then
			click("wrong")
			deal()
		end
	end)
end

-- Relier chaque fil à sa borne ; une erreur fait tout sauter
function GAMES.breaker(body, win, t)
	local COLORS = { rgb(200, 50, 50), rgb(50, 110, 210), rgb(225, 185, 50), rgb(60, 170, 90), rgb(160, 80, 190) }
	local SIGNS = { "▲", "●", "■", "◆", "✚" }
	local chosen, done, starts, ends, wires = nil, 0, {}, {}, {}
	local function reset()
		chosen, done = nil, 0
		for _, wire in wires do
			wire:Destroy()
		end
		wires = {}
		for i = 1, 5 do
			starts[i].BackgroundTransparency, ends[i].BackgroundTransparency = 0, 0
		end
	end
	local leftOrder, rightOrder = shuffled(5), shuffled(5)
	for row = 1, 5 do
		local y = (row - 1) * 0.2
		local a, b = leftOrder[row], rightOrder[row]
		starts[a] = button(body, SIGNS[a], 0.03, y, 0.16, 0.17, COLORS[a], function()
			if starts[a].BackgroundTransparency == 0 then
				chosen = a
				click("tick")
			end
		end)
		ends[b] = button(body, SIGNS[b], 0.81, y, 0.16, 0.17, COLORS[b], function()
			if not chosen or ends[b].BackgroundTransparency > 0 then
				return
			elseif chosen ~= b then
				click("spark")
				reset()
				return
			end
			click("tick", 1.3)
			-- Le fil : un trait incliné entre les deux bornes, dans les proportions de l'écran
			local area = body.AbsoluteSize
			local from = Vector2.new(0.19 * area.X, (table.find(leftOrder, b) - 1) * 0.2 * area.Y + 0.085 * area.Y)
			local to = Vector2.new(0.81 * area.X, y * area.Y + 0.085 * area.Y)
			local wire = Instance.new("Frame")
			wire.AnchorPoint = Vector2.new(0.5, 0.5)
			wire.Position = UDim2.fromOffset((from.X + to.X) / 2, (from.Y + to.Y) / 2)
			wire.Size = UDim2.fromOffset((to - from).Magnitude, 6)
			wire.Rotation = math.deg(math.atan2(to.Y - from.Y, to.X - from.X))
			wire.BackgroundColor3 = COLORS[b]
			wire.BorderSizePixel = 0
			wire.Parent = body
			table.insert(wires, wire)
			starts[b].BackgroundTransparency, ends[b].BackgroundTransparency = 0.6, 0.6
			chosen = nil
			done += 1
			if done == 5 then
				win()
			end
		end)
	end
end

-- Arrêter le balancier pile dans la zone, trois fois
function GAMES.clock(body, win, t, every)
	local at, hits, width, center, phase = 0, 0, 0.22, 0.5, 0
	local track = frame(body, 0.05, 0.16, 0.9, 0.24, rgb(8, 8, 10))
	local zone = frame(track, 0.4, 0, width, 1, GOOD)
	local needle = frame(track, 0, -0.1, 0.018, 1.2, WHITE)
	local info = text(body, "0/3", 0.4, 0.42, 0.2, 0.14)
	button(body, "STOP", 0.25, 0.6, 0.5, 0.34, BAD, function()
		if math.abs(at - center) <= width / 2 then
			hits += 1
			click("good", 1 + hits * 0.1)
			if hits == 3 then
				win()
				return
			end
		else
			hits = 0
			click("wrong")
		end
		info.Text = hits .. "/3"
		width = 0.22 - hits * 0.055
		center = random:NextNumber(0.2, 0.8)
		zone.Size = UDim2.fromScale(width, 1)
		zone.Position = UDim2.fromScale(center - width / 2, 0)
	end)
	every(function(dt)
		phase += dt * (2 + hits * 0.7)
		at = 0.5 + math.sin(phase) * 0.5
		needle.Position = UDim2.fromScale(at, -0.1)
	end)
end

-- Souffler sur une bougie change aussi ses voisines : il faut toutes les allumer
function GAMES.candles(body, win)
	local lit, cells = { true, true, true, true, true }, {}
	local function toggle(i)
		for j = i - 1, i + 1 do
			if lit[j] ~= nil then
				lit[j] = not lit[j]
			end
		end
	end
	local function count()
		local n = 0
		for i, cell in cells do
			cell.Text = if lit[i] then "🔥" else "·"
			cell.BackgroundColor3 = if lit[i] then rgb(150, 88, 30) else STEEL
			n += if lit[i] then 1 else 0
		end
		return n
	end
	for i = 1, 5 do
		cells[i] = button(body, "", 0.05 + (i - 1) * 0.185, 0.12, 0.165, 0.7, STEEL, function()
			toggle(i)
			click("tick", if lit[i] then 1.2 else 0.8)
			if count() == 5 then
				win()
			end
		end)
	end
	-- Mélangé à partir de la solution : il y en a donc toujours une
	repeat
		for i = 1, 5 do
			if random:NextInteger(1, 2) == 1 then
				toggle(i)
			end
		end
	until count() <= 3
end

MiniGames.Games = GAMES

local current

function MiniGames.close()
	if current then
		current()
		current = nil
	end
end

function MiniGames.isOpen()
	return current ~= nil
end

-- `onWin()` est appelé une seule fois, quand le joueur a réussi
function MiniGames.open(gui, kind, t, onWin)
	MiniGames.close()
	local game_ = GAMES[kind]
	if not game_ then
		return
	end
	local window = frame(gui, 0.5, 0.56, 0.5, 0.56, INK)
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.BackgroundTransparency = 0.08
	window.ZIndex = 20
	round(window, 0.03)
	local edge = Instance.new("UIStroke")
	edge.Color, edge.Thickness = GOLD, 2
	edge.Parent = window
	text(window, t("task." .. kind), 0.05, 0.02, 0.8, 0.11, 30)
	text(window, t("game." .. kind), 0.05, 0.13, 0.9, 0.1, 18).TextColor3 = rgb(190, 184, 176)
	Ui.close(window, function()
		MiniGames.close()
	end)
	local body = frame(window, 0.04, 0.26, 0.92, 0.7, INK)
	body.BackgroundTransparency = 1

	local connections, over = {}, false
	current = function()
		over = true
		for _, connection in connections do
			connection:Disconnect()
		end
		window:Destroy()
	end
	local mine = current
	local function win()
		if over then
			return
		end
		over = true
		for _, connection in connections do
			connection:Disconnect()
		end
		edge.Color = GOOD
		click("good", 1.4)
		task.delay(0.5, function()
			if current == mine then
				MiniGames.close()
			end
			onWin()
		end)
	end
	game_(body, win, t, function(step)
		table.insert(connections, RunService.Heartbeat:Connect(function(dt)
			if not over then
				step(dt)
			end
		end))
	end)
	if UserInputService.GamepadEnabled and not UserInputService.MouseEnabled then
		GuiService.SelectedObject = body:FindFirstChildWhichIsA("GuiButton", true)
	end
end

return MiniGames
