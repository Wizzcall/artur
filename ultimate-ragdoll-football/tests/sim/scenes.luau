--[[
	Scènes à caméra verrouillée : entrée des joueurs, duel, dernier tir et ralenti, but, vainqueurs, PASSER.
	Usage : lune run tests/sim/scenes.luau <partie>   (partie : intro, passer, penaltys)
]]
local Sim = require("./roblox")
local part = (require("@lune/process").args)[1] or "intro"
Sim.start({ studio = true })
if part == "intro" then
	Sim.module("ModeDefinitions").Modes.QuickMatch.duration = 60
end
Sim.run(1)
Sim.field = Sim.module("Config").Field
local player = Sim.addPlayer(-1, "Testeur")
Sim.startClient(player)
Sim.run(3)
local RS, W = Sim.services.ReplicatedStorage, Sim.services.Workspace
local state, remotes = RS.MatchState, RS.RemoteEvents
local camera = W.CurrentCamera
local gui = player.PlayerGui
local failed = 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	print((ok and "  ✓ " or "  ✗ ") .. name, detail or "")
end
local function is(value)
	return function()
		return state:GetAttribute("State") == value
	end
end
local events = {}
Sim.onClientMessage = function(_, name, event, payload)
	if name == "MatchNotify" then
		table.insert(events, { event = event, payload = payload, time = Sim.now })
	end
end
local function count(event, name)
	local n = 0
	for _, item in events do
		if item.event == event and (not name or item.payload.name == name) then
			n += 1
		end
	end
	return n
end
local function finite(cf)
	for _, value in { cf:GetComponents() } do
		if value ~= value or math.abs(value) == math.huge then
			return false
		end
	end
	return true
end

if part ~= "penaltys" then
	remotes.EnterGame:FireServer()
	check("scène d'entrée avant le match", Sim.run(40, nil, is("Intro")))
	Sim.run(0.7)
	check("scène à l'écran", gui.URF_Scenes.Enabled and player:GetAttribute("Scene") == "Intro")
	check("écran de match caché", gui.MatchHUD.Enabled == false)
	local tunnel = W:FindFirstChild("URF_Tunnel")
	local walkers = 0
	for _, item in tunnel and tunnel:GetChildren() or {} do
		walkers += item.Name == "Avatar" and 1 or 0
	end
	check("dix joueurs dans le tunnel", walkers == 10, walkers)
	check("caméra dans le tunnel", camera.CFrame.Position.Y < -100, camera.CFrame.Position)
	local before = player.Character.HumanoidRootPart.Position
	Sim.keys.Up = true
	Sim.run(1)
	Sim.keys.Up = nil
	check("joueurs immobiles", (player.Character.HumanoidRootPart.Position - before).Magnitude < 0.5)
	check("ma place : capitaine face au centre", math.abs(before.X) < 8 and math.abs(before.Z) < 0.5, before)
end

if part == "intro" then
	local start, worst, elements, title = Sim.now, 0, 0, {}
	Sim.run(20, function()
		assert(finite(camera.CFrame), "caméra invalide")
		title[gui.URF_Scenes.Title.Text] = true
		local folder = camera:FindFirstChild("URF_Elements")
		elements = math.max(elements, folder and #folder:GetChildren() or 0)
		if player:GetAttribute("Scene") == "Intro" and not W:FindFirstChild("URF_Tunnel") then
			worst = math.max(worst, camera.CFrame.Position.Magnitude)
		end
	end, is("Kickoff"))
	check("durée de l'entrée", Sim.now - start < 11, string.format("%.1f s", Sim.now - start + 1.7))
	check("caméra dans le stade", worst > 5 and worst < 110, worst)
	check("foudre du duel", elements >= 20, elements)
	check("nom du capitaine", title.TESTEUR == true)
	Sim.run(0.5)
	check("tunnel détruit", W:FindFirstChild("URF_Tunnel") == nil)
	check("écran de match revenu", gui.MatchHUD.Enabled and not gui.URF_Scenes.Enabled)
	check("champ de vision normal", camera.FieldOfView == 70, camera.FieldOfView)
	check("éléments éteints", #camera.URF_Elements:GetChildren() == 0, #camera.URF_Elements:GetChildren())
	check("le match commence", Sim.run(6, nil, is("Playing")))
	Sim.run(0.5)
	local root = player.Character.HumanoidRootPart
	check("caméra derrière le joueur", (camera.CFrame.Position - root.Position).Magnitude < 30)

	-- But : la caméra va sur le buteur. Une faute ou un adversaire peut s'en mêler : quatre essais
	local ball = W.Football.Ball
	local dir = Sim.module("Config").Teams[Sim.module("TeamManager").getTeamKey(player)].AttackDirection
	local shown = false
	for _ = 1, 4 do
		Sim.run(20, nil, is("Playing"))
		Sim.run(1)
		root = player.Character.HumanoidRootPart
		Sim.module("BallManager").reset(root.Position + root.CFrame.LookVector * 2)
		ball.Anchored = false
		Sim.run(0.1)
		remotes.KickBall:FireServer("Shot", 0.5, root.CFrame.LookVector, 0)
		Sim.run(3, function()
			ball.CFrame = Sim.rbx.CFrame.new(dir * (Sim.field.Length / 2 + 3), 4, 0)
		end, is("Goal"))
		Sim.run(1.4)
		local goal = events[#events]
		if goal.event == "Goal" and goal.payload.scorerId and not goal.payload.ownGoal then
			local scorer = player.Character.HumanoidRootPart
			shown = camera.FieldOfView == 50
				and (goal.payload.scorerId ~= -1 or (camera.CFrame.Position - scorer.Position).Magnitude < 14)
			break
		end
	end
	check("but : caméra sur le buteur", shown)
	Sim.run(3)
	check("puis retour au jeu", camera.FieldOfView == 70)
	-- Fin du match
	Sim.run(8, nil, is("Playing"))
	Sim.run(300, function()
		assert(finite(camera.CFrame), "caméra invalide")
	end, is("FullTime"))
	Sim.run(1)
	local tie = true
	for _, item in events do
		tie = tie and not (item.event == "FullTime" and item.payload.winner)
	end
	check("vainqueurs à l'écran", tie or camera:FindFirstChild("URF_Fireworks") ~= nil, tie and "match nul" or "")
	check("scène des vainqueurs", tie or count("Scene", "Winner") == 1)
	local near = 0
	for _, actor in Sim.module("Actors").getAll() do
		local body = actor.Character and actor.Character:FindFirstChild("HumanoidRootPart")
		if body and (body.Position - camera.CFrame.Position).Magnitude < 9 then
			near += 1
		end
	end
	check("personne devant la caméra", tie or near == 0, near)
	Sim.run(3)
	check("bilan du match après les vainqueurs", gui.ReportUI.Root.Visible or gui.ReportUI.Enabled)
	Sim.run(3)
	check("caméra rendue", camera.FieldOfView == 70)
elseif part == "passer" then
	local other = Sim.addPlayer(-2, "Autre")
	Sim.run(1)
	remotes.SkipScene:FireServer()
	Sim.run(0.5)
	check("spectateur au menu : ne bloque pas", state:GetAttribute("State") == "Kickoff", state:GetAttribute("State"))
	Sim.removePlayer(other)
	check("puis le match", Sim.run(8, nil, is("Playing")))
	remotes.SkipScene:FireServer()
	Sim.run(1)
	check("PASSER hors scène : sans effet", state:GetAttribute("State") == "Playing")
else
	-- Séance de tirs au but complète, jouée par les ordinateurs et le joueur (qui laisse passer son tour)
	-- Match très court : égalité, donc tirs au but
	Sim.module("ModeDefinitions").Modes.QuickMatch.duration = 1
	remotes.EnterGame:FireServer()
	local copies = 0
	local slow, hidden, last, frames = 0, false, 0, 0
	Sim.run(260, function()
		assert(finite(camera.CFrame), "caméra invalide")
		if W:FindFirstChild("URF_SlowShot") then
			frames += 1
			local shown = W:FindFirstChild("URF_SlowShot"):FindFirstChild("Avatar")
			copies = math.max(copies, shown and #W.URF_SlowShot:GetChildren() or 0)
			hidden = hidden or player.Character.UpperTorso.LocalTransparencyModifier == 1
		elseif frames > 0 and last > 0 then
			slow += 1
		end
		last = W:FindFirstChild("URF_SlowShot") and 1 or 0
	end, is("FullTime"))
	check("séance terminée", state:GetAttribute("State") == "FullTime", state:GetAttribute("State"))
	print("  scènes", count("Scene", "Penalty"), "derniers tirs", count("Scene", "LastShot"), "ralentis", slow)
	check("chaque tir a sa scène", count("Scene", "Penalty") + count("Scene", "LastShot") == count("PenaltyResult"))
	check("au moins un dernier tir", count("Scene", "LastShot") >= 1)
	check("ralenti montré", slow >= 1, string.format("%.1f s", frames / 30))
	Sim.run(1)
	check("tireur et gardien copiés", copies == 2, copies)
	check("joueurs de nouveau visibles", player.Character.UpperTorso.LocalTransparencyModifier == 0)
	check("copies détruites", W:FindFirstChild("URF_SlowShot") == nil)
end
for _, line in Sim.problems() do
	print(line)
	failed += string.find(line, "ERREUR") and 1 or 0
end
print(failed == 0 and "SCÈNES OK" or failed .. " ÉCHEC(S)")
if failed > 0 then
	require("@lune/process").exit(1)
end
