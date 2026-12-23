--[[
	FoulDefinitions (ModuleScript) — ReplicatedStorage/Modules/FoulDefinitions
	Les 5 fautes du jeu, les cartons et les reprises de jeu (serveur + client).
	Les décisions sont des fonctions PURES (aucune dépendance Roblox) : testées automatiquement.

	  1. Tackle      Tacle irrégulier      — glissé par derrière (jaune), debout dans le dos, ou sans jouer le ballon
	  2. Charge      Charge irrégulière    — percuter à pleine course un adversaire loin du ballon
	  3. Handball    Main                  — ballon touché du bras / de la main (sauf gardien dans sa surface)
	  4. Offside     Hors-jeu              — recevoir le ballon en position de hors-jeu (modes à grandes équipes)
	  5. Obstruction Obstruction du gardien — contact sur le gardien dans sa surface

	Reprises : coup franc (à l'endroit de la faute), penalty si la faute est commise par un défenseur
	dans sa propre surface (sauf hors-jeu et obstruction : toujours coup franc).
	Cartons : selon la faute + cumul (3ᵉ faute du match = jaune, 2 jaunes = rouge = expulsion).
]]

local FoulDefinitions = {}

FoulDefinitions.Order = { "Tackle", "Charge", "Handball", "Offside", "Obstruction" }

FoulDefinitions.Fouls = {
	Tackle = {
		name = "Tacle irrégulier",
		short = "TACLE",
		description = "Tacle dans le dos, ou tacle qui touche l'adversaire sans jouer le ballon.",
		penaltyInBox = true,
	},
	Charge = {
		name = "Charge irrégulière",
		short = "CHARGE",
		description = "Percuter à pleine course un adversaire qui n'est pas en train de jouer le ballon.",
		penaltyInBox = true,
	},
	Handball = {
		name = "Main",
		short = "MAIN",
		description = "Toucher le ballon du bras ou de la main (le gardien peut, dans sa surface).",
		penaltyInBox = true,
	},
	Offside = {
		name = "Hors-jeu",
		short = "HORS-JEU",
		description = "Recevoir le ballon en étant plus près du but adverse que le ballon et l'avant-dernier défenseur.",
		penaltyInBox = false,
	},
	Obstruction = {
		name = "Obstruction du gardien",
		short = "GARDIEN",
		description = "Charger ou tacler le gardien dans sa surface de réparation.",
		penaltyInBox = false,
	},
}

FoulDefinitions.Cards = { "None", "Yellow", "Red" }
FoulDefinitions.CardNames = { None = "Sans carton", Yellow = "Carton jaune", Red = "Carton rouge" }

-- Couleurs des tenues spéciales
FoulDefinitions.KeeperColors = {
	Home = Color3.fromRGB(40, 200, 120), -- gardien à domicile : vert
	Away = Color3.fromRGB(240, 200, 40), -- gardien à l'extérieur : jaune
}
FoulDefinitions.RefereeColor = Color3.fromRGB(22, 22, 26)

FoulDefinitions.FoulsBeforeYellow = 3 -- 3ᵉ faute du match = avertissement

function FoulDefinitions.isValidFoul(foulType)
	return typeof(foulType) == "string" and FoulDefinitions.Fouls[foulType] ~= nil
end

function FoulDefinitions.isValidCard(card)
	return card == "None" or card == "Yellow" or card == "Red"
end

---------------------------------------------------------------- Terrain

--[[
	field = { centerX, centerZ, length, width, penaltyDepth, penaltyWidth }
	attackDirection : +1 si l'équipe attaque vers +X (son propre but est donc côté -X)
]]
function FoulDefinitions.isInOwnPenaltyArea(x, z, attackDirection, field)
	local ownGoalX = field.centerX - attackDirection * field.length / 2
	local depth = (x - ownGoalX) * attackDirection -- distance vers l'intérieur du terrain
	return depth >= -2 and depth <= field.penaltyDepth and math.abs(z - field.centerZ) <= field.penaltyWidth / 2
end

-- Ramène une position de coup franc à l'intérieur du terrain
function FoulDefinitions.clampToField(x, z, field)
	local halfL, halfW = field.length / 2 - 3, field.width / 2 - 2
	return math.clamp(x, field.centerX - halfL, field.centerX + halfL),
		math.clamp(z, field.centerZ - halfW, field.centerZ + halfW)
end

---------------------------------------------------------------- Décisions

--[[
	Carton pour une faute.
	foul   = { type, fromBehind, preventsGoal }
	record = { fouls, yellows } AVANT cette faute (cumul du match pour ce joueur)
	Renvoie "None" | "Yellow" | "Red"
]]
function FoulDefinitions.decideCard(foul, record)
	local card = "None"
	if foul.preventsGoal then
		card = "Red" -- main ou faute qui empêche un but tout fait
	elseif (foul.type == "Tackle" and foul.fromBehind) or foul.type == "Obstruction" then
		card = "Yellow"
	end
	-- Cumul : la 3ᵉ faute du match est sanctionnée d'un jaune
	if card == "None" and (record.fouls or 0) + 1 >= FoulDefinitions.FoulsBeforeYellow and foul.type ~= "Offside" then
		card = "Yellow"
	end
	return FoulDefinitions.escalate(card, record)
end

-- Deux jaunes = rouge
function FoulDefinitions.escalate(card, record)
	if card == "Yellow" and (record.yellows or 0) >= 1 then
		return "Red"
	end
	return card
end

--[[
	Reprise de jeu.
	offenderAttackDirection : sens d'attaque de l'équipe fautive
	Renvoie { kind = "Penalty" | "FreeKick", x, z }
]]
function FoulDefinitions.decideRestart(foulType, x, z, offenderAttackDirection, field)
	local definition = FoulDefinitions.Fouls[foulType]
	if
		definition
		and definition.penaltyInBox
		and FoulDefinitions.isInOwnPenaltyArea(x, z, offenderAttackDirection, field)
	then
		return { kind = "Penalty", x = x, z = z }
	end
	local cx, cz = FoulDefinitions.clampToField(x, z, field)
	return { kind = "FreeKick", x = cx, z = cz }
end

--[[
	Hors-jeu (position au moment de la passe / du tir d'un coéquipier).
	Valeurs "rel" = position projetée sur l'axe d'attaque (0 = ligne médiane, + = vers le but adverse).
	defenderRels : positions des adversaires (gardien compris) ; halfLength : distance ligne médiane → but.
]]
function FoulDefinitions.isOffsidePosition(playerRel, ballRel, defenderRels, halfLength)
	if playerRel <= 0 or playerRel <= ballRel + 0.5 then
		return false -- dans son camp, ou derrière le ballon
	end
	local sorted = table.clone(defenderRels)
	table.sort(sorted, function(a, b)
		return a > b
	end)
	-- Avant-dernier défenseur (le gardien compte) ; avec un seul défenseur, c'est lui la référence
	local secondLast
	if #sorted >= 2 then
		secondLast = sorted[2]
	else
		secondLast = math.min(sorted[1] or halfLength, halfLength)
	end
	return playerRel > secondLast + 0.5
end

return FoulDefinitions
