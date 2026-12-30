-- Identité visuelle : Noël : rouge, vert sapin, or et neige, tout en rondeur.
local Style = {}

Style.Ivoire = Color3.fromRGB(255, 255, 255)
Style.Gris = Color3.fromRGB(206, 232, 214)
Style.Sang = Color3.fromRGB(214, 34, 48)
Style.Or = Color3.fromRGB(255, 210, 74)
Style.Nuit = Color3.fromRGB(20, 112, 62)
Style.Encre = Color3.fromRGB(12, 52, 40)
Style.Ciel = Color3.fromRGB(28, 150, 78)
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

-- Neige posée sur le bord supérieur d'un cadre large de `largeur`
function Style.neige(o, largeur, z, k)
	k = k or 1
	local n = math.floor(largeur / (15 * k))
	for i = 0, n do
		local t = (14 + (i * 7) % 9) * k
		Style.arrondir(Style.creer("Frame", { Name = "Neige", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 8 + i * (largeur - 16) / n, 0, (i * 5) % 3 - 1), Size = UDim2.fromOffset(t * 1.35, t), BackgroundColor3 = Style.Ivoire, BorderSizePixel = 0, ZIndex = z or 4 }, o), "rond")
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
