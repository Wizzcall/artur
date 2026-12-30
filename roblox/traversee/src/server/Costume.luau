-- La tenue de celui qui attrape (casquette, bandeau de couleur, main au-dessus de la tête) et les traînées.
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Costume = {}
local rgb = Color3.fromRGB
local ORANGE = rgb(255, 112, 40)

function Costume.enlever(perso)
	for _, nom in { "Tenue", "Contour" } do
		local m = perso:FindFirstChild(nom)
		if m then
			m:Destroy()
		end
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
	local debout = CFrame.Angles(0, 0, math.pi / 2)
	piece(Vector3.new(0.55, 1.5, 1.5), CFrame.new(0, 0.62, 0) * debout, ORANGE, Enum.PartType.Cylinder)
	piece(Vector3.new(0.14, 1.56, 1.56), CFrame.new(0, 0.42, 0) * debout, rgb(255, 255, 255), Enum.PartType.Cylinder)
	piece(Vector3.new(1.3, 0.12, 0.9), CFrame.new(0, 0.42, -0.95) * CFrame.Angles(-0.12, 0, 0), ORANGE)
	piece(Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, 0.95, 0), rgb(255, 255, 255), Enum.PartType.Ball)
	local affiche = Instance.new("BillboardGui")
	affiche.Name = "Main"
	affiche.Size, affiche.StudsOffsetWorldSpace, affiche.AlwaysOnTop, affiche.MaxDistance = UDim2.fromScale(2.6, 2.6), Vector3.new(0, 3.4, 0), true, 220
	affiche.Adornee = tete
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency, t.TextScaled, t.Text = UDim2.fromScale(1, 1), 1, true, "✋"
	t.Parent = affiche
	affiche.Parent = tenue
	tenue.Parent = perso
	local c = Instance.new("Highlight")
	c.Name = "Contour"
	c.FillColor, c.FillTransparency = ORANGE, 0.65
	c.OutlineColor, c.OutlineTransparency = rgb(255, 255, 255), 0
	c.DepthMode = Enum.HighlightDepthMode.Occluded
	c.Parent = perso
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
