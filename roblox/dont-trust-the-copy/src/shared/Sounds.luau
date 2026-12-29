-- Tous les sons du jeu. Sources : banques ProSoundEffects et APM, sous licence dans Roblox.
-- Pour en changer un : colle un autre identifiant à sa place.
-- Leur départ et leur puissance, mesurés un par un, sont dans Cues.luau.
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
		howl = ids("9114038427", "9114037671", "9114038441"),
		snap = ids("9113763590", "9113763639"),
		clue = ids("9047014561"),
		sabotage = ids("9114236059"),
		fuse = ids("9119727134"),
		reveal = ids("9043338333"),
	},
	-- Cris humains : cinq vraies voix, trois femmes et deux hommes. La même liste sert à une vraie mort
	-- et à un cri imité : impossible de les distinguer.
	Scream = ids("9114397739", "9114397912", "9118844399", "9116455270", "9116454942"),
	-- La transformation et les screamers
	Monster = {
		-- Huit cris : de vraies gorges (démons, crabe géant), aucune nappe musicale.
		-- Un cri = trois sons lancés ensemble, à la même place dans chaque liste (voir Sfx.roar) :
		-- le hurlement, le rugissement, et un coup de basse. Hurlements et basses frappent dès le début du fichier.
		cry = ids("9114038247", "9113987614", "9114038148", "9113980680", "9114038123", "9114037509", "9114037660", "9113980507"),
		layer = ids("9113985466", "9116299987", "9113987603", "9116300326", "9113985451", "9116300177", "9116300173", "9116292371"),
		bass = ids("1843027425", "1843027344", "1843027363", "1843027443", "1843027458", "1837830084", "1837830050", "1843027393"),
		-- Dès qu'on l'entend, il hurle : rugissements et cris courts, placés là où il est (voir Sfx.howl)
		voice = ids("9120047949", "9116295546", "9114038441", "9113988431", "9116295528", "9114038117", "9120049293", "9114038256", "9116295533", "9114038427", "9113985604", "9114038246"),
		-- Il t'a vu : l'appel, juste avant de courir
		spot = ids("9113980512", "9113985604", "9113985598", "9113985721", "9116300008"),
		bone = ids("9113540587", "9113542694", "9113538757", "9113540757", "9113542386", "9113539663"),
		flesh = ids("9114487556"),
	},
	-- Mini-jeux
	Game = {
		tick = ids("9119719009", "9119719019", "9119719754"),
		good = ids("9119729985"),
		wrong = ids("9113085764", "9113085665"),
		spark = ids("9114237705"),
		note = ids("9117044099"),
	},

	-- Passages secrets
	Passage = {
		panel = ids("9118655392", "9118655911", "9113807243"), -- pierre qui glisse
		crawl = ids("9113702079", "9113702330", "9113702060", "9113702285"),
	},
	-- Événements de la nuit
	Event = {
		fog = ids("9120697823", "9120697982", "9120698168"), -- vent
		lock = ids("9114236059"),
		alarm = ids("9119661697"),
		alarmSchool = ids("9125557781"),
		thing = ids("9113982943", "9113983177", "9113983050"), -- pas et sifflement
	},

	-- La peur qui monte : montée, impact, souffle inversé (banque APM). Jamais en boucle.
	Dread = {
		rise = ids("1841319310", "9046348048", "1843492737", "1843490460", "1843519412"),
		swell = ids("9046332112", "1841313936"),
		boom = ids("1837830084", "1837830050", "9043340902"),
		hit = ids("9041752524", "9040287396", "9120047949", "9113988430", "9114038441", "9116295528", "9114038246"),
		howl = ids("9113985721", "9114038117", "9114037934", "9114037671", "9114037802", "9113985604"),
	},

	-- La chasse finale
	Rifle = {
		shot = ids("9118173988", "9118174539", "9118174271", "9118174272", "9118173739", "9118174270", "9118173992", "9118173999"),
		boom = ids("9114363843"),
		pump = ids("9112910245"),
	},

	Camera = ids("9119719754"),
	Torch = {
		click = ids("9119719009", "9119719019"),
		battery = ids("9119729985"),
	},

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

	-- Musiques : une piste au hasard, jamais deux fois la même de suite.
	-- NEAR et CHASE se superposent à la chasse : plus il approche, plus elles montent.
	Music = {
		LOBBY = { volume = 0.95, ids("1848110242", "1837892414", "1837115465", "9039981802") }, -- terreur : chœur, cordes, nappes ; ni sifflet, ni boîte à musique, ni voix d'enfant
		CALM = { volume = 0.9, ids("1835949747", "9040459841", "1837578943", "102811657791599", "1836894534") },
		HUNT = { volume = 1.2, ids("9043359699", "1835949573", "9043359930", "77719566372748", "129492327428824", "1839798640") },
		-- La montée : une deuxième nappe qui grandit du début à la fin de chaque phase
		RISE = { volume = 0.85, ids("1842084891", "1846266539", "1843867314", "1843958781") },
		NEAR = { volume = 1.5, ids("9043360808", "9043360706", "1835949635", "1838820109", "1839260721") },
		CHASE = { volume = 1.9, ids("1841476877", "1847732197", "1836325323", "107651138576223", "1837079611") },
		QUESTION = { volume = 0.7, ids("1837796451", "1837795049", "9044886283") },
		VOTE = { volume = 0.8, ids("1839260842", "9044407196", "1835248699") },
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
			{ ids("9114037934", "9114037671", "9114037802"), 1.1, 45, 80 }, -- un hurlement, quelque part dans la maison
			{ ids("9114571613", "9114571779", "9114571444", "9114572004"), 0.6, 12, 26 }, -- rires possédés
			{ ids("9113971594", "9125469893"), 1, 14, 28 }, -- un grondement, derrière le mur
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
		sting = ids("9113988431", "9114038246", "9120049293"),
		rush = ids("9043356686", "9043356694", "9043353951", "9043354399", "9043354317", "9043353944"),
		growl = ids("9113980319", "9113985451", "9113971594", "9125470992", "9113985445", "9116299488"),
		giggle = ids("9113785147", "9113785350", "9113785260", "9114571613", "9114572004", "9114571719"),
		breath = ids("9125470992", "9125469893", "9113971594", "9125470377", "9125470318", "9113989813"),
		knock = ids("9120918608", "9120918621", "9120918360"),
		tap = ids("9119919478", "9119919639", "9119919066"),
		run = ids("9114523345", "9114523358", "9114523161"),
		stomp = ids("9125404769", "9125404774"), -- un pas énorme ; joué avec un plancher qui craque, sinon un téléphone ne le rend pas
		creak = ids("9125563299", "9125563740", "9114493567"),
		thud = ids("9114036511"), -- la lumière lâche
		bone = ids("9113542363", "9113546532", "9119559518"),
		drag = ids("9113464705", "9114060707"), -- un corps qu'on traîne
		drip = ids("9120510269"),
		glass = ids("9114590297", "9114591515", "9114592102"),
		spark = ids("9114237705", "9114237487"),
		thunder = ids("9120016037", "9120016241", "9120016256"),
		bell = ids("9113804436"),
		handle = ids("9116646419", "9114807512"),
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
