--[[
	MainMenu (LocalScript) — StarterGui/MainMenu (ScreenGui, ResetOnSpawn = false)/MainMenu
	Menu principal :
	  JOUER, CARRIÈRE PRO, CLUB DE PROS, MISSIONS & PASS, puis quatre raccourcis (mon joueur, boutique, profil, réglages)
	  Inventaire : depuis MON JOUEUR. Classement : depuis PROFIL.
	  Le menu s'efface dès qu'une fenêtre est ouverte.
	Affiché à l'arrivée (le joueur est spectateur) ; décor : le vestiaire 3D (LockerRoom) avec le joueur en tenue.
	En jeu : bouton MENU (touche M) → REPRENDRE / QUITTER LE MATCH.
	Manette : navigation au pad (sélection automatique du bouton JOUER).
]]

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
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

-- Tout ce qui s'efface quand une fenêtre s'ouvre
local home = UIKit.create("Frame", {
	Name = "Home",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Parent = overlay,
})

-- Logo
for index, word in { "FOOTBALL", "ULTIMATE" } do
	UIKit.text({
		Position = UDim2.fromOffset(60, index == 1 and 38 or 92),
		Size = UDim2.fromOffset(420, 66),
		Font = Enum.Font.GothamBlack,
		Text = word,
		TextColor3 = index == 1 and C.White or C.Gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = home,
	})
end

-- Colonne de boutons
local column = UIKit.create("Frame", {
	Position = UDim2.fromOffset(60, 190),
	Size = UDim2.fromOffset(340, 470),
	BackgroundTransparency = 1,
	Parent = home,
}, { UIKit.create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }) })

-- Un seul bouton coloré : JOUER. Les autres sont sobres, avec un trait de leur couleur
local function menuButton(order, label, height, color, stripe)
	local b = UIKit.button({
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = color,
		TextColor3 = color == C.Card and C.White or C.Dark,
		Font = Enum.Font.GothamBlack,
		Text = label,
		TextSize = height >= 70 and 40 or height >= 50 and 26 or 18,
		TextXAlignment = Enum.TextXAlignment.Left,
		Selectable = true,
		Parent = column,
	})
	b:FindFirstChildOfClass("UIPadding").PaddingLeft = UDim.new(0, 22)
	if stripe then
		UIKit.create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, -14, 0.5, 0),
			Size = UDim2.new(0, 5, 0.7, 0),
			BackgroundColor3 = stripe,
			BorderSizePixel = 0,
			Parent = b,
		}, { UIKit.corner(3) })
	end
	return b
end

local playButton = menuButton(1, "JOUER", 74, C.Gold)
local resumeButton = menuButton(2, "REPRENDRE", 74, C.Gold)
local careerButton = menuButton(3, "CARRIÈRE PRO", 54, C.Card, C.Green)
local clubButton = menuButton(4, "CLUB DE PROS", 54, C.Card, C.Red)
local seasonButton = menuButton(5, "MISSIONS & PASS", 54, C.Card, C.Gold)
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
	Size = UDim2.new(1, 0, 0, 92),
	BackgroundTransparency = 1,
	Parent = column,
}, {
	UIKit.create("UIGridLayout", {
		CellSize = UDim2.new(0.5, -5, 0, 41),
		CellPadding = UDim2.fromOffset(10, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
for order, info in
	{ { "MON JOUEUR", "Character" }, { "BOUTIQUE", "Shop" }, { "PROFIL", "Stats" }, { "RÉGLAGES", "Settings" } }
do
	UIKit.button({
		LayoutOrder = order,
		BackgroundColor3 = C.Card,
		Text = info[1],
		TextSize = 15,
		Selectable = true,
		Parent = smallGrid,
	}).Activated
		:Connect(function()
			UIKit.open(info[2])
		end)
end
local quitButton = menuButton(9, "QUITTER LE MATCH", 40, C.Card, C.Red)

for button, panelName in
	{ [playButton] = "Play", [careerButton] = "Career", [clubButton] = "Club", [seasonButton] = "Season" }
do
	button.Activated:Connect(function()
		UIKit.open(panelName)
	end)
end

-- Niveau et pièces : le reste est déjà sur la carte 3D du vestiaire
local function chip(order, width, color, class)
	return class({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, order == 1 and -40 or -214, 0, 32),
		Size = UDim2.fromOffset(width, 38),
		BackgroundTransparency = 0.1,
		BackgroundColor3 = C.Card,
		TextColor3 = color,
		TextSize = 16,
		Text = "",
		Parent = home,
	})
end
local creditsChip, levelChip = chip(1, 164, C.Gold, UIKit.button), chip(2, 210, C.White, UIKit.text)
-- Les pièces ouvrent directement les packs de la boutique
creditsChip.Activated:Connect(function()
	UIKit.shopTab = "Credits"
	UIKit.open("Shop")
end)
UIKit.corner(8).Parent = levelChip

-- Match en cours sur ce serveur (seulement s'il y a quelqu'un dessus)
local serverStatus = UIKit.text({
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 60, 1, -30),
	Size = UDim2.fromOffset(700, 22),
	Font = Enum.Font.GothamMedium,
	TextColor3 = C.Muted,
	TextSize = 15,
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = home,
})

-- Bouton MENU en jeu
local menuToggle = UIKit.button({
	Name = "MenuButton",
	Position = UDim2.fromOffset(16, 14),
	Size = UDim2.fromOffset(104, 38),
	BackgroundColor3 = C.Dark,
	BackgroundTransparency = 0.15,
	Text = "MENU  [M]",
	TextSize = 14,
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
	UIKit.closeAll()
	if open then
		if not inGame() then
			LockerRoom.start()
		end
		if UserInputService.GamepadEnabled then
			GuiService.SelectedObject = inGame() and resumeButton or playButton
		end
	else
		leaveLocker()
		GuiService.SelectedObject = nil
	end
	refreshButtons()
end

resumeButton.Activated:Connect(function()
	setMenuOpen(false)
end)
quitButton.Activated:Connect(function()
	Remotes.LeaveGame:FireServer()
end)
menuToggle.Activated:Connect(function()
	setMenuOpen(true)
end)

-- Une fenêtre ouverte prend toute la place ; à sa fermeture, le menu revient
UIKit.onWindow(function()
	local shown = not UIKit.isWindowOpen()
	if shown == home.Visible then
		return
	end
	home.Visible = shown
	if shown and menuOpen and UserInputService.GamepadEnabled then
		GuiService.SelectedObject = inGame() and resumeButton or playButton
	end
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

-- Niveau, pièces, récompenses
UIKit.onProfile(function(profile)
	local ranked = profile.Ranked or {}
	local rank = ProgressionDefinitions.getRank(ranked.MMR or 1000, ranked.Matches or 0)
	levelChip.Text = string.format("Niveau %d  ·  %s", profile.Level or 1, rank.name)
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
	creditsChip.Text = UIKit.formatNumber(profile.Credits or 0) .. " pièces  +"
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
		serverStatus.Text = count == 0 and ""
			or string.format(
				"Match en cours  ·  %s %d - %d %s  ·  %d joueur%s",
				TeamIdentity.get("Home").Name,
				matchState:GetAttribute("ScoreHome") or 0,
				matchState:GetAttribute("ScoreAway") or 0,
				TeamIdentity.get("Away").Name,
				count,
				count > 1 and "s" or ""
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
