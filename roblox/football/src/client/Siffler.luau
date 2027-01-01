-- L'arbitre au travail : ses boutons, ce qu'il a vu, sa décision, la vidéo, le temps additionnel, son rapport.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Action = game:GetService("ReplicatedStorage"):WaitForChild("Action")
local Config = require(Shared:WaitForChild("Config"))
local Regles = require(Shared:WaitForChild("Sifflet"))
local T = require(Shared:WaitForChild("Textes"))
local Style = require(script.Parent:WaitForChild("Style"))
local Rapport = require(script.Parent:WaitForChild("Rapport"))
local I = require(script.Parent:WaitForChild("Interface"))
local Ralenti = require(script.Parent:WaitForChild("Ralenti"))
local Camera = require(script.Parent:WaitForChild("Camera"))
local moi = game:GetService("Players").LocalPlayer
local cadre, texte, creer = Style.cadre, Style.texte, Style.creer
local U, O, V = UDim2.new, UDim2.fromOffset, Vector3.new
local plat = V(1, 0, 1)
local G = Enum.TextXAlignment.Left
local FIN = Enum.TextTruncate.AtEnd
local P = { question = nil } -- question : ce qui est à l'écran
local corps = nil -- fonction du jeu : le corps d'un joueur
local function dire(...)
	Action:FireServer("Sifflet", ...)
end
function P.brancher(c)
	corps = c
end
function P.actif()
	return moi:GetAttribute("Siffle") == true
end

------------------------------------------------ boutons du terrain
local hud = cadre(I.toile, { Name = "Sifflet", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
local boutons = {}
local function rond(nom, icone, mot, t, x, y, couleur)
	local b = creer("ImageButton", { Name = nom, AnchorPoint = Vector2.new(0.5, 0.5), Position = U(1, x, 1, y), Size = O(t, t), BackgroundColor3 = Style.Nuit, BackgroundTransparency = 0.35, BorderSizePixel = 0, AutoButtonColor = false, Image = "" }, hud)
	Style.arrondir(b, "rond")
	local bord = Style.contour(b, couleur, 2, 0.1)
	local ic = Style.iconeSifflet(b, icone, { Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.5, 0.5) })
	local m = texte(b, { Name = "Mot", AnchorPoint = Vector2.new(0.5, 1), Position = U(0.5, 0, 1, -t * 0.1), Size = U(1.4, 0, 0, 14), FontFace = Style.Titre, TextSize = math.max(10, t * 0.14), Text = T(mot), TextStrokeTransparency = 0.5, TextStrokeColor3 = Style.Nuit })
	local aide = texte(b, { Name = "Touche", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.86, 0.12), Size = O(26, 16), BackgroundTransparency = 0, BackgroundColor3 = Style.Blanc, TextColor3 = Style.Nuit, FontFace = Style.Titre, TextSize = 10 })
	Style.arrondir(aide, 4)
	local r = { b = b, t = t, ic = ic, mot = m, aide = aide, bord = bord, couleur = couleur }
	boutons[nom] = r
	b.InputBegan:Connect(function(e)
		if e.UserInputType == Enum.UserInputType.Touch or e.UserInputType == Enum.UserInputType.MouseButton1 then
			P.presser(nom)
		end
	end)
	return r
end
rond("Siffler", "Sifflet", "SIFFLER", 100, -66, -66, Style.Vif)
rond("Avantage", "Avantage", "AVANTAGE", 66, -160, -46, Style.Cyan)
rond("Calmer", "Calmer", "CALMER", 60, -146, -124, Style.Or)
function P.aides(appareil, touches, dessiner)
	for nom, geste in { Siffler = "A1", Avantage = "A2", Calmer = "A3" } do
		local t = boutons[nom].aide
		t.Visible = appareil ~= "tactile"
		if t.Visible then
			dessiner(t, touches[geste])
		end
	end
end
function P.presser(nom)
	local r = boutons[nom]
	if not r or not hud.Visible or P.question or Ralenti.actif then
		return
	end
	Style.animer(r.b, 0.08, { Size = O(r.t * 0.88, r.t * 0.88) })
	task.delay(0.1, function()
		Style.animer(r.b, 0.12, { Size = O(r.t, r.t) })
	end)
	dire(nom)
end
-- Deux jauges sous le score : la tension du match, la distance au ballon
local function jauge(nom, icone, mot, x)
	local f = cadre(hud, { Name = nom, AnchorPoint = Vector2.new(0.5, 0), Position = U(0.5, x, 0, 44), Size = O(128, 24), BackgroundTransparency = 0.25 })
	Style.arrondir(f)
	Style.iconeSifflet(f, icone, { Position = U(0, 13, 0.5, 0), Size = O(15, 15) })
	local m = texte(f, { Name = "Mot", Position = O(26, 2), Size = U(1, -32, 0, 12), TextSize = 9, TextXAlignment = G, Text = T(mot) })
	local v = texte(f, { Name = "Valeur", Position = O(26, 2), Size = U(1, -32, 0, 12), TextSize = 10, FontFace = Style.Titre, TextXAlignment = Enum.TextXAlignment.Right })
	local fond = cadre(f, { Name = "Fond", Position = O(26, 16), Size = U(1, -32, 0, 4), BackgroundColor3 = Style.Acier })
	Style.arrondir(fond, "rond")
	local p = cadre(fond, { Name = "Plein", Size = UDim2.fromScale(0, 1) })
	Style.arrondir(p, "rond")
	return { m = m, v = v, p = p }
end
local tension, distance = jauge("Tension", "Calmer", "TENSION", -67), jauge("Distance", "Oeil", "VUE", 67)
-- L'oreillette : l'assistant, l'observateur, le quatrième arbitre
local oreille = cadre(hud, { Name = "Oreillette", AnchorPoint = Vector2.new(0.5, 1), Position = U(0.5, -47, 1, -62), Size = O(330, 40), BackgroundTransparency = 0.08, Visible = false })
Style.arrondir(oreille)
local oBord = cadre(oreille, { Name = "Bord", Size = U(0, 5, 1, 0) })
local oIcones = {}
for _, n in { "Drapeau", "Oeil", "Chrono", "Avantage" } do
	oIcones[n] = Style.iconeSifflet(oreille, n, { Name = n, Position = U(0, 26, 0.5, 0), Size = O(22, 22), Visible = false })
end
local oTitre = texte(oreille, { Name = "Titre", Position = O(46, 3), Size = U(1, -54, 0, 19), FontFace = Style.Titre, TextSize = 16, TextXAlignment = G, TextTruncate = FIN })
local oMot = texte(oreille, { Name = "Mot", Position = O(46, 21), Size = U(1, -54, 0, 15), TextSize = 11, TextColor3 = Style.Gris, TextXAlignment = G, TextTruncate = FIN })
local nOreille = 0
local function entendre(icone, titre, mot, couleur, d)
	nOreille += 1
	local n = nOreille
	oTitre.Text, oMot.Text, oBord.BackgroundColor3, oreille.Visible = titre, mot or "", couleur, true
	for k, i in oIcones do
		i.Visible, i.ImageColor3 = k == icone, couleur
	end
	oreille.Position = U(0.5, -47, 1, -40)
	Style.animer(oreille, 0.2, { Position = U(0.5, -47, 1, -62) }, Enum.EasingStyle.Back)
	task.delay(d or 3, function()
		if n == nOreille then
			oreille.Visible = false
		end
	end)
end

------------------------------------------------ le panneau de décision
local ZP = 30
local pan = cadre(I.gui, { Name = "Decision", AnchorPoint = Vector2.new(1, 0.5), Position = U(1, -14, 0.5, 0), Size = O(392, 350), BackgroundTransparency = 0.04, Visible = false, ZIndex = ZP, Active = true })
Style.arrondir(pan)
Style.contour(pan, Style.Acier, 1)
local pTitre = texte(pan, { Name = "Titre", Position = O(14, 6), Size = U(1, -90, 0, 28), FontFace = Style.Titre, TextSize = 22, TextXAlignment = G, ZIndex = ZP + 1 })
local pTemps = texte(pan, { Name = "Reste", AnchorPoint = Vector2.new(1, 0), Position = U(1, -14, 0, 6), Size = O(70, 28), FontFace = Style.Titre, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = ZP + 1 })
local pBarre = cadre(pan, { Name = "Barre", Position = O(0, 36), Size = U(1, 0, 0, 3), BackgroundColor3 = Style.Vif, ZIndex = ZP + 1 })
-- Les deux joueurs concernés
local duel = {}
for i = 1, 2 do
	local f = cadre(pan, { Name = "Joueur" .. i, Position = U((i - 1) * 0.5, if i == 1 then 12 else 4, 0, 46), Size = U(0.5, -16, 0, 34), BackgroundColor3 = Style.Bleu, ZIndex = ZP + 1 })
	Style.arrondir(f)
	duel[i] = {
		f = f,
		e = Style.blason(f, { AnchorPoint = Vector2.new(0, 0.5), Position = U(0, 5, 0.5, 0), Size = O(27, 27), ZIndex = ZP + 2 }),
		n = texte(f, { Name = "Nom", Position = O(38, 2), Size = U(1, -56, 0, 18), FontFace = Style.Titre, TextSize = 14, TextXAlignment = G, TextTruncate = FIN, ZIndex = ZP + 2 }),
		r = texte(f, { Name = "Role", Position = O(38, 18), Size = U(1, -44, 0, 13), TextSize = 9, TextColor3 = Style.Gris, TextXAlignment = G, ZIndex = ZP + 2 }),
		j = cadre(f, { Name = "Averti", AnchorPoint = Vector2.new(1, 0.5), Position = U(1, -8, 0.5, 0), Size = O(10, 15), BackgroundColor3 = Color3.fromRGB(250, 208, 20), Rotation = 8, ZIndex = ZP + 2 }),
	}
end
-- Ce qu'il a vu
local vu = cadre(pan, { Name = "Vu", Position = O(12, 86), Size = U(1, -24, 0, 80), BackgroundColor3 = Style.Bleu, ZIndex = ZP + 1 })
Style.arrondir(vu)
local vuIcone = Style.iconeSifflet(vu, "Oeil", { Position = O(20, 15), Size = O(20, 20), ZIndex = ZP + 2 })
local vuTitre = texte(vu, { Name = "Titre", Position = O(38, 6), Size = U(1, -46, 0, 18), FontFace = Style.Titre, TextSize = 13, TextXAlignment = G, ZIndex = ZP + 2 })
local vuLignes = {}
for i = 1, 3 do
	vuLignes[i] = texte(vu, { Name = "L" .. i, Position = O(12, 10 + i * 16), Size = U(1, -20, 0, 16), TextSize = 12, TextXAlignment = G, TextTruncate = FIN, ZIndex = ZP + 2 })
end
local citation = texte(vu, { Name = "Citation", Position = O(14, 24), Size = U(1, -28, 1, -30), FontFace = Style.Titre, TextSize = 19, TextWrapped = true, TextXAlignment = G, Visible = false, ZIndex = ZP + 2 })
-- Sanction technique
local actes = {}
local choix = { acte = nil, carton = 0 }
local peindre
local function touche(nom, mot, x, y, l, h, taille)
	local b, m = Style.bouton(pan, { Name = nom, Position = U(x, 12 - x * 24, 0, y), Size = U(l, -24 * l - 5, 0, h), ZIndex = ZP + 1 }, T(mot), taille or 15, Style.Acier, Style.Blanc)
	m.ZIndex = ZP + 2
	return { b = b, m = m, bord = Style.contour(b, Style.Vif, 2) }
end
for i, x in { { "CoupFranc", "COUP FRANC" }, { "Penalty", "PENALTY" }, { "Simulation", "SIMULATION" }, { "HorsJeu", "HORS-JEU" }, { "Balle", "BALLE À TERRE" }, { "Video", "VOIR LA VIDÉO" } } do
	local a = touche(x[1], x[2], (i - 1) % 3 / 3, 172 + (i - 1) // 3 * 40, 1 / 3, 35, 14)
	actes[x[1]] = a
	a.b.Activated:Connect(function()
		local q = P.question
		if not q then
			return
		end
		if x[1] == "Video" then
			if q.video then
				Style.jouer("Clic", 0.45)
				dire("Video")
			end
		elseif (x[1] ~= "Penalty" or q.penalty) and (x[1] == "Balle" or q.qui) then
			Style.jouer("Clic", 0.45)
			choix.acte = x[1]
			if x[1] == "Simulation" and choix.carton == 0 and not choix.touche then
				choix.carton = 1
			end
			peindre()
		end
	end)
end
-- Sanction disciplinaire
local cartons = {}
for i, x in { { "Aucun", "SANS CARTON", Style.Acier }, { "Jaune", "JAUNE", Color3.fromRGB(250, 208, 20) }, { "Rouge", "ROUGE", Color3.fromRGB(222, 28, 40) } } do
	local a = touche(x[1], x[2], (i - 1) / 3, 254, 1 / 3, 38, 15)
	a.couleur = x[3]
	cartons[i - 1] = a
	a.b.Activated:Connect(function()
		if P.question then
			Style.jouer("Clic", 0.45)
			choix.carton, choix.touche = i - 1, true
			peindre()
		end
	end)
end
local valider, validerMot = Style.bouton(pan, { Name = "Valider", AnchorPoint = Vector2.new(0, 1), Position = U(0, 12, 1, -10), Size = U(1, -24, 0, 42), ZIndex = ZP + 1 }, T("VALIDER"), 21, Style.Vif)
validerMot.ZIndex = ZP + 2
function peindre()
	local q = P.question
	if not q then
		return
	end
	local technique = q.s == "Decision" or q.s == "Video"
	for nom, a in actes do
		a.b.Visible = technique
		local libre = if nom == "Penalty" then q.penalty elseif nom == "Video" then q.video == true elseif nom ~= "Balle" then q.qui ~= nil else true
		if nom == "Video" then
			a.b.Visible = technique and q.video == true
		end
		local ici = choix.acte == nom
		a.b.BackgroundColor3 = if ici then Style.Vif elseif nom == "Video" then Style.Cyan else Style.Acier
		a.b.BackgroundTransparency = if libre then 0 else 0.6
		a.m.TextTransparency = if libre then 0 else 0.65
		a.m.TextColor3 = if ici or nom == "Video" then Style.Nuit else Style.Blanc
		a.bord.Enabled = ici
	end
	local sansCarton = technique and (choix.acte == "HorsJeu" or choix.acte == "Balle" or q.qui == nil)
	for n, a in cartons do
		local ici = choix.carton == n
		a.b.Visible = not sansCarton
		a.b.BackgroundColor3 = a.couleur
		a.b.BackgroundTransparency = if ici then 0 else 0.55
		a.m.TextColor3 = if n == 1 and ici then Style.Nuit else Style.Blanc
		a.bord.Enabled, a.bord.Color = ici, Style.Blanc
	end
	local pret = not technique or choix.acte ~= nil
	valider.BackgroundColor3, validerMot.TextColor3 = if pret then Style.Vif else Style.Acier, if pret then Style.Nuit else Style.Gris
	validerMot.Text = if pret then T("VALIDER") else T("CHOISIS TA DÉCISION")
end
valider.Activated:Connect(function()
	local q = P.question
	if q and not Ralenti.actif and (q.s == "Carton" or q.s == "Contestation" or choix.acte) then
		Style.jouer("Valider", 0.5)
		dire("Decider", { acte = choix.acte, carton = choix.carton })
	end
end)
local function joueur(i, x, role)
	local d = duel[i]
	d.f.Visible = x ~= nil
	if x then
		Style.mettreBlason(d.e, Style.club(workspace:GetAttribute("Club" .. x.eq)).id)
		d.n.Text, d.r.Text, d.j.Visible = x.num .. "  " .. x.nom, T(role), x.jaune
	end
end
local function montrer(q)
	local technique = q.s == "Decision" or q.s == "Video"
	choix.acte, choix.carton, choix.touche = nil, 0, false
	if q.s == "Video" and q.avant then
		choix.acte, choix.carton, choix.touche = q.avant[1], q.avant[2], true
	elseif technique and not q.qui then
		choix.acte = "Balle"
	elseif technique and q.horsjeu then
		choix.acte = "HorsJeu"
	end
	pTitre.Text = T(if q.s == "Video" then "DÉCISION APRÈS VIDÉO" elseif q.s == "Carton" then "L'AVANTAGE EST FINI : UN CARTON ?" elseif q.s == "Contestation" then "ON TE CONTESTE" elseif not q.qui then "POURQUOI AS-TU SIFFLÉ ?" else "TA DÉCISION")
	pTitre.TextSize = if q.s == "Carton" then 17 else 22
	if q.s == "Contestation" then
		joueur(1, q.qui, "CONTESTE")
		joueur(2, nil)
	else
		joueur(1, q.qui, if q.horsjeu then "ATTAQUANT" elseif q.main then "TOUCHÉ AU BRAS" else "DÉFENSEUR")
		joueur(2, q.sur, if q.main then "TIREUR" else "À TERRE")
	end
	local parle = q.s == "Contestation"
	citation.Visible, vuTitre.Visible, vuIcone.Visible = parle, not parle, not parle
	for i, l in vuLignes do
		local v = q.vu and q.vu[i]
		l.Visible = v ~= nil and not parle
		l.Text = if v then "•  " .. T(v) else ""
		l.TextColor3 = if q.net then Style.Blanc else Style.Or
	end
	if parle then
		citation.Text = T(Regles.Mots[q.mot][1])
	else
		vuTitre.Text = if q.s == "Video" then T("CE QUE MONTRE LA VIDÉO") else T("CE QUE TU AS VU") .. "  ·  " .. T("à") .. " " .. (q.dist or 0) .. " m"
		vuTitre.TextColor3 = if q.net then Style.Vif else Style.Or
	end
	actes.Balle.m.Text = T(if q.but then "BUT VALABLE" elseif q.s == "Video" then "RIEN, ON JOUE" else "BALLE À TERRE")
	cartons[0].m.Text = T(if parle then "CALMER" else "SANS CARTON")
	-- Sans la sanction technique, le panneau se resserre
	pan.Size = O(392, if technique then 350 else 274)
	for n, a in cartons do
		a.b.Position = U(n / 3, 12 - n / 3 * 24, 0, if technique then 254 else 174)
	end
	peindre()
	pan.Visible = true
	pan.Position = U(1, 60, 0.5, 0)
	Style.animer(pan, 0.22, { Position = U(1, -14, 0.5, 0) })
end

------------------------------------------------ temps additionnel
local add = cadre(I.gui, { Name = "Additionnel", AnchorPoint = Vector2.new(0.5, 0), Position = U(0.5, 0, 0, 76), Size = O(392, 104), BackgroundTransparency = 0.05, Visible = false, ZIndex = 20, Active = true })
Style.arrondir(add)
Style.iconeSifflet(add, "Chrono", { Position = O(24, 20), Size = O(24, 24), ImageColor3 = Style.Cyan, ZIndex = 21 })
texte(add, { Name = "Titre", Position = O(46, 6), Size = U(1, -56, 0, 20), FontFace = Style.Titre, TextSize = 17, TextXAlignment = G, Text = T("COMBIEN DE MINUTES EN PLUS ?"), ZIndex = 21 })
local addMot = texte(add, { Name = "Arrets", Position = O(46, 26), Size = U(1, -56, 0, 16), TextSize = 11, TextColor3 = Style.Gris, TextXAlignment = G, ZIndex = 21 })
for i = 1, 8 do
	local b, m = Style.bouton(add, { Name = "N" .. i, Position = U((i - 1) / 8, 8 - (i - 1), 0, 52), Size = U(1 / 8, -7, 0, 42), ZIndex = 21 }, "+" .. i, 20, Style.Acier, Style.Blanc)
	m.ZIndex = 22
	b.Activated:Connect(function()
		Style.jouer("Valider", 0.5)
		add.Visible = false
		dire("Ajouter", i)
	end)
end

------------------------------------------------ rapport de fin de match
local rap = cadre(I.gui, { Name = "RapportMatch", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(700, 352), BackgroundTransparency = 0.04, Visible = false, ZIndex = 26, Active = true })
Style.arrondir(rap)
texte(rap, { Name = "Titre", Position = O(16, 6), Size = O(420, 32), FontFace = Style.Titre, TextSize = 24, TextXAlignment = G, Text = T("RAPPORT DE L'OBSERVATEUR"), ZIndex = 27 })
local rGain = texte(rap, { Name = "Gain", AnchorPoint = Vector2.new(1, 0), Position = U(1, -180, 0, 6), Size = O(200, 32), FontFace = Style.Titre, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Style.Or, ZIndex = 27 })
local rContinuer, rMot = Style.bouton(rap, { Name = "Continuer", AnchorPoint = Vector2.new(1, 0), Position = U(1, -12, 0, 6), Size = O(150, 34), ZIndex = 27 }, T("CONTINUER"), 17, Style.Vif)
rMot.ZIndex = 28
local rCorps = cadre(rap, { Name = "Corps", Position = O(12, 46), Size = U(1, -24, 1, -58), BackgroundTransparency = 1, ZIndex = 26 })
local detail = Rapport.construire(rCorps, 27)
local ferme = false
rContinuer.Activated:Connect(function()
	Style.jouer("Clic", 0.4)
	ferme = true
	rap.Visible = false
	Action:FireServer("Passer")
end)
function P.rapport(a, x)
	if a and a.rapport and x and x.joue then
		detail.remplir(a.rapport)
		rGain.Text = "+" .. x.gain .. (if x.points > 0 then "   ·   +" .. x.points .. " " .. T(if x.points > 1 then "points" else "point") else "")
		ferme = false
		P.fini = true
	end
end
for _, f in { pan, add, rap } do
	creer("UIScale", { Name = "Echelle" }, f)
end

------------------------------------------------ messages du match
local recus = {}
function recus.Question(q)
	P.question, P.debut = q, os.clock()
	I.annoncer("", nil, nil, 0)
	if q.s == "Video" then
		pan.Visible = false
		-- On revoit vraiment l'action, sous deux angles, avec les gestes enregistrés
		task.spawn(function()
			I.coin.Visible = true
			P.film = true
			Ralenti.revoir(q.age, corps, q.lieu, function()
				return P.question == q and P.actif()
			end)
			P.film = false
			I.coin.Visible = false
			if P.question == q then
				montrer(q)
			end
		end)
	else
		if q.s == "Decision" then
			Ralenti.garder()
		end
		montrer(q)
	end
end
function recus.Fermer(quoi)
	if quoi == "Additionnel" then
		add.Visible = false
		return
	end
	P.question = nil
	pan.Visible = false
end
function recus.Drapeau()
	Style.jouer("Clic", 0.6, 0.8)
	entendre("Drapeau", T("DRAPEAU LEVÉ"), T("Ton assistant signale un hors-jeu : siffle ou laisse jouer"), Style.Or, 4)
end
function recus.Perdu()
	entendre("Avantage", T("L'AVANTAGE N'A RIEN DONNÉ"), T("Tu peux encore siffler la faute"), Style.Or, 2.8)
end
function recus.Sonnerie()
	Style.jouer("Clic", 0.6, 0.8)
	entendre("Chrono", T("TEMPS ÉCOULÉ"), T("Siffle la fin quand l'action est terminée"), Style.Cyan, 6)
	P.sonne = true
end
function recus.Additionnel(x)
	local l = {}
	for _, k in Regles.Arrets do
		table.insert(l, T(k[2]) .. " " .. (x.arrets[k[1]] or 0))
	end
	addMot.Text, add.Visible = table.concat(l, "   ·   "), true
end
function recus.Observateur(x)
	local bien = x.n >= 0.8
	local mot
	if bien then
		mot = T("Bonne décision")
	elseif x.genre == "Rien" then
		mot = T("Il n'y avait rien à siffler")
	else
		mot = T("Il fallait") .. " : " .. Rapport.decision(x.acte or "", x.carton or 0, x.genre)
	end
	entendre("Oeil", T(if bien then "OBSERVATEUR : BIEN VU" elseif x.n >= 0.4 then "OBSERVATEUR : À MOITIÉ" else "OBSERVATEUR : ERREUR"), mot, if bien then Style.Vif elseif x.n >= 0.4 then Style.Or else Style.Rouge, 3.4)
end
function P.recevoir(v)
	if recus[v[1]] then
		recus[v[1]](v[2])
	end
end

------------------------------------------------ chaque image
local dernier = 0
function P.image(t, enJeu, phase, r, balle)
	local oui = P.actif()
	hud.Visible = oui and enJeu
	if not oui then
		P.question, P.sonne, P.fini, pan.Visible, add.Visible, rap.Visible = nil, nil, nil, false, false, false
		return
	end
	rap.Visible = phase == "Fin" and P.fini == true and not ferme
	if phase ~= "Fin" then
		P.fini = nil
	end
	if phase ~= "Jeu" and phase ~= "Arret" and phase ~= "But" then
		add.Visible, P.sonne = false, nil
	end
	local q = P.question
	if q then
		local reste = math.max(0, q.duree - (t - P.debut))
		pTemps.Text, pBarre.Size = math.ceil(reste) .. " s", U(reste / q.duree, 0, 0, 3)
		pBarre.BackgroundColor3 = if reste < 4 then Style.Rouge else Style.Vif
	end
	if t < dernier + 0.12 or not enJeu then
		return
	end
	dernier = t
	local n = moi:GetAttribute("Tension") or 0
	tension.p.Size, tension.p.BackgroundColor3 = UDim2.fromScale(n / 100, 1), if n < 35 then Style.Vif elseif n < 65 then Style.Or else Style.Rouge
	tension.v.Text = T(if n < 35 then "CALME" elseif n < 65 then "TENDU" else "ÉLECTRIQUE")
	local d = if r then ((r.CFrame.Position - balle) * plat).Magnitude else 0
	local k = Regles.placement(d)
	distance.p.Size, distance.p.BackgroundColor3 = UDim2.fromScale(math.clamp(k, 0.06, 1), 1), if k >= 0.9 then Style.Vif elseif k >= 0.45 then Style.Or else Style.Rouge
	distance.v.Text = math.floor(d / 3.2 + 0.5) .. " m"
	local jeu = phase == "Jeu"
	for nom, x in boutons do
		local libre = if nom == "Calmer" then not jeu else jeu
		x.ic.ImageTransparency, x.mot.TextTransparency, x.bord.Transparency = if libre then 0 else 0.6, if libre then 0 else 0.6, if libre then 0.1 else 0.7
	end
	boutons.Siffler.mot.Text = T(if P.sonne then "SIFFLER LA FIN" else "SIFFLER")
	boutons.Siffler.b.BackgroundColor3 = if P.sonne then Style.Vif else Style.Nuit
	boutons.Siffler.ic.ImageColor3, boutons.Siffler.mot.TextColor3 = if P.sonne then Style.Nuit else Style.Blanc, if P.sonne then Style.Nuit else Style.Blanc
end
-- Panneau ouvert : l'arbitre fixe l'endroit de la faute. Rend vrai si la caméra est prise.
function P.cadrer(r, dt)
	local q = P.question
	if not q or P.film or not q.lieu and q.s ~= "Contestation" then
		return false
	end
	local ici = r.CFrame.Position
	if q.s == "Contestation" then -- face à celui qui proteste
		local m = q.qui and corps(q.qui.n)
		local o = m and m:FindFirstChild("HumanoidRootPart")
		if not o then
			return false
		end
		local u = ((o.CFrame.Position - ici) * plat + V(0.01, 0, 0)).Unit
		local cote = V(-u.Z, 0, u.X)
		Camera.fixe(ici - u * 4 + V(0, 2.6, 0) - cote * 2.4, o.CFrame.Position + V(0, 1.2, 0) + cote * 2.6, dt, 46, 6)
		return true
	end
	local u = (q.lieu - ici) * plat
	local loin = u.Magnitude
	u = if loin > 1 then u.Unit else V(0, 0, 1)
	-- À gauche de l'écran : le panneau occupe la droite
	local cote = V(-u.Z, 0, u.X)
	local angle = math.clamp(54 - loin * 0.32, 20, 50)
	Camera.fixe(ici - u * 9 + V(0, 7, 0), q.lieu + V(0, 1.5, 0) + cote * math.tan(math.rad(angle / 2)) * (loin + 9) * 0.85, dt, angle, 5)
	return true
end
-- Le panneau ouvert, pour s'y promener à la manette
function P.panneau()
	return if rap.Visible then rap elseif pan.Visible then pan elseif add.Visible then add else nil
end
function P.ajuster(k)
	for _, f in { pan, add, rap } do
		f.Echelle.Scale = k
	end
end
return P
