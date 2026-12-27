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

-- La croix qui ferme : toujours au même endroit, toujours assez grande pour un pouce
function Ui.close(panel, callback)
	local b = Ui.button(panel, "✕", Ui.Color.red, callback)
	b.Name = "Close"
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position, b.Size = UDim2.new(1, -8, 0, 8), UDim2.fromOffset(46, 46)
	b.ZIndex = panel.ZIndex + 6
	b:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.5, 0)
	return b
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
	local STEPS = { { "step.watch", CALM = true }, { "step.hunt", BLACKOUT = true, HUNT = true }, { "step.trial", QUESTION = true, MIRROR = true }, { "step.vote", VOTE = true } }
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
