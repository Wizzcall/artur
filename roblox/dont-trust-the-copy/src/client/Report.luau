-- Le bilan de la partie : niveau, chiffres, récompenses du groupe, et ta tête quand tu as eu peur.
local CaptureService = game:GetService("CaptureService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Creature = require(Shared:WaitForChild("Creature"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Sfx = require(Shared:WaitForChild("Sfx"))
local Levels = require(Shared:WaitForChild("Levels"))
local Faces = require(script.Parent:WaitForChild("Faces"))
local Mutation = require(script.Parent:WaitForChild("Mutation"))

local Report = {}

local Ui = require(script.Parent:WaitForChild("Ui"))

local C = Ui.Color
local INK, GOLD, GREY = C.ink, C.gold, C.grey
local GREEN, RED = Color3.fromRGB(110, 214, 150), Color3.fromRGB(230, 78, 74) -- titres
local PAPER = Color3.fromRGB(236, 232, 222)
local ui
local panel

-- L'avatar bras en l'air, et ce qui se tenait derrière lui. `calm` : il ne l'a jamais su.
local function portrait(view, scare)
	local copy = Faces.get(scare.name)
	if not copy then
		return false
	end
	local calm = scare.kind == "watched"
	local lean = CFrame.Angles(math.rad(158), 0, 0)
	local eyes = Faces.pose(copy, CFrame.new(0, -3, 0), if calm
		then { Neck = CFrame.Angles(0, 0.35, 0) }
		else {
			LeftShoulder = lean, RightShoulder = lean,
			LeftElbow = CFrame.Angles(math.rad(-28), 0, 0), RightElbow = CFrame.Angles(math.rad(-28), 0, 0),
			Neck = CFrame.Angles(0.2, 0, 0.16),
		})
	-- Un WorldModel : c'est lui qui sait afficher un personnage dans une image
	local world = Instance.new("WorldModel")
	world.Parent = view
	copy.Parent = world
	local head = copy:FindFirstChild("Head")
	eyes = if head then head.Position else eyes + Vector3.new(0, 2, 0)
	-- Le visage du monstre juste au-dessus de son épaule
	local rig = Creature.build(scare.look or Mutation.map or "stalker")
	Creature.scale(rig, if calm then 0.72 else 0.95)
	local face = Creature.pose(rig, CFrame.new(), 0, 0, 0.3, -0.3, if calm then 0.15 else 1.1)
	Creature.pose(rig, CFrame.new(eyes + (if calm then Vector3.new(1.6, 1.05, 1.9) else Vector3.new(0.05, 2.35, 1.6)) - face), 0, 0, 0.3, -0.3, if calm then 0.15 else 1.1)
	rig.model.Parent = world
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	camera.CFrame = CFrame.lookAt(eyes + Vector3.new(-0.7, if calm then 0.2 else 0, -8.8), eyes + (if calm then Vector3.new(0.6, 0.1, 0) else Vector3.new(0, 0.9, 0)))
	camera.Parent = view
	view.CurrentCamera = camera
	return true
end

local function polaroid(parent, scare, x, width, tilt)
	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(x, 0.45)
	card.Size = UDim2.fromScale(width, 0.62)
	card.BackgroundColor3 = PAPER
	card.BorderSizePixel = 0
	card.Rotation = tilt
	card.ZIndex = 32
	card.Parent = parent
	local view = Instance.new("ViewportFrame")
	view.Position, view.Size = UDim2.fromScale(0.05, 0.04), UDim2.fromScale(0.9, 0.72)
	view.BackgroundColor3 = Color3.fromRGB(26, 22, 34)
	view.BorderSizePixel = 0
	view.Ambient = Color3.fromRGB(168, 162, 172)
	view.LightColor = Color3.fromRGB(255, 250, 240)
	view.LightDirection = Vector3.new(0.2, -0.3, 1) -- flash de face
	view.ZIndex = 33
	view.Parent = card
	local note = ui.label(card, UDim2.fromScale(0.5, 0.78), UDim2.fromScale(0.92, 0.2), 20)
	note.TextColor3 = INK
	note.ZIndex = 33
	note.Text = ui.t({ k = "scare." .. scare.kind, name = scare.name, night = scare.night, room = if scare.room then { k = scare.room } else nil })
	local ok, shown = pcall(portrait, view, scare)
	if not ok then
		warn("Photo impossible : " .. tostring(shown))
	end
	if not ok or not shown then
		card:Destroy()
		return nil
	end
	return card
end

-- Chaque photo se révèle dans un flash, et le monstre se fait entendre dessus
local function reveal(card, scare, wait)
	task.delay(wait, function()
		if not card.Parent then
			return
		end
		Sfx.play(Sounds.Camera, 1.4, nil, 1)
		if scare.kind == "watched" then
			Sfx.play(Sounds.Haunt.breath, 1.6, nil, 0.8)
			Sfx.play(Sounds.Monster.voice, 1.2, nil, 0.8)
		else
			Mutation.cry(0.8, scare.cry)
		end
		local flash = Instance.new("Frame")
		flash.Size = UDim2.fromScale(1, 1)
		flash.BackgroundColor3, flash.BorderSizePixel, flash.ZIndex = Color3.new(1, 1, 1), 0, 34
		flash.Parent = card
		TweenService:Create(flash, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	end)
end

function Report.start(tools)
	ui = tools
end

function Report.close()
	if panel then
		panel:Destroy()
		panel = nil
	end
end

local function share(button)
	if RunService:IsStudio() then
		ui.toast("report.studio", 5) -- la fenêtre de partage n'existe que dans l'appli Roblox
		return
	end
	button.Visible = false -- le bouton ne doit pas être sur la photo
	task.wait(0.1)
	local ok, message = pcall(function()
		CaptureService:CaptureScreenshot(function(contentId)
			button.Visible = true
			pcall(function()
				-- Le lien d'invitation au jeu part avec l'image
				CaptureService:PromptShareCapture(Content.fromUri(contentId), "scare", function() end, function() end)
			end)
		end)
	end)
	if not ok then
		warn("Capture impossible : " .. tostring(message))
		ui.toast("report.failed", 4)
	end
	task.wait(2)
	button.Visible = true
end

-- data = { won, coins, before, after, stats, awards, scares }
function Report.show(data)
	Report.close()
	local t = ui.t
	panel = Ui.panel(ui.gui, UDim2.fromScale(0.5, 0.52), UDim2.fromScale(0.78, 0.78), 30)
	panel.Name = "Report"
	Ui.close(panel, Report.close)
	local function text(x, y, w, h, size, color, message, background)
		local l = ui.label(panel, UDim2.fromScale(x, y), UDim2.fromScale(w, h), size, background)
		l.TextColor3, l.Text, l.ZIndex = color, message, 31
		return l
	end
	local WHITE = C.paper

	-- Les photos : la tienne d'abord, puis deux autres
	local me = Players.LocalPlayer.DisplayName
	local mine, others = {}, {}
	for _, scare in data.scares do
		table.insert(if scare.name == me then mine else others, scare)
	end
	-- Jamais attaqué ? Tu as quand même ta photo : il te regardait
	if #mine == 0 then
		mine[1] = { name = me, kind = "watched", look = data.look }
	end
	local shots = 0
	local area = Instance.new("Frame")
	area.Position, area.Size = UDim2.fromScale(0.47, 0.14), UDim2.fromScale(0.51, 0.72)
	area.BackgroundTransparency = 1
	area.ZIndex = 31
	area.Parent = panel
	local first = mine[1] and polaroid(area, mine[1], 0.32, 0.56, -3)
	if first then
		reveal(first, mine[1], 0.4)
		shots += 1
	end
	for i = 1, math.min(#others, if shots > 0 then 1 else 2) do
		local card = polaroid(area, others[i], if shots > 0 then 0.8 else 0.26, if shots > 0 then 0.38 else 0.46, 4)
		if card then
			reveal(card, others[i], 0.4 + shots * 2.6)
			shots += 1
		end
	end
	local x, w = if shots > 0 then 0.24 else 0.5, if shots > 0 then 0.44 else 0.8

	text(0.5, 0.03, 0.9, 0.1, 40, if data.won then GREEN else RED, t(if data.won then "report.won" else "report.lost"))
	-- Niveau
	local levelBefore, startXp, startNeed = Levels.of(data.before)
	local level, into, need = Levels.of(data.after)
	text(x, 0.16, w, 0.07, 24, GOLD, "⭐ " .. t({ k = "report.level", n = level }) .. " · " .. t(Levels.title(level)))
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position, bar.Size = UDim2.fromScale(x, 0.24), UDim2.fromScale(w * 0.92, 0.035)
	bar.BackgroundColor3, bar.BorderSizePixel, bar.ZIndex = GREY, 0, 31
	bar.Parent = panel
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(if level > levelBefore then 0 else startXp / startNeed, 1)
	fill.BackgroundColor3, fill.BorderSizePixel, fill.ZIndex = GOLD, 0, 32
	fill.Parent = bar
	TweenService:Create(fill, TweenInfo.new(1.4), { Size = UDim2.fromScale(into / need, 1) }):Play()
	text(x, 0.285, w, 0.05, 18, WHITE, t({ k = "report.gain", xp = data.after - data.before, coins = data.coins }) .. (if level > levelBefore then "  " .. t("report.up") else ""))

	-- Tes chiffres : seulement ceux qui ne sont pas nuls
	local lines = {}
	for _, stat in { "fuses", "tasks", "goodVotes", "kills", "scares" } do
		if (data.stats[stat] or 0) > 0 then
			table.insert(lines, t({ k = "stat." .. stat, n = data.stats[stat] }))
		end
	end
	text(x, 0.36, w, 0.22, 20, WHITE, if #lines > 0 then table.concat(lines, "\n") else t("stat.none"))
	-- Récompenses du groupe
	lines = {}
	for _, award in data.awards do
		table.insert(lines, t({ k = "award." .. award.id, name = award.name }))
	end
	text(x, 0.61, w, 0.24, 20, GOLD, table.concat(lines, "\n"))

	local go
	go = ui.button(panel, t("report.share"), C.blue, function()
		task.spawn(share, go)
	end)
	go.AnchorPoint = Vector2.new(0.5, 0)
	go.Position, go.Size = UDim2.fromScale(if shots > 0 then 0.72 else 0.5, 0.88), UDim2.fromScale(0.36, 0.09)
	go.ZIndex = 31
	if shots > 0 then
		text(x, 0.88, w, 0.09, 18, WHITE, t("report.tease"))
	end
end

return Report
