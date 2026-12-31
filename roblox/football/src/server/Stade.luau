-- Le stade : pelouse tondue, buts, bancs, deux anneaux de tribunes pleines, toit, écrans géants.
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
		local clair = i % 2 == 0
		piece(V(2 * W + 18, 0.1, pas), CFrame.new(0, -0.05, -L + (i + 0.5) * pas), if clair then rgb(164, 172, 160) else rgb(186, 192, 184), M.Grass, { CanCollide = true, Name = "Pelouse", MaterialVariant = if clair then "PelouseClaire" else "PelouseSombre" })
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

------------------------------------------------ tribunes : chaque rangée fait le tour complet, coins compris
local X0, Z0 = W + 22, L + 28
-- Une rangée de supporters : les personnes, puis leurs maillots en blanc que chaque téléphone teinte aux couleurs du club
local function supporters(q, i, decalage, camp)
	local k = i % 3 + 1
	q:SetAttribute("Club", camp)
	q:SetAttribute("Rang", i)
	texture(q, Enum.NormalId.Front, Images.Gens[k], 17.2, 4.3, { OffsetStudsU = decalage, Color3 = rgb(214, 216, 222), Name = "Gens" })
	texture(q, Enum.NormalId.Front, Images.Maillots[k], 17.2, 4.3, { OffsetStudsU = decalage, Name = "Maillots", ZIndex = 2 })
end
local function anneau(i, y, recul, prof, haut, couleur, public)
	local x, z = X0 + recul, Z0 + recul
	local dx, dz = X0 - 14, Z0 - 14 -- longueur droite, avant le coin
	local function cote(cf, long)
		piece(V(long, haut, prof + 0.4), cf * CFrame.new(0, y - haut / 2, prof / 2), couleur, M.Concrete, { CastShadow = false, Name = "Gradin" })
		if public then
			local q = piece(V(long, 4.3, 0.1), cf * CFrame.new(0, y + 2.1, prof * 0.45), BLANC, nil, { Transparency = 1, CastShadow = false, Name = "Public" })
			supporters(q, i + math.floor(long), (i * 6.3 + long) % 17.2, 1)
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
				supporters(q, i, (i * 9.1) % 17.2, if s * t > 0 and s > 0 then 2 else 1) -- un coin pour les visiteurs
			end
		end
	end
end
-- Où tombe un tronçon du tour : côtés droits et coins coupés. `f(cf, long)` ; cf regarde le terrain.
local function tour(recul, f)
	local x, z, dx, dz = X0 + recul, Z0 + recul, X0 - 14, Z0 - 14
	for s = -1, 1, 2 do
		f(CFrame.lookAt(V(x * s, 0, 0), V(0, 0, 0)), 2 * dz, "long")
		f(CFrame.lookAt(V(0, 0, z * s), V(0, 0, 0)), 2 * dx, "court")
		for t = -1, 1, 2 do
			local p, q = V(x * s, 0, dz * t), V(dx * s, 0, z * t)
			local u = (q - p).Unit
			local n = V(-u.Z, 0, u.X)
			n *= if n:Dot(V(s, 0, t)) > 0 then -1 else 1
			f(CFrame.lookAt((p + q) / 2, (p + q) / 2 + n), (q - p).Magnitude, "coin")
		end
	end
end
local function barre(a, b, d, c)
	piece(V(d, d, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), c or rgb(236, 240, 246), M.Metal, { CastShadow = false, Name = "Charpente" })
end
local function tribunes()
	local beton, sombre = rgb(58, 64, 78), rgb(34, 40, 54)
	anneau(0, 4.2, -1.4, 1.6, 5.6, rgb(24, 30, 46), false) -- mur de bord de terrain
	for i = 1, 14 do
		anneau(i, 3 + i * 1.75, i * 3.1 - 2.6, 3.1, 2.4, beton, true)
	end
	anneau(0, 34, 43, 3, 7, sombre, false) -- balcon
	for i = 1, 17 do
		anneau(i, 33 + i * 2.35, 43.5 + i * 3, 3, 3, beton, true)
	end
	anneau(0, 92, 98, 3, 60, rgb(196, 204, 216), false) -- mur du fond, clair
	-- Bandeau publicitaire fin du balcon
	tour(42.8, function(cf, long)
		piece(V(long, 1.5, 0.3), cf * CFrame.new(0, 32.4, 0), rgb(24, 150, 214), M.Neon, { CastShadow = false, Name = "Ruban" })
	end)
	-- Escaliers clairs dans les gradins
	for _, x in { { 0, 14, 3, 1.75, 3.1, -2.6 }, { 0, 17, 33, 2.35, 3, 43.5 } } do
		local n, y, dy, dr, r0 = x[2], x[3], x[4], x[5], x[6]
		tour(0, function(cf, long, genre)
			if genre ~= "coin" then
				for k = -3, 3 do
					local p = k * long / 7.4
					local a, z = V(p, y + dy + 0.35, r0 + dr + 1), V(p, y + n * dy + 0.35, r0 + n * dr + 1)
					local bas, haut = cf * a, cf * z
					piece(V(3.4, 0.5, (haut - bas).Magnitude + 2), CFrame.lookAt((bas + haut) / 2, haut), rgb(150, 158, 172), M.Concrete, { CastShadow = false, Name = "Escalier" })
				end
			end
		end)
	end
	-- Toit blanc en arches, porté par une charpente
	local function arche(cf, long, h1, h2)
		local n = math.max(6, math.floor(long / 24))
		local function haut(k)
			return h1 + (h2 - h1) * math.sin(math.clamp(k / n, 0, 1) * math.pi)
		end
		for k = 0, n - 1 do
			local x1, x2 = -long / 2 + long * k / n, -long / 2 + long * (k + 1) / n
			local y1, y2 = haut(k), haut(k + 1)
			-- trois rangées de voiles tendues, du bord vers le fond
			for i, r in { { 26, 0 }, { 52, 5 }, { 78, 3 }, { 104, -8 } } do
				local suivant = ({ { 52, 5 }, { 78, 3 }, { 104, -8 } })[i]
				if suivant then
					local a, b2 = V((x1 + x2) / 2, (y1 + y2) / 2 + r[2], r[1]), V((x1 + x2) / 2, (y1 + y2) / 2 + suivant[2], suivant[1])
					local pente = CFrame.lookAt((a + b2) / 2, b2)
					piece(V(math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) + 0.6, 0.5, (b2 - a).Magnitude + 0.4), cf * pente * A(0, 0, -math.atan2(y2 - y1, x2 - x1)), if (k + i) % 2 == 0 then rgb(236, 240, 246) else rgb(222, 228, 238), M.SmoothPlastic, { CastShadow = false, Name = "Toit", Transparency = 0.08 })
				end
			end
			-- la poutre en treillis du bord
			local p1, p2 = cf * V(x1, y1, 26), cf * V(x2, y2, 26)
			local q1, q2 = cf * V(x1, y1 + 6, 27), cf * V(x2, y2 + 6, 27)
			barre(p1, p2, 0.9)
			barre(q1, q2, 0.9)
			barre(p1, q2, 0.4)
			barre(q1, p2, 0.4)
			barre(cf * V(x1, y1 + 4.6, 52), cf * V(x1, y1, 26), 0.5)
			if k % 2 == 0 then
				piece(V(6, 1.8, 0.7), cf * CFrame.new((x1 + x2) / 2, (y1 + y2) / 2 - 1.8, 26) * A(0.7, 0, 0), rgb(250, 252, 255), M.Neon, { CastShadow = false, Name = "Projecteur" })
			end
		end
	end
	tour(0, function(cf, long, genre)
		if genre == "long" then
			arche(cf, long + 92, 92, 132)
		elseif genre == "court" then
			arche(cf, long + 92, 92, 122)
		end
	end)
	-- Écrans géants derrière chaque but
	for s = -1, 1, 2 do
		local cf = CFrame.lookAt(V(0, 86, (Z0 + 58) * s), V(0, 40, 0))
		piece(V(66, 27, 1.6), cf * CFrame.new(0, 0, 0.9), rgb(14, 16, 24), M.Metal, { CastShadow = false })
		piece(V(62, 23, 0.2), cf, rgb(8, 12, 26), nil, { CastShadow = false, Name = "Ecran" })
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
	tribunes()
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
