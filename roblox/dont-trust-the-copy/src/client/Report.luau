-- Le bilan de la partie : niveau, chiffres, récompenses du groupe, et ta tête quand tu as eu peur.
local CaptureService = game:GetService("CaptureService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Creature = require(Shared:WaitForChild("Creature"))
local Levels = require(Shared:WaitForChild("Levels"))
local Mutation = require(script.Parent:WaitForChild("Mutation"))

local Report = {}

local INK, GOLD = Color3.fromRGB(14, 12, 20), Color3.fromRGB(255, 205, 60)
local GREEN, RED, GREY = Color3.fromRGB(60, 200, 110), Color3.fromRGB(225, 45, 55), Color3.fromRGB(70, 65, 90)
local PAPER = Color3.fromRGB(236, 232, 222)
local ui
local panel

-- Lève un bras tout droit, comme dans une montagne russe
local function raise(model, side, axis)
	local upper = model:FindFirstChild(side .. "UpperArm")
	if not upper then
		return
	end
	local shoulder = (upper.CFrame * CFrame.new(0, upper.Size.Y / 2, 0)).Position
	local turn = CFrame.new(shoulder) * CFrame.fromAxisAngle(axis, math.rad(158)) * CFrame.new(-shoulder)
	for _, name in { "UpperArm", "LowerArm", "Hand" } do
		local limb = model:FindFirstChild(side .. name)
		if limb then
			limb.CFrame = turn * limb.CFrame
		end
	end
end

-- Ton avatar, bras en l'air, et ce qui se tenait derrière lui
local function portrait(view, scare)
	local owner = Players:GetPlayerByUserId(scare.userId)
	local character = owner and owner.Character
	if not character or not character:FindFirstChild("HumanoidRootPart") then
		return false
	end
	local kept = character.Archivable
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = kept
	if not copy then
		return false
	end
	for _, object in copy:GetDescendants() do
		if object:IsA("LuaSourceContainer") or object:IsA("BillboardGui") or object:IsA("Sound") then
			object:Destroy()
		elseif object:IsA("BasePart") then
			object.Anchored = true
			object.LocalTransparencyModifier = 0
		end
	end
	copy:PivotTo(CFrame.new())
	raise(copy, "Left", Vector3.new(1, 0, 0))
	raise(copy, "Right", Vector3.new(1, 0, 0))
	copy.Parent = view
	local rig = Creature.build(scare.look or Mutation.map or "shadow")
	Creature.scale(rig, 0.8)
	Creature.pose(rig, CFrame.new(1.7, -3.2, 2.6), 0, 0, 0.05, -0.28, 1)
	rig.model.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = 42
	camera.CFrame = CFrame.lookAt(Vector3.new(-1.1, 1.7, -8.2), Vector3.new(0.45, 2, 0))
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
	view.Ambient = Color3.fromRGB(120, 116, 128)
	view.LightColor = Color3.fromRGB(255, 250, 240)
	view.LightDirection = Vector3.new(0.2, -0.3, 1) -- flash de face
	view.ZIndex = 33
	view.Parent = card
	local note = ui.label(card, UDim2.fromScale(0.5, 0.78), UDim2.fromScale(0.92, 0.2), 20)
	note.TextColor3 = INK
	note.ZIndex = 33
	note.Text = ui.t({ k = "scare." .. scare.kind, name = scare.name, night = scare.night, room = { k = scare.room } })
	local ok, shown = pcall(portrait, view, scare)
	if not ok or not shown then
		card:Destroy()
		return nil
	end
	return card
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
	end
	task.wait(2)
	button.Visible = true
end

-- data = { won, coins, before, after, stats, awards, scares }
function Report.show(data)
	Report.close()
	local t = ui.t
	panel = Instance.new("Frame")
	panel.Name = "Report"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position, panel.Size = UDim2.fromScale(0.5, 0.52), UDim2.fromScale(0.76, 0.76)
	panel.BackgroundColor3, panel.BackgroundTransparency = INK, 0.06
	panel.BorderSizePixel = 0
	panel.ZIndex = 30
	panel.Parent = ui.gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 18)
	corner.Parent = panel
	local function text(x, y, w, h, size, color, message, background)
		local l = ui.label(panel, UDim2.fromScale(x, y), UDim2.fromScale(w, h), size, background)
		l.TextColor3, l.Text, l.ZIndex = color, message, 31
		return l
	end
	local WHITE = Color3.new(1, 1, 1)

	-- Les photos : la tienne d'abord, puis deux autres
	local mine, others = {}, {}
	for _, scare in data.scares do
		table.insert(if scare.userId == Players.LocalPlayer.UserId then mine else others, scare)
	end
	local shots = 0
	local area = Instance.new("Frame")
	area.Position, area.Size = UDim2.fromScale(0.47, 0.14), UDim2.fromScale(0.51, 0.72)
	area.BackgroundTransparency = 1
	area.ZIndex = 31
	area.Parent = panel
	if mine[1] and polaroid(area, mine[1], 0.32, 0.56, -3) then
		shots += 1
	end
	for i = 1, math.min(#others, if shots > 0 then 1 else 2) do
		if polaroid(area, others[i], if shots > 0 then 0.8 else 0.26, if shots > 0 then 0.38 else 0.46, 4) then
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
	go = ui.button(panel, t("report.share"), Color3.fromRGB(60, 130, 235), function()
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
