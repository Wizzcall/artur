-- Les gestes des footballeurs : articulations animées par-dessus la course.
-- Chaque geste : { durée, { instant, { articulation = { x, y, z } en degrés, haut = montée en studs } }, ... }
local Gestes = {}
local ARTICULATIONS = { Root = "LowerTorso", Waist = "UpperTorso", Neck = "Head", RightHip = "RightUpperLeg", LeftHip = "LeftUpperLeg", RightKnee = "RightLowerLeg", LeftKnee = "LeftLowerLeg", RightAnkle = "RightFoot", RightShoulder = "RightUpperArm", LeftShoulder = "LeftUpperArm", RightElbow = "RightLowerArm", LeftElbow = "LeftLowerArm" }
Gestes.Liste = {
	Tir = { 0.62, { 0.09, { RightHip = { -55, 0, 0 }, RightKnee = { -75, 0, 0 }, Waist = { 8, -22, 0 }, LeftShoulder = { 40, 0, -60 }, RightShoulder = { -40, 0, 20 }, Root = { 8, 0, 0 } } }, { 0.2, { RightHip = { 85, 0, 0 }, RightKnee = { -8, 0, 0 }, Waist = { -16, 26, 0 }, LeftShoulder = { -40, 0, -50 }, RightShoulder = { 50, 0, 30 }, Root = { 12, 0, 0 }, haut = 0.25 } }, { 0.36, { RightHip = { 60, 0, 0 }, RightKnee = { -25, 0, 0 }, Waist = { -8, 14, 0 }, LeftShoulder = { -20, 0, -30 } } } },
	Passe = { 0.42, { 0.07, { RightHip = { -30, 25, 0 }, RightKnee = { -40, 0, 0 }, Waist = { 0, -10, 0 } } }, { 0.16, { RightHip = { 45, 35, 0 }, RightKnee = { -8, 0, 0 }, Waist = { -6, 10, 0 }, LeftShoulder = { 10, 0, -30 } } } },
	Tacle = { 0.42, { 0.13, { RightHip = { 58, 0, 0 }, RightKnee = { -5, 0, 0 }, LeftKnee = { -35, 0, 0 }, LeftHip = { 20, 0, 0 }, Waist = { -22, 0, 0 }, haut = -0.35 } } },
	Glissade = { 1.25, { 0.12, { Root = { 62, 0, 0 }, RightHip = { 28, 0, 0 }, LeftHip = { 70, 0, 0 }, LeftKnee = { -95, 0, 0 }, Waist = { -28, 0, 0 }, RightShoulder = { -70, 0, 40 }, LeftShoulder = { 50, 0, -40 }, haut = -1.65 } }, { 0.75, { Root = { 66, 0, 0 }, RightHip = { 24, 0, 0 }, LeftHip = { 70, 0, 0 }, LeftKnee = { -95, 0, 0 }, Waist = { -30, 0, 0 }, RightShoulder = { -70, 0, 40 }, haut = -1.65 } } },
	Chute = { 1.05, { 0.18, { Root = { -72, 0, 0 }, RightShoulder = { 130, 0, 0 }, LeftShoulder = { 120, 0, 0 }, RightKnee = { -50, 0, 0 }, haut = -1.6 } }, { 0.7, { Root = { -80, 0, 0 }, RightShoulder = { 110, 0, 0 }, LeftShoulder = { 110, 0, 0 }, LeftKnee = { -50, 0, 0 }, haut = -1.65 } } },
	Tete = { 0.55, { 0.12, { Waist = { 22, 0, 0 }, Neck = { 18, 0, 0 }, RightKnee = { -50, 0, 0 }, LeftKnee = { -40, 0, 0 }, RightShoulder = { 40, 0, 40 }, LeftShoulder = { 40, 0, -40 }, haut = 2.6 } }, { 0.24, { Waist = { -30, 0, 0 }, Neck = { -22, 0, 0 }, RightKnee = { -20, 0, 0 }, haut = 2.4 } } },
	Touche = { 0.45, { 0.08, { Waist = { 20, 0, 0 }, RightShoulder = { 190, 0, 0 }, LeftShoulder = { 190, 0, 0 } } }, { 0.2, { Waist = { -20, 0, 0 }, RightShoulder = { 110, 0, 0 }, LeftShoulder = { 110, 0, 0 } } } },
	Prise = { 0.6, { 0.1, { RightShoulder = { 95, 0, -14 }, LeftShoulder = { 95, 0, 14 }, Waist = { -10, 0, 0 } } }, { 0.4, { RightShoulder = { 70, 0, -20 }, LeftShoulder = { 70, 0, 20 }, RightElbow = { 40, 0, 0 }, LeftElbow = { 40, 0, 0 } } } },
	Appel = { 0.9, { 0.12, { RightShoulder = { 172, 0, 10 } } }, { 0.7, { RightShoulder = { 160, 0, -12 } } } },
	Deception = { 3, { 0.4, { RightShoulder = { 150, 0, -35 }, LeftShoulder = { 150, 0, 35 }, RightElbow = { 95, 0, 0 }, LeftElbow = { 95, 0, 0 }, Neck = { -28, 0, 0 } } }, { 2.6, { RightShoulder = { 150, 0, -35 }, LeftShoulder = { 150, 0, 35 }, RightElbow = { 95, 0, 0 }, LeftElbow = { 95, 0, 0 }, Neck = { -32, 0, 0 } } } },
	-- Célébrations
	Bras = { 5, { 0.3, { RightShoulder = { 168, 0, 24 }, LeftShoulder = { 168, 0, -24 }, Neck = { 16, 0, 0 }, haut = 0.6 } }, { 1.2, { RightShoulder = { 150, 0, 44 }, LeftShoulder = { 150, 0, -44 }, haut = 0 } }, { 1.6, { RightShoulder = { 172, 0, 20 }, LeftShoulder = { 172, 0, -20 }, haut = 1 } }, { 2.4, { RightShoulder = { 150, 0, 44 }, LeftShoulder = { 150, 0, -44 }, haut = 0 } }, { 2.8, { RightShoulder = { 172, 0, 20 }, LeftShoulder = { 172, 0, -20 }, haut = 1 } }, { 4.4, { RightShoulder = { 150, 0, 44 }, LeftShoulder = { 150, 0, -44 } } } },
	Genoux = { 4.6, { 0.35, { Root = { 20, 0, 0 }, RightHip = { 18, 0, 0 }, LeftHip = { 18, 0, 0 }, RightKnee = { -112, 0, 0 }, LeftKnee = { -112, 0, 0 }, RightShoulder = { 60, 0, 75 }, LeftShoulder = { 60, 0, -75 }, Waist = { 14, 0, 0 }, Neck = { 12, 0, 0 }, haut = -1.15 } }, { 3.9, { Root = { 20, 0, 0 }, RightHip = { 18, 0, 0 }, LeftHip = { 18, 0, 0 }, RightKnee = { -112, 0, 0 }, LeftKnee = { -112, 0, 0 }, RightShoulder = { 150, 0, 50 }, LeftShoulder = { 150, 0, -50 }, Waist = { 18, 0, 0 }, Neck = { 16, 0, 0 }, haut = -1.15 } } },
	Avion = { 5, { 0.3, { RightShoulder = { 0, 0, 86 }, LeftShoulder = { 0, 0, -86 }, Root = { -14, 0, 16 } } }, { 1.4, { RightShoulder = { 0, 0, 86 }, LeftShoulder = { 0, 0, -86 }, Root = { -14, 0, -20 } } }, { 2.6, { RightShoulder = { 0, 0, 86 }, LeftShoulder = { 0, 0, -86 }, Root = { -14, 0, 20 } } }, { 4.2, { RightShoulder = { 0, 0, 86 }, LeftShoulder = { 0, 0, -86 }, Root = { -14, 0, -16 } } } },
	Salto = { 1.7, { 0.22, { RightKnee = { -60, 0, 0 }, LeftKnee = { -60, 0, 0 }, RightHip = { 45, 0, 0 }, LeftHip = { 45, 0, 0 }, haut = -0.9 } }, { 0.48, { Root = { 120, 0, 0 }, RightHip = { 80, 0, 0 }, LeftHip = { 80, 0, 0 }, RightKnee = { -100, 0, 0 }, LeftKnee = { -100, 0, 0 }, haut = 4.2 } }, { 0.72, { Root = { 270, 0, 0 }, RightHip = { 70, 0, 0 }, LeftHip = { 70, 0, 0 }, RightKnee = { -90, 0, 0 }, LeftKnee = { -90, 0, 0 }, haut = 3.6 } }, { 0.92, { Root = { 360, 0, 0 }, RightHip = { 40, 0, 0 }, LeftHip = { 40, 0, 0 }, RightKnee = { -60, 0, 0 }, LeftKnee = { -60, 0, 0 }, haut = -0.6 } }, { 1.2, { Root = { 360, 0, 0 }, RightShoulder = { 165, 0, 25 }, LeftShoulder = { 165, 0, -25 } } } },
	Roi = { 4.6, { 0.4, { RightShoulder = { 18, 0, 62 }, LeftShoulder = { 18, 0, -62 }, RightElbow = { 20, 0, 0 }, LeftElbow = { 20, 0, 0 }, Neck = { 14, 0, 0 }, Waist = { 8, 0, 0 } } }, { 3.8, { RightShoulder = { 24, 0, 70 }, LeftShoulder = { 24, 0, -70 }, Neck = { 18, 0, 0 }, Waist = { 10, 0, 0 } } } },
}
Gestes.Joies = { Bras = true, Genoux = true, Avion = true, Salto = true, Roi = true }
local actifs = {} -- [modèle] = { geste, début, sens, joints = { [nom] = { articulation, origine } } }

-- Une articulation bouge par C0 (Motor6D) ou par son attache (nouveaux avatars)
local function lire(j)
	if j:IsA("Motor6D") then
		return j.C0
	end
	return j.Attachment0 and j.Attachment0.CFrame
end
local function ecrire(j, cf)
	if j:IsA("Motor6D") then
		j.C0 = cf
	elseif j.Attachment0 then
		j.Attachment0.CFrame = cf
	end
end
local function trouver(m)
	local l = {}
	for nom, partie in ARTICULATIONS do
		local p = m:FindFirstChild(partie)
		local j = p and p:FindFirstChild(nom)
		local o = j and lire(j)
		if o then
			l[nom] = { j, o }
		end
	end
	return l
end
function Gestes.jouer(m, nom, sens)
	if not m or not (Gestes.Liste[nom] or nom == "Crochet" or nom == "Plongeon") then
		return
	end
	local e = actifs[m]
	if not e then
		e = { joints = trouver(m) }
		actifs[m] = e
	end
	e.nom, e.debut, e.sens = nom, os.clock(), sens
end
local function doux(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- La pose au temps t : { articulation = { x, y, z }, haut = n }
function Gestes.pose(nom, t, cote)
	local g = Gestes.Liste[nom]
	if nom == "Crochet" then -- feinte : un tour complet sur soi, appui bas
		if t > 0.42 then
			return nil
		end
		local u = doux(t / 0.42)
		return { Root = { -8, -cote * u * 360, -cote * 16 * math.sin(u * math.pi) }, RightKnee = { -35 * math.sin(u * math.pi), 0, 0 }, LeftKnee = { -35 * math.sin(u * math.pi), 0, 0 }, RightShoulder = { 0, 0, 45 * math.sin(u * math.pi) }, LeftShoulder = { 0, 0, -45 * math.sin(u * math.pi) }, haut = -0.35 * math.sin(u * math.pi) }
	elseif nom == "Plongeon" then
		if t > 1.35 then
			return nil
		end
		local k = doux(t / 0.2) * (1 - doux((t - 0.95) / 0.4))
		local vol = math.sin(math.clamp(t / 0.55, 0, 1) * math.pi) * 2.2
		return { Root = { 0, 0, -cote * 82 * k }, RightShoulder = { 0, 0, 165 * k }, LeftShoulder = { 0, 0, -165 * k }, RightHip = { 0, 0, 12 * k }, LeftHip = { 20 * k, 0, 0 }, LeftKnee = { -45 * k, 0, 0 }, haut = vol - k * 1.2 }
	end
	if not g or t > g[1] then
		return nil
	end
	local avant, apres = { 0, {} }, { g[1], {} }
	for i = 2, #g do
		if g[i][1] <= t then
			avant = g[i]
		else
			apres = g[i]
			break
		end
	end
	local u = doux((t - avant[1]) / math.max(0.01, apres[1] - avant[1]))
	local pose = { haut = (avant[2].haut or 0) * (1 - u) + (apres[2].haut or 0) * u }
	local fini = apres[1] == g[1]
	for _, source in { avant[2], apres[2] } do
		for nomJ in source do
			if nomJ ~= "haut" and not pose[nomJ] then
				local a, b = avant[2][nomJ] or { 0, 0, 0 }, apres[2][nomJ] or { 0, 0, 0 }
				if fini and nomJ == "Root" and a[1] >= 300 then
					b = { 360, 0, 0 } -- un salto finit debout, sans revenir en arrière
				end
				pose[nomJ] = { a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u }
			end
		end
	end
	return pose
end
local RAD = math.pi / 180
function Gestes.image()
	local t = os.clock()
	for m, e in actifs do
		if not m.Parent then
			actifs[m] = nil
			continue
		end
		local pose = Gestes.pose(e.nom, t - e.debut, e.sens or 1)
		for nom, j in e.joints do
			if not j[1].Parent then
				actifs[m] = nil
				break
			end
			local a = pose and pose[nom]
			local cf = j[2]
			if nom == "Root" and pose then
				cf = cf + Vector3.new(0, pose.haut or 0, 0)
			end
			ecrire(j[1], if a then cf * CFrame.Angles(a[1] * RAD, a[2] * RAD, a[3] * RAD) else cf)
		end
		if not pose then
			actifs[m] = nil
		end
	end
end
return Gestes
