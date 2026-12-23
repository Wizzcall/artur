--[[
	ClubDefinitions (ModuleScript) — ReplicatedStorage/Modules/ClubDefinitions
	Règles des CLUBS DE PROS créés par les joueurs (calculs purs, testés) :
	  - 20 membres maximum ; président, capitaines, joueurs
	  - championnat : 5 divisions, saisons de 8 matchs, montée et descente aux points
	  - Coupe du week-end : 4 tours à gagner à la suite, du vendredi 16 h au dimanche minuit (UTC), 3 tentatives
	Un club est une fiche du DataStore (ClubManager) ne contenant que des valeurs simples.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NationData = require(ReplicatedStorage.Modules.NationData)

local ClubDefinitions = {}

ClubDefinitions.MaxMembers = 20
ClubDefinitions.LastDivision = 5
ClubDefinitions.SeasonMatches = 8
ClubDefinitions.PromotionPoints = 14
ClubDefinitions.SafePoints = 7
ClubDefinitions.CupRounds = { "Huitième de finale", "Quart de finale", "Demi-finale", "Finale" }
ClubDefinitions.CupAttempts = 3
ClubDefinitions.Rewards = { Win = 20, Draw = 8, Promotion = 150, Title = 300, Cup = 500 }

ClubDefinitions.RoleNames = { President = "Président", Captain = "Capitaine", Player = "Joueur" }

-- Force des joueurs ordinateur qui complètent les équipes, par division
local LEVELS = { 0.76, 0.64, 0.52, 0.4, 0.28 }
function ClubDefinitions.level(division)
	return LEVELS[math.clamp(division, 1, #LEVELS)]
end

-- Modèles de maillots proposés aux clubs
ClubDefinitions.Kits = {}
for _, list in { NationData.SmallTowns, NationData.MidCities, NationData.Cities } do
	for _, team in list do
		table.insert(ClubDefinitions.Kits, team.id)
	end
end

function ClubDefinitions.isKit(kitId)
	return table.find(ClubDefinitions.Kits, kitId) ~= nil
end

---------------------------------------------------------------- Nom et sigle

-- Renvoie le nom nettoyé, ou nil et la raison
function ClubDefinitions.cleanName(name)
	if typeof(name) ~= "string" or not utf8.len(name) then
		return nil, "Nom invalide"
	end
	name = string.gsub(string.gsub(name, "%s+", " "), "^ ", "")
	name = string.gsub(name, " $", "")
	local length = utf8.len(name) or 0
	if length < 3 or length > 20 then
		return nil, "Le nom doit faire de 3 à 20 caractères"
	end
	for _, code in utf8.codes(name) do
		local letter = code >= 48 and code <= 57
			or code >= 65 and code <= 90
			or code >= 97 and code <= 122
			or code >= 192 and code <= 382
			or code == 32
			or code == 39
			or code == 45
		if not letter then
			return nil, "Lettres, chiffres, espaces, apostrophe et tiret seulement"
		end
	end
	return name
end

function ClubDefinitions.cleanTag(tag)
	if typeof(tag) ~= "string" then
		return nil, "Sigle invalide"
	end
	tag = string.upper(tag)
	if not string.match(tag, "^[A-Z0-9][A-Z0-9][A-Z0-9]?[A-Z0-9]?$") then
		return nil, "Le sigle doit faire de 2 à 4 lettres ou chiffres"
	end
	return tag
end

-- Deux clubs ne peuvent pas porter le même nom, à la casse et aux espaces près
function ClubDefinitions.nameKey(name)
	return (string.gsub(string.lower(name), "[%s'%-]", ""))
end

---------------------------------------------------------------- Fiche

function ClubDefinitions.create(id, name, tag, kit, userId, userName, now)
	return {
		Id = id,
		Name = name,
		Tag = tag,
		Kit = kit,
		Created = now,
		Members = {
			[tostring(userId)] = { Name = userName, Role = "President", Matches = 0, Goals = 0 },
		},
		Division = ClubDefinitions.LastDivision,
		Season = 1,
		Played = 0,
		Points = 0,
		Wins = 0,
		Draws = 0,
		Losses = 0,
		Titles = 0,
		Cups = 0,
		CupWeek = 0,
		CupRound = 0, -- tours gagnés dans la tentative en cours
		CupUsed = 0, -- tentatives terminées ce week-end
		Applied = {}, -- derniers matchs déjà comptés
		LastMatch = false,
	}
end

function ClubDefinitions.memberCount(club)
	local count = 0
	for _ in club.Members do
		count += 1
	end
	return count
end

function ClubDefinitions.roleOf(club, userId)
	local member = club.Members[tostring(userId)]
	return member and member.Role or nil
end

-- Droits : inviter et changer de maillot = capitaine ou président ; le reste = président
function ClubDefinitions.can(role, action)
	if role == "President" then
		return true
	elseif role == "Captain" then
		return action == "Invite" or action == "Kit" or action == "Kick"
	end
	return false
end

-- action : "Join" | "Leave" | "Kick" | "Role" | "Kit". Modifie la fiche ; renvoie true ou false, raison
function ClubDefinitions.change(club, action, actorId, target)
	local role = ClubDefinitions.roleOf(club, actorId)
	if action == "Join" then
		if role then
			return true
		elseif ClubDefinitions.memberCount(club) >= ClubDefinitions.MaxMembers then
			return false, "Ce club est complet (20 membres)"
		end
		club.Members[tostring(actorId)] = { Name = target.name, Role = "Player", Matches = 0, Goals = 0 }
		return true
	end
	if not role then
		return false, "Tu n'es plus dans ce club"
	end
	if action == "Leave" then
		club.Members[tostring(actorId)] = nil
		if role == "President" then
			-- Le brassard passe à un capitaine, sinon au plus ancien joueur du club en matchs
			local heir, best = nil, -1
			for _, member in club.Members do
				local score = member.Matches + (member.Role == "Captain" and 1000000 or 0)
				if score > best then
					heir, best = member, score
				end
			end
			if heir then
				heir.Role = "President"
			end
		end
		return true
	elseif not ClubDefinitions.can(role, action) then
		return false, "Réservé au président" .. (action == "Kit" and " et aux capitaines" or "")
	elseif action == "Kit" then
		if not ClubDefinitions.isKit(target) then
			return false, "Maillot inconnu"
		end
		club.Kit = target
		return true
	end
	local member = club.Members[tostring(target.userId)]
	if not member or tostring(target.userId) == tostring(actorId) then
		return false, "Joueur introuvable"
	elseif action == "Kick" then
		if member.Role == "President" or (role == "Captain" and member.Role ~= "Player") then
			return false, "Tu ne peux pas exclure ce joueur"
		end
		club.Members[tostring(target.userId)] = nil
		return true
	elseif action == "Role" then
		if target.role == "President" then
			member.Role = "President"
			club.Members[tostring(actorId)].Role = "Captain"
		elseif target.role == "Captain" or target.role == "Player" then
			member.Role = target.role
		else
			return false, "Rôle inconnu"
		end
		return true
	end
	return false, "Action inconnue"
end

---------------------------------------------------------------- Calendrier de la coupe

-- 1er janvier 1970 = jeudi. Renvoie (ouverte ?, numéro de semaine, prochaine échéance)
function ClubDefinitions.cupStatus(now)
	local shifted = now + 3 * 86400 -- semaine commençant le lundi
	local week = math.floor(shifted / 604800)
	local start = week * 604800 - 3 * 86400 + 4 * 86400 + 16 * 3600 -- vendredi 16 h
	local finish = (week + 1) * 604800 - 3 * 86400 -- dimanche minuit
	if now >= start then
		return true, week, finish
	end
	return false, week, start
end

local function renewCup(club, week)
	if club.CupWeek ~= week then
		club.CupWeek, club.CupRound, club.CupUsed = week, 0, 0
	end
end

-- Peut-on jouer la coupe ? Renvoie true, nom du tour | false, raison
function ClubDefinitions.cupEntry(club, now)
	local open, week = ClubDefinitions.cupStatus(now)
	if not open then
		return false, "La Coupe ouvre vendredi à 16 h (UTC)"
	end
	local used = club.CupWeek == week and club.CupUsed or 0
	local round = club.CupWeek == week and club.CupRound or 0
	if used >= ClubDefinitions.CupAttempts then
		return false, "Plus de tentative ce week-end"
	end
	return true, ClubDefinitions.CupRounds[round + 1]
end

---------------------------------------------------------------- Résultats

--[[
	Enregistre un match une seule fois (matchId). result = { matchId, kind "League" | "Cup", own, other, won,
	opponent, scorers { [userId] = buts }, players { userId } }
	Renvoie { credits, message } ou nil si déjà compté
]]
function ClubDefinitions.applyResult(club, result, now)
	if table.find(club.Applied, result.matchId) then
		return nil
	end
	table.insert(club.Applied, 1, result.matchId)
	while #club.Applied > 20 do
		table.remove(club.Applied)
	end
	local rewards = ClubDefinitions.Rewards
	local draw = result.kind == "League" and result.own == result.other
	local won = result.kind == "Cup" and result.won or result.own > result.other
	local credits = won and rewards.Win or draw and rewards.Draw or 0
	local message = won and "Victoire !" or draw and "Match nul" or "Défaite"
	club.Wins += won and 1 or 0
	club.Draws += draw and 1 or 0
	club.Losses += (not won and not draw) and 1 or 0
	for _, userId in result.players do
		local member = club.Members[tostring(userId)]
		if member then
			member.Matches += 1
			member.Goals += result.scorers[tostring(userId)] or 0
		end
	end

	if result.kind == "League" then
		club.Played += 1
		club.Points += won and 3 or draw and 1 or 0
		if club.Played >= ClubDefinitions.SeasonMatches then
			if club.Points >= ClubDefinitions.PromotionPoints then
				if club.Division > 1 then
					club.Division -= 1
					credits += rewards.Promotion
					message = string.format("Montée en Division %d !", club.Division)
				else
					club.Titles += 1
					credits += rewards.Title
					message = "Champions de Division 1 !"
				end
			elseif club.Points < ClubDefinitions.SafePoints and club.Division < ClubDefinitions.LastDivision then
				club.Division += 1
				message = string.format("Descente en Division %d", club.Division)
			else
				message = string.format("Saison terminée : maintien en Division %d", club.Division)
			end
			club.Season += 1
			club.Played, club.Points = 0, 0
		end
	else
		local _, week = ClubDefinitions.cupStatus(now)
		renewCup(club, week)
		if won then
			club.CupRound += 1
			if club.CupRound >= #ClubDefinitions.CupRounds then
				club.Cups += 1
				club.CupUsed += 1
				club.CupRound = 0
				credits += rewards.Cup
				message = "La Coupe du week-end est à vous !"
			else
				message = "Qualifiés : " .. ClubDefinitions.CupRounds[club.CupRound + 1]
			end
		else
			club.CupUsed += 1
			club.CupRound = 0
			message = "Éliminés de la Coupe"
		end
	end
	club.LastMatch = {
		Kind = result.kind,
		Opponent = result.opponent,
		For = result.own,
		Against = result.other,
		Won = won,
		Message = message,
	}
	return { credits = credits, message = message }
end

---------------------------------------------------------------- Rencontres

--[[
	Forme les rencontres. entries = { { id, kind, division, round, since, players = { userId } } }
	Même compétition, division la plus proche (l'écart accepté grandit avec l'attente).
	Renvoie des paires { a, b } ; b = nil : personne depuis `alone` secondes → équipe ordinateur, seulement
	en Division 5 à 3 et dans les deux premiers tours de la coupe.
]]
function ClubDefinitions.pair(entries, now, gather, alone)
	local ready, matches, used = {}, {}, {}
	for _, entry in entries do
		if now - entry.since >= gather and #entry.players > 0 then
			table.insert(ready, entry)
		end
	end
	table.sort(ready, function(a, b)
		if a.since ~= b.since then
			return a.since < b.since
		end
		return a.id < b.id
	end)
	for _, entry in ready do
		if not used[entry.id] then
			local best, bestGap = nil, math.huge
			for _, other in ready do
				if other.id ~= entry.id and not used[other.id] and other.kind == entry.kind then
					local gap = entry.kind == "Cup" and math.abs(entry.round - other.round)
						or math.abs(entry.division - other.division)
					if gap <= 1 + (now - entry.since) / 30 and gap < bestGap then
						best, bestGap = other, gap
					end
				end
			end
			if best then
				used[entry.id], used[best.id] = true, true
				table.insert(matches, { a = entry, b = best })
			elseif
				now - entry.since >= alone
				and (entry.kind == "League" and entry.division >= 3 or entry.kind == "Cup" and entry.round < 2)
			then
				used[entry.id] = true
				table.insert(matches, { a = entry })
			end
		end
	end
	return matches
end

return ClubDefinitions
