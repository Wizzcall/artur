--[[
	Photographie les scènes du jeu (pièces 3D, poses, caméra) pour les dessiner hors Studio. Particules absentes.
	lune run tests/sim/scene_shots.luau <dossier> <Intro | LastShot | SlowShot | Goal | Winner> <secondes> ...
]]
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Sim = require("./roblox")
local args = require("@lune/process").args
local wanted = args[2]
Sim.start({ studio = true })
local BodyRig = Sim.module("BodyRig")
local flatten = require("./gui_flatten")
Sim.module("ModeDefinitions").Modes.QuickMatch.duration = 1
Sim.run(1)
Sim.field = Sim.module("Config").Field
local player = Sim.addPlayer(-1, "Testeur")
Sim.startClient(player)
Sim.run(3)
local W = Sim.services.Workspace
local camera = W.CurrentCamera

local function color(c)
	return { c.R, c.G, c.B }
end
local function item(part, cf)
	local entry = {
		name = part.Name,
		cf = { cf:GetComponents() },
		size = { part.Size.X, part.Size.Y, part.Size.Z },
		color = color(part.Color),
		alpha = 1 - part.Transparency,
		neon = part.Material ~= nil and part.Material.Name == "Neon",
		shape = part:FindFirstChildOfClass("SpecialMesh") and "Sphere"
			or part.ClassName == "Part" and part.Shape.Name
			or "Block",
	}
	if part.ClassName == "UnionOperation" then
		local id = string.gsub(string.gsub(part.Name, "^Left", ""), "^Right", "")
		id = part:GetAttribute("Glove") and "Glove" or id
		local ok, solids = pcall(BodyRig.solids, id)
		if ok and solids then
			entry.solids = {}
			for _, solid in solids do
				table.insert(entry.solids, {
					solid.shape,
					{ solid.size.X, solid.size.Y, solid.size.Z },
					{ solid.cframe:GetComponents() },
				})
			end
		end
	end
	local gui = part:FindFirstChildOfClass("SurfaceGui")
	if gui and gui.Enabled then
		local w, h = 256, 256
		if gui.SizingMode.Name == "PixelsPerStud" then
			w, h = part.Size.X * gui.PixelsPerStud, part.Size.Y * gui.PixelsPerStud
		end
		entry.gui = flatten(gui, w, h)
		entry.back = gui.Face.Name == "Back"
	end
	return entry
end

-- Un personnage : les membres sont placés d'après ses articulations (ou directement s'ils sont ancrés)
local function character(model, out)
	local world = { HumanoidRootPart = model.HumanoidRootPart.CFrame }
	local function solve(name)
		if world[name] then
			return world[name]
		end
		local limb = model:FindFirstChild(name)
		for joint, info in BodyRig.Joints do
			if info.part == name then
				local motor = limb:FindFirstChild(joint)
				world[name] = limb.Anchored and limb.CFrame
					or solve(info.parent)
						* info.c0
						* (motor and motor.Transform or Sim.rbx.CFrame.new())
						* info.c1:Inverse()
				return world[name]
			end
		end
		return limb.CFrame
	end
	for _, folder in { "URFBody", "URFKit" } do
		for _, piece in model:FindFirstChild(folder) and model[folder]:GetChildren() or {} do
			local weld = piece:FindFirstChildOfClass("WeldConstraint")
			if
				weld
				and (piece.Transparency < 0.95 or piece:FindFirstChildOfClass("SurfaceGui"))
				and piece.LocalTransparencyModifier < 1
			then
				local limb = weld.Part0 == piece and weld.Part1 or weld.Part0
				table.insert(out, item(piece, solve(limb.Name) * limb.CFrame:ToObjectSpace(piece.CFrame)))
			end
		end
	end
end

local function snap(path)
	local out, eye = {}, camera.CFrame.Position
	local function walk(node)
		for _, child in node:GetChildren() do
			if child:FindFirstChild("HumanoidRootPart") then
				character(child, out)
			else
				if
					child:IsA("BasePart")
					and child.ClassName ~= "Terrain"
					and child.Transparency < 0.95
					and child.LocalTransparencyModifier < 1
					and math.abs(child.Position.Y - eye.Y) < 150
				then
					table.insert(out, item(child, child.CFrame))
				end
				walk(child)
			end
		end
	end
	walk(W)
	local texts = {}
	for _, name in { "Title", "Subtitle" } do
		local label = player.PlayerGui.URF_Scenes[name]
		table.insert(texts, label.TextTransparency < 1 and label.Text or "")
	end
	fs.writeFile(
		path,
		serde.encode("json", {
			parts = out,
			camera = { camera.CFrame:GetComponents() },
			fov = camera.FieldOfView,
			texts = texts,
			bars = player.PlayerGui.URF_Scenes.Enabled,
		})
	)
	print(path, #out)
end

Sim.services.ReplicatedStorage.RemoteEvents.EnterGame:FireServer()
local started = false
Sim.onClientMessage = function(_, name, event, payload)
	if name == "MatchNotify" then
		started = started or event == "Scene" and payload.name == wanted
	end
end
local function ready()
	return wanted == "SlowShot" and W:FindFirstChild("URF_SlowShot") ~= nil or started
end
assert(Sim.run(200, nil, ready), "scène jamais vue : " .. wanted)
local start = Sim.now
for index = 3, #args do
	Sim.run(math.max(0, tonumber(args[index]) - (Sim.now - start)))
	snap(string.format("%s/%s_%s.json", args[1], wanted, args[index]))
end
