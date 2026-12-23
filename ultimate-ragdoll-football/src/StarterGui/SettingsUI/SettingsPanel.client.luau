--[[
	SettingsPanel (LocalScript) — StarterGui/SettingsUI (ScreenGui, ResetOnSpawn = false)/SettingsPanel
	Menu PARAMÈTRES, sauvegardés dans le profil (même réglages sur PC, mobile et console) :
	  - volume des effets / de la musique (groupes de sons URF_SFX / URF_Music)
	  - champ de vision de la caméra
	  - sprint : maintenir ou basculer
	  - aide des touches à l'écran
	  - noms au-dessus des joueurs
	Les réglages s'appliquent tout de suite, localement ; ENREGISTRER les sauvegarde.
	Ils sont publiés en attributs locaux "Setting_*" sur le joueur pour les autres scripts client.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = require(Modules:WaitForChild("Remotes"))
local UIKit = require(Modules:WaitForChild("UIKit"))
local CustomizationDefinitions = require(Modules:WaitForChild("CustomizationDefinitions"))

local player = Players.LocalPlayer
local screenGui = script.Parent
local C = UIKit.Colors

local settings = table.clone(CustomizationDefinitions.DefaultSettings)
local loadedFromProfile = false

---------------------------------------------------------------- Application

local function setNameplatesVisible(visible)
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local head = character and character:FindFirstChild("Head")
		local gui = head and head:FindFirstChild("URFNameplate")
		if gui then
			gui.Enabled = visible
		end
	end
end

local function apply()
	local sfx = SoundService:FindFirstChild("URF_SFX")
	local music = SoundService:FindFirstChild("URF_Music")
	if sfx then
		sfx.Volume = settings.SfxVolume
	end
	if music then
		music.Volume = settings.MusicVolume
	end
	workspace.CurrentCamera.FieldOfView = settings.FieldOfView
	setNameplatesVisible(settings.ShowNameplates)
	-- Attributs locaux (non répliqués) lus par HUD et Controls
	player:SetAttribute("Setting_ShowHelp", settings.ShowHelp)
	player:SetAttribute("Setting_SprintToggle", settings.SprintToggle)
	player:SetAttribute("Setting_EffectsQuality", settings.EffectsQuality)
	player:SetAttribute("Setting_FirstPerson", settings.FirstPerson)
	player:SetAttribute("Setting_BallCamera", settings.BallCamera)
end

-- Les plaques de nom des joueurs qui apparaissent plus tard suivent le réglage
workspace.DescendantAdded:Connect(function(descendant)
	if descendant.Name == "URFNameplate" and descendant:IsA("BillboardGui") then
		descendant.Enabled = settings.ShowNameplates
	end
end)
workspace.CurrentCamera:GetPropertyChangedSignal("FieldOfView"):Connect(function()
	if workspace.CurrentCamera.FieldOfView ~= settings.FieldOfView then
		workspace.CurrentCamera.FieldOfView = settings.FieldOfView
	end
end)

---------------------------------------------------------------- Interface

local root = UIKit.makeRoot(screenGui)
local panel, content, closeButton = UIKit.makePanel(root, "PARAMÈTRES", UDim2.fromOffset(640, 680))

local list = UIKit.create("Frame", {
	Size = UDim2.new(1, 0, 1, -60),
	BackgroundTransparency = 1,
	Parent = content,
}, { UIKit.create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

local refreshers = {}

local function row(order, title)
	local frame = UIKit.create("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 52),
		BackgroundColor3 = C.Card,
		Parent = list,
	}, { UIKit.corner(10) })
	UIKit.text({
		Position = UDim2.fromOffset(16, 14),
		Size = UDim2.new(0.5, -16, 0, 24),
		Text = title,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})
	return frame
end

local function numberRow(order, title, key, step, format)
	local frame = row(order, title)
	local valueLabel = UIKit.text({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -70, 0, 12),
		Size = UDim2.fromOffset(110, 28),
		Font = Enum.Font.GothamBlack,
		Text = "",
		Parent = frame,
	})
	local rule = CustomizationDefinitions.SettingRules[key]
	for index, delta in { -step, step } do
		local b = UIKit.button({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, index == 1 and -186 or -12, 0, 10),
			Size = UDim2.fromOffset(48, 32),
			Text = delta < 0 and "−" or "+",
			Parent = frame,
		})
		b.Activated:Connect(function()
			settings[key] = math.clamp(math.floor((settings[key] + delta) * 100 + 0.5) / 100, rule.min, rule.max)
			apply()
			refreshers[key]()
		end)
	end
	refreshers[key] = function()
		valueLabel.Text = format(settings[key])
	end
end

local function toggleRow(order, title, key, onText, offText)
	local frame = row(order, title)
	local b = UIKit.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 10),
		Size = UDim2.fromOffset(220, 32),
		Text = "",
		Parent = frame,
	})
	b.Activated:Connect(function()
		settings[key] = not settings[key]
		apply()
		refreshers[key]()
	end)
	refreshers[key] = function()
		b.Text = settings[key] and onText or offText
		b.BackgroundColor3 = settings[key] and C.Accent or C.CardLight
	end
end

local function percent(v)
	return string.format("%d %%", math.floor(v * 100 + 0.5))
end
numberRow(1, "Volume des effets", "SfxVolume", 0.1, percent)
numberRow(2, "Volume de la musique", "MusicVolume", 0.1, percent)
numberRow(3, "Champ de vision", "FieldOfView", 5, function(v)
	return string.format("%d°", v)
end)
toggleRow(4, "Sprint", "SprintToggle", "BASCULE (appui)", "MAINTENIR")
toggleRow(5, "Aide des touches", "ShowHelp", "AFFICHÉE", "MASQUÉE")
toggleRow(6, "Noms au-dessus des joueurs", "ShowNameplates", "AFFICHÉS", "MASQUÉS")
toggleRow(7, "Vue du match (touche V)", "FirstPerson", "1RE PERSONNE", "3E PERSONNE")
toggleRow(8, "Caméra (touche C)", "BallCamera", "SUIT LE BALLON", "LIBRE")
numberRow(9, "Qualité des effets (public, météo)", "EffectsQuality", 1, function(v)
	return ({ "BAS", "MOYEN", "ÉLEVÉ" })[math.clamp(math.floor(v + 0.5), 1, 3)]
end)

local message = UIKit.text({
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 0, 1, -6),
	Size = UDim2.new(1, -330, 0, 22),
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = content,
})
local saveButton = UIKit.button({
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, 0, 1, 0),
	Size = UDim2.fromOffset(150, 40),
	BackgroundColor3 = C.Green,
	TextColor3 = C.Dark,
	Text = "ENREGISTRER",
	Parent = content,
})
local defaultButton = UIKit.button({
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -160, 1, 0),
	Size = UDim2.fromOffset(160, 40),
	Text = "PAR DÉFAUT",
	Parent = content,
})

local function refreshAll()
	for _, refresher in refreshers do
		refresher()
	end
end

saveButton.Activated:Connect(function()
	Remotes.SaveSettings:FireServer(settings)
	message.Text = "Paramètres enregistrés"
	message.TextColor3 = C.Green
end)
defaultButton.Activated:Connect(function()
	settings = table.clone(CustomizationDefinitions.DefaultSettings)
	apply()
	refreshAll()
	message.Text = "Valeurs par défaut (pense à enregistrer)"
	message.TextColor3 = C.Muted
end)

-- Réglages sauvegardés : appliqués dès le chargement du profil
UIKit.onProfile(function(profile)
	if loadedFromProfile or typeof(profile.Settings) ~= "table" then
		return
	end
	loadedFromProfile = true
	for key in CustomizationDefinitions.DefaultSettings do
		if profile.Settings[key] ~= nil then
			settings[key] = profile.Settings[key]
		end
	end
	apply()
	refreshAll()
end)

-- Vue et caméra changées en plein match avec les touches V et C : gardées et sauvegardées toutes seules
local saveToken = 0
for attribute, key in { Setting_FirstPerson = "FirstPerson", Setting_BallCamera = "BallCamera" } do
	player:GetAttributeChangedSignal(attribute):Connect(function()
		local value = player:GetAttribute(attribute) == true
		if settings[key] == value then
			return
		end
		settings[key] = value
		refreshers[key]()
		saveToken += 1
		local token = saveToken
		task.delay(3, function()
			if token == saveToken and loadedFromProfile then
				Remotes.SaveSettings:FireServer(settings)
			end
		end)
	end)
end

local function setOpen(open)
	panel.Visible = open
	if open then
		message.Text = ""
		refreshAll()
	end
end
closeButton.Activated:Connect(function()
	setOpen(false)
end)
UIKit.registerPanel("Settings", setOpen)

apply()
refreshAll()
