-- Menu principal (trois barres, ou touche P) : boutons à l'écran, rappel des touches, et dans Studio,
-- de quoi revoir chaque scène sans lancer de partie.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Doctor = require(script.Parent:WaitForChild("Doctor"))
local Events = require(script.Parent:WaitForChild("Events"))
local Haunts = require(script.Parent:WaitForChild("Haunts"))
local Mutation = require(script.Parent:WaitForChild("Mutation"))

local Sfx = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Sfx"))

local Menu = {}

local Ui = require(script.Parent:WaitForChild("Ui"))

local GREY, GREEN, VIOLET = Ui.Color.grey, Ui.Color.green, Ui.Color.violet
local JUMPS = { "2", "3", "WAR" }
local SCENES = { "stand", "ceiling", "mirror", "door", "crawl" }
local ROLES = { "DETECTIVE", "MEDIUM", "GUARD", "KILLER", "BEAST", "DOUBLE", "TARGET", "RANDOM" }
local SCARES = { "wave", "torch", "steps" }
local EVENTS = { "fog", "lock", "alarm", "thing" }

-- ui = { gui, overlay, keys, button, label, t, send, opened, film }
function Menu.start(ui)
	local t, studio = ui.t, RunService:IsStudio()
	-- Sans clavier ni manette, cacher les boutons rendrait le jeu injouable
	local function touchOnly()
		return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled and not UserInputService.GamepadEnabled
	end

	local panel, body = Ui.window(ui.gui, t("menu.title"), UDim2.fromScale(0.44, 0.78), 20)
	panel.Name = "Menu"
	panel.Visible = false

	Ui.section(body, t("menu.game"))
	Ui.link(body, t("menu.roles"), t("menu.roles.sub"), function()
		panel.Visible = false
		ui.roles()
	end)
	-- Aides pour débutants : on peut les couper, ou les revoir plus tard
	local setTips = Ui.switch(body, t("menu.tips"), t("menu.tips.sub"), ui.tips.enabled(), function(on)
		ui.tips.set(on)
	end)
	Ui.section(body, t("menu.screen"))
	local hidden = false
	local setKeys
	local function draw()
		local off = hidden and not touchOnly()
		ui.keys.Visible = not off
		setKeys(not off)
	end
	setKeys = Ui.switch(body, t("menu.keys"), t(if touchOnly() then "menu.keys.touch" else "menu.keys.sub"), true, function(on)
		if not touchOnly() then
			hidden = not on
			ui.send("hideKeys", hidden)
			if hidden then
				ui.toast("toast.keys", 5)
			end
		end
		draw()
	end)
	local setView = Ui.switch(body, t("menu.first"), t("menu.first.sub"), ui.view.first, function(on)
		ui.view.set(on)
	end)
	local told = ui.view.changed
	ui.view.changed = function(on)
		if told then
			told(on)
		end
		setView(on)
	end
	Ui.switch(body, t("menu.lag"), t("menu.lag.sub"), false, function(on)
		Sfx.lag = if on then 0.18 else 0
	end)
	if not touchOnly() then -- sans clavier, on ne pourrait plus revenir en arrière
		Ui.link(body, t("menu.film"), t("menu.film.sub"), function()
			panel.Visible = false
			ui.film()
		end)
	end
	Ui.section(body, t("menu.controls"))
	Ui.text(body, t("menu.help"))

	local function show(on)
		panel.Visible = on
		if on then
			ui.opened()
			draw()
			setTips(ui.tips.enabled())
		end
	end

	if studio then
		Ui.section(body, t("menu.test"))
		local function line(list, color, run)
			local grid = Instance.new("Frame")
			grid.Size, grid.BackgroundTransparency, grid.ZIndex = UDim2.new(1, -10, 0, 42), 1, body.ZIndex + 1
			local n = (body:GetAttribute("Rows") or 0) + 1
			body:SetAttribute("Rows", n)
			grid.LayoutOrder = n
			grid.Parent = body
			for i, name in list do
				local b = ui.button(grid, if list == ROLES then t("role.name." .. name) elseif list == JUMPS then t("menu.jump." .. name) else name, color, function()
					show(false)
					task.spawn(run, name)
				end)
				b.Size = UDim2.new(1 / #list, -6, 1, 0)
				b.Position = UDim2.new((i - 1) / #list, 3, 0, 0)
				b.ZIndex = body.ZIndex + 2
			end
		end
		-- Le rôle que tu auras à la prochaine partie, pour tester chacun
		line(ROLES, Ui.Color.blue, function(name)
			ui.send("testRole", name)
			ui.toast({ k = "menu.test.role", role = t("role.name." .. name) }, 5)
		end)
		-- Commencer la prochaine partie plus loin
		line(JUMPS, Ui.Color.orange, function(name)
			ui.send("testJump", name)
			ui.toast("menu.test.jump", 6)
		end)
		line(EVENTS, VIOLET, function(name)
			if not Events.rehearse(name) then
				ui.toast("menu.test.arena", 5)
			end
		end)
		line({ "prologue", "win", "lose", "report", "DIAGNOSTIC" }, GREEN, function(name)
			if name == "DIAGNOSTIC" then
				Doctor.toggle(ui.gui)
			else
				ui.rehearse(name)
			end
		end)
		line(SCENES, Ui.Color.red, function(name)
			Mutation.rehearse(ui.overlay, name)
		end)
		line(SCARES, VIOLET, function(name)
			task.wait(1) -- le temps de se remettre à marcher
			if not Haunts.rehearse(name) then
				ui.toast("menu.test.fail", 5)
			end
		end)
	end

	local open = Ui.glass(ui.button(ui.gui, "", GREY, function()
		show(not panel.Visible)
	end), GREY)
	open.Position, open.Size = UDim2.new(0, 14, 0, 10), UDim2.fromOffset(46, 46)
	Ui.burger(open, open.ZIndex + 1)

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
