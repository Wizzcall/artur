-- Construit les huit stades : aucun trou dans la liste, aucun bloc sur la pelouse, un poids raisonnable.
-- lune run tests/stades [dossier] [id] exporte chaque stade pour le regarder.
local T = require("./moteur")
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local ws, V, verifier = T.ws, (T.roblox :: any).Vector3, T.verifier
local dossier, seul = process.args[1], process.args[2]
local sh = T.jeu:GetService("ReplicatedStorage").Shared
T.lancer(T.jeu:GetService("ServerScriptService").Server.Principal)
T.avancer(0.5)
local Stades, Clubs = T.require(sh.Stades), T.require(sh.Clubs)
local Tribunes = T.require(T.jeu:GetService("StarterPlayer").StarterPlayerScripts.Client.Tribunes)
local vus = {}
for _, c in Clubs.Tous do vus[Stades.duClub(c.id)] = true end
for _, s in Stades.Liste do verifier("au moins un club joue à " .. s.nom, vus[s.id] == true) end
verifier("jamais deux fois le même stade", Stades.prochain("FR1PAR", "FR1PAR", "Parc") ~= "Parc")
for _, s in Stades.Liste do
	if seul and seul ~= s.id then continue end
	local fini = false
	T.tache.spawn(function() Tribunes.montrer(s.id) fini = true end)
	T.avancer(3)
	local m = ws.Stade:FindFirstChild("Tribunes")
	local n, tex, gene, ecran, fans, drap = 0, 0, nil, 0, 0, 0
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			n += 1
			if p.Name == "Ecran" then ecran += 1 end
			if p.Name == "Fan" then fans += 1 elseif p.Name == "Drapeau" then drap += 1 end
			local q = p.CFrame.Position
			local r = p.CFrame.LookVector * p.Size.Z / 2
			for k = -1, 1 do
				local c = q + r * k
				if math.abs(c.X) < 108 and math.abs(c.Z) < 168 and c.Y > -3 and c.Y < 40 then gene = p.Name end
			end
		elseif p:IsA("Texture") then tex += 1 end
	end
	local un = 0
	for _, x in ws.Stade:GetChildren() do if x.Name == "Tribunes" then un += 1 end end
	verifier(string.format("%s : %d blocs, %d textures, %d supporters 3D, %d drapeaux%s", s.nom, n, tex, fans * 3, drap / 2, if gene then ", GÊNE : " .. gene else ""), fini and un == 1 and n > 150 and n < 1600 and fans * 3 > 400 and drap >= 40 and tex < 1500 and gene == nil and ecran >= 1)
	if dossier then
		local l = {}
		for _, p in ws.Stade:GetDescendants() do
			if p:IsA("BasePart") then
				local x = {}
				for _, t in p:GetChildren() do if t:IsA("Texture") then table.insert(x, { f = t.Face.Name, i = t.Texture, u = t.StudsPerTileU, v = t.StudsPerTileV, ou = t.OffsetStudsU, ov = t.OffsetStudsV, c = { t.Color3.R, t.Color3.G, t.Color3.B }, t = t.Transparency }) elseif t:IsA("SurfaceGui") and t:FindFirstChild("Image") then table.insert(x, { f = "Front", pub = t.Image.ImageRectOffset.Y / 128 }) end end
				table.insert(l, { n = p.Name, g = p:GetAttribute("Groupe"), sh = if p:IsA("WedgePart") then "Wedge" elseif p:IsA("Part") then p.Shape.Name else nil, c = { p.Color.R, p.Color.G, p.Color.B }, m = p.Material.Name, v = p.MaterialVariant, t = p.Transparency, s = { p.Size.X, p.Size.Y, p.Size.Z }, cf = { p.CFrame:GetComponents() }, x = x })
			end
		end
		fs.writeFile(dossier .. "/stade_" .. s.id .. ".json", serde.encode("json", { heure = s.heure, blocs = l }))
	end
end
verifier("aucune erreur ni alerte", T.erreurs == 0 and #T.alertes == 0)
T.ecrire(math.floor(T.duree()) .. " s")
T.ecrire(if T.echecs == 0 then "TOUT EST BON" else T.echecs .. " ÉCHEC(S)")
process.exit(T.echecs)
