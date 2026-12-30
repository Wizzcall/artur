-- La roue du lobby et les armes exclusives (passes à 99 Robux).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))
local Commerce = {}
local Annonce
local dernier = {} -- [joueur] = instant du dernier tour de roue

local function possede(d, id)
	return string.find("," .. d.Possede .. ",", "," .. id .. ",", 1, true) ~= nil
end
local function donner(joueur, id, porter)
	Donnees.modifier(joueur, function(d)
		if not possede(d, id) then
			d.Possede = if d.Possede == "" then id else d.Possede .. "," .. id
			if porter then
				d.Arme = id
			end
		end
	end)
end

------------------------------------------------ la roue : tirage sur le serveur, chances affichées à l'écran
local function tirer(nombre)
	for i, lot in Config.Roue do
		nombre -= lot.chance
		if nombre <= 0 then
			return i
		end
	end
	return 2
end
Commerce.tirer = tirer
function Commerce.tourner(joueur)
	local d = Donnees.lire(joueur)
	if not d or os.clock() - (dernier[joueur] or -10) < 5 then
		return
	end
	local offert = os.time() - d.Tour >= Config.AttenteTour
	if not offert and d.Tours < 1 and d.Pieces < Config.PrixTour then
		return
	end
	dernier[joueur] = os.clock()
	local i = tirer(math.random(1, 100000))
	local lot = Config.Roue[i]
	local doublon = lot.id ~= nil and possede(d, lot.id)
	Donnees.modifier(joueur, function(p)
		if offert then
			p.Tour = os.time()
		elseif p.Tours > 0 then
			p.Tours -= 1
		else
			p.Pieces -= Config.PrixTour
		end
		p.Pieces += lot.pieces or 0
		if lot.tour then
			p.Tours += 1
		elseif doublon then
			p.Pieces += Config.Doublon[lot.id]
		end
	end)
	if lot.id and not doublon then
		donner(joueur, lot.id, false)
	end
	Annonce:FireClient(joueur, "Roue", { i, doublon })
	if lot.id == "Infini" then
		task.spawn(Donnees.sauver, joueur)
		task.delay(5, function()
			Annonce:FireAllClients("InfiniGagne", joueur.Name)
		end)
	end
end

------------------------------------------------ armes exclusives
local function parPasse(numero)
	for _, r in Config.Rayons do
		for _, a in r.articles do
			if a.robux and a.pass > 0 and a.pass == numero then
				return a
			end
		end
	end
	return nil
end
function Commerce.acheter(joueur, article)
	if article.pass == 0 then
		Annonce:FireClient(joueur, "Bientot")
	elseif os.time() >= Config.FinExclusifs then
		Annonce:FireClient(joueur, "VenteFinie")
	else
		MarketplaceService:PromptGamePassPurchase(joueur, article.pass)
	end
end
-- Un passe acheté l'est pour toujours : on le vérifie à chaque arrivée
function Commerce.verifier(joueur)
	for _, r in Config.Rayons do
		for _, a in r.articles do
			if a.robux and a.pass > 0 then
				local ok, a_lui = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(joueur.UserId, a.pass)
				end)
				if ok and a_lui then
					donner(joueur, a.id, false)
				end
			end
		end
	end
end
function Commerce.demarrer(annonce, equiper)
	Annonce = annonce
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(joueur, numero, achete)
		local a = achete and parPasse(numero)
		if a then
			donner(joueur, a.id, true)
			equiper(joueur)
			Annonce:FireClient(joueur, "Merci", a.id)
			task.spawn(Donnees.sauver, joueur)
		end
	end)
	Players.PlayerRemoving:Connect(function(joueur)
		dernier[joueur] = nil
	end)
end
return Commerce
