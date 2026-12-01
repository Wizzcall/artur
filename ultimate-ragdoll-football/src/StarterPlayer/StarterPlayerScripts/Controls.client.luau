--[[
	Controls (LocalScript) — StarterPlayer/StarterPlayerScripts/Controls
	Entrées joueur, PC / mobile / manette, via ContextActionService :

	  Action   | PC                     | Manette     | Mobile
	  ---------+------------------------+-------------+-----------------
	  Tir      | Clic gauche (maintenir) | R2 (maint.) | bouton TIR
	  Passe    | E                      | X / Carré   | bouton PASSE
	  Sprint   | Maj gauche (maintenir) | L3 (bascule)| bouton SPRINT
	  Tacle    | F                      | B / Rond    | bouton TACLE
	  Plongeon | Q                      | Y / Triangle| bouton PLONGEON
	  Ragdoll  | R (réappuyer = relever)| Croix bas   | —
	  Célébrer | C (hors temps de jeu)  | Croix haut  | bouton FÊTE (hors jeu)
	  Gardien  | G (devenir / quitter)  | L1          | bouton GARDIEN
	  Ballon   | T (entraînement)       | Croix droite| bouton BALLON

	Le client n'envoie que des intentions (type, puissance 0-1, direction caméra).
	Le serveur vérifie la distance au ballon et calcule lui-même la trajectoire.
]]

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Config = require(Modules:WaitForChild("Config"))
local Remotes = require(Modules:WaitForChild("Remotes"))

local player = Players.LocalPlayer

local charging = false
local chargeStart = 0
local pendingKick = nil -- { kind, power, expires }
local lastKickTime = 0
local sprintWanted = false
local celebrationIndex = 0
local ownedCelebrations = { Glissade = true } -- mis à jour par la fiche joueur (ProfileSync)
local CELEBRATE_STATES = { Waiting = true, Goal = true, FullTime = true }

local matchState = ReplicatedStorage:WaitForChild("MatchState")

local function getBall()
	local folder = workspace:FindFirstChild("Football")
	return folder and folder:FindFirstChild("Ball")
end

local function getRoot()
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

-- Pré-vérification locale (le serveur refait le test avec ses propres positions)
local function ballInRange()
	local ball, root = getBall(), getRoot()
	if not ball or not root then
		return false
	end
	local offset = ball.Position - root.Position
	local flatDistance = Vector3.new(offset.X, 0, offset.Z).Magnitude
	return flatDistance <= Config.Kick.Range - 0.4
		and offset.Y >= Config.Kick.VerticalMin
		and offset.Y <= Config.Kick.VerticalMax
end

local function sendKick(kind, power)
	local camera = workspace.CurrentCamera
	Remotes.KickBall:FireServer(kind, power, camera.CFrame.LookVector)
	lastKickTime = os.clock()
	pendingKick = nil
end

local function requestKick(kind, power)
	if os.clock() - lastKickTime < Config.Kick.Cooldown then
		return
	end
	if ballInRange() then
		sendKick(kind, power)
	else
		-- Tampon : si le ballon arrive à portée dans les 0,3 s, le tir part quand même
		pendingKick = { kind = kind, power = power, expires = os.clock() + Config.Kick.InputBuffer }
	end
end

local function setSprint(value)
	if sprintWanted ~= value then
		sprintWanted = value
		Remotes.SetSprint:FireServer(value)
	end
end

local function onShoot(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		charging = true
		chargeStart = os.clock()
	elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
		if charging then
			charging = false
			local power = math.clamp((os.clock() - chargeStart) / Config.Kick.ChargeTime, 0, 1)
			player:SetAttribute("ShotCharge", 0)
			if inputState == Enum.UserInputState.End then
				requestKick("Shot", power)
			end
		end
	end
	return Enum.ContextActionResult.Sink
end

local function onPass(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		requestKick("Pass", 0.5)
	end
	return Enum.ContextActionResult.Sink
end

local function onSprint(_, inputState, inputObject)
	-- Mobile, L3, ou réglage PARAMÈTRES "Sprint : bascule"
	local isToggleInput = inputObject.UserInputType == Enum.UserInputType.Touch
		or inputObject.KeyCode == Enum.KeyCode.ButtonL3
		or player:GetAttribute("Setting_SprintToggle") == true
	if isToggleInput then
		if inputState == Enum.UserInputState.Begin then
			setSprint(not sprintWanted)
		end
	elseif inputState == Enum.UserInputState.Begin then
		setSprint(true)
	elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
		setSprint(false)
	end
	return Enum.ContextActionResult.Sink
end

ContextActionService:BindAction("URF_Shoot", onShoot, true, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2)
ContextActionService:BindAction("URF_Pass", onPass, true, Enum.KeyCode.E, Enum.KeyCode.ButtonX)
-- Priorité haute : Maj gauche sert aussi au "Shift Lock" de Roblox, on prend la main dessus
ContextActionService:BindActionAtPriority(
	"URF_Sprint",
	onSprint,
	true,
	Enum.ContextActionPriority.High.Value + 1,
	Enum.KeyCode.LeftShift,
	Enum.KeyCode.ButtonL3
)

---------------------------------------------------------------- Actions de corps (ragdoll)

local function isRagdolled()
	local character = player.Character
	return character ~= nil and character:GetAttribute("Ragdolled") == true
end

-- Direction du plongeon : direction de déplacement si on bouge, sinon la caméra
local function diveDirection()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.MoveDirection.Magnitude > 0.1 then
		return humanoid.MoveDirection
	end
	return workspace.CurrentCamera.CFrame.LookVector
end

local function bodyActionHandler(action)
	return function(_, inputState)
		if inputState ~= Enum.UserInputState.Begin then
			return Enum.ContextActionResult.Sink
		end
		if action == "Celebrate" then
			-- Passe à la prochaine célébration débloquée
			local order = Config.Actions.Celebrate.Order
			for _ = 1, #order do
				celebrationIndex = (celebrationIndex % #order) + 1
				if ownedCelebrations[order[celebrationIndex]] then
					break
				end
			end
			Remotes.BodyAction:FireServer("Celebrate", nil, order[celebrationIndex])
		elseif action == "Dive" then
			Remotes.BodyAction:FireServer("Dive", diveDirection())
		else
			Remotes.BodyAction:FireServer(action, nil)
		end
		return Enum.ContextActionResult.Sink
	end
end

ContextActionService:BindAction("URF_Tackle", bodyActionHandler("Tackle"), true, Enum.KeyCode.F, Enum.KeyCode.ButtonB)
ContextActionService:BindAction("URF_Dive", bodyActionHandler("Dive"), true, Enum.KeyCode.Q, Enum.KeyCode.ButtonY)
ContextActionService:BindAction(
	"URF_Ragdoll",
	bodyActionHandler("Ragdoll"),
	false,
	Enum.KeyCode.R,
	Enum.KeyCode.DPadDown
)

-- G : devenir gardien / redevenir joueur de champ (le serveur vérifie qu'il n'y a qu'un gardien par équipe)
ContextActionService:BindAction("URF_Goalkeeper", function(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		local wantsKeeper = player:GetAttribute("Role") ~= "Goalkeeper"
		Remotes.RequestRole:FireServer(wantsKeeper and "Goalkeeper" or "Field")
	end
	return Enum.ContextActionResult.Sink
end, true, Enum.KeyCode.G, Enum.KeyCode.ButtonL1)
ContextActionService:SetTitle("URF_Goalkeeper", "GARDIEN")
ContextActionService:SetPosition("URF_Goalkeeper", UDim2.new(1, -335, 1, -150))

-- Le bouton FÊTE n'existe que lorsque les célébrations sont autorisées
local function refreshCelebrateBinding()
	ContextActionService:UnbindAction("URF_Celebrate")
	if CELEBRATE_STATES[matchState:GetAttribute("State")] then
		ContextActionService:BindAction(
			"URF_Celebrate",
			bodyActionHandler("Celebrate"),
			true,
			Enum.KeyCode.C,
			Enum.KeyCode.DPadUp
		)
		ContextActionService:SetTitle("URF_Celebrate", "FÊTE")
		ContextActionService:SetPosition("URF_Celebrate", UDim2.new(1, -95, 1, -285))
	end
end
matchState:GetAttributeChangedSignal("State"):Connect(refreshCelebrateBinding)
refreshCelebrateBinding()

-- Entraînement / Free Play : T = le ballon revient devant soi
local FREE_STATES = { Training = true, FreePlay = true }
local function refreshBallBinding()
	ContextActionService:UnbindAction("URF_BallToMe")
	if FREE_STATES[matchState:GetAttribute("State")] then
		ContextActionService:BindAction("URF_BallToMe", function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				Remotes.TrainingAction:FireServer("BallToMe")
			end
			return Enum.ContextActionResult.Sink
		end, true, Enum.KeyCode.T, Enum.KeyCode.DPadRight)
		ContextActionService:SetTitle("URF_BallToMe", "BALLON")
		ContextActionService:SetPosition("URF_BallToMe", UDim2.new(1, -255, 1, -285))
	end
end
matchState:GetAttributeChangedSignal("State"):Connect(refreshBallBinding)
refreshBallBinding()

-- Boutons tactiles (visibles uniquement sur mobile)
ContextActionService:SetTitle("URF_Shoot", "TIR")
ContextActionService:SetTitle("URF_Pass", "PASSE")
ContextActionService:SetTitle("URF_Sprint", "SPRINT")
ContextActionService:SetPosition("URF_Shoot", UDim2.new(1, -95, 1, -205))
ContextActionService:SetPosition("URF_Pass", UDim2.new(1, -175, 1, -150))
ContextActionService:SetPosition("URF_Sprint", UDim2.new(1, -175, 1, -230))
ContextActionService:SetTitle("URF_Tackle", "TACLE")
ContextActionService:SetTitle("URF_Dive", "PLONGER")
ContextActionService:SetPosition("URF_Tackle", UDim2.new(1, -255, 1, -150))
ContextActionService:SetPosition("URF_Dive", UDim2.new(1, -255, 1, -230))

RunService.RenderStepped:Connect(function()
	if charging and isRagdolled() then
		-- Au sol : la charge de tir est annulée
		charging = false
		player:SetAttribute("ShotCharge", 0)
	end
	if charging then
		local power = math.clamp((os.clock() - chargeStart) / Config.Kick.ChargeTime, 0, 1)
		-- Attribut local (non répliqué) lu par le HUD pour la jauge de puissance
		player:SetAttribute("ShotCharge", power)
	end
	if pendingKick then
		if os.clock() > pendingKick.expires then
			pendingKick = nil
		elseif ballInRange() then
			sendKick(pendingKick.kind, pendingKick.power)
		end
	end
end)

Remotes.ProfileSync.OnClientEvent:Connect(function(data)
	if
		typeof(data) == "table"
		and typeof(data.Inventory) == "table"
		and typeof(data.Inventory.Celebrations) == "table"
	then
		ownedCelebrations = data.Inventory.Celebrations
	end
end)

player.CharacterAdded:Connect(function()
	charging = false
	pendingKick = nil
	player:SetAttribute("ShotCharge", 0)
	-- Le serveur garde l'intention de sprint : on la resynchronise
	Remotes.SetSprint:FireServer(sprintWanted)
end)
