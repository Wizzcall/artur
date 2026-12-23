--[[
	AppearanceBuilder (ModuleScript) — ReplicatedStorage/Modules/AppearanceBuilder
	Construit la tenue de football d'un personnage, sans asset externe obligatoire :
	  - retire les vêtements de l'avatar (Shirt, Pants, T-shirt, vêtements 3D)
	  - colore le corps : maillot (couleur d'équipe), short, chaussettes, chaussures
	  - dessine motif, numéro et nom sur le torse (SurfaceGui)
	  - ajoute les accessoires (pièces soudées : bandeau, brassard, gants...)
	  - teinte les cheveux quand le maillage le permet (SpecialMesh)
	Utilisé par le serveur (vrai personnage, vu par tous) ET par le client (aperçu dans le menu PERSONNAGE).
	Avec une tenue de NationData (outfit), dessine aussi dégradé, drapeau, et l'image importée s'il y en a une
	(KitAssets).
	Compatible R15 et R6. Ré-appliquer remplace proprement la tenue précédente.
]]

local CustomizationDefinitions = require(script.Parent.CustomizationDefinitions)
local FlagBuilder = require(script.Parent.FlagBuilder)
local HairDefinitions = require(script.Parent.HairDefinitions)
local KitAssets = require(script.Parent.KitAssets)
local NationData = require(script.Parent.NationData)

local AppearanceBuilder = {}

local KIT_FOLDER = "URFKit"
local GUI_PREFIX = "URFKit_"
local WHITE = Color3.fromRGB(245, 245, 245)
local DARK = Color3.fromRGB(20, 20, 24)

local CLOTHING_TYPES = {
	[Enum.AccessoryType.TShirt] = true,
	[Enum.AccessoryType.Shirt] = true,
	[Enum.AccessoryType.Pants] = true,
	[Enum.AccessoryType.Jacket] = true,
	[Enum.AccessoryType.Sweater] = true,
	[Enum.AccessoryType.Shorts] = true,
	[Enum.AccessoryType.LeftShoe] = true,
	[Enum.AccessoryType.RightShoe] = true,
	[Enum.AccessoryType.DressSkirt] = true,
}

local function part(character, ...)
	for _, name in { ... } do
		local found = character:FindFirstChild(name)
		if found and found:IsA("BasePart") then
			return found
		end
	end
	return nil
end

local function paint(target, color, material, reflectance)
	if not target then
		return
	end
	target.Color = color
	target.Material = material or Enum.Material.SmoothPlastic
	target.Reflectance = reflectance or 0
	if target:IsA("MeshPart") then
		target.TextureID = "" -- la texture de l'avatar masquerait la couleur
	end
	local surface = target:FindFirstChildOfClass("SurfaceAppearance")
	if surface then
		surface:Destroy()
	end
end

-- Contraste lisible (numéro / nom) sur une couleur
local function contrastOn(color)
	local luminance = 0.299 * color.R + 0.587 * color.G + 0.114 * color.B
	return luminance > 0.6 and DARK or WHITE
end

local function surfaceGui(target, face, name)
	local gui = Instance.new("SurfaceGui")
	gui.Name = GUI_PREFIX .. name
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.LightInfluence = 1
	gui.Parent = target
	return gui
end

local function frame(parent, props)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	for key, value in props do
		f[key] = value
	end
	f.Parent = parent
	return f
end

local function label(parent, text, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBlack
	l.TextScaled = true
	l.Text = text
	for key, value in props do
		l[key] = value
	end
	l.Parent = parent
	return l
end

-- Motif dessiné sur une face du torse
local function drawPattern(gui, pattern, accent, teamColor)
	if pattern == "Stripes" then
		for i = 0, 2 do
			frame(gui, {
				Position = UDim2.fromScale(0.12 + i * 0.3, 0),
				Size = UDim2.fromScale(0.14, 1),
				BackgroundColor3 = accent,
			})
		end
	elseif pattern == "Band" then -- bande verticale centrale, bordée de blanc
		frame(gui, { Position = UDim2.fromScale(0.3, 0), Size = UDim2.fromScale(0.4, 1), BackgroundColor3 = WHITE })
		frame(gui, { Position = UDim2.fromScale(0.34, 0), Size = UDim2.fromScale(0.32, 1), BackgroundColor3 = accent })
	elseif pattern == "Pinstripes" then
		for i = 0, 6 do
			frame(gui, {
				Position = UDim2.fromScale(0.06 + i * 0.145, 0),
				Size = UDim2.fromScale(0.03, 1),
				BackgroundColor3 = accent,
			})
		end
	elseif pattern == "Checks" then
		for i = 0, 3 do
			for j = 0, 3 do
				if (i + j) % 2 == 1 then
					frame(gui, {
						Position = UDim2.fromScale(i * 0.25, j * 0.25),
						Size = UDim2.fromScale(0.25, 0.25),
						BackgroundColor3 = accent,
					})
				end
			end
		end
	elseif pattern == "Hoops" then
		for i = 0, 2 do
			frame(gui, {
				Position = UDim2.fromScale(0, 0.1 + i * 0.3),
				Size = UDim2.fromScale(1, 0.14),
				BackgroundColor3 = accent,
			})
		end
	elseif pattern == "Halves" then
		frame(gui, { Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.5, 1), BackgroundColor3 = accent })
	elseif pattern == "Sash" then
		frame(gui, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1.6, 0.2),
			Rotation = 40,
			BackgroundColor3 = accent,
		})
		gui.ClipsDescendants = true
	elseif pattern == "Gradient" then
		local f = frame(gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE })
		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(teamColor, accent)
		gradient.Rotation = 90
		gradient.Parent = f
	elseif pattern == "Collar" then
		frame(gui, { Size = UDim2.fromScale(1, 0.12), BackgroundColor3 = accent })
	end
end

-- Dégradé d'une collection, sur toutes les faces d'une partie du corps
local function drawStops(target, stops)
	if not target then
		return
	end
	local keypoints = {}
	for index, c in stops do
		table.insert(keypoints, ColorSequenceKeypoint.new((index - 1) / (#stops - 1), NationData.toColor3(c)))
	end
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right } do
		local f = frame(surfaceGui(target, face, "Stops" .. face.Name), {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
		})
		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(keypoints)
		gradient.Rotation = 90
		gradient.Parent = f
	end
end

local function weldAccessory(folder, base, size, cframe, color, shape, material)
	if not base then
		return nil
	end
	local p = Instance.new("Part")
	p.Name = "KitAccessory"
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Massless = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = p
	weld.Part1 = base
	weld.Parent = p
	p.Parent = folder
	return p
end

-- Anneau (cylindre vertical) autour d'un membre
local function ring(folder, base, height, scale, offsetY, color)
	if not base then
		return
	end
	local diameter = math.max(base.Size.X, base.Size.Z) * scale
	local cf = base.CFrame * CFrame.new(0, offsetY, 0) * CFrame.Angles(0, 0, math.pi / 2)
	weldAccessory(folder, base, Vector3.new(height, diameter, diameter), cf, color, Enum.PartType.Cylinder)
end

-- Finitions en relief : col, ourlets, genoux nus, revers des chaussettes, semelles et bande des chaussures
local function buildDetails(character, folder, trim, shoeAccent)
	local head = part(character, "Head")
	local skin = head and head.Color or Color3.fromRGB(204, 142, 105) -- la tête n'est jamais repeinte
	local function band(base, y, height, scale, color)
		if base then
			local size = Vector3.new(base.Size.X * scale, height, base.Size.Z * scale)
			weldAccessory(folder, base, size, base.CFrame * CFrame.new(0, base.Size.Y * y, 0), color)
		end
	end
	local torso = part(character, "UpperTorso")
	if torso then
		local size = Vector3.new(torso.Size.X * 0.44, 0.14, torso.Size.Z * 0.92)
		weldAccessory(folder, torso, size, torso.CFrame * CFrame.new(0, torso.Size.Y * 0.5, 0), trim)
	end
	for _, side in { "Left", "Right" } do
		band(part(character, side .. "UpperArm"), -0.45, 0.12, 1.08, trim)
		band(part(character, side .. "UpperLeg"), -0.46, 0.1, 1.08, trim)
		local shin = part(character, side .. "LowerLeg")
		if shin then
			band(shin, 0.36, shin.Size.Y * 0.28, 1.03, skin)
			band(shin, 0.18, 0.12, 1.08, trim)
		end
		local foot = part(character, side .. "Foot")
		if foot then
			band(foot, -0.5, 0.1, 1.06, DARK)
			local stripe = Vector3.new(foot.Size.X * 1.05, foot.Size.Y * 0.5, foot.Size.Z * 0.16)
			weldAccessory(folder, foot, stripe, foot.CFrame, shoeAccent)
		end
	end
end

local function buildAccessories(character, folder, accessories, accent)
	local head = part(character, "Head")
	for _, itemId in accessories do
		if itemId == "Headband" and head then
			ring(folder, head, 0.28, 1.08, head.Size.Y * 0.2, accent)
		elseif itemId == "NeckWarmer" and head then
			ring(folder, head, 0.4, 0.85, -head.Size.Y * 0.55, accent)
		elseif itemId == "Captain" then
			local arm = part(character, "LeftUpperArm", "Left Arm")
			if arm then
				ring(folder, arm, 0.35, 1.2, arm.Size.Y * 0.15, Color3.fromRGB(240, 190, 50))
			end
		elseif itemId == "Wristbands" then
			for _, name in { "LeftLowerArm", "RightLowerArm" } do
				local arm = part(character, name)
				if arm then
					ring(folder, arm, 0.3, 1.2, -arm.Size.Y * 0.32, accent)
				end
			end
			for _, name in { "Left Arm", "Right Arm" } do -- R6
				local arm = part(character, name)
				if arm then
					ring(folder, arm, 0.3, 1.15, -arm.Size.Y * 0.32, accent)
				end
			end
		elseif itemId == "Gloves" then
			for _, name in { "LeftHand", "RightHand" } do
				paint(part(character, name), accent)
			end
		elseif itemId == "Glasses" and head then
			local cf = head.CFrame * CFrame.new(0, head.Size.Y * 0.08, -head.Size.Z * 0.5 - 0.03)
			weldAccessory(folder, head, Vector3.new(head.Size.X * 0.85, 0.2, 0.08), cf, DARK, nil, Enum.Material.Glass)
		end
	end
end

local function tintHair(character, tintId)
	local tint = CustomizationDefinitions.getItem("HairTints", tintId)
	local color = tint and tint.color or Color3.new(1, 1, 1)
	for _, child in character:GetChildren() do
		if child:IsA("Accessory") and child.AccessoryType == Enum.AccessoryType.Hair then
			local handle = child:FindFirstChild("Handle")
			local mesh = handle and handle:FindFirstChildOfClass("SpecialMesh")
			if mesh then
				-- VertexColor multiplie la texture : possible seulement sur les maillages "SpecialMesh"
				mesh.VertexColor = Vector3.new(color.R, color.G, color.B)
			end
		end
	end
end

-- Coiffure et barbe du catalogue : ellipsoïdes soudés à la tête
local function buildHair(character, folder, appearance)
	local head = part(character, "Head")
	local custom = (appearance.Hairstyle or "Avatar") ~= "Avatar"
	for _, child in character:GetChildren() do
		if child:IsA("Accessory") and child.AccessoryType == Enum.AccessoryType.Hair then
			local handle = child:FindFirstChild("Handle")
			if handle then
				handle.Transparency = custom and 1 or 0 -- les cheveux de l'avatar laissent la place
			end
		end
	end
	if not head then
		return
	end
	local tint = CustomizationDefinitions.getItem("HairTints", appearance.HairTint)
	local color = tint and tint.color or NationData.toColor3(HairDefinitions.NaturalColor)
	local scale = head.Size.Y / HairDefinitions.HeadSize
	for _, id in { appearance.Hairstyle or "Avatar", appearance.Beard or "None" } do
		for _, p in HairDefinitions.build(id) do
			local cframe = head.CFrame
				* CFrame.new(p[1] * scale, p[2] * scale, p[3] * scale)
				* CFrame.Angles(math.rad(p[7]), math.rad(p[8]), math.rad(p[9]))
			local size = Vector3.new(p[4], p[5], p[6]) * scale
			local strand = weldAccessory(folder, head, size, cframe, color)
			strand.Name = "Hair"
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = strand
		end
	end
end

local function cleanup(character)
	local old = character:FindFirstChild(KIT_FOLDER)
	if old then
		old:Destroy()
	end
	for _, descendant in character:GetDescendants() do
		if descendant:IsA("SurfaceGui") and string.sub(descendant.Name, 1, #GUI_PREFIX) == GUI_PREFIX then
			descendant:Destroy()
		end
	end
	for _, child in character:GetChildren() do
		-- BodyColors réappliquerait les couleurs de peau de l'avatar par-dessus la tenue
		local isClassicClothing = child:IsA("Shirt")
			or child:IsA("Pants")
			or child:IsA("ShirtGraphic")
			or child:IsA("BodyColors")
		local isLayeredClothing = child:IsA("Accessory") and CLOTHING_TYPES[child.AccessoryType]
		if isClassicClothing or isLayeredClothing then
			child:Destroy()
		end
	end
end

--[[
	appearance : tenue validée (voir CustomizationDefinitions.DefaultAppearance)
	teamColor  : couleur principale du maillot
	playerName : nom affiché au dos (si appearance.ShowName)
	outfit     : résultat de NationData.resolveKit (nil = tenue unie teamColor : gardien, arbitre)
]]
function AppearanceBuilder.apply(character, appearance, teamColor, playerName, outfit)
	appearance = appearance or CustomizationDefinitions.DefaultAppearance
	local items = CustomizationDefinitions.Items
	local accentItem = items.Accents[appearance.Accent] or items.Accents.White
	local accent = accentItem.color
	-- Tenue dessinée (nation, légendaire, collection) ; « Classique » garde les motifs du joueur
	local kit = outfit and not outfit.classic and outfit.kit or nil
	local pattern = appearance.Pattern
	if outfit then
		teamColor = NationData.toColor3(outfit.kit.shirt)
	end
	if kit then
		pattern = kit.pattern
		accent = NationData.toColor3(kit.accent or kit.trim)
	end
	local stops = kit and outfit.club and outfit.club.stops
	local images = kit and KitAssets[outfit.key]

	cleanup(character)
	local folder = Instance.new("Folder")
	folder.Name = KIT_FOLDER
	folder.Parent = character

	-- Couleurs du corps
	local function slotColor(slot, itemId, fallback)
		if itemId == "Team" or itemId == "Kit" then -- assorti à la tenue
			local source = outfit and outfit.kit[slot == "Shorts" and "shorts" or "socks"]
			return source and NationData.toColor3(source) or teamColor
		elseif itemId == "Accent" then
			return accent
		end
		local item = items[slot][itemId]
		return item and item.color or fallback
	end
	local shortsColor = slotColor("Shorts", appearance.Shorts, teamColor)
	local socksColor = slotColor("Socks", appearance.Socks, WHITE)
	local shoes = items.Shoes[appearance.Shoes] or items.Shoes.Black

	local torso = part(character, "UpperTorso", "Torso")
	paint(torso, teamColor)
	paint(part(character, "LeftUpperArm"), teamColor)
	paint(part(character, "RightUpperArm"), teamColor)
	paint(part(character, "LowerTorso"), shortsColor)
	paint(part(character, "LeftUpperLeg", "Left Leg"), shortsColor)
	paint(part(character, "RightUpperLeg", "Right Leg"), shortsColor)
	paint(part(character, "LeftLowerLeg"), socksColor)
	paint(part(character, "RightLowerLeg"), socksColor)
	for _, name in { "LeftFoot", "RightFoot" } do
		paint(part(character, name), shoes.color, shoes.material, shoes.reflectance)
	end

	-- Images importées (KitAssets), posées par-dessus les couleurs
	if images then
		if images.shirt then
			local shirt = Instance.new("Shirt")
			shirt.ShirtTemplate = images.shirt
			shirt.Parent = character
		end
		if images.pants and appearance.Shorts == "Team" and appearance.Socks == "Kit" then
			local pants = Instance.new("Pants")
			pants.PantsTemplate = images.pants
			pants.Parent = character
		end
		pattern = "Plain"
	elseif stops then
		drawStops(torso, stops)
		drawStops(part(character, "LeftUpperArm"), stops)
		drawStops(part(character, "RightUpperArm"), stops)
	end

	-- Maillot : motif devant / derrière, numéro, nom
	if torso then
		local numberColor = (pattern == "Plain" or pattern == "Collar") and accent or contrastOn(teamColor)
		if stops then
			numberColor = WHITE
		elseif kit and kit.number then
			numberColor = NationData.toColor3(kit.number)
		end
		local front = surfaceGui(torso, Enum.NormalId.Front, "Front")
		front.ZOffset = 1 -- au-dessus du dégradé
		drawPattern(front, pattern, accent, teamColor)
		if kit and not images then
			frame(front, { Size = UDim2.fromScale(1, 0.07), BackgroundColor3 = NationData.toColor3(kit.trim) })
			if outfit.nation then
				FlagBuilder.create(outfit.nation.id, {
					Position = UDim2.fromScale(0.12, 0.2),
					Size = UDim2.fromScale(0.27, 0.18),
					SizeConstraint = Enum.SizeConstraint.RelativeXX,
					ZIndex = 3,
					Parent = front,
				})
			end
		end
		if not appearance.HideNumber then
			label(front, tostring(appearance.Number), {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(0.88, 0.16),
				Size = UDim2.fromScale(0.26, 0.26),
				TextColor3 = numberColor,
				TextStrokeColor3 = contrastOn(numberColor),
				TextStrokeTransparency = 0.4,
			})
		end

		local back = surfaceGui(torso, Enum.NormalId.Back, "Back")
		back.ZOffset = 1
		drawPattern(back, pattern, accent, teamColor)
		if kit and not images then
			frame(back, { Size = UDim2.fromScale(1, 0.05), BackgroundColor3 = NationData.toColor3(kit.trim) })
		end
		if appearance.ShowName and playerName then
			label(back, NationData.upper(playerName), {
				Position = UDim2.fromScale(0.08, 0.06),
				Size = UDim2.fromScale(0.84, 0.18),
				TextColor3 = numberColor,
				TextStrokeColor3 = contrastOn(numberColor),
				TextStrokeTransparency = 0.4,
			})
		end
		if not appearance.HideNumber then
			label(back, tostring(appearance.Number), {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0.26),
				Size = UDim2.fromScale(0.7, 0.6),
				TextColor3 = numberColor,
				TextStrokeColor3 = contrastOn(numberColor),
				TextStrokeTransparency = 0.3,
			})
		end
	end

	buildDetails(character, folder, kit and NationData.toColor3(kit.trim) or accent, contrastOn(shoes.color))
	buildAccessories(character, folder, appearance.Accessories or {}, accent)
	tintHair(character, appearance.HairTint)
	buildHair(character, folder, appearance)
end

return AppearanceBuilder
