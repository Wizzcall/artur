-- La grande roue : huit parts de couleur, un anneau d'ampoules et un axe. Sert au lobby et à l'écran de la roue.
local Config = require(script.Parent:WaitForChild("Config"))
local Roue = {}
local V, A, PI = Vector3.new, CFrame.Angles, math.pi

-- Disque de rayon `r` dans le plan XY de `cf`, vu depuis -Z ; la part 1 est en haut, les suivantes dans le sens des aiguilles
function Roue.batir(cf, r)
	local m = Instance.new("Model")
	m.Name = "Disque"
	local function piece(classe, forme, taille, c, couleur, neon)
		local p = Instance.new(classe)
		if forme then
			p.Shape = forme
		end
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Size, p.CFrame, p.Color, p.Material = taille, cf * c, couleur, if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Parent = m
		return p
	end
	local face = A(0, PI / 2, 0)
	local cyl = Enum.PartType.Cylinder
	piece("Part", cyl, V(r * 0.05, r * 2.12, r * 2.12), CFrame.new(0, 0, r * 0.06) * face, Color3.fromRGB(28, 24, 44))
	m.PrimaryPart = piece("Part", cyl, V(r * 0.09, r * 2.02, r * 2.02), CFrame.new(0, 0, r * 0.06) * face, Color3.fromRGB(70, 62, 100))
	local n = #Config.Roue
	local pas = 2 * PI / n / 3 -- chaque part : trois triangles, pour arrondir le bord
	for i, lot in Config.Roue do
		for k = -1, 1 do
			local a = (i - 1) * 2 * PI / n + k * pas
			local h, l = r * 0.97 * math.cos(pas / 2), 2 * r * 0.97 * math.sin(pas / 2)
			for s = -1, 1, 2 do -- la pointe au centre
				piece("WedgePart", nil, V(r * 0.08, h, l / 2), A(0, 0, a) * CFrame.new(s * l / 4, h / 2, 0) * A(0, 0, PI) * A(0, s * PI / 2, 0), lot.couleur, lot.neon)
			end
		end
		piece("Part", nil, V(r * 0.025, r * 0.96, r * 0.1), A(0, 0, (i - 0.5) * 2 * PI / n) * CFrame.new(0, r * 0.49, -0.01 * r), Color3.fromRGB(20, 18, 34))
	end
	for k = 0, 23 do
		piece("Part", Enum.PartType.Ball, V(r, r, r) * 0.085, A(0, 0, k * PI / 12) * CFrame.new(0, r * 1.01, -r * 0.03), if k % 2 == 0 then Color3.fromRGB(255, 214, 90) else Color3.fromRGB(255, 255, 255), true)
	end
	piece("Part", cyl, V(r * 0.2, r * 0.42, r * 0.42), face, Color3.fromRGB(28, 24, 44))
	piece("Part", cyl, V(r * 0.24, r * 0.32, r * 0.32), face, Color3.fromRGB(255, 200, 74))
	piece("Part", cyl, V(r * 0.28, r * 0.2, r * 0.2), face, Color3.fromRGB(28, 24, 44))
	return m
end
return Roue
