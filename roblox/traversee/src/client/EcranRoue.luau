-- L'écran de la roue : la roue en 3D, les lots avec leurs vraies chances, et le bouton pour tourner.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Textes = require(Shared:WaitForChild("Textes"))
local Roue = require(Shared:WaitForChild("Roue"))
local Inventions = require(Shared:WaitForChild("Inventions"))
local Style = require(script.Parent:WaitForChild("Style"))
local Interface = require(script.Parent:WaitForChild("Interface"))
local T, creer, texte, rgb = Textes.lire, Style.creer, Style.texte, Color3.fromRGB
local moi = Players.LocalPlayer
local EcranRoue = { tourne = false }
local gauche = Enum.TextXAlignment.Left

local voile = creer("Frame", { Name = "Roue", Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(8, 9, 14), BackgroundTransparency = 0.35, BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 10 }, Interface.gui)
EcranRoue.panneau = voile
local f = Style.fenetre(voile, { Name = "Fenetre", Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(700, 344) })
local taille = creer("UIScale", {}, f)

------------------------------------------------ la roue
local socle = creer("Frame", { Name = "Socle", Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(316, 316), BackgroundTransparency = 1 }, f)
local disque = creer("Frame", { Name = "Disque", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, socle)
local vue = creer("ViewportFrame", { Name = "Vue", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = rgb(196, 200, 210), LightColor = rgb(255, 250, 240), LightDirection = Vector3.new(0.4, -0.8, 1) }, disque)
vue:SetAttribute("Objet", "Roue")
local cam = creer("Camera", { FieldOfView = 30, CFrame = CFrame.lookAt(Vector3.new(0, 0, -42.5), Vector3.zero) }, vue)
vue.CurrentCamera = cam
Roue.batir(CFrame.new(), 10).Parent = vue
for i, lot in Config.Roue do
	local a = (i - 1) * 2 * math.pi / #Config.Roue
	local x, y = 0.5 + math.sin(a) * 0.29, 0.5 - math.cos(a) * 0.29
	if lot.id then
		local v = creer("ViewportFrame", { Name = "Lot" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromOffset(84, 84), Rotation = math.deg(a) + 45, BackgroundTransparency = 1, Ambient = rgb(196, 200, 210), ZIndex = 2 }, disque)
		local c = creer("Camera", { FieldOfView = 30 }, v)
		v.CurrentCamera = c
		Inventions.exposer(lot.id, v, c, 0)
	else
		texte(disque, { Name = "Lot" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromOffset(90, 30), Rotation = math.deg(a), TextSize = 23, FontFace = Style.Titre, ZIndex = 2, Text = if lot.tour then T("LotTour") else tostring(lot.pieces) })
	end
end
local repere = creer("Frame", { Name = "Repere", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(12, 12), Rotation = 45, BackgroundColor3 = Style.Or, BorderSizePixel = 0, ZIndex = 4 }, socle)
Style.contour(repere, Style.Fond, 2, 0)

------------------------------------------------ les lots et leurs chances
texte(f, { Name = "Titre", Position = UDim2.fromOffset(350, 8), Size = UDim2.fromOffset(280, 40), TextSize = 27, FontFace = Style.Titre, Text = string.upper(T("Roue")), TextXAlignment = gauche })
Style.fermer(f, function()
	EcranRoue.ouvrir(false)
end)
local vedette = creer("Frame", { Name = "Vedette", Position = UDim2.fromOffset(350, 56), Size = UDim2.fromOffset(334, 64), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, f)
Style.arrondir(vedette, 4)
creer("UIGradient", { Color = ColorSequence.new(Style.Carte:Lerp(Style.Or, 0.32), Style.Carte) }, vedette)
Style.contour(vedette, Style.Or, 1, 0.5)
local vv = creer("ViewportFrame", { Name = "Vue", Position = UDim2.fromOffset(8, 1), Size = UDim2.fromOffset(62, 62), BackgroundTransparency = 1, Ambient = rgb(196, 200, 210) }, vedette)
local vc = creer("Camera", { FieldOfView = 30 }, vv)
vv.CurrentCamera = vc
Inventions.exposer("Infini", vv, vc, 0)
texte(vedette, { Name = "Nom", Position = UDim2.fromOffset(84, 7), Size = UDim2.new(1, -90, 0, 28), TextSize = 23, FontFace = Style.Titre, Text = T("Infini"), TextXAlignment = gauche })
texte(vedette, { Name = "Chance", Position = UDim2.fromOffset(84, 35), Size = UDim2.new(1, -90, 0, 18), TextSize = 12, TextColor3 = Style.Or, Text = T("ChanceInfini"), TextXAlignment = gauche })
local function pourcent(c)
	local s = string.gsub(string.format("%.3f", c / 1000), "%.?0+$", "")
	return if Textes.Langue == 2 then s .. "%" else string.gsub(s, "%.", ",") .. " %"
end
local rang = 0
for i, lot in Config.Roue do
	if lot.id ~= "Infini" then
		local l = Style.bloc(f, "Chance" .. i, 350 + rang % 2 * 171, 128 + math.floor(rang / 2) * 29, 163, 28, Style.Ivoire, 1)
		rang += 1
		Style.bloc(l, "Couleur", 0, 8, 3, 12, lot.couleur:Lerp(Style.Ivoire, 0.3))
		Style.bloc(l, "Ligne", 0, 27, 163, 1, Style.Ivoire, 0.92)
		texte(l, { Name = "Lot", Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -70, 1, 0), TextSize = 12, TextXAlignment = gauche, Text = if lot.id then T(lot.id) elseif lot.tour then T("TourOffert") else T("Pieces", lot.pieces) })
		texte(l, { Name = "Taux", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 60, 1, 0), TextSize = 12, TextColor3 = Style.Gris, TextXAlignment = Enum.TextXAlignment.Right, Text = pourcent(lot.chance) })
	end
end
local resultat = texte(f, { Name = "Resultat", Position = UDim2.fromOffset(350, 252), Size = UDim2.fromOffset(334, 22), TextSize = 12, FontFace = Style.Gras, TextColor3 = Style.Gris, TextXAlignment = gauche })
local essai = 0
local bouton = Style.bouton(f, { Name = "Tourner", Position = UDim2.fromOffset(350, 282), Size = UDim2.fromOffset(334, 46) }, true, function()
	if not EcranRoue.tourne and EcranRoue.possible() then
		EcranRoue.tourne = true
		essai += 1
		local n = essai
		ReplicatedStorage.Lobby:FireServer("Tour")
		task.delay(7, function() -- si le serveur n'a pas répondu
			if n == essai then
				EcranRoue.tourne = false
			end
		end)
	end
end)
local mot = texte(bouton, { Name = "Mot", Size = UDim2.fromScale(1, 1), TextSize = 22, FontFace = Style.Titre, ZIndex = 2 })

local function attente()
	return math.max(0, (moi:GetAttribute("Tour") or 0) + Config.AttenteTour - os.time())
end
function EcranRoue.offert()
	return attente() == 0 or (moi:GetAttribute("Tours") or 0) > 0
end
function EcranRoue.possible()
	return EcranRoue.offert() or (moi:GetAttribute("Pieces") or 0) >= Config.PrixTour
end
local gagne = nil
function EcranRoue.actualiser()
	local s = attente()
	mot.Text = if EcranRoue.offert() then T("TournerOffert") else T("Tourner", Config.PrixTour)
	local pret = not EcranRoue.tourne and EcranRoue.possible()
	bouton.BackgroundColor3, mot.TextColor3 = if pret then Style.Ivoire else rgb(36, 41, 52), if pret then Style.Encre else Style.Gris
	resultat.Text = gagne or (if s > 0 then T("TourDans", string.format("%d h %02d", math.floor(s / 3600), math.floor(s % 3600 / 60))) else T("TourPret"))
	resultat.TextColor3 = if gagne then Style.Or else Style.Gris
end
function EcranRoue.ouvrir(visible)
	voile.Visible, gagne = visible, nil
	if visible then
		local h = workspace.CurrentCamera.ViewportSize.Y
		local e = math.clamp((h - 24) / 344, 0.7, 1.5)
		taille.Scale = e * 0.96
		Interface.animer(taille, 0.25, { Scale = e })
		EcranRoue.actualiser()
	end
end
-- Le lot `i` est déjà tiré par le serveur : la roue s'arrête dessus
function EcranRoue.lancer(i, doublon, fini)
	EcranRoue.tourne, gagne = true, nil
	local part = 360 / #Config.Roue
	disque.Rotation %= 360
	Interface.animer(disque, 4.4, { Rotation = 360 * 6 - (i - 1) * part + (math.random() - 0.5) * part * 0.7 }, Enum.EasingStyle.Quart)
	task.wait(4.5)
	local lot = Config.Roue[i]
	gagne = if doublon then T("GagneDoublon", T(lot.id), Config.Doublon[lot.id]) elseif lot.id then T("GagneArme", T(lot.id)) elseif lot.tour then T("GagneTour") else T("GagnePieces", lot.pieces)
	EcranRoue.tourne = false
	EcranRoue.actualiser()
	fini(lot, doublon)
end
return EcranRoue
