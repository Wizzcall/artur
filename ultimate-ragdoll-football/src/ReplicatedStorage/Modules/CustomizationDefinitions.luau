--[[
	CustomizationDefinitions (ModuleScript) — ReplicatedStorage/Modules/CustomizationDefinitions
	Catalogue de personnalisation (étape 6), partagé serveur / client :
	  Maillot (motif + couleur secondaire), Short, Chaussettes, Chaussures, Cheveux (teinte),
	  Accessoires (3 max), Numéro (1-99), Nom au dos, Animations (emotes).
	price = 0 → possédé par défaut. Les autres s'achètent en pièces dans la BOUTIQUE.

	Nations et Tenues viennent de NationData :
	  Nation = le pays défendu (gratuit) ; en match, chaque camp porte la nation la plus demandée.
	  Tenue  = maillot de la nation, « Classique » (motifs ci-dessous), collection ou maillot légendaire.
	Règle de lisibilité : le contour des joueurs garde toujours la couleur de leur camp, et les modes
	classés imposent le maillot de la nation.
	Tout est 100 % cosmétique.
]]

local HairDefinitions = require(script.Parent.HairDefinitions)
local NationData = require(script.Parent.NationData)
local SkillDefinitions = require(script.Parent.SkillDefinitions)

local CustomizationDefinitions = {}

local rgb = Color3.fromRGB

CustomizationDefinitions.Categories = {
	{ id = "Nations", name = "Nations", slot = "Nation" },
	{ id = "Outfits", name = "Tenues", slot = "Outfit" },
	{ id = "Patterns", name = "Motifs de maillot", slot = "Pattern" },
	{ id = "Accents", name = "Couleurs secondaires", slot = "Accent" },
	{ id = "Shorts", name = "Shorts", slot = "Shorts" },
	{ id = "Socks", name = "Chaussettes", slot = "Socks" },
	{ id = "Shoes", name = "Chaussures", slot = "Shoes" },
	{ id = "Looks", name = "Looks complets", multiple = true }, -- lot de pièces, pas un emplacement
	{ id = "Skins", name = "Couleur de peau", slot = "Skin" },
	{ id = "Hairstyles", name = "Coiffures", slot = "Hairstyle" },
	{ id = "Beards", name = "Barbes", slot = "Beard" },
	{ id = "HairTints", name = "Teintes de cheveux", slot = "HairTint" },
	{ id = "Accessories", name = "Accessoires", slot = "Accessories", multiple = true }, -- plusieurs à la fois
	{ id = "Dribbles", name = "Dribbles", slot = "Dribbles", multiple = true }, -- un par emplacement
	{ id = "Emotes", name = "Animations", slot = "Emote" },
}
CustomizationDefinitions.CategoryById = {}
for _, category in CustomizationDefinitions.Categories do
	CustomizationDefinitions.CategoryById[category.id] = category
end

CustomizationDefinitions.MaxAccessories = 3

CustomizationDefinitions.Items = {
	Patterns = {
		Plain = { name = "Uni", price = 0 },
		Collar = { name = "Col contrasté", price = 300 },
		Stripes = { name = "Rayures", price = 400 },
		Hoops = { name = "Cerceaux", price = 400 },
		Halves = { name = "Moitiés", price = 450 },
		Sash = { name = "Écharpe", price = 500 },
		Pinstripes = { name = "Fines rayures", price = 500 },
		Gradient = { name = "Dégradé", price = 600 },
	},
	Accents = {
		White = { name = "Blanc", price = 0, color = rgb(245, 245, 245) },
		Black = { name = "Noir", price = 0, color = rgb(25, 25, 30) },
		Navy = { name = "Marine", price = 150, color = rgb(25, 40, 95) },
		Sky = { name = "Ciel", price = 150, color = rgb(120, 195, 255) },
		Orange = { name = "Orange", price = 150, color = rgb(255, 140, 40) },
		Lime = { name = "Citron vert", price = 200, color = rgb(170, 240, 60) },
		Pink = { name = "Rose", price = 200, color = rgb(255, 110, 180) },
		Purple = { name = "Violet", price = 200, color = rgb(140, 80, 220) },
		Silver = { name = "Argent", price = 250, color = rgb(190, 198, 210) },
		Gold = { name = "Or", price = 350, color = rgb(240, 190, 50) },
	},
	Shorts = {
		Team = { name = "Assorti à la tenue", price = 0, order = 1 },
		White = { name = "Blanc", price = 0, color = rgb(240, 240, 240) },
		Black = { name = "Noir", price = 100, color = rgb(25, 25, 30) },
		Accent = { name = "Couleur secondaire", price = 150 },
	},
	Socks = {
		Kit = { name = "Assorties à la tenue", price = 0, order = 1 },
		White = { name = "Blanc", price = 0, color = rgb(240, 240, 240) },
		Black = { name = "Noir", price = 0, color = rgb(25, 25, 30) },
		Red = { name = "Rouge", price = 0, color = rgb(210, 30, 40) },
		Blue = { name = "Bleu", price = 0, color = rgb(30, 90, 210) },
		Green = { name = "Vert", price = 0, color = rgb(0, 140, 75) },
		Yellow = { name = "Jaune", price = 0, color = rgb(252, 209, 22) },
		Orange = { name = "Orange", price = 100, color = rgb(255, 130, 30) },
		Sky = { name = "Ciel", price = 100, color = rgb(120, 195, 255) },
		Purple = { name = "Violet", price = 100, color = rgb(140, 80, 220) },
		Pink = { name = "Rose fluo", price = 150, color = rgb(255, 80, 170) },
		Lime = { name = "Citron vert", price = 150, color = rgb(170, 255, 60) },
		Gold = { name = "Or", price = 300, color = rgb(236, 190, 82) },
	},
	Shoes = {
		Black = { name = "Noires", price = 0, color = rgb(20, 20, 24) },
		White = { name = "Blanches", price = 150, color = rgb(245, 245, 245) },
		Fire = { name = "Feu", price = 300, color = rgb(255, 80, 30) },
		Pink = { name = "Rose fluo", price = 300, color = rgb(255, 80, 170) },
		Neon = { name = "Néon", price = 400, color = rgb(190, 255, 60), material = Enum.Material.Neon },
		Chrome = { name = "Chrome", price = 500, color = rgb(200, 205, 215), reflectance = 0.45 },
		Gold = { name = "Or", price = 700, color = rgb(240, 190, 50), reflectance = 0.3 },
	},
	-- Gratuit : « Mon avatar » reprend la couleur de peau de l'avatar Roblox
	Skins = {
		Avatar = { name = "Mon avatar", price = 0, order = 1 },
		Clair = { name = "Très clair", price = 0, order = 2, color = rgb(244, 204, 172) },
		Beige = { name = "Clair", price = 0, order = 3, color = rgb(224, 172, 132) },
		Mat = { name = "Mat", price = 0, order = 4, color = rgb(198, 134, 92) },
		Brun = { name = "Brun", price = 0, order = 5, color = rgb(141, 85, 52) },
		Fonce = { name = "Foncé", price = 0, order = 6, color = rgb(92, 58, 40) },
	},
	HairTints = {
		None = { name = "Naturelle", price = 0 },
		Black = { name = "Noir", price = 150, color = rgb(30, 25, 25) },
		Blond = { name = "Blond", price = 150, color = rgb(250, 215, 130) },
		Red = { name = "Roux", price = 150, color = rgb(200, 80, 40) },
		Blue = { name = "Bleu", price = 250, color = rgb(60, 130, 255) },
		Pink = { name = "Rose", price = 250, color = rgb(255, 120, 190) },
		Green = { name = "Vert", price = 250, color = rgb(80, 220, 120) },
		Silver = { name = "Argent", price = 250, color = rgb(215, 220, 230) },
	},
	Accessories = {
		Headband = { name = "Bandeau", price = 250 },
		Wristbands = { name = "Poignets", price = 250 },
		NeckWarmer = { name = "Tour de cou", price = 300 },
		Gloves = { name = "Gants de gardien", price = 350 },
		Captain = { name = "Brassard de capitaine", price = 400 },
		Glasses = { name = "Lunettes de sport", price = 450 },
	},
	-- key = nom de l'emote dans le script "Animate" standard de Roblox (aucun asset à importer)
	Emotes = {
		Wave = { name = "Salut", price = 0, key = "wave" },
		Point = { name = "Montrer du doigt", price = 300, key = "point" },
		Cheer = { name = "Encourager", price = 400, key = "cheer" },
		Laugh = { name = "Rire", price = 400, key = "laugh" },
		Dance1 = { name = "Danse 1", price = 600, key = "dance" },
		Dance2 = { name = "Danse 2", price = 700, key = "dance2" },
		Dance3 = { name = "Danse 3", price = 800, key = "dance3" },
	},
}

-- Nations : toutes gratuites. "Auto" ne vote pas et laisse le jeu choisir.
CustomizationDefinitions.Items.Nations = { Auto = { name = "Automatique", price = 0, order = 1 } }
for _, nation in NationData.Nations do
	CustomizationDefinitions.Items.Nations[nation.id] =
		{ name = nation.name, price = 0, color = NationData.toColor3(nation.home.shirt), flag = nation.id }
end

for index, city in NationData.Cities do
	CustomizationDefinitions.Items.Nations[city.id] = {
		name = city.name,
		price = 0,
		order = 1 + index,
		color = NationData.toColor3(city.home.shirt),
		flag = city.id,
	}
end

CustomizationDefinitions.Items.Dribbles = SkillDefinitions.Moves
CustomizationDefinitions.Items.Looks = HairDefinitions.Looks
CustomizationDefinitions.Items.Hairstyles = HairDefinitions.Hairstyles
CustomizationDefinitions.Items.Beards = HairDefinitions.Beards

-- Tenues : maillot de la nation et « Classique » offerts, puis collections et maillots légendaires
CustomizationDefinitions.Items.Outfits = {
	Nation = { name = "Maillot de mon équipe", price = 0, order = 1 },
	Classic = { name = "Classique (motifs)", price = 0, order = 2 },
}
for index, club in NationData.Clubs do
	CustomizationDefinitions.Items.Outfits[club.id] = {
		name = club.name,
		price = club.price,
		order = 10 + index,
		color = NationData.toColor3(club.kit.trim),
		rarity = club.rarity,
		effect = club.effect,
		stops = club.stops,
	}
end
for index, nation in NationData.Nations do
	CustomizationDefinitions.Items.Outfits["LEG_" .. nation.id] = {
		name = nation.name .. " légendaire",
		price = NationData.LegendPrice,
		order = 100 + index,
		color = NationData.toColor3(nation.legend.trim),
		rarity = "Légendaire",
		flag = nation.id,
	}
end

CustomizationDefinitions.DefaultAppearance = {
	Nation = "Auto",
	Outfit = "Nation",
	Pattern = "Plain",
	Accent = "White",
	Shorts = "Team",
	Socks = "Kit",
	Shoes = "Black",
	HairTint = "None",
	Skin = "Avatar",
	Hairstyle = "Chauve",
	Beard = "None",
	Accessories = {},
	Dribbles = SkillDefinitions.DefaultDribbles,
	Emote = "Wave",
	Number = 10,
	ShowName = true,
}

function CustomizationDefinitions.getItem(category, itemId)
	local items = CustomizationDefinitions.Items[category]
	return items and items[itemId] or nil
end

-- Objets gratuits = possédés d'office
function CustomizationDefinitions.isFree(category, itemId)
	local item = CustomizationDefinitions.getItem(category, itemId)
	return item ~= nil and item.price == 0
end

-- Pièces payantes débloquées par un look : { { category, itemId }, ... }
function CustomizationDefinitions.getLookItems(lookId)
	local look = CustomizationDefinitions.getItem("Looks", lookId)
	local list = {}
	if not look then
		return list
	end
	for _, category in CustomizationDefinitions.Categories do
		local worn = category.slot and look.wear[category.slot]
		for _, itemId in typeof(worn) == "table" and worn or { worn } do
			if not CustomizationDefinitions.isFree(category.id, itemId) then
				table.insert(list, { category.id, itemId })
			end
		end
	end
	return list
end

-- Copie de la tenue avec un look porté (le reste de la tenue ne change pas)
function CustomizationDefinitions.wearLook(appearance, lookId)
	local copy = table.clone(appearance)
	for slot, value in HairDefinitions.Looks[lookId].wear do
		copy[slot] = typeof(value) == "table" and table.clone(value) or value
	end
	return copy
end

-- Identifiants d'une catégorie, dans l'ordre d'affichage : order, puis prix, puis nom
function CustomizationDefinitions.sortedIds(category, paidOnly)
	local items = CustomizationDefinitions.Items[category]
	local ids = {}
	for itemId, item in items do
		if not paidOnly or item.price > 0 then
			table.insert(ids, itemId)
		end
	end
	table.sort(ids, function(a, b)
		local x, y = items[a], items[b]
		local orderX, orderY = x.order or 1000, y.order or 1000
		if orderX ~= orderY then
			return orderX < orderY
		elseif x.price ~= y.price then
			return x.price < y.price
		end
		return x.name < y.name
	end)
	return ids
end

-- Tenue enregistrée avant une mise à jour du catalogue : les objets disparus ou manquants
-- reprennent leur valeur par défaut, sans toucher au reste.
function CustomizationDefinitions.migrateAppearance(appearance)
	local copy = typeof(appearance) == "table" and table.clone(appearance) or {}
	for key, default in CustomizationDefinitions.DefaultAppearance do
		if copy[key] == nil then
			copy[key] = typeof(default) == "table" and table.clone(default) or default
		end
	end
	for _, category in CustomizationDefinitions.Categories do
		if not category.multiple and not CustomizationDefinitions.getItem(category.id, copy[category.slot]) then
			copy[category.slot] = CustomizationDefinitions.DefaultAppearance[category.slot]
		end
	end
	return copy
end

---------------------------------------------------------------- Boutique

CustomizationDefinitions.FeaturedCount = 4
CustomizationDefinitions.FeaturedDiscount = 0.25

-- Collection vedette : change chaque semaine, -25 %, identique pour tous
function CustomizationDefinitions.getWeeklyOutfit(now)
	local week = math.floor(now / 604800)
	return NationData.Clubs[week % #NationData.Clubs + 1].id, week
end

-- Objets payants du tirage du jour, triés (ordre stable). Les tenues ont leur propre vedette hebdomadaire.
function CustomizationDefinitions.getShopPool()
	local pool = {}
	for _, category in CustomizationDefinitions.Categories do
		local ids = {}
		for itemId, item in CustomizationDefinitions.Items[category.id] do
			if item.price > 0 and category.id ~= "Outfits" then
				table.insert(ids, itemId)
			end
		end
		table.sort(ids)
		for _, itemId in ids do
			table.insert(pool, { category = category.id, itemId = itemId })
		end
	end
	return pool
end

-- Sélection du jour : identique sur tous les serveurs et clients (graine = numéro du jour UTC)
function CustomizationDefinitions.getFeatured(now)
	local day = math.floor(now / 86400)
	local pool = CustomizationDefinitions.getShopPool()
	local rng = Random.new(day)
	local featured = {}
	for _ = 1, math.min(CustomizationDefinitions.FeaturedCount, #pool) do
		local index = rng:NextInteger(1, #pool)
		table.insert(featured, table.remove(pool, index))
	end
	return featured, day
end

function CustomizationDefinitions.getPrice(category, itemId, now)
	local item = CustomizationDefinitions.getItem(category, itemId)
	if not item then
		return nil
	end
	if category == "Outfits" and CustomizationDefinitions.getWeeklyOutfit(now) == itemId then
		return math.floor(item.price * (1 - CustomizationDefinitions.FeaturedDiscount)), true
	end
	for _, entry in CustomizationDefinitions.getFeatured(now) do
		if entry.category == category and entry.itemId == itemId then
			return math.floor(item.price * (1 - CustomizationDefinitions.FeaturedDiscount)), true
		end
	end
	return item.price, false
end

---------------------------------------------------------------- Validation

--[[
	Vérifie une tenue envoyée par un client.
	owns(category, itemId) → bool (fourni par le serveur à partir du profil)
	Renvoie (true, tenue propre) ou (false, message).
]]
function CustomizationDefinitions.validateAppearance(appearance, owns)
	if typeof(appearance) ~= "table" then
		return false, "Tenue invalide"
	end
	local clean = {}
	for _, category in CustomizationDefinitions.Categories do
		if not category.multiple then
			local itemId = appearance[category.slot]
			if typeof(itemId) ~= "string" or not CustomizationDefinitions.getItem(category.id, itemId) then
				return false, "Objet inconnu : " .. category.name
			end
			if not owns(category.id, itemId) then
				return false, "Objet non possédé : " .. CustomizationDefinitions.getItem(category.id, itemId).name
			end
			clean[category.slot] = itemId
		end
	end

	local accessories = appearance.Accessories
	if typeof(accessories) ~= "table" or #accessories > CustomizationDefinitions.MaxAccessories then
		return false, string.format("%d accessoires maximum", CustomizationDefinitions.MaxAccessories)
	end
	clean.Accessories = {}
	local seen = {}
	for _, itemId in accessories do
		if typeof(itemId) ~= "string" or not CustomizationDefinitions.getItem("Accessories", itemId) then
			return false, "Accessoire inconnu"
		end
		if not owns("Accessories", itemId) then
			return false, "Accessoire non possédé"
		end
		if not seen[itemId] then
			seen[itemId] = true
			table.insert(clean.Accessories, itemId)
		end
	end

	-- Un dribble possédé par emplacement
	local dribbles = appearance.Dribbles
	if typeof(dribbles) ~= "table" then
		return false, "Dribbles invalides"
	end
	clean.Dribbles = {}
	for _, slot in SkillDefinitions.Slots do
		local id = dribbles[slot]
		local move = typeof(id) == "string" and SkillDefinitions.Moves[id]
		if not move or move.slot ~= slot then
			return false, "Dribble inconnu"
		end
		if not owns("Dribbles", id) then
			return false, "Dribble non possédé : " .. move.name
		end
		clean.Dribbles[slot] = id
	end

	local number = appearance.Number
	if typeof(number) ~= "number" or number ~= number or number % 1 ~= 0 or number < 1 or number > 99 then
		return false, "Numéro entre 1 et 99"
	end
	clean.Number = number
	clean.ShowName = appearance.ShowName == true
	return true, clean
end

---------------------------------------------------------------- Paramètres joueur

CustomizationDefinitions.DefaultSettings = {
	SfxVolume = 0.8,
	MusicVolume = 0.5,
	FieldOfView = 70,
	SprintToggle = false,
	ShowHelp = true,
	ShowNameplates = true,
	FirstPerson = false, -- vue du match : 1re ou 3e personne
	BallCamera = false, -- la caméra suit le ballon, ou reste libre
	EffectsQuality = 2, -- 1 bas (mobile modeste) · 2 moyen · 3 élevé : public, particules
}

CustomizationDefinitions.SettingRules = {
	SfxVolume = { kind = "number", min = 0, max = 1 },
	MusicVolume = { kind = "number", min = 0, max = 1 },
	FieldOfView = { kind = "number", min = 60, max = 90 },
	SprintToggle = { kind = "boolean" },
	ShowHelp = { kind = "boolean" },
	ShowNameplates = { kind = "boolean" },
	FirstPerson = { kind = "boolean" },
	BallCamera = { kind = "boolean" },
	EffectsQuality = { kind = "number", min = 1, max = 3 },
}

function CustomizationDefinitions.validateSettings(settings)
	if typeof(settings) ~= "table" then
		return false, "Paramètres invalides"
	end
	local clean = {}
	for key, rule in CustomizationDefinitions.SettingRules do
		local value = settings[key]
		if rule.kind == "boolean" then
			if typeof(value) ~= "boolean" then
				return false, "Paramètre invalide : " .. key
			end
		else
			if typeof(value) ~= "number" or value ~= value then
				return false, "Paramètre invalide : " .. key
			end
			value = math.clamp(value, rule.min, rule.max)
		end
		clean[key] = value
	end
	return true, clean
end

return CustomizationDefinitions
