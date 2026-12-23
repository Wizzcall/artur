--[[
	TeamIdentity (ModuleScript) — ReplicatedStorage/Modules/TeamIdentity
	Nom affiché d'un camp : la nation du match en cours (attributs HomeNation / AwayNation de MatchState,
	choisis par le serveur), sinon le nom par défaut de Config.Teams.
	Color reste la couleur FIXE du camp (bleu / rouge) : c'est aussi celle du contour des joueurs,
	donc l'interface et le terrain disent toujours la même chose, quels que soient les maillots.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent.Config)
local NationData = require(script.Parent.NationData)

local TeamIdentity = {}

function TeamIdentity.get(teamKey)
	local team = teamKey and Config.Teams[teamKey]
	if not team then
		return nil
	end
	local state = ReplicatedStorage:FindFirstChild("MatchState")
	local nation = NationData.ById[state and state:GetAttribute(teamKey .. "Nation") or ""]
	-- Club de pros créé par des joueurs : son nom remplace celui du modèle de maillot
	local custom = state and state:GetAttribute(teamKey .. "Name")
	return {
		Name = custom and NationData.upper(custom) or nation and NationData.upper(nation.name) or team.Name,
		Color = team.Color,
		AttackDirection = team.AttackDirection,
		NationId = nation and nation.id or nil,
	}
end

return TeamIdentity
