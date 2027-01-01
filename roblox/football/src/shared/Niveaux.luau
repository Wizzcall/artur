-- L'expérience : ce que rapporte un match, les niveaux, et ce qu'on gagne à chacun.
local Niveaux = {}
Niveaux.Max = 40
-- XP par action ; `maxi` : au-delà, l'action ne rapporte plus rien dans ce match (répéter dix mille fois le même geste ne sert à rien)
Niveaux.Actions = {
	{ id = "But", nom = "BUTS", xp = 50 },
	{ id = "Passe", nom = "PASSES DÉCISIVES", xp = 35 },
	{ id = "Arret", nom = "ARRÊTS", xp = 25 },
	{ id = "Recup", nom = "BALLONS RÉCUPÉRÉS", xp = 5, maxi = 20 },
	{ id = "Dribble", nom = "DRIBBLES", xp = 4, maxi = 20 },
}
Niveaux.Resultats = { Victoire = 180, Nul = 130, Defaite = 100 } -- match joué en entier
Niveaux.Arbitre = { base = 100, note = 12 }
function Niveaux.cout(n) -- pour passer du niveau n au suivant : un match au début, quatre ou cinq à la fin
	return 200 + 45 * (n - 1)
end
-- Rend : niveau, XP dans ce niveau, XP qu'il faut pour le suivant (0 au dernier)
function Niveaux.de(xp)
	local n = 1
	while n < Niveaux.Max and xp >= Niveaux.cout(n) do
		xp -= Niveaux.cout(n)
		n += 1
	end
	return n, if n == Niveaux.Max then 0 else xp, if n == Niveaux.Max then 0 else Niveaux.cout(n)
end
function Niveaux.note(note) -- bien jouer compte aussi
	return math.max(0, math.floor((note - 6) * 20 + 0.5))
end
-- XP d'une action répétée n fois dans le match
function Niveaux.action(x, n)
	return math.min(n, x.maxi or n) * x.xp
end
-- Les gros lots ; les autres niveaux donnent des crédits
local LOTS = {
	[3] = { "Joie", "Genoux" }, [5] = { "Effet", "TirEmeraude" }, [8] = { "Drib", "Rateau" }, [10] = { "Crampons", "Ocean" },
	[12] = { "Effet", "TirPlasma" }, [15] = { "Crampons", "Galaxie" }, [18] = { "Drib", "Elastico" }, [20] = { "Joie", "Salto" },
	[24] = { "Effet", "TirSolaire" }, [27] = { "Drib", "Toupie" }, [30] = { "Crampons", "Aurore" }, [35] = { "Joie", "Roi" }, [40] = { "Effet", "TirCosmos" },
}
function Niveaux.lot(n) -- ce qu'on reçoit en arrivant au niveau n : crédits, et parfois un article
	local l = LOTS[n]
	return { n = n, pieces = if l then 150 else 100 + n * 10, rayon = l and l[1], id = l and l[2] }
end
return Niveaux
