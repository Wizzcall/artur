-- Interface, caméra et entrées du joueur
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local SocialService = game:GetService("SocialService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Texts = require(ReplicatedStorage.Shared:WaitForChild("Texts"))

local player = Players.LocalPlayer
local toClient = ReplicatedStorage:WaitForChild("ToClient")
local toServer = ReplicatedStorage:WaitForChild("ToServer")

local language = if string.sub(string.lower(player.LocaleId), 1, 2) == "fr" then "fr" else "en"
local function t(message)
	return Texts.get(language, message)
end

local INK = Color3.fromRGB(14, 12, 20)
local RED = Color3.fromRGB(225, 45, 55)
local GREEN = Color3.fromRGB(60, 200, 110)
local BLUE = Color3.fromRGB(60, 130, 235)
local ORANGE = Color3.fromRGB(235, 135, 35)
local WHITE = Color3.new(1, 1, 1)

-- ===== Construction de l'interface =====
local gui = Instance.new("ScreenGui")
gui.Name = "GameUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Parent = player:WaitForChild("PlayerGui")

local overlayGui = Instance.new("ScreenGui") -- plein écran, au-dessus de tout
overlayGui.Name = "Overlay"
overlayGui.ResetOnSpawn = false
overlayGui.IgnoreGuiInset = true
overlayGui.DisplayOrder = 10
overlayGui.Parent = player.PlayerGui

local function style(object, maxText)
	object.Font = Enum.Font.GothamBlack
	object.TextColor3 = WHITE
	object.TextScaled = true
	object.TextWrapped = true
	object.BorderSizePixel = 0
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxText
	limit.Parent = object
end

local function round(object, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = object
end

local function label(parent, position, size, maxText, background)
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0)
	t.Position = position
	t.Size = size
	t.BackgroundColor3 = background or INK
	t.BackgroundTransparency = if background then 0.25 else 1
	t.Text = ""
	style(t, maxText)
	round(t, 10)
	t.Parent = parent
	return t
end

local function button(parent, text, color, callback)
	local b = Instance.new("TextButton")
	b.BackgroundColor3 = color
	b.Text = text
	style(b, 26)
	round(b, 12)
	b.Parent = parent
	b.Activated:Connect(callback)
	return b
end

local title = label(gui, UDim2.fromScale(0.5, 0.02), UDim2.fromScale(0.5, 0.08), 40)
title.TextStrokeTransparency = 0.4
local subtitle = label(gui, UDim2.fromScale(0.5, 0.1), UDim2.fromScale(0.5, 0.05), 20)
subtitle.TextStrokeTransparency = 0.5
local timer = label(gui, UDim2.fromScale(0.5, 0.155), UDim2.fromScale(0.09, 0.055), 28, INK)
local progress = label(gui, UDim2.fromScale(0.88, 0.02), UDim2.fromScale(0.2, 0.055), 20, INK)
progress.Visible = false
local role = label(gui, UDim2.fromScale(0.5, 0.86), UDim2.fromScale(0.5, 0.08), 20, INK)
role.Visible = false
local toast = label(gui, UDim2.fromScale(0.5, 0.25), UDim2.fromScale(0.5, 0.06), 24, INK)
toast.Visible = false

-- Panneau central : questions, réponses et votes
local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 1)
panel.Position = UDim2.fromScale(0.5, 0.84)
panel.Size = UDim2.fromScale(0.7, 0.2)
panel.BackgroundTransparency = 1
panel.Visible = false
panel.Parent = gui
local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0.02, 0)
layout.Parent = panel

local function clearPanel()
	for _, child in panel:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	panel.Visible = false
end

-- choices = { { texte, couleur, valeur } } ; un clic envoie `kind` au serveur
local function showChoices(kind, choices)
	clearPanel()
	local buttons = {}
	for i, choice in choices do
		local b
		b = button(panel, choice[1], choice[2], function()
			toServer:FireServer(kind, choice[3])
			for _, other in buttons do
				other.BackgroundTransparency = if other == b then 0 else 0.65
			end
		end)
		b.LayoutOrder = i
		b.Size = UDim2.fromScale(0.94 / #choices - 0.02, 0.7)
		table.insert(buttons, b)
	end
	panel.Visible = true
end

-- Pouvoirs du Double (boutons tactiles + touches F et R, gâchettes à la manette)
local powers = Instance.new("Frame")
powers.AnchorPoint = Vector2.new(1, 0.5)
powers.Position = UDim2.fromScale(0.98, 0.45)
powers.Size = UDim2.fromScale(0.16, 0.22)
powers.BackgroundTransparency = 1
powers.Visible = false
powers.Parent = gui
local attackButton = button(powers, t("btn.attack"), RED, function()
	toServer:FireServer("attack")
end)
attackButton.Size = UDim2.fromScale(1, 0.46)
local sabotageButton = button(powers, t("btn.sabotage"), Color3.fromRGB(110, 60, 190), function()
	toServer:FireServer("sabotage")
end)
sabotageButton.Size = UDim2.fromScale(1, 0.46)
sabotageButton.Position = UDim2.fromScale(0, 0.54)

-- F et R sont au même endroit en AZERTY et en QWERTY (Q ne l'est pas)
local POWER_KEYS = {
	[Enum.KeyCode.F] = "attack",
	[Enum.KeyCode.ButtonR2] = "attack",
	[Enum.KeyCode.R] = "sabotage",
	[Enum.KeyCode.ButtonL2] = "sabotage",
}
UserInputService.InputBegan:Connect(function(input)
	local power = POWER_KEYS[input.KeyCode]
	if power and powers.Visible and not UserInputService:GetFocusedTextBox() then
		toServer:FireServer(power)
	end
end)

local black = Instance.new("Frame")
black.Size = UDim2.fromScale(1, 1)
black.BackgroundColor3 = Color3.new(0, 0, 0)
black.BackgroundTransparency = 1
black.BorderSizePixel = 0
black.Parent = overlayGui
local big = label(overlayGui, UDim2.fromScale(0.5, 0.3), UDim2.fromScale(0.85, 0.22), 90)
big.TextStrokeTransparency = 0
big.Visible = false
local small = label(overlayGui, UDim2.fromScale(0.5, 0.52), UDim2.fromScale(0.7, 0.08), 34)
small.TextStrokeTransparency = 0.2
small.Visible = false

local function fade(transparency, seconds)
	TweenService:Create(black, TweenInfo.new(seconds), { BackgroundTransparency = transparency }):Play()
end

local overlayToken = 0
local function showBig(text, color, detail, seconds)
	overlayToken += 1
	local token = overlayToken
	big.Text, big.TextColor3, big.Visible = text, color, true
	small.Text, small.Visible = detail or "", detail ~= nil
	task.delay(seconds, function()
		if overlayToken == token then
			big.Visible, small.Visible = false, false
		end
	end)
end

local toastToken = 0
local function showToast(message, seconds)
	toastToken += 1
	local token = toastToken
	toast.Text, toast.Visible = t(message), true
	task.delay(seconds or 3, function()
		if toastToken == token then
			toast.Visible = false
		end
	end)
end

-- ===== Caméra =====
local cameraToken = 0
local function setCamera(cframe)
	cameraToken += 1
	local token = cameraToken
	local camera = workspace.CurrentCamera
	if not cframe then
		camera.CameraType = Enum.CameraType.Custom
		return
	end
	-- Répété, car une réapparition remet la caméra par défaut
	task.spawn(function()
		while cameraToken == token do
			camera = workspace.CurrentCamera
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = cframe
			task.wait(0.2)
		end
	end)
end

-- Spectateur : suit un survivant, le bouton passe au suivant
local spectated, spectateIndex = {}, 1
local nextButton = button(gui, t("btn.next"), Color3.fromRGB(80, 80, 95), function()
	spectateIndex += 1
end)
nextButton.AnchorPoint = Vector2.new(1, 0.5)
nextButton.Position = UDim2.fromScale(0.98, 0.45)
nextButton.Size = UDim2.fromScale(0.16, 0.1)
nextButton.Visible = false

local function updateSpectate()
	local subjects = {}
	for _, model in spectated do
		local humanoid = model.Parent and model:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			table.insert(subjects, humanoid)
		end
	end
	nextButton.Visible = #subjects > 1
	if #subjects > 0 then
		workspace.CurrentCamera.CameraSubject = subjects[(spectateIndex - 1) % #subjects + 1]
	end
end

local function stopSpectate()
	spectated = {}
	nextButton.Visible = false
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		workspace.CurrentCamera.CameraSubject = humanoid
	end
end

-- ===== Ambiance =====
local music = Instance.new("Sound")
music.Name = "Music"
music.Looped = true
music.Parent = SoundService

local function playMusic(phase)
	local track = phase and Config.Music[phase]
	if not track then
		-- La musique du vote ne démarre qu'au vote ; le reste du procès est silencieux
		music:Stop()
		return
	end
	music.SoundId = track[1]
	music.Volume = track[2]
	music:Play()
end

-- Secousse de l'image : agit sur le champ de vision, compatible avec toutes les caméras
local function shake(strength)
	local camera = workspace.CurrentCamera
	camera.FieldOfView = 70 - 18 * strength
	TweenService:Create(camera, TweenInfo.new(0.9, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { FieldOfView = 70 }):Play()
end

local function flash()
	black.BackgroundColor3 = RED
	black.BackgroundTransparency = 0.2
	fade(1, 1.2)
	task.delay(1.3, function()
		black.BackgroundColor3 = Color3.new(0, 0, 0)
	end)
end

-- Textes du décor et des actions, dans la langue du joueur
local function localize(object)
	if object:IsA("TextLabel") and object:GetAttribute("TextKey") then
		object.Text = t(object:GetAttribute("TextKey"))
	elseif object:IsA("ProximityPrompt") and object:GetAttribute("ActionKey") then
		object.ActionText = t(object:GetAttribute("ActionKey"))
		object.ObjectText = t(object:GetAttribute("ObjectKey"))
	end
end
task.spawn(function()
	local map = workspace:WaitForChild("Map")
	map.DescendantAdded:Connect(localize)
	for _, object in map:GetDescendants() do
		localize(object)
	end
end)

-- ===== Lobby : boutique d'effets et invitations =====
local profile = { coins = 0, owned = {}, equipped = "none" }

local lobbyButtons = Instance.new("Frame")
lobbyButtons.AnchorPoint = Vector2.new(0, 0.5)
lobbyButtons.Position = UDim2.fromScale(0.02, 0.45)
lobbyButtons.Size = UDim2.fromScale(0.16, 0.2)
lobbyButtons.BackgroundTransparency = 1
lobbyButtons.Visible = false
lobbyButtons.Parent = gui

local shop = Instance.new("Frame")
shop.AnchorPoint = Vector2.new(0.5, 0.5)
shop.Position = UDim2.fromScale(0.5, 0.55)
shop.Size = UDim2.fromScale(0.56, 0.6)
shop.BackgroundColor3 = INK
shop.BackgroundTransparency = 0.1
shop.Visible = false
shop.Parent = gui
round(shop, 16)
local shopTitle = label(shop, UDim2.fromScale(0.5, 0.03), UDim2.fromScale(0.8, 0.12), 28)
local grid = Instance.new("Frame")
grid.Position = UDim2.fromScale(0.03, 0.18)
grid.Size = UDim2.fromScale(0.94, 0.79)
grid.BackgroundTransparency = 1
grid.Parent = shop
local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.fromScale(0.32, 0.47)
gridLayout.CellPadding = UDim2.fromScale(0.02, 0.05)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = grid

local function drawShop()
	shopTitle.Text = t({ k = "shop.title", coins = profile.coins })
	for _, child in grid:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	for i, effect in Config.Effects do
		local owned = effect.price == 0 or profile.owned[effect.id]
		local status = if profile.equipped == effect.id
			then t("shop.equipped")
			elseif owned then t("shop.equip")
			else effect.price .. " 🪙"
		local color = if profile.equipped == effect.id
			then GREEN
			elseif owned then BLUE
			else Color3.fromRGB(70, 65, 90)
		local card = button(grid, effect.icon .. " " .. t("effect." .. effect.id) .. "\n" .. status, color, function()
			toServer:FireServer("effect", effect.id)
		end)
		card.LayoutOrder = i
	end
end
drawShop()

local shopButton = button(lobbyButtons, t("btn.shop"), Color3.fromRGB(110, 60, 190), function()
	shop.Visible = not shop.Visible
end)
shopButton.Size = UDim2.fromScale(1, 0.46)
local inviteButton = button(lobbyButtons, t("btn.invite"), GREEN, function()
	pcall(function()
		if SocialService:CanSendGameInviteAsync(player) then
			SocialService:PromptGameInvite(player)
		end
	end)
end)
inviteButton.Size = UDim2.fromScale(1, 0.46)
inviteButton.Position = UDim2.fromScale(0, 0.54)

-- ===== Messages du serveur =====
local endsAt = 0
local attackReadyAt = 0
local isDouble = false
local amDead = false
local handlers = {}

function handlers.phase(data)
	title.Text = if data.night > 0 then t({ k = "night", n = data.night }) .. string.upper(t(data.title)) else t(data.title)
	subtitle.Text = t(data.subtitle)
	playMusic(data.phase)
	endsAt = os.clock() + data.duration
	clearPanel()
	powers.Visible = isDouble and not amDead and data.phase == "HUNT"
	if data.phase == "HUNT" then
		attackButton.Visible, sabotageButton.Visible = true, true
		attackReadyAt = os.clock() + Config.AttackDelay
		showBig(string.upper(t(data.title)), RED, t("hunt.big"), 3)
		shake(0.6)
	elseif data.phase == "LOBBY" then
		isDouble, amDead = false, false
		role.Visible, progress.Visible = false, false
		stopSpectate()
	end
	-- Le chat et la liste des joueurs trahiraient le Double
	lobbyButtons.Visible = data.phase == "LOBBY"
	if data.phase ~= "LOBBY" then
		shop.Visible = false
	end
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, data.phase == "LOBBY")
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, data.phase == "LOBBY")
end

function handlers.profile(data)
	profile = data
	drawShop()
end

function handlers.progress(data)
	progress.Visible = true
	progress.Text = t({ k = "progress", fuses = data.fuses, needed = data.needed })
end

function handlers.role(data)
	if data.isDouble ~= nil then
		isDouble = data.isDouble
	end
	role.Text = t(data.text)
	role.BackgroundColor3 = if isDouble then Color3.fromRGB(110, 10, 20) else INK
	role.Visible = true
end

function handlers.carry(data)
	showToast(if data.carrying then "toast.carry" else "toast.placed")
end

function handlers.toast(data)
	showToast(data.text, data.seconds)
end

function handlers.powers(data)
	if data.attackUsed then
		attackButton.Visible = false
	end
	if data.sabotageCooldown then
		sabotageButton.Visible = false
		task.delay(data.sabotageCooldown, function()
			sabotageButton.Visible = true
		end)
	end
	if data.hide then
		powers.Visible = false
	end
end

function handlers.blackout(data)
	if data.on then
		fade(0, 0.4)
		showBig("…", WHITE, t("blackout.sub"), 4)
	else
		fade(1, 0.8)
	end
end

function handlers.question(data)
	local choices = {}
	for i, option in data.options do
		table.insert(choices, { t(option), if data.side == "A" then BLUE else ORANGE, i })
	end
	showChoices("answer", choices)
end

function handlers.answers(data)
	clearPanel()
	for i, side in { "A", "B" } do
		local card = label(panel, UDim2.new(), UDim2.fromScale(0.42, 0.7), 30, if side == "A" then BLUE else ORANGE)
		card.LayoutOrder = i
		card.Text = t({ k = "answers.card", side = side, answer = t(data[side]) })
	end
	panel.Visible = true
end

function handlers.vote()
	showChoices("vote", {
		{ t({ k = "vote.side", side = "A" }), BLUE, "A" },
		{ t("vote.skip"), Color3.fromRGB(80, 80, 95), "SKIP" },
		{ t({ k = "vote.side", side = "B" }), ORANGE, "B" },
	})
end

function handlers.reveal(data)
	clearPanel()
	endsAt = 0
	if not data.side then
		showBig(t("reveal.none"), WHITE, t("reveal.none.sub"), 3)
	else
		showBig(t({ k = "reveal.chosen", side = data.side }), WHITE, t("reveal.wait"), 3)
	end
	task.delay(3, function()
		shake(1)
		if not data.side then
			showBig(t({ k = "reveal.none.end", name = string.upper(data.doubleName) }), RED, t("reveal.none.end.sub"), 4)
		elseif data.wasDouble then
			showBig(t("reveal.double"), GREEN, t({ k = "reveal.double.sub", name = data.doubleName }), 4)
		else
			showBig(t({ k = "reveal.real", name = string.upper(data.name) }), RED, t("reveal.real.sub"), 4)
		end
	end)
end

function handlers.camera(data)
	setCamera(data.cframe)
end

function handlers.dead()
	amDead = true
	powers.Visible = false
	clearPanel()
	role.Text = t("role.dead")
	role.BackgroundColor3 = INK
	showBig(t("dead.big"), RED, nil, 3)
	flash()
	shake(1.2)
end

function handlers.spectate(data)
	spectated = data.models
end

handlers["end"] = function(data)
	clearPanel()
	powers.Visible = false
	playMusic(nil)
	endsAt = os.clock() + data.duration
	title.Text, subtitle.Text = t("end.title"), ""
	if data.winner == "HUMANS" then
		showBig(
			t("end.humans"),
			GREEN,
			t(if data.escaped then "end.escaped" else { k = "end.was", name = data.doubleName }),
			data.duration
		)
	else
		showBig(t("end.double"), RED, t({ k = "end.was", name = data.doubleName }), data.duration)
	end
end

toClient.OnClientEvent:Connect(function(kind, data)
	local handler = handlers[kind]
	if handler then
		handler(data)
	end
end)

-- Réinitialiser son personnage gâcherait la partie
task.spawn(function()
	for _ = 1, 20 do
		if pcall(StarterGui.SetCore, StarterGui, "ResetButtonCallback", false) then
			break
		end
		task.wait(0.5)
	end
end)

while true do
	local left = math.max(0, math.ceil(endsAt - os.clock()))
	if #spectated > 0 then
		updateSpectate()
	end
	if powers.Visible then
		local wait = math.ceil(attackReadyAt - os.clock())
		attackButton.Text = if wait > 0 then t({ k = "btn.attack.wait", n = wait }) else t("btn.attack")
		attackButton.BackgroundTransparency = if wait > 0 then 0.6 else 0
	end
	timer.Text = tostring(left)
	timer.Visible = left > 0
	timer.TextColor3 = if left <= 5 then RED else WHITE
	task.wait(0.1)
end
