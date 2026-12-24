--[[
	Exporte un stade construit par le serveur simulé, pour le dessiner hors Studio.
	lune run tests/sim/stadium_dump.luau <dossier> <mode> [<mode> ...]
]]
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Sim = require("./roblox")
local args = require("@lune/process").args
Sim.start({ studio = true })
Sim.run(1)
Sim.field = Sim.module("Config").Field
local player = Sim.addPlayer(-1, "Testeur")
Sim.startClient(player)
Sim.run(3)
local remotes = Sim.services.ReplicatedStorage.RemoteEvents
remotes.EnterGame:FireServer()
-- METEO=Snow : stade sous cette météo
local weather = require("@lune/process").env.METEO
if weather then
	remotes.ChooseWeather:FireServer(weather)
end
-- Lumière réellement appliquée par le serveur
local function lookOf()
	local lighting = Sim.services.Lighting
	local air = lighting:FindFirstChildOfClass("Atmosphere")
	local grade = lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	local function rgb(c)
		return { c.R, c.G, c.B }
	end
	return {
		sun = rgb(lighting.ColorShift_Top),
		brightness = lighting.Brightness,
		shade = rgb(lighting.OutdoorAmbient),
		horizon = rgb(air.Color),
		far = rgb(air.Decay),
		haze = air.Haze,
		density = air.Density,
		saturation = grade.Saturation,
		contrast = grade.Contrast,
	}
end
for index = 2, #args do
	Sim.module("ModeManager").requestLocalSwitch(args[index])
	Sim.run(10)
	local parts, widest = {}, 0
	for _, name in { "Stadiums", "URF_Crowd", "URF_Training", "URF_Bots" } do
		local source = Sim.services.Workspace:FindFirstChild(name)
		for _, part in source and source:GetDescendants() or {} do
			if part:IsA("BasePart") and part.Transparency < 0.95 then
				widest = math.max(widest, part.Size.X, part.Size.Y, part.Size.Z)
				table.insert(parts, {
					cf = { part.CFrame:GetComponents() },
					size = { part.Size.X, part.Size.Y, part.Size.Z },
					color = { part.Color.R, part.Color.G, part.Color.B },
					shape = part.ClassName == "Part" and part.Shape and part.Shape.Name or "Block",
					neon = part.Material ~= nil and part.Material.Name == "Neon",
					alpha = 1 - part.Transparency,
				})
			end
		end
	end
	fs.writeFile(
		args[1] .. "/" .. args[index] .. ".json",
		serde.encode("json", {
			parts = parts,
			clock = Sim.services.Lighting.ClockTime,
			look = lookOf(),
		})
	)
	print(
		args[index],
		Sim.services.ReplicatedStorage.MatchState:GetAttribute("StadiumName"),
		#parts,
		"pièces dont public",
		#Sim.services.Workspace.URF_Crowd:GetChildren(),
		"plus grande :",
		widest
	)
end
for _, line in Sim.problems() do
	print(line)
end
