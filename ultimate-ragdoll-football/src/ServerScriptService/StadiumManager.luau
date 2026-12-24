--[[
	StadiumManager (ModuleScript) — ServerScriptService/StadiumManager
	Choisit et met en place le stade + la météo de chaque match :
	  - tirage parmi les stades autorisés par le mode (ModeDefinitions.stadiums), météo demandée par les joueurs (WeatherManager) ou tirée au sort
	  - construction (FieldBuilder + StadiumDecor), éclairage (LightingLooks), projecteurs allumés le soir / par mauvais temps
	  - éclairage dynamique : l'heure avance pendant le match sur les stades "dynamic"
	    (coucher de soleil au stade classique, lampadaires qui s'allument en urbain)
	  - effet de jeu de la météo sur le ballon (identique pour les deux équipes)
	  - Studio : changement forcé de stade / météo depuis le menu JOUER (bouton de test)
	Publie StadiumId, StadiumName, Weather, WeatherName dans ReplicatedStorage.MatchState.
]]

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LightingLooks = require(ReplicatedStorage.Modules.LightingLooks)
local StadiumDefinitions = require(ReplicatedStorage.Modules.StadiumDefinitions)

local StadiumManager = {}

local deps -- { FieldBuilder }
local ballManager = nil
local current = { stadiumId = "Classic", weatherId = "Clear", mode = nil }
local forced = { stadiumId = nil, weatherId = nil } -- Studio uniquement
local rng = Random.new()
local weatherSource = nil -- fonction : météo voulue par les joueurs, ou nil
local weatherAsked = false -- la météo en place a été demandée (et non tirée au sort)

local function ensure(parent, className)
	local existing = parent:FindFirstChildOfClass(className)
	if existing then
		return existing
	end
	local instance = Instance.new(className)
	instance.Parent = parent
	return instance
end

function StadiumManager.publish()
	local state = ReplicatedStorage:FindFirstChild("MatchState")
	if not state then
		return
	end
	local stadium = StadiumDefinitions.get(current.stadiumId)
	local weather = StadiumDefinitions.Weathers[current.weatherId]
	state:SetAttribute("StadiumId", current.stadiumId)
	state:SetAttribute("StadiumName", stadium.name)
	state:SetAttribute("Weather", current.weatherId)
	state:SetAttribute("WeatherName", weather.name)
end

local function updateLights()
	local on = LightingLooks.lampsOn(current.stadiumId, current.weatherId, Lighting.ClockTime)
	local power = LightingLooks.lampPower(current.weatherId)
	for _, lamp in CollectionService:GetTagged("URFLight") do
		if lamp:IsA("Light") then
			lamp.Enabled = on
			-- Force d'origine gardée sur la lampe : elle sert de base à chaque changement de météo
			local base = lamp:GetAttribute("Base") or lamp.Brightness
			lamp:SetAttribute("Base", base)
			lamp.Brightness = base * power
		end
	end
	for _, head in CollectionService:GetTagged("URFFloodlightHead") do
		if head:IsA("BasePart") then
			head.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
			head.Color = on and Color3.fromRGB(255, 250, 235) or Color3.fromRGB(150, 155, 165)
		end
	end
end

-- Lumière et couleurs du stade en place (réglées dans LightingLooks)
local function applyLighting(clock)
	for className, properties in LightingLooks.compute(current.stadiumId, current.weatherId, clock) do
		local target = className == "Lighting" and Lighting
			or ensure(className == "Clouds" and workspace.Terrain or Lighting, className)
		for property, value in properties do
			target[property] = value
		end
	end
	updateLights()
end

local function pick(list)
	return list[rng:NextInteger(1, #list)]
end

-- Stade + météo pour un mode (respecte les choix forcés dans Studio)
function StadiumManager.choose(mode)
	local pool = mode.stadiums or { "Classic" }
	local stadiumId = forced.stadiumId or pick(pool)
	local wanted = weatherSource and weatherSource()
	weatherAsked = wanted ~= nil
	local weatherId = forced.weatherId or wanted or StadiumDefinitions.rollWeather(rng)
	return stadiumId, weatherId
end

--[[
	Construit le stade du mode et renvoie les infos du terrain (FieldBuilder).
	stadiumId / weatherId optionnels : sinon tirés au sort.
]]
function StadiumManager.setup(mode, stadiumId, weatherId)
	if not stadiumId then
		stadiumId, weatherId = StadiumManager.choose(mode)
	end
	weatherId = weatherId or "Clear"
	current.stadiumId, current.weatherId, current.mode = stadiumId, weatherId, mode

	local field = deps.FieldBuilder.build(mode.field, stadiumId, weatherId)
	local stadium = StadiumDefinitions.get(stadiumId)
	local weather = StadiumDefinitions.Weathers[weatherId]
	applyLighting(stadium.clock or stadium.dynamic.start)
	if ballManager then
		ballManager.setGroundDragMultiplier(weather.drag or 1)
	end
	StadiumManager.publish()
	return field
end

-- Change la météo sans reconstruire le stade
function StadiumManager.setWeather(weatherId)
	local weather = StadiumDefinitions.Weathers[weatherId]
	if not weather or weatherId == current.weatherId then
		return
	end
	current.weatherId = weatherId
	local stadium = StadiumDefinitions.get(current.stadiumId)
	applyLighting(Lighting.ClockTime)
	deps.FieldBuilder.paintPitch(stadium, weather)
	if ballManager then
		ballManager.setGroundDragMultiplier(weather.drag or 1)
	end
	StadiumManager.publish()
end

function StadiumManager.setWeatherSource(source)
	weatherSource = source
end

-- Applique la météo voulue par les joueurs. reroll : quelqu'un vient de choisir « Hasard ».
function StadiumManager.applyWanted(reroll)
	if forced.weatherId then
		return
	end
	local wanted = weatherSource and weatherSource()
	if wanted then
		StadiumManager.setWeather(wanted)
	elseif reroll or weatherAsked then
		StadiumManager.setWeather(StadiumDefinitions.rollWeather(rng))
	end
	weatherAsked = wanted ~= nil
end

function StadiumManager.getCurrent()
	local stadium = StadiumDefinitions.get(current.stadiumId)
	return current.stadiumId, current.weatherId, stadium
end

-- Changer de météo (et de stade s'il y en a plusieurs) entre deux matchs ?
function StadiumManager.canRotate(mode)
	return forced.stadiumId == nil and mode.ruleset ~= "Free"
end

-- Studio : passe au stade / à la météo suivant(e) ; renvoie le nouvel identifiant
function StadiumManager.cycleDebug(kind)
	local order = kind == "Stadium" and StadiumDefinitions.Order or StadiumDefinitions.WeatherOrder
	local currentId = kind == "Stadium" and current.stadiumId or current.weatherId
	local index = table.find(order, currentId) or 0
	local nextId = order[(index % #order) + 1]
	if kind == "Stadium" then
		forced.stadiumId = nextId
	else
		forced.weatherId = nextId
	end
	return nextId
end

function StadiumManager.getForced()
	return forced.stadiumId, forced.weatherId
end

function StadiumManager.attachBall(manager)
	ballManager = manager
	local weather = StadiumDefinitions.Weathers[current.weatherId]
	manager.setGroundDragMultiplier(weather and weather.drag or 1)
end

function StadiumManager.init(dependencies)
	deps = dependencies

	-- Heure dynamique : progression du match → position du soleil
	task.spawn(function()
		while true do
			task.wait(2)
			local stadium = StadiumDefinitions.get(current.stadiumId)
			local state = ReplicatedStorage:FindFirstChild("MatchState")
			local mode = current.mode
			if stadium and stadium.dynamic and state and mode and mode.duration then
				local phase = state:GetAttribute("State")
				local progress = 0
				local inMatch = {
					Playing = true,
					Goal = true,
					Kickoff = true,
					Overtime = true,
					Foul = true,
					FreeKick = true,
					GoalKick = true,
					PenaltyKick = true,
				}
				if inMatch[phase] then
					progress = math.clamp(1 - (state:GetAttribute("TimeLeft") or mode.duration) / mode.duration, 0, 1)
				elseif phase == "FullTime" then
					progress = 1
				end
				local clock = stadium.dynamic.start + (stadium.dynamic.finish - stadium.dynamic.start) * progress
				if math.abs(Lighting.ClockTime - clock) > 0.01 then
					Lighting.ClockTime = clock
					updateLights()
				end
			end
		end
	end)
end

return StadiumManager
