--[[
	ClubPanel (LocalScript) — StarterGui/ClubUI (ScreenGui, ResetOnSpawn = false)/ClubPanel
	Menu CLUB DE PROS :
	  - sans club : invitations reçues, création (licence, nom, sigle, maillot)
	  - avec un club : saison, coupe du week-end, file d'attente, membres, invitations, maillot
	Le serveur (ClubManager) envoie la fiche du club (ClubData) ; le client n'envoie que des demandes.
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Config = require(Modules:WaitForChild("Config"))
local Remotes = require(Modules:WaitForChild("Remotes"))
local UIKit = require(Modules:WaitForChild("UIKit"))
local ClubDefinitions = require(Modules:WaitForChild("ClubDefinitions"))
local FlagBuilder = require(Modules:WaitForChild("FlagBuilder"))
local NationData = require(Modules:WaitForChild("NationData"))

local player = Players.LocalPlayer
local C = UIKit.Colors
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local isOpen = false
local state = nil -- dernier ClubData
local view = "Club" -- "Club" | "Kit"
local confirm = nil -- action dangereuse en attente d'un second clic
local form = { name = "", tag = "", kit = ClubDefinitions.Kits[1], invite = "" }
local refresh

local root = UIKit.makeRoot(script.Parent)
local panel, content, closeButton = UIKit.makePanel(root, "CLUB DE PROS", UDim2.fromOffset(1120, 640))
local message = UIKit.text({
	Position = UDim2.fromOffset(330, 20),
	Size = UDim2.new(1, -400, 0, 22),
	Font = Enum.Font.GothamMedium,
	Text = "",
	TextXAlignment = RIGHT,
	Parent = panel,
})

---------------------------------------------------------------- Briques

local function send(...)
	message.Text = ""
	Remotes.ClubAction:FireServer(...)
end

local function block(x, y, width, height)
	return UIKit.create("Frame", {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = C.Card,
		Parent = content,
	}, { UIKit.corner(12) })
end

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

local function button(parent, x, y, width, height, text, color, onClick)
	local b = UIKit.button({
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = color or C.CardLight,
		TextColor3 = (color == C.Green or color == C.Gold) and C.Dark or C.White,
		Text = text,
		TextSize = 16,
		Selectable = true,
		Parent = parent,
	})
	b.Activated:Connect(onClick)
	return b
end

local function input(parent, x, y, width, placeholder, key)
	local box = UIKit.create("TextBox", {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(width, 40),
		BackgroundColor3 = C.CardLight,
		TextColor3 = C.White,
		PlaceholderText = placeholder,
		PlaceholderColor3 = C.Muted,
		Font = Enum.Font.GothamMedium,
		TextSize = 17,
		TextXAlignment = LEFT,
		ClearTextOnFocus = false,
		Text = form[key],
		Parent = parent,
	}, { UIKit.corner(8), UIKit.create("UIPadding", { PaddingLeft = UDim.new(0, 12) }) })
	box:GetPropertyChangedSignal("Text"):Connect(function()
		form[key] = box.Text
	end)
	return box
end

-- Premier clic : demande confirmation ; second clic : exécute
local function dangerous(parent, x, y, width, height, text, id, ...)
	local args = { ... }
	button(parent, x, y, width, height, confirm == id and "CONFIRMER ?" or text, Color3.fromRGB(90, 30, 30), function()
		if confirm == id then
			confirm = nil
			send(table.unpack(args))
		else
			confirm = id
			refresh()
		end
	end)
end

local function kitGrid(parent, x, y, width, height, selected, pick)
	local grid = UIKit.scroll({
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(width, height),
		Parent = parent,
	})
	UIKit.create("UIGridLayout", {
		CellSize = UDim2.fromOffset(math.floor((width - 10) / 4) - 8, 46),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = grid,
	})
	for order, kitId in ClubDefinitions.Kits do
		local b = UIKit.button({
			LayoutOrder = order,
			BackgroundColor3 = kitId == selected and C.Accent or C.CardLight,
			Text = NationData.ById[kitId].name,
			TextSize = 14,
			TextXAlignment = LEFT,
			Parent = grid,
		})
		b:FindFirstChildOfClass("UIPadding").PaddingLeft = UDim.new(0, 44)
		FlagBuilder.create(kitId, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, -36, 0.5, 0),
			Size = UDim2.fromOffset(28, 19),
			Parent = b,
		})
		b.Activated:Connect(function()
			pick(kitId)
		end)
	end
end

local function clock(seconds)
	seconds = math.max(0, math.floor(seconds))
	local days, hours = seconds // 86400, (seconds % 86400) // 3600
	return days > 0 and string.format("%d j %d h", days, hours)
		or string.format("%d h %02d", hours, (seconds % 3600) // 60)
end

---------------------------------------------------------------- Sans club

local function showWithout()
	local left = block(0, 0, 330, 560)
	label(left, 16, 14, 298, 22, "Invitations reçues")
	if #state.invites == 0 then
		label(left, 16, 48, 298, 16, "Aucune pour l'instant.", C.Muted, Enum.Font.GothamMedium)
	end
	for index, invite in state.invites do
		local y = 48 + (index - 1) * 98
		local card = UIKit.create("Frame", {
			Position = UDim2.fromOffset(12, y),
			Size = UDim2.fromOffset(306, 90),
			BackgroundColor3 = C.CardLight,
			Parent = left,
		}, { UIKit.corner(10) })
		label(card, 12, 8, 282, 20, string.format("%s  [%s]", tostring(invite.Name), tostring(invite.Tag)))
		label(card, 12, 30, 282, 15, "de " .. tostring(invite.By), C.Muted, Enum.Font.GothamMedium)
		button(card, 12, 52, 170, 30, "REJOINDRE", C.Green, function()
			send("Accept", invite.Id)
		end)
		button(card, 190, 52, 104, 30, "REFUSER", C.Card, function()
			send("Decline", invite.Id)
		end)
	end

	local right = block(346, 0, 726, 560)
	label(right, 20, 14, 680, 26, "Fonde ton club", C.White, Enum.Font.GothamBlack)
	label(
		right,
		20,
		44,
		680,
		16,
		"20 membres maximum, 5 divisions, une coupe chaque week-end, contre des clubs d'autres serveurs.",
		C.Muted,
		Enum.Font.GothamMedium
	)
	input(right, 20, 76, 440, "Nom du club (3 à 20 caractères)", "name")
	input(right, 472, 76, 234, "Sigle (2 à 4 lettres)", "tag")
	label(right, 20, 128, 680, 16, "MODÈLE DE MAILLOT", C.Muted)
	kitGrid(right, 20, 150, 686, 330, form.kit, function(kitId)
		form.kit = kitId
		refresh()
	end)
	local profile = UIKit.getProfile()
	local licences = profile and profile.ClubLicences or 0
	local product = Config.Shop.ClubLicence
	if licences > 0 or RunService:IsStudio() then
		button(right, 20, 496, 686, 48, "CRÉER LE CLUB", C.Green, function()
			send("Create", form.name, form.tag, form.kit)
		end).TextSize =
			20
	elseif product.productId ~= 0 then
		button(right, 20, 496, 686, 48, string.format("LICENCE DE CLUB  ·  %d R$", product.robux), C.Accent, function()
			MarketplaceService:PromptProductPurchase(player, product.productId)
		end).TextSize =
			20
	else
		label(right, 20, 510, 686, 20, "La création de club ouvrira bientôt.", C.Muted)
	end
end

---------------------------------------------------------------- Avec un club

local function playCard(y, kind, title, line, color, enabled)
	local card = block(326, y, 330, 132)
	label(card, 16, 12, 298, 24, title, C.White, Enum.Font.GothamBlack)
	label(card, 16, 40, 298, 16, line, C.Muted, Enum.Font.GothamMedium)
	local waiting = state.ready and state.ready.kind == kind
	if waiting then
		button(card, 16, 70, 298, 46, string.format("%d PRÊT(S)  ·  ANNULER", state.ready.count), C.Gold, function()
			send("Unready")
		end)
	elseif enabled and not state.ready then
		button(card, 16, 70, 298, 46, "JOUER", color, function()
			send("Ready", kind)
		end)
	else
		label(card, 16, 84, 298, 18, enabled and "Déjà en file dans l'autre épreuve" or "Fermée", C.Muted)
	end
end

local function memberRow(list, order, member, club)
	local row = UIKit.create("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, -8, 0, 38),
		BackgroundColor3 = member.UserId == player.UserId and C.CardLight or C.Dark,
		Parent = list,
	}, { UIKit.corner(8) })
	label(row, 12, 10, 130, 18, member.Name)
	local roleColor = member.Role == "President" and C.Gold or member.Role == "Captain" and C.Accent or C.Muted
	label(row, 146, 12, 66, 14, ClubDefinitions.RoleNames[member.Role] or "", roleColor)
	label(
		row,
		202,
		12,
		62,
		14,
		string.format("%d m · %d b", member.Matches, member.Goals),
		C.Muted,
		Enum.Font.GothamMedium,
		RIGHT
	)
	if member.UserId == player.UserId then
		return
	end
	if state.role == "President" then
		button(row, 270, 5, 30, 28, member.Role == "Captain" and "▼" or "▲", C.CardLight, function()
			send("Role", member.UserId, member.Role == "Captain" and "Player" or "Captain")
		end)
	end
	if state.role == "President" or (state.role == "Captain" and member.Role == "Player") then
		local id = "kick" .. member.UserId
		button(row, 306, 5, 60, 28, confirm == id and "SÛR ?" or "Exclure", Color3.fromRGB(90, 30, 30), function()
			if confirm == id then
				confirm = nil
				send("Kick", member.UserId)
			else
				confirm = id
				refresh()
			end
		end).TextSize =
			13
	end
	return club
end

local function showClub()
	local club = state.club
	local left = block(0, 0, 310, 560)
	FlagBuilder.create(club.Kit, {
		Position = UDim2.fromOffset(16, 18),
		Size = UDim2.fromOffset(54, 36),
		Parent = left,
	})
	label(left, 82, 14, 214, 26, club.Name, C.White, Enum.Font.GothamBlack)
	label(left, 82, 42, 214, 16, string.format("[%s]  ·  %d membres / 20", club.Tag, #state.members), C.Muted)
	label(left, 16, 78, 278, 30, "Division " .. club.Division, C.Gold, Enum.Font.GothamBlack)
	label(
		left,
		16,
		112,
		278,
		16,
		string.format("Saison %d  ·  match %d / %d", club.Season, club.Played, ClubDefinitions.SeasonMatches),
		C.Muted
	)
	-- Points de la saison, avec les seuils de maintien et de montée
	local maximum = ClubDefinitions.SeasonMatches * 3
	local track = UIKit.create("Frame", {
		Position = UDim2.fromOffset(16, 146),
		Size = UDim2.fromOffset(278, 12),
		BackgroundColor3 = C.CardLight,
		Parent = left,
	}, { UIKit.corner(6) })
	UIKit.create("Frame", {
		Size = UDim2.fromScale(math.clamp(club.Points / maximum, 0.02, 1), 1),
		BackgroundColor3 = club.Points >= ClubDefinitions.PromotionPoints and C.Green or C.Accent,
		Parent = track,
	}, { UIKit.corner(6) })
	for _, limit in { ClubDefinitions.SafePoints, ClubDefinitions.PromotionPoints } do
		UIKit.create("Frame", {
			Position = UDim2.new(limit / maximum, -1, 0, -4),
			Size = UDim2.new(0, 2, 1, 8),
			BackgroundColor3 = C.White,
			Parent = track,
		})
	end
	label(left, 16, 168, 278, 18, string.format("%d points", club.Points))
	label(
		left,
		16,
		190,
		278,
		15,
		string.format(
			"Maintien : %d  ·  %s : %d",
			ClubDefinitions.SafePoints,
			club.Division == 1 and "titre" or "montée",
			ClubDefinitions.PromotionPoints
		),
		C.Muted,
		Enum.Font.GothamMedium
	)
	label(left, 16, 226, 278, 18, string.format("%d V   %d N   %d D", club.Wins, club.Draws, club.Losses))
	label(left, 16, 250, 278, 16, string.format("%d titre(s)  ·  %d coupe(s)", club.Titles, club.Cups), C.Gold)
	if club.LastMatch then
		local last = club.LastMatch
		label(left, 16, 290, 278, 14, "DERNIER MATCH", C.Muted)
		label(left, 16, 310, 278, 18, string.format("%d - %d  %s", last.For, last.Against, last.Opponent))
		label(left, 16, 332, 278, 16, last.Message, last.Won and C.Green or C.Muted, Enum.Font.GothamMedium)
	end
	if ClubDefinitions.can(state.role, "Kit") then
		button(left, 16, 456, 278, 38, "CHANGER DE MAILLOT", C.CardLight, function()
			view = "Kit"
			refresh()
		end)
	end
	dangerous(left, 16, 504, 278, 38, "QUITTER LE CLUB", "leave", "Leave")

	local level = math.floor(ClubDefinitions.level(club.Division) * 100)
	playCard(
		0,
		"League",
		"CHAMPIONNAT",
		string.format("L'ordinateur complète l'équipe (niveau %d)", level),
		C.Accent,
		true
	)
	local open, _, limit = ClubDefinitions.cupStatus(os.time())
	local can, round = ClubDefinitions.cupEntry(club, os.time())
	local line = not open and "Ouvre dans " .. clock(limit - os.time())
		or can and string.format("%s  ·  ferme dans %s", round, clock(limit - os.time()))
		or round
	playCard(144, "Cup", "COUPE DU WEEK-END", line, C.Gold, can or RunService:IsStudio())
	local help = block(326, 288, 330, 272)
	label(help, 16, 14, 298, 18, "Comment ça marche")
	local lines = {
		"Prévenez-vous : 20 s pour se joindre à la file.",
		"Jusqu'à 5 joueurs du club dans le match.",
		"Adversaire : un club d'un autre serveur,",
		"de votre division ou presque.",
		"Personne en ligne ? En divisions 5 à 3,",
		"une équipe ordinateur vient vous défier.",
		string.format("Victoire : +%d crédits chacun.", ClubDefinitions.Rewards.Win),
		string.format("Coupe gagnée : +%d crédits chacun.", ClubDefinitions.Rewards.Cup),
	}
	for index, text in lines do
		local row = label(help, 16, 18 + index * 27, 298, 16, text, C.Muted, Enum.Font.GothamMedium)
		row.TextScaled, row.TextSize = false, 13
	end

	local right = block(672, 0, 400, 560)
	label(right, 16, 14, 368, 20, "Membres")
	local canInvite = ClubDefinitions.can(state.role, "Invite")
	local list = UIKit.scroll({
		Position = UDim2.fromOffset(6, 44),
		Size = UDim2.fromOffset(392, canInvite and 452 or 504),
		Parent = right,
	})
	UIKit.create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	for order, member in state.members do
		memberRow(list, order, member)
	end
	if canInvite then
		input(right, 14, 508, 250, "Nom d'utilisateur", "invite")
		button(right, 274, 508, 112, 40, "INVITER", C.Green, function()
			send("Invite", form.invite)
		end)
	end
end

local function showKits()
	local card = block(0, 0, 1072, 560)
	label(card, 20, 16, 600, 24, "Le maillot du club")
	button(card, 900, 12, 152, 34, "RETOUR", C.CardLight, function()
		view = "Club"
		refresh()
	end)
	kitGrid(card, 20, 60, 1032, 480, state.club.Kit, function(kitId)
		view = "Club"
		send("Kit", kitId)
	end)
end

function refresh()
	if not isOpen then
		return
	end
	UIKit.clear(content)
	if not state then
		label(content, 0, 240, 1072, 24, "Chargement...", C.Muted, nil, Enum.TextXAlignment.Center)
	elseif not state.club then
		showWithout()
	elseif view == "Kit" then
		showKits()
	else
		showClub()
	end
end

---------------------------------------------------------------- Réponses du serveur

Remotes.MatchNotify.OnClientEvent:Connect(function(eventName, payload)
	if typeof(payload) ~= "table" then
		return
	end
	if eventName == "ClubData" then
		state = payload
		refresh()
	elseif eventName == "ClubReply" then
		message.Text = tostring(payload.message or "")
		message.TextColor3 = payload.ok and C.Green or C.Red
	end
end)
-- Seulement quand le nombre de licences change : la saisie en cours n'est pas interrompue
local knownLicences = 0
UIKit.onProfile(function(profile)
	if (profile.ClubLicences or 0) ~= knownLicences then
		knownLicences = profile.ClubLicences or 0
		refresh()
	end
end)

local function setOpen(open)
	isOpen = open
	panel.Visible = open
	if open then
		message.Text, view, confirm = "", "Club", nil
		refresh()
		Remotes.ClubAction:FireServer("Refresh")
	end
end
closeButton.Activated:Connect(function()
	setOpen(false)
end)
UIKit.registerPanel("Club", setOpen)
