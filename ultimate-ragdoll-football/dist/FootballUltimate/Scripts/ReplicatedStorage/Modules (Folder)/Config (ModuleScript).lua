--[[
	Config (ModuleScript) — ReplicatedStorage/Modules/Config
	Toutes les valeurs de réglage du jeu, partagées entre serveur et clients.
	Le serveur reste la seule autorité : le client ne lit ces valeurs que pour l'affichage
	et pour éviter d'envoyer des requêtes inutiles.
]]

local Config = {}

Config.GameName = "FOOTBALL ULTIMATE"

-- Le joueur Home attaque vers +X, le joueur Away attaque vers -X.
Config.Teams = {
	Home = {
		Name = "DOMICILE",
		Color = Color3.fromRGB(40, 125, 255),
		BrickColor = BrickColor.new("Really blue"),
		AttackDirection = 1,
	},
	Away = {
		Name = "EXTÉRIEUR",
		Color = Color3.fromRGB(255, 72, 48),
		BrickColor = BrickColor.new("Really red"),
		AttackDirection = -1,
	},
}

Config.Field = {
	Center = Vector3.new(0, 0.5, 0), -- Y = hauteur de la surface du terrain
	Length = 220, -- axe X (ligne de but à ligne de but)
	Width = 140, -- axe Z (touche à touche)
	SideMargin = 6, -- espace jouable entre la ligne de touche et le mur
	LineThickness = 0.8,
	GoalWidth = 26,
	GoalHeight = 10,
	GoalDepth = 7,
	PostThickness = 1,
	WallHeight = 45,
	PenaltyAreaDepth = 36,
	PenaltyAreaWidth = 72,
	GoalAreaDepth = 12,
	GoalAreaWidth = 40,
	CenterCircleRadius = 20,
	StripeCount = 12,
	GrassColorA = Color3.fromRGB(62, 138, 54),
	GrassColorB = Color3.fromRGB(54, 124, 47),
}

Config.Ball = {
	Diameter = 2.6,
	Density = 0.35,
	Friction = 0.4,
	Elasticity = 0.68, -- rebonds bien visibles
	GravityScale = 0.62, -- 1 = gravité Roblox normale. < 1 = ballon plus "flottant"
	GroundDrag = 0.9, -- freinage au sol (par seconde)
	AirDrag = 0.06, -- freinage dans l'air (par seconde)
	MaxSpeed = 170,
}

Config.Kick = {
	Range = 7, -- distance horizontale max joueur → ballon (studs), avec marge réseau
	VerticalMin = -6.5, -- ballon.Y - HRP.Y minimum
	VerticalMax = 5.2, -- ballon.Y - HRP.Y maximum (5.2 = tête en sautant)
	Cooldown = 0.35,
	NoDribbleAfterKick = 0.35,
	ChargeTime = 1.0, -- secondes pour atteindre 100 % de puissance
	InputBuffer = 0.3, -- un tir relâché juste avant d'atteindre le ballon part quand même
	MinPitch = -0.8,
	MaxPitch = 0.55,
	Shot = {
		MinSpeed = 45,
		MaxSpeed = 125,
		MinLift = 6,
		MaxLift = 34,
		-- Hauteur choisie avec la caméra (SkillDefinitions.shotLevel, de -1 à 1)
		GroundLift = 1.5, -- caméra vers le bas : ras de terre
		LobLift = 42, -- caméra vers le haut : montée ajoutée...
		LobSlow = 0.25, -- ... et vitesse retirée
	},
	Pass = {
		Speed = 58,
		MinSpeed = 38,
		MaxSpeed = 95,
		DistanceFactor = 0.85,
		Lift = 5,
		PitchLift = 60,
		AssistAngle = 40, -- degrés : cône de recherche d'un coéquipier
		AssistRange = 130,
		LeadTime = 0.35, -- anticipation de la course du coéquipier
	},
	-- Tête : ballon au-dessus du bassin (ballon.Y - HRP.Y >= MinOffset)
	Header = {
		MinOffset = 1.2,
		SpeedFactor = 0.68,
		Lift = 9,
		PitchLift = 30,
	},
	-- Reprise de volée : ballon en l'air (au-dessus de MinHeight) mais pas assez haut pour une tête
	Volley = {
		MinHeight = 2.4, -- hauteur du centre du ballon au-dessus de la pelouse
		SpeedFactor = 1.12,
		LiftFactor = 0.55,
	},
}

Config.Dribble = {
	Radius = 4.6, -- distance de prise du ballon
	CaptureSpeed = 36, -- au-dessus, le ballon n'est pas contrôlé (il faut le jouer ou l'arrêter)
	PassCaptureSpeed = 100, -- sauf pour le destinataire d'une passe
	Lead = 2.3, -- ballon verrouillé devant le pied...
	LeadPerSpeed = 0.03, -- ... un peu plus loin en sprint
	Stiffness = 14, -- fermeté du verrouillage
	ReleaseDistance = 8,
	Interval = 0.1, -- cadence d'enregistrement des touches
}

Config.Movement = {
	WalkSpeed = 18,
	SprintSpeed = 27,
	JumpPower = 46,
	MaxStamina = 100,
	SprintDrain = 20, -- par seconde
	StaminaRegen = 14, -- par seconde
	RegenDelay = 0.8,
	MinStaminaToSprint = 15,
}

-- Caméra du match (MatchCamera) et direction : 100 % client, aucun effet sur les règles
Config.Camera = {
	Distance = 17,
	MinDistance = 12,
	MaxDistance = 26,
	Height = 6.5, -- au-dessus du bassin
	Tilt = -0.23, -- la caméra regarde un peu vers le bas (radians)
	TurnSpeed = 2.7, -- virage maximum quand on tient une direction de côté (radians/s)
	SideAngle = 52, -- degrés : une touche de côté fait partir le joueur dans cette diagonale, tout de suite
	UTurnAngle = 125, -- degrés : au-delà (touche arrière) c'est un demi-tour
	UTurnDelay = 0.16, -- un petit appui en arrière fait seulement reculer
	BallDelay = 0.5, -- à l'arrêt sans le ballon, la caméra se tourne vers lui après ce temps
	ManualTime = 1.2, -- après un geste de souris ou de doigt, la caméra se remet en place toute seule
	MouseSpeed = 0.0032,
	TouchSpeed = 0.006,
	StickSpeed = 2.8,
	MinPitch = -0.6,
	MaxPitch = 0.35,
}

-- Aide au tir (ShotAim) : le tir part vers le but, les flèches choisissent le côté
Config.ShotAssist = {
	MaxDistance = 130, -- plus loin, le tir part simplement devant le joueur
	BackAngle = 110, -- degrés : but dans le dos = pas d'aide
	SideSpeed = 2.4, -- vitesse de déplacement de la visée d'un poteau à l'autre
	Reach = 0.4, -- fraction de la largeur du but visée au maximum, de chaque côté du centre
	Height = 0.42, -- hauteur visée (fraction de la hauteur du but)
	Spin = 0.55, -- effet ajouté en visant un poteau
}

Config.Match = {
	Duration = 240, -- valeur par défaut ; chaque mode a sa durée (ModeDefinitions)
	KickoffCountdown = 3,
	GoalCelebration = 5,
	FullTimeDuration = 10,
	StudioMinPlayers = 1, -- dans Studio, un seul joueur suffit pour lancer un match (tests)
	ReturnToLobbyDelay = 12, -- serveurs réservés : retour au lobby après la fin du match
	ForfeitDelay = 20, -- une équipe vide pendant ce temps (modes à équipes fixes) perd par forfait
	AssistWindow = 10, -- une passe compte comme décisive si le but suit dans ce délai
}

-- Ragdoll : le corps devient physique (BallSocketConstraints), simulé par le serveur
Config.Ragdoll = {
	MaxDuration = 4, -- sécurité : un ragdoll ne dure jamais plus longtemps
	GetUpHeight = 2.6, -- hauteur de remise debout au-dessus du torse
	ManualDuration = 2.5, -- touche R (se laisser tomber)
	ManualCooldown = 3,
	ManualMinTime = 0.6, -- délai avant de pouvoir se relever avec R
}

Config.Actions = {
	Tackle = {
		Cooldown = 1.4,
		Stamina = 14,
		Speed = 46, -- vitesse de la glissade
		Lift = 5,
		Duration = 0.95, -- durée au sol du tacleur
		Window = 0.6, -- période pendant laquelle le tacle peut toucher
		HitRadius = 3.4,
		BallRadius = 4.2,
		BallSpeed = 40,
		VictimDuration = 1.8,
		VictimKnock = 32,
		VictimLift = 14,
	},
	Dive = {
		Cooldown = 1.6,
		Stamina = 12,
		Speed = 38,
		Lift = 24,
		Duration = 1.15,
		Window = 0.85,
		BallReach = 2.4, -- distance au corps pour toucher le ballon
		DeflectMinSpeed = 26,
		DeflectMaxSpeed = 62,
		DeflectLift = 18,
		SaveMinSpeed = 25, -- vitesse du ballon vers son propre but pour compter un arrêt
		SaveMaxDistance = 60, -- distance max à son propre but
	},
	Bump = {
		MinClosingSpeed = 30, -- choc à pleine course entre adversaires
		Radius = 3.6,
		Knock = 0.7,
		Lift = 10,
		Duration = 1.1,
		PairCooldown = 1.5,
	},
	BallKnock = {
		MinSpeed = 100, -- un ballon frappé plus vite que ça renverse le joueur touché
		Knock = 22,
		Lift = 8,
		Duration = 0.9,
	},
	Celebrate = {
		Cooldown = 2,
		Duration = 1.8,
		-- vitesse linéaire (avant, haut) et rotation (rad/s autour de l'axe latéral)
		Moves = {
			Glissade = { Forward = 42, Up = 4, Spin = 0 },
			Salto = { Forward = 6, Up = 62, Spin = -11 },
			Plongeon = { Forward = 28, Up = 26, Spin = 4 },
			Etoile = { Forward = -14, Up = 30, Spin = 7 },
			-- Debout, animées (ReplicatedStorage/Modules/Poses) ; on peut continuer à courir
			Poings = { Pose = 2.4 },
			Avion = { Pose = 3 },
			Robot = { Pose = 3 },
			Danse = { Pose = 3.4 },
			Couronne = { Pose = 2.8 },
		},
		Order = { "Poings", "Glissade", "Salto", "Plongeon", "Etoile", "Avion", "Robot", "Danse", "Couronne" },
	},
}

-- Matchmaking entre serveurs (jeu publié uniquement)
Config.Matchmaking = {
	StudioMode = "QuickMatch", -- mode lancé au démarrage d'un test Studio
	QueueEntryLifetime = 90, -- une entrée de file non rafraîchie expire (joueur déconnecté)
	RefreshInterval = 30,
	PollInterval = 4, -- chaque serveur vérifie si ses joueurs en file ont un match
	MatchmakerInterval = 5, -- fréquence de formation des matchs
	PlayersExpectedTimeout = 30, -- un serveur réservé attend ses joueurs au plus ce temps
	RankedBaseSpread = 150, -- écart de cote accepté au départ
	RankedSpreadGrowth = 6, -- + n points d'écart par seconde d'attente
	RankedMaxSpread = 700,
	StartingMMR = 1000,
	PlacementMatches = 10, -- matchs de placement : la cote bouge 2x plus vite
}

-- Sauvegarde DataStore
Config.Data = {
	StoreName = "URF_PlayerData_v1", -- changer le suffixe = repartir de zéro (ne jamais réutiliser un ancien nom)
	AutosaveInterval = 120, -- secondes
	LockTimeout = 900, -- un verrou de session plus vieux que ça est considéré comme abandonné (crash serveur)
	LoadAttempts = 5,
	HistorySize = 10, -- derniers matchs conservés
}

-- Note de match et XP (calculées par le serveur en fin de match)
Config.Progression = {
	MinPlayedFraction = 0.3, -- part minimale du match jouée pour qu'il compte
	Rating = {
		Base = 6.0,
		Goal = 1.0,
		Assist = 0.7,
		Save = 0.5,
		Tackle = 0.25,
		Shot = 0.05,
		OwnGoal = -0.8,
		Foul = -0.2,
		Yellow = -0.5,
		Red = -1.5,
		Win = 0.6,
		Draw = 0.1,
		Loss = -0.4,
		Min = 3.0,
		Max = 10.0,
	},
	XP = {
		MatchPlayed = 50,
		Win = 60,
		Draw = 25,
		Goal = 25,
		Assist = 15,
		Save = 12,
		Tackle = 6,
		RatingBonusPerPoint = 20, -- par point de note au-dessus de 6
		ManOfTheMatch = 30,
		MaxPerMatch = 450,
	},
	BuildChangeCooldown = 3,
}

-- Boutique
Config.Shop = {
	-- Packs de pièces en Robux (Developer Products). Laisser productId = 0 tant que le produit n'est pas créé
	-- (Création → ton expérience → Monétisation → Developer Products), puis coller son identifiant.
	-- robux = prix affiché : il doit être identique au prix du produit créé sur Roblox. Plus le pack est gros,
	-- moins l'unité coûte cher ; maximum 1 000 Robux partout.
	CreditPacks = {
		{ productId = 0, credits = 500, robux = 49, name = "Petit sac" },
		{ productId = 0, credits = 1200, robux = 109, name = "Sac" },
		{ productId = 0, credits = 3000, robux = 249, name = "Coffre" },
		{ productId = 0, credits = 6000, robux = 449, name = "Grand coffre" },
		{ productId = 0, credits = 15000, robux = 1000, name = "Trésor" },
	},
	-- Énergie : chaque boisson remplit la jauge d'endurance une fois (EnergyManager).
	EnergyPacks = {
		{ productId = 0, energy = 1, robux = 15, name = "Canette" },
		{ productId = 0, energy = 5, robux = 65, name = "Pack de 5" },
		{ productId = 0, energy = 10, robux = 120, name = "Pack de 10" },
		{ productId = 0, energy = 25, robux = 275, name = "Caisse" },
		{ productId = 0, energy = 50, robux = 525, name = "Grande caisse" },
		{ productId = 0, energy = 100, robux = 1000, name = "Réserve du club" },
	},
	-- Prix validés : pass de la saison (8 semaines) et licence pour fonder un club de pros
	SeasonPass = { productId = 0, robux = 399, name = "Pass de saison" },
	ClubLicence = { productId = 0, robux = 199, name = "Licence de club" },
	-- Lots d'objets : moins chers que les objets achetés un par un. Un objet déjà possédé est rendu en pièces.
	Bundles = {
		{
			productId = 0,
			robux = 349,
			name = "Tous les dribbles",
			category = "Dribbles",
			items = { "Sombrero", "Elastico", "Passement", "Virgule", "Toupie", "ArcEnCiel" },
		},
		{
			productId = 0,
			robux = 499,
			name = "Toutes les coiffures",
			category = "Hairstyles",
			items = {
				"Brosse",
				"Meche",
				"Pics",
				"Boucles",
				"NuqueLongue",
				"Chignon",
				"Tresses",
				"Dreads",
				"Crete",
				"Afro",
			},
		},
		{
			productId = 0,
			robux = 899,
			name = "Tous les looks",
			category = "Looks",
			items = { "Buteur", "Magicien", "Mur", "Fusee", "Capitaine", "Maestro", "Legende", "Rebelle" },
		},
		{
			productId = 0,
			robux = 449,
			name = "4 tenues",
			category = "Outfits",
			items = { "CRS", "TMP", "NEO", "DYN" },
		},
		{
			productId = 0,
			robux = 699,
			name = "4 tenues rares",
			category = "Outfits",
			items = { "PHX", "LUM", "LIO", "CMT" },
		},
		{
			productId = 0,
			robux = 1000,
			name = "Les 8 tenues",
			category = "Outfits",
			items = { "PHX", "LUM", "LIO", "CMT", "CRS", "TMP", "NEO", "DYN" },
		},
	},
	-- Objets achetables directement en Robux (Developer Products). robux = prix conseillé à la création.
	-- Clé : "Catégorie/objet". Chaque objet reste aussi achetable en pièces.
	ItemProducts = {
		["Outfits/PHX"] = { productId = 0, robux = 249 },
		["Outfits/LUM"] = { productId = 0, robux = 249 },
		["Outfits/LIO"] = { productId = 0, robux = 249 },
		["Outfits/CMT"] = { productId = 0, robux = 249 },
		["Outfits/CRS"] = { productId = 0, robux = 149 },
		["Outfits/TMP"] = { productId = 0, robux = 149 },
		["Outfits/NEO"] = { productId = 0, robux = 149 },
		["Outfits/DYN"] = { productId = 0, robux = 149 },
		["Looks/Buteur"] = { productId = 0, robux = 149 },
		["Looks/Magicien"] = { productId = 0, robux = 149 },
		["Looks/Mur"] = { productId = 0, robux = 99 },
		["Looks/Fusee"] = { productId = 0, robux = 149 },
		["Looks/Capitaine"] = { productId = 0, robux = 149 },
		["Looks/Maestro"] = { productId = 0, robux = 199 },
		["Looks/Legende"] = { productId = 0, robux = 199 },
		["Looks/Rebelle"] = { productId = 0, robux = 199 },
		["Hairstyles/Brosse"] = { productId = 0, robux = 49 },
		["Hairstyles/Meche"] = { productId = 0, robux = 59 },
		["Hairstyles/Pics"] = { productId = 0, robux = 59 },
		["Hairstyles/Boucles"] = { productId = 0, robux = 69 },
		["Hairstyles/NuqueLongue"] = { productId = 0, robux = 69 },
		["Hairstyles/Chignon"] = { productId = 0, robux = 79 },
		["Hairstyles/Tresses"] = { productId = 0, robux = 89 },
		["Hairstyles/Dreads"] = { productId = 0, robux = 89 },
		["Hairstyles/Crete"] = { productId = 0, robux = 99 },
		["Hairstyles/Afro"] = { productId = 0, robux = 99 },
		["Dribbles/Sombrero"] = { productId = 0, robux = 99 },
		["Dribbles/Elastico"] = { productId = 0, robux = 99 },
		["Dribbles/Passement"] = { productId = 0, robux = 79 },
		["Dribbles/Virgule"] = { productId = 0, robux = 79 },
		["Dribbles/Toupie"] = { productId = 0, robux = 79 },
		["Dribbles/ArcEnCiel"] = { productId = 0, robux = 99 },
	},
}

-- Boissons énergétiques. Interdites en classé : là, seul le niveau compte.
Config.Energy = {
	Free = 3, -- offertes à chaque nouveau joueur
	MaxPerMatch = 3,
	Cooldown = 20, -- secondes entre deux boissons
	UsefulBelow = 70, -- refusée si l'endurance est déjà au-dessus (rien n'est gaspillé)
}

-- Fautes et arbitrage (FoulDefinitions pour la liste des 5 fautes)
Config.Fouls = {
	StoppageCooldown = 1.5, -- une seule faute sifflée par arrêt de jeu
	TackleLateDistance = 7, -- tacle qui touche un adversaire à plus de 7 studs du ballon = sans le ballon
	TackleBehindDot = 0.45, -- tacle dans le dos : direction du tacle alignée avec le regard de la victime
	ChargeMinSpeedRatio = 1.6, -- l'attaquant arrive au moins 1,6× plus vite que la victime
	ChargeBallDistance = 8, -- la victime n'a pas le ballon à moins de 8 studs
	HandballMinHeight = 1.6, -- ballon au-dessus du sol (centre) : on ignore les rebonds au ras du sol
	FreeKickWallDistance = 10, -- adversaires repoussés à 10 studs du ballon
	FreeKickWhitelistTime = 6, -- l'équipe qui tire le coup franc a seule le droit de toucher le ballon
	SetPieceCountdown = 2,
	SuggestionLifetime = 15, -- mode Arbitre : durée de vie d'une faute proposée
	RefereeXP = 80, -- XP de l'arbitre en fin de match
	SendOffOnRed = true, -- carton rouge = exclu jusqu'à la fin du match
}

-- Gardiens de but
Config.Goalkeeper = {
	AutoAssignMinTeamSize = 3, -- un gardien est désigné automatiquement à partir de 3 joueurs
	CatchRadius = 3.6, -- distance HumanoidRootPart → ballon pour l'attraper debout
	CatchMaxSpeed = 95, -- au-delà, le ballon est seulement repoussé (frappe trop puissante)
	HoldMax = 6, -- secondes maximum ballon en main
	PuntBoost = 1.15, -- dégagement à la main / au pied plus puissant
	DiveSpeedMultiplier = 1.2,
	DiveReachMultiplier = 1.4,
	DiveCooldownMultiplier = 0.8,
}

-- Tutoriel des nouveaux joueurs
Config.Tutorial = {
	RewardCredits = 150, -- donné une seule fois, si le tutoriel est terminé (pas s'il est passé)
}

-- Identifiants audio (rbxassetid://...) à renseigner avec des sons libres de droits
-- de la Creator Store. Laisser vide = pas de son (aucune erreur).
Config.Sounds = {
	Kick = "",
	Bounce = "", -- rebond du ballon (joué chez chaque joueur, volume selon la force)
	Goal = "",
	Whistle = "", -- sifflet par défaut, remplacé par les quatre suivants s'ils sont renseignés
	WhistleShort = "", -- coup d'envoi, reprise
	WhistleFoul = "", -- faute
	WhistleGoal = "", -- but
	WhistleEnd = "", -- fin du match, trois coups
	Energy = "", -- boisson énergétique
	CrowdChant = "", -- chant de supporters, joué de temps en temps
	CrowdBoo = "", -- sifflets du public sur une faute
	MenuMusic = "", -- musique du menu principal (libre de droits), en boucle
	CrowdAmbience = "", -- rumeur de la foule (boucle), volume selon l'intensité du match
	CrowdCheer = "", -- clameur sur un but
	CrowdOoh = "", -- « oooh » sur une occasion manquée (tir proche du but)
	Rain = "", -- pluie (boucle)
	Thunder = "", -- tonnerre (orage)
}

return Config
