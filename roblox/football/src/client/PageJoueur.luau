-- CRÉE TON JOUEUR : poste, équipe préférée, tenue, corpulence. Le joueur en 3D et ses qualités changent sous les yeux.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local T = require(Shared:WaitForChild("Textes"))
local Profil = require(Shared:WaitForChild("Profil"))
local Clubs = require(Shared:WaitForChild("Clubs"))
local Corps = require(Shared:WaitForChild("Corps"))
local Style = require(script.Parent:WaitForChild("Style"))
local Allure = require(script.Parent:WaitForChild("Allure"))
local creer, cadre, texte = Style.creer, Style.cadre, Style.texte
local U, O, V = UDim2.new, UDim2.fromOffset, Vector3.new
local G, D = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local moi = game:GetService("Players").LocalPlayer
local Config = require(Shared:WaitForChild("Config"))
local BASE = 70 -- une qualité moyenne
local ETAPES = { { "POSTE", "QUEL EST TON POSTE ?" }, { "ÉQUIPE", "TON ÉQUIPE PRÉFÉRÉE ?" }, { "TENUE", "COMMENT PORTES-TU LA TENUE ?" }, { "CORPULENCE", "QUELLE EST TA CORPULENCE ?" } }
-- page : où dessiner ; vue3D : fabrique une vue ; finir(profil) : appelé quand tout est choisi
return function(page, vue3D, finir)
	local P = { etape = 1, premier = true }
	local choix = table.clone(Profil.Defaut)
	local touche = {} -- ce qui a vraiment été choisi, pas proposé
	local function clic(b, f, son)
		b.Activated:Connect(function()
			Style.jouer(son or "Clic", 0.45)
			f()
		end)
	end
	local gauche = cadre(page, { Name = "Choix", Size = U(1, -392, 1, 0), BackgroundTransparency = 1 })
	local titre = texte(gauche, { Name = "Titre", Size = U(1, 0, 0, 30), FontFace = Style.Titre, TextSize = 23, TextXAlignment = G })
	local pas, zones = {}, {}
	for i, e in ETAPES do
		local b = creer("TextButton", { Name = "Etape" .. i, Position = U((i - 1) / 4, 0, 0, 34), Size = U(0.25, -5, 0, 24), BackgroundTransparency = 1, BorderSizePixel = 0, Text = "" }, gauche)
		local m = texte(b, { Name = "Mot", Size = U(1, 0, 1, -5), TextSize = 10, TextXAlignment = G, Text = T(e[1]) })
		local t = cadre(b, { Name = "Trait", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = U(1, 0, 0, 3), BackgroundColor3 = Style.Acier })
		Style.arrondir(t, "rond")
		pas[i] = { b = b, m = m, t = t }
		zones[i] = cadre(gauche, { Name = "Zone" .. i, Position = O(0, 66), Size = U(1, 0, 1, -114), BackgroundTransparency = 1, Visible = false })
	end
	local avant = Style.bouton(gauche, { Name = "Precedent", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = O(110, 40) }, T("RETOUR"), 16, Style.Bleu, Style.Blanc)
	local apres, apresMot = Style.bouton(gauche, { Name = "Suivant", AnchorPoint = Vector2.new(1, 1), Position = U(1, -5, 1, 0), Size = U(1, -125, 0, 40) }, "", 20, Style.Vif)

	------------------------------------------------ les cartes
	local cartes = {} -- { rayon, id, b, bord }
	-- Les points d'un choix : vert ce qu'il donne, rouge ce qu'il coûte
	local function effets(parent, pts, y, centre, taille)
		local l = {}
		for _, s in Profil.Stats do
			if pts[s.id] then
				table.insert(l, { s, pts[s.id] })
			end
		end
		table.sort(l, function(a, b)
			return a[2] > b[2]
		end)
		if #l == 0 then
			texte(parent, { Name = "Equilibre", Position = O(if centre then 3 else 10, y), Size = U(1, if centre then -6 else -16, 0, 28), TextSize = taille, TextColor3 = Style.Gris, TextWrapped = true, TextXAlignment = if centre then Enum.TextXAlignment.Center else G, TextYAlignment = Enum.TextYAlignment.Top, Text = T("Équilibré : ni bonus, ni malus") })
		end
		for i, x in l do
			local haut = y + (i - 1) * (taille + 4.5)
			local couleur = if x[2] > 0 then Style.Vif else Style.Rouge
			texte(parent, { Name = "Pts" .. i, Position = O(if centre then 2 else 10, haut), Size = O(21, taille + 3), FontFace = Style.Gras, TextSize = taille, TextColor3 = couleur, TextXAlignment = D, Text = (if x[2] > 0 then "+" else "−") .. math.abs(x[2]) })
			texte(parent, { Name = "Stat" .. i, Position = O(if centre then 27 else 36, haut), Size = U(1, if centre then -28 else -40, 0, taille + 3), TextSize = taille, TextXAlignment = G, TextTruncate = Enum.TextTruncate.AtEnd, Text = T(x[1].court) })
		end
	end
	local choisir
	local function carte(parent, rayon, x, props)
		local p = { Name = x.id, BackgroundColor3 = Style.Bleu, BorderSizePixel = 0, Text = "" }
		for cle, v in props do
			p[cle] = v
		end
		local b = creer("TextButton", p, parent)
		Style.arrondir(b)
		table.insert(cartes, { rayon = rayon, id = x.id, b = b, bord = Style.contour(b, Style.Vif, 2) })
		clic(b, function()
			choisir(rayon, x.id)
		end)
		return b
	end
	-- 1. Le poste
	for i, x in Profil.Postes do
		local b = carte(zones[1], "Poste", x, { Position = U((i - 1) % 3 / 3, 0, (i - 1) // 3 / 2, 0), Size = U(1 / 3, -6, 0.5, -6) })
		Style.icone(b, x.icone, { Position = O(20, 18), Size = O(22, 22), ImageColor3 = Style.Vif })
		texte(b, { Name = "Nom", Position = O(34, 5), Size = U(1, -36, 0, 26), FontFace = Style.Titre, TextSize = 15, TextXAlignment = G, Text = T(x.nom) })
		effets(b, x.pts, 35, false, 9.5)
	end
	-- 2. L'équipe préférée
	local ligueVue = Clubs.Ligues[1]
	local ligues, clubsB = {}, {}
	local colonne = cadre(zones[2], { Name = "Ligues", Size = U(0, 112, 1, -24), BackgroundTransparency = 1 })
	local grille = creer("ScrollingFrame", { Name = "Clubs", Position = O(118, 0), Size = U(1, -118, 1, -24), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = Style.Gris, ScrollingDirection = Enum.ScrollingDirection.Y }, zones[2])
	texte(zones[2], { Name = "Coeur", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = U(1, 0, 0, 18), TextSize = 11, TextColor3 = Style.Or, TextXAlignment = G, TextTruncate = Enum.TextTruncate.AtEnd, Text = T("Bonus de cœur : avec ton club préféré, +1 en tir et +1 en endurance") })
	for i, l in Clubs.Ligues do
		local b, m = Style.bouton(colonne, { Name = l.id, Position = UDim2.fromScale(0, (i - 1) / #Clubs.Ligues), Size = U(1, 0, 1 / #Clubs.Ligues, -3) }, T(l.nom), 11.5, Style.Bleu, Style.Blanc)
		ligues[i] = { b = b, m = m, l = l }
	end
	for i = 1, 20 do
		local b = creer("TextButton", { Name = "Club" .. i, Position = U((i - 1) % 4 / 4, 2, 0, (i - 1) // 4 * 80 + 2), Size = U(0.25, -9, 0, 75), BackgroundColor3 = Style.Bleu, BorderSizePixel = 0, Text = "" }, grille)
		Style.arrondir(b)
		local e = Style.blason(b, { AnchorPoint = Vector2.new(0.5, 0), Position = U(0.5, 0, 0, 5), Size = O(42, 42) })
		local m = texte(b, { Name = "Mot", Position = O(2, 48), Size = U(1, -4, 0, 25), FontFace = Style.Titre, TextSize = 10, TextWrapped = true })
		clubsB[i] = { b = b, e = e, m = m, bord = Style.contour(b, Style.Vif, 2) }
		clic(b, function()
			choisir("Club", ligueVue.clubs[i].id)
		end)
	end
	local function montrerLigue()
		for _, x in ligues do
			local ici = x.l == ligueVue
			x.b.BackgroundColor3, x.m.TextColor3 = if ici then Style.Acier else Style.Bleu, if ici then Style.Blanc else Style.Gris
		end
		for i, x in clubsB do
			local c = ligueVue.clubs[i]
			x.b.Visible = c ~= nil
			if c then
				Style.mettreBlason(x.e, c.id)
				x.m.Text, x.bord.Enabled, x.b.BackgroundColor3 = c.nom, c.id == choix.Club, if c.id == choix.Club then Style.Acier else Style.Bleu
			end
		end
		grille.CanvasSize = O(0, math.ceil(#ligueVue.clubs / 4) * 80 + 4)
	end
	for _, x in ligues do
		clic(x.b, function()
			ligueVue = x.l
			grille.CanvasPosition = Vector2.zero
			montrerLigue()
		end)
	end
	-- 3. La tenue
	for k, r in { { "MAILLOT", "Maillot", Profil.Maillots }, { "CHAUSSETTES", "Chaussettes", Profil.Chaussettes } } do
		local z = cadre(zones[3], { Name = r[2], Position = U(0, 0, (k - 1) / 2, 0), Size = U(1, 0, 0.5, -4), BackgroundTransparency = 1 })
		texte(z, { Name = "Mot", Size = U(1, 0, 0, 16), TextSize = 11, TextColor3 = Style.Gris, TextXAlignment = G, Text = T(r[1]) })
		for i, x in r[3] do
			local n = #r[3]
			local b = carte(z, r[2], x, { Position = U((i - 1) / n, 0, 0, 18), Size = U(1 / n, -6, 1, -20) })
			texte(b, { Name = "Nom", Position = O(10, 2), Size = U(1, -14, 0, 22), FontFace = Style.Titre, TextSize = 16, TextXAlignment = G, Text = T(x.nom) })
			texte(b, { Name = "Quoi", Position = O(10, 23), Size = U(1, -14, 0, 24), TextSize = 9, TextColor3 = Style.Gris, TextWrapped = true, TextXAlignment = G, TextYAlignment = Enum.TextYAlignment.Top, Text = T(x.quoi) })
			if next(x.pts) then
				effets(b, x.pts, 49, false, 9.5)
			end
		end
	end
	-- 4. La corpulence : chaque carte montre le vrai corps
	local corps = {}
	for i, x in Profil.Corps do
		local b = carte(zones[4], "Corps", x, { Position = U((i - 1) / 5, 0, 0, 0), Size = U(0.2, -5, 1, -4), ClipsDescendants = true })
		local v, c = vue3D(b, { Name = "Corps3D", Position = O(0, 2), Size = U(1, 0, 1, -124) }, 24)
		c.CFrame = CFrame.lookAt(V(0, 3.3, -17.6), V(0, 3.3, 0))
		local bas = cadre(b, { Name = "Bas", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = U(1, 0, 0, 120), BackgroundTransparency = 1 })
		texte(bas, { Name = "Nom", Position = O(2, 0), Size = U(1, -4, 0, 18), FontFace = Style.Titre, TextSize = 12.5, Text = T(x.nom) })
		texte(bas, { Name = "Mesures", Position = O(2, 17), Size = U(1, -4, 0, 13), TextSize = 8.5, TextColor3 = Style.Gris, Text = string.format("%d,%02d m · %d kg", x.taille // 100, x.taille % 100, x.poids) })
		effets(bas, x.pts, 34, true, 8.5)
		corps[i] = { v = v, x = x }
	end

	------------------------------------------------ le joueur en 3D
	local centre = cadre(page, { Name = "Joueur", AnchorPoint = Vector2.new(1, 0), Position = U(1, -214, 0, 0), Size = U(0, 172, 1, 0), BackgroundColor3 = Style.Bleu, ClipsDescendants = true })
	Style.arrondir(centre)
	local halo = cadre(centre, { Name = "Halo", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Style.Blanc })
	local haloDegrade = creer("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.8, 1), NumberSequenceKeypoint.new(1, 1) }) }, halo)
	local blason = Style.blason(centre, { Position = O(8, 8), Size = O(36, 36) })
	local nom = texte(centre, { Name = "Nom", Position = O(50, 7), Size = U(1, -56, 0, 22), FontFace = Style.Titre, TextSize = 17, TextXAlignment = G, TextTruncate = Enum.TextTruncate.AtEnd })
	local role = texte(centre, { Name = "Role", Position = O(50, 27), Size = U(1, -56, 0, 15), TextSize = 9.5, TextColor3 = Style.Blanc, TextXAlignment = G, TextTruncate = Enum.TextTruncate.AtEnd })
	local scene, oeil = vue3D(centre, { Name = "Scene", Position = O(0, 46), Size = U(1, 0, 1, -90) }, 26)
	local mannequin, cle = nil, nil
	-- Le visage : deux flèches sous le joueur
	local rangee = cadre(centre, { Name = "Visage", AnchorPoint = Vector2.new(0, 1), Position = U(0, 8, 1, -8), Size = U(1, -16, 0, 34), BackgroundColor3 = Style.Nuit, BackgroundTransparency = 0.25, ZIndex = 3 })
	Style.arrondir(rangee)
	texte(rangee, { Name = "Mot", Position = O(36, 0), Size = U(1, -72, 1, 0), FontFace = Style.Titre, TextSize = 14, ZIndex = 4, Text = T("VISAGE") })
	local fleches = {}
	for i, x in { "‹", "›" } do
		fleches[i] = creer("TextButton", { Name = if i == 1 then "Avant" else "Apres", AnchorPoint = Vector2.new(i - 1, 0), Position = UDim2.fromScale(i - 1, 0), Size = U(0, 40, 1, 0), BackgroundTransparency = 1, FontFace = Style.Titre, TextSize = 26, TextColor3 = Style.Blanc, Text = x, ZIndex = 5 }, rangee)
	end

	------------------------------------------------ les qualités
	local droite = cadre(page, { Name = "Stats", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = U(0, 206, 1, 0), BackgroundColor3 = Style.Bleu })
	Style.arrondir(droite)
	texte(droite, { Name = "Titre", Position = O(12, 5), Size = U(1, -24, 0, 22), FontFace = Style.Titre, TextSize = 17, TextXAlignment = G, Text = T("TES QUALITÉS") })
	local barres = {}
	for i, s in Profil.Stats do
		local z = cadre(droite, { Name = s.id, Position = U(0, 12, (i - 1) / 8, 30 - (i - 1) * 4.2), Size = U(1, -24, 1 / 8, -4), BackgroundTransparency = 1 })
		texte(z, { Name = "Mot", Size = U(1, -66, 0, 18), TextSize = 10.5, TextXAlignment = G, TextTruncate = Enum.TextTruncate.AtEnd, Text = T(s.nom) })
		local val = texte(z, { Name = "Valeur", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = O(26, 18), FontFace = Style.Titre, TextSize = 16, TextXAlignment = D })
		local plus = texte(z, { Name = "Ecart", AnchorPoint = Vector2.new(1, 0), Position = U(1, -28, 0, 0), Size = O(36, 18), FontFace = Style.Gras, TextSize = 10.5, TextXAlignment = D })
		local rail = cadre(z, { Name = "Rail", Position = O(0, 20), Size = U(1, 0, 0, 7), BackgroundColor3 = Style.Nuit })
		Style.arrondir(rail, "rond")
		local plein = cadre(rail, { Name = "Plein", Size = UDim2.fromScale(0.7, 1), BackgroundColor3 = Style.Blanc })
		Style.arrondir(plein, "rond")
		local ecart = cadre(rail, { Name = "Delta", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Style.Vif })
		Style.arrondir(ecart, "rond")
		cadre(rail, { Name = "Moyenne", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(BASE / 100, 0.5), Size = U(0, 2, 1, 6), BackgroundColor3 = Style.Gris, ZIndex = 3 })
		barres[s.id] = { val = val, plus = plus, plein = plein, ecart = ecart, n = nil }
	end
	local RANG = { Poste = 1, Maillot = 3, Chaussettes = 3, Corps = 4 }
	local function jauger()
		local compte = {} -- la première fois, seules les questions déjà vues comptent
		for r, v in choix do
			compte[r] = if P.premier and (RANG[r] or 2) > P.etape then nil else v
		end
		for _, s in Profil.Stats do
			local x, pts = barres[s.id], Profil.somme(compte, s.id)
			local v = Config.qualite(moi, s.id, pts) -- avec ce qu'il a déjà travaillé
			if x.n == pts and x.v == v then
				continue
			end
			local bouge = x.n ~= nil
			x.n, x.v = pts, v
			local couleur = if v > BASE then Style.Vif elseif v < BASE then Style.Rouge else Style.Gris
			x.val.Text, x.plus.Text, x.plus.TextColor3 = tostring(v), if pts > 0 then "+" .. pts elseif pts < 0 then "−" .. -pts else "", if pts > 0 then Style.Vif else Style.Rouge
			local bas, haut = math.min(v, BASE) / 100, math.max(v, BASE) / 100
			local d = if bouge then 0.35 else 0
			x.ecart.BackgroundColor3 = couleur
			Style.animer(x.plein, d, { Size = UDim2.fromScale(bas, 1) })
			Style.animer(x.ecart, d, { Position = UDim2.fromScale(bas, 0), Size = UDim2.fromScale(haut - bas, 1) })
			if bouge then
				x.val.TextColor3 = couleur
				Style.animer(x.val, 0.9, { TextColor3 = Style.Blanc })
			end
		end
	end

	------------------------------------------------ ce qu'on voit
	local courseFin, vit, phase = 0, 0, 0
	local serre = 0 -- 0 : tout le corps, 1 : maillot, 2 : jambes, 3 : visage
	local vise, recul = V(0, 2.95, 0), 15.2
	local function dessiner()
		local c = Clubs.parId[choix.Club]
		if c then
			Style.mettreBlason(blason, c.id)
			end
		haloDegrade.Color = ColorSequence.new(if c then c.c1:Lerp(Style.Nuit, 0.25) else Style.Acier) -- le nom reste lisible, même en maillot blanc
		blason.Visible = c ~= nil
		nom.Text = Style.majuscules(moi.DisplayName)
		role.Text = T(Profil.parId.Poste[choix.Poste].nom) .. " · " .. T(Profil.parId.Corps[choix.Corps].nom)
		for _, x in cartes do
			local ici = choix[x.rayon] == x.id
			x.bord.Enabled, x.b.BackgroundColor3 = ici, if ici then Style.Acier else Style.Bleu
		end
		for i, x in pas do
			x.t.BackgroundColor3, x.m.TextColor3 = if i == P.etape then Style.Vif elseif i < P.etape or not P.premier then Style.Blanc else Style.Acier, if i == P.etape then Style.Blanc else Style.Gris
			zones[i].Visible = i == P.etape
		end
		titre.Text = T(ETAPES[P.etape][2])
		avant.Visible = P.etape > 1 or not P.premier
		apresMot.Text = T(if P.etape == 4 then (if P.premier then "ENTRER SUR LE TERRAIN" else "ENREGISTRER") else "SUIVANT")
		apres.BackgroundColor3 = if P.etape == 2 and not c then Style.Gris else Style.Vif
		jauger()
	end
	local function tenue()
		local club = Clubs.parId[choix.Club] or Clubs.Tous[1]
		return Profil.tenue(choix, { kit = club.id, tete = moi.UserId % Corps.Tetes, crampon = moi:GetAttribute("Crampons") or "Origine" })
	end
	local function habiller()
		if not Corps.pret() then
			return
		end
		local t = tenue()
		local k = table.concat({ t.kit, t.crampon, choix.Corps, t.maillot, t.chaussettes, t.tete }, " ")
		if k == cle then
			return
		end
		cle = k
		if mannequin then
			mannequin:Destroy()
		end
		mannequin = Corps.mannequin(t)
		mannequin.Parent = scene
		for _, x in corps do
			if x.m then
				x.m:Destroy()
			end
			local u = tenue()
			u.haut, u.large = x.x.haut, x.x.large
			x.m = Corps.mannequin(u)
			Corps.poser(x.m, Allure.pose(0, 1, 0, 0, 1, 0), CFrame.Angles(0, 0.3, 0))
			x.m.Parent = x.v
		end
	end
	function choisir(rayon, id)
		choix[rayon], touche[rayon] = id, true
		serre = if rayon == "Maillot" then 1 elseif rayon == "Chaussettes" then 2 else 0
		if rayon == "Club" then
			montrerLigue()
		end
		if serre == 0 then
			courseFin = os.clock() + 2.4 -- il part en courant : on voit le corps bouger
		end
		dessiner()
		habiller()
	end
	for i, b in fleches do
		clic(b, function()
			choix.Visage = ((choix.Visage or moi.UserId % Corps.Tetes) + (if i == 1 then -1 else 1)) % Corps.Tetes
			serre = 3
			habiller()
		end)
	end
	local function aller(n)
		P.etape = n
		serre = 0
		dessiner()
	end
	function P.reculer() -- rend faux s'il n'y a plus d'étape avant
		if P.etape > 1 then
			aller(P.etape - 1)
			return true
		end
		return false
	end
	clic(avant, function()
		if not P.reculer() then
			finir(nil)
		end
	end)
	for i, x in pas do
		clic(x.b, function()
			if i <= P.etape or not P.premier then
				aller(i)
			end
		end)
	end
	clic(apres, function()
		if P.etape == 2 and not Clubs.parId[choix.Club] then
			return
		end
		if P.etape < 4 then
			aller(P.etape + 1)
		else
			finir(table.clone(choix))
		end
	end, "Valider")
	-- Ouvre la création ; `p` : le joueur déjà enregistré, nil la première fois
	function P.ouvrir(p, club)
		P.premier = p == nil
		choix = table.clone(p or Profil.Defaut)
		if not Clubs.parId[choix.Club] then
			choix.Club = if Clubs.parId[club or ""] then club else ""
		end
		ligueVue = if Clubs.parId[choix.Club] then Clubs.parId[choix.Club].ligue else Clubs.Ligues[1]
		montrerLigue()
		habiller()
		aller(1)
	end
	function P.image(t, dt) -- à chaque image, quand la page est ouverte
		habiller()
		if not mannequin then
			return
		end
		vit += ((if t < courseFin then 19 else 0) - vit) * math.min(1, dt * 5)
		if vit < 0.05 then
			vit = 0
		end
		local taille = Profil.parId.Corps[choix.Corps].haut
		phase += dt * vit / taille / Allure.foulee(vit / taille, 1)
		local tourne = if serre == 1 then 0.25 + math.sin(t * 0.9) * 0.9 elseif serre == 2 then 0.5 + math.sin(t * 0.8) * 0.5 elseif serre == 3 then math.sin(t * 0.8) * 0.55 else 0.45 + math.sin(t * 0.5) * 0.35 + vit / 19 * 0.55
		Corps.poser(mannequin, Allure.pose(vit / taille, 1, 0, phase, t, 0), CFrame.Angles(0, tourne, 0))
		local k = math.min(1, dt * 6)
		vise = vise:Lerp(if serre == 1 then V(0, 4.1, 0) elseif serre == 2 then V(0, 1.35, 0) elseif serre == 3 then V(0, 5.95 * taille, 0) else V(0, 3.05, 0), k)
		recul += ((if serre == 1 then 8.4 elseif serre == 2 then 7.4 elseif serre == 3 then 5 else 15.6) - recul) * k
		oeil.CFrame = CFrame.lookAt(vise + V(0, recul * 0.05, -recul), vise)
	end
	T.quand(function()
		dessiner()
		montrerLigue()
	end)
	P.choix = function()
		return choix
	end
	dessiner()
	return P
end
