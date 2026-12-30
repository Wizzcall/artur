-- Épées et accessoires officiels du catalogue Roblox : chargés une fois au démarrage, puis copiés sur les personnages.
local Players = game:GetService("Players")
local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Articles = {}
local dossier = Instance.new("Folder")
dossier.Name = "Articles"
dossier.Parent = ReplicatedStorage

-- Les épées sont de vrais objets à tenir en main. On n'en garde que l'apparence : aucun script, aucun dégât.
local APPARENCE = { "DataModelMesh", "ParticleEmitter", "Fire", "Sparkles", "PointLight", "Attachment" }
local function preparerEpee(outil, id)
	local h = outil:FindFirstChild("Handle")
	for _, o in outil:GetChildren() do
		if o ~= h then
			o:Destroy()
		end
	end
	for _, o in h:GetDescendants() do
		local garder = false
		for _, classe in APPARENCE do
			garder = garder or o:IsA(classe)
		end
		if not garder then
			o:Destroy()
		end
	end
	h.Anchored, h.CanCollide, h.CanTouch, h.CanQuery, h.Massless = false, false, false, false, true
	outil.Name, outil.CanBeDropped, outil.Enabled = tostring(id), false, false
	outil.Parent = dossier
end
-- Si le catalogue ne répond pas : une épée simple, pour que le pouvoir garde toujours une arme
local function forger(article)
	local outil, h = Instance.new("Tool"), Instance.new("Part")
	h.Name, h.Size, h.Color, h.Material = "Handle", Vector3.new(0.22, 4.4, 0.4), article.couleur, Enum.Material.Neon
	h.Parent = outil
	outil.Grip = CFrame.new(0, -1.7, 0)
	return outil
end
local function chargerEpee(article)
	for essai = 1, 3 do
		local ok, m = pcall(function()
			return InsertService:LoadAsset(article.image)
		end)
		local outil = ok and m and m:FindFirstChildWhichIsA("Tool", true)
		if outil and outil:FindFirstChild("Handle") then
			preparerEpee(outil, article.image)
			m:Destroy()
			return
		end
		task.wait(essai)
	end
	warn("[Traversee] Épée indisponible :", article.image)
	preparerEpee(forger(article), article.image)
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
			if a.image then
				table.insert(liste, a)
			end
		end
	end
	for i = 1, 4 do -- quatre chargements à la fois
		task.spawn(function()
			for k = i, #liste, 4 do
				if liste[k].place == "Outil" then
					chargerEpee(liste[k])
				else
					charger(liste[k].image, liste[k].place)
				end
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
