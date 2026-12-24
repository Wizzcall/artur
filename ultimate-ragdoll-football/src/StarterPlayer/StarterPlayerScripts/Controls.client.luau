--[[
	Controls (LocalScript) — StarterPlayer/StarterPlayerScripts/Controls
	Entrées joueur, PC / mobile / manette, via ContextActionService :

	  5 touches, au clavier seul comme au doigt (la direction se donne aux flèches ou avec Z Q S D) :
	  Action   | PC                      | Manette     | Mobile
	  ---------+-------------------------+-------------+-----------------
	  Tir      | Espace ou clic (maint.) | R2 (maint.) | TIR      vers le but ; la direction choisit le côté
	  Passe    | E                       | X / Carré   | PASSE    sans le ballon : la demander
	  Dribble  | Q (A en AZERTY)         | Y / Triangle| DRIBBLE  maintenir = geste spécial ; but = fêter
	  Tacle    | F                       | B / Rond    | TACLE    glissé en sprintant ; gardien = plonger
	  Sprint   | Maj gauche (maintenir)  | L3 (bascule)| SPRINT
	Ballon en l'air : le joueur saute tout seul pour le reprendre quand on tire.
	Le poste de gardien se choisit avec le bouton du HUD ; l'énergie se boit avec le sien.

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

local player = Players.LocalPlayer

local charging = false
local chargeStart = 0
local pendingKick = nil -- { kind, power, expires }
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

local function sendKick(kind, power)
	-- La visée porte la direction ET la hauteur ; pour un tir, l'aide au but la calcule (ShotAim)
	local aim, spin = MatchCamera.aim(), 0
	if kind == "Shot" then
		aim, spin = MatchCamera.shot(power)
	end
	Remotes.KickBall:FireServer(kind, power, aim, spin)
	lastKickTime = os.clock()
	pendingKick = nil
end

-- Ballon en l'air tout près : on saute pour la tête ou la volée
local function jumpForBall()
	local ball, root = getBall(), getRoot()
	local humanoid = root and root.Parent:FindFirstChildOfClass("Humanoid")
	if not ball or not humanoid then
		return
	end
	local offset = ball.Position - root.Position
	if offset.Y > 2.5 and offset.Y < 14 and Vector3.new(offset.X, 0, offset.Z).Magnitude < 10 then
		humanoid.Jump = true
	end
end

local function requestKick(kind, power)
	if os.clock() - lastKickTime < Config.Kick.Cooldown then
		return
	end
	if ballInRange() then
		sendKick(kind, power)
	else
		jumpForBall()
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
	if player:GetAttribute("MenuOpen") == true or player:GetAttribute("InGame") ~= true then
		charging = false
		player:SetAttribute("ShotCharge", 0)
		return Enum.ContextActionResult.Pass
	end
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

-- Priorité haute : Espace sert aussi au saut de Roblox, on prend la main dessus
ContextActionService:BindActionAtPriority(
	"URF_Shoot",
	onShoot,
	true,
	Enum.ContextActionPriority.High.Value + 1,
	Enum.KeyCode.Space
)
ContextActionService:BindAction("URF_ShootAlt", onShoot, false, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2)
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

-- Direction du dribble, vue de la caméra : Front, Left, Right, Back ou Still
local function dribbleDirection()
	local x, y = MatchCamera.input()
	if math.abs(x) < 0.15 and math.abs(y) < 0.15 then
		return "Still"
	elseif math.abs(x) >= math.abs(y) then
		return x > 0 and "Right" or "Left"
	end
	return y > 0 and "Front" or "Back"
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

local function specialReady()
	return player:GetAttribute("SpecialId") ~= nil
		and (player:GetAttribute("SpecialReadyAt") or math.huge) <= workspace:GetServerTimeNow()
end

-- Touche DRIBBLE : appui bref = le geste utile du moment ; maintenue, jauge pleine = geste spécial
local SPECIAL_HOLD = 0.28
local FREE_STATES = { Training = true, FreePlay = true }
local dribbleStart = nil

local function dribbleTap()
	local state = matchState:GetAttribute("State")
	if CELEBRATE_STATES[state] then
		celebrate()
	elseif MatchCamera.hasBall() or ballInRange() or not (FREE_STATES[state] or state == "Waiting") then
		Remotes.BodyAction:FireServer("Dribble", MatchCamera.forward(), dribbleDirection())
	elseif state == "Waiting" then
		Remotes.BodyAction:FireServer("Emote") -- animation équipée
	elseif player:GetAttribute("Role") ~= "Goalkeeper" then
		Remotes.TrainingAction:FireServer("BallToMe")
	end
end

local function onDribble(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		if specialReady() and not CELEBRATE_STATES[matchState:GetAttribute("State")] then
			dribbleStart = os.clock() -- bref ou maintenu ? réponse au relâchement, ou après SPECIAL_HOLD
		else
			dribbleTap()
		end
	elseif dribbleStart then
		dribbleStart = nil
		if inputState == Enum.UserInputState.End then
			dribbleTap()
		end
	end
	return Enum.ContextActionResult.Sink
end

-- Touche TACLE : le gardien plonge, dans la direction tenue
local function onTackle()
	local state = matchState:GetAttribute("State")
	if player:GetAttribute("Role") == "Goalkeeper" or state == "Penalty" or state == "PenaltyKick" then
		Remotes.BodyAction:FireServer("Dive", MatchCamera.aim())
	else
		Remotes.BodyAction:FireServer("Tackle", nil)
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

ContextActionService:BindAction("URF_Tackle", onPress(onTackle), true, Enum.KeyCode.F, Enum.KeyCode.ButtonB)
ContextActionService:BindAction("URF_Dribble", onDribble, true, Enum.KeyCode.Q, Enum.KeyCode.ButtonY)
MatchCamera.start()

-- Boutons tactiles (visibles uniquement sur mobile)
-- { titre, position, taille } : TIR sous le pouce, les autres en arc autour
local TOUCH = {
	URF_Shoot = { "TIR", UDim2.new(1, -112, 1, -118), 92 },
	URF_Pass = { "PASSE", UDim2.new(1, -196, 1, -92), 70 },
	URF_Dribble = { "DRIBBLE", UDim2.new(1, -186, 1, -176), 70 },
	URF_Tackle = { "TACLE", UDim2.new(1, -106, 1, -204), 70 },
	URF_Sprint = { "SPRINT", UDim2.new(1, -274, 1, -100), 62 },
}
for action, info in TOUCH do
	ContextActionService:SetTitle(action, info[1])
	ContextActionService:SetPosition(action, info[2])
	local button = ContextActionService:GetButton(action)
	if button then
		button.Size = UDim2.fromOffset(info[3], info[3])
	end
end

-- Le bouton de saut de Roblox n'est pas utile : le saut est automatique
task.spawn(function()
	local touchGui = player:WaitForChild("PlayerGui"):WaitForChild("TouchGui", 20)
	local frame = touchGui and touchGui:WaitForChild("TouchControlFrame", 10)
	local jump = frame and frame:WaitForChild("JumpButton", 10)
	if jump then
		local function hide()
			jump.Visible = false
		end
		jump:GetPropertyChangedSignal("Visible"):Connect(hide)
		hide()
	end
end)

RunService.RenderStepped:Connect(function()
	if dribbleStart and os.clock() - dribbleStart >= SPECIAL_HOLD then
		dribbleStart = nil
		Remotes.BodyAction:FireServer("Special", MatchCamera.aim())
	end
	if charging and isRagdolled() then
		-- Au sol : la charge de tir est annulée
		charging = false
		player:SetAttribute("ShotCharge", 0)
	end
	if charging then
		local power = math.clamp((os.clock() - chargeStart) / Config.Kick.ChargeTime, 0, 1)
		-- Attribut local (non répliqué) lu par le HUD pour la jauge de puissance
		player:SetAttribute("ShotCharge", math.max(power, 0.01))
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
	charging, dribbleStart = false, nil
	pendingKick = nil
	player:SetAttribute("ShotCharge", 0)
	-- Le serveur garde l'intention de sprint : on la resynchronise
	Remotes.SetSprint:FireServer(sprintWanted)
end)
