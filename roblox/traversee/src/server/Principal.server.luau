-- Déroulement : attente, trois traversées, résultats. Le serveur décide seul de qui est attrapé.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Carte = require(script.Parent:WaitForChild("Carte"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))
local Costume = require(script.Parent:WaitForChild("Costume"))
local Robots = require(script.Parent:WaitForChild("Robots"))

local function evenement(nom)
	local e = Instance.new("RemoteEvent")
	e.Name = nom
	e.Parent = ReplicatedStorage
	return e
end
local Annonce, Action = evenement("Annonce"), evenement("Action")
local P, C, L = Config.DemiLongueur, Config.ProfondeurCamp, Config.DemiLargeur
local plat = Vector3.new(1, 0, 1)

local participants = {} -- { joueur?, modele, role, arrive, etourdi, cerveau? }
local sens, course, manche = 1, false, false

local function racine(p)
	return p.modele and p.modele.Parent and p.modele:FindFirstChild("HumanoidRootPart")
end
local function placer(p, x, z, vers)
	local r = racine(p)
	if r then
		p.modele:PivotTo(CFrame.new(x, 3.6, z) * CFrame.Angles(0, if vers > 0 then math.pi else 0, 0))
		p.dernier = nil
	end
end
local function dire(p, cle, valeur)
	if p.joueur then
		Annonce:FireClient(p.joueur, cle, valeur)
	end
end
local function publier(p)
	if p.joueur then
		p.joueur:SetAttribute("Role", p.role)
		p.joueur:SetAttribute("Arrive", p.arrive or false)
	end
end
local function compter()
	local coureurs, actifs, lapins, dernier = 0, 0, 0, nil
	for _, p in participants do
		if p.role == "Lapin" then
			lapins += 1
		else
			coureurs += 1
			dernier = p
			if not p.arrive then
				actifs += 1
			end
		end
	end
	workspace:SetAttribute("Coureurs", coureurs)
	workspace:SetAttribute("Lapins", lapins)
	return coureurs, actifs, lapins, dernier
end
local function phase(nom, duree)
	workspace:SetAttribute("Fin", workspace:GetServerTimeNow() + (duree or 0))
	workspace:SetAttribute("Phase", nom)
end

local function devenirLapin(p, chasseur)
	p.role, p.arrive = "Lapin", false
	p.etourdi = os.clock() + Config.Etourdi
	if p.joueur then
		p.joueur:SetAttribute("Etourdi", workspace:GetServerTimeNow() + Config.Etourdi)
	end
	if p.modele then
		Costume.lapin(p.modele)
	end
	publier(p)
	if course then
		dire(p, "Attrape")
	end
	if chasseur and chasseur.joueur then
		Donnees.gagner(chasseur.joueur, Config.Gains.Capture)
		dire(chasseur, "Touche", p.modele.Name)
	end
	local coureurs, _, _, dernier = compter()
	if coureurs == 1 and course then
		dire(dernier, "Dernier")
	end
end

------------------------------------------------ arbitre : dix fois par seconde pendant la course
local function arbitrer(t)
	local lapins = {}
	for _, p in participants do
		local r = racine(p)
		if r then
			if p.role == "Lapin" then
				if math.abs(r.Position.Z) > P - 2 then -- les camps leur sont interdits
					placer(p, r.Position.X, (P - 5) * math.sign(r.Position.Z), -math.sign(r.Position.Z))
				elseif t > (p.etourdi or 0) then
					table.insert(lapins, p)
				end
			elseif not p.arrive and p.joueur then
				-- Un saut impossible (triche) ramène au dernier point sûr
				if p.dernier and t - p.instant >= 0.5 then
					if ((r.Position - p.dernier) * plat).Magnitude > 60 * (t - p.instant) + 14 then
						local d = p.dernier
						placer(p, d.X, d.Z, sens)
						r = racine(p)
					end
					p.dernier, p.instant = r.Position, t
				elseif not p.dernier then
					p.dernier, p.instant = r.Position, t
				end
			end
		end
	end
	for _, p in participants do
		local r = racine(p)
		if r and p.role == "Coureur" and not p.arrive then
			if r.Position.Z * sens > P + 1 then
				p.arrive = true
				publier(p)
				dire(p, "Sauve")
				if p.joueur then
					Donnees.gagner(p.joueur, Config.Gains.Traversee)
				end
			elseif r.Position.Z * sens > -P then
				for _, l in lapins do
					local s = racine(l)
					if s and ((s.Position - r.Position) * plat).Magnitude < Config.Portee and math.abs(s.Position.Y - r.Position.Y) < 7 then
						devenirLapin(p, l)
						break
					end
				end
			end
		end
	end
end

local cumul = 0
RunService.Heartbeat:Connect(function(dt)
	cumul += dt
	if cumul < 0.1 then
		return
	end
	local pas = cumul
	cumul = 0
	if not manche then
		return
	end
	local t = os.clock()
	if course then
		arbitrer(t)
		compter()
	end
	for _, p in participants do
		if p.cerveau then
			if course then
				Robots.penser(p, participants, sens, t, pas)
			else
				Robots.arreter(p)
			end
		end
	end
end)

------------------------------------------------ manche
local dernierLapin = {} -- [joueur] = numéro de la dernière manche passée à commencer en lapin
local numero = 0
local function composer()
	participants = {}
	for _, j in Players:GetPlayers() do
		if j.Character and j.Character:FindFirstChild("HumanoidRootPart") and j:GetAttribute("Pret") then
			Costume.enlever(j.Character)
			table.insert(participants, { joueur = j, modele = j.Character, role = "Coureur" })
		end
	end
	if #participants == 0 then
		return false
	end
	for i = #participants + 1, Config.Participants do
		local m, cerveau = Robots.creer(i)
		if m then
			table.insert(participants, { modele = m, cerveau = cerveau, role = "Coureur" })
		end
	end
	-- Premiers lapins : jamais un joueur à sa première manche, ni deux fois de suite tant qu'il y a quelqu'un d'autre
	numero += 1
	local urne = {}
	for _, p in participants do
		if not p.joueur or dernierLapin[p.joueur] and numero - dernierLapin[p.joueur] > 2 then
			table.insert(urne, p)
		end
	end
	if #urne == 0 then
		urne = table.clone(participants)
	end
	for _, p in participants do
		if p.joueur and not dernierLapin[p.joueur] then
			dernierLapin[p.joueur] = numero
		end
	end
	for _ = 1, math.max(1, math.floor(#participants / Config.CoureursParLapin)) do
		local p = table.remove(urne, math.random(#urne))
		if p then
			p.role = "Lapin"
			Costume.lapin(p.modele)
			if p.joueur then
				dernierLapin[p.joueur] = numero
			end
		end
	end
	return true
end
local function aligner()
	local i, n = 0, 0
	for _, p in participants do
		if p.role == "Coureur" then
			p.arrive = false
			placer(p, -48 + (i * 11) % 98, -(P + 8 + math.floor(i / 9) * 5) * sens, sens)
			i += 1
		else
			placer(p, ((n % 2) * 2 - 1) * (6 + n * 5) % 46, 0, -sens)
			n += 1
		end
		publier(p)
	end
	compter()
end
local function nettoyer()
	for _, p in participants do
		if p.cerveau then
			p.modele:Destroy()
		elseif p.joueur.Parent == Players and p.modele then
			Costume.enlever(p.modele)
			p.role, p.arrive = "Attente", false
			publier(p)
			placer(p, math.random(-30, 30), -(P + C / 2), 1)
		end
	end
	participants = {}
end

local function jouerManche()
	if not composer() then
		return
	end
	manche = true
	for n = 1, Config.Traversees do
		sens = if n % 2 == 1 then 1 else -1
		workspace:SetAttribute("Traversee", n)
		Carte.disposer(n)
		Carte.barriere(1, true)
		Carte.barriere(2, true)
		-- Au moins n lapins à la traversée n : la pression monte même si la chasse a raté. Seuls des robots sont désignés.
		local _, _, lapins = compter()
		for _, p in participants do
			if lapins < n and p.cerveau and p.role == "Coureur" then
				devenirLapin(p)
				lapins += 1
			end
		end
		aligner()
		if n == 1 then
			for _, p in participants do
				dire(p, "Role", p.role)
			end
		else
			Annonce:FireAllClients(if n == 2 then "Brume" else "Noir")
		end
		phase("Depart", Config.Decompte)
		task.wait(Config.Decompte)
		Carte.barriere(1, false)
		Carte.barriere(2, false)
		phase("Course", Config.Duree[n])
		course = true
		Annonce:FireAllClients("Courez")
		local fin = os.clock() + Config.Duree[n]
		while os.clock() < fin do
			task.wait(0.1)
			local _, actifs = compter()
			if actifs == 0 then
				break
			end
		end
		-- Trop lent : le champ garde les retardataires
		for _, p in participants do
			if p.role == "Coureur" and not p.arrive then
				devenirLapin(p)
			end
		end
		course = false
		if compter() == 0 then
			break
		end
		task.wait(2)
	end
	local survivants, noms = 0, {}
	for _, p in participants do
		if p.role == "Coureur" then
			survivants += 1
			table.insert(noms, p.modele.Name)
		end
	end
	for _, p in participants do
		if p.joueur then
			if p.role == "Coureur" then
				Donnees.modifier(p.joueur, function(d)
					d.Pieces += Config.Gains.Victoire
					d.Victoires += 1
				end)
			elseif survivants == 0 then
				Donnees.gagner(p.joueur, Config.Gains.VictoireLapin)
			end
		end
	end
	phase("Resultats", Config.Resultats)
	Annonce:FireAllClients(if survivants > 0 then "GagneCoureurs" else "GagneLapins", table.concat(noms, ", "))
	task.wait(Config.Resultats)
	manche = false
	nettoyer()
	workspace:SetAttribute("Traversee", 0)
	Carte.disposer(1)
end

------------------------------------------------ joueurs
local function personnage(joueur, perso)
	perso:WaitForChild("HumanoidRootPart", 10)
	Costume.trainee(perso, joueur:GetAttribute("Trainee"))
	if not manche then
		return
	end
	-- Arrivé ou réapparu en pleine manche : il rejoint les lapins, personne n'attend
	local moi
	for _, p in participants do
		if p.joueur == joueur then
			moi = p
		end
	end
	if not moi then
		moi = { joueur = joueur }
		table.insert(participants, moi)
	end
	moi.modele = perso
	devenirLapin(moi)
	task.wait(0.2)
	placer(moi, math.random(-40, 40), 0, -sens)
end
local function arrivee(joueur)
	joueur:SetAttribute("Role", "Attente")
	if not Donnees.charger(joueur) then
		return
	end
	joueur.CharacterAdded:Connect(function(perso)
		personnage(joueur, perso)
	end)
	if joueur.Character then
		personnage(joueur, joueur.Character)
	end
end
Players.PlayerAdded:Connect(arrivee)
for _, j in Players:GetPlayers() do
	task.spawn(arrivee, j)
end
Players.PlayerRemoving:Connect(function(joueur)
	for i = #participants, 1, -1 do
		if participants[i].joueur == joueur then
			table.remove(participants, i)
		end
	end
	dernierLapin[joueur] = nil
	Donnees.liberer(joueur)
end)
game:BindToClose(Donnees.sauverTous)

-- Boutique : acheter puis porter une traînée
Action.OnServerEvent:Connect(function(joueur, id)
	if type(id) ~= "string" or not Donnees.lire(joueur) then
		return
	end
	for _, t in Config.Trainees do
		if t.id == id then
			Donnees.modifier(joueur, function(d)
				local possede = string.find("," .. d.Possede .. ",", "," .. id .. ",", 1, true) ~= nil
				if not possede and d.Pieces >= t.prix then
					d.Pieces -= t.prix
					d.Possede = if d.Possede == "" then id else d.Possede .. "," .. id
					possede = true
				end
				if possede then
					d.Trainee = if d.Trainee == id then "" else id
				end
			end)
			if joueur.Character then
				Costume.trainee(joueur.Character, joueur:GetAttribute("Trainee"))
			end
		end
	end
end)

workspace:SetAttribute("Traversee", 0)
while true do
	phase("Attente", Config.Attente)
	task.wait(Config.Attente)
	local ok, erreur = pcall(jouerManche)
	if not ok then -- une manche ratée ne doit jamais bloquer le serveur
		warn("[Traversee] Manche interrompue :", erreur)
		course, manche = false, false
		pcall(nettoyer)
	end
	for _, j in Players:GetPlayers() do
		task.spawn(Donnees.sauver, j)
	end
end
