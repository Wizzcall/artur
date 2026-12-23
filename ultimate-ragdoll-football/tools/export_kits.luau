-- Exporte NationData en JSON (source unique des maillots) : lune run tools/export_kits.luau <sortie.json>
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local NationData = require("../src/ReplicatedStorage/Modules/NationData")
fs.writeFile(
	process.args[1] or "kits.json",
	serde.encode("json", { Nations = NationData.Nations, Clubs = NationData.Clubs })
)
print(string.format("%d nations, %d clubs", #NationData.Nations, #NationData.Clubs))
