-- Le stade : pelouse tondue, buts, bancs, deux anneaux de tribunes pleines, toit, écrans géants.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Images = require(Shared:WaitForChild("Images"))
local L, W, B, S = Config.DemiLongueur, Config.DemiLargeur, Config.But, Config.Surface
local V, A, M, rgb = Vector3.new, CFrame.Angles, Enum.Material, Color3.fromRGB
local BLANC = rgb(246, 248, 252)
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
	local n = 14
	local pas = 2 * L / n
	for i = -1, n do -- bandes de tonte
		local clair = i % 2 == 0
		local p = piece(V(2 * W + 18, 0.1, pas), CFrame.new(0, -0.05, -L + (i + 0.5) * pas), if clair then rgb(74, 142, 58) else rgb(56, 118, 48), M.Grass, { CanCollide = true, Name = "Pelouse" })
		texture(p, Enum.NormalId.Top, Images.Gazon, 26, 26, { Color3 = if clair then rgb(214, 214, 214) else rgb(170, 180, 172), Transparency = 0.12 })
	end
	local function ligne(x, z, l, p)
		piece(V(l, 0.04, p), CFrame.new(x, 0.02, z), BLANC, nil, { CastShadow = false, Name = "Ligne" })
	end
	local e = 0.55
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
		boite(21, 14)
	end
	local function arc(cx, cz, r, a1, a2, pts)
		for i = 0, pts - 1 do
			local a = a1 + (a2 - a1) * (i + 0.5) / pts
			local long = r * math.abs(a2 - a1) / pts + 0.12
			piece(V(long, 0.04, e), CFrame.new(cx + math.cos(a) * r, 0.02, cz + math.sin(a) * r) * A(0, -a + math.pi / 2, 0), BLANC, nil, { CastShadow = false, Name = "Ligne" })
		end
	end
	arc(0, 0, 22, 0, math.pi * 2, 56)
	local function point(z)
		piece(V(0.04, 1.5, 1.5), CFrame.new(0, 0.03, z) * A(0, 0, math.pi / 2), BLANC, nil, { Shape = Enum.PartType.Cylinder, CastShadow = false, Name = "Ligne" })
	end
	point(0)
	for s = -1, 1, 2 do
		point((L - Config.Penalty) * s)
		local r = 20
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

------------------------------------------------ tribunes : chaque rangée fait le tour complet, coins compris
local X0, Z0 = W + 22, L + 28
local function anneau(i, y, recul, prof, haut, couleur, public)
	local x, z = X0 + recul, Z0 + recul
	local dx, dz = X0 - 14, Z0 - 14 -- longueur droite, avant le coin
	local function cote(cf, long)
		piece(V(long, haut, prof + 0.4), cf * CFrame.new(0, y - haut / 2, prof / 2), couleur, M.Concrete, { CastShadow = false, Name = "Gradin" })
		if public then
			local q = piece(V(long, 4.3, 0.1), cf * CFrame.new(0, y + 2.1, prof * 0.45), BLANC, nil, { Transparency = 1, CastShadow = false, Name = "Public" })
			texture(q, Enum.NormalId.Front, if (i + math.floor(long)) % 2 == 0 then Images.Foule1 else Images.Foule2, 34.4, 4.3, { OffsetStudsU = (i * 13.7 + long) % 34 })
		end
	end
	-- Repère local : -Z vers le terrain
	for s = -1, 1, 2 do
		cote(CFrame.lookAt(V(x * s, 0, 0), V(0, 0, 0)), 2 * dz)
		cote(CFrame.lookAt(V(0, 0, z * s), V(0, 0, 0)), 2 * dx)
		for t = -1, 1, 2 do
			local a, b = V(x * s, 0, dz * t), V(dx * s, 0, z * t)
			local u = (b - a).Unit
			local n = V(-u.Z, 0, u.X)
			n *= if n:Dot(V(s, 0, t)) > 0 then -1 else 1
			local c = (a + b) / 2
			local long = (b - a).Magnitude
			piece(V(long + 2.4, haut, prof * 1.6), CFrame.lookAt(c, c + n) * CFrame.new(0, y - haut / 2 - 0.02, prof * 0.8), couleur, M.Concrete, { CastShadow = false, Name = "Gradin" })
			if public then
				local q = piece(V(long, 4.3, 0.1), CFrame.lookAt(c, c + n) * CFrame.new(0, y + 2.1, prof * 0.45), BLANC, nil, { Transparency = 1, CastShadow = false, Name = "Public" })
				texture(q, Enum.NormalId.Front, if i % 2 == 0 then Images.Foule1 else Images.Foule2, 34.4, 4.3, { OffsetStudsU = (i * 9.1) % 34 })
			end
		end
	end
end
local function tribunes()
	local beton, sombre = rgb(92, 98, 112), rgb(36, 42, 58)
	anneau(0, 4.6, -1.4, 1.6, 6, rgb(24, 30, 46), false) -- mur de bord de terrain
	for i = 1, 12 do
		anneau(i, 3.4 + i * 1.75, i * 3.1 - 2.6, 3.1, 2.4, beton, true)
	end
	anneau(0, 33, 37, 3, 9, sombre, false) -- balcon
	for i = 1, 14 do
		anneau(i, 33 + i * 2.3, 37.5 + i * 3, 3, 3, beton, true)
	end
	anneau(0, 100, 83, 3, 74, sombre, false) -- mur du fond
	-- Bandeau lumineux du balcon
	local function bandeau(y, recul, h, couleur)
		local x, z = X0 + recul, Z0 + recul
		local dx, dz = X0 - 14, Z0 - 14
		for s = -1, 1, 2 do
			piece(V(0.3, h, 2 * dz), CFrame.new(x * s, y, 0), couleur, M.Neon, { CastShadow = false, Name = "Ruban" })
			piece(V(2 * dx, h, 0.3), CFrame.new(0, y, z * s), couleur, M.Neon, { CastShadow = false, Name = "Ruban" })
			for t = -1, 1, 2 do
				local a, b = V(x * s, y, dz * t), V(dx * s, y, z * t)
				piece(V((b - a).Magnitude, h, 0.3), CFrame.lookAt((a + b) / 2, b) * A(0, math.pi / 2, 0), couleur, M.Neon, { CastShadow = false, Name = "Ruban" })
			end
		end
	end
	bandeau(30.5, 36.7, 1.1, rgb(60, 190, 255))
	-- Toit : dalles sombres, bord blanc, projecteurs
	local function toit(cf, long)
		piece(V(long, 1.6, 74), cf * CFrame.new(0, 98, 50), rgb(26, 30, 42), M.Metal, { CastShadow = false, Name = "Toit" })
		piece(V(long, 2.4, 0.8), cf * CFrame.new(0, 98, 12.6), rgb(206, 214, 228), M.Metal, { CastShadow = false, Name = "Toit" })
		for k = 1, math.floor(long / 12) do
			piece(V(7, 2.2, 0.6), cf * CFrame.new(-long / 2 + (k - 0.5) * 12, 95.4, 13.6) * A(0.7, 0, 0), rgb(250, 252, 255), M.Neon, { CastShadow = false, Name = "Projecteur" })
		end
	end
	for s = -1, 1, 2 do
		toit(CFrame.lookAt(V(X0 * s, 0, 0), V(0, 0, 0)), 2 * Z0 - 28)
		toit(CFrame.lookAt(V(0, 0, Z0 * s), V(0, 0, 0)), 2 * X0 - 28)
		for t = -1, 1, 2 do
			local c = V((X0 + 34) * s, 0, (Z0 + 34) * t)
			piece(V(96, 1.6, 74), CFrame.lookAt(c, c - V(s, 0, t)) * CFrame.new(0, 98.2, 8), rgb(26, 30, 42), M.Metal, { CastShadow = false, Name = "Toit" })
		end
	end
	-- Écrans géants derrière chaque but
	for s = -1, 1, 2 do
		local cf = CFrame.lookAt(V(0, 78, (Z0 + 42) * s), V(0, 40, 0))
		piece(V(66, 27, 1.6), cf * CFrame.new(0, 0, 0.9), rgb(14, 16, 24), M.Metal, { CastShadow = false })
		piece(V(62, 23, 0.2), cf, rgb(8, 12, 26), nil, { CastShadow = false, Name = "Ecran" })
	end
end
local function abords()
	-- Panneaux publicitaires : l'image défile sur chaque téléphone
	local function panneaux(cf, long)
		local n = math.floor(long / 27.2)
		for k = 1, n do
			local p = piece(V(27, 3.4, 0.5), cf * CFrame.new((k - (n + 1) / 2) * 27.2, 1.7, 0), rgb(10, 12, 20), nil, { Name = "Pub" })
			p:SetAttribute("Rang", k)
			local g = Instance.new("SurfaceGui")
			g.Face, g.CanvasSize, g.LightInfluence, g.Brightness, g.MaxDistance = Enum.NormalId.Front, Vector2.new(1024, 128), 0, 1.4, 600
			g.Parent = p
			local i = Instance.new("ImageLabel")
			i.Name, i.Size, i.BackgroundTransparency, i.Image = "Image", UDim2.fromScale(1, 1), 1, "rbxassetid://" .. Images.Pub
			i.ImageRectSize, i.ImageRectOffset = Vector2.new(1024, 128), Vector2.new(0, (k % 8) * 128)
			i.Parent = g
		end
	end
	for s = -1, 1, 2 do
		panneaux(CFrame.lookAt(V((W + 12.6) * s, 0, 0), V(0, 0, 0)), 2 * L + 34)
		panneaux(CFrame.lookAt(V(0, 0, (L + 18.6) * s), V(0, 0, 0)), 2 * W + 26)
	end
	-- Bancs de touche, côté tribune principale
	for s = -1, 1, 2 do
		local cf = CFrame.lookAt(V(-W - 17.5, 0, 34 * s), V(0, 0, 34 * s))
		piece(V(26, 0.5, 5), cf * CFrame.new(0, 0.3, 0), rgb(50, 56, 72), M.Concrete)
		piece(V(26, 6, 0.3), cf * CFrame.new(0, 3.2, 2.3), rgb(28, 34, 50), M.Metal)
		piece(V(26, 0.25, 5.4), cf * CFrame.new(0, 6.3, 0) * A(-0.12, 0, 0), rgb(150, 200, 235), M.Glass, { Transparency = 0.45 })
		for k = -4, 4 do
			piece(V(2.2, 0.7, 2), cf * CFrame.new(k * 2.7, 1.7, 0.8), rgb(30, 90, 200), M.Leather)
			piece(V(2.2, 2.6, 0.5), cf * CFrame.new(k * 2.7, 3, 1.9), rgb(30, 90, 200), M.Leather)
		end
	end
	piece(V(3, 9, 14), CFrame.new(-W - 21, 4.5, 0), rgb(8, 10, 16), M.SmoothPlastic, { Name = "Tunnel" })
	piece(V(0.6, 10, 16), CFrame.new(-W - 19.8, 5, 0), rgb(200, 208, 224), M.Metal, { Name = "Tunnel" })
	piece(V(0.7, 8.4, 13.4), CFrame.new(-W - 19.6, 4.2, 0), rgb(6, 8, 14), nil, { Name = "Tunnel" })
end

function Stade.construire()
	monde = Instance.new("Model")
	monde.Name = "Stade"
	pelouse()
	buts()
	tribunes()
	abords()
	monde.Parent = workspace
	local ciel = Instance.new("Sky")
	for _, f in { "Bk", "Dn", "Ft", "Lf", "Rt", "Up" } do
		ciel["Skybox" .. f] = "rbxassetid://" .. Images.Ciel
	end
	ciel.CelestialBodiesShown, ciel.StarCount = false, 0
	ciel.Parent = game:GetService("Lighting")
	return monde
end
return Stade
