--[[
	ControlsUI (LocalScript) — StarterGui/MatchHUD/ControlsUI
	Commandes à l'écran :
	  - liste des actions avec leur touche à côté (clavier ou manette ; masquable dans PARAMÈTRES)
	  - panneau de tir pendant la charge : type de frappe, puissance, hauteur, effet
	  - bulle à côté du joueur avec l'action utile du moment
	  - bouton ÉNERGIE (touche G) : boire une énergie, ou en acheter en Robux quand la réserve est vide
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local ContextActionService = game:GetService("ContextActionService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Actors = require(Modules:WaitForChild("Actors"))
local Config = require(Modules:WaitForChild("Config"))
local MatchCamera = require(Modules:WaitForChild("MatchCamera"))
local ModeDefinitions = require(Modules:WaitForChild("ModeDefinitions"))
local Remotes = require(Modules:WaitForChild("Remotes"))
local SkillDefinitions = require(Modules:WaitForChild("SkillDefinitions"))
local UIKit = require(Modules:WaitForChild("UIKit"))

local player = Players.LocalPlayer
local matchState = ReplicatedStorage:WaitForChild("MatchState")
local root = UIKit.makeRoot(script.Parent)

local INK = Color3.fromRGB(16, 20, 23)
local PAPER = Color3.fromRGB(244, 245, 242)
local YELLOW = Color3.fromRGB(255, 225, 77)
local TITLE = Enum.Font.Oswald

local function touchOnly()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end
local function onGamepad()
	return string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
end

local function keycap(parent, order, dark)
	return UIKit.create("TextLabel", {
		LayoutOrder = order,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(26, 26),
		BackgroundColor3 = dark and INK or PAPER,
		TextColor3 = dark and PAPER or INK,
		Font = TITLE,
		TextSize = 16,
		Text = "",
		Parent = parent,
	}, {
		UIKit.corner(4),
		UIKit.create("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }),
	})
end

local function chip(parent, order, height, light)
	local frame = UIKit.create("Frame", {
		LayoutOrder = order,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, height),
		BackgroundColor3 = light and PAPER or INK,
		BackgroundTransparency = light and 0 or 0.2,
		Parent = parent,
	}, {
		UIKit.create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 9),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		UIKit.create("UIPadding", { PaddingLeft = UDim.new(0, 11), PaddingRight = UDim.new(0, 4) }),
	})
	local text = UIKit.create("TextLabel", {
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundTransparency = 1,
		TextColor3 = light and INK or PAPER,
		Font = TITLE,
		TextSize = light and 21 or 17,
		Text = "",
		Parent = frame,
	})
	return frame, text, keycap(frame, 2, light)
end

---------------------------------------------------------------- Liste des actions

local list = UIKit.create("Frame", {
	Name = "Controls",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -14, 1, -56),
	Size = UDim2.fromOffset(320, 460),
	BackgroundTransparency = 1,
	Parent = root,
}, {
	UIKit.create("UIListLayout", {
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

local function actionText()
	local state = matchState:GetAttribute("State")
	if state == "Goal" or state == "FullTime" then
		return "Fêter"
	elseif state == "Training" or state == "FreePlay" then
		return "Ballon à moi"
	elseif state == "Waiting" then
		return "Animation"
	end
	return "Plonger"
end

-- { texte (ou fonction), touche clavier (KeyCode ou texte), manette, "own" = seulement avec le ballon / "free" = sans }
local ACTIONS = {
	{ "Tirer (maintenir)", "Clic", "R2", main = true },
	{ "Lever le ballon", "Souris ↑", "Stick D ↑" },
	{ "Ras de terre", "Souris ↓", "Stick D ↓" },
	{ "Effet, en chargeant", "Souris ← →", "Stick D ← →" },
	{ "Passe", Enum.KeyCode.E, "X" },
	{ "Dribble (+ direction)", Enum.KeyCode.Q, "Y", needs = "own" },
	{ "Tacle", Enum.KeyCode.F, "B", needs = "free" },
	{ "Sprint", "Maj", "L3" },
	{ "Geste spécial", Enum.KeyCode.R, "R1" },
	{ actionText, Enum.KeyCode.X, "L1" },
	{
		function()
			return MatchCamera.isFirstPerson() and "Vue 1re personne" or "Vue 3e personne"
		end,
		Enum.KeyCode.V,
		"Croix ↑",
	},
	{
		function()
			return player:GetAttribute("Setting_BallCamera") == true and "Caméra sur le ballon" or "Caméra libre"
		end,
		Enum.KeyCode.C,
		"Croix ↓",
	},
	{ "Libérer la souris", "Alt", "" },
}
for order, action in ACTIONS do
	action.frame, action.label, action.key = chip(list, order, action.main and 36 or 30, action.main)
end

local function refreshList()
	local onField = player.Team ~= nil
		and player:GetAttribute("InGame") == true
		and player:GetAttribute("MenuOpen") ~= true
	list.Visible = onField and player:GetAttribute("Setting_ShowHelp") ~= false and not touchOnly()
	if not list.Visible then
		return
	end
	local gamepad, own = onGamepad(), MatchCamera.hasBall()
	for _, action in ACTIONS do
		local text, key = action[1], gamepad and action[3] or action[2]
		action.label.Text = typeof(text) == "function" and text() or text
		action.key.Text = typeof(key) == "string" and key or UIKit.keyName(key)
		action.frame.Visible = key ~= ""
		local off = action.needs == "own" and not own or action.needs == "free" and own
		action.label.TextTransparency = off and 0.55 or 0
		action.key.BackgroundTransparency = off and 0.55 or 0
	end
end

---------------------------------------------------------------- Panneau de tir

local shot = UIKit.create("Frame", {
	Name = "ShotPanel",
	Size = UDim2.fromOffset(300, 128),
	BackgroundColor3 = INK,
	BackgroundTransparency = 0.12,
	Visible = false,
	Parent = root,
}, { UIKit.corner(4) })
local shotTitle = UIKit.create("TextLabel", {
	Position = UDim2.fromOffset(14, 8),
	Size = UDim2.new(1, -60, 0, 28),
	BackgroundTransparency = 1,
	Font = TITLE,
	TextSize = 23,
	TextColor3 = PAPER,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "",
	Parent = shot,
})
local function bar(pos, size)
	return UIKit.create("Frame", {
		Position = pos,
		Size = size,
		BackgroundColor3 = Color3.fromRGB(62, 68, 74),
		BorderSizePixel = 0,
		Parent = shot,
	})
end
local function caption(text, y)
	UIKit.create("TextLabel", {
		Position = UDim2.fromOffset(14, y),
		Size = UDim2.fromOffset(80, 18),
		BackgroundTransparency = 1,
		Font = TITLE,
		TextSize = 14,
		TextColor3 = Color3.fromRGB(186, 192, 196),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
		Parent = shot,
	})
end
caption("Puissance", 46)
local powerBar = bar(UDim2.fromOffset(92, 50), UDim2.fromOffset(150, 10))
local powerFill = UIKit.create(
	"Frame",
	{ Size = UDim2.fromScale(0, 1), BackgroundColor3 = YELLOW, BorderSizePixel = 0, Parent = powerBar }
)
caption("Effet", 72)
local spinBar = bar(UDim2.fromOffset(92, 79), UDim2.fromOffset(150, 4))
caption("Hauteur", 96)
local liftBar = bar(UDim2.new(1, -30, 0, 16), UDim2.fromOffset(4, 96))
local function knob(parent)
	return UIKit.create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = PAPER,
		Parent = parent,
	}, { UIKit.corner(7) })
end
local spinKnob, liftKnob = knob(spinBar), knob(liftBar)
local liftLabel = UIKit.create("TextLabel", {
	Position = UDim2.fromOffset(92, 96),
	Size = UDim2.fromOffset(160, 18),
	BackgroundTransparency = 1,
	Font = TITLE,
	TextSize = 14,
	TextColor3 = PAPER,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "",
	Parent = shot,
})

local function refreshShot()
	local charge = player:GetAttribute("ShotCharge") or 0
	shot.Visible = charge > 0
	if charge <= 0 then
		return
	end
	-- Au-dessus du joystick sur mobile, en bas à gauche ailleurs
	local touch = touchOnly()
	shot.AnchorPoint = touch and Vector2.new(0.5, 0) or Vector2.new(0, 1)
	shot.Position = touch and UDim2.new(0.5, 0, 0, 118) or UDim2.new(0, 16, 1, -16)
	local level = SkillDefinitions.shotLevel(MatchCamera.aim().Y)
	local spin = player:GetAttribute("ShotSpin") or 0
	shotTitle.Text = SkillDefinitions.shotName(level, spin)
	powerFill.Size = UDim2.fromScale(charge, 1)
	spinKnob.Position = UDim2.fromScale(0.5 + spin * 0.5, 0.5)
	spinKnob.BackgroundColor3 = math.abs(spin) >= SkillDefinitions.Curve.DeadZone and YELLOW or PAPER
	liftKnob.Position = UDim2.fromScale(0.5, 0.5 - level * 0.5)
	liftLabel.Text = level > 0.05 and string.format("+%d %%", level * 100)
		or level < -0.05 and string.format("−%d %%", -level * 100)
		or "tendu"
end

---------------------------------------------------------------- Bulle à côté du joueur

local tag = UIKit.create("BillboardGui", {
	Name = "URF_ActionTag",
	Size = UDim2.fromOffset(240, 34),
	StudsOffset = Vector3.new(4.6, 1, 0),
	AlwaysOnTop = true,
	ResetOnSpawn = false,
	Enabled = false,
	Parent = player:WaitForChild("PlayerGui"),
})
local _, tagText, tagKey = chip(tag, 1, 32, false)

local function refreshTag()
	local character = player.Character
	local body = character and character:FindFirstChild("HumanoidRootPart")
	local football = workspace:FindFirstChild("Football")
	local ball = football and football:FindFirstChild("Ball")
	local text, key, pad
	if
		body
		and ball
		and player.Team
		and player:GetAttribute("MenuOpen") ~= true
		and not MatchCamera.isFirstPerson()
		and (player:GetAttribute("ShotCharge") or 0) <= 0
		and character:GetAttribute("Ragdolled") ~= true
		and player:GetAttribute("Setting_ShowHelp") ~= false
		and not touchOnly()
	then
		local ownerId = ball:GetAttribute("OwnerId")
		local owner = ownerId and Actors.byUserId(ownerId)
		local ownerTeam = owner and Actors.teamKey(owner)
		local myTeam = Actors.teamKey(player)
		local gap = (ball.Position - body.Position).Magnitude
		if owner == player then
			text, key, pad = "Tirer", "Clic", "R2"
		elseif owner and ownerTeam == myTeam and typeof(owner) == "table" then
			text, key, pad = "Demander", UIKit.keyName(Enum.KeyCode.E), "X"
		elseif owner and ownerTeam ~= myTeam and gap < 9 then
			text, key, pad = "Tacle !", UIKit.keyName(Enum.KeyCode.F), "B"
		elseif not owner and gap < 16 and ball.Position.Y - Config.Field.Center.Y > 3.5 then
			text, key, pad = "Reprise", "Clic", "R2"
		end
	end
	tag.Enabled = text ~= nil
	if text then
		tag.Adornee = body
		tagText.Text, tagKey.Text = text, onGamepad() and pad or key
	end
end

---------------------------------------------------------------- Énergie

local energyButton = UIKit.create("TextButton", {
	Name = "EnergyButton",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -58),
	Size = UDim2.fromOffset(230, 32),
	BackgroundColor3 = Color3.fromRGB(30, 120, 62),
	AutoButtonColor = true,
	Font = TITLE,
	TextSize = 17,
	TextColor3 = PAPER,
	Text = "",
	Visible = false,
	Parent = root,
}, { UIKit.corner(4) })

local function smallestPack()
	for _, pack in Config.Shop.EnergyPacks do
		if pack.productId ~= 0 then
			return pack
		end
	end
	return nil
end

local function stock()
	local profile = UIKit.getProfile()
	return profile and profile.Energy or 0
end

local function energyAllowed()
	local mode = ModeDefinitions.get(matchState:GetAttribute("ModeId"))
	return mode ~= nil and not mode.ranked
end

local function useEnergy()
	if stock() > 0 then
		Remotes.UseEnergy:FireServer() -- le serveur vérifie et décide
	else
		local pack = smallestPack()
		if pack then
			MatchCamera.purchaseStarted()
			MarketplaceService:PromptProductPurchase(player, pack.productId)
		end
	end
end
energyButton.Activated:Connect(useEnergy)
ContextActionService:BindAction("URF_Energy", function(_, inputState)
	if inputState == Enum.UserInputState.Begin and energyButton.Visible then
		useEnergy()
	end
	return Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.G)

local function refreshEnergy()
	local state = matchState:GetAttribute("State")
	local stamina = player:GetAttribute("Stamina") or Config.Movement.MaxStamina
	local count, pack = stock(), smallestPack()
	local wait = (player:GetAttribute("EnergyReadyAt") or 0) - workspace:GetServerTimeNow()
	local used = player:GetAttribute("EnergyUsed") or 0
	-- Proposée seulement quand elle sert ; jamais en classé, ni sans rien à boire ou à acheter
	energyButton.Visible = player.Team ~= nil
		and (state == "Playing" or state == "Overtime")
		and player:GetAttribute("MenuOpen") ~= true
		and energyAllowed()
		and stamina < Config.Energy.UsefulBelow
		and wait <= 0
		and used < Config.Energy.MaxPerMatch
		and (count > 0 or pack ~= nil)
	if energyButton.Visible then
		local key = touchOnly() and "" or "  [" .. UIKit.keyName(Enum.KeyCode.G) .. "]"
		energyButton.Text = count > 0 and string.format("ÉNERGIE +  (%d)%s", count, key)
			or string.format("ÉNERGIE +  %d R$%s", pack.robux, key)
	end
end

RunService.RenderStepped:Connect(refreshShot)
task.spawn(function()
	while true do
		refreshList()
		refreshTag()
		refreshEnergy()
		task.wait(0.1)
	end
end)
