--[[
	CareerPanel (LocalScript) — StarterGui/CareerUI (ScreenGui, ResetOnSpawn = false)/CareerPanel
	Menu CARRIÈRE PRO :
	  - création : nation et petit club de départ
	  - semaine : deux activités, un évènement de temps en temps, puis le match
	  - trois façons de jouer le match : actions décisives, match entier, résultat simulé
	  - classement, dernier match, palmarès, offres de transfert
	Le client affiche la carrière reçue dans la fiche (ProfileSync) et n'envoie que des demandes (CareerAction).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = require(Modules:WaitForChild("Remotes"))
local UIKit = require(Modules:WaitForChild("UIKit"))
local CareerDefinitions = require(Modules:WaitForChild("CareerDefinitions"))
local FlagBuilder = require(Modules:WaitForChild("FlagBuilder"))
local NationData = require(Modules:WaitForChild("NationData"))

local C = UIKit.Colors
local LEFT, TOP = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top

local isOpen = false
local chosenNation, chosenTeam = "FRA", NationData.SmallTowns[1].id
local confirmRetire = false
local refresh

local root = UIKit.makeRoot(script.Parent)
local panel, content, closeButton = UIKit.makePanel(root, "CARRIÈRE PRO", UDim2.fromOffset(1120, 640))
local message = UIKit.text({
	Position = UDim2.fromOffset(330, 20),
	Size = UDim2.new(1, -400, 0, 22),
	Font = Enum.Font.GothamMedium,
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Right,
	Parent = panel,
})

---------------------------------------------------------------- Briques

local function label(parent, y, height, text, props)
	local all = {
		Position = UDim2.fromOffset(14, y),
		Size = UDim2.new(1, -28, 0, height),
		Text = text,
		TextXAlignment = LEFT,
		Parent = parent,
	}
	for key, value in props or {} do
		all[key] = value
	end
	return UIKit.text(all)
end

local function block(parent, x, y, width, height)
	return UIKit.create("Frame", {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = C.Card,
		Parent = parent,
	}, { UIKit.corner(12) })
end

local function bar(parent, y, name, value, max, color)
	UIKit.text({
		Position = UDim2.fromOffset(14, y),
		Size = UDim2.new(0.62, -14, 0, 14),
		Font = Enum.Font.GothamMedium,
		TextColor3 = C.Muted,
		Text = name,
		TextXAlignment = LEFT,
		Parent = parent,
	})
	UIKit.text({
		Position = UDim2.new(0.62, 0, 0, y),
		Size = UDim2.new(0.38, -14, 0, 14),
		Text = tostring(value),
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = parent,
	})
	local track = UIKit.create("Frame", {
		Position = UDim2.fromOffset(14, y + 17),
		Size = UDim2.new(1, -28, 0, 5),
		BackgroundColor3 = C.CardLight,
		Parent = parent,
	}, { UIKit.corner(3) })
	UIKit.create("Frame", {
		Size = UDim2.fromScale(math.clamp(value / max, 0.02, 1), 1),
		BackgroundColor3 = color,
		Parent = track,
	}, { UIKit.corner(3) })
end

local function action(parent, props, ...)
	local args = { ... }
	props.Parent = parent
	props.TextSize = props.TextSize or 16
	local b = UIKit.button(props)
	b.Activated:Connect(function()
		message.Text = ""
		Remotes.CareerAction:FireServer(table.unpack(args))
	end)
	return b
end

local function teamName(id)
	return CareerDefinitions.teamName(id)
end

---------------------------------------------------------------- Création

local function showCreation()
	label(content, 0, 26, "Tu as 17 ans. Un petit club te donne ta chance.", { Position = UDim2.fromOffset(0, 0) })
	label(content, 34, 16, "TA NATION", { Position = UDim2.fromOffset(0, 38), TextColor3 = C.Muted })
	local nations = UIKit.scroll({
		Position = UDim2.fromOffset(0, 60),
		Size = UDim2.new(0.5, -10, 1, -130),
		Parent = content,
	})
	UIKit.create("UIGridLayout", {
		CellSize = UDim2.new(0.5, -8, 0, 40),
		CellPadding = UDim2.fromOffset(6, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = nations,
	})
	local function choice(parent, order, team, selected, pick)
		local b = UIKit.button({
			LayoutOrder = order,
			BackgroundColor3 = selected and C.Accent or C.Card,
			Text = team.name,
			TextSize = 17,
			TextXAlignment = LEFT,
			Parent = parent,
		})
		b:FindFirstChildOfClass("UIPadding").PaddingLeft = UDim.new(0, 48)
		FlagBuilder.create(team.id, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, -38, 0.5, 0),
			Size = UDim2.fromOffset(30, 20),
			Parent = b,
		})
		b.Activated:Connect(function()
			pick(team.id)
			refresh()
		end)
	end
	for order, nation in NationData.Nations do
		choice(nations, order, nation, nation.id == chosenNation, function(id)
			chosenNation = id
		end)
	end
	UIKit.text({
		Position = UDim2.new(0.5, 10, 0, 38),
		Size = UDim2.new(0.5, -10, 0, 16),
		TextColor3 = C.Muted,
		Text = "TON PREMIER CLUB (DIVISION 3)",
		TextXAlignment = LEFT,
		Parent = content,
	})
	local clubs = UIKit.create("Frame", {
		Position = UDim2.new(0.5, 10, 0, 60),
		Size = UDim2.new(0.5, -10, 1, -130),
		BackgroundTransparency = 1,
		Parent = content,
	}, {
		UIKit.create("UIGridLayout", {
			CellSize = UDim2.new(0.5, -8, 0, 52),
			CellPadding = UDim2.fromOffset(6, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for order, team in NationData.SmallTowns do
		choice(clubs, order, team, team.id == chosenTeam, function(id)
			chosenTeam = id
		end)
	end
	action(content, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(420, 52),
		BackgroundColor3 = C.Green,
		TextColor3 = C.Dark,
		Text = "SIGNER MON PREMIER CONTRAT",
		TextSize = 20,
	}, "Create", chosenNation, chosenTeam)
end

---------------------------------------------------------------- Colonne du joueur

local function showPlayer(career)
	local card = block(content, 0, 0, 270, 560)
	FlagBuilder.create(career.Nation, {
		Position = UDim2.fromOffset(14, 14),
		Size = UDim2.fromOffset(42, 28),
		Parent = card,
	})
	label(card, 12, 20, teamName(career.Team), { Position = UDim2.fromOffset(66, 12), Size = UDim2.new(1, -80, 0, 20) })
	label(card, 34, 14, CareerDefinitions.divisionOf(career.Team).name, {
		Position = UDim2.fromOffset(66, 34),
		Size = UDim2.new(1, -80, 0, 14),
		TextColor3 = C.Muted,
	})
	label(card, 58, 34, tostring(CareerDefinitions.overall(career)), {
		Font = Enum.Font.GothamBlack,
		TextColor3 = C.Gold,
		Size = UDim2.fromOffset(56, 34),
	})
	label(card, 0, 0, string.format("%d ans · saison %d", career.Age, career.Season), {
		Position = UDim2.fromOffset(76, 58),
		Size = UDim2.new(1, -90, 0, 16),
	})
	label(card, 0, 0, string.format("%s € par match", UIKit.formatNumber(CareerDefinitions.salary(career))), {
		Position = UDim2.fromOffset(76, 78),
		Size = UDim2.new(1, -90, 0, 14),
		TextColor3 = C.Muted,
	})
	local y = 108
	for _, skill in CareerDefinitions.Skills do
		bar(card, y, skill.name, career[skill.id], 99, C.Accent)
		y += 30
	end
	y += 10
	for _, life in CareerDefinitions.Life do
		local value = career[life.id]
		bar(card, y, life.name, value, 100, value < 30 and C.Red or value < 60 and C.Gold or C.Green)
		y += 30
	end
	y += 6
	label(card, y, 16, "Compte en banque : " .. UIKit.formatNumber(career.Money) .. " €", { TextColor3 = C.Gold })
	label(
		card,
		y + 22,
		14,
		string.format("%d match(s) · %d but(s) · %d passe(s)", career.Matches, career.Goals, career.Assists),
		{ TextColor3 = C.Muted }
	)
	label(card, y + 40, 14, string.format("%d sélection(s) · %d trophée(s)", career.Caps, #career.Trophies), {
		TextColor3 = C.Muted,
	})
	local leave = UIKit.button({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 14, 1, -12),
		Size = UDim2.new(1, -28, 0, 28),
		BackgroundColor3 = confirmRetire and C.Red or C.CardLight,
		TextColor3 = confirmRetire and C.White or C.Muted,
		Text = confirmRetire and "CONFIRMER : TOUT RECOMMENCER" or "Terminer cette carrière",
		Parent = card,
	})
	leave.Activated:Connect(function()
		if confirmRetire then
			Remotes.CareerAction:FireServer("Retire")
		end
		confirmRetire = not confirmRetire
		refresh()
	end)
end

---------------------------------------------------------------- Colonne centrale

local function showEvent(career)
	local event = CareerDefinitions.Events[career.Event]
	local card = block(content, 286, 196, 470, 364)
	label(card, 22, 26, event.title, { Font = Enum.Font.GothamBlack, TextColor3 = C.Gold })
	label(card, 58, 60, event.text, { TextSize = 18, TextWrapped = true, TextYAlignment = TOP })
	for index, choice in event.choices do
		action(card, {
			Position = UDim2.fromOffset(14, 140 + (index - 1) * 66),
			Size = UDim2.new(1, -28, 0, 54),
			Text = choice.name,
		}, "Event", index)
	end
end

local function showWeek(career)
	local card = block(content, 286, 196, 470, 364)
	label(card, 14, 18, "TA SEMAINE")
	label(
		card,
		36,
		14,
		career.Week > 0 and string.format("Encore %d activité(s) avant le match", career.Week)
			or "Semaine terminée : place au match",
		{ TextColor3 = C.Muted }
	)
	local grid = UIKit.create("Frame", {
		Position = UDim2.fromOffset(14, 62),
		Size = UDim2.new(1, -28, 1, -74),
		BackgroundTransparency = 1,
		Parent = card,
	}, {
		UIKit.create("UIGridLayout", {
			CellSize = UDim2.new(0.5, -4, 0, 66),
			CellPadding = UDim2.fromOffset(8, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for order, activity in CareerDefinitions.Activities do
		local b = UIKit.button({
			LayoutOrder = order,
			BackgroundColor3 = career.Week > 0 and C.CardLight or C.Dark,
			Text = "",
			Parent = grid,
		})
		UIKit.text({
			Position = UDim2.fromOffset(2, 4),
			Size = UDim2.new(1, -4, 0, 18),
			Text = activity.name,
			TextColor3 = career.Week > 0 and C.White or C.Muted,
			TextXAlignment = LEFT,
			Parent = b,
		})
		UIKit.text({
			Position = UDim2.fromOffset(2, 28),
			Size = UDim2.new(1, -4, 0, 14),
			Font = Enum.Font.GothamMedium,
			TextColor3 = C.Muted,
			Text = activity.effect,
			TextXAlignment = LEFT,
			Parent = b,
		})
		b.Activated:Connect(function()
			message.Text = ""
			Remotes.CareerAction:FireServer("Activity", activity.id)
		end)
	end
end

local function showFixture(career)
	local fixture = CareerDefinitions.fixture(career)
	local card = block(content, 286, 0, 470, 184)
	label(card, 12, 16, NationData.upper(fixture.title), { TextColor3 = C.Muted })
	for index, id in { fixture.home, fixture.away } do
		local home = index == 1
		FlagBuilder.create(id, {
			AnchorPoint = Vector2.new(home and 0 or 1, 0),
			Position = UDim2.new(home and 0 or 1, home and 14 or -14, 0, 42),
			Size = UDim2.fromOffset(42, 28),
			Parent = card,
		})
		UIKit.text({
			AnchorPoint = Vector2.new(home and 0 or 1, 0),
			Position = UDim2.new(home and 0 or 1, home and 64 or -64, 0, 44),
			Size = UDim2.fromOffset(140, 24),
			Font = Enum.Font.GothamBlack,
			Text = teamName(id),
			TextXAlignment = home and LEFT or Enum.TextXAlignment.Right,
			Parent = card,
		})
	end
	UIKit.text({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 46),
		Size = UDim2.fromOffset(40, 20),
		TextColor3 = C.Muted,
		Text = "VS",
		Parent = card,
	})
	local bench = CareerDefinitions.onBench(career)
	label(
		card,
		80,
		14,
		bench and "Le coach te laisse sur le banc : tu entreras en cours de match." or "Tu es titulaire.",
		{ TextColor3 = bench and C.Red or C.Green }
	)
	for index, info in
		{
			{ "Moments", "ACTIONS DÉCISIVES", "environ 3 min", C.Accent },
			{ "Match", "MATCH ENTIER", "4 min, 5 contre 5", C.Green },
			{ "Simulate", "SIMULER", "résultat immédiat", C.CardLight },
		}
	do
		local b = action(card, {
			Position = UDim2.new((index - 1) / 3, index == 1 and 14 or 7, 0, 106),
			Size = UDim2.new(1 / 3, -18, 0, 44),
			BackgroundColor3 = info[4],
			TextColor3 = index == 2 and C.Dark or C.White,
			Text = info[2],
			TextSize = 13,
		}, "Play", info[1])
		UIKit.text({
			Position = UDim2.new((index - 1) / 3, index == 1 and 14 or 7, 0, 154),
			Size = UDim2.new(1 / 3, -18, 0, 14),
			Font = Enum.Font.GothamMedium,
			TextColor3 = C.Muted,
			Text = info[3],
			Parent = b.Parent,
		})
	end
end

local function showTransfers(career)
	local card = block(content, 286, 0, 470, 560)
	label(card, 14, 24, "MARCHÉ DES TRANSFERTS", { Font = Enum.Font.GothamBlack })
	label(
		card,
		44,
		16,
		string.format("Ta note moyenne cette saison : %.1f", CareerDefinitions.average(career)),
		{ TextColor3 = C.Gold }
	)
	local y = 74
	if #career.Offers == 0 then
		label(card, y, 40, "Aucune offre cette fois. Une moyenne de 7 attire les recruteurs.", {
			TextSize = 16,
			TextWrapped = true,
			TextColor3 = C.Muted,
			TextYAlignment = TOP,
		})
		y += 60
	end
	for _, offer in career.Offers do
		local row = UIKit.create("Frame", {
			Position = UDim2.fromOffset(14, y),
			Size = UDim2.new(1, -28, 0, 108),
			BackgroundColor3 = C.CardLight,
			Parent = card,
		}, { UIKit.corner(10) })
		FlagBuilder.create(offer.Id, {
			Position = UDim2.fromOffset(12, 12),
			Size = UDim2.fromOffset(42, 28),
			Parent = row,
		})
		label(row, 10, 20, teamName(offer.Id), { Position = UDim2.fromOffset(66, 10), Size = UDim2.new(1, -80, 0, 20) })
		label(
			row,
			32,
			14,
			string.format(
				"%s · %s € par match",
				CareerDefinitions.divisionOf(offer.Id).name,
				UIKit.formatNumber(offer.Salary)
			),
			{ Position = UDim2.fromOffset(66, 32), Size = UDim2.new(1, -80, 0, 14), TextColor3 = C.Muted }
		)
		action(row, {
			Position = UDim2.fromOffset(12, 60),
			Size = UDim2.new(0.5, -18, 0, 36),
			BackgroundColor3 = C.Green,
			TextColor3 = C.Dark,
			Text = "SIGNER",
		}, "Sign", offer.Id)
		if not offer.Asked then
			action(row, {
				Position = UDim2.new(0.5, 6, 0, 60),
				Size = UDim2.new(0.5, -18, 0, 36),
				Text = "DEMANDER +30 %",
			}, "Negotiate", offer.Id)
		end
		y += 118
	end
	action(card, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 14, 1, -14),
		Size = UDim2.new(1, -28, 0, 44),
		BackgroundColor3 = C.Accent,
		Text = "RESTER À " .. NationData.upper(teamName(career.Team)),
	}, "Sign", career.Team)
end

---------------------------------------------------------------- Colonne de droite

local function showTable(career)
	local card = block(content, 772, 0, 300, 270)
	label(card, 12, 16, NationData.upper(CareerDefinitions.divisionOf(career.Team).name), { TextColor3 = C.Muted })
	for index, row in CareerDefinitions.standings(career) do
		local mine = row.Id == career.Team
		local color = mine and C.Gold or C.White
		local y = 36 + (index - 1) * 28
		label(card, y, 16, string.format("%d  %s", index, teamName(row.Id)), {
			TextColor3 = color,
			Size = UDim2.new(0.66, -14, 0, 16),
		})
		UIKit.text({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -14, 0, y),
			Size = UDim2.fromOffset(90, 16),
			TextColor3 = color,
			Text = string.format("%d pts  %+d", row.Points, row.Diff),
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = card,
		})
	end
end

local function showLast(career)
	local card = block(content, 772, 282, 300, 278)
	local last = career.LastResult
	if not last then
		label(card, 14, 16, "PALMARÈS", { TextColor3 = C.Muted })
		local text = #career.Trophies > 0 and table.concat(career.Trophies, "\n")
			or "Ta vitrine est vide. Pour l'instant."
		label(card, 40, 220, text, { TextSize = 15, TextWrapped = true, TextYAlignment = TOP })
		return
	end
	label(card, 14, 16, "DERNIER MATCH", { TextColor3 = C.Muted })
	label(
		card,
		38,
		22,
		string.format("%s %d - %d %s", teamName(last.Home), last.For, last.Against, teamName(last.Away))
	)
	label(card, 70, 40, string.format("%.1f", last.Note), {
		Font = Enum.Font.GothamBlack,
		TextColor3 = last.Note >= 7 and C.Green or last.Note < 6 and C.Red or C.Gold,
		Size = UDim2.fromOffset(80, 40),
	})
	label(card, 0, 0, string.format("%d but(s), %d passe(s)", last.Goals, last.Assists), {
		Position = UDim2.fromOffset(100, 72),
		Size = UDim2.new(1, -114, 0, 16),
	})
	label(card, 0, 0, "+" .. UIKit.formatNumber(last.Pay) .. " €", {
		Position = UDim2.fromOffset(100, 94),
		Size = UDim2.new(1, -114, 0, 16),
		TextColor3 = C.Gold,
	})
	label(card, 126, 60, last.Message, { TextSize = 15, TextWrapped = true, TextYAlignment = TOP })
	local count = #career.Trophies
	label(card, 206, 14, "PALMARÈS", { TextColor3 = C.Muted })
	label(
		card,
		226,
		40,
		count > 0 and career.Trophies[count] .. (count > 1 and string.format("\net %d autre(s)", count - 1) or "")
			or "Aucun trophée pour l'instant",
		{ TextSize = 14, TextWrapped = true, TextYAlignment = TOP }
	)
end

---------------------------------------------------------------- Affichage

function refresh()
	if not isOpen then
		return
	end
	UIKit.clear(content)
	local profile = UIKit.getProfile()
	if not profile then
		label(content, 20, 20, "Chargement de ton profil...")
		return
	end
	local career = profile.Career
	if typeof(career) ~= "table" then
		showCreation()
		return
	end
	showPlayer(career)
	if career.Phase == "transfers" then
		showTransfers(career)
	else
		showFixture(career)
		if career.Event then
			showEvent(career)
		else
			showWeek(career)
		end
	end
	showTable(career)
	showLast(career)
end

Remotes.MatchNotify.OnClientEvent:Connect(function(eventName, payload)
	if eventName == "CareerReply" and typeof(payload) == "table" then
		message.Text = tostring(payload.message or "")
		message.TextColor3 = payload.ok and C.Green or C.Red
	elseif eventName == "MatchStart" then
		UIKit.close("Career")
	end
end)
UIKit.onProfile(refresh)

local function setOpen(open)
	isOpen = open
	panel.Visible = open
	confirmRetire = false
	if open then
		message.Text = ""
		Remotes.ProfileRequest:FireServer()
		refresh()
	end
end
closeButton.Activated:Connect(function()
	UIKit.close("Career")
end)
UIKit.registerPanel("Career", setOpen)
