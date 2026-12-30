-- Les joueurs : corps, maillots, numéros. Les robots complètent les équipes.
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Images = require(Shared:WaitForChild("Images"))
local Equipes = {}
local rgb = Color3.fromRGB

pcall(function()
	PhysicsService:RegisterCollisionGroup("Joueurs")
	PhysicsService:CollisionGroupSetCollidable("Joueurs", "Joueurs", false) -- on ne se bloque pas les uns les autres
end)

local NOMS = { "Diallo", "Moretti", "Vasquez", "Lindqvist", "Okafor", "Petrov", "Silvano", "Kerr", "Yamada", "Bennani", "Costa", "Novak", "Traoré", "Keller", "Almeida", "Rossi", "Jensen", "Haddad", "Mendy", "Ferro" }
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
				course:AdjustSpeed(math.max(0.5, v / 21))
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

-- Met l'avatar d'une vraie personne en tenue : sa tête et ses cheveux, le corps de tout le monde
function Equipes.normaliser(perso)
	local h = perso:FindFirstChildOfClass("Humanoid")
	if not h or perso:GetAttribute("Normal") then
		return
	end
	perso:SetAttribute("Normal", true)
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
function Equipes.habiller(p, club)
	local perso = p.modele
	local tenue = if p.poste == 1 then "Gardien" else club.id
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
	peindrePieds(perso, if p.joueur then Config.article("Crampons", p.joueur:GetAttribute("Crampons")).c[1] else rgb(24, 24, 28))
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
return Equipes
