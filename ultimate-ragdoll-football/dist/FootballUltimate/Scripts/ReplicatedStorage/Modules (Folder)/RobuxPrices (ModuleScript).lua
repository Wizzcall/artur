--[[
	RobuxPrices (ModuleScript, côté client) — ReplicatedStorage/Modules/RobuxPrices
	Prix affichés en Robux : ceux que Roblox demandera vraiment à CE joueur (tarification gérée, prix selon le pays).
	Config.Shop garde un prix de secours, montré tant que Roblox n'a pas répondu. Affichage seulement : c'est toujours
	Roblox qui encaisse, et le serveur ne lit jamais ces prix.
]]
local MarketplaceService = game:GetService("MarketplaceService")

local Config = require(script.Parent.Config)

local RobuxPrices = {}

function RobuxPrices.products()
	local list = {}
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
			if product.productId ~= 0 then
				table.insert(list, product)
			end
		end
	end
	return list
end

-- Lit les vrais prix (attend Roblox : à lancer dans une tâche à part), puis appelle callback
function RobuxPrices.load(callback)
	for _, product in RobuxPrices.products() do
		for attempt = 1, 3 do
			local ok, info =
				pcall(MarketplaceService.GetProductInfo, MarketplaceService, product.productId, Enum.InfoType.Product)
			local price = ok and type(info) == "table" and info.PriceInRobux
			if type(price) == "number" and price > 0 then
				product.robux = price
				break
			end
			task.wait(attempt * 2)
		end
	end
	callback()
end

-- Vraie économie d'un pack, en %. Comparée seulement à ce qui est en vente : 0 = rien à annoncer
function RobuxPrices.saving(pack)
	local full = 0
	if pack.items then
		for _, itemId in pack.items do
			local product = Config.Shop.ItemProducts[pack.category .. "/" .. itemId]
			if product.productId == 0 then
				return 0
			end
			full += product.robux
		end
	else
		local key = pack.energy and "energy" or "credits"
		for _, other in pack.energy and Config.Shop.EnergyPacks or Config.Shop.CreditPacks do
			if other.productId ~= 0 then
				full = other.robux / other[key] * pack[key]
				break
			end
		end
	end
	return full > 0 and math.max(0, math.floor((1 - pack.robux / full) * 100 + 0.5)) or 0
end

return RobuxPrices
