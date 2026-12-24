--[[
	StatsDefinitions (ModuleScript) — ReplicatedStorage/Modules/StatsDefinitions
	Source unique de vérité pour :
	  - les 10 attributs du joueur (nom, description, bornes)
	  - le budget de points (identique pour tous → équilibre compétitif)
	  - les profils prédéfinis (Buteur, Meneur, Défenseur, Gardien...)
	  - la conversion attribut → effet en jeu (scale)
	  - la courbe d'XP des 100 niveaux
	Utilisé par le serveur (validation, gameplay) ET par le client (interface).
	Le client ne décide de rien : le serveur revalide tout avec ces mêmes fonctions.
]]

local StatsDefinitions = {}

StatsDefinitions.MinValue = 40
StatsDefinitions.MaxValue = 99
StatsDefinitions.Budget = 700 -- moyenne 70 : même total pour tout le monde
StatsDefinitions.MaxLevel = 100

-- Ordre d'affichage + effets décrits au joueur
StatsDefinitions.Attributes = {
	{ id = "Speed", name = "Vitesse", description = "Vitesse de course et de sprint." },
	{ id = "Acceleration", name = "Accélération", description = "Temps pour atteindre la vitesse de sprint." },
	{ id = "Power", name = "Puissance", description = "Force maximale des tirs." },
	{ id = "Accuracy", name = "Précision", description = "Les tirs partent là où tu vises (moins de déviation)." },
	{ id = "Control", name = "Contrôle", description = "Conduite de balle plus collante et passes plus justes." },
	{
		id = "Balance",
		name = "Équilibre",
		description = "Résiste aux chocs, tacles et ballons reçus ; se relève plus vite.",
	},
	{ id = "Jump", name = "Détente", description = "Hauteur de saut et puissance des têtes." },
	{ id = "Stamina", name = "Endurance", description = "Le sprint vide moins la jauge, qui remonte plus vite." },
	{ id = "Defense", name = "Défense", description = "Portée des tacles et coût en endurance réduit." },
	{ id = "Reflexes", name = "Réflexes", description = "Plongeons plus rapides, plus longs et portée des arrêts." },
}

StatsDefinitions.ById = {}
for _, def in StatsDefinitions.Attributes do
	StatsDefinitions.ById[def.id] = def
end

-- Chaque profil totalise exactement 700 points
StatsDefinitions.Presets = {
	{
		name = "Équilibré",
		values = {
			Speed = 70,
			Acceleration = 70,
			Power = 70,
			Accuracy = 70,
			Control = 70,
			Balance = 70,
			Jump = 70,
			Stamina = 70,
			Defense = 70,
			Reflexes = 70,
		},
	},
	{
		name = "Buteur",
		values = {
			Speed = 80,
			Acceleration = 78,
			Power = 88,
			Accuracy = 90,
			Control = 75,
			Balance = 62,
			Jump = 72,
			Stamina = 60,
			Defense = 40,
			Reflexes = 55,
		},
	},
	{
		name = "Meneur",
		values = {
			Speed = 72,
			Acceleration = 75,
			Power = 66,
			Accuracy = 82,
			Control = 92,
			Balance = 70,
			Jump = 55,
			Stamina = 84,
			Defense = 58,
			Reflexes = 46,
		},
	},
	{
		name = "Sprinteur",
		values = {
			Speed = 96,
			Acceleration = 95,
			Power = 62,
			Accuracy = 66,
			Control = 78,
			Balance = 50,
			Jump = 60,
			Stamina = 85,
			Defense = 48,
			Reflexes = 60,
		},
	},
	{
		name = "Défenseur",
		values = {
			Speed = 70,
			Acceleration = 66,
			Power = 68,
			Accuracy = 55,
			Control = 60,
			Balance = 88,
			Jump = 80,
			Stamina = 78,
			Defense = 95,
			Reflexes = 40,
		},
	},
	{
		name = "Gardien",
		values = {
			Speed = 58,
			Acceleration = 70,
			Power = 70,
			Accuracy = 52,
			Control = 50,
			Balance = 75,
			Jump = 90,
			Stamina = 55,
			Defense = 82,
			Reflexes = 98,
		},
	},
}

StatsDefinitions.PresetByName = {}
for _, preset in StatsDefinitions.Presets do
	StatsDefinitions.PresetByName[preset.name] = preset
end

function StatsDefinitions.defaultAttributes()
	return table.clone(StatsDefinitions.Presets[1].values)
end

function StatsDefinitions.total(attributes)
	local sum = 0
	for _, def in StatsDefinitions.Attributes do
		sum += attributes[def.id] or 0
	end
	return sum
end

--[[
	Vérifie une répartition envoyée par un client.
	Renvoie (true, copie propre) ou (false, message d'erreur).
]]
function StatsDefinitions.validate(attributes)
	if typeof(attributes) ~= "table" then
		return false, "Données invalides"
	end
	local clean = {}
	local count = 0
	for key, value in attributes do
		if typeof(key) ~= "string" or not StatsDefinitions.ById[key] then
			return false, "Attribut inconnu"
		end
		if typeof(value) ~= "number" or value ~= value or value % 1 ~= 0 then
			return false, "Valeur invalide"
		end
		if value < StatsDefinitions.MinValue or value > StatsDefinitions.MaxValue then
			return false,
				string.format(
					"Chaque attribut doit être entre %d et %d",
					StatsDefinitions.MinValue,
					StatsDefinitions.MaxValue
				)
		end
		clean[key] = value
		count += 1
	end
	if count ~= #StatsDefinitions.Attributes then
		return false, "Il manque des attributs"
	end
	if StatsDefinitions.total(clean) > StatsDefinitions.Budget then
		return false, string.format("Budget dépassé (%d points max)", StatsDefinitions.Budget)
	end
	return true, clean
end

-- 0 à l'attribut minimum, 1 au maximum
function StatsDefinitions.ratio(attributes, id)
	local value = attributes and attributes[id] or 70
	return math.clamp(
		(value - StatsDefinitions.MinValue) / (StatsDefinitions.MaxValue - StatsDefinitions.MinValue),
		0,
		1
	)
end

-- Interpole un effet entre low (attribut 40) et high (attribut 99)
function StatsDefinitions.scale(attributes, id, low, high)
	return low + (high - low) * StatsDefinitions.ratio(attributes, id)
end

---------------------------------------------------------------- Effets en jeu

-- Seul endroit des réglages : { attribut, effet à 40, effet à 99 }. À 70 l'effet est neutre (environ 1).
StatsDefinitions.Effects = {
	WalkSpeed = { "Speed", 0.9, 1.1 },
	SprintSpeed = { "Speed", 0.88, 1.12 },
	Acceleration = { "Acceleration", 13, 66 }, -- studs/s gagnés par seconde
	ShotPower = { "Power", 0.86, 1.14 },
	ShotSpread = { "Accuracy", 7, 0.3 }, -- degrés
	ShotLift = { "Accuracy", 6, 0.3 },
	PassSpread = { "Control", 5, 0.2 },
	DribbleRadius = { "Control", 0.86, 1.14 },
	StandUp = { "Balance", 0.82, 1.3 }, -- force nécessaire pour faire tomber
	GetUp = { "Balance", 1.25, 0.72 }, -- durée au sol
	Charge = { "Balance", 0.78, 1.26 }, -- duel d'épaule
	JumpPower = { "Jump", 0.89, 1.13 },
	HeaderPower = { "Jump", 0.84, 1.17 },
	SprintDrain = { "Stamina", 1.28, 0.74 },
	StaminaRegen = { "Stamina", 0.76, 1.26 },
	TackleCost = { "Defense", 1.25, 0.7 },
	TackleReach = { "Defense", 0.82, 1.2 },
	DiveCooldown = { "Reflexes", 1.2, 0.8 },
	DiveSpeed = { "Reflexes", 0.85, 1.17 },
	SaveReach = { "Reflexes", 0.8, 1.22 },
}

function StatsDefinitions.effect(attributes, name)
	local effect = StatsDefinitions.Effects[name]
	return StatsDefinitions.scale(attributes, effect[1], effect[2], effect[3])
end

-- Ce que change un attribut, en clair : { texte, effet } comparé à un joueur à 70
local SUMMARY = {
	Speed = { { "sprint", "SprintSpeed" } },
	Acceleration = { { "démarrage", "Acceleration" } },
	Power = { { "force de tir", "ShotPower" } },
	Accuracy = { { "écart des tirs", "ShotSpread" } },
	Control = { { "ballon collé au pied", "DribbleRadius" }, { "écart des passes", "PassSpread" } },
	Balance = { { "résistance aux chocs", "StandUp" }, { "temps au sol", "GetUp" } },
	Jump = { { "saut", "JumpPower" }, { "têtes", "HeaderPower" } },
	Stamina = { { "fatigue en sprint", "SprintDrain" }, { "récupération", "StaminaRegen" } },
	Defense = { { "portée des tacles", "TackleReach" }, { "effort du tacle", "TackleCost" } },
	Reflexes = { { "vitesse de plongeon", "DiveSpeed" }, { "portée des arrêts", "SaveReach" } },
}
function StatsDefinitions.describeEffect(attributes, id)
	local neutral, parts = { [id] = 70 }, {}
	for _, info in SUMMARY[id] do
		local change = StatsDefinitions.effect(attributes, info[2]) / StatsDefinitions.effect(neutral, info[2]) - 1
		local percent = math.floor(change * 100 + 0.5)
		table.insert(parts, string.format("%s %s%d %%", info[1], percent > 0 and "+" or "", percent))
	end
	return table.concat(parts, "  ·  ")
end

---------------------------------------------------------------- Carte de joueur

-- Six notes calculées à partir des dix attributs (poids en pourcentage)
local RATINGS = {
	Pace = { label = "VIT", Speed = 55, Acceleration = 45 },
	Shot = { label = "TIR", Power = 50, Accuracy = 50 },
	Pass = { label = "PAS", Control = 65, Accuracy = 35 },
	Dribble = { label = "DRI", Control = 50, Acceleration = 30, Balance = 20 },
	Defense = { label = "DEF", Defense = 75, Balance = 25 },
	Physical = { label = "PHY", Balance = 35, Stamina = 35, Jump = 30 },
	Reflexes = { label = "RÉF", Reflexes = 100 },
	Dive = { label = "DÉT", Jump = 70, Reflexes = 30 },
}
local FIELD_ORDER = { "Pace", "Shot", "Pass", "Dribble", "Defense", "Physical" }
local KEEPER_ORDER = { "Reflexes", "Dive", "Defense", "Pace", "Pass", "Physical" }

-- Note générale : celle du poste où le joueur est le meilleur
local POSITIONS = {
	{ name = "MILIEU", Pass = 35, Dribble = 30, Pace = 15, Physical = 20 },
	{ name = "BUTEUR", Shot = 50, Pace = 30, Dribble = 20 },
	{ name = "DÉFENSEUR", Defense = 60, Physical = 30, Pace = 10 },
	{ name = "GARDIEN", Reflexes = 50, Dive = 25, Defense = 15, Physical = 10 },
}

local function weighted(weights, source)
	local sum = 0
	for id, weight in weights do
		if typeof(weight) == "number" then
			sum += (source[id] or 70) * weight
		end
	end
	return sum / 100
end

-- { overall, position, ratings = { { label, value } × 6 } } ; position imposée si `keeper` vaut true
function StatsDefinitions.card(attributes, keeper)
	local exact = {}
	for id, weights in RATINGS do
		exact[id] = weighted(weights, attributes)
	end
	local best, bestValue = nil, -1
	for _, position in POSITIONS do
		local value = weighted(position, exact)
		if value > bestValue + 0.01 or keeper and position.name == "GARDIEN" then
			best, bestValue = position, value
		end
	end
	local ratings = {}
	for _, id in best.name == "GARDIEN" and KEEPER_ORDER or FIELD_ORDER do
		table.insert(ratings, { label = RATINGS[id].label, value = math.floor(exact[id] + 0.5) })
	end
	return { overall = math.floor(bestValue + 0.5), position = best.name, ratings = ratings }
end

---------------------------------------------------------------- Niveaux

-- XP nécessaire pour passer du niveau "level" au suivant
function StatsDefinitions.xpToNext(level)
	if level >= StatsDefinitions.MaxLevel then
		return math.huge
	end
	return math.floor(80 + 12 * (level - 1) ^ 1.3)
end

-- Niveau atteint avec une quantité d'XP totale (classement "Niveau")
function StatsDefinitions.levelFromTotalXP(totalXP)
	local level = 1
	local remaining = totalXP or 0
	while level < StatsDefinitions.MaxLevel and remaining >= StatsDefinitions.xpToNext(level) do
		remaining -= StatsDefinitions.xpToNext(level)
		level += 1
	end
	return level
end

return StatsDefinitions
