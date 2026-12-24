--[[
	ShopManager (ModuleScript) — ServerScriptService/ShopManager
	Boutique de cosmétiques, contrôlée par le serveur :

	  BuyItem (pièces) : objet existant et payant, pas déjà possédé, prix recalculé par le serveur
	                      (y compris la remise "À la une" du jour), solde suffisant → débit + ajout.
	  Packs de pièces, énergie, lots et objets (Robux, Developer Products) : MarketplaceService.ProcessReceipt
	                      - chaque PurchaseId n'est crédité qu'une seule fois (PurchaseLog dans le profil)
	                      - PurchaseGranted seulement après confirmation de la sauvegarde DataStore
	                      - désactivé tant qu'aucun productId n'est renseigné dans Config.Shop

	Le client n'envoie jamais un prix : il demande un objet, le serveur décide.
	Tenues, looks et gestes ne donnent aucun avantage. Seule exception voulue : l'énergie (EnergyManager),
	limitée par match et interdite en classé.
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Modules.Config)
local CustomizationDefinitions = require(ReplicatedStorage.Modules.CustomizationDefinitions)
local ProgressionDefinitions = require(ReplicatedStorage.Modules.ProgressionDefinitions)

local SeasonDefinitions = require(ReplicatedStorage.Modules.SeasonDefinitions)

local ShopManager = {}

local PURCHASE_LOG_SIZE = 100

local deps -- { Remotes, Security, DataManager }

local function reply(player, ok, message, extra)
	local payload = { ok = ok, message = message }
	for key, value in extra or {} do
		payload[key] = value
	end
	deps.Remotes.MatchNotify:FireClient(player, "PurchaseResult", payload)
end

-- Ajoute un objet au profil ; un look débloque aussi toutes ses pièces. false si déjà possédé.
local function give(d, category, itemId)
	if not ProgressionDefinitions.addItem(d, category, itemId) then
		return false
	end
	if category == "Looks" then
		for _, entry in CustomizationDefinitions.getLookItems(itemId) do
			ProgressionDefinitions.addItem(d, entry[1], entry[2])
		end
	end
	return true
end

local function onBuyItem(player, category, itemId)
	if not deps.Security.allow(player, "BuyItem", 1, 3) then
		return
	end
	if typeof(category) ~= "string" or typeof(itemId) ~= "string" then
		deps.Security.flag(player, "BuyItem: données invalides")
		return
	end
	local item = CustomizationDefinitions.getItem(category, itemId)
	if not item or item.price <= 0 then
		return reply(player, false, "Objet introuvable")
	end
	local data = deps.DataManager.getData(player)
	if not data then
		return reply(player, false, "Profil en cours de chargement")
	end
	if deps.DataManager.isGuest(player) then
		return reply(player, false, "Sauvegarde indisponible : achats désactivés pour ne rien perdre")
	end
	if ProgressionDefinitions.owns(data, category, itemId) then
		return reply(player, false, "Tu possèdes déjà cet objet")
	end
	local price = CustomizationDefinitions.getPrice(category, itemId, os.time())
	if (data.Credits or 0) < price then
		return reply(player, false, string.format("Il manque %d pièces", price - (data.Credits or 0)))
	end

	local bought = false
	deps.DataManager.update(player, function(d)
		-- Revérification dans la même opération (aucun double achat possible)
		if (d.Credits or 0) >= price and not ProgressionDefinitions.owns(d, category, itemId) then
			d.Credits -= price
			give(d, category, itemId)
			bought = true
		end
	end)
	if bought then
		reply(player, true, string.format("Acheté : %s (-%d pièces)", item.name, price), {
			category = category,
			itemId = itemId,
		})
	else
		reply(player, false, "Achat impossible, réessaie")
	end
end

---------------------------------------------------------------- Robux

-- Pack (pièces, énergie ou lot d'objets) correspondant à un produit Roblox
local function findIn(packs, productId)
	for _, pack in packs do
		if pack.productId ~= 0 and pack.productId == productId then
			return pack
		end
	end
	return nil
end

local function findItem(productId)
	for key, product in Config.Shop.ItemProducts do
		if product.productId ~= 0 and product.productId == productId then
			local category, itemId = string.match(key, "^(%w+)/(%w+)$")
			local item = CustomizationDefinitions.getItem(category, itemId)
			return item and { category = category, itemId = itemId, item = item }
		end
	end
	return nil
end

-- Pass de saison et licence de club
local SPECIALS = {
	{
		product = Config.Shop.SeasonPass,
		grant = function(d, player)
			SeasonDefinitions.refresh(d, os.time(), player.UserId)
			if d.Pass.Premium then
				d.Credits = (d.Credits or 0) + 3000 -- acheté deux fois la même saison : rien n'est perdu
			end
			d.Pass.Premium = true
		end,
	},
	{
		product = Config.Shop.ClubLicence,
		grant = function(d)
			d.ClubLicences = (d.ClubLicences or 0) + 1
		end,
	},
}
local function findSpecial(productId)
	for _, special in SPECIALS do
		if special.product.productId ~= 0 and special.product.productId == productId then
			return special
		end
	end
	return nil
end

local function processReceipt(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local pack = findIn(Config.Shop.CreditPacks, receipt.ProductId)
	local energy = findIn(Config.Shop.EnergyPacks, receipt.ProductId)
	local bundle = findIn(Config.Shop.Bundles, receipt.ProductId)
	local bought = findItem(receipt.ProductId)
	local special = findSpecial(receipt.ProductId)
	if not player or not (pack or energy or bundle or bought or special) then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- Roblox réessaiera plus tard
	end
	local data = deps.DataManager.getData(player)
	if not data or deps.DataManager.isGuest(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if table.find(data.PurchaseLog, receipt.PurchaseId) then
		-- Déjà crédité : l'achat n'est confirmé que si le profil est vraiment sauvegardé
		return deps.DataManager.saveNow(player) and Enum.ProductPurchaseDecision.PurchaseGranted
			or Enum.ProductPurchaseDecision.NotProcessedYet
	end

	deps.DataManager.update(player, function(d)
		if pack then
			d.Credits = (d.Credits or 0) + pack.credits
		elseif energy then
			d.Energy = (d.Energy or 0) + energy.energy
		elseif special then
			special.grant(d, player)
		elseif bundle then
			for _, itemId in bundle.items do
				if not give(d, bundle.category, itemId) then
					d.Credits = (d.Credits or 0) + CustomizationDefinitions.getItem(bundle.category, itemId).price
				end
			end
		elseif not give(d, bought.category, bought.itemId) then
			-- Objet déjà possédé : l'achat est converti en pièces, jamais perdu
			d.Credits = (d.Credits or 0) + bought.item.price
		end
		table.insert(d.PurchaseLog, receipt.PurchaseId)
		while #d.PurchaseLog > PURCHASE_LOG_SIZE do
			table.remove(d.PurchaseLog, 1)
		end
	end)
	if deps.DataManager.saveNow(player) then
		local text = pack and string.format("+%d pièces", pack.credits)
			or energy and string.format("+%d énergie(s)", energy.energy)
			or "Débloqué : " .. (special and special.product.name or bundle and bundle.name or bought.item.name)
		reply(player, true, text .. " — merci pour ton soutien !")
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	-- Non sauvegardé : Roblox renverra le reçu ; il sera reconnu par le PurchaseLog
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function ShopManager.init(dependencies)
	deps = dependencies
	deps.Remotes.BuyItem.OnServerEvent:Connect(onBuyItem)

	local hasProducts = false
	for _, products in
		{
			Config.Shop.CreditPacks,
			Config.Shop.EnergyPacks,
			Config.Shop.Bundles,
			Config.Shop.ItemProducts,
			{ Config.Shop.SeasonPass, Config.Shop.ClubLicence },
		}
	do
		for _, product in products do
			hasProducts = hasProducts or product.productId ~= 0
		end
	end
	if hasProducts then
		MarketplaceService.ProcessReceipt = processReceipt
	end
end

return ShopManager
