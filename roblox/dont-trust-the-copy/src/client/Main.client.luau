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
local Ui = require(script.Parent:WaitForChild("Ui"))
local Haunts = require(script.Parent:WaitForChild("Haunts"))
local Terror = require(script.Parent:WaitForChild("Terror"))
local View = require(script.Parent:WaitForChild("View"))
local Footsteps = require(script.Parent:WaitForChild("Footsteps"))
local Music = require(script.Parent:WaitForChild("Music"))
local MiniGames = require(script.Parent:WaitForChild("MiniGames"))
local Mutation = require(script.Parent:WaitForChild("Mutation"))
local Torch = require(script.Parent:WaitForChild("Torch"))
local Events = require(script.Parent:WaitForChild("Events"))
local Extras = require(script.Parent:WaitForChild("Extras"))
local Codes = require(script.Parent:WaitForChild("Codes"))
local Mirror = require(script.Parent:WaitForChild("Mirror"))
local Prowler = require(script.Parent:WaitForChild("Prowler"))
local Sneak = require(script.Parent:WaitForChild("Sneak"))
local Creature = require(ReplicatedStorage.Shared:WaitForChild("Creature"))
local Sounds = require(ReplicatedStorage.Shared:WaitForChild("Sounds"))
local Sfx = require(ReplicatedStorage.Shared:WaitForChild("Sfx"))
local Faces = require(script.Parent:WaitForChild("Faces"))
local Finale = require(script.Parent:WaitForChild("Finale"))
local Locker = require(script.Parent:WaitForChild("Locker"))
local Report = require(script.Parent:WaitForChild("Report"))
local Tips = require(script.Parent:WaitForChild("Tips"))
local Menu = require(script.Parent:WaitForChild("Menu"))
local Jobs = require(script.Parent:WaitForChild("Jobs"))
local Weather = require(script.Parent:WaitForChild("Weather"))
local Detail = require(script.Parent:WaitForChild("Detail"))
local Flames = require(script.Parent:WaitForChild("Flames"))
local Materials = require(script.Parent:WaitForChild("Materials"))
local Paintings = require(script.Parent:WaitForChild("Paintings"))
local Rumble = require(script.Parent:WaitForChild("Rumble"))
local Duet = require(script.Parent:WaitForChild("Duet"))
local Prologue = require(script.Parent:WaitForChild("Prologue"))
local Beast = require(script.Parent:WaitForChild("Beast"))
local Ghosts = require(script.Parent:WaitForChild("Ghosts"))
local Finals = require(script.Parent:WaitForChild("Finals"))
local Sculpt = require(script.Parent:WaitForChild("Sculpt"))
Sculpt.start()
Mutation.start()

local player = Players.LocalPlayer
local toClient = ReplicatedStorage:WaitForChild("ToClient")
local toServer = ReplicatedStorage:WaitForChild("ToServer")

local language = if string.sub(string.lower(player.LocaleId), 1, 2) == "fr" then "fr" else "en"
local function t(message)
	return Texts.get(language, message)
end

local C = Ui.Color
local INK, RED, GREEN, BLUE, ORANGE, WHITE, VIOLET, GREY = C.ink, C.red, C.green, C.blue, C.orange, C.paper, C.violet, C.grey
local label, button = Ui.label, Ui.button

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

local hud = Ui.hud(gui, t)
local title, subtitle, timer = hud.title, hud.subtitle, hud.timer
local job, memo, taskLabel, role, toast = hud.job, hud.memo, hud.task, hud.role, hud.toast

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
local function showChoices(kind, choices, onPick)
	clearPanel()
	local buttons = {}
	for i, choice in choices do
		local b
		b = button(panel, choice[1], choice[2], function()
			toServer:FireServer(kind, choice[3])
			if onPick then
				onPick(choice[3])
			end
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

-- Tous les boutons qui ont une touche vont dans ce calque : le menu peut le cacher
local keysLayer = Instance.new("Frame")
keysLayer.Name = "Keys"
keysLayer.Size = UDim2.fromScale(1, 1)
keysLayer.BackgroundTransparency = 1
keysLayer.Parent = gui

-- Pouvoirs du Double (boutons tactiles + touches F, R, G, T et V, gâchettes à la manette)
local powers = Instance.new("Frame")
powers.AnchorPoint = Vector2.new(1, 0.5)
powers.Position = UDim2.fromScale(0.98, 0.4)
powers.Size = UDim2.fromScale(0.17, 0.4)
powers.BackgroundTransparency = 1
powers.Visible = false
powers.Parent = keysLayer
local powerButtons = {}
-- Le Double et le Tueur n'ont pas les mêmes boutons, mais les mêmes emplacements
local SLOTS = {
	attack = 1, sabotage = 2, lock = 3, scream = 4, scare = 5, trap = 3, doll = 4,
	beastTurn = 2, beastLeap = 3, beastEcho = 4, beastClimb = 5,
}
local KITS = {
	double = { attack = true, sabotage = true, lock = true, scream = true, scare = true },
	killer = { attack = true, trap = true, doll = true },
	-- Le Double en mode difficile : R le transforme, comme son complice. Saboter passe sur V.
	mask = { attack = true, beastTurn = true, lock = true, scream = true, sabotage = true },
	beast = { attack = true, beastTurn = true, beastLeap = true, beastEcho = true, beastClimb = true },
}
local kit = {}
for power, i in SLOTS do
	local b = button(powers, t("btn." .. power), if power == "attack" then RED else VIOLET, function()
		toServer:FireServer(power)
	end)
	b.Size = UDim2.fromScale(1, 0.19)
	b.Position = UDim2.fromScale(0, (i - 1) * 0.21)
	powerButtons[power] = b
end
local attackButton = powerButtons.attack
-- Mêmes touches pour tous : F, R, G, T, V. Ce qu'elles font dépend du rôle.
local SAME_KEY = {
	[KITS.killer] = { lock = "trap", scream = "doll" },
	[KITS.mask] = { sabotage = "beastTurn", scare = "sabotage" },
	[KITS.beast] = { sabotage = "beastTurn", lock = "beastLeap", scream = "beastEcho", scare = "beastClimb" },
}
local readyAt = {} -- pouvoir -> quand il revient
local struck = false -- l'attaque humaine de la nuit est partie
-- La Bête n'a qu'un bouton tant qu'elle est humaine : se transformer
local function usable(power)
	if os.clock() < (readyAt[power] or 0) or (power == "attack" and struck and kit ~= KITS.beast) then
		return false
	end
	return kit[power] == true and (kit ~= KITS.beast or power == "beastTurn" or Beast.on())
end

-- Lampe de poche, pour tout le monde
local torchButton = button(keysLayer, "", GREY, function()
	toServer:FireServer("torch")
end)
torchButton.AnchorPoint = Vector2.new(0, 0.5)
torchButton.Position = UDim2.fromScale(0.02, 0.62)
torchButton.Size = UDim2.fromScale(0.13, 0.075)
torchButton.Visible = false

-- Marcher sans bruit : le Traqueur chasse à l'oreille
local sneakButton
sneakButton = button(keysLayer, t("btn.sneak"), GREY, function()
	Sneak.toggle()
end)
sneakButton.AnchorPoint = Vector2.new(0, 0.5)
sneakButton.Position = UDim2.fromScale(0.02, 0.71)
sneakButton.Size = UDim2.fromScale(0.13, 0.075)
sneakButton.Visible = false
Sneak.start(sneakButton)

-- Vue : dans ses yeux, ou de dos
local viewButton = button(keysLayer, t("btn.view.out"), GREY, function()
	View.set(not View.first)
end)
viewButton.AnchorPoint = Vector2.new(0, 0.5)
viewButton.Position = UDim2.fromScale(0.02, 0.8)
viewButton.Size = UDim2.fromScale(0.13, 0.075)
viewButton.Visible = false
View.changed = function(first)
	viewButton.Text = t(if first then "btn.view.out" else "btn.view.in")
end

-- F, R, G, T et V sont au même endroit en AZERTY et en QWERTY (Q ne l'est pas)
local POWER_KEYS = {
	[Enum.KeyCode.F] = "attack",
	[Enum.KeyCode.ButtonR2] = "attack",
	[Enum.KeyCode.R] = "sabotage",
	[Enum.KeyCode.ButtonL2] = "sabotage",
	[Enum.KeyCode.G] = "lock",
	[Enum.KeyCode.ButtonL1] = "lock",
	[Enum.KeyCode.T] = "scream",
	[Enum.KeyCode.ButtonR1] = "scream",
	[Enum.KeyCode.V] = "scare",
	[Enum.KeyCode.DPadUp] = "scare",
}
UserInputService.InputBegan:Connect(function(input)
	if (input.KeyCode == Enum.KeyCode.X or input.KeyCode == Enum.KeyCode.DPadDown) and torchButton.Visible and not UserInputService:GetFocusedTextBox() then
		toServer:FireServer("torch")
	end
	local power = POWER_KEYS[input.KeyCode]
	power = (SAME_KEY[kit] or {})[power or ""] or power
	if power and usable(power) and powers.Visible and not UserInputService:GetFocusedTextBox() then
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
	-- Les couleurs des boutons sont sourdes : en grand titre, on les éclaire
	big.Text, big.TextColor3, big.Visible = text, color:Lerp(Color3.new(1, 1, 1), 0.3), true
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
local nextButton = button(gui, t("btn.next"), GREY, function()
	spectateIndex += 1
end)
nextButton.AnchorPoint = Vector2.new(1, 0.5)
nextButton.Position = UDim2.fromScale(0.98, 0.45)
nextButton.Size = UDim2.fromScale(0.16, 0.1)
nextButton.Visible = false

-- Mort, on marche d'abord soi-même dans la maison ; le bouton passe ensuite aux yeux des vivants
local function updateSpectate()
	local own = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local subjects = if own and player.Character:GetAttribute("Ghost") then { own } else {}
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
	Ghosts.see(false)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		workspace.CurrentCamera.CameraSubject = humanoid
	end
end

-- ===== Ambiance =====
-- Secousse de l'image : agit sur le champ de vision, compatible avec toutes les caméras
local function shake(strength)
	local camera = workspace.CurrentCamera
	camera.FieldOfView = 70 - 18 * strength
	TweenService:Create(camera, TweenInfo.new(0.9, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { FieldOfView = 70 }):Play()
end

local function flash(color)
	black.BackgroundColor3 = color or RED
	black.BackgroundTransparency = 0.2
	fade(1, 1.2)
	task.delay(1.3, function()
		black.BackgroundColor3 = Color3.new(0, 0, 0)
	end)
end

-- Textes du décor et des actions, dans la langue du joueur
local function localize(object)
	if object:IsA("TextLabel") and object:GetAttribute("TextKey") then
		local level = object:GetAttribute("Level")
		object.Text = (if level then "⭐ " .. level .. " · " else "") .. t(object:GetAttribute("TextKey"))
	elseif object:IsA("ProximityPrompt") and object:GetAttribute("ActionKey") then
		object.ActionText = t(object:GetAttribute("ActionKey"))
		object.ObjectText = t(object:GetAttribute("ObjectKey"))
	end
end
local function follow(object)
	localize(object)
	if object:IsA("ProximityPrompt") then -- « Ouvrir » devient « Fermer »
		object:GetAttributeChangedSignal("ActionKey"):Connect(function()
			localize(object)
		end)
	end
end
task.spawn(function()
	local map = workspace:WaitForChild("Map")
	map.DescendantAdded:Connect(follow)
	for _, object in map:GetDescendants() do
		follow(object)
	end
end)

-- Le titre au-dessus des têtes, au lobby
local function rankAdded(object)
	if object.Name == "RankText" then
		localize(object)
	end
end
workspace.DescendantAdded:Connect(rankAdded)
for _, other in Players:GetPlayers() do
	for _, object in if other.Character then other.Character:GetDescendants() else {} do
		rankAdded(object)
	end
end

-- ===== Emotes du procès =====
-- Gestes R15 par défaut de Roblox
local GESTURES = {
	pointA = "rbxassetid://507770453",
	pointB = "rbxassetid://507770453",
	laugh = "rbxassetid://507770818",
	clap = "rbxassetid://507770677",
	scared = "rbxassetid://507770239",
}
local function playEmote(id)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator or not GESTURES[id] then
		return
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = GESTURES[id]
	local track = animator:LoadAnimation(animation)
	track.Priority = Enum.AnimationPriority.Action
	track.Looped = false
	track:Play()
	task.delay(2, function()
		track:Stop(0.2)
		track:Destroy()
	end)
end

local emoteBar = Instance.new("Frame")
emoteBar.AnchorPoint = Vector2.new(0, 0.5)
emoteBar.Position = UDim2.fromScale(0.02, 0.45)
emoteBar.Size = UDim2.fromScale(0.09, 0.45)
emoteBar.BackgroundTransparency = 1
emoteBar.Visible = false
emoteBar.Parent = gui
for i, emote in { { "pointA", "👉 A" }, { "pointB", "👉 B" }, { "scared", "😱" }, { "laugh", "😂" }, { "clap", "👏" } } do
	local b = button(emoteBar, emote[2], GREY, function()
		toServer:FireServer("emote", emote[1])
	end)
	b.Size = UDim2.fromScale(1, 0.18)
	b.Position = UDim2.fromScale(0, (i - 1) * 0.205)
end

-- ===== Détective =====
local detectiveButton = button(gui, t("btn.detective"), VIOLET, function()
	toServer:FireServer("detective")
end)
detectiveButton.AnchorPoint = Vector2.new(1, 0.5)
detectiveButton.Position = UDim2.fromScale(0.98, 0.3)
detectiveButton.Size = UDim2.fromScale(0.2, 0.09)
detectiveButton.Visible = false

-- ===== Lobby : boutique d'effets et invitations =====
local profile = { coins = 0, owned = {}, equipped = "none", missions = {}, streak = 0, tomorrow = 0 }

local lobbyButtons = Instance.new("Frame")
lobbyButtons.AnchorPoint = Vector2.new(0, 0.5)
lobbyButtons.Position = UDim2.fromScale(0.02, 0.45)
lobbyButtons.Size = UDim2.fromScale(0.16, 0.4)
lobbyButtons.BackgroundTransparency = 1
lobbyButtons.Visible = false
lobbyButtons.Parent = gui

local shop, shopBody, shopTitle = Ui.window(gui, "", UDim2.fromScale(0.52, 0.66), 10)
shop.Visible = false
local grid = Instance.new("Frame")
grid.Size, grid.AutomaticSize = UDim2.new(1, -10, 0, 0), Enum.AutomaticSize.Y
grid.BackgroundTransparency = 1
grid.Parent = shopBody
local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.new(1 / 3, -8, 0, 92)
gridLayout.CellPadding = UDim2.fromOffset(10, 10)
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
		if effect.passId == 0 then
			continue -- produit pas encore créé dans le Creator Hub
		end
		local owned = profile.owned[effect.id] or (effect.price == 0 and not effect.passId)
		local status = if profile.equipped == effect.id
			then t("shop.equipped")
			elseif owned then t("shop.equip")
			elseif effect.passId then "💎 " .. t("shop.buy")
			else effect.price .. " 🪙"
		local color = if profile.equipped == effect.id
			then GREEN
			elseif owned then BLUE
			else GREY
		local card = button(grid, effect.icon .. " " .. t("effect." .. effect.id) .. "\n" .. status, color, function()
			toServer:FireServer("effect", effect.id)
		end)
		card.LayoutOrder, card.ZIndex = i, 12
	end
	local gold = C.gold:Lerp(INK, 0.45)
	if Config.VipPassId ~= 0 then
		local status = if profile.vip then "✅" else "💎 " .. t("shop.buy")
		local vip = button(grid, t("shop.vip") .. "\n" .. status, gold, function()
			toServer:FireServer("buy", "vip")
		end)
		vip.LayoutOrder, vip.ZIndex = 50, 12
	end
	for i, pack in Config.CoinPacks do
		if pack.productId ~= 0 then
			local coins = button(grid, pack.coins .. " 🪙\n💎 " .. t("shop.buy"), gold, function()
				toServer:FireServer("buy", i)
			end)
			coins.LayoutOrder, coins.ZIndex = 50 + i, 12
		end
	end
end
drawShop()

-- Missions du jour et série de connexions
local missionPanel, missionBody = Ui.window(gui, t("missions.title"), UDim2.fromScale(0.46, 0.66), 10)
missionPanel.Visible = false
local streakLabel = Ui.text(missionBody, "", Color3.fromRGB(110, 62, 20))
local missionRows = {}
for i = 1, 5 do
	local row = Ui.row(missionBody, "", " ")
	-- La jauge : où tu en es, d'un coup d'œil
	local track = Instance.new("Frame")
	track.Position, track.Size = UDim2.new(0, 16, 1, -9), UDim2.new(1, -32, 0, 4)
	track.BackgroundColor3, track.BackgroundTransparency, track.BorderSizePixel, track.ZIndex = C.paper, 0.85, 0, row.ZIndex + 1
	Ui.round(track, 2)
	track.Parent = row
	local fill = Instance.new("Frame")
	fill.BorderSizePixel, fill.ZIndex = 0, row.ZIndex + 2
	Ui.round(fill, 2)
	fill.Parent = track
	missionRows[i] = { row = row, fill = fill }
end

local function drawMissions()
	streakLabel.Text = t({ k = "missions.streak", streak = profile.streak, coins = profile.tomorrow })
	for i, entry in missionRows do
		local mission = profile.missions[i]
		entry.row.Visible = mission ~= nil
		if mission then
			entry.row.Title.Text = (if mission.done then "✅ " else "") .. t({ k = "mission." .. mission.stat, goal = mission.goal })
			entry.row.Detail.Text = mission.progress .. "/" .. mission.goal .. "   +" .. mission.coins .. " 🪙"
			entry.fill.Size = UDim2.fromScale(math.clamp(mission.progress / mission.goal, 0, 1), 1)
			entry.fill.BackgroundColor3 = if mission.done then GREEN else C.gold
		end
	end
end

local shopButton = button(lobbyButtons, t("btn.shop"), VIOLET, function()
	shop.Visible = not shop.Visible
	missionPanel.Visible = false
	Locker.toggle(false)
	Codes.toggle(false)
end)
Ui.glass(shopButton, VIOLET)
shopButton.Size = UDim2.fromScale(1, 0.22)
local lockerButton = button(lobbyButtons, t("btn.locker"), RED, function()
	shop.Visible, missionPanel.Visible = false, false
	Locker.toggle()
	Codes.toggle(false)
end)
Ui.glass(lockerButton, RED)
lockerButton.Size = UDim2.fromScale(1, 0.22)
lockerButton.Position = UDim2.fromScale(0, 0.26)
local missionButton = button(lobbyButtons, t("btn.missions"), ORANGE, function()
	missionPanel.Visible = not missionPanel.Visible
	shop.Visible = false
	Locker.toggle(false)
	Codes.toggle(false)
end)
Ui.glass(missionButton, ORANGE)
missionButton.Size = UDim2.fromScale(1, 0.22)
missionButton.Position = UDim2.fromScale(0, 0.52)
local inviteButton = button(lobbyButtons, t("btn.invite"), GREEN, function()
	pcall(function()
		if SocialService:CanSendGameInviteAsync(player) then
			SocialService:PromptGameInvite(player)
		end
	end)
end)
Ui.glass(inviteButton, GREEN)
inviteButton.Size = UDim2.fromScale(1, 0.22)
inviteButton.Position = UDim2.fromScale(0, 0.78)
local codeButton = button(lobbyButtons, t("btn.codes"), GREY, function()
	shop.Visible, missionPanel.Visible = false, false
	Locker.toggle(false)
	Codes.toggle()
end)
Ui.glass(codeButton, GREY)
codeButton.Size = UDim2.fromScale(1, 0.22)
codeButton.Position = UDim2.fromScale(0, 1.04)

Extras.start({
	gui = gui,
	overlay = overlayGui,
	keys = keysLayer,
	button = button,
	t = t,
	send = function(kind, value)
		toServer:FireServer(kind, value)
	end,
})

local tools = {
	toast = function(...)
		showToast(...)
	end,
	gui = gui,
	button = button,
	label = label,
	t = t,
	send = function(kind, value)
		toServer:FireServer(kind, value)
	end,
}
Locker.start(tools)
Codes.start(tools)
Report.start(tools)
Tips.start(tools)
Jobs.start(tools)
Weather.start()
Detail.start()
Materials.start()
Flames.start()
Paintings.start()
Rumble.start()
Duet.start(tools)

-- Scène de fin puis bilan. Dans Studio, le menu peut les rejouer sans partie.
local waitingReport = nil
local finaleOn = false
local function playFinale(data, humans, name, detail)
	local built, result = pcall(Finale.play, overlayGui, {
		avatar = data.avatar,
		look = data.look,
		cry = data.cry,
		humans = humans,
	}, {
		before = t("finale.before"),
		name = name,
		result = t(if humans then "end.humans" else "end.double"),
		detail = detail,
		dance = t("finale.dance"),
	}, function()
		local function rest()
			finaleOn = false
			gui.Enabled = true
			if waitingReport then
				Report.show(waitingReport)
				waitingReport = nil
			end
		end
		-- Le ralenti de la honte : la première tête arrachée de la partie
		local grave = data.grave
		local ok, shown = false, false
		if grave then
			ok, shown = pcall(Finale.shame, overlayGui, { avatar = Faces.get(grave.name), look = grave.look }, {
				title = t("shame.title"),
				name = t({ k = "shame.name", name = grave.name, night = grave.night, room = { k = grave.room } }),
			}, rest)
			if not ok then
				warn("Ralenti impossible : " .. tostring(shown))
				Finale.abort()
			end
		end
		if not (ok and shown) then
			rest()
		end
	end)
	if not built then
		warn("Scène de fin impossible : " .. tostring(result))
		Finale.abort()
	end
	finaleOn = built and result
	if finaleOn then
		gui.Enabled = false
	end
	return finaleOn
end

-- Le tout premier réveil. Tout s'efface pendant la scène, et revient ensuite.
local function playPrologue()
	if Prologue.play(overlayGui, t, function()
		gui.Enabled = true
	end) then
		gui.Enabled = false
		return true
	end
	return false
end

local function rehearse(name)
	if name == "prologue" then
		playPrologue()
		return
	end
	if name == "report" then
		waitingReport = nil
		Report.show({
			won = true,
			coins = 65,
			before = 30,
			after = 95,
			stats = { fuses = 4, tasks = 1, goodVotes = 2, scares = 1 },
			awards = { { id = "goodVotes", name = player.DisplayName }, { id = "scares", name = "Zoe" } },
			scares = { { name = player.DisplayName, kind = "scene", night = 2, room = "crypt" } },
		})
		task.delay(10, Report.close)
	else
		playFinale({ avatar = Faces.get(player.DisplayName), grave = { name = player.DisplayName, night = 2, room = "kitchen" } }, name == "win", t({ k = "end.was", name = player.DisplayName }), "")
	end
end

-- Écran vidé pour filmer (touche K)
local filming = false
local function film(on)
	if on ~= filming then
		filming = on
		gui.Enabled = not on
	end
end
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.K and (gui.Enabled or filming) and not UserInputService:GetFocusedTextBox() then
		film(not filming)
	end
end)
Menu.start({
	tips = Tips,
	rehearse = rehearse,
	roles = function()
		Jobs.book(true)
	end,
	gui = gui,
	overlay = overlayGui,
	keys = keysLayer,
	button = button,
	label = label,
	t = t,
	toast = showToast,
	view = View,
	film = function()
		film(true)
	end,
	send = function(kind, value)
		toServer:FireServer(kind, value)
	end,
	opened = function()
		shop.Visible, missionPanel.Visible = false, false
		Locker.toggle(false)
		Codes.toggle(false)
	end,
})

-- ===== Messages du serveur =====
local endsAt = 0
local attackReadyAt = 0
local isDouble = false
local isKiller = false
local isBeast = false -- mode difficile : le complice du Double est un monstre joué
local turns = false -- mode difficile : peut devenir un monstre (le Double comme son complice)
local amDead = false
local currentPhase = "LOBBY"
local inRound = false -- faux pour un joueur arrivé en cours de partie, resté au lobby
local currentMap = ""
Haunts.start(Config, function()
	-- Quand le monstre est tout près, le reste se tait
	return if inRound and (gui.Enabled or filming) and not Beast.on() and not Terror.busy() and not Prowler.near() and not MiniGames.isOpen() and not Duet.isOpen() and not amDead and (currentPhase == "CALM" or currentPhase == "HUNT") then currentPhase else nil
end, function()
	return currentMap
end)
Footsteps.start()
Sfx.prepare()
-- Les sons lancés par le serveur passent aussi par le groupe qu'un cri fait taire
local function join(object)
	if object:IsA("Sound") and not object.SoundGroup then
		object.SoundGroup = Sfx.world()
	end
end
workspace.DescendantAdded:Connect(join)
SoundService.ChildAdded:Connect(join)
for _, object in SoundService:GetChildren() do
	join(object)
end
local function myMonster()
	return if Creature.Looks[currentMap] then currentMap else "stalker"
end
Prowler.start(myMonster, function()
	return (gui.Enabled or filming) and inRound and not amDead and not Mutation.busy() and not Terror.busy()
end)
Terror.start(myMonster, function()
	return inRound and (gui.Enabled or filming) and not amDead and currentPhase == "HUNT" and not Beast.on() and not Prowler.near() and not Terror.busy() and not Mutation.busy() and not MiniGames.isOpen() and not Duet.isOpen()
end, overlayGui)
Haunts.peak = Terror.haunt
Extras.near = function(subject)
	return Ghosts.near(subject, spectated)
end
View.start(function()
	return inRound and not amDead and (currentPhase == "CALM" or currentPhase == "HUNT")
end, function()
	return panel.Visible or MiniGames.isOpen() or Duet.isOpen()
end, { gui, overlayGui })

local handlers = {}

local welcomed = false
local fresh = false -- vrai tant que ce joueur n'a jamais joué ni vu le réveil
local function welcome()
	-- Seulement si la scène tient avant le début de la partie
	while fresh and currentPhase == "LOBBY" and endsAt - os.clock() > Prologue.Length - 0.5 do
		if player:HasAppearanceLoaded() and playPrologue() then
			fresh = false -- son avatar est habillé, la scène est lancée
			return
		end
		task.wait(0.3)
	end
end

-- ===== Test du miroir =====
local mirrorOpen = false
local MIRROR_KEYS = {
	[Enum.KeyCode.One] = "reach", [Enum.KeyCode.KeypadOne] = "reach", [Enum.KeyCode.ButtonX] = "reach",
	[Enum.KeyCode.Two] = "turn", [Enum.KeyCode.KeypadTwo] = "turn", [Enum.KeyCode.ButtonY] = "turn",
	[Enum.KeyCode.Three] = "bow", [Enum.KeyCode.KeypadThree] = "bow", [Enum.KeyCode.ButtonB] = "bow",
}
local function mirrorDone()
	mirrorOpen = false
	clearPanel()
end
function handlers.mirrorTurn(data)
	local color = if data.side == "A" then BLUE else ORANGE
	mirrorOpen = true
	showChoices("mirror", {
		{ t("mirror.btn.reach"), color, "reach" },
		{ t("mirror.btn.turn"), color, "turn" },
		{ t("mirror.btn.bow"), color, "bow" },
	}, mirrorDone)
end
UserInputService.InputBegan:Connect(function(input)
	local move = MIRROR_KEYS[input.KeyCode]
	if move and mirrorOpen and not UserInputService:GetFocusedTextBox() then
		toServer:FireServer("mirror", move)
		mirrorDone()
	end
end)
-- L'ordre s'affiche au-dessus des suspects, jamais devant eux
local orderLabel = label(gui, UDim2.fromScale(0.5, 0.205), UDim2.fromScale(0.4, 0.13), 80, INK)
orderLabel.TextColor3, orderLabel.Visible = C.gold, false
local orderToken = 0
function handlers.order(data)
	orderToken += 1
	local token = orderToken
	orderLabel.Text, orderLabel.Visible = t("mirror." .. data.move), true
	task.delay(1.4, function()
		if orderToken == token then
			orderLabel.Visible = false
		end
	end)
	Sfx.play(Sounds.Haunt.knock, 2)
end
-- ===== La dernière épreuve =====
Finals.start(gui, t, function(value)
	toServer:FireServer("final", value)
end, myMonster)
function handlers.final(data)
	Finals.update(data)
end
function handlers.cross(data)
	showChoices("cross", {
		{ t(data.options[1]), VIOLET, 1 },
		{ t(data.options[2]), VIOLET, 2 },
	})
end
-- Une sentence se passe dans le noir
function handlers.blink(data)
	fade(0, 0.08)
	task.delay(data.seconds, fade, 1, 0.25)
end
function handlers.shade(data)
	Mirror.shade(overlayGui, data.at, myMonster())
end
local huntToken = 0
function handlers.hunted(data)
	Prowler.hunt(data.on)
	huntToken += 1
	local token = huntToken
	if data.on then
		showToast(if data.blind then "toast.heard.on" else "toast.hunted.on", 2.5)
		return
	end
	-- « Il t'a perdu » : seulement si c'est vrai (ni attrapé, ni fin de la chasse)
	task.delay(0.5, function()
		if token == huntToken and currentPhase == "HUNT" and not amDead then
			showToast("toast.hunted.off", 3)
		end
	end)
end
-- Les boutons du moment : ils changent avec le rôle, et avec la forme
local function pickKit()
	kit = if isDouble then (if not turns then KITS.double elseif Beast.on() then KITS.beast else KITS.mask) elseif isBeast then KITS.beast elseif isKiller then KITS.killer else {}
	powerButtons.sabotage.Position = UDim2.fromScale(0, (if kit == KITS.mask then 4 else 1) * 0.21)
	powerButtons.sabotage.Text = t(if kit == KITS.mask then "btn.sabotage.hard" else "btn.sabotage")
	for power, b in powerButtons do
		b.Visible = usable(power)
	end
end
function handlers.beast(data)
	Beast.update(data)
	if data.on ~= nil then
		Sneak.allow(not data.on and inRound and not amDead and currentPhase == "HUNT")
		torchButton.Visible = not data.on and inRound and not amDead and currentPhase == "HUNT"
		viewButton.Visible = torchButton.Visible
		pickKit()
		if data.on then
			showToast("toast.beast.on", 6)
		end
	end
end

function handlers.gesture(data)
	Mirror.gesture(data)
end

-- ===== Codes secrets =====
function handlers.codes(data)
	Codes.manage(data)
end
function handlers.secret(data)
	Codes.effect(data)
end
function handlers.secretFound(data)
	if data.name ~= player.DisplayName then
		showToast({ k = "code.found", name = data.name }, 4)
	end
end

-- Il est devant ton armoire. Au moindre pas, il ouvre.
local sniffToken = 0
function handlers.sniff(data)
	sniffToken += 1
	local token = sniffToken
	if not data.on then
		showToast("toast.held", 4)
		return
	end
	showBig(t("sniff.big"), RED, t("sniff.sub"), 2)
	task.wait(1.1) -- le temps de lire et de lâcher les touches
	local limit = os.clock() + data.seconds
	while token == sniffToken and os.clock() < limit and currentPhase == "HUNT" do
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.MoveDirection.Magnitude > 0.1 then
			toServer:FireServer("stir")
			task.wait(0.1) -- redit : le serveur ignore deux messages trop rapprochés
		end
		task.wait(0.05)
	end
end

function handlers.duo(data)
	MiniGames.close()
	Duet.show(data)
end
function handlers.duoOff(data)
	Duet.hide()
	if data.won then
		Sfx.play(Sounds.Game.good, 1.2)
	end
end

-- Revenu d'entre les morts : il rejoue
function handlers.revived()
	amDead = false
	stopSpectate()
	role.Visible = false
	showBig(t("revived.big"), GREEN, t("revived.sub"), 4)
end

function handlers.phase(data)
	Prologue.stop()
	Duet.hide()
	sniffToken += 1
	title.Text = if data.night > 0 then t({ k = "night", n = data.night }) .. string.upper(t(data.title)) else t(data.title)
	subtitle.Text = t(data.subtitle)
	hud.step(data.phase)
	Music.play(data.phase, data.duration)
	Music.ambience(if data.phase ~= "LOBBY" then currentMap else nil) -- la maison ne se tait jamais
	taskLabel.Visible = inRound and not amDead and data.phase == "HUNT"
	endsAt = os.clock() + data.duration
	currentPhase = data.phase
	memo.Visible = false -- le mot secret ne s'affiche que pendant le calme
	emoteBar.Visible = inRound and not amDead and (data.phase == "QUESTION" or data.phase == "MIRROR" or data.phase == "VOTE")
	if data.phase == "CALM" then
		Haunts.watcher(data.night)
	elseif data.phase ~= "QUESTION" then
		detectiveButton.Visible = false
	end
	clearPanel()
	MiniGames.close()
	mirrorOpen = false
	Mirror.stop()
	Finals.stop()
	if data.phase == "OPENING" then -- chaque nuit a son procès : son nom d'abord
		showBig(t(data.title), RED, t(data.subtitle), 3.6)
		shake(0.4)
	end
	if data.phase == "HUNT" then
		readyAt, struck = {}, false
	end
	pickKit()
	powers.Visible = next(kit) ~= nil and not amDead and data.phase == "HUNT"
	torchButton.Visible = inRound and not amDead and (data.phase == "CALM" or data.phase == "HUNT")
	viewButton.Visible = torchButton.Visible
	Extras.phase(data.phase, inRound, amDead)
	Tips.phase(data.phase, inRound, amDead)
	Jobs.phase(data.phase, amDead)
	Weather.phase(data.phase, currentMap, inRound)
	if data.phase ~= "HUNT" then
		Beast.stop()
		Events.stop()
		Prowler.stop()
	end
	Sneak.allow(inRound and not amDead and (data.phase == "CALM" or data.phase == "HUNT"))
	hud.quiet(false)
	if data.phase == "HUNT" and inRound then
		task.delay(7, function()
			if currentPhase == "HUNT" then
				hud.quiet(true)
			end
		end)
	end
	if data.phase == "CALM" and inRound and data.night == 1 and View.first and UserInputService.KeyboardEnabled then
		task.delay(9, showToast, "toast.view", 7)
	end
	if data.phase == "HUNT" then
		attackReadyAt = os.clock() + Config.AttackDelay
		showBig(string.upper(t(data.title)), RED, t("hunt.big"), 3)
		shake(0.6)
	elseif data.phase == "LOBBY" then
		isDouble, isKiller, isBeast, turns, amDead, inRound = false, false, false, false, false, false
		job.Visible, detectiveButton.Visible = false, false
		role.Visible = false
		hud.hideFuses()
		waitingReport = nil
		Report.close()
		stopSpectate()
		task.defer(welcome)
	end
	-- Le chat et la liste des joueurs trahiraient le Double
	lobbyButtons.Visible = data.phase == "LOBBY"
	if data.phase ~= "LOBBY" then
		shop.Visible, missionPanel.Visible = false, false
		Locker.toggle(false)
		Codes.toggle(false)
	end
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, data.phase == "LOBBY")
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, data.phase == "LOBBY")
end

function handlers.profile(data)
	profile = data
	Menu.load(data.hideKeys == true)
	Locker.update(data)
	if data.loaded then
		Tips.load(data.games)
		fresh = data.games == 0 and not welcomed
		welcomed = true
		task.spawn(welcome)
	end
	drawShop()
	drawMissions()
end

function handlers.progress(data)
	hud.fuses(t({ k = "progress", fuses = data.fuses, needed = data.needed, masks = data.masks }), data.fuses / data.needed)
end

function handlers.role(data)
	inRound = true
	if data.isDouble ~= nil then
		isDouble = data.isDouble
	end
	if data.isKiller ~= nil then
		isKiller, isBeast, turns = data.isKiller, data.isBeast == true, data.turns == true
		if currentPhase == "HUNT" then
			pickKit()
		end
	end
	Tips.role(isDouble or isKiller, isKiller)
	role.Text = t(data.text)
	role.BackgroundColor3 = if isDouble or isKiller then Color3.fromRGB(92, 12, 20) else INK
	role.Visible = true
	local shown = role.Text
	task.delay(14, function()
		if role.Text == shown then
			role.Visible = false
		end
	end)
	if data.card then
		hud.card(t("card." .. data.card), t("card." .. data.card .. ".sub"), if data.card == "double" or data.card == "double.hard" or data.card == "killer" or data.card == "beast" then RED else BLUE)
	end
	torchButton.Visible = not amDead and (currentPhase == "CALM" or currentPhase == "HUNT")
	viewButton.Visible = torchButton.Visible
	Extras.phase(currentPhase, inRound, amDead)
end

function handlers.map(data)
	currentMap = data.id
	Mutation.map = data.id
end

function handlers.faces(data)
	Faces.capture(data.list)
end

function handlers.torch(data)
	Torch.set(data)
end

-- Liste des missions, et leur objet entouré d'un halo dans le décor
function handlers.tasks(data)
	local wanted = {}
	local text = t("task.title")
	for _, item in data.list do
		wanted[item.kind] = not item.done
		text ..= "\n" .. t({
			k = if item.duo then "task.duo" else "task.line",
			mark = if item.done then "✅" else "⬜",
			task = { k = if item.duo then "duo." .. item.duo else "task." .. item.kind },
			name = item.with,
			room = { k = item.room },
		})
	end
	taskLabel.Text = text
	MiniGames.close()
	taskLabel.Visible = true
	local arena = workspace.Map:FindFirstChild("Arena")
	for _, object in if arena then arena:GetChildren() else {} do
		if object.Name == "Station" then
			local halo = object:FindFirstChild("Halo")
			if wanted[object:GetAttribute("Kind")] then
				if not halo then
					halo = Instance.new("Highlight")
					halo.Name = "Halo"
					halo.FillTransparency = 1
					halo.OutlineColor = Color3.fromRGB(255, 205, 60)
					halo.DepthMode = Enum.HighlightDepthMode.Occluded
					halo.Parent = object
				end
			elseif halo then
				halo:Destroy()
			end
		end
	end
end

local myMap = nil
function handlers.maps(data)
	if currentPhase ~= "LOBBY" then
		return
	end
	if data.counts[myMap or ""] == 0 then
		myMap = nil -- nouveau vote
	end
	local choices = {}
	for i, id in Config.Maps do
		local color = ({ Color3.fromRGB(120, 78, 48), Color3.fromRGB(58, 98, 90), Color3.fromRGB(70, 110, 130) })[i]
		local mark = if id == myMap then "✅ " else ""
		table.insert(choices, { mark .. t({ k = "map.vote", map = { k = "map." .. id }, votes = data.counts[id] }), color, id })
	end
	table.insert(choices, { (if data.mine then "✅ " else "") .. t({ k = "map.hard", votes = data.hard, needed = data.needed }), Color3.fromRGB(120, 18, 22), "hard" })
	showChoices("map", choices, function(id)
		myMap = if id == "hard" then myMap else id
	end)
end

function handlers.screamer(data)
	Terror.grab(overlayGui, nil, { look = if data.kind == "doll" then "doll" else "burnt" }, { before = 0.7 })
end

-- La mission s'ouvre en mini-jeu ; elle se ferme si on s'éloigne de l'objet
function handlers.minigame(data)
	local character = player.Character
	local from = character and character:GetPivot().Position
	MiniGames.open(gui, data.kind, t, function()
		toServer:FireServer("taskDone")
	end)
	task.spawn(function()
		while MiniGames.isOpen() and from do
			if not character.Parent or (character:GetPivot().Position - from).Magnitude > 9 then
				MiniGames.close()
			end
			task.wait(0.2)
		end
	end)
end

-- Seul face au Double : la transformation
function handlers.scene(data)
	MiniGames.close()
	if Mutation.scene(overlayGui, data.monster, function()
		gui.Enabled = true
		toast.Visible = false
	end, nil, data) then
		gui.Enabled = false
	end
end

function handlers.swing()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if animator then
		local animation = Instance.new("Animation")
		animation.AnimationId = "rbxassetid://522635514" -- coup d'outil R15 par défaut
		local track = animator:LoadAnimation(animation)
		track.Priority = Enum.AnimationPriority.Action
		track:Play()
	end
end

function handlers.memo(data)
	memo.Text = t(data.text)
	memo.Visible = true
end

function handlers.bet()
	showChoices("bet", { { "A", BLUE, "A" }, { "B", ORANGE, "B" } })
	role.Text = t("bet.title")
end

function handlers.emote(data)
	playEmote(data.id)
end

function handlers.job(data)
	job.Text = t(data.text)
	job.Visible = true
	-- Lu une fois, ça suffit : l'écran se vide
	local shown = job.Text
	task.delay(14, function()
		if job.Text == shown then
			job.Visible = false
		end
	end)
end

function handlers.power(data)
	Jobs.power(data)
end

function handlers.detective(data)
	detectiveButton.Visible = data.on
end

function handlers.whisper(data)
	local choices = {}
	for i, option in data.options do
		table.insert(choices, { t(option), VIOLET, i })
	end
	showChoices("whisper", choices)
	role.Text = t("whisper.title")
end

function handlers.whisperDone()
	clearPanel()
	role.Text = t("role.dead")
end

function handlers.clue()
	SoundService.clue:Play()
	flash(VIOLET)
end

function handlers.carry(data)
	showToast(if data.carrying then "toast.carry" else "toast.placed")
	Tips.carry(data.carrying)
end

function handlers.toast(data)
	-- Un événement s'annonce en grand, avec le choc qui va avec
	if type(data.text) == "string" and string.sub(data.text, 1, 6) == "event." then
		showBig(t(data.text), RED, nil, 3.2)
		flash()
		shake(0.7)
		return
	end
	showToast(data.text, data.seconds)
end

function handlers.powers(data)
	if data.attackUsed then
		struck = true
		attackButton.Visible = usable("attack")
	end
	if data.power then
		local b = powerButtons[data.power]
		b.Visible = false
		readyAt[data.power] = os.clock() + data.seconds
		task.delay(data.seconds + 0.05, function()
			b.Visible = usable(data.power)
		end)
	end
	if data.gone then
		powerButtons[data.gone].Visible = false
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
	Tips.trial(true)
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
		{ t("vote.skip"), GREY, "SKIP" },
		{ t({ k = "vote.side", side = "B" }), ORANGE, "B" },
	})
end

function handlers.reveal(data)
	clearPanel()
	emoteBar.Visible = false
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
			showBig(t("reveal.double"), GREEN, t({ k = if data.escapes then "reveal.escape.sub" else "reveal.double.sub", name = data.doubleName }), 4)
		else
			showBig(t({ k = "reveal.real", name = string.upper(data.name) }), RED, t("reveal.real.sub"), 4)
		end
	end)
end

function handlers.event(data)
	Events.start(data)
end

function handlers.brushed()
	Events.brushed()
	Tips.drop()
	flash(Color3.new(0, 0, 0))
	shake(1.3)
end

-- Dans un passage : le noir, et le bruit de tes propres vêtements
function handlers.crawl(data)
	MiniGames.close()
	fade(0, 0.25)
	Events.crawl(data.seconds)
	task.delay(data.seconds + 0.1, function()
		if currentPhase ~= "BLACKOUT" then
			fade(1, 0.4)
		end
	end)
end

function handlers.say(data)
	Extras.bubble(data)
end

function handlers.photoReady(data)
	Extras.camera(data.on)
end

function handlers.photo(data)
	if data.cframe then
		setCamera(data.cframe)
	end
	Extras.photo(data)
end

function handlers.haunted(data)
	Extras.haunted(data.seconds)
end

-- Le Garde choisit qui protéger, pendant le calme
function handlers.guard(data)
	local choices = {}
	for i, name in data.options do
		table.insert(choices, { "🛡 " .. name, VIOLET, i })
	end
	showChoices("guard", choices)
	showToast("guard.ask", 6)
end

function handlers.camera(data)
	setCamera(data.cframe)
end

function handlers.dead(data)
	amDead = true
	Beast.stop()
	Sneak.allow(false)
	Prowler.hunt(false)
	hud.quiet(false)
	Extras.phase(currentPhase, inRound, amDead)
	torchButton.Visible = false
	viewButton.Visible = torchButton.Visible
	Torch.set(nil)
	emoteBar.Visible = false
	taskLabel.Visible = false
	memo.Visible = false
	powers.Visible = false
	clearPanel()
	role.Text = t("role.dead")
	role.BackgroundColor3 = INK
	MiniGames.close()
	Tips.phase(currentPhase, inRound, true)
	Jobs.phase(currentPhase, true)
	Tips.show("tip.ghost", 8)
	Duet.hide()
	sniffToken += 1
	Terror.grab(overlayGui, function()
		if amDead then
			showBig(t("dead.big"), RED, nil, 3)
		end
	end, data, if data.death then { death = data.death } else nil)
end

function handlers.spectate(data)
	spectated, spectateIndex = data.models, 1
	Ghosts.see(true)
end

local function culprits(data)
	if data.killerName then
		return { k = "end.killer", name = data.doubleName, killer = data.killerName }
	end
	return { k = "end.was", name = data.doubleName }
end

handlers["end"] = function(data)
	film(false)
	clearPanel()
	powers.Visible = false
	Music.play(nil)
	Music.ambience(nil)
	taskLabel.Visible = false
	currentPhase = "END"
	hud.step("END")
	Extras.phase("END", inRound, amDead)
	Extras.photo({})
	endsAt = os.clock() + data.duration
	title.Text, subtitle.Text = t("end.title"), ""
	Tips.phase("END", false, amDead)
	Jobs.phase("END", true)
	Weather.phase("END", currentMap, false)
	if inRound and data.finale then
		-- On laisse finir le cri de la dernière victime
		local limit = os.clock() + 4
		while (Terror.busy() or Mutation.busy()) and os.clock() < limit do
			task.wait()
		end
		setCamera(nil)
		data.finale.avatar, data.finale.grave = Faces.get(data.doubleName), data.grave
		local humans = data.winner == "HUMANS"
		local detail = t("end.why." .. data.reason)
		if data.killerName then
			detail ..= "\n" .. t({ k = "finale.killer", name = data.killerName })
		end
		if playFinale(data.finale, humans, t({ k = "end.was", name = data.doubleName }), detail) then
			return
		elseif waitingReport then
			Report.show(waitingReport)
			waitingReport = nil
		end
	end
	if data.winner == "HUMANS" then
		showBig(
			t("end.humans"),
			GREEN,
			t("end.why." .. data.reason) .. "\n" .. t(culprits(data)),
			data.duration
		)
	else
		showBig(t("end.double"), RED, t("end.why." .. data.reason) .. "\n" .. t(culprits(data)), data.duration)
	end
end

function handlers.report(data)
	-- Le bilan attend la fin de la scène
	if finaleOn or Terror.busy() or Mutation.busy() then
		waitingReport = data
	else
		Report.show(data)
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
		if kit == KITS.beast then
			wait = 0
		end
		if turns then
			powerButtons.beastTurn.Text = if Beast.on() then t("btn.beastBack") else t("btn.beastTurn")
		end
		attackButton.Text = if kit == KITS.beast then t("btn.beastGrab") elseif wait > 0 then t({ k = "btn.attack.wait", n = wait }) else t("btn.attack")
		attackButton.BackgroundTransparency = if wait > 0 then 0.6 else 0
	end
	if torchButton.Visible then
		local charge = Torch.charge()
		torchButton.Text = t({ k = "btn.torch", n = math.ceil(charge * 100) })
		torchButton.BackgroundColor3 = if charge < 0.2 then RED else GREY
		torchButton.BackgroundTransparency = if Torch.isOn() then 0 else 0.55
	end
	timer.Text = tostring(left)
	timer.Visible = left > 0
	timer.TextColor3 = if left <= 5 then Color3.fromRGB(240, 84, 78) else WHITE
	task.wait(0.1)
end
