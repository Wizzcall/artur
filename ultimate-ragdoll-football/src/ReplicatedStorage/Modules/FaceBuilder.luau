--[[
	FaceBuilder (ModuleScript) — ReplicatedStorage/Modules/FaceBuilder
	Visages dessinés par le code (aucune image) sur la plaque « Face » du corps (BodyRig).
	  FaceBuilder.draw(plaque, cheveux) : construit le visage
	  FaceBuilder.set(plaque, humeur)         : Calme, Concentre, Joie, Decu, Choc, Ferme (yeux clos)
	Le serveur construit, chaque client change l'humeur selon le match (FaceFX).
	Coordonnées dans un carré de 512, comme sur un dessin : (256, 256) = milieu du visage.
]]

local FaceBuilder = {}

local max = math.max
local EYE_Y = 240 -- milieu des yeux
local EYE_X = 82 -- écart de chaque œil au milieu du visage

local GUI = "URFFace"
local INK = Color3.fromRGB(38, 18, 12)
local EYE = Color3.fromRGB(246, 244, 240)
local IRIS = Color3.fromRGB(74, 42, 26)
local MOUTH = Color3.fromRGB(66, 14, 18)
local TONGUE = Color3.fromRGB(196, 88, 98)

-- brow : hauteur, inclinaison (+ = sourcils froncés) · lid : bas de la paupière · eye : hauteur de l'œil
-- gaze : décalage du regard vers le bas · mouth : bouche affichée
local MOODS = {
	Calme = { brow = 180, tilt = 5, lid = 212, eye = 78, gaze = 0, mouth = "Smile" },
	Concentre = { brow = 194, tilt = 13, lid = 220, eye = 78, gaze = 0, mouth = "Flat" },
	Joie = { brow = 162, tilt = -6, lid = 198, eye = 82, gaze = -2, mouth = "Shout" },
	Decu = { brow = 180, tilt = -15, lid = 222, eye = 76, gaze = 8, mouth = "Sad" },
	Choc = { brow = 150, tilt = -8, lid = 190, eye = 94, gaze = 0, mouth = "Round" },
	Ferme = { closed = true },
}

local function shape(parent, name, x, y, w, h, color, props)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(x / 512, y / 512)
	frame.Size = UDim2.fromScale(w / 512, h / 512)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	for key, value in props or {} do
		if key ~= "Corner" then
			frame[key] = value
		end
	end
	local corner = props and props.Corner or 0.5
	if corner > 0 then
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(corner, 0)
		round.Parent = frame
	end
	frame.Parent = parent
	return frame
end

-- Arc de cercle : un anneau dont on ne voit qu'une tranche (window = haut et bas visibles)
local function arc(parent, name, y, radius, top, bottom)
	local window = Instance.new("Frame")
	window.Name = name
	window.BackgroundTransparency = 1
	window.ClipsDescendants = true
	window.Position = UDim2.fromScale(0, top / 512)
	window.Size = UDim2.fromScale(1, (bottom - top) / 512)
	local ring = Instance.new("Frame")
	ring.BackgroundTransparency = 1
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, (y - top) / (bottom - top))
	ring.Size = UDim2.fromScale(radius * 2 / 512, radius * 2 / (bottom - top))
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = ring
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 5
	stroke.Color = INK
	stroke.Parent = ring
	ring.Parent = window
	window.Parent = parent
	return window
end

function FaceBuilder.draw(plate, hair)
	local old = plate:FindFirstChild(GUI)
	if old then
		old:Destroy()
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = GUI
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(256, 256)
	gui.LightInfluence = 1
	local brows = hair and hair:Lerp(INK, 0.45) or INK
	for _, side in { -1, 1 } do
		local name = side < 0 and "Left" or "Right"
		local x = 256 + side * EYE_X
		-- La paupière est le haut d'une fenêtre qui coupe l'œil : rien n'est peint par-dessus la peau
		local window = Instance.new("Frame")
		window.Name = name .. "Eye"
		window.BackgroundTransparency = 1
		window.ClipsDescendants = true
		window.AnchorPoint = Vector2.new(0.5, 0)
		window.Parent = gui
		local eye = shape(window, "Ball", 256, 256, 512, 512, EYE)
		-- Dans l'œil : tailles relatives à l'œil
		local iris = shape(eye, "Iris", 256 - side * 40, 262, 326, 390, IRIS, { ZIndex = 2 })
		shape(iris, "Pupil", 256, 256, 270, 290, Color3.new(0, 0, 0), { ZIndex = 3 })
		shape(iris, "Shine", 330, 150, 170, 170, Color3.new(1, 1, 1), { ZIndex = 4 })
		shape(gui, name .. "Lash", x, 214, 82, 9, INK, { ZIndex = 6, BackgroundTransparency = 0.15 })
		shape(gui, name .. "Shut", x, 244, 72, 9, INK, { ZIndex = 6, Visible = false })
		shape(gui, name .. "Brow", 256 + side * (EYE_X + 2), 184, 104, 21, brows, { ZIndex = 7 })
	end
	shape(gui, "Nose", 256, 302, 38, 9, INK, { BackgroundTransparency = 0.72 })
	-- Bouches : une seule visible à la fois
	arc(gui, "Smile", 300, 82, 360, 392)
	shape(gui, "Flat", 256, 374, 96, 10, INK)
	arc(gui, "Sad", 440, 74, 360, 388)
	shape(gui, "Round", 256, 384, 66, 78, MOUTH)
	local shout = shape(gui, "Shout", 256, 392, 160, 100, MOUTH, { Corner = 0.42 })
	shape(shout, "Tongue", 256, 420, 270, 170, TONGUE, { ZIndex = 2 })
	shape(shout, "Teeth", 256, 108, 400, 130, EYE, { ZIndex = 3 })
	gui.Parent = plate
	FaceBuilder.set(plate, "Calme")
end

function FaceBuilder.set(plate, mood)
	local gui = plate:FindFirstChild(GUI)
	local look = MOODS[mood]
	if not gui or not look then
		return
	end
	for _, name in { "Left", "Right" } do
		local eye, brow = gui:FindFirstChild(name .. "Eye"), gui:FindFirstChild(name .. "Brow")
		local ball, lash = eye and eye:FindFirstChild("Ball"), gui:FindFirstChild(name .. "Lash")
		local shut = gui:FindFirstChild(name .. "Shut")
		if not (eye and ball and brow and lash and shut) then
			return -- pas encore entièrement reçu
		end
		eye.Visible, lash.Visible = not look.closed, not look.closed
		shut.Visible = look.closed == true
		if not look.closed then
			local side = name == "Left" and -1 or 1
			local x = 256 + side * EYE_X
			-- Fenêtre : de la paupière au bas de l'œil
			local top = max(look.lid, EYE_Y - look.eye / 2)
			local height = EYE_Y + look.eye / 2 - top
			eye.Position = UDim2.fromScale(x / 512, top / 512)
			eye.Size = UDim2.fromScale((look.eye + 4) / 512, height / 512)
			ball.Position = UDim2.fromScale(0.5, (EYE_Y - top) / height)
			ball.Size = UDim2.fromScale(look.eye / (look.eye + 4), look.eye / height)
			local iris = ball:FindFirstChild("Iris")
			if iris then
				iris.Position = UDim2.fromScale(0.5 - side * 0.08, 0.51 + look.gaze / look.eye)
			end
			lash.Position = UDim2.fromScale(x / 512, look.lid / 512)
			lash.Rotation = side * -look.tilt * 0.5
			lash.Visible = look.lid > 205
			brow.Position = UDim2.fromScale((256 + side * (EYE_X + 2)) / 512, look.brow / 512)
			brow.Rotation = side * -look.tilt
		end
	end
	if look.mouth then
		for _, name in { "Smile", "Flat", "Sad", "Round", "Shout" } do
			local mouth = gui:FindFirstChild(name)
			if mouth then
				mouth.Visible = name == look.mouth
			end
		end
	end
	plate:SetAttribute("Mood", mood)
end

return FaceBuilder
