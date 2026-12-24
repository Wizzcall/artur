--[[
	Tunnel (ModuleScript, côté client) — ReplicatedStorage/Modules/Tunnel
	Le tunnel des joueurs avant le match : deux files qui marchent vers la lumière, néons aux couleurs des équipes.
	Construit uniquement chez le joueur, loin du stade, avec des copies des vrais joueurs du match ; détruit à la fin.
	Tunnel.start(home, away) : deux listes de personnages. Le joueur local passe en tête de sa file.
]]

local BodyMotion = require(script.Parent.BodyMotion)
local BodyRig = require(script.Parent.BodyRig)
local Config = require(script.Parent.Config)
local SceneActor = require(script.Parent.SceneActor)

local Tunnel = {}

local SPEED = 7 -- studs par seconde, au pas
local GAP = 3.9 -- entre deux joueurs d'une file
local LENGTH = 110
local HALF_WIDTH = 7

local folder = nil
local walkers = {} -- { actor, x, back, phase }

-- Repère : les joueurs marchent vers -Z, la sortie est à z = -LENGTH / 2
function Tunnel.origin()
	return CFrame.new(Config.Field.Center + Vector3.new(0, -160, -760))
end

-- Position en z de la tête de file après t secondes
function Tunnel.file(t)
	return 12 - SPEED * t
end

local function block(size, x, y, z, color, material)
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Size = size
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.CFrame = Tunnel.origin() * CFrame.new(x, y, z)
	part.Parent = folder
	return part
end

local function build(homeColor, awayColor)
	local wall, dark = Color3.fromRGB(34, 44, 86), Color3.fromRGB(20, 26, 48)
	local white, neon = Color3.fromRGB(214, 232, 255), Enum.Material.Neon
	block(Vector3.new(HALF_WIDTH * 2, 1, LENGTH), 0, -0.5, 0, Color3.fromRGB(44, 52, 80))
	block(Vector3.new(HALF_WIDTH * 2, 1, LENGTH), 0, 11, 0, dark)
	block(Vector3.new(HALF_WIDTH * 2, 12, 1), 0, 5.5, LENGTH / 2, dark)
	block(Vector3.new(HALF_WIDTH * 2, 12, 0.6), 0, 5.5, -LENGTH / 2, white, neon) -- la lumière du stade
	for side, color in { [-1] = homeColor, [1] = awayColor } do
		block(Vector3.new(0.6, 12, LENGTH), side * (HALF_WIDTH + 0.2), 5.5, 0, wall)
		block(Vector3.new(0.12, 0.9, LENGTH), side * (HALF_WIDTH - 0.14), 3.4, 0, color)
		block(Vector3.new(0.2, 0.2, LENGTH), side * (HALF_WIDTH - 0.2), 0.12, 0, color, neon)
	end
	for z = -LENGTH / 2 + 6, LENGTH / 2 - 6, 10 do
		local tube = block(Vector3.new(HALF_WIDTH * 2 - 1.4, 0.2, 0.5), 0, 10.3, z, white, neon)
		-- Une lampe réelle sur deux tubes, dans la partie où l'on passe
		if math.abs(z) < 46 and math.floor((z + LENGTH) / 10) % 2 == 0 then
			local light = Instance.new("SurfaceLight")
			light.Face, light.Angle, light.Range, light.Brightness = Enum.NormalId.Bottom, 140, 22, 1.8
			light.Color = white
			light.Parent = tube
		end
		for side = -1, 1, 2 do
			block(Vector3.new(0.5, 10, 1.4), side * (HALF_WIDTH - 0.3), 5, z + 5, dark)
		end
	end
end

function Tunnel.start(home, away, homeColor, awayColor)
	Tunnel.stop()
	folder = Instance.new("Folder")
	folder.Name = "URF_Tunnel"
	build(homeColor, awayColor)
	folder.Parent = workspace
	for side, list in { [-1] = home, [1] = away } do
		for index, character in list do
			local actor = SceneActor.create(character, folder)
			if actor then
				table.insert(walkers, {
					actor = actor,
					x = side * 2.4,
					back = (index - 1) * GAP + (side == 1 and 0.8 or 0),
					phase = index * 0.6 + (side == 1 and math.pi or 0),
					look = 0,
				})
			end
		end
	end
	Tunnel.update(0)
end

function Tunnel.update(t)
	local phase = BodyMotion.advance(0, SPEED * t, 1)
	for _, walker in walkers do
		local z = Tunnel.file(t) + walker.back
		walker.actor.root.CFrame = Tunnel.origin() * CFrame.new(walker.x, BodyRig.RootHeight, z)
		local pose = BodyMotion.pose({
			time = t + walker.phase,
			phase = (phase + walker.phase) % (math.pi * 2),
			speed = SPEED,
			turning = 0,
			airborne = 0,
			charge = 0,
		})
		SceneActor.pose(walker.actor, BodyMotion.ground(pose))
	end
end

function Tunnel.stop()
	table.clear(walkers)
	if folder then
		folder:Destroy()
		folder = nil
	end
end

return Tunnel
