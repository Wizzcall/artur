-- Déroulement : attente, trois traversées, résultats. Le serveur décide seul de qui est attrapé.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Inventions = require(ReplicatedStorage.Shared:WaitForChild("Inventions"))
local Carte = require(script.Parent:WaitForChild("Carte"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))
local Costume = require(script.Parent:WaitForChild("Costume"))
local hub = require(script.Parent:WaitForChild("Hub"))
local Classement = require(script.Parent:WaitForChild("Classement"))
local Commerce = require(script.Parent:WaitForChild("Commerce"))
local Robots = require(script.Parent:WaitForChild("Robots"))

local function evenement(nom)
	local e = Instance.new("RemoteEvent")
	e.Name = nom
	e.Parent = ReplicatedStorage
	return e
end
local Annonce, Action, Vote = evenement("Annonce"), evenement("Action"), evenement("Vote")
local Lobby = evenement("Lobby")
local Decision, Pouvoir = evenement("Decision"), evenement("Pouvoir")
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
		p.modele:PivotTo(CFrame.new(x, 3.6 * (p.modele:GetAttribute("Taille") or 1), z) * CFrame.Angles(0, if vers > 0 then math.pi else 0, 0))
		p.dernier = nil
	end
end
-- Grandit ou rend sa taille à un personnage
local function grandir(p, k)
	local m = p.modele
	local h = m and m.Parent and m:FindFirstChildOfClass("Humanoid")
	if not h or (m:GetAttribute("Taille") or 1) == k then
		return
	end
	local hanche = m:GetAttribute("Hanche") or h.HipHeight
	m:SetAttribute("Hanche", hanche)
	m:SetAttribute("Taille", k)
	m:ScaleTo(k)
	h.HipHeight = hanche * k
end
local function portee(p, base)
	return if p.modele and (p.modele:GetAttribute("Taille") or 1) > 1 then base * 1.5 else base
end
local function versLobby(perso)
	perso:PivotTo(CFrame.new(Config.Hub + Vector3.new(math.random(-10, 10), 3.6, -36 + math.random(-4, 4))) * CFrame.Angles(0, math.pi, 0))
end
local function dire(p, cle, valeur)
	if p.joueur then
		Annonce:FireClient(p.joueur, cle, valeur)
	end
end
-- Les gains de la partie, avec le bonus du chapeau
local function gain(joueur, pieces)
	local chapeau = Config.porte(joueur, "Chapeau")
	return math.floor(pieces * (1 + (chapeau and chapeau.bonus or 0) / 100) + 0.5)
end
local function payer(joueur, pieces)
	Donnees.gagner(joueur, gain(joueur, pieces))
end
local function publier(p)
	if p.modele and p.modele.Parent and not p.modele:FindFirstChild("Deguisement") then
		Costume.allure(p.modele, if p.role == "Attente" then nil else p.role)
	end
	if p.joueur then
		p.joueur:SetAttribute("Role", p.role)
		p.joueur:SetAttribute("Arrive", p.arrive or false)
		p.joueur:SetAttribute("Heros", p.heros or false)
	end
end
local function compter()
	local coureurs, actifs, chasseurs, dernier = 0, 0, 0, nil
	for _, p in participants do
		if p.role == "Chasseur" then
			chasseurs += 1
		else
			coureurs += 1
			dernier = p
			if not p.arrive then
				actifs += 1
			end
		end
	end
	workspace:SetAttribute("Coureurs", coureurs)
	workspace:SetAttribute("Chasseurs", chasseurs)
	return coureurs, actifs, chasseurs, dernier
end
local function phase(nom, duree)
	workspace:SetAttribute("Fin", workspace:GetServerTimeNow() + (duree or 0))
	workspace:SetAttribute("Phase", nom)
end

local function devenirChasseur(p, chasseur)
	p.role, p.arrive, p.heros, p.attend = "Chasseur", false, false, false
	p.etourdi = os.clock() + Config.Etourdi
	if p.joueur then
		p.joueur:SetAttribute("Etourdi", workspace:GetServerTimeNow() + Config.Etourdi)
	end
	if p.modele then
		Costume.chasseur(p.modele)
	end
	publier(p)
	if chasseur then
		p.pris, p.soignable = true, os.clock() + Config.DelaiSoin
		if p.joueur then
			p.joueur:SetAttribute("Soignable", workspace:GetServerTimeNow() + Config.DelaiSoin)
		end
		chasseur.prises = (chasseur.prises or 0) + 1
		if chasseur.joueur then
			Donnees.modifier(chasseur.joueur, function(d)
				d.Prises += 1
			end)
			Donnees.mission(chasseur.joueur, "Captures")
		end
		local r = racine(p)
		if r then
			Annonce:FireAllClients("Impact", r.Position)
		end
		if chasseur.modele and p.modele then
			Annonce:FireAllClients("Chute", { qui = p.modele.Name, duree = Config.Etourdi, sens = 1 })
			Annonce:FireAllClients("Prise", { chasseur.modele.Name, p.modele.Name })
		end
	end
	if course then
		dire(p, "Attrape")
	end
	if chasseur and chasseur.joueur then
		payer(chasseur.joueur, Config.Gains.Capture)
		dire(chasseur, "Touche", { p.modele.Name, gain(chasseur.joueur, Config.Gains.Capture) })
	end
	local coureurs, _, _, dernier = compter()
	if coureurs == 1 and course then
		dire(dernier, "Dernier")
	end
end

-- Touché par `l`. Un chapeau à bouclier pare le coup : court répit, et l'attrapeur reste sonné un instant.
local function toucher(p, l, t)
	if t < (p.protege or 0) or t < (p.insaisissable or 0) then
		return
	end
	if (p.boucliers or 0) > 0 then
		p.boucliers -= 1
		p.protege, l.etourdi = t + 2, t + 1.2
		Costume.bulle(p.modele, 2)
		dire(p, "Bouclier")
		if l.joueur then
			l.joueur:SetAttribute("Etourdi", workspace:GetServerTimeNow() + 1.2)
			dire(l, "Pare")
		end
		return
	end
	devenirChasseur(p, l)
end

------------------------------------------------ épées
local LAMES = Config.Rayons[1].articles
-- Étourdit un attrapeur ; faux s'il vient déjà de l'être
local function sonner(q, gel, t)
	if t < (q.repit or 0) or t < (q.etourdi or 0) then
		return false
	end
	q.etourdi, q.repit = t + gel, t + gel + Config.Repit
	Costume.etoiles(q.modele, gel)
	if q.joueur then
		q.joueur:SetAttribute("Etourdi", workspace:GetServerTimeNow() + gel)
		dire(q, "Bloque")
	end
	return true
end
-- Seul celui qui attrape peut frapper : le coup touche le coureur le plus proche à portée, et ralentit les autres autour
local function freiner(q, gel, t)
	if t < (q.repit or 0) or t < (q.protege or 0) then
		return false
	end
	q.ralenti, q.repit = t + gel, t + gel + Config.Repit
	if q.joueur then
		q.joueur:SetAttribute("Ralenti", workspace:GetServerTimeNow() + gel)
		dire(q, "Freine")
	end
	return true
end
local function frapper(p)
	local arme, r, t = p.arme or (p.joueur and Config.porte(p.joueur, "Arme")), racine(p), os.clock()
	if not arme or not r or not course or p.role ~= "Chasseur" or t < (p.prochain or 0) or t < (p.etourdi or 0) then
		return
	end
	p.prochain = t + arme.recharge
	if p.joueur then
		p.joueur:SetAttribute("Recharge", workspace:GetServerTimeNow() + arme.recharge)
	end
	Costume.frapper(p.modele)
	local souffle = arme.souffle or arme.portee * 2
	local devant = r.CFrame.LookVector * plat
	devant = if devant.Magnitude > 0.01 then devant.Unit else Vector3.new(0, 0, -sens)
	Annonce:FireAllClients("Coup", { pos = r.Position, portee = arme.portee, couleur = arme.couleur, tir = if arme.tir then devant * arme.tir else nil, onde = souffle, arme = arme.id, qui = p.modele.Name })
	-- Il se jette en avant : le coup balaie au départ, puis à l'arrivée de l'élan
	local function balayer()
		local ici, proche, dMin, autour = racine(p), nil, portee(p, arme.portee), {}
		if not ici then
			return nil, autour
		end
		for _, q in participants do
			local s = racine(q)
			if not s or q.role ~= "Coureur" or q.arrive or q.attend or os.clock() < (q.insaisissable or 0) or s.Position.Z * sens <= -P or math.abs(s.Position.Y - ici.Position.Y) > 9 then
				continue
			end
			local ecart = (s.Position - ici.Position) * plat
			local d, long = ecart.Magnitude, ecart:Dot(devant)
			if d <= dMin then
				proche, dMin = q, d
			end
			if d <= souffle or arme.tir and long > 0 and long < arme.tir and (ecart - devant * long).Magnitude < 6 then
				table.insert(autour, q)
			end
		end
		return proche, autour
	end
	local proche = balayer()
	if proche then
		toucher(proche, p, t)
	end
	task.delay(0.22, function()
		if not course or p.role ~= "Chasseur" or not table.find(participants, p) then
			return
		end
		local instant, second, autour = os.clock(), balayer()
		if not proche and second then
			toucher(second, p, instant)
		end
		local freines = 0
		for _, q in autour do
			if q ~= second and q.role == "Coureur" and freiner(q, arme.gel, instant) then
				freines += 1
			end
		end
		if freines > 0 and not proche and not second then
			dire(p, "Freines", freines)
		end
	end)
end
-- Le cri de l'attrapeur
local function rugir(p)
	local r, t = racine(p), os.clock()
	if not r or not course or p.role ~= "Chasseur" or t < (p.cri or 0) or t < (p.etourdi or 0) then
		return
	end
	p.cri = t + Config.Cri.recharge
	Annonce:FireAllClients("Cri", { pos = r.Position, qui = p.modele.Name })
	local n = 0
	for _, q in participants do
		local s = q.role == "Coureur" and not q.arrive and not q.attend and racine(q)
		if s and ((s.Position - r.Position) * plat).Magnitude < Config.Cri.rayon and t > (q.insaisissable or 0) and freiner(q, Config.Cri.gel, t) then
			n += 1
		end
	end
	if n > 0 then
		dire(p, "Freines", n)
	end
end
-- Esquive d'un coureur : insaisissable un court instant. Réussie sous le nez d'un attrapeur, elle le fait trébucher.
local function esquiver(p, cote)
	local E, r, t = Config.Esquive, racine(p), os.clock()
	if not course or not r or p.role ~= "Coureur" or p.arrive or p.attend then
		return
	end
	-- La réserve est recomptée ici : un tricheur n'esquive pas plus souvent que les autres
	p.reserve = math.min(E.reserve, (p.reserve or E.reserve) + (t - (p.derniereEsquive or t)) / E.recharge * (if workspace:GetAttribute("Evenement") == "Esquives" then 3 else 1))
	p.derniereEsquive = t
	if p.reserve < 0.8 then
		return
	end
	p.reserve -= 1
	p.insaisissable = t + E.invisible
	Annonce:FireAllClients("Esquive", { qui = p.modele.Name, cote = cote })
	local menace, dMin = nil, E.pres
	for _, q in participants do
		local s = q.role == "Chasseur" and t > (q.etourdi or 0) and racine(q)
		local d = s and ((s.Position - r.Position) * plat).Magnitude or math.huge
		if d < dMin then
			menace, dMin = q, d
		end
	end
	if not menace then
		return
	end
	task.delay(E.invisible + 0.12, function()
		if not course or p.role ~= "Coureur" or menace.role ~= "Chasseur" or not table.find(participants, p) then
			return
		end
		p.serie = math.min(5, (p.serie or 0) + 1)
		if os.clock() > (menace.repit or 0) then
			if menace.modele then
				Annonce:FireAllClients("Chute", { qui = menace.modele.Name, duree = E.trebuche, sens = -1 })
			end
			menace.etourdi, menace.repit = os.clock() + E.trebuche, os.clock() + E.trebuche + 2.5
			if menace.joueur then
				menace.joueur:SetAttribute("Etourdi", workspace:GetServerTimeNow() + E.trebuche)
				dire(menace, "Trebuche")
			end
		end
		if p.joueur then
			payer(p.joueur, E.gain * p.serie)
			Donnees.mission(p.joueur, "Parfaites")
			dire(p, "Parfaite", { n = p.serie, pieces = gain(p.joueur, E.gain * p.serie) })
		end
	end)
end

------------------------------------------------ butin : pièces éparpillées, et parfois un fragment
local dossierButin = Instance.new("Folder")
dossierButin.Name = "Butin"
dossierButin.Parent = workspace
local butin = {} -- { modele, pos, fragment }
local function rangerButin()
	for _, b in butin do
		b.modele:Destroy()
	end
	butin = {}
end
local function deposer(genre, x, z)
	local pos = Vector3.new(x, 3, z)
	local m = Inventions.batir(genre, CFrame.new(pos))
	m:SetAttribute("Centre", pos)
	if genre == "Fragment" then -- une colonne de lumière : on le voit de loin
		local h = m:FindFirstChild("Handle")
		local lueur = Instance.new("PointLight")
		lueur.Color, lueur.Range, lueur.Brightness = Color3.fromRGB(190, 90, 255), 18, 3
		lueur.Parent = h
		local rayon = Instance.new("Part")
		rayon.Name, rayon.Shape, rayon.Size, rayon.CFrame = "Rayon", Enum.PartType.Cylinder, Vector3.new(60, 1.4, 1.4), CFrame.new(x, 30, z) * CFrame.Angles(0, 0, math.pi / 2)
		rayon.Material, rayon.Color, rayon.Transparency = Enum.Material.Neon, Color3.fromRGB(190, 90, 255), 0.8
		rayon.Anchored, rayon.CanCollide, rayon.CanTouch, rayon.CanQuery, rayon.CastShadow = true, false, false, false, false
		rayon.Parent = m
	end
	m.Parent = dossierButin
	table.insert(butin, { modele = m, pos = pos, fragment = genre == "Fragment" })
end
local function semer()
	rangerButin()
	local n = Config.Butin.pieces * (if workspace:GetAttribute("Evenement") == "PluieOr" then 3 else 1)
	for i = 1, n do -- une par tranche de piste : bien éparpillées
		deposer("PieceOr", math.random(-L + 10, L - 10), -P + 14 + math.floor((i - 0.5) * (2 * P - 28) / n) + math.random(-4, 4))
	end
	if math.random() < Config.Butin.chance then
		deposer("Fragment", math.random(-30, 30), math.random(-18, 18))
	end
end
local function ramasser(p, r, t)
	local rayon = if t < (p.aimant or 0) then Config.Butin.aimant else Config.Butin.rayon
	for i = #butin, 1, -1 do
		local b = butin[i]
		if ((b.pos - r.Position) * plat).Magnitude < (if b.fragment then Config.Butin.rayon else rayon) and math.abs(r.Position.Y - b.pos.Y) < 7 then
			if b.fragment then
				Donnees.modifier(p.joueur, function(d)
					d.Fragments += 1
				end)
			else
				payer(p.joueur, Config.Butin.valeur)
				Donnees.mission(p.joueur, "Butin")
			end
			dire(p, "Butin", { pos = b.pos, n = if b.fragment then 1 else gain(p.joueur, Config.Butin.valeur), fragment = b.fragment })
			b.modele:Destroy()
			table.remove(butin, i)
		end
	end
end

------------------------------------------------ bandes d'élan : deux chevrons de lumière au sol, dans le sens de la course
local dossierElans = Instance.new("Folder")
dossierElans.Name = "Elans"
dossierElans.Parent = workspace
local elans = {}
local function peindre()
	dossierElans:ClearAllChildren()
	elans = {}
	local n = Config.Elans.nombre
	for i = 1, n do
		local x, z = math.random(-L + 9, L - 9), -P + 30 + (i - 0.5) * (2 * P - 60) / n
		local bande = Instance.new("Model")
		bande.Name = "Elan"
		bande:SetAttribute("Centre", Vector3.new(x, 0, z))
		local function piece(taille, cf, couleur, matiere, transparence)
			local q = Instance.new("Part")
			q.Size, q.CFrame, q.Color, q.Material, q.Transparency = taille, cf, couleur, matiere, transparence
			q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
			q.Parent = bande
		end
		piece(Vector3.new(9, 0.06, 8), CFrame.new(x, 0.2, z), Color3.fromRGB(16, 34, 60), Enum.Material.SmoothPlastic, 0.25)
		for k = -1, 1 do
			for cote = -1, 1, 2 do
				piece(Vector3.new(4.4, 0.06, 0.7), CFrame.new(x + cote * 1.75, 0.25, z + (k * 2.3 - 0.4) * sens) * CFrame.Angles(0, cote * sens * 0.62, 0), Color3.fromRGB(70, 200, 255), Enum.Material.Neon, 0.1 + (1 - k) * 0.15)
			end
		end
		bande.Parent = dossierElans
		table.insert(elans, Vector3.new(x, 0, z))
	end
end

------------------------------------------------ objets des coureurs
local pieges = {} -- { modele, pos, duree, a }
local function rangerPieges()
	for _, g in pieges do
		g.modele:Destroy()
	end
	pieges = {}
end
-- Un attrapé redevient coureur, protégé un court instant
local function revenir(p, t)
	p.role, p.arrive, p.etourdi, p.soignable, p.protege, p.dernier = "Coureur", false, 0, 0, t + 2.5, nil
	if p.joueur then
		p.joueur:SetAttribute("Etourdi", 0)
		p.joueur:SetAttribute("Soignable", 0)
	end
	grandir(p, 1)
	Costume.enlever(p.modele)
	Costume.bulle(p.modele, 2.5)
	publier(p)
	compter()
	dire(p, "Revenu")
end
local function peutSoigner(p, t)
	return p.objet ~= nil and p.objet.id == "Soin" and p.reste > 0 and t < (p.soignable or 0)
end
local USAGES = {
	Soin = function(p, _, _, t)
		if not peutSoigner(p, t) then
			return false
		end
		revenir(p, t)
		return true
	end,
	Turbo = function(p, o)
		p.joueur:SetAttribute("Turbo", workspace:GetServerTimeNow() + o.duree)
		return true
	end,
	Bulle = function(p, o, _, t)
		p.protege = t + o.duree
		Costume.bulle(p.modele, o.duree)
		return true
	end,
	Piege = function(p, o, r)
		local pos = Vector3.new(r.Position.X, 1.1, r.Position.Z)
		local m = Inventions.batir("Piege", CFrame.new(pos))
		m.Parent = workspace
		table.insert(pieges, { modele = m, pos = pos, duree = o.duree, a = p })
		return true
	end,
	Fantome = function(p, o, _, t)
		p.cache = t + o.duree
		Costume.fantome(p.modele, o.duree)
		return true
	end,
	Aimant = function(p, o, _, t)
		p.aimant = t + o.duree
		return true
	end,
	-- Droit vers la ligne, mais jamais jusqu'au camp : il reste toujours quelques pas à courir
	Teleporteur = function(p, o, r)
		local z = r.Position.Z * sens
		local but = math.min(z + o.duree, P - 8)
		if z < -P or but < z + 5 then
			return false
		end
		Annonce:FireAllClients("Coup", { pos = r.Position, portee = 8, couleur = o.couleur, arme = "Portail" })
		p.modele:PivotTo(CFrame.new(r.Position.X, r.Position.Y, but * sens) * CFrame.Angles(0, if sens > 0 then math.pi else 0, 0))
		p.dernier = nil -- ce saut-là est permis
		return true
	end,
	Drone = function(p, o, r, t)
		local ami, dMin = nil, o.duree
		for _, q in participants do
			local s = q.role == "Chasseur" and q.pris and racine(q)
			local d = s and ((s.Position - r.Position) * plat).Magnitude or math.huge
			if d < dMin then
				ami, dMin = q, d
			end
		end
		if not ami then
			dire(p, "PersonneIci")
			return false
		end
		revenir(ami, t)
		payer(p.joueur, Config.Gains.Traversee)
		dire(p, "Sauvetage", ami.modele.Name)
		return true
	end,
}
local function utiliser(p)
	local r, t, o = racine(p), os.clock(), p.objet
	if not course or not r or not o or p.reste < 1 or p.arrive or p.attend then
		return
	end
	if (p.role ~= "Coureur" and o.id ~= "Soin") or t < (p.prochainObjet or 0) then
		return
	end
	if USAGES[o.id](p, o, r, t) then
		p.reste -= 1
		p.prochainObjet = t + 1
		p.joueur:SetAttribute("Usages", p.reste)
		Donnees.modifier(p.joueur, function(d) -- utilisé, donc consommé
			d.Stock[o.id] = math.max(0, (d.Stock[o.id] or 0) - 1)
		end)
		if o.id ~= "Piege" then
			Annonce:FireAllClients("Coup", { pos = r.Position, portee = 6, couleur = o.couleur })
		end
	end
end
Pouvoir.OnServerEvent:Connect(function(joueur, quoi)
	for _, p in participants do
		if p.joueur == joueur then
			if quoi == "Objet" then
				utiliser(p)
			elseif quoi == "Cri" then
				rugir(p)
			elseif quoi == "Gauche" or quoi == "Droite" then
				esquiver(p, if quoi == "Gauche" then -1 else 1)
			else
				frapper(p)
			end
			return
		end
	end
end)

------------------------------------------------ arbitre : dix fois par seconde pendant la course
local function arbitrer(t)
	local chasseurs = {}
	for _, p in participants do
		local r = racine(p)
		if r then
			if p.role == "Chasseur" then
				if math.abs(r.Position.Z) > P - 2 then -- les camps leur sont interdits
					placer(p, r.Position.X, (P - 5) * math.sign(r.Position.Z), -math.sign(r.Position.Z))
				elseif t > (p.etourdi or 0) then
					table.insert(chasseurs, p)
				end
			elseif p.attend then -- un héros court : les autres attendent derrière la ligne
				if p.joueur and r.Position.Z * sens > -P + 1 then
					placer(p, r.Position.X, -(P + 8) * sens, sens)
				end
			elseif not p.arrive and p.joueur then
				-- Un saut impossible (triche) ramène au dernier point sûr
				if p.dernier and t - p.instant >= 0.5 then
					if ((r.Position - p.dernier) * plat).Magnitude > 75 * (t - p.instant) + 16 then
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
	-- La mine éclate au passage du premier attrapeur
	for i = #pieges, 1, -1 do
		local g, saute = pieges[i], false
		for _, l in chasseurs do
			local s = racine(l)
			saute = saute or (s ~= nil and ((s.Position - g.pos) * plat).Magnitude < 5)
		end
		if saute then
			local n = 0
			for _, l in chasseurs do
				local s = racine(l)
				if s and ((s.Position - g.pos) * plat).Magnitude < 10 and sonner(l, g.duree, t) then
					n += 1
				end
			end
			Annonce:FireAllClients("Coup", { pos = g.pos, portee = 10, couleur = Color3.fromRGB(255, 72, 60), arme = "Piege" })
			if n > 0 then
				dire(g.a, "CoupReussi", n)
			end
			g.modele:Destroy()
			table.remove(pieges, i)
		end
	end
	for _, p in participants do
		local r = racine(p)
		if r and p.role == "Coureur" and not p.arrive and not p.attend then
			if p.joueur then
				ramasser(p, r, t)
			else
				for _, e in elans do
					if ((e - r.Position) * plat).Magnitude < Config.Elans.rayon then
						p.turboSol = t + Config.Elans.duree
					end
				end
			end
			if r.Position.Z * sens > P + 1 then
				p.arrive = true
				publier(p)
				dire(p, "Sauve")
				if p.joueur then
					payer(p.joueur, Config.Gains.Traversee)
					Donnees.mission(p.joueur, "Lignes")
				end
			elseif r.Position.Z * sens > -P then
				for _, l in chasseurs do
					local s = racine(l)
					if s and t > (l.etourdi or 0) and ((s.Position - r.Position) * plat).Magnitude < portee(l, Config.Portee) and math.abs(s.Position.Y - r.Position.Y) < 7 then
						toucher(p, l, t)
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
			if course and not p.attend then
				Robots.penser(p, participants, sens, t, pas)
				if p.cerveau.esquive then
					p.cerveau.esquive = false
					esquiver(p, p.cerveau.cote or 1)
				end
				if p.role == "Chasseur" and (p.cerveau.proche or 99) < p.arme.portee and math.random() < 0.12 then -- les robots frappent aussi
					frapper(p)
				elseif p.role == "Chasseur" and (p.cerveau.proche or 99) < 20 and math.random() < 0.012 then
					rugir(p)
				end
			else
				Robots.arreter(p)
			end
		end
	end
end)

------------------------------------------------ manche
local dernierChasseur = {} -- [joueur] = numéro de la dernière manche passée à commencer en chasseur
local numero = 0
local elu -- celui qui attrape au départ
local function composer()
	participants = {}
	for _, j in Players:GetPlayers() do
		if j.Character and j.Character:FindFirstChild("HumanoidRootPart") and j:GetAttribute("Pret") and not j:GetAttribute("Pause") then
			Costume.enlever(j.Character)
			local chapeau = Config.porte(j, "Chapeau")
			local objet = Config.porte(j, "Objet")
			local stock = objet and j:GetAttribute("Stock" .. objet.id) or 0
			local reste = if objet then math.min(stock, objet.usages) else 0
			objet = if reste > 0 then objet else nil
			j:SetAttribute("Recharge", 0)
			j:SetAttribute("ObjetEnJeu", objet and objet.id or "") -- l'objet choisi vaut pour toute la manche
			j:SetAttribute("Usages", reste)
			table.insert(participants, { joueur = j, modele = j.Character, role = "Coureur", boucliers = chapeau and chapeau.boucliers or 0, objet = objet, reste = reste })
		end
	end
	if #participants == 0 then
		return false
	end
	for i = #participants + 1, Config.Participants do
		local m, cerveau = Robots.creer(i)
		if m then
			local lame = LAMES[i % 3 + 1]
			m:SetAttribute("Arme", lame.id)
			Costume.equiper(m)
			table.insert(participants, { arme = lame, modele = m, cerveau = cerveau, role = "Coureur" })
		end
	end
	-- Une seule personne est tirée au sort : un vrai joueur dès qu'ils sont deux, et pas deux fois de suite.
	-- Seul sur le serveur, on court d'abord ; on attrape une manche sur trois.
	numero += 1
	local urne, humains = {}, 0
	for _, p in participants do
		humains += if p.joueur then 1 else 0
	end
	for _, p in participants do
		local derniere = p.joueur and dernierChasseur[p.joueur]
		if humains >= 2 then
			if p.joueur and (not derniere or numero - derniere > 1) then
				table.insert(urne, p)
			end
		elseif (p.joueur ~= nil) == (numero % 3 == 0) then
			table.insert(urne, p)
		end
	end
	if #urne == 0 then
		urne = table.clone(participants)
	end
	elu = urne[math.random(#urne)]
	if elu.joueur then
		dernierChasseur[elu.joueur] = numero
	end
	return true
end
-- `reste` : ceux qui sont déjà arrivés restent où ils sont
local function aligner(reste)
	rangerPieges()
	if not reste then
		peindre()
		semer()
	end
	local i, n = 0, 0
	for _, p in participants do
		if reste and p.arrive then
			continue
		end
		if p.role == "Coureur" then
			p.arrive = false
			p.serie, p.reserve = 0, nil
			placer(p, -36 + (i * 17) % 73, -(P + 8 + math.floor(i / 9) * 5) * sens, sens)
			i += 1
		else
			placer(p, ((n % 2) * 2 - 1) * (6 + n * 5) % 36, 0, -sens)
			n += 1
		end
		publier(p)
	end
	compter()
end
local function calmer() -- fin de la surprise
	workspace:SetAttribute("Evenement", "")
	for _, p in participants do
		grandir(p, 1)
	end
end
local function nettoyer()
	rangerPieges()
	rangerButin()
	dossierElans:ClearAllChildren()
	elans = {}
	calmer()
	for _, p in participants do
		if p.cerveau then
			p.modele:Destroy()
		elseif p.joueur.Parent == Players and p.modele then
			Costume.enlever(p.modele)
			p.role, p.arrive = "Attente", false
			publier(p)
			versLobby(p.modele)
		end
	end
	participants = {}
end

-- Vote : trois cartes au choix, une voix par joueur (on peut changer d'avis), jamais deux fois la même d'affilée
local choix, voix = {}, {}
local function depouiller()
	local n = { 0, 0, 0 }
	for _, i in voix do
		n[i] += 1
	end
	workspace:SetAttribute("Voix", table.concat(n, ","))
	return n
end
Vote.OnServerEvent:Connect(function(joueur, i)
	if workspace:GetAttribute("Phase") == "Vote" and (i == 1 or i == 2 or i == 3) then
		voix[joueur] = i
		depouiller()
	end
end)
local function voter()
	local reste = {}
	for _, nom in Config.Lieux do
		if nom ~= workspace:GetAttribute("Lieu") then
			table.insert(reste, nom)
		end
	end
	choix, voix = {}, {}
	for i = 1, 3 do
		choix[i] = table.remove(reste, math.random(#reste))
	end
	depouiller()
	workspace:SetAttribute("Choix", table.concat(choix, ","))
	phase("Vote", Config.Vote)
	task.wait(Config.Vote)
	-- Égalité : tirage au sort entre les premières
	local n = depouiller()
	local haut, gagnants = math.max(n[1], n[2], n[3]), {}
	for i = 1, 3 do
		if n[i] == haut then
			table.insert(gagnants, choix[i])
		end
	end
	local elue = gagnants[math.random(#gagnants)]
	Carte.charger(elue)
	Annonce:FireAllClients("Lieu", elue)
end

-- Avant chaque traversée, une personne tirée au sort parmi les coureurs choisit : héros ou poulet
local attendu, decision, dernierChoisi = nil, nil, nil
Decision.OnServerEvent:Connect(function(joueur, choisi)
	if attendu and attendu.joueur == joueur and (choisi == "Heros" or choisi == "Poulet") then
		decision = decision or choisi
	end
end)
local function demander()
	local urne, coureurs = {}, 0
	for _, p in participants do
		if p.role == "Coureur" then
			coureurs += 1
			if p.joueur or p.modele ~= dernierChoisi then
				for _ = 1, if p.joueur and p.modele ~= dernierChoisi then Config.PoidsJoueur else 1 do
					table.insert(urne, p)
				end
			end
		end
	end
	if coureurs < 2 then -- le dernier coureur est déjà seul
		return nil
	end
	local p = urne[math.random(#urne)]
	dernierChoisi, attendu, decision = p.modele, p, nil
	local nom = p.modele.Name
	workspace:SetAttribute("Choisi", nom)
	phase("Decision", Config.Decision)
	Annonce:FireAllClients("Choisi", nom)
	local fin = os.clock() + (if p.joueur then Config.Decision else 1.8 + math.random())
	while os.clock() < fin and not decision and table.find(participants, p) do
		task.wait(0.1)
	end
	attendu = nil
	workspace:SetAttribute("Choisi", "")
	if not table.find(participants, p) then
		return nil
	end
	local choisi = decision or (if p.joueur or math.random() < 0.5 then "Poulet" else "Heros") -- sans réponse : poulet
	Costume.deguiser(p.modele, choisi)
	Annonce:FireAllClients("Decision", { nom = nom, choix = choisi })
	return p, choisi
end
-- Le héros traverse seul face à tous ceux qui attrapent
local function courseHeros(p)
	for _, q in participants do
		q.attend = q ~= p and q.role == "Coureur"
	end
	p.heros = true
	placer(p, 0, -(P + 5) * sens, sens)
	publier(p)
	phase("Depart", 3)
	task.wait(3)
	if table.find(participants, p) then
		placer(p, 0, -(P - 3) * sens, sens)
	end
	Carte.barriere(if sens > 0 then 2 else 1, false)
	phase("Heros", Config.DureeHeros)
	course = true
	Annonce:FireAllClients("Courez")
	local fin = os.clock() + Config.DureeHeros
	while os.clock() < fin and not p.arrive and p.role == "Coureur" and table.find(participants, p) do
		task.wait(0.1)
	end
	if not p.arrive and p.role == "Coureur" and table.find(participants, p) then
		devenirChasseur(p)
	end
	course = false
	p.heros = false
	if p.arrive then
		publier(p)
		if p.joueur then
			payer(p.joueur, Config.Gains.Heros)
			Donnees.modifier(p.joueur, function(d)
				d.Fragments += 1
			end)
		end
	end
	Annonce:FireAllClients(if p.arrive then "HerosPasse" else "HerosPris", p.modele and p.modele.Name or "")
	task.wait(2.2)
	for _, q in participants do
		q.attend = false
	end
	Carte.barriere(1, true)
	Carte.barriere(2, true)
	aligner(true)
	local _, actifs = compter()
	return actifs > 0
end

local function jouerManche()
	if not composer() then
		return
	end
	manche = true
	-- Tirage au sort devant tout le monde : les noms défilent, puis s'arrêtent
	local tous = {}
	for _, p in participants do
		table.insert(tous, p.modele.Name)
	end
	aligner()
	phase("Tirage", Config.Tirage + 1.6)
	Annonce:FireAllClients("Tirage", { noms = tous, elu = elu.modele.Name })
	task.wait(Config.Tirage)
	if not table.find(participants, elu) then -- il vient de quitter le serveur
		elu = participants[math.random(#participants)]
	end
	elu.role = "Chasseur"
	Costume.chasseur(elu.modele)
	publier(elu)
	compter()
	task.wait(1.6)
	local surprises = table.clone(Config.Evenements)
	for n = 1, Config.Traversees do
		sens = if n % 2 == 1 then 1 else -1
		workspace:SetAttribute("Traversee", n)
		Carte.barriere(1, true)
		Carte.barriere(2, true)
		if n > 1 and #surprises > 0 then
			local surprise = table.remove(surprises, math.random(#surprises))
			workspace:SetAttribute("Evenement", surprise)
			if surprise == "Geant" then
				local geant = elu
				for _, p in participants do
					if geant.role ~= "Chasseur" or not table.find(participants, geant) then
						geant = p
					end
				end
				if geant.role == "Chasseur" then
					grandir(geant, Config.Geant)
				end
			end
		end
		aligner()
		if n == 1 then
			for _, p in participants do
				dire(p, "Role", p.role)
			end
		else
			Annonce:FireAllClients(if n == 2 then "Demi" else "Derniere")
		end
		phase("Pret", 1.8)
		task.wait(1.8)
		local choisi, choix
		if n >= Config.PremierChoix then
			choisi, choix = demander()
		end
		task.wait(if choisi then 1.6 else 0)
		if choix ~= "Heros" or courseHeros(choisi) then
			phase("Depart", Config.Decompte)
			task.wait(Config.Decompte)
			Carte.barriere(1, false)
			Carte.barriere(2, false)
			phase("Course", Config.Duree[n])
			course = true
			Annonce:FireAllClients("Courez")
			for _, b in butin do
				if b.fragment then
					task.delay(1.6, function()
						Annonce:FireAllClients("FragmentLa")
					end)
				end
			end
			local fin = os.clock() + Config.Duree[n]
			while os.clock() < fin do
				task.wait(0.1)
				local _, actifs = compter()
				for _, p in participants do -- quelqu'un peut encore se soigner
					if peutSoigner(p, os.clock()) then
						actifs += 1
					end
				end
				if actifs == 0 then
					break
				end
			end
		end
		-- Trop lent : les retardataires passent du côté de ceux qui attrapent
		for _, p in participants do
			if p.role == "Coureur" and not p.arrive then
				devenirChasseur(p)
			end
		end
		course = false
		calmer()
		for _, p in participants do -- on range les déguisements
			if p.role == "Coureur" and p.modele then
				Costume.enlever(p.modele)
			end
		end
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
			Donnees.mission(p.joueur, "Manches")
			if p.role == "Coureur" then
				Donnees.mission(p.joueur, "Survies")
				Donnees.modifier(p.joueur, function(d)
					d.Pieces += gain(p.joueur, Config.Gains.Victoire)
					d.Victoires += 1
				end)
			elseif survivants == 0 then
				payer(p.joueur, Config.Gains.VictoireChasseur)
				if p.prises then -- tout le monde est pris : gagné pour ceux qui ont touché quelqu'un
					Donnees.modifier(p.joueur, function(d)
						d.Victoires += 1
					end)
				end
			end
		end
	end
	local prises = {}
	for _, p in participants do
		if p.prises then
			table.insert(prises, { nom = p.modele.Name, n = p.prises, p = p })
		end
	end
	table.sort(prises, function(a, b)
		return a.n > b.n
	end)
	-- Mise en scène : les gagnants en pointe au milieu de la piste, les autres hors champ, derrière la caméra
	local gagnants, scene = {}, {}
	for _, p in participants do
		if p.role == "Coureur" then
			table.insert(gagnants, p)
		end
	end
	if survivants == 0 then
		for i = 1, math.min(3, #prises) do
			table.insert(gagnants, prises[i].p)
		end
	end
	for i, p in gagnants do
		scene[p] = true
		local rang = math.floor(i / 2)
		placer(p, rang * 5.4 * (if i % 2 == 0 then -1 else 1), rang * 3, -1)
		Costume.feter(p.modele, i, p.joueur and Config.porte(p.joueur, "Danse"))
	end
	local x = -45
	for _, p in participants do
		if not scene[p] then
			placer(p, x, -70, 1)
			x += 10
		end
	end
	local podium = {}
	for i = 1, math.min(3, #prises) do
		podium[i] = { nom = prises[i].nom, n = prises[i].n }
	end
	phase("Resultats", Config.Resultats)
	Annonce:FireAllClients("Bilan", { survivants = noms, prises = podium })
	task.wait(Config.Resultats)
	manche = false
	nettoyer()
	workspace:SetAttribute("Traversee", 0)
end

------------------------------------------------ joueurs
local function inscrit(joueur)
	for _, p in participants do
		if p.joueur == joueur then
			return p
		end
	end
	return nil
end
-- Entre dans la manche en cours, du côté de ceux qui attrapent
local function rejoindre(joueur, perso)
	local moi = inscrit(joueur)
	if not moi then
		moi = { joueur = joueur, reste = 0 }
		joueur:SetAttribute("ObjetEnJeu", "")
		table.insert(participants, moi)
	end
	moi.modele = perso
	devenirChasseur(moi)
	task.wait(0.2)
	placer(moi, math.random(-40, 40), 0, -sens)
end
-- On apparaît au lobby ; celui qui réapparaît en pleine partie y retourne
local function personnage(joueur, perso)
	perso:WaitForChild("HumanoidRootPart", 10)
	Costume.trainee(perso, joueur:GetAttribute("Trainee"))
	Costume.equiper(perso, joueur)
	if manche and inscrit(joueur) then
		rejoindre(joueur, perso)
	end
end
local derniereDanse = {}
Lobby.OnServerEvent:Connect(function(joueur, quoi, i)
	if quoi == "Mission" then
		local pieces, fragments = Donnees.reclamer(joueur, i)
		if pieces then
			Annonce:FireClient(joueur, "Mission", { pieces, fragments })
		end
		return
	end
	if quoi == "Tour" then
		Commerce.tourner(joueur)
	elseif quoi == "Danser" then
		local danse, perso = Config.porte(joueur, "Danse"), joueur.Character
		if danse and perso and not inscrit(joueur) and os.clock() - (derniereDanse[joueur] or -1) > 0.4 then
			derniereDanse[joueur] = os.clock()
			Costume.danser(perso, danse)
		end
	elseif quoi == "Pause" then
		joueur:SetAttribute("Pause", not joueur:GetAttribute("Pause"))
	elseif quoi == "Rejoindre" and manche and (workspace:GetAttribute("Traversee") or 0) > 0 and workspace:GetAttribute("Phase") ~= "Resultats" and joueur:GetAttribute("Pret") and not inscrit(joueur) then
		if joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart") then
			joueur:SetAttribute("Pause", false)
			rejoindre(joueur, joueur.Character)
		end
	end
end)
local function arrivee(joueur)
	joueur:SetAttribute("Role", "Attente")
	if not Donnees.charger(joueur) then
		return
	end
	task.spawn(Commerce.verifier, joueur)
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
	dernierChasseur[joueur], derniereDanse[joueur] = nil, nil
	voix[joueur] = nil
	Classement.envoyer(joueur)
	Classement.oublier(joueur)
	Donnees.liberer(joueur)
end)
game:BindToClose(Donnees.sauverTous)

-- Boutique : acheter, puis porter ou retirer
-- Un objet s'achète à l'unité ; "Porter" le choisit sans en racheter
local function acheterObjet(joueur, t, porter)
	Donnees.modifier(joueur, function(d)
		local n = d.Stock[t.id] or 0
		if porter then
			if n > 0 then
				d.Objet = if d.Objet == t.id then "" else t.id
			end
		elseif n < Config.StockMax and d.Pieces >= t.prix then
			d.Pieces -= t.prix
			d.Stock[t.id] = n + 1
			if d.Objet == "" or (d.Stock[d.Objet] or 0) < 1 then
				d.Objet = t.id
			end
		end
	end)
end
Action.OnServerEvent:Connect(function(joueur, id, quoi)
	if type(id) ~= "string" or not Donnees.lire(joueur) then
		return
	end
	for _, rayon in Config.Rayons do
		for _, t in rayon.articles do
			if t.id == id then
				if t.usages then
					acheterObjet(joueur, t, quoi == "Porter")
					return
				end
				local attribut = rayon.attribut
				local monnaie, cout = if t.fragments then "Fragments" else "Pieces", t.fragments or t.prix
				local special = t.robux or t.roue -- jamais contre des pièces
				if t.robux and not string.find("," .. Donnees.lire(joueur).Possede .. ",", "," .. id .. ",", 1, true) then
					Commerce.acheter(joueur, t)
					return
				end
				Donnees.modifier(joueur, function(d)
					local possede = string.find("," .. d.Possede .. ",", "," .. id .. ",", 1, true) ~= nil
					if not possede and not special and d[monnaie] >= cout then
						d[monnaie] -= cout
						d.Possede = if d.Possede == "" then id else d.Possede .. "," .. id
						possede = true
					end
					if possede then
						d[attribut] = if d[attribut] == id then "" else id
					end
				end)
				if joueur.Character then
					Costume.trainee(joueur.Character, joueur:GetAttribute("Trainee"))
					Costume.equiper(joueur.Character, joueur)
				end
			end
		end
	end
end)
require(script.Parent:WaitForChild("Articles")).toutCharger(function()
	for _, j in Players:GetPlayers() do
		if j.Character then
			Costume.equiper(j.Character, j)
		end
	end
end)

Classement.demarrer(hub)
Commerce.demarrer(Annonce, function(joueur)
	if joueur.Character then
		Costume.equiper(joueur.Character, joueur)
	end
end)
workspace:SetAttribute("Traversee", 0)
Carte.charger(Config.Lieux[1])
while true do
	voter()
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
		task.spawn(Classement.envoyer, j)
	end
end
