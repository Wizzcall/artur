--[[
	HairDefinitions (ModuleScript) — ReplicatedStorage/Modules/HairDefinitions
	Coiffures, barbes et looks complets : styles ORIGINAUX, sans nom ni visage de joueur réel.
	Les cheveux sont des ellipsoïdes placés autour de la tête (aucun asset à importer).

	Repère des pièces : tête de 1,2 stud, centre en (0, 0, 0), visage vers -Z.
	Pièce = { x, y, z, taille x, taille y, taille z, rotation x, y, z (degrés) }
]]

local HairDefinitions = {}

HairDefinitions.HeadSize = 1.2
HairDefinitions.NaturalColor = { 48, 32, 26 } -- couleur quand la teinte est « Naturelle »

local GOLDEN = 2.39996

local function piece(list, x, y, z, sx, sy, sz, rx, ry, rz)
	table.insert(list, { x, y, z, sx, sy or sx, sz or sx, rx or 0, ry or 0, rz or 0 })
end

-- Calotte qui couvre le crâne en laissant le front libre
local function cap(list, height)
	piece(list, 0, 0.2, 0.09, 1.27, 0.98 * (height or 1), 1.17)
	piece(list, 0, -0.04, 0.24, 1.2, 0.82, 0.86)
end

-- Boules réparties sur le crâne : count pièces de la taille donnée
local function cover(list, count, size, radius, lowest, frontLimit)
	for i = 0, count - 1 do
		local y = 1 - (i / count) * (1 - lowest)
		local ring = math.sqrt(math.max(0, 1 - y * y))
		local x, z = ring * math.cos(i * GOLDEN), ring * math.sin(i * GOLDEN)
		if not (z < -frontLimit and y < 0.72) then
			piece(list, x * radius, 0.06 + y * radius, 0.04 + z * radius, size * (0.9 + (i % 3) * 0.1))
		end
	end
end

local BUILD = {
	Boucles = function(list)
		cap(list)
		cover(list, 34, 0.33, 0.58, 0.05, 0.45)
	end,
	Afro = function(list)
		piece(list, 0, 0.32, 0.12, 1.62, 1.35, 1.5)
		cover(list, 30, 0.42, 0.72, -0.05, 0.4)
	end,
	Pics = function(list)
		cap(list)
		for row = 0, 3 do
			for column = -2, 2 do
				local x = column * 0.21
				local z = -0.36 + row * 0.24
				piece(
					list,
					x * 1.05,
					0.72 - math.abs(column) * 0.07,
					z,
					0.19,
					0.56,
					0.19,
					22 - row * 14,
					0,
					-column * 13
				)
			end
		end
	end,
	Crete = function(list)
		for i = 0, 6 do
			local angle = math.rad(-38 + i * 27)
			local y, z = 0.05 + math.cos(angle) * 0.68, math.sin(angle) * 0.66
			piece(list, 0, y, z, 0.2, 0.56, 0.34, math.deg(angle), 0, 0)
		end
	end,
	Tresses = function(list)
		cap(list, 0.98)
		for column = -2, 2 do
			for i = 0, 6 do
				local angle = math.rad(-46 + i * 25)
				local radius = 0.62 - math.abs(column) * 0.035
				piece(
					list,
					column * 0.2,
					0.05 + math.cos(angle) * radius,
					math.sin(angle) * radius,
					0.15,
					0.13,
					0.25,
					math.deg(angle),
					0,
					0
				)
			end
			piece(list, column * 0.17, -0.42, 0.6, 0.13, 0.42, 0.13, -8, 0, column * 3)
		end
	end,
	Dreads = function(list)
		cap(list)
		for i = 0, 15 do
			local angle = math.rad(-12 + i * 13.6) -- arrière et côtés
			local x, z = math.cos(angle), math.sin(angle)
			local length = 0.72 + (i % 3) * 0.12
			piece(list, x * 0.62, -0.1 - (i % 2) * 0.05, z * 0.56 + 0.08, 0.17, length, 0.17, z * -8, 0, x * 9)
		end
		for column = -2, 2 do
			piece(list, column * 0.2, 0.66 - math.abs(column) * 0.05, 0.02, 0.19, 0.18, 0.86, 8, 0, 0)
		end
	end,
	Chignon = function(list)
		cap(list, 0.98)
		piece(list, 0, 0.74, 0.34, 0.44, 0.38, 0.44)
		piece(list, 0, 0.6, 0.3, 0.3, 0.16, 0.3)
	end,
	NuqueLongue = function(list)
		cap(list)
		for column = -2, 2 do
			piece(list, column * 0.2, -0.42, 0.56, 0.26, 0.72, 0.24, -14, 0, column * 5)
			piece(list, column * 0.2, 0.6 - math.abs(column) * 0.06, -0.34, 0.26, 0.24, 0.44, -28, column * 8, 0)
		end
	end,
	Brosse = function(list)
		piece(list, 0, 0.14, 0.12, 1.23, 0.9, 1.12)
		for column = -2, 2 do
			for row = -2, 2 do
				piece(list, column * 0.19, 0.66 - math.abs(column) * 0.025, row * 0.18 + 0.02, 0.24, 0.34, 0.24)
			end
		end
	end,
	Meche = function(list)
		cap(list)
		for i = 0, 5 do
			piece(list, -0.36 + i * 0.15, 0.66 - math.abs(i - 2.5) * 0.045, -0.24, 0.27, 0.27, 0.74, 14, 24, 0)
		end
	end,
	-- Barbes : bas du visage (z négatif), bouche dégagée
	Courte = function(list)
		for i = -4, 4 do
			local angle = math.rad(i * 19)
			piece(
				list,
				math.sin(angle) * 0.53,
				-0.33 - math.cos(angle) * 0.12,
				-math.cos(angle) * 0.49,
				0.24,
				0.22,
				0.12,
				0,
				-i * 19,
				0
			)
		end
	end,
	Pleine = function(list)
		for i = -4, 4 do
			local angle = math.rad(i * 20)
			piece(
				list,
				math.sin(angle) * 0.54,
				-0.36 - math.cos(angle) * 0.14,
				-math.cos(angle) * 0.5,
				0.3,
				0.42,
				0.2,
				0,
				-i * 20,
				0
			)
		end
		piece(list, 0, -0.62, -0.38, 0.5, 0.34, 0.32)
		piece(list, -0.13, -0.2, -0.585, 0.26, 0.09, 0.09, 0, 0, 12)
		piece(list, 0.13, -0.2, -0.585, 0.26, 0.09, 0.09, 0, 0, -12)
	end,
	Moustache = function(list)
		piece(list, -0.14, -0.2, -0.585, 0.3, 0.11, 0.1, 0, 0, 14)
		piece(list, 0.14, -0.2, -0.585, 0.3, 0.11, 0.1, 0, 0, -14)
	end,
	Bouc = function(list)
		piece(list, 0, -0.5, -0.45, 0.26, 0.3, 0.2)
		piece(list, 0, -0.4, -0.52, 0.16, 0.12, 0.1)
	end,
}

HairDefinitions.Hairstyles = {
	Chauve = { name = "Chauve", price = 0, order = 1 },
	Rase = { name = "Crâne rasé", price = 0, order = 2 },
	Avatar = { name = "Celle de mon avatar", price = 0, order = 3 },
	Brosse = { name = "Brosse", price = 400 },
	Meche = { name = "Mèche", price = 500 },
	Pics = { name = "Pics", price = 500 },
	Boucles = { name = "Boucles", price = 600 },
	NuqueLongue = { name = "Nuque longue", price = 600 },
	Chignon = { name = "Chignon", price = 700 },
	Tresses = { name = "Tresses plaquées", price = 800 },
	Dreads = { name = "Dreads", price = 800 },
	Crete = { name = "Crête", price = 900 },
	Afro = { name = "Afro", price = 900 },
}

HairDefinitions.Beards = {
	None = { name = "Sans barbe", price = 0, order = 1 },
	Moustache = { name = "Moustache", price = 250 },
	Bouc = { name = "Bouc", price = 250 },
	Courte = { name = "Barbe courte", price = 350 },
	Pleine = { name = "Barbe pleine", price = 450 },
}

-- Looks complets : un type de joueur. Les acheter débloque définitivement chacune de leurs pièces.
HairDefinitions.Looks = {
	Buteur = {
		name = "Le Buteur",
		price = 1100,
		wear = {
			Hairstyle = "Pics",
			HairTint = "Blond",
			Beard = "None",
			Shoes = "Gold",
			Accessories = { "Wristbands" },
		},
	},
	Magicien = {
		name = "Le Magicien",
		price = 1000,
		wear = {
			Hairstyle = "Boucles",
			HairTint = "Black",
			Beard = "Moustache",
			Shoes = "Pink",
			Accessories = { "Headband" },
		},
	},
	Mur = {
		name = "Le Mur",
		price = 600,
		wear = {
			Hairstyle = "Rase",
			HairTint = "Black",
			Beard = "Pleine",
			Shoes = "Black",
			Accessories = { "Wristbands" },
		},
	},
	Fusee = {
		name = "La Fusée",
		price = 1100,
		wear = { Hairstyle = "Crete", HairTint = "Red", Beard = "None", Shoes = "Fire", Accessories = {} },
	},
	Capitaine = {
		name = "Le Capitaine",
		price = 1000,
		wear = {
			Hairstyle = "Meche",
			HairTint = "Black",
			Beard = "Courte",
			Shoes = "White",
			Accessories = { "Captain" },
		},
	},
	Maestro = {
		name = "Le Maestro",
		price = 1300,
		wear = {
			Hairstyle = "Chignon",
			HairTint = "None",
			Beard = "Courte",
			Shoes = "Chrome",
			Accessories = { "Headband" },
		},
	},
	Legende = {
		name = "La Légende",
		price = 1300,
		wear = { Hairstyle = "Afro", HairTint = "Black", Beard = "Bouc", Shoes = "Gold", Accessories = {} },
	},
	Rebelle = {
		name = "Le Rebelle",
		price = 1300,
		wear = {
			Hairstyle = "Dreads",
			HairTint = "Silver",
			Beard = "None",
			Shoes = "Neon",
			Accessories = { "NeckWarmer" },
		},
	},
}

-- Liste des pièces d'une coiffure ou d'une barbe (vide : crâne rasé, sans barbe, cheveux de l'avatar)
function HairDefinitions.build(id)
	local list = {}
	if BUILD[id] then
		BUILD[id](list)
	end
	return list
end

return HairDefinitions
