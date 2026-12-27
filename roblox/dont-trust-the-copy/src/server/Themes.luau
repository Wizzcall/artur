-- Les trois maps : 9 pièces chacune, lues ligne par ligne (3 x 3).
local M = Enum.Material
local rgb = Color3.fromRGB
local Kit = require(script.Parent.Props).kit

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local function room(key, floor, material, props, rug)
	return { key = key, floor = floor, material = material, props = props, rug = rug }
end

-- Un sapin : des branches qui retombent en étoile, chargées de neige
local function pine(add, random)
	local h = random:NextNumber(17, 30)
	Kit.post(add, h, 1.1, 0, h / 2, 0, rgb(46, 34, 28), M.Wood)
	for level = 0, 5 do
		local w, y = 13 - level * 2.1, h * 0.26 + level * h * 0.135
		local green = rgb(26 + level * 4, 44 + level * 5, 38 + level * 5)
		for i = 0, 2 do
			local turn = level * 25 + i * 60
			add(w, h * 0.09, w * 0.3, 0, y, 0, green, M.Grass, { ry = turn, round = true, ghost = true })
			add(w * 0.86, h * 0.045, w * 0.2, 0, y + h * 0.032, 0, rgb(206, 214, 230), M.Snow, { ry = turn, round = true, ghost = true })
		end
		add(w * 0.62, h * 0.19, w * 0.62, 0, y + h * 0.05, 0, green, M.Grass, { round = true, ghost = true })
	end
end

-- Un arbre mort : un tronc tordu qui se divise, et se divise encore
local function deadTree(add, random)
	local bark = rgb(38, 32, 30)
	local function grow(from, direction, length, thick, depth)
		local to = from + direction * length
		Kit.tube(add, from, to, thick, bark, M.Wood)
		if depth == 0 then
			return
		end
		add(thick, thick, thick, to.X, to.Y, to.Z, bark, M.Wood, { round = true, ghost = true })
		for _ = 1, if depth == 3 then 3 else 2 do
			local bend = Vector3.new(random:NextNumber(-1, 1), random:NextNumber(0.1, 0.9), random:NextNumber(-1, 1))
			grow(to, (direction * 0.7 + bend).Unit, length * random:NextNumber(0.55, 0.8), thick * 0.58, depth - 1)
		end
	end
	grow(Vector3.zero, Vector3.new(random:NextNumber(-0.12, 0.12), 1, random:NextNumber(-0.12, 0.12)).Unit, random:NextNumber(7, 11), 1.4, 3)
end

local function graveOrTree(add, random)
	if random:NextNumber() < 0.4 then
		deadTree(add, random)
		return
	end
	local stone, dark = rgb(92, 96, 100), rgb(48, 50, 54)
	local tilt = Kit.sub(add, 0, 0, 0, 0, 0, random:NextNumber(-9, 9))
	if random:NextNumber() < 0.35 then -- une croix
		tilt(0.8, 6, 0.7, 0, 3.6, 0, stone, M.Slate)
		tilt(3, 0.8, 0.7, 0, 4.9, 0, stone, M.Slate)
		tilt(1.7, 1.7, 0.3, 0, 4.9, 0, stone, M.Slate, { round = true })
	else -- une stèle au sommet arrondi
		tilt(3, 3.4, 0.8, 0, 2.3, 0, stone, M.Slate)
		tilt(0.8, 3, 3, 0, 4, 0, stone, M.Slate, { shape = Enum.PartType.Cylinder, ry = 90 })
		for i = 0, 2 do
			tilt(1.7 - i * 0.4, 0.12, 0.1, 0, 3.2 - i * 0.45, -0.4, dark, M.Slate)
		end
	end
	Kit.soft(add, 3.8, 0.8, 1.8, 0, 0.8, 0, stone, M.Slate, 0.2)
	add(3.4, 0.9, 5.6, 0, 0.9, -3.8, rgb(48, 44, 38), M.Ground, { round = true, ghost = true }) -- la terre bombée
end

local TILE, LINO = rgb(150, 158, 156), rgb(122, 132, 120)
local PLANK, OLD = rgb(96, 66, 46), rgb(78, 54, 40)

-- Quelle photo va sur quelle surface, selon son matériau (les noms sont dans default.project.json)
local WALLS = { WoodPlanks = "Wallpaper", Plaster = "Peeling", Cobblestone = "Brick", Concrete = "BareWall", Marble = "WallTiles" }
local FLOORS = { WoodPlanks = "OldPlanks", Marble = "Checker", Concrete = "WornTiles", Slate = "Slabs" }
local ROOFS = { WoodPlanks = "DarkPlanks", Concrete = "Concrete" }
local CARPET = { Fabric = "Carpet" }
local HOSPITAL_WALLS = { Plaster = "Cracked", Marble = "WallTiles" }
local HOSPITAL_FLOORS = { Marble = "FloorTiles", Concrete = "WornTiles" }

return {
	surfaces = {
		Wall = WALLS, WallLow = WALLS, WallHigh = WALLS, Lintel = WALLS, SecretPanel = WALLS, Pillar = WALLS,
		Floor = FLOORS, Step = FLOORS, Rug = CARPET, RugBorder = CARPET,
		Roof = ROOFS, AnnexRoof = ROOFS, BasementCeiling = ROOFS,
	},
	cabin = {
		looks = {},
		basement = {
			keys = { "cellar", "crypt" }, wall = rgb(74, 68, 64), wallMaterial = M.Cobblestone, ceiling = rgb(44, 36, 32),
			floor = rgb(66, 58, 52), floorMaterial = M.Slate,
			props = { { "storage", nil, "bench", "storage" }, { "bookshelf", nil, "bookshelf", nil } },
		},
		beams = true,
		canvas = rgb(112, 92, 62), curtain = rgb(84, 26, 30),
		wall = rgb(98, 68, 48), wallMaterial = M.WoodPlanks,
		trim = rgb(50, 35, 28), trimMaterial = M.Wood,
		ceiling = rgb(60, 43, 34), ceilingMaterial = M.WoodPlanks,
		cabinet = rgb(70, 46, 34), cabinetMaterial = M.Wood,
		lamp = rgb(255, 190, 120), lampSize = Vector3.new(1.8, 0.7, 1.8),
		moon = rgb(120, 156, 224), practical = rgb(255, 150, 62),
		ambient = rgb(46, 43, 54), outdoor = rgb(30, 34, 52),
		fog = 0.2, fogColor = rgb(46, 52, 70), tint = rgb(255, 246, 236),
		ground = rgb(225, 232, 245), groundMaterial = M.Snow,
		scenery = pine,
		near = { Height = 14, Drops = { Texture = SPARK, Rate = 75, Lifetime = NumberRange.new(2.2, 3.2), Speed = NumberRange.new(4, 6.5), Size = NumberSequence.new(0.34), SpreadAngle = Vector2.new(14, 14), Acceleration = Vector3.new(1.6, 0, 1.2) } },
		weather = { Texture = SPARK, Rate = 80, Lifetime = NumberRange.new(5), Speed = NumberRange.new(6, 10), Size = NumberSequence.new(0.35), Acceleration = Vector3.new(3, 0, 1) },
		rooms = {
			room("library", PLANK, M.WoodPlanks, { "bookshelf", "piano", "sofa" }, rgb(44, 62, 50)),
			room("living", PLANK, M.WoodPlanks, { "fireplace", "sofa", "bookshelf" }, rgb(104, 30, 34)),
			room("kitchen", TILE, M.Marble, { "kitchen", "fridge", "dining" }),
			room("bedroom", OLD, M.WoodPlanks, { "bed", "bookshelf", "fireplace" }, rgb(52, 60, 96)),
			room("hall", PLANK, M.WoodPlanks, { "trophies", "piano", "dining" }, rgb(104, 30, 34)),
			room("bathroom", TILE, M.Marble, { "bath", "washbasin", "storage" }),
			room("nursery", OLD, M.WoodPlanks, { "nursery", "bed", "storage" }, rgb(96, 84, 60)),
			room("trophy", OLD, M.WoodPlanks, { "trophies", "trophies", "sofa" }, rgb(84, 60, 44)),
			room("workshop", rgb(92, 92, 94), M.Concrete, { "generator", "bench", "storage" }),
		},
	},
	school = {
		looks = {},
		basement = {
			keys = { "archives", "shelter" }, wall = rgb(92, 98, 94), wallMaterial = M.Concrete, ceiling = rgb(62, 66, 66),
			floor = rgb(78, 82, 80), floorMaterial = M.Concrete,
			props = { { "bookshelf", nil, "lockers", "storage" }, { "lockers", nil, "gym", nil } },
		},
		canvas = rgb(150, 148, 126), curtain = rgb(74, 88, 80),
		wall = rgb(126, 134, 116), wallMaterial = M.Plaster,
		trim = rgb(58, 76, 72), trimMaterial = M.Wood,
		ceiling = rgb(120, 122, 118), ceilingMaterial = M.Concrete,
		cabinet = rgb(66, 88, 96), cabinetMaterial = M.Metal,
		lamp = rgb(214, 232, 255), lampSize = Vector3.new(6, 0.35, 1.2),
		moon = rgb(128, 164, 206), practical = rgb(60, 220, 120),
		ambient = rgb(40, 45, 52), outdoor = rgb(26, 32, 44),
		fog = 0.22, fogColor = rgb(38, 46, 54), tint = rgb(238, 250, 244),
		ground = rgb(52, 58, 48), groundMaterial = M.Grass,
		scenery = deadTree,
		near = { Height = 20, Drops = { Texture = SPARK, Rate = 170, Lifetime = NumberRange.new(0.45), Speed = NumberRange.new(44, 54), Size = NumberSequence.new(0.42), Squash = NumberSequence.new(3), Transparency = NumberSequence.new(0.35) } },
		weather = { Texture = SPARK, Rate = 160, Lifetime = NumberRange.new(1.2), Speed = NumberRange.new(45, 55), Size = NumberSequence.new(0.18), Squash = NumberSequence.new(3) },
		rooms = {
			room("classroom", LINO, M.Concrete, { "blackboard", "desks", "desks" }),
			room("lab", TILE, M.Marble, { "lab", "lab", "pharmacy" }),
			room("library", PLANK, M.WoodPlanks, { "bookshelf", "bookshelf", "dining" }, rgb(96, 34, 34)),
			room("cafeteria", TILE, M.Marble, { "dining", "dining", "kitchen" }),
			room("lockers", LINO, M.Concrete, { "lockers", "lockers", "lockers" }),
			room("music", PLANK, M.WoodPlanks, { "piano", "bookshelf", "desks" }, rgb(60, 40, 80)),
			room("gym", rgb(160, 112, 66), M.WoodPlanks, { "gym", "gym", "lockers" }),
			room("bathroom", TILE, M.Marble, { "washbasin", "washbasin", "storage" }),
			room("boiler", rgb(76, 76, 80), M.Concrete, { "generator", "boiler", "storage" }),
		},
	},
	hospital = {
		looks = {
			Wall = HOSPITAL_WALLS, WallLow = HOSPITAL_WALLS, WallHigh = HOSPITAL_WALLS, Lintel = HOSPITAL_WALLS, SecretPanel = HOSPITAL_WALLS, Pillar = HOSPITAL_WALLS,
			Floor = HOSPITAL_FLOORS, Step = HOSPITAL_FLOORS,
		},
		basement = {
			keys = { "laundry", "isolation" }, wall = rgb(112, 124, 120), wallMaterial = M.Marble, ceiling = rgb(70, 78, 78),
			floor = rgb(84, 92, 90), floorMaterial = M.Concrete,
			props = { { "boiler", nil, "washbasin", "storage" }, { "morgue", nil, "ward", nil } },
		},
		canvas = rgb(158, 172, 168), curtain = rgb(150, 158, 148),
		wall = rgb(140, 154, 150), wallMaterial = M.Plaster,
		trim = rgb(74, 108, 108), trimMaterial = M.Metal,
		ceiling = rgb(116, 122, 122), ceilingMaterial = M.Concrete,
		cabinet = rgb(140, 148, 150), cabinetMaterial = M.Metal,
		lamp = rgb(196, 226, 235), lampSize = Vector3.new(6, 0.35, 1.2),
		moon = rgb(120, 186, 196), practical = rgb(255, 52, 40),
		ambient = rgb(36, 44, 46), outdoor = rgb(24, 32, 36),
		fog = 0.26, fogColor = rgb(36, 46, 46), tint = rgb(228, 250, 248),
		ground = rgb(62, 64, 58), groundMaterial = M.Ground,
		scenery = graveOrTree,
		near = { Height = 9, Drops = { Texture = SMOKE, Rate = 7, Lifetime = NumberRange.new(5, 7), Speed = NumberRange.new(0.5, 1.4), Size = NumberSequence.new(5, 10), Transparency = NumberSequence.new(0.7, 1), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-10, 10) } },
		weather = { Texture = SMOKE, Rate = 10, Lifetime = NumberRange.new(9), Speed = NumberRange.new(3), Size = NumberSequence.new(14), Transparency = NumberSequence.new(0.88) },
		rooms = {
			room("ward", TILE, M.Marble, { "ward", "ward", "wheelchair" }),
			room("surgery", TILE, M.Marble, { "surgery", "pharmacy", "washbasin" }),
			room("morgue", rgb(96, 104, 108), M.Concrete, { "morgue", "morgue", "surgery" }),
			room("xray", LINO, M.Concrete, { "xray", "ward", "lab" }),
			room("reception", TILE, M.Marble, { "reception", "wheelchair", "sofa" }),
			room("pharmacy", TILE, M.Marble, { "pharmacy", "pharmacy", "lab" }),
			room("nursery", LINO, M.Concrete, { "nursery", "nursery", "ward" }),
			room("lockers", LINO, M.Concrete, { "lockers", "washbasin", "wheelchair" }),
			room("boiler", rgb(76, 76, 80), M.Concrete, { "generator", "boiler", "storage" }),
		},
	},
}
