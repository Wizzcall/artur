-- Tous les réglages du jeu. Unités : studs et secondes.
local Config = {}
Config.Traversees = 3
Config.Vote = 8 -- choix de la carte par les joueurs
Config.Attente = 4 -- le temps de découvrir la carte élue
Config.Decompte = 3
Config.PremierChoix = 2 -- la première traversée part tout de suite, sans héros ni poulet
Config.Decision = 5 -- pour choisir héros ou poulet
Config.DureeHeros = 18
Config.PoidsJoueur = 3 -- un vrai joueur a plus de chances qu'un robot d'être choisi
Config.Duree = { 32, 32, 36 }
Config.Resultats = 7
Config.Participants = 16 -- complété par des robots
Config.Tirage = 2.6 -- suspense avant de savoir qui attrape

-- Le champ : les coureurs vont d'un camp à l'autre le long de Z
Config.DemiLargeur = 44
Config.DemiLongueur = 120 -- au-delà : camp, à l'abri
Config.ProfondeurCamp = 26

-- Course : on prend de l'élan, on le perd dans les virages serrés
Config.Vitesse = {
	Coureur = { depart = 17, max = 30, elan = 1.5, esquive = 84, duree = 0.3 },
	Chasseur = { depart = 17, max = 31, elan = 1.7, esquive = 78 },
}
-- Esquives : trois en réserve, qui se rechargent une à une. Pendant `invisible` secondes, rien ne peut toucher le coureur.
-- Esquiver avec un attrapeur à moins de `pres` pas : il trébuche, et on gagne des pièces, de plus en plus si on enchaîne.
Config.Esquive = { reserve = 3, recharge = 2, invisible = 0.32, pres = 11, trebuche = 0.9, gain = 3 }
Config.Portee = 4.6 -- distance à laquelle on se fait attraper
Config.Etourdi = 2.5 -- un nouvel attrapeur reste immobile le temps que les autres s'éloignent

Config.Gains = { Heros = 30, Traversee = 10, Victoire = 50, Capture = 15, VictoireChasseur = 20 }
Config.Trainees = {
	{ id = "Lune", depart = 5, rarete = 1, prix = 100, couleurs = { Color3.fromRGB(206, 226, 246), Color3.fromRGB(64, 104, 164) } },
	{ id = "Carotte", depart = 10, rarete = 1, prix = 200, couleurs = { Color3.fromRGB(255, 150, 60), Color3.fromRGB(120, 26, 10) } },
	{ id = "Fraise", depart = 15, rarete = 2, prix = 350, couleurs = { Color3.fromRGB(222, 44, 62), Color3.fromRGB(74, 6, 24) } },
	{ id = "Toxique", depart = 20, rarete = 2, prix = 600, couleurs = { Color3.fromRGB(84, 214, 160), Color3.fromRGB(8, 70, 62) } },
	{ id = "Or", depart = 28, rarete = 3, prix = 1200, couleurs = { Color3.fromRGB(255, 226, 120), Color3.fromRGB(214, 140, 20) } },
	{ id = "Arc", depart = 35, rarete = 4, prix = 0, fragments = 5, couleurs = { Color3.fromRGB(120, 240, 200), Color3.fromRGB(72, 160, 240), Color3.fromRGB(150, 92, 230) } },
}
-- Accessoires créés par Roblox (numéros du catalogue) ; `place` : emplacement sur le personnage
local DOS, TETE, VISAGE, OUTIL = "BackAccessory", "HatAccessory", "FaceAccessory", "Outil"
Config.Rayons = {
	-- Armes inventées pour le jeu (dessinées dans Inventions). Elles ne servent qu'à celui qui attrape : le coup touche à `portee` pas,
	-- et ralentit `gel` secondes les coureurs deux fois plus loin. En plus : `elan` (charge), `souffle` (rayon du ralenti), `tir` (rayon droit devant)
	{ cle = "Epees", attribut = "Arme", articles = {
		{ id = "Nocturne", invention = true, rarete = 1, prix = 0, place = OUTIL, portee = 7, gel = 2, recharge = 4.5, couleur = Color3.fromRGB(70, 170, 255) },
		{ id = "Voltage", invention = true, rarete = 1, prix = 300, place = OUTIL, portee = 8, gel = 2, recharge = 3, couleur = Color3.fromRGB(255, 226, 70) },
		{ id = "Comete", invention = true, rarete = 2, prix = 700, place = OUTIL, portee = 8, gel = 2, recharge = 4, elan = 0.34, couleur = Color3.fromRGB(255, 110, 40) },
		{ id = "Glaciale", invention = true, rarete = 2, prix = 1000, place = OUTIL, portee = 9, gel = 3.5, recharge = 4.5, couleur = Color3.fromRGB(150, 228, 255) },
		{ id = "Faucheuse", invention = true, rarete = 3, prix = 2027, place = OUTIL, portee = 8, gel = 3, recharge = 5, souffle = 40, couleur = Color3.fromRGB(255, 40, 84) },
		{ id = "Eclipse", invention = true, rarete = 4, prix = 0, fragments = 8, place = OUTIL, portee = 9, gel = 3, recharge = 4.4, tir = 45, couleur = Color3.fromRGB(190, 96, 255) },
	} },
	-- Objets de coureur : chacun ne sert qu'une fois, on les rachète. `usages` : combien on peut en utiliser par manche
	{ cle = "Objets", attribut = "Objet", articles = {
		{ id = "Soin", invention = true, rarete = 1, prix = 40, usages = 1, couleur = Color3.fromRGB(80, 255, 150) },
		{ id = "Turbo", invention = true, rarete = 1, prix = 30, usages = 2, duree = 4, couleur = Color3.fromRGB(80, 200, 255) },
		{ id = "Aimant", invention = true, rarete = 1, prix = 35, usages = 1, duree = 12, couleur = Color3.fromRGB(255, 196, 70) },
		{ id = "Piege", invention = true, rarete = 2, prix = 50, usages = 2, duree = 3, couleur = Color3.fromRGB(255, 72, 60) },
		{ id = "Bulle", invention = true, rarete = 2, prix = 60, usages = 1, duree = 4, couleur = Color3.fromRGB(120, 220, 255) },
		{ id = "Fantome", invention = true, rarete = 3, prix = 70, usages = 1, duree = 5, couleur = Color3.fromRGB(190, 120, 255) },
		{ id = "Teleporteur", invention = true, rarete = 3, prix = 90, usages = 1, duree = 32, couleur = Color3.fromRGB(90, 120, 255) },
		{ id = "Drone", invention = true, rarete = 4, prix = 120, usages = 1, duree = 30, couleur = Color3.fromRGB(80, 255, 150) },
	} },
	{ cle = "Ailes", attribut = "Ailes", articles = {
		{ id = "AilesEmeraude", rarete = 1, prix = 350, image = 1033116801, place = DOS, force = 66, recharge = 14 },
		{ id = "AilesEau", rarete = 2, prix = 700, image = 1320950054, place = DOS, force = 72, recharge = 13 },
		{ id = "AilesOr", rarete = 2, prix = 900, image = 968192196, place = DOS, force = 76, recharge = 12 },
		{ id = "AilesDragon", rarete = 3, prix = 1700, image = 107758660402174, place = DOS, force = 84, recharge = 11 },
		{ id = "AilesMinuit", rarete = 3, prix = 2027, image = 133475251347339, place = DOS, force = 88, recharge = 10 },
		{ id = "AilesGivre", rarete = 4, prix = 0, fragments = 10, image = 73974892231117, place = DOS, force = 96, recharge = 8 },
	} },
	{ cle = "Chapeaux", attribut = "Chapeau", articles = {
		{ id = "CasqueChat", rarete = 1, prix = 200, image = 244159564, place = TETE, bonus = 10, boucliers = 0 },
		{ id = "HautDeForme", rarete = 1, prix = 300, image = 163538941, place = TETE, bonus = 20, boucliers = 0 },
		{ id = "Samourai", rarete = 2, prix = 600, image = 8569514, place = TETE, bonus = 10, boucliers = 1 },
		{ id = "Kitsune", rarete = 2, prix = 850, image = 3756446030, place = VISAGE, bonus = 25, boucliers = 1 },
		{ id = "CouronneFeu", rarete = 3, prix = 1600, image = 169285139, place = TETE, bonus = 40, boucliers = 1 },
		{ id = "Couronne2027", rarete = 4, prix = 0, fragments = 7, image = 98274162219743, place = TETE, bonus = 50, boucliers = 2 },
	} },
	{ cle = "Trainees", attribut = "Trainee", articles = Config.Trainees },
	-- Danses créées par Roblox (`danse` : l'animation, `image` : la vignette). `musique` : morceaux APM fournis par Roblox pour ses jeux,
	-- entendus par tous ceux qui sont autour ; `volume` met les morceaux au même niveau
	{ cle = "Danses", attribut = "Danse", articles = {
		{ id = "DanseRigolote", rarete = 1, prix = 150, image = 4212499637, danse = 10714069471 },
		{ id = "DanseLigne", rarete = 1, prix = 300, image = 4049646104, danse = 10714383856 },
		{ id = "DanseFloss", rarete = 2, prix = 700, image = 5917570207, danse = 10714340543, musique = 1843468325, volume = 0.8 },
		{ id = "DanseDauphin", rarete = 2, prix = 1000, image = 5938365243, danse = 10714068222, musique = 1839281828, volume = 0.8, debut = 2 },
		{ id = "DanseBreak", rarete = 3, prix = 2027, image = 5915773992, danse = 10714003221, musique = 1837663594, volume = 0.42 },
		{ id = "DanseCygne", rarete = 4, prix = 0, fragments = 5, image = 7466048475, danse = 10714352930, musique = 9043489098, volume = 2 },
	} },
	-- Armes exclusives : passes à 99 Robux en vente jusqu'à `Config.FinExclusifs`, sauf Infini qui ne se gagne qu'à la roue.
	-- Elles ne sont pas plus fortes qu'une arme légendaire. `pass` : numéro du passe Roblox (0 = pas encore en vente)
	{ cle = "Exclusifs", attribut = "Arme", articles = {
		{ id = "Abysse", invention = true, rarete = 5, prix = 0, robux = 99, pass = 0, place = OUTIL, portee = 10, gel = 3, recharge = 4.2, couleur = Color3.fromRGB(20, 220, 200) },
		{ id = "Solaris", invention = true, rarete = 5, prix = 0, robux = 99, pass = 0, place = OUTIL, portee = 10, gel = 3, recharge = 4.2, couleur = Color3.fromRGB(255, 190, 50) },
		{ id = "Ronce", invention = true, rarete = 5, prix = 0, robux = 99, pass = 0, place = OUTIL, portee = 9, gel = 3.5, recharge = 3.6, couleur = Color3.fromRGB(255, 60, 120) },
		{ id = "Infini", invention = true, rarete = 5, prix = 0, roue = true, place = OUTIL, portee = 10, gel = 3, recharge = 3.8, tir = 45, couleur = Color3.fromRGB(255, 140, 240) },
	} },
}
Config.Repit = 4 -- après un étourdissement ou un ralentissement, tranquille pendant ce temps
Config.StockMax = 9 -- de chaque objet
-- Sur la piste, à ramasser en courant : des pièces, et rarement un fragment, posé au milieu, là où c'est dangereux.
-- `chance` : par traversée, pour tout le serveur. Un héros qui passe gagne aussi un fragment.
Config.Butin = { pieces = 16, valeur = 5, chance = 0.2, rayon = 4.5, aimant = 20 }
-- La roue : `chance` sur 100 000. Les tours se paient en pièces gagnées en jouant, jamais en Robux.
Config.PrixTour, Config.AttenteTour = 150, 20 * 3600 -- un tour offert toutes les 20 heures
Config.Roue = {
	{ id = "Infini", chance = 1, couleur = Color3.fromRGB(226, 230, 238), neon = true },
	{ pieces = 50, chance = 40000, couleur = Color3.fromRGB(24, 26, 32) },
	{ pieces = 200, chance = 15000, couleur = Color3.fromRGB(14, 52, 160) },
	{ tour = true, chance = 4999, couleur = Color3.fromRGB(8, 110, 66) },
	{ pieces = 100, chance = 27000, couleur = Color3.fromRGB(62, 68, 82) },
	{ pieces = 1000, chance = 2000, couleur = Color3.fromRGB(222, 150, 50) },
	{ id = "Voltage", chance = 3000, couleur = Color3.fromRGB(168, 18, 34) },
	{ pieces = 400, chance = 8000, couleur = Color3.fromRGB(70, 32, 150) },
}
Config.Doublon = { Infini = 5000, Voltage = 300 } -- pièces reçues si on a déjà l'arme
Config.FinExclusifs = 1799276400 -- 7 janvier 2027, minuit (Paris) : après, plus de vente
Config.Hub = Vector3.new(0, 500, -1300) -- le lobby flotte loin de la piste
-- Une surprise à la deuxième et à la troisième traversée, jamais deux fois la même dans une manche
Config.Evenements = { "PluieOr", "Blizzard", "Vitesse", "Esquives", "Geant" }
Config.Geant = 1.7 -- taille de l'attrapeur géant
Config.VitesseFolle = 1.25
-- Bandes d'élan peintes au sol : les coureurs qui passent dessus accélèrent
Config.Elans = { nombre = 6, rayon = 5.5, duree = 1.1, force = 1.4 }
-- Trois missions par jour, les mêmes pour tout le monde ; les trois réclamées : des fragments en plus
Config.Missions = {
	{ id = "Lignes", but = 6, prix = 80 },
	{ id = "Parfaites", but = 4, prix = 100 },
	{ id = "Captures", but = 3, prix = 90 },
	{ id = "Butin", but = 25, prix = 60 },
	{ id = "Survies", but = 1, prix = 100 },
	{ id = "Manches", but = 3, prix = 70 },
}
Config.PrimeMissions = 2
-- Façons de courir (animations créées par Roblox) : ninja, loup-garou, super-héros, dessin animé
Config.Allures = { Coureur = 656118852, Chasseur = 1083216690, Heros = 616117076, Poulet = 742638842 }
-- Cri de l'attrapeur : tous les coureurs autour ralentissent un instant
Config.Cri = { rayon = 26, gel = 1.4, recharge = 12 }
-- On glisse : la vitesse suit la direction avec un léger retard, et on dérape quand on lâche tout
Config.Glisse = { reprise = 6.5, freinage = 40 }
Config.DelaiSoin = 3 -- secondes pour se soigner après avoir été touché
Config.Lenteur = 0.6 -- vitesse des coureurs ralentis par une arme
Config.Turbo = 1.4
-- L'article porté par un joueur dans un rayon ("Arme", "Objet", "Ailes", "Chapeau", "Trainee")
function Config.porte(joueur, attribut, lu)
	local id = joueur:GetAttribute(lu or attribut)
	for _, r in Config.Rayons do
		if r.attribut == attribut then
			for _, a in r.articles do
				if a.id == id then
					return a
				end
			end
		end
	end
	return nil
end
Config.Deguisements = {
	Heros = { { image = 501959589, place = DOS }, { image = 13844618, place = VISAGE } },
	Poulet = { { image = 121390996, place = TETE } },
}
Config.Lieux = { "Village", "Lac", "Foret", "Forteresse", "Gare", "Faille" }
Config.Vignettes = { -- cartes à voter : haut et bas du ciel derrière la maquette
	Village = { Color3.fromRGB(66, 96, 156), Color3.fromRGB(226, 178, 160) },
	Lac = { Color3.fromRGB(20, 38, 78), Color3.fromRGB(74, 126, 160) },
	Foret = { Color3.fromRGB(94, 130, 176), Color3.fromRGB(202, 216, 232) },
	Forteresse = { Color3.fromRGB(56, 66, 100), Color3.fromRGB(176, 150, 148) },
	Gare = { Color3.fromRGB(22, 32, 62), Color3.fromRGB(86, 98, 134) },
	Faille = { Color3.fromRGB(18, 26, 60), Color3.fromRGB(66, 84, 142) },
	Hub = { Color3.fromRGB(84, 122, 196), Color3.fromRGB(176, 202, 236) },
}
-- Lumière de chaque lieu, appliquée chez le joueur : { heure, force du soleil, ambiance, ambiance dehors, densité de l'air, brume }
Config.Ambiances = {
	Village = { 17.2, 2.4, Color3.fromRGB(104, 104, 128), Color3.fromRGB(140, 146, 176), 0.3, 1.2 },
	Lac = { 20.5, 2, Color3.fromRGB(84, 100, 128), Color3.fromRGB(116, 142, 180), 0.26, 0.6 },
	Foret = { 10.5, 2.6, Color3.fromRGB(112, 118, 134), Color3.fromRGB(150, 162, 184), 0.34, 1.6 },
	Forteresse = { 17.7, 2.2, Color3.fromRGB(96, 94, 112), Color3.fromRGB(128, 128, 154), 0.34, 1.8 },
	Gare = { 21, 2, Color3.fromRGB(92, 94, 116), Color3.fromRGB(118, 128, 162), 0.3, 1 },
	Faille = { 22, 2, Color3.fromRGB(84, 94, 134), Color3.fromRGB(112, 128, 182), 0.32, 0.8 },
	Hub = { 14.2, 2.4, Color3.fromRGB(122, 128, 150), Color3.fromRGB(154, 168, 200), 0.3, 1 },
}
-- Musiques APM et bruitages Pro Sound Effects / Roblox, libres dans Roblox
Config.Sons = {
	Armes = 82153503383760, -- un seul fichier, un son par arme toutes les deux secondes : voir SonsArmes.luau
	Cri = 97326525387777, Coeur = 9043365727, Attente = 1844837042, Course = 1835908376, Trompette = 9117240797, Feu = 9114447104, Minuit = 9044909356, Heros = 1836860398, Tambour = 1840444182, Sifflet = 9118113825, Touche = 6586979979, Elan = 15674975792,
	Clic = 15675028888, Victoire = 1836473422, Foule = 9112766176,
}
return Config
