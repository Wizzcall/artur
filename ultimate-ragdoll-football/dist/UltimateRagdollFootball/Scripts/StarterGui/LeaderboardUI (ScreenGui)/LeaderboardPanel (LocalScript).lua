--[[
	LeaderboardPanel (LocalScript) — StarterGui/LeaderboardUI (ScreenGui, ResetOnSpawn = false)/LeaderboardPanel
	Panneau CLASSEMENT (touche L / bouton) :
	  - tableaux : Cote (saison en cours) · Niveau · Buts
	  - portées  : Mondial · Amis · Serveur
	  - avatar, position, nom, valeur, rang compétitif (tableau Cote), ta ligne mise en évidence
	Les données viennent uniquement du serveur (LeaderboardData).
]]

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = require(Modules:WaitForChild("Remotes"))
local ProgressionDefinitions = require(Modules:WaitForChild("ProgressionDefinitions"))
local StatsDefinitions = require(Modules:WaitForChild("StatsDefinitions"))

local player = Players.LocalPlayer
local screenGui = script.Parent

local DARK = Color3.fromRGB(14, 17, 27)
local CARD = Color3.fromRGB(26, 31, 46)
local CARD_LIGHT = Color3.fromRGB(38, 45, 66)
local WHITE = Color3.fromRGB(255, 255, 255)
local MUTED = Color3.fromRGB(160, 168, 188)
local ACCENT = Color3.fromRGB(70, 150, 255)
local GOLD = Color3.fromRGB(255, 200, 70)
local PODIUM = { Color3.fromRGB(255, 205, 70), Color3.fromRGB(205, 215, 230), Color3.fromRGB(215, 140, 80) }

local BOARDS = {
	{ id = "MMR", label = "COTE (SAISON)" },
	{ id = "Level", label = "NIVEAU" },
	{ id = "Goals", label = "BUTS" },
}
local SCOPES = {
	{ id = "Global", label = "MONDIAL" },
	{ id = "Friends", label = "AMIS" },
	{ id = "Server", label = "SERVEUR" },
}

local currentBoard, currentScope = "MMR", "Global"

---------------------------------------------------------------- Helpers

local function create(className, props, children)
	local instance = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			instance[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	instance.Parent = props.Parent
	return instance
end

local function corner(radius)
	return create("UICorner", { CornerRadius = UDim.new(0, radius) })
end

local function text(props)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or Enum.Font.GothamBold
	props.TextColor3 = props.TextColor3 or WHITE
	if props.TextSize == nil then
		props.TextScaled = true
	end
	return create("TextLabel", props)
end

local function button(props)
	props.BackgroundColor3 = props.BackgroundColor3 or CARD_LIGHT
	props.Font = props.Font or Enum.Font.GothamBold
	props.TextColor3 = props.TextColor3 or WHITE
	props.AutoButtonColor = true
	props.TextScaled = true
	local b = create("TextButton", props, { corner(8) })
	create("UIPadding", {
		PaddingTop = UDim.new(0, 5),
		PaddingBottom = UDim.new(0, 5),
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
		Parent = b,
	})
	return b
end

local function formatValue(board, value)
	if board == "Level" then
		return string.format("Niv. %d", StatsDefinitions.levelFromTotalXP(value))
	end
	return tostring(value)
end

---------------------------------------------------------------- Construction

local root =
	create("Frame", { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = screenGui })
local uiScale = create("UIScale", { Parent = root })
local function updateScale()
	local viewport = workspace.CurrentCamera.ViewportSize
	uiScale.Scale = math.clamp(math.min(viewport.X / 1280, viewport.Y / 720), 0.6, 1.4)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
updateScale()

local openButton = button({
	Name = "OpenLeaderboard",
	Position = UDim2.fromOffset(16, 146),
	Size = UDim2.fromOffset(124, 36),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.15,
	Text = "CLASSEMENT (L)",
	Parent = root,
})

local panel = create("Frame", {
	Name = "Panel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(640, 560),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.04,
	Visible = false,
	Parent = root,
}, { corner(16), create("UIStroke", { Color = WHITE, Transparency = 0.85, Thickness = 1.5 }) })

text({
	Position = UDim2.fromOffset(24, 16),
	Size = UDim2.fromOffset(300, 30),
	Font = Enum.Font.GothamBlack,
	Text = "CLASSEMENT",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = panel,
})
local seasonLabel = text({
	Position = UDim2.fromOffset(24, 48),
	Size = UDim2.new(1, -110, 0, 16),
	Font = Enum.Font.GothamMedium,
	TextColor3 = MUTED,
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = panel,
})
local closeButton = button({
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 14),
	Size = UDim2.fromOffset(36, 32),
	Text = "✕",
	Parent = panel,
})

local boardButtons, scopeButtons = {}, {}
for index, info in BOARDS do
	boardButtons[info.id] = button({
		Position = UDim2.new((index - 1) / 3, index == 1 and 24 or 4, 0, 76),
		Size = UDim2.new(1 / 3, -28, 0, 32),
		Text = info.label,
		Parent = panel,
	})
end
for index, info in SCOPES do
	scopeButtons[info.id] = button({
		Position = UDim2.new((index - 1) / 3, index == 1 and 24 or 4, 0, 114),
		Size = UDim2.new(1 / 3, -28, 0, 28),
		Text = info.label,
		Parent = panel,
	})
end

local list = create("ScrollingFrame", {
	Position = UDim2.fromOffset(24, 154),
	Size = UDim2.new(1, -48, 1, -230),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Parent = panel,
}, { create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })

local noteLabel = text({
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 24, 1, -50),
	Size = UDim2.new(1, -48, 0, 18),
	Font = Enum.Font.GothamMedium,
	TextColor3 = GOLD,
	Text = "",
	Parent = panel,
})
local myLine = text({
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 24, 1, -16),
	Size = UDim2.new(1, -48, 0, 24),
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = panel,
})

---------------------------------------------------------------- Affichage

local function clearList()
	for _, child in list:GetChildren() do
		if child:IsA("Frame") or child:IsA("TextLabel") then
			child:Destroy()
		end
	end
end

local function refreshButtons()
	for id, b in boardButtons do
		b.BackgroundColor3 = id == currentBoard and ACCENT or CARD_LIGHT
	end
	for id, b in scopeButtons do
		b.BackgroundColor3 = id == currentScope and ACCENT or CARD_LIGHT
	end
end

local function request()
	refreshButtons()
	clearList()
	text({
		Size = UDim2.new(1, 0, 0, 30),
		Font = Enum.Font.GothamMedium,
		TextColor3 = MUTED,
		Text = "Chargement...",
		Parent = list,
	})
	noteLabel.Text = ""
	Remotes.LeaderboardRequest:FireServer(currentBoard, currentScope)
end

local function addRow(entry, board)
	local isMe = entry.userId == player.UserId
	local row = create("Frame", {
		LayoutOrder = entry.rank,
		Size = UDim2.new(1, -10, 0, 40),
		BackgroundColor3 = isMe and Color3.fromRGB(30, 60, 110) or CARD,
		Parent = list,
	}, { corner(8) })
	text({
		Position = UDim2.fromOffset(8, 6),
		Size = UDim2.fromOffset(44, 28),
		Font = Enum.Font.GothamBlack,
		TextColor3 = PODIUM[entry.rank] or MUTED,
		Text = "#" .. tostring(entry.rank),
		Parent = row,
	})
	create("ImageLabel", {
		Position = UDim2.fromOffset(58, 4),
		Size = UDim2.fromOffset(32, 32),
		BackgroundColor3 = CARD_LIGHT,
		Image = entry.userId > 0 and string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48", entry.userId)
			or "",
		Parent = row,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	text({
		Position = UDim2.fromOffset(100, 8),
		Size = UDim2.new(1, -330, 0, 24),
		Text = tostring(entry.name or "?"),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})
	if board == "MMR" then
		local rank = ProgressionDefinitions.getRank(entry.value, ProgressionDefinitions.PlacementMatches)
		text({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -110, 0, 10),
			Size = UDim2.fromOffset(110, 20),
			TextColor3 = rank.color,
			Text = rank.name,
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = row,
		})
	end
	text({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 8),
		Size = UDim2.fromOffset(90, 24),
		Font = Enum.Font.GothamBlack,
		Text = formatValue(board, entry.value),
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = row,
	})
end

Remotes.LeaderboardData.OnClientEvent:Connect(function(result)
	if typeof(result) ~= "table" or result.board ~= currentBoard or result.scope ~= currentScope then
		return
	end
	clearList()
	local entries = typeof(result.entries) == "table" and result.entries or {}
	if #entries == 0 then
		text({
			Size = UDim2.new(1, 0, 0, 30),
			Font = Enum.Font.GothamMedium,
			TextColor3 = MUTED,
			Text = currentBoard == "MMR" and "Personne n'est encore classé (10 matchs Classé requis)."
				or "Aucun joueur pour l'instant.",
			Parent = list,
		})
	end
	local myRank = nil
	for _, entry in entries do
		addRow(entry, result.board)
		if entry.userId == player.UserId then
			myRank = entry.rank
		end
	end
	noteLabel.Text = result.note and tostring(result.note) or ""
	if result.myValue then
		myLine.Text = string.format(
			"Toi : %s%s",
			formatValue(result.board, result.myValue),
			myRank and ("  ·  #" .. myRank) or "  ·  hors du top affiché"
		)
	else
		myLine.Text = result.board == "MMR" and "Toi : termine tes 10 matchs de placement en Classé" or ""
	end
	local season = result.season or ProgressionDefinitions.getSeason(os.time())
	local daysLeft = math.max(0, math.ceil((ProgressionDefinitions.getSeasonEnd(season) - os.time()) / 86400))
	seasonLabel.Text = string.format("Saison %d  ·  fin dans %d jour(s)", season, daysLeft)
end)

for id, b in boardButtons do
	b.Activated:Connect(function()
		currentBoard = id
		request()
	end)
end
for id, b in scopeButtons do
	b.Activated:Connect(function()
		currentScope = id
		request()
	end)
end

local function setOpen(open)
	panel.Visible = open
	if open then
		request()
	end
end
openButton.Activated:Connect(function()
	setOpen(not panel.Visible)
end)
closeButton.Activated:Connect(function()
	setOpen(false)
end)
ContextActionService:BindAction("URF_Leaderboard", function(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		setOpen(not panel.Visible)
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.L)

refreshButtons()

-- Étape 6 : ouvert depuis le menu principal (MENU / M) ; le bouton rapide est remplacé par MENU
local UIKit = require(Modules:WaitForChild("UIKit"))
UIKit.registerPanel("Leaderboard", setOpen)
openButton.Visible = false
