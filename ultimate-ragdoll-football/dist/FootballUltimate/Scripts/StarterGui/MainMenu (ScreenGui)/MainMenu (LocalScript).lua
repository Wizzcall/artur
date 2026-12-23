--[[
	MainMenu (LocalScript) — StarterGui/MainMenu (ScreenGui, ResetOnSpawn = false)/MainMenu
	Menu principal :
	  JOUER · CARRIÈRE PRO · CLUB DE PROS · MISSIONS & PASS, puis personnage, boutique, inventaire, classement...
	  + carte joueur (avatar, niveau, rang, crédits) + état du serveur (mode, score, chrono, joueurs)
	Affiché à l'arrivée (le joueur est spectateur) ; décor : le vestiaire 3D (LockerRoom) avec le joueur en tenue.
	En jeu : bouton MENU (touche M) → REPRENDRE / QUITTER LE MATCH.
	Manette : navigation au pad (sélection automatique du bouton JOUER).
]]

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Config = require(Modules:WaitForChild("Config"))
local LockerRoom = require(Modules:WaitForChild("LockerRoom"))
local SeasonDefinitions = require(Modules:WaitForChild("SeasonDefinitions"))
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
		TextSize = height >= 60 and 32 or height >= 50 and 24 or 18,
		TextXAlignment = Enum.TextXAlignment.Left,
		Selectable = true,
		Parent = column,
	})
	b:FindFirstChildOfClass("UIPadding").PaddingLeft = UDim.new(0, 18)
	return b
end

local playButton = menuButton(1, "JOUER", 64, C.Accent)
local resumeButton = menuButton(2, "REPRENDRE", 64, C.Green)
local careerButton = menuButton(3, "CARRIÈRE PRO", 52, Color3.fromRGB(34, 110, 70))
local clubButton = menuButton(4, "CLUB DE PROS", 52, Color3.fromRGB(128, 48, 58))
local seasonButton = menuButton(5, "MISSIONS & PASS", 52, Color3.fromRGB(120, 90, 20))
-- Pastille : récompenses à récupérer
local seasonBadge = UIKit.text({
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -4, 0.5, 0),
	Size = UDim2.fromOffset(26, 26),
	BackgroundTransparency = 0,
	BackgroundColor3 = C.Red,
	Text = "",
	TextSize = 15,
	Visible = false,
	Parent = seasonButton,
})
UIKit.corner(13).Parent = seasonBadge

local smallGrid = UIKit.create("Frame", {
	LayoutOrder = 6,
	Size = UDim2.new(1, 0, 0, 136),
	BackgroundTransparency = 1,
	Parent = column,
}, {
	UIKit.create("UIGridLayout", {
		CellSize = UDim2.new(0.5, -4, 0, 40),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
local function smallButton(order, label, panelName)
	UIKit.button({
		LayoutOrder = order,
		BackgroundColor3 = C.Card,
		Text = label,
		TextSize = 16,
		Selectable = true,
		Parent = smallGrid,
	}).Activated
		:Connect(function()
			UIKit.open(panelName)
		end)
end
smallButton(1, "PERSONNAGE", "Character")
smallButton(2, "BOUTIQUE", "Shop")
smallButton(3, "INVENTAIRE", "Inventory")
smallButton(4, "CLASSEMENT", "Leaderboard")
smallButton(5, "STATISTIQUES", "Stats")
smallButton(6, "PARAMÈTRES", "Settings")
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
careerButton.Activated:Connect(function()
	UIKit.open("Career")
end)
clubButton.Activated:Connect(function()
	UIKit.open("Club")
end)
seasonButton.Activated:Connect(function()
	UIKit.open("Season")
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

---------------------------------------------------------------- Vestiaire et musique

local function leaveLocker()
	LockerRoom.stop()
	local camera = workspace.CurrentCamera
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
			LockerRoom.start()
		end
		if music and not music.IsPlaying then
			music:Play()
		end
		if UserInputService.GamepadEnabled then
			GuiService.SelectedObject = inGame() and resumeButton or playButton
		end
	else
		leaveLocker()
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
		task.defer(leaveLocker)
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
	local waiting = 0
	if typeof(profile.Missions) == "table" and typeof(profile.Pass) == "table" then
		for index, mission in SeasonDefinitions.dailyMissions(profile.Missions.Day, player.UserId) do
			if not profile.Missions.Claimed[index] and (profile.Missions.Progress[index] or 0) >= mission.goal then
				waiting += 1
			end
		end
		waiting += math.max(0, SeasonDefinitions.tierOf(profile.Pass.Points) - profile.Pass.FreeClaimed)
	end
	seasonBadge.Visible = waiting > 0
	seasonBadge.Text = tostring(waiting)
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
