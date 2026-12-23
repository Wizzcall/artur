--[[
	SkillDefinitions (ModuleScript) — ReplicatedStorage/Modules/SkillDefinitions
	Dribbles, gestes spéciaux et frappe à effet. Lu par le serveur (SkillManager, BallManager) et les interfaces.

	DRIBBLES : une seule touche + la direction de déplacement → 4 emplacements.
	  Front = en avançant · Side = sur le côté · Back = en reculant · Still = sans bouger
	  Un geste de base gratuit par emplacement ; les autres s'achètent (crédits ou Robux).
	  Équité : même coût, même récupération et même durée d'esquive pour TOUS les gestes, gratuits ou payants.
	GESTE SPÉCIAL : une touche, déterminé par les attributs les plus forts du joueur.
]]

local SkillDefinitions = {}

SkillDefinitions.Slots = { "Front", "Side", "Back", "Still" }
SkillDefinitions.SlotNames = {
	Front = "En avançant",
	Side = "Sur le côté",
	Back = "En reculant",
	Still = "Sans bouger",
}
SkillDefinitions.Directions = { Front = "Front", Left = "Side", Right = "Side", Back = "Back", Still = "Still" }

SkillDefinitions.Dribble = {
	Cooldown = 1.1,
	Stamina = 8,
	Evade = 0.5, -- secondes pendant lesquelles un tacle debout est esquivé
	Boost = 1.2, -- petite accélération après le geste
	BoostTime = 0.7,
}

-- along / up : vitesse du ballon (studs/s) dans la direction du geste et vers le haut
-- feint : { along, delay } = le ballon part d'abord dans une direction, puis le geste s'enclenche
-- spin : tour du corps (degrés) · lean : inclinaison (animation)
SkillDefinitions.Moves = {
	GrandPont = { name = "Grand pont", slot = "Front", price = 0, order = 1, along = 22, up = 3, lean = 18 },
	Crochet = { name = "Crochet", slot = "Side", price = 0, order = 2, along = 15, up = 1, lean = 22 },
	Rateau = { name = "Râteau", slot = "Back", price = 0, order = 3, along = 13, up = 0, lean = -12 },
	Roulette = { name = "Roulette", slot = "Still", price = 0, order = 4, along = 10, up = 0, spin = 360 },
	Sombrero = { name = "Sombrero", slot = "Front", price = 900, order = 5, along = 13, up = 30, lean = -10 },
	Elastico = {
		name = "Élastique",
		slot = "Side",
		price = 900,
		order = 6,
		along = 17,
		up = 1,
		lean = 26,
		feint = { along = -9, delay = 0.14 },
	},
	Passement = {
		name = "Passement de jambes",
		slot = "Side",
		price = 700,
		order = 7,
		along = 15,
		up = 1,
		lean = 30,
		feint = { along = 0, delay = 0.2 },
	},
	Virgule = {
		name = "Virgule",
		slot = "Back",
		price = 700,
		order = 8,
		along = 13,
		up = 2,
		spin = 180,
		feint = { along = -5, delay = 0.12 },
	},
	Toupie = { name = "Toupie", slot = "Still", price = 700, order = 9, along = 10, up = 0, spin = 720 },
	ArcEnCiel = { name = "Arc-en-ciel", slot = "Still", price = 900, order = 10, along = 12, up = 32, lean = 24 },
}

SkillDefinitions.DefaultDribbles = { Front = "GrandPont", Side = "Crochet", Back = "Rateau", Still = "Roulette" }

-- Geste équipé dans un emplacement, ou geste de base si le choix n'est pas valable / pas possédé
function SkillDefinitions.resolveDribble(equipped, direction, owns)
	local slot = SkillDefinitions.Directions[direction]
	if not slot then
		return nil
	end
	local id = typeof(equipped) == "table" and equipped[slot]
	local move = id and SkillDefinitions.Moves[id]
	if move and move.slot == slot and (move.price == 0 or owns(id)) then
		return id, move
	end
	local default = SkillDefinitions.DefaultDribbles[slot]
	return default, SkillDefinitions.Moves[default]
end

---------------------------------------------------------------- Tacle debout

SkillDefinitions.StandTackle = {
	Cooldown = 0.9,
	Stamina = 6,
	Range = 7.5,
	BallSpeed = 13,
	VictimBlock = 0.9, -- l'adversaire ne peut pas reprendre la conduite de balle tout de suite
	BehindDot = 0.75, -- tacle debout dans le dos du porteur = faute
	MissSlow = 0.6, -- esquivé : le défenseur est ralenti
	MissTime = 0.7,
}

---------------------------------------------------------------- Gestes spéciaux

SkillDefinitions.SpecialCooldown = 40
SkillDefinitions.SpecialFirstDelay = 15

SkillDefinitions.Specials = {
	Retourne = {
		name = "SUPER RETOURNÉ",
		description = "Retourné acrobatique : la frappe la plus puissante du jeu.",
		attributes = { "Power", "Accuracy", "Jump" },
		color = { 255, 140, 40 },
		duration = 0.9,
		range = 9,
		ballSpeed = 145,
		ballLift = 17,
	},
	Vitesse = {
		name = "ULTRA VITESSE",
		description = "4 secondes de course à +40 %, sans perdre d'endurance.",
		attributes = { "Speed", "Acceleration", "Control", "Stamina" },
		color = { 60, 220, 255 },
		duration = 4,
		boost = 1.4,
	},
	Defenseur = {
		name = "SUPER DÉFENSEUR",
		description = "6 secondes : impossible à renverser, tacles plus larges, dribbles contrés.",
		attributes = { "Defense", "Balance" },
		color = { 110, 235, 130 },
		duration = 6,
		reach = 1.4,
	},
	Mur = {
		name = "MUR INFRANCHISSABLE",
		description = "Gardien : 6 secondes de plongeons plus longs.",
		color = { 255, 215, 80 },
		duration = 6,
		reach = 1.4,
	},
}
local ORDER = { "Retourne", "Vitesse", "Defenseur" } -- départage les égalités

-- Le meilleur groupe d'attributs décide du geste ; un gardien a toujours le sien
function SkillDefinitions.getSpecial(attributes, isKeeper)
	if isKeeper then
		return "Mur"
	end
	local best, bestAverage = nil, -1
	for _, id in ORDER do
		local list = SkillDefinitions.Specials[id].attributes
		local sum = 0
		for _, attribute in list do
			sum += attributes[attribute] or 0
		end
		if sum / #list > bestAverage then
			best, bestAverage = id, sum / #list
		end
	end
	return best
end

---------------------------------------------------------------- Hauteur du tir

SkillDefinitions.Height = {
	NeutralPitch = -0.12, -- inclinaison (radians) d'un tir tendu
	Range = 0.42,
}

-- Hauteur choisie avec la caméra : -1 ras de terre · 0 tendu · 1 lob. aimY = composante verticale de la visée.
function SkillDefinitions.shotLevel(aimY)
	local pitch = math.asin(math.clamp(aimY, -1, 1))
	return math.clamp((pitch - SkillDefinitions.Height.NeutralPitch) / SkillDefinitions.Height.Range, -1, 1)
end

function SkillDefinitions.shotName(level, spin)
	local name = level < -0.35 and "Ras de terre"
		or level < 0.22 and "Tir tendu"
		or level < 0.6 and "Balle levée"
		or "Lob"
	if math.abs(spin or 0) >= SkillDefinitions.Curve.DeadZone then
		name ..= spin > 0 and ", effet à droite" or ", effet à gauche"
	end
	return name
end

--[[
	Vitesse de départ et accélération latérale d'un tir. Même calcul pour le serveur (qui décide du vrai tir, en
	ajoutant l'imprécision du joueur) et pour l'aperçu de trajectoire affiché au tireur.
	cfg = Config.Kick.Shot · speedScale = effet de l'attribut Puissance · extraLift = imprécision verticale
]]
function SkillDefinitions.computeShot(cfg, direction, power, level, spin, speedScale, extraLift)
	power = math.clamp(power, 0, 1)
	local up, down = math.max(level, 0), math.max(-level, 0)
	local speed = (cfg.MinSpeed + (cfg.MaxSpeed - cfg.MinSpeed) * power) * (speedScale or 1) * (1 - cfg.LobSlow * up)
	local lift = cfg.MinLift + (cfg.MaxLift - cfg.MinLift) * power + cfg.LobLift * up
	lift = lift + (cfg.GroundLift - lift) * down + (extraLift or 0) * (1 - down)
	local launch, acceleration = SkillDefinitions.computeCurve(direction, speed, spin or 0)
	return launch * speed + Vector3.new(0, math.max(lift, cfg.GroundLift), 0), acceleration
end

---------------------------------------------------------------- Frappe à effet

SkillDefinitions.Curve = {
	MaxAngle = 14, -- degrés : le ballon part à côté de la cible...
	ReturnTime = 0.9, -- ... et y revient après ce temps
	SwingDegrees = 28, -- mouvement de caméra pour un effet maximal
	DeadZone = 0.15,
}

-- curve : -1 (le ballon tourne vers la gauche) à 1 (vers la droite).
-- Renvoie la direction de départ et l'accélération latérale : le ballon s'écarte puis revient sur la visée.
function SkillDefinitions.computeCurve(direction, speed, curve)
	curve = math.clamp(curve, -1, 1)
	if math.abs(curve) < SkillDefinitions.Curve.DeadZone then
		return direction, nil
	end
	local angle = math.rad(SkillDefinitions.Curve.MaxAngle * curve)
	local right = Vector3.new(-direction.Z, 0, direction.X)
	local launch = direction * math.cos(angle) - right * math.sin(angle)
	local acceleration = right * (2 * speed * math.sin(angle) / SkillDefinitions.Curve.ReturnTime)
	return launch, acceleration
end

return SkillDefinitions
