-- Le terrain : pelouse, lignes, buts, bancs, panneaux. Les tribunes sont construites par chaque téléphone (client/Tribunes).
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Images = require(Shared:WaitForChild("Images"))
local L, W, B, S = Config.DemiLongueur, Config.DemiLargeur, Config.But, Config.Surface
local V, A, M, rgb = Vector3.new, CFrame.Angles, Enum.Material, Color3.fromRGB
local BLANC = rgb(236, 238, 240)
local Stade = {}
local monde
local function piece(taille, cf, couleur, matiere, props, parent)
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color, p.Material = taille, cf, couleur, matiere or M.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for cle, v in props or {} do
		p[cle] = v
	end
	p.Parent = parent or monde
	return p
end
local function texture(p, face, image, u, v, props)
	local t = Instance.new("Texture")
	t.Face, t.Texture, t.StudsPerTileU, t.StudsPerTileV = face, "rbxassetid://" .. image, u, v
	for cle, x in props or {} do
		t[cle] = x
	end
	t.Parent = p
	return t
end

------------------------------------------------ pelouse et lignes
local function pelouse()
	piece(V(2 * W + 60, 4, 2 * L + 70), CFrame.new(0, -2.06, 0), rgb(38, 44, 52), M.Asphalt, { CanCollide = true, Name = "Sol" })
	local n = 20
	local pas = 2 * L / n
	for i = -1, n do -- bandes de tonte
		piece(V(2 * W + 18, 0.1, pas), CFrame.new(0, -0.05, -L + (i + 0.5) * pas), rgb(172, 180, 168), M.Grass, { CanCollide = true, Name = "Pelouse", MaterialVariant = "PelouseClaire" })
	end
	local function ligne(x, z, l, p)
		piece(V(l, 0.04, p), CFrame.new(x, 0.02, z), BLANC, nil, { CastShadow = false, Name = "Ligne" })
	end
	local e = 0.45
	ligne(0, 0, 2 * W, e)
	for s = -1, 1, 2 do
		ligne(W * s, 0, e, 2 * L)
		ligne(0, L * s, 2 * W + e, e)
		local function boite(demi, prof)
			ligne(0, (L - prof) * s, 2 * demi, e)
			ligne(demi, (L - prof / 2) * s, e, prof)
			ligne(-demi, (L - prof / 2) * s, e, prof)
		end
		boite(S.demi, S.profondeur)
		boite(S.petite, S.petiteProf)
	end
	local function arc(cx, cz, r, a1, a2, pts)
		for i = 0, pts - 1 do
			local a = a1 + (a2 - a1) * (i + 0.5) / pts
			local long = r * math.abs(a2 - a1) / pts + 0.12
			piece(V(long, 0.04, e), CFrame.new(cx + math.cos(a) * r, 0.02, cz + math.sin(a) * r) * A(0, -a + math.pi / 2, 0), BLANC, nil, { CastShadow = false, Name = "Ligne" })
		end
	end
	arc(0, 0, S.rond, 0, math.pi * 2, 64)
	local function point(z)
		piece(V(0.04, 1.5, 1.5), CFrame.new(0, 0.03, z) * A(0, 0, math.pi / 2), BLANC, nil, { Shape = Enum.PartType.Cylinder, CastShadow = false, Name = "Ligne" })
	end
	point(0)
	for s = -1, 1, 2 do
		point((L - Config.Penalty) * s)
		local r = S.rond
		local a = math.asin((S.profondeur - Config.Penalty) / r)
		arc(0, (L - Config.Penalty) * s, r, if s > 0 then -math.pi + a else a, if s > 0 then -a else math.pi - a, 18)
		for x = -1, 1, 2 do
			local base = math.atan2(-s, -x)
			arc(W * x, L * s, 3.4, base - math.pi / 4, base + math.pi / 4, 6)
			piece(V(0.18, 5.4, 0.18), CFrame.new(W * x, 2.7, L * s), rgb(240, 240, 240))
			piece(V(0.06, 1.1, 1.7), CFrame.new(W * x, 4.8, L * s - 0.9 * s), rgb(255, 60, 50), M.Fabric)
		end
	end
	-- Limites invisibles, un peu plus loin que les panneaux
	for s = -1, 1, 2 do
		piece(V(2, 60, 2 * L + 60), CFrame.new((W + 11.5) * s, 30, 0), BLANC, nil, { Transparency = 1, CanCollide = true, CastShadow = false, Name = "Limite" })
		piece(V(2 * W + 40, 60, 2), CFrame.new(0, 30, (L + 17.5) * s), BLANC, nil, { Transparency = 1, CanCollide = true, CastShadow = false, Name = "Limite" })
	end
end
local function buts()
	for s = -1, 1, 2 do
		local g = Instance.new("Model")
		g.Name = "But" .. (if s > 0 then "Nord" else "Sud")
		g.Parent = monde
		local function tube(a, b, d, c)
			local v = b - a
			piece(V(v.Magnitude, d, d), CFrame.lookAt((a + b) / 2, b) * A(0, math.pi / 2, 0), c or BLANC, nil, { Shape = Enum.PartType.Cylinder, Reflectance = 0.06, Name = "Poteau" }, g)
		end
		local z, h, x, f = L * s, B.hauteur, B.demi, B.fond
		tube(V(-x, 0, z), V(-x, h + 0.4, z), 0.8)
		tube(V(x, 0, z), V(x, h + 0.4, z), 0.8)
		tube(V(-x, h, z), V(x, h, z), 0.8)
		local haut, bas = z + s * (f - h * 0.35), z + s * f
		for _, c in { -x, x } do
			tube(V(c, h, z), V(c, h, haut), 0.25, rgb(190, 196, 206))
			tube(V(c, h, haut), V(c, 0, bas), 0.25, rgb(190, 196, 206))
			tube(V(c, 0, z), V(c, 0.1, bas), 0.25, rgb(190, 196, 206))
		end
		tube(V(-x, 0.1, bas), V(x, 0.1, bas), 0.25, rgb(190, 196, 206))
		local function filet(taille, cf, faces)
			local p = piece(taille, cf, BLANC, nil, { Transparency = 1, CastShadow = false, Name = "Filet" }, g)
			for _, face in faces do
				texture(p, face, Images.Filet, 6, 6, { Transparency = 0.1 })
			end
		end
		local FA, BA, LE, RI, TO, BO = Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Top, Enum.NormalId.Bottom
		local pente = V(0, h, haut) - V(0, 0, bas)
		filet(V(2 * x, pente.Magnitude, 0.05), CFrame.fromMatrix(V(0, h / 2, (haut + bas) / 2), V(1, 0, 0), pente.Unit), { FA, BA })
		for _, c in { -x, x } do
			filet(V(0.05, h, f - 1.6), CFrame.new(c, h / 2, z + s * (f - 1.6) / 2), { LE, RI })
		end
		filet(V(2 * x, 0.05, f - h * 0.35), CFrame.new(0, h, z + s * (f - h * 0.35) / 2), { TO, BO })
	end
end

local function abords()
	-- Panneaux publicitaires bas : l'image défile sur chaque téléphone
	local function panneaux(cf, long, trou)
		local n = math.floor(long / 24.2)
		for k = 1, n do
			local x = (k - (n + 1) / 2) * 24.2
			if trou and math.abs(x) < trou then
				continue
			end
			local p = piece(V(24, 3, 0.5), cf * CFrame.new(x, 1.5, 0), rgb(10, 12, 20), nil, { Name = "Pub" })
			p:SetAttribute("Rang", k)
			local g = Instance.new("SurfaceGui")
			g.Face, g.CanvasSize, g.LightInfluence, g.Brightness, g.MaxDistance = Enum.NormalId.Front, Vector2.new(1024, 128), 0.25, 1.1, 700
			g.Parent = p
			local i = Instance.new("ImageLabel")
			i.Name, i.Size, i.BackgroundTransparency, i.Image = "Image", UDim2.fromScale(1, 1), 1, "rbxassetid://" .. Images.Pub
			i.ImageRectSize, i.ImageRectOffset = Vector2.new(1024, 128), Vector2.new(0, (k % 8) * 128)
			i.Parent = g
		end
	end
	panneaux(CFrame.lookAt(V(W + 12.6, 0, 0), V(0, 0, 0)), 2 * L + 34)
	panneaux(CFrame.lookAt(V(-W - 12.6, 0, 0), V(0, 0, 0)), 2 * L + 34, 78)
	for s = -1, 1, 2 do
		panneaux(CFrame.lookAt(V(0, 0, (L + 18.6) * s), V(0, 0, 0)), 2 * W + 26)
	end
	-- Bancs de touche : coque arrondie, sièges, zone technique, entraîneur
	for s = -1, 1, 2 do
		local cf = CFrame.lookAt(V(-W - 15, 0, 46 * s), V(0, 0, 46 * s))
		local siege = if s == 1 then rgb(226, 230, 238) else rgb(232, 186, 40)
		piece(V(34, 0.5, 6), cf * CFrame.new(0, 0.25, 0), rgb(44, 50, 64), M.Concrete, { Name = "Banc" })
		for k = 0, 4 do -- toit courbe en cinq plaques
			local a = math.rad(8 + k * 22)
			piece(V(34, 0.2, 2.2), cf * CFrame.new(0, 2.6 + math.sin(a) * 3.9, 2.9 - (1 - math.cos(a)) * 4.6) * A(a - math.pi / 2, 0, 0), rgb(170, 206, 232), M.Glass, { Transparency = 0.5, Name = "Banc" })
		end
		for _, x in { -17, 17 } do
			piece(V(0.3, 6.4, 5.4), cf * CFrame.new(x, 3.4, 0.6), rgb(30, 36, 52), M.Metal, { Name = "Banc" })
		end
		for k = -5, 5 do
			piece(V(2.4, 0.7, 2), cf * CFrame.new(k * 2.9, 1.7, 0.9), siege, M.Leather, { Name = "Banc" })
			piece(V(2.4, 3.2, 0.6), cf * CFrame.new(k * 2.9, 3.2, 2) * A(0.14, 0, 0), siege, M.Leather, { Name = "Banc" })
		end
		for k = -7, 7 do -- pointillés de la zone technique
			piece(V(1.6, 0.04, 0.4), cf * CFrame.new(k * 2.8, 0.03, -9.4), BLANC, nil, { CastShadow = false, Name = "Ligne" })
		end
		for _, x in { -20.4, 20.4 } do
			for k = 0, 2 do
				piece(V(0.4, 0.04, 1.6), cf * CFrame.new(x, 0.03, -8 + k * 2.8), BLANC, nil, { CastShadow = false, Name = "Ligne" })
			end
		end
	end
	-- Tunnel des joueurs, au milieu
	local cf = CFrame.lookAt(V(-W - 13, 0, 0), V(0, 0, 0))
	for _, x in { -7.5, 7.5 } do
		piece(V(0.7, 9, 34), cf * CFrame.new(x, 4.5, 17), rgb(226, 230, 238), M.SmoothPlastic, { Name = "Tunnel" })
		for k = 0, 9 do
			piece(V(0.3, 7.4, 0.5), cf * CFrame.new(x * 0.945, 4.6, 1.5 + k * 3.4), rgb(176, 136, 92), M.Wood, { Name = "Tunnel" })
		end
	end
	piece(V(15.7, 0.7, 34), cf * CFrame.new(0, 9.2, 17), rgb(28, 34, 58), M.Metal, { Name = "Tunnel" })
	piece(V(15.7, 9, 0.6), cf * CFrame.new(0, 4.5, 34), rgb(20, 24, 40), nil, { Name = "Tunnel" })
	piece(V(15, 0.12, 40), cf * CFrame.new(0, 0.04, 14), rgb(196, 200, 208), M.Marble, { CastShadow = false, Name = "Tunnel" })
	for k = 0, 3 do
		piece(V(9, 0.12, 0.7), cf * CFrame.new(0, 8.75, 4 + k * 8), rgb(246, 250, 255), M.Neon, { CastShadow = false, Name = "Tunnel" })
	end
end

function Stade.construire()
	monde = Instance.new("Model")
	monde.Name = "Stade"
	pelouse()
	buts()
	abords()
	monde.Parent = workspace
	-- Plein jour : le ciel bleu de Roblox et quelques nuages
	local ciel = Instance.new("Sky")
	ciel.CelestialBodiesShown, ciel.StarCount = false, 0
	ciel.Parent = game:GetService("Lighting")
	pcall(function()
		local n = Instance.new("Clouds")
		n.Cover, n.Density, n.Color = 0.46, 0.35, rgb(255, 255, 255)
		n.Parent = workspace.Terrain
	end)
	return monde
end
return Stade
