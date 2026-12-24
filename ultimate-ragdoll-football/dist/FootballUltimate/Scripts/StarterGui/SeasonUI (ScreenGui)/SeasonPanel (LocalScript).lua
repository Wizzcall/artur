--[[
	SeasonPanel (LocalScript) — StarterGui/SeasonUI (ScreenGui, ResetOnSpawn = false)/SeasonPanel
	Menu MISSIONS & PASS : les 3 missions du jour et les 30 paliers de la saison (ligne gratuite, ligne du pass).
	Tout vient de la fiche du joueur (ProfileSync) ; ClaimReward demande, le serveur vérifie et donne.
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Config = require(Modules:WaitForChild("Config"))
local ProgressionDefinitions = require(Modules:WaitForChild("ProgressionDefinitions"))
local Remotes = require(Modules:WaitForChild("Remotes"))
local SeasonDefinitions = require(Modules:WaitForChild("SeasonDefinitions"))
local SoundKit = require(Modules:WaitForChild("SoundKit"))
local UIKit = require(Modules:WaitForChild("UIKit"))

local player = Players.LocalPlayer
local C = UIKit.Colors
local LEFT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center
local COLUMN = 118 -- largeur d'un palier

local isOpen = false
local root = UIKit.makeRoot(script.Parent)
local panel, content, closeButton = UIKit.makePanel(root, "MISSIONS & PASS", UDim2.fromOffset(1120, 640))
local message = UIKit.text({
	Position = UDim2.fromOffset(330, 20),
	Size = UDim2.new(1, -400, 0, 22),
	TextColor3 = C.Green,
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Right,
	Parent = panel,
})

local function label(parent, x, y, width, height, text, color, font, align)
	return UIKit.text({
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(width, height),
		Text = text,
		TextColor3 = color or C.White,
		Font = font or Enum.Font.GothamBold,
		TextXAlignment = align or LEFT,
		Parent = parent,
	})
end

local function gauge(parent, x, y, width, ratio, color)
	local track = UIKit.create("Frame", {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(width, 8),
		BackgroundColor3 = C.Dark,
		Parent = parent,
	}, { UIKit.corner(4) })
	UIKit.create("Frame", {
		Size = UDim2.fromScale(math.clamp(ratio, 0.01, 1), 1),
		BackgroundColor3 = color,
		Parent = track,
	}, { UIKit.corner(4) })
end

local function remaining(seconds)
	seconds = math.max(0, seconds)
	if seconds >= 86400 then
		return string.format("%d jours", seconds // 86400)
	end
	return string.format("%d h %02d", seconds // 3600, (seconds % 3600) // 60)
end

local missionsArea = UIKit.create("Frame", {
	Size = UDim2.fromOffset(1072, 170),
	BackgroundTransparency = 1,
	Parent = content,
})
local passArea = UIKit.create("Frame", {
	Position = UDim2.fromOffset(0, 186),
	Size = UDim2.fromOffset(1072, 374),
	BackgroundColor3 = C.Card,
	Parent = content,
}, { UIKit.corner(12) })
local passHeader = UIKit.create("Frame", {
	Size = UDim2.fromOffset(1072, 100),
	BackgroundTransparency = 1,
	Parent = passArea,
})
-- Les paliers défilent de gauche à droite ; la position est conservée quand la fiche change
local track = UIKit.create("ScrollingFrame", {
	Position = UDim2.fromOffset(110, 104),
	Size = UDim2.fromOffset(950, 262),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	ScrollingDirection = Enum.ScrollingDirection.X,
	CanvasSize = UDim2.fromOffset(SeasonDefinitions.Tiers * COLUMN, 0),
	Parent = passArea,
})
label(passArea, 14, 168, 90, 16, "GRATUIT", C.Muted)
label(passArea, 14, 282, 90, 16, "PASS", C.Gold)

local function showMissions(profile)
	UIKit.clear(missionsArea)
	local state = profile.Missions
	local today = SeasonDefinitions.dailyMissions(state.Day, player.UserId)
	label(missionsArea, 0, 0, 700, 20, "Missions du jour  ·  150 pièces à gagner")
	label(
		missionsArea,
		700,
		2,
		372,
		16,
		"Nouvelles missions dans " .. remaining((SeasonDefinitions.day(os.time()) + 1) * 86400 - os.time()),
		C.Muted,
		Enum.Font.GothamMedium,
		Enum.TextXAlignment.Right
	)
	for index, mission in today do
		local card = UIKit.create("Frame", {
			Position = UDim2.fromOffset((index - 1) * 362, 32),
			Size = UDim2.fromOffset(348, 136),
			BackgroundColor3 = C.Card,
			Parent = missionsArea,
		}, { UIKit.corner(12) })
		local progress = state.Progress[index] or 0
		label(card, 16, 14, 316, 20, mission.text)
		label(card, 16, 38, 200, 16, string.format("%d / %d", progress, mission.goal), C.Muted)
		label(card, 216, 38, 116, 16, "+50 pièces", C.Gold, nil, Enum.TextXAlignment.Right)
		gauge(card, 16, 62, 316, progress / mission.goal, C.Green)
		local done = progress >= mission.goal
		if state.Claimed[index] then
			label(card, 16, 94, 316, 20, "RÉCUPÉRÉE", C.Green, nil, CENTER)
		elseif done then
			UIKit.button({
				Position = UDim2.fromOffset(16, 84),
				Size = UDim2.fromOffset(316, 38),
				BackgroundColor3 = C.Green,
				TextColor3 = C.Dark,
				Text = "RÉCUPÉRER",
				TextSize = 17,
				Selectable = true,
				Parent = card,
			}).Activated
				:Connect(function()
					Remotes.ClaimReward:FireServer("Mission", index)
				end)
		else
			label(card, 16, 94, 316, 16, "En cours", C.Muted, Enum.Font.GothamMedium, CENTER)
		end
	end
end

local function rewardCell(x, y, reward, unlocked, claimed, gold)
	local color = claimed and reward and Color3.fromRGB(36, 74, 56) or unlocked and C.CardLight or C.Dark
	local cell = UIKit.create("Frame", {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(COLUMN - 8, 100),
		BackgroundColor3 = color,
		Parent = track,
	}, { UIKit.corner(10) })
	if not reward then
		cell.BackgroundTransparency = 0.6
		return
	end
	local muted = not unlocked and not claimed
	if reward.credits then
		label(
			cell,
			6,
			18,
			COLUMN - 20,
			30,
			tostring(reward.credits),
			muted and C.Muted or C.Gold,
			Enum.Font.GothamBlack,
			CENTER
		)
		label(cell, 6, 50, COLUMN - 20, 14, "pièces", C.Muted, Enum.Font.GothamMedium, CENTER)
	else
		UIKit.text({
			Position = UDim2.fromOffset(6, 12),
			Size = UDim2.fromOffset(COLUMN - 20, 56),
			TextColor3 = muted and C.Muted or gold and C.Gold or C.White,
			Text = SeasonDefinitions.describe(reward),
			TextSize = 13,
			TextWrapped = true,
			Parent = cell,
		})
	end
	label(
		cell,
		6,
		78,
		COLUMN - 20,
		13,
		claimed and "Récupéré" or unlocked and "Débloqué" or "",
		claimed and C.Green or C.Accent,
		nil,
		CENTER
	)
end

local function showPass(profile)
	UIKit.clear(passHeader)
	local pass = profile.Pass
	local tier = SeasonDefinitions.tierOf(pass.Points)
	label(passHeader, 16, 14, 420, 26, "Pass de la saison " .. pass.Season, C.White, Enum.Font.GothamBlack)
	label(
		passHeader,
		16,
		44,
		420,
		16,
		string.format(
			"Palier %d / %d  ·  se termine dans %s",
			tier,
			SeasonDefinitions.Tiers,
			remaining(ProgressionDefinitions.getSeasonEnd(pass.Season) - os.time())
		),
		C.Muted,
		Enum.Font.GothamMedium
	)
	local inTier = tier >= SeasonDefinitions.Tiers and 1
		or (pass.Points % SeasonDefinitions.TierPoints) / SeasonDefinitions.TierPoints
	gauge(passHeader, 16, 72, 420, inTier, C.Accent)

	local waiting = tier > pass.FreeClaimed or (pass.Premium and tier > pass.PaidClaimed)
	if waiting then
		UIKit.button({
			Position = UDim2.fromOffset(530, 20),
			Size = UDim2.fromOffset(250, 48),
			BackgroundColor3 = C.Green,
			TextColor3 = C.Dark,
			Text = "TOUT RÉCUPÉRER",
			TextSize = 18,
			Selectable = true,
			Parent = passHeader,
		}).Activated
			:Connect(function()
				Remotes.ClaimReward:FireServer("Pass")
			end)
	end
	local product = Config.Shop.SeasonPass
	if pass.Premium then
		label(passHeader, 800, 32, 256, 22, "PASS ACTIF", C.Gold, Enum.Font.GothamBlack, CENTER)
	elseif product.productId ~= 0 then
		UIKit.button({
			Position = UDim2.fromOffset(800, 20),
			Size = UDim2.fromOffset(256, 48),
			BackgroundColor3 = C.Gold,
			TextColor3 = C.Dark,
			Text = string.format("PRENDRE LE PASS  ·  %d R$", product.robux),
			TextSize = 16,
			Selectable = true,
			Parent = passHeader,
		}).Activated
			:Connect(function()
				MarketplaceService:PromptProductPurchase(player, product.productId)
			end)
	end
	label(
		passHeader,
		530,
		76,
		526,
		14,
		"Apparence et pièces uniquement : aucun avantage en match. Rien n'est perdu à la fin de la saison.",
		C.Muted,
		Enum.Font.GothamMedium
	)

	UIKit.clear(track)
	for index = 1, SeasonDefinitions.Tiers do
		local x = (index - 1) * COLUMN
		label(track, x, 4, COLUMN - 8, 18, tostring(index), index <= tier and C.White or C.Muted, nil, CENTER)
		rewardCell(x, 26, SeasonDefinitions.Free[index], index <= tier, index <= pass.FreeClaimed)
		rewardCell(
			x,
			138,
			SeasonDefinitions.Premium[index],
			index <= tier and pass.Premium,
			index <= pass.PaidClaimed,
			true
		)
	end
end

local function refresh()
	local profile = UIKit.getProfile()
	if isOpen and profile and typeof(profile.Missions) == "table" and typeof(profile.Pass) == "table" then
		showMissions(profile)
		showPass(profile)
	end
end
UIKit.onProfile(refresh)
Remotes.MatchNotify.OnClientEvent:Connect(function(eventName, payload)
	if eventName == "RewardClaimed" and typeof(payload) == "table" then
		SoundKit.play("Coins")
		message.Text = tostring(payload.text)
	end
end)

local function setOpen(open)
	isOpen = open
	panel.Visible = open
	if open then
		message.Text = ""
		Remotes.ProfileRequest:FireServer()
		refresh()
		local profile = UIKit.getProfile()
		if profile and typeof(profile.Pass) == "table" then
			local tier = SeasonDefinitions.tierOf(profile.Pass.Points)
			track.CanvasPosition = Vector2.new(math.max(0, tier - 2) * COLUMN, 0)
		end
	end
end
closeButton.Activated:Connect(function()
	setOpen(false)
end)
UIKit.registerPanel("Season", setOpen)
