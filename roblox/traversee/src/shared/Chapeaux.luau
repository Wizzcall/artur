-- Formes des chapeaux, partagées entre le jeu et l'aperçu de la boutique. Repère : centre de la tête, -Z devant.
local rgb, V, C = Color3.fromRGB, Vector3.new, CFrame.new
local DEBOUT = CFrame.Angles(0, 0, math.pi / 2)
local BOULE, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
local NEON = Enum.Material.Neon
local OR = rgb(255, 206, 70)
local Chapeaux = {}
local function etoile(l, x, y, z, t, couleur)
	for k = 0, 4 do -- cinq branches qui s'affinent
		local b = C(x, y, z) * CFrame.Angles(0, 0, k * math.pi * 0.4)
		table.insert(l, { V(t * 0.5, t * 0.4, t * 0.3), b * C(0, t * 0.2, 0), couleur, nil, NEON })
		table.insert(l, { V(t * 0.24, t * 0.3, t * 0.3), b * C(0, t * 0.5, 0), couleur, nil, NEON })
	end
end
local FORMES = {
	Antennes = function(l)
		table.insert(l, { V(1.36, 0.16, 0.4), C(0, 0.62, 0), rgb(240, 44, 128) })
		for _, c in { -1, 1 } do
			table.insert(l, { V(0.1, 0.8, 0.1), C(c * 0.42, 1, 0) * CFrame.Angles(0, 0, -c * 0.3), rgb(255, 255, 255) })
			etoile(l, c * 0.56, 1.5, 0, 0.42, OR)
		end
	end,
	Lunettes = function(l)
		for _, c in { -1, 1 } do
			etoile(l, c * 0.34, 0.1, -0.68, 0.46, rgb(240, 44, 128))
			table.insert(l, { V(0.12, 0.34, 0.34), C(c * 0.34, 0.1, -0.78) * CFrame.Angles(0, math.pi / 2, 0), rgb(30, 26, 60), CYL })
			table.insert(l, { V(0.08, 0.1, 1), C(c * 0.66, 0.1, -0.2), rgb(240, 44, 128) })
		end
	end,
	HautDeForme = function(l)
		table.insert(l, { V(0.12, 1.9, 1.9), C(0, 0.6, 0) * DEBOUT, rgb(34, 30, 70), CYL })
		table.insert(l, { V(1.1, 1.25, 1.25), C(0, 1.15, 0) * DEBOUT, rgb(34, 30, 70), CYL })
		table.insert(l, { V(0.24, 1.3, 1.3), C(0, 0.8, 0) * DEBOUT, OR, CYL })
	end,
	Chat = function(l)
		table.insert(l, { V(1.36, 0.14, 0.3), C(0, 0.62, 0), rgb(60, 50, 90) })
		for _, c in { -1, 1 } do
			for k = 0, 3 do
				table.insert(l, { V(0.5 - k * 0.12, 0.15, 0.24), C(c * (0.4 + k * 0.03), 0.72 + k * 0.14, 0), rgb(60, 50, 90) })
				table.insert(l, { V(0.3 - k * 0.09, 0.13, 0.06), C(c * (0.4 + k * 0.03), 0.71 + k * 0.14, -0.13), rgb(255, 130, 190), nil, NEON })
			end
		end
	end,
	Aureole = function(l)
		for k = 0, 15 do
			local a = k * math.pi / 8
			table.insert(l, { V(0.36, 0.14, 0.14), C(math.sin(a) * 0.8, 1.3, math.cos(a) * 0.8) * CFrame.Angles(0, a, 0), rgb(255, 232, 130), nil, NEON })
		end
	end,
	Couronne = function(l)
		table.insert(l, { V(0.36, 1.4, 1.4), C(0, 0.74, 0) * DEBOUT, OR, CYL })
		for k = 0, 7 do
			local a = k * math.pi / 4
			local b = CFrame.Angles(0, a, 0)
			table.insert(l, { V(0.34, 0.5, 0.12), b * C(0, 1.05, -0.62), OR })
			table.insert(l, { V(0.2, 0.2, 0.2), b * C(0, 1.38, -0.62), OR, BOULE })
			table.insert(l, { V(0.2, 0.2, 0.2), b * C(0, 0.74, -0.7), if k % 2 == 0 then rgb(255, 50, 110) else rgb(70, 160, 255), BOULE, NEON })
		end
	end,
}
-- Crée les pièces dans `parent`, posées sur la tête ; le jeu les soude ensuite
function Chapeaux.batir(id, tete, parent)
	local l = {}
	if FORMES[id] then
		FORMES[id](l)
	end
	for _, f in l do
		local p = Instance.new("Part")
		p.Size, p.CFrame, p.Color, p.Shape, p.Material = f[1], tete * f[2], f[3], f[4] or Enum.PartType.Block, f[5] or Enum.Material.SmoothPlastic
		p.CanCollide, p.CanTouch, p.CanQuery, p.Massless, p.CastShadow = false, false, false, true, false
		p.Parent = parent
	end
	return #l
end
return Chapeaux
