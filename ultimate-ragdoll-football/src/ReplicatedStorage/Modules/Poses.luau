--[[
	Poses (ModuleScript) — ReplicatedStorage/Modules/Poses
	Animations originales calculées (aucun fichier à importer) : célébrations debout et attitudes du vestiaire.
	Poses.get(nom, t) renvoie { [articulation] = CFrame } à ajouter à la pose du personnage R15 ;
	t = secondes depuis le début. MatchFX (en match) et LockerRoom (au menu) les appliquent.
]]

local Poses = {}

-- Articulation → membre qui la contient
Poses.Joints = {
	Waist = "UpperTorso",
	Neck = "Head",
	Root = "LowerTorso",
	LeftShoulder = "LeftUpperArm",
	RightShoulder = "RightUpperArm",
	LeftElbow = "LeftLowerArm",
	RightElbow = "RightLowerArm",
	LeftHip = "LeftUpperLeg",
	RightHip = "RightUpperLeg",
	LeftKnee = "LeftLowerLeg",
	RightKnee = "RightLowerLeg",
}

local function rot(x, y, z)
	return CFrame.Angles(x or 0, y or 0, z or 0)
end

local List = {}

-- Poings levés vers la tribune
function List.Poings(t)
	local pump = math.abs(math.sin(t * 6))
	return {
		LeftShoulder = rot(0, 0, -2.5 - 0.25 * pump),
		RightShoulder = rot(0, 0, 2.5 + 0.25 * pump),
		LeftElbow = rot(0.9 - 0.6 * pump),
		RightElbow = rot(0.9 - 0.6 * pump),
		Neck = rot(0.25),
	}
end

-- L'avion : bras écartés, le corps tangue
function List.Avion(t)
	local sway = math.sin(t * 3.2)
	return {
		LeftShoulder = rot(0, 0, -1.5),
		RightShoulder = rot(0, 0, 1.5),
		Waist = rot(-0.25, 0, sway * 0.4),
		Neck = rot(0.15, sway * 0.4, 0),
	}
end

-- Le robot : gestes saccadés
function List.Robot(t)
	local step = math.floor(t * 3) % 4
	local left, right = step < 2 and 1.5 or 0, step < 2 and 0 or 1.5
	return {
		LeftShoulder = rot(left > 0 and 1.5 or 0.1),
		RightShoulder = rot(right > 0 and 1.5 or 0.1),
		LeftElbow = rot(step % 2 == 0 and 1.5 or 0.3),
		RightElbow = rot(step % 2 == 1 and 1.5 or 0.3),
		Waist = rot(0, step < 2 and 0.35 or -0.35, 0),
		Neck = rot(0, step < 2 and -0.5 or 0.5, 0),
	}
end

-- La danse : déhanché, un bras puis l'autre
function List.Danse(t)
	local beat = math.sin(t * 7)
	local bounce = 0.25 + 0.25 * math.abs(math.cos(t * 7))
	return {
		Root = rot(0, 0, beat * 0.16),
		Waist = rot(0, beat * 0.3, -beat * 0.22),
		LeftShoulder = rot(1.2 + beat * 0.9, 0, -0.35),
		RightShoulder = rot(1.2 - beat * 0.9, 0, 0.35),
		LeftElbow = rot(1.1),
		RightElbow = rot(1.1),
		LeftHip = rot(bounce),
		RightHip = rot(bounce),
		LeftKnee = rot(-bounce * 2),
		RightKnee = rot(-bounce * 2),
	}
end

-- La couronne : les mains au-dessus de la tête, puis on salue le public
function List.Couronne(t)
	local bow = math.clamp((t - 1.3) * 2.2, 0, 1) * math.clamp((2.7 - t) * 3, 0, 1)
	return {
		LeftShoulder = rot(0, 0, -2.5 + bow * 1.9),
		RightShoulder = rot(bow * 1.3, 0, (1 - bow) * 2.5),
		LeftElbow = rot(0, 0, (1 - bow) * 1.1),
		RightElbow = rot(bow * 1.7, 0, -(1 - bow) * 1.1),
		Waist = rot(-0.7 * bow),
		Neck = rot(-0.2 * bow),
	}
end

-- Vestiaire : respiration, puis épaules qu'on détend de temps en temps
function List.Vestiaire(t)
	local breath = math.sin(t * 1.6)
	local cycle = t % 9
	local shrug = cycle > 7 and math.sin((cycle - 7) / 2 * math.pi) or 0
	return {
		Waist = rot(breath * 0.02, math.sin(t * 0.5) * 0.06, 0),
		Neck = rot(-0.02 + shrug * 0.12, math.sin(t * 0.7) * 0.18, shrug * 0.16),
		LeftShoulder = rot(0.05 + shrug * 0.5, 0, -0.12 - breath * 0.02 - shrug * 0.25),
		RightShoulder = rot(0.05 + shrug * 0.5, 0, 0.12 + breath * 0.02 + shrug * 0.25),
		LeftElbow = rot(0.25 + shrug * 0.7),
		RightElbow = rot(0.25 + shrug * 0.7),
	}
end

function Poses.exists(name)
	return List[name] ~= nil
end

-- fade : 0 à 1, entrée et sortie en douceur
function Poses.get(name, t, fade)
	local pose = List[name] and List[name](t) or {}
	if fade and fade < 1 then
		for joint, movement in pose do
			pose[joint] = CFrame.identity:Lerp(movement, math.max(fade, 0))
		end
	end
	return pose
end

return Poses
