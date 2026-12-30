-- La boîte à outils des décors d'hiver : sapins enneigés, chalets, montagnes, pierre, glace, feux.
-- Decor.nouveau(parent, origine) donne les outils, placés par rapport à `origine`.
local V, A, rgb, PI, M = Vector3.new, CFrame.Angles, Color3.fromRGB, math.pi, Enum.Material
local BOULE, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
local DEBOUT = A(0, 0, PI / 2)
local COIN = A(-0.6155, 0, 0) * A(0, 0, PI / 4) -- un cube posé sur sa pointe : le haut fait un pic
local Decor = {}
local C = {
	neige = rgb(236, 242, 250), ombre = rgb(196, 212, 234), glace = rgb(150, 206, 238), bois = rgb(98, 66, 44), sombre = rgb(58, 40, 30), clair = rgb(142, 100, 66),
	pierre = rgb(98, 102, 114), roche = rgb(78, 84, 100), fer = rgb(42, 44, 52), dore = rgb(214, 164, 72), chaud = rgb(255, 186, 96), feuille = rgb(38, 78, 62), rouge = rgb(142, 34, 40), nuit = rgb(34, 50, 84),
}
Decor.Couleurs = C

function Decor.nouveau(parent, origine)
	local k = { parent = parent }
	local alea = Random.new()
	local function hasard(a, b)
		return a + (b - a) * alea:NextNumber(0, 1)
	end
	k.hasard = hasard
	local function piece(taille, cf, couleur, matiere, props)
		local p = Instance.new("Part")
		p.Anchored, p.TopSurface, p.BottomSurface = true, Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.CFrame, p.Color, p.Material = taille, origine * cf, couleur, matiere or M.SmoothPlastic
		if matiere == M.Neon then
			p.CanCollide, p.CastShadow = false, false
		end
		for cle, v in props or {} do
			p[cle] = v
		end
		p.Parent = k.parent
		return p
	end
	k.piece = piece
	local LIBRE = { CanCollide = false }
	local LEGER = { CanCollide = false, CastShadow = false }
	function k.cyl(h, d, cf, couleur, matiere, props)
		local p = piece(V(h, d, d), cf * DEBOUT, couleur, matiere, props)
		p.Shape = CYL
		return p
	end
	-- Ellipsoïde : congères, coussins de neige
	function k.masse(l, h, p, cf, couleur, matiere)
		local o = piece(V(l, h, p), cf, couleur or C.neige, matiere or M.Snow, LEGER)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = o
		return o
	end
	-- Triangle isocèle : base `l`, hauteur `h` vers +Y
	function k.pointe(l, h, e, cf, couleur, matiere)
		for s = -1, 1, 2 do
			local p = Instance.new("WedgePart")
			p.Anchored, p.CanCollide, p.CastShadow = true, false, false
			p.Size, p.CFrame, p.Color, p.Material = V(e, h, l / 2), origine * cf * CFrame.new(s * l / 4, h / 2, 0) * A(0, -s * PI / 2, 0), couleur, matiere or M.SmoothPlastic
			p.Parent = k.parent
		end
	end
	-- Poutre entre deux points
	function k.trait(a, b, e, couleur, matiere, props)
		return piece(V(e, e, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), couleur, matiere, props)
	end
	function k.lumiere(p, couleur, portee, force)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = couleur, portee, force
		l.Parent = p
	end

	------------------------------------------------ nature
	-- Sapin : étages de branches en losange qui retombent, chacune chargée de neige
	function k.sapin(x, y, z, h, etages, branches, lampes)
		local tour = (x * 1.7 + z * 0.9) % 6
		k.cyl(h * 0.3, h * 0.055, CFrame.new(x, y + h * 0.13, z), C.sombre, M.Wood, LIBRE)
		for i = 0, etages - 1 do
			local u = i / etages
			local r = h * 0.29 * (1 - u) ^ 0.85 + h * 0.03
			local base = CFrame.new(x, y + h * (0.27 + u * 0.68), z) * A(0, tour + i * 0.63, 0)
			local vert = C.feuille:Lerp(rgb(70, 116, 88), u * 0.5)
			for b = 0, branches - 1 do
				local cf = base * A(0, b * 2 * PI / branches, 0) * A(-0.62, 0, 0) * CFrame.new(0, 0, -r * 0.56) * A(0, PI / 4, 0)
				piece(V(r * 0.86, h * 0.022, r * 0.86), cf, vert, M.Grass, { CanCollide = false, CastShadow = i < 2 })
				piece(V(r * 0.68, h * 0.024, r * 0.68), cf * CFrame.new(r * 0.07, h * 0.017, r * 0.07), C.neige:Lerp(C.ombre, b % 2 * 0.35), M.Snow, LEGER)
				if lampes then
					local bout = base * A(0, b * 2 * PI / branches, 0) * A(-0.62, 0, 0)
					piece(V(1, 1, 1) * h * 0.017, bout * CFrame.new(0, h * 0.02, -r * 1.12), C.chaud, M.Neon, { Shape = BOULE })
					if b % 2 == 0 then
						piece(V(1, 1, 1) * h * 0.034, bout * CFrame.new(h * 0.03, -h * 0.02, -r * 0.94), if (b + i) % 4 == 0 then C.rouge else C.dore, M.Metal, { Shape = BOULE, CanCollide = false })
					end
				end
			end
		end
		local cime = y + h * (0.26 + (etages - 1) / etages * 0.68)
		for q = 0, 1 do
			k.pointe(h * 0.12, h * 0.15, h * 0.05, CFrame.new(x, cime - h * 0.015, z) * A(0, tour + q * PI / 2, 0), C.neige, M.Snow)
		end
		if lampes then -- étoile
			for q = 0, 3 do
				piece(V(h * 0.01, h * (0.075 - q % 2 * 0.03), h * 0.01), CFrame.new(x, cime + h * 0.15, z) * A(0, 0, q * PI / 4), rgb(255, 222, 120), M.Neon)
			end
		end
	end
	function k.pic(x, y, z, t, tour)
		for i, d in { { 0, 0, 1 }, { 0.5, 0.22, 0.66 }, { -0.46, 0.3, 0.58 } } do
			local e, s = d[3] * t, tour + i * 0.9
			local pied = CFrame.new(x, y, z) * A(0, tour, 0) * CFrame.new(d[1] * t, 0, d[2] * t) * A(0, s, 0)
			piece(V(e, e, e), pied * COIN, C.roche:Lerp(C.nuit, 0.25 + i * 0.05), M.Slate, LEGER)
			for q, n in { { 0.5, 0.004, 0 }, { 0.3, -0.1, 0.62 }, { 0.26, -0.12, 2.7 } } do -- la neige descend en langues
				local c = e * n[1]
				piece(V(c, c, c), pied * CFrame.new(0, 0.866 * (e - c) + e * (0.02 + n[2]), 0) * A(0, n[3], 0) * CFrame.new(0, 0, if q == 1 then 0 else -e * 0.09) * COIN, C.neige:Lerp(C.ombre, 0.12 * q), M.Snow, LEGER)
			end
		end
	end
	function k.rocher(x, y, z, t, tour)
		piece(V(t, t * 0.8, t * 1.1), CFrame.new(x, y + t * 0.12, z) * A(0.5, tour, 0.6), C.roche, M.Slate, LIBRE)
		piece(V(t * 0.6, t * 0.6, t * 0.7), CFrame.new(x + t * 0.6, y, z + t * 0.3) * A(0.7, tour * 2, 0.3), C.roche:Lerp(C.pierre, 0.5), M.Slate, LIBRE)
		k.masse(t * 1.25, t * 0.42, t * 1.2, CFrame.new(x, y + t * 0.66, z) * A(0.12, tour, 0.1))
	end
	function k.congere(x, y, z, l, h, p, tour)
		k.masse(l, h * 2, p, CFrame.new(x, y, z) * A(0, tour or 0, 0), C.neige:Lerp(C.ombre, hasard(0, 0.3)))
	end
	-- Glaçons sous un bord : `cf` au milieu du bord, étalés selon X
	function k.glacons(cf, largeur, n, h)
		for i = 1, n do
			local q = ((i * 37) % 11) / 11
			-- une seule pièce par glaçon : il y en a des centaines
			local long, large = h * (0.4 + q * 0.9), largeur / n
			local p = Instance.new("WedgePart")
			p.Anchored, p.CanCollide, p.CastShadow = true, false, false
			p.Size, p.Color, p.Material = V(large * 0.34, long, large * 0.66), C.glace:Lerp(C.neige, q * 0.6), M.Ice
			p.CFrame = origine * cf * CFrame.new(-largeur / 2 + (i - 0.5) * large, -long / 2, 0) * A(0, PI / 2 * (i % 2 * 2 - 1), 0) * A(PI, 0, 0)
			p.Parent = k.parent
		end
	end
	function k.cristal(cf, h, couleur, neon)
		local l = h * 0.22
		for q, t in { 0, PI / 4 } do
			piece(V(l, h, l), cf * CFrame.new(0, h / 2, 0) * A(0, t, 0), couleur:Lerp(C.neige, q * 0.14), if neon then M.Neon else M.Ice, { Transparency = if neon then 0.1 else 0.06, CanCollide = false, CastShadow = false })
		end
		for t = 0, 1 do
			k.pointe(l * 1.1, h * 0.34, l * 0.9, cf * CFrame.new(0, h, 0) * A(0, t * PI / 2, 0), couleur:Lerp(C.neige, 0.35), if neon then M.Neon else M.Ice)
		end
	end

	------------------------------------------------ construction
	-- Chalet en rondins, pignon et porte tournés vers -Z. `o` : couleur, pierre, ferme (volets), simple
	function k.chalet(cf, l, h, p, o)
		o = o or {}
		local mur = o.couleur or C.bois
		local fond = p / 2
		piece(V(l + 1, 3, p + 1), cf * CFrame.new(0, 1.5, 0), C.pierre, M.Cobblestone)
		piece(V(l, h - 3, p), cf * CFrame.new(0, 3 + (h - 3) / 2, 0), mur, if o.pierre then M.Cobblestone else M.WoodPlanks)
		if not o.simple then
			for i = 0, 3 do -- rondins en saillie
				piece(V(l + 0.7, 0.6, p + 0.7), cf * CFrame.new(0, 4 + i * (h - 5) / 3.4, 0), mur:Lerp(C.sombre, 0.4), M.Wood)
			end
		end
		for a = -1, 1, 2 do
			for b = -1, 1, 2 do
				if b == -1 or not o.simple then
					piece(V(1.5, h, 1.5), cf * CFrame.new(a * l / 2, h / 2, b * fond), C.sombre, M.Wood)
				end
			end
		end
		-- pignon et toit
		local monte = l * 0.46
		local pente = math.atan2(monte, l / 2)
		local rampant = math.sqrt(monte ^ 2 + (l / 2) ^ 2) + 4
		for _, b in if o.simple then { -1 } else { -1, 1 } do
			k.pointe(l, monte, 0.8, cf * CFrame.new(0, h, b * (fond - 0.4)), mur:Lerp(C.clair, 0.25), M.WoodPlanks)
			k.trait2(cf, V(-l / 2, h + 0.4, b * (fond + 0.2)), V(l / 2, h + 0.4, b * (fond + 0.2)), 1, C.sombre)
		end
		k.trait2(cf, V(0.01, h + 0.4, -fond - 0.3), V(0, h + monte * 0.92, -fond - 0.3), 0.8, C.sombre)
		for a = -1, 1, 2 do
			local pan = cf * CFrame.new(0, h + monte + 0.7, 0) * A(0, 0, -a * pente) * CFrame.new(a * rampant / 2, 0, 0)
			piece(V(rampant, 0.9, p + 5), pan, C.sombre, M.WoodPlanks)
			piece(V(rampant - 0.8, 1.8, p + 4.2), pan * CFrame.new(-a * 0.2, 1.2, 0), C.neige, M.Snow, LIBRE)
			piece(V(rampant, 1.4, 0.7), pan * CFrame.new(0, 0, -fond - 2.6), mur:Lerp(C.clair, 0.6), M.Wood, LIBRE)
			k.masse(3.4, 2.6, p + 4.6, pan * CFrame.new(a * (rampant / 2 - 0.9), 0.9, 0))
			if not o.simple then
				k.glacons(pan * CFrame.new(a * (rampant / 2 - 0.3), -0.3, 0) * A(0, 0, a * pente) * A(0, PI / 2, 0), p + 3, 6, 2.8)
			end
		end
		k.masse(3.2, 2.4, p + 5, cf * CFrame.new(0, h + monte + 2.3, 0))
		-- porte et fenêtres
		local av = -fond - 0.2
		piece(V(4.6, 8, 0.5), cf * CFrame.new(0, 6.5, av), C.sombre, M.WoodPlanks)
		piece(V(5.8, 0.7, 1.4), cf * CFrame.new(0, 10.8, av - 0.3), C.clair, M.Wood)
		piece(V(0.4, 0.4, 0.4), cf * CFrame.new(1.5, 6.4, av - 0.5), C.dore, M.Metal)
		piece(V(7, 1, 4), cf * CFrame.new(0, 2, av - 2), C.pierre, M.Slate)
		piece(V(9, 0.9, 7), cf * CFrame.new(0, 0.7, av - 2.6), C.pierre, M.Slate)
		local function fenetre(x, y, w, ht)
			local f = cf * CFrame.new(x, y, av)
			piece(V(w, ht, 0.4), f, rgb(236, 158, 76), M.Neon)
			piece(V(w + 1, 0.5, 0.9), f * CFrame.new(0, ht / 2, 0), C.sombre, M.Wood)
			piece(V(w + 1.4, 0.6, 1.6), f * CFrame.new(0, -ht / 2, -0.3), C.sombre, M.Wood)
			piece(V(0.35, ht, 0.7), f, C.sombre, M.Wood)
			piece(V(w, 0.35, 0.7), f, C.sombre, M.Wood)
			k.masse(w + 1.6, 0.9, 1.8, f * CFrame.new(0, -ht / 2 + 0.4, -0.4))
			for a = -1, 1, 2 do
				piece(V(w * 0.45, ht, 0.4), f * CFrame.new(a * (w * 0.74 + 0.2), 0, -0.2), o.volet or C.rouge, M.WoodPlanks)
			end
		end
		fenetre(-l * 0.32, 8, l * 0.13, 4.4)
		fenetre(l * 0.32, 8, l * 0.13, 4.4)
		if h > 17 then
			fenetre(-l * 0.25, h - 3.6, l * 0.12, 3.8)
			fenetre(l * 0.25, h - 3.6, l * 0.12, 3.8)
			piece(V(l * 0.9, 0.7, 4), cf * CFrame.new(0, h - 7, av - 1.8), C.sombre, M.WoodPlanks) -- balcon
			piece(V(l * 0.9, 0.5, 0.5), cf * CFrame.new(0, h - 4.4, av - 3.6), C.clair, M.Wood)
			for i = 0, 5 do
				piece(V(0.4, 2.4, 0.4), cf * CFrame.new(-l * 0.44 + i * l * 0.176, h - 5.6, av - 3.6), C.clair, M.Wood)
			end
			k.masse(l * 0.9, 1, 1.4, cf * CFrame.new(0, h - 4, av - 3.6))
		end
		-- cheminée et neige au pied
		piece(V(3, 9, 3), cf * CFrame.new(l * 0.24, h + monte * 0.85, p * 0.16), C.pierre, M.Cobblestone)
		k.masse(3.8, 1.8, 3.8, cf * CFrame.new(l * 0.24, h + monte * 0.85 + 4.7, p * 0.16))
		k.masse(l * 0.6, 4, 7, cf * CFrame.new(-l * 0.4, 0.2, av - 0.8))
		k.masse(l * 0.5, 5, 6, cf * CFrame.new(l * 0.42, 0.2, av - 0.6))
	end
	-- Poutre dans le repère de `cf` ; accepte les poutres verticales
	function k.trait2(cf, a, b, e, couleur, matiere)
		local d = b - a
		if math.abs(d.X) + math.abs(d.Z) < 0.1 then
			return piece(V(e, d.Magnitude, e), cf * CFrame.new((a + b) / 2), couleur, matiere or M.Wood, LIBRE)
		end
		return piece(V(e, e, d.Magnitude), cf * CFrame.lookAt((a + b) / 2, b), couleur, matiere or M.Wood, LIBRE)
	end
	-- Lanterne de fer sur un poteau de bois
	function k.lanterne(cf, h, vraie)
		piece(V(1, h, 1), cf * CFrame.new(0, h / 2, 0), C.sombre, M.Wood)
		piece(V(1.8, 1.6, 1.8), cf * CFrame.new(0, 0.6, 0), C.pierre, M.Slate)
		piece(V(0.6, 0.6, 4), cf * CFrame.new(0, h - 1, -1.6), C.sombre, M.Wood, LIBRE)
		k.trait2(cf, V(0, h - 3.6, 0), V(0, h - 1.2, -2.4), 0.45, C.sombre)
		local f = cf * CFrame.new(0, h - 3.2, -3.1)
		piece(V(0.16, 1, 0.16), f * CFrame.new(0, 1.7, 0), C.fer, M.Metal, LIBRE)
		piece(V(1.8, 0.35, 1.8), f * CFrame.new(0, 1.2, 0), C.fer, M.Metal, LIBRE)
		k.pointe(1.9, 0.9, 1.5, f * CFrame.new(0, 1.3, 0), C.fer, M.Metal)
		local p = piece(V(1.1, 2, 1.1), f, C.chaud, M.Neon)
		piece(V(1.8, 0.35, 1.8), f * CFrame.new(0, -1.2, 0), C.fer, M.Metal, LIBRE)
		for a = -1, 1, 2 do
			for b = -1, 1, 2 do
				piece(V(0.18, 2.4, 0.18), f * CFrame.new(a * 0.75, 0, b * 0.75), C.fer, M.Metal, LIBRE)
			end
		end
		k.masse(1.9, 1.1, 5, cf * CFrame.new(0, h - 0.4, -1.4))
		if vraie then
			k.lumiere(p, C.chaud, 26, 1.6)
		end
	end
	-- Guirlande d'ampoules chaudes tendue entre deux points
	function k.guirlande(a, b, n, creux)
		local avant = a
		for i = 1, n do
			local u = i / n
			local q = a:Lerp(b, u) - V(0, creux * 4 * u * (1 - u), 0)
			k.trait(avant, q, 0.14, C.fer, nil, LEGER)
			if i < n then
				piece(V(0.7, 0.7, 0.7), CFrame.new(q - V(0, 0.4, 0)), if i % 3 == 0 then rgb(255, 226, 170) else C.chaud, M.Neon, { Shape = BOULE })
			end
			avant = q
		end
	end
	-- Longue bannière à deux pointes, sur sa hampe
	function k.banniere(cf, h, couleur, embleme)
		k.cyl(h, 0.7, cf * CFrame.new(0, h / 2, 0), C.sombre, M.Wood, LIBRE)
		k.pointe(1.4, 2.4, 0.5, cf * CFrame.new(0, h, 0), C.dore, M.Metal)
		piece(V(5.4, 0.5, 0.5), cf * CFrame.new(0, h - 1.4, -0.6), C.sombre, M.Wood, LIBRE)
		local t = h * 0.42
		for s = -1, 1, 2 do
			piece(V(2.3, t, 0.2), cf * CFrame.new(s * 1.15, h - 1.6 - t / 2, -0.7), couleur, M.Fabric, LIBRE)
			k.pointe(2.3, 2.6, 0.2, cf * CFrame.new(s * 1.15, h - 1.6 - t, -0.7) * A(0, 0, PI), couleur, M.Fabric)
			piece(V(0.25, t, 0.26), cf * CFrame.new(s * 2.1, h - 1.6 - t / 2, -0.7), C.dore, M.Fabric, LEGER)
		end
		if embleme then -- flocon doré
			for q = 0, 2 do
				piece(V(0.3, 2.8, 0.3), cf * CFrame.new(0, h - 1.6 - t * 0.45, -0.8) * A(0, 0, q * PI / 3), C.dore, M.Metal, LEGER)
			end
		end
	end
	function k.brasero(cf, t)
		for q = 0, 2 do
			k.trait2(cf * A(0, q * 2 * PI / 3, 0), V(0, 0, -1.6 * t), V(0, 4 * t, -0.9 * t), 0.4 * t, C.fer, M.Metal)
		end
		k.cyl(1.2 * t, 3.4 * t, cf * CFrame.new(0, 4.4 * t, 0), C.fer, M.CorrodedMetal)
		k.cyl(0.4 * t, 3.9 * t, cf * CFrame.new(0, 5 * t, 0), C.fer, M.Metal)
		for q = 0, 3 do
			piece(V(0.6 * t, 0.6 * t, 2.6 * t), cf * CFrame.new(0, 5.2 * t, 0) * A(0.25, q * 0.9, 0), C.sombre, M.Wood, LIBRE)
		end
		k.feu(cf * CFrame.new(0, 5.5 * t, 0), t)
	end
	function k.feu(cf, t)
		local p = k.cyl(0.3, 2.2 * t, cf, rgb(255, 120, 30), M.Neon)
		for q = 0, 2 do
			k.pointe(1.5 * t, (2.6 - q * 0.6) * t, 0.5 * t, cf * A(0, q * 1.1, 0) * CFrame.new((q - 1) * 0.3, 0, 0), ({ rgb(255, 110, 30), rgb(255, 170, 50), rgb(255, 224, 120) })[q + 1], M.Neon)
		end
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Rate, e.LightEmission = "rbxasset://textures/particles/fire_main.dds", 14, 0.9
		e.Color = ColorSequence.new(rgb(255, 210, 110), rgb(255, 70, 10))
		e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.5, 0.9), NumberRange.new(4 * t, 7 * t), Vector2.new(14, 14)
		e.EmissionDirection = Enum.NormalId.Right -- le haut du cylindre couché
		e.Size, e.Transparency = NumberSequence.new(1.9 * t, 0.2), NumberSequence.new(0.25, 1)
		e.Parent = p
		k.lumiere(p, rgb(255, 150, 70), 30, 2)
	end
	function k.tonneau(cf)
		k.cyl(4, 3, cf * CFrame.new(0, 2, 0), C.bois, M.WoodPlanks)
		for _, y in { 0.7, 2, 3.3 } do
			k.cyl(0.3, 3.16, cf * CFrame.new(0, y, 0), C.fer, M.Metal, LIBRE)
		end
		k.masse(2.9, 1.1, 2.9, cf * CFrame.new(0, 4, 0))
	end
	function k.caisse(cf, t)
		piece(V(t, t, t), cf * CFrame.new(0, t / 2, 0), C.clair, M.WoodPlanks)
		for a = -1, 1, 2 do
			piece(V(t * 0.14, t * 1.02, t * 1.04), cf * CFrame.new(a * t * 0.44, t / 2, 0), C.sombre, M.Wood)
			piece(V(t * 1.04, t * 0.14, t * 1.04), cf * CFrame.new(0, t / 2 + a * t * 0.44, 0), C.sombre, M.Wood)
		end
	end
	function k.buches(cf)
		for r = 0, 2 do
			for i = 0, 3 - r do
				local c = cf * CFrame.new((i - (3 - r) / 2) * 1.7, 0.9 + r * 1.45, 0) * A(PI / 2, 0, 0)
				k.cyl(6, 1.7, c, C.bois, M.Wood)
				k.cyl(6.1, 1.2, c, rgb(196, 152, 104), M.Wood, LIBRE)
			end
		end
		k.masse(5, 1.6, 6.6, cf * CFrame.new(0, 5.2, 0))
	end
	-- Coffre de fer et de bois, fermé
	function k.coffre(cf, couleur)
		piece(V(7, 3, 4.4), cf * CFrame.new(0, 1.5, 0), C.bois, M.WoodPlanks)
		local c = k.cyl(7, 4.4, cf * CFrame.new(0, 3, 0) * DEBOUT, C.bois:Lerp(C.clair, 0.3), M.WoodPlanks)
		c.Name = "Couvercle"
		for _, x in { -3, 0, 3 } do
			piece(V(0.8, 3.1, 4.7), cf * CFrame.new(x, 1.5, 0), couleur, M.Metal)
			k.cyl(0.8, 4.7, cf * CFrame.new(x, 3, 0) * DEBOUT, couleur, M.Metal)
		end
		piece(V(7.2, 0.5, 4.7), cf * CFrame.new(0, 3, 0), couleur, M.Metal)
		piece(V(1.4, 1.8, 0.6), cf * CFrame.new(0, 2.7, -2.4), C.fer, M.Metal)
	end
	function k.cadeau(cf, t, papier, ruban)
		piece(V(t, t * 0.86, t), cf * CFrame.new(0, t * 0.43, 0), papier, M.Fabric)
		piece(V(t * 1.08, t * 0.2, t * 1.08), cf * CFrame.new(0, t * 0.9, 0), papier:Lerp(C.neige, 0.12), M.Fabric)
		piece(V(t * 0.16, t * 1.01, t * 1.1), cf * CFrame.new(0, t * 0.51, 0), ruban, M.Fabric)
		piece(V(t * 1.1, t * 1.01, t * 0.16), cf * CFrame.new(0, t * 0.51, 0), ruban, M.Fabric)
		for s = -1, 1, 2 do
			piece(V(t * 0.4, t * 0.2, t * 0.16), cf * CFrame.new(s * t * 0.2, t * 1.12, 0) * A(0, 0, s * 0.55), ruban, M.Fabric, LIBRE)
			piece(V(t * 0.36, t * 0.06, t * 0.14), cf * CFrame.new(s * t * 0.26, t * 1.03, -t * 0.1) * A(0, s * 0.5, -s * 0.2), ruban, M.Fabric, LIBRE)
		end
		k.masse(t * 0.9, t * 0.2, t * 0.8, cf * CFrame.new(t * 0.1, t * 1.0, t * 0.14))
	end
	-- Drapeau au vent : trois pans décalés
	function k.drapeau(cf, h, couleur)
		k.cyl(h, 0.8, cf * CFrame.new(0, h / 2, 0), C.sombre, M.Wood, LIBRE)
		piece(V(1.7, 1.7, 1.7), cf * CFrame.new(0, h + 0.6, 0), C.dore, M.Metal, { Shape = BOULE, CanCollide = false })
		-- Étoffe d'un seul tenant : quatre plis à la même hauteur, sans jour entre eux
		local haut = h * 0.3
		local bout = V(0.3, h * 0.82, 0)
		for q = 0, 3 do
			local suite = bout + V(1.9, 0, if q % 2 == 0 then 0.75 else -0.75)
			local pli = cf * CFrame.lookAt((bout + suite) / 2, suite)
			piece(V(0.22, haut, (suite - bout).Magnitude + 0.2), pli, couleur:Lerp(C.fer, if q % 2 == 0 then 0 else 0.22), M.Fabric, LIBRE)
			piece(V(0.3, haut * 0.07, (suite - bout).Magnitude + 0.2), pli * CFrame.new(0, -haut * 0.4, 0), C.dore, M.Fabric, LEGER)
			bout = suite
		end
	end
	function k.cloture(a, b, n)
		local cf = CFrame.lookAt(a, b)
		local long = (b - a).Magnitude
		for i = 0, n do
			local c = cf * CFrame.new(0, 0, -long * i / n)
			piece(V(1.1, 5, 1.1), c * CFrame.new(0, 2.2, 0) * A(0, 0, (i * 7 % 5 - 2) * 0.02), C.sombre, M.Wood, LIBRE)
			k.masse(1.7, 1, 1.7, c * CFrame.new(0, 4.8, 0))
		end
		for _, y in { 1.8, 3.6 } do
			piece(V(0.5, 0.7, long), cf * CFrame.new(0, y, -long / 2), C.bois, M.Wood, LIBRE)
		end
		piece(V(0.7, 0.35, long), cf * CFrame.new(0, 4.05, -long / 2), C.neige, M.Snow, LEGER)
	end
	-- Rempart crénelé : face vers -Z, de largeur `l`
	function k.rempart(cf, l, h)
		piece(V(l, h, 7), cf * CFrame.new(0, h / 2, 0), C.pierre, M.Brick)
		piece(V(l + 0.4, 3, 8.4), cf * CFrame.new(0, 1.5, 0), C.roche, M.Slate)
		piece(V(l + 0.4, 1.4, 8.6), cf * CFrame.new(0, h - 0.6, 0), C.roche, M.Slate)
		k.glacons(cf * CFrame.new(0, h - 1.3, -4.1), l, math.floor(l / 4), 5)
		local n = math.floor(l / 7)
		for i = 0, n - 1 do
			local x = -l / 2 + (i + 0.5) * l / n
			piece(V(l / n * 0.56, 3.6, 2), cf * CFrame.new(x, h + 1.8, -3), C.pierre, M.Brick)
			k.masse(l / n * 0.62, 1.7, 2.7, cf * CFrame.new(x, h + 3.7, -3))
			if i % 2 == 0 then
				piece(V(1, 5, 0.6), cf * CFrame.new(x, h * 0.55, -3.4), rgb(20, 24, 34)) -- meurtrière
			end
		end
		for i = 0, math.floor(l / 9) do -- pierres en saillie
			piece(V(3.4, 1.5, 0.7), cf * CFrame.new(-l / 2 + 3 + i * 8.7 % (l - 6), 4 + (i * 13) % (h - 8), -3.4), C.pierre:Lerp(C.roche, i % 3 * 0.4), M.Slate, LEGER)
		end
	end
	function k.tour(cf, d, h, toit)
		k.cyl(h, d, cf * CFrame.new(0, h / 2, 0), C.pierre, M.Brick)
		k.cyl(3, d + 2.4, cf * CFrame.new(0, 1.5, 0), C.roche, M.Slate)
		k.cyl(3, d + 3.4, cf * CFrame.new(0, h, 0), C.roche, M.Slate)
		for q = 0, 7 do
			local c = cf * A(0, q * PI / 4, 0)
			piece(V(d * 0.24, 4, 2), c * CFrame.new(0, h + 3.4, -d / 2 - 0.6), C.pierre, M.Brick)
			k.masse(d * 0.28, 1.8, 2.6, c * CFrame.new(0, h + 5.5, -d / 2 - 0.6))
			k.glacons(c * CFrame.new(0, h - 1.4, -d / 2 - 1.4), d * 0.4, 4, 4)
		end
		for q = 0, 1 do
			piece(V(1.6, 6, 1), cf * A(0, q * PI / 2 - PI / 4, 0) * CFrame.new(0, h * 0.7, -d / 2), rgb(236, 158, 76), M.Neon)
		end
		if toit then
			for q = 0, 7 do -- flèche à huit pans
				for s = 0, 1 do
					k.pointe((d + 4) * 0.42 * (1 - s * 0.08), d * 1.5 * (1 - s * 0.45), 0.8, cf * A(0, q * PI / 4, 0) * CFrame.new(0, h + 5 + s * d * 0.66, -(d + 4) * 0.5 * (1 - s * 0.44)) * A(0.33, 0, 0) * CFrame.new(0, 0, -s * 0.3), if s == 0 then C.nuit else C.neige, if s == 0 then M.Slate else M.Snow)
				end
			end
		end
	end
	return k
end
return Decor
