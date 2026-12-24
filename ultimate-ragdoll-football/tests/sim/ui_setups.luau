-- Préparations supplémentaires pour ui_dump : clubs, missions et pass
return function(SETUPS, Sim, player, remotes, Data)
	function SETUPS.club()
		remotes.ClubAction:FireServer("Refresh")
		Sim.run(0.5)
		remotes.ClubAction:FireServer("Create", "Étoile de Rocheval", "EDR", "TROC")
		Sim.run(1)
		local id = Data.getData(player).Club
		local club = Sim.stores["DS:URF_Clubs_v1"]["Club_" .. id]
		local Clubs = Sim.module("ClubDefinitions")
		for index = 2, 14 do
			Clubs.change(club, "Join", index, { name = "Coéquipier_" .. index })
			club.Members[tostring(index)].Matches = index * 3
			club.Members[tostring(index)].Goals = index
		end
		club.Members["5"].Role = "Captain"
		club.Division, club.Played, club.Points, club.Wins, club.Losses = 4, 5, 10, 9, 4
		club.LastMatch = {
			Kind = "League",
			Opponent = "Monteclair United",
			For = 3,
			Against = 1,
			Won = true,
			Message = "Victoire !",
		}
		Sim.run(6) -- la fiche gardée en mémoire par le serveur doit expirer
	end
	-- Packs de pièces, ouverts depuis le menu
	function SETUPS.coins()
		local chip = nil
		for _, item in player.PlayerGui.MainMenu:GetDescendants() do
			if item:IsA("TextButton") and string.find(item.Text, "pièces  +", 1, true) then
				chip = item
			end
		end
		chip.Activated:Fire()
		Sim.run(0.5)
	end
	local function training(modeId)
		remotes.EnterGame:FireServer()
		remotes.QueueJoin:FireServer(modeId)
		Sim.run(8)
		if modeId == "Training" then
			remotes.TrainingAction:FireServer("Defenders", 3)
		end
		Sim.press("URF_Training")
		Sim.run(1)
	end
	function SETUPS.training()
		training("Training")
	end
	function SETUPS.course()
		training("TrainingCourse")
	end
	-- Bilan de fin de match, avec de vrais joueurs ordinateur
	function SETUPS.report()
		remotes.EnterGame:FireServer()
		Sim.run(12)
		local stats, teams = Sim.module("PlayerStats"), Sim.module("TeamManager")
		stats.beginMatch()
		local key = teams.getTeamKey(player)
		local mates, rivals = teams.getSquad(key), teams.getSquad(teams.other(key))
		for _, item in
			{
				{ player, "Buts", 2 },
				{ player, "Passes", 9 },
				{ player, "Tacles", 1 },
				{ mates[2], "Passes D.", 2 },
				{ mates[2], "Passes", 14 },
				{ mates[3], "Tacles", 3 },
				{ mates[4], "Passes", 6 },
				{ rivals[1], "Arrêts", 3 },
				{ rivals[2], "Buts", 1 },
				{ rivals[3], "Passes", 11 },
			}
		do
			stats.increment(item[1], item[2], item[3])
		end
		Sim.run(1)
		local home = key == "Home"
		Sim.module("Remotes").MatchNotify:FireAllClients("FullTime", { winner = key })
		stats.endMatch(home and 2 or 1, home and 1 or 2, key, {})
		Sim.run(3)
	end
	function SETUPS.striker()
		Data.update(player, function(d)
			d.Attributes = table.clone(Sim.module("StatsDefinitions").PresetByName.Buteur.values)
			d.Build = "Buteur"
			d.Stats.Matches, d.Stats.Wins, d.Stats.Goals, d.Stats.Passes = 12, 8, 17, 96
		end)
		Sim.run(1)
	end
	function SETUPS.attributes()
		SETUPS.striker()
		for _, item in player.PlayerGui.StatisticsUI:GetDescendants() do
			if item.Name == "TabATTRIBUTS" then
				Sim.click(item)
			end
		end
	end
	-- Écran de match, avec des noms longs
	function SETUPS.hud()
		Data.update(player, function(d)
			d.TutorialDone = true
		end)
		remotes.EnterGame:FireServer()
		local state = Sim.services.ReplicatedStorage.MatchState
		Sim.run(60, nil, function()
			return state:GetAttribute("State") == "Playing"
		end)
		state:SetAttribute("ScoreHome", 2)
		state:SetAttribute("ScoreAway", 1)
	end
	function SETUPS.pass()
		Data.update(player, function(d)
			d.Pass.Points = 800 * 7 + 300
			d.Pass.FreeClaimed = 5
			d.Missions.Progress = { 2, 1, 9 }
			d.Missions.Claimed = { true, false, false }
			for index, mission in Sim.module("SeasonDefinitions").dailyMissions(d.Missions.Day, player.UserId) do
				d.Missions.Progress[index] = index == 2 and 0 or mission.goal
			end
		end)
	end
end
