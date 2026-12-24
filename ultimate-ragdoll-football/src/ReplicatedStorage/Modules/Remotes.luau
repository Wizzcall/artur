--[[
	Remotes (ModuleScript) — ReplicatedStorage/Modules/Remotes
	Côté serveur : crée ReplicatedStorage.RemoteEvents et ses RemoteEvents s'ils manquent.
	Côté client  : attend qu'ils existent.
	Liste volontairement courte : chaque RemoteEvent est une surface d'attaque.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = {
	"KickBall", -- client → serveur : (kind: "Shot" | "Pass", power: number 0-1, aim: Vector3, spin: number -1..1)
	"SetSprint", -- client → serveur : (wantsSprint: boolean)
	"BodyAction", -- client → serveur : (action: "Tackle" | "Dribble" | "Special" | "Dive" | "Ragdoll" | "Celebrate", aim: Vector3, extra: string?)
	"MatchNotify", -- serveur → clients : (eventName: string, payload: table)
	"ProfileRequest", -- client → serveur : () demande sa fiche
	"ProfileSync", -- serveur → client : (snapshot: table) fiche complète à jour
	"SaveBuild", -- client → serveur : (attributes: table, buildName: string)
	"QueueJoin", -- client → serveur : (modeId: string)
	"QueueLeave", -- client → serveur : ()
	"QueueStatus", -- serveur → client : (status: table)
	"TrainingAction", -- client → serveur : ("BallToMe") ou (réglage, valeur) — TrainingManager
	"LeaderboardRequest", -- client → serveur : (board: "MMR" | "Level" | "Goals", scope: "Global" | "Friends" | "Server")
	"LeaderboardData", -- serveur → client : (result: table)
	"EquipItem", -- client → serveur : (category: string, itemId: string)
	"EnterGame", -- client → serveur : () quitter le menu et entrer sur le terrain
	"LeaveGame", -- client → serveur : () retourner au menu (spectateur)
	"SaveAppearance", -- client → serveur : (appearance: table)
	"BuyItem", -- client → serveur : (category: string, itemId: string)
	"UseEnergy", -- client → serveur : () boire une énergie
	"SaveSettings", -- client → serveur : (settings: table)
	"SkipScene", -- client → serveur : () passer la scène en cours (SceneManager)
	"DebugEnvironment", -- client → serveur : ("Stadium" | "Weather") — accepté UNIQUEMENT dans Studio
	"ChooseWeather", -- client → serveur : (choice: string) météo du prochain match, ou "Random"
	"CompleteTutorial", -- client → serveur : (skipped: boolean)
	"RequestRole", -- client → serveur : ("Goalkeeper" | "Field")
	"BecomeReferee", -- client → serveur : () devenir l'arbitre (mode Arbitre, place libre)
	"CareerAction", -- client → serveur : (action: string, identifiant?, identifiant?) — CareerManager
	"ClubAction", -- client → serveur : (action: string, ...) — ClubManager
	"ClaimReward", -- client → serveur : ("Mission", numéro) ou ("Pass") — SeasonManager
	"RefereeCall", -- client → serveur : (foulType, offenderUserId, card, suggestionId?) — arbitre uniquement
}

local Remotes = {}

if RunService:IsServer() then
	local folder = ReplicatedStorage:FindFirstChild("RemoteEvents")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "RemoteEvents"
		folder.Parent = ReplicatedStorage
	end
	for _, name in NAMES do
		local remote = folder:FindFirstChild(name)
		if not remote then
			remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
		Remotes[name] = remote
	end

	-- Message à UN joueur. Sans effet pour un joueur ordinateur (table Lua, pas un Player).
	function Remotes.notify(player, eventName, payload)
		if typeof(player) == "Instance" and player.Parent then
			Remotes.MatchNotify:FireClient(player, eventName, payload or {})
		end
	end
else
	local folder = ReplicatedStorage:WaitForChild("RemoteEvents")
	for _, name in NAMES do
		Remotes[name] = folder:WaitForChild(name)
	end
end

return Remotes
