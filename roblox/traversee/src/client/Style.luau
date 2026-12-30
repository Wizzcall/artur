-- Identité visuelle : métal brossé, or et émail (images rendues en 3D), lettres épaisses.
local Style = {}

Style.Ivoire = Color3.fromRGB(255, 255, 255)
Style.Gris = Color3.fromRGB(186, 194, 212)
Style.Sang = Color3.fromRGB(230, 62, 62)
Style.Or = Color3.fromRGB(255, 206, 104)
Style.Nuit = Color3.fromRGB(44, 48, 62)
Style.Encre = Color3.fromRGB(22, 24, 32)
Style.Ciel = Color3.fromRGB(56, 140, 236)
Style.Corail = Color3.fromRGB(255, 120, 80)
local GOTHAM = "rbxasset://fonts/families/GothamSSm.json"
Style.Titre = Font.new(GOTHAM, Enum.FontWeight.Heavy)
Style.Texte = Font.new(GOTHAM, Enum.FontWeight.Bold)
Style.Rouge, Style.Vert, Style.Bleu, Style.Eteint = Color3.fromRGB(206, 34, 40), Color3.fromRGB(28, 168, 84), Color3.fromRGB(34, 110, 226), Color3.fromRGB(92, 98, 116)

function Style.creer(classe, props, parent)
	local o = Instance.new(classe)
	for cle, valeur in props do
		o[cle] = valeur
	end
	o.Parent = parent
	return o
end

function Style.arrondir(o, rayon)
	return Style.creer("UICorner", { CornerRadius = if rayon == "rond" then UDim.new(1, 0) else UDim.new(0, rayon or 10) }, o)
end

function Style.contour(o, couleur, epaisseur, transparence)
	return Style.creer("UIStroke", {
		Color = couleur,
		Thickness = epaisseur or 1,
		Transparency = transparence or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, o)
end

-- Liseré sombre autour des lettres : lisible sur tous les décors
function Style.lisere(o, epaisseur)
	return Style.creer("UIStroke", { Color = Style.Encre, Thickness = epaisseur * 0.6, LineJoinMode = Enum.LineJoinMode.Round }, o)
end

-- Dégradé vertical, multiplié par la couleur du cadre
function Style.degrade(o, haut, bas)
	return Style.creer("UIGradient", { Rotation = 90, Color = ColorSequence.new(haut, bas) }, o)
end
-- Titre en métal : clair en haut, une arête, puis plus sombre
function Style.metal(o)
	return Style.creer("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.48, Color3.fromRGB(236, 232, 222)), ColorSequenceKeypoint.new(0.56, Color3.fromRGB(176, 164, 144)), ColorSequenceKeypoint.new(1, Color3.fromRGB(240, 230, 208)) }) }, o)
end

------------------------------------------------ images du jeu
local IMAGES = {
	Panneau = "133204100947950", -- fenêtre : acier noir, filet d'or, rivets
	Carte = "113188709488352", -- plaque d'acier brossé, à teinter
	CadreOr = "118196510042895",
	CadreAcier = "122168207184749",
	Bouton = "82666798157206", -- émail, à teinter
	Anneau = "134443450179181", -- cerclage des boutons ronds
	Roue = "128686294749882",
	Fleches = "112812295248578", -- double chevron de l'esquive
	Divers = "83338259504920",
	Fragment = "81442178883908",
	Piece = "128464756455975", -- planches de 16 vues : l'objet tourne
	Coffre = "100004337719982",
	LongueVue = "124538295550171",
	Sablier = "76418462368318",
}
local function image(nom)
	return "rbxassetid://" .. IMAGES[nom]
end
local TRANCHE = { Bouton = Rect.new(90, 100, 422, 156) }
-- Habille un cadre d'une matière étirable, sous son contenu (`dessus` : par-dessus). Renvoie l'image, à teinter par ImageColor3.
function Style.matiere(o, nom, couleur, echelle, dessus)
	return Style.creer("ImageLabel", { Name = nom, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = image(nom), ImageColor3 = couleur or Color3.new(1, 1, 1), ScaleType = Enum.ScaleType.Slice, SliceCenter = TRANCHE[nom] or Rect.new(90, 90, 422, 422), SliceScale = echelle or 0.24, ZIndex = if dessus then dessus else 0 }, o)
end
-- Une grande image entière (roue, anneau)
function Style.image(parent, nom, props)
	local base = { Name = nom, BackgroundTransparency = 1, Image = image(nom), ScaleType = Enum.ScaleType.Fit, Size = UDim2.fromScale(1, 1) }
	for cle, v in props do
		base[cle] = v
	end
	return Style.creer("ImageLabel", base, parent)
end
local PLACES = { Couronne = Vector2.new(0, 0), Drapeau = Vector2.new(512, 0), Repere = Vector2.new(0, 512), Socle = Vector2.new(512, 512) }
function Style.objet(parent, nom, t, position, z)
	return Style.creer("ImageLabel", { Name = nom, AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromOffset(t, t), BackgroundTransparency = 1, Image = image("Divers"), ImageRectOffset = PLACES[nom], ImageRectSize = Vector2.new(512, 512), ZIndex = z or 2 }, parent)
end
-- Objet 3D qui tourne : une planche de 16 vues, `vitesse` en vues par seconde
local animes = {}
function Style.anime(parent, nom, t, position, vitesse, z)
	local i = Style.creer("ImageLabel", { Name = nom, AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromOffset(t, t), BackgroundTransparency = 1, Image = image(nom), ImageRectSize = Vector2.new(256, 256), ZIndex = z or 3 }, parent)
	table.insert(animes, { image = i, vitesse = vitesse, vue = 0 })
	return i
end
function Style.tourner(t)
	for k = #animes, 1, -1 do
		local a = animes[k]
		if not a.image.Parent then
			table.remove(animes, k)
		else
			local v = math.floor(t * a.vitesse) % 16
			if v ~= a.vue then
				a.vue = v
				a.image.ImageRectOffset = Vector2.new(v % 4 * 256, math.floor(v / 4) * 256)
			end
		end
	end
end
-- Pièce d'or qui tourne
function Style.piece(parent, t, position)
	return Style.anime(parent, "Piece", t * 1.12, position, 11)
end
-- Pastille « pièce + nombre » ; renvoie le texte du nombre
function Style.fragment(parent, t, position)
	return Style.anime(parent, "Fragment", t * 1.12, position, 9)
end
function Style.porteMonnaie(parent, nom, props, fragments)
	local base = { Name = nom, BackgroundColor3 = Style.Encre, BorderSizePixel = 0 }
	for cle, v in props do
		base[cle] = v
	end
	local f = Style.creer("Frame", base, parent)
	Style.arrondir(f, 9)
	Style.matiere(f, "Panneau", nil, 0.13)
	local h = base.Size.Y.Offset
	local icone = if fragments then Style.fragment else Style.piece
	icone(f, h, UDim2.new(0, h / 2 + 2, 0.5, 0))
	return Style.texte(f, { Name = "Nombre", Position = UDim2.fromOffset(h + 4, 0), Size = UDim2.new(1, -h - 12, 1, 0), TextSize = h * 0.54, FontFace = Style.Titre, Text = "0" })
end

-- Tuile du menu : plaque d'acier sombre ; l'objet 3D dépasse en haut, le mot est gravé en bas
function Style.tuile(parent, nom, x, y, mot, clic)
	local b = Style.creer("TextButton", { Name = nom, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(80, 72), Text = "", AutoButtonColor = true, Modal = true, BackgroundColor3 = Color3.fromRGB(34, 38, 50), BorderSizePixel = 0 }, parent)
	Style.arrondir(b, 10)
	Style.matiere(b, "Carte", Color3.fromRGB(84, 94, 122), 0.19)
	local t = Style.texte(b, { Name = "Mot", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -7), Size = UDim2.new(1, 0, 0, 14), TextSize = 11, FontFace = Style.Titre, Text = mot, ZIndex = 5 })
	Style.lisere(t, 2.4)
	b.Activated:Connect(clic)
	return b, t
end
-- Pastille rouge « ! »
function Style.alerte(b)
	local p = Style.creer("Frame", { Name = "Nouveau", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -5, 0, 5), Size = UDim2.fromOffset(21, 21), BackgroundColor3 = Style.Rouge, BorderSizePixel = 0, ZIndex = 6 }, b)
	Style.arrondir(p, "rond")
	Style.degrade(p, Color3.new(1, 1, 1), Color3.fromRGB(150, 130, 130))
	Style.contour(p, Style.Or, 1.5, 0)
	Style.texte(p, { Size = UDim2.fromScale(1, 1), TextSize = 14, FontFace = Style.Titre, Text = "!" })
	return p
end

function Style.texte(parent, props)
	local base = {
		BackgroundTransparency = 1,
		FontFace = Style.Texte,
		TextColor3 = Style.Ivoire,
		TextSize = 20,
		Text = "",
	}
	for cle, valeur in props do
		base[cle] = valeur
	end
	return Style.creer("TextLabel", base, parent)
end

-- Bouton : émail coloré cerclé d'or (`plein`, action principale) ou d'acier. Se reteinte avec Style.teindre.
function Style.teindre(b, couleur)
	b.BackgroundColor3, b.Bouton.ImageColor3 = couleur, couleur
end
function Style.bouton(parent, props, plein, clic)
	local base = {
		FontFace = Style.Titre,
		TextColor3 = Style.Ivoire,
		TextSize = 28,
		Text = "",
		BackgroundColor3 = if plein then Style.Rouge else Style.Nuit,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Modal = true, -- libère la souris sur PC quand le bouton est visible
	}
	for cle, valeur in props do
		base[cle] = valeur
	end
	local mot = base.Text -- écrit dans une étiquette, au-dessus de la matière
	base.Text = ""
	local b = Style.creer("TextButton", base, parent)
	if mot ~= "" then
		Style.lisere(Style.texte(b, { Name = "Titre", Size = UDim2.new(1, 0, 1, -2), Text = mot, TextSize = base.TextSize, TextColor3 = base.TextColor3, FontFace = base.FontFace, ZIndex = 3 }), 2)
	end
	Style.arrondir(b, 10)
	Style.matiere(b, "Bouton", base.BackgroundColor3, 0.17)
	Style.matiere(b, if plein then "CadreOr" else "CadreAcier", nil, 0.17)
	b.Activated:Connect(clic)
	return b
end

return Style
