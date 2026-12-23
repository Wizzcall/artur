--[[
	Exporte les pièces 3D d'un objet du Workspace simulé (position, taille, couleur) pour les dessiner hors Studio.
	lune run tests/sim/scene_dump.luau <sortie.json> URF_LockerRoom
]]
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Sim = require("./roblox")
local args = require("@lune/process").args
Sim.start({ studio = true })
Sim.run(0.5)
Sim.field = Sim.module("Config").Field
local player = Sim.addPlayer(-1, "Testeur")
Sim.startClient(player)
Sim.run(4)
local model = Sim.services.Workspace:FindFirstChild(args[2])
local parts = {}
for _, part in model:GetDescendants() do
	if part:IsA("BasePart") and part.Transparency < 0.95 then
		table.insert(parts, {
			name = part.Name,
			cf = { part.CFrame:GetComponents() },
			size = { part.Size.X, part.Size.Y, part.Size.Z },
			color = { part.Color.R, part.Color.G, part.Color.B },
			ball = part.ClassName == "Part" and part.Shape ~= nil and part.Shape.Name == "Ball",
			neon = part.Material ~= nil and part.Material.Name == "Neon",
		})
	end
end
local camera = Sim.services.Workspace.CurrentCamera
fs.writeFile(
	args[1],
	serde.encode("json", { parts = parts, camera = { camera.CFrame:GetComponents() }, fov = camera.FieldOfView })
)
print(#parts, "pièces", model:FindFirstChild("Avatar") and "avatar présent" or "PAS D'AVATAR")
for _, line in Sim.problems() do
	print(line)
end
