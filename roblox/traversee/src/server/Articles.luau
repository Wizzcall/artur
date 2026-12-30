-- Nos épées, et les accessoires du catalogue Roblox (ailes, chapeaux, costumes) : préparés une fois au démarrage, puis copiés sur les personnages.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Inventions = require(ReplicatedStorage.Shared:WaitForChild("Inventions"))
local Articles = {}
local dossier = Instance.new("Folder")
dossier.Name = "Articles"
dossier.Parent = ReplicatedStorage

local rgb, N, NS, K = Color3.fromRGB, NumberRange.new, NumberSequence.new, NumberSequenceKeypoint.new
local FONDU = NS({ K(0, 1), K(0.2, 0.25), K(1, 1) })
local MATIERES = {
	feu = { texture = "rbxasset://textures/particles/fire_main.dds", debit = 20, eclat = 1, vie = N(0.35, 0.7), vitesse = N(0.2, 1), pousse = Vector3.new(0, 7, 0), taille = NS(0.9, 0.1), fondu = FONDU },
	fumee = { texture = "rbxasset://textures/particles/smoke_main.dds", debit = 9, eclat = 0.35, vie = N(0.6, 1.1), vitesse = N(0.2, 0.8), pousse = Vector3.new(0, 1.5, 0), taille = NS(0.6, 1.5), fondu = NS({ K(0, 1), K(0.25, 0.55), K(1, 1) }) },
	brume = { texture = "rbxasset://textures/particles/smoke_main.dds", debit = 9, eclat = 0.7, vie = N(0.7, 1.2), vitesse = N(0.1, 0.5), pousse = Vector3.new(0, -2.5, 0), taille = NS(0.4, 1.3), fondu = NS({ K(0, 1), K(0.25, 0.6), K(1, 1) }) },
	etincelles = { texture = "rbxasset://textures/particles/sparkles_main.dds", debit = 16, eclat = 1, vie = N(0.4, 0.9), vitesse = N(0.4, 1.8), pousse = Vector3.zero, taille = NS(0.38, 0), fondu = NS(0) },
	decharge = { texture = "rbxasset://textures/particles/sparkles_main.dds", debit = 34, eclat = 1, vie = N(0.08, 0.22), vitesse = N(5, 11), pousse = Vector3.zero, taille = NS(0.5, 0.1), fondu = NS(0) },
}
local AURAS = {
	Nocturne = { { "brume", rgb(40, 90, 200), rgb(20, 24, 60) }, { "etincelles", rgb(120, 200, 255), rgb(40, 110, 255) } },
	Voltage = { { "decharge", rgb(255, 250, 170), rgb(255, 200, 40) }, { "etincelles", rgb(255, 240, 120), rgb(255, 190, 30) } },
	Comete = { { "feu", rgb(255, 210, 90), rgb(255, 60, 10) }, { "fumee", rgb(70, 40, 40), rgb(20, 16, 20) } },
	Glaciale = { { "brume", rgb(220, 246, 255), rgb(130, 210, 255) }, { "etincelles", rgb(255, 255, 255), rgb(140, 220, 255) } },
	Faucheuse = { { "fumee", rgb(170, 10, 50), rgb(20, 6, 16) }, { "etincelles", rgb(255, 80, 110), rgb(160, 0, 40) } },
	Eclipse = { { "fumee", rgb(110, 40, 200), rgb(20, 8, 40) }, { "decharge", rgb(255, 120, 230), rgb(170, 80, 255) } },
	Solaris = { { "feu", rgb(255, 246, 170), rgb(255, 170, 20) }, { "etincelles", rgb(255, 250, 210), rgb(255, 200, 60) } },
	Abysse = { { "brume", rgb(20, 200, 190), rgb(6, 50, 80) }, { "etincelles", rgb(190, 255, 244), rgb(20, 210, 200) } },
	Ronce = { { "etincelles", rgb(255, 120, 170), rgb(200, 20, 80) }, { "brume", rgb(120, 255, 140), rgb(20, 80, 50) } },
	Infini = { { "decharge", rgb(120, 230, 255), rgb(255, 120, 240) }, { "etincelles", rgb(255, 240, 140), rgb(150, 120, 255) } },
}
-- Où flotte l'aura quand la lame n'est pas droite : { taille, centre }
local PLACES = {
	Faucheuse = { Vector3.new(2.8, 1.2, 0.3), Vector3.new(-1.3, 4.7, 0) },
	Abysse = { Vector3.new(2, 1.8, 0.3), Vector3.new(0, 4.6, 0) },
}
-- Nos épées : de vrais outils à tenir en main, sans script ni dégât
local function assembler(article)
	local modele, outil = Inventions.batir(article.id), Instance.new("Tool")
	local h = modele:FindFirstChild("Handle")
	for _, p in modele:GetChildren() do
		if p ~= h then
			local w = Instance.new("Weld")
			w.Part0, w.Part1, w.C0 = h, p, h.CFrame:ToObjectSpace(p.CFrame)
			w.Parent = p
		end
		p.Anchored = false
		p.Parent = outil
	end
	modele:Destroy()
	-- La poignée est un cylindre couché : on redresse la prise
	outil.Grip = h.CFrame:Inverse()
	-- Énergie qui s'échappe de la lame, et lueur sur les armes rares
	local base = h.CFrame:Inverse()
	local bas, haut = Instance.new("Attachment"), Instance.new("Attachment")
	bas.Name, haut.Name = "LameBas", "LameHaut"
	bas.CFrame, haut.CFrame = base * CFrame.new(0, 1.6, 0), base * CFrame.new(0, 5.2, 0)
	bas.Parent, haut.Parent = h, h
	local filet = Instance.new("Trail") -- le sillage du coup
	filet.Attachment0, filet.Attachment1, filet.Lifetime, filet.LightEmission = bas, haut, 0.18, 1
	filet.Color, filet.Transparency = ColorSequence.new(article.couleur), NumberSequence.new(0.35, 1)
	filet.Parent = h
	-- Un voile de particules sur toute la lame, propre à chaque arme
	local place = PLACES[article.id] or { Vector3.new(0.5, 3.4, 0.3), Vector3.new(0, 3.4, 0) }
	local voile, w = Instance.new("Part"), Instance.new("Weld")
	voile.Name, voile.Size, voile.Transparency = "Aura", place[1], 1
	voile.CanCollide, voile.CanTouch, voile.CanQuery, voile.Massless, voile.CastShadow = false, false, false, true, false
	w.Part0, w.Part1, w.C0 = h, voile, base * CFrame.new(place[2])
	w.Parent = voile
	for _, a in AURAS[article.id] do
		local e, k = Instance.new("ParticleEmitter"), MATIERES[a[1]]
		e.Texture, e.Rate, e.LightEmission, e.Color = k.texture, k.debit, k.eclat, ColorSequence.new(a[2], a[3])
		e.Lifetime, e.Speed, e.SpreadAngle, e.Acceleration = k.vie, k.vitesse, Vector2.new(180, 180), k.pousse
		e.Size, e.Transparency = k.taille, k.fondu
		e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-90, 90)
		e.Parent = voile
	end
	voile.Parent = outil
	if article.rarete >= 2 then
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = article.couleur, 8, 1.4
		l.Parent = haut
	end
	outil.Name, outil.CanBeDropped, outil.Enabled = article.id, false, false
	outil.Parent = dossier
end

local function charger(id, emplacement)
	local d = Instance.new("HumanoidDescription")
	d[emplacement] = tostring(id)
	for essai = 1, 3 do
		local ok, m = pcall(function()
			return Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15)
		end)
		if ok and m then
			local a = m:FindFirstChildWhichIsA("Accessory")
			if a then
				a.Name = tostring(id)
				local poignee = a:FindFirstChild("Handle")
				if poignee then
					for _, o in poignee:GetChildren() do -- l'attache vers l'ancien corps
						if o:IsA("JointInstance") or o:IsA("WeldConstraint") then
							o:Destroy()
						end
					end
					a.Parent = dossier
				end
			end
			m:Destroy()
			if a then
				return true
			end
		end
		task.wait(essai)
	end
	warn("[Traversee] Article indisponible :", id)
	return false
end
-- `pret` est appelé à la fin, pour habiller ceux qui sont déjà là
function Articles.toutCharger(pret)
	local liste = {}
	for _, d in Config.Deguisements do
		for _, a in d do
			table.insert(liste, a)
		end
	end
	for _, r in Config.Rayons do
		for _, a in r.articles do
			if a.place == "Outil" then
				assembler(a)
			elseif a.image and a.place then
				table.insert(liste, a)
			end
		end
	end
	for i = 1, 4 do -- quatre chargements à la fois
		task.spawn(function()
			for k = i, #liste, 4 do
				charger(liste[k].image, liste[k].place)
			end
			pret()
		end)
	end
end
function Articles.poser(perso, id, nom)
	local modele, h = dossier:FindFirstChild(tostring(id)), perso:FindFirstChildOfClass("Humanoid")
	if not modele or not h then
		return false
	end
	local a = modele:Clone()
	a.Name = nom
	if a:IsA("Tool") then
		h:EquipTool(a)
	else
		h:AddAccessory(a)
	end
	return true
end
return Articles
