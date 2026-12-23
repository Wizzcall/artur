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
	  weather     probabilités (poids) de chaque météo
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
		clock = 20.4,
		grass = { rgb(58, 152, 60), rgb(46, 130, 50) },
		surround = { color = rgb(44, 50, 66), material = Enum.Material.Concrete },
		weather = { Clear = 6, Rain = 2, Snow = 1 },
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
		dynamic = { start = 15.8, finish = 18.8 },
		grass = { rgb(66, 144, 54), rgb(56, 126, 46) },
		surround = { color = rgb(92, 90, 88), material = Enum.Material.Concrete },
		weather = { Clear = 5, Cloudy = 3, Rain = 3, Fog = 1 },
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
		clock = 21.8,
		grass = { rgb(54, 132, 52), rgb(44, 112, 44) },
		surround = { color = rgb(46, 40, 42), material = Enum.Material.Basalt },
		weather = { Clear = 6, Storm = 2, Rain = 1 },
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
		dynamic = { start = 16.2, finish = 18.2 },
		grass = { rgb(80, 150, 60), rgb(68, 132, 52) },
		surround = { color = rgb(204, 182, 138), material = Enum.Material.Sand },
		weather = { Clear = 7, Cloudy = 2 },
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
		clock = 22.2,
		grass = { rgb(56, 146, 58), rgb(44, 122, 48) },
		surround = { color = rgb(28, 24, 34), material = Enum.Material.Marble },
		weather = { Clear = 6, Snow = 1, Rain = 1 },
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
		grass = { rgb(76, 164, 66), rgb(64, 146, 56) },
		surround = { color = rgb(92, 150, 76), material = Enum.Material.Grass },
		weather = { Clear = 7, Cloudy = 2 },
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
		clock = 18.9,
		grass = { rgb(40, 136, 108), rgb(34, 120, 96) },
		surround = { color = rgb(58, 62, 78), material = Enum.Material.Concrete },
		weather = { Clear = 1 },
	},
	Classic = {
		name = "Stade classique",
		style = "Bowl",
		tiers = 6,
		roof = false,
		floodlights = false,
		scoreboard = false,
		crowd = 0.55,
		dynamic = { start = 15.5, finish = 18.6 }, -- coucher de soleil pendant le match
		grass = { rgb(62, 138, 54), rgb(54, 124, 47) },
		surround = { color = rgb(44, 92, 40), material = Enum.Material.Grass },
		standColor = rgb(70, 74, 84),
		weather = { Clear = 5, Cloudy = 3, Rain = 2 },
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
		weather = { Clear = 6, Cloudy = 3, Rain = 2, Fog = 1 },
	},
	Urban = {
		name = "Terrain urbain",
		style = "Urban",
		tiers = 0,
		roof = false,
		floodlights = false,
		scoreboard = false,
		crowd = 0.4,
		dynamic = { start = 17.4, finish = 19.6 }, -- les lampadaires s'allument en fin de match
		grass = { rgb(46, 120, 74), rgb(40, 108, 66) },
		surround = { color = rgb(58, 58, 64), material = Enum.Material.Asphalt },
		standColor = rgb(90, 90, 96),
		weather = { Clear = 4, Cloudy = 3, Rain = 3, Fog = 2 },
	},
	Night = {
		name = "Stade nocturne",
		style = "Bowl",
		tiers = 7,
		roof = false,
		floodlights = true,
		scoreboard = true,
		crowd = 0.8,
		clock = 21.5,
		grass = { rgb(52, 130, 52), rgb(44, 114, 46) },
		surround = { color = rgb(36, 70, 36), material = Enum.Material.Grass },
		standColor = rgb(40, 42, 52),
		weather = { Clear = 5, Rain = 2, Storm = 2, Fog = 1, Snow = 1 },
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
		clock = 19.8,
		grass = { rgb(60, 150, 60), rgb(50, 132, 52) },
		surround = { color = rgb(70, 72, 80), material = Enum.Material.Concrete },
		standColor = rgb(32, 36, 48),
		weather = { Clear = 6, Rain = 2, Snow = 1 },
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

StadiumDefinitions.Weathers = {
	Clear = { name = "Dégagé", drag = 1 },
	Cloudy = { name = "Nuageux", drag = 1, brightness = 0.7, haze = 2 },
	Rain = { name = "Pluie", drag = 0.85, brightness = 0.55, haze = 3, precipitation = "Rain" },
	Storm = { name = "Orage", drag = 0.8, brightness = 0.4, haze = 4, precipitation = "Rain", lightning = true },
	Snow = { name = "Neige", drag = 1.25, brightness = 0.8, haze = 2, precipitation = "Snow", snowyGrass = true },
	Fog = { name = "Brouillard", drag = 1, brightness = 0.75, haze = 6, density = 0.55 },
}

StadiumDefinitions.WeatherOrder = { "Clear", "Cloudy", "Rain", "Storm", "Snow", "Fog" }

function StadiumDefinitions.get(id)
	return StadiumDefinitions.Stadiums[id]
end

-- Tirage pondéré d'une météo autorisée par le stade
function StadiumDefinitions.rollWeather(stadium, rng)
	local total = 0
	for _, weight in stadium.weather do
		total += weight
	end
	local roll = (rng or Random.new()):NextNumber() * total
	for _, id in StadiumDefinitions.WeatherOrder do
		local weight = stadium.weather[id]
		if weight then
			roll -= weight
			if roll <= 0 then
				return id
			end
		end
	end
	return "Clear"
end

-- Les projecteurs s'allument la nuit, ou par mauvais temps
function StadiumDefinitions.lightsOn(clockTime, weatherId)
	local weather = StadiumDefinitions.Weathers[weatherId]
	return clockTime >= 17.6 or clockTime <= 6.4 or (weather ~= nil and (weather.brightness or 1) <= 0.6)
end

return StadiumDefinitions
