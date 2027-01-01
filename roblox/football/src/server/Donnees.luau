-- Sauvegarde : pièces, niveaux, statistiques, articles.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Profil = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Profil"))
local Clubs = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Clubs"))
local Donnees = {}
local profils = {}
local ok, magasin = pcall(function()
	return DataStoreService:GetDataStore("Football_v1")
end)
if not ok then
	magasin = nil
end
local CLES = { "Pieces", "Buts", "Passes", "Arrets", "Victoires", "Matchs", "Possede", "Effet", "Joie", "Crampons", "Club", "Stade", "Drib1", "Drib2", "Drib3", "DefiJour", "Defi1", "Defi2", "Defi3", "Vue", "Reglages", "Profil" }
local function defaut()
	local d = { Pieces = 250, Buts = 0, Passes = 0, Arrets = 0, Victoires = 0, Matchs = 0, Possede = "", Effet = "Blanc", Joie = "Bras", Crampons = "Origine", Club = "", Stade = "", Vue = 1, Reglages = "", Profil = "", Drib1 = "Roulette", Drib2 = "Crochet", Drib3 = "Passement", DefiJour = 0, Defi1 = 0, Defi2 = 0, Defi3 = 0 }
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
	j:SetAttribute("Passes3D", table.concat(profils[j].passes, ","))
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
	local ANCIENS = { Noir = "Origine", Rouge = "Rubis", Neon = "Menthe", Dore = "Rayon" } -- anciens modèles de la première boutique
	data.Crampons = ANCIENS[data.Crampons] or data.Crampons
	local l = string.split(data.Possede, ",")
	for i, id in l do
		l[i] = ANCIENS[id] or id
	end
	data.Possede = table.concat(l, ",")
	local passes = {}
	for _, a in Config.vitrine(os.time()).Exclusif do
		if a.passe > 0 then
			local su, eu = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, j.UserId, a.passe)
			if su and eu then
				table.insert(passes, a.id)
			end
		end
	end
	if data.Crampons ~= "Origine" and not table.find(l, data.Crampons) and not table.find(passes, data.Crampons) then
		data.Crampons = "Origine"
	end
	if j.Parent ~= Players then
		return
	end
	profils[j] = { data = data, sauvegardable = charge, passes = passes }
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
-- Avance les défis du jour ; rend les pièces gagnées si l'un d'eux vient d'être rempli
function Donnees.defi(j, quoi)
	local d = profils[j] and profils[j].data
	if not d then
		return 0
	end
	local jour, gain = os.time() // 86400, 0
	if d.DefiJour ~= jour then
		d.DefiJour, d.Defi1, d.Defi2, d.Defi3 = jour, 0, 0, 0
	end
	for i, x in Config.defisDuJour(os.time()) do
		local cle = "Defi" .. i
		if x.id == quoi and d[cle] < x.n then
			d[cle] += 1
			if d[cle] == x.n then
				gain += x.gain
			end
		end
	end
	d.Pieces += gain
	publier(j)
	return gain
end
function Donnees.club(j, id)
	if profils[j] then
		profils[j].data.Club = id
		publier(j)
	end
end
-- Le joueur créé à l'arrivée : poste, corps, tenue, club préféré
function Donnees.profil(j, p)
	if not profils[j] or not Profil.valide(p) or not Clubs.parId[p.Club] then
		return false
	end
	local d = profils[j].data
	local avant = Profil.lire(d.Profil)
	if not avant or avant.Club ~= p.Club then
		d.Club = p.Club
	end
	d.Profil = Profil.ecrire(p)
	publier(j)
	Donnees.nouveau(j)
	return true
end
-- La carrière, rangée avec le reste ; `nil` si le joueur n'en a pas encore
function Donnees.carriere(j)
	return profils[j] and profils[j].data.Carriere
end
function Donnees.poserCarriere(j, c)
	if profils[j] then
		profils[j].data.Carriere = c
	end
end
function Donnees.arbitre(j)
	return profils[j] and profils[j].data.Arbitre
end
function Donnees.poserArbitre(j, a)
	if profils[j] then
		profils[j].data.Arbitre = a
	end
end
function Donnees.camera(j, n)
	if profils[j] then
		profils[j].data.Vue = n
		publier(j)
	end
end
-- Les réglages arrivent du téléphone : on ne garde que ce qu'on connaît
local OPTIONS = { langue = "string", musique = "number", stade = "number", effets = "number", qualite = "string", flou = "boolean", secousses = "boolean", vitesse = "number", boutons = "number", sprint = "string", vibrations = "boolean" }
local GESTES = { "A1", "A2", "A3", "A4", "A5", "A6", "A7", "A8", "A9", "Sprint", "Famille", "Vue", "Menu" }
function Donnees.reglages(j, texte)
	if not profils[j] or type(texte) ~= "string" or #texte > 1500 then
		return
	end
	local su, d = pcall(HttpService.JSONDecode, HttpService, texte)
	if not su or type(d) ~= "table" then
		return
	end
	local r = { manette = {}, clavier = {} }
	for cle, genre in OPTIONS do
		local v = d[cle]
		if type(v) == genre then
			if genre == "number" then
				v = if v == v then math.clamp(math.floor(v), 0, 10) else nil
			elseif genre == "string" and not string.match(v, "^%a?%a?%a?%a?%a?%a?%a?%a?%a?%a?$") then
				v = nil
			end
			r[cle] = v
		end
	end
	for genre, l in r do
		if type(l) == "table" and type(d[genre]) == "table" then
			for _, g in GESTES do
				local t = d[genre][g]
				if type(t) == "string" and #t <= 20 and string.match(t, "^%w+$") then
					l[g] = t
				end
			end
		end
	end
	profils[j].data.Reglages = HttpService:JSONEncode(r)
	publier(j)
end
function Donnees.stade(j, id)
	if profils[j] then
		profils[j].data.Stade = id
		publier(j)
	end
end
-- Pass acheté pendant la partie
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(j, passe, achete)
	local p = profils[j]
	if not achete or not p then
		return
	end
	for _, a in Config.vitrine(os.time()).Exclusif do
		if a.passe == passe and passe > 0 and not table.find(p.passes, a.id) then
			table.insert(p.passes, a.id)
			p.data.Crampons = a.id
			publier(j)
			Donnees.nouveau(j)
		end
	end
end)
function Donnees.nouveau() end -- branché par le match : rhabille le joueur
local function possede(d, id)
	return table.find(string.split(d.Possede, ","), id) ~= nil
end
function Donnees.possede(j, id)
	return profils[j] ~= nil and possede(profils[j].data, id)
end
-- Achète ou équipe un article ; améliore un talent
function Donnees.acheter(j, rayon, id)
	local d = profils[j] and profils[j].data
	if not d or type(rayon) ~= "string" or type(id) ~= "string" then
		return "Non"
	end
	if rayon ~= "Talent" and not table.find({ "Effet", "Joie", "Crampons", "Drib1", "Drib2", "Drib3" }, rayon) then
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
	if a.rang == "Exclusif" then
		if not table.find(profils[j].passes, id) then
			return "Non"
		end
	elseif a.prix > 0 and not possede(d, id) then
		if rayon == "Crampons" and not Config.enVitrine(a, os.time()) then
			return "Non"
		end
		if d.Pieces < a.prix then
			return "Non"
		end
		d.Pieces -= a.prix
		d.Possede ..= (if d.Possede == "" then "" else ",") .. id
	end
	if string.match(rayon, "^Drib[123]$") then -- déjà sur un autre bouton : on échange
		for i = 1, 3 do
			if d["Drib" .. i] == id then
				d["Drib" .. i] = d[rayon]
			end
		end
	elseif rayon == "Drib" then
		return "Non"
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
