--[[
	NationData (ModuleScript) — ReplicatedStorage/Modules/NationData
	SOURCE UNIQUE des nations, drapeaux et maillots :
	  - lue par le jeu (drapeaux dessinés en interface, couleurs d'équipe, maillots de secours)
	  - exportée par tools/export_kits.luau (Lune) pour générer les images des maillots (tools/make_kits.py)

	Droits : noms de pays et drapeaux uniquement. AUCUN écusson de fédération, nom de club réel,
	logo d'équipementier ou de sponsor. Les maillots sont des créations ORIGINALES aux couleurs nationales.

	Couleurs : { R, G, B } (0-255).
	Drapeau :
	  base   = { kind = "V" | "H", colors = {...}, weights = {...}? }   bandes verticales / horizontales
	         | { kind = "Solid", color }
	         | { kind = "Nordic", bg, cross, inner? }                   croix scandinave
	         | { kind = "Cross", bg, cross }                             croix centrée
	  extras = formes par-dessus, positions relatives (x, y de 0 à 1 ; r = rayon relatif à la HAUTEUR) :
	         { shape = "circle" | "star" | "crescent" | "diamond" | "canton" | "checker" | "dots", ... }
	Maillot : shirt (couleur principale), trim (col et poignets), pattern, accent (couleur du motif),
	          shorts, socks.
	Nations : motif = dessin original du pays (tools/make_kit_preview.py), layout = placement sur la
	tenue domicile (full, fade, band, sides). La tenue extérieure le porte en entier et contrasté.
	legend = 3e tenue, sombre et or, calculée plus bas depuis legendColor (à débloquer, cosmétique).
	Motifs de base : Plain, Stripes, Band, Hoops, Sash, Halves, Checks, Chevron, Pinstripes.
]]

local NationData = {}

local WHITE = { 245, 245, 245 }
local BLACK = { 22, 22, 26 }
local NAVY = { 20, 34, 84 }

NationData.Nations = {
	{
		id = "FRA",
		name = "France",
		motif = "Lattice",
		motifName = "Poutrelles",
		layout = "fade",
		legendColor = { 10, 16, 48 },
		flag = { base = { kind = "V", colors = { { 0, 38, 84 }, { 255, 255, 255 }, { 237, 41, 57 } } } },
		home = { shirt = { 22, 40, 98 }, trim = WHITE, pattern = "Plain", shorts = WHITE, socks = { 200, 30, 45 } },
		away = { shirt = WHITE, trim = { 22, 40, 98 }, pattern = "Plain", shorts = { 22, 40, 98 }, socks = WHITE },
	},
	{
		id = "BRA",
		name = "Brésil",
		motif = "Leaves",
		motifName = "Feuilles tropicales",
		layout = "sides",
		legendColor = { 4, 44, 24 },
		flag = {
			base = { kind = "Solid", color = { 0, 155, 58 } },
			extras = {
				{ shape = "diamond", color = { 254, 223, 0 }, x = 0.5, y = 0.5, w = 0.82, h = 0.78 },
				{ shape = "circle", color = { 0, 39, 118 }, x = 0.5, y = 0.5, r = 0.24 },
			},
		},
		home = {
			shirt = { 252, 209, 22 },
			trim = { 0, 140, 60 },
			pattern = "Plain",
			shorts = { 18, 60, 160 },
			socks = WHITE,
		},
		away = {
			shirt = { 18, 60, 160 },
			trim = { 252, 209, 22 },
			pattern = "Plain",
			shorts = WHITE,
			socks = { 18, 60, 160 },
		},
	},
	{
		id = "ARG",
		name = "Argentine",
		motif = "Rays",
		motifName = "Rayons de soleil",
		layout = "full",
		legendColor = { 12, 30, 56 },
		flag = {
			base = { kind = "H", colors = { { 116, 172, 223 }, { 255, 255, 255 }, { 116, 172, 223 } } },
			extras = { { shape = "circle", color = { 246, 180, 14 }, x = 0.5, y = 0.5, r = 0.1 } },
		},
		home = {
			shirt = WHITE,
			trim = BLACK,
			pattern = "Stripes",
			accent = { 116, 172, 223 },
			shorts = BLACK,
			socks = WHITE,
		},
		away = { shirt = NAVY, trim = { 116, 172, 223 }, pattern = "Plain", shorts = NAVY, socks = NAVY },
	},
	{
		id = "GER",
		name = "Allemagne",
		motif = "Shards",
		motifName = "Éclats",
		layout = "fade",
		legendColor = { 18, 18, 20 },
		flag = { base = { kind = "H", colors = { BLACK, { 221, 0, 0 }, { 255, 206, 0 } } } },
		home = { shirt = WHITE, trim = BLACK, pattern = "Plain", shorts = BLACK, socks = WHITE },
		away = {
			shirt = BLACK,
			trim = { 221, 0, 0 },
			pattern = "Plain",
			accent = { 255, 206, 0 },
			shorts = BLACK,
			socks = BLACK,
		},
	},
	{
		id = "ESP",
		name = "Espagne",
		motif = "Fans",
		motifName = "Éventails",
		layout = "fade",
		legendColor = { 60, 6, 14 },
		flag = {
			base = { kind = "H", colors = { { 170, 21, 27 }, { 241, 191, 0 }, { 170, 21, 27 } }, weights = { 1, 2, 1 } },
		},
		home = { shirt = { 190, 20, 30 }, trim = { 241, 191, 0 }, pattern = "Plain", shorts = NAVY, socks = NAVY },
		away = {
			shirt = WHITE,
			trim = { 190, 20, 30 },
			pattern = "Plain",
			accent = { 241, 191, 0 },
			shorts = WHITE,
			socks = WHITE,
		},
	},
	{
		id = "ITA",
		name = "Italie",
		motif = "Laurel",
		motifName = "Lauriers",
		layout = "sides",
		legendColor = { 8, 24, 64 },
		flag = { base = { kind = "V", colors = { { 0, 146, 70 }, { 255, 255, 255 }, { 206, 43, 55 } } } },
		home = { shirt = { 30, 90, 190 }, trim = WHITE, pattern = "Plain", shorts = WHITE, socks = { 30, 90, 190 } },
		away = { shirt = WHITE, trim = { 30, 90, 190 }, pattern = "Plain", shorts = { 30, 90, 190 }, socks = WHITE },
	},
	{
		id = "ENG",
		name = "Angleterre",
		motif = "Roses",
		motifName = "Roses",
		layout = "fade",
		legendColor = { 30, 14, 40 },
		flag = { base = { kind = "Cross", bg = { 255, 255, 255 }, cross = { 206, 17, 36 } } },
		home = { shirt = WHITE, trim = NAVY, pattern = "Plain", shorts = NAVY, socks = WHITE },
		away = {
			shirt = { 196, 20, 40 },
			trim = WHITE,
			pattern = "Plain",
			shorts = { 196, 20, 40 },
			socks = { 196, 20, 40 },
		},
	},
	{
		id = "POR",
		name = "Portugal",
		motif = "Azulejo",
		motifName = "Azulejos",
		layout = "full",
		legendColor = { 48, 6, 22 },
		flag = {
			base = { kind = "V", colors = { { 0, 102, 0 }, { 255, 0, 0 } }, weights = { 2, 3 } },
			extras = { { shape = "circle", color = { 255, 210, 0 }, x = 0.4, y = 0.5, r = 0.2 } },
		},
		home = {
			shirt = { 160, 16, 36 },
			trim = { 0, 110, 50 },
			pattern = "Plain",
			shorts = { 0, 110, 50 },
			socks = { 160, 16, 36 },
		},
		away = {
			shirt = WHITE,
			trim = { 160, 16, 36 },
			pattern = "Plain",
			accent = { 235, 235, 235 },
			shorts = WHITE,
			socks = WHITE,
		},
	},
	{
		id = "NED",
		name = "Pays-Bas",
		motif = "Tulips",
		motifName = "Tulipes",
		layout = "fade",
		legendColor = { 66, 28, 4 },
		flag = { base = { kind = "H", colors = { { 174, 28, 40 }, { 255, 255, 255 }, { 33, 70, 139 } } } },
		home = {
			shirt = { 255, 120, 0 },
			trim = BLACK,
			pattern = "Plain",
			shorts = { 255, 120, 0 },
			socks = { 255, 120, 0 },
		},
		away = { shirt = NAVY, trim = { 255, 120, 0 }, pattern = "Plain", shorts = NAVY, socks = NAVY },
	},
	{
		id = "BEL",
		name = "Belgique",
		motif = "Facets",
		motifName = "Diamants taillés",
		layout = "full",
		legendColor = { 26, 14, 10 },
		flag = { base = { kind = "V", colors = { BLACK, { 253, 218, 36 }, { 239, 51, 64 } } } },
		home = {
			shirt = { 200, 20, 30 },
			trim = { 253, 218, 36 },
			pattern = "Plain",
			shorts = BLACK,
			socks = { 200, 20, 30 },
		},
		away = {
			shirt = WHITE,
			trim = BLACK,
			pattern = "Plain",
			accent = { 253, 218, 36 },
			shorts = WHITE,
			socks = WHITE,
		},
	},
	{
		id = "CRO",
		name = "Croatie",
		motif = "Ripples",
		motifName = "Vagues adriatiques",
		layout = "full",
		legendColor = { 14, 18, 66 },
		flag = {
			base = { kind = "H", colors = { { 255, 0, 0 }, { 255, 255, 255 }, { 23, 23, 150 } } },
			extras = {
				{
					shape = "checker",
					colors = { { 255, 0, 0 }, { 255, 255, 255 } },
					x = 0.5,
					y = 0.5,
					size = 0.36,
					cells = 4,
				},
			},
		},
		home = {
			shirt = WHITE,
			trim = { 220, 20, 30 },
			pattern = "Checks",
			accent = { 220, 20, 30 },
			shorts = WHITE,
			socks = { 23, 40, 150 },
		},
		away = {
			shirt = { 23, 40, 150 },
			trim = WHITE,
			pattern = "Plain",
			shorts = { 23, 40, 150 },
			socks = { 23, 40, 150 },
		},
	},
	{
		id = "MAR",
		name = "Maroc",
		motif = "Zellige",
		motifName = "Zellige",
		layout = "full",
		legendColor = { 4, 46, 30 },
		flag = {
			base = { kind = "Solid", color = { 193, 39, 45 } },
			extras = { { shape = "star", color = { 0, 98, 51 }, x = 0.5, y = 0.5, r = 0.24 } },
		},
		home = {
			shirt = { 193, 30, 40 },
			trim = { 0, 110, 55 },
			pattern = "Plain",
			shorts = { 0, 110, 55 },
			socks = { 193, 30, 40 },
		},
		away = { shirt = WHITE, trim = { 193, 30, 40 }, pattern = "Plain", shorts = WHITE, socks = WHITE },
	},
	{
		id = "SEN",
		name = "Sénégal",
		motif = "Dunes",
		motifName = "Dunes",
		layout = "fade",
		legendColor = { 6, 50, 34 },
		flag = {
			base = { kind = "V", colors = { { 0, 133, 63 }, { 253, 239, 66 }, { 227, 27, 35 } } },
			extras = { { shape = "star", color = { 0, 133, 63 }, x = 0.5, y = 0.5, r = 0.15 } },
		},
		home = { shirt = WHITE, trim = { 0, 133, 63 }, pattern = "Plain", shorts = WHITE, socks = WHITE },
		away = {
			shirt = { 0, 133, 63 },
			trim = { 253, 239, 66 },
			pattern = "Plain",
			shorts = { 0, 133, 63 },
			socks = { 0, 133, 63 },
		},
	},
	{
		id = "ALG",
		name = "Algérie",
		motif = "Berber",
		motifName = "Losanges berbères",
		layout = "band",
		legendColor = { 4, 40, 28 },
		flag = {
			base = { kind = "V", colors = { { 0, 98, 51 }, { 255, 255, 255 } } },
			extras = {
				{ shape = "crescent", color = { 210, 16, 52 }, x = 0.52, y = 0.5, r = 0.25, side = "left" },
				{ shape = "star", color = { 210, 16, 52 }, x = 0.58, y = 0.5, r = 0.1 },
			},
		},
		home = { shirt = WHITE, trim = { 0, 110, 55 }, pattern = "Plain", shorts = WHITE, socks = WHITE },
		away = {
			shirt = { 0, 110, 55 },
			trim = WHITE,
			pattern = "Plain",
			shorts = { 0, 110, 55 },
			socks = { 0, 110, 55 },
		},
	},
	{
		id = "TUN",
		name = "Tunisie",
		motif = "Kilim",
		motifName = "Kilim",
		layout = "band",
		legendColor = { 62, 6, 14 },
		flag = {
			base = { kind = "Solid", color = { 231, 0, 19 } },
			extras = {
				{ shape = "circle", color = { 255, 255, 255 }, x = 0.5, y = 0.5, r = 0.25 },
				{ shape = "crescent", color = { 231, 0, 19 }, x = 0.49, y = 0.5, r = 0.19, side = "left" },
				{ shape = "star", color = { 231, 0, 19 }, x = 0.53, y = 0.5, r = 0.09 },
			},
		},
		home = { shirt = { 210, 16, 30 }, trim = WHITE, pattern = "Plain", shorts = WHITE, socks = { 210, 16, 30 } },
		away = { shirt = WHITE, trim = { 210, 16, 30 }, pattern = "Plain", shorts = { 210, 16, 30 }, socks = WHITE },
	},
	{
		id = "CIV",
		name = "Côte d'Ivoire",
		motif = "Rings",
		motifName = "Cercles de tissu",
		layout = "full",
		legendColor = { 58, 26, 4 },
		flag = { base = { kind = "V", colors = { { 247, 127, 0 }, { 255, 255, 255 }, { 0, 158, 96 } } } },
		home = {
			shirt = { 247, 127, 0 },
			trim = { 0, 140, 80 },
			pattern = "Plain",
			shorts = WHITE,
			socks = { 0, 140, 80 },
		},
		away = { shirt = WHITE, trim = { 247, 127, 0 }, pattern = "Plain", shorts = { 0, 140, 80 }, socks = WHITE },
	},
	{
		id = "CMR",
		name = "Cameroun",
		motif = "Claws",
		motifName = "Griffes",
		layout = "full",
		legendColor = { 4, 42, 32 },
		flag = {
			base = { kind = "V", colors = { { 0, 122, 94 }, { 206, 17, 38 }, { 252, 209, 22 } } },
			extras = { { shape = "star", color = { 252, 209, 22 }, x = 0.5, y = 0.5, r = 0.14 } },
		},
		home = {
			shirt = { 0, 122, 80 },
			trim = { 252, 209, 22 },
			pattern = "Plain",
			shorts = { 206, 17, 38 },
			socks = { 252, 209, 22 },
		},
		away = {
			shirt = { 252, 209, 22 },
			trim = { 0, 122, 80 },
			pattern = "Plain",
			shorts = { 0, 122, 80 },
			socks = { 252, 209, 22 },
		},
	},
	{
		id = "NGA",
		name = "Nigeria",
		motif = "Weave",
		motifName = "Tressage",
		layout = "full",
		legendColor = { 4, 48, 30 },
		flag = { base = { kind = "V", colors = { { 0, 135, 81 }, { 255, 255, 255 }, { 0, 135, 81 } } } },
		home = {
			shirt = { 0, 150, 85 },
			trim = WHITE,
			pattern = "Plain",
			accent = { 140, 220, 120 },
			shorts = { 0, 150, 85 },
			socks = { 0, 150, 85 },
		},
		away = { shirt = WHITE, trim = { 0, 150, 85 }, pattern = "Plain", shorts = WHITE, socks = WHITE },
	},
	{
		id = "GHA",
		name = "Ghana",
		motif = "Kente",
		motifName = "Kente",
		layout = "band",
		legendColor = { 20, 18, 14 },
		flag = {
			base = { kind = "H", colors = { { 206, 17, 38 }, { 252, 209, 22 }, { 0, 107, 63 } } },
			extras = { { shape = "star", color = BLACK, x = 0.5, y = 0.5, r = 0.15 } },
		},
		home = { shirt = WHITE, trim = BLACK, pattern = "Plain", shorts = WHITE, socks = WHITE },
		away = {
			shirt = { 206, 17, 38 },
			trim = { 252, 209, 22 },
			pattern = "Plain",
			shorts = { 206, 17, 38 },
			socks = { 0, 107, 63 },
		},
	},
	{
		id = "EGY",
		name = "Égypte",
		motif = "Pyramids",
		motifName = "Pyramides",
		layout = "fade",
		legendColor = { 30, 22, 10 },
		flag = {
			base = { kind = "H", colors = { { 206, 17, 38 }, { 255, 255, 255 }, BLACK } },
			extras = { { shape = "circle", color = { 192, 147, 0 }, x = 0.5, y = 0.5, r = 0.1 } },
		},
		home = { shirt = { 200, 16, 32 }, trim = WHITE, pattern = "Plain", shorts = WHITE, socks = BLACK },
		away = { shirt = WHITE, trim = { 200, 16, 32 }, pattern = "Plain", shorts = BLACK, socks = WHITE },
	},
	{
		id = "MEX",
		name = "Mexique",
		motif = "Fret",
		motifName = "Frises à degrés",
		layout = "band",
		legendColor = { 6, 44, 32 },
		flag = {
			base = { kind = "V", colors = { { 0, 104, 71 }, { 255, 255, 255 }, { 206, 17, 38 } } },
			extras = { { shape = "circle", color = { 140, 90, 40 }, x = 0.5, y = 0.5, r = 0.12 } },
		},
		home = {
			shirt = { 0, 110, 70 },
			trim = { 206, 17, 38 },
			pattern = "Plain",
			shorts = WHITE,
			socks = { 206, 17, 38 },
		},
		away = {
			shirt = BLACK,
			trim = { 0, 150, 90 },
			pattern = "Plain",
			accent = { 0, 110, 70 },
			shorts = BLACK,
			socks = BLACK,
		},
	},
	{
		id = "USA",
		name = "États-Unis",
		motif = "Stars",
		motifName = "Pluie d'étoiles",
		layout = "fade",
		legendColor = { 10, 16, 46 },
		flag = {
			base = {
				kind = "H",
				colors = {
					{ 178, 34, 52 },
					WHITE,
					{ 178, 34, 52 },
					WHITE,
					{ 178, 34, 52 },
					WHITE,
					{ 178, 34, 52 },
					WHITE,
					{ 178, 34, 52 },
					WHITE,
					{ 178, 34, 52 },
					WHITE,
					{ 178, 34, 52 },
				},
			},
			extras = {
				{ shape = "canton", color = { 60, 59, 110 }, w = 0.4, h = 0.54 },
				{ shape = "dots", color = WHITE, x = 0, y = 0, w = 0.4, h = 0.54, columns = 6, rows = 5 },
			},
		},
		home = { shirt = WHITE, trim = NAVY, pattern = "Plain", shorts = NAVY, socks = WHITE },
		away = {
			shirt = NAVY,
			trim = { 178, 34, 52 },
			pattern = "Plain",
			accent = { 40, 54, 110 },
			shorts = NAVY,
			socks = NAVY,
		},
	},
	{
		id = "JPN",
		name = "Japon",
		motif = "Seigaiha",
		motifName = "Vagues seigaiha",
		layout = "fade",
		legendColor = { 10, 14, 44 },
		flag = {
			base = { kind = "Solid", color = { 255, 255, 255 } },
			extras = { { shape = "circle", color = { 188, 0, 45 }, x = 0.5, y = 0.5, r = 0.3 } },
		},
		home = {
			shirt = { 20, 40, 120 },
			trim = { 188, 0, 45 },
			pattern = "Plain",
			shorts = WHITE,
			socks = { 20, 40, 120 },
		},
		away = { shirt = WHITE, trim = { 20, 40, 120 }, pattern = "Plain", shorts = WHITE, socks = WHITE },
	},
	{
		id = "URU",
		name = "Uruguay",
		motif = "Horizon",
		motifName = "Soleil levant",
		layout = "fade",
		legendColor = { 12, 34, 56 },
		flag = {
			base = {
				kind = "H",
				colors = {
					WHITE,
					{ 0, 56, 168 },
					WHITE,
					{ 0, 56, 168 },
					WHITE,
					{ 0, 56, 168 },
					WHITE,
					{ 0, 56, 168 },
					WHITE,
				},
			},
			extras = {
				{ shape = "canton", color = WHITE, w = 0.36, h = 0.56 },
				{ shape = "circle", color = { 252, 209, 22 }, x = 0.18, y = 0.28, r = 0.13 },
			},
		},
		home = { shirt = { 105, 170, 230 }, trim = BLACK, pattern = "Plain", shorts = BLACK, socks = BLACK },
		away = { shirt = WHITE, trim = { 105, 170, 230 }, pattern = "Plain", shorts = WHITE, socks = WHITE },
	},
	{
		id = "COL",
		name = "Colombie",
		motif = "Mochila",
		motifName = "Tissage mochila",
		layout = "band",
		legendColor = { 10, 20, 58 },
		flag = {
			base = { kind = "H", colors = { { 252, 209, 22 }, { 0, 56, 147 }, { 206, 17, 38 } }, weights = { 2, 1, 1 } },
		},
		home = {
			shirt = { 252, 209, 22 },
			trim = { 0, 56, 147 },
			pattern = "Plain",
			shorts = { 0, 56, 147 },
			socks = WHITE,
		},
		away = {
			shirt = { 190, 20, 40 },
			trim = { 252, 209, 22 },
			pattern = "Plain",
			shorts = { 190, 20, 40 },
			socks = { 190, 20, 40 },
		},
	},
	{
		id = "SUI",
		name = "Suisse",
		motif = "Mountains",
		motifName = "Sommets",
		layout = "fade",
		legendColor = { 46, 8, 12 },
		flag = { base = { kind = "Cross", bg = { 218, 41, 28 }, cross = { 255, 255, 255 }, short = true } },
		home = { shirt = { 210, 20, 30 }, trim = WHITE, pattern = "Plain", shorts = WHITE, socks = { 210, 20, 30 } },
		away = { shirt = WHITE, trim = { 210, 20, 30 }, pattern = "Plain", shorts = WHITE, socks = WHITE },
	},
	{
		id = "SWE",
		name = "Suède",
		motif = "Aurora",
		motifName = "Aurore boréale",
		layout = "full",
		legendColor = { 6, 24, 52 },
		flag = { base = { kind = "Nordic", bg = { 0, 106, 167 }, cross = { 254, 204, 0 } } },
		home = {
			shirt = { 254, 204, 0 },
			trim = { 0, 90, 160 },
			pattern = "Plain",
			shorts = { 0, 90, 160 },
			socks = { 254, 204, 0 },
		},
		away = {
			shirt = { 0, 90, 160 },
			trim = { 254, 204, 0 },
			pattern = "Plain",
			shorts = { 0, 90, 160 },
			socks = { 0, 90, 160 },
		},
	},
	{
		id = "DEN",
		name = "Danemark",
		motif = "Knit",
		motifName = "Maille nordique",
		layout = "band",
		legendColor = { 52, 8, 18 },
		flag = { base = { kind = "Nordic", bg = { 200, 16, 46 }, cross = { 255, 255, 255 } } },
		home = { shirt = { 200, 16, 46 }, trim = WHITE, pattern = "Plain", shorts = WHITE, socks = { 200, 16, 46 } },
		away = { shirt = WHITE, trim = { 200, 16, 46 }, pattern = "Plain", shorts = { 200, 16, 46 }, socks = WHITE },
	},
	{
		id = "POL",
		name = "Pologne",
		motif = "Feathers",
		motifName = "Plumes",
		layout = "sides",
		legendColor = { 56, 8, 20 },
		flag = { base = { kind = "H", colors = { { 255, 255, 255 }, { 220, 20, 60 } } } },
		home = { shirt = WHITE, trim = { 220, 20, 60 }, pattern = "Plain", shorts = { 220, 20, 60 }, socks = WHITE },
		away = {
			shirt = { 220, 20, 60 },
			trim = WHITE,
			pattern = "Plain",
			shorts = { 220, 20, 60 },
			socks = { 220, 20, 60 },
		},
	},
	{
		id = "TUR",
		name = "Turquie",
		motif = "Carpet",
		motifName = "Tapis",
		layout = "full",
		legendColor = { 60, 6, 12 },
		flag = {
			base = { kind = "Solid", color = { 227, 10, 23 } },
			extras = {
				{ shape = "crescent", color = { 255, 255, 255 }, x = 0.4, y = 0.5, r = 0.25, side = "left" },
				{ shape = "star", color = { 255, 255, 255 }, x = 0.55, y = 0.5, r = 0.1 },
			},
		},
		home = {
			shirt = { 210, 10, 25 },
			trim = WHITE,
			pattern = "Plain",
			shorts = { 210, 10, 25 },
			socks = { 210, 10, 25 },
		},
		away = { shirt = WHITE, trim = { 210, 10, 25 }, pattern = "Plain", shorts = WHITE, socks = WHITE },
	},
	{
		id = "UKR",
		name = "Ukraine",
		motif = "Stitch",
		motifName = "Broderie au point de croix",
		layout = "band",
		legendColor = { 8, 22, 58 },
		flag = { base = { kind = "H", colors = { { 0, 87, 183 }, { 255, 215, 0 } } } },
		home = {
			shirt = { 255, 215, 0 },
			trim = { 0, 87, 183 },
			pattern = "Plain",
			shorts = { 255, 215, 0 },
			socks = { 255, 215, 0 },
		},
		away = {
			shirt = { 0, 87, 183 },
			trim = { 255, 215, 0 },
			pattern = "Plain",
			shorts = { 0, 87, 183 },
			socks = { 0, 87, 183 },
		},
	},
	{
		id = "IRL",
		name = "Irlande",
		motif = "Knots",
		motifName = "Entrelacs",
		layout = "sides",
		legendColor = { 4, 42, 24 },
		flag = { base = { kind = "V", colors = { { 22, 155, 98 }, { 255, 255, 255 }, { 255, 136, 62 } } } },
		home = { shirt = { 0, 140, 75 }, trim = WHITE, pattern = "Plain", shorts = WHITE, socks = { 0, 140, 75 } },
		away = { shirt = WHITE, trim = { 255, 136, 62 }, pattern = "Plain", shorts = { 0, 140, 75 }, socks = WHITE },
	},
}

local GOLD = { 236, 190, 82 }
NationData.LegendPrice = 1500 -- crédits
for _, nation in NationData.Nations do
	nation.legend = {
		shirt = nation.legendColor,
		trim = GOLD,
		pattern = "Plain",
		shorts = nation.legendColor,
		socks = GOLD,
	}
end

-- Équipes de grandes villes : le NOM DE LA VILLE et des couleurs proches de la réalité, rien d'autre
-- (aucun écusson, sponsor, équipementier ni nom officiel de club). Même structure qu'une nation.
NationData.Cities = {
	{
		id = "VPAR",
		name = "Paris",
		city = true,
		flag = { base = { kind = "V", colors = { { 12, 31, 71 }, { 211, 23, 46 } } } },
		home = {
			shirt = { 12, 31, 71 },
			trim = { 255, 255, 255 },
			pattern = "Band",
			accent = { 211, 23, 46 },
			number = { 255, 255, 255 },
			shorts = { 12, 31, 71 },
			socks = { 12, 31, 71 },
		},
		away = {
			shirt = { 244, 244, 242 },
			trim = { 12, 31, 71 },
			pattern = "Plain",
			number = { 12, 31, 71 },
			shorts = { 244, 244, 242 },
			socks = { 244, 244, 242 },
		},
	},
	{
		id = "VMAR",
		name = "Marseille",
		city = true,
		flag = { base = { kind = "V", colors = { { 247, 248, 248 }, { 47, 174, 224 } } } },
		home = {
			shirt = { 247, 248, 248 },
			trim = { 47, 174, 224 },
			pattern = "Plain",
			number = { 47, 174, 224 },
			shorts = { 247, 248, 248 },
			socks = { 247, 248, 248 },
		},
		away = {
			shirt = { 22, 36, 63 },
			trim = { 47, 174, 224 },
			pattern = "Plain",
			number = { 47, 174, 224 },
			shorts = { 22, 36, 63 },
			socks = { 22, 36, 63 },
		},
	},
	{
		id = "VMAD",
		name = "Madrid",
		city = true,
		flag = { base = { kind = "V", colors = { { 251, 251, 250 }, { 201, 162, 74 } } } },
		home = {
			shirt = { 251, 251, 250 },
			trim = { 201, 162, 74 },
			pattern = "Plain",
			number = { 29, 36, 64 },
			shorts = { 251, 251, 250 },
			socks = { 251, 251, 250 },
		},
		away = {
			shirt = { 28, 35, 64 },
			trim = { 201, 162, 74 },
			pattern = "Plain",
			number = { 255, 255, 255 },
			shorts = { 28, 35, 64 },
			socks = { 28, 35, 64 },
		},
	},
	{
		id = "VBAR",
		name = "Barcelone",
		city = true,
		flag = { base = { kind = "V", colors = { { 21, 64, 143 }, { 155, 23, 64 } } } },
		home = {
			shirt = { 21, 64, 143 },
			trim = { 155, 23, 64 },
			pattern = "Stripes",
			accent = { 155, 23, 64 },
			number = { 243, 193, 58 },
			shorts = { 21, 48, 111 },
			socks = { 21, 48, 111 },
		},
		away = {
			shirt = { 240, 201, 60 },
			trim = { 21, 48, 111 },
			pattern = "Plain",
			number = { 21, 48, 111 },
			shorts = { 240, 201, 60 },
			socks = { 240, 201, 60 },
		},
	},
	{
		id = "VMAN",
		name = "Manchester",
		city = true,
		flag = { base = { kind = "V", colors = { { 121, 184, 227 }, { 255, 255, 255 } } } },
		home = {
			shirt = { 121, 184, 227 },
			trim = { 255, 255, 255 },
			pattern = "Plain",
			number = { 20, 40, 74 },
			shorts = { 255, 255, 255 },
			socks = { 121, 184, 227 },
		},
		away = {
			shirt = { 27, 28, 34 },
			trim = { 216, 224, 74 },
			pattern = "Plain",
			number = { 216, 224, 74 },
			shorts = { 27, 28, 34 },
			socks = { 27, 28, 34 },
		},
	},
	{
		id = "VLIV",
		name = "Liverpool",
		city = true,
		flag = { base = { kind = "V", colors = { { 196, 18, 42 }, { 242, 233, 221 } } } },
		home = {
			shirt = { 196, 18, 42 },
			trim = { 242, 233, 221 },
			pattern = "Plain",
			number = { 255, 255, 255 },
			shorts = { 196, 18, 42 },
			socks = { 196, 18, 42 },
		},
		away = {
			shirt = { 236, 238, 234 },
			trim = { 28, 107, 88 },
			pattern = "Plain",
			number = { 28, 107, 88 },
			shorts = { 28, 107, 88 },
			socks = { 236, 238, 234 },
		},
	},
	{
		id = "VMIL",
		name = "Milan",
		city = true,
		flag = { base = { kind = "V", colors = { { 192, 24, 40 }, { 23, 23, 26 } } } },
		home = {
			shirt = { 192, 24, 40 },
			trim = { 23, 23, 26 },
			pattern = "Stripes",
			accent = { 23, 23, 26 },
			number = { 255, 255, 255 },
			shorts = { 255, 255, 255 },
			socks = { 23, 23, 26 },
		},
		away = {
			shirt = { 244, 243, 239 },
			trim = { 192, 24, 40 },
			pattern = "Plain",
			number = { 23, 23, 26 },
			shorts = { 244, 243, 239 },
			socks = { 244, 243, 239 },
		},
	},
	{
		id = "VMUN",
		name = "Munich",
		city = true,
		flag = { base = { kind = "V", colors = { { 211, 18, 44 }, { 255, 255, 255 } } } },
		home = {
			shirt = { 211, 18, 44 },
			trim = { 255, 255, 255 },
			pattern = "Plain",
			number = { 255, 255, 255 },
			shorts = { 211, 18, 44 },
			socks = { 211, 18, 44 },
		},
		away = {
			shirt = { 35, 37, 43 },
			trim = { 233, 228, 216 },
			pattern = "Plain",
			number = { 233, 228, 216 },
			shorts = { 35, 37, 43 },
			socks = { 35, 37, 43 },
		},
	},
}

-- Équipes de la carrière et modèles de maillots des clubs de pros : { id, nom, maillot, couleur 2, motif }
-- Petites villes inventées (Division 3) et grandes villes (Division 2). Mêmes règles : ni écusson, ni sponsor.
local function team(row)
	local id, name, shirt, trim, pattern = row[1], row[2], row[3], row[4], row[5]
	local light = shirt[1] + shirt[2] + shirt[3] > 520
	local dark = trim[1] + trim[2] + trim[3] > 520 and { 26, 30, 44 } or trim
	local number = light and dark or { 255, 255, 255 }
	return {
		id = id,
		name = name,
		city = true,
		flag = { base = { kind = "V", colors = { shirt, trim } } },
		home = {
			shirt = shirt,
			trim = trim,
			pattern = pattern,
			accent = pattern ~= "Plain" and trim or nil,
			number = number,
			shorts = shirt,
			socks = shirt,
		},
		away = {
			shirt = light and { 30, 34, 48 } or { 244, 244, 242 },
			trim = shirt,
			pattern = "Plain",
			number = light and { 255, 255, 255 } or shirt,
			shorts = light and { 30, 34, 48 } or { 244, 244, 242 },
			socks = light and { 30, 34, 48 } or { 244, 244, 242 },
		},
	}
end

NationData.SmallTowns = {}
for _, row in
	{
		{ "TVAL", "Valbourg", { 30, 110, 70 }, { 255, 220, 90 }, "Plain" },
		{ "TPOR", "Port-Clair", { 20, 120, 170 }, { 255, 255, 255 }, "Band" },
		{ "TROC", "Rocheval", { 120, 30, 50 }, { 245, 245, 245 }, "Plain" },
		{ "TBRU", "Brumeville", { 90, 100, 120 }, { 235, 240, 245 }, "Stripes" },
		{ "THAU", "Les Hautins", { 240, 130, 40 }, { 30, 30, 40 }, "Plain" },
		{ "TCAS", "Castelmar", { 245, 205, 60 }, { 20, 60, 130 }, "Band" },
		{ "TORV", "Orvanne", { 90, 40, 130 }, { 250, 250, 250 }, "Plain" },
		{ "TPON", "Pont-Aubin", { 25, 25, 30 }, { 230, 60, 50 }, "Stripes" },
	}
do
	table.insert(NationData.SmallTowns, team(row))
end
NationData.MidCities = {}
for _, row in
	{
		{ "MLYO", "Lyon", { 245, 245, 243 }, { 200, 30, 45 }, "Band" },
		{ "MLIL", "Lille", { 215, 25, 45 }, { 25, 35, 80 }, "Plain" },
		{ "MSEV", "Séville", { 246, 246, 244 }, { 210, 30, 45 }, "Plain" },
		{ "MTUR", "Turin", { 22, 22, 24 }, { 245, 245, 245 }, "Stripes" },
		{ "MPRT", "Porto", { 20, 80, 165 }, { 250, 250, 250 }, "Stripes" },
		{ "MAMS", "Amsterdam", { 246, 246, 246 }, { 205, 25, 45 }, "Band" },
		{ "MLIS", "Lisbonne", { 205, 25, 40 }, { 250, 250, 250 }, "Plain" },
		{ "MNAP", "Naples", { 60, 160, 220 }, { 250, 250, 250 }, "Plain" },
	}
do
	table.insert(NationData.MidCities, team(row))
end

-- Collections : tenues-concepts illustrées de la tête aux pieds, vendues pour leur STYLE.
-- art = illustration (tools/make_kit_preview.py) ; kit = couleurs de secours si l'image n'est pas importée.
-- effect = effet signature (cosmétique, joué par StarterPlayerScripts/OutfitFX).
NationData.Clubs = {
	{
		id = "PHX",
		stops = { { 60, 8, 14 }, { 225, 55, 18 }, { 255, 205, 70 } }, -- dégradé en jeu tant que l'image n'est pas importée
		name = "Phénix",
		art = "Flames",
		rarity = "Légendaire",
		price = 2500,
		effect = "Buts en gerbe de flammes",
		kit = {
			shirt = { 200, 30, 20 },
			trim = { 255, 190, 50 },
			pattern = "Plain",
			shorts = { 40, 8, 12 },
			socks = { 255, 120, 30 },
		},
	},
	{
		id = "CRS",
		stops = { { 12, 24, 60 }, { 24, 120, 150 }, { 120, 226, 214 } }, -- dégradé en jeu tant que l'image n'est pas importée
		name = "Corsaires",
		art = "Sea",
		rarity = "Épique",
		price = 1500,
		effect = "Vague au coup de sifflet",
		kit = {
			shirt = { 12, 50, 84 },
			trim = { 120, 230, 220 },
			pattern = "Plain",
			shorts = { 8, 26, 50 },
			socks = { 120, 230, 220 },
		},
	},
	{
		id = "LUM",
		stops = { { 226, 48, 90 }, { 110, 70, 210 }, { 40, 190, 170 } }, -- dégradé en jeu tant que l'image n'est pas importée
		name = "Vitrail",
		art = "Glass",
		rarity = "Légendaire",
		price = 2500,
		effect = "Éclats de verre colorés au but",
		kit = {
			shirt = { 60, 40, 140 },
			trim = { 255, 205, 80 },
			pattern = "Plain",
			shorts = { 24, 18, 50 },
			socks = { 255, 205, 80 },
		},
	},
	{
		id = "TMP",
		stops = { { 24, 24, 60 }, { 80, 76, 150 }, { 30, 40, 90 } }, -- dégradé en jeu tant que l'image n'est pas importée
		name = "Tempête",
		art = "Storm",
		rarity = "Épique",
		price = 1500,
		effect = "Éclair sur les frappes puissantes",
		kit = {
			shirt = { 36, 40, 78 },
			trim = { 150, 225, 255 },
			pattern = "Plain",
			shorts = { 18, 20, 44 },
			socks = { 150, 225, 255 },
		},
	},
	{
		id = "LIO",
		stops = { { 70, 20, 110 }, { 226, 142, 40 }, { 255, 205, 80 } }, -- dégradé en jeu tant que l'image n'est pas importée
		name = "Lion Royal",
		art = "Lion",
		rarity = "Légendaire",
		price = 2500,
		effect = "Rugissement après un but",
		kit = {
			shirt = { 70, 20, 110 },
			trim = { 255, 200, 70 },
			pattern = "Plain",
			shorts = { 40, 10, 66 },
			socks = { 255, 200, 70 },
		},
	},
	{
		id = "NEO",
		stops = { { 50, 12, 100 }, { 255, 60, 170 }, { 16, 8, 50 } }, -- dégradé en jeu tant que l'image n'est pas importée
		name = "Néon 88",
		art = "Synth",
		rarity = "Épique",
		price = 1500,
		effect = "Traînée néon pendant le sprint",
		kit = {
			shirt = { 40, 10, 80 },
			trim = { 255, 60, 190 },
			pattern = "Plain",
			shorts = { 14, 6, 36 },
			socks = { 60, 240, 255 },
		},
	},
	{
		id = "CMT",
		stops = { { 20, 10, 60 }, { 200, 70, 200 }, { 40, 90, 200 } }, -- dégradé en jeu tant que l'image n'est pas importée
		name = "Galaxie",
		art = "Galaxy",
		rarity = "Légendaire",
		price = 2500,
		effect = "Poussière d'étoiles en course",
		kit = {
			shirt = { 26, 14, 70 },
			trim = { 190, 130, 255 },
			pattern = "Plain",
			shorts = { 12, 8, 34 },
			socks = { 120, 200, 255 },
		},
	},
	{
		id = "DYN",
		stops = { { 236, 250, 255 }, { 110, 195, 238 }, { 28, 88, 170 } }, -- dégradé en jeu tant que l'image n'est pas importée
		name = "Glacier",
		art = "Ice",
		rarity = "Épique",
		price = 1500,
		effect = "Givre sur les tacles glissés",
		kit = {
			shirt = { 130, 205, 240 },
			trim = { 240, 252, 255 },
			pattern = "Plain",
			shorts = { 30, 90, 150 },
			socks = { 240, 252, 255 },
		},
	},
}

---------------------------------------------------------------- Accès

NationData.ById = {}
for _, nation in NationData.Nations do
	NationData.ById[nation.id] = nation
end
for _, city in NationData.Cities do
	NationData.ById[city.id] = city
end
for _, list in { NationData.SmallTowns, NationData.MidCities } do
	for _, town in list do
		NationData.ById[town.id] = town
	end
end
NationData.ClubById = {}
for _, club in NationData.Clubs do
	NationData.ClubById[club.id] = club
end

function NationData.toColor3(c)
	return Color3.fromRGB(c[1], c[2], c[3])
end

---------------------------------------------------------------- Nations d'un match

local MIN_CONTRAST = 120 -- distance RVB minimale entre les deux maillots

function NationData.colorDistance(a, b)
	return math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2)
end

-- Tenues (domicile / extérieur) les plus lisibles : on garde les tenues domicile si elles se distinguent
function NationData.pickVariants(homeId, awayId)
	local home, away = NationData.ById[homeId], NationData.ById[awayId]
	local best, bestDistance = nil, -1
	for _, pair in { { "home", "home" }, { "home", "away" }, { "away", "home" }, { "away", "away" } } do
		local distance = NationData.colorDistance(home[pair[1]].shirt, away[pair[2]].shirt)
		if distance >= MIN_CONTRAST then
			return pair[1], pair[2]
		elseif distance > bestDistance then
			best, bestDistance = pair, distance
		end
	end
	return best[1], best[2]
end

-- votes : liste d'identifiants. Renvoie la nation la plus demandée (≠ excluded) et son nombre de voix.
-- Sans aucun vote : tirage dans pool.
local function winner(votes, excluded, rng, pool)
	local counts, top, leaders = {}, 0, {}
	for _, id in votes do
		if NationData.ById[id] and id ~= excluded then
			counts[id] = (counts[id] or 0) + 1
			top = math.max(top, counts[id])
		end
	end
	if top == 0 then
		for _, team in pool do
			if team.id ~= excluded then
				table.insert(leaders, team.id)
			end
		end
	else
		for id, count in counts do
			if count == top then
				table.insert(leaders, id)
			end
		end
		table.sort(leaders) -- ordre stable
	end
	return leaders[rng:NextInteger(1, #leaders)], top
end

-- Chaque camp représente la nation préférée de ses joueurs ; jamais deux fois la même nation.
function NationData.pickMatchNations(homeVotes, awayVotes, rng)
	local home, homeCount = winner(homeVotes, nil, rng, NationData.Cities)
	local away, awayCount = winner(awayVotes, nil, rng, NationData.Cities)
	-- Un camp sans préférence reçoit un adversaire du même type : ville contre ville, pays contre pays
	local function family(id)
		return NationData.ById[id].city and NationData.Cities or NationData.Nations
	end
	if awayCount > homeCount and (home == away or homeCount == 0) then
		home = winner(homeVotes, away, rng, family(away))
	elseif home == away or awayCount == 0 then
		away = winner(awayVotes, home, rng, family(home))
	end
	return home, away
end

---------------------------------------------------------------- Tenue portée

--[[
	Traduit le choix du joueur (appearance.Outfit, appearance.Nation) en maillot.
	options.nation  : nation du camp pendant un match (sinon : celle du joueur)
	options.variant : "home" | "away"
	options.locked  : true = modes classés, tenue de la nation obligatoire (lisibilité)
	options.seed    : UserId, choisit une nation stable pour le réglage "Auto"
	Renvoie { kit, key, nation, club, classic }.
]]
function NationData.resolveKit(appearance, options)
	local own = NationData.ById[appearance.Nation] or NationData.Nations[(options.seed or 0) % #NationData.Nations + 1]
	local nation = NationData.ById[options.nation or ""] or own
	local variant = options.variant == "away" and "away" or "home"
	local result = { kit = nation[variant], key = nation.id .. "_" .. variant, nation = nation }

	local outfit = appearance.Outfit
	if outfit == "Classic" then
		result.classic = true -- maillot à motifs personnalisés, aux couleurs de la nation
	elseif not options.locked and typeof(outfit) == "string" then
		local club = NationData.ClubById[outfit]
		local legend = NationData.ById[string.match(outfit, "^LEG_(%u+)$") or ""]
		if club then
			result.kit, result.key, result.club, result.nation = club.kit, club.id, club, nil
		elseif legend then
			result.kit, result.key, result.nation = legend.legend, outfit, legend
		end
	end
	return result
end

-- Majuscules avec accents (string.upper ne connaît que l'alphabet anglais)
local ACCENTS = {
	["é"] = "É",
	["è"] = "È",
	["ê"] = "Ê",
	["ë"] = "Ë",
	["à"] = "À",
	["â"] = "Â",
	["ç"] = "Ç",
	["î"] = "Î",
	["ï"] = "Ï",
	["ô"] = "Ô",
	["û"] = "Û",
	["ù"] = "Ù",
}
function NationData.upper(text)
	return (string.gsub(string.upper(text), utf8.charpattern, ACCENTS))
end

return NationData
