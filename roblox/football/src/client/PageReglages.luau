-- Page RÉGLAGES : langue, touches de la manette et du clavier, sons, image.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local T = require(Shared:WaitForChild("Textes"))
local Style = require(script.Parent:WaitForChild("Style"))
local R = require(script.Parent:WaitForChild("Reglages"))
local UserInputService = game:GetService("UserInputService")
local cadre, texte = Style.cadre, Style.texte
local U, O = UDim2.new, UDim2.fromOffset
local G = Enum.TextXAlignment.Left
local NOMS = { A1 = "Tirer, tacler, siffler", A2 = "Passer, appeler, avantage", A3 = "Geste 3, calmer", Sprint = "Courir vite", Famille = "Changer de famille", Vue = "Changer de caméra", Menu = "Ouvrir le menu" }
return function(page, racine)
	local P = { attend = nil } -- attend : { genre, geste } pendant qu'on choisit une touche
	local function clic(b, f, son)
		b.Activated:Connect(function()
			Style.jouer(son or "Clic", 0.45)
			f()
		end)
	end
	local zones, onglets = {}, {}
	local function vue(nom)
		P.attend = nil
		for n, z in zones do
			z.Visible = n == nom
			onglets[n].b.BackgroundColor3, onglets[n].m.TextColor3 = if n == nom then Style.Vif else Style.Bleu, if n == nom then Style.Nuit else Style.Blanc
		end
		P.dessiner()
	end
	for i, n in { "LANGUE", "MANETTE", "CLAVIER", "SON", "IMAGE ET CONFORT" } do
		local b, m = Style.bouton(page, { Name = "Onglet" .. n, Position = U(0, 0, (i - 1) / 5, 0), Size = U(0, 158, 1 / 5, -6) }, T(n), 17, Style.Bleu, Style.Blanc)
		m.TextWrapped = true
		onglets[n] = { b = b, m = m }
		local z = cadre(page, { Name = "Zone" .. n, Position = O(168, 0), Size = U(1, -168, 1, 0), BackgroundColor3 = Style.Nuit, BackgroundTransparency = 0.25, Visible = false })
		Style.arrondir(z)
		zones[n] = z
		clic(b, function()
			vue(n)
		end, "Onglet")
	end

	-- LANGUE : chacune s'écrit dans sa propre langue
	local langues = {}
	for i, l in T.Liste do
		local b, m = Style.bouton(zones["LANGUE"], { Name = l[1], Position = U((i - 1) % 2 / 2, 10 - (i - 1) % 2 * 5, (i - 1) // 2 / 2, 10 - (i - 1) // 2 * 5), Size = U(0.5, -15, 0.5, -15) }, l[2], 30, Style.Bleu, Style.Blanc)
		langues[l[1]] = { b = b, m = m }
		clic(b, function()
			R.langue(l[1], racine)
		end, "Valider")
	end

	-- MANETTE et CLAVIER : treize gestes, une touche chacun
	local lignes, aides, modeles = { manette = {}, clavier = {} }, {}, {}
	for genre, zone in { manette = zones["MANETTE"], clavier = zones["CLAVIER"] } do
		aides[genre] = texte(zone, { Name = "Aide", Position = O(14, 6), Size = U(1, -28, 0, 20), TextSize = 12, TextColor3 = Style.Gris, TextXAlignment = G, TextTruncate = Enum.TextTruncate.AtEnd })
		for i, geste in R.Gestes do
			local c, l = (i - 1) // 7, (i - 1) % 7
			local b = Style.bouton(zone, { Name = geste, Position = U(c / 2, if c == 0 then 10 else 5, l / 8, 30 - l * 2.5), Size = U(0.5, -15, 1 / 8, -7) }, "", 12, Style.Bleu, Style.Blanc)
			b.Mot.Visible = false
			local nom = texte(b, { Name = "Nom", Position = O(12, 0), Size = U(1, -96, 1, 0), TextSize = 13, TextXAlignment = G, TextTruncate = Enum.TextTruncate.AtEnd })
			local t = texte(b, { Name = "Touche", AnchorPoint = Vector2.new(1, 0.5), Position = U(1, -8, 0.5, 0), Size = U(0, 70, 1, -8), BackgroundTransparency = 0, BackgroundColor3 = Style.Blanc, TextColor3 = Style.Nuit, FontFace = Style.Titre, TextSize = 15 })
			Style.arrondir(t, 4)
			lignes[genre][geste] = { b = b, nom = nom, t = t }
			clic(b, function()
				P.attend = if P.attend and P.attend.geste == geste then nil else { genre = genre, geste = geste }
				P.dessiner()
			end)
		end
		for i, x in if genre == "manette" then { { "Classique", "CLASSIQUE" }, { "Gachettes", "GÂCHETTES" } } else { { "Clavier", "TOUT REMETTRE" } } do
			local b, m = Style.bouton(zone, { Name = x[1], Position = U(if i == 1 then 0.5 else 0.75, if i == 1 then 5 else 0, 6 / 8, 30 - 15), Size = U(if genre == "manette" then 0.25 else 0.5, if genre == "manette" then -10 else -15, 1 / 8, -7) }, T(x[2]), 15, Style.Acier, Style.Blanc)
			if genre == "manette" then
				modeles[x[1]] = { b = b, m = m }
			end
			clic(b, function()
				P.attend = nil
				R.modele(genre, x[1])
			end, "Valider")
		end
	end
	local avisA = nil -- { texte, fin } : ce qui vient de se passer
	-- Rend vrai si la touche vient d'être prise par la page
	function P.touche(code)
		local a = P.attend
		if not a or not page.Visible then
			return false
		end
		if code.Name == "Unknown" then
			return false -- un clic, un doigt
		elseif code == Enum.KeyCode.Escape then
			P.attend = nil
			P.dessiner()
			return true
		end
		if R.estManette(code.Name) ~= (a.genre == "manette") then
			return false
		end
		local rep = R.attribuer(a.genre, a.geste, code)
		if rep ~= "Non" then
			P.attend = nil
		end
		avisA = { if rep == "Non" then "Cette touche est réservée par Roblox" elseif rep == "Echange" then "Touches échangées" else "Enregistré", os.clock() + 2.5, rep ~= "Non" }
		Style.jouer(if rep == "Non" then "Refus" else "Valider", 0.5)
		P.dessiner()
		task.delay(2.6, function()
			P.dessiner()
		end)
		return true
	end

	-- SON et IMAGE : des curseurs à crans et des choix
	local maj = {}
	local function rang(zone, i, n, mot)
		local f = cadre(zone, { Name = "R" .. i, Position = U(0, 10, (i - 1) / n, 8), Size = U(1, -20, 1 / n, -6), BackgroundColor3 = Style.Bleu })
		Style.arrondir(f)
		texte(f, { Name = "Nom", Position = O(14, 0), Size = U(0.46, -14, 1, 0), TextSize = 14, TextXAlignment = G, TextTruncate = Enum.TextTruncate.AtEnd, Text = T(mot) })
		return f
	end
	local function curseur(zone, i, n, mot, cle, mini, maxi)
		local f = rang(zone, i, n, mot)
		local function pousser(d)
			R.changer(cle, math.clamp(R.v[cle] + d, mini, maxi))
		end
		for k, x in { { "Moins", "–", -1, U(0.46, 0, 0.5, 0) }, { "Plus", "+", 1, U(1, -42, 0.5, 0) } } do
			local b = Style.bouton(f, { Name = x[1], AnchorPoint = Vector2.new(0, 0.5), Position = x[4], Size = U(0, 36, 1, -8) }, x[2], 22, Style.Acier, Style.Blanc)
			clic(b, function()
				pousser(x[3])
			end)
		end
		local rail = cadre(f, { Name = "Rail", AnchorPoint = Vector2.new(0, 0.5), Position = U(0.46, 46, 0.5, 0), Size = U(0.54, -98, 0, 14), BackgroundTransparency = 1 })
		local crans = {}
		for k = 1, maxi do
			crans[k] = Style.creer("TextButton", { Name = "C" .. k, Position = UDim2.fromScale((k - 1) / maxi, 0), Size = U(1 / maxi, -3, 1, 0), BorderSizePixel = 0, Text = "", AutoButtonColor = false, Selectable = false }, rail)
			Style.arrondir(crans[k], 2)
			clic(crans[k], function()
				R.changer(cle, math.max(mini, k))
			end)
		end
		table.insert(maj, function()
			for k, c in crans do
				c.BackgroundColor3 = if k <= R.v[cle] then Style.Vif else Style.Acier
			end
		end)
	end
	local function choix(zone, i, n, mot, cle, liste)
		local f = rang(zone, i, n, mot)
		local l = {}
		for k, x in liste do
			local b, m = Style.bouton(f, { Name = "Choix" .. k, Position = U(0.46 + (k - 1) * 0.54 / #liste, 0, 0, 4), Size = U(0.54 / #liste, -5, 1, -8) }, T(x[2]), 14, Style.Acier, Style.Blanc)
			l[k] = { b = b, m = m, v = x[1] }
			clic(b, function()
				R.changer(cle, x[1])
			end)
		end
		table.insert(maj, function()
			for _, x in l do
				local oui = R.v[cle] == x.v
				x.b.BackgroundColor3, x.m.TextColor3 = if oui then Style.Vif else Style.Acier, if oui then Style.Nuit else Style.Blanc
			end
		end)
	end
	local OUI_NON = { { true, "OUI" }, { false, "NON" } }
	local zs, zi = zones["SON"], zones["IMAGE ET CONFORT"]
	curseur(zs, 1, 4, "Musique", "musique", 0, 10)
	curseur(zs, 2, 4, "Stade et public", "stade", 0, 10)
	curseur(zs, 3, 4, "Effets", "effets", 0, 10)
	choix(zs, 4, 4, "Vibrations", "vibrations", OUI_NON)
	choix(zi, 1, 7, "Qualité de l'image", "qualite", { { "Auto", "AUTO" }, { "Belle", "BELLE" }, { "Legere", "LÉGÈRE" } })
	choix(zi, 2, 7, "Flou de cinéma", "flou", OUI_NON)
	choix(zi, 3, 7, "Secousses de la caméra", "secousses", OUI_NON)
	curseur(zi, 4, 7, "Vitesse de la caméra", "vitesse", 1, 10)
	curseur(zi, 5, 7, "Taille des boutons", "boutons", 1, 3)
	choix(zi, 6, 7, "Sprint", "sprint", { { "Maintenir", "MAINTENIR" }, { "Basculer", "BASCULER" } })
	do
		local b = Style.bouton(zi, { Name = "Remettre", Position = U(0.46, 1, 6 / 7, 8), Size = U(0.54, -16, 1 / 7, -12) }, T("TOUT REMETTRE"), 15, Style.Acier, Style.Blanc)
		clic(b, R.remettre, "Valider")
	end

	function P.dessiner()
		for l, x in langues do
			local oui = l == T.langue
			x.b.BackgroundColor3, x.m.TextColor3 = if oui then Style.Vif else Style.Bleu, if oui then Style.Nuit else Style.Blanc
		end
		for genre, ls in lignes do
			for geste, x in ls do
				local n = string.match(geste, "^A(%d)$")
				x.nom.Text = if NOMS[geste] then T(NOMS[geste]) else T("Geste") .. " " .. n
				local moi = P.attend ~= nil and P.attend.genre == genre and P.attend.geste == geste
				x.b.BackgroundColor3, x.t.BackgroundColor3 = if moi then Style.Acier else Style.Bleu, if moi then Style.Or else Style.Blanc
				if moi then
					local d = x.t:FindFirstChild("Dessin")
					if d then
						d.Visible = false
					end
					x.t.Text = "?"
				else
					R.dessiner(x.t, R[genre][geste])
				end
			end
			local a = aides[genre]
			if P.attend and P.attend.genre == genre and not (avisA and os.clock() < avisA[2]) then
				a.Text, a.TextColor3 = T("Appuie sur la nouvelle touche..."), Style.Or
			elseif avisA and os.clock() < avisA[2] then
				a.Text, a.TextColor3 = T(avisA[1]), if avisA[3] then Style.Vif else Style.Rouge
			else
				a.Text = T(if genre == "manette" and not UserInputService.GamepadEnabled then "Aucune manette branchée : tu peux déjà préparer tes touches" else "Touche un geste, puis appuie sur la nouvelle touche")
				a.TextColor3 = Style.Gris
			end
		end
		for nom, x in modeles do
			local oui = R.estModele(nom)
			x.b.BackgroundColor3, x.m.TextColor3 = if oui then Style.Vif else Style.Acier, if oui then Style.Nuit else Style.Blanc
		end
		for _, f in maj do
			f()
		end
	end
	vue("LANGUE")
	R.quand(P.dessiner)
	T.quand(P.dessiner)
	P.vue = vue
	return P
end
