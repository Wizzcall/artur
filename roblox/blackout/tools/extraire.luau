-- Prépare les modèles des packs gratuits officiels de Roblox (Duvall Drive).
-- lune run tools/extraire <dossier des .rbxm décompressés>
-- Ne garde que les maillages visibles (aucun script), avant vers -Z, base centrée à l'origine.
local fs, process, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")
local Instance, CFrame, Vector3 = roblox.Instance, roblox.CFrame, roblox.Vector3
local dossier = process.args[1]
local function lire(f)
	return roblox.deserializeModel(fs.readFile(dossier .. "/" .. f .. ".rbxm"))
end
local LISTE = {
	meubles = {
		"Furniture_Console_A", "Furniture_RoomAgnostic_Console_B", "Furniture_Credenza_A", "Couch_Quad_Dark", "Couch_Single_Dark", "Couch_Ottoman_Dark",
		"Furniture_CoffeeTable", "Furniture_SideTable_A", "Furniture_SideTable_B", "Furniture_Entry_Table", "Furniture_Study_Desk", "Furniture_FilingCabinet", "Furniture_WorksStation",
		"Kitchen_DiningTable", "Kitchen_DiningChair", "Study_OfficeChair", "ArmChair", "RockingChair", "Furniture_Foyer_EntryWay_Bench", "Furniture_FloorCoatRack", "GrandfatherClock", "Piano",
		"Furniture_Kitchen_LowerCabinetDoors", "Furniture_Kitchen_LowerCabinetDoors_Sink", "Lower-SingleCabinetDrawers", "Furniture_Kitchen_UpperSmallMiddleCabinet", "Furniture_Kitchen_Oven", "Lower-Dishwasher",
		"Furniture_Kitchen_Fridge_Normal", "Furniture_Bookshelf_B", "Furniture_BookShelf_B", "Furniture_DiningRoom_Hutch", "Metal Shelf", "Display_Case_Desk_Top",
		"Furniture_DaughterBedroom_FullBed", "Furniture_SonsBedroom_FullBed", "Furniture_GrandparentsBedroom_KingBedFrame", "Furniture_ParentsRoom_Nightstand", "Furniture_KidsRoom_Nightstand",
		"Furniture_ParentsRoom_WideDresser", "Furniture_KidsRoom_TallDresser", "Furniture_KidsRoom_Chest", "Furniture_ParentsRoom_Chest", "FloorPillow",
		"Door_Interior_A", "Window_C", "Wall_Panel 10x4pt5", "Rail_A", "Newel_Post", "Ceiling_Beam_10M",
		"Table_Lamp_A", "Table_Lamp_B", "Bankers_Lamp_on", "CeilingLight", "DiningRoom_Chandelier_Off", "Wall_Sconce_A_Off", "CandleOnly_Medium_A", "CandleOnly_Tall_A", "CandleOnly_Short_A", "Ritual_Candle_Group_D_Off", "Lamp_Porch_Sm_On", "Lamp_Post_Sm",
		"Ushak prayer rug", "Swan House Carpet", "Shirvan Kilim", "Khamseh Carpet", "Carpet 1", "Rug 2", "Rug 4", "Kitchen_Mat",
	},
	objets = {
		"Mannequin_Corrupted", "DinnerwareSet_1", "DinnerwareSet_2", "TeaKettle", "UtensilHolder", "CoffeeMachine", "Plate_Stack", "Bowl_Stack", "Pan_Sauce", "DecorativeBowl1", "Stemware_Glass_Empty", "Tray",
		"GamesStackedGroup1", "GamesStackedGroup3", "Soccer_Ball", "Prop_ChessBoard", "Fireplace_Tools", "Camera_Polaroid", "Telephone", "DoorKey", "PhotoAlbum", "Newspaper_Driveway", "Journal", "Paper_Stack", "Book_Open", "Book_03", "SinglePaper ",
		"VHS_Stack1", "Asklepios_LG", "DogSculpture_Medium_Corrupted", "Womans_Bust", " Sculpture_Mans Bust", "Deer_Trophy", " Barn owl_L", "Prop_RavenTaxidermy_L", "Bones_Assortment",
		"Antique Box_Perfume Bottles", "Decorative_ Bottles", "Earth Globe", "Candelabra", "Radio", "Gramophone", "Cobweb_A", "Cobweb_B", "Cobweb_C",
	},
	jardin = { "Rubber_Plant", "Philodendron", "Snake Plant", "Hedge_Bush_Long", "RhododendronVar01_Wet", "Fern_Var01_Wet", "FlowerBedLeft", "FlowerBedRight" },
	foret = { "Meshes/Dogwood Trees 01_Trunk", "BranchVar01", "FallenTree" },
	ville = { "Mailbox_01_A" },
}
-- Le premier maillage donne l'avant, sauf sièges (l'assise indique le bon sens)
local ASSISE = { Couch_Quad_Dark = true, Couch_Single_Dark = true, Couch_Ottoman_Dark = true, Piano = true }
-- Modèles dont l'avant se lit sur une pièce : elle est devant (1) ou derrière (-1) le centre
local REPERE = {
	Furniture_Kitchen_Oven = { "Furniture_Kitchen_OvenGlass", 1 }, GrandfatherClock = { "Glass", 1 }, Furniture_Kitchen_Fridge_Normal = { "HandleAccents", 1 },
	Deer_Trophy = { "Plaque", -1 }, Piano = { "White_Keys", 1 },
}

local sortie = Instance.new("Folder")
sortie.Name = "Modeles"
local function volume(p)
	return p.Size.X * p.Size.Y * p.Size.Z
end
local function garder(p)
	return (p:IsA("MeshPart") or p.ClassName == "Part") and p.Transparency < 0.98
end
local function normaliser(source, nom)
	local parties, principal, siege = {}, nil, nil
	local tout = source:GetDescendants()
	table.insert(tout, source)
	for _, p in tout do
		if p:IsA("BasePart") then
			if p.ClassName == "Seat" then
				siege = siege or p
			elseif garder(p) then
				table.insert(parties, p)
				if p:IsA("MeshPart") and (not principal or volume(p) > volume(principal)) then
					principal = p
				end
			end
		end
	end
	principal = principal or parties[1]
	local avant = ((if ASSISE[nom] and siege then siege else principal).CFrame.LookVector) * Vector3.new(1, 0, 1)
	local r = REPERE[nom]
	if r then
		for _, p in parties do
			if p.Name == r[1] then
				local d = principal.CFrame:PointToObjectSpace(p.CFrame.Position) * r[2]
				local axe = if math.abs(d.X) > math.abs(d.Z) then Vector3.new(math.sign(d.X), 0, 0) else Vector3.new(0, 0, math.sign(d.Z))
				avant = principal.CFrame:VectorToWorldSpace(axe)
				break
			end
		end
	end
	if avant.Magnitude < 0.3 then
		avant = Vector3.new(0, 0, -1)
	end
	local repere = CFrame.lookAt(principal.CFrame.Position, principal.CFrame.Position + avant)
	local mn, mx = { 1e9, 1e9, 1e9 }, { -1e9, -1e9, -1e9 }
	local rel = {}
	for i, p in parties do
		local c = repere:Inverse() * p.CFrame
		rel[i] = c
		local x, y, z, a, b, d, e, f, g, h, k, l = c:GetComponents()
		local s = p.Size / 2
		local demi = { math.abs(a) * s.X + math.abs(b) * s.Y + math.abs(d) * s.Z, math.abs(e) * s.X + math.abs(f) * s.Y + math.abs(g) * s.Z, math.abs(h) * s.X + math.abs(k) * s.Y + math.abs(l) * s.Z }
		for n, v in { x, y, z } do
			mn[n], mx[n] = math.min(mn[n], v - demi[n]), math.max(mx[n], v + demi[n])
		end
	end
	local base = CFrame.new((mn[1] + mx[1]) / 2, mn[2], (mn[3] + mx[3]) / 2)
	local modele = Instance.new("Folder")
	modele.Name = nom
	modele:SetAttribute("Taille", Vector3.new(mx[1] - mn[1], mx[2] - mn[2], mx[3] - mn[3]))
	for i, p in parties do
		local q = p:Clone()
		for _, e in q:GetChildren() do
			if not (e.ClassName == "SurfaceAppearance" or e.ClassName == "SpecialMesh" or e.ClassName == "Decal" or e.ClassName == "Texture") then
				e:Destroy()
			end
		end
		q.CFrame = base:Inverse() * rel[i]
		q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.Locked = true, false, false, false, false
		if q:IsA("MeshPart") then -- adresses uniformisées
			local id = string.match(q.MeshId, "assetdelivery.roblox.com.*id=(%d+)")
			if id then
				q.MeshId = "rbxassetid://" .. id
			end
		end
		q.Parent = modele
	end
	modele.Parent = sortie
	return modele
end
for pack, noms in LISTE do
	local index, peintures = {}, {}
	for _, r in lire(pack) do
		for _, o in r:GetDescendants() do
			local utile = o:IsA("BasePart") and garder(o)
			if not utile and (o.ClassName == "Model") then
				for _, p in o:GetDescendants() do
					utile = utile or (p:IsA("BasePart") and garder(p))
				end
			end
			if utile and (not index[o.Name] or (o.ClassName == "Model" and index[o.Name].ClassName ~= "Model")) then
				index[o.Name] = o
			end
			if o.Name == "Paintings" then
				for _, m in o:GetChildren() do
					if m.ClassName == "Model" then
						table.insert(peintures, m)
					end
				end
			end
		end
	end
	for _, nom in noms do
		if index[nom] then
			normaliser(index[nom], nom)
		else
			print("introuvable :", nom)
		end
	end
	local vus, n = {}, 0
	for _, m in peintures do
		if not vus[m.Name] then
			vus[m.Name] = true
			n += 1
			normaliser(m, "Peinture" .. n)
		end
	end
end
local total = 0
for _, m in sortie:GetChildren() do
	if process.args[2] then
		print(m.Name, m:GetAttribute("Taille"))
		if process.args[2] == "tout" then
			for _, p in m:GetChildren() do
				print("    ", p.Name, p.CFrame.Position, p.Size, p.CFrame.LookVector)
			end
		end
	end
	total += #m:GetChildren()
end
print(#sortie:GetChildren(), "modèles,", total, "pièces")
fs.writeFile("assets/Modeles.rbxm", roblox.serializeModel({ sortie }))
for _, r in lire("matieres") do
	for _, v in r:GetChildren() do
		fs.writeFile("assets/materiaux/" .. v.Name .. ".rbxm", roblox.serializeModel({ v }))
	end
end
