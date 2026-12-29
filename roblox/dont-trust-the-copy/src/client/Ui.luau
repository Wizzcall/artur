-- Le style de toute l'interface : couleurs, polices, panneaux et boutons.
-- Changer une valeur ici change tout le jeu.
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sounds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sounds"))

local Ui = {}

local rgb = Color3.fromRGB
Ui.Color = {
	ink = rgb(13, 12, 16), -- fond des panneaux
	paper = rgb(238, 233, 224), -- texte
	red = rgb(168, 30, 38),
	green = rgb(36, 116, 80),
	blue = rgb(40, 84, 152),
	orange = rgb(172, 94, 30),
	violet = rgb(82, 56, 130),
	grey = rgb(44, 42, 52),
	purple = rgb(34, 28, 48), -- étiquettes secrètes
	gold = rgb(236, 190, 84),
}

local TITLE, BODY = Enum.Font.Oswald, Enum.Font.GothamBold

function Ui.style(object, maxText)
	object.Font = if maxText >= 24 then TITLE else BODY
	object.TextColor3 = Ui.Color.paper
	object.TextScaled = true
	object.TextWrapped = true
	object.BorderSizePixel = 0
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxText
	limit.Parent = object
end

function Ui.round(object, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = object
end

-- Un liseré fin : c'est lui qui détache un panneau sombre d'un décor sombre
function Ui.outline(object, color, transparency)
	local line = Instance.new("UIStroke")
	line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	line.Color = color or Ui.Color.paper
	line.Transparency = transparency or 0.84
	line.Thickness = 1
	line.Parent = object
	return line
end

function Ui.margin(object, x, y)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(x, 0), UDim.new(x, 0)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(y, 0), UDim.new(y, 0)
	pad.Parent = object
end

-- Un grand panneau (boutique, missions, bilan…)
function Ui.panel(parent, position, size, z)
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position, frame.Size = position, size
	frame.BackgroundColor3, frame.BackgroundTransparency = Ui.Color.ink, 0.06
	frame.BorderSizePixel = 0
	frame.ZIndex = z or 1
	Ui.round(frame, 10)
	Ui.outline(frame)
	frame.Parent = parent
	return frame
end

function Ui.label(parent, position, size, maxText, background)
	local text = Instance.new("TextLabel")
	text.AnchorPoint = Vector2.new(0.5, 0)
	text.Position = position
	text.Size = size
	text.BackgroundColor3 = background or Ui.Color.ink
	text.BackgroundTransparency = if background then 0.22 else 1
	text.Text = ""
	Ui.style(text, maxText)
	if background then
		Ui.round(text, 8)
		Ui.outline(text)
		Ui.margin(text, 0.04, 0.12)
	end
	text.Parent = parent
	return text
end

local function click()
	local sound = Instance.new("Sound")
	sound.SoundId = Sounds.Game.tick[1]
	sound.Volume = 0.25
	sound.PlayOnRemove = true -- il joue en disparaissant : rien à nettoyer
	sound.Parent = SoundService
	sound:Destroy()
end

function Ui.button(parent, text, color, callback)
	local b = Instance.new("TextButton")
	b.BackgroundColor3 = color
	b.Text = text
	b.AutoButtonColor = false
	Ui.style(b, 26)
	Ui.round(b, 7)
	Ui.margin(b, 0.06, 0.14)
	-- Le liseré suit la couleur du bouton, même quand elle change après coup
	local line = Ui.outline(b, color:Lerp(Color3.new(1, 1, 1), 0.35), 0.35)
	b:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
		line.Color = b.BackgroundColor3:Lerp(Color3.new(1, 1, 1), 0.35)
	end)
	b.MouseEnter:Connect(function()
		TweenService:Create(line, TweenInfo.new(0.12), { Transparency = 0, Thickness = 2 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(line, TweenInfo.new(0.2), { Transparency = 0.35, Thickness = 1 }):Play()
	end)
	b.Parent = parent
	b.Activated:Connect(function()
		click()
		callback()
	end)
	return b
end

-- Les symboles sont dessinés, jamais écrits : une police qui n'a pas le caractère affiche un rectangle
local function bar(parent, x, y, width, height, turn, z)
	local line = Instance.new("Frame")
	line.Name = "Stroke"
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.Position, line.Size = UDim2.fromScale(x, y), UDim2.new(width, 0, 0, height)
	line.Rotation = turn
	line.BackgroundColor3, line.BorderSizePixel = Ui.Color.paper, 0
	line.ZIndex = z
	line.Active = false
	Ui.round(line, 2)
	line.Parent = parent
	return line
end

function Ui.cross(button, z)
	button.Text = ""
	for _, turn in { 45, -45 } do
		bar(button, 0.5, 0.5, 0.52, 3, turn, z)
	end
end

function Ui.burger(button, z)
	button.Text = ""
	for i = -1, 1 do
		bar(button, 0.5, 0.5 + i * 0.17, 0.46, 3, 0, z)
	end
end

-- La croix qui ferme : toujours en haut à droite, dans le panneau, assez grande pour un pouce
function Ui.close(panel, callback)
	local b = Instance.new("TextButton")
	b.Name = "Close"
	b.AnchorPoint = Vector2.new(1, 0)
	b.Position, b.Size = UDim2.new(1, -10, 0, 10), UDim2.fromOffset(40, 40)
	b.BackgroundColor3, b.BackgroundTransparency = Ui.Color.paper, 1
	b.AutoButtonColor, b.BorderSizePixel = false, 0
	b.ZIndex = panel.ZIndex + 6
	Ui.round(b, 20)
	Ui.cross(b, b.ZIndex + 1)
	b.MouseEnter:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 0.8 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
	end)
	b.Activated:Connect(function()
		click()
		callback()
	end)
	b.Parent = panel
	return b
end

-- Une zone qui défile de haut en bas : molette, doigt ou barre à droite
function Ui.scroll(parent, position, size, z)
	local area = Instance.new("ScrollingFrame")
	area.Position, area.Size = position, size
	area.BackgroundTransparency, area.BorderSizePixel = 1, 0
	area.ScrollBarThickness, area.ScrollBarImageColor3, area.ScrollBarImageTransparency = 6, Ui.Color.paper, 0.5
	area.ScrollingDirection = Enum.ScrollingDirection.Y
	area.CanvasSize, area.AutomaticCanvasSize = UDim2.new(), Enum.AutomaticSize.Y
	area.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	area.ZIndex = z
	area.Parent = parent
	return area
end

-- ===== Fenêtre à la Roblox : une barre de titre, une croix, et des lignes qui défilent =====
function Ui.window(gui, title, size, z)
	local panel = Ui.panel(gui, UDim2.fromScale(0.5, 0.52), size, z)
	panel.BackgroundTransparency = 0.03
	panel.Active = true
	local limit = Instance.new("UISizeConstraint")
	limit.MinSize, limit.MaxSize = Vector2.new(300, 200), Vector2.new(760, 900)
	limit.Parent = panel
	local head = Instance.new("TextLabel")
	head.Name = "Title"
	head.Position, head.Size = UDim2.fromOffset(22, 8), UDim2.new(1, -84, 0, 44)
	head.BackgroundTransparency = 1
	head.Font, head.TextSize, head.TextColor3 = TITLE, 28, Ui.Color.paper
	head.TextXAlignment, head.TextTruncate = Enum.TextXAlignment.Left, Enum.TextTruncate.AtEnd
	head.Text, head.ZIndex = title, z + 1
	head.Parent = panel
	-- Le trait rouge sous le titre : la signature de toutes les fenêtres
	local mark = Instance.new("Frame")
	mark.Position, mark.Size = UDim2.fromOffset(22, 54), UDim2.new(1, -44, 0, 2)
	mark.BackgroundColor3, mark.BorderSizePixel, mark.ZIndex = Ui.Color.red, 0, z + 1
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new(0, 1)
	fade.Parent = mark
	mark.Parent = panel
	local body = Ui.scroll(panel, UDim2.fromOffset(16, 66), UDim2.new(1, -28, 1, -80), z + 1)
	local list = Instance.new("UIListLayout")
	list.Padding, list.SortOrder = UDim.new(0, 8), Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Parent = body
	-- Elle s'ouvre d'un petit mouvement sec
	local grow = Instance.new("UIScale")
	grow.Parent = panel
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if panel.Visible then
			body.CanvasPosition = Vector2.zero
			grow.Scale = 0.94
			TweenService:Create(grow, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end)
	Ui.close(panel, function()
		panel.Visible = false
	end)
	return panel, body, head
end

local function order(body)
	local n = (body:GetAttribute("Rows") or 0) + 1
	body:SetAttribute("Rows", n)
	return n
end

local function write(parent, text, height, bold, color, z)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font, l.TextSize, l.TextColor3 = if bold then BODY else Enum.Font.GothamMedium, height, color
	l.TextXAlignment, l.TextWrapped = Enum.TextXAlignment.Left, true
	l.Text, l.ZIndex = text, z
	l.Parent = parent
	return l
end

function Ui.section(body, text)
	local l = write(body, string.upper(text), 13, true, Color3.fromRGB(168, 162, 172), body.ZIndex + 1)
	l.Size, l.LayoutOrder = UDim2.new(1, -18, 0, 26), order(body)
	l.TextYAlignment = Enum.TextYAlignment.Bottom
	return l
end

-- Une ligne : un titre, une explication, et de la place à droite. `callback` : toute la ligne se clique.
function Ui.row(body, title, detail, callback)
	local z = body.ZIndex + 1
	local row = Instance.new("TextButton")
	row.Text, row.AutoButtonColor, row.Active = "", false, callback ~= nil
	row.Size, row.LayoutOrder = UDim2.new(1, -10, 0, 62), order(body)
	row.BackgroundColor3, row.BackgroundTransparency, row.BorderSizePixel = Ui.Color.paper, 0.93, 0
	row.ZIndex = z
	Ui.round(row, 10)
	row.Parent = body
	local name = write(row, title, 18, true, Ui.Color.paper, z + 1)
	name.Name = "Title"
	name.Position, name.Size = UDim2.new(0, 16, 0, if detail then 8 else 0), UDim2.new(1, -110, if detail then 0 else 1, if detail then 24 else 0)
	if detail then
		local small = write(row, detail, 13, false, Color3.fromRGB(178, 173, 182), z + 1)
		small.Name = "Detail"
		small.Position, small.Size = UDim2.fromOffset(16, 31), UDim2.new(1, -110, 0, 26)
		small.TextYAlignment = Enum.TextYAlignment.Top
	end
	if callback then
		row.MouseEnter:Connect(function()
			TweenService:Create(row, TweenInfo.new(0.1), { BackgroundTransparency = 0.84 }):Play()
		end)
		row.MouseLeave:Connect(function()
			TweenService:Create(row, TweenInfo.new(0.2), { BackgroundTransparency = 0.93 }):Play()
		end)
		row.Activated:Connect(function()
			click()
			callback()
		end)
	end
	return row
end

-- Une ligne qui ouvre autre chose : un chevron à droite
function Ui.link(body, title, detail, callback)
	local row = Ui.row(body, title, detail, callback)
	for _, s in { -1, 1 } do
		local line = bar(row, 0, 0.5, 0, 3, s * -45, row.ZIndex + 1)
		line.Position, line.Size = UDim2.new(1, -28, 0.5, s * 3), UDim2.fromOffset(12, 3)
	end
	return row
end

-- Une ligne avec un interrupteur. Renvoie de quoi le régler sans cliquer.
function Ui.switch(body, title, detail, on, callback)
	local row, knob, track
	local function draw(seconds)
		TweenService:Create(track, TweenInfo.new(seconds), { BackgroundColor3 = if on then Ui.Color.green else Ui.Color.grey }):Play()
		TweenService:Create(knob, TweenInfo.new(seconds), { Position = UDim2.new(if on then 1 else 0, if on then -14 else 14, 0.5, 0) }):Play()
	end
	row = Ui.row(body, title, detail, function()
		on = not on
		draw(0.14)
		callback(on)
	end)
	track = Instance.new("Frame")
	track.AnchorPoint, track.Position, track.Size = Vector2.new(1, 0.5), UDim2.new(1, -16, 0.5, 0), UDim2.fromOffset(52, 28)
	track.BorderSizePixel, track.ZIndex, track.BackgroundColor3 = 0, row.ZIndex + 1, Ui.Color.grey
	Ui.round(track, 14)
	track.Parent = row
	knob = Instance.new("Frame")
	knob.AnchorPoint, knob.Size = Vector2.new(0.5, 0.5), UDim2.fromOffset(22, 22)
	knob.BorderSizePixel, knob.ZIndex, knob.BackgroundColor3 = 0, row.ZIndex + 2, Ui.Color.paper
	Ui.round(knob, 11)
	knob.Parent = track
	draw(0)
	return function(value)
		on = value
		draw(0)
	end, row
end

-- Un paragraphe, aussi haut que son texte
function Ui.text(body, text, color)
	local frame = Instance.new("Frame")
	frame.Size, frame.AutomaticSize, frame.LayoutOrder = UDim2.new(1, -10, 0, 0), Enum.AutomaticSize.Y, order(body)
	frame.BackgroundColor3, frame.BackgroundTransparency, frame.BorderSizePixel = color or Ui.Color.paper, if color then 0.55 else 0.93, 0
	frame.ZIndex = body.ZIndex + 1
	Ui.round(frame, 10)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 16), UDim.new(0, 16), UDim.new(0, 12), UDim.new(0, 12)
	pad.Parent = frame
	local l = write(frame, text, 16, false, Ui.Color.paper, body.ZIndex + 2)
	l.Size, l.AutomaticSize, l.LineHeight = UDim2.new(1, 0, 0, 0), Enum.AutomaticSize.Y, 1.15
	frame.Parent = body
	return l, frame
end

-- Bouton de verre sombre : la couleur n'est plus qu'un reflet et un liseré
function Ui.glass(button, color)
	button.BackgroundColor3 = Ui.Color.ink:Lerp(color, 0.32)
	button.BackgroundTransparency = 0.12
	button:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 10)
	return button
end

-- ===== Ce qui reste à l'écran pendant la partie =====
function Ui.hud(gui, translate)
	local C = Ui.Color
	local at, size = UDim2.fromScale, UDim2.fromScale
	local hud = {}
	hud.timer = Ui.label(gui, at(0.5, 0.015), size(0.07, 0.052), 30, C.ink)
	hud.title = Ui.label(gui, at(0.5, 0.072), size(0.5, 0.058), 36)
	hud.title.TextStrokeTransparency = 0.55
	hud.subtitle = Ui.label(gui, at(0.5, 0.13), size(0.44, 0.036), 17)
	hud.subtitle.TextStrokeTransparency = 0.6
	hud.subtitle.TextTransparency = 0.12

	-- Fusibles : un texte, et une jauge qui se remplit
	hud.progress = Ui.label(gui, at(0.885, 0.02), size(0.2, 0.052), 18, C.ink)
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.AnchorPoint = Vector2.new(0.5, 0)
	track.Position, track.Size = at(0.885, 0.078), size(0.19, 0.009)
	track.BackgroundColor3, track.BackgroundTransparency, track.BorderSizePixel = C.grey, 0.2, 0
	track.Visible = false
	Ui.round(track, 4)
	track.Parent = gui
	local fill = Instance.new("Frame")
	fill.Size = size(0, 1)
	fill.BackgroundColor3, fill.BorderSizePixel = C.gold, 0
	Ui.round(fill, 4)
	fill.Parent = track
	function hud.fuses(text, ratio)
		hud.progress.Text, hud.progress.Visible, track.Visible = text, true, true
		TweenService:Create(fill, TweenInfo.new(0.5), { Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1) }):Play()
	end
	function hud.hideFuses()
		hud.progress.Visible, track.Visible = false, false
	end
	hud.progress.Visible = false

	-- Où en est la nuit : quatre étapes, la bonne est allumée
	local steps = Instance.new("Frame")
	steps.Name = "Steps"
	steps.AnchorPoint = Vector2.new(0.5, 0)
	steps.Position, steps.Size = at(0.5, 0.174), size(0.32, 0.026)
	steps.BackgroundTransparency, steps.Visible = 1, false
	steps.Parent = gui
	local STEPS = { { "step.watch", CALM = true }, { "step.hunt", BLACKOUT = true, HUNT = true }, { "step.trial", OPENING = true, PHOTO = true, QUESTION = true, CROSS = true, MIRROR = true, FINAL = true }, { "step.vote", VOTE = true } }
	local cells = {}
	for i, entry in STEPS do
		cells[i] = Ui.label(steps, at((i - 0.5) / 4, 0), size(0.235, 1), 13, C.ink)
		cells[i].Text = translate(entry[1])
	end
	function hud.step(phase)
		local found = false
		for i, entry in STEPS do
			local on = entry[phase] == true
			found = found or on
			cells[i].BackgroundColor3 = if on then C.red else C.ink
			cells[i].TextTransparency = if on then 0 else 0.5
		end
		steps.Visible = found
	end

	-- Pendant la chasse, l'écran se vide : lire empêche d'avoir peur
	function hud.quiet(on)
		hud.title.Visible, hud.subtitle.Visible = not on, not on
		if on then
			steps.Visible, hud.role.Visible, hud.task.Visible = false, false, false
		end
	end

	-- La carte de rôle : qui tu es, et tes trois choses à faire
	local card = Ui.panel(gui, at(0.5, 0.47), size(0.56, 0.52), 15)
	card.Name = "RoleCard"
	card.Visible = false
	local head = Ui.label(card, at(0.5, 0.04), size(0.84, 0.18), 46)
	local body = Ui.label(card, at(0.5, 0.24), size(0.9, 0.72), 22)
	head.ZIndex, body.ZIndex = 16, 16
	body.TextXAlignment = Enum.TextXAlignment.Left
	local cardToken = 0
	Ui.close(card, function()
		card.Visible = false
	end)
	function hud.card(title, text, color)
		cardToken += 1
		local token = cardToken
		head.Text, body.Text = title, text
		head.TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.45)
		card.Visible = true
		task.delay(13, function()
			if token == cardToken then
				card.Visible = false
			end
		end)
	end

	hud.job = Ui.label(gui, at(0.885, 0.098), size(0.2, 0.045), 15, C.purple)
	hud.memo = Ui.label(gui, at(0.12, 0.3), size(0.2, 0.11), 20, C.purple)
	hud.task = Ui.label(gui, at(0.12, 0.43), size(0.2, 0.11), 16, C.ink)
	hud.task.TextXAlignment = Enum.TextXAlignment.Left
	hud.role = Ui.label(gui, at(0.5, 0.885), size(0.46, 0.066), 18, C.ink)
	hud.toast = Ui.label(gui, at(0.5, 0.235), size(0.44, 0.056), 20, C.ink)
	for _, name in { "job", "memo", "task", "role", "toast" } do
		hud[name].Visible = false
	end
	return hud
end

return Ui
