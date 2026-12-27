-- Les flammes vivent : la lumière des bougies et des cheminées tremble, chacune à son rythme.
local CollectionService = game:GetService("CollectionService")

local Flames = {}

local NEAR = 60

function Flames.start()
	local flames = {} -- lumière → { force, décalage }
	local function add(light)
		flames[light] = flames[light] or { light.Brightness, math.random() * 100 }
	end
	CollectionService:GetInstanceAddedSignal("Flame"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Flame"):Connect(function(light)
		flames[light] = nil
	end)
	for _, light in CollectionService:GetTagged("Flame") do
		add(light)
	end
	task.spawn(function()
		while true do
			local eye, now = workspace.CurrentCamera.CFrame.Position, os.clock()
			for light, flame in flames do
				local holder = light.Parent
				if holder and (holder.Position - eye).Magnitude < NEAR then
					-- Un souffle lent, et de petits sursauts
					light.Brightness = flame[1] * (0.86 + 0.2 * math.noise(now * 1.3, flame[2]) + 0.3 * math.noise(now * 7, flame[2]))
				end
			end
			task.wait(0.06)
		end
	end)
end

return Flames
