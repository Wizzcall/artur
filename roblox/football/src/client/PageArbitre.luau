-- L'écran CARRIÈRE D'ARBITRE : désignation, grade, rapport, classement des arbitres, progression, palmarès.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Clubs = require(Shared:WaitForChild("Clubs"))
local S = require(Shared:WaitForChild("Sifflet"))
local T = require(Shared:WaitForChild("Textes"))
local Style = require(script.Parent:WaitForChild("Style"))
local Rapport = require(script.Parent:WaitForChild("Rapport"))
local moi = game:GetService("Players").LocalPlayer
local creer, cadre, texte = Style.creer, Style.cadre, Style.texte
local U, O = UDim2.new, UDim2.fromOffset
local G, D = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local FIN = Enum.TextTruncate.AtEnd
local Action = game:GetService("ReplicatedStorage"):WaitForChild("Action")

return function(page, milliers)
	local P = { a = nil }
	local function dire(quoi, v)
		Action:FireServer("Arbitre", quoi, v)
	end
	local function panneau(parent, props)
		local f = cadre(parent, props)
		f.BackgroundColor3 = Style.Bleu
		Style.arrondir(f)
		return f
	end
	local function deux(n)
		return string.format("%.2f", n)
	end

	------------------------------------------------ 1. le premier jour
	local debut = cadre(page, { Name = "Debut", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	texte(debut, { Name = "Titre", Size = U(1, 0, 0, 40), FontFace = Style.Titre, TextSize = 32, TextXAlignment = G, Text = T("CARRIÈRE D'ARBITRE") })
	texte(debut, { Name = "Sous", Position = O(0, 38), Size = U(1, 0, 0, 20), TextSize = 13, TextColor3 = Style.Gris, TextXAlignment = G, Text = T("Le match entier dépend de ton sifflet. Un observateur note chacune de tes décisions.") })
	for i, x in {
		{ "Oeil", "PLACE-TOI", "Reste à moins de 18 mètres du ballon : de près tu vois le contact, de loin tu devines." },
		{ "Sifflet", "DÉCIDE", "Coup franc, penalty, simulation, hors-jeu, ou laisse jouer. Attention aux plongeons !" },
		{ "Cartons", "TIENS LE MATCH", "Jaune ou rouge au bon moment, et parle aux capitaines quand la tension monte." },
		{ "Chrono", "MONTE EN GRADE", "De la deuxième division à la finale des champions. La vidéo arrive au grade Élite." },
	} do
		local f = panneau(debut, { Name = "Point" .. i, Position = U((i - 1) / 4, 0, 0, 70), Size = U(0.25, -8, 1, -138) })
		Style.iconeSifflet(f, x[1], { AnchorPoint = Vector2.new(0, 0), Position = O(14, 14), Size = O(44, 44), ImageColor3 = Style.Vif })
		texte(f, { Name = "Mot", Position = O(14, 66), Size = U(1, -20, 0, 24), FontFace = Style.Titre, TextSize = 18, TextXAlignment = G, Text = T(x[2]) })
		texte(f, { Name = "Quoi", Position = O(14, 92), Size = U(1, -26, 1, -98), TextSize = 12, TextColor3 = Style.Gris, TextWrapped = true, TextXAlignment = G, TextYAlignment = Enum.TextYAlignment.Top, Text = T(x[3]) })
	end
	local commencer = Style.bouton(debut, { Name = "Commencer", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = U(1, -8, 0, 56) }, T("DEVENIR ARBITRE"), 26, Style.Vif)
	commencer.Activated:Connect(function()
		Style.jouer("Valider", 0.55)
		dire("Creer")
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
			e = Style.blason(match, { AnchorPoint = Vector2.new(0.5, 0), Position = U(x, 0, 0, 30), Size = O(62, 62) }),
			n = texte(match, { Name = "Nom" .. i, AnchorPoint = Vector2.new(0.5, 0), Position = U(x, 0, 0, 93), Size = O(124, 20), FontFace = Style.Titre, TextSize = 15, TextTruncate = FIN }),
		}
	end
	texte(match, { Name = "Contre", AnchorPoint = Vector2.new(0.5, 0), Position = U(0.5, 0, 0, 46), Size = O(50, 30), FontFace = Style.Titre, TextSize = 24, TextColor3 = Style.Gris, Text = "VS" })
	-- Enjeu, vidéo, prime
	local enjeu = {}
	texte(match, { Name = "EnjeuMot", AnchorPoint = Vector2.new(0, 1), Position = U(0, 12, 1, -64), Size = O(50, 14), TextSize = 10, TextColor3 = Style.Gris, TextXAlignment = G, Text = T("ENJEU") })
	for i = 1, 5 do
		enjeu[i] = cadre(match, { Name = "Enjeu" .. i, AnchorPoint = Vector2.new(0, 1), Position = U(0, 48 + i * 13, 1, -67), Size = O(10, 8) })
		Style.arrondir(enjeu[i], 2)
	end
	local mVideo = texte(match, { Name = "Video", AnchorPoint = Vector2.new(0.5, 1), Position = U(0.62, 0, 1, -62), Size = O(80, 18), FontFace = Style.Titre, TextSize = 12 })
	local mPrime = texte(match, { Name = "Prime", AnchorPoint = Vector2.new(1, 1), Position = U(1, -12, 1, -62), Size = O(70, 18), FontFace = Style.Titre, TextSize = 14, TextColor3 = Style.Or, TextXAlignment = D })
	local jouer = Style.bouton(match, { Name = "Jouer", AnchorPoint = Vector2.new(0, 1), Position = U(0, 10, 1, -10), Size = U(1, -116, 0, 48) }, T("ARBITRER"), 23, Style.Vif)
	local simuler = Style.bouton(match, { Name = "Simuler", AnchorPoint = Vector2.new(1, 1), Position = U(1, -10, 1, -10), Size = O(90, 48) }, T("SIMULER"), 14, Style.Acier, Style.Blanc)
	jouer.Activated:Connect(function()
		Style.jouer("Valider", 0.55)
		dire("Jouer")
	end)
	simuler.Activated:Connect(function()
		Style.jouer("Clic", 0.4)
		dire("Simuler")
	end)
	-- Le grade et la route vers le suivant
	local fMoi = panneau(jeu, { Name = "Moi", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = O(286, 84) })
	local rang = texte(fMoi, { Name = "Rang", Position = O(12, 4), Size = U(1, -24, 0, 22), FontFace = Style.Titre, TextSize = 16, TextXAlignment = G, TextTruncate = FIN })
	local annee = texte(fMoi, { Name = "Annee", Position = O(12, 4), Size = U(1, -24, 0, 22), TextSize = 10, TextXAlignment = D, TextColor3 = Style.Gris })
	local chiffres = {}
	for i, n in { "MATCHS", "MOYENNE", "RANG" } do
		chiffres[i] = texte(fMoi, { Name = "V" .. i, Position = U((i - 1) / 3, 0, 0, 24), Size = U(1 / 3, 0, 0, 24), FontFace = Style.Titre, TextSize = 21 })
		texte(fMoi, { Name = "N" .. i, Position = U((i - 1) / 3, 0, 0, 46), Size = U(1 / 3, 0, 0, 12), TextSize = 9, TextColor3 = Style.Gris, Text = T(n) })
	end
	local cap = texte(fMoi, { Name = "Objectif", Position = O(12, 61), Size = U(1, -24, 0, 18), TextSize = 11, TextXAlignment = G, TextTruncate = FIN })

	local vueT = "CLASSEMENT"
	local zone = cadre(jeu, { Name = "Tableaux", Position = O(296, 0), Size = U(1, -296, 1, 0), BackgroundTransparency = 1 })
	local ONGLETS = { "RAPPORT", "CLASSEMENT", "MATCHS", "PROGRÈS", "PALMARÈS" }
	local ongl, volets = {}, {}
	local dessiner
	for i, n in ONGLETS do
		local b, m = Style.bouton(zone, { Name = "Onglet" .. n, Position = U((i - 1) / 5, 0, 0, 0), Size = U(1 / 5, -4, 0, 30) }, T(n), 13, Style.Bleu, Style.Gris)
		ongl[n] = { b = b, m = m }
		b.Activated:Connect(function()
			Style.jouer("Onglet", 0.5)
			vueT = n
			dessiner()
		end)
		volets[n] = cadre(zone, { Name = n, Position = O(0, 36), Size = U(1, 0, 1, -36), BackgroundTransparency = 1, Visible = false })
	end
	-- Rapport du dernier match
	local rTete = texte(volets.RAPPORT, { Name = "Tete", Size = U(1, -6, 0, 24), FontFace = Style.Titre, TextSize = 15, TextXAlignment = G, TextTruncate = FIN })
	local rCorps = cadre(volets.RAPPORT, { Name = "Corps", Position = O(0, 26), Size = U(1, 0, 1, -26), BackgroundTransparency = 1 })
	local detail = Rapport.construire(rCorps, 1)
	-- Lignes simples, réutilisées
	local listes = {}
	local function liste(nom, haut)
		local s = creer("ScrollingFrame", { Name = "Liste", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = Style.Gris, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = O(0, 0) }, volets[nom])
		listes[nom] = { s = s, l = {}, h = haut }
	end
	liste("CLASSEMENT", 21)
	liste("MATCHS", 28)
	liste("PALMARÈS", 30)
	local function ligne(nom, i, colonnes)
		local z = listes[nom]
		local l = z.l[i]
		if not l then
			local f = cadre(z.s, { Name = "L" .. i, Position = O(0, (i - 1) * (z.h + 2)), Size = U(1, -6, 0, z.h), BackgroundColor3 = Style.Bleu })
			Style.arrondir(f, 3)
			l = { f = f, bord = cadre(f, { Name = "Bord", Size = U(0, 3, 1, 0), BackgroundTransparency = 1 }), e = {} }
			for k, x in colonnes do
				l[k] = texte(f, { Name = "C" .. k, Position = U(x[1], x[2], 0, 0), Size = U(x[3], x[4], 1, 0), TextSize = x.t or 12, TextXAlignment = x.a or Enum.TextXAlignment.Center, FontFace = if x.g then Style.Titre else Style.Texte, TextTruncate = FIN })
			end
			z.l[i] = l
		end
		l.f.Visible = true
		return l
	end
	local function finir(nom, n)
		local z = listes[nom]
		for i, l in z.l do
			if i > n then
				l.f.Visible = false
			end
		end
		z.s.CanvasSize = O(0, n * (z.h + 2))
	end
	local DESSINS = {}
	DESSINS.RAPPORT = function(a)
		local r = a.rapport
		rCorps.Visible = r ~= nil
		if not r then
			rTete.Text, rTete.TextColor3 = T("Ton premier rapport arrivera après ton premier match."), Style.Gris
			return
		end
		rTete.Text, rTete.TextColor3 = Clubs.parId[r.chez].nom .. "  " .. r.x .. " - " .. r.y .. "  " .. Clubs.parId[r.visiteur].nom, Style.Blanc
		detail.remplir(r)
	end
	DESSINS.CLASSEMENT = function(a)
		local col = { { 0, 6, 0, 30, g = true, t = 14 }, { 0, 46, 1, -160, a = G, g = true, t = 14 }, { 1, -100, 0, 84, a = D, g = true, t = 15 } }
		for i, x in S.classement(a) do
			local l = ligne("CLASSEMENT", i, col)
			l.f.BackgroundColor3 = if x.moi then Style.Acier else Style.Bleu
			l.bord.BackgroundTransparency, l.bord.BackgroundColor3 = if i <= 3 then 0 else 1, Style.Or
			l[1].Text, l[2].Text, l[3].Text = tostring(i), if x.moi then Style.majuscules(moi.DisplayName) else x.nom, if a.sm > 0 then deux(x.n) else "—"
			l[2].TextColor3 = if x.moi then Style.Vif else Style.Blanc
		end
		finir("CLASSEMENT", 12)
	end
	DESSINS.MATCHS = function(a)
		local col = { { 0, 34, 0.5, -96, a = D, g = true, t = 13 }, { 0.5, -60, 0, 56, g = true, t = 15 }, { 0.5, -2, 0.5, -100, a = G, g = true, t = 13 }, { 1, -92, 0, 50, t = 11 }, { 1, -40, 0, 34, g = true, t = 16 } }
		local n = 0
		for i = #a.hist, 1, -1 do
			local h = a.hist[i]
			n += 1
			local l = ligne("MATCHS", n, col)
			if not l.e[1] then
				l.e[1] = Style.blason(l.f, { AnchorPoint = Vector2.new(0, 0.5), Position = U(0, 8, 0.5, 0), Size = O(24, 24) })
				for k, x in { { "Jaune", Color3.fromRGB(250, 208, 20), -112 }, { "Rouge", Color3.fromRGB(222, 28, 40), -78 } } do
					cadre(l.f, { Name = x[1], AnchorPoint = Vector2.new(0, 0.5), Position = U(1, x[3], 0.5, 0), Size = O(8, 12), BackgroundColor3 = x[2] })
				end
				l[4].Position, l[4].Size, l[4].TextXAlignment = U(1, -100, 0, 0), O(60, 28), G
			end
			Style.mettreBlason(l.e[1], h[1])
			l[1].Text, l[2].Text, l[3].Text = Clubs.parId[h[1]].nom, h[4] .. " - " .. h[5], Clubs.parId[h[2]].nom
			l[4].Text = h[6] .. "          " .. h[7]
			l[5].Text, l[5].TextColor3 = string.format("%.1f", h[3]), Rapport.couleur(h[3])
		end
		if n == 0 then
			n = 1
			local l = ligne("MATCHS", 1, col)
			l[1].Text, l[2].Text, l[3].Text, l[4].Text, l[5].Text = "", "", T("Aucun match cette saison"), "", ""
		end
		finir("MATCHS", n)
	end
	-- Trois qualités à faire monter
	local talents = {}
	local points = texte(volets["PROGRÈS"], { Name = "Points", Size = U(1, -6, 0, 26), FontFace = Style.Titre, TextSize = 17, TextXAlignment = G })
	for i, t in S.Talents do
		local f = panneau(volets["PROGRÈS"], { Name = t.id, Position = U(0, 0, (i - 1) / 3, 30 - (i - 1) * 10), Size = U(1, -6, 1 / 3, -16) })
		Style.iconeSifflet(f, ({ "Avantage", "Oeil", "Calmer" })[i], { Position = U(0, 32, 0.5, 0), Size = O(32, 32), ImageColor3 = Style.Vif })
		texte(f, { Name = "Nom", Position = U(0, 62, 0.5, -26), Size = O(200, 22), FontFace = Style.Titre, TextSize = 18, TextXAlignment = G, Text = T(t.nom) })
		texte(f, { Name = "Quoi", Position = U(0, 62, 0.5, -5), Size = U(1, -130, 0, 16), TextSize = 11, TextColor3 = Style.Gris, TextXAlignment = G, TextTruncate = FIN, Text = T(t.quoi) })
		local crans = {}
		for k = 1, S.TALENTMAX do
			crans[k] = cadre(f, { Name = "Cran" .. k, Position = U(0, 62 + (k - 1) * 34, 0.5, 16), Size = O(30, 7) })
			Style.arrondir(crans[k], 2)
		end
		local b, m = Style.bouton(f, { Name = "Plus", AnchorPoint = Vector2.new(1, 0.5), Position = U(1, -12, 0.5, 0), Size = O(52, 46) }, "+", 28, Style.Vif)
		b.Activated:Connect(function()
			if P.a and P.a.pts > 0 and P.a.t[t.id] < S.TALENTMAX then
				Style.jouer("Achat", 0.5)
				dire("Progresser", t.id)
			end
		end)
		talents[t.id] = { crans = crans, b = b, m = m }
	end
	DESSINS["PROGRÈS"] = function(a)
		points.Text = a.pts .. " " .. T(if a.pts > 1 then "points à placer" else "point à placer") .. "   ·   " .. T("7 de note : +1, 8,5 : +2")
		points.TextColor3 = if a.pts > 0 then Style.Vif else Style.Gris
		for id, x in talents do
			for k, c in x.crans do
				c.BackgroundColor3 = if k <= a.t[id] then Style.Vif else Style.Acier
			end
			local oui = a.pts > 0 and a.t[id] < S.TALENTMAX
			x.b.BackgroundColor3, x.m.TextColor3 = if oui then Style.Vif else Style.Acier, if oui then Style.Nuit else Style.Gris
		end
	end
	DESSINS["PALMARÈS"] = function(a)
		local col = { { 0, 6, 0, 40, g = true, t = 14 }, { 0, 52, 0.45, -52, a = G, g = true, t = 14 }, { 0.45, 6, 0.2, 0, g = true, t = 14 }, { 0.65, 6, 0.35, -16, a = D, t = 11 } }
		local l = ligne("PALMARÈS", 1, col)
		l.f.BackgroundColor3 = Style.Acier
		l[1].Text, l[2].Text, l[3].Text = "", a.m .. " " .. T("matchs") .. "  ·  " .. a.finales .. " " .. T(if a.finales > 1 then "finales" else "finale"), if a.m > 0 then deux(a.tn / a.m) else "—"
		l[4].Text = a.tj .. " " .. T("jaunes") .. "  ·  " .. a.tr .. " " .. T("rouges") .. "  ·  " .. a.tp .. " " .. T("pen.")
		local n = 1
		for i = #a.palmares, 1, -1 do
			local x = a.palmares[i]
			n += 1
			l = ligne("PALMARÈS", n, col)
			l[1].Text, l[2].Text, l[3].Text = "S" .. x.n, T(S.Rangs[x.rang].nom), deux(x.moy)
			l[3].TextColor3 = Rapport.couleur(x.moy)
			l[4].Text = if x.finale then T(if x.finale == "E" then "Finale des Champions" else "Finale de la Coupe") elseif x.monte then T("Promotion") elseif x.descend then T("Rétrogradé") else ""
			l[4].TextColor3 = if x.finale then Style.Or elseif x.descend then Style.Rouge else Style.Vif
		end
		finir("PALMARÈS", n)
	end

	------------------------------------------------ 3. fin de saison
	local fin = cadre(page, { Name = "FinSaison", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
	local fTitre = texte(fin, { Name = "Titre", Size = U(1, 0, 0, 44), FontFace = Style.Titre, TextSize = 36, TextXAlignment = G })
	local fSous = texte(fin, { Name = "Sous", Position = O(0, 44), Size = U(1, 0, 0, 20), TextSize = 13, TextColor3 = Style.Gris, TextXAlignment = G })
	local cases = {}
	for i, n in { "MOYENNE", "RANG", "GRADE", "PRIME" } do
		local f = panneau(fin, { Name = "Case" .. i, Position = U((i - 1) / 4, 0, 0, 78), Size = U(0.25, -8, 1, -146) })
		texte(f, { Name = "Mot", Position = O(14, 12), Size = U(1, -28, 0, 14), TextSize = 11, TextColor3 = Style.Gris, TextXAlignment = G, Text = T(n) })
		cases[i] = texte(f, { Name = "Valeur", Position = O(14, 30), Size = U(1, -24, 1, -44), FontFace = Style.Titre, TextSize = if i == 3 then 22 else 46, TextWrapped = true, TextXAlignment = G })
	end
	local suite = Style.bouton(fin, { Name = "Suite", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = U(1, -8, 0, 56) }, T("SAISON SUIVANTE"), 26, Style.Vif)
	suite.Activated:Connect(function()
		Style.jouer("Valider", 0.55)
		dire("Suivante")
	end)
	local function place(n)
		return if n == 1 then "1er" else n .. "e"
	end

	------------------------------------------------ mise à jour
	function dessiner()
		local a = P.a
		debut.Visible, jeu.Visible, fin.Visible = a == nil, a ~= nil and not a.fini, a ~= nil and a.fini == true
		if not a then
			return
		elseif a.fini then
			local b = a.bilan
			fTitre.Text = T(if b.monte then "PROMOTION !" elseif b.descend then "RÉTROGRADÉ" else "FIN DE LA SAISON")
			fTitre.TextColor3 = if b.monte then Style.Or elseif b.descend then Style.Rouge else Style.Blanc
			fSous.Text = T(S.Rangs[a.rang].nom) .. "  ·  " .. T("SAISON") .. " " .. a.n .. (if b.finale then "  ·  " .. T(if b.finale == "E" then "Finale des Champions" else "Finale de la Coupe") else "")
			local suivant = math.clamp(a.rang + (if b.monte then 1 elseif b.descend then -1 else 0), 1, #S.Rangs)
			cases[1].Text, cases[1].TextColor3 = deux(b.moy), Rapport.couleur(b.moy)
			cases[2].Text = place(b.place)
			cases[3].Text = T(S.Rangs[suivant].nom)
			cases[4].Text, cases[4].TextColor3 = "+" .. milliers(b.prime), Style.Or
			return
		end
		local m, r = a.affiche, S.Rangs[a.rang]
		mComp.Text, mComp.TextColor3 = T(m.nom), if m.t == "L" then Style.Vif else Style.Or
		mTour.Text = if m.tour == "FINALE" then T("FINALE") else (if m.tour ~= "" then T(m.tour) .. "  ·  " else "") .. a.pas .. "/" .. S.MATCHS
		for i, id in { m.chez, m.visiteur } do
			Style.mettreBlason(cotes[i].e, id)
			cotes[i].n.Text = Clubs.parId[id].nom
		end
		for i, e in enjeu do
			e.BackgroundColor3 = if i <= m.enjeu then Style.Or else Style.Acier
		end
		mVideo.Text, mVideo.TextColor3 = T(if m.video then "AVEC VIDÉO" else "SANS VIDÉO"), if m.video then Style.Cyan else Style.Gris
		mPrime.Text = "+" .. m.prime
		rang.Text, annee.Text = T(r.nom), T("SAISON") .. " " .. a.n
		local moy = S.moyenne(a)
		chiffres[1].Text, chiffres[2].Text, chiffres[3].Text = tostring(a.sm), if a.sm > 0 then deux(moy) else "—", if a.sm > 0 then place(S.place(a)) else "—"
		chiffres[2].TextColor3 = if a.sm > 0 then Rapport.couleur(moy) else Style.Blanc
		cap.Text = T(if a.rang == #S.Rangs then "Finis premier pour siffler la finale des Champions" else "Promotion : 7,3 de moyenne en fin de saison")
		cap.TextColor3 = if a.sm > 0 and moy >= S.MONTE then Style.Vif else Style.Gris
		ongl["PROGRÈS"].m.Text = T("PROGRÈS") .. (if a.pts > 0 then " +" .. a.pts else "")
		for n, x in ongl do
			local ici = n == vueT
			volets[n].Visible, x.b.BackgroundColor3 = ici, if ici then Style.Acier else Style.Bleu
			x.m.TextColor3 = if ici then Style.Blanc elseif n == "PROGRÈS" and a.pts > 0 then Style.Vif else Style.Gris
		end
		DESSINS[vueT](a)
	end
	function P.recevoir(a)
		P.a = a
		dessiner()
	end
	function P.vue(n)
		vueT = n
		dessiner()
	end
	-- Une ligne pour la carte de choix
	function P.resume()
		local a = P.a
		if not a then
			return T("Prends le sifflet : 22 joueurs, une seule personne décide")
		elseif a.fini then
			return T("Saison terminée : découvre ton nouveau grade")
		end
		return T(S.Rangs[a.rang].nom) .. "  ·  " .. (if a.sm > 0 then deux(S.moyenne(a)) .. "  ·  " else "") .. Clubs.parId[a.affiche.chez].nom .. " - " .. Clubs.parId[a.affiche.visiteur].nom
	end
	dessiner()
	return P
end
