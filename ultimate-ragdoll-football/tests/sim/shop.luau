--[[
	Achats en Robux : chaque produit créé donne bien ce qu'il promet, une seule fois, et seulement s'il est sauvegardé.
	Usage : lune run tests/sim/shop.luau
]]
local Sim = require("./roblox")
Sim.start({ studio = true })
local Config = Sim.module("Config")
local DataManager = Sim.module("DataManager")
local Custom = Sim.module("CustomizationDefinitions")
local Decision = Sim.rbx.Enum.ProductPurchaseDecision
local failures = 0
local function check(name, ok, detail)
	print(ok and "  ✓" or "  ✗", name, detail or "")
	failures += ok and 0 or 1
end

local products, real = {}, 0
local function add(kind, product)
	-- Un produit pas encore créé reçoit un faux numéro : la livraison est testée pour tous
	if product.productId ~= 0 then
		real += 1
	else
		product.productId = 900000 + #products
	end
	table.insert(products, { kind = kind, product = product, id = product.productId })
end
for _, pack in Config.Shop.CreditPacks do
	add("credits", pack)
end
for _, pack in Config.Shop.EnergyPacks do
	add("energy", pack)
end
for _, bundle in Config.Shop.Bundles do
	add("bundle", bundle)
end
for key, product in Config.Shop.ItemProducts do
	product.key = key
	add("item", product)
end
add("pass", Config.Shop.SeasonPass)
add("licence", Config.Shop.ClubLicence)
local seen = {}
for _, entry in products do
	check("numéro unique", not seen[entry.id], not seen[entry.id] and entry.id or "double : " .. entry.id)
	seen[entry.id] = true
end
print(#products, "produits,", real, "créés sur Roblox")

Sim.run(1)
-- Prix affichés : ceux de Roblox, qui peuvent différer de Config
local player = Sim.addPlayer(-1, "Acheteur")
Sim.prices = { [3751420844] = 37, [3751428231] = 480 }
local client = Sim.startClient(player)
Sim.run(3)
local clientModule = function(name)
	return client.env.require(Sim.services.ReplicatedStorage.Modules[name])
end
Sim.run(140)
local shown, Prices = clientModule("Config").Shop, clientModule("RobuxPrices")
check("prix Roblox affiché", shown.CreditPacks[1].robux == 37 and shown.SeasonPass.robux == 480)
check("sans réponse : prix de secours", shown.EnergyPacks[2].robux == 65)
check("10 énergies = 2 x 5 : aucune réduction annoncée", Prices.saving(shown.EnergyPacks[3]) == 0)
check("coiffures vendues en lot seulement : aucune réduction annoncée", Prices.saving(shown.Bundles[2]) == 0)
local data = DataManager.getData(player)
check("profil sauvegardé", data ~= nil and not DataManager.isGuest(player))
local receipt = Sim.services.MarketplaceService.ProcessReceipt
local count = 0
local function buy(productId, purchaseId)
	count += 1
	return receipt({ PlayerId = -1, ProductId = productId, PurchaseId = purchaseId or "achat-" .. count })
end
local function owned(category, item)
	return Custom.getItem(category, item) ~= nil and Sim.module("ProgressionDefinitions").owns(data, category, item)
end

for _, entry in products do
	local product, credits, energy = entry.product, data.Credits, data.Energy
	local licences = data.ClubLicences or 0
	local decision = buy(entry.id)
	local ok = decision == Decision.PurchaseGranted
	if entry.kind == "credits" then
		ok = ok and data.Credits == credits + product.credits
	elseif entry.kind == "energy" then
		ok = ok and data.Energy == energy + product.energy
	elseif entry.kind == "bundle" then
		for _, item in product.items do
			ok = ok and owned(product.category, item)
		end
	elseif entry.kind == "item" then
		ok = ok and owned(string.match(product.key, "^(%w+)/(%w+)$"))
	elseif entry.kind == "pass" then
		ok = ok and data.Pass.Premium == true
	else
		ok = ok and data.ClubLicences == licences + 1
	end
	check("livré : " .. (product.name or product.key), ok, product.robux .. " R$")
end

local pack = Config.Shop.CreditPacks[1]
local before = data.Credits
buy(pack.productId, "meme-recu")
buy(pack.productId, "meme-recu")
check("même reçu deux fois : livré une fois", data.Credits == before + pack.credits)
check("produit inconnu : rien", buy(123) == Decision.NotProcessedYet and data.Credits == before + pack.credits)

-- Sauvegarde en panne : pas de confirmation, puis confirmation sans double livraison
local save = DataManager.saveNow
DataManager.saveNow = function()
	return false
end
before = data.Credits
check("panne : pas confirmé", buy(pack.productId, "panne") == Decision.NotProcessedYet)
check("toujours en panne : pas confirmé", buy(pack.productId, "panne") == Decision.NotProcessedYet)
DataManager.saveNow = save
check("réparé : confirmé", buy(pack.productId, "panne") == Decision.PurchaseGranted)
check("livré une seule fois", data.Credits == before + pack.credits)
for _, line in Sim.problems() do
	check("erreur", false, line)
end
print(failures == 0 and "ACHATS OK" or failures .. " ÉCHEC(S)")
if failures > 0 then
	error("achats en échec")
end
