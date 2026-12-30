-- La transformation en lapin : masque cousu, oreilles, dents, silhouette rouge ; et les traînées.
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Costume = {}
local rgb = Color3.fromRGB
local POIL, CUIR = rgb(74, 68, 66), rgb(112, 92, 82)

local function piece(masque, tete, taille, cf, couleur, matiere, forme)
	local p = Instance.new("Part")
	p.Size, p.Color, p.Material = taille, couleur, matiere or Enum.Material.Fabric
	p.Shape = forme or Enum.PartType.Block
	p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
	p.CFrame = tete.CFrame * cf
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = tete, p
	w.Parent = p
	p.Parent = masque
	return p
end

function Costume.enlever(perso)
	for _, nom in { "Masque", "Contour" } do
		local m = perso:FindFirstChild(nom)
		if m then
			m:Destroy()
		end
	end
end

function Costume.lapin(perso)
	Costume.enlever(perso)
	local tete = perso:FindFirstChild("Head")
	if not tete then
		return
	end
	local masque = Instance.new("Model")
	masque.Name = "Masque"
	local boule = Enum.PartType.Ball
	piece(masque, tete, Vector3.new(2.1, 2.1, 2.1), CFrame.new(0, 0.1, 0), POIL, nil, boule)
	piece(masque, tete, Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, -0.25, -0.75), CUIR, nil, boule)
	piece(masque, tete, Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, 0.12, -1.3), rgb(40, 20, 22), nil, boule)
	piece(masque, tete, Vector3.new(0.95, 0.5, 0.2), CFrame.new(0, -0.55, -1.15), rgb(26, 6, 8))
	for i = -2, 2 do -- dents de travers
		piece(masque, tete, Vector3.new(0.14, 0.34 + (i % 2) * 0.12, 0.1), CFrame.new(i * 0.18, -0.46, -1.28) * CFrame.Angles(0, 0, i * 0.09), rgb(226, 206, 150), Enum.Material.SmoothPlastic)
	end
	for _, x in { -1, 1 } do
		piece(masque, tete, Vector3.new(0.52, 0.52, 0.52), CFrame.new(0.46 * x, 0.42, -0.78), rgb(14, 12, 14), Enum.Material.SmoothPlastic, boule)
		piece(masque, tete, Vector3.new(0.2, 0.2, 0.2), CFrame.new(0.46 * x, 0.42, -1), rgb(255, 40, 24), Enum.Material.Neon, boule)
		-- Une oreille droite, l'autre cassée
		local base = CFrame.new(0.5 * x, 0.95, 0.1) * CFrame.Angles(0.1, 0, -0.16 * x)
		piece(masque, tete, Vector3.new(0.55, 1.5, 0.28), base * CFrame.new(0, 0.7, 0), POIL)
		piece(masque, tete, Vector3.new(0.3, 1.1, 0.1), base * CFrame.new(0, 0.7, -0.13), rgb(120, 62, 62))
		piece(masque, tete, Vector3.new(0.5, 1.2, 0.26), base * CFrame.new(0, 1.4, 0) * CFrame.Angles(0, 0, if x > 0 then -1.5 else 0.05) * CFrame.new(0, 0.55, 0), POIL)
	end
	for i = 0, 3 do -- couture sur le front
		piece(masque, tete, Vector3.new(0.34, 0.06, 0.08), CFrame.new(0, 0.55 + i * 0.14, -0.96 + i * 0.09), rgb(20, 14, 14))
	end
	masque.Parent = perso
	local c = Instance.new("Highlight")
	c.Name = "Contour"
	c.FillColor, c.FillTransparency = rgb(60, 10, 10), 0.55
	c.OutlineColor, c.OutlineTransparency = rgb(255, 50, 36), 0.1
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
