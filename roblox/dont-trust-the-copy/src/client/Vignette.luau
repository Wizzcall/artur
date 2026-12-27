-- L'image qui se referme sur toi : quatre dégradés noirs sur les bords, sans aucun flou.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Vignette = {}

local edges = {}
local level = 0

local function build()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Vignette"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1 -- sous l'interface
	-- { position, taille, rotation du dégradé }
	for i, side in {
		{ UDim2.fromScale(0, 0), UDim2.fromScale(0.34, 1), 0 },
		{ UDim2.fromScale(0.66, 0), UDim2.fromScale(0.34, 1), 180 },
		{ UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.34), 90 },
		{ UDim2.fromScale(0, 0.66), UDim2.fromScale(1, 0.34), 270 },
	} do
		local edge = Instance.new("Frame")
		edge.Position, edge.Size = side[1], side[2]
		edge.BackgroundColor3 = Color3.new(0, 0, 0)
		edge.BackgroundTransparency = 1
		edge.BorderSizePixel = 0
		edge.Active = false
		local fade = Instance.new("UIGradient")
		fade.Rotation = side[3]
		fade.Transparency = NumberSequence.new(0, 1)
		fade.Parent = edge
		edge.Parent = gui
		edges[i] = edge
	end
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

-- strength : 0 rien, 1 presque noir sur les bords
function Vignette.set(strength, seconds)
	if #edges == 0 then
		build()
	end
	level = strength
	for _, edge in edges do
		TweenService:Create(edge, TweenInfo.new(seconds or 1), { BackgroundTransparency = 1 - strength }):Play()
	end
end

function Vignette.level()
	return level
end

return Vignette
