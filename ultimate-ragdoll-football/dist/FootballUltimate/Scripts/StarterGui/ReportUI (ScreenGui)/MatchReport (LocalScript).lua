--[[
	MatchReport (LocalScript) — StarterGui/ReportUI/MatchReport
	Le bilan de fin de match : homme du match sur sa carte, tableau des deux équipes, ta note et ton XP.
	Tous les chiffres viennent du serveur (PlayerStats) ; ce script ne fait que les afficher.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Actors = require(Modules:WaitForChild("Actors"))
local Config = require(Modules:WaitForChild("Config"))
local NationData = require(Modules:WaitForChild("NationData"))
local PlayerCard = require(Modules:WaitForChild("PlayerCard"))
local Remotes = require(Modules:WaitForChild("Remotes"))
local TeamIdentity = require(Modules:WaitForChild("TeamIdentity"))
local UIKit = require(Modules:WaitForChild("UIKit"))

local player = Players.LocalPlayer
local C = UIKit.Colors
local OPEN_DELAY = Config.Match.WinnerScene + 0.3 -- les vainqueurs et le bandeau du score d'abord
local MAX_ROWS = 5
local ROW = 30

local root = UIKit.makeRoot(script.Parent)
local panel = UIKit.create("Frame", {
	Name = "Panel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(1000, 570),
	BackgroundColor3 = C.Dark,
	BackgroundTransparency = 0.04,
	Visible = false,
	Parent = root,
}, { UIKit.corner(16) })
UIKit.trackWindow(panel)

local function left(props)
	props.TextXAlignment = Enum.TextXAlignment.Left
	return UIKit.text(props)
end

local title = left({
	Position = UDim2.fromOffset(24, 16),
	Size = UDim2.fromOffset(330, 38),
	Font = Enum.Font.GothamBlack,
	Text = "",
	Parent = panel,
})
local scoreLine = UIKit.text({
	Position = UDim2.fromOffset(370, 20),
	Size = UDim2.new(1, -394, 0, 30),
	Font = Enum.Font.GothamBlack,
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Right,
	Parent = panel,
})
local starTitle = UIKit.text({
	Position = UDim2.fromOffset(24, 72),
	Size = UDim2.fromOffset(240, 22),
	TextColor3 = C.Gold,
	Text = "★ HOMME DU MATCH",
	Parent = panel,
})
local card = PlayerCard.create({
	Position = UDim2.fromOffset(24, 100),
	Size = UDim2.fromOffset(240, 336),
	Parent = panel,
})
local starNote = UIKit.text({
	Position = UDim2.fromOffset(24, 440),
	Size = UDim2.fromOffset(240, 26),
	Font = Enum.Font.GothamBlack,
	TextColor3 = C.Gold,
	Text = "",
	Parent = panel,
})

local COLUMNS = {
	{ "BUTS", "goals" },
	{ "PASSES D.", "assists" },
	{ "PASSES", "passes" },
	{ "TACLES", "tackles" },
	{ "ARRÊTS", "saves" },
	{ "NOTE", "rating" },
}
local COLUMN_WIDTH = 70

local function buildTable(y)
	local area = UIKit.create("Frame", {
		Position = UDim2.fromOffset(288, y),
		Size = UDim2.fromOffset(688, ROW * (MAX_ROWS + 1)),
		BackgroundTransparency = 1,
		Parent = panel,
	})
	return area
end
local tables = { Home = buildTable(72), Away = buildTable(270) }

local function columnX(index)
	return UDim2.new(1, -(#COLUMNS - index + 1) * COLUMN_WIDTH, 0, 0)
end

local function fillTable(teamKey, rows, starId)
	local area = tables[teamKey]
	UIKit.clear(area)
	local team = TeamIdentity.get(teamKey)
	UIKit.create("Frame", {
		Position = UDim2.fromOffset(0, 4),
		Size = UDim2.fromOffset(6, ROW - 8),
		BackgroundColor3 = team.Color,
		Parent = area,
	}, { UIKit.corner(3) })
	left({
		Position = UDim2.fromOffset(16, 4),
		Size = UDim2.fromOffset(240, ROW - 8),
		Font = Enum.Font.GothamBlack,
		Text = NationData.upper(team.Name),
		Parent = area,
	})
	for index, column in COLUMNS do
		UIKit.text({
			Position = columnX(index),
			Size = UDim2.fromOffset(COLUMN_WIDTH, ROW),
			TextColor3 = C.Muted,
			Text = column[1],
			TextSize = 11,
			Parent = area,
		})
	end
	for rowIndex = 1, math.min(#rows, MAX_ROWS) do
		local row = rows[rowIndex]
		local mine = row.id == player.UserId
		local line = UIKit.create("Frame", {
			Position = UDim2.fromOffset(0, rowIndex * ROW),
			Size = UDim2.new(1, 0, 0, ROW - 3),
			BackgroundColor3 = mine and C.Accent or C.Card,
			Parent = area,
		}, { UIKit.corner(6) })
		UIKit.text({
			Position = UDim2.fromOffset(8, 5),
			Size = UDim2.fromOffset(28, ROW - 13),
			TextColor3 = mine and C.White or C.Muted,
			Text = tostring(row.number or ""),
			Parent = line,
		})
		left({
			Position = UDim2.fromOffset(44, 5),
			Size = UDim2.fromOffset(210, ROW - 13),
			Text = (row.id == starId and "★ " or "") .. tostring(row.name) .. (row.keeper and "  (gardien)" or ""),
			Parent = line,
		})
		for index, column in COLUMNS do
			local value = row[column[2]] or 0
			local isNote = column[2] == "rating"
			UIKit.text({
				Position = columnX(index) + UDim2.fromOffset(0, 5),
				Size = UDim2.fromOffset(COLUMN_WIDTH, ROW - 13),
				Font = isNote and Enum.Font.GothamBlack or Enum.Font.GothamMedium,
				TextColor3 = isNote and not mine and (value >= 7.5 and C.Green or value < 5.5 and C.Red or C.White)
					or (value == 0 and not mine) and C.Muted
					or C.White,
				Text = isNote and string.format("%.1f", value) or value == 0 and "–" or tostring(value),
				Parent = line,
			})
		end
	end
end

-- Pied : ta note, ton XP, et le mot de la carrière ou du club
local footer = UIKit.create("Frame", {
	Position = UDim2.fromOffset(24, 480),
	Size = UDim2.new(1, -48, 0, 70),
	BackgroundColor3 = C.Card,
	Parent = panel,
}, { UIKit.corner(10) })
local myNote = left({
	Position = UDim2.fromOffset(16, 8),
	Size = UDim2.fromOffset(170, 28),
	Font = Enum.Font.GothamBlack,
	Text = "",
	Parent = footer,
})
local myXP = left({
	Position = UDim2.fromOffset(200, 11),
	Size = UDim2.fromOffset(520, 22),
	TextColor3 = C.Gold,
	Text = "",
	Parent = footer,
})
local myDetails = left({
	Position = UDim2.fromOffset(16, 42),
	Size = UDim2.fromOffset(704, 18),
	Font = Enum.Font.GothamMedium,
	TextColor3 = C.Muted,
	Text = "",
	Parent = footer,
})
local continueButton = UIKit.button({
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -14, 0.5, 0),
	Size = UDim2.fromOffset(190, 44),
	BackgroundColor3 = C.Accent,
	Text = "CONTINUER",
	TextSize = 18,
	Selectable = true,
	Parent = footer,
})

---------------------------------------------------------------- Ouverture

local token = 0
local final = nil -- dernier "FullTime"

local function close()
	token += 1
	panel.Visible = false
end
continueButton.Activated:Connect(close)
player:GetAttributeChangedSignal("MenuOpen"):Connect(function()
	if player:GetAttribute("MenuOpen") == true then
		close()
	end
end)

local function reset()
	close()
	myNote.Text, myXP.Text, myDetails.Text = "", "", ""
	title.Text = "FIN DU MATCH"
	title.TextColor3 = C.White
end

local function openLater()
	token += 1
	local mine = token
	task.delay(OPEN_DELAY, function()
		if mine ~= token then
			return
		end
		panel.Visible = true
		panel.Position = UDim2.fromScale(0.5, 1.5)
		TweenService:Create(
			panel,
			TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
			{ Position = UDim2.fromScale(0.5, 0.5) }
		):Play()
		task.wait(Config.Match.FullTimeDuration - OPEN_DELAY - 0.5)
		if mine == token then
			close()
		end
	end)
end

local RESULT = { Win = { "VICTOIRE", C.Green }, Draw = { "MATCH NUL", C.White }, Loss = { "DÉFAITE", C.Red } }

local function showSummary(payload)
	local rows = payload.teams or {}
	local star = typeof(payload.star) == "table" and payload.star or nil
	fillTable("Home", rows.Home or {}, star and star.id)
	fillTable("Away", rows.Away or {}, star and star.id)
	local home, away = TeamIdentity.get("Home"), TeamIdentity.get("Away")
	scoreLine.Text = string.format("%s  %d - %d  %s", home.Name, payload.home or 0, payload.away or 0, away.Name)
	if final and final.penaltyHome then
		scoreLine.Text ..= string.format("  (t.a.b. %d - %d)", final.penaltyHome, final.penaltyAway or 0)
	end
	starTitle.Visible, card.frame.Visible, starNote.Visible = star ~= nil, star ~= nil, star ~= nil
	if star then
		card.update({
			name = star.name,
			number = star.number,
			color = TeamIdentity.get(star.team).Color,
			card = star.card,
		})
		starNote.Text = string.format("NOTE  %.1f", star.rating or 0)
		local owner = Actors.byUserId(star.id)
		card.show(owner and owner.Character)
	end
	openLater()
end

local function showMine(payload)
	local result = RESULT[payload.result] or RESULT.Draw
	title.Text, title.TextColor3 = result[1], result[2]
	myNote.Text = string.format("TA NOTE  %.1f", payload.rating or 0)
	local gains = {}
	if (payload.xp or 0) > 0 then
		table.insert(gains, "+" .. UIKit.formatNumber(payload.xp) .. " XP")
	end
	if payload.leveledUp then
		table.insert(gains, string.format("NIVEAU %d ATTEINT !", payload.level or 0))
	end
	if (payload.credits or 0) > 0 then
		table.insert(gains, string.format("+%d pièces", payload.credits))
	end
	myXP.Text = table.concat(gains, "   ·   ")
	if not payload.valid then
		myDetails.Text = "Une seule équipe sur le terrain : match non compté."
	elseif not payload.eligible then
		myDetails.Text = "Arrivé trop tard : seules tes actions sont comptées."
	elseif payload.guest then
		myDetails.Text = "Sauvegarde indisponible : progression non enregistrée."
	elseif typeof(payload.rewards) == "table" and #payload.rewards > 0 then
		myDetails.Text = "Débloqué : " .. table.concat(payload.rewards, " · ")
	elseif payload.motm then
		myDetails.Text = "Tu es l'homme du match !"
	end
end

Remotes.MatchNotify.OnClientEvent:Connect(function(eventName, payload)
	if typeof(payload) ~= "table" then
		return
	end
	if eventName == "FullTime" then
		reset()
		final = payload
	elseif eventName == "MatchSummary" then
		showSummary(payload)
	elseif eventName == "MatchReport" and not payload.referee then
		showMine(payload)
	elseif eventName == "CareerMatchEnd" and typeof(payload.result) == "table" then
		myDetails.Text = tostring(payload.result.Message)
	elseif eventName == "ClubMatchEnd" then
		local credits = payload.credits or 0
		myDetails.Text = tostring(payload.message)
			.. (credits > 0 and string.format("  ·  ton club te verse %d pièces", credits) or "")
	elseif eventName == "MatchStart" or eventName == "ModeChanged" then
		close()
	end
end)
