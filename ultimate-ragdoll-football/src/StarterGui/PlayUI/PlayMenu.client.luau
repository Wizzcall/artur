--[[
	PlayMenu (LocalScript) — StarterGui/PlayUI (ScreenGui, ResetOnSpawn = false)/PlayMenu
	Menu JOUER (touche J / bouton) :
	  - 10 cartes de mode (format, durée, accès), mode en cours mis en évidence
	  - modes verrouillés selon le niveau / la cote (vérifié de nouveau par le serveur)
	  - barre de recherche : mode, temps d'attente, ANNULER
	  - bouton RETOUR AU LOBBY sur les serveurs de match
	  - résultat de cote après un match classé
	Studio : choisir un mode le lance directement sur le serveur de test.
]]

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = require(Modules:WaitForChild("Remotes"))
local ModeDefinitions = require(Modules:WaitForChild("ModeDefinitions"))

local screenGui = script.Parent
local matchState = ReplicatedStorage:WaitForChild("MatchState")
local isStudio = RunService:IsStudio()

local DARK = Color3.fromRGB(14, 17, 27)
local CARD = Color3.fromRGB(26, 31, 46)
local CARD_LIGHT = Color3.fromRGB(38, 45, 66)
local WHITE = Color3.fromRGB(255, 255, 255)
local MUTED = Color3.fromRGB(160, 168, 188)
local ACCENT = Color3.fromRGB(70, 150, 255)
local GREEN = Color3.fromRGB(80, 210, 130)
local RED = Color3.fromRGB(255, 90, 75)
local GOLD = Color3.fromRGB(255, 200, 70)

local MODE_COLORS = {
	QuickMatch = Color3.fromRGB(70, 150, 255),
	Ranked = Color3.fromRGB(255, 200, 70),
	ProLeague = Color3.fromRGB(190, 120, 255),
	Penalty = Color3.fromRGB(255, 120, 80),
	Training = Color3.fromRGB(80, 210, 130),
	FreePlay = Color3.fromRGB(80, 210, 200),
}

local profile = { Level = 1, MMR = 1000 }
local queueState = nil -- dernier statut reçu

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
	if props.TextSize == nil then
		props.TextScaled = true
	end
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

local function formatDuration(seconds)
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function formatLabel(mode)
	if mode.ruleset == "Penalty" then
		return string.format("1 contre 1 · %d tirs", mode.rounds or 5)
	elseif mode.ruleset == "Free" then
		return mode.id == "Training" and "Solo · sans chrono"
			or string.format("Jusqu'à %d · sans chrono", mode.maxPlayers or 16)
	elseif mode.queue == "Public" then
		return string.format("Jusqu'à %d contre %d · %d min", mode.teamSize, mode.teamSize, mode.duration // 60)
	elseif mode.referee then
		return string.format("%d contre %d + arbitre · %d min", mode.teamSize, mode.teamSize, mode.duration // 60)
	end
	return string.format("%d contre %d · %d min", mode.teamSize, mode.teamSize, mode.duration // 60)
end

---------------------------------------------------------------- Racine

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
	Name = "OpenPlay",
	Position = UDim2.fromOffset(16, 104),
	Size = UDim2.fromOffset(124, 36),
	BackgroundColor3 = ACCENT,
	Text = "JOUER  (J)",
	Parent = root,
})

local lobbyButton = button({
	Name = "BackToLobby",
	Position = UDim2.fromOffset(16, 104),
	Size = UDim2.fromOffset(124, 32),
	BackgroundColor3 = CARD_LIGHT,
	Text = "LOBBY",
	Visible = false,
	Parent = root,
})

local panel = create("Frame", {
	Name = "Panel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(980, 640),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.04,
	Visible = false,
	Parent = root,
}, { corner(16), create("UIStroke", { Color = WHITE, Transparency = 0.85, Thickness = 1.5 }) })

text({
	Position = UDim2.fromOffset(24, 16),
	Size = UDim2.fromOffset(300, 30),
	Font = Enum.Font.GothamBlack,
	Text = "JOUER",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = panel,
})
local subtitle = text({
	Position = UDim2.fromOffset(24, 50),
	Size = UDim2.new(1, -120, 0, 18),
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

local grid = create("Frame", {
	Position = UDim2.fromOffset(24, 84),
	Size = UDim2.new(1, -48, 1, -140),
	BackgroundTransparency = 1,
	Parent = panel,
}, {
	create("UIGridLayout", {
		CellSize = UDim2.new(0.25, -10, 1 / 3, -10), -- 4 × 3 : 11 modes
		CellPadding = UDim2.fromOffset(10, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

-- Studio uniquement : boutons de test du stade et de la météo (refusés par le serveur hors Studio)
if isStudio then
	for index, info in { { "Stadium", "STADE SUIVANT (Studio)" }, { "Weather", "MÉTÉO SUIVANTE (Studio)" } } do
		local debugButton = button({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -60 - (index - 1) * 210, 0, 18),
			Size = UDim2.fromOffset(200, 28),
			BackgroundColor3 = Color3.fromRGB(40, 110, 80),
			Text = info[2],
			Parent = panel,
		})
		debugButton.Activated:Connect(function()
			Remotes.DebugEnvironment:FireServer(info[1])
		end)
	end
end

-- Case "Je veux arbitrer" (file du mode Arbitre ; dans Studio : bouton DEVENIR ARBITRE en jeu)
local wantsToReferee = false
local refereeToggle = button({
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 24, 1, -12),
	Size = UDim2.fromOffset(300, 30),
	BackgroundColor3 = CARD_LIGHT,
	Text = "☐  Je veux arbitrer (mode Arbitre)",
	Parent = panel,
})
refereeToggle.Activated:Connect(function()
	wantsToReferee = not wantsToReferee
	refereeToggle.Text = (wantsToReferee and "☑" or "☐") .. "  Je veux arbitrer (mode Arbitre)"
	refereeToggle.BackgroundColor3 = wantsToReferee and Color3.fromRGB(120, 100, 20) or CARD_LIGHT
end)

local cards = {}
for index, modeId in ModeDefinitions.Order do
	local mode = ModeDefinitions.get(modeId)
	local color = MODE_COLORS[modeId] or ACCENT
	local card = create("TextButton", {
		Name = modeId,
		LayoutOrder = index,
		BackgroundColor3 = CARD,
		AutoButtonColor = true,
		Text = "",
		Parent = grid,
	}, { corner(12) })
	local stroke = create("UIStroke", { Color = color, Thickness = 2, Transparency = 1, Parent = card })
	create("Frame", {
		Size = UDim2.new(1, 0, 0, 6),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Parent = card,
	}, { corner(3) })
	text({
		Position = UDim2.fromOffset(12, 16),
		Size = UDim2.new(1, -24, 0, 30),
		Font = Enum.Font.GothamBlack,
		TextColor3 = color,
		Text = mode.short,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})
	text({
		Position = UDim2.fromOffset(12, 50),
		Size = UDim2.new(1, -24, 0, 18),
		Text = mode.name,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})
	text({
		Position = UDim2.fromOffset(12, 72),
		Size = UDim2.new(1, -24, 0, 14),
		Font = Enum.Font.GothamMedium,
		TextColor3 = MUTED,
		Text = formatLabel(mode),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})
	text({
		Position = UDim2.fromOffset(12, 94),
		Size = UDim2.new(1, -24, 1, -130),
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = MUTED,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = mode.description,
		Parent = card,
	})
	local badge = text({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, -10),
		Size = UDim2.new(1, -24, 0, 16),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})
	card.Activated:Connect(function()
		-- Mode Arbitre : la case "Je veux arbitrer" est transmise au matchmaking
		local option = (mode.referee and wantsToReferee) and "Referee" or nil
		Remotes.QueueJoin:FireServer(modeId, option)
	end)
	cards[modeId] = { card = card, badge = badge, stroke = stroke, mode = mode }
end

local function refreshCards()
	local currentId = matchState:GetAttribute("ModeId")
	for modeId, info in cards do
		local mode = info.mode
		local allowed, reason = ModeDefinitions.checkRequirements(mode, profile)
		local searching = queueState and queueState.state == "Searching" and queueState.modeId == modeId
		info.stroke.Transparency = (modeId == currentId or searching) and 0 or 1
		if searching then
			info.badge.Text = "● RECHERCHE EN COURS"
			info.badge.TextColor3 = GOLD
		elseif modeId == currentId then
			info.badge.Text = "● EN COURS ICI"
			info.badge.TextColor3 = GREEN
		elseif not allowed then
			info.badge.Text = "🔒 " .. reason .. (isStudio and " (libre dans Studio)" or "")
			info.badge.TextColor3 = isStudio and GOLD or RED
		elseif mode.ranked then
			info.badge.Text = "CLASSÉ · ta cote : " .. tostring(profile.MMR)
			info.badge.TextColor3 = GOLD
		else
			info.badge.Text = mode.queue == "Global" and "File mondiale" or ""
			info.badge.TextColor3 = MUTED
		end
		info.card.BackgroundColor3 = (allowed or isStudio) and CARD or Color3.fromRGB(20, 23, 34)
	end
	subtitle.Text = isStudio and "Studio : cliquer un mode le lance immédiatement sur ce serveur de test."
		or string.format("Niveau %d  ·  Cote classée %d", profile.Level, profile.MMR)
end

---------------------------------------------------------------- Barre de recherche

local statusBar = create("Frame", {
	Name = "QueueStatus",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 118),
	Size = UDim2.fromOffset(460, 40),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.1,
	Visible = false,
	Parent = root,
}, { corner(10), create("UIStroke", { Color = GOLD, Transparency = 0.5, Thickness = 1.5 }) })
local statusText = text({
	Position = UDim2.fromOffset(14, 8),
	Size = UDim2.new(1, -150, 0, 24),
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = statusBar,
})
local cancelButton = button({
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -8, 0.5, 0),
	Size = UDim2.fromOffset(120, 28),
	BackgroundColor3 = RED,
	Text = "ANNULER",
	Parent = statusBar,
})

local statusToken = 0
local function showStatus(message, color, showCancel, autoHide)
	statusToken += 1
	local token = statusToken
	statusText.Text = message
	statusText.TextColor3 = color
	cancelButton.Visible = showCancel
	statusBar.Visible = true
	if autoHide then
		task.delay(autoHide, function()
			if token == statusToken then
				statusBar.Visible = false
			end
		end)
	end
end

cancelButton.Activated:Connect(function()
	Remotes.QueueLeave:FireServer()
end)

-- Chrono de la recherche
task.spawn(function()
	while true do
		task.wait(1)
		if queueState and queueState.state == "Searching" then
			local mode = ModeDefinitions.get(queueState.modeId)
			local waited = math.max(0, os.time() - (queueState.localStart or os.time()))
			statusText.Text = string.format("RECHERCHE · %s · %s", mode and mode.name or "", formatDuration(waited))
		end
	end
end)

Remotes.QueueStatus.OnClientEvent:Connect(function(status)
	if typeof(status) ~= "table" then
		return
	end
	queueState = status
	local mode = status.modeId and ModeDefinitions.get(status.modeId)
	local name = mode and mode.name or ""
	if status.state == "Searching" then
		status.localStart = os.time()
		showStatus("RECHERCHE · " .. name .. " · 0:00", GOLD, true)
	elseif status.state == "Found" then
		showStatus(tostring(status.message or "Match trouvé !"), GREEN, false)
	elseif status.state == "Teleporting" then
		showStatus(tostring(status.message or "Connexion..."), GREEN, false)
	elseif status.state == "Error" then
		showStatus(tostring(status.message or "Erreur"), RED, false, 5)
	elseif status.state == "Info" then
		showStatus(tostring(status.message or ""), ACCENT, false, 5)
		if isStudio then
			panel.Visible = false
		end
	else
		statusBar.Visible = false
	end
	refreshCards()
end)

---------------------------------------------------------------- Profil, cote, lobby

Remotes.ProfileSync.OnClientEvent:Connect(function(data)
	if typeof(data) ~= "table" then
		return
	end
	profile.Level = data.Level or profile.Level
	if typeof(data.Ranked) == "table" then
		profile.MMR = data.Ranked.MMR or profile.MMR
	end
	refreshCards()
end)

Remotes.MatchNotify.OnClientEvent:Connect(function(eventName, payload)
	if eventName == "RankedReport" and typeof(payload) == "table" then
		local delta = payload.delta or 0
		local sign = delta >= 0 and "+" or ""
		local text_ = string.format("COTE CLASSÉE : %d  (%s%d)", payload.mmr or 0, sign, delta)
		if payload.placement then
			text_ ..= "  ·  placement"
		end
		profile.MMR = payload.mmr or profile.MMR
		showStatus(text_, delta >= 0 and GREEN or RED, false, 8)
		refreshCards()
	end
end)

local function refreshLobbyButton()
	lobbyButton.Visible = matchState:GetAttribute("IsReserved") == true
end
lobbyButton.Activated:Connect(function()
	Remotes.QueueJoin:FireServer("QuickMatch")
end)

matchState:GetAttributeChangedSignal("ModeId"):Connect(refreshCards)
matchState:GetAttributeChangedSignal("IsReserved"):Connect(refreshLobbyButton)

---------------------------------------------------------------- Ouverture

local function setOpen(open)
	panel.Visible = open
	openButton.Text = open and "FERMER  (J)" or "JOUER  (J)"
	if open then
		refreshCards()
		Remotes.ProfileRequest:FireServer()
	end
end
openButton.Activated:Connect(function()
	setOpen(not panel.Visible)
end)
closeButton.Activated:Connect(function()
	setOpen(false)
end)
ContextActionService:BindAction("URF_PlayMenu", function(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		setOpen(not panel.Visible)
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.J, Enum.KeyCode.DPadLeft)

refreshCards()
refreshLobbyButton()

-- Étape 6 : ouvert depuis le menu principal (MENU / M) ; le bouton rapide est remplacé par MENU
local UIKit = require(Modules:WaitForChild("UIKit"))
UIKit.registerPanel("Play", setOpen)
openButton.Visible = false
