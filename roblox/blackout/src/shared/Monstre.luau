-- Le corps de la Veilleuse : une vieille mascotte de lapin, pourrie et recousue.
-- Utilisé par le serveur (dans la maison) et par le client (screamer, apparitions).
-- Avant = -Z. L'origine est à 4,5 studs du sol. Chaque articulation est un pivot invisible (`Joint`).
local Monstre = {}

Monstre.Hauteur = 4.5

local rgb = Color3.fromRGB
local PELUCHE, PELUCHE_SALE, PELUCHE_CLAIRE = rgb(88, 77, 61), rgb(44, 36, 28), rgb(108, 96, 77)
local CHAIR, GILET, GILET_SALE = rgb(66, 34, 32), rgb(50, 16, 17), rgb(28, 12, 13)
local GANT, SANG, NOIR, DENT = rgb(142, 132, 112), rgb(48, 8, 8), rgb(4, 4, 5), rgb(150, 130, 84)
local FIL = rgb(18, 14, 12)

local function a(x, y, z)
	return CFrame.new(x, y, z)
end
local function rot(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

function Monstre.construire()
	local modele = Instance.new("Model")
	modele.Name = "Veilleuse"
	local alea = Random.new(7)
	local TISSU, VIDE = Enum.Material.Fabric, Enum.Material.Neon -- le néon noir reste noir même éclairé : trous sans fond

	local function forme(parent, nom, taille, decalage, couleur, rond, materiau)
		local p = Instance.new("Part")
		p.Name = nom
		p.Size = taille
		p.Color = couleur
		p.Material = materiau or TISSU
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if rond then
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
		end
		if parent then
			p.Massless = true
			p.CFrame = parent.CFrame * decalage
			local w = Instance.new("Weld")
			w.Name = "Joint"
			w.Part0, w.Part1, w.C0 = parent, p, decalage
			w.Parent = p
		end
		p.CastShadow = math.max(taille.X, taille.Y, taille.Z) > 0.8 and nom ~= "Lambeau" -- léger sur téléphone
		p.Parent = modele
		return p
	end
	local function pivot(parent, nom)
		local p = forme(parent, nom, Vector3.new(0.2, 0.2, 0.2), CFrame.new(), NOIR)
		p.Transparency = 1
		return p
	end
	local function boule(parent, nom, x, y, z, rx, ry, rz, couleur, r, materiau) -- rayons, comme dans la sculpture
		return forme(parent, nom, Vector3.new(rx * 2, ry * 2, rz * 2), a(x, y, z) * (r or CFrame.new()), couleur, true, materiau)
	end
	-- Touffes de peluche arrachée : lamelles couchées sur la surface d'un ellipsoïde
	local function touffes(parent, n, cx, cy, cz, rx, ry, rz, long, couleur, garder)
		for _ = 1, n do
			local u, v = alea:NextNumber(0, 6.283), alea:NextNumber(-0.95, 0.95)
			local c = math.sqrt(1 - v * v)
			local nx, ny, nz = c * math.cos(u), v, c * math.sin(u)
			if not garder or garder(nx, ny, nz) then
				local l = long * alea:NextNumber(0.6, 1.4)
				forme(parent, "Touffe", Vector3.new(l * 0.42, l, 0.03),
					a(cx + nx * rx, cy + ny * ry - l * 0.2, cz + nz * rz) * CFrame.Angles(0, math.atan2(-nx, -nz), 0) * rot(-14 + alea:NextNumber(-10, 6), 0, alea:NextNumber(-22, 22)),
					if alea:NextNumber(0, 1) < 0.35 then PELUCHE_SALE elseif alea:NextNumber(0, 1) < 0.3 then PELUCHE_CLAIRE else couleur or PELUCHE)
			end
		end
	end
	local function couture(parent, x, y0, y1, z, n, large)
		forme(parent, "Fil", Vector3.new(0.035, math.abs(y1 - y0), 0.04), a(x, (y0 + y1) / 2, z), FIL)
		for i = 0, n - 1 do
			forme(parent, "Fil", Vector3.new(large, 0.035, 0.05), a(x, y0 + (y1 - y0) * i / (n - 1), z - 0.01) * rot(0, 0, if i % 2 == 0 then 9 else -7), FIL)
		end
	end

	local corps = boule(nil, "Corps", 0, 0, 0, 0.62, 0.85, 0.46, PELUCHE)
	corps.CFrame = CFrame.new()
	modele.PrimaryPart = corps

	-- Torse voûté, ventre recousu, gilet en loques
	boule(corps, "Torse", 0, 1.42, -0.12, 0.76, 0.98, 0.5, PELUCHE_SALE)
	boule(corps, "Bassin", 0, -0.35, 0.02, 0.68, 0.52, 0.48, PELUCHE)
	boule(corps, "Cou", 0, 2.42, -0.28, 0.34, 0.6, 0.34, PELUCHE, rot(-14, 0, 0))
	boule(corps, "Plaie", 0, 0.75, -0.44, 0.09, 1.15, 0.12, SANG, rot(4, 0, 0))
	couture(corps, 0, 2, -0.1, -0.6, 13, 0.3)
	for _, x in { -1, 1 } do
		boule(corps, "Epaule", 0.8 * x, 1.96, -0.12, 0.38, 0.36, 0.37, GILET)
		boule(corps, "Pan", 0.4 * x, 1.42, -0.16, 0.5, 0.94, 0.52, GILET, rot(0, 0, -5 * x))
		for i = 0, 6 do -- bas du gilet déchiqueté
			local angle = (0.25 + i * 0.42) * x
			local l = alea:NextNumber(0.55, 1.25)
			forme(corps, "Lambeau", Vector3.new(0.36, l, 0.05), CFrame.Angles(0, -angle, 0) * a(0, 0.72 - l / 2, -0.62) * rot(alea:NextNumber(-10, 0), 0, alea:NextNumber(-10, 10)), if i % 3 == 1 then GILET_SALE else GILET)
		end
	end
	for _, y in { 1.45, 0.88 } do
		forme(corps, "Bouton", Vector3.new(0.25, 0.25, 0.09), a(-0.32, y, -0.68), rgb(92, 74, 44), true, Enum.Material.Metal)
	end
	touffes(corps, 36, 0, -0.1, 0, 0.66, 0.8, 0.5, 0.26)

	-- Tête : crâne de peluche, museau, orbites vides
	local tete = pivot(corps, "Tete")
	boule(tete, "Crane", 0, 1, 0, 0.7, 0.83, 0.72, PELUCHE)
	boule(tete, "Museau", 0, 0.64, -0.6, 0.4, 0.3, 0.6, PELUCHE_CLAIRE)
	boule(tete, "Palais", 0, 0.36, -0.62, 0.34, 0.12, 0.56, SANG)
	boule(tete, "Sang", 0, 0.4, -0.9, 0.3, 0.13, 0.32, SANG)
	boule(tete, "Nez", 0, 0.84, -1.17, 0.11, 0.07, 0.09, rgb(20, 13, 13), nil, Enum.Material.SmoothPlastic)
	forme(tete, "Fil", Vector3.new(0.035, 0.24, 0.05), a(0, 0.67, -1.2), FIL)
	for _, x in { -1, 1 } do
		local r = rot(0, 0, -10 * x)
		boule(tete, "Babine", 0.2 * x, 0.52, -0.97, 0.26, 0.23, 0.26, PELUCHE_CLAIRE)
		boule(tete, "Joue", 0.47 * x, 0.62, -0.25, 0.25, 0.32, 0.38, PELUCHE)
		boule(tete, "Cerne", 0.29 * x, 1.13, -0.56, 0.29, 0.43, 0.23, rgb(26, 20, 16), r)
		boule(tete, "Orbite", 0.29 * x, 1.13, -0.62, 0.2, 0.3, 0.2, NOIR, r, VIDE)
		-- Au fond du trou, quelque chose brille
		boule(tete, "Pupille", 0.27 * x, 1.1, -0.815, 0.014, 0.014, 0.01, rgb(205, 190, 160), nil, VIDE)
		boule(tete, "Arcade", 0.3 * x, 1.47, -0.5, 0.29, 0.1, 0.17, PELUCHE, rot(0, 0, -17 * x))
		for i = 1, 3 do
			boule(tete, "Coulure", (0.2 + i * 0.05) * x, 0.8 - i * 0.03, -0.72 + i * 0.05, 0.018, 0.16 + i * 0.03, 0.03, NOIR)
			boule(tete, "Moustache", (0.2 + i * 0.05) * x, 0.6 - i * 0.06, -1.2 + i * 0.03, 0.02, 0.02, 0.02, NOIR)
		end
	end
	couture(tete, 0, 1.74, 1.42, -0.64, 5, 0.17)
	for i = 0, 5 do -- fermeture recousue sur la joue
		forme(tete, "Fil", Vector3.new(0.2, 0.035, 0.05), a(-0.62, 1.32 - i * 0.13, -0.36 - i * 0.02) * rot(0, 58, 8), FIL)
	end
	for i = -5, 5 do -- dents humaines, trop nombreuses
		if i ~= 3 then
			local angle = i * 0.27
			local l = if math.abs(i) <= 1 then 0.29 else alea:NextNumber(0.13, 0.22)
			forme(tete, "Dent", Vector3.new(if math.abs(i) <= 1 then 0.085 else 0.066, l, 0.06), a(0.27 * math.sin(angle * 1.05), 0.38 - l / 2, -0.6 - 0.5 * math.cos(angle)) * CFrame.Angles(0, -angle, math.rad(alea:NextNumber(-9, 9))), if i % 3 == 0 then rgb(112, 92, 56) else DENT, false, Enum.Material.SmoothPlastic)
		end
	end
	touffes(tete, 78, 0, 1, 0, 0.71, 0.84, 0.73, 0.22, nil, function(nx, ny, nz)
		return not (nz < -0.45 and ny < 0.75 and ny > -0.9 and math.abs(nx) < 0.75)
	end)

	local machoire = pivot(tete, "Machoire")
	boule(machoire, "Menton", 0, -0.15, -0.5, 0.33, 0.17, 0.56, PELUCHE_CLAIRE)
	boule(machoire, "Gorge", 0, -0.02, -0.5, 0.26, 0.09, 0.48, SANG)
	boule(machoire, "Langue", 0.02, 0.02, -0.55, 0.12, 0.06, 0.4, rgb(72, 22, 24), nil, Enum.Material.SmoothPlastic)
	for i = -4, 4 do
		local angle = i * 0.32
		local l = alea:NextNumber(0.14, 0.24)
		forme(machoire, "Dent", Vector3.new(0.068, l, 0.055), a(0.25 * math.sin(angle * 1.05), l / 2 - 0.04, -0.46 - 0.48 * math.cos(angle)) * CFrame.Angles(0, -angle, math.rad(alea:NextNumber(-11, 11))), if i % 2 == 0 then rgb(112, 92, 56) else DENT, false, Enum.Material.SmoothPlastic)
	end
	touffes(machoire, 16, 0, -0.17, -0.48, 0.34, 0.17, 0.54, 0.17, PELUCHE_CLAIRE, function(_, ny)
		return ny < 0.1
	end)

	-- Filets de bave pendus à la mâchoire ; ils se balancent quand elle bouge
	for i, x in { -0.2, 0.03, 0.22 } do
		local f = boule(machoire, "Filet" .. i, x, -0.4, -0.95, 0.018 + i % 2 * 0.008, 0.26 + i * 0.05, 0.018, rgb(164, 170, 128), nil, Enum.Material.Glass)
		f.Transparency = 0.35
	end

	-- Oreilles : l'une dressée et déchirée, l'autre cassée
	for nom, long in { OreilleG = 2.5, OreilleD = 2.1 } do
		local o = pivot(tete, nom)
		boule(o, "Pavillon", 0, -long * 0.5, 0, 0.35, long * 0.55, 0.1, PELUCHE)
		boule(o, "Creux", 0, -long * 0.5, -0.05, 0.19, long * 0.42, 0.075, CHAIR)
		for i = 0, 11 do
			for _, x in { -1, 1 } do
				local t = i / 11
				local w = 0.33 * math.sin(math.clamp(t * 0.9 + 0.1, 0, 1) * math.pi) ^ 0.7
				forme(o, "Touffe", Vector3.new(0.11, 0.3, 0.03), a(w * x, -0.1 - t * (long - 0.1), 0) * rot(0, 0, 24 * x + alea:NextNumber(-14, 14)), if (i + x) % 3 == 0 then PELUCHE_SALE else PELUCHE)
			end
		end
	end

	for nom, x in { G = -1, D = 1 } do
		-- Bras démesurés, gants de mascotte tachés, griffes
		local bras = pivot(corps, "Bras" .. nom)
		boule(bras, "Bras", 0, -0.5, 0, 0.27, 0.75, 0.27, GILET)
		boule(bras, "Bras", 0, -1.25, 0, 0.2, 0.86, 0.2, PELUCHE)
		for i = 0, 5 do
			local l = alea:NextNumber(0.3, 0.6)
			forme(bras, "Lambeau", Vector3.new(0.22, l, 0.04), CFrame.Angles(0, i * 1.05, 0) * a(0, -0.95 - l / 2, -0.26) * rot(-6, 0, alea:NextNumber(-12, 12)), GILET)
		end
		touffes(bras, 12, 0, -1.45, 0, 0.2, 0.5, 0.2, 0.2)
		local avant = pivot(bras, "AvantBras" .. nom)
		boule(avant, "Bras", 0, -0.85, -0.02, 0.19, 1.05, 0.19, PELUCHE)
		touffes(avant, 16, 0, -0.75, 0, 0.19, 0.75, 0.19, 0.2)
		boule(avant, "Poignet", 0, -1.72, -0.05, 0.25, 0.13, 0.23, GANT)
		boule(avant, "Gant", 0, -2.05, -0.07, 0.31, 0.38, 0.21, GANT)
		for i, d in { { -0.2, -9 }, { 0, 0 }, { 0.2, 9 }, { -0.36 * x, -34 * x } } do
			local s = math.sin(math.rad(d[2]))
			local y = if i == 4 then 0.32 else 0
			boule(avant, "Doigt", d[1] + s * 0.2, -2.46 + y, -0.11, 0.105, 0.3, 0.105, GANT, rot(6, 0, d[2]))
			boule(avant, "Doigt", d[1] + s * 0.5, -2.87 + y, -0.22, 0.085, 0.3, 0.085, rgb(96, 52, 44), rot(24, 0, d[2]))
			boule(avant, "Griffe", d[1] + s * 0.58, -3.04 + y, -0.3, 0.05, 0.27, 0.045, rgb(24, 19, 17), rot(30, 0, d[2]), Enum.Material.SmoothPlastic)
		end
		-- Jambes de peluche, pièce de tissu au genou, gros pieds
		local cuisse = pivot(corps, "Cuisse" .. nom)
		boule(cuisse, "Jambe", 0, -0.45, 0, 0.33, 0.8, 0.31, PELUCHE)
		boule(cuisse, "Jambe", 0, -1.4, -0.01, 0.25, 0.82, 0.24, PELUCHE)
		forme(cuisse, "Piece", Vector3.new(0.32, 0.46, 0.06), a(0.04 * x, -1.3, -0.24) * rot(0, 0, 5 * x), rgb(48, 56, 62))
		touffes(cuisse, 20, 0, -1, 0, 0.29, 0.95, 0.27, 0.23)
		local tibia = pivot(cuisse, "Tibia" .. nom)
		boule(tibia, "Jambe", 0, -0.85, 0.02, 0.21, 1.1, 0.2, PELUCHE)
		boule(tibia, "Pied", 0, -1.93, -0.32, 0.35, 0.2, 0.68, PELUCHE_SALE)
		touffes(tibia, 16, 0, -0.9, 0, 0.21, 0.9, 0.2, 0.22)
		for _, dx in { -0.21, 0, 0.21 } do
			boule(tibia, "Orteil", dx, -1.97, -0.86, 0.13, 0.15, 0.2, PELUCHE_SALE)
			boule(tibia, "Griffe", dx * 1.05, -2.03, -1.08, 0.035, 0.035, 0.14, rgb(24, 19, 17), rot(-22, 0, 0), Enum.Material.SmoothPlastic)
		end
	end
	Monstre.poser(modele, 0, "Immobile", 0)
	return modele, corps
end

-- Décalage du corps quand elle se penche contre une armoire : visage à hauteur du joueur
Monstre.Chasse = CFrame.Angles(-0.2, 0, 0) -- en chasse, elle court penchée en avant, la gueule la première
Monstre.Penchee = CFrame.new(0, -1.2, 0) * CFrame.Angles(-0.3, 0, 0)

-- `allure` : vitesse réelle en studs/s (les jambes ne bougent que si elle avance)
-- `phase` : position dans la foulée, calée sur le bruit des pas (sinon, le temps qui passe)
function Monstre.poser(modele, t: number, mode: string, allure: number?, phase: number?)
	local function joint(nom, cf)
		local p = modele:FindFirstChild(nom)
		local w = p and p:FindFirstChild("Joint")
		if w then
			w.C0 = cf
		end
	end
	local chasse, ecoute = mode == "Poursuite", mode == "Ecoute"
	local v = math.clamp((allure or 0) / 6, 0, 1)
	local pas = phase or t * (if chasse then 10.5 else 5.2)
	local s = math.sin(pas)
	-- Spasmes : la tête claque d'un côté puis se fige
	local tic = if math.sin(t * 1.7) > 0.93 then math.sin(t * 60) * 0.22 elseif math.sin(t * 0.63) > 0.55 then 0.34 else 0
	local boite = math.abs(math.sin(pas)) * 0.07 * v
	if ecoute then
		joint("Tete", a(0, 2.55, -0.45) * CFrame.Angles(0.22, tic * 0.3, 0.4 + math.sin(t * 0.8) * 0.25))
	else
		joint("Tete", a(0, 2.6 - boite, -0.35) * CFrame.Angles(if chasse then 0.3 + math.sin(t * 23) * 0.03 else -0.08, tic * 0.5 + math.sin(t * 0.5) * 0.12, 0.2 + tic + math.sin(t * 0.9) * 0.05))
	end
	-- La gueule pend ; elle s'ouvre en grand pendant la chasse
	local ouvre = if chasse then 0.62 + math.sin(t * 13) * 0.12 else 0.16 + math.max(0, math.sin(t * 1.4)) * 0.1
	joint("Machoire", a(0, 0.25, -0.2) * CFrame.Angles(-ouvre, 0, 0))
	for i, x in { -0.2, 0.03, 0.22 } do
		local b = math.sin(t * (2.1 + i * 0.4) + i) * 0.1 + (if chasse then math.sin(pas + i) * 0.35 else 0)
		joint("Filet" .. i, a(x, -0.14, -0.95) * CFrame.Angles(ouvre + (if chasse then 0.4 else 0), 0, b) * a(0, -0.24 - i * 0.05, 0))
	end
	joint("OreilleG", a(-0.4, 1.9, 0.1) * CFrame.Angles(0.24 + s * 0.08 * v, 0.35, -0.45 + math.sin(t * 1.3) * 0.03))
	joint("OreilleD", a(0.36, 1.85, 0.12) * CFrame.Angles(0.42 - s * 0.1 * v, 0, -2.93 - tic * 0.25))
	for nom, x in { G = -1, D = 1 } do
		local leve = if chasse then 1.15 + s * 0.25 * x elseif ecoute then 1.7 + math.sin(t * 1.3) * 0.05 * x else 0.08 + s * 0.3 * x * v
		joint("Bras" .. nom, a(0.98 * x, 1.98, -0.13) * CFrame.Angles(leve, 0, (if ecoute then 0.45 elseif chasse then 0.24 else 0.14) * x))
		joint("AvantBras" .. nom, a(0, -1.92, 0) * CFrame.Angles(if chasse then 0.75 - s * 0.2 * x elseif ecoute then 0.5 else 0.22 + 0.12 * v, 0, -0.06 * x))
		local jambe = -s * x * (if chasse then 0.72 else 0.42) * v
		local plie = math.max(0, math.cos(pas) * -x) * (if chasse then 1.1 else 0.6) * v
		joint("Cuisse" .. nom, a(0.34 * x, -0.42, 0) * CFrame.Angles(jambe + plie * 0.35 + 0.05, 0, 0.05 * x))
		joint("Tibia" .. nom, a(0, -1.98, 0) * CFrame.Angles(-plie - 0.05, 0, -0.05 * x))
	end
end

return Monstre
