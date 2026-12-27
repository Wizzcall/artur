-- La mission à deux, à l'écran : l'un voit le secret, l'autre a les boutons.
-- Tout est vérifié par le serveur ; ici on ne fait que montrer ce qu'il a bien voulu envoyer.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sounds = require(Shared:WaitForChild("Sounds"))
local Sfx = require(Shared:WaitForChild("Sfx"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local Duet = {}

local C = Ui.Color
local rgb = Color3.fromRGB
local SIGNS = { "☾", "✚", "▲", "◆", "●", "✖" }
local WIRES = { rgb(176, 40, 44), rgb(44, 96, 176), rgb(206, 168, 48), rgb(48, 140, 82), rgb(214, 208, 196), rgb(128, 70, 170) }
local ui, window, body, last

-- tools = { gui, t, send }
function Duet.start(tools)
	ui = tools
end

function Duet.isOpen()
	return window ~= nil
end

function Duet.hide()
	if window then
		window:Destroy()
		window, body, last = nil, nil, nil
	end
end

local function build(kind)
	window = Ui.panel(ui.gui, UDim2.fromScale(0.5, 0.56), UDim2.fromScale(0.5, 0.56), 20)
	window.Name = "Duo"
	local title = Ui.label(window, UDim2.fromScale(0.5, 0.02), UDim2.fromScale(0.8, 0.12), 32)
	title.Text, title.ZIndex, title.TextColor3 = "👥 " .. ui.t("duo." .. kind), 21, C.gold
	Ui.close(window, function()
		ui.send("duoClose")
		Duet.hide()
	end)
end

local function line(text, y, height, size)
	local label = Ui.label(body, UDim2.fromScale(0.5, y), UDim2.fromScale(0.94, height), size)
	label.Text, label.ZIndex = text, 21
	return label
end

-- Une rangée de cases : symboles, ou fils de couleur ; `total` cases, vides après la fin de la liste
local function row(caption, list, total, y, wires)
	local label = line(caption, y, 0.09, 15)
	label.TextTransparency = 0.25
	for i = 1, total do
		local cell = Ui.label(body, UDim2.fromScale(0.5 + (i - (total + 1) / 2) * 0.13, y + 0.1), UDim2.fromScale(0.115, 0.14), 40, C.grey)
		cell.ZIndex = 21
		local sign = list[i]
		if sign and wires then
			cell.BackgroundColor3, cell.BackgroundTransparency = WIRES[sign], 0
		elseif sign then
			cell.Text = SIGNS[sign]
		end
	end
end

local function pad(wires, enabled)
	for i = 1, #SIGNS do
		local b = Ui.button(body, if wires then "" else SIGNS[i], if wires then WIRES[i] else C.grey, function()
			if enabled then
				ui.send("duo", i)
			end
		end)
		b.Position, b.Size = UDim2.fromScale(0.035 + (i - 1) * 0.158, 0.79), UDim2.fromScale(0.14, 0.2)
		b.BackgroundTransparency = if enabled then 0 else 0.7
		b.TextTransparency = if enabled then 0 else 0.6
		b.ZIndex = 21
	end
end

-- data : voir Round:sendDuo
function Duet.show(data)
	local t = ui.t
	if last and last.kind ~= data.kind then
		Duet.hide()
	end
	if not window then
		build(data.kind)
	elseif last then
		if #data.sent > #last.sent or #data.typed > #last.typed or (data.pulled and not last.pulled) then
			Sfx.play(Sounds.Game.tick, 0.8)
		elseif data.round > last.round then
			Sfx.play(Sounds.Game.good, 0.8, nil, 1.3)
		elseif data.round < last.round or #data.typed < #last.typed then
			Sfx.play(Sounds.Game.wrong, 1)
		end
		if data.cue and not last.cue then
			Sfx.play(Sounds.Game.good, 1)
		end
	end
	last = data
	if body then
		body:Destroy()
	end
	body = Instance.new("Frame")
	body.Position, body.Size = UDim2.fromScale(0.03, 0.15), UDim2.fromScale(0.94, 0.82)
	body.BackgroundTransparency, body.ZIndex = 1, 20
	body.Parent = window

	if not data.here then
		line(t({ k = "duo.wait", name = data.with }), 0.25, 0.4, 28)
		return
	end
	local wires = data.kind == "wires"
	if data.rounds > 1 then
		line(t({ k = "duo.round", n = data.round, of = data.rounds }), 0, 0.09, 20)
	end
	if data.role == "pull" then
		line(t("duo.pull"), 0.1, 0.2, 18)
		local lamp = Ui.label(body, UDim2.fromScale(0.5, 0.34), UDim2.fromScale(0.6, 0.26), 40, if data.cue then C.green else C.red)
		lamp.BackgroundTransparency, lamp.ZIndex = 0, 21
		lamp.Text = if data.pulled then t({ k = "duo.other", name = data.with }) elseif data.cue then t("duo.now") else t("duo.ready")
		local lever = Ui.button(body, t("duo.lever"), C.orange, function()
			ui.send("duo", "pull")
		end)
		lever.Position, lever.Size, lever.ZIndex = UDim2.fromScale(0.3, 0.7), UDim2.fromScale(0.4, 0.26), 21
		lever.BackgroundTransparency = if data.pulled then 0.7 else 0
	else
		local reads = data.role == "read"
		line(t({ k = "duo." .. data.role .. "." .. data.kind, name = data.with }), 0.09, 0.17, 18)
		if reads then
			row(t("duo.secret"), data.secret, data.length, 0.25, wires)
			row(t("duo.yours"), data.sent, data.length, 0.5, wires)
		else
			row(t({ k = "duo.sent", name = data.with }), data.sent, data.length, 0.25, wires)
			if data.length > 1 then
				row(t("duo.yours"), data.typed, data.length, 0.5, wires)
			end
		end
		pad(wires, if reads then #data.sent < data.length else #data.sent == data.length)
	end
	if UserInputService.GamepadEnabled and not UserInputService.MouseEnabled then
		GuiService.SelectedObject = body:FindFirstChildWhichIsA("GuiButton", true)
	end
end

return Duet
