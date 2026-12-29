-- Phrases rapides, appareil photo, pouvoirs des fantômes et écoute du vocal
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Extras = {}

local PHRASES = { "alone", "help", "follow", "where", "him", "real", "prints", "trust" }
local TALK = { CALM = true, HUNT = true, PHOTO = true, OPENING = true, QUESTION = true, ANSWERS = true, CROSS = true, VOTE = true, WAR = true }
local HAUNTS = { "door", "lamp", "knock", "write" }
local MIST = 4 -- phrases à écrire sur une vitre
local NUMBERS = {
	[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6, [Enum.KeyCode.Seven] = 7, [Enum.KeyCode.Eight] = 8,
}
local Ui = require(script.Parent:WaitForChild("Ui"))
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Sounds = require(Shared:WaitForChild("Sounds"))
local Sfx = require(Shared:WaitForChild("Sfx"))
local GREY, VIOLET = Ui.Color.grey, Ui.Color.violet

-- ui = { gui, overlay, keys, button, t, send }
function Extras.start(ui)
	local gui, button, t = ui.gui, ui.button, ui.t
	local bubbles, frameParts, photoLight = {}, {}, nil
	local hauntReady, hauntOn = 0, false

	-- ===== Phrases rapides =====
	local menu = Instance.new("Frame")
	menu.Name = "Phrases"
	menu:SetAttribute("Cursor", true) -- ouvert, il libère la souris
	menu.AnchorPoint = Vector2.new(0.5, 0.5)
	menu.Position = UDim2.fromScale(0.5, 0.6)
	menu.Size = UDim2.fromScale(0.62, 0.26)
	menu.BackgroundTransparency = 1
	menu.Visible = false
	menu.ZIndex = 5
	menu.Parent = gui
	local function say(i)
		menu.Visible = false
		ui.send("say", PHRASES[i])
	end
	for i, id in PHRASES do
		local b = button(menu, i .. ". " .. t("say." .. id), GREY, function()
			say(i)
		end)
		b.Size = UDim2.fromScale(0.24, 0.46)
		b.Position = UDim2.fromScale(((i - 1) % 4) * 0.253, math.floor((i - 1) / 4) * 0.52)
		b.ZIndex = 6
	end
	local function toggleMenu()
		menu.Visible = not menu.Visible
	end
	local sayButton = button(ui.keys, t("btn.say"), GREY, toggleMenu)
	sayButton.AnchorPoint = Vector2.new(0, 0.5)
	sayButton.Position = UDim2.fromScale(0.16, 0.62)
	sayButton.Size = UDim2.fromScale(0.13, 0.075)
	sayButton.Visible = false

	function Extras.bubble(data)
		local head = data.model and data.model:FindFirstChild("Head")
		if not head then
			return
		end
		if bubbles[data.model] then
			bubbles[data.model]:Destroy()
		end
		local bubble = Instance.new("BillboardGui")
		bubble.Name = "Say"
		bubble.Adornee = head
		bubble.Size = UDim2.new(6, 40, 1.4, 12)
		bubble.StudsOffset = Vector3.new(0, 3.6, 0)
		bubble.LightInfluence = 0
		bubble.MaxDistance = 60 -- cachée par les murs : une bulle ne montre pas où est quelqu'un
		bubble.ResetOnSpawn = false
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundColor3 = Color3.fromRGB(245, 243, 235)
		text.BackgroundTransparency = 0.1
		text.TextColor3 = Color3.fromRGB(20, 18, 26)
		text.Font = Enum.Font.GothamBold
		text.TextScaled = true
		text.Text = t("say." .. data.id)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.3, 0)
		corner.Parent = text
		text.Parent = bubble
		bubble.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		bubbles[data.model] = bubble
		task.delay(3, function()
			if bubbles[data.model] == bubble then
				bubbles[data.model] = nil
			end
			bubble:Destroy()
		end)
	end

	-- ===== Appareil photo =====
	local holding = false
	local photoButton = button(ui.keys, t("btn.photo"), VIOLET, function()
		ui.send("photo", workspace.CurrentCamera.CFrame.LookVector)
	end)
	photoButton.AnchorPoint = Vector2.new(1, 0.5)
	photoButton.Position = UDim2.fromScale(0.98, 0.665)
	photoButton.Size = UDim2.fromScale(0.17, 0.08)
	photoButton.Visible = false

	-- Le cliché plein écran, dans un cadre blanc de Polaroid
	function Extras.photo(data)
		for _, part in frameParts do
			part:Destroy()
		end
		table.clear(frameParts)
		if photoLight then
			photoLight:Destroy()
			photoLight = nil
		end
		if not data.cframe then
			return
		end
		for _, edge in { { 0, 0, 1, 0.04 }, { 0, 0.84, 1, 0.16 }, { 0, 0, 0.03, 1 }, { 0.97, 0, 0.03, 1 } } do
			local side = Instance.new("Frame")
			side.Position = UDim2.fromScale(edge[1], edge[2])
			side.Size = UDim2.fromScale(edge[3], edge[4])
			side.BackgroundColor3 = Color3.fromRGB(236, 232, 220)
			side.BorderSizePixel = 0
			side.ZIndex = 0
			side.Parent = ui.overlay
			table.insert(frameParts, side)
		end
		-- Le même son pour toutes les photos : il ne dit rien de ce qu'elle prouve
		Sfx.play(Sounds.Camera, 1.6, nil, 1)
		Sfx.play(Sounds.Haunt.sting, 1.3, nil, 0.9)
		Sfx.play(Sounds.Monster.layer, 0.9, nil, 0.6, 8)
		local flash = Instance.new("Frame")
		flash.Size = UDim2.fromScale(1, 1)
		flash.BackgroundColor3 = Color3.new(1, 1, 1)
		flash.BorderSizePixel = 0
		flash.Parent = ui.overlay
		table.insert(frameParts, flash)
		TweenService:Create(flash, TweenInfo.new(0.7), { BackgroundTransparency = 1 }):Play()
		-- La lumière du flash, sinon la pièce éteinte serait noire
		photoLight = Instance.new("Part")
		photoLight.Name = "PhotoLight"
		photoLight.Anchored, photoLight.CanCollide, photoLight.CanQuery = true, false, false
		photoLight.Transparency, photoLight.Size = 1, Vector3.one * 0.2
		photoLight.CFrame = data.cframe
		local light = Instance.new("SpotLight")
		light.Angle, light.Range, light.Brightness, light.Shadows = 100, 55, 4, true
		light.Face = Enum.NormalId.Front
		light.Parent = photoLight
		photoLight.Parent = workspace
	end

	function Extras.camera(on)
		holding = on
		photoButton.Visible = on and gui.Enabled
	end

	-- ===== Fantômes =====
	local ghostBar = Instance.new("Frame")
	ghostBar.AnchorPoint = Vector2.new(0, 0.5)
	ghostBar.Position = UDim2.fromScale(0.02, 0.5)
	ghostBar.Size = UDim2.fromScale(0.2, 0.3)
	ghostBar.BackgroundTransparency = 1
	ghostBar.Visible = false
	ghostBar.Parent = ui.keys
	local writing = Instance.new("Frame")
	writing.Name = "Mist"
	writing.AnchorPoint, writing.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.62)
	writing.Size, writing.BackgroundTransparency = UDim2.fromScale(0.62, 0.12), 1
	writing.Visible = false
	writing.Parent = gui
	local function haunt(i, word)
		local subject = workspace.CurrentCamera.CameraSubject
		local near = Extras.near(subject)
		if os.clock() >= hauntReady and near then
			if HAUNTS[i] == "write" and not word then
				writing.Visible = not writing.Visible
				return
			end
			writing.Visible = false
			ui.send("haunt", { kind = HAUNTS[i], model = near, word = word })
		end
	end
	for i = 1, MIST do
		local b = button(writing, i .. ". " .. t("mist." .. i), GREY, function()
			haunt(#HAUNTS, i)
		end)
		b.Size, b.Position = UDim2.fromScale(0.24, 1), UDim2.fromScale((i - 1) * 0.253, 0)
	end
	local ghostButtons = {}
	for i, kind in HAUNTS do
		local b = button(ghostBar, t("btn.haunt." .. kind), VIOLET, function()
			haunt(i)
		end)
		b.Size = UDim2.fromScale(1, 0.22)
		b.Position = UDim2.fromScale(0, (i - 1) * 0.26)
		ghostButtons[i] = b
	end
	function Extras.haunted(seconds)
		hauntReady = os.clock() + seconds
		for _, b in ghostButtons do
			b.BackgroundTransparency = 0.65
		end
		task.delay(seconds, function()
			for _, b in ghostButtons do
				b.BackgroundTransparency = 0
			end
		end)
	end

	-- Appelé à chaque phase, et à la mort
	function Extras.phase(phase, inRound, dead)
		sayButton.Visible = inRound and not dead and TALK[phase] == true
		menu.Visible = false
		photoButton.Visible = holding and inRound and not dead and phase == "HUNT"
		hauntOn = inRound and dead and phase == "HUNT"
		ghostBar.Visible = hauntOn
		writing.Visible = false
	end

	UserInputService.InputBegan:Connect(function(input)
		if UserInputService:GetFocusedTextBox() or not gui.Enabled then
			return
		end
		local number = NUMBERS[input.KeyCode]
		if input.KeyCode == Enum.KeyCode.B or input.KeyCode == Enum.KeyCode.DPadRight then
			if sayButton.Visible then
				toggleMenu()
			end
		elseif input.KeyCode == Enum.KeyCode.C or input.KeyCode == Enum.KeyCode.DPadLeft then
			if photoButton.Visible then
				ui.send("photo", workspace.CurrentCamera.CFrame.LookVector)
			end
		elseif number and menu.Visible then
			say(number)
		elseif number and writing.Visible and number <= MIST then
			haunt(#HAUNTS, number)
		elseif number and number <= #HAUNTS and hauntOn then
			haunt(number)
		end
	end)

	-- ===== Vocal : nos oreilles sont sur la caméra (voir src/server/Voice.luau) =====
	pcall(function()
		local listener = Instance.new("AudioListener")
		listener.Name = "VoiceListener"
		local output = Instance.new("AudioDeviceOutput")
		output.Parent = listener
		local wire = Instance.new("Wire")
		wire.SourceInstance, wire.TargetInstance = listener, output
		wire.Parent = listener
		listener.Parent = workspace.CurrentCamera
	end)
end

return Extras
