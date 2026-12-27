-- Transforme les maillages de Flesh en vraies pièces 3D, une seule fois, au lancement.
-- Si Roblox refuse (réglage « Mesh / Image APIs » coupé, mémoire pleine), le jeu garde
-- la créature de secours en ellipsoïdes de Creature.luau.
local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Creature = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Creature"))

local Sculpt = {}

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

function Sculpt.start()
	task.spawn(function()
		local templates = {}
		local ok, message = pcall(function()
			for _, name in PARTS do
				templates[name] = template(name, false)
			end
			templates.LeftHand = template("Hand", true)
		end)
		if ok then
			Creature.templates = templates
			print("Monstre sculpté : prêt")
		else
			warn("Monstre sculpté indisponible, version simple utilisée : " .. tostring(message))
		end
	end)
end

return Sculpt
