-- La course des footballeurs, calculée : foulée, bras, buste, et des pieds qui ne glissent pas sur l'herbe.
local J = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Modele")).joints
local Allure = {}
local RAD = math.pi / 180
local sin, cos, V = math.sin, math.cos, Vector3.new
-- Trois allures, mélangées selon la vitesse. On décrit le PIED, pas les angles : tant qu'il est posé il recule exactement
-- à la vitesse du joueur, donc il ne glisse jamais ; la hanche, le genou et la cheville s'en déduisent.
-- pose : part de la foulée au sol ; devant : où le pied se pose ; bas, rebond : hauteur du bassin
-- En l'air : loin (0 : où il a quitté le sol, 1 : où il va se poser), haut (studs), bout (angle du pied, pointe en bas = négatif)
local INSTANTS = { 0, 0.14, 0.3, 0.5, 0.7, 0.86, 1 }
local ALLURES = {
	{ v = 5, pose = 0.6, devant = 1.05, bas = 0.2, rebond = -0.04, talon = 16, levee = 34, large = 0.3, tronc = 3, bras = { 12, 20 }, coude = { 22, 9 }, tour = 4,
		loin = { 0, 0.02, 0.2, 0.52, 0.86, 1.03, 1 }, haut = { 0, 0.14, 0.24, 0.14, 0.12, 0.14, 0 }, bout = { -34, -46, -36, -6, 12, 18, 16 } },
	{ v = 12.5, pose = 0.35, devant = 0.8, bas = 0.36, rebond = 0.11, talon = 5, levee = 42, large = 0.21, tronc = 10, bras = { 16, 44 }, coude = { 94, 10 }, tour = 7,
		loin = { 0, -0.05, 0.12, 0.5, 0.9, 1.08, 1 }, haut = { 0, 0.42, 0.78, 0.74, 0.42, 0.16, 0 }, bout = { -42, -66, -72, -40, -6, 7, 5 } },
	{ v = 21, pose = 0.26, devant = 1, bas = 0.38, rebond = 0.1, talon = 0, levee = 46, large = 0.15, tronc = 15, bras = { 30, 64 }, coude = { 102, 16 }, tour = 9,
		loin = { 0, -0.05, 0.12, 0.52, 0.94, 1.12, 1 }, haut = { 0, 0.62, 1.16, 1.22, 0.78, 0.28, 0 }, bout = { -46, -80, -92, -50, -12, 2, 0 } },
}
local function lisse(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- Courbe douce passant par les sept points ; `p0` et `p1` : pentes au départ et à l'arrivée
local function courbe(t, u, p0, p1)
	local k = 1
	while k < 6 and u > INSTANTS[k + 1] do
		k += 1
	end
	local x1, x2 = INSTANTS[k], INSTANTS[k + 1]
	local h = x2 - x1
	local m1 = if k == 1 then p0 else (t[k + 1] - t[k - 1]) / (x2 - INSTANTS[k - 1])
	local m2 = if k == 6 then p1 else (t[k + 2] - t[k]) / (INSTANTS[k + 2] - x1)
	local w = (u - x1) / h
	local w2, w3 = w * w, w * w * w
	return (2 * w3 - 3 * w2 + 1) * t[k] + (w3 - 2 * w2 + w) * m1 * h + (3 * w2 - 2 * w3) * t[k + 1] + (w3 - w2) * m2 * h
end
-- Longueur d'une foulée complète (deux pas), en studs ; `av` : part vers l'avant, de -1 à 1
function Allure.foulee(v, av)
	return math.clamp(2.6 + v * 0.5, 3.2, 12.6) * (if av then 0.66 + 0.34 * math.max(0, av) else 1)
end
------------------------------------------------ la jambe : du pied voulu aux angles
local MEMBRES = {}
for i, c in { "Right", "Left" } do
	local h, g, p = J[c .. "Hip"], J[c .. "Knee"], J[c .. "Ankle"]
	local t, m = g - h, p - g
	MEMBRES[i] = { hanche = c .. "Hip", genou = c .. "Knee", pied = c .. "Ankle", epaule = c .. "Shoulder", coude = c .. "Elbow", h = h - J.Root, p = p, t = t, m = m, a = -t.Y, b = math.sqrt(m.Y * m.Y + m.Z * m.Z), d = math.atan2(m.Z, -m.Y), s = if i == 1 then 1 else -1 }
end
local DROIT = 0.9965 -- une jambe n'est jamais tendue à fond
local function plier(pose, o, bassin, x, y, z, bout)
	local q = bassin:PointToObjectSpace(V(x, y, z)) - o.h
	local a, b = o.a, o.b
	local plan = math.sqrt(math.max(0.01, q.Y * q.Y + q.Z * q.Z + q.X * q.X - (o.t.X + o.m.X) ^ 2))
	local doux = (a + b) * 0.955 -- près de la jambe tendue, le genou se ferme en douceur au lieu de claquer
	if plan > doux then
		local reste = (a + b) * DROIT - doux
		plan = doux + reste * (1 - math.exp(-(plan - doux) / reste))
	end
	plan = math.max(plan, 1.05)
	-- genou
	local g = -math.acos(math.clamp((plan * plan - a * a - b * b) / (2 * a * b), -1, 1)) - o.d
	local cg, sg = cos(g), sin(g)
	local wx, wy, wz = o.t.X + o.m.X, o.t.Y + o.m.Y * cg - o.m.Z * sg, o.m.Y * sg + o.m.Z * cg
	-- hanche : d'abord l'écart sur le côté, puis l'avant-arrière
	local n = math.sqrt(wx * wx + wy * wy)
	local c = math.asin(math.clamp(q.X / n, -1, 1)) - math.atan2(wx, -wy)
	c = math.clamp(c, -0.7, 0.7)
	local yy = wx * sin(c) + wy * cos(c)
	local h = math.atan2(q.Z, q.Y) - math.atan2(wz, yy)
	h = (h + math.pi) % (2 * math.pi) - math.pi
	pose[o.hanche], pose[o.genou] = { h / RAD, 0, c / RAD }, { g / RAD, 0, 0 }
	-- cheville : le pied garde l'inclinaison voulue par rapport au sol
	local r = (bassin.Rotation * CFrame.Angles(h, 0, c) * CFrame.Angles(g, 0, 0)):Inverse() * CFrame.Angles(bout * RAD, 0, 0)
	local ax, ay, az = r:ToEulerAnglesXYZ()
	pose[o.pied] = { math.clamp(ax / RAD, -58, 32), math.clamp(ay / RAD, -25, 25), math.clamp(az / RAD, -25, 25) }
end
local SEMELLE, ARRIERE, AVANT = -J.RightAnkle.Y, 0.26, -0.44 -- sous la cheville : hauteur, talon, appui des orteils
-- `v` : vitesse, `av` et `lat` : part vers l'avant et vers la droite (-1 à 1), `phase` : où en est la foulée, `t` : le temps
-- `garde` : 0 à 1, jambes fléchies ; `px`, `pz` : le corps penché par l'élan ; `place` : pas sur place pour pivoter (0 à 1)
-- La hauteur du bassin est rendue dans pose.haut
function Allure.pose(v, av, lat, phase, t, garde, px, pz, place)
	px, pz, place = px or 0, pz or 0, place or 0
	local bouge = lisse(v / 2.2)
	local i = if v < ALLURES[2].v then 1 else 2
	local A, B = ALLURES[i], ALLURES[i + 1]
	local w = lisse((v - A.v) / (B.v - A.v))
	local function x(cle)
		return A[cle] + (B[cle] - A[cle]) * w
	end
	local avant = math.max(0, av)
	local cote = math.abs(lat)
	local appui, devant, large = x("pose"), x("devant"), x("large")
	local elan = 0.55 + 0.45 * avant -- en arrière et de côté : petits pas rasants
	local longueur = Allure.foulee(v, av) * appui -- chemin du pied au sol
	devant = math.min(devant * (0.5 + 0.5 * avant), longueur * 0.45)
	local calme = 1 - bouge
	local souffle, balance = sin(t * 2.1), sin(t * 0.62)
	local pose = {}
	local cycle = phase * 2 * math.pi
	-- Le bassin : bas quand une jambe porte, haut entre deux appuis
	local bas = x("bas") * bouge + calme * (0.035 + 0.3 * garde)
	local haut = -bas - x("rebond") * bouge * cos(2 * cycle - 2 * math.pi * appui) - math.abs(pz) * 0.006
	local tronc = x("tronc") * bouge * (if av < -0.3 then -0.3 else 0.35 + 0.65 * avant)
	local tour = cos(cycle + 0.44) * x("tour") * bouge * elan -- la hanche suit la jambe qui part devant
	local porte = cos(cycle - math.pi * appui) * bouge -- 1 : la jambe droite porte le corps
	pose.Root = { -tronc * 0.5 + px * 0.55 - calme * (1 + 7 * garde), tour, pz + porte * (1.6 + 1.4 * cote) + calme * balance * 1.2 }
	local bassin = CFrame.new(J.Root + V(porte * 0.05 + calme * balance * 0.07, haut, 0)) * CFrame.Angles(pose.Root[1] * RAD, pose.Root[2] * RAD, pose.Root[3] * RAD)
	for n = 1, 2 do
		local o = MEMBRES[n]
		local ph = (phase + (n - 1) * 0.5) % 1
		local loin, leve, bout
		if ph < appui then
			local u = ph / appui
			loin = devant - longueur * u
			leve = 0
			bout = x("talon") * (1 - lisse(u / 0.22)) - x("levee") * lisse((u - 0.42) / 0.58) ^ 1.3
		else
			local u = (ph - appui) / (1 - appui)
			local pente = -(1 - appui) / appui * 0.75
			local a, b = courbe(A.loin, u, pente, pente), courbe(B.loin, u, pente, pente)
			loin = devant - longueur + longueur * (a + (b - a) * w)
			a, b = courbe(A.haut, u, 1.2, -0.9), courbe(B.haut, u, 2.6, -1.2)
			leve = math.max(0, a + (b - a) * w) * elan
			a, b = courbe(A.bout, u, -90, -10), courbe(B.bout, u, -160, -10)
			bout = a + (b - a) * w
			if place > 0 then
				leve = math.max(leve, sin(u * math.pi) * 0.22 * place)
			end
		end
		bout *= bouge * (0.35 + 0.65 * avant)
		loin *= bouge
		leve *= math.max(bouge, place)
		-- Au repos, les pieds sont à leur place ; en courant, ils se rapprochent de la ligne du milieu
		local ecart = o.p.X + o.s * calme * (0.06 + 0.26 * garde) + (o.s * (large + 0.1 * cote) - o.p.X) * bouge
		local recul = calme * (if n == 1 then 0.1 else -0.12) * (1 - garde)
		local pivot = if bout > 0 then ARRIERE else AVANT
		local c, s = cos(bout * RAD), sin(bout * RAD)
		-- le pied tourne autour du talon ou des orteils, qui restent au sol
		local y, z = leve - (SEMELLE * c - pivot * s), pivot - (SEMELLE * s + pivot * c)
		plier(pose, o, bassin, ecart + lat * loin, y, o.p.Z - av * loin + z + recul, bout)
		-- Le bras part à l'opposé de la jambe du même côté
		local b = -cos((ph + 0.07) * 2 * math.pi)
		local br, co = b * (if b > 0 then A.bras[1] + (B.bras[1] - A.bras[1]) * w else A.bras[2] + (B.bras[2] - A.bras[2]) * w), A.coude[1] + (B.coude[1] - A.coude[1]) * w
		local jeu = A.coude[2] + (B.coude[2] - A.coude[2]) * w
		br *= bouge * elan
		pose[o.epaule] = { br + calme * (3 + souffle * 1.2 + 24 * garde), o.s * (5 - 15 * math.max(0, b) * w) * bouge, o.s * (calme * (4 + 20 * garde) + bouge * (3 + 5 * w + 6 * cote)) }
		pose[o.coude] = { calme * (13 + souffle + 26 * garde) + bouge * (co + jeu * cos((ph - 0.5 + 0.13) * 2 * math.pi)), 0, 0 }
	end
	-- Les épaules tournent à l'inverse du bassin ; la tête reste droite et regarde devant
	local vrille = -tour * 2.3
	pose.Waist = { -tronc * 0.5 + px * 0.45 - calme * (1 + souffle * 0.8 + 4 * garde) - sin(2 * cycle) * 1.1 * bouge, vrille, -porte * 1.8 - pz * 0.25 - calme * balance * 1.2 }
	pose.Neck = { (tronc - px) * 0.75 + calme * (2 + 11 * garde) + sin(2 * cycle) * 0.8 * bouge, -(tour + vrille) * 0.9, -pz * 0.45 }
	pose.haut = haut
	return pose
end
local TALON, POINTE, DESSOUS = 0.28, -0.62, -J.RightAnkle.Y
-- On ne suit que la hauteur : (x, y, z) est la ligne « vers le haut » de la rotation, sans fabriquer de CFrame
local function tourner(x, y, z, a)
	if not a then
		return x, y, z
	end
	local q = a[1] * RAD
	local c, s = cos(q), sin(q)
	y, z = y * c + z * s, z * c - y * s
	if a[2] ~= 0 then
		q = a[2] * RAD
		c, s = cos(q), sin(q)
		x, z = x * c - z * s, x * s + z * c
	end
	if a[3] ~= 0 then
		q = a[3] * RAD
		c, s = cos(q), sin(q)
		x, y = x * c + y * s, y * c - x * s
	end
	return x, y, z
end
local OS = {}
for i, c in { "Right", "Left" } do
	local h, g, p = J[c .. "Hip"], J[c .. "Knee"], J[c .. "Ankle"]
	OS[i] = { c .. "Hip", c .. "Knee", c .. "Ankle", h - J.Root, g - h, p - g }
end
-- De combien monter le bassin pour que la semelle la plus basse touche juste le sol
function Allure.sol(pose)
	local bas = math.huge
	local rx, ry, rz = tourner(0, 1, 0, pose.Root)
	for _, o in OS do
		local d = o[4]
		local haut = J.Root.Y + rx * d.X + ry * d.Y + rz * d.Z
		local x, y, z = rx, ry, rz
		for k = 1, 3 do
			x, y, z = tourner(x, y, z, pose[o[k]])
			local e = o[4 + k]
			if e then
				haut += x * e.X + y * e.Y + z * e.Z
			end
		end
		bas = math.min(bas, haut + y * DESSOUS + math.min(z * TALON, z * POINTE))
	end
	return -bas
end
return Allure
