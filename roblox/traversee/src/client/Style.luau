-- Identité visuelle : bleu ciel, blanc et orange, tout en rondeur.
local Style = {}

Style.Ivoire = Color3.fromRGB(255, 255, 255)
Style.Gris = Color3.fromRGB(200, 220, 240)
Style.Sang = Color3.fromRGB(255, 112, 40)
Style.Or = Color3.fromRGB(255, 220, 90)
Style.Nuit = Color3.fromRGB(24, 78, 140)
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
		BackgroundTransparency = if plein then 0.05 else 0.25,
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Modal = true, -- libère la souris sur PC quand le bouton est visible
	}
	for cle, valeur in props do
		base[cle] = valeur
	end
	local b = Style.creer("TextButton", base, parent)
	Style.arrondir(b, 14)
	Style.contour(b, if plein then Color3.fromRGB(255, 200, 150) else Style.Ivoire, 1.4, if plein then 0.35 else 0.6)
	b.Activated:Connect(clic)
	return b
end

return Style
