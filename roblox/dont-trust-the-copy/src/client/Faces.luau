-- Le vrai visage de chacun, copié au tout début de la partie, avant le premier déguisement.
-- La scène de fin et les photos du bilan s'en servent : rien à télécharger, joueurs et bots compris.
local Players = game:GetService("Players")

local Faces = {}

local kept = {} -- nom affiché -> copie de l'avatar

local function copyOf(character)
	if not character or not character:FindFirstChild("HumanoidRootPart") then
		return nil
	end
	local archivable = character.Archivable
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = archivable
	if not copy then
		return nil
	end
	for _, object in copy:GetDescendants() do
		if object:IsA("LuaSourceContainer") or object:IsA("BillboardGui") or object:IsA("Sound") or object:IsA("Light") or object:IsA("Tool") or object:IsA("Highlight") then
			object:Destroy()
		elseif object:IsA("BasePart") then
			object.Anchored, object.CanCollide, object.CanQuery, object.CanTouch = true, false, false, false
			object.LocalTransparencyModifier = 0 -- en vue subjective, ton propre corps est caché
		elseif object:IsA("Humanoid") then
			object.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			object.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
			-- Une statue : sans ça, Roblox la croit morte dès qu'on détache une articulation
			object.RequiresNeck, object.BreakJointsOnDeath, object.EvaluateStateMachine = false, false, false
		end
	end
	return copy
end

-- list = { { name, model } }, envoyée par le serveur pendant le premier calme
function Faces.capture(list)
	for _, old in kept do
		old:Destroy()
	end
	kept = {}
	for _, entry in list do
		local ok, copy = pcall(copyOf, entry.model)
		if ok and copy then
			kept[entry.name] = copy
		end
		task.wait() -- une copie par image, pour ne pas saccader
	end
end

function Faces.count()
	local n = 0
	for _ in kept do
		n += 1
	end
	return n
end

-- Une nouvelle copie, prête à poser ; nil si on n'a jamais vu ce joueur
function Faces.get(name)
	if kept[name] then
		return kept[name]:Clone()
	end
	local me = Players.LocalPlayer
	return if name == me.DisplayName then copyOf(me.Character) else nil
end

local skeletons = setmetatable({}, { __mode = "k" }) -- avatar -> ses articulations, relevées une fois

-- Remet l'avatar droit, pieds en `ground`, puis plie les articulations demandées.
-- bends = { LeftShoulder = CFrame, ... } (noms des articulations R15)
function Faces.pose(model, ground, bends)
	local root = model:FindFirstChild("HumanoidRootPart")
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local height = if humanoid and humanoid.HipHeight > 0.5 then humanoid.HipHeight + root.Size.Y / 2 else 3
	model:PivotTo(ground * CFrame.new(0, height, 0))
	-- Chaque articulation relie deux pièces : on les replace de proche en proche depuis le bassin
	local bones = skeletons[model]
	if not bones then
		bones = {}
		for _, joint in model:GetDescendants() do
			local bone
			if joint:IsA("Motor6D") or joint.ClassName == "Weld" then
				bone = { a = joint.Part0, b = joint.Part1, from = joint.C0, to = joint.C1:Inverse(), name = joint.Name }
			elseif joint.ClassName == "AnimationConstraint" and joint.Attachment0 and joint.Attachment1 then
				local from, to = joint.Attachment0, joint.Attachment1
				bone = { a = from.Parent, b = to.Parent, from = from.CFrame, to = to.CFrame:Inverse(), name = joint.Name }
			end
			if bone and bone.a and bone.b then
				table.insert(bones, bone)
			end
			if bone then
				joint:Destroy() -- sinon le moteur physique peut remettre l'avatar en place
			end
		end
		skeletons[model] = bones
	end
	local links = {}
	local function link(a, b, offset)
		links[a] = links[a] or {}
		table.insert(links[a], { b, offset })
	end
	for _, bone in bones do
		local offset = bone.from * (bends[bone.name] or CFrame.new()) * bone.to
		link(bone.a, bone.b, offset)
		link(bone.b, bone.a, offset:Inverse())
	end
	local done, queue = { [root] = true }, { root }
	while #queue > 0 do
		local part = table.remove(queue)
		for _, next in links[part] or {} do
			if not done[next[1]] then
				done[next[1]] = true
				next[1].CFrame = part.CFrame * next[2]
				table.insert(queue, next[1])
			end
		end
	end
	return root.Position
end

return Faces
