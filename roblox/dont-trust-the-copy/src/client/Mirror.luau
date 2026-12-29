-- Code secret « regard » : tous les autres tournent la tête vers toi
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Mirror = {}

function Mirror.stare(seconds)
	local link
	local stop = os.clock() + seconds
	link = RunService.PreSimulation:Connect(function()
		local me = Players.LocalPlayer.Character
		local head = me and me:FindFirstChild("Head")
		if os.clock() > stop then
			link:Disconnect()
			return
		end
		for _, other in Players:GetPlayers() do
			local model = other ~= Players.LocalPlayer and other.Character
			local theirs = model and model:FindFirstChild("Head")
			local torso = model and model:FindFirstChild("UpperTorso")
			local neck = theirs and theirs:FindFirstChild("Neck")
			if head and torso and neck and neck:IsA("Motor6D") then
				local aim = torso.CFrame:PointToObjectSpace(head.Position)
				neck.Transform = CFrame.Angles(0, math.atan2(-aim.X, -aim.Z), 0) -- même à l'envers
			end
		end
	end)
	return function()
		link:Disconnect()
	end
end

return Mirror
