-- Identité visuelle : habillage d'une chaîne sportive. Noir encre, blanc, un seul vert ; lettres hautes, angles nets.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Images = require(Shared:WaitForChild("Images"))
local Clubs = require(Shared:WaitForChild("Clubs"))
local T = require(Shared:WaitForChild("Textes"))
local TweenService = game:GetService("TweenService")
local Style = {}
Clubs.traduire(T.langue)
T.quand(function()
	Clubs.traduire(T.langue)
end)
local rgb = Color3.fromRGB
Style.Nuit, Style.Bleu, Style.Acier, Style.Blanc, Style.Gris, Style.Vif, Style.Cyan, Style.Rouge, Style.Or = rgb(10, 12, 17), rgb(30, 35, 48), rgb(58, 66, 84), rgb(255, 255, 255), rgb(158, 166, 182), rgb(38, 214, 122), rgb(126, 178, 232), rgb(226, 58, 62), rgb(224, 184, 98)
Style.Titre = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
Style.Texte = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
Style.Gras = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
function Style.creer(classe, props, parent)
	local o = Instance.new(classe)
	for cle, v in props do
		o[cle] = v
	end
	o.Parent = parent
	return o
end
local creer = Style.creer
function Style.cadre(parent, props)
	local p = { BackgroundColor3 = Style.Nuit, BorderSizePixel = 0 }
	for cle, v in props do
		p[cle] = v
	end
	return creer("Frame", p, parent)
end
-- Le relief : chaque carte est éclairée par le haut, rien n'est à plat
local RELIEF = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 255, 255)), ColorSequenceKeypoint.new(0.5, rgb(226, 230, 238)), ColorSequenceKeypoint.new(1, rgb(188, 194, 208)) })
function Style.arrondir(o, r)
	if r ~= "rond" and (o.ClassName == "Frame" or o.ClassName == "TextButton") and not o:FindFirstChildOfClass("UIGradient") then
		creer("UIGradient", { Name = "Relief", Rotation = 90, Color = RELIEF }, o)
	end
	return creer("UICorner", { CornerRadius = if r == "rond" then UDim.new(1, 0) else UDim.new(0, math.min(r or 4, 4)) }, o)
end
function Style.contour(o, couleur, e, t)
	return creer("UIStroke", { Color = couleur, Thickness = e or 1, Transparency = t or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
function Style.degrade(o, haut, bas, angle)
	return creer("UIGradient", { Rotation = angle or 90, Color = ColorSequence.new(haut, bas) }, o)
end
function Style.texte(parent, props)
	local p = { BackgroundTransparency = 1, TextColor3 = Style.Blanc, FontFace = Style.Texte, TextSize = 14, Text = "" }
	for cle, v in props do
		p[cle] = v
	end
	local t = creer("TextLabel", p, parent)
	T.marquer(t)
	return t
end
Style.Case = { Tir = 0, Passe = 1, Centre = 2, Dribble = 3, Sprint = 4, Tacle = 5, Glissade = 6, Gant = 7, Camera = 8, Coupe = 9, Piece = 10, Maillot = 11, Niveaux = 12, Jouer = 13, Fermer = 14, Son = 15 }
function Style.icone(parent, nom, props)
	local n = Style.Case[nom]
	local p = { Name = "Icone", BackgroundTransparency = 1, Image = "rbxassetid://" .. Images.Icones, ImageRectSize = Vector2.new(256, 256), ImageRectOffset = Vector2.new(n % 4 * 256, math.floor(n / 4) * 256), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.5) }
	for cle, v in props or {} do
		p[cle] = v
	end
	return creer("ImageLabel", p, parent)
end
function Style.engrenage(parent, props)
	local i = Style.icone(parent, "Son", props)
	i.Image, i.ImageRectOffset, i.ImageRectSize = "rbxassetid://" .. Images.Engrenage, Vector2.zero, Vector2.new(256, 256)
	return i
end
function Style.changerIcone(i, nom)
	local n = Style.Case[nom]
	i.ImageRectOffset = Vector2.new(n % 4 * 256, math.floor(n / 4) * 256)
end
-- La planche des gestes : un dessin par action, tiré des vrais mouvements
Style.CaseGeste = {}
for i, n in string.split("Normal Puissant Enroule Trivela Rasant Pique Sol Appuyee Profondeur Centre Ouverture UneDeux Contenir Renfort Degager Cadenas Roulette Crochet Passement Rabona FeinteCorps Croqueta Rateau FeinteFrappe PetitPont Virgule GrandPont Sombrero Elastico Talon Toupie ArcEnCiel RabonaTir Pointu Volee Tete Ciseau Talonnade RabonaPasse Tacle Glissade Epaule Interception Contre PlongeonD Boxer Detente Sortie Parade Appel PlongeonG Plongeon AppelLoin", " ") do
	Style.CaseGeste[n] = i - 1
end
function Style.changerGeste(i, nom)
	local n = Style.CaseGeste[nom] or 0
	i.Image, i.ImageRectSize, i.ImageRectOffset = "rbxassetid://" .. Images.Gestes, Vector2.new(128, 128), Vector2.new(n % 8 * 128, n // 8 * 128)
end
-- La planche de l'arbitre
Style.CaseSifflet = { Sifflet = 0, Avantage = 1, Cartons = 2, Calmer = 3, Video = 4, Drapeau = 5, Oeil = 6, Chrono = 7 }
function Style.iconeSifflet(parent, nom, props)
	local i = Style.icone(parent, "Tir", props)
	local n = Style.CaseSifflet[nom]
	i.Image, i.ImageRectOffset = "rbxassetid://" .. Images.Sifflet, Vector2.new(n % 4 * 256, n // 4 * 256)
	return i
end
function Style.club(id)
	local c = Clubs.parId[id] or Clubs.Tous[1]
	return c, c.n
end
-- Couleurs portées ce soir par une équipe (la tenue extérieure peut changer)
function Style.couleurs(eq)
	local c = Style.club(workspace:GetAttribute("Club" .. eq))
	local e = Clubs.Exterieurs[workspace:GetAttribute("Kit" .. eq)]
	return if e then e[1] else c.c1, if e then e[2] else c.c2
end
-- string.upper oublie les accents
local ACCENTS = { ["é"] = "É", ["è"] = "È", ["ê"] = "Ê", ["à"] = "À", ["â"] = "Â", ["î"] = "Î", ["ô"] = "Ô", ["û"] = "Û", ["ç"] = "Ç", ["ï"] = "Ï", ["ë"] = "Ë", ["ä"] = "Ä", ["ö"] = "Ö", ["ü"] = "Ü", ["á"] = "Á", ["í"] = "Í", ["ó"] = "Ó", ["ú"] = "Ú", ["ñ"] = "Ñ" }
function Style.majuscules(t)
	return (string.gsub(string.upper(t), "[\195][\128-\191]", ACCENTS))
end
-- Encre lisible sur un fond
function Style.encre(c)
	return if c.R * 0.3 + c.G * 0.59 + c.B * 0.11 > 0.55 then Style.Nuit else Style.Blanc
end
function Style.blason(parent, props)
	local p = { Name = "Blason", BackgroundTransparency = 1, Image = "rbxassetid://" .. Images.Ecus[1], ImageRectSize = Vector2.new(170, 170) }
	for cle, v in props do
		p[cle] = v
	end
	return creer("ImageLabel", p, parent)
end
function Style.mettreBlason(i, id)
	local _, n = Style.club(id)
	local k = (n - 1) % 36
	i.Image, i.ImageRectOffset = "rbxassetid://" .. Images.Ecus[(n - 1) // 36 + 1], Vector2.new(k % 6 * 170, k // 6 * 170)
end
-- Le bouton s'enfonce sous le doigt
function Style.presser(b)
	local e = creer("UIScale", { Name = "Appui" }, b)
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			Style.animer(e, 0.07, { Scale = 0.95 })
		end
	end)
	b.InputEnded:Connect(function()
		if e.Scale < 1 then
			Style.animer(e, 0.16, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end)
end
-- Une couleur par valeur : on voit tout de suite les points forts
function Style.valeur(v)
	return if v >= 80 then Style.Vif elseif v >= 65 then Style.Blanc elseif v >= 55 then Style.Or else Style.Rouge
end
function Style.bouton(parent, props, texte, taille, couleur, encre)
	local p = { BackgroundColor3 = couleur or Style.Vif, BorderSizePixel = 0, Text = "", AutoButtonColor = true }
	for cle, v in props do
		p[cle] = v
	end
	local b = creer("TextButton", p, parent)
	Style.arrondir(b, 6)
	Style.presser(b)
	local t = Style.texte(b, { Name = "Mot", Size = UDim2.fromScale(1, 1), Text = texte, TextSize = taille or 18, FontFace = Style.Titre, TextColor3 = encre or Style.Nuit })
	return b, t
end
function Style.animer(o, duree, props, style, sens)
	local t = TweenService:Create(o, TweenInfo.new(duree, style or Enum.EasingStyle.Quad, sens or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end
local dossier = creer("Folder", { Name = "SonsFoot" }, workspace)
local sons = {}
-- Trois volumes réglables : 1 = normal
Style.volumes = { Musique = 1, Stade = 1, Effets = 1 }
local DU_STADE = { Clameur = true, Oh = true, Deception = true, Huees = true, Explosion = true }
function Style.jouer(nom, volume, vitesse)
	if not sons[nom] then
		sons[nom] = creer("Sound", { Name = nom, SoundId = "rbxassetid://" .. Images.Sons[nom] }, dossier)
	end
	local s = sons[nom]
	s.Volume, s.PlaybackSpeed = (volume or 0.6) * (if DU_STADE[nom] then Style.volumes.Stade else Style.volumes.Effets), vitesse or 1
	s:Play()
	return s
end
return Style
