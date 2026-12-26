--!strict
-- Règles pures, sans API Roblox : testées dans tests/run.luau
local Rules = {}

export type Outcome = "HUMANS" | "DOUBLE"

function Rules.outcome(doubleAlive: boolean, humansAlive: number, fuses: number, needed: number): Outcome?
	if not doubleAlive or fuses >= needed then
		return "HUMANS"
	elseif humansAlive < 2 then
		return "DOUBLE" -- plus assez de monde pour un vrai et un témoin
	end
	return nil
end

-- Renvoie "A", "B" ou nil (égalité, ou abstention au moins aussi forte)
function Rules.tally(votes: { [string]: string }): string?
	local count: { [string]: number } = { A = 0, B = 0, SKIP = 0 }
	for _, choice in votes do
		if count[choice] then
			count[choice] += 1
		end
	end
	if count.A > count.B and count.A > count.SKIP then
		return "A"
	elseif count.B > count.A and count.B > count.SKIP then
		return "B"
	end
	return nil
end

-- Chalet découpé en quatre quarts
function Rules.roomAt(x: number, z: number): string
	if z < 0 then
		return if x < 0 then "Salon" else "Cuisine"
	end
	return if x < 0 then "Chambre" else "Atelier"
end

function Rules.shuffle<T>(rng: any, list: { T }): { T }
	local copy = table.clone(list)
	for i = #copy, 2, -1 do
		local j = rng:NextInteger(1, i)
		copy[i], copy[j] = copy[j], copy[i]
	end
	return copy
end

-- n réponses mélangées, dont la bonne
function Rules.options(rng: any, all: { string }, correct: string, n: number): { string }
	local options = { correct }
	for _, value in Rules.shuffle(rng, all) do
		if #options >= n then
			break
		end
		if value ~= correct then
			table.insert(options, value)
		end
	end
	return Rules.shuffle(rng, options)
end

function Rules.fuseLabel(count: number): string
	return if count >= 3 then "3 ou plus" else tostring(count)
end

return Rules
