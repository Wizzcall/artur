--[[
	MatchCamera (ModuleScript, client uniquement) — ReplicatedStorage/Modules/MatchCamera
	Caméra du match, démarrée par Controls :
	  - 3e personne derrière l'épaule, ou 1re personne (attribut local Setting_FirstPerson, touche V)
	  - libre, ou dirigée sur le ballon (attribut local Setting_BallCamera, touche C) :
	      sans le ballon elle se tourne vers lui ; avec le ballon elle se centre sur lui ;
	      un mouvement de souris reprend la main un court instant ; jamais pendant la charge d'un tir
	  - souris capturée pendant le jeu, libérée par un menu, une fenêtre, le chat, Alt, ou pour l'arbitre
	Tir et passe utilisent MatchCamera.aim() : direction ET hauteur. 100 % local, sans effet sur les règles.
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(script.Parent.Config)
local SkillDefinitions = require(script.Parent.SkillDefinitions)
local UIKit = require(script.Parent.UIKit)

local MatchCamera = {}

local player = Players.LocalPlayer
local cfg = Config.Camera
local NEUTRAL = SkillDefinitions.Height.NeutralPitch

local yaw, pitch = 0, NEUTRAL
local distance = cfg.Distance
local position = nil -- position lissée
local centred = 0 -- 0 = épaule, 1 = centrée sur le ballon
local hand = 0 -- temps pendant lequel le joueur garde la main sur la caméra ballon
local recentre = 0
local stick = Vector3.zero
local lastRoot = nil
local wasActive = false
local lookTouch, lastTouchPosition = nil, nil
local hiddenParts, hiddenRefresh = {}, 0
local shake = 0
local started = false
local purchasing = false -- fenêtre d'achat Robux ouverte : souris libre

local function shortest(angle)
	return math.atan2(math.sin(angle), math.cos(angle))
end

local function rotate(dx, dy)
	yaw -= dx
	pitch = math.clamp(pitch - dy, cfg.MinPitch, cfg.MaxPitch)
	if math.abs(dx) + math.abs(dy) > 0.002 then
		hand = cfg.HandTime
	end
end

local function getRoot()
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart"), character
end

local function getBall()
	local folder = workspace:FindFirstChild("Football")
	return folder and folder:FindFirstChild("Ball")
end

-- Direction regardée. Sur le terrain, l'inclinaison choisit aussi la hauteur du tir.
function MatchCamera.aim()
	if not wasActive then
		return workspace.CurrentCamera.CFrame.LookVector
	end
	return CFrame.fromOrientation(pitch, yaw, 0).LookVector
end

function MatchCamera.isFirstPerson()
	return player:GetAttribute("Setting_FirstPerson") == true
end

function MatchCamera.hasBall()
	local ball = getBall()
	return ball ~= nil and ball:GetAttribute("OwnerId") == player.UserId
end

-- Secousse (but, frappe puissante, choc) : amount de 0 à 1
function MatchCamera.shake(amount)
	shake = math.max(shake, amount)
end

-- Un doigt posé sur un bouton (TIR) dirige aussi la caméra
function MatchCamera.followTouch(inputObject)
	if inputObject and inputObject.UserInputType == Enum.UserInputType.Touch then
		lookTouch, lastTouchPosition = inputObject, inputObject.Position
	end
end

-- À appeler juste avant d'ouvrir une fenêtre d'achat ; la souris est reprise quand elle se ferme
function MatchCamera.purchaseStarted()
	purchasing = true
end

local function mouseWanted()
	return purchasing
		or player:GetAttribute("MenuOpen") == true
		or UIKit.isWindowOpen()
		or UserInputService:GetFocusedTextBox() ~= nil
		or UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt)
		or player:GetAttribute("Role") == "Referee"
end

local function updateMouse()
	if not UserInputService.MouseEnabled then
		return
	end
	local free = mouseWanted()
	local turning = free and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
	UserInputService.MouseBehavior = not free and Enum.MouseBehavior.LockCenter
		or turning and Enum.MouseBehavior.LockCurrentPosition
		or Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = free
	if not free or turning then
		local delta = UserInputService:GetMouseDelta()
		rotate(delta.X * cfg.MouseSpeed, delta.Y * cfg.MouseSpeed * 0.85)
	end
end

local function updateTouchAndStick(dt)
	if lookTouch then
		if
			lookTouch.UserInputState == Enum.UserInputState.End
			or lookTouch.UserInputState == Enum.UserInputState.Cancel
		then
			lookTouch = nil
		else
			local delta = lookTouch.Position - lastTouchPosition
			lastTouchPosition = lookTouch.Position
			rotate(delta.X * cfg.TouchSpeed, delta.Y * cfg.TouchSpeed * 0.8)
		end
	end
	if stick.Magnitude > 0.15 then
		rotate(stick.X * cfg.StickSpeed * dt, -stick.Y * cfg.StickSpeed * 0.6 * dt)
	end
end

-- Caméra ballon : se tourne vers le ballon quand on ne l'a pas
local function followBall(dt, root, charging)
	hand -= dt
	if player:GetAttribute("Setting_BallCamera") ~= true or hand > 0 or charging then
		return
	end
	local ball = getBall()
	if not ball then
		return
	end
	local ease = 1 - math.exp(-6 * dt)
	if ball:GetAttribute("OwnerId") == player.UserId then
		if recentre > 0 then -- on vient de prendre le ballon : visée remise à plat
			recentre -= dt
			pitch += (NEUTRAL - pitch) * ease
		end
		return
	end
	local offset = ball.Position - root.Position
	local flatDistance = Vector3.new(offset.X, 0, offset.Z).Magnitude
	if flatDistance < 3.5 then
		return
	end
	recentre = 0.6
	yaw += shortest(math.atan2(-offset.X, -offset.Z) - yaw) * ease * math.min(1, flatDistance / 12)
	local wanted = math.clamp(math.atan2(offset.Y - 1, flatDistance), -0.3, 0.2)
	pitch += (wanted - pitch) * ease
end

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

-- 1re personne : tête, cheveux et accessoires cachés pour soi seulement
local function hideHead(character, hidden, dt)
	hiddenRefresh -= dt
	if hiddenRefresh <= 0 then
		hiddenRefresh = 0.5
		hiddenParts = {}
		for _, descendant in character:GetDescendants() do
			if descendant:IsA("BasePart") or descendant:IsA("Decal") then
				local inAccessory = descendant:FindFirstAncestorOfClass("Accessory") ~= nil
				local isHead = descendant.Name == "Head"
					or descendant.Parent.Name == "Head"
					or descendant.Name == "Hair"
				if inAccessory or isHead then
					table.insert(hiddenParts, descendant)
				end
			end
		end
	end
	for _, part in hiddenParts do
		part.LocalTransparencyModifier = hidden and 1 or 0
	end
end

-- Le corps suit le regard en 1re personne et pendant la charge d'un tir
local function faceAim(root, character, facing)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	humanoid.AutoRotate = not facing
	if facing and not root.Anchored and humanoid.Health > 0 then
		local look = root.CFrame.LookVector
		if math.abs(shortest(math.atan2(-look.X, -look.Z) - yaw)) > 0.02 then
			root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
		end
	end
end

local function step(dt)
	local root, character = getRoot()
	local active = player:GetAttribute("InGame") == true and player:GetAttribute("MenuOpen") ~= true and root ~= nil
	if not active then
		if wasActive then
			wasActive = false
			position = nil
			if root then
				faceAim(root, character, false)
				hideHead(character, false, 1)
			end
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		end
		return
	end
	local camera = workspace.CurrentCamera
	-- Apparition ou remise en jeu : la caméra repart derrière le joueur
	if not wasActive or not lastRoot or (root.Position - lastRoot).Magnitude > 25 then
		local look = root.CFrame.LookVector
		yaw, pitch, position = math.atan2(-look.X, -look.Z), NEUTRAL, nil
	end
	wasActive, lastRoot = true, root.Position
	camera.CameraType = Enum.CameraType.Scriptable

	local charging = (player:GetAttribute("ShotCharge") or 0) > 0
	local ragdolled = character:GetAttribute("Ragdolled") == true
	updateMouse()
	updateTouchAndStick(dt)
	followBall(dt, root, charging)

	local head = character:FindFirstChild("Head")
	local first = MatchCamera.isFirstPerson() and not ragdolled and head ~= nil
	hideHead(character, first, dt)
	if not ragdolled then
		faceAim(root, character, first or charging)
	end

	local direction = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
	local right = Vector3.new(-direction.Z, 0, direction.X)
	local ballCentred = player:GetAttribute("Setting_BallCamera") == true and MatchCamera.hasBall() and not charging
	centred += ((ballCentred and 1 or 0) - centred) * math.min(1, dt * 7)
	local tilt
	if first then
		position = root.Position + Vector3.new(0, head.Position.Y - root.Position.Y + 0.2, 0) + direction * 0.9
		tilt = cfg.TiltFirst
	else
		local focus = ragdolled and head and head.Position - Vector3.new(0, 1.5, 0) or root.Position
		local wanted = focus
			- direction * distance
			+ right * cfg.Shoulder * (1 - centred)
			+ Vector3.new(0, cfg.Height + (distance - cfg.Distance) * 0.3 - (pitch - NEUTRAL) * cfg.PitchDrop, 0)
		wanted = unblocked(focus + Vector3.new(0, 2, 0), wanted)
		position = position and position:Lerp(wanted, 1 - math.exp(-16 * dt)) or wanted
		tilt = cfg.TiltThird - 0.12 * centred
	end
	shake *= math.exp(-6 * dt)
	local t = os.clock() * 40
	camera.CFrame = CFrame.new(position)
		* CFrame.fromOrientation(
			pitch + tilt + math.sin(t) * shake * 0.03,
			yaw + math.cos(t * 1.3) * shake * 0.03,
			math.sin(t * 0.7) * shake * 0.02
		)
	camera.Focus = CFrame.new(root.Position)
end

function MatchCamera.start()
	if started or not RunService:IsClient() then
		return
	end
	started = true
	MarketplaceService.PromptProductPurchaseFinished:Connect(function()
		purchasing = false
	end)
	RunService:BindToRenderStep("URF_MatchCamera", Enum.RenderPriority.Camera.Value + 1, step)

	UserInputService.InputBegan:Connect(function(input, processed)
		-- Glisser le doigt sur la moitié droite de l'écran (la gauche est au joystick)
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
