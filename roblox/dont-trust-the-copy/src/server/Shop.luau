-- Achats en Robux : packs de pièces, pass VIP, effets exclusifs.
-- Rien n'est crédité sans que la sauvegarde ait réussi, et jamais deux fois.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Shop = {}

local passes = {} -- [player] = { [passId] = true }

function Shop.owns(player, passId)
	return passId ~= nil and passId ~= 0 and passes[player] ~= nil and passes[player][passId] == true
end

function Shop.isVip(player)
	return Shop.owns(player, Config.VipPassId)
end

local function allPasses()
	local list = {}
	if Config.VipPassId ~= 0 then
		table.insert(list, Config.VipPassId)
	end
	for _, effect in Config.Effects do
		if effect.passId and effect.passId ~= 0 then
			table.insert(list, effect.passId)
		end
	end
	return list
end

function Shop.load(player)
	local owned = {}
	passes[player] = owned
	for _, passId in allPasses() do
		local ok, has = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, passId)
		if ok and has then
			owned[passId] = true
		end
	end
end

-- Demande d'un client : ouvre la fenêtre d'achat officielle de Roblox
function Shop.prompt(player, item)
	if item == "vip" and Config.VipPassId ~= 0 then
		MarketplaceService:PromptGamePassPurchase(player, Config.VipPassId)
	elseif type(item) == "number" and Config.CoinPacks[item] and Config.CoinPacks[item].productId ~= 0 then
		MarketplaceService:PromptProductPurchase(player, Config.CoinPacks[item].productId)
	end
end

function Shop.promptPass(player, passId)
	if passId and passId ~= 0 then
		MarketplaceService:PromptGamePassPurchase(player, passId)
	end
end

-- grant(player, purchaseId, coins) renvoie vrai seulement si l'achat est sauvegardé
function Shop.start(grant, onPass)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, bought)
		if bought and passes[player] then
			passes[player][passId] = true
			onPass(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		passes[player] = nil
	end)
	MarketplaceService.ProcessReceipt = function(receipt)
		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		if player then
			for _, pack in Config.CoinPacks do
				if pack.productId ~= 0 and pack.productId == receipt.ProductId then
					if grant(player, receipt.PurchaseId, pack.coins) then
						return Enum.ProductPurchaseDecision.PurchaseGranted
					end
				end
			end
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet -- Roblox réessaiera
	end
end

return Shop
