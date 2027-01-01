-- Les joueurs : corps, maillots, numéros. Les robots complètent les équipes.
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Images = require(Shared:WaitForChild("Images"))
local Corps = require(Shared:WaitForChild("Corps"))
local Clubs = require(Shared:WaitForChild("Clubs"))
local Profil = require(Shared:WaitForChild("Profil"))
local Equipes = {}
local rgb = Color3.fromRGB

pcall(function()
	PhysicsService:RegisterCollisionGroup("Joueurs")
	PhysicsService:CollisionGroupSetCollidable("Joueurs", "Joueurs", false) -- on ne se bloque pas les uns les autres
end)

local NOMS = Config.Noms
local TEINTS = { rgb(240, 200, 164), rgb(214, 162, 120), rgb(150, 100, 70), rgb(102, 68, 50), rgb(226, 180, 138) }
local CHEVEUX = { 62234425, 376548738, 7193419595, 9244010432, 9244060144, 9244097555, 9244150641, 9244033194, 7193451306, 376527350, 7193448258, 9243976603 }

-- Corps d'athlète, le même pour tous : personne n'est avantagé par son avatar
local function athlete(d)
	d.Torso, d.LeftArm, d.RightArm, d.LeftLeg, d.RightLeg = 86500008, 86500054, 86500036, 86500064, 86500078
	d.HeightScale, d.WidthScale, d.DepthScale, d.HeadScale, d.BodyTypeScale, d.ProportionScale = 1.05, 0.92, 0.95, 1, 0.35, 0
	d.Shirt, d.Pants, d.GraphicTShirt = 0, 0, 0
	d.BackAccessory, d.FrontAccessory, d.ShouldersAccessory, d.WaistAccessory, d.NeckAccessory, d.HatAccessory = "", "", "", "", "", ""
end

function Equipes.robot(i)
	local d = Instance.new("HumanoidDescription")
	athlete(d)
	local teint = TEINTS[i * 3 % #TEINTS + 1]
	d.HeadColor, d.LeftArmColor, d.RightArmColor, d.TorsoColor, d.LeftLegColor, d.RightLegColor = teint, teint, teint, teint, teint, teint
	d.HairAccessory = tostring(CHEVEUX[(i - 1) % #CHEVEUX + 1])
	if Corps.pret() then
		d.HairAccessory = ""
	end
	local ok, m
	for essai = 1, 2 do
		ok, m = pcall(function()
			return Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15)
		end)
		if ok and m then
			break
		end
		d.HairAccessory = ""
	end
	if not ok or not m then
		warn("[Football] Robot impossible :", m)
		return nil
	end
	m.Name = NOMS[(i - 1) % #NOMS + 1]
	m:SetAttribute("Robot", true)
	local h = m:FindFirstChildOfClass("Humanoid")
	h.DisplayName = m.Name
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local animer = m:FindFirstChild("Animate")
	if animer then
		animer:Destroy()
	end
	m.Parent = workspace
	pcall(function()
		if Corps.pret() then
			return -- chaque téléphone anime les corps lui-même (Allure, Gestes)
		end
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
			if v > 1 then
				if not course.IsPlaying then
					course:Play(0.15)
				end
				course:AdjustSpeed(math.max(0.55, v / 19))
			else
				course:Stop(0.2)
			end
		end)
	end)
	pcall(function()
		m.HumanoidRootPart:SetNetworkOwner(nil)
	end)
	return m
end

-- L'arbitre : même corps que les joueurs, tenue à part, carton à la main quand il faut
function Equipes.arbitre(couleurs)
	local m = if Corps.pret() then Equipes.robot(25) else nil
	if not m then
		return nil
	end
	m.Name = "Arbitre"
	Equipes.tenueArbitre(m, couleurs)
	local h = m:FindFirstChildOfClass("Humanoid")
	h.DisplayName = ""
	for _, o in m:GetDescendants() do
		if o:IsA("BasePart") then
			pcall(function()
				o.CollisionGroup = "Joueurs"
			end)
		end
	end
	return m
end
function Equipes.marquerArbitre(m, nom)
	m:SetAttribute("Arbitre", true)
	m:SetAttribute("Affiche", nom)
	for _, o in m:GetDescendants() do
		if o:IsA("BasePart") then
			pcall(function()
				o.CollisionGroup = "Joueurs"
			end)
		end
	end
	local h = m:FindFirstChildOfClass("Humanoid")
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	h.UseJumpPower, h.JumpPower = true, 0
end
function Equipes.tenueArbitre(m, couleurs)
	if Corps.pret() then
		Corps.vetir(m, { kit = Clubs.contraste(Clubs.Arbitres, couleurs), tete = 3, crampon = "Origine" })
	end
end
function Equipes.carton(m, couleur)
	local main = m:FindFirstChild("RightHand")
	local avant = m:FindFirstChild("Carton")
	if avant then
		avant:Destroy()
	end
	if not main or not couleur then
		return
	end
	local c = Instance.new("Part")
	c.Name, c.Size, c.Color, c.Material = "Carton", Vector3.new(0.34, 0.5, 0.03), if couleur == "Rouge" then rgb(214, 20, 32) else rgb(250, 210, 10), Enum.Material.SmoothPlastic
	c.CanCollide, c.CanTouch, c.CanQuery, c.Massless = false, false, false, true
	c.CFrame = main.CFrame * CFrame.new(0, -0.45, -0.1)
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0, w.Parent = main, c, CFrame.new(0, -0.45, -0.1), c
	c.Parent = m
end

-- Drapeau du juge de touche
function Equipes.drapeau(m, couleur)
	local main = m:FindFirstChild("RightHand")
	if not main then
		return
	end
	for _, x in { { Vector3.new(0.07, 2.1, 0.07), CFrame.new(0, -0.9, -0.1), rgb(235, 235, 235) }, { Vector3.new(0.04, 0.8, 1), CFrame.new(0, -1.5, -0.65), couleur } } do
		local p = Instance.new("Part")
		p.Name, p.Size, p.Color, p.Material = "Drapeau", x[1], x[3], Enum.Material.SmoothPlastic
		p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
		p.CFrame = main.CFrame * x[2]
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0, w.Parent = main, p, x[2], p
		p.Parent = m
	end
end
-- Ceux du bord : entraîneur debout, remplaçants assis. Ils ne bougent pas, donc ne coûtent presque rien.
function Equipes.asseoir(m)
	if m:GetAttribute("Assis") then
		return
	end
	m:SetAttribute("Assis", true)
	for _, x in { { "LeftUpperLeg", "LeftHip", 84 }, { "RightUpperLeg", "RightHip", 84 }, { "LeftLowerLeg", "LeftKnee", -84 }, { "RightLowerLeg", "RightKnee", -84 }, { "LeftUpperArm", "LeftShoulder", 34 }, { "RightUpperArm", "RightShoulder", 34 }, { "LeftLowerArm", "LeftElbow", 34 }, { "RightLowerArm", "RightElbow", 34 } } do
		local p = m:FindFirstChild(x[1])
		local j = p and p:FindFirstChild(x[2])
		if j and j:IsA("Motor6D") then
			j.C0 *= CFrame.Angles(math.rad(x[3]), 0, 0)
		elseif j and j:IsA("AnimationConstraint") and j.Attachment0 then
			j.Attachment0.CFrame *= CFrame.Angles(math.rad(x[3]), 0, 0)
		end
	end
end
function Equipes.bord(i, nom)
	local m = if Corps.pret() then Equipes.robot(i) else nil
	if not m then
		return nil
	end
	m.Name = nom
	m:SetAttribute("Bord", true)
	m:FindFirstChildOfClass("Humanoid").DisplayName = ""
	m.HumanoidRootPart.Anchored = true
	return m
end

-- Met l'avatar d'une vraie personne en tenue : sa tête et ses cheveux, le corps de tout le monde
function Equipes.normaliser(perso)
	local h = perso:FindFirstChildOfClass("Humanoid")
	if not h or perso:GetAttribute("Normal") then
		return
	end
	perso:SetAttribute("Normal", true)
	if Corps.pret() then
		return -- le corps 3D remplace tout
	end
	local ok, err = pcall(function()
		local d = h:GetAppliedDescription()
		athlete(d)
		local garde = {}
		for _, a in d:GetAccessories(false) do
			if not a.IsLayered and (a.AccessoryType == Enum.AccessoryType.Hair or a.AccessoryType == Enum.AccessoryType.Face) then
				table.insert(garde, a)
			end
		end
		d:SetAccessories(garde, true)
		h:ApplyDescription(d)
	end)
	if not ok then
		warn("[Football] Tenue simplifiée :", err)
	end
end

local function peindrePieds(perso, couleur)
	for _, n in { "LeftFoot", "RightFoot" } do
		local pied = perso:FindFirstChild(n)
		if pied then
			local ancien = pied:FindFirstChild("Crampon")
			if ancien then
				ancien:Destroy()
			end
			local c = Instance.new("Part")
			c.Name, c.Size, c.Color, c.Material = "Crampon", pied.Size * 1.06, couleur, Enum.Material.SmoothPlastic
			c.CanCollide, c.CanTouch, c.CanQuery, c.Massless = false, false, false, true
			c.CFrame = pied.CFrame
			local forme = Instance.new("SpecialMesh")
			forme.MeshType, forme.Scale = Enum.MeshType.Sphere, Vector3.new(1.05, 1.1, 1.12)
			forme.Parent = c
			local w = Instance.new("Weld")
			w.Part0, w.Part1, w.Parent = pied, c, c
			c.Parent = pied
		end
	end
end

-- Maillot, short, numéro dans le dos
local SECOURS = { { "Azur", rgb(28, 98, 232) }, { "Lava", rgb(222, 34, 40) }, { "Orion", rgb(244, 246, 250) }, { "Jade", rgb(16, 158, 92) }, { "Volt", rgb(252, 212, 24) }, { "Nuit", rgb(34, 26, 58) } }
local function marquer(p, perso)
	for _, o in perso:GetDescendants() do
		if o:IsA("BasePart") then
			pcall(function()
				o.CollisionGroup = "Joueurs"
			end)
		end
	end
	local h = perso:FindFirstChildOfClass("Humanoid")
	if h then
		h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		h.UseJumpPower, h.JumpPower = true, 0
	end
	perso:SetAttribute("Num", p.id)
	perso:SetAttribute("Eq", p.eq)
	perso:SetAttribute("Poste", p.poste)
	perso:SetAttribute("Affiche", p.nom)
end
local PAIRES = { "Origine", "Eclair", "Rayon", "Rose", "Menthe", "Carbone", "Ocean", "Origine", "Rubis" }
-- tenues : { nom de la tenue, sa couleur, tenue du gardien }
function Equipes.habiller(p, club, tenues)
	local perso = p.modele
	if Corps.pret() then
		local kit, couleur = if p.poste == 1 then tenues.gardien else tenues.kit, if p.poste == 1 then Clubs.Gardiens[tenues.gardien] else tenues.c1
		local clair = couleur.R * 0.3 + couleur.G * 0.59 + couleur.B * 0.11 > 0.56
		local sien = p.joueur and Profil.lire(p.joueur:GetAttribute("Profil")) or if p.joueur then Profil.Defaut else Profil.robot(p.id, p.poste)
		if Corps.vetir(perso, Profil.tenue(sien, {
			kit = kit,
			tete = if p.joueur then p.joueur.UserId % Corps.Tetes else (p.id * 3 + p.id // 6) % Corps.Tetes,
			crampon = if p.joueur then Config.article("Crampons", p.joueur:GetAttribute("Crampons")).id else PAIRES[p.id % #PAIRES + 1],
			numero = Config.Postes[p.poste].numero,
			encre = if clair then "n" else "b",
		})) then
			return marquer(p, perso)
		end
	end
	local tenue = if p.poste == 1 then "Gardien" else "Azur"
	if p.poste ~= 1 then
		local e = 9
		for _, x in SECOURS do
			if Clubs.ecart(x[2], club.c1) < e then
				tenue, e = x[1], Clubs.ecart(x[2], club.c1)
			end
		end
	end
	for _, classe in { "Shirt", "Pants", "ShirtGraphic" } do
		local v = perso:FindFirstChildOfClass(classe)
		if v then
			v:Destroy()
		end
	end
	local haut, bas = Instance.new("Shirt"), Instance.new("Pants")
	haut.ShirtTemplate, bas.PantsTemplate = "rbxassetid://" .. Images.Hauts[tenue], "rbxassetid://" .. Images.Bas[tenue]
	haut.Parent, bas.Parent = perso, perso
	for _, n in { "UpperTorso", "LowerTorso" } do -- sous le tissu : reste juste même si l'image tarde
		local t = perso:FindFirstChild(n)
		if t then
			t.Color = if p.poste == 1 then rgb(182, 240, 44) else club.c1
		end
	end
	peindrePieds(perso, rgb(24, 24, 28))
	local torse = perso:FindFirstChild("UpperTorso")
	if torse then
		local ancien = torse:FindFirstChild("Numero")
		if ancien then
			ancien:Destroy()
		end
		local dos = Instance.new("Part")
		dos.Name, dos.Size, dos.Transparency = "Numero", Vector3.new(torse.Size.X * 0.8, torse.Size.Y * 0.85, 0.05), 1
		dos.CanCollide, dos.CanTouch, dos.CanQuery, dos.Massless = false, false, false, true
		dos.CFrame = torse.CFrame * CFrame.new(0, 0, torse.Size.Z / 2 + 0.04)
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0, w.Parent = torse, dos, CFrame.new(0, 0, torse.Size.Z / 2 + 0.04), dos
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 60, 1, 170
		g.Parent = dos
		local encre = if p.poste == 1 then rgb(20, 24, 30) else club.c2
		local function texte(t, y, h)
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency, l.Position, l.Size = 1, UDim2.fromScale(0, y), UDim2.fromScale(1, h)
			l.Text, l.TextScaled, l.TextColor3 = t, true, encre
			l.FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
			l.Parent = g
		end
		texte(string.upper(string.sub(p.nom, 1, 12)), 0.02, 0.2)
		texte(tostring(Config.Postes[p.poste].numero), 0.2, 0.74)
		dos.Parent = torse
	end
	marquer(p, perso)
end
return Equipes
