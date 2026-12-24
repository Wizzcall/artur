--[[
	InventoryPanel (LocalScript) — StarterGui/InventoryUI (ScreenGui, ResetOnSpawn = false)/InventoryPanel
	Menu INVENTAIRE : tout ce que le joueur possède, par catégorie, avec le nombre d'objets débloqués.
	  - Titres, traînées, couleurs de nom : ÉQUIPER directement (EquipItem, vérifié par le serveur)
	  - Tenue (maillot, short...) et animations : ouvre MON JOUEUR pour composer la tenue
	  - Célébrations : liste (touche ACTION après un but)
	L'inventaire est sauvegardé dans le profil DataStore du joueur.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = require(Modules:WaitForChild("Remotes"))
local UIKit = require(Modules:WaitForChild("UIKit"))
local ProgressionDefinitions = require(Modules:WaitForChild("ProgressionDefinitions"))
local CustomizationDefinitions = require(Modules:WaitForChild("CustomizationDefinitions"))

local _player = Players.LocalPlayer
local screenGui = script.Parent
local C = UIKit.Colors

-- Toutes les catégories : progression (étape 5) puis personnalisation (étape 6)
local CATEGORIES = {}
for _, id in { "Titles", "Trails", "Nameplates", "Celebrations" } do
	table.insert(CATEGORIES, {
		id = id,
		name = ProgressionDefinitions.CategoryNames[id],
		catalog = ProgressionDefinitions.Catalog[id],
		equipSlot = ProgressionDefinitions.EquipSlots[id],
	})
end
for _, category in CustomizationDefinitions.Categories do
	table.insert(CATEGORIES, {
		id = category.id,
		name = category.name,
		catalog = CustomizationDefinitions.Items[category.id],
		appearanceSlot = category.slot,
	})
end

local currentCategory = "Titles"
local isOpen = false

local root = UIKit.makeRoot(screenGui)
local panel, content, closeButton = UIKit.makePanel(root, "INVENTAIRE", UDim2.fromOffset(1120, 640))
UIKit.headerLink(panel, "MON JOUEUR", "Character")

local categoryList = UIKit.scroll({ Size = UDim2.new(0, 250, 1, 0), Parent = content })
UIKit.create(
	"UIListLayout",
	{ Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = categoryList }
)

local header = UIKit.text({
	Position = UDim2.fromOffset(266, 0),
	Size = UDim2.new(1, -266, 0, 24),
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = content,
})
local itemsArea = UIKit.scroll({
	Position = UDim2.fromOffset(266, 32),
	Size = UDim2.new(1, -266, 1, -32),
	Parent = content,
})
UIKit.create("UIGridLayout", {
	CellSize = UDim2.new(1 / 4, -8, 0, 60),
	CellPadding = UDim2.fromOffset(8, 8),
	SortOrder = Enum.SortOrder.LayoutOrder,
	Parent = itemsArea,
})

local categoryButtons = {}

local function ownedIds(profile, category)
	local ids = {}
	for itemId in category.catalog do
		local owned = profile.Inventory and profile.Inventory[category.id] and profile.Inventory[category.id][itemId]
		if owned or CustomizationDefinitions.isFree(category.id, itemId) then
			table.insert(ids, itemId)
		end
	end
	-- Titres saisonniers (hors catalogue fixe)
	if category.id == "Titles" and profile.Inventory and profile.Inventory.Titles then
		for itemId in profile.Inventory.Titles do
			if not category.catalog[itemId] then
				table.insert(ids, itemId)
			end
		end
	end
	table.sort(ids)
	return ids
end

local function countTotal(category)
	local total = 0
	for _ in category.catalog do
		total += 1
	end
	return total
end

local function refresh()
	local profile = UIKit.getProfile()
	if not profile or not isOpen then
		return
	end

	UIKit.clear(categoryList)
	for order, category in CATEGORIES do
		local owned = #ownedIds(profile, category)
		local b = UIKit.button({
			LayoutOrder = order,
			Size = UDim2.new(1, -8, 0, 40),
			BackgroundColor3 = category.id == currentCategory and C.Accent or C.Card,
			Text = string.format("%s  %d/%d", category.name, owned, countTotal(category)),
			TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = categoryList,
		})
		b.Activated:Connect(function()
			currentCategory = category.id
			refresh()
		end)
		categoryButtons[category.id] = b
	end

	UIKit.clear(itemsArea)
	local category
	for _, candidate in CATEGORIES do
		if candidate.id == currentCategory then
			category = candidate
		end
	end
	header.Text = category.name .. "  ·  " .. UIKit.formatNumber(profile.Credits or 0) .. " pièces"

	for order, itemId in ownedIds(profile, category) do
		local name = ProgressionDefinitions.describe(category.id, itemId)
			or (CustomizationDefinitions.getItem(category.id, itemId) or {}).name
			or itemId
		local equipped = false
		if category.equipSlot then
			equipped = profile.Equipped and profile.Equipped[category.equipSlot] == itemId
		elseif category.appearanceSlot and profile.Appearance then
			if category.id == "Accessories" then
				equipped = table.find(profile.Appearance.Accessories or {}, itemId) ~= nil
			elseif category.id == "Dribbles" then
				local move = category.catalog[itemId]
				equipped = (profile.Appearance.Dribbles or {})[move.slot] == itemId
			else
				equipped = profile.Appearance[category.appearanceSlot] == itemId
			end
		end
		local b = UIKit.button({
			LayoutOrder = order,
			BackgroundColor3 = equipped and C.Accent or C.Card,
			Text = (equipped and "✓ " or "") .. name,
			TextSize = 16,
			TextWrapped = true,
			Parent = itemsArea,
		})
		local entry = category.catalog[itemId]
		if entry and entry.color then
			b.TextColor3 = entry.color
		end
		b.Activated:Connect(function()
			if category.equipSlot then
				Remotes.EquipItem:FireServer(category.id, itemId)
			elseif category.appearanceSlot then
				UIKit.open("Character")
			end
		end)
	end
end

UIKit.onProfile(refresh)

local function setOpen(open)
	isOpen = open
	panel.Visible = open
	if open then
		Remotes.ProfileRequest:FireServer()
		refresh()
	end
end
closeButton.Activated:Connect(function()
	setOpen(false)
end)
UIKit.registerPanel("Inventory", setOpen)
