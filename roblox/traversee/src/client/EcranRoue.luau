-- L'écran de la roue : la roue en 3D, les lots avec leurs vraies chances, et le bouton pour tourner.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Textes = require(Shared:WaitForChild("Textes"))
local Inventions = require(Shared:WaitForChild("Inventions"))
local Style = require(script.Parent:WaitForChild("Style"))
local Interface = require(script.Parent:WaitForChild("Interface"))
local T, creer, texte, rgb = Textes.lire, Style.creer, Style.texte, Color3.fromRGB
local moi = Players.LocalPlayer
local EcranRoue = { tourne = false }

local voile = creer("Frame", { Name = "Roue", Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(8, 9, 14), BackgroundTransparency = 0.3, BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 10 }, Interface.gui)
EcranRoue.panneau = voile
local f = creer("Frame", { Name = "Fenetre", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(700, 344), BackgroundColor3 = Style.Encre, BorderSizePixel = 0 }, voile)
local taille = creer("UIScale", {}, f)
Style.arrondir(f, 13)
Style.matiere(f, "Panneau", nil, 0.27)

------------------------------------------------ la roue
local socle = creer("Frame", { Name = "Socle", Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(316, 316), BackgroundTransparency = 1 }, f)
local disque = creer("Frame", { Name = "Disque", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, socle)
Style.image(disque, "Roue", {})
for i, lot in Config.Roue do
	local a = (i - 1) * 2 * math.pi / #Config.Roue
	local x, y = 0.5 + math.sin(a) * 0.285, 0.5 - math.cos(a) * 0.285
	if lot.id then
		local v = creer("ViewportFrame", { Name = "Lot" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromOffset(78, 78), Rotation = math.deg(a) + 45, BackgroundTransparency = 1, Ambient = rgb(210, 206, 224), ZIndex = 2 }, disque)
		local c = creer("Camera", { FieldOfView = 30 }, v)
		v.CurrentCamera = c
		Inventions.exposer(lot.id, v, c, 0)
	else
		Style.lisere(texte(disque, { Name = "Lot" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromOffset(90, 30), Rotation = math.deg(a), TextSize = 21, FontFace = Style.Titre, ZIndex = 2, Text = if lot.tour then T("LotTour") else tostring(lot.pieces) }), 2.5)
	end
end
Style.objet(socle, "Repere", 74, UDim2.new(0.5, 0, 0, 13), 5) -- le repère, en haut

------------------------------------------------ les lots et leurs chances
local titre = texte(f, { Name = "Titre", Position = UDim2.fromOffset(346, 12), Size = UDim2.fromOffset(270, 34), TextSize = 27, FontFace = Style.Titre, Text = string.upper(T("Roue")), TextColor3 = Style.Or, TextXAlignment = Enum.TextXAlignment.Left })
Style.metal(titre)
Style.lisere(titre, 3)
Style.bouton(f, { Name = "Fermer", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(42, 40), Text = "X", TextSize = 22 }, true, function()
	EcranRoue.ouvrir(false)
end)
local vedette = creer("Frame", { Name = "Vedette", Position = UDim2.fromOffset(346, 56), Size = UDim2.fromOffset(340, 66), BackgroundColor3 = rgb(60, 30, 90), BorderSizePixel = 0 }, f)
Style.arrondir(vedette, 10)
Style.matiere(vedette, "Carte", rgb(120, 70, 168), 0.18)
Style.matiere(vedette, "CadreOr", nil, 0.18)
local vv = creer("ViewportFrame", { Name = "Vue", Position = UDim2.fromOffset(6, 1), Size = UDim2.fromOffset(64, 64), BackgroundTransparency = 1, Ambient = rgb(210, 206, 224) }, vedette)
local vc = creer("Camera", { FieldOfView = 30 }, vv)
vv.CurrentCamera = vc
Inventions.exposer("Infini", vv, vc, 0)
local gauche = Enum.TextXAlignment.Left
Style.lisere(texte(vedette, { Name = "Nom", Position = UDim2.fromOffset(80, 8), Size = UDim2.new(1, -84, 0, 26), TextSize = 21, FontFace = Style.Titre, Text = T("Infini"), TextXAlignment = gauche }), 2.5)
texte(vedette, { Name = "Chance", Position = UDim2.fromOffset(80, 36), Size = UDim2.new(1, -84, 0, 20), TextSize = 14, FontFace = Style.Titre, TextColor3 = Style.Or, Text = T("ChanceInfini"), TextXAlignment = gauche })
local function pourcent(c)
	local s = string.gsub(string.format("%.3f", c / 1000), "%.?0+$", "")
	return if Textes.Langue == 2 then s .. "%" else string.gsub(s, "%.", ",") .. " %"
end
local rang = 0
for i, lot in Config.Roue do
	if lot.id ~= "Infini" then
		local l = creer("Frame", { Name = "Chance" .. i, Position = UDim2.fromOffset(346 + rang % 2 * 172, 132 + math.floor(rang / 2) * 29), Size = UDim2.fromOffset(168, 25), BackgroundColor3 = rgb(8, 10, 15), BackgroundTransparency = 0.35, BorderSizePixel = 0 }, f)
		rang += 1
	Style.arrondir(l, 5)
		Style.contour(l, rgb(120, 130, 156), 1, 0.7)
		local p = creer("Frame", { Name = "Couleur", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0.5, 0), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = lot.couleur:Lerp(Style.Ivoire, 0.15), BorderSizePixel = 0 }, l)
		Style.arrondir(p, "rond")
		Style.contour(p, Style.Or, 1, 0.2)
		texte(l, { Name = "Lot", Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -76, 1, 0), TextSize = 13, FontFace = Style.Titre, TextXAlignment = gauche, Text = if lot.id then T(lot.id) elseif lot.tour then T("TourOffert") else T("Pieces", lot.pieces) })
		texte(l, { Name = "Taux", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.fromOffset(60, 25), TextSize = 12, TextColor3 = rgb(200, 194, 222), TextXAlignment = Enum.TextXAlignment.Right, Text = pourcent(lot.chance) })
	end
end
local resultat = texte(f, { Name = "Resultat", Position = UDim2.fromOffset(346, 248), Size = UDim2.fromOffset(340, 24), TextSize = 15, FontFace = Style.Titre, TextColor3 = rgb(200, 194, 222) })
local essai = 0
local bouton = Style.bouton(f, { Name = "Tourner", Position = UDim2.fromOffset(346, 276), Size = UDim2.fromOffset(340, 54) }, true, function()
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
local mot = texte(bouton, { Name = "Mot", Size = UDim2.new(1, 0, 1, -5), TextSize = 23, FontFace = Style.Titre, ZIndex = 2 })
Style.lisere(mot, 2.5)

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
	Style.teindre(bouton, if EcranRoue.tourne or not EcranRoue.possible() then Style.Eteint elseif EcranRoue.offert() then Style.Vert else Style.Rouge)
	resultat.Text = gagne or (if s > 0 then T("TourDans", string.format("%d h %02d", math.floor(s / 3600), math.floor(s % 3600 / 60))) else T("TourPret"))
	resultat.TextColor3 = if gagne then rgb(255, 224, 120) else rgb(200, 194, 222)
end
function EcranRoue.ouvrir(visible)
	voile.Visible, gagne = visible, nil
	if visible then
		local h = workspace.CurrentCamera.ViewportSize.Y
		taille.Scale = 0.85
		Interface.animer(taille, 0.3, { Scale = math.clamp((h - 24) / 356, 0.7, 1.5) }, Enum.EasingStyle.Quint)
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
