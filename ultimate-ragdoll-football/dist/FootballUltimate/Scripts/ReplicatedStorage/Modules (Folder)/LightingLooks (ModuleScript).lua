--[[
	LightingLooks (ModuleScript) — ReplicatedStorage/Modules/LightingLooks
	La lumière et les couleurs de chaque stade, reprises de la bande-annonce : toujours clair, jamais de nuit noire.
	C'est ici qu'on règle l'ambiance d'un stade ; StadiumManager applique le résultat.

	Look d'un stade :
	  sun       teinte du soleil            brightness  force du soleil
	  shade     lumière dans les ombres (la pelouse à l'ombre des tribunes doit rester lisible)
	  horizon   couleur du ciel à l'horizon  far        couleur du ciel à l'opposé du soleil
	  haze      quantité de couleur dans le ciel (0 à 10)
	  lamps     projecteurs allumés même de jour
	LightingLooks.compute(stadiumId, weatherId, clock) → { Lighting = {...}, Atmosphere = {...}, ... }
]]

local StadiumDefinitions = require(script.Parent.StadiumDefinitions)

local LightingLooks = {}

local rgb = Color3.fromRGB
local WHITE = rgb(255, 255, 255)

local DAY = {
	sun = rgb(255, 244, 222),
	brightness = 3,
	shade = rgb(150, 158, 176),
	horizon = rgb(196, 222, 250),
	far = rgb(120, 165, 225),
	haze = 1.1,
	bloom = 0.4,
}

LightingLooks.Stadiums = {
	-- Grand ciel bleu, lumière blanche
	Nova = { shade = rgb(156, 166, 188), lamps = true },
	-- Après-midi chaud sur la brique
	Cauldron = {
		sun = rgb(255, 232, 200),
		shade = rgb(162, 154, 156),
		horizon = rgb(255, 214, 178),
		far = rgb(110, 156, 225),
		haze = 1.5,
	},
	-- Ciel violet et orange, lueur de lave
	Volcano = {
		sun = rgb(255, 196, 140),
		brightness = 2.6,
		shade = rgb(196, 164, 156),
		horizon = rgb(255, 154, 84),
		far = rgb(108, 58, 142),
		haze = 2.6,
		bloom = 0.7,
		lamps = true,
	},
	-- Pierre claire, soleil doré
	Coliseum = {
		sun = rgb(255, 234, 202),
		shade = rgb(166, 158, 150),
		horizon = rgb(255, 228, 188),
		far = rgb(96, 158, 232),
		haze = 1.4,
	},
	-- Crépuscule violet et or
	Crown = {
		sun = rgb(255, 216, 158),
		brightness = 2.5,
		shade = rgb(190, 172, 188),
		horizon = rgb(255, 192, 118),
		far = rgb(96, 62, 164),
		haze = 2.4,
		bloom = 0.7,
		lamps = true,
	},
	-- Matin limpide
	Academy = { shade = rgb(158, 172, 184), horizon = rgb(214, 238, 255), far = rgb(104, 168, 238), haze = 0.8 },
	-- Ciel rose et violet entre les tours
	Skyline = {
		sun = rgb(255, 222, 226),
		brightness = 2.7,
		shade = rgb(176, 160, 190),
		horizon = rgb(255, 160, 204),
		far = rgb(104, 82, 204),
		haze = 2.4,
		bloom = 0.65,
		lamps = true,
	},
	Classic = { sun = rgb(255, 234, 204), horizon = rgb(255, 222, 190), haze = 1.4 },
	Pro = {},
	Urban = {
		sun = rgb(255, 218, 176),
		shade = rgb(164, 152, 160),
		horizon = rgb(255, 188, 134),
		far = rgb(112, 110, 190),
		haze = 2,
		lamps = true,
	},
	-- Soirée bleue : le seul stade du soir, éclairé en grand
	Night = {
		sun = rgb(206, 216, 255),
		brightness = 2.3,
		shade = rgb(148, 156, 196),
		horizon = rgb(150, 150, 226),
		far = rgb(58, 66, 150),
		haze = 2.4,
		bloom = 0.7,
		lamps = true,
	},
	International = { sun = rgb(255, 230, 196), horizon = rgb(255, 212, 172), haze = 1.6, lamps = true },
}

-- mix : part de gris dans le ciel ; light : force du soleil ; shade : lumière des ombres (le jeu reste lisible)
local WEATHER = {
	Clear = { mix = 0, light = 1, shade = 1, cover = 0.35, clouds = 0.45 },
	Cloudy = { mix = 0.35, light = 0.75, shade = 1.02, cover = 0.65, clouds = 0.55, grey = rgb(206, 214, 226) },
	Rain = { mix = 0.6, light = 0.7, shade = 1.08, cover = 0.82, clouds = 0.7, grey = rgb(158, 174, 196) },
	Storm = { mix = 0.7, light = 0.55, shade = 1.05, cover = 0.92, clouds = 0.85, grey = rgb(134, 140, 178) },
	Snow = { mix = 0.6, light = 0.75, shade = 1.05, cover = 0.7, clouds = 0.5, grey = rgb(222, 234, 250) },
	Fog = { mix = 0.6, light = 0.7, shade = 1.05, cover = 0.55, clouds = 0.5, grey = rgb(214, 220, 228) },
}

local function lookOf(stadiumId)
	return setmetatable(table.clone(LightingLooks.Stadiums[stadiumId] or {}), { __index = DAY })
end

local function scaled(color, factor)
	return Color3.new(
		math.clamp(color.R * factor, 0, 1),
		math.clamp(color.G * factor, 0, 1),
		math.clamp(color.B * factor, 0, 1)
	)
end

-- Projecteurs allumés : ambiance du soir, fin de journée ou mauvais temps
function LightingLooks.lampsOn(stadiumId, weatherId, clock)
	return lookOf(stadiumId).lamps == true or StadiumDefinitions.lightsOn(clock, weatherId)
end

-- Force des projecteurs : discrets sous le soleil, pleins quand le ciel est couvert
function LightingLooks.lampPower(weatherId)
	return 1 - 0.7 * math.clamp((WEATHER[weatherId] or WEATHER.Clear).light, 0, 1)
end

function LightingLooks.compute(stadiumId, weatherId, clock)
	local look, sky = lookOf(stadiumId), WEATHER[weatherId] or WEATHER.Clear
	local weather = StadiumDefinitions.Weathers[weatherId] or StadiumDefinitions.Weathers.Clear
	local grey = sky.grey or WHITE
	local wetSky = weather.precipitation ~= nil
	return {
		Lighting = {
			ClockTime = clock,
			Brightness = look.brightness * sky.light,
			ColorShift_Top = look.sun:Lerp(grey, sky.mix),
			OutdoorAmbient = scaled(look.shade:Lerp(grey, sky.mix * 0.3), sky.shade),
			Ambient = scaled(look.shade, 0.36), -- sous les toits et dans les tunnels
			ExposureCompensation = 0.08,
			EnvironmentDiffuseScale = 1,
			EnvironmentSpecularScale = 0.6,
		},
		Atmosphere = {
			Density = weather.density or 0.26,
			Offset = 0.1,
			Haze = math.max(look.haze, weather.haze or 0),
			Glare = wetSky and 0 or 0.25,
			Color = look.horizon:Lerp(grey, sky.mix),
			Decay = look.far:Lerp(grey, sky.mix * 0.7),
		},
		ColorCorrectionEffect = {
			Saturation = weather.snowyGrass and 0.06 or wetSky and 0.08 or 0.16,
			Contrast = 0.1,
			Brightness = 0.01,
			TintColor = WHITE:Lerp(look.horizon, 0.06),
		},
		BloomEffect = { Intensity = look.bloom, Size = 26, Threshold = 1.5 },
		SunRaysEffect = { Intensity = sky.light >= 0.75 and 0.05 or 0, Spread = 0.6 },
		Clouds = {
			Cover = sky.cover,
			Density = sky.clouds,
			Color = WHITE:Lerp(look.horizon, 0.3):Lerp(grey, sky.mix),
		},
	}
end

return LightingLooks
