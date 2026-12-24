--[[
	BodyAnimator (LocalScript) — StarterPlayer/StarterPlayerScripts/BodyAnimator
	Fait bouger tous les footballeurs, joueurs ordinateur et arbitres avec BodyMotion et Poses, image par image.
	100 % visuel : lit la vitesse et les attributs décidés par le serveur, n'envoie rien.
	  Kick (ballon)            : frappe ou passe        Pose / PoseCount (personnage) : célébration, animation
	  SkillMove (joueur)       : tacle debout           ArmUp (arbitre)               : bras levé
	  ShotCharge (attribut local) : jambe armée         Ragdolled                     : le corps est à la physique
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Actors = require(Modules:WaitForChild("Actors"))
local BodyMotion = require(Modules:WaitForChild("BodyMotion"))
local BodyRig = require(Modules:WaitForChild("BodyRig"))
local Config = require(Modules:WaitForChild("Config"))
local Poses = require(Modules:WaitForChild("Poses"))

local player = Players.LocalPlayer
local ball = workspace:WaitForChild("Football"):WaitForChild("Ball")

local bodies = setmetatable({}, { __mode = "k" }) -- [personnage] = suivi

local function track(character)
	local body = bodies[character]
	if not body then
		body = {
			phase = math.random() * 6,
			seed = math.random() * 60,
			speed = 0,
			turning = 0,
			airborne = 0,
			charge = 0,
			joints = {},
			poseCount = 0, -- une pose demandée juste avant l'arrivée du personnage est jouée aussi
		}
		bodies[character] = body
	end
	-- Les membres peuvent arriver après le personnage
	if not body.ready then
		local count = 0
		for name, info in BodyRig.Joints do
			local part = character:FindFirstChild(info.part)
			local motor = part and part:FindFirstChild(name)
			if motor and motor:IsA("Motor6D") then
				body.joints[name] = motor
				count += 1
			end
		end
		body.ready = count >= 14
	end
	return body
end

local function gesture(character, name)
	if character then
		local body = track(character)
		body.gesture, body.gestureStart = name, os.clock()
	end
end

ball:GetAttributeChangedSignal("Kick"):Connect(function()
	local userId, kind = string.match(ball:GetAttribute("Kick") or "", "^%d+;(%-?%d+);(%w+);")
	local kicker = userId and Actors.byUserId(tonumber(userId))
	if kicker and kind ~= "Header" then
		gesture(kicker.Character, kind == "Pass" and "Pass" or "Shot")
	end
end)

local function onActor(actor)
	actor:GetAttributeChangedSignal("SkillMove"):Connect(function()
		if string.match(actor:GetAttribute("SkillMove") or "", "^StandTackle#") then
			gesture(actor.Character, "Lunge")
		end
	end)
end
Players.PlayerAdded:Connect(onActor)
for _, other in Players:GetPlayers() do
	onActor(other)
end
Actors.onBot(onActor)

-- Célébration ou animation demandée au serveur : pose et intensité, ou nil
local function currentPose(character, body, now)
	local count = character:GetAttribute("PoseCount") or 0
	if count ~= body.poseCount then
		body.poseCount, body.poseStart, body.poseName = count, now, character:GetAttribute("Pose")
	end
	if not body.poseName then
		return nil
	end
	local length = Poses.length(body.poseName, Config.Actions.Celebrate.Moves)
	local t = now - body.poseStart
	if t >= length then
		body.poseName = nil
		return nil
	end
	return Poses.get(body.poseName, t), math.min(t / 0.2, (length - t) / 0.25, 1)
end

local ARM_UP = CFrame.Angles(math.rad(168), 0, 0.12)

local function animate(character, actor, dt, now)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or character:GetAttribute("Ragdolled") == true then
		return
	end
	local body = track(character)
	if not body.ready then
		return
	end
	local velocity, look = root.AssemblyLinearVelocity, root.CFrame.LookVector
	local flat = Vector3.new(velocity.X, 0, velocity.Z)
	local ease = math.min(1, dt * 10)
	body.speed += (flat.Magnitude - body.speed) * ease
	-- En reculant, les jambes tournent à l'envers
	local direction = flat:Dot(look) < -flat.Magnitude * 0.4 and -1 or 1
	body.phase = BodyMotion.advance(body.phase, body.speed * direction, dt)

	local yaw = math.atan2(-look.X, -look.Z)
	local delta = body.yaw and yaw - body.yaw or 0
	body.yaw = yaw
	local rate = math.atan2(math.sin(delta), math.cos(delta)) / math.max(dt, 1 / 240)
	body.turning += (math.clamp(rate * body.speed * 0.012, -1, 1) - body.turning) * ease * 0.8

	local air = math.abs(velocity.Y) > 7 and not root.Anchored and 1 or 0
	body.airborne += (air - body.airborne) * math.min(1, dt * 14)
	local charge = character == player.Character and player:GetAttribute("ShotCharge") or 0
	body.charge += ((charge > 0 and math.max(charge, 0.1) or 0) - body.charge) * math.min(1, dt * 16)

	local gestureTime = body.gesture and now - body.gestureStart
	if gestureTime and gestureTime > 0.6 then
		body.gesture, gestureTime = nil, nil
	end
	local pose = BodyMotion.pose({
		time = now + body.seed,
		phase = body.phase,
		speed = body.speed,
		turning = body.turning,
		airborne = body.airborne,
		keeper = actor ~= nil and actor:GetAttribute("Role") == "Goalkeeper" and body.speed < 6,
		charge = body.charge > 0.02 and body.charge or 0,
		gesture = body.gesture,
		gestureTime = gestureTime,
	})
	local special, amount = currentPose(character, body, now)
	if special then
		pose = table.clone(pose)
		for joint, movement in special do
			pose[joint] = (pose[joint] or CFrame.identity):Lerp(movement, amount)
		end
	end
	if character:GetAttribute("ArmUp") == true then
		pose = table.clone(pose)
		pose.RightShoulder, pose.RightElbow = ARM_UP, CFrame.identity
	end
	if body.airborne < 0.5 then
		pose = BodyMotion.ground(pose)
	end
	for name, motor in body.joints do
		motor.Transform = pose[name] or CFrame.identity
	end
end

RunService.Stepped:Connect(function(_, dt)
	local now = os.clock()
	for _, actor in Actors.getAll() do
		if actor.Character then
			animate(actor.Character, actor, dt, now)
		end
	end
	local referees = workspace:FindFirstChild("Referees")
	for _, model in referees and referees:GetChildren() or {} do
		animate(model, nil, dt, now)
	end
end)
