-- Joueurs-robots : ils remplissent la partie quand il manque du monde.
local Players = game:GetService("Players")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Carte = require(script.Parent:WaitForChild("Carte"))
local Robots = {}
local NOMS = { "Paille", "Biscotte", "Navet", "Flocon", "Pissenlit", "Moustache", "Caramel", "Betterave", "Noisette", "Radis", "Chaussette", "Praline" }
local TEINTS = { Color3.fromRGB(240, 200, 160), Color3.fromRGB(150, 100, 70), Color3.fromRGB(220, 170, 120), Color3.fromRGB(110, 74, 54) }
local HABITS = { Color3.fromRGB(60, 120, 210), Color3.fromRGB(230, 120, 40), Color3.fromRGB(70, 170, 90), Color3.fromRGB(210, 70, 120), Color3.fromRGB(240, 200, 60), Color3.fromRGB(140, 90, 210) }

-- Coiffures et vêtements gratuits créés par Roblox
local CHEVEUX = { 62234425, 376548738, 7193419595, 9244010432, 9244060144, 9244097555, 9244150641, 9244033194, 7193451306, 376527350, 7193448258, 9243976603 }
local CHEMISES = { 607785314, 398633584, 398635081, 398634295, 144076358, 382538059, 4047886060, 382537702, 144076436, 4047884046 }
local PANTALONS = { 398633812, 398635338, 382538503, 382537569, 144076760, 398634487 }
function Robots.creer(i)
	local d = Instance.new("HumanoidDescription")
	local teint, haut, bas = TEINTS[i % #TEINTS + 1], HABITS[i % #HABITS + 1], HABITS[(i + 2) % #HABITS + 1]
	d.HeadColor, d.LeftArmColor, d.RightArmColor = teint, teint, teint
	d.TorsoColor, d.LeftLegColor, d.RightLegColor = haut, bas, bas
	d.HairAccessory, d.Shirt, d.Pants = tostring(CHEVEUX[(i - 1) % #CHEVEUX + 1]), CHEMISES[(i - 1) % #CHEMISES + 1], PANTALONS[(i - 1) % #PANTALONS + 1]
	local ok, m = pcall(function()
		return Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15)
	end)
	if not ok or not m then -- vêtements indisponibles : tenue unie
		d.HairAccessory, d.Shirt, d.Pants = "", 0, 0
		ok, m = pcall(function()
			return Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15)
		end)
	end
	if not ok or not m then
		warn("[Traversee] Robot impossible :", m)
		return nil
	end
	m.Name = NOMS[(i - 1) % #NOMS + 1]
	local h = m:FindFirstChildOfClass("Humanoid")
	h.DisplayName = m.Name
	m.Parent = workspace
	pcall(function() -- course et repos : animations standard de Roblox
		local a = h:FindFirstChildOfClass("Animator") or Instance.new("Animator")
		a.Parent = h
		local function piste(id)
			local anim = Instance.new("Animation")
			anim.AnimationId = "rbxassetid://" .. id
			return a:LoadAnimation(anim)
		end
		local course, repos = piste(913376220), piste(507766388)
		repos:Play()
		h.Running:Connect(function(v)
			if v > 1 and not course.IsPlaying then
				course:Play()
			elseif v <= 1 then
				course:Stop()
			end
			course:AdjustSpeed(math.max(0.6, v / 18))
		end)
	end)
	return m, { adresse = 0.84 + math.random() * 0.14, derive = math.random() * 6, elan = 0, bond = 0 }
end

-- Un ordre de marche reste actif jusqu'au suivant : sans cela ils continueraient d'avancer entre deux traversées
function Robots.arreter(p)
	local h = p.modele:FindFirstChildOfClass("Humanoid")
	if h then
		p.cerveau.elan = 0
		h:Move(Vector3.zero, false)
	end
end

local plat = Vector3.new(1, 0, 1)
-- Contourne les obstacles et les bords : poussée sur le côté du plus proche
local function eviter(pos, dir)
	local force = Vector3.zero
	for _, o in Carte.Obstacles do
		local vers = Vector3.new(o[1] - pos.X, 0, o[2] - pos.Z)
		local d = vers.Magnitude
		if d < o[3] + 7 and d > 0.1 and vers:Dot(dir) > 0 then
			local cote = Vector3.new(-dir.Z, 0, dir.X)
			force += cote * (if vers:Dot(cote) > 0 then -1 else 1) * 1.6 * (1 - (d - o[3]) / 7)
		end
	end
	local bord = Config.DemiLargeur - 7
	if math.abs(pos.X) > bord then
		force += Vector3.new(-math.sign(pos.X) * 1.4, 0, 0)
	end
	return force
end

-- `p` : participant robot ; `tous` : les participants ; `sens` : +1 ou -1 le long de Z
function Robots.penser(p, tous, sens, t, dt)
	local h, r = p.modele:FindFirstChildOfClass("Humanoid"), p.modele:FindFirstChild("HumanoidRootPart")
	if not h or not r then
		return
	end
	local cerveau, pos = p.cerveau, r.Position
	local dir = Vector3.zero
	if t < (p.etourdi or 0) then
		dir = Vector3.zero
	elseif p.role == "Coureur" then
		local but = (Config.DemiLongueur + 9) * sens
		if p.arrive then
			dir = if math.abs(pos.Z - but) > 5 then Vector3.new(0, 0, math.sign(but - pos.Z)) else Vector3.zero
		else
			dir = Vector3.new(math.sin(t * 0.7 + cerveau.derive) * 0.35, 0, sens)
			for _, q in tous do
				local s = q.role == "Chasseur" and q.modele and q.modele:FindFirstChild("HumanoidRootPart")
				if s then
					local ecart = (pos - s.Position) * plat
					local d = ecart.Magnitude
					if d < 10 and t > cerveau.bond and t > (q.etourdi or 0) then -- esquive au dernier moment
						cerveau.bond = t + 3.5 + math.random() * 2
						cerveau.finBond = t + 0.35
					end
					if d < 34 and d > 0.1 then
						dir += Vector3.new(math.sign(if math.abs(ecart.X) < 1 then math.sin(cerveau.derive) else ecart.X) * 1.7, 0, ecart.Unit.Z * 0.5) * (1 - d / 34) * cerveau.adresse
					end
				end
			end
		end
	else
		local cible, dMin = nil, math.huge
		for _, q in tous do
			local s = q.role == "Coureur" and not q.arrive and q.modele and q.modele:FindFirstChild("HumanoidRootPart")
			if s and math.abs(s.Position.Z) < Config.DemiLongueur then
				local d = ((s.Position - pos) * plat).Magnitude
				if d < dMin then
					cible, dMin = s, d
				end
			end
		end
		if cible then
			local vise = cible.Position + Vector3.new(0, 0, sens * math.min(dMin * 0.45, 20)) -- il coupe la route
			dir = (vise - pos) * plat
			dir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.zero
			if dMin < 13 and t > cerveau.bond then
				cerveau.bond = t + 4.5 + math.random() * 2
				cerveau.finBond = t + 0.3
			end
		else
			dir = Vector3.new(math.sin(t * 0.5 + cerveau.derive), 0, math.cos(t * 0.4 + cerveau.derive)) * 0.6
			if math.abs(pos.Z) > 60 then
				dir = Vector3.new(0, 0, -math.sign(pos.Z))
			end
		end
	end
	if dir.Magnitude > 0.05 then
		dir = dir.Unit
		if not p.arrive then
			dir += eviter(pos, dir)
		end
		dir = dir.Unit
		cerveau.elan = math.min(1, cerveau.elan + dt / Config.Vitesse[p.role].elan)
	else
		cerveau.elan = 0
	end
	local v = Config.Vitesse[p.role]
	h.WalkSpeed = (v.depart + (v.max - v.depart) * cerveau.elan) * cerveau.adresse + (if t < (cerveau.finBond or 0) then 18 else 0)
	h:Move(dir, false)
end
return Robots
