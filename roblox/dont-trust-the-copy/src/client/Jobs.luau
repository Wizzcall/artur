-- Les métiers : un bouton (touche H), un pouvoir par nuit, et ce qu'on voit quand on s'en sert.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sfx = require(Shared:WaitForChild("Sfx"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local Jobs = {}

local ui, button, file, fileText, book
local mine, used, hunting, dead = nil, false, false, false
local COLORS = { detective = Ui.Color.gold, medium = Color3.fromRGB(176, 130, 255), guard = Color3.fromRGB(96, 170, 255) }

local function draw()
	button.Visible = mine ~= nil and not dead
	if not mine then
		return
	end
	local ready = hunting and not used
	button.Text = ui.t(if used then "power.used" elseif hunting then "power." .. mine else "power." .. mine .. ".wait")
	button.BackgroundColor3 = if ready then COLORS[mine]:Lerp(Ui.Color.ink, 0.45) else Ui.Color.grey
	button.BackgroundTransparency = if ready then 0 else 0.45
end

function Jobs.set(job)
	mine, used = job, false
	draw()
end

function Jobs.has()
	return mine ~= nil
end

function Jobs.phase(name, isDead)
	if name == "LOBBY" then
		mine = nil
	end
	if name == "HUNT" then
		used = false
	else
		file.Visible = false
	end
	hunting, dead = name == "HUNT", isDead
	draw()
end

-- Le Médium : la silhouette du Traqueur, à travers tous les murs
local function vision(seconds)
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "MediumSight"
	tint.Parent = game:GetService("Lighting")
	TweenService:Create(tint, TweenInfo.new(0.5), { TintColor = Color3.fromRGB(200, 170, 255), Saturation = -0.6 }):Play()
	local halo = Instance.new("Highlight")
	halo.Name = "MediumHalo"
	halo.FillColor, halo.OutlineColor = Color3.fromRGB(255, 40, 40), Color3.fromRGB(255, 200, 200)
	halo.FillTransparency, halo.DepthMode = 0.35, Enum.HighlightDepthMode.AlwaysOnTop
	halo.Parent = ui.gui
	local stop = os.clock() + seconds
	while os.clock() < stop and hunting do
		halo.Adornee = workspace.CurrentCamera:FindFirstChild("ProwlerBody")
		task.wait(0.1)
	end
	halo:Destroy()
	TweenService:Create(tint, TweenInfo.new(0.6), { TintColor = Color3.new(1, 1, 1), Saturation = 0 }):Play()
	task.wait(0.6)
	tint:Destroy()
end

-- Le Détective : où cette personne était avant le noir, puis par où elle est passée
local function clue(data)
	local t = ui.t
	local steps = {}
	for i = 2, #data.rooms do
		table.insert(steps, t(data.rooms[i]))
	end
	fileText.Text = t({ k = "power.file", name = data.name, room = t(data.rooms[1]), steps = if #steps > 0 then table.concat(steps, " → ") else "—" })
	file.Visible = true
	-- Un halo doré sur la personne : aucun doute sur qui a été suivi
	if data.model then
		local halo = Instance.new("Highlight")
		halo.FillTransparency, halo.OutlineColor = 1, COLORS.detective
		halo.DepthMode = Enum.HighlightDepthMode.Occluded
		halo.Adornee = data.model
		halo.Parent = ui.gui
		task.delay(4, halo.Destroy, halo)
	end
	task.delay(16, function()
		file.Visible = false
	end)
end

function Jobs.power(data)
	if data.job then
		Jobs.set(data.job)
		return
	end
	used = true
	draw()
	Sfx.play(Sounds.Dread.whispers, 1.2)
	if data.rooms then
		clue(data)
	elseif data.vision then
		task.spawn(vision, data.vision)
	end
end

-- Le livre des rôles, lisible à tout moment depuis le menu
function Jobs.book(on)
	book.Visible = if on == nil then not book.Visible else on
end

function Jobs.start(tools)
	ui = tools
	button = ui.button(ui.gui, "", Ui.Color.grey, function()
		if hunting and not used then
			ui.send("power")
		end
	end)
	button.Name = "JobPower"
	button.AnchorPoint = Vector2.new(1, 0)
	button.Position, button.Size = UDim2.fromScale(0.985, 0.1), UDim2.fromScale(0.22, 0.075)
	UserInputService.InputBegan:Connect(function(input)
		if (input.KeyCode == Enum.KeyCode.H or input.KeyCode == Enum.KeyCode.ButtonR3) and button.Visible and hunting and not used and not UserInputService:GetFocusedTextBox() then
			ui.send("power")
		end
	end)

	file = Ui.panel(ui.gui, UDim2.fromScale(0.86, 0.34), UDim2.fromScale(0.25, 0.27), 12)
	file.Name, file.Visible = "JobFile", false
	fileText = ui.label(file, UDim2.fromScale(0.5, 0.06), UDim2.fromScale(0.9, 0.88), 20)
	fileText.ZIndex, fileText.TextXAlignment = 13, Enum.TextXAlignment.Left
	Ui.close(file, function()
		file.Visible = false
	end)

	book = Ui.panel(ui.gui, UDim2.fromScale(0.5, 0.52), UDim2.fromScale(0.72, 0.84), 40)
	book.Name, book.Visible, book.Active = "JobBook", false, true
	local head = ui.label(book, UDim2.fromScale(0.5, 0.02), UDim2.fromScale(0.8, 0.09), 30)
	head.Text, head.ZIndex = ui.t("book.title"), 41
	for i, id in { "double", "killer", "detective", "medium", "guard", "human" } do
		local row = ui.label(book, UDim2.fromScale(0.5, 0.125 + (i - 1) * 0.143), UDim2.fromScale(0.94, 0.133), 19, if i <= 2 then Color3.fromRGB(70, 16, 22) else Ui.Color.grey)
		row.Text, row.ZIndex, row.TextXAlignment = ui.t("book." .. id), 41, Enum.TextXAlignment.Left
	end
	Ui.close(book, function()
		book.Visible = false
	end)
	draw()
end

return Jobs
