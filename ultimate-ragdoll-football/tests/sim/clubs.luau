--[[
	Clubs : deux « serveurs » simulés l'un après l'autre, qui partagent sauvegardes et mémoire (fichier).
	lune run tests/sim/clubs.luau lobby <fichier>   → création, invitation, file, serveur réservé
	lune run tests/sim/clubs.luau match <fichier>   → le match, le résultat enregistré
]]
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Sim = require("./roblox")
local args = require("@lune/process").args
local phase, file = args[1], args[2]
local replies = {}
Sim.onClientMessage = function(player, name, event, payload)
	if event == "ClubReply" or event == "ClubMatchEnd" or event == "MissionDone" then
		print("  ", player.Name, event, payload.message or payload.text)
	elseif event == "ClubData" then
		replies[player] = payload
	end
end
local function send(player, ...)
	Sim.currentClient = player
	Sim.services.ReplicatedStorage.RemoteEvents.ClubAction:FireServer(...)
	Sim.run(1.5)
end
if phase == "lobby" then
	Sim.start({ studio = false })
	Sim.run(1)
	local list = {}
	for id = 11, 14 do
		table.insert(list, Sim.addPlayer(id, "Joueur" .. id))
	end
	Sim.run(2)
	local Data = Sim.module("DataManager")
	send(list[1], "Create", "FC Azur", "AZR", "TVAL")
	for _, index in { 1, 3 } do
		Data.update(list[index], function(d)
			d.ClubLicences = 1
		end)
	end
	send(list[1], "Create", "FC Merde", "AZR", "TVAL")
	send(list[1], "Create", "FC Azur", "AZR", "TVAL")
	send(list[3], "Create", "fc azur", "ROC", "TROC")
	send(list[3], "Create", "Rocheval United", "ROC", "TROC")
	print("licences restantes", Data.getData(list[1]).ClubLicences, Data.getData(list[3]).ClubLicences)
	send(list[1], "Invite", "Joueur12")
	send(list[2], "Accept", "nimporte")
	send(list[2], "Accept", replies[list[2]].invites[1].Id)
	print("membres", #replies[list[1]].members, "rôle", replies[list[2]].role)
	send(list[2], "Kick", 11)
	send(list[1], "Ready", "League")
	send(list[2], "Ready", "League")
	send(list[3], "Ready", "League")
	Sim.run(50, nil, function()
		return #Sim.teleports >= 3
	end)
	print("départs", #Sim.teleports, "prêts vus", replies[list[1]].ready and replies[list[1]].ready.count)
	local key, config = next(Sim.memory["H:URF_ServerConfig"])
	print("serveur", key, config.value.mode, #config.value.teams.Home, #config.value.teams.Away)
	for _, player in list do
		Sim.removePlayer(player)
	end
	Sim.run(3)
	local memory = {}
	for name, map in Sim.memory do
		memory[name] = {}
		for k, entry in map do
			memory[name][k] = { value = entry.value, sort = entry.sort, left = entry.expires - Sim.now }
		end
	end
	fs.writeFile(file, serde.encode("json", { stores = Sim.stores, memory = memory, server = key }))
else
	local saved = serde.decode("json", fs.readFile(file))
	for name, data in saved.stores do
		Sim.stores[name] = data
	end
	for name, map in saved.memory do
		Sim.memory[name] = {}
		for k, entry in map do
			Sim.memory[name][k] = { value = entry.value, sort = entry.sort, expires = Sim.now + entry.left }
		end
	end
	Sim.start({ studio = false, privateServerId = saved.server })
	Sim.run(1)
	Sim.field = Sim.module("Config").Field
	local list = {}
	for id = 11, 13 do
		table.insert(list, Sim.addPlayer(id, "Joueur" .. id))
	end
	local state = Sim.services.ReplicatedStorage.MatchState
	local BallManager, TeamManager = Sim.module("BallManager"), Sim.module("TeamManager")
	local V3 = Sim.rbx.Vector3
	local quit = args[3] == "quit"
	Sim.run(520, function()
		for _, player in list do
			local team = player.Parent and TeamManager.getTeamKey(player)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if team and root and state:GetAttribute("State") == "Playing" then
				local dir = team == "Home" and 1 or -1
				if BallManager.getOwner() == player then
					local offset = V3.new(110 * dir, 3, 0) - root.Position
					player.Character.Humanoid:Move(offset.Unit)
					if offset.Magnitude < 50 then
						BallManager.kick(player, "Shot", 0.7, offset.Unit, 0)
					end
				else
					local offset = BallManager.getBall().Position - root.Position
					player.Character.Humanoid:Move(offset.Magnitude > 3 and offset.Unit or V3.zero)
				end
			end
		end
	end, function()
		return #Sim.teleports >= 1
	end)
	print(
		state:GetAttribute("HomeName"),
		state:GetAttribute("ScoreHome"),
		state:GetAttribute("ScoreAway"),
		state:GetAttribute("AwayName"),
		"retours",
		#Sim.teleports
	)
	for key, club in Sim.stores["DS:URF_Clubs_v1"] do
		if club.Name then
			print(
				club.Name,
				"D" .. club.Division,
				club.Points .. " pts",
				club.Played .. " joué",
				club.LastMatch and club.LastMatch.Message
			)
		end
	end
	local data = Sim.module("DataManager").getData(list[1])
	print(
		"crédits",
		data.Credits,
		"points du pass",
		data.Pass.Points,
		"missions",
		table.concat(data.Missions.Progress, "/")
	)
end
for _, line in Sim.problems() do
	print(line)
end
