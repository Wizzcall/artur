-- Des matchs entiers entre robots : règles, scores réalistes, aucune balle perdue.
-- rojo build -o Football.rbxlx && lune run tests/match [graine]
local T = require("./moteur")
local process = require("@lune/process")
local fs = require("@lune/fs")
local ws = T.ws
math.randomseed(tonumber(process.args[1]) or 1)
T.lancer(T.jeu:GetService("ServerScriptService").Server.Principal)
T.verifier("stade et joueurs", ws:FindFirstChild("Stade") ~= nil and ws:GetAttribute("Pret") == true)
local film, sorties, maxi = {}, 0, 0
local balle = {}
T.jeu:GetService("ReplicatedStorage").Jeu.OnClientEvent:Connect(function(c, v) if c == "Balle" then balle = v end end)
local n, compte = 0, {}
T.suivre = function()
	n += 1
	if n % 6 == 0 then
		local l = { math.floor(balle.p.X * 10) / 10, math.floor(balle.p.Z * 10) / 10, balle.o, ws:GetAttribute("Phase") }
		for _, m in ws:GetChildren() do
			local id = m:GetAttribute("Num")
			if id then local p = m.HumanoidRootPart.CFrame.Position l[4 + id] = { math.floor(p.X * 10) / 10, math.floor(p.Z * 10) / 10 } if p.X ~= p.X or math.abs(p.X) > 122 or math.abs(p.Z) > 187 then sorties += 1 end end
		end
		table.insert(film, l)
	end
end
local fini = T.avancer(1100, function() return ws:GetAttribute("Phase") == "Fin" or T.duree() > 80 end)
T.verifier("match terminé", ws:GetAttribute("Phase") == "Fin")
for _, r in T.recus do
	local cle = if r[2] == "Remise" then r[3].genre elseif r[2] == "Geste" then "g:" .. r[3].g else r[2]
	compte[cle] = (compte[cle] or 0) + 1
end
local l = {}
for k, v in compte do table.insert(l, k .. " " .. v) end
table.sort(l)
T.ecrire("score", ws:GetAttribute("Score1"), "-", ws:GetAttribute("Score2"), "|", table.concat(l, ", "))
T.verifier("personne hors du stade", sorties == 0)
T.verifier("aucune erreur ni alerte", T.erreurs == 0 and #T.alertes == 0)
if process.args[2] then fs.writeFile(process.args[2], require("@lune/serde").encode("json", film)) end
T.ecrire(math.floor(T.duree()) .. " s", "temps simulé", math.floor(T.horloge() - 1000))
T.ecrire(if T.echecs == 0 then "TOUT EST BON" else T.echecs .. " ÉCHEC(S)")
process.exit(T.echecs)
