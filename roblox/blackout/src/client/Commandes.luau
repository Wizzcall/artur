-- Boutons tactiles, sprint et invites d'interaction.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Style = require(script.Parent:WaitForChild("Style"))

local Commandes = {}
Commandes.sprint = false
Commandes.accroupi = false
Commandes.retient = false

local TACTILE = UserInputService.TouchEnabled
local bouton, jauge, contour, libelle, icone
local bas, basContour, basTexte
local souffle, souffleContour, consigne
local action, actionContour, actionTexte, actionObjet
local affichees = {} -- [invite] = { marque, contour, étiquette } : ce qui est à portée de main
local visee -- l'invite devant soi, celle que le bouton déclenche
local function retenir(v)
	if Commandes.retient ~= v then
		Commandes.retient = v
		Commandes.surSouffle(v)
	end
end
Commandes.surSouffle = function(_v) end

local function rond(parent, taille, props)
	local base = {
		Size = UDim2.fromOffset(taille, taille),
		BackgroundColor3 = Style.Nuit,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
	}
	for cle, valeur in props do
		base[cle] = valeur
	end
	local b = Style.creer("TextButton", base, parent)
	Style.arrondir(b, "rond")
	return b
end

function Commandes.creer(hud)
	-- COURIR : grand cercle de verre qui se remplit avec l'endurance
	bouton = rond(hud, 138, {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -34, 1, -40),
		Visible = false,
	})
	contour = Style.contour(bouton, Style.Ivoire, 3, 0.15)
	local interieur = Style.creer("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -16, 1, -16),
		BackgroundColor3 = Style.Sang,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
	}, bouton)
	Style.arrondir(interieur, "rond")
	Style.contour(interieur, Style.Ivoire, 1, 0.75)
	jauge = Style.creer("UIGradient", { Rotation = 90 }, interieur)
	icone = Style.texte(bouton, {
		Position = UDim2.fromScale(0, 0.14),
		Size = UDim2.fromScale(1, 0.42),
		Text = "»",
		Font = Style.Titre,
		TextSize = 76,
		ZIndex = 3,
	})
	libelle = Style.texte(bouton, {
		Position = UDim2.fromScale(0, 0.6),
		Size = UDim2.fromScale(1, 0.18),
		Text = "COURIR",
		Font = Style.Titre,
		TextSize = 23,
		ZIndex = 3,
	})
	-- Un appui lance ou arrête la course : le pouce reste libre pour tourner la caméra
	bouton.Activated:Connect(function()
		Commandes.sprint = not Commandes.sprint
		Commandes.accroupi = false
	end)

	-- S'ACCROUPIR : plus petit, à portée du même pouce
	bas = rond(hud, 98, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -190, 1, -40), Visible = false })
	basContour = Style.contour(bas, Style.Ivoire, 2.5, 0.2)
	Style.texte(bas, { Position = UDim2.fromScale(0, 0.1), Size = UDim2.fromScale(1, 0.46), Text = "»", Rotation = 90, Font = Style.Titre, TextSize = 46, ZIndex = 3 })
	basTexte = Style.texte(bas, { Position = UDim2.fromScale(0, 0.6), Size = UDim2.fromScale(1, 0.2), Font = Style.Titre, TextSize = 16, ZIndex = 3 })
	bas.Activated:Connect(function()
		Commandes.accroupi = not Commandes.accroupi
		Commandes.sprint = false
	end)

	-- ACTION : ouvre, prend ou lit ce qu'on a devant soi. Plus besoin de toucher la porte.
	action = rond(hud, 132, { Name = "Agir", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -37, 1, -196), BackgroundColor3 = Style.Sang, BackgroundTransparency = 0.1, Visible = false })
	actionContour = Style.contour(action, Style.Ivoire, 4, 0)
	actionTexte = Style.texte(action, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.82, 0.56), Font = Style.Titre, TextScaled = true, TextWrapped = true, ZIndex = 3 })
	Style.creer("UITextSizeConstraint", { MaxTextSize = 30, MinTextSize = 12 }, actionTexte)
	actionObjet = Style.texte(hud, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -182, 1, -250), Size = UDim2.fromOffset(300, 26), TextSize = 17, TextColor3 = Style.Or, TextStrokeTransparency = 0.35, TextXAlignment = Enum.TextXAlignment.Right, Visible = false })
	local tenue
	action.InputBegan:Connect(function(entree)
		if visee and (entree.UserInputType == Enum.UserInputType.Touch or entree.UserInputType == Enum.UserInputType.MouseButton1) then
			tenue = visee
			actionContour.Thickness = 8
			tenue:InputHoldBegin()
		end
	end)
	action.InputEnded:Connect(function(entree)
		if tenue and (entree.UserInputType == Enum.UserInputType.Touch or entree.UserInputType == Enum.UserInputType.MouseButton1) then
			tenue:InputHoldEnd()
			tenue = nil
			actionContour.Thickness = 4
		end
	end)

	-- RETENIR SON SOUFFLE : à maintenir quand elle écoute à la porte de l'armoire
	souffle = rond(hud, 172, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -34, 1, -40), BackgroundColor3 = Style.Sang, BackgroundTransparency = 0.15, Visible = false })
	souffleContour = Style.contour(souffle, Style.Ivoire, 5, 0)
	Style.texte(souffle, { Size = UDim2.fromScale(1, 1), Text = if TACTILE then "MAINTIENS" else "ESPACE", Font = Style.Titre, TextSize = 27, ZIndex = 3 })
	consigne = Style.texte(hud, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.29), Size = UDim2.fromOffset(700, 50), Text = "RETIENS TON SOUFFLE", Font = Style.Titre, TextSize = 44, TextStrokeTransparency = 0.3, Visible = false })
	local doigt
	souffle.InputBegan:Connect(function(entree)
		if entree.UserInputType == Enum.UserInputType.Touch or entree.UserInputType == Enum.UserInputType.MouseButton1 then
			doigt = entree
			retenir(true)
		end
	end)
	UserInputService.InputEnded:Connect(function(entree)
		if entree == doigt or entree.KeyCode == Enum.KeyCode.Space or entree.KeyCode == Enum.KeyCode.ButtonX then
			doigt = nil
			retenir(false)
		end
	end)
	UserInputService.InputBegan:Connect(function(entree, traite)
		if souffle.Visible and (entree.KeyCode == Enum.KeyCode.Space or entree.KeyCode == Enum.KeyCode.ButtonX) then
			retenir(true)
		elseif not traite and (entree.KeyCode == Enum.KeyCode.C or entree.KeyCode == Enum.KeyCode.LeftControl or entree.KeyCode == Enum.KeyCode.ButtonB) then
			Commandes.accroupi = not Commandes.accroupi
		end
	end)
	UserInputService.InputBegan:Connect(function(entree, traite)
		if not traite and (entree.KeyCode == Enum.KeyCode.LeftShift or entree.KeyCode == Enum.KeyCode.ButtonL3) then
			Commandes.sprint, Commandes.accroupi = true, false
		end
	end)
	UserInputService.InputEnded:Connect(function(entree)
		if entree.KeyCode == Enum.KeyCode.LeftShift or entree.KeyCode == Enum.KeyCode.ButtonL3 then
			Commandes.sprint = false
		end
	end)
end

function Commandes.actualiser(visible, ratio, court, epuise, inspecte)
	bouton.Visible, bas.Visible = visible, visible
	souffle.Visible, consigne.Visible = inspecte, inspecte
	if inspecte then
		souffleContour.Thickness = if Commandes.retient then 12 else 5
		souffle.BackgroundTransparency = if Commandes.retient then 0.5 else 0.1
		consigne.TextColor3 = if Commandes.retient then Style.Ivoire else Color3.fromRGB(255, 84, 66)
	elseif Commandes.retient then
		retenir(false)
	end
	local acc = Commandes.accroupi
	basContour.Color = if acc then Style.Or else Style.Ivoire
	basContour.Thickness = if acc then 5 else 2.5
	basTexte.Text = if not TACTILE then "C" elseif acc then "DEBOUT" else "ACCROUPI"
	if not visible then
		return
	end
	local creux = math.clamp(1 - ratio, 0.001, 0.998)
	jauge.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.88),
		NumberSequenceKeypoint.new(creux, 0.88),
		NumberSequenceKeypoint.new(creux + 0.001, 0),
		NumberSequenceKeypoint.new(1, 0),
	})
	contour.Color = if court then Color3.fromRGB(255, 96, 78) else Style.Ivoire
	contour.Thickness = if court then 5 else 3
	contour.Transparency = if epuise then 0.7 else 0.1
	libelle.Text = if epuise then "SOUFFLE" elseif TACTILE then "COURIR" else "MAJ"
	local teinte = if epuise then Style.Gris else Style.Ivoire
	libelle.TextColor3, icone.TextColor3 = teinte, teinte
end

------------------------------------------------ invites d'interaction
-- Choisit, parmi ce qui est à portée, ce que le joueur regarde (appelé à chaque image)
function Commandes.viser(oeil, visible, cache)
	local meilleure, note = nil, -math.huge
	if visible and TACTILE then
		for invite in affichees do
			local part = invite.Parent
			if part and invite.Enabled then
				local vers = part.CFrame.Position - oeil.Position
				local d = vers.Magnitude
				local face = if d < 0.5 then 1 else vers.Unit:Dot(oeil.LookVector)
				-- Collé à l'objet (ou dans l'armoire), l'angle ne veut plus rien dire
				if face > 0.3 or d < 3.5 or cache then
					local n = face * 10 - d * 0.5
					if n > note then
						meilleure, note = invite, n
					end
				end
			end
		end
	end
	if visee ~= meilleure then
		for _, i in { visee, meilleure } do
			local a = i and affichees[i]
			if a then
				a.marque.Size = UDim2.fromOffset(if i == meilleure then 26 else 14, if i == meilleure then 26 else 14)
				a.marque.BackgroundColor3 = if i == meilleure then Style.Or else Style.Ivoire
			end
		end
		visee = meilleure
	end
	action.Visible, actionObjet.Visible = visee ~= nil, visee ~= nil
	if visee then
		if actionTexte:GetAttribute("Source") ~= visee.ActionText then
			actionTexte:SetAttribute("Source", visee.ActionText)
			actionTexte.Text = visee.ActionText
		end
		if actionObjet:GetAttribute("Source") ~= visee.ObjectText then
			actionObjet:SetAttribute("Source", visee.ObjectText)
			actionObjet.Text = visee.ObjectText
		end
	end
end
function Commandes.visee()
	return visee
end

-- Sur téléphone, tout ce qui est à portée est signalé d'un point : c'est le regard qui choisit
local function toutMontrer(o)
	if TACTILE and not UserInputService.KeyboardEnabled and not UserInputService.GamepadEnabled and o:IsA("ProximityPrompt") then
		o.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	end
end
function Commandes.invites(gui)
	workspace.DescendantAdded:Connect(toutMontrer)
	for _, o in workspace:GetDescendants() do
		toutMontrer(o)
	end
	ProximityPromptService.PromptHidden:Connect(function(invite)
		local a = affichees[invite]
		affichees[invite] = nil
		if a then
			a.panneau:Destroy()
		end
	end)
	ProximityPromptService.PromptShown:Connect(function(invite)
		if invite.Style ~= Enum.ProximityPromptStyle.Custom then
			return
		end
		if TACTILE then
			local ancienne = affichees[invite]
			if ancienne then
				ancienne.panneau:Destroy()
			end
			local p = Style.creer("BillboardGui", { Name = "Point", Adornee = invite.Parent, AlwaysOnTop = true, LightInfluence = 0, ResetOnSpawn = false, Size = UDim2.fromOffset(40, 40) }, gui)
			local marque = Style.creer("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Style.Ivoire, BackgroundTransparency = 0.15, BorderSizePixel = 0 }, p)
			Style.arrondir(marque, "rond")
			Style.contour(marque, Style.Nuit, 2, 0.3)
			affichees[invite] = { panneau = p, marque = marque }
			if visee == invite then
				visee = nil -- redessinée à la prochaine image
			end
			return
		end
		local panneau = Style.creer("BillboardGui", {
			Adornee = invite.Parent,
			AlwaysOnTop = true,
			LightInfluence = 0,
			Active = true,
			ResetOnSpawn = false,
			Size = UDim2.fromOffset(230, 150),
		}, gui)
		local b = rond(panneau, 78, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 6),
			BackgroundTransparency = 0.2,
			Font = Style.Titre,
			TextColor3 = Style.Ivoire,
			TextSize = 38,
			Active = true,
			Text = "E",
		})
		Style.contour(b, Style.Ivoire, 2.5, 0.1)
		local echelle = Style.creer("UIScale", { Scale = 0.5 }, b)
		TweenService:Create(echelle, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		local titre = Style.texte(panneau, {
			Position = UDim2.fromOffset(0, 88),
			Size = UDim2.new(1, 0, 0, 28),
			Font = Style.Titre,
			TextSize = 26,
			TextStrokeTransparency = 0.35,
			Text = invite.ActionText,
		})
		Style.texte(panneau, {
			Position = UDim2.fromOffset(0, 116),
			Size = UDim2.new(1, 0, 0, 20),
			TextSize = 15,
			TextColor3 = Style.Or,
			TextStrokeTransparency = 0.35,
			Text = invite.ObjectText,
		})
		local change = invite:GetPropertyChangedSignal("ActionText"):Connect(function()
			titre.Text = invite.ActionText
		end)
		b.InputBegan:Connect(function(entree)
			if entree.UserInputType == Enum.UserInputType.Touch or entree.UserInputType == Enum.UserInputType.MouseButton1 then
				invite:InputHoldBegin()
			end
		end)
		b.InputEnded:Connect(function(entree)
			if entree.UserInputType == Enum.UserInputType.Touch or entree.UserInputType == Enum.UserInputType.MouseButton1 then
				invite:InputHoldEnd()
			end
		end)
		invite.PromptHidden:Once(function()
			change:Disconnect()
			panneau:Destroy()
		end)
	end)
end

function Commandes.tactile()
	return TACTILE and Players.LocalPlayer ~= nil
end

return Commandes
