--[[
	PlayMenu (LocalScript) — StarterGui/PlayUI (ScreenGui, ResetOnSpawn = false)/PlayMenu
	Menu JOUER (bouton du menu) :
	  - une carte par mode du menu (ModeDefinitions.Menu), mode en cours mis en évidence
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
local UIKit = require(Modules:WaitForChild("UIKit"))
local WeatherPicker = require(Modules:WaitForChild("WeatherPicker"))
local ModeDefinitions = require(Modules:WaitForChild("ModeDefinitions"))

local player = game:GetService("Players").LocalPlayer
local screenGui = script.Parent
local matchState = ReplicatedStorage:WaitForChild("MatchState")
local isStudio = RunService:IsStudio()

local DARK, CARD, CARD_LIGHT = UIKit.Colors.Dark, UIKit.Colors.Card, UIKit.Colors.CardLight
local MUTED, ACCENT, GOLD = UIKit.Colors.Muted, UIKit.Colors.Accent, UIKit.Colors.Gold
local GREEN, RED = UIKit.Colors.Green, UIKit.Colors.Red

local MODE_COLORS = {
	QuickMatch = GOLD,
	Ranked = Color3.fromRGB(255, 200, 70),
	ProLeague = Color3.fromRGB(190, 120, 255),
	Penalty = Color3.fromRGB(255, 120, 80),
	Training = Color3.fromRGB(80, 210, 130),
	TrainingCourse = Color3.fromRGB(255, 120, 190),
	FreePlay = Color3.fromRGB(80, 210, 200),
}

local profile = { Level = 1, MMR = 1000 }
local queueState = nil -- dernier statut reçu

---------------------------------------------------------------- Helpers

local create, corner, text, button = UIKit.create, UIKit.corner, UIKit.text, UIKit.button

local function formatDuration(seconds)
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function formatLabel(mode)
	if mode.ruleset == "Penalty" then
		return string.format("1 contre 1 · %d tirs", mode.rounds or 5)
	elseif mode.ruleset == "Free" then
		return mode.training and "Solo · sans chrono"
			or string.format("Jusqu'à %d · sans chrono", mode.maxPlayers or 16)
	elseif mode.queue == "Public" then
		return string.format("Jusqu'à %d contre %d · %d min", mode.teamSize, mode.teamSize, mode.duration // 60)
	elseif mode.referee then
		return string.format("%d contre %d + arbitre · %d min", mode.teamSize, mode.teamSize, mode.duration // 60)
	end
	return string.format("%d contre %d · %d min", mode.teamSize, mode.teamSize, mode.duration // 60)
end

---------------------------------------------------------------- Racine

local root = UIKit.makeRoot(screenGui)

local lobbyButton = button({
	Name = "BackToLobby",
	Position = UDim2.fromOffset(16, 60),
	Size = UDim2.fromOffset(124, 32),
	BackgroundColor3 = CARD_LIGHT,
	Text = "LOBBY",
	Visible = false,
	Parent = root,
})

local panel, _, closeButton = UIKit.makePanel(root, "JOUER", UDim2.fromOffset(1000, 560))
panel.Content.Visible = false -- les cartes et la météo sont posées directement sur la fenêtre

local grid = create("Frame", {
	Position = UDim2.fromOffset(24, 76),
	Size = UDim2.new(1, -36, 0, 300),
	BackgroundTransparency = 1,
	Parent = panel,
}, {
	create("UIGridLayout", {
		CellSize = UDim2.new(1 / #ModeDefinitions.Menu, -12, 1, 0),
		CellPadding = UDim2.fromOffset(12, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

WeatherPicker.build(
	create("Frame", {
		Position = UDim2.fromOffset(24, 400),
		Size = UDim2.new(1, -40, 0, 140),
		BackgroundTransparency = 1,
		Parent = panel,
	}),
	7
)

-- Studio uniquement : boutons de test du stade et de la météo (refusés par le serveur hors Studio)
if isStudio then
	for index, info in { { "Stadium", "Test : stade suivant" }, { "Weather", "Test : météo suivante" } } do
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

local cards = {}
for index, modeId in ModeDefinitions.Menu do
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
		Position = UDim2.fromOffset(18, 24),
		Size = UDim2.new(1, -36, 0, 52),
		Font = Enum.Font.GothamBlack,
		Text = mode.short,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})
	text({
		Position = UDim2.fromOffset(18, 82),
		Size = UDim2.new(1, -36, 0, 18),
		TextSize = 15,
		TextColor3 = color,
		Text = formatLabel(mode),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})
	text({
		Position = UDim2.fromOffset(18, 114),
		Size = UDim2.new(1, -36, 0, 90),
		Font = Enum.Font.GothamMedium,
		TextSize = 15,
		TextColor3 = MUTED,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = mode.description,
		Parent = card,
	})
	local go = text({
		Name = "Go",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 18, 1, -18),
		Size = UDim2.new(1, -36, 0, 46),
		BackgroundTransparency = 0,
		BackgroundColor3 = color,
		TextColor3 = DARK,
		TextSize = 20,
		Text = "JOUER",
		Parent = card,
	})
	corner(8).Parent = go
	local badge = text({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 18, 1, -70),
		Size = UDim2.new(1, -36, 0, 16),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})
	card.Activated:Connect(function()
		-- Au menu, « 5 contre 5 » fait entrer dans le match du serveur ; les autres modes ouvrent leur terrain
		local public = mode.queue == "Public" and matchState:GetAttribute("IsReserved") ~= true
		if player:GetAttribute("InGame") ~= true and (public or isStudio) then
			Remotes.EnterGame:FireServer()
			if matchState:GetAttribute("ModeId") == modeId or not isStudio then
				return
			end
		end
		Remotes.QueueJoin:FireServer(modeId)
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
			info.badge.Text = player:GetAttribute("InGame") == true and "● EN COURS" or ""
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
		info.card.BackgroundColor3 = (allowed or isStudio) and CARD or DARK
	end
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
	if open then
		refreshCards()
		Remotes.ProfileRequest:FireServer()
	end
end
closeButton.Activated:Connect(function()
	setOpen(false)
end)
ContextActionService:BindAction("URF_PlayMenu", function(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		setOpen(not panel.Visible)
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.DPadLeft)

refreshCards()
refreshLobbyButton()

UIKit.registerPanel("Play", setOpen)
