--[[
	BodyMotion (ModuleScript) — ReplicatedStorage/Modules/BodyMotion
	Mouvements originaux des footballeurs, calculés (aucune animation à importer) : repos, marche, course, saut,
	frappe, passe, tacle debout, garde du gardien. Une pose = { [articulation] = CFrame }.
	  BodyMotion.pose(state) : pose complète selon la vitesse, la phase de course, la frappe...
	  BodyMotion.ground(pose) : descend ou monte le corps pour que le pied le plus bas touche la pelouse
	Joué par le LocalScript BodyAnimator pour tout le monde, sur l'ordinateur de chacun.
]]

local BodyRig = require(script.Parent.BodyRig)

local BodyMotion = {}

local sin, cos, max, min = math.sin, math.cos, math.max, math.min

-- Angles en radians : x > 0 = vers l'avant, y > 0 = se tourne à gauche, z > 0 = s'écarte vers la droite.
-- Pour une jambe ou un bras, x < 0 = il part devant.
local function turn(x, y, z)
	return CFrame.Angles(-x, -(y or 0), z or 0)
end

local JOINTS = {
	"Root",
	"Waist",
	"Neck",
	"LeftShoulder",
	"RightShoulder",
	"LeftElbow",
	"RightElbow",
	"LeftHip",
	"RightHip",
	"LeftKnee",
	"RightKnee",
	"LeftAnkle",
	"RightAnkle",
}
BodyMotion.JointNames = JOINTS

local function blend(a, b, amount)
	if amount <= 0 then
		return a
	elseif amount >= 1 then
		return b
	end
	local result = {}
	for _, joint in JOINTS do
		result[joint] = (a[joint] or CFrame.identity):Lerp(b[joint] or CFrame.identity, amount)
	end
	return result
end
BodyMotion.blend = blend

---------------------------------------------------------------- Repos

local function idle(t)
	local breath = sin(t * 1.9)
	local sway = sin(t * 0.9)
	return {
		Root = turn(0, 0, sway * 0.02),
		Waist = turn(0.05 + breath * 0.02, sway * 0.04),
		Neck = turn(-0.04 - breath * 0.015, sin(t * 0.6) * 0.14),
		LeftShoulder = turn(0.02 + breath * 0.02, 0, -0.2),
		RightShoulder = turn(0.02 - breath * 0.02, 0, 0.2),
		LeftElbow = turn(-0.35),
		RightElbow = turn(-0.35),
		LeftHip = turn(-0.12, 0, -0.1),
		RightHip = turn(-0.12, 0, 0.1),
		LeftKnee = turn(0.2),
		RightKnee = turn(0.2),
		LeftAnkle = turn(-0.08, 0, 0.1),
		RightAnkle = turn(-0.08, 0, -0.1),
	}
end

-- Gardien prêt à plonger : jambes fléchies, bras ouverts
local function guard(t)
	local hop = sin(t * 5) * 0.05
	return {
		Waist = turn(0.42),
		Neck = turn(-0.36),
		LeftShoulder = turn(-0.55, 0, -0.7 + hop),
		RightShoulder = turn(-0.55, 0, 0.7 - hop),
		LeftElbow = turn(-0.75),
		RightElbow = turn(-0.75),
		LeftHip = turn(-0.75 - hop, 0, -0.26),
		RightHip = turn(-0.75 - hop, 0, 0.26),
		LeftKnee = turn(1.0 + hop * 2),
		RightKnee = turn(1.0 + hop * 2),
		LeftAnkle = turn(-0.28, 0, 0.2),
		RightAnkle = turn(-0.28, 0, -0.2),
	}
end

---------------------------------------------------------------- Marche et course

local function walk(phase)
	local s, c = sin(phase), cos(phase)
	return {
		Root = turn(0, s * 0.06),
		Waist = turn(0.05, -s * 0.12),
		Neck = turn(0, s * 0.06),
		LeftHip = turn(s * 0.5),
		RightHip = turn(-s * 0.5),
		LeftKnee = turn(0.1 + 0.6 * max(0, -c)),
		RightKnee = turn(0.1 + 0.6 * max(0, c)),
		LeftShoulder = turn(-s * 0.4, 0, -0.14),
		RightShoulder = turn(s * 0.4, 0, 0.14),
		LeftElbow = turn(-0.4),
		RightElbow = turn(-0.4),
	}
end

-- effort : 0 (trot) à 1 (sprint)
local function run(phase, effort)
	local s, c = sin(phase), cos(phase)
	local swing = 0.68 + 0.3 * effort
	local lean = 0.12 + 0.16 * effort
	local function knee(value)
		return turn(0.22 + (1 + 0.4 * effort) * max(0, value))
	end
	return {
		Root = turn(0, s * 0.12, c * 0.04),
		Waist = turn(lean, -s * 0.28 * swing),
		Neck = turn(-lean * 0.8, s * 0.2),
		LeftHip = turn(-0.12 + s * swing),
		RightHip = turn(-0.12 - s * swing),
		LeftKnee = knee(-c),
		RightKnee = knee(c),
		LeftAnkle = turn(0.1 + 0.35 * max(0, c)),
		RightAnkle = turn(0.1 + 0.35 * max(0, -c)),
		LeftShoulder = turn(-s * swing, 0, -0.16),
		RightShoulder = turn(s * swing, 0, 0.16),
		LeftElbow = turn(-0.95 - 0.45 * effort),
		RightElbow = turn(-0.95 - 0.45 * effort),
	}
end

-- Distance parcourue pendant un cycle complet (deux foulées), en studs
local function stride(speed)
	return 5 + min(speed, 32) * 0.24
end

function BodyMotion.advance(phase, speed, dt)
	return (phase + speed * dt / stride(speed) * math.pi * 2) % (math.pi * 2)
end

---------------------------------------------------------------- Frappe, passe, saut

local WIND = {
	Root = turn(0.1, 0.45),
	Waist = turn(0.12, 0.35, -0.1),
	Neck = turn(0.12, -0.5),
	LeftShoulder = turn(-0.5, 0, -1.35),
	LeftElbow = turn(-0.3),
	RightShoulder = turn(0.7, 0, 0.7),
	RightElbow = turn(-0.6),
	LeftHip = turn(-0.28, 0, -0.1),
	LeftKnee = turn(0.35),
	RightHip = turn(0.95, 0, 0.12),
	RightKnee = turn(1.5),
	RightAnkle = turn(0.6),
}
local HIT = {
	Root = turn(-0.05),
	Waist = turn(0.3, -0.05, -0.1),
	Neck = turn(0.1, -0.05),
	LeftShoulder = turn(-0.2, 0, -1.25),
	LeftElbow = turn(-0.4),
	RightShoulder = turn(0.3, 0, 1),
	RightElbow = turn(-0.5),
	LeftHip = turn(0.1, 0, -0.12),
	LeftKnee = turn(0.18),
	RightHip = turn(-0.35, 0, 0.08),
	RightKnee = turn(0.35),
	RightAnkle = turn(0.85),
}
local FOLLOW = {
	Root = turn(-0.2, -0.35, 0.06),
	Waist = turn(0.34, 0.42, -0.12),
	Neck = turn(-0.02, 0.1, 0.05),
	LeftShoulder = turn(-0.5, 0, -1.1),
	LeftElbow = turn(-0.55),
	RightShoulder = turn(0.55, 0, 1.2),
	RightElbow = turn(-0.7),
	LeftHip = turn(0.24, 0, -0.1),
	LeftKnee = turn(0.12),
	RightHip = turn(-1.42, 0.1, 0.02),
	RightKnee = turn(0.28),
	RightAnkle = turn(0.8),
}
local PASS_HIT = {
	Root = turn(0, 0.2),
	Waist = turn(0.18, 0.1),
	Neck = turn(0.1),
	LeftShoulder = turn(-0.2, 0, -0.7),
	LeftElbow = turn(-0.5),
	RightShoulder = turn(0.4, 0, 0.5),
	RightElbow = turn(-0.6),
	LeftHip = turn(0.04, 0, -0.08),
	LeftKnee = turn(0.2),
	RightHip = turn(-0.7, -0.5, 0.12),
	RightKnee = turn(0.25),
	RightAnkle = turn(-0.1),
}
local LUNGE = { -- tacle debout : la jambe part chercher le ballon
	Root = turn(-0.16),
	Waist = turn(0.35),
	Neck = turn(-0.1),
	LeftShoulder = turn(-0.4, 0, -0.9),
	RightShoulder = turn(0.6, 0, 0.8),
	LeftElbow = turn(-0.6),
	RightElbow = turn(-0.6),
	LeftHip = turn(0.35),
	LeftKnee = turn(0.55),
	RightHip = turn(-1.15),
	RightKnee = turn(0.15),
	RightAnkle = turn(-0.2),
}
local AIR = {
	Root = turn(0.02),
	Waist = turn(0.1),
	Neck = turn(-0.1),
	LeftShoulder = turn(-0.7, 0, -0.75),
	RightShoulder = turn(-0.3, 0, 0.85),
	LeftElbow = turn(-0.8),
	RightElbow = turn(-0.8),
	LeftHip = turn(-0.7, 0, -0.06),
	LeftKnee = turn(1.15),
	RightHip = turn(0.12, 0, 0.06),
	RightKnee = turn(0.6),
	LeftAnkle = turn(0.4),
	RightAnkle = turn(0.5),
}

-- Enchaînement { fin (secondes), pose } en partant de base, retour à base à la fin
local GESTURES = {
	Shot = { { 0.05, WIND }, { 0.11, HIT }, { 0.24, FOLLOW }, { 0.34, FOLLOW }, { 0.52 } },
	Pass = { { 0.08, PASS_HIT }, { 0.2, PASS_HIT }, { 0.36 } },
	Lunge = { { 0.1, LUNGE }, { 0.22, LUNGE }, { 0.4 } },
}

local function smooth(t)
	return t * t * (3 - 2 * t)
end

-- La frappe est finie quand la fonction renvoie nil
function BodyMotion.gesture(name, t, base)
	local from, start = base, 0
	for _, key in GESTURES[name] do
		local target = key[2] or base
		if t < key[1] then
			return blend(from, target, smooth((t - start) / (key[1] - start)))
		end
		from, start = target, key[1]
	end
	return nil
end

---------------------------------------------------------------- Pose complète

--[[
	state = {
		time, phase, speed (studs/s),
		turning (-1 à 1, + = vers la gauche), airborne (0 à 1), keeper (booléen),
		charge (0 à 1, frappe en préparation), gesture, gestureTime,
	}
]]
function BodyMotion.pose(state)
	local speed = state.speed
	local rest = state.keeper and guard(state.time) or idle(state.time)
	local pose = rest
	if speed > 0.5 then
		local moving = blend(walk(state.phase), run(state.phase, math.clamp((speed - 14) / 14, 0, 1)), (speed - 6) / 6)
		pose = blend(rest, moving, speed / 5)
	end
	if state.airborne > 0 then
		pose = blend(pose, AIR, state.airborne)
	end
	if state.charge > 0 then
		-- Le buste s'arme ; les jambes continuent de courir tant qu'on avance
		local armed = blend(pose, WIND, 0.45 + 0.4 * state.charge)
		if speed > 4 then
			for _, joint in { "Root", "LeftHip", "RightHip", "LeftKnee", "RightKnee", "LeftAnkle", "RightAnkle" } do
				armed[joint] = pose[joint]
			end
		end
		pose = armed
	end
	if state.gesture then
		pose = BodyMotion.gesture(state.gesture, state.gestureTime, pose) or pose
	end
	if math.abs(state.turning) > 0.01 then
		local copy = table.clone(pose)
		-- z positif = penché vers la gauche, à l'intérieur du virage
		copy.Root = (copy.Root or CFrame.identity) * CFrame.Angles(0, 0, state.turning * 0.24)
		copy.Neck = (copy.Neck or CFrame.identity) * CFrame.Angles(0, state.turning * 0.25, 0)
		pose = copy
	end
	return pose
end

---------------------------------------------------------------- Pieds au sol

local J = BodyRig.Joints
local S = BodyRig.Scale
-- Semelle, depuis la cheville : pointe et talon
local TOE, HEEL = Vector3.new(0, -0.33, -0.72) * S, Vector3.new(0, -0.33, 0.3) * S

-- c0 du membre suivant, vu de l'articulation du membre courant
local function nextJoint(from, to)
	return J[from].c1:Inverse() * J[to].c0
end
local LEGS = {}
for _, side in { "Left", "Right" } do
	table.insert(LEGS, {
		hip = side .. "Hip",
		knee = side .. "Knee",
		ankle = side .. "Ankle",
		a = nextJoint("Root", side .. "Hip"),
		b = nextJoint(side .. "Hip", side .. "Knee"),
		c = nextJoint(side .. "Knee", side .. "Ankle"),
	})
end

-- Hauteur de la semelle la plus basse, par rapport au centre du HumanoidRootPart
function BodyMotion.lowest(pose)
	local identity = CFrame.identity
	local hips = J.Root.c0 * (pose.Root or identity)
	local lowest = math.huge
	for _, leg in LEGS do
		local foot = hips
			* leg.a
			* (pose[leg.hip] or identity)
			* leg.b
			* (pose[leg.knee] or identity)
			* leg.c
			* (pose[leg.ankle] or identity)
		lowest = min(lowest, (foot * TOE).Y, (foot * HEEL).Y)
	end
	return lowest
end

function BodyMotion.ground(pose)
	local copy = table.clone(pose)
	copy.Root = CFrame.new(0, -BodyRig.RootHeight - BodyMotion.lowest(pose), 0) * (pose.Root or CFrame.identity)
	return copy
end

-- Debout sans bouger (menus), avec une pose par-dessus. Poses de Motor6D.Transform prêtes à appliquer
function BodyMotion.standing(time, overlay)
	local pose = BodyMotion.pose({ time = time, phase = 0, speed = 0, turning = 0, airborne = 0, charge = 0 })
	for name, movement in overlay or {} do
		pose[name] = movement
	end
	return BodyMotion.ground(pose)
end

return BodyMotion
