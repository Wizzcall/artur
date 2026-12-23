--[[
	TrainingDefinitions (ModuleScript) — ReplicatedStorage/Modules/TrainingDefinitions
	Les deux entraînements (champ "training" de ModeDefinitions) :
	  "Goal"   face au but : un gardien, 0 à MaxDefenders défenseurs, niveau au choix
	  "Course" parcours : obstacles posés un par un devant soi, ou parcours tout prêts, gardien facultatif
	Le serveur (TrainingManager) construit tout ; le client n'envoie que des identifiants de cette liste.

	Repère des parcours : x = distance au but attaqué (studs), z = écart au centre, r = rotation (degrés).
]]

local TrainingDefinitions = {}

TrainingDefinitions.MaxDefenders = 4
TrainingDefinitions.MaxObstacles = 40
TrainingDefinitions.PlaceDistance = 9 -- devant le joueur
TrainingDefinitions.MinGap = 2.5 -- entre deux obstacles

TrainingDefinitions.Levels = {
	{ name = "Facile", skill = 0.2 },
	{ name = "Normal", skill = 0.5 },
	{ name = "Difficile", skill = 0.85 },
}

-- goal = l'obstacle compte un point quand le ballon passe dedans (Gate, Ring) ou le touche (Target)
TrainingDefinitions.Obstacles = {
	Cone = { name = "Plot", order = 1 },
	Pole = { name = "Piquet", order = 2 },
	Dummy = { name = "Mannequin", order = 3 },
	Wall = { name = "Mur de 4", order = 4 },
	Hurdle = { name = "Haie", order = 5 },
	Ramp = { name = "Tremplin", order = 6 },
	Gate = { name = "Porte", order = 7, goal = { width = 7, height = 4 } },
	Ring = { name = "Anneau", order = 8, goal = { width = 7, height = 7, y = 8 } },
	Target = { name = "Cible", order = 9, goal = { width = 6, height = 6, y = 4, solid = true } },
}

local function order(catalog)
	local ids = {}
	for id in catalog do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		return catalog[a].order < catalog[b].order
	end)
	return ids
end

local slalom = {}
for index = 0, 8 do
	table.insert(slalom, { "Pole", 92 - index * 7, index % 2 == 0 and 1.5 or -1.5 })
end
table.insert(slalom, { "Gate", 28, 0 })

local passing = {}
for index = 0, 5 do
	table.insert(passing, { "Gate", 95 - index * 13, index % 2 == 0 and -20 or 20, index % 2 == 0 and 30 or -30 })
	table.insert(passing, { "Dummy", 88 - index * 13, 0 })
end

TrainingDefinitions.Presets = {
	Slalom = { name = "Slalom", order = 1, list = slalom },
	FreeKick = {
		name = "Coup franc",
		order = 2,
		list = {
			{ "Wall", 30, 0 },
			{ "Cone", 50, 0 },
			{ "Target", 1.2, -9 },
			{ "Target", 1.2, 9 },
		},
	},
	Passing = { name = "Passes", order = 3, list = passing },
	Full = {
		name = "Grand parcours",
		order = 4,
		list = {
			{ "Cone", 100, -6 },
			{ "Cone", 93, 6 },
			{ "Cone", 86, -6 },
			{ "Cone", 79, 6 },
			{ "Hurdle", 72, 0 },
			{ "Gate", 65, 0 },
			{ "Dummy", 57, -5 },
			{ "Dummy", 57, 5 },
			{ "Dummy", 51, 0 },
			{ "Ramp", 42, -12 },
			{ "Ring", 30, -12 },
			{ "Wall", 26, 8 },
			{ "Target", 1.2, 9 },
		},
	},
}

TrainingDefinitions.ObstacleOrder = order(TrainingDefinitions.Obstacles)
TrainingDefinitions.PresetOrder = order(TrainingDefinitions.Presets)

--[[
	Le ballon est-il passé dans l'objectif entre deux positions ? a et b : positions dans le repère de l'obstacle
	(x = largeur, y = hauteur depuis le sol, z = profondeur), radius = rayon du ballon.
	Un objectif plein (cible) arrête le ballon : le contact suffit.
]]
function TrainingDefinitions.crosses(goal, a, b, radius)
	local reach = goal.solid and radius + 0.7 or 0
	if goal.solid then
		if math.abs(b.Z) > reach and (a.Z > 0) == (b.Z > 0) then
			return false
		end
	elseif (a.Z > 0) == (b.Z > 0) then
		return false
	end
	local span = b.Z - a.Z
	local t = math.abs(span) > 0.001 and math.clamp(-a.Z / span, 0, 1) or 1
	local x, y = a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t
	local bottom = (goal.y or goal.height / 2) - goal.height / 2
	return math.abs(x) <= goal.width / 2 and y >= bottom - 0.5 and y <= bottom + goal.height
end

return TrainingDefinitions
