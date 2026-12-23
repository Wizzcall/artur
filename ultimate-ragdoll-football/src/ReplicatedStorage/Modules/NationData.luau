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
	Motifs : Plain, Stripes, Hoops, Sash, Halves, Checks, Chevron, Pinstripes.
]]

local NationData = {}

local WHITE = { 245, 245, 245 }
local BLACK = { 22, 22, 26 }
local NAVY = { 20, 34, 84 }

NationData.Nations = {
	{
		id = "FRA",
		name = "France",
		flag = { base = { kind = "V", colors = { { 0, 38, 84 }, { 255, 255, 255 }, { 237, 41, 57 } } } },
		home = { shirt = { 22, 40, 98 }, trim = WHITE, pattern = "Plain", shorts = WHITE, socks = { 200, 30, 45 } },
		away = { shirt = WHITE, trim = { 22, 40, 98 }, pattern = "Plain", shorts = { 22, 40, 98 }, socks = WHITE },
	},
	{
		id = "BRA",
		name = "Brésil",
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
		flag = { base = { kind = "H", colors = { BLACK, { 221, 0, 0 }, { 255, 206, 0 } } } },
		home = { shirt = WHITE, trim = BLACK, pattern = "Plain", shorts = BLACK, socks = WHITE },
		away = {
			shirt = BLACK,
			trim = { 221, 0, 0 },
			pattern = "Chevron",
			accent = { 255, 206, 0 },
			shorts = BLACK,
			socks = BLACK,
		},
	},
	{
		id = "ESP",
		name = "Espagne",
		flag = {
			base = { kind = "H", colors = { { 170, 21, 27 }, { 241, 191, 0 }, { 170, 21, 27 } }, weights = { 1, 2, 1 } },
		},
		home = { shirt = { 190, 20, 30 }, trim = { 241, 191, 0 }, pattern = "Plain", shorts = NAVY, socks = NAVY },
		away = {
			shirt = WHITE,
			trim = { 190, 20, 30 },
			pattern = "Sash",
			accent = { 241, 191, 0 },
			shorts = WHITE,
			socks = WHITE,
		},
	},
	{
		id = "ITA",
		name = "Italie",
		flag = { base = { kind = "V", colors = { { 0, 146, 70 }, { 255, 255, 255 }, { 206, 43, 55 } } } },
		home = { shirt = { 30, 90, 190 }, trim = WHITE, pattern = "Plain", shorts = WHITE, socks = { 30, 90, 190 } },
		away = { shirt = WHITE, trim = { 30, 90, 190 }, pattern = "Plain", shorts = { 30, 90, 190 }, socks = WHITE },
	},
	{
		id = "ENG",
		name = "Angleterre",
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
			pattern = "Halves",
			accent = { 235, 235, 235 },
			shorts = WHITE,
			socks = WHITE,
		},
	},
	{
		id = "NED",
		name = "Pays-Bas",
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
			pattern = "Hoops",
			accent = { 253, 218, 36 },
			shorts = WHITE,
			socks = WHITE,
		},
	},
	{
		id = "CRO",
		name = "Croatie",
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
		flag = { base = { kind = "V", colors = { { 0, 135, 81 }, { 255, 255, 255 }, { 0, 135, 81 } } } },
		home = {
			shirt = { 0, 150, 85 },
			trim = WHITE,
			pattern = "Chevron",
			accent = { 140, 220, 120 },
			shorts = { 0, 150, 85 },
			socks = { 0, 150, 85 },
		},
		away = { shirt = WHITE, trim = { 0, 150, 85 }, pattern = "Plain", shorts = WHITE, socks = WHITE },
	},
	{
		id = "GHA",
		name = "Ghana",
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
			pattern = "Pinstripes",
			accent = { 0, 110, 70 },
			shorts = BLACK,
			socks = BLACK,
		},
	},
	{
		id = "USA",
		name = "États-Unis",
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
			pattern = "Hoops",
			accent = { 40, 54, 110 },
			shorts = NAVY,
			socks = NAVY,
		},
	},
	{
		id = "JPN",
		name = "Japon",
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
		flag = { base = { kind = "Cross", bg = { 218, 41, 28 }, cross = { 255, 255, 255 }, short = true } },
		home = { shirt = { 210, 20, 30 }, trim = WHITE, pattern = "Plain", shorts = WHITE, socks = { 210, 20, 30 } },
		away = { shirt = WHITE, trim = { 210, 20, 30 }, pattern = "Plain", shorts = WHITE, socks = WHITE },
	},
	{
		id = "SWE",
		name = "Suède",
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
		flag = { base = { kind = "Nordic", bg = { 200, 16, 46 }, cross = { 255, 255, 255 } } },
		home = { shirt = { 200, 16, 46 }, trim = WHITE, pattern = "Plain", shorts = WHITE, socks = { 200, 16, 46 } },
		away = { shirt = WHITE, trim = { 200, 16, 46 }, pattern = "Plain", shorts = { 200, 16, 46 }, socks = WHITE },
	},
	{
		id = "POL",
		name = "Pologne",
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
		flag = { base = { kind = "V", colors = { { 22, 155, 98 }, { 255, 255, 255 }, { 255, 136, 62 } } } },
		home = { shirt = { 0, 140, 75 }, trim = WHITE, pattern = "Plain", shorts = WHITE, socks = { 0, 140, 75 } },
		away = { shirt = WHITE, trim = { 255, 136, 62 }, pattern = "Plain", shorts = { 0, 140, 75 }, socks = WHITE },
	},
}

-- Clubs INVENTÉS (noms et couleurs originaux), maillots portés en dehors des matchs nationaux
-- (menu, lobby, Entraînement, Free Play). Achetables en crédits dans la BOUTIQUE.
NationData.Clubs = {
	{
		id = "PHX",
		name = "Racing Phénix",
		price = 600,
		kit = {
			shirt = { 200, 20, 30 },
			trim = BLACK,
			pattern = "Stripes",
			accent = BLACK,
			shorts = BLACK,
			socks = BLACK,
		},
	},
	{
		id = "CRS",
		name = "Sporting Corsaires",
		price = 600,
		kit = { shirt = WHITE, trim = NAVY, pattern = "Hoops", accent = { 30, 60, 140 }, shorts = NAVY, socks = WHITE },
	},
	{
		id = "LUM",
		name = "Atlético Lumière",
		price = 700,
		kit = {
			shirt = WHITE,
			trim = { 220, 30, 40 },
			pattern = "Stripes",
			accent = { 220, 30, 40 },
			shorts = NAVY,
			socks = { 220, 30, 40 },
		},
	},
	{
		id = "TMP",
		name = "Olympique Tempête",
		price = 700,
		kit = {
			shirt = { 110, 180, 235 },
			trim = WHITE,
			pattern = "Sash",
			accent = WHITE,
			shorts = WHITE,
			socks = { 110, 180, 235 },
		},
	},
	{
		id = "LIO",
		name = "Royal Lions",
		price = 800,
		kit = {
			shirt = { 90, 40, 140 },
			trim = { 240, 190, 50 },
			pattern = "Plain",
			shorts = { 90, 40, 140 },
			socks = { 240, 190, 50 },
		},
	},
	{
		id = "NEO",
		name = "FC Néon",
		price = 900,
		kit = {
			shirt = BLACK,
			trim = { 170, 255, 60 },
			pattern = "Chevron",
			accent = { 170, 255, 60 },
			shorts = BLACK,
			socks = { 170, 255, 60 },
		},
	},
	{
		id = "CMT",
		name = "Inter Comètes",
		price = 800,
		kit = {
			shirt = BLACK,
			trim = WHITE,
			pattern = "Stripes",
			accent = { 20, 80, 190 },
			shorts = BLACK,
			socks = BLACK,
		},
	},
	{
		id = "DYN",
		name = "Dynamo Nord",
		price = 600,
		kit = {
			shirt = { 120, 190, 240 },
			trim = NAVY,
			pattern = "Halves",
			accent = WHITE,
			shorts = WHITE,
			socks = { 120, 190, 240 },
		},
	},
}

return NationData
