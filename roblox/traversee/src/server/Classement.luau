-- Classements mondiaux du lobby : temps de jeu, manches gagnées, coureurs attrapés.
-- Trois lectures toutes les deux minutes : très loin de la limite de Roblox (5 + 2 par joueur et par minute).
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Textes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Textes"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))
local Classement = { Cles = { "Temps", "Victoires", "Prises" } }

local magasins, envoyes, noms, tableaux = {}, {}, {}, {}
for _, cle in Classement.Cles do
	local ok, m = pcall(function()
		return DataStoreService:GetOrderedDataStore("Traversee_v1_" .. cle)
	end)
	magasins[cle] = if ok then m else nil
end

-- Envoie les scores d'un joueur, seulement ceux qui ont changé
function Classement.envoyer(joueur)
	local d = Donnees.lire(joueur)
	if not d or not Donnees.sauvegardable(joueur) then
		return
	end
	local deja = envoyes[joueur.UserId] or {}
	envoyes[joueur.UserId] = deja
	for cle, m in magasins do
		local v = math.floor(d[cle])
		if v > 0 and deja[cle] ~= v then
			local ok = pcall(function()
				m:SetAsync(tostring(joueur.UserId), v)
			end)
			if ok then
				deja[cle] = v
			end
		end
	end
end
function Classement.oublier(joueur)
	envoyes[joueur.UserId] = nil
end

local function nomDe(id)
	local present = Players:GetPlayerByUserId(id)
	if present then
		noms[id] = present.Name
	elseif not noms[id] then
		local ok, n = pcall(function()
			return Players:GetNameFromUserIdAsync(id)
		end)
		noms[id] = if ok then n else nil
	end
	return noms[id] or "?"
end
function Classement.lire()
	for cle, m in magasins do
		local ok, page = pcall(function()
			return m:GetSortedAsync(false, 10, 1):GetCurrentPage()
		end)
		local t = tableaux[cle]
		if ok and t then -- lecture ratée : on garde l'affichage précédent
			for i = 1, 10 do
				local l, e = t:FindFirstChild("Ligne" .. i), page[i]
				local id = e and tonumber(e.key)
				l.Nom.Text = if id then nomDe(id) else "—"
				l.Valeur.Text = if not e then "" elseif cle == "Temps" then Textes.duree(e.value) else tostring(e.value)
				l.Photo.Image = if id then "rbxthumb://type=AvatarHeadShot&id=" .. id .. "&w=150&h=150" else ""
			end
		end
	end
end

function Classement.demarrer(hub)
	for _, cle in Classement.Cles do
		tableaux[cle] = hub:WaitForChild("Tableau" .. cle):WaitForChild("Ecran")
	end
	task.spawn(function() -- chaque minute jouée compte, sauf en pause
		while true do
			task.wait(60)
			for _, j in Players:GetPlayers() do
				if not j:GetAttribute("Pause") then
					Donnees.modifier(j, function(d)
						d.Temps += 60
					end)
				end
			end
		end
	end)
	task.spawn(function()
		while true do
			Classement.lire()
			task.wait(120)
		end
	end)
end
return Classement
