--[[
	BallManager (ModuleScript) — ServerScriptService/BallManager
	Le ballon appartient TOUJOURS au serveur (SetNetworkOwner(nil)) :
	un client ne peut ni le téléporter ni modifier sa vitesse.

	Le serveur gère :
	  - la création du ballon (Workspace.Football.Ball)
	  - la gravité réduite du ballon (VectorForce) et le freinage sol / air
	  - le ballon verrouillé au pied du porteur (perdu sur une frappe, un tacle ou une chute)
	  - les tirs et passes demandés par les clients, après validation
	  - le suivi des touches (dernier / avant-dernier toucheur → buteur, passeur)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Modules.Config)
local SkillDefinitions = require(ReplicatedStorage.Modules.SkillDefinitions)

local BallManager = {}

local Security, TeamManager, RagdollManager, Remotes, PlayerAttributes
local ball
local groundY = 0
local spawnPosition = Vector3.zero
local antiGravity

local kicksEnabled = true
local dribbleEnabled = true
local groundDragMultiplier = 1 -- météo : < 1 pluie (le ballon glisse), > 1 neige (freiné)
local kickWhitelist = nil -- nil = tout le monde ; sinon { [player] = true } (tirs au but)
local lastTouch = nil -- { player, teamKey, time, kind }
local previousTouch = nil
local kickCooldownUntil = {} -- [player] = os.clock()
local noDribbleUntil = {} -- [player] = os.clock()
local nextTouchAt = 0 -- cadence d'enregistrement des touches du porteur
local owner = nil -- joueur qui a le ballon au pied (verrouillé)
local passTarget = nil -- destinataire de la dernière passe : il peut contrôler un ballon rapide
local kickCount = 0

local kickedCallbacks = {}
local trailProvider = nil -- function(player) -> ColorSequence (cosmétique équipé)
local curve = nil -- { acceleration, expires } : frappe à effet en cours
local lastKick = { player = nil, time = 0 } -- dernier tireur (immunité au "ballon dans la tête")

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

-- Porteur du ballon. Pendant ce temps, le ballon traverse les joueurs (mais ni le sol, ni les murs, ni les poteaux).
local function setOwner(player)
	if owner == player or not ball then
		return
	end
	owner = player
	pcall(function()
		ball.CollisionGroup = player and "URF_BallHeld" or "URF_Ball"
	end)
	ball:SetAttribute("OwnerId", player and player.UserId or nil) -- lu par BallFX, le HUD et la caméra
end

-- Tourne une direction horizontale d'un angle aléatoire (imprécision)
local function deviate(direction, maxDegrees)
	local angle = math.rad((math.random() * 2 - 1) * maxDegrees)
	return CFrame.Angles(0, angle, 0):VectorToWorldSpace(direction)
end

local function setServerOwnership()
	if ball and not ball.Anchored then
		pcall(function()
			ball:SetNetworkOwner(nil)
		end)
	end
end

local function playSound(soundId, parent)
	if soundId == nil or soundId == "" then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = soundId
	sound.SoundGroup = game:GetService("SoundService"):FindFirstChild("URF_SFX")
	sound.Volume = 0.8
	sound.RollOffMaxDistance = 250
	sound.Parent = parent
	sound:Play()
	sound.Ended:Once(function()
		sound:Destroy()
	end)
end

local touchedCallbacks = {} -- callback(player, kind) quand un NOUVEAU joueur touche le ballon (hors-jeu)
local heldBy = nil -- gardien qui tient le ballon en main
local preKickHook = nil -- function(player) avant chaque frappe (le gardien relâche le ballon)
local passCallHook = nil -- function(player) : ce joueur demande le ballon
local handballReporter = nil -- function(player, hitPart, ballVelocity)

local ARM_PARTS = {
	LeftHand = true,
	RightHand = true,
	LeftLowerArm = true,
	RightLowerArm = true,
	LeftUpperArm = true,
	RightUpperArm = true,
	["Left Arm"] = true,
	["Right Arm"] = true,
}

local function registerTouch(player, kind)
	local now = os.clock()
	if lastTouch and lastTouch.player == player then
		lastTouch.time = now
		lastTouch.kind = kind or lastTouch.kind
		return
	end
	curve = nil -- dévié par un autre joueur : l'effet s'arrête
	previousTouch = lastTouch
	lastTouch = {
		player = player,
		teamKey = TeamManager.getTeamKey(player),
		time = now,
		kind = kind or "Touch",
	}
	for _, callback in touchedCallbacks do
		task.spawn(callback, player, lastTouch.kind)
	end
end

local function createBall()
	local folder = workspace:FindFirstChild("Football")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Football"
		folder.Parent = workspace
	end
	local old = folder:FindFirstChild("Ball")
	if old then
		old:Destroy()
	end

	local cfg = Config.Ball
	local part = Instance.new("Part")
	part.Name = "Ball"
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.one * cfg.Diameter
	part.Color = Color3.fromRGB(250, 250, 250)
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CustomPhysicalProperties = PhysicalProperties.new(cfg.Density, cfg.Friction, cfg.Elasticity, 1, 1)
	part.Position = spawnPosition

	-- Contour noir : rend le ballon lisible de loin
	local outline = Instance.new("Highlight")
	outline.FillTransparency = 1
	outline.OutlineColor = Color3.fromRGB(20, 20, 20)
	outline.OutlineTransparency = 0.2
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Parent = part

	-- Gravité réduite : force verticale constante qui compense une partie du poids
	local attachment = Instance.new("Attachment")
	attachment.Parent = part
	antiGravity = Instance.new("VectorForce")
	antiGravity.Attachment0 = attachment
	antiGravity.RelativeTo = Enum.ActuatorRelativeTo.World
	antiGravity.ApplyAtCenterOfMass = true
	antiGravity.Parent = part

	pcall(function()
		part.CollisionGroup = "URF_Ball" -- l'arbitre traverse le ballon (groupes créés par RefereeManager)
	end)
	part.Parent = folder
	antiGravity.Force = Vector3.new(0, part.AssemblyMass * workspace.Gravity * (1 - cfg.GravityScale), 0)

	part.Touched:Connect(function(hit)
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and TeamManager.fromCharacter(character)
		-- Arbitre et spectateurs (sans équipe) n'interagissent pas avec le ballon
		if not player or not TeamManager.getTeamKey(player) or heldBy or owner then
			return
		end
		if kicksEnabled then
			registerTouch(player, "Touch")
			-- Main : le ballon touche un bras ou une main
			if handballReporter and ARM_PARTS[hit.Name] and not TeamManager.isBot(player) then
				handballReporter(player, hit, part.AssemblyLinearVelocity)
			end
		end
		-- Frappe violente reçue dans le corps → le joueur est renversé
		local knock = Config.Actions.BallKnock
		local velocity = part.AssemblyLinearVelocity
		local justKickedIt = lastKick.player == player and os.clock() - lastKick.time < 0.5
		-- Équilibre : il faut une frappe plus forte pour renverser, et on se relève plus vite
		local threshold = knock.MinSpeed * PlayerAttributes.scale(player, "Balance", 0.9, 1.25)
		if velocity.Magnitude >= threshold and not justKickedIt and not RagdollManager.isRagdolled(player) then
			local push = velocity.Unit * knock.Knock + Vector3.new(0, knock.Lift, 0)
			local duration = knock.Duration * PlayerAttributes.scale(player, "Balance", 1.15, 0.8)
			RagdollManager.ragdoll(player, push, nil, duration, "Ball")
		end
	end)

	return part
end

-- Cherche le coéquipier le mieux placé dans le cône de passe
local function findPassTarget(passer, teamKey, origin, direction)
	local cfg = Config.Kick.Pass
	local cosLimit = math.cos(math.rad(cfg.AssistAngle))
	local best, bestScore, bestPlayer = nil, -math.huge, nil
	for _, mate in TeamManager.getSquad(teamKey) do
		if mate ~= passer then
			local _, _, root = Security.getAliveCharacter(mate)
			if root then
				local offset = flat(root.Position - origin)
				local distance = offset.Magnitude
				if distance > 4 and distance <= cfg.AssistRange then
					local alignment = offset.Unit:Dot(direction)
					if alignment >= cosLimit then
						-- privilégie l'alignement, puis la proximité
						local score = alignment * 2 - distance / cfg.AssistRange
						if score > bestScore then
							best, bestScore, bestPlayer = root, score, mate
						end
					end
				end
			end
		end
	end
	return best, bestPlayer
end

-- Frappe ou passe : mêmes règles pour un vrai joueur et un joueur ordinateur. Renvoie true si le ballon part.
local function kick(player, kind, power, aim, spin)
	-- Le gardien qui tient le ballon le relâche pour frapper / relancer
	if preKickHook then
		preKickHook(player)
	end
	-- 3. État du jeu
	if not kicksEnabled or ball.Anchored then
		return false
	end
	if kickWhitelist and not kickWhitelist[player] then
		return false
	end
	local now = os.clock()
	if (kickCooldownUntil[player] or 0) > now then
		return false
	end
	local _, _, root = Security.getAliveCharacter(player)
	local teamKey = TeamManager.getTeamKey(player)
	if not root or not teamKey or RagdollManager.isRagdolled(player) then
		return false
	end
	-- 4. Distance vérifiée avec les positions serveur (avec marge pour le lag)
	local offset = ball.Position - root.Position
	if flat(offset).Magnitude > Config.Kick.Range then
		return false
	end
	if offset.Y < Config.Kick.VerticalMin or offset.Y > Config.Kick.VerticalMax then
		return false
	end

	-- 5. Calcul du tir : c'est le serveur qui décide de la vitesse finale
	power = math.clamp(power, 0, 1)
	aim = aim.Unit
	local direction = flat(aim)
	if direction.Magnitude < 0.05 then
		direction = flat(root.CFrame.LookVector)
	end
	direction = direction.Unit
	local pitch = math.clamp(aim.Y, Config.Kick.MinPitch, Config.Kick.MaxPitch)
	local level = SkillDefinitions.shotLevel(aim.Y)
	passTarget = nil

	local velocity
	local curveAcceleration = nil
	if kind == "Shot" then
		local cfg = Config.Kick.Shot
		-- Puissance : vitesse max ; Précision : déviation (plus forte quand on frappe fort)
		local speedScale = PlayerAttributes.scale(player, "Power", 0.92, 1.08)
		local spread = PlayerAttributes.scale(player, "Accuracy", 5.5, 0.6) * (0.35 + 0.65 * power)
		direction = deviate(direction, spread)
		local extraLift = (math.random() * 2 - 1) * PlayerAttributes.scale(player, "Accuracy", 5, 0.5) * power
		-- Hauteur (caméra) et effet : même calcul que l'aperçu de trajectoire du tireur
		velocity, curveAcceleration =
			SkillDefinitions.computeShot(cfg, direction, power, level, spin or 0, speedScale, extraLift)
	else
		local cfg = Config.Kick.Pass
		local speed = cfg.Speed
		local target, mate = findPassTarget(player, teamKey, ball.Position, direction)
		if target then
			passTarget = mate
			local predicted = target.Position + flat(target.AssemblyLinearVelocity) * cfg.LeadTime
			local toTarget = flat(predicted - ball.Position)
			if toTarget.Magnitude > 1 then
				direction = toTarget.Unit
				speed = math.clamp(toTarget.Magnitude * cfg.DistanceFactor + 20, cfg.MinSpeed, cfg.MaxSpeed)
			end
		end
		-- Contrôle : passes plus justes
		direction = deviate(direction, PlayerAttributes.scale(player, "Control", 3.5, 0.3))
		velocity = direction * speed + Vector3.new(0, cfg.Lift + math.max(pitch, 0) * cfg.PitchLift, 0)
	end

	-- 6. Tête ou reprise de volée selon la hauteur du ballon
	local touchKind = kind
	local heightAboveGround = ball.Position.Y - groundY
	if offset.Y >= Config.Kick.Header.MinOffset then
		local cfg = Config.Kick.Header
		-- Détente : têtes plus puissantes
		local horizontal = flat(velocity) * cfg.SpeedFactor * PlayerAttributes.scale(player, "Jump", 0.9, 1.12)
		velocity = horizontal + Vector3.new(0, cfg.Lift + math.max(pitch, 0) * cfg.PitchLift, 0)
		touchKind = "Header"
	elseif heightAboveGround >= Config.Kick.Volley.MinHeight and kind == "Shot" then
		local cfg = Config.Kick.Volley
		velocity = flat(velocity) * cfg.SpeedFactor + Vector3.new(0, velocity.Y * cfg.LiftFactor, 0)
		touchKind = "Volley"
	end

	kickCooldownUntil[player] = now + Config.Kick.Cooldown
	noDribbleUntil[player] = now + Config.Kick.NoDribbleAfterKick

	setOwner(nil)
	setServerOwnership()
	ball.AssemblyLinearVelocity = velocity
	ball.AssemblyAngularVelocity = direction:Cross(Vector3.yAxis) * (-velocity.Magnitude * 0.15)
	registerTouch(player, touchKind)
	curve = curveAcceleration
			and touchKind == "Shot"
			and { acceleration = curveAcceleration, expires = now + SkillDefinitions.Curve.ReturnTime * 1.3 }
		or nil
	lastKick.player, lastKick.time = player, now
	-- Cosmétique : la traînée prend les couleurs du tireur (attribut répliqué, lu par BallFX)
	if trailProvider then
		ball:SetAttribute("TrailColors", trailProvider(player))
	end
	playSound(Config.Sounds.Kick, ball)
	-- Effets et animation de frappe chez tous les joueurs (MatchFX, BodyMotion)
	kickCount += 1
	ball:SetAttribute("Kick", string.format("%d;%d;%s;%.2f", kickCount, player.UserId, touchKind, power))
	if touchKind == "Header" or touchKind == "Volley" then
		Remotes.notify(player, "Action", { kind = touchKind })
	end

	for _, callback in kickedCallbacks do
		task.spawn(callback, player, touchKind, power, kind)
	end
	return true
end

local function onKickRequest(player, kind, power, aim, spin)
	-- 1. Débit : 8 requêtes max d'affilée, 5/s en continu
	if not Security.allow(player, "KickBall", 5, 8) then
		return
	end
	-- 2. Types et valeurs
	if kind ~= "Shot" and kind ~= "Pass" then
		Security.flag(player, "KickBall: kind invalide")
		return
	end
	if not Security.isFiniteNumber(power) then
		Security.flag(player, "KickBall: power invalide")
		return
	end
	if not Security.isFiniteVector3(aim) or aim.Magnitude < 0.05 then
		Security.flag(player, "KickBall: aim invalide")
		return
	end
	if spin ~= nil and not Security.isFiniteNumber(spin) then
		Security.flag(player, "KickBall: effet invalide")
		return
	end
	-- Sans le ballon, la touche PASSE le demande au coéquipier ordinateur qui l'a
	if kind == "Pass" and owner and owner ~= player and TeamManager.isBot(owner) then
		if TeamManager.getTeamKey(owner) == TeamManager.getTeamKey(player) and passCallHook then
			passCallHook(player)
		end
		return
	end
	kick(player, kind, power, aim, spin)
end

---------------------------------------------------------------- Ballon verrouillé au pied

-- Joueur en état de garder ou de prendre le ballon : renvoie son HumanoidRootPart
local function controller(player, now)
	if (noDribbleUntil[player] or 0) > now or (kickWhitelist and not kickWhitelist[player]) then
		return nil
	end
	local _, _, root = Security.getAliveCharacter(player)
	if not root or not TeamManager.getTeamKey(player) or RagdollManager.isRagdolled(player) then
		return nil
	end
	return root
end

-- Le ballon libre est pris par le joueur le plus proche, s'il ne file pas trop vite
local function tryCapture(now, ballPos, ballVel)
	local cfg = Config.Dribble
	if ballPos.Y - groundY > Config.Ball.Diameter / 2 + 1.5 then
		return -- ballon en l'air : tête, volée ou contrôle après le rebond
	end
	local speed = flat(ballVel).Magnitude
	local best, bestDistance = nil, math.huge
	for _, player in TeamManager.getEveryone() do
		local root = controller(player, now)
		if root then
			local offset = ballPos - root.Position
			local distance = flat(offset).Magnitude
			-- Contrôle : ballon capté de plus loin
			local radius = cfg.Radius * PlayerAttributes.scale(player, "Control", 0.92, 1.08)
			local limit = passTarget == player and cfg.PassCaptureSpeed or cfg.CaptureSpeed
			if distance <= radius and offset.Y > -6 and offset.Y < 1 and speed <= limit and distance < bestDistance then
				best, bestDistance = player, distance
			end
		end
	end
	if best then
		passTarget = nil
		setOwner(best)
		registerTouch(best, "Dribble")
		nextTouchAt = now + cfg.Interval
	end
end

--[[
	Porteur du ballon : le serveur ramène le ballon devant son pied à chaque image. Il ne le perd que s'il frappe,
	s'il est taclé, renversé, ou si le ballon s'éloigne trop. Renvoie true si le ballon est tenu.
	(BallFX dessine le ballon exactement au pied chez chaque joueur : aucun retard visible dû au réseau.)
]]
local function updateOwner(now, ballPos, ballVel)
	local cfg = Config.Dribble
	local root = controller(owner, now)
	if not root or flat(ballPos - root.Position).Magnitude > cfg.ReleaseDistance then
		setOwner(nil)
		return false
	end
	local forward = flat(root.CFrame.LookVector)
	forward = forward.Magnitude > 0.05 and forward.Unit or Vector3.xAxis
	local playerVelocity = flat(root.AssemblyLinearVelocity)
	local target = flat(root.Position) + forward * (cfg.Lead + playerVelocity.Magnitude * cfg.LeadPerSpeed)
	local horizontal = playerVelocity + (target - flat(ballPos)) * cfg.Stiffness
	ball.AssemblyLinearVelocity = Vector3.new(horizontal.X, math.min(ballVel.Y, 0), horizontal.Z)
	ball.AssemblyAngularVelocity = Vector3.yAxis:Cross(horizontal) / (Config.Ball.Diameter / 2)
	if now >= nextTouchAt then
		nextTouchAt = now + cfg.Interval
		registerTouch(owner, "Dribble")
	end
	return true
end

function BallManager.init(fieldInfo, remotes, security, teamManager, ragdollManager, playerAttributes)
	Security = security
	TeamManager = teamManager
	RagdollManager = ragdollManager
	Remotes = remotes
	PlayerAttributes = playerAttributes
	groundY = fieldInfo.GroundY
	spawnPosition = fieldInfo.BallSpawn
	ball = createBall()
	setServerOwnership()

	remotes.KickBall.OnServerEvent:Connect(onKickRequest)

	Players.PlayerRemoving:Connect(BallManager.forget)
end

-- Joueur parti : plus aucune référence à lui
function BallManager.forget(player)
	kickCooldownUntil[player] = nil
	noDribbleUntil[player] = nil
	if owner == player then
		setOwner(nil)
	end
	if passTarget == player then
		passTarget = nil
	end
	if lastTouch and lastTouch.player == player then
		lastTouch.player = nil
	end
	if previousTouch and previousTouch.player == player then
		previousTouch.player = nil
	end
end

function BallManager.step(dt)
	if not ball or ball.Anchored or not ball.Parent then
		return
	end
	local now = os.clock()
	local pos = ball.Position
	local vel = ball.AssemblyLinearVelocity

	-- Sécurité : ballon sorti du stade ou tombé sous la carte
	local f = Config.Field
	if
		pos.Y < groundY - 20
		or math.abs(pos.X - f.Center.X) > f.Length / 2 + 40
		or math.abs(pos.Z - f.Center.Z) > f.Width / 2 + 40
	then
		BallManager.reset()
		return
	end

	if kicksEnabled and dribbleEnabled then
		if owner and updateOwner(now, pos, vel) then
			return
		elseif not owner then
			tryCapture(now, pos, vel)
		end
	elseif owner then
		setOwner(nil)
	end

	if curve then
		if now < curve.expires then
			vel += curve.acceleration * dt
		else
			curve = nil
		end
	end

	-- Freinage : le moteur physique Roblox n'a pas de résistance au roulement
	local grounded = pos.Y - groundY <= Config.Ball.Diameter / 2 + 0.35
	local drag = grounded and Config.Ball.GroundDrag * groundDragMultiplier or Config.Ball.AirDrag
	local factor = math.exp(-drag * dt)
	local horizontal = flat(vel) * factor
	if grounded and horizontal.Magnitude < 0.25 then
		horizontal = Vector3.zero
	end
	if horizontal.Magnitude > Config.Ball.MaxSpeed then
		horizontal = horizontal.Unit * Config.Ball.MaxSpeed
	end
	ball.AssemblyLinearVelocity = Vector3.new(horizontal.X, vel.Y, horizontal.Z)
	if grounded then
		ball.AssemblyAngularVelocity *= factor
	end
end

function BallManager.reset(position)
	if not ball then
		return
	end
	setOwner(nil)
	passTarget = nil
	ball.Anchored = true
	ball.AssemblyLinearVelocity = Vector3.zero
	ball.AssemblyAngularVelocity = Vector3.zero
	ball.CFrame = CFrame.new(position or spawnPosition)
	lastTouch, previousTouch = nil, nil
	heldBy = nil
	curve = nil
end

---------------------------------------------------------------- Gardien : ballon en main

function BallManager.hold(player)
	if not ball then
		return
	end
	setOwner(nil)
	heldBy = player
	ball.Anchored = true
	ball.AssemblyLinearVelocity = Vector3.zero
	ball.AssemblyAngularVelocity = Vector3.zero
	registerTouch(player, "Catch")
	kickWhitelist = { [player] = true }
end

function BallManager.moveHeld(cframe)
	if ball and heldBy then
		ball.CFrame = cframe
	end
end

function BallManager.release(velocity)
	if not ball or not heldBy then
		return
	end
	heldBy = nil
	kickWhitelist = nil
	ball.Anchored = false
	setServerOwnership()
	ball.AssemblyLinearVelocity = velocity or Vector3.zero
end

function BallManager.getHolder()
	return heldBy
end

function BallManager.setPreKickHook(hook)
	preKickHook = hook
end

function BallManager.setPassCallHook(hook)
	passCallHook = hook
end

-- Joueurs ordinateur (BotManager) : passe par exactement les mêmes contrôles que les vrais joueurs
function BallManager.kick(player, kind, power, aim, spin)
	return kick(player, kind, power, aim, spin)
end

function BallManager.setHandballReporter(reporter)
	handballReporter = reporter
end

function BallManager.onTouched(callback)
	table.insert(touchedCallbacks, callback)
end

-- frozen = true : ballon immobile (coup d'envoi). false : ballon libre.
function BallManager.setFrozen(frozen)
	if not ball then
		return
	end
	setOwner(nil)
	ball.Anchored = frozen
	if not frozen then
		setServerOwnership()
	end
end

function BallManager.setKicksEnabled(enabled)
	kicksEnabled = enabled
end

-- Contact "physique" décidé par le serveur (tacle, plongeon) : impose une vitesse au ballon
function BallManager.applyTouch(player, velocity, kind)
	if not ball or ball.Anchored or not kicksEnabled then
		return false
	end
	setOwner(nil)
	passTarget = nil
	setServerOwnership()
	curve = nil
	ball.AssemblyLinearVelocity = velocity
	registerTouch(player, kind)
	lastKick.player, lastKick.time = player, os.clock()
	noDribbleUntil[player] = os.clock() + Config.Kick.NoDribbleAfterKick
	return true
end

-- Le joueur peut-il jouer le ballon ici et maintenant ? (dribble, tacle debout, geste spécial)
function BallManager.canPlay(player, root, range, maxHeight)
	if not ball or ball.Anchored or heldBy or not kicksEnabled or (kickWhitelist and not kickWhitelist[player]) then
		return false
	end
	local offset = ball.Position - root.Position
	return flat(offset).Magnitude <= (range or Config.Kick.Range)
		and offset.Y >= Config.Kick.VerticalMin
		and offset.Y <= (maxHeight or 1.5)
end

-- Empêche (ou réautorise avec 0) la conduite de balle automatique pendant un court instant
function BallManager.blockDribble(player, seconds)
	noDribbleUntil[player] = os.clock() + seconds
end

-- nil = tout le monde peut frapper ; { [player] = true } = seulement ces joueurs
function BallManager.setKickWhitelist(whitelist)
	kickWhitelist = whitelist
end

function BallManager.setTrailProvider(provider)
	trailProvider = provider
end

function BallManager.setGroundDragMultiplier(multiplier)
	groundDragMultiplier = multiplier
end

function BallManager.setDribbleEnabled(enabled)
	dribbleEnabled = enabled
end

-- Nouveau terrain (changement de mode) : nouveau point de remise en jeu
function BallManager.setField(fieldInfo)
	groundY = fieldInfo.GroundY
	spawnPosition = fieldInfo.BallSpawn
end

-- Place le ballon devant un joueur (Entraînement / Free Play)
function BallManager.placeInFrontOf(root)
	if not ball then
		return
	end
	local forward = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	forward = forward.Magnitude > 0.05 and forward.Unit or Vector3.xAxis
	local position = root.Position + forward * 4
	position = Vector3.new(position.X, groundY + Config.Ball.Diameter / 2 + 0.3, position.Z)
	setOwner(nil)
	ball.Anchored = false
	ball.CFrame = CFrame.new(position)
	ball.AssemblyLinearVelocity = Vector3.zero
	ball.AssemblyAngularVelocity = Vector3.zero
	setServerOwnership()
end

function BallManager.areKicksEnabled()
	return kicksEnabled
end

function BallManager.getBall()
	return ball
end

-- Joueur qui a le ballon verrouillé au pied (nil si personne)
function BallManager.getOwner()
	return owner
end

-- Destinataire de la passe en cours (nil sinon)
function BallManager.getPassTarget()
	return passTarget
end

function BallManager.getTouches()
	return lastTouch, previousTouch
end

function BallManager.onKicked(callback)
	table.insert(kickedCallbacks, callback)
end

return BallManager
