-- Prépare le monstre sculpté, au lancement. Dans l'ordre :
--   1. Monstre.glb importé dans Studio (marche avec tous les comptes, textures nettes) ;
--   2. sinon les maillages de Flesh, si le réglage « Mesh / Image APIs » est permis ;
--   3. sinon la créature de secours en ellipsoïdes de Creature.luau.
local ContentProvider = game:GetService("ContentProvider")
local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Creature = require(Shared:WaitForChild("Creature"))
local Layout = require(Shared:WaitForChild("MonsterLayout"))

local Sculpt = { ok = false, status = "en préparation (version simple en attendant)" }

-- Un maillage qui ne se télécharge pas donne un monstre invisible, sans aucune erreur.
-- On vérifie donc chaque morceau ; la version simple sert tant que tout n'est pas là.
local function download(templates)
	for name, entry in templates do
		local surface = entry.part:FindFirstChildOfClass("SurfaceAppearance")
		local loaded = true
		ContentProvider:PreloadAsync({ entry.part }, function(id, status)
			if status ~= Enum.AssetFetchStatus.Success and id == entry.part.MeshId then
				loaded = false
			end
		end)
		assert(loaded, "maillage refusé par Roblox : " .. name)
		if surface then
			ContentProvider:PreloadAsync({ surface }, function(_, status)
				if status ~= Enum.AssetFetchStatus.Success then
					surface:Destroy() -- mieux vaut une peau unie qu'un damier
				end
			end)
		end
	end
end

local PARTS = { "Head", "Jaw", "Hair", "UpperTorso", "LowerTorso", "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot" }
local RECORD = 12 -- octets par sommet : position 3 x u16, normale 3 x i8, couleur 3 x u8

local keep = {} -- un MeshPart ne fait que pointer vers son maillage : il faut le garder

local function template(name, mirrored)
	local source = require(script.Parent:WaitForChild("Flesh"):WaitForChild(name)) :: any
	local data = EncodingService:Base64Decode(buffer.fromstring(source.data))
	local mesh = AssetService:CreateEditableMesh()
	assert(mesh, "mémoire insuffisante pour le maillage")
	local center, span = (source.low + source.high) / 2, source.high - source.low
	local flip = if mirrored then -1 else 1
	local vertices, normals, colors = {}, {}, {}
	for i = 0, source.vertices - 1 do
		local at = i * RECORD
		local x = (buffer.readu16(data, at) / 65535 - 0.5) * span.X
		local y = (buffer.readu16(data, at + 2) / 65535 - 0.5) * span.Y
		local z = (buffer.readu16(data, at + 4) / 65535 - 0.5) * span.Z
		vertices[i] = mesh:AddVertex(Vector3.new(x * flip, y, z))
		normals[i] = mesh:AddNormal(
			Vector3.new(buffer.readi8(data, at + 6) * flip, buffer.readi8(data, at + 7), buffer.readi8(data, at + 8)).Unit
		)
		colors[i] = mesh:AddColor(
			Color3.fromRGB(buffer.readu8(data, at + 9), buffer.readu8(data, at + 10), buffer.readu8(data, at + 11)),
			1
		)
		if i % 1200 == 1199 then
			task.wait() -- étalé sur plusieurs images : aucun à-coup
		end
	end
	local start = source.vertices * RECORD
	for i = 0, source.triangles - 1 do
		local a = buffer.readu16(data, start + i * 6)
		local b = buffer.readu16(data, start + i * 6 + 2)
		local c = buffer.readu16(data, start + i * 6 + 4)
		if mirrored then
			b, c = c, b
		end
		local face = mesh:AddTriangle(vertices[a], vertices[b], vertices[c])
		mesh:SetFaceNormals(face, { normals[a], normals[b], normals[c] })
		mesh:SetFaceColors(face, { colors[a], colors[b], colors[c] })
		if i % 1200 == 1199 then
			task.wait()
		end
	end
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh), {
		CollisionFidelity = Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Precise,
	})
	part.Name = "Flesh"
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Massless = true
	table.insert(keep, mesh)
	return { part = part, center = Vector3.new(center.X * flip, center.Y, center.Z), size = span }
end

-- L'import peut tourner ou redimensionner le modèle. La place des morceaux entre eux,
-- connue d'avance, donne l'orientation et l'échelle réelles.
function Sculpt.imported(folder)
	local function axes(at)
		local up = at("Head") - at("LowerLeg")
		local side = at("Hand") - at("LeftHand")
		local y = up.Unit
		local x = (side - y * side:Dot(y)).Unit
		return CFrame.fromMatrix(Vector3.zero, x, y, x:Cross(y)), side.Magnitude
	end
	for name in Layout do
		assert(folder:FindFirstChild(name), "morceau manquant : " .. name)
	end
	local known, width = axes(function(name)
		return Layout[name].at
	end)
	local real, realWidth = axes(function(name)
		return folder[name].Position
	end)
	local turn = real * known:Inverse()
	local templates = {}
	for name, place in Layout do
		local source = folder[name]
		local part = source:Clone()
		part.Name = "Flesh"
		part.Massless = true
		templates[name] = {
			part = part,
			center = place.center,
			size = source.Size * (width / realWidth),
			turn = turn:Inverse() * source.CFrame.Rotation,
		}
	end
	return templates
end

function Sculpt.start()
	task.spawn(function()
		ReplicatedStorage:WaitForChild("Monsters", 20) -- créé juste après le rangement du monstre importé
		local folder = ReplicatedStorage:FindFirstChild("MonstreSculpte")
		if folder then
			local ok, result = pcall(function()
				local list = Sculpt.imported(folder)
				download(list)
				return list
			end)
			if ok then
				Creature.templates = result
				Sculpt.ok, Sculpt.status = true, "modèle importé, téléchargé"
				print("Monstre importé : prêt")
				return
			end
			Sculpt.reason = tostring(result)
			warn("Monstre importé inutilisable : " .. Sculpt.reason)
		end
		local templates = {}
		local ok, message = pcall(function()
			for _, name in PARTS do
				templates[name] = template(name, false)
			end
			templates.LeftHand = template("Hand", true)
		end)
		if ok then
			Creature.templates = templates
			Sculpt.ok, Sculpt.status = true, "maillage de secours"
			print("Monstre sculpté : prêt")
		else
			Sculpt.status = "version simple. " .. (Sculpt.reason or "") .. " / " .. tostring(message)
			warn("Monstre sculpté indisponible, version simple utilisée : " .. tostring(message))
		end
	end)
end

return Sculpt
