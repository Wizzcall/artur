-- Les tableaux aux murs. Le serveur peint un personnage avec des pièces ; chez chaque joueur, la photo
-- d'une vraie toile le remplace dès qu'elle est chargée (voir src/client/Paintings.luau).
local Portraits = {}

local M = Enum.Material
local rgb = Color3.fromRGB
local DARK, HAIR, GREY, LACE = rgb(20, 16, 18), rgb(38, 28, 24), rgb(150, 142, 132), rgb(196, 188, 170)

Portraits.Count = 8
Portraits.Leaver = 5 -- celle qui quittera ses cadres la troisième nuit

-- Repère du tableau : -z vers celui qui regarde, 1,9 x 2,6
local FLAT = { round = true, ghost = true }
local function bust(paint, skin, cloth, hair, y)
	paint(1.72, 0.98, 0.05, 0, -0.84, -0.04, cloth, M.Fabric, FLAT)
	paint(0.42, 0.5, 0.05, 0, y - 0.52, -0.06, skin:Lerp(DARK, 0.25), M.Fabric, FLAT)
	if hair then
		paint(0.94, 1.1, 0.05, 0, y + 0.12, -0.05, hair, M.Fabric, FLAT)
	end
	paint(0.72, 0.98, 0.06, 0, y, -0.07, skin, M.Fabric, FLAT)
	paint(0.4, 0.8, 0.05, 0.16, y - 0.04, -0.075, skin:Lerp(DARK, 0.22), M.Fabric, FLAT) -- l'ombre d'un côté du visage
	for _, e in { -1, 1 } do
		paint(0.2, 0.14, 0.04, e * 0.16, y + 0.1, -0.1, DARK, M.Fabric, FLAT)
		paint(0.2, 0.04, 0.04, e * 0.16, y + 0.2, -0.1, HAIR, M.Fabric, { round = true, ghost = true, rz = e * -9 })
	end
	paint(0.1, 0.26, 0.05, 0.02, y - 0.05, -0.105, skin:Lerp(rgb(240, 220, 190), 0.3), M.Fabric, FLAT)
	paint(0.26, 0.05, 0.04, 0, y - 0.27, -0.1, rgb(96, 46, 42), M.Fabric, FLAT)
end
local function ruff(paint, y) -- fraise plissée
	for i = -4, 4 do
		paint(0.26, 0.3, 0.05, i * 0.13, y + math.abs(i) * 0.05, -0.08 - (i % 2) * 0.01, if i % 2 == 0 then LACE else LACE:Lerp(DARK, 0.2), M.Fabric, FLAT)
	end
end

local FIGURES = {
	function(paint, skin) -- le vieil homme à la barbe
		bust(paint, skin, DARK, GREY, 0.4)
		paint(0.8, 1.1, 0.06, 0, -0.32, -0.11, GREY, M.Fabric, FLAT)
		paint(0.5, 1.3, 0.06, 0.05, -0.42, -0.12, GREY:Lerp(DARK, 0.2), M.Fabric, FLAT)
	end,
	function(paint, skin) -- la femme au chignon
		bust(paint, skin, rgb(64, 60, 74), HAIR, 0.3)
		paint(0.5, 0.4, 0.05, 0, 0.94, -0.05, HAIR, M.Fabric, FLAT)
		paint(0.6, 0.14, 0.05, 0, -0.34, -0.1, LACE, M.Fabric, FLAT)
	end,
	function(paint, skin) -- le chauve à la fraise
		bust(paint, skin:Lerp(GREY, 0.3), rgb(58, 40, 30), nil, 0.36)
		ruff(paint, -0.28)
		paint(0.3, 0.4, 0.05, 0, -0.02, -0.11, GREY, M.Fabric, FLAT)
	end,
	function(paint, skin) -- le peintre, et ce qui se tient derrière lui
		paint(0.62, 0.74, 0.05, 0.5, 0.78, -0.035, rgb(150, 136, 104), M.Fabric, FLAT)
		for _, e in { 0.38, 0.62 } do
			paint(0.17, 0.2, 0.04, e, 0.8, -0.05, DARK, M.Fabric, FLAT)
		end
		bust(paint, skin, DARK, HAIR, 0.24)
	end,
	function(paint, skin) -- la vieille dame, de profil
		paint(1.2, 1.4, 0.05, 0.25, -0.62, -0.04, DARK, M.Fabric, FLAT)
		paint(0.62, 0.84, 0.05, 0.06, 0.42, -0.06, skin, M.Fabric, FLAT)
		paint(0.16, 0.18, 0.05, -0.27, 0.36, -0.07, skin, M.Fabric, FLAT)
		paint(0.7, 1.2, 0.05, 0.28, 0.42, -0.08, LACE, M.Fabric, FLAT)
		paint(0.13, 0.08, 0.04, -0.1, 0.5, -0.1, DARK, M.Fabric, FLAT)
	end,
	function(paint, skin) -- l'homme au grand chapeau
		bust(paint, skin, DARK, rgb(104, 62, 38), 0.18)
		paint(1.6, 0.34, 0.06, 0, 0.66, -0.11, DARK, M.Fabric, { round = true, ghost = true, rz = 8 })
		paint(0.8, 0.6, 0.06, 0.02, 0.86, -0.1, DARK, M.Fabric, FLAT)
		paint(0.34, 0.34, 0.05, 0, -0.2, -0.11, rgb(104, 62, 38), M.Fabric, FLAT)
	end,
}

-- canvas : la toile ; face : le côté peint ; paint : le pinceau (Props.maker) sur ce côté.
-- Rend ce qu'il faut à World.nightfall.
function Portraits.hang(canvas, face, who, make, skin, eyes)
	local figure = Instance.new("Model")
	figure.Name = "Figure"
	local paint = make(figure)
	FIGURES[(who - 1) % #FIGURES + 1](paint, skin)
	if eyes then
		for _, e in { -0.16, 0.16 } do
			paint(0.07, 0.06, 0.04, e, 0.44, -0.13, rgb(255, 60, 40), M.Neon, FLAT)
		end
	end
	figure.Parent = canvas
	local image = Instance.new("Decal")
	image.Name = "Painting"
	image.Face, image.Transparency = face, 1 -- jamais montrée avant d'être chargée
	image.Parent = canvas
	canvas:SetAttribute("Who", who)
	return { canvas = canvas, figure = figure, leaves = who == Portraits.Leaver }
end

return Portraits
