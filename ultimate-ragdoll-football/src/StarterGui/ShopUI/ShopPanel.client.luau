--[[
	ShopPanel (LocalScript) — StarterGui/ShopUI (ScreenGui, ResetOnSpawn = false)/ShopPanel
	Menu BOUTIQUE (cosmétiques uniquement) :
	  - À LA UNE : collection de la semaine et 4 objets tirés chaque jour (identiques pour tous), -25 %
	  - toutes les catégories, prix, objets possédés
	  - ACHETER → le serveur vérifie le solde et le prix (le client n'envoie jamais de prix)
	  - packs de pièces en Robux, affichés seulement s'ils sont configurés (Config.Shop)
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Config = require(Modules:WaitForChild("Config"))
local Remotes = require(Modules:WaitForChild("Remotes"))
local UIKit = require(Modules:WaitForChild("UIKit"))
local CustomizationDefinitions = require(Modules:WaitForChild("CustomizationDefinitions"))
local FlagBuilder = require(Modules:WaitForChild("FlagBuilder"))
local NationData = require(Modules:WaitForChild("NationData"))
local RobuxPrices = require(Modules:WaitForChild("RobuxPrices"))

local player = Players.LocalPlayer
local screenGui = script.Parent
local C = UIKit.Colors

local currentCategory = "Featured"
local isOpen = false

local root = UIKit.makeRoot(screenGui)
local panel, content, closeButton = UIKit.makePanel(root, "BOUTIQUE", UDim2.fromOffset(1120, 640))

local creditsLabel = UIKit.button({ -- ouvre les packs de pièces
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -60, 0, 12),
	Size = UDim2.fromOffset(300, 38),
	Font = Enum.Font.GothamBlack,
	TextColor3 = C.Gold,
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Right,
	Parent = panel,
})

local tabs = { { id = "Featured", name = "À LA UNE" } }
-- Achats en Robux : en haut de la liste, en doré, et seulement si au moins un produit est créé
local ROBUX_TABS = {
	{ id = "Credits", name = "ACHETER DES PIÈCES", packs = Config.Shop.CreditPacks },
	{ id = "Energy", name = "ACHETER DE L'ÉNERGIE", packs = Config.Shop.EnergyPacks },
	{ id = "Special", name = "PASS ET CLUB", packs = { Config.Shop.SeasonPass, Config.Shop.ClubLicence } },
	{ id = "Bundles", name = "LOTS", packs = Config.Shop.Bundles },
}
local robuxTabs = {}
for _, tab in ROBUX_TABS do
	for _, pack in tab.packs do
		if pack.productId ~= 0 then
			table.insert(tabs, tab)
			robuxTabs[tab.id] = true
			break
		end
	end
end
for _, category in CustomizationDefinitions.Categories do
	if #CustomizationDefinitions.sortedIds(category.id, true) > 0 then
		table.insert(tabs, { id = category.id, name = NationData.upper(category.name) })
	end
end
local tabList = UIKit.scroll({ Size = UDim2.new(0, 230, 1, -30), Parent = content })
UIKit.create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = tabList })
local tabButtons = {}
for order, tab in tabs do
	tabButtons[tab.id] = UIKit.button({
		LayoutOrder = order,
		Size = UDim2.new(1, -8, 0, 38),
		Text = tab.name,
		TextSize = 14,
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

-- Objet vendu aussi en Robux (Config.Shop.ItemProducts)
local function robuxProduct(category, itemId)
	local product = Config.Shop.ItemProducts[category .. "/" .. itemId]
	return product and product.productId ~= 0 and product or nil
end

local refresh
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
		local strip = UIKit.create("Frame", {
			Position = UDim2.fromOffset(10, 10),
			Size = UDim2.new(1, -20, 0, 10),
			BackgroundColor3 = item.stops and C.White or item.color,
			Parent = cardFrame,
		}, { UIKit.corner(4) })
		if item.stops then
			local keypoints = {}
			for index, c in item.stops do
				local t = (index - 1) / (#item.stops - 1)
				table.insert(keypoints, ColorSequenceKeypoint.new(t, NationData.toColor3(c)))
			end
			UIKit.create("UIGradient", { Color = ColorSequence.new(keypoints), Parent = strip })
		end
	end
	if item.flag then
		FlagBuilder.create(item.flag, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 48),
			Size = UDim2.fromOffset(30, 20),
			Parent = cardFrame,
		})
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
		Text = item.effect or item.rarity or CustomizationDefinitions.CategoryById[category].name,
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
	local product = not owned and robuxProduct(category, itemId) or nil
	if product then
		local robuxButton = UIKit.button({
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -10, 1, -10),
			Size = UDim2.new(0.4, -14, 0, 34),
			BackgroundColor3 = C.Accent,
			Text = product.robux .. " R$",
			Parent = cardFrame,
		})
		robuxButton.Activated:Connect(function()
			MarketplaceService:PromptProductPurchase(player, product.productId)
		end)
	end
	local buy = UIKit.button({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 10, 1, -10),
		Size = product and UDim2.new(0.6, -14, 0, 34) or UDim2.new(1, -20, 0, 34),
		BackgroundColor3 = owned and C.CardLight or (canAfford and C.Green or C.CardLight),
		TextColor3 = owned and C.Muted or canAfford and C.Dark or C.Gold,
		Text = buyText,
		Parent = cardFrame,
	})
	buy.Activated:Connect(function()
		if owned then
			return
		end
		if not canAfford and robuxTabs.Credits then
			currentCategory = "Credits"
			refresh()
			message.Text = string.format("Il te faut %d pièces pour cet objet.", price)
			message.TextColor3 = C.Gold
			return
		end
		message.Text = "Achat en cours..."
		message.TextColor3 = C.Muted
		Remotes.BuyItem:FireServer(category, itemId)
	end)
end

local function packCard(order, pack)
	local profile = UIKit.getProfile()
	local special = pack == Config.Shop.SeasonPass and "8 semaines"
		or pack == Config.Shop.ClubLicence and "Fonde ton club"
		or nil
	local complete = pack.items ~= nil -- lot déjà possédé en entier : rien à vendre
		or pack == Config.Shop.SeasonPass and profile ~= nil and profile.Pass and profile.Pass.Premium
		or false
	for _, itemId in pack.items or {} do
		complete = complete and owns(UIKit.getProfile(), pack.category, itemId)
	end
	local percent = special and 0 or RobuxPrices.saving(pack)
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
		Text = special or pack.items and #pack.items .. " objets" or pack.energy and string.format(
			"+%d énergie(s)",
			pack.energy
		) or UIKit.formatNumber(pack.credits) .. " pièces",
		Parent = cardFrame,
	})
	local buy = UIKit.button({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 10, 1, -10),
		Size = UDim2.new(1, -20, 0, 34),
		BackgroundColor3 = complete and C.CardLight or C.Accent,
		Text = complete and "POSSÉDÉ"
			or percent > 0 and string.format("%d R$   (-%d %%)", pack.robux, percent)
			or pack.robux .. " R$",
		Parent = cardFrame,
	})
	buy.Activated:Connect(function()
		if not complete then
			MarketplaceService:PromptProductPurchase(player, pack.productId)
		end
	end)
end

function refresh()
	if not isOpen then
		return
	end
	local profile = UIKit.getProfile()
	creditsLabel.Text = UIKit.formatNumber(profile and profile.Credits or 0)
		.. (robuxTabs.Credits and " pièces  +" or " pièces")
	for id, b in tabButtons do
		b.BackgroundColor3 = id == currentCategory and C.Accent or robuxTabs[id] and C.Gold or C.Card
		b.TextColor3 = robuxTabs[id] and id ~= currentCategory and C.Dark or C.White
	end
	UIKit.clear(itemsArea)

	if currentCategory == "Featured" then
		local featured, day = CustomizationDefinitions.getFeatured(os.time())
		local secondsLeft = (day + 1) * 86400 - os.time()
		info.Text = string.format(
			"Collection de la semaine et sélection du jour : -%d %%  ·  renouvelée dans %dh%02d",
			CustomizationDefinitions.FeaturedDiscount * 100,
			secondsLeft // 3600,
			(secondsLeft % 3600) // 60
		)
		itemCard(0, "Outfits", (CustomizationDefinitions.getWeeklyOutfit(os.time())))
		for order, entry in featured do
			itemCard(order, entry.category, entry.itemId)
		end
	elseif currentCategory == "Energy" then
		info.Text = string.format(
			"En réserve : %d  ·  une énergie remplit l'endurance  ·  %d par match, interdit en classé",
			profile and profile.Energy or 0,
			Config.Energy.MaxPerMatch
		)
		for order, pack in Config.Shop.EnergyPacks do
			if pack.productId ~= 0 then
				packCard(order, pack)
			end
		end
	elseif currentCategory == "Bundles" then
		info.Text = "Un objet que tu as déjà est rendu en pièces."
		for order, pack in Config.Shop.Bundles do
			if pack.productId ~= 0 then
				packCard(order, pack)
			end
		end
	elseif currentCategory == "Special" then
		info.Text = "Le pass vaut pour la saison en cours. La licence permet de créer un club de pros."
		for order, pack in { Config.Shop.SeasonPass, Config.Shop.ClubLicence } do
			if pack.productId ~= 0 then
				packCard(order, pack)
			end
		end
	elseif currentCategory == "Credits" then
		info.Text = "Les pièces servent aux tenues, looks et gestes : aucun avantage en jeu."
		for order, pack in Config.Shop.CreditPacks do
			if pack.productId ~= 0 then
				packCard(order, pack)
			end
		end
	else
		info.Text = "Gagne des pièces en montant de niveau et en fin de saison."
		for order, itemId in CustomizationDefinitions.sortedIds(currentCategory, true) do
			itemCard(order, currentCategory, itemId)
		end
	end
end

creditsLabel.Activated:Connect(function()
	if robuxTabs.Credits then
		currentCategory = "Credits"
		refresh()
	end
end)
task.spawn(RobuxPrices.load, refresh) -- vrais prix Roblox dès qu'ils arrivent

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
		if UIKit.shopTab and robuxTabs[UIKit.shopTab] then
			currentCategory = UIKit.shopTab
		end
		UIKit.shopTab = nil
		Remotes.ProfileRequest:FireServer()
		refresh()
	end
end
closeButton.Activated:Connect(function()
	setOpen(false)
end)
UIKit.registerPanel("Shop", setOpen)
