--[[
	AppearanceBuilder (ModuleScript) — ReplicatedStorage/Modules/AppearanceBuilder
	Habille le corps d'un footballeur (BodyRig), sans asset externe obligatoire :
	  - peint les pièces : maillot, short, chaussettes, chaussures, peau
	  - dessine motif, drapeau, numéro et nom sur les plaques du torse (SurfaceGui)
	  - dessine le visage (FaceBuilder), pose la coiffure, la barbe et les accessoires
	Utilisé par le serveur (vrai personnage, vu par tous) ET par le client (aperçu dans le menu MON JOUEUR).
	Avec une tenue de NationData (outfit), dessine aussi dégradé, drapeau, et l'image importée s'il y en a une
	(KitAssets). Ré-appliquer remplace proprement la tenue précédente.
]]

local BodyRig = require(script.Parent.BodyRig)
local CustomizationDefinitions = require(script.Parent.CustomizationDefinitions)
local FaceBuilder = require(script.Parent.FaceBuilder)
local FlagBuilder = require(script.Parent.FlagBuilder)
local HairDefinitions = require(script.Parent.HairDefinitions)
local KitAssets = require(script.Parent.KitAssets)
local NationData = require(script.Parent.NationData)

local AppearanceBuilder = {}

local KIT_FOLDER = "URFKit"
local GUI_PREFIX = "URFKit_"
local WHITE = Color3.fromRGB(245, 245, 245)
local DARK = Color3.fromRGB(20, 20, 24)
local SCALE = BodyRig.Scale

local function paint(target, color, material, reflectance)
	if target then
		target.Color = color
		target.Material = material or Enum.Material.SmoothPlastic
		target.Reflectance = reflectance or 0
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

-- Image importée (KitAssets) sur toute la plaque
local function image(gui, id)
	local picture = Instance.new("ImageLabel")
	picture.Size = UDim2.fromScale(1, 1)
	picture.BackgroundTransparency = 1
	picture.Image = id
	picture.Parent = gui
end

-- Motif dessiné sur une plaque du torse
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
	end -- « Plain » et « Collar » : le col et l'ourlet sont des pièces du corps
end

-- Dégradé d'une collection sur une plaque du torse, fondu sur les bords dans la couleur du maillot
local function drawStops(gui, stops)
	local keypoints = {}
	for index, c in stops do
		table.insert(keypoints, ColorSequenceKeypoint.new((index - 1) / (#stops - 1), NationData.toColor3(c)))
	end
	local parent = gui
	for _, rotation in { 0, 90 } do -- bords gauche et droit, puis haut et bas
		local group = Instance.new("CanvasGroup")
		group.Size = UDim2.fromScale(1, 1)
		group.BackgroundTransparency = 1
		group.BorderSizePixel = 0
		local fade = Instance.new("UIGradient")
		fade.Rotation = rotation
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.16, 0),
			NumberSequenceKeypoint.new(0.84, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = group
		group.Parent = parent
		parent = group
	end
	local f = frame(parent, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1) })
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(keypoints)
	gradient.Rotation = 90
	gradient.Parent = f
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

local function sphere(part)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
end

-- Anneau (cylindre vertical) autour d'un membre, à la hauteur donnée depuis son centre
local function ring(folder, base, height, diameter, offsetY, color)
	if base then
		local cf = base.CFrame * CFrame.new(0, offsetY * SCALE, 0) * CFrame.Angles(0, 0, math.pi / 2)
		local size = Vector3.new(height, diameter, diameter) * SCALE
		weldAccessory(folder, base, size, cf, color, Enum.PartType.Cylinder)
	end
end

local function buildAccessories(character, folder, accessories, accent)
	local head = character:FindFirstChild("Head")
	for _, itemId in accessories do
		if itemId == "Headband" and head then
			ring(folder, head, 0.2, 1.27, 0.3, accent)
		elseif itemId == "NeckWarmer" and head then
			ring(folder, head, 0.36, 0.86, -0.68, accent)
		elseif itemId == "Captain" then
			ring(folder, character:FindFirstChild("LeftUpperArm"), 0.3, 0.84, 0.12, Color3.fromRGB(240, 190, 50))
		elseif itemId == "Wristbands" then
			ring(folder, character:FindFirstChild("LeftLowerArm"), 0.26, 0.6, -0.3, accent)
			ring(folder, character:FindFirstChild("RightLowerArm"), 0.26, 0.6, -0.3, accent)
		elseif itemId == "Glasses" and head then
			for _, x in { -0.19, 0.19 } do
				local cf = head.CFrame * CFrame.new(Vector3.new(x, 0.045, -0.62) * SCALE)
				weldAccessory(folder, head, Vector3.new(0.34, 0.24, 0.06) * SCALE, cf, DARK, nil, Enum.Material.Glass)
			end
			local bar = head.CFrame * CFrame.new(Vector3.new(0, 0.1, -0.62) * SCALE)
			weldAccessory(folder, head, Vector3.new(0.9, 0.06, 0.06) * SCALE, bar, DARK)
		end
	end
end

local function hairColor(appearance)
	local tint = CustomizationDefinitions.getItem("HairTints", appearance.HairTint)
	return tint and tint.color or NationData.toColor3(HairDefinitions.NaturalColor)
end

-- Coiffure et barbe du catalogue : ellipsoïdes soudés à la tête
local function buildHair(character, folder, appearance)
	local head = character:FindFirstChild("Head")
	if not head then
		return
	end
	local color = hairColor(appearance)
	-- Le catalogue est dessiné sur une tête de 1,2 : la nôtre est un peu plus haute que large
	local scale = SCALE * 1.2 / HairDefinitions.HeadSize
	for _, id in { appearance.Hairstyle or "Chauve", appearance.Beard or "None" } do
		for _, p in HairDefinitions.build(id) do
			local cframe = head.CFrame
				* CFrame.new(p[1] * scale * 1.03, p[2] * scale * 1.06, p[3] * scale * 1.03)
				* CFrame.Angles(math.rad(p[7]), math.rad(p[8]), math.rad(p[9]))
			local size = Vector3.new(p[4], p[5], p[6]) * scale * 1.05
			local strand = weldAccessory(folder, head, size, cframe, color)
			strand.Name = "Hair"
			sphere(strand)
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
		-- Rien de l'avatar Roblox ne doit rester par-dessus le corps du jeu
		if child:IsA("Accessory") or child:IsA("Clothing") or child:IsA("ShirtGraphic") or child:IsA("BodyColors") then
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

	local tone = CustomizationDefinitions.getItem("Skins", appearance.Skin)
	local skin = tone and tone.color or character:GetAttribute("Skin") or BodyRig.DefaultSkin
	local trim = kit and NationData.toColor3(kit.trim) or accent
	local gloves = table.find(appearance.Accessories or {}, "Gloves") ~= nil
	local body = BodyRig.setGloves(character, gloves)
	local sleeves = stops and NationData.toColor3(stops[1]) or teamColor
	local chest = stops and NationData.toColor3(stops[math.ceil(#stops / 2)]) or teamColor
	paint(body.Chest, chest)
	paint(body.Hem, trim)
	paint(body.Collar, trim)
	paint(body.Hips, shortsColor)
	for _, name in { "Neck", "Skull", "LeftEar", "RightEar" } do
		paint(body[name], skin)
	end
	for _, side in { "Left", "Right" } do
		paint(body[side .. "Sleeve"], sleeves)
		paint(body[side .. "Cuff"], trim)
		paint(body[side .. "Elbow"], skin)
		paint(body[side .. "Forearm"], skin)
		paint(body[side .. "Hand"], gloves and accent or skin)
		paint(body[side .. "Thigh"], shortsColor)
		paint(body[side .. "Knee"], skin)
		paint(body[side .. "Sock"], socksColor)
		paint(body[side .. "SockBand"], trim)
		paint(body[side .. "Shoe"], shoes.color, shoes.material, shoes.reflectance)
		paint(body[side .. "Sole"], contrastOn(shoes.color))
	end
	if body.Face then
		FaceBuilder.draw(body.Face, hairColor(appearance))
	end

	local shirtFront, shirtBack = body.ShirtFront, body.ShirtBack
	if images then
		pattern = "Plain"
	end

	-- Maillot : motif devant / derrière, numéro, nom
	if shirtFront and shirtBack then
		local numberColor = (pattern == "Plain" or pattern == "Collar") and accent or contrastOn(teamColor)
		if stops then
			numberColor = WHITE
		elseif kit and kit.number then
			numberColor = NationData.toColor3(kit.number)
		end
		local front = surfaceGui(shirtFront, Enum.NormalId.Front, "Front")
		if images and images.front then
			image(front, images.front)
		elseif stops then
			drawStops(front, stops)
		else
			drawPattern(front, pattern, accent, teamColor)
		end
		if kit and not images then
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
				Position = UDim2.fromScale(0.9, 0.12),
				Size = UDim2.fromScale(0.34, 0.32),
				TextColor3 = numberColor,
				TextStrokeColor3 = contrastOn(numberColor),
				TextStrokeTransparency = 0.4,
			})
		end

		local back = surfaceGui(shirtBack, Enum.NormalId.Back, "Back")
		if images and images.back then
			image(back, images.back)
		elseif stops then
			drawStops(back, stops)
		else
			drawPattern(back, pattern, accent, teamColor)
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

	buildAccessories(character, folder, appearance.Accessories or {}, accent)
	buildHair(character, folder, appearance)
end

return AppearanceBuilder
