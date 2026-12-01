--[[
	ShopPanel (LocalScript) — StarterGui/ShopUI (ScreenGui, ResetOnSpawn = false)/ShopPanel
	Menu BOUTIQUE (cosmétiques uniquement) :
	  - À LA UNE : 4 objets tirés chaque jour (identiques pour tous), -25 %
	  - toutes les catégories, prix, objets possédés
	  - ACHETER → le serveur vérifie le solde et le prix (le client n'envoie jamais de prix)
	  - packs de crédits en Robux, affichés seulement s'ils sont configurés (Config.Shop)
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Config = require(Modules:WaitForChild("Config"))
local Remotes = require(Modules:WaitForChild("Remotes"))
local UIKit = require(Modules:WaitForChild("UIKit"))
local CustomizationDefinitions = require(Modules:WaitForChild("CustomizationDefinitions"))

local player = Players.LocalPlayer
local screenGui = script.Parent
local C = UIKit.Colors

local currentCategory = "Featured"
local isOpen = false

local root = UIKit.makeRoot(screenGui)
local panel, content, closeButton = UIKit.makePanel(root, "BOUTIQUE", UDim2.fromOffset(980, 580))

local creditsLabel = UIKit.text({
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -60, 0, 18),
	Size = UDim2.fromOffset(300, 26),
	Font = Enum.Font.GothamBlack,
	TextColor3 = C.Gold,
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Right,
	Parent = panel,
})

local tabs = { { id = "Featured", name = "À LA UNE" } }
for _, category in CustomizationDefinitions.Categories do
	table.insert(tabs, { id = category.id, name = string.upper(category.name) })
end
local hasPacks = false
for _, pack in Config.Shop.CreditPacks do
	if pack.productId ~= 0 then
		hasPacks = true
	end
end
if hasPacks then
	table.insert(tabs, { id = "Credits", name = "CRÉDITS (ROBUX)" })
end

local tabList = UIKit.scroll({ Size = UDim2.new(0, 230, 1, -30), Parent = content })
UIKit.create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = tabList })
local tabButtons = {}
for order, tab in tabs do
	tabButtons[tab.id] = UIKit.button({
		LayoutOrder = order,
		Size = UDim2.new(1, -8, 0, 38),
		Text = tab.name,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = tabList,
	})
end

local info = UIKit.text({
	Position = UDim2.fromOffset(246, 0),
	Size = UDim2.new(1, -246, 0, 22),
	Font = Enum.Font.GothamMedium,
	TextColor3 = C.Muted,
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = content,
})
local itemsArea = UIKit.scroll({
	Position = UDim2.fromOffset(246, 30),
	Size = UDim2.new(1, -246, 1, -64),
	Parent = content,
})
UIKit.create("UIGridLayout", {
	CellSize = UDim2.new(1 / 3, -8, 0, 120),
	CellPadding = UDim2.fromOffset(8, 8),
	SortOrder = Enum.SortOrder.LayoutOrder,
	Parent = itemsArea,
})
local message = UIKit.text({
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 246, 1, 0),
	Size = UDim2.new(1, -246, 0, 24),
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = content,
})

local function owns(profile, category, itemId)
	if CustomizationDefinitions.isFree(category, itemId) then
		return true
	end
	local inventory = profile and profile.Inventory and profile.Inventory[category]
	return inventory ~= nil and inventory[itemId] == true
end

local function itemCard(order, category, itemId)
	local profile = UIKit.getProfile()
	local item = CustomizationDefinitions.getItem(category, itemId)
	local price, discounted = CustomizationDefinitions.getPrice(category, itemId, os.time())
	local owned = owns(profile, category, itemId)
	local canAfford = profile and (profile.Credits or 0) >= price

	local cardFrame = UIKit.create("Frame", {
		LayoutOrder = order,
		BackgroundColor3 = C.Card,
		Parent = itemsArea,
	}, { UIKit.corner(10) })
	if item.color then
		UIKit.create("Frame", {
			Position = UDim2.fromOffset(10, 10),
			Size = UDim2.new(1, -20, 0, 10),
			BackgroundColor3 = item.color,
			Parent = cardFrame,
		}, { UIKit.corner(4) })
	end
	UIKit.text({
		Position = UDim2.fromOffset(10, 26),
		Size = UDim2.new(1, -20, 0, 22),
		Text = item.name,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = cardFrame,
	})
	UIKit.text({
		Position = UDim2.fromOffset(10, 50),
		Size = UDim2.new(1, -20, 0, 16),
		Font = Enum.Font.GothamMedium,
		TextColor3 = C.Muted,
		Text = CustomizationDefinitions.CategoryById[category].name,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = cardFrame,
	})
	local buyText
	if owned then
		buyText = "POSSÉDÉ"
	elseif discounted then
		buyText = string.format("%d  (au lieu de %d)", price, item.price)
	else
		buyText = string.format("ACHETER · %d", price)
	end
	local buy = UIKit.button({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 10, 1, -10),
		Size = UDim2.new(1, -20, 0, 34),
		BackgroundColor3 = owned and C.CardLight or (canAfford and C.Green or C.Red),
		TextColor3 = owned and C.Muted or C.Dark,
		Text = buyText,
		Parent = cardFrame,
	})
	buy.Activated:Connect(function()
		if owned then
			return
		end
		message.Text = "Achat en cours..."
		message.TextColor3 = C.Muted
		Remotes.BuyItem:FireServer(category, itemId)
	end)
end

local function packCard(order, pack)
	local cardFrame = UIKit.create(
		"Frame",
		{ LayoutOrder = order, BackgroundColor3 = C.Card, Parent = itemsArea },
		{ UIKit.corner(10) }
	)
	UIKit.text({
		Position = UDim2.fromOffset(10, 14),
		Size = UDim2.new(1, -20, 0, 24),
		Text = pack.name,
		Parent = cardFrame,
	})
	UIKit.text({
		Position = UDim2.fromOffset(10, 42),
		Size = UDim2.new(1, -20, 0, 26),
		Font = Enum.Font.GothamBlack,
		TextColor3 = C.Gold,
		Text = UIKit.formatNumber(pack.credits) .. " crédits",
		Parent = cardFrame,
	})
	local buy = UIKit.button({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 10, 1, -10),
		Size = UDim2.new(1, -20, 0, 34),
		BackgroundColor3 = C.Accent,
		Text = "ACHETER (ROBUX)",
		Parent = cardFrame,
	})
	buy.Activated:Connect(function()
		MarketplaceService:PromptProductPurchase(player, pack.productId)
	end)
end

local function refresh()
	if not isOpen then
		return
	end
	local profile = UIKit.getProfile()
	creditsLabel.Text = UIKit.formatNumber(profile and profile.Credits or 0) .. " crédits"
	for id, b in tabButtons do
		b.BackgroundColor3 = id == currentCategory and C.Accent or C.Card
	end
	UIKit.clear(itemsArea)

	if currentCategory == "Featured" then
		local featured, day = CustomizationDefinitions.getFeatured(os.time())
		local secondsLeft = (day + 1) * 86400 - os.time()
		info.Text = string.format(
			"Sélection du jour : -%d %%  ·  renouvelée dans %dh%02d",
			CustomizationDefinitions.FeaturedDiscount * 100,
			secondsLeft // 3600,
			(secondsLeft % 3600) // 60
		)
		for order, entry in featured do
			itemCard(order, entry.category, entry.itemId)
		end
	elseif currentCategory == "Credits" then
		info.Text = "Les crédits ne servent qu'aux cosmétiques : aucun avantage en jeu."
		for order, pack in Config.Shop.CreditPacks do
			if pack.productId ~= 0 then
				packCard(order, pack)
			end
		end
	else
		info.Text = "Gagne des crédits en montant de niveau et en fin de saison."
		local ids = {}
		for itemId, item in CustomizationDefinitions.Items[currentCategory] do
			if item.price > 0 then
				table.insert(ids, itemId)
			end
		end
		table.sort(ids, function(a, b)
			return CustomizationDefinitions.Items[currentCategory][a].price
				< CustomizationDefinitions.Items[currentCategory][b].price
		end)
		for order, itemId in ids do
			itemCard(order, currentCategory, itemId)
		end
	end
end

for id, b in tabButtons do
	b.Activated:Connect(function()
		currentCategory = id
		refresh()
	end)
end

Remotes.MatchNotify.OnClientEvent:Connect(function(eventName, payload)
	if eventName == "PurchaseResult" and typeof(payload) == "table" then
		message.Text = tostring(payload.message or "")
		message.TextColor3 = payload.ok and C.Green or C.Red
	end
end)
UIKit.onProfile(refresh)

local function setOpen(open)
	isOpen = open
	panel.Visible = open
	if open then
		message.Text = ""
		Remotes.ProfileRequest:FireServer()
		refresh()
	end
end
closeButton.Activated:Connect(function()
	setOpen(false)
end)
UIKit.registerPanel("Shop", setOpen)
