--[[
	HUD (LocalScript) — StarterGui/MatchHUD (ScreenGui, ResetOnSpawn = false)/HUD
	Interface de match construite par code :
	  - tableau des scores + chrono (haut)
	  - équipe du joueur + phase de jeu
	  - messages centraux (compte à rebours, attente)
	  - bannière BUT ! / FIN DU MATCH
	  - jauge d'endurance (bas). Touches, tir et énergie : ControlsUI
	Tout est en lecture seule : les valeurs viennent de ReplicatedStorage.MatchState
	(attributs écrits par le serveur) et des attributs du joueur.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Config = require(Modules:WaitForChild("Config"))
local Remotes = require(Modules:WaitForChild("Remotes"))
local NationData = require(Modules:WaitForChild("NationData"))

local player = Players.LocalPlayer
local screenGui = script.Parent
local matchState = ReplicatedStorage:WaitForChild("MatchState")

local DARK = Color3.fromRGB(14, 17, 27)
local WHITE = Color3.fromRGB(255, 255, 255)
local MUTED = Color3.fromRGB(170, 178, 196)
local SoundKit = require(Modules:WaitForChild("SoundKit"))
local TeamIdentity = require(Modules:WaitForChild("TeamIdentity"))
local FlagBuilder = require(Modules:WaitForChild("FlagBuilder"))
local UIKit = require(Modules:WaitForChild("UIKit"))
local SkillDefinitions = require(Modules:WaitForChild("SkillDefinitions"))
local HOME = Config.Teams.Home
local AWAY = Config.Teams.Away

local function create(className, props, children)
	local instance = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			instance[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	instance.Parent = props.Parent
	return instance
end

local function corner(radius)
	return create("UICorner", { CornerRadius = UDim.new(0, radius) })
end

local function label(props)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or Enum.Font.GothamBlack
	props.TextColor3 = props.TextColor3 or WHITE
	props.TextScaled = true
	return create("TextLabel", props)
end

-- Racine mise à l'échelle selon la taille d'écran (mobile → console 4K)
local root = create("Frame", {
	Name = "Root",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Parent = screenGui,
})
local uiScale = create("UIScale", { Parent = root })
local function updateScale()
	local viewport = workspace.CurrentCamera.ViewportSize
	uiScale.Scale = math.clamp(math.min(viewport.X / 1280, viewport.Y / 720), 0.62, 1.4)
	-- UIScale agrandit aussi ce cadre : taille inverse pour qu'il couvre exactement l'écran
	root.Size = UDim2.fromScale(1 / uiScale.Scale, 1 / uiScale.Scale)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
updateScale()

---------------------------------------------------------------- Tableau des scores
local scoreboard = create("Frame", {
	Name = "Scoreboard",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 14),
	Size = UDim2.fromOffset(620, 54),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.12,
	Parent = root,
}, {
	corner(12),
	create("UIStroke", { Color = Color3.fromRGB(255, 255, 255), Transparency = 0.85, Thickness = 1.5 }),
})

local function teamBlock(team, isHome)
	local x = isHome and 0 or 1
	create("Frame", {
		Name = "ColorBar",
		AnchorPoint = Vector2.new(x, 0),
		Position = UDim2.fromScale(x, 0),
		Size = UDim2.new(0, 8, 1, 0),
		BackgroundColor3 = team.Color,
		BorderSizePixel = 0,
		Parent = scoreboard,
	}, { corner(4) })
	local nameLabel = label({
		Name = "TeamName",
		AnchorPoint = Vector2.new(x, 0.5),
		Position = UDim2.new(x, isHome and 68 or -68, 0.5, 0),
		Size = UDim2.fromOffset(120, 24),
		Text = team.Name,
		TextXAlignment = isHome and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right,
		Parent = scoreboard,
	})
	-- Nation du match : drapeau et nom, mis à jour au tirage
	local teamKey = isHome and "Home" or "Away"
	local flag
	local function refreshNation()
		local identity = TeamIdentity.get(teamKey)
		nameLabel.Text = identity.Name
		if flag then
			flag:Destroy()
			flag = nil
		end
		if identity.NationId then
			flag = FlagBuilder.create(identity.NationId, {
				AnchorPoint = Vector2.new(x, 0.5),
				Position = UDim2.new(x, isHome and 18 or -18, 0.5, 0),
				Size = UDim2.fromOffset(42, 28),
				Parent = scoreboard,
			})
		end
	end
	matchState:GetAttributeChangedSignal(teamKey .. "Nation"):Connect(refreshNation)
	refreshNation()
	return label({
		Name = "Score",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, isHome and -95 or 95, 0.5, 0),
		Size = UDim2.fromOffset(46, 38),
		Text = "0",
		Parent = scoreboard,
	})
end
local homeScore = teamBlock(HOME, true)
local awayScore = teamBlock(AWAY, false)

local timerBox = create("Frame", {
	Name = "TimerBox",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(104, 40),
	BackgroundColor3 = Color3.fromRGB(255, 255, 255),
	BackgroundTransparency = 0.92,
	Parent = scoreboard,
}, { corner(8) })
local timerLabel = label({
	Name = "Timer",
	Size = UDim2.new(1, -12, 1, -10),
	Position = UDim2.fromOffset(6, 5),
	Font = Enum.Font.GothamBold,
	Text = "4:00",
	Parent = timerBox,
})

local phaseLabel = label({
	Name = "Phase",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 74),
	Size = UDim2.fromOffset(560, 18),
	Font = Enum.Font.GothamBold,
	TextColor3 = MUTED,
	Text = "",
	Parent = root,
})

local myTeamLabel = label({
	Name = "MyTeam",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 94),
	Size = UDim2.fromOffset(300, 16),
	Font = Enum.Font.GothamBold,
	Text = "",
	Parent = root,
})

---------------------------------------------------------------- Message central
local centerMessage = label({
	Name = "CenterMessage",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.32),
	Size = UDim2.fromOffset(700, 90),
	Text = "",
	Visible = false,
	Parent = root,
})
create("UIStroke", { Thickness = 3, Color = DARK, Transparency = 0.2, Parent = centerMessage })
local centerScale = create("UIScale", { Parent = centerMessage })

---------------------------------------------------------------- Bannière (BUT / FIN)
local banner = create("Frame", {
	Name = "Banner",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.42),
	Size = UDim2.new(1.2, 0, 0, 150),
	BackgroundColor3 = WHITE,
	BorderSizePixel = 0,
	Visible = false,
	Parent = root,
})
local bannerGradient = create("UIGradient", {
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.15),
		NumberSequenceKeypoint.new(0.75, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	}),
	Parent = banner,
})
local bannerTitle = label({
	Name = "Title",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 12),
	Size = UDim2.fromOffset(700, 86),
	Text = "",
	Parent = banner,
})
create("UIStroke", { Thickness = 3, Color = DARK, Transparency = 0.3, Parent = bannerTitle })
local bannerSubtitle = label({
	Name = "Subtitle",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 102),
	Size = UDim2.fromOffset(700, 30),
	Font = Enum.Font.GothamBold,
	Text = "",
	Parent = banner,
})

---------------------------------------------------------------- Jauges (bas)
local function gauge(name, yOffset, height, titleText)
	local frame = create("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, yOffset),
		Size = UDim2.fromOffset(280, height),
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.25,
		Parent = root,
	}, { corner(height // 2) })
	local fill = create("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Parent = frame,
	}, { corner(height // 2) })
	label({
		Name = "Title",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, -3),
		Size = UDim2.fromOffset(200, 13),
		Font = Enum.Font.GothamBold,
		TextColor3 = MUTED,
		Text = titleText,
		Parent = frame,
	})
	return frame, fill
end

local _, staminaFill = gauge("Stamina", -28, 10, "ENDURANCE")
staminaFill.BackgroundColor3 = Color3.fromRGB(80, 220, 140)

---------------------------------------------------------------- Geste spécial et poste de gardien
local specialFrame, specialFill = gauge("Special", -28, 24, "GESTE SPÉCIAL")
specialFrame.Position = UDim2.new(0.5, 270, 1, -22)
specialFrame.Size = UDim2.fromOffset(220, 24)
local specialLabel = label({
	Size = UDim2.new(1, -16, 1, -8),
	Position = UDim2.fromOffset(8, 4),
	Font = Enum.Font.GothamBold,
	Text = "",
	ZIndex = 2,
	Parent = specialFrame,
})
create("UIStroke", { Thickness = 1.5, Color = DARK, Transparency = 0.3, Parent = specialLabel })

local keeperButton = create("TextButton", {
	Name = "KeeperButton",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, -245, 1, -20),
	Size = UDim2.fromOffset(170, 26),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.25,
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	TextColor3 = WHITE,
	Text = "",
	Parent = root,
}, { corner(8) })
keeperButton.Activated:Connect(function()
	local isKeeper = player:GetAttribute("Role") == "Goalkeeper"
	Remotes.RequestRole:FireServer(isKeeper and "Field" or "Goalkeeper")
end)

local function refreshSpecial()
	local special = SkillDefinitions.Specials[player:GetAttribute("SpecialId")]
	local onField = player.Team ~= nil
	specialFrame.Visible = special ~= nil and onField
	keeperButton.Visible = onField
	keeperButton.Text = player:GetAttribute("Role") == "Goalkeeper" and "QUITTER LE BUT" or "DEVENIR GARDIEN"
	if not special then
		return
	end
	local remaining = (player:GetAttribute("SpecialReadyAt") or 0) - workspace:GetServerTimeNow()
	local progress = math.clamp(1 - remaining / SkillDefinitions.SpecialCooldown, 0, 1)
	specialFill.Size = UDim2.fromScale(progress, 1)
	specialFill.BackgroundColor3 = Color3.fromRGB(special.color[1], special.color[2], special.color[3])
	local readyText = UserInputService.KeyboardEnabled
			and special.name .. "  [maintenir " .. UIKit.keyName(Enum.KeyCode.Q) .. "]"
		or special.name .. "  [maintenir DRIBBLE]"
	specialLabel.Text = remaining <= 0 and readyText or string.format("%s  %d s", special.name, math.ceil(remaining))
end
task.spawn(function()
	while true do
		refreshSpecial()
		task.wait(0.2)
	end
end)

---------------------------------------------------------------- Mises à jour
local PHASE_TEXT = {
	Waiting = "ÉCHAUFFEMENT",
	Kickoff = "COUP D'ENVOI",
	Playing = "EN JEU",
	Overtime = "PROLONGATION · BUT EN OR",
	Goal = "BUT",
	FullTime = "FIN DU MATCH",
	Penalty = "TIRS AU BUT",
	Training = "ENTRAÎNEMENT · DRIBBLE = ballon · T = réglages",
	FreePlay = "PARCOURS · DRIBBLE = ballon · T = réglages",
	Foul = "FAUTE",
	FreeKick = "COUP FRANC",
	GoalKick = "SORTIE DE BUT",
	PenaltyKick = "PENALTY",
}
local FREE_STATES = { Training = true, FreePlay = true }

local function formatTime(seconds)
	seconds = math.max(0, seconds or 0)
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function pop(target, scaleObject)
	scaleObject.Scale = 1.6
	TweenService
		:Create(scaleObject, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	return target
end

local function refreshScore()
	homeScore.Text = tostring(matchState:GetAttribute("ScoreHome") or 0)
	awayScore.Text = tostring(matchState:GetAttribute("ScoreAway") or 0)
end

local function refreshTimer()
	local t = matchState:GetAttribute("TimeLeft") or 0
	local state = matchState:GetAttribute("State")
	if FREE_STATES[state] then
		timerLabel.Text = "LIBRE"
		timerLabel.TextColor3 = WHITE
		return
	end
	timerLabel.Text = state == "Penalty" and (tostring(t) .. " s") or formatTime(t)
	local urgent = (state == "Playing" and t <= 30) or state == "Overtime" or (state == "Penalty" and t <= 3)
	timerLabel.TextColor3 = urgent and Color3.fromRGB(255, 90, 70) or WHITE
end

local function refreshPhase()
	local state = matchState:GetAttribute("State")
	local phase = PHASE_TEXT[state] or ""
	if state == "Penalty" then
		local penaltyScore = string.format(
			"  ·  %d - %d",
			matchState:GetAttribute("PenaltyHome") or 0,
			matchState:GetAttribute("PenaltyAway") or 0
		)
		phase ..= penaltyScore
	end
	local modeName = matchState:GetAttribute("ModeName")
	phaseLabel.Text = modeName and (NationData.upper(modeName) .. "  ·  " .. phase) or phase
	refreshTimer()
end

local function refreshMessage()
	local message = matchState:GetAttribute("Message") or ""
	centerMessage.Visible = message ~= ""
	if message ~= "" then
		centerMessage.Text = message
		-- Les chiffres du compte à rebours et "GO !" "poppent" ; les messages longs restent calmes
		if #message <= 4 then
			centerMessage.Size = UDim2.fromOffset(700, 120)
			pop(centerMessage, centerScale)
		else
			centerMessage.Size = UDim2.fromOffset(700, 40)
			centerScale.Scale = 1
		end
	end
end

local function refreshMyTeam()
	local team = player.Team
	local teamKey = team and team:GetAttribute("TeamKey")
	local role = player:GetAttribute("Role")
	if role == "Referee" then
		myTeamLabel.Text = "TU ES L'ARBITRE"
		myTeamLabel.TextColor3 = Color3.fromRGB(255, 220, 90)
	elseif teamKey then
		local cfg = TeamIdentity.get(teamKey)
		local direction = cfg.AttackDirection == 1 and "→" or "←"
		local post = role == "Goalkeeper" and "  ·  GARDIEN" or ""
		myTeamLabel.Text = string.format("TU JOUES POUR %s %s%s", cfg.Name, direction, post)
		myTeamLabel.TextColor3 = cfg.Color
	else
		myTeamLabel.Text = ""
	end
end

local function refreshStamina()
	local stamina = player:GetAttribute("Stamina") or Config.Movement.MaxStamina
	local ratio = math.clamp(stamina / Config.Movement.MaxStamina, 0, 1)
	TweenService:Create(staminaFill, TweenInfo.new(0.12), { Size = UDim2.fromScale(ratio, 1) }):Play()
	staminaFill.BackgroundColor3 = ratio < 0.2 and Color3.fromRGB(255, 90, 70) or Color3.fromRGB(80, 220, 140)
end

---------------------------------------------------------------- Annonces d'action (TÊTE, VOLÉE, TACLE, ARRÊT)
local toast = label({
	Name = "ActionToast",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.22),
	Size = UDim2.fromOffset(600, 44),
	Text = "",
	Visible = false,
	Parent = root,
})
create("UIStroke", { Thickness = 2.5, Color = DARK, Transparency = 0.2, Parent = toast })
local toastScale = create("UIScale", { Parent = toast })
local toastToken = 0

local function showToast(text, color)
	toastToken += 1
	local token = toastToken
	toast.Text = text
	toast.TextColor3 = color or WHITE
	toast.TextTransparency = 0
	toast.Visible = true
	pop(toast, toastScale)
	task.delay(1.3, function()
		if token ~= toastToken then
			return
		end
		local fade = TweenService:Create(toast, TweenInfo.new(0.3), { TextTransparency = 1 })
		fade:Play()
		fade.Completed:Once(function()
			if token == toastToken then
				toast.Visible = false
			end
		end)
	end)
end

local ACTION_TEXT = {
	Header = { "TÊTE !", Color3.fromRGB(120, 200, 255) },
	Volley = { "REPRISE DE VOLÉE !", Color3.fromRGB(255, 210, 70) },
	Tackle = { "TACLE", Color3.fromRGB(255, 140, 70) },
	Save = { "ARRÊT", Color3.fromRGB(110, 235, 150) },
}

local GOAL_HOW = {
	Header = "de la tête",
	Bicycle = "d'un SUPER RETOURNÉ",
	Volley = "en reprise de volée",
	Tackle = "sur un tacle",
	Save = "sur un plongeon",
	Dive = "en plongeon",
}

local bannerToken = 0
local function showBanner(title, subtitle, color, duration)
	bannerToken += 1
	local token = bannerToken
	banner.BackgroundColor3 = color
	bannerTitle.Text = title
	bannerSubtitle.Text = subtitle or ""
	banner.Visible = true
	banner.Position = UDim2.fromScale(-0.7, 0.42)
	bannerGradient.Offset = Vector2.zero
	TweenService:Create(
		banner,
		TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		{ Position = UDim2.fromScale(0.5, 0.42) }
	):Play()
	task.delay(duration, function()
		if token ~= bannerToken then
			return
		end
		local out = TweenService:Create(
			banner,
			TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.In),
			{ Position = UDim2.fromScale(1.7, 0.42) }
		)
		out:Play()
		out.Completed:Once(function()
			if token == bannerToken then
				banner.Visible = false
			end
		end)
	end)
end

Remotes.MatchNotify.OnClientEvent:Connect(function(eventName, payload)
	if typeof(payload) ~= "table" then
		return
	end
	if eventName == "Foul" then
		local titles = { Offside = "HORS-JEU !" }
		local title = payload.restart == "Penalty" and "PENALTY !" or titles[payload.foul] or "FAUTE !"
		local cardText = payload.card == "Yellow" and "  ·  🟨 CARTON JAUNE"
			or payload.card == "Red" and "  ·  🟥 CARTON ROUGE — EXCLU"
			or ""
		local team = TeamIdentity.get(payload.team)
		local restart = payload.restart == "Penalty" and "Penalty" or "Coup franc"
		local subtitle = string.format(
			"%s — %s%s  ·  %s %s%s",
			tostring(payload.name or ""),
			tostring(payload.offender or "?"),
			cardText,
			restart,
			team and team.Name or "",
			payload.byReferee and "  (arbitre)" or ""
		)
		local color = payload.card == "Red" and Color3.fromRGB(200, 40, 40)
			or payload.card == "Yellow" and Color3.fromRGB(220, 180, 30)
			or Color3.fromRGB(90, 96, 120)
		showBanner(title, subtitle, color, 2.4)
		return
	elseif eventName == "ManOfTheMatch" then
		showToast(
			string.format("★ HOMME DU MATCH : %s (%.1f)", tostring(payload.player or "?"), payload.rating or 0),
			Color3.fromRGB(255, 200, 70)
		)
		return
	elseif eventName == "KeeperHolding" then
		showToast(
			string.format("BALLON EN MAIN (%d s) · PASSE = relance · TIR = dégagement", payload.seconds or 6),
			Color3.fromRGB(120, 230, 160)
		)
		return
	elseif eventName == "Keeper" then
		local team = TeamIdentity.get(payload.team)
		showToast(
			"GARDIEN " .. (team and team.Name or "") .. " : " .. tostring(payload.player or ""),
			team and team.Color or WHITE
		)
		return
	elseif eventName == "RoleResult" then
		showToast(tostring(payload.message or ""), WHITE)
		refreshMyTeam()
		return
	elseif eventName == "RefereeAssigned" then
		showToast("ARBITRE : " .. tostring(payload.player or ""), Color3.fromRGB(255, 220, 90))
		return
	elseif eventName == "RefereeLeft" then
		showToast("L'ARBITRE EST PARTI · ARBITRAGE AUTOMATIQUE", Color3.fromRGB(255, 220, 90))
		return
	elseif eventName == "EnergyResult" then
		showToast(tostring(payload.message or ""), payload.ok and Color3.fromRGB(110, 235, 150) or WHITE)
		return
	elseif eventName == "SentOffInfo" then
		showToast("EXCLU (carton rouge) : retour au prochain match", Color3.fromRGB(255, 90, 70))
		return
	end
	if eventName == "Skill" then
		local texts = {
			Dodge = { "TACLE ESQUIVÉ !", Color3.fromRGB(120, 230, 160) },
			Dodged = { "IL T'A DRIBBLÉ !", Color3.fromRGB(255, 150, 90) },
			Steal = { "BALLON RÉCUPÉRÉ !", Color3.fromRGB(120, 230, 160) },
			NeedBall = { "APPROCHE-TOI DU BALLON POUR LE RETOURNÉ", WHITE },
			Special = { tostring(payload.name or "") .. " !", Color3.fromRGB(255, 205, 70) },
		}
		local info = texts[payload.kind]
		if info then
			showToast(info[1], info[2])
		end
		return
	end
	if eventName == "Action" then
		local info = ACTION_TEXT[payload.kind]
		if info then
			local text = info[1]
			if payload.player and (payload.kind == "Tackle" or payload.kind == "Save") then
				text ..= " — " .. tostring(payload.player)
			end
			showToast(text, info[2])
		end
		return
	end
	if eventName == "Goal" then
		local team = TeamIdentity.get(payload.team) or HOME
		local subtitle
		if payload.ownGoal then
			subtitle = string.format("Contre son camp de %s", payload.scorer or "?")
		elseif payload.scorer then
			subtitle = payload.scorer
			if GOAL_HOW[payload.how] then
				subtitle ..= " " .. GOAL_HOW[payload.how]
			end
			if payload.assist then
				subtitle ..= "  •  passe de " .. payload.assist
			end
		end
		showBanner("BUT !", subtitle, team.Color, Config.Match.GoalCelebration - 0.6)
	elseif eventName == "FullTime" then
		local title, color = "MATCH NUL", Color3.fromRGB(120, 128, 150)
		if payload.winner then
			local team = TeamIdentity.get(payload.winner)
			title, color = team.Name .. " GAGNE !", team.Color
		end
		local subtitle = string.format(
			"%s %d - %d %s",
			TeamIdentity.get("Home").Name,
			payload.scoreHome or 0,
			payload.scoreAway or 0,
			TeamIdentity.get("Away").Name
		)
		if payload.penaltyHome then
			subtitle ..= string.format("  (tirs au but %d - %d)", payload.penaltyHome, payload.penaltyAway or 0)
		end
		if payload.forfeit then
			subtitle ..= "  ·  victoire par forfait"
		end
		showBanner(title, subtitle, color, Config.Match.FullTimeDuration - 1)
	elseif eventName == "PenaltySetup" then
		local text = string.format("%s  ·  %s", payload.label or "PENALTY", tostring(payload.shooter or "?"))
		if payload.keeper then
			text ..= "  contre  " .. tostring(payload.keeper)
		end
		local team = TeamIdentity.get(payload.team)
		showToast(text, team and team.Color or WHITE)
	elseif eventName == "PenaltyResult" then
		local labels = {
			Goal = { "BUT !", Color3.fromRGB(110, 235, 150) },
			Save = { "ARRÊT DU GARDIEN !", Color3.fromRGB(120, 200, 255) },
			Miss = { "RATÉ", Color3.fromRGB(255, 120, 90) },
		}
		local info = labels[payload.result] or labels.Miss
		showToast(string.format("%s   %d - %d", info[1], payload.scoreHome or 0, payload.scoreAway or 0), info[2])
	elseif eventName == "FreeGoal" then
		local team = TeamIdentity.get(payload.team)
		showToast(
			"BUT" .. (payload.scorer and (" — " .. tostring(payload.scorer)) or ""),
			team and team.Color or WHITE
		)
	elseif eventName == "Moment" then
		showBanner(
			string.format("%d'  %s", payload.minute or 0, tostring(payload.title)),
			string.format("%s   (%d / %d)", tostring(payload.text), payload.index or 1, payload.total or 1),
			payload.defend and Color3.fromRGB(180, 70, 60) or Color3.fromRGB(40, 110, 200),
			2.2
		)
	elseif eventName == "MomentResult" then
		if payload.result ~= "Goal" and payload.result ~= "Assist" and payload.result ~= "TeamGoal" then
			local color = payload.good and Color3.fromRGB(50, 160, 95) or Color3.fromRGB(110, 118, 140)
			showBanner(tostring(payload.text), string.format("Ta note : %.1f", payload.note or 6), color, 1.6)
		end
	elseif eventName == "CareerMatch" then
		showBanner(
			NationData.upper(tostring(payload.title)),
			payload.bench and "Tu entres en cours de match" or "Tu es titulaire",
			Color3.fromRGB(40, 110, 200),
			2.4
		)
	elseif eventName == "CareerMatchEnd" and typeof(payload.result) == "table" then
		local result = payload.result
		local color = result.Note >= 7 and Color3.fromRGB(50, 160, 95) or Color3.fromRGB(110, 118, 140)
		task.delay(4, function()
			showBanner(string.format("TA NOTE : %.1f", result.Note), tostring(result.Message), color, 5)
		end)
	elseif eventName == "MissionDone" then
		SoundKit.play("LevelUp")
		task.delay(6, function()
			showBanner("MISSION RÉUSSIE", tostring(payload.text), Color3.fromRGB(150, 110, 30), 3)
		end)
	elseif eventName == "ClubMatchEnd" then
		task.delay(3, function()
			local credits = payload.credits or 0
			showBanner(
				NationData.upper(tostring(payload.message)),
				credits > 0 and string.format("Ton club te verse %d pièces", credits)
					or "Résultat enregistré pour ton club",
				credits > 0 and Color3.fromRGB(50, 160, 95) or Color3.fromRGB(110, 118, 140),
				4
			)
		end)
	elseif eventName == "StadiumChanged" then
		showBanner(
			NationData.upper(tostring(payload.stadium or "")),
			"Météo : " .. tostring(payload.weather or ""),
			Color3.fromRGB(40, 120, 90),
			3
		)
	elseif eventName == "ModeChanged" then
		showBanner(NationData.upper(tostring(payload.name or "")), "Nouveau mode", Color3.fromRGB(70, 150, 255), 2.5)
	elseif eventName == "Aborted" then
		showBanner("MATCH INTERROMPU", "Pas assez de joueurs", Color3.fromRGB(120, 128, 150), 3)
	end
end)

matchState:GetAttributeChangedSignal("ScoreHome"):Connect(refreshScore)
matchState:GetAttributeChangedSignal("ScoreAway"):Connect(refreshScore)
matchState:GetAttributeChangedSignal("TimeLeft"):Connect(refreshTimer)
matchState:GetAttributeChangedSignal("State"):Connect(refreshPhase)
matchState:GetAttributeChangedSignal("ModeName"):Connect(refreshPhase)
matchState:GetAttributeChangedSignal("PenaltyHome"):Connect(refreshPhase)
matchState:GetAttributeChangedSignal("PenaltyAway"):Connect(refreshPhase)
matchState:GetAttributeChangedSignal("Message"):Connect(refreshMessage)
player:GetPropertyChangedSignal("Team"):Connect(refreshMyTeam)
matchState:GetAttributeChangedSignal("HomeNation"):Connect(refreshMyTeam)
matchState:GetAttributeChangedSignal("AwayNation"):Connect(refreshMyTeam)
player:GetAttributeChangedSignal("Role"):Connect(refreshMyTeam)
player:GetAttributeChangedSignal("Stamina"):Connect(refreshStamina)

refreshScore()
refreshPhase()
refreshMessage()
refreshMyTeam()
refreshStamina()
