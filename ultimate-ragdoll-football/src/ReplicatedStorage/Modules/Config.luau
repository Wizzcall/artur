--[[
	Config (ModuleScript) — ReplicatedStorage/Modules/Config
	Toutes les valeurs de réglage du jeu, partagées entre serveur et clients.
	Le serveur reste la seule autorité : le client ne lit ces valeurs que pour l'affichage
	et pour éviter d'envoyer des requêtes inutiles.
]]

local Config = {}

Config.GameName = "ULTIMATE RAGDOLL FOOTBALL"

-- Le joueur Home attaque vers +X, le joueur Away attaque vers -X.
Config.Teams = {
	Home = {
		Name = "AZUR",
		Color = Color3.fromRGB(40, 125, 255),
		BrickColor = BrickColor.new("Really blue"),
		AttackDirection = 1,
	},
	Away = {
		Name = "VOLCAN",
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
	Elasticity = 0.55,
	GravityScale = 0.62, -- 1 = gravité Roblox normale. < 1 = ballon plus "flottant"
	GroundDrag = 0.9, -- freinage au sol (par seconde)
	AirDrag = 0.06, -- freinage dans l'air (par seconde)
	MaxSpeed = 170,
}

Config.Kick = {
	Range = 7, -- distance horizontale max joueur → ballon (studs), avec marge réseau
	VerticalMin = -6.5, -- ballon.Y - HRP.Y minimum
	VerticalMax = 3.5, -- ballon.Y - HRP.Y maximum
	Cooldown = 0.35,
	NoDribbleAfterKick = 0.35,
	ChargeTime = 1.0, -- secondes pour atteindre 100 % de puissance
	InputBuffer = 0.3, -- un tir relâché juste avant d'atteindre le ballon part quand même
	MinPitch = -0.25,
	MaxPitch = 0.7,
	Shot = {
		MinSpeed = 45,
		MaxSpeed = 125,
		MinLift = 6,
		MaxLift = 34,
		PitchLift = 45, -- lever la caméra = tir plus haut
	},
	Pass = {
		Speed = 58,
		MinSpeed = 38,
		MaxSpeed = 95,
		DistanceFactor = 0.85,
		Lift = 5,
		PitchLift = 25,
		AssistAngle = 40, -- degrés : cône de recherche d'un coéquipier
		AssistRange = 130,
		LeadTime = 0.35, -- anticipation de la course du coéquipier
	},
}

Config.Dribble = {
	Radius = 4.6,
	MinPlayerSpeed = 4,
	SpeedMultiplier = 1.18,
	Lead = 3.2,
	Steer = 2.2,
	Blend = 0.55,
	Interval = 0.1,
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

Config.Match = {
	Duration = 240, -- secondes de jeu
	KickoffCountdown = 3,
	GoalCelebration = 5,
	FullTimeDuration = 10,
	MinPlayers = 1, -- 1 pour tester seul dans Studio. Mettre 2 en production.
	AssistWindow = 10, -- une passe compte comme décisive si le but suit dans ce délai
}

-- Identifiants audio (rbxassetid://...) à renseigner avec des sons libres de droits
-- de la Creator Store. Laisser vide = pas de son (aucune erreur).
Config.Sounds = {
	Kick = "",
	Goal = "",
	Whistle = "",
}

return Config
