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
