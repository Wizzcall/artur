--!strict
-- Données d'un joueur, sans API Roblox. On sauvegarde des DIFFÉRENCES, pas des totaux :
-- deux serveurs qui sauvegardent en même temps n'effacent donc pas les gains de l'autre.
local Profile = {}

export type Data = { coins: number, wins: number, games: number, owned: { [string]: boolean }, equipped: string }

function Profile.empty(): Data
	return { coins = 0, wins = 0, games = 0, owned = {}, equipped = "none" }
end

function Profile.merge(stored: any, pending: Data): Data
	local base = if type(stored) == "table" then stored else {}
	local owned = {}
	for _, source in { base.owned or {}, pending.owned } do
		for id in source do
			owned[id] = true
		end
	end
	return {
		coins = math.max(0, (base.coins or 0) + pending.coins),
		wins = (base.wins or 0) + pending.wins,
		games = (base.games or 0) + pending.games,
		owned = owned,
		equipped = pending.equipped,
	}
end

return Profile
