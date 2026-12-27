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
	return if count >= 3 then "3+" else tostring(count)
end

-- Pièces gagnées par un participant à la fin de la partie
function Rules.reward(rewards: { [string]: number }, p: any, isEvil: boolean, winner: Outcome): (number, boolean)
	local won = (winner == "DOUBLE") == isEvil
	local coins = rewards.played + (p.goodVotes or 0) * rewards.goodVote + (p.kills or 0) * rewards.kill + (p.goodBets or 0) * rewards.goodBet
	if p.alive then
		coins += rewards.survived
	end
	if won then
		coins += if isEvil then rewards.doubleWin else rewards.humansWin
	end
	return coins, won
end

-- Récompenses du groupe : la meilleure place de chaque catégorie, une seule par joueur
function Rules.awards(participants: { any }): { { id: string, name: string } }
	local list, taken = {}, {}
	for _, stat in { "goodVotes", "kills", "scares", "fuses", "hides" } do
		local best = nil
		for _, p in participants do
			if not taken[p] and (p[stat] or 0) > 0 and (not best or p[stat] > best[stat]) then
				best = p
			end
		end
		if best then
			taken[best] = true
			table.insert(list, { id = stat, name = best.name })
		end
	end
	return list
end

-- Les badges gagnés pendant cette partie (deux autres se cachent dans le jeu)
function Rules.badges(p, won, isDouble, isKiller)
	local list = { "first" }
	local function add(id, earned)
		if earned then
			table.insert(list, id)
		end
	end
	local human = not isDouble and not isKiller
	add("survivor", won and human and p.alive and p.caught == 0 and not p.revived)
	add("judge", human and p.goodVotes >= 2)
	add("liar", won and isDouble)
	add("accomplice", won and isKiller)
	add("back", p.revived)
	add("duo", p.duosDone > 0)
	add("breath", p.held > 0)
	return list
end

return Rules
