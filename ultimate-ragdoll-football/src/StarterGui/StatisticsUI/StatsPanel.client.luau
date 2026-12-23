--[[
	StatsPanel (LocalScript) — StarterGui/StatisticsUI (ScreenGui, ResetOnSpawn = false)/StatsPanel
	Interface du profil joueur, construite par code :
	  - bouton PROFIL (haut gauche) + bouton Select manette
	  - onglet FICHE      : niveau, XP, profil d'attributs, statistiques de carrière
	  - onglet ATTRIBUTS  : répartition des 10 attributs (budget commun), profils types, enregistrement
	  - onglet HISTORIQUE : 10 derniers matchs
	  - carte de fin de match : note, XP gagnée, passage de niveau, homme du match
	Le client affiche et propose ; le serveur valide et sauvegarde.
]]

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = require(Modules:WaitForChild("Remotes"))
local NationData = require(Modules:WaitForChild("NationData"))
local StatsDefinitions = require(Modules:WaitForChild("StatsDefinitions"))
local ProgressionDefinitions = require(Modules:WaitForChild("ProgressionDefinitions"))
local ModeDefinitions = require(Modules:WaitForChild("ModeDefinitions"))

local player = Players.LocalPlayer
local screenGui = script.Parent
local matchState = ReplicatedStorage:WaitForChild("MatchState")

local DARK = Color3.fromRGB(14, 17, 27)
local CARD = Color3.fromRGB(26, 31, 46)
local CARD_LIGHT = Color3.fromRGB(38, 45, 66)
local WHITE = Color3.fromRGB(255, 255, 255)
local MUTED = Color3.fromRGB(160, 168, 188)
local ACCENT = Color3.fromRGB(70, 150, 255)
local GREEN = Color3.fromRGB(80, 210, 130)
local RED = Color3.fromRGB(255, 90, 75)
local GOLD = Color3.fromRGB(255, 200, 70)

local snapshot = nil -- dernière fiche reçue du serveur
local draft = nil -- répartition en cours d'édition
local draftBuild = "Équilibré"

---------------------------------------------------------------- Helpers UI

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
	if props.TextSize == nil then
		props.TextScaled = true
	end
	local b = create("TextButton", props, { corner(8) })
	create("UIPadding", {
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 4),
		PaddingLeft = UDim.new(0, 6),
		PaddingRight = UDim.new(0, 6),
		Parent = b,
	})
	return b
end

local function formatNumber(n)
	local s = tostring(math.floor(n))
	local formatted = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (formatted:gsub("^ ", ""))
end

---------------------------------------------------------------- Racine + échelle

local root =
	create("Frame", { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = screenGui })
local uiScale = create("UIScale", { Parent = root })
local function updateScale()
	local viewport = workspace.CurrentCamera.ViewportSize
	uiScale.Scale = math.clamp(math.min(viewport.X / 1280, viewport.Y / 720), 0.6, 1.4)
	-- UIScale agrandit aussi ce cadre : taille inverse pour qu'il couvre exactement l'écran
	root.Size = UDim2.fromScale(1 / uiScale.Scale, 1 / uiScale.Scale)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
updateScale()

local openButton = button({
	Name = "OpenProfile",
	Position = UDim2.fromOffset(16, 62),
	Size = UDim2.fromOffset(124, 36),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.15,
	Text = "PROFIL  (P)",
	Parent = root,
})

local panel = create("Frame", {
	Name = "Panel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(840, 540),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.04,
	Visible = false,
	Parent = root,
}, { corner(16), create("UIStroke", { Color = WHITE, Transparency = 0.85, Thickness = 1.5 }) })

text({
	Name = "Title",
	Position = UDim2.fromOffset(24, 16),
	Size = UDim2.fromOffset(300, 28),
	Font = Enum.Font.GothamBlack,
	Text = "PROFIL JOUEUR",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = panel,
})
local closeButton = button({
	Name = "Close",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 14),
	Size = UDim2.fromOffset(36, 32),
	Text = "✕",
	Parent = panel,
})

local tabs = {}
local tabButtons = {}
local TAB_NAMES = { "FICHE", "ATTRIBUTS", "HISTORIQUE", "SAISON", "RÉCOMPENSES" }
for index, name in TAB_NAMES do
	tabButtons[name] = button({
		Name = "Tab" .. name,
		Position = UDim2.fromOffset(24 + (index - 1) * 150, 58),
		Size = UDim2.fromOffset(140, 34),
		Text = name,
		Parent = panel,
	})
	tabs[name] = create("Frame", {
		Name = "Content" .. name,
		Position = UDim2.fromOffset(24, 104),
		Size = UDim2.new(1, -48, 1, -120),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = panel,
	})
end

local currentTab = "FICHE"
local function showTab(name)
	currentTab = name
	for tabName, frame in tabs do
		frame.Visible = tabName == name
		tabButtons[tabName].BackgroundColor3 = tabName == name and ACCENT or CARD_LIGHT
	end
end
for name, b in tabButtons do
	b.Activated:Connect(function()
		showTab(name)
	end)
end

---------------------------------------------------------------- Onglet FICHE

local fiche = tabs.FICHE
local identity = create("Frame", {
	Size = UDim2.new(0, 250, 1, 0),
	BackgroundColor3 = CARD,
	Parent = fiche,
}, { corner(12) })

local levelBadge = create("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 18),
	Size = UDim2.fromOffset(110, 110),
	BackgroundColor3 = ACCENT,
	Parent = identity,
}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
text({ Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 18), Text = "NIVEAU", Parent = levelBadge })
local levelValue = text({
	Position = UDim2.fromOffset(0, 38),
	Size = UDim2.new(1, 0, 0, 52),
	Font = Enum.Font.GothamBlack,
	Text = "1",
	Parent = levelBadge,
})

local nameLabel = text({
	Position = UDim2.fromOffset(12, 138),
	Size = UDim2.new(1, -24, 0, 24),
	Text = player.DisplayName,
	Parent = identity,
})
local xpBarBack = create("Frame", {
	Position = UDim2.fromOffset(16, 172),
	Size = UDim2.new(1, -32, 0, 12),
	BackgroundColor3 = CARD_LIGHT,
	Parent = identity,
}, { corner(6) })
local xpBarFill = create("Frame", {
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = GOLD,
	BorderSizePixel = 0,
	Parent = xpBarBack,
}, { corner(6) })
local xpLabel = text({
	Position = UDim2.fromOffset(12, 188),
	Size = UDim2.new(1, -24, 0, 16),
	TextColor3 = MUTED,
	Text = "0 / 80 XP",
	Parent = identity,
})
local buildLabel = text({
	Position = UDim2.fromOffset(12, 222),
	Size = UDim2.new(1, -24, 0, 20),
	Text = "Profil : Équilibré",
	TextColor3 = ACCENT,
	Parent = identity,
})
local totalXpLabel = text({
	Position = UDim2.fromOffset(12, 250),
	Size = UDim2.new(1, -24, 0, 16),
	TextColor3 = MUTED,
	Text = "",
	Parent = identity,
})
local rankLabel = text({
	Position = UDim2.fromOffset(12, 274),
	Size = UDim2.new(1, -24, 0, 22),
	Font = Enum.Font.GothamBlack,
	Text = "",
	Parent = identity,
})
local creditsLabel = text({
	Position = UDim2.fromOffset(12, 302),
	Size = UDim2.new(1, -24, 0, 18),
	TextColor3 = GOLD,
	Text = "",
	Parent = identity,
})
local saveLabel = text({
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 12, 1, -12),
	Size = UDim2.new(1, -24, 0, 34),
	Font = Enum.Font.GothamMedium,
	TextColor3 = MUTED,
	TextWrapped = true,
	Text = "Chargement du profil...",
	Parent = identity,
})

local grid = create("Frame", {
	Position = UDim2.fromOffset(266, 0),
	Size = UDim2.new(1, -266, 1, -34),
	BackgroundTransparency = 1,
	Parent = fiche,
}, {
	create("UIGridLayout", {
		CellSize = UDim2.new(0.25, -8, 0.333, -8),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

local STAT_CARDS = {
	{ "Matchs", "Matches" },
	{ "Victoires", "Wins" },
	{ "Nuls", "Draws" },
	{ "Défaites", "Losses" },
	{ "% Victoires", "WinRate" },
	{ "Note moyenne", "AvgRating" },
	{ "Meilleure note", "BestRating" },
	{ "Homme du match", "ManOfTheMatch" },
	{ "Buts", "Goals" },
	{ "Passes D.", "Assists" },
	{ "Arrêts", "Saves" },
	{ "Tacles", "Tackles" },
}
local statValues = {}
for index, info in STAT_CARDS do
	local cardFrame = create("Frame", { LayoutOrder = index, BackgroundColor3 = CARD, Parent = grid }, { corner(10) })
	text({
		Position = UDim2.new(0, 8, 0, 8),
		Size = UDim2.new(1, -16, 0.28, 0),
		Font = Enum.Font.GothamMedium,
		TextColor3 = MUTED,
		Text = info[1],
		Parent = cardFrame,
	})
	statValues[info[2]] = text({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, -8),
		Size = UDim2.new(1, -16, 0.5, 0),
		Font = Enum.Font.GothamBlack,
		Text = "0",
		Parent = cardFrame,
	})
end
local extraLine = text({
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 266, 1, 0),
	Size = UDim2.new(1, -266, 0, 22),
	Font = Enum.Font.GothamMedium,
	TextColor3 = MUTED,
	Text = "",
	Parent = fiche,
})

---------------------------------------------------------------- Onglet ATTRIBUTS

local attrTab = tabs.ATTRIBUTS
local presetRow = create("Frame", {
	Size = UDim2.new(1, 0, 0, 30),
	BackgroundTransparency = 1,
	Parent = attrTab,
}, {
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
local presetButtons = {}
for index, preset in StatsDefinitions.Presets do
	presetButtons[preset.name] = button({
		LayoutOrder = index,
		Size = UDim2.new(1 / #StatsDefinitions.Presets, -6, 1, 0),
		Text = preset.name,
		Parent = presetRow,
	})
end

local pointsLabel = text({
	Position = UDim2.fromOffset(0, 38),
	Size = UDim2.new(1, 0, 0, 22),
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = attrTab,
})

local rowsFrame = create("Frame", {
	Position = UDim2.fromOffset(0, 66),
	Size = UDim2.new(1, 0, 0, 290),
	BackgroundTransparency = 1,
	Parent = attrTab,
}, {
	create("UIGridLayout", {
		CellSize = UDim2.new(0.5, -6, 0, 52),
		CellPadding = UDim2.fromOffset(12, 6),
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

local descriptionLabel = text({
	Position = UDim2.fromOffset(0, 364),
	Size = UDim2.new(1, 0, 0, 18),
	Font = Enum.Font.GothamMedium,
	TextColor3 = MUTED,
	Text = "Survole un attribut pour voir son effet.",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = attrTab,
})
local messageLabel = text({
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 0, 1, -4),
	Size = UDim2.new(1, -300, 0, 22),
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = attrTab,
})
local saveButton = button({
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, 0, 1, 0),
	Size = UDim2.fromOffset(160, 36),
	BackgroundColor3 = GREEN,
	TextColor3 = DARK,
	Text = "ENREGISTRER",
	Parent = attrTab,
})
local resetButton = button({
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -170, 1, 0),
	Size = UDim2.fromOffset(120, 36),
	Text = "ANNULER",
	Parent = attrTab,
})

local rowWidgets = {}
local refreshAttributes -- déclarée plus bas

local function changeAttribute(id, delta)
	if not draft then
		return
	end
	local current = draft[id]
	local remaining = StatsDefinitions.Budget - StatsDefinitions.total(draft)
	if delta > 0 then
		delta = math.min(delta, remaining, StatsDefinitions.MaxValue - current)
	else
		delta = math.max(delta, StatsDefinitions.MinValue - current)
	end
	if delta ~= 0 then
		draft[id] = current + delta
		draftBuild = "Personnalisé"
		refreshAttributes()
	end
end

for index, def in StatsDefinitions.Attributes do
	local row = create("Frame", { LayoutOrder = index, BackgroundColor3 = CARD, Parent = rowsFrame }, { corner(10) })
	text({
		Position = UDim2.fromOffset(10, 6),
		Size = UDim2.new(1, -20, 0, 16),
		Text = def.name,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})
	local valueLabel = text({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 6),
		Size = UDim2.fromOffset(40, 16),
		Font = Enum.Font.GothamBlack,
		Text = "70",
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = row,
	})
	local barBack = create("Frame", {
		Position = UDim2.fromOffset(84, 30),
		Size = UDim2.new(1, -168, 0, 12),
		BackgroundColor3 = CARD_LIGHT,
		Parent = row,
	}, { corner(6) })
	local barFill = create("Frame", {
		Size = UDim2.fromScale(0.5, 1),
		BackgroundColor3 = ACCENT,
		BorderSizePixel = 0,
		Parent = barBack,
	}, { corner(6) })

	local buttonsInfo = {
		{ "−5", -5, UDim2.fromOffset(8, 26) },
		{ "−", -1, UDim2.fromOffset(46, 26) },
		{ "+", 1, UDim2.new(1, -78, 0, 26) },
		{ "+5", 5, UDim2.new(1, -40, 0, 26) },
	}
	for _, info in buttonsInfo do
		local b = button({
			Position = info[3],
			Size = UDim2.fromOffset(32, 20),
			Text = info[1],
			TextSize = 14,
			Parent = row,
		})
		b.Activated:Connect(function()
			changeAttribute(def.id, info[2])
		end)
	end
	row.MouseEnter:Connect(function()
		descriptionLabel.Text = def.name .. " — " .. def.description
	end)
	rowWidgets[def.id] = { value = valueLabel, fill = barFill }
end

local function canEditNow()
	local state = matchState:GetAttribute("State")
	local locked = {
		Playing = true,
		Kickoff = true,
		Overtime = true,
		Penalty = true,
		Foul = true,
		FreeKick = true,
		GoalKick = true,
		PenaltyKick = true,
	}
	return not locked[state]
end

function refreshAttributes()
	if not draft then
		pointsLabel.Text = "Chargement..."
		return
	end
	local used = StatsDefinitions.total(draft)
	local remaining = StatsDefinitions.Budget - used
	pointsLabel.Text = string.format(
		"Profil : %s   •   Points restants : %d / %d   •   chaque attribut entre %d et %d",
		draftBuild,
		remaining,
		StatsDefinitions.Budget,
		StatsDefinitions.MinValue,
		StatsDefinitions.MaxValue
	)
	pointsLabel.TextColor3 = remaining > 0 and GOLD or WHITE
	for _, def in StatsDefinitions.Attributes do
		local widgets = rowWidgets[def.id]
		local value = draft[def.id]
		local ratio = StatsDefinitions.ratio(draft, def.id)
		widgets.value.Text = tostring(value)
		widgets.fill.Size = UDim2.fromScale(math.max(ratio, 0.03), 1)
		widgets.fill.BackgroundColor3 = value >= 85 and GOLD or value <= 50 and RED or ACCENT
	end
	for name, b in presetButtons do
		b.BackgroundColor3 = name == draftBuild and ACCENT or CARD_LIGHT
	end
	local editable = canEditNow()
	saveButton.AutoButtonColor = editable
	saveButton.BackgroundColor3 = editable and GREEN or CARD_LIGHT
	if not editable and messageLabel.Text == "" then
		messageLabel.Text = "Modifiable hors match (échauffement, but, fin de match)"
		messageLabel.TextColor3 = MUTED
	end
end

for name, b in presetButtons do
	b.Activated:Connect(function()
		draft = table.clone(StatsDefinitions.PresetByName[name].values)
		draftBuild = name
		refreshAttributes()
	end)
end
resetButton.Activated:Connect(function()
	if snapshot then
		draft = table.clone(snapshot.Attributes)
		draftBuild = snapshot.Build
		messageLabel.Text = ""
		refreshAttributes()
	end
end)
saveButton.Activated:Connect(function()
	if not draft then
		return
	end
	if not canEditNow() then
		messageLabel.Text = "Modifiable hors match (échauffement, but, fin de match)"
		messageLabel.TextColor3 = RED
		return
	end
	messageLabel.Text = "Enregistrement..."
	messageLabel.TextColor3 = MUTED
	Remotes.SaveBuild:FireServer(draft, draftBuild)
end)
matchState:GetAttributeChangedSignal("State"):Connect(function()
	messageLabel.Text = ""
	refreshAttributes()
end)

---------------------------------------------------------------- Onglet HISTORIQUE

local historyTab = tabs.HISTORIQUE
local historyList = create("ScrollingFrame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Parent = historyTab,
}, {
	create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
})

local RESULT_STYLE = {
	Win = { "V", GREEN },
	Draw = { "N", MUTED },
	Loss = { "D", RED },
}

local function refreshHistory()
	for _, child in historyList:GetChildren() do
		if child:IsA("Frame") or child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	local history = snapshot and snapshot.History or {}
	if #history == 0 then
		text({
			Size = UDim2.new(1, 0, 0, 30),
			Font = Enum.Font.GothamMedium,
			TextColor3 = MUTED,
			Text = "Aucun match enregistré pour l'instant.",
			Parent = historyList,
		})
		return
	end
	for index, entry in history do
		local style = RESULT_STYLE[entry.Result] or RESULT_STYLE.Draw
		local row = create("Frame", {
			LayoutOrder = index,
			Size = UDim2.new(1, -10, 0, 44),
			BackgroundColor3 = CARD,
			Parent = historyList,
		}, { corner(10) })
		local badge = create("Frame", {
			Position = UDim2.fromOffset(8, 7),
			Size = UDim2.fromOffset(30, 30),
			BackgroundColor3 = style[2],
			Parent = row,
		}, { corner(8) })
		text({
			Size = UDim2.fromScale(1, 1),
			Font = Enum.Font.GothamBlack,
			TextColor3 = DARK,
			Text = style[1],
			Parent = badge,
		})
		text({
			Position = UDim2.fromOffset(48, 0),
			Size = UDim2.new(0, 70, 1, 0),
			Font = Enum.Font.GothamBlack,
			Text = string.format("%d - %d", entry.For or 0, entry.Against or 0),
			Parent = row,
		})
		text({
			Position = UDim2.fromOffset(128, 10),
			Size = UDim2.new(1, -330, 0, 24),
			Font = Enum.Font.GothamMedium,
			TextColor3 = MUTED,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = string.format(
				"%s · %d but(s) · %d passe(s) D. · %d arrêt(s) · %d tacle(s) · %s",
				(entry.Mode and ModeDefinitions.get(entry.Mode)) and ModeDefinitions.get(entry.Mode).short or "MATCH",
				entry.Goals or 0,
				entry.Assists or 0,
				entry.Saves or 0,
				entry.Tackles or 0,
				tostring(entry.Build or "")
			),
			Parent = row,
		})
		text({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -110, 0, 6),
			Size = UDim2.fromOffset(90, 32),
			Font = Enum.Font.GothamBlack,
			TextColor3 = (entry.Rating or 0) >= 8 and GOLD or WHITE,
			Text = string.format("%.1f%s", entry.Rating or 0, entry.Motm and " ★" or ""),
			Parent = row,
		})
		text({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 12),
			Size = UDim2.fromOffset(95, 20),
			Font = Enum.Font.GothamMedium,
			TextColor3 = MUTED,
			Text = entry.Time and os.date("%d/%m %H:%M", entry.Time) or "",
			Parent = row,
		})
	end
end

---------------------------------------------------------------- Onglet SAISON

local seasonTab = tabs["SAISON"]
local seasonCard = create("Frame", {
	Size = UDim2.new(1, 0, 0, 170),
	BackgroundColor3 = CARD,
	Parent = seasonTab,
}, { corner(12) })
local seasonTitle = text({
	Position = UDim2.fromOffset(16, 12),
	Size = UDim2.new(0.5, 0, 0, 28),
	Font = Enum.Font.GothamBlack,
	Text = "SAISON 1",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = seasonCard,
})
local seasonTime = text({
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 16),
	Size = UDim2.new(0.5, -16, 0, 20),
	Font = Enum.Font.GothamMedium,
	TextColor3 = MUTED,
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Right,
	Parent = seasonCard,
})
local seasonRank = text({
	Position = UDim2.fromOffset(16, 50),
	Size = UDim2.new(1, -32, 0, 40),
	Font = Enum.Font.GothamBlack,
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = seasonCard,
})
local rankBarBack = create("Frame", {
	Position = UDim2.fromOffset(16, 100),
	Size = UDim2.new(1, -32, 0, 12),
	BackgroundColor3 = CARD_LIGHT,
	Parent = seasonCard,
}, { corner(6) })
local rankBarFill = create("Frame", {
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = GOLD,
	BorderSizePixel = 0,
	Parent = rankBarBack,
}, { corner(6) })
local seasonDetails = text({
	Position = UDim2.fromOffset(16, 122),
	Size = UDim2.new(1, -32, 0, 36),
	Font = Enum.Font.GothamMedium,
	TextColor3 = MUTED,
	TextWrapped = true,
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = seasonCard,
})
text({
	Position = UDim2.fromOffset(0, 182),
	Size = UDim2.new(1, 0, 0, 20),
	Text = "SAISONS PRÉCÉDENTES",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = seasonTab,
})
local seasonList = create("ScrollingFrame", {
	Position = UDim2.fromOffset(0, 208),
	Size = UDim2.new(1, 0, 1, -208),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Parent = seasonTab,
}, { create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

local function refreshSeason()
	if not snapshot then
		return
	end
	local ranked = snapshot.Ranked or {}
	local season = ProgressionDefinitions.getSeason(os.time())
	local daysLeft = math.max(0, math.ceil((ProgressionDefinitions.getSeasonEnd(season) - os.time()) / 86400))
	seasonTitle.Text = "SAISON " .. season
	seasonTime.Text = string.format("Fin dans %d jour(s)", daysLeft)

	local played = ranked.Matches or 0
	local mmr = ranked.MMR or 1000
	local rank = ProgressionDefinitions.getRank(mmr, played)
	seasonRank.TextColor3 = rank.color
	if played < ProgressionDefinitions.PlacementMatches then
		seasonRank.Text = string.format("PLACEMENT  %d / %d", played, ProgressionDefinitions.PlacementMatches)
		rankBarFill.Size = UDim2.fromScale(played / ProgressionDefinitions.PlacementMatches, 1)
		seasonDetails.Text = "Joue tes matchs de placement en mode Classé pour obtenir ton rang. "
			.. "Pendant le placement, ta cote évolue deux fois plus vite."
	else
		local nextRank = ProgressionDefinitions.getNextRank(rank)
		seasonRank.Text = string.format("%s  ·  %d", NationData.upper(rank.name), mmr)
		if nextRank then
			local progress = (mmr - rank.minMMR) / (nextRank.minMMR - rank.minMMR)
			rankBarFill.Size = UDim2.fromScale(math.clamp(progress, 0.02, 1), 1)
			seasonDetails.Text = string.format(
				"%d point(s) avant %s  ·  Saison : %d V / %d N / %d D  ·  Record : %d",
				nextRank.minMMR - mmr,
				nextRank.name,
				ranked.Wins or 0,
				ranked.Draws or 0,
				ranked.Losses or 0,
				ranked.Peak or mmr
			)
		else
			rankBarFill.Size = UDim2.fromScale(1, 1)
			seasonDetails.Text = "Rang maximum atteint. Défends ta place !"
		end
	end
	rankBarFill.BackgroundColor3 = rank.color

	for _, child in seasonList:GetChildren() do
		if child:IsA("Frame") or child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	local history = snapshot.SeasonHistory or {}
	if #history == 0 then
		local lifetime = snapshot.RankedLifetime or {}
		text({
			Size = UDim2.new(1, 0, 0, 26),
			Font = Enum.Font.GothamMedium,
			TextColor3 = MUTED,
			Text = string.format(
				"Aucune saison terminée. Total classé : %d match(s), %d victoire(s).",
				lifetime.Matches or 0,
				lifetime.Wins or 0
			),
			Parent = seasonList,
		})
	end
	for index, entry in history do
		local row = create("Frame", {
			LayoutOrder = index,
			Size = UDim2.new(1, -10, 0, 40),
			BackgroundColor3 = CARD,
			Parent = seasonList,
		}, { corner(10) })
		text({
			Position = UDim2.fromOffset(12, 8),
			Size = UDim2.new(1, -24, 0, 24),
			Font = Enum.Font.GothamMedium,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = string.format(
				"Saison %d  ·  Pic : %s (%d)  ·  Finale : %d  ·  %d match(s) · %d V / %d N / %d D",
				entry.Season or 0,
				tostring(entry.PeakRank or "?"),
				entry.Peak or 0,
				entry.FinalMMR or 0,
				entry.Matches or 0,
				entry.Wins or 0,
				entry.Draws or 0,
				entry.Losses or 0
			),
			Parent = row,
		})
	end
end

---------------------------------------------------------------- Onglet RÉCOMPENSES

local rewardsTab = tabs["RÉCOMPENSES"]
text({
	Size = UDim2.new(0.4, -8, 0, 20),
	Text = "ROUTE DES NIVEAUX",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = rewardsTab,
})
local roadList = create("ScrollingFrame", {
	Position = UDim2.fromOffset(0, 26),
	Size = UDim2.new(0.4, -8, 1, -26),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Parent = rewardsTab,
}, { create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })
local inventoryTitle = text({
	Position = UDim2.new(0.4, 8, 0, 0),
	Size = UDim2.new(0.6, -8, 0, 20),
	Text = "MES COSMÉTIQUES",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = rewardsTab,
})
local inventoryList = create("ScrollingFrame", {
	Position = UDim2.new(0.4, 8, 0, 26),
	Size = UDim2.new(0.6, -8, 1, -26),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Parent = rewardsTab,
}, { create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

local function clearChildren(container)
	for _, child in container:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local CATEGORY_ORDER = { "Titles", "Trails", "Nameplates", "Celebrations" }

local function refreshRewards()
	if not snapshot then
		return
	end
	local level = snapshot.Level or 1
	inventoryTitle.Text = "MES COSMÉTIQUES  ·  " .. formatNumber(snapshot.Credits or 0) .. " crédits"

	-- Route des niveaux
	clearChildren(roadList)
	local nextShown = false
	for index, milestone in ProgressionDefinitions.getMilestoneLevels() do
		local reward = ProgressionDefinitions.getLevelReward(milestone)
		local names = {}
		for _, item in reward.items do
			table.insert(names, ProgressionDefinitions.describe(item[1], item[2]))
		end
		local unlocked = level >= milestone
		local isNext = not unlocked and not nextShown
		nextShown = nextShown or isNext
		local row = create("Frame", {
			LayoutOrder = index,
			Size = UDim2.new(1, -10, 0, 34),
			BackgroundColor3 = isNext and Color3.fromRGB(60, 50, 20) or CARD,
			Parent = roadList,
		}, { corner(8) })
		text({
			Position = UDim2.fromOffset(8, 6),
			Size = UDim2.fromOffset(58, 22),
			Font = Enum.Font.GothamBlack,
			TextColor3 = unlocked and GREEN or (isNext and GOLD or MUTED),
			Text = (unlocked and "✓ " or "") .. "N" .. milestone,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = row,
		})
		text({
			Position = UDim2.fromOffset(70, 8),
			Size = UDim2.new(1, -78, 0, 18),
			Font = Enum.Font.GothamMedium,
			TextColor3 = unlocked and WHITE or MUTED,
			Text = table.concat(names, " · "),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = row,
		})
	end

	-- Inventaire et équipement
	clearChildren(inventoryList)
	local inventory = snapshot.Inventory or {}
	local equipped = snapshot.Equipped or {}
	for order, category in CATEGORY_ORDER do
		local section = create("Frame", {
			LayoutOrder = order,
			Size = UDim2.new(1, -10, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = CARD,
			Parent = inventoryList,
		}, {
			corner(10),
			create("UIPadding", {
				PaddingTop = UDim.new(0, 8),
				PaddingBottom = UDim.new(0, 8),
				PaddingLeft = UDim.new(0, 10),
				PaddingRight = UDim.new(0, 10),
			}),
		})
		text({
			Size = UDim2.new(1, 0, 0, 18),
			Text = ProgressionDefinitions.CategoryNames[category],
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = section,
		})
		local itemsFrame = create("Frame", {
			Position = UDim2.fromOffset(0, 24),
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Parent = section,
		}, {
			create("UIGridLayout", {
				CellSize = UDim2.new(1 / 3, -6, 0, 28),
				CellPadding = UDim2.fromOffset(6, 6),
				SortOrder = Enum.SortOrder.Name,
			}),
		})
		local slot = ProgressionDefinitions.EquipSlots[category]
		local ids = {}
		for itemId in inventory[category] or {} do
			table.insert(ids, itemId)
		end
		table.sort(ids)
		for _, itemId in ids do
			local isEquipped = slot ~= nil and equipped[slot] == itemId
			local b = button({
				Name = itemId,
				Text = (isEquipped and "✓ " or "")
					.. tostring(ProgressionDefinitions.describe(category, itemId) or itemId),
				BackgroundColor3 = isEquipped and ACCENT or CARD_LIGHT,
				Parent = itemsFrame,
			})
			local catalogEntry = ProgressionDefinitions.Catalog[category]
				and ProgressionDefinitions.Catalog[category][itemId]
			if category == "Trails" and catalogEntry then
				create("UIGradient", {
					Color = catalogEntry.colors,
					Transparency = NumberSequence.new(0.55),
					Parent = b,
				})
			elseif category == "Nameplates" and catalogEntry then
				b.TextColor3 = catalogEntry.color
			end
			if slot then
				b.Activated:Connect(function()
					Remotes.EquipItem:FireServer(category, itemId)
				end)
			end
		end
		if category == "Celebrations" then
			text({
				Position = UDim2.fromOffset(0, 0),
				Size = UDim2.new(1, 0, 0, 16),
				Font = Enum.Font.GothamMedium,
				TextColor3 = MUTED,
				Text = "Touche C pendant un but / l'échauffement : alterne entre tes célébrations.",
				TextXAlignment = Enum.TextXAlignment.Right,
				Parent = section,
			})
		end
	end
end

---------------------------------------------------------------- Mise à jour de la fiche

local function refreshFiche()
	if not snapshot then
		return
	end
	local s = snapshot.Stats
	levelValue.Text = tostring(snapshot.Level)
	nameLabel.Text = player.DisplayName
	if snapshot.XPToNext and snapshot.XPToNext > 0 then
		xpBarFill.Size = UDim2.fromScale(math.clamp(snapshot.XP / snapshot.XPToNext, 0, 1), 1)
		xpLabel.Text = string.format("%s / %s XP", formatNumber(snapshot.XP), formatNumber(snapshot.XPToNext))
	else
		xpBarFill.Size = UDim2.fromScale(1, 1)
		xpLabel.Text = "NIVEAU MAXIMUM"
	end
	buildLabel.Text = "Profil : " .. tostring(snapshot.Build)
	totalXpLabel.Text = "XP totale : " .. formatNumber(snapshot.TotalXP)
	local ranked = snapshot.Ranked or {}
	local rank = ProgressionDefinitions.getRank(ranked.MMR or 1000, ranked.Matches or 0)
	rankLabel.Text = rank.name
		.. (
			(ranked.Matches or 0) >= ProgressionDefinitions.PlacementMatches and ("  ·  " .. tostring(ranked.MMR))
			or ""
		)
	rankLabel.TextColor3 = rank.color
	creditsLabel.Text = "Crédits : " .. formatNumber(snapshot.Credits or 0)

	if snapshot.Guest then
		saveLabel.Text = "⚠ "
			.. tostring(snapshot.GuestReason or "Sauvegarde indisponible")
			.. " : progression non enregistrée"
		saveLabel.TextColor3 = GOLD
	else
		saveLabel.Text = "✓ Progression sauvegardée automatiquement"
		saveLabel.TextColor3 = GREEN
	end

	local values = {
		Matches = s.Matches,
		Wins = s.Wins,
		Draws = s.Draws,
		Losses = s.Losses,
		WinRate = s.Matches > 0 and string.format("%d %%", math.floor(s.Wins / s.Matches * 100 + 0.5)) or "—",
		AvgRating = s.RatingCount > 0 and string.format("%.1f", s.RatingSum / s.RatingCount) or "—",
		BestRating = s.BestRating > 0 and string.format("%.1f", s.BestRating) or "—",
		ManOfTheMatch = s.ManOfTheMatch,
		Goals = s.Goals,
		Assists = s.Assists,
		Saves = s.Saves,
		Tackles = s.Tackles,
	}
	for key, label in statValues do
		label.Text = typeof(values[key]) == "number" and formatNumber(values[key]) or tostring(values[key])
	end
	local goalsPerMatch = s.Matches > 0 and s.Goals / s.Matches or 0
	local ranked = snapshot.Ranked or {}
	extraLine.Text = string.format(
		"Cote %d (record %d)  •  Tirs %s  •  Buts/match %.2f  •  CSC %d  •  Fautes %d  •  🟨 %d  •  🟥 %d",
		ranked.MMR or 1000,
		ranked.Peak or 1000,
		formatNumber(s.Shots),
		goalsPerMatch,
		s.OwnGoals,
		s.Fouls or 0,
		s.Yellows or 0,
		s.Reds or 0
	)
end

Remotes.ProfileSync.OnClientEvent:Connect(function(data)
	if typeof(data) ~= "table" or typeof(data.Stats) ~= "table" then
		return
	end
	local firstLoad = snapshot == nil
	snapshot = data
	-- On ne remplace pas une répartition en cours d'édition
	if firstLoad or draftBuild == snapshot.Build or currentTab ~= "ATTRIBUTS" or not panel.Visible then
		draft = table.clone(snapshot.Attributes)
		draftBuild = snapshot.Build
	end
	refreshFiche()
	refreshAttributes()
	refreshHistory()
	refreshSeason()
	refreshRewards()
end)

---------------------------------------------------------------- Carte de fin de match

local reportCard = create("Frame", {
	Name = "MatchReport",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, 320, 1, -110),
	Size = UDim2.fromOffset(300, 150),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.05,
	Visible = false,
	Parent = root,
}, { corner(14), create("UIStroke", { Color = GOLD, Transparency = 0.4, Thickness = 2 }) })
local reportTitle = text({
	Position = UDim2.fromOffset(16, 12),
	Size = UDim2.new(1, -32, 0, 20),
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = reportCard,
})
local reportRating = text({
	Position = UDim2.fromOffset(16, 38),
	Size = UDim2.fromOffset(130, 52),
	Font = Enum.Font.GothamBlack,
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = reportCard,
})
local reportXP = text({
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 44),
	Size = UDim2.fromOffset(140, 30),
	Font = Enum.Font.GothamBlack,
	TextColor3 = GOLD,
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Right,
	Parent = reportCard,
})
local reportDetails = text({
	Position = UDim2.fromOffset(16, 98),
	Size = UDim2.new(1, -32, 0, 40),
	Font = Enum.Font.GothamMedium,
	TextColor3 = MUTED,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "",
	Parent = reportCard,
})

local reportToken = 0
local function showReport(title, rating, xpText, details, color)
	reportToken += 1
	local token = reportToken
	reportTitle.Text = title
	reportTitle.TextColor3 = color
	reportRating.Text = rating
	reportXP.Text = xpText
	reportDetails.Text = details
	reportCard.Visible = true
	reportCard.Position = UDim2.new(1, 320, 1, -110)
	TweenService:Create(
		reportCard,
		TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		{ Position = UDim2.new(1, -16, 1, -110) }
	):Play()
	task.delay(9, function()
		if token ~= reportToken then
			return
		end
		local out = TweenService:Create(reportCard, TweenInfo.new(0.35), { Position = UDim2.new(1, 320, 1, -110) })
		out:Play()
		out.Completed:Once(function()
			if token == reportToken then
				reportCard.Visible = false
			end
		end)
	end)
end

local RESULT_TEXT = { Win = { "VICTOIRE", GREEN }, Draw = { "MATCH NUL", MUTED }, Loss = { "DÉFAITE", RED } }

Remotes.MatchNotify.OnClientEvent:Connect(function(eventName, payload)
	if typeof(payload) ~= "table" then
		return
	end
	if eventName == "MatchReport" and payload.referee then
		showReport(
			"ARBITRAGE TERMINÉ",
			"—",
			"+" .. formatNumber(payload.xp or 0) .. " XP",
			payload.leveledUp and string.format("NIVEAU %d ATTEINT !", payload.level or 0)
				or "Merci d'avoir arbitré le match.",
			GOLD
		)
	elseif eventName == "MatchReport" then
		local resultInfo = RESULT_TEXT[payload.result] or RESULT_TEXT.Draw
		local details
		if not payload.valid then
			details = "Match d'entraînement (une seule équipe) : non comptabilisé."
		elseif not payload.eligible then
			details = "Arrivé trop tard : seules tes actions sont comptées."
		elseif payload.guest then
			details = "Sauvegarde indisponible : progression non enregistrée."
		elseif payload.leveledUp then
			details = string.format("NIVEAU %d ATTEINT !", payload.level or 0)
			if typeof(payload.rewards) == "table" and #payload.rewards > 0 then
				details ..= "  " .. table.concat(payload.rewards, " · ")
			end
			if (payload.credits or 0) > 0 then
				details ..= string.format("  ·  +%d crédits", payload.credits)
			end
		else
			details = string.format(
				"%d but(s) · %d passe(s) D. · %d arrêt(s) · %d tacle(s)",
				payload.goals or 0,
				payload.assists or 0,
				payload.saves or 0,
				payload.tackles or 0
			)
		end
		if payload.motm then
			details = "★ HOMME DU MATCH  ·  " .. details
		end
		showReport(
			"FIN DU MATCH · " .. resultInfo[1],
			string.format("%.1f", payload.rating or 0),
			(payload.xp or 0) > 0 and ("+" .. formatNumber(payload.xp) .. " XP") or "",
			details,
			resultInfo[2]
		)
	elseif eventName == "SeasonReward" then
		showReport(
			string.format("FIN DE LA SAISON %d", payload.season or 0),
			tostring(payload.rankName or ""),
			"+" .. formatNumber(payload.credits or 0) .. " crédits",
			"Titre obtenu : " .. tostring(payload.title or ""),
			GOLD
		)
	elseif eventName == "RewardsGranted" and typeof(payload.rewards) == "table" then
		showReport("RÉCOMPENSES DÉBLOQUÉES", "", "", table.concat(payload.rewards, " · "), GOLD)
	elseif eventName == "BuildResult" then
		messageLabel.Text = tostring(payload.message or "")
		messageLabel.TextColor3 = payload.ok and GREEN or RED
	end
end)

---------------------------------------------------------------- Ouverture / fermeture

local function setOpen(open)
	panel.Visible = open
	openButton.Text = open and "FERMER  (P)" or "PROFIL  (P)"
	if open then
		Remotes.ProfileRequest:FireServer()
		showTab(currentTab)
	end
end

openButton.Activated:Connect(function()
	setOpen(not panel.Visible)
end)
closeButton.Activated:Connect(function()
	setOpen(false)
end)
ContextActionService:BindAction("URF_Profile", function(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		setOpen(not panel.Visible)
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.ButtonSelect)

showTab("FICHE")
refreshAttributes()
refreshHistory()
Remotes.ProfileRequest:FireServer()
-- Le profil peut mettre quelques secondes à charger : on redemande une fois
task.delay(5, function()
	if not snapshot then
		Remotes.ProfileRequest:FireServer()
	end
end)

-- Étape 6 : ouvert depuis le menu principal (MENU / M) ; le bouton rapide est remplacé par MENU
local UIKit = require(Modules:WaitForChild("UIKit"))
UIKit.trackWindow(panel)
UIKit.registerPanel("Stats", setOpen)
openButton.Visible = false
