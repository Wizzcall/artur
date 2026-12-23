-- Exporte coiffures, barbes et looks en JSON (source unique) : lune run tools/export_hair.luau <sortie.json>
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Hair = require("../src/ReplicatedStorage/Modules/HairDefinitions")
local pieces = {}
for _, catalog in { Hair.Hairstyles, Hair.Beards } do
	for id in catalog do
		pieces[id] = Hair.build(id)
	end
end
fs.writeFile(
	process.args[1] or "hair.json",
	serde.encode("json", { pieces = pieces, looks = Hair.Looks, styles = Hair.Hairstyles })
)
