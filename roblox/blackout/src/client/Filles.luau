-- Emma et Maissan : deux petites silhouettes, toujours main dans la main. Jamais l'une sans l'autre.
local Filles = {}
local rgb = Color3.fromRGB
local modele, racine, tetes

local function construire()
	modele = Instance.new("Model")
	modele.Name = "Filles"
	racine = Instance.new("Part")
	racine.Name, racine.Transparency, racine.Size = "Base", 1, Vector3.one
	racine.Anchored, racine.CanCollide, racine.CanQuery, racine.CanTouch = true, false, false, false
	racine.CFrame = CFrame.new(0, -650, 0)
	racine.Parent = modele
	tetes = {}
	local function boule(parent, x, y, z, rx, ry, rz, couleur, r, tissu)
		local p = Instance.new("Part")
		p.Name = "Fille"
		p.Size = Vector3.new(rx, ry, rz) * 2
		p.Color, p.Material = couleur, if tissu then Enum.Material.Fabric else Enum.Material.SmoothPlastic
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		local w = Instance.new("Weld")
		w.Name = "Joint"
		w.Part0, w.Part1, w.C0 = parent, p, CFrame.new(x, y, z) * (r or CFrame.new())
		w.Parent = p
		p.CFrame = parent.CFrame * w.C0
		p.Parent = modele
		return p
	end
	local PEAU, CHAUSSETTE, CUIR = rgb(172, 146, 128), rgb(178, 174, 164), rgb(30, 20, 18)
	for i, f in {
		{ x = -0.72, robe = rgb(142, 74, 92), col = rgb(186, 172, 164), cheveux = rgb(70, 42, 26), nom = "Emma" },
		{ x = 0.72, robe = rgb(62, 84, 128), col = rgb(180, 182, 190), cheveux = rgb(16, 12, 12), nom = "Maissan" },
	} do
		local x, cote = f.x, if i == 1 then 1 else -1 -- `cote` : vers l'autre
		for _, s in { -1, 1 } do
			boule(racine, x + s * 0.17, 0.62, 0, 0.1, 0.5, 0.1, CHAUSSETTE)
			boule(racine, x + s * 0.17, 0.12, -0.08, 0.13, 0.12, 0.22, CUIR)
		end
		-- Robe évasée, col, manches
		boule(racine, x, 1.2, 0, 0.52, 0.34, 0.44, f.robe, nil, true)
		boule(racine, x, 1.5, 0, 0.42, 0.42, 0.34, f.robe, nil, true)
		boule(racine, x, 1.95, 0, 0.31, 0.46, 0.23, f.robe, nil, true)
		boule(racine, x, 2.34, -0.01, 0.23, 0.08, 0.2, f.col, nil, true)
		boule(racine, x + cote * 0.3, 2.14, 0, 0.14, 0.19, 0.14, f.robe, CFrame.Angles(0, 0, cote * 0.5), true)
		boule(racine, x - cote * 0.3, 2.14, 0, 0.14, 0.19, 0.14, f.robe, CFrame.Angles(0, 0, -cote * 0.3), true)
		-- Un bras le long du corps, l'autre tendu vers la main de l'amie
		boule(racine, x - cote * 0.4, 1.72, 0, 0.075, 0.44, 0.075, PEAU, CFrame.Angles(0, 0, -cote * 0.16))
		boule(racine, x + cote * 0.52, 1.73, -0.02, 0.075, 0.47, 0.075, PEAU, CFrame.Angles(0, 0, cote * 0.52))
		boule(racine, x + cote * 0.7, 1.34, -0.03, 0.1, 0.12, 0.09, PEAU)
		boule(racine, x, 2.44, 0, 0.1, 0.14, 0.1, PEAU)
		-- Tête (pivot au cou)
		local t = boule(racine, x, 2.86, 0, 0.36, 0.41, 0.36, PEAU)
		t.Name = f.nom
		tetes[f.nom] = { t, CFrame.new(x, 2.86, 0) }
		for _, s in { -1, 1 } do
			boule(t, s * 0.13, 0.02, -0.325, 0.045, 0.06, 0.03, rgb(8, 7, 8))
		end
		boule(t, 0, 0.12, 0.07, 0.4, 0.38, 0.37, f.cheveux, nil, true)
		boule(t, 0, 0.27, -0.16, 0.33, 0.13, 0.22, f.cheveux, nil, true)
		if i == 1 then -- Emma : longs cheveux lisses et ruban
			boule(t, 0, -0.32, 0.22, 0.33, 0.6, 0.16, f.cheveux, nil, true)
			boule(t, 0, 0.34, 0.3, 0.2, 0.09, 0.07, rgb(150, 40, 44), nil, true)
		else -- Maissan : deux couettes bouclées
			for _, s in { -1, 1 } do
				for b = 0, 3 do
					boule(t, s * (0.42 + (b % 2) * 0.06), 0.14 - b * 0.19, 0.12, 0.16 - b * 0.015, 0.15, 0.16 - b * 0.015, f.cheveux, nil, true)
				end
				boule(t, s * 0.38, 0.27, 0.12, 0.07, 0.07, 0.09, rgb(176, 176, 190), nil, true)
			end
		end
	end
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = rgb(150, 170, 214), 9, 0.55
	local a = Instance.new("Attachment")
	a.Position = Vector3.new(0, 3.4, -2)
	a.Parent = racine
	l.Parent = a
	modele.Parent = workspace
end

-- Tête : 0 = droit devant, 1 = tournée par-dessus l'épaule
function Filles.regarder(k)
	for nom, t in tetes do
		t[1].Joint.C0 = t[2] * CFrame.Angles(0, (if nom == "Emma" then -1 else 1) * 2.3 * k, 0.12 * k * (if nom == "Emma" then 1 else -1))
	end
end
-- `sol` : à leurs pieds ; `vers` : ce qu'elles regardent
function Filles.placer(sol, vers)
	if not modele then
		construire()
	end
	Filles.regarder(0)
	racine.CFrame = CFrame.lookAt(sol, Vector3.new(vers.X, sol.Y, vers.Z))
	return modele
end
function Filles.cacher()
	if racine then
		racine.CFrame = CFrame.new(0, -650, 0)
	end
end

return Filles
