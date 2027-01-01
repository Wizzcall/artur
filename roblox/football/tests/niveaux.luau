-- L'XP et les crédits : chaque action, chaque lot, un but annulé, un départ avant la fin. rojo build -o Football.rbxlx && lune run tests/niveaux
local T = require("./moteur")
local process = require("@lune/process")
local verifier = T.verifier
local SSS, RS = T.jeu:GetService("ServerScriptService"), T.jeu:GetService("ReplicatedStorage")
T.lancer(SSS.Server.Principal)
local a = T.ajouter("Alice", 1)
T.avancer(0.5)
local D, N, C = T.require(SSS.Server.Donnees), T.require(RS.Shared.Niveaux), T.require(RS.Shared.Config)
local function att(c) return a:GetAttribute(c) end
verifier("on commence au niveau 1", N.de(0) == 1 and att("XP") == 0)
local somme, crois = 0, true
for n = 1, N.Max - 1 do
	local k, d, b = N.de(somme)
	crois = crois and k == n and d == 0 and b == N.cout(n) and N.de(somme + N.cout(n) - 1) == n
	somme += N.cout(n)
end
verifier("la courbe est juste jusqu'au niveau " .. N.Max .. " (" .. somme .. " XP)", crois and N.de(somme) == N.Max and N.de(somme * 9) == N.Max)
for n = 2, N.Max do
	local l = N.lot(n)
	if l.id then verifier("lot du niveau " .. n .. " : " .. l.id, C.article(l.rayon, l.id).id == l.id and C.article(l.rayon, l.id).rang ~= "Exclusif" and (C.article(l.rayon, l.id).niveau or n) == n) end
end
verifier("on n'achète pas un lot de niveau", D.acheter(a, "Effet", "TirEmeraude") == "Non")
-- Un niveau : crédits reçus une seule fois
local p = att("Pieces")
local av, ap, lots = D.xp(a, 200)
verifier("niveau 2 : +" .. (att("Pieces") - p), av == 0 and ap == 200 and #lots == 1 and lots[1].n == 2 and att("Pieces") - p == N.lot(2).pieces)
p = att("Pieces") D.xp(a, 0)
verifier("pas payé deux fois", att("Pieces") == p)
-- Un article déjà acheté est remboursé
D.ajouter(a, "Pieces", 5000)
verifier("célébration achetée", D.acheter(a, "Joie", "Genoux") == "Oui")
p = att("Pieces") D.xp(a, N.cout(2))
verifier("déjà à lui : le prix est rendu", att("Pieces") - p == N.lot(3).pieces + C.article("Joie", "Genoux").prix)
D.xp(a, N.cout(3) + N.cout(4))
verifier("niveau 5 : le tir émeraude est à lui, et s'équipe", D.possede(a, "TirEmeraude") and D.acheter(a, "Effet", "TirEmeraude") == "Oui" and att("Effet") == "TirEmeraude")
p = att("Pieces") local _, _, tout = D.xp(a, somme * 2)
verifier("jusqu'au bout : " .. #tout .. " lots", #tout == N.Max - 5 and N.de(att("XP")) == N.Max and D.possede(a, "TirCosmos") and D.possede(a, "Galaxie"))
verifier("visible au classement", a.leaderstats.Niveau.Value == N.Max)
D.sauver(a)
verifier("sauvegardé", T.stockage["j_1"].XP == att("XP"))
-- Dans un vrai match
local Act = RS.Action
local b = T.ajouter("Bob", 2)
T.avancer(0.5)
T.Players.LocalPlayer = a
Act:FireServer("Entrer", 11)
T.avancer(60, function() return T.ws:GetAttribute("Phase") == "Jeu" end)
verifier("sur le terrain", att("Place") == 11)
T.avancer(900, function() return T.ws:GetAttribute("Phase") == "MiTemps" end)
T.avancer(120)
T.Players.LocalPlayer = b
Act:FireServer("Entrer", 22)
T.avancer(900, function() return T.ws:GetAttribute("Phase") == "Fin" end)
T.avancer(0.5)
local r = {}
for _, x in T.recus do if x[2] == "Recap" then r[x[1]] = x[3] end end
verifier("chacun reçoit son bilan", r.Alice ~= nil and r.Bob ~= nil)
for nom, x in r do
	local plein, l = N.Resultats[x.resultat], x.lignes[1]
	verifier(nom .. " " .. x.resultat .. " : +" .. l[3] .. " crédits, +" .. l[4] .. " XP sur " .. plein, if nom == "Alice" then l[4] == plein else l[4] < plein * 0.6 and l[4] >= plein * 0.25)
	local somme2 = 0 for _, q in x.lignes do somme2 += q[4] end
	verifier("   la barre monte du bon nombre (" .. somme2 .. ")", x.apres - x.avant == somme2)
end
verifier("aucune erreur", T.erreurs == 0)
T.ecrire(if T.echecs == 0 then "TOUT EST BON" else T.echecs .. " ÉCHEC(S)")
