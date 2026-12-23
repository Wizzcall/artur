--[[
	MainMenu (LocalScript) — StarterGui/MainMenu (ScreenGui, ResetOnSpawn = false)/MainMenu
	Menu principal :
	  JOUER · CLASSEMENT · PERSONNAGE · STATISTIQUES · INVENTAIRE · BOUTIQUE · PARAMÈTRES
	  + carte joueur (avatar, niveau, rang, crédits) + état du serveur (mode, score, chrono, joueurs)
	Affiché à l'arrivée (le joueur est spectateur) ; caméra en orbite autour du stade.
	En jeu : bouton MENU (touche M) → REPRENDRE / QUITTER LE MATCH.
	Manette : navigation au pad (sélection automatique du bouton JOUER).
]]

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Config = require(Modules:WaitForChild("Config"))
local TeamIdentity = require(Modules:WaitForChild("TeamIdentity"))
local Remotes = require(Modules:WaitForChild("Remotes"))
local UIKit = require(Modules:WaitForChild("UIKit"))
local ProgressionDefinitions = require(Modules:WaitForChild("ProgressionDefinitions"))

local player = Players.LocalPlayer
local screenGui = script.Parent
local matchState = ReplicatedStorage:WaitForChild("MatchState")
local C = UIKit.Colors

local menuOpen = true

---------------------------------------------------------------- Construction

local root = UIKit.makeRoot(screenGui)

local overlay = UIKit.create("Frame", {
	Name = "Overlay",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = C.Dark,
	BackgroundTransparency = 0,
	Parent = root,
})
UIKit.create("UIGradient", {
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.05),
		NumberSequenceKeypoint.new(0.45, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	}),
	Parent = overlay,
})

-- Logo
UIKit.text({
	Position = UDim2.fromOffset(60, 50),
	Size = UDim2.fromOffset(560, 46),
	Font = Enum.Font.GothamBlack,
	Text = "FOOTBALL",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = overlay,
})
UIKit.text({
	Position = UDim2.fromOffset(60, 96),
	Size = UDim2.fromOffset(560, 64),
	Font = Enum.Font.GothamBlack,
	Text = "ULTIMATE",
	TextColor3 = C.Accent,
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = overlay,
})

-- Colonne de boutons
local column = UIKit.create("Frame", {
	Position = UDim2.fromOffset(60, 190),
	Size = UDim2.fromOffset(340, 470),
	BackgroundTransparency = 1,
	Parent = overlay,
}, { UIKit.create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }) })

local function menuButton(order, label, height, color)
	local b = UIKit.button({
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = color or C.Card,
		Text = label,
		TextXAlignment = Enum.TextXAlignment.Left,
		Selectable = true,
		Parent = column,
	})
	b:FindFirstChildOfClass("UIPadding").PaddingLeft = UDim.new(0, 18)
	return b
end

local playButton = menuButton(1, "JOUER", 70, C.Accent)
local resumeButton = menuButton(2, "REPRENDRE", 44, C.Green)
local leaderboardButton = menuButton(3, "CLASSEMENT", 44)
local characterButton = menuButton(4, "PERSONNAGE", 44)
local statsButton = menuButton(5, "STATISTIQUES", 44)
local inventoryButton = menuButton(6, "INVENTAIRE", 44)
local shopButton = menuButton(7, "BOUTIQUE", 44, Color3.fromRGB(120, 90, 20))
local settingsButton = menuButton(8, "PARAMÈTRES", 44)
local quitButton = menuButton(9, "QUITTER LE MATCH", 36, Color3.fromRGB(90, 30, 30))

-- Choix après JOUER
local playChoice = UIKit.create("Frame", {
	Position = UDim2.fromOffset(420, 190),
	Size = UDim2.fromOffset(330, 160),
	BackgroundColor3 = C.Card,
	Visible = false,
	Parent = overlay,
}, { UIKit.corner(12) })
local quickButton = UIKit.button({
	Position = UDim2.fromOffset(12, 12),
	Size = UDim2.new(1, -24, 0, 64),
	BackgroundColor3 = C.Accent,
	Text = "ENTRER SUR LE TERRAIN",
	Selectable = true,
	Parent = playChoice,
})
local careerButton = menuButton(1, "CARRIÈRE PRO", 44, Color3.fromRGB(34, 110, 70))
careerButton.Activated:Connect(function()
	UIKit.open("Career")
end)
local modesButton = UIKit.button({
	Position = UDim2.fromOffset(12, 88),
	Size = UDim2.new(1, -24, 0, 56),
	Text = "MODES DE JEU",
	Selectable = true,
	Parent = playChoice,
})

-- Carte joueur
local card = UIKit.create("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -40, 0, 40),
	Size = UDim2.fromOffset(330, 110),
	BackgroundColor3 = C.Card,
	BackgroundTransparency = 0.1,
	Parent = overlay,
}, { UIKit.corner(14) })
UIKit.create("ImageLabel", {
	Position = UDim2.fromOffset(12, 12),
	Size = UDim2.fromOffset(86, 86),
	BackgroundColor3 = C.CardLight,
	Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", math.max(player.UserId, 1)),
	Parent = card,
}, { UIKit.create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
UIKit.text({
	Position = UDim2.fromOffset(110, 14),
	Size = UDim2.new(1, -122, 0, 26),
	Font = Enum.Font.GothamBlack,
	Text = player.DisplayName,
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = card,
})
local cardLevel = UIKit.text({
	Position = UDim2.fromOffset(110, 44),
	Size = UDim2.new(1, -122, 0, 18),
	Text = "Niveau 1",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = card,
})
local cardRank = UIKit.text({
	Position = UDim2.fromOffset(110, 64),
	Size = UDim2.new(1, -122, 0, 16),
	Text = "Non classé",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = card,
})
local cardCredits = UIKit.text({
	Position = UDim2.fromOffset(110, 84),
	Size = UDim2.new(1, -122, 0, 16),
	TextColor3 = C.Gold,
	Text = "0 crédits",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = card,
})

-- État du serveur
local serverStatus = UIKit.text({
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 60, 1, -30),
	Size = UDim2.fromOffset(900, 22),
	Font = Enum.Font.GothamMedium,
	TextColor3 = C.Muted,
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = overlay,
})

-- Bouton MENU en jeu
local menuToggle = UIKit.button({
	Name = "MenuButton",
	Position = UDim2.fromOffset(16, 62),
	Size = UDim2.fromOffset(124, 36),
	BackgroundColor3 = C.Dark,
	BackgroundTransparency = 0.15,
	Text = "☰  MENU (M)",
	Visible = false,
	Parent = root,
})

---------------------------------------------------------------- Caméra et musique

local camera = workspace.CurrentCamera
local orbitAngle = 0
local orbitConnection = nil

local function startOrbit()
	if orbitConnection then
		return
	end
	camera.CameraType = Enum.CameraType.Scriptable
	orbitConnection = RunService.RenderStepped:Connect(function(dt)
		orbitAngle += dt * 0.06
		local center = Config.Field.Center
		local radius = Config.Field.Length * 0.75
		local position = center + Vector3.new(math.cos(orbitAngle) * radius, 55, math.sin(orbitAngle) * radius)
		camera.CFrame = CFrame.lookAt(position, center + Vector3.new(0, 5, 0))
	end)
end

local function stopOrbit()
	if orbitConnection then
		orbitConnection:Disconnect()
		orbitConnection = nil
	end
	camera.CameraType = Enum.CameraType.Custom
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
end

local music = nil
if Config.Sounds.MenuMusic ~= "" then
	music = Instance.new("Sound")
	music.SoundId = Config.Sounds.MenuMusic
	music.Looped = true
	music.Volume = 0.5
	music.SoundGroup = SoundService:WaitForChild("URF_Music", 5)
	music.Parent = SoundService
end

---------------------------------------------------------------- Logique

local function inGame()
	return player:GetAttribute("InGame") == true
end

local function refreshButtons()
	local playing = inGame()
	local reserved = matchState:GetAttribute("IsReserved") == true
	playButton.Visible = not playing
	resumeButton.Visible = playing
	quitButton.Visible = playing and not reserved
	menuToggle.Visible = playing and not menuOpen
end

local function setMenuOpen(open)
	menuOpen = open
	player:SetAttribute("MenuOpen", open) -- local : la caméra du match libère la souris
	overlay.Visible = open
	playChoice.Visible = false
	if open then
		UIKit.closeAll()
		if not inGame() then
			startOrbit()
		end
		if music and not music.IsPlaying then
			music:Play()
		end
		if UserInputService.GamepadEnabled then
			GuiService.SelectedObject = inGame() and resumeButton or playButton
		end
	else
		stopOrbit()
		if music then
			music:Stop()
		end
		GuiService.SelectedObject = nil
	end
	refreshButtons()
end

local function openPanel(name)
	UIKit.open(name)
end

playButton.Activated:Connect(function()
	playChoice.Visible = not playChoice.Visible
	if playChoice.Visible and UserInputService.GamepadEnabled then
		GuiService.SelectedObject = quickButton
	end
end)
quickButton.Activated:Connect(function()
	Remotes.EnterGame:FireServer()
end)
modesButton.Activated:Connect(function()
	openPanel("Play")
end)
resumeButton.Activated:Connect(function()
	setMenuOpen(false)
end)
quitButton.Activated:Connect(function()
	Remotes.LeaveGame:FireServer()
end)
leaderboardButton.Activated:Connect(function()
	openPanel("Leaderboard")
end)
characterButton.Activated:Connect(function()
	openPanel("Character")
end)
statsButton.Activated:Connect(function()
	openPanel("Stats")
end)
inventoryButton.Activated:Connect(function()
	openPanel("Inventory")
end)
shopButton.Activated:Connect(function()
	openPanel("Shop")
end)
settingsButton.Activated:Connect(function()
	openPanel("Settings")
end)
menuToggle.Activated:Connect(function()
	setMenuOpen(true)
end)

-- M : ouvrir / fermer le menu en jeu
ContextActionService:BindAction("URF_MainMenu", function(_, inputState)
	if inputState == Enum.UserInputState.Begin and inGame() then
		setMenuOpen(not menuOpen)
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.M)

-- Entrée / sortie du terrain décidée par le serveur
player:GetAttributeChangedSignal("InGame"):Connect(function()
	if inGame() then
		setMenuOpen(false)
	else
		setMenuOpen(true)
	end
end)
player.CharacterAdded:Connect(function()
	if not menuOpen then
		task.defer(stopOrbit)
	elseif not inGame() then
		-- Les scripts de caméra de Roblox peuvent reprendre la main à l'apparition : on garde l'orbite
		task.defer(function()
			camera = workspace.CurrentCamera
			camera.CameraType = Enum.CameraType.Scriptable
		end)
	end
end)
matchState:GetAttributeChangedSignal("IsReserved"):Connect(refreshButtons)

-- Carte joueur
UIKit.onProfile(function(profile)
	cardLevel.Text = string.format("Niveau %d", profile.Level or 1)
	local ranked = profile.Ranked or {}
	local rank = ProgressionDefinitions.getRank(ranked.MMR or 1000, ranked.Matches or 0)
	cardRank.Text = rank.name
	cardRank.TextColor3 = rank.color
	cardCredits.Text = UIKit.formatNumber(profile.Credits or 0) .. " crédits"
end)

-- État du serveur, rafraîchi chaque seconde
task.spawn(function()
	while true do
		local count = 0
		for _, other in Players:GetPlayers() do
			if other:GetAttribute("InGame") == true then
				count += 1
			end
		end
		local timeLeft = matchState:GetAttribute("TimeLeft") or 0
		serverStatus.Text = string.format(
			"%s  ·  %s (%s)  ·  %s %d - %d %s  ·  %d:%02d  ·  %d joueur(s) sur le terrain",
			tostring(matchState:GetAttribute("ModeName") or "Match 5 contre 5"),
			tostring(matchState:GetAttribute("StadiumName") or ""),
			tostring(matchState:GetAttribute("WeatherName") or ""),
			TeamIdentity.get("Home").Name,
			matchState:GetAttribute("ScoreHome") or 0,
			matchState:GetAttribute("ScoreAway") or 0,
			TeamIdentity.get("Away").Name,
			timeLeft // 60,
			timeLeft % 60,
			count
		)
		task.wait(1)
	end
end)

-- Petite animation d'entrée
column.Position = UDim2.fromOffset(-360, 190)
TweenService:Create(column, TweenInfo.new(0.6, Enum.EasingStyle.Quint), { Position = UDim2.fromOffset(60, 190) }):Play()

setMenuOpen(not inGame())
if inGame() then
	refreshButtons()
end
