--[[
	Exporte des footballeurs habillés et posés (corps, visage, maillot) pour les dessiner hors Studio.
	lune run tests/sim/character_dump.luau <sortie.json>
]]
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local CFrame, Color3 = roblox.CFrame, roblox.Color3
local Sim = require("./roblox")
local args = require("@lune/process").args
Sim.start({ studio = true })
Sim.run(2)
local BodyRig = Sim.module("BodyRig")
local AppearanceBuilder = Sim.module("AppearanceBuilder")
local BodyMotion = Sim.module("BodyMotion")
local FaceBuilder = Sim.module("FaceBuilder")
local NationData = Sim.module("NationData")
local Custom = Sim.module("CustomizationDefinitions")

local function color(c)
	return { c.R, c.G, c.B }
end
local flatten = require("./gui_flatten")

local scene = {}
local function add(name, position, turn, setup)
	local model = BodyRig.create(name)
	model:SetAttribute("Skin", setup.skin)
	local appearance = Custom.migrateAppearance(setup.look or {})
	local outfit = not setup.color
		and NationData.resolveKit(appearance, setup.kit or { nation = setup.nation, seed = 1 })
	AppearanceBuilder.apply(model, appearance, setup.color or Color3.new(1, 0, 0), setup.label or name, outfit or nil)
	model.Parent = Sim.services.Workspace
	local pieces = BodyRig.pieces(model)
	if setup.mood then
		FaceBuilder.set(pieces.Face, setup.mood)
	end
	local root = model.HumanoidRootPart
	local base = root.CFrame
	local world = { HumanoidRootPart = CFrame.new(position) * CFrame.Angles(0, turn, 0) }
	local pose = setup.pose and BodyMotion.ground(setup.pose) or {}
	local function solve(part)
		if world[part] then
			return world[part]
		end
		for joint, info in BodyRig.Joints do
			if info.part == part then
				world[part] = solve(info.parent) * info.c0 * (pose[joint] or CFrame.new()) * info.c1:Inverse()
				return world[part]
			end
		end
		error(part)
	end
	for _, folder in { "URFBody", "URFKit" } do
		for _, piece in model[folder]:GetChildren() do
			local weld = piece:FindFirstChildOfClass("WeldConstraint")
			local limb = weld.Part0 == piece and weld.Part1 or weld.Part0
			local cf = solve(limb.Name) * limb.CFrame:ToObjectSpace(piece.CFrame)
			local item = {
				name = piece.Name,
				cf = { cf:GetComponents() },
				size = { piece.Size.X, piece.Size.Y, piece.Size.Z },
				color = color(piece.Color),
				alpha = 1 - piece.Transparency,
				reflect = piece.Reflectance,
			}
			if piece.ClassName == "UnionOperation" then
				local id = string.gsub(string.gsub(piece.Name, "^Left", ""), "^Right", "")
				id = piece:GetAttribute("Glove") and "Glove" or id
				item.solids = {}
				for _, solid in BodyRig.solids(id) do
					table.insert(item.solids, {
						solid.shape,
						{ solid.size.X, solid.size.Y, solid.size.Z },
						{ solid.cframe:GetComponents() },
					})
				end
			elseif piece:FindFirstChildOfClass("SpecialMesh") then
				item.shape = "Sphere"
			else
				item.shape = piece.Shape and piece.Shape.Name or "Block"
			end
			local gui = piece:FindFirstChildOfClass("SurfaceGui")
			if gui then
				local w, h = 256, 256
				if gui.SizingMode.Name == "PixelsPerStud" then
					w, h = piece.Size.X * gui.PixelsPerStud, piece.Size.Y * gui.PixelsPerStud
				end
				item.gui = flatten(gui, w, h)
				item.back = gui.Face.Name == "Back"
			end
			table.insert(scene, item)
		end
	end
	model:Destroy()
end

for _, item in require("./character_scenes")(BodyMotion, BodyRig) do
	add(item[1], item[2], item[3], item[4])
end
fs.writeFile(args[1], serde.encode("json", scene))
print(#scene, "pièces")
for _, line in Sim.problems() do
	print(line)
end
