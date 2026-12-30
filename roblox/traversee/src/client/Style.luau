-- Identité visuelle : Nouvel An : bleu nuit, rose, or et ampoules, tout en rondeur.
local Style = {}

Style.Ivoire = Color3.fromRGB(255, 255, 255)
Style.Gris = Color3.fromRGB(214, 212, 250)
Style.Sang = Color3.fromRGB(232, 36, 118)
Style.Or = Color3.fromRGB(255, 210, 74)
Style.Nuit = Color3.fromRGB(92, 60, 200)
Style.Encre = Color3.fromRGB(20, 16, 58)
Style.Ciel = Color3.fromRGB(36, 116, 250)
Style.Corail = Color3.fromRGB(255, 120, 80)
Style.Titre = Enum.Font.FredokaOne
Style.Machine = Enum.Font.FredokaOne
Style.Texte = Enum.Font.GothamBold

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
	return Style.creer("UIStroke", { Color = Style.Encre, Thickness = epaisseur, LineJoinMode = Enum.LineJoinMode.Round }, o)
end

-- Rangée d'ampoules dorées sur le bord supérieur d'un cadre large de `largeur`
function Style.ampoules(o, largeur, z, k)
	k = k or 1
	local n = math.floor(largeur / (22 * k))
	for i = 0, n do
		local a = Style.creer("Frame", { Name = "Lampe", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(12 + i * (largeur - 24) / n, 0), Size = UDim2.fromOffset(10 * k, 10 * k), BackgroundColor3 = if i % 2 == 0 then Style.Or else Style.Ivoire, BorderSizePixel = 0, ZIndex = z or 4 }, o)
		Style.arrondir(a, "rond")
	end
end

-- Dégradé vertical, multiplié par la couleur du cadre
function Style.degrade(o, haut, bas)
	return Style.creer("UIGradient", { Rotation = 90, Color = ColorSequence.new(haut, bas) }, o)
end
-- Bouton en relief : dessus clair, tranche sombre en bas
function Style.relief(o)
	local B, F, S = Color3.new(1, 1, 1), Color3.fromRGB(222, 218, 236), Color3.fromRGB(150, 140, 180)
	return Style.creer("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, B), ColorSequenceKeypoint.new(0.87, F), ColorSequenceKeypoint.new(0.871, S), ColorSequenceKeypoint.new(1, S) }) }, o)
end
-- Pièce d'or dessinée, sans image
function Style.piece(parent, t, position)
	local p = Style.creer("Frame", { Name = "Piece", AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromOffset(t, t), BackgroundColor3 = Color3.fromRGB(226, 140, 20), BorderSizePixel = 0, ZIndex = 3 }, parent)
	Style.arrondir(p, "rond")
	local d = Style.creer("Frame", { Name = "Dessus", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromScale(0.86, 0.86), BackgroundColor3 = Style.Or, BorderSizePixel = 0 }, p)
	Style.arrondir(d, "rond")
	Style.texte(d, { Name = "Etoile", Size = UDim2.fromScale(1, 1), TextSize = t * 0.62, Text = "★", TextColor3 = Color3.fromRGB(232, 146, 20) })
	return p
end
-- Sac de courses dessiné
function Style.sac(parent, t, position)
	local s = Style.creer("Frame", { Name = "Sac", AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromOffset(t, t), BackgroundTransparency = 1 }, parent)
	local anse = Style.creer("Frame", { Name = "Anse", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.04), Size = UDim2.fromScale(0.44, 0.6), BackgroundTransparency = 1 }, s)
	Style.arrondir(anse, "rond")
	Style.contour(anse, Style.Ivoire, t * 0.08, 0)
	local corps = Style.creer("Frame", { Name = "Corps", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.98), Size = UDim2.fromScale(0.84, 0.66), BackgroundColor3 = Style.Or, BorderSizePixel = 0, ZIndex = 2 }, s)
	Style.arrondir(corps, math.floor(t * 0.16))
	Style.texte(corps, { Name = "Etoile", Size = UDim2.fromScale(1, 1), TextSize = t * 0.5, Text = "★", TextColor3 = Style.Sang })
	return s
end
-- Pastille « pièce + nombre » ; renvoie le texte du nombre
function Style.porteMonnaie(parent, nom, props)
	local base = { Name = nom, BackgroundColor3 = Style.Encre, BorderSizePixel = 0 }
	for cle, v in props do
		base[cle] = v
	end
	local f = Style.creer("Frame", base, parent)
	Style.arrondir(f, "rond")
	Style.contour(f, Style.Or, 2, 0)
	local h = base.Size.Y.Offset
	Style.piece(f, h - 8, UDim2.new(0, h / 2, 0.5, 0))
	return Style.texte(f, { Name = "Nombre", Position = UDim2.fromOffset(h, 0), Size = UDim2.new(1, -h - 8, 1, 0), TextSize = h * 0.56, Font = Style.Titre, Text = "0" })
end

function Style.texte(parent, props)
	local base = {
		BackgroundTransparency = 1,
		Font = Style.Texte,
		TextColor3 = Style.Ivoire,
		TextSize = 20,
		Text = "",
	}
	for cle, valeur in props do
		base[cle] = valeur
	end
	return Style.creer("TextLabel", base, parent)
end

-- Bouton large : fond bleu, filet blanc ; `plein` pour l'action principale
function Style.bouton(parent, props, plein, clic)
	local base = {
		Font = Style.Titre,
		TextColor3 = Style.Ivoire,
		TextSize = 28,
		Text = "",
		BackgroundColor3 = if plein then Style.Sang else Style.Nuit,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Modal = true, -- libère la souris sur PC quand le bouton est visible
	}
	for cle, valeur in props do
		base[cle] = valeur
	end
	local b = Style.creer("TextButton", base, parent)
	Style.arrondir(b, 14)
	Style.relief(b)
	Style.contour(b, Style.Ivoire, 2.5, 0)
	b.Activated:Connect(clic)
	return b
end

return Style
