-- Les neuf missions installées dans les pièces, contre un mur.
-- Repère : dos au mur côté +Z, face au joueur côté -Z. Chaque fabrique renvoie la pièce qui réagit.
local Kit = require(script.Parent.Props).kit
local M = Enum.Material
local rgb = Color3.fromRGB
local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local WOOD, DARK, IRON, BRASS = rgb(84, 56, 38), rgb(26, 22, 24), rgb(64, 66, 72), rgb(176, 138, 62)
local CREAM, ROUND = rgb(214, 202, 172), { round = true }

local function v(x, y, z)
	return Vector3.new(x, y, z)
end

-- Le guéridon : plateau arrondi, tiroir mouluré, pieds tournés
local function stand(add, width)
	Kit.soft(add, width + 0.2, 0.22, 1.6, 0, 2.72, 0, WOOD, M.Wood, 0.1)
	add(width - 0.1, 0.6, 1.3, 0, 2.32, 0, WOOD, M.Wood)
	Kit.framed(add, width - 0.4, 0.5, 0, 2.32, -0.68, WOOD, M.Wood, { rail = 0.08 })
	Kit.knob(add, 0, 2.32, -0.76)
	Kit.legs(add, width - 0.3, 1.1, 2.1, 0, WOOD, 0.26)
	add(width - 0.2, 0.1, 1.1, 0, 0.7, 0, WOOD, M.Wood)
end

local Stations = {}

Stations.Kinds = { "candles", "radio", "valve", "phone", "musicbox", "mirror", "breaker", "clock", "safe" }

Stations.Build = {
	candles = function(add)
		stand(add, 2)
		add(1.5, 0.04, 1.62, 0, 2.85, 0, rgb(96, 20, 30), M.Fabric)
		add(1.5, 0.7, 0.04, 0, 2.52, -0.83, rgb(96, 20, 30), M.Fabric, { ghost = true })
		local wick
		for i, h in { 0.7, 1.1, 0.5, 0.9 } do
			local x, z = -0.66 + (i - 1) * 0.44, if i % 2 == 0 then 0.2 else -0.2
			Kit.post(add, 0.08, 0.46, x, 2.9, z, BRASS, M.Metal)
			Kit.post(add, h, 0.24, x, 2.94 + h / 2, z, CREAM, M.SmoothPlastic)
			add(0.36, 0.18, 0.36, x, 2.98, z, CREAM, M.SmoothPlastic, ROUND)
			add(0.09, 0.34, 0.09, x + 0.11, 2.9 + h * 0.75, z - 0.05, CREAM, M.SmoothPlastic, ROUND) -- coulure
			wick = add(0.1, 0.18, 0.1, x, 3 + h, z, rgb(40, 34, 30), M.SmoothPlastic, ROUND)
		end
		return wick
	end,
	radio = function(add)
		stand(add, 2)
		local wood = rgb(92, 52, 32)
		Kit.soft(add, 1.7, 1.15, 0.85, 0, 3.44, 0, wood, M.Wood, 0.16)
		add(0.95, 0.75, 0.05, -0.28, 3.46, -0.42, rgb(150, 126, 86), M.Fabric)
		for i = 0, 5 do
			Kit.post(add, 0.75, 0.06, -0.66 + i * 0.155, 3.46, -0.46, DARK, M.Metal)
		end
		for _, x in { 0.34, 0.66 } do
			add(0.16, 0.24, 0.24, x, 3.16, -0.46, BRASS, M.Metal, { shape = CYL, ry = 90 })
			add(0.03, 0.12, 0.02, x, 3.2, -0.55, DARK, M.Metal)
		end
		for i = 0, 6 do
			add(0.02, 0.07, 0.02, 0.32 + i * 0.06, 3.48, -0.44, CREAM, M.SmoothPlastic)
		end
		Kit.tube(add, v(0.6, 3.9, 0.2), v(1, 5.5, 0.35), 0.05, IRON)
		add(0.1, 0.1, 0.1, 1, 5.5, 0.35, IRON, M.Metal, { shape = BALL })
		return add(0.46, 0.24, 0.06, 0.5, 3.72, -0.43, rgb(60, 50, 30), M.SmoothPlastic)
	end,
	valve = function(add)
		local red = rgb(150, 30, 28)
		Kit.pipe(add, 0.6, IRON, M.CorrodedMetal, { v(-0.5, 0, 0.4), v(-0.5, 5.4, 0.4), v(-1.6, 5.9, 0.5) })
		Kit.pipe(add, 0.34, rgb(96, 62, 46), M.CorrodedMetal, { v(0.6, 0, 0.4), v(0.6, 3.6, 0.4), v(-0.5, 4.4, 0.4) })
		for _, y in { 0.5, 1.7, 3.6 } do
			for _, d in { -0.1, 0.1 } do
				Kit.post(add, 0.16, 0.95, -0.5, y + d, 0.4, IRON, M.Metal)
			end
			for i = 0, 3 do
				local a = i * math.pi / 2 + 0.6
				Kit.post(add, 0.46, 0.11, -0.5 + math.cos(a) * 0.37, y, 0.4 + math.sin(a) * 0.37, BRASS, M.Metal)
			end
		end
		add(0.85, 0.85, 0.85, -0.5, 2.6, 0.35, IRON, M.CorrodedMetal, { shape = BALL })
		Kit.tube(add, v(-0.5, 2.6, 0.2), v(-0.5, 2.6, -0.65), 0.2, BRASS)
		for i = 0, 11 do
			local a = i * math.pi / 6
			add(0.36, 0.15, 0.15, -0.5 + math.cos(a) * 0.62, 2.6 + math.sin(a) * 0.62, -0.6, red, M.Metal, { shape = CYL, rz = i * 30 + 90 })
			if i % 3 == 0 then
				Kit.tube(add, v(-0.5, 2.6, -0.6), v(-0.5 + math.cos(a) * 0.6, 2.6 + math.sin(a) * 0.6, -0.6), 0.1, red)
			end
		end
		add(0.26, 0.26, 0.2, -0.5, 2.6, -0.62, BRASS, M.Metal, ROUND)
		-- Le manomètre
		Kit.tube(add, v(0.6, 3.5, 0.4), v(0.6, 4.1, 0.15), 0.16, BRASS)
		add(0.22, 0.86, 0.86, 0.6, 4.2, 0.12, BRASS, M.Metal, { shape = CYL, ry = 90 })
		add(0.04, 0.3, 0.03, 0.66, 4.28, -0.06, red, M.SmoothPlastic, { rz = -38 })
		return add(0.26, 0.7, 0.7, 0.6, 4.2, 0.12, rgb(210, 206, 190), M.SmoothPlastic, { shape = CYL, ry = 90 })
	end,
	phone = function(add)
		stand(add, 1.8)
		Kit.soft(add, 1.2, 0.3, 1.05, 0, 2.98, 0, DARK, M.SmoothPlastic, 0.12)
		add(1, 0.75, 0.85, 0, 3.15, 0.05, DARK, M.SmoothPlastic, ROUND)
		-- Cadran : dix trous
		local dial = Kit.sub(add, 0, 3.36, -0.3, 48)
		dial(0.1, 0.72, 0.72, 0, 0, 0, CREAM, M.SmoothPlastic, { shape = CYL, ry = 90 })
		for i = 0, 9 do
			local a = i * math.pi / 6.2
			dial(0.04, 0.12, 0.12, math.cos(a) * 0.25, math.sin(a) * 0.25, -0.05, DARK, M.SmoothPlastic, { shape = CYL, ry = 90 })
		end
		for _, s in { -1, 1 } do
			Kit.tube(add, v(s * 0.3, 3.4, 0.2), v(s * 0.34, 3.66, 0.2), 0.12, BRASS)
			add(0.4, 0.34, 0.4, s * 0.68, 3.68, 0.18, DARK, M.SmoothPlastic, ROUND)
		end
		Kit.pipe(add, 0.2, DARK, M.SmoothPlastic, { v(-0.66, 3.78, 0.2), v(-0.35, 3.92, 0.2), v(0.35, 3.92, 0.2), v(0.66, 3.78, 0.2) })
		for i = 0, 9 do -- cordon
			add(0.1, 0.1, 0.1, -0.7 - math.sin(i / 9 * math.pi) * 0.25, 3.6 - i * 0.09, 0.2 + i * 0.03, DARK, M.Rubber, { shape = BALL })
		end
		return dial(0.12, 0.24, 0.24, 0, 0, -0.03, BRASS, M.Metal, { shape = CYL, ry = 90 })
	end,
	musicbox = function(add)
		stand(add, 1.8)
		local red, doll = rgb(110, 40, 48), rgb(236, 220, 214)
		Kit.soft(add, 1.3, 0.6, 1, 0, 3.15, 0, red, M.Wood, 0.1)
		add(1.34, 0.07, 1.04, 0, 3.44, 0, BRASS, M.Metal)
		local lid = Kit.sub(add, 0, 3.94, 0.56, 80)
		lid(1.3, 0.1, 1, 0, 0, 0, red, M.Wood)
		lid(1.05, 0.03, 0.76, 0, -0.06, 0, rgb(150, 164, 172), M.Glass, { shine = 0.4 })
		for _, s in { -1, 1 } do
			for _, z in { -0.4, 0.4 } do
				add(0.2, 0.2, 0.2, s * 0.55, 2.86, z, BRASS, M.Metal, { shape = BALL })
			end
		end
		Kit.pipe(add, 0.07, BRASS, M.Metal, { v(0.62, 3.15, 0), v(0.88, 3.15, 0), v(0.88, 3.38, 0), v(1, 3.38, 0) })
		-- La ballerine : tutu, buste, bras levés, une jambe pliée
		Kit.post(add, 0.05, 0.6, 0, 3.5, 0, CREAM, M.SmoothPlastic)
		Kit.tube(add, v(0, 3.5, 0), v(0, 3.85, 0), 0.06, doll, M.SmoothPlastic)
		Kit.pipe(add, 0.05, doll, M.SmoothPlastic, { v(0, 3.85, 0), v(0.17, 3.74, -0.05), v(0.02, 3.66, -0.05) })
		add(0.62, 0.13, 0.62, 0, 3.88, 0, rgb(226, 180, 190), M.Fabric, ROUND)
		add(0.15, 0.32, 0.13, 0, 4.05, 0, rgb(226, 180, 190), M.Fabric, ROUND)
		for _, s in { -1, 1 } do
			Kit.pipe(add, 0.045, doll, M.SmoothPlastic, { v(s * 0.07, 4.14, 0), v(s * 0.2, 4.34, 0), v(s * 0.04, 4.56, 0) })
		end
		add(0.1, 0.1, 0.1, 0, 4.42, 0.03, DARK, M.Fabric, { shape = BALL })
		return add(0.18, 0.2, 0.18, 0, 4.3, 0, doll, M.SmoothPlastic, ROUND)
	end,
	mirror = function(add)
		local wood = rgb(70, 48, 34)
		add(2.3, 5.1, 0.2, 0, 2.95, 0.42, wood, M.Wood)
		for _, s in { -1, 1 } do
			Kit.tube(add, v(s * 1.1, 0.4, 0.3), v(s * 1.1, 5.5, 0.3), 0.28, wood, M.Wood)
			Kit.tube(add, v(s * 0.93, 0.6, 0.24), v(s * 0.93, 5.3, 0.24), 0.1, BRASS)
			add(0.4, 0.4, 0.4, s * 1.1, 5.6, 0.3, BRASS, M.Metal, { shape = BALL })
			add(0.5, 0.36, 1.1, s * 1.1, 0.2, 0.1, wood, M.Wood, ROUND)
			add(0.9, 0.34, 0.2, s * 0.5, 5.72, 0.3, BRASS, M.Metal, { round = true, rz = s * -24 })
		end
		for _, y in { 0.5, 5.4 } do
			Kit.tube(add, v(-1.1, y, 0.3), v(1.1, y, 0.3), 0.28, wood, M.Wood)
		end
		add(0.5, 0.65, 0.25, 0, 5.95, 0.28, BRASS, M.Metal, ROUND)
		for i = 0, 6 do -- fissures en étoile
			local a = math.rad(i * 51 + 12)
			local r = 0.5 + i * 3 % 4 * 0.22
			add(r, 0.025, 0.03, 0.3 + math.cos(a) * r / 2, 3.7 + math.sin(a) * r / 2, 0.24, DARK, M.SmoothPlastic, { rz = i * 51 + 12 })
		end
		return add(1.86, 4.7, 0.08, 0, 2.95, 0.29, rgb(150, 164, 172), M.Glass, { shine = 0.55 })
	end,
	breaker = function(add)
		local grey = rgb(96, 102, 100)
		Kit.soft(add, 2.1, 3.1, 0.7, 0, 3.4, 0.3, grey, M.Metal, 0.1)
		add(1.8, 2.8, 0.06, 0, 3.4, -0.06, rgb(48, 52, 52), M.Metal)
		local door = Kit.sub(add, -1.05, 3.4, -0.08, 0, 74)
		Kit.framed(door, 1.8, 2.8, 0.9, 0, 0, rgb(110, 116, 112), M.Metal, { rail = 0.14 })
		door(0.7, 0.62, 0.03, 0.9, 0.5, -0.12, rgb(206, 168, 40), M.SmoothPlastic, { rz = 45 }) -- danger
		door(0.09, 0.44, 0.04, 0.9, 0.55, -0.15, DARK, M.SmoothPlastic, { rz = 14 })
		for i = 0, 5 do
			local x, y = if i % 2 == 0 then -0.42 else 0.42, 4.35 - math.floor(i / 2) * 0.55
			Kit.soft(add, 0.62, 0.36, 0.16, x, y, -0.14, DARK, M.SmoothPlastic, 0.08)
			add(0.13, 0.22, 0.2, x + (if i == 3 then -0.14 else 0.14), y, -0.24, if i == 3 then rgb(60, 60, 62) else rgb(190, 60, 40), M.SmoothPlastic, { ry = if i == 3 then -20 else 20 })
			add(0.1, 0.1, 0.06, x - 0.22, y, -0.23, BRASS, M.Metal, ROUND)
		end
		for i = -1, 1 do -- fils arrachés
			Kit.pipe(add, 0.06, ({ rgb(150, 40, 36), rgb(60, 84, 130), rgb(140, 120, 50) })[i + 2], M.Rubber, { v(i * 0.2, 2.9, -0.1), v(i * 0.26, 2.7, -0.3), v(i * 0.36, 2.45, -0.28) })
		end
		Kit.tube(add, v(0.6, 0, 0.5), v(0.6, 1.9, 0.5), 0.22, IRON)
		Kit.tube(add, v(-0.4, 4.9, 0.5), v(-0.4, 7.5, 0.5), 0.22, IRON)
		return add(0.3, 0.3, 0.2, 0, 2.2, -0.12, rgb(90, 20, 18), M.SmoothPlastic, ROUND)
	end,
	clock = function(add)
		local wood, dark = rgb(66, 42, 30), rgb(52, 32, 24)
		add(1.7, 5.6, 1, 0, 3.2, 0.25, wood, M.Wood)
		Kit.soft(add, 2.3, 0.7, 1.45, 0, 0.36, 0.2, dark, M.Wood, 0.14)
		Kit.framed(add, 1.7, 0.9, 0, 1.15, -0.3, wood, M.Wood)
		Kit.soft(add, 2.2, 0.26, 1.4, 0, 4.42, 0.2, dark, M.Wood, 0.11)
		add(2, 1.9, 1.2, 0, 5.4, 0.2, wood, M.Wood)
		Kit.soft(add, 2.4, 0.26, 1.5, 0, 6.4, 0.2, dark, M.Wood, 0.11)
		add(2, 1.1, 0.8, 0, 6.5, 0.2, wood, M.Wood, ROUND)
		for _, s in { -1, 1 } do
			add(0.26, 0.4, 0.26, s, 6.7, -0.3, BRASS, M.Metal, ROUND)
			Kit.post(add, 1.7, 0.18, s * 0.98, 5.4, -0.38, dark)
			Kit.post(add, 2.7, 0.16, s * 0.75, 2.95, -0.28, dark)
		end
		-- Vitre, balancier, poids
		add(1.2, 2.7, 0.05, 0, 2.98, -0.27, rgb(14, 12, 12), M.SmoothPlastic)
		Kit.tube(add, v(-0.06, 4.2, -0.32), v(0.14, 2.5, -0.32), 0.05, BRASS)
		add(0.07, 0.56, 0.56, 0.17, 2.3, -0.33, BRASS, M.Metal, { shape = CYL, ry = 90 })
		for _, s in { -1, 1 } do
			Kit.post(add, 0.6, 0.17, s * 0.4, 3.4 - s * 0.3, -0.33, BRASS, M.Metal)
			Kit.tube(add, v(s * 0.4, 3.7 - s * 0.3, -0.33), v(s * 0.4, 4.25, -0.33), 0.03, BRASS)
		end
		add(1.2, 2.7, 0.04, 0, 2.98, -0.4, rgb(120, 130, 130), M.Glass, { alpha = 0.8, shine = 0.15 })
		-- Cadran : l'heure est arrêtée
		add(0.08, 1.62, 1.62, 0, 5.4, -0.4, BRASS, M.Metal, { shape = CYL, ry = 90 })
		for i = 0, 11 do
			local a = i * math.pi / 6
			add(0.04, if i % 3 == 0 then 0.2 else 0.1, 0.03, math.cos(a) * 0.58, 5.4 + math.sin(a) * 0.58, -0.49, DARK, M.SmoothPlastic, { rz = i * 30 - 90 })
		end
		Kit.tube(add, v(0, 5.4, -0.5), v(-0.18, 5.86, -0.5), 0.05, DARK)
		Kit.tube(add, v(0, 5.4, -0.5), v(0.3, 5.28, -0.5), 0.06, DARK)
		return add(0.1, 1.4, 1.4, 0, 5.4, -0.42, rgb(214, 204, 176), M.SmoothPlastic, { shape = CYL, ry = 90 })
	end,
	safe = function(add)
		local green = rgb(58, 66, 62)
		Kit.soft(add, 2.6, 2.8, 1.8, 0, 1.6, -0.1, green, M.Metal, 0.14)
		for _, s in { -1, 1 } do
			add(0.4, 0.3, 0.4, s * 0.95, 0.14, -0.7, IRON, M.Metal, ROUND)
			Kit.post(add, 0.5, 0.2, -1.12, 1.6 + s * 0.85, -1.05, IRON, M.Metal) -- gonds
		end
		Kit.framed(add, 2.2, 2.4, 0, 1.6, -1.04, rgb(72, 82, 76), M.Metal, { rail = 0.16 })
		-- Cadran gradué
		add(0.12, 0.76, 0.76, -0.35, 1.7, -1.16, IRON, M.Metal, { shape = CYL, ry = 90 })
		add(0.22, 0.42, 0.42, -0.35, 1.7, -1.2, BRASS, M.Metal, { shape = CYL, ry = 90 })
		for i = 0, 11 do
			local a = i * math.pi / 6
			add(0.025, 0.09, 0.02, -0.35 + math.cos(a) * 0.32, 1.7 + math.sin(a) * 0.32, -1.23, CREAM, M.SmoothPlastic, { rz = i * 30 - 90 })
		end
		-- Volant à trois branches
		add(0.3, 0.3, 0.24, 0.5, 1.5, -1.22, BRASS, M.Metal, ROUND)
		for i = 0, 2 do
			local a = i * math.pi * 2 / 3 + 0.5
			local tip = v(0.5 + math.cos(a) * 0.5, 1.5 + math.sin(a) * 0.5, -1.28)
			Kit.tube(add, v(0.5, 1.5, -1.24), tip, 0.09, BRASS)
			add(0.17, 0.17, 0.17, tip.X, tip.Y, tip.Z, BRASS, M.Metal, { shape = BALL })
		end
		return add(0.22, 0.22, 0.14, -0.35, 2.4, -1.18, rgb(90, 20, 18), M.SmoothPlastic, ROUND)
	end,
}

return Stations
