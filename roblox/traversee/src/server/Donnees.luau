-- Sauvegarde des joueurs (pièces, victoires, articles).
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")


local Donnees = {}
local profils = {} -- [Player] = { data = {...}, sauvegardable = bool }

local ok, magasin = pcall(function()
	return DataStoreService:GetDataStore("Traversee_v1")
end)
if not ok then
	magasin = nil
end

local function defaut()
	return { Pieces = 0, Victoires = 0, Prises = 0, Temps = 0, Fragments = 0, Trainee = "", Chapeau = "", Arme = "Nocturne", Objet = "Soin", Ailes = "", Danse = "", Possede = "Nocturne", Stock = { Soin = 3, Turbo = 1 }, Tour = 0, Tours = 0 }
end

local function publier(joueur)
	local d = profils[joueur].data
	for _, cle in { "Pieces", "Fragments", "Danse", "Victoires", "Prises", "Temps", "Trainee", "Chapeau", "Arme", "Objet", "Ailes", "Possede", "Tour", "Tours" } do
		joueur:SetAttribute(cle, d[cle])
	end
	for id, n in d.Stock do
		joueur:SetAttribute("Stock" .. id, n)
	end
	local stats = joueur:FindFirstChild("leaderstats")
	if stats then
		stats["Pièces"].Value = d.Pieces
		stats["Victoires"].Value = d.Victoires
	end
end

function Donnees.charger(joueur)
	local data, charge = defaut(), false
	if magasin then
		for essai = 1, if RunService:IsStudio() then 1 else 4 do
			local succes, resultat = pcall(function()
				return magasin:GetAsync("j_" .. joueur.UserId)
			end)
			if succes then
				charge = true
				for cle, valeur in resultat or {} do
					data[cle] = valeur
				end
				break
			end
			task.wait(essai)
		end
	end
	if joueur.Parent ~= Players then
		return false
	end
	-- Lecture ratée : on joue sans sauvegarder, pour ne jamais écraser une vraie progression par zéro
	profils[joueur] = { data = data, sauvegardable = charge }
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, nom in { "Pièces", "Victoires" } do
		local v = Instance.new("IntValue")
		v.Name = nom
		v.Parent = stats
	end
	stats.Parent = joueur
	publier(joueur)
	joueur:SetAttribute("Pret", true)
	return true, charge
end

function Donnees.sauver(joueur): boolean
	local p = profils[joueur]
	if not p or not p.sauvegardable then
		return false
	end
	for essai = 1, 3 do
		local succes = pcall(function()
			magasin:SetAsync("j_" .. joueur.UserId, p.data, { joueur.UserId })
		end)
		if succes then
			return true
		end
		task.wait(essai)
	end
	warn("[Traversee] Sauvegarde impossible pour", joueur.Name)
	return false
end

function Donnees.lire(joueur)
	return profils[joueur] and profils[joueur].data
end

function Donnees.sauvegardable(joueur): boolean
	return profils[joueur] ~= nil and profils[joueur].sauvegardable
end

function Donnees.modifier(joueur, fonction)
	local p = profils[joueur]
	if p then
		fonction(p.data)
		publier(joueur)
	end
end

function Donnees.gagner(joueur, pieces: number)
	Donnees.modifier(joueur, function(d)
		d.Pieces += pieces
	end)
end

function Donnees.liberer(joueur)
	Donnees.sauver(joueur)
	profils[joueur] = nil
end

function Donnees.sauverTous()
	local restants = 0
	for joueur in profils do
		restants += 1
		task.spawn(function()
			Donnees.sauver(joueur)
			restants -= 1
		end)
	end
	while restants > 0 do
		task.wait(0.1)
	end
end

return Donnees
