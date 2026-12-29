-- Génération du labyrinthe et recherche de chemin. Aucune dépendance à Roblox : testable hors Studio.
local Labyrinthe = {}

-- Directions : 1 nord (y-1), 2 est (x+1), 3 sud (y+1), 4 ouest (x-1)
Labyrinthe.DX = { 0, 1, 0, -1 }
Labyrinthe.DY = { -1, 0, 1, 0 }

function Labyrinthe.voisin(n: number, case: number, dir: number): number?
	local x = (case - 1) % n + 1 + Labyrinthe.DX[dir]
	local y = (case - 1) // n + 1 + Labyrinthe.DY[dir]
	if x < 1 or y < 1 or x > n or y > n then
		return nil
	end
	return (y - 1) * n + x
end

local function oppose(dir)
	return (dir + 1) % 4 + 1
end

-- ouvert[case][dir] = true quand on peut passer
function Labyrinthe.generer(n: number, bonus: number, alea: (number, number) -> number)
	local ouvert, vu = {}, {}
	for case = 1, n * n do
		ouvert[case] = {}
	end
	local pile = { 1 }
	vu[1] = true
	while #pile > 0 do
		local case = pile[#pile]
		local choix = {}
		for dir = 1, 4 do
			local v = Labyrinthe.voisin(n, case, dir)
			if v and not vu[v] then
				table.insert(choix, dir)
			end
		end
		if #choix == 0 then
			table.remove(pile)
		else
			local dir = choix[alea(1, #choix)]
			local v = Labyrinthe.voisin(n, case, dir) :: number
			ouvert[case][dir] = true
			ouvert[v][oppose(dir)] = true
			vu[v] = true
			table.insert(pile, v)
		end
	end

	local murs = {}
	for case = 1, n * n do
		for dir = 2, 3 do
			if Labyrinthe.voisin(n, case, dir) and not ouvert[case][dir] then
				table.insert(murs, { case, dir })
			end
		end
	end
	for _ = 1, math.min(bonus, #murs) do
		local mur = table.remove(murs, alea(1, #murs)) :: any
		local v = Labyrinthe.voisin(n, mur[1], mur[2]) :: number
		ouvert[mur[1]][mur[2]] = true
		ouvert[v][oppose(mur[2])] = true
	end
	return ouvert
end

-- Parcours en largeur : distances et prédécesseurs depuis une case
function Labyrinthe.distances(n: number, ouvert, depart: number)
	local dist, avant = { [depart] = 0 }, {}
	local file, tete = { depart }, 1
	while file[tete] do
		local case = file[tete]
		tete += 1
		for dir = 1, 4 do
			if ouvert[case][dir] then
				local v = Labyrinthe.voisin(n, case, dir) :: number
				if not dist[v] then
					dist[v] = dist[case] + 1
					avant[v] = case
					table.insert(file, v)
				end
			end
		end
	end
	return dist, avant
end

-- Prochaine case à rejoindre pour aller de `depart` vers `arrivee`
function Labyrinthe.prochaine(n: number, ouvert, depart: number, arrivee: number): number
	-- On part de l'arrivée : le prédécesseur du départ est donc le prochain pas
	local _, avant = Labyrinthe.distances(n, ouvert, arrivee)
	return avant[depart] or depart
end

return Labyrinthe
