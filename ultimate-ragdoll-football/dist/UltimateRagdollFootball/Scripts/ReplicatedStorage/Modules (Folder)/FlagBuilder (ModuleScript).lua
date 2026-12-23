--[[
	FlagBuilder (ModuleScript) — ReplicatedStorage/Modules/FlagBuilder
	Dessine un drapeau de NationData avec des Frames (aucune image à importer).
	FlagBuilder.draw(parent, flag) remplit « parent », à garder au format 3:2.
]]

local NationData = require(script.Parent.NationData)

local FlagBuilder = {}

local color = NationData.toColor3

local function frame(parent, x, y, w, h, c, zIndex)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.BackgroundColor3 = color(c)
	f.ZIndex = zIndex or 1
	f.Parent = parent
	return f
end

-- r relatif à la hauteur : largeur divisée par 1,5 (format 3:2)
local function disc(parent, x, y, r, c, zIndex)
	local f = frame(parent, x - r / 1.5, y - r, 2 * r / 1.5, 2 * r, c, zIndex)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = f
	return f
end

local function drawBase(parent, base)
	if base.kind == "V" or base.kind == "H" then
		local total = 0
		for i in base.colors do
			total += base.weights and base.weights[i] or 1
		end
		local position = 0
		for i, c in base.colors do
			local size = (base.weights and base.weights[i] or 1) / total
			if base.kind == "V" then
				frame(parent, position, 0, size, 1, c)
			else
				frame(parent, 0, position, 1, size, c)
			end
			position += size
		end
	elseif base.kind == "Solid" then
		frame(parent, 0, 0, 1, 1, base.color)
	else -- "Cross" et "Nordic"
		frame(parent, 0, 0, 1, 1, base.bg)
		local cx = base.kind == "Nordic" and 0.36 or 0.5
		if base.short then
			frame(parent, 0.29, 0.4, 0.42, 0.2, base.cross)
			frame(parent, 0.5 - 0.0667, 0.18, 0.1333, 0.64, base.cross)
		else
			frame(parent, 0, 0.4, 1, 0.2, base.cross)
			frame(parent, cx - 0.0667, 0, 0.1333, 1, base.cross)
		end
	end
end

-- Croissant = disque plein, puis disque « découpé » aux couleurs du fond
local function drawCrescent(parent, base, shape)
	disc(parent, shape.x, shape.y, shape.r, shape.color, 3)
	local r = shape.r * 0.8
	local x = shape.x + shape.r * 0.28 / 1.5
	local background = shape.cut or base.color
	if background then
		disc(parent, x, shape.y, r, background, 4)
		return
	end
	-- Fond à deux bandes verticales : la découpe reprend la limite entre les deux couleurs
	local cut = disc(parent, x, shape.y, r, { 255, 255, 255 }, 4)
	local left = x - r / 1.5
	local split = math.clamp((0.5 - left) / (2 * r / 1.5), 0.01, 0.98)
	local a, b = color(base.colors[1]), color(base.colors[2])
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, a),
		ColorSequenceKeypoint.new(split, a),
		ColorSequenceKeypoint.new(split + 0.01, b),
		ColorSequenceKeypoint.new(1, b),
	})
	gradient.Parent = cut
end

local function drawShape(parent, base, shape)
	if shape.shape == "circle" then
		disc(parent, shape.x, shape.y, shape.r, shape.color, 3)
	elseif shape.shape == "crescent" then
		drawCrescent(parent, base, shape)
	elseif shape.shape == "star" then
		local star = Instance.new("TextLabel")
		star.BackgroundTransparency = 1
		star.Font = Enum.Font.GothamBold
		star.Text = "★"
		star.TextScaled = true
		star.TextColor3 = color(shape.color)
		local r = shape.r * 1.45 -- le glyphe n'occupe pas toute la case
		star.Position = UDim2.fromScale(shape.x - r / 1.5, shape.y - r)
		star.Size = UDim2.fromScale(2 * r / 1.5, 2 * r)
		star.ZIndex = 5
		star.Parent = parent
	elseif shape.shape == "diamond" then
		local side = shape.h * 0.78
		local f = frame(parent, shape.x - side / 3, shape.y - side / 2, side / 1.5, side, shape.color, 2)
		f.Rotation = 45
	elseif shape.shape == "canton" then
		frame(parent, 0, 0, shape.w, shape.h, shape.color, 2)
	elseif shape.shape == "checker" then
		local cell = shape.size / shape.cells
		for i = 0, shape.cells - 1 do
			for j = 0, shape.cells - 1 do
				frame(
					parent,
					shape.x - shape.size / 3 + i * cell / 1.5,
					shape.y - shape.size / 2 + j * cell,
					cell / 1.5,
					cell,
					shape.colors[(i + j) % 2 + 1],
					3
				)
			end
		end
	elseif shape.shape == "dots" then
		for i = 0, shape.columns - 1 do
			for j = 0, shape.rows - 1 do
				local x = (i + 0.5) * shape.w / shape.columns
				local y = (j + 0.5) * shape.h / shape.rows
				disc(parent, x, y, 0.025, shape.color, 3)
			end
		end
	end
end

function FlagBuilder.draw(parent, flag)
	parent.ClipsDescendants = true
	drawBase(parent, flag.base)
	for _, shape in flag.extras or {} do
		drawShape(parent, flag.base, shape)
	end
end

-- Drapeau prêt à placer. props : propriétés du cadre (taille au format 3:2)
function FlagBuilder.create(nationId, props)
	local nation = NationData.ById[nationId]
	if not nation then
		return nil
	end
	local holder = Instance.new("Frame")
	holder.Name = "Flag"
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	for key, value in props do
		if key ~= "Parent" then
			holder[key] = value
		end
	end
	FlagBuilder.draw(holder, nation.flag)
	holder.Parent = props.Parent
	return holder
end

return FlagBuilder
