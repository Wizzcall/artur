-- Identité visuelle : ivoire, sang et verre fumé.
local Style = {}

Style.Ivoire = Color3.fromRGB(234, 226, 208)
Style.Gris = Color3.fromRGB(158, 150, 138)
Style.Sang = Color3.fromRGB(168, 24, 22)
Style.Or = Color3.fromRGB(206, 170, 98)
Style.Nuit = Color3.fromRGB(12, 11, 13)
Style.Titre = Enum.Font.Garamond
Style.Machine = Enum.Font.SpecialElite
Style.Texte = Enum.Font.GothamMedium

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

-- Bouton large : verre sombre, filet ivoire ; `plein` pour l'action principale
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
	Style.arrondir(b, 8)
	Style.contour(b, if plein then Color3.fromRGB(226, 92, 80) else Style.Ivoire, 1.4, if plein then 0.35 else 0.6)
	b.Activated:Connect(clic)
	return b
end

return Style
