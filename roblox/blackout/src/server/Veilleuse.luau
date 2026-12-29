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
Veilleuse.attraper = function(_joueur) end

local HAUT = Vector3.new(0, Monstre.Hauteur, 0)
local PLAT = Vector3.new(1, 0, 1)
local CACHETTE = Vector3.new(0, -400, 0)

local modele, corps, ap, ao
local params = RaycastParams.new()
local actif, rage = false, false
local pos, zone = CACHETTE, "ChambreMamie"
local cible, vuA, objectif, objectifZone = nil, 0, nil, nil
local pauseJusqua, prochainRegard = 0, 0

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
	return vers.Magnitude <= Config.Vue and workspace:Raycast(yeux, vers, params) == nil
end

local function zoneJoueur(r)
	return Plan.zoneDe(r.Position.X, r.Position.Y - 3, r.Position.Z)
end

local function allerVers(nom, point)
	objectifZone, objectif = nom, point or Plan.centre(nom)
end

local function patrouiller(cibles)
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
			Carte.jouer(corps, "CriMonstre", 1.6)
		end
		cible, vuA = meilleur, t
		if distance <= Config.Portee then
			Veilleuse.eloigner(6)
			Veilleuse.attraper(meilleur)
			return true
		end
	elseif cible and not rage and (t - vuA > Config.Memoire or not table.find(cibles, cible)) then
		cible, objectif = nil, nil
	elseif cible and not table.find(cibles, cible) then
		cible, objectif = nil, nil
	end
	if rage and not cible then
		cible = cibles[1]
	end
	modele:SetAttribute("Mode", if cible then "Poursuite" else "Patrouille")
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
	local vitesse = Config.Patrouille
	if cible then
		vitesse = if rage then Config.Rage else Config.Poursuite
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
		ao.CFrame = CFrame.lookAt(Vector3.zero, vers)
	end
	local reste = ((point - pos) * PLAT).Magnitude
	if passage then
		if passage.porte and reste < 5 and not Carte.portes[passage.id].ouverte then
			Carte.bouger(passage.id, true)
			pauseJusqua = t + (if cible then 0.35 else 1)
		end
		if reste < 0.3 then
			zone = suivante
		end
	elseif not cible and reste < 1 then
		objectif = nil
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
	Carte.son(corps, "Souffle", 0.9, { Looped = true, RollOffMaxDistance = 45 }):Play()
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
	modele:SetAttribute("Mode", "Immobile")
	teleporter(p, regard)
end
function Veilleuse.cacher()
	actif, rage, cible, objectif = false, false, nil, nil
	modele:SetAttribute("Mode", "Immobile")
	teleporter(CACHETTE)
end

function Veilleuse.reveiller(dans, enRage)
	zone, cible, objectif = dans, nil, nil
	teleporter(Plan.centre(dans))
	rage = enRage or false
	pauseJusqua = os.clock() + (if enRage then 1.5 else 4)
	modele:SetAttribute("Mode", "Patrouille")
	actif = true
end

-- Un bruit l'attire dans une pièce
function Veilleuse.attirer(nom)
	if actif and not cible then
		allerVers(nom)
		pauseJusqua = 0
	end
end

-- Après une capture : elle repart au plus loin et laisse souffler
function Veilleuse.eloigner(secondes)
	local loin, max = "ChambreMamie", -1
	for nom in Plan.Zones do
		local d = (Plan.centre(nom) - pos).Magnitude
		if d > max and Plan.prochain("Couloir", nom, Carte.verrous) then
			loin, max = nom, d
		end
	end
	cible, objectif, zone = nil, nil, loin
	teleporter(Plan.centre(loin))
	pauseJusqua = os.clock() + secondes
	modele:SetAttribute("Mode", "Patrouille")
end

function Veilleuse.traque(joueur)
	local r = racine(joueur)
	return cible == joueur and r ~= nil and (r.Position - pos).Magnitude < 28 and voit(r)
end

return Veilleuse
