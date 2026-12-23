--[[
	MenuManager (ModuleScript) — ServerScriptService/MenuManager
	Entrée / sortie du terrain depuis le menu principal :

	  - Dans le menu, le joueur est SPECTATEUR : sans équipe, son personnage est garé hors du stade
	    (ancré, invisible pour le match) — il sert à l'aperçu de la tenue dans le menu PERSONNAGE.
	    Il n'est compté ni dans le match, ni dans les stats, ni dans le matchmaking.
	  - EnterGame : équipe attribuée par le serveur, apparition sur le terrain.
	  - LeaveGame : retour au menu (impossible sur un serveur de matchmaking : équipes figées).
	  - Serveurs de matchmaking : les joueurs arrivent pour jouer → entrée automatique.
	  - Réapparition automatique après une mort (chute hors du stade...).
	  - Paramètres du joueur (SaveSettings) revalidés et sauvegardés dans le profil.
	  - Tutoriel : marqué terminé une seule fois ; la récompense n'est donnée que s'il n'a pas été passé.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Modules.Config)
local CustomizationDefinitions = require(ReplicatedStorage.Modules.CustomizationDefinitions)

local MenuManager = {}

local RESPAWN_DELAY = 3

local deps -- { Remotes, Security, TeamManager, DataManager, ModeManager }

local function lockerCFrame(player)
	-- Chaque joueur garé à un endroit différent, sous le stade
	local center = Config.Field.Center
	return CFrame.new(center.X + (player.UserId % 20) * 8, center.Y - 160, center.Z + 400)
end

local function park(player, character)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if root and player:GetAttribute("InGame") ~= true then
		root.Anchored = true
		character:PivotTo(lockerCFrame(player))
	end
end

-- L'arbitre n'a pas de point d'apparition d'équipe : on le pose sur la ligne de touche
local function placeReferee(character)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if root then
		local f = Config.Field
		local position = Vector3.new(f.Center.X, f.Center.Y + 3.5, f.Center.Z - f.Width / 2 + 4)
		character:PivotTo(CFrame.lookAt(position, f.Center + Vector3.new(0, 3.5, 0)))
	end
end

local function onCharacter(player, character)
	if player:GetAttribute("InGame") ~= true then
		park(player, character)
	elseif player:GetAttribute("Role") == "Referee" then
		placeReferee(character)
	end
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid then
		humanoid.Died:Connect(function()
			task.wait(RESPAWN_DELAY)
			if player.Parent and player.Character == character then
				player:LoadCharacter()
			end
		end)
	end
end

function MenuManager.enterGame(player)
	if player:GetAttribute("InGame") == true then
		return
	end
	if player:GetAttribute("SentOff") == true then
		deps.Remotes.MatchNotify:FireClient(player, "SentOffInfo", {})
		return -- exclu par un carton rouge : retour possible au match suivant
	end
	player:SetAttribute("InGame", true)
	deps.TeamManager.assign(player)
	player:LoadCharacter()
end

function MenuManager.leaveGame(player)
	if player:GetAttribute("InGame") ~= true or deps.TeamManager.isFixed() then
		return
	end
	player:SetAttribute("InGame", false)
	if player:GetAttribute("Role") ~= "Field" then
		player:SetAttribute("Role", "Field")
	end
	deps.TeamManager.unassign(player)
	player:LoadCharacter()
end

-- Carton rouge : spectateur jusqu'à la fin du match (même sur un serveur de matchmaking)
function MenuManager.sendOff(player)
	player:SetAttribute("SentOff", true)
	player:SetAttribute("InGame", false)
	player:SetAttribute("Role", "Field")
	deps.TeamManager.unassign(player)
	player:LoadCharacter()
end

-- Mode Arbitre : le joueur entre sur le terrain comme arbitre (sans équipe)
function MenuManager.enterAsReferee(player)
	player:SetAttribute("SentOff", nil)
	player:SetAttribute("InGame", true)
	deps.TeamManager.unassign(player)
	player:SetAttribute("Role", "Referee")
	player:LoadCharacter()
end

local function onPlayerAdded(player)
	player:SetAttribute("InGame", false)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	-- Serveur de matchmaking : on vient pour jouer, pas de menu d'accueil
	if deps.ModeManager.isReserved() and not deps.ModeManager.isStudio() then
		MenuManager.enterGame(player)
	else
		player:LoadCharacter()
	end
end

local function onSaveSettings(player, settings)
	if not deps.Security.allow(player, "SaveSettings", 1, 3) then
		return
	end
	local ok, clean = CustomizationDefinitions.validateSettings(settings)
	if not ok then
		deps.Security.flag(player, "SaveSettings: " .. tostring(clean))
		return
	end
	deps.DataManager.update(player, function(data)
		data.Settings = clean
	end)
end

function MenuManager.init(dependencies)
	deps = dependencies
	deps.Remotes.EnterGame.OnServerEvent:Connect(function(player)
		if deps.Security.allow(player, "EnterGame", 0.5, 2) then
			MenuManager.enterGame(player)
		end
	end)
	deps.Remotes.LeaveGame.OnServerEvent:Connect(function(player)
		if deps.Security.allow(player, "LeaveGame", 0.5, 2) then
			MenuManager.leaveGame(player)
		end
	end)
	deps.Remotes.SaveSettings.OnServerEvent:Connect(onSaveSettings)

	deps.Remotes.CompleteTutorial.OnServerEvent:Connect(function(player, skipped)
		if not deps.Security.allow(player, "CompleteTutorial", 0.2, 1) or typeof(skipped) ~= "boolean" then
			return
		end
		local rewarded = false
		deps.DataManager.update(player, function(data)
			if not data.TutorialDone then
				data.TutorialDone = true
				if not skipped then
					data.Credits = (data.Credits or 0) + Config.Tutorial.RewardCredits
					rewarded = true
				end
			end
		end)
		if rewarded then
			deps.Remotes.MatchNotify:FireClient(player, "TutorialReward", { credits = Config.Tutorial.RewardCredits })
		end
	end)
end

-- À appeler quand le stade est prêt : fait apparaître les joueurs (menu ou terrain)
function MenuManager.start()
	Players.CharacterAutoLoads = false
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return MenuManager
