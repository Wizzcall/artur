-- Les supporters en 3D : quatre groupes de six, chacun en deux pièces (« Gens » dessinés, « Couleurs » teintées au club).
-- Le serveur les charge et les remet droits ; chaque téléphone les recopie autour du terrain.
local RS = game:GetService("ReplicatedStorage")
local Images = require(script.Parent:WaitForChild("Images"))
local Foule = { Large = 11.5, Groupes = 4 }
function Foule.installer()
	local ok, asset = pcall(function()
		return game:GetService("InsertService"):LoadAsset(tonumber(Images.Fans3D))
	end)
	if not ok or not asset then
		warn("[Football] Supporters 3D indisponibles :", asset)
		return false
	end
	local l = {}
	for _, o in asset:GetDescendants() do
		if o:IsA("MeshPart") then
			l[o.Name] = o
		end
	end
	local o, x, y, z = l.RepereO, l.RepereX, l.RepereY, l.RepereZ
	if not (o and x and y and z) then
		warn("[Football] Supporters 3D : repères absents")
		return false
	end
	local p0 = o.CFrame.Position
	local ex, ey, ez = x.CFrame.Position - p0, y.CFrame.Position - p0, z.CFrame.Position - p0
	if ex.Magnitude < 0.001 or ex.Unit:Cross(ey.Unit):Dot(ez.Unit) < 0.98 then
		warn("[Football] Supporters 3D : repères faux")
		return false
	end
	local base, k = CFrame.fromMatrix(Vector3.zero, ex.Unit, ey.Unit, ez.Unit):Inverse(), ex.Magnitude / 12
	local dossier = Instance.new("Folder")
	dossier.Name = "Foule"
	for g = 0, Foule.Groupes - 1 do
		for _, nom in { "Gens", "Couleurs" } do
			local s = l[nom .. g]
			if not s then
				warn("[Football] Supporters 3D : il manque", nom .. g)
				return false
			end
			local p = s:Clone()
			p:ClearAllChildren()
			p.Name, p.Size = nom .. g, s.Size / k
			p.CFrame = CFrame.new(base * (s.CFrame.Position - p0) / k) * (base * s.CFrame.Rotation)
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
			p.Material, p.Color = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1)
			p.TextureID = if nom == "Gens" then "rbxassetid://" .. Images.Fans else ""
			p.Parent = dossier
		end
	end
	asset:Destroy()
	dossier.Parent = RS
	return true
end
return Foule
