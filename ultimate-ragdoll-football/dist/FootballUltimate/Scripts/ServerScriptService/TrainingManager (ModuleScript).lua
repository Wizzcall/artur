--[[
	TrainingManager (ModuleScript) — ServerScriptService/TrainingManager
	Les réglages des deux entraînements, demandés par le panneau TrainingUI (TrainingAction) :
	  face au but : nombre de défenseurs, niveau
	  parcours    : poser / annuler / effacer des obstacles, parcours tout prêts, gardien oui ou non
	Le serveur choisit lui-même où l'obstacle se pose (devant le joueur, dans le terrain) et compte les réussites :
	le client n'envoie que des identifiants, vérifiés dans TrainingDefinitions.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Modules.Config)
local TrainingDefinitions = require(ReplicatedStorage.Modules.TrainingDefinitions)

local TrainingManager = {}

local STEP = 0.04
local ORANGE, WHITE = Color3.fromRGB(255, 120, 30), Color3.fromRGB(245, 245, 245)
local BLUE, DARK = Color3.fromRGB(40, 90, 200), Color3.fromRGB(34, 38, 50)
local GREEN, GOLD = Color3.fromRGB(80, 230, 130), Color3.fromRGB(255, 206, 70)

local deps -- { Security, BallManager, BotManager, TeamManager }
local matchState
local folder
local session = nil -- { kit, defenders, level, keeper, obstacles = { { id, model, cframe, goal, lit, readyAt } }, hits }

---------------------------------------------------------------- Construction des obstacles

local function part(model, size, offset, color, material, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	for key, value in props or {} do
		p[key] = value
	end
	p.CFrame = model.base * offset
	p.Parent = model.instance
	return p
end

local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)

local function dummy(model, x)
	local cylinder = { Shape = Enum.PartType.Cylinder }
	part(model, Vector3.new(0.4, 2.6, 2.6), CFrame.new(x, 0.2, 0) * UPRIGHT, DARK, nil, cylinder)
	part(model, Vector3.new(0.5, 2.6, 0.5), CFrame.new(x, 1.5, 0), DARK, Enum.Material.Metal)
	part(model, Vector3.new(2.1, 2.5, 0.8), CFrame.new(x, 3.9, 0), BLUE)
	part(model, Vector3.new(2.14, 0.4, 0.84), CFrame.new(x, 4.3, 0), WHITE)
	part(model, Vector3.new(1.3, 1.3, 1.3), CFrame.new(x, 5.8, 0), BLUE, nil, { Shape = Enum.PartType.Ball })
end

local BUILD = {
	Cone = function(model)
		part(model, Vector3.new(1.8, 0.2, 1.8), CFrame.new(0, 0.1, 0), ORANGE)
		for index, width in { 1.2, 0.85, 0.5 } do
			local size = Vector3.new(0.6, width, width)
			local color = index == 2 and WHITE or ORANGE
			part(
				model,
				size,
				CFrame.new(0, index * 0.6 - 0.1, 0) * UPRIGHT,
				color,
				nil,
				{ Shape = Enum.PartType.Cylinder }
			)
		end
	end,
	Pole = function(model)
		part(model, Vector3.new(0.3, 1.6, 1.6), CFrame.new(0, 0.15, 0) * UPRIGHT, DARK, nil, {
			Shape = Enum.PartType.Cylinder,
		})
		for index = 0, 4 do
			part(
				model,
				Vector3.new(0.4, 1.2, 0.4),
				CFrame.new(0, 0.8 + index * 1.2, 0),
				index % 2 == 0 and ORANGE or WHITE
			)
		end
	end,
	Dummy = function(model)
		dummy(model, 0)
	end,
	Wall = function(model)
		for index = -1.5, 1.5 do
			dummy(model, index * 2.4)
		end
	end,
	Hurdle = function(model)
		for side = -1, 1, 2 do
			part(model, Vector3.new(0.4, 1.8, 0.4), CFrame.new(side * 4, 0.9, 0), WHITE)
			part(model, Vector3.new(0.5, 0.3, 2), CFrame.new(side * 4, 0.15, 0), DARK)
		end
		for index = -2, 2 do
			part(
				model,
				Vector3.new(1.6, 0.45, 0.35),
				CFrame.new(index * 1.6, 1.6, 0),
				index % 2 == 0 and ORANGE or WHITE
			)
		end
	end,
	Ramp = function(model)
		local slope = CFrame.new(0, 0.95, 0) * CFrame.Angles(math.rad(20), 0, 0)
		part(model, Vector3.new(8, 0.4, 7), slope, BLUE)
		for side = -1, 1, 2 do
			part(model, Vector3.new(0.4, 0.6, 7), slope * CFrame.new(side * 3.9, 0.1, 0), WHITE)
		end
	end,
	Gate = function(model)
		local goal = TrainingDefinitions.Obstacles.Gate.goal
		for side = -1, 1, 2 do
			model.light(
				part(
					model,
					Vector3.new(0.5, 3.6, 0.5),
					CFrame.new(side * goal.width / 2, 1.8, 0),
					GREEN,
					Enum.Material.Neon
				)
			)
			part(model, Vector3.new(1.6, 0.3, 1.6), CFrame.new(side * goal.width / 2, 0.15, 0), DARK)
		end
	end,
	Ring = function(model)
		local goal = TrainingDefinitions.Obstacles.Ring.goal
		local radius, count = goal.width / 2 + 0.3, 16
		for index = 1, count do
			local turn = CFrame.new(0, goal.y, 0) * CFrame.Angles(0, 0, index / count * math.pi * 2)
			local size = Vector3.new(0.5, 2 * radius * math.tan(math.pi / count) + 0.1, 0.5)
			model.light(part(model, size, turn * CFrame.new(radius, 0, 0), GREEN, Enum.Material.Neon))
		end
		local height = goal.y - radius
		part(model, Vector3.new(0.6, height, 0.6), CFrame.new(0, height / 2, 0), DARK, Enum.Material.Metal)
		part(model, Vector3.new(3, 0.3, 3), CFrame.new(0, 0.15, 0), DARK)
	end,
	Target = function(model)
		local goal = TrainingDefinitions.Obstacles.Target.goal
		for index, color in { ORANGE, WHITE, ORANGE, WHITE } do
			local width = goal.width * (1 - (index - 1) * 0.25)
			local face = CFrame.new(0, goal.y, 0) * CFrame.Angles(0, math.pi / 2, 0)
			local disc = part(model, Vector3.new(0.3 + index * 0.06, width, width), face, color, nil, {
				Shape = Enum.PartType.Cylinder,
			})
			if index % 2 == 1 then
				model.light(disc)
			end
		end
		part(model, Vector3.new(0.5, 1.4, 0.5), CFrame.new(0, 0.7, 0), DARK, Enum.Material.Metal)
	end,
}

local function attackedGoalX()
	return Config.Field.Center.X + Config.Teams.Home.AttackDirection * Config.Field.Length / 2
end

local function publish()
	matchState:SetAttribute("TrainingDefenders", session and session.defenders or 0)
	matchState:SetAttribute("TrainingLevel", session and session.level or 2)
	matchState:SetAttribute("TrainingKeeper", session ~= nil and session.keeper)
	matchState:SetAttribute("TrainingObstacles", session and #session.obstacles or 0)
	matchState:SetAttribute("TrainingHits", session and session.hits or 0)
	matchState:SetAttribute("TrainingKit", session and session.kit or "")
end

local function add(id, base)
	local instance = Instance.new("Model")
	instance.Name = id
	local lights = {}
	local model = {
		instance = instance,
		base = base,
		light = function(p)
			table.insert(lights, { part = p, color = p.Color })
		end,
	}
	BUILD[id](model)
	instance.Parent = folder
	table.insert(session.obstacles, {
		id = id,
		model = instance,
		cframe = base,
		goal = TrainingDefinitions.Obstacles[id].goal,
		lights = lights,
		readyAt = 0,
	})
end

local function clear()
	for _, obstacle in session.obstacles do
		obstacle.model:Destroy()
	end
	table.clear(session.obstacles)
	session.hits = 0
end

local function applySquad()
	deps.BotManager.setSkill(0.45, TrainingDefinitions.Levels[session.level].skill)
	-- Le gardien compte dans l'effectif adverse ; sans gardien, personne en face
	deps.BotManager.setSquadSizes({ Home = 1, Away = session.keeper and 1 + session.defenders or 0 })
end

---------------------------------------------------------------- Demandes du joueur

local actions = {}

local function isIndex(value, low, high)
	return typeof(value) == "number" and value == value and value % 1 == 0 and value >= low and value <= high
end

function actions.Defenders(_, count)
	if session.kit ~= "Goal" or not isIndex(count, 0, TrainingDefinitions.MaxDefenders) then
		return false
	end
	session.defenders = count
	applySquad()
	return true
end

function actions.Level(_, level)
	if not isIndex(level, 1, #TrainingDefinitions.Levels) then
		return false
	end
	session.level = level
	applySquad()
	return true
end

function actions.Keeper(_, wanted)
	if session.kit ~= "Course" or typeof(wanted) ~= "boolean" then
		return false
	end
	session.keeper = wanted
	applySquad()
	return true
end

function actions.Place(player, id)
	if session.kit ~= "Course" or typeof(id) ~= "string" or not TrainingDefinitions.Obstacles[id] then
		return false
	end
	local _, _, root = deps.Security.getAliveCharacter(player)
	if not root or #session.obstacles >= TrainingDefinitions.MaxObstacles then
		return true -- demande normale, simplement refusée
	end
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	look = look.Magnitude > 0.05 and look.Unit or Vector3.xAxis
	local f = Config.Field
	local spot = root.Position + look * TrainingDefinitions.PlaceDistance
	local position = Vector3.new(
		math.clamp(spot.X, f.Center.X - f.Length / 2 + 2, f.Center.X + f.Length / 2 - 2),
		f.Center.Y,
		math.clamp(spot.Z, f.Center.Z - f.Width / 2 + 2, f.Center.Z + f.Width / 2 - 2)
	)
	for _, obstacle in session.obstacles do
		if (obstacle.cframe.Position - position).Magnitude < TrainingDefinitions.MinGap then
			return true
		end
	end
	add(id, CFrame.lookAt(position, position + look))
	return true
end

function actions.Undo()
	local last = table.remove(session.obstacles)
	if last then
		last.model:Destroy()
	end
	return true
end

function actions.Clear()
	clear()
	return true
end

function actions.Preset(_, id)
	local preset = typeof(id) == "string" and TrainingDefinitions.Presets[id]
	if session.kit ~= "Course" or not preset then
		return false
	end
	clear()
	local f = Config.Field
	local direction = Config.Teams.Home.AttackDirection
	for _, item in preset.list do
		local position = Vector3.new(attackedGoalX() - direction * item[2], f.Center.Y, f.Center.Z + item[3])
		local facing = CFrame.lookAt(position, position + Vector3.new(direction, 0, 0))
		add(item[1], facing * CFrame.Angles(0, math.rad(item[4] or 0), 0))
	end
	return true
end

-- Appelé par ActionManager (TrainingAction). Renvoie false si la demande est invalide.
function TrainingManager.request(player, action, value)
	local handler = typeof(action) == "string" and actions[action]
	if not handler then
		return false
	end
	if not session or not deps.TeamManager.getTeamKey(player) then
		return true -- arrivée trop tard : l'entraînement est fini
	end
	local ok = handler(player, value)
	publish()
	return ok
end

---------------------------------------------------------------- Portes, anneaux et cibles

local function flash(obstacle)
	for _, light in obstacle.lights do
		light.part.Color = GOLD
	end
	task.delay(0.9, function()
		for _, light in obstacle.lights do
			light.part.Color = light.color
		end
	end)
end

local function watchBall(current)
	local previous = nil
	local radius = Config.Ball.Diameter / 2
	while session == current do
		local ball = deps.BallManager.getBall()
		local position = ball and not ball.Anchored and ball.Position or nil
		-- Un grand saut est un replacement du ballon, pas une trajectoire
		if position and previous and (position - previous).Magnitude < 30 then
			local now = os.clock()
			for _, obstacle in current.obstacles do
				if obstacle.goal and now >= obstacle.readyAt then
					local a = obstacle.cframe:PointToObjectSpace(previous)
					local b = obstacle.cframe:PointToObjectSpace(position)
					if TrainingDefinitions.crosses(obstacle.goal, a, b, radius) then
						obstacle.readyAt = now + 1.5
						current.hits += 1
						flash(obstacle)
						publish()
					end
				end
			end
		end
		previous = position
		task.wait(STEP)
	end
end

---------------------------------------------------------------- Session (MatchManager)

function TrainingManager.begin(mode)
	TrainingManager.finish()
	if not mode.training then
		return
	end
	session = {
		kit = mode.training,
		defenders = 0,
		level = 2,
		keeper = mode.training == "Goal",
		obstacles = {},
		hits = 0,
	}
	applySquad()
	if session.kit == "Course" then
		actions.Preset(nil, "Slalom")
	end
	publish()
	task.spawn(watchBall, session)
end

function TrainingManager.finish()
	if not session then
		return
	end
	clear()
	session = nil
	deps.BotManager.setSquadSizes(nil)
	publish()
end

-- Où remettre le ballon après un but : devant la surface, au point de départ d'une action
function TrainingManager.ballSpot()
	local f = Config.Field
	local x = attackedGoalX() - Config.Teams.Home.AttackDirection * 62
	return Vector3.new(x, f.Center.Y + Config.Ball.Diameter / 2 + 0.3, f.Center.Z)
end

function TrainingManager.init(dependencies)
	deps = dependencies
	matchState = ReplicatedStorage:WaitForChild("MatchState")
	folder = Instance.new("Folder")
	folder.Name = "URF_Training"
	folder.Parent = workspace
	publish()
end

return TrainingManager
