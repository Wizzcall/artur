--[[
	BodyRig (ModuleScript) — ReplicatedStorage/Modules/BodyRig
	Le corps des footballeurs, le même pour tous : joueurs, joueurs ordinateur, gardiens et arbitres.
	Aucun asset à importer, et l'avatar Roblox n'est pas utilisé (seulement sa couleur de peau, voir AppearanceManager).

	  1. Squelette : 15 membres invisibles et leurs Motor6D, aux noms R15. Le Humanoid, le ragdoll et les gestes
	     (BodyMotion, Poses) travaillent dessus.
	  2. Habillage : pièces arrondies soudées aux membres (dossier URFBody), peintes par AppearanceBuilder.
	     Chaque forme arrondie est assemblée UNE fois par le serveur au démarrage (GeometryService), rangée dans
	     ReplicatedStorage.URF_BodyShapes, puis copiée. Si l'assemblage échoue, une pièce droite la remplace.

	Repère : le personnage regarde vers -Z, sa droite est vers +X. Les cotes sont multipliées par SCALE.
]]

local GeometryService = game:GetService("GeometryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BodyRig = {}

local SCALE = 0.94
BodyRig.Scale = SCALE
BodyRig.RootHeight = 3 -- centre du HumanoidRootPart au-dessus des semelles
BodyRig.BodyFolder = "URFBody"
BodyRig.DefaultSkin = Color3.fromRGB(198, 134, 92)

local SHAPES_FOLDER = "URF_BodyShapes"
local HIP_HEIGHT = 3.11 * SCALE -- articulation du bassin au-dessus des semelles

---------------------------------------------------------------- Squelette

-- nom, taille, membre parent, articulation, position de l'articulation dans le repère du parent (depuis SON
-- articulation), centre du membre depuis l'articulation
local LIMBS = {
	{ "LowerTorso", { 1.42, 0.66, 0.88 }, "HumanoidRootPart", "Root", { 0, 0, 0 }, { 0, 0, 0 } },
	{ "UpperTorso", { 1.72, 1.66, 1 }, "LowerTorso", "Waist", { 0, 0.2, 0 }, { 0, 0.82, 0 } },
	{ "Head", { 1.2, 1.3, 1.18 }, "UpperTorso", "Neck", { 0, 1.78, 0 }, { 0, 0.66, -0.02 } },
}
for side, x in { Left = -1, Right = 1 } do
	for _, row in
		{
			{ "UpperArm", { 0.62, 1.1, 0.66 }, "UpperTorso", "Shoulder", { 0.97 * x, 1.36, 0 }, { 0, -0.42, 0 } },
			{ "LowerArm", { 0.48, 0.95, 0.5 }, side .. "UpperArm", "Elbow", { 0, -1, 0 }, { 0, -0.4, 0 } },
			{ "Hand", { 0.42, 0.44, 0.5 }, side .. "LowerArm", "Wrist", { 0, -0.86, 0 }, { 0, -0.17, -0.02 } },
			{ "UpperLeg", { 0.72, 1.3, 0.8 }, "LowerTorso", "Hip", { 0.37 * x, -0.18, 0 }, { 0, -0.6, 0 } },
			{ "LowerLeg", { 0.58, 1.24, 0.62 }, side .. "UpperLeg", "Knee", { 0, -1.36, 0 }, { 0, -0.6, 0 } },
			{ "Foot", { 0.58, 0.46, 1.16 }, side .. "LowerLeg", "Ankle", { 0, -1.24, 0 }, { 0, -0.1, -0.22 } },
		}
	do
		table.insert(LIMBS, { side .. row[1], row[2], row[3], side .. row[4], row[5], row[6] })
	end
end

local function vector(v)
	return Vector3.new(v[1], v[2], v[3]) * SCALE
end

-- Position des articulations, lue aussi par BodyMotion pour poser les pieds au sol
BodyRig.Joints = {} -- [articulation] = { part, parent, c0, c1 }
local centres = { HumanoidRootPart = Vector3.new(0, BodyRig.RootHeight - HIP_HEIGHT, 0) }
for _, limb in LIMBS do
	local name, parent, joint = limb[1], limb[3], limb[4]
	local centre = vector(limb[6])
	BodyRig.Joints[joint] = {
		part = name,
		parent = parent,
		c0 = CFrame.new(vector(limb[5]) - centres[parent]),
		c1 = CFrame.new(-centre),
	}
	centres[name] = centre
end

local function limbPart(name, size)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Transparency = 1
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

-- Personnage complet, debout à l'origine, sans parent et sans tenue (AppearanceBuilder.apply l'habille)
function BodyRig.create(name)
	local model = Instance.new("Model")
	model.Name = name
	local root = limbPart("HumanoidRootPart", Vector3.new(2, 2, 1))
	root.CFrame = CFrame.new(0, BodyRig.RootHeight, 0)
	root.Parent = model
	model.PrimaryPart = root
	local parts = { HumanoidRootPart = root }
	for _, limb in LIMBS do
		local part = limbPart(limb[1], vector(limb[2]))
		local joint = BodyRig.Joints[limb[4]]
		local parent = parts[limb[3]]
		part.CFrame = parent.CFrame * joint.c0 * joint.c1:Inverse()
		part.Parent = model
		parts[limb[1]] = part
		local motor = Instance.new("Motor6D")
		motor.Name = limb[4]
		motor.C0, motor.C1 = joint.c0, joint.c1
		motor.Part0, motor.Part1 = parent, part
		motor.Parent = part
	end
	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.AutomaticScalingEnabled = false
	humanoid.HipHeight = BodyRig.RootHeight - root.Size.Y / 2
	humanoid.BreakJointsOnDeath = false
	humanoid.Parent = model
	local animator = Instance.new("Animator")
	animator.Parent = humanoid
	return model
end

---------------------------------------------------------------- Formes arrondies

-- size = largeur, hauteur, profondeur ; round = rayon des bords ; low = largeur du bas (1 = droit)
-- band = arrondi vu de dessus seulement (bandes, semelles)
local SHAPES = {
	Hips = { size = { 1.42, 0.66, 0.88 }, round = 0.22 },
	Chest = { size = { 1.72, 1.66, 1 }, round = 0.26, low = 0.84 },
	Skull = { size = { 1.2, 1.3, 1.18 }, round = 0.46 },
	Sleeve = { size = { 0.66, 0.9, 0.7 }, round = 0.26 },
	Elbow = { size = { 0.48, 0.64, 0.5 }, round = 0.2 },
	Forearm = { size = { 0.47, 1.04, 0.5 }, round = 0.2 },
	Hand = { size = { 0.42, 0.48, 0.5 }, round = 0.17 },
	Glove = { size = { 0.62, 0.66, 0.5 }, round = 0.2 },
	Thigh = { size = { 0.77, 1.02, 0.88 }, round = 0.24 },
	Knee = { size = { 0.6, 0.86, 0.64 }, round = 0.24 },
	Sock = { size = { 0.6, 1.28, 0.64 }, round = 0.24, low = 0.86 },
	Shoe = { size = { 0.6, 0.44, 1.16 }, round = 0.2 },
	Cuff = { size = { 0.67, 0.12, 0.71 }, round = 0.25, band = true },
	SockBand = { size = { 0.63, 0.14, 0.67 }, round = 0.24, band = true },
	Sole = { size = { 0.54, 0.1, 1.1 }, round = 0.24, band = true },
	Collar = { size = { 0.78, 0.12, 0.72 }, round = 0.3, band = true },
	Hem = { size = { 1.51, 0.1, 1.03 }, round = 0.27, band = true },
}

local function add(list, shape, size, cframe)
	if size.X > 0.05 and size.Y > 0.05 and size.Z > 0.05 then
		table.insert(list, { shape = shape, size = size, cframe = cframe })
	end
end

local ALONG_Y = CFrame.Angles(0, 0, math.pi / 2) -- un cylindre Roblox est couché sur X
local ALONG_Z = CFrame.Angles(0, math.pi / 2, 0)

-- Pièces simples dont l'union donne la forme arrondie
function BodyRig.solids(id)
	local shape = SHAPES[id]
	local size, r = vector(shape.size), shape.round * SCALE
	local w, h, d = size.X, size.Y, size.Z
	local list = {}
	local z = d / 2 - r
	if shape.band then
		local x = w / 2 - r
		add(list, "Block", Vector3.new(w, h, 2 * z), CFrame.identity)
		add(list, "Block", Vector3.new(2 * x, h, d), CFrame.identity)
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				add(list, "Cylinder", Vector3.new(h, 2 * r, 2 * r), CFrame.new(sx * x, 0, sz * z) * ALONG_Y)
			end
		end
		return list, size
	end
	local y = h / 2 - r
	local top, bottom = w / 2 - r, w * (shape.low or 1) / 2 - r
	local length = math.sqrt((top - bottom) ^ 2 + (2 * y) ^ 2)
	local tilt = math.atan2(top - bottom, 2 * y)
	add(list, "Block", Vector3.new(2 * bottom, 2 * y, d), CFrame.identity) -- devant et dos
	add(list, "Block", Vector3.new(2 * top, 2 * r, 2 * z), CFrame.new(0, y, 0))
	add(list, "Block", Vector3.new(2 * bottom, 2 * r, 2 * z), CFrame.new(0, -y, 0))
	for _, sz in { -1, 1 } do
		add(list, "Cylinder", Vector3.new(2 * top, 2 * r, 2 * r), CFrame.new(0, y, sz * z))
		add(list, "Cylinder", Vector3.new(2 * bottom, 2 * r, 2 * r), CFrame.new(0, -y, sz * z))
	end
	for _, sx in { -1, 1 } do
		local edge = CFrame.new(sx * (top + bottom) / 2, 0, 0) * CFrame.Angles(0, 0, -sx * tilt)
		add(list, "Block", Vector3.new(2 * r, length, 2 * z), edge) -- côté
		if tilt > 0.001 then
			add(list, "Block", Vector3.new(r, length, d), edge * CFrame.new(-sx * r / 2, 0, 0))
		end
		add(list, "Cylinder", Vector3.new(2 * z, 2 * r, 2 * r), CFrame.new(sx * top, y, 0) * ALONG_Z)
		add(list, "Cylinder", Vector3.new(2 * z, 2 * r, 2 * r), CFrame.new(sx * bottom, -y, 0) * ALONG_Z)
		for _, sz in { -1, 1 } do
			add(list, "Cylinder", Vector3.new(length, 2 * r, 2 * r), edge * CFrame.new(0, 0, sz * z) * ALONG_Y)
			add(list, "Ball", Vector3.one * 2 * r, CFrame.new(sx * top, y, sz * z))
			add(list, "Ball", Vector3.one * 2 * r, CFrame.new(sx * bottom, -y, sz * z))
		end
	end
	return list, size
end

local function assemble(id)
	local list = BodyRig.solids(id)
	local parts = {}
	for _, solid in list do
		local part = Instance.new("Part")
		part.Shape = Enum.PartType[solid.shape]
		part.Size = solid.size
		part.CFrame = solid.cframe
		part.Anchored = true
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		table.insert(parts, part)
	end
	local main = table.remove(parts, 1)
	local results = GeometryService:UnionAsync(main, parts, {
		CollisionFidelity = Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Automatic,
		SplitApart = false,
	})
	local union = results[1]
	union.UsePartColor = true
	union.SmoothingAngle = 50
	return union
end

-- Serveur, au démarrage : assemble toutes les formes en même temps. Rend la main quand elles sont prêtes, ou
-- après 10 secondes au plus (les formes manquantes restent alors droites).
function BodyRig.prepare()
	local folder = Instance.new("Folder")
	folder.Name = SHAPES_FOLDER
	folder.Parent = ReplicatedStorage
	local waiting, failed = 0, {}
	for id in SHAPES do
		waiting += 1
		task.spawn(function()
			local ok, result = pcall(assemble, id)
			if ok and result then
				result.Name = id
				result.Parent = folder
			else
				table.insert(failed, id .. " (" .. tostring(result) .. ")")
			end
			waiting -= 1
		end)
	end
	local started = os.clock()
	while waiting > 0 and os.clock() - started < 10 do
		task.wait()
	end
	if #failed > 0 or waiting > 0 then
		warn(`[BodyRig] Formes arrondies indisponibles : {waiting} en attente, échecs : {table.concat(failed, ", ")}`)
	end
	return #failed == 0 and waiting == 0
end

---------------------------------------------------------------- Habillage

-- nom, membre, forme, position depuis l'articulation du membre (même repère que LIMBS)
local PIECES = {
	{ "Hips", "LowerTorso", "Hips", { 0, 0, 0 } },
	{ "Chest", "UpperTorso", "Chest", { 0, 0.82, 0 } },
	{ "Hem", "UpperTorso", "Hem", { 0, 0.23, 0 } },
	{ "Collar", "UpperTorso", "Collar", { 0, 1.64, 0 } },
	{ "Neck", "UpperTorso", "NeckTube", { 0, 1.76, 0 } },
	{ "Skull", "Head", "Skull", { 0, 0.66, -0.02 } },
	{ "LeftEar", "Head", "Ear", { -0.61, 0.62, 0 } },
	{ "RightEar", "Head", "Ear", { 0.61, 0.62, 0 } },
	{ "Face", "Head", "FacePlate", { 0, 0.66, -0.632 } },
	{ "ShirtFront", "UpperTorso", "ShirtPlate", { 0, 0.92, -0.516 } },
	{ "ShirtBack", "UpperTorso", "ShirtPlate", { 0, 0.92, 0.516 } },
}
for _, side in { "Left", "Right" } do
	for _, row in
		{
			{ "Sleeve", "UpperArm", "Sleeve", { 0, -0.26, 0 } },
			{ "Cuff", "UpperArm", "Cuff", { 0, -0.6, 0 } },
			{ "Elbow", "UpperArm", "Elbow", { 0, -0.78, 0 } },
			{ "Forearm", "LowerArm", "Forearm", { 0, -0.4, 0 } },
			{ "Hand", "Hand", "Hand", { 0, -0.17, -0.02 } },
			{ "Thigh", "UpperLeg", "Thigh", { 0, -0.36, 0 } },
			{ "Knee", "UpperLeg", "Knee", { 0, -1, 0 } },
			{ "Sock", "LowerLeg", "Sock", { 0, -0.58, 0 } },
			{ "SockBand", "LowerLeg", "SockBand", { 0, -0.1, 0 } },
			{ "Shoe", "Foot", "Shoe", { 0, -0.08, -0.22 } },
			{ "Sole", "Foot", "Sole", { 0, -0.28, -0.22 } },
		}
	do
		table.insert(PIECES, { side .. row[1], side .. row[2], row[3], row[4] })
	end
end

local EASY = {
	NeckTube = function(part)
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(0.5, 0.58, 0.58) * SCALE
		return ALONG_Y
	end,
	Ear = function(part)
		part.Size = Vector3.new(0.18, 0.34, 0.26) * SCALE
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	end,
	-- Plaques invisibles qui portent les dessins (visage, numéro, motif) devant les surfaces arrondies
	FacePlate = function(part)
		part.Size = Vector3.new(1.2, 1.3, 0.053) * SCALE
		part.Transparency = 1
	end,
	ShirtPlate = function(part)
		part.Size = Vector3.new(1.26, 1.22, 0.053) * SCALE
		part.Transparency = 1
	end,
}

local function newPiece(shapeId)
	local easy = EASY[shapeId]
	local folder = ReplicatedStorage:FindFirstChild(SHAPES_FOLDER)
	local template = not easy and folder and folder:FindFirstChild(shapeId)
	local piece = template and template:Clone() or Instance.new("Part")
	local turn = nil
	if easy then
		turn = easy(piece)
	elseif not template then
		piece.Size = vector(SHAPES[shapeId].size)
	end
	piece.Anchored = false
	piece.Massless = true
	piece.CanCollide, piece.CanQuery, piece.CanTouch = false, false, false
	piece.Material = Enum.Material.SmoothPlastic
	return piece, turn or CFrame.identity
end

local function attach(folder, character, name, limbName, shapeId, offset)
	local limb = character:FindFirstChild(limbName)
	if not limb then
		return nil
	end
	local piece, turn = newPiece(shapeId)
	piece.Name = name
	-- Placée d'après le membre, sans dépendre de sa pose du moment
	piece.CFrame = limb.CFrame * CFrame.new(vector(offset) - centres[limbName]) * turn
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = limb, piece
	weld.Parent = piece
	piece.Parent = folder
	return piece
end

-- Pièces visibles du personnage, créées au premier appel : { [nom] = pièce }
function BodyRig.pieces(character)
	local folder = character:FindFirstChild(BodyRig.BodyFolder)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = BodyRig.BodyFolder
		for _, row in PIECES do
			attach(folder, character, row[1], row[2], row[3], row[4])
		end
		folder.Parent = character
	end
	local pieces = {}
	for _, piece in folder:GetChildren() do
		pieces[piece.Name] = piece
	end
	return pieces, folder
end

-- Mains nues ou gants de gardien
function BodyRig.setGloves(character, gloves)
	local pieces, folder = BodyRig.pieces(character)
	for _, side in { "Left", "Right" } do
		local current = pieces[side .. "Hand"]
		if current and (current:GetAttribute("Glove") == true) ~= gloves then
			current:Destroy()
			local shape = gloves and "Glove" or "Hand"
			local hand =
				attach(folder, character, side .. "Hand", side .. "Hand", shape, { 0, gloves and -0.2 or -0.17, -0.02 })
			if hand and gloves then
				hand:SetAttribute("Glove", true)
			end
		end
	end
	return (BodyRig.pieces(character))
end

return BodyRig
