-- Le sang du décor : giclures, mains, traînées, mots sur les murs. Et celui que chaque mort laisse derrière elle.
-- Des formes à plat, posées sur une plaque invisible : presque gratuites, et la lampe de poche les éclaire.
-- Tout disparaît si Config.Blood est faux.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Blood = {}

local SCALE = 50 -- pixels par stud
local WET, DRY, THICK = Color3.fromRGB(88, 6, 8), Color3.fromRGB(54, 10, 10), Color3.fromRGB(34, 2, 4)
local WORDS = 6 -- « blood.1 » à « blood.6 » dans Texts

-- Une plaque sur une surface. `at` regarde vers la pièce (-Z). Renvoie de quoi y dessiner.
local function plate(parent, at, width, height)
	local part = Instance.new("Part")
	part.Name = "BloodPlate"
	part.Size, part.CFrame = Vector3.new(width, height, 0.02), at
	part.Transparency, part.Anchored, part.CastShadow = 1, true, false
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Blood"
	gui.Face, gui.LightInfluence, gui.MaxDistance = Enum.NormalId.Front, 1, 90
	gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, SCALE
	gui.Parent = part
	part.Parent = parent
	-- Une tache : centre, taille, angle, couleur, transparence
	return function(x, y, w, h, turn, color, alpha)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position, f.Size, f.Rotation = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), turn or 0
		f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel = color or WET, alpha or 0, 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = f
		f.Parent = gui
		return f
	end, gui
end

local function fade(f, turn, from, to)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = turn
	gradient.Transparency = NumberSequence.new(from, to)
	gradient.Parent = f
end

-- Une coulure : fine, un peu tordue, avec une goutte au bout
local function run(mark, random, x, y, long, color)
	local wide = random:NextNumber(4, 9)
	local parts = 3
	for i = 1, parts do
		local step = long / parts
		mark(x, y + step * (i - 0.5), wide * (1.15 - i * 0.18), step + wide, random:NextNumber(-2, 2), color, 0.04)
		x += random:NextNumber(-1.5, 1.5)
	end
	mark(x, y + long, wide * 1.25, wide * 1.9, 0, color, 0)
end

-- UNE GICLURE : un cœur épais, des doigts qui partent dans un sens, des gouttes de plus en plus petites, des coulures
function Blood.splash(parent, at, size, random)
	local width, height = 7 * size, 7 * size
	local mark = plate(parent, at, width, height)
	local cx, cy = width * SCALE / 2, height * SCALE * 0.36
	local r = 46 * size
	local toward = random:NextNumber(-0.7, 0.7) + (if random:NextNumber() < 0.5 then math.pi else 0)
	for i = 1, 5 do
		local a = random:NextNumber(0, 2 * math.pi)
		run(mark, random, cx + math.cos(a) * r * 0.8, cy + r * 0.3, random:NextNumber(40, 170) * size * (if i == 1 then 1.2 else 1), WET)
	end
	for _ = 1, 26 do -- la masse : des taches de toutes les tailles, jamais un rond
		local a, d = random:NextNumber(0, 2 * math.pi), r * random:NextNumber(0, 0.85) ^ 0.7
		local w = r * random:NextNumber(0.22, 0.8) * (1.25 - d / r)
		mark(cx + math.cos(a) * d * 1.25, cy + math.sin(a) * d, w * random:NextNumber(1, 1.9), w, random:NextNumber(0, 180), WET, 0)
	end
	for i = 1, 15 do -- les pointes : elles s'affinent en s'éloignant, plus longues dans le sens du jet
		local a = i / 15 * 2 * math.pi + random:NextNumber(-0.2, 0.2)
		local long = r * random:NextNumber(0.3, 0.8) * (1 + 2.2 * math.max(0, math.cos(a - toward)) ^ 2)
		local thick = r * random:NextNumber(0.1, 0.24)
		for k = 0, 3 do
			local d = r * 0.62 + long * (k + 0.5) / 4
			mark(cx + math.cos(a) * d * 1.1, cy + math.sin(a) * d, long / 4 + thick, thick * (1 - k * 0.25), math.deg(a), WET, 0)
		end
	end
	for _ = 1, 5 do -- le milieu, plus épais
		mark(cx + random:NextNumber(-0.5, 0.5) * r, cy + random:NextNumber(-0.35, 0.35) * r, r * random:NextNumber(0.4, 1), r * random:NextNumber(0.2, 0.5), random:NextNumber(0, 180), THICK, 0.55)
	end
	for _ = 1, 34 do -- les gouttes, étirées dans le sens du jet
		local a = toward + random:NextNumber(-1, 1) * random:NextNumber(0.1, 1.3)
		local far = r * random:NextNumber(1.3, 3.3)
		local small = r * 0.26 * random:NextNumber(0.25, 1) * (1.5 - far / r / 3.3)
		mark(cx + math.cos(a) * far, cy + math.sin(a) * far, small * random:NextNumber(1, 2.4), small, math.deg(a), WET, 0)
	end
end

-- UNE MAIN posée à plat, puis qui glisse
function Blood.hand(parent, at, random, slide)
	local mark = plate(parent, at, 2.4, 5)
	local x, y = 60, 62
	local s = if random:NextNumber() < 0.5 then -1 else 1
	local color = if random:NextNumber() < 0.5 then WET else DRY
	for _, dx in if slide then { -17, -6, 6, 17 } else {} do
		fade(mark(x + dx, y + 62 + random:NextNumber(0, 24), 9, random:NextNumber(90, 130), 0, color, 0), 90, 0.25, 1)
	end
	mark(x, y, 42, 46, 0, color, 0.08)
	mark(x, y + 13, 37, 30, 0, color, 0.05)
	mark(x - s * 4, y + 2, 20, 18, 0, THICK, 0.6)
	for _, f in { { -17, -36, 32, -12 }, { -6, -43, 38, -4 }, { 6, -42, 36, 4 }, { 17, -34, 30, 13 } } do
		mark(x + s * f[1], y + f[2], 9.5, f[3], s * f[4], color, 0.1)
		mark(x + s * f[1] * 1.13, y + f[2] - f[3] * 0.42, 11, 13, s * f[4], color, 0)
	end
	mark(x + s * 28, y - 5, 10.5, 32, s * 54, color, 0.1)
end

-- UN MOT, écrit au doigt, qui a coulé
function Blood.word(parent, at, index, random)
	local mark, gui = plate(parent, at, 9, 5)
	local text = Instance.new("TextLabel")
	text.Size, text.Position = UDim2.fromScale(1, 0.46), UDim2.fromScale(0, 0.04)
	text.BackgroundTransparency, text.TextScaled = 1, true
	text.Font, text.TextColor3 = Enum.Font.PermanentMarker, WET
	text.Rotation = random:NextNumber(-5, 5)
	text.Text = ""
	text:SetAttribute("TextKey", "blood." .. index) -- chacun le lit dans sa langue
	text.Parent = gui
	for _ = 1, 9 do
		run(mark, random, random:NextNumber(90, 360), random:NextNumber(84, 100), random:NextNumber(14, 90), WET)
	end
end

-- UNE TRAÎNÉE au sol : on a tiré quelqu'un par là
function Blood.trail(parent, from, to, random)
	local gap = to - from
	local long = gap.Magnitude
	-- La plaque regarde le plafond, sa hauteur suit la traînée
	local flatAt = CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(math.pi / 2, 0, 0)
	local mark = plate(parent, flatAt, 3.4, long)
	local h = long * SCALE
	for _, x in { 52, 74, 92, 116 } do
		local y = 0
		while y < h do
			local piece = random:NextNumber(60, 190)
			fade(mark(x + math.sin(y / 170) * 12, y + piece / 2, random:NextNumber(12, 26), piece * 1.25, random:NextNumber(-3, 3), DRY, 0), 90, random:NextNumber(0.1, 0.4), random:NextNumber(0.5, 0.9))
			y += piece * random:NextNumber(0.7, 1.05)
		end
	end
	for _ = 1, 16 do
		local w = random:NextNumber(5, 15)
		mark(random:NextNumber(12, 158), random:NextNumber(0, h), w, w * random:NextNumber(0.7, 1), random:NextNumber(0, 180), DRY, 0.1)
	end
end

-- UNE FLAQUE : des lobes mouillés, qui brillent sous la lampe
function Blood.pool(parent, center, size, random)
	for i = 0, 6 do
		local a = i * 2.399
		local w = size * (if i == 0 then 1.5 else random:NextNumber(0.5, 1.1))
		local lobe = Instance.new("Part")
		lobe.Name = "BloodPool"
		lobe.Shape = Enum.PartType.Cylinder
		lobe.Size = Vector3.new(0.03 + i * 0.002, w, w * random:NextNumber(0.6, 0.95))
		lobe.CFrame = CFrame.new(center + Vector3.new(math.cos(a), 0, math.sin(a)) * (if i == 0 then 0 else size * 0.62)) * CFrame.Angles(0, random:NextNumber(0, 6), math.pi / 2)
		lobe.Color, lobe.Material, lobe.Reflectance = Color3.fromRGB(58, 3, 5), Enum.Material.SmoothPlastic, 0.12
		lobe.Anchored, lobe.CastShadow = true, false
		lobe.CanCollide, lobe.CanQuery, lobe.CanTouch = false, false, false
		lobe.Parent = parent
	end
end

-- Chaque pièce a déjà vécu quelque chose. `reach` : du centre au mur.
function Blood.room(parent, center, reach)
	if not Config.Blood then
		return
	end
	local random = Random.new(math.floor(center.X * 7 + center.Z * 13 + 5000))
	-- Les huit pans de mur, dans le désordre : de chaque côté des quatre portes ou fenêtres
	local spots = {}
	for turn = 0, 3 do
		for _, side in { -1, 1 } do
			table.insert(spots, { turn = turn * math.pi / 2, x = side })
		end
	end
	random:Shuffle(spots)
	local function on(i, away, y)
		local spot = spots[i]
		-- Collé au mur, tourné vers la pièce
		return CFrame.new(center) * CFrame.Angles(0, spot.turn, 0) * CFrame.new(spot.x * away, y, reach - 0.03)
	end
	local big = random:NextNumber(1, 1.35)
	Blood.splash(parent, on(1, random:NextNumber(11, 12.5), 8.2), big, random)
	for k = 0, random:NextInteger(2, 3) do -- quelqu'un s'est appuyé là, puis là
		Blood.hand(parent, on(2, 9.6 + k * 1.7, 6.4 - k * 0.5 + random:NextNumber(-0.3, 0.3)) * CFrame.Angles(0, 0, random:NextNumber(-0.5, 0.5)), random, k > 0)
	end
	if random:NextNumber() < 0.6 then
		Blood.word(parent, on(3, 11.4, 8.6), random:NextInteger(1, WORDS), random)
	else
		Blood.splash(parent, on(3, random:NextNumber(10.5, 13), 9), 0.75, random)
	end
	-- Par terre : une flaque, et la traînée qui en part, vers une porte
	local spot = center + Vector3.new(random:NextNumber(-7, 7), 0.05, random:NextNumber(-7, 7))
	Blood.pool(parent, spot, random:NextNumber(1.6, 2.6), random)
	local way = CFrame.Angles(0, random:NextInteger(0, 3) * math.pi / 2, 0) * Vector3.new(0, 0, reach - 2)
	Blood.trail(parent, spot + Vector3.new(0, 0.02, 0), center + way + Vector3.new(0, 0.07, 0), random)
end

-- Quelqu'un vient de mourir ici : les murs autour s'en souviennent jusqu'à la fin de la partie
local fresh = Random.new()
function Blood.murder(map, arena, position)
	if not Config.Blood then
		return
	end
	local folder = map:FindFirstChild("Murders") or Instance.new("Folder")
	folder.Name, folder.Parent = "Murders", map
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { arena }
	local floor = workspace:Raycast(position, Vector3.new(0, -9, 0), params)
	if floor then
		Blood.pool(folder, floor.Position + Vector3.new(0, 0.04, 0), 2.6, fresh)
	end
	local walls = {}
	for i = 0, 7 do
		local a = i * math.pi / 4
		local hit = workspace:Raycast(position, Vector3.new(math.cos(a), 0.12, math.sin(a)) * 13, params)
		if hit and hit.Instance.Name == "Wall" then -- ni une porte, qui bouge, ni un meuble
			table.insert(walls, hit)
		end
	end
	table.sort(walls, function(a, b)
		return a.Distance < b.Distance
	end)
	for i = 1, math.min(2, #walls) do
		local hit = walls[i]
		local at = hit.Position + hit.Normal * 0.05
		Blood.splash(folder, CFrame.lookAt(at, at + hit.Normal), 1.5 - i * 0.25, fresh)
	end
end

function Blood.clean(map)
	local folder = map and map:FindFirstChild("Murders")
	if folder then
		folder:Destroy()
	end
end

return Blood
