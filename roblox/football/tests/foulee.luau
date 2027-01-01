-- La course des joueurs : pieds qui ne glissent pas, qui ne s'enfoncent pas, mouvements sans à-coup.
-- lune run tests/foulee [fichier.json] exporte aussi des bandes d'images à regarder.
local fs, luau, serde, process = require("@lune/fs"), require("@lune/luau"), require("@lune/serde"), require("@lune/process")
local roblox = require("@lune/roblox") :: any
local CF, V = roblox.CFrame, roblox.Vector3
local Modele = luau.load(luau.compile(fs.readFile("src/shared/Modele.luau")), { environment = { Vector3 = V } })()
local J = Modele.joints
local noeud = {} :: any
function noeud.GetService() return noeud end
function noeud.WaitForChild() return noeud end
local Allure = luau.load(luau.compile(fs.readFile("src/client/Allure.luau")), { environment = { Vector3 = V, CFrame = CF, game = noeud, require = function() return Modele end } })()
local function ang(a) return if a then CF.Angles(math.rad(a[1]), math.rad(a[2]), math.rad(a[3])) else CF.new() end
-- Position du talon et de la pointe de chaque pied
local function pieds(pose)
	local l = {}
	local racine = CF.new(J.Root + V.new(0, pose.haut, 0)) * ang(pose.Root)
	for _, c in { "Right", "Left" } do
		local h = racine * CF.new(J[c .. "Hip"] - J.Root) * ang(pose[c .. "Hip"])
		local g = h * CF.new(J[c .. "Knee"] - J[c .. "Hip"]) * ang(pose[c .. "Knee"])
		local p = g * CF.new(J[c .. "Ankle"] - J[c .. "Knee"]) * ang(pose[c .. "Ankle"])
		table.insert(l, { (p * CF.new(0, -J.RightAnkle.Y, 0.26)).Position, (p * CF.new(0, -J.RightAnkle.Y, -0.44)).Position })
	end
	return l
end
local rate = 0
local function verifier(nom, ok, d)
	print((if ok then "ok    " else "RATÉ  ") .. nom .. "  " .. d)
	if not ok then rate += 1 end
end
local sortie = {}
for _, x in { { 3, 1, 0 }, { 6, 1, 0 }, { 9, 1, 0 }, { 13.5, 1, 0 }, { 17, 1, 0 }, { 21, 1, 0 }, { 9, -1, 0 }, { 9, 0, 1 }, { 13.5, 0.7, 0.7 } } do
	local v, av, lat = x[1], x[2], x[3]
	local L = Allure.foulee(v, av)
	local avant, glisse, bas, saut, pire, vit, pose_ = nil, 0, 0, 0, "", {}, 0
	local N = 240
	local anc = nil
	for i = 0, N do
		local pose = Allure.pose(v, av, lat, i / N, 1, 0)
		local l = pieds(pose)
		local dd = L / N
		if avant then
			for k, p in l do
				for m = 1, 2 do
					local a, b = avant[k][m], p[m]
					bas = math.min(bas, b.Y)
					if a.Y < 0.05 and b.Y < 0.05 then pose_ += 1 -- posé : sa vitesse sur l'herbe doit être nulle (en moyenne)
						local sol = (b - a) + V.new(lat * dd, 0, -av * dd)
						glisse += V.new(sol.X, 0, sol.Z).Magnitude / dd
					end
				end
			end
			for nom, a in pose do
				if type(a) == "table" then
					local b = anc[nom]
					for m = 1, 3 do
						local vite = (a[m] - b[m]) * N
						if vit[nom .. m] and math.abs(vite - vit[nom .. m]) > saut then saut, pire = math.abs(vite - vit[nom .. m]), nom .. m .. " " .. string.format("%.2f", i / N) end
						vit[nom .. m] = vite
					end
				end
			end
		end
		avant, anc = l, pose
	end
	local nom = string.format("v %.1f avant %.1f côté %.1f", v, av, lat)
	glisse /= math.max(1, pose_)
	verifier(nom, glisse < 0.1 and pose_ > 150 and bas > -0.05 and saut < 560, string.format("glisse %.0f %%, posé %d, sous l'herbe %.3f, à-coup %.0f (%s)", glisse * 100, pose_, bas, saut, pire))
	if process.args[1] then
		local s = {}
		for i = 0, 7 do s[i + 1] = Allure.pose(v, av, lat, i / 8, 1, 0) end
		table.insert(sortie, { nom = nom, s = s })
	end
end
if process.args[1] then
	table.insert(sortie, { nom = "repos", s = { Allure.pose(0, 1, 0, 0, 1, 0), Allure.pose(0, 1, 0, 0, 1, 1), Allure.pose(1, 1, 0, 0.2, 1, 0), Allure.pose(21, 1, 0, 0.1, 1, 0, -12, 0), Allure.pose(21, 1, 0, 0.1, 1, 0, 0, 14), Allure.pose(13, 1, 0, 0.1, 1, 0, 9, 0) } })
	fs.writeFile(process.args[1], serde.encode("json", sortie))
end
print(if rate == 0 then "TOUT EST BON" else rate .. " problème(s)")
