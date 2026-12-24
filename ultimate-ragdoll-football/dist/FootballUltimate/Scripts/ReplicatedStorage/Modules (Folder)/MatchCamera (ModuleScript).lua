--[[
	MatchCamera (ModuleScript, client uniquement) — ReplicatedStorage/Modules/MatchCamera
	Caméra du match, démarrée par Controls : verrouillée derrière le joueur, elle tourne avec lui.
	  - flèches, Z Q S D, joystick ou stick gauche : on dirige le joueur, la caméra suit (Steering)
	  - à l'arrêt sans le ballon, elle se tourne vers lui ; pendant la charge d'un tir, vers le but
	  - clic droit, doigt sur la droite de l'écran ou stick droit : regarder autour un instant, puis elle revient
	  - la souris reste toujours libre
	MatchCamera.shot() et .aim() donnent la visée du tir et de la passe. 100 % local, sans effet sur les règles.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Actors = require(script.Parent.Actors)
local Config = require(script.Parent.Config)
local ShotAim = require(script.Parent.ShotAim)
local Steering = require(script.Parent.Steering)

local MatchCamera = {}

local player = Players.LocalPlayer
local cfg = Config.Camera

local follow = Steering.new(0)
local look, pitch = 0, 0 -- regard manuel, ajouté à la caméra verrouillée
local manual = 0
local distance = cfg.Distance
local position = nil -- position lissée
local idle = 0
local stick = Vector3.zero
local lastRoot = nil
local wasActive = false
local lookTouch, lastTouchPosition = nil, nil
local shake = 0
local started = false
local controls = nil -- commandes de déplacement de Roblox (clavier, joystick, manette)
local moving = Vector3.zero -- direction de course demandée
local side = 0 -- côté du but visé : -1 (z négatif) à 1
local sideChosen = false

local function getRoot()
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart"), character
end

local function getBall()
	local folder = workspace:FindFirstChild("Football")
	return folder and folder:FindFirstChild("Ball")
end

function MatchCamera.hasBall()
	local ball = getBall()
	return ball ~= nil and ball:GetAttribute("OwnerId") == player.UserId
end

-- Secousse (but, frappe puissante, choc) : amount de 0 à 1
function MatchCamera.shake(amount)
	shake = math.max(shake, amount)
end

---------------------------------------------------------------- Entrées

local KEYS = {
	Left = { Enum.KeyCode.Left, Enum.KeyCode.A },
	Right = { Enum.KeyCode.Right, Enum.KeyCode.D },
	Up = { Enum.KeyCode.Up, Enum.KeyCode.W },
	Down = { Enum.KeyCode.Down, Enum.KeyCode.S },
}
local function held(name)
	for _, key in KEYS[name] do
		if UserInputService:IsKeyDown(key) then
			return 1
		end
	end
	return 0
end

-- x = droite, y = avant. Les flèches comptent autant que Z Q S D
local function readInput()
	if UserInputService:GetFocusedTextBox() then
		return 0, 0
	end
	local x, y = held("Right") - held("Left"), held("Up") - held("Down")
	if x == 0 and y == 0 and controls then
		local vector = controls:GetMoveVector()
		x, y = vector.X, -vector.Z
	end
	return x, y
end

local function findControls()
	local scripts = player:FindFirstChild("PlayerScripts")
	local module = scripts and scripts:WaitForChild("PlayerModule", 15)
	if module then
		local ok, result = pcall(function()
			return require(module):GetControls()
		end)
		if ok then
			controls = result
		else
			warn("[MatchCamera] Commandes Roblox indisponibles : " .. tostring(result))
		end
	end
end

local function rotate(dx, dy)
	if math.abs(dx) + math.abs(dy) > 0.001 then
		look = math.clamp(look - dx, -math.pi, math.pi)
		pitch = math.clamp(pitch - dy, cfg.MinPitch, cfg.MaxPitch)
		manual = cfg.ManualTime
	end
end

local function updateManual(dt)
	manual -= dt
	local turning = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
	UserInputService.MouseBehavior = turning and Enum.MouseBehavior.LockCurrentPosition or Enum.MouseBehavior.Default
	if turning then
		local delta = UserInputService:GetMouseDelta()
		rotate(delta.X * cfg.MouseSpeed, delta.Y * cfg.MouseSpeed)
	end
	if lookTouch then
		local delta = lookTouch.Position - lastTouchPosition
		lastTouchPosition = lookTouch.Position
		rotate(delta.X * cfg.TouchSpeed, delta.Y * cfg.TouchSpeed)
	end
	if stick.Magnitude > 0.15 then
		rotate(stick.X * cfg.StickSpeed * dt, -stick.Y * cfg.StickSpeed * 0.6 * dt)
	end
	if manual <= 0 and not turning then
		local ease = 1 - math.exp(-6 * dt)
		look -= look * ease
		pitch -= pitch * ease
	end
end

---------------------------------------------------------------- Visée

local function goalX()
	local state = ReplicatedStorage:FindFirstChild("MatchState")
	return ShotAim.goalX(Actors.teamKey(player), state and state:GetAttribute("State"), Steering.direction(follow.yaw))
end

-- Le but est-il jouable d'ici ? Renvoie la ligne visée et l'angle du but, ou nil
local function goalInSight(root)
	local x = goalX()
	local offset = Vector3.new(x - root.Position.X, 0, Config.Field.Center.Z - root.Position.Z)
	if offset.Magnitude > Config.ShotAssist.MaxDistance or offset.Magnitude < 1 then
		return nil
	end
	local bearing = math.atan2(-offset.X, -offset.Z)
	if math.abs(Steering.wrap(bearing - follow.yaw)) > math.rad(Config.ShotAssist.BackAngle) then
		return nil
	end
	return x, bearing
end

-- Sans choix du joueur : le côté le plus loin du gardien
local function openSide(x)
	for _, actor in Actors.getAll() do
		local root = actor ~= player and actor:GetAttribute("Role") == "Goalkeeper" and actor.Character
		root = root and root:FindFirstChild("HumanoidRootPart")
		if root and math.abs(root.Position.X - x) < 25 then
			return root.Position.Z > Config.Field.Center.Z and -0.75 or 0.75
		end
	end
	return 0.6
end

-- Visée du tir pour cette puissance, et effet. L'aperçu à l'écran relit le même calcul quelques fois par seconde
local lastShot, lastShotTime = nil, 0
function MatchCamera.preview(power)
	if not lastShot or os.clock() - lastShotTime > 0.06 then
		lastShotTime = os.clock()
		lastShot = { MatchCamera.shot(power) }
	end
	return lastShot[1], lastShot[2]
end

function MatchCamera.shot(power)
	local root, ball = getRoot(), getBall()
	if root and ball then
		local x = goalInSight(root)
		if x then
			return ShotAim.solve(ball.Position, x, side, power, workspace.Gravity * Config.Ball.GravityScale)
		end
	end
	return ShotAim.withLevel(Steering.direction(follow.yaw), 0), 0
end

-- Touches de direction tenues (droite, avant) et direction de la caméra verrouillée
function MatchCamera.input()
	return readInput()
end
function MatchCamera.forward()
	return Steering.direction(follow.yaw)
end

-- Direction d'une passe ou d'un geste : celle qu'on tient, sinon devant soi
function MatchCamera.aim()
	local direction = moving.Magnitude > 0.1 and moving.Unit or Steering.direction(follow.yaw)
	return ShotAim.withLevel(direction, 0)
end

local function updateSide(dt, inputX, charging)
	local root = getRoot()
	local x = charging and root and goalInSight(root)
	if not x then
		sideChosen = false
		return
	end
	if not sideChosen and math.abs(inputX) < 0.3 then
		side = openSide(x)
	elseif math.abs(inputX) >= 0.3 then
		if not sideChosen then
			sideChosen, side = true, 0
		end
		-- La droite de l'écran, traduite en côté du terrain (la caméra fait face au but pendant la charge)
		local sign = x > root.Position.X and 1 or -1
		side = math.clamp(side + inputX * sign * Config.ShotAssist.SideSpeed * dt, -1, 1)
	end
end

---------------------------------------------------------------- Déplacement

local function charge()
	return player:GetAttribute("ShotCharge") or 0
end

local function isPlaying()
	return player:GetAttribute("InGame") == true and player:GetAttribute("MenuOpen") ~= true
end

-- Juste après les commandes de Roblox : on remplace la direction par celle de Steering
local function steer(dt)
	local root, character = getRoot()
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or not isPlaying() then
		moving = Vector3.zero
		return
	end
	local x, y = readInput()
	local charging = charge() > 0
	updateSide(dt, x, charging)
	moving = Steering.step(follow, x, y, dt, charging)
	idle = moving.Magnitude < 0.1 and idle + dt or 0
	if controls or moving.Magnitude > 0 then
		player:Move(moving, false)
	end

	local bearing = nil
	if charging then
		bearing = select(2, goalInSight(root))
	elseif idle > cfg.BallDelay and manual <= 0 and not MatchCamera.hasBall() then
		local ball = getBall()
		local offset = ball and ball.Position - root.Position
		if offset and Vector3.new(offset.X, 0, offset.Z).Magnitude > 6 then
			bearing = math.atan2(-offset.X, -offset.Z)
		end
	end
	if bearing then
		follow.yaw += Steering.wrap(bearing - follow.yaw) * (1 - math.exp(-(charging and 7 or 3) * dt))
	end

	-- Pendant la charge, le corps se tourne vers sa cible
	humanoid.AutoRotate = not charging
	if charging and not root.Anchored and character:GetAttribute("Ragdolled") ~= true and humanoid.Health > 0 then
		local front = root.CFrame.LookVector
		if math.abs(Steering.wrap(math.atan2(-front.X, -front.Z) - follow.yaw)) > 0.02 then
			root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, follow.yaw, 0)
		end
	end
end

---------------------------------------------------------------- Image

-- La caméra ne passe pas derrière un mur ou une tribune (les parois invisibles ne comptent pas)
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local function unblocked(from, to)
	local ignore = { workspace.CurrentCamera }
	for _, name in { "Football", "Referees", "URF_Crowd", "URF_Bots" } do
		local folder = workspace:FindFirstChild(name)
		if folder then
			table.insert(ignore, folder)
		end
	end
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(ignore, other.Character)
		end
	end
	for _ = 1, 6 do
		rayParams.FilterDescendantsInstances = ignore
		local hit = workspace:Raycast(from, to - from, rayParams)
		if not hit then
			return to
		elseif hit.Instance.Transparency < 0.3 and hit.Instance.CanCollide then
			return hit.Position + (from - to).Unit * 0.6
		end
		table.insert(ignore, hit.Instance)
	end
	return to
end

MatchCamera.unblocked = unblocked

local function step(dt)
	local root, character = getRoot()
	if not root or not isPlaying() then
		if wasActive then
			wasActive, position = false, nil
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.AutoRotate = true
			end
		end
		return
	end
	local camera = workspace.CurrentCamera
	-- Apparition ou remise en jeu : la caméra repart derrière le joueur
	if not wasActive or not lastRoot or (root.Position - lastRoot).Magnitude > 25 then
		local front = root.CFrame.LookVector
		follow = Steering.new(math.atan2(-front.X, -front.Z))
		look, pitch, manual, idle, position = 0, 0, 0, 0, nil
	end
	wasActive, lastRoot = true, root.Position
	camera.CameraType = Enum.CameraType.Scriptable
	updateManual(dt)

	local head = character:FindFirstChild("Head")
	local ragdolled = character:GetAttribute("Ragdolled") == true
	local focus = ragdolled and head and head.Position - Vector3.new(0, 1.5, 0) or root.Position
	local yaw = follow.yaw + look
	local wanted = focus
		- Steering.direction(yaw) * distance
		+ Vector3.new(0, cfg.Height * distance / cfg.Distance - pitch * distance * 0.8, 0)
	wanted = unblocked(focus + Vector3.new(0, 2, 0), wanted)
	position = position and position:Lerp(wanted, 1 - math.exp(-14 * dt)) or wanted
	shake *= math.exp(-6 * dt)
	local t = os.clock() * 40
	camera.CFrame = CFrame.new(position)
		* CFrame.fromOrientation(
			cfg.Tilt + pitch + math.sin(t) * shake * 0.03,
			yaw + math.cos(t * 1.3) * shake * 0.03,
			math.sin(t * 0.7) * shake * 0.02
		)
	camera.Focus = CFrame.new(root.Position)
	camera.FieldOfView = player:GetAttribute("Setting_FieldOfView") or 70
end

function MatchCamera.start()
	if started or not RunService:IsClient() then
		return
	end
	started = true
	task.spawn(findControls)
	RunService:BindToRenderStep("URF_Steering", Enum.RenderPriority.Input.Value + 1, steer)
	RunService:BindToRenderStep("URF_MatchCamera", Enum.RenderPriority.Camera.Value + 1, step)

	UserInputService.InputBegan:Connect(function(input, processed)
		-- Glisser le doigt sur la droite de l'écran (la gauche est au joystick)
		if input.UserInputType == Enum.UserInputType.Touch and not processed and not lookTouch then
			if input.Position.X > workspace.CurrentCamera.ViewportSize.X * 0.4 then
				lookTouch, lastTouchPosition = input, input.Position
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == lookTouch then
			lookTouch = nil
		elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
			stick = Vector3.zero
		end
	end)
	UserInputService.InputChanged:Connect(function(input, processed)
		if input.KeyCode == Enum.KeyCode.Thumbstick2 then
			stick = input.Position
		elseif input.UserInputType == Enum.UserInputType.MouseWheel and not processed and wasActive then
			distance = math.clamp(distance - input.Position.Z * 1.5, cfg.MinDistance, cfg.MaxDistance)
		end
	end)
end

return MatchCamera
