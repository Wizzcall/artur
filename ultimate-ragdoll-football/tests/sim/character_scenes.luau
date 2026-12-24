-- Personnages dessinés par character_dump : { nom, position, orientation, réglages }
local roblox = require("@lune/roblox")
local V3, rgb = roblox.Vector3, roblox.Color3.fromRGB
return function(Motion, _rig)
	local function pose(values)
		local state = { time = 0.4, phase = 0, speed = 0, turning = 0, airborne = 0, keeper = false, charge = 0 }
		for key, value in values do
			state[key] = value
		end
		return Motion.pose(state)
	end
	local S = { rgb(141, 85, 52), rgb(224, 172, 132), rgb(92, 58, 40), rgb(198, 134, 92), rgb(244, 204, 172) }
	return {
		{ "ENZO", V3.new(-9, 3, 0), math.pi, { skin = S[1], nation = "FRA", pose = pose({}), mood = "Calme" } },
		{
			"ILYES",
			V3.new(-5.4, 3, 0),
			math.pi,
			{
				skin = S[2],
				nation = "BRA",
				look = { Hairstyle = "Boucles", Number = 9, Shoes = "Fire" },
				pose = pose({ speed = 24, phase = 1.2 }),
				mood = "Concentre",
			},
		},
		{
			"OUMAR",
			V3.new(-1.8, 3, 0),
			math.pi + 0.7,
			{
				skin = S[3],
				look = { Outfit = "Classic", Pattern = "Stripes", Number = 7, Hairstyle = "Crete", Shoes = "Gold" },
				color = rgb(18, 70, 200),
				pose = pose({ gesture = "Shot", gestureTime = 0.24 }),
				mood = "Joie",
			},
		},
		{
			"TOMAS",
			V3.new(1.8, 3, 0),
			math.pi,
			{
				skin = S[4],
				look = { Accessories = { "Gloves" }, Accent = "Black" },
				color = rgb(216, 224, 32),
				pose = pose({ keeper = true }),
				mood = "Choc",
			},
		},
		{
			"KENAN",
			V3.new(5.4, 3, 0),
			0,
			{
				skin = S[5],
				look = { ShowName = true, Number = 10, Outfit = "PHX", Hairstyle = "Meche" },
				pose = pose({ speed = 14, phase = 4 }),
				mood = "Decu",
			},
		},
		{
			"SACHA",
			V3.new(9, 3, 0),
			math.pi - 0.6,
			{
				skin = S[2],
				nation = "ARG",
				look = { Outfit = "PHX", Hairstyle = "Dreads", Beard = "Courte" },
				pose = pose({ charge = 1 }),
				mood = "Decu",
			},
		},
	}
end
