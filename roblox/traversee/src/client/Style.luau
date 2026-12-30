-- Identité visuelle : verre sombre, traits fins, lettres condensées, une seule couleur d'accent.
local Style = {}
local rgb = Color3.fromRGB

Style.Ivoire = rgb(240, 242, 246)
Style.Gris = rgb(146, 154, 170)
Style.Or = rgb(226, 188, 112)
Style.Sang = rgb(214, 74, 70)
Style.Ciel = rgb(104, 168, 226)
Style.Corail = rgb(236, 112, 88)
Style.Vert = rgb(126, 200, 150)
Style.Fond = rgb(12, 14, 19) -- fenêtres
Style.Carte = rgb(25, 29, 37) -- cases posées sur une fenêtre
Style.Encre = rgb(14, 16, 21)
local OSWALD, GOTHAM = "rbxasset://fonts/families/Oswald.json", "rbxasset://fonts/families/GothamSSm.json"
Style.Titre = Font.new(OSWALD, Enum.FontWeight.SemiBold)
Style.Texte = Font.new(GOTHAM, Enum.FontWeight.Medium)
Style.Gras = Font.new(GOTHAM, Enum.FontWeight.Bold)

function Style.creer(classe, props, parent)
	local o = Instance.new(classe)
	for cle, valeur in props do
		o[cle] = valeur
	end
	o.Parent = parent
	return o
end
local creer = Style.creer

function Style.arrondir(o, rayon)
	return creer("UICorner", { CornerRadius = if rayon == "rond" then UDim.new(1, 0) else UDim.new(0, rayon or 4) }, o)
end

-- Trait fin autour d'un cadre
function Style.contour(o, couleur, epaisseur, transparence)
	return creer("UIStroke", { Color = couleur or Style.Ivoire, Thickness = epaisseur or 1, Transparency = transparence or 0.86, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
-- Rectangle plein, sans bordure
function Style.bloc(parent, nom, x, y, l, h, couleur, transparence)
	return creer("Frame", { Name = nom, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(l, h), BackgroundColor3 = couleur, BackgroundTransparency = transparence or 0, BorderSizePixel = 0 }, parent)
end
-- Fenêtre : verre sombre et filet clair
function Style.fenetre(parent, props)
	local base = { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Style.Fond, BackgroundTransparency = 0.04, BorderSizePixel = 0 }
	for cle, v in props do
		base[cle] = v
	end
	local f = creer("Frame", base, parent)
	Style.arrondir(f, 6)
	Style.contour(f)
	return f
end

function Style.degrade(o, haut, bas)
	return creer("UIGradient", { Rotation = 90, Color = ColorSequence.new(haut, bas) }, o)
end

function Style.texte(parent, props)
	local base = { BackgroundTransparency = 1, FontFace = Style.Texte, TextColor3 = Style.Ivoire, TextSize = 14, Text = "" }
	for cle, valeur in props do
		base[cle] = valeur
	end
	return creer("TextLabel", base, parent)
end

-- Pièce : un simple disque doré cerclé
function Style.piece(parent, t, position)
	local p = creer("Frame", { Name = "Piece", AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromOffset(t, t), BackgroundColor3 = Style.Or, BorderSizePixel = 0, ZIndex = 3 }, parent)
	Style.arrondir(p, "rond")
	local d = creer("Frame", { Name = "Creux", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.62), BackgroundColor3 = rgb(150, 116, 56), BorderSizePixel = 0 }, p)
	Style.arrondir(d, "rond")
	return p
end
-- « pièce + nombre » ; renvoie le texte du nombre
function Style.porteMonnaie(parent, nom, props)
	local base = { Name = nom, BackgroundColor3 = Style.Fond, BackgroundTransparency = 0.25, BorderSizePixel = 0 }
	for cle, v in props do
		base[cle] = v
	end
	local f = creer("Frame", base, parent)
	Style.arrondir(f, 4)
	Style.contour(f)
	local h = base.Size.Y.Offset
	Style.piece(f, 12, UDim2.new(0, 16, 0.5, 0))
	return Style.texte(f, { Name = "Nombre", Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -40, 1, 0), TextSize = h * 0.64, FontFace = Style.Titre, Text = "0", TextXAlignment = Enum.TextXAlignment.Right })
end

-- Icônes au trait, toutes du même gris clair
local function trait(parent, x, y, l, h, rotation)
	local f = creer("Frame", { Name = "Trait", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 0.5, y), Size = UDim2.fromOffset(l, h), Rotation = rotation or 0, BackgroundColor3 = Style.Ivoire, BorderSizePixel = 0 }, parent)
	return f
end
local function anneau(parent, y, l, h, rayon)
	local f = creer("Frame", { Name = "Anneau", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, y), Size = UDim2.fromOffset(l, h), BackgroundTransparency = 1 }, parent)
	Style.arrondir(f, rayon or "rond")
	Style.contour(f, Style.Ivoire, 1.5, 0)
	return f
end
local ICONES = {
	Boutique = function(p)
		anneau(p, 3, 17, 13, 2)
		trait(p, -4.5, -6, 1.5, 5)
		trait(p, 4.5, -6, 1.5, 5)
		trait(p, 0, -8.5, 10.5, 1.5)
	end,
	Roue = function(p)
		anneau(p, 0, 20, 20)
		for a = 0, 2 do
			trait(p, 0, 0, 1.5, 20, a * 60)
		end
	end,
	Regarder = function(p)
		anneau(p, 0, 22, 13)
		Style.arrondir(trait(p, 0, 0, 7, 7), "rond")
	end,
	Pause = function(p)
		trait(p, -4, 0, 3, 16)
		trait(p, 4, 0, 3, 16)
	end,
	Fermer = function(p)
		trait(p, 0, 0, 18, 1.5, 45)
		trait(p, 0, 0, 18, 1.5, -45)
	end,
}
function Style.icone(parent, nom, position)
	local p = creer("Frame", { Name = "Icone", AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1, ZIndex = 2 }, parent)
	ICONES[nom](p)
	return p
end

-- Ligne du menu : icône, mot, et un filet doré quand il y a du nouveau
function Style.tuile(parent, nom, y, mot, clic)
	local b = creer("TextButton", { Name = nom, Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(144, 38), Text = "", AutoButtonColor = true, Modal = true, BackgroundColor3 = Style.Fond, BackgroundTransparency = 0.25, BorderSizePixel = 0 }, parent)
	Style.arrondir(b, 4)
	Style.contour(b)
	Style.icone(b, nom:gsub("^Ouvrir", ""), UDim2.new(0, 22, 0.5, 0))
	local t = Style.texte(b, { Name = "Mot", Position = UDim2.fromOffset(44, 0), Size = UDim2.new(1, -52, 1, 0), TextSize = 19, FontFace = Style.Titre, Text = mot, TextXAlignment = Enum.TextXAlignment.Left })
	b.Activated:Connect(clic)
	return b, t
end
-- Point doré : du nouveau ici
function Style.alerte(b)
	local p = creer("Frame", { Name = "Nouveau", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = Style.Or, BorderSizePixel = 0, ZIndex = 4 }, b)
	Style.arrondir(p, "rond")
	return p
end

-- `plein` : bouton clair, pour l'action principale ; sinon, bouton discret au trait
function Style.bouton(parent, props, plein, clic)
	local base = {
		FontFace = Style.Titre,
		TextColor3 = if plein then Style.Encre else Style.Ivoire,
		TextSize = 22,
		Text = "",
		BackgroundColor3 = if plein then Style.Ivoire else Style.Carte,
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Modal = true, -- libère la souris sur PC quand le bouton est visible
	}
	for cle, valeur in props do
		base[cle] = valeur
	end
	local b = creer("TextButton", base, parent)
	Style.arrondir(b, 4)
	b.Activated:Connect(clic)
	return b
end
-- Croix de fermeture
function Style.fermer(parent, clic)
	local b = creer("TextButton", { Name = "Fermer", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(46, 44), Text = "", BackgroundTransparency = 1, Modal = true }, parent)
	Style.icone(b, "Fermer", UDim2.fromScale(0.5, 0.5))
	b.Activated:Connect(clic)
	return b
end

return Style
