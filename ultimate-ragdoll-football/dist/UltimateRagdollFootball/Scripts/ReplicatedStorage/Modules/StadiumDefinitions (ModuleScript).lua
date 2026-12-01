--[[
	StadiumDefinitions (ModuleScript) — ReplicatedStorage/Modules/StadiumDefinitions
	Les 5 stades et les 6 conditions météo (serveur + client).

	Stade :
	  style       "Bowl" (tribunes en gradins) | "Urban" (terrain de quartier : grillages, immeubles, lampadaires)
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

StadiumDefinitions.Order = { "Classic", "Pro", "Urban", "Night", "International" }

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
