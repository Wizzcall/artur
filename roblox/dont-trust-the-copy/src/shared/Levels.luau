--!strict
-- Niveaux, titres et déblocages, sans API Roblox. L'expérience vient des parties jouées,
-- jamais des achats : un niveau se mérite.
local Levels = {}

local TITLES = {
	{ 1, "rank.newcomer" },
	{ 3, "rank.witness" },
	{ 6, "rank.investigator" },
	{ 10, "rank.survivor" },
	{ 15, "rank.hunter" },
	{ 20, "rank.liar" },
	{ 30, "rank.legend" },
}

-- Expérience totale pour atteindre un niveau : 40 pour le 2, puis 20 de plus à chaque niveau
function Levels.total(level: number): number
	return 40 * (level - 1) + 10 * (level - 1) * (level - 2)
end

-- Niveau, expérience dans ce niveau, expérience demandée pour le suivant
function Levels.of(xp: number): (number, number, number)
	local level = 1
	while xp >= Levels.total(level + 1) do
		level += 1
	end
	local base = Levels.total(level)
	return level, xp - base, Levels.total(level + 1) - base
end

function Levels.title(level: number): string
	local key = TITLES[1][2] :: string
	for _, entry in TITLES do
		if level >= (entry[1] :: number) then
			key = entry[2] :: string
		end
	end
	return key
end

-- Un look ou un cri est à toi si ton niveau suffit, ou si tu l'as acheté
function Levels.has(slot: string, item: any, level: number, owned: { [string]: boolean }): boolean
	return (not item.secret and level >= item.level) or owned[slot .. ":" .. item.id] == true
end

return Levels
