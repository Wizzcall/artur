--[[
	MomentDefinitions (ModuleScript) — ReplicatedStorage/Modules/MomentDefinitions
	Les ACTIONS DÉCISIVES de la carrière : une suite de situations courtes à jouer sur le vrai terrain,
	avec les joueurs ordinateur. Calculs purs (testés) ; MomentRules les met en scène côté serveur.

	Positions en studs depuis le centre, ton équipe attaque vers +x (terrain 220 × 140) :
	  me = toi, mates = 3 coéquipiers, foes = 4 adversaires, ball = ballon
	start : "me" (ballon dans tes pieds) | "mate" (le 1er coéquipier te sert) | "foe" (le 1er adversaire attaque)
	kind  : "attack" (il faut marquer ou faire marquer) | "defend" (il ne faut pas encaisser)
]]

local MomentDefinitions = {}

MomentDefinitions.Count = 8
MomentDefinitions.BenchCount = 5

MomentDefinitions.List = {
	{
		id = "Duel",
		title = "FACE AU GARDIEN",
		text = "Tu es lancé seul. Termine !",
		kind = "attack",
		start = "me",
		time = 9,
		ball = { 58, 10 },
		me = { 55, 10 },
		mates = { { 45, -22 }, { 20, 0 }, { 10, 25 } },
		foes = { { 38, 4 }, { 34, 20 }, { 10, -10 }, { 0, 12 } },
	},
	{
		id = "Axe",
		title = "FRAPPE DE LOIN",
		text = "Deux défenseurs devant toi. Dribble ou frappe.",
		kind = "attack",
		start = "me",
		time = 12,
		ball = { 48, -4 },
		me = { 45, -4 },
		mates = { { 60, 28 }, { 58, -30 }, { 15, 5 } },
		foes = { { 68, 2 }, { 72, -14 }, { 62, 22 }, { 25, -20 } },
	},
	{
		id = "Centre",
		title = "SUR L'AILE",
		text = "Centre pour un coéquipier, ou repique au but.",
		kind = "attack",
		start = "me",
		time = 12,
		ball = { 74, 48 },
		me = { 71, 48 },
		mates = { { 82, -6 }, { 76, 10 }, { 50, -8 } },
		foes = { { 84, 36 }, { 88, 4 }, { 70, -10 }, { 45, 20 } },
	},
	{
		id = "UneDeux",
		title = "UNE-DEUX",
		text = "Passe, demande le ballon et finis l'action.",
		kind = "attack",
		start = "me",
		time = 13,
		ball = { 44, 14 },
		me = { 41, 14 },
		mates = { { 62, -6 }, { 50, -34 }, { 10, 0 } },
		foes = { { 58, 14 }, { 74, -4 }, { 48, -24 }, { 20, 10 } },
	},
	{
		id = "Contre",
		title = "CONTRE-ATTAQUE",
		text = "Tout le terrain devant toi, un seul défenseur.",
		kind = "attack",
		start = "me",
		time = 14,
		ball = { -8, -16 },
		me = { -11, -16 },
		mates = { { -4, 26 }, { -30, 0 }, { -45, 20 } },
		foes = { { 46, -6 }, { -20, 10 }, { -26, -30 }, { -40, 6 } },
	},
	{
		id = "Reprise",
		title = "REPRISE",
		text = "Le centre arrive. Place-toi et reprends-le.",
		kind = "attack",
		start = "mate",
		high = true,
		time = 9,
		ball = { 82, 52 },
		me = { 74, -4 },
		mates = { { 79, 52 }, { 60, 16 }, { 40, -20 } },
		foes = { { 88, 40 }, { 86, -14 }, { 66, 6 }, { 50, 24 } },
	},
	{
		id = "Corner",
		title = "CORNER",
		text = "Le ballon vient dans la surface. Tête ou reprise.",
		kind = "attack",
		start = "mate",
		high = true,
		time = 10,
		ball = { 104, -64 },
		me = { 86, 2 },
		mates = { { 102, -64 }, { 92, 14 }, { 80, -12 } },
		foes = { { 98, 6 }, { 94, -10 }, { 84, 14 }, { 74, -2 } },
	},
	{
		id = "CoupFranc",
		title = "COUP FRANC",
		text = "Le mur est en place. Enroule autour ou passe par-dessus.",
		kind = "attack",
		start = "me",
		time = 9,
		ball = { 68, -12 },
		me = { 63, -12 },
		mates = { { 84, 24 }, { 80, -34 }, { 40, 0 } },
		foes = { { 81, -9 }, { 81, -6 }, { 81, -12 }, { 90, 20 } },
	},
	{
		id = "Penalty",
		title = "PENALTY",
		text = "Tout le stade te regarde.",
		kind = "attack",
		start = "me",
		time = 8,
		ball = { 86, 0 },
		me = { 80, 0 },
		mates = { { 60, 18 }, { 60, -18 }, { 50, 0 } },
		foes = { { 62, 10 }, { 62, -10 }, { 56, 24 }, { 56, -24 } },
	},
	{
		id = "Duel1",
		title = "DERNIER DÉFENSEUR",
		text = "L'attaquant arrive sur toi. Prends-lui le ballon.",
		kind = "defend",
		start = "foe",
		time = 12,
		ball = { -34, 6 },
		me = { -62, 3 },
		mates = { { -30, 34 }, { -10, -10 }, { 10, 16 } },
		foes = { { -31, 6 }, { 0, -28 }, { 8, 8 }, { 14, 30 } },
	},
	{
		id = "Duel2",
		title = "DEUX CONTRE DEUX",
		text = "Coupe la passe ou va au duel.",
		kind = "defend",
		start = "foe",
		time = 14,
		ball = { -28, -18 },
		me = { -56, -10 },
		mates = { { -62, 14 }, { -8, 0 }, { 6, 24 } },
		foes = { { -25, -18 }, { -36, 22 }, { 6, -8 }, { 14, 12 } },
	},
}

-- Résultat → points de note et texte affiché
MomentDefinitions.Results = {
	Goal = { note = 1, text = "BUT !" },
	Assist = { note = 0.7, text = "PASSE DÉCISIVE !" },
	TeamGoal = { note = 0.2, text = "BUT DE L'ÉQUIPE !" },
	Saved = { note = 0, text = "ARRÊT DU GARDIEN" },
	Lost = { note = -0.3, text = "BALLON PERDU" },
	Timeout = { note = -0.2, text = "OCCASION MANQUÉE" },
	FoulWon = { note = 0.2, text = "FAUTE OBTENUE" },
	FoulLost = { note = -0.3, text = "FAUTE DE TA PART" },
	Stop = { note = 0.6, text = "BALLON RÉCUPÉRÉ !" },
	TeamStop = { note = 0.2, text = "DANGER ÉCARTÉ" },
	Conceded = { note = -0.5, text = "BUT ENCAISSÉ" },
}

-- Situations tirées au sort : deux actions défensives au plus, jamais deux fois la même
function MomentDefinitions.pick(count, rng)
	local attack, defend = {}, {}
	for _, moment in MomentDefinitions.List do
		table.insert(moment.kind == "attack" and attack or defend, moment)
	end
	local chosen = {}
	local defences = count >= 6 and 2 or 1
	for _ = 1, defences do
		table.insert(chosen, table.remove(defend, rng:NextInteger(1, #defend)))
	end
	while #chosen < count and #attack > 0 do
		table.insert(chosen, table.remove(attack, rng:NextInteger(1, #attack)))
	end
	for index = #chosen, 2, -1 do
		local other = rng:NextInteger(1, index)
		chosen[index], chosen[other] = chosen[other], chosen[index]
	end
	return chosen
end

-- Minutes de jeu des actions, croissantes, de `from` à 90
function MomentDefinitions.minutes(count, from, rng)
	local list = {}
	local step = (90 - from) / count
	for index = 1, count do
		table.insert(list, math.floor(from + step * (index - 1) + rng:NextNumber(0.2, 0.9) * step))
	end
	return list
end

function MomentDefinitions.finalNote(sum, won, draw)
	local note = 6 + sum + (won and 0.4 or draw and 0 or -0.3)
	return math.clamp(math.floor(note * 10 + 0.5) / 10, 3, 10)
end

return MomentDefinitions
