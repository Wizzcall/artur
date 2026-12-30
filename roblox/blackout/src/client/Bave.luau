-- La bave : elle goutte de sa gueule quand elle court, et les flaques restent trois minutes au sol.
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Plan = require(Shared:WaitForChild("Plan"))
local Monstre = require(Shared:WaitForChild("Monstre"))

local Bave = {}
local MAX = 320 -- au-delà, les plus vieilles flaques disparaissent : le jeu reste fluide sur téléphone
local flaques, premiere = {}, 1 -- file : { part, fin }
local dossier, filtre
local parcours, prochaine = 0, 2.5

local function goutte(taille, cf)
	local p = Instance.new("Part")
	p.Name = "Bave"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Color = Color3.fromRGB(178, 186, 138)
	p.Material = Enum.Material.SmoothPlastic
	p.Reflectance = 0.22 -- brille dans le faisceau de la lampe
	p.Transparency = 0.15
	p.Size = taille
	p.CFrame = cf
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	p.Parent = dossier
	return p
end
local function animer(p, duree, props, style)
	TweenService:Create(p, TweenInfo.new(duree, style or Enum.EasingStyle.Quad, Enum.EasingDirection.In), props):Play()
end

-- Le vrai sol sous la gueule (marches comprises) ; à défaut, celui du plan
local function sol(bouche, pieds, monstre)
	if not filtre then
		filtre = RaycastParams.new()
		filtre.FilterType = Enum.RaycastFilterType.Exclude
		filtre.RespectCanCollide = true
	end
	local ignores = { monstre, dossier }
	for _, j in game:GetService("Players"):GetPlayers() do
		if j.Character then
			table.insert(ignores, j.Character)
		end
	end
	filtre.FilterDescendantsInstances = ignores
	local touche = workspace:Raycast(bouche, Vector3.new(0, -12, 0), filtre)
	if touche and touche.Position then
		return touche.Position.Y, touche.Normal
	end
	local zone = Plan.zoneDe(bouche.X, pieds, bouche.Z)
	return if zone then Plan.sol(zone, bouche.Z) else pieds, Vector3.new(0, 1, 0)
end

local function flaque(position, normale, cap)
	-- Couchée sur la pente, étirée dans le sens de sa course
	local droite = cap:Cross(normale)
	local cf = CFrame.fromMatrix(position, droite.Unit, normale)
	local large = 0.8 + math.random() * 1.1
	local finale = Vector3.new(large, 0.09, large * (1.1 + math.random() * 0.9))
	local p = goutte(Vector3.new(0.12, 0.05, 0.12), cf)
	animer(p, 0.35, { Size = finale })
	table.insert(flaques, { p, os.clock() + Config.DureeBave })
end

-- Un pied dans la bave ? (`pieds` : position au sol)
function Bave.colle(pieds)
	for i = premiere, #flaques do
		local p = flaques[i][1]
		local v = p.CFrame.Position - pieds
		if math.abs(v.Y) < 1.6 and v.X * v.X + v.Z * v.Z < (p.Size.Z * 0.5 + 0.3) ^ 2 then
			return true
		end
	end
	return false
end

-- À appeler à chaque image. `avance` : distance parcourue ; `chasse` : elle poursuit quelqu'un, où qu'il soit
function Bave.actualiser(monstre, corps, t, avance, chasse)
	-- Les plus anciennes sèchent
	local f = flaques[premiere]
	while f and (t > f[2] or #flaques - premiere >= MAX) do
		local p = f[1]
		if t > f[2] then
			animer(p, 6, { Transparency = 1 })
			task.delay(6.2, function()
				p:Destroy()
			end)
		else
			p:Destroy()
		end
		flaques[premiere] = false
		premiere += 1
		f = flaques[premiere]
	end
	if premiere > 200 then -- on compacte la file de temps en temps
		flaques = table.move(flaques, premiere, #flaques, 1, {})
		premiere = 1
	end
	if not chasse or not corps or avance > 5 then
		return false
	end
	parcours += avance
	if parcours < prochaine then
		return false
	end
	parcours, prochaine = 0, 1.9 + math.random() * 2
	if not dossier then
		dossier = Instance.new("Folder")
		dossier.Name = "Bave"
		dossier.Parent = workspace
	end
	local devant = corps.CFrame.LookVector * Vector3.new(1, 0, 1)
	if devant.Magnitude < 0.01 then
		return false
	end
	devant = devant.Unit
	local bouche = corps.CFrame.Position + Vector3.new(0, 2.4, 0) + devant * 1.9 + devant:Cross(Vector3.new(0, 1, 0)) * (math.random() - 0.5) * 0.7
	local y, normale = sol(bouche, corps.CFrame.Position.Y - Monstre.Hauteur, monstre)
	local impact = Vector3.new(bouche.X, y + 0.03, bouche.Z)
	-- Le filet tombe, s'étire, puis s'écrase
	local chute = goutte(Vector3.new(0.2, 0.7, 0.2), CFrame.new(bouche))
	animer(chute, 0.32, { CFrame = CFrame.new(impact), Size = Vector3.new(0.14, 1.3, 0.14) })
	task.delay(0.32, function()
		chute:Destroy()
		flaque(impact, normale, devant)
		if math.random() < 0.6 then -- éclaboussure
			local a = math.random() * math.pi * 2
			local e = impact + Vector3.new(math.cos(a), 0, math.sin(a)) * (0.5 + math.random() * 0.5)
			local p = goutte(Vector3.new(0.34, 0.07, 0.4) * (0.7 + math.random() * 0.8), CFrame.fromMatrix(e, devant:Cross(normale).Unit, normale))
			table.insert(flaques, { p, os.clock() + Config.DureeBave })
		end
	end)
	return true
end

return Bave
