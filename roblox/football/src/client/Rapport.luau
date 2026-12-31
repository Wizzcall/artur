-- Le rapport de l'observateur : la note, les quatre critères, et chaque décision comparée à la bonne.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local T = require(Shared:WaitForChild("Textes"))
local Style = require(script.Parent:WaitForChild("Style"))
local cadre, texte, creer = Style.cadre, Style.texte, Style.creer
local U, O = UDim2.new, UDim2.fromOffset
local G, D = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local FIN = Enum.TextTruncate.AtEnd
local R = {}
R.Actes = { CoupFranc = "Coup franc", Penalty = "Penalty", Simulation = "Simulation", HorsJeu = "Hors-jeu", Balle = "Balle à terre", Laisser = "Laisser jouer", Avantage = "Avantage", AvantagePerdu = "Avantage perdu" }
R.Genres = { Faute = "Faute", Propre = "Tacle propre", Simulation = "Simulation", HorsJeu = "Hors-jeu", Main = "Main", Contestation = "Contestation", Rien = "Sifflé pour rien" }
local CARTONS = { [0] = "", "jaune", "rouge" }
-- « Penalty + jaune »
function R.decision(acte, carton, genre)
	local c = T(CARTONS[carton] or "")
	if genre == "Contestation" then
		return if carton == 0 then T("Calmer") else T("Carton") .. " " .. c
	end
	return T(R.Actes[acte] or acte) .. (if carton > 0 then " + " .. c else "")
end
function R.couleur(n) -- de 0 à 10
	return if n >= 7.5 then Style.Vif elseif n >= 5.5 then Style.Or else Style.Rouge
end
local CRITERES = { "DÉCISIONS", "PLACEMENT", "MAÎTRISE", "TEMPS" }
function R.construire(parent, z)
	local x = { barres = {}, lignes = {} }
	local gauche = cadre(parent, { Name = "Note", Size = U(0, 176, 1, 0), BackgroundColor3 = Style.Bleu, ZIndex = z })
	Style.arrondir(gauche)
	texte(gauche, { Name = "Titre", Position = O(12, 8), Size = U(1, -24, 0, 14), TextSize = 10, TextColor3 = Style.Gris, TextXAlignment = G, Text = T("NOTE DE L'OBSERVATEUR"), ZIndex = z + 1 })
	x.note = texte(gauche, { Name = "Valeur", Position = O(12, 20), Size = O(120, 64), FontFace = Style.Titre, TextSize = 62, TextXAlignment = G, ZIndex = z + 1 })
	x.mot = texte(gauche, { Name = "Mot", Position = O(12, 84), Size = U(1, -24, 0, 20), FontFace = Style.Titre, TextSize = 15, TextXAlignment = G, ZIndex = z + 1 })
	for i, n in CRITERES do
		local y = 112 + (i - 1) * 32
		texte(gauche, { Name = "C" .. i, Position = O(12, y), Size = U(1, -24, 0, 14), TextSize = 10, TextXAlignment = G, TextColor3 = Style.Gris, Text = T(n), ZIndex = z + 1 })
		local v = texte(gauche, { Name = "V" .. i, Position = O(12, y), Size = U(1, -24, 0, 14), FontFace = Style.Titre, TextSize = 13, TextXAlignment = D, ZIndex = z + 1 })
		local f = cadre(gauche, { Name = "Fond" .. i, Position = O(12, y + 17), Size = U(1, -24, 0, 6), BackgroundColor3 = Style.Acier, ZIndex = z + 1 })
		Style.arrondir(f, "rond")
		local p = cadre(f, { Name = "Plein", Size = UDim2.fromScale(0, 1), ZIndex = z + 2 })
		Style.arrondir(p, "rond")
		x.barres[i] = { v = v, p = p }
	end
	local liste = creer("ScrollingFrame", { Name = "Decisions", Position = O(184, 0), Size = U(1, -184, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = Style.Gris, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = O(0, 0), ZIndex = z }, parent)
	x.vide = texte(liste, { Name = "Vide", Size = U(1, 0, 0, 60), TextSize = 13, TextColor3 = Style.Gris, Text = T("Match simulé : pas de détail des décisions"), Visible = false, ZIndex = z + 1 })
	local function ligne(i)
		local l = x.lignes[i]
		if not l then
			local f = cadre(liste, { Name = "D" .. i, Position = O(0, (i - 1) * 35), Size = U(1, -6, 0, 32), BackgroundColor3 = Style.Bleu, ZIndex = z })
			Style.arrondir(f, 3)
			l = {
				f = f,
				bord = cadre(f, { Name = "Bord", Size = U(0, 4, 1, 0), ZIndex = z + 1 }),
				min = texte(f, { Name = "Minute", Position = O(8, 0), Size = U(0, 34, 1, 0), FontFace = Style.Titre, TextSize = 15, TextColor3 = Style.Gris, ZIndex = z + 1 }),
				genre = texte(f, { Name = "Genre", Position = O(48, 0), Size = U(0.36, -40, 1, 0), FontFace = Style.Titre, TextSize = 14, TextXAlignment = G, TextTruncate = FIN, ZIndex = z + 1 }),
				choix = texte(f, { Name = "Choix", Position = U(0.36, 12, 0, 2), Size = U(0.64, -56, 0, 15), TextSize = 11, TextXAlignment = G, TextTruncate = FIN, ZIndex = z + 1 }),
				vrai = texte(f, { Name = "Vrai", Position = U(0.36, 12, 0, 16), Size = U(0.64, -56, 0, 13), TextSize = 10, TextColor3 = Style.Gris, TextXAlignment = G, TextTruncate = FIN, ZIndex = z + 1 }),
				pts = texte(f, { Name = "Points", AnchorPoint = Vector2.new(1, 0), Position = U(1, -8, 0, 0), Size = U(0, 36, 1, 0), FontFace = Style.Titre, TextSize = 15, TextXAlignment = D, ZIndex = z + 1 }),
			}
			x.lignes[i] = l
		end
		l.f.Visible = true
		return l
	end
	function x.remplir(r)
		local c = R.couleur(r.note)
		x.note.Text, x.note.TextColor3 = string.format("%.1f", r.note), c
		x.mot.Text, x.mot.TextColor3 = T(if r.note >= 8.5 then "MATCH DE RÉFÉRENCE" elseif r.note >= 7 then "BON ARBITRAGE" elseif r.note >= 5.5 then "MATCH MOYEN" else "MATCH RATÉ"), c
		for i, b in x.barres do
			local v = r.d and r.d[i]
			b.v.Text = if v then v .. " %" else "—"
			b.p.Size, b.p.BackgroundColor3 = UDim2.fromScale(math.clamp((v or 0) / 100, 0, 1), 1), R.couleur((v or 0) / 10)
		end
		local d = r.l or {}
		x.vide.Visible = r.d == nil
		for i, e in d do
			local l = ligne(i)
			local n = e[7]
			local k = if n >= 80 then Style.Vif elseif n >= 40 then Style.Or else Style.Rouge
			l.bord.BackgroundColor3, l.pts.TextColor3 = k, k
			l.min.Text, l.genre.Text, l.pts.Text = e[1] .. "'", T(R.Genres[e[2]] or e[2]), n .. " %"
			l.choix.Text = T("Toi") .. " : " .. (if e[2] == "Rien" then T("coup de sifflet sans raison") else R.decision(e[3], e[4], e[2]))
			l.vrai.Text = if n >= 80 then T("Bonne décision") else T("Il fallait") .. " : " .. R.decision(e[5], e[6], e[2])
		end
		for i, l in x.lignes do
			if i > #d then
				l.f.Visible = false
			end
		end
		liste.CanvasSize = O(0, #d * 35)
		liste.CanvasPosition = Vector2.zero
	end
	return x
end
return R
