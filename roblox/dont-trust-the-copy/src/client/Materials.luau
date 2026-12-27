-- Les vraies surfaces : photos de bois, plâtre, carrelage… posées sur la map chez chaque joueur.
-- Une texture n'est utilisée qu'une fois chargée : sinon la surface garde le matériau de Roblox, jamais du blanc.
local ContentProvider = game:GetService("ContentProvider")
local MaterialService = game:GetService("MaterialService")

local Materials = {}

-- Ce que reçoit un objet qui ne demande rien ; les grandes surfaces portent un attribut "Look" (MapBuilder)
local USUAL = {
	Wood = "Wood",
	WoodPlanks = "Board",
	Fabric = "Cloth",
	Leather = "Leather",
	Metal = "Metal",
	CorrodedMetal = "Rust",
}
local PER_FRAME = 500
local REACH = 1.7 -- au-delà, la couleur voulue est trop loin de celle de la photo

local looks = {} -- nom → { variant, mean, ready }
local queue, first = {}, 1
local done = setmetatable({}, { __mode = "k" })
local loaded, total = 0, 0

-- La photo a déjà sa couleur : on ne garde que l'écart avec celle voulue pour l'objet
local function tint(color, mean)
	return Color3.new(math.min(1, color.R / mean.R), math.min(1, color.G / mean.G), math.min(1, color.B / mean.B))
end

-- La couleur d'origine d'un objet, avant sa photo
function Materials.color(part)
	local look = looks[string.sub(part.MaterialVariant, 6)]
	if not look then
		return part.Color
	end
	return Color3.new(part.Color.R * look.mean.R, part.Color.G * look.mean.G, part.Color.B * look.mean.B)
end

local function dress(part)
	if part.MaterialVariant ~= "" then
		return -- déjà fait : teinter deux fois fausserait la couleur
	end
	local chosen = part:GetAttribute("Look")
	local look = looks[chosen or USUAL[part.Material.Name] or ""]
	if not look or not look.ready or part.Material ~= look.base then
		return
	end
	-- Un cuir vert sur une photo de cuir brun ferait un camouflage : celui-là garde son matériau
	local far = math.max(part.Color.R / look.mean.R, part.Color.G / look.mean.G, part.Color.B / look.mean.B)
	if chosen or far < REACH then
		part.Color = tint(part.Color, look.mean)
		part.MaterialVariant = look.variant
	end
end

local function add(object)
	if object:IsA("BasePart") and object.Transparency < 1 and not done[object] then
		done[object] = true
		table.insert(queue, object)
	end
end

function Materials.status()
	return loaded, total
end

function Materials.start()
	for _, variant in MaterialService:GetChildren() do
		local mean = variant:GetAttribute("Mean")
		if mean then
			looks[string.sub(variant.Name, 6)] = { variant = variant.Name, base = variant.BaseMaterial, mean = mean, maps = variant:GetAttribute("Maps") }
			total += 1
		end
	end
	local map = workspace:WaitForChild("Map")
	map.DescendantAdded:Connect(add)
	for _, object in map:GetDescendants() do
		add(object)
	end
	task.spawn(function()
		-- Une image manquante suffit à écarter la surface : mieux vaut le matériau d'origine
		local waiting = total
		for _, look in looks do
			task.spawn(function()
				local ok = true
				for _, id in string.split(look.maps, ",") do
					pcall(function()
						ContentProvider:PreloadAsync({ "rbxassetid://" .. id }, function(_, status)
							if status ~= Enum.AssetFetchStatus.Success then
								ok = false
							end
						end)
					end)
				end
				look.ready = ok
				loaded += if ok then 1 else 0
				waiting -= 1
			end)
		end
		local limit = os.clock() + 20
		while waiting > 0 and os.clock() < limit do
			task.wait(0.1)
		end
		while true do
			for _ = 1, PER_FRAME do
				local part = queue[first]
				if not part then
					queue, first = {}, 1
					break
				end
				queue[first] = false
				first += 1
				dress(part)
			end
			task.wait()
		end
	end)
end

return Materials
