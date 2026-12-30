-- Les épées et les objets inventés pour ce jeu, dessinés pièce par pièce. Une épée pointe vers +Y, la poignée est à l'origine.
local Inventions = {}
local V, A, rgb, pi = Vector3.new, CFrame.Angles, Color3.fromRGB, math.pi
local BLANC, OR = rgb(255, 250, 242), rgb(255, 200, 74)
local DEBOUT, FACE = A(0, 0, pi / 2), A(0, pi / 2, 0) -- cylindre vertical ; disque tourné vers l'avant

local origine, modele
local function poser(classe, forme, taille, cf, couleur, neon, transparence)
	local p = Instance.new(classe)
	if forme then
		p.Shape = forme
	end
	p.Name = if modele:FindFirstChild("Handle") then "Piece" else "Handle"
	p.Size, p.CFrame, p.Color, p.Transparency = taille, origine * cf, couleur, transparence or 0
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.CanCollide, p.CanTouch, p.CanQuery, p.Massless, p.Anchored, p.CastShadow = false, false, false, true, true, false
	p.Parent = modele
	return p
end
local function bloc(x, y, z, cf, c, neon, tr)
	return poser("Part", Enum.PartType.Block, V(x, y, z), cf, c, neon, tr)
end
local function boule(d, cf, c, neon, tr)
	return poser("Part", Enum.PartType.Ball, V(d, d, d), cf, c, neon, tr)
end
local function tube(h, d, cf, c, neon, tr)
	return poser("Part", Enum.PartType.Cylinder, V(h, d, d), cf * DEBOUT, c, neon, tr)
end
local function disque(e, d, cf, c, neon, tr)
	return poser("Part", Enum.PartType.Cylinder, V(e, d, d), cf * FACE, c, neon, tr)
end
-- Triangle : base centrée sur `cf`, pointe vers le haut
local function pointe(l, h, e, cf, c, neon, tr)
	poser("WedgePart", nil, V(e, h, l / 2), cf * CFrame.new(l / 4, h / 2, 0) * A(0, -pi / 2, 0), c, neon, tr)
	poser("WedgePart", nil, V(e, h, l / 2), cf * CFrame.new(-l / 4, h / 2, 0) * A(0, pi / 2, 0), c, neon, tr)
end
local function coeur(t, e, cf, c)
	for s = -1, 1, 2 do
		disque(e, t * 0.58, cf * CFrame.new(s * t * 0.21, t * 0.16, 0), c)
	end
	bloc(t * 0.59, t * 0.59, e, cf * CFrame.new(0, -t * 0.05, 0) * A(0, 0, pi / 4), c)
end
local function poignee(cuir, metal, gemme, longueur)
	local l = longueur or 1.7
	tube(l, 0.27, CFrame.new(), cuir)
	for k = 0, 6 do -- les croisillons du cuir
		bloc(0.31, 0.07, 0.31, CFrame.new(0, (k / 6 - 0.5) * (l - 0.25), 0) * A(0, 0, if k % 2 == 0 then 0.45 else -0.45), metal)
	end
	tube(0.14, 0.42, CFrame.new(0, -l / 2, 0), metal)
	pointe(0.34, 0.5, 0.26, CFrame.new(0, -l / 2 - 0.05, 0) * A(0, 0, pi), metal)
	bloc(0.2, 0.2, 0.34, CFrame.new(0, -l / 2 - 0.12, 0) * A(0, 0, pi / 4), gemme, true)
end
local NUIT, FER, FERCLAIR = rgb(22, 20, 34), rgb(52, 52, 72), rgb(104, 108, 136)
-- Segment de lame entre deux points du plan de l'épée
local function trait(x1, y1, x2, y2, l, e, c, neon, z)
	local dx, dy = x2 - x1, y2 - y1
	bloc(l, math.sqrt(dx * dx + dy * dy) + l * 0.12, e, CFrame.new((x1 + x2) / 2, (y1 + y2) / 2, z or 0) * A(0, 0, math.atan2(-dx, dy)), c, neon)
end
-- Pique orientée : part de (x, y), longueur h, angle a
local function pique(x, y, l, h, e, a, c, neon)
	pointe(l, h, e, CFrame.new(x, y, 0) * A(0, 0, a), c, neon)
end
-- Lame effilée à deux tranchants : un corps en tranches qui s'affinent, un fil clair, une arête lumineuse
local function lame(y, h, l, corps, fil, lueur)
	bloc(l, h, 0.13, CFrame.new(0, y + h / 2, 0), fil)
	bloc(l * 0.72, h, 0.24, CFrame.new(0, y + h / 2, 0), corps)
	pointe(l, l * 1.7, 0.13, CFrame.new(0, y + h, 0), fil)
	pointe(l * 0.72, l * 1.35, 0.24, CFrame.new(0, y + h, 0), corps)
	bloc(l * 0.14, h * 0.94, 0.29, CFrame.new(0, y + h * 0.5, 0), lueur, true)
	pointe(l * 0.14, l * 0.8, 0.29, CFrame.new(0, y + h * 0.97, 0), lueur, true)
end

local DESSINS = {
	-- Nocturne : katana noir, tranchant de lumière bleue
	Nocturne = function()
		local LUEUR = rgb(70, 170, 255)
		poignee(rgb(26, 30, 60), OR, LUEUR, 2)
		disque(0.16, 1, CFrame.new(0, 1.08, 0) * A(pi / 2, 0, 0), OR)
		disque(0.2, 0.8, CFrame.new(0, 1.08, 0) * A(pi / 2, 0, 0), NUIT)
		tube(0.3, 0.42, CFrame.new(0, 1.28, 0), OR)
		local cf = CFrame.new(0, 1.35, 0)
		for k = 0, 10 do
			cf *= A(0, 0, -0.026)
			local l = 0.44 - k * 0.008
			bloc(l * 0.62, 0.42, 0.17, cf * CFrame.new(-l * 0.2, 0.19, 0), NUIT)
			bloc(l * 0.3, 0.42, 0.12, cf * CFrame.new(l * 0.16, 0.19, 0), FERCLAIR)
			bloc(l * 0.2, 0.42, 0.07, cf * CFrame.new(l * 0.38, 0.19, 0), LUEUR, true)
			cf *= CFrame.new(0, 0.385, 0)
		end
		poser("WedgePart", nil, V(0.15, 0.62, 0.38), cf * CFrame.new(-0.02, 0.29, 0) * A(0, pi / 2, 0), NUIT)
		poser("WedgePart", nil, V(0.07, 0.7, 0.16), cf * CFrame.new(0.13, 0.33, 0) * A(0, pi / 2, 0), LUEUR, true)
	end,
	-- Voltage : un éclair forgé
	Voltage = function()
		local LUEUR, JAUNE = rgb(255, 240, 90), rgb(255, 196, 30)
		poignee(rgb(40, 34, 20), JAUNE, LUEUR)
		for s = -1, 1, 2 do
			trait(0, 1, s * 0.75, 1.25, 0.3, 0.3, FER)
			pique(s * 0.7, 1.2, 0.36, 0.95, 0.26, -s * 0.5, NUIT)
			pique(s * 0.7, 1.28, 0.16, 0.7, 0.32, -s * 0.5, LUEUR, true)
		end
		bloc(0.5, 0.5, 0.42, CFrame.new(0, 1.1, 0) * A(0, 0, pi / 4), JAUNE)
		bloc(0.28, 0.28, 0.48, CFrame.new(0, 1.1, 0) * A(0, 0, pi / 4), LUEUR, true)
		local zig = { { 0, 1.3 }, { 0.34, 2.45 }, { -0.26, 2.85 }, { 0.2, 4.1 }, { -0.24, 4.45 }, { 0.05, 5.3 } }
		for k = 1, #zig - 1 do
			local a, b = zig[k], zig[k + 1]
			trait(a[1], a[2], b[1], b[2], 0.64 - k * 0.05, 0.16, JAUNE)
			trait(a[1], a[2], b[1], b[2], 0.44 - k * 0.04, 0.26, NUIT)
			trait(a[1], a[2], b[1], b[2], 0.13, 0.32, LUEUR, true)
		end
		pique(0.02, 5.2, 0.4, 0.95, 0.2, -0.18, LUEUR, true)
		pique(0.36, 2.4, 0.4, 0.75, 0.2, -1.25, JAUNE)
		pique(-0.3, 2.9, 0.4, 0.7, 0.2, 1.2, JAUNE)
		pique(0.24, 4.1, 0.34, 0.6, 0.2, -1.2, JAUNE)
	end,
	-- Comète : espadon d'obsidienne fendu par la lave
	Comete = function()
		local LAVE, BRAISE = rgb(255, 150, 40), rgb(255, 78, 24)
		poignee(rgb(60, 24, 20), FERCLAIR, LAVE, 2)
		bloc(2, 0.34, 0.44, CFrame.new(0, 1.16, 0), FER)
		for s = -1, 1, 2 do
			pique(s * 0.95, 1.05, 0.5, 1.1, 0.4, -s * 1.05, FER)
			pique(s * 0.55, 1.35, 0.42, 0.8, 0.3, -s * 0.35, NUIT)
			bloc(0.24, 0.24, 0.52, CFrame.new(s * 0.72, 1.16, 0) * A(0, 0, pi / 4), LAVE, true)
		end
		bloc(1.16, 3.2, 0.2, CFrame.new(0, 2.95, 0), BRAISE, true)
		bloc(1.04, 3.24, 0.32, CFrame.new(0, 2.95, 0), NUIT)
		pointe(1.16, 1.5, 0.2, CFrame.new(0, 4.55, 0), BRAISE, true)
		pointe(1, 1.25, 0.32, CFrame.new(0, 4.55, 0), NUIT)
		for k = 0, 3 do -- dents d'obsidienne
			for s = -1, 1, 2 do
				pique(s * 0.48, 1.75 + k * 0.78 + (s + 1) * 0.12, 0.5, 0.62, 0.26, -s * 0.95, FER)
			end
		end
		local fente = { { 0, 1.4 }, { 0.16, 2 }, { -0.14, 2.6 }, { 0.12, 3.25 }, { -0.1, 3.9 }, { 0.06, 4.5 }, { 0, 5.2 } }
		for k = 1, #fente - 1 do
			trait(fente[k][1], fente[k][2], fente[k + 1][1], fente[k + 1][2], 0.15, 0.38, LAVE, true)
		end
		for k, b in { { 0.16, 2, 0.42, 2.25 }, { -0.14, 2.6, -0.42, 2.9 }, { 0.12, 3.25, 0.4, 3.55 }, { -0.1, 3.9, -0.36, 4.15 } } do
			trait(b[1], b[2], b[3], b[4], 0.09, 0.37, BRAISE, true)
		end
	end,
	-- Glaciale : un cristal de givre arraché à la banquise
	Glaciale = function()
		local GLACE, CLAIR, FOND = rgb(120, 216, 255), rgb(222, 248, 255), rgb(38, 98, 176)
		poignee(rgb(24, 40, 76), FERCLAIR, GLACE)
		for k = 0, 2 do
			for s = -1, 1, 2 do
				pique(s * 0.15, 1.05, 0.42 - k * 0.05, 1.35 - k * 0.25, 0.32 - k * 0.04, -s * (0.55 + k * 0.5), if k % 2 == 0 then FOND else GLACE)
			end
		end
		bloc(0.46, 0.46, 0.46, CFrame.new(0, 1.05, 0) * A(0, 0, pi / 4), FERCLAIR)
		bloc(0.28, 0.28, 0.52, CFrame.new(0, 1.05, 0) * A(0, 0, pi / 4), CLAIR, true)
		lame(1.3, 2.9, 0.86, FOND, GLACE, CLAIR)
		for k, c in { { 1, 2, 0.5, 1.2, 0.5 }, { -1, 2.4, 0.46, 1.25, 0.42 }, { 1, 3, 0.42, 1.2, 0.36 }, { -1, 3.5, 0.36, 1.05, 0.32 }, { 1, 3.95, 0.3, 0.85, 0.28 } } do
			pique(c[1] * 0.3, c[2], c[3], c[4], 0.2, -c[1] * c[5], if k % 2 == 0 then CLAIR else GLACE)
			pique(c[1] * 0.3, c[2], c[3] * 0.45, c[4] * 0.8, 0.26, -c[1] * c[5], FOND)
		end
	end,
	-- Faucheuse : la faux qui ralentit le temps
	Faucheuse = function()
		local SANG, VIF = rgb(150, 12, 44), rgb(255, 40, 84)
		tube(6, 0.22, CFrame.new(0, 1.6, 0), NUIT)
		for k = 0, 4 do
			tube(0.12, 0.32, CFrame.new(0, -1.1 + k * 0.42, 0), if k % 2 == 0 then FERCLAIR else VIF, k % 2 == 1)
		end
		pointe(0.36, 0.8, 0.26, CFrame.new(0, -1.35, 0) * A(0, 0, pi), FERCLAIR)
		bloc(0.62, 0.9, 0.44, CFrame.new(0, 4.35, 0), FER)
		bloc(0.4, 0.4, 0.54, CFrame.new(0, 4.4, 0) * A(0, 0, pi / 4), VIF, true)
		pique(0, 4.75, 0.5, 1.1, 0.3, 0.1, FER)
		pique(0.25, 4.5, 0.42, 1.1, 0.26, -1.1, FER)
		pique(0.25, 4.2, 0.34, 0.8, 0.26, -1.7, NUIT)
		for k = 0, 11 do -- la grande lame en croissant
			local u, v = k / 12, (k + 1) / 12
			local function arc(w, r)
				local a = 0.35 + w * 1.75
				return -0.05 - math.sin(a) * 3.3 * w - w * 0.25 + r * 0, 4.55 + math.sin(w * pi * 0.62) * 0.95 - w * w * 2.5
			end
			local x1, y1 = arc(u, 0)
			local x2, y2 = arc(v, 0)
			local l = 1.02 * (1 - u) ^ 0.75 + 0.06
			trait(x1, y1, x2, y2, l, 0.2, NUIT)
			local dx, dy = x2 - x1, y2 - y1
			local n = math.sqrt(dx * dx + dy * dy)
			local nx, ny = -dy / n, dx / n -- vers l'intérieur du croissant
			trait(x1 + nx * l * 0.5, y1 + ny * l * 0.5, x2 + nx * l * 0.44, y2 + ny * l * 0.44, 0.17 * (1 - u * 0.5), 0.11, VIF, true)
			trait(x1 - nx * l * 0.42, y1 - ny * l * 0.42, x2 - nx * l * 0.38, y2 - ny * l * 0.38, 0.16 * (1 - u * 0.5), 0.27, SANG)
			if k == 11 then
				pique(x1, y1, 0.24, 1.15, 0.2, math.atan2(-dx, dy), NUIT)
				pique(x1 + nx * 0.1, y1 + ny * 0.1, 0.1, 1, 0.11, math.atan2(-dx, dy), VIF, true)
			elseif k == 2 or k == 5 or k == 8 then
				pique(x1 - nx * l * 0.4, y1 - ny * l * 0.4, 0.42 - k * 0.025, 0.8 - k * 0.04, 0.22, math.atan2(nx, -ny) + 0.35, FER)
			end
		end
	end,
	-- Éclipse : une lame brisée dont les éclats flottent autour d'un astre
	Eclipse = function()
		local LUEUR, MAGENTA, OMBRE = rgb(186, 96, 255), rgb(255, 70, 214), rgb(40, 18, 74)
		poignee(OMBRE, OR, MAGENTA, 2)
		disque(0.2, 1.7, CFrame.new(0, 1.55, 0), OR)
		disque(0.26, 1.46, CFrame.new(0, 1.55, 0), LUEUR, true)
		disque(0.34, 1.2, CFrame.new(0.1, 1.6, 0), NUIT)
		for k = 0, 6 do -- la couronne solaire
			pique(math.sin(k * 0.62 - 1.86) * 0.8, 1.55 - math.cos(k * 0.62 - 1.86) * 0.8, 0.3, if k % 2 == 0 then 0.85 else 0.5, 0.2, pi + (k * 0.62 - 1.86), if k % 2 == 0 then OR else MAGENTA, k % 2 == 1)
		end
		for s = -1, 1, 2 do
			pique(s * 0.7, 1.75, 0.5, 1.5, 0.24, -s * 0.42, OMBRE)
			pique(s * 0.72, 1.8, 0.2, 1.2, 0.3, -s * 0.42, LUEUR, true)
		end
		local y = 2.4
		for k, m in { { 0.92, 0.95, 0.02 }, { 0.84, 0.85, -0.05 }, { 0.72, 0.8, 0.05 } } do -- morceaux séparés par de la lumière
			bloc(m[1], m[2], 0.14, CFrame.new(m[3], y + m[2] / 2, 0) * A(0, 0, m[3] * 0.8), LUEUR, true)
			bloc(m[1] * 0.84, m[2] - 0.06, 0.26, CFrame.new(m[3], y + m[2] / 2, 0) * A(0, 0, m[3] * 0.8), OMBRE)
			bloc(0.1, m[2] - 0.1, 0.32, CFrame.new(m[3], y + m[2] / 2, 0), MAGENTA, true)
			for s = -1, 1, 2 do
				pique(m[3] + s * m[1] * 0.4, y + 0.18, 0.34, 0.6, 0.2, -s * 0.8, OMBRE)
			end
			y += m[2] + 0.12
		end
		pointe(0.68, 1.45, 0.14, CFrame.new(0, y, 0), LUEUR, true)
		pointe(0.52, 1.15, 0.26, CFrame.new(0, y, 0), OMBRE)
		pointe(0.12, 0.9, 0.32, CFrame.new(0, y, 0), MAGENTA, true)
		for k, e in { { -1, 3.5, 0.3, 0.7, 0.3 }, { 1.05, 3.9, 0.26, 0.6, -0.4 }, { -0.85, 4.8, 0.22, 0.5, 0.2 }, { 0.8, 5.2, 0.2, 0.45, -0.2 } } do -- éclats
			pique(e[1], e[2], e[3], e[4], 0.14, e[5], if k % 2 == 0 then MAGENTA else LUEUR, true)
			pique(e[1], e[2], e[3], e[4] * 0.55, 0.14, e[5] + pi, OMBRE)
		end
	end,

	------------------------------------------------ objets : métal sombre et lumière
	Soin = function()
		local VIE = rgb(80, 255, 150)
		bloc(2.9, 1.9, 0.95, CFrame.new(), FER)
		bloc(2.7, 0.16, 1.02, CFrame.new(0, 0.5, 0), NUIT)
		for x = -1, 1, 2 do
			for y = -1, 1, 2 do
				bloc(0.5, 0.5, 1.08, CFrame.new(x * 1.28, y * 0.78, 0), FERCLAIR)
			end
			bloc(0.2, 0.5, 0.3, CFrame.new(x * 0.65, 1.15, 0), NUIT)
			bloc(0.1, 1, 1.02, CFrame.new(x * 1.42, -0.05, 0), VIE, true)
		end
		bloc(1.5, 0.22, 0.32, CFrame.new(0, 1.4, 0), NUIT)
		disque(1.06, 1.36, CFrame.new(0, -0.15, 0), NUIT)
		coeur(1, 0.2, CFrame.new(0, -0.14, -0.52), VIE)
		trait(-1.1, -0.15, -0.72, -0.15, 0.08, 1.02, VIE, true)
		trait(0.72, -0.15, 1.1, -0.15, 0.08, 1.02, VIE, true)
	end,
	Turbo = function()
		local ELEC = rgb(80, 200, 255)
		tube(1.9, 1.3, CFrame.new(0, -0.3, 0), rgb(20, 60, 130), false, 0.25)
		tube(1.6, 1.02, CFrame.new(0, -0.38, 0), ELEC, true)
		for _, y in { -1.3, -0.35, 0.65 } do
			tube(0.22, 1.42, CFrame.new(0, y, 0), FER)
		end
		tube(0.5, 0.9, CFrame.new(0, 0.95, 0), FER)
		tube(0.34, 0.62, CFrame.new(0, 1.3, 0), FERCLAIR)
		tube(0.3, 0.78, CFrame.new(0, 1.55, 0), NUIT)
		for k = 0, 2 do
			bloc(0.18, 2, 0.18, A(0, k * pi / 1.5 + 0.5, 0) * CFrame.new(0, -0.3, 0.7), FERCLAIR)
		end
		pointe(0.5, 0.85, 0.12, CFrame.new(0.08, -0.45, -0.72) * A(0, 0, -0.2), BLANC, true)
		pointe(0.5, 0.85, 0.12, CFrame.new(-0.08, -0.2, -0.72) * A(0, 0, pi - 0.2), BLANC, true)
	end,
	Bulle = function() -- une sphère d'énergie en hexagones
		local ENERGIE, PALE = rgb(70, 200, 255), rgb(196, 242, 255)
		boule(2.9, CFrame.new(), ENERGIE, false, 0.62)
		boule(1.05, CFrame.new(), PALE, true)
		for i = -2, 2 do
			local n = if i == 0 then 9 elseif math.abs(i) == 1 then 8 else 4
			for k = 0, n - 1 do
				local cf = A(0, (k + (i % 2) * 0.5) * 2 * pi / n, 0) * A(i * 0.56, 0, 0) * CFrame.new(0, 0, -1.47)
				for c = 0, 5 do
					bloc(0.44, 0.05, 0.05, cf * A(0, 0, c * pi / 3) * CFrame.new(0, 0.38, 0), PALE, true)
				end
			end
		end
	end,
	Piege = function() -- mine à choc
		local ALERTE = rgb(255, 72, 60)
		tube(0.5, 2.7, CFrame.new(0, -0.6, 0), FER)
		tube(0.34, 2.3, CFrame.new(0, -0.25, 0), NUIT)
		tube(0.12, 1.75, CFrame.new(0, -0.04, 0), ALERTE, true)
		tube(0.3, 1.45, CFrame.new(0, 0.08, 0), FERCLAIR)
		boule(1, CFrame.new(0, 0.3, 0), ALERTE, true)
		for k = 0, 7 do
			local cf = A(0, k * pi / 4 + pi / 8, 0)
			pointe(0.46, 1.15, 0.22, cf * CFrame.new(0, -0.45, -1.2) * A(-0.4, 0, 0), FERCLAIR)
			bloc(0.34, 0.2, 0.7, cf * CFrame.new(0, -0.75, -1.4), NUIT)
		end
	end,
	Fantome = function() -- voile d'ombre : un masque dans la fumée
		local AME = rgb(190, 120, 255)
		for k = 0, 9 do
			local a = k * pi / 5
			boule(1.25 - (k % 3) * 0.2, CFrame.new(math.cos(a) * 1.15, math.sin(a) * 1.05, 0.5), rgb(62, 36, 104), false, 0.45)
		end
		disque(0.5, 1.9, CFrame.new(0, 0.3, 0), NUIT)
		pointe(1.75, 1.6, 0.5, CFrame.new(0, 0.05, 0) * A(0, 0, pi), NUIT)
		for s = -1, 1, 2 do
			pique(s * 0.68, 0.75, 0.62, 1.35, 0.34, -s * 0.42, FER)
			pique(s * 0.68, 0.85, 0.24, 1, 0.42, -s * 0.42, AME, true)
			pointe(0.34, 0.62, 0.2, CFrame.new(s * 0.2, 0.2, -0.24) * A(0, 0, -s * 1.15), AME, true)
			trait(s * 0.62, -0.1, s * 0.12, -1, 0.09, 0.56, FERCLAIR)
		end
		bloc(0.26, 0.26, 0.6, CFrame.new(0, 0.82, 0) * A(0, 0, pi / 4), AME, true)
	end,
	Drone = function()
		local VIE = rgb(80, 255, 150)
		boule(1.55, CFrame.new(), FER)
		tube(0.5, 1.85, CFrame.new(), NUIT)
		tube(0.12, 1.92, CFrame.new(), VIE, true)
		disque(0.3, 0.95, CFrame.new(0, 0, -0.78), NUIT)
		disque(0.34, 0.62, CFrame.new(0, 0, -0.8), VIE, true)
		for x = -1, 1, 2 do
			for z = -1, 1, 2 do
				bloc(1.4, 0.16, 0.26, CFrame.new(x * 0.95, 0.35, z * 0.7) * A(0, x * z * 0.62, x * 0.1), FERCLAIR)
				tube(0.44, 0.36, CFrame.new(x * 1.5, 0.5, z * 1.05), NUIT)
				tube(0.05, 1.45, CFrame.new(x * 1.5, 0.78, z * 1.05), VIE, true, 0.6)
				bloc(1.4, 0.07, 0.15, CFrame.new(x * 1.5, 0.82, z * 1.05) * A(0, x + z, 0), FERCLAIR)
			end
			pointe(0.3, 0.75, 0.18, CFrame.new(x * 0.45, -0.7, 0) * A(0, 0, pi - x * 0.3), FERCLAIR)
		end
	end,
}

local EPEES = { Nocturne = true, Voltage = true, Comete = true, Glaciale = true, Faucheuse = true, Eclipse = true }
-- Construit l'objet autour de `cf` ; la première pièce s'appelle Handle
function Inventions.batir(id, cf)
	origine, modele = cf or CFrame.new(), Instance.new("Model")
	modele.Name = id
	DESSINS[id]()
	return modele
end
-- Une petite vitrine 3D : l'épée est penchée, l'objet vu de trois quarts. `angle` la fait tourner.
function Inventions.exposer(id, vue, cam, angle)
	local epee = EPEES[id] == true
	if vue:GetAttribute("Objet") ~= id then
		vue:SetAttribute("Objet", id)
		local ancien = vue:FindFirstChildOfClass("Model")
		if ancien then
			ancien:Destroy()
		end
		Inventions.batir(id, if epee then A(0, 0, -pi / 4) * CFrame.new(0, -2.25, 0) else CFrame.new(0, -0.15, 0)).Parent = vue
	end
	local a, d = if epee then angle else angle - 0.45, if epee then 14.6 elseif id == "Drone" then 10.4 else 9
	cam.CFrame = CFrame.lookAt(V(math.sin(a) * d, if epee then 0.6 else 3, -math.cos(a) * d), V(0, if id == "Piege" then -0.3 else 0, 0))
end
return Inventions
