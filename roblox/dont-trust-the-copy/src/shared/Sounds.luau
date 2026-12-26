-- Tous les sons du jeu. Sources : banques ProSoundEffects et APM, sous licence dans Roblox.
-- Pour en changer un : colle un autre identifiant à sa place.
local function ids(...)
	local list = {}
	for _, id in { ... } do
		table.insert(list, "rbxassetid://" .. id)
	end
	return list
end

return {
	-- Joués par le serveur, entendus partout
	Global = {
		blackout = ids("1841310199"),
		whispers = ids("9114228524", "9126213995", "9126213744"),
		snap = ids("9113763590", "9113763639"),
		clue = ids("9047014561"),
		sabotage = ids("9114236059"),
		fuse = ids("9119727134"),
		reveal = ids("9043338333"),
	},
	Scream = ids("9114397739", "9114397912"), -- même liste pour une vraie mort et un faux cri

	Door = {
		open = ids("9114135701", "9114135819", "9114135821", "9120839010"),
		close = ids("9120839581", "9120839871", "9120839848", "9120839870"),
		lock = ids("9114153270", "9114153397"),
	},

	-- Bruits de pas : un son court tiré au hasard, selon la matière du sol
	-- { sons, volume, vitesse }
	Steps = {
		wood = { ids("9114523345", "9114523358", "9114523161", "9114523351"), 1.1, 0.95 },
		creak = { ids("9125563589", "9125563842", "9125563505", "9114496511"), 0.55, 1 }, -- lame de parquet, parfois
		hard = { ids("9114523629", "9114523612", "9114523636"), 1.15, 1.35 },
		tile = { ids("9114521394", "9114521530"), 1, 1.15 },
		carpet = { ids("9113531986", "9120880067", "9120880314"), 0.7, 0.9 },
		metal = { ids("9125818616", "9125818607"), 0.8, 1 },
		ground = { ids("9118686853", "9118688024"), 0.9, 1 },
	},

	-- Musiques : une piste au hasard, jamais deux fois la même de suite
	Music = {
		LOBBY = { volume = 0.35, ids("1840493222", "9043210750", "1839911004", "1837599074") },
		CALM = { volume = 0.4, ids("1843770513", "1843896117", "136129874972052", "1839997449", "1846999385") },
		HUNT = { volume = 0.6, ids("1839997418", "1843769319", "1843721367", "9043359885", "9043360237") },
		VOTE = { volume = 0.55, ids("1835342630", "9044407196", "1848019603") },
	},

	-- Fond sonore permanent de chaque map
	Ambience = {
		cabin = { ids("9114228832")[1], 0.3 },
		school = { ids("1516791621")[1], 0.3 },
		hospital = { ids("9114228918")[1], 0.35 },
	},

	-- Bruitages dispersés dans le décor : { sons, volume, distance min, distance max }
	Scatter = {
		common = {
			{ ids("9125563299", "9125563740", "9114493567", "9114496277"), 0.8, 12, 26 }, -- plancher
			{ ids("9120918417", "9120918534", "9120918492", "9120918199"), 0.9, 16, 30 }, -- coups
			{ ids("9113134439", "9113136577"), 0.9, 10, 24 }, -- chocs dans les murs
			{ ids("9114228524", "9126213993", "9126214616"), 0.6, 8, 18 }, -- murmures
			{ ids("9114571613", "9114571779", "9114571444", "9114572004"), 0.6, 12, 26 }, -- rires possédés
			{ ids("9113983944", "9113984054", "9113984056"), 0.7, 9, 18 }, -- respiration
			{ ids("9120798665", "9120798430"), 0.6, 18, 34 }, -- quelque chose qu'on traîne
			{ ids("9118058248", "9118055004", "9118059660"), 0.5, 8, 20 }, -- rats
			{ ids("9114870694", "9114869907"), 0.4, 4, 10 }, -- mouches
			{ ids("9113785343", "9113785260"), 0.5, 18, 32 }, -- rire d'enfant
		},
		cabin = {
			{ ids("9120789596", "9120790529", "9120789931"), 0.8, 60, 90 }, -- loups
			{ ids("9117314201", "9117323805"), 0.6, 20, 34 }, -- piano
			{ ids("9119919855", "9119918673", "9119919975"), 0.8, 14, 26 }, -- ongles sur la vitre
		},
		school = {
			{ ids("9116646197", "9116646419"), 0.8, 14, 28 }, -- casiers
			{ ids("9117040377", "9117041278", "9117043643"), 0.7, 18, 34 }, -- boîte à musique
			{ ids("9120219400", "9120219515"), 0.6, 18, 30 }, -- piano jouet
			{ ids("9120016037", "9120016256"), 0.7, 60, 90 }, -- orage
		},
		hospital = {
			{ ids("9120655348", "9114264551"), 0.8, 12, 26 }, -- fauteuil roulant
			{ ids("9125667610", "9116638811", "9116638731"), 0.7, 20, 40 }, -- métal qui gémit
			{ ids("9120658787", "9120659004"), 0.8, 10, 22 }, -- râle
			{ ids("9120510269"), 0.8, 6, 16 }, -- goutte
			{ ids("9114237705", "9114237487"), 0.6, 10, 24 }, -- néon qui grille
		},
	},

	-- Événements effrayants
	Haunt = {
		sting = ids("9047014318", "9117320784"),
		rush = ids("9114039101", "9114039642", "9114039355"),
		growl = ids("9113980319", "9113980480", "9113980507"),
		giggle = ids("9114571545", "9114571625", "9114571155"),
		breath = ids("9113983944", "9113984054"),
		knock = ids("9120918608", "9120918621", "9120918360"),
		tap = ids("9119919478", "9119919639", "9119919066"),
		run = ids("9114523345", "9114523358", "9114523161"),
		bone = ids("9113542363", "9113546532", "9119559518"),
		glass = ids("9114590297", "9114591515", "9114592102"),
		spark = ids("9114237705", "9114237487"),
		thunder = ids("9120016037", "9120016241", "9120016256"),
		bell = ids("9113804436"),
		handle = ids("9116646419", "9114807512"),
		screamer = ids("9114039107", "9113985604", "9114568392", "9114397935"),
	},

	-- Missions de la partie : son joué à la fin
	Task = {
		candles = ids("9120930385"),
		radio = ids("9118028978", "9118028719"),
		valve = ids("9126152717", "9126153698"),
		phone = ids("9117304268", "9117303963"),
		musicbox = ids("9117044099", "9117044349"),
		mirror = ids("9114571155"),
		breaker = ids("9119727134"),
		clock = ids("9113804436"),
		safe = ids("9116646433"),
	},
}
