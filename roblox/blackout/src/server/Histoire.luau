-- La deuxième moitié de la nuit : les affaires de Mamie, le coin, le pays de papier, les invités.
-- Chaque chapitre reçoit `c`, la boîte à outils de narration de Principal.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Plan = require(Shared:WaitForChild("Plan"))
local Carte = require(script.Parent:WaitForChild("Carte"))
local Envers = require(script.Parent:WaitForChild("Envers"))
local Veilleuse = require(script.Parent:WaitForChild("Veilleuse"))

local Histoire = {}

-- Remet les autres lieux dans leur état de départ (à chaque début de chapitre)
function Histoire.ranger()
	Envers.ouvrirCoin(false)
	for _, l in Envers.couloir.lampes do
		l[1].Transparency, l[2].Enabled = 0, true
		l[2].Color = Color3.fromRGB(255, 150, 82)
	end
	for _, i in Envers.veillee.invites do
		Envers.placerInvite(i, i.origine)
	end
	Envers.veillee.couvercle.CFrame = Envers.veillee.couvercleFerme
end

local function lampe(i, allumee, couleur)
	local l = Envers.couloir.lampes[i]
	l[1].Transparency, l[2].Enabled = if allumee then 0 else 1, allumee
	if couleur then
		l[2].Color = couleur
	end
end

------------------------------------------------ chapitre 4 : ce qui lui appartient
function Histoire.affaires(c)
	c.depart(c.point("ChambreEmma", 0, 2))
	c.portes({ "Entree" })
	Carte.lumieres("secours")
	workspace:SetAttribute("LampeTrouvee", true)
	Veilleuse.cacher()
	Carte.bouger("Emma", true)
	c.souvenirs(1, 5)
	local affaires = {
		{ "Lunettes", "Les lunettes de Mamie", -22.5, 3.25, -17 },
		{ "Alliance", "L'alliance de Mamie", 18.6, 3.05, 13 },
		{ "Photo", "La photo de mariage", -12.4, -10.85, -6.5 },
	}
	local pris, posees = {}, false
	local LIT = Vector3.new(-20, 16.2, -20.5)
	local function nombre()
		local n = 0
		for _ in pris do
			n += 1
		end
		return n
	end
	local function maj()
		local n = nombre()
		if n == 3 then
			c.objectif("Pose ses affaires sur son lit, dans la chambre de Mamie", LIT)
			return
		end
		local cibles = {}
		for i, a in affaires do
			if not pris[i] then
				table.insert(cibles, Vector3.new(a[3], a[4] + 0.5, a[5]))
			end
		end
		c.objectif("Retrouve les affaires de Mamie : " .. n .. "/3", table.unpack(cibles))
	end
	task.wait(1)
	c.parler("Toi", "Il y a une page collée au dos du journal...", 2.6)
	c.effet("Note", "La page collée", "Les morts veulent leurs affaires.\n\nSes lunettes. Son alliance. La photo du mariage.\n\nSi on les pose sur son lit, elle se couche. Je l'ai vu.\n\nMais dépêche-toi. Elle n'aime pas qu'on fouille.")
	task.wait(4)
	for i, a in affaires do
		c.poser(a[1], a[3], a[4], a[5], "Prendre", a[2], true, function()
			pris[i] = true
			maj()
			c.effet("Son", "Cles", 0.8)
			-- Chaque objet pris, la maison répond
			if a[1] == "Lunettes" then
				c.effet("Clignoter", 3)
				c.effet("Son", "Chuchotement", 1.4)
				c.parler("La Veilleuse", "Je n'y vois plus rien, mon petit. Approche.", 3)
			elseif a[1] == "Alliance" then
				for id in Carte.portes do
					if not Carte.verrous[id] then
						Carte.bouger(id, true)
					end
				end
				c.effet("Secousse", 0.7)
				c.effet("Son", "Claque", 1.6)
				c.parler("Toi", "Toutes les portes... en même temps.", 2.4)
			else
				c.effet("Son", "Rire", 1)
				task.wait(3)
				Veilleuse.attirer("Cave")
				c.effet("Aide", "Elle descend. Éteins tes pas, ou cours.")
			end
		end)
	end
	maj()
	Veilleuse.reveiller("ChambreMamie")
	c.poser("Invisible", LIT.X, LIT.Y - 0.6, LIT.Z, "Poser ses affaires", "Lit de Mamie", false, function(joueur)
		if nombre() == 3 then
			posees = true
		else
			c.dire(joueur, "Il en manque : " .. nombre() .. " sur 3.")
		end
	end)
	c.attendre(function()
		return posees
	end)
	Veilleuse.cacher()
	c.objectif("")
	Carte.lumieres("eteint")
	c.effet("Son", "Tissu", 1.6)
	task.wait(1.6)
	c.parler("Mamie", "Merci, mon petit. J'ai si froid, depuis dix ans.")
	c.parler("Toi", "Mamie ?... C'est toi qui marches dans la maison ?")
	c.parler("Mamie", "Non. Moi, je n'ai jamais quitté ce lit.", 3.4)
	c.effet("Son", "Coeur", 1.6)
	c.parler("Mamie", "Alors... qui te parle, depuis tout à l'heure ?", 3.6)
	-- Elle est penchée au pied du lit
	Veilleuse.montrer(Vector3.new(-20, 13, -11.5), LIT)
	Carte.lumieres("secours")
	c.effet("Regarder", Vector3.new(-20, 21, -11.5), 1)
	c.effet("Son", "CriFond", 1.8)
	c.effet("Secousse", 1.2)
	task.wait(1.1)
	Carte.lumieres("eteint")
	Veilleuse.cacher()
	task.wait(1.6)
end

------------------------------------------------ chapitre 5 : le coin
local COMPTINES = {
	Soleil = { "Quand il se lève, elle s'en va. Elle ne l'a jamais regardé en face.", "le SOLEIL" },
	Lune = { "Elle n'a pas de paupières. Toute la nuit, elle me regarde dormir.", "la LUNE" },
	["Étoile"] = { "Mamie en accrochait une tout en haut du sapin. Après, on faisait un vœu.", "l'ÉTOILE" },
}
function Histoire.coin(c)
	local K = Envers.couloir
	c.depart(c.point("ChambreEmma", 0, 2))
	c.portes({ "Entree" })
	Carte.lumieres("eteint")
	workspace:SetAttribute("LampeTrouvee", true)
	Veilleuse.cacher()
	Carte.bouger("Emma", true)
	local coin = Envers.coin.position
	task.wait(1.5)
	for _ = 1, 3 do
		c.sonIci("Coups", coin.X, coin.Y, coin.Z, 1.8)
		task.wait(1.3)
	end
	c.parler("Toi", "Trois coups. Ça vient de la chambre d'Emma... de l'intérieur du mur.")
	Envers.ouvrirCoin(true)
	c.effet("Son", "Papier", 1.5)
	c.objectif("Quelqu'un frappe dans un coin de la chambre d'Emma", coin)
	local entre = false
	c.poser("Invisible", coin.X, coin.Y - 0.6, coin.Z, "Se glisser dans le mur", "Le coin", false, function()
		entre = true
	end)
	c.attendre(function()
		return entre
	end)
	c.objectif("")
	c.parler("Emma", "Tu as trouvé notre cachette. Entre.")
	c.parler("Maissan", "Ici, c'est nous qui dessinons.", 2.6)
	c.noir(1.2)
	c.effet("Son", "Papier", 1.6)
	c.tousVers(K.entree)
	task.wait(1)
	c.parler("Toi", "Ce couloir... il n'existe pas.", 2.6)
	c.parler("Emma", "Trois portes, trois dessins. Écoute ma comptine. Si tu te trompes, elle t'ouvre.")

	local choix, chercheur = nil, nil
	for i, battant in K.portes do
		table.insert(c.objets, Carte.invite(battant, "Ouvrir", "Porte " .. ({ "au soleil", "à la lune", "à l'étoile" })[i], function(joueur)
			if not choix and c.actif(joueur) then
				choix, chercheur = i, joueur
			end
		end, 6))
	end
	local fin = Vector3.new(K.fin, 5, 0)
	local dernier, feuille = 0, nil
	local tour = 1
	while tour <= 3 do
		local bon = math.random(3)
		if bon == dernier then
			bon = bon % 3 + 1
		end
		dernier = bon
		choix = nil
		local signe = Envers.SIGNES[bon]
		local ROUGE = Color3.fromRGB(200, 44, 30)
		for i = 1, #K.lampes do
			lampe(i, tour == 1 or tour == 3 or i % 2 == 1, if tour == 3 then ROUGE else Color3.fromRGB(255, 150, 82))
		end
		workspace:SetAttribute("Signe", signe) -- repris par le journal et les essais
		if tour < 3 then
			c.objectif((if tour == 1 then "" else "Le même couloir. Encore.  ") .. "« " .. COMPTINES[signe][1] .. " »", fin)
			c.parler(if tour == 1 then "Emma" else "Maissan", COMPTINES[signe][1])
		else
			-- Au troisième tour, la voix ment. Emma et Maissan, elles, écrivent.
			local faux = Envers.SIGNES[bon % 3 + 1]
			c.objectif("Quelque chose est écrit par terre, au milieu du couloir", Vector3.new(-404, 1, 1.6), fin)
			feuille = c.note(-404, 0.1, 1.6, "Écrit au crayon", "Ce n'est pas nous qui chantons.\n\nElle a pris nos voix.\n\nNous, il nous reste nos crayons.\nEmma et Maissan\n\n« " .. COMPTINES[signe][1] .. " »")
			c.parler("Emma", "Cette fois, c'est facile. C'est " .. COMPTINES[faux][2] .. ". Dépêche-toi.")
		end
		-- Les lampes meurent derrière celui qui avance ; ce qui le suit n'a pas besoin de lumière
		local eteintes, montree = 0, false
		while not choix do
			task.wait(0.12)
			local arriere = math.huge
			for _, j in c.enJeu() do
				arriere = math.min(arriere, c.racine(j).CFrame.Position.X)
			end
			if tour > 1 and arriere < math.huge then
				for i = eteintes + 1, #K.lampes - 1 do
					if K.lampes[i][1].CFrame.Position.X < arriere - 9 then
						eteintes = i
						lampe(i, false)
						c.sonIci("Fusible", K.lampes[i][1].CFrame.Position.X, 8, 0, 0.8)
						if tour == 3 then -- elle avance de lampe en lampe
							Veilleuse.montrer(Vector3.new(K.lampes[i][1].CFrame.Position.X - 10, 0, 0), fin)
						end
					end
				end
				if tour == 2 and not montree and arriere > K.debut + 52 then
					montree = true
					Veilleuse.montrer(Vector3.new(K.debut + 5, 0, 0), fin)
					c.effet("Son", "Rire", 1.2)
					c.sonIci("Pas", K.debut + 20, 3, 0, 2)
				end
			end
		end
		if feuille then
			feuille:Destroy()
			feuille = nil
		end
		if choix == bon then
			c.effet("Son", "Serrure", 1.4)
			tour += 1
			if tour <= 3 then
				c.noir(0.7)
				Veilleuse.cacher()
				c.tousVers(K.entree)
				c.effet("Son", "Claque", 1.2)
			end
		else
			-- Mauvaise porte : elle était derrière
			for i = 1, #K.lampes - 1 do
				lampe(i, false)
			end
			local r = chercheur and c.racine(chercheur)
			if r then
				local p = r.CFrame.Position
				Veilleuse.montrer(Vector3.new(p.X - 6, 0, 0), p)
				c.effet("Regarder", Vector3.new(p.X - 6, 7.6, 0), 0.5)
				c.effet("Son", "Frisson", 1.8)
				task.wait(0.65)
				Veilleuse.cacher()
				Veilleuse.attraper(chercheur)
			end
			for _, j in c.enJeu() do
				c.deplacer(j, K.entree)
			end
			c.attendre(function()
				return #c.enJeu() > 0
			end)
		end
	end
	c.objectif("")
	Veilleuse.cacher()
	c.effet("Son", "BoiteMusique", 0.9)
	c.noir(1.4)
end

------------------------------------------------ chapitre 6 : le pays de papier
local PAGES = {
	{ "Page 1", "Pour mes huit ans, Mamie m'a cousu un costume de lapin géant.\n\nElle n'avait plus assez de tissu.\n\nElle est descendue à la cave en chercher.\n\nElle est remontée avec un drôle de sourire." },
	{ "Page 2", "Le soir de la fête, le lapin a applaudi.\n\nTout le monde a ri.\n\nMoi, j'ai vu Mamie dans la cuisine.\n\nAlors qui était dans le costume ?" },
	{ "Page 3", "J'ai regardé dans les yeux du lapin.\n\nIl n'y a personne dedans.\n\nC'est juste noir, et ça respire.\n\nLe lendemain, Mamie était morte." },
	{ "Page 4", "Il a besoin de voix pour appeler les gens.\n\nIl a pris celle de Mamie.\n\nEnsuite il a pris la mienne.\n\nIl range les gens dans ses coutures. Il y a encore de la place." },
	{ "Page 5", "J'ai dessiné une porte dans le coin de ma chambre et je suis passée derrière.\n\nIci il me cherche, mais il compte mal.\n\nMoi, je ne peux plus sortir.\n\nToi, si. Si tu ne te retournes pas." },
}
function Histoire.papier(c)
	local P = Envers.papier
	c.depart(P.entree)
	workspace:SetAttribute("LampeTrouvee", true)
	Veilleuse.cacher()
	c.tousVers(P.entree)
	local n, assemble, restantes = 0, false, {}
	task.wait(1.5)
	c.effet("Filles", Vector3.new(-406, 0, 126), Vector3.new(-406, 0, 160), 5)
	c.parler("Toi", "Des arbres en papier... C'est leur dessin. Je suis dedans.")
	c.parler("Maissan", "On a déchiré notre histoire en cinq. Retrouve les pages, avant qu'il ne les mange.")
	local function maj()
		if n == #P.pages then
			c.objectif("Recolle l'histoire sur le lit d'Emma, au milieu des bougies", P.lit)
			return
		end
		local cibles = {}
		for _, v in restantes do
			table.insert(cibles, v + Vector3.new(0, 1, 0))
		end
		c.objectif("Retrouve les pages déchirées : " .. n .. "/5", table.unpack(cibles))
	end
	for i, p in P.pages do
		restantes[i] = p
		c.poser("Dessin", p.X, p.Y, p.Z, "Ramasser", "Page déchirée", true, function(joueur)
			restantes[i] = nil
			n += 1
			maj()
			-- L'histoire se lit dans l'ordre, quel que soit le chemin
			c.effet("Note", PAGES[n][1], PAGES[n][2])
			c.recompenser(joueur, 10)
			if n == 1 then
				task.wait(3)
				c.effet("Secousse", 0.8)
				c.effet("Son", "CriFond", 1)
				c.effet("Aide", "Il est entré dans le dessin. Les grandes feuilles te cachent.")
				Veilleuse.reveiller(c.zoneLoin(p, { "PapierNO", "PapierNE", "PapierSO", "PapierSE" }))
			elseif n == 3 then
				task.wait(6)
				c.effet("Clignoter", 2)
				c.parler("Emma", "Viens, on est là. Juste derrière l'arbre.", 3)
				c.parler("Toi", "...Elles n'ont plus de voix.", 2.2)
			end
		end)
	end
	maj()
	c.poser("Invisible", P.lit.X, 2.4, P.lit.Z, "Recoller les pages", "Lit d'Emma", false, function(joueur)
		if n == #P.pages then
			assemble = true
		else
			c.dire(joueur, "Il manque des pages : " .. n .. " sur 5.")
		end
	end)
	c.attendre(function()
		return assemble
	end)
	Veilleuse.cacher()
	c.objectif("")
	c.effet("Son", "BoiteMusique", 1)
	task.wait(1.5)
	c.parler("Toi", "Ce n'était pas Mamie. Ça n'a jamais été Mamie.")
	if c.ours() then
		c.parler("Toi", "Nono bouge dans ma main. Il montre la sortie. Tenez bon, toutes les deux.")
	end
	c.effet("Note", "Au dos des pages", "Il a organisé une fête pour toi, dans la grande pièce noire.\n\nIl y a des bougies, et des invités très sages.\n\nIls ne bougent que si tu ne les regardes PAS.\n\nAllume tout. Et regarde qui est dans la boîte.")
	task.wait(6)
	c.effet("Son", "Papier", 1.8)
	c.effet("Secousse", 1)
	c.noir(1.4)
end

------------------------------------------------ chapitre 7 : les invités
local PLAT = Vector3.new(1, 0, 1)
function Histoire.invites(c)
	local V = Envers.veillee
	c.depart(V.entree)
	workspace:SetAttribute("LampeTrouvee", true)
	Veilleuse.cacher()
	c.tousVers(V.entree)
	local allumes, allume, ouvert = 0, {}, false
	task.wait(1.2)
	c.parler("Toi", "Des mannequins. Assis comme à un enterrement.", 2.8)
	c.parler("La Veilleuse", "Chut... Ils prient pour toi.", 2.6)
	c.effet("Aide", "Ils ne bougent que lorsque personne ne les regarde.")
	local function maj()
		if allumes == 4 then
			c.objectif("Ouvre le cercueil", V.cercueil)
			return
		end
		local cibles = {}
		for i, p in V.cierges do
			if not allume[i] then
				table.insert(cibles, p + Vector3.new(0, 3.6, 0))
			end
		end
		c.objectif("Allume les quatre cierges : " .. allumes .. "/4.  Ne les quitte pas des yeux.", table.unpack(cibles))
	end
	for i, p in V.cierges do
		c.poser("Cierge", p.X, p.Y, p.Z, "Allumer", "Cierge", false, function()
			if allume[i] then
				return
			end
			allume[i] = true
			allumes += 1
			table.insert(c.objets, Envers.flamme(p + Vector3.new(0, 3.4, 0)))
			c.sonIci("Souffle", p.X, 4, p.Z, 1)
			maj()
			if allumes == 2 then
				c.sonIci("Coups", V.cercueil.X, 3, V.cercueil.Z, 2.6)
			elseif allumes == 4 then
				c.effet("Son", "Grincement", 1.8)
				V.couvercle.CFrame = V.couvercleFerme * CFrame.new(-1.5, 0.3, 0) * CFrame.Angles(0, 0, math.rad(28))
			end
		end)
	end
	maj()
	c.poser("Invisible", V.cercueil.X, V.cercueil.Y - 0.6, V.cercueil.Z, "Regarder dedans", "Cercueil", false, function(joueur)
		if allumes == 4 then
			ouvert = true
		else
			c.dire(joueur, "Le couvercle ne bouge pas. Il fait trop sombre pour lui.")
		end
	end)

	-- Ils avancent dans le dos des joueurs, plus vite à chaque cierge allumé
	local reveil = os.clock() + 6
	local prochainBruit = 0
	while not ouvert do
		local dt = task.wait(0.1)
		local vivants = {}
		for _, j in c.enJeu() do
			local cf = c.racine(j).CFrame
			table.insert(vivants, { j, cf.Position * PLAT, cf.LookVector * PLAT })
		end
		if os.clock() > reveil and #vivants > 0 then
			for _, inv in V.invites do
				local ici = inv.cf.Position
				local vu, proche, dp = false, nil, math.huge
				for _, v in vivants do
					local vers = ici - v[2]
					local d = vers.Magnitude
					if d > 0.1 and vers.Unit:Dot(v[3].Unit) > 0.4 then
						vu = true
						break
					end
					if d < dp and not c.protege(v[1]) then
						proche, dp = v, d
					end
				end
				if not vu and proche then
					local vitesse = (2.4 + allumes * 0.9) * c.regles().Vitesse
					if dp < 3.2 then
						for _, autre in V.invites do -- tout le monde se rassoit
							Envers.placerInvite(autre, autre.origine)
						end
						reveil = os.clock() + 6
						Veilleuse.attraper(proche[1])
						break
					end
					local p = ici + (proche[2] - ici).Unit * math.min(vitesse * dt, dp)
					Envers.placerInvite(inv, CFrame.lookAt(p, proche[2]))
					if os.clock() > prochainBruit then
						prochainBruit = os.clock() + 2.4
						c.sonIci("Os", p.X, 4, p.Z, 1.4)
					end
				end
			end
		end
	end
	c.objectif("")
	c.effet("Son", "Coeur", 1.8)
	c.effet("Note", "Dans le cercueil", "Il n'y a pas de corps.\n\nSeulement une photo encore tiède, qui sort à peine de l'appareil.\n\nC'est toi. De dos. Dans cette pièce.\n\nElle a été prise il y a trois secondes.")
	task.wait(6.5)
	-- Tout le monde s'est levé
	local but = V.cercueil * PLAT
	for i, inv in V.invites do
		local a = -1.2 + (i - 1) / math.max(1, #V.invites - 1) * 2.4
		local p = but + Vector3.new(math.cos(a) * 9, 0, math.sin(a) * 9)
		Envers.placerInvite(inv, CFrame.lookAt(p, but))
	end
	Veilleuse.montrer(but + Vector3.new(13, 0, 0), but)
	c.effet("Regarder", but + Vector3.new(13, 7.6, 0), 1.3)
	c.effet("Son", "Frisson", 2)
	c.parler("La Veilleuse", "Souris.", 1.4)
	c.effet("Son", "CriFond", 1.8)
	c.effet("Secousse", 1.6)
	c.noir(1.5)
	Veilleuse.cacher()
end

return Histoire
