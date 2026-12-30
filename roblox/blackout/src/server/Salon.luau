-- La salle d'attente : trois plateformes (Facile, Moyen, Difficile), 4 joueurs maximum par groupe.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Carte = require(script.Parent:WaitForChild("Carte"))

local Salon = {}
Salon.lancer = function(_joueurs, _difficulte) end -- branché par Principal

local groupes = {} -- [difficulté] = { membres = {}, fin = nil }

local function sur(joueur, p)
	local perso = joueur.Character
	local r = perso and perso:FindFirstChild("HumanoidRootPart")
	if joueur.Parent ~= Players or joueur:GetAttribute("Statut") ~= "Hall" or not r then
		return false
	end
	local d = r.CFrame.Position - p.centre
	return math.abs(d.Y) < 9 and Vector3.new(d.X, 0, d.Z).Magnitude < p.rayon
end

local function informer(joueur, nom, nombre, reste, chef, membres)
	joueur:SetAttribute("GroupeMembres", membres)
	joueur:SetAttribute("Groupe", nom)
	joueur:SetAttribute("GroupeNombre", nombre)
	joueur:SetAttribute("GroupeReste", reste)
	joueur:SetAttribute("GroupeChef", chef)
end

local function actualiser()
	local t = os.clock()
	local places = {}
	for nom, p in Carte.hall.plateformes do
		local g = groupes[nom]
		for i = #g.membres, 1, -1 do
			if not sur(g.membres[i], p) then
				table.remove(g.membres, i)
			end
		end
		for _, j in Players:GetPlayers() do
			if sur(j, p) and not table.find(g.membres, j) then
				if #g.membres < Config.JoueursMax then
					table.insert(g.membres, j)
				else
					places[j] = true
					informer(j, "Complet")
				end
			end
		end
		local n = #g.membres
		if n == 0 then
			g.fin = nil
		else
			g.fin = g.fin or t + Config.AttenteSalon
			if n == Config.JoueursMax then
				g.fin = math.min(g.fin, t + 5)
			end
		end
		local reste = if g.fin then math.max(0, math.ceil(g.fin - t)) else nil
		workspace:SetAttribute("Attente" .. nom, n) -- affiché sur les cartes de tous
		local ids = {}
		for i, j in g.membres do
			ids[i] = tostring(j.UserId)
		end
		for i, j in g.membres do
			places[j] = true
			informer(j, nom, n, reste, i == 1, table.concat(ids, ","))
		end
		p.compteur.Text = n .. " / " .. Config.JoueursMax .. " joueurs" .. (if reste then "   ·   départ dans " .. reste .. " s" else "")
		if g.fin and t >= g.fin then
			local liste = g.membres
			g.membres, g.fin = {}, nil
			for _, j in liste do
				informer(j)
			end
			task.spawn(Salon.lancer, liste, nom)
		end
	end
	for _, j in Players:GetPlayers() do
		if not places[j] and j:GetAttribute("Groupe") then
			informer(j)
		end
	end
end

-- Le premier arrivé sur la plateforme peut lancer sans attendre
function Salon.demander(joueur)
	for _, g in groupes do
		if g.membres[1] == joueur and g.fin then
			g.fin = math.min(g.fin, os.clock() + 2)
		end
	end
end

function Salon.demarrer()
	for nom in Carte.hall.plateformes do
		groupes[nom] = { membres = {} }
	end
	task.spawn(function()
		while true do
			actualiser()
			task.wait(0.25)
		end
	end)
end

return Salon
