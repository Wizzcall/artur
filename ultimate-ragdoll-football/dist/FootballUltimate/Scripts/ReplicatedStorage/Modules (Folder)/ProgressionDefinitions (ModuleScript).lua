--[[
	ProgressionDefinitions (ModuleScript) — ReplicatedStorage/Modules/ProgressionDefinitions
	Source unique de vérité (serveur + client) pour :
	  - les RANGS compétitifs (calculés à partir de la cote Elo)
	  - les SAISONS (automatiques, 8 semaines, numérotées à partir de la saison 1)
	  - le CATALOGUE des cosmétiques (titres, traînées de ballon, plaques de nom, célébrations)
	  - les RÉCOMPENSES des 100 niveaux (crédits + objets cosmétiques)
	Aucune récompense ne donne d'avantage en jeu : l'équilibre compétitif est préservé.
	Les fonctions "add/owns" modifient / lisent un profil : seul le serveur les utilise pour écrire.
]]

local ProgressionDefinitions = {}

---------------------------------------------------------------- Rangs

ProgressionDefinitions.PlacementMatches = 10

-- Du plus bas au plus haut. minMMR inclus.
ProgressionDefinitions.Ranks = {
	{ id = "Bronze3", name = "Bronze III", group = "Bronze", minMMR = 0, color = Color3.fromRGB(176, 120, 72) },
	{ id = "Bronze2", name = "Bronze II", group = "Bronze", minMMR = 800, color = Color3.fromRGB(186, 128, 78) },
	{ id = "Bronze1", name = "Bronze I", group = "Bronze", minMMR = 870, color = Color3.fromRGB(198, 138, 84) },
	{ id = "Silver3", name = "Argent III", group = "Argent", minMMR = 940, color = Color3.fromRGB(170, 180, 192) },
	{ id = "Silver2", name = "Argent II", group = "Argent", minMMR = 1000, color = Color3.fromRGB(186, 196, 208) },
	{ id = "Silver1", name = "Argent I", group = "Argent", minMMR = 1060, color = Color3.fromRGB(204, 212, 224) },
	{ id = "Gold3", name = "Or III", group = "Or", minMMR = 1120, color = Color3.fromRGB(232, 182, 60) },
	{ id = "Gold2", name = "Or II", group = "Or", minMMR = 1180, color = Color3.fromRGB(242, 194, 66) },
	{ id = "Gold1", name = "Or I", group = "Or", minMMR = 1240, color = Color3.fromRGB(255, 208, 76) },
	{ id = "Plat3", name = "Platine III", group = "Platine", minMMR = 1300, color = Color3.fromRGB(80, 210, 200) },
	{ id = "Plat2", name = "Platine II", group = "Platine", minMMR = 1360, color = Color3.fromRGB(96, 222, 212) },
	{ id = "Plat1", name = "Platine I", group = "Platine", minMMR = 1420, color = Color3.fromRGB(112, 234, 224) },
	{ id = "Diamond3", name = "Diamant III", group = "Diamant", minMMR = 1480, color = Color3.fromRGB(110, 160, 255) },
	{ id = "Diamond2", name = "Diamant II", group = "Diamant", minMMR = 1550, color = Color3.fromRGB(126, 174, 255) },
	{ id = "Diamond1", name = "Diamant I", group = "Diamant", minMMR = 1620, color = Color3.fromRGB(144, 188, 255) },
	{ id = "Elite", name = "Élite", group = "Élite", minMMR = 1700, color = Color3.fromRGB(190, 120, 255) },
	{ id = "Legend", name = "Légende", group = "Légende", minMMR = 1850, color = Color3.fromRGB(255, 90, 90) },
}

ProgressionDefinitions.Unranked = {
	id = "Unranked",
	name = "Non classé",
	group = "Non classé",
	minMMR = 0,
	color = Color3.fromRGB(150, 156, 172),
}

-- Crédits de fin de saison selon le groupe atteint (pic de la saison)
ProgressionDefinitions.SeasonCredits = {
	Bronze = 150,
	Argent = 250,
	Or = 400,
	Platine = 600,
	Diamant = 850,
	["Élite"] = 1200,
	["Légende"] = 1600,
}

function ProgressionDefinitions.getRank(mmr, placementMatchesPlayed)
	if (placementMatchesPlayed or 0) < ProgressionDefinitions.PlacementMatches then
		return ProgressionDefinitions.Unranked
	end
	local result = ProgressionDefinitions.Ranks[1]
	for _, rank in ProgressionDefinitions.Ranks do
		if mmr >= rank.minMMR then
			result = rank
		end
	end
	return result
end

-- Rang suivant (ou nil au sommet)
function ProgressionDefinitions.getNextRank(rank)
	for index, candidate in ProgressionDefinitions.Ranks do
		if candidate.id == rank.id then
			return ProgressionDefinitions.Ranks[index + 1]
		end
	end
	return nil
end

---------------------------------------------------------------- Saisons

-- Saison 1 : 1er décembre 2026 00:00 UTC. Une saison = 8 semaines, enchaînées automatiquement.
ProgressionDefinitions.SeasonEpoch = 1796083200
ProgressionDefinitions.SeasonLength = 56 * 24 * 3600
ProgressionDefinitions.SeasonSoftReset = 0.5 -- la cote se rapproche de 1000 de moitié à chaque saison
ProgressionDefinitions.StartingMMR = 1000

function ProgressionDefinitions.getSeason(now)
	local elapsed = math.max(0, now - ProgressionDefinitions.SeasonEpoch)
	return math.floor(elapsed / ProgressionDefinitions.SeasonLength) + 1
end

function ProgressionDefinitions.getSeasonEnd(season)
	return ProgressionDefinitions.SeasonEpoch + season * ProgressionDefinitions.SeasonLength
end

---------------------------------------------------------------- Catalogue cosmétique

-- Traînée du ballon quand TU frappes (vue par tous les joueurs)
local function seq(a, b)
	return ColorSequence.new(a, b or a)
end

ProgressionDefinitions.Catalog = {
	Titles = {
		Debutant = { name = "Débutant" },
		Espoir = { name = "Espoir" },
		Titulaire = { name = "Titulaire" },
		Capitaine = { name = "Capitaine" },
		Buteur = { name = "Buteur né" },
		Maestro = { name = "Maestro" },
		Muraille = { name = "Muraille" },
		Phenomene = { name = "Phénomène" },
		LegendeClub = { name = "Légende du club" },
		Icone = { name = "Icône" },
		Immortel = { name = "Immortel" },
		BallonOr = { name = "Ballon d'Or" },
		-- Pass de saison
		Assidu = { name = "Assidu" },
		Abonne = { name = "Abonné du virage" },
		Virage = { name = "Idole du virage" },
	},
	Trails = {
		Classic = { name = "Classique", colors = seq(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 200, 255)) },
		Azur = { name = "Azur", colors = seq(Color3.fromRGB(40, 125, 255), Color3.fromRGB(120, 200, 255)) },
		Braise = { name = "Braise", colors = seq(Color3.fromRGB(255, 80, 30), Color3.fromRGB(255, 200, 60)) },
		Emeraude = { name = "Émeraude", colors = seq(Color3.fromRGB(40, 220, 120), Color3.fromRGB(180, 255, 200)) },
		Neon = { name = "Néon", colors = seq(Color3.fromRGB(190, 60, 255), Color3.fromRGB(60, 240, 255)) },
		Or = { name = "Or", colors = seq(Color3.fromRGB(255, 200, 40), Color3.fromRGB(255, 255, 200)) },
		ArcEnCiel = {
			name = "Arc-en-ciel",
			colors = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 70, 70)),
				ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 210, 60)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(70, 230, 110)),
				ColorSequenceKeypoint.new(0.75, Color3.fromRGB(70, 150, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 90, 255)),
			}),
		},
		Aurore = { name = "Aurore", colors = seq(Color3.fromRGB(80, 255, 190), Color3.fromRGB(130, 110, 255)) },
		Lave = { name = "Lave", colors = seq(Color3.fromRGB(255, 50, 10), Color3.fromRGB(70, 10, 10)) },
		Givre = { name = "Givre", colors = seq(Color3.fromRGB(235, 250, 255), Color3.fromRGB(90, 190, 255)) },
		Legende = { name = "Légende", colors = seq(Color3.fromRGB(255, 60, 60), Color3.fromRGB(255, 230, 120)) },
	},
	Nameplates = {
		White = { name = "Blanc", color = Color3.fromRGB(255, 255, 255) },
		Sky = { name = "Bleu ciel", color = Color3.fromRGB(130, 200, 255) },
		Mint = { name = "Menthe", color = Color3.fromRGB(120, 240, 180) },
		Orange = { name = "Orange", color = Color3.fromRGB(255, 160, 70) },
		Violet = { name = "Violet", color = Color3.fromRGB(200, 140, 255) },
		Gold = { name = "Or", color = Color3.fromRGB(255, 210, 80) },
		Ambre = { name = "Ambre", color = Color3.fromRGB(255, 185, 90) },
		Rubis = { name = "Rubis", color = Color3.fromRGB(255, 90, 110) },
		Diamond = { name = "Diamant", color = Color3.fromRGB(150, 230, 255) },
	},
	Celebrations = {
		Glissade = { name = "Glissade" },
		Salto = { name = "Salto" },
		Plongeon = { name = "Plongeon" },
		Etoile = { name = "Étoile" },
		Poings = { name = "Poings levés" },
		Avion = { name = "L'avion" },
		Robot = { name = "Le robot" },
		Danse = { name = "La danse" },
		Couronne = { name = "La couronne" },
	},
}

-- Ce que chaque catégorie équipe dans le profil
ProgressionDefinitions.EquipSlots = { Titles = "Title", Trails = "Trail", Nameplates = "Nameplate" }

ProgressionDefinitions.CategoryNames = {
	Titles = "Titres",
	Trails = "Traînées de ballon",
	Nameplates = "Couleurs de nom",
	Celebrations = "Célébrations",
}

-- Titre saisonnier : identifiant "S<saison>_<groupe>"
function ProgressionDefinitions.seasonTitleId(season, group)
	return string.format("S%d_%s", season, group)
end

-- Nom affichable d'un objet (gère les titres saisonniers dynamiques)
function ProgressionDefinitions.describe(category, itemId)
	local entry = ProgressionDefinitions.Catalog[category] and ProgressionDefinitions.Catalog[category][itemId]
	if entry then
		return entry.name
	end
	if category == "Titles" and typeof(itemId) == "string" then
		local season, group = string.match(itemId, "^S(%d+)_(.+)$")
		if season then
			return string.format("%s · Saison %s", group, season)
		end
	end
	return nil
end

function ProgressionDefinitions.isValidItem(category, itemId)
	return ProgressionDefinitions.describe(category, itemId) ~= nil
end

---------------------------------------------------------------- Récompenses de niveau

-- Objets débloqués à certains niveaux
local MILESTONES = {
	[2] = { { "Nameplates", "Sky" } },
	[3] = { { "Titles", "Espoir" } },
	[5] = { { "Celebrations", "Salto" }, { "Trails", "Azur" } },
	[8] = { { "Titles", "Titulaire" } },
	[10] = { { "Nameplates", "Mint" } },
	[12] = { { "Trails", "Braise" } },
	[15] = { { "Titles", "Capitaine" } },
	[18] = { { "Celebrations", "Plongeon" } },
	[20] = { { "Trails", "Emeraude" }, { "Titles", "Buteur" } },
	[25] = { { "Nameplates", "Orange" } },
	[30] = { { "Titles", "Maestro" } },
	[35] = { { "Celebrations", "Etoile" } },
	[40] = { { "Trails", "Neon" }, { "Titles", "Muraille" } },
	[45] = { { "Nameplates", "Violet" } },
	[50] = { { "Titles", "Phenomene" }, { "Trails", "Or" } },
	[60] = { { "Titles", "LegendeClub" } },
	[70] = { { "Nameplates", "Gold" }, { "Trails", "ArcEnCiel" } },
	[80] = { { "Titles", "Icone" } },
	[90] = { { "Nameplates", "Diamond" }, { "Titles", "Immortel" } },
	[100] = { { "Titles", "BallonOr" }, { "Trails", "Legende" } },
}

function ProgressionDefinitions.getLevelReward(level)
	local credits = 50
	if level % 10 == 0 then
		credits += 200
	end
	if level == 100 then
		credits += 1000
	end
	return { credits = credits, items = MILESTONES[level] or {} }
end

-- Liste des paliers (pour l'affichage de la "route des niveaux")
function ProgressionDefinitions.getMilestoneLevels()
	local levels = {}
	for level in MILESTONES do
		table.insert(levels, level)
	end
	table.sort(levels)
	return levels
end

---------------------------------------------------------------- Inventaire (opérations sur un profil)

function ProgressionDefinitions.owns(data, category, itemId)
	local inventory = data.Inventory and data.Inventory[category]
	return inventory ~= nil and inventory[itemId] == true
end

function ProgressionDefinitions.addItem(data, category, itemId)
	data.Inventory = data.Inventory or {}
	data.Inventory[category] = data.Inventory[category] or {}
	if data.Inventory[category][itemId] then
		return false
	end
	data.Inventory[category][itemId] = true
	return true
end

--[[
	Donne toutes les récompenses des niveaux pas encore récompensés (idempotent).
	Renvoie la liste des récompenses obtenues (textes affichables).
]]
function ProgressionDefinitions.grantLevelRewards(data)
	local granted = {}
	local from = (data.RewardedLevel or 1) + 1
	for level = from, data.Level do
		local reward = ProgressionDefinitions.getLevelReward(level)
		data.Credits = (data.Credits or 0) + reward.credits
		for _, item in reward.items do
			if ProgressionDefinitions.addItem(data, item[1], item[2]) then
				table.insert(
					granted,
					string.format(
						"%s : %s",
						ProgressionDefinitions.CategoryNames[item[1]],
						ProgressionDefinitions.describe(item[1], item[2])
					)
				)
			end
		end
	end
	if data.Level > (data.RewardedLevel or 1) then
		data.RewardedLevel = data.Level
	end
	return granted
end

return ProgressionDefinitions
