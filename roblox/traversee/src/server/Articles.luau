-- Accessoires officiels du catalogue Roblox : chargés une fois au démarrage, puis copiés sur les personnages.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Articles = {}
local dossier = Instance.new("Folder")
dossier.Name = "Articles"
dossier.Parent = ReplicatedStorage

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
	h:AddAccessory(a)
	return true
end
return Articles
