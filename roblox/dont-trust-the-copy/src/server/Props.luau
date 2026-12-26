-- Bibliothèque de meubles détaillés. Chaque meuble tient dans 8 x 8 studs :
-- dos au mur côté +Z, face au joueur côté -Z, posé sur y = 0.
local Props = {}

local M = Enum.Material
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local WOOD, DARKWOOD, OAK = rgb(104, 72, 48), rgb(52, 36, 28), rgb(140, 100, 62)
local STEEL, IRON, BLACK = rgb(150, 155, 162), rgb(62, 64, 70), rgb(14, 14, 18)
local CREAM, WHITE = rgb(206, 198, 178), rgb(222, 224, 226)

-- Fabrique liée à un repère : add(taille, x, y, z, couleur, matière, options)
function Props.maker(parent, origin)
	return function(sx, sy, sz, x, y, z, color, material, options)
		local o = options or {}
		local p = Instance.new("Part")
		p.Size = Vector3.new(sx, sy, sz)
		p.CFrame = origin * CFrame.new(x, y, z) * CFrame.Angles(math.rad(o.rx or 0), math.rad(o.ry or 0), math.rad(o.rz or 0))
		p.Color = color
		p.Material = material or M.Wood
		p.Shape = o.shape or Enum.PartType.Block
		p.Transparency = o.alpha or 0
		p.Reflectance = o.shine or 0
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		local small = math.max(sx, sy, sz) < 1.6
		p.CanCollide = not small and not o.ghost
		p.CastShadow = not small
		p.Name = o.name or "Prop"
		p.Parent = parent
		return p
	end
end

local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball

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
	e.Transparency = NumberSequence.new(0.3, 1)
	e.Parent = part
	return e
end

local function legs(add, w, d, h, y, z, color, material, centerX)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			add(0.35, h, 0.35, (centerX or 0) + sx * w / 2, y + h / 2, z + sz * d / 2, color, material)
		end
	end
end

local function chair(add, x, z, turn, color)
	local a = math.rad(turn)
	local function at(dx, dz)
		return x + dx * math.cos(a) + dz * math.sin(a), z - dx * math.sin(a) + dz * math.cos(a)
	end
	add(1.7, 0.2, 1.7, x, 1.7, z, color, M.Wood, { ry = turn })
	local bx, bz = at(0, 0.8)
	for i = 0, 2 do
		add(1.7, 0.3, 0.15, bx, 2.4 + i * 0.6, bz, color, M.Wood, { ry = turn })
	end
	for _, sx in { -0.7, 0.7 } do
		for _, sz in { -0.7, 0.7 } do
			local lx, lz = at(sx, sz)
			local tall = sz > 0
			add(0.2, if tall then 4 else 1.7, 0.2, lx, if tall then 2 else 0.85, lz, color, M.Wood, { ry = turn })
		end
	end
end

local function books(add, x0, x1, y, z, seed)
	local rng = Random.new(seed)
	local x = x0
	while x < x1 - 0.3 do
		local w, h = rng:NextNumber(0.2, 0.42), rng:NextNumber(1.05, 1.5)
		add(w, h, 0.9, x + w / 2, y + h / 2, z, Color3.fromHSV(rng:NextNumber(), 0.5, rng:NextNumber(0.2, 0.5)), M.Fabric,
			{ rz = if rng:NextNumber() < 0.12 then 8 else 0 })
		x += w + 0.03
	end
end

local function candle(add, x, y, z)
	add(0.9, 0.35, 0.35, x, y + 0.45, z, CREAM, M.SmoothPlastic, { shape = CYL, rz = 90 })
	local flame = add(0.22, 0.34, 0.22, x, y + 1.1, z, rgb(255, 170, 60), M.Neon, { shape = BALL })
	glow(flame, rgb(255, 150, 60), 11, 0.8)
end

function Props.sofa(add)
	local red = rgb(96, 28, 32)
	add(7.4, 1, 3.4, 0, 1, 2, red, M.Fabric)
	add(7.4, 2.8, 0.9, 0, 2.8, 3.5, red, M.Fabric, { rx = 8 })
	for _, s in { -1, 1 } do
		add(0.9, 2.2, 3.5, s * 3.6, 1.6, 2, red, M.Fabric)
		add(3.0, 0.6, 2.6, s * 1.6, 1.8, 1.8, rgb(116, 38, 40), M.Fabric)
		add(1.3, 1.3, 0.4, s * 2.4, 2.6, 2.6, OAK, M.Fabric, { rx = 18, rz = s * 10 })
	end
	legs(add, 6.8, 2.8, 0.5, 0, 2, BLACK)
	add(4.4, 0.25, 2, 0, 1.5, -2, OAK, M.WoodPlanks)
	legs(add, 3.8, 1.5, 1.4, 0, -2, DARKWOOD)
	candle(add, 1, 1.6, -2)
end

function Props.fireplace(add)
	local stone = rgb(98, 96, 98)
	for _, s in { -1, 1 } do
		add(1.6, 6, 2.6, s * 2.7, 3, 2.8, stone, M.Cobblestone)
	end
	add(7, 1.6, 2.8, 0, 6.6, 2.8, stone, M.Cobblestone)
	add(7.8, 0.4, 3.4, 0, 7.6, 2.6, DARKWOOD, M.Wood)
	add(4.4, 6, 2, 0, 10.7, 3.1, stone, M.Cobblestone)
	add(3.8, 5.8, 0.4, 0, 3, 3.9, BLACK, M.Slate)
	add(5.4, 0.3, 2.2, 0, 0.15, 0.6, stone, M.Slate)
	for i = -1, 1 do
		add(3, 0.55, 0.55, 0, 0.6 + math.abs(i) * -0.1 + 0.2, 2.8 + i * 0.6, DARKWOOD, M.Wood, { shape = CYL, ry = i * 12 })
	end
	local ember = add(2.4, 0.2, 1.2, 0, 1.2, 2.8, rgb(255, 100, 30), M.Neon, { ghost = true })
	glow(ember, rgb(255, 120, 45), 24, 1.6)
	particles(ember, "fire", rgb(255, 130, 40), 26, 1.6, 3, 0.8)
	candle(add, -2.8, 7.7, 2.2)
	add(0.9, 1.4, 0.7, 2.4, 8.5, 2.4, OAK, M.Wood)
	add(0.6, 0.6, 0.1, 2.4, 8.7, 2, WHITE, M.Neon)
end

function Props.bookshelf(add, seed)
	add(7.6, 11, 0.3, 0, 5.5, 3.9, DARKWOOD, M.WoodPlanks)
	for _, x in { -3.7, 0, 3.7 } do
		add(0.3, 11, 1.7, x, 5.5, 3.1, DARKWOOD, M.Wood)
	end
	for i = 0, 5 do
		add(7.6, 0.25, 1.7, 0, 0.2 + i * 2.1, 3.1, WOOD, M.Wood)
		if i < 5 then
			books(add, -3.5, -0.3 - (i % 2) * 0.7, 0.35 + i * 2.1, 3, seed + i)
			books(add, 0.2 + (i % 3) * 0.5, 3.4, 0.35 + i * 2.1, 3, seed + i + 20)
		end
	end
	add(1.4, 0.3, 1, -2, 0.15, 0.5, rgb(80, 30, 30), M.Fabric, { ry = 25 })
end

function Props.dining(add)
	add(6.4, 0.35, 3.6, 0, 2.9, 0.5, OAK, M.WoodPlanks)
	legs(add, 5.6, 2.8, 2.7, 0, 0.5, DARKWOOD)
	add(1.6, 0.04, 3.8, 0, 3.1, 0.5, rgb(110, 30, 34), M.Fabric)
	for _, x in { -1.8, 1.8 } do
		chair(add, x, 3, 0, DARKWOOD)
		chair(add, x, -2, 180, DARKWOOD)
		add(0.08, 1.2, 1.2, x, 3.12, 1.3, WHITE, M.Marble, { shape = CYL, rz = 90 })
		add(0.08, 1.2, 1.2, x, 3.12, -0.3, WHITE, M.Marble, { shape = CYL, rz = 90 })
	end
	candle(add, 0, 3.05, 0.5)
end

function Props.kitchen(add)
	add(7.8, 2.9, 2.4, 0, 1.45, 2.7, rgb(74, 88, 82), M.Wood)
	add(8, 0.3, 2.7, 0, 3.05, 2.6, WHITE, M.Marble)
	for i = -1, 1 do
		add(2.3, 2.2, 0.1, i * 2.5, 1.5, 1.45, rgb(88, 104, 97), M.Wood)
		add(0.6, 0.12, 0.15, i * 2.5, 2.3, 1.35, STEEL, M.Metal)
	end
	add(2, 0.1, 1.4, -2.2, 3.22, 2.6, IRON, M.Metal)
	add(0.15, 1, 0.15, -2.2, 3.7, 3.5, STEEL, M.Metal)
	add(0.15, 0.15, 0.8, -2.2, 4.2, 3.2, STEEL, M.Metal)
	add(7.8, 2.4, 1.3, 0, 8, 3.3, rgb(74, 88, 82), M.Wood)
	add(7, 0.12, 0.12, 0, 6.2, 3, STEEL, M.Metal)
	for i = -2, 2 do -- casseroles suspendues
		add(0.25, 1, 1, i * 1.2, 5.4, 3, IRON, M.Metal, { shape = CYL, ry = 90 })
	end
	add(0.7, 1, 1, 2.4, 3.7, 2.6, rgb(120, 40, 40), M.Metal, { shape = CYL, rz = 90 })
end

function Props.fridge(add)
	add(3.6, 8, 3.2, -1.8, 4, 2.3, CREAM, M.Metal, { shine = 0.05 })
	add(3.4, 0.08, 0.1, -1.8, 5.4, 0.68, IRON, M.Metal)
	add(0.2, 1.6, 0.25, -0.5, 6.5, 0.55, STEEL, M.Metal)
	add(0.2, 1.8, 0.25, -0.5, 3.8, 0.55, STEEL, M.Metal)
	for i, c in { rgb(230, 200, 60), rgb(90, 160, 220), rgb(230, 120, 120) } do
		add(0.6, 0.6, 0.05, -2.9 + i * 0.5, 6 + (i % 2) * 0.8, 0.67, c, M.SmoothPlastic, { rz = i * 6 })
	end
	add(3.4, 3.2, 3, 2, 1.6, 2.4, WHITE, M.Metal)
	add(1.6, 1.5, 0.1, 2, 1.7, 0.85, BLACK, M.Glass, { shine = 0.2 })
	for _, x in { 1.2, 2.8 } do
		for _, z in { 1.7, 3.1 } do
			add(0.08, 1, 1, x, 3.24, z, BLACK, M.Metal, { shape = CYL, rz = 90 })
		end
	end
end

function Props.bed(add)
	add(5.4, 0.7, 7, 0, 1.2, 0.4, DARKWOOD, M.WoodPlanks)
	add(5.8, 4.6, 0.5, 0, 2.3, 3.8, DARKWOOD, M.Wood)
	add(5.8, 2, 0.4, 0, 1.2, -3.1, DARKWOOD, M.Wood)
	add(5, 0.9, 6.4, 0, 1.9, 0.4, WHITE, M.Fabric)
	add(5.3, 0.6, 4.4, 0, 2.3, -0.7, rgb(58, 70, 104), M.Fabric)
	for _, s in { -1, 1 } do
		add(2.1, 0.6, 1.4, s * 1.2, 2.6, 2.8, CREAM, M.Fabric, { rx = 12, ry = s * 5 })
	end
	add(1.5, 0.35, 0.4, 0.4, 2.8, 1.4, rgb(120, 82, 52), M.Fabric) -- ourson oublié
	add(0.8, 0.8, 0.8, 0.4, 3.1, 1.9, rgb(120, 82, 52), M.Fabric, { shape = BALL })
end

function Props.bench(add)
	add(7.6, 0.5, 2.8, 0, 3.2, 2.5, WOOD, M.WoodPlanks)
	legs(add, 7, 2.2, 3, 0, 2.5, DARKWOOD)
	add(7.4, 0.3, 2.4, 0, 0.9, 2.5, WOOD, M.WoodPlanks)
	add(7.6, 4.6, 0.25, 0, 6.6, 3.9, DARKWOOD, M.WoodPlanks)
	for i = -3, 3 do -- outils accrochés
		add(0.25, 1.7, 0.2, i, 6.3, 3.65, OAK, M.Wood)
		add(if i % 2 == 0 then 1 else 0.4, 0.5, 0.25, i, 7.3, 3.65, STEEL, M.Metal)
	end
	add(1.2, 0.9, 1.4, -2.4, 3.9, 2.2, IRON, M.Metal)
	add(1.8, 0.9, 0.9, 2.2, 3.9, 2.5, rgb(130, 30, 28), M.Metal)
	add(1.2, 0.15, 0.15, 2.2, 4.6, 2.5, STEEL, M.Metal)
end

function Props.storage(add, seed)
	local rng = Random.new(seed)
	for i = 0, 1 do
		local x = -2 + i * 3.4
		add(3.6, 2.8, 2.8, x, 1.8, 2.2, rgb(96, 62, 42), M.Wood, { shape = CYL, rz = 90 })
		for _, y in { 0.7, 2.9 } do
			add(0.25, 2.95, 2.95, x, y, 2.2, IRON, M.Metal, { shape = CYL, rz = 90 })
		end
	end
	for i = 0, 2 do
		local s = rng:NextNumber(1.8, 2.4)
		local x = -2.4 + i * 2.4
		add(s, s, s, x, s / 2, -1.4, OAK, M.WoodPlanks, { ry = rng:NextNumber(-20, 20) })
	end
	add(1.8, 1.8, 1.8, -1.2, 3.1, -1.4, WOOD, M.WoodPlanks, { ry = 30 })
end

function Props.bath(add)
	add(7, 0.5, 3.2, 0, 0.6, 2, WHITE, M.Marble)
	for _, s in { -1, 1 } do
		add(7, 2.2, 0.35, 0, 1.6, 2 + s * 1.5, WHITE, M.Marble)
		add(0.35, 2.2, 3.2, s * 3.4, 1.6, 2, WHITE, M.Marble)
	end
	add(6.4, 0.1, 2.6, 0, 2, 2, rgb(38, 52, 44), M.Glass, { alpha = 0.25, shine = 0.2 }) -- eau trouble
	add(0.2, 1.4, 0.2, 3.2, 3.2, 3.4, STEEL, M.Metal)
	add(7.6, 0.12, 0.12, 0, 9, 0.4, STEEL, M.Metal)
	for i = 0, 5 do -- rideau à moitié tiré
		add(0.5, 7, 0.12, -3.6 + i * 0.55, 5.4, 0.4 + (i % 2) * 0.2, CREAM, M.Fabric, { ghost = true })
	end
end

function Props.washbasin(add)
	for _, x in { -2.1, 2.1 } do
		add(0.9, 2.6, 0.9, x, 1.3, 3, WHITE, M.Marble)
		add(2.6, 0.7, 2, x, 2.9, 2.8, WHITE, M.Marble)
		add(1.9, 0.1, 1.3, x, 3.26, 2.7, IRON, M.Marble)
		add(0.15, 0.7, 0.15, x, 3.6, 3.5, STEEL, M.Metal)
		add(2.8, 3.8, 0.2, x, 6.4, 3.9, OAK, M.Wood)
		add(2.4, 3.4, 0.1, x, 6.4, 3.75, rgb(150, 165, 170), M.Glass, { shine = 0.45 })
	end
	add(0.08, 2.6, 0.06, 2.4, 6.4, 3.68, BLACK, M.SmoothPlastic, { rz = 32 }) -- miroir fêlé
	add(0.08, 1.9, 0.06, 1.8, 6.1, 3.68, BLACK, M.SmoothPlastic, { rz = -40 })
end

function Props.trophies(add)
	for _, x in { -2.2, 2.2 } do
		add(2.6, 3.2, 0.4, x, 8, 3.8, DARKWOOD, M.Wood)
		add(1.2, 1.4, 1.6, x, 8, 2.9, rgb(96, 68, 46), M.Fabric)
		add(0.8, 0.8, 1.3, x, 7.6, 1.8, rgb(110, 80, 56), M.Fabric)
		for _, s in { -1, 1 } do
			add(0.2, 0.2, 0.1, x + s * 0.45, 8.2, 2.1, rgb(255, 60, 40), M.Neon)
			add(0.2, 1.9, 0.2, x + s * 0.7, 9.5, 2.9, CREAM, M.Wood, { rz = s * -28 })
			add(0.15, 1.1, 0.15, x + s * 1.3, 9.9, 2.9, CREAM, M.Wood, { rz = s * 35 })
			add(0.15, 0.9, 0.15, x + s * 0.7, 10.2, 2.9, CREAM, M.Wood, { rz = s * 12 })
		end
	end
	add(6.4, 3, 1.8, 0, 1.5, 3, OAK, M.WoodPlanks)
	add(6.6, 0.25, 2, 0, 3.1, 3, DARKWOOD, M.Wood)
	candle(add, -2.4, 3.2, 2.8)
	candle(add, 2.4, 3.2, 2.8)
	add(4.4, 0.2, 5, 0, 0.12, -1, rgb(84, 60, 44), M.Fabric)
end

function Props.piano(add)
	add(6.6, 5, 2, 0, 2.5, 3, BLACK, M.Wood, { shine = 0.12 })
	add(6.6, 0.5, 1.6, 0, 2.9, 1.5, BLACK, M.Wood, { shine = 0.12 })
	add(6, 0.15, 1.1, 0, 3.2, 1.3, WHITE, M.SmoothPlastic)
	for i = 0, 13 do
		if i % 7 ~= 2 and i % 7 ~= 6 then
			add(0.22, 0.15, 0.7, -2.75 + i * 0.42, 3.33, 1.5, BLACK, M.SmoothPlastic)
		end
	end
	add(2, 1.5, 0.1, 0, 4.4, 1.9, CREAM, M.Fabric, { rx = 12 })
	add(3, 0.4, 1.4, 0, 1.8, -1, rgb(90, 26, 30), M.Fabric)
	legs(add, 2.6, 1, 1.6, 0, -1, BLACK)
	candle(add, -2.6, 5, 3)
end

function Props.desks(add)
	for _, x in { -2.1, 2.1 } do
		for _, z in { 2.4, -1.8 } do
			add(2.8, 0.2, 1.7, x, 2.7, z, OAK, M.Wood, { ry = (x + z) * 1.5 })
			add(2.4, 0.7, 1.4, x, 2.2, z, IRON, M.Metal)
			legs(add, 2.2, 1.2, 1.9, 0, z, STEEL, M.Metal, x)
			chair(add, x, z + 1.6, 0, WOOD)
			add(0.8, 0.1, 1, x + 0.4, 2.86, z, WHITE, M.SmoothPlastic, { ry = 14 })
		end
	end
end

function Props.blackboard(add)
	add(7.8, 4.4, 0.25, 0, 6.2, 3.9, OAK, M.Wood)
	add(7.2, 3.8, 0.1, 0, 6.2, 3.74, rgb(28, 52, 42), M.Slate)
	for i = 0, 4 do -- craie : cinq barres, « il en reste… »
		add(0.1, 1.5, 0.05, -2.6 + i * 0.5, 6.4, 3.67, WHITE, M.SmoothPlastic, { rz = if i == 4 then 62 else 3 })
	end
	add(2.6, 0.08, 0.05, 1.6, 6.8, 3.67, WHITE, M.SmoothPlastic, { rz = 2 })
	add(2, 0.08, 0.05, 1.4, 6, 3.67, WHITE, M.SmoothPlastic, { rz = -3 })
	add(5.4, 0.3, 2.4, 0, 3, 0.4, WOOD, M.Wood)
	add(5, 2.7, 0.2, 0, 1.5, -0.6, WOOD, M.Wood)
	for _, s in { -1, 1 } do
		add(0.3, 2.8, 2.2, s * 2.4, 1.4, 0.4, WOOD, M.Wood)
	end
	add(0.7, 0.7, 0.7, 1.8, 3.5, 0.4, rgb(150, 25, 25), M.SmoothPlastic, { shape = BALL })
	add(1.1, 0.7, 0.8, -1.6, 3.5, 0.4, rgb(50, 60, 110), M.Fabric)
	chair(add, 0, 2.2, 0, DARKWOOD)
end

function Props.lab(add)
	add(7.4, 0.35, 3, 0, 3.4, 1.6, BLACK, M.Slate)
	add(7, 3.2, 2.6, 0, 1.6, 1.6, rgb(92, 104, 110), M.Metal)
	for i, c in { rgb(70, 230, 120), rgb(190, 60, 230), rgb(240, 180, 40), rgb(60, 160, 240) } do
		local x = -3.6 + i * 1.4
		local flask = add(0.9, 0.9, 0.9, x, 4.1, 1.4, c, M.Glass, { shape = BALL, alpha = 0.25 })
		add(0.7, 0.35, 0.35, x, 4.8, 1.4, WHITE, M.Glass, { shape = CYL, rz = 90, alpha = 0.5 })
		if i % 2 == 1 then
			glow(flask, c, 9, 0.9)
		end
	end
	add(0.4, 2, 0.4, 3, 4.6, 2, IRON, M.Metal)
	add(0.5, 1.2, 0.5, 3, 5.4, 1.5, IRON, M.Metal, { rx = 30 })
	add(1.8, 6, 0.2, -2.4, 7, 3.9, CREAM, M.SmoothPlastic) -- planche d'anatomie
	add(0.7, 0.7, 0.1, -2.4, 9, 3.75, rgb(150, 60, 50), M.SmoothPlastic)
	add(0.9, 1.9, 0.1, -2.4, 7.6, 3.75, rgb(150, 60, 50), M.SmoothPlastic)
	add(0.7, 1.8, 0.1, -2.4, 5.6, 3.75, rgb(120, 46, 40), M.SmoothPlastic)
end

function Props.lockers(add, seed)
	local rng = Random.new(seed)
	for i = 0, 4 do
		local x = -3.2 + i * 1.6
		local color = if i % 2 == 0 then rgb(58, 86, 98) else rgb(66, 96, 108)
		local open = rng:NextNumber() < 0.25
		add(1.55, 8, 1.8, x, 4, 3, if open then BLACK else color, M.Metal)
		if open then
			add(0.12, 7.6, 1.5, x - 0.7, 4, 1.3, color, M.Metal, { ry = 20, ghost = true })
		else
			for n = 0, 2 do
				add(0.9, 0.08, 0.06, x, 6.6 + n * 0.3, 2.08, BLACK, M.Metal)
			end
			add(0.12, 0.6, 0.15, x + 0.5, 4.2, 2.03, STEEL, M.Metal)
		end
	end
	add(6, 0.3, 1.2, 0, 1.6, -1.2, OAK, M.WoodPlanks)
	legs(add, 5, 0.7, 1.5, 0, -1.2, IRON, M.Metal)
end

function Props.gym(add, seed)
	local rng = Random.new(seed)
	add(7, 0.25, 2.4, 0, 0.8, 2.6, IRON, M.Metal)
	add(7, 0.25, 2.4, 0, 3.2, 2.6, IRON, M.Metal)
	legs(add, 6.8, 2.2, 4.6, 0, 2.6, IRON, M.Metal)
	for shelf = 0, 1 do
		for i = 0, 3 do
			local c = if rng:NextNumber() < 0.5 then rgb(190, 92, 34) else rgb(140, 36, 36)
			add(1.5, 1.5, 1.5, -2.5 + i * 1.65, 1.7 + shelf * 2.4, 2.6, c, M.Fabric, { shape = BALL })
		end
	end
	add(5.6, 0.7, 3, -0.6, 0.35, -1.8, rgb(40, 66, 120), M.Fabric)
	add(5.6, 0.7, 3, -0.4, 1.05, -1.7, rgb(130, 34, 36), M.Fabric, { ry = 7 })
end

function Props.ward(add)
	for _, x in { -2.2, 2.2 } do
		add(3, 0.3, 6.6, x, 2, 0.6, STEEL, M.Metal)
		legs(add, 2.6, 5.8, 1.9, 0, 0.6, STEEL, M.Metal, x)
		add(2.8, 0.7, 6.2, x, 2.5, 0.6, WHITE, M.Fabric)
		add(2.9, 0.25, 3.8, x, 2.95, -0.5, rgb(112, 148, 148), M.Fabric, { rx = 1 })
		add(2, 0.5, 1.2, x, 3.1, 3, WHITE, M.Fabric, { rx = 10 })
		for i = -1, 1 do
			add(0.12, 2.4, 0.12, x + i * 1.2, 3.2, 3.9, STEEL, M.Metal)
		end
		add(2.8, 0.15, 0.15, x, 4.3, 3.9, STEEL, M.Metal)
	end
	add(0.12, 6, 0.12, 0, 3, 3, STEEL, M.Metal) -- perfusion
	add(1.2, 0.12, 0.12, 0, 6, 3, STEEL, M.Metal)
	add(0.6, 1, 0.2, 0.4, 5.3, 3, rgb(200, 220, 225), M.Glass, { alpha = 0.3 })
end

function Props.surgery(add)
	add(3, 0.5, 6.6, 0, 3, 0.4, rgb(70, 108, 104), M.Fabric)
	add(1.4, 2.8, 1.8, 0, 1.4, 0.4, STEEL, M.Metal)
	add(2.8, 0.3, 3, 0, 0.15, 0.4, IRON, M.Metal)
	for _, z in { -1.6, 1.4 } do -- sangles
		add(3.2, 0.12, 0.5, 0, 3.3, z, DARKWOOD, M.Fabric)
	end
	add(0.3, 4, 0.3, 3, 10, 3, STEEL, M.Metal)
	add(3.4, 0.3, 0.3, 1.5, 9, 1.8, STEEL, M.Metal, { ry = 38 })
	local lamp = add(0.6, 3, 3, 0, 8.6, 0.4, WHITE, M.Metal, { shape = CYL, rz = 90 })
	local bulb = add(0.15, 2.2, 2.2, 0, 8.25, 0.4, rgb(220, 240, 255), M.Neon, { shape = CYL, rz = 90 })
	bulb.CastShadow, lamp.CastShadow = false, false
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Left
	spot.Angle = 70
	spot.Range = 18
	spot.Brightness = 3
	spot.Color = rgb(215, 235, 255)
	spot.Parent = bulb
	add(2, 0.15, 1.4, -2.9, 3.1, 0.4, STEEL, M.Metal, { shine = 0.2 })
	add(0.2, 3, 0.2, -2.9, 1.5, 0.4, STEEL, M.Metal)
	for i = 0, 3 do
		add(0.1, 0.06, 0.9, -3.5 + i * 0.4, 3.22, 0.4, WHITE, M.Metal, { ry = i * 4, shine = 0.3 })
	end
end

function Props.morgue(add)
	add(7.8, 8.4, 2.4, 0, 4.2, 2.8, STEEL, M.DiamondPlate)
	for row = 0, 2 do
		for col = 0, 2 do
			local x, y = -2.5 + col * 2.5, 1.6 + row * 2.6
			if row == 1 and col == 1 then -- un tiroir entrouvert
				add(2.1, 2.1, 0.1, x, y, 1.5, BLACK, M.SmoothPlastic)
				add(2, 0.25, 3.6, x, y - 0.5, -0.2, STEEL, M.Metal)
				add(1.6, 0.7, 3.2, x, y, -0.2, WHITE, M.Fabric)
				add(2.2, 2.2, 0.2, x, y, -2.1, rgb(172, 178, 184), M.Metal)
			else
				add(2.2, 2.2, 0.2, x, y, 1.5, rgb(172, 178, 184), M.Metal, { shine = 0.08 })
				add(0.9, 0.15, 0.25, x, y, 1.3, IRON, M.Metal)
				add(0.6, 0.35, 0.05, x, y + 0.7, 1.38, CREAM, M.SmoothPlastic)
			end
		end
	end
end

function Props.pharmacy(add, seed)
	local rng = Random.new(seed)
	add(7.6, 9, 0.2, 0, 4.5, 3.9, WHITE, M.Metal)
	for _, x in { -3.8, 0, 3.8 } do
		add(0.2, 9, 1.6, x, 4.5, 3.1, WHITE, M.Metal)
	end
	for i = 0, 4 do
		add(7.6, 0.15, 1.6, 0, 0.6 + i * 2, 3.1, WHITE, M.Metal)
		for n = 0, 9 do
			if rng:NextNumber() < 0.8 then
				local h = rng:NextNumber(0.5, 1.2)
				add(h, 0.45, 0.45, -3.4 + n * 0.75, 0.7 + i * 2 + h / 2, 2.9, Color3.fromHSV(rng:NextNumber(), 0.55, 0.6), M.Glass,
					{ shape = CYL, rz = 90, alpha = 0.15 })
			end
		end
	end
	add(0.45, 0.9, 0.45, 1.6, 0.25, 0.8, rgb(190, 110, 30), M.Glass, { shape = CYL, ry = 40 })
end

function Props.xray(add)
	add(7.4, 4, 0.4, 0, 6.6, 3.8, IRON, M.Metal)
	for i = -1, 1 do
		local screen = add(2.1, 3.4, 0.1, i * 2.35, 6.6, 3.55, rgb(120, 170, 205), M.Neon)
		if i == 0 then
			glow(screen, rgb(120, 175, 225), 16, 1)
		end
		add(0.8, 0.8, 0.06, i * 2.35, 7.6, 3.48, rgb(16, 26, 40), M.SmoothPlastic)
		add(0.16, 1.7, 0.06, i * 2.35, 6.3, 3.48, rgb(16, 26, 40), M.SmoothPlastic)
		for r = 0, 3 do
			add(1.3 - r * 0.12, 0.1, 0.06, i * 2.35, 6.95 - r * 0.32, 3.48, rgb(16, 26, 40), M.SmoothPlastic)
		end
	end
	add(6, 0.3, 2.4, 0, 2.8, 1.4, STEEL, M.Metal)
	legs(add, 5.4, 1.8, 2.7, 0, 1.4, IRON, M.Metal)
	add(1.6, 1.2, 0.2, -1.4, 3.6, 1.6, BLACK, M.SmoothPlastic)
end

function Props.nursery(add)
	for _, x in { -2.2, 2.2 } do
		add(3, 0.3, 4.6, x, 1.6, 1.4, CREAM, M.Wood)
		add(2.8, 0.4, 4.4, x, 1.95, 1.4, WHITE, M.Fabric)
		for _, s in { -1, 1 } do
			add(0.15, 0.2, 4.6, x + s * 1.5, 4, 1.4, CREAM, M.Wood)
			for i = 0, 7 do
				add(0.12, 2.4, 0.12, x + s * 1.5, 2.8, -0.7 + i * 0.6, CREAM, M.Wood)
			end
			add(3, 3.8, 0.2, x, 2.3, 1.4 + s * 2.3, CREAM, M.Wood)
		end
		add(0.1, 1.6, 0.1, x, 8.6, 1.4, IRON, M.Metal)
		for i = 0, 3 do -- mobile
			local a = math.rad(i * 90)
			add(0.45, 0.45, 0.45, x + math.cos(a), 7.4, 1.4 + math.sin(a), Color3.fromHSV(i / 4, 0.4, 0.7), M.Fabric, { shape = BALL })
		end
	end
	add(1, 1.2, 0.8, 2.2, 2.7, 2.2, rgb(210, 190, 170), M.SmoothPlastic) -- poupée assise
	add(0.8, 0.8, 0.8, 2.2, 3.6, 2.2, rgb(225, 205, 188), M.SmoothPlastic, { shape = BALL })
	for _, s in { -1, 1 } do
		add(0.14, 0.14, 0.06, 2.2 + s * 0.18, 3.65, 1.82, BLACK, M.SmoothPlastic)
	end
end

function Props.reception(add)
	add(7.6, 3.4, 0.6, 0, 1.7, -0.8, rgb(84, 104, 108), M.Wood)
	add(7.9, 0.3, 1.4, 0, 3.5, -0.8, WHITE, M.Marble)
	for _, s in { -1, 1 } do
		add(0.6, 3.4, 3.4, s * 3.6, 1.7, 1, rgb(84, 104, 108), M.Wood)
	end
	local screen = add(1.7, 1.2, 0.15, -1.4, 4.5, 0.2, rgb(90, 150, 130), M.Neon)
	glow(screen, rgb(110, 190, 160), 9, 0.7)
	add(2, 1.5, 0.5, -1.4, 4.5, -0.2, CREAM, M.SmoothPlastic)
	add(0.9, 0.35, 0.7, 1.6, 3.85, -0.6, rgb(130, 24, 24), M.SmoothPlastic) -- téléphone
	add(1.2, 0.05, 1.5, 0.2, 3.68, -0.8, CREAM, M.SmoothPlastic, { ry = 20 })
	chair(add, 0, 2.4, 0, IRON)
	add(6, 2.4, 0.15, 0, 8, 3.9, CREAM, M.SmoothPlastic)
	add(0.5, 1.7, 0.1, 0, 8, 3.76, rgb(170, 30, 30), M.SmoothPlastic)
	add(1.7, 0.5, 0.1, 0, 8, 3.75, rgb(170, 30, 30), M.SmoothPlastic)
end

function Props.wheelchair(add)
	for _, s in { -1, 1 } do
		add(0.2, 2.6, 2.6, s * 1.2, 1.4, 0, BLACK, M.Metal, { shape = CYL })
		add(0.24, 1.9, 1.9, s * 1.2, 1.4, 0, STEEL, M.Metal, { shape = CYL })
		add(0.2, 0.8, 0.8, s * 0.9, 0.4, -1.6, BLACK, M.Metal, { shape = CYL })
		add(0.25, 0.25, 2, s * 1.1, 2.9, -0.2, IRON, M.Metal)
	end
	add(2, 0.2, 1.8, 0, 1.9, -0.2, rgb(40, 58, 80), M.Fabric)
	add(2, 2.2, 0.2, 0, 3.1, 0.8, rgb(40, 58, 80), M.Fabric, { rx = 6 })
	add(1.6, 0.1, 0.7, 0, 0.5, -1.9, IRON, M.Metal)
	for i = 0, 3 do -- paravent
		add(1.8, 6.4, 0.12, -2.7 + i * 1.8, 3.5, 3 + (i % 2) * 0.5, rgb(150, 172, 165), M.Fabric, { ry = if i % 2 == 0 then 16 else -16 })
	end
end

function Props.boiler(add)
	add(6.4, 4.4, 4.4, -1.4, 3.4, 1.6, rgb(108, 60, 42), M.CorrodedMetal, { shape = CYL, rz = 90 })
	for _, y in { 1, 3.4, 5.8 } do
		add(0.35, 4.7, 4.7, -1.4, y, 1.6, IRON, M.Metal, { shape = CYL, rz = 90 })
	end
	local door = add(1.7, 1.7, 0.2, -1.4, 2.4, -0.7, rgb(255, 110, 40), M.Neon)
	glow(door, rgb(255, 110, 45), 14, 1.2)
	for i = -1, 1 do
		add(0.18, 1.9, 0.12, -1.4 + i * 0.5, 2.4, -0.85, BLACK, M.Metal)
	end
	add(6.6, 0.8, 0.8, -1.4, 10, 1.6, rgb(120, 74, 52), M.CorrodedMetal, { shape = CYL, rz = 90 })
	add(5, 0.7, 0.7, 1.4, 5.4, 3, rgb(120, 74, 52), M.CorrodedMetal, { shape = CYL })
	add(9, 0.7, 0.7, 3.2, 5, 3, STEEL, M.Metal, { shape = CYL, rz = 90 })
	add(0.3, 1.1, 1.1, 3.2, 4, 2.5, rgb(160, 30, 30), M.Metal, { shape = CYL, ry = 90 })
	local leak = add(0.3, 0.3, 0.3, 3.2, 6.4, 2.6, IRON, M.Metal)
	particles(leak, "smoke", rgb(200, 205, 210), 8, 1.4, 3, 1.6)
end

-- Générateur : renvoie la pièce principale, qui porte l'action « poser un fusible »
function Props.generator(add)
	local body = add(6.4, 4, 3, 0, 2.6, 2.2, rgb(74, 92, 66), M.DiamondPlate, { name = "Generator" })
	add(7, 0.6, 3.6, 0, 0.3, 2.2, BLACK, M.Metal)
	add(1.4, 2.6, 2.6, -2.4, 5.4, 2.4, IRON, M.Metal, { shape = CYL, ry = 90 })
	add(3.4, 0.6, 0.6, 2.4, 6.2, 2.6, rgb(110, 66, 46), M.CorrodedMetal, { shape = CYL, rz = 90 })
	add(3, 2, 0.2, 0.6, 3.2, 0.6, IRON, M.Metal)
	for i = 0, 2 do
		local c = ({ rgb(255, 50, 40), rgb(255, 180, 40), rgb(70, 230, 110) })[i + 1]
		local led = add(0.35, 0.35, 0.15, -0.4 + i * 0.8, 3.7, 0.45, c, M.Neon)
		if i == 0 then
			glow(led, c, 10, 0.9)
		end
		add(0.5, 0.8, 0.15, -0.4 + i * 0.8, 2.8, 0.45, rgb(230, 200, 60), M.Neon)
	end
	for _, x in { -3.4, 3.4 } do -- bandes de danger
		add(0.3, 0.7, 3.7, x, 0.3, 2.2, rgb(225, 180, 30), M.SmoothPlastic)
	end
	local smoke = add(0.4, 0.4, 0.4, 2.4, 8, 2.6, IRON, M.Metal, { ghost = true })
	particles(smoke, "smoke", rgb(80, 80, 85), 5, 1.4, 2.5, 2)
	return body
end

return Props
