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
	Style.contour(b, if plein then Color3.fromRGB(255, 200, 150) else Style.Ivoire, 2.5, 0)
	b.Activated:Connect(clic)
	return b
end

return Style
