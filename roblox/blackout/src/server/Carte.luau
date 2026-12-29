-- Construit le lobby (une fois) et un hôpital abandonné différent à chaque manche.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Labyrinthe = require(Shared:WaitForChild("Labyrinthe"))

local Carte = {}

local N, S, H, O = Config.Grille, Config.TailleCase, Config.HauteurMur, Config.OrigineCarte

local function bloc(parent, nom, taille, cf, couleur, materiau)
	local p = Instance.new("Part")
	p.Name = nom
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = taille
	p.CFrame = cf
	p.Color = couleur
	p.Material = materiau or Enum.Material.Concrete
	p.Parent = parent
	return p
end

local function lumiere(parent, couleur, portee, force)
	local l = Instance.new("PointLight")
	l.Color = couleur
	l.Range = portee
	l.Brightness = force
	l.Parent = parent
	return l
end

local function panneau(part, face, texte, couleur)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.SpecialElite
	label.TextScaled = true
	label.TextColor3 = couleur
	label.Text = texte
	label.Parent = gui
end

function Carte.construireLobby()
	local lobby = Instance.new("Folder")
	lobby.Name = "Lobby"
	local gris, sombre = Color3.fromRGB(70, 72, 78), Color3.fromRGB(38, 40, 46)
	bloc(lobby, "Sol", Vector3.new(70, 2, 70), CFrame.new(0, -1, 0), sombre, Enum.Material.WoodPlanks)
	bloc(lobby, "Plafond", Vector3.new(70, 2, 70), CFrame.new(0, 19, 0), sombre)
	bloc(lobby, "Mur", Vector3.new(70, 18, 2), CFrame.new(0, 9, 34), gris)
	bloc(lobby, "Mur", Vector3.new(2, 18, 70), CFrame.new(34, 9, 0), gris)
	bloc(lobby, "Mur", Vector3.new(2, 18, 70), CFrame.new(-34, 9, 0), gris)
	bloc(lobby, "Mur", Vector3.new(70, 18, 2), CFrame.new(0, 9, -34), gris)
	-- La face avant d'une Part regarde vers -Z : le panneau du fond utilise donc la face arrière (+Z)
	local titre = bloc(lobby, "Titre", Vector3.new(44, 11, 1), CFrame.new(0, 10, -32.5), Color3.new(), Enum.Material.SmoothPlastic)
	panneau(titre, Enum.NormalId.Back, "BLACKOUT\nTrouvez les fusibles. Fuyez le Veilleur.", Color3.fromRGB(255, 60, 50))
	for _, x in { -20, 20 } do
		for _, z in { -20, 20 } do
			local lampe = bloc(lobby, "Lampe", Vector3.new(6, 0.5, 2), CFrame.new(x, 17.7, z), Color3.fromRGB(255, 214, 170), Enum.Material.Neon)
			lumiere(lampe, Color3.fromRGB(255, 200, 150), 40, 1.2)
		end
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(24, 1, 24)
	spawn.CFrame = CFrame.new(0, 0, 8)
	spawn.Color = Color3.fromRGB(55, 57, 64)
	spawn.Material = Enum.Material.Slate
	spawn.Parent = lobby
	lobby.Parent = workspace
end

function Carte.positionLobby()
	return CFrame.new(math.random(-10, 10), 4, math.random(-2, 18))
end

function Carte.centre(case: number): Vector3
	local x, y = (case - 1) % N, (case - 1) // N
	return O + Vector3.new((x + 0.5) * S, 0, (y + 0.5) * S)
end

function Carte.caseDe(pos: Vector3): number
	local x = math.clamp((pos.X - O.X) // S, 0, N - 1)
	local y = math.clamp((pos.Z - O.Z) // S, 0, N - 1)
	return y * N + x + 1
end

local function direction(dir)
	return Vector3.new(Labyrinthe.DX[dir], 0, Labyrinthe.DY[dir])
end

local function invite(parent, action, objet, duree)
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.ObjectText = objet
	p.HoldDuration = duree
	p.MaxActivationDistance = 9
	p.RequiresLineOfSight = false
	p.Parent = parent
	return p
end

function Carte.construireManche(nbFusibles: number)
	local dossier = Instance.new("Folder")
	dossier.Name = "Hopital"
	local alea = Random.new()
	local function entier(a, b)
		return alea:NextInteger(a, b)
	end
	local ouvert = Labyrinthe.generer(N, Config.OuverturesBonus, entier)

	local total = N * S
	local milieu = O + Vector3.new(total / 2, 0, total / 2)
	bloc(dossier, "Sol", Vector3.new(total, 2, total), CFrame.new(milieu - Vector3.new(0, 1, 0)), Color3.fromRGB(58, 62, 60), Enum.Material.Slate)
	bloc(dossier, "Plafond", Vector3.new(total, 2, total), CFrame.new(milieu + Vector3.new(0, H + 1, 0)), Color3.fromRGB(40, 42, 42))

	local couleurMur = Color3.fromRGB(96, 104, 98)
	for case = 1, N * N do
		for dir = 1, 4 do
			local exterieur = Labyrinthe.voisin(N, case, dir) == nil
			-- Les murs intérieurs sont partagés : on ne les pose que depuis l'est et le sud
			if exterieur or (not ouvert[case][dir] and (dir == 2 or dir == 3)) then
				local d = direction(dir)
				local taille = if d.X ~= 0 then Vector3.new(2, H, S + 2) else Vector3.new(S + 2, H, 2)
				bloc(dossier, "Mur", taille, CFrame.new(Carte.centre(case) + d * (S / 2) + Vector3.new(0, H / 2, 0)), couleurMur)
			end
		end
	end

	local depart = 1
	local dist = Labyrinthe.distances(N, ouvert, depart)
	-- La sortie est la case du bord la plus éloignée du départ
	local sortie, dirSortie = depart, 1
	for case = 1, N * N do
		for dir = 1, 4 do
			if Labyrinthe.voisin(N, case, dir) == nil and dist[case] > dist[sortie] then
				sortie, dirSortie = case, dir
			end
		end
	end

	-- Cases restantes mélangées, puis distribuées : fusibles, casiers, décor
	local libres = {}
	for case = 1, N * N do
		if case ~= sortie and dist[case] >= 2 then
			table.insert(libres, case)
		end
	end
	alea:Shuffle(libres)

	local fusibles = {}
	for _ = 1, nbFusibles do
		local pos = Carte.centre(table.remove(libres) :: number)
		local decalage = Vector3.new(entier(-7, 7), 0, entier(-7, 7))
		bloc(dossier, "Caisse", Vector3.new(3, 3, 3), CFrame.new(pos + decalage + Vector3.new(0, 1.5, 0)), Color3.fromRGB(84, 62, 40), Enum.Material.Wood)
		local f = bloc(dossier, "Fusible", Vector3.new(0.8, 1.8, 0.8), CFrame.new(pos + decalage + Vector3.new(0, 3.9, 0)), Color3.fromRGB(255, 200, 60), Enum.Material.Neon)
		f.CanCollide = false
		lumiere(f, Color3.fromRGB(255, 190, 70), 12, 1.5)
		table.insert(fusibles, { part = f, prompt = invite(f, "Prendre", "Fusible", 1.2) })
	end

	local casiers = {}
	while #casiers < Config.Casiers and #libres > 0 do
		local case = table.remove(libres) :: number
		for dir = 1, 4 do
			if not ouvert[case][dir] then
				local d = direction(dir)
				local pos = Carte.centre(case) + d * (S / 2 - 3) + Vector3.new(0, 4, 0)
				local c = bloc(dossier, "Casier", Vector3.new(4.5, 8, 4), CFrame.lookAt(pos, pos - d), Color3.fromRGB(62, 86, 98), Enum.Material.DiamondPlate)
				panneau(c, Enum.NormalId.Front, "| | |\n\n\n•", Color3.fromRGB(20, 28, 32))
				table.insert(casiers, { part = c, prompt = invite(c, "Entrer / Sortir", "Casier", 0.3) })
				break
			end
		end
	end

	for case = 1, N * N do
		if case == depart or entier(1, 100) <= 30 then
			local lampe = bloc(dossier, "Neon", Vector3.new(6, 0.4, 1.2), CFrame.new(Carte.centre(case) + Vector3.new(0, H - 0.3, 0)), Color3.fromRGB(170, 200, 190), Enum.Material.Neon)
			lumiere(lampe, Color3.fromRGB(150, 190, 180), 24, 0.7)
			lampe:AddTag("Clignote")
		end
	end
	for _, case in libres do
		local coin = Vector3.new(if entier(0, 1) == 0 then -9 else 9, 0, if entier(0, 1) == 0 then -9 else 9)
		local pos = CFrame.new(Carte.centre(case) + coin) * CFrame.Angles(0, math.rad(entier(0, 359)), 0)
		bloc(dossier, "Lit", Vector3.new(4, 1, 8), pos * CFrame.new(0, 2, 0), Color3.fromRGB(120, 122, 112), Enum.Material.Fabric)
		bloc(dossier, "Cadre", Vector3.new(3.6, 1.5, 7.6), pos * CFrame.new(0, 0.75, 0), Color3.fromRGB(60, 62, 64), Enum.Material.CorrodedMetal)
	end

	local d = direction(dirSortie)
	local posPorte = Carte.centre(sortie) + d * (S / 2 - 1.5) + Vector3.new(0, 5, 0)
	local porte = bloc(dossier, "Sortie", Vector3.new(10, 10, 1), CFrame.lookAt(posPorte, posPorte - d), Color3.fromRGB(120, 25, 25), Enum.Material.Neon)
	panneau(porte, Enum.NormalId.Front, "SORTIE", Color3.new(1, 1, 1))
	lumiere(porte, Color3.fromRGB(255, 50, 40), 18, 1)

	dossier.Parent = workspace
	return {
		dossier = dossier,
		ouvert = ouvert,
		depart = depart,
		sortie = sortie,
		distances = dist,
		fusibles = fusibles,
		casiers = casiers,
		porte = porte,
	}
end

function Carte.ouvrirSortie(manche)
	local vert = Color3.fromRGB(60, 255, 120)
	manche.porte.Color = vert
	local l = manche.porte:FindFirstChildOfClass("PointLight")
	l.Color = vert
	l.Range = 50
	l.Brightness = 3
end

return Carte
