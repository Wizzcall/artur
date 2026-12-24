--[[
	StadiumDefinitions (ModuleScript) — ReplicatedStorage/Modules/StadiumDefinitions
	Un grand stade par mode de jeu (style "Architect", StadiumArchitect), 5 stades simples et les 6 conditions météo (serveur + client).

	Stade :
	  style       "Bowl" (tribunes en gradins) | "Urban" (terrain de quartier : grillages, immeubles, lampadaires)
	  extent      largeur du sol autour de la pelouse
	  tiers       nombre de gradins ; roof = toit au-dessus des tribunes
	  floodlights projecteurs ; scoreboard = écrans géants derrière les buts
	  crowd       densité du public (0-1), multipliée par le réglage "Qualité des effets" du joueur
	  clock       heure fixe, ou dynamic = { start, finish } : l'heure avance pendant le match
	Météo : effets visuels (client) + petit effet de jeu identique pour les deux équipes
	(ballon qui glisse sous la pluie, freiné par la neige).
]]

local StadiumDefinitions = {}

local rgb = Color3.fromRGB

StadiumDefinitions.Stadiums = {
	Nova = {
		name = "Grand Stade Ultimate",
		style = "Architect",
		architect = "Nova",
		extent = 300,
		tiers = 0,
		roof = false,
		floodlights = true,
		scoreboard = false, -- écrans construits par StadiumArchitect
		crowd = 1,
		clock = 14,
		accent = rgb(30, 96, 220), -- panneaux au bord du terrain
		grass = { rgb(66, 150, 48), rgb(44, 114, 34) },
		surround = { color = rgb(82, 94, 122), material = Enum.Material.Concrete },
	},
	Cauldron = {
		name = "Le Chaudron",
		style = "Architect",
		architect = "Cauldron",
		extent = 300,
		tiers = 0,
		roof = false,
		floodlights = true,
		scoreboard = false, -- écrans construits par StadiumArchitect
		crowd = 1,
		dynamic = { start = 14.6, finish = 16.8 },
		accent = rgb(176, 30, 38), -- panneaux au bord du terrain
		grass = { rgb(72, 146, 48), rgb(48, 112, 34) },
		surround = { color = rgb(92, 90, 88), material = Enum.Material.Concrete },
	},
	Volcano = {
		name = "Le Volcan",
		style = "Architect",
		architect = "Volcano",
		extent = 360,
		tiers = 0,
		roof = false,
		floodlights = true,
		scoreboard = false, -- écrans construits par StadiumArchitect
		crowd = 1,
		clock = 15.4,
		accent = rgb(226, 78, 24), -- panneaux au bord du terrain
		grass = { rgb(70, 136, 44), rgb(46, 104, 32) },
		surround = { color = rgb(96, 76, 70), material = Enum.Material.Basalt },
	},
	Coliseum = {
		name = "Le Colisée",
		style = "Architect",
		architect = "Coliseum",
		extent = 340,
		tiers = 0,
		roof = false,
		floodlights = true,
		scoreboard = false, -- écrans construits par StadiumArchitect
		crowd = 0.95,
		dynamic = { start = 14.8, finish = 16.8 },
		accent = rgb(140, 34, 50), -- panneaux au bord du terrain
		grass = { rgb(78, 150, 50), rgb(54, 118, 36) },
		surround = { color = rgb(204, 182, 138), material = Enum.Material.Sand },
	},
	Crown = {
		name = "Le Palais d'Or",
		style = "Architect",
		architect = "Crown",
		extent = 340,
		tiers = 0,
		roof = false,
		floodlights = true,
		scoreboard = false, -- écrans construits par StadiumArchitect
		crowd = 1,
		clock = 15.4,
		accent = rgb(122, 28, 92), -- panneaux au bord du terrain
		grass = { rgb(66, 144, 48), rgb(44, 110, 34) },
		surround = { color = rgb(66, 54, 78), material = Enum.Material.Marble },
	},
	Academy = {
		name = "L'Académie",
		style = "Architect",
		architect = "Academy",
		extent = 1100,
		tiers = 0,
		roof = false,
		floodlights = true,
		scoreboard = false, -- écrans construits par StadiumArchitect
		crowd = 0.35,
		clock = 11,
		accent = rgb(30, 128, 92), -- panneaux au bord du terrain
		grass = { rgb(78, 160, 50), rgb(54, 128, 38) },
		surround = { color = rgb(92, 150, 76), material = Enum.Material.Grass },
	},
	Skyline = {
		name = "Le Toit du Monde",
		style = "Architect",
		architect = "Skyline",
		extent = 52,
		tiers = 0,
		roof = false,
		floodlights = true,
		scoreboard = false, -- écrans construits par StadiumArchitect
		crowd = 0.8,
		clock = 15.4,
		grass = { rgb(72, 150, 50), rgb(48, 116, 36) },
		surround = { color = rgb(112, 106, 142), material = Enum.Material.Concrete },
	},
	Classic = {
		name = "Stade classique",
		style = "Bowl",
		tiers = 6,
		roof = false,
		floodlights = false,
		scoreboard = false,
		crowd = 0.55,
		dynamic = { start = 14.8, finish = 16.8 }, -- coucher de soleil pendant le match
		grass = { rgb(62, 138, 54), rgb(54, 124, 47) },
		surround = { color = rgb(44, 92, 40), material = Enum.Material.Grass },
		standColor = rgb(70, 74, 84),
	},
	Pro = {
		name = "Stade professionnel",
		style = "Bowl",
		tiers = 9,
		roof = true,
		floodlights = true,
		scoreboard = true,
		crowd = 0.9,
		clock = 14.5,
		grass = { rgb(58, 146, 58), rgb(48, 128, 50) },
		surround = { color = rgb(60, 62, 70), material = Enum.Material.Concrete },
		standColor = rgb(48, 52, 62),
	},
	Urban = {
		name = "Terrain urbain",
		style = "Urban",
		tiers = 0,
		roof = false,
		floodlights = false,
		scoreboard = false,
		crowd = 0.4,
		dynamic = { start = 16, finish = 17.2 }, -- fin d'après-midi, lampadaires allumés
		grass = { rgb(46, 120, 74), rgb(40, 108, 66) },
		surround = { color = rgb(58, 58, 64), material = Enum.Material.Asphalt },
		standColor = rgb(90, 90, 96),
	},
	Night = {
		name = "Stade du soir",
		style = "Bowl",
		tiers = 7,
		roof = false,
		floodlights = true,
		scoreboard = true,
		crowd = 0.8,
		clock = 17.2,
		grass = { rgb(52, 130, 52), rgb(44, 114, 46) },
		surround = { color = rgb(36, 70, 36), material = Enum.Material.Grass },
		standColor = rgb(40, 42, 52),
	},
	International = {
		name = "Stade international",
		style = "Bowl",
		tiers = 11,
		roof = true,
		floodlights = true,
		scoreboard = true,
		flags = true,
		crowd = 1,
		clock = 15.5,
		grass = { rgb(60, 150, 60), rgb(50, 132, 52) },
		surround = { color = rgb(70, 72, 80), material = Enum.Material.Concrete },
		standColor = rgb(32, 36, 48),
	},
}

StadiumDefinitions.Order = {
	"Nova",
	"Cauldron",
	"Volcano",
	"Coliseum",
	"Crown",
	"Academy",
	"Skyline",
	"Classic",
	"Pro",
	"Urban",
	"Night",
	"International",
}

-- weight : chances au tirage au sort ; drag : freinage du ballon (moins = il file)
-- haze, density : air (la lumière est réglée dans LightingLooks) ; wet : pelouse brillante ; snowyGrass : pelouse blanche
StadiumDefinitions.Weathers = {
	Clear = { name = "Dégagé", weight = 3, drag = 1 },
	Cloudy = { name = "Nuageux", weight = 1, drag = 1, haze = 1.8 },
	Rain = { name = "Pluie", weight = 2, drag = 0.85, haze = 2.4, precipitation = "Rain", wet = 0.12 },
	Storm = {
		name = "Orage",
		weight = 2,
		drag = 0.8,
		haze = 3,
		precipitation = "Rain",
		lightning = true,
		wet = 0.18,
	},
	Snow = {
		name = "Neige",
		weight = 2,
		drag = 1.25,
		haze = 1.8,
		precipitation = "Snow",
		snowyGrass = true,
	},
	Fog = { name = "Brouillard", weight = 1, drag = 1, haze = 4, density = 0.46 },
}

StadiumDefinitions.WeatherOrder = { "Clear", "Cloudy", "Rain", "Storm", "Snow", "Fog" }

function StadiumDefinitions.get(id)
	return StadiumDefinitions.Stadiums[id]
end

-- Ce qu'un joueur peut demander avant le match : une météo précise, ou le hasard
StadiumDefinitions.RandomChoice = "Random"

function StadiumDefinitions.weatherChoices()
	local choices = { StadiumDefinitions.RandomChoice }
	table.move(StadiumDefinitions.WeatherOrder, 1, #StadiumDefinitions.WeatherOrder, 2, choices)
	return choices
end

function StadiumDefinitions.isWeatherChoice(value)
	return typeof(value) == "string"
		and (value == StadiumDefinitions.RandomChoice or StadiumDefinitions.Weathers[value] ~= nil)
end

-- Tirage pondéré
function StadiumDefinitions.rollWeather(rng)
	local total = 0
	for _, weather in StadiumDefinitions.Weathers do
		total += weather.weight
	end
	local roll = (rng or Random.new()):NextNumber() * total
	for _, id in StadiumDefinitions.WeatherOrder do
		roll -= StadiumDefinitions.Weathers[id].weight
		if roll <= 0 then
			return id
		end
	end
	return "Clear"
end

-- La météo la plus demandée ; égalité : au sort entre les premières ; nil sans vote
function StadiumDefinitions.countVotes(votes, rng)
	local counts, best = {}, 0
	for _, id in votes do
		if StadiumDefinitions.Weathers[id] then
			counts[id] = (counts[id] or 0) + 1
			best = math.max(best, counts[id])
		end
	end
	local first = {}
	for _, id in StadiumDefinitions.WeatherOrder do
		if best > 0 and counts[id] == best then
			table.insert(first, id)
		end
	end
	return first[#first > 1 and rng:NextInteger(1, #first) or 1]
end

-- Les projecteurs s'allument le soir, ou par mauvais temps
function StadiumDefinitions.lightsOn(clockTime, weatherId)
	local weather = StadiumDefinitions.Weathers[weatherId]
	return clockTime >= 17.6 or clockTime <= 6.4 or (weather ~= nil and weather.precipitation ~= nil)
end

return StadiumDefinitions
