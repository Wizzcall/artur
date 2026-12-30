-- Prépare les modèles réalistes des packs gratuits officiels de Roblox.
-- lune run tools/extraire <dossier contenant foret.rbxm, moderne.rbxm, ville.rbxm>
-- Aucun script n'est gardé : seulement les pièces visibles. Base centrée à l'origine, façade (portes) vers -Z.
local fs, process, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")
local Instance, CFrame, Vector3 = roblox.Instance, roblox.CFrame :: any, roblox.Vector3 :: any
local LISTE = {
	foret = {
		"BeechwoodSapling_Var01", "BeechwoodTreeLarge_Var01", "BeechwoodTree_Var01", "BeechwoodTree_Var03", "BroadLeafTree_Var01", "DogwoodTree_Var01", "MapleLeafTreeVar01",
		"RedwoodTree-Var01", "Redwood_Snowy01", "FallenTree", "FallenTreeMossyVar01", "TreeStump", "FernTallVar01", "Fern_Var01", "DenseLeafPatch", "CloverPatch", "BranchVar01",
		"LargeBoulder_Var01", "LargeBoulder_Var02", "MediumBoulderVar01", "MediumMossBoulder01", "SmallRockGroupVar02", "SmallRockGroupVar03", "MountainLaurelBush_Var01",
		"RhododendronVar01", "RhododendronVar02", "WildFlower01", "Wildflower02", "WildFlower03", "WildFlower04",
	},
	moderne = { "A", "B", "C", "E", "F", "G", "J", "K" },
	ville = {
		"Bus_Stop_01_A", "FireHydrant_01_B", "Garbage_Bin_01", "Kiosk_01_A", "Mailbox_01_A", "MetalBench_01_A", "Newspaper_Stand_01_A", "Planter_Rectangle_01_A",
		"Planter_Round_01_A", "Planter_Square_01_A", "Railing_01_A", "StreeBarrel_01_A", "StreetLightPole_01_A", "Traffic_Light_02",
	},
}
local function etendue(parties, repere)
	local mn, mx = { 1e9, 1e9, 1e9 }, { -1e9, -1e9, -1e9 }
	for _, p in parties do
		local x, y, z, a, b, c, d, e, f, g, h, i = (repere:Inverse() * p.CFrame):GetComponents()
		local s = p.Size / 2
		local demi = { math.abs(a) * s.X + math.abs(b) * s.Y + math.abs(c) * s.Z, math.abs(d) * s.X + math.abs(e) * s.Y + math.abs(f) * s.Z, math.abs(g) * s.X + math.abs(h) * s.Y + math.abs(i) * s.Z }
		for n, v in { x, y, z } do
			mn[n], mx[n] = math.min(mn[n], v - demi[n]), math.max(mx[n], v + demi[n])
		end
	end
	return mn, mx
end
local sortie = Instance.new("Folder")
sortie.Name = "Modeles"
for pack, noms in LISTE do
	local racine = roblox.deserializeModel(fs.readFile(process.args[1] .. "/" .. pack .. ".rbxm"))[1]
	if pack == "moderne" then
		racine = racine:FindFirstChild("PrefabBuildings")
	end
	for _, nom in noms do
		local source = racine:FindFirstChild(nom)
		assert(source, "introuvable : " .. nom)
		local parties, portes = {}, {}
		local tout = source:GetDescendants()
		table.insert(tout, source)
		for _, p in tout do
			if p:IsA("BasePart") and p.Transparency < 0.98 and p.Name ~= "Soil" and p.Name ~= "Anchor" then
				table.insert(parties, p)
				if string.find(p:GetFullName(), "_Door_") and not string.find(p:GetFullName(), "Garage") then
					table.insert(portes, p)
				end
			end
		end
		local mn, mx = etendue(parties, CFrame.new())
		local centre = Vector3.new((mn[1] + mx[1]) / 2, mn[2], (mn[3] + mx[3]) / 2)
		local repere = CFrame.new(centre)
		if #portes > 0 then -- façade : le côté où sont les portes
			local dx, dz = 0, 0
			for _, p in portes do
				dx += (p.CFrame.Position.X - centre.X) / (mx[1] - mn[1]) / #portes
				dz += (p.CFrame.Position.Z - centre.Z) / (mx[3] - mn[3]) / #portes
			end
			local vers = if math.abs(dx) > math.abs(dz) then Vector3.new(math.sign(dx), 0, 0) else Vector3.new(0, 0, math.sign(dz))
			repere = CFrame.lookAt(centre, centre + vers)
			print(nom, "portes", #portes, string.format("%.2f %.2f", dx, dz))
		end
		mn, mx = etendue(parties, repere)
		local modele = Instance.new("Folder")
		modele.Name = nom
		modele:SetAttribute("Taille", Vector3.new(mx[1] - mn[1], mx[2] - mn[2], mx[3] - mn[3]))
		local gardees = 0
		for _, p in parties do
			local cf = repere:Inverse() * p.CFrame
			-- Un immeuble ne se voit que de la rue : l'arrière est retiré
			if pack ~= "moderne" or cf.Position.Z < (mx[3] - mn[3]) * 0.02 or p.ClassName == "Part" then
				local q = p:Clone()
				for _, e in q:GetChildren() do
					if e.ClassName ~= "SurfaceAppearance" and e.ClassName ~= "SpecialMesh" and e.ClassName ~= "Decal" and e.ClassName ~= "Texture" then
						e:Destroy()
					end
				end
				q.CFrame = cf
				q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.Locked = true, false, false, false, false
				q.Parent = modele
				gardees += 1
			end
		end
		print(nom, string.format("%.0f x %.0f x %.0f", mx[1] - mn[1], mx[2] - mn[2], mx[3] - mn[3]), gardees .. "/" .. #parties)
		modele.Parent = sortie
	end
end
for _, d in sortie:GetDescendants() do
	assert(not d:IsA("LuaSourceContainer"), "script trouvé")
end
fs.writeFile("assets/Modeles.rbxm", roblox.serializeModel({ sortie }))
