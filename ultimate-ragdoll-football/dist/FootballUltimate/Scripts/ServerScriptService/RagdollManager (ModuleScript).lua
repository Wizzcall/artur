--[[
	RagdollManager (ModuleScript) — ServerScriptService/RagdollManager
	Transforme un personnage (R15 ou R6) en ragdoll physique, puis le remet debout.

	Fonctionnement :
	  1. Chaque Motor6D (sauf la liaison HumanoidRootPart ↔ torse) est désactivé et remplacé
	     par une BallSocketConstraint avec limites d'angle (le corps reste crédible).
	  2. Des "colliders" invisibles sont soudés à chaque membre : le Humanoid ne peut pas
	     désactiver leurs collisions, donc les membres ne traversent jamais la pelouse.
	  3. Le SERVEUR prend la propriété réseau du corps pendant le ragdoll :
	     l'impulsion est appliquée par le serveur, identique pour tous, impossible à annuler par un tricheur.
	  4. À la fin, les Motor6D sont réactivés, le personnage est redressé et rendu à son joueur.

	Le client est prévenu par l'attribut "Ragdolled" du personnage (voir RagdollClient).
	Tout ce que crée le ragdoll est détruit à la fin : aucun objet ne s'accumule.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Modules.Config)

local RagdollManager = {}

-- Limites d'angle par articulation (degrés). Clé = nom du Motor6D.
local JOINT_LIMITS = {
	Neck = { cone = 35, twist = 40 },
	Waist = { cone = 25, twist = 25 },
	LeftShoulder = { cone = 85, twist = 60 },
	RightShoulder = { cone = 85, twist = 60 },
	["Left Shoulder"] = { cone = 85, twist = 60 },
	["Right Shoulder"] = { cone = 85, twist = 60 },
	LeftElbow = { cone = 70, twist = 5 },
	RightElbow = { cone = 70, twist = 5 },
	LeftWrist = { cone = 30, twist = 15 },
	RightWrist = { cone = 30, twist = 15 },
	LeftHip = { cone = 55, twist = 25 },
	RightHip = { cone = 55, twist = 25 },
	["Left Hip"] = { cone = 55, twist = 25 },
	["Right Hip"] = { cone = 55, twist = 25 },
	LeftKnee = { cone = 70, twist = 5 },
	RightKnee = { cone = 70, twist = 5 },
	LeftAnkle = { cone = 25, twist = 10 },
	RightAnkle = { cone = 25, twist = 10 },
}
local DEFAULT_LIMIT = { cone = 40, twist = 25 }

local rigs = {} -- [player] = rig actif
local changedCallbacks = {}

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function getBodyParts(character)
	local parts = {}
	for _, child in character:GetChildren() do
		if child:IsA("BasePart") then
			table.insert(parts, child)
		end
	end
	return parts
end

local function setOwner(parts, owner)
	for _, part in parts do
		pcall(function()
			part:SetNetworkOwner(owner)
		end)
	end
end

local function noCollide(folder, a, b)
	if a and b and a ~= b then
		local constraint = Instance.new("NoCollisionConstraint")
		constraint.Part0 = a
		constraint.Part1 = b
		constraint.Parent = folder
	end
end

local function fireChanged(player, ragdolled, reason)
	for _, callback in changedCallbacks do
		task.spawn(callback, player, ragdolled, reason)
	end
end

function RagdollManager.isRagdolled(player)
	return rigs[player] ~= nil
end

function RagdollManager.getReason(player)
	local rig = rigs[player]
	return rig and rig.reason or nil
end

function RagdollManager.getElapsed(player)
	local rig = rigs[player]
	return rig and (os.clock() - rig.startTime) or 0
end

-- Callback(player, ragdolled: boolean, reason: string)
function RagdollManager.onChanged(callback)
	table.insert(changedCallbacks, callback)
end

--[[
	Met le joueur au sol.
	  velocity : Vector3 appliqué à tout le corps (impulsion)
	  spin     : Vector3 vitesse angulaire appliquée au torse (ou nil)
	  duration : secondes avant de se relever
	  reason   : "Tackle", "Dive", "Bump", "Ball", "Manual", "Celebrate", "Tackled"...
	Renvoie true si le ragdoll a démarré.
]]
function RagdollManager.ragdoll(player, velocity, spin, duration, reason)
	if rigs[player] then
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then
		return false
	end

	local folder = Instance.new("Folder")
	folder.Name = "RagdollRig"

	local rig = {
		character = character,
		humanoid = humanoid,
		root = root,
		folder = folder,
		motors = {},
		attachments = {},
		reason = reason,
		startTime = os.clock(),
		rootCollide = root.CanCollide,
	}

	-- 1. Colliders soudés aux membres
	local colliders = {}
	local parts = getBodyParts(character)
	for _, part in parts do
		if part ~= root then
			local collider = Instance.new("Part")
			collider.Name = "Collider_" .. part.Name
			collider.Size = Vector3.new(
				math.max(part.Size.X * 0.85, 0.4),
				math.max(part.Size.Y * 0.9, 0.4),
				math.max(part.Size.Z * 0.85, 0.4)
			)
			collider.CFrame = part.CFrame
			collider.Transparency = 1
			collider.Massless = true
			collider.CanQuery = false
			collider.CanTouch = false
			collider.CanCollide = true
			collider.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.55, 0.1, 1, 1)
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = collider
			weld.Part1 = part
			weld.Parent = collider
			collider.Parent = folder
			colliders[part] = collider
		end
	end

	-- 2. Motor6D → BallSocketConstraint
	for _, motor in character:GetDescendants() do
		if motor:IsA("Motor6D") and motor.Enabled and motor.Part0 and motor.Part1 then
			local isRootJoint = motor.Part0 == root or motor.Part1 == root
			if not isRootJoint then
				local a0 = Instance.new("Attachment")
				a0.Name = "RagdollAttachment"
				a0.CFrame = motor.C0
				a0.Parent = motor.Part0
				local a1 = Instance.new("Attachment")
				a1.Name = "RagdollAttachment"
				a1.CFrame = motor.C1
				a1.Parent = motor.Part1
				table.insert(rig.attachments, a0)
				table.insert(rig.attachments, a1)

				local limit = JOINT_LIMITS[motor.Name] or DEFAULT_LIMIT
				local socket = Instance.new("BallSocketConstraint")
				socket.Name = "Socket_" .. motor.Name
				socket.Attachment0 = a0
				socket.Attachment1 = a1
				socket.LimitsEnabled = true
				socket.UpperAngle = limit.cone
				socket.TwistLimitsEnabled = true
				socket.TwistLowerAngle = -limit.twist
				socket.TwistUpperAngle = limit.twist
				socket.MaxFrictionTorque = 4
				socket.Parent = folder

				local p0, p1 = motor.Part0, motor.Part1
				noCollide(folder, p0, p1)
				noCollide(folder, colliders[p0], p1)
				noCollide(folder, p0, colliders[p1])
				noCollide(folder, colliders[p0], colliders[p1])

				motor.Enabled = false
				table.insert(rig.motors, motor)
			end
		end
	end

	folder.Parent = character
	root.CanCollide = false

	-- 3. Le serveur prend le corps, change l'état du Humanoid et applique l'impulsion
	setOwner(parts, nil)
	humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	character:SetAttribute("Ragdolled", true)

	for _, part in parts do
		part.AssemblyLinearVelocity = velocity
	end
	if spin then
		local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
		if torso then
			torso.AssemblyAngularVelocity = spin
		end
	end

	rigs[player] = rig
	fireChanged(player, true, reason)

	local thisRig = rig
	task.delay(math.min(duration, Config.Ragdoll.MaxDuration), function()
		if rigs[player] == thisRig then
			RagdollManager.recover(player)
		end
	end)
	return true
end

-- Relève le joueur
function RagdollManager.recover(player)
	local rig = rigs[player]
	if not rig then
		return
	end
	rigs[player] = nil

	local character = rig.character
	if character.Parent then
		local root = rig.root
		local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso") or root
		local look = flat(torso.CFrame.LookVector)
		if look.Magnitude < 0.1 then
			look = flat(root.CFrame.LookVector)
		end
		if look.Magnitude < 0.1 then
			look = Vector3.xAxis
		end

		-- Redressement au-dessus du torse, jamais sous la pelouse
		local minY = Config.Field.Center.Y + 3
		local base = torso.Position
		local standPosition = Vector3.new(base.X, math.max(base.Y + Config.Ragdoll.GetUpHeight, minY), base.Z)

		for _, motor in rig.motors do
			if motor.Parent then
				motor.Enabled = true
			end
		end
		rig.folder:Destroy()
		for _, attachment in rig.attachments do
			attachment:Destroy()
		end

		root.CanCollide = rig.rootCollide
		root.CFrame = CFrame.lookAt(standPosition, standPosition + look.Unit)
		for _, part in getBodyParts(character) do
			part.AssemblyLinearVelocity = Vector3.zero
			part.AssemblyAngularVelocity = Vector3.zero
		end

		if rig.humanoid.Parent and rig.humanoid.Health > 0 then
			rig.humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
		character:SetAttribute("Ragdolled", false)
		-- Le joueur reprend le contrôle (propriété réseau rendue au client)
		pcall(function()
			-- Un joueur ordinateur (table) reste simulé par le serveur
			root:SetNetworkOwner(typeof(player) == "Instance" and player or nil)
		end)
	end

	fireChanged(player, false, rig.reason)
end

function RagdollManager.recoverAll()
	for player in rigs do
		RagdollManager.recover(player)
	end
end

function RagdollManager.init()
	local function onCharacter(_player, character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid then
			humanoid.BreakJointsOnDeath = false
			humanoid.RequiresNeck = false
		end
	end

	local function onPlayer(player)
		player.CharacterAdded:Connect(function(character)
			-- Ancien rig : le personnage a été remplacé
			if rigs[player] then
				rigs[player] = nil
				fireChanged(player, false, "Respawn")
			end
			onCharacter(player, character)
		end)
		if player.Character then
			task.spawn(onCharacter, player, player.Character)
		end
	end

	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		rigs[player] = nil
	end)
end

return RagdollManager
