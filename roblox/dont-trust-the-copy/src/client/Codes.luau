-- Le panneau « Code secret » du lobby. Le propriétaire y crée aussi ses codes.
-- Et ce que voient tous les joueurs quand un code à effet est trouvé.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Creature = require(Shared:WaitForChild("Creature"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Music = require(script.Parent:WaitForChild("Music"))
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
	local title = ui.label(panel, UDim2.fromScale(0.5, 0.05), UDim2.fromScale(0.9, 0.2), 30)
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
	owner.Name, owner.Active = "MyCodes", true
	local function text(y, height, size, message)
		local l = ui.label(owner, UDim2.fromScale(0.5, y), UDim2.fromScale(0.94, height), size)
		l.Text, l.ZIndex = message, 13
		return l
	end
	text(0.02, 0.08, 26, ui.t("code.mine")).TextColor3 = Ui.Color.gold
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
		local remove = ui.button(list, "✕", Ui.Color.red, function()
			ui.send("codeDelete", entry.code)
		end)
		remove.Position, remove.Size, remove.ZIndex = UDim2.fromScale(0.88, (i - 1) * tall), UDim2.fromScale(0.09, tall * 0.88), 13
	end
end

-- ===== Le monstre danse =====
local stopParty = nil
local function disco()
	local rig = Creature.build("gold")
	Creature.scale(rig, 0.8)
	rig.model.Name = "Dancer"
	rig.model.Parent = workspace.CurrentCamera
	local lights = {}
	for i = 1, 4 do
		local holder = Instance.new("Part")
		holder.Name = "DiscoLight"
		holder.Size, holder.Transparency = Vector3.one * 0.2, 1
		holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch = true, false, false, false
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Shadows = 24, 4, false
		light.Parent = holder
		holder.Parent = workspace.CurrentCamera
		lights[i] = { holder, light }
	end
	local song = Instance.new("Sound")
	song.SoundId = Sounds.Disco[1]
	song.Volume = 0.6
	song.Parent = SoundService
	song:Play()
	Music.duck(true)
	local start = os.clock()
	local connection = RunService.RenderStepped:Connect(function()
		local beat = (os.clock() - start) * 2 * math.pi -- 120 temps par minute
		local hop = math.abs(math.sin(beat)) * 0.7
		local side = math.sin(beat / 2)
		local at = CFrame.new(LOBBY + Vector3.new(side * 2.4, hop, -9)) * CFrame.Angles(0, math.pi + math.sin(beat / 4) * 1.2, side * 0.12)
		Creature.pose(rig, at, beat, 0.75, 0.5 + 0.5 * math.sin(beat / 2), math.sin(beat) * 0.5, 0.5 + 0.4 * math.sin(beat))
		for i, pair in lights do
			local turn = beat / 6 + i * math.pi / 2
			pair[1].CFrame = CFrame.new(LOBBY + Vector3.new(math.cos(turn) * 13, 8, math.sin(turn) * 13))
			pair[2].Color = Color3.fromHSV((beat / 25 + i / 4) % 1, 0.9, 1)
		end
	end)
	return function()
		connection:Disconnect()
		rig.model:Destroy()
		for _, pair in lights do
			pair[1]:Destroy()
		end
		song:Destroy()
		Music.duck(false)
	end
end

function Codes.effect(data)
	if stopParty then
		stopParty()
		stopParty = nil
	end
	if data.id == "disco" then
		stopParty = disco()
	elseif data.id then
		local sound = Instance.new("Sound")
		sound.SoundId = Sounds.Haunt.giggle[1]
		sound.Volume = 0.8
		sound.Parent = SoundService
		sound:Play()
		Debris:AddItem(sound, 8)
	end
end

return Codes
