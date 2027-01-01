-- Menu d'avant-match : ligue, club, poste ; entraînement, boutique, progression, aide.
-- Dessiné pour 844 de large ; la hauteur suit l'écran (téléphone, tablette, ordinateur).
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Clubs = require(Shared:WaitForChild("Clubs"))
local Stades = require(Shared:WaitForChild("Stades"))
local Corps = require(Shared:WaitForChild("Corps"))
local Dribbles = require(Shared:WaitForChild("Dribbles"))
local Gestes = require(script.Parent:WaitForChild("Gestes"))
local Images = require(Shared:WaitForChild("Images"))
local Profil = require(Shared:WaitForChild("Profil"))
local Allure = require(script.Parent:WaitForChild("Allure"))
local Lots = require(script.Parent:WaitForChild("Lots"))
local Niveaux = require(Shared:WaitForChild("Niveaux"))
local T = require(Shared:WaitForChild("Textes"))
local Style = require(script.Parent:WaitForChild("Style"))
local Reglages = require(script.Parent:WaitForChild("Reglages"))
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local moi = Players.LocalPlayer
local Action = game:GetService("ReplicatedStorage"):WaitForChild("Action")
local creer, cadre, texte = Style.creer, Style.cadre, Style.texte
local U, O, V = UDim2.new, UDim2.fromOffset, Vector3.new
local G, D = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local Menu = {}
local gui = creer("ScreenGui", { Name = "Menu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 8, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, moi:WaitForChild("PlayerGui"))
Menu.gui = gui
local fond = cadre(gui, { Name = "Fond", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Style.Nuit, Active = true })
creer("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.08), NumberSequenceKeypoint.new(0.45, 0.28), NumberSequenceKeypoint.new(1, 0.12) }) }, fond)
local ombre = cadre(gui, { Name = "Ombre", Size = UDim2.fromScale(0.62, 1), BackgroundColor3 = Style.Nuit }) -- l'accueil : la scène reste en clair à droite
creer("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(0.5, 0.42), NumberSequenceKeypoint.new(1, 1) }) }, ombre)
local voile = cadre(gui, { Name = "Voile", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1 })
local barre = cadre(gui, { Name = "Barre", Size = U(1, 0, 0, 46), BackgroundTransparency = 0.1 })
cadre(gui, { Name = "Lisere", Size = U(1, 0, 0, 1), BackgroundColor3 = Style.Blanc, BackgroundTransparency = 0.86 })
local toile = cadre(gui, { Name = "Toile", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(844, 390), BackgroundTransparency = 1 })
local ech = creer("UIScale", {}, toile)
function Menu.vue() end
function Menu.ajuster(vue)
	local k = math.min(vue.X / 844, vue.Y / 390)
	ech.Scale = k
	Menu.vue(vue)
	toile.Size = O(844, math.clamp(vue.Y / k, 390, 640))
	local haut = (vue.Y - toile.Size.Y.Offset * k) / 2
	barre.Size = U(1, 0, 0, haut + 46 * k)
	gui.Lisere.Position = U(0, 0, 0, haut + 46 * k)
end
local function clic(b, f)
	b.Activated:Connect(function()
		Style.jouer("Clic", 0.4)
		f()
	end)
end

------------------------------------------------ barre du haut
texte(toile, { Name = "Titre1", Position = O(112, 0), Size = O(60, 46), FontFace = Style.Titre, TextSize = 21, TextXAlignment = G, Text = "NOVA" })
texte(toile, { Name = "Titre2", Position = O(157, 0), Size = O(80, 46), FontFace = Style.Titre, TextSize = 21, TextXAlignment = G, TextColor3 = Style.Vif, Text = "FOOTBALL" })
local pages, onglets = {}, {}
local actuelle = "ACCUEIL"
local pageDe = cadre(toile, { Name = "Pages", Position = O(14, 56), Size = U(1, -28, 1, -68), BackgroundTransparency = 1 })
local x0 = 227
for _, x in { { "MATCH", 48 }, { "CARRIÈRE", 66 }, { "STADES", 52 }, { "ENTRAÎNEMENT", 90 }, { "BOUTIQUE", 64 }, { "DÉFIS", 42 }, { "PROGRESSER", 78 }, { "AIDE", 34 } } do
	pages[x[1]] = cadre(pageDe, { Name = x[1], Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
	local b = creer("TextButton", { Name = "Onglet" .. x[1], Position = O(x0, 0), Size = O(x[2], 46), BackgroundTransparency = 1, BorderSizePixel = 0, Text = "" }, toile)
	local t = texte(b, { Name = "Mot", Size = UDim2.fromScale(1, 1), FontFace = Style.Titre, TextSize = 15, Text = T(x[1]) })
	local s = cadre(b, { Name = "Trait", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = U(1, -14, 0, 3), BackgroundColor3 = Style.Vif, Visible = false })
	onglets[x[1]] = { t = t, s = s }
	x0 += x[2]
	b.Activated:Connect(function()
		Style.jouer("Onglet", 0.5)
		Menu.aller(x[1])
	end)
end
-- Chaque onglet prend la place de son mot : les langues n'ont pas la même longueur
local function placerOnglets()
	local l, total = {}, 0
	for _, n in { "MATCH", "CARRIÈRE", "STADES", "ENTRAÎNEMENT", "BOUTIQUE", "DÉFIS", "PROGRESSER", "AIDE" } do
		local long = (utf8.len(T(n)) or #T(n)) + 1.9
		table.insert(l, { onglets[n], long })
		total += long
	end
	local x, pas = 227, 461 / total
	for _, o in l do
		local b = o[1].t.Parent
		b.Position, b.Size, o[1].t.TextSize = O(x, 0), O(o[2] * pas, 46), math.min(15, math.floor(pas * 2.35 * 2) / 2)
		x += o[2] * pas
	end
end
placerOnglets()
T.quand(placerOnglets)
do -- le logo ramène à l'accueil
	pages["ACCUEIL"] = cadre(pageDe, { Name = "ACCUEIL", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
	local b = creer("TextButton", { Name = "OngletACCUEIL", Position = O(104, 0), Size = O(120, 46), BackgroundTransparency = 1, BorderSizePixel = 0, Text = "" }, toile)
	local s = cadre(b, { Name = "Trait", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = U(1, -14, 0, 3), BackgroundColor3 = Style.Vif, Visible = false })
	onglets["ACCUEIL"] = { t = toile.Titre1, s = s, fixe = true }
	b.Activated:Connect(function()
		Style.jouer("Onglet", 0.5)
		Menu.aller("ACCUEIL")
	end)
end
do -- l'engrenage ouvre les réglages
	pages["RÉGLAGES"] = cadre(pageDe, { Name = "RÉGLAGES", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
	local b = creer("ImageButton", { Name = "OngletRÉGLAGES", Position = O(690, 4), Size = O(38, 38), BackgroundTransparency = 1, Image = "" }, toile)
	Style.engrenage(b, { Size = UDim2.fromScale(0.68, 0.68) })
	local s = cadre(b, { Name = "Trait", AnchorPoint = Vector2.new(0.5, 1), Position = U(0.5, 0, 1, 4), Size = U(1, -8, 0, 3), BackgroundColor3 = Style.Vif, Visible = false })
	onglets["RÉGLAGES"] = { t = creer("TextLabel", { Visible = false }, nil), s = s }
	clic(b, function()
		Menu.aller("RÉGLAGES")
	end)
end
local bourse = cadre(toile, { Name = "Bourse", Position = O(732, 9), Size = O(98, 28), BackgroundColor3 = Style.Bleu })
Style.arrondir(bourse)
Style.icone(bourse, "Piece", { Position = U(0, 16, 0.5, 0), Size = O(20, 20), ImageColor3 = Style.Or })
local pieces = texte(bourse, { Name = "Nombre", Position = O(30, 0), Size = U(1, -38, 1, 0), FontFace = Style.Titre, TextSize = 18, TextXAlignment = D, TextColor3 = Style.Or })
function Menu.stades()
	return false
end
function Menu.aller(nom)
	if Menu.creation then
		nom = "JOUEUR" -- on finit d'abord son joueur
	end
	if nom ~= actuelle and pages[nom] then -- la page glisse en place
		pages[nom].Position = O(22, 0)
		Style.animer(pages[nom], 0.22, { Position = O(0, 0) })
	end
	actuelle = nom
	for n, p in pages do
		p.Visible = n == nom
		onglets[n].t.TextColor3, onglets[n].s.Visible = if n == nom or onglets[n].fixe then Style.Blanc else Style.Gris, n == nom
	end
end

------------------------------------------------ vues 3D
local function vue3D(parent, props, fov)
	local p = { BackgroundTransparency = 1, Ambient = Color3.fromRGB(150, 156, 170), LightColor = Color3.fromRGB(255, 250, 240), LightDirection = V(-0.5, -0.7, -0.9) }
	for c, v in props do
		p[c] = v
	end
	local v = creer("ViewportFrame", p, parent)
	local c = creer("Camera", { FieldOfView = fov or 30 }, v)
	v.CurrentCamera = c
	return v, c
end
local tenue = { kit = "", tete = moi.UserId % Corps.Tetes, crampon = "Origine" }

------------------------------------------------ MATCH : panneau du joueur, à droite
local P = pages["MATCH"]
local fiche = cadre(P, { Name = "Fiche", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = U(0, 206, 1, 0), BackgroundColor3 = Style.Bleu, ClipsDescendants = true })
Style.arrondir(fiche)
local halo = cadre(fiche, { Name = "Halo", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Style.Blanc })
local haloDegrade = creer("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.75, 1), NumberSequenceKeypoint.new(1, 1) }) }, halo)
local filigrane = Style.blason(fiche, { Name = "Filigrane", AnchorPoint = Vector2.new(0.5, 0), Position = U(0.5, 0, 0, 52), Size = O(180, 180), ImageTransparency = 0.82 })
local scene, sceneCam = vue3D(fiche, { Name = "Joueur3D", Position = O(0, 22), Size = U(1, 0, 1, -92) }, 26)
sceneCam.CFrame = CFrame.lookAt(V(0, 3.4, -13.6), V(0, 3.05, 0))
local mannequin
local ficheBlason = Style.blason(fiche, { Position = O(8, 8), Size = O(40, 40) })
local ficheNom = texte(fiche, { Name = "Club", Position = O(54, 6), Size = U(1, -62, 0, 26), FontFace = Style.Titre, TextSize = 19, TextXAlignment = G, TextTruncate = Enum.TextTruncate.AtEnd })
local ficheLigue = texte(fiche, { Name = "Ligue", Position = O(54, 29), Size = U(1, -62, 0, 16), TextSize = 10, TextColor3 = Style.Gris, TextXAlignment = G })
local note = texte(fiche, { Name = "Note", AnchorPoint = Vector2.new(1, 1), Position = U(1, -10, 1, -84), Size = O(50, 34), FontFace = Style.Titre, TextSize = 32, TextXAlignment = D })
local noteMot = texte(fiche, { Name = "NoteMot", AnchorPoint = Vector2.new(1, 1), Position = U(1, -10, 1, -72), Size = O(70, 12), TextSize = 9, TextColor3 = Style.Gris, TextXAlignment = D, Text = T("NOTE") })
local valider, validerMot = Style.bouton(fiche, { Name = "Go", AnchorPoint = Vector2.new(0, 1), Position = U(0, 10, 1, -10), Size = U(1, -20, 0, 52) }, "", 21, Style.Vif)

------------------------------------------------ MATCH, étape 1 : la ligue puis le club
local choix = cadre(P, { Name = "Choix", Size = U(1, -216, 1, 0), BackgroundTransparency = 1 })
local ligues = cadre(choix, { Name = "Ligues", Size = U(0, 148, 1, 0), BackgroundTransparency = 1 })
local grille = creer("ScrollingFrame", { Name = "Clubs", Position = O(158, 0), Size = U(1, -158, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = Style.Gris, ScrollingDirection = Enum.ScrollingDirection.Y }, choix)
local ligueVue, clubVu = Clubs.Ligues[1], Clubs.Tous[1]
local liguesB, cartes = {}, {}
local COL, LC, HC = 5, 85, 98
for i, l in Clubs.Ligues do
	local b = creer("TextButton", { Name = l.id, Position = UDim2.fromScale(0, (i - 1) / #Clubs.Ligues), Size = U(1, 0, 1 / #Clubs.Ligues, -4), BackgroundColor3 = Style.Bleu, BorderSizePixel = 0, Text = "" }, ligues)
	Style.arrondir(b)
	local trait = cadre(b, { Name = "Trait", Size = U(0, 3, 1, 0), BackgroundColor3 = Style.Vif, Visible = false })
	local m = texte(b, { Name = "Mot", Position = O(12, 0), Size = U(1, -44, 1, 0), FontFace = Style.Titre, TextSize = 15, TextXAlignment = G, Text = T(l.nom) })
	texte(b, { Name = "Nombre", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = U(0, 30, 1, 0), TextSize = 10, TextColor3 = Style.Gris, Text = tostring(#l.clubs) })
	liguesB[i] = { b = b, m = m, trait = trait, l = l }
end
for i = 1, 20 do
	local b = creer("TextButton", { Name = "Club" .. i, Position = O((i - 1) % COL * (LC + 5), (i - 1) // COL * (HC + 5)), Size = O(LC, HC), BackgroundColor3 = Style.Bleu, BorderSizePixel = 0, Text = "" }, grille)
	Style.arrondir(b)
	local bord = Style.contour(b, Style.Vif, 2)
	local e = Style.blason(b, { AnchorPoint = Vector2.new(0.5, 0), Position = U(0.5, 0, 0, 8), Size = O(58, 58) })
	local m = texte(b, { Name = "Mot", Position = O(3, 67), Size = U(1, -6, 0, 28), FontFace = Style.Titre, TextSize = 12, TextWrapped = true })
	cartes[i] = { b = b, bord = bord, e = e, m = m }
end
local function montrerClub()
	Style.mettreBlason(ficheBlason, clubVu.id)
	Style.mettreBlason(filigrane, clubVu.id)
	ficheNom.Text, ficheLigue.Text = clubVu.nom, T(clubVu.ligue.nom)
	haloDegrade.Color = ColorSequence.new(clubVu.c1)
	tenue.kit, tenue.crampon = clubVu.id, moi:GetAttribute("Crampons") or "Origine"
	tenue.tete = moi.UserId % Corps.Tetes
	Profil.tenue(Profil.lire(moi:GetAttribute("Profil")) or Profil.Defaut, tenue)
	local forme = tenue.haut .. " " .. tenue.large .. tenue.maillot .. tenue.chaussettes
	if mannequin and mannequin:GetAttribute("Forme") ~= forme then -- il a changé de corpulence ou de tenue
		mannequin:Destroy()
		mannequin = nil
	end
	if not mannequin then
		mannequin = Corps.mannequin(tenue)
		if mannequin then
			mannequin:SetAttribute("Forme", forme)
			mannequin.Parent = scene
		end
	else
		Corps.rhabiller(mannequin, tenue)
	end
end
local function montrerLigue()
	for _, x in liguesB do
		local ici = x.l == ligueVue
		x.b.BackgroundColor3, x.trait.Visible, x.m.TextColor3 = if ici then Style.Acier else Style.Bleu, ici, if ici then Style.Blanc else Style.Gris
	end
	for i, x in cartes do
		local c = ligueVue.clubs[i]
		x.b.Visible = c ~= nil
		if c then
			Style.mettreBlason(x.e, c.id)
			x.m.Text = c.nom
			x.bord.Enabled = c == clubVu
			x.b.BackgroundColor3 = if c == clubVu then Style.Acier else Style.Bleu
		end
	end
	grille.CanvasSize = O(0, math.ceil(#ligueVue.clubs / COL) * (HC + 5))
end
for _, x in liguesB do
	clic(x.b, function()
		ligueVue = x.l
		grille.CanvasPosition = Vector2.zero
		montrerLigue()
	end)
end

------------------------------------------------ MATCH, étape 2 : le poste
local compo = cadre(P, { Name = "Compo", Size = U(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false })
local retour = Style.bouton(compo, { Name = "Retour", Size = O(132, 34) }, "‹  " .. T("CHANGER DE CLUB"), 14, Style.Bleu, Style.Blanc)
local camps = {}
local campVu = 1
for eq = 1, 2 do
	local b = creer("TextButton", { Name = "Camp" .. eq, Position = O(140 + (eq - 1) * 232, 0), Size = O(228, 34), BackgroundColor3 = Style.Bleu, BorderSizePixel = 0, Text = "" }, compo)
	Style.arrondir(b)
	camps[eq] = {
		b = b,
		trait = cadre(b, { Name = "Trait", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = U(1, 0, 0, 3), BackgroundColor3 = Style.Vif }),
		e = Style.blason(b, { Position = O(4, 3), Size = O(28, 28) }),
		n = texte(b, { Name = "Club" .. eq, Position = O(38, 0), Size = U(1, -92, 1, 0), FontFace = Style.Titre, TextSize = 15, TextXAlignment = G, TextTruncate = Enum.TextTruncate.AtEnd }),
		q = texte(b, { Name = "Nombre", AnchorPoint = Vector2.new(1, 0), Position = U(1, -8, 0, 0), Size = U(0, 46, 1, 0), TextSize = 10, TextColor3 = Style.Gris, TextXAlignment = D }),
	}
end
local seulMot = texte(compo, { Name = "Seul", AnchorPoint = Vector2.new(0, 1), Position = U(0, 0, 1, 0), Size = O(250, 34), TextSize = 11, TextColor3 = Style.Blanc, TextXAlignment = G, TextWrapped = true, Text = T("Choisis ton poste. Ton adversaire sera tiré au sort dans la même ligue.") })
-- Le vrai stade sert de tableau : chaque maillot est posé sur la pelouse, à sa place
local terrain = cadre(compo, { Name = "Terrain", Position = O(0, 42), Size = U(1, 0, 1, -42), BackgroundTransparency = 1 })
local places = {}
local NB = Config.Joueurs
local posteVu = NB
local vueEcran = Vector2.new(844, 390)
local ANGLE = 52
function Menu.vue(v)
	vueEcran = v
end
local function campDe(eq)
	return (if eq == 1 then 1 else -1) * (workspace:GetAttribute("Camp") or 1)
end
function Menu.vuePoste() -- d'où regarder le terrain pendant le choix du poste
	if Menu.ouvert and actuelle == "MATCH" and compo.Visible then
		local s = campDe(campVu)
		return V(0, 84, -(Config.DemiLongueur + 60) * s), V(0, 0, -(Config.DemiLongueur - 85) * s), ANGLE
	end
	return nil
end
local function poserPlaces()
	local o, vise = Menu.vuePoste()
	if not o then
		return
	end
	local cf, k, s = CFrame.lookAt(o, vise), ech.Scale, campDe(campVu)
	local tan = math.tan(math.rad(ANGLE / 2))
	for id, p in places do
		local x = Config.Postes[(id - 1) % NB + 1]
		local q = cf:PointToObjectSpace(V(-x.x * Config.DemiLargeur * s, 0, (x.z * 0.78 - 0.17) * Config.DemiLongueur * s))
		local e = vueEcran.Y / 2 / tan / -q.Z -- pixels par stud à cette distance
		local px, py = q.X * e / k + 422, -q.Y * e / k + toile.Size.Y.Offset / 2
		p.b.Position = O(px - 14, py - 98)
	end
end
for id = 1, 2 * NB do
	local p = Config.Postes[(id - 1) % NB + 1]
	local b = creer("TextButton", { Name = "Place" .. id, AnchorPoint = Vector2.new(0.5, 1), Size = O(92, 58), BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", ZIndex = 4 + math.floor((1 - p.z) * 10) }, terrain)
	local bord = cadre(b, { Name = "Rond", AnchorPoint = Vector2.new(0.5, 0.5), Position = U(0.5, 0, 1, 0), Size = O(40, 13), BackgroundColor3 = Style.Blanc, BackgroundTransparency = 0.55 })
	Style.arrondir(bord, "rond")
	local ombre = Style.icone(b, "Maillot", { Name = "Ombre", Position = U(0.5, 1, 0, 23), Size = O(48, 48), ImageColor3 = Style.Nuit, ImageTransparency = 0.45 })
	ombre.ZIndex = b.ZIndex
	local m = Style.icone(b, "Maillot", { Name = "Maillot", Position = U(0.5, 0, 0, 21), Size = O(44, 44) })
	m.ZIndex = b.ZIndex + 1
	local dos = cadre(b, { Name = "Dos", AnchorPoint = Vector2.new(0.5, 0.5), Position = U(0.5, 0, 0, 23), Size = O(21, 21), ZIndex = b.ZIndex + 1 })
	local num = texte(b, { Name = "Numero", AnchorPoint = Vector2.new(0.5, 0.5), Position = U(0.5, 0, 0, 23), Size = O(40, 24), FontFace = Style.Titre, TextSize = 17, Text = tostring(p.numero), ZIndex = b.ZIndex + 2 })
	local tete = creer("ImageLabel", { Name = "Portrait", AnchorPoint = Vector2.new(0.5, 1), Position = U(0.5, 0, 0, 44), Size = O(48, 48), BackgroundTransparency = 1, Visible = false, ZIndex = b.ZIndex + 2 }, b)
	local fn = cadre(b, { Name = "Plaque", AnchorPoint = Vector2.new(0.5, 1), Position = U(0.5, 0, 1, -1), Size = O(90, 14), BackgroundColor3 = Style.Nuit, BackgroundTransparency = 0.2, ZIndex = b.ZIndex + 2 })
	Style.arrondir(fn, 4)
	local n = texte(fn, { Name = "Nom", Position = O(3, 0), Size = U(1, -6, 1, 0), TextSize = 8.5, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = b.ZIndex + 3 })
	places[id] = { b = b, bord = bord, m = m, num = num, dos = dos, n = n, fn = fn, tete = tete }
	clic(b, function()
		posteVu = (id - 1) % NB + 1
		Menu.match()
	end)
end
local function occupants()
	return string.split(workspace:GetAttribute("Places") or "", ",")
end
local function autres()
	local n = { 0, 0 }
	for id, qui in occupants() do
		if qui ~= "" and qui ~= moi.Name then
			n[if id <= NB then 1 else 2] += 1
		end
	end
	return n
end
local function entrer()
	local l = occupants()
	local base = (campVu - 1) * NB
	if (l[base + posteVu] or "") ~= "" and l[base + posteVu] ~= moi.Name then -- pris : le premier poste libre
		for _, poste in { 11, 9, 10, 7, 8, 6, 3, 4, 2, 5, 1 } do
			if (l[base + poste] or "") == "" then
				posteVu = poste
				break
			end
		end
	end
	local a = autres()
	if moi:GetAttribute("Place") == base + posteVu and (a[1] + a[2] > 0 or moi:GetAttribute("Club") == workspace:GetAttribute("Club" .. campVu)) then
		Menu.ouvrir(false)
	else
		Action:FireServer("Entrer", base + posteVu)
	end
end
local function etape(n)
	choix.Visible, compo.Visible, fiche.Visible = n == 1, n == 2, n == 1
	poserPlaces()
	validerMot.Text = T(if n == 1 then "CHOISIR CE CLUB" else "JOUER")
	if n == 2 then
		local a = autres()
		campVu = if a[1] + a[2] > 0 and a[2] < a[1] then 2 else 1
	end
	Menu.match()
end
for _, x in cartes do
	clic(x.b, function()
		local c = ligueVue.clubs[table.find(cartes, x)]
		clubVu = c
		montrerLigue()
		montrerClub()
	end)
end
clic(retour, function()
	etape(1)
end)
for eq, x in camps do
	clic(x.b, function()
		campVu = eq
		Menu.match()
	end)
end
local jouer = Style.bouton(compo, { Name = "Jouer", AnchorPoint = Vector2.new(1, 1), Position = U(1, 0, 1, 0), Size = O(150, 44), ZIndex = 40 }, T("JOUER"), 22, Style.Vif, Style.Nuit)
jouer.Mot.ZIndex = 41
local function suite()
	Style.jouer("Valider", 0.55)
	if choix.Visible then
		Action:FireServer("Club", clubVu.id)
		etape(2)
	else
		entrer()
	end
end
valider.Activated:Connect(suite)
jouer.Activated:Connect(suite)
local quitter = Style.bouton(terrain, { Name = "Quitter", AnchorPoint = Vector2.new(0, 1), Position = U(0, 0, 1, 0), Size = O(136, 30), Visible = false, ZIndex = 40 }, T("QUITTER LE TERRAIN"), 13, Style.Rouge, Style.Blanc)
quitter.Mot.ZIndex = 41
clic(quitter, function()
	Action:FireServer("Sortir")
end)

------------------------------------------------ ENTRAÎNEMENT : annoncé, pas encore jouable
local E = pages["ENTRAÎNEMENT"]
local grandE = cadre(E, { Name = "Annonce", Size = U(1, 0, 0, 118), BackgroundColor3 = Style.Bleu })
Style.arrondir(grandE)
cadre(grandE, { Size = U(0, 4, 1, 0), BackgroundColor3 = Style.Or })
texte(grandE, { Name = "Etat", Position = O(22, 12), Size = O(500, 18), TextSize = 11, TextColor3 = Style.Or, TextXAlignment = G, Text = T("BIENTÔT DISPONIBLE") })
texte(grandE, { Name = "Titre", Position = O(22, 28), Size = O(700, 42), FontFace = Style.Titre, TextSize = 34, TextXAlignment = G, Text = T("CENTRE D'ENTRAÎNEMENT EN COURS") })
texte(grandE, { Name = "Detail", Position = O(22, 72), Size = O(760, 32), TextSize = 13, TextColor3 = Style.Gris, TextXAlignment = G, TextWrapped = true, Text = T("Le développeur travaille dessus en ce moment. Tu pourras y répéter tes gestes seul, et gagner des pièces.") })
for i, x in { { "Tir", "COUPS FRANCS", "Contourne le mur, trouve la lucarne" }, { "Dribble", "DRIBBLES", "Slalom chronométré entre les plots" }, { "Gant", "GARDIEN", "Arrête le plus de tirs possible" }, { "Passe", "PASSES", "Vise juste, de plus en plus loin" } } do
	local c = cadre(E, { Name = "Atelier" .. i, Position = U((i - 1) / 4, if i == 1 then 0 else 4, 0, 130), Size = U(0.25, if i == 1 or i == 4 then -4 else -8, 1, -130), BackgroundColor3 = Style.Bleu })
	Style.arrondir(c)
	Style.icone(c, x[1], { Position = U(0.5, 0, 0.3, 0), Size = O(58, 58), ImageColor3 = Style.Gris })
	texte(c, { Position = UDim2.fromScale(0, 0.52), Size = U(1, 0, 0, 26), FontFace = Style.Titre, TextSize = 20, Text = T(x[2]) })
	texte(c, { Position = U(0, 14, 0.52, 28), Size = U(1, -28, 0, 32), TextSize = 11, TextColor3 = Style.Gris, TextWrapped = true, Text = T(x[3]) })
	local e = texte(c, { AnchorPoint = Vector2.new(0.5, 1), Position = U(0.5, 0, 1, -12), Size = O(84, 20), BackgroundTransparency = 0, BackgroundColor3 = Style.Acier, TextSize = 10, Text = T("EN COURS") })
	Style.arrondir(e)
end

------------------------------------------------ DÉFIS du jour
local defis, defisFin = {}, nil
local DICONES = { But = "Tir", Passe = "Passe", Recup = "Tacle", Dribble = "Dribble", Victoire = "Coupe", Arret = "Gant", Match = "Jouer" }
do
	local p = pages["DÉFIS"]
	texte(p, { Name = "Titre", Position = O(2, 0), Size = O(420, 34), FontFace = Style.Titre, TextSize = 26, TextXAlignment = G, Text = T("DÉFIS DU JOUR") })
	defisFin = texte(p, { Name = "Fin", AnchorPoint = Vector2.new(1, 0), Position = U(1, -4, 0, 4), Size = O(260, 28), TextSize = 12, TextColor3 = Style.Gris, TextXAlignment = D })
	for i = 1, 3 do
		local c = cadre(p, { Name = "Defi" .. i, Position = U((i - 1) / 3, 0, 0, 42), Size = U(1 / 3, if i == 3 then 0 else -8, 1, -42), BackgroundColor3 = Style.Bleu })
		Style.arrondir(c)
		local rond = cadre(c, { Name = "Rond", AnchorPoint = Vector2.new(0.5, 0), Position = U(0.5, 0, 0, 18), Size = O(84, 84), BackgroundColor3 = Style.Nuit })
		Style.arrondir(rond, "rond")
		local bord = Style.contour(rond, Style.Or, 3)
		local icone = Style.icone(rond, "Tir", { Size = O(50, 50), ImageColor3 = Style.Blanc })
		local nom = texte(c, { Name = "Nom", Position = O(12, 110), Size = U(1, -24, 0, 50), FontFace = Style.Titre, TextSize = 20, TextWrapped = true })
		local compte = texte(c, { Name = "Compte", AnchorPoint = Vector2.new(0, 1), Position = U(0, 12, 1, -78), Size = U(1, -24, 0, 24), FontFace = Style.Titre, TextSize = 17 })
		local rail = cadre(c, { Name = "Rail", AnchorPoint = Vector2.new(0, 1), Position = U(0, 20, 1, -64), Size = U(1, -40, 0, 10), BackgroundColor3 = Style.Nuit })
		Style.arrondir(rail, "rond")
		local b = cadre(rail, { Name = "Fait", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Style.Or })
		Style.arrondir(b, "rond")
		local prix = cadre(c, { Name = "Prix", AnchorPoint = Vector2.new(0, 1), Position = U(0, 12, 1, -12), Size = U(1, -24, 0, 38), BackgroundColor3 = Style.Acier })
		Style.arrondir(prix)
		Style.icone(prix, "Piece", { Position = U(0.5, -34, 0.5, 0), Size = O(24, 24), ImageColor3 = Style.Or })
		local gain = texte(prix, { Name = "Gain", Position = U(0.5, -16, 0, 0), Size = U(0.5, 16, 1, 0), FontFace = Style.Titre, TextSize = 23, TextColor3 = Style.Or, TextXAlignment = G })
		defis[i] = { nom = nom, gain = gain, barre = b, compte = compte, icone = icone, bord = bord }
	end
end

------------------------------------------------ le joueur en pied, sur l'accueil et dans PROGRESSER
local pieds = {}
local function enPied(parent, props, recul, vise)
	local v, c = vue3D(parent, props, 24)
	local x = { v = v, c = c, recul = recul, vise = vise }
	table.insert(pieds, x)
	return x
end
local function tourner(x, t, angle)
	local cle = table.concat({ tenue.kit, tenue.crampon, tenue.haut or 1, tenue.large or 1, tenue.maillot or "", tenue.chaussettes or "" }, " ")
	if x.cle ~= cle then
		x.cle = cle
		if x.m then
			x.m:Destroy()
		end
		x.m = Corps.mannequin(tenue)
		x.m.Parent = x.v
		x.c.CFrame = CFrame.lookAt(V(0, x.vise + 0.6, -x.recul), V(0, x.vise, 0))
	end
	Corps.poser(x.m, Allure.pose(0, 1, 0, 0, t, 0), CFrame.Angles(0, angle, 0))
end

------------------------------------------------ PROGRESSER : sa carte à gauche, ses six qualités à droite
local Q = pages["PROGRESSER"]
local talents = {}
local F = {}
do
	local c = cadre(Q, { Name = "Carte", Size = U(0, 226, 1, 0), BackgroundColor3 = Style.Bleu, ClipsDescendants = true })
	Style.arrondir(c)
	local h = cadre(c, { Name = "Halo", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Style.Blanc })
	F.halo = creer("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.7, 0.9), NumberSequenceKeypoint.new(1, 1) }) }, h)
	F.pied = enPied(c, { Name = "Scene", Position = O(36, 6), Size = U(1, -36, 1, -92) }, 15, 2.95)
	F.note = texte(c, { Name = "Note", Position = O(12, 6), Size = O(70, 50), FontFace = Style.Titre, TextSize = 46, TextXAlignment = G })
	F.poste = texte(c, { Name = "Poste", Position = O(14, 54), Size = O(90, 16), FontFace = Style.Titre, TextSize = 13, TextXAlignment = G })
	F.blason = Style.blason(c, { Position = O(13, 78), Size = O(40, 40) })
	local bas = cadre(c, { Name = "Bas", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = U(1, 0, 0, 86), BackgroundTransparency = 0.1 })
	F.nom = texte(bas, { Name = "Nom", Position = O(6, 4), Size = U(1, -12, 0, 26), FontFace = Style.Titre, TextSize = 21, TextTruncate = Enum.TextTruncate.AtEnd })
	for i, t in Config.Talents do
		local z = cadre(bas, { Name = "Q" .. t.id, Position = U((i - 1) / 6, 0, 0, 34), Size = U(1 / 6, 0, 0, 44), BackgroundTransparency = 1 })
		F[t.id] = { v = texte(z, { Name = "Valeur", Size = U(1, 0, 0, 24), FontFace = Style.Titre, TextSize = 20 }), m = texte(z, { Name = "Mot", Position = O(0, 24), Size = U(1, 0, 0, 12), TextSize = 9, TextColor3 = Style.Gris }) }
	end
end
local TICONES = { Vitesse = "Sprint", Tir = "Tir", Passe = "Passe", Dribble = "Dribble", Defense = "Tacle", Endurance = "Niveaux" }
for i, t in Config.Talents do
	local c = cadre(Q, { Name = t.id, Position = U((i - 1) % 2 * 0.5, 236 - (i - 1) % 2 * 115, (i - 1) // 2 / 3, (i - 1) // 2 * 3), Size = U(0.5, -121, 1 / 3, -6), BackgroundColor3 = Style.Bleu })
	Style.arrondir(c)
	local rond = cadre(c, { Name = "Rond", Position = O(12, 10), Size = O(38, 38), BackgroundColor3 = Style.Nuit })
	Style.arrondir(rond, "rond")
	Style.icone(rond, TICONES[t.id], { Size = O(24, 24), ImageColor3 = Style.Vif })
	texte(c, { Name = "Nom", Position = O(60, 7), Size = U(1, -120, 0, 24), FontFace = Style.Titre, TextSize = 18, TextXAlignment = G, Text = T(t.nom) })
	texte(c, { Name = "Quoi", Position = O(60, 31), Size = U(1, -110, 0, 26), TextSize = 9.5, TextColor3 = Style.Gris, TextXAlignment = G, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Text = T(t.quoi) })
	local val = texte(c, { Name = "Valeur", AnchorPoint = Vector2.new(1, 0), Position = U(1, -12, 0, 4), Size = O(60, 38), FontFace = Style.Titre, TextSize = 34, TextXAlignment = D })
	local crans = {}
	for k = 1, Config.NiveauMax do
		crans[k] = cadre(c, { Name = "Cran" .. k, AnchorPoint = Vector2.new(0, 1), Position = U(0, 14 + (k - 1) * 16, 1, -20), Size = O(13, 9), BackgroundColor3 = Style.Acier })
	end
	local b, m = Style.bouton(c, { Name = "Monter", AnchorPoint = Vector2.new(1, 1), Position = U(1, -10, 1, -9), Size = O(92, 32) }, "", 16, Style.Or)
	m.Position, m.Size = O(26, 0), U(1, -30, 1, 0)
	local sou = Style.icone(b, "Piece", { Position = U(0, 17, 0.5, 0), Size = O(20, 20), ImageColor3 = Style.Blanc })
	b.Activated:Connect(function()
		Action:FireServer("Acheter", "Talent", t.id)
	end)
	talents[t.id] = { val = val, crans = crans, b = b, m = m, sou = sou }
end

------------------------------------------------ BOUTIQUE : la vitrine à gauche, les rayons à droite
local B = pages["BOUTIQUE"]
local RANGS = { Base = { "DE SÉRIE", Style.Gris }, Jour = { "ÉDITION DU JOUR", Style.Cyan }, Semaine = { "ÉDITION SIGNATURE", Color3.fromRGB(176, 132, 236) }, Exclusif = { "EXCLUSIF", Style.Or }, Niveau = { "RÉCOMPENSE DE NIVEAU", Style.Cyan } }
local PLUS = { Vitesse = "VITESSE", Tir = "TIR", Passe = "PASSE", Dribble = "DRIBBLE", Defense = "DÉFENSE", Endurance = "ENDURANCE" }
local vitrine = cadre(B, { Name = "Vitrine", Size = U(0, 280, 1, 0), BackgroundColor3 = Style.Bleu, ClipsDescendants = true })
Style.arrondir(vitrine)
local lueur = cadre(vitrine, { Name = "Lueur", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Style.Blanc })
local lueurD = creer("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.72), NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1) }) }, lueur)
local vRang = texte(vitrine, { Name = "Rang", Position = O(16, 12), Size = O(240, 14), TextSize = 11, TextXAlignment = G })
local vNom = texte(vitrine, { Name = "Nom", Position = O(16, 26), Size = O(250, 32), FontFace = Style.Titre, TextSize = 26, TextXAlignment = G })
local vScene, vCam = vue3D(vitrine, { Name = "Chaussure3D", Position = O(0, 56), Size = U(1, 0, 1, -146) }, 24)
vCam.CFrame = CFrame.lookAt(V(2.5, 1.05, -0.55), V(0, 0.02, 0))
local vIcone = Style.icone(vitrine, "Tir", { Position = U(0.5, 0, 0.42, 0), Size = O(110, 110), Visible = false })
local vPlus = texte(vitrine, { Name = "Plus", AnchorPoint = Vector2.new(0, 1), Position = U(0, 16, 1, -64), Size = U(1, -32, 0, 20), TextSize = 12, TextXAlignment = G })
-- Dribbles : un joueur montre le geste, et on choisit sur quel bouton le mettre
local gScene, gCam = vue3D(vitrine, { Name = "Geste3D", Position = O(0, 56), Size = U(1, 0, 1, -180), Visible = false }, 26)
gCam.CFrame = CFrame.lookAt(V(-6.5, 4.4, -13.5), V(0, 2.9, 0))
local danseur, balleG
local cases, caseVue = {}, 1
local casier = cadre(vitrine, { Name = "Boutons", AnchorPoint = Vector2.new(0, 1), Position = U(0, 12, 1, -88), Size = U(1, -24, 0, 34), BackgroundTransparency = 1, Visible = false })
for i = 1, 3 do
	local b = creer("TextButton", { Name = "Case" .. i, Position = UDim2.fromScale((i - 1) / 3, 0), Size = U(1 / 3, -4, 1, 0), BackgroundColor3 = Style.Acier, BorderSizePixel = 0, Text = "" }, casier)
	Style.arrondir(b)
	local n = texte(b, { Name = "Numero", Position = O(6, 0), Size = U(0, 12, 1, 0), FontFace = Style.Titre, TextSize = 16, TextColor3 = Style.Or, Text = tostring(i) })
	local m = texte(b, { Name = "Mot", Position = O(20, 0), Size = U(1, -24, 1, 0), FontFace = Style.Titre, TextSize = 12, TextWrapped = true })
	cases[i] = { b = b, m = m, n = n, bord = Style.contour(b, Style.Vif, 2) }
	clic(b, function()
		caseVue = i
		Menu.actualiser()
	end)
end
local vAcheter, vAcheterMot = Style.bouton(vitrine, { Name = "Acheter", AnchorPoint = Vector2.new(0, 1), Position = U(0, 12, 1, -12), Size = U(1, -24, 0, 44) }, "", 19, Style.Vif)
local rayonB = {}
local chaussures = {} -- modèle 3D montré
local articleVu, rayonVu = nil, "Crampons"
local rayons = cadre(B, { Name = "Rayons", Position = O(290, 0), Size = U(1, -290, 0, 32), BackgroundTransparency = 1 })
local liste = creer("ScrollingFrame", { Name = "Liste", Position = O(290, 40), Size = U(1, -290, 1, -40), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = Style.Gris, ScrollingDirection = Enum.ScrollingDirection.Y }, B)
local LB, HB = 126, 110
local parId = {}
local compteARebours = {}
local function articleDe(rayon)
	for _, r in Config.Rayons do
		if r.id == rayon then
			return r
		end
	end
	return nil
end
local function milliers(n)
	local t, k = tostring(n), 1
	while k > 0 do
		t, k = string.gsub(t, "^(%-?%d+)(%d%d%d)", "%1 %2")
	end
	return t
end
Menu.milliers = milliers
local function etat(rayon, a)
	local eu = a.prix == 0 or table.find(string.split(moi:GetAttribute("Possede") or "", ","), a.id) ~= nil or table.find(string.split(moi:GetAttribute("Passes3D") or "", ","), a.id) ~= nil
	if rayon == "Drib" then
		return eu, moi:GetAttribute("Drib1") == a.id or moi:GetAttribute("Drib2") == a.id or moi:GetAttribute("Drib3") == a.id
	end
	return eu, moi:GetAttribute(rayon) == a.id
end
local function montrerArticle()
	local a, rayon = articleVu, rayonVu
	local r = RANGS[a.rang or "Base"]
	vRang.Text, vRang.TextColor3 = T(if rayon == "Crampons" then r[1] elseif rayon == "Effet" then "TIRS" elseif rayon == "Drib" then "DRIBBLES" else "CÉLÉBRATIONS"), if rayon == "Crampons" then r[2] else Style.Gris
	vNom.Text = Style.majuscules(T(a.nom))
	lueurD.Color = ColorSequence.new(if a.c then a.c[2] else r[2])
	local plus = {}
	for _, t in Config.Talents do
		if a.bonus and a.bonus[t.id] then
			table.insert(plus, "+" .. a.bonus[t.id] .. " " .. T(PLUS[t.id]))
		end
	end
	vPlus.Text = if a.quoi then T(a.quoi) else table.concat(plus, "    ")
	for _, c in chaussures do
		c.Parent = nil
	end
	local anime = (rayon == "Drib" or rayon == "Joie") and Corps.pret()
	gScene.Visible, casier.Visible = anime, rayon == "Drib"
	gScene.Size = U(1, 0, 1, if rayon == "Drib" then -180 else -120)
	if anime then
		local t = { kit = clubVu.id, tete = tenue.tete, crampon = moi:GetAttribute("Crampons") or "Origine" }
		if danseur then
			Corps.rhabiller(danseur, t)
		else
			danseur = Corps.mannequin(t)
			danseur.Parent = gScene
			balleG = creer("Part", { Name = "Balle", Shape = Enum.PartType.Ball, Size = V(1, 1, 1), Anchored = true, Color = Style.Blanc, Material = Enum.Material.SmoothPlastic }, gScene)
		end
	end
	vIcone.Visible = rayon ~= "Crampons" and not anime
	if rayon == "Crampons" then
		chaussures[a.id] = chaussures[a.id] or Corps.chaussure(a.id)
		if chaussures[a.id] then
			chaussures[a.id].Parent = vScene
		end
	else
		Style.changerIcone(vIcone, if rayon == "Effet" then "Tir" elseif rayon == "Drib" then "Dribble" else "Coupe")
		vIcone.ImageColor3 = if a.c then a.c[2] else Style.Blanc
	end
end
local function section(y, titre, compte)
	texte(liste, { Name = "Titre", Position = O(2, y), Size = O(260, 22), FontFace = Style.Titre, TextSize = 16, TextXAlignment = G, Text = T(titre) })
	if compte then
		compteARebours[compte] = texte(liste, { Name = "Compte" .. compte, AnchorPoint = Vector2.new(1, 0), Position = U(1, -12, 0, y), Size = O(200, 22), TextSize = 11, TextColor3 = Style.Gris, TextXAlignment = D })
	end
	return y + 26
end
local function rangee(y, rayon, l)
	for i, a in l do
		local b = creer("TextButton", { Name = a.id, Position = O((i - 1) % 4 * (LB + 5), y + (i - 1) // 4 * (HB + 5)), Size = O(LB, HB), BackgroundColor3 = Style.Bleu, BorderSizePixel = 0, Text = "" }, liste)
		Style.arrondir(b)
		cadre(b, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = U(1, 0, 0, 2), BackgroundColor3 = if a.rang then RANGS[a.rang][2] elseif a.c then a.c[2] else Style.Acier })
		local bord = Style.contour(b, Style.Vif, 2)
		if rayon == "Crampons" then
			creer("ImageLabel", { Name = "Photo", AnchorPoint = Vector2.new(0.5, 0), Position = U(0.5, 0, 0, 2), Size = O(92, 72), BackgroundTransparency = 1, Image = "rbxassetid://" .. Images.CrampAtlas, ImageRectSize = Vector2.new(256, 200), ImageRectOffset = Vector2.new(a.n % 4 * 256, a.n // 4 * 200) }, b)
		else
			local ic = Style.icone(b, if rayon == "Effet" then "Tir" elseif rayon == "Drib" then "Dribble" else "Coupe", { Position = U(0.5, 0, 0, 38), Size = O(44, 44), ImageColor3 = if a.c then a.c[2] else Style.Blanc })
			if rayon == "Drib" then
				Style.changerGeste(ic, a.id)
				ic.Size, ic.ImageColor3 = O(62, 62), Style.Blanc
			end
		end
		texte(b, { Name = "Nom", Position = O(4, 71), Size = U(1, -8, 0, 15), TextSize = 10, TextTruncate = Enum.TextTruncate.AtEnd, Text = T(a.nom) })
		local prix = texte(b, { Name = "Prix", Position = O(4, 86), Size = U(1, -8, 0, 20), FontFace = Style.Titre, TextSize = 15 })
		parId[a.id] = { b = b, bord = bord, prix = prix, a = a, rayon = rayon }
		clic(b, function()
			articleVu = a
			montrerArticle()
			Menu.actualiser()
		end)
	end
	return y + math.ceil(#l / 4) * (HB + 5) + 8
end
local vitrineJour = -1
local function garnir()
	for _, o in liste:GetChildren() do
		o:Destroy()
	end
	table.clear(parId)
	table.clear(compteARebours)
	local y, r = 0, articleDe(rayonVu == "Collection" and "Crampons" or rayonVu)
	local rayon = r.id
	if rayonVu == "Crampons" then
		local v = Config.vitrine(os.time())
		vitrineJour = os.time() // 86400
		y = rangee(section(y, "AUJOURD'HUI", "Jour"), rayon, v.Jour)
		y = rangee(section(y, "CETTE SEMAINE", "Semaine"), rayon, v.Semaine)
		y = rangee(section(y, "EXCLUSIFS ROBUX"), rayon, v.Exclusif)
	elseif rayonVu == "Collection" then
		local l = {}
		for _, a in r.articles do
			if etat(rayon, a) then
				table.insert(l, a)
			end
		end
		y = rangee(section(y, "MA COLLECTION"), rayon, l)
	else
		y = rangee(section(y, r.nom), rayon, r.articles)
	end
	liste.CanvasSize, liste.CanvasPosition = O(0, y), Vector2.zero
end
local function rayonner(id)
	rayonVu = id
	for n, x in rayonB do
		x.b.BackgroundColor3, x.m.TextColor3 = if n == id then Style.Blanc else Style.Bleu, if n == id then Style.Nuit else Style.Gris
	end
	garnir()
	if id == "Collection" then
		rayonVu = "Crampons"
		articleVu = Config.article("Crampons", moi:GetAttribute("Crampons"))
	elseif id == "Crampons" then
		articleVu = Config.vitrine(os.time()).Jour[1]
	else
		articleVu = Config.article(id, moi:GetAttribute(if id == "Drib" then "Drib" .. caseVue else id)) or articleDe(id).articles[1]
	end
	montrerArticle()
	Menu.actualiser()
end
for i, x in { { "Crampons", "CRAMPONS" }, { "Collection", "COLLECTION" }, { "Drib", "DRIBBLES" }, { "Effet", "TIRS" }, { "Joie", "CÉLÉBRATIONS" } } do
	local b, m = Style.bouton(rayons, { Name = x[1], Position = UDim2.fromScale((i - 1) / 5, 0), Size = U(0.2, -5, 1, 0) }, T(x[2]), 14, Style.Bleu, Style.Gris)
	rayonB[x[1]] = { b = b, m = m }
	b.Activated:Connect(function()
		Style.jouer("Onglet", 0.5)
		rayonner(x[1])
	end)
end
vAcheter.Activated:Connect(function()
	local a = articleVu
	if a.rang == "Exclusif" and not etat("Crampons", a) then
		if a.passe > 0 then
			MarketplaceService:PromptGamePassPurchase(moi, a.passe)
		else
			Menu.avis(T("Bientôt en vente"), Style.Or)
		end
	elseif a.rang == "Niveau" and not etat(rayonVu, a) then
		Menu.avis(T("Atteins le niveau") .. " " .. a.niveau, Style.Cyan)
	else
		Action:FireServer("Acheter", if rayonVu == "Drib" then "Drib" .. caseVue else rayonVu, a.id)
	end
end)

------------------------------------------------ STADES : on touche une carte, le vrai stade change derrière
local Ps = pages["STADES"]
local stFond = cadre(Ps, { Name = "Titre", Size = O(372, 66), BackgroundColor3 = Style.Nuit, BackgroundTransparency = 0.18 })
Style.arrondir(stFond)
local stNom = texte(Ps, { Name = "Nom", ZIndex = 2, Position = O(14, 1), Size = O(350, 40), FontFace = Style.Titre, TextSize = 32, TextXAlignment = G })
local stQuoi = texte(Ps, { Name = "Quoi", ZIndex = 2, Position = O(14, 39), Size = O(350, 20), TextSize = 13, TextColor3 = Style.Vif, TextXAlignment = G })
local cartes = creer("ScrollingFrame", { Name = "Cartes", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = U(1, 0, 0, 112), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = Style.Vif, ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = O(9 * 136 - 8, 0) }, Ps)
local stCartes = {}
for i = 0, #Stades.Liste do
	local s = Stades.Liste[i]
	local id = if s then s.id else ""
	local b = creer("TextButton", { Name = if s then id else "Auto", Position = O(i * 136, 0), Size = O(128, 104), BackgroundColor3 = Style.Bleu, BorderSizePixel = 0, Text = "", AutoButtonColor = false }, cartes)
	Style.arrondir(b)
	if s then
		local v = creer("ImageLabel", { Name = "Vue", Position = O(4, 4), Size = O(120, 74), BackgroundColor3 = Style.Acier, BorderSizePixel = 0, Image = "rbxassetid://" .. Images.VuesStades, ImageRectSize = Vector2.new(336, 207), ImageRectOffset = Vector2.new((i - 1) % 3 * 341, (i - 1) // 3 * 212) }, b)
		Style.arrondir(v, 4)
	else
		Style.icone(b, "Maillot", { Position = U(0.5, 0, 0, 40), Size = O(44, 44), ImageColor3 = Style.Vif })
	end
	texte(b, { Name = "Mot", Position = O(4, 80), Size = U(1, -8, 0, 20), FontFace = Style.Titre, TextSize = 13, TextScaled = false, Text = T(if s then s.nom else "STADE DU CLUB") })
	stCartes[id] = { bord = Style.contour(b, Style.Vif, 3, 0) }
	clic(b, function()
		moi:SetAttribute("Stade", id) -- tout de suite ici, puis enregistré par le serveur
		Action:FireServer("Stade", id)
		Menu.actualiser()
	end)
end
function Menu.stades()
	return Menu.ouvert and actuelle == "STADES"
end

------------------------------------------------ RÉGLAGES et AIDE
Menu.reglages = require(script.Parent:WaitForChild("PageReglages"))(pages["RÉGLAGES"], moi.PlayerGui)
do
	local l = {}
	for i, x in {
		{ "Tir", "TIR", "A1", "Garde le doigt sur TIR pour charger, glisse-le pour viser, lâche pour frapper.", "Maintiens le bouton TIR pour charger, vise avec la souris ou le stick droit, lâche pour frapper." },
		{ "Passe", "PASSE", "A2", "Pousse le joystick vers un coéquipier, puis PASSE. L'onglet PASSE en propose huit : profondeur, centre, talonnade...", "Avance vers un coéquipier, puis PASSE. Change de famille pour en avoir huit : profondeur, centre, talonnade..." },
		{ "Dribble", "DRIBBLE", "Famille", "Seize gestes. Retouche l'onglet DRIBBLE pour la page 2. La BOUTIQUE choisit tes trois premiers.", "Seize gestes, sur deux pages : change de famille pour les voir. La BOUTIQUE choisit tes trois premiers." },
		{ "Tacle", "DÉFENSE", "A1", "TACLE de face, GLISSADE de loin. Par derrière : faute, carton, et 40 s dehors si c'est rouge." },
		{ "Maillot", "APPEL", "A2", "APPEL : tes coéquipiers te passent la balle. Reste derrière le dernier défenseur, sinon hors-jeu !" },
		{ "Camera", "CAMÉRA", "Vue", "Glisse le doigt sur la pelouse pour tourner la vue. Le bouton caméra ouvre six vues : joueur, pro, télé, tactique, action, libre.", "Stick droit, ou clic droit et souris, pour tourner la vue. Six caméras : joueur, pro, télé, tactique, action, libre." },
		{ "Niveaux", "POWER SHOT", "A1", "Garde le doigt dessus : la caméra zoome, puis la balle part en feu. Six secondes de recharge.", "Garde le bouton enfoncé : la caméra zoome, puis la balle part en feu. Six secondes de recharge." },
	} do
		local c = cadre(pages["AIDE"], { Name = "L" .. i, Position = UDim2.fromScale(0, (i - 1) / 7), Size = U(1, 0, 1 / 7, -5), BackgroundColor3 = Style.Bleu })
		Style.arrondir(c)
		Style.icone(c, x[1], { Position = U(0, 34, 0.5, 0), Size = O(32, 32), ImageColor3 = Style.Vif })
		texte(c, { Name = "Nom", Position = O(68, 0), Size = U(0, 140, 1, 0), FontFace = Style.Titre, TextSize = 20, TextXAlignment = G, Text = T(x[2]) })
		local t = texte(c, { Name = "Touche", AnchorPoint = Vector2.new(1, 0.5), Position = U(1, -12, 0.5, 0), Size = O(52, 26), BackgroundTransparency = 0, BackgroundColor3 = Style.Blanc, TextColor3 = Style.Nuit, FontFace = Style.Titre, TextSize = 15 })
		Style.arrondir(t)
		l[i] = { x = x, t = t, m = texte(c, { Name = "Mot", Position = O(210, 0), Size = U(1, -284, 1, 0), TextSize = 13, TextWrapped = true, TextXAlignment = G }) }
	end
	local function aider() -- les conseils parlent de ce que le joueur a dans les mains
		local doigt = Reglages.appareil == "tactile"
		for _, o in l do
			o.m.Text = T(if doigt then o.x[4] else o.x[5] or o.x[4])
			o.t.Visible = not doigt
			if not doigt then
				Reglages.dessiner(o.t, Reglages[Reglages.appareil][o.x[3]])
			end
		end
	end
	Reglages.quand(aider)
	T.quand(aider)
end

------------------------------------------------ CARRIÈRE
-- Deux métiers, une carte chacun ; puis l'écran du métier choisi
local carriere, arbitre
local metier = nil
local choixMetier = cadre(pages["CARRIÈRE"], { Name = "Choix", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
local metiers, cartesM = {}, {}
local function montrerMetier(nom)
	metier = nom
	choixMetier.Visible = nom == nil
	for n, z in metiers do
		z.Visible = n == nom
	end
	if not nom then
		cartesM.Joueur.Text, cartesM.Arbitre.Text = carriere.resume(), arbitre.resume()
	end
end
for i, x in { { "Joueur", "JOUEUR", "Coupe" }, { "Arbitre", "ARBITRE", "Sifflet" } } do
	local ecran = cadre(pages["CARRIÈRE"], { Name = x[1], Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
	metiers[x[1]] = ecran
	local retour = Style.bouton(ecran, { Name = "Retour", Size = U(0, 28, 1, 0) }, "‹", 28, Style.Bleu, Style.Blanc)
	clic(retour, function()
		montrerMetier(nil)
	end)
	local b = creer("ImageButton", { Name = x[1], Position = U((i - 1) / 2, if i == 1 then 0 else 5, 0, 0), Size = U(0.5, -5, 1, 0), BackgroundColor3 = Style.Bleu, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Crop, Image = if Images.Metiers then "rbxassetid://" .. Images.Metiers[i] else "" }, choixMetier)
	Style.arrondir(b)
	local bas = cadre(b, { Name = "Bas", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = U(1, 0, 0, 92), BackgroundTransparency = 0.12 })
	Style.arrondir(bas)
	local fonction = if i == 1 then Style.icone else Style.iconeSifflet
	fonction(bas, x[3], { Position = O(34, 32), Size = O(34, 34), ImageColor3 = Style.Vif })
	texte(bas, { Name = "Mot", Position = O(62, 10), Size = U(1, -74, 0, 42), FontFace = Style.Titre, TextSize = 34, TextXAlignment = G, Text = T(x[2]) })
	cartesM[x[1]] = texte(bas, { Name = "Resume", Position = O(16, 56), Size = U(1, -30, 0, 26), TextSize = 12, TextWrapped = true, TextXAlignment = G })
	clic(b, function()
		montrerMetier(x[1])
	end)
end
local function dedans(nom)
	return cadre(metiers[nom], { Name = "Ecran", Position = O(34, 0), Size = U(1, -34, 1, 0), BackgroundTransparency = 1 })
end
carriere = require(script.Parent:WaitForChild("PageCarriere"))(dedans("Joueur"), milliers)
arbitre = require(script.Parent:WaitForChild("PageArbitre"))(dedans("Arbitre"), milliers)
Menu.pageCarriere, Menu.pageArbitre = carriere, arbitre
montrerMetier(nil)
function Menu.physique()
	return if arbitre.a then arbitre.a.t.Physique else 0
end
function Menu.arbitre(a, x)
	arbitre.recevoir(a)
	montrerMetier(metier)
	if not x then
		return
	end
	montrerMetier("Arbitre")
	actuelle = "CARRIÈRE"
	if Menu.ouvert then
		Menu.aller(actuelle)
	end
	arbitre.vue(if x.joue then "RAPPORT" else "CLASSEMENT")
	if not x.joue then
		Menu.avis(T("NOTE") .. " " .. string.format("%.1f", x.note) .. "   +" .. milliers(x.gain), if x.note >= 7 then Style.Vif else Style.Or)
	end
end
function Menu.carriere(c, x)
	carriere.recevoir(c)
	montrerMetier(metier)
	if not x then
		return
	end
	actuelle = "CARRIÈRE" -- au retour du terrain, on retrouve sa saison
	if Menu.ouvert then
		Menu.aller(actuelle)
	end
	montrerMetier("Joueur")
	carriere.vue("CLASSEMENT")
	if not x.joue then
		local mot = if x.trophee then T("TROPHÉE GAGNÉ !") elseif x.r == "G" then T("VICTOIRE") elseif x.r == "N" then T("MATCH NUL") else T("DÉFAITE")
		Menu.avis(mot .. (if x.gain > 0 then "   +" .. milliers(x.gain) else ""), if x.trophee then Style.Or elseif x.r == "G" then Style.Vif elseif x.r == "N" then Style.Blanc else Style.Rouge)
	end
end

------------------------------------------------ ACCUEIL : la vie du club derrière, l'essentiel devant
local Coulisses = require(script.Parent:WaitForChild("Coulisses"))
local Carriere = require(Shared:WaitForChild("Carriere"))
local A = {}
pages["NIVEAUX"] = cadre(pageDe, { Name = "NIVEAUX", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
onglets["NIVEAUX"] = { t = creer("TextLabel", { Visible = false }, nil), s = cadre(nil, { Visible = false }) }
local PN = require(script.Parent:WaitForChild("PageNiveaux"))(pages["NIVEAUX"])
do
	local page = pages["ACCUEIL"]
	local col = cadre(page, { Name = "Colonne", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = O(272, 322), BackgroundTransparency = 1 })
	A.blason = Style.blason(col, { Position = O(0, 2), Size = O(66, 66) })
	A.club = texte(col, { Name = "Club", Position = O(78, 2), Size = O(260, 38), FontFace = Style.Titre, TextSize = 32, TextXAlignment = G })
	A.infos = texte(col, { Name = "Infos", Position = O(78, 42), Size = O(260, 18), TextSize = 12, TextColor3 = Style.Gris, TextXAlignment = G })
	local jouer, mot = Style.bouton(col, { Name = "Jouer", Position = O(0, 84), Size = O(272, 74) }, T("JOUER"), 34, Style.Vif)
	mot.Position, mot.Size, mot.TextXAlignment, mot.ZIndex = O(20, 0), U(1, -20, 1, 0), G, 2
	Style.icone(jouer, "Jouer", { Position = U(1, -38, 0.5, 0), Size = O(40, 40), ImageColor3 = Style.Blanc, ZIndex = 2 })
	clic(jouer, function()
		Menu.aller("MATCH")
	end)
	-- Lui, en grand, au milieu du vestiaire ; on touche sa plaque pour le modifier
	local hero = cadre(page, { Name = "Heros", Position = O(284, -8), Size = U(1, -536, 1, -40), BackgroundTransparency = 1 })
	local ombre3 = cadre(hero, { Name = "Ombre", AnchorPoint = Vector2.new(0.5, 1), Position = U(0.5, 0, 1, -3), Size = O(130, 15), BackgroundColor3 = Style.Nuit, BackgroundTransparency = 0.45 })
	Style.arrondir(ombre3, "rond")
	A.pied = enPied(hero, { Name = "Scene", Size = UDim2.fromScale(1, 1) }, 15.1, 3.02)
	local mj = creer("TextButton", { Name = "MonJoueur", AnchorPoint = Vector2.new(0.5, 1), Position = U(0.5, 16, 1, 0), Size = O(244, 48), BackgroundColor3 = Style.Bleu, BorderSizePixel = 0, Text = "" }, page)
	Style.arrondir(mj)
	Style.presser(mj)
	A.trait = cadre(mj, { Name = "Trait", Size = U(0, 52, 1, 0), BackgroundColor3 = Style.Vif })
	Style.arrondir(A.trait)
	A.note = texte(mj, { Name = "Note", Size = U(0, 52, 1, 0), FontFace = Style.Titre, TextSize = 29, TextColor3 = Style.Nuit, ZIndex = 2 })
	A.nom = texte(mj, { Name = "Nom", Position = O(62, 3), Size = U(1, -94, 0, 25), FontFace = Style.Titre, TextSize = 19, TextXAlignment = G, TextTruncate = Enum.TextTruncate.AtEnd })
	A.joueur = texte(mj, { Name = "Resume", Position = O(62, 27), Size = U(1, -94, 0, 15), TextSize = 9.5, TextColor3 = Style.Gris, TextXAlignment = G, TextTruncate = Enum.TextTruncate.AtEnd })
	Style.engrenage(mj, { Position = U(1, -18, 0.5, 0), Size = O(20, 20), ImageColor3 = Style.Gris })
	clic(mj, function()
		Menu.creer()
	end)
	-- Mon niveau : la barre d'XP, le prochain lot, et la route des lots quand on touche
	local nv = creer("TextButton", { Name = "MonNiveau", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = O(236, 70), BackgroundColor3 = Style.Bleu, BorderSizePixel = 0, Text = "" }, page)
	Style.arrondir(nv)
	Style.presser(nv)
	A.niveau = texte(nv, { Name = "Niveau", Position = O(14, 6), Size = O(130, 28), FontFace = Style.Titre, TextSize = 21, TextXAlignment = G })
	A.xp = texte(nv, { Name = "XP", Position = O(14, 32), Size = O(130, 14), TextSize = 10, TextColor3 = Style.Cyan, TextXAlignment = G })
	local rail = cadre(nv, { Name = "Rail", Position = O(14, 52), Size = U(1, -96, 0, 8), BackgroundColor3 = Style.Nuit })
	Style.arrondir(rail, "rond")
	A.barreXP = cadre(rail, { Name = "Plein", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Style.Cyan })
	Style.arrondir(A.barreXP, "rond")
	A.lot = cadre(nv, { Name = "Lot", AnchorPoint = Vector2.new(1, 0.5), Position = U(1, -8, 0.5, 0), Size = O(64, 54), BackgroundColor3 = Style.Nuit })
	Style.arrondir(A.lot)
	clic(nv, function()
		Menu.aller("NIVEAUX")
		PN.ouvrir()
		Menu.actualiser()
	end)
	-- Le défi le plus avancé du jour
	local df = creer("TextButton", { Name = "DefiDuJour", AnchorPoint = Vector2.new(1, 0), Position = U(1, 0, 0, 78), Size = O(236, 62), BackgroundColor3 = Style.Bleu, BorderSizePixel = 0, Text = "" }, page)
	Style.arrondir(df)
	Style.presser(df)
	A.defiIcone = Style.icone(df, "Tir", { Position = U(0, 30, 0.5, 0), Size = O(34, 34), ImageColor3 = Style.Or })
	A.defiNom = texte(df, { Name = "Nom", Position = O(60, 7), Size = U(1, -70, 0, 20), FontFace = Style.Titre, TextSize = 14.5, TextXAlignment = G, TextTruncate = Enum.TextTruncate.AtEnd })
	A.defiCompte = texte(df, { Name = "Compte", Position = O(60, 25), Size = U(1, -72, 0, 14), TextSize = 10, TextColor3 = Style.Gris, TextXAlignment = G })
	local rail2 = cadre(df, { Name = "Rail", Position = O(60, 44), Size = U(1, -74, 0, 7), BackgroundColor3 = Style.Nuit })
	Style.arrondir(rail2, "rond")
	A.defiBarre = cadre(rail2, { Name = "Fait", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Style.Or })
	Style.arrondir(A.defiBarre, "rond")
	clic(df, function()
		Menu.aller("DÉFIS")
	end)
	-- Une image qui sort de l'ombre, à droite de la tuile
	local function photo(b, props)
		local i = creer("ImageLabel", props, b)
		i.Name, i.BackgroundTransparency, i.BorderSizePixel = "Photo", 1, 0
		Style.arrondir(i)
		creer("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.55, 0.25), NumberSequenceKeypoint.new(1, 0) }) }, i)
		return i
	end
	A.stade = photo(jouer, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = U(0, 150, 1, 0), Image = "rbxassetid://" .. Images.VuesStades, ImageRectSize = Vector2.new(336, 166) })
	local function carte(nom, y, x, l, h, icone, titre)
		local b = creer("TextButton", { Name = nom, Position = O(x, y), Size = O(l, h), BackgroundColor3 = Style.Bleu, BorderSizePixel = 0, Text = "" }, col)
		Style.arrondir(b)
		Style.presser(b)
		Style.icone(b, icone, { Position = U(0, 26, 0.5, 0), Size = O(28, 28), ImageColor3 = Style.Vif })
		local t = texte(b, { Name = "Mot", Position = O(50, 0), Size = U(1, -54, 1, 0), FontFace = Style.Titre, TextSize = 18, TextXAlignment = G, Text = T(titre) })
		return b, t
	end
	local c, ct = carte("Carriere", 168, 0, 272, 72, "Coupe", "MODE CARRIÈRE")
	ct.Position, ct.Size, ct.TextSize = O(50, 10), U(1, -54, 0, 28), 21
	A.saison = texte(c, { Name = "Saison", Position = O(50, 36), Size = U(1, -60, 0, 28), TextSize = 11, TextColor3 = Style.Gris, TextXAlignment = G, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true })
	A.adv = Style.blason(c, { Name = "Adversaire", AnchorPoint = Vector2.new(1, 0.5), Position = U(1, -10, 0.5, 0), Size = O(52, 52), Visible = false })
	clic(c, function()
		Menu.aller("CARRIÈRE")
	end)
	local b, bt = carte("Boutique", 250, 0, 131, 72, "Maillot", "BOUTIQUE")
	b.Icone:Destroy() -- la paire du jour à la place du dessin
	bt.Position, bt.Size, bt.TextSize = O(10, 48), U(1, -14, 0, 20), 15
	A.paire = creer("ImageLabel", { Name = "Paire", AnchorPoint = Vector2.new(1, 0), Position = U(1, -6, 0, -4), Size = O(82, 64), BackgroundTransparency = 1, Image = "rbxassetid://" .. Images.CrampAtlas, ImageRectSize = Vector2.new(256, 200) }, b)
	clic(b, function()
		Menu.aller("BOUTIQUE")
	end)
	local d, dt = carte("Progresser", 250, 141, 131, 72, "Niveaux", "PROGRESSER")
	d.Icone.Position, d.Icone.Size = O(28, 27), O(32, 32)
	dt.Position, dt.Size, dt.TextSize = O(10, 48), U(1, -14, 0, 20), 15
	clic(d, function()
		Menu.aller("PROGRESSER")
	end)
	-- Où l'on est, et passer à l'endroit suivant
	local lieu = cadre(page, { Name = "Lieu", AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = O(236, 38), BackgroundTransparency = 0.2 })
	Style.arrondir(lieu)
	A.lieu = texte(lieu, { Name = "Mot", Position = O(42, 0), Size = U(1, -84, 1, 0), FontFace = Style.Titre, TextSize = 15 })
	for i, x in { { "Avant", "‹", 0 }, { "Apres", "›", 1 } } do
		local f = creer("TextButton", { Name = x[1], AnchorPoint = Vector2.new(x[3], 0), Position = UDim2.fromScale(x[3], 0), Size = O(44, 38), BackgroundTransparency = 1, Text = x[2], TextColor3 = Style.Blanc, FontFace = Style.Titre, TextSize = 24 }, lieu)
		clic(f, function()
			Coulisses.suivante(if i == 1 then -1 else 1)
		end)
	end
end
local function page_MonJoueur(j)
	pages["ACCUEIL"].MonJoueur.Visible = j ~= nil
	if j then
		local poste = Profil.parId.Poste[j.Poste]
		local n = Config.note(moi)
		A.note.Text, A.nom.Text = tostring(n), Style.majuscules(moi.DisplayName)
		A.joueur.Text = T(poste.nom) .. " · " .. T(Profil.parId.Corps[j.Corps].nom)
	end
end
local function accueil()
	Style.mettreBlason(A.blason, clubVu.id)
	A.club.Text = clubVu.nom
	A.infos.Text = T(clubVu.ligue.nom) .. "   ·   " .. T("FORCE") .. " " .. Carriere.force(clubVu.id)
	local moiMeme = Profil.lire(moi:GetAttribute("Profil"))
	page_MonJoueur(moiMeme)
	local c = carriere.c
	local p = c and Carriere.prochain(c)
	A.adv.Visible = p ~= nil and p.adv ~= nil
	A.saison.Size = U(1, if A.adv.Visible then -116 else -60, 0, 28)
	if p and p.adv then
		Style.mettreBlason(A.adv, p.adv)
		A.saison.Text = T(p.nom) .. "  ·  " .. Style.club(p.adv).nom
	else
		A.saison.Text = T(if c then "Fin de saison : choisis ton club" else "Joueur ou arbitre : choisis ton métier")
	end
end
-- La scène derrière le menu : rend la caméra, ou nil si rien n'est prêt
function Menu.scene(t)
	local autre = nil
	for eq = 1, 2 do
		local id = workspace:GetAttribute("Club" .. eq)
		if id ~= clubVu.id then
			autre = id
		end
	end
	if autre and Clubs.ecart(Clubs.parId[autre].c1, clubVu.c1) < 0.35 then
		autre = nil
	end
	local cf, angle = Coulisses.image(t, clubVu.id, autre)
	voile.BackgroundTransparency = 1 - (if cf then Coulisses.voile else 0)
	A.lieu.Text = T(Coulisses.nom)
	pages["ACCUEIL"].Lieu.Visible = cf ~= nil
	return cf, angle
end
function Menu.horsScene()
	voile.BackgroundTransparency = 1
	Coulisses.fermer()
end

------------------------------------------------ message bref
local avis = texte(toile, { Name = "Avis", AnchorPoint = Vector2.new(0.5, 1), Position = U(0.5, 0, 1, -18), Size = O(300, 36), BackgroundTransparency = 0, FontFace = Style.Titre, TextSize = 18, TextColor3 = Style.Nuit, Visible = false, ZIndex = 20 })
Style.arrondir(avis)
local nAvis = 0
function Menu.avis(mot, couleur)
	nAvis += 1
	local n = nAvis
	avis.Text, avis.BackgroundColor3, avis.Visible = mot, couleur, true
	task.delay(1.8, function()
		if n == nAvis then
			avis.Visible = false
		end
	end)
end
function Menu.achat(rep)
	Menu.avis(T(if rep == "Oui" then "C'est à toi !" else "Pas assez de pièces"), if rep == "Oui" then Style.Vif else Style.Rouge)
	Style.jouer(if rep == "Oui" then "Achat" else "Refus", 0.6)
end

------------------------------------------------ mise à jour
local function duree(s)
	local j, h, m = s // 86400, s % 86400 // 3600, s % 3600 // 60
	return if j > 0 then string.format("%d %s %02d h", j, T("j"), h) else string.format("%02d:%02d:%02d", h, m, s % 60)
end
function Menu.actualiser()
	accueil()
	local function att(c, d)
		local v = moi:GetAttribute(c)
		return if v == nil then d else v
	end
	pieces.Text = milliers(att("Pieces", 0))
	local nv, dans, besoin = Niveaux.de(att("XP", 0))
	A.niveau.Text, A.xp.Text = T("NIVEAU") .. " " .. nv, if besoin == 0 then "MAX" else dans .. " / " .. besoin .. " XP"
	A.barreXP.Size = UDim2.fromScale(if besoin == 0 then 1 else dans / besoin, 1)
	if A.lotVu ~= nv then -- le prochain lot, en image
		A.lotVu = nv
		for _, o in A.lot:GetChildren() do
			if o.Name == "Image" then
				o:Destroy()
			end
		end
		Lots.image(A.lot, Niveaux.lot(math.min(nv + 1, Niveaux.Max)), UDim2.fromScale(0.5, 0.5), 38)
	end
	if actuelle == "NIVEAUX" then
		PN.dessiner()
	end
	note.Text = tostring(Config.note(moi))
	for id, x in talents do
		local n = att("T" .. id, 0)
		local v = Config.qualite(moi, id)
		x.val.Text, x.val.TextColor3, F[id].v.Text, F[id].v.TextColor3 = tostring(v), Style.valeur(v), tostring(v), Style.valeur(v)
		for k, c in x.crans do
			c.BackgroundColor3 = if k <= n then Style.Vif else Style.Acier
		end
		local max = n >= Config.NiveauMax
		x.m.Text = if max then T("MAX") else milliers(Config.prixTalent(n))
		x.sou.Visible, x.m.Position, x.m.Size = not max, O(if max then 0 else 26, 0), U(1, if max then 0 else -30, 1, 0)
		x.b.BackgroundColor3 = if max or att("Pieces", 0) < Config.prixTalent(n) then Style.Gris else Style.Or
	end
	F.note.Text, F.nom.Text, F.halo.Color = tostring(Config.note(moi)), Style.majuscules(moi.DisplayName), ColorSequence.new(clubVu.c1:Lerp(Style.Nuit, 0.2))
	Style.mettreBlason(F.blason, clubVu.id)
	local pj = Profil.lire(moi:GetAttribute("Profil")) or Profil.Defaut
	F.poste.Text = T(Profil.parId.Poste[pj.Poste].nom)
	for _, t in Config.Talents do
		local mot = T(t.nom)
		F[t.id].m.Text = string.sub(mot, 1, (utf8.offset(mot, 4) or #mot + 1) - 1)
	end
	local st = workspace:GetAttribute("StadeDuMatch")
	for i, s in Stades.Liste do
		if s.id == st then
			A.stade.ImageRectOffset = Vector2.new((i - 1) % 3 * 341, (i - 1) // 3 * 212 + 20)
		end
	end
	A.paire.ImageRectOffset = Vector2.new(Config.vitrine(os.time()).Jour[1].n % 4 * 256, Config.vitrine(os.time()).Jour[1].n // 4 * 200)
	local plusLoin = -1
	local jour = os.time() // 86400
	for i, d in Config.defisDuJour(os.time()) do
		local x = defis[i]
		local n = if att("DefiJour", 0) == jour then math.min(d.n, att("Defi" .. i, 0)) else 0
		local fini = n >= d.n
		x.nom.Text, x.gain.Text = T(d.nom), "+" .. d.gain
		Style.changerIcone(x.icone, DICONES[d.id])
		x.bord.Color = if fini then Style.Vif else Style.Or
		if not fini and n / d.n > plusLoin then
			plusLoin = n / d.n
			Style.changerIcone(A.defiIcone, DICONES[d.id])
			A.defiNom.Text, A.defiCompte.Text, A.defiBarre.Size = T(d.nom), n .. " / " .. d.n .. "   ·   +" .. d.gain .. " " .. T("crédits"), UDim2.fromScale(n / d.n, 1)
		end
		x.compte.Text = if fini then T("RÉUSSI") else n .. " / " .. d.n
		x.compte.TextColor3, x.barre.BackgroundColor3 = if fini then Style.Vif else Style.Blanc, if fini then Style.Vif else Style.Or
		x.barre.Size = UDim2.fromScale(n / d.n, 1)
	end
	if plusLoin < 0 then
		A.defiNom.Text, A.defiCompte.Text, A.defiBarre.Size = T("Défis du jour terminés"), T("RÉUSSI"), UDim2.fromScale(1, 1)
	end
	defisFin.Text = T("Change dans") .. " " .. duree(86400 - os.time() % 86400)
	if actuelle == "STADES" then
		local choix = att("Stade", "")
		local s = Stades.parId[if choix ~= "" then choix else workspace:GetAttribute("StadeDuMatch")]
		stNom.Text, stQuoi.Text = T(if s then s.nom else ""), T(if s then s.quoi else "")
		for id, x in stCartes do
			x.bord.Enabled = id == choix
		end
	end
	if actuelle ~= "BOUTIQUE" then
		return
	end
	for _, x in parId do
		local eu, mis = etat(x.rayon, x.a)
		x.bord.Enabled = x.a == articleVu
		x.prix.Text = if mis then T("ÉQUIPÉ") elseif eu then T("POSSÉDÉ") elseif x.a.rang == "Exclusif" then x.a.prix .. " ROBUX" elseif x.a.rang == "Niveau" then T("NIVEAU") .. " " .. x.a.niveau else milliers(x.a.prix)
		x.prix.TextColor3 = if mis then Style.Vif elseif eu then Style.Blanc elseif x.a.rang == "Niveau" then Style.Cyan elseif x.a.rang == "Exclusif" or att("Pieces", 0) >= x.a.prix then Style.Or else Style.Gris
	end
	if articleVu then
		local eu, mis = etat(rayonVu, articleVu)
		if rayonVu == "Drib" then
			mis = moi:GetAttribute("Drib" .. caseVue) == articleVu.id
			for i, x in cases do
				local d = Dribbles.parId[moi:GetAttribute("Drib" .. i)] or Dribbles.Liste[i]
				x.m.Text, x.bord.Enabled = Style.majuscules(T(d.court)), i == caseVue
			end
		end
		local robux = articleVu.rang == "Exclusif"
		local peut = eu or (robux and articleVu.passe > 0) or (not robux and articleVu.rang ~= "Niveau" and att("Pieces", 0) >= articleVu.prix)
		vAcheterMot.Text = if mis then T("ÉQUIPÉ") elseif eu then (if rayonVu == "Drib" then T("METTRE SUR LE BOUTON") .. " " .. caseVue else T("ÉQUIPER")) elseif robux then (if articleVu.passe > 0 then articleVu.prix .. " ROBUX" else T("BIENTÔT") .. " · " .. articleVu.prix .. " ROBUX") elseif articleVu.rang == "Niveau" then T("NIVEAU") .. " " .. articleVu.niveau else T("ACHETER") .. "  ·  " .. milliers(articleVu.prix)
		vAcheter.BackgroundColor3 = if mis then Style.Acier elseif not peut then Style.Gris elseif robux then Style.Or elseif eu then Style.Blanc else Style.Vif
		vAcheterMot.TextColor3 = if mis then Style.Blanc else Style.Nuit
	end
	local v = Config.vitrine(os.time())
	if compteARebours.Jour then
		if vitrineJour ~= os.time() // 86400 then
			rayonner("Crampons")
			return
		end
		compteARebours.Jour.Text = T("Change dans") .. " " .. duree(v.finJour)
		compteARebours.Semaine.Text = T("Change dans") .. " " .. duree(v.finSemaine)
	end
end
function Menu.match()
	local l, mien, a = occupants(), moi:GetAttribute("Place") or 0, autres()
	local seul = a[1] + a[2] == 0
	seulMot.Visible = seul
	if seul then
		campVu = 1
	end
	for eq = 1, 2 do
		local x = camps[eq]
		x.b.Visible = not seul
		local c = Style.club(workspace:GetAttribute("Club" .. eq))
		x.n.Text, x.trait.Visible, x.b.BackgroundColor3 = c.nom, eq == campVu, if eq == campVu then Style.Acier else Style.Bleu
		x.q.Text = a[eq] .. "/" .. NB
		Style.mettreBlason(x.e, c.id)
		local c1, c2 = Style.couleurs(eq)
		if seul then
			c1, c2 = clubVu.c1, clubVu.c2
		end
		for i = 1, NB do
			local id = (eq - 1) * NB + i
			local p, qui = places[id], l[id] or ""
			local pris, choisi = qui ~= "" and qui ~= moi.Name, i == posteVu
			p.b.Visible = eq == campVu
			local actif = choisi and not pris
			p.m.ImageColor3, p.dos.BackgroundColor3, p.num.TextColor3 = c1, c1, if Clubs.ecart(c1, c2) > 0.5 then c2 else Style.encre(c1)
			p.n.Text = if pris then qui elseif choisi then Style.majuscules(moi.DisplayName) else "+ " .. Style.majuscules(T(Config.Postes[i].nom))
			p.n.TextSize = math.min(8.5, 148 / (utf8.len(p.n.Text) or 16))
			p.n.TextColor3, p.fn.BackgroundColor3 = if actif then Style.Nuit else Style.Blanc, if actif then Style.Vif elseif pris then Style.Acier else Style.Nuit
			p.bord.BackgroundColor3, p.bord.BackgroundTransparency = if actif then Style.Vif else Style.Blanc, if actif then 0.1 else 0.6
			p.m.Size = if actif then O(52, 52) else O(44, 44)
			-- Une vraie personne : son avatar à la place du maillot
			local autre = pris and Players:FindFirstChild(qui)
			local qui2 = if autre then autre.UserId else 0
			p.tete.Visible, p.m.Visible, p.num.Visible, p.dos.Visible = qui2 > 0, qui2 <= 0, qui2 <= 0, qui2 <= 0
			if qui2 > 0 and p.qui ~= qui2 then
				p.qui, p.tete.Image = qui2, "rbxthumb://type=AvatarBust&id=" .. qui2 .. "&w=150&h=150"
			end
		end
	end
	quitter.Visible = mien > 0
	poserPlaces()
end
------------------------------------------------ CRÉE TON JOUEUR : la première chose qu'on voit, une seule fois
pages["JOUEUR"] = cadre(pageDe, { Name = "JOUEUR", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
onglets["JOUEUR"] = { t = creer("TextLabel", { Visible = false }, nil), s = cadre(nil, { Visible = false }) }
local titreJoueur = texte(toile, { Name = "TitreJoueur", Position = O(240, 0), Size = O(400, 46), FontFace = Style.Titre, TextSize = 21, TextXAlignment = G, Visible = false, Text = T("CRÉE TON JOUEUR") })
local function seule(oui) -- pendant la création, rien d'autre à toucher en haut
	Menu.creation = oui
	titreJoueur.Visible, bourse.Visible = oui, not oui
	for _, b in toile:GetChildren() do
		if string.find(b.Name, "^Onglet") and b.Name ~= "OngletACCUEIL" then
			b.Visible = not oui
		end
	end
end
local PJ = require(script.Parent:WaitForChild("PageJoueur"))(pages["JOUEUR"], vue3D, function(p)
	if p then
		Action:FireServer("Profil", p)
		moi:SetAttribute("Profil", Profil.ecrire(p)) -- tout de suite à l'écran ; le serveur confirme
		posteVu = Profil.parId.Poste[p.Poste].places[1]
		montrerClub()
		Menu.avis(T("Ton joueur est prêt !"), Style.Vif)
	end
	seule(false)
	Menu.aller("ACCUEIL")
end)
Menu.pageJoueur = PJ
function Menu.creer()
	PJ.ouvrir(Profil.lire(moi:GetAttribute("Profil")), moi:GetAttribute("Club"))
	seule(true)
	Menu.aller("JOUEUR")
end
function Menu.profil() -- la sauvegarde est lue : nouveau joueur, on lui pose les questions
	local s = moi:GetAttribute("Profil")
	local p = Profil.lire(s)
	if p then
		if not Menu.profilVu then
			posteVu = Profil.parId.Poste[p.Poste].places[1]
		end
		Menu.profilVu = true
		montrerClub()
	elseif s == "" and not Menu.creation then
		Menu.creer()
	end
end
function Menu.fini() -- profil arrivé : retrouve le club habituel
	local c = Clubs.parId[moi:GetAttribute("Club")]
	if c then
		clubVu, ligueVue = c, c.ligue
		carriere.choisir(c)
		montrerLigue()
		montrerClub()
	end
end
local derniereImage = 0
function Menu.image(t) -- les modèles 3D tournent doucement
	fond.Visible = Menu.vuePoste() == nil and not Menu.stades() and actuelle ~= "ACCUEIL" -- le stade en clair derrière les postes
	ombre.Visible = actuelle == "ACCUEIL"
	if not Menu.ouvert then
		return
	end
	local dt = math.clamp(t - derniereImage, 0, 0.1)
	derniereImage = t
	if actuelle == "JOUEUR" then
		PJ.image(t, dt)
	elseif actuelle == "ACCUEIL" and Corps.pret() and A.pied.v.Parent.Visible then
		tourner(A.pied, t, 0.25 + math.sin(t * 0.4) * 0.3)
	elseif actuelle == "PROGRESSER" and Corps.pret() then
		tourner(F.pied, t, 0.3 + math.sin(t * 0.5) * 0.25)
	elseif actuelle == "MATCH" then
		if not mannequin and Corps.pret() then
			montrerClub()
		end
		if mannequin then
			local a = math.sin(t * 0.5) * 0.5
			sceneCam.CFrame = CFrame.lookAt(V(math.sin(a) * 13.6, 3.5, -math.cos(a) * 13.6), V(0, 3.05, 0))
		end
	elseif actuelle == "BOUTIQUE" and danseur and gScene.Visible and articleVu then
		local nom, g = articleVu.id, Dribbles.parId[articleVu.id]
		local dur = Gestes.Liste[nom][1]
		local u = t % (dur + 0.9)
		Corps.poser(danseur, Gestes.montrer(nom, u, t))
		balleG.Transparency = if g then 0 else 1
		if g then
			local k = math.clamp(u / dur, 0, 1)
			local s = math.sin(k * math.pi)
			balleG.CFrame = CFrame.new(if g.mode == "cote" then 0.4 + s * 1.3 else 0.4, 0.5 + s * (g.saut or 0) * 0.45, -1.9 + (if g.mode == "arriere" then s * 1.6 elseif g.saut then 0 else -s * 0.9))
		end
	elseif actuelle == "BOUTIQUE" and articleVu and rayonVu == "Crampons" and chaussures[articleVu.id] then
		local a = t * 0.7
		local c = chaussures[articleVu.id].CFrame.Position
		vCam.CFrame = CFrame.lookAt(c + V(math.cos(a) * 2.5, 0.85 + math.sin(t * 0.4) * 0.35, math.sin(a) * 2.5), c)
	end
end
montrerLigue()
montrerClub()
rayonner("Crampons")
etape(1)
T.quand(function() -- autre langue : ce qui se compose de plusieurs mots se réécrit
	retour.Mot.Text = "‹  " .. T("CHANGER DE CLUB")
	validerMot.Text = T(if choix.Visible then "CHOISIR CE CLUB" else "JOUER")
	montrerLigue()
	montrerClub()
	montrerArticle()
	montrerMetier(metier)
	Menu.actualiser()
	Menu.match()
end)
-- À la manette : L1 et R1 changent de page, B revient en arrière
local ORDRE = { "ACCUEIL", "MATCH", "CARRIÈRE", "STADES", "ENTRAÎNEMENT", "BOUTIQUE", "DÉFIS", "PROGRESSER", "AIDE", "RÉGLAGES" }
function Menu.tourner(s)
	if Menu.creation then
		return
	end
	Style.jouer("Onglet", 0.5)
	Menu.aller(ORDRE[(table.find(ORDRE, actuelle) - 1 + s) % #ORDRE + 1])
end
function Menu.reculer()
	if Menu.creation then
		if not PJ.reculer() and not PJ.premier then
			seule(false)
			Menu.aller("ACCUEIL")
		end
		Style.jouer("Clic", 0.4)
		return
	end
	if actuelle == "MATCH" and compo.Visible then
		etape(1)
	elseif actuelle == "CARRIÈRE" and metier then
		montrerMetier(nil)
	elseif actuelle ~= "ACCUEIL" then
		Menu.aller("ACCUEIL")
	elseif (moi:GetAttribute("Place") or 0) > 0 or moi:GetAttribute("Siffle") then
		Menu.ouvrir(false)
	else
		return
	end
	Style.jouer("Clic", 0.4)
end
function Menu.page()
	return pages[actuelle], if actuelle == "JOUEUR" then "Suivant" elseif actuelle == "MATCH" and choix.Visible then "Go" else "Jouer"
end
Menu.aller("ACCUEIL")
function Menu.ouvrir(oui)
	gui.Enabled = oui
	Menu.ouvert = oui
	if oui then
		Menu.aller(actuelle)
		Menu.actualiser()
		if compo.Visible then
			etape(2)
		end
	end
end
return Menu
