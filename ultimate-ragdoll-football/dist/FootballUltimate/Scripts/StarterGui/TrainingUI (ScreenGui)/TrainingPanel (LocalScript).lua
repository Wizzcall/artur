--[[
	TrainingPanel (LocalScript) — StarterGui/TrainingUI (ScreenGui)/TrainingPanel
	Réglages de l'entraînement, sans quitter le terrain (touche T, croix → à la manette, ou le bouton) :
	  face au but : défenseurs − / +, niveau du gardien et des défenseurs
	  parcours    : obstacles à poser devant soi, parcours tout prêts, gardien, annuler, tout effacer
	On peut continuer à courir panneau ouvert : il ne prend que la souris.
	Rien n'est décidé ici : chaque bouton envoie une demande à TrainingManager.
]]

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = require(Modules:WaitForChild("Remotes"))
local TrainingDefinitions = require(Modules:WaitForChild("TrainingDefinitions"))
local UIKit = require(Modules:WaitForChild("UIKit"))

local player = Players.LocalPlayer
local matchState = ReplicatedStorage:WaitForChild("MatchState")
local C = UIKit.Colors
local WIDTH = 300
local ON = Color3.fromRGB(34, 130, 84)

local root = UIKit.makeRoot(script.Parent)

local function send(action, value)
	Remotes.TrainingAction:FireServer(action, value)
end

local function label(parent, x, y, w, h, text, color)
	return UIKit.text({
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		Text = text,
		TextColor3 = color or C.White,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = parent,
	})
end

local function button(parent, x, y, w, h, text, callback)
	local b = UIKit.button({
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		Text = text,
		TextSize = 14,
		Parent = parent,
	})
	b.Activated:Connect(callback)
	return b
end

local toggle = UIKit.button({
	Name = "OpenTraining",
	Position = UDim2.fromOffset(16, 150),
	Size = UDim2.fromOffset(190, 34),
	BackgroundColor3 = ON,
	Text = "[T]  RÉGLER L'ENTRAÎNEMENT",
	TextSize = 13,
	Visible = false,
	Parent = root,
})

local function makePanel(name, title, height)
	local panel = UIKit.create("Frame", {
		Name = name,
		Position = UDim2.fromOffset(16, 192),
		Size = UDim2.fromOffset(WIDTH, height),
		BackgroundColor3 = C.Dark,
		BackgroundTransparency = 0.06,
		Visible = false,
		Parent = root,
	}, { UIKit.corner(14), UIKit.create("UIStroke", { Color = C.White, Transparency = 0.85, Thickness = 1.5 }) })
	label(panel, 16, 12, 260, 22, title)
	UIKit.trackWindow(panel)
	return panel
end

---------------------------------------------------------------- Face au but

local goalPanel = makePanel("Goal", "FACE AU BUT", 196)
label(goalPanel, 16, 46, 130, 16, "Défenseurs", C.Muted)
local defenderCount = label(goalPanel, 200, 66, 40, 30, "0")
defenderCount.TextXAlignment = Enum.TextXAlignment.Center

local function changeDefenders(delta)
	local count = (matchState:GetAttribute("TrainingDefenders") or 0) + delta
	if count >= 0 and count <= TrainingDefinitions.MaxDefenders then
		send("Defenders", count)
	end
end
label(goalPanel, 16, 70, 130, 22, "Le gardien et...")
button(goalPanel, 156, 64, 40, 34, "−", function()
	changeDefenders(-1)
end)
button(goalPanel, 244, 64, 40, 34, "+", function()
	changeDefenders(1)
end)

label(goalPanel, 16, 114, 200, 16, "Niveau des adversaires", C.Muted)
local levelButtons = {}
for index, level in TrainingDefinitions.Levels do
	levelButtons[index] = button(goalPanel, 16 + (index - 1) * 91, 138, 85, 36, level.name, function()
		send("Level", index)
	end)
end

---------------------------------------------------------------- Parcours

local coursePanel = makePanel("Course", "PARCOURS", 462)
label(coursePanel, 16, 42, 200, 16, "Poser devant moi", C.Muted)
for index, id in TrainingDefinitions.ObstacleOrder do
	local column, row = (index - 1) % 3, (index - 1) // 3
	button(coursePanel, 16 + column * 91, 64 + row * 42, 85, 36, TrainingDefinitions.Obstacles[id].name, function()
		send("Place", id)
	end)
end
local undoButton = button(coursePanel, 16, 198, 130, 34, "Annuler le dernier", function()
	send("Undo")
end)
undoButton.TextSize = 13
button(coursePanel, 154, 198, 130, 34, "Tout effacer", function()
	send("Clear")
end)
label(coursePanel, 16, 246, 200, 16, "Parcours tout prêts", C.Muted)
for index, id in TrainingDefinitions.PresetOrder do
	local column, row = (index - 1) % 2, (index - 1) // 2
	button(coursePanel, 16 + column * 138, 268 + row * 42, 130, 36, TrainingDefinitions.Presets[id].name, function()
		send("Preset", id)
	end)
end
local keeperButton = button(coursePanel, 16, 366, 268, 36, "", function()
	send("Keeper", matchState:GetAttribute("TrainingKeeper") ~= true)
end)
local countLabel = label(coursePanel, 16, 414, 268, 16, "", C.Muted)
local hitsLabel = label(coursePanel, 16, 434, 268, 18, "", C.Gold)

---------------------------------------------------------------- État

local open = false

local function refresh()
	local kit = matchState:GetAttribute("TrainingKit") or ""
	local shown = kit ~= ""
		and matchState:GetAttribute("State") == "Training"
		and player:GetAttribute("InGame") == true
		and player:GetAttribute("MenuOpen") ~= true
	if not shown then
		open = false
	end
	toggle.Visible = shown
	toggle.Text = open and "[T]  FERMER LES RÉGLAGES" or "[T]  RÉGLER L'ENTRAÎNEMENT"
	goalPanel.Visible = open and kit == "Goal"
	coursePanel.Visible = open and kit == "Course"

	defenderCount.Text = tostring(matchState:GetAttribute("TrainingDefenders") or 0)
	for index, b in levelButtons do
		b.BackgroundColor3 = index == matchState:GetAttribute("TrainingLevel") and ON or C.CardLight
	end
	local keeper = matchState:GetAttribute("TrainingKeeper") == true
	keeperButton.Text = keeper and "Gardien : OUI" or "Gardien : NON"
	keeperButton.BackgroundColor3 = keeper and ON or C.CardLight
	countLabel.Text = string.format(
		"Obstacles : %d / %d",
		matchState:GetAttribute("TrainingObstacles") or 0,
		TrainingDefinitions.MaxObstacles
	)
	hitsLabel.Text =
		string.format("Portes, anneaux et cibles réussis : %d", matchState:GetAttribute("TrainingHits") or 0)
end

local function switch()
	if toggle.Visible then
		open = not open
		refresh()
	end
end
toggle.Activated:Connect(switch)
ContextActionService:BindAction("URF_Training", function(_, inputState)
	if not toggle.Visible then
		return Enum.ContextActionResult.Pass
	end
	if inputState == Enum.UserInputState.Begin then
		switch()
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.T, Enum.KeyCode.DPadRight)

for _, name in { "Kit", "Defenders", "Level", "Keeper", "Obstacles", "Hits" } do
	matchState:GetAttributeChangedSignal("Training" .. name):Connect(refresh)
end
matchState:GetAttributeChangedSignal("State"):Connect(refresh)
player:GetAttributeChangedSignal("InGame"):Connect(refresh)
player:GetAttributeChangedSignal("MenuOpen"):Connect(refresh)
refresh()
