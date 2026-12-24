--[[
	Statistiques : effets en jeu, passes réussies, bilan de fin de match, carte et homme du match.
	lune run tests/sim/stats.luau
]]
local Sim = require("./roblox")
Sim.seed = 3
Sim.start({ studio = true })
Sim.run(1)
Sim.field = Sim.module("Config").Field
local player = Sim.addPlayer(-1, "Testeur")
Sim.startClient(player)
Sim.run(3)
local failed = false
local function check(name, ok, detail)
	print((ok and "  ✓ " or "  ✗ ") .. name, detail or "")
	failed = failed or not ok
end
local remotes = Sim.services.ReplicatedStorage.RemoteEvents
local state = Sim.services.ReplicatedStorage.MatchState
local Data, Stats = Sim.module("DataManager"), Sim.module("StatsDefinitions")
local Attributes = Sim.module("PlayerAttributes")
local summaries, reports = {}, {}
Sim.onClientMessage = function(_, name, event, payload)
	if name == "MatchNotify" and event == "MatchSummary" then
		table.insert(summaries, payload)
	elseif name == "MatchNotify" and event == "MatchReport" then
		table.insert(reports, payload)
	end
end

local hud = player.PlayerGui.MatchHUD.Root
check("écran de match caché au menu", not hud.Visible)

-- Le build enregistré change vraiment le joueur
remotes.SaveBuild:FireServer(table.clone(Stats.PresetByName.Sprinteur.values), "Sprinteur")
Sim.run(1.5)
check("sprint plus rapide", Attributes.effect(player, "SprintSpeed") > 1.1, Attributes.effect(player, "SprintSpeed"))
check("sillage visible par tous", player:GetAttribute("Fast") == true and player:GetAttribute("Strong") ~= true)

remotes.EnterGame:FireServer()
local panel
-- Assez long pour une prolongation
local overtime, started = false, Sim.now
Sim.run(700, function()
	overtime = overtime or state:GetAttribute("State") == "Overtime"
	if state:GetAttribute("State") == "FullTime" and not panel then
		local gui = player.PlayerGui:FindFirstChild("ReportUI")
		local frame = gui.Root.Panel
		panel = frame.Visible and frame or nil
	end
end, function()
	return #summaries > 0 and panel ~= nil
end)
check("écran de match visible en jeu", hud.Visible)
print("  prolongation :", overtime, "durée :", math.floor(Sim.now - started))
local summary = summaries[1]
check("bilan reçu une fois", #summaries == 1, #summaries)
check("rapport personnel", #reports == 1 and reports[1].rating >= 3, reports[1] and reports[1].rating)
if summary then
	local home, away = #summary.teams.Home, #summary.teams.Away
	check(
		"les deux équipes au complet (cartons rouges à part)",
		home >= 3 and away >= 3 and home + away >= 7,
		home + away
	)
	local goals = { Home = 0, Away = 0 }
	local passes, best, found = 0, 0, false
	for teamKey, rows in summary.teams do
		for _, row in rows do
			goals[teamKey] += row.goals
			passes += row.passes
			print("    ", teamKey, row.name, row.goals, row.assists, row.passes, row.tackles, row.saves, row.rating)
			best = math.max(best, row.rating)
			found = found or row.id == player.UserId
		end
	end
	check("buts des lignes ≤ score", goals.Home <= summary.home and goals.Away <= summary.away)
	check("passes comptées", passes > 5, passes)
	check("le joueur y figure", found)
	check("homme du match = meilleure note", summary.star.rating == best, summary.star.name .. " " .. best)
	check("sa carte est complète", #summary.star.card.ratings == 6 and summary.star.card.overall > 0)
end
check("écran affiché", panel ~= nil)
check("souris libérée", panel ~= nil and panel.Visible)
Sim.run(16)
check("écran refermé pour le match suivant", panel ~= nil and not panel.Visible)
local saved = Data.getData(player)
check("match enregistré", saved.Stats.Matches == 1 and typeof(saved.Stats.Passes) == "number", saved.Stats.Passes)
for _, line in Sim.problems() do
	print(line)
	failed = true
end
print(failed and "STATS : ÉCHEC" or "STATS OK")
