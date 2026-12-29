-- Les morts. Le serveur rend leur corps invisible pour tout le monde ; un mort, lui, voit les autres morts.
-- Un fantôme ne peut rien ouvrir, rien porter, et les vivants ne l'entendent pas (src/server/Voice.luau).
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Ghosts = {}

local PALE = 0.62
local seeing = false
local ear

local function show(model)
	for _, object in model:GetDescendants() do
		if object:IsA("BasePart") and object.Name ~= "HumanoidRootPart" then
			object.Transparency = PALE
			object.CastShadow = false
		elseif object:IsA("Decal") then
			object.Transparency = PALE
		end
	end
	if not model:FindFirstChild("GhostGlow") then
		local glow = Instance.new("Highlight")
		glow.Name = "GhostGlow"
		glow.FillColor, glow.FillTransparency = Color3.fromRGB(150, 190, 255), 0.75
		glow.OutlineColor, glow.OutlineTransparency = Color3.fromRGB(190, 215, 255), 0.45
		glow.DepthMode = Enum.HighlightDepthMode.Occluded
		glow.Parent = model
	end
end

function Ghosts.see(on)
	if seeing == on then
		return
	end
	seeing = on
	ProximityPromptService.Enabled = not on -- rien à ouvrir : on passe à travers
	if ear then
		ear:Destroy()
		ear = nil
	end
	if not on then
		return
	end
	pcall(function() -- une deuxième oreille, pour les morts
		ear = Instance.new("AudioListener")
		ear.Name, ear.AudioInteractionGroup = "GhostListener", "Ghosts"
		local output = Instance.new("AudioDeviceOutput")
		output.Parent = ear
		local wire = Instance.new("Wire")
		wire.SourceInstance, wire.TargetInstance = ear, output
		wire.Parent = ear
		ear.Parent = workspace.CurrentCamera
	end)
	task.spawn(function()
		while seeing do
			for _, player in Players:GetPlayers() do
				if player.Character and player.Character:GetAttribute("Ghost") then
					show(player.Character)
				end
			end
			task.wait(0.5)
		end
	end)
end

-- Qui hanter : celui qu'on regarde, ou le vivant le plus proche de son propre fantôme
function Ghosts.near(subject, living)
	if not subject or not subject.Parent then
		return nil
	elseif not subject.Parent:GetAttribute("Ghost") then
		return subject.Parent
	end
	local here = subject.Parent:GetPivot().Position
	local best, far = nil, math.huge
	for _, model in living do
		local humanoid = model.Parent and model:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			local distance = (model:GetPivot().Position - here).Magnitude
			if distance < far then
				best, far = model, distance
			end
		end
	end
	return best
end

return Ghosts
