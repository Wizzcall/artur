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
-- Aplati en formes simples : centre, taille, rotation, arrondi, couleur, texte
local function flatten(gui, w, h)
	local out = {}
	local function walk(node, x, y, nw, nh, z, clip, stops)
		for _, c in node:GetChildren() do
			if c:IsA("GuiObject") and c.Visible then
				local p, s, a = c.Position, c.Size, c.AnchorPoint
				local sx, sy = nw, nh
				if c.SizeConstraint and c.SizeConstraint.Name == "RelativeXX" then
					sy = nw
				end
				local cw, ch = s.X.Scale * sx + s.X.Offset, s.Y.Scale * sy + s.Y.Offset
				local cx = x + p.X.Scale * nw + p.X.Offset - a.X * cw
				local cy = y + p.Y.Scale * nh + p.Y.Offset - a.Y * ch
				local corner, stroke, gradient =
					c:FindFirstChildOfClass("UICorner"),
					c:FindFirstChildOfClass("UIStroke"),
					c:FindFirstChildOfClass("UIGradient")
				local order = z + c.ZIndex
				local colors = nil
				if gradient and not c:IsA("CanvasGroup") then
					colors = {}
					for _, k in gradient.Color.Keypoints do
						table.insert(colors, { k.Time, color(k.Value) })
					end
				end
				table.insert(out, {
					x = cx,
					y = cy,
					w = cw,
					h = ch,
					rot = c.Rotation,
					z = order,
					clip = clip,
					corner = corner and (corner.CornerRadius.Scale * math.min(cw, ch) + corner.CornerRadius.Offset)
						or 0,
					color = color(c.BackgroundColor3),
					alpha = 1 - c.BackgroundTransparency,
					colors = colors,
					stroke = stroke and { color(stroke.Color), stroke.Thickness } or nil,
					text = c:IsA("TextLabel") and c.Text or nil,
					tc = c:IsA("TextLabel") and color(c.TextColor3) or nil,
					sc = c:IsA("TextLabel") and color(c.TextStrokeColor3) or nil,
				})
				walk(c, cx, cy, cw, ch, order, c.ClipsDescendants and { cx, cy, cw, ch } or clip)
			end
		end
	end
	walk(gui, 0, 0, w, h, 0, gui.ClipsDescendants and { 0, 0, w, h } or nil)
	return { w = w, h = h, items = out }
end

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
