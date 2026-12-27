-- Les petits détails (poignées, livres, clous…) ne sont dessinés que près de toi.
-- Le serveur les a rangés par pièce ; ici, on sort du décor les pièces trop loin pour qu'on les remarque.
local Detail = {}

local FAR = 64

function Detail.start()
	task.spawn(function()
		local current, rooms = nil, {}
		while true do
			local map = workspace:FindFirstChild("Map")
			local arena = map and map:FindFirstChild("Arena")
			if arena ~= current then
				for room in rooms do -- l'ancienne map est détruite : ses détails aussi
					room:Destroy()
				end
				current, rooms = arena, {}
			end
			if arena then
				for _, object in arena:GetChildren() do
					if object.Name == "Detail" and not rooms[object] then
						rooms[object] = object:GetAttribute("Center")
					end
				end
				local eye = workspace.CurrentCamera.CFrame.Position
				for room, center in rooms do
					local near = (center - eye).Magnitude < FAR
					if near ~= (room.Parent ~= nil) then
						room.Parent = if near then arena else nil
					end
				end
			end
			task.wait(0.3)
		end
	end)
end

return Detail
