-- Nos épées, et les accessoires du catalogue Roblox (ailes, chapeaux, costumes) : préparés une fois au démarrage, puis copiés sur les personnages.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Inventions = require(ReplicatedStorage.Shared:WaitForChild("Inventions"))
local Articles = {}
local dossier = Instance.new("Folder")
dossier.Name = "Articles"
dossier.Parent = ReplicatedStorage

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
	if article.rarete >= 2 then
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Rate, e.LightEmission, e.Color = "rbxasset://textures/particles/sparkles_main.dds", 5 * article.rarete, 1, ColorSequence.new(article.couleur)
		e.Lifetime, e.Speed, e.SpreadAngle, e.Size = NumberRange.new(0.4, 0.8), NumberRange.new(0.5, 2), Vector2.new(180, 180), NumberSequence.new(0.32, 0)
		e.Parent = haut
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = article.couleur, 7, 1.2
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
			elseif a.image then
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
