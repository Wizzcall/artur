--[[
	Tests automatisés de la logique du jeu (hors Roblox Studio).
	Lancement depuis le dossier ultimate-ragdoll-football :
	    cargo run --release --manifest-path tools/luau-test-runner/Cargo.toml -- tests/run_tests.luau

	Les modules testés sont les VRAIS fichiers de src/ : seules les classes Roblox qu'ils utilisent
	(Color3, Vector3, Enum, Random...) sont simulées ici.
	Ce qui est couvert : validation des attributs, tenues, paramètres ; courbe d'XP et niveaux ;
	rangs, saisons et passage de saison ; récompenses de niveau ; boutique et sélection du jour ;
	cohérence modes / stades / météos / tailles de terrain.
	Ce qui ne l'est pas (nécessite Studio) : physique, ragdoll, interface, DataStore, réseau.
]]

local G = getfenv(0)

---------------------------------------------------------------- Simulations Roblox

local Color3 = {}
Color3.__index = Color3
function Color3.new(r, g, b)
	return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, Color3)
end
function Color3.fromRGB(r, g, b)
	return Color3.new(r / 255, g / 255, b / 255)
end
function Color3:Lerp(other, t)
	return Color3.new(self.R + (other.R - self.R) * t, self.G + (other.G - self.G) * t, self.B + (other.B - self.B) * t)
end

local Vector3 = {}
Vector3.__index = Vector3
function Vector3.new(x, y, z)
	return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, Vector3)
end
Vector3.__add = function(a, b)
	return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end
Vector3.__sub = function(a, b)
	return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end
Vector3.__mul = function(a, b)
	if type(a) == "number" then
		a, b = b, a
	end
	return Vector3.new(a.X * b, a.Y * b, a.Z * b)
end
Vector3.zero = Vector3.new(0, 0, 0)
Vector3.one = Vector3.new(1, 1, 1)
Vector3.xAxis = Vector3.new(1, 0, 0)
Vector3.yAxis = Vector3.new(0, 1, 0)

local function opaque(kind)
	return {
		new = function(...)
			return { __kind = kind, args = { ... } }
		end,
	}
end

local RandomMock = {}
RandomMock.__index = RandomMock
function RandomMock.new(seed)
	return setmetatable({ state = (seed or os.time()) % 2147483647 + 1 }, RandomMock)
end
function RandomMock:_next()
	self.state = (self.state * 48271) % 2147483647
	return self.state / 2147483647
end
function RandomMock:NextNumber(min, max)
	min, max = min or 0, max or 1
	return min + (max - min) * self:_next()
end
function RandomMock:NextInteger(a, b)
	return a + math.floor(self:_next() * (b - a + 1))
end

local EnumMock = setmetatable({}, {
	__index = function(_, enumName)
		return setmetatable({}, {
			__index = function(_, item)
				return enumName .. "." .. item
			end,
		})
	end,
})

local fakeTime = nil
local osProxy = setmetatable({
	time = function()
		return fakeTime or os.time()
	end,
}, { __index = os })

local modulePaths = {}
for _, name in
	{
		"Config",
		"Remotes",
		"StatsDefinitions",
		"ProgressionDefinitions",
		"CustomizationDefinitions",
		"NationData",
		"SkillDefinitions",
		"HairDefinitions",
		"TrainingDefinitions",
		"ModeDefinitions",
		"StadiumDefinitions",
		"LightingLooks",
		"SceneDefinitions",
		"FoulDefinitions",
		"CareerDefinitions",
		"MomentDefinitions",
		"SeasonDefinitions",
		"ClubDefinitions",
	}
do
	modulePaths[name] = "src/ReplicatedStorage/Modules/" .. name .. ".luau"
end

local cache = {}
local requireModule
local ReplicatedStorageMock = {
	Modules = setmetatable({}, {
		__index = function(_, name)
			return { __modulePath = modulePaths[name] or error("module inconnu : " .. tostring(name)) }
		end,
	}),
}
local gameMock = {
	GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return ReplicatedStorageMock
		elseif name == "RunService" then
			return {
				IsServer = function()
					return true
				end,
				IsStudio = function()
					return false
				end,
				IsClient = function()
					return false
				end,
			}
		end
		return setmetatable({}, {
			__index = function()
				return function() end
			end,
		})
	end,
}

local globalsForModules = {
	Color3 = Color3,
	Vector3 = Vector3,
	Vector2 = opaque("Vector2"),
	ColorSequence = opaque("ColorSequence"),
	ColorSequenceKeypoint = opaque("ColorSequenceKeypoint"),
	NumberSequence = opaque("NumberSequence"),
	NumberSequenceKeypoint = opaque("NumberSequenceKeypoint"),
	NumberRange = opaque("NumberRange"),
	PhysicalProperties = opaque("PhysicalProperties"),
	BrickColor = opaque("BrickColor"),
	Random = RandomMock,
	Enum = EnumMock,
	game = gameMock,
	os = osProxy,
}

function requireModule(ref)
	local path = ref.__modulePath
	if cache[path] == nil then
		local env = setmetatable({ script = { Parent = ReplicatedStorageMock.Modules }, require = requireModule }, {
			__index = function(_, key)
				local value = globalsForModules[key]
				if value ~= nil then
					return value
				end
				return G[key]
			end,
		})
		cache[path] = __load(__readfile(path), path, env)()
	end
	return cache[path]
end

local function load(name)
	return requireModule({ __modulePath = modulePaths[name] or name })
end

---------------------------------------------------------------- Mini framework

local passed, failed = 0, 0
local currentGroup = ""

local function group(name)
	currentGroup = name
	print("\n== " .. name)
end

local function test(name, fn)
	local ok, err = pcall(fn)
	if ok then
		passed += 1
		print("  ✓ " .. name)
	else
		failed += 1
		print("  ✗ " .. name .. "\n      → " .. tostring(err))
	end
end

local function expect(condition, message)
	if not condition then
		error(message or "condition fausse", 2)
	end
end

local function eq(actual, expected, message)
	if actual ~= expected then
		error(string.format("%s : attendu %s, obtenu %s", message or "valeur", tostring(expected), tostring(actual)), 2)
	end
end

local function count(t)
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

---------------------------------------------------------------- Chargement

local Config, Stats, Progression, Custom, Modes, Stadiums, Looks, Scenes, Remotes

group("Chargement des modules")
test("Config", function()
	Config = load("Config")
	expect(Config.Field.Length > 0)
end)
test("StatsDefinitions", function()
	Stats = load("StatsDefinitions")
end)
test("ProgressionDefinitions", function()
	Progression = load("ProgressionDefinitions")
end)
test("CustomizationDefinitions", function()
	Custom = load("CustomizationDefinitions")
end)
test("ModeDefinitions", function()
	Modes = load("ModeDefinitions")
end)
local Training = load("TrainingDefinitions")
local Hair = load("HairDefinitions")
test("StadiumDefinitions", function()
	Stadiums = load("StadiumDefinitions")
	Looks = load("LightingLooks")
	Scenes = load("SceneDefinitions")
end)
test("Remotes (côté serveur : création des RemoteEvents simulée)", function()
	-- Remotes crée des instances : on vérifie seulement la liste des noms dans le source
	local source = __readfile(modulePaths.Remotes)
	for _, name in
		{
			"KickBall",
			"SetSprint",
			"BodyAction",
			"MatchNotify",
			"ProfileSync",
			"SaveBuild",
			"QueueJoin",
			"EquipItem",
			"BuyItem",
			"DebugEnvironment",
		}
	do
		expect(string.find(source, '"' .. name .. '"', 1, true), "RemoteEvent manquant : " .. name)
	end
	Remotes = true
end)

if not (Config and Stats and Progression and Custom and Modes and Stadiums) then
	print("\nArrêt : un module n'a pas pu être chargé.")
	return
end

---------------------------------------------------------------- Attributs

group("Attributs (StatsDefinitions)")
test("chaque profil type totalise le budget et respecte les bornes", function()
	for _, preset in Stats.Presets do
		eq(Stats.total(preset.values), Stats.Budget, preset.name .. " total")
		for id, value in preset.values do
			expect(value >= Stats.MinValue and value <= Stats.MaxValue, preset.name .. "." .. id .. " hors bornes")
		end
		local ok = Stats.validate(preset.values)
		expect(ok, preset.name .. " refusé par validate")
	end
end)
test("validate refuse un budget dépassé", function()
	local attrs = Stats.defaultAttributes()
	attrs.Speed = 71
	expect(not Stats.validate(attrs))
end)
test("validate refuse un attribut manquant, inconnu, décimal, hors bornes, NaN", function()
	local base = Stats.defaultAttributes()
	local missing = table.clone(base)
	missing.Speed = nil
	expect(not Stats.validate(missing), "manquant")
	local unknown = table.clone(base)
	unknown.Hack = 70
	expect(not Stats.validate(unknown), "inconnu")
	local decimal = table.clone(base)
	decimal.Speed = 69.5
	expect(not Stats.validate(decimal), "décimal")
	local low = table.clone(base)
	low.Speed = 39
	low.Power = 101
	expect(not Stats.validate(low), "hors bornes")
	local nan = table.clone(base)
	nan.Speed = 0 / 0
	expect(not Stats.validate(nan), "NaN")
	expect(not Stats.validate("texte"), "pas une table")
end)
test("scale : 40 → bas, 99 → haut", function()
	local attrs = Stats.defaultAttributes()
	attrs.Speed = 40
	eq(Stats.scale(attrs, "Speed", 0.9, 1.1), 0.9, "à 40")
	attrs.Speed = 99
	expect(math.abs(Stats.scale(attrs, "Speed", 0.9, 1.1) - 1.1) < 1e-9, "à 99")
end)

test("effets : neutres à 70, meilleurs à 99, moins bons à 40", function()
	for name, effect in Stats.Effects do
		expect(Stats.ById[effect[1]], name .. " : attribut inconnu")
		local gain = effect[3] > effect[2] and 1 or -1
		local function at(value)
			return Stats.effect({ [effect[1]] = value }, name) * gain
		end
		expect(at(40) < at(70) and at(70) < at(99), name)
		if math.max(effect[2], effect[3]) < 2 then
			expect(math.abs(at(70) * gain - 1) < 0.07, name .. " pas neutre à 70")
		end
	end
	for _, def in Stats.Attributes do
		expect(#Stats.describeEffect(Stats.defaultAttributes(), def.id) > 0, def.id)
	end
end)
test("carte de joueur : note, poste et six notes", function()
	local function card(name)
		return Stats.card(Stats.PresetByName[name].values)
	end
	eq(card("Équilibré").overall, 70, "tout à 70")
	eq(card("Équilibré").position, "MILIEU")
	eq(card("Buteur").position, "BUTEUR")
	eq(card("Défenseur").position, "DÉFENSEUR")
	eq(card("Gardien").position, "GARDIEN")
	eq(card("Gardien").ratings[1].label, "RÉF")
	eq(Stats.card(Stats.defaultAttributes(), true).position, "GARDIEN", "poste imposé")
	for _, preset in Stats.Presets do
		local c = Stats.card(preset.values)
		eq(#c.ratings, 6)
		expect(c.overall >= 70 and c.overall <= 99, preset.name .. " " .. c.overall)
	end
end)

---------------------------------------------------------------- Niveaux

group("Niveaux et XP")
test("xpToNext croissant et infini au niveau 100", function()
	for level = 1, 98 do
		expect(Stats.xpToNext(level + 1) >= Stats.xpToNext(level), "niveau " .. level)
	end
	eq(Stats.xpToNext(100), math.huge, "niveau 100")
end)
test("levelFromTotalXP est cohérent avec la courbe", function()
	local total = 0
	for level = 1, 99 do
		eq(Stats.levelFromTotalXP(total), level, "début du niveau " .. level)
		total += Stats.xpToNext(level)
	end
	eq(Stats.levelFromTotalXP(total), 100, "niveau 100")
	eq(Stats.levelFromTotalXP(total * 10), 100, "plafond")
end)
test("le niveau 10 s'atteint en moins de 20 matchs moyens (accroche)", function()
	local total = 0
	for level = 1, 9 do
		total += Stats.xpToNext(level)
	end
	expect(total / 110 < 20, "XP pour le niveau 10 : " .. total)
end)

---------------------------------------------------------------- Rangs et saisons

group("Rangs et saisons (ProgressionDefinitions)")
test("seuils de rang strictement croissants", function()
	for i = 2, #Progression.Ranks do
		expect(Progression.Ranks[i].minMMR > Progression.Ranks[i - 1].minMMR, Progression.Ranks[i].name)
	end
end)
test("frontières de rang", function()
	eq(Progression.getRank(1000, 10).name, "Argent II", "1000")
	eq(Progression.getRank(999, 10).name, "Argent III", "999")
	eq(Progression.getRank(1400, 10).name, "Platine II", "1400 (Pro League)")
	eq(Progression.getRank(5000, 10).name, "Légende", "5000")
	eq(Progression.getRank(1500, 9).name, "Non classé", "placement non terminé")
	eq(Progression.getNextRank(Progression.getRank(1850, 10)), nil, "pas de rang au-dessus de Légende")
end)
test("saison 1 = 1er décembre 2026 00:00 UTC, puis toutes les 8 semaines", function()
	eq(Progression.SeasonEpoch, 1796083200, "époque")
	eq(Progression.getSeason(Progression.SeasonEpoch), 1, "début")
	eq(Progression.getSeason(Progression.SeasonEpoch + 56 * 86400 - 1), 1, "dernière seconde")
	eq(Progression.getSeason(Progression.SeasonEpoch + 56 * 86400), 2, "saison 2")
	eq(Progression.getSeason(0), 1, "avant l'époque")
end)
test("titre saisonnier décrit", function()
	eq(Progression.describe("Titles", "S3_Or"), "Or · Saison 3", "titre")
	expect(Progression.isValidItem("Titles", "S1_Légende"))
	expect(not Progression.isValidItem("Titles", "HackTitle"))
end)

---------------------------------------------------------------- Récompenses

group("Récompenses de niveau")
local function freshProfile()
	return {
		Level = 1,
		RewardedLevel = 1,
		Credits = 0,
		Inventory = {
			Titles = { Debutant = true },
			Trails = { Classic = true },
			Nameplates = { White = true },
			Celebrations = { Glissade = true },
		},
	}
end
test("tous les objets des paliers existent dans le catalogue", function()
	for _, level in Progression.getMilestoneLevels() do
		for _, item in Progression.getLevelReward(level).items do
			expect(Progression.Catalog[item[1]][item[2]], string.format("N%d : %s/%s", level, item[1], item[2]))
		end
	end
end)
test("niveau 1 → 100 : 7 950 pièces et tous les objets, une seule fois", function()
	local data = freshProfile()
	data.Level = 100
	local granted = Progression.grantLevelRewards(data)
	eq(data.Credits, 7950, "pièces")
	eq(data.RewardedLevel, 100, "RewardedLevel")
	expect(#granted >= 25, "objets donnés : " .. #granted)
	-- Idempotent : rien de plus au 2e appel
	local again = Progression.grantLevelRewards(data)
	eq(#again, 0, "2e appel")
	eq(data.Credits, 7950, "pièces après 2e appel")
end)
test("célébrations débloquées aux bons niveaux", function()
	local data = freshProfile()
	data.Level = 17
	Progression.grantLevelRewards(data)
	expect(Progression.owns(data, "Celebrations", "Salto"), "Salto au N5")
	expect(not Progression.owns(data, "Celebrations", "Plongeon"), "Plongeon pas avant N18")
end)

---------------------------------------------------------------- Passage de saison

group("Passage de saison (RankingManager.ensureSeason)")
local RankingManager = requireModule({ __modulePath = "src/ServerScriptService/RankingManager.luau" })
test("premier rattachement : aucune archive", function()
	fakeTime = Progression.SeasonEpoch + 3600
	local data = freshProfile()
	data.Ranked = { MMR = 1000, Matches = 0, Season = 0 }
	eq(RankingManager.ensureSeason(data), nil, "récompense")
	eq(data.Ranked.Season, 1, "saison")
	eq(#data.SeasonHistory, 0, "historique")
end)
test("nouvelle saison : archive, réinitialisation douce, titre + pièces", function()
	fakeTime = Progression.SeasonEpoch + 3600
	local data = freshProfile()
	data.Ranked = { MMR = 1400, Peak = 1460, Matches = 25, Wins = 15, Losses = 8, Draws = 2, Season = 1 }
	fakeTime = Progression.SeasonEpoch + 57 * 86400 -- saison 2
	local reward = RankingManager.ensureSeason(data)
	expect(reward, "récompense attendue")
	eq(reward.rankName, "Platine I", "rang du pic 1460")
	eq(data.Ranked.MMR, 1200, "1400 → 1200")
	eq(data.Ranked.Matches, 0, "placement à refaire")
	eq(data.Ranked.Season, 2, "saison")
	eq(#data.SeasonHistory, 1, "archive")
	eq(data.Credits, Progression.SeasonCredits.Platine, "pièces")
	expect(Progression.owns(data, "Titles", "S1_Platine"), "titre saisonnier")
	eq(RankingManager.ensureSeason(data), nil, "idempotent")
end)
test("joueur non placé : archive sans récompense", function()
	fakeTime = Progression.SeasonEpoch + 57 * 86400
	local data = freshProfile()
	data.Ranked = { MMR = 1100, Peak = 1100, Matches = 4, Season = 1 }
	eq(RankingManager.ensureSeason(data), nil, "pas de récompense")
	eq(#data.SeasonHistory, 1, "archive quand même")
	eq(data.Credits, 0, "pièces")
	fakeTime = nil
end)

---------------------------------------------------------------- Personnalisation

group("Personnalisation et boutique (CustomizationDefinitions)")
local function freeOnly(category, itemId)
	return Custom.isFree(category, itemId)
end
test("chaque catégorie a au moins un objet gratuit (sauf accessoires et looks, facultatifs)", function()
	for _, category in Custom.Categories do
		if category.id ~= "Accessories" and category.id ~= "Looks" then
			local hasFree = false
			for _, item in Custom.Items[category.id] do
				hasFree = hasFree or item.price == 0
			end
			expect(hasFree, category.name)
		end
	end
end)
test("la tenue par défaut est valide pour un nouveau joueur", function()
	local ok, err = Custom.validateAppearance(Custom.DefaultAppearance, freeOnly)
	expect(ok, tostring(err))
end)
test("validateAppearance refuse objet non possédé, 4 accessoires, numéro invalide, objet inconnu", function()
	local a = table.clone(Custom.DefaultAppearance)
	a.Pattern = "Stripes"
	expect(not Custom.validateAppearance(a, freeOnly), "non possédé")
	local b = table.clone(Custom.DefaultAppearance)
	b.Accessories = { "Headband", "Captain", "Gloves", "Glasses" }
	expect(not Custom.validateAppearance(b, function()
		return true
	end), "4 accessoires")
	for _, number in { 0, 100, 7.5, 0 / 0, "10" } do
		local c = table.clone(Custom.DefaultAppearance)
		c.Number = number
		expect(not Custom.validateAppearance(c, freeOnly), "numéro " .. tostring(number))
	end
	local d = table.clone(Custom.DefaultAppearance)
	d.Shoes = "Diamond"
	expect(not Custom.validateAppearance(d, function()
		return true
	end), "inconnu")
end)
test("accessoires en double dédoublonnés", function()
	local a = table.clone(Custom.DefaultAppearance)
	a.Accessories = { "Headband", "Headband" }
	local ok, clean = Custom.validateAppearance(a, function()
		return true
	end)
	expect(ok)
	eq(#clean.Accessories, 1, "accessoires")
end)
test("sélection du jour : 4 objets distincts, identique pour un même jour, change le lendemain", function()
	local day = 20000 * 86400
	local first = Custom.getFeatured(day + 10)
	local second = Custom.getFeatured(day + 80000)
	eq(#first, 4, "taille")
	local seen = {}
	for index, entry in first do
		local key = entry.category .. "/" .. entry.itemId
		expect(not seen[key], "doublon " .. key)
		seen[key] = true
		eq(second[index].itemId, entry.itemId, "même jour")
	end
	local differs = false
	for offset = 1, 5 do
		local other = Custom.getFeatured(day + offset * 86400)
		for index, entry in other do
			differs = differs or entry.itemId ~= first[index].itemId
		end
	end
	expect(differs, "la sélection doit changer d'un jour à l'autre")
end)
test("prix : remise de 25 % sur la sélection du jour uniquement", function()
	local now = 20000 * 86400
	local featured = Custom.getFeatured(now)
	local entry = featured[1]
	local item = Custom.getItem(entry.category, entry.itemId)
	local price, discounted = Custom.getPrice(entry.category, entry.itemId, now)
	expect(discounted, "remisé")
	eq(price, math.floor(item.price * 0.75), "prix remisé")
	eq(Custom.getPrice("Shoes", "Black", now), 0, "objet gratuit")
	eq(Custom.getPrice("Shoes", "Inexistant", now), nil, "objet inconnu")
end)
test("paramètres : bornes appliquées, valeurs manquantes refusées", function()
	local settings = table.clone(Custom.DefaultSettings)
	settings.FieldOfView = 500
	settings.SfxVolume = -3
	local ok, clean = Custom.validateSettings(settings)
	expect(ok)
	eq(clean.FieldOfView, 90, "FOV borné")
	eq(clean.SfxVolume, 0, "volume borné")
	local missing = table.clone(Custom.DefaultSettings)
	missing.ShowHelp = nil
	expect(not Custom.validateSettings(missing), "manquant")
end)

---------------------------------------------------------------- Modes, stades, terrains

group("Modes, stades et terrains")
test("chaque mode a des stades existants, une taille de terrain valide et un minimum de joueurs", function()
	for _, id in Modes.Order do
		local mode = Modes.get(id)
		expect(mode, "mode " .. id)
		expect(Modes.FieldSizes[mode.field], id .. " : terrain " .. tostring(mode.field))
		expect(mode.stadiums and #mode.stadiums > 0, id .. " : aucun stade")
		for _, stadiumId in mode.stadiums do
			expect(Stadiums.get(stadiumId), id .. " : stade inconnu " .. stadiumId)
		end
		expect(mode.minPlayers >= 1, id .. " : minPlayers")
	end
end)
test("un stade différent pour chaque mode du jeu, plus grand que les stades simples", function()
	local seen = {}
	for _, id in { "QuickMatch", "Training", "TrainingCourse", "CareerMatch", "CareerMoments", "ClubLeague", "ClubCup" } do
		local mode = Modes.get(id)
		eq(#mode.stadiums, 1, id)
		local stadium = Stadiums.get(mode.stadiums[1])
		eq(stadium.style, "Architect", id .. " : style")
		expect(not seen[mode.stadiums[1]], id .. " : stade déjà pris")
		seen[mode.stadiums[1]] = true
	end
end)
test("entraînement : parcours valides et passages détectés", function()
	for id, preset in Training.Presets do
		expect(#preset.list <= Training.MaxObstacles, id .. " : trop d'obstacles")
		for _, item in preset.list do
			expect(Training.Obstacles[item[1]], id .. " : obstacle " .. item[1])
			expect(item[2] > 0 and item[2] < 180, id .. " : hors du terrain")
			expect(math.abs(item[3]) < 60, id .. " : hors du terrain")
		end
	end
	local gate, target = Training.Obstacles.Gate.goal, Training.Obstacles.Target.goal
	local function p(x, y, z)
		return { X = x, Y = y, Z = z }
	end
	expect(Training.crosses(gate, p(0, 1, -4), p(1, 1, 3), 1), "traverse la porte")
	expect(Training.crosses(gate, p(0, 1, 3), p(1, 1, -4), 1), "dans l'autre sens")
	expect(not Training.crosses(gate, p(6, 1, -4), p(6, 1, 3), 1), "à côté")
	expect(not Training.crosses(gate, p(0, 9, -4), p(0, 9, 3), 1), "au-dessus")
	expect(not Training.crosses(gate, p(0, 1, -4), p(0, 1, -2), 1), "devant")
	expect(Training.crosses(target, p(0, 4, -4), p(0, 4, -1.2), 1), "touche la cible")
	expect(not Training.crosses(target, p(0, 0.5, -30), p(0, 0.5, -20), 1), "loin de la cible")
end)
test("tout le monde commence chauve en tenue de base, les coiffures restent en boutique", function()
	eq(Custom.DefaultAppearance.Hairstyle, "Chauve", "coiffure")
	eq(Custom.DefaultAppearance.Outfit, "Nation", "tenue")
	eq(#Hair.build("Chauve"), 0, "aucun cheveu")
	eq(Hair.Hairstyles.Chauve.price, 0, "gratuit")
end)
test("menu : 5 contre 5 (10 joueurs maximum) et entraînement", function()
	eq(Modes.Menu[1], "QuickMatch", "premier mode")
	eq(Modes.get("QuickMatch").teamSize * 2, 10, "joueurs maximum")
	for _, id in Modes.Menu do
		expect(table.find(Modes.Order, id), id)
	end
end)
test("conditions d'accès Pro League", function()
	local pro = Modes.get("ProLeague")
	expect(not Modes.checkRequirements(pro, { Level = 30, MMR = 1200 }), "cote trop basse")
	expect(not Modes.checkRequirements(pro, { Level = 10, MMR = 1500 }), "niveau trop bas")
	expect(Modes.checkRequirements(pro, { Level = 20, MMR = 1400 }), "pile au seuil")
end)
test("les surfaces de réparation tiennent dans le plus petit terrain", function()
	local f = Config.Field
	for name, size in Modes.FieldSizes do
		expect(f.PenaltyAreaWidth / 2 < size.Width / 2, name .. " : largeur surface")
		expect(f.PenaltyAreaDepth < size.Length / 2 - f.CenterCircleRadius, name .. " : profondeur surface")
		expect(f.GoalWidth < f.GoalAreaWidth, name .. " : but plus large que la surface de but")
	end
end)
test("chaque stade a une heure ; le hasard donne toutes les météos", function()
	for _, id in Stadiums.Order do
		local stadium = Stadiums.get(id)
		expect(stadium.clock or stadium.dynamic, id .. " : heure")
	end
	local rng, seen = RandomMock.new(1), {}
	for _ = 1, 400 do
		seen[Stadiums.rollWeather(rng)] = true
	end
	for _, id in Stadiums.WeatherOrder do
		expect(Stadiums.Weathers[id] and seen[id], id .. " jamais tirée")
	end
end)
test("météo demandée : choix valides et vote", function()
	local rng = RandomMock.new(1)
	expect(#Stadiums.weatherChoices() == 7 and Stadiums.weatherChoices()[1] == "Random", "sept choix")
	expect(Stadiums.isWeatherChoice("Random") and Stadiums.isWeatherChoice("Snow"), "valides")
	for _, bad in { "Tornado", 3, true, {} } do
		expect(not Stadiums.isWeatherChoice(bad), "refusé")
	end
	expect(not Stadiums.isWeatherChoice(nil), "vide refusé")
	expect(Stadiums.countVotes({}, rng) == nil, "aucun vote")
	expect(Stadiums.countVotes({ "Snow" }, rng) == "Snow", "un seul vote")
	expect(Stadiums.countVotes({ "Snow", "Storm", "Storm" }, rng) == "Storm", "majorité")
	local tie = {}
	for _ = 1, 60 do
		tie[Stadiums.countVotes({ "Snow", "Storm", "Rain", "Rain", "Snow" }, rng)] = true
	end
	expect(tie.Snow and tie.Rain and not tie.Storm, "égalité au sort")
end)
test("projecteurs : allumés la nuit et sous la pluie, éteints en plein jour", function()
	expect(Stadiums.lightsOn(21, "Clear"), "nuit")
	expect(Stadiums.lightsOn(14, "Rain"), "pluie")
	expect(not Stadiums.lightsOn(14, "Clear"), "jour")
end)
test("lumière : jamais de nuit, pelouse lisible partout, valeurs permises par Roblox", function()
	local function luma(c)
		return c.R * 0.3 + c.G * 0.59 + c.B * 0.11
	end
	for _, id in Stadiums.Order do
		expect(Looks.Stadiums[id], id .. " : ambiance")
		local stadium = Stadiums.get(id)
		for _, clock in stadium.clock and { stadium.clock } or { stadium.dynamic.start, stadium.dynamic.finish } do
			expect(clock >= 7 and clock <= 17.3, id .. " : il fait jour")
			for _, weather in Stadiums.WeatherOrder do
				local look, name = Looks.compute(id, weather, clock), id .. " " .. weather
				expect(luma(look.Lighting.OutdoorAmbient) >= 0.48, name .. " : ombres trop noires")
				expect(look.Lighting.Brightness >= 0.8 and look.Lighting.Brightness <= 3.2, name .. " : soleil")
				expect(look.Atmosphere.Density <= 0.5 and look.Atmosphere.Haze <= 10, name .. " : air")
				expect(look.Clouds.Cover <= 1 and look.Clouds.Density <= 1, name .. " : nuages")
			end
		end
		expect(luma(stadium.grass[1]) > luma(stadium.grass[2]) + 0.03, id .. " : bandes de tonte visibles")
	end
	expect(
		Looks.lampPower("Storm") > Looks.lampPower("Clear") and Looks.lampPower("Clear") > 0,
		"force des projecteurs"
	)
	expect(Looks.lampsOn("Volcano", "Clear", 16.9), "projecteurs du volcan")
	expect(not Looks.lampsOn("Academy", "Clear", 11), "éteints le matin")
end)
test("effet météo sur le ballon modéré (entre ×0,75 et ×1,3)", function()
	for id, weather in Stadiums.Weathers do
		expect(weather.drag >= 0.75 and weather.drag <= 1.3, id)
	end
end)

---------------------------------------------------------------- Fautes, gardiens, arbitrage

group("Fautes et arbitrage (FoulDefinitions)")
local Fouls = load("FoulDefinitions")
local FIELD = { centerX = 0, centerZ = 0, length = 220, width = 140, penaltyDepth = 36, penaltyWidth = 72 }
test("les 5 fautes sont définies", function()
	eq(#Fouls.Order, 5, "nombre de fautes")
	for _, id in Fouls.Order do
		expect(Fouls.Fouls[id] and Fouls.Fouls[id].name, id)
	end
	expect(not Fouls.isValidFoul("Hack"), "faute inconnue refusée")
	expect(not Fouls.isValidCard("Blue"), "carton inconnu refusé")
end)
test("cartons : selon la faute", function()
	local clean = { fouls = 0, yellows = 0 }
	eq(Fouls.decideCard({ type = "Tackle" }, clean), "None", "tacle sans ballon")
	eq(Fouls.decideCard({ type = "Tackle", fromBehind = true }, clean), "Yellow", "tacle par derrière")
	eq(Fouls.decideCard({ type = "Obstruction" }, clean), "Yellow", "obstruction du gardien")
	eq(Fouls.decideCard({ type = "Handball", preventsGoal = true }, clean), "Red", "main qui empêche un but")
	eq(Fouls.decideCard({ type = "Charge" }, clean), "None", "charge simple")
end)
test("cartons : cumul (3e faute = jaune, 2 jaunes = rouge, hors-jeu exclu du cumul)", function()
	eq(Fouls.decideCard({ type = "Charge" }, { fouls = 2, yellows = 0 }), "Yellow", "3e faute")
	eq(Fouls.decideCard({ type = "Offside" }, { fouls = 5, yellows = 0 }), "None", "hors-jeu")
	eq(Fouls.decideCard({ type = "Tackle", fromBehind = true }, { fouls = 1, yellows = 1 }), "Red", "2e jaune")
	eq(Fouls.escalate("Yellow", { yellows = 1 }), "Red", "carton forcé par l'arbitre")
	eq(Fouls.escalate("Yellow", { yellows = 0 }), "Yellow", "1er jaune")
end)
test("reprise : penalty dans sa propre surface, coup franc ailleurs", function()
	-- L'équipe à domicile attaque vers +X : sa surface est côté -X
	eq(Fouls.decideRestart("Tackle", -100, 0, 1, FIELD).kind, "Penalty", "tacle domicile dans sa surface")
	eq(Fouls.decideRestart("Tackle", -60, 0, 1, FIELD).kind, "FreeKick", "hors de la surface")
	eq(Fouls.decideRestart("Tackle", -100, 50, 1, FIELD).kind, "FreeKick", "à côté de la surface")
	eq(Fouls.decideRestart("Handball", 100, 10, -1, FIELD).kind, "Penalty", "main extérieur dans sa surface")
	eq(Fouls.decideRestart("Obstruction", 100, 0, 1, FIELD).kind, "FreeKick", "obstruction : toujours coup franc")
	eq(Fouls.decideRestart("Offside", -100, 0, 1, FIELD).kind, "FreeKick", "hors-jeu : jamais penalty")
end)
test("position de coup franc ramenée dans le terrain", function()
	local restart = Fouls.decideRestart("Charge", 200, 100, 1, FIELD)
	eq(restart.x, 107, "x")
	eq(restart.z, 68, "z")
end)
test("hors-jeu : avant-dernier défenseur, ballon, propre camp", function()
	local defenders = { 80, 40, 10 } -- gardien à 80, défenseurs à 40 et 10
	expect(Fouls.isOffsidePosition(50, 20, defenders, 110), "devant l'avant-dernier défenseur")
	expect(not Fouls.isOffsidePosition(30, 20, defenders, 110), "derrière l'avant-dernier défenseur")
	expect(not Fouls.isOffsidePosition(-5, -30, defenders, 110), "dans son propre camp")
	expect(not Fouls.isOffsidePosition(50, 60, defenders, 110), "derrière le ballon")
	expect(Fouls.isOffsidePosition(90, 20, { 80 }, 110), "un seul défenseur dépassé")
	expect(not Fouls.isOffsidePosition(50, 20, { 80 }, 110), "un seul défenseur, pas dépassé")
end)
test("modes : politique de fautes valide, hors-jeu seulement pour les grandes équipes", function()
	for _, id in Modes.Order do
		local mode = Modes.get(id)
		expect(mode.fouls == "Auto" or mode.fouls == "Referee" or mode.fouls == "Off", id .. " : fouls")
		if mode.offside then
			expect(mode.teamSize >= 3, id .. " : hors-jeu avec de petites équipes")
		end
		if mode.ruleset == "Penalty" or mode.ruleset == "Free" then
			eq(mode.fouls, "Off", id .. " : pas de fautes hors match chronométré")
		end
	end
end)
test("mode Arbitre : 3 contre 3 + arbitre, arbitre humain, 6 joueurs minimum", function()
	local referee = Modes.get("Referee")
	expect(referee, "mode présent")
	expect(table.find(Modes.Order, "Referee"), "format connu")
	expect(referee.referee, "arbitre")
	eq(referee.fouls, "Referee", "politique")
	eq(referee.teamSize, 3, "taille d'équipe")
	eq(referee.minPlayers, 6, "joueurs minimum (arbitre en plus)")
end)
test("réglages gardien / fautes présents et cohérents", function()
	expect(Config.Goalkeeper.CatchMaxSpeed > 0 and Config.Goalkeeper.HoldMax > 0, "gardien")
	expect(Config.Goalkeeper.AutoAssignMinTeamSize >= 2, "désignation automatique")
	expect(Config.Fouls.FreeKickWallDistance >= 8, "mur à 8 studs minimum")
	expect(Config.Progression.Rating.Red < Config.Progression.Rating.Yellow, "rouge plus pénalisant que jaune")
	expect(Config.Progression.Rating.Foul < 0, "faute pénalisante")
end)

---------------------------------------------------------------- Nations et tenues

group("Nations et tenues (NationData, CustomizationDefinitions)")
local Nations = load("NationData")
test("toutes les affiches : deux maillots distincts à l'écran", function()
	for _, home in Nations.Nations do
		for _, away in Nations.Nations do
			if home.id ~= away.id then
				local homeVariant, awayVariant = Nations.pickVariants(home.id, away.id)
				expect(homeVariant and awayVariant, home.id .. "-" .. away.id)
			end
		end
	end
end)
test("pickMatchNations : le vote l'emporte, jamais deux fois le même pays", function()
	local rng = RandomMock.new(4)
	local home, away = Nations.pickMatchNations({ "FRA", "FRA", "BRA" }, { "FRA", "ESP", "ESP" }, rng)
	eq(home, "FRA", "domicile")
	eq(away, "ESP", "extérieur")
	for _ = 1, 40 do
		local h, w = Nations.pickMatchNations({ "FRA" }, { "FRA" }, rng)
		expect(h ~= w and Nations.ById[h] and Nations.ById[w], "deux nations différentes")
	end
	local h, w = Nations.pickMatchNations({}, {}, rng)
	expect(h ~= w and Nations.ById[h] and Nations.ById[w], "sans vote")
end)
test("migrateAppearance : un ancien profil devient valide", function()
	local old = { Pattern = "Stripes", Accent = "White", Accessories = {}, Number = 9, Socks = "Ancien" }
	local ok, err = Custom.validateAppearance(Custom.migrateAppearance(old), function()
		return true
	end)
	expect(ok, err)
end)
test("collection de la semaine : stable 7 jours, toujours une vraie tenue", function()
	for week = 0, 20 do
		local id = Custom.getWeeklyOutfit(week * 604800)
		expect(Custom.getItem("Outfits", id), "semaine " .. week)
	end
end)
test("produits Robux : chaque clé désigne un objet payant existant", function()
	for key in Config.Shop.ItemProducts do
		local category, id = string.match(key, "^(%w+)/(%w+)$")
		local item = category and Custom.getItem(category, id)
		expect(item and item.price > 0, key)
	end
end)

group("Coiffures et looks (HairDefinitions)")
test("chaque coiffure et barbe payante a des pièces valides, en nombre raisonnable", function()
	for _, catalog in { Hair.Hairstyles, Hair.Beards } do
		for id, item in catalog do
			local pieces = Hair.build(id)
			expect((item.price > 0) == (#pieces > 0), id .. " : pièces")
			expect(#pieces <= 45, id .. " : " .. #pieces .. " pièces")
			for _, p in pieces do
				eq(#p, 9, id)
				expect(p[4] > 0 and p[5] > 0 and p[6] > 0, id .. " : taille")
			end
		end
	end
end)
test("looks : portables une fois achetés, moins chers que leurs pièces", function()
	for id, look in Hair.Looks do
		local owned, total = {}, 0
		for _, entry in Custom.getLookItems(id) do
			owned[entry[1] .. entry[2]] = true
			total += Custom.getItem(entry[1], entry[2]).price
		end
		expect(look.price < total, id .. " : prix " .. total)
		local ok, err = Custom.validateAppearance(
			Custom.wearLook(Custom.DefaultAppearance, id),
			function(category, itemId)
				return Custom.isFree(category, itemId) or owned[category .. itemId] == true
			end
		)
		expect(ok, id .. " : " .. tostring(err))
	end
end)

---------------------------------------------------------------- Dribbles, gestes spéciaux, effet

group("Gestes (SkillDefinitions)")
local Skills = load("SkillDefinitions")
local function ownsNone()
	return false
end
test("4 dribbles gratuits, un par direction, puis des gestes à acheter", function()
	local free, paid = {}, 0
	for id, move in Skills.Moves do
		if move.price == 0 then
			expect(not free[move.slot], "un seul gratuit : " .. move.slot)
			free[move.slot] = id
		else
			paid += 1
		end
	end
	for _, slot in Skills.Slots do
		eq(Skills.DefaultDribbles[slot], free[slot], slot)
	end
	expect(paid >= 4, "gestes à acheter")
end)
test("équité : aucun geste payant n'a de réglage avantageux", function()
	for id, move in Skills.Moves do
		for _, key in { "cooldown", "stamina", "evade", "boost" } do
			expect(move[key] == nil, id .. "." .. key)
		end
	end
end)
test("resolveDribble : repli sur le geste gratuit si non possédé ou mauvais emplacement", function()
	eq(Skills.resolveDribble({ Side = "Elastico" }, "Left", ownsNone), "Crochet", "non possédé")
	eq(
		Skills.resolveDribble({ Side = "Elastico" }, "Right", function()
			return true
		end),
		"Elastico",
		"possédé"
	)
	eq(Skills.resolveDribble({ Front = "Toupie" }, "Front", ownsNone), "GrandPont", "mauvais emplacement")
	eq(Skills.resolveDribble(nil, "Still", ownsNone), "Roulette", "ancien profil")
	expect(Skills.resolveDribble({}, "Triche", ownsNone) == nil, "direction inconnue")
end)
test("validateAppearance refuse un dribble non possédé ou mal placé", function()
	local a = table.clone(Custom.DefaultAppearance)
	a.Dribbles = { Front = "Sombrero", Side = "Crochet", Back = "Rateau", Still = "Roulette" }
	expect(not Custom.validateAppearance(a, function(category)
		return category ~= "Dribbles"
	end), "non possédé")
	a.Dribbles = { Front = "Crochet", Side = "Crochet", Back = "Rateau", Still = "Roulette" }
	expect(not Custom.validateAppearance(a, function()
		return true
	end), "mal placé")
end)
test("geste spécial : dépend des attributs dominants et du poste", function()
	local base = Stats.defaultAttributes()
	local function with(changes)
		local copy = table.clone(base)
		for key, value in changes do
			copy[key] = value
		end
		return copy
	end
	eq(Skills.getSpecial(with({ Power = 95, Accuracy = 90 }), false), "Retourne", "buteur")
	eq(Skills.getSpecial(with({ Speed = 95, Acceleration = 95 }), false), "Vitesse", "ailier")
	eq(Skills.getSpecial(with({ Defense = 95, Balance = 85 }), false), "Defenseur", "défenseur")
	eq(Skills.getSpecial(base, true), "Mur", "gardien")
end)
test("effet : vitesse conservée, retour sur la visée, zone morte", function()
	local aim = Vector3.new(1, 0, 0)
	local straight, none = Skills.computeCurve(aim, 100, 0.05)
	expect(straight == aim and none == nil, "zone morte")
	for _, spin in { -1, -0.5, 0.5, 1, 50 } do
		local launch, acceleration = Skills.computeCurve(aim, 100, spin)
		expect(math.abs(launch.X ^ 2 + launch.Z ^ 2 - 1) < 1e-6, "direction unitaire")
		local t = Skills.Curve.ReturnTime
		local side = launch.Z * 100 * t + 0.5 * acceleration.Z * t * t
		expect(math.abs(side) < 1e-6, "le ballon revient sur la visée")
		expect(launch.Z * spin < 0, "part du côté opposé à l'effet")
	end
end)

test("hauteur du tir : ras de terre, tendu, lob selon la caméra", function()
	expect(math.abs(Skills.shotLevel(Skills.Height.NeutralPitch)) < 0.01, "caméra normale = tendu")
	expect(Skills.shotLevel(-0.6) <= -0.95, "caméra vers le bas")
	expect(Skills.shotLevel(0.5) >= 0.95, "caméra vers le haut")
	local aim, cfg = Vector3.new(1, 0, 0), Config.Kick.Shot
	local function lift(level)
		return Skills.computeShot(cfg, aim, 0.7, level, 0).Y
	end
	expect(lift(-1) < lift(0) and lift(0) < lift(1), "le ballon monte avec la caméra")
	expect(math.abs(lift(-1) - cfg.GroundLift) < 1e-6, "ras de terre")
	local weak, strong = Skills.computeShot(cfg, aim, 0, 0, 0), Skills.computeShot(cfg, aim, 1, 0, 0)
	expect(strong.X > weak.X, "la puissance accélère le ballon")
	local hacked = Skills.computeShot(cfg, aim, 50, 0, 0)
	expect(math.abs(hacked.X - strong.X) < 1e-6, "puissance bornée")
end)

group("Équipes de villes et énergie")
test("8 villes : maillots distincts ; sans vote contraire, ville contre ville et pays contre pays", function()
	eq(#Nations.Cities, 8, "nombre de villes")
	local rng = RandomMock.new(9)
	for _, city in Nations.Cities do
		expect(Nations.ById[city.id] == city, city.id)
		expect(Custom.getItem("Nations", city.id), city.id .. " : absente du menu")
	end
	for _, votes in { { {}, {} }, { { "VPAR" }, {} }, { {}, { "FRA" } }, { { "VMAR" }, { "VMAR" } } } do
		for _ = 1, 20 do
			local home, away = Nations.pickMatchNations(votes[1], votes[2], rng)
			local h, a = Nations.ById[home], Nations.ById[away]
			expect(h and a and home ~= away, "deux équipes différentes")
			eq(h.city == true, a.city == true, home .. "-" .. away)
		end
	end
	for _, home in Nations.Cities do
		for away in Nations.ById do
			away = Nations.ById[away]
			if home ~= away then
				local h, a = Nations.pickVariants(home.id, away.id)
				expect(h and a, home.id .. "-" .. away.id)
			end
		end
	end
end)
test("packs Robux : toujours plus avantageux en grossissant, 1 000 Robux maximum", function()
	for key, packs in { energy = Config.Shop.EnergyPacks, credits = Config.Shop.CreditPacks } do
		local previous = math.huge
		for _, pack in packs do
			expect(pack[key] > 0 and pack.robux > 0 and pack.robux <= 1000, pack.name)
			expect(pack.robux / pack[key] <= previous, pack.name .. " : prix à l'unité")
			previous = pack.robux / pack[key]
		end
		eq(packs[#packs].robux, 1000, key .. " : plus gros pack")
	end
	eq(Config.Shop.EnergyPacks[#Config.Shop.EnergyPacks].energy, 100, "100 énergies")
	expect(Config.Energy.MaxPerMatch >= 1 and Config.Energy.MaxPerMatch <= 5, "maximum par match")
	expect(Config.Energy.Cooldown >= 10, "délai")
end)
test("lots Robux : objets existants, sans doublon, moins chers que l'unité", function()
	for _, bundle in Config.Shop.Bundles do
		local total, seen = 0, {}
		for _, itemId in bundle.items do
			local product = Config.Shop.ItemProducts[bundle.category .. "/" .. itemId]
			expect(product and Custom.getItem(bundle.category, itemId), bundle.name .. " : " .. itemId)
			expect(not seen[itemId], bundle.name .. " : doublon")
			seen[itemId] = true
			total += product.robux
		end
		expect(bundle.robux < total and bundle.robux <= 1000, bundle.name .. " : prix " .. total)
	end
end)
test("ballon verrouillé : réglages cohérents", function()
	local d = Config.Dribble
	expect(d.Lead < d.Radius and d.Radius < d.ReleaseDistance, "distances")
	expect(d.Lead + 40 * d.LeadPerSpeed < Config.Kick.Range, "ballon toujours frappable en sprint")
	expect(d.PassCaptureSpeed > d.CaptureSpeed, "passes contrôlables")
end)

---------------------------------------------------------------- Joueurs ordinateur, carrière

local Brain = load("src/ServerScriptService/BotBrain.luau")
test("ordinateur : tire près du but, passe sous pression, avance sinon", function()
	local field = { halfL = 110, halfW = 70, goalWidth = 26 }
	local shots, passes, dribbles = 0, 0, 0
	for i = 1, 60 do
		local roll = i / 61
		shots += Brain.withBall({ x = 92, z = 2 }, {}, {}, field, 0.8, roll, nil).kind == "Shot" and 1 or 0
		local mate = { { x = 30, z = 20 } }
		passes += Brain.withBall({ x = 0, z = 0 }, mate, { { x = -3, z = -2 } }, field, 0.8, roll, nil).kind == "Pass" and 1 or 0
		dribbles += Brain.withBall({ x = -20, z = 0 }, {}, {}, field, 0.5, roll, nil).kind == "Dribble" and 1 or 0
	end
	expect(shots > 30, "tirs : " .. shots)
	expect(passes > 20, "passes : " .. passes)
	eq(dribbles, 60, "seul dans son camp : il avance")
end)
test("ordinateur : attributs plus forts avec le niveau, bornés", function()
	local weak, strong = Brain.attributes(0, false), Brain.attributes(1, false)
	for id, value in weak do
		expect(value >= 40 and strong[id] <= 99 and strong[id] >= value, id)
	end
end)

local Career = load("CareerDefinitions")
local Moments = load("MomentDefinitions")
local Nations = load("NationData")
test("carrière : trois divisions de huit clubs, noms et maillots présents", function()
	local seen = {}
	for _, division in Career.Divisions do
		eq(#division.teams, 8, division.name)
		for _, team in division.teams do
			expect(not seen[team.id] and Nations.ById[team.id] == team, team.id)
			expect(team.home and team.away and team.name, team.id .. " : tenue")
			seen[team.id] = true
		end
	end
end)
test("carrière : calendrier complet, chacun rencontre les sept autres", function()
	local met = {}
	for round = 1, 7 do
		local playing = {}
		for _, pair in Career.roundPairs(round) do
			for _, index in pair do
				expect(not playing[index], "deux matchs le même jour")
				playing[index] = true
			end
			local key = math.min(pair[1], pair[2]) .. "-" .. math.max(pair[1], pair[2])
			expect(not met[key], "match en double " .. key)
			met[key] = true
		end
	end
end)
test("carrière : départ à 17 ans dans un petit club seulement", function()
	local c = Career.create("FRA", Nations.SmallTowns[1].id)
	eq(c.Age, 17)
	expect(not pcall(Career.create, "FRA", Nations.Cities[1].id), "grand club refusé au départ")
	expect(not pcall(Career.create, "XXX", Nations.SmallTowns[1].id), "nation inconnue refusée")
end)

-- Joue des carrières entières ; strength = note moyenne visée
local function playCareer(seed, strength)
	local rng = RandomMock.new(seed)
	local c = Career.create("BRA", Nations.SmallTowns[seed % 8 + 1].id)
	local steps = 0
	while c.Age < Career.RetireAge and steps < 1000 do
		steps += 1
		if c.Phase == "transfers" then
			local offer = c.Offers[1]
			if offer and rng:NextNumber() < 0.3 then
				Career.negotiate(c, offer.Id, rng)
			end
			offer = c.Offers[1]
			expect(Career.sign(c, offer and offer.Id or c.Team), "signature")
		else
			while c.Week > 0 do
				expect(Career.doActivity(c, c.Energy < 45 and "Rest" or "Shoot", rng), "activité")
			end
			if c.Event then
				expect(Career.resolveEvent(c, rng:NextInteger(1, 2)), "évènement")
			end
			local result = Career.simulate(c, rng)
			result.note = math.clamp(strength + rng:NextNumber(-0.6, 0.6), 3, 10)
			expect(Career.finishMatch(c, result, rng), "match")
		end
		for _, key in { "Energy", "Coach", "Dressing", "Fans" } do
			expect(c[key] >= 0 and c[key] <= 100, key .. " " .. c[key])
		end
		expect(c.Shooting <= 99 and c.Pace >= 40, "attributs")
	end
	expect(steps < 1000, "la carrière avance")
	return c
end
test("carrière : une bonne carrière monte en Division 1, une mauvaise reste en bas", function()
	local top, low = 0, 0
	for seed = 1, 12 do
		top += Career.divisionOf(playCareer(seed, 7.8).Team).id == 3 and 1 or 0
		low += Career.divisionOf(playCareer(seed, 5.4).Team).id == 1 and 1 or 0
	end
	expect(top >= 11, "bonnes carrières au sommet : " .. top)
	eq(low, 12, "mauvaises carrières en bas")
end)
test("carrière : une seule division gagnée par saison", function()
	for seed = 1, 8 do
		local rng = RandomMock.new(seed)
		local c = Career.create("ESP", Nations.SmallTowns[1].id)
		c.Phase, c.Notes, c.Fans = "transfers", { 9.5, 9.5 }, 100
		Career.openTransfers(c, rng)
		expect(#c.Offers > 0, "offres")
		for _, offer in c.Offers do
			expect(Career.divisionOf(offer.Id).id <= 2, offer.Id)
			expect(offer.Id ~= c.Team, "son propre club")
		end
	end
end)
test("carrière : attributs de match valides", function()
	local c = Career.create("FRA", Nations.SmallTowns[1].id)
	local list = Career.matchAttributes(c)
	for id in Stats.defaultAttributes() do
		expect(list[id] and list[id] >= 40 and list[id] <= 99, id .. " " .. tostring(list[id]))
	end
end)
test("actions décisives : positions sur le terrain, tirage sans doublon", function()
	for _, moment in Moments.List do
		eq(#moment.mates, 3, moment.id)
		eq(#moment.foes, 4, moment.id)
		for _, list in { { moment.ball, moment.me }, moment.mates, moment.foes } do
			for _, point in list do
				expect(math.abs(point[1]) <= 108 and math.abs(point[2]) <= 68, moment.id)
			end
		end
	end
	for seed = 1, 30 do
		local rng = RandomMock.new(seed)
		for _, count in { Moments.Count, Moments.BenchCount } do
			local seen, list = {}, Moments.pick(count, rng)
			eq(#list, count, "nombre")
			for _, moment in list do
				expect(not seen[moment.id], "doublon")
				seen[moment.id] = true
			end
			local previous = 0
			for _, minute in Moments.minutes(count, 4, rng) do
				expect(minute >= previous and minute <= 90, "minutes")
				previous = minute
			end
		end
	end
end)

---------------------------------------------------------------- Missions, pass, clubs

local Season = load("SeasonDefinitions")
local Clubs = load("ClubDefinitions")
local NOW = 1798000000
local function emptyMatch(result, extra)
	local counters = { Goals = 0, Assists = 0, Saves = 0, Tackles = 0, Shots = 0 }
	for key, value in extra or {} do
		counters[key] = value
	end
	return { result = result, rating = 7.5, counters = counters, career = false, weight = 1 }
end
test("missions : trois par jour, stables, de groupes différents, 150 pièces en tout", function()
	eq(Season.MissionCredits * Season.MissionsPerDay, 150, "total")
	for user = 1, 60 do
		local list, groups = Season.dailyMissions(20000 + user % 7, user * 7717), {}
		eq(#list, 3, "nombre")
		for index, mission in list do
			expect(not groups[mission.group], "groupe en double")
			groups[mission.group] = true
			eq(mission.id, Season.dailyMissions(20000 + user % 7, user * 7717)[index].id, "stable")
		end
	end
end)
test("missions : progression, une seule récompense, rien de perdu au changement de jour", function()
	local data = { Credits = 0 }
	local day = 86400
	for _ = 1, 6 do
		local match = emptyMatch("Win", { Goals = 4, Assists = 1, Tackles = 3, Shots = 6 })
		match.career = true
		Season.recordMatch(data, NOW, 5, match)
	end
	for index = 1, 3 do
		eq(Season.claimMission(data, index, 5), index < 3 or true, "réclamée")
		eq(Season.claimMission(data, index, 5), false, "pas deux fois")
	end
	eq(data.Credits, 150)
	for _ = 1, 6 do
		local match = emptyMatch("Win", { Goals = 4, Assists = 1, Tackles = 3, Shots = 6 })
		match.career = true
		Season.recordMatch(data, NOW + day, 5, match)
	end
	Season.refresh(data, NOW + 2 * day, 5)
	eq(data.Credits, 300, "missions finies mais oubliées")
end)
test("pass : objets existants, lignes complètes, payé après coup = tout est rattrapé, aucun avantage", function()
	for tier = 1, Season.Tiers do
		expect(Season.Premium[tier], "palier payant " .. tier)
		for _, reward in { Season.Premium[tier], Season.Free[tier] } do
			expect(reward.credits or Progression.isValidItem(reward.category, reward.item), "palier " .. tier)
		end
	end
	local data = { Credits = 0, Inventory = {} }
	Season.refresh(data, NOW, 5)
	data.Pass.Points = Season.TierPoints * 10
	Season.claimPass(data)
	expect(Progression.owns(data, "Celebrations", "Avion"), "gratuit")
	expect(not Progression.owns(data, "Titles", "Abonne"), "payant refusé")
	eq(#Season.claimPass(data), 0, "pas deux fois")
	data.Pass.Premium = true
	Season.claimPass(data)
	expect(Progression.owns(data, "Titles", "Abonne") and Progression.owns(data, "Trails", "Aurore"), "rattrapage")
	data.Pass.Points = Season.TierPoints * 30
	Season.refresh(data, NOW + 57 * 86400, 5)
	expect(Progression.owns(data, "Celebrations", "Couronne"), "donné à la fin de la saison")
	expect(data.Pass.Points == 0 and not data.Pass.Premium, "nouvelle saison")
end)

local function newClub(id)
	return Clubs.create(id or "a", "FC Test", "FCT", Clubs.Kits[1], 1, "Un", NOW)
end
test("club : noms et sigles contrôlés", function()
	eq(Clubs.cleanName("  Les   Étoiles d'Or "), "Les Étoiles d'Or")
	expect(not Clubs.cleanName("ab"), "trop court")
	expect(not Clubs.cleanName(string.rep("a", 21)), "trop long")
	expect(not Clubs.cleanName("FC <b>"), "caractères")
	expect(not Clubs.cleanName(12), "type")
	eq(Clubs.cleanTag("fcp"), "FCP")
	expect(not Clubs.cleanTag("trop long") and not Clubs.cleanTag("é!"), "sigle")
	eq(Clubs.nameKey("F-C Test"), Clubs.nameKey("fc test"), "même nom")
end)
test("club : 20 membres maximum, rôles et droits", function()
	local club = newClub()
	for id = 2, 20 do
		expect(Clubs.change(club, "Join", id, { name = "J" .. id }), "entrée " .. id)
	end
	eq(Clubs.change(club, "Join", 21, { name = "X" }), false, "complet")
	eq(Clubs.change(club, "Kick", 2, { userId = 3 }), false, "un joueur n'exclut personne")
	expect(Clubs.change(club, "Role", 1, { userId = 2, role = "Captain" }), "brassard")
	expect(Clubs.change(club, "Kick", 2, { userId = 3 }), "le capitaine exclut un joueur")
	eq(Clubs.change(club, "Kick", 2, { userId = 1 }), false, "pas le président")
	eq(Clubs.change(club, "Role", 2, { userId = 4, role = "President" }), false, "pas de putsch")
	expect(Clubs.change(club, "Leave", 1), "le président part")
	eq(Clubs.roleOf(club, 2), "President", "le capitaine prend la suite")
	expect(Clubs.change(club, "Role", 2, { userId = 5, role = "President" }), "transmission")
	eq(Clubs.roleOf(club, 2), "Captain", "un seul président")
end)
local function league(club, matchId, own, other)
	return Clubs.applyResult(club, {
		matchId = matchId,
		kind = "League",
		own = own,
		other = other,
		won = own > other,
		opponent = "X",
		scorers = { ["1"] = own },
		players = { 1 },
	}, NOW)
end
test("club : montée, descente, titre, et jamais deux fois le même match", function()
	local club = newClub()
	for index = 1, 8 do
		expect(league(club, "m" .. index, 2, 0), "match")
		eq(league(club, "m" .. index, 2, 0), nil, "déjà compté")
	end
	eq(club.Division, 4, "montée")
	eq(club.Members["1"].Goals, 16, "buteur")
	for index = 1, 8 do
		league(club, "n" .. index, 0, 1)
	end
	eq(club.Division, 5, "descente")
	for index = 1, 8 do
		league(club, "o" .. index, 0, 1)
	end
	eq(club.Division, 5, "pas plus bas")
	club.Division = 1
	for index = 1, 8 do
		league(club, "p" .. index, 1, 0)
	end
	eq(club.Division, 1)
	eq(club.Titles, 1, "champion")
end)
test("club : coupe du vendredi 16 h au dimanche minuit, 4 tours, 3 tentatives", function()
	local friday = 1798214400 -- vendredi 25 décembre 2026, 16 h UTC
	eq((Clubs.cupStatus(friday - 60)), false, "avant")
	eq((Clubs.cupStatus(friday + 60)), true, "ouverte")
	eq((Clubs.cupStatus(friday + 2 * 86400 + 7 * 3600)), true, "dimanche soir")
	eq((Clubs.cupStatus(friday + 2 * 86400 + 9 * 3600)), false, "lundi")
	local club, count = newClub(), 0
	local function cup(won)
		count += 1
		return Clubs.applyResult(club, {
			matchId = "c" .. count,
			kind = "Cup",
			own = 1,
			other = 1,
			won = won,
			opponent = "X",
			scorers = {},
			players = {},
		}, friday + 60)
	end
	for _ = 1, 4 do
		cup(true)
	end
	eq(club.Cups, 1, "coupe gagnée aux tirs au but aussi")
	cup(true)
	cup(false)
	eq(club.CupRound, 0, "éliminé")
	expect(Clubs.cupEntry(club, friday + 60), "encore une tentative")
	cup(false)
	eq((Clubs.cupEntry(club, friday + 60)), false, "trois tentatives")
	eq((Clubs.cupEntry(club, friday + 7 * 86400 + 60)), true, "week-end suivant")
end)
test("club : rencontres équilibrées, ordinateur seulement en petite division", function()
	local function entry(id, division, since, kind)
		return { id = id, kind = kind or "League", division = division, round = 0, since = since, players = { 1 } }
	end
	local list = { entry("a", 5, 0), entry("b", 1, 0), entry("c", 5, 0), entry("d", 2, 0), entry("e", 5, 0, "Cup") }
	local pairsFound = Clubs.pair(list, 30, 20, 60)
	eq(#pairsFound, 2, "deux matchs")
	for _, pair in pairsFound do
		expect(math.abs(pair.a.division - pair.b.division) <= 1, "divisions proches")
	end
	eq(#Clubs.pair({ entry("a", 5, 0) }, 10, 20, 60), 0, "on attend les coéquipiers")
	eq(Clubs.pair({ entry("a", 5, 0) }, 70, 20, 60)[1].b, nil, "adversaire ordinateur")
	eq(#Clubs.pair({ entry("a", 1, 0) }, 70, 20, 60), 0, "Division 1 : vrais clubs seulement")
end)

test("scènes : durées courtes, plans dans l'ordre", function()
	for name in Scenes.Shots do
		local total = Scenes.duration(name)
		expect(total <= 11, name .. " trop longue")
		local _, _, first = Scenes.at(name, 0)
		local _, t, last = Scenes.at(name, total + 5)
		eq(first, 1, "premier plan")
		eq(last, #Scenes.Shots[name], "le dernier plan est tenu")
		eq(t, 1, "terminé")
	end
	eq(Scenes.duration("Winner"), Config.Match.WinnerScene, "même durée que le bandeau")
end)
test("scènes : le dernier tir est reconnu", function()
	local function decisive(home, away, takenHome, takenAway, team, sudden)
		return Scenes.isDecisive(
			{ Home = home, Away = away },
			{ Home = takenHome, Away = takenAway },
			team,
			"Away", -- tire en second
			3,
			sudden
		)
	end
	eq(decisive(0, 0, 0, 0, "Home"), false, "premier tir")
	eq(decisive(1, 1, 2, 2, "Home"), false, "l'adversaire peut encore répondre")
	eq(decisive(2, 1, 3, 2, "Away"), true, "raté : c'est fini")
	eq(decisive(1, 1, 3, 2, "Away"), true, "marqué : c'est gagné")
	eq(decisive(2, 0, 2, 1, "Away"), true, "mené 2-0 : un raté termine la séance")
	eq(decisive(3, 3, 4, 3, "Away", true), true, "mort subite, second tireur")
	eq(decisive(2, 2, 3, 3, "Home", true), false, "mort subite, premier tireur")
end)

---------------------------------------------------------------- Bilan

print(string.format("\n%d test(s) réussi(s), %d échec(s)", passed, failed))
if failed > 0 then
	error("des tests ont échoué")
end
