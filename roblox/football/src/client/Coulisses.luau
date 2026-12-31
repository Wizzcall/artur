-- L'accueil vivant : pendant que le joueur choisit, on voit son club s'échauffer, attendre dans le couloir, se préparer au vestiaire.
-- Tout est construit sur le téléphone, loin de la pelouse ; seul le décor à l'image existe dans le monde.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Corps = require(Shared:WaitForChild("Corps"))
local Images = require(Shared:WaitForChild("Images"))
local Clubs = require(Shared:WaitForChild("Clubs"))
local Allure = require(script.Parent:WaitForChild("Allure"))
local Gestes = require(script.Parent:WaitForChild("Gestes"))
local Style = require(script.Parent:WaitForChild("Style"))
local Ballon = require(script.Parent:WaitForChild("Ballon"))
local moi = game:GetService("Players").LocalPlayer
local V, N, A, rgb, M = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, Enum.Material
local PI, sin, cos = math.pi, math.sin, math.cos
local C = { voile = 0, nom = "", pluie = false, acteurs = {} }
local CRAMPONS = { "Origine", "Carbone", "Rubis", "Ocean", "Menthe", "Rayon", "Chrome", "Sable" }
local monde = nil

------------------------------------------------ outils
local function piece(taille, cf, couleur, matiere, nom, props)
	local p = Instance.new(if props and props.Coin then "WedgePart" else "Part")
	p.Size, p.CFrame, p.Color, p.Material, p.Name = taille, cf, couleur, matiere or M.SmoothPlastic, nom or "Bloc"
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	for cle, v in props or {} do
		if cle ~= "Coin" then
			p[cle] = v
		end
	end
	p.Parent = monde
	return p
end
local CYL = Enum.PartType.Cylinder
local function rond(d, h, cf, couleur, matiere, nom) -- cylindre debout
	return piece(V(h, d, d), cf * A(0, 0, PI / 2), couleur, matiere, nom, { Shape = CYL })
end
local function lampe(p, portee, force, couleur)
	Style.creer("SurfaceLight", { Face = Enum.NormalId.Bottom, Range = portee, Brightness = force, Angle = 130, Color = couleur or rgb(255, 244, 228), Shadows = false }, p)
end
local function panneau(p, face, ppp)
	return Style.creer("SurfaceGui", { Face = face, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = ppp or 40, LightInfluence = 0.4 }, p)
end
local function blason(p, face, club, part, alpha)
	p:SetAttribute("Blason", club)
	local i = Style.blason(panneau(p, face), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(part or 0.9, part or 0.9), ImageTransparency = alpha or 0 })
	Style.creer("UIAspectRatioConstraint", {}, i)
	Style.mettreBlason(i, club)
end
local function boule(cf)
	return piece(V(1, 1, 1), cf, rgb(248, 248, 250), M.SmoothPlastic, "Balle", { Shape = Enum.PartType.Ball, CastShadow = true })
end
-- Le vrai ballon de match, avec ses pastilles : rend la fonction qui le déplace
local function ballon()
	local m, l = Ballon.modele:Clone(), {}
	m.Name = "Balle"
	local centre = m.Coeur.CFrame
	for _, p in m:GetChildren() do
		if p.Name == "Coeur" or p.Name == "Tache" then
			p:ClearAllChildren()
			p.Parent = monde
			table.insert(l, { p, centre:ToObjectSpace(p.CFrame) })
		end
	end
	m:Destroy()
	return function(cf)
		for _, x in l do
			x[1].CFrame = cf * x[2]
		end
	end
end
-- Un figurant : `tenue` comme Corps.mannequin, `avant` : nil, "Echauf" ou "Veste"
local function acteur(club, i, couleur, avant, moiMeme)
	local t = { kit = club, tete = i * 3 % Corps.Tetes, crampon = CRAMPONS[i % #CRAMPONS + 1] }
	if moiMeme then
		t.tete, t.crampon = moi.UserId % Corps.Tetes, moi:GetAttribute("Crampons") or "Origine"
	end
	local m = Corps.mannequin(t)
	if avant then
		Corps.echauffer(m, t, couleur, avant == "Veste")
	end
	for _, p in m:GetChildren() do
		p.CastShadow = p.Name == "Maillot" or string.find(p.Name, "^Jambe") ~= nil or string.find(p.Name, "^Chaussette") ~= nil or string.find(p.Name, "^Avant") ~= nil
	end
	m.Parent = monde
	local a = { m = m, t = t, avant = avant, couleur = couleur, g = i * 1.7 }
	table.insert(C.acteurs, a)
	return a
end
local function jouer(a, pose, base)
	a.pose, a.base = pose, base
	Corps.poser(a.m, pose, base)
end
local function doux(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function ajouter(pose, l)
	for nom, a in l do
		local b = pose[nom] or { 0, 0, 0 }
		pose[nom] = { b[1] + a[1], b[2] + a[2], b[3] + a[3] }
	end
	return pose
end

------------------------------------------------ attitudes
local function debout(a, s, plus)
	local t = s + a.g
	local pose = Allure.pose(0, 1, 0, 0, t, 0)
	local bal = sin(t * 0.7)
	ajouter(pose, { Root = { 0, bal * 3, bal * 1.4 }, Neck = { sin(t * 0.43) * 5, sin(t * 0.37) * 24, 0 }, LeftKnee = { -math.max(0, bal) * 9, 0, 0 }, RightKnee = { math.min(0, bal) * 9, 0, 0 } })
	if plus then
		ajouter(pose, plus)
	end
	pose.haut = Allure.sol(pose)
	return pose
end
local function sautille(a, s)
	local t = s * 7 + a.g
	local pose = debout(a, s, { LeftKnee = { -16, 0, 0 }, RightKnee = { -16, 0, 0 }, LeftHip = { 9, 0, 0 }, RightHip = { 9, 0, 0 }, LeftElbow = { 62, 0, 0 }, RightElbow = { 62, 0, 0 }, LeftShoulder = { 6 + sin(t) * 9, 0, -8 }, RightShoulder = { 6 - sin(t) * 9, 0, 8 } })
	pose.haut += math.abs(sin(t)) * 0.34
	return pose
end
local function court(v, dist, s, lat)
	local pose, vol = Allure.pose(v, 1, lat or 0, dist / Allure.foulee(v), s, 0)
	pose.haut = Allure.sol(pose) + vol
	return pose
end
local function trottine(s) -- montées de genoux sur place
	local f = s * 2.6 * PI
	local pose = { haut = 0 }
	for i, c in { "Right", "Left" } do
		local k = math.max(0, sin(f + (i - 1) * PI))
		pose[c .. "Hip"], pose[c .. "Knee"], pose[c .. "Ankle"] = { 6 + k * 82, 0, 0 }, { -14 - k * 88, 0, 0 }, { 8 - k * 14, 0, 0 }
		local b = sin(f + i * PI)
		pose[c .. "Shoulder"], pose[c .. "Elbow"] = { b * 38, 0, if i == 1 then 6 else -6 }, { 82, 0, 0 }
	end
	pose.Waist = { -5, sin(f) * 7, 0 }
	pose.haut = Allure.sol(pose) + math.abs(sin(f)) * 0.12
	return pose
end
local ASSIS = 1.62 -- hauteur du banc
local function assis(a, s, comment)
	local t = s + a.g
	local o = sin(t * 0.9)
	local pose = { haut = ASSIS + 0.42 - 3.4763, RightHip = { 86, 0, 8 }, LeftHip = { 86, 0, -8 }, RightKnee = { -88, 0, 0 }, LeftKnee = { -88, 0, 0 } }
	if comment == "lacets" then
		local k = 0.5 + 0.5 * sin(t * 3.1)
		pose.RightHip, pose.RightKnee = { 96, 0, 2 }, { -84, 0, 0 }
		pose.Waist, pose.Neck = { -52 + o, -6, 0 }, { -10, 0, 0 }
		pose.RightShoulder, pose.LeftShoulder = { 78 + k * 5, 0, -10 }, { 74 - k * 5, 0, 26 }
		pose.RightElbow, pose.LeftElbow = { 12 + k * 14, 0, 0 }, { 12 + (1 - k) * 14, 0, 0 }
	elseif comment == "coudes" then
		pose.Waist, pose.Neck = { -30 + o * 1.5, 0, 0 }, { 20 + o * 3, sin(t * 0.4) * 22, 0 }
		pose.RightShoulder, pose.LeftShoulder = { 46, 0, 2 }, { 46, 0, -2 }
		pose.RightElbow, pose.LeftElbow = { 52, 0, -24 }, { 52, 0, 24 }
	elseif comment == "applaudit" then
		local k = math.abs(sin(t * 6.5))
		pose.Waist, pose.Neck = { -8, 0, 0 }, { 4, sin(t * 0.6) * 18, 0 }
		pose.RightShoulder, pose.LeftShoulder = { 52, 0, 4 - k * 16 }, { 52, 0, -4 + k * 16 }
		pose.RightElbow, pose.LeftElbow = { 62, 0, -16 }, { 62, 0, 16 }
	else -- adossé, mains sur les cuisses
		pose.Waist, pose.Neck = { 6 + o, 0, 0 }, { -2 + o * 2, sin(t * 0.5) * 30, 0 }
		pose.RightShoulder, pose.LeftShoulder = { 24, 0, 6 }, { 24, 0, -6 }
		pose.RightElbow, pose.LeftElbow = { 40, 0, -6 }, { 40, 0, 6 }
	end
	return pose
end
-- Jongles : rend la pose et la hauteur de la balle
local function jongle(a, s)
	local T = 0.78
	local n, u = math.floor(s / T), s % T / T
	local coup = math.max(0, cos((u - 0.02) * 2 * PI)) ^ 2
	local c = if n % 3 == 2 then "Left" else "Right"
	local c2 = if u > 0.5 and (n + 1) % 3 == 2 then "Left" elseif u > 0.5 then "Right" else c
	local pose = debout(a, s, { Neck = { -20, 0, 0 }, Waist = { -6, 0, 0 }, RightShoulder = { 8, 0, 26 }, LeftShoulder = { 8, 0, -26 }, RightElbow = { 24, 0, 0 }, LeftElbow = { 24, 0, 0 } })
	local h = pose.haut
	ajouter(pose, { [c2 .. "Hip"] = { 44 * coup, 0, 0 }, [c2 .. "Knee"] = { -26 * coup, 0, 0 } })
	pose.haut = h
	local x = function(k)
		return if k % 3 == 2 then -0.38 else 0.38
	end
	return pose, V(x(n) + (x(n + 1) - x(n)) * u, 1.5 + 11 * u * (1 - u), -1.75)
end

------------------------------------------------ le centre d'entraînement
local TERRAIN = N(0, 0, 1500)
local function terrain(club, veste)
	local F = TERRAIN
	local c = Clubs.parId[club]
	local vert = workspace:FindFirstChild("Stade") and workspace.Stade:FindFirstChild("Pelouse")
	if vert then
		local p = vert:Clone()
		p:ClearAllChildren()
		p.Size, p.CFrame, p.Name = V(150, 1, 190), F * N(0, -0.5, 20), "Pelouse"
		Style.creer("Texture", { Name = "Tonte", Face = Enum.NormalId.Top, StudsPerTileU = 234, StudsPerTileV = 370, OffsetStudsV = 90, Texture = "rbxassetid://" .. Images.Tontes.Bandes }, p)
		p.Parent = monde
	else
		piece(V(150, 1, 190), F * N(0, -0.5, 20), rgb(74, 122, 52), M.Grass, "Pelouse")
	end
	piece(V(1100, 1, 1100), F * N(0, -0.62, 0), rgb(66, 98, 50), M.Grass, "Prairie")
	local L = rgb(240, 242, 245)
	for _, x in { { 0.4, 150, -55, 20 }, { 0.4, 150, 55, 20 }, { 110.4, 0.4, 0, 95 }, { 0.4, 26, -28, 82 }, { 0.4, 26, 28, 82 }, { 56, 0.4, 0, 69 }, { 0.4, 9, -13, 90.5 }, { 0.4, 9, 13, 90.5 }, { 26, 0.4, 0, 86 }, { 110, 0.4, 0, 10 } } do
		piece(V(x[1], 0.02, x[2]), F * N(x[3], 0.02, x[4]), L, M.SmoothPlastic, "Ligne")
	end
	-- La cage
	for _, s in { -1, 1 } do
		rond(0.6, 8.4, F * N(12 * s, 4.2, 95), L, M.SmoothPlastic, "Poteau")
		piece(V(0.1, 8.2, 5), F * N(12 * s, 4.1, 97.6), L, M.Fabric, "Filet", { Transparency = 0.72 })
	end
	piece(V(24.6, 0.6, 0.6), F * N(0, 8.4, 95), L, M.SmoothPlastic, "Poteau")
	piece(V(24, 8.2, 0.1), F * N(0, 4.1, 100), L, M.Fabric, "Filet", { Transparency = 0.72 })
	piece(V(24, 0.1, 5), F * N(0, 8.3, 97.6), L, M.Fabric, "Filet", { Transparency = 0.72 })
	-- Bâches du club, grillage, arbres, projecteurs
	for i = -3, 3 do
		piece(V(21, 3.4, 0.3), F * N(i * 21.6, 1.7, 112), if i % 2 == 0 then c.c1 else c.c2, M.Fabric, "Bache")
		if i % 2 == 0 then
			local b = piece(V(3, 3, 0.1), F * N(i * 21.6, 1.75, 111.75), c.c1, M.Fabric, "Ecusson", { Transparency = 1 })
			blason(b, Enum.NormalId.Front, club)
		end
	end
	for _, s in { -1, 1 } do
		piece(V(0.3, 3.4, 170), F * N(75 * s, 1.7, 26), rgb(28, 34, 44), M.Fabric, "Bache")
	end
	-- La lisière : de vrais feuillages, sur trois rangs décalés
	for rang = 1, 3 do
		local r, n = 104 + rang * 13, 9 + rang
		for i = 0, n do
			local a = (i + rang * 0.37) / n * 1.24 * PI - 0.12 * PI
			local l, h = 62 + rang * 6, 31 + rang * 3
			local e = V(-cos(a) * r, h / 2 - 0.6, 22 + sin(a) * r)
			local p = piece(V(l, h, 0.2), F * CFrame.lookAt(e, V(0, e.Y, 22)), rgb(60, 90, 50), M.SmoothPlastic, "Arbres", { Transparency = 1 })
			local k = 1 - (rang - 1) * 0.13
			Style.creer("Texture", { Face = Enum.NormalId.Front, Texture = "rbxassetid://" .. Images.Arbres, StudsPerTileU = l, StudsPerTileV = h, OffsetStudsU = (i * 0.25 + rang * 0.5) % 1 * l, Color3 = Color3.new(k, k, k) }, p)
		end
	end
	for _, x in { { -66, 104 }, { 66, 104 }, { -72, 0 }, { 72, 0 } } do
		rond(1.1, 46, F * N(x[1], 23, x[2]), rgb(150, 156, 166), M.Metal, "Mat")
		local tete = F * CFrame.lookAt(V(x[1], 47, x[2]), V(0, 0, 30))
		piece(V(9, 5, 0.6), tete, rgb(60, 64, 72), M.Metal, "Rampe")
		for i = -1, 1 do
			for j = -1, 1, 2 do
				piece(V(2.4, 1.7, 0.2), tete * N(i * 2.9, j * 1.1, -0.4), rgb(255, 250, 236), M.Neon, "Projecteur")
			end
		end
	end
	-- Le bâtiment du club
	local B = F * N(-54, 0, 128) * A(0, 0.25, 0)
	piece(V(64, 13, 18), B * N(0, 6.5, 0), rgb(226, 229, 234), M.Concrete, "Batiment")
	piece(V(66, 1.2, 20), B * N(0, 13.4, 0), c.c1, M.SmoothPlastic, "Batiment")
	for i = -4, 4 do
		piece(V(5.6, 6.4, 0.3), B * N(i * 6.8, 6.4, -9.1), rgb(255, 226, 168), M.Neon, "Fenetre", { Transparency = 0.25 })
		piece(V(5.6, 0.25, 0.4), B * N(i * 6.8, 6.4, -9.2), rgb(60, 64, 72), M.Metal, "Fenetre")
	end
	-- Matériel
	for i = 0, 8 do
		rond(1.5, 0.25, F * N(0, 0.14, 34 - i * 6), rgb(255, 122, 26), M.SmoothPlastic, "Plot")
		rond(0.7, 0.62, F * N(0, 0.3, 34 - i * 6), rgb(255, 122, 26), M.SmoothPlastic, "Plot")
	end
	for i = 0, 6 do
		boule(F * N(15 + i % 4 * 1.05, 0.5, 40 + i // 4 * 1.05))
	end
	for i = 0, 3 do -- haies d'appuis
		piece(V(4, 0.18, 0.18), F * N(-14, 1.3, 26 + i * 4), rgb(250, 214, 30), M.SmoothPlastic, "Haie")
		for _, s in { -1, 1 } do
			piece(V(0.18, 1.3, 0.18), F * N(-14 + 2 * s, 0.65, 26 + i * 4), rgb(250, 214, 30), M.SmoothPlastic, "Haie")
		end
	end
	-- Les joueurs
	local tenue = if veste then "Veste" else "Echauf"
	local c1 = c.c1
	local l = {}
	for i = 1, 8 do
		l[i] = acteur(club, i, c1, tenue, i == 1)
	end
	local gardien = acteur("GAR1", 9, rgb(232, 96, 30), tenue)
	local coach = acteur(club, 11, rgb(42, 46, 58), "Veste")
	local mur, mousse = {}, if Clubs.ecart(c1, rgb(244, 208, 34)) < 0.7 then rgb(46, 104, 214) else rgb(244, 208, 34)
	for i = 1, 3 do -- silhouettes de coup franc
		local m = acteur(club, i, c1)
		for _, p in m.m:GetChildren() do
			p.TextureID, p.Color = "", mousse
			if string.find(p.Name, "^Cheveux") then
				p.Transparency = 1
			end
		end
		m.fige = mousse
		jouer(m, { haut = 0 }, F * N(-3 + i * 2.2, 0.1, 62) * A(0, 0, 0))
		mur[i] = m
	end
	local balle, balle2, balle3 = ballon(), ballon(), ballon()
	local v = 8.4
	local function lui(s)
		local z = 37 - v * s
		return V(sin(z * PI / 6 + PI / 2) * 1.75, 0, z)
	end
	local sc = { nom = if veste then "ÉCHAUFFEMENT SOUS LA PLUIE" else "ÉCHAUFFEMENT", pluie = veste }
	-- Coup franc : la course, la frappe, la lucarne
	local FRAPPE, TIR = 1.35, V(-3, 0.5, 42)
	function sc.image(s, plan)
		-- 1 : slalom, balle au pied
		local p, q = lui(s), lui(s + 0.12)
		local d = (q - p).Unit
		local pose = court(v, v * s * 1.1, s, 0)
		ajouter(pose, { Root = { 0, 0, -d.X * 16 }, Neck = { -12, 0, 0 } })
		local sol = F * CFrame.lookAt(p, p + d)
		if plan ~= 3 then
			jouer(l[1], pose, sol)
			local pas = math.abs(sin(s * 6.2))
			local b = lui(s + 0.17 + pas * 0.07)
			balle(F * N(b.X, 0.5, b.Z) * A(-s * 14, 0, 0))
		else
			local k = math.min(s, FRAPPE)
			local depart = TIR + V(-2.4, 0, -8.5)
			local pied = TIR + V(-0.75, 0, -1.1)
			local ici = depart:Lerp(pied, doux(k / FRAPPE) ^ 1.2)
			local cap = CFrame.lookAt(ici, V(3, 0, 95))
			local g = Gestes.pose("Enroule", s - FRAPPE + 0.18, 1)
			local course = if s < FRAPPE then court(8, (ici - depart).Magnitude, s) else debout(l[1], s)
			if s > FRAPPE - 0.18 and g then
				course = Gestes.superposer(course, g, doux((s - FRAPPE + 0.18) / 0.09) * doux((FRAPPE + 0.52 - s) / 0.16))
			end
			jouer(l[1], course, F * cap)
			local u = math.clamp((s - FRAPPE) / 1.05, 0, 1)
			local but = V(9.6, 6.6, 97.5)
			local b = TIR:Lerp(but, u) + V(-sin(u * PI) * 6.5, sin(u * PI) * 5.5, 0)
			if u >= 1 then -- le filet la rend au sol
				local w = math.clamp((s - FRAPPE - 1.05) / 0.6, 0, 1)
				b = V(9.6 - w, 6.6 - w * w * 6.1, 98.4 - w * 0.6)
			end
			balle(F * N(b) * A(-u * 26, 0, 0))
		end
		-- 2 : deux joueurs se font des passes, un autre jongle, deux travaillent leurs appuis
		local T = 1.15
		local n, u = math.floor(s / T), s % T / T
		for i = 0, 1 do
			local a = l[2 + i]
			local ici, autre = V(-20 - i * 15, 0, 6), V(-35 + i * 15, 0, 6)
			local tire = n % 2 == i
			local w = debout(a, s, { LeftKnee = { -14, 0, 0 }, RightKnee = { -14, 0, 0 }, LeftHip = { 8, 0, 0 }, RightHip = { 8, 0, 0 } })
			local g = if tire then Gestes.pose("Passe", u * T + 0.12, 1) elseif u > 0.86 then Gestes.pose("Passe", (u - 0.86) * T * 0.7, 1) else nil
			if g then
				Gestes.superposer(w, g, 1)
			end
			jouer(a, w, F * CFrame.lookAt(ici, autre))
		end
		local x0, x1 = if n % 2 == 0 then -21.7 else -33.3, if n % 2 == 0 then -33.3 else -21.7
		balle2(F * N(x0 + (x1 - x0) * (1 - (1 - u) ^ 1.7), 0.5 + sin(u * PI) * 0.25, 6) * A(0, 0, s * 9))
		local pj, bj = jongle(l[4], s + 0.3)
		local ej = F * N(-27, 0, -4) * A(0, 0.5, 0)
		jouer(l[4], pj, ej)
		balle3(ej * N(bj) * A(s * 5, 0, 0))
		jouer(l[5], trottine(s), F * N(-37, 0, -5) * A(0, -0.5, 0))
		jouer(l[6], trottine(s + 0.21), F * N(-41, 0, -1.5) * A(0, -0.6, 0))
		for i = 7, 8 do -- tours de terrain
			local a = s * 0.16 + i * 0.13
			local c_, r = V(0, 0, 30), V(46, 0, 34)
			local e, f = c_ + V(cos(a) * r.X, 0, sin(a) * r.Z), c_ + V(cos(a + 0.02) * r.X, 0, sin(a + 0.02) * r.Z)
			jouer(l[i], court(7.2, s * 6.6 + i * 1.3, s), F * CFrame.lookAt(e, f))
		end
		if plan == 3 and s > FRAPPE + 0.25 and s < FRAPPE + 1.6 then
			local w = s - FRAPPE - 0.25
			local g = Gestes.pose("Plongeon", w, -1) or {}
			local e = doux(w / 0.6)
			jouer(gardien, g, F * N(0.5 + e * 5.5, 0, 94) )
		else
			jouer(gardien, debout(gardien, s, { LeftKnee = { -30, 0, 0 }, RightKnee = { -30, 0, 0 }, LeftHip = { 24, 0, 0 }, RightHip = { 24, 0, 0 }, Waist = { -10, 0, 0 }, LeftShoulder = { 20, 0, -40 }, RightShoulder = { 20, 0, 40 } }), F * N(if plan == 3 and s > FRAPPE + 1 then 6 else 0.5, 0, 94))
		end
		jouer(coach, debout(coach, s, { RightShoulder = { 60 + sin(s * 1.6) * 14, 0, 14 }, RightElbow = { 22, 0, 0 } }), F * N(15, 0, 14) * A(0, 0.9, 0))
	end
	sc.plans = {
		{ 6, function(s)
			local p = lui(s)
			local z = p.Z - 11.5 - s * 0.45
			return F * CFrame.lookAt(V(3.4 - s * 0.5, 3.1 + s * 0.12, z), V(p.X * 0.35 + 0.6, 3.5, p.Z)), 44
		end },
		{ 5.5, function(s)
			local a = -0.42 + s * 0.05
			local e = V(-28, 0, 0) + V(sin(a) * 21, 3.3 + s * 0.12, -cos(a) * 21)
			return F * CFrame.lookAt(e, V(-27, 3.4, 2)), 46
		end },
		{ 4.3, function(s)
			return F * CFrame.lookAt(V(-8.5 + s * 0.35, 3.4 + s * 0.2, 27.5 + s * 0.5), V(2 + s * 0.5, 3.9, 70)), 44 - s * 1.2
		end },
	}
	return sc
end

------------------------------------------------ le couloir
local COULOIR = N(0, -150, 0)
local function couloir(club, autre)
	local F = COULOIR
	local c, d = Clubs.parId[club], Clubs.parId[autre]
	local noir, gris = rgb(22, 25, 33), rgb(44, 49, 61)
	piece(V(20, 1, 84), F * N(0, -0.5, 4), rgb(34, 37, 46), M.Fabric, "Sol")
	piece(V(3.4, 0.06, 84), F * N(0, 0.03, 4), c.c1, M.Fabric, "Tapis")
	piece(V(20, 1, 84), F * N(0, 12.5, 4), noir, M.SmoothPlastic, "Plafond")
	piece(V(20, 13, 1), F * N(0, 6, 46), noir, M.SmoothPlastic, "Fond")
	for _, s in { -1, 1 } do
		local k = if s < 0 then c else d
		piece(V(1, 13, 84), F * N(9.5 * s, 6, 4), gris, M.SmoothPlastic, "Mur")
		piece(V(0.12, 0.22, 84), F * N(8.94 * s, 2.3, 4), k.c1, M.Neon, "Led")
		piece(V(0.12, 0.22, 84), F * N(8.94 * s, 10.6, 4), rgb(235, 240, 250), M.Neon, "Led")
		piece(V(0.3, 2.1, 84), F * N(8.9 * s, 1.05, 4), noir, M.SmoothPlastic, "Plinthe")
		for i = 0, 6 do
			local z = -31 + i * 12
			piece(V(0.25, 7.4, 8.4), F * N(8.9 * s, 6.45, z), if i % 2 == 0 then k.c1 else noir, M.SmoothPlastic, "Panneau")
			local b = piece(V(0.06, 5.6, 5.6), F * N(8.72 * s, 6.45, z), k.c1, M.SmoothPlastic, "Ecusson", { Transparency = 1 })
			blason(b, if s < 0 then Enum.NormalId.Right else Enum.NormalId.Left, k.id, 0.95)
			piece(V(0.7, 13, 1.1), F * N(8.75 * s, 6, z + 6), noir, M.Metal, "Pilier")
		end
	end
	for i = 0, 6 do
		local p = piece(V(9, 0.2, 1.1), F * N(0, 11.92, -31 + i * 12), rgb(250, 248, 240), M.Neon, "Rampe")
		lampe(p, 24, 1.5)
		piece(V(18, 0.5, 0.6), F * N(0, 11.8, -25 + i * 12), gris, M.Metal, "Poutre")
	end
	-- La sortie : la pelouse et les projecteurs, au bout
	piece(V(60, 1, 60), F * N(0, -0.52, -68), rgb(84, 140, 60), M.Grass, "Herbe")
	piece(V(90, 50, 1), F * N(0, 12, -96), rgb(196, 214, 240), M.Neon, "Lueur", { Transparency = 0.1 })
	local l = { {}, {} }
	for eq = 1, 2 do
		for i = 1, 7 do
			l[eq][i] = acteur(if i == 1 then (if eq == 1 then "GAR1" else "GAR2") else (if eq == 1 then club else autre), i + eq * 4, nil, nil, eq == 1 and i == 2)
		end
	end
	local fluo = rgb(222, 232, 64)
	local arbitre = acteur(if math.min(Clubs.ecart(fluo, c.c1), Clubs.ecart(fluo, d.c1)) < 0.6 then "ARB2" else "ARB1", 4)
	local balle = ballon()
	local sc = { nom = "COULOIR", pluie = false }
	function sc.image(s)
		for eq = 1, 2 do
			local cote = if eq == 1 then -1 else 1
			for i, a in l[eq] do
				local pose
				local genre = (i + eq * 2) % 5
				if genre == 1 then
					pose = sautille(a, s)
				elseif genre == 2 then -- mains dans le dos
					pose = debout(a, s, { RightShoulder = { -26, 0, 14 }, LeftShoulder = { -26, 0, -14 }, RightElbow = { 46, 0, -40 }, LeftElbow = { 46, 0, 40 } })
				elseif genre == 3 then -- souffle, regarde ses crampons
					pose = debout(a, s, { Neck = { -22 + sin(s * 0.9) * 14, 0, 0 }, Waist = { -4, 0, 0 } })
				else
					pose = debout(a, s, { Neck = { 0, -cote * 14, 0 } })
				end
				jouer(a, pose, F * N(cote * 3.5 + sin(i * 2.3) * 0.25, 0, -14 + i * 3.7) * A(0, -cote * 0.05 + sin(i * 1.9) * 0.1, 0))
			end
		end
		local b = debout(arbitre, s, { RightShoulder = { 16, 0, 10 }, RightElbow = { 72, 0, -30 }, LeftShoulder = { 16, 0, -10 }, LeftElbow = { 72, 0, 30 } })
		local base = F * N(0, 0, -15.5)
		jouer(arbitre, b, base)
		balle(base * N(0, 3.72 + b.haut, -1.28))
	end
	sc.plans = {
		{ 5.5, function(s)
			return F * CFrame.lookAt(V(-1.6 + s * 0.35, 4.6, -31.5 + s * 1.05), V(0, 4.6, -8)), 50
		end },
		{ 6, function(s)
			local z = -6.6 + s * 2.2
			return F * CFrame.lookAt(V(1.1, 5.3, z - 5.4), V(-3.4, 4.9, z)), 44
		end },
	}
	return sc
end

------------------------------------------------ le vestiaire
local VESTIAIRE = N(300, -150, 0)
local function vestiaire(club, autre)
	local F = VESTIAIRE
	local c = Clubs.parId[club]
	local bois, sombre = rgb(150, 108, 72), rgb(30, 33, 42)
	piece(V(48, 1, 36), F * N(0, -0.5, 0), rgb(52, 57, 70), M.Fabric, "Sol")
	piece(V(48, 1, 36), F * N(0, 13.5, 0), rgb(236, 238, 242), M.SmoothPlastic, "Plafond")
	for _, x in { { 48, 1, 0, 18 }, { 48, 1, 0, -18 }, { 1, 36, 24, 0 }, { 1, 36, -24, 0 } } do
		piece(V(x[1], 14, x[2]), F * N(x[3], 6.5, x[4]), rgb(214, 218, 226), M.SmoothPlastic, "Mur")
	end
	-- L'écusson au milieu du tapis : on ne marche pas dessus
	rond(13, 0.05, F * N(0, 0.03, -1), c.c1, M.Fabric, "Tapis")
	rond(11.8, 0.07, F * N(0, 0.03, -1), rgb(238, 240, 244), M.Fabric, "Tapis")
	local e = piece(V(9, 0.04, 9), F * N(0, 0.1, -1) * A(0, PI, 0), c.c1, M.SmoothPlastic, "Ecusson", { Transparency = 1 })
	blason(e, Enum.NormalId.Top, club, 0.95)
	-- Plafonnier en anneau et rampes
	for i = 0, 23 do
		local a = i / 24 * 2 * PI
		piece(V(1.75, 0.25, 0.5), F * N(cos(a) * 6.4, 12.5, sin(a) * 6.4 - 1) * A(0, -a + PI / 2, 0), rgb(255, 250, 240), M.Neon, "Anneau")
	end
	local centre = piece(V(4, 0.2, 4), F * N(0, 12.9, -1), rgb(236, 238, 242), M.SmoothPlastic, "Plafonnier")
	lampe(centre, 34, 2.2)
	for _, x in { -15, 15 } do
		lampe(piece(V(1, 0.2, 22), F * N(x, 12.9, 0), rgb(255, 250, 240), M.Neon, "Rampe"), 28, 1.5)
	end
	-- Les casiers : un maillot sur cintre, une lampe, un nom, un banc
	local pieces = game:GetService("ReplicatedStorage"):FindFirstChild("Corps")
	local function rangee(R, n)
		local w = n * 3.9
		piece(V(w, 0.35, 2.5), R * N(0, ASSIS - 0.18, -2.9), bois, M.WoodPlanks, "Banc")
		piece(V(w - 0.2, 0.3, 2.3), R * N(0, ASSIS + 0.08, -2.9), c.c1, M.Leather, "Coussin")
		piece(V(w, ASSIS - 0.4, 0.3), R * N(0, (ASSIS - 0.4) / 2, -1.9), sombre, M.SmoothPlastic, "Banc")
		piece(V(w, 9.4, 0.3), R * N(0, 5.2, -0.3), sombre, M.SmoothPlastic, "Casier")
		piece(V(w + 0.4, 0.4, 1.9), R * N(0, 10, -1.1), bois, M.WoodPlanks, "Casier")
		piece(V(w, 0.12, 0.16), R * N(0, 9.74, -1.7), rgb(255, 238, 205), M.Neon, "Led")
		piece(V(w, 0.22, 1.7), R * N(0, 8.3, -1.1), bois, M.WoodPlanks, "Casier")
		piece(V(w + 0.4, 2.2, 0.3), R * N(0, 11.4, -0.3), c.c1, M.SmoothPlastic, "Frise")
		for i = 0, n do
			piece(V(0.28, 8.4, 1.8), R * N((i - n / 2) * 3.9, 5.7, -1.1), bois, M.WoodPlanks, "Casier")
		end
		for i = 1, n do
			local x = (i - n / 2 - 0.5) * 3.9
			if pieces then
				for _, nom in { "Maillot", "MancheLeft", "MancheRight" } do
					local s = pieces:FindFirstChild(nom)
					local p = s and s:Clone()
					if p then
						p.Anchored, p.CastShadow, p.TextureID = true, false, "rbxassetid://" .. (Images.Kits[club] or "")
						p.CFrame = R * N(x, 1.35, -1.05) * A(0, if i % 2 == 0 then PI else 0.12, 0) * s.CFrame
						p:SetAttribute("Pendu", nom)
						p.Parent = monde
					end
				end
			end
			piece(V(1.5, 0.1, 0.1), R * N(x, 7.2, -1.0), rgb(190, 196, 206), M.Metal, "Cintre")
			if i % 3 ~= 0 then
				piece(V(1.7, 0.7, 1.1), R * N(x + 0.4, 8.75, -1.1), if i % 2 == 0 then c.c2 else rgb(70, 76, 92), M.Fabric, "Sac")
			end
		end
	end
	rangee(F * N(0, 0, 17.4), 10)
	rangee(F * N(23.4, 0, 2) * A(0, PI / 2, 0), 6)
	rangee(F * N(-23.4, 0, 6) * A(0, -PI / 2, 0), 4)
	-- Le tableau tactique
	local T = F * N(-22.9, 6.2, -9.5) * A(0, -PI / 2, 0)
	piece(V(11.4, 7, 0.3), T, rgb(20, 22, 28), M.SmoothPlastic, "Cadre")
	local ecran = piece(V(10.8, 6.4, 0.2), T * N(0, 0, -0.2), rgb(28, 92, 58), M.SmoothPlastic, "Tableau")
	local g = panneau(ecran, Enum.NormalId.Front, 40)
	g.LightInfluence = 0
	local fond = Style.creer("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(24, 98, 60), BorderSizePixel = 0 }, g)
	for _, x in { { 0.5, 0.5, 0.004, 0.94 }, { 0.03, 0.5, 0.004, 0.94 }, { 0.97, 0.5, 0.004, 0.94 }, { 0.5, 0.03, 0.944, 0.007 }, { 0.5, 0.97, 0.944, 0.007 } } do
		Style.creer("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x[1], x[2]), Size = UDim2.fromScale(x[3], x[4]), BackgroundColor3 = Style.Blanc, BackgroundTransparency = 0.3, BorderSizePixel = 0 }, fond)
	end
	for eq, k in { c, Clubs.parId[autre] } do
		for i, x in { { 0.07, 0.5 }, { 0.2, 0.18 }, { 0.17, 0.4 }, { 0.17, 0.6 }, { 0.2, 0.82 }, { 0.31, 0.3 }, { 0.29, 0.5 }, { 0.31, 0.7 }, { 0.43, 0.2 }, { 0.45, 0.5 }, { 0.43, 0.8 } } do
			local r = Style.creer("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(if eq == 1 then x[1] else 1 - x[1], x[2]), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = k.c1, BorderSizePixel = 0 }, fond)
			Style.arrondir(r, "rond")
			Style.contour(r, k.c2, 3)
		end
	end
	-- Au milieu : les ballons, les bouteilles
	piece(V(3, 0.3, 3), F * N(11, 0.15, -9), rgb(60, 66, 80), M.Metal, "Caisse")
	for i = 0, 4 do
		boule(F * N(10.3 + i % 2 * 1.05 + i // 4 * 0.5, 0.8 + i // 4 * 0.8, -9.5 + i // 2 % 2 * 1.05))
	end
	piece(V(3.4, 2.6, 2), F * N(17, 1.3, -14), rgb(40, 110, 200), M.SmoothPlastic, "Glaciere")
	for i = 0, 5 do
		rond(0.36, 1.1, F * N(16 + i * 0.42, 3.15, -14), rgb(190, 226, 250), M.Glass, "Bouteille")
		rond(0.2, 0.2, F * N(16 + i * 0.42, 3.8, -14), c.c1, M.SmoothPlastic, "Bouteille")
	end
	local l = {}
	local ROLES = { { -13.6, "coudes" }, { -9.75, "lacets" }, { -5.85, "adosse" }, { -1.95, "applaudit" }, { 5.85, "lacets" }, { 9.75, "coudes" }, { 13.6, "adosse" } }
	for i, x in ROLES do
		l[i] = { a = acteur(club, i + 1), r = x[2], cf = F * N(x[1], 0, 14.55) }
	end
	table.insert(l, { a = acteur("GAR1", 10), r = "coudes", cf = F * N(20.4, 0, 4) * A(0, PI / 2, 0) })
	table.insert(l, { a = acteur(club, 13), r = "applaudit", cf = F * N(20.4, 0, -4) * A(0, PI / 2, 0) })
	local moiMeme = acteur(club, 1, nil, nil, true)
	local coach = acteur(club, 6, rgb(42, 46, 58), "Veste")
	local balle = ballon()
	local sc = { nom = "VESTIAIRE", pluie = false }
	function sc.image(s)
		for _, x in l do
			jouer(x.a, assis(x.a, s, x.r), x.cf)
		end
		local pose, b = jongle(moiMeme, s)
		local ici = F * N(4.5, 0, 4.5) * A(0, 0.35, 0)
		jouer(moiMeme, pose, ici)
		balle(ici * N(b) * A(s * 5, 0, 0))
		jouer(coach, debout(coach, s, { Neck = { 0, 18, 0 }, RightShoulder = { 78 + sin(s * 2.1) * 10, 0, 20 + sin(s * 1.3) * 12 }, RightElbow = { 16 + sin(s * 2.1) * 10, 0, 0 }, LeftShoulder = { 10, 0, -4 }, LeftElbow = { 50, 0, 20 } }), F * N(-15.5, 0, -7.5) * A(0, PI + 0.9, 0))
	end
	sc.plans = {
		{ 6, function(s)
			return F * CFrame.lookAt(V(13 - s * 1.1, 6.6 - s * 0.12, -14.5 + s * 0.35), V(-1.5 - s * 0.2, 3.9, 9)), 58
		end },
		{ 6, function(s)
			local x = -13 + s * 1.9
			return F * CFrame.lookAt(V(x + 3.2, 4.3, 4.6), V(x - 0.4, 3.7, 14.6)), 44
		end },
	}
	return sc
end

------------------------------------------------ mise en scène
local ORDRE = { "terrain", "couloir", "vestiaire", "pluie" }
local FONDU = 0.3
local decor, quoi, numero, plan, debut, dernier = nil, nil, 1, 1, 0, 0
local function vider()
	if monde then
		monde:Destroy()
	end
	monde, decor, quoi = nil, nil, nil
	table.clear(C.acteurs)
end
local function rival(club) -- l'adversaire du couloir : un club de la même ligue, jamais de la même couleur
	local c = Clubs.parId[club]
	local mieux, note = nil, -1
	for i, k in c.ligue.clubs do
		if k.id ~= club then
			local n = math.min(1, Clubs.ecart(k.c1, c.c1)) + (i * 7 % 5) * 0.05
			if n > note then
				mieux, note = k.id, n
			end
		end
	end
	return mieux
end
local function monter(nom, club, autre)
	vider()
	monde = Instance.new("Model")
	monde.Name = "Coulisses"
	decor = if nom == "terrain" or nom == "pluie" then terrain(club, nom == "pluie") elseif nom == "couloir" then couloir(club, autre) else vestiaire(club, autre)
	monde.Parent = workspace
	quoi = nom .. club .. autre
end
function C.suivante(n)
	numero = (numero - 1 + (n or 1)) % #ORDRE + 1
	plan, debut = 1, nil
end
function C.aller(nom, k)
	numero, plan, debut = table.find(ORDRE, nom) or 1, k or 1, nil
end
function C.fermer()
	if monde then
		vider()
	end
	C.voile, C.pluie, C.nom, debut = 0, false, "", nil
end
-- À chaque image : rend où est la caméra et son angle, ou nil si les modèles ne sont pas encore là
function C.image(t, club, autre)
	if not Corps.pret() or not Clubs.parId[club] then
		return nil
	end
	autre = if autre and Clubs.parId[autre] and autre ~= club then autre else rival(club)
	local nom = ORDRE[numero]
	if quoi ~= nom .. club .. autre then
		if not debut or not decor then
			debut = t
		end
		monter(nom, club, autre)
	end
	debut = debut or t
	local s = t - debut
	local p = decor.plans[plan]
	if s >= p[1] then
		plan += 1
		if plan > #decor.plans then
			C.suivante(1)
			debut = t
			monter(ORDRE[numero], club, autre)
		end
		debut, s = t, 0
		p = decor.plans[plan]
	end
	decor.image(s, plan)
	C.nom, C.pluie, C.plan = decor.nom, decor.pluie, plan
	-- Fondu au noir quand on change de lieu, coupe franche entre deux plans
	local entree = if plan == 1 then 1 - doux(s / FONDU) else 0
	local sortie = if plan == #decor.plans then doux((s - p[1] + FONDU) / FONDU) else 0
	C.voile = math.max(entree, sortie)
	return p[2](s)
end
return C
