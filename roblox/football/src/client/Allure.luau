-- La course des footballeurs, calculée : foulée, bras, buste, et les pieds toujours posés sur l'herbe.
local J = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Modele")).joints
local Allure = {}
local RAD = math.pi / 180
-- Une foulée complète d'une jambe : { instant, angle }. 0 : le pied se pose ; puis il pousse, remonte et revient
local COURSE = {
	hanche = { { 0, 33 }, { 0.13, 6 }, { 0.29, -30 }, { 0.42, -20 }, { 0.6, 26 }, { 0.76, 56 }, { 0.88, 46 } },
	genou = { { 0, -14 }, { 0.13, -36 }, { 0.29, -14 }, { 0.42, -72 }, { 0.58, -112 }, { 0.76, -74 }, { 0.9, -20 } },
	pied = { { 0, 6 }, { 0.15, 16 }, { 0.3, -28 }, { 0.5, -18 }, { 0.75, 4 }, { 0.9, 6 } },
}
local MARCHE = {
	hanche = { { 0, 23 }, { 0.3, 1 }, { 0.58, -19 }, { 0.7, -6 }, { 0.85, 24 } },
	genou = { { 0, -4 }, { 0.14, -15 }, { 0.36, -6 }, { 0.56, -22 }, { 0.72, -58 }, { 0.88, -18 } },
	pied = { { 0, 4 }, { 0.12, -3 }, { 0.4, 9 }, { 0.6, -18 }, { 0.75, 0 } },
}
-- Courbe douce qui boucle, mise en table une fois pour toutes
local N = 64
local function tabler(l)
	local t, n = {}, #l
	for i = 0, N - 1 do
		local x, k = i / N, 1
		for j = 1, n do
			if l[j][1] <= x then
				k = j
			end
		end
		local function p(j)
			local q = (j - 1) % n + 1
			return l[q][1] + math.floor((j - 1) / n), l[q][2]
		end
		local x0, y0 = p(k - 1)
		local x1, y1 = p(k)
		local x2, y2 = p(k + 1)
		local x3, y3 = p(k + 2)
		local h, u = x2 - x1, (x - x1) / (x2 - x1)
		local m1, m2 = (y2 - y0) / (x2 - x0) * h, (y3 - y1) / (x3 - x1) * h
		local u2, u3 = u * u, u * u * u
		t[i] = (2 * u3 - 3 * u2 + 1) * y1 + (u3 - 2 * u2 + u) * m1 + (3 * u2 - 2 * u3) * y2 + (u3 - u2) * m2
	end
	return t
end
for _, a in { COURSE, MARCHE } do
	for nom, l in a do
		a[nom] = tabler(l)
	end
end
local function lire(t, phase)
	local x = phase % 1 * N
	local i = math.floor(x)
	return t[i] + (t[(i + 1) % N] - t[i]) * (x - i)
end
-- Longueur d'une foulée complète (deux pas) selon la vitesse, en studs
function Allure.foulee(v)
	return math.clamp(2.6 + v * 0.5, 3.2, 12.2)
end
-- `v` : vitesse, `av` et `lat` : part vers l'avant et vers la droite (-1 à 1), `phase` : où en est la foulée, `t` : le temps, `garde` : 0 à 1, jambes fléchies
function Allure.pose(v, av, lat, phase, t, garde)
	local bouge = math.clamp(v / 2.5, 0, 1)
	local k = math.clamp((v - 5) / 7, 0, 1) -- 0 : marche, 1 : course
	k = k * k * (3 - 2 * k)
	local vite = math.clamp((v - 13) / 8, 0, 1)
	local ampli = bouge * (if av < -0.3 then 0.62 else 0.55 + 0.45 * math.abs(av)) * (1 - 0.28 * k * (1 - vite))
	local souffle = math.sin(t * 2.1)
	local calme = 1 - bouge
	local fl = calme * (9 + 17 * garde) -- flexion à l'arrêt
	local pose = {}
	for i = 1, 2 do
		local c, s, ph = if i == 1 then "Right" else "Left", if i == 1 then 1 else -1, phase + (i - 1) * 0.5
		local h = lire(MARCHE.hanche, ph) * (1 - k) + lire(COURSE.hanche, ph) * k
		local g = lire(MARCHE.genou, ph) * (1 - k) + lire(COURSE.genou, ph) * k
		local p = lire(MARCHE.pied, ph) * (1 - k) + lire(COURSE.pied, ph) * k
		local ecart = math.sin(ph * 2 * math.pi) * lat * 20 * bouge
		pose[c .. "Hip"] = { h * ampli + fl, 0, s * (calme * (3 + 6 * garde) - 1.5 * bouge) + ecart }
		pose[c .. "Knee"] = { g * (0.35 * bouge + 0.65 * ampli) - fl * 1.9, 0, 0 }
		pose[c .. "Ankle"] = { p * ampli + fl * 0.9, 0, 0 }
		-- Le bras part à l'opposé de la jambe
		local b = -math.sin((ph + 0.17) * 2 * math.pi)
		local ampleur = (17 + 21 * k + 12 * vite) * bouge
		pose[c .. "Shoulder"] = { b * ampleur - 7 * k + calme * (4 + souffle * 1.2 + 22 * garde), -s * 10 * k * math.max(0, b), s * (calme * (3 + 20 * garde) + 5 * k - 2) }
		pose[c .. "Elbow"] = { calme * (14 + 26 * garde) + bouge * (16 + 58 * k + 8 * vite + b * (6 + 12 * k)), 0, 0 }
	end
	local tour = math.sin((phase + 0.17) * 2 * math.pi) * bouge
	local pas = math.sin(phase * 4 * math.pi)
	local pente = -(1.5 + 6 * k + 6 * vite) * bouge * (if av < -0.3 then -0.4 else 1)
	pose.Root = { pente - calme * (2 + 8 * garde), tour * (4 + 3 * k), math.sin(phase * 2 * math.pi + 0.6) * (1.6 + 1.4 * k) * bouge }
	pose.Waist = { -calme * (1 + souffle * 0.8 + 3 * garde) - 2 * k * bouge + pas * 1.2 * k, -tour * (8 + 8 * k), -math.sin(phase * 2 * math.pi + 0.6) * 1.6 * bouge }
	pose.Neck = { -pente * 0.7 + calme * (3 + 9 * garde) - pas * 1 * k, tour * (4 + 5 * k), 0 }
	-- Entre deux appuis, le corps vole un tout petit peu
	local vol = 0
	if k > 0 then
		local u = phase % 0.5
		if u > 0.3 then
			vol = math.sin((u - 0.3) / 0.2 * math.pi) * 0.2 * k * bouge
		end
	end
	return pose, vol
end
local TALON, POINTE, DESSOUS = 0.28, -0.62, -J.RightAnkle.Y
local sin, cos = math.sin, math.cos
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
