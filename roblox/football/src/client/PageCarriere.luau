-- L'écran CARRIÈRE : créer son joueur, prochain match, classement, coupes, calendrier, palmarès, fin de saison.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Clubs = require(Shared:WaitForChild("Clubs"))
local Carriere = require(Shared:WaitForChild("Carriere"))
local T = require(Shared:WaitForChild("Textes"))
local Style = require(script.Parent:WaitForChild("Style"))
local moi = game:GetService("Players").LocalPlayer
local creer, cadre, texte = Style.creer, Style.cadre, Style.texte
local U, O = UDim2.new, UDim2.fromOffset
local G, D = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local FIN = Enum.TextTruncate.AtEnd
local Action = game:GetService("ReplicatedStorage"):WaitForChild("Action")

return function(page, milliers)
	local P = { c = nil }
	local function dire(quoi, v)
		Action:FireServer("Carriere", quoi, v)
	end
	local function clic(b, f)
		b.Activated:Connect(function()
			Style.jouer("Clic", 0.4)
			f()
		end)
	end
	local function panneau(parent, props)
		local f = cadre(parent, props)
		f.BackgroundColor3 = Style.Bleu
		Style.arrondir(f)
		return f
	end
	local function fleche(parent, props, sens, f)
		local b = Style.bouton(parent, props, if sens < 0 then "‹" else "›", 26, Style.Acier, Style.Blanc)
		clic(b, function()
			f(sens)
		end)
		return b
	end

	------------------------------------------------ 1. pas encore de carrière
	local debut = cadre(page, { Name = "Debut", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local fiche = panneau(debut, { Name = "Fiche", Size = U(0, 270, 1, 0), ClipsDescendants = true })
	local halo = cadre(fiche, { Name = "Halo", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Style.Blanc })
	Style.arrondir(halo)
	local degrade = creer("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.7, 1), NumberSequenceKeypoint.new(1, 1) }) }, halo)
	texte(fiche, { Name = "Titre", Position = O(16, 8), Size = U(1, -32, 0, 30), FontFace = Style.Titre, TextSize = 24, TextXAlignment = G, Text = T("MA CARRIÈRE") })
	local ecu = Style.blason(fiche, { AnchorPoint = Vector2.new(0.5, 0), Position = U(0.5, 0, 0, 42), Size = O(96, 96) })
	local nomClub = texte(fiche, { Name = "Club", Position = O(10, 140), Size = U(1, -20, 0, 28), FontFace = Style.Titre, TextSize = 23, TextTruncate = FIN })
	local infoClub = texte(fiche, { Name = "Info", Position = O(10, 167), Size = U(1, -20, 0, 18), TextSize = 11, TextColor3 = Style.Blanc })
	local posteMot = texte(fiche, { Name = "Poste", AnchorPoint = Vector2.new(0, 1), Position = U(0, 46, 1, -72), Size = U(1, -92, 0, 34), FontFace = Style.Titre, TextSize = 17 })
	local commencer = Style.bouton(fiche, { Name = "Commencer", AnchorPoint = Vector2.new(0, 1), Position = U(0, 10, 1, -10), Size = U(1, -20, 0, 52) }, T("COMMENCER"), 22, Style.Vif)
	local droite = cadre(debut, { Name = "Choix", Position = O(280, 0), Size = U(1, -280, 1, 0), BackgroundTransparency = 1 })
	local ligueMot = texte(droite, { Name = "Ligue", Position = O(42, 0), Size = U(1, -84, 0, 34), BackgroundTransparency = 0, BackgroundColor3 = Style.Bleu, FontFace = Style.Titre, TextSize = 18 })
	Style.arrondir(ligueMot)
	local annonce = texte(droite, { Name = "Annonce", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = U(1, 0, 0, 34), TextSize = 11, TextColor3 = Style.Gris, TextWrapped = true, TextXAlignment = G })
	local ligueI, clubVu, posteVu = 1, Clubs.Tous[1], 11
	local cartes = {}
	for i = 1, 20 do
		local b = creer("TextButton", { Name = "Club" .. i, Position = U((i - 1) % 7 / 7, 0, (i - 1) // 7 / 3, 0), Size = U(1 / 7, -5, 1 / 3, -5), BackgroundColor3 = Style.Bleu, BorderSizePixel = 0, Text = "" }, droite:FindFirstChild("Grille") or cadre(droite, { Name = "Grille", Position = O(0, 42), Size = U(1, 5, 1, -78), BackgroundTransparency = 1 }))
		Style.arrondir(b)
		local e = Style.blason(b, { AnchorPoint = Vector2.new(0.5, 0), Position = U(0.5, 0, 0, 5), Size = O(44, 44) })
		cartes[i] = { b = b, e = e, m = texte(b, { Name = "Mot", AnchorPoint = Vector2.new(0, 1), Position = U(0, 2, 1, -2), Size = U(1, -4, 0, 24), FontFace = Style.Titre, TextSize = 10.5, TextWrapped = true }), bord = Style.contour(b, Style.Vif, 2) }
	end
	local function montrerDebut()
		local l = Clubs.Ligues[ligueI]
		ligueMot.Text = T(l.nom)
		for i, x in cartes do
			local k = l.clubs[i]
			x.b.Visible = k ~= nil
			if k then
				Style.mettreBlason(x.e, k.id)
				x.m.Text, x.bord.Enabled, x.b.BackgroundColor3 = k.nom, k == clubVu, if k == clubVu then Style.Acier else Style.Bleu
			end
		end
		Style.mettreBlason(ecu, clubVu.id)
		degrade.Color = ColorSequence.new(clubVu.c1)
		nomClub.Text = clubVu.nom
		infoClub.Text = T(clubVu.ligue.nom) .. "   ·   " .. T("FORCE") .. " " .. Carriere.force(clubVu.id)
		posteMot.Text = Style.majuscules(T(Config.Postes[posteVu].nom))
		annonce.Text = T("Une saison : le championnat, la coupe nationale et une coupe internationale. Finis dans les quatre premiers pour jouer la Coupe des Champions.")
	end
	for i, x in cartes do
		clic(x.b, function()
			clubVu = Clubs.Ligues[ligueI].clubs[i]
			montrerDebut()
		end)
	end
	local function changerLigue(s)
		ligueI = (ligueI - 1 + s) % #Clubs.Ligues + 1
		clubVu = Clubs.Ligues[ligueI].clubs[1]
		montrerDebut()
	end
	fleche(droite, { Name = "LigueAvant", Size = O(36, 34) }, -1, changerLigue)
	fleche(droite, { Name = "LigueApres", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = O(36, 34) }, 1, changerLigue)
	local function changerPoste(s)
		posteVu = (posteVu - 1 + s) % #Config.Postes + 1
		montrerDebut()
	end
	fleche(fiche, { Name = "PosteAvant", AnchorPoint = Vector2.new(0, 1), Position = U(0, 10, 1, -72), Size = O(36, 34) }, -1, changerPoste)
	fleche(fiche, { Name = "PosteApres", AnchorPoint = Vector2.new(1, 1), Position = U(1, -10, 1, -72), Size = O(36, 34) }, 1, changerPoste)
	commencer.Activated:Connect(function()
		Style.jouer("Valider", 0.55)
		dire("Creer", { club = clubVu.id, poste = posteVu })
	end)

	------------------------------------------------ 2. la saison
	local jeu = cadre(page, { Name = "Saison", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
	local match = panneau(jeu, { Name = "Match", Size = U(0, 286, 1, -92), ClipsDescendants = true })
	local mComp = texte(match, { Name = "Competition", Position = O(12, 6), Size = U(1, -24, 0, 22), FontFace = Style.Titre, TextSize = 18, TextXAlignment = G, TextColor3 = Style.Vif })
	local mTour = texte(match, { Name = "Tour", Position = O(12, 6), Size = U(1, -24, 0, 22), TextSize = 11, TextXAlignment = D, TextColor3 = Style.Gris })
	local cotes = {}
	for i = 1, 2 do
		local x = if i == 1 then 0.22 else 0.78
		cotes[i] = {
			e = Style.blason(match, { AnchorPoint = Vector2.new(0.5, 0), Position = U(x, 0, 0, 34), Size = O(66, 66) }),
			n = texte(match, { Name = "Nom" .. i, AnchorPoint = Vector2.new(0.5, 0), Position = U(x, 0, 0, 101), Size = O(124, 20), FontFace = Style.Titre, TextSize = 15, TextTruncate = FIN }),
			f = texte(match, { Name = "Force" .. i, AnchorPoint = Vector2.new(0.5, 0), Position = U(x, 0, 0, 119), Size = O(124, 14), TextSize = 10, TextColor3 = Style.Gris }),
		}
	end
	texte(match, { Name = "Contre", AnchorPoint = Vector2.new(0.5, 0), Position = U(0.5, 0, 0, 52), Size = O(50, 30), FontFace = Style.Titre, TextSize = 24, TextColor3 = Style.Gris, Text = "VS" })
	local mLieu = texte(match, { Name = "Lieu", AnchorPoint = Vector2.new(0, 1), Position = U(0, 0, 1, -62), Size = U(1, 0, 0, 16), TextSize = 10, TextColor3 = Style.Gris })
	local jouer = Style.bouton(match, { Name = "Jouer", AnchorPoint = Vector2.new(0, 1), Position = U(0, 10, 1, -10), Size = U(1, -122, 0, 48) }, T("JOUER"), 24, Style.Vif)
	local simuler = Style.bouton(match, { Name = "Simuler", AnchorPoint = Vector2.new(1, 1), Position = U(1, -10, 1, -10), Size = O(96, 48) }, T("SIMULER"), 14, Style.Acier, Style.Blanc)
	jouer.Activated:Connect(function()
		Style.jouer("Valider", 0.55)
		dire("Jouer")
	end)
	clic(simuler, function()
		dire("Simuler")
	end)
	local fMoi = panneau(jeu, { Name = "Moi", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = O(286, 84) })
	local moiNom = texte(fMoi, { Name = "Nom", Position = O(12, 4), Size = U(1, -24, 0, 22), FontFace = Style.Titre, TextSize = 15, TextXAlignment = G, TextTruncate = FIN })
	local moiSaison = texte(fMoi, { Name = "Annee", Position = O(12, 4), Size = U(1, -24, 0, 22), TextSize = 10, TextXAlignment = D, TextColor3 = Style.Gris })
	local chiffres = {}
	for i, n in { "MATCHS", "BUTS", "PASSES", "NOTE" } do
		local x = (i - 1) / 4
		chiffres[i] = texte(fMoi, { Name = "V" .. i, Position = U(x, 0, 0, 24), Size = U(0.25, 0, 0, 24), FontFace = Style.Titre, TextSize = 22 })
		texte(fMoi, { Name = "N" .. i, Position = U(x, 0, 0, 46), Size = U(0.25, 0, 0, 12), TextSize = 9, TextColor3 = Style.Gris, Text = T(n) })
	end
	local but = texte(fMoi, { Name = "Objectif", Position = O(12, 60), Size = U(1, -24, 0, 20), TextSize = 11, TextXAlignment = G })

	local volets = {}
	local vueT = "CLASSEMENT"
	local zone = cadre(jeu, { Name = "Tableaux", Position = O(296, 0), Size = U(1, -296, 1, 0), BackgroundTransparency = 1 })
	local ONGLETS = { "CLASSEMENT", "MATCHS", "COUPE", "EUROPE", "BUTEURS", "PALMARÈS" }
	local ongl = {}
	local dessiner
	for i, n in ONGLETS do
		local b, m = Style.bouton(zone, { Name = "Onglet" .. n, Position = U((i - 1) / 6, 0, 0, 0), Size = U(1 / 6, -4, 0, 30) }, T(n), 13, Style.Bleu, Style.Gris)
		ongl[n] = { b = b, m = m }
		b.Activated:Connect(function()
			Style.jouer("Onglet", 0.5)
			vueT = n
			dessiner()
		end)
		volets[n] = creer("ScrollingFrame", { Name = n, Position = O(0, 36), Size = U(1, 0, 1, -36), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = Style.Gris, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = O(0, 0), Visible = false }, zone)
	end
	-- Lignes réutilisées d'une vue à l'autre
	local lignes = {}
	local function ligne(volet, i, h, colonnes)
		lignes[volet] = lignes[volet] or {}
		local l = lignes[volet][i]
		if not l then
			local f = cadre(volets[volet], { Name = "L" .. i, Position = O(0, (i - 1) * (h + 2)), Size = U(1, -6, 0, h), BackgroundColor3 = Style.Bleu })
			Style.arrondir(f, 3)
			l = { f = f, bord = cadre(f, { Name = "Bord", Size = U(0, 3, 1, 0), BackgroundTransparency = 1 }), e = Style.blason(f, { AnchorPoint = Vector2.new(0, 0.5), Position = U(0, 38, 0.5, 0), Size = O(h - 3, h - 3) }) }
			for k, x in colonnes do
				l[k] = texte(f, { Name = "C" .. k, Position = U(x[1], x[2], 0, 0), Size = U(x[3], x[4], 1, 0), TextSize = x.t or 12, TextXAlignment = x.a or Enum.TextXAlignment.Center, FontFace = if x.g then Style.Titre else Style.Texte, TextTruncate = FIN })
			end
			lignes[volet][i] = l
		end
		l.f.Visible = true
		return l
	end
	local function finir(volet, n, h)
		for i, l in lignes[volet] or {} do
			if i > n then
				l.f.Visible = false
			end
		end
		volets[volet].CanvasSize = O(0, n * (h + 2))
	end
	local LETTRE = { G = Style.Vif, N = Style.Gris, P = Style.Rouge }
	local DESSINS = {}
	DESSINS.CLASSEMENT = function(c)
		local col = { { 0, 6, 0, 28, g = true, t = 14 }, { 0, 66, 1, -276, a = G, g = true, t = 14 } }
		for i = 1, 6 do
			table.insert(col, { 1, -210 + (i - 1) * 34, 0, 34, t = 11 })
		end
		col[8].g, col[8].t = true, 15
		local e = ligne("CLASSEMENT", 1, 21, col)
		e.f.BackgroundTransparency, e.e.Visible = 1, false
		for k, m in { "", T("CLUB"), T("J"), T("G"), T("N"), T("P"), "+/-", "PTS" } do
			e[k].Text, e[k].TextColor3, e[k].TextSize = m, Style.Gris, 10
		end
		local cl = Carriere.classement(c)
		for i, x in cl do
			local l = ligne("CLASSEMENT", i + 1, 21, col)
			local mien = x.id == c.club
			Style.mettreBlason(l.e, x.id)
			l.f.BackgroundColor3 = if mien then Style.Acier else Style.Bleu
			local zoneC = if c.ligue == "FR2" then (if i <= 2 then Style.Vif else nil) elseif i <= Carriere.QUALIFIES then Style.Cyan elseif c.ligue == "FR1" and i > #cl - 2 then Style.Rouge else nil
			l.bord.BackgroundTransparency, l.bord.BackgroundColor3 = if zoneC then 0 else 1, zoneC or Style.Gris
			for k, m in { i, Clubs.parId[x.id].nom, x.j, x.g, x.n, x.p, if x.d > 0 then "+" .. x.d else x.d, x.pts } do
				l[k].Text = tostring(m)
			end
			l[2].TextColor3 = if mien then Style.Vif else Style.Blanc
		end
		finir("CLASSEMENT", #cl + 1, 21)
		local v = volets.CLASSEMENT -- ma ligne toujours visible
		v.CanvasPosition = Vector2.new(0, math.max(0, (Carriere.rang(c) + 3) * 23 - 282))
	end
	DESSINS.MATCHS = function(c)
		local col = { { 0, 6, 0, 28, t = 11 }, { 0, 72, 1, -300, a = G, g = true, t = 15 }, { 1, -226, 0, 160, t = 10, a = D }, { 1, -58, 0, 52, g = true, t = 16 } }
		local n = 0
		local m = Carriere.prochain(c)
		if m and not m.repos then
			n = 1
			local l = ligne("MATCHS", 1, 26, col)
			Style.mettreBlason(l.e, m.adv)
			l.f.BackgroundColor3, l.bord.BackgroundTransparency, l.bord.BackgroundColor3 = Style.Acier, 0, Style.Vif
			l[1].Text, l[2].Text, l[3].Text, l[4].Text = if m.dom then T("DOM") else T("EXT"), Clubs.parId[m.adv].nom, T(m.nom), "?"
			l[3].TextColor3, l[4].TextColor3 = Style.Vif, Style.Blanc
		end
		local agenda = Carriere.agenda(c)
		for i = #c.hist, 1, -1 do
			local h = c.hist[i]
			n += 1
			local l = ligne("MATCHS", n, 26, col)
			local e = agenda[h[1]]
			Style.mettreBlason(l.e, h[2])
			l.f.BackgroundColor3, l.bord.BackgroundTransparency, l.bord.BackgroundColor3 = Style.Bleu, 0, LETTRE[h[5]]
			l[1].Text, l[2].Text = if h[6] == 1 then T("DOM") else T("EXT"), Clubs.parId[h[2]].nom
			l[3].Text = if e.t == "L" then T("JOURNÉE") .. " " .. e.j else T(if e.t == "C" then c.coupe.nom else c.europe.nom) .. (if h[3] == h[4] then "  ·  " .. T("T.A.B.") else "")
			l[3].TextColor3 = Style.Gris
			l[4].Text, l[4].TextColor3 = h[3] .. " - " .. h[4], LETTRE[h[5]]
		end
		finir("MATCHS", n, 26)
	end
	-- Tableau de coupe : quatre colonnes, des huitièmes à la finale
	local arbres = {}
	local function arbre(volet, c, k)
		local a = arbres[volet]
		if not a then
			a = {}
			arbres[volet] = a
			for tour = 1, 4 do
				local n = 2 ^ (4 - tour)
				texte(volets[volet], { Name = "T" .. tour, Position = U((tour - 1) / 4, 0, 0, 0), Size = U(0.25, -6, 0, 14), TextSize = 9, TextColor3 = Style.Gris, Text = T(Carriere.Tours[tour]) })
				a[tour] = {}
				for i = 1, n do
					local f = cadre(volets[volet], { Name = "M" .. tour .. "_" .. i, AnchorPoint = Vector2.new(0, 0.5), Position = U((tour - 1) / 4, 0, (i - 0.5) / n, 15 * (1 - (i - 0.5) / n)), Size = U(0.25, -8, 0, 29), BackgroundColor3 = Style.Bleu })
					Style.arrondir(f, 3)
					local x = { f = f }
					for s = 1, 2 do
						local y = (s - 1) * 14.5
						x[s] = { e = Style.blason(f, { Position = O(3, y + 1), Size = O(13, 13) }), n = texte(f, { Name = "N" .. s, Position = O(20, y), Size = U(1, -40, 0, 14.5), FontFace = Style.Titre, TextSize = 11, TextXAlignment = G, TextTruncate = FIN }), b = texte(f, { Name = "B" .. s, AnchorPoint = Vector2.new(1, 0), Position = U(1, -5, 0, y), Size = O(24, 14.5), FontFace = Style.Titre, TextSize = 12, TextXAlignment = D }) }
					end
					a[tour][i] = x
				end
			end
		end
		for tour, l in a do
			for i, x in l do
				local s = k.s[tour] and k.s[tour][i]
				local ids = if s then { s[1], s[2] } elseif tour == k.tour then { k.l[i * 2 - 1], k.l[i * 2] } else {}
				local mien = false
				for q = 1, 2 do
					local id = ids[q]
					x[q].e.Visible = id ~= nil
					x[q].n.Text = if id then Clubs.parId[id].nom else "—"
					x[q].b.Text = if s then s[2 + q] .. (if s[3] == s[4] and s[5] == id then " p" else "") else ""
					if id then
						Style.mettreBlason(x[q].e, id)
					end
					local perdu = s and s[5] ~= id
					x[q].n.TextColor3 = if id == c.club then Style.Vif elseif not id or perdu then Style.Gris elseif tour == 4 and s then Style.Or else Style.Blanc
					x[q].b.TextColor3 = if perdu then Style.Gris else Style.Blanc
					mien = mien or id == c.club
				end
				x.f.BackgroundColor3 = if mien then Style.Acier else Style.Bleu
			end
		end
	end
	DESSINS.COUPE = function(c)
		arbre("COUPE", c, c.coupe)
	end
	DESSINS.EUROPE = function(c)
		arbre("EUROPE", c, c.europe)
	end
	DESSINS.BUTEURS = function(c)
		local col = { { 0, 6, 0, 28, g = true, t = 14 }, { 0, 72, 0.5, -60, a = G, g = true, t = 15 }, { 0.5, 14, 0.5, -80, a = G, t = 11 }, { 1, -58, 0, 50, g = true, t = 18 } }
		local n = 0
		for i, x in Carriere.buteurs(c, Config.Noms) do
			if n >= 14 and not x.moi then
				continue
			end
			n += 1
			local l = ligne("BUTEURS", n, 26, col)
			Style.mettreBlason(l.e, x.id)
			l.f.BackgroundColor3 = if x.moi then Style.Acier else Style.Bleu
			l[1].Text, l[2].Text, l[3].Text, l[4].Text = tostring(i), if x.moi then moi.DisplayName else x.nom, Clubs.parId[x.id].nom, tostring(x.b)
			l[2].TextColor3, l[3].TextColor3 = if x.moi then Style.Vif else Style.Blanc, Style.Gris
		end
		finir("BUTEURS", n, 26)
	end
	DESSINS["PALMARÈS"] = function(c)
		local col = { { 0, 6, 0, 30, g = true, t = 14 }, { 0, 72, 0.4, -60, a = G, g = true, t = 15 }, { 0.4, 14, 0, 104, a = G, t = 11 }, { 0.4, 120, 0.6, -132, a = G, t = 11 } }
		local l = ligne("PALMARÈS", 1, 30, col)
		l.f.BackgroundColor3 = Style.Acier
		Style.mettreBlason(l.e, c.club)
		local titres = 0
		for _, x in c.palmares do
			titres += #x.t
		end
		l[1].Text, l[2].Text, l[3].Text, l[4].Text = "", T("CARRIÈRE"), c.tm .. " " .. T("matchs"), c.tb .. " " .. T("buts") .. "  ·  " .. c.tp .. " " .. T("passes") .. "  ·  " .. titres .. " " .. T("trophées")
		local n = 1
		for i = #c.palmares, 1, -1 do
			local x = c.palmares[i]
			n += 1
			l = ligne("PALMARÈS", n, 30, col)
			Style.mettreBlason(l.e, x.club)
			local t = {}
			for k, q in x.t do
				t[k] = T(q)
			end
			l[1].Text, l[2].Text, l[3].Text = "S" .. x.n, Clubs.parId[x.club].nom, T.rang(x.rang) .. "  ·  " .. x.b .. " " .. T("buts")
			if x.rang == 1 then
				l[3].Text = T.rang(1) .. "  ·  " .. x.b .. " " .. T("buts")
			end
			l[4].Text, l[4].TextColor3 = if #t > 0 then table.concat(t, ", ") else T("Aucun trophée"), if #t > 0 then Style.Or else Style.Gris
		end
		finir("PALMARÈS", n, 30)
	end

	------------------------------------------------ 3. fin de saison
	local fin = cadre(page, { Name = "FinSaison", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
	local fHaut = panneau(fin, { Name = "Haut", Size = U(1, 0, 0, 118) })
	local fEcu = Style.blason(fHaut, { Position = O(14, 14), Size = O(90, 90) })
	local fTitre = texte(fHaut, { Name = "Titre", Position = O(120, 6), Size = O(420, 38), FontFace = Style.Titre, TextSize = 30, TextXAlignment = G })
	local fRang = texte(fHaut, { Name = "Rang", Position = O(120, 42), Size = O(420, 22), TextSize = 14, TextXAlignment = G })
	local fTrophees = texte(fHaut, { Name = "Trophees", Position = O(120, 64), Size = O(430, 24), FontFace = Style.Titre, TextSize = 18, TextXAlignment = G, TextTruncate = FIN })
	local fObj = texte(fHaut, { Name = "Objectif", Position = O(120, 88), Size = O(430, 20), TextSize = 12, TextXAlignment = G })
	local fStats = texte(fHaut, { Name = "Stats", AnchorPoint = Vector2.new(1, 0), Position = U(1, -18, 0, 12), Size = O(230, 50), FontFace = Style.Titre, TextSize = 19, TextXAlignment = D })
	local fPrime = texte(fHaut, { Name = "Prime", AnchorPoint = Vector2.new(1, 0), Position = U(1, -18, 0, 66), Size = O(230, 40), FontFace = Style.Titre, TextSize = 28, TextXAlignment = D, TextColor3 = Style.Or })
	texte(fin, { Name = "Invite", Position = O(0, 124), Size = U(1, 0, 0, 24), FontFace = Style.Titre, TextSize = 16, TextXAlignment = G, Text = T("OÙ JOUES-TU LA SAISON PROCHAINE ?") })
	local offres = {}
	for i = 1, 4 do
		local b = creer("TextButton", { Name = "Offre" .. i, Position = U((i - 1) / 4, 0, 0, 150), Size = U(0.25, -8, 1, -150), BackgroundColor3 = Style.Bleu, BorderSizePixel = 0, Text = "" }, fin)
		Style.arrondir(b)
		local x = {
			b = b,
			t = texte(b, { Name = "Genre", Position = O(0, 6), Size = U(1, 0, 0, 16), TextSize = 10, TextColor3 = if i == 1 then Style.Vif else Style.Or, Text = T(if i == 1 then "RESTER" else "OFFRE") }),
			e = Style.blason(b, { AnchorPoint = Vector2.new(0.5, 0), Position = U(0.5, 0, 0, 24), Size = O(74, 74) }),
			n = texte(b, { Name = "Nom", Position = O(4, 100), Size = U(1, -8, 0, 24), FontFace = Style.Titre, TextSize = 17, TextTruncate = FIN }),
			l = texte(b, { Name = "Ligue", Position = O(4, 122), Size = U(1, -8, 0, 16), TextSize = 10, TextColor3 = Style.Gris }),
			f = texte(b, { Name = "Force", Position = O(4, 137), Size = U(1, -8, 0, 18), TextSize = 12 }),
		}
		offres[i] = x
		b.Activated:Connect(function()
			if x.id then
				Style.jouer("Valider", 0.55)
				dire("Suivante", x.id)
			end
		end)
	end
	local function place(n)
		return T.rang(n)
	end
	local function dessinerFin(c)
		local b = c.bilan
		Style.mettreBlason(fEcu, b.club)
		fTitre.Text = T(if b.rang == 1 then "CHAMPION !" else "FIN DE LA SAISON") .. (if b.rang == 1 then "" else " " .. b.n)
		fTitre.TextColor3 = if b.rang == 1 then Style.Or else Style.Blanc
		fRang.Text = place(b.rang) .. "  ·  " .. Clubs.parId[b.club].nom .. (if b.monte then "  ·  " .. T("MONTÉE EN PREMIÈRE DIVISION") elseif b.descend then "  ·  " .. T("DESCENTE") else "") .. (if b.rang > 1 then "  ·  " .. T("Champion") .. " : " .. Clubs.parId[b.champion].nom else "")
		local t = {}
		for i, q in b.titres do
			t[i] = T(q)
		end
		fTrophees.Text, fTrophees.TextColor3 = if #t > 0 then T("TROPHÉES") .. " : " .. table.concat(t, ", ") else T("Aucun trophée"), if #t > 0 then Style.Or else Style.Gris
		fObj.Text, fObj.TextColor3 = T(if b.objectif then "Objectif du président rempli" else "Objectif du président manqué"), if b.objectif then Style.Vif else Style.Rouge
		fStats.Text = b.b .. " " .. T("buts") .. "   " .. b.p .. " " .. T("passes") .. "\n" .. T("NOTE") .. " " .. string.format("%.1f", b.note)
		fPrime.Text = if b.prime > 0 then "+" .. milliers(b.prime) else ""
		for i, x in offres do
			local id = if i == 1 then c.club else (c.offres or {})[i - 1]
			x.id, x.b.Visible = id, id ~= nil
			if id then
				Style.mettreBlason(x.e, id)
				x.n.Text, x.l.Text, x.f.Text = Clubs.parId[id].nom, T(Clubs.parId[id].ligue.nom), T("FORCE") .. " " .. Carriere.force(id)
			end
		end
	end

	------------------------------------------------ mise à jour
	function dessiner()
		local c = P.c
		debut.Visible, jeu.Visible, fin.Visible = c == nil, c ~= nil and not c.fini, c ~= nil and c.fini == true
		if not c then
			montrerDebut()
			return
		elseif c.fini then
			dessinerFin(c)
			return
		end
		local m = Carriere.prochain(c)
		mComp.Text, mTour.Text = T(m.nom), if m.t == "L" then T("JOURNÉE") .. " " .. m.j .. "/" .. Carriere.journees(c) else T(m.tour)
		mComp.TextColor3 = if m.t == "L" then Style.Vif else Style.Or
		for i, id in { m.chez, m.visiteur } do
			Style.mettreBlason(cotes[i].e, id)
			cotes[i].n.Text, cotes[i].n.TextColor3 = Clubs.parId[id].nom, if id == c.club then Style.Vif else Style.Blanc
			cotes[i].f.Text = T("FORCE") .. " " .. Carriere.force(id)
		end
		mLieu.Text = T(if m.neutre then "TERRAIN NEUTRE" elseif m.dom then "À DOMICILE" else "À L'EXTÉRIEUR")
		local rang = Carriere.rang(c)
		moiNom.Text, moiSaison.Text = Style.majuscules(moi.DisplayName), T("SAISON") .. " " .. c.n .. "  ·  " .. Config.Postes[c.poste].id
		for i, x in { c.m, c.b, c.p, if c.m > 0 then string.format("%.1f", c.notes / c.m) else "—" } do
			chiffres[i].Text = tostring(x)
		end
		local joue = #c.hist > 0
		but.Text = T("OBJECTIF") .. " : " .. (if c.but == 1 then T("être champion") else "top " .. c.but) .. (if joue then "   ·   " .. T("tu es") .. " " .. place(rang) else "")
		but.TextColor3 = if not joue then Style.Gris elseif rang <= c.but then Style.Vif else Style.Or
		ongl.EUROPE.m.Text = T(if c.europe.nom == "COUPE NOVA" then "NOVA" else "CHAMPIONS")
		for n, x in ongl do
			local ici = n == vueT
			volets[n].Visible, x.b.BackgroundColor3, x.m.TextColor3 = ici, if ici then Style.Acier else Style.Bleu, if ici then Style.Blanc else Style.Gris
		end
		DESSINS[vueT](c)
	end
	function P.recevoir(c)
		P.c = c
		dessiner()
	end
	function P.vue(n)
		vueT = n
		dessiner()
	end
	function P.choisir(club) -- le club déjà choisi pour les matchs simples
		clubVu = club
		ligueI = table.find(Clubs.Ligues, club.ligue) or 1
		if not P.c then
			montrerDebut()
		end
	end
	function P.resume()
		local c = P.c
		if not c then
			return T("Championnat, coupes, transferts : choisis ton club et ton poste")
		elseif c.fini then
			return T("Fin de saison : choisis ton club")
		end
		local m = Carriere.prochain(c)
		return Clubs.parId[c.club].nom .. "  ·  " .. T("SAISON") .. " " .. c.n .. (if m and m.adv then "  ·  " .. T("contre") .. " " .. Clubs.parId[m.adv].nom else "")
	end
	dessiner()
	T.quand(dessiner)
	return P
end
