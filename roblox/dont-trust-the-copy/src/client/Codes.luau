-- Le panneau « Code secret » du lobby. Le propriétaire y crée aussi ses codes.
-- Et ce que voient tous les joueurs quand un code à effet est trouvé.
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
local Mirror = require(script.Parent:WaitForChild("Mirror"))
local Music = require(script.Parent:WaitForChild("Music"))
local Mutation = require(script.Parent:WaitForChild("Mutation"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local Codes = {}

local LOBBY = Vector3.new(0, 0, -500)
local DURATIONS = { 1, 3, 7, 30, 0 } -- jours ; 0 = sans fin

local ui, panel, owner
local chosen, days = 1, 2

local function field(parent, position, size, hint, z)
	local box = Instance.new("TextBox")
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.Position, box.Size = position, size
	box.BackgroundColor3 = Ui.Color.grey
	box.PlaceholderText, box.Text = hint, ""
	box.PlaceholderColor3 = Color3.fromRGB(150, 146, 156)
	box.ClearTextOnFocus = false
	Ui.style(box, 26)
	Ui.round(box, 7)
	Ui.outline(box, nil, 0.6)
	box.ZIndex = z
	box.Parent = parent
	return box
end

-- ui = { gui, button, label, t, send }
function Codes.start(tools)
	ui = tools
	panel = Ui.panel(ui.gui, UDim2.fromScale(0.5, 0.53), UDim2.fromScale(0.44, 0.36), 12)
	panel.Name = "Codes"
	panel.Visible = false
	panel.Active = true
	Ui.close(panel, function()
		Codes.toggle(false)
	end)
	local title = ui.label(panel, UDim2.fromScale(0.5, 0.05), UDim2.fromScale(0.72, 0.2), 30)
	title.Text, title.TextColor3, title.ZIndex = ui.t("code.title"), Ui.Color.gold, 13
	local hint = ui.label(panel, UDim2.fromScale(0.5, 0.26), UDim2.fromScale(0.9, 0.14), 16)
	hint.Text, hint.ZIndex = ui.t("code.hint"), 13
	local box = field(panel, UDim2.fromScale(0.5, 0.44), UDim2.fromScale(0.8, 0.2), ui.t("code.type"), 13)
	local function go()
		if box.Text ~= "" then
			ui.send("code", box.Text)
			box.Text = ""
		end
	end
	box.FocusLost:Connect(function(enter)
		if enter then
			go()
		end
	end)
	local ok = ui.button(panel, ui.t("code.go"), Ui.Color.green, go)
	ok.Position, ok.Size, ok.ZIndex = UDim2.fromScale(0.3, 0.72), UDim2.fromScale(0.4, 0.2), 13
end

function Codes.toggle(on)
	panel.Visible = if on == nil then not panel.Visible else on
	if panel.Visible then
		ui.send("codes") -- le serveur ne répond qu'au propriétaire
	elseif owner then
		owner:Destroy()
		owner = nil
		panel.Position = UDim2.fromScale(0.5, 0.53)
	end
end

local function rest(left)
	return if left < 0 then "∞" elseif left == 0 then "⌛" elseif left < 86400 then math.ceil(left / 3600) .. " h" else math.ceil(left / 86400) .. " j"
end

-- Ton panneau à toi : un mot, une récompense, une durée
function Codes.manage(data)
	if not panel.Visible then
		return
	end
	local typed = ""
	if owner then
		typed = owner.Word.Text
		owner:Destroy()
	end
	panel.Position = UDim2.fromScale(0.24, 0.53)
	owner = Ui.panel(ui.gui, UDim2.fromScale(0.73, 0.53), UDim2.fromScale(0.5, 0.78), 12)
	Ui.close(owner, function()
		Codes.toggle(false)
	end)
	owner.Name, owner.Active = "MyCodes", true
	local function text(y, height, size, message)
		local l = ui.label(owner, UDim2.fromScale(0.5, y), UDim2.fromScale(0.94, height), size)
		l.Text, l.ZIndex = message, 13
		return l
	end
	local mine = text(0.02, 0.08, 26, ui.t("code.mine"))
	mine.TextColor3, mine.Size = Ui.Color.gold, UDim2.fromScale(0.78, 0.08)
	text(0.1, 0.05, 14, ui.t(if data.saved then "code.only" else "code.unsaved"))
	local word = field(owner, UDim2.fromScale(0.5, 0.165), UDim2.fromScale(0.94, 0.08), ui.t("code.new"), 13)
	word.Name, word.Text = "Word", typed

	local picks, spans = {}, {}
	local function paint()
		for i, b in picks do
			b.BackgroundColor3 = if i == chosen then Ui.Color.green else Ui.Color.grey
		end
		for i, b in spans do
			b.BackgroundColor3 = if i == days then Ui.Color.green else Ui.Color.grey
		end
	end
	for i, item in Config.Secrets do
		local b = ui.button(owner, ui.t("secret." .. item.id), Ui.Color.grey, function()
			chosen = i
			paint()
		end)
		b.Size = UDim2.fromScale(0.3, 0.075)
		b.Position = UDim2.fromScale(0.03 + (i - 1) % 3 * 0.32, 0.265 + math.floor((i - 1) / 3) * 0.085)
		b.ZIndex = 13
		picks[i] = b
	end
	for i, n in DURATIONS do
		local b = ui.button(owner, if n == 0 then "∞" else ui.t({ k = "code.days", n = n }), Ui.Color.grey, function()
			days = i
			paint()
		end)
		b.Size, b.Position, b.ZIndex = UDim2.fromScale(0.17, 0.065), UDim2.fromScale(0.03 + (i - 1) * 0.1925, 0.53), 13
		spans[i] = b
	end
	paint()
	local make = ui.button(owner, ui.t("code.create"), Ui.Color.red, function()
		ui.send("codeNew", { code = word.Text, reward = Config.Secrets[chosen].id, days = DURATIONS[days] })
		word.Text = ""
	end)
	make.Size, make.Position, make.ZIndex = UDim2.fromScale(0.94, 0.075), UDim2.fromScale(0.03, 0.61), 13

	local list = Instance.new("ScrollingFrame")
	list.Position, list.Size = UDim2.fromScale(0.03, 0.7), UDim2.fromScale(0.94, 0.28)
	list.BackgroundTransparency, list.BorderSizePixel = 1, 0
	list.ScrollBarThickness, list.ZIndex = 6, 13
	list.CanvasSize = UDim2.fromScale(0, math.max(1, #data.list / 4))
	list.Parent = owner
	local tall = 1 / math.max(4, #data.list)
	for i, entry in data.list do
		local row = ui.label(list, UDim2.fromScale(0.43, (i - 1) * tall), UDim2.fromScale(0.86, tall * 0.88), 16, Ui.Color.grey)
		row.Text = entry.code .. " · " .. ui.t("secret." .. entry.reward) .. " · " .. rest(entry.left) .. " · 👥 " .. entry.uses
		row.ZIndex = 13
		local remove = ui.button(list, "", Ui.Color.red, function()
			ui.send("codeDelete", entry.code)
		end)
		Ui.cross(remove, 14)
		remove.Position, remove.Size, remove.ZIndex = UDim2.fromScale(0.88, (i - 1) * tall), UDim2.fromScale(0.09, tall * 0.88), 13
	end
end

-- ===== Ce que voit tout le lobby quand un code à effet est trouvé =====
local function gloom()
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Parent = Lighting
	TweenService:Create(grade, TweenInfo.new(1.5), { Brightness = -0.16, Saturation = -0.75, Contrast = 0.3 }):Play()
	Music.duck(true)
	return function()
		grade:Destroy()
		Music.duck(false)
	end
end

-- Il marche entre les joueurs. Il s'arrête, il te regarde. Et il finit par venir.
local function visit(seconds)
	local clear = gloom()
	local rig = Creature.build("stalker")
	rig.model.Name = "Visitor"
	local heart = Instance.new("Part")
	heart.Size, heart.Transparency = Vector3.one * 0.1, 1
	heart.Anchored, heart.CanCollide, heart.CanQuery, heart.CanTouch = true, false, false, false
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = Color3.fromRGB(190, 204, 226), 18, 3
	light.Parent = heart
	heart.Parent = rig.model
	rig.model.Parent = workspace.CurrentCamera
	local hush = Sfx.voice(heart, Sounds.Monster.voice, 2.2, 1.6, 3)
	local start, cried, steps = os.clock(), false, 0
	local connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		local eye = workspace.CurrentCamera.CFrame.Position
		local turn = t * 0.22 + math.sin(t * 0.5) * 0.3
		local at = LOBBY + Vector3.new(math.cos(turn) * 11, 0, math.sin(turn) * 11)
		local way = Vector3.new(-math.sin(turn), 0, math.cos(turn))
		local still = math.sin(t * 0.7) > 0.55 -- il s'arrête, et tourne la tête vers toi
		local rush = t > seconds - 1.4
		if rush then
			local gap = (at - eye) * Vector3.new(1, 0, 1)
			at = Vector3.new(eye.X, eye.Y - 8.2, eye.Z) + (if gap.Magnitude > 0.1 then gap.Unit else Vector3.zAxis) * 3.6
			if not cried then
				cried = true
				Mutation.face(1)
			end
		end
		local target = if still or rush then Vector3.new(eye.X, at.Y, eye.Z) else at + way
		local face = Creature.pose(rig, CFrame.lookAt(at, target), if still or rush then 0 else t * 3, if still or rush then 0 else 0.4, if rush then 1 else 0.1, math.sin(t * 5) * 0.15, if rush then 1.2 else 0.2)
		heart.Position = face + (target - at).Unit * 1.5
		if not still and t * 3 / math.pi > steps + 1 then
			steps = math.floor(t * 3 / math.pi)
			Sfx.play(Sounds.Haunt.run, 2, heart, 0.55, 3)
		end
	end)
	return function()
		connection:Disconnect()
		hush()
		rig.model:Destroy()
		clear()
	end
end

-- Toutes les têtes se tournent vers toi. Chacun croit être le seul visé.
local function stare(seconds)
	local clear, calm = gloom(), Mirror.stare(seconds)
	Sfx.play(Sounds.Dread.swell, 1.2)
	local hush = Sfx.voice(ui.gui, Sounds.Dread.whispers, 0.7, 4, 7)
	return function()
		hush()
		calm()
		clear()
	end
end

-- Ton pseudo, écrit partout, pendant qu'on le chuchote
local function name(seconds)
	local clear, on = gloom(), true
	local layer = Instance.new("Frame")
	layer.Size, layer.BackgroundTransparency, layer.ZIndex = UDim2.fromScale(1, 1), 1, 2
	layer.Parent = ui.gui
	task.spawn(function()
		local stop, n = os.clock() + seconds, 0
		while on and os.clock() < stop do
			n += 1
			local l = ui.label(layer, UDim2.fromScale(math.random(12, 88) / 100, math.random(10, 85) / 100), UDim2.fromScale(0.26, 0.09), math.random(18, 60))
			l.Text = Players.LocalPlayer.DisplayName
			l.TextColor3 = Color3.fromRGB(190, 24, 28)
			l.Rotation = math.random(-14, 14)
			TweenService:Create(l, TweenInfo.new(5), { TextTransparency = 1 }):Play()
			Debris:AddItem(l, 5)
			if n % 4 == 1 then
				Sfx.play(Sounds.Dread.whispers, 1)
			end
			task.wait(math.max(0.12, 1.2 - n * 0.05)) -- de plus en plus vite
		end
	end)
	return function()
		on = false
		layer:Destroy()
		clear()
	end
end

local EFFECTS = { visit = visit, stare = stare, name = name }
local stopEffect = nil
function Codes.effect(data)
	if stopEffect then
		stopEffect()
		stopEffect = nil
	end
	if data.id and EFFECTS[data.id] then
		stopEffect = EFFECTS[data.id](data.seconds)
	end
end

return Codes
