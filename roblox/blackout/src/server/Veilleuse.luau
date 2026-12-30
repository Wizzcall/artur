-- Intelligence de la Veilleuse : patrouille, écoute, poursuite, apparitions scénarisées.
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Plan = require(Shared:WaitForChild("Plan"))
local Monstre = require(Shared:WaitForChild("Monstre"))
local Carte = require(script.Parent:WaitForChild("Carte"))

local Veilleuse = {}
Veilleuse.cibles = function()
	return {}
end
-- Joueurs cachés : liste de { joueur, armoire }
Veilleuse.caches = function()
	return {}
end
Veilleuse.attraper = function(_joueur) end
Veilleuse.semee = function(_joueur) end -- le joueur vient de lui échapper

local HAUT = Vector3.new(0, Monstre.Hauteur, 0)
local PLAT = Vector3.new(1, 0, 1)
local CACHETTE = Vector3.new(0, -400, 0)

local modele, corps, ap, ao
local params = RaycastParams.new()
local actif, rage = false, false
local pos, zone = CACHETTE, "ChambreMamie"
local cible, vuA, objectif, objectifZone = nil, 0, nil, nil
local pauseJusqua, prochainRegard = 0, 0
local alerte, dernierCri = false, 0
local inspection, prochaineInspection = nil, 0 -- fouille d'une armoire

local function regles()
	return Config.Difficultes[workspace:GetAttribute("Difficulte")] or Config.Difficultes.Moyen
end
local function racine(joueur)
	return joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
end

local function teleporter(p, regard)
	pos = p
	local base = p + HAUT
	local cf = if regard then CFrame.lookAt(base, Vector3.new(regard.X, base.Y, regard.Z)) else CFrame.new(base)
	ap.Position = base
	ao.CFrame = cf - cf.Position
	corps.CFrame = cf
end

local function voit(r)
	local yeux = pos + Vector3.new(0, 6.5, 0)
	local vers = r.Position + Vector3.new(0, 1, 0) - yeux
	return vers.Magnitude <= Config.Vue * regles().Vue and workspace:Raycast(yeux, vers, params) == nil
end

local function zoneJoueur(r)
	return Plan.zoneDe(r.Position.X, r.Position.Y - 3, r.Position.Z)
end

local function allerVers(nom, point)
	objectifZone, objectif = nom, point or Plan.centre(nom)
end

local function finInspection()
	if inspection then
		inspection.joueur:SetAttribute("Inspecte", nil)
		inspection = nil
		prochaineInspection = os.clock() + Config.RepitInspection
	end
end

-- Courir s'entend de loin, marcher de près, s'accroupir jamais
local function entendre(t, cibles)
	for _, joueur in cibles do
		local r = racine(joueur)
		local v = r and (r.AssemblyLinearVelocity * PLAT).Magnitude or 0
		local portee = if v > 13.5 then Config.BruitCourse elseif v > 6.5 then Config.BruitMarche else 0
		if portee > 0 and (r.Position - pos).Magnitude < portee then
			local z = zoneJoueur(r)
			if z and Plan.prochain(zone, z, Carte.verrous) or z == zone then
				allerVers(z, r.Position)
				alerte = true
				if t - dernierCri > 9 then
					dernierCri = t
					Carte.jouer(corps, "Os", 1.6)
				end
				return
			end
		end
	end
end

local function chercherCache(t)
	if t < prochaineInspection or rage then
		return
	end
	for _, c in Veilleuse.caches() do
		local devant = (c[2].part.CFrame * CFrame.new(0, 0, -5.2)).Position
		if Plan.zoneDe(devant.X, c[2].part.CFrame.Position.Y - 4.2, devant.Z) == zone then
			inspection = { joueur = c[1], casier = c[2], fautes = 0 }
			allerVers(zone, devant)
			return
		end
	end
end

local function patrouiller(cibles)
	alerte = false
	local caches = Veilleuse.caches()
	if #caches > 0 and math.random() < 0.35 then
		local c = caches[math.random(#caches)][2].part.CFrame
		local z0 = Plan.zoneDe(c.Position.X, c.Position.Y - 4.2, c.Position.Z)
		if z0 and z0 ~= zone and Plan.prochain(zone, z0, Carte.verrous) then
			return allerVers(z0)
		end
	end
	-- Une fois sur trois, elle se rapproche d'un joueur : elle « sent » sa présence
	local r = #cibles > 0 and math.random() < 0.34 and racine(cibles[math.random(#cibles)])
	local z = r and zoneJoueur(r)
	if z and Plan.prochain(zone, z, Carte.verrous) then
		return allerVers(z)
	end
	local noms = {}
	for nom in Plan.Zones do
		if nom ~= zone and Plan.prochain(zone, nom, Carte.verrous) then
			table.insert(noms, nom)
		end
	end
	if #noms > 0 then
		allerVers(noms[math.random(#noms)])
	end
end

local function regarder(t, cibles)
	local meilleur, distance = nil, math.huge
	for _, joueur in cibles do
		local r = racine(joueur)
		if r and voit(r) then
			local d = (r.Position - pos - Vector3.new(0, 3, 0)).Magnitude
			if d < distance then
				meilleur, distance = joueur, d
			end
		end
	end
	if meilleur then
		if not cible then
			Carte.jouer(corps, "VoixGrave", 1.5, { PlaybackSpeed = 0.9, RollOffMaxDistance = 120 })
		end
		cible, vuA = meilleur, t
		if distance <= Config.Portee then
			Veilleuse.eloigner(6)
			Veilleuse.attraper(meilleur)
			return true
		end
	elseif cible and not rage and (t - vuA > Config.Memoire or not table.find(cibles, cible)) then
		Veilleuse.semee(cible)
		cible, objectif = nil, nil
	elseif cible and not table.find(cibles, cible) then
		cible, objectif = nil, nil
	end
	if rage and not cible then
		cible = cibles[1]
	end
	if cible then
		finInspection()
		alerte = false
	elseif not inspection then
		entendre(t, cibles)
		if not alerte then
			chercherCache(t)
		end
	end
	modele:SetAttribute("Mode", if cible then "Poursuite" elseif inspection and inspection.arrivee then "Ecoute" elseif alerte then "Alerte" else "Patrouille")
	return false
end

local function pas(dt)
	local t = os.clock()
	if not actif or t < pauseJusqua then
		return
	end
	local cibles = Veilleuse.cibles()
	if t >= prochainRegard then
		prochainRegard = t + 0.15
		if regarder(t, cibles) then
			return
		end
	end
	if inspection then
		local i = inspection
		if i.casier.occupant ~= i.joueur then
			finInspection()
			objectif = nil
		elseif i.arrivee then
			local vers = (i.casier.part.CFrame.Position - pos) * PLAT
			ap.Position = pos + HAUT + Monstre.Penchee.Position
			ao.CFrame = CFrame.lookAt(Vector3.zero, vers) * Monstre.Penchee.Rotation
			-- Un temps pour réagir, puis chaque respiration compte
			if t - i.arrivee > 1.8 and not i.joueur:GetAttribute("Retient") then
				i.fautes += dt
			end
			if i.fautes > 0.6 then
				finInspection()
				Veilleuse.eloigner(6)
				Veilleuse.attraper(i.joueur)
			elseif t - i.arrivee > 1.8 + Config.Inspection then
				finInspection()
				objectif = nil
			end
			return
		end
	end
	local allure = regles().Vitesse
	local vitesse = (if alerte then Config.Alerte else Config.Patrouille) * allure
	if cible then
		vitesse = if rage then Config.Rage * math.min(1, allure) else Config.Poursuite * allure
		local r = racine(cible)
		local z = r and zoneJoueur(r)
		if z then
			allerVers(z, r.Position)
		end
	elseif not objectif then
		patrouiller(cibles)
	end
	if not objectif or not objectifZone then
		return
	end

	local point, passage, suivante = objectif, nil, nil
	if objectifZone ~= zone then
		passage, suivante = Plan.prochain(zone, objectifZone, Carte.verrous)
		if not passage then
			objectif = nil
			return
		end
		point = Vector3.new(passage.x, 0, passage.z)
	end
	local vers = (point - pos) * PLAT
	if vers.Magnitude > 0.15 then
		local p = pos + vers.Unit * math.min(vitesse * dt, vers.Magnitude)
		pos = Vector3.new(p.X, Plan.sol(zone, p.Z), p.Z)
		ap.Position = pos + HAUT
		ao.CFrame = CFrame.lookAt(Vector3.zero, vers) * (if cible then Monstre.Chasse else CFrame.identity)
	end
	local reste = ((point - pos) * PLAT).Magnitude
	if passage then
		if passage.porte and reste < 5 and not Carte.portes[passage.id].ouverte then
			Carte.bouger(passage.id, true, cible ~= nil) -- en chasse, elle enfonce les portes
			pauseJusqua = t + (if cible then 0.35 else 1)
		end
		if reste < 0.3 then
			zone = suivante
		end
	elseif inspection and reste < 1 then
		inspection.arrivee = t
		inspection.joueur:SetAttribute("Inspecte", true)
		Carte.jouer(corps, "Tissu", 1.4)
	elseif not cible and reste < 1 then
		objectif, alerte = nil, false
		pauseJusqua = t + math.random(2, 5) -- elle s'arrête et écoute
		if math.random() < 0.5 then
			Carte.jouer(corps, if math.random() < 0.5 then "Chuchotement" else "Os", 1)
		end
	end
end

function Veilleuse.creer()
	modele, corps = Monstre.construire()
	corps.CFrame = CFrame.new(CACHETTE)
	local point = Instance.new("Attachment")
	point.Parent = corps
	ap = Instance.new("AlignPosition")
	ap.Mode = Enum.PositionAlignmentMode.OneAttachment
	ap.Attachment0 = point
	ap.MaxForce = math.huge
	ap.Responsiveness = 60
	ap.Position = CACHETTE
	ap.Parent = corps
	ao = Instance.new("AlignOrientation")
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = point
	ao.MaxTorque = math.huge
	ao.Responsiveness = 12
	ao.Parent = corps
	modele:SetAttribute("Mode", "Immobile")
	modele.Parent = workspace
	corps:SetNetworkOwner(nil)
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Carte.murs }
	RunService.Heartbeat:Connect(pas)
end

-- Apparition immobile, puis disparition
function Veilleuse.montrer(p, regard)
	actif = false
	finInspection()
	modele:SetAttribute("Mode", "Immobile")
	teleporter(p, regard)
end
function Veilleuse.cacher()
	actif, rage, cible, objectif, alerte = false, false, nil, nil, false
	finInspection()
	modele:SetAttribute("Mode", "Immobile")
	teleporter(CACHETTE)
end

function Veilleuse.reveiller(dans, enRage, pause)
	finInspection()
	prochaineInspection = os.clock() + 15
	zone, cible, objectif, alerte = dans, nil, nil, false
	teleporter(Plan.centre(dans))
	rage = enRage or false
	pauseJusqua = os.clock() + (pause or 4)
	modele:SetAttribute("Mode", "Patrouille")
	actif = true
end

-- Un bruit l'attire dans une pièce
function Veilleuse.attirer(nom)
	if actif and not cible then
		finInspection()
		alerte = true
		allerVers(nom)
		pauseJusqua = 0
	end
end

-- Après une capture : elle repart au plus loin et laisse souffler
function Veilleuse.eloigner(secondes)
	local loin, max = zone, -1 -- dans le même monde qu'elle
	for nom in Plan.Zones do
		local d = (Plan.centre(nom) - pos).Magnitude
		if d > max and Plan.prochain(zone, nom, Carte.verrous) then
			loin, max = nom, d
		end
	end
	finInspection()
	cible, objectif, zone, alerte = nil, nil, loin, false
	teleporter(Plan.centre(loin))
	pauseJusqua = os.clock() + secondes
	modele:SetAttribute("Mode", "Patrouille")
end

function Veilleuse.distance(p)
	return if actif then (p - pos).Magnitude else math.huge
end
function Veilleuse.calme()
	return actif and not rage and not cible and not inspection
end

function Veilleuse.traque(joueur)
	local r = racine(joueur)
	return cible == joueur and r ~= nil and (r.Position - pos).Magnitude < 28 and voit(r)
end

return Veilleuse
