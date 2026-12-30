-- La tenue de celui qui attrape (couronne à cornes, repère rouge), le déguisement de héros ou de poulet, et les traînées.
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Articles = require(script.Parent:WaitForChild("Articles"))
local Costume = {}
local rgb = Color3.fromRGB
local ROSE = rgb(214, 48, 44)

local function retirer(perso, prefixe)
	for _, o in perso:GetChildren() do
		if string.find(o.Name, "^" .. prefixe) then
			o:Destroy()
		end
	end
end
function Costume.enlever(perso)
	for _, nom in { "Tenue", "Contour", "Deguisement" } do
		local m = perso:FindFirstChild(nom)
		if m then
			m:Destroy()
		end
	end
	retirer(perso, "Deguise_")
	Costume.equiper(perso)
end
-- Change la façon de courir ; sans allure, le joueur retrouve la sienne. Les robots lisent l'attribut eux-mêmes.
function Costume.allure(perso, nom)
	if perso:GetAttribute("Allure") == nom then
		return
	end
	perso:SetAttribute("Allure", nom)
	local animer = perso:FindFirstChild("Animate")
	for _, genre in { "run", "walk" } do
		local v = animer and animer:FindFirstChild(genre)
		local anim = v and v:FindFirstChildOfClass("Animation")
		if anim then
			local origine = anim:GetAttribute("Origine") or anim.AnimationId
			anim:SetAttribute("Origine", origine)
			anim.AnimationId = if nom then "rbxassetid://" .. Config.Allures[nom] else origine
		end
	end
end
-- Pose les articles achetés. L'épée reste toujours en main ; le reste laisse la place au déguisement, et le chapeau à celui de l'attrapeur.
function Costume.equiper(perso, joueur)
	retirer(perso, "Boutique_")
	for _, r in Config.Rayons do
		if joueur then
			perso:SetAttribute(r.attribut, joueur:GetAttribute(r.attribut))
		end
		if (r.attribut ~= "Arme" and perso:FindFirstChild("Deguisement")) or (r.attribut == "Chapeau" and perso:FindFirstChild("Tenue")) then
			continue
		end
		for _, a in r.articles do
			if a.place and a.id == perso:GetAttribute(r.attribut) then
				Articles.poser(perso, a.image or a.id, "Boutique_" .. a.id)
			end
		end
	end
end

-- Le geste du coup d'épée (animation standard de Roblox)
function Costume.frapper(perso)
	pcall(function()
		local h = perso:FindFirstChildOfClass("Humanoid")
		local anim = Instance.new("Animation")
		anim.AnimationId = "rbxassetid://" .. (if math.random() < 0.6 then 522638767 else 522635514) -- fente ou taille
		local piste = h:FindFirstChildOfClass("Animator"):LoadAnimation(anim)
		piste.Priority = Enum.AnimationPriority.Action2
		piste:Play(0.05)
	end)
end
-- La joie des vainqueurs : acclamation ou danse (animations standard de Roblox)
local FETES = { 507770677, 507771019, 507776043, 507777268 }
function Costume.feter(perso, i, danse)
	pcall(function()
		local anim = Instance.new("Animation")
		anim.AnimationId = "rbxassetid://" .. (if danse then danse.danse else FETES[(i - 1) % #FETES + 1])
		local piste = perso:FindFirstChildOfClass("Humanoid"):FindFirstChildOfClass("Animator"):LoadAnimation(anim)
		piste.Priority, piste.Looped = Enum.AnimationPriority.Action, true
		piste:Play(0.2)
		task.delay(Config.Resultats, function()
			piste:Stop()
		end)
	end)
end
-- Danser au lobby, jusqu'à ce qu'on bouge ou qu'on rappuie. La musique s'entend tout autour ; à côté de quelqu'un, on danse sur la sienne.
local danseurs = {} -- [personnage] = fonction qui arrête
local function musiqueProche(pos)
	for autre in danseurs do
		local r = autre:FindFirstChild("HumanoidRootPart")
		if r and r:FindFirstChild("MusiqueDanse") and (r.Position - pos).Magnitude < 35 then
			return true
		end
	end
	return false
end
function Costume.danser(perso, danse)
	if danseurs[perso] then
		danseurs[perso]()
		return
	end
	local h, r = perso:FindFirstChildOfClass("Humanoid"), perso:FindFirstChild("HumanoidRootPart")
	if not h or not r then
		return
	end
	local piste, son
	pcall(function()
		local anim = Instance.new("Animation")
		anim.AnimationId = "rbxassetid://" .. danse.danse
		piste = h:FindFirstChildOfClass("Animator"):LoadAnimation(anim)
		piste.Priority, piste.Looped = Enum.AnimationPriority.Action3, true
		piste:Play(0.2)
	end)
	if danse.musique and not musiqueProche(r.Position) then
		son = Instance.new("Sound")
		son.Name, son.SoundId, son.Volume, son.Looped = "MusiqueDanse", "rbxassetid://" .. danse.musique, danse.volume, true
		son.RollOffMode, son.RollOffMinDistance, son.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 18, 80
		son.TimePosition = danse.debut or 0
		son.Parent = r
		son:Play()
	end
	local fini = false
	local function arreter()
		if fini then
			return
		end
		fini = true
		danseurs[perso] = nil
		if piste then
			piste:Stop(0.2)
		end
		if son then
			son:Destroy()
		end
	end
	danseurs[perso] = arreter
	local depart = r.Position
	task.spawn(function()
		while not fini and perso.Parent and r.Parent and (r.Position - depart).Magnitude < 2.5 do
			task.wait(0.15)
		end
		arreter()
	end)
end
-- Des étoiles au-dessus de la tête tant qu'on est étourdi
function Costume.etoiles(perso, duree)
	local tete = perso:FindFirstChild("Head")
	if not tete then
		return
	end
	local b, t = Instance.new("BillboardGui"), Instance.new("TextLabel")
	b.Name, b.Size, b.StudsOffsetWorldSpace, b.AlwaysOnTop, b.MaxDistance = "Etoiles", UDim2.fromScale(2.4, 2.4), Vector3.new(0, 1.8, 0), true, 160
	t.Size, t.BackgroundTransparency, t.TextScaled, t.Text = UDim2.fromScale(1, 1), 1, true, "✦"
	t.TextColor3 = rgb(255, 226, 160)
	t.Parent = b
	b.Adornee = tete
	b.Parent = perso
	task.delay(duree, function()
		b:Destroy()
	end)
end
-- Le voile d'ombre : presque transparent, puis tout redevient comme avant
function Costume.fantome(perso, duree)
	local avant = {}
	for _, o in perso:GetDescendants() do
		if (o:IsA("BasePart") or o:IsA("Decal")) and o.Transparency < 0.88 then
			avant[o] = o.Transparency
			o.Transparency = 0.88
		end
	end
	task.delay(duree, function()
		for o, v in avant do
			o.Transparency = v
		end
	end)
end
-- Une bulle bleue pendant que le bouclier protège
function Costume.bulle(perso, duree)
	local f = Instance.new("ForceField")
	f.Name = "Bulle"
	f.Parent = perso
	task.delay(duree, function()
		f:Destroy()
	end)
end

function Costume.chasseur(perso)
	Costume.enlever(perso)
	local tete = perso:FindFirstChild("Head")
	if not tete then
		return
	end
	local tenue = Instance.new("Model")
	tenue.Name = "Tenue"
	local function piece(taille, cf, couleur, forme)
		local p = Instance.new("Part")
		p.Size, p.Color, p.Material, p.Shape = taille, couleur, Enum.Material.SmoothPlastic, forme or Enum.PartType.Block
		p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
		p.CFrame = tete.CFrame * cf
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = tete, p
		w.Parent = p
		p.Parent = tenue
	end
	-- Couronne de fer noir à cornes, braises rouges aux pointes
	local fer, acier, braise = rgb(28, 30, 38), rgb(58, 62, 76), rgb(255, 64, 48)
	local tour = CFrame.Angles(0, 0, math.pi / 2)
	piece(Vector3.new(0.34, 1.52, 1.52), CFrame.new(0, 0.36, 0) * tour, fer, Enum.PartType.Cylinder)
	piece(Vector3.new(0.1, 1.6, 1.6), CFrame.new(0, 0.5, 0) * tour, acier, Enum.PartType.Cylinder)
	piece(Vector3.new(0.26, 0.26, 0.12), CFrame.new(0, 0.38, -0.78) * CFrame.Angles(0, 0, math.pi / 4), braise)
	for k = 0, 6 do -- pointes de la couronne
		local a = k * 2 * math.pi / 7
		piece(Vector3.new(0.2, 0.5 + (if k == 0 then 0.24 else 0), 0.12), CFrame.Angles(0, a, 0) * CFrame.new(0, 0.78, -0.68) * CFrame.Angles(0.16, 0, 0), acier)
	end
	for s = -1, 1, 2 do -- deux cornes qui s'écartent puis remontent
		local bout = CFrame.new(s * 0.66, 0.42, 0) * CFrame.Angles(0, 0, -s * 1.35)
		for q = 0, 5 do
			local l, e = 0.42 - q * 0.02, 0.36 - q * 0.055
			piece(Vector3.new(e, l + 0.08, e), bout * CFrame.new(0, l / 2, 0), if q == 5 then braise else fer:Lerp(acier, q / 5))
			bout *= CFrame.new(0, l, 0) * CFrame.Angles(0, 0, s * 0.27)
		end
	end
	local affiche = Instance.new("BillboardGui")
	affiche.Name = "Main"
	affiche.Size, affiche.StudsOffsetWorldSpace, affiche.AlwaysOnTop, affiche.MaxDistance = UDim2.fromScale(1.5, 1.5), Vector3.new(0, 3.4, 0), true, 220
	affiche.Adornee = tete
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency, t.TextScaled, t.Text = UDim2.fromScale(1, 1), 1, true, "▼"
	t.TextColor3 = braise
	t.Parent = affiche
	affiche.Parent = tenue
	tenue.Parent = perso
	Costume.equiper(perso)
	local c = Instance.new("Highlight")
	c.Name = "Contour"
	c.FillColor, c.FillTransparency = ROSE, 0.82
	c.OutlineColor, c.OutlineTransparency = rgb(255, 84, 64), 0.1
	c.DepthMode = Enum.HighlightDepthMode.Occluded
	c.Parent = perso
end

-- "Heros" : cape et contour doré ; "Poulet" : crête, bec et queue de plumes
function Costume.deguiser(perso, choix)
	Costume.allure(perso, choix)
	Costume.enlever(perso)
	local tete, corps = perso:FindFirstChild("Head"), perso:FindFirstChild("UpperTorso") or perso:FindFirstChild("HumanoidRootPart")
	if not tete or not corps then
		return
	end
	local m = Instance.new("Model")
	m.Name = "Deguisement"
	local function piece(sur, taille, cf, couleur, forme)
		local p = Instance.new("Part")
		p.Size, p.Color, p.Material, p.Shape = taille, couleur, Enum.Material.SmoothPlastic, forme or Enum.PartType.Block
		p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
		p.CFrame = sur.CFrame * cf
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = sur, p
		w.Parent = p
		p.Parent = m
	end
	local boule = Enum.PartType.Ball
	local pose = true -- le vrai costume du catalogue ; à défaut, quelques pièces simples
	for _, a in Config.Deguisements[choix] do
		pose = Articles.poser(perso, a.image, "Deguise_" .. a.image) and pose
	end
	if pose then
		m.Name = "Deguisement"
	elseif choix == "Heros" then
		piece(corps, Vector3.new(2, 0.4, 1.3), CFrame.new(0, 0.75, 0.1), rgb(255, 206, 70))
		piece(corps, Vector3.new(2, 3.2, 0.12), CFrame.new(0, -0.75, 0.95) * CFrame.Angles(-0.2, 0, 0), rgb(222, 36, 48))
	else
		for k = -1, 1 do
			piece(tete, Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, 0.8 - math.abs(k) * 0.08, k * 0.36), rgb(230, 40, 44), boule)
			piece(corps, Vector3.new(0.3, 1.5, 0.5), CFrame.new(k * 0.35, 0, 0.9) * CFrame.Angles(0.7, 0, -k * 0.4), rgb(255, 255, 255))
		end
		piece(tete, Vector3.new(0.5, 0.25, 0.6), CFrame.new(0, -0.05, -0.75), rgb(255, 150, 30))
		piece(tete, Vector3.new(0.3, 0.45, 0.2), CFrame.new(0, -0.35, -0.66), rgb(230, 40, 44), boule)
	end
	if choix == "Heros" then
		local c = Instance.new("Highlight")
		c.Name = "Contour"
		c.FillTransparency, c.OutlineColor, c.DepthMode = 1, rgb(255, 214, 60), Enum.HighlightDepthMode.Occluded
		c.Parent = perso
	end
	m.Parent = perso
	Costume.equiper(perso)
end

function Costume.trainee(perso, id)
	local r = perso:FindFirstChild("HumanoidRootPart")
	if not r then
		return
	end
	for _, nom in { "Trainee", "TraineeHaut", "TraineeBas" } do
		local o = r:FindFirstChild(nom)
		if o then
			o:Destroy()
		end
	end
	for _, t in Config.Trainees do
		if t.id == id then
			local function attache(nom, y)
				local a = Instance.new("Attachment")
				a.Name, a.CFrame = nom, CFrame.new(0, y, 0.4)
				a.Parent = r
				return a
			end
			local points = {}
			for i, c in t.couleurs do
				table.insert(points, ColorSequenceKeypoint.new((i - 1) / (#t.couleurs - 1), c))
			end
			local tr = Instance.new("Trail")
			tr.Name = "Trainee"
			tr.Attachment0, tr.Attachment1 = attache("TraineeHaut", 1), attache("TraineeBas", -1.4)
			tr.Color = ColorSequence.new(points)
			tr.Transparency = NumberSequence.new(0.15, 1)
			tr.Lifetime, tr.LightEmission = 0.7, 0.8
			tr.Parent = r
		end
	end
end
return Costume
