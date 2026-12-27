-- De vraies toiles du domaine public (Matejko, Le Greco, Böcklin, Whistler, Rubens…) dans les cadres.
-- Une toile ne remplace le personnage peint par le serveur qu'une fois chargée : jamais de cadre blanc.
local ContentProvider = game:GetService("ContentProvider")

local Paintings = {}

-- Même ordre que les personnages de src/server/Portraits.luau
local IDS = { 16143978643, 16143709865, 116019727235511, 122983400029304, 5171818755, 17121205112, 13047512753, 102441307459762 }
local ready = {}

local function show(canvas)
	local who = canvas:GetAttribute("Who")
	local image = canvas:FindFirstChild("Painting")
	if not who or not image then
		return
	end
	if canvas:GetAttribute("Gone") then
		image.Transparency = 1
	elseif ready[who] then
		image.Texture = ready[who]
		image.Transparency = 0
		local figure = canvas:FindFirstChild("Figure")
		if figure then
			figure:Destroy()
		end
	end
end

local function each(run)
	local map = workspace:FindFirstChild("Map")
	local arena = map and map:FindFirstChild("Arena")
	for _, object in if arena then arena:GetChildren() else {} do
		if object.Name == "Canvas" then
			run(object)
		end
	end
end

local function added(object)
	if object.Name == "Painting" and object:IsA("Decal") then
		local canvas = object.Parent
		canvas:GetAttributeChangedSignal("Gone"):Connect(function()
			show(canvas)
		end)
		task.defer(show, canvas)
	end
end

function Paintings.start()
	task.spawn(function()
		local map = workspace:WaitForChild("Map")
		map.DescendantAdded:Connect(added)
		for _, object in map:GetDescendants() do
			added(object)
		end
	end)
	for who, id in IDS do
		task.spawn(function()
			local texture = "rbxassetid://" .. id
			local ok = false
			pcall(function()
				ContentProvider:PreloadAsync({ texture }, function(_, status)
					ok = status == Enum.AssetFetchStatus.Success
				end)
			end)
			if ok then
				ready[who] = texture
				each(show)
			end
		end)
	end
end

-- Pour le diagnostic du menu
function Paintings.status()
	local n = 0
	for _ in ready do
		n += 1
	end
	return n, #IDS
end

return Paintings
