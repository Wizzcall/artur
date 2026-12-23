--[[
	CareerDefinitions (ModuleScript) — ReplicatedStorage/Modules/CareerDefinitions
	Toutes les règles de la CARRIÈRE PRO (calculs purs, testés automatiquement) :
	  départ à 17 ans dans un petit club → semaine d'entraînement → match (actions décisives ou match entier)
	  → note, salaire, confiance du coach → classement → sélection nationale, coupe → offres de transfert.
	Seul le serveur (CareerManager) appelle les fonctions qui modifient une carrière ; le client lit et affiche.
	Une carrière ne contient que des nombres, textes, booléens et tables simples : elle est sauvegardée telle quelle.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NationData = require(ReplicatedStorage.Modules.NationData)

local CareerDefinitions = {}

CareerDefinitions.StartAge = 17
CareerDefinitions.RetireAge = 36
CareerDefinitions.Rounds = 7
CareerDefinitions.WeekActions = 2
CareerDefinitions.BenchBelow = 30 -- confiance du coach sous laquelle on commence remplaçant

-- Trois divisions de huit villes. level : force de l'équipe (0-1) = niveau des joueurs ordinateur
CareerDefinitions.Divisions = {
	{ id = 1, name = "Division 3", salary = 900, needed = 0, teams = NationData.SmallTowns },
	{ id = 2, name = "Division 2", salary = 3200, needed = 6.6, teams = NationData.MidCities },
	{ id = 3, name = "Division 1", salary = 12000, needed = 7.2, teams = NationData.Cities },
}
local BASE_LEVEL = { 0.16, 0.42, 0.66 }

CareerDefinitions.Skills = {
	{ id = "Shooting", name = "Tir" },
	{ id = "Pace", name = "Vitesse" },
	{ id = "Dribbling", name = "Dribble" },
	{ id = "Defending", name = "Défense" },
}
CareerDefinitions.Life = {
	{ id = "Energy", name = "Énergie" },
	{ id = "Coach", name = "Confiance du coach" },
	{ id = "Dressing", name = "Vestiaire" },
	{ id = "Fans", name = "Supporters" },
}
local LIMITS = {}
for _, skill in CareerDefinitions.Skills do
	LIMITS[skill.id] = { 40, 99 }
end
for _, life in CareerDefinitions.Life do
	LIMITS[life.id] = { 0, 100 }
end

local teamInfo = {} -- [id] = { team, division, level }
for _, division in CareerDefinitions.Divisions do
	for index, team in division.teams do
		teamInfo[team.id] = {
			team = team,
			division = division.id,
			level = BASE_LEVEL[division.id] + (index - 1) * 0.025,
		}
	end
end

function CareerDefinitions.teamName(id)
	local team = NationData.ById[id]
	return team and team.name or "?"
end

function CareerDefinitions.divisionOf(teamId)
	return CareerDefinitions.Divisions[teamInfo[teamId].division]
end

function CareerDefinitions.levelOf(teamId)
	return teamInfo[teamId] and teamInfo[teamId].level or 0.6 -- sélections nationales
end

local function add(career, key, amount)
	local limit = LIMITS[key]
	career[key] = math.clamp(math.floor(career[key] + amount + 0.5), limit[1], limit[2])
end

---------------------------------------------------------------- Création

function CareerDefinitions.newTable(divisionId)
	local rows = {}
	for _, team in CareerDefinitions.Divisions[divisionId].teams do
		table.insert(rows, { Id = team.id, Points = 0, Played = 0, Diff = 0 })
	end
	return rows
end

function CareerDefinitions.create(nationId, teamId)
	assert(NationData.ById[nationId] and not NationData.ById[nationId].city, "nation")
	assert(teamInfo[teamId] and teamInfo[teamId].division == 1, "club de départ")
	return {
		Active = true,
		Age = CareerDefinitions.StartAge,
		Season = 1,
		Nation = nationId,
		Team = teamId,
		Bonus = 1,
		Money = 0,
		Shooting = 56,
		Pace = 58,
		Dribbling = 56,
		Defending = 50,
		Energy = 85,
		Coach = 50,
		Dressing = 50,
		Fans = 5,
		Phase = "league", -- league → nation → semi → final → transfers
		Round = 1,
		Week = CareerDefinitions.WeekActions,
		Table = CareerDefinitions.newTable(1),
		Notes = {},
		Matches = 0,
		Goals = 0,
		Assists = 0,
		Caps = 0,
		Trophies = {},
		Offers = {},
		Seed = 0, -- numéro du tirage d'évènement
	}
end

function CareerDefinitions.overall(career)
	return math.floor((career.Shooting + career.Pace + career.Dribbling + career.Defending) / 4 + 0.5)
end

function CareerDefinitions.average(career)
	if #career.Notes == 0 then
		return 6
	end
	local sum = 0
	for _, note in career.Notes do
		sum += note
	end
	return sum / #career.Notes
end

function CareerDefinitions.salary(career)
	return math.floor(CareerDefinitions.divisionOf(career.Team).salary * career.Bonus + 0.5)
end

function CareerDefinitions.onBench(career)
	return career.Phase == "league" and career.Coach < CareerDefinitions.BenchBelow
end

-- Attributs utilisés en match (échelle commune du jeu, 40 à 99)
function CareerDefinitions.matchAttributes(career)
	local body = (career.Pace + career.Defending) / 2
	return {
		Speed = career.Pace,
		Acceleration = career.Pace,
		Power = career.Shooting,
		Accuracy = career.Shooting,
		Control = career.Dribbling,
		Balance = math.floor(body + 0.5),
		Jump = math.floor((career.Pace + career.Shooting) / 2 + 0.5),
		Stamina = math.floor(45 + career.Energy * 0.45 + 0.5),
		Defense = career.Defending,
		Reflexes = 50,
	}
end

---------------------------------------------------------------- Semaine

CareerDefinitions.Activities = {
	{ id = "Shoot", name = "Séance de frappe", effect = "Tir +2, énergie -14", add = { Shooting = 2, Energy = -14 } },
	{ id = "Sprint", name = "Sprints", effect = "Vitesse +2, énergie -16", add = { Pace = 2, Energy = -16 } },
	{
		id = "Slalom",
		name = "Slalom et dribbles",
		effect = "Dribble +2, énergie -14",
		add = { Dribbling = 2, Energy = -14 },
	},
	{
		id = "Duels",
		name = "Duels défensifs",
		effect = "Défense +3, coach +3, énergie -15",
		add = { Defending = 3, Coach = 3, Energy = -15 },
	},
	{ id = "Rest", name = "Repos", effect = "Énergie +35", add = { Energy = 35 } },
	{
		id = "Meal",
		name = "Repas avec l'équipe",
		effect = "Vestiaire +12, énergie -5",
		add = { Dressing = 12, Energy = -5 },
	},
	{
		id = "Meet",
		name = "Rencontre avec les supporters",
		effect = "Supporters +8, énergie -5",
		add = { Fans = 8, Energy = -5 },
	},
}

CareerDefinitions.Events = {
	{
		title = "Le capitaine te prend à part",
		text = "« Tu gardes trop le ballon, petit. »",
		choices = {
			{
				name = "Accepter la remarque",
				add = { Dressing = 10 },
				result = "Le vestiaire apprécie ton humilité.",
			},
			{
				name = "Répondre que tu marques des buts",
				add = { Dressing = -10, Fans = 7 },
				result = "La phrase fuite. Les supporters adorent, pas le vestiaire.",
			},
		},
	},
	{
		title = "Un journaliste t'appelle",
		text = "Il veut savoir si tu rêves d'un plus grand club.",
		choices = {
			{
				name = "Dire que tu es bien ici",
				add = { Coach = 8, Fans = 3 },
				result = "Le coach te fait un clin d'œil à l'entraînement.",
			},
			{
				name = "Avouer que oui",
				add = { Fans = 8, Coach = -10 },
				result = "Ton nom circule partout. Le coach fait la tête.",
			},
		},
	},
	{
		title = "Ton agent a une publicité",
		text = "Une journée de tournage, juste avant le match.",
		choices = {
			{
				name = "Tourner la publicité",
				add = { Energy = -20 },
				pay = 3,
				result = "Tu gagnes trois salaires, mais tu es fatigué.",
			},
			{
				name = "Refuser pour te reposer",
				add = { Energy = 12, Coach = 5 },
				result = "Le coach remarque ton sérieux.",
			},
		},
	},
	{
		title = "Un jeune du centre te demande conseil",
		text = "Il n'a pas joué depuis deux mois.",
		choices = {
			{
				name = "Rester une heure avec lui",
				add = { Dressing = 8, Energy = -6 },
				result = "Tout le vestiaire en parle.",
			},
			{ name = "L'envoyer voir le coach", add = { Coach = 3 }, result = "Le coach s'en occupe." },
		},
	},
	{
		title = "Petite douleur à la cuisse",
		text = "Le médecin te laisse décider.",
		choices = {
			{ name = "Lever le pied", add = { Energy = 18, Coach = -3 }, result = "La douleur a disparu." },
			{
				name = "Serrer les dents",
				add = { Energy = -15, Coach = 8, Fans = 4 },
				result = "Tu impressionnes, mais tu puises dans tes réserves.",
			},
		},
	},
	{
		title = "Le gardien te lance un défi",
		text = "Vingt frappes après l'entraînement. Le perdant range les ballons.",
		choices = {
			{
				name = "Relever le défi",
				add = { Shooting = 1, Dressing = 5, Energy = -8 },
				result = "Tu ranges les ballons, mais tes frappes ont progressé.",
			},
			{ name = "Rentrer te reposer", add = { Energy = 8, Dressing = -3 }, result = "Une bonne nuit de sommeil." },
		},
	},
}

local function applyAll(career, changes)
	for key, amount in changes do
		add(career, key, amount)
	end
end

-- Renvoie true si l'activité a été faite. Un évènement peut suivre la dernière activité de la semaine.
function CareerDefinitions.doActivity(career, activityId, rng)
	if career.Week <= 0 or career.Event or career.Phase == "transfers" then
		return false
	end
	for _, activity in CareerDefinitions.Activities do
		if activity.id == activityId then
			applyAll(career, activity.add)
			career.Week -= 1
			if career.Week == 0 and rng:NextNumber() < 0.6 then
				career.Event = rng:NextInteger(1, #CareerDefinitions.Events)
			end
			return true
		end
	end
	return false
end

-- Renvoie la phrase de conclusion
function CareerDefinitions.resolveEvent(career, choiceIndex)
	local event = career.Event and CareerDefinitions.Events[career.Event]
	local choice = event and event.choices[choiceIndex]
	if not choice then
		return nil
	end
	applyAll(career, choice.add)
	if choice.pay then
		career.Money += CareerDefinitions.salary(career) * choice.pay
	end
	career.Event = nil
	return choice.result
end

---------------------------------------------------------------- Calendrier

-- Rencontres d'une journée (méthode du cercle, 8 équipes) : liste de paires d'indices
function CareerDefinitions.roundPairs(round)
	local order = { 1 }
	for i = 0, 6 do
		table.insert(order, 2 + (i + round - 1) % 7)
	end
	local pairsList = {}
	for i = 1, 4 do
		table.insert(pairsList, { order[i], order[9 - i] })
	end
	return pairsList
end

local function indexOf(career, teamId)
	for index, row in career.Table do
		if row.Id == teamId then
			return index
		end
	end
	return nil
end

function CareerDefinitions.standings(career)
	local rows = table.clone(career.Table)
	table.sort(rows, function(a, b)
		if a.Points ~= b.Points then
			return a.Points > b.Points
		elseif a.Diff ~= b.Diff then
			return a.Diff > b.Diff
		end
		return a.Id < b.Id
	end)
	return rows
end

function CareerDefinitions.rank(career)
	for index, row in CareerDefinitions.standings(career) do
		if row.Id == career.Team then
			return index
		end
	end
	return 8
end

-- Prochain match : { title, home, away, kind } ; nil pendant les transferts
function CareerDefinitions.fixture(career)
	if career.Phase == "league" then
		local mine = indexOf(career, career.Team)
		for _, pair in CareerDefinitions.roundPairs(career.Round) do
			if pair[1] == mine or pair[2] == mine then
				local other = pair[1] == mine and pair[2] or pair[1]
				return {
					title = string.format("Championnat, journée %d sur %d", career.Round, CareerDefinitions.Rounds),
					home = career.Team,
					away = career.Table[other].Id,
					kind = "league",
				}
			end
		end
	elseif career.Phase == "nation" then
		local index = 1
		for i, nation in NationData.Nations do
			if nation.id == career.Nation then
				index = i
			end
		end
		local opponent = NationData.Nations[(index + career.Season * 3 + career.Caps) % #NationData.Nations + 1]
		if opponent.id == career.Nation then
			opponent = NationData.Nations[index % #NationData.Nations + 1]
		end
		return { title = "Match de sélection", home = career.Nation, away = opponent.id, kind = "nation" }
	elseif career.Phase == "semi" or career.Phase == "final" then
		local others = {}
		for _, row in CareerDefinitions.standings(career) do
			if row.Id ~= career.Team then
				table.insert(others, row.Id)
			end
		end
		return {
			title = career.Phase == "semi" and "Demi-finale de la Coupe" or "Finale de la Coupe",
			home = career.Team,
			away = others[career.Phase == "semi" and 2 or 1],
			kind = "cup",
		}
	end
	return nil
end

---------------------------------------------------------------- Résultats

local function addResult(career, homeIndex, awayIndex, homeGoals, awayGoals)
	local home, away = career.Table[homeIndex], career.Table[awayIndex]
	home.Played += 1
	away.Played += 1
	home.Diff += homeGoals - awayGoals
	away.Diff += awayGoals - homeGoals
	if homeGoals > awayGoals then
		home.Points += 3
	elseif awayGoals > homeGoals then
		away.Points += 3
	else
		home.Points += 1
		away.Points += 1
	end
end

local function randomGoals(rng, own, other)
	return math.max(0, math.floor(rng:NextNumber() * 2.6 + (own - other) * 2 + rng:NextNumber() * 1.2))
end

-- Match non joué : résultat plausible selon les niveaux
function CareerDefinitions.simulate(career, rng)
	local fixture = CareerDefinitions.fixture(career)
	if not fixture then
		return nil
	end
	local own = CareerDefinitions.levelOf(fixture.home) + (CareerDefinitions.overall(career) - 58) / 130
	local goalsFor = randomGoals(rng, own, CareerDefinitions.levelOf(fixture.away))
	local against = randomGoals(rng, CareerDefinitions.levelOf(fixture.away), own)
	local goals = math.min(goalsFor, rng:NextInteger(0, 2))
	local assists = goalsFor > goals and rng:NextNumber() < 0.35 and 1 or 0
	local note = 5.7 + goals * 0.8 + assists * 0.5 + (goalsFor > against and 0.4 or goalsFor < against and -0.4 or 0)
	note += rng:NextNumber() * 0.6
	return {
		scoreFor = goalsFor,
		scoreAgainst = against,
		goals = goals,
		assists = assists,
		tackles = rng:NextInteger(0, 2),
		note = math.clamp(math.floor(note * 10 + 0.5) / 10, 3, 10),
		simulated = true,
	}
end

--[[
	Enregistre un match. result = { scoreFor, scoreAgainst, goals, assists, tackles, note, simulated? }
	Fait avancer la saison et renvoie un résumé affichable, gardé dans career.LastResult.
]]
function CareerDefinitions.finishMatch(career, result, rng)
	local fixture = CareerDefinitions.fixture(career)
	if not fixture then
		return nil
	end
	local won, draw = result.scoreFor > result.scoreAgainst, result.scoreFor == result.scoreAgainst
	local pay = fixture.kind == "nation" and 5000 or CareerDefinitions.salary(career)
	pay += result.goals * 250 + result.assists * 150
	career.Money += pay
	career.Matches += 1
	career.Goals += result.goals
	career.Assists += result.assists
	add(career, "Coach", result.note >= 7 and 7 or result.note < 6 and -8 or 1)
	add(career, "Fans", result.goals * 3 + result.assists * 2 + (won and 3 or -2))
	add(career, "Dressing", result.assists * 3 + (won and 3 or -2))
	add(career, "Energy", result.simulated and -8 or -13)
	if result.note >= 7 then
		add(career, result.goals > 0 and "Shooting" or result.tackles > 1 and "Defending" or "Dribbling", 1)
	end
	career.Week = CareerDefinitions.WeekActions
	career.Playing = nil

	local message = result.note >= 7 and "Le coach est content de toi." or "Le coach attendait une note de 7."
	if fixture.kind == "league" then
		table.insert(career.Notes, result.note)
		local mine, theirs = indexOf(career, career.Team), indexOf(career, fixture.away)
		addResult(career, mine, theirs, result.scoreFor, result.scoreAgainst)
		for _, pair in CareerDefinitions.roundPairs(career.Round) do
			if pair[1] ~= mine and pair[2] ~= mine then
				local a = CareerDefinitions.levelOf(career.Table[pair[1]].Id)
				local b = CareerDefinitions.levelOf(career.Table[pair[2]].Id)
				addResult(career, pair[1], pair[2], randomGoals(rng, a, b), randomGoals(rng, b, a))
			end
		end
		if career.Round < CareerDefinitions.Rounds then
			career.Round += 1
		else
			local rank = CareerDefinitions.rank(career)
			local division = CareerDefinitions.divisionOf(career.Team).name
			if rank == 1 then
				table.insert(career.Trophies, string.format("Champion de %s, saison %d", division, career.Season))
				message = "Vous êtes champions de " .. division .. " !"
			else
				message = string.format("Championnat terminé à la %de place.", rank)
			end
			career.Cup = rank <= 4
			if CareerDefinitions.average(career) >= 6.8 then
				career.Phase = "nation"
				message ..= " " .. CareerDefinitions.teamName(career.Nation) .. " t'appelle en sélection."
			else
				career.Phase = career.Cup and "semi" or "transfers"
			end
		end
	elseif fixture.kind == "nation" then
		career.Caps += 1
		message = won and "Victoire en sélection !" or "Une sélection de plus à ton compteur."
		career.Phase = career.Cup and "semi" or "transfers"
	else
		local through = won or (draw and rng:NextNumber() < 0.5)
		local shootout = draw and " aux tirs au but" or ""
		if not through then
			message = "Éliminés de la Coupe" .. shootout .. "."
			career.Phase = "transfers"
		elseif career.Phase == "semi" then
			message = "Qualifiés" .. shootout .. ", direction la finale !"
			career.Phase = "final"
		else
			message = "La Coupe est à vous" .. shootout .. " !"
			table.insert(career.Trophies, string.format("Coupe, saison %d", career.Season))
			career.Phase = "transfers"
		end
	end
	if career.Phase == "transfers" then
		CareerDefinitions.openTransfers(career, rng)
	end
	while #career.Trophies > 40 do
		table.remove(career.Trophies, 1)
	end
	career.LastResult = {
		Title = fixture.title,
		Home = fixture.home,
		Away = fixture.away,
		For = result.scoreFor,
		Against = result.scoreAgainst,
		Goals = result.goals,
		Assists = result.assists,
		Tackles = result.tackles,
		Note = result.note,
		Pay = pay,
		Message = message,
		Simulated = result.simulated == true,
	}
	return career.LastResult
end

---------------------------------------------------------------- Transferts

-- Bilan de fin de saison : jusqu'à trois offres selon la moyenne, l'âge et les supporters
function CareerDefinitions.openTransfers(career, rng)
	local average = CareerDefinitions.average(career)
	if average >= 8 then
		table.insert(career.Trophies, string.format("Joueur de la saison %d", career.Season))
	end
	local reputation = average + career.Fans / 200
	local current = CareerDefinitions.divisionOf(career.Team).id
	local candidates = {}
	for _, division in CareerDefinitions.Divisions do
		-- Une division au-dessus au maximum : on gravit les échelons
		if division.id <= current + 1 and division.id >= current and reputation >= division.needed then
			for index, team in division.teams do
				if team.id ~= career.Team then
					-- Un club plus fort que le sien demande plus
					local better = division.id > current
						or index > (table.find(division.teams, NationData.ById[career.Team]) or 0)
					if better and reputation >= division.needed + (index - 1) * 0.06 then
						table.insert(
							candidates,
							{ id = team.id, weight = division.id * 10 + index + rng:NextNumber() * 6 }
						)
					end
				end
			end
		end
	end
	table.sort(candidates, function(a, b)
		return a.weight > b.weight
	end)
	career.Offers = {}
	for index = 1, math.min(3, #candidates) do
		local salary = CareerDefinitions.divisionOf(candidates[index].id).salary
		table.insert(career.Offers, { Id = candidates[index].id, Salary = salary, Bonus = 1, Asked = false })
	end
end

-- L'agent demande 30 % de plus : acceptée, ou l'offre disparaît. Renvoie "Accepted" | "Withdrawn" | nil
function CareerDefinitions.negotiate(career, teamId, rng)
	if career.Phase ~= "transfers" then
		return nil
	end
	for index, offer in career.Offers do
		if offer.Id == teamId and not offer.Asked then
			offer.Asked = true
			if rng:NextNumber() < 0.45 + career.Fans / 250 then
				offer.Bonus = 1.3
				offer.Salary = math.floor(offer.Salary * 1.3 + 0.5)
				return "Accepted"
			end
			table.remove(career.Offers, index)
			return "Withdrawn"
		end
	end
	return nil
end

-- Signer (teamId d'une offre) ou prolonger (son club actuel) : la saison suivante commence
function CareerDefinitions.sign(career, teamId)
	if career.Phase ~= "transfers" then
		return false
	end
	local stay = teamId == career.Team
	local bonus = career.Bonus
	if not stay then
		local found = nil
		for _, offer in career.Offers do
			if offer.Id == teamId then
				found = offer
			end
		end
		if not found then
			return false
		end
		bonus = found.Bonus
	elseif CareerDefinitions.average(career) >= 7 then
		bonus = math.min(1.6, bonus + 0.1) -- fidélité récompensée
	end
	local climbs = teamInfo[teamId].division > teamInfo[career.Team].division
	career.Team = teamId
	career.Bonus = bonus
	career.Season += 1
	career.Age += 1
	career.Round = 1
	career.Notes = {}
	career.Offers = {}
	career.Cup = nil
	career.Week = CareerDefinitions.WeekActions
	career.Phase = "league"
	career.Table = CareerDefinitions.newTable(teamInfo[teamId].division)
	add(career, "Energy", 40)
	if not stay then
		career.Coach = climbs and 34 or 48 -- dans un plus grand club, il faut gagner sa place
		career.Dressing = 40
		career.Fans = math.floor(career.Fans * 0.7)
	end
	if career.Age >= 32 then
		add(career, "Pace", -2) -- les jambes des vétérans
	end
	career.LastResult = nil
	return true
end

function CareerDefinitions.canRetire(career)
	return career.Age >= CareerDefinitions.RetireAge
end

return CareerDefinitions
