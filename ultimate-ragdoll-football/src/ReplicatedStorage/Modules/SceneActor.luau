--[[
	SceneActor (ModuleScript, côté client) — ReplicatedStorage/Modules/SceneActor
	Copie locale d'un footballeur, pour le vestiaire, le tunnel et le ralenti : sans script, sans collision, immobile
	tant qu'on ne le fait pas bouger. Invisible pour les autres joueurs et sans effet sur le match.
]]

local BodyMotion = require(script.Parent.BodyMotion)
local BodyRig = require(script.Parent.BodyRig)

local SceneActor = {}

local USELESS = { "LuaSourceContainer", "BillboardGui", "Highlight", "Animator", "ForceField", "Sound" }

-- { model, root, joints = { [articulation] = Motor6D } } ou nil si le personnage n'est pas complet
function SceneActor.create(character, parent)
	if not character or not character:FindFirstChild("HumanoidRootPart") then
		return nil
	end
	character.Archivable = true
	local model = character:Clone()
	if not model then
		return nil
	end
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
		else
			for _, class in USELESS do
				if item:IsA(class) then
					item:Destroy()
					break
				end
			end
		end
	end
	model.Name = "Avatar"
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local root = model.HumanoidRootPart
	root.Anchored = true
	local joints = {}
	for _, name in BodyMotion.JointNames do
		local part = model:FindFirstChild(BodyRig.Joints[name].part)
		local joint = part and part:FindFirstChild(name)
		if joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
			joints[name] = joint
		end
	end
	model.Parent = parent
	return { model = model, root = root, joints = joints }
end

-- pose : { [articulation] = CFrame } de BodyMotion
function SceneActor.pose(actor, pose)
	for name, joint in actor.joints do
		joint.Transform = pose[name] or CFrame.identity
	end
end

--[[
	Copie « marionnette » : chaque membre est ancré et se place directement (SceneActor.limbs → place).
	Les pièces du corps et de la tenue suivent leur membre par leur soudure.
]]
local LIMBS = { "HumanoidRootPart" }
for _, name in BodyMotion.JointNames do
	table.insert(LIMBS, BodyRig.Joints[name].part)
end

function SceneActor.limbs(character)
	local frames = {}
	for index, name in LIMBS do
		local part = character:FindFirstChild(name)
		frames[index] = part and part.CFrame or false
	end
	return frames
end

function SceneActor.puppet(character, parent)
	local frames = SceneActor.limbs(character)
	local actor = SceneActor.create(character, parent)
	if not actor then
		return nil
	end
	for _, item in actor.model:GetDescendants() do
		if item:IsA("JointInstance") or item:IsA("Constraint") or item:IsA("Humanoid") then
			item:Destroy()
		end
	end
	actor.parts = {}
	for index, name in LIMBS do
		local part = actor.model:FindFirstChild(name)
		if part then
			part.Anchored = true
			actor.parts[index] = part
		end
	end
	SceneActor.place(actor, frames, frames, 0)
	return actor
end

function SceneActor.place(actor, from, to, t)
	for index, part in actor.parts do
		if from[index] and to[index] then
			part.CFrame = from[index]:Lerp(to[index], t)
		end
	end
end

return SceneActor
