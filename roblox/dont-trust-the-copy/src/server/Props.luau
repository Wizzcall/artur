-- Bibliothèque de meubles détaillés. Chaque meuble tient dans 8 x 8 studs :
-- dos au mur côté +Z, face au joueur côté -Z, posé sur y = 0.
-- Règle : jamais une boîte nue. Les coussins sont arrondis, les pieds tournés, les portes moulurées.
local Props = {}

local M = Enum.Material
local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local WOOD, DARKWOOD, OAK = rgb(94, 66, 46), rgb(50, 34, 26), rgb(128, 94, 62)
local STEEL, IRON, BLACK = rgb(142, 146, 152), rgb(58, 60, 65), rgb(16, 16, 19)
local CREAM, WHITE, BRASS = rgb(200, 190, 168), rgb(212, 212, 208), rgb(150, 116, 58)
local RUST = rgb(116, 70, 48)

-- ===== Outils =====
-- Fabrique liée à un repère : add(taille, x, y, z, couleur, matière, options)
-- options : rx ry rz (degrés), shape, round (ellipsoïde), wedge, alpha, shine, ghost, name
function Props.maker(parent, origin)
	return setmetatable({ parent = parent, origin = origin }, {
		__call = function(_, sx, sy, sz, x, y, z, color, material, options)
			local o = options or {}
			local p = Instance.new(if o.wedge then "WedgePart" else "Part")
			p.Size = Vector3.new(sx, sy, sz)
			p.CFrame = origin * CFrame.new(x, y, z) * CFrame.Angles(math.rad(o.rx or 0), math.rad(o.ry or 0), math.rad(o.rz or 0))
			p.Color = color
			p.Material = material or M.Wood
			if o.round then
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = p
			elseif not o.wedge then
				p.Shape = o.shape or Enum.PartType.Block
			end
			p.Transparency = o.alpha or 0
			p.Reflectance = o.shine or 0
			p.Anchored = true
			p.TopSurface = Enum.SurfaceType.Smooth
			p.BottomSurface = Enum.SurfaceType.Smooth
			local small = math.max(sx, sy, sz) < 1.6 or math.min(sx, sy, sz) < 0.2
			p.CanCollide = not small and not o.ghost
			p.CastShadow = not small
			-- Les petits détails ne coûtent rien à la physique et n'arrêtent aucun regard
			p.CanTouch, p.CanQuery = false, not small
			p.Name = o.name or "Prop"
			p.Parent = parent
			return p
		end,
	})
end

-- Un sous-repère : ce qu'on y pose tourne et bouge ensemble
local function sub(add, x, y, z, rx, ry, rz)
	return Props.maker(add.parent, add.origin * CFrame.new(x, y, z) * CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0)))
end

local function glow(part, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness or 1
	l.Parent = part
	return l
end

local function particles(part, texture, color, rate, size, speed, life)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/" .. texture .. "_main.dds"
	e.Color = ColorSequence.new(color)
	e.Rate = rate
	e.Size = NumberSequence.new(size, size * 0.3)
	e.Speed = NumberRange.new(speed)
	e.Lifetime = NumberRange.new(life)
	if texture == "fire" then
		e.LightEmission, e.LightInfluence = 0.9, 0
		e.Transparency = NumberSequence.new(0.25, 1)
		e.Acceleration = Vector3.new(0, 4, 0)
		e.Rotation, e.RotSpeed = NumberRange.new(-20, 20), NumberRange.new(-60, 60)
	else
		e.LightInfluence = 1
		e.Transparency = NumberSequence.new(0.3, 1)
		e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-30, 30)
	end
	e.Parent = part
	return e
end

-- Cylindre debout, centré en y
local function post(add, h, d, x, y, z, color, material, options)
	local o = options or {}
	o.shape, o.rz = CYL, 90
	return add(h, d, d, x, y, z, color, material or M.Wood, o)
end

-- Cylindre entre deux points
local function tube(add, a, b, d, color, material)
	local gap = b - a
	local flat = math.sqrt(gap.X * gap.X + gap.Z * gap.Z)
	local bend = sub(add, (a.X + b.X) / 2, (a.Y + b.Y) / 2, (a.Z + b.Z) / 2, 0, math.deg(math.atan2(-gap.Z, gap.X)))
	return bend(gap.Magnitude, d, d, 0, 0, 0, color, material or M.Metal, { shape = CYL, rz = math.deg(math.atan2(gap.Y, flat)) })
end

-- Tuyau coudé : une boule à chaque coude
local function pipe(add, d, color, material, points)
	for i = 2, #points do
		tube(add, points[i - 1], points[i], d, color, material)
		if i < #points then
			add(d, d, d, points[i].X, points[i].Y, points[i].Z, color, material or M.Metal, { shape = BALL })
		end
	end
end

local function v(x, y, z)
	return Vector3.new(x, y, z)
end

-- Bloc aux arêtes rondes : coussins, matelas, dossiers, émail
local function soft(add, w, h, d, x, y, z, color, material, r, options)
	local o = options or {}
	local at = sub(add, x, y, z, o.rx, o.ry, o.rz)
	-- Le côté mince devient toujours la hauteur : neuf pièces au lieu de vingt-trois
	if d < h and d <= w and r * 2 >= d - 0.12 then
		at, h, d = sub(at, 0, 0, 0, 90), d, h
	end
	r = math.min(r, h / 2, w / 2, d / 2)
	at(w - 2 * r, h, d - 2 * r, 0, 0, 0, color, material)
	if h - 2 * r > 0.05 then
		at(w, h - 2 * r, d - 2 * r, 0, 0, 0, color, material)
		at(w - 2 * r, h - 2 * r, d, 0, 0, 0, color, material)
	end
	for _, a in { -1, 1 } do
		for _, b in if h - 2 * r > 0.05 then { -1, 1 } else { 0 } do
			local ly = b * (h / 2 - r)
			at(w - 2 * r, 2 * r, 2 * r, 0, ly, a * (d / 2 - r), color, material, { shape = CYL })
			at(d - 2 * r, 2 * r, 2 * r, a * (w / 2 - r), ly, 0, color, material, { shape = CYL, ry = 90 })
			for _, c in { -1, 1 } do
				at(2 * r, 2 * r, 2 * r, a * (w / 2 - r), ly, c * (d / 2 - r), color, material, { shape = BALL })
			end
		end
		if h - 2 * r > 0.05 then
			for _, c in { -1, 1 } do
				post(at, h - 2 * r, 2 * r, a * (w / 2 - r), 0, c * (d / 2 - r), color, material)
			end
		end
	end
	return at
end

-- Un oreiller : gonflé au milieu, pincé aux bords
local function pillow(add, w, h, d, x, y, z, color, options)
	local o = options or {}
	local at = sub(add, x, y, z, o.rx, o.ry, o.rz)
	at(w, h, d, 0, 0, 0, color, M.Fabric, { round = true })
	at(w * 0.86, h * 0.5, d * 0.62, 0, 0, 0, color, M.Fabric, { round = true, ry = 22 })
	at(w * 0.86, h * 0.5, d * 0.62, 0, 0, 0, color, M.Fabric, { round = true, ry = -22 })
end

-- Pied tourné : base, boule, fût, bague
local function turned(add, h, d, x, y, z, color)
	post(add, h, d * 0.62, x, y + h / 2, z, color)
	add(d * 1.05, d * 0.8, d * 1.05, x, y + d * 0.4, z, color, M.Wood, { round = true })
	add(d, h * 0.34, d, x, y + h * 0.62, z, color, M.Wood, { round = true })
	post(add, d * 0.3, d * 1.05, x, y + h - d * 0.15, z, color)
end

local function legs(add, w, d, h, z, color, thick, centerX)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			turned(add, h, thick or 0.42, (centerX or 0) + sx * w / 2, 0, z + sz * d / 2, color)
		end
	end
end

-- Porte ou tiroir mouluré, face à -Z : cadre, creux, panneau bombé
local function framed(add, w, h, x, y, z, color, material, options)
	local o = options or {}
	local at = sub(add, x, y, z, 0, o.ry or 0)
	local rail = o.rail or math.min(w, h) * 0.16
	local dark = color:Lerp(BLACK, 0.35)
	at(w, h, 0.12, 0, 0, 0.06, dark, material)
	for _, s in { -1, 1 } do
		at(rail, h, 0.2, s * (w - rail) / 2, 0, 0, color, material)
		at(w, rail, 0.2, 0, s * (h - rail) / 2, 0, color, material)
	end
	at(w - rail * 3, h - rail * 3, 0.16, 0, 0, 0, color:Lerp(rgb(255, 255, 255), 0.04), material)
	return at
end

local function knob(add, x, y, z, color)
	add(0.16, 0.08, 0.08, x, y, z + 0.06, color or BRASS, M.Metal, { shape = CYL, ry = 90 })
	add(0.22, 0.22, 0.22, x, y, z - 0.06, color or BRASS, M.Metal, { shape = BALL })
end

-- Poignée en arc
local function handle(add, w, x, y, z, color, upright)
	local a = if upright then v(0, w / 2, 0) else v(w / 2, 0, 0)
	local mid, out = v(x, y, z), v(0, 0, -0.22)
	pipe(add, 0.1, color or STEEL, M.Metal, { mid - a, mid - a + out, mid + a + out, mid + a })
end

local function chair(add, x, z, turn, color, tipped)
	local at = if tipped then sub(add, x, 0.75, z, 92, turn, 0) else sub(add, x, 0, z, 0, turn)
	soft(at, 1.75, 0.24, 1.7, 0, 1.72, 0, color, M.Wood, 0.11)
	for _, s in { -1, 1 } do
		turned(at, 1.62, 0.24, s * 0.68, 0, -0.66, color)
		tube(at, v(s * 0.68, 0, 0.66), v(s * 0.68, 1.7, 0.68), 0.19, color, M.Wood)
		tube(at, v(s * 0.68, 1.7, 0.68), v(s * 0.74, 4.05, 1.02), 0.18, color, M.Wood)
		at(0.24, 0.24, 0.24, s * 0.74, 4.1, 1.03, color, M.Wood, { shape = BALL })
		tube(at, v(s * 0.68, 0.7, -0.66), v(s * 0.68, 0.7, 0.66), 0.11, color, M.Wood)
	end
	tube(at, v(-0.68, 0.95, -0.66), v(0.68, 0.95, -0.66), 0.11, color, M.Wood)
	at(1.4, 0.42, 0.13, 0, 3.7, 0.98, color, M.Wood, { rx = -8 })
	at(1.4, 0.2, 0.11, 0, 2.3, 0.79, color, M.Wood, { rx = -8 })
	for i = -1, 1 do
		tube(at, v(i * 0.38, 2.3, 0.79), v(i * 0.38, 3.6, 0.97), 0.11, color, M.Wood)
	end
end

local LEATHER = { rgb(78, 34, 30), rgb(42, 52, 44), rgb(38, 42, 60), rgb(92, 68, 44), rgb(58, 44, 38), rgb(120, 104, 78), rgb(66, 30, 42) }
local function books(add, x0, x1, y, z, seed)
	local rng = Random.new(seed)
	local x = x0
	while x < x1 - 0.4 do
		local w, h, d = rng:NextNumber(0.22, 0.46), rng:NextNumber(1.05, 1.55), rng:NextNumber(0.85, 1.05)
		local color = LEATHER[rng:NextInteger(1, #LEATHER)]
		local lean = if rng:NextNumber() < 0.14 then rng:NextNumber(5, 11) else 0
		local at = sub(add, x + w / 2 + lean * 0.01, y + h / 2, z, 0, 0, lean)
		at(w, h, d, 0, 0, 0, color, M.Leather)
		if w > 0.28 then -- nerfs dorés sur le dos
			for _, dy in { -0.28, 0.3 } do
				at(w + 0.015, 0.05, 0.03, 0, h * dy, -d / 2, BRASS, M.Metal)
			end
		end
		x += w + 0.02 + lean * 0.02
	end
end

local function candle(add, x, y, z)
	post(add, 0.08, 0.75, x, y + 0.04, z, BRASS, M.Metal)
	post(add, 0.62, 0.26, x, y + 0.38, z, CREAM, M.SmoothPlastic)
	add(0.36, 0.2, 0.36, x, y + 0.14, z, CREAM, M.SmoothPlastic, { round = true }) -- cire coulée
	add(0.1, 0.34, 0.1, x + 0.12, y + 0.42, z - 0.05, CREAM, M.SmoothPlastic, { round = true })
	local flame = add(0.13, 0.32, 0.13, x, y + 0.86, z, rgb(255, 176, 74), M.Neon, { round = true })
	glow(flame, rgb(255, 150, 60), 11, 0.8):AddTag("Flame")
end

local function bottle(add, h, d, x, y, z, color, label)
	post(add, h * 0.62, d, x, y + h * 0.31, z, color, M.Glass, { alpha = 0.2 })
	add(d, d * 0.8, d, x, y + h * 0.62, z, color, M.Glass, { round = true, alpha = 0.2 })
	post(add, h * 0.32, d * 0.42, x, y + h * 0.82, z, color, M.Glass, { alpha = 0.2 })
	post(add, h * 0.08, d * 0.5, x, y + h, z, BLACK, M.SmoothPlastic)
	if label then
		post(add, h * 0.28, d * 1.03, x, y + h * 0.3, z, CREAM, M.SmoothPlastic)
	end
end

-- Papier : léger, de travers, jamais parfaitement à plat
local function sheet(add, w, d, x, y, z, turn, color)
	add(w, 0.03, d, x, y, z, color or rgb(196, 188, 164), M.SmoothPlastic, { ry = turn })
end

-- Tissu qui tombe : des plis ronds côte à côte
local function drape(add, w, h, x, y, z, color, folds)
	local step = w / folds
	for i = 0, folds - 1 do
		post(add, h - (i % 3) * 0.12, step * 1.35, x - w / 2 + step * (i + 0.5), y + (i % 3) * 0.06, z + (i % 2) * step * 0.4,
			if i % 2 == 0 then color else color:Lerp(BLACK, 0.12), M.Fabric, { ghost = true })
	end
end

local function wheel(add, d, x, y, z, spokes, tyre, rim)
	-- Une roue pleine de face, creuse à l'œil : pneu, jante, moyeu, rayons
	for i = 0, 11 do
		local a = math.rad(i * 30)
		add(0.16, d * 0.29, 0.16, x, y + math.cos(a) * d * 0.46, z + math.sin(a) * d * 0.46, tyre, M.Rubber, { rx = i * 30 + 90 })
		if i < spokes then
			local b = math.rad(i * 360 / spokes)
			tube(add, v(x, y, z), v(x, y + math.cos(b) * d * 0.44, z + math.sin(b) * d * 0.44), 0.05, rim, M.Metal)
		end
	end
	add(0.3, 0.3, 0.3, x, y, z, rim, M.Metal, { shape = CYL })
end

-- ===== Chalet =====
function Props.sofa(add)
	local red, worn = rgb(92, 34, 34), rgb(108, 46, 42)
	add(6.8, 0.7, 2.9, 0, 0.95, 2, DARKWOOD, M.Wood)
	soft(add, 7, 2.7, 0.95, 0, 2.9, 3.4, red, M.Leather, 0.4, { rx = 9 })
	for i = -3, 3 do -- capitons
		for _, dy in { 2.7, 3.5 } do
			add(0.16, 0.16, 0.12, i * 0.95 + (if dy > 3 then 0.2 else 0), dy, 2.86 + (dy - 2.9) * 0.16, BRASS, M.Metal, { round = true })
		end
	end
	for _, s in { -1, 1 } do
		soft(add, 3.05, 0.85, 2.7, s * 1.55, 1.65, 1.7, worn, M.Leather, 0.32, { rz = s * 1.5 })
		add(0.75, 1.7, 3.1, s * 3.45, 1.5, 1.95, red, M.Leather)
		add(3.3, 1.05, 1.05, s * 3.5, 2.5, 1.95, red, M.Leather, { shape = CYL, ry = 90 }) -- accoudoir roulé
		add(0.08, 0.7, 0.7, s * 3.5, 2.5, 0.27, BRASS, M.Metal, { shape = CYL, ry = 90 })
	end
	legs(add, 6.2, 2.4, 0.62, 2, DARKWOOD, 0.4)
	pillow(add, 1.7, 0.75, 1.5, -2.35, 2.75, 2.15, rgb(136, 108, 70), { rx = 62, rz = 8 })
	pillow(add, 1.6, 0.7, 1.4, 2.2, 2.7, 2.2, rgb(60, 66, 58), { rx = 66, rz = -14 })
	-- Plaid jeté sur l'accoudoir
	add(0.95, 0.1, 1.6, 3.5, 3.05, 1.7, rgb(112, 100, 80), M.Fabric)
	add(0.1, 1.7, 1.6, 4.05, 2.2, 1.7, rgb(112, 100, 80), M.Fabric, { ghost = true })
	-- Table basse
	soft(add, 4.3, 0.24, 2, 0, 1.5, -2, OAK, M.Wood, 0.11)
	add(3.7, 0.3, 1.5, 0, 1.25, -2, DARKWOOD)
	legs(add, 3.6, 1.4, 1.3, -2, DARKWOOD, 0.36)
	candle(add, 1.2, 1.62, -2)
	add(1.1, 0.16, 0.8, -1, 1.7, -2, LEATHER[2], M.Leather, { ry = 18 })
	add(1, 0.14, 0.72, -1.05, 1.85, -2, LEATHER[1], M.Leather, { ry = -12 })
	post(add, 0.36, 0.4, 0.2, 1.8, -2.3, CREAM, M.SmoothPlastic)
end

function Props.fireplace(add)
	local rng = Random.new(9)
	local function stone()
		return rgb(92, 88, 86):Lerp(rgb(62, 60, 62), rng:NextNumber())
	end
	-- Pierres montées une à une
	for _, s in { -1, 1 } do
		add(1.5, 5.9, 2.4, s * 2.7, 2.95, 2.9, rgb(58, 55, 54), M.Slate)
		for row = 0, 6 do
			local cut = rng:NextNumber(0.5, 1.05)
			add(cut, 0.76, 0.5, s * 2.7 - 0.8 + cut / 2, 0.46 + row * 0.84, 1.72, stone(), M.Slate, { rz = rng:NextNumber(-2, 2), ry = rng:NextNumber(-4, 4) })
			add(1.55 - cut, 0.76, 0.46, s * 2.7 + 0.8 - (1.55 - cut) / 2, 0.46 + row * 0.84, 1.74, stone(), M.Slate, { rz = rng:NextNumber(-2, 2), ry = rng:NextNumber(-4, 4) })
		end
	end
	add(6.9, 1.3, 2.4, 0, 6.5, 2.9, rgb(58, 55, 54), M.Slate)
	for i = -3, 3 do -- linteau en voussoirs
		add(0.92, 1.35, 0.5, i * 0.96, 6.45 - math.abs(i) * 0.05, 1.7, stone(), M.Slate, { rz = i * -5 })
	end
	soft(add, 7.8, 0.42, 3.2, 0, 7.4, 2.7, DARKWOOD, M.Wood, 0.16)
	for _, s in { -1, 1 } do
		add(0.5, 0.7, 1, s * 3, 6.9, 1.6, DARKWOOD, M.Wood, { wedge = true, rx = 180 })
	end
	add(4.4, 6, 2, 0, 10.6, 3.1, rgb(70, 66, 65), M.Cobblestone)
	add(3.9, 5.8, 0.3, 0, 3, 3.9, BLACK, M.Slate)
	soft(add, 6.4, 0.36, 2.4, 0, 0.18, 0.7, stone(), M.Slate, 0.14)
	-- Chenets et bûches
	for _, s in { -1, 1 } do
		pipe(add, 0.16, IRON, M.Metal, { v(s, 0.35, 3.3), v(s, 0.65, 3.2), v(s, 0.65, 1.9), v(s, 1.5, 1.8) })
		add(0.28, 0.28, 0.28, s, 1.6, 1.8, BRASS, M.Metal, { shape = BALL })
	end
	for i, l in { { 0, 0.95, 2.4, 6 }, { 0.1, 0.95, 3.1, -8 }, { -0.1, 1.45, 2.75, 14 } } do
		add(2.9, 0.58, 0.58, l[1], l[2], l[3], rgb(44, 32, 27), M.Wood, { shape = CYL, ry = l[4] })
		add(0.05, 0.46, 0.46, l[1] - 1.45, l[2], l[3] + (if i == 3 then 0.36 else 0), OAK, M.Wood, { shape = CYL, ry = l[4] })
	end
	local ember = add(2.2, 0.16, 1.1, 0, 0.72, 2.7, rgb(255, 92, 28), M.Neon, { ghost = true })
	glow(ember, rgb(255, 120, 45), 24, 1.6):AddTag("Flame")
	particles(ember, "fire", rgb(255, 130, 40), 34, 1.7, 3, 0.8)
	-- Des braises qui s'échappent, en zigzag
	local spark = particles(ember, "sparkles", rgb(255, 150, 60), 5, 0.12, 5, 1.6)
	spark.LightEmission, spark.LightInfluence = 1, 0
	spark.SpreadAngle, spark.Drag = Vector2.new(35, 35), 1.5
	for i = 0, 6 do
		add(0.24, 0.16, 0.24, -1 + i * 0.33, 0.45, 2 + (i % 3) * 0.2, rgb(40, 34, 32), M.Slate, { round = true })
	end
	-- Manteau : bougies, horloge, photo
	candle(add, -3.2, 7.6, 2.3)
	candle(add, -2.6, 7.6, 2.6)
	add(1.5, 1, 0.7, 0, 8.1, 2.8, DARKWOOD)
	add(0.72, 1.5, 1.5, 0, 8.6, 2.8, DARKWOOD, M.Wood, { shape = CYL, ry = 90 })
	add(0.74, 0.95, 0.95, 0, 8.6, 2.78, CREAM, M.SmoothPlastic, { shape = CYL, ry = 90 })
	add(0.06, 0.36, 0.04, 0, 8.76, 2.38, BLACK, M.Metal)
	add(0.05, 0.28, 0.04, 0.1, 8.55, 2.38, BLACK, M.Metal, { rz = 70 })
	framed(add, 1, 1.3, 2.5, 8.25, 2.6, BRASS, M.Metal, { ry = -10, rail = 0.14 })
	add(0.66, 0.96, 0.05, 2.49, 8.25, 2.47, rgb(92, 84, 72), M.SmoothPlastic, { ry = -10 })
	-- Tisonniers
	for i = 0, 2 do
		tube(add, v(3.75, 0.1, 0.6 + i * 0.25), v(3.75, 3.1, 1.2 + i * 0.12), 0.09, IRON, M.Metal)
	end
end

function Props.bookshelf(add, seed)
	add(7.4, 10.6, 0.2, 0, 5.4, 3.92, rgb(38, 27, 22), M.Wood)
	for _, x in { -3.65, 0, 3.65 } do
		add(0.32, 10.6, 1.6, x, 5.4, 3.1, DARKWOOD)
		add(0.44, 10.2, 0.12, x, 5.4, 2.26, WOOD) -- montant mouluré
	end
	soft(add, 8, 0.36, 2.1, 0, 10.85, 3, DARKWOOD, M.Wood, 0.16)
	add(7.6, 0.3, 1.8, 0, 10.5, 3.05, WOOD)
	add(7.7, 0.55, 1.85, 0, 0.28, 3.05, DARKWOOD)
	for i = 0, 4 do
		local y = 0.65 + i * 2
		add(7.2, 0.18, 1.6, 0, y, 3.1, WOOD)
		add(7.2, 0.22, 0.08, 0, y, 2.28, DARKWOOD)
		books(add, -3.4, -0.35 - (i % 3) * 0.7, y + 0.1, 3.05, seed + i)
		books(add, 0.22 + (i % 2) * 0.9, 3.4, y + 0.1, 3.05, seed + i + 20)
	end
	-- Ce qui vit entre les livres
	add(0.75, 0.85, 0.8, 0.65, 3.18, 2.9, CREAM, M.SmoothPlastic, { round = true }) -- crâne
	add(0.5, 0.3, 0.5, 0.65, 2.86, 2.75, CREAM, M.SmoothPlastic)
	for _, s in { -1, 1 } do
		add(0.18, 0.2, 0.1, 0.65 + s * 0.16, 3.2, 2.52, BLACK, M.SmoothPlastic, { round = true })
	end
	bottle(add, 1.1, 0.42, 0.7, 6.75, 2.9, rgb(48, 66, 50))
	-- Un livre tombé, ouvert
	add(0.9, 0.12, 1.2, -2.4, 0.16, 0.4, rgb(188, 178, 152), M.SmoothPlastic, { ry = 25, rz = 7 })
	add(0.9, 0.12, 1.2, -1.62, 0.16, 0.76, rgb(188, 178, 152), M.SmoothPlastic, { ry = 25, rz = -7 })
	add(1.8, 0.06, 1.3, -2, 0.05, 0.58, LEATHER[1], M.Leather, { ry = 25 })
end

function Props.dining(add)
	soft(add, 6.6, 0.32, 3.7, 0, 2.95, 0.5, OAK, M.Wood, 0.14)
	add(5.8, 0.45, 2.9, 0, 2.6, 0.5, DARKWOOD)
	legs(add, 5.4, 2.6, 2.5, 0.5, DARKWOOD, 0.58)
	add(1.5, 0.04, 4, 0, 3.13, 0.5, rgb(92, 34, 36), M.Fabric)
	for _, s in { -1, 1 } do
		add(1.5, 0.9, 0.05, 0, 2.72, 0.5 + s * 2, rgb(92, 34, 36), M.Fabric, { ghost = true })
	end
	for _, x in { -1.9, 1.9 } do
		chair(add, x, 3, 0, DARKWOOD)
		for _, z in { 1.45, -0.45 } do
			post(add, 0.05, 1.2, x, 3.14, z, rgb(196, 192, 180), M.Marble)
			post(add, 0.07, 0.8, x, 3.16, z, rgb(176, 170, 156), M.Marble)
			add(0.06, 0.03, 0.9, x + 0.76, 3.13, z, STEEL, M.Metal)
			add(0.1, 0.03, 0.8, x - 0.76, 3.13, z, STEEL, M.Metal)
			post(add, 0.05, 0.3, x + 0.72, 3.14, z + 0.72, rgb(180, 196, 196), M.Glass, { alpha = 0.4 })
			post(add, 0.3, 0.05, x + 0.72, 3.28, z + 0.72, rgb(180, 196, 196), M.Glass, { alpha = 0.4 })
			add(0.3, 0.46, 0.3, x + 0.72, 3.64, z + 0.72, rgb(180, 196, 196), M.Glass, { round = true, alpha = 0.45 })
		end
	end
	chair(add, -1.9, -2, 176, DARKWOOD)
	chair(add, 2.2, -2.9, 40, DARKWOOD, true) -- renversée : quelqu'un est parti en courant
	-- Chandelier à trois branches
	post(add, 0.12, 0.9, 0, 3.2, 0.5, BRASS, M.Metal)
	post(add, 1.1, 0.14, 0, 3.75, 0.5, BRASS, M.Metal)
	for i = -1, 1 do
		pipe(add, 0.09, BRASS, M.Metal, { v(0, 3.75, 0.5), v(i * 0.6, 3.75, 0.5), v(i * 0.6, 4.2, 0.5) })
	end
	candle(add, 0, 4.25, 0.5)
	for _, s in { -1, 1 } do
		post(add, 0.5, 0.2, s * 0.6, 4.45, 0.5, CREAM, M.SmoothPlastic)
	end
end

function Props.kitchen(add)
	local green, dark = rgb(70, 82, 74), rgb(48, 57, 52)
	add(7.7, 2.5, 2.2, 0, 1.6, 2.8, dark, M.Wood)
	add(7.5, 0.35, 2, 0, 0.18, 2.95, BLACK, M.Wood)
	soft(add, 8, 0.28, 2.75, 0, 3.02, 2.62, rgb(150, 146, 138), M.Marble, 0.12)
	for i = -1, 1 do
		framed(add, 2.35, 1.6, i * 2.5, 1.25, 1.62, green, M.Wood)
		framed(add, 2.35, 0.62, i * 2.5, 2.48, 1.62, green, M.Wood, { rail = 0.12 })
		handle(add, 0.7, i * 2.5, 2.48, 1.5, BRASS)
		knob(add, i * 2.5 + 0.9, 1.5, 1.44)
	end
	-- Évier émaillé, robinet en col de cygne
	soft(add, 2.3, 0.3, 1.7, -2.2, 3.1, 2.55, rgb(196, 194, 186), M.Marble, 0.14)
	add(1.9, 0.12, 1.3, -2.2, 3.22, 2.55, rgb(60, 60, 58), M.Marble)
	post(add, 0.05, 0.3, -2.2, 3.29, 2.55, BLACK, M.Metal)
	pipe(add, 0.15, STEEL, M.Metal, { v(-2.2, 3.1, 3.5), v(-2.2, 4.3, 3.5), v(-2.2, 4.55, 3.2), v(-2.2, 4.4, 2.8), v(-2.2, 4.15, 2.75) })
	for _, s in { -1, 1 } do
		post(add, 0.3, 0.14, -2.2 + s * 0.45, 3.35, 3.5, STEEL, M.Metal)
		add(0.4, 0.1, 0.1, -2.2 + s * 0.45, 3.52, 3.5, STEEL, M.Metal, { shape = CYL })
	end
	-- Carrelage
	for row = 0, 2 do
		for col = 0, 8 do
			if (row * 9 + col) % 11 ~= 7 then -- un carreau manque
				add(0.84, 0.84, 0.06, -3.5 + col * 0.87, 3.65 + row * 0.87, 3.94, rgb(150, 150, 140):Lerp(rgb(104, 104, 94), (row * 5 + col * 3) % 7 / 7), M.Marble)
			end
		end
	end
	-- Placards hauts, l'un entrouvert
	add(7.7, 2.3, 1.2, 0, 8, 3.35, dark, M.Wood)
	soft(add, 8, 0.24, 1.5, 0, 9.25, 3.25, green, M.Wood, 0.1)
	for i = -1, 1 do
		framed(add, 2.4, 2.1, i * 2.5 - (if i == 1 then 0.35 else 0), 8, if i == 1 then 2.2 else 2.68, green, M.Wood, { ry = if i == 1 then 32 else 0 })
		knob(add, i * 2.5 + (if i == 1 then 0.55 else 0.9), 7.3, if i == 1 then 1.5 else 2.5)
	end
	-- Ustensiles suspendus
	tube(add, v(-3.4, 6.55, 3), v(3.4, 6.55, 3), 0.09, IRON)
	for i = -2, 2 do
		local x, d = i * 1.25, 0.75 + (i % 2) * 0.3
		tube(add, v(x, 6.55, 3), v(x, 5.7, 3), 0.07, IRON)
		add(0.22, d, d, x, 5.7 - d / 2, 3, rgb(66, 56, 50), M.Metal, { shape = CYL, ry = 90 })
		add(0.24, d * 0.82, d * 0.82, x, 5.7 - d / 2, 2.98, rgb(38, 36, 36), M.Metal, { shape = CYL, ry = 90 })
	end
	-- Marmite et planche à découper
	post(add, 0.85, 1.25, 2.3, 3.6, 2.6, rgb(104, 42, 38), M.Metal)
	post(add, 0.1, 1.35, 2.3, 4.06, 2.6, rgb(84, 34, 32), M.Metal)
	add(0.24, 0.24, 0.24, 2.3, 4.2, 2.6, BLACK, M.Metal, { shape = BALL })
	for _, s in { -1, 1 } do
		add(0.24, 0.14, 0.4, 2.3 + s * 0.72, 3.75, 2.6, rgb(84, 34, 32), M.Metal, { round = true })
	end
	soft(add, 1.4, 0.12, 0.9, 0.35, 3.22, 2.2, OAK, M.Wood, 0.06, { ry = 12 })
	add(0.95, 0.02, 0.24, 0.3, 3.3, 2.2, STEEL, M.Metal, { ry = 24, shine = 0.25 })
	add(0.5, 0.1, 0.13, 0.95, 3.32, 1.9, DARKWOOD, M.Wood, { ry = 24 })
end

function Props.fridge(add)
	local enamel = rgb(176, 172, 154)
	soft(add, 3.6, 7.9, 3, -1.8, 4.1, 2.4, enamel, M.Metal, 0.42)
	soft(add, 3.35, 2.1, 0.4, -1.8, 6.75, 0.85, enamel, M.Metal, 0.19)
	soft(add, 3.35, 5, 0.4, -1.8, 3.1, 0.85, enamel, M.Metal, 0.19)
	handle(add, 0.9, -0.5, 6.4, 0.66, STEEL, true)
	handle(add, 1.5, -0.5, 4.2, 0.66, STEEL, true)
	add(1, 0.2, 0.06, -2.4, 7.3, 0.64, STEEL, M.Metal, { shine = 0.2 })
	add(0.9, 0.02, 0.5, -1.7, 0.03, 0.4, rgb(70, 60, 48), M.Slate) -- flaque sèche
	for i, c in { rgb(178, 164, 96), rgb(150, 158, 160), rgb(180, 170, 150) } do
		add(0.62, 0.7, 0.03, -3 + i * 0.6, 3.6 + (i % 2) * 0.9, 0.63, c, M.SmoothPlastic, { rz = i * 7 - 12 })
		add(0.12, 0.12, 0.06, -3 + i * 0.6, 3.85 + (i % 2) * 0.9, 0.6, rgb(120, 30, 30), M.SmoothPlastic, { round = true })
	end
	for i = 0, 5 do -- rouille au pied
		add(0.5, 0.18 + (i % 3) * 0.14, 0.03, -3.1 + i * 0.52, 0.75, 0.64, RUST, M.CorrodedMetal)
	end
	-- Cuisinière
	soft(add, 3.4, 3.1, 2.8, 2, 1.65, 2.5, rgb(168, 166, 158), M.Metal, 0.16)
	soft(add, 2.9, 1.7, 0.3, 2, 1.35, 1.04, rgb(150, 148, 140), M.Metal, 0.14)
	add(2, 0.95, 0.06, 2, 1.3, 0.87, rgb(22, 18, 16), M.Glass, { shine = 0.15 })
	handle(add, 2.2, 2, 2.35, 0.95, STEEL)
	for i = 0, 3 do
		add(0.14, 0.32, 0.32, 0.95 + i * 0.7, 2.82, 1.02, BLACK, M.SmoothPlastic, { shape = CYL, ry = 90 })
	end
	add(3.4, 1, 0.24, 2, 3.7, 3.75, rgb(150, 148, 140), M.Metal)
	for _, x in { 1.2, 2.8 } do
		for _, z in { 1.8, 3 } do
			post(add, 0.06, 1, x, 3.24, z, rgb(30, 30, 32), M.Metal)
			post(add, 0.1, 0.4, x, 3.27, z, IRON, M.Metal)
			add(1.05, 0.08, 0.08, x, 3.36, z, IRON, M.Metal)
			add(0.08, 0.08, 1.05, x, 3.36, z, IRON, M.Metal)
		end
	end
	-- Bouilloire
	add(1, 0.85, 1, 1.2, 3.8, 1.8, rgb(96, 100, 104), M.Metal, { round = true })
	tube(add, v(0.85, 3.75, 1.6), v(0.45, 4.15, 1.35), 0.14, rgb(96, 100, 104))
	pipe(add, 0.08, BLACK, M.Metal, { v(0.85, 4, 1.8), v(0.95, 4.55, 1.8), v(1.45, 4.55, 1.8), v(1.55, 4, 1.8) })
end

function Props.bed(add)
	local blanket, linen = rgb(62, 66, 78), rgb(176, 168, 150)
	add(5.3, 0.5, 6.8, 0, 1.15, 0.4, DARKWOOD)
	for _, s in { -1, 1 } do
		turned(add, 5.2, 0.5, s * 2.75, 0, 3.75, DARKWOOD)
		add(0.5, 0.5, 0.5, s * 2.75, 5.35, 3.75, DARKWOOD, M.Wood, { shape = BALL })
		turned(add, 2.7, 0.5, s * 2.75, 0, -3.05, DARKWOOD)
		add(0.46, 0.46, 0.46, s * 2.75, 2.85, -3.05, DARKWOOD, M.Wood, { shape = BALL })
		add(0.2, 0.8, 6.6, s * 2.72, 1.3, 0.4, WOOD)
	end
	for i = 0, 1 do
		framed(add, 2.6, 2.7, -1.3 + i * 2.6, 3.3, 3.72, WOOD, M.Wood)
	end
	add(5.4, 0.35, 0.36, 0, 4.85, 3.75, DARKWOOD)
	framed(add, 5.2, 1.3, 0, 1.6, -3.05, WOOD, M.Wood, { rail = 0.24 })
	soft(add, 5.1, 0.95, 6.5, 0, 1.85, 0.4, linen, M.Fabric, 0.35)
	soft(add, 5.45, 0.55, 4.6, 0, 2.28, -0.6, blanket, M.Fabric, 0.26, { ry = 1.5 })
	soft(add, 5.35, 0.4, 0.9, 0, 2.5, 1.55, linen, M.Fabric, 0.19, { ry = -2 }) -- drap rabattu
	add(0.12, 1.5, 3.8, -2.76, 1.7, -0.6, blanket, M.Fabric, { rz = -4, ghost = true })
	for i = 0, 3 do -- plis
		add(3 - i * 0.4, 0.22, 0.34, -0.4 + i * 0.35, 2.56, -2 + i * 0.75, blanket:Lerp(BLACK, 0.12), M.Fabric, { round = true, ry = 14 - i * 9 })
	end
	pillow(add, 2.2, 0.85, 1.5, -1.25, 2.65, 2.75, linen, { rx = 10, ry = -5 })
	pillow(add, 2.2, 0.85, 1.5, 1.25, 2.65, 2.8, linen, { rx = 14, ry = 8 })
	-- Ourson borgne, assis contre l'oreiller
	local bear, light = rgb(104, 76, 52), rgb(140, 112, 82)
	local at = sub(add, 0.15, 2.5, 1.75, -8, 12)
	at(0.95, 1.05, 0.85, 0, 0.55, 0, bear, M.Fabric, { round = true })
	at(0.85, 0.8, 0.78, 0, 1.4, 0, bear, M.Fabric, { round = true })
	at(0.4, 0.32, 0.36, 0, 1.28, -0.34, light, M.Fabric, { round = true })
	at(0.13, 0.1, 0.1, 0, 1.36, -0.52, BLACK, M.SmoothPlastic, { round = true })
	at(0.11, 0.11, 0.08, -0.18, 1.52, -0.34, BLACK, M.SmoothPlastic, { round = true })
	for _, s in { -1, 1 } do
		at(0.34, 0.34, 0.18, s * 0.34, 1.76, 0.02, bear, M.Fabric, { round = true })
		at(0.34, 0.75, 0.36, s * 0.5, 0.7, -0.12, bear, M.Fabric, { round = true, rz = s * 28 })
		at(0.38, 0.38, 0.85, s * 0.32, 0.2, -0.5, bear, M.Fabric, { round = true })
	end
end

function Props.bench(add)
	for i = 0, 3 do -- madriers
		add(7.6, 0.42, 0.66, 0, 3.2, 1.5 + i * 0.69, WOOD:Lerp(DARKWOOD, (i % 3) * 0.2), M.Wood)
	end
	for _, s in { -1, 1 } do
		for _, z in { 1.6, 3.4 } do
			add(0.5, 3, 0.5, s * 3.3, 1.5, z, DARKWOOD)
		end
		add(0.3, 0.4, 1.8, s * 3.3, 2.75, 2.5, DARKWOOD)
	end
	add(7, 0.24, 2.2, 0, 0.9, 2.5, WOOD, M.WoodPlanks)
	add(7.6, 4.4, 0.2, 0, 6.6, 3.92, DARKWOOD, M.WoodPlanks)
	-- Marteaux
	for i = 0, 1 do
		local x = -3.1 + i * 1
		tube(add, v(x, 5.4, 3.7), v(x, 7.1, 3.7), 0.17, OAK, M.Wood)
		add(0.95, 0.32, 0.32, x, 7.2, 3.7, STEEL, M.Metal, { shape = CYL })
		add(0.35, 0.18, 0.26, x + 0.55, 7.2, 3.7, STEEL, M.Metal, { wedge = true, ry = -90 })
	end
	-- Scie
	add(2, 0.62, 0.05, -0.2, 6.9, 3.72, STEEL, M.Metal, { rz = -14, shine = 0.1 })
	for i = 0, 9 do
		add(0.13, 0.13, 0.05, -1.05 + i * 0.19, 6.77 - i * 0.047, 3.72, STEEL, M.Metal, { rz = 31 })
	end
	soft(add, 0.7, 0.85, 0.2, 0.98, 6.6, 3.7, OAK, M.Wood, 0.1, { rz = -14 })
	-- Clés et tournevis
	for i = 0, 2 do
		local x = 1.9 + i * 0.42
		tube(add, v(x, 5.8 + i * 0.12, 3.74), v(x, 7, 3.74), 0.11, STEEL)
		add(0.12, 0.36, 0.36, x, 7.12, 3.74, STEEL, M.Metal, { shape = CYL, ry = 90 })
		add(0.14, 0.16, 0.16, x, 7.2, 3.74, DARKWOOD, M.Metal, { shape = CYL, ry = 90 })
	end
	for i = 0, 1 do
		tube(add, v(3.2 + i * 0.35, 6.3, 3.74), v(3.2 + i * 0.35, 7.1, 3.74), 0.08, STEEL)
		add(0.24, 0.7, 0.24, 3.2 + i * 0.35, 7.3, 3.74, if i == 0 then rgb(130, 40, 34) else rgb(150, 120, 40), M.SmoothPlastic, { round = true })
	end
	-- Étau
	add(1, 0.3, 1.2, -2.5, 3.55, 1.7, IRON, M.Metal)
	soft(add, 1.3, 0.75, 0.4, -2.5, 4.05, 1.95, IRON, M.Metal, 0.12)
	soft(add, 1.3, 0.75, 0.4, -2.5, 4.05, 1.4, IRON, M.Metal, 0.12)
	tube(add, v(-2.5, 3.9, 1.3), v(-2.5, 3.9, 0.7), 0.24, STEEL)
	tube(add, v(-3, 3.9, 0.7), v(-2, 3.9, 0.7), 0.1, STEEL)
	-- Boîte à outils, bidon, copeaux
	soft(add, 1.9, 0.8, 0.95, 2.1, 3.82, 2.5, rgb(112, 36, 32), M.Metal, 0.1, { ry = -8 })
	pipe(add, 0.12, STEEL, M.Metal, { v(1.5, 4.2, 2.45), v(1.5, 4.55, 2.45), v(2.7, 4.55, 2.6), v(2.7, 4.2, 2.6) })
	post(add, 0.7, 0.6, 0.3, 3.76, 2.9, rgb(66, 74, 60), M.CorrodedMetal)
	tube(add, v(0.3, 4.1, 2.9), v(0.75, 4.7, 2.7), 0.09, STEEL)
	for i = 0, 7 do
		add(0.2, 0.08, 0.14, -1.2 + i * 0.27, 3.45, 1.7 + (i * 7 % 5) * 0.16, OAK, M.Wood, { round = true, ry = i * 40 })
	end
end

local function crate(add, s, x, y, z, turn, color)
	local at = sub(add, x, y + s / 2, z, 0, turn)
	at(s * 0.94, s * 0.94, s * 0.94, 0, 0, 0, color:Lerp(BLACK, 0.3), M.WoodPlanks)
	for _, a in { -1, 1 } do
		for _, b in { -1, 1 } do
			at(s, s * 0.11, s * 0.11, 0, a * s * 0.45, b * s * 0.45, color)
			at(s * 0.11, s, s * 0.11, a * s * 0.45, 0, b * s * 0.45, color)
			at(s * 0.11, s * 0.11, s, a * s * 0.45, b * s * 0.45, 0, color)
		end
		at(s * 1.18, s * 0.1, 0.06, 0, 0, a * s * 0.475, color, M.Wood, { rz = 45 })
	end
end

local function barrel(add, h, d, x, y, z, color)
	add(d * 1.04, h * 1.02, d * 1.04, x, y + h / 2, z, color, M.Wood, { round = true, ghost = true })
	post(add, h, d * 0.9, x, y + h / 2, z, color)
	for i = 0, 11 do -- douelles
		local a = math.rad(i * 30)
		add(0.05, h * 0.9, 0.08, x + math.sin(a) * d * 0.5, y + h / 2, z + math.cos(a) * d * 0.5, color:Lerp(BLACK, 0.45), M.Wood, { ry = i * 30 })
	end
	for _, k in { 0.08, 0.3, 0.7, 0.92 } do
		post(add, 0.16, d * (if k > 0.2 and k < 0.8 then 1.05 else 0.95), x, y + h * k, z, RUST, M.CorrodedMetal)
	end
	post(add, 0.06, d * 0.82, x, y + h + 0.01, z, color:Lerp(BLACK, 0.3), M.WoodPlanks)
end

function Props.storage(add, seed)
	local rng = Random.new(seed)
	barrel(add, 3.4, 2.7, -2.1, 0, 2.3, rgb(88, 60, 42))
	barrel(add, 3.4, 2.7, 1.3, 0, 2.4, rgb(78, 54, 40))
	post(add, 0.3, 0.2, 1.3, 1.1, 0.95, BRASS, M.Metal, { ghost = true })
	for i = 0, 2 do
		crate(add, rng:NextNumber(1.7, 2.2), -2.5 + i * 2.45, 0, -1.4, rng:NextNumber(-20, 20), if i == 1 then WOOD else OAK)
	end
	crate(add, 1.5, -1.3, 2.05, -1.4, 28, WOOD)
	-- Lanterne éteinte, corde
	post(add, 0.12, 0.8, 1.3, 3.55, 2.4, IRON, M.Metal)
	post(add, 0.7, 0.6, 1.3, 3.95, 2.4, rgb(150, 160, 150), M.Glass, { alpha = 0.55 })
	add(0.8, 0.4, 0.8, 1.3, 4.4, 2.4, IRON, M.Metal, { round = true })
	for i = 0, 3 do
		post(add, 0.17, 1.5 - i * 0.14, 3.3, 0.1 + i * 0.16, 1.2, rgb(134, 112, 78), M.Fabric)
	end
	tube(add, v(2.7, 0.1, 0.9), v(1.8, 0.08, 0), 0.15, rgb(134, 112, 78), M.Fabric)
end

function Props.bath(add)
	local enamel = rgb(190, 186, 174)
	-- Baignoire sur pieds : une coque ronde, un bord roulé
	soft(add, 6.6, 1.9, 3, 0, 1.55, 2, enamel, M.Marble, 0.85)
	for _, s in { -1, 1 } do
		tube(add, v(-2.6, 2.5, 2 + s * 1.5), v(2.6, 2.5, 2 + s * 1.5), 0.3, enamel, M.Marble)
		tube(add, v(s * 3.35, 2.5, 1.2), v(s * 3.35, 2.5, 2.8), 0.3, enamel, M.Marble)
		for _, b in { -1, 1 } do
			tube(add, v(s * 2.6, 2.5, 2 + b * 1.5), v(s * 3.35, 2.5, 2 + b * 0.8), 0.3, enamel, M.Marble)
			add(0.5, 0.8, 0.5, s * 2.4, 0.4, 2 + b * 1.05, BRASS, M.Metal, { round = true })
			add(0.6, 0.24, 0.6, s * 2.5, 0.12, 2 + b * 1.2, BRASS, M.Metal, { round = true })
		end
	end
	add(5.4, 0.08, 2.5, 0, 2.5, 2, rgb(34, 42, 34), M.Glass, { alpha = 0.1, shine = 0.25 }) -- eau noire
	add(0.9, 0.06, 2.1, 3, 2.5, 2, rgb(34, 42, 34), M.Glass, { alpha = 0.1, shine = 0.25 })
	add(0.9, 0.06, 2.1, -3, 2.5, 2, rgb(34, 42, 34), M.Glass, { alpha = 0.1, shine = 0.25 })
	for i = 0, 3 do -- des doigts sur le rebord
		add(0.11, 0.12, 0.42, 1.2 + i * 0.16, 2.68, 0.52, rgb(150, 146, 134), M.SmoothPlastic, { round = true, rx = 14 })
	end
	pipe(add, 0.17, BRASS, M.Metal, { v(3, 0, 3.8), v(3, 3.5, 3.8), v(3, 3.7, 3.4), v(3, 3.4, 3.1) })
	pipe(add, 0.12, BRASS, M.Metal, { v(3, 3.4, 3.8), v(3, 8, 3.8), v(3, 8.2, 3), v(3, 7.9, 2.8) })
	post(add, 0.12, 1, 3, 7.8, 2.8, BRASS, M.Metal)
	for _, s in { -1, 1 } do
		add(0.4, 0.1, 0.1, 3 + s * 0.35, 3.3, 3.75, BRASS, M.Metal, { shape = CYL })
	end
	tube(add, v(-3.9, 9, 0.3), v(3.9, 9, 0.3), 0.12, BRASS)
	for i = 0, 6 do
		add(0.05, 0.3, 0.3, -3.6 + i * 0.42, 9, 0.3, BRASS, M.Metal, { shape = CYL })
	end
	drape(add, 2.9, 7.6, -2.3, 5, 0.3, rgb(158, 152, 134), 9)
end

function Props.washbasin(add)
	local enamel = rgb(186, 184, 174)
	for _, x in { -2.1, 2.1 } do
		post(add, 2.4, 0.75, x, 1.3, 3, enamel, M.Marble)
		add(1.2, 0.5, 1.2, x, 0.2, 3, enamel, M.Marble, { round = true })
		add(2.5, 1.5, 2, x, 2.75, 2.85, enamel, M.Marble, { round = true })
		soft(add, 2.6, 0.3, 2, x, 3.08, 2.85, enamel, M.Marble, 0.14)
		add(1.9, 0.12, 1.35, x, 3.2, 2.7, rgb(84, 80, 72), M.Marble, { round = true })
		add(0.16, 0.05, 0.9, x + 0.1, 3.25, 2.75, RUST, M.CorrodedMetal, { round = true }) -- traînée de rouille
		pipe(add, 0.15, STEEL, M.Metal, { v(x, 3.2, 3.6), v(x, 3.85, 3.6), v(x, 3.95, 3.3), v(x, 3.8, 3) })
		for _, s in { -1, 1 } do
			post(add, 0.24, 0.13, x + s * 0.55, 3.35, 3.6, STEEL, M.Metal)
			add(0.36, 0.1, 0.1, x + s * 0.55, 3.5, 3.6, STEEL, M.Metal, { shape = CYL, ry = 30 })
			add(0.36, 0.1, 0.1, x + s * 0.55, 3.5, 3.6, STEEL, M.Metal, { shape = CYL, ry = 120 })
		end
		framed(add, 2.7, 3.7, x, 6.4, 3.86, DARKWOOD, M.Wood, { rail = 0.24 })
		add(2.2, 3.2, 0.06, x, 6.4, 3.74, rgb(112, 124, 128), M.Glass, { shine = 0.4 })
		for i = 0, 4 do -- piqûres du tain
			add(0.3 + i % 2 * 0.2, 0.3, 0.02, x - 0.9 + i * 0.45, 4.95 + (i * 3 % 4) * 0.12, 3.7, rgb(56, 50, 44), M.SmoothPlastic, { round = true })
		end
		soft(add, 0.5, 0.18, 0.32, x + 0.95, 3.32, 2.4, rgb(168, 158, 128), M.SmoothPlastic, 0.08)
	end
	-- Miroir fêlé : un impact, et des éclats en étoile
	for i = 0, 6 do
		local a = math.rad(i * 51 + 8)
		local r = 0.7 + (i * 5 % 4) * 0.2
		add(r, 0.035, 0.02, 2.3 + math.cos(a) * r / 2, 6.7 + math.sin(a) * r / 2, 3.7, BLACK, M.SmoothPlastic, { rz = i * 51 + 8 })
	end
end

function Props.trophies(add)
	for _, x in { -2.2, 2.2 } do
		-- Écusson, encolure, tête, museau
		soft(add, 2.3, 2.7, 0.3, x, 7.9, 3.85, DARKWOOD, M.Wood, 0.14)
		add(1.7, 1.3, 0.28, x, 6.6, 3.84, DARKWOOD, M.Wood, { round = true })
		local fur, pale = rgb(86, 64, 46), rgb(120, 98, 74)
		add(1.25, 1.9, 1.5, x, 7.6, 3.2, fur, M.Fabric, { round = true, rx = -24 })
		add(1.05, 1.2, 1.35, x, 8.35, 2.5, fur, M.Fabric, { round = true })
		add(0.72, 0.72, 1.45, x, 8.05, 1.75, fur, M.Fabric, { round = true, rx = -14 })
		add(0.56, 0.5, 0.5, x, 7.85, 1.18, pale, M.Fabric, { round = true })
		add(0.36, 0.24, 0.2, x, 7.98, 0.95, BLACK, M.SmoothPlastic, { round = true })
		for _, s in { -1, 1 } do
			add(0.2, 0.22, 0.2, x + s * 0.42, 8.5, 2.02, BLACK, M.Glass, { round = true, shine = 0.3 })
			add(0.75, 0.36, 0.2, x + s * 0.75, 8.75, 2.8, fur, M.Fabric, { round = true, rz = s * 22 })
			local bone = rgb(158, 144, 116)
			pipe(add, 0.17, bone, M.SmoothPlastic, { v(x + s * 0.28, 8.85, 2.7), v(x + s * 0.65, 9.6, 2.9), v(x + s * 1.35, 10.1, 2.8), v(x + s * 1.5, 11, 2.5) })
			tube(add, v(x + s * 0.65, 9.6, 2.9), v(x + s * 0.5, 10.4, 2.5), 0.13, bone, M.SmoothPlastic)
			tube(add, v(x + s * 1.35, 10.1, 2.8), v(x + s * 0.95, 10.9, 2.7), 0.12, bone, M.SmoothPlastic)
			tube(add, v(x + s * 1.42, 10.5, 2.65), v(x + s * 1.9, 11, 2.7), 0.11, bone, M.SmoothPlastic)
		end
	end
	-- Commode
	add(6.2, 2.7, 1.7, 0, 1.7, 3, WOOD)
	soft(add, 6.7, 0.26, 2.1, 0, 3.2, 2.95, DARKWOOD, M.Wood, 0.11)
	for i = 0, 2 do
		for j = 0, 1 do
			framed(add, 1.95, 1.15, -2.05 + i * 2.05, 1.05 + j * 1.3, 2.1, OAK, M.Wood)
			handle(add, 0.5, -2.05 + i * 2.05, 1.05 + j * 1.3, 1.98, BRASS)
		end
	end
	legs(add, 5.8, 1.3, 0.4, 3, DARKWOOD, 0.36)
	candle(add, -2.6, 3.35, 2.9)
	candle(add, 2.6, 3.35, 2.9)
	-- Fusil au mur, peau d'ours au sol
	tube(add, v(-1.4, 5.2, 3.7), v(1.5, 5.3, 3.7), 0.13, IRON)
	add(1.5, 0.35, 0.2, -1.3, 5.08, 3.72, WOOD, M.Wood, { rz = 6 })
	add(4.2, 0.22, 3.4, 0, 0.14, -1.2, rgb(74, 54, 40), M.Fabric, { round = true, ghost = true })
	for _, s in { -1, 1 } do
		add(1.5, 0.18, 0.9, s * 1.9, 0.12, -2.5, rgb(74, 54, 40), M.Fabric, { round = true, ry = s * 35 })
		add(1.5, 0.18, 0.9, s * 1.9, 0.12, 0.2, rgb(74, 54, 40), M.Fabric, { round = true, ry = s * -35 })
		add(0.35, 0.3, 0.2, s * 0.42, 0.78, -3, rgb(74, 54, 40), M.Fabric, { round = true })
	end
	add(1.25, 0.85, 1.2, 0, 0.4, -3.1, rgb(80, 58, 43), M.Fabric, { round = true })
	add(0.6, 0.45, 0.7, 0, 0.32, -3.7, rgb(104, 82, 62), M.Fabric, { round = true })
end

-- ===== École =====
function Props.piano(add)
	local lacquer = rgb(26, 19, 17)
	soft(add, 6.7, 4.8, 1.8, 0, 2.6, 3.05, lacquer, M.Wood, 0.12)
	soft(add, 6.9, 0.24, 2.1, 0, 5.1, 3, lacquer, M.Wood, 0.1)
	framed(add, 5.9, 1.4, 0, 1.45, 2.1, rgb(38, 27, 23), M.Wood)
	for i = -1, 1 do
		framed(add, 1.85, 1.25, i * 2, 4.25, 2.1, rgb(38, 27, 23), M.Wood)
	end
	soft(add, 6.7, 0.5, 1.7, 0, 2.75, 1.5, lacquer, M.Wood, 0.12)
	for _, s in { -1, 1 } do
		turned(add, 2.5, 0.5, s * 3, 0, 0.95, lacquer)
		soft(add, 0.45, 0.45, 1.5, s * 3.1, 3.15, 1.4, lacquer, M.Wood, 0.15)
		-- Bougeoirs de façade
		pipe(add, 0.08, BRASS, M.Metal, { v(s * 2.95, 4.1, 2), v(s * 2.95, 4, 1.6), v(s * 2.95, 4.3, 1.55) })
	end
	for i = 0, 27 do -- touches, deux enfoncées toutes seules
		add(0.19, 0.13, 1.05, -2.75 + i * 0.204, if i == 11 or i == 13 then 2.98 else 3.06, 1.25, rgb(196, 188, 166), M.SmoothPlastic)
		if i % 7 ~= 2 and i % 7 ~= 6 then
			add(0.11, 0.13, 0.62, -2.65 + i * 0.204, 3.16, 1.48, BLACK, M.SmoothPlastic)
		end
	end
	add(2.6, 0.12, 0.3, 0, 3.75, 1.85, lacquer)
	sheet(sub(add, -0.5, 4.4, 1.86, -78), 1, 1.35, 0, 0, 0, 2)
	sheet(sub(add, 0.52, 4.38, 1.86, -78), 1, 1.35, 0, 0, 0, -4)
	for i = 0, 2 do
		add(0.12, 0.08, 0.5, -0.3 + i * 0.3, 0.3, 1.85, BRASS, M.Metal, { round = true })
	end
	soft(add, 2.9, 0.42, 1.4, 0, 1.75, -1, rgb(82, 32, 34), M.Leather, 0.18)
	add(2.7, 0.24, 1.2, 0, 1.45, -1, lacquer)
	legs(add, 2.4, 0.95, 1.4, -1, lacquer, 0.32)
	candle(add, -2.5, 5.24, 3)
	sheet(add, 0.8, 1.1, 1.9, 0.05, -1.6, 34)
	sheet(add, 0.8, 1.1, 2.4, 0.07, -0.8, -20)
end

function Props.desks(add)
	for _, x in { -2.1, 2.1 } do
		for _, z in { 2.4, -1.8 } do
			local fallen = x > 0 and z < 0
			local at = sub(add, x, 0, z, 0, (x + z) * 1.5)
			soft(at, 2.8, 0.18, 1.7, 0, 2.75, 0, OAK, M.Wood, 0.08)
			add(2.3, 0.5, 1.3, x, 2.4, z, IRON, M.Metal, { ry = (x + z) * 1.5 })
			for _, s in { -1, 1 } do -- piètement en tube
				pipe(at, 0.14, STEEL, M.Metal, { v(s * 1.15, 2.3, -0.55), v(s * 1.2, 0.1, -0.65), v(s * 1.2, 0.1, 0.65), v(s * 1.15, 2.3, 0.55) })
			end
			at(0.9, 0.04, 0.12, 0.3, 2.85, -0.6, rgb(84, 60, 40), M.Wood) -- rainure à crayons
			tube(at, v(-0.1, 2.9, -0.6), v(0.6, 2.9, -0.58), 0.07, rgb(150, 116, 40), M.SmoothPlastic)
			at(0.95, 0.1, 1.15, 0.45, 2.89, 0.12, LEATHER[if fallen then 1 else 3], M.SmoothPlastic, { ry = 14 })
			sheet(at, 0.8, 1.05, -0.65, 2.86, 0.1, -9)
			for i = 0, 2 do -- mots gravés
				at(0.4, 0.015, 0.03, -0.8 + i * 0.1, 2.85, -0.35 + i * 0.09, rgb(64, 44, 30), M.Wood, { ry = i * 16 })
			end
			if fallen then
				chair(add, x + 0.2, z + 2, 60, WOOD, true)
			else
				chair(add, x, z + 1.5, 0, WOOD)
			end
		end
	end
end

function Props.blackboard(add)
	framed(add, 7.8, 4.4, 0, 6.2, 3.88, OAK, M.Wood, { rail = 0.26 })
	add(7.3, 3.9, 0.06, 0, 6.2, 3.74, rgb(34, 46, 40), M.Slate)
	local chalk = rgb(176, 178, 170)
	-- Traces d'éponge, puis cinq barres : « il en reste… »
	for i = 0, 3 do
		add(2.4, 0.7, 0.01, -1.8 + i * 1.3, 5.4 + (i % 2) * 1.5, 3.7, rgb(58, 70, 63), M.SmoothPlastic, { round = true, rz = i * 9 - 12 })
	end
	for i = 0, 3 do
		add(0.07, 1.5, 0.03, -2.8 + i * 0.42, 6.5, 3.69, chalk, M.SmoothPlastic, { rz = (i * 5 % 3) * 3 - 3 })
	end
	add(0.07, 2.2, 0.03, -2.15, 6.5, 3.68, chalk, M.SmoothPlastic, { rz = 58 })
	-- Un bonhomme trop grand, sans visage
	add(0.05, 0.62, 0.62, 1.6, 7.4, 3.69, chalk, M.SmoothPlastic, { shape = CYL, ry = 90 })
	add(0.06, 0.5, 0.5, 1.6, 7.4, 3.68, rgb(34, 46, 40), M.Slate, { shape = CYL, ry = 90 })
	tube(add, v(1.6, 7.1, 3.69), v(1.6, 5.7, 3.69), 0.06, chalk, M.SmoothPlastic)
	for _, s in { -1, 1 } do
		pipe(add, 0.055, chalk, M.SmoothPlastic, { v(1.6, 6.9, 3.69), v(1.6 + s * 0.6, 6.3, 3.69), v(1.6 + s * 0.8, 5, 3.69) })
		tube(add, v(1.6, 5.7, 3.69), v(1.6 + s * 0.35, 4.6, 3.69), 0.055, chalk, M.SmoothPlastic)
	end
	add(7, 0.12, 0.4, 0, 4, 3.6, OAK)
	for i = 0, 2 do
		add(0.35, 0.08, 0.08, -1 + i * 0.5, 4.1, 3.55, WHITE, M.SmoothPlastic, { shape = CYL, ry = i * 25 })
	end
	soft(add, 0.9, 0.24, 0.32, 1.4, 4.18, 3.55, DARKWOOD, M.Fabric, 0.08)
	-- Bureau du maître
	soft(add, 5.6, 0.26, 2.5, 0, 3, 0.4, WOOD, M.Wood, 0.12)
	for _, s in { -1, 1 } do
		add(1.5, 2.75, 2.2, s * 1.9, 1.45, 0.4, DARKWOOD)
		for i = 0, 2 do -- tiroirs, côté maître
			framed(sub(add, s * 1.9, 0.55 + i * 0.9, 1.55, 0, 180), 1.35, 0.8, 0, 0, 0, WOOD, M.Wood)
		end
		framed(add, 1.4, 2.5, s * 1.9, 1.5, -0.75, WOOD, M.Wood)
	end
	framed(add, 2.3, 1.9, 0, 1.9, -0.55, WOOD, M.Wood)
	-- Pomme, sonnette, copies, globe
	add(0.55, 0.5, 0.55, 1.9, 3.38, -0.1, rgb(116, 28, 26), M.SmoothPlastic, { round = true })
	tube(add, v(1.9, 3.6, -0.1), v(1.96, 3.78, -0.1), 0.05, DARKWOOD, M.Wood)
	for i = 0, 3 do
		sheet(add, 1, 1.3, -0.3 + i * 0.04, 3.16 + i * 0.03, 0.2, i * 5)
	end
	post(add, 0.12, 0.8, -1.9, 3.2, 0.5, DARKWOOD)
	post(add, 0.4, 0.12, -1.9, 3.4, 0.5, BRASS, M.Metal)
	add(1, 1, 1, -1.9, 4.05, 0.5, rgb(66, 88, 96), M.SmoothPlastic, { shape = BALL })
	add(0.6, 0.5, 0.4, -1.75, 4.2, 0.15, rgb(104, 100, 66), M.SmoothPlastic, { round = true })
	add(0.4, 0.55, 0.4, -2.2, 3.9, 0.2, rgb(104, 100, 66), M.SmoothPlastic, { round = true })
	chair(add, 0, 2.2, 0, DARKWOOD)
end

function Props.lab(add)
	soft(add, 7.5, 0.3, 3.1, 0, 3.4, 1.6, rgb(30, 31, 34), M.Slate, 0.1)
	add(7, 2.9, 2.5, 0, 1.75, 1.7, rgb(72, 80, 82), M.Metal)
	for i = -1, 1 do
		framed(add, 2.2, 2.4, i * 2.3, 1.75, 0.4, rgb(88, 98, 100), M.Metal)
		handle(add, 0.6, i * 2.3 + 0.75, 2.2, 0.28, STEEL, true)
	end
	-- Verrerie
	for i, c in { rgb(74, 128, 84), rgb(104, 70, 116), rgb(150, 118, 52) } do
		local x = -3.6 + i * 1.3
		local flask = add(0.95, 0.9, 0.95, x, 4, 1.4, c, M.Glass, { round = true, alpha = 0.2 })
		post(add, 0.8, 0.3, x, 4.65, 1.4, rgb(170, 186, 184), M.Glass, { alpha = 0.5 })
		post(add, 0.07, 0.42, x, 5.05, 1.4, rgb(170, 186, 184), M.Glass, { alpha = 0.3 })
		if i == 1 then
			glow(flask, c, 9, 0.9)
		end
	end
	-- Portoir et tubes à essai
	add(1.7, 0.12, 0.5, 0.95, 4, 2.4, OAK)
	add(1.7, 0.12, 0.5, 0.95, 3.62, 2.4, OAK)
	for i = 0, 4 do
		post(add, 0.95, 0.2, 0.3 + i * 0.32, 4.15, 2.4, rgb(168, 184, 182), M.Glass, { alpha = 0.45 })
		post(add, 0.4, 0.17, 0.3 + i * 0.32, 3.88, 2.4, if i % 2 == 0 then rgb(96, 36, 32) else rgb(70, 104, 80), M.SmoothPlastic)
	end
	-- Bec Bunsen
	post(add, 0.12, 0.6, 1, 3.6, 1.1, IRON, M.Metal)
	post(add, 0.8, 0.17, 1, 4, 1.1, BRASS, M.Metal)
	pipe(add, 0.09, rgb(116, 60, 40), M.Rubber, { v(1.2, 3.65, 1.1), v(1.9, 3.6, 0.8), v(2.2, 3.6, 1.6) })
	-- Microscope
	soft(add, 0.9, 0.18, 1.2, 3, 3.65, 1.7, IRON, M.Metal, 0.08)
	pipe(add, 0.24, IRON, M.Metal, { v(3, 3.7, 2.2), v(3, 4.6, 2.35), v(3, 5.2, 2) })
	add(0.7, 0.08, 0.7, 3, 4.15, 1.6, BLACK, M.Metal)
	tube(add, v(3, 4.35, 1.6), v(3, 5.6, 2.15), 0.3, BLACK, M.Metal)
	tube(add, v(3, 5.55, 2.13), v(3, 5.85, 2.26), 0.2, BRASS, M.Metal)
	-- Bocal : quelque chose flotte dedans
	post(add, 1.5, 1.05, -3, 4.3, 2.5, rgb(120, 134, 96), M.Glass, { alpha = 0.4 })
	post(add, 0.16, 1.1, -3, 5.1, 2.5, BLACK, M.Metal)
	add(0.5, 0.75, 0.5, -3, 4.3, 2.5, rgb(168, 146, 122), M.SmoothPlastic, { round = true, rz = 14 })
	add(0.4, 0.4, 0.4, -2.94, 4.72, 2.42, rgb(168, 146, 122), M.SmoothPlastic, { round = true })
	-- Écorché au mur, os par os
	add(2, 5.8, 0.06, -2.3, 7.5, 3.94, rgb(182, 170, 140), M.SmoothPlastic)
	for _, y in { 4.55, 10.45 } do
		tube(add, v(-3.4, y, 3.9), v(-1.2, y, 3.9), 0.16, DARKWOOD, M.Wood)
	end
	local red = rgb(112, 48, 42)
	add(0.55, 0.7, 0.04, -2.3, 9.6, 3.9, red, M.SmoothPlastic, { round = true })
	add(1, 1.5, 0.04, -2.3, 8.35, 3.9, red, M.SmoothPlastic, { round = true })
	add(0.7, 0.7, 0.04, -2.3, 7.3, 3.9, red, M.SmoothPlastic, { round = true })
	for _, s in { -1, 1 } do
		pipe(add, 0.16, red, M.SmoothPlastic, { v(-2.3 + s * 0.42, 8.8, 3.9), v(-2.3 + s * 0.68, 7.9, 3.9), v(-2.3 + s * 0.75, 7, 3.9) })
		pipe(add, 0.22, red, M.SmoothPlastic, { v(-2.3 + s * 0.2, 7.1, 3.9), v(-2.3 + s * 0.28, 6, 3.9), v(-2.3 + s * 0.28, 4.9, 3.9) })
	end
end

function Props.lockers(add, seed)
	local rng = Random.new(seed)
	add(8, 0.35, 1.9, 0, 0.18, 3.05, BLACK, M.Metal)
	for i = 0, 4 do
		local x = -3.2 + i * 1.6
		local color = rgb(56, 78, 86):Lerp(rgb(78, 88, 84), rng:NextNumber())
		local open = i == 1 or rng:NextNumber() < 0.15
		if open then
			add(1.5, 7.6, 0.1, x, 4.2, 3.9, rgb(26, 32, 34), M.Metal)
			for _, s in { -1, 1 } do
				add(0.08, 7.6, 1.7, x + s * 0.75, 4.2, 3.05, color, M.Metal)
			end
			add(1.45, 0.08, 1.6, x, 6.6, 3.05, color, M.Metal)
			tube(add, v(x - 0.7, 6.2, 3.1), v(x + 0.7, 6.2, 3.1), 0.09, STEEL)
			-- Un manteau d'enfant pend encore
			add(1.05, 2.4, 0.5, x, 4.8, 3.1, rgb(96, 46, 38), M.Fabric, { round = true, ghost = true })
			add(1.2, 0.5, 0.45, x, 5.75, 3.1, rgb(96, 46, 38), M.Fabric, { round = true, ghost = true })
			books(add, x - 0.6, x + 0.6, 6.65, 3, seed + i)
			local at = sub(add, x - 0.75, 4.2, 2.15, 0, 62)
			at(1.45, 7.5, 0.09, 0.72, 0, 0, color, M.Metal, { ghost = true })
		else
			add(1.55, 7.7, 1.75, x, 4.2, 3.08, color:Lerp(BLACK, 0.25), M.Metal)
			soft(add, 1.42, 7.45, 0.14, x, 4.2, 2.16, color, M.Metal, 0.07)
			for _, y in { 7, 1.3 } do
				for n = 0, 3 do -- ouïes
					add(0.8, 0.07, 0.05, x, y + n * 0.18, 2.07, BLACK, M.Metal)
				end
			end
			add(0.3, 0.62, 0.05, x + 0.48, 4.2, 2.07, STEEL, M.Metal)
			post(add, 0.34, 0.07, x + 0.48, 4.3, 2, STEEL, M.Metal)
			add(0.13, 0.26, 0.26, x + 0.48, 3.98, 1.98, BRASS, M.Metal, { shape = CYL, ry = 90 })
			add(0.5, 0.24, 0.03, x, 6.4, 2.07, CREAM, M.SmoothPlastic)
			if rng:NextNumber() < 0.6 then -- bosse
				add(0.7, 0.9, 0.05, x - 0.15, rng:NextNumber(2.4, 5.4), 2.085, color:Lerp(BLACK, 0.3), M.Metal, { round = true })
			end
		end
	end
	soft(add, 8.05, 0.22, 2, 0, 8.15, 3.02, rgb(56, 70, 76), M.Metal, 0.09)
	-- Banc : trois lattes sur piètement
	for i = -1, 1 do
		soft(add, 6, 0.2, 0.36, 0, 1.6, -1.2 + i * 0.42, OAK, M.Wood, 0.08)
	end
	for _, s in { -1, 1 } do
		pipe(add, 0.15, IRON, M.Metal, { v(s * 2.4, 0.08, -1.8), v(s * 2.4, 1.45, -1.6), v(s * 2.4, 1.45, -0.8), v(s * 2.4, 0.08, -0.6) })
	end
	soft(add, 1.5, 0.95, 0.7, 1.6, 2.15, -1.2, rgb(58, 62, 48), M.Fabric, 0.28, { ry = 12 }) -- cartable oublié
end

function Props.gym(add, seed)
	local rng = Random.new(seed)
	for _, s in { -1, 1 } do
		for _, z in { 1.7, 3.6 } do
			tube(add, v(s * 3.5, 0, z), v(s * 3.5, 4.9, z), 0.2, IRON)
			add(0.3, 0.3, 0.3, s * 3.5, 4.95, z, IRON, M.Metal, { shape = BALL })
		end
	end
	for shelf = 0, 1 do
		local y = 0.8 + shelf * 2.3
		for _, z in { 1.7, 2.3, 3, 3.6 } do
			tube(add, v(-3.5, y, z), v(3.5, y, z), 0.13, IRON)
		end
		for i = 0, 3 do
			if not (shelf == 1 and i == 2) then
				local x, d = -2.6 + i * 1.72, rng:NextNumber(1.35, 1.6)
				local basket = rng:NextNumber() < 0.6
				local c = if basket then rgb(138, 78, 42) else rgb(150, 146, 132)
				add(d, d, d, x, y + d * 0.48, 2.65, c, M.Leather, { shape = BALL })
				if basket then -- coutures
					local seam = rgb(34, 26, 22)
					add(0.05, d * 1.012, d * 1.012, x, y + d * 0.48, 2.65, seam, M.SmoothPlastic, { shape = CYL, ry = 90 + i * 20 })
					add(0.05, d * 1.012, d * 1.012, x, y + d * 0.48, 2.65, seam, M.SmoothPlastic, { shape = CYL, ry = i * 20 })
					add(0.05, d * 1.012, d * 1.012, x, y + d * 0.48, 2.65, seam, M.SmoothPlastic, { shape = CYL, rz = 80 })
				end
			end
		end
	end
	-- Tapis empilés, coutures et poignées
	for i, m in { { rgb(44, 58, 86), 0 }, { rgb(98, 40, 38), 7 }, { rgb(58, 70, 62), -4 } } do
		soft(add, 5.6, 0.62, 3, -0.5, 0.33 + (i - 1) * 0.63, -1.8, m[1], M.Leather, 0.24, { ry = m[2] })
		for _, x in { -1.6, 1.2 } do
			add(0.7, 0.16, 0.12, x, 0.33 + (i - 1) * 0.63, -3.36, CREAM, M.Fabric, { ry = m[2] })
		end
	end
	-- Un ballon a roulé là tout seul
	add(1.5, 1.5, 1.5, 3, 0.75, -2.4, rgb(138, 78, 42), M.Leather, { shape = BALL })
	-- Sifflet et corde au crochet
	pipe(add, 0.12, rgb(140, 122, 90), M.Fabric, { v(-3.6, 4.4, 1.5), v(-3.4, 2.4, 1.4), v(-3.9, 2.4, 1.4), v(-3.7, 4.4, 1.5) })
end

-- ===== Hôpital =====
function Props.ward(add)
	local linen, sheetColor = rgb(172, 170, 158), rgb(104, 124, 122)
	for i, x in { -2.2, 2.2 } do
		-- Lit d'hôpital en tube, roulettes
		for _, s in { -1, 1 } do
			tube(add, v(x + s * 1.35, 1.9, -2.7), v(x + s * 1.35, 1.9, 3.8), 0.18, STEEL)
			for _, z in { -2.5, 3.6 } do
				tube(add, v(x + s * 1.35, 0.4, z), v(x + s * 1.35, 1.9, z), 0.16, STEEL)
				add(0.16, 0.5, 0.5, x + s * 1.35, 0.26, z, BLACK, M.Rubber, { shape = CYL })
				add(0.2, 0.2, 0.2, x + s * 1.35, 0.26, z, STEEL, M.Metal, { shape = CYL })
			end
		end
		for _, e in { { 3.8, 4.4 }, { -2.7, 3.1 } } do -- tête et pied
			pipe(add, 0.17, STEEL, M.Metal, { v(x - 1.35, 1.9, e[1]), v(x - 1.35, e[2] - 0.3, e[1]), v(x - 1.05, e[2], e[1]), v(x + 1.05, e[2], e[1]), v(x + 1.35, e[2] - 0.3, e[1]), v(x + 1.35, 1.9, e[1]) })
			for n = -1, 1 do
				tube(add, v(x + n * 0.6, 1.9, e[1]), v(x + n * 0.6, e[2], e[1]), 0.1, STEEL)
			end
		end
		soft(add, 2.65, 0.65, 6.2, x, 2.35, 0.55, linen, M.Fabric, 0.26)
		soft(add, 2.85, 0.36, 3.9, x, 2.66, -0.55, sheetColor, M.Fabric, 0.17, { ry = 1 })
		pillow(add, 2, 0.7, 1.2, x, 2.95, 2.95, linen, { rx = 12 })
		if i == 2 then -- quelqu'un sous le drap ?
			add(1.6, 1.1, 3.6, x, 2.85, -0.5, sheetColor, M.Fabric, { round = true })
			add(1, 0.9, 1, x, 3, 1.6, sheetColor, M.Fabric, { round = true })
			add(0.9, 0.8, 0.6, x, 3, -2, sheetColor, M.Fabric, { round = true })
		else
			for n = 0, 1 do -- sangles défaites
				add(0.1, 0.9, 0.35, x - 1.45, 2.1, -1 + n * 2, rgb(82, 58, 40), M.Leather, { rz = 6 })
				add(0.14, 0.3, 0.4, x - 1.5, 1.65, -1 + n * 2, STEEL, M.Metal)
			end
		end
		-- Fiche au pied du lit
		add(0.9, 1.2, 0.06, x, 2.4, -2.84, rgb(110, 84, 56), M.Wood)
		add(0.76, 0.98, 0.03, x, 2.36, -2.89, rgb(190, 184, 162), M.SmoothPlastic)
		add(0.36, 0.14, 0.06, x, 2.95, -2.89, STEEL, M.Metal)
	end
	-- Perfusion
	for i = 0, 3 do
		local a = math.rad(i * 90 + 45)
		tube(add, v(0, 0.3, 2.9), v(math.cos(a) * 0.65, 0.1, 2.9 + math.sin(a) * 0.65), 0.08, STEEL)
	end
	tube(add, v(0, 0.2, 2.9), v(0, 6, 2.9), 0.1, STEEL)
	pipe(add, 0.07, STEEL, M.Metal, { v(-0.5, 5.8, 2.9), v(-0.45, 6.05, 2.9), v(0.45, 6.05, 2.9), v(0.5, 5.8, 2.9) })
	soft(add, 0.62, 1, 0.24, 0.5, 5.25, 2.9, rgb(176, 188, 180), M.Glass, 0.11)
	pipe(add, 0.05, rgb(130, 60, 54), M.SmoothPlastic, { v(0.5, 4.75, 2.9), v(0.4, 3.6, 2.7), v(0.75, 2.9, 2), v(1.2, 2.9, 1) })
end

function Props.surgery(add)
	local pad = rgb(58, 82, 78)
	soft(add, 2.5, 0.45, 3.3, 0, 3, 0.2, pad, M.Leather, 0.2)
	soft(add, 2.5, 0.45, 1.9, 0, 3.22, 2.75, pad, M.Leather, 0.2, { rx = -16 })
	soft(add, 1.2, 0.42, 1, 0, 3.6, 4, pad, M.Leather, 0.2, { rx = -10 })
	for _, s in { -1, 1 } do
		soft(add, 1.1, 0.4, 2.3, s * 0.66, 2.95, -2.6, pad, M.Leather, 0.18)
		soft(add, 0.6, 0.24, 2, s * 1.85, 3, 1.4, pad, M.Leather, 0.11, { ry = s * 24 }) -- appuie-bras
	end
	add(2.3, 0.2, 4.6, 0, 2.7, 0.6, STEEL, M.Metal)
	post(add, 1.9, 0.9, 0, 1.6, 0.4, STEEL, M.Metal)
	post(add, 0.5, 1.2, 0, 0.6, 0.4, IRON, M.Metal)
	soft(add, 2.6, 0.32, 3.2, 0, 0.18, 0.4, IRON, M.Metal, 0.14)
	for _, z in { -0.9, 1.1 } do -- sangles à boucle
		add(2.65, 0.08, 0.42, 0, 3.26, z, rgb(70, 48, 34), M.Leather)
		add(0.5, 0.12, 0.5, 0.3, 3.3, z, STEEL, M.Metal)
	end
	-- Scialytique
	pipe(add, 0.22, STEEL, M.Metal, { v(2.8, 12, 2.8), v(2.8, 10.2, 2.8), v(1.4, 9.7, 1.6), v(0, 9.4, 0.4) })
	local lamp = add(3.4, 1.3, 3.4, 0, 8.85, 0.4, rgb(150, 154, 152), M.Metal, { round = true })
	post(add, 0.35, 3.3, 0, 8.6, 0.4, rgb(150, 154, 152), M.Metal)
	for i = 0, 5 do
		local a = math.rad(i * 60)
		post(add, 0.1, 0.75, math.cos(a) * 1.05, 8.4, 0.4 + math.sin(a) * 1.05, rgb(206, 224, 232), M.Neon)
	end
	local bulb = post(add, 0.12, 0.9, 0, 8.4, 0.4, rgb(214, 230, 238), M.Neon)
	bulb.CastShadow, lamp.CastShadow = false, false
	tube(add, v(0, 8.4, 0.4), v(0, 7.8, 0.4), 0.18, STEEL)
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Left
	spot.Angle = 70
	spot.Range = 18
	spot.Brightness = 3
	spot.Color = rgb(215, 235, 255)
	spot.Parent = bulb
	-- Plateau d'instruments
	soft(add, 2, 0.12, 1.4, -3, 3.1, 0.4, STEEL, M.Metal, 0.05)
	for _, s in { -1, 1 } do
		add(2, 0.16, 0.06, -3, 3.22, 0.4 + s * 0.68, STEEL, M.Metal)
	end
	pipe(add, 0.13, STEEL, M.Metal, { v(-3, 3, 0.4), v(-3, 0.25, 0.4) })
	for i = 0, 3 do
		local a = math.rad(i * 90 + 45)
		tube(add, v(-3, 0.3, 0.4), v(-3 + math.cos(a) * 0.7, 0.1, 0.4 + math.sin(a) * 0.7), 0.09, STEEL)
	end
	for i = 0, 2 do -- scalpels
		tube(add, v(-3.7 + i * 0.3, 3.2, 0), v(-3.7 + i * 0.3, 3.2, 0.6), 0.06, STEEL)
		add(0.05, 0.02, 0.26, -3.7 + i * 0.3, 3.2, -0.13, WHITE, M.Metal, { shine = 0.4 })
	end
	add(1, 0.02, 0.4, -2.6, 3.19, 0.75, STEEL, M.Metal, { shine = 0.3 }) -- scie à os
	add(0.4, 0.16, 0.3, -2, 3.24, 0.75, IRON, M.Metal, { round = true })
	add(0.7, 0.4, 0.4, -2.5, 3.34, 0.05, rgb(168, 176, 172), M.Metal, { round = true })
end

function Props.morgue(add)
	local steel = rgb(126, 132, 134)
	add(7.8, 8.3, 2.3, 0, 4.25, 2.85, rgb(92, 97, 100), M.Metal)
	soft(add, 8, 0.3, 2.6, 0, 8.5, 2.75, steel, M.Metal, 0.12)
	add(7.8, 0.4, 2.4, 0, 0.2, 2.8, BLACK, M.Metal)
	for row = 0, 2 do
		for col = 0, 2 do
			local x, y = -2.5 + col * 2.5, 1.65 + row * 2.6
			local open = row == 1 and col == 1
			local z = if open then -2.3 else 1.55
			if open then -- un tiroir entrouvert, et ce qu'il contient
				add(2.1, 2.1, 0.1, x, y, 1.66, BLACK, M.SmoothPlastic)
				add(1.9, 0.12, 3.9, x, y - 0.7, -0.3, steel, M.Metal)
				for _, s in { -1, 1 } do
					add(0.1, 0.36, 3.9, x + s * 0.95, y - 0.55, -0.3, STEEL, M.Metal)
				end
				local shroud = rgb(168, 164, 150)
				add(1.5, 0.85, 2.7, x, y - 0.32, 0, shroud, M.Fabric, { round = true })
				add(0.85, 0.75, 0.9, x, y - 0.25, 1.25, shroud, M.Fabric, { round = true })
				for _, s in { -1, 1 } do -- pieds, étiquette à l'orteil
					add(0.32, 0.62, 0.36, x + s * 0.24, y - 0.3, -1.7, rgb(150, 142, 126), M.SmoothPlastic, { round = true, rx = -12 })
				end
				add(0.3, 0.42, 0.03, x + 0.3, y - 0.2, -1.95, CREAM, M.SmoothPlastic, { rz = 9 })
			end
			soft(add, 2.25, 2.3, 0.26, x, y, z, steel, M.Metal, 0.13)
			add(1.8, 1.85, 0.05, x, y, z - 0.14, steel:Lerp(BLACK, 0.12), M.Metal)
			-- Fermeture à levier et gonds
			add(0.5, 0.36, 0.2, x + 0.72, y, z - 0.2, IRON, M.Metal)
			tube(add, v(x + 0.75, y, z - 0.32), v(x + 0.05, y - 0.1, z - 0.36), 0.13, STEEL)
			for _, s in { -1, 1 } do
				post(add, 0.4, 0.16, x - 1.08, y + s * 0.75, z - 0.12, IRON, M.Metal)
			end
			add(0.7, 0.36, 0.04, x, y + 0.72, z - 0.18, CREAM, M.SmoothPlastic, { rz = (row + col) % 3 - 1 })
		end
	end
	for i = 0, 2 do -- coulures
		add(0.1, 0.7 + i * 0.3, 0.02, -2.9 + i * 2.7, 2.6 - i * 0.2, 1.38, RUST, M.CorrodedMetal)
	end
	post(add, 0.03, 0.7, 0.4, 0.03, -1.6, IRON, M.Metal) -- bonde
end

function Props.pharmacy(add, seed)
	local rng = Random.new(seed)
	local paint = rgb(150, 156, 148)
	add(7.6, 9, 0.14, 0, 4.6, 3.94, paint:Lerp(BLACK, 0.3), M.Metal)
	for _, x in { -3.8, 0, 3.8 } do
		add(0.18, 9, 1.6, x, 4.6, 3.1, paint, M.Metal)
	end
	soft(add, 7.9, 0.3, 1.9, 0, 9.2, 3.05, paint, M.Metal, 0.12)
	add(7.7, 0.4, 1.7, 0, 0.2, 3.1, paint:Lerp(BLACK, 0.4), M.Metal)
	local tones = { rgb(96, 60, 30), rgb(96, 60, 30), rgb(62, 84, 66), rgb(150, 156, 150), rgb(52, 66, 84) }
	for i = 0, 3 do
		local y = 0.45 + i * 2.15
		add(7.5, 0.1, 1.55, 0, y, 3.1, paint, M.Metal)
		add(7.5, 0.2, 0.05, 0, y + 0.1, 2.32, STEEL, M.Metal)
		for n = 0, 8 do
			local x, pick = -3.4 + n * 0.85, rng:NextNumber()
			if pick < 0.5 then
				bottle(add, rng:NextNumber(0.85, 1.45), rng:NextNumber(0.42, 0.6), x, y + 0.05, 2.9, tones[rng:NextInteger(1, #tones)], true)
			elseif pick < 0.72 then -- boîtes empilées
				for k = 0, rng:NextInteger(0, 2) do
					add(0.68, 0.32, 0.8, x, y + 0.22 + k * 0.33, 2.95, rgb(176, 172, 158):Lerp(tones[rng:NextInteger(1, #tones)], 0.25), M.SmoothPlastic, { ry = rng:NextNumber(-9, 9) })
				end
			elseif pick < 0.86 then -- bocal de compresses
				post(add, 0.85, 0.7, x, y + 0.48, 2.95, rgb(176, 186, 182), M.Glass, { alpha = 0.55 })
				post(add, 0.5, 0.6, x, y + 0.32, 2.95, rgb(196, 190, 176), M.Fabric)
				add(0.76, 0.26, 0.76, x, y + 0.95, 2.95, STEEL, M.Metal, { round = true })
			end
		end
	end
	-- Porte vitrée brisée, flacon au sol et ses pilules
	local at = sub(add, 3.85, 4.8, 2.3, 0, 68)
	for _, s in { -1, 1 } do
		at(0.2, 8.3, 0.1, -1.8 + s * 1.7, 0, 0, paint, M.Metal, { ghost = true })
		at(3.6, 0.2, 0.1, -1.8, s * 4.05, 0, paint, M.Metal, { ghost = true })
	end
	at(3.3, 3.5, 0.04, -1.8, 2.2, 0, rgb(170, 186, 186), M.Glass, { alpha = 0.7, ghost = true })
	add(1, 0.48, 0.48, -1.2, 0.26, 0.6, rgb(120, 72, 32), M.Glass, { shape = CYL, ry = 30, alpha = 0.15 })
	add(0.2, 0.52, 0.52, -1.75, 0.26, 0.92, WHITE, M.SmoothPlastic, { shape = CYL, ry = 30 })
	for i = 0, 8 do
		add(0.18, 0.1, 0.12, -2.3 + (i * 7 % 9) * 0.14, 0.07, 0.8 - (i * 5 % 7) * 0.22, if i % 3 == 0 then rgb(130, 48, 42) else WHITE, M.SmoothPlastic, { round = true, ry = i * 40 })
	end
end

function Props.xray(add)
	soft(add, 7.4, 4, 0.36, 0, 6.6, 3.8, IRON, M.Metal, 0.14)
	local film = rgb(22, 32, 42)
	local bone = rgb(150, 190, 208)
	for i = -1, 1 do
		local x = i * 2.35
		local screen = add(2.15, 3.5, 0.06, x, 6.6, 3.6, if i == 1 then rgb(70, 92, 104) else rgb(120, 164, 190), M.Neon)
		if i == 0 then
			glow(screen, rgb(120, 175, 225), 16, 1)
		end
		add(1.95, 3.2, 0.04, x, 6.55, 3.55, film, M.SmoothPlastic, { rz = i * 2 })
		add(0.5, 0.12, 0.08, x, 8.2, 3.52, STEEL, M.Metal)
		if i ~= 0 then -- thorax : colonne, côtes courbes, clavicules
			for n = 0, 6 do
				add(0.2, 0.22, 0.03, x, 5.3 + n * 0.34, 3.52, bone, M.Neon, { round = true })
			end
			for r = 0, 4 do
				for _, s in { -1, 1 } do
					pipe(add, 0.06, bone, M.Neon, { v(x, 7.3 - r * 0.36, 3.52), v(x + s * 0.5, 7.36 - r * 0.36, 3.52), v(x + s * (0.76 - r * 0.02), 7.05 - r * 0.36, 3.52), v(x + s * 0.55, 6.75 - r * 0.36, 3.52) })
				end
			end
			for _, s in { -1, 1 } do
				tube(add, v(x, 7.55, 3.52), v(x + s * 0.8, 7.75, 3.52), 0.08, bone, M.Neon)
			end
		else -- crâne, avec beaucoup trop de dents
			add(1.35, 1.6, 0.03, 0, 7, 3.52, bone, M.Neon, { round = true })
			add(0.85, 0.95, 0.03, 0, 6.1, 3.51, bone, M.Neon, { round = true })
			for _, s in { -1, 1 } do
				add(0.42, 0.46, 0.04, s * 0.3, 6.95, 3.49, film, M.SmoothPlastic, { round = true })
			end
			add(0.18, 0.32, 0.04, 0, 6.55, 3.49, film, M.SmoothPlastic, { round = true })
			for t = -5, 5 do
				add(0.03, 0.62, 0.04, t * 0.07, 6, 3.48, film, M.SmoothPlastic)
			end
			add(0.8, 0.03, 0.04, 0, 6, 3.48, film, M.SmoothPlastic)
		end
	end
	soft(add, 6, 0.22, 2.4, 0, 2.8, 1.4, STEEL, M.Metal, 0.1)
	for _, s in { -1, 1 } do
		pipe(add, 0.17, IRON, M.Metal, { v(s * 2.7, 0.1, 0.5), v(s * 2.7, 2.65, 0.5), v(s * 2.7, 2.65, 2.3), v(s * 2.7, 0.1, 2.3) })
		tube(add, v(s * 2.7, 0.8, 0.5), v(s * 2.7, 0.8, 2.3), 0.12, IRON)
	end
	tube(add, v(-2.7, 0.8, 1.4), v(2.7, 0.8, 1.4), 0.12, IRON)
	-- Vieux moniteur, dossiers, tasse
	soft(add, 1.7, 1.35, 1.3, -1.5, 3.7, 1.7, rgb(142, 138, 122), M.SmoothPlastic, 0.18, { ry = 12 })
	soft(add, 1.25, 0.95, 0.1, -1.63, 3.75, 1.04, rgb(18, 26, 24), M.Glass, 0.05, { ry = 12 })
	for i = 0, 3 do
		add(1.4, 0.09, 1, 1.4, 2.97 + i * 0.1, 1.4, rgb(134, 114, 78):Lerp(CREAM, i % 2 * 0.3), M.SmoothPlastic, { ry = i * 8 - 12 })
	end
	post(add, 0.42, 0.4, 0.2, 3.12, 0.9, rgb(168, 160, 142), M.Marble)
end

function Props.nursery(add)
	local paint = rgb(170, 162, 142)
	for i, x in { -2.2, 2.2 } do
		add(2.9, 0.2, 4.5, x, 1.55, 1.4, paint)
		soft(add, 2.7, 0.45, 4.3, x, 1.85, 1.4, rgb(176, 170, 156), M.Fabric, 0.2)
		for _, s in { -1, 1 } do
			tube(add, v(x + s * 1.45, 4, -0.85), v(x + s * 1.45, 4, 3.65), 0.2, paint, M.Wood)
			add(0.18, 0.2, 4.5, x + s * 1.45, 1.5, 1.4, paint)
			for n = 0, 7 do
				if not (i == 1 and s == -1 and (n == 3 or n == 4)) then -- deux barreaux arrachés
					tube(add, v(x + s * 1.45, 1.5, -0.55 + n * 0.56), v(x + s * 1.45, 4, -0.55 + n * 0.56), 0.12, paint, M.Wood)
				end
			end
			for _, b in { -1, 1 } do
				turned(add, 4.2, 0.28, x + b * 1.45, 0, 1.4 + s * 2.3, paint)
				add(0.3, 0.3, 0.3, x + b * 1.45, 4.3, 1.4 + s * 2.3, paint, M.Wood, { shape = BALL })
			end
			framed(add, 2.6, 2, x, 2.7, 1.4 + s * 2.3, paint, M.Wood)
		end
		soft(add, 2.5, 0.24, 1.9, x, 2.12, 0.5, if i == 1 then rgb(96, 108, 116) else rgb(126, 92, 92), M.Fabric, 0.11, { ry = i * 5 })
		-- Mobile
		tube(add, v(x, 12, 1.4), v(x, 8.2, 1.4), 0.04, IRON)
		for n = 0, 3 do
			local a = math.rad(n * 90 + i * 20)
			local px, pz = x + math.cos(a) * 1.1, 1.4 + math.sin(a) * 1.1
			tube(add, v(x, 8.2, 1.4), v(px, 8.1, pz), 0.05, OAK, M.Wood)
			tube(add, v(px, 8.1, pz), v(px, 7.2 - n % 2 * 0.3, pz), 0.02, CREAM, M.Fabric)
			add(0.5, 0.42, 0.24, px, 7 - n % 2 * 0.3, pz, ({ rgb(132, 104, 84), rgb(96, 110, 118), rgb(140, 128, 96), rgb(110, 84, 92) })[n + 1], M.Fabric, { round = true, ry = n * 60 })
		end
	end
	-- Poupée assise, tête penchée, yeux noirs
	local skin, dress = rgb(196, 178, 160), rgb(112, 98, 104)
	local at = sub(add, 2.2, 2.05, 2.5, 0, -14)
	at(0.95, 1.15, 0.8, 0, 0.55, 0, dress, M.Fabric, { round = true })
	at(1.35, 0.5, 1.2, 0, 0.22, -0.1, dress, M.Fabric, { round = true })
	for _, s in { -1, 1 } do
		at(0.24, 0.24, 0.85, s * 0.26, 0.2, -0.75, skin, M.SmoothPlastic, { round = true })
		at(0.26, 0.24, 0.34, s * 0.26, 0.24, -1.2, BLACK, M.SmoothPlastic, { round = true })
		at(0.2, 0.8, 0.22, s * 0.5, 0.6, -0.12, skin, M.SmoothPlastic, { round = true, rz = s * 24 })
	end
	local head = sub(at, 0.06, 1.42, -0.04, 6, 0, -19)
	head(0.86, 0.9, 0.82, 0, 0, 0, skin, M.SmoothPlastic, { round = true })
	head(0.98, 0.84, 0.86, 0, 0.16, 0.12, rgb(66, 46, 34), M.Fabric, { round = true })
	for _, s in { -1, 1 } do
		head(0.17, 0.2, 0.1, s * 0.18, -0.02, -0.38, BLACK, M.Glass, { round = true, shine = 0.35 })
		head(0.3, 0.7, 0.3, s * 0.44, -0.14, 0.05, rgb(66, 46, 34), M.Fabric, { round = true })
	end
	head(0.02, 0.4, 0.02, 0.22, 0.1, -0.41, BLACK, M.SmoothPlastic, { rz = 18 }) -- fêlure
	head(0.16, 0.05, 0.05, 0, -0.26, -0.39, rgb(120, 50, 48), M.SmoothPlastic, { round = true })
	-- Cubes au sol
	for i, c in { rgb(118, 62, 52), rgb(74, 92, 98), rgb(138, 118, 70) } do
		soft(add, 0.6, 0.6, 0.6, -0.5 + i * 0.55 - (if i == 3 then 0.85 else 0), if i == 3 then 0.92 else 0.31, -2.6, c, M.Wood, 0.08, { ry = i * 24 })
	end
end

function Props.reception(add)
	local teal = rgb(74, 88, 88)
	add(7.4, 3.2, 0.5, 0, 1.75, -0.7, teal:Lerp(BLACK, 0.2), M.Wood)
	for i = 0, 3 do
		framed(add, 1.8, 2.7, -2.8 + i * 1.87, 1.75, -1, teal, M.Wood)
	end
	add(7.5, 0.3, 0.7, 0, 0.16, -0.75, BLACK, M.Wood)
	soft(add, 8, 0.26, 1.5, 0, 3.48, -0.8, rgb(156, 152, 142), M.Marble, 0.12)
	for _, s in { -1, 1 } do
		add(0.5, 3.2, 3.2, s * 3.6, 1.75, 1, teal, M.Wood)
		soft(add, 0.7, 0.2, 3.4, s * 3.6, 3.42, 1.1, rgb(156, 152, 142), M.Marble, 0.09)
	end
	-- Écran cathodique, tourné vers le poste
	local screen = add(1.4, 1, 0.1, -1.4, 4.5, 0.42, rgb(84, 128, 108), M.Neon)
	glow(screen, rgb(110, 190, 160), 9, 0.7)
	soft(add, 1.9, 1.5, 1.2, -1.4, 4.5, -0.25, rgb(152, 146, 126), M.SmoothPlastic, 0.2)
	soft(add, 1.2, 0.9, 0.5, -1.4, 4.5, -0.95, rgb(134, 128, 110), M.SmoothPlastic, 0.18)
	soft(add, 1.3, 0.2, 0.9, -1.4, 3.7, -0.3, rgb(134, 128, 110), M.SmoothPlastic, 0.09)
	-- Téléphone décroché, cordon en spirale
	soft(add, 0.95, 0.34, 0.85, 1.7, 3.78, -0.7, rgb(92, 26, 26), M.SmoothPlastic, 0.14, { ry = -10 })
	add(0.14, 0.55, 0.55, 1.7, 3.98, -0.75, CREAM, M.SmoothPlastic, { shape = CYL, rz = 90 })
	for i = 0, 8 do
		add(0.12, 0.12, 0.12, 2.2 + i * 0.05, 3.72 - i * i * 0.028, -1.1 - i * 0.07, BLACK, M.Rubber, { shape = BALL })
	end
	tube(add, v(2.6, 1.95, -1.75), v(2.75, 1.15, -1.72), 0.18, rgb(92, 26, 26), M.SmoothPlastic)
	add(0.36, 0.3, 0.3, 2.58, 2, -1.72, rgb(92, 26, 26), M.SmoothPlastic, { round = true })
	add(0.36, 0.3, 0.3, 2.76, 1.1, -1.72, rgb(92, 26, 26), M.SmoothPlastic, { round = true })
	-- Sonnette, registre, stylo
	add(0.55, 0.36, 0.55, 0.65, 3.68, -1.1, BRASS, M.Metal, { round = true })
	add(0.1, 0.1, 0.1, 0.65, 3.88, -1.1, BRASS, M.Metal, { shape = BALL })
	sheet(add, 0.8, 1.05, -0.05, 3.65, -0.7, 8)
	sheet(add, 0.8, 1.05, 0.75 - 0.05, 3.65, -0.55, 8)
	tube(add, v(0.4, 3.69, -0.9), v(0.75, 3.69, -0.35), 0.05, BLACK, M.SmoothPlastic)
	chair(add, 0, 2.4, 12, IRON)
	-- Enseigne
	soft(add, 6, 2.3, 0.24, 0, 8, 3.86, rgb(176, 170, 152), M.SmoothPlastic, 0.11)
	for _, s in { -1, 1 } do
		tube(add, v(s * 2.6, 9.1, 3.8), v(s * 2.6, 12, 3.8), 0.06, IRON)
	end
	add(0.5, 1.7, 0.08, 0, 8, 3.71, rgb(124, 34, 32), M.SmoothPlastic)
	add(1.7, 0.5, 0.08, 0, 8, 3.7, rgb(124, 34, 32), M.SmoothPlastic)
	for i = 0, 2 do
		add(0.12, 0.6 + i * 0.25, 0.03, -0.18 + i * 0.2, 6.95 - i * 0.1, 3.7, rgb(110, 30, 28), M.SmoothPlastic, { round = true }) -- la peinture coule
	end
end

function Props.wheelchair(add)
	local seat = rgb(44, 52, 62)
	for _, s in { -1, 1 } do
		wheel(add, 2.7, s * 1.2, 1.42, 0.2, 10, BLACK, STEEL)
		add(0.12, 0.7, 0.7, s * 0.95, 0.38, -1.5, BLACK, M.Rubber, { shape = CYL })
		add(0.16, 0.4, 0.4, s * 0.95, 0.38, -1.5, STEEL, M.Metal, { shape = CYL })
		-- Châssis en tube, accoudoir, poignée
		pipe(add, 0.13, STEEL, M.Metal, { v(s * 0.95, 0.7, -1.5), v(s * 0.95, 1.85, -1.2), v(s * 0.95, 1.85, 0.8), v(s * 0.95, 4.2, 1), v(s * 0.95, 4.3, 1.5) })
		tube(add, v(s * 0.95, 4.3, 1.45), v(s * 0.95, 4.32, 1.95), 0.2, BLACK, M.Rubber)
		pipe(add, 0.11, STEEL, M.Metal, { v(s * 0.98, 1.85, -1), v(s * 0.98, 2.75, -0.95), v(s * 0.98, 2.75, 0.8) })
		soft(add, 0.32, 0.16, 1.4, s * 0.98, 2.86, -0.2, BLACK, M.Leather, 0.07)
		pipe(add, 0.1, STEEL, M.Metal, { v(s * 0.75, 1.7, -1.2), v(s * 0.65, 0.45, -2) })
		soft(add, 0.7, 0.1, 0.8, s * 0.45, 0.42, -2.2, IRON, M.Metal, 0.04, { rx = 12 })
	end
	soft(add, 1.85, 0.24, 1.9, 0, 1.95, -0.2, seat, M.Leather, 0.11)
	soft(add, 1.85, 2, 0.2, 0, 3.1, 0.9, seat, M.Leather, 0.09, { rx = 5 })
	add(0.55, 0.3, 0.02, -0.2, 3, 0.78, rgb(26, 28, 32), M.Leather, { rz = 24, rx = 5 }) -- déchirure
	pillow(add, 1.7, 0.5, 1.2, 0, 2.15, -0.3, rgb(104, 92, 76), { ry = 9 })
	-- Paravent plissé, en trois volets sur pieds
	for i = 0, 2 do
		local at = sub(add, -2.5 + i * 2.5, 0, 3.2, 0, if i % 2 == 0 then 17 else -17)
		pipe(at, 0.13, STEEL, M.Metal, { v(-1.2, 0.3, 0), v(-1.2, 6.9, 0), v(1.2, 6.9, 0), v(1.2, 0.3, 0) })
		tube(at, v(-1.2, 1, 0), v(1.2, 1, 0), 0.1, STEEL)
		drape(at, 2.2, 5.6, 0, 3.95, -0.05, rgb(128, 142, 134), 8)
		for _, s in { -1, 1 } do
			at(0.2, 0.36, 0.36, s * 1.2, 0.18, 0, BLACK, M.Rubber, { shape = CYL })
		end
	end
end

-- ===== Sous-sol =====
function Props.boiler(add)
	local iron = rgb(92, 58, 44)
	post(add, 5.2, 4.3, -1.4, 3.5, 1.7, iron, M.CorrodedMetal)
	add(4.3, 2.2, 4.3, -1.4, 6.1, 1.7, iron, M.CorrodedMetal, { round = true })
	add(4.4, 1, 4.4, -1.4, 0.9, 1.7, iron:Lerp(BLACK, 0.3), M.CorrodedMetal, { round = true })
	for i = 0, 3 do
		local a = math.rad(i * 90 + 45)
		post(add, 0.9, 0.4, -1.4 + math.cos(a) * 1.6, 0.45, 1.7 + math.sin(a) * 1.6, IRON, M.Metal)
	end
	for _, y in { 1.3, 3.7, 5.9 } do -- cerclages rivetés
		post(add, 0.3, 4.45, -1.4, y, 1.7, IRON, M.Metal)
		for i = 0, 8 do
			local a = math.rad(180 + i * 22.5)
			add(0.15, 0.15, 0.15, -1.4 + math.cos(a) * 2.24, y, 1.7 + math.sin(a) * 2.24, STEEL, M.Metal, { shape = BALL })
		end
	end
	-- Porte du foyer : fonte bombée, braises derrière la grille
	add(0.3, 2.1, 2.1, -1.4, 2.5, -0.5, IRON, M.Metal, { shape = CYL, ry = 90 })
	local door = add(0.32, 1.6, 1.6, -1.4, 2.5, -0.52, rgb(255, 98, 36), M.Neon, { shape = CYL, ry = 90 })
	glow(door, rgb(255, 110, 45), 14, 1.2)
	for i = -3, 3 do
		local h = math.sqrt(0.72 - (i * 0.23) ^ 2) * 2
		tube(add, v(-1.4 + i * 0.23, 2.5 - h / 2, -0.74), v(-1.4 + i * 0.23, 2.5 + h / 2, -0.74), 0.1, BLACK)
	end
	handle(add, 0.7, -0.3, 2.5, -0.6, STEEL, true)
	-- Manomètre
	add(0.3, 1, 1, -1.4, 4.8, -0.5, BRASS, M.Metal, { shape = CYL, ry = 90 })
	add(0.32, 0.8, 0.8, -1.4, 4.8, -0.52, CREAM, M.SmoothPlastic, { shape = CYL, ry = 90 })
	add(0.05, 0.42, 0.04, -1.28, 4.88, -0.72, rgb(140, 24, 24), M.SmoothPlastic, { rz = -50 })
	for i = 0, 5 do
		local a = math.rad(-30 + i * 48)
		add(0.03, 0.1, 0.03, -1.4 + math.cos(a) * 0.32, 4.8 + math.sin(a) * 0.32, -0.7, BLACK, M.SmoothPlastic, { rz = -30 + i * 48 - 90 })
	end
	-- Cheminée, tuyaux coudés, vanne
	post(add, 6, 0.95, -1.4, 9.8, 1.7, iron, M.CorrodedMetal)
	for _, y in { 7.6, 10 } do
		post(add, 0.2, 1.15, -1.4, y, 1.7, IRON, M.Metal)
	end
	pipe(add, 0.55, RUST, M.CorrodedMetal, { v(0.6, 5.1, 2.6), v(2.6, 5.1, 2.9), v(2.6, 9.3, 2.9), v(3.6, 9.8, 3.2), v(3.6, 12.4, 3.2) })
	pipe(add, 0.4, rgb(112, 104, 92), M.Metal, { v(0.5, 1.6, 2.8), v(3.3, 1.6, 2.9), v(3.3, 0, 2.9) })
	for _, p in { { 2.6, 6.4, 2.9 }, { 2.6, 8.2, 2.9 } } do
		post(add, 0.22, 0.8, p[1], p[2], p[3], IRON, M.Metal)
	end
	tube(add, v(2.6, 7.2, 2.9), v(2.6, 7.2, 2.1), 0.17, STEEL)
	for i = 0, 7 do
		local a = math.rad(i * 45)
		add(0.44, 0.12, 0.12, 2.6 + math.cos(a) * 0.52, 7.2 + math.sin(a) * 0.52, 2.05, rgb(116, 32, 28), M.Metal, { shape = CYL, rz = i * 45 + 90 })
		if i % 2 == 0 then
			tube(add, v(2.6, 7.2, 2.07), v(2.6 + math.cos(a) * 0.5, 7.2 + math.sin(a) * 0.5, 2.07), 0.08, rgb(116, 32, 28))
		end
	end
	local leak = add(0.2, 0.2, 0.2, 2.6, 5.4, 2.6, IRON, M.Metal, { shape = BALL })
	particles(leak, "smoke", rgb(200, 205, 210), 10, 1.4, 3, 1.6)
	-- Tas de charbon et pelle
	for i = 0, 11 do
		local r = 0.45 + (i * 7 % 5) * 0.09
		add(r, r * 0.8, r, 2.1 + (i * 5 % 7) * 0.26, 0.18 + (if i > 7 then 0.32 else 0), -0.8 + (i * 3 % 5) * 0.32, rgb(24, 23, 25), M.Slate, { round = true, ry = i * 31 })
	end
	tube(add, v(3.4, 0.3, -0.6), v(3.9, 3.9, 1.6), 0.13, OAK, M.Wood)
	soft(add, 0.8, 0.1, 1.05, 3.33, 0.3, -0.95, STEEL, M.Metal, 0.05, { rx = -40 })
end

-- Générateur : renvoie la pièce principale, qui porte l'action « poser un fusible »
function Props.generator(add)
	local paint = rgb(66, 76, 58)
	local body = add(5.9, 3.1, 2.6, 0, 2.5, 2.3, paint, M.Metal, { name = "Generator" })
	soft(add, 6.4, 0.5, 3, 0, 4.15, 2.3, paint, M.Metal, 0.2)
	-- Châssis tubulaire
	for _, z in { 0.75, 3.8 } do
		pipe(add, 0.24, IRON, M.Metal, { v(-3.5, 0.3, z), v(-3.5, 4.8, z), v(3.5, 4.8, z), v(3.5, 0.3, z), v(-3.5, 0.3, z) })
	end
	for _, x in { -3.5, 3.5 } do
		for _, y in { 0.3, 4.8 } do
			tube(add, v(x, y, 0.75), v(x, y, 3.8), 0.24, IRON)
		end
	end
	add(6.6, 0.2, 3, 0, 0.55, 2.3, IRON, M.DiamondPlate)
	for i = 0, 6 do -- ailettes de refroidissement, à gauche
		add(1.7, 0.09, 0.2, -1.95, 1.35 + i * 0.28, 0.95, IRON, M.Metal)
	end
	-- Ventilateur grillagé
	add(0.2, 1.7, 1.7, -1.95, 3.0 + 0.45, 0.93, BLACK, M.Metal, { shape = CYL, ry = 90 })
	for i = 0, 4 do
		add(0.32, 0.7, 0.06, -1.95 + math.cos(math.rad(i * 72)) * 0.38, 3.45 + math.sin(math.rad(i * 72)) * 0.38, 0.8, STEEL, M.Metal, { round = true, rz = i * 72 - 90 })
	end
	for i = 0, 3 do
		add(1.7, 0.05, 0.05, -1.95, 3.45, 0.72, STEEL, M.Metal, { rz = i * 45 })
	end
	-- Tableau : trois voyants, trois porte-fusibles
	soft(add, 3.5, 2.7, 0.3, 1.05, 2.75, 0.85, IRON, M.Metal, 0.12)
	for i = 0, 2 do
		local c = ({ rgb(255, 50, 40), rgb(255, 180, 40), rgb(70, 230, 110) })[i + 1]
		local x = -0.05 + i * 1.1
		add(0.16, 0.46, 0.46, x, 3.65, 0.68, STEEL, M.Metal, { shape = CYL, ry = 90 })
		local led = add(0.34, 0.34, 0.26, x, 3.65, 0.6, c, M.Neon, { round = true })
		if i == 0 then
			glow(led, c, 10, 0.9)
		end
		for _, s in { -1, 1 } do
			add(0.42, 0.18, 0.3, x, 2.45 + s * 0.55, 0.62, BRASS, M.Metal)
		end
		post(add, 0.95, 0.34, x, 2.45, 0.52, rgb(214, 186, 84), M.Neon)
		post(add, 0.2, 0.38, x, 2.95, 0.52, STEEL, M.Metal)
		post(add, 0.2, 0.38, x, 1.95, 0.52, STEEL, M.Metal)
	end
	-- Réservoir et échappement
	add(3, 1.4, 1.4, -1.3, 5.6, 2.4, rgb(104, 38, 32), M.Metal, { shape = CYL })
	for _, s in { -1, 1 } do
		add(0.5, 1.4, 1.4, -1.3 + s * 1.5, 5.6, 2.4, rgb(104, 38, 32), M.Metal, { round = true })
		add(0.14, 1.48, 1.48, -1.3 + s * 0.9, 5.6, 2.4, IRON, M.Metal, { shape = CYL })
	end
	post(add, 0.24, 0.5, -1.3, 6.35, 2.4, BLACK, M.Metal)
	pipe(add, 0.5, RUST, M.CorrodedMetal, { v(2.3, 4.3, 2.6), v(2.3, 5.4, 2.6), v(2.3, 7.7, 2.6) })
	post(add, 1.5, 0.85, 2.3, 6, 2.6, RUST, M.CorrodedMetal)
	-- Câbles vers le sol
	for i = 0, 2 do
		pipe(add, 0.17, if i == 1 then rgb(110, 34, 30) else BLACK, M.Rubber, { v(2.95, 1.7 + i * 0.35, 1), v(3.7, 1.3 + i * 0.3, 0.4), v(3.8 - i * 0.2, 0.1, -0.1), v(3.4 - i * 0.7, 0.1, -1.2) })
	end
	for i = 0, 8 do -- bande de danger
		add(0.42, 0.34, 0.06, -3 + i * 0.75, 0.62, 0.72, if i % 2 == 0 then rgb(176, 140, 36) else BLACK, M.Metal, { rz = 24 })
	end
	local smoke = add(0.4, 0.4, 0.4, 2.3, 7.8, 2.6, IRON, M.Metal, { ghost = true, shape = BALL })
	particles(smoke, "smoke", rgb(80, 80, 85), 7, 1.4, 2.5, 2)
	return body
end

-- Les mêmes outils, pour les murs, les missions et le dehors
Props.kit = {
	sub = sub, post = post, tube = tube, pipe = pipe, soft = soft, turned = turned, legs = legs, framed = framed,
	knob = knob, handle = handle, drape = drape, books = books, chair = chair, candle = candle,
}

return Props
