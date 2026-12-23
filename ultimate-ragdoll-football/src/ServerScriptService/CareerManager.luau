--[[
	CareerManager (ModuleScript) — ServerScriptService/CareerManager
	La CARRIÈRE PRO d'un joueur, sauvegardée dans son profil (champ Career) :
	  - CareerAction (client → serveur) : créer, s'entraîner, répondre à un évènement, jouer, négocier, signer
	    Chaque demande est revérifiée ici avec CareerDefinitions ; le client n'envoie que des identifiants.
	  - matchs : serveur réservé pour un seul joueur, équipes complétées par l'ordinateur
	    "Moments" = actions décisives, "Match" = match entier, "Simulate" = résultat calculé
	  - le match à jouer est toujours celui du calendrier sauvegardé : rien ne passe par la téléportation
	Un match quitté avant la fin peut être rejoué, mais le coach n'apprécie pas (confiance en baisse).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CareerDefinitions = require(ReplicatedStorage.Modules.CareerDefinitions)
local Config = require(ReplicatedStorage.Modules.Config)

local CareerManager = {}

local MODES = { Moments = "CareerMoments", Match = "CareerMatch" }
local LEAVE_PENALTY = 6

local deps -- { Remotes, Security, DataManager, ModeManager, MatchmakingManager, MenuManager, MatchManager,
-- NationManager, BotManager, PlayerAttributes }
local rng = Random.new()
local current = nil -- match en cours : { player, fixture, bench, startFor, startAgainst }

local function reply(player, ok, message)
	deps.Remotes.notify(player, "CareerReply", { ok = ok, message = message })
end

local function careerOf(player)
	local data = deps.DataManager.getData(player)
	return data and data.Career or nil
end

local function change(player, mutator)
	return deps.DataManager.update(player, function(data)
		mutator(data.Career, data)
	end)
end

---------------------------------------------------------------- Demandes du joueur

local actions = {}

function actions.Create(player, _career, nationId, teamId)
	local data = deps.DataManager.getData(player)
	if data.Career then
		return reply(player, false, "Tu as déjà une carrière en cours")
	end
	if typeof(nationId) ~= "string" or typeof(teamId) ~= "string" then
		return
	end
	local ok, career = pcall(CareerDefinitions.create, nationId, teamId)
	if not ok then
		deps.Security.flag(player, "CareerAction: création invalide")
		return
	end
	deps.DataManager.update(player, function(d)
		d.Career = career
	end)
	reply(player, true, "Bienvenue à " .. CareerDefinitions.teamName(teamId) .. " !")
end

function actions.Activity(player, career, activityId)
	if career and typeof(activityId) == "string" then
		change(player, function(c)
			CareerDefinitions.doActivity(c, activityId, rng)
		end)
	end
end

function actions.Event(player, career, choice)
	if not career or typeof(choice) ~= "number" then
		return
	end
	local text = nil
	change(player, function(c)
		text = CareerDefinitions.resolveEvent(c, choice)
	end)
	if text then
		reply(player, true, text)
	end
end

function actions.Play(player, career, kind)
	if not career or not CareerDefinitions.fixture(career) then
		return
	end
	if career.Event then
		return reply(player, false, "Réponds d'abord à l'évènement de la semaine")
	end
	if kind == "Simulate" then
		change(player, function(c)
			CareerDefinitions.finishMatch(c, CareerDefinitions.simulate(c, rng), rng)
		end)
		return
	end
	local modeId = MODES[kind]
	if not modeId then
		deps.Security.flag(player, "CareerAction: type de match invalide")
		return
	end
	if player:GetAttribute("InGame") == true or current then
		return reply(player, false, "Quitte d'abord le match en cours")
	end
	local studio = deps.ModeManager.isStudio()
	if not studio and deps.DataManager.isGuest(player) then
		return reply(player, false, "Sauvegarde indisponible : seuls les matchs simulés sont possibles")
	end
	change(player, function(c)
		if c.Playing then -- le match précédent n'est jamais allé au bout
			c.Coach = math.max(0, c.Coach - LEAVE_PENALTY)
		end
		c.Playing = true
	end)
	if studio then
		-- Pas de téléportation dans Studio : le match se joue sur le serveur de test
		deps.ModeManager.requestLocalSwitch(modeId)
		deps.MenuManager.enterGame(player)
	elseif not deps.MatchmakingManager.launchSolo(player, modeId) then
		change(player, function(c)
			c.Playing = nil
		end)
	end
end

function actions.Negotiate(player, career, teamId)
	if not career or typeof(teamId) ~= "string" then
		return
	end
	local answer = nil
	change(player, function(c)
		answer = CareerDefinitions.negotiate(c, teamId, rng)
	end)
	if answer == "Accepted" then
		reply(player, true, "Le club accepte : +30 % de salaire")
	elseif answer == "Withdrawn" then
		reply(player, false, "Le club retire son offre")
	end
end

function actions.Sign(player, career, teamId)
	if not career or typeof(teamId) ~= "string" then
		return
	end
	local ok = false
	change(player, function(c)
		ok = CareerDefinitions.sign(c, teamId)
	end)
	if ok then
		reply(player, true, "Contrat signé avec " .. CareerDefinitions.teamName(teamId))
	end
end

-- Fin de carrière (à partir de 36 ans) ou abandon confirmé : le palmarès reste dans CareerHistory
function actions.Retire(player, career)
	if not career or career.Playing then
		return
	end
	deps.DataManager.update(player, function(data)
		local c = data.Career
		data.CareerHistory = data.CareerHistory or {}
		table.insert(data.CareerHistory, 1, {
			Seasons = c.Season,
			Matches = c.Matches,
			Goals = c.Goals,
			Assists = c.Assists,
			Caps = c.Caps,
			Trophies = #c.Trophies,
			Money = c.Money,
			LastTeam = c.Team,
		})
		while #data.CareerHistory > 5 do
			table.remove(data.CareerHistory)
		end
		data.Career = false
	end)
	reply(player, true, "Une carrière se termine. Une nouvelle peut commencer.")
end

local function onAction(player, name, a, b)
	if not deps.Security.allow(player, "CareerAction", 4, 8) then
		return
	end
	local action = typeof(name) == "string" and actions[name]
	if not action then
		deps.Security.flag(player, "CareerAction: action inconnue")
		return
	end
	if not deps.DataManager.getData(player) then
		return reply(player, false, "Profil en cours de chargement")
	end
	action(player, careerOf(player) or nil, a, b)
end

---------------------------------------------------------------- Le match

local function isCareerMode(mode)
	return mode.career == true
end

local function release(player)
	current = nil
	local data = deps.DataManager.getData(player)
	if data then
		deps.PlayerAttributes.set(player, data.Attributes)
	end
	-- Studio : retour au menu et au match du serveur
	if deps.ModeManager.isStudio() then
		task.delay(Config.Match.FullTimeDuration, function()
			deps.ModeManager.requestLocalSwitch("QuickMatch")
			deps.MenuManager.leaveGame(player)
		end)
	end
end

-- Appelé par MatchManager juste avant un match. Renvoie les réglages du match de carrière.
local function onBegin(mode)
	if not isCareerMode(mode) then
		return nil
	end
	local player = deps.TeamManager.getPlayers("Home")[1]
	local deadline = os.clock() + 40 -- le profil peut être encore verrouillé par le serveur de départ
	while player and player.Parent and not deps.DataManager.getData(player) and os.clock() < deadline do
		task.wait(0.5)
	end
	local career = player and careerOf(player)
	local fixture = career and CareerDefinitions.fixture(career)
	if not fixture then
		return nil
	end
	local bench = CareerDefinitions.onBench(career)
	local home, away = CareerDefinitions.levelOf(fixture.home), CareerDefinitions.levelOf(fixture.away)
	current = { player = player, fixture = fixture, bench = bench }
	deps.NationManager.setOverride(fixture.home, fixture.away)
	deps.BotManager.setSkill(home, away)
	deps.PlayerAttributes.set(player, CareerDefinitions.matchAttributes(career))
	deps.Remotes.notify(player, "CareerMatch", { title = fixture.title, bench = bench })
	local scoreHome, scoreAway = 0, 0
	if bench then
		scoreHome = rng:NextNumber() < 0.35 + home * 0.2 and 1 or 0
		scoreAway = rng:NextNumber() < 0.35 + away * 0.2 and 1 or 0
	end
	return {
		duration = bench and mode.duration / 2 or mode.duration,
		scoreHome = scoreHome,
		scoreAway = scoreAway,
		moments = {
			player = player,
			bench = bench,
			home = home,
			away = away,
			homeName = CareerDefinitions.teamName(fixture.home),
			awayName = CareerDefinitions.teamName(fixture.away),
		},
	}
end

local function finish(info, score, counters, note)
	local player = info.player
	change(player, function(c)
		if c then
			CareerDefinitions.finishMatch(c, {
				scoreFor = score.Home,
				scoreAgainst = score.Away,
				goals = counters.Goals,
				assists = counters.Assists,
				tackles = counters.Tackles,
				note = note,
			}, rng)
		end
	end)
	local career = careerOf(player)
	deps.Remotes.notify(player, "CareerMatchEnd", { result = career and career.LastResult or nil })
	release(player)
end

local EMPTY = { Goals = 0, Assists = 0, Tackles = 0 }

local function onEnd(mode, info)
	if not isCareerMode(mode) or not current then
		return
	end
	local counters, note = EMPTY, info.note or 6
	for _, report in info.reports do
		if report.player == current.player then
			counters = report.entry.counters
			note = info.note or report.rating
		end
	end
	finish(current, info.score, counters, note)
end

local function onAbort(mode, info)
	if not isCareerMode(mode) or not current then
		return
	end
	local player = current.player
	if player.Parent and player:GetAttribute("SentOff") == true then
		-- Carton rouge : le match se termine sans toi, au score du moment
		finish(current, info.score, info.counters or EMPTY, 4)
	else
		release(player) -- interrompu : Playing reste noté, le match est à rejouer
	end
end

function CareerManager.init(dependencies)
	deps = dependencies
	deps.Remotes.CareerAction.OnServerEvent:Connect(onAction)
	deps.MatchManager.onMatchBegin(onBegin)
	deps.MatchManager.onMatchEnd(onEnd)
	deps.MatchManager.onMatchAbort(onAbort)
	Players.PlayerRemoving:Connect(function(player)
		if current and current.player == player then
			current = nil
		end
	end)
end

return CareerManager
