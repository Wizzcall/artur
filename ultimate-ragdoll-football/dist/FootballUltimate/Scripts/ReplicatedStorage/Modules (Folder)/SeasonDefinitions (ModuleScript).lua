--[[
	SeasonDefinitions (ModuleScript) — ReplicatedStorage/Modules/SeasonDefinitions
	Missions du jour et PASS DE SAISON (calculs purs, testés). Seul le serveur (SeasonManager) écrit.

	Missions : 3 par jour (minuit UTC), différentes pour chaque joueur, 50 crédits chacune = 150 par jour.
	Pass     : 30 paliers, une saison de 8 semaines (ProgressionDefinitions.getSeason).
	           Ligne gratuite pour tous, ligne payante avec le pass de la saison.
	           Uniquement des crédits et des objets d'apparence : aucun avantage en match, donc jamais d'énergie.
	Rien n'est perdu : ce qui n'a pas été récupéré est donné automatiquement au changement de jour ou de saison.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProgressionDefinitions = require(ReplicatedStorage.Modules.ProgressionDefinitions)

local SeasonDefinitions = {}

SeasonDefinitions.MissionCredits = 50
SeasonDefinitions.MissionPoints = 100
SeasonDefinitions.MissionsPerDay = 3
SeasonDefinitions.Tiers = 30
SeasonDefinitions.TierPoints = 800

-- group : jamais deux missions du même groupe le même jour. key : compteur du match (value : par match)
SeasonDefinitions.Missions = {
	{ id = "Play2", group = "play", text = "Joue 2 matchs", key = "Played", goal = 2 },
	{ id = "Play3", group = "play", text = "Joue 3 matchs", key = "Played", goal = 3 },
	{ id = "Win1", group = "win", text = "Gagne un match", key = "Won", goal = 1 },
	{ id = "Win2", group = "win", text = "Gagne 2 matchs", key = "Won", goal = 2 },
	{ id = "Goals2", group = "goal", text = "Marque 2 buts", key = "Goals", goal = 2 },
	{ id = "Goals4", group = "goal", text = "Marque 4 buts", key = "Goals", goal = 4 },
	{ id = "Assist1", group = "assist", text = "Donne une passe décisive", key = "Assists", goal = 1 },
	{ id = "Shots6", group = "shot", text = "Tire 6 fois", key = "Shots", goal = 6 },
	{ id = "Tackles3", group = "tackle", text = "Réussis 3 tacles", key = "Tackles", goal = 3 },
	{ id = "Rating7", group = "rating", text = "Termine un match avec une note de 7", key = "Good", goal = 1 },
	{ id = "Career1", group = "career", text = "Joue un match de carrière", key = "Career", goal = 1 },
}

function SeasonDefinitions.day(now)
	return math.floor(now / 86400)
end

-- Tirage stable : même joueur, même jour → mêmes missions, sur tous les serveurs
function SeasonDefinitions.dailyMissions(day, userId)
	local state = (day * 7919 + math.abs(userId) % 1000003 * 31 + 17) % 2147483647
	local pool = table.clone(SeasonDefinitions.Missions)
	local chosen, groups = {}, {}
	while #chosen < SeasonDefinitions.MissionsPerDay do
		state = (state * 48271 + 11) % 2147483647
		local mission = table.remove(pool, state % #pool + 1)
		if not groups[mission.group] then
			groups[mission.group] = true
			table.insert(chosen, mission)
		end
	end
	return chosen
end

---------------------------------------------------------------- Récompenses du pass

local FREE, PREMIUM = {}, {}
for tier = 1, SeasonDefinitions.Tiers do
	FREE[tier] = tier % 2 == 0 and { credits = tier % 10 == 0 and 150 or 50 } or nil
	PREMIUM[tier] = { credits = tier % 5 == 0 and 150 or 75 }
end
FREE[5] = { category = "Celebrations", item = "Avion" }
FREE[15] = { category = "Nameplates", item = "Ambre" }
FREE[25] = { category = "Titles", item = "Assidu" }
PREMIUM[1] = { category = "Titles", item = "Abonne" }
PREMIUM[4] = { category = "Trails", item = "Aurore" }
PREMIUM[8] = { category = "Celebrations", item = "Robot" }
PREMIUM[12] = { category = "Nameplates", item = "Rubis" }
PREMIUM[16] = { category = "Trails", item = "Lave" }
PREMIUM[20] = { category = "Celebrations", item = "Danse" }
PREMIUM[24] = { category = "Titles", item = "Virage" }
PREMIUM[28] = { category = "Trails", item = "Givre" }
PREMIUM[30] = { category = "Celebrations", item = "Couronne" }
SeasonDefinitions.Free = FREE
SeasonDefinitions.Premium = PREMIUM

function SeasonDefinitions.describe(reward)
	if not reward then
		return "—"
	elseif reward.credits then
		return string.format("%d crédits", reward.credits)
	end
	return ProgressionDefinitions.describe(reward.category, reward.item) or reward.item
end

function SeasonDefinitions.tierOf(points)
	return math.min(SeasonDefinitions.Tiers, math.floor(points / SeasonDefinitions.TierPoints))
end

---------------------------------------------------------------- Opérations sur un profil (serveur)

local function give(data, reward)
	if reward.credits then
		data.Credits = (data.Credits or 0) + reward.credits
		return true
	end
	if ProgressionDefinitions.addItem(data, reward.category, reward.item) then
		return true
	end
	data.Credits = (data.Credits or 0) + 100 -- déjà possédé (saison précédente) : converti en crédits
	return true
end

-- Récupère tout ce qui est débloqué. Renvoie la liste des récompenses données.
function SeasonDefinitions.claimPass(data)
	local pass = data.Pass
	local tier = SeasonDefinitions.tierOf(pass.Points)
	local given = {}
	for index = pass.FreeClaimed + 1, tier do
		if FREE[index] and give(data, FREE[index]) then
			table.insert(given, SeasonDefinitions.describe(FREE[index]))
		end
	end
	pass.FreeClaimed = math.max(pass.FreeClaimed, tier)
	if pass.Premium then
		for index = pass.PaidClaimed + 1, tier do
			if give(data, PREMIUM[index]) then
				table.insert(given, SeasonDefinitions.describe(PREMIUM[index]))
			end
		end
		pass.PaidClaimed = math.max(pass.PaidClaimed, tier)
	end
	return given
end

function SeasonDefinitions.claimMission(data, index, userId)
	local state = data.Missions
	local mission = SeasonDefinitions.dailyMissions(state.Day, userId)[index]
	if not mission or state.Claimed[index] or (state.Progress[index] or 0) < mission.goal then
		return false
	end
	state.Claimed[index] = true
	data.Credits = (data.Credits or 0) + SeasonDefinitions.MissionCredits
	data.Pass.Points += SeasonDefinitions.MissionPoints
	return true
end

-- À appeler avant toute lecture : change de jour et de saison si besoin, sans rien perdre
function SeasonDefinitions.refresh(data, now, userId)
	local season = ProgressionDefinitions.getSeason(now)
	if typeof(data.Pass) ~= "table" then
		data.Pass = { Season = season, Points = 0, Premium = false, FreeClaimed = 0, PaidClaimed = 0 }
	end
	local day = SeasonDefinitions.day(now)
	if typeof(data.Missions) ~= "table" then
		data.Missions = { Day = day, Progress = { 0, 0, 0 }, Claimed = { false, false, false } }
	elseif data.Missions.Day ~= day then
		for index = 1, SeasonDefinitions.MissionsPerDay do
			SeasonDefinitions.claimMission(data, index, userId)
		end
		data.Missions = { Day = day, Progress = { 0, 0, 0 }, Claimed = { false, false, false } }
	end
	if data.Pass.Season ~= season then
		SeasonDefinitions.claimPass(data)
		data.Pass = { Season = season, Points = 0, Premium = false, FreeClaimed = 0, PaidClaimed = 0 }
	end
end

--[[
	Fin d'un match. match = { result, rating, counters, career (bool), weight (0-1) }
	Fait avancer missions et pass ; renvoie les textes des missions terminées à l'instant.
]]
function SeasonDefinitions.recordMatch(data, now, userId, match)
	SeasonDefinitions.refresh(data, now, userId)
	local values = {
		Played = 1,
		Won = match.result == "Win" and 1 or 0,
		Good = match.rating >= 7 and 1 or 0,
		Career = match.career and 1 or 0,
	}
	for key, value in match.counters do
		values[key] = value
	end
	local done = {}
	for index, mission in SeasonDefinitions.dailyMissions(data.Missions.Day, userId) do
		local before = data.Missions.Progress[index]
		local after = math.min(mission.goal, before + (values[mission.key] or 0))
		data.Missions.Progress[index] = after
		if before < mission.goal and after >= mission.goal then
			table.insert(done, mission.text)
		end
	end
	local points = 120 + values.Won * 60 + math.min(5, match.counters.Goals or 0) * 15
	data.Pass.Points += math.floor(points * match.weight)
	return done
end

return SeasonDefinitions
