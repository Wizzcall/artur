-- Pendant le match : tableau d'affichage, radar, boutons, jauges, annonces.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local T = require(Shared:WaitForChild("Textes"))
local Style = require(script.Parent:WaitForChild("Style"))
local moi = game:GetService("Players").LocalPlayer
local creer, cadre, texte = Style.creer, Style.cadre, Style.texte
local U, O = UDim2.new, UDim2.fromOffset
local I = {}
local gui = creer("ScreenGui", { Name = "Football", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 5, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, moi:WaitForChild("PlayerGui"))
I.gui = gui
I.taille = 1 -- taille des boutons, dans les réglages
-- Tout grandit avec l'écran : dessiné pour un téléphone de 844 x 390
local echelle = creer("UIScale", { Scale = 1 }, nil)
local toile = cadre(gui, { Name = "Match", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
echelle.Parent = toile
function I.ajuster(vue)
	local k = math.clamp(math.min(vue.Y / 390, vue.X / 760), 0.8, 2.1) * I.taille
	echelle.Scale = k
	toile.Size = UDim2.fromScale(1 / k, 1 / k)
	return k
end
I.toile = toile

------------------------------------------------ tableau d'affichage
local tableau = cadre(toile, { Name = "Tableau", AnchorPoint = Vector2.new(0.5, 0), Position = U(0.5, 0, 0, 8), Size = O(264, 30), BackgroundTransparency = 1 })
local equipes = {}
local corps = cadre(tableau, { Name = "Corps", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Style.Nuit, BackgroundTransparency = 0.08 })
Style.arrondir(corps, 5)
for eq = 1, 2 do
	local g = eq == 1
	local bande = cadre(corps, { Name = "Couleur" .. eq, Position = if g then O(0, 0) else U(1, -5, 0, 0), Size = U(0, 5, 1, 0) })
	Style.arrondir(bande, 3)
	local bl = Style.blason(corps, { Name = "Blason" .. eq, Position = if g then O(8, 2) else U(1, -34, 0, 2), Size = O(26, 26) })
	local sigle = texte(corps, { Name = "Sigle" .. eq, Position = if g then O(36, 0) else U(1, -80, 0, 0), Size = U(0, 44, 1, 0), FontFace = Style.Titre, TextSize = 18, TextXAlignment = if g then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right })
	equipes[eq] = { bande = bande, blason = bl, sigle = sigle }
end
local centre = cadre(corps, { Name = "Centre", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = U(0, 104, 1, 0), BackgroundColor3 = Style.Blanc })
local score = texte(centre, { Name = "Score", Size = U(0, 58, 1, 0), FontFace = Style.Titre, TextSize = 21, TextColor3 = Style.Nuit, Text = "0 - 0" })
local fondTemps = cadre(centre, { Position = O(58, 0), Size = U(1, -58, 1, 0), BackgroundColor3 = Style.Bleu })
local temps = texte(fondTemps, { Name = "Temps", Size = UDim2.fromScale(1, 1), FontFace = Style.Titre, TextSize = 16, Text = "0:00" })
function I.tableau()
	for eq = 1, 2 do
		local c = Style.club(workspace:GetAttribute("Club" .. eq))
		equipes[eq].bande.BackgroundColor3, equipes[eq].sigle.Text = Style.couleurs(eq), c.sigle
		Style.mettreBlason(equipes[eq].blason, c.id)
	end
	score.Text = (workspace:GetAttribute("Score1") or 0) .. " - " .. (workspace:GetAttribute("Score2") or 0)
	local s = workspace:GetAttribute("Temps") or 0
	temps.Text = string.format("%d:%02d", s // 60, s % 60)
end

------------------------------------------------ radar
local radar = cadre(toile, { Name = "Radar", AnchorPoint = Vector2.new(1, 0), Position = U(1, -14, 0, 48), Size = O(130, 74), BackgroundColor3 = Color3.fromRGB(10, 22, 16), BackgroundTransparency = 0.55 })
Style.arrondir(radar, 5)
Style.contour(radar, Style.Blanc, 1, 0.55)
cadre(radar, { Position = UDim2.fromScale(0.5, 0), Size = U(0, 1, 1, 0), BackgroundColor3 = Style.Blanc, BackgroundTransparency = 0.6 })
for _, x in { 0, 1 } do
	cadre(radar, { AnchorPoint = Vector2.new(x, 0.5), Position = UDim2.fromScale(x, 0.5), Size = U(0.15, 0, 0.5, 0), BackgroundTransparency = 1 })
	Style.contour(radar:GetChildren()[#radar:GetChildren()], Style.Blanc, 1, 0.6)
end
local points = {}
for id = 0, 2 * Config.Joueurs do
	local p = cadre(radar, { Name = "P" .. id, AnchorPoint = Vector2.new(0.5, 0.5), Size = if id == 0 then O(5, 5) else O(6, 6), BackgroundColor3 = Style.Blanc, ZIndex = if id == 0 then 4 else 3 })
	Style.arrondir(p, "rond")
	points[id] = p
end
local repereMoi = Style.contour(points[1], Style.Blanc, 2)
-- `avant` : je joue toujours de gauche à droite
local repereArbitre = cadre(radar, { Name = "Arbitre", AnchorPoint = Vector2.new(0.5, 0.5), Size = O(8, 8), BackgroundColor3 = Style.Vif, Visible = false, ZIndex = 4 })
Style.arrondir(repereArbitre, "rond")
Style.contour(repereArbitre, Style.Nuit, 1)
function I.radar(corpsDe, balle, avant, monId, arbitre)
	local function mettre(p, v)
		p.Visible = true
		p.Position = UDim2.fromScale(0.5 + math.clamp(v.Z * avant / Config.DemiLongueur, -1, 1) * 0.5, 0.5 - math.clamp(v.X * avant / Config.DemiLargeur, -1, 1) * 0.5)
	end
	mettre(points[0], balle)
	repereArbitre.Visible = arbitre ~= nil
	if arbitre then
		mettre(repereArbitre, arbitre)
	end
	for id = 1, 2 * Config.Joueurs do
		local m = corpsDe(id)
		local r = m and m:FindFirstChild("HumanoidRootPart")
		points[id].Visible = r ~= nil
		if r then
			mettre(points[id], r.CFrame.Position)
			-- Nous en bleu clair, eux en orange : lisible quels que soient les maillots
			points[id].BackgroundColor3 = if (id <= Config.Joueurs) == (monId <= Config.Joueurs) then Style.Cyan else Color3.fromRGB(255, 122, 40)
		end
	end
	if monId > 0 and points[monId] then
		repereMoi.Parent = points[monId]
	end
end

------------------------------------------------ boutons d'action
I.boutons = {}
local function rond(nom, t, position)
	local b = creer("ImageButton", { Name = nom, AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = O(t, t), BackgroundColor3 = Style.Nuit, BackgroundTransparency = 0.42, BorderSizePixel = 0, AutoButtonColor = false, Image = "" }, toile)
	Style.arrondir(b, "rond")
	local bord = Style.contour(b, Style.Blanc, 1.5, 0.35)
	local ic = Style.icone(b, "Tir", { Position = UDim2.fromScale(0.5, 0.42), Size = if nom == "Sprint" then UDim2.fromScale(0.5, 0.5) else UDim2.fromScale(0.64, 0.64) })
	local mot = texte(b, { Name = "Mot", AnchorPoint = Vector2.new(0.5, 1), Position = U(0.5, 0, 1, if nom == "Sprint" then -t * 0.12 else -3), Size = U(1.4, 0, 0, 12), FontFace = Style.Titre, TextSize = math.max(10, t * 0.15), TextStrokeTransparency = 0.35, TextStrokeColor3 = Style.Nuit, ZIndex = 3 })
	local compte = texte(b, { Name = "Compte", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = O(40, 26), FontFace = Style.Titre, TextSize = 22, Visible = false, ZIndex = 4 })
	local aide = texte(b, { Name = "Touche", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.85, 0.12), Size = O(24, 18), BackgroundTransparency = 0, BackgroundColor3 = Style.Blanc, TextColor3 = Style.Nuit, FontFace = Style.Titre, TextSize = 12, Visible = false })
	Style.arrondir(aide, 4)
	local r = { b = b, bord = bord, icone = ic, mot = mot, aide = aide, compte = compte, t = t }
	I.boutons[nom] = r
	return r
end
rond("A1", 82, U(1, -58, 1, -58))
rond("A2", 60, U(1, -138, 1, -42))
rond("A3", 56, U(1, -124, 1, -112))
rond("A4", 56, U(1, -52, 1, -139))
rond("A5", 50, U(1, -202, 1, -38))
rond("A6", 50, U(1, -190, 1, -100))
rond("A7", 50, U(1, -128, 1, -177))
rond("A8", 50, U(1, -54, 1, -204))
rond("A9", 50, U(1, -190, 1, -164))
rond("Sprint", 50, U(1, -262, 1, -34))
local Actions = require(Shared:WaitForChild("Actions"))
local Dribbles = require(Shared:WaitForChild("Dribbles"))
-- Les familles : un onglet choisit la grille de boutons
I.Familles = { "TIR", "PASSE", "DRIBBLE", "DEFENSE" }
local FAMILLES = { TIR = { "TIR", "Tir", Style.Vif }, PASSE = { "PASSE", "Passe", Style.Cyan }, DRIBBLE = { "DRIBBLE", "Dribble", Style.Or }, DEFENSE = { "DÉFENSE", "Tacle", Style.Rouge } }
I.onglets = {}
for i, id in I.Familles do
	local f = FAMILLES[id]
	local b = creer("TextButton", { Name = "Famille" .. id, AnchorPoint = Vector2.new(0.5, 1), Position = U(0.5, (i - 2.5) * 66 - 47, 1, -12), Size = O(62, 30), BackgroundColor3 = Style.Nuit, BackgroundTransparency = 0.35, BorderSizePixel = 0, AutoButtonColor = false, Text = "" }, toile)
	Style.arrondir(b, 6)
	local ic = Style.icone(b, f[2], { Position = U(0, 11, 0.5, 0), Size = O(15, 15), ImageColor3 = f[3] })
	local m = texte(b, { Name = "Mot", Position = O(19, 0), Size = U(1, -21, 1, 0), FontFace = Style.Titre, TextSize = 12, Text = T(f[1]) })
	local page = texte(b, { Name = "Page", AnchorPoint = Vector2.new(1, 0), Position = U(1, -3, 0, 1), Size = O(20, 9), TextSize = 8, TextXAlignment = Enum.TextXAlignment.Right, Visible = false })
	I.onglets[id] = { b = b, icone = ic, mot = m, page = page, bord = Style.contour(b, f[3], 1.5, 0.2), couleur = f[3] }
end
function I.famille(choisie, dispo, page)
	for id, o in I.onglets do
		local oui, la = id == choisie, dispo[id] == true
		o.libre = la
		o.b.BackgroundColor3, o.b.BackgroundTransparency = if oui then o.couleur else Style.Nuit, if oui then 0.05 elseif la then 0.35 else 0.65
		o.mot.TextColor3, o.icone.ImageColor3 = if oui then Style.Nuit else Style.Blanc, if oui then Style.Nuit else o.couleur
		o.mot.TextTransparency, o.icone.ImageTransparency = if la then 0 else 0.6, if la then 0 else 0.6
		o.bord.Enabled = la and not oui
		o.page.Visible = oui and page ~= nil
		if page then
			o.page.Text, o.page.TextColor3 = page, Style.Nuit
		end
	end
end
-- `id` : T:tir, P:passe, D:dribble, F:défense. Rend mot, couleur, dessin
local SOURCES = { T = { Actions.Tirs, Style.Vif }, P = { Actions.Passes, Style.Cyan }, F = { Actions.Defenses, Style.Rouge } }
local function decrire(id)
	local genre, nom = string.sub(id, 1, 1), string.sub(id, 3)
	if genre == "D" then
		local d = Dribbles.parId[nom]
		return Style.majuscules(T(d.court)), Style.Or, nom
	end
	local s = SOURCES[genre]
	return T(s[1][nom].mot), if nom == "Appel" or nom == "AppelLoin" then Style.Cyan elseif nom == "Puissant" then Style.Or else s[2], nom
end
-- Remplit les neuf boutons ; false en cache un. `ferme[id]` : geste pas encore acheté
function I.grille(liste, ferme)
	for i = 1, 9 do
		local r, acte = I.boutons["A" .. i], liste[i] or nil
		local clos = acte ~= nil and ferme ~= nil and ferme[acte] == true
		if r.acte ~= acte or r.clos ~= clos or r.b.Visible ~= (acte ~= nil) then
			r.acte, r.clos, r.b.Visible = acte, clos, acte ~= nil
			if acte then
				local mot, couleur, dessin = decrire(acte)
				r.mot.Text, r.mot.TextColor3 = mot, if clos then Style.Gris else Style.Blanc
				r.bord.Color, r.icone.ImageColor3 = if clos then Style.Gris else couleur, if clos then Style.Gris else Style.Blanc
				Style.changerGeste(r.icone, if clos then "Cadenas" else dessin)
				I.recharge("A" .. i, 0)
			end
		end
	end
end
-- Recharge : le dessin se voile, et les secondes s'affichent si c'est long
function I.recharge(nom, reste)
	local r = I.boutons[nom]
	local n = if reste > 1.05 then math.ceil(reste) else 0
	if r.voile ~= (reste > 0) or r.n ~= n then
		r.voile, r.n = reste > 0, n
		r.icone.ImageTransparency = if reste > 0 then 0.65 else 0
		r.compte.Visible, r.compte.Text = n > 0, tostring(n)
	end
end
I.boutons.Sprint.mot.Text = "SPRINT"
Style.changerIcone(I.boutons.Sprint.icone, "Sprint")
function I.sprint(oui, reste)
	local r = I.boutons.Sprint
	r.b.BackgroundColor3 = if oui then Style.Vif else Style.Nuit
	r.b.BackgroundTransparency = if oui then 0.05 else 0.55
	r.icone.ImageColor3, r.mot.TextColor3 = if oui then Style.Nuit else Style.Blanc, if oui then Style.Nuit else Style.Blanc
	I.endurance.Size = UDim2.fromScale(math.clamp(reste, 0, 1), 1)
	I.endurance.BackgroundColor3 = if reste < 0.25 then Style.Rouge else Style.Vif
end
-- L'arbitre a ses propres boutons : ceux des joueurs disparaissent, sauf la course
function I.arbitrer(oui)
	for _, o in I.onglets do
		o.b.Visible = not oui
	end
	I.juge = oui
	I.aides()
	if oui then
		I.grille({})
	end
	I.boutons.Sprint.b.Position = if oui then U(1, -232, 1, -36) else U(1, -262, 1, -34)
end
function I.presser(nom, oui)
	local r = I.boutons[nom]
	Style.animer(r.b, 0.08, { Size = if oui then O(r.t * 0.9, r.t * 0.9) else O(r.t, r.t) })
end
-- Petites étiquettes : quelle touche fait quoi, selon ce que le joueur a dans les mains
local petites = {}
function I.etiquette(parent, geste, props)
	local p = { Name = "Touche", AnchorPoint = Vector2.new(0.5, 0.5), Size = O(26, 16), BackgroundTransparency = 0, BackgroundColor3 = Style.Blanc, TextColor3 = Style.Nuit, FontFace = Style.Titre, TextSize = 11, Visible = false, ZIndex = 5 }
	for c, v in props do
		p[c] = v
	end
	petites[geste] = texte(parent, p)
	Style.arrondir(petites[geste], 4)
end
I.etiquette(toile, "Famille", { AnchorPoint = Vector2.new(1, 1), Position = U(0.5, -182, 1, -19) })
local quoi = { "tactile" }
function I.aides(appareil, touches, dessiner)
	if appareil then
		quoi = { appareil, touches, dessiner }
	end
	appareil, touches, dessiner = quoi[1], quoi[2], quoi[3]
	local function poser(t, geste)
		t.Visible = appareil ~= "tactile" and not (I.juge and geste == "Famille")
		if t.Visible then
			dessiner(t, touches[geste])
		end
	end
	for nom, r in I.boutons do
		poser(r.aide, nom)
	end
	for geste, t in petites do
		poser(t, geste)
	end
end
-- Jauges : endurance toujours, puissance pendant un tir
local rail = cadre(toile, { Name = "Endurance", AnchorPoint = Vector2.new(0.5, 1), Position = U(0.5, -47, 1, -48), Size = O(260, 5), BackgroundTransparency = 0.35 })
Style.arrondir(rail, "rond")
I.endurance = cadre(rail, { Name = "Reste", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Style.Vif })
Style.arrondir(I.endurance, "rond")
local jauge = cadre(toile, { Name = "Puissance", AnchorPoint = Vector2.new(0.5, 1), Position = U(0.5, 0, 1, -62), Size = O(210, 12), BackgroundTransparency = 0.15, Visible = false })
Style.arrondir(jauge, 4)
Style.contour(jauge, Style.Blanc, 1.5, 0.3)
local plein = cadre(jauge, { Name = "Plein", Size = UDim2.fromScale(0, 1), ClipsDescendants = true, BackgroundTransparency = 1 })
local degrade = cadre(plein, { Size = O(210, 14), BackgroundColor3 = Style.Blanc })
Style.arrondir(degrade, 4)
creer("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Style.Cyan), ColorSequenceKeypoint.new(0.6, Style.Vif), ColorSequenceKeypoint.new(0.86, Style.Or), ColorSequenceKeypoint.new(1, Style.Rouge) }) }, degrade)
cadre(jauge, { Position = UDim2.fromScale(0.86, 0), Size = U(0, 2, 1, 0), BackgroundColor3 = Style.Blanc, ZIndex = 3 })
local jaugeMot = texte(jauge, { Name = "Mot", AnchorPoint = Vector2.new(0.5, 1), Position = U(0.5, 0, 0, -4), Size = O(210, 20), FontFace = Style.Titre, TextSize = 18, TextStrokeTransparency = 0.3, TextStrokeColor3 = Style.Nuit })
-- Bandes noires de cinéma pendant la charge du tir surpuissant
local bandes = {}
for i = 1, 2 do
	bandes[i] = cadre(toile, { Name = "Bande" .. i, AnchorPoint = Vector2.new(0.5, i - 1), Position = UDim2.fromScale(0.5, i - 1), Size = U(1.6, 0, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.1, ZIndex = -5, Visible = false })
end
local ferme = 0
function I.cinema(k, dt)
	ferme += (k - ferme) * math.min(1, dt * 9)
	for _, x in bandes do
		x.Visible = ferme > 0.02
		x.Size = U(1.6, 0, 0, 44 * ferme)
	end
end
function I.puissance(f, mot)
	jauge.Visible = f ~= nil
	if mot and jaugeMot.Text ~= mot then
		jaugeMot.Text = mot
	end
	plein.Size = UDim2.fromScale(f or 0, 1)
end

------------------------------------------------ petits boutons du haut
local function petit(nom, icone, position)
	local b = creer("ImageButton", { Name = nom, Position = position, Size = O(38, 38), BackgroundColor3 = Style.Nuit, BackgroundTransparency = 0.2, BorderSizePixel = 0, Image = "" }, toile)
	Style.arrondir(b, 6)
	Style.icone(b, icone, { Size = UDim2.fromScale(0.62, 0.62) })
	return b
end
I.menu, I.camera = petit("OuvrirMenu", "Maillot", O(112, 10)), petit("Vue", "Camera", O(154, 10))
I.etiquette(I.menu, "Menu", { Position = UDim2.fromScale(0.5, 1.08), Size = O(30, 14) })
I.etiquette(I.camera, "Vue", { Position = UDim2.fromScale(0.5, 1.08), Size = O(30, 14) })
-- Les vues de caméra : une rangée qui se referme seule
local vues = cadre(toile, { Name = "Vues", Position = O(112, 54), Size = O(438, 30), BackgroundTransparency = 1, Visible = false, ZIndex = 12 })
local vuesB, nVues, choixVue = {}, 0, nil
function I.vues(liste, n, f)
	choixVue = f or choixVue
	for i, nom in liste do
		if not vuesB[i] then
			local b, m = Style.bouton(vues, { Name = "Vue" .. i, Position = O((i - 1) * 73, 0), Size = O(69, 30), ZIndex = 12 }, T(nom), 13, Style.Nuit, Style.Blanc)
			m.ZIndex = 13
			vuesB[i] = { b = b, m = m }
			b.Activated:Connect(function()
				Style.jouer("Clic", 0.4)
				choixVue(i)
			end)
		end
		vuesB[i].b.BackgroundColor3, vuesB[i].m.TextColor3 = if i == n then Style.Vif else Style.Nuit, if i == n then Style.Nuit else Style.Blanc
	end
	vues.Visible = true
	nVues += 1
	local moment = nVues
	task.delay(3, function()
		if moment == nVues then
			vues.Visible = false
		end
	end)
end
local bourse = cadre(toile, { Name = "Bourse", AnchorPoint = Vector2.new(1, 0), Position = U(1, -14, 0, 10), Size = O(98, 30), BackgroundTransparency = 0.2 })
Style.arrondir(bourse, 6)
Style.icone(bourse, "Piece", { Position = U(0, 17, 0.5, 0), Size = O(22, 22), ImageColor3 = Style.Or })
I.pieces = texte(bourse, { Name = "Nombre", Position = O(32, 0), Size = U(1, -40, 1, 0), FontFace = Style.Titre, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Right })

------------------------------------------------ annonces
-- Bandeau télé : barre qui se déplie, puis se replie
local bandeau = cadre(gui, { Name = "Bandeau", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.27), Size = O(0, 58), BackgroundColor3 = Style.Nuit, BackgroundTransparency = 0.08, ClipsDescendants = true, Visible = false, ZIndex = 10 })
Style.arrondir(bandeau, 5)
local filet = cadre(bandeau, { Name = "Filet", Size = U(0, 7, 1, 0), ZIndex = 11 })
local grand = texte(bandeau, { Name = "Grand", AnchorPoint = Vector2.new(0.5, 0), Position = U(0.5, 0, 0, 4), Size = O(480, 34), FontFace = Style.Titre, TextSize = 30, ZIndex = 11 })
local menu = texte(bandeau, { Name = "Petit", AnchorPoint = Vector2.new(0.5, 0), Position = U(0.5, 0, 0, 35), Size = O(480, 18), TextSize = 13, TextColor3 = Style.Gris, ZIndex = 11 })
local numero = 0
function I.annoncer(titre, sous, couleur, duree)
	numero += 1
	local n = numero
	grand.Text, menu.Text, filet.BackgroundColor3 = titre, sous or "", couleur or Style.Vif
	local h = if sous then 58 else 42
	bandeau.Visible, bandeau.Size = true, O(40, h)
	Style.animer(bandeau, 0.28, { Size = O(math.clamp(math.max(#titre * 19, #(sous or "") * 8.5) + 60, 230, 520), h) }, Enum.EasingStyle.Back)
	task.delay(duree or 2, function()
		if n == numero then
			Style.animer(bandeau, 0.2, { Size = O(0, h) })
			task.wait(0.22)
			if n == numero then
				bandeau.Visible = false
			end
		end
	end)
end
-- Carton : le rectangle tombe, puis le nom du fautif
local fcarton = cadre(gui, { Name = "Carton", AnchorPoint = Vector2.new(0.5, 1), Position = U(0.5, 0, 1, 150), Size = O(420, 84), BackgroundColor3 = Style.Nuit, BackgroundTransparency = 0.05, ZIndex = 12, Visible = false })
Style.arrondir(fcarton, 6)
local rectangle = cadre(fcarton, { Name = "Rectangle", AnchorPoint = Vector2.new(0.5, 0.5), Position = O(50, 42), Size = O(42, 60), Rotation = 12, ZIndex = 14 })
Style.arrondir(rectangle, 5)
local premier = cadre(fcarton, { Name = "Premier", AnchorPoint = Vector2.new(0.5, 0.5), Position = O(38, 42), Size = O(42, 60), Rotation = -6, BackgroundColor3 = Style.Or, ZIndex = 13 })
Style.arrondir(premier, 5)
local cartonMot = texte(fcarton, { Name = "Mot", Position = O(96, 8), Size = O(250, 34), FontFace = Style.Titre, TextSize = 28, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 14 })
local cartonNom = texte(fcarton, { Name = "Nom", Position = O(96, 42), Size = O(250, 28), TextSize = 14, TextWrapped = true, TextColor3 = Style.Gris, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 14 })
local cartonBlason = Style.blason(fcarton, { AnchorPoint = Vector2.new(1, 0.5), Position = U(1, -14, 0.5, 0), Size = O(58, 58), ZIndex = 14 })
function I.carton(f, d)
	local rouge = f.c == "Rouge"
	rectangle.BackgroundColor3, premier.Visible = if rouge then Color3.fromRGB(222, 28, 40) else Color3.fromRGB(250, 208, 20), f.deux == true
	cartonMot.Text = T(if f.deux then "DEUXIÈME JAUNE" elseif rouge then "CARTON ROUGE" else "CARTON JAUNE")
	cartonNom.Text = f.nom .. (if rouge then " · " .. T("exclu") .. (if f.dehors then " " .. f.dehors .. " s" else "") else "")
	Style.mettreBlason(cartonBlason, Style.club(workspace:GetAttribute("Club" .. f.eq)).id)
	fcarton.Visible, fcarton.Position, rectangle.Rotation = true, U(0.5, 0, 1, 150), -50
	Style.animer(fcarton, 0.35, { Position = U(0.5, 0, 1, -30) }, Enum.EasingStyle.Back)
	Style.animer(rectangle, 0.6, { Rotation = 12 }, Enum.EasingStyle.Back)
	task.delay(d, function()
		Style.animer(fcarton, 0.3, { Position = U(0.5, 0, 1, 150) })
		task.wait(0.32)
		fcarton.Visible = false
	end)
end
-- Mot bref au-dessus des boutons : dribble réussi, défi rempli
local bref = texte(gui, { Name = "Bref", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.7), Size = O(420, 34), FontFace = Style.Titre, TextSize = 26, TextColor3 = Style.Or, TextTransparency = 1, TextStrokeTransparency = 1, ZIndex = 11 })
function I.bref(mot, couleur)
	bref.Text, bref.TextColor3, bref.TextTransparency, bref.Position = mot, couleur or Style.Or, 0, UDim2.fromScale(0.5, 0.7)
	Style.animer(bref, 1.5, { Position = UDim2.fromScale(0.5, 0.64), TextTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
end
-- Grand écran de but, aux couleurs du club
local but = cadre(gui, { Name = "But", AnchorPoint = Vector2.new(0.5, 1), Position = U(0.5, 0, 1, 170), Size = O(520, 104), BackgroundColor3 = Style.Nuit, ZIndex = 12, Visible = false })
Style.arrondir(but, 6)
local butCouleur = cadre(but, { Name = "Couleur", Size = U(0, 122, 1, 0), ZIndex = 13 })
Style.arrondir(butCouleur, 6)
local butBlason = Style.blason(butCouleur, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(92, 92), ZIndex = 14 })
local butMot = texte(but, { Name = "Mot", Position = O(140, 4), Size = O(240, 50), FontFace = Style.Titre, TextSize = 46, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Style.Vif, ZIndex = 14 })
local butNom = texte(but, { Name = "Nom", Position = O(140, 50), Size = O(260, 26), FontFace = Style.Titre, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 14 })
local butPasse = texte(but, { Name = "Passeur", Position = O(140, 76), Size = O(260, 18), TextSize = 12, TextColor3 = Style.Gris, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 14 })
local butScore = texte(but, { Name = "Score", AnchorPoint = Vector2.new(1, 0), Position = U(1, -18, 0, 0), Size = O(120, 104), FontFace = Style.Titre, TextSize = 50, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 14 })
function I.but(b, duree)
	local c = Style.club(workspace:GetAttribute("Club" .. b.eq))
	butCouleur.BackgroundColor3 = c.c1
	Style.mettreBlason(butBlason, c.id)
	butMot.Text, butNom.Text = T("BUT !"), if b.nom then Style.majuscules(b.nom) else T("CONTRE SON CAMP")
	butPasse.Text = if b.passe then T("PASSE DÉCISIVE") .. " : " .. b.passe else c.nom
	butScore.Text = (workspace:GetAttribute("Score1") or 0) .. "-" .. (workspace:GetAttribute("Score2") or 0)
	but.Visible, but.Position = true, U(0.5, 0, 1, 170)
	Style.animer(but, 0.45, { Position = U(0.5, 0, 1, -34) }, Enum.EasingStyle.Back)
	task.delay(duree, function()
		Style.animer(but, 0.3, { Position = U(0.5, 0, 1, 170) })
		task.wait(0.32)
		but.Visible = false
	end)
end
local coin = texte(gui, { Name = "Ralenti", Position = O(24, 20), Size = O(120, 30), BackgroundTransparency = 0, BackgroundColor3 = Style.Rouge, FontFace = Style.Titre, TextSize = 18, Text = T("RALENTI"), Visible = false, ZIndex = 12 })
Style.arrondir(coin, 4)
I.coin = coin
local rideau = cadre(gui, { Name = "Rideau", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Style.Nuit, BackgroundTransparency = 1, ZIndex = 20, Active = false })
-- Fondu rapide au changement de plan
function I.fondu()
	rideau.BackgroundTransparency = 0
	Style.animer(rideau, 0.45, { BackgroundTransparency = 1 })
end
-- Volet télé : deux bandes aux couleurs du club traversent l'écran, l'écusson au centre. Rend la main quand tout est caché.
local volet = cadre(gui, { Name = "Volet", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 25, Visible = false, ClipsDescendants = true })
local bandes = {}
for i = 1, 3 do
	bandes[i] = cadre(volet, { Name = "Bande" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(1.5, 1.7), Rotation = 14, ZIndex = 25 + i })
end
local voletBlason = Style.blason(volet, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.34, 0.34), ZIndex = 30 })
creer("UIAspectRatioConstraint", { AspectRatio = 1 }, voletBlason)
local nVolet = 0
function I.volet(eq)
	nVolet += 1
	local n = nVolet
	local c1, c2 = Style.couleurs(eq or 1)
	bandes[1].BackgroundColor3, bandes[2].BackgroundColor3, bandes[3].BackgroundColor3 = c2, c1, Style.Nuit
	Style.mettreBlason(voletBlason, Style.club(workspace:GetAttribute("Club" .. (eq or 1))).id)
	volet.Visible = true
	voletBlason.Size = UDim2.fromScale(0, 0)
	for i, x in bandes do
		x.Position = UDim2.fromScale(-1.2, 0.5)
		task.delay((i - 1) * 0.07, Style.animer, x, 0.3, { Position = UDim2.fromScale(0.5, 0.5) })
	end
	Style.animer(voletBlason, 0.42, { Size = UDim2.fromScale(0.34, 0.34) }, Enum.EasingStyle.Back)
	task.wait(0.46)
	task.delay(0.22, function()
		if n ~= nVolet then
			return
		end
		Style.animer(voletBlason, 0.18, { Size = UDim2.fromScale(0, 0) })
		for i, x in bandes do
			task.delay((3 - i) * 0.07, Style.animer, x, 0.32, { Position = UDim2.fromScale(2.2, 0.5) })
		end
		task.wait(0.5)
		if n == nVolet then
			volet.Visible = false
		end
	end)
end
-- Passer une scène
I.passer = Style.bouton(gui, { Name = "Passer", AnchorPoint = Vector2.new(0.5, 1), Position = U(0.5, 0, 1, -14), Size = O(150, 32), Visible = false, ZIndex = 13 }, T("PASSER") .. "  »", 15, Style.Nuit, Style.Blanc)
T.quand(function()
	I.passer.Mot.Text = T("PASSER") .. "  »"
end)
I.passer.BackgroundTransparency, I.passer.Mot.ZIndex = 0.25, 14
Style.contour(I.passer, Style.Blanc, 1, 0.5)
-- Pièces gagnées : « +60 » qui monte
function I.gain(n)
	local t = texte(gui, { Name = "Gain", AnchorPoint = Vector2.new(1, 0), Position = U(1, -20, 0, 62), Size = O(120, 28), FontFace = Style.Titre, TextSize = 26, TextColor3 = Style.Or, TextXAlignment = Enum.TextXAlignment.Right, Text = "+" .. n, ZIndex = 11 })
	Style.animer(t, 1.3, { Position = U(1, -20, 0, 34), TextTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(1.35, function()
		t:Destroy()
	end)
end

------------------------------------------------ fiche avant-match et bilan
local affiche = cadre(gui, { Name = "Affiche", AnchorPoint = Vector2.new(0.5, 1), Position = U(0.5, 0, 1, -58), Size = O(560, 112), BackgroundTransparency = 1, Visible = false, ZIndex = 9 })
local cotes = {}
for eq = 1, 2 do
	local g = eq == 1
	local c = cadre(affiche, { Name = "Cote" .. eq, Position = UDim2.fromScale(if g then 0 else 0.5, 0), Size = UDim2.fromScale(0.5, 1), ZIndex = 9 })
	Style.arrondir(c, 6)
	local bl = Style.blason(c, { Position = if g then O(14, 8) else U(1, -110, 0, 8), Size = O(96, 96), ZIndex = 10 })
	local n = texte(c, { Name = "Club", Position = if g then O(118, 26) else O(34, 26), Size = O(130, 60), TextWrapped = true, FontFace = Style.Titre, TextSize = 26, TextXAlignment = if g then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right, ZIndex = 10 })
	cotes[eq] = { c = c, b = bl, n = n }
end
local vs = texte(affiche, { Name = "Contre", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(48, 48), BackgroundTransparency = 0, BackgroundColor3 = Style.Vif, TextColor3 = Style.Nuit, FontFace = Style.Titre, TextSize = 24, Text = "VS", ZIndex = 11 })
Style.arrondir(vs, "rond")
local enjeu = texte(affiche, { Name = "Enjeu", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0), Size = O(420, 28), BackgroundTransparency = 0, BackgroundColor3 = Style.Nuit, FontFace = Style.Titre, TextSize = 17, TextColor3 = Style.Or, ZIndex = 9 })
function I.affiche(oui)
	affiche.Visible = oui
	if oui then
		local c = string.split(workspace:GetAttribute("Competition") or "", "|")
		enjeu.Visible = #c == 2
		if #c == 2 then
			local j = string.match(c[2], "^JOURNÉE (%d+)$")
			enjeu.Text = T(c[1]) .. "   ·   " .. (if j then T("JOURNÉE") .. " " .. j else T(c[2]))
		end
		for eq = 1, 2 do
			local c = Style.club(workspace:GetAttribute("Club" .. eq))
			cotes[eq].c.BackgroundColor3, cotes[eq].n.Text, cotes[eq].n.TextColor3 = c.c1, c.nom, Style.encre(c.c1)
			Style.mettreBlason(cotes[eq].b, c.id)
		end
	end
end
local bilan = cadre(gui, { Name = "Bilan", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = O(620, 342), BackgroundTransparency = 0.06, Visible = false, ZIndex = 9 })
Style.arrondir(bilan, 8)
local bilanTitre = texte(bilan, { Name = "Titre", Position = O(20, 6), Size = O(300, 44), FontFace = Style.Titre, TextSize = 34, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 10 })
local bilanHomme = texte(bilan, { Name = "Homme", AnchorPoint = Vector2.new(1, 0), Position = U(1, -20, 0, 8), Size = O(280, 40), TextSize = 14, TextColor3 = Style.Or, FontFace = Style.Gras, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 10 })
local lignes = {}
for eq = 1, 2 do
	local col = cadre(bilan, { Name = "Equipe" .. eq, Position = U(if eq == 1 then 0 else 0.5, if eq == 1 then 14 else 5, 0, 56), Size = U(0.5, -19, 0, 254), BackgroundTransparency = 1, ZIndex = 10 })
	local tete = cadre(col, { Name = "Tete", Size = U(1, 0, 0, 30), ZIndex = 10 })
	Style.arrondir(tete, 4)
	local bl = Style.blason(tete, { Position = O(4, 1), Size = O(28, 28), ZIndex = 11 })
	local nom = texte(tete, { Name = "Nom", Position = O(38, 0), Size = U(1, -90, 1, 0), FontFace = Style.Titre, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 11 })
	local pts = texte(tete, { Name = "Points", AnchorPoint = Vector2.new(1, 0), Position = U(1, -10, 0, 0), Size = O(40, 30), FontFace = Style.Titre, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 11 })
	lignes[eq] = { tete = tete, blason = bl, nom = nom, pts = pts, l = {} }
	for i = 1, Config.Joueurs do
		local l = cadre(col, { Name = "L" .. i, Position = O(0, 32 + (i - 1) * 20), Size = U(1, 0, 0, 18.5), BackgroundColor3 = Style.Bleu, BackgroundTransparency = 0.25, ZIndex = 10 })
		Style.arrondir(l, 3)
		lignes[eq].l[i] = {
			fond = l,
			poste = texte(l, { Position = O(6, 0), Size = U(0, 30, 1, 0), FontFace = Style.Titre, TextSize = 12, TextColor3 = Style.Cyan, ZIndex = 11 }),
			nom = texte(l, { Name = "Nom", Position = O(38, 0), Size = U(1, -160, 1, 0), TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 11 }),
			detail = texte(l, { Name = "Detail", AnchorPoint = Vector2.new(1, 0), Position = U(1, -44, 0, 0), Size = U(0, 90, 1, 0), TextSize = 11, TextColor3 = Style.Gris, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 11 }),
			note = texte(l, { Name = "Note", AnchorPoint = Vector2.new(1, 0.5), Position = U(1, -5, 0.5, 0), Size = O(32, 15), BackgroundTransparency = 0, TextColor3 = Style.Nuit, FontFace = Style.Titre, TextSize = 12, ZIndex = 11 }),
		}
		Style.arrondir(lignes[eq].l[i].note, 3)
	end
end
texte(bilan, { Name = "Suite", AnchorPoint = Vector2.new(0.5, 1), Position = U(0.5, 0, 1, -6), Size = O(400, 20), TextSize = 12, TextColor3 = Style.Gris, Text = T("Prochain match dans un instant"), ZIndex = 10 })
function I.bilan(f, monEq)
	bilan.Visible = f ~= nil
	if not f then
		return
	end
	local a, z = f.scores[1], f.scores[2]
	if monEq == 1 or monEq == 2 then
		local g = f.scores[monEq] - f.scores[3 - monEq]
		bilanTitre.Text = T(if g > 0 then "VICTOIRE" elseif g < 0 then "DÉFAITE" else "MATCH NUL")
		bilanTitre.TextColor3 = if g > 0 then Style.Vif elseif g < 0 then Style.Rouge else Style.Blanc
	else
		bilanTitre.Text, bilanTitre.TextColor3 = a .. " - " .. z, Style.Blanc
	end
	bilanHomme.Text = T("HOMME DU MATCH") .. "\n" .. Style.majuscules(f.homme or "")
	for eq = 1, 2 do
		local c = Style.club(workspace:GetAttribute("Club" .. eq))
		local x = lignes[eq]
		x.tete.BackgroundColor3, x.nom.Text, x.nom.TextColor3, x.pts.Text, x.pts.TextColor3 = c.c1, c.nom, Style.encre(c.c1), tostring(f.scores[eq]), Style.encre(c.c1)
		Style.mettreBlason(x.blason, c.id)
		for i = 1, Config.Joueurs do
			local d, l = f.tableau[(eq - 1) * Config.Joueurs + i], x.l[i]
			l.poste.Text, l.nom.Text = d.poste, d.nom
			local t = {}
			if d.b > 0 then
				table.insert(t, d.b .. " B")
			end
			if d.p > 0 then
				table.insert(t, d.p .. " P")
			end
			if d.a > 0 then
				table.insert(t, d.a .. " A")
			end
			l.detail.Text, l.note.Text = table.concat(t, "  "), string.format("%.1f", d.note)
			l.note.BackgroundColor3 = if d.note >= 8 then Style.Vif elseif d.note >= 6.5 then Style.Or else Style.Gris
			l.fond.BackgroundColor3 = if d.nom == moi.DisplayName then Style.Acier else Style.Bleu
		end
	end
end
local recap = require(script.Parent:WaitForChild("Recap"))(gui)
I.recap = recap.montrer
-- Les panneaux du milieu grandissent aussi
for _, f in { bandeau, but, affiche, bilan, coin, recap.cadre } do
	creer("UIScale", { Name = "Echelle" }, f)
end
function I.ajusterPanneaux(k)
	for _, f in { bandeau, but, affiche, bilan, coin, recap.cadre } do
		f.Echelle.Scale = k
	end
end
return I
