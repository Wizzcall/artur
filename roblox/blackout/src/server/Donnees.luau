-- Sauvegarde des joueurs (pièces, améliorations, achats).
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Langue = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Langue"))
local Donnees = {}
local profils = {} -- [Player] = { data = {...}, sauvegardable = bool }

local ok, magasin = pcall(function()
	return DataStoreService:GetDataStore("Blackout_v2")
end)
if not ok then
	magasin = nil
end

local function defaut()
	return { Pieces = 0, Fins = 0, Lampe = 0, Endurance = 0, Jetons = 0, Frayeurs = 0, Jour = 0, Serie = 0, Recus = {} }
end

local function publier(joueur)
	local d = profils[joueur].data
	for _, cle in { "Pieces", "Fins", "Lampe", "Endurance", "Jetons", "Frayeurs" } do
		joueur:SetAttribute(cle, d[cle])
	end
	joueur:SetAttribute("Langue", d.Langue or Langue.depuisLocale(joueur.LocaleId))
	local stats = joueur:FindFirstChild("leaderstats")
	if stats then
		stats["Pièces"].Value = d.Pieces
		stats["Fins"].Value = d.Fins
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
	for _, nom in { "Pièces", "Fins" } do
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
	warn("[Blackout] Sauvegarde impossible pour", joueur.Name)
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

-- Récompense de jeu : doublée pour les VIP. Renvoie le montant réellement donné.
function Donnees.recompenser(joueur, montant: number): number
	if joueur:GetAttribute("VIP") then
		montant *= 2
	end
	Donnees.modifier(joueur, function(d)
		d.Pieces += montant
	end)
	return montant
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
