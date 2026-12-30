-- L'histoire : huit chapitres, les morts, les retours et les fins.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Plan = require(Shared:WaitForChild("Plan"))
local Langue = require(Shared:WaitForChild("Langue"))
local Dossier = script.Parent
local Carte = require(Dossier:WaitForChild("Carte"))
local Veilleuse = require(Dossier:WaitForChild("Veilleuse"))
local Donnees = require(Dossier:WaitForChild("Donnees"))
local Salon = require(Dossier:WaitForChild("Salon"))
local Vestibule = require(Dossier:WaitForChild("Vestibule"))
local Envers = require(Dossier:WaitForChild("Envers"))
local Histoire = require(Dossier:WaitForChild("Histoire"))
local Boutique = require(Dossier:WaitForChild("Boutique"))

local function evenement(nom)
	local e = Instance.new("RemoteEvent")
	e.Name = nom
	e.Parent = ReplicatedStorage
	return e
end
local Notifier = evenement("Notifier") -- petit message
local Dialogue = evenement("Dialogue") -- (qui, texte, durée)
local Effet = evenement("Effet") -- (nom, ...) : effets visuels, notes, coffre, fins
local Capture = evenement("Capture") -- screamer
local Action = evenement("Action") -- joueur -> serveur

local function dire(joueur, texte)
	Notifier:FireClient(joueur, texte)
end
Boutique.notifier = dire
Carte.message = dire

------------------------------------------------ état
local chapitre = 0 -- 0 : personne ne joue
local filChapitre = nil -- coroutine du chapitre en cours
local objets = {} -- objets et invites du chapitre, nettoyés à chaque relance
local connexions = {}
local depart = CFrame.new(0, 4, 76)
local photos, total = {}, 5 -- souvenirs déjà trouvés pendant cette histoire
local ours = false -- l'ours d'Emma, objet secret qui change la fin
local protege = {}
local dernierAppel = {}
local codeCoffre, coffreOuvert = "", nil
local session = 0 -- change à chaque retour au menu
local lancerChapitre, demarrerIci, sortir
-- Serveur réservé : ouvert pour un seul groupe quand la maison du serveur public est déjà occupée
local RESERVE = game.PrivateServerId ~= nil and game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
local reserveUtilisee = false

local function racine(joueur)
	local perso = joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	local r = perso and perso:FindFirstChild("HumanoidRootPart")
	return if h and h.Health > 0 then r else nil
end
-- Vrai pour ceux qui vivent l'histoire (ni au menu, ni dans la salle d'attente)
local function participe(joueur)
	local s = joueur:GetAttribute("Statut")
	return s == "EnJeu" or s == "Mort" or s == "Fin"
end
local function regles()
	return Config.Difficultes[workspace:GetAttribute("Difficulte")] or Config.Difficultes.Moyen
end
local function deplacer(joueur, cf)
	local r = racine(joueur)
	if r then
		r.Anchored = false
		r.AssemblyLinearVelocity = Vector3.zero
		joueur.Character:PivotTo(cf)
	end
	return r ~= nil
end
local function enJeu()
	local liste = {}
	for _, j in Players:GetPlayers() do
		if j:GetAttribute("Statut") == "EnJeu" and racine(j) then
			table.insert(liste, j)
		end
	end
	return liste
end
local function zoneDe(joueur)
	local r = racine(joueur)
	return r and Plan.zoneDe(r.Position.X, r.Position.Y - 3, r.Position.Z)
end
local function quelquunDans(...)
	for _, j in enJeu() do
		if table.find({ ... }, zoneDe(j)) then
			return j
		end
	end
	return nil
end

Veilleuse.cibles = function()
	local liste = {}
	for _, j in enJeu() do
		if not j:GetAttribute("Cache") and (protege[j] or 0) < os.clock() then
			table.insert(liste, j)
		end
	end
	return liste
end

Veilleuse.caches = function()
	local liste = {}
	for _, casier in Carte.casiers do
		local j = casier.occupant
		if j and j:GetAttribute("Statut") == "EnJeu" then
			table.insert(liste, { j, casier })
		end
	end
	return liste
end
local function gains()
	return regles().Gains
end

------------------------------------------------ outils de narration
-- À plusieurs, chacun entend sa langue : on attend la plus longue
local function plusLongue(calcul)
	local d = 0
	for _, j in Players:GetPlayers() do
		if participe(j) then
			d = math.max(d, calcul(j:GetAttribute("Langue") or "fr"))
		end
	end
	return d
end
local function cartons(liste) -- temps ajouté par la lecture à voix haute
	return plusLongue(function(l)
		local d = 0
		for _, c in liste do
			d += Langue.dureeCarte(c, l) - c[2]
		end
		return d
	end)
end
local function parler(qui, texte, duree)
	local d = math.max(duree or 1.6 + #texte * 0.045, plusLongue(function(l)
		return Langue.duree(qui, texte, l) + 0.2
	end))
	for _, j in Players:GetPlayers() do
		if participe(j) then
			Dialogue:FireClient(j, qui, texte, d)
		end
	end
	task.wait(d + 0.35)
end
-- `...` : positions à signaler par un petit repère à l'écran
local function objectif(texte, ...)
	local liste = {}
	for _, v in { ... } do
		table.insert(liste, string.format("%.1f,%.1f,%.1f", v.X, v.Y, v.Z))
	end
	workspace:SetAttribute("Cibles", table.concat(liste, ";"))
	workspace:SetAttribute("Objectif", texte)
end
local function effet(...)
	for _, j in Players:GetPlayers() do
		if participe(j) then
			Effet:FireClient(j, ...)
		end
	end
end
local function attendre(condition)
	while not condition() do
		task.wait(0.15)
	end
end
local function point(nom, dx, dz)
	local c = Plan.centre(nom)
	return CFrame.new(c + Vector3.new(dx or 0, 3.2, dz or 0))
end

local function actif(joueur)
	return joueur:GetAttribute("Statut") == "EnJeu" and not joueur:GetAttribute("Cache")
end
-- Pose un objet ; `rappel(joueur)` est appelé une seule fois si `unique`
local function poser(genre, x, y, z, action, nom, unique, rappel)
	local modele, part = Carte.objet(genre, x, y, z)
	table.insert(objets, modele)
	local pris = false
	Carte.invite(part, action, nom, function(joueur)
		if pris or not actif(joueur) then
			return
		end
		if unique then
			pris = true
			modele:Destroy()
		end
		rappel(joueur)
	end)
	return modele, part
end
local function note(x, y, z, titre, texte, rappel)
	return poser("Note", x, y, z, "Lire", titre, false, function(joueur)
		Effet:FireClient(joueur, "Note", titre, texte)
		if rappel then
			rappel()
		end
	end)
end
-- Souvenirs : photos cachées, payées une seule fois par histoire
local SOUVENIRS = {
	{ -13.6, 0.12, 22, "Été, dix ans plus tôt", "Emma souffle ses huit bougies. Maissan lui tient la main, comme toujours.\n\nAu fond, dans l'encadrement de la porte, quelqu'un de trop grand applaudit." },
	{ 5.6, 0.12, -11.4, "Le débarras", "Emma et Maissan jouent à cache-cache, serrées dans la même cachette.\n\nAu dos : « Mamie nous trouve toujours. Même quand on ne respire plus. »" },
	{ 5.8, 13.12, 3.4, "Photo de famille", "Toi, Mamie Odette, Emma. Et Maissan, bien sûr : jamais l'une sans l'autre.\n\nLe visage de Mamie a été gratté avec un ongle." },
	{ 20.6, 0.12, -13.4, "Jour d'enterrement", "Tout le monde est en noir autour du cercueil.\n\nÀ la fenêtre de l'étage, une silhouette regarde la cérémonie." },
	{ -9, -12.88, -24.6, "Dernière photo", "La photo est toute noire.\n\nEn la penchant vers la lampe, tu distingues deux petits points blancs.\n\nElle est datée d'aujourd'hui." },
}
local function souvenirs(premier, dernier)
	for i = premier, dernier do
		local d = SOUVENIRS[i]
		if not photos[i] then
			poser("Photo", d[1], d[2], d[3], "Ramasser", "Vieille photo", true, function(joueur)
				photos[i] = true
				local n = 0
				for _ in photos do
					n += 1
				end
				Effet:FireClient(joueur, "Note", d[4], d[5])
				local gain = Donnees.recompenser(joueur, math.floor((if n == total then 100 else 15) * gains()))
				dire(joueur, "Souvenir " .. n .. " / " .. total .. "   +" .. gain .. " pièces")
			end)
		end
	end
end
local function nettoyer()
	for _, o in objets do
		o:Destroy()
	end
	for _, c in connexions do
		c:Disconnect()
	end
	table.clear(objets)
	table.clear(connexions)
	coffreOuvert = nil
end
local function portes(verrouillees)
	for id, porte in Carte.portes do
		porte.siVerrou = nil
		Carte.verrouiller(id, table.find(verrouillees, id) ~= nil)
	end
end
local function sonIci(nom, x, y, z, volume)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.Transparency = true, false, false, 1
	p.Size = Vector3.new(1, 1, 1)
	p.CFrame = CFrame.new(x, y, z)
	p.Parent = workspace
	Carte.jouer(p, nom, volume or 1.5)
	task.delay(16, function()
		p:Destroy()
	end)
end

-- Fond au noir chez tous les joueurs ; rend la main une fois l'écran noir
local function fondu(duree)
	effet("Noir", duree)
	task.wait(0.35)
end
local boite -- outils confiés aux chapitres de Histoire.luau

------------------------------------------------ chapitre 1 : le retour
local function chapitre1()
	depart = CFrame.new(0, 4, 74)
	portes({ "Emma", "Mamie", "Cave" })
	Carte.lumieres("allume")
	workspace:SetAttribute("LampeTrouvee", false)
	Veilleuse.cacher()
	ours = false
	table.clear(photos)
	objectif("")
	task.wait(1) -- le temps que chacun entre dans la partie
	task.wait(16 + cartons(Config.Intro)) -- texte d'introduction côté client
	objectif("Entre dans la maison", Vector3.new(0, 4.5, 24))
	parler("Toi", "Dix ans... Rien n'a changé.")
	attendre(function()
		return quelquunDans("Entree", "Couloir", "Salon", "Cuisine")
	end)
	task.wait(1.6)
	-- À plusieurs : on attend les retardataires, puis on les fait entrer avant que la porte ne claque
	local limite = os.clock() + 12
	local function dehors()
		local liste = {}
		for _, j in enJeu() do
			local r = racine(j)
			if r.CFrame.Position.Z > 22.5 then
				table.insert(liste, j)
			end
		end
		return liste
	end
	attendre(function()
		return #dehors() == 0 or os.clock() > limite
	end)
	for i, j in dehors() do
		deplacer(j, point("Entree", i * 2 - 5, 2))
	end
	Carte.bouger("Entree", false, true)
	Carte.verrous.Entree = true
	effet("Eclair")
	effet("Secousse", 0.6)
	task.wait(1)
	parler("Toi", "La porte ! ...Elle est bloquée.")
	task.wait(1)
	parler("Toi", "Cette odeur... On vient de faire à manger ?")
	objectif("Va voir dans la cuisine", Vector3.new(18.6, 3.6, 13))
	local table_ = false
	note(18.6, 3.05, 13, "Sous une assiette encore chaude", "La table est mise pour quatre.\n\nUne assiette pour Emma.\nUne pour Maissan, collée à la sienne.\nUne pour Mamie.\nLa quatrième porte ton prénom.\n\n« Mange avant que ça refroidisse.\nJ'ai laissé le téléphone décroché pour toi. »", function()
		table_ = true
	end)
	attendre(function()
		return table_
	end)
	task.wait(3)
	-- Des pas, au-dessus, qui s'arrêtent pile à l'aplomb du joueur
	for i = 0, 4 do
		sonIci("Chute", -14 + i * 8, 14, 12, 1.6)
		task.wait(0.75)
	end
	effet("Clignoter", 1.6)
	parler("Toi", "Il y a quelqu'un là-haut.", 2.2)
	task.wait(1)

	local _, tel = Carte.objet("Telephone", -10.4, 3.2, 20)
	table.insert(objets, tel.Parent)
	local sonnerie = Carte.son(tel, "Telephone", 2, { Looped = true, RollOffMaxDistance = 140 })
	sonnerie:Play()
	objectif("Réponds au téléphone, dans le salon", Vector3.new(-10.4, 4, 20))
	local decroche = false
	local invite = Carte.invite(tel, "Répondre", "Téléphone", function(joueur)
		decroche = decroche or actif(joueur)
	end)
	attendre(function()
		return decroche
	end)
	sonnerie:Destroy()
	invite:Destroy()
	Carte.jouer(tel, "Interrupteur", 1)
	task.wait(0.8)
	parler("Emma", "...Tu es là. Je savais que tu reviendrais.")
	parler("Toi", "Emma ?! C'est impossible... Maissan et toi, vous avez disparu il y a dix ans !")
	parler("Maissan", "Je suis avec elle. Je ne l'ai jamais lâchée.")
	parler("Emma", "On est dans ma chambre. Monte. Vite.")
	Carte.jouer(tel, "Chuchotement", 1.6)
	parler("Emma", "Et surtout... ne fais pas de bruit. Elle dort.")
	objectif("Monte à l'étage : Emma et Maissan sont dans la chambre d'Emma", Vector3.new(20, 17, -8))

	local frappe = false
	Carte.portes.Emma.siVerrou = function(joueur)
		frappe = frappe or actif(joueur)
		Carte.jouer(Carte.portes.Emma.part, "Poignee", 1.4)
	end
	attendre(function()
		return frappe
	end)
	Carte.portes.Emma.siVerrou = nil
	parler("Toi", "Emma ? Maissan ? Ouvrez, c'est moi !", 2)
	Carte.jouer(Carte.portes.Emma.part, "Coups", 2.5)
	task.wait(2.2)
	parler("Emma", "Elle a pris la clé. Elle ferme toujours à clé.")
	parler("Maissan", "Chut... Elle est juste derrière toi.", 2.6)

	-- Première apparition, au bout du couloir
	effet("Clignoter", 3.4)
	Veilleuse.montrer(Vector3.new(-26, 13, -4), Vector3.new(30, 13, -4))
	effet("Regarder", Vector3.new(-26, 20, -4), 1.1)
	effet("Son", "Frisson", 1.6)
	task.wait(3)
	Veilleuse.montrer(Vector3.new(-8, 13, -4), Vector3.new(30, 13, -4))
	task.wait(0.45)
	Carte.lumieres("eteint")
	Veilleuse.cacher()
	effet("Son", "Panne", 1.8)
	task.wait(2.6)
	parler("Toi", "Qu'est-ce que... c'était ?")
	parler("Toi", "Il me faut de la lumière. Il y a une lampe dans mon ancienne chambre.")
	objectif("Trouve la lampe torche dans ton ancienne chambre, au fond du couloir", Vector3.new(-10.3, 16.6, 14))
	local lampe = false
	poser("Lampe", -10.3, 16.2, 14, "Prendre", "Lampe torche", true, function()
		lampe = true
	end)
	attendre(function()
		return lampe
	end)
	workspace:SetAttribute("LampeTrouvee", true)
	effet("Son", "Interrupteur", 1.2)
end

------------------------------------------------ chapitre 2 : le noir
local function chapitre2()
	depart = point("MaChambre", 0, 6)
	portes({ "Emma", "Mamie", "Cave", "Entree" })
	Carte.lumieres("eteint")
	workspace:SetAttribute("LampeTrouvee", true)
	Veilleuse.cacher()
	local cle, fusibles, caveOuverte = false, 0, false
	local restants = {} -- emplacements des fusibles encore à trouver
	local function maj()
		if cle and fusibles == 3 then
			objectif("Descends à la cave, par la buanderie, et remets le courant", if caveOuverte then Vector3.new(-15, -8, -20) else Vector3.new(24, 4, -10.5))
		else
			local cibles = {}
			for _, v in restants do
				table.insert(cibles, v)
			end
			if not cle then
				table.insert(cibles, Vector3.new(18.6, 3.4, 13))
			end
			objectif("Cherche dans la maison :  Fusibles " .. fusibles .. "/3   ·   Clé de la cave " .. (if cle then "1/1" else "0/1"), table.unpack(cibles))
		end
	end
	task.wait(1)
	parler("Toi", "Le tableau électrique est à la cave. Il me faut des fusibles... et la clé.")

	poser("Cle", 18.6, 3.05, 13, "Prendre", "Clé de la cave", true, function()
		cle = true
		effet("Son", "Cles", 1.4)
		maj()
	end)
	local places = {
		{ -20, 1.85, 12 }, { -22.5, 3.25, -17 }, { 11.9, 3.65, -25.6 }, { 9.5, 16.82, 21 }, { 2.4, 16.25, 20.6 }, { 2.2, 6.1, -19.6 },
	}
	for i = #places, 2, -1 do
		local k = math.random(i)
		places[i], places[k] = places[k], places[i]
	end
	for i = 1, 3 do
		local p = places[i]
		restants[i] = Vector3.new(p[1], p[2] + 0.5, p[3])
		poser("Fusible", p[1], p[2], p[3], "Prendre", "Fusible", true, function(joueur)
			fusibles += 1
			restants[i] = nil
			effet("Son", "Cles", 1)
			Donnees.recompenser(joueur, 10)
			maj()
		end)
	end
	maj()
	note(-19, 1.85, 12.4, "Lettre jamais envoyée", "Docteur,\n\nMa petite Emma ne dort plus, et son amie Maissan non plus. Elles disent que je viens les regarder la nuit.\n\nMais moi, la nuit, je dors.\n\nQui les regarde, alors ?\n\n— Odette")
	note(3, 16.25, 19.7, "Avis de recherche", "EMMA, 8 ANS\n\nVue pour la dernière fois dans la maison de sa grand-mère.\n\nPortes et fenêtres étaient fermées de l'intérieur.")

	souvenirs(1, 3)

	local panne = false
	local _, tableau = Carte.objet("Tableau", -15.3, -10, -20)
	table.insert(objets, tableau.Parent)
	Carte.invite(tableau, "Réparer", "Tableau électrique", function(joueur)
		if fusibles == 3 and actif(joueur) then
			panne = true
		elseif actif(joueur) then
			dire(joueur, "Il manque des fusibles.")
		end
	end)
	Carte.portes.Cave.siVerrou = function(joueur)
		if cle and actif(joueur) then
			Carte.jouer(Carte.portes.Cave.part, "Serrure", 1.4)
			Carte.verrouiller("Cave", false)
			Carte.bouger("Cave", true)
			caveOuverte = true
			maj()
		else
			Carte.jouer(Carte.portes.Cave.part, "Poignee", 1.2)
			dire(joueur, "Fermée à clé. La clé doit être dans la cuisine.")
		end
	end

	-- Elle se réveille au premier objet ramassé, ou après 40 secondes
	local debut = os.clock()
	attendre(function()
		return cle or fusibles > 0 or os.clock() - debut > 40
	end)
	task.wait(3)
	sonIci("Grincement", -20, 17, -8, 3)
	parler("Emma", "Elle est réveillée. Si tu la vois, cache-toi dans une armoire. Et retiens ton souffle.")
	task.spawn(function()
		effet("Aide", "Elle entend tout. Accroupis-toi pour ne faire aucun bruit.")
	end)
	Carte.verrouiller("Mamie", false)
	Carte.bouger("Mamie", true)
	Veilleuse.reveiller("ChambreMamie")

	attendre(function()
		return panne
	end)
	effet("Son", "Fusible", 2)
	Veilleuse.cacher()
	task.wait(0.9)
	Carte.lumieres("secours")
	effet("Son", "Panne", 1.4)
	parler("Toi", "Allez... Oui ! Le courant de secours.", 2)
	-- Elle attend, assise dans le noir, juste derrière
	Veilleuse.montrer(Vector3.new(2, -13, -14), Vector3.new(-14, -13, -20))
	effet("Regarder", Vector3.new(2, -6, -14), 0.9)
	effet("Son", "Frisson", 2)
	effet("Secousse", 0.8)
	task.wait(1.5)
	Carte.lumieres("eteint")
	Veilleuse.cacher()
	task.wait(1)
	Carte.lumieres("secours")
	task.wait(1)
end

------------------------------------------------ chapitre 3 : la chambre d'Emma
local INDICES = {
	{ "Salle de bain", "Miroir embué", 8.8, 16.25, 13 },
	{ "Cuisine", "Calendrier déchiré", 16.4, 3.05, 14 },
	{ "Bureau", "Coupure de journal", -2.4, 16.25, 20.4 },
}
local function chapitre3()
	depart = point("Cave", 14, 4)
	portes({ "Emma", "Entree" })
	Carte.lumieres("secours")
	workspace:SetAttribute("LampeTrouvee", true)
	Veilleuse.cacher()
	local trouves, vus, cleEmma = 0, {}, false
	codeCoffre = ""
	for _ = 1, 3 do
		codeCoffre ..= tostring(math.random(1, 9))
	end
	local chiffres = { "", "", "" }
	local function maj()
		if cleEmma then
			objectif("Ouvre la chambre d'Emma, à l'étage", Vector3.new(20, 17, -8))
		else
			local cibles = {}
			for i, d in INDICES do
				if vus[i] == "?" then
					table.insert(cibles, Vector3.new(d[3], d[4] + 0.4, d[5]))
				end
			end
			if #cibles == 0 then
				cibles[1] = Vector3.new(-25.5, 1.8, -10.2)
			end
			objectif("Ouvre le coffre de la bibliothèque. Indices : " .. trouves .. "/3" .. (if trouves > 0 then "   ( " .. table.concat(vus, " ") .. " )" else ""), table.unpack(cibles))
		end
	end
	for i = 1, 3 do
		vus[i] = "?"
		chiffres[i] = codeCoffre:sub(i, i)
	end
	local textes = {
		"Quelqu'un a écrit avec le doigt, de l'intérieur du miroir :\n\n« Le PREMIER, c'est " .. chiffres[1] .. ".\nElle les compte quand elle croit que je dors. »",
		"Toutes les dates sont barrées. Une seule est entourée, d'une écriture d'enfant :\n\n« Le DEUXIÈME, c'est " .. chiffres[2] .. ". »",
		"« ... la grand-mère, Odette, a été retrouvée sans vie dans son lit, TROIS JOURS AVANT la disparition d'Emma et de Maissan. »\n\nDans la marge :\n« Le TROISIÈME, c'est " .. chiffres[3] .. ". »",
	}
	parler("Emma", "Le coffre de la bibliothèque. Elle y cache ma clé.")
	parler("Maissan", "On a laissé les chiffres pour toi. Salle de bain, cuisine, bureau.")
	maj()
	for i, d in INDICES do
		note(d[3], d[4], d[5], d[2], textes[i], function()
			if vus[i] == "?" then
				vus[i] = chiffres[i]
				trouves += 1
				maj()
			end
		end)
	end
	note(-12.4, -10.85, -6.5, "Dessin d'enfant", "Un dessin au crayon. Deux petites filles se tiennent par la main. L'une serre un OURS.\n\nDerrière elles, une très grande dame.\n\n« Avec Nono, elle ne peut pas nous attraper. Il est tombé dans le noir, sous la maison. »")
	souvenirs(1, 5)
	poser("Ours", 21.5, -13, -22, "Prendre", "Ours en peluche", true, function()
		ours = true
		effet("Son", "BoiteMusique", 0.7)
		parler("Emma", "Nono ! Tu l'as trouvé... Garde-le. Ne le lâche pas.")
		parler("Maissan", "Tant que tu l'as, elle ne peut pas nous séparer.")
	end)

	local _, coffre = Carte.objet("Coffre", -25.5, 0, -10.2)
	table.insert(objets, coffre.Parent)
	coffre.Parent.Cadran.CFrame = coffre.CFrame * CFrame.new(0, 0, -1.25)
	Carte.invite(coffre, "Entrer le code", "Coffre", function(joueur)
		if actif(joueur) and not cleEmma then
			Effet:FireClient(joueur, "Coffre")
		end
	end)
	coffreOuvert = function(joueur, code)
		local r = racine(joueur)
		if cleEmma or not actif(joueur) or not r or (r.Position - coffre.Position).Magnitude > 14 then
			return
		end
		if code == codeCoffre then
			cleEmma = true
			Effet:FireClient(joueur, "FermerCoffre")
			Carte.jouer(coffre, "Serrure", 1.8)
			effet("Son", "Cles", 1.4)
			Donnees.recompenser(joueur, 20)
			maj()
		else
			Carte.jouer(coffre, "Coups", 2.4)
			dire(joueur, "Mauvais code... Elle a entendu.")
			Veilleuse.attirer("Bibliotheque")
		end
	end
	local ouverte = false
	Carte.portes.Emma.siVerrou = function(joueur)
		if cleEmma and actif(joueur) then
			ouverte = true
			Carte.jouer(Carte.portes.Emma.part, "Serrure", 1.4)
			Carte.verrouiller("Emma", false)
			Carte.bouger("Emma", true)
		else
			Carte.jouer(Carte.portes.Emma.part, "Poignee", 1.2)
			dire(joueur, "La clé est dans le coffre de la bibliothèque.")
		end
	end
	Veilleuse.reveiller("ChambreMamie")

	attendre(function()
		return ouverte
	end)
	Veilleuse.cacher()
	objectif("Trouve Emma et Maissan", Vector3.new(20, 16, -18))
	attendre(function()
		return quelquunDans("ChambreEmma")
	end)
	effet("Son", "BoiteMusique", 0.8)
	effet("Filles", Vector3.new(19.4, 13.12, -23.6), Vector3.new(19.4, 13.12, -40), 3.4) -- de dos, devant la fenêtre
	task.wait(1)
	parler("Toi", "Emma... Maissan...", 2.6)
	task.wait(1.4)
	parler("Toi", "Il n'y a plus personne. Tout est couvert de poussière.")
	local lu = false
	objectif("Lis le journal, sur le bureau d'Emma", Vector3.new(12, 16.3, -26))
	poser("Journal", 12, 15.8, -26, "Lire", "Journal d'Emma", false, function(joueur)
		Effet:FireClient(joueur, "Note", "Journal d'Emma", "Mamie est morte lundi. Tout le monde a pleuré.\n\nMardi, elle est revenue nous border, Maissan et moi.\n\nMercredi, le téléphone a sonné. C'étaient NOS voix. Elles disaient de monter.\n\nN'écoute pas nos voix. Ce n'est pas nous.\n\nElle imite ceux qu'on aime.")
		lu = true
	end)
	attendre(function()
		return lu
	end)
	task.wait(5)
	parler("Emma", "Alors ? Tu as fini de lire ?")
	effet("Clignoter", 2)
	parler("La Veilleuse", "Mon petit... Tu aurais dû être au lit.", 3)
	Carte.jouer(Carte.portes.Emma.part, "Coups", 3)
	task.wait(1.4)
end

------------------------------------------------ chapitre 8 : ne te retourne pas
local function chapitreFinal()
	depart = point("ChambreEmma", 0, 2)
	portes({ "Entree" })
	Carte.lumieres("secours")
	workspace:SetAttribute("LampeTrouvee", true)
	Veilleuse.cacher()
	Carte.bouger("Mamie", true)
	Carte.bouger("Emma", true)
	for _, j in enJeu() do
		sortir(j)
		deplacer(j, depart)
	end
	task.wait(1)
	parler("Toi", "La maison... Je suis revenu.", 2.2)
	parler("Mamie", "La clé est dans ma table de nuit. Prends-la et cours. Quoi que tu entendes, ne te retourne pas.")
	objectif("Prends la clé de l'entrée dans la chambre de Mamie, au bout du couloir", Vector3.new(-15.4, 16, -26))
	local cle, dehors = false, false
	poser("Cle", -15.4, 15.65, -26, "Prendre", "Clé de l'entrée", true, function()
		cle = true
		effet("Son", "Cles", 1.4)
	end)
	note(-20, 15.62, -20.5, "Mot sur l'oreiller", "Dors, mon ange.\nMamie veille.\nMamie veille toujours.\n\nMÊME MORTE, MAMIE VEILLE.")
	Carte.portes.Entree.siVerrou = function(joueur)
		if cle and actif(joueur) then
			dehors = true
		else
			Carte.jouer(Carte.portes.Entree.part, "Poignee", 1.2)
			dire(joueur, "Il faut la clé de l'entrée.")
		end
	end
	attendre(function()
		return cle
	end)
	effet("Son", "Rire", 1.6)
	task.wait(1.4)
	effet("Secousse", 1.4)
	effet("Son", "CriFond", 1.5)
	effet("Clignoter", 1.6)
	objectif("FUIS PAR LA PORTE D'ENTRÉE !", Vector3.new(0, 4, 24))
	workspace:SetAttribute("Fuite", true)
	Veilleuse.reveiller("SalleDeBain", true, 5) -- cinq secondes pour comprendre et courir
	local n = session
	task.spawn(function()
		task.wait(3.5)
		if n == session and not dehors then
			parler("Emma", "Attends-nous ! Tu nous abandonnes encore ?", 2.6)
		end
	end)
	attendre(function()
		return dehors
	end)
	Veilleuse.cacher()
	Carte.verrous.Entree = nil
	Carte.bouger("Entree", true)
	workspace:SetAttribute("Fuite", false)
	effet("Son", "Serrure", 1.6)
	objectif("")
end

------------------------------------------------ enchaînement
boite = {
	depart = function(cf)
		depart = cf
	end,
	point = point, portes = portes, souvenirs = souvenirs, objectif = objectif, parler = parler, effet = effet, poser = poser, note = note,
	dire = dire, attendre = attendre, sonIci = sonIci, noir = fondu, objets = objets, actif = actif, enJeu = enJeu, racine = racine,
	deplacer = deplacer, regles = regles,
	recompenser = function(joueur, n)
		Donnees.recompenser(joueur, n)
	end,
	ours = function()
		return ours
	end,
	protege = function(j)
		return (protege[j] or 0) > os.clock()
	end,
	-- Tout le groupe change de lieu ; les réveils se font désormais là-bas
	tousVers = function(cf)
		depart = cf
		for i, j in enJeu() do
			sortir(j)
			deplacer(j, cf * CFrame.new((i - 1) % 2 * 2.4 - (if #enJeu() > 1 then 1.2 else 0), 0, (i - 1) // 2 * 2.4))
			protege[j] = os.clock() + 4
		end
	end,
	zoneLoin = function(p, noms)
		table.sort(noms, function(a, b)
			return (Plan.centre(a) - p).Magnitude > (Plan.centre(b) - p).Magnitude
		end)
		return noms[1]
	end,
}
local function avec(f)
	return function()
		f(boite)
	end
end
local CHAPITRES = { chapitre1, chapitre2, chapitre3, avec(Histoire.affaires), avec(Histoire.coin), avec(Histoire.papier), avec(Histoire.invites), chapitreFinal }
local TITRES = { "Le retour", "Le noir", "La chambre d'Emma", "Ce qui lui appartient", "Le coin", "Le pays de papier", "Les invités", "Ne te retourne pas" }

local function versMenu()
	if filChapitre then
		task.cancel(filChapitre)
		filChapitre = nil
	end
	chapitre = 0
	session += 1
	workspace:SetAttribute("Chapitre", 0)
	workspace:SetAttribute("Fuite", false)
	workspace:SetAttribute("LampeTrouvee", false)
	objectif("")
	nettoyer()
	Histoire.ranger()
	Veilleuse.cacher()
	-- Sur l'écran du menu, elle regarde le joueur depuis la fenêtre de l'étage
	Veilleuse.montrer(Vector3.new(-18.6, 10.9, 21.6), Vector3.new(-15, 13, 64))
	portes({ "Emma", "Mamie", "Cave" })
	Carte.lumieres("allume")
	depart = CFrame.new(0, 4, 74)
end

local function sortirCasier(joueur, replacer)
	for _, casier in Carte.casiers do
		if casier.occupant == joueur then
			casier.occupant = nil
			joueur:SetAttribute("Retient", nil)
			casier.invite.ActionText = "Se cacher"
			joueur:SetAttribute("Cache", nil)
			if replacer then
				deplacer(joueur, casier.part.CFrame * CFrame.new(0, -1, -4))
			end
		end
	end
end

function sortir(joueur)
	sortirCasier(joueur, false)
end

local function finir()
	local bonne = ours
	for _, j in Players:GetPlayers() do
		if participe(j) then
			sortirCasier(j, false)
			local captures, semees = j:GetAttribute("Captures") or 0, j:GetAttribute("Semees") or 0
			local prime = (if bonne then Config.PiecesFin.Bonne else Config.PiecesFin.Mauvaise) + math.min(semees, 10) * Config.PiecesSemee
			local gain = Donnees.recompenser(j, math.floor(prime * gains()))
			Donnees.modifier(j, function(d)
				d.Fins += 1
			end)
			j:SetAttribute("Statut", "Fin")
			Effet:FireClient(j, "Fin", bonne, gain, captures, semees)
		end
	end
	task.wait(32 + cartons(if bonne then Config.CartonsFin.Bonne else Config.CartonsFin.Mauvaise))
	for _, j in Players:GetPlayers() do
		if j:GetAttribute("Statut") == "Fin" then
			j:SetAttribute("Statut", "Menu")
			deplacer(j, depart)
		end
	end
	Donnees.sauverTous() -- écrit avant le départ : le serveur d'arrivée relit la sauvegarde aussitôt
	if RESERVE then -- retour au serveur public, avec la salle d'attente
		pcall(function()
			TeleportService:TeleportAsync(game.PlaceId, Players:GetPlayers())
		end)
	end
end

function lancerChapitre(n)
	if filChapitre then
		task.cancel(filChapitre)
	end
	nettoyer()
	Histoire.ranger()
	chapitre = n
	workspace:SetAttribute("Fuite", false)
	workspace:SetAttribute("Vies", regles().Vies)
	workspace:SetAttribute("Chapitre", n)
	if n > 1 then
		effet("Titre", "Chapitre " .. n, TITRES[n])
	end
	filChapitre = task.spawn(function()
		CHAPITRES[n]()
		for _, j in Players:GetPlayers() do
			if participe(j) and Config.PiecesChapitre[n] > 0 then
				Donnees.recompenser(j, math.floor(Config.PiecesChapitre[n] * gains()))
			end
		end
		-- On sort de cette coroutine avant de lancer la suite, qui l'annulerait
		task.defer(function()
			filChapitre = nil
			if CHAPITRES[n + 1] then
				lancerChapitre(n + 1)
			else
				local s = session
				finir()
				if s == session then
					versMenu()
				end
			end
		end)
	end)
end

------------------------------------------------ mort et retour
local function mourir(joueur)
	if joueur:GetAttribute("Statut") ~= "EnJeu" then
		return
	end
	sortirCasier(joueur, false)
	joueur:SetAttribute("Statut", "Mort")
	joueur:SetAttribute("Captures", (joueur:GetAttribute("Captures") or 0) + 1)
	joueur:SetAttribute("PeutReanimer", Config.Produits.Reanimation.Id > 0 or RunService:IsStudio() or (joueur:GetAttribute("Jetons") or 0) > 0)
	workspace:SetAttribute("Vies", workspace:GetAttribute("Vies") - 1)
	local r = racine(joueur)
	if r then
		r.Anchored = true
	end
	Capture:FireClient(joueur)
	for _, j in Players:GetPlayers() do
		if j ~= joueur and j:GetAttribute("Statut") == "EnJeu" then
			Effet:FireClient(j, "AmiPris", joueur.DisplayName)
		end
	end
end
Veilleuse.attraper = mourir
-- Poursuite semée : compté pour le bilan de fin (pas deux fois en vingt secondes)
local derniereSemee = {}
Veilleuse.semee = function(joueur)
	local t = os.clock()
	if joueur:GetAttribute("Statut") == "EnJeu" and t - (derniereSemee[joueur] or -math.huge) > 20 then
		derniereSemee[joueur] = t
		joueur:SetAttribute("Semees", (joueur:GetAttribute("Semees") or 0) + 1)
		dire(joueur, "Tu l'as semée... pour l'instant.")
	end
end

local function revenir(joueur, cf)
	if not deplacer(joueur, cf) then
		return false
	end
	protege[joueur] = os.clock() + Config.ProtectionRetour
	joueur:SetAttribute("PeutReanimer", nil)
	joueur:SetAttribute("Statut", "EnJeu")
	return true
end

local function continuer(joueur)
	if joueur:GetAttribute("Statut") ~= "Mort" then
		return
	end
	if workspace:GetAttribute("Vies") > 0 then
		revenir(joueur, depart)
	else
		-- Plus de vies : le chapitre recommence pour tout le monde
		lancerChapitre(chapitre)
		task.wait()
		for _, j in Players:GetPlayers() do
			local s = j:GetAttribute("Statut")
			if s == "Mort" or s == "EnJeu" then
				sortirCasier(j, false)
				revenir(j, depart)
			end
		end
	end
end

local function reanimer(joueur)
	local d = Donnees.lire(joueur)
	local r = racine(joueur)
	if not d or d.Jetons < 1 or not r or joueur:GetAttribute("Statut") ~= "Mort" then
		return
	end
	if revenir(joueur, r.CFrame) then
		Donnees.modifier(joueur, function(data)
			data.Jetons -= 1
		end)
		workspace:SetAttribute("Vies", workspace:GetAttribute("Vies") + 1)
	end
end
Boutique.reanimationRecue = reanimer

-- « Effrayer un joueur » : un vrai screamer chez un ami, sans lui coûter de vie
local visee, derniereFrayeur = {}, {}
local function peutEffrayer(joueur, cible)
	if not cible or cible == joueur or cible.Parent ~= Players or cible:GetAttribute("Statut") ~= "EnJeu" or not participe(joueur) then
		return false, "Ce joueur n'est pas disponible."
	elseif os.clock() - (derniereFrayeur[cible] or -math.huge) < Config.RepitFrayeur then
		return false, cible.DisplayName .. " tremble encore. Attends un peu."
	end
	return true
end
local function effrayer(joueur)
	local d = Donnees.lire(joueur)
	local cible = visee[joueur]
	if not d or d.Frayeurs < 1 then
		return
	end
	local ok = peutEffrayer(joueur, cible)
	if not ok then -- payé mais plus personne à viser : l'achat reste en réserve
		dire(joueur, "Frayeur gardée en réserve : choisis quelqu'un quand tu veux.")
		return
	end
	visee[joueur] = nil
	Donnees.modifier(joueur, function(data)
		data.Frayeurs -= 1
	end)
	derniereFrayeur[cible] = os.clock()
	protege[cible] = math.max(protege[cible] or 0, os.clock() + 14) -- elle ne l'attrape pas pendant ce temps
	Effet:FireClient(cible, "Frayeur", joueur.DisplayName)
	dire(joueur, "Tu viens de terrifier " .. cible.DisplayName .. " !")
end
Boutique.frayeurRecue = effrayer
local function demanderFrayeur(joueur, id)
	local cible
	for _, j in Players:GetPlayers() do
		if tostring(j.UserId) == id then
			cible = j
		end
	end
	if cible == joueur and joueur.UserId == game.CreatorId and joueur:GetAttribute("Statut") == "EnJeu" then
		protege[joueur] = math.max(protege[joueur] or 0, os.clock() + 14) -- essai du créateur, gratuit et sur lui seul
		Effet:FireClient(joueur, "Frayeur", joueur.DisplayName)
		return
	end
	local ok, raison = peutEffrayer(joueur, cible)
	if not ok then
		dire(joueur, raison)
		return
	end
	visee[joueur] = cible
	local d = Donnees.lire(joueur)
	if d and d.Frayeurs > 0 then
		effrayer(joueur)
	else
		Boutique.acheterProduit(joueur, "Frayeur")
	end
end

local function allerHall(joueur)
	if joueur:GetAttribute("Statut") ~= "Menu" or not joueur:GetAttribute("Pret") or not racine(joueur) then
		return
	end
	joueur:SetAttribute("Statut", "Hall")
	deplacer(joueur, Carte.hall.depart * CFrame.new(math.random(-6, 6), 0, math.random(-2, 2)))
end

-- Lance l'histoire sur ce serveur, pour ce groupe
function demarrerIci(joueurs, difficulte)
	reserveUtilisee = true
	workspace:SetAttribute("Difficulte", difficulte)
	lancerChapitre(1)
	task.wait()
	for i, j in joueurs do
		if j.Parent == Players then
			Effet:FireClient(j, "Intro")
			deplacer(j, depart * CFrame.new((i - 1) * 2.6 - (#joueurs - 1) * 1.3, 0, 0))
			protege[j] = os.clock() + Config.ProtectionRetour
			j:SetAttribute("Captures", 0)
			j:SetAttribute("Semees", 0)
			j:SetAttribute("Statut", "EnJeu")
		end
	end
end

local function retourHall(joueur)
	if joueur.Parent == Players and joueur:GetAttribute("Statut") == "Voyage" then
		joueur:SetAttribute("Statut", "Hall")
		deplacer(joueur, Carte.hall.depart)
		dire(joueur, "Impossible d'ouvrir une partie. Remonte sur une plateforme.")
	end
end
local function maisonLibre()
	return chapitre == 0 and not filChapitre
end
-- Chaque groupe part sur son propre serveur privé. (Studio ne sait pas téléporter : on y joue sur place.)
Salon.lancer = function(joueurs, difficulte)
	if RunService:IsStudio() and maisonLibre() then
		demarrerIci(joueurs, difficulte)
		return
	end
	for _, j in joueurs do
		j:SetAttribute("Statut", "Voyage")
		Donnees.sauver(j)
	end
	local ok, err = pcall(function()
		local options = Instance.new("TeleportOptions")
		options.ShouldReserveServer = true
		options:SetTeleportData({ Difficulte = difficulte, Nombre = #joueurs })
		TeleportService:TeleportAsync(game.PlaceId, joueurs, options)
	end)
	if not ok then
		warn("[Blackout] Téléportation impossible :", err)
	end
	local function restants()
		local liste = {}
		for _, j in joueurs do
			if j.Parent == Players and j:GetAttribute("Statut") == "Voyage" then
				table.insert(liste, j)
			end
		end
		return liste
	end
	local limite = os.clock() + (if ok then 30 else 0)
	attendre(function()
		return #restants() == 0 or os.clock() > limite
	end)
	local liste = restants()
	if #liste > 0 and #liste == #joueurs and maisonLibre() then
		demarrerIci(liste, difficulte) -- Roblox n'a pas pu ouvrir de serveur : on joue ici plutôt que de rester bloqué
	else
		for _, j in liste do
			retourHall(j)
		end
	end
end

------------------------------------------------ requêtes des joueurs
Action.OnServerEvent:Connect(function(joueur, action, cle)
	-- Le souffle doit réagir tout de suite : traité avant la limite de cadence
	if action == "Souffle" then
		local v = cle == true
		if joueur:GetAttribute("Cache") and joueur:GetAttribute("Retient") ~= v then
			joueur:SetAttribute("Retient", v)
		end
		return
	end
	-- Ne jamais faire confiance au client : types vérifiés, cadence limitée
	local t = os.clock()
	if type(action) ~= "string" or t - (dernierAppel[joueur] or 0) < 0.2 then
		return
	end
	dernierAppel[joueur] = t
	if action == "Jouer" then
		allerHall(joueur)
	elseif action == "QuitterHall" then
		if joueur:GetAttribute("Statut") == "Hall" then
			joueur:SetAttribute("Statut", "Menu")
			deplacer(joueur, CFrame.new(0, 4, 74))
		end
	elseif action == "Choisir" and type(cle) == "string" then
		local p = Carte.hall.plateformes[cle]
		if p and joueur:GetAttribute("Statut") == "Hall" then
			deplacer(joueur, CFrame.new(p.centre + Vector3.new(math.random(-3, 3), 1, math.random(-3, 3))))
		end
	elseif action == "Descendre" then
		if joueur:GetAttribute("Statut") == "Hall" then
			deplacer(joueur, Carte.hall.depart)
		end
	elseif action == "Lancer" then
		Salon.demander(joueur)
	elseif action == "Continuer" then
		continuer(joueur)
	elseif action == "Reanimer" then
		local d = Donnees.lire(joueur)
		if d and joueur:GetAttribute("Statut") == "Mort" then
			if d.Jetons > 0 then
				reanimer(joueur)
			else
				Boutique.acheterProduit(joueur, "Reanimation")
			end
		end
	elseif action == "Langue" and type(cle) == "string" and table.find(Langue.Ordre, cle) then
		Donnees.modifier(joueur, function(d)
			d.Langue = cle
		end)
	elseif type(cle) == "string" then
		if action == "Code" and coffreOuvert then
			coffreOuvert(joueur, cle)
		elseif action == "Amelioration" then
			Boutique.ameliorer(joueur, cle)
		elseif action == "Effrayer" then
			demanderFrayeur(joueur, cle)
		elseif action == "Passe" then
			Boutique.acheterPasse(joueur, cle)
		elseif action == "Produit" and cle ~= "Reanimation" and cle ~= "Frayeur" then
			Boutique.acheterProduit(joueur, cle)
		end
	end
end)

local function utiliserCasier(joueur, casier)
	if joueur:GetAttribute("Statut") ~= "EnJeu" then
		return
	end
	if casier.occupant == joueur then
		sortirCasier(joueur, true)
	elseif casier.occupant then
		dire(joueur, "Il y a déjà quelqu'un dedans.")
	elseif joueur:GetAttribute("Cache") then
		return
	elseif Veilleuse.traque(joueur) then
		dire(joueur, "Elle te voit ! Sème-la d'abord !")
	elseif deplacer(joueur, casier.part.CFrame * CFrame.new(0, -1.1, 0)) then
		casier.occupant = joueur
		casier.invite.ActionText = "Sortir"
		joueur.Character.HumanoidRootPart.Anchored = true
		joueur:SetAttribute("Cache", true)
		Carte.jouer(casier.part, "Placard", 0.9)
	end
end

local function bonusQuotidien(joueur)
	local jour = os.time() // 86400
	local d = Donnees.lire(joueur)
	if not d or d.Jour >= jour then
		return
	end
	Donnees.modifier(joueur, function(data)
		data.Serie = if data.Jour == jour - 1 then math.min(data.Serie + 1, 7) else 1
		data.Jour = jour
	end)
	local gain = Donnees.recompenser(joueur, Config.PiecesQuotidien * d.Serie)
	dire(joueur, "Bonus du jour " .. d.Serie .. " : +" .. gain .. " pièces")
end

local function surPersonnage(joueur, perso)
	local h = perso:WaitForChild("Humanoid", 10)
	local r = perso:WaitForChild("HumanoidRootPart", 10)
	if not h or not r then
		return
	end
	h.Died:Connect(function()
		sortirCasier(joueur, false)
	end)
	task.wait(0.3)
	-- Réapparition après un « Réinitialiser » : retour au point de départ du chapitre
	if joueur:GetAttribute("Statut") == "EnJeu" then
		revenir(joueur, depart)
	elseif joueur:GetAttribute("Statut") == "Hall" then
		deplacer(joueur, Carte.hall.depart)
	end
end

local function donneesVoyage(joueur)
	local ok, d = pcall(function()
		return joueur:GetJoinData().TeleportData
	end)
	if RESERVE and (not reserveUtilisee or chapitre > 0) and ok and type(d) == "table" and Config.Difficultes[d.Difficulte] and type(d.Nombre) == "number" then
		return d
	end
	return nil
end
local attendus, finAttente = {}, nil
local function rejoindreReserve(joueur, d)
	attendre(function()
		return racine(joueur) ~= nil or joueur.Parent ~= Players
	end)
	if joueur.Parent ~= Players then
		return
	end
	if chapitre > 0 then -- arrivé après le départ : il rejoint ses amis
		deplacer(joueur, depart)
		protege[joueur] = os.clock() + Config.ProtectionRetour
		joueur:SetAttribute("Statut", "EnJeu")
		return
	end
	table.insert(attendus, joueur)
	if finAttente then
		return
	end
	finAttente = os.clock() + 25
	attendre(function()
		return #attendus >= math.min(d.Nombre, Config.JoueursMax) or os.clock() > finAttente
	end)
	local presents = {}
	for _, j in attendus do
		if j.Parent == Players then
			table.insert(presents, j)
		end
	end
	attendus = {}
	demarrerIci(presents, d.Difficulte)
end

local function arrivee(joueur)
	local voyage = donneesVoyage(joueur)
	joueur:SetAttribute("Statut", if voyage then "Voyage" else "Menu")
	joueur.CharacterAdded:Connect(function(perso)
		surPersonnage(joueur, perso)
	end)
	if joueur.Character then
		task.spawn(surPersonnage, joueur, joueur.Character)
	end
	local present, sauvegardable = Donnees.charger(joueur)
	if not present then
		return
	end
	if not sauvegardable then
		dire(joueur, if RunService:IsStudio() then "Mode test : progression non sauvegardée" else "Sauvegarde indisponible, essaie de te reconnecter")
	end
	Boutique.verifierPasses(joueur)
	bonusQuotidien(joueur)
	if voyage then
		rejoindreReserve(joueur, voyage)
	end
end

------------------------------------------------ démarrage
Carte.construire()
Vestibule.construire()
Envers.construire()
Veilleuse.creer()
Boutique.demarrer()
Salon.demarrer()
for _, casier in Carte.casiers do
	casier.invite.Triggered:Connect(function(joueur)
		utiliserCasier(joueur, casier)
	end)
end
versMenu()
workspace:SetAttribute("Pret", true)

Players.PlayerAdded:Connect(arrivee)
for _, joueur in Players:GetPlayers() do
	task.spawn(arrivee, joueur)
end
Players.PlayerRemoving:Connect(function(joueur)
	sortirCasier(joueur, false)
	dernierAppel[joueur], protege[joueur] = nil, nil
	visee[joueur], derniereFrayeur[joueur], derniereSemee[joueur] = nil, nil, nil
	Donnees.liberer(joueur)
	-- Plus personne dans l'histoire : on la remet à zéro
	for _, j in Players:GetPlayers() do
		if j ~= joueur and participe(j) then
			return
		end
	end
	if chapitre > 0 then
		versMenu()
	end
end)
game:BindToClose(Donnees.sauverTous)

-- La maison est hantée : portes qui bougent, silhouettes, bruits, jamais en pleine poursuite
task.spawn(function()
	while true do
		task.wait(math.random(26, 48))
		local joueurs = enJeu()
		if chapitre >= 2 and chapitre <= 4 and #joueurs > 0 and Veilleuse.calme() then
			local j = joueurs[math.random(#joueurs)]
			local p = racine(j).CFrame.Position
			local tirage = math.random(4)
			if tirage == 1 then
				for id, porte in Carte.portes do
					local d = (porte.part.CFrame.Position - p).Magnitude
					if not Carte.verrous[id] and d > 9 and d < 34 then
						Carte.bouger(id, not porte.ouverte)
						break
					end
				end
			elseif tirage == 2 and not j:GetAttribute("Cache") and Veilleuse.distance(p) > 40 then
				Effet:FireClient(j, "Apparition")
			elseif tirage == 3 then
				local a = math.random() * 6.28
				sonIci(({ "Coups", "Pas", "Chute", "Rire" })[math.random(4)], p.X + math.cos(a) * 15, p.Y + 3, p.Z + math.sin(a) * 15, 1.2)
			else
				Effet:FireClient(j, "Clignoter", 1.4)
				Effet:FireClient(j, "Son", "Chuchotement2", 0.7)
			end
		end
	end
end)

while true do
	task.wait(120)
	Donnees.sauverTous()
end
