--[[
	RagdollClient (LocalScript) — StarterPlayer/StarterPlayerScripts/RagdollClient
	Synchronise l'état du Humanoid local avec le ragdoll décidé par le serveur.

	Pendant un ragdoll, le serveur possède le corps (physique identique pour tous).
	Le client doit quand même :
	  - passer son Humanoid en état Physics (sinon il "se bat" contre le ragdoll au retour)
	  - repasser en GettingUp quand le serveur le relève, pour récupérer le contrôle proprement
	  - suivre le corps avec la caméra (la tête) pour un rendu plus dynamique
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

local function setup(character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	local camera = workspace.CurrentCamera

	local function apply()
		local ragdolled = character:GetAttribute("Ragdolled") == true
		if ragdolled then
			humanoid:ChangeState(Enum.HumanoidStateType.Physics)
			local head = character:FindFirstChild("Head")
			if head then
				camera.CameraSubject = head
			end
		else
			camera.CameraSubject = humanoid
			-- La propriété réseau revient au client juste après : on insiste quelques images
			local deadline = os.clock() + 1
			local connection
			connection = RunService.Heartbeat:Connect(function()
				if character:GetAttribute("Ragdolled") == true or os.clock() > deadline or not humanoid.Parent then
					connection:Disconnect()
					return
				end
				if humanoid:GetState() == Enum.HumanoidStateType.Physics then
					humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
				else
					connection:Disconnect()
				end
			end)
		end
	end

	character:GetAttributeChangedSignal("Ragdolled"):Connect(apply)
	if character:GetAttribute("Ragdolled") == true then
		apply()
	end
end

player.CharacterAdded:Connect(setup)
if player.Character then
	task.spawn(setup, player.Character)
end
