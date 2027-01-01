-- Ligues et clubs : villes et couleurs, écussons originaux (généré par images/clubs). Aucun nom ni logo officiel.
local rgb = Color3.fromRGB
local Clubs = { Ligues = {
	{ id = "FR1", nom = "FRANCE ÉLITE", clubs = {
		{ id = "FR1PAR", nom = "PARIS", sigle = "PAR", c1 = rgb(11, 29, 74), c2 = rgb(211, 18, 47) },
		{ id = "FR1MAR", nom = "MARSEILLE", sigle = "MAR", c1 = rgb(244, 247, 250), c2 = rgb(42, 166, 221) },
		{ id = "FR1LYO", nom = "LYON", sigle = "LYO", c1 = rgb(244, 244, 246), c2 = rgb(27, 63, 148) },
		{ id = "FR1MCO", nom = "MONACO", sigle = "MCO", c1 = rgb(224, 26, 43), c2 = rgb(255, 255, 255) },
		{ id = "FR1LIL", nom = "LILLE", sigle = "LIL", c1 = rgb(208, 31, 46), c2 = rgb(29, 37, 80) },
		{ id = "FR1LEN", nom = "LENS", sigle = "LEN", c1 = rgb(242, 192, 18), c2 = rgb(210, 18, 30) },
		{ id = "FR1REN", nom = "RENNES", sigle = "REN", c1 = rgb(213, 16, 28), c2 = rgb(17, 17, 17) },
		{ id = "FR1NIC", nom = "NICE", sigle = "NIC", c1 = rgb(200, 16, 46), c2 = rgb(17, 17, 17) },
		{ id = "FR1STR", nom = "STRASBOURG", sigle = "STR", c1 = rgb(21, 115, 196), c2 = rgb(255, 255, 255) },
		{ id = "FR1NAN", nom = "NANTES", sigle = "NAN", c1 = rgb(246, 213, 15), c2 = rgb(10, 122, 59) },
		{ id = "FR1TOU", nom = "TOULOUSE", sigle = "TOU", c1 = rgb(84, 48, 140), c2 = rgb(255, 255, 255) },
		{ id = "FR1BRE", nom = "BREST", sigle = "BRE", c1 = rgb(216, 20, 31), c2 = rgb(255, 255, 255) },
		{ id = "FR1LOR", nom = "LORIENT", sigle = "LOR", c1 = rgb(240, 112, 28), c2 = rgb(17, 17, 17) },
		{ id = "FR1ANG", nom = "ANGERS", sigle = "ANG", c1 = rgb(17, 17, 17), c2 = rgb(255, 255, 255) },
		{ id = "FR1AUX", nom = "AUXERRE", sigle = "AUX", c1 = rgb(245, 246, 248), c2 = rgb(28, 76, 156) },
		{ id = "FR1MET", nom = "METZ", sigle = "MET", c1 = rgb(122, 18, 48), c2 = rgb(255, 255, 255) },
		{ id = "FR1HAV", nom = "LE HAVRE", sigle = "HAV", c1 = rgb(127, 193, 232), c2 = rgb(20, 40, 79) },
		{ id = "FR1PSU", nom = "PARIS SUD", sigle = "PSU", c1 = rgb(20, 34, 74), c2 = rgb(91, 180, 229) },
	} },
	{ id = "FR2", nom = "FRANCE 2", clubs = {
		{ id = "FR2STE", nom = "SAINT-ÉTIENNE", sigle = "STE", c1 = rgb(10, 138, 69), c2 = rgb(255, 255, 255) },
		{ id = "FR2SOR", nom = "SAINT-OUEN ROUGE", sigle = "SOR", c1 = rgb(13, 107, 60), c2 = rgb(255, 255, 255) },
		{ id = "FR2MTP", nom = "MONTPELLIER", sigle = "MTP", c1 = rgb(26, 43, 92), c2 = rgb(238, 118, 35) },
		{ id = "FR2REI", nom = "REIMS", sigle = "REI", c1 = rgb(211, 20, 42), c2 = rgb(255, 255, 255) },
		{ id = "FR2BOR", nom = "BORDEAUX", sigle = "BOR", c1 = rgb(20, 33, 61), c2 = rgb(255, 255, 255) },
		{ id = "FR2GUI", nom = "GUINGAMP", sigle = "GUI", c1 = rgb(200, 16, 46), c2 = rgb(17, 17, 17) },
		{ id = "FR2BAS", nom = "BASTIA", sigle = "BAS", c1 = rgb(28, 86, 176), c2 = rgb(255, 255, 255) },
		{ id = "FR2CAE", nom = "CAEN", sigle = "CAE", c1 = rgb(28, 63, 143), c2 = rgb(216, 24, 42) },
		{ id = "FR2TRO", nom = "TROYES", sigle = "TRO", c1 = rgb(29, 87, 166), c2 = rgb(255, 255, 255) },
		{ id = "FR2GRE", nom = "GRENOBLE", sigle = "GRE", c1 = rgb(31, 63, 148), c2 = rgb(255, 255, 255) },
		{ id = "FR2ANN", nom = "ANNECY", sigle = "ANN", c1 = rgb(214, 31, 44), c2 = rgb(255, 255, 255) },
		{ id = "FR2AMI", nom = "AMIENS", sigle = "AMI", c1 = rgb(245, 246, 248), c2 = rgb(17, 17, 17) },
		{ id = "FR2ROD", nom = "RODEZ", sigle = "ROD", c1 = rgb(179, 19, 43), c2 = rgb(232, 185, 35) },
		{ id = "FR2LAV", nom = "LAVAL", sigle = "LAV", c1 = rgb(240, 123, 18), c2 = rgb(17, 17, 17) },
		{ id = "FR2DUN", nom = "DUNKERQUE", sigle = "DUN", c1 = rgb(30, 90, 168), c2 = rgb(255, 255, 255) },
		{ id = "FR2CLE", nom = "CLERMONT", sigle = "CLE", c1 = rgb(197, 18, 48), c2 = rgb(27, 58, 120) },
		{ id = "FR2PAU", nom = "PAU", sigle = "PAU", c1 = rgb(242, 204, 24), c2 = rgb(26, 60, 139) },
		{ id = "FR2NCY", nom = "NANCY", sigle = "NCY", c1 = rgb(245, 245, 247), c2 = rgb(200, 16, 46) },
		{ id = "FR2LMA", nom = "LE MANS", sigle = "LMA", c1 = rgb(200, 16, 46), c2 = rgb(240, 196, 25) },
		{ id = "FR2BOU", nom = "BOULOGNE", sigle = "BOU", c1 = rgb(201, 21, 43), c2 = rgb(17, 17, 17) },
	} },
	{ id = "ANG", nom = "ANGLETERRE", clubs = {
		{ id = "ANGMRO", nom = "MANCHESTER ROUGE", sigle = "MRO", c1 = rgb(200, 20, 30), c2 = rgb(17, 17, 17) },
		{ id = "ANGMCI", nom = "MANCHESTER CIEL", sigle = "MCI", c1 = rgb(125, 189, 232), c2 = rgb(20, 40, 79) },
		{ id = "ANGLRO", nom = "LIVERPOOL ROUGE", sigle = "LRO", c1 = rgb(192, 15, 32), c2 = rgb(243, 201, 72) },
		{ id = "ANGLBL", nom = "LIVERPOOL BLEU", sigle = "LBL", c1 = rgb(21, 72, 168), c2 = rgb(255, 255, 255) },
		{ id = "ANGLNO", nom = "LONDRES NORD", sigle = "LNO", c1 = rgb(216, 18, 31), c2 = rgb(255, 255, 255) },
		{ id = "ANGLBU", nom = "LONDRES BLEU", sigle = "LBU", c1 = rgb(20, 64, 164), c2 = rgb(255, 255, 255) },
		{ id = "ANGLBC", nom = "LONDRES BLANC", sigle = "LBC", c1 = rgb(245, 246, 248), c2 = rgb(20, 32, 74) },
		{ id = "ANGLES", nom = "LONDRES EST", sigle = "LES", c1 = rgb(109, 21, 48), c2 = rgb(127, 191, 230) },
		{ id = "ANGLSU", nom = "LONDRES SUD", sigle = "LSU", c1 = rgb(27, 69, 143), c2 = rgb(196, 18, 46) },
		{ id = "ANGLOU", nom = "LONDRES OUEST", sigle = "LOU", c1 = rgb(245, 245, 247), c2 = rgb(17, 17, 17) },
		{ id = "ANGNEW", nom = "NEWCASTLE", sigle = "NEW", c1 = rgb(17, 17, 17), c2 = rgb(255, 255, 255) },
		{ id = "ANGBIR", nom = "BIRMINGHAM", sigle = "BIR", c1 = rgb(107, 20, 48), c2 = rgb(143, 196, 234) },
		{ id = "ANGNOT", nom = "NOTTINGHAM", sigle = "NOT", c1 = rgb(213, 17, 29), c2 = rgb(255, 255, 255) },
		{ id = "ANGBRI", nom = "BRIGHTON", sigle = "BRI", c1 = rgb(20, 85, 184), c2 = rgb(255, 255, 255) },
		{ id = "ANGBRF", nom = "BRENTFORD", sigle = "BRF", c1 = rgb(214, 19, 34), c2 = rgb(255, 255, 255) },
		{ id = "ANGBMO", nom = "BOURNEMOUTH", sigle = "BMO", c1 = rgb(199, 15, 31), c2 = rgb(17, 17, 17) },
		{ id = "ANGWOL", nom = "WOLVERHAMPTON", sigle = "WOL", c1 = rgb(240, 165, 28), c2 = rgb(17, 17, 17) },
		{ id = "ANGLEE", nom = "LEEDS", sigle = "LEE", c1 = rgb(245, 246, 248), c2 = rgb(29, 63, 140) },
		{ id = "ANGLEI", nom = "LEICESTER", sigle = "LEI", c1 = rgb(26, 79, 174), c2 = rgb(240, 192, 64) },
		{ id = "ANGSOU", nom = "SOUTHAMPTON", sigle = "SOU", c1 = rgb(212, 20, 31), c2 = rgb(255, 255, 255) },
	} },
	{ id = "ESP", nom = "ESPAGNE", clubs = {
		{ id = "ESPMBL", nom = "MADRID BLANC", sigle = "MBL", c1 = rgb(247, 247, 250), c2 = rgb(201, 161, 58) },
		{ id = "ESPMRG", nom = "MADRID ROUGE", sigle = "MRG", c1 = rgb(200, 20, 44), c2 = rgb(255, 255, 255) },
		{ id = "ESPBAR", nom = "BARCELONE", sigle = "BAR", c1 = rgb(161, 18, 56), c2 = rgb(26, 58, 134) },
		{ id = "ESPBBL", nom = "BARCELONE BLEU", sigle = "BBL", c1 = rgb(29, 111, 190), c2 = rgb(255, 255, 255) },
		{ id = "ESPSRO", nom = "SÉVILLE ROUGE", sigle = "SRO", c1 = rgb(246, 246, 248), c2 = rgb(207, 20, 39) },
		{ id = "ESPSVE", nom = "SÉVILLE VERT", sigle = "SVE", c1 = rgb(11, 139, 74), c2 = rgb(255, 255, 255) },
		{ id = "ESPVAL", nom = "VALENCE", sigle = "VAL", c1 = rgb(246, 246, 248), c2 = rgb(17, 17, 17) },
		{ id = "ESPVIL", nom = "VILLARREAL", sigle = "VIL", c1 = rgb(247, 221, 26), c2 = rgb(26, 74, 149) },
		{ id = "ESPBIL", nom = "BILBAO", sigle = "BIL", c1 = rgb(211, 17, 31), c2 = rgb(255, 255, 255) },
		{ id = "ESPSSE", nom = "SAINT-SÉBASTIEN", sigle = "SSE", c1 = rgb(21, 82, 173), c2 = rgb(255, 255, 255) },
		{ id = "ESPVIG", nom = "VIGO", sigle = "VIG", c1 = rgb(140, 199, 234), c2 = rgb(208, 24, 48) },
		{ id = "ESPGRA", nom = "GRENADE", sigle = "GRA", c1 = rgb(196, 21, 42), c2 = rgb(255, 255, 255) },
		{ id = "ESPMAJ", nom = "MAJORQUE", sigle = "MAJ", c1 = rgb(210, 17, 38), c2 = rgb(17, 17, 17) },
		{ id = "ESPPAM", nom = "PAMPELUNE", sigle = "PAM", c1 = rgb(193, 15, 38), c2 = rgb(21, 34, 76) },
		{ id = "ESPGIR", nom = "GÉRONE", sigle = "GIR", c1 = rgb(212, 20, 42), c2 = rgb(255, 255, 255) },
		{ id = "ESPGET", nom = "GETAFE", sigle = "GET", c1 = rgb(20, 80, 164), c2 = rgb(255, 255, 255) },
		{ id = "ESPVIT", nom = "VITORIA", sigle = "VIT", c1 = rgb(26, 79, 180), c2 = rgb(255, 255, 255) },
		{ id = "ESPMVA", nom = "MADRID VALLÉE", sigle = "MVA", c1 = rgb(245, 245, 247), c2 = rgb(215, 25, 42) },
		{ id = "ESPLPA", nom = "LAS PALMAS", sigle = "LPA", c1 = rgb(245, 212, 28), c2 = rgb(30, 79, 168) },
		{ id = "ESPVAD", nom = "VALLADOLID", sigle = "VAD", c1 = rgb(106, 42, 134), c2 = rgb(255, 255, 255) },
	} },
	{ id = "ITA", nom = "ITALIE", clubs = {
		{ id = "ITATBN", nom = "TURIN BLANC-NOIR", sigle = "TBN", c1 = rgb(17, 17, 17), c2 = rgb(255, 255, 255) },
		{ id = "ITATGR", nom = "TURIN GRENAT", sigle = "TGR", c1 = rgb(122, 20, 38), c2 = rgb(255, 255, 255) },
		{ id = "ITAMIR", nom = "MILAN ROUGE", sigle = "MIR", c1 = rgb(195, 17, 31), c2 = rgb(17, 17, 17) },
		{ id = "ITAMIB", nom = "MILAN BLEU", sigle = "MIB", c1 = rgb(20, 71, 166), c2 = rgb(17, 17, 17) },
		{ id = "ITARRO", nom = "ROME ROUGE", sigle = "RRO", c1 = rgb(138, 18, 38), c2 = rgb(240, 168, 30) },
		{ id = "ITARCI", nom = "ROME CIEL", sigle = "RCI", c1 = rgb(135, 196, 234), c2 = rgb(255, 255, 255) },
		{ id = "ITANAP", nom = "NAPLES", sigle = "NAP", c1 = rgb(26, 147, 216), c2 = rgb(255, 255, 255) },
		{ id = "ITAFLO", nom = "FLORENCE", sigle = "FLO", c1 = rgb(90, 42, 136), c2 = rgb(255, 255, 255) },
		{ id = "ITABGA", nom = "BERGAME", sigle = "BGA", c1 = rgb(26, 74, 156), c2 = rgb(17, 17, 17) },
		{ id = "ITABOL", nom = "BOLOGNE", sigle = "BOL", c1 = rgb(166, 20, 42), c2 = rgb(26, 47, 99) },
		{ id = "ITAGRO", nom = "GÊNES ROUGE", sigle = "GRO", c1 = rgb(179, 18, 42), c2 = rgb(22, 38, 78) },
		{ id = "ITAGBL", nom = "GÊNES BLEU", sigle = "GBL", c1 = rgb(27, 86, 168), c2 = rgb(255, 255, 255) },
		{ id = "ITAVER", nom = "VÉRONE", sigle = "VER", c1 = rgb(243, 205, 28), c2 = rgb(28, 63, 142) },
		{ id = "ITAUDI", nom = "UDINE", sigle = "UDI", c1 = rgb(244, 244, 246), c2 = rgb(17, 17, 17) },
		{ id = "ITACAG", nom = "CAGLIARI", sigle = "CAG", c1 = rgb(168, 20, 48), c2 = rgb(27, 47, 102) },
		{ id = "ITAPRM", nom = "PARME", sigle = "PRM", c1 = rgb(243, 210, 28), c2 = rgb(28, 63, 148) },
		{ id = "ITALEC", nom = "LECCE", sigle = "LEC", c1 = rgb(243, 204, 26), c2 = rgb(211, 20, 42) },
		{ id = "ITACOM", nom = "CÔME", sigle = "COM", c1 = rgb(26, 77, 162), c2 = rgb(255, 255, 255) },
		{ id = "ITAPAL", nom = "PALERME", sigle = "PAL", c1 = rgb(240, 164, 191), c2 = rgb(17, 17, 17) },
		{ id = "ITAVEN", nom = "VENISE", sigle = "VEN", c1 = rgb(232, 112, 30), c2 = rgb(12, 107, 66) },
	} },
	{ id = "ALL", nom = "ALLEMAGNE", clubs = {
		{ id = "ALLMUR", nom = "MUNICH ROUGE", sigle = "MUR", c1 = rgb(211, 17, 31), c2 = rgb(255, 255, 255) },
		{ id = "ALLDOR", nom = "DORTMUND", sigle = "DOR", c1 = rgb(248, 220, 18), c2 = rgb(17, 17, 17) },
		{ id = "ALLLEV", nom = "LEVERKUSEN", sigle = "LEV", c1 = rgb(17, 17, 17), c2 = rgb(224, 27, 38) },
		{ id = "ALLLPZ", nom = "LEIPZIG", sigle = "LPZ", c1 = rgb(245, 246, 248), c2 = rgb(214, 24, 44) },
		{ id = "ALLFRA", nom = "FRANCFORT", sigle = "FRA", c1 = rgb(17, 17, 17), c2 = rgb(224, 27, 38) },
		{ id = "ALLSTU", nom = "STUTTGART", sigle = "STU", c1 = rgb(245, 245, 247), c2 = rgb(216, 23, 31) },
		{ id = "ALLBEB", nom = "BERLIN BLEU", sigle = "BEB", c1 = rgb(21, 83, 171), c2 = rgb(255, 255, 255) },
		{ id = "ALLBEF", nom = "BERLIN FER", sigle = "BEF", c1 = rgb(210, 20, 31), c2 = rgb(243, 204, 26) },
		{ id = "ALLBRM", nom = "BRÊME", sigle = "BRM", c1 = rgb(15, 138, 80), c2 = rgb(255, 255, 255) },
		{ id = "ALLHAM", nom = "HAMBOURG", sigle = "HAM", c1 = rgb(245, 246, 248), c2 = rgb(26, 76, 158) },
		{ id = "ALLHBR", nom = "HAMBOURG BRUN", sigle = "HBR", c1 = rgb(92, 58, 34), c2 = rgb(255, 255, 255) },
		{ id = "ALLGEL", nom = "GELSENKIRCHEN", sigle = "GEL", c1 = rgb(20, 80, 168), c2 = rgb(255, 255, 255) },
		{ id = "ALLMGB", nom = "MÖNCHENGLADBACH", sigle = "MGB", c1 = rgb(245, 246, 248), c2 = rgb(17, 17, 17) },
		{ id = "ALLCOL", nom = "COLOGNE", sigle = "COL", c1 = rgb(212, 20, 31), c2 = rgb(255, 255, 255) },
		{ id = "ALLFRI", nom = "FRIBOURG", sigle = "FRI", c1 = rgb(207, 20, 32), c2 = rgb(17, 17, 17) },
		{ id = "ALLMAY", nom = "MAYENCE", sigle = "MAY", c1 = rgb(204, 21, 36), c2 = rgb(255, 255, 255) },
		{ id = "ALLWOB", nom = "WOLFSBOURG", sigle = "WOB", c1 = rgb(102, 179, 46), c2 = rgb(255, 255, 255) },
		{ id = "ALLAUG", nom = "AUGSBOURG", sigle = "AUG", c1 = rgb(244, 244, 246), c2 = rgb(184, 23, 44) },
	} },
	{ id = "EUR", nom = "EUROPE", clubs = {
		{ id = "EURLIR", nom = "LISBONNE ROUGE", sigle = "LIR", c1 = rgb(211, 18, 31), c2 = rgb(255, 255, 255) },
		{ id = "EURLIV", nom = "LISBONNE VERT", sigle = "LIV", c1 = rgb(11, 138, 76), c2 = rgb(255, 255, 255) },
		{ id = "EURPOR", nom = "PORTO", sigle = "POR", c1 = rgb(27, 86, 176), c2 = rgb(255, 255, 255) },
		{ id = "EURAMS", nom = "AMSTERDAM", sigle = "AMS", c1 = rgb(246, 246, 248), c2 = rgb(211, 18, 31) },
		{ id = "EUREIN", nom = "EINDHOVEN", sigle = "EIN", c1 = rgb(211, 18, 31), c2 = rgb(255, 255, 255) },
		{ id = "EURROT", nom = "ROTTERDAM", sigle = "ROT", c1 = rgb(211, 18, 31), c2 = rgb(255, 255, 255) },
		{ id = "EURBRU", nom = "BRUGES", sigle = "BRU", c1 = rgb(20, 80, 164), c2 = rgb(17, 17, 17) },
		{ id = "EURBXL", nom = "BRUXELLES", sigle = "BXL", c1 = rgb(90, 42, 134), c2 = rgb(255, 255, 255) },
		{ id = "EURGLV", nom = "GLASGOW VERT", sigle = "GLV", c1 = rgb(11, 138, 76), c2 = rgb(255, 255, 255) },
		{ id = "EURGLB", nom = "GLASGOW BLEU", sigle = "GLB", c1 = rgb(20, 80, 176), c2 = rgb(255, 255, 255) },
		{ id = "EURILI", nom = "ISTANBUL LION", sigle = "ILI", c1 = rgb(168, 20, 42), c2 = rgb(243, 168, 28) },
		{ id = "EURICA", nom = "ISTANBUL CANARI", sigle = "ICA", c1 = rgb(20, 40, 92), c2 = rgb(244, 220, 28) },
		{ id = "EURINO", nom = "ISTANBUL NOIR", sigle = "INO", c1 = rgb(17, 17, 17), c2 = rgb(255, 255, 255) },
		{ id = "EURATH", nom = "ATHÈNES", sigle = "ATH", c1 = rgb(12, 138, 74), c2 = rgb(255, 255, 255) },
		{ id = "EURPIR", nom = "LE PIRÉE", sigle = "PIR", c1 = rgb(208, 20, 31), c2 = rgb(255, 255, 255) },
		{ id = "EURDON", nom = "DONETSK", sigle = "DON", c1 = rgb(238, 122, 26), c2 = rgb(17, 17, 17) },
		{ id = "EURBEL", nom = "BELGRADE ROUGE", sigle = "BEL", c1 = rgb(208, 20, 31), c2 = rgb(255, 255, 255) },
		{ id = "EURSAL", nom = "SALZBOURG", sigle = "SAL", c1 = rgb(245, 245, 247), c2 = rgb(208, 20, 31) },
	} },
	{ id = "MON", nom = "MONDE", clubs = {
		{ id = "MONCRO", nom = "CASABLANCA ROUGE", sigle = "CRO", c1 = rgb(208, 17, 31), c2 = rgb(255, 255, 255) },
		{ id = "MONCVE", nom = "CASABLANCA VERT", sigle = "CVE", c1 = rgb(11, 138, 72), c2 = rgb(255, 255, 255) },
		{ id = "MONRAB", nom = "RABAT", sigle = "RAB", c1 = rgb(20, 20, 26), c2 = rgb(255, 255, 255) },
		{ id = "MONALV", nom = "ALGER VERT", sigle = "ALV", c1 = rgb(12, 138, 72), c2 = rgb(211, 18, 31) },
		{ id = "MONALR", nom = "ALGER ROUGE", sigle = "ALR", c1 = rgb(200, 17, 31), c2 = rgb(17, 17, 17) },
		{ id = "MONKAB", nom = "KABYLIE", sigle = "KAB", c1 = rgb(244, 214, 28), c2 = rgb(12, 138, 72) },
		{ id = "MONTRO", nom = "TUNIS ROUGE-OR", sigle = "TRO", c1 = rgb(211, 18, 31), c2 = rgb(244, 204, 26) },
		{ id = "MONTRB", nom = "TUNIS ROUGE", sigle = "TRB", c1 = rgb(211, 18, 31), c2 = rgb(255, 255, 255) },
		{ id = "MONCAI", nom = "LE CAIRE ROUGE", sigle = "CAI", c1 = rgb(207, 17, 31), c2 = rgb(255, 255, 255) },
		{ id = "MONCAB", nom = "LE CAIRE BLANC", sigle = "CAB", c1 = rgb(245, 245, 247), c2 = rgb(211, 18, 31) },
		{ id = "MONRIB", nom = "RIYAD BLEU", sigle = "RIB", c1 = rgb(20, 85, 180), c2 = rgb(255, 255, 255) },
		{ id = "MONRIJ", nom = "RIYAD JAUNE", sigle = "RIJ", c1 = rgb(244, 208, 28), c2 = rgb(26, 63, 148) },
		{ id = "MONDJE", nom = "DJEDDAH", sigle = "DJE", c1 = rgb(242, 200, 28), c2 = rgb(17, 17, 17) },
		{ id = "MONMIA", nom = "MIAMI ROSE", sigle = "MIA", c1 = rgb(244, 168, 196), c2 = rgb(17, 17, 17) },
		{ id = "MONLAN", nom = "LOS ANGELES", sigle = "LAN", c1 = rgb(17, 17, 17), c2 = rgb(200, 166, 90) },
		{ id = "MONRIR", nom = "RIO ROUGE-NOIR", sigle = "RIR", c1 = rgb(200, 17, 31), c2 = rgb(17, 17, 17) },
		{ id = "MONSPV", nom = "SAO PAULO VERT", sigle = "SPV", c1 = rgb(10, 107, 60), c2 = rgb(255, 255, 255) },
		{ id = "MONSAN", nom = "SANTOS", sigle = "SAN", c1 = rgb(245, 245, 247), c2 = rgb(17, 17, 17) },
		{ id = "MONBAB", nom = "BUENOS AIRES BLEU", sigle = "BAB", c1 = rgb(20, 48, 110), c2 = rgb(244, 200, 26) },
		{ id = "MONBAR", nom = "BUENOS AIRES ROUGE", sigle = "BAR", c1 = rgb(245, 245, 247), c2 = rgb(211, 18, 31) },
	} },
} }
-- Tenues neutres : gardiens, et extérieur quand les deux équipes se ressemblent
Clubs.Gardiens = { GAR1 = rgb(232, 96, 30), GAR2 = rgb(24, 160, 120), GAR3 = rgb(70, 74, 86) }
Clubs.Arbitres = { ARB1 = rgb(222, 232, 64), ARB2 = rgb(28, 30, 38) }
Clubs.Exterieurs = { EXT1 = { rgb(240, 241, 245), rgb(24, 34, 66) }, EXT2 = { rgb(22, 24, 32), rgb(230, 190, 80) }, EXT3 = { rgb(232, 200, 40), rgb(24, 34, 66) } }
Clubs.Tous, Clubs.parId = {}, {}
for _, l in Clubs.Ligues do
	for _, c in l.clubs do
		table.insert(Clubs.Tous, c)
		c.n, c.ligue = #Clubs.Tous, l
		Clubs.parId[c.id] = c
	end
end
function Clubs.ecart(a, b)
	return math.sqrt((a.R - b.R) ^ 2 + (a.G - b.G) ^ 2 + (a.B - b.B) ^ 2)
end
-- La tenue la plus différente des couleurs données
function Clubs.contraste(choix, couleurs)
	local mieux, note = nil, -1
	for id, x in choix do
		local pire = 9
		for _, c in couleurs do
			pire = math.min(pire, Clubs.ecart(if type(x) == "table" then x[1] else x, c))
		end
		if pire > note or (pire == note and id < mieux) then
			mieux, note = id, pire
		end
	end
	return mieux
end
-- Écrit les noms dans une langue : « LONDRES BLEU » devient « LONDON BLUE »
function Clubs.traduire(langue)
	local mots = require(script.Parent:WaitForChild("Langues"):WaitForChild("villes"))[langue] or {}
	for _, c in Clubs.Tous do
		c.nomFr = c.nomFr or c.nom
		local nom = c.nomFr
		for _, le in { "LE PIRÉE", "LE CAIRE" } do
			nom = string.gsub(nom, le, mots[le] or le)
		end
		local l = string.split(nom, " ")
		for i, m in l do
			l[i] = mots[m] or m
		end
		c.nom = table.concat(l, " ")
	end
end
return Clubs
