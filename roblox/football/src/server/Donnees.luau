-- Sauvegarde : pièces, niveaux, statistiques, articles.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Donnees = {}
local profils = {}
local ok, magasin = pcall(function()
	return DataStoreService:GetDataStore("Football_v1")
end)
if not ok then
	magasin = nil
end
local CLES = { "Pieces", "Buts", "Passes", "Arrets", "Victoires", "Matchs", "Possede", "Effet", "Joie", "Crampons" }
local function defaut()
	local d = { Pieces = 250, Buts = 0, Passes = 0, Arrets = 0, Victoires = 0, Matchs = 0, Possede = "", Effet = "Blanc", Joie = "Bras", Crampons = "Noir" }
	for _, t in Config.Talents do
		d["T" .. t.id] = 0
	end
	return d
end
local function publier(j)
	local d = profils[j].data
	for _, cle in CLES do
		j:SetAttribute(cle, d[cle])
	end
	for _, t in Config.Talents do
		j:SetAttribute("T" .. t.id, d["T" .. t.id])
	end
	local s = j:FindFirstChild("leaderstats")
	if s then
		s.Buts.Value, s.Victoires.Value = d.Buts, d.Victoires
	end
end
function Donnees.charger(j)
	local data, charge = defaut(), false
	if magasin then
		for essai = 1, if RunService:IsStudio() then 1 else 4 do
			local succes, r = pcall(function()
				return magasin:GetAsync("j_" .. j.UserId)
			end)
			if succes then
				charge = true
				for cle, v in r or {} do
					data[cle] = v
				end
				break
			end
			task.wait(essai)
		end
	end
	if j.Parent ~= Players then
		return
	end
	-- Lecture ratée : on joue sans sauvegarder, pour ne jamais écraser une vraie progression
	profils[j] = { data = data, sauvegardable = charge }
	local s = Instance.new("Folder")
	s.Name = "leaderstats"
	for _, n in { "Buts", "Victoires" } do
		local v = Instance.new("IntValue")
		v.Name, v.Parent = n, s
	end
	s.Parent = j
	publier(j)
end
function Donnees.sauver(j)
	local p = profils[j]
	if not p or not p.sauvegardable then
		return
	end
	for essai = 1, 3 do
		if pcall(function()
			magasin:SetAsync("j_" .. j.UserId, p.data, { j.UserId })
		end) then
			return
		end
		task.wait(essai)
	end
	warn("[Football] Sauvegarde impossible")
end
function Donnees.ajouter(j, cle, n)
	if profils[j] then
		profils[j].data[cle] += n
		publier(j)
	end
end
local function possede(d, id)
	return table.find(string.split(d.Possede, ","), id) ~= nil
end
-- Achète ou équipe un article ; améliore un talent
function Donnees.acheter(j, rayon, id)
	local d = profils[j] and profils[j].data
	if not d or type(rayon) ~= "string" or type(id) ~= "string" then
		return "Non"
	end
	if rayon == "Talent" then
		for _, t in Config.Talents do
			if t.id == id then
				local n = d["T" .. id]
				if n >= Config.NiveauMax or d.Pieces < Config.prixTalent(n) then
					return "Non"
				end
				d.Pieces -= Config.prixTalent(n)
				d["T" .. id] = n + 1
				publier(j)
				return "Oui"
			end
		end
		return "Non"
	end
	local a = Config.article(rayon, id)
	if not a or a.id ~= id then
		return "Non"
	end
	if a.prix > 0 and not possede(d, id) then
		if d.Pieces < a.prix then
			return "Non"
		end
		d.Pieces -= a.prix
		d.Possede ..= (if d.Possede == "" then "" else ",") .. id
	end
	d[rayon] = id
	publier(j)
	return "Oui"
end
function Donnees.liberer(j)
	Donnees.sauver(j)
	profils[j] = nil
end
function Donnees.tous()
	local n = 0
	for j in profils do
		n += 1
		task.spawn(function()
			Donnees.sauver(j)
			n -= 1
		end)
	end
	while n > 0 do
		task.wait(0.1)
	end
end
return Donnees
