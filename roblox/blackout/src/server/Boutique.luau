-- Améliorations en pièces, game passes et produits en Robux.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))

local Boutique = {}
Boutique.notifier = function(_joueur, _texte) end
Boutique.reanimationRecue = function(_joueur) end
Boutique.frayeurRecue = function(_joueur) end

local function donnerProduit(joueur, cle, idRecu: string?)
	local produit = Config.Produits[cle]
	Donnees.modifier(joueur, function(d)
		if produit.Pieces then
			d.Pieces += produit.Pieces
		elseif cle == "Frayeur" then
			d.Frayeurs += 1
		else
			d.Jetons += 1
		end
		if idRecu then
			table.insert(d.Recus, idRecu)
			if #d.Recus > 50 then
				table.remove(d.Recus, 1)
			end
		end
	end)
	if cle ~= "Frayeur" then
		Boutique.notifier(joueur, "Merci ! " .. produit.Nom .. " reçu.")
	end
	if cle == "Frayeur" then
		Boutique.frayeurRecue(joueur)
	elseif not produit.Pieces then
		Boutique.reanimationRecue(joueur)
	end
end

function Boutique.ameliorer(joueur, cle)
	local a = Config.Ameliorations[cle]
	local d = Donnees.lire(joueur)
	if not a or not d then
		return
	end
	local prix = a.Prix[d[cle] + 1]
	if not prix then
		Boutique.notifier(joueur, "Niveau maximum atteint")
	elseif d.Pieces < prix then
		Boutique.notifier(joueur, "Il te manque " .. (prix - d.Pieces) .. " pièces")
	else
		Donnees.modifier(joueur, function(data)
			data.Pieces -= prix
			data[cle] += 1
		end)
		Boutique.notifier(joueur, a.Nom .. " niveau " .. d[cle] .. " !")
	end
end

function Boutique.acheterPasse(joueur, cle)
	local passe = Config.Passes[cle]
	if not passe or joueur:GetAttribute(cle) then
		return
	end
	if passe.Id > 0 then
		MarketplaceService:PromptGamePassPurchase(joueur, passe.Id)
	elseif RunService:IsStudio() then
		joueur:SetAttribute(cle, true)
		Boutique.notifier(joueur, "[TEST] " .. passe.Nom .. " activé")
	else
		Boutique.notifier(joueur, "Bientôt disponible")
	end
end

function Boutique.acheterProduit(joueur, cle)
	local produit = Config.Produits[cle]
	if not produit then
		return
	end
	if produit.Id > 0 then
		if not RunService:IsStudio() and not Donnees.sauvegardable(joueur) then
			Boutique.notifier(joueur, "Sauvegarde indisponible : reconnecte-toi avant d'acheter")
			return
		end
		MarketplaceService:PromptProductPurchase(joueur, produit.Id)
	elseif RunService:IsStudio() then
		donnerProduit(joueur, cle)
	else
		Boutique.notifier(joueur, "Bientôt disponible")
	end
end

function Boutique.verifierPasses(joueur)
	for cle, passe in Config.Passes do
		if passe.Id > 0 then
			local succes, possede = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(joueur.UserId, passe.Id)
			end)
			if succes and possede then
				joueur:SetAttribute(cle, true)
			end
		end
	end
end

-- Retrouve les produits par leur nom : aucun identifiant à recopier après leur création
local function chercherProduits()
	local ok, pages = pcall(function()
		return MarketplaceService:GetDeveloperProductsAsync()
	end)
	while ok and pages do
		for _, trouve in pages:GetCurrentPage() do
			for cle, produit in Config.Produits do
				if produit.Id == 0 and trouve.Name == produit.Nom then
					-- Le champ qui sert à l'achat est vérifié avant usage
					for _, id in { trouve.ProductId or 0, trouve.DeveloperProductId or 0 } do
						local bon, fiche = pcall(function()
							return MarketplaceService:GetProductInfo(id, Enum.InfoType.Product)
						end)
						if id > 0 and bon and fiche.Name == produit.Nom then
							produit.Id = id
							workspace:SetAttribute("Produit" .. cle, id)
							break
						end
					end
				end
			end
		end
		if pages.IsFinished then
			break
		end
		ok = pcall(function()
			pages:AdvanceToNextPageAsync()
		end)
	end
end

function Boutique.demarrer()
	for cle, produit in Config.Produits do
		workspace:SetAttribute("Produit" .. cle, produit.Id)
	end
	task.spawn(chercherProduits)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(joueur, id, achete)
		for cle, passe in Config.Passes do
			if achete and passe.Id == id then
				joueur:SetAttribute(cle, true)
				Boutique.notifier(joueur, passe.Nom .. " activé, merci !")
			end
		end
	end)

	-- Un achat n'est validé qu'une fois écrit dans la sauvegarde ; sinon Roblox le représentera plus tard.
	MarketplaceService.ProcessReceipt = function(recu)
		local joueur = Players:GetPlayerByUserId(recu.PlayerId)
		local d = joueur and Donnees.lire(joueur)
		-- Studio ne sauvegarde pas forcément : on y accepte l'achat test sans sauvegarde
		if not d or not (Donnees.sauvegardable(joueur) or RunService:IsStudio()) then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		if not table.find(d.Recus, recu.PurchaseId) then
			local trouve
			for cle, produit in Config.Produits do
				if produit.Id == recu.ProductId then
					trouve = cle
				end
			end
			if not trouve then
				warn("[Blackout] Produit inconnu :", recu.ProductId)
				return Enum.ProductPurchaseDecision.NotProcessedYet
			end
			donnerProduit(joueur, trouve, recu.PurchaseId)
		end
		if Donnees.sauver(joueur) or RunService:IsStudio() then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
end

return Boutique
