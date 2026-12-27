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
		elseif object:IsA("Humanoid") then
			object.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			object.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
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

-- Une nouvelle copie, prête à poser ; nil si on n'a jamais vu ce joueur
function Faces.get(name)
	if kept[name] then
		return kept[name]:Clone()
	end
	local me = Players.LocalPlayer
	return if name == me.DisplayName then copyOf(me.Character) else nil
end

-- Remet l'avatar droit, pieds en `ground`, puis plie les articulations demandées.
-- bends = { LeftShoulder = CFrame, ... } (noms des articulations R15)
function Faces.pose(model, ground, bends)
	local root = model:FindFirstChild("HumanoidRootPart")
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local height = if humanoid and humanoid.HipHeight > 0.5 then humanoid.HipHeight + root.Size.Y / 2 else 3
	model:PivotTo(ground * CFrame.new(0, height, 0))
	-- Chaque articulation relie deux pièces : on les replace de proche en proche depuis le bassin
	local links = {}
	local function link(a, b, offset)
		links[a] = links[a] or {}
		table.insert(links[a], { b, offset })
	end
	for _, joint in model:GetDescendants() do
		local a, b, offset
		if joint:IsA("Motor6D") or joint.ClassName == "Weld" then
			a, b = joint.Part0, joint.Part1
			offset = joint.C0 * (bends[joint.Name] or CFrame.new()) * joint.C1:Inverse()
		elseif joint.ClassName == "AnimationConstraint" and joint.Attachment0 and joint.Attachment1 then
			a, b = joint.Attachment0.Parent, joint.Attachment1.Parent
			offset = joint.Attachment0.CFrame * (bends[joint.Name] or CFrame.new()) * joint.Attachment1.CFrame:Inverse()
		end
		if a and b then
			link(a, b, offset)
			link(b, a, offset:Inverse())
		end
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
