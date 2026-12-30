-- Son propre avatar, animé, dans une petite scène 3D de l'interface.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local moi = game:GetService("Players").LocalPlayer
local Mannequin = {}
local GARDES = { "BasePart", "Accessory", "Shirt", "Pants", "ShirtGraphic", "BodyColors", "Humanoid", "CharacterMesh" }

-- Renvoie le personnage, ou nil tant que l'avatar n'est pas chargé
function Mannequin.creer(vue, animation)
	local c = moi.Character
	if not c or not c:FindFirstChild("UpperTorso") or not c:FindFirstChild("Head") then
		return nil
	end
	c.Archivable = true
	local m = c:Clone()
	for _, o in m:GetChildren() do
		local garder = false
		for _, classe in GARDES do
			garder = garder or o:IsA(classe)
		end
		if not garder or string.find(o.Name, "^Boutique_") or string.find(o.Name, "^Deguise_") then
			o:Destroy()
		end
	end
	for _, o in m:GetDescendants() do
		if o:IsA("LuaSourceContainer") or o:IsA("Trail") or o:IsA("ParticleEmitter") or o:IsA("Sound") then
			o:Destroy()
		end
	end
	local h, r = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	r.Anchored = true
	local monde = vue:FindFirstChildOfClass("WorldModel")
	if not monde then
		monde = Instance.new("WorldModel")
		monde.Parent = vue
	end
	m.Parent = monde
	m:PivotTo(CFrame.new(0, 3, 0))
	pcall(function()
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://" .. animation
		local piste = (h:FindFirstChildOfClass("Animator") or h):LoadAnimation(a)
		piste.Looped = true
		piste:Play()
	end)
	return m
end
-- Accroche un article du catalogue ; renvoie l'accessoire posé
function Mannequin.mettre(m, id)
	local dossier = ReplicatedStorage:FindFirstChild("Articles")
	local modele = dossier and dossier:FindFirstChild(tostring(id))
	local poignee = modele and modele:FindFirstChild("Handle")
	local main = m:FindFirstChild("RightHand")
	local prise = main and main:FindFirstChild("RightGripAttachment")
	if poignee and modele:IsA("Tool") then -- une épée se tient dans la main droite, bras levé
		if not prise then
			return nil
		end
		local e = Instance.new("Model")
		e.Name = "Epee"
		local copie = modele:Clone()
		local h = copie.Handle
		h.CFrame = main.CFrame * prise.CFrame * modele.Grip:Inverse()
		for _, p in copie:GetChildren() do
			local w = p:FindFirstChildOfClass("Weld")
			if w then
				p.CFrame = h.CFrame * w.C0
			end
			p.Parent = e
		end
		copie:Destroy()
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0, w.C1 = main, h, prise.CFrame, modele.Grip
		w.Parent = main
		e.Parent = m
		pcall(function()
			local a = Instance.new("Animation")
			a.AnimationId = "rbxassetid://507768375"
			local piste = m:FindFirstChildOfClass("Humanoid"):FindFirstChildOfClass("Animator"):LoadAnimation(a)
			piste.Priority, piste.Looped = Enum.AnimationPriority.Action, true
			piste:Play()
		end)
		return e
	end
	local attache = poignee and poignee:FindFirstChildOfClass("Attachment")
	if not attache then
		return nil
	end
	for _, p in m:GetChildren() do
		local cible = p:IsA("BasePart") and p:FindFirstChild(attache.Name)
		if cible then
			local a = modele:Clone()
			local h = a.Handle
			h.Anchored = false
			h.CFrame = p.CFrame * cible.CFrame * attache.CFrame:Inverse()
			local w = Instance.new("Weld")
			w.Part0, w.Part1, w.C0, w.C1 = h, p, attache.CFrame, cible.CFrame
			w.Parent = h
			a.Parent = m
			return a
		end
	end
	return nil
end
return Mannequin
