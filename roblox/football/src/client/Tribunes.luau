-- Construit le stade choisi sur le téléphone du joueur : tribunes, toit, ville autour, ciel et lumière.
-- Rien ne passe par le réseau : on peut donc changer de stade d'un doigt, même en plein match.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Lighting = game:GetService("Lighting")
local Config = require(Shared:WaitForChild("Config"))
local Images = require(Shared:WaitForChild("Images"))
local Stades = require(Shared:WaitForChild("Stades"))
local Foule = require(Shared:WaitForChild("Foule"))
local L, W = Config.DemiLongueur, Config.DemiLargeur
local V, A, M, rgb, N = Vector3.new, CFrame.Angles, Enum.Material, Color3.fromRGB, CFrame.new
local X0, Z0 = W + 22, L + 28 -- pied des tribunes
local BLANC = rgb(238, 241, 246)
local Face = Enum.NormalId
local Tribunes = { actuel = nil }
local monde, S, faites = nil, nil, 0

local function finir(p, taille, cf, couleur, matiere, nom, props)
	p.Size, p.CFrame, p.Color, p.Material, p.Name = taille, cf, couleur, matiere or M.SmoothPlastic, nom or "Bloc"
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	for cle, v in props or {} do
		p[cle] = v
	end
	p.Parent = monde
	faites += 1
	if faites % 160 == 0 then -- le jeu reste fluide pendant la construction
		task.wait()
	end
	return p
end
local function piece(taille, cf, couleur, matiere, nom, props)
	return finir(Instance.new("Part"), taille, cf, couleur, matiere, nom, props)
end
local function coin(taille, cf, couleur, matiere, nom)
	return finir(Instance.new("WedgePart"), taille, cf, couleur, matiere, nom)
end
local function texture(p, face, image, u, v, props)
	local t = Instance.new("Texture")
	t.Face, t.Texture, t.StudsPerTileU, t.StudsPerTileV = face, "rbxassetid://" .. image, u, v
	for cle, x in props or {} do
		t[cle] = x
	end
	t.Parent = p
end
local function barre(a, b, d, c, matiere)
	return piece(V(d, d, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), c or BLANC, matiere or M.Metal, "Charpente")
end
local function tube(a, b, d, c, matiere)
	return piece(V((b - a).Magnitude, d, d), CFrame.lookAt((a + b) / 2, b) * A(0, math.pi / 2, 0), c, matiere or M.Metal, "Charpente", { Shape = Enum.PartType.Cylinder })
end

------------------------------------------------ plan : quatre côtés droits et des coins arrondis
-- cf : pied de la tribune, -Z vers le terrain ; large(r) : longueur du tronçon à un recul donné
local function plan()
	local l, R = {}, S.rayon
	local dx, dz = X0 - R, Z0 - R
	for _, s in { 1, -1 } do
		table.insert(l, { genre = "long", s = s, cf = CFrame.lookAt(V(X0 * s, 0, 0), V(0, 0, 0)), large = function() return 2 * dz end })
		table.insert(l, { genre = "court", s = s, cf = CFrame.lookAt(V(0, 0, Z0 * s), V(0, 0, 0)), large = function() return 2 * dx end })
	end
	if S.coin == 0 then
		return l
	end
	local pas = math.pi / 2 / S.coin
	for q = 0, 3 do
		local sx, sz = if q == 0 or q == 3 then 1 else -1, if q < 2 then 1 else -1
		for k = 1, S.coin do
			local a = q * math.pi / 2 + (k - 0.5) * pas
			local dir, c = V(math.cos(a), 0, math.sin(a)), V(dx * sx, 0, dz * sz)
			local f = 2 * math.tan(pas / 2)
			table.insert(l, { genre = "coin", s = sz, q = q, k = k, cf = CFrame.lookAt(c + dir * R, c), large = function(r) return f * (R + r) end })
		end
	end
	return l
end
local function etages(t)
	if t.genre == "court" and t.s == -1 and S.sud then
		return S.sud
	elseif t.genre == "long" and t.s == 1 and S.grande then
		return S.grande
	end
	return S.etages
end
local function sommet(t)
	local e = etages(t)
	e = e[#e]
	return e.r + e.n * e.dr, e.y + e.n * e.dy
end
-- Plaque inclinée entre deux reculs et deux hauteurs ; `ep` d'épaisseur, le dessus passe par les deux points
local function plaque(t, r1, y1, r2, y2, ep, couleur, matiere, nom, props, larg)
	local a, b = V(0, y1, r1), V(0, y2, r2)
	return piece(V(larg or t.large(math.max(r1, r2)) + 0.2, ep, (b - a).Magnitude), t.cf * CFrame.lookAt((a + b) / 2, a) * N(0, -ep / 2, 0), couleur, matiere, nom, props)
end

------------------------------------------------ gradins et public
local foule = nil
-- Premier rang : de vrais supporters en 3D, coude à coude
local function rangee3D(t, r, sol, long, club, no)
	local n = math.max(1, math.floor(long / Foule.Large + 0.12))
	for k = 1, n do
		local g = (k * 3 + no * 2) % Foule.Groupes
		local cf = t.cf * N((k - (n + 1) / 2) * long / n, sol, r)
		for _, nom in { "Gens", "Couleurs" } do
			local m = foule:FindFirstChild(nom .. g):Clone()
			m.CFrame = cf * m.CFrame
			m.Name = "Fan"
			m:SetAttribute("Phase", k * 1.7 + no)
			m:SetAttribute("Rang", k)
			m:SetAttribute("Groupe", nom .. g)
			if nom == "Couleurs" then
				m:SetAttribute("Club", club)
			end
			m.Parent = monde
			faites += 1
		end
	end
	if faites % 160 < 30 then
		task.wait()
	end
end
-- Grands drapeaux agités au milieu des supporters, surtout derrière les buts
local function drapeaux(t, e)
	local long = t.large(e.r)
	local n = if t.genre == "court" then 9 elseif t.genre == "long" then 6 else 0
	for k = 1, n do
		local i = 2 + (k * 5) % math.max(3, math.min(e.n - 2, 9))
		local o = t.cf * N((k - (n + 1) / 2) * long / n, e.y + i * e.dy + 3.4, e.r + i * e.dr - 1)
		local grand = if t.genre == "court" then 1.25 else 1
		local hampe = piece(V(0.22, 11 * grand, 0.22), o * N(0, 4.5 * grand, 0), rgb(226, 226, 220), nil, "Hampe")
		hampe:SetAttribute("Phase", k * 2.1 + t.s)
		for j = 0, 1 do -- deux bandes : première et deuxième couleur du club
			local d = piece(V(8 * grand, 2.6 * grand, 0.12), o * N(4.1 * grand, (8.6 - j * 2.6) * grand, 0), BLANC, M.Fabric, "Drapeau")
			d:SetAttribute("Club", 1)
			d:SetAttribute("Bande", j)
			d:SetAttribute("Phase", k * 2.1 + t.s)
		end
	end
end
-- Le tifo : une bâche qui couvre le virage pendant la présentation des équipes
local function tifos(l)
	for _, t in l do
		if t.genre == "court" then
			local e = etages(t)[1]
			local n = math.min(e.n, 22)
			local a, b = V(0, e.y + 7.4, e.r - 1), V(0, e.y + n * e.dy + 6.6, e.r + n * e.dr)
			local larg = math.min(t.large(0) - 16, 150)
			local bas, sommet3 = t.cf * a, t.cf * b
			local x = t.cf.RightVector
			local u = (sommet3 - bas).Unit
			local p = piece(V(larg, (b - a).Magnitude, 0.2), CFrame.fromMatrix((bas + sommet3) / 2, x, u), BLANC, nil, "Tifo", { Transparency = 1 })
			p:SetAttribute("Ratio", larg / (b - a).Magnitude)
		end
	end
end
local function gradins(l)
	for no, t in l do
		local E = etages(t)
		for ne, e in E do
			local fin, haut = e.r + e.n * e.dr, e.y + e.n * e.dy
			local hyp = math.sqrt(e.dr ^ 2 + e.dy ^ 2)
			local c = if S.siege2 and (ne % 2 == 0 or #E == 1 and t.genre == "court") then S.siege2 else S.siege
			local d = plaque(t, e.r, e.y, fin, haut, 1, rgb(90, 94, 104), M.Concrete, "Gradin")
			texture(d, Face.Top, Images.Sieges, 10.8, hyp * 4, { Color3 = c })
			-- balcon, liseré lumineux, loges vitrées
			local bas = t.large(e.r) + 0.5
			piece(V(bas, e.mur, 0.8), t.cf * N(0, e.y + 0.6 - e.mur / 2, e.r - 0.4), S.balcon, M.SmoothPlastic, "Balcon")
			if ne > 1 or t.genre == "long" then
				piece(V(bas, if ne > 1 then 1.1 else 0.35, 0.3), t.cf * N(0, e.y - (if ne > 1 then 1 else 0.1), e.r - 0.9), S.ruban, M.Neon, "Ruban")
			end
			if e.loges then
				piece(V(bas, 3.6, 0.3), t.cf * N(0, e.y + 0.6 - e.mur + 2.2, e.r - 0.8), rgb(255, 214, 150), M.Neon, "Loges")
			end
			-- supporters : les personnes, puis leurs maillots teints aux couleurs du club
			for i = 1, e.n do
				local r = e.r + (i - 0.45) * e.dr
				local long = t.large(r)
				if long < 3 then
					continue
				end
				local club = if t.genre == "coin" and t.q == 0 then 2 else 1 -- un coin pour les visiteurs
				local sol = e.y + (i - 0.45) * e.dy
				if i == 1 and ne == 1 and foule and long > 9.5 then
					rangee3D(t, r, sol, long, club, no)
					continue
				end
				local q = piece(V(long, 5.375, 0.1), t.cf * N(0, sol + 3.2, r), BLANC, nil, "Public", { Transparency = 1 })
				q:SetAttribute("Club", club)
				q:SetAttribute("Rang", i + ne * 5)
				local k, dec = (i + no + ne) % 3 + 1, (i * 7.7 + no * 9.1) % 23
				texture(q, Face.Front, Images.Gens[k], 23, 5.375, { OffsetStudsU = dec, Color3 = rgb(222, 224, 230), Name = "Gens" })
				texture(q, Face.Front, Images.Maillots[k], 23, 5.375, { OffsetStudsU = dec, Name = "Maillots", ZIndex = 2 })
			end
			if ne == 1 then
				drapeaux(t, e)
			end
			-- allées et sorties
			local m = t.large(e.r)
			local nb = if t.genre == "coin" then 0 else math.floor(m / 34)
			for k = 0, nb do
				local x = if nb == 0 then 0 else (k / nb - 0.5) * (m - 4)
				if t.genre == "coin" and (m < 12 or S.coin == 1) then
					break
				end
				plaque(t, e.r + 0.3, e.y + 1.5, fin, haut + 1.5, 0.4, rgb(170, 174, 182), M.Concrete, "Escalier", nil, 2.8).CFrame *= N(x, 0, 0)
				if k > 0 and k % 2 == 1 and e.n > 7 then
					local xs = x - m / nb / 2
					local i = math.floor(e.n * 0.42)
					local o = t.cf * N(xs, e.y + i * e.dy, e.r + i * e.dr)
					piece(V(7.4, 5.6, 5), o * N(0, 2.2, 1), rgb(196, 198, 204), M.Concrete, "Sortie")
					piece(V(4.4, 4.4, 0.3), o * N(0, 1.6, -1.6), rgb(64, 68, 78), nil, "Sortie")
				end
			end
		end
	end
end
-- Le mur derrière le dernier rang
local function fonds(l, plus)
	for _, t in l do
		local r, y = sommet(t)
		piece(V(t.large(r) + 0.6, y + plus, 1.5), t.cf * N(0, (y + plus) / 2, r + 1.2), S.beton, M.Concrete, "Mur")
		if S.coin == 0 then -- pignons des tribunes séparées
			for _, x in { -1, 1 } do
				for _, e in etages(t) do
					local h = e.n * e.dy
					coin(V(1, h, e.n * e.dr), t.cf * N(x * (t.large(0) / 2 + 0.5), e.y + h / 2 - 0.3, e.r + e.n * e.dr / 2), S.beton, if S.ville == "Briques" then M.Brick else M.Concrete, "Pignon")
					piece(V(1, e.y, e.n * e.dr), t.cf * N(x * (t.large(0) / 2 + 0.5), e.y / 2, e.r + e.n * e.dr / 2), S.beton, if S.ville == "Briques" then M.Brick else M.Concrete, "Pignon")
				end
			end
		end
	end
end

------------------------------------------------ toits
local Toits = {}
local function projecteurs(t, r, y, pas)
	local m = t.large(r)
	local n = math.max(1, math.floor(m / pas))
	for k = 1, n do
		piece(V(7, 1.6, 0.8), t.cf * N((k - (n + 1) / 2) * m / n, y, r) * A(0.7, 0, 0), rgb(250, 252, 255), M.Neon, "Projecteur")
	end
end
-- arches blanches et voiles tendues
function Toits.Arches(l)
	for _, t in l do
		if t.genre == "coin" then
			continue
		end
		local long, h1, h2 = t.large(0) + 92, 92, if t.genre == "long" then 130 else 120
		local n = math.floor(long / 26)
		local function haut(k)
			return h1 + (h2 - h1) * math.sin(k / n * math.pi)
		end
		for k = 0, n - 1 do
			local x1, x2, y1, y2 = -long / 2 + long * k / n, -long / 2 + long * (k + 1) / n, haut(k), haut(k + 1)
			local bande = { { 26, 0 }, { 60, 5 }, { 104, -8 } }
			for i = 1, 2 do
				local p, q = bande[i], bande[i + 1]
				local a, b = V((x1 + x2) / 2, (y1 + y2) / 2 + p[2], p[1]), V((x1 + x2) / 2, (y1 + y2) / 2 + q[2], q[1])
				piece(V(math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) + 0.6, 0.5, (b - a).Magnitude + 0.4), t.cf * CFrame.lookAt((a + b) / 2, b) * A(0, 0, -math.atan2(y2 - y1, x2 - x1)), if (k + i) % 2 == 0 then rgb(238, 241, 247) else rgb(220, 226, 237), nil, "Toit")
			end
			local p1, p2, q1, q2 = t.cf * V(x1, y1, 26), t.cf * V(x2, y2, 26), t.cf * V(x1, y1 + 6, 27), t.cf * V(x2, y2 + 6, 27)
			barre(p1, p2, 0.9)
			barre(q1, q2, 0.9)
			barre(p1, q2, 0.4)
			if k % 2 == 0 then
				piece(V(6, 1.8, 0.7), t.cf * N((x1 + x2) / 2, (y1 + y2) / 2 - 1.8, 26) * A(0.7, 0, 0), rgb(250, 252, 255), M.Neon, "Projecteur")
			end
		end
	end
end
-- anneau continu : toit plein, nervures de béton qui le traversent, lumière au bord
function Toits.Nervures(l)
	local h = S.haut
	for i, t in l do
		local rf = sommet(t)
		local d = 0.05 * (i % 2)
		plaque(t, 16, h - 1 + d, 46, h + 4 + d, 2, rgb(214, 216, 220), nil, "Toit")
		plaque(t, 46, h + 4 + d, rf + 8, h + 1 + d, 2, rgb(196, 198, 204), nil, "Toit")
		local m = t.large(16)
		piece(V(m + 0.3, 3.4, 1), t.cf * N(0, h - 1.6, 15.6), rgb(34, 42, 66), nil, "Toit")
		piece(V(m + 0.3, 0.7, 0.4), t.cf * N(0, h - 3, 15), rgb(250, 252, 255), M.Neon, "Projecteur")
		projecteurs(t, 22, h - 3.4, 30)
		local n = if t.genre == "coin" then 1 else math.floor(m / 30)
		for k = 1, n do
			local x = (k - (n + 1) / 2) * m / n
			barre(t.cf * V(x, h + 2.6, 20), t.cf * V(x, h + 7, 48), 2.4, rgb(226, 224, 218), M.Concrete)
			barre(t.cf * V(x, h + 7, 47), t.cf * V(x, h + 2, rf + 10), 2.4, rgb(226, 224, 218), M.Concrete)
			barre(t.cf * V(x, h + 2, rf + 10), t.cf * V(x, 0, rf + 20), 2.8, rgb(206, 204, 198), M.Concrete)
		end
	end
end
-- toits plats suspendus à de grands mâts de couleur
function Toits.Mats(l)
	local h = S.haut
	for i, t in l do
		local rf = sommet(t)
		plaque(t, 14, h + 3 + i * 0.02, rf + 4, h - 3 + i * 0.02, 1.4, rgb(58, 60, 66), nil, "Toit")
		if t.genre == "coin" then
			continue
		end
		local m = t.large(0)
		piece(V(m + 24, 3, 1.4), t.cf * N(0, h + 2, 13.4), S.accent, nil, "Toit")
		projecteurs(t, 18, h - 0.4, 26)
		for _, x in { -1, 1 } do
			local q = x * (m / 2 - (if t.genre == "long" then 26 else 8))
			local tete = t.cf * V(q, h + 46, rf - 14)
			tube(t.cf * V(q, 0, rf + 12), tete, 4, S.accent)
			for _, c in { { q, 14 }, { q - 30, 16 }, { q + 30, 16 }, { q, 46 } } do
				barre(tete, t.cf * V(c[1], h + 3, c[2]), 0.6, S.accent)
			end
		end
		for k = -5, 5 do
			barre(t.cf * V(k * m / 11, h + 1, 14), t.cf * V(k * m / 11, h - 5, rf + 2), 1, rgb(150, 152, 158))
		end
	end
end
-- tours cylindriques à anneaux, énormes poutres rouges posées dessus
function Toits.Poutres(l)
	local h = S.haut
	for i, t in l do
		local rf = sommet(t)
		plaque(t, 20, h + i * 0.02, rf + 6, h + 5 + i * 0.02, 1, rgb(208, 218, 228), M.Glass, "Toit", { Transparency = 0.45 })
		if t.genre == "coin" then
			continue
		end
		projecteurs(t, 24, h - 2.6, 32)
		local m = t.large(0)
		for k = -6, 6 do
			barre(t.cf * V(k * m / 13, h - 1.4, 19), t.cf * V(k * m / 13, h + 3.4, rf + 4), 1, rgb(230, 230, 228))
		end
		-- poutre en treillis au-dessus du bord du toit
		local y1, y2, r, bout = h + 5, h + 17, 40, m / 2 + 58
		for _, y in { y1, y2 } do
			piece(V(2 * bout, 2.6, 2.6), t.cf * N(0, y, r), S.accent, M.Metal, "Charpente")
		end
		local n = math.floor(bout / 12)
		for k = -n, n - 1 do
			local a, b = V(k * bout / n, if k % 2 == 0 then y1 else y2, r), V((k + 1) * bout / n, if k % 2 == 0 then y2 else y1, r)
			barre(t.cf * a, t.cf * b, 1.5, S.accent)
		end
	end
	for _, x in { -1, 1 } do -- onze tours : quatre géantes aux coins, sept plus fines autour
		for _, z in { -1, 1 } do
			local o = V((X0 + 58) * x, 0, (Z0 + 58) * z)
			piece(V(h + 26, 34, 34), N(o + V(0, (h + 26) / 2, 0)) * A(0, 0, math.pi / 2), S.beton, M.Concrete, "Tour", { Shape = Enum.PartType.Cylinder })
			for k = 1, 9 do
				piece(V(1.6, 36.5, 36.5), N(o + V(0, k * 13, 0)) * A(0, 0, math.pi / 2), rgb(150, 144, 134), M.Concrete, "Tour", { Shape = Enum.PartType.Cylinder })
			end
		end
	end
	for _, o in { V(X0 + 96, 0, -70), V(X0 + 96, 0, 70), V(-X0 - 96, 0, -70), V(-X0 - 96, 0, 70), V(-46, 0, Z0 + 96), V(46, 0, Z0 + 96), V(0, 0, -Z0 - 96) } do
		piece(V(h + 8, 16, 16), N(o + V(0, h / 2 + 4, 0)) * A(0, 0, math.pi / 2), S.beton, M.Concrete, "Tour", { Shape = Enum.PartType.Cylinder })
	end
end
-- cuvette ouverte : seule la tribune officielle est couverte
function Toits.Tribune(l)
	local h = S.haut
	for _, t in l do
		local rf, yf = sommet(t)
		local m = t.large(rf)
		piece(V(m + 0.6, 1.2, 2.4), t.cf * N(0, yf + 5.4, rf + 1), BLANC, nil, "Toit") -- corniche
		if t.genre ~= "coin" then
			for k = -4, 4 do -- drapeaux au sommet
				local p = t.cf * V(k * m / 9, yf + 5, rf + 1)
				barre(p, p + V(0, 15, 0), 0.5, BLANC)
				local q = piece(V(0.2, 5, 8), N(p + V(0, 12, 4)), if k % 2 == 0 then S.siege else S.siege2, M.Fabric, "Fanion")
				q:SetAttribute("Club", 1)
			end
		end
		if t.genre == "long" and t.s == 1 then
			plaque(t, 40, h + 14, rf + 8, h + 2, 2, BLANC, nil, "Toit", nil, m - 40)
			piece(V(m - 40, 4, 1), t.cf * N(0, h + 13, 39.6), S.siege, nil, "Toit")
			projecteurs(t, 44, h + 10, 34)
			for k = -4, 4 do
				local x = k * (m - 50) / 8
				barre(t.cf * V(x, h + 11, 42), t.cf * V(x, h, rf + 4), 1.4, rgb(200, 204, 212))
				barre(t.cf * V(x, h + 2, rf + 6), t.cf * V(x, yf, rf + 1), 2, rgb(200, 204, 212))
			end
		end
	end
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			Tribunes.pylone(V((X0 + 92) * x, 0, (Z0 + 92) * z), 170)
		end
	end
end
-- quatre toits de tôle à fronton, sur poteaux
function Toits.Pignons(l)
	for _, t in l do
		local rf, yf = sommet(t)
		local m = t.large(0) + 4
		local h = yf + 13
		plaque(t, 3, h - 2, rf * 0.55, h + 7, 0.8, rgb(78, 84, 96), M.CorrodedMetal, "Toit", nil, m).Material = M.Metal
		plaque(t, rf * 0.55, h + 7, rf + 4, h - 2, 0.8, rgb(66, 72, 84), M.Metal, "Toit", nil, m)
		piece(V(m, 4.6, 0.8), t.cf * N(0, h - 2, 2.6), S.balcon, nil, "Toit")
		piece(V(m, 0.5, 0.3), t.cf * N(0, h - 4, 2.1), BLANC, nil, "Toit")
		piece(V(m, 14, 1.4), t.cf * N(0, yf + 6, rf + 2), S.beton, M.Brick, "Mur")
		for _, x in { -1, 1 } do -- fronton triangulaire
			local w = rf * 0.55 - 3
			coin(V(0.8, 9, w), t.cf * N(x * m / 2, h + 2, 3 + w / 2), S.balcon, nil, "Pignon")
			local w2 = rf + 4 - rf * 0.55
			coin(V(0.8, 9, w2), t.cf * N(x * m / 2, h + 2, rf + 4 - w2 / 2) * A(0, math.pi, 0), S.balcon, nil, "Pignon")
		end
		local n = math.floor(m / 42)
		for k = 0, n do
			local x, r = (k / n - 0.5) * (m - 6), math.min(26, rf * 0.6)
			barre(t.cf * V(x, 4, r), t.cf * V(x, h + 3, r), 1, BLANC)
		end
		projecteurs(t, 6, h - 4.4, 52)
	end
end
-- petit stade : la grande tribune a un toit, les autres le ciel
function Toits.Simple(l)
	for _, t in l do
		local rf, yf = sommet(t)
		local m = t.large(0) + 2
		if t.genre == "long" and t.s == 1 then
			plaque(t, 4, yf + 15, rf + 4, yf + 9, 0.8, rgb(206, 210, 214), M.Metal, "Toit", nil, m)
			piece(V(m, 3.4, 0.6), t.cf * N(0, yf + 14, 3.8), S.balcon, nil, "Toit")
			projecteurs(t, 8, yf + 12.4, 40)
			for k = 0, 7 do
				local x = (k / 7 - 0.5) * (m - 6)
				barre(t.cf * V(x, yf + 13, 6), t.cf * V(x, yf + 7, rf + 2), 0.9, rgb(120, 126, 134))
				barre(t.cf * V(x, 0, rf + 2), t.cf * V(x, yf + 9, rf + 2), 1.4, rgb(120, 126, 134))
			end
			piece(V(m, 14, 0.6), t.cf * N(0, yf + 3, rf + 3), rgb(190, 194, 198), M.Metal, "Mur")
		else
			for k = 0, math.floor(m / 12) do -- garde-corps
				local x = -m / 2 + k * 12
				barre(t.cf * V(x, yf, rf + 0.4), t.cf * V(x, yf + 4.4, rf + 0.4), 0.35, S.balcon)
			end
			for _, y in { 2.4, 4.4 } do
				piece(V(m, 0.35, 0.35), t.cf * N(0, yf + y, rf + 0.4), S.balcon, M.Metal, "Charpente")
			end
		end
	end
end
-- enveloppe de coussins lumineux, en losanges décalés
function Toits.Coussins(l)
	local h = S.haut
	local profil = { { 18, 0 }, { 34, 7 }, { 54, 11 }, { 76, 9 }, { 98, 0 } }
	for i, t in l do
		for j = 1, 4 do
			local a, b = profil[j], profil[j + 1]
			local n = if t.genre == "coin" then 1 elseif t.genre == "long" then 12 else 7
			local m = t.large(b[1])
			for k = 1, n do
				local rouge = (k + j + (t.k or 0)) % 2 == 0
				plaque(t, a[1], h + a[2], b[1], h + b[2], 1.4, if rouge then S.accent else rgb(236, 240, 248), if rouge then M.Neon else M.SmoothPlastic, "Toit", { Transparency = if rouge then 0.35 else 0.12 }, m / n - 0.7).CFrame *= N((k - (n + 1) / 2) * m / n, 0, 0)
			end
		end
		local m = t.large(18)
		piece(V(m + 0.3, 2.6, 0.8), t.cf * N(0, h - 1, 17.6), rgb(230, 234, 242), nil, "Toit")
		piece(V(m + 0.3, 0.6, 0.4), t.cf * N(0, h - 2.6, 17.2), S.accent, M.Neon, "Ruban")
		projecteurs(t, 24, h - 1.4, 34)
	end
end

------------------------------------------------ autour du stade
function Tribunes.pylone(o, h)
	local dir = CFrame.lookAt(o * V(1, 0, 1) + V(0, h, 0), V(0, 0, 0))
	for _, x in { -2.6, 2.6 } do
		barre(o + dir.RightVector * x, o + V(0, h, 0) + dir.RightVector * x, 1.1, rgb(176, 182, 190))
	end
	for k = 1, math.floor(h / 14) do
		barre(o + V(0, k * 14 - 14, 0) + dir.RightVector * -2.6, o + V(0, k * 14, 0) + dir.RightVector * 2.6, 0.5, rgb(176, 182, 190))
	end
	piece(V(22, 14, 1.2), dir, rgb(60, 66, 76), M.Metal, "Pylone")
	for i = -1, 1 do
		for j = -2, 2 do
			piece(V(3.4, 3.4, 0.6), dir * N(j * 4.2, i * 4.4, -0.8), rgb(255, 250, 236), M.Neon, "Projecteur")
		end
	end
end
local function ville()
	local hasard = Random.new(11)
	local briques = S.ville == "Briques"
	local function rue(cf, long)
		local x = -long / 2
		while x < long / 2 do
			local w = hasard:NextInteger(24, 40)
			local h = if briques then hasard:NextInteger(30, 40) else hasard:NextInteger(56, 118)
			local ton = hasard:NextNumber(0.78, 1)
			local c = if briques then Color3.new(0.66 * ton, 0.4 * ton, 0.32 * ton) else Color3.new(ton, 0.96 * ton, 0.9 * ton)
			local recul = hasard:NextNumber(0, 12)
			local p = piece(V(w - 1, h, 30), cf * N(x + w / 2, h / 2, 15 + recul), c, if briques then M.Brick else M.Concrete, "Immeuble")
			texture(p, Face.Front, Images.Facade, 34, 34, { Color3 = c })
			if briques then -- toits d'ardoise
				coin(V(w - 1, 13, 15), cf * N(x + w / 2, h + 6.5, 7.5 + recul), rgb(70, 74, 84), M.Slate, "Immeuble")
				coin(V(w - 1, 13, 15), cf * N(x + w / 2, h + 6.5, 22.5 + recul) * A(0, math.pi, 0), rgb(70, 74, 84), M.Slate, "Immeuble")
			else
				piece(V(w + 0.6, 2, 31), cf * N(x + w / 2, h + 1, 15 + recul), rgb(120, 124, 132), M.Concrete, "Immeuble")
			end
			x += w
		end
	end
	for _, s in { 1, -1 } do
		rue(CFrame.lookAt(V((X0 + 112) * s, 0, 0), V(0, 0, 0)), 2 * Z0 + 150)
		rue(CFrame.lookAt(V(0, 0, (Z0 + 78) * s), V(0, 0, 0)), 2 * X0 + 130)
	end
end
local function ecrans(l)
	for _, t in l do
		if t.genre == "court" and not (t.s == -1 and S.sud) then
			local cf = CFrame.lookAt(t.cf * V(0, if S.ecran then S.ecran[1] else S.fondY + 6, if S.ecran then S.ecran[2] else 64), V(0, 34, 0))
			if S.coin == 0 then -- petit écran sur pieds, à côté du virage
				cf = CFrame.lookAt(t.cf * V(X0 - 2, 30, 14), V(0, 14, 0)) * N(0, 0, 0)
				for _, x in { -14, 14 } do
					barre(cf * V(x, 0, 1.4), (cf * V(x, 0, 1.4)) * V(1, 0, 1), 1.6, rgb(120, 126, 134))
				end
				piece(V(37, 15, 1.4), cf * N(0, 0, 0.8), rgb(14, 16, 24), M.Metal, "Cadre")
				piece(V(35, 13, 0.2), cf, rgb(8, 12, 26), nil, "Ecran")
			else
				piece(V(66, 27, 1.6), cf * N(0, 0, 0.9), rgb(14, 16, 24), M.Metal, "Cadre")
				piece(V(62, 23, 0.2), cf, rgb(8, 12, 26), nil, "Ecran")
			end
		end
	end
end

------------------------------------------------ ciel, lumière et tonte
local HEURES = {
	Jour = { ClockTime = 14.6, Brightness = 2.6, Ambient = rgb(107, 115, 128), OutdoorAmbient = rgb(158, 168, 184), air = { 0.22, rgb(199, 219, 242), rgb(140, 168, 204), 0.6 }, bloom = 0.18, nuages = 0.46 },
	Gris = { ClockTime = 12.4, Brightness = 1.7, Ambient = rgb(122, 127, 136), OutdoorAmbient = rgb(164, 170, 180), air = { 0.3, rgb(206, 212, 222), rgb(160, 168, 180), 1.4 }, bloom = 0.12, nuages = 0.86 },
	Soir = { ClockTime = 16.7, Brightness = 2.3, Ambient = rgb(120, 108, 112), OutdoorAmbient = rgb(168, 146, 144), air = { 0.2, rgb(255, 206, 170), rgb(214, 140, 110), 0.7 }, bloom = 0.3, ciel = "Soir", teinte = rgb(255, 238, 222) },
	-- Le « soleil » sert de projecteurs : ombres nettes sous un ciel de nuit
	Nuit = { ClockTime = 13.2, Brightness = 2.7, Ambient = rgb(98, 104, 122), OutdoorAmbient = rgb(128, 136, 158), air = { 0.12, rgb(70, 82, 112), rgb(26, 32, 52), 0.2 }, bloom = 0.42, ciel = "Nuit", teinte = rgb(244, 248, 255) },
}
local function lumiere()
	local pluie = workspace:GetAttribute("Pluie") == true
	Tribunes.heure = S.heure
	local h = HEURES[S.heure]
	if pluie then -- plus de soleil : ciel bas, lumière grise, air chargé ; la nuit, les projecteurs bavent dans la pluie
		h = if S.heure == "Nuit" then table.clone(h) else table.clone(HEURES.Gris)
		h.Brightness *= if S.heure == "Nuit" then 0.82 else 0.78
		h.air = if S.heure == "Nuit" then { 0.3, rgb(104, 116, 146), rgb(40, 48, 70), 1.2 } else { 0.38, rgb(178, 187, 200), rgb(132, 142, 158), 2.2 }
		h.bloom, h.teinte = if S.heure == "Nuit" then 0.62 else 0.1, rgb(238, 244, 255)
		h.nuages = if S.heure == "Nuit" then h.nuages else 0.97
	end
	Lighting.ClockTime, Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient = h.ClockTime, h.Brightness, h.Ambient, h.OutdoorAmbient
	local air, eclat, teinte = Lighting:FindFirstChild("Air"), Lighting:FindFirstChild("Eclat"), Lighting:FindFirstChild("Teinte")
	if air then
		air.Density, air.Color, air.Decay, air.Haze = h.air[1], h.air[2], h.air[3], h.air[4]
	end
	if eclat then
		eclat.Intensity = h.bloom
	end
	if teinte then
		teinte.TintColor = h.teinte or rgb(255, 252, 247)
	end
	local vieux = Lighting:FindFirstChildOfClass("Sky")
	local ciel = Instance.new("Sky")
	ciel.CelestialBodiesShown, ciel.StarCount = false, 0
	if h.ciel then
		local cote, haut = "rbxassetid://" .. Images.Cieux[h.ciel .. "Cote"], "rbxassetid://" .. Images.Cieux[h.ciel .. "Haut"]
		ciel.SkyboxBk, ciel.SkyboxFt, ciel.SkyboxLf, ciel.SkyboxRt, ciel.SkyboxUp, ciel.SkyboxDn = cote, cote, cote, cote, haut, haut
	end
	if vieux then
		vieux:Destroy()
	end
	ciel.Parent = Lighting
	local nuages = workspace.Terrain:FindFirstChildOfClass("Clouds")
	if nuages then
		nuages.Enabled, nuages.Cover = h.nuages ~= nil, h.nuages or 0
	end
end
-- Un seul dessin couvre tout le terrain : tonte, herbe usée devant les buts et le long des touches
local function pelouse(stade)
	local lg, pr = 2 * W + 18, 2 * (L + 17)
	for _, p in stade:GetChildren() do
		if p.Name == "Pelouse" then
			local t = p:FindFirstChild("Tonte")
			if not t then
				t = Instance.new("Texture")
				t.Name, t.Face, t.StudsPerTileU, t.StudsPerTileV = "Tonte", Face.Top, lg, pr
				t.OffsetStudsV = (p.CFrame.Position.Z - p.Size.Z / 2 + pr / 2) % pr
				t.Parent = p
			end
			t.Texture = "rbxassetid://" .. Images.Tontes[S.tonte]
			local pluie = workspace:GetAttribute("Pluie") == true -- l'herbe mouillée fonce et brille
			t.Color3, p.Reflectance = if pluie then rgb(206, 214, 210) else rgb(255, 255, 255), if pluie then 0.07 else 0
		end
	end
end

------------------------------------------------ assemblage
local demande = 0
-- Rend le modèle construit, ou nil si un autre stade a été demandé entre-temps
function Tribunes.montrer(id)
	if id == Tribunes.actuel or not Stades.parId[id] then
		return nil
	end
	Tribunes.actuel = id
	demande += 1
	local n = demande
	while Tribunes.occupe do
		task.wait(0.05)
	end
	if n ~= demande then
		return nil
	end
	Tribunes.occupe = true
	S = Stades.parId[id]
	monde = Instance.new("Model")
	monde.Name, faites = "Tribunes", 0
	local ok, err = pcall(function()
		piece(V(1500, 1, 1500), N(0, -3.4, 0), if S.ville then rgb(120, 122, 126) else rgb(74, 82, 92), M.Asphalt, "Esplanade")
		local l = plan()
		foule = game:GetService("ReplicatedStorage"):FindFirstChild("Foule")
		gradins(l)
		tifos(l)
		fonds(l, if S.toit == "Tribune" then 5 elseif S.coin == 0 then 1 else math.max(2, (S.haut or 0) - S.fondY - 4))
		Toits[S.toit](l)
		ecrans(l)
		if S.pylones then
			for _, x in { -1, 1 } do
				for _, z in { -1, 1 } do
					Tribunes.pylone(V((X0 + 26) * x, 0, (Z0 + 26) * z), 104)
				end
			end
		end
		if S.ville then
			ville()
		end
	end)
	Tribunes.occupe = false
	if not ok then
		warn("Stade " .. id .. " : " .. tostring(err))
	end
	local stade = workspace:FindFirstChild("Stade")
	if n ~= demande or not stade then
		monde:Destroy()
		return nil
	end
	local vieux = stade:FindFirstChild("Tribunes")
	monde.Parent = stade
	if vieux then
		vieux:Destroy()
	end
	lumiere()
	pelouse(stade)
	return monde
end
-- Le temps change entre deux matchs
workspace:GetAttributeChangedSignal("Pluie"):Connect(function()
	local stade = workspace:FindFirstChild("Stade")
	if Tribunes.actuel and stade and not Tribunes.occupe then
		lumiere()
		pelouse(stade)
	end
end)
return Tribunes
