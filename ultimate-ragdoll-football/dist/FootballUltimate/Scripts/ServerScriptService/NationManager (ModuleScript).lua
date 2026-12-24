--[[
	NationManager (ModuleScript) — ServerScriptService/NationManager
	Matchs entre nations : au début de chaque match, chaque camp reçoit une nation.
	  - la nation la plus demandée par les joueurs du camp (réglage Nation du menu MON JOUEUR)
	  - jamais deux fois la même nation ; tenue extérieure si les maillots se ressemblent trop
	Résultat publié en attributs de ReplicatedStorage.MatchState (lus par TeamIdentity et AppearanceManager) :
	  HomeNation, AwayNation, HomeVariant, AwayVariant, OutfitsLocked (modes classés)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NationData = require(ReplicatedStorage.Modules.NationData)

local NationManager = {}

local deps -- { TeamManager, DataManager, AppearanceManager }
local rng = Random.new()
local override = nil

local function state()
	return ReplicatedStorage:FindFirstChild("MatchState")
end

local function votes(teamKey)
	local list = {}
	for _, player in deps.TeamManager.getPlayers(teamKey) do
		local data = deps.DataManager.getData(player)
		local nationId = data and data.Appearance and data.Appearance.Nation
		if nationId and nationId ~= "Auto" then
			table.insert(list, nationId)
		end
	end
	return list
end

local function publish(home, away, homeVariant, awayVariant, locked, names)
	local folder = state()
	folder:SetAttribute("HomeName", names and names.Home or nil)
	folder:SetAttribute("AwayName", names and names.Away or nil)
	folder:SetAttribute("HomeVariant", homeVariant)
	folder:SetAttribute("AwayVariant", awayVariant)
	folder:SetAttribute("OutfitsLocked", locked)
	folder:SetAttribute("HomeNation", home)
	folder:SetAttribute("AwayNation", away)
	deps.AppearanceManager.applyAll()
end

-- Équipes imposées pour le prochain match (carrière, clubs). names = { Home, Away } remplace les noms affichés.
-- Sans argument : retour au vote des joueurs.
function NationManager.setOverride(home, away, names)
	override = home and { home = home, away = away, names = names } or nil
end

function NationManager.beginMatch(mode)
	if override then
		local homeVariant, awayVariant = NationData.pickVariants(override.home, override.away)
		publish(override.home, override.away, homeVariant, awayVariant, true, override.names)
		return
	end
	local home, away = NationData.pickMatchNations(votes("Home"), votes("Away"), rng)
	local homeVariant, awayVariant = NationData.pickVariants(home, away)
	publish(home, away, homeVariant, awayVariant, mode.ranked == true)
end

-- Entraînement, Free Play, match interrompu : chacun porte sa propre tenue
function NationManager.clear()
	publish(nil, nil, nil, nil, false)
end

function NationManager.init(dependencies)
	deps = dependencies
end

return NationManager
