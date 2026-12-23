--[[
	CharacterPanel (LocalScript) — StarterGui/CharacterUI (ScreenGui, ResetOnSpawn = false)/CharacterPanel
	Menu PERSONNAGE :
	  - aperçu 3D du joueur (ViewportFrame) avec la tenue en cours d'édition, en rotation
	  - onglets : NATION · TENUE · MOTIF · COULEUR · SHORT · CHAUSSETTES · CHAUSSURES · CHEVEUX · ACCESSOIRES · NUMÉRO · ANIMATIONS
	  - objets non possédés : prix + lien BOUTIQUE ; le serveur revalide tout à l'enregistrement
	  - touche ACTION à l'échauffement : joue l'animation équipée
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Config = require(Modules:WaitForChild("Config"))
local Remotes = require(Modules:WaitForChild("Remotes"))
local UIKit = require(Modules:WaitForChild("UIKit"))
local CustomizationDefinitions = require(Modules:WaitForChild("CustomizationDefinitions"))
local AppearanceBuilder = require(Modules:WaitForChild("AppearanceBuilder"))
local FlagBuilder = require(Modules:WaitForChild("FlagBuilder"))
local NationData = require(Modules:WaitForChild("NationData"))
local SkillDefinitions = require(Modules:WaitForChild("SkillDefinitions"))

local player = Players.LocalPlayer
local screenGui = script.Parent
local matchState = ReplicatedStorage:WaitForChild("MatchState")
local C = UIKit.Colors
local Items = CustomizationDefinitions.Items

local NEUTRAL_COLOR = Color3.fromRGB(90, 96, 112)

local draft = table.clone(CustomizationDefinitions.DefaultAppearance)
draft.Accessories = {}
draft.Dribbles = table.clone(draft.Dribbles)
local currentTab = "Nations"
local isOpen = false

local TABS = {
	{ id = "Nations", label = "NATION" },
	{ id = "Outfits", label = "TENUE" },
	{ id = "Looks", label = "LOOKS" },
	{ id = "Hairstyles", label = "COIFFURE" },
	{ id = "Beards", label = "BARBE" },
	{ id = "HairTints", label = "TEINTE" },
	{ id = "Dribbles", label = "DRIBBLES" },
	{ id = "Patterns", label = "MOTIF" },
	{ id = "Accents", label = "COULEUR" },
	{ id = "Shorts", label = "SHORT" },
	{ id = "Socks", label = "CHAUSSETTES" },
	{ id = "Shoes", label = "CHAUSSURES" },
	{ id = "Accessories", label = "ACCESSOIRES" },
	{ id = "Number", label = "NUMÉRO" },
	{ id = "Emotes", label = "ANIMATIONS" },
}

---------------------------------------------------------------- Outils

local function owns(category, itemId)
	if CustomizationDefinitions.isFree(category, itemId) then
		return true
	end
	local profile = UIKit.getProfile()
	local inventory = profile and profile.Inventory and profile.Inventory[category]
	return inventory ~= nil and inventory[itemId] == true
end

local function copyAppearance(appearance)
	local copy = table.clone(appearance)
	copy.Accessories = table.clone(appearance.Accessories or {})
	copy.Dribbles = table.clone(appearance.Dribbles or {})
	return copy
end

local function teamColor()
	local team = player.Team
	local key = team and team:GetAttribute("TeamKey")
	return key and Config.Teams[key].Color or NEUTRAL_COLOR
end

---------------------------------------------------------------- Construction

local root = UIKit.makeRoot(screenGui)
local panel, content, closeButton = UIKit.makePanel(root, "PERSONNAGE", UDim2.fromOffset(1000, 590))

local viewport = UIKit.create("ViewportFrame", {
	Size = UDim2.new(0, 330, 1, 0),
	BackgroundColor3 = C.Card,
	Ambient = Color3.fromRGB(170, 170, 180),
	LightColor = Color3.fromRGB(255, 255, 255),
	LightDirection = Vector3.new(-1, -1, -1),
	Parent = content,
}, { UIKit.corner(12) })
local worldModel = UIKit.create("WorldModel", { Parent = viewport })
local viewportCamera = Instance.new("Camera")
viewportCamera.FieldOfView = 40
viewportCamera.Parent = viewport
viewport.CurrentCamera = viewportCamera
local previewHint = UIKit.text({
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -10),
	Size = UDim2.new(1, -20, 0, 16),
	Font = Enum.Font.GothamMedium,
	TextColor3 = C.Muted,
	Text = "Aperçu (non enregistré)",
	Parent = viewport,
})

local right = UIKit.create("Frame", {
	Position = UDim2.fromOffset(346, 0),
	Size = UDim2.new(1, -346, 1, 0),
	BackgroundTransparency = 1,
	Parent = content,
})
local tabBar = UIKit.create("Frame", {
	Size = UDim2.new(1, 0, 0, 110),
	BackgroundTransparency = 1,
	Parent = right,
}, {
	UIKit.create("UIGridLayout", {
		CellSize = UDim2.new(1 / 6, -6, 0, 32),
		CellPadding = UDim2.fromOffset(6, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
local tabButtons = {}
for index, tab in TABS do
	tabButtons[tab.id] = UIKit.button({ LayoutOrder = index, Text = tab.label, Parent = tabBar })
end

local itemsArea = UIKit.scroll({
	Position = UDim2.fromOffset(0, 120),
	Size = UDim2.new(1, 0, 1, -178),
	Parent = right,
})
UIKit.create("UIGridLayout", {
	CellSize = UDim2.new(1 / 3, -8, 0, 64),
	CellPadding = UDim2.fromOffset(8, 8),
	SortOrder = Enum.SortOrder.LayoutOrder,
	Parent = itemsArea,
})

local message = UIKit.text({
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 0, 1, -6),
	Size = UDim2.new(1, -300, 0, 22),
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = right,
})
local saveButton = UIKit.button({
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, 0, 1, 0),
	Size = UDim2.fromOffset(150, 40),
	BackgroundColor3 = C.Green,
	TextColor3 = C.Dark,
	Text = "ENREGISTRER",
	Parent = right,
})
local resetButton = UIKit.button({
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -160, 1, 0),
	Size = UDim2.fromOffset(120, 40),
	Text = "ANNULER",
	Parent = right,
})

---------------------------------------------------------------- Aperçu 3D

local preview = nil
local previewAngle = 0

local function applyPreview()
	local outfit = NationData.resolveKit(draft, { seed = player.UserId })
	AppearanceBuilder.apply(preview, draft, teamColor(), player.DisplayName, outfit)
end

local function rebuildPreview()
	if preview then
		preview:Destroy()
		preview = nil
	end
	local character = player.Character
	if not character then
		previewHint.Text = "Personnage en cours de chargement..."
		return
	end
	character.Archivable = true
	local clone = character:Clone()
	if not clone then
		return
	end
	for _, descendant in clone:GetDescendants() do
		if descendant:IsA("LuaSourceContainer") or descendant:IsA("BillboardGui") or descendant:IsA("Highlight") then
			descendant:Destroy()
		end
	end
	local cloneRoot = clone:FindFirstChild("HumanoidRootPart")
	if cloneRoot then
		cloneRoot.Anchored = true
	end
	clone:PivotTo(CFrame.new())
	clone.Parent = worldModel
	preview = clone
	applyPreview()
	previewHint.Text = "Aperçu (non enregistré)"
end

local function refreshPreviewAppearance()
	if preview then
		applyPreview()
	end
end

RunService.RenderStepped:Connect(function(dt)
	if not isOpen or not preview then
		return
	end
	previewAngle += dt * 0.6
	preview:PivotTo(CFrame.Angles(0, previewAngle, 0))
	viewportCamera.CFrame = CFrame.lookAt(Vector3.new(0, 1.2, -11), Vector3.new(0, 0.4, 0))
end)

---------------------------------------------------------------- Onglets

local refreshItems -- déclarée plus bas

local function itemCard(order, labelText, sublabel, selected, locked, color, onClick)
	local b = UIKit.button({
		LayoutOrder = order,
		Text = "",
		BackgroundColor3 = selected and C.Accent or C.Card,
		Parent = itemsArea,
	})
	if color then
		UIKit.create("Frame", {
			Position = UDim2.fromOffset(6, 6),
			Size = UDim2.fromOffset(14, 42),
			BackgroundColor3 = color,
			Parent = b,
		}, { UIKit.corner(4) })
	end
	UIKit.text({
		Position = UDim2.fromOffset(color and 28 or 6, 4),
		Size = UDim2.new(1, color and -34 or -12, 0, 22),
		Text = (selected and "✓ " or "") .. labelText,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = b,
	})
	UIKit.text({
		Position = UDim2.fromOffset(color and 28 or 6, 30),
		Size = UDim2.new(1, color and -34 or -12, 0, 16),
		Font = Enum.Font.GothamMedium,
		TextColor3 = locked and C.Gold or C.Muted,
		Text = sublabel,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = b,
	})
	b.Activated:Connect(onClick)
	return b
end

local function showLocked(category, itemId)
	local item = CustomizationDefinitions.getItem(category, itemId)
	message.Text = string.format("« %s » : disponible dans la BOUTIQUE (%d crédits)", item.name, item.price)
	message.TextColor3 = C.Gold
end

local function categoryTab(category)
	local slot = CustomizationDefinitions.CategoryById[category].slot
	for order, itemId in CustomizationDefinitions.sortedIds(category) do
		local item = Items[category][itemId]
		local owned = owns(category, itemId)
		local selected
		if category == "Accessories" then
			selected = table.find(draft.Accessories, itemId) ~= nil
		elseif category == "Dribbles" then
			selected = draft.Dribbles[item.slot] == itemId
		elseif category == "Looks" then
			selected = item.wear.Hairstyle == draft.Hairstyle
				and item.wear.Beard == draft.Beard
				and item.wear.HairTint == draft.HairTint
		else
			selected = draft[slot] == itemId
		end
		local sublabel = owned and (selected and "Sélectionné" or "Possédé")
			or ("🔒 " .. item.price .. " crédits")
		if category == "Dribbles" then
			sublabel = SkillDefinitions.SlotNames[item.slot] .. "  ·  " .. sublabel
		end
		local card = itemCard(order, item.name, sublabel, selected, not owned, item.color, function()
			if not owned then
				showLocked(category, itemId)
				-- Essayage : visible sur l'aperçu, sans être enregistré
				local saved = draft
				if category == "Looks" then
					draft = CustomizationDefinitions.wearLook(saved, itemId)
				elseif slot and not CustomizationDefinitions.CategoryById[category].multiple then
					draft = copyAppearance(saved)
					draft[slot] = itemId
				end
				refreshPreviewAppearance()
				draft = saved
				return
			end
			if category == "Accessories" then
				local index = table.find(draft.Accessories, itemId)
				if index then
					table.remove(draft.Accessories, index)
				elseif #draft.Accessories < CustomizationDefinitions.MaxAccessories then
					table.insert(draft.Accessories, itemId)
				else
					message.Text = string.format("%d accessoires maximum", CustomizationDefinitions.MaxAccessories)
					message.TextColor3 = C.Red
					return
				end
			elseif category == "Dribbles" then
				draft.Dribbles[item.slot] = itemId
			elseif category == "Looks" then
				draft = CustomizationDefinitions.wearLook(draft, itemId)
			else
				draft[slot] = itemId
			end
			local hidden = category == "Patterns" and draft.Outfit ~= "Classic"
			message.Text = hidden and "Motif visible avec la tenue « Classique »" or ""
			message.TextColor3 = C.Muted
			refreshPreviewAppearance()
			refreshItems()
		end)
		if item.flag then
			FlagBuilder.create(item.flag, {
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, 0, 1, 0),
				Size = UDim2.fromOffset(33, 22),
				Parent = card,
			})
		end
	end
end

local function numberTab()
	local deltas = { { "−10", -10 }, { "−1", -1 }, { "+1", 1 }, { "+10", 10 } }
	itemCard(0, "Numéro " .. tostring(draft.Number), "Entre 1 et 99", true, false, nil, function() end)
	for order, info in deltas do
		itemCard(order, info[1], "Changer le numéro", false, false, nil, function()
			draft.Number = math.clamp(draft.Number + info[2], 1, 99)
			refreshPreviewAppearance()
			refreshItems()
		end)
	end
	itemCard(
		10,
		draft.ShowName and "Nom au dos : OUI" or "Nom au dos : NON",
		"Cliquer pour changer",
		draft.ShowName,
		false,
		nil,
		function()
			draft.ShowName = not draft.ShowName
			refreshPreviewAppearance()
			refreshItems()
		end
	)
end

function refreshItems()
	UIKit.clear(itemsArea)
	for id, b in tabButtons do
		b.BackgroundColor3 = id == currentTab and C.Accent or C.CardLight
	end
	if currentTab == "Number" then
		numberTab()
	else
		categoryTab(currentTab)
		if currentTab == "Emotes" then
			itemCard(99, "Tester l'animation", "Touche ACTION à l'échauffement", false, false, nil, function()
				message.Text = "À l'échauffement, la touche ACTION joue ton animation"
				message.TextColor3 = C.Muted
			end)
		end
	end
end

for id, b in tabButtons do
	b.Activated:Connect(function()
		currentTab = id
		refreshItems()
	end)
end

---------------------------------------------------------------- Enregistrement

local function loadFromProfile()
	local profile = UIKit.getProfile()
	if profile and typeof(profile.Appearance) == "table" then
		draft = copyAppearance(CustomizationDefinitions.migrateAppearance(profile.Appearance))
	end
end

saveButton.Activated:Connect(function()
	message.Text = "Enregistrement..."
	message.TextColor3 = C.Muted
	Remotes.SaveAppearance:FireServer(draft)
end)
resetButton.Activated:Connect(function()
	loadFromProfile()
	message.Text = ""
	refreshPreviewAppearance()
	refreshItems()
end)
Remotes.MatchNotify.OnClientEvent:Connect(function(eventName, payload)
	if eventName == "AppearanceResult" and typeof(payload) == "table" then
		message.Text = tostring(payload.message or "")
		message.TextColor3 = payload.ok and C.Green or C.Red
	end
end)

UIKit.onProfile(function()
	if not isOpen then
		loadFromProfile()
	end
	if isOpen then
		refreshItems()
	end
end)

---------------------------------------------------------------- Animations

local EMOTE_BLOCKED = {
	Playing = true,
	Overtime = true,
	Kickoff = true,
	Penalty = true,
	Foul = true,
	FreeKick = true,
	GoalKick = true,
	PenaltyKick = true,
}
local currentTrack = nil

local function playEmote()
	if EMOTE_BLOCKED[matchState:GetAttribute("State")] then
		return
	end
	local profile = UIKit.getProfile()
	local emoteId = profile and profile.Appearance and profile.Appearance.Emote or "Wave"
	local emote = Items.Emotes[emoteId]
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	local animate = character and character:FindFirstChild("Animate")
	local folder = emote and animate and animate:FindFirstChild(emote.key)
	local animation = folder and folder:FindFirstChildWhichIsA("Animation", true)
	if not animator or not animation then
		return -- avatar sans cette animation (certains R6) : rien à jouer
	end
	if currentTrack then
		currentTrack:Stop()
	end
	currentTrack = animator:LoadAnimation(animation)
	currentTrack.Priority = Enum.AnimationPriority.Action
	currentTrack:Play()
	-- S'arrête dès que le joueur bouge
	local connection
	connection = humanoid:GetPropertyChangedSignal("MoveDirection"):Connect(function()
		if humanoid.MoveDirection.Magnitude > 0.1 and currentTrack then
			currentTrack:Stop()
			connection:Disconnect()
		end
	end)
end

-- Demandée par Controls (touche ACTION pendant l'échauffement)
player:GetAttributeChangedSignal("EmoteRequest"):Connect(playEmote)

---------------------------------------------------------------- Ouverture

local function setOpen(open)
	isOpen = open
	panel.Visible = open
	if open then
		loadFromProfile()
		message.Text = ""
		rebuildPreview()
		refreshItems()
	elseif preview then
		preview:Destroy()
		preview = nil
	end
end
closeButton.Activated:Connect(function()
	setOpen(false)
end)
player.CharacterAppearanceLoaded:Connect(function()
	if isOpen then
		rebuildPreview()
	end
end)

UIKit.registerPanel("Character", setOpen)
