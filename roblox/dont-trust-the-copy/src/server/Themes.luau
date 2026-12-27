-- Les trois maps : 9 pièces chacune, lues ligne par ligne (3 x 3).
local M = Enum.Material
local rgb = Color3.fromRGB

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local function room(key, floor, material, props, rug)
	return { key = key, floor = floor, material = material, props = props, rug = rug }
end

local function pine(add, random)
	local h = random:NextNumber(16, 30)
	add(1.8, h, 1.8, 0, h / 2, 0, rgb(46, 34, 28), M.Wood)
	for level = 0, 4 do
		local w = 12 - level * 2.2
		add(w, 2.4, w, 0, h * 0.35 + level * h * 0.15, 0, rgb(30 + level * 6, 50 + level * 8, 44 + level * 8), M.Grass, { ry = level * 24, ghost = true })
		add(w * 0.8, 0.5, w * 0.8, 0, h * 0.35 + level * h * 0.15 + 1.4, 0, rgb(214, 222, 236), M.Snow, { ry = level * 24, ghost = true })
	end
end

local function deadTree(add, random)
	local h = random:NextNumber(14, 24)
	local bark = rgb(38, 32, 30)
	add(1.6, h, 1.6, 0, h / 2, 0, bark, M.Wood, { rz = random:NextNumber(-6, 6) })
	for i = 0, 5 do
		local side = if i % 2 == 0 then 1 else -1
		add(0.6, random:NextNumber(5, 9), 0.6, side * 2.4, h * 0.5 + i * h * 0.09, 0, bark, M.Wood, { rz = side * -48, ry = i * 50, ghost = true })
	end
end

local function graveOrTree(add, random)
	if random:NextNumber() < 0.45 then
		deadTree(add, random)
		return
	end
	local stone = rgb(92, 96, 100)
	add(3, 4, 0.8, 0, 2.4, 0, stone, M.Slate, { rz = random:NextNumber(-9, 9) })
	add(3.6, 0.8, 1.6, 0, 0.9, 0, stone, M.Slate)
	add(0.3, 1.6, 0.1, 0, 3, -0.45, rgb(50, 52, 56), M.Slate)
	add(1.1, 0.3, 0.1, 0, 3.3, -0.45, rgb(50, 52, 56), M.Slate)
end

local TILE, LINO = rgb(150, 158, 156), rgb(122, 132, 120)
local PLANK, OLD = rgb(96, 66, 46), rgb(78, 54, 40)

return {
	cabin = {
		basement = {
			keys = { "cellar", "crypt" }, wall = rgb(74, 68, 64), wallMaterial = M.Cobblestone, ceiling = rgb(44, 36, 32),
			floor = rgb(66, 58, 52), floorMaterial = M.Slate,
			props = { { "storage", nil, "bench", "storage" }, { "bookshelf", nil, "bookshelf", nil } },
		},
		beams = true,
		canvas = rgb(112, 92, 62),
		wall = rgb(98, 68, 48), wallMaterial = M.WoodPlanks,
		trim = rgb(50, 35, 28), trimMaterial = M.Wood,
		ceiling = rgb(60, 43, 34), ceilingMaterial = M.WoodPlanks,
		cabinet = rgb(70, 46, 34), cabinetMaterial = M.Wood,
		lamp = rgb(255, 190, 120), lampSize = Vector3.new(1.8, 0.7, 1.8),
		moon = rgb(120, 156, 224), practical = rgb(255, 150, 62),
		ambient = rgb(34, 32, 42), outdoor = rgb(30, 34, 52),
		fog = 0.4, fogColor = rgb(150, 160, 190), tint = rgb(255, 246, 236),
		ground = rgb(225, 232, 245), groundMaterial = M.Snow,
		scenery = pine,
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
		basement = {
			keys = { "archives", "shelter" }, wall = rgb(92, 98, 94), wallMaterial = M.Concrete, ceiling = rgb(62, 66, 66),
			floor = rgb(78, 82, 80), floorMaterial = M.Concrete,
			props = { { "bookshelf", nil, "lockers", "storage" }, { "lockers", nil, "gym", nil } },
		},
		canvas = rgb(150, 148, 126),
		wall = rgb(126, 134, 116), wallMaterial = M.Plaster,
		trim = rgb(58, 76, 72), trimMaterial = M.Wood,
		ceiling = rgb(120, 122, 118), ceilingMaterial = M.Concrete,
		cabinet = rgb(66, 88, 96), cabinetMaterial = M.Metal,
		lamp = rgb(214, 232, 255), lampSize = Vector3.new(6, 0.35, 1.2),
		moon = rgb(128, 164, 206), practical = rgb(60, 220, 120),
		ambient = rgb(28, 32, 38), outdoor = rgb(26, 32, 44),
		fog = 0.45, fogColor = rgb(120, 134, 150), tint = rgb(238, 250, 244),
		ground = rgb(52, 58, 48), groundMaterial = M.Grass,
		scenery = deadTree,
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
		basement = {
			keys = { "laundry", "isolation" }, wall = rgb(112, 124, 120), wallMaterial = M.Marble, ceiling = rgb(70, 78, 78),
			floor = rgb(84, 92, 90), floorMaterial = M.Concrete,
			props = { { "boiler", nil, "washbasin", "storage" }, { "morgue", nil, "ward", nil } },
		},
		canvas = rgb(158, 172, 168),
		wall = rgb(140, 154, 150), wallMaterial = M.Plaster,
		trim = rgb(74, 108, 108), trimMaterial = M.Metal,
		ceiling = rgb(116, 122, 122), ceilingMaterial = M.Concrete,
		cabinet = rgb(140, 148, 150), cabinetMaterial = M.Metal,
		lamp = rgb(196, 226, 235), lampSize = Vector3.new(6, 0.35, 1.2),
		moon = rgb(120, 186, 196), practical = rgb(255, 52, 40),
		ambient = rgb(24, 30, 32), outdoor = rgb(24, 32, 36),
		fog = 0.55, fogColor = rgb(118, 138, 138), tint = rgb(228, 250, 248),
		ground = rgb(62, 64, 58), groundMaterial = M.Ground,
		scenery = graveOrTree,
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
