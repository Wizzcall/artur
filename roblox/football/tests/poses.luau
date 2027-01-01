-- Calcule la silhouette de chaque geste, pour la regarder : lune run tests/poses fichier.json
local fs, luau, serde, process = require("@lune/fs"), require("@lune/luau"), require("@lune/serde"), require("@lune/process")
local roblox = require("@lune/roblox") :: any
local CF, V = roblox.CFrame, roblox.Vector3
local Allure = { pose = function() return { haut = 0 } end, foulee = function() return 1 end }
local G = luau.load(luau.compile(fs.readFile("src/client/Gestes.luau")), { environment = { Vector3 = V, CFrame = CF, script = { Parent = { WaitForChild = function() end } }, require = function() return Allure end } })()
local OS = { { "Bassin", nil, "Root", { 0, -1, 0 }, { 0, -0.2, 0 }, { 2, 0.4, 1 } }, { "Torse", "Bassin", "Waist", { 0, 0.2, 0 }, { 0, -0.8, 0 }, { 2, 1.6, 1 } }, { "Tete", "Torse", "Neck", { 0, 0.8, 0 }, { 0, -0.6, 0 }, { 1.15, 1.2, 1.15 } },
	{ "CD", "Bassin", "RightHip", { 0.5, -0.2, 0 }, { 0, 0.42, 0 }, { 0.95, 1.2, 1 } }, { "JD", "CD", "RightKnee", { 0, -0.4, 0 }, { 0, 0.38, 0 }, { 0.9, 1.2, 0.95 } }, { "PD", "JD", "RightAnkle", { 0, -0.55, 0 }, { 0, 0.1, 0 }, { 1, 0.3, 1.2 } },
	{ "CG", "Bassin", "LeftHip", { -0.5, -0.2, 0 }, { 0, 0.42, 0 }, { 0.95, 1.2, 1 } }, { "JG", "CG", "LeftKnee", { 0, -0.4, 0 }, { 0, 0.38, 0 }, { 0.9, 1.2, 0.95 } }, { "PG", "JG", "LeftAnkle", { 0, -0.55, 0 }, { 0, 0.1, 0 }, { 1, 0.3, 1.2 } },
	{ "BD", "Torse", "RightShoulder", { 1, 0.56, 0 }, { -0.5, 0.39, 0 }, { 0.95, 1.2, 1 } }, { "AD", "BD", "RightElbow", { 0, -0.33, 0 }, { 0, 0.26, 0 }, { 0.9, 1.1, 0.95 } }, { "BG", "Torse", "LeftShoulder", { -1, 0.56, 0 }, { 0.5, 0.39, 0 }, { 0.95, 1.2, 1 } }, { "AG", "BG", "LeftElbow", { 0, -0.33, 0 }, { 0, 0.26, 0 }, { 0.9, 1.1, 0.95 } } }
local sortie = {}
local noms = { "Plongeon" }
for n in G.Liste do table.insert(noms, n) end
table.sort(noms)
for _, nom in noms do
	local duree = if nom == "Plongeon" then 1.35 else G.Liste[nom][1]
	local suite = {}
	for i = 0, 7 do
		local p = G.pose(nom, duree * i / 7.01, 1) or {}
		local m, l = {}, {}
		for _, o in OS do
			local base = if o[2] then m[o[2]] else CF.new(0, 3, 0)
			local a = p[o[3]] or { 0, 0, 0 }
			local j = CF.new(o[4][1], o[4][2] + (if o[3] == "Root" then p.haut or 0 else 0), o[4][3]) * CF.Angles(math.rad(a[1]), math.rad(a[2]), math.rad(a[3]))
			m[o[1]] = base * j * CF.new(-o[5][1], -o[5][2], -o[5][3])
			local coins = {}
			for x = -1, 1, 2 do for y = -1, 1, 2 do for z = -1, 1, 2 do local q = (m[o[1]] * CF.new(x * o[6][1] / 2, y * o[6][2] / 2, z * o[6][3] / 2)).Position table.insert(coins, { q.X, q.Y, q.Z }) end end end
			table.insert(l, { n = o[1], c = coins })
		end
		suite[i + 1] = l
	end
	table.insert(sortie, { nom = nom, s = suite })
end
fs.writeFile(process.args[1], serde.encode("json", sortie))
