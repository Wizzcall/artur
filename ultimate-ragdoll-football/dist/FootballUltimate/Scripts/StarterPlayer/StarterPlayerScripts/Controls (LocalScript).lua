--[[
	Controls (LocalScript) — StarterPlayer/StarterPlayerScripts/Controls
	Entrées joueur, PC / mobile / manette, via ContextActionService :

	  8 touches, et pas une de plus (hors déplacement et MENU) :
	  Action   | PC                      | Manette     | Mobile
	  ---------+-------------------------+-------------+-----------------
	  Tir      | Clic gauche (maintenir) | R2 (maint.) | TIR      + tourner la caméra = effet
	  Passe    | E                       | X / Carré   | PASSE
	  Sprint   | Maj gauche (maintenir)  | L3 (bascule)| SPRINT
	  Saut     | Espace (Roblox)         | A / Croix   | bouton Roblox
	  Tacle    | F                       | B / Rond    | TACLE    debout ; glissé en sprintant
	  Dribble  | Q (A en AZERTY)         | Y / Triangle| DRIBBLE  + direction = 4 gestes
	  Spécial  | R                       | R1          | SPÉCIAL  selon les attributs
	  Action   | X                       | L1          | ACTION   plonger / fêter / ballon à moi
	  Hors jeu : V / croix haut = 1re ou 3e personne · C / croix bas = caméra sur le ballon ou libre · G = énergie
	Le poste de gardien se choisit avec le bouton du HUD.

	Le client n'envoie que des intentions (type, puissance 0-1, direction caméra).
	Le serveur vérifie la distance au ballon et calcule lui-même la trajectoire.
]]

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Actors = require(Modules:WaitForChild("Actors"))
local Config = require(Modules:WaitForChild("Config"))
local Remotes = require(Modules:WaitForChild("Remotes"))
local MatchCamera = require(Modules:WaitForChild("MatchCamera"))
local SkillDefinitions = require(Modules:WaitForChild("SkillDefinitions"))

local player = Players.LocalPlayer

local charging = false
local chargeStart = 0
local swing = 0 -- rotation récente de la caméra pendant la charge (degrés, + = vers la droite)
local lastYaw = nil
local pendingKick = nil -- { kind, power, expires, spin }
local lastKickTime = 0
local sprintWanted = false
local celebrationIndex = 0
local ownedCelebrations = { Glissade = true, Poings = true } -- mis à jour par la fiche joueur (ProfileSync)
local CELEBRATE_STATES = { Goal = true, FullTime = true }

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
	if ball:GetAttribute("OwnerId") == player.UserId then
		return true -- ballon verrouillé à mon pied
	end
	local offset = ball.Position - root.Position
	local flatDistance = Vector3.new(offset.X, 0, offset.Z).Magnitude
	return flatDistance <= Config.Kick.Range - 0.4
		and offset.Y >= Config.Kick.VerticalMin
		and offset.Y <= Config.Kick.VerticalMax
end

local function sendKick(kind, power, spin)
	-- La visée porte la direction ET la hauteur voulue (vers le bas = ras de terre, vers le haut = lob)
	Remotes.KickBall:FireServer(kind, power, MatchCamera.aim(), spin or 0)
	lastKickTime = os.clock()
	pendingKick = nil
end

local function requestKick(kind, power, spin)
	if os.clock() - lastKickTime < Config.Kick.Cooldown then
		return
	end
	if ballInRange() then
		sendKick(kind, power, spin)
	else
		-- Tampon : si le ballon arrive à portée dans les 0,3 s, le tir part quand même
		pendingKick = { kind = kind, power = power, spin = spin, expires = os.clock() + Config.Kick.InputBuffer }
	end
end

local function setSprint(value)
	if sprintWanted ~= value then
		sprintWanted = value
		Remotes.SetSprint:FireServer(value)
	end
end

-- Effet -1..1 selon le coup de caméra donné pendant la charge
local function currentSpin()
	return math.clamp(swing / SkillDefinitions.Curve.SwingDegrees, -1, 1)
end

local function onShoot(_, inputState, inputObject)
	if inputState == Enum.UserInputState.Begin then
		MatchCamera.followTouch(inputObject) -- mobile : glisser le doigt depuis TIR règle hauteur et effet
		charging = true
		chargeStart = os.clock()
		swing, lastYaw = 0, nil
	elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
		if charging then
			charging = false
			local power = math.clamp((os.clock() - chargeStart) / Config.Kick.ChargeTime, 0, 1)
			player:SetAttribute("ShotCharge", 0)
			if inputState == Enum.UserInputState.End then
				requestKick("Shot", power, currentSpin())
			end
		end
	end
	return Enum.ContextActionResult.Sink
end

local function onPass(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		local ball = getBall()
		local owner = ball and Actors.byUserId(ball:GetAttribute("OwnerId"))
		if typeof(owner) == "table" and Actors.teamKey(owner) == Actors.teamKey(player) then
			Remotes.KickBall:FireServer("Pass", 0.5, MatchCamera.aim(), 0) -- « passe-moi le ballon »
		else
			requestKick("Pass", 0.5)
		end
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

---------------------------------------------------------------- Actions de corps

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

-- Direction du dribble, vue de la caméra : Front, Left, Right, Back ou Still
local function dribbleDirection()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local move = humanoid and humanoid.MoveDirection or Vector3.zero
	if move.Magnitude < 0.1 then
		return "Still"
	end
	local look = workspace.CurrentCamera.CFrame.LookVector
	local forward = Vector3.new(look.X, 0, look.Z)
	forward = forward.Magnitude > 0.05 and forward.Unit or Vector3.zAxis
	local right = Vector3.new(-forward.Z, 0, forward.X)
	local f, r = move:Dot(forward), move:Dot(right)
	if math.abs(r) > math.abs(f) then
		return r > 0 and "Right" or "Left"
	end
	return f > 0 and "Front" or "Back"
end

local function celebrate()
	-- Passe à la prochaine célébration débloquée
	local order = Config.Actions.Celebrate.Order
	for _ = 1, #order do
		celebrationIndex = (celebrationIndex % #order) + 1
		if ownedCelebrations[order[celebrationIndex]] then
			break
		end
	end
	Remotes.BodyAction:FireServer("Celebrate", nil, order[celebrationIndex])
end

-- Touche ACTION : le geste utile selon le moment
local FREE_STATES = { Training = true, FreePlay = true }
local function contextAction()
	local state = matchState:GetAttribute("State")
	if CELEBRATE_STATES[state] then
		celebrate()
	elseif state == "Waiting" then
		player:SetAttribute("EmoteRequest", os.clock()) -- animation équipée (CharacterPanel)
	elseif FREE_STATES[state] and player:GetAttribute("Role") ~= "Goalkeeper" then
		Remotes.TrainingAction:FireServer("BallToMe")
	else
		Remotes.BodyAction:FireServer("Dive", diveDirection())
	end
end

local function onPress(callback)
	return function(_, inputState)
		if inputState == Enum.UserInputState.Begin then
			callback()
		end
		return Enum.ContextActionResult.Sink
	end
end

ContextActionService:BindAction(
	"URF_Tackle",
	onPress(function()
		Remotes.BodyAction:FireServer("Tackle", nil)
	end),
	true,
	Enum.KeyCode.F,
	Enum.KeyCode.ButtonB
)
ContextActionService:BindAction(
	"URF_Dribble",
	onPress(function()
		Remotes.BodyAction:FireServer("Dribble", workspace.CurrentCamera.CFrame.LookVector, dribbleDirection())
	end),
	true,
	Enum.KeyCode.Q,
	Enum.KeyCode.ButtonY
)
ContextActionService:BindAction(
	"URF_Special",
	onPress(function()
		Remotes.BodyAction:FireServer("Special", workspace.CurrentCamera.CFrame.LookVector)
	end),
	true,
	Enum.KeyCode.R,
	Enum.KeyCode.ButtonR1
)
ContextActionService:BindAction("URF_Action", onPress(contextAction), true, Enum.KeyCode.X, Enum.KeyCode.ButtonL1)

local function toggleSetting(attribute)
	return onPress(function()
		player:SetAttribute(attribute, player:GetAttribute(attribute) ~= true)
	end)
end
ContextActionService:BindAction(
	"URF_View",
	toggleSetting("Setting_FirstPerson"),
	true,
	Enum.KeyCode.V,
	Enum.KeyCode.DPadUp
)
ContextActionService:BindAction(
	"URF_BallCamera",
	toggleSetting("Setting_BallCamera"),
	true,
	Enum.KeyCode.C,
	Enum.KeyCode.DPadDown
)
MatchCamera.start()

-- Boutons tactiles (visibles uniquement sur mobile)
ContextActionService:SetTitle("URF_View", "VUE")
ContextActionService:SetTitle("URF_BallCamera", "CAMÉRA")
ContextActionService:SetPosition("URF_View", UDim2.new(1, -175, 1, -310))
ContextActionService:SetPosition("URF_BallCamera", UDim2.new(1, -255, 1, -310))
ContextActionService:SetTitle("URF_Shoot", "TIR")
ContextActionService:SetTitle("URF_Pass", "PASSE")
ContextActionService:SetTitle("URF_Sprint", "SPRINT")
ContextActionService:SetPosition("URF_Shoot", UDim2.new(1, -95, 1, -205))
ContextActionService:SetPosition("URF_Pass", UDim2.new(1, -175, 1, -150))
ContextActionService:SetPosition("URF_Sprint", UDim2.new(1, -175, 1, -230))
ContextActionService:SetTitle("URF_Tackle", "TACLE")
ContextActionService:SetTitle("URF_Dribble", "DRIBBLE")
ContextActionService:SetTitle("URF_Special", "SPÉCIAL")
ContextActionService:SetTitle("URF_Action", "ACTION")
ContextActionService:SetPosition("URF_Tackle", UDim2.new(1, -255, 1, -150))
ContextActionService:SetPosition("URF_Dribble", UDim2.new(1, -255, 1, -230))
ContextActionService:SetPosition("URF_Special", UDim2.new(1, -95, 1, -285))
ContextActionService:SetPosition("URF_Action", UDim2.new(1, -335, 1, -150))

RunService.RenderStepped:Connect(function(dt)
	if charging then
		-- Seul un coup de caméra récent compte : viser lentement ne donne pas d'effet
		local look = MatchCamera.aim()
		local yaw = math.deg(math.atan2(look.X, -look.Z))
		if lastYaw then
			local delta = (yaw - lastYaw + 180) % 360 - 180
			swing = swing * math.exp(-2.5 * dt) + delta
		end
		lastYaw = yaw
		player:SetAttribute("ShotSpin", currentSpin())
	end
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
			sendKick(pendingKick.kind, pendingKick.power, pendingKick.spin)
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
