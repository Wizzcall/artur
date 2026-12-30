-- Menu : choisir son poste sur le terrain, progresser, boutique, aide.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local T = require(Shared:WaitForChild("Textes"))
local Style = require(script.Parent:WaitForChild("Style"))
local Players = game:GetService("Players")
local moi = Players.LocalPlayer
local Action = game:GetService("ReplicatedStorage"):WaitForChild("Action")
local creer, cadre, texte = Style.creer, Style.cadre, Style.texte
local U, O = UDim2.new, UDim2.fromOffset
local G, D = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local Menu = {}
local gui = creer("ScreenGui", { Name = "Menu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 8, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, moi:WaitForChild("PlayerGui"))
Menu.gui = gui
local fond = cadre(gui, { Name = "Fond", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Style.Nuit, Active = true })
creer("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(0.4, 0.3), NumberSequenceKeypoint.new(1, 0.5) }) }, fond)
local toile = cadre(gui, { Name = "Toile", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(820, 380), BackgroundTransparency = 1 })
local ech = creer("UIScale", {}, toile)
function Menu.ajuster(vue)
	ech.Scale = math.min(vue.X / 844, vue.Y / 390)
end

------------------------------------------------ colonne de gauche : titre et onglets
texte(toile, { Name = "Titre1", Position = O(14, 4), Size = O(200, 44), FontFace = Style.Titre, TextSize = 46, TextXAlignment = G, Text = "NOVA" })
texte(toile, { Name = "Titre2", Position = O(14, 44), Size = O(200, 36), FontFace = Style.Titre, TextSize = 31, TextXAlignment = G, TextColor3 = Style.Vif, Text = "FOOTBALL" })
local pages, onglets = {}, {}
local actuelle = "JOUER"
local pageDe = cadre(toile, { Name = "Pages", Position = O(212, 0), Size = O(608, 380), BackgroundTransparency = 1 })
function Menu.aller(nom)
	actuelle = nom
	for n, p in pages do
		p.Visible = n == nom
		local o = onglets[n]
		o.b.BackgroundColor3, o.b.BackgroundTransparency = if n == nom then Style.Vif else Style.Bleu, if n == nom then 0 else 0.25
		o.t.TextColor3, o.i.ImageColor3 = if n == nom then Style.Nuit else Style.Blanc, if n == nom then Style.Nuit else Style.Blanc
	end
end
for i, x in { { "JOUER", "Jouer" }, { "PROGRESSER", "Niveaux" }, { "BOUTIQUE", "Maillot" }, { "AIDE", "Coupe" } } do
	pages[x[1]] = cadre(pageDe, { Name = x[1], Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
	local b, t = Style.bouton(toile, { Name = "Onglet" .. x[1], Position = O(14, 96 + (i - 1) * 50), Size = O(178, 43) }, T(x[1]), 20)
	t.Position, t.Size, t.TextXAlignment = O(48, 0), U(1, -50, 1, 0), G
	onglets[x[1]] = { b = b, t = t, i = Style.icone(b, x[2], { Position = U(0, 26, 0.5, 0), Size = O(24, 24) }) }
	b.Activated:Connect(function()
		Style.jouer("Clic", 0.4)
		Menu.aller(x[1])
	end)
end
local bourse = cadre(toile, { Name = "Bourse", Position = O(14, 336), Size = O(178, 36), BackgroundTransparency = 0.15 })
Style.arrondir(bourse, 6)
Style.icone(bourse, "Piece", { Position = U(0, 22, 0.5, 0), Size = O(26, 26), ImageColor3 = Style.Or })
local pieces = texte(bourse, { Name = "Nombre", Position = O(44, 0), Size = U(1, -56, 1, 0), FontFace = Style.Titre, TextSize = 22, TextXAlignment = G, TextColor3 = Style.Or })

------------------------------------------------ JOUER : la carte du joueur et le terrain
local P = pages["JOUER"]
local carte = cadre(P, { Name = "Carte", Position = O(0, 4), Size = O(166, 236), BackgroundColor3 = Style.Blanc })
Style.arrondir(carte, 10)
creer("UIGradient", { Rotation = 65, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 226, 140)), ColorSequenceKeypoint.new(0.45, Color3.fromRGB(196, 138, 40)), ColorSequenceKeypoint.new(0.55, Color3.fromRGB(255, 238, 178)), ColorSequenceKeypoint.new(1, Color3.fromRGB(168, 108, 24)) }) }, carte)
local coeur = cadre(carte, { Position = O(4, 4), Size = U(1, -8, 1, -8), BackgroundColor3 = Style.Blanc })
Style.arrondir(coeur, 8)
Style.degrade(coeur, Color3.fromRGB(48, 38, 20), Color3.fromRGB(16, 14, 14))
local note = texte(carte, { Name = "Note", Position = O(12, 8), Size = O(60, 44), FontFace = Style.Titre, TextSize = 44, TextColor3 = Style.Or, TextXAlignment = G })
local posteMot = texte(carte, { Name = "Poste", Position = O(14, 52), Size = O(60, 20), FontFace = Style.Titre, TextSize = 18, TextColor3 = Style.Or, TextXAlignment = G, Text = "BU" })
local photo = creer("ImageLabel", { Name = "Photo", Position = O(48, 14), Size = O(110, 110), BackgroundTransparency = 1 }, carte)
task.spawn(function()
	local ok, url = pcall(function()
		return Players:GetUserThumbnailAsync(moi.UserId, Enum.ThumbnailType.AvatarBust, Enum.ThumbnailSize.Size420x420)
	end)
	if ok then
		photo.Image = url
	end
end)
local bandeNom = cadre(carte, { Position = O(4, 122), Size = U(1, -8, 0, 26), BackgroundColor3 = Style.Or })
texte(bandeNom, { Name = "Nom", Position = O(6, 0), Size = U(1, -12, 1, 0), FontFace = Style.Titre, TextSize = 18, TextColor3 = Style.Nuit, Text = string.upper(moi.DisplayName), TextTruncate = Enum.TextTruncate.AtEnd })
local ABREGES = { Vitesse = "VIT", Tir = "TIR", Passe = "PAS", Dribble = "DRI", Defense = "DEF", Endurance = "END" }
local chiffres = {}
for i, t in Config.Talents do
	local x, y = 14 + (i - 1) % 2 * 74, 152 + math.floor((i - 1) / 2) * 25
	chiffres[t.id] = texte(carte, { Name = t.id, Position = O(x, y), Size = O(28, 24), FontFace = Style.Titre, TextSize = 20, TextXAlignment = G })
	texte(carte, { Position = O(x + 30, y), Size = O(34, 24), FontFace = Style.Titre, TextSize = 14, TextColor3 = Style.Or, TextXAlignment = G, Text = ABREGES[t.id] })
end
local stats = cadre(P, { Name = "Stats", Position = O(0, 248), Size = O(166, 52), BackgroundTransparency = 0.15 })
Style.arrondir(stats, 6)
local compteurs = {}
for i, x in { { "Buts", "Buts" }, { "Passes", "Passes" }, { "Victoires", "Victoires" } } do
	compteurs[x[1]] = texte(stats, { Name = x[1], Position = UDim2.fromScale((i - 1) / 3, 0.06), Size = UDim2.fromScale(1 / 3, 0.56), FontFace = Style.Titre, TextSize = 21 })
	texte(stats, { Position = UDim2.fromScale((i - 1) / 3, 0.6), Size = UDim2.fromScale(1 / 3, 0.3), TextSize = 10, TextColor3 = Style.Gris, Text = T(x[2]) })
end
local jouer, jouerMot = Style.bouton(P, { Name = "Go", Position = O(0, 308), Size = O(166, 64) }, T("JOUER MAINTENANT"), 21)

local tete = cadre(P, { Name = "Tete", Position = O(180, 4), Size = O(428, 40), BackgroundTransparency = 0.1 })
Style.arrondir(tete, 6)
local cotes = {}
for eq = 1, 2 do
	local g = eq == 1
	cotes[eq] = {
		b = Style.blason(tete, { Position = if g then O(6, 3) else U(1, -40, 0, 3), Size = O(34, 34) }),
		n = texte(tete, { Name = "Club" .. eq, Position = if g then O(46, 0) else U(1, -186, 0, 0), Size = O(140, 40), FontFace = Style.Titre, TextSize = 18, TextXAlignment = if g then G else D }),
	}
end
local score = texte(tete, { Name = "Score", Position = U(0.5, -40, 0, 0), Size = O(80, 40), FontFace = Style.Titre, TextSize = 25, TextColor3 = Style.Vif })
local terrain = cadre(P, { Name = "Terrain", Position = O(180, 50), Size = O(428, 322), BackgroundColor3 = Color3.fromRGB(34, 112, 54), ClipsDescendants = true })
Style.arrondir(terrain, 6)
for i = 0, 9, 2 do
	cadre(terrain, { Position = UDim2.fromScale(i / 10, 0), Size = UDim2.fromScale(0.1, 1), BackgroundColor3 = Color3.fromRGB(42, 128, 62) })
end
local lignes = cadre(terrain, { Position = O(8, 8), Size = U(1, -16, 1, -16), BackgroundTransparency = 1 })
Style.contour(lignes, Style.Blanc, 1.5, 0.35)
cadre(lignes, { Position = UDim2.fromScale(0.5, 0), Size = U(0, 1.5, 1, 0), BackgroundTransparency = 0.35, BackgroundColor3 = Style.Blanc })
local rond = cadre(lignes, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(80, 80), BackgroundTransparency = 1 })
Style.arrondir(rond, "rond")
Style.contour(rond, Style.Blanc, 1.5, 0.35)
for _, x in { 0, 1 } do
	local s = cadre(lignes, { AnchorPoint = Vector2.new(x, 0.5), Position = UDim2.fromScale(x, 0.5), Size = U(0.15, 0, 0.54, 0), BackgroundTransparency = 1 })
	Style.contour(s, Style.Blanc, 1.5, 0.35)
end
texte(terrain, { Name = "Consigne", AnchorPoint = Vector2.new(0.5, 1), Position = U(0.5, 0, 1, -9), Size = O(150, 18), BackgroundTransparency = 0.25, BackgroundColor3 = Style.Nuit, TextSize = 12, Text = T("Choisis ton poste"), ZIndex = 5 })
local places = {}
for id = 1, 14 do
	local eq, p = if id <= 7 then 1 else 2, Config.Postes[(id - 1) % 7 + 1]
	local s = if eq == 1 then 1 else -1
	-- Chaque équipe occupe sa moitié
	local avance = ((p.z + 1) / 1.3) * 0.39 + 0.07
	local x = if eq == 1 then avance else 1 - avance
	local b = creer("TextButton", { Name = "Place" .. id, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.48 + p.x * 0.5 * s), Size = O(40, 40), BackgroundColor3 = Style.Blanc, BorderSizePixel = 0, Text = "", AutoButtonColor = true, ZIndex = 4 }, terrain)
	Style.arrondir(b, "rond")
	local bord = Style.contour(b, Style.Blanc, 2)
	local m = texte(b, { Name = "Poste", Size = UDim2.fromScale(1, 1), FontFace = Style.Titre, TextSize = 18, Text = p.id, ZIndex = 5 })
	local n = texte(b, { Name = "Nom", AnchorPoint = Vector2.new(0.5, 0), Position = U(0.5, 0, 1, 1), Size = O(74, 13), TextSize = 10, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 5 })
	creer("UIStroke", { Color = Style.Nuit, Thickness = 1.2 }, n)
	places[id] = { b = b, bord = bord, m = m, n = n }
	b.Activated:Connect(function()
		Style.jouer("Clic", 0.4)
		if moi:GetAttribute("Place") == id then
			Menu.ouvrir(false)
		else
			Action:FireServer("Entrer", id)
		end
	end)
end
local function occupants()
	return string.split(workspace:GetAttribute("Places") or "", ",")
end
-- Le meilleur poste libre : l'équipe la moins remplie, devant d'abord
local function meilleur()
	local l = occupants()
	local n = { 0, 0 }
	for id = 1, 14 do
		n[if id <= 7 then 1 else 2] += if (l[id] or "") ~= "" then 1 else 0
	end
	local eq = if n[1] == n[2] then math.random(1, 2) elseif n[1] < n[2] then 1 else 2
	for _, poste in { 7, 4, 5, 6, 2, 3, 1 } do
		local id = (eq - 1) * 7 + poste
		if (l[id] or "") == "" then
			return id
		end
	end
	return nil
end
Menu.meilleur = meilleur
jouer.Activated:Connect(function()
	Style.jouer("Clic", 0.4)
	if (moi:GetAttribute("Place") or 0) > 0 then
		Menu.ouvrir(false)
	else
		local id = meilleur()
		if id then
			Action:FireServer("Entrer", id)
		end
	end
end)
local quitter = Style.bouton(toile, { Name = "Quitter", Position = O(14, 296), Size = O(178, 34), Visible = false, BackgroundTransparency = 0.1 }, T("QUITTER LE TERRAIN"), 15, Style.Rouge, Style.Blanc)
quitter.Activated:Connect(function()
	Action:FireServer("Sortir")
end)

------------------------------------------------ PROGRESSER
local Q = pages["PROGRESSER"]
local talents = {}
for i, t in Config.Talents do
	local c = cadre(Q, { Name = t.id, Position = O((i - 1) % 2 * 308, 4 + math.floor((i - 1) / 2) * 124), Size = O(300, 116), BackgroundTransparency = 0.12 })
	Style.arrondir(c, 8)
	texte(c, { Position = O(16, 8), Size = O(180, 28), FontFace = Style.Titre, TextSize = 24, TextXAlignment = G, Text = T(t.nom) })
	texte(c, { Position = O(16, 36), Size = O(270, 16), TextSize = 12, TextColor3 = Style.Gris, TextXAlignment = G, Text = T(t.quoi) })
	local val = texte(c, { Name = "Valeur", AnchorPoint = Vector2.new(1, 0), Position = U(1, -14, 0, 4), Size = O(60, 36), FontFace = Style.Titre, TextSize = 32, TextColor3 = Style.Vif, TextXAlignment = D })
	local crans = {}
	for k = 1, Config.NiveauMax do
		crans[k] = cadre(c, { Position = O(16 + (k - 1) * 15, 72), Size = O(12, 26), BackgroundColor3 = Style.Acier })
		Style.arrondir(crans[k], 2)
	end
	local b, m = Style.bouton(c, { Name = "Monter", AnchorPoint = Vector2.new(1, 1), Position = U(1, -14, 1, -14), Size = O(108, 34) }, "", 18, Style.Or)
	b.Activated:Connect(function()
		Action:FireServer("Acheter", "Talent", t.id)
	end)
	talents[t.id] = { val = val, crans = crans, b = b, m = m }
end

------------------------------------------------ BOUTIQUE
local B = pages["BOUTIQUE"]
local articles = {}
for i, r in Config.Rayons do
	local y = 2 + (i - 1) * 126
	texte(B, { Position = O(2, y), Size = O(300, 24), FontFace = Style.Titre, TextSize = 19, TextColor3 = Style.Cyan, TextXAlignment = G, Text = T(r.nom) })
	local n = #r.articles
	local l = (608 - (n - 1) * 8) / n
	for k, a in r.articles do
		local c = creer("TextButton", { Name = a.id, Position = O((k - 1) * (l + 8), y + 26), Size = O(l, 92), BackgroundColor3 = Style.Nuit, BackgroundTransparency = 0.12, BorderSizePixel = 0, Text = "", AutoButtonColor = true }, B)
		Style.arrondir(c, 8)
		local bord = Style.contour(c, Style.Vif, 2)
		local pastille = cadre(c, { AnchorPoint = Vector2.new(0.5, 0), Position = U(0.5, 0, 0, 7), Size = O(36, 36), BackgroundColor3 = Style.Blanc })
		Style.arrondir(pastille, "rond")
		if a.c then
			Style.degrade(pastille, a.c[1], a.c[2], 60)
		else
			Style.degrade(pastille, Style.Cyan, Style.Acier, 60)
		end
		Style.icone(pastille, if r.id == "Effet" then "Tir" elseif r.id == "Joie" then "Coupe" else "Tacle", { Size = UDim2.fromScale(0.68, 0.68), ImageColor3 = if a.c and a.c[2].R + a.c[2].G + a.c[2].B < 1 then Style.Blanc else Style.Nuit })
		texte(c, { Position = O(4, 45), Size = U(1, -8, 0, 18), TextSize = 11, TextWrapped = true, Text = T(a.nom) })
		local prix = texte(c, { Name = "Prix", AnchorPoint = Vector2.new(0.5, 1), Position = U(0.5, 0, 1, -5), Size = O(l - 10, 22), FontFace = Style.Titre, TextSize = 16 })
		table.insert(articles, { r = r.id, a = a, bord = bord, prix = prix, c = c })
		c.Activated:Connect(function()
			Action:FireServer("Acheter", r.id, a.id)
		end)
	end
end

------------------------------------------------ AIDE
for i, x in {
	{ "Tir", "TIR", "Garde le doigt sur TIR pour charger, glisse-le pour viser, lâche pour frapper." },
	{ "Passe", "PASSE", "Pousse le joystick vers un coéquipier, puis PASSE. CENTRE l'envoie en l'air." },
	{ "Dribble", "DRIBBLE", "DRIBBLE te décale d'un coup : on ne peut plus te tacler un instant." },
	{ "Tacle", "TACLE", "TACLE de face, GLISSADE de loin. Par derrière, c'est faute !" },
	{ "Maillot", "APPEL", "APPEL : tes coéquipiers te passent la balle." },
	{ "Piece", "PROGRESSER", "Marque, passe, défends : tout rapporte des pièces pour progresser." },
} do
	local c = cadre(pages["AIDE"], { Position = O(0, 4 + (i - 1) * 62), Size = O(608, 56), BackgroundTransparency = 0.12 })
	Style.arrondir(c, 8)
	Style.icone(c, x[1], { Position = U(0, 34, 0.5, 0), Size = O(38, 38), ImageColor3 = Style.Vif })
	texte(c, { Position = O(68, 0), Size = O(120, 56), FontFace = Style.Titre, TextSize = 21, TextXAlignment = G, Text = T(x[2]) })
	texte(c, { Position = O(190, 0), Size = O(406, 56), TextSize = 13, TextWrapped = true, TextXAlignment = G, Text = T(x[3]) })
end

------------------------------------------------ message bref (achats)
local avis = texte(toile, { Name = "Avis", AnchorPoint = Vector2.new(0.5, 1), Position = U(0.62, 0, 1, -6), Size = O(260, 34), BackgroundTransparency = 0, FontFace = Style.Titre, TextSize = 18, TextColor3 = Style.Nuit, Visible = false, ZIndex = 20 })
Style.arrondir(avis, 6)
local nAvis = 0
function Menu.achat(rep)
	nAvis += 1
	local n = nAvis
	avis.Text, avis.BackgroundColor3, avis.Visible = T(if rep == "Oui" then "C'est à toi !" else "Pas assez de pièces"), if rep == "Oui" then Style.Vif else Style.Rouge, true
	Style.jouer("Clic", 0.6, if rep == "Oui" then 1.25 else 0.7)
	task.delay(1.6, function()
		if n == nAvis then
			avis.Visible = false
		end
	end)
end

------------------------------------------------ mise à jour
local function milliers(n)
	return (string.gsub(tostring(n), "(%d)(%d%d%d)$", "%1 %2"))
end
Menu.milliers = milliers
function Menu.actualiser()
	local function att(c, d)
		local v = moi:GetAttribute(c)
		return if v == nil then d else v
	end
	pieces.Text = milliers(att("Pieces", 0))
	note.Text = tostring(Config.note(moi))
	for id, t in chiffres do
		t.Text = tostring(60 + math.floor(att("T" .. id, 0) * 3.9))
	end
	for c, t in compteurs do
		t.Text = tostring(att(c, 0))
	end
	for id, x in talents do
		local n = att("T" .. id, 0)
		x.val.Text = tostring(60 + math.floor(n * 3.9))
		for k, c in x.crans do
			c.BackgroundColor3 = if k <= n then Style.Vif else Style.Acier
		end
		local max = n >= Config.NiveauMax
		x.m.Text = if max then T("MAX") else "+1   " .. milliers(Config.prixTalent(n))
		x.b.BackgroundColor3 = if max or att("Pieces", 0) < Config.prixTalent(n) then Style.Gris else Style.Or
	end
	local possede = string.split(att("Possede", ""), ",")
	for _, x in articles do
		local a = x.a
		local eu, mis = a.prix == 0 or table.find(possede, a.id) ~= nil, att(x.r, "") == a.id
		x.bord.Enabled = mis
		x.prix.Text = if mis then T("ÉQUIPÉ") elseif eu then T("ÉQUIPER") else milliers(a.prix)
		x.prix.TextColor3 = if mis then Style.Vif elseif eu then Style.Blanc elseif att("Pieces", 0) >= a.prix then Style.Or else Style.Gris
	end
end
function Menu.match()
	local l, mien = occupants(), moi:GetAttribute("Place") or 0
	for eq = 1, 2 do
		local c = Style.club(workspace:GetAttribute("Club" .. eq))
		cotes[eq].n.Text = c.nom
		Style.mettreBlason(cotes[eq].b, c.id)
		for i = 1, 7 do
			local id = (eq - 1) * 7 + i
			local p, qui = places[id], l[(eq - 1) * 7 + i] or ""
			p.b.BackgroundColor3, p.m.TextColor3 = c.c1, c.c2
			p.b.BackgroundTransparency = if qui == "" then 0.15 else 0
			p.n.Text = if id == mien then string.upper(moi.DisplayName) elseif qui == "" then T("LIBRE") else qui
			p.n.TextColor3 = if id == mien then Style.Vif elseif qui == "" then Style.Blanc else Style.Or
			p.bord.Color = if id == mien then Style.Vif elseif qui ~= "" then Style.Or else c.c2
			p.bord.Thickness = if id == mien then 4 else 2
		end
	end
	score.Text = (workspace:GetAttribute("Score1") or 0) .. " - " .. (workspace:GetAttribute("Score2") or 0)
	posteMot.Text = if mien > 0 then Config.Postes[(mien - 1) % 7 + 1].id else "BU"
	jouerMot.Text = T(if mien > 0 then "REPRENDRE" else "JOUER MAINTENANT")
	quitter.Visible = mien > 0
end
function Menu.ouvrir(oui)
	gui.Enabled = oui
	Menu.ouvert = oui
	if oui then
		Menu.actualiser()
		Menu.match()
		Menu.aller(actuelle)
	end
end
return Menu
