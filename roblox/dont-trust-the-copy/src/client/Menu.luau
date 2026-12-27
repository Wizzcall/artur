-- Menu principal (☰ ou touche P) : boutons à l'écran, rappel des touches, et dans Studio,
-- de quoi revoir chaque scène sans lancer de partie.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Doctor = require(script.Parent:WaitForChild("Doctor"))
local Events = require(script.Parent:WaitForChild("Events"))
local Haunts = require(script.Parent:WaitForChild("Haunts"))
local Mutation = require(script.Parent:WaitForChild("Mutation"))

local Menu = {}

local Ui = require(script.Parent:WaitForChild("Ui"))

local GREY, GREEN, VIOLET = Ui.Color.grey, Ui.Color.green, Ui.Color.violet
local SCENES = { "stand", "ceiling", "mirror", "door", "crawl" }
local ROLES = { "DETECTIVE", "MEDIUM", "GUARD", "KILLER", "DOUBLE", "TARGET", "RANDOM" }
local SCARES = { "wave", "torch", "steps" }
local EVENTS = { "fog", "lock", "alarm", "thing" }

-- ui = { gui, overlay, keys, button, label, t, send, opened }
function Menu.start(ui)
	local t, studio = ui.t, RunService:IsStudio()
	-- Sans clavier ni manette, cacher les boutons rendrait le jeu injouable
	local function touchOnly()
		return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled and not UserInputService.GamepadEnabled
	end

	local panel = Ui.panel(ui.gui, UDim2.fromScale(0.5, 0.52), UDim2.fromScale(0.5, if studio then 0.86 else 0.54), 20)
	panel.Name = "Menu"
	panel.Visible = false
	panel.Active = true
	Ui.close(panel, function()
		panel.Visible = false
	end)

	local unit = if studio then 0.58 else 1 -- la partie Studio prend le bas du panneau
	local function row(y, height)
		return UDim2.fromScale(0.5, y * unit), UDim2.fromScale(0.92, height * unit)
	end
	local position, size = row(0.03, 0.13)
	local title = ui.label(panel, position, size, 28)
	title.Text, title.ZIndex = t("menu.title"), 21

	local hidden = false
	local toggle
	local function draw()
		local off = hidden and not touchOnly()
		ui.keys.Visible = not off
		toggle.Text = t(if touchOnly() then "menu.keys.touch" elseif off then "menu.keys.off" else "menu.keys.on")
		toggle.BackgroundColor3 = if off then GREY else GREEN
	end
	toggle = ui.button(panel, "", GREEN, function()
		if touchOnly() then
			return
		end
		hidden = not hidden
		draw()
		ui.send("hideKeys", hidden)
		if hidden then
			ui.toast("toast.keys", 5)
		end
	end)
	toggle.AnchorPoint = Vector2.new(0.5, 0)
	toggle.Position, toggle.Size = row(0.17, 0.12)
	toggle.ZIndex = 21
	-- Aides pour débutants : on peut les couper, ou les revoir plus tard
	local helper
	local function drawHelper()
		local on = ui.tips.enabled()
		helper.Text = t(if on then "menu.tips.on" else "menu.tips.off")
		helper.BackgroundColor3 = if on then GREEN else GREY
	end
	helper = ui.button(panel, "", GREY, function()
		ui.tips.set(not ui.tips.enabled())
		drawHelper()
	end)
	helper.AnchorPoint = Vector2.new(0.5, 0)
	helper.Position, helper.Size = row(0.31, 0.12)
	helper.ZIndex = 21
	-- Qui fait quoi : tous les rôles, en une page
	local roles = ui.button(panel, t("menu.roles"), VIOLET, function()
		panel.Visible = false
		ui.roles()
	end)
	roles.AnchorPoint = Vector2.new(0.5, 0)
	roles.Position, roles.Size = row(0.45, 0.12)
	roles.ZIndex = 21
	position, size = row(0.59, 0.38)
	local help = ui.label(panel, position, size, 20)
	help.Text, help.ZIndex = t("menu.help"), 21

	local function show(on)
		panel.Visible = on
		if on then
			ui.opened()
			draw()
			drawHelper()
		end
	end

	if studio then
		local caption = ui.label(panel, UDim2.fromScale(0.5, 0.575), UDim2.fromScale(0.92, 0.04), 16)
		caption.Text, caption.ZIndex = t("menu.test"), 21
		local function line(list, y, color, run)
			for i, name in list do
				local b = ui.button(panel, if list == ROLES then t("role.name." .. name) else name, color, function()
					show(false)
					task.spawn(run, name)
				end)
				b.Size = UDim2.fromScale(0.92 / #list - 0.01, 0.062)
				b.Position = UDim2.fromScale(0.045 + (i - 1) * 0.92 / #list, y)
				b.ZIndex = 21
			end
		end
		-- Le rôle que tu auras à la prochaine partie, pour tester chacun
		line(ROLES, 0.62, Ui.Color.blue, function(name)
			ui.send("testRole", name)
			ui.toast({ k = "menu.test.role", role = t("role.name." .. name) }, 5)
		end)
		line(EVENTS, 0.84, VIOLET, function(name)
			if not Events.rehearse(name) then
				ui.toast("menu.test.arena", 5)
			end
		end)
		line({ "prologue", "win", "lose", "report", "DIAGNOSTIC" }, 0.915, GREEN, function(name)
			if name == "DIAGNOSTIC" then
				Doctor.toggle(ui.gui)
			else
				ui.rehearse(name)
			end
		end)
		line(SCENES, 0.69, Ui.Color.red, function(name)
			Mutation.rehearse(ui.overlay, name)
		end)
		line(SCARES, 0.765, VIOLET, function(name)
			task.wait(1) -- le temps de se remettre à marcher
			if not Haunts.rehearse(name) then
				ui.toast("menu.test.fail", 5)
			end
		end)
	end

	local open = ui.button(ui.gui, "☰", GREY, function()
		show(not panel.Visible)
	end)
	open.Position = UDim2.fromScale(0.02, 0.02)
	open.Size = UDim2.fromScale(0.045, 0.07)
	open.BackgroundTransparency = 0.4

	UserInputService.InputBegan:Connect(function(input)
		if (input.KeyCode == Enum.KeyCode.P or input.KeyCode == Enum.KeyCode.ButtonSelect) and ui.gui.Enabled and not UserInputService:GetFocusedTextBox() then
			show(not panel.Visible)
		end
	end)

	local loaded = false
	function Menu.load(value) -- choix sauvegardé, appliqué une fois à l'arrivée
		if not loaded then
			loaded = true
			hidden = value
			draw()
		end
	end
	draw()
end

return Menu
