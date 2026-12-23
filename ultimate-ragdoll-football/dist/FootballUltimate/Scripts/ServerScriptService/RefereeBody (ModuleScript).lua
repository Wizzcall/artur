--[[
	RefereeBody (ModuleScript) — ServerScriptService/RefereeBody
	Les arbitres que l'on VOIT sur le terrain : un central qui suit le jeu et deux assistants le long des touches.
	Les décisions restent prises par RefereeManager ; ici, uniquement les corps et les gestes :
	  - le central reste à distance du ballon, lève le bras quand il siffle, vient sur la faute, montre le carton
	  - les assistants suivent le ballon sur leur moitié et lèvent leur drapeau sur un hors-jeu
	Ils traversent les joueurs et le ballon (groupe de collision URF_Referee) : ils ne gênent jamais une action.
	Absents à l'entraînement et aux tirs au but ; le central s'efface si un joueur arbitre.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AppearanceBuilder = require(ReplicatedStorage.Modules.AppearanceBuilder)
local Config = require(ReplicatedStorage.Modules.Config)
local CustomizationDefinitions = require(ReplicatedStorage.Modules.CustomizationDefinitions)
local FoulDefinitions = require(ReplicatedStorage.Modules.FoulDefinitions)

local RefereeBody = {}

local TICK = 0.15
-- Animations de base fournies par Roblox à tous les jeux
local ANIMATIONS = { Idle = "rbxassetid://507766666", Run = "rbxassetid://507767714" }
local CARD_COLORS = { Yellow = Color3.fromRGB(255, 214, 0), Red = Color3.fromRGB(214, 20, 30) }
local SKINS = { Color3.fromRGB(224, 172, 132), Color3.fromRGB(141, 85, 52), Color3.fromRGB(198, 134, 92) }

local deps -- { BallManager, ModeManager }
local matchState
local folder
local bodies = {} -- { central, lineA, lineB } : { model, humanoid, root, run, moving, busyUntil }

local function weld(part, base, offset)
	part.CanCollide, part.CanQuery, part.CanTouch, part.Massless = false, false, false, true
	part.CollisionGroup = "URF_Referee"
	part.CFrame = base.CFrame * offset
	local joint = Instance.new("WeldConstraint")
	joint.Part0, joint.Part1 = part, base
	joint.Parent = part
	part.Parent = base.Parent
	return part
end

local function create(name, skin, hairstyle, withFlag)
	local description = Instance.new("HumanoidDescription")
	for name, value in Config.Body do
		-- HumanoidDescription nomme ces réglages sans « Body » (sauf BodyTypeScale)
		local property = name == "BodyTypeScale" and name or string.gsub(name, "^Body", "")
		description[property] = value
	end
	for _, limb in { "Head", "LeftArm", "LeftLeg", "RightArm", "RightLeg", "Torso" } do
		description[limb .. "Color"] = skin
	end
	local model = Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
	model.Name = name
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff

	local outfit = table.clone(CustomizationDefinitions.DefaultAppearance)
	outfit.Pattern, outfit.Accent, outfit.Hairstyle = "Collar", "White", hairstyle
	outfit.Shorts, outfit.Socks, outfit.Accessories = "Team", "Kit", {}
	outfit.ShowName, outfit.HideNumber = true, true
	AppearanceBuilder.apply(model, outfit, FoulDefinitions.RefereeColor, "ARBITRE", nil)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = "URF_Referee"
		end
	end
	model:PivotTo(CFrame.new(Config.Field.Center + Vector3.new(0, 5, 10)))
	model.Parent = folder
	pcall(function()
		root:SetNetworkOwner(nil)
	end)

	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	local tracks = {}
	for key, id in ANIMATIONS do
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local ok, track = pcall(function()
			return animator:LoadAnimation(animation)
		end)
		if ok then
			track.Looped = true
			tracks[key] = track
		end
	end
	if tracks.Idle then
		tracks.Idle:Play()
	end

	local body = { model = model, humanoid = humanoid, root = root, tracks = tracks, busyUntil = 0 }
	local hand = model:FindFirstChild("RightHand")
	if hand and withFlag then
		local stick = Instance.new("Part")
		stick.Name, stick.Size, stick.Color = "FlagStick", Vector3.new(0.12, 2, 0.12), Color3.fromRGB(235, 235, 235)
		weld(stick, hand, CFrame.new(0, -0.9, 0))
		local cloth = Instance.new("Part")
		cloth.Name, cloth.Size, cloth.Color = "Flag", Vector3.new(0.06, 0.9, 1.1), Color3.fromRGB(255, 90, 20)
		cloth.Material = Enum.Material.Neon
		weld(cloth, hand, CFrame.new(0, -1.45, 0.6))
	elseif hand then
		local card = Instance.new("Part")
		card.Name, card.Size, card.Transparency = "Card", Vector3.new(0.6, 0.85, 0.06), 1
		card.Material = Enum.Material.Neon
		body.card = weld(card, hand, CFrame.new(0, -0.6, 0))
	end
	return body
end

-- Bras droit levé pendant un moment (sifflet, carton, drapeau)
local function raiseArm(body, seconds)
	local arm = body and body.model:FindFirstChild("RightUpperArm")
	local shoulder = arm and arm:FindFirstChild("RightShoulder")
	if not shoulder or not shoulder:IsA("Motor6D") then
		return
	end
	body.shoulderC0 = body.shoulderC0 or shoulder.C0
	body.raise = (body.raise or 0) + 1
	local token = body.raise
	shoulder.C0 = body.shoulderC0 * CFrame.Angles(math.rad(165), 0, 0)
	task.delay(seconds, function()
		if body.raise == token and shoulder.Parent then
			shoulder.C0 = body.shoulderC0
		end
	end)
end

local function moveTo(body, target, speed)
	local offset = target - body.root.Position
	local distance = Vector3.new(offset.X, 0, offset.Z).Magnitude
	if distance > 60 or body.root.Position.Y < Config.Field.Center.Y - 5 then
		-- Nouveau terrain ou remise en jeu lointaine : on le replace directement
		body.model:PivotTo(CFrame.new(target.X, Config.Field.Center.Y + 4, target.Z))
	end
	local moving = distance > 3
	body.humanoid.WalkSpeed = speed
	body.humanoid:MoveTo(moving and target or body.root.Position)
	if moving ~= body.moving then
		body.moving = moving
		if body.tracks.Run then
			if moving then
				body.tracks.Run:Play(0.15)
				body.tracks.Run:AdjustSpeed(speed / 16)
			else
				body.tracks.Run:Stop(0.2)
			end
		end
	end
	if not moving then
		-- À l'arrêt, il regarde le ballon
		local ball = deps.BallManager.getBall()
		local look = ball and ball.Position - body.root.Position or Vector3.xAxis
		look = Vector3.new(look.X, 0, look.Z)
		if look.Magnitude > 1 then
			body.root.CFrame = CFrame.lookAt(body.root.Position, body.root.Position + look)
		end
	end
end

local function step()
	local ball = deps.BallManager.getBall()
	local mode = deps.ModeManager.get()
	local visible = mode ~= nil and mode.fouls ~= nil and mode.fouls ~= "Off"
	local human = (matchState:GetAttribute("Referee") or "") ~= ""
	for name, body in bodies do
		local shown = visible and not (name == "central" and human)
		if (body.model.Parent ~= nil) ~= shown then
			body.model.Parent = shown and folder or nil
			body.moving = nil
			if shown and body.tracks.Idle then
				body.tracks.Idle:Play()
			end
		end
	end
	if not visible or not ball then
		return
	end
	local field, now = Config.Field, os.clock()
	local halfL, halfW = field.Length / 2, field.Width / 2
	local relative = ball.Position - field.Center

	if bodies.central and bodies.central.model.Parent then
		local central = bodies.central
		local foulPosition = matchState:GetAttribute("FoulPosition")
		if now < central.busyUntil and foulPosition then
			moveTo(central, foulPosition + Vector3.new(4, 0, 4), 26)
		else
			-- Diagonale classique : en retrait du ballon, côté intérieur, jamais dans la trajectoire du but
			local x = math.clamp(relative.X * 0.82, -halfL + 20, halfL - 20)
			local z = math.clamp(relative.Z + (relative.Z > 0 and -16 or 16), -halfW + 6, halfW - 6)
			moveTo(central, field.Center + Vector3.new(x, 0, z), 22)
		end
	end
	for name, side in { lineA = 1, lineB = -1 } do
		local body = bodies[name]
		if body and body.model.Parent then
			-- Chaque assistant garde sa moitié de terrain
			local x = side > 0 and math.clamp(relative.X, 0, halfL) or math.clamp(relative.X, -halfL, 0)
			moveTo(body, field.Center + Vector3.new(x, 0, side * (halfW + 2.5)), 24)
		end
	end
end

local function onFoul()
	local _, foulType, cardName = string.match(matchState:GetAttribute("FoulCall") or "", "^(%d+);(%w+);(%w+)$")
	local central = bodies.central
	if not foulType or not central then
		return
	end
	central.busyUntil = os.clock() + 4
	raiseArm(central, 1)
	if foulType == "Offside" then
		local x = (matchState:GetAttribute("FoulPosition") or Vector3.zero).X
		raiseArm(x >= Config.Field.Center.X and bodies.lineA or bodies.lineB, 3)
	end
	local color = CARD_COLORS[cardName]
	if color and central.card then
		task.delay(1.1, function()
			central.card.Color = color
			central.card.Transparency = 0
			raiseArm(central, 2)
			task.wait(2)
			central.card.Transparency = 1
		end)
	end
end

function RefereeBody.init(dependencies)
	deps = dependencies
	matchState = ReplicatedStorage:WaitForChild("MatchState")
	folder = Instance.new("Folder")
	folder.Name = "Referees"
	folder.Parent = workspace

	task.spawn(function()
		for index, info in
			{
				{ "central", "Arbitre", "Brosse" },
				{ "lineA", "Assistant1", "Meche" },
				{ "lineB", "Assistant2", "Brosse" },
			}
		do
			local ok, result = pcall(create, info[2], SKINS[index], info[3], index > 1)
			if ok then
				bodies[info[1]] = result
			else
				warn("[RefereeBody] Arbitre non créé : " .. tostring(result))
			end
		end
		while true do
			local ok, err = pcall(step)
			if not ok then
				warn("[RefereeBody] " .. tostring(err))
				task.wait(5)
			end
			task.wait(TICK)
		end
	end)

	matchState:GetAttributeChangedSignal("FoulCall"):Connect(onFoul)
	matchState:GetAttributeChangedSignal("Whistle"):Connect(function()
		if bodies.central then
			raiseArm(bodies.central, 1.2)
		end
	end)
end

return RefereeBody
