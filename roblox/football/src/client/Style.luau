-- Identité visuelle : habillage télé, bleu nuit, vert électrique, lettres hautes.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Images = require(Shared:WaitForChild("Images"))
local Config = require(Shared:WaitForChild("Config"))
local TweenService = game:GetService("TweenService")
local Style = {}
local rgb = Color3.fromRGB
Style.Nuit, Style.Bleu, Style.Acier, Style.Blanc, Style.Gris, Style.Vif, Style.Cyan, Style.Rouge, Style.Or = rgb(9, 14, 30), rgb(18, 28, 56), rgb(38, 52, 92), rgb(255, 255, 255), rgb(164, 178, 208), rgb(196, 255, 58), rgb(64, 196, 255), rgb(255, 66, 72), rgb(255, 206, 84)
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
function Style.arrondir(o, r)
	return creer("UICorner", { CornerRadius = if r == "rond" then UDim.new(1, 0) else UDim.new(0, r or 8) }, o)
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
	return creer("TextLabel", p, parent)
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
function Style.changerIcone(i, nom)
	local n = Style.Case[nom]
	i.ImageRectOffset = Vector2.new(n % 4 * 256, math.floor(n / 4) * 256)
end
function Style.club(id)
	for i, c in Config.Clubs do
		if c.id == id then
			return c, i
		end
	end
	return Config.Clubs[1], 1
end
function Style.blason(parent, props)
	local p = { Name = "Blason", BackgroundTransparency = 1, Image = "rbxassetid://" .. Images.Blasons, ImageRectSize = Vector2.new(340, 340) }
	for cle, v in props do
		p[cle] = v
	end
	return creer("ImageLabel", p, parent)
end
function Style.mettreBlason(i, id)
	local _, n = Style.club(id)
	i.ImageRectOffset = Vector2.new((n - 1) % 3 * 340, math.floor((n - 1) / 3) * 340)
end
function Style.bouton(parent, props, texte, taille, couleur, encre)
	local p = { BackgroundColor3 = couleur or Style.Vif, BorderSizePixel = 0, Text = "", AutoButtonColor = true }
	for cle, v in props do
		p[cle] = v
	end
	local b = creer("TextButton", p, parent)
	Style.arrondir(b, 6)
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
function Style.jouer(nom, volume, vitesse)
	if not sons[nom] then
		sons[nom] = creer("Sound", { Name = nom, SoundId = "rbxassetid://" .. Images.Sons[nom] }, dossier)
	end
	local s = sons[nom]
	s.Volume, s.PlaybackSpeed = volume or 0.6, vitesse or 1
	s:Play()
	return s
end
return Style
