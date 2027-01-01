-- Fin de match : ce que le match a rapporté, ligne par ligne, puis la barre d'XP qui monte et les lots gagnés.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local T = require(Shared:WaitForChild("Textes"))
local Niveaux = require(Shared:WaitForChild("Niveaux"))
local Style = require(script.Parent:WaitForChild("Style"))
local Lots = require(script.Parent:WaitForChild("Lots"))
local cadre, texte = Style.cadre, Style.texte
local U, O = UDim2.new, UDim2.fromOffset
local G, D = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
return function(gui)
	local R = {}
	local f = cadre(gui, { Name = "Recap", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = O(640, 330), BackgroundTransparency = 0.05, Visible = false, ZIndex = 9 })
	Style.arrondir(f, 8)
	R.cadre = f
	local titre = texte(f, { Name = "Titre", Position = O(20, 8), Size = O(330, 40), FontFace = Style.Titre, TextSize = 32, TextXAlignment = G, ZIndex = 10 })
	local lignes = {}
	for i = 1, 9 do
		local l = cadre(f, { Name = "L" .. i, Position = O(20, 54 + (i - 1) * 24), Size = O(330, 21), BackgroundColor3 = Style.Bleu, Visible = false, ZIndex = 10 })
		Style.arrondir(l, 3)
		lignes[i] = {
			l = l,
			nom = texte(l, { Name = "Nom", Position = O(8, 0), Size = U(1, -150, 1, 0), TextSize = 11, TextXAlignment = G, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 11 }),
			pieces = texte(l, { Name = "Pieces", AnchorPoint = Vector2.new(1, 0), Position = U(1, -78, 0, 0), Size = U(0, 60, 1, 0), FontFace = Style.Titre, TextSize = 14, TextColor3 = Style.Or, TextXAlignment = D, ZIndex = 11 }),
			xp = texte(l, { Name = "XP", AnchorPoint = Vector2.new(1, 0), Position = U(1, -8, 0, 0), Size = U(0, 66, 1, 0), FontFace = Style.Titre, TextSize = 14, TextColor3 = Style.Cyan, TextXAlignment = D, ZIndex = 11 }),
		}
	end
	local total = cadre(f, { Name = "Total", AnchorPoint = Vector2.new(0, 1), Position = U(0, 20, 1, -14), Size = O(330, 38), BackgroundColor3 = Style.Acier, ZIndex = 10 })
	Style.arrondir(total, 4)
	texte(total, { Name = "Mot", Position = O(10, 0), Size = O(120, 38), FontFace = Style.Titre, TextSize = 18, TextXAlignment = G, Text = T("TOTAL"), ZIndex = 11 })
	Style.icone(total, "Piece", { Position = O(150, 19), Size = O(20, 20), ImageColor3 = Style.Or, ZIndex = 11 })
	local tPieces = texte(total, { Name = "Pieces", Position = O(165, 0), Size = O(70, 38), FontFace = Style.Titre, TextSize = 22, TextColor3 = Style.Or, TextXAlignment = G, ZIndex = 11 })
	local tXP = texte(total, { Name = "XP", AnchorPoint = Vector2.new(1, 0), Position = U(1, -10, 0, 0), Size = O(100, 38), FontFace = Style.Titre, TextSize = 22, TextColor3 = Style.Cyan, TextXAlignment = D, ZIndex = 11 })
	-- À droite : le niveau
	local d = cadre(f, { Name = "Niveau", Position = O(366, 14), Size = U(1, -380, 1, -28), BackgroundColor3 = Style.Bleu, ZIndex = 10 })
	Style.arrondir(d, 6)
	texte(d, { Name = "Mot", Position = O(0, 10), Size = U(1, 0, 0, 16), TextSize = 11, TextColor3 = Style.Gris, Text = T("NIVEAU"), ZIndex = 11 })
	local num = texte(d, { Name = "Numero", Position = O(0, 22), Size = U(1, 0, 0, 62), FontFace = Style.Titre, TextSize = 56, ZIndex = 11 })
	local rail = cadre(d, { Name = "Rail", Position = O(18, 90), Size = U(1, -36, 0, 10), BackgroundColor3 = Style.Nuit, ZIndex = 11 })
	Style.arrondir(rail, "rond")
	local plein = cadre(rail, { Name = "Plein", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Style.Cyan, ZIndex = 12 })
	Style.arrondir(plein, "rond")
	local compte = texte(d, { Name = "Compte", Position = O(18, 102), Size = U(1, -36, 0, 18), TextSize = 11, TextColor3 = Style.Gris, ZIndex = 11 })
	local lotTitre = texte(d, { Name = "LotTitre", Position = O(10, 126), Size = U(1, -20, 0, 20), FontFace = Style.Titre, TextSize = 15, ZIndex = 11 })
	local lotBoite = cadre(d, { Name = "Lots", Position = O(10, 148), Size = U(1, -20, 0, 96), BackgroundTransparency = 1, ZIndex = 11 })
	local suite, suiteMot = Style.bouton(d, { Name = "Suite", AnchorPoint = Vector2.new(0, 1), Position = U(0, 12, 1, -12), Size = U(1, -24, 0, 36), ZIndex = 11 }, T("VOIR LES NOTES"), 16, Style.Vif)
	suiteMot.ZIndex = 12
	local apres = nil
	suite.Activated:Connect(function()
		Style.jouer("Clic", 0.4)
		local g = apres
		apres = nil
		if g then
			g()
		end
	end)
	local function montrerLots(l, mot)
		lotTitre.Text = mot
		for _, o in lotBoite:GetChildren() do
			o:Destroy()
		end
		local n = math.min(#l, 3)
		for i = 1, n do
			local c = cadre(lotBoite, { Name = "Lot" .. i, Position = U((i - 1) / n, 2, 0, 0), Size = U(1 / n, -4, 1, 0), BackgroundColor3 = Style.Acier, ZIndex = 11 })
			Style.arrondir(c, 5)
			Lots.image(c, l[i], U(0.5, 0, 0, 34), if n == 3 then 36 else 46, 12)
			local nom, genre = Lots.mots(l[i])
			texte(c, { Name = "Nom", Position = O(2, 64), Size = U(1, -4, 0, 16), FontFace = Style.Titre, TextSize = if n == 1 then 15 else 11, TextTruncate = Enum.TextTruncate.AtEnd, Text = nom, ZIndex = 12 })
			texte(c, { Name = "Genre", Position = O(2, 79), Size = U(1, -4, 0, 12), TextSize = 8.5, TextColor3 = Lots.couleur(l[i]), Text = genre, ZIndex = 12 })
		end
	end
	local jeton = 0
	local function ecrireNiveau(n, dans, besoin)
		num.Text = tostring(n)
		compte.Text = if besoin == 0 then T("NIVEAU MAXIMUM") else dans .. " / " .. besoin .. " XP"
	end
	-- r : { resultat, lignes = { { nom, fois, pieces, xp } }, avant, apres, lots } ; fin : quand on passe à la suite ; nil : on range
	function R.montrer(r, fin)
		jeton += 1
		local mien = jeton
		f.Visible, apres = r ~= nil, fin
		if not r then
			return
		end
		titre.Text = T(if r.resultat == "Victoire" then "VICTOIRE" elseif r.resultat == "Defaite" then "DÉFAITE" else "MATCH NUL")
		titre.TextColor3 = if r.resultat == "Victoire" then Style.Vif elseif r.resultat == "Defaite" then Style.Rouge else Style.Blanc
		local p, x = 0, 0
		for i, l in lignes do
			local q = r.lignes[i]
			l.l.Visible = q ~= nil
			if q then
				p += q[3]
				x += q[4]
				l.nom.Text = T(q[1]) .. (if q[2] > 1 then "  ×" .. q[2] else "")
				l.pieces.Text, l.xp.Text = if q[3] > 0 then "+" .. q[3] else "", if q[4] > 0 then "+" .. q[4] .. " XP" else ""
			end
		end
		tPieces.Text, tXP.Text = "+" .. p, "+" .. x .. " XP"
		-- La barre se remplit, niveau après niveau
		local n, dans, besoin = Niveaux.de(r.avant)
		local nf, df, bf = Niveaux.de(r.apres)
		ecrireNiveau(n, dans, besoin)
		num.TextColor3 = Style.Blanc
		plein.Size = UDim2.fromScale(if besoin > 0 then dans / besoin else 1, 1)
		montrerLots({ Niveaux.lot(math.min(n + 1, Niveaux.Max)) }, if n >= Niveaux.Max then T("TU AS TOUT GAGNÉ") else T("PROCHAIN LOT"))
		task.spawn(function()
			task.wait(0.7)
			while n < nf and jeton == mien do
				Style.animer(plein, 0.55, { Size = UDim2.fromScale(1, 1) })
				task.wait(0.6)
				if jeton ~= mien then
					return
				end
				n += 1
				plein.Size = UDim2.fromScale(0, 1)
				ecrireNiveau(n, 0, if n < Niveaux.Max then Niveaux.cout(n) else 0)
				num.TextColor3 = Style.Vif
				Style.jouer("Achat", 0.6)
				montrerLots(r.lots, T("NIVEAU SUPÉRIEUR !"))
			end
			if jeton == mien then
				ecrireNiveau(nf, df, bf)
				Style.animer(plein, 0.7, { Size = UDim2.fromScale(if bf > 0 then df / bf else 1, 1) })
			end
		end)
	end
	return R
end
