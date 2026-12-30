-- La tenue de celui qui attrape (chapeau pointu, main au-dessus de la tête), le déguisement de héros ou de poulet, et les traînées.
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Chapeaux = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Chapeaux"))
local Costume = {}
local rgb = Color3.fromRGB
local ROSE = rgb(240, 44, 128)

function Costume.enlever(perso)
	for _, nom in { "Tenue", "Contour", "Deguisement" } do
		local m = perso:FindFirstChild(nom)
		if m then
			m:Destroy()
		end
	end
	Costume.chapeau(perso, perso:GetAttribute("Chapeau"))
end
-- Chapeau acheté : il cède la place au chapeau pointu et à la crête, puis revient
function Costume.chapeau(perso, id)
	local ancien = perso:FindFirstChild("Chapeau")
	if ancien then
		ancien:Destroy()
	end
	perso:SetAttribute("Chapeau", id or "")
	local tete = perso:FindFirstChild("Head")
	if not tete or perso:FindFirstChild("Tenue") or perso:FindFirstChild("Deguisement") then
		return
	end
	local m = Instance.new("Model")
	m.Name = "Chapeau"
	if Chapeaux.batir(id, tete.CFrame, m) > 0 then
		for _, p in m:GetChildren() do
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = tete, p
			w.Parent = p
		end
		m.Parent = perso
	end
end
local function sansChapeau(perso)
	local c = perso:FindFirstChild("Chapeau")
	if c then
		c:Destroy()
	end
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
	-- Chapeau pointu de fête
	local rose, dore = rgb(240, 44, 128), rgb(255, 206, 70)
	for k = 0, 6 do
		piece(Vector3.new(0.3, 1.35 - k * 0.18, 1.35 - k * 0.18), CFrame.new(0, 0.7 + k * 0.29, 0) * CFrame.Angles(0, 0, math.pi / 2), if k % 2 == 0 then rose else dore, Enum.PartType.Cylinder)
	end
	piece(Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, 2.8, 0), rgb(255, 255, 255), Enum.PartType.Ball)
	local affiche = Instance.new("BillboardGui")
	affiche.Name = "Main"
	affiche.Size, affiche.StudsOffsetWorldSpace, affiche.AlwaysOnTop, affiche.MaxDistance = UDim2.fromScale(2.6, 2.6), Vector3.new(0, 3.4, 0), true, 220
	affiche.Adornee = tete
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency, t.TextScaled, t.Text = UDim2.fromScale(1, 1), 1, true, "✋"
	t.Parent = affiche
	affiche.Parent = tenue
	tenue.Parent = perso
	sansChapeau(perso)
	local c = Instance.new("Highlight")
	c.Name = "Contour"
	c.FillColor, c.FillTransparency = ROSE, 0.65
	c.OutlineColor, c.OutlineTransparency = rgb(255, 255, 255), 0
	c.DepthMode = Enum.HighlightDepthMode.Occluded
	c.Parent = perso
end

-- "Heros" : cape et contour doré ; "Poulet" : crête, bec et queue de plumes
function Costume.deguiser(perso, choix)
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
	if choix == "Heros" then
		piece(corps, Vector3.new(2, 0.4, 1.3), CFrame.new(0, 0.75, 0.1), rgb(255, 206, 70))
		piece(corps, Vector3.new(2, 3.2, 0.12), CFrame.new(0, -0.75, 0.95) * CFrame.Angles(-0.2, 0, 0), rgb(222, 36, 48))
		local c = Instance.new("Highlight")
		c.Name = "Contour"
		c.FillTransparency, c.OutlineColor, c.DepthMode = 1, rgb(255, 214, 60), Enum.HighlightDepthMode.Occluded
		c.Parent = perso
	else
		for k = -1, 1 do
			piece(tete, Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, 0.8 - math.abs(k) * 0.08, k * 0.36), rgb(230, 40, 44), boule)
			piece(corps, Vector3.new(0.3, 1.5, 0.5), CFrame.new(k * 0.35, 0, 0.9) * CFrame.Angles(0.7, 0, -k * 0.4), rgb(255, 255, 255))
		end
		sansChapeau(perso)
		piece(tete, Vector3.new(0.5, 0.25, 0.6), CFrame.new(0, -0.05, -0.75), rgb(255, 150, 30))
		piece(tete, Vector3.new(0.3, 0.45, 0.2), CFrame.new(0, -0.35, -0.66), rgb(230, 40, 44), boule)
	end
	m.Parent = perso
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
