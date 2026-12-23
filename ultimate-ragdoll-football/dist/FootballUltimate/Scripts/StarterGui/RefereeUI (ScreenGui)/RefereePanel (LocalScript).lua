--[[
	RefereePanel (LocalScript) — StarterGui/RefereeUI (ScreenGui, ResetOnSpawn = false)/RefereePanel
	Mode Arbitre :
	  - bouton DEVENIR ARBITRE quand la place est libre (mode Arbitre)
	  - console de l'arbitre (visible seulement pour lui) :
	      5 fautes (touches 1 à 5) · carton (sans / jaune / rouge) · fautif (◀ ▶, par défaut le plus
	      proche du ballon) · SIFFLER (touche X)
	      + fautes détectées automatiquement par le serveur : VALIDER (avec le carton proposé) ou IGNORER
	Le serveur vérifie que l'appel vient bien de l'arbitre et décide de la reprise (coup franc / penalty).
]]

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Config = require(Modules:WaitForChild("Config"))
local Remotes = require(Modules:WaitForChild("Remotes"))
local UIKit = require(Modules:WaitForChild("UIKit"))
local FoulDefinitions = require(Modules:WaitForChild("FoulDefinitions"))

local player = Players.LocalPlayer
local screenGui = script.Parent
local matchState = ReplicatedStorage:WaitForChild("MatchState")
local C = UIKit.Colors

local CARD_COLORS = {
	None = C.CardLight,
	Yellow = Color3.fromRGB(220, 180, 30),
	Red = Color3.fromRGB(200, 40, 40),
}

local selectedFoul = "Tackle"
local selectedCard = "None"
local selectedOffender = nil -- Player
local manualSelectionUntil = 0

---------------------------------------------------------------- Construction

local root = UIKit.makeRoot(screenGui)

local becomeButton = UIKit.button({
	Name = "BecomeReferee",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 62),
	Size = UDim2.fromOffset(200, 36),
	BackgroundColor3 = Color3.fromRGB(30, 30, 34),
	Text = "🟨 DEVENIR ARBITRE",
	Visible = false,
	Parent = root,
})

local console = UIKit.create("Frame", {
	Name = "RefereeConsole",
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 16, 1, -16),
	Size = UDim2.fromOffset(720, 220),
	BackgroundColor3 = C.Dark,
	BackgroundTransparency = 0.08,
	Visible = false,
	Parent = root,
}, {
	UIKit.corner(14),
	UIKit.create("UIStroke", { Color = Color3.fromRGB(255, 220, 90), Transparency = 0.3, Thickness = 2 }),
})

UIKit.text({
	Position = UDim2.fromOffset(14, 8),
	Size = UDim2.fromOffset(200, 22),
	TextColor3 = Color3.fromRGB(255, 220, 90),
	Text = "ARBITRE",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = console,
})
local statusLabel = UIKit.text({
	Position = UDim2.fromOffset(120, 10),
	Size = UDim2.fromOffset(300, 18),
	Font = Enum.Font.GothamMedium,
	TextColor3 = C.Muted,
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = console,
})

local foulButtons = {}
for index, foulId in FoulDefinitions.Order do
	foulButtons[foulId] = UIKit.button({
		Position = UDim2.fromOffset(14 + (index - 1) * 86, 38),
		Size = UDim2.fromOffset(80, 36),
		Text = index .. " " .. FoulDefinitions.Fouls[foulId].short,
		Parent = console,
	})
end

local cardButtons = {}
for index, card in FoulDefinitions.Cards do
	cardButtons[card] = UIKit.button({
		Position = UDim2.fromOffset(14 + (index - 1) * 140, 82),
		Size = UDim2.fromOffset(134, 32),
		Text = FoulDefinitions.CardNames[card],
		Parent = console,
	})
end

local previousButton = UIKit.button({
	Position = UDim2.fromOffset(14, 122),
	Size = UDim2.fromOffset(36, 34),
	Text = "◀",
	Parent = console,
})
local offenderLabel = UIKit.text({
	Position = UDim2.fromOffset(56, 124),
	Size = UDim2.fromOffset(250, 30),
	Text = "Fautif : —",
	Parent = console,
})
local nextButton = UIKit.button({
	Position = UDim2.fromOffset(312, 122),
	Size = UDim2.fromOffset(36, 34),
	Text = "▶",
	Parent = console,
})

local whistleButton = UIKit.button({
	Position = UDim2.fromOffset(14, 166),
	Size = UDim2.fromOffset(420, 44),
	BackgroundColor3 = C.Accent,
	Text = "📣 SIFFLER  (X)",
	Parent = console,
})

local suggestionList = UIKit.create("Frame", {
	Position = UDim2.fromOffset(450, 38),
	Size = UDim2.fromOffset(256, 172),
	BackgroundTransparency = 1,
	Parent = console,
}, { UIKit.create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
local noSuggestion = UIKit.text({
	Size = UDim2.new(1, 0, 0, 40),
	Font = Enum.Font.GothamMedium,
	TextColor3 = C.Muted,
	TextWrapped = true,
	Text = "Les fautes détectées automatiquement apparaîtront ici.",
	Parent = suggestionList,
})

---------------------------------------------------------------- Logique

local function isReferee()
	return player:GetAttribute("Role") == "Referee"
end

local function getBall()
	local folder = workspace:FindFirstChild("Football")
	return folder and folder:FindFirstChild("Ball")
end

-- Joueurs des deux équipes, du plus proche au plus loin du ballon
local function candidates()
	local list = {}
	local ball = getBall()
	for _, other in Players:GetPlayers() do
		local team = other.Team
		local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		if team and team:GetAttribute("TeamKey") and root then
			table.insert(list, { player = other, distance = ball and (root.Position - ball.Position).Magnitude or 0 })
		end
	end
	table.sort(list, function(a, b)
		return a.distance < b.distance
	end)
	local players = {}
	for _, entry in list do
		table.insert(players, entry.player)
	end
	return players
end

local function refreshSelection()
	for foulId, b in foulButtons do
		b.BackgroundColor3 = foulId == selectedFoul and C.Accent or C.CardLight
	end
	for card, b in cardButtons do
		b.BackgroundColor3 = card == selectedCard and CARD_COLORS[card] or C.Card
	end
	if selectedOffender and selectedOffender.Parent then
		local teamKey = selectedOffender.Team and selectedOffender.Team:GetAttribute("TeamKey")
		offenderLabel.Text = "Fautif : " .. selectedOffender.DisplayName
		offenderLabel.TextColor3 = teamKey and Config.Teams[teamKey].Color or C.White
	else
		offenderLabel.Text = "Fautif : —"
		offenderLabel.TextColor3 = C.White
	end
end

local function cycleOffender(step)
	local list = candidates()
	if #list == 0 then
		selectedOffender = nil
	else
		local index = table.find(list, selectedOffender) or 0
		selectedOffender = list[((index - 1 + step) % #list) + 1]
	end
	manualSelectionUntil = os.clock() + 6
	refreshSelection()
end

local function whistle(foulId, offender, card, suggestionId)
	if not offender then
		statusLabel.Text = "Choisis le fautif (◀ ▶)"
		return
	end
	Remotes.RefereeCall:FireServer(foulId, offender.UserId, card, suggestionId)
	selectedCard = "None"
	refreshSelection()
end

for foulId, b in foulButtons do
	b.Activated:Connect(function()
		selectedFoul = foulId
		refreshSelection()
	end)
end
for card, b in cardButtons do
	b.Activated:Connect(function()
		selectedCard = card
		refreshSelection()
	end)
end
previousButton.Activated:Connect(function()
	cycleOffender(-1)
end)
nextButton.Activated:Connect(function()
	cycleOffender(1)
end)
whistleButton.Activated:Connect(function()
	whistle(selectedFoul, selectedOffender, selectedCard, nil)
end)
becomeButton.Activated:Connect(function()
	Remotes.BecomeReferee:FireServer()
end)

-- Raccourcis clavier : 1-5 = faute, X = siffler (uniquement pour l'arbitre)
local keyToFoul = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5,
}
ContextActionService:BindAction(
	"URF_RefereeKeys",
	function(_, inputState, inputObject)
		if inputState ~= Enum.UserInputState.Begin or not isReferee() then
			return Enum.ContextActionResult.Pass
		end
		local foulIndex = keyToFoul[inputObject.KeyCode]
		if foulIndex then
			selectedFoul = FoulDefinitions.Order[foulIndex]
			refreshSelection()
		elseif inputObject.KeyCode == Enum.KeyCode.X then
			whistle(selectedFoul, selectedOffender, selectedCard, nil)
		end
		return Enum.ContextActionResult.Sink
	end,
	false,
	Enum.KeyCode.One,
	Enum.KeyCode.Two,
	Enum.KeyCode.Three,
	Enum.KeyCode.Four,
	Enum.KeyCode.Five,
	Enum.KeyCode.X
)

---------------------------------------------------------------- Fautes proposées par le serveur

local suggestionRows = {}

local function removeSuggestion(id)
	local row = suggestionRows[id]
	if row then
		row:Destroy()
		suggestionRows[id] = nil
	end
	noSuggestion.Visible = next(suggestionRows) == nil
end

local function addSuggestion(payload)
	noSuggestion.Visible = false
	local row = UIKit.create("Frame", {
		LayoutOrder = -payload.id,
		Size = UDim2.new(1, 0, 0, 52),
		BackgroundColor3 = C.Card,
		Parent = suggestionList,
	}, { UIKit.corner(8) })
	local cardMark = payload.suggestedCard == "Yellow" and "🟨 " or payload.suggestedCard == "Red" and "🟥 " or ""
	UIKit.text({
		Position = UDim2.fromOffset(8, 4),
		Size = UDim2.new(1, -16, 0, 18),
		Font = Enum.Font.GothamMedium,
		Text = string.format("%s%s — %s", cardMark, tostring(payload.name), tostring(payload.offender)),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})
	local validate = UIKit.button({
		Position = UDim2.fromOffset(8, 25),
		Size = UDim2.new(0.5, -12, 0, 22),
		BackgroundColor3 = C.Green,
		TextColor3 = C.Dark,
		Text = "VALIDER",
		Parent = row,
	})
	local ignore = UIKit.button({
		Position = UDim2.new(0.5, 4, 0, 25),
		Size = UDim2.new(0.5, -12, 0, 22),
		Text = "IGNORER",
		Parent = row,
	})
	validate.Activated:Connect(function()
		local offender = Players:GetPlayerByUserId(payload.offenderUserId)
		whistle(payload.foul, offender, payload.suggestedCard or "None", payload.id)
		removeSuggestion(payload.id)
	end)
	ignore.Activated:Connect(function()
		removeSuggestion(payload.id)
	end)
	suggestionRows[payload.id] = row
	-- Une proposition ne reste valable que quelques secondes
	task.delay(Config.Fouls.SuggestionLifetime, function()
		removeSuggestion(payload.id)
	end)
	-- Trois propositions maximum à l'écran
	local ids = {}
	for id in suggestionRows do
		table.insert(ids, id)
	end
	table.sort(ids)
	while #ids > 3 do
		removeSuggestion(table.remove(ids, 1))
	end
end

Remotes.MatchNotify.OnClientEvent:Connect(function(eventName, payload)
	if eventName == "FoulSuggestion" and typeof(payload) == "table" and isReferee() then
		addSuggestion(payload)
	elseif eventName == "Foul" then
		-- Faute sifflée : les propositions en attente n'ont plus lieu d'être
		for id in suggestionRows do
			removeSuggestion(id)
		end
	end
end)

---------------------------------------------------------------- Visibilité

local function refreshVisibility()
	local refereeMode = matchState:GetAttribute("RefereeMode") == true
	local hasReferee = (matchState:GetAttribute("Referee") or "") ~= ""
	console.Visible = isReferee()
	becomeButton.Visible = refereeMode and not hasReferee and not isReferee()
end
player:GetAttributeChangedSignal("Role"):Connect(refreshVisibility)
matchState:GetAttributeChangedSignal("RefereeMode"):Connect(refreshVisibility)
matchState:GetAttributeChangedSignal("Referee"):Connect(refreshVisibility)
refreshVisibility()

-- Fautif par défaut : le joueur le plus proche du ballon (sauf choix manuel récent)
task.spawn(function()
	while true do
		task.wait(0.5)
		if isReferee() then
			if os.clock() > manualSelectionUntil then
				selectedOffender = candidates()[1]
			end
			local state = matchState:GetAttribute("State")
			statusLabel.Text = (state == "Playing" or state == "Overtime") and "Jeu en cours : tu peux siffler"
				or "Jeu arrêté"
			refreshSelection()
		end
	end
end)
refreshSelection()
