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
local ROSE = rgb(255, 120, 236)

local voile = creer("Frame", { Name = "Roue", Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(8, 9, 14), BackgroundTransparency = 0.3, BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 10 }, Interface.gui)
EcranRoue.panneau = voile
local f = creer("Frame", { Name = "Fenetre", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(700, 344), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, voile)
local taille = creer("UIScale", {}, f)
Style.arrondir(f, 18)
Style.degrade(f, rgb(50, 55, 70), rgb(22, 24, 32))
Style.contour(f, rgb(10, 11, 16), 3.5, 0)

------------------------------------------------ la roue
local socle = creer("Frame", { Name = "Socle", Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(316, 316), BackgroundTransparency = 1 }, f)
local disque = creer("Frame", { Name = "Disque", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, socle)
local vue = creer("ViewportFrame", { Name = "Vue", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = rgb(210, 206, 224), LightColor = rgb(255, 250, 240), LightDirection = Vector3.new(0.4, -0.8, 1) }, disque)
vue:SetAttribute("Objet", "Roue")
local cam = creer("Camera", { FieldOfView = 30, CFrame = CFrame.lookAt(Vector3.new(0, 0, -42.5), Vector3.zero) }, vue)
vue.CurrentCamera = cam
Roue.batir(CFrame.new(), 10).Parent = vue
for i, lot in Config.Roue do
	local a = (i - 1) * 2 * math.pi / #Config.Roue
	local x, y = 0.5 + math.sin(a) * 0.29, 0.5 - math.cos(a) * 0.29
	if lot.id then
		local v = creer("ViewportFrame", { Name = "Lot" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromOffset(84, 84), Rotation = math.deg(a) + 45, BackgroundTransparency = 1, Ambient = rgb(210, 206, 224), ZIndex = 2 }, disque)
		local c = creer("Camera", { FieldOfView = 30 }, v)
		v.CurrentCamera = c
		Inventions.exposer(lot.id, v, c, 0)
	else
		Style.lisere(texte(disque, { Name = "Lot" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromOffset(90, 30), Rotation = math.deg(a), TextSize = 23, Font = Style.Titre, ZIndex = 2, Text = if lot.tour then T("LotTour") else tostring(lot.pieces) }), 2.5)
	end
end
for k = 0, 1 do -- le repère, en haut
	local r = creer("Frame", { Name = "Repere", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 5), Size = UDim2.fromOffset(26 - k * 10, 26 - k * 10), Rotation = 45, BackgroundColor3 = if k == 0 then Style.Ivoire else Style.Sang, BorderSizePixel = 0, ZIndex = 4 + k }, socle)
	Style.arrondir(r, 5)
end

------------------------------------------------ les lots et leurs chances
Style.lisere(texte(f, { Name = "Titre", Position = UDim2.fromOffset(346, 12), Size = UDim2.fromOffset(270, 34), TextSize = 27, Font = Style.Titre, Text = string.upper(T("Roue")), TextXAlignment = Enum.TextXAlignment.Left }), 3)
Style.bouton(f, { Name = "Fermer", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(42, 40), Text = "X", TextSize = 22 }, true, function()
	EcranRoue.ouvrir(false)
end)
local vedette = creer("Frame", { Name = "Vedette", Position = UDim2.fromOffset(346, 56), Size = UDim2.fromOffset(340, 66), BackgroundColor3 = ROSE, BorderSizePixel = 0 }, f)
Style.arrondir(vedette, 12)
Style.degrade(vedette, rgb(92, 84, 110), rgb(46, 40, 62))
Style.contour(vedette, ROSE, 2.5, 0)
local vv = creer("ViewportFrame", { Name = "Vue", Position = UDim2.fromOffset(6, 1), Size = UDim2.fromOffset(64, 64), BackgroundTransparency = 1, Ambient = rgb(210, 206, 224) }, vedette)
local vc = creer("Camera", { FieldOfView = 30 }, vv)
vv.CurrentCamera = vc
Inventions.exposer("Infini", vv, vc, 0)
local gauche = Enum.TextXAlignment.Left
Style.lisere(texte(vedette, { Name = "Nom", Position = UDim2.fromOffset(80, 8), Size = UDim2.new(1, -84, 0, 26), TextSize = 21, Font = Style.Titre, Text = T("Infini"), TextXAlignment = gauche }), 2.5)
texte(vedette, { Name = "Chance", Position = UDim2.fromOffset(80, 36), Size = UDim2.new(1, -84, 0, 20), TextSize = 14, Font = Style.Titre, TextColor3 = rgb(255, 190, 246), Text = T("ChanceInfini"), TextXAlignment = gauche })
local function pourcent(c)
	local s = string.gsub(string.format("%.3f", c / 1000), "%.?0+$", "")
	return if Textes.Langue == 2 then s .. "%" else string.gsub(s, "%.", ",") .. " %"
end
local rang = 0
for i, lot in Config.Roue do
	if lot.id ~= "Infini" then
		local l = creer("Frame", { Name = "Chance" .. i, Position = UDim2.fromOffset(346 + rang % 2 * 172, 132 + math.floor(rang / 2) * 29), Size = UDim2.fromOffset(168, 25), BackgroundColor3 = rgb(20, 16, 34), BackgroundTransparency = 0.25, BorderSizePixel = 0 }, f)
		rang += 1
		Style.arrondir(l, 7)
		local p = creer("Frame", { Name = "Couleur", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0.5, 0), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = lot.couleur:Lerp(Style.Ivoire, 0.15), BorderSizePixel = 0 }, l)
		Style.arrondir(p, 4)
		texte(l, { Name = "Lot", Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -76, 1, 0), TextSize = 13, Font = Style.Titre, TextXAlignment = gauche, Text = if lot.id then T(lot.id) elseif lot.tour then T("TourOffert") else T("Pieces", lot.pieces) })
		texte(l, { Name = "Taux", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.fromOffset(60, 25), TextSize = 12, TextColor3 = rgb(200, 194, 222), TextXAlignment = Enum.TextXAlignment.Right, Text = pourcent(lot.chance) })
	end
end
local resultat = texte(f, { Name = "Resultat", Position = UDim2.fromOffset(346, 248), Size = UDim2.fromOffset(340, 24), TextSize = 15, Font = Style.Titre, TextColor3 = rgb(200, 194, 222) })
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
local mot = texte(bouton, { Name = "Mot", Size = UDim2.new(1, 0, 1, -5), TextSize = 23, Font = Style.Titre, ZIndex = 2 })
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
	bouton.BackgroundColor3 = if EcranRoue.tourne or not EcranRoue.possible() then rgb(96, 92, 130) elseif EcranRoue.offert() then rgb(40, 190, 100) else Style.Sang
	resultat.Text = gagne or (if s > 0 then T("TourDans", string.format("%d h %02d", math.floor(s / 3600), math.floor(s % 3600 / 60))) else T("TourPret"))
	resultat.TextColor3 = if gagne then rgb(255, 224, 120) else rgb(200, 194, 222)
end
function EcranRoue.ouvrir(visible)
	voile.Visible, gagne = visible, nil
	if visible then
		local h = workspace.CurrentCamera.ViewportSize.Y
		taille.Scale = 0.6
		Interface.animer(taille, 0.3, { Scale = math.clamp((h - 24) / 356, 0.7, 1.5) }, Enum.EasingStyle.Back)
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
