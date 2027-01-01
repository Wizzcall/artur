-- Page MON NIVEAU : la barre d'XP, la route des quarante lots, ce qui rapporte, et les statistiques de toujours.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local T = require(Shared:WaitForChild("Textes"))
local Config = require(Shared:WaitForChild("Config"))
local Niveaux = require(Shared:WaitForChild("Niveaux"))
local Style = require(script.Parent:WaitForChild("Style"))
local Lots = require(script.Parent:WaitForChild("Lots"))
local creer, cadre, texte = Style.creer, Style.cadre, Style.texte
local U, O = UDim2.new, UDim2.fromOffset
local G, D = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local moi = game:GetService("Players").LocalPlayer
local PAS = 116
return function(page)
	local P = {}
	local num = texte(page, { Name = "Numero", Position = O(0, 0), Size = O(74, 56), BackgroundTransparency = 0, BackgroundColor3 = Style.Cyan, TextColor3 = Style.Nuit, FontFace = Style.Titre, TextSize = 40 })
	Style.arrondir(num)
	texte(page, { Name = "Mot", Position = O(88, 0), Size = O(300, 28), FontFace = Style.Titre, TextSize = 22, TextXAlignment = G, Text = T("MON NIVEAU") })
	local compte = texte(page, { Name = "Compte", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = O(260, 28), FontFace = Style.Titre, TextSize = 17, TextColor3 = Style.Cyan, TextXAlignment = D })
	local rail = cadre(page, { Name = "Rail", Position = O(88, 36), Size = U(1, -88, 0, 12), BackgroundColor3 = Style.Acier })
	Style.arrondir(rail, "rond")
	local plein = cadre(rail, { Name = "Plein", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Style.Cyan })
	Style.arrondir(plein, "rond")
	local route = creer("ScrollingFrame", { Name = "Route", Position = O(0, 68), Size = U(1, 0, 1, -190), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = Style.Cyan, ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = O((Niveaux.Max - 1) * PAS, 0) }, page)
	local cartes = {}
	for n = 2, Niveaux.Max do
		local lot = Niveaux.lot(n)
		local c = cadre(route, { Name = "N" .. n, Position = O((n - 2) * PAS + 2, 2), Size = U(0, PAS - 8, 1, -10), BackgroundColor3 = Style.Bleu })
		Style.arrondir(c)
		local teinte = Lots.couleur(lot)
		texte(c, { Name = "Niveau", Position = O(8, 3), Size = O(60, 20), FontFace = Style.Titre, TextSize = 15, TextXAlignment = G, TextColor3 = if lot.id then teinte else Style.Blanc, Text = tostring(n) })
		local image = Lots.image(c, lot, U(0.5, 0, 0.45, 0), if lot.id then 50 else 32)
		local nom, genre = Lots.mots(lot)
		local mNom = texte(c, { Name = "Nom", AnchorPoint = Vector2.new(0, 1), Position = U(0, 3, 1, -18), Size = U(1, -6, 0, 17), FontFace = Style.Titre, TextSize = if lot.id then 11.5 else 15, TextTruncate = Enum.TextTruncate.AtEnd, Text = nom })
		local mGenre = texte(c, { Name = "Genre", AnchorPoint = Vector2.new(0, 1), Position = U(0, 3, 1, -5), Size = U(1, -6, 0, 13), TextSize = 9, TextColor3 = Style.Gris, Text = genre })
		cartes[n] = { lot = lot, c = c, image = image, nom = mNom, genre = mGenre, bord = Style.contour(c, Style.Cyan, 2), fait = Style.icone(c, "Coupe", { Name = "Fait", AnchorPoint = Vector2.new(1, 0), Position = U(1, -6, 0, 5), Size = O(15, 15), ImageColor3 = Style.Vif }) }
	end
	-- Ce qui rapporte
	local bas = cadre(page, { Name = "Gains", AnchorPoint = Vector2.new(0, 1), Position = U(0, 0, 1, -62), Size = U(1, 0, 0, 52), BackgroundTransparency = 1 })
	local l = { { "VICTOIRE", Config.Gains.Victoire, Niveaux.Resultats.Victoire }, { "MATCH JOUÉ", Config.Gains.Defaite, Niveaux.Resultats.Defaite } }
	for _, x in Niveaux.Actions do
		table.insert(l, { ({ But = "UN BUT", Passe = "UNE PASSE DÉCISIVE", Arret = "UN ARRÊT", Recup = "UN BALLON REPRIS", Dribble = "UN DRIBBLE" })[x.id], Config.Gains[x.id], x.xp })
	end
	for i, x in l do
		local c = cadre(bas, { Name = "G" .. i, Position = UDim2.fromScale((i - 1) / #l, 0), Size = U(1 / #l, -5, 1, 0), BackgroundColor3 = Style.Bleu })
		Style.arrondir(c)
		texte(c, { Name = "Quoi", Position = O(2, 4), Size = U(1, -4, 0, 14), TextSize = 8.5, TextColor3 = Style.Gris, TextTruncate = Enum.TextTruncate.AtEnd, Text = T(x[1]) })
		texte(c, { Name = "XP", Position = O(2, 16), Size = U(1, -4, 0, 18), FontFace = Style.Titre, TextSize = 14, TextColor3 = Style.Cyan, Text = "+" .. x[3] .. " XP" })
		texte(c, { Name = "Pieces", Position = O(2, 32), Size = U(1, -4, 0, 16), FontFace = Style.Titre, TextSize = 12, TextColor3 = Style.Or, Text = "+" .. x[2] .. " " .. T("crédits") })
	end
	-- Depuis le début
	local stats = {}
	for i, x in { { "Matchs", "MATCHS" }, { "Victoires", "VICTOIRES" }, { "Buts", "BUTS" }, { "Passes", "PASSES DÉCISIVES" }, { "Arrets", "ARRÊTS" } } do
		local c = cadre(page, { Name = "S" .. x[1], AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale((i - 1) / 5, 1), Size = U(0.2, -5, 0, 52), BackgroundColor3 = Style.Acier })
		Style.arrondir(c)
		stats[x[1]] = texte(c, { Name = "Valeur", Position = O(0, 2), Size = U(1, 0, 0, 30), FontFace = Style.Titre, TextSize = 25 })
		texte(c, { Name = "Mot", Position = O(2, 32), Size = U(1, -4, 0, 14), TextSize = 9.5, TextColor3 = Style.Gris, Text = T(x[2]) })
	end
	function P.ouvrir() -- la route s'ouvre là où on en est
		local n = Niveaux.de(moi:GetAttribute("XP") or 0)
		route.CanvasPosition = Vector2.new(math.max(0, (n - 3) * PAS), 0)
	end
	function P.dessiner()
		local n, dans, besoin = Niveaux.de(moi:GetAttribute("XP") or 0)
		num.Text = tostring(n)
		compte.Text = if besoin == 0 then T("NIVEAU MAXIMUM") else dans .. " / " .. besoin .. " XP"
		plein.Size = UDim2.fromScale(if besoin == 0 then 1 else dans / besoin, 1)
		for k, x in cartes do
			x.fait.Visible, x.bord.Enabled = k <= n, k == n + 1
			x.c.BackgroundColor3 = if k <= n then Style.Acier else Style.Bleu
			x.image.ImageTransparency = if k <= n + 1 then 0 else 0.35
			x.nom.Text, x.genre.Text = Lots.mots(x.lot)
		end
		for cle, m in stats do
			m.Text = tostring(moi:GetAttribute(cle) or 0)
		end
	end
	return P
end
