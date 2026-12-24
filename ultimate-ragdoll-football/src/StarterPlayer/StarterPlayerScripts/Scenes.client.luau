--[[
	Scenes (LocalScript) — StarterPlayer/StarterPlayerScripts/Scenes
	Montre les scènes à caméra verrouillée annoncées par le serveur (SceneDefinitions) : bandes noires, titre, éclat,
	bouton PASSER. L'écran de match et les boutons tactiles disparaissent pendant la scène, puis reviennent.
	100 % visuel. Ouvrir le menu coupe la scène chez ce joueur, sans l'arrêter pour les autres.
]]

local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Actors = require(Modules:WaitForChild("Actors"))
local Config = require(Modules:WaitForChild("Config"))
local ElementFX = require(Modules:WaitForChild("ElementFX"))
local Fireworks = require(Modules:WaitForChild("Fireworks"))
local MatchCamera = require(Modules:WaitForChild("MatchCamera"))
local NationData = require(Modules:WaitForChild("NationData"))
local Remotes = require(Modules:WaitForChild("Remotes"))
local SceneDefinitions = require(Modules:WaitForChild("SceneDefinitions"))
local SlowShot = require(Modules:WaitForChild("SlowShot"))
local SoundKit = require(Modules:WaitForChild("SoundKit"))
local TeamIdentity = require(Modules:WaitForChild("TeamIdentity"))
local Tunnel = require(Modules:WaitForChild("Tunnel"))
local UIKit = require(Modules:WaitForChild("UIKit"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local ball = workspace:WaitForChild("Football"):WaitForChild("Ball")

local GOLD, WHITE = UIKit.Colors.Gold, UIKit.Colors.White

---------------------------------------------------------------- Image

local gui = UIKit.create("ScreenGui", {
	Name = "URF_Scenes",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 40,
	Enabled = false,
	Parent = playerGui,
})
local function bar(y)
	return UIKit.create("Frame", {
		Name = y == 0 and "TopBar" or "BottomBar",
		AnchorPoint = Vector2.new(0, y),
		Position = UDim2.fromScale(0, y),
		Size = UDim2.fromScale(1, 0),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		Parent = gui,
	})
end
local bars = { bar(0), bar(1) }

local function text(name, y, height, color)
	local label = UIKit.create("TextLabel", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, y),
		Size = UDim2.fromScale(0.86, height),
		BackgroundTransparency = 1,
		TextScaled = true,
		TextColor3 = color,
		TextTransparency = 1,
		Text = "",
		Parent = gui,
	})
	label.FontFace = UIKit.TitleFont
	UIKit.create("UIStroke", { Thickness = 3, Color = UIKit.Colors.Dark, Transparency = 1, Parent = label })
	return label
end
local title = text("Title", 0.73, 0.11, WHITE)
local subtitle = text("Subtitle", 0.82, 0.05, GOLD)

local flash = UIKit.create("Frame", {
	Name = "Flash",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = WHITE,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 5,
	Parent = gui,
})
local skipButton = UIKit.create("TextButton", {
	Name = "Skip",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -20, 0, 48),
	Size = UDim2.fromOffset(170, 44),
	BackgroundColor3 = UIKit.Colors.Card,
	BackgroundTransparency = 0.15,
	AutoButtonColor = true,
	TextColor3 = WHITE,
	TextSize = 18,
	Font = Enum.Font.GothamBold,
	Text = "PASSER",
	ZIndex = 6,
	Parent = gui,
}, { UIKit.create("UICorner", { CornerRadius = UDim.new(0, 8) }) })

local function tween(instance, seconds, goals)
	TweenService:Create(instance, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goals):Play()
end
local function show(label, value, seconds)
	local visible = value ~= nil and value ~= ""
	if visible then
		label.Text = value
	end
	tween(label, seconds, { TextTransparency = visible and 0 or 1 })
	tween(label.UIStroke, seconds, { Transparency = visible and 0.25 or 1 })
end
local function blink(from)
	flash.BackgroundTransparency = from
	tween(flash, 0.35, { BackgroundTransparency = 1 })
end

---------------------------------------------------------------- Scène en cours

local scene = nil -- { name, start, ctx, texts, index, cleanups, followed }
local slow = nil -- prêt pour le ralenti : { shooterId, keeperId, dir }
local hiddenGuis = {}

local function hideInterface()
	for _, other in playerGui:GetChildren() do
		if other:IsA("ScreenGui") and other ~= gui and other.Enabled then
			other.Enabled = false
			table.insert(hiddenGuis, other)
		end
	end
end
local function showInterface()
	for _, other in hiddenGuis do
		if other.Parent then
			other.Enabled = true
		end
	end
	table.clear(hiddenGuis)
end

local function stopStage(running)
	for _, cleanup in running.cleanups do
		cleanup()
	end
	table.clear(running.cleanups)
end

local function stopScene()
	local old = scene
	scene = nil
	if old then
		stopStage(old)
	end
	SlowShot.stop()
	Tunnel.stop()
	showInterface()
	player:SetAttribute("Scene", nil)
	gui.Enabled = false
	flash.BackgroundTransparency = 1
	for _, label in { title, subtitle } do
		label.TextTransparency = 1
		label.UIStroke.Transparency = 1
	end
end

local function rootOf(userId)
	local actor = Actors.byUserId(userId)
	local character = actor and actor.Character
	return character and character:FindFirstChild("HumanoidRootPart"), character
end

local function squads()
	local lists = { Home = {}, Away = {} }
	for _, actor in Actors.getAll() do
		local list = lists[Actors.teamKey(actor)]
		if list and actor.Character then
			-- Le joueur local ouvre la marche de son équipe, le gardien la ferme
			local rank = actor == player and 0 or actor:GetAttribute("Role") == "Goalkeeper" and 2 or 1
			table.insert(list, { character = actor.Character, rank = rank })
		end
	end
	for _, list in lists do
		table.sort(list, function(a, b)
			return a.rank < b.rank
		end)
		for index, entry in list do
			list[index] = entry.character
		end
	end
	-- Appareils modestes : trois joueurs par file suffisent, on ne voit pas les suivants de près
	if Fireworks.quality() == 1 then
		for _, list in lists do
			for index = #list, 4, -1 do
				table.remove(list, index)
			end
		end
	end
	return lists
end

-- Ce qui accompagne un plan : décor, flammes, éclairs, feux d'artifice
local STAGES = {}
function STAGES.Tunnel() end
function STAGES.Stadium(running)
	blink(0)
	Tunnel.stop()
	Fireworks.show(running.homeColor, 8)
	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			Fireworks.fountain(running.ctx.center + Vector3.new(x * 16, 0, z * 16), 5)
		end
	end
	SoundKit.play("CrowdCheer")
end
local function element(running, key, name)
	table.insert(running.cleanups, ElementFX.attach(running[key .. "Root"], name, Fireworks.quality()))
end
function STAGES.Home(running)
	element(running, "home", "Lightning")
	ElementFX.strike(running.homeRoot.Position)
	SoundKit.play("Thunder", nil, 0.7)
end
function STAGES.Away(running)
	element(running, "away", "Fire")
	SoundKit.play("Special")
end
function STAGES.FaceOff(running)
	stopStage(running)
	element(running, "home", "Lightning")
	element(running, "away", "Fire")
	SoundKit.play("Tension")
end

local function begin(name, ctx, texts, extra)
	stopScene()
	scene = extra or {}
	scene.name, scene.ctx, scene.texts = name, ctx, texts or {}
	scene.start, scene.index, scene.cleanups = os.clock(), 0, {}
	workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
end

-- Scène plein écran : bandes noires, sans l'écran de match
local function openCinema()
	hideInterface()
	player:SetAttribute("Scene", scene.name)
	for _, item in bars do
		item.Size = UDim2.fromScale(1, 0)
		tween(item, 0.25, { Size = UDim2.fromScale(1, 0.09) })
	end
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	skipButton.Text = touch and "PASSER" or "PASSER  [Entrée]"
	skipButton.Visible = true
	gui.Enabled = true
end

local START = {}

function START.Intro(payload)
	local homeRoot, awayRoot = rootOf(payload.homeId), rootOf(payload.awayId)
	if not homeRoot or not awayRoot then
		return
	end
	local home, away = TeamIdentity.get("Home"), TeamIdentity.get("Away")
	local center = Config.Field.Center
	local ctx = {
		tunnel = Tunnel.origin(),
		file = Tunnel.file,
		center = center,
		home = homeRoot.Position,
		away = awayRoot.Position,
	}
	begin("Intro", ctx, {
		title = NationData.upper(tostring(payload.stadium or "")),
		home = NationData.upper(tostring(payload.homeName or "")),
		homeTeam = home.Name,
		away = NationData.upper(tostring(payload.awayName or "")),
		awayTeam = away.Name,
		versus = home.Name .. "  -  " .. away.Name,
	}, {
		homeRoot = homeRoot,
		awayRoot = awayRoot,
		homeColor = home.Color,
		roots = { home = homeRoot, away = awayRoot },
	})
	local lists = squads()
	Tunnel.start(lists.Home, lists.Away, home.Color, away.Color)
	openCinema()
end

local function penaltyContext(payload)
	local shooter, keeper = rootOf(payload.shooterId), rootOf(payload.keeperId)
	if not shooter then
		return nil
	end
	local dir = Config.Teams[payload.team].AttackDirection
	local goal = Config.Field.Center + Vector3.new(dir * Config.Field.Length / 2, 0, 0)
	return {
		shooter = shooter.Position,
		keeper = keeper and keeper.Position or goal + Vector3.new(-dir * 1.5, 3, 0),
		ball = ball.Position,
		dir = dir,
	}, { roots = { shooter = shooter, keeper = keeper, ball = ball } }
end

function START.Penalty(payload)
	local ctx, extra = penaltyContext(payload)
	if ctx then
		begin("Penalty", ctx, { title = payload.label }, extra)
		openCinema()
		skipButton.Visible = false -- la mise en place dure de toute façon ce temps-là
	end
end

function START.LastShot(payload)
	local ctx, extra = penaltyContext(payload)
	if ctx then
		begin("LastShot", ctx, { title = "DERNIER TIR" }, extra)
		openCinema()
	end
end

function START.Winner(payload)
	local center = Config.Field.Center + Vector3.new(0, 3, 0)
	local team = TeamIdentity.get(payload.team)
	begin("Winner", { target = center, front = Vector3.new(0, 0, -1) }, {})
	-- Le bandeau du score reste lisible : pas de bandes noires ici
	Fireworks.confetti(center, { team.Color, WHITE, GOLD }, 4)
	for x = -1, 1, 2 do
		Fireworks.fountain(center + Vector3.new(x * 11, -3, 4), 4.4)
	end
end

local function startGoal(payload)
	local root = not payload.ownGoal and payload.scorerId and rootOf(payload.scorerId)
	if root then
		local front = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		front = front.Magnitude > 0.1 and front.Unit or Vector3.xAxis
		begin("Goal", { target = root.Position, front = front }, {}, { followed = root })
	end
end

local function watching()
	return player:GetAttribute("InGame") == true and player:GetAttribute("MenuOpen") ~= true
end

Remotes.MatchNotify.OnClientEvent:Connect(function(eventName, payload)
	if typeof(payload) ~= "table" then
		return
	end
	if eventName == "Scene" then
		slow = nil
		if watching() and START[payload.name] then
			START[payload.name](payload)
		end
	elseif eventName == "SceneEnd" then
		stopScene()
	elseif eventName == "SlowShotReady" then
		slow = payload
	elseif eventName == "Goal" then
		slow = nil
		-- Le ballon au fond des filets d'abord, le buteur ensuite
		task.wait(0.45)
		if watching() and not scene and ReplicatedStorage.MatchState:GetAttribute("State") == "Goal" then
			startGoal(payload)
		end
	elseif eventName == "PenaltyResult" then
		slow = nil
	end
end)

-- Le tireur du dernier tir vient de frapper : ralenti
ball:GetAttributeChangedSignal("Kick"):Connect(function()
	local armed = slow
	local kicker = string.match(ball:GetAttribute("Kick") or "", "^%d+;(%-?%d+);")
	if not armed or tonumber(kicker) ~= armed.shooterId then
		return
	end
	slow = nil
	if not watching() or armed.keeperId == player.UserId then
		return
	end
	local _, shooter = rootOf(armed.shooterId)
	local _, keeper = rootOf(armed.keeperId)
	if shooter then
		local dir = Config.Teams[armed.team].AttackDirection
		local goal = Config.Field.Center + Vector3.new(dir * Config.Field.Length / 2, 0, 0)
		begin("SlowShot", {}, {})
		openCinema()
		skipButton.Visible = false
		SlowShot.start(ball, { shooter, keeper }, goal, dir)
	end
end)

---------------------------------------------------------------- Passer

local function skip()
	if scene and skipButton.Visible and gui.Enabled then
		Remotes.SkipScene:FireServer()
		skipButton.Text = "EN ATTENTE…"
	end
end
skipButton.Activated:Connect(skip)
UserInputService.InputBegan:Connect(function(input)
	if
		(input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.ButtonA) and not GuiService.MenuIsOpen
	then
		skip()
	end
end)

for _, name in { "InGame", "MenuOpen" } do
	player:GetAttributeChangedSignal(name):Connect(function()
		if scene and not watching() then
			stopScene()
		end
	end)
end

---------------------------------------------------------------- Caméra

local function look(position, target, fov)
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(position, target)
	camera.Focus = CFrame.new(target)
	camera.FieldOfView = fov
end

-- Après la caméra du match : pendant une scène, c'est celle-ci qui décide
RunService:BindToRenderStep("URF_Scenes", Enum.RenderPriority.Camera.Value + 5, function()
	if not scene then
		return
	end
	local elapsed = os.clock() - scene.start
	if scene.name == "SlowShot" then
		local position, target, fov = SlowShot.step()
		if not position or elapsed > 12 then
			stopScene()
		else
			look(position, target, fov)
		end
		return
	end
	-- But et victoire s'arrêtent seuls ; les autres attendent le serveur, avec une marge si le message se perd
	local extra = elapsed - SceneDefinitions.duration(scene.name)
	if extra > ((scene.name == "Goal" or scene.name == "Winner") and 0 or 3) then
		stopScene()
		return
	end
	if scene.followed then
		if not scene.followed.Parent then
			stopScene()
			return
		end
		scene.ctx.target = scene.followed.Position
	end
	if scene.roots then
		-- Relues à chaque image : la mise en place peut arriver un instant après l'annonce de la scène
		for key, root in scene.roots do
			if root.Parent then
				scene.ctx[key] = root.Position
			end
		end
	end
	local shot, t, index = SceneDefinitions.at(scene.name, elapsed)
	if index ~= scene.index then
		scene.index = index
		show(title, scene.texts[shot.text], 0.18)
		show(subtitle, scene.texts[shot.sub], 0.18)
		if shot.flash == "start" then
			blink(0.25)
		end
		if shot.stage then
			STAGES[shot.stage](scene)
		end
	end
	if shot.stage == "Tunnel" then
		Tunnel.update(elapsed)
	end
	if shot.flash == true then
		flash.BackgroundTransparency = 1 - math.clamp((t - 0.6) / 0.4, 0, 1) ^ 2
	end
	local position, target, fov = shot.view(scene.ctx, t)
	if scene.followed then
		position = MatchCamera.unblocked(target, position)
	end
	look(position, target, fov)
end)

-- La texture des flammes est chargée d'avance : pas de carré vide au premier duel
task.spawn(function()
	pcall(function()
		ContentProvider:PreloadAsync({ "rbxasset://textures/particles/fire_main.dds" })
	end)
end)
