-- Le Test du miroir : les gestes des deux suspects, animés chez chaque joueur pour rester fluides.
-- Les suspects sont ancrés sur leur estrade : on ne fait bouger que l'image, jamais leur position réelle.
local RunService = game:GetService("RunService")

local Mirror = {}

local TIME = 0.55
local homes = {} -- racine -> { place de départ, jeton }

local MOVES = {
	jump = function(k)
		return CFrame.new(0, math.sin(k * math.pi) * 3.4, 0)
	end,
	spin = function(k)
		return CFrame.Angles(0, k * k * (3 - 2 * k) * 2 * math.pi, 0)
	end,
	bow = function(k)
		return CFrame.new(0, -0.5 * math.sin(k * math.pi), 0) * CFrame.Angles(-math.sin(k * math.pi) * 1.05, 0, 0)
	end,
}

function Mirror.gesture(data)
	local root = data.model and data.model:FindFirstChild("HumanoidRootPart")
	local move = MOVES[data.move]
	if not root or not root.Anchored or not move then
		return
	end
	local entry = homes[root]
	if entry then
		entry.link:Disconnect()
	else
		entry = { home = root.CFrame }
		homes[root] = entry
	end
	local start = os.clock()
	entry.link = RunService.RenderStepped:Connect(function()
		local k = (os.clock() - start) / TIME
		if k >= 1 or not root.Parent or not root.Anchored then
			entry.link:Disconnect()
			homes[root] = nil
			if root.Parent and root.Anchored then
				root.CFrame = entry.home
			end
			return
		end
		root.CFrame = entry.home * move(k)
	end)
end

-- Fin du test : personne ne reste en plein saut
function Mirror.stop()
	for root, entry in homes do
		entry.link:Disconnect()
		if root.Parent and root.Anchored then
			root.CFrame = entry.home
		end
	end
	homes = {}
end

return Mirror
