-- Les neuf missions installées dans les pièces, contre un mur.
-- Repère : dos au mur côté +Z, face au joueur côté -Z. Chaque fabrique renvoie la pièce qui réagit.
local M = Enum.Material
local rgb = Color3.fromRGB
local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local WOOD, DARK, IRON, BRASS = rgb(84, 56, 38), rgb(26, 22, 24), rgb(64, 66, 72), rgb(176, 138, 62)

local function stand(add, width)
	add(width, 0.25, 1.4, 0, 2.7, 0, WOOD, M.Wood)
	for _, x in { -1, 1 } do
		for _, z in { -0.5, 0.5 } do
			add(0.2, 2.6, 0.2, x * (width / 2 - 0.15), 1.3, z, WOOD, M.Wood)
		end
	end
	add(width - 0.3, 0.5, 0.1, 0, 2.3, -0.55, WOOD, M.Wood)
	add(0.25, 0.12, 0.12, 0, 2.3, -0.65, BRASS, M.Metal)
end

local Stations = {}

Stations.Kinds = { "candles", "radio", "valve", "phone", "musicbox", "mirror", "breaker", "clock", "safe" }

Stations.Build = {
	candles = function(add)
		stand(add, 2)
		add(1.7, 0.06, 1, 0, 2.86, 0, rgb(96, 20, 30), M.Fabric)
		local wick
		for i, h in { 0.7, 1.1, 0.5, 0.9 } do
			local x, z = -0.6 + (i - 1) * 0.4, if i % 2 == 0 then 0.15 else -0.2
			add(0.24, h, 0.24, x, 2.85 + h / 2, z, rgb(214, 202, 172), M.SmoothPlastic)
			add(0.3, 0.08, 0.3, x, 2.9, z, rgb(200, 188, 156), M.SmoothPlastic)
			wick = add(0.1, 0.18, 0.1, x, 2.95 + h, z, rgb(40, 34, 30), M.SmoothPlastic)
		end
		return wick
	end,
	radio = function(add)
		stand(add, 2)
		add(1.6, 1.1, 0.8, 0, 3.4, 0, rgb(92, 52, 32), M.Wood)
		add(0.9, 0.7, 0.05, -0.25, 3.45, -0.42, rgb(150, 126, 86), M.Fabric)
		for i = 0, 5 do
			add(0.05, 0.66, 0.05, -0.62 + i * 0.15, 3.45, -0.45, DARK, M.Metal)
		end
		add(0.15, 0.3, 0.3, 0.5, 3.2, -0.44, BRASS, M.Metal, { shape = CYL, ry = 90 })
		add(0.05, 1.6, 0.05, 0.6, 4.6, 0.2, IRON, M.Metal, { rz = -14 })
		return add(0.4, 0.2, 0.06, 0.5, 3.65, -0.42, rgb(60, 50, 30), M.SmoothPlastic)
	end,
	valve = function(add)
		add(4.4, 0.6, 0.6, -0.5, 2.2, 0.4, IRON, M.CorrodedMetal, { shape = CYL, rz = 90 })
		add(4.4, 0.35, 0.35, 0.6, 2.2, 0.4, rgb(96, 62, 46), M.CorrodedMetal, { shape = CYL, rz = 90 })
		for _, y in { 0.6, 3.8 } do
			add(0.25, 0.9, 0.9, -0.5, y, 0.4, IRON, M.Metal, { shape = CYL, rz = 90 })
		end
		add(1, 0.3, 0.3, -0.5, 2.6, -0.1, IRON, M.Metal, { shape = CYL, ry = 90 })
		for i = 0, 7 do
			add(0.52, 0.16, 0.16, -0.5 + math.cos(i * math.pi / 4) * 0.6, 2.6 + math.sin(i * math.pi / 4) * 0.6, -0.6, rgb(150, 30, 28), M.Metal, { rz = i * 45 + 90 })
		end
		add(1.1, 0.12, 0.12, -0.5, 2.6, -0.6, rgb(150, 30, 28), M.Metal)
		add(0.12, 1.1, 0.12, -0.5, 2.6, -0.6, rgb(150, 30, 28), M.Metal)
		return add(0.6, 0.6, 0.15, 0.6, 4.1, 0.1, rgb(210, 206, 190), M.SmoothPlastic)
	end,
	phone = function(add)
		stand(add, 1.8)
		add(1.1, 0.5, 0.9, 0, 3.1, 0, DARK, M.SmoothPlastic)
		add(0.12, 0.7, 0.7, 0, 3.4, -0.15, rgb(200, 192, 170), M.SmoothPlastic, { shape = CYL, rz = 90 })
		add(1.4, 0.2, 0.25, 0, 3.75, 0.2, DARK, M.SmoothPlastic)
		for _, s in { -1, 1 } do
			add(0.36, 0.3, 0.36, s * 0.6, 3.62, 0.2, DARK, M.SmoothPlastic, { shape = BALL })
		end
		return add(0.2, 0.1, 0.2, 0, 3.5, -0.15, BRASS, M.Metal)
	end,
	musicbox = function(add)
		stand(add, 1.8)
		add(1.2, 0.6, 0.9, 0, 3.15, 0, rgb(110, 40, 48), M.Wood)
		add(1.2, 0.08, 0.9, 0, 3.8, 0.42, rgb(110, 40, 48), M.Wood, { rx = 78 })
		add(1.24, 0.08, 0.94, 0, 3.42, 0, BRASS, M.Metal)
		add(0.3, 0.08, 0.08, 0.75, 3.2, 0, BRASS, M.Metal)
		add(0.12, 0.5, 0.12, 0, 3.7, 0, rgb(236, 220, 214), M.SmoothPlastic)
		add(0.4, 0.12, 0.4, 0, 3.62, 0, rgb(226, 180, 190), M.Fabric)
		return add(0.2, 0.2, 0.2, 0, 4, 0, rgb(236, 220, 214), M.SmoothPlastic, { shape = BALL })
	end,
	mirror = function(add)
		add(2.3, 5.2, 0.25, 0, 2.7, 0.4, rgb(70, 48, 34), M.Wood)
		for _, y in { 0.3, 5.2 } do
			add(2.6, 0.35, 0.4, 0, y, 0.35, BRASS, M.Metal)
		end
		add(0.6, 0.6, 0.2, 0, 5.6, 0.35, BRASS, M.Metal, { rz = 45 })
		for i = 0, 3 do -- fissures
			add(0.03, 1.4 - i * 0.2, 0.04, 0.3 + i * 0.1, 3.4 - i * 0.2, 0.23, DARK, M.SmoothPlastic, { rz = -30 + i * 34 })
		end
		return add(1.9, 4.6, 0.08, 0, 2.75, 0.26, rgb(150, 164, 172), M.Glass, { shine = 0.55 })
	end,
	breaker = function(add)
		add(2, 3, 0.7, 0, 3.4, 0.3, rgb(96, 102, 100), M.Metal)
		add(1.7, 2.7, 0.1, -1.2, 3.4, -0.6, rgb(110, 116, 112), M.Metal, { ry = 74 })
		for i = 0, 5 do
			add(0.5, 0.26, 0.16, if i % 2 == 0 then -0.4 else 0.4, 4.3 - math.floor(i / 2) * 0.55, -0.1, DARK, M.SmoothPlastic)
			add(0.14, 0.2, 0.2, if i % 2 == 0 then -0.3 else 0.5, 4.3 - math.floor(i / 2) * 0.55, -0.22, rgb(190, 60, 40), M.SmoothPlastic)
		end
		add(0.2, 2.2, 0.2, 0.6, 0.9, 0.5, IRON, M.Metal)
		return add(0.3, 0.3, 0.15, 0, 2.3, -0.12, rgb(90, 20, 18), M.SmoothPlastic, { shape = BALL })
	end,
	clock = function(add)
		add(1.9, 6.4, 1.1, 0, 3.2, 0.2, rgb(66, 42, 30), M.Wood)
		add(2.3, 0.4, 1.4, 0, 6.5, 0.2, rgb(52, 32, 24), M.Wood)
		add(2.3, 0.6, 1.4, 0, 0.3, 0.2, rgb(52, 32, 24), M.Wood)
		add(1.1, 2.9, 0.06, 0, 2.7, -0.38, DARK, M.Glass)
		add(0.06, 1.8, 0.06, 0.1, 3, -0.44, BRASS, M.Metal, { rz = 6 })
		add(0.12, 0.6, 0.6, 0.2, 2, -0.44, BRASS, M.Metal, { shape = CYL, ry = 90 })
		add(0.05, 0.5, 0.05, 0, 5.5, -0.5, DARK, M.Metal, { rz = -20 })
		add(0.05, 0.36, 0.05, 0.1, 5.35, -0.5, DARK, M.Metal, { rz = 70 })
		return add(0.1, 1.4, 1.4, 0, 5.3, -0.38, rgb(214, 204, 176), M.SmoothPlastic, { shape = CYL, ry = 90 })
	end,
	safe = function(add)
		add(2.4, 2.8, 1.8, 0, 1.4, -0.1, rgb(58, 66, 62), M.Metal)
		add(2.1, 2.5, 0.12, 0, 1.4, -1.04, rgb(72, 82, 76), M.DiamondPlate)
		add(0.16, 0.6, 0.6, -0.3, 1.6, -1.14, IRON, M.Metal, { shape = CYL, ry = 90 })
		add(0.1, 1, 0.1, 0.5, 1.5, -1.2, BRASS, M.Metal, { rz = 45 })
		add(0.1, 1, 0.1, 0.5, 1.5, -1.2, BRASS, M.Metal, { rz = -45 })
		return add(0.2, 0.2, 0.1, -0.3, 2.3, -1.12, rgb(90, 20, 18), M.SmoothPlastic, { shape = BALL })
	end,
}

return Stations
