--!strict
-- Données d'un joueur, sans API Roblox. On sauvegarde des DIFFÉRENCES, pas des totaux :
-- deux serveurs qui sauvegardent en même temps n'effacent donc pas les gains de l'autre.
-- Bonus du jour et missions sont calculés dans merge() : impossible de les toucher deux fois.
local Profile = {}

export type Daily = { day: number, streak: number, claimed: boolean }
export type Missions = { day: number, progress: { [string]: number }, done: { [string]: boolean } }
export type Data = {
	coins: number,
	wins: number,
	games: number,
	xp: number, -- parties jouées seulement, jamais les achats
	detective: number, -- votes justes, au total
	liar: number, -- victoires en Double, au total
	owned: { [string]: boolean },
	receipts: { [string]: number }, -- achats déjà crédités
	equipped: string,
	look: string, -- look et cri du monstre
	cry: string,
	hideKeys: boolean, -- boutons cachés : on joue au clavier
	daily: Daily,
	missions: Missions,
}

Profile.DailyCoins = { 20, 30, 40, 50, 60, 80, 120 } -- 7 jours de suite, puis reste au maximum

-- Une ligne sur deux : les missions d'un même jour portent sur des actions différentes
Profile.MissionPool = {
	{ id = "play3", stat = "games", goal = 3, coins = 30 },
	{ id = "survive2", stat = "survived", goal = 2, coins = 40 },
	{ id = "vote2", stat = "goodVotes", goal = 2, coins = 50 },
	{ id = "fuse8", stat = "fuses", goal = 8, coins = 40 },
	{ id = "win2", stat = "wins", goal = 2, coins = 50 },
	{ id = "hide3", stat = "hides", goal = 3, coins = 25 },
	{ id = "task6", stat = "tasks", goal = 6, coins = 40 },
	{ id = "task12", stat = "tasks", goal = 12, coins = 70 },
	{ id = "door15", stat = "doors", goal = 15, coins = 25 },
	{ id = "play5", stat = "games", goal = 5, coins = 50 },
	{ id = "survive3", stat = "survived", goal = 3, coins = 60 },
	{ id = "vote4", stat = "goodVotes", goal = 4, coins = 80 },
}
Profile.MissionsPerDay = 5

function Profile.today(): number
	return math.floor(os.time() / 86400)
end

-- Cinq missions par jour, identiques pour tout le monde
function Profile.missionsFor(day: number)
	local list = {}
	for i = 0, Profile.MissionsPerDay - 1 do
		table.insert(list, Profile.MissionPool[(day + i * 2) % #Profile.MissionPool + 1])
	end
	return list
end

function Profile.empty(day: number?): Data
	return {
		coins = 0,
		wins = 0,
		games = 0,
		xp = 0,
		detective = 0,
		liar = 0,
		owned = {},
		receipts = {},
		equipped = "none",
		look = "map",
		cry = "wild",
		hideKeys = false,
		daily = { day = day or 0, streak = 0, claimed = false },
		missions = { day = day or 0, progress = {}, done = {} },
	}
end

function Profile.merge(stored: any, pending: Data): Data
	local base = if type(stored) == "table" then stored else {}
	local coins = (base.coins or 0) + pending.coins
	local owned = {}
	for _, source in { base.owned or {}, pending.owned } do
		for id in source do
			owned[id] = true
		end
	end

	-- Achats : un même reçu ne crédite les pièces qu'une fois
	local receipts = table.clone(base.receipts or {})
	for id, amount in pending.receipts do
		if not receipts[id] then
			receipts[id] = amount
			coins += amount
		end
	end

	-- Connexion du jour : une seule fois par jour, série perdue après un jour manqué
	local before = base.daily or { day = 0, streak = 0 }
	local daily = { day = before.day, streak = before.streak, claimed = false }
	if pending.daily.day > before.day then
		daily.day = pending.daily.day
		daily.streak = if before.day == pending.daily.day - 1 then before.streak + 1 else 1
		coins += Profile.DailyCoins[math.min(daily.streak, #Profile.DailyCoins)]
		daily.claimed = true
	end

	-- Missions : on additionne si c'est le même jour, sinon le jour le plus récent gagne
	local old = base.missions or { day = 0, progress = {}, done = {} }
	local day = math.max(old.day, pending.missions.day)
	local missions = { day = day, progress = {}, done = {} }
	for _, source in { old, pending.missions } do
		if source.day == day then
			for stat, value in source.progress do
				missions.progress[stat] = (missions.progress[stat] or 0) + value
			end
			for id in source.done do
				missions.done[id] = true
			end
		end
	end
	if day > 0 then
		for _, mission in Profile.missionsFor(day) do
			if not missions.done[mission.id] and (missions.progress[mission.stat] or 0) >= mission.goal then
				missions.done[mission.id] = true
				coins += mission.coins
			end
		end
	end

	return {
		coins = math.max(0, coins),
		wins = (base.wins or 0) + pending.wins,
		games = (base.games or 0) + pending.games,
		xp = (base.xp or 0) + pending.xp,
		detective = (base.detective or 0) + pending.detective,
		liar = (base.liar or 0) + pending.liar,
		owned = owned,
		receipts = receipts,
		equipped = pending.equipped,
		look = pending.look,
		cry = pending.cry,
		hideKeys = pending.hideKeys,
		daily = daily,
		missions = missions,
	}
end

-- Regroupe deux lots non sauvegardés (après un échec d'écriture)
function Profile.combine(first: Data, second: Data): Data
	local result = Profile.empty(math.max(first.missions.day, second.missions.day))
	result.daily.day = math.max(first.daily.day, second.daily.day)
	result.equipped = second.equipped
	result.look, result.cry = second.look, second.cry
	result.hideKeys = second.hideKeys
	for _, lot in { first, second } do
		result.coins += lot.coins
		result.wins += lot.wins
		result.games += lot.games
		result.xp += lot.xp
		result.detective += lot.detective
		result.liar += lot.liar
		for id in lot.owned do
			result.owned[id] = true
		end
		for id, amount in lot.receipts do
			result.receipts[id] = amount
		end
		if lot.missions.day == result.missions.day then
			for stat, value in lot.missions.progress do
				result.missions.progress[stat] = (result.missions.progress[stat] or 0) + value
			end
		end
	end
	return result
end

return Profile
