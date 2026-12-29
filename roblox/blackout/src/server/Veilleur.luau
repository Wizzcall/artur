-- Le monstre. Il se déplace de case en case dans le labyrinthe : il ne peut donc jamais rester coincé.
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Labyrinthe = require(Shared:WaitForChild("Labyrinthe"))
local Carte = require(script.Parent:WaitForChild("Carte"))

local Veilleur = {}

local HAUTEUR = 5.5
local PLAT = Vector3.new(1, 0, 1)

local function construire(pos: Vector3)
	local modele = Instance.new("Model")
	modele.Name = "Veilleur"
	local function piece(nom, taille, couleur, materiau)
		local p = Instance.new("Part")
		p.Name = nom
		p.Size = taille
		p.Color = couleur
		p.Material = materiau
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = true
		p.Parent = modele
		return p
	end
	local noir = Color3.fromRGB(12, 11, 14)
	local corps = piece("Corps", Vector3.new(2.4, 5, 1.4), noir, Enum.Material.Fabric)
	corps.CFrame = CFrame.new(pos)
	modele.PrimaryPart = corps

	local function attacher(nom, taille, decalage, couleur, materiau)
		local p = piece(nom, taille, couleur or noir, materiau or Enum.Material.Fabric)
		p.Massless = true
		p.CFrame = corps.CFrame * decalage
		local w = Instance.new("Weld")
		w.Name = "Soudure"
		w.Part0 = corps
		w.Part1 = p
		w.C0 = decalage
		w.Parent = p
	end
	attacher("Tete", Vector3.new(1.9, 2.4, 1.8), CFrame.new(0, 3.9, -0.3) * CFrame.Angles(0, 0, 0.2))
	attacher("OeilG", Vector3.new(0.4, 0.4, 0.2), CFrame.new(-0.45, 4.2, -1.25), Color3.new(1, 1, 1), Enum.Material.Neon)
	attacher("OeilD", Vector3.new(0.4, 0.4, 0.2), CFrame.new(0.45, 4.2, -1.25), Color3.new(1, 1, 1), Enum.Material.Neon)
	attacher("BrasG", Vector3.new(0.6, 6.5, 0.6), CFrame.new(-1.6, -0.9, 0))
	attacher("BrasD", Vector3.new(0.6, 6.5, 0.6), CFrame.new(1.6, -0.9, 0))
	attacher("JambeG", Vector3.new(0.7, 3, 0.7), CFrame.new(-0.6, -4, 0))
	attacher("JambeD", Vector3.new(0.7, 3, 0.7), CFrame.new(0.6, -4, 0))

	local lueur = Instance.new("PointLight")
	lueur.Color = Color3.fromRGB(255, 40, 30)
	lueur.Range = 10
	lueur.Brightness = 0.6
	lueur.Parent = corps

	-- La physique suit une cible : le mouvement est lissé automatiquement chez les joueurs
	local point = Instance.new("Attachment")
	point.Parent = corps
	local ap = Instance.new("AlignPosition")
	ap.Mode = Enum.PositionAlignmentMode.OneAttachment
	ap.Attachment0 = point
	ap.MaxForce = math.huge
	ap.Responsiveness = 60
	ap.Position = pos
	ap.Parent = corps
	local ao = Instance.new("AlignOrientation")
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = point
	ao.MaxTorque = math.huge
	ao.Responsiveness = 20
	ao.Parent = corps
	return modele, corps, ap, ao
end

--[[ options :
  manche      résultat de Carte.construireManche
  cibles      () -> { Player } joueurs que le monstre peut poursuivre
  attraper    (Player) -> ()
  fusibles    () -> number de fusibles déjà ramassés ]]
function Veilleur.lancer(options)
	local manche = options.manche
	local n, ouvert = Config.Grille, manche.ouvert
	local pos = Carte.centre(manche.sortie)
	local modele, corps, ap, ao = construire(pos + Vector3.new(0, HAUTEUR, 0))
	modele.Parent = manche.dossier
	corps:SetNetworkOwner(nil)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local obstacles = {}
	for _, p in manche.dossier:GetChildren() do
		if p.Name == "Mur" then
			table.insert(obstacles, p)
		end
	end
	params.FilterDescendantsInstances = obstacles

	local cible, vuA, destination = nil, 0, nil
	local eveil = os.clock() + Config.Repit
	local prochainRegard = 0

	local function racine(joueur)
		return joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
	end
	local function voit(r)
		local yeux = pos + Vector3.new(0, 4, 0)
		local vers = Vector3.new(r.Position.X, 4, r.Position.Z) - yeux
		return vers.Magnitude <= Config.MonstreVue and workspace:Raycast(yeux, vers, params) == nil
	end
	local function nouvellePatrouille(cibles)
		-- Une fois sur deux il rôde près d'un joueur : la tension ne retombe jamais longtemps
		local r = #cibles > 0 and math.random() < 0.5 and racine(cibles[math.random(#cibles)])
		if r then
			local case = Carte.caseDe(r.Position)
			local v = Labyrinthe.voisin(n, case, math.random(4))
			return Carte.centre(v or case)
		end
		return Carte.centre(math.random(n * n))
	end

	local connexion = RunService.Heartbeat:Connect(function(dt)
		local t = os.clock()
		if t < eveil then
			return
		end
		local cibles = options.cibles()

		if t >= prochainRegard then
			prochainRegard = t + 0.15
			local meilleur, distance = nil, math.huge
			for _, joueur in cibles do
				local r = racine(joueur)
				if r and voit(r) then
					local d = ((r.Position - pos) * PLAT).Magnitude
					if d < distance then
						meilleur, distance = joueur, d
					end
				end
			end
			if meilleur then
				cible, vuA = meilleur, t
				if distance <= Config.MonstrePortee then
					cible = nil
					eveil = t + 2 -- courte pause après une capture, pour laisser fuir les autres
					modele:SetAttribute("Poursuite", false)
					options.attraper(meilleur)
					return
				end
			elseif cible and (t - vuA > Config.MonstreMemoire or not table.find(cibles, cible)) then
				cible = nil
			end
			modele:SetAttribute("Poursuite", cible ~= nil)
		end

		local vitesse = Config.MonstrePatrouille
		if cible then
			local r = racine(cible)
			if r then
				destination = r.Position * PLAT
			end
			vitesse = math.min(Config.MonstrePoursuite + options.fusibles() * Config.MonstreParFusible, Config.MonstreVitesseMax)
		elseif not destination or (destination - pos).Magnitude < 2 then
			destination = nouvellePatrouille(cibles)
		end
		if not destination then
			return
		end

		local ici, la = Carte.caseDe(pos), Carte.caseDe(destination)
		local point = if ici == la then destination else Carte.centre(Labyrinthe.prochaine(n, ouvert, ici, la))
		local vers = point - pos
		if vers.Magnitude > 0.1 then
			pos += vers.Unit * math.min(vitesse * dt, vers.Magnitude)
			ap.Position = pos + Vector3.new(0, HAUTEUR, 0)
			ao.CFrame = CFrame.lookAt(Vector3.zero, vers)
		end
	end)

	return {
		-- Le joueur est-il en train d'être poursuivi de près ?
		traque = function(joueur)
			local r = racine(joueur)
			return cible == joueur and r ~= nil and ((r.Position - pos) * PLAT).Magnitude < 35 and voit(r)
		end,
		arreter = function()
			connexion:Disconnect()
		end,
	}
end

return Veilleur
