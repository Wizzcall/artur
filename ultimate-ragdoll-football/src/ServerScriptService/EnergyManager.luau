--[[
	EnergyManager (ModuleScript) — ServerScriptService/EnergyManager
	Boissons énergétiques : une boisson remplit la jauge d'endurance. Achetées en Robux (Config.Shop.EnergyPacks,
	créditées par ShopManager), quelques-unes offertes au départ.
	Le serveur vérifie tout : stock, état du match, mode (interdit en classé), délai, maximum par match.
	Attributs du joueur : EnergyUsed (bues dans ce match), EnergyReadyAt, EnergyDrink (compteur pour les effets).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Modules.Config)

local EnergyManager = {}

local deps -- { Remotes, Security, DataManager, MovementManager, ModeManager, RagdollManager }
local IN_PLAY = { Playing = true, Overtime = true } -- pas à l'entraînement : une boisson ne s'y gaspille pas

local function onUse(player)
	if not deps.Security.allow(player, "UseEnergy", 1, 3) then
		return
	end
	local function reply(ok, message, needsPurchase)
		deps.Remotes.MatchNotify:FireClient(
			player,
			"EnergyResult",
			{ ok = ok, message = message, needsPurchase = needsPurchase }
		)
	end
	local cfg = Config.Energy
	local state = ReplicatedStorage.MatchState:GetAttribute("State")
	local _, _, root = deps.Security.getAliveCharacter(player)
	if not root or not player.Team or not IN_PLAY[state] or deps.RagdollManager.isRagdolled(player) then
		return
	end
	if deps.ModeManager.get().ranked then
		return reply(false, "Énergie interdite en match classé")
	end
	local now = workspace:GetServerTimeNow()
	if (player:GetAttribute("EnergyReadyAt") or 0) > now then
		return reply(false, string.format("Encore %d s", math.ceil(player:GetAttribute("EnergyReadyAt") - now)))
	end
	if (player:GetAttribute("EnergyUsed") or 0) >= cfg.MaxPerMatch then
		return reply(false, string.format("%d énergies maximum par match", cfg.MaxPerMatch))
	end
	if deps.MovementManager.getStamina(player) >= cfg.UsefulBelow then
		return reply(false, "Ton endurance est encore bonne")
	end
	local data = deps.DataManager.getData(player)
	if not data or (data.Energy or 0) < 1 then
		return reply(false, "Plus d'énergie en réserve", true)
	end

	local used = false
	deps.DataManager.update(player, function(d)
		if (d.Energy or 0) >= 1 then
			d.Energy -= 1
			used = true
		end
	end)
	if used then
		player:SetAttribute("EnergyUsed", (player:GetAttribute("EnergyUsed") or 0) + 1)
		player:SetAttribute("EnergyReadyAt", now + cfg.Cooldown)
		player:SetAttribute("EnergyDrink", (player:GetAttribute("EnergyDrink") or 0) + 1)
		deps.MovementManager.refill(player)
		reply(true, "ÉNERGIE AU MAXIMUM !")
	end
end

function EnergyManager.init(dependencies)
	deps = dependencies
	deps.Remotes.UseEnergy.OnServerEvent:Connect(onUse)
	-- Compteur remis à zéro entre deux matchs
	local state = ReplicatedStorage:WaitForChild("MatchState")
	state:GetAttributeChangedSignal("State"):Connect(function()
		if state:GetAttribute("State") == "FullTime" or state:GetAttribute("State") == "Waiting" then
			for _, player in Players:GetPlayers() do
				player:SetAttribute("EnergyUsed", 0)
			end
		end
	end)
end

return EnergyManager
